import SwiftUI

struct PaywallOverlayView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State private var selectedProductID: String = RCConfiguration.ProductIDs.yearly
    @State private var statusBanner: String?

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
                        Text("AWAKENING PRO · REVENUECAT")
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

                    Button("返回终端 ✕") {
                        store.activeOverlay = .none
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
                                title: "🎙️ 精品系统声线与人格",
                                desc: "解锁高冷御姐 AI、热血伙伴、毒舌督促官等多套系统人格播报。",
                                highlight: true
                            )
                            perkCard(
                                title: "♾️ 无限协议与现实犒劳",
                                desc: "解除免费版 4 条每日协议与 4 条现实犒劳上限，自由构建成长系统。",
                                highlight: false
                            )
                            perkCard(
                                title: "🎨 4 套全息终端配色",
                                desc: "解锁暗紫脉冲、琥珀金核、翡翠矩阵主题，随时切换视觉氛围。",
                                highlight: false
                            )
                            perkCard(
                                title: "☁️ 半年矩阵与 iCloud 护航",
                                desc: "解锁长周期连接热力图、赛博战报分享与跨设备自动同步。",
                                highlight: false
                            )
                        }

                        HStack(spacing: 10) {
                            Button("▶ 试听 PRO 系统语音") {
                                SensoryEngine.shared.playSciFiDing(frequency: 988, enabled: store.profile.enableSFX)
                                SensoryEngine.shared.speak("叮——检测到高阶权限信号。欢迎接入觉醒系统专业版，宿主。", persona: .royal, enabled: true)
                            }
                            .buttonStyle(CyberGhostButtonStyle(border: palette.pulse, text: palette.text))

                            if let statusBanner = statusBanner {
                                Text(statusBanner)
                                    .font(.system(size: 10))
                                    .foregroundColor(palette.aura)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }

                        Spacer(minLength: 0)

                        HStack(spacing: 14) {
                            if let privacy = URL(string: RCConfiguration.privacyPolicyURL) {
                                Link("隐私政策", destination: privacy)
                            }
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
                            .buttonStyle(.plain)
                        }

                        Spacer(minLength: 4)

                        Button(purchaseManager.hasPremium ? "已解锁 AWAKENING PRO ✓" : (purchaseManager.isPurchasing ? "正在连接 App Store…" : "立即解锁 AWAKENING PRO ↗")) {
                            guard !purchaseManager.hasPremium else { return }
                            Task {
                                do {
                                    try await purchaseManager.purchase(productID: selectedProductID)
                                    SensoryEngine.shared.triggerLevelUpHaptic(enabled: store.profile.enableHaptics)
                                    SensoryEngine.shared.playSciFiDing(frequency: 1046, enabled: store.profile.enableSFX)
                                    store.postMessage("叮——高阶觉醒（AWAKENING PRO）权限已激活。")
                                    store.activeOverlay = .none
                                } catch {
                                    statusBanner = error.localizedDescription
                                }
                            }
                        }
                        .disabled(purchaseManager.isPurchasing)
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
    }

    private func perkCard(title: String, desc: String, highlight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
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
