import Combine
import Foundation
import StoreKit
#if canImport(RevenueCat)
import RevenueCat
#endif

struct RCPlanOption: Identifiable, Equatable {
    let id: String
    let title: String
    let badge: String?
    let priceDisplay: String
    let subtitle: String
}

enum PurchaseError: LocalizedError {
    case userCancelled
    case productNotFound
    case purchaseFailed(String)
    case restoreFailed(String)

    var errorDescription: String? {
        switch self {
        case .userCancelled: return "已取消本次购买"
        case .productNotFound: return "未找到对应的内购商品，请确认 App Store Connect 配置"
        case .purchaseFailed(let msg): return "购买失败：\(msg)"
        case .restoreFailed(let msg): return "恢复购买失败：\(msg)"
        }
    }
}

/// RevenueCat Purchase Manager.
/// Compiles cleanly out of the box and automatically activates live RevenueCat SDK calls
/// once `https://github.com/RevenueCat/purchases-ios-spm` is linked in Xcode.
@MainActor
final class RCPurchaseManager: NSObject, ObservableObject {
    static let shared = RCPurchaseManager()

    @Published private(set) var hasPremium: Bool = false
    @Published private(set) var premiumExpirationDate: Date?
    @Published private(set) var isPurchasing: Bool = false

    var premiumExpiryText: String {
        guard hasPremium else { return "" }
        if let exp = premiumExpirationDate {
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_CN")
            f.dateFormat = "yyyy年MM月dd日"
            return "有效期至 \(f.string(from: exp))"
        }
        return "终身买断 · 永久生效"
    }
    @Published private(set) var isRestoring: Bool = false
    @Published private(set) var plans: [RCPlanOption] = [
        RCPlanOption(id: RCConfiguration.ProductIDs.monthly, title: "连续包月", badge: nil, priceDisplay: "加载价格…", subtitle: "每月自动续期，可随时取消"),
        RCPlanOption(id: RCConfiguration.ProductIDs.yearly, title: "年度觉醒", badge: "全年方案", priceDisplay: "加载价格…", subtitle: "按年付费，自动续期"),
        RCPlanOption(id: RCConfiguration.ProductIDs.lifetime, title: "终身买断", badge: "永久解锁", priceDisplay: "加载价格…", subtitle: "一次购买，永久解锁 PRO")
    ]
    @Published var lastErrorMessage: String?

    private let debugProKey = "awakening.debug.pro.unlocked"

    #if canImport(RevenueCat)
    private var rcProducts: [String: StoreProduct] = [:]
    private var rcPackages: [String: Package] = [:]
    #endif

    private override init() {
        super.init()
        configure()
    }

    func configure() {
        #if DEBUG && QA_SIMULATED_PURCHASES
        if UserDefaults.standard.bool(forKey: debugProKey) {
            hasPremium = true
        }
        #endif

        #if canImport(RevenueCat) && !QA_SIMULATED_PURCHASES
        guard !RCConfiguration.apiKey.contains("REPLACE_WITH") else { return }
        Purchases.logLevel = RCConfiguration.enableDebugLogs ? .debug : .error
        if !Purchases.isConfigured {
            Purchases.configure(withAPIKey: RCConfiguration.apiKey)
        }
        Purchases.shared.delegate = self
        Task {
            await refreshPurchaseState()
            await loadProducts()
        }
        #endif
    }

    func refreshPurchaseState() async {
        #if canImport(RevenueCat)
        guard Purchases.isConfigured else { return }
        do {
            let info = try await Purchases.shared.customerInfo()
            applyCustomerInfo(info)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
        #endif
    }

    func loadProducts() async {
        #if canImport(RevenueCat)
        guard Purchases.isConfigured else { return }
        do {
            let offerings = try await Purchases.shared.offerings()
            rcPackages = Dictionary((offerings.current?.availablePackages ?? []).map { ($0.storeProduct.productIdentifier, $0) }, uniquingKeysWith: { first, _ in first })
        } catch { lastErrorMessage = error.localizedDescription }
        let fetched = await Purchases.shared.products(RCConfiguration.ProductIDs.all)
        var map: [String: StoreProduct] = [:]
        for p in fetched { map[p.productIdentifier] = p }
        rcProducts = map
        plans = plans.map { option in
            if let live = map[option.id] {
                return RCPlanOption(
                    id: option.id,
                    title: option.title,
                    badge: option.badge,
                    priceDisplay: live.localizedPriceString,
                    subtitle: option.subtitle
                )
            }
            return option
        }
        #endif
    }

    func purchase(productID: String) async throws {
        guard RCConfiguration.ProductIDs.all.contains(productID) else { throw PurchaseError.productNotFound }
        guard !isPurchasing, !isRestoring else { throw PurchaseError.purchaseFailed("另一笔交易正在处理中") }
        isPurchasing = true
        defer { isPurchasing = false }

        #if canImport(RevenueCat)
        if Purchases.isConfigured {
            if rcProducts[productID] == nil { await loadProducts() }
            guard let product = rcProducts[productID] else { throw PurchaseError.productNotFound }
            do {
                let result: PurchaseResultData
                if let package = rcPackages[productID] { result = try await Purchases.shared.purchase(package: package) }
                else { result = try await Purchases.shared.purchase(product: product) }
                if result.userCancelled {
                    throw PurchaseError.userCancelled
                }
                applyCustomerInfo(result.customerInfo)
                guard hasPremium else { throw PurchaseError.purchaseFailed("交易已完成，权益尚未同步。请点击恢复购买。") }
                return
            } catch let err as PurchaseError {
                throw err
            } catch {
                throw PurchaseError.purchaseFailed(error.localizedDescription)
            }
        }
        #endif

        #if DEBUG && QA_SIMULATED_PURCHASES
        // Explicit isolated QA simulation when RevenueCat SPM / API key is not yet attached
        try await Task.sleep(nanoseconds: 350_000_000)
        hasPremium = true
        UserDefaults.standard.set(true, forKey: debugProKey)
        #else
        throw PurchaseError.productNotFound
        #endif
    }

    func restorePurchases() async throws {
        guard !isPurchasing, !isRestoring else { throw PurchaseError.restoreFailed("另一笔交易正在处理中") }
        isRestoring = true
        defer { isRestoring = false }

        #if canImport(RevenueCat)
        if Purchases.isConfigured {
            do {
                let info = try await Purchases.shared.restorePurchases()
                applyCustomerInfo(info)
                return
            } catch {
                throw PurchaseError.restoreFailed(error.localizedDescription)
            }
        }
        #endif

        #if DEBUG && QA_SIMULATED_PURCHASES
        hasPremium = UserDefaults.standard.bool(forKey: debugProKey)
        #else
        throw PurchaseError.restoreFailed("购买服务暂时不可用，请稍后重试")
        #endif
    }
    #if canImport(RevenueCat)
    private func applyCustomerInfo(_ info: CustomerInfo) {
        let entitlement = info.entitlements[RCConfiguration.entitlementID]
        hasPremium = entitlement?.isActive == true
        premiumExpirationDate = entitlement?.expirationDate
    }
    #endif
}

#if canImport(RevenueCat)
extension RCPurchaseManager: PurchasesDelegate {
    nonisolated func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        let entitlement = customerInfo.entitlements[RCConfiguration.entitlementID]
        let active = entitlement?.isActive == true
        let expDate = entitlement?.expirationDate
        Task { @MainActor in
            self.hasPremium = active
            self.premiumExpirationDate = expDate
        }
    }
}
#endif
