import Foundation
import UserNotifications

@MainActor
final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func syncReminders(enabled: Bool, morningHour: Int, eveningHour: Int, codename: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["awakening.morning", "awakening.evening"])
        guard enabled else { return }

        scheduleDaily(
            id: "awakening.morning",
            hour: morningHour,
            title: "觉醒系统 · 每日协议已下达",
            body: "叮——\(codename)，今日任务序列已刷新。等待你的接入。"
        )
        scheduleDaily(
            id: "awakening.evening",
            hour: eveningHour,
            title: "觉醒系统 · 连接窗口提醒",
            body: "\(codename)，请确认今日协议进度，维持连续连接不断档。"
        )
    }

    private func scheduleDaily(id: String, hour: Int, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
