// Copied into a disposable QA app by run-native.sh. Never part of the shipping target.
import SwiftUI
import UserNotifications
import UIKit

@main struct QASmokeApp: App {
    var body: some Scene {
        WindowGroup {
            if ProcessInfo.processInfo.arguments.contains("--render-gallery") {
                ContentView()
                    .environmentObject(AwakeningStore.shared)
                    .environmentObject(RCPurchaseManager.shared)
                    .task { await NativeGallery.run() }
            } else {
                Text("AWAKENING · Native QA\nResults are written to Documents/native-results.json")
                .font(.system(.body, design: .monospaced)).padding()
                .task { await NativeSmoke.run() }
            }
        }
    }
}

enum NativeGallery {
    @MainActor static func run() async {
        let store=AwakeningStore.shared
        store.profile.enableVoice=false;store.profile.enableSFX=false;store.profile.enableHaptics=false
        store.profile.reducedMotion=true
        let documents=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
        let folder=documents.appendingPathComponent("gallery")
        try? FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        let screens:[(String,ActiveOverlay)]=[("terminal",.none),("protocols",.protocols),("archive",.hostArchive),("store",.store),("history",.history),("paywall",.vip),("settings",.settings),("onboarding",.onboarding)]
        for (name,overlay) in screens {
            store.activeOverlay=overlay
            try? await Task.sleep(nanoseconds:700_000_000)
            if let window=UIApplication.shared.connectedScenes.compactMap({$0 as? UIWindowScene}).flatMap(\.windows).first(where:{$0.isKeyWindow}) {
                let renderer=UIGraphicsImageRenderer(bounds:window.bounds)
                let image=renderer.image{_ in window.drawHierarchy(in:window.bounds,afterScreenUpdates:true)}
                try? image.pngData()?.write(to:folder.appendingPathComponent(name+".png"))
            }
        }
        store.activeOverlay = .none
        print("QA_GALLERY_DONE")
    }
}

enum NativeSmoke {
    @MainActor static func run() async {
        struct Result: Codable {
            var id: String
            var group: String = "iOS原生集成"
            var name: String
            var status: String
            var expected: String
            var actual: String
            var method: String = "独立iOS模拟器测试包执行；实际CoreData/UserDefaults/StoreKit管理器，无存储或感官替身"
        }
        var rows: [Result] = []
        let relaunch = ProcessInfo.processInfo.arguments.contains("--verify-relaunch")
        func check(_ name: String, _ expected: String, _ passed: Bool, _ actual: String) {
            rows.append(Result(id: "N\(relaunch ? "R" : "F")\(rows.count+1)", name:name, status:passed ? "pass" : "fail", expected:expected, actual:actual))
        }
        // Wait for asynchronous CoreData initialization before exercising disk storage.
        try? await Task.sleep(nanoseconds: 500_000_000)
        let store = AwakeningStore.shared
        store.profile.enableVoice=false;store.profile.enableSFX=false;store.profile.enableHaptics=false
        let purchases=RCPurchaseManager.shared
        if relaunch {
            check("杀进程重启：宿主档案", "QA_NATIVE", store.profile.codename == "QA_NATIVE", store.profile.codename)
            check("杀进程重启：任务记录", "至少1条完成且备注存在", store.completedDailyCount>=1 && store.todayInstances.contains{$0.note=="原生磁盘持久化QA"}, "完成 \(store.completedDailyCount) 条")
            check("杀进程重启：Debug权益", "恢复已模拟购买的PRO", purchases.hasPremium, "PRO=\(purchases.hasPremium)")
        } else {
            check("全新安装引导状态", "显示首次引导", store.activeOverlay == .onboarding && !store.profile.hasCompletedOnboarding, "\(store.activeOverlay)")
            store.profile.enableRandomQuest=false
            store.completeOnboarding(codename:"QA_NATIVE",pack:BuiltInCatalog.packs[0])
            check("绑定协议包", "关闭引导、3条每日协议", store.activeOverlay == .none && store.dailyMissions.count==3, "\(store.dailyMissions.count)条")
            let before=store.profile.coins
            let reward=store.currentMission!.coinReward
            store.acceptCurrentMission();store.openConfirmPhase();store.cancelConfirmPhase()
            check("核验取消保留执行状态", "accepted / brief", store.currentMission?.status == .accepted && store.phase == .brief, "\(store.phase)")
            store.openConfirmPhase();store.completeCurrentMission(note:"原生磁盘持久化QA")
            check("原生任务结算", "1完成，积分增加正确", store.completedDailyCount==1 && store.profile.coins==before+reward, "\(store.completedDailyCount) / \(store.profile.coins)")
            let profile=store.profile
            store.completeCurrentMission(note:"重复请求")
            check("原生重复结算保护", "档案不变", profile==store.profile, "总EXP \(store.profile.totalExp)")
            let backup=store.exportBackupJSON()!
            check("真实备份编码", "可解码完整Snapshot", CloudPersistenceManager.shared.importJSON(backup)?.profile.codename=="QA_NATIVE", "JSON \(backup.utf8.count) bytes")
            check("真实无效备份拒绝", "非法JSON被拒绝", !store.importBackupJSON("invalid"), "原始文件未覆盖")
            store.profile.codename="QA_TEMP"
            check("真实JSON恢复", "从备份恢复代号", store.importBackupJSON(backup) && store.profile.codename=="QA_NATIVE", store.profile.codename)
            store.save()
            try? await Task.sleep(nanoseconds: 450_000_000)
            let disk=CloudPersistenceManager.shared.loadSnapshot()
            check("CoreData/本地回退读取", "档案与完成数正确", disk?.profile.codename=="QA_NATIVE" && disk?.todayInstances.filter{$0.status == .completed}.count==1, "\(disk?.profile.codename ?? "nil")")
            let requestsBefore=await UNUserNotificationCenter.current().pendingNotificationRequests()
            NotificationManager.shared.syncReminders(enabled:false,morningHour:9,eveningHour:21,codename:"QA")
            let requestsAfter=await UNUserNotificationCenter.current().pendingNotificationRequests()
            check("关闭提醒清除定时请求", "两个觉醒提醒ID均不存在", !requestsAfter.contains{$0.identifier.hasPrefix("awakening.")}, "关闭前\(requestsBefore.count)，关闭后\(requestsAfter.count)")
            let group=UserDefaults(suiteName:"group.com.zpbjust.system")
            let widgetData=group?.data(forKey:"awakening.widget.snapshot")
            let widget=widgetData.flatMap{try? JSONDecoder().decode(WidgetSnapshot.self,from:$0)}
            check("App Group小组件摘要写入", "完成1/3且代号正确", widget?.doneCount==1 && widget?.totalCount==3 && widget?.codename=="QA_NATIVE", "\(widget?.doneCount ?? -1)/\(widget?.totalCount ?? -1)")
            do {
                try await purchases.restorePurchases()
                check("原生Debug无记录恢复", "无购买仍免费", !purchases.hasPremium, "PRO=\(purchases.hasPremium)")
                try await purchases.purchase(productID:RCConfiguration.ProductIDs.yearly)
                check("原生Debug年度购买模拟", "PRO=true，忙碌=false", purchases.hasPremium && !purchases.isPurchasing, "PRO=\(purchases.hasPremium)")
                try await purchases.restorePurchases()
                check("原生Debug已购恢复", "保持PRO，恢复状态结束", purchases.hasPremium && !purchases.isRestoring, "PRO=\(purchases.hasPremium)")
            } catch {check("原生Debug购买流程", "模拟成功", false,error.localizedDescription)}
            let validSnapshot=CloudPersistenceManager.shared.loadSnapshot()!
            var invalidSnapshot=validSnapshot
            invalidSnapshot.profile.coins = -1
            let negativeJSON=CloudPersistenceManager.shared.exportJSON(invalidSnapshot)!
            check("真实备份解析拒绝负余额", "parser和store均拒绝且余额不变", CloudPersistenceManager.shared.importJSON(negativeJSON)==nil && !store.importBackupJSON(negativeJSON) && store.profile.coins==validSnapshot.profile.coins, "余额\(store.profile.coins)")
            invalidSnapshot=validSnapshot
            invalidSnapshot.dailyRecords.append(invalidSnapshot.dailyRecords[0])
            check("真实备份解析拒绝重复日期", "不接受重复历史键", CloudPersistenceManager.shared.importJSON(CloudPersistenceManager.shared.exportJSON(invalidSnapshot)!)==nil, "验证唯一日期")
            invalidSnapshot=validSnapshot
            invalidSnapshot.schemaVersion=999
            check("真实备份解析拒绝未知版本", "schema999不接受", CloudPersistenceManager.shared.importJSON(CloudPersistenceManager.shared.exportJSON(invalidSnapshot)!)==nil, "拒绝未知版本")
            let item=store.rewards[0]
            let count=store.rewards.count
            let edited=store.updateReward(item,title:"编辑后的现实奖励",cost:20,note:"原生编辑测试")
            check("原生奖励编辑保存", "同ID、数量不变、20积分", edited && store.rewards.count==count && store.rewards.first(where:{$0.id==item.id})?.costCoins==20, "\(store.rewards.count)项")
            check("原生变价奖励拒绝旧确认", "余额不变", !store.redeemReward(item) && store.profile.coins==validSnapshot.profile.coins, "余额\(store.profile.coins)")
            _ = store.updateReward(item,title:item.title,cost:item.costCoins,note:item.note)
        }
        let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys]
        let documents=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
        if let data=try? encoder.encode(rows) {try? data.write(to:documents.appendingPathComponent(relaunch ? "native-relaunch.json" : "native-results.json"))}
        print("QA_NATIVE_DONE \(rows.count) checks")
    }
}
