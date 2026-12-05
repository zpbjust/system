import AppIntents
import Foundation

@available(iOS 16.0, *)
struct CompleteMissionIntent: AppIntent {
    static var title: LocalizedStringResource = "完成今日觉醒协议"
    static var description = IntentDescription("通过 Siri 语音快捷核验并结算今日觉醒任务。")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "任务关键词", default: "")
    var missionKeyword: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = AwakeningStore.shared
        store.checkDayRolloverIfNeeded()
        let reply = store.completeMissionByTitleQuery(missionKeyword)
        return .result(dialog: IntentDialog(stringLiteral: reply))
    }
}

@available(iOS 16.0, *)
struct HostStatusIntent: AppIntent {
    static var title: LocalizedStringResource = "查询宿主状态"
    static var description = IntentDescription("查看当前觉醒等级、连胜天数与今日协议进度。")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = AwakeningStore.shared
        store.checkDayRolloverIfNeeded()
        let done = store.completedDailyCount
        let total = store.dailyMissions.count
        let reply = "\(store.profile.codename)，当前等级 Lv.\(store.profile.level)（\(store.profile.activeTitle)），连续连接 \(store.profile.streakDays) 天，今日协议进度 \(done) / \(total)，可用积分 \(store.profile.coins)。"
        return .result(dialog: IntentDialog(stringLiteral: reply))
    }
}

@available(iOS 16.0, *)
struct AwakeningShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CompleteMissionIntent(),
            phrases: [
                "完成\(.applicationName)任务",
                "在\(.applicationName)打卡"
            ],
            shortTitle: "完成觉醒协议",
            systemImageName: "bolt.shield"
        )
        AppShortcut(
            intent: HostStatusIntent(),
            phrases: [
                "查询\(.applicationName)状态",
                "查看\(.applicationName)进度"
            ],
            shortTitle: "查询宿主状态",
            systemImageName: "waveform.path.ecg"
        )
    }
}
