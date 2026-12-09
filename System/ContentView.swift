import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    @State private var showLaunchSplash: Bool = true

    var body: some View {
        GeometryReader { geometry in
        let displayScale = max(1, min(1.65, geometry.size.width / 900))
        ZStack {
            if showLaunchSplash {
                SystemLaunchSplashView(
                    palette: store.palette,
                    codename: store.profile.codename,
                    reduceMotion: systemReduceMotion || store.profile.reducedMotion
                ) {
                    withAnimation(.easeOut(duration: 0.35)) {
                        showLaunchSplash = false
                    }
                }
                .transition(.opacity)
                .zIndex(50)
            } else {
                MainTerminalView()

                switch store.activeOverlay {
                case .none:
                    EmptyView()
                case .onboarding:
                    OnboardingPrologueView()
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case .protocols:
                    ProtocolManagerView()
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case .hostArchive:
                    HostArchiveAndStoreView(currentTab: .archive)
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case .store:
                    HostArchiveAndStoreView(currentTab: .store)
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case .history:
                    HistoryMatrixView()
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case .focusMode:
                    FocusModeOverlayView()
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case .commandCenter:
                    SystemCommandCenterView()
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case .vip:
                    PaywallOverlayView()
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case .settings:
                    SettingsOverlayView()
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                }
            }
        }
        .overlay { SystemDialogOverlay() }
        .frame(width: geometry.size.width / displayScale, height: geometry.size.height / displayScale)
        .scaleEffect(displayScale, anchor: .topLeading)
        .buttonStyle(CyberSoundButtonStyle())
        .animation(.easeOut(duration: 0.22), value: store.activeOverlay)
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .onOpenURL { url in
            guard url.scheme == "awakening" else { return }
            store.activeOverlay = url.host == "vip" ? .vip : .none
        }
        .onAppear { store.applyProAccess(purchaseManager.hasPremium) }
        .onChange(of: purchaseManager.hasPremium) { store.applyProAccess($0) }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                store.checkDayRolloverIfNeeded()
                store.syncTimerAfterForeground()
                store.applyProAccess(purchaseManager.hasPremium)
                Task {
                    await purchaseManager.refreshPurchaseState()
                    if HealthKitManager.shared.hasRequestedAuthorization {
                        await HealthKitManager.shared.refreshTodayMetrics()
                    }
                }
            }
        }
        }
        .dismissKeyboardOnBackgroundTap()
        .onChange(of: store.activeOverlay) { _ in
            BackgroundKeyboardDismissalCoordinator.dismissInActiveWindows()
        }
    }
}
