import SwiftUI

struct MainTerminalView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager
    @ObservedObject private var healthKit = HealthKitManager.shared
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    @State private var showEmergencyModal: Bool = false
    @State private var crateRewardBanner: String? = nil

    @State private var confirmNote: String = ""
    @State private var scanProgress: CGFloat = 0
    @State private var isScanning: Bool = false
    @State private var railOffset: CGFloat = 0.15
    @State private var outerSpin: Double = 0
    @State private var innerSpin: Double = 0
    @State private var hostPulse: Bool = false
    @State private var acceptGlow: Bool = false
    @State private var activeParticles: [ParticleDot] = []

    private var reduceMotion: Bool {
        systemReduceMotion || store.profile.reducedMotion
    }

    private var palette: CyberPalette { store.palette }

    var body: some View {
        ZStack {
            CyberBackdrop(palette: palette)

            VStack(spacing: 0) {
                headerBar
                workspaceGrid
                footerBar
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)
            .padding(.bottom, 10)

            // Right Signal Rail
            signalRail

            // Boot Scanline
            if isScanning && !reduceMotion {
                GeometryReader { geo in
                    Rectangle()
                        .fill(palette.aura)
                        .frame(height: 1.5)
                        .shadow(color: palette.aura.opacity(0.85), radius: 10)
                        .offset(y: geo.size.height * scanProgress)
                }
                .allowsHitTesting(false)
            }

            // Reward Particle Transfer Overlay
            if !activeParticles.isEmpty && !reduceMotion {
                GeometryReader { geo in
                    ZStack {
                        ForEach(activeParticles) { p in
                            if let label = p.tokenLabel {
                                Text(label)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(palette.text)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(palette.panelHigh.opacity(0.95))
                                    .overlay(Rectangle().stroke(palette.aura, lineWidth: 1))
                                    .position(x: geo.size.width * p.x, y: geo.size.height * p.y)
                                    .opacity(p.opacity)
                                    .scaleEffect(p.scale)
                            } else {
                                Rectangle()
                                    .fill(palette.aura)
                                    .frame(width: 5, height: 5)
                                    .shadow(color: palette.aura, radius: 5)
                                    .position(x: geo.size.width * p.x, y: geo.size.height * p.y)
                                    .opacity(p.opacity)
                                    .scaleEffect(p.scale)
                            }
                        }
                    }
                }
                .allowsHitTesting(false)
            }
            if showEmergencyModal, let dir = store.emergencyDirective {
                emergencyDirectiveModal(dir)
                    .zIndex(40)
            }
        }
        .onAppear {
            startAmbientAnimations()
            triggerBootScan()
        }
        .onChange(of: store.bootPulseID) { _ in
            triggerBootScan()
        }
        .onChange(of: store.acceptPulseID) { _ in
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.25)) { acceptGlow = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                withAnimation(.easeOut(duration: 0.45)) { acceptGlow = false }
            }
        }
        .onChange(of: store.particleBurst) { burst in
            guard let burst = burst, !reduceMotion else { return }
            fireRewardParticles(expGain: burst.expGain)
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                SigilMark(color: palette.aura)
                Text("觉 醒")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(4)
                    .foregroundColor(palette.text)
                Text("/ AWAKENING")
                    .font(.system(size: 10, design: .monospaced))
                    .tracking(2)
                    .foregroundColor(palette.quiet)
            }

            Spacer()

            // Scenario Mode Switcher (Normal / Sprint / Low Battery)
            Button {
                let all = ProtocolScenarioMode.allCases
                if let idx = all.firstIndex(of: store.profile.scenarioMode) {
                    store.setScenarioMode(all[(idx + 1) % all.count])
                }
            } label: {
                Label(store.profile.scenarioMode.shortBadge, systemImage: store.profile.scenarioMode.symbolName)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(store.profile.scenarioMode == .lowBattery ? palette.pulse : palette.aura)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(palette.aura.opacity(0.08))
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.32), lineWidth: 1))
            }

            // Standalone Free Focus Entry
            Button {
                store.openFreeFocus()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "timer")
                        .font(.system(size: 10))
                    Text("专注")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundColor(palette.text)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(palette.panel)
                .overlay(Rectangle().stroke(palette.aura.opacity(0.32), lineWidth: 1))
            }

            // Operations & Progression Center (Boss / Skills / Detox / Neural Log)
            Button {
                store.activeOverlay = .commandCenter
            } label: {
                let hasAlert = (store.weeklyBoss.isDefeated && !store.weeklyBoss.rewardClaimed) || store.profile.availableSkillPoints > 0
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 10))
                        .foregroundColor(hasAlert ? palette.pulse : palette.aura)
                    Text("作战")
                        .font(.system(size: 10, weight: .semibold))
                    if hasAlert {
                        Circle()
                            .fill(palette.pulse)
                            .frame(width: 5, height: 5)
                    }
                }
                .foregroundColor(palette.text)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(hasAlert ? palette.pulse.opacity(0.14) : palette.panel)
                .overlay(Rectangle().stroke((hasAlert ? palette.pulse : palette.aura).opacity(0.45), lineWidth: 1))
            }

            if let dir = store.emergencyDirective, !dir.crateOpened {
                Button {
                    crateRewardBanner = nil
                    showEmergencyModal = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: dir.isCompleted ? "shippingbox.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                        Text(dir.isCompleted ? "开补给箱" : "紧急指令")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(Color(hex: 0xFF4D6D))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(hex: 0xFF4D6D).opacity(0.16))
                    .overlay(Rectangle().stroke(Color(hex: 0xFF4D6D).opacity(0.75), lineWidth: 1))
                }
            }

            Button {
                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                store.openPaywall(from: .none)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: purchaseManager.hasPremium ? "sparkles" : "bolt.fill")
                        .font(.system(size: 10))
                    Text(purchaseManager.hasPremium ? "PRO 已觉醒" : "PRO")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                .foregroundColor(palette.pulse)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(palette.pulse.opacity(0.12))
                .overlay(Rectangle().stroke(palette.pulse.opacity(0.5), lineWidth: 1))
            }

            Button {
                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                store.activeOverlay = .settings
            } label: {
                HStack(spacing: 7) {
                    Rectangle()
                        .fill(palette.aura)
                        .frame(width: 5, height: 5)
                        .shadow(color: palette.aura, radius: 5)
                    Text("意识连接稳定 · \(store.profile.codename)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(palette.quiet)
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 10))
                        .foregroundColor(palette.aura.opacity(0.8))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(palette.aura.opacity(0.06))
                .overlay(Rectangle().stroke(palette.aura.opacity(0.22), lineWidth: 1))
            }
        }
        .padding(.bottom, 9)
        .overlay(alignment: .bottomLeading) {
            ZStack(alignment: .leading) {
                Rectangle().fill(palette.aura.opacity(0.24)).frame(height: 1)
                Rectangle().fill(palette.aura).frame(width: 96, height: 2).shadow(color: palette.aura, radius: 6)
            }
        }
    }

    // MARK: - Main Workspace (3 Columns)

    private var workspaceGrid: some View {
        HStack(alignment: .center, spacing: 20) {
            leftMissionSequence
                .frame(width: 162)

            centerMissionProjection
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            rightHostPanel
                .frame(width: 128)
        }
        .padding(.vertical, 10)
        .frame(maxHeight: .infinity)
    }

    // MARK: - Left Queue

    private var leftMissionSequence: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("今日任务序列")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(2.5)
                    .foregroundColor(palette.text.opacity(0.85))
                Text("MISSION SEQUENCE")
                    .font(.system(size: 8, design: .monospaced))
                    .tracking(1.8)
                    .foregroundColor(palette.quiet.opacity(0.7))
            }

            ScrollView(.vertical, showsIndicators: false) {
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(LinearGradient(colors: [palette.aura, palette.wire], startPoint: .top, endPoint: .bottom))
                        .frame(width: 1)
                        .padding(.leading, 6)
                        .padding(.vertical, 14)

                    VStack(spacing: 4) {
                        ForEach(Array(store.visibleMissions.enumerated()), id: \.element.id) { idx, mission in
                            let isSelected = idx == store.selectedIndex
                            let accent = mission.category == .random ? palette.pulse : palette.aura
                            Button {
                                confirmNote = ""
                                store.selectMission(at: idx)
                            } label: {
                                HStack(spacing: 10) {
                                    Rectangle()
                                        .fill(isSelected ? accent : (mission.status == .completed ? palette.wire : palette.void))
                                        .frame(width: 7, height: 7)
                                        .overlay(
                                            Rectangle().stroke(
                                                isSelected ? accent : (mission.category == .random ? palette.pulse : palette.quiet),
                                                lineWidth: 1
                                            )
                                        )
                                        .rotationEffect(.degrees(45))
                                        .padding(.leading, 3)
                                        .shadow(color: isSelected ? accent.opacity(0.8) : .clear, radius: 6)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(missionStatusLabel(mission)) / \(String(format: "%02d", idx + 1))")
                                            .font(.system(size: 9, design: .monospaced))
                                            .foregroundColor(mission.category == .random ? palette.pulse : palette.quiet)
                                        Text(mission.shortCode)
                                            .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                                            .tracking(1.2)
                                            .foregroundColor(mission.status == .completed ? palette.quiet.opacity(0.75) : (isSelected ? palette.text : palette.quiet))
                                            .lineLimit(1)
                                    }
                                    Spacer(minLength: 0)
                                    if isSelected {
                                        Rectangle()
                                            .fill(accent)
                                            .frame(width: 3, height: 20)
                                            .shadow(color: accent, radius: 5)
                                    }
                                }
                                .padding(.vertical, 6)
                                .padding(.trailing, 4)
                                .background(
                                    isSelected
                                        ? LinearGradient(colors: [accent.opacity(0.16), .clear], startPoint: .leading, endPoint: .trailing)
                                        : LinearGradient(colors: [.clear], startPoint: .leading, endPoint: .trailing)
                                )
                            }
                            .buttonStyle(CyberSoundButtonStyle())
                        }
                    }
                }
            }

            Button {
                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                store.activeOverlay = .protocols
            } label: {
                Text("+ 协议管理")
                    .font(.system(size: 10, weight: .medium))
                    .tracking(1.4)
                    .foregroundColor(palette.aura)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.aura.opacity(0.08))
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            }
            .buttonStyle(CyberSoundButtonStyle())
        }
    }

    private func missionStatusLabel(_ m: MissionInstance) -> String {
        if m.category == .random { return "突发支线" }
        switch m.status {
        case .pending: return "待接取"
        case .accepted: return "执行中"
        case .completed: return "已结算"
        }
    }

    // MARK: - Center Mission Projection

    private var centerMissionProjection: some View {
        ZStack {
            LinearGradient(
                colors: isSettlementPhase
                    ? [palette.panelHigh, palette.panel]
                    : [palette.panelHigh.opacity(0.88), palette.panel.opacity(0.82)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay(
                Rectangle().stroke(
                    acceptGlow ? palette.aura : palette.aura.opacity(0.28),
                    lineWidth: acceptGlow ? 1.8 : 1
                )
            )
            .shadow(color: acceptGlow ? palette.aura.opacity(0.35) : .clear, radius: 14)

            CornerBrackets(aura: palette.aura, pulse: palette.pulse)

            VStack(alignment: .leading, spacing: 10) {
                if let mission = store.currentMission {
                    missionBody(for: mission)
                        .id("\(mission.id)-\(store.phase)")
                        .transition(.opacity.combined(with: .offset(x: -6)))
                } else {
                    emptyMissionBody
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .animation(.easeOut(duration: 0.25), value: store.selectedIndex)
        .animation(.easeOut(duration: 0.25), value: store.phase)
    }

    private var isSettlementPhase: Bool {
        if case .reward = store.phase { return true }
        if case .allDone = store.phase { return true }
        return false
    }

    @ViewBuilder
    private func missionBody(for mission: MissionInstance) -> some View {
        let codeLabel: String = {
            switch store.phase {
            case .confirm: return "任务核验 / 宿主确认"
            case .reward(let leveledUp, _, _): return leveledUp ? "系统结算 / 等级突破" : "系统结算 / 奖励已到账"
            case .allDone: return "每日协议 / 全部达成"
            case .brief:
                if mission.status == .completed { return "任务档案 / 已结算" }
                return mission.category == .random ? "突发支线 / 随机指令" : "每日协议 / \(mission.difficulty.displayName)"
            }
        }()

        let titleText: String = {
            switch store.phase {
            case .confirm: return "确认目标已完成？"
            case .reward(let leveledUp, _, _):
                return leveledUp
                    ? "恭喜宿主，晋升 Lv.\(String(format: "%02d", store.profile.level))"
                    : "任务完成，奖励已到账"
            case .allDone: return "今日协议，全部达成。"
            case .brief: return mission.title
            }
        }()

        let descText: String = {
            switch store.phase {
            case .confirm: return "\(mission.title)。系统将记录你的自主确认，并即时结算本次奖励。"
            case .reward(let leveledUp, let allClear, _):
                if leveledUp { return "\(mission.title)已归档。身份更新：\(store.profile.rankTitle)。" }
                if allClear { return "\(mission.title)已归档。全勤额外加成（+20 EXP / +10 积分）已到账。" }
                return "\(mission.title)已归档。每一次现实行动，都在强化你的系统档案。"
            case .allDone:
                return "全部 \(store.dailyMissions.count) 项每日协议已归档，明日 0\(store.profile.dayResetHour):00 刷新。"
            case .brief:
                if mission.status == .completed { return "本次协议已完成，经验、积分与属性成长均已到账。" }
                return mission.status == .accepted ? mission.objectiveHint : mission.detail
            }
        }()

        HStack {
            HStack(spacing: 6) {
                Rectangle().fill(palette.pulse).frame(width: 4, height: 8)
                Text(codeLabel)
                    .font(.system(size: 10, design: .monospaced))
                    .tracking(1.6)
                    .foregroundColor(palette.aura)
            }
            Spacer()
            Text(store.phase == .allDone ? "\(store.dailyMissions.count) / \(store.dailyMissions.count)" : "NO.\(String(format: "%02d", store.selectedIndex + 1))")
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(palette.quiet)
        }

        Text(titleText)
            .font(.system(size: 25, weight: .semibold, design: palette.id.titleFontDesign))
            .tracking(2)
            .foregroundColor(isSettlementPhase ? palette.aura : palette.text)
            .lineLimit(2)
            .minimumScaleFactor(0.8)

        Text(descText)
            .font(.system(size: 12))
            .foregroundColor(palette.quiet)
            .lineSpacing(3)
            .lineLimit(2)

        if case .confirm = store.phase {
            TextField("留下一句完成记录（选填）", text: $confirmNote)
                .onChange(of: confirmNote) { value in confirmNote = String(value.prefix(60)) }
                .font(.system(size: 12))
                .foregroundColor(palette.text)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(palette.void.opacity(0.9))
                .overlay(Rectangle().stroke(palette.aura.opacity(0.45), lineWidth: 1))
        } else if mission.status == .completed && !mission.note.isEmpty && store.phase == .brief {
            Text("宿主记录：\(mission.note)")
                .font(.system(size: 11))
                .foregroundColor(palette.text.opacity(0.85))
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(palette.aura.opacity(0.08))
                .overlay(alignment: .leading) {
                    Rectangle().fill(palette.aura).frame(width: 2)
                }
        } else if store.phase == .brief && mission.status == .accepted {
            if mission.healthMetric != .none && mission.healthTarget > 0 {
                healthVerificationStrip(for: mission)
            }
            countdownHUD(for: mission)
        } else if store.phase == .brief && mission.status == .pending {
            if mission.healthMetric != .none && mission.healthTarget > 0 {
                healthVerificationStrip(for: mission)
            }
            if mission.durationMinutes > 0 {
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                        .font(.system(size: 10))
                        .foregroundColor(palette.aura)
                    Text("支持面板倒计时 · 默认 \(mission.durationMinutes) 分钟（接取后可自调时长）")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(palette.quiet)
                }
            }
        }

        // Rewards strip
        HStack(spacing: 14) {
            if case .allDone = store.phase {
                rewardTag("全勤加成", "+20 EXP")
                rewardTag("额外积分", "+10")
                Text("连续连接 \(store.profile.streakDays) 天")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(palette.aura)
            } else {
                rewardTag("经验", "+\(mission.expReward) EXP")
                rewardTag("积分", "+\(mission.coinReward)")
                Text("\(mission.attribute.rawValue) +\(mission.attrReward)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(mission.category == .random ? palette.pulse : palette.aura)
            }
        }
        .padding(.top, 6)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.aura.opacity(0.16)).frame(height: 1)
        }

        // Action Buttons
        HStack(spacing: 12) {
            switch store.phase {
            case .brief:
                if mission.status == .completed {
                    Button("查看下一项任务 ↗") {
                        store.advanceToNextMission()
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                } else if mission.status == .accepted {
                    Button("目标已完成，提交 ↗") {
                        confirmNote = mission.note
                        store.openConfirmPhase()
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(fill: mission.category == .random ? palette.pulse : palette.aura, ink: palette.buttonInk))
                } else {
                    Button("接取任务 ↗") {
                        store.acceptCurrentMission()
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(fill: mission.category == .random ? palette.pulse : palette.aura, ink: palette.buttonInk))
                }

            case .confirm:
                Button("确认完成，领取奖励 ↗") {
                    store.completeCurrentMission(note: confirmNote)
                    confirmNote = ""
                }
                .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))

                Button("继续执行") {
                    store.cancelConfirmPhase()
                }
                .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))

            case .reward:
                Button(store.visibleMissions.allSatisfy { $0.status == .completed } ? "查看今日结算 ↗" : "展开下一项任务 ↗") {
                    store.advanceToNextMission()
                }
                .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))

            case .allDone:
                Button("回看任务档案 ↗") {
                    store.returnToArchiveView()
                }
                .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
            }
        }
        .padding(.top, 2)
    }

    private func rewardTag(_ label: String, _ value: String) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(palette.quiet)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(palette.text)
        }
    }

    @ViewBuilder
    private func countdownHUD(for mission: MissionInstance) -> some View {
        let isThisRunning = store.activeTimerMissionID == mission.id && store.timerIsRunning
        let isThisFinished = store.timerFinishedMissionID == mission.id

        if mission.durationMinutes > 0 {
            VStack(spacing: 6) {
                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: isThisFinished ? "checkmark.circle.fill" : (isThisRunning ? "timer" : "clock"))
                            .font(.system(size: 12))
                            .foregroundColor(isThisFinished ? palette.pulse : palette.aura)
                        Text(store.formattedTimer(for: mission))
                            .font(.system(size: 18, weight: .semibold, design: .monospaced))
                            .foregroundColor(isThisFinished ? palette.pulse : palette.text)
                        if isThisFinished {
                            Text("计时达成")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(palette.buttonInk)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(palette.pulse)
                        }
                    }

                    Spacer()

                    if !isThisRunning {
                        HStack(spacing: 4) {
                            Button("-5m") {
                                store.adjustMissionDuration(missionID: mission.id, deltaMinutes: -5)
                            }
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(palette.void)
                            .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))

                            Button("+5m") {
                                store.adjustMissionDuration(missionID: mission.id, deltaMinutes: 5)
                            }
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(palette.void)
                            .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))
                        }
                    }

                    Button(isThisRunning ? "暂停" : (store.activeTimerMissionID == mission.id && store.timerRemainingSeconds < store.timerTotalSeconds && store.timerRemainingSeconds > 0 ? "继续" : "开始倒计时")) {
                        if isThisRunning {
                            store.pauseTimer()
                        } else {
                            store.startOrResumeTimer(for: mission)
                        }
                    }
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(isThisRunning ? palette.text : palette.buttonInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(isThisRunning ? palette.void : palette.aura)
                    .overlay(Rectangle().stroke(palette.aura, lineWidth: 1))

                    if store.activeTimerMissionID == mission.id {
                        Button("重置") {
                            store.resetTimer(for: mission)
                        }
                        .font(.system(size: 10))
                        .foregroundColor(palette.quiet)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .overlay(Rectangle().stroke(palette.wire, lineWidth: 1))
                    }

                    Button {
                        SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                        store.activeOverlay = .focusMode
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(palette.pulse)
                            .padding(6)
                            .background(palette.pulse.opacity(0.12))
                            .overlay(Rectangle().stroke(palette.pulse.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(CyberSoundButtonStyle())
                }

                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(palette.wire.opacity(0.7))
                        Rectangle()
                            .fill(LinearGradient(colors: [palette.aura, palette.pulse], startPoint: .leading, endPoint: .trailing))
                            .frame(width: g.size.width * store.timerProgress(for: mission))
                    }
                }
                .frame(height: 3)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.void.opacity(0.72))
            .overlay(Rectangle().stroke(isThisRunning ? palette.aura : palette.aura.opacity(0.28), lineWidth: 1))
        } else {
            HStack(spacing: 8) {
                Text("自主执行态")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(palette.quiet)
                Button("+ 开启 20m 专注倒计时") {
                    store.setMissionDuration(missionID: mission.id, minutes: 20)
                }
                .font(.system(size: 10))
                .foregroundColor(palette.aura)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(palette.aura.opacity(0.08))
                .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
            }
        }
    }

    private var emptyMissionBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("协议空置 // 00 / 00")
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(palette.aura)
            Text("尚未启用每日协议")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(palette.text)
            Text("点击左侧「+ 协议管理」新建你的第一条每日协议，或从内置模板库一键添加。")
                .font(.system(size: 12))
                .foregroundColor(palette.quiet)
            Button("打开协议管理 ↗") {
                store.activeOverlay = .protocols
            }
            .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
        }
    }

    // MARK: - Right Host Growth Panel

    private var rightHostPanel: some View {
        Button {
            SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
            store.activeOverlay = .hostArchive
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("宿主等级")
                        .font(.system(size: 9))
                        .tracking(2)
                        .foregroundColor(palette.quiet)
                    Spacer()
                    Text("档案 ↗")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(palette.aura)
                }

                ZStack {
                    // Rotating Outer Dashed Ring
                    Circle()
                        .stroke(palette.aura.opacity(0.28), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .frame(width: 92, height: 92)
                        .rotationEffect(.degrees(outerSpin))

                    // Rotating Inner Arc Ring
                    Circle()
                        .trim(from: 0.08, to: 0.42)
                        .stroke(palette.aura.opacity(0.75), lineWidth: 2)
                        .frame(width: 78, height: 78)
                        .rotationEffect(.degrees(innerSpin))

                    Circle()
                        .trim(from: 0.58, to: 0.85)
                        .stroke(palette.pulse.opacity(0.65), lineWidth: 2)
                        .frame(width: 78, height: 78)
                        .rotationEffect(.degrees(innerSpin))

                    Text(String(format: "%02d", store.profile.level))
                        .font(.system(size: 40, weight: .ultraLight, design: .monospaced))
                        .foregroundColor(palette.text)
                        .shadow(color: hostPulse ? palette.aura : palette.aura.opacity(0.35), radius: hostPulse ? 14 : 4)
                        .scaleEffect(hostPulse ? 1.08 : 1.0)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)

                Text(store.profile.activeTitle)
                    .font(.system(size: 11, weight: .medium))
                    .tracking(2.5)
                    .foregroundColor(palette.aura)
                    .lineLimit(1)

                let needed = store.profile.expNeededForNextLevel()
                let ratio = min(1.0, Double(store.profile.currentExp) / Double(max(1, needed)))
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(palette.wire)
                        Rectangle()
                            .fill(palette.aura)
                            .frame(width: g.size.width * ratio)
                            .shadow(color: palette.aura.opacity(0.7), radius: 4)
                    }
                }
                .frame(height: 3)
                .padding(.top, 4)

                Text("\(store.profile.currentExp) / \(needed) EXP")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(palette.quiet)

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("系统积分").foregroundColor(palette.quiet)
                        Spacer()
                        Text("\(store.profile.coins)").font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundColor(palette.text)
                    }
                    HStack {
                        Text("连续连接").foregroundColor(palette.quiet)
                        Spacer()
                        Text("\(String(format: "%02d", store.profile.streakDays)) 天").font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundColor(palette.text)
                    }
                }
                .font(.system(size: 10))
                .padding(.top, 8)
                .overlay(alignment: .top) {
                    Rectangle().fill(palette.aura.opacity(0.2)).frame(height: 1)
                }
            }
            .padding(8)
            .background(palette.aura.opacity(0.04))
            .overlay(Rectangle().stroke(palette.aura.opacity(0.18), lineWidth: 1))
        }
        .buttonStyle(CyberSoundButtonStyle())
    }

    // MARK: - Footer

    private var footerBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Text("系统 /")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.5)
                    .foregroundColor(palette.aura)
                Text(store.transmissionMessage)
                    .font(.system(size: 11))
                    .foregroundColor(palette.text.opacity(0.85))
                    .lineLimit(1)
                    .id(store.transmissionID)
                    .transition(.opacity.combined(with: .offset(x: 6)))
            }
            .animation(.easeOut(duration: 0.25), value: store.transmissionID)

            Spacer()

            Button {
                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                store.activeOverlay = .history
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "calendar")
                        .font(.system(size: 10))
                        .foregroundColor(palette.aura)
                    Text("日历 · DAY \(String(format: "%03d", store.profile.totalActiveDays)) · \(store.completedDailyCount) / \(store.dailyMissions.count) ↗")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(palette.text)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(palette.aura.opacity(0.08))
                .overlay(Rectangle().stroke(palette.aura.opacity(0.32), lineWidth: 1))
            }
            .buttonStyle(CyberSoundButtonStyle())
        }
        .padding(.top, 8)
        .overlay(alignment: .topLeading) {
            ZStack(alignment: .leading) {
                Rectangle().fill(palette.aura.opacity(0.26)).frame(height: 1)
                Rectangle().fill(palette.aura).frame(width: 40, height: 2).shadow(color: palette.aura, radius: 5)
            }
        }
    }

    private var signalRail: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                Rectangle()
                    .fill(palette.aura.opacity(0.28))
                    .frame(width: 2)
                Rectangle()
                    .fill(palette.pulse)
                    .frame(width: 5, height: 28)
                    .shadow(color: palette.pulse, radius: 6)
                    .offset(y: (geo.size.height - 28) * railOffset)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.trailing, 5)
            .padding(.vertical, 64)
        }
        .allowsHitTesting(false)
    }

    // MARK: - Animation Drivers

    private func startAmbientAnimations() {
        guard !reduceMotion else { return }
        withAnimation(.linear(duration: 24).repeatForever(autoreverses: false)) {
            outerSpin = 360
        }
        withAnimation(.linear(duration: 16).repeatForever(autoreverses: false)) {
            innerSpin = -360
        }
        withAnimation(.easeInOut(duration: 5.2).repeatForever(autoreverses: true)) {
            railOffset = 0.85
        }
    }

    private func triggerBootScan() {
        guard !reduceMotion else { return }
        scanProgress = 0
        isScanning = true
        withAnimation(.easeInOut(duration: 1.0)) {
            scanProgress = 1.0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) {
            isScanning = false
        }
    }

    private func fireRewardParticles(expGain: Int) {
        var dots: [ParticleDot] = []
        for i in 0..<8 {
            let px: Double = 0.48 + Double(i - 3) * 0.012
            let py: Double = 0.62 + Double((i % 3) - 1) * 0.025
            let label: String? = (i == 7) ? "+\(expGain) EXP" : nil
            dots.append(ParticleDot(x: px, y: py, opacity: 1.0, scale: 0.5, tokenLabel: label))
        }
        activeParticles = dots

        withAnimation(.easeOut(duration: 0.25)) {
            hostPulse = true
        }

        for idx in activeParticles.indices {
            let delay = Double(idx) * 0.045
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.easeInOut(duration: idx == 7 ? 0.85 : 0.7)) {
                    if idx < activeParticles.count {
                        activeParticles[idx].x = 0.88
                        activeParticles[idx].y = 0.40
                        activeParticles[idx].scale = idx == 7 ? 1.05 : 0.35
                        activeParticles[idx].opacity = 0.0
                    }
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.25) {
            activeParticles.removeAll()
            withAnimation(.easeOut(duration: 0.3)) { hostPulse = false }
        }
    }

    // MARK: - Apple Health Auto-Verify Strip

    @ViewBuilder
    private func healthVerificationStrip(for mission: MissionInstance) -> some View {
        let prog = healthKit.progress(for: mission.healthMetric, target: mission.healthTarget)
        HStack(spacing: 10) {
            Image(systemName: prog.reached ? "heart.circle.fill" : "heart.fill")
                .font(.system(size: 13))
                .foregroundColor(prog.reached ? palette.aura : Color(hex: 0xFF4D6D))

            VStack(alignment: .leading, spacing: 2) {
                Text("Apple 健康自动核验 · \(mission.healthMetric.displayName)")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(palette.quiet)
                Text("\(mission.healthMetric.formattedValue(prog.current)) / \(mission.healthMetric.formattedValue(mission.healthTarget))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(prog.reached ? palette.aura : palette.text)
            }

            Spacer()

            if prog.reached && mission.status != .completed {
                Button("已达标 · 一键结算 ↗") {
                    if mission.status == .pending { store.acceptCurrentMission() }
                    store.completeCurrentMission(note: "Apple 健康达标核验完成")
                }
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(palette.buttonInk)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(palette.aura)
            } else {
                Button(healthKit.isRequestingAuthorization ? "正在请求健康权限…" : "连接 / 检查健康权限") {
                    Task {
                        await healthKit.requestAuthorizationAndRefresh()
                        store.showInformation("健康数据访问", message: healthKit.authorizationMessage + "\n" + healthKit.lastSyncText)
                    }
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(palette.aura)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .overlay(Rectangle().stroke(palette.aura.opacity(0.45), lineWidth: 1))
                .disabled(healthKit.isRequestingAuthorization)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(palette.panelHigh.opacity(0.85))
        .overlay(Rectangle().stroke((prog.reached ? palette.aura : Color(hex: 0xFF4D6D)).opacity(0.45), lineWidth: 1))
    }

    // MARK: - Emergency Directive & Supply Crate Modal

    private func emergencyDirectiveModal(_ dir: EmergencyDirective) -> some View {
        let alertColor = Color(hex: 0xFF4D6D)
        let minsLeft = max(0, Int(ceil(dir.expiresAt.timeIntervalSinceNow / 60)))
        return ZStack {
            Color.black.opacity(0.75)
                .ignoresSafeArea()
                .onTapGesture { showEmergencyModal = false }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("EMERGENCY DIRECTIVE // 限时紧急指令")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                        .foregroundColor(alertColor)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(alertColor.opacity(0.16))
                        .overlay(Rectangle().stroke(alertColor.opacity(0.6), lineWidth: 1))
                    Spacer()
                    if !dir.isCompleted {
                        Text("剩余 \(minsLeft) 分钟")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(alertColor)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(dir.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.text)
                    Text(dir.detail)
                        .font(.system(size: 12))
                        .foregroundColor(palette.text.opacity(0.82))
                        .lineSpacing(4)
                }

                if let summary = crateRewardBanner ?? (dir.crateOpened ? dir.rewardSummary : nil) {
                    Text(summary)
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundColor(palette.aura)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.aura.opacity(0.12))
                        .overlay(Rectangle().stroke(palette.aura.opacity(0.5), lineWidth: 1))
                }

                HStack(spacing: 10) {
                    Button("关闭") {
                        if dir.crateOpened { store.dismissEmergencyDirective() }
                        showEmergencyModal = false
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))

                    Spacer()

                    if !dir.isCompleted {
                        Button("我已完成 ↗") {
                            store.completeEmergencyDirective()
                        }
                        .buttonStyle(CyberPrimaryButtonStyle(fill: alertColor, ink: palette.buttonInk))
                    } else if !dir.crateOpened {
                        Button("开启系统补给箱 ") {
                            crateRewardBanner = store.openSupplyCrate()
                        }
                        .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                    }
                }
            }
            .padding(18)
            .frame(width: 360)
            .background(palette.panel)
            .overlay(CornerBrackets(aura: palette.aura, pulse: alertColor))
            .overlay(Rectangle().stroke(alertColor.opacity(0.55), lineWidth: 1))
            .shadow(color: alertColor.opacity(0.32), radius: 24)
        }
    }
}

private struct ParticleDot: Identifiable {
    let id = UUID()
    var x: Double
    var y: Double
    var opacity: Double
    var scale: Double
    var tokenLabel: String?
}

private struct SigilMark: View {
    var color: Color
    var body: some View {
        ZStack {
            Rectangle().stroke(color, lineWidth: 1.8)
            VStack(spacing: 4) {
                Rectangle().fill(color).frame(height: 1)
                Rectangle().fill(color).frame(height: 1)
            }
            .padding(3)
        }
        .frame(width: 15, height: 18)
        .shadow(color: color.opacity(0.45), radius: 5)
    }
}
