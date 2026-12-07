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

    func syncReminders(
        globalEnabled: Bool,
        eveningHour: Int,
        codename: String,
        templates: [MissionTemplate]
    ) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let managedIDs = requests
                .map(\.identifier)
                .filter { $0.hasPrefix("awakening.") }
            center.removePendingNotificationRequests(withIdentifiers: managedIDs)

            guard globalEnabled else { return }

            // 1. Per-mission custom time reminders (respecting each mission's repeatWeekdays)
            for tpl in templates where tpl.isActive && tpl.reminderEnabled {
                let weekdays = tpl.repeatWeekdays.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : tpl.repeatWeekdays
                if weekdays.count == 7 {
                    Self.schedule(
                        id: "awakening.mission.\(tpl.id.uuidString).daily",
                        weekday: nil,
                        hour: tpl.reminderHour,
                        minute: tpl.reminderMinute,
                        title: "觉醒系统 · 协议提醒",
                        body: "叮——\(codename)，协议「\(tpl.title)」执行时间已到，等待你的接入。"
                    )
                } else {
                    for day in weekdays {
                        Self.schedule(
                            id: "awakening.mission.\(tpl.id.uuidString).w\(day)",
                            weekday: day,
                            hour: tpl.reminderHour,
                            minute: tpl.reminderMinute,
                            title: "觉醒系统 · 协议提醒",
                            body: "叮——\(codename)，协议「\(tpl.title)」执行时间已到，等待你的接入。"
                        )
                    }
                }
            }

            // 2. Evening streak-guard fallback reminder
            Self.schedule(
                id: "awakening.evening.guard",
                weekday: nil,
                hour: eveningHour,
                minute: 0,
                title: "觉醒系统 · 晚间防断连预警",
                body: "\(codename)，请确认今日协议进度，维持连续连接不断档。"
            )
        }
    }

    private nonisolated static func schedule(
        id: String,
        weekday: Int?,
        hour: Int,
        minute: Int,
        title: String,
        body: String
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var comps = DateComponents()
        comps.weekday = weekday
        comps.hour = hour
        comps.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
