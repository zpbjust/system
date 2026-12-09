import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif

@MainActor
final class LiveActivityManager {
    static let shared = LiveActivityManager()
    private init() {}
    private var pendingOperation: Task<Void, Never>?

    // Keep ending the old session ahead of creating or updating the next one.
    private func enqueue(_ operation: @escaping @MainActor () async -> Void) {
        let previous = pendingOperation
        pendingOperation = Task { @MainActor in
            await previous?.value
            await operation()
        }
    }

    func startOrUpdateFocusActivity(
        title: String,
        subtitle: String,
        endDate: Date,
        totalSeconds: Int,
        remainingSeconds: Int,
        isPaused: Bool,
        isFreeFocus: Bool,
        themeID: CyberThemeID
    ) {
        #if canImport(ActivityKit)
        guard #available(iOS 16.1, *) else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let themeHex: UInt32
        switch themeID {
        case .cyan: themeHex = 0x5CEEFF
        case .violet: themeHex = 0xE6B85C
        case .amber: themeHex = 0xFF3D5A
        case .emerald: themeHex = 0x2DFF7A
        }

        let state = AwakeningFocusAttributes.ContentState(
            title: title,
            subtitle: subtitle,
            endDate: endDate,
            totalSeconds: max(1, totalSeconds),
            isPaused: isPaused,
            remainingSeconds: max(0, remainingSeconds),
            themeHex: themeHex
        )

        enqueue {
            if let existing = Activity<AwakeningFocusAttributes>.activities.first,
               existing.attributes.isFreeFocus == isFreeFocus {
                if #available(iOS 16.2, *) {
                    await existing.update(ActivityContent(state: state, staleDate: endDate.addingTimeInterval(60)))
                } else {
                    await existing.update(using: state)
                }
                return
            }
            // Session kind is immutable ActivityAttributes, so switching kind needs a new activity.
            for activity in Activity<AwakeningFocusAttributes>.activities {
                if #available(iOS 16.2, *) {
                    await activity.end(nil, dismissalPolicy: .immediate)
                } else {
                    await activity.end(dismissalPolicy: .immediate)
                }
            }
            let attributes = AwakeningFocusAttributes(sessionID: UUID().uuidString, isFreeFocus: isFreeFocus)
            do {
                if #available(iOS 16.2, *) {
                    _ = try Activity<AwakeningFocusAttributes>.request(
                        attributes: attributes,
                        content: ActivityContent(state: state, staleDate: endDate.addingTimeInterval(60)),
                        pushType: nil
                    )
                } else {
                    _ = try Activity<AwakeningFocusAttributes>.request(attributes: attributes, contentState: state, pushType: nil)
                }
            } catch {
                // Gracefully ignore when Live Activities are unavailable or restricted.
            }
        }
        #endif
    }

    func endAllFocusActivities() {
        #if canImport(ActivityKit)
        guard #available(iOS 16.1, *) else { return }
        enqueue {
            for activity in Activity<AwakeningFocusAttributes>.activities {
                if #available(iOS 16.2, *) {
                    await activity.end(nil, dismissalPolicy: .immediate)
                } else {
                    await activity.end(dismissalPolicy: .immediate)
                }
            }
        }
        #endif
    }
}
