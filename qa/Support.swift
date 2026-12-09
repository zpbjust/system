// Test doubles only. These files are never linked into the shipping iOS app.
import Foundation

final class CloudPersistenceManager {
    static let shared = CloudPersistenceManager()
    var snapshot: AwakeningSnapshot?
    var onRemoteChange: (() -> Void)?
    let isCloudSyncActive = false
    var cloudSyncRequests: [Bool] = []
    var saveSucceeds = true
    func setCloudSyncEnabled(_ enabled: Bool) { cloudSyncRequests.append(enabled) }
    func loadSnapshot() -> AwakeningSnapshot? { snapshot }
    @discardableResult func saveSnapshot(_ value: AwakeningSnapshot) -> Bool { guard saveSucceeds else { return false }; snapshot = value; return true }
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
    var isButtonSoundEnabled = false
    func playButtonClick() {}
    @discardableResult func setAmbientSound(_ sound: AmbientSoundType) -> Bool { true }
    func speak(clip: VoiceClipKey, persona: VoicePersona, enabled: Bool) {}
    func tapLight(enabled: Bool) {}
    func tapMedium(enabled: Bool) {}
    func triggerLevelUpHaptic(enabled: Bool) {}
    func playSciFiDing(frequency: Double = 880, enabled: Bool) {}
    func speak(_ text: String, persona: VoicePersona, enabled: Bool) {}
    func stopSpeaking() {}
}

@MainActor final class NotificationManager {
    static let shared = NotificationManager()
    func requestPermission() async -> Bool { false }
    func syncReminders(globalEnabled: Bool, eveningHour: Int, codename: String, templates: [MissionTemplate]) {}
}

enum AmbientSoundType: String, CaseIterable, Identifiable {
    case off = "off"
    case distantThunder
    case rain
    case fireplace
    case pageTurning
    case morningCalm
    case gentleWisdom
    case winterDust
    case smallFire
    case meditationImpromptu
    case windswept
    case cursedLight

    var id: String { rawValue }
    static let ambientSounds: [Self] = [.off, .distantThunder, .rain, .fireplace, .pageTurning]
    static let musicTracks: [Self] = [.morningCalm, .gentleWisdom, .winterDust, .smallFire, .meditationImpromptu, .windswept, .cursedLight]
    var isProOnly: Bool { self != .off }
    static func isSupportedHistoryValue(_ raw: String) -> Bool {
        Self(rawValue: raw) != nil || ["starship", "deep_sea"].contains(raw)
    }
    private var metadata: (title: String, file: String, icon: String, volume: Float, author: String, source: String, license: String, changes: String) {
        switch self {
        case .off: return ("静音", "", "speaker.slash", 0, "", "", "", "")
        case .distantThunder: return ("远雷雨声", "focus-distant-thunder", "cloud.bolt.rain", 0.28, "Joseph SARDIN", "https://bigsoundbank.com/rain-and-storm-2-s0740.html", "CC0", "响度统一、循环交叉衔接与AAC转码。")
        case .rain: return ("轻柔雨声", "focus-gentle-rain", "cloud.rain", 0.34, "Joseph SARDIN", "https://bigsoundbank.com/rain-on-puddle-s1290.html", "CC0", "响度统一、循环交叉衔接与AAC转码。")
        case .fireplace: return ("温暖壁炉", "focus-fireplace", "flame", 0.34, "Joseph SARDIN", "https://bigsoundbank.com/fireplace-1-s0030.html", "CC0", "响度统一、循环交叉衔接与AAC转码。")
        case .pageTurning: return ("安静翻书", "focus-page-turning", "book", 0.64, "Voltiment555", "https://opengameart.org/content/book-flip-sounds", "CC0", "原始翻书样本按不规则间隔编排为240秒音轨，AAC转码。")
        case .morningCalm: return ("静谧流光", "focus-morning-calm", "sparkles", 0.22, "pmiller", "https://opengameart.org/content/calm-track", "CC0", "保留音乐结构和循环首尾，AAC转码。")
        case .gentleWisdom: return ("悠闲拍点", "focus-gentle-wisdom", "headphones", 0.22, "MonkeyKidGC", "https://opengameart.org/content/benkyou-lofi-loop", "CC BY 4.0", "原作 Benkyou - LoFi - Loop；保留音乐结构和循环首尾，转为320 kbit/s AAC-LC/M4A。")
        case .winterDust: return ("勿忘我", "focus-winter-dust", "pianokeys", 0.22, "Kistol", "https://opengameart.org/content/forget-me-not", "CC0", "保留音乐结构和循环首尾，AAC转码。")
        case .smallFire: return ("篝火吉他", "focus-small-fire", "guitars", 0.22, "Cal McEachern（Trex0n）", "https://opengameart.org/content/a-small-fire-will-do-calming-loop", "CC0", "保留64秒循环，增益+0.23 dB，AAC转码。")
        case .meditationImpromptu: return ("静思即兴", "focus-meditation-impromptu", "pianokeys", 0.22, "Kevin MacLeod（incompetech.com）", "https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100163", "CC BY 4.0", "原作 Meditation Impromptu 01；截取34.028至202.828秒，1.10秒交叉淡化，增益-0.4 dB，平移循环起点，转为144 kbit/s AAC-LC。")
        case .windswept: return ("风过原野", "focus-windswept", "wind", 0.22, "Kevin MacLeod（incompetech.com）", "https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100757", "CC BY 4.0", "原作 Windswept；截取18.803至166.103秒，1.45秒交叉淡化，增益-4.8 dB，平移循环起点，转为144 kbit/s AAC-LC。")
        case .cursedLight: return ("微光琴声", "focus-cursed-light", "moon.stars", 0.22, "Cethiel", "https://opengameart.org/content/cursed-light", "CC0", "完整48.94秒乐句，增益-6.49 dB，平移循环起点、边界淡化，AAC转码。")
        }
    }
    var displayName: String { metadata.title }
    var resourceName: String? { self == .off ? nil : metadata.file }
    var iconName: String { metadata.icon }
    var playbackVolume: Float { metadata.volume }
    var author: String { metadata.author }
    var sourceURL: URL? { URL(string: metadata.source) }
    var licenseName: String { metadata.license }
    var licenseURL: URL? {
        guard self != .off else { return nil }
        return URL(string: licenseName == "CC0" ? "https://creativecommons.org/publicdomain/zero/1.0/" : "https://creativecommons.org/licenses/by/4.0/")
    }
    var changes: String { metadata.changes }
}

enum VoiceClipKey: String, CaseIterable {
    case prologue0 = "prologue_0"
    case prologue1 = "prologue_1"
    case prologue3 = "prologue_3"
    case prologue4 = "prologue_4"
    case bindDone = "bind_done"
    case accept = "accept"
    case complete = "complete"
    case levelUp = "levelup"
    case allClear = "all_clear"
    case timerDone = "timer_done"
    case redeem = "redeem"
    case proPreview = "pro_preview"

    /// Persona-tailored Chinese script used both for offline AVSpeechSynthesizer fallback
    /// and as the canonical text for pre-generated `.m4a` voice packs.
    func script(for persona: VoicePersona) -> String {
        switch (persona, self) {
        // MARK: Calm (Default)
        case (.calm, .prologue0): return "正在检索现实频段。"
        case (.calm, .prologue1): return "在日复一日的惯性里，检测到一道尚未熄灭的微弱意志。"
        case (.calm, .prologue3): return "适配度百分之九十九点八。觉醒系统已锁定唯一宿主。"
        case (.calm, .prologue4): return "从此刻起，你在现实世界迈出的每一步，都将化作可量化的成长。"
        case (.calm, .bindDone): return "神经连接稳定。首批每日协议已下达，等待宿主接取。"
        case (.calm, .accept): return "任务已接取。去现实世界完成目标，系统等待你的归来。"
        case (.calm, .complete): return "叮，任务完成，属性与奖励已到账。"
        case (.calm, .levelUp): return "检测到能量突破。恭喜宿主，晋升新阶段。"
        case (.calm, .allClear): return "今日每日协议全部达成，全勤额外奖励已发放。"
        case (.calm, .timerDone): return "专注倒计时归零，宿主可以提交本次协议了。"
        case (.calm, .redeem): return "积分已核销，现实奖励发放成功，宿主请安心享用。"
        case (.calm, .proPreview): return "检测到高阶权限信号。冷静系统声线已就绪。"

        // MARK: Royal (高冷御姐 AI)
        case (.royal, .prologue0): return "频段检索中。让我看看，是谁惊动了沉睡的终端。"
        case (.royal, .prologue1): return "在平庸的人群里，你身上倒还残存着一丝难得的意志。"
        case (.royal, .prologue3): return "适配度百分之九十九点八。很好，从现在起，你归觉醒系统管辖。"
        case (.royal, .prologue4): return "别让我失望。你在现实迈出的每一步，我都会亲自记录。"
        case (.royal, .bindDone): return "连接稳固。首批协议已经摆在你面前了，开始行动吧，宿主。"
        case (.royal, .accept): return "既然接下了，就别半途而废。我在这里等你凯旋。"
        case (.royal, .complete): return "不错，勉强达到了我的预期。奖励已经打入你的档案。"
        case (.royal, .levelUp): return "哦？能量跃迁了。看来你比我想象的更有潜力，继续保持。"
        case (.royal, .allClear): return "今日协议全部清空。干得漂亮，今晚允许你稍微松一口气。"
        case (.royal, .timerDone): return "时间到了。抬起头来，把你的成果提交给系统吧。"
        case (.royal, .redeem): return "积分已扣除。这是你应得的犒劳，安心去享受吧。"
        case (.royal, .proPreview): return "高阶权限已确认。高冷御姐声线上线，别想在我眼皮底下偷懒。"

        // MARK: Partner (热血觉醒伙伴)
        case (.partner, .prologue0): return "信号搜索中！正在寻找真正的破局者！"
        case (.partner, .prologue1): return "找到了！这股不甘平庸的意志，绝对不会错！"
        case (.partner, .prologue3): return "适配度百分之九十九点八！觉醒系统正式与你绑定！"
        case (.partner, .prologue4): return "从今天起我们并肩作战，把现实里的每一次行动变成升级的燃料！"
        case (.partner, .bindDone): return "连接满格！首批每日协议已经就位，冲吧，宿主！"
        case (.partner, .accept): return "太棒了！协议已锁定，去现实世界拿下它！"
        case (.partner, .complete): return "干得漂亮！又拿下一项，我们的属性正在飙升！"
        case (.partner, .levelUp): return "太燃了！等级突破！你正在肉眼可见地变强！"
        case (.partner, .allClear): return "今日协议全清！全勤奖励到手，今天你就是最强宿主！"
        case (.partner, .timerDone): return "时间到！这段专注太稳了，快点击提交领取奖励吧！"
        case (.partner, .redeem): return "兑换成功！努力赚来的奖励最香了，尽情享受吧！"
        case (.partner, .proPreview): return "热血伙伴声线已上线！不管多难的协议，我都陪你一起打穿！"

        // MARK: Strict (毒舌督促官)
        case (.strict, .prologue0): return "频段扫描中。希望这次别又绑定一个三分钟热度的家伙。"
        case (.strict, .prologue1): return "行吧，至少你还算有点想改变现状的觉悟。"
        case (.strict, .prologue3): return "适配度百分之九十九点八。觉醒系统已强制接管你的自律。"
        case (.strict, .prologue4): return "少说漂亮话，从现在开始，用现实行动换你的经验值。"
        case (.strict, .bindDone): return "协议已经发下来了，别盯着屏幕发呆，赶紧接取干活。"
        case (.strict, .accept): return "接了就给我做完，别等下又找借口拖到明天。"
        case (.strict, .complete): return "总算做完了。奖励给你记上了，下一项别磨蹭。"
        case (.strict, .levelUp): return "嗯，升了一级。别飘，离真正的掌控者还远着呢。"
        case (.strict, .allClear): return "今天居然全部完成了？行，算你有点长进，全勤奖励拿去。"
        case (.strict, .timerDone): return "倒计时结束了。没摸鱼的话，就赶紧点提交吧。"
        case (.strict, .redeem): return "积分扣完了。这是你自己赚来的娱乐时间，玩完记得回来。"
        case (.strict, .proPreview): return "毒舌督促官已接管终端。不想被我念叨，就乖乖把任务清空。"
        }
    }
}


@MainActor final class LiveActivityManager {
    static let shared = LiveActivityManager()
    func startOrUpdateFocusActivity(title: String, subtitle: String, endDate: Date, totalSeconds: Int, remainingSeconds: Int, isPaused: Bool, isFreeFocus: Bool, themeID: CyberThemeID) {}
    func endAllFocusActivities() {}
}
