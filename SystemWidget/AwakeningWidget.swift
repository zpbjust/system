import SwiftUI
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

/// Embedded WidgetKit extension sharing the host's App Group summary.
struct AwakeningWidgetSnapshot: Codable {
    var hasProAccess: Bool? = nil
    var themeID: String? = nil
    var codename: String
    var level: Int
    var rankTitle: String
    var streakDays: Int
    var doneCount: Int
    var totalCount: Int
    var pendingTitles: [String]
    var updatedAt: Date
}

struct AwakeningEntry: TimelineEntry {
    let date: Date
    let snapshot: AwakeningWidgetSnapshot
}

struct AwakeningProvider: TimelineProvider {
    private let groupID = "group.com.zpbjust.system"
    private let key = "awakening.widget.snapshot"

    func placeholder(in context: Context) -> AwakeningEntry {
        AwakeningEntry(date: Date(), snapshot: sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (AwakeningEntry) -> Void) {
        completion(AwakeningEntry(date: Date(), snapshot: load() ?? sample))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AwakeningEntry>) -> Void) {
        let entry = AwakeningEntry(date: Date(), snapshot: load() ?? sample)
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func load() -> AwakeningWidgetSnapshot? {
        guard let defaults = UserDefaults(suiteName: groupID),
              let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(AwakeningWidgetSnapshot.self, from: data)
    }

    private var sample: AwakeningWidgetSnapshot {
        AwakeningWidgetSnapshot(
            codename: "宿主 0001",
            level: 2,
            rankTitle: "行动者",
            streakDays: 7,
            doneCount: 1,
            totalCount: 3,
            pendingTitles: ["阅读 20 分钟", "运动 30 分钟"],
            updatedAt: Date()
        )
    }
}

struct AwakeningWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: AwakeningEntry

    private var accent: Color {
        guard entry.snapshot.hasProAccess == true else { return Color(red: 0.31, green: 0.92, blue: 1) }
        switch entry.snapshot.themeID {
        case "violet": return Color(red: 0.82, green: 0.48, blue: 1)
        case "amber": return Color(red: 1, green: 0.72, blue: 0.24)
        case "emerald": return Color(red: 0.26, green: 1, blue: 0.7)
        default: return Color(red: 0.31, green: 0.92, blue: 1)
        }
    }

    var body: some View {
        switch family {
        case .systemLarge:
            VStack(alignment: .leading, spacing: 14) {
                Text("AWAKENING / HOST TERMINAL").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(accent)
                if entry.snapshot.hasProAccess == true {
                    HStack {
                        Text("Lv.\(String(format: "%02d", entry.snapshot.level))").font(.system(size: 34, weight: .light, design: .monospaced))
                        Spacer()
                        Text("\(entry.snapshot.doneCount)/\(entry.snapshot.totalCount)").font(.system(size: 30, weight: .semibold, design: .monospaced)).foregroundColor(accent)
                    }
                    ProgressView(value: Double(entry.snapshot.doneCount), total: Double(max(1,entry.snapshot.totalCount))).tint(accent)
                    ForEach(Array(entry.snapshot.pendingTitles.prefix(6).enumerated()), id: \.offset) { _, title in
                        Text("◇ \(title)").font(.system(size: 14)).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Text("\(entry.snapshot.rankTitle) · 连续连接 \(entry.snapshot.streakDays) 天").font(.system(size: 11)).foregroundColor(.white.opacity(0.7))
                } else {
                    Spacer()
                    Text("高阶宿主终端").font(.system(size: 26, weight: .semibold))
                    Text("PRO 解锁完整任务矩阵与主题。轻点返回觉醒查看权限。").font(.system(size: 14)).foregroundColor(.white.opacity(0.65))
                    Spacer()
                }
            }.padding(20).foregroundColor(.white).background(Color(red:0.02,green:0.04,blue:0.08))
                .widgetURL(URL(string: entry.snapshot.hasProAccess == true ? "awakening://terminal" : "awakening://vip"))
        case .systemSmall:
            VStack(alignment: .leading, spacing: 8) {
                Text("AWAKENING").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundColor(accent)
                Text("Lv.\(String(format: "%02d", entry.snapshot.level))").font(.system(size: 30, weight: .light, design: .monospaced)).foregroundColor(.white)
                Text("今日 \(entry.snapshot.doneCount)/\(entry.snapshot.totalCount) · \(entry.snapshot.streakDays) 天").font(.system(size: 11)).foregroundColor(accent)
                ProgressView(value: Double(entry.snapshot.doneCount), total: Double(max(1,entry.snapshot.totalCount))).tint(accent)
            }.padding(14).background(Color(red:0.02,green:0.04,blue:0.08))

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("觉醒 · Lv.\(String(format: "%02d", entry.snapshot.level))")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                Text("今日协议 \(entry.snapshot.doneCount)/\(entry.snapshot.totalCount) · 连胜 \(entry.snapshot.streakDays)天")
                    .font(.system(size: 10))
            }
        default:
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("AWAKENING")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(accent)
                    Text("Lv.\(String(format: "%02d", entry.snapshot.level))")
                        .font(.system(size: 28, weight: .light, design: .monospaced))
                        .foregroundColor(.white)
                    Text("\(entry.snapshot.rankTitle) · \(entry.snapshot.streakDays)天")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.7))
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("今日协议 \(entry.snapshot.doneCount) / \(entry.snapshot.totalCount)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(accent)
                    if entry.snapshot.pendingTitles.isEmpty {
                        Text("全部协议已达成")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                    } else {
                        ForEach(entry.snapshot.pendingTitles.prefix(3), id: \.self) { t in
                            Text("◇ \(t)")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.9))
                                .lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 0.02, green: 0.04, blue: 0.08))
        }
    }
}

struct AwakeningWidget: Widget {
    let kind = "AwakeningWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AwakeningProvider()) { entry in
            if #available(iOSApplicationExtension 17.0, *) {
                AwakeningWidgetView(entry: entry)
                    .containerBackground(Color(red: 0.02, green: 0.04, blue: 0.08), for: .widget)
            } else {
                AwakeningWidgetView(entry: entry)
            }
        }
        .configurationDisplayName("觉醒终端")
        .description("实时查看宿主等级、连胜与今日待执行协议。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

#if canImport(ActivityKit)
@available(iOS 16.1, *)
struct AwakeningFocusLiveActivity: Widget {
    private func colorFromHex(_ hex: UInt32) -> Color {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AwakeningFocusAttributes.self) { context in
            let accent = colorFromHex(context.state.themeHex)
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("AWAKENING // \(context.attributes.isFreeFocus ? "FREE FLOW" : "PROTOCOL")")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(accent)
                    Text(context.state.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(context.state.subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.68))
                }
                Spacer()
                if context.state.isPaused {
                    Text(String(format: "%02d:%02d", context.state.remainingSeconds / 60, context.state.remainingSeconds % 60))
                        .font(.system(size: 26, weight: .light, design: .monospaced))
                        .foregroundColor(accent)
                } else {
                    Text(timerInterval: Date()...max(Date(), context.state.endDate), countsDown: true)
                        .font(.system(size: 26, weight: .light, design: .monospaced))
                        .foregroundColor(accent)
                        .multilineTextAlignment(.trailing)
                }
            }
            .padding(16)
            .activityBackgroundTint(Color(red: 0.02, green: 0.05, blue: 0.10))
            .activitySystemActionForegroundColor(accent)
        } dynamicIsland: { context in
            let accent = colorFromHex(context.state.themeHex)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text("AWAKENING")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(accent)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.isPaused {
                        Text("已暂停")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.white.opacity(0.7))
                    } else {
                        Text(timerInterval: Date()...max(Date(), context.state.endDate), countsDown: true)
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundColor(accent)
                            .frame(width: 64)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(context.state.title)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Spacer()
                        Text(context.state.subtitle)
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.65))
                    }
                    .padding(.top, 2)
                }
            } compactLeading: {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 11))
                    .foregroundColor(accent)
            } compactTrailing: {
                if context.state.isPaused {
                    Text("⏸")
                        .font(.system(size: 11))
                } else {
                    Text(timerInterval: Date()...max(Date(), context.state.endDate), countsDown: true)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(accent)
                        .frame(width: 44)
                }
            } minimal: {
                Image(systemName: "timer")
                    .font(.system(size: 11))
                    .foregroundColor(accent)
            }
        }
    }
}
#endif

@main
struct SystemWidgetBundle: WidgetBundle {
    var body: some Widget {
        AwakeningWidget()
        #if canImport(ActivityKit)
        if #available(iOS 16.1, *) {
            AwakeningFocusLiveActivity()
        }
        #endif
    }
}
