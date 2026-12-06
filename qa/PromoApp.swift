// Isolated native screenshot fixture. Copied into a temporary project, never shipped.
import SwiftUI
@main
struct AwakeningPromoApp: App {
    @StateObject private var store = AwakeningStore.shared
    @StateObject private var purchases = RCPurchaseManager.shared
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(store).environmentObject(purchases)
                .task {
                    UserDefaults.standard.set(true,forKey:"awakening.debug.pro.unlocked")
                    try? await purchases.restorePurchases()
                    store.profile = HostProfile()
                    store.profile.codename = "宿主 0001"
                    store.profile.hasCompletedOnboarding = true
                    store.profile.level = 8;store.profile.totalExp=1320;store.profile.currentExp=85
                    store.profile.activeTitle=store.profile.rankTitle
                    store.profile.coins=268;store.profile.streakDays=12;store.profile.maxStreakDays=18
                    store.profile.totalCompletedCount=86
                    store.profile.attributes = [.knowledge:18,.fitness:12,.vitality:16,.focus:22,.order:14]
                    store.profile.enableVoice=false;store.profile.enableSFX=false;store.profile.enableHaptics=false
                    store.profile.lastActiveDateKey=store.logicalDateKey()
                    store.templates=BuiltInCatalog.packs[0].templates
                    store.regenerateTodayInstances()
                    if !store.todayInstances.isEmpty { store.todayInstances[0].status = .completed }
                    store.selectedIndex = min(1,store.todayInstances.count-1)
                    store.dailyRecords=(1...60).map { (offset: Int) in
                        let date=Calendar.current.date(byAdding:.day,value:-offset,to:Date())!
                        let done=offset % 7 == 0 ? 0 : (offset % 3 == 0 ? 2 : 3)
                        return DailyRecord(dateKey:store.logicalDateKey(for:date),completedCount:done,totalDailyCount:3,isAllClear:done==3,usedShield:false,earnedExp:done*30,earnedCoins:done*10,completedTitles:done==0 ? [] : ["阅读 20 分钟","运动 30 分钟"],notes:[])
                    }
                    store.applyProAccess(true)
                    let scene=CommandLine.arguments.last ?? "home"
                    switch scene {
                    case "archive":store.activeOverlay = .hostArchive
                    case "protocols":store.activeOverlay = .protocols
                    case "history":store.activeOverlay = .history
                    case "store":store.activeOverlay = .store
                    case "paywall":store.activeOverlay = .vip
                    default:store.activeOverlay = .none
                    }
                }
        }
    }
}
