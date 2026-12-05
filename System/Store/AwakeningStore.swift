import Combine
import Foundation
import SwiftUI

enum MissionPhase: Equatable {
    case brief
    case confirm
    case reward(leveledUp: Bool, allClearBonus: Bool, earnedExp: Int)
    case allDone
}

enum ActiveOverlay: Equatable {
    case none
    case onboarding
    case protocols
    case hostArchive
    case store
    case history
    case vip
    case settings
}

struct ParticleBurstEvent: Equatable {
    let id: UUID = UUID()
    let expGain: Int
}

@MainActor
final class AwakeningStore: ObservableObject {
    static let shared = AwakeningStore()

    @Published var profile: HostProfile = HostProfile()
    @Published var templates: [MissionTemplate] = []
    @Published var todayInstances: [MissionInstance] = []
    @Published var dailyRecords: [DailyRecord] = []
    @Published var mainQuests: [MainQuest] = BuiltInCatalog.defaultMainQuests
    @Published var achievements: [AchievementItem] = BuiltInCatalog.defaultAchievements
    @Published var rewards: [RewardItem] = BuiltInCatalog.defaultRewards
    @Published var redemptions: [RedemptionRecord] = []

    @Published var selectedIndex: Int = 0
    @Published var phase: MissionPhase = .brief
    @Published var activeOverlay: ActiveOverlay = .none
    @Published var transmissionMessage: String = "叮——新任务已下达。等待宿主接取。"
    @Published var transmissionID: UUID = UUID()
    @Published var particleBurst: ParticleBurstEvent?
    @Published var bootPulseID: UUID = UUID()
    @Published var acceptPulseID: UUID = UUID()

    private var allClearClaimedDateKey: String = ""
    private let persistence = CloudPersistenceManager.shared

    var isCloudSyncActive: Bool { persistence.isCloudSyncActive }

    var palette: CyberPalette {
        profile.themeID.palette
    }

    var visibleMissions: [MissionInstance] {
        todayInstances.filter { $0.category == .daily || profile.enableRandomQuest }
    }

    var dailyMissions: [MissionInstance] {
        todayInstances.filter { $0.category == .daily }
    }

    var completedDailyCount: Int {
        dailyMissions.filter { $0.status == .completed }.count
    }

    var currentMission: MissionInstance? {
        let list = visibleMissions
        guard !list.isEmpty else { return nil }
        let idx = min(max(0, selectedIndex), list.count - 1)
        return list[idx]
    }

    init() {
        loadFromPersistence()
        persistence.onRemoteChange = { [weak self] in
            self?.loadFromPersistence()
        }
    }

    // MARK: - Logical Date Key (Respects 04:00 Reset Hour)

    func logicalDateKey(for date: Date = Date()) -> String {
        let cal = Calendar.current
        let shifted = cal.date(byAdding: .hour, value: -profile.dayResetHour, to: date) ?? date
        let comps = cal.dateComponents([.year, .month, .day], from: shifted)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    func logicalWeekday(for date: Date = Date()) -> Int {
        let cal = Calendar.current
        let shifted = cal.date(byAdding: .hour, value: -profile.dayResetHour, to: date) ?? date
        return cal.component(.weekday, from: shifted)
    }

    // MARK: - Load & Save

    func loadFromPersistence() {
        if let snap = persistence.loadSnapshot() {
            profile = snap.profile
            templates = snap.templates
            todayInstances = snap.todayInstances
            allClearClaimedDateKey = snap.allClearClaimedDateKey
            dailyRecords = snap.dailyRecords
            mainQuests = snap.mainQuests.isEmpty ? BuiltInCatalog.defaultMainQuests : snap.mainQuests
            achievements = snap.achievements.isEmpty ? BuiltInCatalog.defaultAchievements : snap.achievements
            rewards = snap.rewards.isEmpty ? BuiltInCatalog.defaultRewards : snap.rewards
            redemptions = snap.redemptions
            checkDayRolloverIfNeeded()
            if !profile.hasCompletedOnboarding {
                activeOverlay = .onboarding
            }
        } else {
            // Fresh install: seed defaults and show Story Prologue Onboarding
            let defaultPack = BuiltInCatalog.packs[0]
            templates = defaultPack.templates
            rewards = BuiltInCatalog.defaultRewards
            mainQuests = BuiltInCatalog.defaultMainQuests
            achievements = BuiltInCatalog.defaultAchievements
            profile.lastActiveDateKey = logicalDateKey()
            regenerateTodayInstances()
            activeOverlay = .onboarding
            save()
        }
    }

    func save() {
        let snap = AwakeningSnapshot(
            schemaVersion: 1,
            updatedAt: Date(),
            profile: profile,
            templates: templates,
            todayInstances: todayInstances,
            allClearClaimedDateKey: allClearClaimedDateKey,
            dailyRecords: dailyRecords,
            mainQuests: mainQuests,
            achievements: achievements,
            rewards: rewards,
            redemptions: redemptions
        )
        persistence.saveSnapshot(snap)
    }

    // MARK: - Daily Rollover & Streak Engine

    func checkDayRolloverIfNeeded() {
        let todayKey = logicalDateKey()
        guard !profile.lastActiveDateKey.isEmpty, profile.lastActiveDateKey != todayKey else {
            if todayInstances.isEmpty && !templates.isEmpty {
                regenerateTodayInstances()
            }
            return
        }

        // Archive previous day
        let prevKey = profile.lastActiveDateKey
        let prevDailies = todayInstances.filter { $0.category == .daily }
        let prevCompleted = prevDailies.filter { $0.status == .completed }
        let prevAllDone = !prevDailies.isEmpty && prevCompleted.count == prevDailies.count

        var usedShield = false
        if prevCompleted.isEmpty {
            if profile.autoUseShield && profile.shieldCount > 0 && profile.streakDays > 0 {
                profile.shieldCount -= 1
                usedShield = true
                postMessage("昨日未检测到完成信号，连接稳定器已自动生效，连续连接得以维持。")
            } else {
                profile.streakDays = 0
            }
        } else {
            profile.streakDays += 1
            profile.maxStreakDays = max(profile.maxStreakDays, profile.streakDays)
        }

        let record = DailyRecord(
            dateKey: prevKey,
            completedCount: prevCompleted.count,
            totalDailyCount: prevDailies.count,
            isAllClear: prevAllDone,
            usedShield: usedShield,
            earnedExp: prevCompleted.reduce(0) { $0 + $1.expReward } + (prevAllDone ? 20 : 0),
            earnedCoins: prevCompleted.reduce(0) { $0 + $1.coinReward } + (prevAllDone ? 10 : 0),
            completedTitles: todayInstances.filter { $0.status == .completed }.map(\.title),
            notes: todayInstances.filter { !$0.note.isEmpty }.map { "\($0.title)：\($0.note)" }
        )
        upsertDailyRecord(record)

        profile.totalActiveDays += 1
        profile.lastActiveDateKey = todayKey
        allClearClaimedDateKey = ""
        selectedIndex = 0
        phase = .brief
        regenerateTodayInstances()
        evaluateAchievements()
        save()
    }

    func regenerateTodayInstances() {
        let todayKey = logicalDateKey()
        let weekday = logicalWeekday()

        let activeTemplates = templates
            .filter { $0.isActive && $0.applies(onWeekday: weekday) }
            .sorted { $0.sortOrder < $1.sortOrder }

        var newInstances: [MissionInstance] = activeTemplates.map { tpl in
            MissionInstance(
                dateKey: todayKey,
                templateID: tpl.id,
                title: tpl.title,
                shortCode: tpl.shortCode,
                detail: tpl.detail,
                objectiveHint: tpl.objectiveHint,
                category: .daily,
                attribute: tpl.attribute,
                difficulty: tpl.difficulty,
                expReward: tpl.difficulty.expReward,
                coinReward: tpl.difficulty.coinReward,
                attrReward: tpl.difficulty.attrReward,
                status: .pending,
                note: ""
            )
        }

        if profile.enableRandomQuest {
            let dayHash = abs(todayKey.hashValue)
            let seed = BuiltInCatalog.randomQuests[dayHash % BuiltInCatalog.randomQuests.count]
            newInstances.append(
                MissionInstance(
                    dateKey: todayKey,
                    templateID: nil,
                    title: seed.title,
                    shortCode: "突发支线",
                    detail: seed.detail,
                    objectiveHint: seed.hint,
                    category: .random,
                    attribute: seed.attribute,
                    difficulty: .light,
                    expReward: 15,
                    coinReward: 10,
                    attrReward: 1,
                    status: .pending,
                    note: ""
                )
            )
        }

        todayInstances = newInstances
    }

    // MARK: - Onboarding Binding

    func completeOnboarding(codename: String, pack: AwakeningPack) {
        let trimmed = codename.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            profile.codename = trimmed
        }
        profile.hasCompletedOnboarding = true
        profile.lastActiveDateKey = logicalDateKey()
        templates = pack.templates
        allClearClaimedDateKey = ""
        selectedIndex = 0
        phase = .brief
        regenerateTodayInstances()
        unlockAchievement(id: "ach_awaken")
        activeOverlay = .none
        bootPulseID = UUID()
        SensoryEngine.shared.playSciFiDing(frequency: 988, enabled: profile.enableSFX)
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        postMessage("叮——系统绑定完成，已载入「\(pack.name)」协议包。等待宿主接取。")
        SensoryEngine.shared.speak("神经连接稳定。首批每日协议已下达，等待宿主接取。", persona: profile.voicePersona, enabled: profile.enableVoice)
        save()
    }

    // MARK: - Mission Actions

    func selectMission(at index: Int) {
        let list = visibleMissions
        guard index >= 0 && index < list.count else { return }
        selectedIndex = index
        phase = .brief
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        let m = list[index]
        switch m.status {
        case .completed:
            postMessage("任务已归档。奖励与记录已计入宿主档案。")
        case .accepted:
            postMessage("任务正在执行中。完成现实目标后，回来提交核验。")
        case .pending:
            postMessage("叮——任务投影已展开，等待宿主接取。")
        }
    }

    func acceptCurrentMission() {
        guard let cur = currentMission,
              let realIdx = todayInstances.firstIndex(where: { $0.id == cur.id }) else { return }
        todayInstances[realIdx].status = .accepted
        acceptPulseID = UUID()
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 660, enabled: profile.enableSFX)
        postMessage("任务已接取。去现实世界完成目标，系统等待你的归来。")
        save()
    }

    func openConfirmPhase() {
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        phase = .confirm
    }

    func cancelConfirmPhase() {
        phase = .brief
    }

    func completeCurrentMission(note: String) {
        guard let cur = currentMission,
              let realIdx = todayInstances.firstIndex(where: { $0.id == cur.id }),
              todayInstances[realIdx].status != .completed else { return }

        todayInstances[realIdx].status = .completed
        todayInstances[realIdx].note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        todayInstances[realIdx].completedAt = Date()

        let mission = todayInstances[realIdx]
        var totalExp = mission.expReward
        var totalCoins = mission.coinReward

        // Check All-Clear Bonus
        let todayKey = logicalDateKey()
        var allClearBonus = false
        let dailies = dailyMissions
        if !dailies.isEmpty && dailies.allSatisfy({ $0.status == .completed }) && allClearClaimedDateKey != todayKey {
            allClearClaimedDateKey = todayKey
            totalExp += 20
            totalCoins += 10
            allClearBonus = true
        }

        // First completion today bumps streak if currently 0
        if profile.streakDays == 0 && mission.category == .daily {
            profile.streakDays = 1
            profile.maxStreakDays = max(profile.maxStreakDays, 1)
        }

        profile.totalCompletedCount += 1
        let leveledUp = grantRewards(exp: totalExp, coins: totalCoins, attribute: mission.attribute, attrAmount: mission.attrReward)

        syncTodayRecord()
        evaluateAchievements()

        phase = .reward(leveledUp: leveledUp, allClearBonus: allClearBonus, earnedExp: totalExp)
        particleBurst = ParticleBurstEvent(expGain: totalExp)

        if leveledUp {
            SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
            SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: profile.enableSFX)
            postMessage("叮——等级突破！晋升 Lv.\(String(format: "%02d", profile.level))（\(profile.rankTitle)）。")
            SensoryEngine.shared.speak("检测到能量突破。恭喜宿主，晋升为\(profile.rankTitle)。", persona: profile.voicePersona, enabled: profile.enableVoice)
        } else if allClearBonus {
            SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
            SensoryEngine.shared.playSciFiDing(frequency: 988, enabled: profile.enableSFX)
            postMessage("叮——今日每日协议全部达成！全勤额外加成已汇入宿主档案。")
            SensoryEngine.shared.speak("今日协议全部达成，全勤奖励已到账。", persona: profile.voicePersona, enabled: profile.enableVoice)
        } else {
            SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
            SensoryEngine.shared.playSciFiDing(frequency: 880, enabled: profile.enableSFX)
            postMessage("叮——任务完成。\(mission.attribute.rawValue) +\(mission.attrReward)，奖励已到账。")
            SensoryEngine.shared.speak("任务完成，奖励已到账。", persona: profile.voicePersona, enabled: profile.enableVoice)
        }

        save()
    }

    func completeMissionByTitleQuery(_ query: String) -> String {
        let lower = query.lowercased()
        guard let idx = visibleMissions.firstIndex(where: { $0.status != .completed && ($0.title.lowercased().contains(lower) || $0.shortCode.lowercased().contains(lower)) }) else {
            if let firstPending = visibleMissions.firstIndex(where: { $0.status != .completed }) {
                selectedIndex = firstPending
                let name = visibleMissions[firstPending].title
                completeCurrentMission(note: "通过 Siri 语音快捷核验")
                return "已为宿主结算「\(name)」，当前等级 Lv.\(profile.level)，积分 \(profile.coins)。"
            }
            return "今日所有协议均已结算完成。"
        }
        selectedIndex = idx
        let name = visibleMissions[idx].title
        completeCurrentMission(note: "通过 Siri 语音快捷核验")
        return "叮——「\(name)」已结算完成！当前 Lv.\(profile.level)，积分 \(profile.coins)。"
    }

    func advanceToNextMission() {
        let list = visibleMissions
        if let nextIdx = list.firstIndex(where: { $0.status != .completed }) {
            selectedIndex = nextIdx
            phase = .brief
            postMessage("下一项任务已展开，等待宿主指令。")
        } else {
            phase = .allDone
            postMessage("今日协议全部达成。宿主，明日继续。")
        }
    }

    func returnToArchiveView() {
        selectedIndex = 0
        phase = .brief
    }

    // MARK: - Rewards, Leveling, Main Quests, Achievements

    @discardableResult
    private func grantRewards(exp: Int, coins: Int, attribute: AttributeType?, attrAmount: Int) -> Bool {
        var leveledUp = false
        profile.currentExp += exp
        profile.totalExp += exp
        profile.coins += coins
        if let attr = attribute, attrAmount > 0 {
            profile.attributes[attr, default: 0] += attrAmount
        }
        while profile.currentExp >= profile.expNeededForNextLevel() {
            profile.currentExp -= profile.expNeededForNextLevel()
            profile.level += 1
            leveledUp = true
            profile.activeTitle = profile.rankTitle
        }
        return leveledUp
    }

    func mainQuestProgress(_ quest: MainQuest) -> Int {
        switch quest.targetType {
        case .streakDays:
            return max(profile.streakDays, profile.maxStreakDays)
        case .totalCompleted:
            return profile.totalCompletedCount
        case .anyAttributeReach:
            return profile.attributes.values.max() ?? 0
        case .allAttributesReach:
            return profile.attributes.values.min() ?? 0
        case .allClearDays:
            return dailyRecords.filter(\.isAllClear).count
        case .redemptionsCount:
            return redemptions.count
        }
    }

    func claimMainQuest(_ quest: MainQuest) {
        guard let idx = mainQuests.firstIndex(where: { $0.id == quest.id }),
              !mainQuests[idx].isClaimed,
              mainQuestProgress(quest) >= quest.targetValue else { return }
        mainQuests[idx].isClaimed = true
        profile.activeTitle = quest.titleReward
        let leveledUp = grantRewards(exp: quest.expReward, coins: quest.coinReward, attribute: nil, attrAmount: 0)
        SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: profile.enableSFX)
        postMessage("叮——阶段试炼「\(quest.title)」达成！解锁称号「\(quest.titleReward)」\(leveledUp ? "并晋升 Lv.\(profile.level)" : "")。")
        save()
    }

    private func evaluateAchievements() {
        if profile.hasCompletedOnboarding { unlockAchievement(id: "ach_awaken") }
        if profile.totalCompletedCount >= 1 { unlockAchievement(id: "ach_first_done") }
        if dailyRecords.contains(where: \.isAllClear) { unlockAchievement(id: "ach_all_clear") }
        if max(profile.streakDays, profile.maxStreakDays) >= 7 { unlockAchievement(id: "ach_streak_7") }
        if max(profile.streakDays, profile.maxStreakDays) >= 30 { unlockAchievement(id: "ach_streak_30") }
        if profile.level >= 5 { unlockAchievement(id: "ach_level_5") }
        if profile.level >= 10 { unlockAchievement(id: "ach_level_10") }
        if (profile.attributes.values.max() ?? 0) >= 50 { unlockAchievement(id: "ach_attr_50") }
        if !redemptions.isEmpty { unlockAchievement(id: "ach_store_1") }
        if profile.totalCompletedCount >= 100 { unlockAchievement(id: "ach_done_100") }
    }

    private func unlockAchievement(id: String) {
        guard let idx = achievements.firstIndex(where: { $0.id == id }), !achievements[idx].isUnlocked else { return }
        achievements[idx].isUnlocked = true
        achievements[idx].unlockedAt = Date()
    }

    func equipTitle(_ title: String) {
        profile.activeTitle = title
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        postMessage("宿主称号已切换为「\(title)」。")
        save()
    }

    // MARK: - Protocol Management (Add / Edit / Pause / Delete)

    func canAddMoreProtocols(isPro: Bool) -> Bool {
        isPro || templates.filter(\.isActive).count < 4
    }

    func saveTemplate(_ template: MissionTemplate, isNew: Bool) {
        if isNew {
            var copy = template
            copy.sortOrder = templates.count
            templates.insert(copy, at: 0)
            // Also inject into today's list if it applies today
            if copy.isActive && copy.applies(onWeekday: logicalWeekday()) {
                let instance = MissionInstance(
                    dateKey: logicalDateKey(),
                    templateID: copy.id,
                    title: copy.title,
                    shortCode: copy.shortCode,
                    detail: copy.detail,
                    objectiveHint: copy.objectiveHint,
                    category: .daily,
                    attribute: copy.attribute,
                    difficulty: copy.difficulty,
                    expReward: copy.difficulty.expReward,
                    coinReward: copy.difficulty.coinReward,
                    attrReward: copy.difficulty.attrReward,
                    status: .pending,
                    note: ""
                )
                todayInstances.insert(instance, at: 0)
            }
            postMessage("叮——新协议「\(copy.title)」已录入每日序列。")
        } else if let idx = templates.firstIndex(where: { $0.id == template.id }) {
            templates[idx] = template
            if let instIdx = todayInstances.firstIndex(where: { $0.templateID == template.id && $0.status != .completed }) {
                todayInstances[instIdx].title = template.title
                todayInstances[instIdx].shortCode = template.shortCode
                todayInstances[instIdx].detail = template.detail
                todayInstances[instIdx].objectiveHint = template.objectiveHint
                todayInstances[instIdx].attribute = template.attribute
                todayInstances[instIdx].difficulty = template.difficulty
                todayInstances[instIdx].expReward = template.difficulty.expReward
                todayInstances[instIdx].coinReward = template.difficulty.coinReward
                todayInstances[instIdx].attrReward = template.difficulty.attrReward
            }
            postMessage("协议「\(template.title)」已更新。")
        }
        save()
    }

    func toggleTemplateActive(_ template: MissionTemplate) {
        guard let idx = templates.firstIndex(where: { $0.id == template.id }) else { return }
        templates[idx].isActive.toggle()
        if !templates[idx].isActive {
            todayInstances.removeAll { $0.templateID == template.id && $0.status != .completed }
        } else if templates[idx].applies(onWeekday: logicalWeekday()),
                  !todayInstances.contains(where: { $0.templateID == template.id }) {
            let t = templates[idx]
            todayInstances.insert(
                MissionInstance(
                    dateKey: logicalDateKey(),
                    templateID: t.id,
                    title: t.title,
                    shortCode: t.shortCode,
                    detail: t.detail,
                    objectiveHint: t.objectiveHint,
                    category: .daily,
                    attribute: t.attribute,
                    difficulty: t.difficulty,
                    expReward: t.difficulty.expReward,
                    coinReward: t.difficulty.coinReward,
                    attrReward: t.difficulty.attrReward
                ),
                at: 0
            )
        }
        save()
    }

    func deleteTemplate(_ template: MissionTemplate) {
        templates.removeAll { $0.id == template.id }
        todayInstances.removeAll { $0.templateID == template.id && $0.status != .completed }
        save()
    }

    // MARK: - System Store (Redeem & Custom Rewards)

    func canAddMoreRewards(isPro: Bool) -> Bool {
        isPro || rewards.count < 4
    }

    func addReward(title: String, cost: Int, note: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let item = RewardItem(
            title: trimmed,
            costCoins: max(10, cost),
            note: note.isEmpty ? "宿主自定现实奖励" : note,
            sortOrder: rewards.count
        )
        rewards.append(item)
        save()
    }

    func deleteReward(_ item: RewardItem) {
        rewards.removeAll { $0.id == item.id }
        save()
    }

    func redeemReward(_ item: RewardItem) -> Bool {
        guard profile.coins >= item.costCoins else { return false }
        profile.coins -= item.costCoins
        redemptions.insert(RedemptionRecord(rewardTitle: item.title, costCoins: item.costCoins), at: 0)
        evaluateAchievements()
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 784, enabled: profile.enableSFX)
        postMessage("积分已扣除，现实奖励「\(item.title)」已核发。宿主请安心享用。")
        SensoryEngine.shared.speak("现实奖励核发成功，宿主请安心享用。", persona: profile.voicePersona, enabled: profile.enableVoice)
        save()
        return true
    }

    func buyShield() -> Bool {
        guard profile.coins >= 100, profile.shieldCount < 3 else { return false }
        profile.coins -= 100
        profile.shieldCount += 1
        redemptions.insert(RedemptionRecord(rewardTitle: "连接稳定器（系统道具）", costCoins: 100), at: 0)
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 920, enabled: profile.enableSFX)
        postMessage("系统道具「连接稳定器」已入库，将为你守护连续连接。")
        save()
        return true
    }

    // MARK: - History Record Sync & JSON Backup

    private func syncTodayRecord() {
        let key = logicalDateKey()
        let dailies = dailyMissions
        let doneDailies = dailies.filter { $0.status == .completed }
        let allCompleted = todayInstances.filter { $0.status == .completed }
        let isAllClear = !dailies.isEmpty && doneDailies.count == dailies.count

        let rec = DailyRecord(
            dateKey: key,
            completedCount: doneDailies.count,
            totalDailyCount: dailies.count,
            isAllClear: isAllClear,
            usedShield: false,
            earnedExp: allCompleted.reduce(0) { $0 + $1.expReward } + (isAllClear ? 20 : 0),
            earnedCoins: allCompleted.reduce(0) { $0 + $1.coinReward } + (isAllClear ? 10 : 0),
            completedTitles: allCompleted.map(\.title),
            notes: allCompleted.filter { !$0.note.isEmpty }.map { "\($0.title)：\($0.note)" }
        )
        upsertDailyRecord(rec)
    }

    private func upsertDailyRecord(_ record: DailyRecord) {
        if let idx = dailyRecords.firstIndex(where: { $0.dateKey == record.dateKey }) {
            dailyRecords[idx] = record
        } else {
            dailyRecords.append(record)
        }
    }

    func exportBackupJSON() -> String? {
        let snap = AwakeningSnapshot(
            schemaVersion: 1,
            updatedAt: Date(),
            profile: profile,
            templates: templates,
            todayInstances: todayInstances,
            allClearClaimedDateKey: allClearClaimedDateKey,
            dailyRecords: dailyRecords,
            mainQuests: mainQuests,
            achievements: achievements,
            rewards: rewards,
            redemptions: redemptions
        )
        return persistence.exportJSON(snap)
    }

    func importBackupJSON(_ json: String) -> Bool {
        guard let snap = persistence.importJSON(json) else { return false }
        persistence.saveSnapshot(snap)
        loadFromPersistence()
        postMessage("叮——宿主档案已从备份恢复。")
        return true
    }

    func syncNotifications() {
        NotificationManager.shared.syncReminders(
            enabled: profile.reminderEnabled,
            morningHour: profile.morningReminderHour,
            eveningHour: profile.eveningReminderHour,
            codename: profile.codename
        )
    }

    func postMessage(_ text: String) {
        transmissionMessage = text
        transmissionID = UUID()
    }
}
