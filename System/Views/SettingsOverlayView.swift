import SwiftUI

struct SettingsOverlayView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State private var iconMessage: String?
    @State private var currentAlternateIconName: String? = UIApplication.shared.alternateIconName

    private var palette: CyberPalette { store.palette }

    var body: some View {
        ZStack {
            CyberBackdrop(palette: palette)
            palette.void.opacity(0.62).ignoresSafeArea()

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
                                    cyberHourStepper(
                                        hour: store.profile.dayResetHour,
                                        range: 0...6
                                    ) { newHour in
                                        store.profile.dayResetHour = newHour
                                        store.save()
                                    }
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

                            sectionCard("HOLOGRAM THEME // 世界观皮肤（点 PRO 可 5 秒预览）") {
                                HStack(spacing: 6) {
                                    ForEach(CyberThemeID.allCases) { theme in
                                        let locked = theme.isProOnly && !purchaseManager.hasPremium
                                        let isPreviewing = store.previewThemeID == theme
                                        let active = isPreviewing || (store.previewThemeID == nil && store.palette.id == theme)
                                        Button {
                                            if locked {
                                                store.startThemePreview(theme)
                                            } else {
                                                store.cancelThemePreview()
                                                store.profile.themeID = theme
                                                store.save()
                                            }
                                        } label: {
                                            VStack(spacing: 3) {
                                                Circle()
                                                    .fill(theme.palette.aura)
                                                    .frame(width: 14, height: 14)
                                                    .shadow(color: theme.palette.aura.opacity(0.75), radius: 4)
                                                Text(locked ? "\(theme.displayName) 🔒" : theme.displayName)
                                                    .font(.system(size: 9, weight: active ? .bold : .regular))
                                                    .foregroundColor(active ? palette.aura : palette.text)
                                                Text(theme.shortTag)
                                                    .font(.system(size: 8, design: .monospaced))
                                                    .foregroundColor(palette.quiet)
                                            }
                                            .padding(.vertical, 6)
                                            .frame(maxWidth: .infinity)
                                            .background(active ? palette.panelHigh : palette.void)
                                            .overlay(Rectangle().stroke(isPreviewing ? palette.pulse : (active ? palette.aura : palette.aura.opacity(0.25)), lineWidth: active ? 1.4 : 1))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }

                                if let preview = store.previewThemeID, !purchaseManager.hasPremium {
                                    HStack(spacing: 8) {
                                        Text("预览「\(preview.displayName) · \(preview.shortTag)」剩余 \(store.previewThemeSecondsLeft)s")
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundColor(palette.aura)
                                        Spacer()
                                        Button("立即解锁 PRO ↗") {
                                            store.openPaywall()
                                        }
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(palette.buttonInk)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(palette.aura)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(palette.aura.opacity(0.1))
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.45), lineWidth: 1))
                                }
                            }
                            sectionCard("TERMINAL ICON // 桌面图标") {
                                HStack(spacing: 6) {
                                    ForEach(CyberThemeID.allCases) { theme in
                                        let icons: [CyberThemeID: String] = [.violet: "IconViolet", .amber: "IconAmber", .emerald: "IconEmerald"]
                                        let previewAssets: [CyberThemeID: String] = [
                                            .cyan: "IconPreviewCyan",
                                            .violet: "IconPreviewViolet",
                                            .amber: "IconPreviewAmber",
                                            .emerald: "IconPreviewEmerald"
                                        ]
                                        let targetIcon = icons[theme]
                                        let locked = theme.isProOnly && !purchaseManager.hasPremium
                                        let active = currentAlternateIconName == targetIcon
                                        Button {
                                            guard !locked else { store.openPaywall(); return }
                                            SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                                            UIApplication.shared.setAlternateIconName(targetIcon) { error in
                                                DispatchQueue.main.async {
                                                    if error == nil {
                                                        currentAlternateIconName = targetIcon
                                                        iconMessage = "桌面图标已切换为「\(theme.displayName)」。"
                                                    } else {
                                                        iconMessage = "图标切换失败，请稍后重试。"
                                                    }
                                                }
                                            }
                                        } label: {
                                            VStack(spacing: 5) {
                                                Image(previewAssets[theme] ?? "IconPreviewCyan")
                                                    .resizable()
                                                    .scaledToFit()
                                                    .frame(width: 30, height: 30)
                                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                            .stroke(active ? palette.aura : palette.aura.opacity(0.3), lineWidth: active ? 1.5 : 0.8)
                                                    )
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
                            }

                            sectionCard("REMINDERS // 每日定时打卡提醒") {
                                Toggle(isOn: Binding(
                                    get: { store.profile.reminderEnabled },
                                    set: { newVal in
                                        store.profile.reminderEnabled = newVal
                                        Task {
                                            if newVal { _ = await NotificationManager.shared.requestPermission() }
                                            store.syncNotifications()
                                            store.save()
                                        }
                                    }
                                )) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("开启每日推送通知")
                                            .font(.system(size: 12))
                                            .foregroundColor(palette.text)
                                        Text("开启后可自选早间下达与晚间防断连提醒时间")
                                            .font(.system(size: 9))
                                            .foregroundColor(palette.quiet)
                                    }
                                }
                                .tint(palette.aura)

                                if store.profile.reminderEnabled {
                                    VStack(spacing: 7) {
                                        HStack {
                                            Text("早间下达提醒")
                                                .font(.system(size: 11))
                                                .foregroundColor(palette.quiet)
                                            Spacer()
                                            cyberHourStepper(
                                                hour: store.profile.morningReminderHour,
                                                range: 6...12
                                            ) { h in
                                                store.profile.morningReminderHour = h
                                                store.syncNotifications()
                                                store.save()
                                            }
                                        }

                                        HStack {
                                            Text("晚间断连预警")
                                                .font(.system(size: 11))
                                                .foregroundColor(palette.quiet)
                                            Spacer()
                                            cyberHourStepper(
                                                hour: store.profile.eveningReminderHour,
                                                range: 17...23
                                            ) { h in
                                                store.profile.eveningReminderHour = h
                                                store.syncNotifications()
                                                store.save()
                                            }
                                        }
                                    }
                                    .padding(.top, 2)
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

    private func cyberHourStepper(hour: Int, range: ClosedRange<Int>, onChange: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 0) {
            Button {
                let next = max(range.lowerBound, hour - 1)
                if next != hour {
                    SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                    onChange(next)
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(hour > range.lowerBound ? palette.aura : palette.quiet.opacity(0.35))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)

            Text(String(format: "%02d:00", hour))
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(palette.text)
                .lineLimit(1)
                .fixedSize()
                .frame(width: 48)

            Button {
                let next = min(range.upperBound, hour + 1)
                if next != hour {
                    SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                    onChange(next)
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(hour < range.upperBound ? palette.aura : palette.quiet.opacity(0.35))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
        }
        .background(palette.void)
        .overlay(Rectangle().stroke(palette.aura.opacity(0.38), lineWidth: 1))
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
