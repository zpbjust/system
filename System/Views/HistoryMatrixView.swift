import SwiftUI

private enum HistoryDisplayMode: String, CaseIterable, Identifiable {
    case calendar = "月历视图"
    case matrix = "热力矩阵"
    var id: String { rawValue }
}

private struct CalendarCellItem: Identifiable {
    let id: String
    let dayNumber: Int?
    let dateKey: String?
}

struct HistoryMatrixView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager

    @State private var displayMode: HistoryDisplayMode = .calendar
    @State private var selectedDateKey: String = ""
    @State private var displayedMonth: Date = Date()
    @State private var daySpan: Int = 30

    private var palette: CyberPalette { store.palette }

    private let weekdayHeaders = ["一", "二", "三", "四", "五", "六", "日"]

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

    private var monthTitle: String {
        let comps = Calendar.current.dateComponents([.year, .month], from: displayedMonth)
        return "\(comps.year ?? 2026)年 \(String(format: "%02d", comps.month ?? 1))月"
    }

    private var monthCells: [CalendarCellItem] {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: displayedMonth)
        guard let firstOfMonth = cal.date(from: comps),
              let range = cal.range(of: .day, in: .month, for: firstOfMonth) else { return [] }

        // Convert Sunday=1...Saturday=7 to Monday=0...Sunday=6
        let firstWeekday = cal.component(.weekday, from: firstOfMonth)
        let leadingBlanks = (firstWeekday + 5) % 7

        var items: [CalendarCellItem] = (0..<leadingBlanks).map {
            CalendarCellItem(id: "blank-\($0)", dayNumber: nil, dateKey: nil)
        }

        let year = comps.year ?? 2026
        let month = comps.month ?? 1
        for day in range {
            let key = String(format: "%04d-%02d-%02d", year, month, day)
            items.append(CalendarCellItem(id: key, dayNumber: day, dateKey: key))
        }
        return items
    }

    var body: some View {
        ZStack {
            palette.void.opacity(0.96).ignoresSafeArea()

            VStack(spacing: 10) {
                // Header
                HStack {
                    HStack(spacing: 8) {
                        Text(displayMode == .calendar ? "任务完成日历" : "历史连接矩阵")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(3)
                            .foregroundColor(palette.text)
                        Text(displayMode == .calendar ? "MISSION CALENDAR" : "CONNECTION MATRIX")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                    }

                    Spacer()

                    // Mode Switcher
                    HStack(spacing: 5) {
                        ForEach(HistoryDisplayMode.allCases) { mode in
                            let on = displayMode == mode
                            Button(mode.rawValue) {
                                displayMode = mode
                                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                            }
                            .font(.system(size: 10, weight: on ? .bold : .medium))
                            .foregroundColor(on ? palette.buttonInk : palette.text)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(on ? palette.aura : palette.aura.opacity(0.08))
                            .overlay(Rectangle().stroke(palette.aura.opacity(0.4), lineWidth: 1))
                        }
                    }

                    if displayMode == .matrix {
                        HStack(spacing: 5) {
                            spanButton(days: 30, label: "30天", proOnly: false)
                            spanButton(days: 180, label: "半年", proOnly: true)
                            spanButton(days: 365, label: "全年", proOnly: true)
                        }
                    }

                    Button("返回终端") {
                        store.activeOverlay = .none
                    }
                    .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                }
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.aura.opacity(0.3)).frame(height: 1)
                }

                HStack(spacing: 16) {
                    // Left: Monthly Calendar OR Heatmap Matrix
                    VStack(alignment: .leading, spacing: 8) {
                        if displayMode == .calendar {
                            calendarLeftPane
                        } else {
                            matrixLeftPane
                        }

                        HStack(spacing: 14) {
                            legendDot(palette.panelHigh.opacity(0.5), "未连接")
                            legendDot(palette.aura.opacity(0.38), "部分完成")
                            legendDot(palette.aura, "全协议达成")
                            legendDot(palette.pulse.opacity(0.7), "保护卡生效")
                        }
                        .font(.system(size: 10))
                        .foregroundColor(palette.quiet)
                    }
                    .padding(12)
                    .background(palette.panel)
                    .overlay(Rectangle().stroke(palette.aura.opacity(0.24), lineWidth: 1))

                    // Right: Selected Day Detail
                    dayDetailPane
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .onAppear {
            selectedDateKey = store.logicalDateKey()
            displayedMonth = Date()
        }
    }

    // MARK: - Monthly Calendar View

    private var calendarLeftPane: some View {
        VStack(spacing: 7) {
            HStack {
                Button {
                    shiftMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(palette.aura)
                        .frame(width: 26, height: 22)
                        .background(palette.aura.opacity(0.1))
                        .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(CyberSoundButtonStyle())

                Text(monthTitle)
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(palette.text)
                    .padding(.horizontal, 8)

                Button {
                    shiftMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(palette.aura)
                        .frame(width: 26, height: 22)
                        .background(palette.aura.opacity(0.1))
                        .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(CyberSoundButtonStyle())

                Spacer()

                Button("回到今天") {
                    displayedMonth = Date()
                    selectedDateKey = store.logicalDateKey()
                }
                .font(.system(size: 10))
                .foregroundColor(palette.aura)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(palette.aura.opacity(0.08))
                .overlay(Rectangle().stroke(palette.aura.opacity(0.3), lineWidth: 1))
                .buttonStyle(CyberSoundButtonStyle())

                Text("全勤 \(store.dailyRecords.filter(\.isAllClear).count) 天")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(palette.quiet)
                    .padding(.leading, 6)
            }

            // Weekday Header
            let cols = Array(repeating: GridItem(.flexible(), spacing: 5), count: 7)
            LazyVGrid(columns: cols, spacing: 4) {
                ForEach(weekdayHeaders, id: \.self) { w in
                    Text(w)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(palette.quiet)
                        .frame(maxWidth: .infinity)
                }
            }

            // Day Grid
            ScrollView {
                LazyVGrid(columns: cols, spacing: 5) {
                    ForEach(monthCells) { cell in
                        if let day = cell.dayNumber, let key = cell.dateKey {
                            let rec = recordMap[key]
                            let isSelected = selectedDateKey == key
                            let isToday = key == store.logicalDateKey()

                            Button {
                                selectedDateKey = key
                                SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
                            } label: {
                                VStack(spacing: 2) {
                                    Text("\(day)")
                                        .font(.system(size: 11, weight: isToday || isSelected ? .bold : .medium, design: .monospaced))
                                        .foregroundColor(rec?.isAllClear == true ? palette.buttonInk : palette.text)
                                    if let rec = rec, rec.completedCount > 0 || rec.usedShield {
                                        Text(rec.usedShield ? "护" : (rec.isAllClear ? "全" : "\(rec.completedCount)/\(rec.totalDailyCount)"))
                                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                                            .foregroundColor(rec.isAllClear ? palette.buttonInk : (rec.usedShield ? palette.pulse : palette.aura))
                                    } else {
                                        Text(" ")
                                            .font(.system(size: 8))
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(cellColor(for: rec))
                                .overlay(
                                    Rectangle().stroke(
                                        isSelected ? Color.white : (isToday ? palette.aura : (rec?.usedShield == true ? palette.pulse : palette.aura.opacity(0.18))),
                                        lineWidth: isSelected ? 1.8 : (isToday ? 1.3 : 1)
                                    )
                                )
                            }
                            .buttonStyle(CyberSoundButtonStyle())
                        } else {
                            Color.clear.frame(height: 30)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Heatmap Matrix View

    private var matrixLeftPane: some View {
        VStack(alignment: .leading, spacing: 8) {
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
                        .buttonStyle(CyberSoundButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: - Right Selected Day Detail

    private var dayDetailPane: some View {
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
                            Label(t, systemImage: "checkmark")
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

    private func shiftMonth(by delta: Int) {
        if let next = Calendar.current.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = next
            SensoryEngine.shared.tapLight(enabled: store.profile.enableHaptics)
        }
    }

    private func spanButton(days: Int, label: String, proOnly: Bool) -> some View {
        let on = daySpan == days
        return Button(proOnly && !purchaseManager.hasPremium ? "\(label) PRO" : label) {
            if proOnly && !purchaseManager.hasPremium {
                store.openPaywall()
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
