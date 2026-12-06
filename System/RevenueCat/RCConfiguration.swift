import Foundation

/// RevenueCat Configuration — aligned with sibling project conventions.
/// Public iOS SDK key for the Awakening App Store app (not a secret API key).
struct RCConfiguration {
    static let apiKey = "appl_FXOvsjnAcNMDwRFmPSyGAXVYEhb"

    struct ProductIDs {
        static let monthly = "system_month"
        static let yearly = "system_year"
        static let lifetime = "system_lifecycle"

        static var all: [String] {
            [monthly, yearly, lifetime]
        }
    }

    static let entitlementID = "system_pro"
    // PrivacyPolicyOverlay is bundled; no network-dependent privacy link.
    static let termsOfServiceURL = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"

    #if DEBUG
    static let enableDebugLogs = true
    #else
    static let enableDebugLogs = false
    #endif
}
