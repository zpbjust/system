import SwiftUI
import WebKit

struct PaywallOverlayView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State private var selectedProductID: String = RCConfiguration.ProductIDs.yearly
    @State private var statusBanner: String?
    @State private var showingPrivacy = false

    private var palette: CyberPalette { store.palette }

    var body: some View {
        ZStack {
            palette.void.opacity(0.97).ignoresSafeArea()

            VStack(spacing: 10) {
                HStack {
                    HStack(spacing: 8) {
                        Text("高阶觉醒")
                            .font(.system(size: 14, weight: .bold))
                            .tracking(3)
                            .foregroundColor(palette.pulse)
                        Text("AWAKENING PRO · 高阶权限")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                    }
                    Spacer()
                    Button("恢复购买") {
                        Task {
                            do {
                                try await purchaseManager.restorePurchases()
                                statusBanner = purchaseManager.hasPremium ? "已恢复高阶觉醒（PRO）权益。" : "未找到可恢复的有效订阅。"
                            } catch {
                                statusBanner = error.localizedDescription
                            }
                        }
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))

                    Button(returnButtonLabel) {
                        store.closePaywall()
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.pulse.opacity(0.35)).frame(height: 1)
                }

                HStack(spacing: 16) {
                    // Left Perks Grid
                    VStack(alignment: .leading, spacing: 10) {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                            perkCard(
                                title: "20 项高阶天赋 & 场景模式",
                                desc: "解锁暴击双倍、Boss 增伤与护盾天赋，及冲刺 / 低电量保连胜模式。",
                                highlight: true, icon: "bolt.shield"
                            )
                            perkCard(
                                title: "Apple 健康核验 & 无限协议",
                                desc: "解除 2 条每日协议与 1 条戒断上限，支持步数、运动与睡眠自动打卡。",
                                highlight: false, icon: "heart.text.square"
                            )
                            perkCard(
                                title: "4 大世界观皮肤 + 11 种声音",
                                desc: "解锁黑金星盘、赤红机甲、矩阵数字雨皮肤，与 11 首专注音乐持续播放。",
                                highlight: false, icon: "sparkles"
                            )
                            perkCard(
                                title: "周报诊断、全年矩阵与 iCloud",
                                desc: "解锁 7 日神经诊断、赛博周报长图、365 天矩阵、iCloud 同步与月度稳定器。",
                                highlight: false, icon: "chart.bar.xaxis"
                            )
                        }

                        if let statusBanner = statusBanner {
                            Text(statusBanner)
                                .font(.system(size: 10))
                                .foregroundColor(palette.aura)
                                .lineLimit(2)
                        }

                        Spacer(minLength: 0)

                        HStack(spacing: 14) {
                            Button("隐私政策") { showingPrivacy = true }
                            if let terms = URL(string: RCConfiguration.termsOfServiceURL) {
                                Link("服务条款 (EULA)", destination: terms)
                            }
                        }
                        .font(.system(size: 10))
                        .foregroundColor(palette.quiet)
                    }

                    // Right Plans
                    VStack(spacing: 8) {
                        Text(purchaseManager.hasPremium ? "PRO 权限已激活" : "SELECT PLAN // 选择方案")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(palette.pulse)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        ForEach(purchaseManager.plans) { plan in
                            let selected = selectedProductID == plan.id
                            Button {
                                selectedProductID = plan.id
                                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(plan.title)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(palette.text)
                                            if let badge = plan.badge {
                                                Text(badge)
                                                    .font(.system(size: 9, weight: .bold))
                                                    .foregroundColor(palette.buttonInk)
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 2)
                                                    .background(palette.pulse)
                                            }
                                        }
                                        Text(plan.subtitle)
                                            .font(.system(size: 10))
                                            .foregroundColor(palette.quiet)
                                    }
                                    Spacer()
                                    Text(plan.priceDisplay)
                                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                                        .foregroundColor(palette.text)
                                }
                                .padding(10)
                                .background(selected ? palette.pulse.opacity(0.18) : palette.panel)
                                .overlay(Rectangle().stroke(selected ? palette.pulse : palette.aura.opacity(0.28), lineWidth: selected ? 1.5 : 1))
                            }
                            .buttonStyle(CyberSoundButtonStyle())
                        }

                        Text(selectedProductID == RCConfiguration.ProductIDs.lifetime ? "终身方案为一次性购买，不自动续费。" : "订阅将自动续期；可在 Apple 订阅设置中取消。价格以 App Store 确认页为准。")
                            .font(.system(size: 9)).foregroundColor(palette.quiet).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)

                        Button(purchaseManager.hasPremium ? "已解锁 AWAKENING PRO" : (purchaseManager.isPurchasing ? "正在连接 App Store…" : "立即解锁 AWAKENING PRO ↗")) {
                            guard !purchaseManager.hasPremium else { return }
                            Task {
                                do {
                                    try await purchaseManager.purchase(productID: selectedProductID)
                                    SensoryEngine.shared.triggerLevelUpHaptic(enabled: store.profile.enableHaptics)
                                    SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: store.profile.enableSFX)
                                    store.postMessage("叮——高阶觉醒（AWAKENING PRO）权限已激活。")
                                    store.closePaywall()
                                } catch {
                                    statusBanner = error.localizedDescription
                                }
                            }
                        }
                        .disabled(purchaseManager.isPurchasing || purchaseManager.isRestoring)
                        .buttonStyle(CyberPrimaryButtonStyle(fill: palette.pulse, ink: Color(hex: 0x14031C)))
                        .frame(maxWidth: .infinity)
                    }
                    .frame(width: 265)
                    .padding(.leading, 14)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(palette.aura.opacity(0.2)).frame(width: 1)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .task { await purchaseManager.loadProducts() }
        .overlay {
            if showingPrivacy {
                PrivacyPolicyOverlay(palette: palette) { showingPrivacy = false }
            }
        }
    }

    private var returnButtonLabel: String {
        switch store.paywallReturnOverlay {
        case .settings: return "返回设置"
        case .protocols: return "返回协议管理"
        case .hostArchive: return "返回档案"
        case .store: return "返回商城"
        case .history: return "返回日历"
        case .commandCenter: return "返回作战中心"
        default: return "返回终端"
        }
    }

    private func perkCard(title: String, desc: String, highlight: Bool, icon: String = "sparkles") -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(palette.text)
            Text(desc)
                .font(.system(size: 10))
                .foregroundColor(palette.quiet)
                .lineSpacing(2)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(highlight ? palette.pulse.opacity(0.12) : palette.panel)
        .overlay(Rectangle().stroke(highlight ? palette.pulse.opacity(0.55) : palette.aura.opacity(0.24), lineWidth: 1))
    }
}

/// Packaged with the app so the data explanation remains available offline.
struct PrivacyPolicyOverlay: View {
    let palette: CyberPalette
    let dismiss: () -> Void

    var body: some View {
        ZStack {
            palette.void.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("隐私政策与数据说明")
                        .font(.system(size: 16, weight: .semibold)).foregroundColor(palette.text)
                    Spacer()
                    Button("返回会员页面", action: dismiss)
                        .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }
                if let url = Bundle.main.url(forResource: "awakening_privacy_policy_chinese", withExtension: "html", subdirectory: "Legal") {
                    OfflinePolicyWebView(url: url)
                } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("更新日期：2026年12月6日 · 本说明随应用提供，离线可读。")
                            .font(.system(size: 11)).foregroundColor(palette.aura)
                        ForEach(PrivacyPolicy.sections, id: \.title) { section in
                            VStack(alignment: .leading, spacing: 7) {
                                Text(section.title).font(.system(size: 14, weight: .semibold)).foregroundColor(palette.text)
                                Text(section.body).font(.system(size: 12)).foregroundColor(palette.quiet).lineSpacing(4)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                }
            }
            .padding(24)
        }
    }
}

enum PrivacyPolicy {
    struct Section { let title: String; let body: String }
    static let sections: [Section] = [
        Section(title: "1. 你在应用中保存的数据", body: "应用保存你填写的宿主代号、协议、完成备注、奖励、兑换记录、等级、属性与偏好设置，用于打卡、成长统计、历史复盘和恢复档案。基础功能无需注册应用账号。请避免在自由文本中填写身份证件、密码等敏感信息。"),
        Section(title: "2. 本地存储与 iCloud", body: "档案优先保存在本机的 CoreData 和本地回退存储中。在 PRO 权益有效、设备具备有效 iCloud 身份及应用同步权限时，应用会尝试通过 Apple CloudKit 同步档案；同步受系统账号、网络与权限影响。iCloud 数据由 Apple 提供存储服务。"),
        Section(title: "3. 购买与权益", body: "交易由 Apple 处理，应用通过 RevenueCat 核验商品与会员权益。该服务可能处理交易标识、匿名应用用户标识和权益状态；应用不会读取银行卡号或支付密码。购买和恢复需要联网，订阅可在 Apple 账户中管理。"),
        Section(title: "4. 提醒、语音与小组件", body: "提醒仅在获得系统通知许可后发送，可在应用和系统设置关闭。系统语音使用设备语音能力；Siri 和快捷指令受 Apple 的系统权限管理。小组件通过 App Group 读取精简的宿主等级、任务标题及今日进度。"),
        Section(title: "5. 备份与主动分享", body: "复制 JSON 或主动分享战报时，内容可能包含代号、协议、备注及成长数据。导入备份会替换当前档案，请只导入自己信任的备份。分享到其他应用后的数据由所选应用处理。"),
        Section(title: "6. 管理数据", body: "你可以在应用中修改或删除协议、奖励，导出备份并调整感官和提醒设置。卸载应用会移除本机应用容器；iCloud 中的数据和设备备份需另行在系统的 iCloud 存储管理中处理。真实订阅的取消和支付信息管理由 Apple 的订阅设置提供。")
    ]
}

private struct OfflinePolicyWebView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false; web.backgroundColor = .clear
        web.navigationDelegate = context.coordinator
        web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        return web
    }
    func updateUIView(_ web: WKWebView, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(root: url.deletingLastPathComponent()) }
    final class Coordinator: NSObject, WKNavigationDelegate {
        let root: URL
        init(root: URL) { self.root = root }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let target = action.request.url else { decisionHandler(.cancel); return }
            if target.isFileURL && target.standardizedFileURL.path.hasPrefix(root.standardizedFileURL.path + "/") { decisionHandler(.allow); return }
            if action.navigationType == .linkActivated && ["https", "mailto"].contains(target.scheme ?? "") { UIApplication.shared.open(target) }
            decisionHandler(.cancel)
        }
    }
}
