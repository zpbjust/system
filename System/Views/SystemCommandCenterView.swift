import SwiftUI

enum CommandCenterTab: String, CaseIterable, Identifiable {
    case boss = "每周 Boss"
    case skills = "觉醒天赋"
    case detox = "抗熵戒断"
    case neuralLog = "神经日志"

    var id: String { rawValue }
}

struct SystemCommandCenterView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager
    @State var currentTab: CommandCenterTab = .boss
    @State var selectedSkillBranch: AttributeType?

    // Detox states
    @State private var newDetoxTitle: String = ""
    @State private var relapseTargetID: UUID? = nil
    @State private var relapseReason: String = ""
    @State private var showDetoxProAlert: Bool = false

    // Neural Log states
    @State private var draftEnergy: Int = 4
    @State private var draftFocus: Int = 4
    @State private var draftMood: Int = 4
    @State private var draftLogNote: String = ""
    @State private var shareImageItem: ShareImageWrapper?

    // Boss core spin
    @State private var bossSpin: Double = 0

    private var palette: CyberPalette { store.palette }

    var body: some View {
        ZStack {
            CyberBackdrop(palette: palette)

            VStack(spacing: 12) {
                // Header
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("作战与进化中心")
                            .font(.system(size: 14, weight: .semibold))
                            .tracking(2.5)
                            .foregroundColor(palette.text)
                        Text("SYSTEM COMMAND CENTER")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        ForEach(CommandCenterTab.allCases) { tab in
                            let on = currentTab == tab
                            Button {
                                currentTab = tab
                            } label: {
                                Text(tab.rawValue)
                                    .font(.system(size: 11, weight: on ? .bold : .medium))
                                    .foregroundColor(on ? palette.buttonInk : palette.text)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(on ? palette.aura : palette.panel)
                                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                            }
                            .buttonStyle(CyberSoundButtonStyle())
                        }
                    }

                    Button("返回终端") {
                        store.activeOverlay = .none
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }

                Rectangle()
                    .fill(palette.aura.opacity(0.2))
                    .frame(height: 1)

                switch currentTab {
                case .boss:
                    bossTabView
                case .skills:
                    skillTreeTabView
                case .detox:
                    detoxTabView
                case .neuralLog:
                    neuralLogTabView
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)

            if let targetID = relapseTargetID {
                relapseModal(protocolID: targetID)
            }

            if showDetoxProAlert {
                CyberAlertOverlay(
                    badge: "DETOX LIMIT // 权限限制",
                    title: "免费版最多同时追踪 1 条抗熵戒断协议",
                    message: "升级高阶觉醒（PRO）可无限添加戒断协议，同步管理多个习惯戒断与里程碑奖励。",
                    primaryTitle: "解锁 AWAKENING PRO ↗",
                    cancelTitle: "取消",
                    palette: palette,
                    accent: palette.pulse,
                    onPrimary: {
                        showDetoxProAlert = false
                        store.openPaywall(from: .commandCenter)
                    },
                    onCancel: {
                        showDetoxProAlert = false
                    }
                )
            }
        }
        .onAppear {
            store.ensureCurrentWeeklyBoss()
            if let log = store.todayNeuralLog {
                draftEnergy = log.energy
                draftFocus = log.focus
                draftMood = log.mood
                draftLogNote = log.note
            }
            withAnimation(.linear(duration: 18).repeatForever(autoreverses: false)) {
                bossSpin = 360
            }
        }
        .sheet(item: $shareImageItem) { wrapper in
            ActivityShareSheet(items: [wrapper.image])
        }
    }

    // MARK: - 1. Weekly Boss Raid

    private var bossTabView: some View {
        let boss = store.weeklyBoss
        let hpRatio = Double(boss.currentHP) / Double(max(1, boss.maxHP))
        return HStack(spacing: 16) {
            // Left: Boss Hologram + HP
            VStack(spacing: 12) {
                HStack {
                    Text("WEEKLY RAID // \(boss.weekKey)")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(palette.pulse)
                    Spacer()
                    Text(boss.isDefeated ? "已击破" : "作战进行中")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(boss.isDefeated ? palette.aura : Color(hex: 0xFF4D6D))
                }

                ZStack {
                    Circle()
                        .stroke(Color(hex: 0xFF4D6D).opacity(0.32), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                        .frame(width: 112, height: 112)
                        .rotationEffect(.degrees(bossSpin))
                    Circle()
                        .stroke(palette.pulse.opacity(0.4), lineWidth: 1)
                        .frame(width: 82, height: 82)
                        .rotationEffect(.degrees(-bossSpin * 1.3))
                    Image(systemName: boss.isDefeated ? "checkmark.seal.fill" : "flame.fill")
                        .font(.system(size: 32))
                        .foregroundColor(boss.isDefeated ? palette.aura : Color(hex: 0xFF4D6D))
                        .shadow(color: (boss.isDefeated ? palette.aura : Color(hex: 0xFF4D6D)).opacity(0.6), radius: 12)
                }

                VStack(spacing: 3) {
                    Text(boss.name)
                        .font(.system(size: 18, weight: .bold, design: palette.id.titleFontDesign))
                        .foregroundColor(palette.text)
                    Text(boss.code)
                        .font(.system(size: 9, design: .monospaced))
                        .tracking(2)
                        .foregroundColor(palette.quiet)
                }

                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("BOSS HP")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                        Spacer()
                        Text("\(boss.currentHP) / \(boss.maxHP)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(boss.isDefeated ? palette.aura : Color(hex: 0xFF4D6D))
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle().fill(palette.wire)
                            Rectangle()
                                .fill(LinearGradient(colors: [Color(hex: 0xFF4D6D), palette.pulse], startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * hpRatio)
                        }
                    }
                    .frame(height: 8)
                }

                if boss.isDefeated && !boss.rewardClaimed {
                    Button("领取击破战利品 ↗") {
                        store.claimBossVictoryReward()
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                } else if boss.rewardClaimed {
                    Text("本周战利品已领取 · 称号「\(boss.rewardTitle)」")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(palette.aura)
                }
            }
            .padding(14)
            .frame(width: 268)
            .background(palette.panel)
            .overlay(CornerBrackets(aura: palette.aura, pulse: Color(hex: 0xFF4D6D)))
            .overlay(Rectangle().stroke(Color(hex: 0xFF4D6D).opacity(0.38), lineWidth: 1))

            // Right: Intel, Rewards & Combat Log
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("TARGET BRIEF // 心魔档案")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(palette.quiet)
                    Text(boss.subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(palette.text.opacity(0.9))
                        .lineSpacing(3)
                    HStack(spacing: 12) {
                        Text("击破掉落：+\(boss.rewardExp) EXP · +\(boss.rewardCoins) 积分 · 称号「\(boss.rewardTitle)」")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(palette.aura)
                    }
                    .padding(.top, 2)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.panel)
                .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("COMBAT LOG // 本周输出记录（累计 \(boss.totalHits) 次攻击）")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                        Spacer()
                        Text("完成协议 / 自由专注自动造成伤害")
                            .font(.system(size: 9))
                            .foregroundColor(palette.pulse)
                    }

                    ScrollView {
                        VStack(alignment: .leading, spacing: 5) {
                            if boss.damageLog.isEmpty {
                                Text("尚未发动攻击。去主终端完成一条协议，或开启一次自由专注，即可重创「\(boss.name)」！")
                                    .font(.system(size: 11))
                                    .foregroundColor(palette.quiet)
                                    .padding(.vertical, 8)
                            } else {
                                ForEach(Array(boss.damageLog.enumerated()), id: \.offset) { _, line in
                                    Text("▸ \(line)")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(palette.text.opacity(0.88))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(palette.panel)
                .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))
            }
        }
    }

    // MARK: - 2. Awakening Skill Tree

    private var skillTreeTabView: some View {
        VStack(spacing: 10) {
            HStack {
                HStack(spacing: 8) {
                    Text("可用觉醒点数")
                        .font(.system(size: 11))
                        .foregroundColor(palette.quiet)
                    Text("\(store.profile.availableSkillPoints)")
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundColor(palette.aura)
                    Text("（初始赠 1 点，此后每升 2 级 +1 点）")
                        .font(.system(size: 10))
                        .foregroundColor(palette.quiet)
                }
                Spacer()
                Text("已激活 \(store.profile.unlockedSkills.count) / \(SkillNodeID.allCases.count)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(palette.pulse)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.panel)
            .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button("全部 · \(SkillNodeID.allCases.count)") { selectedSkillBranch = nil }
                        .foregroundColor(selectedSkillBranch == nil ? palette.aura : palette.quiet)
                        .accessibilityIdentifier("skill.branch.all")
                    ForEach(AttributeType.allCases) { branch in
                        let nodes = SkillNodeID.allCases.filter { $0.branch == branch }
                        let unlocked = nodes.filter { store.profile.hasSkill($0) }.count
                        Button("\(branch.rawValue) · \(unlocked)/\(nodes.count)") { selectedSkillBranch = branch }
                            .foregroundColor(selectedSkillBranch == branch ? palette.aura : palette.quiet)
                            .accessibilityIdentifier("skill.branch.\(branch.code)")
                    }
                }.font(.system(size: 11, weight: .semibold)).padding(.vertical, 5)
            }

            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(SkillNodeID.allCases.filter { selectedSkillBranch == nil || $0.branch == selectedSkillBranch }) { node in
                        let unlocked = store.profile.hasSkill(node)
                        let proLocked = node.isProOnly && !purchaseManager.hasPremium
                        let canUnlock = !unlocked && !proLocked && store.profile.availableSkillPoints > 0
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(unlocked ? palette.aura.opacity(0.22) : palette.void)
                                    .frame(width: 38, height: 38)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(unlocked ? palette.aura : palette.wire, lineWidth: 1))
                                Image(systemName: node.iconName)
                                    .font(.system(size: 16))
                                    .foregroundColor(unlocked ? palette.aura : palette.quiet)
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(node.title)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(palette.text)
                                    Text(node.branch.rawValue)
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundColor(palette.pulse)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(palette.pulse.opacity(0.14))
                                    if proLocked {
                                        Text("PRO")
                                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                                            .foregroundColor(palette.pulse)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 1)
                                            .overlay(Rectangle().stroke(palette.pulse.opacity(0.5), lineWidth: 1))
                                    }
                                }
                                Text(node.effectSummary)
                                    .font(.system(size: 10))
                                    .foregroundColor(palette.quiet)
                                    .lineLimit(2)
                            }
                            Spacer(minLength: 4)

                            if unlocked {
                                Text("已生效")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(palette.aura)
                            } else if proLocked {
                                Button {
                                    store.openPaywall(from: .commandCenter)
                                } label: {
                                    Label("解锁", systemImage: "lock.fill")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(palette.pulse)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 6)
                                        .background(palette.pulse.opacity(0.12))
                                        .overlay(Rectangle().stroke(palette.pulse.opacity(0.55), lineWidth: 1))
                                }
                                .accessibilityIdentifier("skill.activate.\(node.rawValue)")
                            } else {
                                Button("激活") {
                                    _ = store.unlockSkill(node)
                                }
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(canUnlock ? palette.buttonInk : palette.quiet)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(canUnlock ? palette.aura : palette.void)
                                .overlay(Rectangle().stroke(canUnlock ? palette.aura : palette.wire, lineWidth: 1))
                                .disabled(!canUnlock)
                                .accessibilityIdentifier("skill.activate.\(node.rawValue)")
                            }
                        }
                        .padding(11)
                        .background(unlocked ? palette.panelHigh : palette.panel)
                        .overlay(Rectangle().stroke(unlocked ? palette.aura.opacity(0.65) : palette.aura.opacity(0.22), lineWidth: 1))
                    }
                }
            }
        }
    }

    // MARK: - 3. Anti-Habit / Detox Protocols

    private var detoxTabView: some View {
        VStack(spacing: 10) {
            // Quick Add Bar
            HStack(spacing: 8) {
                TextField("添加戒断协议（如：戒除熬夜 / 戒奶茶 / 戒刷短视频）", text: $newDetoxTitle)
                    .font(.system(size: 12))
                    .foregroundColor(palette.text)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(palette.void)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))

                Button("+ 启动抗熵计时") {
                    store.finishEditing()
                    guard !newDetoxTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                    guard store.canAddMoreDetoxProtocols(isPro: purchaseManager.hasPremium) else {
                        showDetoxProAlert = true
                        return
                    }
                    if store.addDetoxProtocol(title: newDetoxTitle) {
                        newDetoxTitle = ""
                        store.saveWithFeedback("抗熵协议已保存，计时已开始。")
                    }
                }
                .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
            }

            TimelineView(.periodic(from: .now, by: 30)) { _ in
                ScrollView {
                    VStack(spacing: 10) {
                        if store.detoxProtocols.isEmpty {
                            Text("尚未创建抗熵戒断协议。在上方输入你想戒除的习惯，开启实时计时与里程碑奖励。")
                                .font(.system(size: 11))
                                .foregroundColor(palette.quiet)
                                .padding(20)
                        } else {
                            ForEach(store.detoxProtocols) { item in
                                let c = item.elapsedComponents
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.title)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(palette.text)
                                            Text("历史最长 \(item.bestStreakHours) 小时 · 复盘次数 \(item.relapseLogs.count)")
                                                .font(.system(size: 9, design: .monospaced))
                                                .foregroundColor(palette.quiet)
                                        }
                                        Spacer()
                                        Text(String(format: "%02d天 %02d时 %02d分", c.days, c.hours, c.minutes))
                                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                                            .foregroundColor(palette.aura)
                                    }

                                    HStack(spacing: 6) {
                                        ForEach(DetoxProtocol.milestoneHours, id: \.self) { h in
                                            let label = h >= 24 ? "\(h / 24)天" : "\(h)h"
                                            let reached = item.elapsedHours >= h
                                            let claimed = item.claimedMilestoneHours.contains(h)
                                            Button {
                                                store.claimDetoxMilestone(protocolID: item.id, hours: h)
                                            } label: {
                                                Text(claimed ? "已领 \(label)" : (reached ? "领取 \(label)" : label))
                                                    .font(.system(size: 10, weight: reached && !claimed ? .bold : .regular, design: .monospaced))
                                                    .foregroundColor(claimed ? palette.aura : (reached ? palette.buttonInk : palette.quiet))
                                                    .padding(.horizontal, 9)
                                                    .padding(.vertical, 4)
                                                    .background(claimed ? palette.aura.opacity(0.15) : (reached ? palette.pulse : palette.void))
                                                    .overlay(Rectangle().stroke(reached ? palette.pulse : palette.wire, lineWidth: 1))
                                            }
                                            .disabled(!reached || claimed)
                                            .buttonStyle(CyberSoundButtonStyle())
                                        }

                                        Spacer()

                                        Button("破功复盘") {
                                            relapseReason = ""
                                            relapseTargetID = item.id
                                        }
                                        .font(.system(size: 10))
                                        .foregroundColor(Color(hex: 0xFF6B81))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .overlay(Rectangle().stroke(Color(hex: 0xFF6B81).opacity(0.5), lineWidth: 1))

                                        Button("删除") {
                                            store.confirmDeletion(title: "删除抗熵协议「\(item.title)」？", message: "此协议的计时、里程碑和复盘记录会一并删除，无法撤销。") {
                                                store.deleteDetoxProtocol(item.id)
                                                store.saveWithFeedback("抗熵协议及其记录已删除。", title: "删除成功")
                                            }
                                        }
                                        .font(.system(size: 10))
                                        .foregroundColor(palette.quiet)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .overlay(Rectangle().stroke(palette.wire, lineWidth: 1))
                                    }
                                }
                                .padding(12)
                                .background(palette.panel)
                                .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))
                            }
                        }
                    }
                }
            }
        }
    }

    private func relapseModal(protocolID: UUID) -> some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea().onTapGesture { relapseTargetID = nil }
            VStack(alignment: .leading, spacing: 12) {
                Text("RELAPSE LOG // 破功复盘")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(Color(hex: 0xFF6B81))
                Text("记录诱因并重新出发（计时将归零）")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.text)
                TextField("触发场景或原因（如：深夜压力大、无聊刷手机）", text: $relapseReason)
                    .font(.system(size: 12))
                    .foregroundColor(palette.text)
                    .padding(9)
                    .background(palette.void)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                HStack {
                    Button("取消") { relapseTargetID = nil }
                        .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                    Spacer()
                    Button("记录并重启计时") {
                        store.finishEditing()
                        store.logDetoxRelapse(protocolID: protocolID, reason: relapseReason)
                        relapseTargetID = nil
                        store.saveWithFeedback("复盘已保存，抗熵计时已重新开始。")
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(fill: Color(hex: 0xFF6B81), ink: palette.buttonInk))
                }
            }
            .padding(16)
            .frame(width: 340)
            .background(palette.panel)
            .overlay(CornerBrackets(aura: palette.aura, pulse: Color(hex: 0xFF6B81)))
            .overlay(Rectangle().stroke(Color(hex: 0xFF6B81).opacity(0.45), lineWidth: 1))
        }
    }

    // MARK: - 4. Daily 30s Neural Log & Weekly Diagnosis

    private var neuralLogTabView: some View {
        HStack(spacing: 16) {
            // Left: Today's 30s Check-in
            VStack(alignment: .leading, spacing: 10) {
                Text("DAILY CHECK-IN // 今日 30 秒神经日志")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(palette.aura)

                ratingRow(title: "精力状态", value: $draftEnergy)
                ratingRow(title: "专注程度", value: $draftFocus)
                ratingRow(title: "情绪稳态", value: $draftMood)

                TextField("一句话复盘今日最大收获或卡点...", text: $draftLogNote)
                    .font(.system(size: 12))
                    .foregroundColor(palette.text)
                    .padding(9)
                    .background(palette.void)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.32), lineWidth: 1))

                HStack {
                    Text(store.todayNeuralLog == nil ? "首次录入 +15 EXP · +8 积分" : "今日已归档，可随时修订")
                        .font(.system(size: 10))
                        .foregroundColor(palette.quiet)
                    Spacer()
                    Button("归档日志 ↗") {
                        store.finishEditing()
                        store.saveNeuralLog(energy: draftEnergy, focus: draftFocus, mood: draftMood, note: draftLogNote)
                        store.saveWithFeedback("今日神经日志已保存。")
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(palette.panel)
            .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))

            // Right: 7-Day Trend + Automated Diagnosis + Shareable Weekly Report
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("WEEKLY DIAGNOSIS // 周度状态诊断")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(palette.pulse)
                    Spacer()
                    Button(purchaseManager.hasPremium ? "生成周报卡 ↗" : "生成周报卡 🔒") {
                        if purchaseManager.hasPremium {
                            renderWeeklyDiagnosisCard()
                        } else {
                            store.openPaywall(from: .commandCenter)
                        }
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(palette.aura)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.5), lineWidth: 1))
                }

                // 7-day bar chart
                let recent = Array(store.neuralLogs.sorted { $0.dateKey > $1.dateKey }.prefix(7).reversed())
                HStack(alignment: .bottom, spacing: 8) {
                    if recent.isEmpty {
                        Text("录入日志后在此显示 7 日趋势曲线")
                            .font(.system(size: 11))
                            .foregroundColor(palette.quiet)
                            .frame(maxWidth: .infinity, minHeight: 68)
                    } else {
                        ForEach(recent) { log in
                            VStack(spacing: 4) {
                                Text(String(format: "%.1f", log.averageScore))
                                    .font(.system(size: 8, design: .monospaced))
                                    .foregroundColor(palette.aura)
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(LinearGradient(colors: [palette.aura, palette.pulse], startPoint: .top, endPoint: .bottom))
                                    .frame(width: 22, height: max(10, CGFloat(log.averageScore / 5.0) * 56))
                                Text(String(log.dateKey.suffix(5)))
                                    .font(.system(size: 8, design: .monospaced))
                                    .foregroundColor(palette.quiet)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(10)
                .background(palette.void.opacity(0.7))
                .overlay(Rectangle().stroke(palette.aura.opacity(0.2), lineWidth: 1))

                if purchaseManager.hasPremium {
                    Text(store.weeklyNeuralDiagnosis)
                        .font(.system(size: 11))
                        .foregroundColor(palette.text.opacity(0.88))
                        .lineSpacing(4)
                } else {
                    Button {
                        store.openPaywall(from: .commandCenter)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 11))
                                .foregroundColor(palette.pulse)
                            Text("升级 AWAKENING PRO 解锁 7 日状态诊断分析与赛博周报长图 ↗")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(palette.text)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        .background(palette.pulse.opacity(0.10))
                        .overlay(Rectangle().stroke(palette.pulse.opacity(0.45), lineWidth: 1))
                    }
                    .buttonStyle(CyberSoundButtonStyle())
                }

                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(palette.panel)
            .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))
        }
    }

    private func ratingRow(title: String, value: Binding<Int>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(palette.text)
            Spacer()
            HStack(spacing: 5) {
                ForEach(1...5, id: \.self) { n in
                    let on = value.wrappedValue >= n
                    Button("\(n)") { value.wrappedValue = n }
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(on ? palette.buttonInk : palette.quiet)
                        .frame(width: 26, height: 24)
                        .background(on ? palette.aura : palette.void)
                        .overlay(Rectangle().stroke(palette.aura.opacity(0.4), lineWidth: 1))
                }
            }
        }
    }

    @MainActor
    private func renderWeeklyDiagnosisCard() {
        let card = VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("AWAKENING // 周度觉醒战报")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.aura)
                Spacer()
                Text(store.weeklyBoss.weekKey)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(palette.quiet)
            }
            Text("\(store.profile.codename) · Lv.\(String(format: "%02d", store.profile.level)) \(store.profile.activeTitle)")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(palette.text)
            HStack(spacing: 14) {
                reportMetric("连续连接", "\(store.profile.streakDays) 天")
                reportMetric("累计专注", "\(String(format: "%.1f", Double(store.totalFocusMinutes) / 60.0)) h")
                reportMetric("本周 Boss", store.weeklyBoss.isDefeated ? "已击破" : "\(store.weeklyBoss.currentHP) HP")
                reportMetric("已激活天赋", "\(store.profile.unlockedSkills.count) 项")
            }
            Text(store.weeklyNeuralDiagnosis)
                .font(.system(size: 12))
                .foregroundColor(palette.text.opacity(0.85))
                .lineSpacing(4)
        }
        .padding(24)
        .frame(width: 520)
        .background(palette.void)
        .overlay(Rectangle().stroke(palette.aura.opacity(0.6), lineWidth: 2))

        let renderer = ImageRenderer(content: card)
        renderer.scale = 2.0
        if let uiImage = renderer.uiImage {
            shareImageItem = ShareImageWrapper(image: uiImage)
        }
    }

    private func reportMetric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 10)).foregroundColor(palette.quiet)
            Text(value).font(.system(size: 15, weight: .bold, design: .monospaced)).foregroundColor(palette.aura)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))
    }
}
