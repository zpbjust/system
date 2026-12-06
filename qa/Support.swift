// Test doubles only. These files are never linked into the shipping iOS app.
import Foundation

final class CloudPersistenceManager {
    static let shared = CloudPersistenceManager()
    var snapshot: AwakeningSnapshot?
    var onRemoteChange: (() -> Void)?
    let isCloudSyncActive = false
    func setCloudSyncEnabled(_ enabled: Bool) {}
    func loadSnapshot() -> AwakeningSnapshot? { snapshot }
    func saveSnapshot(_ value: AwakeningSnapshot) { snapshot = value }
    func exportJSON(_ value: AwakeningSnapshot) -> String? {
        guard let data = try? JSONEncoder().encode(value) else { return nil }
        return String(data: data, encoding: .utf8)
    }
    func importJSON(_ text: String) -> AwakeningSnapshot? {
        guard let data = text.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(AwakeningSnapshot.self, from: data)
    }
}

@MainActor final class SensoryEngine {
    static let shared = SensoryEngine()
    func tapLight(enabled: Bool) {}
    func tapMedium(enabled: Bool) {}
    func triggerLevelUpHaptic(enabled: Bool) {}
    func playSciFiDing(frequency: Double = 880, enabled: Bool) {}
    func speak(_ text: String, persona: VoicePersona, enabled: Bool) {}
    func stopSpeaking() {}
}

@MainActor final class NotificationManager {
    static let shared = NotificationManager()
    func syncReminders(enabled: Bool, morningHour: Int, eveningHour: Int, codename: String) {}
}
