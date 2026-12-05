import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: AwakeningStore
    @EnvironmentObject var purchaseManager: RCPurchaseManager
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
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
        .animation(.easeOut(duration: 0.22), value: store.activeOverlay)
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                store.checkDayRolloverIfNeeded()
            }
        }
    }
}
