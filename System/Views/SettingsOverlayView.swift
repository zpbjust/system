import SwiftUI

struct SettingsOverlayView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State private var backupMessage: String?
    @State private var showImportSheet: Bool = false
    @State private var importJSONText: String = ""

    @State private var iconMessage: String?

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

                                HStack {
                                    Text("系统语音人格").font(.system(size: 11)).foregroundColor(palette.quiet)
                                    Spacer()
                                    Menu {
                                        ForEach(VoicePersona.allCases) { p in
                                            Button(p.isProOnly && !purchaseManager.hasPremium ? "\(p.displayName) (PRO)" : p.displayName) {
                                                if p.isProOnly && !purchaseManager.hasPremium {
                                                    store.activeOverlay = .vip
                                                } else {
                                                    store.profile.voicePersona = p
                                                    SensoryEngine.shared.speak("语音人格已切换。", persona: p, enabled: true)
                                                    store.save()
                                                }
                                            }
                                        }
                                    } label: {
                                        Text("\(store.effectiveVoicePersona.displayName) ▾")
                                            .font(.system(size: 11))
                                            .foregroundColor(palette.aura)
                                    }
                                }
                            }

                            sectionCard("REMINDERS & BACKUP // 提醒与档案备份") {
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
                                    Button("复制 JSON 备份") {
                                        if let json = store.exportBackupJSON() {
                                            UIPasteboard.general.string = json
                                            backupMessage = "完整档案 JSON 已复制到剪贴板。"
                                        }
                                    }
                                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))

                                    Button("导入 JSON") {
                                        showImportSheet = true
                                    }
                                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))

                                    Button("重播觉醒序幕 ↗") {
                                        store.activeOverlay = .onboarding
                                    }
                                    .buttonStyle(CyberGhostButtonStyle(border: palette.pulse, text: palette.pulse))
                                }

                                if let msg = backupMessage {
                                    Text(msg)
                                        .font(.system(size: 10))
                                        .foregroundColor(palette.aura)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .sheet(isPresented: $showImportSheet) {
            VStack(spacing: 12) {
                Text("粘贴档案 JSON 备份")
                    .font(.headline)
                TextEditor(text: $importJSONText)
                    .font(.system(size: 11, design: .monospaced))
                    .frame(minHeight: 160)
                    .border(Color.gray.opacity(0.3))
                HStack {
                    Button("取消") { showImportSheet = false }
                    Spacer()
                    Button("确认恢复") {
                        if store.importBackupJSON(importJSONText) {
                            backupMessage = "档案已成功恢复。"
                            showImportSheet = false
                        } else {
                            backupMessage = "JSON 格式无效，恢复失败。"
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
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
