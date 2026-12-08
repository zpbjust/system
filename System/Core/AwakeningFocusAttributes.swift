import Foundation

#if canImport(ActivityKit)
import ActivityKit

@available(iOS 16.1, *)
struct AwakeningFocusAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var title: String
        var subtitle: String
        var endDate: Date
        var totalSeconds: Int
        var isPaused: Bool
        var remainingSeconds: Int
        var themeHex: UInt32
    }

    var sessionID: String
    var isFreeFocus: Bool
}
#endif
