import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { geometry in
        let displayScale = max(1, min(1.65, geometry.size.width / 900))
        ZStack {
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
            case .vip:
                PaywallOverlayView()
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
            case .settings:
                SettingsOverlayView()
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
            }
        }
        .frame(width: geometry.size.width / displayScale, height: geometry.size.height / displayScale)
        .scaleEffect(displayScale, anchor: .topLeading)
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
                Task { await purchaseManager.refreshPurchaseState() }
            }
        }
        }
    }
}
