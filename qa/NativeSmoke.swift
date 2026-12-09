// Copied into a disposable QA app by run-native.sh. Never part of the shipping target.
import SwiftUI
import UserNotifications
import UIKit
import ActivityKit
import AVFoundation

@main struct QASmokeApp: App {
    var qaCommandTab: CommandCenterTab? {
        CommandCenterTab.allCases.first { ProcessInfo.processInfo.arguments.contains("--command-"+String(describing:$0)) }
    }
    var body: some Scene {
        WindowGroup {
            if ProcessInfo.processInfo.arguments.contains("--verify-polish") {
                Text("Polish QA").task { await NativePolishSmoke.run() }
            } else if ProcessInfo.processInfo.arguments.contains("--render-save-dialog") {
                ZStack {
                    SettingsOverlayView().environmentObject(AwakeningStore.shared).environmentObject(RCPurchaseManager.shared)
                    SystemDialogOverlay().environmentObject(AwakeningStore.shared)
                }.task {
                    AwakeningStore.shared.showSuccess("设置已保存到本机。")
                    await NativeWindowShot.run("save-dialog")
                }
            } else if ProcessInfo.processInfo.arguments.contains("--render-delete-dialog") {
                ZStack {
                    SystemCommandCenterView(currentTab:.detox).environmentObject(AwakeningStore.shared)
                    SystemDialogOverlay().environmentObject(AwakeningStore.shared)
                }.task {
                    AwakeningStore.shared.confirmDeletion(title:"删除抗熵协议？",message:"此协议的计时、里程碑和复盘记录会一并删除，无法撤销。",action:{})
                    await NativeWindowShot.run("delete-dialog")
                }
            } else if ProcessInfo.processInfo.arguments.contains("--render-settings") {
                SettingsOverlayView().environmentObject(AwakeningStore.shared).environmentObject(RCPurchaseManager.shared)
                    .task { await NativeWindowShot.run("settings-controls") }
            } else if ProcessInfo.processInfo.arguments.contains("--render-talents") {
                SystemCommandCenterView(currentTab:.skills,selectedSkillBranch:.knowledge).environmentObject(AwakeningStore.shared)
                    .task { await NativeWindowShot.run("talents") }
            } else if ProcessInfo.processInfo.arguments.contains("--render-music") {
                FocusModeOverlayView().environmentObject(AwakeningStore.shared).environmentObject(RCPurchaseManager.shared)
                    .task {
                        AwakeningStore.shared.profile.enableVoice=false
                        AwakeningStore.shared.profile.enableSFX=false
                        AwakeningStore.shared.openFreeFocus(minutes:25)
                        await NativeWindowShot.run("music-preview")
                    }
            } else if ProcessInfo.processInfo.arguments.contains("--verify-music-keyboard") {
                Text("Music / Keyboard QA").dismissKeyboardOnBackgroundTap()
                    .task { await NativeMusicKeyboardSmoke.run() }
            } else if let tab=qaCommandTab {
                SystemCommandCenterView(currentTab:tab).environmentObject(AwakeningStore.shared)
                    .task { await NativeWindowShot.run("command-"+String(describing:tab)) }
            } else if ProcessInfo.processInfo.arguments.contains("--verify-platform") {
                Text("Platform QA").task { await NativePlatformSmoke.run() }
            } else if ProcessInfo.processInfo.arguments.contains("--render-gallery") {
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
        if !store.profile.hasCompletedOnboarding {store.completeOnboarding(codename:"QA_RENDER",pack:BuiltInCatalog.packs[0])}
        let documents=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
        let folder=documents.appendingPathComponent("gallery")
        try? FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        let screens:[(String,ActiveOverlay)]=[("terminal",.none),("protocols",.protocols),("archive",.hostArchive),("store",.store),("history",.history),("command-center",.commandCenter),("focus",.focusMode),("paywall",.vip),("settings",.settings),("onboarding",.onboarding)]
        for (name,overlay) in screens {
            if name=="focus" {store.openFreeFocus(minutes:25)}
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
            check("杀进程重启：新增日志", "QA_NATIVE_DEC8",store.neuralLogs.first?.note=="QA_NATIVE_DEC8",store.neuralLogs.first?.note ?? "nil")
            check("杀进程重启：新增天赋", "破界技能保留",store.profile.hasSkill(.bossSlayer),"技能\(store.profile.unlockedSkills.count)")
            check("杀进程重启：新增戒断与专注", "协议和15分钟专注保留",store.detoxProtocols.contains{$0.title=="QA_NATIVE_DETOX"} && store.focusSessions.last?.durationMinutes==15,"\(store.detoxProtocols.count)/\(store.focusSessions.count)")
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
            NotificationManager.shared.syncReminders(globalEnabled:false,eveningHour:21,codename:"QA",templates:[])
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
            store.saveNeuralLog(energy:4,focus:3,mood:5,note:"QA_NATIVE_DEC8")
            _ = store.unlockSkill(.bossSlayer)
            store.addDetoxProtocol(title:"QA_NATIVE_DETOX")
            store.focusSessions.append(FocusSessionRecord(durationMinutes:15))
            store.save()
            try? await Task.sleep(nanoseconds:500_000_000)
            let latest = CloudPersistenceManager.shared.loadSnapshot()
            check("新增日志磁盘持久化", "备注完整",latest?.neuralLogs.first?.note == "QA_NATIVE_DEC8", "日志条数\(latest?.neuralLogs.count ?? -1)")
            check("新增天赋磁盘持久化", "包含破界技能",latest?.profile.unlockedSkills.contains(.bossSlayer) == true, "天赋条数\(latest?.profile.unlockedSkills.count ?? -1)")
            check("新增戒断磁盘持久化", "包含新建协议",latest?.detoxProtocols.contains{$0.title=="QA_NATIVE_DETOX"} == true, "戒断条数\(latest?.detoxProtocols.count ?? -1)")
            check("新增专注磁盘持久化", "包含15分钟记录",latest?.focusSessions.last?.durationMinutes==15,"专注条数\(latest?.focusSessions.count ?? -1)")
            let fullBackup = store.exportBackupJSON().flatMap { CloudPersistenceManager.shared.importJSON($0) }
            check("正式导出包含全部新增档案", "Boss/戒断/专注/日志及天赋完整", fullBackup?.weeklyBoss != nil && fullBackup?.detoxProtocols == store.detoxProtocols && fullBackup?.focusSessions == store.focusSessions && fullBackup?.neuralLogs == store.neuralLogs && fullBackup?.profile.unlockedSkills == store.profile.unlockedSkills,"导出完整=\(fullBackup != nil)")
            var invalidFocus = latest!
            invalidFocus.focusSessions = [FocusSessionRecord(durationMinutes:-1)]
            check("原生导入拒绝负专注时长", "真实parser与store拒绝且不覆盖",CloudPersistenceManager.shared.importJSON(CloudPersistenceManager.shared.exportJSON(invalidFocus)!) == nil && !store.importBackupJSON(CloudPersistenceManager.shared.exportJSON(invalidFocus)!),"累计\(store.totalFocusMinutes)m")
        }
        let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys]
        let documents=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
        if let data=try? encoder.encode(rows) {try? data.write(to:documents.appendingPathComponent(relaunch ? "native-relaunch.json" : "native-results.json"))}
        print("QA_NATIVE_DONE \(rows.count) checks")
    }
}

enum NativePlatformSmoke {
 @MainActor static func run() async {
  var rows:[[String:String]]=[]
  func record(_ name:String,_ status:String,_ expected:String,_ actual:String) {
   rows.append(["id":"P\(rows.count+1)","group":"HealthKit / Live Activities","name":name,"status":status,"expected":expected,"actual":actual,"method":"真实 iOS HealthKitManager / LiveActivityManager；健康数值为内存样例，不申请或读取用户健康数据"])
  }
  let hk=HealthKitManager.shared
  hk.todayValues[.steps]=8000
  let good=hk.progress(for:.steps,target:6000)
  record("健康指标达标与比例上限",good.reached && good.ratio==1 ? "pass":"fail","8000/6000达标，比例1","\(good.current)/\(good.ratio)/\(good.reached)")
  let partial=hk.progress(for:.steps,target:10000)
  record("健康指标未达标",!partial.reached && partial.ratio==0.8 ? "pass":"fail","8000/10000，比例0.8","\(partial.ratio)")
  let invalid=hk.progress(for:.steps,target:0)
  record("健康零目标保护",!invalid.reached && invalid.ratio==0 ? "pass":"fail","目标0不判定达标","\(invalid.reached)")
  let empty=hk.progress(for:.none,target:100)
  record("未绑定健康指标保护",!empty.reached && empty.ratio==0 ? "pass":"fail","none不判定达标","\(empty.reached)")
  if #available(iOS 16.1, *) {
   if ActivityAuthorizationInfo().areActivitiesEnabled {
    LiveActivityManager.shared.startOrUpdateFocusActivity(title:"QA Native Focus",subtitle:"isolated QA",endDate:Date().addingTimeInterval(300),totalSeconds:300,remainingSeconds:300,isPaused:false,isFreeFocus:true,themeID:.cyan)
    try? await Task.sleep(nanoseconds:1_000_000_000)
    let activities=Activity<AwakeningFocusAttributes>.activities
    record("实时活动前台创建",activities.isEmpty ? "blocked":"pass","存在测试实时活动","count=\(activities.count)；无活动时因管理器吞掉底层错误，无法判定签名/环境或代码原因")
    LiveActivityManager.shared.endAllFocusActivities()
    LiveActivityManager.shared.startOrUpdateFocusActivity(title:"QA Mission Focus",subtitle:"switch",endDate:Date().addingTimeInterval(600),totalSeconds:600,remainingSeconds:600,isPaused:false,isFreeFocus:false,themeID:.cyan)
    try? await Task.sleep(nanoseconds:1_000_000_000)
    let missionActivities=Activity<AwakeningFocusAttributes>.activities.filter{$0.activityState == .active}
    record("结束自由活动后切换任务活动",missionActivities.count==1 && missionActivities.first?.attributes.isFreeFocus==false ? "pass":"fail","1个任务型活动","active=\(missionActivities.count),free=\(String(describing:missionActivities.first?.attributes.isFreeFocus))")
    LiveActivityManager.shared.endAllFocusActivities()
    LiveActivityManager.shared.startOrUpdateFocusActivity(title:"QA Restart Focus",subtitle:"restart",endDate:Date().addingTimeInterval(300),totalSeconds:300,remainingSeconds:300,isPaused:false,isFreeFocus:true,themeID:.cyan)
    try? await Task.sleep(nanoseconds:1_000_000_000)
    let restarted=Activity<AwakeningFocusAttributes>.activities.filter{$0.activityState == .active}
    record("结束后立即重启自由实时活动",restarted.count==1 && restarted.first?.attributes.isFreeFocus==true ? "pass":"fail","新自由活动不被旧结束操作关闭","active=\(restarted.count)")
    LiveActivityManager.shared.endAllFocusActivities()
    try? await Task.sleep(nanoseconds:1_000_000_000)
    let active=Activity<AwakeningFocusAttributes>.activities.filter{$0.activityState == .active}
    record("实时活动结束清理",active.isEmpty ? "pass":"fail","没有活跃QA活动","active=\(active.count)")
   } else {record("实时活动前台创建","blocked","系统允许实时活动","该模拟器实时活动授权关闭")}
  } else {record("实时活动前台创建","blocked","iOS16.1以上","运行时不支持")}
  let folder=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
  if let data=try? JSONSerialization.data(withJSONObject:rows,options:[.prettyPrinted,.sortedKeys]) {try? data.write(to:folder.appendingPathComponent("platform-results.json"))}
 }
}

enum NativeWindowShot {
 @MainActor static func run(_ name:String) async {
  guard let scene=UIApplication.shared.connectedScenes.compactMap({$0 as? UIWindowScene}).first else {return}
  scene.requestGeometryUpdate(.iOS(interfaceOrientations:.landscapeLeft))
  try? await Task.sleep(nanoseconds:1_500_000_000)
  guard let window=scene.windows.first(where:{$0.isKeyWindow}) else {return}
  let image=UIGraphicsImageRenderer(bounds:window.bounds).image{_ in window.drawHierarchy(in:window.bounds,afterScreenUpdates:true)}
  let dir=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0].appendingPathComponent("gallery")
  try? FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
  try? image.pngData()?.write(to:dir.appendingPathComponent(name+".png"))
 }
}

enum NativeMusicKeyboardSmoke {
 @MainActor static func run() async {
  var rows:[[String:String]]=[]
  func record(_ group:String,_ name:String,_ pass:Bool,_ expected:String,_ actual:String) {
   rows.append(["id":"MK\(rows.count+1)","group":group,"name":name,"status":pass ? "pass":"fail","expected":expected,"actual":actual,"method":"隔离iOS QA包；实际AVAudioFile/AVAudioPlayer、窗口安装器及UITextField/UITextView。直接调用应用的空白触摸处理，不模拟物理点击。"])
  }
  try? await Task.sleep(nanoseconds:500_000_000)
  let engine=SensoryEngine.shared
  for sound in AmbientSoundType.allCases where sound != .off {
   let url=sound.resourceName.flatMap{Bundle.main.url(forResource:$0,withExtension:"m4a",subdirectory:"FocusMusic")}
   var decoded=false
   if let url=url, let file=try? AVAudioFile(forReading:url), let buffer=AVAudioPCMBuffer(pcmFormat:file.processingFormat,frameCapacity:2048) {
    do {try file.read(into:buffer,frameCount:min(2048,AVAudioFrameCount(file.length)));decoded=buffer.frameLength>0} catch {}
   }
   record("音乐资源",sound.displayName+"打包与解码",decoded,"内置资源可解码",url?.lastPathComponent ?? "资源缺失")
   let started=engine.setAmbientSound(sound)
   record("音乐播放",sound.displayName+"切换播放",started && engine.isAmbientSoundPlaying && engine.currentAmbientSound==sound,"单曲播放成功且选择一致","started=\(started),playing=\(engine.isAmbientSoundPlaying)")
  }
  engine.setAmbientSound(.off)
  record("音乐播放","静音/退出停止播放器",!engine.isAmbientSoundPlaying && engine.currentAmbientSound == .off,"停止且当前为off","playing=\(engine.isAmbientSoundPlaying)")
  let store=AwakeningStore.shared
  store.profile.enableVoice=false;store.profile.enableSFX=false;store.profile.enableHaptics=false
  store.applyProAccess(false)
  store.previewFocusSound(.fireplace)
  record("试听","免费状态试听会员音源",store.previewingFocusSound == .fireplace && store.ambientSound == .off && engine.isAmbientSoundPlaying,"试听播放，正式选曲不变","preview=\(String(describing:store.previewingFocusSound))")
  store.previewFocusSound(.fireplace)
  record("试听","再次点击停止",store.previewingFocusSound==nil && !engine.isAmbientSoundPlaying,"停止试听","playing=\(engine.isAmbientSoundPlaying)")
  store.applyProAccess(true);store.setAmbientSound(.rain);store.previewFocusSound(.fireplace)
  record("试听","试听保留正式选曲",store.ambientSound == .rain && engine.currentAmbientSound == .fireplace,"正式rain，试听fireplace","selected=\(store.ambientSound),actual=\(engine.currentAmbientSound)")
  store.previewFocusSound(.distantThunder)
  record("试听","切换试听音源",store.previewingFocusSound == .distantThunder && engine.currentAmbientSound == .distantThunder,"只播放新试听","actual=\(engine.currentAmbientSound)")
  store.stopFocusSoundPreview()
  record("试听","手动停止恢复原选曲",store.previewingFocusSound==nil && engine.currentAmbientSound == .rain && engine.isAmbientSoundPlaying,"恢复rain","actual=\(engine.currentAmbientSound)")
  store.previewFocusSound(.fireplace)
  let timeoutStart=Date()
  // Allow the main-actor callback one scheduling turn after its 15s deadline.
  while store.previewingFocusSound != nil && Date().timeIntervalSince(timeoutStart) < 17 {
   try? await Task.sleep(nanoseconds:100_000_000)
  }
  record("试听","真实15秒超时自动结束并恢复",store.previewingFocusSound==nil && engine.currentAmbientSound == .rain && engine.isAmbientSoundPlaying,"超时后恢复rain","preview=\(String(describing:store.previewingFocusSound)),actual=\(engine.currentAmbientSound)")
  store.previewFocusSound(.fireplace);store.setAmbientSound(.off)
  record("试听","退出取消试听",store.previewingFocusSound==nil && !engine.isAmbientSoundPlaying,"静音且取消预览","playing=\(engine.isAmbientSoundPlaying)")
  store.applyProAccess(false)
  guard let window=UIApplication.shared.connectedScenes.compactMap({$0 as? UIWindowScene}).flatMap(\.windows).first(where:{$0.isKeyWindow}) else {return}
  let installers=window.gestureRecognizers?.compactMap{$0.delegate as? BackgroundKeyboardDismissalCoordinator} ?? []
  record("键盘","根视图自动安装空白触摸监听",installers.count==1,"唯一窗口级安装器","count=\(installers.count)")
  if let coordinator=installers.first {
   let fixture=UIView(frame:CGRect(x:0,y:0,width:500,height:260));fixture.backgroundColor = .black;window.addSubview(fixture)
   let first=UITextField(frame:CGRect(x:20,y:20,width:300,height:40));first.text="QA input"
   let second=UITextField(frame:CGRect(x:20,y:70,width:300,height:40));second.keyboardType = .numberPad
   let textView=UITextView(frame:CGRect(x:20,y:120,width:300,height:60));textView.text="QA editor"
   let blank=UIView(frame:CGRect(x:340,y:10,width:150,height:230))
   for view in [first,second,textView,blank] {fixture.addSubview(view)}
   let inner=UILabel(frame:CGRect(x:0,y:0,width:20,height:20));first.addSubview(inner)
   first.becomeFirstResponder()
   record("键盘","普通输入框可获得焦点",first.isFirstResponder,"输入有效","focused=\(first.isFirstResponder)")
   let ignored=coordinator.dismissKeyboard(for:inner)
   record("键盘","点击输入框内部不收起键盘",!ignored && first.isFirstResponder,"文字/光标区域保持焦点","dismissed=\(ignored),focused=\(first.isFirstResponder)")
   coordinator.dismissKeyboard(for:blank)
   record("键盘","点击空白收起普通键盘",!first.isFirstResponder,"失去焦点","focused=\(first.isFirstResponder)")
   second.becomeFirstResponder();let focusedNumber=second.isFirstResponder;coordinator.dismissKeyboard(for:blank)
   record("键盘","数字键盘空白收起",focusedNumber && !second.isFirstResponder,"numberPad无需完成键也可收起","focusedBefore=\(focusedNumber),after=\(second.isFirstResponder)")
   textView.becomeFirstResponder();let editorFocused=textView.isFirstResponder;let editorIgnored=coordinator.dismissKeyboard(for:textView)
   record("键盘","多行输入内部不打断选择",editorFocused && !editorIgnored && textView.isFirstResponder,"多行文本保持焦点","focused=\(textView.isFirstResponder)")
   coordinator.dismissKeyboard(for:blank)
   record("键盘","多行输入空白收起",!textView.isFirstResponder,"编辑器退出焦点","focused=\(textView.isFirstResponder)")
   first.becomeFirstResponder();_=coordinator.dismissKeyboard(for:second);second.becomeFirstResponder()
   record("键盘","切换输入框正常",second.isFirstResponder && !first.isFirstResponder,"焦点移动到第二输入框","first=\(first.isFirstResponder),second=\(second.isFirstResponder)")
   coordinator.dismissKeyboard(for:blank)
   let tap=coordinator.tapRecognizer!
   record("键盘","不吞掉按钮触摸与滚动",!tap.cancelsTouchesInView && !tap.delaysTouchesBegan && !tap.delaysTouchesEnded && coordinator.gestureRecognizer(tap,shouldRecognizeSimultaneouslyWith:UIPanGestureRecognizer()),"触摸不取消、不延迟并可同时识别滚动","cancels=\(tap.cancelsTouchesInView)")
   coordinator.attach(to:window);coordinator.attach(to:window)
   let count=window.gestureRecognizers?.filter{$0 === tap}.count ?? 0
   record("键盘","重复更新不叠加识别器",count==1,"同一窗口只有一份监听","count=\(count)")
   fixture.removeFromSuperview()
  }
  let documents=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
  if let data=try? JSONSerialization.data(withJSONObject:rows,options:[.prettyPrinted,.sortedKeys]) {try? data.write(to:documents.appendingPathComponent("music-keyboard-results.json"))}
 }
}

enum NativePolishSmoke {
 @MainActor static func run() async {
  var rows:[[String:String]]=[]
  func record(_ group:String,_ name:String,_ pass:Bool,_ actual:String) {
   rows.append(["id":"D\(rows.count+1)","group":group,"name":name,"status":pass ? "pass":"fail","expected":"按声明流程与数据保护规则完成","actual":actual,"method":"独立iOS QA包；实际CoreData/UserDefaults/业务对话框状态；健康授权通过注入结果覆盖分支，不申请或读取真实健康数据。"])
  }
  let store=AwakeningStore.shared
  store.profile.enableVoice=false;store.profile.enableSFX=false;store.profile.enableHaptics=false
  store.profile.enableRandomQuest=false
  store.completeOnboarding(codename:"QA_DETAILS",pack:BuiltInCatalog.packs[0])
  let saved=store.saveWithFeedback("原生保存反馈")
  record("保存弹窗","真实本机保存成功后显示success",saved && store.systemDialog?.kind == .success && CloudPersistenceManager.shared.loadSnapshot()?.profile.codename=="QA_DETAILS","saved=\(saved)")
  store.confirmSystemDialog()
  record("保存弹窗","确认后弹窗关闭",store.systemDialog==nil,"closed=\(store.systemDialog==nil)")
  let t=store.templates[0];let n=store.templates.count
  store.confirmDeletion(title:"删除协议？",message:t.title){store.deleteTemplate(t)}
  record("删除弹窗","确认前不改动数据",store.templates.count==n && store.systemDialog?.kind == .destructive,"templates=\(store.templates.count)")
  store.cancelSystemDialog();store.confirmSystemDialog()
  record("删除弹窗","取消后旧动作失效",store.templates.contains{$0.id==t.id},"templates=\(store.templates.count)")
  var deletes=0
  store.confirmDeletion(title:"删除协议？",message:t.title){deletes+=1;store.deleteTemplate(t)}
  store.confirmSystemDialog();store.confirmSystemDialog()
  record("删除弹窗","确认删除仅执行一次",deletes==1 && !store.templates.contains{$0.id==t.id},"count=\(deletes)")
  store.applyProAccess(true)
  record("iCloud开关","新设备Pro默认不主动同步",!store.cloudSyncRequested && !store.isCloudSyncActive,"requested=\(store.cloudSyncRequested)")
  let profile=store.profile
  let on=store.setCloudSyncRequested(true)
  record("iCloud开关","主动开启后记住本机偏好",on && store.cloudSyncRequested && UserDefaults.standard.bool(forKey:"awakening.cloud.user.enabled"),"requested=\(store.cloudSyncRequested),active=\(store.isCloudSyncActive)")
  let off=store.setCloudSyncRequested(false)
  record("iCloud开关","关闭不删除本机档案",off && !store.cloudSyncRequested && store.profile==profile && CloudPersistenceManager.shared.loadSnapshot()?.profile==profile,"local archive retained")
  let prefix="awakening.health.qa."+UUID().uuidString
  var suites:[String]=[]
  func defaults(_ name:String)->UserDefaults {let key=prefix+name;suites.append(key);return UserDefaults(suiteName:key)!}
  defer {for key in suites {UserDefaults.standard.removePersistentDomain(forName:key)}}
  var calls=0
  let unavailable=HealthKitManager(defaults:defaults("unavailable"),availability:{false},authorizationRequest:{calls+=1},authorizationStatus:{.shouldRequest},refreshReadings:{})
  await unavailable.requestAuthorizationAndRefresh()
  record("健康授权","不支持设备清楚反馈且不发授权请求",calls==0 && !unavailable.isAvailable && unavailable.authorizationError != nil,unavailable.authorizationMessage)
  let firstDefaults=defaults("first")
  var refreshed=0
  let first=HealthKitManager(defaults:firstDefaults,availability:{true},authorizationRequest:{calls+=1},authorizationStatus:{.shouldRequest},refreshReadings:{refreshed+=1})
  await first.requestAuthorizationAndRefresh()
  record("健康授权","首次请求调用授权流程并刷新",calls==1 && refreshed==1 && first.hasRequestedAuthorization && !first.isRequestingAuthorization,"requests=\(calls),reads=\(refreshed)")
  record("健康授权","完成请求不伪称全部已授权",!first.authorizationMessage.contains("已授权") && first.authorizationMessage.contains("以你"),first.authorizationMessage)
  let existing=HealthKitManager(defaults:defaults("existing"),availability:{true},authorizationRequest:{},authorizationStatus:{.unnecessary},refreshReadings:{})
  await existing.requestAuthorizationAndRefresh()
  record("健康授权","系统已有权限选择时说明不重复弹窗",existing.authorizationMessage.contains("不再弹窗"),existing.authorizationMessage)
  let denied=HealthKitManager(defaults:defaults("denied"),availability:{true},authorizationRequest:{throw NSError(domain:"QA",code:1,userInfo:[NSLocalizedDescriptionKey:"授权请求失败"])},authorizationStatus:{.shouldRequest},refreshReadings:{})
  await denied.requestAuthorizationAndRefresh()
  record("健康授权","请求失败不置为完成并提示原因",!denied.hasRequestedAuthorization && denied.authorizationError != nil && !denied.isRequestingAuthorization,denied.authorizationMessage)
  var duplicateCalls=0
  let repeated=HealthKitManager(defaults:defaults("duplicate"),availability:{true},authorizationRequest:{duplicateCalls+=1;try await Task.sleep(nanoseconds:100_000_000)},authorizationStatus:{.shouldRequest},refreshReadings:{})
  async let a:Void=repeated.requestAuthorizationAndRefresh()
  async let b:Void=repeated.requestAuthorizationAndRefresh()
  _=await(a,b)
  record("健康授权","重复点击只发一次进行中的请求",duplicateCalls==1,"calls=\(duplicateCalls)")
  let restored=HealthKitManager(defaults:firstDefaults,availability:{true},authorizationRequest:{},authorizationStatus:{.unnecessary},refreshReadings:{})
  record("健康授权","重建后记住已请求状态",restored.hasRequestedAuthorization,"requested=\(restored.hasRequestedAuthorization)")
  if let window=UIApplication.shared.connectedScenes.compactMap({$0 as? UIWindowScene}).flatMap(\.windows).first(where:{$0.isKeyWindow}) {
   let field=UITextField(frame:CGRect(x:20,y:20,width:200,height:40));field.text="QA input";window.addSubview(field)
   field.becomeFirstResponder();let before=field.isFirstResponder
   store.saveWithFeedback("保存时收起键盘")
   record("键盘与弹窗","保存弹窗出现前结束编辑",before && !field.isFirstResponder && store.systemDialog?.kind == .success,"before=\(before),after=\(field.isFirstResponder)")
   store.cancelSystemDialog();field.becomeFirstResponder();let beforeDelete=field.isFirstResponder
   store.confirmDeletion(title:"确认删除？",message:"QA",action:{})
   record("键盘与弹窗","删除确认出现前结束编辑",beforeDelete && !field.isFirstResponder && store.systemDialog?.kind == .destructive,"before=\(beforeDelete),after=\(field.isFirstResponder)")
   field.removeFromSuperview()
  }
  store.applyProAccess(false);store.cancelSystemDialog()
  let path=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0].appendingPathComponent("polish-results.json")
  if let data=try? JSONSerialization.data(withJSONObject:rows,options:[.prettyPrinted,.sortedKeys]) {try? data.write(to:path)}
 }
}
