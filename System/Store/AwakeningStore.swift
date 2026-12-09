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
    case focusMode
    case commandCenter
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

    @Published private(set) var systemDialog: SystemDialog?
    private var systemDialogAction: (() -> Void)?
    @Published private(set) var cloudSyncRequested = UserDefaults.standard.bool(forKey: "awakening.cloud.user.enabled")

    @Published var profile: HostProfile = HostProfile()
    @Published var templates: [MissionTemplate] = []
    @Published var todayInstances: [MissionInstance] = []
    @Published var dailyRecords: [DailyRecord] = []
    @Published var mainQuests: [MainQuest] = BuiltInCatalog.defaultMainQuests
    @Published var achievements: [AchievementItem] = BuiltInCatalog.defaultAchievements
    @Published var rewards: [RewardItem] = BuiltInCatalog.defaultRewards
    @Published var redemptions: [RedemptionRecord] = []
    @Published var weeklyBoss: WeeklyBossState = AwakeningStore.makeWeeklyBoss(for: Date())
    @Published var emergencyDirective: EmergencyDirective? = nil
    @Published var detoxProtocols: [DetoxProtocol] = []
    @Published var focusSessions: [FocusSessionRecord] = []
    @Published var neuralLogs: [DailyNeuralLog] = []

    // Free Focus (Standalone Pomodoro / Flow) State
    @Published var isFreeFocusMode: Bool = false
    @Published var freeFocusDurationMinutes: Int = 25

    @Published var selectedIndex: Int = 0
    @Published var phase: MissionPhase = .brief
    @Published var activeOverlay: ActiveOverlay = .none
    @Published var paywallReturnOverlay: ActiveOverlay = .none
    @Published var previewThemeID: CyberThemeID?
    @Published var previewThemeSecondsLeft: Int = 0
    @Published var ambientSound: AmbientSoundType = .off
    @Published private(set) var previewingFocusSound: AmbientSoundType?
    private var focusSoundPreviewTask: Task<Void, Never>?
    private var focusSoundPreviewID: UUID?
    @Published var transmissionMessage: String = "叮——新任务已下达。等待宿主接取。"
    @Published var transmissionID: UUID = UUID()
    @Published var particleBurst: ParticleBurstEvent?
    @Published var bootPulseID: UUID = UUID()
    @Published var acceptPulseID: UUID = UUID()

    // Countdown Timer State (Background-safe via target end timestamp)
    @Published var activeTimerMissionID: UUID?
    @Published var timerTotalSeconds: Int = 0
    @Published var timerRemainingSeconds: Int = 0
    @Published var timerIsRunning: Bool = false
    @Published var timerFinishedMissionID: UUID?

    private var timerEndDate: Date?
    private var freeFocusSessionID: UUID?
    private var timerCancellable: AnyCancellable?
    private var themePreviewTask: Task<Void, Never>?

    private var allClearClaimedDateKey: String = ""
    private let persistence = CloudPersistenceManager.shared

    var isCloudSyncActive: Bool { persistence.isCloudSyncActive }

    @Published private(set) var hasProAccess = false

    var effectiveVoicePersona: VoicePersona { hasProAccess ? profile.voicePersona : .calm }

    func applyProAccess(_ enabled: Bool, now: Date = Date()) {
        hasProAccess = enabled
        UserDefaults.standard.set(enabled, forKey: "awakening.pro.access.cached")
        persistence.setCloudSyncEnabled(enabled && cloudSyncRequested)
        guard enabled else {
            if ambientSound != .off || previewingFocusSound != nil { setAmbientSound(.off) }
            save()
            return
        }
        let components = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: now)
        let month = String(format: "%04d-%02d", components.year ?? 2026, components.month ?? 1)
        if profile.lastProGiftMonth != month {
            profile.lastProGiftMonth = month
            profile.shieldCount = min(3, profile.shieldCount + 1)
            save()
            postMessage("PRO 月度护航已发放：连接稳定器 +1（最多持有 3 张）。")
        }
        save()
    }

    var palette: CyberPalette {
        if let preview = previewThemeID { return preview.palette }
        return (hasProAccess ? profile.themeID : .cyan).palette
    }

    var visibleMissions: [MissionInstance] {
        let dailies = dailyMissions
        if profile.scenarioMode == .lowBattery {
            return dailies
        }
        let randoms = profile.enableRandomQuest ? todayInstances.filter { $0.category == .random } : []
        return dailies + randoms
    }

    var dailyMissions: [MissionInstance] {
        let all = todayInstances.filter { $0.category == .daily }
        if profile.scenarioMode == .lowBattery, let anchor = all.first {
            return [anchor]
        }
        return all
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
            rewards = snap.rewards
            redemptions = snap.redemptions
            weeklyBoss = snap.weeklyBoss ?? Self.makeWeeklyBoss(for: Date())
            emergencyDirective = snap.emergencyDirective
            detoxProtocols = snap.detoxProtocols
            focusSessions = snap.focusSessions
            neuralLogs = snap.neuralLogs
            ensureCurrentWeeklyBoss()
            clearExpiredEmergencyIfNeeded()
            SensoryEngine.shared.isButtonSoundEnabled = profile.enableButtonSound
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
            weeklyBoss = Self.makeWeeklyBoss(for: Date())
            detoxProtocols = [
                DetoxProtocol(title: BuiltInCatalog.defaultDetoxTitles[0], startedAt: Date())
            ]
            profile.lastActiveDateKey = logicalDateKey()
            SensoryEngine.shared.isButtonSoundEnabled = profile.enableButtonSound
            regenerateTodayInstances()
            activeOverlay = .onboarding
            save()
        }
    }

    @discardableResult
    func save() -> Bool {
        let name = profile.codename.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.codename = name.isEmpty ? "宿主 0001" : String(name.prefix(12))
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
            redemptions: redemptions,
            weeklyBoss: weeklyBoss,
            emergencyDirective: emergencyDirective,
            detoxProtocols: detoxProtocols,
            focusSessions: focusSessions,
            neuralLogs: neuralLogs
        )
        return persistence.saveSnapshot(snap)
    }

    func finishEditing() {
        #if canImport(UIKit)
        BackgroundKeyboardDismissalCoordinator.dismissInActiveWindows()
        #endif
    }

    func showSuccess(_ message: String, title: String = "保存成功") {
        finishEditing()
        systemDialogAction = nil
        systemDialog = SystemDialog(kind: .success, title: title, message: message)
    }

    func showInformation(_ title: String, message: String) {
        finishEditing()
        systemDialogAction = nil
        systemDialog = SystemDialog(kind: .information, title: title, message: message)
    }

    func confirmDeletion(title: String, message: String, action: @escaping () -> Void) {
        finishEditing()
        systemDialogAction = action
        systemDialog = SystemDialog(kind: .destructive, title: title, message: message)
    }

    func cancelSystemDialog() {
        systemDialog = nil
        systemDialogAction = nil
    }

    func confirmSystemDialog() {
        let action = systemDialogAction
        cancelSystemDialog()
        action?()
    }

    @discardableResult
    func saveWithFeedback(_ message: String = "修改已保存到本机。", title: String = "保存成功") -> Bool {
        finishEditing()
        guard save() else {
            showInformation("保存失败", message: "本次修改未能保存，请重试。")
            return false
        }
        showSuccess(message, title: title)
        return true
    }

    @discardableResult
    func setCloudSyncRequested(_ enabled: Bool) -> Bool {
        guard !enabled || hasProAccess else {
            openPaywall(from: .settings)
            return false
        }
        cloudSyncRequested = enabled
        UserDefaults.standard.set(enabled, forKey: "awakening.cloud.user.enabled")
        persistence.setCloudSyncEnabled(enabled && hasProAccess)
        return save()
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

        // A logical day is credited on its first daily completion, never on entry.
        let prevKey = profile.lastActiveDateKey
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        guard let previousDate = formatter.date(from: prevKey),
              let todayDate = formatter.date(from: todayKey), previousDate < todayDate else { return }
        let dayGap = Calendar.current.dateComponents([.day], from: previousDate, to: todayDate).day ?? 1
        let prevDailies = todayInstances.filter { $0.category == .daily }
        let prevCompleted = prevDailies.filter { $0.status == .completed }
        let prevAllDone = !prevDailies.isEmpty && prevCompleted.count == prevDailies.count

        func protectMissedDay() -> Bool {
            guard profile.streakDays > 0 else { return false }
            guard profile.autoUseShield, profile.shieldCount > 0 else {
                profile.streakDays = 0
                return false
            }
            profile.shieldCount -= 1
            postMessage("未检测到完成信号，连接稳定器已自动生效，连续连接得以维持。")
            return true
        }
        let usedShield = prevCompleted.isEmpty ? protectMissedDay() : false
        let allCompleted = todayInstances.filter { $0.status == .completed }

        let record = DailyRecord(
            dateKey: prevKey,
            completedCount: prevCompleted.count,
            totalDailyCount: prevDailies.count,
            isAllClear: prevAllDone,
            usedShield: usedShield,
            earnedExp: allCompleted.reduce(0) { $0 + $1.expReward } + (allClearClaimedDateKey == prevKey ? 20 : 0),
            earnedCoins: allCompleted.reduce(0) { $0 + $1.coinReward } + (allClearClaimedDateKey == prevKey ? 10 : 0),
            completedTitles: todayInstances.filter { $0.status == .completed }.map(\.title),
            notes: todayInstances.filter { !$0.note.isEmpty }.map { "\($0.title)：\($0.note)" }
        )
        upsertDailyRecord(record)

        // Every missed day must consume its own shield; one launch cannot bridge a gap.
        if dayGap > 1 {
            for offset in 1..<dayGap {
                guard let missedDate = Calendar.current.date(byAdding: .day, value: offset, to: previousDate) else { continue }
                let key = formatter.string(from: missedDate)
                let shield = protectMissedDay()
                upsertDailyRecord(DailyRecord(dateKey: key, completedCount: 0,
                    totalDailyCount: templates.filter { $0.isActive && $0.applies(onWeekday: Calendar.current.component(.weekday, from: missedDate)) }.count,
                    isAllClear: false, usedShield: shield, earnedExp: 0, earnedCoins: 0, completedTitles: [], notes: []))
            }
        }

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
                durationMinutes: tpl.durationMinutes,
                healthMetric: tpl.healthMetric,
                healthTarget: tpl.healthTarget,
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
            profile.codename = String(trimmed.prefix(12))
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
        SensoryEngine.shared.speak(clip: .bindDone, persona: effectiveVoicePersona, enabled: profile.enableVoice)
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
              cur.status == .pending,
              let realIdx = todayInstances.firstIndex(where: { $0.id == cur.id }) else { return }
        todayInstances[realIdx].status = .accepted
        acceptPulseID = UUID()
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 660, enabled: profile.enableSFX)
        SensoryEngine.shared.speak(clip: .accept, persona: effectiveVoicePersona, enabled: profile.enableVoice && hasProAccess)
        postMessage("任务已接取。去现实世界完成目标，系统等待你的归来。")
        save()
    }

    func openConfirmPhase() {
        guard currentMission?.status == .accepted else { return }
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        phase = .confirm
    }

    func cancelConfirmPhase() {
        phase = .brief
    }

    func completeCurrentMission(note: String) {
        guard let cur = currentMission,
              let realIdx = todayInstances.firstIndex(where: { $0.id == cur.id }),
              todayInstances[realIdx].status == .accepted else { return }

        let firstDailyCompletion = cur.category == .daily && completedDailyCount == 0

        todayInstances[realIdx].status = .completed
        todayInstances[realIdx].note = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        todayInstances[realIdx].completedAt = Date()

        let usedTimerForMission = (activeTimerMissionID == todayInstances[realIdx].id || timerFinishedMissionID == todayInstances[realIdx].id)
        let timerFinished = (timerFinishedMissionID == todayInstances[realIdx].id)
        if activeTimerMissionID == todayInstances[realIdx].id {
            stopAndClearTimer()
        }

        let mission = todayInstances[realIdx]
        var totalExp = mission.expReward
        var totalCoins = mission.coinReward
        var bonusTags: [String] = []

        // Scenario Mode: Sprint bonus
        if profile.scenarioMode == .sprint {
            totalExp = Int((Double(totalExp) * 1.10).rounded())
        }

        // Skill Tree passives
        let currentHour = Calendar.current.component(.hour, from: Date())
        if profile.hasSkill(.morningProtocol) && currentHour < 10 {
            totalCoins = Int((Double(totalCoins) * 1.20).rounded())
            bonusTags.append("晨光 +20% 积分")
        }
        if profile.hasSkill(.flowAmplifier) && usedTimerForMission {
            totalExp = Int((Double(totalExp) * 1.25).rounded())
            bonusTags.append("心流 +25% EXP")
        }
        if profile.hasSkill(.challengeDrive), mission.difficulty == .challenge {
            totalExp = Int((Double(totalExp) * 1.20).rounded())
            bonusTags.append("迎难 +20% EXP")
        }
        if profile.hasSkill(.gentleRecovery), profile.scenarioMode == .lowBattery {
            totalExp = Int((Double(totalExp) * 1.15).rounded())
            bonusTags.append("低耗 +15% EXP")
        }
        if profile.hasSkill(.lightStep), mission.difficulty == .light {
            totalCoins += 5
            bonusTags.append("轻盈 +5 积分")
        }
        if profile.hasSkill(.steadfastWill), mission.category == .daily, profile.streakDays >= 7 {
            totalCoins = Int((Double(totalCoins) * 1.10).rounded())
            bonusTags.append("恒心 +10% 积分")
        }
        if profile.hasSkill(.critInstinct) && Double.random(in: 0...1) < 0.18 {
            totalExp *= 2
            totalCoins *= 2
            bonusTags.append("暴击双倍")
        }

        if timerFinished && mission.durationMinutes > 0 {
            focusSessions.insert(
                FocusSessionRecord(durationMinutes: mission.durationMinutes, missionTitle: mission.title, ambientRaw: ambientSound.rawValue),
                at: 0
            )
        }

        // Check All-Clear Bonus
        let todayKey = logicalDateKey()
        var allClearBonus = false
        let dailies = dailyMissions
        if !dailies.isEmpty && dailies.allSatisfy({ $0.status == .completed }) && allClearClaimedDateKey != todayKey {
            allClearClaimedDateKey = todayKey
            totalExp += 20
            totalCoins += 10
            if profile.hasSkill(.fullClearBounty) {
                totalExp += 10
                totalCoins += 5
                bonusTags.append("闭环 +10 EXP / +5 积分")
            }
            allClearBonus = true
        }

        if firstDailyCompletion {
            profile.streakDays += 1
            profile.maxStreakDays = max(profile.maxStreakDays, profile.streakDays)
            if profile.hasSkill(.streakShield) && profile.streakDays % 7 == 0 && profile.shieldCount < 3 {
                profile.shieldCount += 1
                bonusTags.append("韧性护盾 +1")
            }
        }

        profile.totalCompletedCount += 1
        let attrGain = mission.attrReward + (profile.hasSkill(.knowledgeLink) && mission.attribute == .knowledge ? 1 : 0)
        let leveledUp = grantRewards(exp: totalExp, coins: totalCoins, attribute: mission.attribute, attrAmount: attrGain)

        // Deal damage to Weekly Boss
        let baseBossDmg: Int
        switch mission.difficulty {
        case .light: baseBossDmg = 35
        case .standard: baseBossDmg = 55
        case .challenge: baseBossDmg = 85
        }
        let dealt = dealBossDamage(base: baseBossDmg, source: mission.title)
        if dealt > 0 { bonusTags.append("Boss -\(dealt)HP") }

        // Chance to trigger an Emergency Directive
        spawnEmergencyDirectiveIfNeeded(force: false)

        syncTodayRecord()
        evaluateAchievements()

        phase = .reward(leveledUp: leveledUp, allClearBonus: allClearBonus, earnedExp: totalExp)
        particleBurst = ParticleBurstEvent(expGain: totalExp)

        let bonusSuffix = bonusTags.isEmpty ? "" : "（\(bonusTags.joined(separator: " · "))）"
        if leveledUp {
            SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
            SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: profile.enableSFX)
            postMessage("叮——等级突破！晋升 Lv.\(String(format: "%02d", profile.level))（\(profile.rankTitle)）\(bonusSuffix)")
            SensoryEngine.shared.speak(clip: .levelUp, persona: effectiveVoicePersona, enabled: profile.enableVoice)
        } else if allClearBonus {
            SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
            SensoryEngine.shared.playSciFiDing(frequency: 988, enabled: profile.enableSFX)
            postMessage("叮——今日每日协议全部达成！全勤额外加成已汇入宿主档案\(bonusSuffix)")
            SensoryEngine.shared.speak(clip: .allClear, persona: effectiveVoicePersona, enabled: profile.enableVoice)
        } else {
            SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
            SensoryEngine.shared.playSciFiDing(frequency: 880, enabled: profile.enableSFX)
            postMessage("叮——任务完成。\(mission.attribute.rawValue) +\(attrGain)\(bonusSuffix)")
            SensoryEngine.shared.speak(clip: .complete, persona: effectiveVoicePersona, enabled: profile.enableVoice && hasProAccess)
        }

        save()
    }

    func completeMissionByTitleQuery(_ query: String) -> String {
        let lower = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let idx = visibleMissions.firstIndex(where: { $0.status != .completed && ($0.title.lowercased().contains(lower) || $0.shortCode.lowercased().contains(lower)) }) else {
            if !lower.isEmpty { return "未找到匹配的未完成任务，请确认任务名称后重试。" }
            if let firstPending = visibleMissions.firstIndex(where: { $0.status != .completed }) {
                selectedIndex = firstPending
                let name = visibleMissions[firstPending].title
                if currentMission?.status == .pending { acceptCurrentMission() }
                completeCurrentMission(note: "通过 Siri 语音快捷核验")
                return "已为宿主结算「\(name)」，当前等级 Lv.\(profile.level)，积分 \(profile.coins)。"
            }
            return "今日所有协议均已结算完成。"
        }
        selectedIndex = idx
        let name = visibleMissions[idx].title
        if currentMission?.status == .pending { acceptCurrentMission() }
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

    // MARK: - Countdown Timer Engine

    func formattedTimer(for mission: MissionInstance) -> String {
        let secs: Int
        if activeTimerMissionID == mission.id {
            secs = max(0, timerRemainingSeconds)
        } else {
            secs = max(0, mission.durationMinutes * 60)
        }
        let m = secs / 60
        let s = secs % 60
        return String(format: "%02d:%02d", m, s)
    }

    func timerProgress(for mission: MissionInstance) -> Double {
        guard activeTimerMissionID == mission.id, timerTotalSeconds > 0 else { return 0 }
        let elapsed = max(0, timerTotalSeconds - timerRemainingSeconds)
        return min(1.0, Double(elapsed) / Double(timerTotalSeconds))
    }

    func startOrResumeTimer(for mission: MissionInstance) {
        guard mission.durationMinutes > 0 else { return }
        if isFreeFocusMode { stopAndClearTimer() }
        isFreeFocusMode = false
        if activeTimerMissionID != mission.id || timerRemainingSeconds <= 0 {
            activeTimerMissionID = mission.id
            timerTotalSeconds = mission.durationMinutes * 60
            timerRemainingSeconds = timerTotalSeconds
            timerFinishedMissionID = nil
        }
        let end = Date().addingTimeInterval(TimeInterval(timerRemainingSeconds))
        timerEndDate = end
        timerIsRunning = true
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 740, enabled: profile.enableSFX)
        postMessage("专注倒计时已启动（\(mission.durationMinutes) 分钟），灵动岛实时监控已激活。")
        LiveActivityManager.shared.startOrUpdateFocusActivity(
            title: mission.title,
            subtitle: "协议专注执行中",
            endDate: end,
            totalSeconds: timerTotalSeconds,
            remainingSeconds: timerRemainingSeconds,
            isPaused: false,
            isFreeFocus: false,
            themeID: hasProAccess ? profile.themeID : .cyan
        )
        startTimerTicker()
    }

    func pauseTimer(now: Date = Date()) {
        guard timerIsRunning else { return }
        syncTimerRemaining(now: now)
        guard timerIsRunning else { return }
        timerIsRunning = false
        timerEndDate = nil
        timerCancellable?.cancel()
        timerCancellable = nil
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        let title = isFreeFocusMode ? "自由心流专注" : (currentMission?.title ?? "协议专注")
        LiveActivityManager.shared.startOrUpdateFocusActivity(
            title: title,
            subtitle: "已暂停",
            endDate: Date().addingTimeInterval(TimeInterval(timerRemainingSeconds)),
            totalSeconds: max(1, timerTotalSeconds),
            remainingSeconds: timerRemainingSeconds,
            isPaused: true,
            isFreeFocus: isFreeFocusMode,
            themeID: hasProAccess ? profile.themeID : .cyan
        )
        postMessage("倒计时已暂停，可随时继续或提前核验提交。")
    }

    func resetTimer(for mission: MissionInstance) {
        stopAndClearTimer()
        activeTimerMissionID = mission.id
        timerTotalSeconds = max(0, mission.durationMinutes * 60)
        timerRemainingSeconds = timerTotalSeconds
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
    }

    func adjustMissionDuration(missionID: UUID, deltaMinutes: Int) {
        guard let idx = todayInstances.firstIndex(where: { $0.id == missionID }) else { return }
        let updated = min(180, max(5, todayInstances[idx].durationMinutes + deltaMinutes))
        todayInstances[idx].durationMinutes = updated
        if activeTimerMissionID == missionID && !timerIsRunning {
            timerTotalSeconds = updated * 60
            timerRemainingSeconds = updated * 60
            timerFinishedMissionID = nil
        }
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        save()
    }

    func setMissionDuration(missionID: UUID, minutes: Int) {
        guard let idx = todayInstances.firstIndex(where: { $0.id == missionID }) else { return }
        let clamped = min(180, max(0, minutes))
        todayInstances[idx].durationMinutes = clamped
        if activeTimerMissionID == missionID || clamped > 0 {
            stopAndClearTimer()
        }
        if clamped > 0 {
            activeTimerMissionID = missionID
            timerTotalSeconds = clamped * 60
            timerRemainingSeconds = clamped * 60
        }
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        save()
    }

    func syncTimerAfterForeground(now: Date = Date()) {
        guard timerIsRunning else { return }
        syncTimerRemaining(now: now)
    }

    private func startTimerTicker() {
        timerCancellable?.cancel()
        timerCancellable = Timer.publish(every: 0.5, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.syncTimerRemaining()
            }
    }

    private func syncTimerRemaining(now: Date = Date()) {
        guard let endDate = timerEndDate else { return }
        let remain = Int(ceil(endDate.timeIntervalSince(now)))
        if remain <= 0 {
            timerRemainingSeconds = 0
            timerIsRunning = false
            timerEndDate = nil
            timerCancellable?.cancel()
            timerCancellable = nil
            LiveActivityManager.shared.endAllFocusActivities()
            if isFreeFocusMode {
                guard freeFocusSessionID != nil else { return }
                freeFocusSessionID = nil
                completeFreeFocusSession(minutes: max(1, timerTotalSeconds / 60))
            } else {
                timerFinishedMissionID = activeTimerMissionID
                SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
                SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: profile.enableSFX)
                postMessage("叮——专注倒计时归零！宿主可点击确认提交本次协议。")
                SensoryEngine.shared.speak(clip: .timerDone, persona: effectiveVoicePersona, enabled: profile.enableVoice)
            }
        } else {
            timerRemainingSeconds = remain
        }
    }

    private func stopAndClearTimer() {
        freeFocusSessionID = nil
        timerCancellable?.cancel()
        timerCancellable = nil
        timerIsRunning = false
        timerEndDate = nil
        activeTimerMissionID = nil
        isFreeFocusMode = false
        timerTotalSeconds = 0
        timerRemainingSeconds = 0
        timerFinishedMissionID = nil
        LiveActivityManager.shared.endAllFocusActivities()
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
              profile.level >= mainQuests[idx].unlockLevel,
              mainQuestProgress(mainQuests[idx]) >= mainQuests[idx].targetValue else { return }
        let quest = mainQuests[idx]
        mainQuests[idx].isClaimed = true
        let exp = profile.hasSkill(.questInsight) ? Int((Double(quest.expReward) * 1.20).rounded()) : quest.expReward
        let leveledUp = grantRewards(exp: exp, coins: quest.coinReward, attribute: nil, attrAmount: 0)
        profile.activeTitle = quest.titleReward
        evaluateAchievements()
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
        isPro || templates.filter(\.isActive).count < 2
    }

    func canAddMoreDetoxProtocols(isPro: Bool) -> Bool {
        isPro || detoxProtocols.count < 1
    }

    @discardableResult
    func saveTemplate(_ template: MissionTemplate, isNew: Bool, isPro: Bool = false, requestReminderPermission: Bool = true) -> Bool {
        var value = template
        value.title = String(value.title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(20))
        guard !value.title.isEmpty else { return false }
        let code = value.shortCode.trimmingCharacters(in: .whitespacesAndNewlines)
        value.shortCode = String((code.isEmpty ? value.title : code).prefix(4))
        value.detail = String(value.detail.prefix(60))
        value.objectiveHint = String(value.objectiveHint.prefix(60))
        value.repeatWeekdays = Array(Set(value.repeatWeekdays.filter { (1...7).contains($0) })).sorted()
        if isNew {
            guard !templates.contains(where: { $0.id == value.id }),
                  !value.isActive || canAddMoreProtocols(isPro: isPro) else { return false }
            value.sortOrder = (templates.map(\.sortOrder).max() ?? -1) + 1
            templates.insert(value, at: 0)
        } else {
            guard let index = templates.firstIndex(where: { $0.id == value.id }) else { return false }
            if value.isActive && !templates[index].isActive && !canAddMoreProtocols(isPro: isPro) { return false }
            templates[index] = value
        }
        syncTemplateInstance(value)
        syncTodayRecord()
        if value.reminderEnabled {
            profile.reminderEnabled = true
            if requestReminderPermission {
                Task {
                    _ = await NotificationManager.shared.requestPermission()
                    syncNotifications()
                }
            } else { syncNotifications() }
        } else {
            syncNotifications()
        }
        postMessage("协议「\(value.title)」已\(isNew ? "录入" : "更新")。")
        return save()
    }

    private func syncTemplateInstance(_ template: MissionTemplate) {
        let selectedID = currentMission?.id
        let existingIndex = todayInstances.firstIndex { $0.templateID == template.id }
        // A completed instance is an immutable record of the work actually performed.
        if let index = existingIndex, todayInstances[index].status == .completed { return }
        if !template.isActive || !template.applies(onWeekday: logicalWeekday()) {
            todayInstances.removeAll { $0.templateID == template.id && $0.status != .completed }
        } else {
            let instance = MissionInstance(
                id: existingIndex.map { todayInstances[$0].id } ?? UUID(),
                dateKey: logicalDateKey(), templateID: template.id, title: template.title,
                shortCode: template.shortCode, detail: template.detail, objectiveHint: template.objectiveHint,
                category: .daily, attribute: template.attribute, difficulty: template.difficulty,
                durationMinutes: template.durationMinutes,
                healthMetric: template.healthMetric,
                healthTarget: template.healthTarget,
                expReward: template.difficulty.expReward, coinReward: template.difficulty.coinReward,
                attrReward: template.difficulty.attrReward,
                status: existingIndex.map { todayInstances[$0].status } ?? .pending
            )
            if let index = existingIndex { todayInstances[index] = instance }
            else { todayInstances.insert(instance, at: 0) }
        }
        selectedIndex = selectedID.flatMap { id in visibleMissions.firstIndex { $0.id == id } } ?? 0
        phase = .brief
    }

    @discardableResult
    func toggleTemplateActive(_ template: MissionTemplate, isPro: Bool = false) -> Bool {
        guard let index = templates.firstIndex(where: { $0.id == template.id }) else { return false }
        var value = templates[index]
        value.isActive.toggle()
        return saveTemplate(value, isNew: false, isPro: isPro)
    }

    func deleteTemplate(_ template: MissionTemplate) {
        templates.removeAll { $0.id == template.id }
        let removedIDs = Set(todayInstances.filter { $0.templateID == template.id }.map(\.id))
        if let activeID = activeTimerMissionID, removedIDs.contains(activeID) {
            stopAndClearTimer()
        }
        // Scheme A: hide immediately from today's home list while keeping already-earned EXP/coins & daily history.
        todayInstances.removeAll { $0.templateID == template.id }
        selectedIndex = min(max(0, selectedIndex), max(0, visibleMissions.count - 1))
        phase = .brief
        syncTodayRecord()
        syncNotifications()
        postMessage("协议「\(template.title)」已删除。")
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
            title: String(trimmed.prefix(60)),
            costCoins: max(10, min(cost, 1_000_000)),
            note: note.isEmpty ? "宿主自定现实奖励" : String(note.prefix(120)),
            sortOrder: rewards.count
        )
        rewards.append(item)
        save()
    }

    @discardableResult
    func updateReward(_ item: RewardItem, title: String, cost: Int, note: String) -> Bool {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, let index = rewards.firstIndex(where: { $0.id == item.id }) else { return false }
        rewards[index].title = String(title.prefix(60))
        rewards[index].costCoins = max(10, min(cost, 1_000_000))
        rewards[index].note = String(note.prefix(120))
        save()
        return true
    }

    func deleteReward(_ item: RewardItem) {
        rewards.removeAll { $0.id == item.id }
        save()
    }

    func redeemReward(_ item: RewardItem) -> Bool {
        guard let current = rewards.first(where: { $0.id == item.id }), current == item,
              current.costCoins >= 10, profile.coins >= current.costCoins else { return false }
        profile.coins -= item.costCoins
        redemptions.insert(RedemptionRecord(rewardTitle: item.title, costCoins: item.costCoins), at: 0)
        evaluateAchievements()
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 784, enabled: profile.enableSFX)
        postMessage("积分已扣除，现实奖励「\(item.title)」已核发。宿主请安心享用。")
        SensoryEngine.shared.speak(clip: .redeem, persona: effectiveVoicePersona, enabled: profile.enableVoice && hasProAccess)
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
        let existing = dailyRecords.first(where: { $0.dateKey == key })
        let dailies = dailyMissions
        let doneDailies = dailies.filter { $0.status == .completed }
        let allCompleted = todayInstances.filter { $0.status == .completed }

        var mergedTitles = existing?.completedTitles ?? []
        for title in allCompleted.map(\.title) where !mergedTitles.contains(title) {
            mergedTitles.append(title)
        }
        var mergedNotes = existing?.notes ?? []
        for note in allCompleted.filter({ !$0.note.isEmpty }).map({ "\($0.title)：\($0.note)" }) where !mergedNotes.contains(note) {
            mergedNotes.append(note)
        }

        let computedExp = allCompleted.reduce(0) { $0 + $1.expReward } + (allClearClaimedDateKey == key ? 20 : 0)
        let computedCoins = allCompleted.reduce(0) { $0 + $1.coinReward } + (allClearClaimedDateKey == key ? 10 : 0)
        let completedCount = max(existing?.completedCount ?? 0, doneDailies.count)
        let totalDaily = max(dailies.count, completedCount)
        let isAllClear = (existing?.isAllClear ?? false) || (!dailies.isEmpty && doneDailies.count == dailies.count)

        let rec = DailyRecord(
            dateKey: key,
            completedCount: completedCount,
            totalDailyCount: totalDaily,
            isAllClear: isAllClear,
            usedShield: existing?.usedShield ?? false,
            earnedExp: max(existing?.earnedExp ?? 0, computedExp),
            earnedCoins: max(existing?.earnedCoins ?? 0, computedCoins),
            completedTitles: mergedTitles,
            notes: mergedNotes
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
            redemptions: redemptions,
            weeklyBoss: weeklyBoss,
            emergencyDirective: emergencyDirective,
            detoxProtocols: detoxProtocols,
            focusSessions: focusSessions,
            neuralLogs: neuralLogs
        )
        return persistence.exportJSON(snap)
    }

    func importBackupJSON(_ json: String) -> Bool {
        guard let snap = persistence.importJSON(json), snap.isValidForImport else { return false }
        persistence.saveSnapshot(snap)
        loadFromPersistence()
        postMessage("叮——宿主档案已从备份恢复。")
        return true
    }

    func syncNotifications() {
        NotificationManager.shared.syncReminders(
            globalEnabled: profile.reminderEnabled,
            eveningHour: profile.eveningReminderHour,
            codename: profile.codename,
            templates: templates
        )
    }

    func postMessage(_ text: String) {
        transmissionMessage = text
        transmissionID = UUID()
    }

    func openPaywall(from source: ActiveOverlay? = nil) {
        cancelThemePreview()
        paywallReturnOverlay = source ?? (activeOverlay == .vip ? .none : activeOverlay)
        activeOverlay = .vip
    }

    func closePaywall() {
        let target = paywallReturnOverlay
        paywallReturnOverlay = .none
        activeOverlay = target
    }

    func startThemePreview(_ theme: CyberThemeID) {
        themePreviewTask?.cancel()
        previewThemeID = theme
        previewThemeSecondsLeft = 5
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        themePreviewTask = Task { @MainActor in
            for remaining in stride(from: 5, through: 1, by: -1) {
                previewThemeSecondsLeft = remaining
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
            }
            previewThemeID = nil
            previewThemeSecondsLeft = 0
        }
    }

    func cancelThemePreview() {
        themePreviewTask?.cancel()
        themePreviewTask = nil
        previewThemeID = nil
        previewThemeSecondsLeft = 0
    }

    func setAmbientSound(_ sound: AmbientSoundType) {
        stopFocusSoundPreview(resumeSelected: false)
        guard sound == .off || hasProAccess else {
            openPaywall(from: .focusMode)
            return
        }
        let started = SensoryEngine.shared.setAmbientSound(sound)
        ambientSound = started ? sound : .off
        if !started { postMessage("音乐暂时无法播放，请重新选择。") }
    }

    func previewFocusSound(_ sound: AmbientSoundType) {
        if sound == .off || previewingFocusSound == sound {
            stopFocusSoundPreview()
            return
        }
        stopFocusSoundPreview(resumeSelected: false)
        guard SensoryEngine.shared.setAmbientSound(sound) else {
            SensoryEngine.shared.setAmbientSound(hasProAccess ? ambientSound : .off)
            postMessage("试听暂时无法播放，请重新选择。")
            return
        }
        previewingFocusSound = sound
        let sessionID = UUID()
        focusSoundPreviewID = sessionID
        let deadline = Date().addingTimeInterval(15)
        focusSoundPreviewTask = Task { @MainActor [weak self] in
            let remaining = max(0, deadline.timeIntervalSinceNow)
            do { try await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000)) }
            catch { return }
            guard !Task.isCancelled, self?.focusSoundPreviewID == sessionID else { return }
            self?.stopFocusSoundPreview()
        }
    }

    func stopFocusSoundPreview(resumeSelected: Bool = true) {
        focusSoundPreviewTask?.cancel()
        focusSoundPreviewTask = nil
        focusSoundPreviewID = nil
        guard previewingFocusSound != nil else { return }
        previewingFocusSound = nil
        SensoryEngine.shared.setAmbientSound(resumeSelected && hasProAccess ? ambientSound : .off)
    }

    // MARK: - Free Focus (Standalone Pomodoro / Flow) & Focus Analytics

    func openFreeFocus(minutes: Int? = nil) {
        if !isFreeFocusMode || activeTimerMissionID != nil {
            resetFreeFocus()
        }
        if let minutes = minutes { setFreeFocusDuration(minutes) }
        activeOverlay = .focusMode
    }

    func setFreeFocusDuration(_ minutes: Int) {
        guard !timerIsRunning else { return }
        let clamped = max(5, min(120, minutes))
        guard freeFocusDurationMinutes != clamped else { return }
        freeFocusDurationMinutes = clamped
        if isFreeFocusMode { resetFreeFocus() }
    }

    func startOrResumeFreeFocus(now: Date = Date()) {
        if !isFreeFocusMode || activeTimerMissionID != nil { openFreeFocus() }
        guard !timerIsRunning else { return }
        freeFocusDurationMinutes = max(5, min(120, freeFocusDurationMinutes))
        if timerRemainingSeconds <= 0 || timerTotalSeconds <= 0 {
            timerTotalSeconds = freeFocusDurationMinutes * 60
            timerRemainingSeconds = timerTotalSeconds
        }
        if freeFocusSessionID == nil { freeFocusSessionID = UUID() }
        let end = now.addingTimeInterval(TimeInterval(timerRemainingSeconds))
        timerEndDate = end
        timerIsRunning = true
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 740, enabled: profile.enableSFX)
        LiveActivityManager.shared.startOrUpdateFocusActivity(
            title: "自由心流专注",
            subtitle: "\(freeFocusDurationMinutes) 分钟深度沉浸",
            endDate: end,
            totalSeconds: timerTotalSeconds,
            remainingSeconds: timerRemainingSeconds,
            isPaused: false,
            isFreeFocus: true,
            themeID: hasProAccess ? profile.themeID : .cyan
        )
        postMessage("自由心流模式已启动（\(freeFocusDurationMinutes) 分钟），灵动岛同步追踪中。")
        startTimerTicker()
    }

    func resetFreeFocus() {
        stopAndClearTimer()
        isFreeFocusMode = true
        freeFocusDurationMinutes = max(5, min(120, freeFocusDurationMinutes))
        timerTotalSeconds = freeFocusDurationMinutes * 60
        timerRemainingSeconds = timerTotalSeconds
    }

    var canSettleFreeFocus: Bool {
        isFreeFocusMode && freeFocusSessionID != nil && timerTotalSeconds - timerRemainingSeconds >= 60
    }

    func completeFreeFocusEarly(now: Date = Date()) {
        guard isFreeFocusMode, freeFocusSessionID != nil else { return }
        if timerIsRunning { syncTimerRemaining(now: now) }
        // The foreground sync may already have settled a naturally finished session.
        guard freeFocusSessionID != nil else { return }
        let elapsedMin = (timerTotalSeconds - timerRemainingSeconds) / 60
        guard elapsedMin >= 1 else {
            postMessage("请至少专注 1 分钟后再结算。")
            return
        }
        stopAndClearTimer()
        isFreeFocusMode = true
        completeFreeFocusSession(minutes: elapsedMin)
    }

    private func completeFreeFocusSession(minutes: Int) {
        guard (1...120).contains(minutes) else { return }
        var exp = max(10, Int(Double(minutes) * 1.4))
        var coins = max(5, minutes / 3)
        if profile.hasSkill(.focusEconomy), minutes >= 15 { coins += 3 }
        var focusAttr = max(1, minutes / 15)
        if profile.hasSkill(.flowAmplifier) {
            exp = Int((Double(exp) * 1.25).rounded())
        }
        if profile.hasSkill(.deepWork), minutes >= 25 {
            exp = Int((Double(exp) * 1.15).rounded())
        }
        if profile.hasSkill(.focusMastery) {
            focusAttr += max(1, minutes / 15)
        }
        focusSessions.insert(
            FocusSessionRecord(durationMinutes: minutes, missionTitle: nil, ambientRaw: ambientSound.rawValue),
            at: 0
        )
        let leveledUp = grantRewards(exp: exp, coins: coins, attribute: .focus, attrAmount: focusAttr)
        let dmg = dealBossDamage(base: max(20, minutes * 2), source: "自由专注 \(minutes)m")
        SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: leveledUp ? 1046 : 940, enabled: profile.enableSFX)
        postMessage("自由心流结算：\(minutes) 分钟 → +\(exp) EXP · +\(coins) 积分 · 专注 +\(focusAttr) · Boss -\(dmg)HP。")
        SensoryEngine.shared.speak(clip: .timerDone, persona: effectiveVoicePersona, enabled: profile.enableVoice)
        timerTotalSeconds = freeFocusDurationMinutes * 60
        timerRemainingSeconds = timerTotalSeconds
        save()
    }

    var totalFocusMinutes: Int {
        focusSessions.reduce(0) { $0 + $1.durationMinutes }
    }

    var todayFocusMinutes: Int {
        let cal = Calendar.current
        return focusSessions.filter { cal.isDateInToday($0.date) }.reduce(0) { $0 + $1.durationMinutes }
    }

    var peakFocusPeriodLabel: String {
        guard !focusSessions.isEmpty else { return "暂无数据" }
        var buckets = [0, 0, 0, 0] // 早(5-11), 午(12-17), 晚(18-22), 深夜(23-4)
        let cal = Calendar.current
        for s in focusSessions {
            let h = cal.component(.hour, from: s.date)
            switch h {
            case 5...11: buckets[0] += s.durationMinutes
            case 12...17: buckets[1] += s.durationMinutes
            case 18...22: buckets[2] += s.durationMinutes
            default: buckets[3] += s.durationMinutes
            }
        }
        let labels = ["晨间 (05-11h)", "午后 (12-17h)", "晚间 (18-22h)", "深夜 (23-04h)"]
        let bestIdx = buckets.enumerated().max(by: { $0.element < $1.element })?.offset ?? 0
        return labels[bestIdx]
    }

    // MARK: - Scenario Mode (Normal / Sprint / Low Battery)

    func setScenarioMode(_ mode: ProtocolScenarioMode) {
        guard !mode.isProOnly || hasProAccess else {
            openPaywall(from: .none)
            return
        }
        profile.scenarioMode = mode
        selectedIndex = min(max(0, selectedIndex), max(0, visibleMissions.count - 1))
        phase = .brief
        SensoryEngine.shared.tapLight(enabled: profile.enableHaptics)
        postMessage("终端运行模式已切换为「\(mode.displayName)」：\(mode.description)")
        save()
    }

    // MARK: - Weekly Boss Raid

    static func weekKey(for date: Date = Date()) -> String {
        let cal = Calendar(identifier: .iso8601)
        let year = cal.component(.yearForWeekOfYear, from: date)
        let week = cal.component(.weekOfYear, from: date)
        return String(format: "%04d-W%02d", year, week)
    }

    static func makeWeeklyBoss(for date: Date = Date()) -> WeeklyBossState {
        let key = weekKey(for: date)
        let idx = abs(key.hashValue) % BuiltInCatalog.weeklyBossPool.count
        let bp = BuiltInCatalog.weeklyBossPool[idx]
        return WeeklyBossState(
            weekKey: key,
            bossID: bp.id,
            name: bp.name,
            code: bp.code,
            subtitle: bp.subtitle,
            maxHP: bp.maxHP,
            currentHP: bp.maxHP,
            totalHits: 0,
            isDefeated: false,
            rewardClaimed: false,
            rewardCoins: bp.rewardCoins,
            rewardExp: bp.rewardExp,
            rewardTitle: bp.rewardTitle,
            damageLog: []
        )
    }

    func ensureCurrentWeeklyBoss() {
        let currentKey = Self.weekKey(for: Date())
        if weeklyBoss.weekKey != currentKey {
            weeklyBoss = Self.makeWeeklyBoss(for: Date())
            save()
        }
    }

    @discardableResult
    func dealBossDamage(base: Int, source: String) -> Int {
        ensureCurrentWeeklyBoss()
        guard !weeklyBoss.isDefeated else { return 0 }
        var dmg = Double(base)
        if profile.scenarioMode == .sprint { dmg *= 1.15 }
        if profile.hasSkill(.bossSlayer) { dmg *= 1.35 }
        if profile.hasSkill(.executeFinisher), Double(weeklyBoss.currentHP) / Double(max(1, weeklyBoss.maxHP)) <= 0.30 {
            dmg *= 1.25
        }
        let finalDmg = max(10, Int(dmg.rounded()))
        weeklyBoss.currentHP = max(0, weeklyBoss.currentHP - finalDmg)
        weeklyBoss.totalHits += 1
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        weeklyBoss.damageLog.insert("[\(f.string(from: Date()))] \(source) 造成 -\(finalDmg) HP", at: 0)
        if weeklyBoss.damageLog.count > 12 {
            weeklyBoss.damageLog = Array(weeklyBoss.damageLog.prefix(12))
        }
        if weeklyBoss.currentHP == 0 {
            weeklyBoss.isDefeated = true
            postMessage("本周心魔「\(weeklyBoss.name)」已被击破！前往作战中心领取战利品。")
        }
        return finalDmg
    }

    func claimBossVictoryReward() {
        guard weeklyBoss.isDefeated && !weeklyBoss.rewardClaimed else { return }
        weeklyBoss.rewardClaimed = true
        _ = grantRewards(exp: weeklyBoss.rewardExp, coins: weeklyBoss.rewardCoins, attribute: .order, attrAmount: 3)
        profile.activeTitle = weeklyBoss.rewardTitle
        SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: profile.enableSFX)
        postMessage("Boss 战利品已到账：+\(weeklyBoss.rewardExp) EXP · +\(weeklyBoss.rewardCoins) 积分 · 称号「\(weeklyBoss.rewardTitle)」。")
        save()
    }

    // MARK: - Awakening Skill Tree

    @discardableResult
    func unlockSkill(_ id: SkillNodeID) -> Bool {
        if id.isProOnly && !hasProAccess {
            openPaywall(from: .commandCenter)
            return false
        }
        guard !profile.hasSkill(id), profile.availableSkillPoints > 0 else { return false }
        profile.unlockedSkills.append(id)
        SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 988, enabled: profile.enableSFX)
        postMessage("已激活觉醒天赋「\(id.title)」：\(id.effectSummary)")
        save()
        return true
    }

    // MARK: - Emergency Directives & Supply Crate

    func clearExpiredEmergencyIfNeeded() {
        if let dir = emergencyDirective, !dir.isCompleted, Date() >= dir.expiresAt {
            emergencyDirective = nil
            save()
        }
    }

    func spawnEmergencyDirectiveIfNeeded(force: Bool) {
        clearExpiredEmergencyIfNeeded()
        if let active = emergencyDirective, !active.crateOpened { return }
        let chance = profile.hasSkill(.supplyLuck) ? 0.60 : 0.35
        guard force || Double.random(in: 0...1) < chance else { return }
        let pick = BuiltInCatalog.emergencyDirectives.randomElement() ?? BuiltInCatalog.emergencyDirectives[0]
        emergencyDirective = EmergencyDirective(
            title: pick.title,
            detail: pick.detail,
            createdAt: Date(),
            expiresAt: Date().addingTimeInterval(30 * 60),
            rewardCoins: pick.coins,
            rewardExp: pick.exp
        )
        postMessage("紧急指令触发：「\(pick.title)」30 分钟内完成可开启系统补给箱！")
        save()
    }

    func completeEmergencyDirective() {
        clearExpiredEmergencyIfNeeded()
        guard var dir = emergencyDirective, !dir.isCompleted else { return }
        dir.isCompleted = true
        emergencyDirective = dir
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 920, enabled: profile.enableSFX)
        postMessage("紧急指令已核验！请开启你的系统补给盲盒。")
        save()
    }

    func openSupplyCrate() -> String {
        guard var dir = emergencyDirective, dir.isCompleted, !dir.crateOpened else { return "" }
        let mult = profile.hasSkill(.supplyLuck) ? 1.25 : 1.0
        let roll = Int.random(in: 1...100)
        let summary: String
        if roll <= 20 && profile.shieldCount < 3 {
            profile.shieldCount += 1
            let exp = Int((Double(dir.rewardExp) * mult).rounded())
            _ = grantRewards(exp: exp, coins: 15, attribute: .order, attrAmount: 1)
            summary = "稀有掉落：连接稳定器 +1 · +\(exp) EXP · +15 积分"
        } else if roll <= 55 {
            let coins = Int((Double(dir.rewardCoins + 20) * mult).rounded())
            let exp = Int((Double(dir.rewardExp) * mult).rounded())
            _ = grantRewards(exp: exp, coins: coins, attribute: .vitality, attrAmount: 1)
            summary = "暴击补给：+\(coins) 积分 · +\(exp) EXP · 活力 +1"
        } else {
            let coins = Int((Double(dir.rewardCoins) * mult).rounded())
            let exp = Int((Double(dir.rewardExp + 15) * mult).rounded())
            _ = grantRewards(exp: exp, coins: coins, attribute: .focus, attrAmount: 1)
            summary = "能量补给：+\(exp) EXP · +\(coins) 积分 · 专注 +1"
        }
        let dmg = dealBossDamage(base: 30, source: "紧急指令")
        dir.crateOpened = true
        dir.rewardSummary = "\(summary) · Boss -\(dmg)HP"
        emergencyDirective = dir
        SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: profile.enableSFX)
        postMessage(dir.rewardSummary)
        save()
        return dir.rewardSummary
    }

    func dismissEmergencyDirective() {
        emergencyDirective = nil
        save()
    }

    // MARK: - Detox / Anti-Habit Protocols

    @discardableResult
    func addDetoxProtocol(title: String) -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        guard canAddMoreDetoxProtocols(isPro: hasProAccess) else {
            openPaywall(from: .commandCenter)
            return false
        }
        detoxProtocols.insert(DetoxProtocol(title: String(trimmed.prefix(24)), startedAt: Date()), at: 0)
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        postMessage("抗熵协议「\(trimmed)」已开始计时。")
        save()
        return true
    }

    func claimDetoxMilestone(protocolID: UUID, hours: Int) {
        guard DetoxProtocol.milestoneHours.contains(hours) else { return }
        guard let idx = detoxProtocols.firstIndex(where: { $0.id == protocolID }) else { return }
        guard detoxProtocols[idx].elapsedHours >= hours,
              !detoxProtocols[idx].claimedMilestoneHours.contains(hours) else { return }
        detoxProtocols[idx].claimedMilestoneHours.append(hours)
        detoxProtocols[idx].bestStreakHours = max(detoxProtocols[idx].bestStreakHours, detoxProtocols[idx].elapsedHours)
        var coins = hours >= 720 ? 180 : (hours >= 168 ? 90 : (hours >= 72 ? 45 : 25))
        var exp = hours >= 720 ? 200 : (hours >= 168 ? 100 : (hours >= 72 ? 55 : 30))
        if profile.hasSkill(.detoxResonance) { exp = Int((Double(exp) * 1.20).rounded()) }
        if profile.hasSkill(.detoxWill) {
            coins = Int((Double(coins) * 1.30).rounded())
        }
        _ = grantRewards(exp: exp, coins: coins, attribute: .order, attrAmount: 2)
        SensoryEngine.shared.triggerLevelUpHaptic(enabled: profile.enableHaptics)
        SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: profile.enableSFX)
        postMessage("戒断里程碑达成（\(hours)h）：+\(exp) EXP · +\(coins) 积分 · 秩序 +2。")
        save()
    }

    func logDetoxRelapse(protocolID: UUID, reason: String) {
        guard let idx = detoxProtocols.firstIndex(where: { $0.id == protocolID }) else { return }
        let elapsed = detoxProtocols[idx].elapsedHours
        detoxProtocols[idx].bestStreakHours = max(detoxProtocols[idx].bestStreakHours, elapsed)
        let note = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        detoxProtocols[idx].relapseLogs.insert(
            RelapseLog(reason: note.isEmpty ? "未填写复盘原因" : String(note.prefix(60)), streakHoursBeforeRelapse: elapsed),
            at: 0
        )
        detoxProtocols[idx].startedAt = Date()
        detoxProtocols[idx].claimedMilestoneHours = []
        postMessage("已记录本次破功复盘，抗熵计时器已归零重启。")
        save()
    }

    func deleteDetoxProtocol(_ id: UUID) {
        detoxProtocols.removeAll { $0.id == id }
        save()
    }

    // MARK: - Daily 30s Neural Log & Weekly Diagnosis

    var todayNeuralLog: DailyNeuralLog? {
        let key = logicalDateKey()
        return neuralLogs.first { $0.dateKey == key }
    }

    func saveNeuralLog(energy: Int, focus: Int, mood: Int, note: String) {
        let key = logicalDateKey()
        let isFirstToday = !neuralLogs.contains { $0.dateKey == key }
        let log = DailyNeuralLog(
            dateKey: key,
            energy: min(5, max(1, energy)),
            focus: min(5, max(1, focus)),
            mood: min(5, max(1, mood)),
            note: String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)),
            updatedAt: Date()
        )
        if let idx = neuralLogs.firstIndex(where: { $0.dateKey == key }) {
            neuralLogs[idx] = log
        } else {
            neuralLogs.insert(log, at: 0)
        }
        if isFirstToday {
            let exp = profile.hasSkill(.neuralScholar) ? 25 : 15
            _ = grantRewards(exp: exp, coins: 8, attribute: .knowledge, attrAmount: 1)
            postMessage("今日神经日志已归档：+\(exp) EXP · +8 积分 · 知识 +1。")
        } else {
            postMessage("今日神经日志已更新。")
        }
        SensoryEngine.shared.tapMedium(enabled: profile.enableHaptics)
        save()
    }

    var weeklyNeuralDiagnosis: String {
        let recent = Array(neuralLogs.sorted { $0.dateKey > $1.dateKey }.prefix(7))
        guard !recent.isEmpty else {
            return "尚未录入神经日志。每天花 30 秒记录精力、专注与情绪，系统将自动生成你的周度状态诊断。"
        }
        let avgE = recent.map { Double($0.energy) }.reduce(0, +) / Double(recent.count)
        let avgF = recent.map { Double($0.focus) }.reduce(0, +) / Double(recent.count)
        let avgM = recent.map { Double($0.mood) }.reduce(0, +) / Double(recent.count)
        let best = recent.max { $0.averageScore < $1.averageScore }
        let weakestAxis = [("精力", avgE), ("专注", avgF), ("情绪", avgM)].min { $0.1 < $1.1 }?.0 ?? "精力"
        return String(
            format: "近 %d 日均值：精力 %.1f · 专注 %.1f · 情绪 %.1f。最佳状态日在 %@；当前短板偏向「%@」，建议适当开启低电量模式或安排 15m 自由心流恢复节律。",
            recent.count, avgE, avgF, avgM, best?.dateKey ?? "今日", weakestAxis
        )
    }
}
