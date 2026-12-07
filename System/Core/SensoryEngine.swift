import AVFoundation
import CoreHaptics
import UIKit

enum AmbientSoundType: String, CaseIterable, Identifiable {
    case off = "off"
    case rain = "rain"
    case starship = "starship"
    case deepSea = "deep_sea"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .off: return "静音"
        case .rain: return "细雨白噪"
        case .starship: return "太空舱底噪"
        case .deepSea: return "深海脉冲"
        }
    }

    var iconName: String {
        switch self {
        case .off: return "speaker.slash"
        case .rain: return "cloud.rain"
        case .starship: return "sparkles"
        case .deepSea: return "water.waves"
        }
    }

    var isProOnly: Bool { self != .off }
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
    private var ambientPlayerNode = AVAudioPlayerNode()
    private var clickBuffer: AVAudioPCMBuffer?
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
        audioEngine.attach(ambientPlayerNode)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)
        audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: format)
        audioEngine.connect(clickPlayerNode, to: audioEngine.mainMixerNode, format: format)
        audioEngine.connect(ambientPlayerNode, to: audioEngine.mainMixerNode, format: format)
        clickBuffer = makeButtonClickBuffer(format: format)
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try audioEngine.start()
            isAudioEngineReady = true
        } catch {
            isAudioEngineReady = false
        }
    }

    private func makeButtonClickBuffer(format: AVAudioFormat?) -> AVAudioPCMBuffer? {
        guard let format else { return nil }
        let sampleRate = 44_100.0
        let duration = 0.028
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            // Crisp holographic micro-click: rapid downward pitch chirp + soft transient
            let freq = 1480.0 - 560.0 * min(1.0, t / 0.022)
            let env = exp(-t * 145.0) * min(1.0, t / 0.0012)
            let tone = sin(2.0 * .pi * freq * t) * 0.72 + sin(2.0 * .pi * freq * 1.98 * t) * 0.28
            channel[i] = Float(tone * env * 0.16)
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

    // MARK: - Sci-Fi Ding Synthesizer

    func playSciFiDing(frequency: Double = 880, enabled: Bool) {
        guard enabled else { return }
        if !audioEngine.isRunning {
            try? audioEngine.start()
        }
        guard isAudioEngineReady,
              let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1) else { return }

        let sampleRate = 44_100.0
        let duration = 0.45
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let sweepFreq = frequency * (1.0 + 0.42 * min(1.0, t / 0.14))
            let env = exp(-t * 8.5) * min(1.0, t / 0.015)
            let wave = sin(2.0 * .pi * sweepFreq * t) * 0.65 + sin(2.0 * .pi * sweepFreq * 2.0 * t) * 0.25
            channel[i] = Float(wave * env * 0.24)
        }

        playerNode.stop()
        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        playerNode.play()
    }

    // MARK: - Local Ambient White-Noise Synthesizer (Zero External Audio Files)

    func setAmbientSound(_ type: AmbientSoundType) {
        currentAmbientSound = type
        ambientPlayerNode.stop()
        guard type != .off else { return }

        if !audioEngine.isRunning {
            try? audioEngine.start()
        }
        guard isAudioEngineReady,
              let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1) else { return }

        let sampleRate = 44_100.0
        let duration = 4.0
        let count = Int(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)),
              let ch = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = AVAudioFrameCount(count)

        var lastOut = 0.0
        var lastOut2 = 0.0
        for i in 0..<count {
            let t = Double(i) / sampleRate
            // Seamless crossfade envelope at loop edges
            let edgeFade = min(1.0, min(t / 0.08, (duration - t) / 0.08))
            let white = Double.random(in: -1.0...1.0)
            var sample = 0.0

            switch type {
            case .off:
                sample = 0
            case .rain:
                // Soft low-pass filtered rain patter
                lastOut = 0.88 * lastOut + 0.12 * white
                sample = lastOut * 0.18
            case .starship:
                // Warm sci-fi cabin low hum + gentle air circulation
                lastOut = 0.965 * lastOut + 0.035 * white
                let drone = sin(2.0 * .pi * 62.0 * t) * 0.055 + sin(2.0 * .pi * 93.0 * t) * 0.025
                sample = lastOut * 0.14 + drone
            case .deepSea:
                // Slow breathing ocean swell
                lastOut = 0.94 * lastOut + 0.06 * white
                lastOut2 = 0.97 * lastOut2 + 0.03 * lastOut
                let swell = 0.55 + 0.45 * sin(2.0 * .pi * 0.25 * t)
                sample = lastOut2 * 0.28 * swell
            }
            ch[i] = Float(sample * edgeFade)
        }

        ambientPlayerNode.scheduleBuffer(buffer, at: nil, options: [.loops], completionHandler: nil)
        ambientPlayerNode.play()
    }

    func stopAmbientSound() {
        currentAmbientSound = .off
        ambientPlayerNode.stop()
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
            synthesizer.speak(utterance)
        }
    }

    func speak(_ text: String, persona: VoicePersona, enabled: Bool, clipKey: String? = nil) {
        guard enabled else { return }
        stopSpeaking()

        // 1. Prefer bundled pre-generated AI voice clip: e.g. `royal_levelup.m4a`
        if let key = clipKey, let player = loadVoicePackPlayer(persona: persona, key: key) {
            voicePlayer = player
            player.volume = 0.95
            player.play()
            return
        }

        // 2. Fallback to iOS offline AVSpeechSynthesizer with distinct speaker per persona
        guard !text.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = bestSystemVoice(for: persona)
        utterance.rate = persona.rate
        utterance.pitchMultiplier = persona.pitch
        utterance.volume = 0.92
        synthesizer.speak(utterance)
    }

    private func bestSystemVoice(for persona: VoicePersona) -> AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice(language: "zh-CN")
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
