import SwiftUI

struct SettingsOverlayView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager
    @ObservedObject private var healthKit = HealthKitManager.shared

    @State private var iconMessage: String?
    @State private var currentAlternateIconName: String? = UIApplication.shared.alternateIconName
    @State private var activeTimePicker: SettingsTimePickerTarget?
    @State private var pickerHour: Int = 4
    @State private var pickerMinute: Int = 0

    private enum SettingsTimePickerTarget {
        case dayReset
        case eveningGuard
    }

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
                    Label(store.isCloudSyncActive ? "iCloud 连接已开启" : "本地存储", systemImage: store.isCloudSyncActive ? "icloud" : "internaldrive")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(palette.aura)
                        .padding(.trailing, 8)

                    Button {
                        if store.saveWithFeedback("设置已保存到本机。") { store.activeOverlay = .none }
                    } label: { Label("保存并返回", systemImage: "checkmark") }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.aura.opacity(0.3)).frame(height: 1)
                }

                ScrollView {
                    VStack(spacing: 10) {
                        vipStatusCard
                        HStack(alignment: .top, spacing: 14) {
                            cloudSyncCard
                            healthAccessCard
                        }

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
                                    timeSelectChip(hour: store.profile.dayResetHour, minute: 0) {
                                        pickerHour = store.profile.dayResetHour
                                        pickerMinute = 0
                                        activeTimePicker = .dayReset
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
                                                store.saveWithFeedback("世界观皮肤已保存。")
                                            }
                                        } label: {
                                            VStack(spacing: 3) {
                                                Circle()
                                                    .fill(theme.palette.aura)
                                                    .frame(width: 14, height: 14)
                                                    .shadow(color: theme.palette.aura.opacity(0.75), radius: 4)
                                                HStack(spacing: 3) { Text(theme.displayName); if locked { Image(systemName: "lock.fill") } }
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
                                        .buttonStyle(CyberSoundButtonStyle())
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
                                                        store.showSuccess(iconMessage!, title: "图标已更新")
                                                    } else {
                                                        iconMessage = "图标切换失败，请稍后重试。"
                                                        store.showInformation("切换失败", message: iconMessage!)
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
                                                HStack(spacing: 3) { Text(theme.displayName); if locked { Image(systemName: "lock.fill") } }
                                                    .font(.system(size: 9))
                                                    .foregroundColor(active ? palette.aura : palette.quiet)
                                            }
                                            .padding(.vertical, 6)
                                            .frame(maxWidth: .infinity)
                                            .background(active ? palette.panelHigh : palette.void)
                                            .overlay(Rectangle().stroke(active ? palette.aura : palette.aura.opacity(0.25), lineWidth: 1))
                                        }
                                        .buttonStyle(CyberSoundButtonStyle())
                                    }
                                }
                                if let iconMessage { Text(iconMessage).font(.system(size: 10)).foregroundColor(palette.quiet) }
                            }
                        }

                        // Right Column: Data access, sensory and reminders.
                        VStack(spacing: 10) {
                            sectionCard("SENSORY & VOICE // 感官与系统语音") {
                                Toggle("系统语音播报", isOn: $store.profile.enableVoice)
                                    .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)
                                Toggle("科幻提示音效", isOn: $store.profile.enableSFX)
                                    .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)
                                Toggle("按钮点击音效", isOn: Binding(
                                    get: { store.profile.enableButtonSound },
                                    set: { newVal in
                                        store.profile.enableButtonSound = newVal
                                        SensoryEngine.shared.isButtonSoundEnabled = newVal
                                        if newVal { SensoryEngine.shared.playButtonClick() }
                                        store.save()
                                    }
                                ))
                                .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)
                                Toggle("触感反馈 (CoreHaptics)", isOn: $store.profile.enableHaptics)
                                    .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)
                                Toggle("减少动态效果", isOn: $store.profile.reducedMotion)
                                    .font(.system(size: 12)).foregroundColor(palette.text).tint(palette.aura)
                            }

                            sectionCard("REMINDERS // 推送通知总控") {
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
                                        Text("允许任务推送通知")
                                            .font(.system(size: 12))
                                            .foregroundColor(palette.text)
                                        Text("每条协议可在「协议管理」单独设提醒时间")
                                            .font(.system(size: 9))
                                            .foregroundColor(palette.quiet)
                                    }
                                }
                                .tint(palette.aura)

                                if store.profile.reminderEnabled {
                                    HStack {
                                        Text("晚间防断连兜底预警")
                                            .font(.system(size: 11))
                                            .foregroundColor(palette.quiet)
                                        Spacer()
                                        timeSelectChip(hour: store.profile.eveningReminderHour, minute: 0) {
                                            pickerHour = store.profile.eveningReminderHour
                                            pickerMinute = 0
                                            activeTimePicker = .eveningGuard
                                        }
                                    }
                                    .padding(.top, 2)
                                }
                            }
                        }
                    }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)

            if let target = activeTimePicker {
                CyberTimePickerOverlay(
                    title: target == .dayReset ? "设置跨日刷新时间" : "设置晚间防断连预警",
                    subtitle: target == .dayReset ? "DAILY RESET HOUR" : "EVENING STREAK GUARD",
                    hourRange: target == .dayReset ? 0...6 : 17...23,
                    showMinutes: false,
                    presets: target == .dayReset ? [(0, 0), (2, 0), (4, 0), (6, 0)] : [(19, 0), (20, 0), (21, 0), (22, 0)],
                    palette: palette,
                    hour: $pickerHour,
                    minute: $pickerMinute,
                    onConfirm: {
                        if target == .dayReset {
                            store.profile.dayResetHour = pickerHour
                        } else {
                            store.profile.eveningReminderHour = pickerHour
                            store.syncNotifications()
                        }
                        activeTimePicker = nil
                        store.saveWithFeedback("时间设置已保存。")
                    },
                    onCancel: {
                        activeTimePicker = nil
                    }
                )
            }
        }
    }

    private var cloudSyncCard: some View {
        sectionCard("ICLOUD // 档案同步") {
            Toggle(isOn: Binding(get: { store.cloudSyncRequested }, set: { enabled in
                if store.setCloudSyncRequested(enabled) {
                    let message = !enabled
                        ? "已关闭此设备的 iCloud 同步。本地档案和已有云端副本均会保留。"
                        : (store.isCloudSyncActive
                            ? "同步选项已保存，iCloud 连接已开启。首次合并与上传可能需要时间。"
                            : "同步选项已保存，但当前尚未连通 iCloud。请检查 Apple 账号、网络及系统 iCloud 权限；档案继续保存在本机。")
                    store.showSuccess(message)
                } else if !enabled || store.hasProAccess {
                    store.showInformation("保存失败", message: "同步设置未能保存，请重试。")
                }
            })) {
                Label("iCloud 档案同步 · PRO", systemImage: "icloud")
                    .font(.system(size: 12)).foregroundColor(palette.text)
            }.tint(palette.aura).accessibilityIdentifier("settings.cloudSync")
            Text("默认关闭，仅在你主动开启且 Pro 有效时尝试同步。关闭不会删除本机档案或云端副本。此选项只作用于当前设备。")
                .font(.system(size: 10)).foregroundColor(palette.quiet)
            if store.cloudSyncRequested && !store.hasProAccess {
                Text("同步已暂停：需要有效 Pro 权益。").font(.system(size: 10)).foregroundColor(palette.pulse)
            }
        }
    }

    private var healthAccessCard: some View {
        sectionCard("APPLE HEALTH // 健康数据") {
            Text("读取步数、运动时长、活动能量与睡眠，以核验健康协议。不会写入健康数据。")
                .font(.system(size: 11)).foregroundColor(palette.text)
            Button(healthKit.isRequestingAuthorization ? "正在请求系统权限…" : "连接 / 检查健康权限") {
                Task {
                    await healthKit.requestAuthorizationAndRefresh()
                    store.showInformation("健康数据访问", message: healthKit.authorizationMessage + "\n" + healthKit.lastSyncText)
                }
            }
            .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.aura))
            .disabled(healthKit.isRequestingAuthorization || healthKit.isRefreshing)
            .accessibilityIdentifier("settings.healthAuthorization")
            Text(healthKit.authorizationMessage).font(.system(size: 10)).foregroundColor(palette.quiet)
            Text(healthKit.lastSyncText).font(.system(size: 10)).foregroundColor(palette.pulse)
        }
    }

    @ViewBuilder
    private var vipStatusCard: some View {
        if purchaseManager.hasPremium {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(palette.aura)
                    .frame(width: 32, height: 32)
                    .background(palette.aura.opacity(0.14))
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.5), lineWidth: 1))

                VStack(alignment: .leading, spacing: 2) {
                    Text("高阶觉醒 · AWAKENING PRO 已激活")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.text)
                    Text(purchaseManager.premiumExpiryText)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(palette.aura)
                }

                Spacer()

                Text("PRO ACTIVE")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.buttonInk)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(palette.aura)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(LinearGradient(colors: [palette.panelHigh.opacity(0.9), palette.panel], startPoint: .leading, endPoint: .trailing))
            .overlay(Rectangle().stroke(palette.aura.opacity(0.5), lineWidth: 1))
            .allowsHitTesting(false)
        } else {
            Button {
                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                store.openPaywall()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(palette.pulse)
                        .frame(width: 32, height: 32)
                        .background(palette.pulse.opacity(0.16))
                        .overlay(Rectangle().stroke(palette.pulse.opacity(0.55), lineWidth: 1))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("升级高阶觉醒 · AWAKENING PRO")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.text)
                        Text("解锁 20 项高阶天赋、Apple 健康自动核验、场景模式、4 大皮肤与 11 首专注音乐")
                            .font(.system(size: 10))
                            .foregroundColor(palette.quiet)
                    }

                    Spacer()

                    Text("立即升级 ↗")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(hex: 0x14031C))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(palette.pulse)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(LinearGradient(colors: [palette.pulse.opacity(0.16), palette.panel], startPoint: .leading, endPoint: .trailing))
                .overlay(Rectangle().stroke(palette.pulse.opacity(0.55), lineWidth: 1))
            }
            .buttonStyle(CyberSoundButtonStyle())
        }
    }

    private func timeSelectChip(hour: Int, minute: Int, action: @escaping () -> Void) -> some View {
        Button {
            SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .font(.system(size: 10))
                    .foregroundColor(palette.aura)
                Text(String(format: "%02d:%02d", hour, minute))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(palette.text)
                    .lineLimit(1)
                    .fixedSize()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8))
                    .foregroundColor(palette.quiet)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(palette.void)
            .overlay(Rectangle().stroke(palette.aura.opacity(0.42), lineWidth: 1))
        }
        .buttonStyle(CyberSoundButtonStyle())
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
