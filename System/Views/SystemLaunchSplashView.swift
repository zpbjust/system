import SwiftUI

struct SystemLaunchSplashView: View {
    let palette: CyberPalette
    let codename: String
    let reduceMotion: Bool
    let onFinished: () -> Void

    @State private var progress: Double = 0
    @State private var stepIndex: Int = 0
    @State private var outerSpin: Double = 0
    @State private var innerSpin: Double = 0
    @State private var scanY: CGFloat = 0
    @State private var bootTask: Task<Void, Never>?

    private let statusSteps: [String] = [
        "正在唤醒神经终端…",
        "同步宿主档案与今日协议…",
        "系统载入完成 · 意识连接稳定"
    ]

    var body: some View {
        ZStack {
            CyberBackdrop(palette: palette)

            // Vertical scanline sweep
            if !reduceMotion {
                GeometryReader { geo in
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [.clear, palette.aura, .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 2)
                        .shadow(color: palette.aura.opacity(0.9), radius: 10)
                        .offset(y: geo.size.height * scanY)
                }
                .allowsHitTesting(false)
            }

            VStack(spacing: 18) {
                // Rotating holographic emblem
                ZStack {
                    Circle()
                        .stroke(palette.aura.opacity(0.32), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                        .frame(width: 96, height: 96)
                        .rotationEffect(.degrees(outerSpin))

                    Circle()
                        .trim(from: 0.05, to: 0.42)
                        .stroke(palette.aura, lineWidth: 2)
                        .frame(width: 78, height: 78)
                        .rotationEffect(.degrees(innerSpin))
                        .shadow(color: palette.aura.opacity(0.7), radius: 6)

                    Circle()
                        .trim(from: 0.55, to: 0.88)
                        .stroke(palette.pulse, lineWidth: 2)
                        .frame(width: 78, height: 78)
                        .rotationEffect(.degrees(innerSpin))

                    VStack(spacing: 2) {
                        Text("觉 醒")
                            .font(.system(size: 16, weight: .semibold))
                            .tracking(4)
                            .foregroundColor(palette.text)
                        Text("SYS")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .tracking(2)
                            .foregroundColor(palette.aura)
                    }
                }

                VStack(spacing: 6) {
                    Text("AWAKENING TERMINAL // \(codename)")
                        .font(.system(size: 10, design: .monospaced))
                        .tracking(2.5)
                        .foregroundColor(palette.aura)

                    Text("系统载入中")
                        .font(.system(size: 20, weight: .semibold))
                        .tracking(5)
                        .foregroundColor(palette.text)
                }

                // Progress bar + percentage
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle()
                                .fill(palette.wire.opacity(0.65))
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [palette.aura, palette.pulse],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * min(1.0, progress))
                                .shadow(color: palette.aura.opacity(0.75), radius: 6)
                        }
                    }
                    .frame(width: 280, height: 4)

                    HStack {
                        Text("> \(statusSteps[min(stepIndex, statusSteps.count - 1)])")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(palette.quiet)
                            .id(stepIndex)
                            .transition(.opacity)
                        Spacer()
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.aura)
                    }
                    .frame(width: 280)
                    .animation(.easeOut(duration: 0.2), value: stepIndex)
                }
            }
            .padding(28)
            .background(palette.panel.opacity(0.68))
            .overlay(CornerBrackets(aura: palette.aura, pulse: palette.pulse))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            finishImmediately()
        }
        .onAppear {
            startBootSequence()
        }
        .onDisappear {
            bootTask?.cancel()
            bootTask = nil
        }
    }

    private func startBootSequence() {
        if !reduceMotion {
            withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
                outerSpin = 360
            }
            withAnimation(.linear(duration: 5.5).repeatForever(autoreverses: false)) {
                innerSpin = -360
            }
            withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) {
                scanY = 1.0
            }
        }

        bootTask = Task { @MainActor in
            if reduceMotion {
                progress = 1.0
                stepIndex = 2
                try? await Task.sleep(nanoseconds: 750_000_000)
                if !Task.isCancelled { onFinished() }
                return
            }

            withAnimation(.easeOut(duration: 0.65)) { progress = 0.36 }
            try? await Task.sleep(nanoseconds: 650_000_000)
            if Task.isCancelled { return }

            stepIndex = 1
            withAnimation(.easeInOut(duration: 0.75)) { progress = 0.82 }
            try? await Task.sleep(nanoseconds: 750_000_000)
            if Task.isCancelled { return }

            stepIndex = 2
            withAnimation(.easeOut(duration: 0.45)) { progress = 1.0 }
            try? await Task.sleep(nanoseconds: 550_000_000)
            if !Task.isCancelled {
                onFinished()
            }
        }
    }

    private func finishImmediately() {
        bootTask?.cancel()
        bootTask = nil
        onFinished()
    }
}
