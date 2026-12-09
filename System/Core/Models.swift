import Foundation

enum AttributeType: String, CaseIterable, Codable, Identifiable {
    case knowledge = "知识"
    case fitness = "体能"
    case vitality = "活力"
    case focus = "专注"
    case order = "秩序"

    var id: String { rawValue }

    var code: String {
        switch self {
        case .knowledge: return "INT"
        case .fitness: return "STR"
        case .vitality: return "VIT"
        case .focus: return "FOC"
        case .order: return "ORD"
        }
    }
}

enum MissionDifficulty: String, CaseIterable, Codable, Identifiable {
    case light
    case standard
    case challenge

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .light: return "轻度"
        case .standard: return "标准"
        case .challenge: return "挑战"
        }
    }

    var expReward: Int {
        switch self {
        case .light: return 10
        case .standard: return 30
        case .challenge: return 50
        }
    }

    var coinReward: Int {
        switch self {
        case .light: return 5
        case .standard: return 10
        case .challenge: return 20
        }
    }

    var attrReward: Int {
        switch self {
        case .light: return 1
        case .standard: return 2
        case .challenge: return 3
        }
    }
}

enum MissionCategory: String, Codable {
    case daily
    case random
}

enum MissionStatus: String, Codable {
    case pending
    case accepted
    case completed
}

enum VoicePersona: String, CaseIterable, Codable, Identifiable {
    case calm = "calm"
    case royal = "royal"
    case partner = "partner"
    case strict = "strict"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .calm: return "冷静系统（默认）"
        case .royal: return "高冷御姐 AI"
        case .partner: return "热血觉醒伙伴"
        case .strict: return "毒舌督促官"
        }
    }

    var isProOnly: Bool { self != .calm }

    var rate: Float {
        switch self {
        case .calm: return 0.50
        case .royal: return 0.47
        case .partner: return 0.55
        case .strict: return 0.53
        }
    }

    var pitch: Float {
        switch self {
        case .calm: return 0.96
        case .royal: return 0.88
        case .partner: return 1.08
        case .strict: return 1.02
        }
    }
}

struct HostProfile: Codable, Equatable {
    var codename: String = "宿主 0001"
    var activeTitle: String = "初醒者"
    var level: Int = 1
    var currentExp: Int = 0
    var totalExp: Int = 0
    var coins: Int = 80
    var streakDays: Int = 0
    var maxStreakDays: Int = 0
    var totalActiveDays: Int = 1
    var totalCompletedCount: Int = 0
    var shieldCount: Int = 1
    var lastProGiftMonth: String? = nil
    var attributes: [AttributeType: Int] = [
        .knowledge: 2,
        .fitness: 2,
        .vitality: 2,
        .focus: 2,
        .order: 2
    ]
    var themeID: CyberThemeID = .cyan
    var voicePersona: VoicePersona = .calm
    var scenarioMode: ProtocolScenarioMode = .normal
    var unlockedSkills: [SkillNodeID] = []
    var dayResetHour: Int = 4
    var enableRandomQuest: Bool = true
    var autoUseShield: Bool = true
    var enableHaptics: Bool = true
    var enableSFX: Bool = true
    var enableButtonSound: Bool = true
    var enableVoice: Bool = true
    var reducedMotion: Bool = false
    var reminderEnabled: Bool = false
    var morningReminderHour: Int = 9
    var eveningReminderHour: Int = 21
    var hasCompletedOnboarding: Bool = false
    var lastActiveDateKey: String = ""
    var createdAt: Date = Date()

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = HostProfile()
        codename = try c.decodeIfPresent(String.self, forKey: .codename) ?? d.codename
        activeTitle = try c.decodeIfPresent(String.self, forKey: .activeTitle) ?? d.activeTitle
        level = try c.decodeIfPresent(Int.self, forKey: .level) ?? d.level
        currentExp = try c.decodeIfPresent(Int.self, forKey: .currentExp) ?? d.currentExp
        totalExp = try c.decodeIfPresent(Int.self, forKey: .totalExp) ?? d.totalExp
        coins = try c.decodeIfPresent(Int.self, forKey: .coins) ?? d.coins
        streakDays = try c.decodeIfPresent(Int.self, forKey: .streakDays) ?? d.streakDays
        maxStreakDays = try c.decodeIfPresent(Int.self, forKey: .maxStreakDays) ?? d.maxStreakDays
        totalActiveDays = try c.decodeIfPresent(Int.self, forKey: .totalActiveDays) ?? d.totalActiveDays
        totalCompletedCount = try c.decodeIfPresent(Int.self, forKey: .totalCompletedCount) ?? d.totalCompletedCount
        shieldCount = try c.decodeIfPresent(Int.self, forKey: .shieldCount) ?? d.shieldCount
        lastProGiftMonth = try c.decodeIfPresent(String.self, forKey: .lastProGiftMonth)
        attributes = try c.decodeIfPresent([AttributeType: Int].self, forKey: .attributes) ?? d.attributes
        themeID = try c.decodeIfPresent(CyberThemeID.self, forKey: .themeID) ?? d.themeID
        voicePersona = try c.decodeIfPresent(VoicePersona.self, forKey: .voicePersona) ?? d.voicePersona
        scenarioMode = try c.decodeIfPresent(ProtocolScenarioMode.self, forKey: .scenarioMode) ?? d.scenarioMode
        unlockedSkills = try c.decodeIfPresent([SkillNodeID].self, forKey: .unlockedSkills) ?? d.unlockedSkills
        dayResetHour = try c.decodeIfPresent(Int.self, forKey: .dayResetHour) ?? d.dayResetHour
        enableRandomQuest = try c.decodeIfPresent(Bool.self, forKey: .enableRandomQuest) ?? d.enableRandomQuest
        autoUseShield = try c.decodeIfPresent(Bool.self, forKey: .autoUseShield) ?? d.autoUseShield
        enableHaptics = try c.decodeIfPresent(Bool.self, forKey: .enableHaptics) ?? d.enableHaptics
        enableSFX = try c.decodeIfPresent(Bool.self, forKey: .enableSFX) ?? d.enableSFX
        enableButtonSound = try c.decodeIfPresent(Bool.self, forKey: .enableButtonSound) ?? d.enableButtonSound
        enableVoice = try c.decodeIfPresent(Bool.self, forKey: .enableVoice) ?? d.enableVoice
        reducedMotion = try c.decodeIfPresent(Bool.self, forKey: .reducedMotion) ?? d.reducedMotion
        reminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .reminderEnabled) ?? d.reminderEnabled
        morningReminderHour = try c.decodeIfPresent(Int.self, forKey: .morningReminderHour) ?? d.morningReminderHour
        eveningReminderHour = try c.decodeIfPresent(Int.self, forKey: .eveningReminderHour) ?? d.eveningReminderHour
        hasCompletedOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? d.hasCompletedOnboarding
        lastActiveDateKey = try c.decodeIfPresent(String.self, forKey: .lastActiveDateKey) ?? d.lastActiveDateKey
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? d.createdAt
    }

    func expNeededForNextLevel() -> Int {
        100 + max(0, level - 1) * 25
    }

    /// 1 starter point at Lv.1 + 1 extra point every 2 levels
    var totalEarnedSkillPoints: Int {
        1 + (level / 2)
    }

    var availableSkillPoints: Int {
        max(0, totalEarnedSkillPoints - unlockedSkills.count)
    }

    func hasSkill(_ id: SkillNodeID) -> Bool {
        unlockedSkills.contains(id)
    }

    var rankTitle: String {
        switch level {
        case ...1: return "初醒者"
        case 2...4: return "行动者"
        case 5...9: return "执序者"
        case 10...19: return "掌控者"
        case 20...34: return "破界者"
        default: return "觉醒者"
        }
    }
}

struct MissionTemplate: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var shortCode: String
    var detail: String
    var objectiveHint: String
    var attribute: AttributeType
    var difficulty: MissionDifficulty
    /// Optional duration in minutes (0 = untimed / self-paced; >0 enables countdown HUD)
    var durationMinutes: Int = 0
    /// Optional Apple Health auto-verification metric
    var healthMetric: HealthMetricType = .none
    var healthTarget: Double = 0
    /// Per-mission local reminder schedule
    var reminderEnabled: Bool = false
    var reminderHour: Int = 9
    var reminderMinute: Int = 0
    /// 1 = Sunday ... 7 = Saturday (Calendar weekday convention). Empty means every day.
    var repeatWeekdays: [Int] = [1, 2, 3, 4, 5, 6, 7]
    var isActive: Bool = true
    var sortOrder: Int = 0
    var createdAt: Date = Date()

    init(
        id: UUID = UUID(),
        title: String,
        shortCode: String,
        detail: String,
        objectiveHint: String,
        attribute: AttributeType,
        difficulty: MissionDifficulty,
        durationMinutes: Int = 0,
        healthMetric: HealthMetricType = .none,
        healthTarget: Double = 0,
        reminderEnabled: Bool = false,
        reminderHour: Int = 9,
        reminderMinute: Int = 0,
        repeatWeekdays: [Int] = [1, 2, 3, 4, 5, 6, 7],
        isActive: Bool = true,
        sortOrder: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.shortCode = shortCode
        self.detail = detail
        self.objectiveHint = objectiveHint
        self.attribute = attribute
        self.difficulty = difficulty
        self.durationMinutes = durationMinutes
        self.healthMetric = healthMetric
        self.healthTarget = healthTarget
        self.reminderEnabled = reminderEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.repeatWeekdays = repeatWeekdays
        self.isActive = isActive
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decode(String.self, forKey: .title)
        shortCode = try c.decode(String.self, forKey: .shortCode)
        detail = try c.decode(String.self, forKey: .detail)
        objectiveHint = try c.decode(String.self, forKey: .objectiveHint)
        attribute = try c.decode(AttributeType.self, forKey: .attribute)
        difficulty = try c.decode(MissionDifficulty.self, forKey: .difficulty)
        durationMinutes = try c.decodeIfPresent(Int.self, forKey: .durationMinutes) ?? 0
        healthMetric = try c.decodeIfPresent(HealthMetricType.self, forKey: .healthMetric) ?? .none
        healthTarget = try c.decodeIfPresent(Double.self, forKey: .healthTarget) ?? 0
        reminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .reminderEnabled) ?? false
        reminderHour = try c.decodeIfPresent(Int.self, forKey: .reminderHour) ?? 9
        reminderMinute = try c.decodeIfPresent(Int.self, forKey: .reminderMinute) ?? 0
        repeatWeekdays = try c.decodeIfPresent([Int].self, forKey: .repeatWeekdays) ?? [1, 2, 3, 4, 5, 6, 7]
        isActive = try c.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        sortOrder = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    func applies(onWeekday weekday: Int) -> Bool {
        repeatWeekdays.isEmpty || repeatWeekdays.contains(weekday)
    }
}

struct MissionInstance: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var dateKey: String
    var templateID: UUID?
    var title: String
    var shortCode: String
    var detail: String
    var objectiveHint: String
    var category: MissionCategory
    var attribute: AttributeType
    var difficulty: MissionDifficulty
    var durationMinutes: Int = 0
    var healthMetric: HealthMetricType = .none
    var healthTarget: Double = 0
    var expReward: Int
    var coinReward: Int
    var attrReward: Int
    var status: MissionStatus = .pending
    var note: String = ""
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        dateKey: String,
        templateID: UUID?,
        title: String,
        shortCode: String,
        detail: String,
        objectiveHint: String,
        category: MissionCategory,
        attribute: AttributeType,
        difficulty: MissionDifficulty,
        durationMinutes: Int = 0,
        healthMetric: HealthMetricType = .none,
        healthTarget: Double = 0,
        expReward: Int,
        coinReward: Int,
        attrReward: Int,
        status: MissionStatus = .pending,
        note: String = "",
        completedAt: Date? = nil
    ) {
        self.id = id
        self.dateKey = dateKey
        self.templateID = templateID
        self.title = title
        self.shortCode = shortCode
        self.detail = detail
        self.objectiveHint = objectiveHint
        self.category = category
        self.attribute = attribute
        self.difficulty = difficulty
        self.durationMinutes = durationMinutes
        self.healthMetric = healthMetric
        self.healthTarget = healthTarget
        self.expReward = expReward
        self.coinReward = coinReward
        self.attrReward = attrReward
        self.status = status
        self.note = note
        self.completedAt = completedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        dateKey = try c.decode(String.self, forKey: .dateKey)
        templateID = try c.decodeIfPresent(UUID.self, forKey: .templateID)
        title = try c.decode(String.self, forKey: .title)
        shortCode = try c.decode(String.self, forKey: .shortCode)
        detail = try c.decode(String.self, forKey: .detail)
        objectiveHint = try c.decode(String.self, forKey: .objectiveHint)
        category = try c.decode(MissionCategory.self, forKey: .category)
        attribute = try c.decode(AttributeType.self, forKey: .attribute)
        difficulty = try c.decode(MissionDifficulty.self, forKey: .difficulty)
        durationMinutes = try c.decodeIfPresent(Int.self, forKey: .durationMinutes) ?? 0
        healthMetric = try c.decodeIfPresent(HealthMetricType.self, forKey: .healthMetric) ?? .none
        healthTarget = try c.decodeIfPresent(Double.self, forKey: .healthTarget) ?? 0
        expReward = try c.decode(Int.self, forKey: .expReward)
        coinReward = try c.decode(Int.self, forKey: .coinReward)
        attrReward = try c.decode(Int.self, forKey: .attrReward)
        status = try c.decodeIfPresent(MissionStatus.self, forKey: .status) ?? .pending
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
    }
}

struct DailyRecord: Identifiable, Codable, Equatable {
    var id: String { dateKey }
    var dateKey: String
    var completedCount: Int
    var totalDailyCount: Int
    var isAllClear: Bool
    var usedShield: Bool
    var earnedExp: Int
    var earnedCoins: Int
    var completedTitles: [String]
    var notes: [String]
}

enum MainQuestTargetType: String, Codable {
    case streakDays
    case totalCompleted
    case anyAttributeReach
    case allAttributesReach
    case allClearDays
    case redemptionsCount
}

struct MainQuest: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var detail: String
    var targetType: MainQuestTargetType
    var targetValue: Int
    var unlockLevel: Int
    var expReward: Int
    var coinReward: Int
    var titleReward: String
    var isClaimed: Bool = false
}

struct AchievementItem: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var detail: String
    var titleBadge: String
    var isUnlocked: Bool = false
    var unlockedAt: Date?
}

struct RewardItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var costCoins: Int
    var note: String
    var sortOrder: Int = 0
}

struct RedemptionRecord: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var rewardTitle: String
    var costCoins: Int
    var redeemedAt: Date = Date()
}

struct AwakeningSnapshot: Codable, Equatable {
    var schemaVersion: Int = 1
    var updatedAt: Date = Date()
    var profile: HostProfile = HostProfile()
    var templates: [MissionTemplate] = []
    var todayInstances: [MissionInstance] = []
    var allClearClaimedDateKey: String = ""
    var dailyRecords: [DailyRecord] = []
    var mainQuests: [MainQuest] = []
    var achievements: [AchievementItem] = []
    var rewards: [RewardItem] = []
    var redemptions: [RedemptionRecord] = []
    var weeklyBoss: WeeklyBossState? = nil
    var emergencyDirective: EmergencyDirective? = nil
    var detoxProtocols: [DetoxProtocol] = []
    var focusSessions: [FocusSessionRecord] = []
    var neuralLogs: [DailyNeuralLog] = []

    init(
        schemaVersion: Int = 1,
        updatedAt: Date = Date(),
        profile: HostProfile = HostProfile(),
        templates: [MissionTemplate] = [],
        todayInstances: [MissionInstance] = [],
        allClearClaimedDateKey: String = "",
        dailyRecords: [DailyRecord] = [],
        mainQuests: [MainQuest] = [],
        achievements: [AchievementItem] = [],
        rewards: [RewardItem] = [],
        redemptions: [RedemptionRecord] = [],
        weeklyBoss: WeeklyBossState? = nil,
        emergencyDirective: EmergencyDirective? = nil,
        detoxProtocols: [DetoxProtocol] = [],
        focusSessions: [FocusSessionRecord] = [],
        neuralLogs: [DailyNeuralLog] = []
    ) {
        self.schemaVersion = schemaVersion
        self.updatedAt = updatedAt
        self.profile = profile
        self.templates = templates
        self.todayInstances = todayInstances
        self.allClearClaimedDateKey = allClearClaimedDateKey
        self.dailyRecords = dailyRecords
        self.mainQuests = mainQuests
        self.achievements = achievements
        self.rewards = rewards
        self.redemptions = redemptions
        self.weeklyBoss = weeklyBoss
        self.emergencyDirective = emergencyDirective
        self.detoxProtocols = detoxProtocols
        self.focusSessions = focusSessions
        self.neuralLogs = neuralLogs
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
        profile = try c.decodeIfPresent(HostProfile.self, forKey: .profile) ?? HostProfile()
        templates = try c.decodeIfPresent([MissionTemplate].self, forKey: .templates) ?? []
        todayInstances = try c.decodeIfPresent([MissionInstance].self, forKey: .todayInstances) ?? []
        allClearClaimedDateKey = try c.decodeIfPresent(String.self, forKey: .allClearClaimedDateKey) ?? ""
        dailyRecords = try c.decodeIfPresent([DailyRecord].self, forKey: .dailyRecords) ?? []
        mainQuests = try c.decodeIfPresent([MainQuest].self, forKey: .mainQuests) ?? []
        achievements = try c.decodeIfPresent([AchievementItem].self, forKey: .achievements) ?? []
        rewards = try c.decodeIfPresent([RewardItem].self, forKey: .rewards) ?? []
        redemptions = try c.decodeIfPresent([RedemptionRecord].self, forKey: .redemptions) ?? []
        weeklyBoss = try c.decodeIfPresent(WeeklyBossState.self, forKey: .weeklyBoss)
        emergencyDirective = try c.decodeIfPresent(EmergencyDirective.self, forKey: .emergencyDirective)
        detoxProtocols = try c.decodeIfPresent([DetoxProtocol].self, forKey: .detoxProtocols) ?? []
        focusSessions = try c.decodeIfPresent([FocusSessionRecord].self, forKey: .focusSessions) ?? []
        neuralLogs = try c.decodeIfPresent([DailyNeuralLog].self, forKey: .neuralLogs) ?? []
    }
}

// MARK: - V3 Rich Progression & System Expansion Models

enum ProtocolScenarioMode: String, CaseIterable, Codable, Identifiable {
    case normal = "normal"
    case sprint = "sprint"
    case lowBattery = "low_battery"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .normal: return "标准模式"
        case .sprint: return "冲刺模式"
        case .lowBattery: return "低电量休养"
        }
    }

    var shortBadge: String {
        switch self {
        case .normal: return "标准"
        case .sprint: return "冲刺"
        case .lowBattery: return "休养"
        }
    }

    var symbolName: String {
        switch self {
        case .normal: return "bolt"
        case .sprint: return "flame"
        case .lowBattery: return "battery.25"
        }
    }

    var isProOnly: Bool { self != .normal }

    var description: String {
        switch self {
        case .normal: return "执行全部已启用的每日协议，稳步推进成长。"
        case .sprint: return "全量协议高能推进：EXP +10%，Boss 伤害 +15%。"
        case .lowBattery: return "忙/疲惫时仅保留 1 条核心保底协议，不断连也不焦虑。"
        }
    }
}

enum HealthMetricType: String, CaseIterable, Codable, Identifiable {
    case none = "none"
    case steps = "steps"
    case exerciseMinutes = "exercise_minutes"
    case activeEnergy = "active_energy"
    case sleepHours = "sleep_hours"

    var id: String { rawValue }
    var isProOnly: Bool { self != .none }

    var displayName: String {
        switch self {
        case .none: return "不联动"
        case .steps: return "今日步数"
        case .exerciseMinutes: return "运动时长"
        case .activeEnergy: return "活动千卡"
        case .sleepHours: return "睡眠时长"
        }
    }

    var unit: String {
        switch self {
        case .none: return ""
        case .steps: return "步"
        case .exerciseMinutes: return "分钟"
        case .activeEnergy: return "kcal"
        case .sleepHours: return "小时"
        }
    }

    var defaultTarget: Double {
        switch self {
        case .none: return 0
        case .steps: return 8000
        case .exerciseMinutes: return 30
        case .activeEnergy: return 300
        case .sleepHours: return 7.5
        }
    }

    func formattedValue(_ val: Double) -> String {
        switch self {
        case .none: return ""
        case .steps, .exerciseMinutes, .activeEnergy:
            return "\(Int(val.rounded())) \(unit)"
        case .sleepHours:
            return String(format: "%.1f %@", val, unit)
        }
    }
}

enum SkillNodeID: String, CaseIterable, Codable, Identifiable {
    case morningProtocol = "morning_protocol"
    case flowAmplifier = "flow_amplifier"
    case critInstinct = "crit_instinct"
    case bossSlayer = "boss_slayer"
    case streakShield = "streak_shield"
    case focusMastery = "focus_mastery"
    case detoxWill = "detox_will"
    case supplyLuck = "supply_luck"

    case neuralScholar = "neural_scholar"
    case questInsight = "quest_insight"
    case knowledgeLink = "knowledge_link"
    case challengeDrive = "challenge_drive"
    case executeFinisher = "execute_finisher"
    case lightStep = "light_step"
    case gentleRecovery = "gentle_recovery"
    case detoxResonance = "detox_resonance"
    case deepWork = "deep_work"
    case focusEconomy = "focus_economy"
    case fullClearBounty = "full_clear_bounty"
    case steadfastWill = "steadfast_will"

    var id: String { rawValue }

    var isProOnly: Bool {
        self != .morningProtocol && self != .flowAmplifier
    }

    var title: String {
        switch self {
        case .morningProtocol: return "晨光协议"
        case .flowAmplifier: return "心流增幅"
        case .critInstinct: return "暴击本能"
        case .bossSlayer: return "破界斩击"
        case .streakShield: return "韧性护盾"
        case .focusMastery: return "深度心流"
        case .detoxWill: return "抗熵意志"
        case .supplyLuck: return "奇遇雷达"
        case .neuralScholar: return "神经研习"
        case .questInsight: return "试炼洞察"
        case .knowledgeLink: return "博闻强识"
        case .challengeDrive: return "迎难而上"
        case .executeFinisher: return "破势追击"
        case .lightStep: return "轻盈起步"
        case .gentleRecovery: return "低耗恢复"
        case .detoxResonance: return "抗熵共鸣"
        case .deepWork: return "深潜专注"
        case .focusEconomy: return "心流回馈"
        case .fullClearBounty: return "完美闭环"
        case .steadfastWill: return "恒心律动"
        }
    }

    var branch: AttributeType {
        switch self {
        case .morningProtocol, .streakShield: return .order
        case .flowAmplifier, .focusMastery: return .focus
        case .critInstinct, .bossSlayer: return .fitness
        case .detoxWill: return .vitality
        case .supplyLuck: return .knowledge
        case .neuralScholar: return .knowledge
        case .questInsight: return .knowledge
        case .knowledgeLink: return .knowledge
        case .challengeDrive: return .fitness
        case .executeFinisher: return .fitness
        case .lightStep: return .vitality
        case .gentleRecovery: return .vitality
        case .detoxResonance: return .vitality
        case .deepWork: return .focus
        case .focusEconomy: return .focus
        case .fullClearBounty: return .order
        case .steadfastWill: return .order
        }
    }

    var effectSummary: String {
        switch self {
        case .morningProtocol: return "10:00 前完成协议额外 +20% 积分"
        case .flowAmplifier: return "使用倒计时或自由专注结算额外 +25% EXP"
        case .critInstinct: return "每次结算有 18% 概率触发双倍 EXP 与积分暴击"
        case .bossSlayer: return "对每周心魔 Boss 造成的伤害 +35%"
        case .streakShield: return "每逢 7 天连击里程碑自动充能 +1 稳定器"
        case .focusMastery: return "每完成 15 分钟自由专注额外 +1 专注属性"
        case .detoxWill: return "领取抗熵戒断里程碑奖励时积分 +30%"
        case .supplyLuck: return "紧急指令更易触发，且补给箱奖励 +25%"
        case .neuralScholar: return "每日首次归档神经日志额外 +10 EXP"
        case .questInsight: return "领取阶段试炼时经验奖励 +20%"
        case .knowledgeLink: return "完成知识类协议额外 +1 知识属性"
        case .challengeDrive: return "完成挑战难度协议经验奖励 +20%"
        case .executeFinisher: return "Boss 剩余血量不高于30%时伤害 +25%"
        case .lightStep: return "完成轻度协议额外 +5 积分"
        case .gentleRecovery: return "低电量模式完成协议经验奖励 +15%"
        case .detoxResonance: return "领取戒断里程碑时经验奖励 +20%"
        case .deepWork: return "单次自由专注满25分钟时经验奖励 +15%"
        case .focusEconomy: return "单次自由专注满15分钟额外 +3 积分"
        case .fullClearBounty: return "每日全勤奖励额外 +10 EXP、+5 积分"
        case .steadfastWill: return "已有连胜达7天时，每日协议积分 +10%"
        }
    }

    var iconName: String {
        switch self {
        case .morningProtocol: return "sunrise.fill"
        case .flowAmplifier: return "bolt.circle.fill"
        case .critInstinct: return "flame.fill"
        case .bossSlayer: return "shield.lefthalf.filled"
        case .streakShield: return "checkmark.shield.fill"
        case .focusMastery: return "scope"
        case .detoxWill: return "sparkles"
        case .supplyLuck: return "shippingbox.fill"
        case .neuralScholar: return "brain.head.profile"
        case .questInsight: return "eye.fill"
        case .knowledgeLink: return "books.vertical.fill"
        case .challengeDrive: return "figure.strengthtraining.traditional"
        case .executeFinisher: return "bolt.shield.fill"
        case .lightStep: return "figure.walk"
        case .gentleRecovery: return "battery.25"
        case .detoxResonance: return "leaf.fill"
        case .deepWork: return "water.waves"
        case .focusEconomy: return "hourglass.bottomhalf.filled"
        case .fullClearBounty: return "checkmark.circle.fill"
        case .steadfastWill: return "link.circle.fill"
        }
    }
}

struct WeeklyBossState: Codable, Equatable {
    var weekKey: String
    var bossID: String
    var name: String
    var code: String
    var subtitle: String
    var maxHP: Int
    var currentHP: Int
    var totalHits: Int = 0
    var isDefeated: Bool = false
    var rewardClaimed: Bool = false
    var rewardCoins: Int = 80
    var rewardExp: Int = 120
    var rewardTitle: String = "心魔破壁者"
    var damageLog: [String] = []
}

struct EmergencyDirective: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var detail: String
    var createdAt: Date = Date()
    var expiresAt: Date
    var isCompleted: Bool = false
    var crateOpened: Bool = false
    var rewardCoins: Int = 25
    var rewardExp: Int = 35
    var rewardSummary: String = ""
}

struct RelapseLog: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var date: Date = Date()
    var reason: String
    var streakHoursBeforeRelapse: Int
}

struct DetoxProtocol: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var startedAt: Date = Date()
    var bestStreakHours: Int = 0
    var claimedMilestoneHours: [Int] = []
    var relapseLogs: [RelapseLog] = []

    var elapsedHours: Int {
        max(0, Int(Date().timeIntervalSince(startedAt) / 3600))
    }

    var elapsedComponents: (days: Int, hours: Int, minutes: Int) {
        let secs = max(0, Int(Date().timeIntervalSince(startedAt)))
        let days = secs / 86400
        let hours = (secs % 86400) / 3600
        let minutes = (secs % 3600) / 60
        return (days, hours, minutes)
    }

    static let milestoneHours: [Int] = [24, 72, 168, 720]
}

struct FocusSessionRecord: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var date: Date = Date()
    var durationMinutes: Int
    var missionTitle: String? = nil
    var ambientRaw: String = "off"
}

struct DailyNeuralLog: Identifiable, Codable, Equatable {
    var id: String { dateKey }
    var dateKey: String
    var energy: Int
    var focus: Int
    var mood: Int
    var note: String
    var updatedAt: Date = Date()

    var averageScore: Double {
        Double(energy + focus + mood) / 3.0
    }
}

struct WidgetSnapshot: Codable {
    var hasProAccess: Bool? = nil
    var themeID: String? = nil
    var codename: String
    var level: Int
    var rankTitle: String
    var streakDays: Int
    var doneCount: Int
    var totalCount: Int
    var pendingTitles: [String]
    var updatedAt: Date
}

extension AwakeningSnapshot {
    /// Reject a broken backup before it replaces any local or cloud data.
    var isValidForImport: Bool {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        func dateKey(_ key: String, allowEmpty: Bool = false) -> Bool {
            if key.isEmpty { return allowEmpty }
            guard key.count == 10, let date = formatter.date(from: key) else { return false }
            return formatter.string(from: date) == key
        }
        func unique<T: Hashable>(_ values: [T]) -> Bool { Set(values).count == values.count }
        func count(_ value: Int) -> Bool { (0...1_000_000_000).contains(value) }
        func validDate(_ date: Date) -> Bool {
            let seconds = date.timeIntervalSince1970
            return seconds.isFinite && (-62_135_596_800...253_402_300_799).contains(seconds)
        }
        func healthTarget(_ metric: HealthMetricType, _ target: Double) -> Bool {
            target.isFinite && (0...1_000_000_000).contains(target) && (metric == .none || target > 0)
        }
        func reward(_ value: Int) -> Bool { (0...1_000_000).contains(value) }
        guard schemaVersion == 1,
              (1...10_000).contains(profile.level), count(profile.currentExp),
              profile.currentExp < profile.expNeededForNextLevel(), count(profile.totalExp), count(profile.coins),
              count(profile.streakDays), count(profile.maxStreakDays), count(profile.totalActiveDays),
              count(profile.totalCompletedCount), (0...3).contains(profile.shieldCount),
              !profile.codename.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, profile.codename.count <= 12,
              (0...6).contains(profile.dayResetHour), (0...23).contains(profile.morningReminderHour),
              (0...23).contains(profile.eveningReminderHour),
              unique(profile.unlockedSkills), profile.unlockedSkills.count <= profile.totalEarnedSkillPoints,
              Set(profile.attributes.keys) == Set(AttributeType.allCases), profile.attributes.values.allSatisfy(count),
              dateKey(profile.lastActiveDateKey, allowEmpty: true), dateKey(allClearClaimedDateKey, allowEmpty: true),
              unique(templates.map(\.id)), unique(todayInstances.map(\.id)), unique(dailyRecords.map(\.dateKey)),
              unique(mainQuests.map(\.id)), unique(achievements.map(\.id)), unique(rewards.map(\.id)), unique(redemptions.map(\.id)),
              unique(detoxProtocols.map(\.id)), unique(focusSessions.map(\.id)), unique(neuralLogs.map(\.dateKey)) else { return false }
        if let boss = weeklyBoss {
            guard boss.weekKey.range(of: "^[0-9]{4}-W(0[1-9]|[1-4][0-9]|5[0-3])$", options: .regularExpression) != nil,
                  !boss.bossID.isEmpty, !boss.name.isEmpty,
                  boss.maxHP > 0, count(boss.maxHP), (0...boss.maxHP).contains(boss.currentHP), count(boss.totalHits),
                  boss.isDefeated == (boss.currentHP == 0), !boss.rewardClaimed || boss.isDefeated,
                  reward(boss.rewardCoins), reward(boss.rewardExp), boss.damageLog.count <= 12 else { return false }
        }
        if let directive = emergencyDirective {
            guard !directive.title.isEmpty, validDate(directive.createdAt), validDate(directive.expiresAt),
                  directive.expiresAt > directive.createdAt, reward(directive.rewardCoins), reward(directive.rewardExp),
                  !directive.crateOpened || directive.isCompleted else { return false }
        }
        guard detoxProtocols.allSatisfy({ item in
            !item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && item.title.count <= 24
                && validDate(item.startedAt) && count(item.bestStreakHours)
                && unique(item.claimedMilestoneHours) && item.claimedMilestoneHours.allSatisfy(DetoxProtocol.milestoneHours.contains)
                && unique(item.relapseLogs.map(\.id))
                && item.relapseLogs.allSatisfy { validDate($0.date) && $0.reason.count <= 60 && count($0.streakHoursBeforeRelapse) }
        }), focusSessions.allSatisfy({
            validDate($0.date) && (1...180).contains($0.durationMinutes)
                && AmbientSoundType.isSupportedHistoryValue($0.ambientRaw)
        }), neuralLogs.allSatisfy({
            dateKey($0.dateKey) && (1...5).contains($0.energy) && (1...5).contains($0.focus)
                && (1...5).contains($0.mood) && $0.note.count <= 80 && validDate($0.updatedAt)
        }) else { return false }
        return templates.allSatisfy { !$0.title.isEmpty && $0.title.count <= 20 && !$0.shortCode.isEmpty && $0.shortCode.count <= 4 && $0.repeatWeekdays.allSatisfy { (1...7).contains($0) }
                && (0...180).contains($0.durationMinutes) && (0...23).contains($0.reminderHour) && (0...59).contains($0.reminderMinute)
                && healthTarget($0.healthMetric, $0.healthTarget) }
            && todayInstances.allSatisfy { dateKey($0.dateKey) && !$0.title.isEmpty && count($0.expReward) && count($0.coinReward) && count($0.attrReward) && $0.note.count <= 60
                && (0...180).contains($0.durationMinutes) && healthTarget($0.healthMetric, $0.healthTarget) }
            && dailyRecords.allSatisfy { dateKey($0.dateKey) && count($0.completedCount) && count($0.totalDailyCount) && $0.completedCount <= $0.totalDailyCount && count($0.earnedExp) && count($0.earnedCoins) }
            && rewards.allSatisfy { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (10...1_000_000).contains($0.costCoins) }
            && redemptions.allSatisfy { count($0.costCoins) }
            && mainQuests.allSatisfy { (1...10_000).contains($0.unlockLevel) && $0.targetValue > 0 && count($0.targetValue) && count($0.expReward) && count($0.coinReward) }
    }
}


enum SystemDialogKind: Equatable {
    case success, information, destructive
    var symbol: String {
        switch self {
        case .success: return "checkmark.circle"
        case .information: return "info.circle"
        case .destructive: return "trash"
        }
    }
}

struct SystemDialog: Identifiable, Equatable {
    let id = UUID()
    let kind: SystemDialogKind
    let title: String
    let message: String
}
