import SwiftUI

struct HistoryMatrixView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State private var selectedDateKey: String = ""
    @State private var daySpan: Int = 30

    private var palette: CyberPalette { store.palette }

    private var dateKeys: [String] {
        let cal = Calendar.current
        let today = Date()
        return (0..<(purchaseManager.hasPremium ? daySpan : min(30, daySpan))).reversed().map { offset in
            let d = cal.date(byAdding: .day, value: -offset, to: today) ?? today
            return store.logicalDateKey(for: d)
        }
    }

    private var recordMap: [String: DailyRecord] {
        Dictionary(store.dailyRecords.map { ($0.dateKey, $0) }, uniquingKeysWith: { _, newer in newer })
    }

    var body: some View {
        ZStack {
            palette.void.opacity(0.96).ignoresSafeArea()

            VStack(spacing: 10) {
                HStack {
                    HStack(spacing: 8) {
                        Text("历史连接矩阵")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(3)
                            .foregroundColor(palette.text)
                        Text("CONNECTION MATRIX")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        spanButton(days: 30, label: "近 30 天", proOnly: false)
                        spanButton(days: 180, label: "半年矩阵", proOnly: true)
                        spanButton(days: 365, label: "全年矩阵", proOnly: true)
                    }

                    Button("返回终端 ✕") {
                        store.activeOverlay = .none
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.aura.opacity(0.3)).frame(height: 1)
                }

                HStack(spacing: 16) {
                    // Left Heatmap
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("点击任意方格回看当日协议档案")
                                .font(.system(size: 11))
                                .foregroundColor(palette.quiet)
                            Spacer()
                            Text("全协议达成 \(store.dailyRecords.filter(\.isAllClear).count) 天")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(palette.aura)
                        }

                        ScrollView {
                            let cols = Array(repeating: GridItem(.flexible(), spacing: 5), count: 15)
                            LazyVGrid(columns: cols, spacing: 5) {
                                ForEach(dateKeys, id: \.self) { key in
                                    let rec = recordMap[key]
                                    let selected = selectedDateKey == key
                                    Button {
                                        selectedDateKey = key
                                        SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                                    } label: {
                                        Rectangle()
                                            .fill(cellColor(for: rec))
                                            .aspectRatio(1, contentMode: .fit)
                                            .overlay(
                                                Rectangle().stroke(
                                                    selected ? Color.white : (rec?.usedShield == true ? palette.pulse : palette.aura.opacity(0.18)),
                                                    lineWidth: selected ? 1.8 : 1
                                                )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        HStack(spacing: 14) {
                            legendDot(palette.panelHigh.opacity(0.5), "未连接")
                            legendDot(palette.aura.opacity(0.38), "维持连接")
                            legendDot(palette.aura, "全协议达成")
                            legendDot(palette.pulse.opacity(0.7), "保护卡生效")
                        }
                        .font(.system(size: 10))
                        .foregroundColor(palette.quiet)
                    }
                    .padding(12)
                    .background(palette.panel)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))

                    // Right Day Detail
                    VStack(alignment: .leading, spacing: 8) {
                        let rec = recordMap[selectedDateKey]
                        Text(selectedDateKey == store.logicalDateKey() ? "今日档案（实时）" : selectedDateKey)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.aura)

                        if let rec = rec {
                            Text(rec.isAllClear ? "状态：全协议达成" : (rec.usedShield ? "状态：连接稳定器生效" : "状态：维持连接 (\(rec.completedCount)/\(rec.totalDailyCount))"))
                                .font(.system(size: 11))
                                .foregroundColor(palette.text)

                            Text("获得 +\(rec.earnedExp) EXP · +\(rec.earnedCoins) 积分")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(palette.quiet)

                            ScrollView {
                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(rec.completedTitles, id: \.self) { t in
                                        Text("✓ \(t)")
                                            .font(.system(size: 11))
                                            .foregroundColor(palette.text)
                                            .padding(7)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(palette.panelHigh.opacity(0.6))
                                            .overlay(alignment: .leading) {
                                                Rectangle().fill(palette.aura).frame(width: 2)
                                            }
                                    }
                                    ForEach(rec.notes, id: \.self) { n in
                                        Text("备注：\(n)")
                                            .font(.system(size: 10))
                                            .foregroundColor(palette.quiet)
                                    }
                                }
                            }
                        } else {
                            Text("当日暂无已结算任务记录。")
                                .font(.system(size: 11))
                                .foregroundColor(palette.quiet)
                            Spacer()
                        }
                    }
                    .padding(12)
                    .frame(width: 240, alignment: .topLeading)
                    .frame(maxHeight: .infinity, alignment: .topLeading)
                    .background(palette.panel)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .onAppear {
            selectedDateKey = store.logicalDateKey()
        }
    }

    private func spanButton(days: Int, label: String, proOnly: Bool) -> some View {
        let on = daySpan == days
        return Button(proOnly && !purchaseManager.hasPremium ? "\(label) PRO" : label) {
            if proOnly && !purchaseManager.hasPremium {
                store.activeOverlay = .vip
            } else {
                daySpan = days
            }
        }
        .font(.system(size: 10, weight: on ? .bold : .regular))
        .foregroundColor(on ? palette.buttonInk : palette.text)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(on ? palette.aura : palette.aura.opacity(0.08))
        .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
    }

    private func cellColor(for rec: DailyRecord?) -> Color {
        guard let rec = rec else { return palette.panelHigh.opacity(0.35) }
        if rec.usedShield { return palette.pulse.opacity(0.45) }
        if rec.isAllClear { return palette.aura }
        if rec.completedCount > 0 { return palette.aura.opacity(0.38) }
        return palette.panelHigh.opacity(0.35)
    }

    private func legendDot(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 4) {
            Rectangle().fill(color).frame(width: 10, height: 10)
            Text(label)
        }
    }
}
