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
    var attributes: [AttributeType: Int] = [
        .knowledge: 2,
        .fitness: 2,
        .vitality: 2,
        .focus: 2,
        .order: 2
    ]
    var themeID: CyberThemeID = .cyan
    var voicePersona: VoicePersona = .calm
    var dayResetHour: Int = 4
    var enableRandomQuest: Bool = true
    var autoUseShield: Bool = true
    var enableHaptics: Bool = true
    var enableSFX: Bool = true
    var enableVoice: Bool = true
    var reducedMotion: Bool = false
    var reminderEnabled: Bool = false
    var morningReminderHour: Int = 9
    var eveningReminderHour: Int = 21
    var hasCompletedOnboarding: Bool = false
    var lastActiveDateKey: String = ""
    var createdAt: Date = Date()

    func expNeededForNextLevel() -> Int {
        100 + max(0, level - 1) * 25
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
    /// 1 = Sunday ... 7 = Saturday (Calendar weekday convention). Empty means every day.
    var repeatWeekdays: [Int] = [1, 2, 3, 4, 5, 6, 7]
    var isActive: Bool = true
    var sortOrder: Int = 0
    var createdAt: Date = Date()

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
    var expReward: Int
    var coinReward: Int
    var attrReward: Int
    var status: MissionStatus = .pending
    var note: String = ""
    var completedAt: Date?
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
}

struct WidgetSnapshot: Codable {
    var codename: String
    var level: Int
    var rankTitle: String
    var streakDays: Int
    var doneCount: Int
    var totalCount: Int
    var pendingTitles: [String]
    var updatedAt: Date
}
