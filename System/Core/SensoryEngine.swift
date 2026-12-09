import AVFoundation
import CoreHaptics
import UIKit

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

enum SoundCue: Hashable {
    case accept
    case complete
    case sparkle
    case levelUp
}

@MainActor
final class SensoryEngine: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    static let shared = SensoryEngine()

    private let synthesizer = AVSpeechSynthesizer()
    private var voicePlayer: AVAudioPlayer?
    private var speechContinuation: CheckedContinuation<Void, Never>?
    private var hapticEngine: CHHapticEngine?
    private var audioEngine = AVAudioEngine()
    private var playerNode = AVAudioPlayerNode()
    private var clickPlayerNode = AVAudioPlayerNode()
    private var reverbNode = AVAudioUnitReverb()
    private var ambientMusicPlayer: AVAudioPlayer?
    private var fadingOutPlayer: AVAudioPlayer?
    private var clickBuffer: AVAudioPCMBuffer?
    private var cueBuffers: [SoundCue: AVAudioPCMBuffer] = [:]
    private(set) var currentAmbientSound: AmbientSoundType = .off
    private var isAudioEngineReady = false
    var isButtonSoundEnabled: Bool = true

    private override init() {
        super.init()
        synthesizer.delegate = self
        setupHaptics()
        setupAudioEngine()
    }

    private func setupHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            hapticEngine = try CHHapticEngine()
            try hapticEngine?.start()
        } catch {
            hapticEngine = nil
        }
    }

    private func setupAudioEngine() {
        audioEngine.attach(playerNode)
        audioEngine.attach(clickPlayerNode)
        audioEngine.attach(reverbNode)

        reverbNode.loadFactoryPreset(.mediumHall)
        reverbNode.wetDryMix = 16

        let stereoFormat = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)
        // Chimes go through subtle spatial hall reverb for crystalline stereo depth
        audioEngine.connect(playerNode, to: reverbNode, format: stereoFormat)
        audioEngine.connect(reverbNode, to: audioEngine.mainMixerNode, format: stereoFormat)
        // Tactile glass button click goes dry for crisp, zero-blur responsiveness
        audioEngine.connect(clickPlayerNode, to: audioEngine.mainMixerNode, format: stereoFormat)

        // Prefer studio-mastered CC0 Kenney Interface Sounds bundled in Resources/SFX,
        // with automatic fallback to synthesized stereo buffers if unavailable.
        clickBuffer = loadBundledSFXBuffer(named: "sfx-click", targetFormat: stereoFormat, gain: 0.42)
            ?? makeButtonClickBuffer(format: stereoFormat)
        cueBuffers[.accept] = loadBundledSFXBuffer(named: "sfx-accept", targetFormat: stereoFormat, gain: 0.52)
            ?? makeChordCueBuffer(
                format: stereoFormat,
                notes: [
                    (freq: 587.33, start: 0.000, decay: 7.5, gain: 0.16, pan: -0.18),
                    (freq: 880.00, start: 0.055, decay: 6.2, gain: 0.19, pan: 0.18)
                ],
                duration: 0.42
            )
        cueBuffers[.complete] = loadBundledSFXBuffer(named: "sfx-complete", targetFormat: stereoFormat, gain: 0.56)
            ?? makeChordCueBuffer(
                format: stereoFormat,
                notes: [
                    (freq: 523.25, start: 0.000, decay: 6.5, gain: 0.15, pan: -0.25),
                    (freq: 659.25, start: 0.048, decay: 6.0, gain: 0.16, pan: -0.08),
                    (freq: 783.99, start: 0.096, decay: 5.5, gain: 0.17, pan: 0.10),
                    (freq: 1046.50, start: 0.145, decay: 4.5, gain: 0.18, pan: 0.25)
                ],
                duration: 0.68
            )
        cueBuffers[.sparkle] = loadBundledSFXBuffer(named: "sfx-sparkle", targetFormat: stereoFormat, gain: 0.58)
            ?? makeChordCueBuffer(
                format: stereoFormat,
                notes: [
                    (freq: 698.46, start: 0.000, decay: 6.8, gain: 0.14, pan: -0.24),
                    (freq: 880.00, start: 0.045, decay: 6.2, gain: 0.15, pan: -0.08),
                    (freq: 1046.50, start: 0.090, decay: 5.4, gain: 0.16, pan: 0.10),
                    (freq: 1318.51, start: 0.138, decay: 4.6, gain: 0.17, pan: 0.26)
                ],
                duration: 0.72
            )
        cueBuffers[.levelUp] = loadBundledSFXBuffer(named: "sfx-levelup", targetFormat: stereoFormat, gain: 0.62)
            ?? makeChordCueBuffer(
                format: stereoFormat,
                notes: [
                    (freq: 261.63, start: 0.000, decay: 3.4, gain: 0.16, pan: 0.00),
                    (freq: 523.25, start: 0.000, decay: 4.8, gain: 0.14, pan: -0.28),
                    (freq: 783.99, start: 0.055, decay: 4.6, gain: 0.15, pan: -0.10),
                    (freq: 987.77, start: 0.110, decay: 4.2, gain: 0.15, pan: 0.10),
                    (freq: 1174.66, start: 0.165, decay: 3.8, gain: 0.16, pan: 0.22),
                    (freq: 1567.98, start: 0.220, decay: 3.2, gain: 0.16, pan: 0.30)
                ],
                duration: 1.05
            )

        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try audioEngine.start()
            isAudioEngineReady = true
        } catch {
            isAudioEngineReady = false
        }
    }

    private func loadBundledSFXBuffer(named name: String, targetFormat: AVAudioFormat?, gain: Float) -> AVAudioPCMBuffer? {
        guard let targetFormat,
              let url = Bundle.main.url(forResource: name, withExtension: "m4a", subdirectory: "SFX"),
              let file = try? AVAudioFile(forReading: url) else { return nil }
        let srcFormat = file.processingFormat
        let srcFrames = AVAudioFrameCount(file.length)
        guard srcFrames > 0,
              let srcBuffer = AVAudioPCMBuffer(pcmFormat: srcFormat, frameCapacity: srcFrames) else { return nil }
        do {
            try file.read(into: srcBuffer)
        } catch {
            return nil
        }

        let ratio = targetFormat.sampleRate / srcFormat.sampleRate
        let dstCapacity = AVAudioFrameCount(ceil(Double(srcBuffer.frameLength) * ratio)) + 64
        guard let converter = AVAudioConverter(from: srcFormat, to: targetFormat),
              let dstBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: dstCapacity) else { return nil }

        var consumed = false
        var convError: NSError?
        converter.convert(to: dstBuffer, error: &convError) { _, outStatus in
            if consumed {
                outStatus.pointee = .endOfStream
                return nil
            }
            consumed = true
            outStatus.pointee = .haveData
            return srcBuffer
        }
        guard convError == nil, dstBuffer.frameLength > 0, let channels = dstBuffer.floatChannelData else { return nil }
        for ch in 0..<Int(targetFormat.channelCount) {
            let data = channels[ch]
            for i in 0..<Int(dstBuffer.frameLength) {
                data[i] *= gain
            }
        }
        return dstBuffer
    }

    private func makeButtonClickBuffer(format: AVAudioFormat?) -> AVAudioPCMBuffer? {
        guard let format, format.channelCount == 2 else { return nil }
        let sampleRate = 44_100.0
        let duration = 0.024
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let left = buffer.floatChannelData?[0],
              let right = buffer.floatChannelData?[1] else { return nil }
        buffer.frameLength = frameCount

        var bodyPhase = 0.0
        var glassPhase = 0.0
        var shimmerPhase = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            // Phase-integrated warm mechanical body (250Hz -> 105Hz) + delicate crystal glass overtone
            let bodyFreq = 105.0 + 145.0 * exp(-t * 280.0)
            bodyPhase += (2.0 * .pi * bodyFreq) / sampleRate
            glassPhase += (2.0 * .pi * 1960.0) / sampleRate
            shimmerPhase += (2.0 * .pi * 3920.0) / sampleRate

            let attack = min(1.0, t / 0.0014)
            let body = sin(bodyPhase) * exp(-t * 210.0) * 0.55
            let glass = sin(glassPhase) * exp(-t * 260.0) * 0.30
            let shimmer = sin(shimmerPhase) * exp(-t * 420.0) * 0.12
            let sample = Float((body + glass + shimmer) * attack * 0.17)
            left[i] = sample
            right[i] = sample
        }
        return buffer
    }

    private func makeChordCueBuffer(
        format: AVAudioFormat?,
        notes: [(freq: Double, start: Double, decay: Double, gain: Double, pan: Double)],
        duration: Double
    ) -> AVAudioPCMBuffer? {
        guard let format, format.channelCount == 2 else { return nil }
        let sampleRate = 44_100.0
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let left = buffer.floatChannelData?[0],
              let right = buffer.floatChannelData?[1] else { return nil }
        buffer.frameLength = frameCount

        for i in 0..<Int(frameCount) {
            left[i] = 0
            right[i] = 0
        }

        for note in notes {
            let startIdx = Int(note.start * sampleRate)
            guard startIdx < Int(frameCount) else { continue }
            let leftGain = Float(cos((note.pan + 1.0) * .pi * 0.25))
            let rightGain = Float(sin((note.pan + 1.0) * .pi * 0.25))
            let omega = 2.0 * .pi * note.freq
            for i in startIdx..<Int(frameCount) {
                let dt = Double(i - startIdx) / sampleRate
                // Smooth 10ms sine-like attack + exponential bell decay + subtle 2nd/3rd glassy harmonics
                let attack = 0.5 - 0.5 * cos(.pi * min(1.0, dt / 0.010))
                let env = attack * exp(-dt * note.decay)
                let fundamental = sin(omega * dt) * 0.72
                let harmonic2 = sin(omega * 2.0 * dt) * 0.20 * exp(-dt * (note.decay * 1.4))
                let harmonic3 = sin(omega * 3.0 * dt) * 0.08 * exp(-dt * (note.decay * 2.2))
                let sample = Float((fundamental + harmonic2 + harmonic3) * env * note.gain)
                left[i] += sample * leftGain
                right[i] += sample * rightGain
            }
        }

        // Soft limiter to guarantee zero clipping
        for i in 0..<Int(frameCount) {
            left[i] = tanh(left[i])
            right[i] = tanh(right[i])
        }
        return buffer
    }

    func playButtonClick() {
        guard isButtonSoundEnabled else { return }
        if !audioEngine.isRunning {
            try? audioEngine.start()
        }
        guard isAudioEngineReady, let buffer = clickBuffer else { return }
        clickPlayerNode.stop()
        clickPlayerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        clickPlayerNode.play()
    }

    // MARK: - Haptics

    func tapLight(enabled: Bool) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func tapMedium(enabled: Bool) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func triggerLevelUpHaptic(enabled: Bool) {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    // MARK: - Spatial Crystalline Sound Cues

    func playCue(_ cue: SoundCue, enabled: Bool) {
        guard enabled else { return }
        if !audioEngine.isRunning {
            try? audioEngine.start()
        }
        guard isAudioEngineReady, let buffer = cueBuffers[cue] else { return }
        playerNode.stop()
        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        playerNode.play()
    }

    func playSciFiDing(frequency: Double = 880, enabled: Bool) {
        let cue: SoundCue
        if frequency >= 1020 {
            cue = .levelUp
        } else if frequency >= 960 {
            cue = .sparkle
        } else if frequency <= 760 {
            cue = .accept
        } else {
            cue = .complete
        }
        playCue(cue, enabled: enabled)
    }

    // MARK: - Bundled Focus Music (Smooth Crossfade + Voice Ducking)

    var isAmbientSoundPlaying: Bool { ambientMusicPlayer?.isPlaying == true }

    @discardableResult
    func setAmbientSound(_ type: AmbientSoundType) -> Bool {
        if currentAmbientSound == type, isAmbientSoundPlaying { return true }
        stopAmbientSound()
        guard type != .off else { return true }
        guard let name = type.resourceName,
              let url = Bundle.main.url(forResource: name, withExtension: "m4a", subdirectory: "FocusMusic") else { return false }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = 0.01
            player.prepareToPlay()
            try AVAudioSession.sharedInstance().setActive(true)
            guard player.play() else { return false }
            player.setVolume(type.playbackVolume, fadeDuration: 0.45)
            ambientMusicPlayer = player
            currentAmbientSound = type
            return true
        } catch {
            return false
        }
    }

    func stopAmbientSound() {
        if let player = ambientMusicPlayer {
            fadingOutPlayer?.stop()
            fadingOutPlayer = player
            player.setVolume(0, fadeDuration: 0.25)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { [weak self, weak player] in
                player?.stop()
                if self?.fadingOutPlayer === player {
                    self?.fadingOutPlayer = nil
                }
            }
        }
        ambientMusicPlayer = nil
        currentAmbientSound = .off
    }

    private func duckAmbientForSpeech(_ duck: Bool) {
        guard let player = ambientMusicPlayer, currentAmbientSound != .off else { return }
        let target = duck ? currentAmbientSound.playbackVolume * 0.32 : currentAmbientSound.playbackVolume
        player.setVolume(target, fadeDuration: 0.25)
    }

    // MARK: - System Voice Narration (Bundled AI Voice Pack -> AVSpeechSynthesizer Fallback)

    func speak(clip: VoiceClipKey, persona: VoicePersona, enabled: Bool) {
        speak(clip.script(for: persona), persona: persona, enabled: enabled, clipKey: clip.rawValue)
    }

    func speakAndWait(clip: VoiceClipKey, persona: VoicePersona, enabled: Bool) async {
        await speakAndWait(clip.script(for: persona), persona: persona, enabled: enabled, clipKey: clip.rawValue)
    }

    func speakAndWait(_ text: String, persona: VoicePersona, enabled: Bool, clipKey: String? = nil) async {
        guard enabled else {
            let fallbackSeconds = min(2.8, max(1.3, Double(text.count) * 0.11))
            try? await Task.sleep(nanoseconds: UInt64(fallbackSeconds * 1_000_000_000))
            return
        }

        stopSpeaking()

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            speechContinuation = continuation

            if let key = clipKey, let player = loadVoicePackPlayer(persona: persona, key: key) {
                voicePlayer = player
                voicePlayer?.delegate = self
                voicePlayer?.volume = 0.95
                if voicePlayer?.play() == true {
                    return
                }
            }

            guard !text.isEmpty else {
                resumeSpeechContinuation()
                return
            }

            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = bestSystemVoice(for: persona)
            utterance.rate = persona.rate
            utterance.pitchMultiplier = persona.pitch
            utterance.volume = 0.92
            duckAmbientForSpeech(true)
            synthesizer.speak(utterance)
        }
    }

    func speak(_ text: String, persona: VoicePersona, enabled: Bool, clipKey: String? = nil) {
        guard enabled else { return }
        stopSpeaking()

        // 1. Prefer bundled pre-generated AI voice clip: e.g. `royal_levelup.m4a`
        if let key = clipKey, let player = loadVoicePackPlayer(persona: persona, key: key) {
            voicePlayer = player
            player.delegate = self
            player.volume = 0.95
            duckAmbientForSpeech(true)
            player.play()
            return
        }

        // 2. Fallback to iOS offline AVSpeechSynthesizer with highest-quality available zh-CN voice
        guard !text.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = bestSystemVoice(for: persona)
        utterance.rate = persona.rate
        utterance.pitchMultiplier = persona.pitch
        utterance.volume = 0.92
        duckAmbientForSpeech(true)
        synthesizer.speak(utterance)
    }

    private func bestSystemVoice(for persona: VoicePersona) -> AVSpeechSynthesisVoice? {
        let zhVoices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.lowercased().hasPrefix("zh-cn") }
        if let premium = zhVoices.first(where: { $0.quality == .premium }) { return premium }
        if let enhanced = zhVoices.first(where: { $0.quality == .enhanced }) { return enhanced }
        return AVSpeechSynthesisVoice(language: "zh-CN")
    }

    func stopSpeaking() {
        voicePlayer?.delegate = nil
        voicePlayer?.stop()
        voicePlayer = nil
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        resumeSpeechContinuation()
    }

    private func loadVoicePackPlayer(persona: VoicePersona, key: String) -> AVAudioPlayer? {
        let baseName = "\(persona.rawValue)_\(key)"
        for ext in ["m4a", "mp3", "caf", "wav"] {
            if let url = Bundle.main.url(forResource: baseName, withExtension: ext)
                ?? Bundle.main.url(forResource: baseName, withExtension: ext, subdirectory: "VoicePacks"),
               let player = try? AVAudioPlayer(contentsOf: url) {
                return player
            }
        }
        return nil
    }

    private func resumeSpeechContinuation() {
        duckAmbientForSpeech(false)
        if let cont = speechContinuation {
            speechContinuation = nil
            cont.resume()
        }
    }

    // MARK: - AVSpeechSynthesizerDelegate & AVAudioPlayerDelegate

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.resumeSpeechContinuation()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.resumeSpeechContinuation()
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.resumeSpeechContinuation()
        }
    }
}
