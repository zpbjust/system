import SwiftUI

@main
struct SystemApp: App {
    @StateObject private var store = AwakeningStore.shared
    @StateObject private var purchaseManager = RCPurchaseManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(purchaseManager)
        }
    }
}
