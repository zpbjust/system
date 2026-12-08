import Foundation
import HealthKit

@MainActor
final class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()

    @Published var isAvailable: Bool = HKHealthStore.isHealthDataAvailable()
    @Published var isAuthorized: Bool = false
    @Published var todayValues: [HealthMetricType: Double] = [:]
    @Published var lastSyncText: String = "未同步"

    private let healthStore = HKHealthStore()

    private init() {}

    private var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        if let steps = HKQuantityType.quantityType(forIdentifier: .stepCount) { types.insert(steps) }
        if let exercise = HKQuantityType.quantityType(forIdentifier: .appleExerciseTime) { types.insert(exercise) }
        if let energy = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) { types.insert(energy) }
        if let sleep = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) { types.insert(sleep) }
        return types
    }

    func requestAuthorizationAndRefresh() async {
        guard HKHealthStore.isHealthDataAvailable() else {
            isAvailable = false
            lastSyncText = "当前设备不支持 Apple 健康"
            return
        }
        isAvailable = true
        do {
            try await healthStore.requestAuthorization(toShare: [], read: readTypes)
            isAuthorized = true
            await refreshTodayMetrics()
        } catch {
            lastSyncText = "健康权限未开启"
        }
    }

    func refreshTodayMetrics() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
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
        lastSyncText = "已同步 \(formatter.string(from: Date()))"
    }

    func progress(for metric: HealthMetricType, target: Double) -> (current: Double, ratio: Double, reached: Bool) {
        guard metric != .none, target > 0 else { return (0, 0, false) }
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
