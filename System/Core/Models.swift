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
    /// Per-mission local reminder schedule
    var reminderEnabled: Bool = false
    var reminderHour: Int = 9
    var reminderMinute: Int = 0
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
    var durationMinutes: Int = 0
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
        guard schemaVersion == 1,
              (1...10_000).contains(profile.level), count(profile.currentExp),
              profile.currentExp < profile.expNeededForNextLevel(), count(profile.totalExp), count(profile.coins),
              count(profile.streakDays), count(profile.maxStreakDays), count(profile.totalActiveDays),
              count(profile.totalCompletedCount), (0...3).contains(profile.shieldCount),
              !profile.codename.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, profile.codename.count <= 12,
              (0...6).contains(profile.dayResetHour), (0...23).contains(profile.morningReminderHour),
              (0...23).contains(profile.eveningReminderHour),
              Set(profile.attributes.keys) == Set(AttributeType.allCases), profile.attributes.values.allSatisfy(count),
              dateKey(profile.lastActiveDateKey, allowEmpty: true), dateKey(allClearClaimedDateKey, allowEmpty: true),
              unique(templates.map(\.id)), unique(todayInstances.map(\.id)), unique(dailyRecords.map(\.dateKey)),
              unique(mainQuests.map(\.id)), unique(achievements.map(\.id)), unique(rewards.map(\.id)), unique(redemptions.map(\.id)) else { return false }
        return templates.allSatisfy { !$0.title.isEmpty && $0.title.count <= 20 && !$0.shortCode.isEmpty && $0.shortCode.count <= 4 && $0.repeatWeekdays.allSatisfy { (1...7).contains($0) } }
            && todayInstances.allSatisfy { dateKey($0.dateKey) && !$0.title.isEmpty && count($0.expReward) && count($0.coinReward) && count($0.attrReward) && $0.note.count <= 60 }
            && dailyRecords.allSatisfy { dateKey($0.dateKey) && count($0.completedCount) && count($0.totalDailyCount) && $0.completedCount <= $0.totalDailyCount && count($0.earnedExp) && count($0.earnedCoins) }
            && rewards.allSatisfy { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (10...1_000_000).contains($0.costCoins) }
            && redemptions.allSatisfy { count($0.costCoins) }
            && mainQuests.allSatisfy { (1...10_000).contains($0.unlockLevel) && $0.targetValue > 0 && count($0.targetValue) && count($0.expReward) && count($0.coinReward) }
    }
}
