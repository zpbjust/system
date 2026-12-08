import Foundation

struct AwakeningPack: Identifiable {
    let id: String
    let tag: String
    let name: String
    let subtitle: String
    let templates: [MissionTemplate]
}

struct RandomQuestSeed {
    let title: String
    let detail: String
    let hint: String
    let attribute: AttributeType
}

struct PrologueLine: Identifiable {
    let id: Int
    let text: String
    let spoken: String
    let isDing: Bool
    let isStrong: Bool
    let delaySeconds: Double
}

enum BuiltInCatalog {
    // MARK: - Story Prologue Script
    static let prologueScript: [PrologueLine] = [
        PrologueLine(id: 0, text: "……正在检索现实频段。", spoken: "正在检索现实频段。", isDing: false, isStrong: false, delaySeconds: 0.2),
        PrologueLine(id: 1, text: "在日复一日的惯性里，检测到一道尚未熄灭的微弱意志。", spoken: "在日复一日的惯性里，检测到一道尚未熄灭的微弱意志。", isDing: false, isStrong: false, delaySeconds: 2.3),
        PrologueLine(id: 2, text: "叮——", spoken: "", isDing: true, isStrong: false, delaySeconds: 5.2),
        PrologueLine(id: 3, text: "适配度 99.8%。【觉醒系统】已锁定唯一宿主。", spoken: "适配度百分之九十九点八。觉醒系统已锁定唯一宿主。", isDing: false, isStrong: true, delaySeconds: 5.8),
        PrologueLine(id: 4, text: "从此刻起，你在现实世界迈出的每一步，都将化作可量化的成长。", spoken: "从此刻起，你在现实世界迈出的每一步，都将化作可量化的成长。", isDing: false, isStrong: false, delaySeconds: 9.2)
    ]

    // MARK: - 4 Initial Awakening Packs (12 Core Daily Protocols)
    static let packs: [AwakeningPack] = [
        AwakeningPack(
            id: "energy",
            tag: "PACK // 01",
            name: "精力唤醒",
            subtitle: "恢复身体状态与日常节律，从轻负担动作重启掌控感。",
            templates: [
                MissionTemplate(title: "阅读 20 分钟", shortCode: "知识拓展", detail: "暂时离开信息流。翻开一本书，为自己留出二十分钟。", objectiveHint: "阅读累计达到 20 分钟后，返回系统提交任务。", attribute: .knowledge, difficulty: .standard, durationMinutes: 20, sortOrder: 0),
                MissionTemplate(title: "运动 30 分钟", shortCode: "体能唤醒", detail: "让身体重新启动。散步、跑步，或完成一次你喜欢的训练。", objectiveHint: "运动累计达到 30 分钟后，返回系统提交任务。", attribute: .fitness, difficulty: .standard, durationMinutes: 30, sortOrder: 1),
                MissionTemplate(title: "喝完第一杯水", shortCode: "能量补给", detail: "从一杯水开始，唤醒新的一天。", objectiveHint: "喝完第一杯水后，即可提交完成。", attribute: .vitality, difficulty: .light, durationMinutes: 0, sortOrder: 2)
            ]
        ),
        AwakeningPack(
            id: "cognition",
            tag: "PACK // 02",
            name: "认知拓展",
            subtitle: "适合阅读、输入与深度思考，降低碎片信息干扰。",
            templates: [
                MissionTemplate(title: "深度阅读 20 分钟", shortCode: "知识拓展", detail: "纸质书、电子书或深度长文均可，专注完成一次高质量输入。", objectiveHint: "完成 20 分钟无打断阅读后提交。", attribute: .knowledge, difficulty: .standard, durationMinutes: 20, sortOrder: 0),
                MissionTemplate(title: "远离短视频 1 小时", shortCode: "信息降噪", detail: "夺回注意力主权，让大脑从算法推荐中短暂抽离。", objectiveHint: "确认完成 1 小时信息降噪后提交。", attribute: .focus, difficulty: .standard, durationMinutes: 60, sortOrder: 1),
                MissionTemplate(title: "记录一条今日思考", shortCode: "思维归档", detail: "把脑中闪过的灵感或复盘写下来，形成可沉淀的认知资产。", objectiveHint: "写下至少一句话思考后提交。", attribute: .knowledge, difficulty: .light, durationMinutes: 0, sortOrder: 2)
            ]
        ),
        AwakeningPack(
            id: "focus",
            tag: "PACK // 03",
            name: "专注突破",
            subtitle: "面向学习备考与项目攻坚，每天拿下最关键的一步。",
            templates: [
                MissionTemplate(title: "深度专注 25 分钟", shortCode: "深度聚焦", detail: "选定一件核心任务，放下手机专注推进一个番茄钟。", objectiveHint: "完成 25 分钟深度专注后返回核验。", attribute: .focus, difficulty: .standard, durationMinutes: 25, sortOrder: 0),
                MissionTemplate(title: "推进今日最难的事", shortCode: "攻坚时刻", detail: "先啃最硬的骨头，只要迈出实质性一步即算突破。", objectiveHint: "推进今日核心难题后提交确认。", attribute: .order, difficulty: .challenge, durationMinutes: 30, sortOrder: 1),
                MissionTemplate(title: "整理桌面 5 分钟", shortCode: "环境校准", detail: "清理物理空间的杂乱，让工作台回归高秩序状态。", objectiveHint: "桌面回归整洁后即可提交。", attribute: .order, difficulty: .light, durationMinutes: 5, sortOrder: 2)
            ]
        ),
        AwakeningPack(
            id: "rhythm",
            tag: "PACK // 04",
            name: "作息修复",
            subtitle: "针对晚睡与高压力状态，先稳住睡眠与情绪底座。",
            templates: [
                MissionTemplate(title: "睡前 30 分钟远离屏幕", shortCode: "节律修复", detail: "让褪黑素正常分泌，给大脑留出安静降速的过渡期。", objectiveHint: "确认睡前完成屏幕隔离后提交。", attribute: .vitality, difficulty: .standard, durationMinutes: 30, sortOrder: 0),
                MissionTemplate(title: "户外散步 15 分钟", shortCode: "日光校准", detail: "走出室内接触自然光，重置生物钟与情绪状态。", objectiveHint: "户外步行满 15 分钟后返回提交。", attribute: .fitness, difficulty: .light, durationMinutes: 15, sortOrder: 1),
                MissionTemplate(title: "冥想或深呼吸 10 分钟", shortCode: "神经降噪", detail: "把注意力拉回呼吸，释放今天累积的紧绷感。", objectiveHint: "完成 10 分钟静心练习后提交。", attribute: .focus, difficulty: .standard, durationMinutes: 10, sortOrder: 2)
            ]
        )
    ]

    // MARK: - 18 Extra Daily Protocol Templates (One-Tap Add in Protocol Manager)
    static let extraDailyTemplates: [MissionTemplate] = [
        MissionTemplate(title: "背诵 30 个外语单词", shortCode: "词汇积累", detail: "用碎片或固定时间完成 30 个单词记忆与复习。", objectiveHint: "完成 30 个词汇打卡后提交。", attribute: .knowledge, difficulty: .standard),
        MissionTemplate(title: "深度学习 60 分钟", shortCode: "高能研习", detail: "投入一小时系统学习一门技能、课程或专业书籍。", objectiveHint: "累计深度学习满 60 分钟后提交。", attribute: .knowledge, difficulty: .challenge, durationMinutes: 60),
        MissionTemplate(title: "力量或核心训练 20 分钟", shortCode: "核心强化", detail: "俯卧撑、平板支撑、哑铃或徒手训练均可。", objectiveHint: "完成 20 分钟训练后返回核验。", attribute: .fitness, difficulty: .standard, durationMinutes: 20),
        MissionTemplate(title: "高强度有氧 45 分钟", shortCode: "耐力突破", detail: "跑步、游泳、骑行或跳绳，突破心肺舒适区。", objectiveHint: "完成 45 分钟有氧训练后提交。", attribute: .fitness, difficulty: .challenge, durationMinutes: 45),
        MissionTemplate(title: "全天饮水满 1500ml", shortCode: "水分达标", detail: "保持稳定代谢与大脑清醒度的最简单方式。", objectiveHint: "确认今日饮水达标后提交。", attribute: .vitality, difficulty: .light),
        MissionTemplate(title: "戒糖 / 不喝含糖饮料", shortCode: "代谢净化", detail: "今日远离奶茶与高糖饮料，用纯水或无糖茶替代。", objectiveHint: "全天做到无含糖饮料后提交。", attribute: .vitality, difficulty: .standard),
        MissionTemplate(title: "吃一顿认真不刷手机的饭", shortCode: "正念进食", detail: "放下屏幕，专注感受食物味道与饱腹信号。", objectiveHint: "完成一顿无屏正餐后提交。", attribute: .vitality, difficulty: .light),
        MissionTemplate(title: "连续专注工作 90 分钟", shortCode: "心流时刻", detail: "开启勿扰模式，完成一个高密度深度工作块。", objectiveHint: "完成 90 分钟深度推进后提交。", attribute: .focus, difficulty: .challenge, durationMinutes: 90),
        MissionTemplate(title: "写下明日 3 件核心待办", shortCode: "战术规划", detail: "提前清空大脑缓存，明天醒来直接开干。", objectiveHint: "列出明日 3 项重点后提交。", attribute: .order, difficulty: .light),
        MissionTemplate(title: "记账并复盘今日消费", shortCode: "资源审计", detail: "看清每一笔能量（金钱）的流向。", objectiveHint: "完成今日记账后提交。", attribute: .order, difficulty: .light),
        MissionTemplate(title: "每日创作输出 300 字", shortCode: "思想输出", detail: "日记、笔记、代码文档或文章草稿均可。", objectiveHint: "完成至少 300 字输出后提交。", attribute: .knowledge, difficulty: .standard),
        MissionTemplate(title: "听完一期高质量播客", shortCode: "听觉输入", detail: "通勤或散步时吸收一段跨领域认知。", objectiveHint: "听完一期内容后返回提交。", attribute: .knowledge, difficulty: .light),
        MissionTemplate(title: "23:30 前躺下准备入睡", shortCode: "早睡协议", detail: "把第二天的高精力提前存进今晚的睡眠里。", objectiveHint: "按时上床准备入睡时提交。", attribute: .vitality, difficulty: .standard),
        MissionTemplate(title: "肩颈与全身拉伸 10 分钟", shortCode: "体态恢复", detail: "对抗久坐僵硬，让身体保持轻盈与柔韧。", objectiveHint: "完成 10 分钟拉伸后提交。", attribute: .fitness, difficulty: .light, durationMinutes: 10),
        MissionTemplate(title: "清理微信/邮箱未读信息", shortCode: "信号清零", detail: "集中处理积压消息，不再被小红点反复打断。", objectiveHint: "完成集中清理后提交。", attribute: .order, difficulty: .light),
        MissionTemplate(title: "练习一项兴趣技能 30 分钟", shortCode: "天赋打磨", detail: "乐器、绘画、摄影、编程或任何你热爱的事。", objectiveHint: "专注练习 30 分钟后提交。", attribute: .focus, difficulty: .standard, durationMinutes: 30),
        MissionTemplate(title: "睡前 3 分钟感恩或复盘", shortCode: "情绪归档", detail: "记录今天做得不错的一件小事，强化正向循环。", objectiveHint: "完成今日复盘后提交。", attribute: .order, difficulty: .light),
        MissionTemplate(title: "日行 8000 步", shortCode: "步数协议", detail: "把碎片通勤和散步累积成稳固的基础活动量。", objectiveHint: "步数达到 8000 步后返回确认。", attribute: .fitness, difficulty: .standard)
    ]

    // MARK: - 30 Random Side Quests (1 Month Non-Repeating Micro-Actions)
    static let randomQuests: [RandomQuestSeed] = [
        RandomQuestSeed(title: "起身拉伸肩颈与背部 2 分钟", detail: "系统检测到久坐信号。立刻起身活动肩颈与脊椎。", hint: "完成 2 分钟拉伸后即可领取额外奖励。", attribute: .fitness),
        RandomQuestSeed(title: "现在倒并喝完半杯温水", detail: "即时补充水分，刷新神经传导效率。", hint: "喝完半杯温水后立即提交。", attribute: .vitality),
        RandomQuestSeed(title: "把桌面上 3 件杂物放回原位", detail: "微小的外部秩序会瞬间降低大脑后台熵增。", hint: "归位 3 件杂物后返回核验。", attribute: .order),
        RandomQuestSeed(title: "放下手机，望向窗外远处 1 分钟", detail: "让睫状肌与视觉神经从近距离屏幕中短暂脱离。", hint: "远眺满 1 分钟后提交。", attribute: .vitality),
        RandomQuestSeed(title: "缓慢深呼吸 5 次", detail: "吸气 4 秒、屏息 2 秒、呼气 6 秒，快速降低皮质醇。", hint: "完成 5 次深呼吸后提交。", attribute: .focus),
        RandomQuestSeed(title: "删除手机相册里 5 张无用截图", detail: "给数字空间减负，保持存储清爽。", hint: "清理 5 张无用图片后提交。", attribute: .order),
        RandomQuestSeed(title: "给一位许久未联系的朋友发句问候", detail: "现实世界的真实连接，本身就是一种高维能量。", hint: "发出问候后返回确认。", attribute: .vitality),
        RandomQuestSeed(title: "写下此刻脑海里最想完成的一件事", detail: "把模糊焦虑具象成一行清晰指令。", hint: "写下后即可提交。", attribute: .focus),
        RandomQuestSeed(title: "站立走动 2 分钟，活动脚踝与手腕", detail: "唤醒末梢血液循环，打破僵直状态。", hint: "活动满 2 分钟后提交。", attribute: .fitness),
        RandomQuestSeed(title: "关闭浏览器或手机里 5 个无用标签页", detail: "终结后台注意力泄漏。", hint: "关闭 5 个多余标签后提交。", attribute: .order),
        RandomQuestSeed(title: "朗读一段你喜欢的文字或金句", detail: "用声音激活语言回路与内在共鸣。", hint: "朗读完成后提交。", attribute: .knowledge),
        RandomQuestSeed(title: "闭眼静坐 60 秒，不接收任何信息", detail: "给过载的意识一次 60 秒的冷重启。", hint: "静坐满 60 秒后提交。", attribute: .focus),
        RandomQuestSeed(title: "做 15 个深蹲或靠墙静蹲 45 秒", detail: "快速激活下肢大肌群，拉升瞬时精力。", hint: "完成后返回领取奖励。", attribute: .fitness),
        RandomQuestSeed(title: "擦拭手机屏幕与键盘", detail: "擦亮你每天交互最频繁的现实终端。", hint: "清洁完成后提交。", attribute: .order),
        RandomQuestSeed(title: "查清楚一个你最近好奇的小知识点", detail: "喂养好奇心，哪怕只是 3 分钟的小探索。", hint: "弄懂一个新知识点后提交。", attribute: .knowledge),
        RandomQuestSeed(title: "把手机开启 15 分钟勿扰模式", detail: "给自己划出 15 分钟不被打断的真空地带。", hint: "开启并享受 15 分钟安静后提交。", attribute: .focus),
        RandomQuestSeed(title: "对着镜子挺直脊背保持 30 秒", detail: "姿态反过来塑造心理能量与自信。", hint: "完成体态校准后提交。", attribute: .fitness),
        RandomQuestSeed(title: "整理电脑或手机主屏的 1 个文件夹", detail: "让高频入口回到一眼可见的清晰状态。", hint: "整理完毕后提交。", attribute: .order),
        RandomQuestSeed(title: "吃一份新鲜水果或一小把坚果", detail: "用天然微量元素替代高糖零食。", hint: "补充完营养后提交。", attribute: .vitality),
        RandomQuestSeed(title: "回忆并记下今天值得肯定的一件小事", detail: "训练大脑主动捕捉微小的正向进展。", hint: "记下后返回核验。", attribute: .vitality),
        RandomQuestSeed(title: "阅读 3 页书或 1 篇收藏夹里的好文章", detail: "把“以后再看”真正变成今天的认知增量。", hint: "读完后即可提交。", attribute: .knowledge),
        RandomQuestSeed(title: "打开窗户通风 3 分钟，深吸新鲜空气", detail: "降低室内二氧化碳浓度，刷新大脑清晰度。", hint: "开窗换气后提交。", attribute: .vitality),
        RandomQuestSeed(title: "做 10 次扩胸运动打开双肩", detail: "对抗含胸驼背，瞬间提升呼吸深度。", hint: "完成 10 次扩胸后提交。", attribute: .fitness),
        RandomQuestSeed(title: "退订 1 个不再看的推送号或营销邮件", detail: "从源头减少未来的信息噪音。", hint: "完成退订后提交。", attribute: .order),
        RandomQuestSeed(title: "用 2 分钟总结你刚完成的一段工作", detail: "提炼经验比单纯忙碌更有复利。", hint: "总结完成后提交。", attribute: .knowledge),
        RandomQuestSeed(title: "把明天要穿的衣物或要带的物品提前放好", detail: "减少明早的决策消耗，顺滑开启新一天。", hint: "准备完毕后提交。", attribute: .order),
        RandomQuestSeed(title: "踮脚尖提踵 25 次", detail: "激活小腿第二心脏，缓解久坐疲劳。", hint: "完成 25 次后提交。", attribute: .fitness),
        RandomQuestSeed(title: "刻意放慢语速或动作 5 分钟", detail: "从焦躁的惯性里抽身，夺回节奏控制权。", hint: "体验 5 分钟从容节奏后提交。", attribute: .focus),
        RandomQuestSeed(title: "给正在读的书或学习的主题写一条 1 句话笔记", detail: "费曼输出的最小单位就是一句话讲清。", hint: "写下 1 句话笔记后提交。", attribute: .knowledge),
        RandomQuestSeed(title: "放下手头一切，给自己倒一杯热茶或温水", detail: "短暂暂停不是偷懒，而是下一次冲刺的蓄能。", hint: "完成片刻休整后提交。", attribute: .vitality)
    ]

    // MARK: - 10 Progressive Main Quests (Auto-Unlocked as Host Grows)
    static let defaultMainQuests: [MainQuest] = [
        MainQuest(id: "mq_first_clear", title: "初次全协议达成", detail: "在任意一天完成当日全部每日协议，验证基础执行力。", targetType: .allClearDays, targetValue: 1, unlockLevel: 1, expReward: 40, coinReward: 25, titleReward: "初火点燃者"),
        MainQuest(id: "mq_streak_3", title: "三日稳定连接", detail: "保持连续 3 天与觉醒系统维持神经连接不断档。", targetType: .streakDays, targetValue: 3, unlockLevel: 1, expReward: 60, coinReward: 35, titleReward: "稳频行者"),
        MainQuest(id: "mq_total_10", title: "十次现实履约", detail: "累计在现实世界完成并结算 10 项协议。", targetType: .totalCompleted, targetValue: 10, unlockLevel: 1, expReward: 80, coinReward: 40, titleReward: "履约先锋"),
        MainQuest(id: "mq_streak_7", title: "一阶试炼 · 七日共振", detail: "连续连接达到 7 天，跨过习惯养成的第一道惯性墙。", targetType: .streakDays, targetValue: 7, unlockLevel: 2, expReward: 120, coinReward: 80, titleReward: "共振觉醒者"),
        MainQuest(id: "mq_redeem_1", title: "自律闭环验证", detail: "在系统商城中首次用积分兑换一项现实犒劳。", targetType: .redemptionsCount, targetValue: 1, unlockLevel: 2, expReward: 50, coinReward: 20, titleReward: "平衡掌控者"),
        MainQuest(id: "mq_attr_25", title: "单维突破 · 25", detail: "五维属性中任意一项累计突破 25 点。", targetType: .anyAttributeReach, targetValue: 25, unlockLevel: 3, expReward: 130, coinReward: 80, titleReward: "专精突破者"),
        MainQuest(id: "mq_streak_14", title: "二阶试炼 · 十四日秩序", detail: "连续连接达到 14 天，新节律开始内化为本能。", targetType: .streakDays, targetValue: 14, unlockLevel: 4, expReward: 200, coinReward: 120, titleReward: "秩序构筑者"),
        MainQuest(id: "mq_total_50", title: "五十次现实改写", detail: "累计结算 50 项协议，见证量变引发质变。", targetType: .totalCompleted, targetValue: 50, unlockLevel: 5, expReward: 220, coinReward: 150, titleReward: "高维行动派"),
        MainQuest(id: "mq_all_attr_20", title: "全能矩阵 · 五维 20", detail: "知识、体能、活力、专注、秩序五项属性全部达到 20。", targetType: .allAttributesReach, targetValue: 20, unlockLevel: 6, expReward: 280, coinReward: 200, titleReward: "全能觉醒者"),
        MainQuest(id: "mq_streak_30", title: "终阶试炼 · 三十日破界", detail: "连续连接满 30 天，彻底摆脱旧惯性引力。", targetType: .streakDays, targetValue: 30, unlockLevel: 8, expReward: 400, coinReward: 300, titleReward: "破界主宰")
    ]

    // MARK: - 10 Achievements
    static let defaultAchievements: [AchievementItem] = [
        AchievementItem(id: "ach_awaken", title: "首次觉醒", detail: "完成神经绑定并正式接入觉醒系统", titleBadge: "初醒者"),
        AchievementItem(id: "ach_first_done", title: "第一束信号", detail: "完成现实世界的第一项协议结算", titleBadge: "行动新星"),
        AchievementItem(id: "ach_all_clear", title: "完美共振", detail: "首次达成单日全部每日协议", titleBadge: "满频执行者"),
        AchievementItem(id: "ach_streak_7", title: "七日不断连", detail: "连续连接天数达到 7 天", titleBadge: "七日守序者"),
        AchievementItem(id: "ach_streak_30", title: "三十日破界", detail: "连续连接天数达到 30 天", titleBadge: "时间驯服者"),
        AchievementItem(id: "ach_level_5", title: "执序晋升", detail: "宿主等级突破 Lv.05", titleBadge: "执序者"),
        AchievementItem(id: "ach_level_10", title: "高阶掌控", detail: "宿主等级突破 Lv.10", titleBadge: "掌控者"),
        AchievementItem(id: "ach_attr_50", title: "领域奇点", detail: "任意一项核心属性突破 50 点", titleBadge: "领域奇点"),
        AchievementItem(id: "ach_store_1", title: "正当犒劳", detail: "首次在系统商城兑换现实奖励", titleBadge: "享乐有度"),
        AchievementItem(id: "ach_done_100", title: "百战归来", detail: "累计结算任务达到 100 次", titleBadge: "百战宿主")
    ]

    // MARK: - Default Reality Rewards
    static let defaultRewards: [RewardItem] = [
        RewardItem(title: "放心刷剧 / 游戏 1 小时", costCoins: 50, note: "合法娱乐时间，零负罪感", sortOrder: 0),
        RewardItem(title: "奖励一杯奶茶或精品咖啡", costCoins: 80, note: "用今天的自律换一杯快乐水", sortOrder: 1),
        RewardItem(title: "买一本心仪已久的书", costCoins: 250, note: "长期自我投资奖励", sortOrder: 2),
        RewardItem(title: "周末彻底放空半天", costCoins: 500, note: "高级犒劳，彻底充电", sortOrder: 3)
    ]

    // MARK: - Weekly Boss Pool (Rotates Each Week)
    struct BossBlueprint {
        let id: String
        let name: String
        let code: String
        let subtitle: String
        let maxHP: Int
        let rewardCoins: Int
        let rewardExp: Int
        let rewardTitle: String
    }

    static let weeklyBossPool: [BossBlueprint] = [
        BossBlueprint(id: "boss_procrastination", name: "拖延巨兽", code: "CHRONO-DEVOURER", subtitle: "吞噬「等一下再做」的时间寄生体，唯有持续行动可将其瓦解。", maxHP: 360, rewardCoins: 90, rewardExp: 140, rewardTitle: "时间收割者"),
        BossBlueprint(id: "boss_dopamine", name: "多巴胺漩涡", code: "DOPAMINE-VORTEX", subtitle: "制造无止境滑动与碎片化分心的深渊力场。", maxHP: 400, rewardCoins: 100, rewardExp: 160, rewardTitle: "心流掌控者"),
        BossBlueprint(id: "boss_entropy", name: "熵增领主", code: "ENTROPY-LORD", subtitle: "让房间、作息与计划滑向混乱的终极规律。", maxHP: 420, rewardCoins: 110, rewardExp: 170, rewardTitle: "逆熵行者"),
        BossBlueprint(id: "boss_inertia", name: "惰性泰坦", code: "INERTIA-TITAN", subtitle: "沉重的舒适区重力场，每完成一次协议都能击碎它的装甲。", maxHP: 380, rewardCoins: 95, rewardExp: 150, rewardTitle: "破壁先驱"),
        BossBlueprint(id: "boss_anxiety", name: "焦虑奇点", code: "ANXIETY-SINGULARITY", subtitle: "放大内耗与犹疑的噪音核心，用笃定的小步行动平息它。", maxHP: 440, rewardCoins: 120, rewardExp: 180, rewardTitle: "静域主宰")
    ]

    // MARK: - Emergency Directives Pool (Timed Micro-Challenges)
    static let emergencyDirectives: [(title: String, detail: String, coins: Int, exp: Int)] = [
        ("紧急补水指令", "立刻起身喝完一整杯温水，为神经系统补充水分。", 22, 30),
        ("3 分钟眼部校准", "离开屏幕眺望远处或闭目养神 3 分钟，消除视觉疲劳。", 25, 35),
        ("即时肩颈解锁", "站起来做 15 次扩胸与颈部绕环，打断久坐僵硬。", 24, 32),
        ("桌面 60 秒清理", "把眼前最显眼的 3 件杂物归位，重置环境秩序。", 26, 35),
        ("深呼吸降噪协议", "进行 5 轮 4-7-8 深呼吸，将心率拉回稳定频段。", 22, 30),
        ("即时正向锚点", "在脑海或纸上写下今天做得最好的一件小事。", 25, 35)
    ]

    // MARK: - Starter Detox / Anti-Habit Templates
    static let defaultDetoxTitles: [String] = [
        "戒除无意义刷短视频",
        "戒除凌晨 1 点后熬夜",
        "戒除高糖奶茶 / 宵夜"
    ]
}
