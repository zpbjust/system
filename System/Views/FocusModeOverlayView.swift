import SwiftUI

struct FocusModeOverlayView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    @State private var ringSpin: Double = 0
    @State private var innerSpin: Double = 0
    @State private var showMusicCredits = false

    private var palette: CyberPalette { store.palette }
    private var reduceMotion: Bool { systemReduceMotion || store.profile.reducedMotion }

    private let freePresets: [Int] = [15, 25, 45, 60]

    private var formattedFreeTimer: String {
        let secs = max(0, store.timerTotalSeconds > 0 ? store.timerRemainingSeconds : store.freeFocusDurationMinutes * 60)
        return String(format: "%02d:%02d", secs / 60, secs % 60)
    }

    private var freeProgress: Double {
        guard store.timerTotalSeconds > 0 else { return 0 }
        let elapsed = max(0, store.timerTotalSeconds - store.timerRemainingSeconds)
        return min(1.0, Double(elapsed) / Double(store.timerTotalSeconds))
    }

    var body: some View {
        ZStack {
            CyberBackdrop(palette: palette)

            let isFree = store.isFreeFocusMode || store.currentMission == nil
            let mission = isFree ? nil : store.currentMission
            let isRunning = isFree ? store.timerIsRunning : (mission != nil && store.activeTimerMissionID == mission!.id && store.timerIsRunning)
            let isFinished = isFree ? false : (mission != nil && store.timerFinishedMissionID == mission!.id)
            let progress = isFree ? freeProgress : (mission.map { store.timerProgress(for: $0) } ?? 0)
            let timerDisplay = isFree ? formattedFreeTimer : (mission.map { store.formattedTimer(for: $0) } ?? "25:00")

            VStack(spacing: 14) {
                // Top Bar
                HStack {
                    HStack(spacing: 8) {
                        Rectangle()
                            .fill(isRunning ? palette.aura : palette.pulse)
                            .frame(width: 6, height: 6)
                            .shadow(color: isRunning ? palette.aura : palette.pulse, radius: 6)
                        Text(isFree ? "自由心流专注 // FREE FLOW HUD" : "沉浸专注终端 // FOCUS MODE")
                            .font(.system(size: 10, design: .monospaced))
                            .tracking(2)
                            .foregroundColor(palette.aura)
                    }
                    Spacer()
                    Text("今日专注 \(store.todayFocusMinutes)m · 累计 \(String(format: "%.1f", Double(store.totalFocusMinutes) / 60.0))h")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(palette.quiet)
                    Button("退出全屏") {
                        store.setAmbientSound(.off)
                        store.activeOverlay = .none
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }

                Spacer(minLength: 4)

                // Center Huge Cyber Desk-Clock Ring + Countdown
                HStack(spacing: 36) {
                    ZStack {
                        Circle()
                            .stroke(palette.aura.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                            .frame(width: 196, height: 196)
                            .rotationEffect(.degrees(ringSpin))

                        Circle()
                            .stroke(palette.wire.opacity(0.6), lineWidth: 5)
                            .frame(width: 174, height: 174)

                        Circle()
                            .trim(from: 0, to: max(0.02, progress))
                            .stroke(
                                LinearGradient(colors: [palette.aura, palette.pulse], startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 5, lineCap: .round)
                            )
                            .frame(width: 174, height: 174)
                            .rotationEffect(.degrees(-90))
                            .shadow(color: palette.aura.opacity(0.75), radius: 8)

                        Circle()
                            .trim(from: 0.1, to: 0.35)
                            .stroke(palette.pulse.opacity(0.55), lineWidth: 1.5)
                            .frame(width: 152, height: 152)
                            .rotationEffect(.degrees(innerSpin))

                        VStack(spacing: 4) {
                            Text(timerDisplay)
                                .font(.system(size: 46, weight: .light, design: .monospaced))
                                .foregroundColor(isFinished ? palette.pulse : palette.text)
                                .shadow(color: palette.aura.opacity(0.45), radius: 10)
                            Text(isFinished ? "计时已达成" : (isRunning ? "灵动岛同步中" : "等待启动"))
                                .font(.system(size: 10, design: .monospaced))
                                .tracking(2)
                                .foregroundColor(isFinished ? palette.pulse : palette.quiet)
                        }
                    }

                    // Right Info & Controls
                    VStack(alignment: .leading, spacing: 11) {
                        Text(isFree ? "STANDALONE POMODORO · 自动折算专注属性 & Boss 伤害" : (mission?.shortCode ?? ""))
                            .font(.system(size: 10, design: .monospaced))
                            .tracking(1.5)
                            .foregroundColor(palette.pulse)

                        Text(isFree ? "自由心流专注" : (mission?.title ?? ""))
                            .font(.system(size: 25, weight: .semibold, design: palette.id.titleFontDesign))
                            .tracking(1.5)
                            .foregroundColor(palette.text)
                            .lineLimit(2)

                        if isFree {
                            HStack(spacing: 6) {
                                ForEach(freePresets, id: \.self) { m in
                                    let selected = store.freeFocusDurationMinutes == m
                                    Button("\(m)m") {
                                        store.setFreeFocusDuration(m)
                                    }
                                    .font(.system(size: 11, weight: selected ? .bold : .regular, design: .monospaced))
                                    .foregroundColor(selected ? palette.buttonInk : palette.text)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(selected ? palette.aura : palette.panel)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.4), lineWidth: 1))
                                    .disabled(isRunning)
                                    .opacity(isRunning && !selected ? 0.45 : 1)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(store.previewingFocusSound.map { "试听：\($0.displayName) · 15秒" } ?? "专注音乐 · 离线循环")
                                    .font(.system(size: 10)).foregroundColor(palette.quiet)
                                Spacer()
                                Button("音乐来源") { showMusicCredits = true }
                                    .font(.system(size: 10)).foregroundColor(palette.pulse)
                            }
                            musicRow("环境音", sounds: AmbientSoundType.ambientSounds)
                            musicRow("轻音乐", sounds: AmbientSoundType.musicTracks)
                        }

                        // Primary Controls
                        HStack(spacing: 10) {
                            Button(isRunning ? "暂停专注" : "启动专注 ↗") {
                                if isRunning {
                                    store.pauseTimer()
                                } else if isFree {
                                    store.startOrResumeFreeFocus()
                                } else if let m = mission {
                                    store.startOrResumeTimer(for: m)
                                }
                            }
                            .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))

                            Button("重置") {
                                if isFree {
                                    store.resetFreeFocus()
                                } else if let m = mission {
                                    store.resetTimer(for: m)
                                }
                            }
                            .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))

                            if isFree {
                                Button("提前结算 ↗") {
                                    store.completeFreeFocusEarly()
                                }
                                .buttonStyle(CyberGhostButtonStyle(border: palette.pulse, text: palette.pulse))
                                .disabled(!store.canSettleFreeFocus)
                                .opacity(store.canSettleFreeFocus ? 1 : 0.45)
                            } else {
                                Button("完成并结算 ↗") {
                                    store.setAmbientSound(.off)
                                    store.activeOverlay = .none
                                    store.openConfirmPhase()
                                }
                                .buttonStyle(CyberGhostButtonStyle(border: palette.pulse, text: palette.pulse))
                            }
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Spacer(minLength: 4)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 16)
        }
        .onAppear {
            if !reduceMotion {
                withAnimation(.linear(duration: 24).repeatForever(autoreverses: false)) { ringSpin = 360 }
                withAnimation(.linear(duration: 14).repeatForever(autoreverses: false)) { innerSpin = -360 }
            }
        }
        .onDisappear {
            store.setAmbientSound(.off)
        }
        .sheet(isPresented: $showMusicCredits) { musicCredits }
    }

    private func musicRow(_ title: String, sounds: [AmbientSoundType]) -> some View {
        HStack(spacing: 6) {
            Text(title).font(.system(size: 9)).foregroundColor(palette.quiet).frame(width: 30)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(sounds) { sound in
                        let locked = sound.isProOnly && !purchaseManager.hasPremium
                        let active = store.ambientSound == sound
                        HStack(spacing: 4) {
                            Button {
                                if locked { store.openPaywall(from: .focusMode) }
                                else { store.setAmbientSound(sound) }
                            } label: {
                                HStack(spacing: 4) { Label(sound.displayName, systemImage: sound.iconName); if locked { Image(systemName: "lock.fill") } }
                                    .font(.system(size: 10, weight: active ? .bold : .regular))
                                    .foregroundColor(active ? palette.buttonInk : palette.text)
                                    .padding(.horizontal, 8).padding(.vertical, 5)
                                    .background(active ? palette.aura : palette.panel)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.4), lineWidth: 1))
                            }
                            .buttonStyle(CyberSoundButtonStyle())
                            .accessibilityIdentifier("focus.music.\(sound.rawValue)")
                            if sound != .off {
                                Button(store.previewingFocusSound == sound ? "停止" : "试听") {
                                    store.previewFocusSound(sound)
                                }
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(store.previewingFocusSound == sound ? palette.pulse : palette.aura)
                                .padding(.horizontal, 6).padding(.vertical, 5)
                                .overlay(Rectangle().stroke(palette.aura.opacity(0.3), lineWidth: 1))
                                .accessibilityLabel("\(sound.displayName)\(store.previewingFocusSound == sound ? "停止试听" : "试听15秒")")
                                .accessibilityIdentifier("focus.preview.\(sound.rawValue)")
                            }
                        }
                    }
                }
            }
        }
    }

    private var musicCredits: some View {
        ZStack {
            palette.panel.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("音乐来源与授权").font(.headline).foregroundColor(palette.text)
                    Spacer()
                    Button("返回专注") { showMusicCredits = false }.foregroundColor(palette.aura)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(AmbientSoundType.allCases.filter { $0 != .off }) { sound in
                            VStack(alignment: .leading, spacing: 5) {
                                Text("\(sound.displayName) · \(sound.author)").font(.subheadline).foregroundColor(palette.text)
                                HStack {
                                    if let source = sound.sourceURL { Link("原作品", destination: source) }
                                    if let license = sound.licenseURL { Link(sound.licenseName, destination: license) }
                                }.font(.caption).tint(palette.aura)
                                Text(sound.changes).font(.caption).foregroundColor(palette.quiet)
                            }
                            Divider().overlay(palette.quiet.opacity(0.2))
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }.padding(24)
        }.preferredColorScheme(.dark)
    }
}
