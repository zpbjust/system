import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum CyberThemeID: String, CaseIterable, Codable, Identifiable {
    case cyan = "cyan"
    case violet = "violet"
    case amber = "amber"
    case emerald = "emerald"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cyan: return "全息青蓝"
        case .violet: return "暗影神谕"
        case .amber: return "赤红战术"
        case .emerald: return "矩阵终端"
        }
    }

    var shortTag: String {
        switch self {
        case .cyan: return "透视网格"
        case .violet: return "黑金星盘"
        case .amber: return "机甲雷达"
        case .emerald: return "数字雨"
        }
    }

    var isProOnly: Bool { self != .cyan }

    var titleFontDesign: Font.Design {
        switch self {
        case .cyan: return .default
        case .violet: return .serif
        case .amber: return .default
        case .emerald: return .monospaced
        }
    }

    var palette: CyberPalette {
        switch self {
        case .cyan:
            return CyberPalette(
                id: .cyan,
                void: Color(hex: 0x040A14),
                panel: Color(hex: 0x071523),
                panelHigh: Color(hex: 0x0B2638),
                text: Color(hex: 0xE4FAFF),
                quiet: Color(hex: 0x8EAEBD),
                aura: Color(hex: 0x50EAFF),
                pulse: Color(hex: 0xE284FF),
                wire: Color(hex: 0x234657),
                buttonInk: Color(hex: 0x021118)
            )
        case .violet:
            // 暗影神谕：深黑曜石 + 鎏金神谕 + 暗紫星光
            return CyberPalette(
                id: .violet,
                void: Color(hex: 0x07050C),
                panel: Color(hex: 0x120D1A),
                panelHigh: Color(hex: 0x1F162D),
                text: Color(hex: 0xFFF7E6),
                quiet: Color(hex: 0xB3A0C2),
                aura: Color(hex: 0xF5C451),
                pulse: Color(hex: 0xC47AFF),
                wire: Color(hex: 0x45355C),
                buttonInk: Color(hex: 0x160E03)
            )
        case .amber:
            // 赤红战术：EVA / 战损机甲高对比红黑 HUD
            return CyberPalette(
                id: .amber,
                void: Color(hex: 0x0C0405),
                panel: Color(hex: 0x19090B),
                panelHigh: Color(hex: 0x2C1014),
                text: Color(hex: 0xFFF0F0),
                quiet: Color(hex: 0xBA8E92),
                aura: Color(hex: 0xFF4757),
                pulse: Color(hex: 0xFFA502),
                wire: Color(hex: 0x572229),
                buttonInk: Color(hex: 0x1C0305)
            )
        case .emerald:
            // 矩阵终端：纯黑 OLED + 黑客帝国数字雨荧光绿
            return CyberPalette(
                id: .emerald,
                void: Color(hex: 0x020804),
                panel: Color(hex: 0x05140A),
                panelHigh: Color(hex: 0x0A2614),
                text: Color(hex: 0xDEFFE8),
                quiet: Color(hex: 0x73B088),
                aura: Color(hex: 0x39FF7E),
                pulse: Color(hex: 0x50EAFF),
                wire: Color(hex: 0x194A2A),
                buttonInk: Color(hex: 0x021408)
            )
        }
    }
}

struct CyberPalette {
    let id: CyberThemeID
    let void: Color
    let panel: Color
    let panelHigh: Color
    let text: Color
    let quiet: Color
    let aura: Color
    let pulse: Color
    let wire: Color
    let buttonInk: Color
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

struct ChamferedShape: Shape {
    var cut: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let c = min(cut, rect.height / 2, rect.width / 2)
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - c, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + c))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + c, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - c))
        path.closeSubpath()
        return path
    }
}

struct CyberPrimaryButtonStyle: ButtonStyle {
    var fill: Color
    var ink: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold))
            .tracking(1.6)
            .foregroundColor(ink)
            .padding(.horizontal, 20)
            .frame(minHeight: 40)
            .background(
                ChamferedShape(cut: 10)
                    .fill(
                        LinearGradient(
                            colors: [fill.opacity(1.0), fill.opacity(0.84)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: fill.opacity(0.32), radius: 10, x: 0, y: 0)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed { SensoryEngine.shared.playButtonClick() }
            }
    }
}

struct CyberGhostButtonStyle: ButtonStyle {
    var border: Color
    var text: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .tracking(1.2)
            .foregroundColor(text)
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .background(border.opacity(configuration.isPressed ? 0.22 : 0.08))
            .overlay(Rectangle().stroke(border.opacity(0.45), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed { SensoryEngine.shared.playButtonClick() }
            }
    }
}

struct CyberSoundButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.82 : 1.0)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed { SensoryEngine.shared.playButtonClick() }
            }
    }
}

struct CyberTimePickerOverlay: View {
    let title: String
    let subtitle: String
    let hourRange: ClosedRange<Int>
    let showMinutes: Bool
    let presets: [(Int, Int)]
    let palette: CyberPalette
    @Binding var hour: Int
    @Binding var minute: Int
    let onConfirm: () -> Void
    let onCancel: () -> Void

    private let minuteOptions: [Int] = stride(from: 0, through: 55, by: 5).map { $0 }

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()
                .onTapGesture { onCancel() }

            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(2)
                            .foregroundColor(palette.text)
                        Text(subtitle)
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(palette.quiet)
                    }
                    Spacer()
                    Text(String(format: "%02d:%02d", hour, showMinutes ? minute : 0))
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundColor(palette.aura)
                }

                if !presets.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(Array(presets.enumerated()), id: \.offset) { _, p in
                            let on = hour == p.0 && (!showMinutes || minute == p.1)
                            Button(String(format: "%02d:%02d", p.0, p.1)) {
                                hour = p.0
                                if showMinutes { minute = p.1 }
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

                HStack(spacing: 0) {
                    Picker("小时", selection: $hour) {
                        ForEach(Array(hourRange), id: \.self) { h in
                            Text(String(format: "%02d 时", h))
                                .font(.system(size: 16, weight: .medium, design: .monospaced))
                                .foregroundColor(palette.text)
                                .tag(h)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: showMinutes ? 115 : 160, height: 112)
                    .clipped()

                    if showMinutes {
                        Text(":")
                            .font(.system(size: 20, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.aura)
                            .padding(.horizontal, 4)

                        Picker("分钟", selection: $minute) {
                            ForEach(minuteOptions, id: \.self) { m in
                                Text(String(format: "%02d 分", m))
                                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                                    .foregroundColor(palette.text)
                                    .tag(m)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(width: 115, height: 112)
                        .clipped()
                    }
                }
                .background(palette.void.opacity(0.85))
                .overlay(Rectangle().stroke(palette.aura.opacity(0.28), lineWidth: 1))

                HStack(spacing: 10) {
                    Button("取消") { onCancel() }
                        .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                    Spacer()
                    Button("确认时间 ↗") { onConfirm() }
                        .buttonStyle(CyberPrimaryButtonStyle(fill: palette.aura, ink: palette.buttonInk))
                }
            }
            .padding(16)
            .frame(width: 310)
            .background(palette.panel)
            .overlay(CornerBrackets(aura: palette.aura, pulse: palette.pulse))
            .overlay(Rectangle().stroke(palette.aura.opacity(0.35), lineWidth: 1))
            .shadow(color: palette.aura.opacity(0.25), radius: 22)
        }
        .preferredColorScheme(.dark)
    }
}

struct CyberAlertOverlay: View {
    let badge: String
    let title: String
    let message: String
    let primaryTitle: String
    let cancelTitle: String
    let palette: CyberPalette
    var accent: Color? = nil
    var systemImage: String? = nil
    let onPrimary: () -> Void
    let onCancel: () -> Void

    var body: some View {
        let highlight = accent ?? palette.pulse
        ZStack {
            Color.black.opacity(0.74)
                .ignoresSafeArea()
                .onTapGesture { onCancel() }

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    if let systemImage = systemImage {
                        Image(systemName: systemImage).foregroundColor(highlight)
                    }
                    Text(badge)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                        .foregroundColor(highlight)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(highlight.opacity(0.14))
                        .overlay(Rectangle().stroke(highlight.opacity(0.55), lineWidth: 1))
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .tracking(1.2)
                        .foregroundColor(palette.text)

                    Text(message)
                        .font(.system(size: 11))
                        .foregroundColor(palette.text.opacity(0.78))
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Rectangle()
                    .fill(palette.aura.opacity(0.2))
                    .frame(height: 1)

                HStack(spacing: 10) {
                    if !cancelTitle.isEmpty {
                        Button(cancelTitle) { onCancel() }
                            .buttonStyle(CyberGhostButtonStyle(border: palette.aura, text: palette.text))
                    }
                    Spacer()
                    Button(primaryTitle) { onPrimary() }
                        .buttonStyle(CyberPrimaryButtonStyle(fill: highlight, ink: palette.buttonInk))
                }
            }
            .padding(18)
            .frame(width: 340)
            .background(palette.panel)
            .overlay(CornerBrackets(aura: palette.aura, pulse: highlight))
            .overlay(Rectangle().stroke(highlight.opacity(0.42), lineWidth: 1))
            .shadow(color: highlight.opacity(0.28), radius: 24)
        }
        .preferredColorScheme(.dark)
    }
}

struct CornerBrackets: View {
    var aura: Color
    var pulse: Color

    var body: some View {
        GeometryReader { geo in
            let len: CGFloat = 12
            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: 0, y: len))
                    p.addLine(to: .zero)
                    p.addLine(to: CGPoint(x: len, y: 0))
                    p.move(to: CGPoint(x: 0, y: geo.size.height - len))
                    p.addLine(to: CGPoint(x: 0, y: geo.size.height))
                    p.addLine(to: CGPoint(x: len, y: geo.size.height))
                    p.move(to: CGPoint(x: geo.size.width - len, y: geo.size.height))
                    p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                    p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height - len))
                }
                .stroke(aura, lineWidth: 1.5)
                .shadow(color: aura.opacity(0.6), radius: 3)

                Path { p in
                    p.move(to: CGPoint(x: geo.size.width - len, y: 0))
                    p.addLine(to: CGPoint(x: geo.size.width, y: 0))
                    p.addLine(to: CGPoint(x: geo.size.width, y: len))
                }
                .stroke(pulse, lineWidth: 1.5)
                .shadow(color: pulse.opacity(0.6), radius: 3)
            }
        }
        .allowsHitTesting(false)
    }
}

struct CyberBackdrop: View {
    let palette: CyberPalette
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    var body: some View {
        ZStack {
            palette.void.ignoresSafeArea()

            RadialGradient(
                colors: [palette.panelHigh.opacity(0.62), .clear],
                center: UnitPoint(x: 0.56, y: 0.38),
                startRadius: 20,
                endRadius: 430
            )
            .ignoresSafeArea()

            if systemReduceMotion {
                staticBackdrop(for: palette.id)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    animatedBackdrop(for: palette.id, time: t)
                }
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func staticBackdrop(for id: CyberThemeID) -> some View {
        animatedBackdrop(for: id, time: 0)
    }

    @ViewBuilder
    private func animatedBackdrop(for id: CyberThemeID, time: TimeInterval) -> some View {
        switch id {
        case .cyan:
            // 1. 全息青蓝：经典赛博透视电子网格
            Canvas { ctx, size in
                var axis = Path()
                axis.move(to: CGPoint(x: size.width * 0.5, y: 0))
                axis.addLine(to: CGPoint(x: size.width * 0.5, y: size.height))
                ctx.stroke(axis, with: .color(palette.aura.opacity(0.06)), lineWidth: 1)

                let horizonY = size.height * 0.72
                for i in 0...6 {
                    let frac = CGFloat(i) / 6.0
                    let y = horizonY + frac * frac * (size.height - horizonY)
                    var hLine = Path()
                    hLine.move(to: CGPoint(x: 0, y: y))
                    hLine.addLine(to: CGPoint(x: size.width, y: y))
                    ctx.stroke(hLine, with: .color(palette.aura.opacity(0.15 * Double(frac))), lineWidth: 0.75)
                }
                for j in -6...6 {
                    var vLine = Path()
                    let topX = size.width * 0.5 + CGFloat(j) * 48
                    let botX = size.width * 0.5 + CGFloat(j) * 145
                    vLine.move(to: CGPoint(x: topX, y: horizonY))
                    vLine.addLine(to: CGPoint(x: botX, y: size.height))
                    ctx.stroke(vLine, with: .color(palette.aura.opacity(0.11)), lineWidth: 0.75)
                }
            }

        case .violet:
            // 2. 暗影神谕（黑金星盘）：旋转双层魔法星盘 + 飘浮金色星尘
            Canvas { ctx, size in
                let center = CGPoint(x: size.width * 0.52, y: size.height * 0.5)
                let r1 = min(size.width, size.height) * 0.44
                let r2 = r1 * 0.72

                let outer = Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2))
                ctx.stroke(outer, with: .color(palette.aura.opacity(0.16)), style: StrokeStyle(lineWidth: 1, dash: [6, 8]))

                let inner = Path(ellipseIn: CGRect(x: center.x - r2, y: center.y - r2, width: r2 * 2, height: r2 * 2))
                ctx.stroke(inner, with: .color(palette.pulse.opacity(0.18)), lineWidth: 1)

                // Rotating hexagram / star geometry
                let rot = time * 0.14
                for tri in 0..<2 {
                    var poly = Path()
                    let baseOffset = Double(tri) * .pi / 3.0 + rot * (tri == 0 ? 1 : -1)
                    for k in 0..<3 {
                        let a = baseOffset + Double(k) * (2.0 * .pi / 3.0)
                        let pt = CGPoint(x: center.x + CGFloat(cos(a)) * r2, y: center.y + CGFloat(sin(a)) * r2)
                        if k == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
                    }
                    poly.closeSubpath()
                    ctx.stroke(poly, with: .color(palette.aura.opacity(0.14)), lineWidth: 1)
                }

                // Floating golden dust motes
                for i in 0..<26 {
                    let seed = Double(i) * 1.73
                    let x = CGFloat((sin(seed * 2.1) * 0.48 + 0.5)) * size.width
                    let drift = (time * (8.0 + Double(i % 5) * 3.0) + seed * 40.0).truncatingRemainder(dividingBy: Double(size.height + 20))
                    let y = size.height - CGFloat(drift)
                    let dotR: CGFloat = (i % 3 == 0) ? 2.2 : 1.3
                    let dot = Path(ellipseIn: CGRect(x: x, y: y, width: dotR, height: dotR))
                    ctx.fill(dot, with: .color((i % 4 == 0 ? palette.pulse : palette.aura).opacity(0.45)))
                }
            }

        case .amber:
            // 3. 赤红战术（EVA / 机甲终端）：雷达扇形扫描 + 顶部/底部警戒斜纹
            Canvas { ctx, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let maxR = min(size.width, size.height) * 0.46
                for frac in [0.35, 0.68, 1.0] {
                    let r = maxR * frac
                    let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                    ctx.stroke(circle, with: .color(palette.aura.opacity(0.14)), lineWidth: 0.9)
                }

                // Crosshair
                var cross = Path()
                cross.move(to: CGPoint(x: center.x - maxR, y: center.y))
                cross.addLine(to: CGPoint(x: center.x + maxR, y: center.y))
                cross.move(to: CGPoint(x: center.x, y: center.y - maxR))
                cross.addLine(to: CGPoint(x: center.x, y: center.y + maxR))
                ctx.stroke(cross, with: .color(palette.aura.opacity(0.12)), lineWidth: 0.8)

                // Radar sweep wedge
                let sweepAngle = (time * 0.85).truncatingRemainder(dividingBy: .pi * 2)
                var wedge = Path()
                wedge.move(to: center)
                wedge.addArc(
                    center: center,
                    radius: maxR,
                    startAngle: .radians(sweepAngle - 0.45),
                    endAngle: .radians(sweepAngle),
                    clockwise: false
                )
                wedge.closeSubpath()
                ctx.fill(wedge, with: .color(palette.aura.opacity(0.13)))

                // Top & bottom tactical hazard stripes
                let stripeW: CGFloat = 14
                var x: CGFloat = -20
                while x < size.width + 20 {
                    var topS = Path()
                    topS.move(to: CGPoint(x: x, y: 0))
                    topS.addLine(to: CGPoint(x: x + 8, y: 0))
                    topS.addLine(to: CGPoint(x: x + 2, y: 6))
                    topS.addLine(to: CGPoint(x: x - 6, y: 6))
                    topS.closeSubpath()
                    ctx.fill(topS, with: .color(palette.pulse.opacity(0.28)))
                    x += stripeW
                }
            }

        case .emerald:
            // 4. 矩阵终端（黑客帝国）：流动的荧光绿数字雨
            Canvas { ctx, size in
                let colCount = 28
                let colWidth = size.width / CGFloat(colCount)
                let glyphs = ["0", "1", "A", "W", "K", "7", "9", "X", "Z", "4"]
                for col in 0..<colCount {
                    let speed = 28.0 + Double((col * 17) % 34)
                    let headY = CGFloat((time * speed + Double(col * 53)).truncatingRemainder(dividingBy: Double(size.height + 140))) - 60
                    for trail in 0..<6 {
                        let y = headY - CGFloat(trail) * 16
                        if y < -10 || y > size.height + 10 { continue }
                        let ch = glyphs[(col + trail + Int(time * 3)) % glyphs.count]
                        let alpha = trail == 0 ? 0.55 : max(0.05, 0.28 - Double(trail) * 0.045)
                        let resolved = ctx.resolve(
                            Text(ch)
                                .font(.system(size: 11, weight: trail == 0 ? .bold : .regular, design: .monospaced))
                                .foregroundColor(palette.aura.opacity(alpha))
                        )
                        ctx.draw(resolved, at: CGPoint(x: CGFloat(col) * colWidth + colWidth * 0.5, y: y))
                    }
                }
            }
        }
    }
}

#if canImport(UIKit)
/// A window-level tap observer covers every overlay and modal without stealing control events.
@MainActor
final class BackgroundKeyboardDismissalCoordinator: NSObject, UIGestureRecognizerDelegate {
    private(set) weak var attachedWindow: UIWindow?
    private(set) var tapRecognizer: UITapGestureRecognizer!

    override init() {
        super.init()
        tapRecognizer = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tapRecognizer.cancelsTouchesInView = false
        tapRecognizer.delaysTouchesBegan = false
        tapRecognizer.delaysTouchesEnded = false
        tapRecognizer.delegate = self
    }

    func attach(to window: UIWindow?) {
        guard attachedWindow !== window else { return }
        attachedWindow?.removeGestureRecognizer(tapRecognizer)
        attachedWindow = window
        window?.addGestureRecognizer(tapRecognizer)
    }

    static func isInsideTextInput(_ view: UIView) -> Bool {
        var candidate: UIView? = view
        while let current = candidate {
            if current is UITextInput { return true }
            candidate = current.superview
        }
        return false
    }

    @discardableResult
    func dismissKeyboard(for touchedView: UIView) -> Bool {
        guard let window = attachedWindow, touchedView.window === window,
              !Self.isInsideTextInput(touchedView) else { return false }
        return window.endEditing(true)
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended, let window = attachedWindow,
              let target = window.hitTest(gesture.location(in: window), with: nil) else { return }
        dismissKeyboard(for: target)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let view = touch.view else { return false }
        return !Self.isInsideTextInput(view)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        true
    }

    static func dismissInActiveWindows() {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap(\.windows).forEach { $0.endEditing(true) }
    }
}

private struct KeyboardDismissalInstaller: UIViewRepresentable {
    final class AttachmentView: UIView {
        var coordinator: BackgroundKeyboardDismissalCoordinator?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            coordinator?.attach(to: window)
        }
    }
    func makeCoordinator() -> BackgroundKeyboardDismissalCoordinator { .init() }
    func makeUIView(context: Context) -> AttachmentView {
        let view = AttachmentView()
        view.isUserInteractionEnabled = false
        view.coordinator = context.coordinator
        return view
    }
    func updateUIView(_ view: AttachmentView, context: Context) {
        context.coordinator.attach(to: view.window)
    }
    static func dismantleUIView(_ view: AttachmentView, coordinator: BackgroundKeyboardDismissalCoordinator) {
        coordinator.attach(to: nil)
        view.coordinator = nil
    }
}

extension View {
    func dismissKeyboardOnBackgroundTap() -> some View {
        background(KeyboardDismissalInstaller())
    }
}
#endif


struct SystemDialogOverlay: View {
    @EnvironmentObject var store: AwakeningStore
    var body: some View {
        Group {
            if let dialog = store.systemDialog {
                CyberAlertOverlay(
                    badge: dialog.kind == .destructive ? "CONFIRM DELETE" : "SYSTEM MESSAGE",
                    title: dialog.title, message: dialog.message,
                    primaryTitle: dialog.kind == .destructive ? "确认删除" : "知道了",
                    cancelTitle: dialog.kind == .destructive ? "取消" : "",
                    palette: store.palette,
                    accent: dialog.kind == .destructive ? .red : store.palette.aura,
                    systemImage: dialog.kind.symbol,
                    onPrimary: { store.confirmSystemDialog() },
                    onCancel: { store.cancelSystemDialog() }
                ).zIndex(100)
            }
        }
    }
}
