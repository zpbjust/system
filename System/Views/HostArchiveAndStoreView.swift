import SwiftUI
import UIKit

enum HostSpaceTab: String, CaseIterable, Identifiable {
    case archive = "宿主档案"
    case quests = "阶段试炼"
    case achievements = "成就称号"
    case store = "系统商城"

    var id: String { rawValue }
}

struct HostArchiveAndStoreView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State var currentTab: HostSpaceTab = .archive
    @State private var radarProgress: CGFloat = 0.05
    @State private var newRewardTitle: String = ""
    @State private var newRewardCost: String = "100"
    @State private var showProRewardLimit: Bool = false
    @State private var reportDays = 7
    @State private var shareImageItem: ShareImageWrapper?
    @State private var pendingRedemption: RewardItem?
    @State private var confirmShield = false
    @State private var editingReward: RewardItem?
    @State private var rewardNote = ""

    private var palette: CyberPalette { store.palette }

    var body: some View {
        ZStack {
            palette.void.opacity(0.96).ignoresSafeArea()

            VStack(spacing: 10) {
                // Header
                HStack {
                    HStack(spacing: 8) {
                        Text("宿主空间")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(3)
                            .foregroundColor(palette.text)
                        Text("HOST SPACE")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        ForEach(HostSpaceTab.allCases) { tab in
                            let on = currentTab == tab
                            Button(tab.rawValue) {
                                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                                if tab == .quests && !purchaseManager.hasPremium { store.openPaywall(from: currentTab == .store ? .store : .hostArchive) }
                                else { currentTab = tab }
                            }
                            .font(.system(size: 11, weight: on ? .bold : .medium))
                            .foregroundColor(on ? palette.buttonInk : palette.text)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(on ? palette.aura : palette.aura.opacity(0.08))
                            .overlay(Rectangle().stroke(palette.aura.opacity(0.4), lineWidth: 1))
                        }
                    }

                    Spacer()

                    Button("返回终端") {
                        store.activeOverlay = .none
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.aura.opacity(0.3)).frame(height: 1)
                }

                // Content
                switch currentTab {
                case .archive:
                    archiveTabView
                case .quests:
                    questsTabView
                case .achievements:
                    achievementsTabView
                case .store:
                    storeTabView
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .overlay {
            if pendingRedemption != nil || confirmShield { redemptionConfirmation }
            if showProRewardLimit {
                CyberAlertOverlay(
                    badge: "REWARD LIMIT // 权限限制",
                    title: "免费版最多配置 4 项现实犒劳",
                    message: "升级高阶觉醒（PRO）可无限添加现实犒劳，打造专属正反馈商城。",
                    primaryTitle: "解锁 AWAKENING PRO ↗",
                    cancelTitle: "取消",
                    palette: palette,
                    accent: palette.pulse,
                    onPrimary: {
                        showProRewardLimit = false
                        store.openPaywall(from: currentTab == .store ? .store : .hostArchive)
                    },
                    onCancel: {
                        showProRewardLimit = false
                    }
                )
            }
        }
        .onAppear {
            radarProgress = 0.05
            withAnimation(.easeOut(duration: 0.7)) {
                radarProgress = 1.0
            }
        }
        .sheet(item: $shareImageItem) { wrapper in
            ActivityShareSheet(items: [wrapper.image])
        }
    }

    // MARK: - 1. Host Archive + 5D Radar + Shareable Cyber Report

    private var archiveTabView: some View {
        HStack(spacing: 16) {
            // Left: 5D Radar Chart
            VStack(spacing: 8) {
                Text("ATTRIBUTES // 五维能力矩阵")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(palette.quiet)

                FiveAxisRadarChart(
                    attributes: store.profile.attributes,
                    progress: radarProgress,
                    palette: palette
                )
                .frame(width: 196, height: 176)

                Text("当前佩戴：\(store.profile.activeTitle) · Lv.\(String(format: "%02d", store.profile.level))")
                    .font(.system(size: 10))
                    .foregroundColor(palette.aura)

                HStack(spacing: 6) {
                    Menu("\(reportDays == 7 ? "本周" : "本月")战报 ▾") {
                        Button("近 7 天") { reportDays = 7 }
                        Button("近 30 天") { reportDays = 30 }
                    }
                    .font(.system(size: 11)).foregroundColor(palette.aura)
                    Button("生成赛博战报长图 ↗") { exportCyberReportImage() }
                }
                .buttonStyle(CyberGhostButtonStyle(border: palette.pulse, text: palette.text))
            }
            .padding(12)
            .frame(width: 248)
            .frame(maxHeight: .infinity)
            .background(palette.panel)
            .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))

            // Right: Stats & Attribute Bars
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    statCard("系统积分", "\(store.profile.coins)", sub: "可用余额", accent: palette.aura)
                    statCard("连续连接", "\(store.profile.streakDays)", sub: "最高 \(store.profile.maxStreakDays) 天", accent: palette.text)
                    statCard("累计专注", String(format: "%.1fh", Double(store.totalFocusMinutes) / 60.0), sub: "高效 \(store.peakFocusPeriodLabel)", accent: palette.pulse)
                    statCard("累计履约", "\(store.profile.totalCompletedCount)", sub: "稳定器 \(store.profile.shieldCount)/3", accent: palette.text)
                }

                VStack(spacing: 9) {
                    let maxVal = max(20, store.profile.attributes.values.max() ?? 20)
                    ForEach(AttributeType.allCases) { attr in
                        let val = store.profile.attributes[attr] ?? 0
                        let ratio = min(1.0, Double(val) / Double(maxVal))
                        HStack(spacing: 10) {
                            Text("\(attr.rawValue) \(attr.code)")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(palette.text)
                                .frame(width: 72, alignment: .leading)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Rectangle().fill(palette.wire.opacity(0.7))
                                    Rectangle()
                                        .fill(LinearGradient(colors: [palette.aura, palette.pulse], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: geo.size.width * ratio * radarProgress)
                                }
                            }
                            .frame(height: 6)

                            Text("\(val)")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundColor(palette.aura)
                                .frame(width: 32, alignment: .trailing)
                        }
                    }
                }
                .padding(14)
                .background(palette.panel)
                .overlay(Rectangle().stroke(palette.aura.opacity(0.22), lineWidth: 1))

                Spacer(minLength: 0)
            }
        }
    }

    private func statCard(_ title: String, _ value: String, sub: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 9))
                .foregroundColor(palette.quiet)
            Text(value)
                .font(.system(size: 20, weight: .semibold, design: .monospaced))
                .foregroundColor(accent)
            Text(sub)
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(palette.quiet.opacity(0.8))
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.panel)
        .overlay(Rectangle().stroke(palette.aura.opacity(0.22), lineWidth: 1))
    }

    // MARK: - 2. Main Quests (Progressive Trials)

    private var questsTabView: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(store.mainQuests) { quest in
                    let cur = store.mainQuestProgress(quest)
                    let unlocked = store.profile.level >= quest.unlockLevel
                    let ready = unlocked && !quest.isClaimed && cur >= quest.targetValue

                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Text(quest.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(palette.text)
                            Spacer()
                            Text(quest.isClaimed ? "已完成" : (unlocked ? "\(min(cur, quest.targetValue)) / \(quest.targetValue)" : "Lv.\(quest.unlockLevel) 解锁"))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(ready ? palette.aura : palette.quiet)
                        }

                        Text(quest.detail)
                            .font(.system(size: 10))
                            .foregroundColor(palette.quiet)
                            .lineLimit(2)

                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Rectangle().fill(palette.wire)
                                Rectangle()
                                    .fill(ready ? palette.pulse : palette.aura)
                                    .frame(width: g.size.width * min(1.0, Double(cur) / Double(max(1, quest.targetValue))))
                            }
                        }
                        .frame(height: 4)

                        HStack {
                            Text("+\(quest.expReward) EXP · +\(quest.coinReward) 积分 · 称号「\(quest.titleReward)」")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(palette.aura)
                                .lineLimit(1)
                            Spacer()
                            if ready {
                                Button("领取 ↗") {
                                    store.claimMainQuest(quest)
                                }
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(palette.buttonInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(palette.pulse)
                            }
                        }
                    }
                    .padding(11)
                    .background(ready ? palette.panelHigh : palette.panel)
                    .overlay(Rectangle().stroke(ready ? palette.pulse : palette.aura.opacity(0.24), lineWidth: 1))
                    .opacity(unlocked ? 1.0 : 0.55)
                }
            }
        }
    }

    // MARK: - 3. Achievements & Equippable Titles

    private var achievementsTabView: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                ForEach(store.achievements) { ach in
                    let equipped = store.profile.activeTitle == ach.titleBadge
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(ach.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(ach.isUnlocked ? palette.text : palette.quiet)
                            Spacer()
                            Image(systemName: ach.isUnlocked ? "checkmark.seal.fill" : "lock.fill")
                                .font(.system(size: 11))
                                .foregroundColor(ach.isUnlocked ? palette.aura : palette.quiet.opacity(0.5))
                        }
                        Text(ach.detail)
                            .font(.system(size: 10))
                            .foregroundColor(palette.quiet)
                            .lineLimit(2)

                        HStack {
                            Text("称号：\(ach.titleBadge)")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(palette.pulse)
                            Spacer()
                            if ach.isUnlocked {
                                Button(equipped ? "已佩戴" : "佩戴") {
                                    store.equipTitle(ach.titleBadge)
                                }
                                .disabled(equipped)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(equipped ? palette.quiet : palette.buttonInk)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(equipped ? palette.wire : palette.aura)
                            }
                        }
                    }
                    .padding(10)
                    .background(ach.isUnlocked ? palette.panelHigh.opacity(0.75) : palette.panel)
                    .overlay(Rectangle().stroke(equipped ? palette.pulse : palette.aura.opacity(ach.isUnlocked ? 0.45 : 0.16), lineWidth: 1))
                }
            }
        }
    }

    // MARK: - 4. System Store (Shield + Custom Reality Rewards)

    private var storeTabView: some View {
        HStack(spacing: 14) {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                    // System Item: Shield Protection Card
                    VStack(alignment: .leading, spacing: 6) {
                        Text("连接稳定器（断连保护卡）")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.text)
                        Text("漏签日自动保住连续连接天数，上限持有 3 张（当前 \(store.profile.shieldCount) 张）")
                            .font(.system(size: 10))
                            .foregroundColor(palette.quiet)
                            .lineLimit(2)
                        HStack {
                            Text("100 积分")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(palette.pulse)
                            Spacer()
                            Button(store.profile.shieldCount >= 3 ? "已达上限" : "兑换道具") {
                                confirmShield = true
                            }
                            .disabled(store.profile.coins < 100 || store.profile.shieldCount >= 3)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor((store.profile.coins < 100 || store.profile.shieldCount >= 3) ? palette.quiet : palette.buttonInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background((store.profile.coins < 100 || store.profile.shieldCount >= 3) ? palette.wire : palette.pulse)
                        }
                    }
                    .padding(11)
                    .background(LinearGradient(colors: [palette.pulse.opacity(0.16), palette.panel], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(Rectangle().stroke(palette.pulse.opacity(0.55), lineWidth: 1))

                    // Custom Reality Rewards
                    ForEach(store.rewards) { rw in
                        let canAfford = store.profile.coins >= rw.costCoins
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(rw.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(palette.text)
                                    .lineLimit(1)
                                Spacer()
                                Button("编辑") {
                                    editingReward = rw
                                    newRewardTitle = rw.title
                                    newRewardCost = String(rw.costCoins)
                                    rewardNote = rw.note
                                }
                                .font(.system(size: 10))
                                .foregroundColor(palette.aura)
                                Button {
                                    store.confirmDeletion(title: "删除奖励「\(rw.title)」？", message: "奖励将从商城移除，已有兑换记录会保留。") {
                                        store.deleteReward(rw)
                                        if editingReward?.id == rw.id { clearRewardDraft() }
                                        store.saveWithFeedback("奖励已删除，兑换历史已保留。", title: "删除成功")
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 9))
                                        .foregroundColor(palette.quiet)
                                }
                            }
                            Text(rw.note)
                                .font(.system(size: 10))
                                .foregroundColor(palette.quiet)
                                .lineLimit(2)
                            HStack {
                                Text("\(rw.costCoins) 积分")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(palette.aura)
                                Spacer()
                                Button("兑换犒劳") {
                                    pendingRedemption = rw
                                }
                                .disabled(!canAfford)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(canAfford ? palette.buttonInk : palette.quiet)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(canAfford ? palette.aura : palette.wire)
                            }
                        }
                        .padding(11)
                        .background(palette.panel)
                        .overlay(Rectangle().stroke(palette.aura.opacity(0.26), lineWidth: 1))
                    }
                }
            }

            // Right Side: Add Custom Reward + Redemption History
            VStack(alignment: .leading, spacing: 8) {
                Text("可用积分：\(store.profile.coins)")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.aura)

                Divider().overlay(palette.aura.opacity(0.2))

                Text(editingReward == nil ? "新增现实犒劳" : "编辑现实犒劳")
                    .font(.system(size: 10))
                    .foregroundColor(palette.quiet)
                TextField("如：周末看一场电影", text: $newRewardTitle)
                    .font(.system(size: 11))
                    .foregroundColor(palette.text)
                    .padding(6)
                    .background(palette.void)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))

                HStack(spacing: 6) {
                    TextField("积分", text: $newRewardCost)
                        .keyboardType(.numberPad)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(palette.text)
                        .padding(6)
                        .frame(width: 66)
                        .background(palette.void)
                        .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))

                    Button(editingReward == nil ? "+ 上架" : "保存修改") {
                        store.finishEditing()
                        guard let cost = Int(newRewardCost), cost >= 10, cost <= 1_000_000,
                              !newRewardTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                            store.showInformation("奖励信息不完整", message: "请填写奖励名称，以及10至1000000之间的积分。")
                            return
                        }
                        if let item = editingReward {
                            if store.updateReward(item, title: newRewardTitle, cost: cost, note: rewardNote) {
                                clearRewardDraft()
                                store.saveWithFeedback("奖励修改已保存。")
                            }
                        } else if store.canAddMoreRewards(isPro: purchaseManager.hasPremium) {
                            let before = store.rewards.count
                            store.addReward(title: newRewardTitle, cost: cost, note: rewardNote)
                            if store.rewards.count > before {
                                clearRewardDraft()
                                store.saveWithFeedback("新奖励已保存到商城。")
                            }
                        } else {
                            showProRewardLimit = true
                        }
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.aura))
                }

                TextField("奖励备注（选填）", text: $rewardNote)
                    .font(.system(size: 11))
                    .padding(6)
                    .background(palette.void)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                if editingReward != nil {
                    Button("取消编辑") { clearRewardDraft() }
                        .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }

                Text("近期兑换记录")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(palette.quiet)
                    .padding(.top, 4)

                ScrollView {
                    VStack(alignment: .leading, spacing: 5) {
                        if store.redemptions.isEmpty {
                            Text("暂无兑换记录，完成任务赚取积分后即可兑换。")
                                .font(.system(size: 10))
                                .foregroundColor(palette.quiet)
                        } else {
                            ForEach(store.redemptions.prefix(8)) { rec in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rec.rewardTitle)
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(palette.text)
                                    Text("-\(rec.costCoins) 积分")
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundColor(palette.quiet)
                                }
                                .padding(6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(palette.panel)
                                .overlay(alignment: .leading) {
                                    Rectangle().fill(palette.aura).frame(width: 2)
                                }
                            }
                        }
                    }
                }
            }
            .frame(width: 215)
            .padding(.leading, 12)
            .overlay(alignment: .leading) {
                Rectangle().fill(palette.aura.opacity(0.2)).frame(width: 1)
            }
        }
    }

    // MARK: - Shareable Cyber Report ImageRenderer (iOS 16+)

    private func clearRewardDraft() {
        editingReward = nil
        newRewardTitle = ""
        newRewardCost = "100"
        rewardNote = ""
    }

    private var redemptionConfirmation: some View {
        ZStack {
            palette.void.opacity(0.9).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                Text("资源兑换核验 / CONFIRM")
                    .font(.system(size: 11, design: .monospaced)).foregroundColor(palette.pulse)
                Text(confirmShield ? "确认兑换连接稳定器？" : "确认兑换这项现实犒劳？")
                    .font(.system(size: 21, weight: .semibold)).foregroundColor(palette.text)
                let cost = confirmShield ? 100 : (pendingRedemption?.costCoins ?? 0)
                Text(confirmShield ? "漏签时守护连续连接，上限3张。" : (pendingRedemption?.title ?? ""))
                    .font(.system(size: 13)).foregroundColor(palette.text)
                Text("本次扣除 \(cost) 积分 · 当前余额 \(store.profile.coins)")
                    .font(.system(size: 12, design: .monospaced)).foregroundColor(palette.aura)
                HStack(spacing: 14) {
                    Button("取消，保留积分") { pendingRedemption = nil; confirmShield = false }
                        .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                    Button("确认兑换 ↗") {
                        let success: Bool
                        if confirmShield { success = store.buyShield() }
                        else if let item = pendingRedemption,
                                let current = store.rewards.first(where: { $0.id == item.id }), current == item {
                            success = store.redeemReward(item)
                        } else { success = false }
                        if !success { store.postMessage("兑换条件已变化，请检查余额、道具上限或奖励信息后重试。") }
                        pendingRedemption = nil
                        confirmShield = false
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                }
            }
            .padding(24)
            .frame(maxWidth: 540, alignment: .leading)
            .background(palette.panel)
            .overlay(CornerBrackets(aura: palette.aura, pulse: palette.pulse))
            .padding(20)
        }
    }

    private func exportCyberReportImage() {
        guard purchaseManager.hasPremium else { store.openPaywall(from: currentTab == .store ? .store : .hostArchive); return }
        let first = Calendar.current.date(byAdding: .day, value: -(reportDays - 1), to: Date()) ?? Date()
        let firstKey = store.logicalDateKey(for: first)
        let todayKey = store.logicalDateKey()
        let records = store.dailyRecords.filter { $0.dateKey >= firstKey && $0.dateKey < todayKey }
        let tasks = records.reduce(0) { $0 + $1.completedCount } + store.completedDailyCount
        let allClearDays = records.filter(\.isAllClear).count + (store.completedDailyCount == store.dailyMissions.count && !store.dailyMissions.isEmpty ? 1 : 0)
        let card = CyberReportShareCard(profile: store.profile, allClearDays: allClearDays, reportDays: reportDays, completedTasks: tasks, palette: palette)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        if let uiImage = renderer.uiImage {
            shareImageItem = ShareImageWrapper(image: uiImage)
        }
    }
}

private struct FiveAxisRadarChart: View {
    let attributes: [AttributeType: Int]
    let progress: CGFloat
    let palette: CyberPalette

    var body: some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2 + 4)
            let radius = min(size.width, size.height) * 0.36
            let axes = AttributeType.allCases
            let maxVal = max(20.0, Double(attributes.values.max() ?? 20))

            func point(index: Int, scale: Double) -> CGPoint {
                let angle = -Double.pi / 2 + Double(index) * (2 * Double.pi / Double(axes.count))
                return CGPoint(
                    x: center.x + CGFloat(cos(angle) * scale) * radius,
                    y: center.y + CGFloat(sin(angle) * scale) * radius
                )
            }

            // Concentric pentagons
            for ring in [0.33, 0.66, 1.0] {
                var p = Path()
                for i in 0..<axes.count {
                    let pt = point(index: i, scale: ring)
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
                p.closeSubpath()
                ctx.stroke(p, with: .color(palette.aura.opacity(0.22)), lineWidth: 1)
            }

            // Axis lines & labels
            for (i, attr) in axes.enumerated() {
                var line = Path()
                line.move(to: center)
                line.addLine(to: point(index: i, scale: 1.0))
                ctx.stroke(line, with: .color(palette.aura.opacity(0.18)), lineWidth: 1)

                let labelPt = point(index: i, scale: 1.28)
                let resolved = ctx.resolve(Text(attr.rawValue).font(.system(size: 10)).foregroundColor(palette.text))
                ctx.draw(resolved, at: labelPt)
            }

            // Data polygon
            var dataPath = Path()
            for (i, attr) in axes.enumerated() {
                let val = Double(attributes[attr] ?? 0)
                let ratio = max(0.16, val / maxVal) * Double(progress)
                let pt = point(index: i, scale: ratio)
                if i == 0 { dataPath.move(to: pt) } else { dataPath.addLine(to: pt) }
            }
            dataPath.closeSubpath()
            ctx.fill(dataPath, with: .color(palette.aura.opacity(0.24)))
            ctx.stroke(dataPath, with: .color(palette.aura), lineWidth: 1.8)

            // Vertices
            for (i, attr) in axes.enumerated() {
                let val = Double(attributes[attr] ?? 0)
                let ratio = max(0.16, val / maxVal) * Double(progress)
                let pt = point(index: i, scale: ratio)
                let dot = Path(ellipseIn: CGRect(x: pt.x - 3, y: pt.y - 3, width: 6, height: 6))
                ctx.fill(dot, with: .color(palette.pulse))
            }
        }
    }
}

private struct CyberReportShareCard: View {
    let profile: HostProfile
    let allClearDays: Int
    let reportDays: Int
    let completedTasks: Int
    let palette: CyberPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("觉醒系统 / AWAKENING")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.aura)
                Spacer()
                Text("\(reportDays == 7 ? "WEEKLY" : "MONTHLY") REPORT")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(palette.quiet)
            }
            Text("\(profile.codename) · \(profile.activeTitle)")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(palette.text)

            HStack(spacing: 16) {
                VStack(alignment: .leading) {
                    Text("等级").font(.system(size: 10)).foregroundColor(palette.quiet)
                    Text("Lv.\(String(format: "%02d", profile.level))").font(.system(size: 26, weight: .bold, design: .monospaced)).foregroundColor(palette.aura)
                }
                VStack(alignment: .leading) {
                    Text("连续连接").font(.system(size: 10)).foregroundColor(palette.quiet)
                    Text("\(profile.streakDays) 天").font(.system(size: 26, weight: .bold, design: .monospaced)).foregroundColor(palette.text)
                }
                VStack(alignment: .leading) {
                    Text("全勤天数").font(.system(size: 10)).foregroundColor(palette.quiet)
                    Text("\(allClearDays) 天").font(.system(size: 26, weight: .bold, design: .monospaced)).foregroundColor(palette.pulse)
                }
            }

            Text("近 \(reportDays) 天 · 完成 \(completedTasks) 条每日协议")
                .font(.system(size: 12, weight: .semibold)).foregroundColor(palette.aura)
            FiveAxisRadarChart(attributes: profile.attributes, progress: 1.0, palette: palette)
                .frame(width: 240, height: 210)
                .frame(maxWidth: .infinity)

            Text("「每一次现实行动，都在改写你的系统轨迹。」")
                .font(.system(size: 11))
                .foregroundColor(palette.quiet)
        }
        .padding(24)
        .frame(width: 340)
        .background(palette.void)
        .overlay(Rectangle().stroke(palette.aura, lineWidth: 1.5))
    }
}

struct ShareImageWrapper: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
