import SwiftUI

struct ProtocolManagerView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State private var selectedTemplateID: UUID?
    @State private var isCreatingNew: Bool = false
    @State private var showTemplateLibrary: Bool = false
    @State private var isSavingDraft = false

    @State private var draftTitle: String = ""
    @State private var draftShortCode: String = ""
    @State private var draftDetail: String = ""
    @State private var draftAttribute: AttributeType = .knowledge
    @State private var draftDifficulty: MissionDifficulty = .standard
    @State private var draftDurationMinutes: Int = 20
    @State private var draftHealthMetric: HealthMetricType = .none
    @State private var draftHealthTarget: Double = 8000
    @State private var draftReminderEnabled: Bool = false
    @State private var draftReminderHour: Int = 9
    @State private var draftReminderMinute: Int = 0
    @State private var showReminderPicker: Bool = false
    @State private var draftWeekdays: Set<Int> = [1, 2, 3, 4, 5, 6, 7]
    @State private var showProLimitAlert: Bool = false

    private let durationPresets: [Int] = [0, 5, 10, 15, 20, 25, 30, 45, 60]

    private var palette: CyberPalette { store.palette }

    private let weekdayLabels: [(Int, String)] = [
        (2, "一"), (3, "二"), (4, "三"), (5, "四"), (6, "五"), (7, "六"), (1, "日")
    ]

    var body: some View {
        ZStack {
            palette.void.opacity(0.96).ignoresSafeArea()

            VStack(spacing: 10) {
                // Header
                HStack {
                    HStack(spacing: 8) {
                        Text("每日协议管理")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(3)
                            .foregroundColor(palette.text)
                        Text("PROTOCOL MANAGER")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        Button(showTemplateLibrary ? "返回编辑" : "内置模板库 (18)") {
                            showTemplateLibrary.toggle()
                        }
                        .buttonStyle(CyberGhostButtonStyle(border: palette.pulse, text: palette.text))

                        Button("+ 新建协议") {
                            if store.canAddMoreProtocols(isPro: purchaseManager.hasPremium) {
                                showTemplateLibrary = false
                                startNewDraft()
                            } else {
                                showProLimitAlert = true
                            }
                        }
                        .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.aura))

                        Button("返回终端") {
                            store.activeOverlay = .none
                        }
                        .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                    }
                }
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.aura.opacity(0.3)).frame(height: 1)
                }

                if showTemplateLibrary {
                    templateLibraryView
                } else {
                    editorSplitView
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)

            if showReminderPicker {
                CyberTimePickerOverlay(
                    title: "设置协议提醒时间",
                    subtitle: "MISSION REMINDER TIME",
                    hourRange: 0...23,
                    showMinutes: true,
                    presets: [(8, 0), (12, 30), (18, 0), (21, 0)],
                    palette: palette,
                    hour: $draftReminderHour,
                    minute: $draftReminderMinute,
                    onConfirm: { showReminderPicker = false },
                    onCancel: { showReminderPicker = false }
                )
            }

            if showProLimitAlert {
                CyberAlertOverlay(
                    badge: "PROTOCOL LIMIT // 权限限制",
                    title: "免费版最多同时启用 2 条每日协议",
                    message: "升级高阶觉醒（PRO）可解除每日协议数量上限，或先暂停 / 删除一条旧协议。",
                    primaryTitle: "解锁 AWAKENING PRO ↗",
                    cancelTitle: "取消",
                    palette: palette,
                    accent: palette.pulse,
                    onPrimary: {
                        showProLimitAlert = false
                        store.openPaywall(from: .protocols)
                    },
                    onCancel: {
                        showProLimitAlert = false
                    }
                )
            }
        }
        .onAppear {
            if let first = store.templates.first {
                loadDraft(from: first)
            } else {
                startNewDraft()
            }
        }
    }

    // MARK: - Split Editor

    private var editorSplitView: some View {
        HStack(spacing: 16) {
            // Left list
            ScrollView {
                VStack(spacing: 7) {
                    ForEach(store.templates) { tpl in
                        let active = !isCreatingNew && selectedTemplateID == tpl.id
                        Button {
                            loadDraft(from: tpl)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(tpl.title)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(palette.text)
                                        .lineLimit(1)
                                    Text("\(tpl.shortCode) · \(tpl.attribute.rawValue) · \(tpl.difficulty.displayName)\(tpl.reminderEnabled ? String(format: " · %02d:%02d", tpl.reminderHour, tpl.reminderMinute) : "")")
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundColor(palette.quiet)
                                }
                                Spacer()
                                Text(tpl.isActive ? "启用" : "暂停")
                                    .font(.system(size: 10))
                                    .foregroundColor(tpl.isActive ? palette.aura : palette.quiet)
                            }
                            .padding(10)
                            .background(active ? palette.panelHigh : palette.panel)
                            .overlay(Rectangle().stroke(active ? palette.aura : palette.aura.opacity(0.2), lineWidth: 1))
                            .opacity(tpl.isActive ? 1.0 : 0.55)
                        }
                        .buttonStyle(CyberSoundButtonStyle())
                    }
                }
            }
            .frame(width: 248)

            // Right Form
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        fieldBox("任务名称（定量门槛）") {
                            TextField("如：背诵 30 个单词", text: $draftTitle)
                                .font(.system(size: 12))
                                .foregroundColor(palette.text)
                        }
                        fieldBox("左侧代号（限 4 字）") {
                            TextField("如：词汇积累", text: $draftShortCode)
                                .font(.system(size: 12))
                                .foregroundColor(palette.text)
                        }
                        .frame(width: 150)
                    }

                    fieldBox("执行描述 / 引导文案") {
                        TextField("描述执行方式或激励提示", text: $draftDetail)
                            .font(.system(size: 12))
                            .foregroundColor(palette.text)
                    }

                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("归属属性")
                                .font(.system(size: 10))
                                .foregroundColor(palette.quiet)
                            HStack(spacing: 5) {
                                ForEach(AttributeType.allCases) { attr in
                                    Button(attr.rawValue) {
                                        draftAttribute = attr
                                    }
                                    .font(.system(size: 10, weight: draftAttribute == attr ? .bold : .regular))
                                    .foregroundColor(draftAttribute == attr ? palette.buttonInk : palette.text)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(draftAttribute == attr ? palette.aura : palette.void)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            Text("难度档位（系统裁定）")
                                .font(.system(size: 10))
                                .foregroundColor(palette.quiet)
                            HStack(spacing: 5) {
                                ForEach(MissionDifficulty.allCases) { diff in
                                    Button(diff.displayName) {
                                        draftDifficulty = diff
                                    }
                                    .font(.system(size: 10, weight: draftDifficulty == diff ? .bold : .regular))
                                    .foregroundColor(draftDifficulty == diff ? palette.buttonInk : palette.text)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(draftDifficulty == diff ? palette.aura : palette.void)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                                }
                            }
                        }
                    }

                    // Duration Selector (Optional Countdown)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("执行时长（选择后可在主面板启动倒计时）")
                            .font(.system(size: 10))
                            .foregroundColor(palette.quiet)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 5) {
                                ForEach(durationPresets, id: \.self) { mins in
                                    let on = draftDurationMinutes == mins
                                    Button(mins == 0 ? "不限时" : "\(mins)m") {
                                        draftDurationMinutes = mins
                                    }
                                    .font(.system(size: 10, weight: on ? .bold : .regular, design: .monospaced))
                                    .foregroundColor(on ? palette.buttonInk : palette.text)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(on ? palette.aura : palette.void)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                                }
                            }
                        }
                    }

                    // Apple Health Auto-Verify Binding
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text("Apple 健康自动核验（可选）")
                                .font(.system(size: 10))
                                .foregroundColor(palette.quiet)
                            Spacer()
                            if draftHealthMetric != .none {
                                HStack(spacing: 6) {
                                    Button("-") {
                                        let step: Double = draftHealthMetric == .steps ? 1000 : (draftHealthMetric == .sleepHours ? 0.5 : (draftHealthMetric == .activeEnergy ? 50 : 10))
                                        draftHealthTarget = max(step, draftHealthTarget - step)
                                    }
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(palette.aura)
                                    .frame(width: 22, height: 20)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.4), lineWidth: 1))

                                    Text("目标 \(draftHealthMetric.formattedValue(draftHealthTarget))")
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundColor(palette.aura)

                                    Button("+") {
                                        let step: Double = draftHealthMetric == .steps ? 1000 : (draftHealthMetric == .sleepHours ? 0.5 : (draftHealthMetric == .activeEnergy ? 50 : 10))
                                        draftHealthTarget += step
                                    }
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(palette.aura)
                                    .frame(width: 22, height: 20)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.4), lineWidth: 1))
                                }
                            }
                        }
                        HStack(spacing: 5) {
                            ForEach(HealthMetricType.allCases) { metric in
                                let on = draftHealthMetric == metric
                                let locked = metric.isProOnly && !purchaseManager.hasPremium
                                Button(locked ? "\(metric.displayName) 🔒" : metric.displayName) {
                                    if locked {
                                        store.openPaywall(from: .protocols)
                                        return
                                    }
                                    draftHealthMetric = metric
                                    if metric != .none {
                                        draftHealthTarget = metric.defaultTarget
                                    }
                                }
                                .font(.system(size: 10, weight: on ? .bold : .regular))
                                .foregroundColor(on ? palette.buttonInk : palette.text)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(on ? palette.aura : palette.void)
                                .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                            }
                        }
                    }

                    // Repeat Weekdays + Per-Mission Reminder Time
                    HStack(alignment: .center, spacing: 14) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("执行周期")
                                .font(.system(size: 10))
                                .foregroundColor(palette.quiet)
                            HStack(spacing: 5) {
                                ForEach(weekdayLabels, id: \.0) { day, label in
                                    let on = draftWeekdays.contains(day)
                                    Button(label) {
                                        if on && draftWeekdays.count > 1 {
                                            draftWeekdays.remove(day)
                                        } else {
                                            draftWeekdays.insert(day)
                                        }
                                    }
                                    .font(.system(size: 10, weight: on ? .bold : .regular))
                                    .foregroundColor(on ? palette.buttonInk : palette.quiet)
                                    .frame(width: 24, height: 24)
                                    .background(on ? palette.aura : palette.void)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                                }
                            }
                        }

                        Spacer(minLength: 4)

                        VStack(alignment: .leading, spacing: 5) {
                            Text("单独提醒时间")
                                .font(.system(size: 10))
                                .foregroundColor(palette.quiet)
                            HStack(spacing: 8) {
                                Button {
                                    draftReminderEnabled.toggle()
                                    SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                                } label: {
                                    Text(draftReminderEnabled ? "开启" : "关闭")
                                        .font(.system(size: 10, weight: draftReminderEnabled ? .bold : .regular))
                                        .foregroundColor(draftReminderEnabled ? palette.buttonInk : palette.quiet)
                                        .padding(.horizontal, 8)
                                        .frame(height: 24)
                                        .background(draftReminderEnabled ? palette.aura : palette.void)
                                        .overlay(Rectangle().stroke(palette.aura.opacity(0.38), lineWidth: 1))
                                }
                                .buttonStyle(CyberSoundButtonStyle())

                                if draftReminderEnabled {
                                    Button {
                                        SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                                        showReminderPicker = true
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: "clock")
                                                .font(.system(size: 9))
                                                .foregroundColor(palette.aura)
                                            Text(String(format: "%02d:%02d", draftReminderHour, draftReminderMinute))
                                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                                .foregroundColor(palette.text)
                                                .lineLimit(1)
                                                .fixedSize()
                                            Image(systemName: "chevron.up.chevron.down")
                                                .font(.system(size: 8))
                                                .foregroundColor(palette.quiet)
                                        }
                                        .padding(.horizontal, 8)
                                        .frame(height: 24)
                                        .background(palette.void)
                                        .overlay(Rectangle().stroke(palette.aura.opacity(0.42), lineWidth: 1))
                                    }
                                    .buttonStyle(CyberSoundButtonStyle())
                                }
                            }
                        }
                    }

                    // System Reward Preview
                    HStack {
                        Text("系统自动裁定奖励")
                            .font(.system(size: 10))
                            .foregroundColor(palette.quiet)
                        Spacer()
                        Text("+\(draftDifficulty.expReward) EXP · +\(draftDifficulty.coinReward) 积分 · \(draftAttribute.rawValue) +\(draftDifficulty.attrReward)")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(palette.aura)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(palette.aura.opacity(0.08))
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))

                    // Form Actions
                    HStack {
                        if !isCreatingNew, let current = store.templates.first(where: { $0.id == selectedTemplateID }) {
                            Button(current.isActive ? "暂停协议" : "恢复启用") {
                                if !store.toggleTemplateActive(current, isPro: purchaseManager.hasPremium) { showProLimitAlert = true }
                            }
                            .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))

                            if store.templates.count > 1 {
                                Button("删除") {
                                    store.confirmDeletion(title: "删除协议「\(current.title)」？", message: "此协议将从列表移除；已有完成记录和成长奖励会保留。") {
                                        store.deleteTemplate(current)
                                        if let next = store.templates.first { loadDraft(from: next) }
                                        store.saveWithFeedback("协议已删除，历史完成记录已保留。", title: "删除成功")
                                    }
                                }
                                .buttonStyle(CyberGhostButtonStyle(border: .red.opacity(0.7), text: .red.opacity(0.9)))
                            }
                        }

                        Spacer()

                        Button(isSavingDraft ? "正在保存…" : (isCreatingNew ? "录入新协议" : "保存修改")) {
                            saveDraft()
                        }
                        .disabled(isSavingDraft)
                        .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                    }
                }
                .padding(14)
                .background(palette.panel)
                .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))
            }
        }
    }

    // MARK: - Built-in 18-Template Library

    private var templateLibraryView: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(BuiltInCatalog.extraDailyTemplates) { tpl in
                    let alreadyAdded = store.templates.contains(where: { $0.title == tpl.title })
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(tpl.shortCode)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(palette.pulse)
                            Spacer()
                            Text("\(tpl.attribute.rawValue) +\(tpl.difficulty.attrReward)")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(palette.aura)
                        }
                        Text(tpl.title)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.text)
                            .lineLimit(1)
                        Text(tpl.detail)
                            .font(.system(size: 10))
                            .foregroundColor(palette.quiet)
                            .lineLimit(2)
                        Spacer(minLength: 2)
                        Button(alreadyAdded ? "已在序列中" : "+ 加入今日协议") {
                            if store.canAddMoreProtocols(isPro: purchaseManager.hasPremium) {
                                var copy = tpl
                                copy.id = UUID()
                                if store.saveTemplate(copy, isNew: true, isPro: purchaseManager.hasPremium) {
                                    store.showSuccess("协议「\(copy.title)」已加入。")
                                } else { showProLimitAlert = true }
                            } else {
                                showProLimitAlert = true
                            }
                        }
                        .disabled(alreadyAdded)
                        .buttonStyle(CyberGhostButtonStyle(border: alreadyAdded ? palette.wire : palette.aura, text: alreadyAdded ? palette.quiet : palette.aura))
                    }
                    .padding(10)
                    .background(palette.panel)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))
                }
            }
        }
    }

    private func fieldBox<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(palette.quiet)
            content()
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(palette.void)
                .overlay(Rectangle().stroke(palette.aura.opacity(0.32), lineWidth: 1))
        }
    }

    private func loadDraft(from tpl: MissionTemplate) {
        isCreatingNew = false
        selectedTemplateID = tpl.id
        draftTitle = tpl.title
        draftShortCode = tpl.shortCode
        draftDetail = tpl.detail
        draftAttribute = tpl.attribute
        draftDifficulty = tpl.difficulty
        draftDurationMinutes = tpl.durationMinutes
        draftHealthMetric = tpl.healthMetric
        draftHealthTarget = tpl.healthTarget > 0 ? tpl.healthTarget : tpl.healthMetric.defaultTarget
        draftReminderEnabled = tpl.reminderEnabled
        draftReminderHour = tpl.reminderHour
        draftReminderMinute = tpl.reminderMinute
        draftWeekdays = Set(tpl.repeatWeekdays.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : tpl.repeatWeekdays)
    }

    private func startNewDraft() {
        isCreatingNew = true
        selectedTemplateID = nil
        draftTitle = ""
        draftShortCode = ""
        draftDetail = ""
        draftAttribute = .knowledge
        draftDifficulty = .standard
        draftDurationMinutes = 20
        draftHealthMetric = .none
        draftHealthTarget = 8000
        draftReminderEnabled = false
        draftReminderHour = 9
        draftReminderMinute = 0
        draftWeekdays = [1, 2, 3, 4, 5, 6, 7]
    }

    private func stepDraftReminder(byMinutes delta: Int) {
        let total = (draftReminderHour * 60 + draftReminderMinute + delta + 1440) % 1440
        draftReminderHour = total / 60
        draftReminderMinute = total % 60
        SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
    }

    private func saveDraft() {
        guard !isSavingDraft else { return }
        store.finishEditing()
        let title = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            store.showInformation("请填写协议名称", message: "输入协议名称后再保存。")
            return
        }
        let short = draftShortCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = draftDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        let wasNew = isCreatingNew
        var value: MissionTemplate
        if wasNew {
            value = MissionTemplate(title: title, shortCode: short.isEmpty ? String(title.prefix(4)) : String(short.prefix(4)), detail: detail, objectiveHint: "完成「\(title)」后，返回系统提交核验。", attribute: draftAttribute, difficulty: draftDifficulty)
        } else if let existing = store.templates.first(where: { $0.id == selectedTemplateID }) {
            value = existing
        } else {
            store.showInformation("协议不存在", message: "此协议可能已被删除，请重新选择。")
            return
        }
        value.title = title
        value.shortCode = short.isEmpty ? String(title.prefix(4)) : String(short.prefix(4))
        value.detail = detail.isEmpty ? "完成现实目标后，返回觉醒终端提交自主核验。" : detail
        value.attribute = draftAttribute
        value.difficulty = draftDifficulty
        value.durationMinutes = draftDurationMinutes
        value.healthMetric = draftHealthMetric
        value.healthTarget = draftHealthMetric == .none ? 0 : draftHealthTarget
        value.reminderEnabled = draftReminderEnabled
        value.reminderHour = draftReminderHour
        value.reminderMinute = draftReminderMinute
        value.repeatWeekdays = Array(draftWeekdays).sorted()
        guard store.saveTemplate(value, isNew: wasNew, isPro: purchaseManager.hasPremium, requestReminderPermission: false) else {
            store.showInformation("未能保存协议", message: "请检查协议名称、免费版启用额度后重试。")
            return
        }
        loadDraft(from: value)
        if value.healthMetric != .none || value.reminderEnabled {
            isSavingDraft = true
            Task {
                var note = "协议「\(title)」已保存。"
                var permissionWarning = false
                // Serialize system sheets rather than presenting two authorization flows together.
                if value.reminderEnabled {
                    let allowed = await NotificationManager.shared.requestPermission()
                    store.syncNotifications()
                    if !allowed {
                        permissionWarning = true
                        note += "\n通知权限未允许，可在系统设置中开启。"
                    }
                }
                if value.healthMetric != .none {
                    await HealthKitManager.shared.requestAuthorizationAndRefresh()
                    note += "\n" + HealthKitManager.shared.authorizationMessage
                    permissionWarning = permissionWarning || HealthKitManager.shared.authorizationError != nil
                }
                isSavingDraft = false
                if permissionWarning { store.showInformation("协议已保存，请检查权限", message: note) }
                else { store.showSuccess(note) }
            }
        } else { store.showSuccess("协议「\(title)」已保存。") }
    }
}
