import json
from pathlib import Path
out=Path(__file__).parent
zh='习惯,打卡,自律,养成,每日计划,待办清单,目标管理,成长记录,签到,积分奖励,等级,赛博,RPG,阅读,运动,喝水提醒,连续天数,热力图,复盘,个人提升,离线,生活规划,学习,成就,小组件,语音播报'
en='habit,tracker,rpg,routine,daily,streak,goal,checkin,reward,selfcare,focus,offline,progress,reminders'
zhdesc='''把日常行动，变成一次次现实升级。

觉醒是一款横屏使用的赛博任务打卡工具。进入全息终端，接取属于你的每日协议，完成行动后获得经验、积分和属性成长。没有公开排行榜，也无需注册应用账号，专注自己的进步。

【接取任务，完成结算】
用阅读、运动、喝水等内置协议开始，也能自定义任务、难度、执行日期与完成备注。任务先接取，再确认结算；累计经验提升等级，五维属性展示行动方向。

【用行动换取现实犒劳】
为自己设置奖励和积分价格，完成任务赚积分，再兑换一杯咖啡或一段休息时间。奖励由你自己安排，积分不能兑换现金，也不构成平台提供的实物奖品。

【看见连续的努力】
连接矩阵记录完成情况与备注，阶段试炼和成就称号提供成长目标。连接稳定器可在漏签日保护连续记录，具体以应用规则为准。支持本地提醒、Siri 快捷指令和桌面小组件。

【完整免费闭环，按需解锁 Pro】
免费版支持最多同时启用 4 条每日协议、4 个自定奖励、近 30 天历史、默认青蓝主题和基础语音。
Pro 解锁无限协议和奖励、暗紫/琥珀金/翡翠主题、多套设备合成语音人格及全流程播报、全年矩阵、成长战报分享、iCloud 同步，并每月赠送 1 张连接稳定器（持有上限 3 张）。历史档案保存在本机；iCloud 同步需要有效权益、Apple 账号及网络条件。

【购买说明】
Pro 提供月度自动续订、年度自动续订和一次购买终身解锁。中国大陆基准定价为月度 ¥5、年度 ¥12、终身 ¥18；各地区显示价格及可用性以 App Store 为准。订阅费用由 Apple 账户收取，除非在当前周期结束前至少 24 小时取消，否则将自动续期。可以在 Apple 订阅设置管理或取消，卸载应用不会取消订阅。购买页提供恢复购买。

支持 iPhone 和 iPad，最低 iOS 16。当前应用界面为简体中文。基础打卡和本地档案可离线使用；商品加载、购买、恢复及 iCloud 同步需要联网。

隐私政策：https://www.doudousoftware.com/awakening_privacy_policy_chinese.html
使用条款：https://www.apple.com/legal/internet-services/itunes/dev/stdeula/'''
endesc='''Turn everyday actions into a personal progression system.

IMPORTANT: The app interface and narration are currently in Simplified Chinese.

Awakening is a landscape habit and task tracker for iPhone and iPad. Enter a cyber terminal, accept daily protocols, complete real actions, and earn experience, points and attributes. No app account or public leaderboard is required.

ACCEPT. ACT. LEVEL UP.
Start with reading, exercise and water protocols, or create your own tasks with difficulty, scheduled days and completion notes. Accept a task before confirming completion. Build experience and see five areas of personal growth.

PERSONAL REWARDS
Set rewards and point prices for yourself. Earn points through completed tasks, then redeem a coffee break or another reward you arrange. Points have no cash value, and the app does not supply physical prizes.

A RECORD OF YOUR EFFORT
See completion history and notes, pursue milestones and achievement titles, and protect a missed-day streak with a stabilizer under the app rules. Local reminders, Siri Shortcuts and a widget help you return to your protocols.

FREE AND PRO
Free includes up to four active daily protocols, four custom rewards, 30 days of history, the cyan theme and basic narration.
Pro unlocks unlimited protocols and rewards, violet/amber/emerald themes, device-synthesized voice personas and full-flow narration, a year-long history matrix, progress-report sharing, iCloud sync, and one monthly stabilizer (maximum three held). Local records remain on the device. Sync requires an active entitlement, an eligible Apple account and connectivity.

PURCHASES
Pro is offered as monthly and annual auto-renewable subscriptions or a one-time lifetime unlock. Local prices and availability are displayed by the App Store before purchase. Payment is charged to your Apple account. Subscriptions renew automatically unless cancelled at least 24 hours before the current period ends. Manage or cancel in Apple subscription settings. Uninstalling does not cancel renewal. Restore Purchases is available on the paywall.

Requires iOS 16 or later. Core check-ins and local records work offline. Loading products, buying, restoring and iCloud sync require internet.

Privacy: https://www.doudousoftware.com/awakening_privacy_policy_english.html
Terms: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/'''
meta={'zh-Hans':{'name':'觉醒－人生升级任务系统','subtitle':'接取每日协议，用行动升级你的现实人生','description':zhdesc,'keywords':zh,'promotionalText':'进入横屏全息终端，把阅读、运动与日常目标化为成长协议。接取、行动、结算，用经验和积分记录每一步进步。免费开启，按需解锁高阶觉醒。'},'en-US':{'name':'Awakening: Life Quest System','subtitle':'Habits, rewards and progress','description':endesc,'keywords':en,'promotionalText':'Build routines in a landscape cyber terminal. Accept protocols, earn experience, and set personal rewards. App interface currently in Simplified Chinese.'}}
for locale,fields in meta.items():
 print(locale,len(fields['keywords']),len(fields['subtitle']))
 (out/f'{locale}-metadata.txt').write_text('\n\n'.join(k+'\n'+v for k,v in fields.items()))
(out/'app-metadata.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2))
