import Foundation
import HealthKit

@MainActor
final class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()

    @Published var isAvailable: Bool = HKHealthStore.isHealthDataAvailable()
    // HealthKit never reveals whether a person granted each read permission.
    @Published private(set) var hasRequestedAuthorization: Bool
    @Published private(set) var isRequestingAuthorization = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var authorizationMessage = "首次连接会请求系统权限；已作过选择时可能不再弹窗。你可以在系统健康 App 中管理权限。"
    @Published private(set) var authorizationError: String?
    @Published var todayValues: [HealthMetricType: Double] = [:]
    @Published var lastSyncText: String = "未同步"

    private let healthStore = HKHealthStore()

    private let defaults: UserDefaults
    private let healthDataAvailable: () -> Bool
    private let authorizationRequestOverride: (() async throws -> Void)?
    private let authorizationStatusOverride: (() async throws -> HKAuthorizationRequestStatus)?
    private let refreshOverride: (() async -> Void)?

    // Default path uses HealthKit; isolated tests can exercise permission outcomes without reading health data.
    init(defaults: UserDefaults = .standard,
         availability: @escaping () -> Bool = HKHealthStore.isHealthDataAvailable,
         authorizationRequest: (() async throws -> Void)? = nil,
         authorizationStatus: (() async throws -> HKAuthorizationRequestStatus)? = nil,
         refreshReadings: (() async -> Void)? = nil) {
        self.defaults = defaults
        self.healthDataAvailable = availability
        self.authorizationRequestOverride = authorizationRequest
        self.authorizationStatusOverride = authorizationStatus
        self.refreshOverride = refreshReadings
        self.hasRequestedAuthorization = defaults.bool(forKey: "awakening.health.authorization.requested")
        self.isAvailable = availability()
    }

    private var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        if let steps = HKQuantityType.quantityType(forIdentifier: .stepCount) { types.insert(steps) }
        if let exercise = HKQuantityType.quantityType(forIdentifier: .appleExerciseTime) { types.insert(exercise) }
        if let energy = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) { types.insert(energy) }
        if let sleep = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) { types.insert(sleep) }
        return types
    }

    func requestAuthorizationAndRefresh() async {
        guard !isRequestingAuthorization else { return }
        guard healthDataAvailable() else {
            isAvailable = false
            todayValues = [:]
            authorizationError = "当前设备不支持 Apple 健康。请在支持健康功能的设备上使用。"
            authorizationMessage = authorizationError!
            lastSyncText = "健康数据不可用"
            return
        }
        isAvailable = true
        isRequestingAuthorization = true
        authorizationError = nil
        defer { isRequestingAuthorization = false }
        do {
            let status: HKAuthorizationRequestStatus
            if let authorizationStatusOverride = authorizationStatusOverride {
                status = try await authorizationStatusOverride()
            } else {
                status = try await withCheckedThrowingContinuation { continuation in
                    healthStore.getRequestStatusForAuthorization(toShare: [], read: readTypes) { status, error in
                        if let error = error { continuation.resume(throwing: error) }
                        else { continuation.resume(returning: status) }
                    }
                }
            }
            if let authorizationRequestOverride = authorizationRequestOverride { try await authorizationRequestOverride() }
            else { try await healthStore.requestAuthorization(toShare: [], read: readTypes) }
            hasRequestedAuthorization = true
            defaults.set(true, forKey: "awakening.health.authorization.requested")
            authorizationMessage = status == .unnecessary
                ? "系统已有权限选择，因此可能不再弹窗。如需调整，请在系统健康 App 的应用访问权限中检查。"
                : "授权请求已完成。具体读取权限以你在系统中的选择为准；没有数据不代表已经允许全部权限。"
            await refreshTodayMetrics()
        } catch {
            todayValues = [:]
            authorizationError = error.localizedDescription
            authorizationMessage = "未能完成健康授权请求：\(error.localizedDescription)。请检查此安装包的健康能力与系统设置后重试。"
            lastSyncText = "健康连接失败"
        }
    }

    func refreshTodayMetrics() async {
        guard healthDataAvailable(), hasRequestedAuthorization, !isRefreshing else { return }
        isRefreshing = true
        todayValues = [:]
        defer { isRefreshing = false }
        if let refreshOverride = refreshOverride {
            await refreshOverride()
            lastSyncText = "读取请求已完成，具体权限以系统选择为准。"
            return
        }
        let cal = Calendar.current
        let startOfDay = cal.startOfDay(for: Date())
        let now = Date()

        async let steps = fetchSum(identifier: .stepCount, unit: .count(), start: startOfDay, end: now)
        async let exercise = fetchSum(identifier: .appleExerciseTime, unit: .minute(), start: startOfDay, end: now)
        async let energy = fetchSum(identifier: .activeEnergyBurned, unit: .kilocalorie(), start: startOfDay, end: now)
        async let sleep = fetchSleepHours(since: cal.date(byAdding: .hour, value: -18, to: now) ?? startOfDay, end: now)

        let (s, ex, en, sl) = await (steps, exercise, energy, sleep)
        todayValues[.steps] = s
        todayValues[.exerciseMinutes] = ex
        todayValues[.activeEnergy] = en
        todayValues[.sleepHours] = sl

        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        lastSyncText = [s, ex, en, sl].contains(where: { $0 > 0 })
            ? "已读取 \(formatter.string(from: Date()))"
            : "未读取到数据：可能没有记录或未允许读取。"
    }

    func progress(for metric: HealthMetricType, target: Double) -> (current: Double, ratio: Double, reached: Bool) {
        guard metric != .none, target.isFinite, target > 0 else { return (0, 0, false) }
        let current = todayValues[metric] ?? 0
        let ratio = min(1.0, max(0.0, current / target))
        return (current, ratio, current >= target)
    }

    private func fetchSum(
        identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        start: Date,
        end: Date
    ) async -> Double {
        guard let type = HKQuantityType.quantityType(forIdentifier: identifier) else { return 0 }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, _ in
                let val = result?.sumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: val)
            }
            healthStore.execute(query)
        }
    }

    private func fetchSleepHours(since start: Date, end: Date) async -> Double {
        guard let sleepType = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) else { return 0 }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: sleepType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                let categorySamples = (samples as? [HKCategorySample]) ?? []
                let asleepSeconds = categorySamples.reduce(0.0) { partial, sample in
                    if sample.value != HKCategoryValueSleepAnalysis.inBed.rawValue &&
                        sample.value != HKCategoryValueSleepAnalysis.awake.rawValue {
                        return partial + sample.endDate.timeIntervalSince(sample.startDate)
                    }
                    return partial
                }
                continuation.resume(returning: asleepSeconds / 3600.0)
            }
            healthStore.execute(query)
        }
    }
}
