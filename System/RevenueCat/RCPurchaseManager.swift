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
    @Published private(set) var isPurchasing: Bool = false
    @Published private(set) var isRestoring: Bool = false
    @Published private(set) var plans: [RCPlanOption] = [
        RCPlanOption(id: RCConfiguration.ProductIDs.monthly, title: "连续包月", badge: nil, priceDisplay: "¥12", subtitle: "随时可取消"),
        RCPlanOption(id: RCConfiguration.ProductIDs.yearly, title: "年度觉醒", badge: "最受欢迎", priceDisplay: "¥68", subtitle: "折合 ¥5.6 / 月"),
        RCPlanOption(id: RCConfiguration.ProductIDs.lifetime, title: "终身买断", badge: "永久解锁", priceDisplay: "¥148", subtitle: "一次解锁全版本 PRO 权益")
    ]
    @Published var lastErrorMessage: String?

    private let debugProKey = "awakening.debug.pro.unlocked"

    #if canImport(RevenueCat)
    private var rcProducts: [String: StoreProduct] = [:]
    #endif

    private override init() {
        super.init()
        configure()
    }

    func configure() {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: debugProKey) {
            hasPremium = true
        }
        #endif

        #if canImport(RevenueCat)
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
            hasPremium = info.entitlements[RCConfiguration.entitlementID]?.isActive == true
        } catch {
            lastErrorMessage = error.localizedDescription
        }
        #endif
    }

    func loadProducts() async {
        #if canImport(RevenueCat)
        guard Purchases.isConfigured else { return }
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
        if Purchases.isConfigured, let product = rcProducts[productID] {
            do {
                let result = try await Purchases.shared.purchase(product: product)
                if result.userCancelled {
                    throw PurchaseError.userCancelled
                }
                hasPremium = result.customerInfo.entitlements[RCConfiguration.entitlementID]?.isActive == true
                return
            } catch let err as PurchaseError {
                throw err
            } catch {
                throw PurchaseError.purchaseFailed(error.localizedDescription)
            }
        }
        #endif

        #if DEBUG
        // Local DEBUG simulation when RevenueCat SPM / API key is not yet attached
        try await Task.sleep(nanoseconds: 350_000_000)
        hasPremium = true
        UserDefaults.standard.set(true, forKey: debugProKey)
        #else
        throw PurchaseError.productNotFound
        #endif
    }

    func restorePurchases() async throws {
        isRestoring = true
        defer { isRestoring = false }

        #if canImport(RevenueCat)
        if Purchases.isConfigured {
            do {
                let info = try await Purchases.shared.restorePurchases()
                hasPremium = info.entitlements[RCConfiguration.entitlementID]?.isActive == true
                return
            } catch {
                throw PurchaseError.restoreFailed(error.localizedDescription)
            }
        }
        #endif

        #if DEBUG
        hasPremium = UserDefaults.standard.bool(forKey: debugProKey)
        #endif
    }
}

#if canImport(RevenueCat)
extension RCPurchaseManager: PurchasesDelegate {
    nonisolated func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        let active = customerInfo.entitlements[RCConfiguration.entitlementID]?.isActive == true
        Task { @MainActor in
            self.hasPremium = active
        }
    }
}
#endif
