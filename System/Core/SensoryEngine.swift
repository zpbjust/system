import AVFoundation
import CoreHaptics
import UIKit

@MainActor
final class SensoryEngine {
    static let shared = SensoryEngine()

    private let synthesizer = AVSpeechSynthesizer()
    private var voicePlayer: AVAudioPlayer?
    private var hapticEngine: CHHapticEngine?
    private var audioEngine = AVAudioEngine()
    private var playerNode = AVAudioPlayerNode()
    private var isAudioEngineReady = false

    private init() {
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
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)
        audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: format)
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try audioEngine.start()
            isAudioEngineReady = true
        } catch {
            isAudioEngineReady = false
        }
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

    // MARK: - Sci-Fi Ding Synthesizer (Zero external audio file dependency)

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

    // MARK: - System Voice Narration (Bundled AI Voice Pack -> AVSpeechSynthesizer Fallback)

    func speak(_ text: String, persona: VoicePersona, enabled: Bool, clipKey: String? = nil) {
        guard enabled else { return }
        stopSpeaking()

        // 1. Prefer bundled pre-generated AI voice clip: e.g. `royal_levelup.m4a` or `calm_complete.mp3`
        if let key = clipKey {
            let baseName = "\(persona.rawValue)_\(key)"
            for ext in ["m4a", "mp3", "caf", "wav"] {
                if let url = Bundle.main.url(forResource: baseName, withExtension: ext),
                   let player = try? AVAudioPlayer(contentsOf: url) {
                    voicePlayer = player
                    player.volume = 0.95
                    player.play()
                    return
                }
            }
        }

        // 2. Fallback to iOS offline AVSpeechSynthesizer
        guard !text.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.rate = persona.rate
        utterance.pitchMultiplier = persona.pitch
        utterance.volume = 0.92
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        voicePlayer?.stop()
        voicePlayer = nil
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
}
