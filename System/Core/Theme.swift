import SwiftUI

enum CyberThemeID: String, CaseIterable, Codable, Identifiable {
    case cyan = "cyan"
    case violet = "violet"
    case amber = "amber"
    case emerald = "emerald"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cyan: return "全息青蓝"
        case .violet: return "暗紫脉冲"
        case .amber: return "琥珀金核"
        case .emerald: return "翡翠矩阵"
        }
    }

    var isProOnly: Bool { self != .cyan }

    var palette: CyberPalette {
        switch self {
        case .cyan:
            return CyberPalette(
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
            return CyberPalette(
                void: Color(hex: 0x090514),
                panel: Color(hex: 0x130A26),
                panelHigh: Color(hex: 0x211140),
                text: Color(hex: 0xF5ECFF),
                quiet: Color(hex: 0xA492BD),
                aura: Color(hex: 0xD27BFF),
                pulse: Color(hex: 0x50EAFF),
                wire: Color(hex: 0x3A255C),
                buttonInk: Color(hex: 0x13041C)
            )
        case .amber:
            return CyberPalette(
                void: Color(hex: 0x100A04),
                panel: Color(hex: 0x1D1307),
                panelHigh: Color(hex: 0x2E1F0C),
                text: Color(hex: 0xFFF6E4),
                quiet: Color(hex: 0xBCA88A),
                aura: Color(hex: 0xFFC857),
                pulse: Color(hex: 0xFF7B54),
                wire: Color(hex: 0x523B1D),
                buttonInk: Color(hex: 0x1A1003)
            )
        case .emerald:
            return CyberPalette(
                void: Color(hex: 0x04100D),
                panel: Color(hex: 0x071D18),
                panelHigh: Color(hex: 0x0D3229),
                text: Color(hex: 0xE4FFF6),
                quiet: Color(hex: 0x8BB5A8),
                aura: Color(hex: 0x52F5B8),
                pulse: Color(hex: 0x50EAFF),
                wire: Color(hex: 0x1F4D40),
                buttonInk: Color(hex: 0x031710)
            )
        }
    }
}

struct CyberPalette {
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

    var body: some View {
        ZStack {
            palette.void.ignoresSafeArea()

            RadialGradient(
                colors: [palette.panelHigh.opacity(0.55), .clear],
                center: UnitPoint(x: 0.58, y: 0.36),
                startRadius: 20,
                endRadius: 420
            )
            .ignoresSafeArea()

            GeometryReader { geo in
                Canvas { ctx, size in
                    // Subtle vertical center axis & scanlines
                    var axis = Path()
                    axis.move(to: CGPoint(x: size.width * 0.5, y: 0))
                    axis.addLine(to: CGPoint(x: size.width * 0.5, y: size.height))
                    ctx.stroke(axis, with: .color(palette.aura.opacity(0.05)), lineWidth: 1)

                    // Perspective floor grid near bottom
                    let horizonY = size.height * 0.72
                    for i in 0...6 {
                        let t = CGFloat(i) / 6.0
                        let y = horizonY + t * t * (size.height - horizonY)
                        var hLine = Path()
                        hLine.move(to: CGPoint(x: 0, y: y))
                        hLine.addLine(to: CGPoint(x: size.width, y: y))
                        ctx.stroke(hLine, with: .color(palette.aura.opacity(0.14 * Double(t))), lineWidth: 0.7)
                    }
                    for j in -6...6 {
                        var vLine = Path()
                        let topX = size.width * 0.5 + CGFloat(j) * 48
                        let botX = size.width * 0.5 + CGFloat(j) * 145
                        vLine.move(to: CGPoint(x: topX, y: horizonY))
                        vLine.addLine(to: CGPoint(x: botX, y: size.height))
                        ctx.stroke(vLine, with: .color(palette.aura.opacity(0.10)), lineWidth: 0.7)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .allowsHitTesting(false)
        }
    }
}
