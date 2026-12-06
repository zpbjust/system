import Foundation

struct QAResult: Codable {
    var id: String
    var group: String
    var name: String
    var status: String
    var expected: String
    var actual: String
    var method: String = "实际 Swift 业务源码执行；仅存储、通知、音效为隔离替身"
}

@main struct LogicTests {
    @MainActor static func main() async throws {
        var results: [QAResult] = []
        func record(_ group: String, _ name: String, _ expected: String, _ pass: Bool, _ actual: String) {
            results.append(QAResult(id: String(format: "L%03d", results.count + 1), group: group, name: name, status: pass ? "pass" : "fail", expected: expected, actual: actual))
        }
        func fresh(_ pack: Int = 0) -> AwakeningStore {
            CloudPersistenceManager.shared.snapshot = nil
            let store = AwakeningStore()
            store.profile.enableVoice = false
            store.profile.enableSFX = false
            store.profile.enableHaptics = false
            store.profile.enableRandomQuest = false
            store.completeOnboarding(codename: "QA 宿主", pack: BuiltInCatalog.packs[pack])
            return store
        }
        func finish(_ s: AwakeningStore, _ index: Int = 0, note: String = "QA 完成记录") {
            s.selectMission(at: index); s.acceptCurrentMission(); s.openConfirmPhase(); s.completeCurrentMission(note: note)
        }
        func yesterday(_ s: AwakeningStore, offset: Int = -1) -> String {
            s.logicalDateKey(for: Calendar.current.date(byAdding: .day, value: offset, to: Date())!)
        }
        func check(_ group: String, _ name: String, _ expected: String, _ body: (AwakeningStore) -> (Bool, String)) {
            let (pass, actual) = body(fresh())
            record(group, name, expected, pass, actual)
        }
        if !CommandLine.arguments.contains("--release-iap") {
            record("目录与模型", "内置资源数量", "4 协议包、18 模板、30 支线、10 主线、10 成就", BuiltInCatalog.packs.count == 4 && BuiltInCatalog.extraDailyTemplates.count == 18 && BuiltInCatalog.randomQuests.count == 30 && BuiltInCatalog.defaultMainQuests.count == 10 && BuiltInCatalog.defaultAchievements.count == 10, "\(BuiltInCatalog.packs.count)/\(BuiltInCatalog.extraDailyTemplates.count)/\(BuiltInCatalog.randomQuests.count)/\(BuiltInCatalog.defaultMainQuests.count)/\(BuiltInCatalog.defaultAchievements.count)")
            for (difficulty, exp, coins, attr) in [(MissionDifficulty.light,10,5,1),(.standard,30,10,2),(.challenge,50,20,3)] {
                record("目录与模型", "难度奖励：\(difficulty.rawValue)", "\(exp) EXP / \(coins) 积分 / \(attr) 属性", difficulty.expReward == exp && difficulty.coinReward == coins && difficulty.attrReward == attr, "\(difficulty.expReward)/\(difficulty.coinReward)/\(difficulty.attrReward)")
            }
            for (level,title) in [(1,"初醒者"),(2,"行动者"),(5,"执序者"),(10,"掌控者"),(20,"破界者"),(35,"觉醒者")] {
                var p = HostProfile(); p.level = level
                record("目录与模型", "Lv.\(level) 段位和升级阈值", "\(title)，阈值 \(100+(level-1)*25)", p.rankTitle == title && p.expNeededForNextLevel() == 100+(level-1)*25, "\(p.rankTitle) / \(p.expNeededForNextLevel())")
            }
            for i in BuiltInCatalog.packs.indices {
                let s = fresh(i)
                record("引导绑定", "绑定协议包 \(i+1)", "3 每日协议，完成引导并关闭浮层", s.dailyMissions.count == 3 && s.profile.hasCompletedOnboarding && s.activeOverlay == .none, "\(s.dailyMissions.count) 项 / \(s.profile.codename) / \(s.activeOverlay)")
            }
            check("引导绑定", "代号去首尾空白", "测试宿主", { s in s.completeOnboarding(codename: "  测试宿主 \n", pack: BuiltInCatalog.packs[0]); return (s.profile.codename == "测试宿主", s.profile.codename) })
            check("引导绑定", "代号最多 12 字", "不超过 12 字", { s in s.completeOnboarding(codename: String(repeating: "字", count: 30), pack: BuiltInCatalog.packs[0]); return (s.profile.codename.count <= 12, "长度 \(s.profile.codename.count)") })
            check("任务闭环", "接取任务", "pending → accepted", { s in s.acceptCurrentMission(); return (s.currentMission?.status == .accepted, "\(String(describing:s.currentMission?.status))") })
            check("任务闭环", "核验取消保留执行状态", "accepted / brief", { s in s.acceptCurrentMission(); s.openConfirmPhase(); s.cancelConfirmPhase(); return (s.currentMission?.status == .accepted && s.phase == .brief, "\(s.phase) / \(String(describing:s.currentMission?.status))") })
            check("任务闭环", "完成奖励与备注", "奖励只加一次、备注去空白、记录时间", { s in let m = s.currentMission!; let coins = s.profile.coins; let attr = s.profile.attributes[m.attribute]!; finish(s,note:"  已完成 \n"); return (s.profile.coins == coins+m.coinReward && s.profile.attributes[m.attribute] == attr+m.attrReward && s.currentMission?.note == "已完成" && s.currentMission?.completedAt != nil, "积分 \(s.profile.coins)，备注 \(s.currentMission!.note)") })
            check("任务闭环", "重复提交不重发奖励", "经验与积分不变", { s in finish(s); let p = s.profile; s.completeCurrentMission(note:"重复"); return (s.profile == p, "总 EXP \(s.profile.totalExp)") })
            check("任务闭环", "已完成任务不能重新接取后刷奖励", "再次接取不改变 completed，不重复奖励", { s in finish(s); let exp = s.profile.totalExp; s.acceptCurrentMission(); s.completeCurrentMission(note:"再次"); return (s.profile.totalExp == exp, "EXP \(exp) → \(s.profile.totalExp)") })
            check("任务闭环", "所有每日完成的全勤奖励", "任务 EXP 总和 +20、积分总和 +10", { s in let exp = s.dailyMissions.reduce(0){$0+$1.expReward}; let coins = s.dailyMissions.reduce(0){$0+$1.coinReward}; for i in s.dailyMissions.indices {finish(s,i)}; return (s.profile.totalExp == exp+20 && s.profile.coins == 80+coins+10, "EXP \(s.profile.totalExp)，积分 \(s.profile.coins)") })
            check("任务闭环", "全勤加成当日仅一次", "重复提交和回看不追加奖励", { s in for i in s.dailyMissions.indices {finish(s,i)}; let p=s.profile; s.completeCurrentMission(note:""); s.advanceToNextMission(); return (p==s.profile && s.phase == .allDone,"EXP \(s.profile.totalExp) / \(s.phase)") })
            check("任务闭环", "EXP 进位升级", "99 +30 → Lv.2 /29 EXP", { s in s.profile.currentExp=99; finish(s); return (s.profile.level==2 && s.profile.currentExp==29,"Lv.\(s.profile.level) / \(s.profile.currentExp)") })
            check("任务闭环", "越界选取安全", "不改变选中任务", { s in let id=s.currentMission?.id; s.selectMission(at:-1); s.selectMission(at:999); return (s.currentMission?.id==id,"\(s.selectedIndex)") })
            check("任务闭环", "空序列接取与提交安全", "不发奖励不崩溃", { s in s.todayInstances=[]; s.acceptCurrentMission(); s.completeCurrentMission(note:""); return (s.profile.totalExp==0,"EXP \(s.profile.totalExp)") })
            check("任务闭环", "完成记录限 60 字", "备注不超过 60 字", { s in finish(s,note:String(repeating:"记",count:100)); return (s.currentMission!.note.count<=60,"长度 \(s.currentMission!.note.count)") })
            check("支线", "支线不进入每日分母", "3 每日 +1 支线", { s in s.profile.enableRandomQuest=true;s.regenerateTodayInstances();return (s.dailyMissions.count==3 && s.visibleMissions.count==4,"\(s.dailyMissions.count)/\(s.visibleMissions.count)") })
            check("支线", "支线关闭隐藏保留数据", "关=3，开=4", { s in s.profile.enableRandomQuest=true;s.regenerateTodayInstances();s.profile.enableRandomQuest=false;let n=s.visibleMissions.count;s.profile.enableRandomQuest=true;return (n==3 && s.visibleMissions.count==4,"\(n) → \(s.visibleMissions.count)") })
            check("支线", "支线独立奖励且不启动连胜", "15 EXP/10 积分、每日完成0、连胜0", { s in s.profile.enableRandomQuest=true;s.regenerateTodayInstances();finish(s,3);return (s.profile.totalExp==15 && s.profile.coins==90 && s.completedDailyCount==0 && s.profile.streakDays==0,"\(s.profile.totalExp)/\(s.profile.coins)/\(s.completedDailyCount)/\(s.profile.streakDays)") })
            check("日期与连胜", "04:00 前后逻辑日", "03:59 归昨天，04:00 归今天", { s in let cal=Calendar.current;let d=cal.date(from:DateComponents(year:2026,month:12,day:6,hour:3,minute:59))!;let e=cal.date(from:DateComponents(year:2026,month:12,day:6,hour:4))!;return (s.logicalDateKey(for:d)=="2026-12-05" && s.logicalDateKey(for:e)=="2026-12-06","\(s.logicalDateKey(for:d)) → \(s.logicalDateKey(for:e))") })
            check("日期与连胜", "首次完成启动连胜", "streak=1 / max=1", { s in finish(s);return (s.profile.streakDays==1 && s.profile.maxStreakDays==1,"\(s.profile.streakDays)/\(s.profile.maxStreakDays)") })
            check("日期与连胜", "新一天未完成不提前增加连胜", "昨天完成、今天未完成仍为1天", { s in finish(s);s.profile.lastActiveDateKey=yesterday(s);s.checkDayRolloverIfNeeded();return (s.profile.streakDays==1,"实际 \(s.profile.streakDays) 天") })
            check("日期与连胜", "跨多日未打卡应断连", "间隔4天，不延续旧连胜", { s in finish(s);s.profile.streakDays=5;s.profile.shieldCount=0;s.profile.lastActiveDateKey=yesterday(s,offset:-4);s.checkDayRolloverIfNeeded();return (s.profile.streakDays==0,"实际 \(s.profile.streakDays) 天") })
            check("日期与连胜", "单日漏签自动保护", "streak保持5，保护卡减1，历史标记", { s in s.profile.streakDays=5;s.profile.shieldCount=2;s.profile.lastActiveDateKey=yesterday(s);let key=s.profile.lastActiveDateKey;s.checkDayRolloverIfNeeded();return (s.profile.streakDays==5 && s.profile.shieldCount==1 && s.dailyRecords.first(where:{$0.dateKey==key})?.usedShield==true,"连胜 \(s.profile.streakDays)，卡 \(s.profile.shieldCount)") })
            check("日期与连胜", "保护卡关闭不消耗且断连", "streak0 / card2", { s in s.profile.streakDays=5;s.profile.shieldCount=2;s.profile.autoUseShield=false;s.profile.lastActiveDateKey=yesterday(s);s.checkDayRolloverIfNeeded();return (s.profile.streakDays==0 && s.profile.shieldCount==2,"\(s.profile.streakDays)/\(s.profile.shieldCount)") })
            check("日期与连胜", "刷新重置任务与操作阶段", "每日 pending，brief", { s in finish(s);s.profile.lastActiveDateKey=yesterday(s);s.checkDayRolloverIfNeeded();return (s.dailyMissions.allSatisfy{$0.status == .pending} && s.phase == .brief,"\(s.completedDailyCount) completed / \(s.phase)") })
            check("日期与连胜", "跨日归档支线奖励", "历史包含额外15 EXP/10积分", { s in s.profile.enableRandomQuest=true;s.regenerateTodayInstances();finish(s,3);s.profile.lastActiveDateKey=yesterday(s);let key=s.profile.lastActiveDateKey;s.checkDayRolloverIfNeeded();let r=s.dailyRecords.first{$0.dateKey==key};return (r?.earnedExp==15 && r?.earnedCoins==10,"归档 EXP \(r?.earnedExp ?? -1) / 积分 \(r?.earnedCoins ?? -1)") })
            check("协议管理", "新增协议立即进入今日", "新任务待接取、奖励按难度", { s in let t=BuiltInCatalog.extraDailyTemplates[0];s.saveTemplate(t,isNew:true);let m=s.todayInstances.first{$0.templateID==t.id};return (s.templates.count==4 && m?.expReward==30 && m?.status == .pending,"\(s.templates.count) templates / \(m?.expReward ?? -1) EXP") })
            check("协议管理", "非当日频率不加入今天", "不生成实例", { s in var t=BuiltInCatalog.extraDailyTemplates[0];t.repeatWeekdays=[s.logicalWeekday()%7+1];s.saveTemplate(t,isNew:true);return (!s.todayInstances.contains{$0.templateID==t.id},"实例 \(s.todayInstances.filter{$0.templateID==t.id}.count)") })
            check("协议管理", "编辑未完成协议同步名称奖励", "名称更新，挑战50 EXP", { s in var t=s.templates[0];t.title="QA 编辑";t.difficulty = .challenge;s.saveTemplate(t,isNew:false);let m=s.todayInstances.first{$0.templateID==t.id};return (m?.title=="QA 编辑" && m?.expReward==50,"\(m!.title)/\(m!.expReward)") })
            check("协议管理", "编辑频率排除今天应移出今日", "未完成任务不再显示", { s in var t=s.templates[0];t.repeatWeekdays=[s.logicalWeekday()%7+1];s.saveTemplate(t,isNew:false);return (!s.dailyMissions.contains{$0.templateID==t.id},"仍有 \(s.dailyMissions.filter{$0.templateID==t.id}.count) 条") })
            check("协议管理", "暂停与恢复未完成协议", "实例数3 → 2 → 3", { s in let t=s.templates[0];s.toggleTemplateActive(t);let n=s.dailyMissions.count;s.toggleTemplateActive(t);return (n==2 && s.dailyMissions.count==3,"\(n) → \(s.dailyMissions.count)") })
            check("协议管理", "删除已完成协议保留当日记录", "模板删除、已完成实例保留", { s in let id=s.currentMission!.templateID!;let t=s.templates.first{$0.id==id}!;finish(s);s.deleteTemplate(t);return (!s.templates.contains{$0.id==id} && s.todayInstances.contains{$0.templateID==id && $0.status == .completed},"模板 \(s.templates.count)，已完成 \(s.completedDailyCount)") })
            check("协议管理", "免费上限与PRO上限判断", "免费4条阻止，PRO允许", { s in s.saveTemplate(BuiltInCatalog.extraDailyTemplates[0],isNew:true);return (!s.canAddMoreProtocols(isPro:false) && s.canAddMoreProtocols(isPro:true),"free=\(s.canAddMoreProtocols(isPro:false)), pro=\(s.canAddMoreProtocols(isPro:true))") })
            check("协议管理", "暂停协议重新启用应检查免费上限", "4启用时暂停的第5条不可直接恢复", { s in var t=BuiltInCatalog.extraDailyTemplates[0];t.isActive=false;s.saveTemplate(t,isNew:true);s.saveTemplate(BuiltInCatalog.extraDailyTemplates[1],isNew:true);s.toggleTemplateActive(t);return (s.templates.filter(\.isActive).count<=4,"启用数 \(s.templates.filter(\.isActive).count)") })
            check("商城", "积分不足不扣费", "失败，积分80不变", { s in let ok=s.redeemReward(s.rewards.last!);return (!ok && s.profile.coins==80 && s.redemptions.isEmpty,"\(ok) / \(s.profile.coins)") })
            check("商城", "兑换扣费与交易记录", "成功，80-50=30，1记录，解锁成就", { s in let ok=s.redeemReward(s.rewards[0]);return (ok && s.profile.coins==30 && s.redemptions.count==1 && s.achievements.first{$0.id=="ach_store_1"}!.isUnlocked,"\(ok) / \(s.profile.coins) / \(s.redemptions.count)") })
            check("商城", "新增奖励最低10积分", "空名拒绝；有效名去空白且最低10", { s in let n=s.rewards.count;s.addReward(title:" ",cost:0,note:"");s.addReward(title:" QA奖励 ",cost:-10,note:"");return (s.rewards.count==n+1 && s.rewards.last?.costCoins==10 && s.rewards.last?.title=="QA奖励","\(s.rewards.last!.title)/\(s.rewards.last!.costCoins)") })
            check("商城", "自定义奖励删除", "删除后不存在", { s in let r=s.rewards[0];s.deleteReward(r);return (!s.rewards.contains{$0.id==r.id},"剩余 \(s.rewards.count)") })
            check("商城", "免费奖励数量与PRO限制", "4条免费不可加，PRO可加", { s in return (!s.canAddMoreRewards(isPro:false) && s.canAddMoreRewards(isPro:true),"\(s.rewards.count) 条") })
            check("商城", "保护卡正常兑换", "积分200→100，卡1→2", { s in s.profile.coins=200;let ok=s.buyShield();return (ok && s.profile.coins==100 && s.profile.shieldCount==2,"\(ok) / \(s.profile.coins) / \(s.profile.shieldCount)") })
            check("商城", "保护卡持有上限", "3张时不扣费不增加", { s in s.profile.coins=200;s.profile.shieldCount=3;let ok=s.buyShield();return (!ok && s.profile.coins==200 && s.profile.shieldCount==3,"\(ok) / \(s.profile.coins) / \(s.profile.shieldCount)") })
            check("商城", "保护卡积分不足", "不扣费不增加", { s in let ok=s.buyShield();return (!ok && s.profile.coins==80 && s.profile.shieldCount==1,"\(ok) / \(s.profile.coins)") })
            check("主线与成就", "不达标主线不可领取", "无额外奖励", { s in s.claimMainQuest(s.mainQuests[0]);return (s.profile.totalExp==0 && !s.mainQuests[0].isClaimed,"\(s.mainQuests[0].isClaimed)") })
            check("主线与成就", "主线达标领取与幂等", "奖励一次，标记已领", { s in let q=s.mainQuests.first{$0.targetType == .totalCompleted}!;s.profile.totalCompletedCount=q.targetValue;s.claimMainQuest(q);let p=s.profile;s.claimMainQuest(q);return (s.profile==p && s.profile.totalExp==q.expReward && s.mainQuests.first{$0.id==q.id}!.isClaimed,"EXP \(s.profile.totalExp)") })
            check("主线与成就", "等级未解锁时不可提前领取", "Lv.1不能领取Lv.8任务", { s in let q=s.mainQuests.last!;s.profile.maxStreakDays=30;s.claimMainQuest(q);return (!s.mainQuests.last!.isClaimed,"已领取 \(s.mainQuests.last!.isClaimed)") })
            check("主线与成就", "领取升级后称号不丢失", "获得并保留主线奖励称号", { s in let q=s.mainQuests.first{$0.targetType == .totalCompleted}!;s.profile.totalCompletedCount=q.targetValue;s.profile.currentExp=99;s.claimMainQuest(q);return (s.profile.activeTitle==q.titleReward,"预期 \(q.titleReward)，实际 \(s.profile.activeTitle)") })
            check("主线与成就", "初次绑定与首任务成就", "首次觉醒、第一束信号解锁", { s in finish(s);return (s.achievements.first{$0.id=="ach_awaken"}!.isUnlocked && s.achievements.first{$0.id=="ach_first_done"}!.isUnlocked,"首任务成就 \(s.achievements.first{$0.id=="ach_first_done"}!.isUnlocked)") })
            check("主线与成就", "已解锁称号佩戴", "佩戴生效并保存", { s in s.equipTitle("初醒者");return (s.profile.activeTitle=="初醒者" && CloudPersistenceManager.shared.snapshot?.profile.activeTitle=="初醒者",s.profile.activeTitle) })
            check("备份与恢复", "JSON完整往返", "保存全部档案并恢复", { s in finish(s);s.profile.codename="备份QA";let text=s.exportBackupJSON()!;s.profile.codename="已改变";let ok=s.importBackupJSON(text);return (ok && s.profile.codename=="备份QA" && s.completedDailyCount==1,"\(ok) / \(s.profile.codename) / \(s.completedDailyCount)") })
            check("备份与恢复", "无效JSON拒绝", "false且档案不变", { s in let p=s.profile;let ok=s.importBackupJSON("{not json");return (!ok && s.profile==p,"\(ok)") })
            check("备份与恢复", "删除全部奖励后重新加载", "保持空列表，不恢复示例奖励", { s in s.rewards=[];s.save();s.loadFromPersistence();return (s.rewards.isEmpty,"重新加载后 \(s.rewards.count) 条") })
            check("备份与恢复", "拒绝未知备份版本", "schemaVersion999不可导入", { s in var snap=CloudPersistenceManager.shared.snapshot!;snap.schemaVersion=999;let ok=s.importBackupJSON(CloudPersistenceManager.shared.exportJSON(snap)!);return (!ok,"接受未知版本 \(ok)") })
            check("备份与恢复", "拒绝负余额损坏备份", "负积分备份拒绝或规范化", { s in var snap=CloudPersistenceManager.shared.snapshot!;snap.profile.coins = -100;let ok=s.importBackupJSON(CloudPersistenceManager.shared.exportJSON(snap)!);return (!ok || s.profile.coins>=0,"导入 \(ok)，余额 \(s.profile.coins)") })
            check("备份与恢复", "拒绝重复历史日期", "历史日期唯一，避免热力图崩溃", { s in finish(s);var snap=CloudPersistenceManager.shared.snapshot!;snap.dailyRecords.append(snap.dailyRecords[0]);let ok=s.importBackupJSON(CloudPersistenceManager.shared.exportJSON(snap)!);let keys=s.dailyRecords.map(\.dateKey);return (!ok || Set(keys).count==keys.count,"\(keys.count)记录 / \(Set(keys).count)日期") })
            check("Siri", "关键词匹配正确任务", "只完成运动任务", { s in let text=s.completeMissionByTitleQuery("运动");return (s.completedDailyCount==1 && s.dailyMissions.first{$0.title.contains("运动")}?.status == .completed,text) })
            check("Siri", "未知关键词不能结算其他任务", "无匹配时拒绝，不发奖励", { s in let text=s.completeMissionByTitleQuery("不存在的项目XYZ");return (s.completedDailyCount==0,text) })
            check("Siri", "空关键词默认完成下一条", "仅完成1条", { s in let text=s.completeMissionByTitleQuery("");return (s.completedDailyCount==1,text) })
            check("设置与外观", "全部主题与语音可编码恢复", "4主题4人格完整往返", { s in var ok=true;for theme in CyberThemeID.allCases {s.profile.themeID=theme;for voice in VoicePersona.allCases {s.profile.voicePersona=voice;let text=s.exportBackupJSON()!;ok = ok && s.importBackupJSON(text) && s.profile.themeID==theme && s.profile.voicePersona==voice}};return (ok,"16组配置往返 \(ok)") })
            check("设置与外观", "提醒和感官配置持久化", "开关及提醒时刻保持", { s in s.profile.reminderEnabled=true;s.profile.reducedMotion=true;s.profile.morningReminderHour=10;s.save();s.loadFromPersistence();return (s.profile.reminderEnabled && s.profile.reducedMotion && s.profile.morningReminderHour==10,"\(s.profile.reminderEnabled)/\(s.profile.reducedMotion)/\(s.profile.morningReminderHour)") })
        }
        check("VIP权益", "月度稳定器只发一次", "同月重复刷新不增发，次月发放1张", { s in
            s.profile.shieldCount=0
            let formatter=ISO8601DateFormatter()
            let first=formatter.date(from:"2026-10-10T08:00:00Z")!, second=formatter.date(from:"2026-11-10T08:00:00Z")!
            s.applyProAccess(true,now:first); s.applyProAccess(true,now:first)
            let once=s.profile.shieldCount
            s.applyProAccess(true,now:second)
            return (once==1 && s.profile.shieldCount==2,"同月\(once)，次月\(s.profile.shieldCount)")
        })
        check("VIP权益", "到期保留成长档案", "等级积分任务不变，恢复默认语音", { s in
            finish(s);s.profile.themeID = .violet;s.profile.voicePersona = .royal
            s.applyProAccess(true);let exp=s.profile.totalExp,coins=s.profile.coins
            s.applyProAccess(false)
            return (!s.hasProAccess && s.effectiveVoicePersona == .calm && s.profile.totalExp==exp && s.profile.coins==coins && s.profile.themeID == .violet,"权益到期后档案保持")
        })
        check("VIP权益", "稳定器赠送遵守持有上限", "最多3张且免费不赠送", { s in
            s.profile.shieldCount=3;s.applyProAccess(false);s.applyProAccess(true)
            return (s.profile.shieldCount==3,"持有\(s.profile.shieldCount)张")
        })
        let debugKey="awakening.debug.pro.unlocked"
        UserDefaults.standard.removeObject(forKey:debugKey)
        let manager=RCPurchaseManager.shared
        record("内购", "初始无PRO权益", "hasPremium=false", !manager.hasPremium, "\(manager.hasPremium)")
        do {try await manager.restorePurchases();record("内购","没有购买时恢复","保持免费",!manager.hasPremium,"\(manager.hasPremium)")} catch {
            #if DEBUG && QA_SIMULATED_PURCHASES
            record("内购","没有购买时恢复","模拟恢复可用",false,error.localizedDescription)
            #else
            record("内购","Release无购买服务恢复","明确报错且不解锁",!manager.hasPremium && !manager.isRestoring,error.localizedDescription)
            #endif
        }
        for id in RCConfiguration.ProductIDs.all {
            do {try await manager.purchase(productID:id)
                #if DEBUG && QA_SIMULATED_PURCHASES
                record("内购","Debug模拟购买 \(id)","解锁并清除忙碌状态",manager.hasPremium && !manager.isPurchasing,"PRO=\(manager.hasPremium), busy=\(manager.isPurchasing)")
                #else
                record("内购","Release无SDK购买 \(id)","失败且不解锁",false,"意外成功")
                #endif
            } catch {
                #if DEBUG && QA_SIMULATED_PURCHASES
                record("内购","Debug模拟购买 \(id)","购买模拟成功",false,error.localizedDescription)
                #else
                record("内购","Release无SDK购买 \(id)","失败且不解锁",!manager.hasPremium && !manager.isPurchasing,error.localizedDescription)
                #endif
            }
        }
        #if DEBUG && QA_SIMULATED_PURCHASES
        do {try await manager.restorePurchases();record("内购","Debug恢复已购买权益","恢复PRO且结束恢复状态",manager.hasPremium && !manager.isRestoring,"\(manager.hasPremium)/\(manager.isRestoring)")} catch {record("内购","Debug恢复已购买权益","成功",false,error.localizedDescription)}
        UserDefaults.standard.removeObject(forKey:debugKey)
        do {try await manager.restorePurchases();record("内购","Debug无权益记录恢复","回到免费",!manager.hasPremium,"\(manager.hasPremium)")} catch {}
        do {try await manager.purchase(productID:"invalid-product");record("内购","Debug拒绝未知商品ID","抛错且不解锁",false,"未知商品也解锁PRO")} catch {record("内购","Debug拒绝未知商品ID","抛错",true,error.localizedDescription)}
        check("修复回归", "未接取任务不可直接结算", "保持pending且0EXP", { s in s.completeCurrentMission(note:"");return (s.currentMission?.status == .pending && s.profile.totalExp==0,"\(s.profile.totalExp) EXP") })
        check("修复回归", "第二天首个任务才递增连胜", "进入次日1天，首完成后2天", { s in finish(s);s.profile.lastActiveDateKey=yesterday(s);s.checkDayRolloverIfNeeded();let before=s.profile.streakDays;finish(s);finish(s,1);return (before==1 && s.profile.streakDays==2,"\(before) → \(s.profile.streakDays)") })
        check("修复回归", "多日保护逐日消耗并断连", "3个空窗日用尽2卡，连胜归零", { s in finish(s);s.profile.streakDays=5;s.profile.shieldCount=2;s.profile.lastActiveDateKey=yesterday(s,offset:-4);s.checkDayRolloverIfNeeded();return (s.profile.streakDays==0 && s.profile.shieldCount==0 && s.dailyRecords.filter(\.usedShield).count==2,"连胜\(s.profile.streakDays)/卡\(s.profile.shieldCount)/保护日\(s.dailyRecords.filter(\.usedShield).count)") })
        check("修复回归", "已完成模板编辑不改写历史", "已完成标题与奖励保持原样", { s in let id=s.currentMission!.templateID!;finish(s);let completed=s.currentMission!;var t=s.templates.first{$0.id==id}!;t.title="不同名称";t.difficulty = .challenge;s.saveTemplate(t,isNew:false);return (s.todayInstances.first{$0.templateID==id}==completed,"\(s.todayInstances.first{$0.templateID==id}!.title)") })
        check("修复回归", "PRO恢复第5条启用协议", "显式PRO可启用5条", { s in var t=BuiltInCatalog.extraDailyTemplates[0];t.isActive=false;s.saveTemplate(t,isNew:true);s.saveTemplate(BuiltInCatalog.extraDailyTemplates[1],isNew:true);let ok=s.toggleTemplateActive(t,isPro:true);return (ok && s.templates.filter(\.isActive).count==5,"\(ok)/\(s.templates.filter(\.isActive).count)") })
        check("修复回归", "新增协议入口也校验免费额度", "第5条活跃任务拒绝", { s in s.saveTemplate(BuiltInCatalog.extraDailyTemplates[0],isNew:true);let ok=s.saveTemplate(BuiltInCatalog.extraDailyTemplates[1],isNew:true);return (!ok && s.templates.filter(\.isActive).count==4,"\(ok)/\(s.templates.count)") })
        check("修复回归", "奖励编辑保留身份并持久化", "同一ID、数量不变、名称积分备注更新", { s in let item=s.rewards[0],count=s.rewards.count;let ok=s.updateReward(item,title:" QA修改 ",cost:20,note:"修改备注");s.loadFromPersistence();let r=s.rewards.first{$0.id==item.id};return (ok && s.rewards.count==count && r?.title=="QA修改" && r?.costCoins==20 && r?.note=="修改备注","\(r!.title)/\(r!.costCoins)") })
        check("修复回归", "奖励变价后拒绝旧确认数据", "旧奖励快照不可直接扣款", { s in let item=s.rewards[0];_ = s.updateReward(item,title:item.title,cost:70,note:item.note);let ok=s.redeemReward(item);return (!ok && s.profile.coins==80,"兑换\(ok)，余额\(s.profile.coins)") })
        check("修复回归", "被删除奖励不可兑换", "不扣费不生成记录", { s in let item=s.rewards[0];s.deleteReward(item);let ok=s.redeemReward(item);return (!ok && s.profile.coins==80 && s.redemptions.isEmpty,"\(ok)/\(s.profile.coins)") })
        check("修复回归", "无效备份不会覆盖原档案", "原始快照完全保持", { s in let before=CloudPersistenceManager.shared.snapshot!;var invalid=before;invalid.profile.level=0;let ok=s.importBackupJSON(CloudPersistenceManager.shared.exportJSON(invalid)!);return (!ok && CloudPersistenceManager.shared.snapshot==before,"拒绝\(!ok)") })
        check("修复回归", "重复任务ID备份被拒绝", "同ID任务不导入", { s in var snap=CloudPersistenceManager.shared.snapshot!;snap.todayInstances.append(snap.todayInstances[0]);let ok=s.importBackupJSON(CloudPersistenceManager.shared.exportJSON(snap)!);return (!ok,"接受\(ok)") })
        check("修复回归", "模板字段统一限制", "名称20/代号4/描述60", { s in var t=BuiltInCatalog.extraDailyTemplates[0];t.title=String(repeating:"名",count:30);t.shortCode=String(repeating:"码",count:10);t.detail=String(repeating:"描",count:90);s.saveTemplate(t,isNew:true);let value=s.templates.first{$0.id==t.id}!;return (value.title.count==20 && value.shortCode.count==4 && value.detail.count==60,"\(value.title.count)/\(value.shortCode.count)/\(value.detail.count)") })
        let cancelled=Task { try await manager.purchase(productID:RCConfiguration.ProductIDs.monthly) }
        await Task.yield();cancelled.cancel()
        do {try await cancelled.value;record("修复回归","取消模拟购买不解锁","抛出取消且仍免费",false,"意外解锁")}
        catch {record("修复回归","取消模拟购买不解锁","仍免费且忙碌复位",!manager.hasPremium && !manager.isPurchasing,"PRO=\(manager.hasPremium),busy=\(manager.isPurchasing)")}
        #endif
        UserDefaults.standard.removeObject(forKey:debugKey)
        let output=CommandLine.arguments.dropFirst().first ?? "qa-results.json"
        let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys]
        try encoder.encode(results).write(to:URL(fileURLWithPath:output))
        print("Executed \(results.count) checks: \(results.filter{$0.status=="pass"}.count) passed; \(results.filter{$0.status=="fail"}.count) failed")
        for r in results where r.status=="fail" {print("FAIL \(r.id) \(r.name): \(r.actual)")}
    }
}
