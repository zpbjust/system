import SwiftUI

struct SettingsOverlayView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State private var iconMessage: String?
    @State private var previewingProPersona: VoicePersona?

    private var palette: CyberPalette { store.palette }

    var body: some View {
        ZStack {
            palette.void.opacity(0.96).ignoresSafeArea()

            VStack(spacing: 10) {
                HStack {
                    HStack(spacing: 8) {
                        Text("系统设置")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(3)
                            .foregroundColor(palette.text)
                        Text("TERMINAL PREFERENCES")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                    }
                    Spacer()
                    Text(store.isCloudSyncActive ? "☁️ iCloud 同步已开启" : "💾 本地安全存储")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(palette.aura)
                        .padding(.trailing, 8)

                    Button("返回终端 ✕") {
                        store.save()
                        store.activeOverlay = .none
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.aura.opacity(0.3)).frame(height: 1)
                }

                ScrollView {
                    HStack(alignment: .top, spacing: 14) {
                        // Left Column: Rules & Appearance
                        VStack(spacing: 10) {
                            sectionCard("SYSTEM RULES // 终端规则") {
                                HStack {
                                    Text("宿主代号").font(.system(size: 12)).foregroundColor(palette.text)
                                    Spacer()
                                    TextField("宿主 0001", text: $store.profile.codename)
                                        .onChange(of: store.profile.codename) { value in store.profile.codename = String(value.prefix(12)) }
                                        .font(.system(size: 11))
                                        .foregroundColor(palette.text)
                                        .multilineTextAlignment(.trailing)
                                        .padding(5)
                                        .frame(width: 120)
                                        .background(palette.void)
                                        .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                                }

                                HStack {
                                    Text("跨日刷新时间").font(.system(size: 12)).foregroundColor(palette.text)
                                    Spacer()
                                    Picker("刷新时间", selection: $store.profile.dayResetHour) {
                                        ForEach(0...6, id: \.self) { h in
                                            Text("0\(h):00").tag(h)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .tint(palette.aura)
                                }

                                Toggle("启用突发支线任务", isOn: $store.profile.enableRandomQuest)
                                    .font(.system(size: 12))
                                    .foregroundColor(palette.text)
                                    .tint(palette.aura)

                                Toggle("断连保护卡自动生效", isOn: $store.profile.autoUseShield)
                                    .font(.system(size: 12))
                                    .foregroundColor(palette.text)
                                    .tint(palette.aura)
                            }

                            sectionCard("HOLOGRAM THEME // 终端全息配色") {
                                HStack(spacing: 6) {
                                    ForEach(CyberThemeID.allCases) { theme in
                                        let locked = theme.isProOnly && !purchaseManager.hasPremium
                                        let active = store.profile.themeID == theme
                                        Button {
                                            if locked {
                                                store.activeOverlay = .vip
                                            } else {
                                                store.profile.themeID = theme
                                                store.save()
                                            }
                                        } label: {
                                            VStack(spacing: 4) {
                                                Circle()
                                                    .fill(theme.palette.aura)
                                                    .frame(width: 14, height: 14)
                                                Text(locked ? "\(theme.displayName) 🔒" : theme.displayName)
                                                    .font(.system(size: 9))
                                                    .foregroundColor(active ? palette.aura : palette.quiet)
                                            }
                                            .padding(.vertical, 6)
                                            .frame(maxWidth: .infinity)
                                            .background(active ? palette.panelHigh : palette.void)
                                            .overlay(Rectangle().stroke(active ? palette.aura : palette.aura.opacity(0.25), lineWidth: 1))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            sectionCard("TERMINAL ICON // 终端图标") {
                                Menu("切换终端图标 ▾") {
                                    ForEach(CyberThemeID.allCases) { theme in
                                        Button(theme.displayName + (theme.isProOnly ? " · PRO" : "")) {
                                            guard !theme.isProOnly || purchaseManager.hasPremium else { store.activeOverlay = .vip; return }
                                            let icons: [CyberThemeID: String] = [.violet:"IconViolet", .amber:"IconAmber", .emerald:"IconEmerald"]
                                            UIApplication.shared.setAlternateIconName(icons[theme]) { error in
                                                DispatchQueue.main.async { iconMessage = error == nil ? "终端图标已切换。" : "图标切换失败，请稍后重试。" }
                                            }
                                        }
                                    }
                                }.font(.system(size: 11)).foregroundColor(palette.aura)
                                if let iconMessage { Text(iconMessage).font(.system(size: 10)).foregroundColor(palette.quiet) }
                            }
                        }

                        // Right Column: Sensory, Voice, Reminders & Backup
                        VStack(spacing: 10) {
                            sectionCard("SENSORY & VOICE // 感官与系统语音") {
                                Toggle("系统语音播报", isOn: $store.profile.enableVoice)
                                    .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)
                                Toggle("科幻提示音效", isOn: $store.profile.enableSFX)
                                    .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)
                                Toggle("触感反馈 (CoreHaptics)", isOn: $store.profile.enableHaptics)
                                    .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)
                                Toggle("减少动态效果", isOn: $store.profile.reducedMotion)
                                    .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)

                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("系统语音人格（点击即试听）")
                                            .font(.system(size: 10))
                                            .foregroundColor(palette.quiet)
                                        Spacer()
                                        Text("当前：\(store.effectiveVoicePersona.displayName)")
                                            .font(.system(size: 9, design: .monospaced))
                                            .foregroundColor(palette.aura)
                                    }

                                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                                        ForEach(VoicePersona.allCases) { p in
                                            let locked = p.isProOnly && !purchaseManager.hasPremium
                                            let isCurrent = store.effectiveVoicePersona == p
                                            let isPreviewing = previewingProPersona == p

                                            Button {
                                                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                                                SensoryEngine.shared.speak(clip: .proPreview, persona: p, enabled: true)
                                                if locked {
                                                    previewingProPersona = p
                                                } else {
                                                    previewingProPersona = nil
                                                    store.profile.voicePersona = p
                                                    store.save()
                                                }
                                            } label: {
                                                HStack(spacing: 5) {
                                                    Image(systemName: isPreviewing ? "waveform" : (isCurrent ? "checkmark.circle.fill" : "speaker.wave.2"))
                                                        .font(.system(size: 10))
                                                        .foregroundColor(isPreviewing ? palette.pulse : (isCurrent ? palette.aura : palette.quiet))
                                                    Text(p.displayName)
                                                        .font(.system(size: 10, weight: isCurrent || isPreviewing ? .semibold : .regular))
                                                        .foregroundColor(isCurrent || isPreviewing ? palette.text : palette.quiet)
                                                        .lineLimit(1)
                                                    Spacer(minLength: 2)
                                                    if locked {
                                                        Text("PRO")
                                                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                                                            .foregroundColor(palette.buttonInk)
                                                            .padding(.horizontal, 4)
                                                            .padding(.vertical, 1)
                                                            .background(palette.pulse)
                                                    }
                                                }
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 7)
                                                .background(isPreviewing ? palette.pulse.opacity(0.16) : (isCurrent ? palette.panelHigh : palette.void))
                                                .overlay(
                                                    Rectangle().stroke(
                                                        isPreviewing ? palette.pulse : (isCurrent ? palette.aura : palette.aura.opacity(0.24)),
                                                        lineWidth: isCurrent || isPreviewing ? 1.3 : 1
                                                    )
                                                )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }

                                    if let preview = previewingProPersona, !purchaseManager.hasPremium {
                                        HStack(spacing: 8) {
                                            Text("正在试听「\(preview.displayName)」")
                                                .font(.system(size: 10))
                                                .foregroundColor(palette.pulse)
                                            Spacer()
                                            Button("解锁 PRO 设为默认 ↗") {
                                                store.activeOverlay = .vip
                                            }
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(Color(hex: 0x14031C))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(palette.pulse)
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 6)
                                        .background(palette.pulse.opacity(0.1))
                                        .overlay(Rectangle().stroke(palette.pulse.opacity(0.45), lineWidth: 1))
                                    }
                                }
                            }

                            sectionCard("REMINDERS & PROLOGUE // 提醒与序幕") {
                                Toggle("系统口吻每日推送提醒", isOn: Binding(
                                    get: { store.profile.reminderEnabled },
                                    set: { newVal in
                                        store.profile.reminderEnabled = newVal
                                        Task {
                                            if newVal { _ = await NotificationManager.shared.requestPermission() }
                                            store.syncNotifications()
                                            store.save()
                                        }
                                    }
                                ))
                                .font(.system(size: 11)).foregroundColor(palette.text).tint(palette.aura)

                                if store.profile.reminderEnabled {
                                    HStack(spacing: 12) {
                                        HStack(spacing: 4) {
                                            Text("早间下达").font(.system(size: 10)).foregroundColor(palette.quiet)
                                            Picker("早间", selection: Binding(
                                                get: { store.profile.morningReminderHour },
                                                set: { h in
                                                    store.profile.morningReminderHour = h
                                                    store.syncNotifications()
                                                    store.save()
                                                }
                                            )) {
                                                ForEach(6...12, id: \.self) { h in
                                                    Text(String(format: "%02d:00", h)).tag(h)
                                                }
                                            }
                                            .pickerStyle(.menu)
                                            .tint(palette.aura)
                                        }

                                        HStack(spacing: 4) {
                                            Text("晚间预警").font(.system(size: 10)).foregroundColor(palette.quiet)
                                            Picker("晚间", selection: Binding(
                                                get: { store.profile.eveningReminderHour },
                                                set: { h in
                                                    store.profile.eveningReminderHour = h
                                                    store.syncNotifications()
                                                    store.save()
                                                }
                                            )) {
                                                ForEach(17...23, id: \.self) { h in
                                                    Text(String(format: "%02d:00", h)).tag(h)
                                                }
                                            }
                                            .pickerStyle(.menu)
                                            .tint(palette.aura)
                                        }
                                        Spacer()
                                    }
                                }

                                HStack(spacing: 8) {
                                    Button("重播觉醒序幕 ↗") {
                                        store.activeOverlay = .onboarding
                                    }
                                    .buttonStyle(CyberGhostButtonStyle(border: palette.pulse, text: palette.pulse))
                                    Spacer()
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
    }

    private func sectionCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(palette.quiet)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))
    }
}
