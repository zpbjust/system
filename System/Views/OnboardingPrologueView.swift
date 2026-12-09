import SwiftUI

struct OnboardingPrologueView: View {
    @EnvironmentObject var store: AwakeningStore
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    @State private var stage: Int = 0 // 0 = story prologue, 1 = codename & pack binding
    @State private var hasStartedPrologue: Bool = false
    @State private var visibleLineCount: Int = 0
    @State private var isSpeaking: Bool = false
    @State private var isAwakened: Bool = false
    @State private var shockwaveScale: CGFloat = 0.3
    @State private var shockwaveOpacity: Double = 0
    @State private var coreSpinOuter: Double = 0
    @State private var coreSpinInner: Double = 0

    @State private var codename: String = "宿主 0001"
    @State private var selectedPackID: String = BuiltInCatalog.packs[0].id
    @State private var prologueTask: Task<Void, Never>?

    private var palette: CyberPalette { store.palette }
    private var reduceMotion: Bool { systemReduceMotion || store.profile.reducedMotion }

    var body: some View {
        ZStack {
            palette.void.opacity(0.97).ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    HStack(spacing: 8) {
                        Text(stage == 0 ? "信号侦测中" : "神经连接初始化")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(3)
                            .foregroundColor(palette.text)
                        Text(stage == 0 ? "AWAKENING PROLOGUE" : "SYSTEM BINDING")
                            .font(.system(size: 9, design: .monospaced))
                            .tracking(2)
                            .foregroundColor(palette.quiet)
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            store.profile.enableVoice.toggle()
                            if !store.profile.enableVoice {
                                SensoryEngine.shared.stopSpeaking()
                            }
                            store.save()
                        } label: {
                            Label(store.profile.enableVoice ? "语音：开" : "语音：关", systemImage: store.profile.enableVoice ? "speaker.wave.2" : "speaker.slash")
                        }
                        .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))

                        if stage == 0 && hasStartedPrologue {
                            Button("重播序幕") {
                                startPrologueSequence()
                            }
                            .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                        }

                        if store.profile.hasCompletedOnboarding {
                            Button("返回终端") {
                                cancelPrologue()
                                store.activeOverlay = .none
                            }
                            .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                        }
                    }
                }
                .padding(.bottom, 10)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.aura.opacity(0.3)).frame(height: 1)
                }

                if stage == 0 {
                    prologueStage
                } else {
                    bindingStage
                }
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 16)
        }
        .onAppear {
            codename = store.profile.codename
            if !reduceMotion {
                withAnimation(.linear(duration: 12).repeatForever(autoreverses: false)) { coreSpinOuter = 360 }
                withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) { coreSpinInner = -360 }
            }
            startPrologueSequence()
        }
        .onDisappear {
            cancelPrologue()
        }
    }

    // MARK: - Stage 1: Story Prologue

    private var prologueStage: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 4)

            // Holographic Energy Core + Shockwave
            ZStack {
                Circle()
                    .stroke(palette.aura, lineWidth: 2)
                    .frame(width: 70, height: 70)
                    .scaleEffect(shockwaveScale)
                    .opacity(shockwaveOpacity)

                Circle()
                    .stroke(palette.aura.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .frame(width: 68, height: 68)
                    .rotationEffect(.degrees(coreSpinOuter))

                Circle()
                    .trim(from: 0.05, to: 0.45)
                    .stroke(palette.aura, lineWidth: 2)
                    .frame(width: 54, height: 54)
                    .rotationEffect(.degrees(coreSpinInner))

                Circle()
                    .trim(from: 0.55, to: 0.90)
                    .stroke(palette.pulse, lineWidth: 2)
                    .frame(width: 54, height: 54)
                    .rotationEffect(.degrees(coreSpinInner))

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.white, palette.aura, .clear],
                            center: .center,
                            startRadius: 1,
                            endRadius: 12
                        )
                    )
                    .frame(width: isAwakened ? 20 : 14, height: isAwakened ? 20 : 14)
                    .shadow(color: palette.aura, radius: isAwakened ? 14 : 6)
            }

            // Equalizer Wave
            HStack(spacing: 4) {
                ForEach(0..<11, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(i.isMultiple(of: 2) ? palette.aura : palette.pulse)
                        .frame(width: 3, height: isSpeaking ? CGFloat(8 + ((i * 7) % 14)) : 4)
                        .animation(
                            isSpeaking && !reduceMotion
                                ? .easeInOut(duration: 0.35 + Double(i % 3) * 0.12).repeatForever(autoreverses: true)
                                : .default,
                            value: isSpeaking
                        )
                }
            }
            .frame(height: 22)

            // Narrative Lines
            VStack(spacing: 7) {
                ForEach(BuiltInCatalog.prologueScript.prefix(visibleLineCount)) { line in
                    Text(line.text)
                        .font(
                            line.isDing
                                ? .system(size: 18, weight: .bold, design: .monospaced)
                                : .system(size: line.isStrong ? 16 : 13, weight: line.isStrong ? .semibold : .regular)
                        )
                        .tracking(line.isDing ? 4 : 1.8)
                        .foregroundColor(line.isDing ? palette.aura : (line.isStrong ? palette.text : palette.quiet))
                        .multilineTextAlignment(.center)
                        .transition(.opacity.combined(with: .offset(y: 8)))
                }
            }
            .frame(minHeight: 118)
            .animation(.easeOut(duration: 0.45), value: visibleLineCount)

            // CTA
            HStack(spacing: 14) {
                if visibleLineCount >= BuiltInCatalog.prologueScript.count {
                    Button("确认接入 · 唤醒系统 ↗") {
                        SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: store.profile.enableSFX)
                        SensoryEngine.shared.tapMedium(enabled: store.profile.enableHaptics)
                        withAnimation(.easeOut(duration: 0.25)) { stage = 1 }
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                } else {
                    Text("正在同步系统神经信号…")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(palette.quiet)
                    Button("跳过序幕 →") {
                        cancelPrologue()
                        withAnimation(.easeOut(duration: 0.25)) { stage = 1 }
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }
            }

            Spacer(minLength: 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Stage 2: Codename & Awakening Pack Selection

    private var bindingStage: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Text("ADAPTABILITY 99.8% // 宿主锁定")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(palette.aura)

                Text("建立你的\n觉醒协议")
                    .font(.system(size: 24, weight: .semibold))
                    .tracking(2.5)
                    .foregroundColor(palette.text)

                Text("确认宿主代号，并选择一套初始觉醒协议包。系统将立刻下发首批每日协议，后续随时可自由新增或修改。")
                    .font(.system(size: 11))
                    .foregroundColor(palette.quiet)
                    .lineSpacing(3)

                VStack(alignment: .leading, spacing: 5) {
                    Text("宿主代号")
                        .font(.system(size: 10))
                        .foregroundColor(palette.quiet)
                    TextField("宿主 0001", text: $codename)
                        .onChange(of: codename) { value in codename = String(value.prefix(12)) }
                        .font(.system(size: 13))
                        .foregroundColor(palette.text)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(palette.panel)
                        .overlay(Rectangle().stroke(palette.aura.opacity(0.45), lineWidth: 1))
                }
                .padding(.top, 4)

                Spacer()

                Button("建立连接，接入系统 ↗") {
                    let pack = BuiltInCatalog.packs.first(where: { $0.id == selectedPackID }) ?? BuiltInCatalog.packs[0]
                    store.completeOnboarding(codename: codename, pack: pack)
                }
                .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                .frame(maxWidth: .infinity)
            }
            .frame(width: 220)
            .padding(.trailing, 14)
            .overlay(alignment: .trailing) {
                Rectangle().fill(palette.aura.opacity(0.18)).frame(width: 1)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(BuiltInCatalog.packs) { pack in
                        let selected = pack.id == selectedPackID
                        Button {
                            selectedPackID = pack.id
                            SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                        } label: {
                            VStack(alignment: .leading, spacing: 7) {
                                HStack {
                                    Text(pack.tag)
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundColor(palette.pulse)
                                    Spacer()
                                    if selected {
                                        Text("已选定")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundColor(palette.buttonInk)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(palette.aura)
                                    }
                                }
                                Text(pack.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .tracking(1.8)
                                    .foregroundColor(palette.text)
                                Text(pack.subtitle)
                                    .font(.system(size: 10))
                                    .foregroundColor(palette.quiet)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)

                                Divider().overlay(palette.aura.opacity(0.2))

                                VStack(alignment: .leading, spacing: 4) {
                                    ForEach(pack.templates) { t in
                                        Text("· \(t.title)（\(t.attribute.rawValue)）")
                                            .font(.system(size: 10))
                                            .foregroundColor(palette.text.opacity(0.9))
                                            .lineLimit(1)
                                    }
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .frame(width: 168, height: 225, alignment: .topLeading)
                            .background(selected ? palette.panelHigh : palette.panel)
                            .overlay(Rectangle().stroke(selected ? palette.aura : palette.aura.opacity(0.24), lineWidth: selected ? 1.6 : 1))
                        }
                        .buttonStyle(CyberSoundButtonStyle())
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .padding(.top, 12)
    }

    // MARK: - Story Timeline Runner

    private func startPrologueSequence() {
        cancelPrologue()
        hasStartedPrologue = true
        visibleLineCount = 0
        isSpeaking = true
        isAwakened = false

        prologueTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 250_000_000)
            let clipMap: [Int: VoiceClipKey] = [0: .prologue0, 1: .prologue1, 3: .prologue3, 4: .prologue4]

            for line in BuiltInCatalog.prologueScript {
                if Task.isCancelled { return }
                visibleLineCount = line.id + 1

                if line.isDing {
                    isAwakened = true
                    SensoryEngine.shared.playSciFiDing(frequency: 940, enabled: store.profile.enableSFX)
                    SensoryEngine.shared.tapMedium(enabled: store.profile.enableHaptics)
                    if !reduceMotion {
                        shockwaveScale = 0.3
                        shockwaveOpacity = 0.95
                        withAnimation(.easeOut(duration: 0.9)) {
                            shockwaveScale = 3.2
                            shockwaveOpacity = 0
                        }
                    }
                    try? await Task.sleep(nanoseconds: 700_000_000)
                } else if !line.spoken.isEmpty {
                    if let clip = clipMap[line.id] {
                        await SensoryEngine.shared.speakAndWait(clip: clip, persona: store.effectiveVoicePersona, enabled: store.profile.enableVoice)
                    } else {
                        await SensoryEngine.shared.speakAndWait(line.spoken, persona: store.effectiveVoicePersona, enabled: store.profile.enableVoice)
                    }
                    if Task.isCancelled { return }
                    // Natural breathing pause between finished sentences
                    try? await Task.sleep(nanoseconds: 420_000_000)
                }
            }
            if !Task.isCancelled {
                isSpeaking = false
            }
        }
    }

    private func cancelPrologue() {
        prologueTask?.cancel()
        prologueTask = nil
        isSpeaking = false
        SensoryEngine.shared.stopSpeaking()
    }
}
