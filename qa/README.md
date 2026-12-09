# 觉醒系统功能测试

2026-12-06 上架准备复测：输出目录 `release-prep/2026-12-06/tests`。QA 模拟构建 95 项、Release 8 项、普通 Debug 8 项，原生集成 19 项及重启恢复 3 项，共 133 项通过。Release 模拟器及未签名真机目标构建通过。真实 Apple 沙盒交易和 CloudKit 跨设备同步尚未验证。

```sh
QA_REPORT_DIR=release-prep/2026-12-06/tests zsh qa/run.sh
```

现在只有同时设置 `DEBUG` 和 `QA_SIMULATED_PURCHASES` 的隔离测试包可以模拟购买；普通 Debug 与 Release 均使用真实 RevenueCat，缺失商品时明确失败。SPM 与公有 SDK Key 已配置。`run-native.sh` 仅在临时副本启用模拟开关，不修改正式工程。

宣传图重现：在仓库根目录执行 `python3 qa/prepare-promo.py`，构建打印路径所对应的临时工程并启用 `DEBUG QA_SIMULATED_PURCHASES`，再执行 `qa/capture-promo.py`。后者只操作本文列明的两个专用测试模拟器；先确认它们已启动。样例档案及定价覆盖仅存在于临时截图工程。`scripts/render-store-promo.py` 用 SVG、CairoSVG 与 Pillow 合成商店图片。

以下是上一轮报告的历史说明。

基线：`8cc1fccb0b13517b6e7e0b0db8d973099f315d28`，2026-12-06（Asia/Shanghai）。

已按原报告修复正式业务逻辑、商城交互和Widget工程配置。保留修复前baseline.html；完整HTML为 `reports/2026-12-06/index.html`。报告与原始证据随目录保存，未自动提交/推送。

## 业务与Release内购

```sh
zsh qa/run.sh
```

直接编译正式Models、Theme、Catalog、AwakeningStore、RCPurchaseManager；`Support.swift`仅替换音效、通知、存储依赖，测试文件不在App Target中。Debug运行92项（含新增13项修复回归），Release运行5项。iOS集成19项与杀进程重启3项也已重跑。独立CLI进程清理自己的Debug模拟权益键，不改正式App安装。

如存在失败，run.sh在保存两组结果后返回退出码1；修复后的本轮结果为0失败；将来新增失败不会被当作全套通过。

测试不调用App Store，不发生扣费。Debug模拟为原代码已有的 `#if DEBUG` 路径；Release无SDK时拒绝购买。

## 原生集成

```sh
zsh qa/run-native.sh
```

脚本将工程复制到 `$TMPDIR/awakening-native-qa`，替换临时副本App入口为 `NativeSmoke.swift`，Bundle ID改为 `com.zpbjust.system.qa`。编译真实CoreData、通知、感官和购买源码，不使用Support.swift。正式工程无改动。

在全新专用模拟器安装打印的.app路径，依次启动：

1. 普通启动：真实持久化与Debug购买集成，Documents/native-results.json。
2. 杀进程后带 `--verify-relaunch` 启动：重启恢复，Documents/native-relaunch.json。
3. 杀进程后带 `--render-gallery` 启动：真实SwiftUI页面快照，Documents/gallery/。这是状态驱动渲染，**不是点按自动化**。

复制生成结果至报告evidence目录后重新生成报告。每个新测试轮次使用全新QA安装，避免已购权益影响免费初始态。本轮专用设备：`03B7C066-1DDF-41C2-A8DD-D39DF7ED5475`，iPhone17 / iOS27.2。

## 报告与集成审查

```sh
python3 qa/audit.py
python3 qa/make_report.py
```

audit.py依赖本轮保存在evidence中的Debug/Release构建日志及 `/tmp/system-qa-build` 产物；隐私政策HTTP检查会访问公开地址。make_report.py将用例、限制、失败复现和截图嵌入离线HTML。

关键限制：无iOS16运行时、无真机/真实收据/CloudKit账户；本轮Device Hub已完成14项关键流程点按；最后追加频率编辑时内核中断，完整手势和剩余分支未穷尽。所有这些均在报告中标为受阻而非通过。Widget已接入Target并完成构建嵌入，已随App安装；实际桌面/锁屏展示仍待系统端验收。

接入真实内购：安装RevenueCat SDK，替换RCConfiguration中的占位公钥，配置三个商品与system_pro权益；开发安装清除 `awakening.debug.pro.unlocked` 后复测。发布版不含Debug模拟逻辑。本轮没有需要撤回的永久PRO覆盖。

## 2026-12-08 新功能自测

最新报告：`reports/2026-12-08/index.html`，生产源码基线 `ead026d299129a337ef7c5910da93e740d6940c1`。

```sh
zsh qa/run-features.sh
QA_NATIVE_BUNDLE_SUFFIX=qa.dec8 zsh qa/run-native.sh
```

业务及 CLI 内购共 64 项，原生集成 23 项、重启 6 项、HealthKit 进度/ActivityKit 创建 5 项，共 98 项：90 通过、8 失败，归并 6 项业务问题。失败不是测试工具编译失败；每项复现与预期均在报告和 JSON 中。发现问题后未修改生产业务代码；新 runner 存在失败时返回 1。

新 runner 仅截取 Theme.swift 的主题/颜色类型给 macOS CLI 使用，iOS View 由真实工程单独构建；正式 Models 和 AwakeningStore 完整参与编译。Support.swift 仅隔离存储、感官、通知与实时活动，所有方法不写入生产 target。

本轮专用包 `com.zpbjust.system.qa.dec8`，模拟器为既有的 Awakening QA 2026-12-06 与 Awakening Promo iPad。原生 App 支持 `--verify-relaunch`、`--verify-platform`、`--render-gallery` 及 `--command-boss` / `--command-skills` / `--command-detox` / `--command-neuralLog` 截图入口。四个作战中心页签必须抓真实窗口；离屏 ImageRenderer 无法完整呈现其 ScrollView / TextField，不能用来判断页面缺陷。等待 Documents/gallery 对应文件修改时间更新后再结束进程。

`--verify-platform` 只注入内存健康样例用于进度计算，不申请用户健康数据。创建的本地实时活动会由 QA 清理。实时活动创建通过不代表锁屏、灵动岛外观或后台更新通过。完整限制见报告；不沿用历史 133 项结论。

### 2026-12-08 修复复测

最新报告 `reports/2026-12-08/retest/index.html`；原失败报告保留在 `reports/2026-12-08/baseline.html`，根入口指向最新报告。原6项问题及加强验证发现的备份导出遗漏已修复。新增数据的真实导出/导入、专注计时边界、暂停扣时、会话切换与实时活动串行结束/创建均加入回归。

```sh
QA_REPORT_DIR=reports/2026-12-08/retest/evidence zsh qa/run-features.sh
QA_NATIVE_BUNDLE_SUFFIX=qa.dec8fix zsh qa/run-native.sh
```

76项业务回归、16项CLI内购保护、25项原生集成、6项重启、8项健康样例/实时活动检查，共131项全部通过。普通Debug及Release无SDK环境的购买拒绝验证不等于真实沙盒交易测试。原生测试在全新专用包 `com.zpbjust.system.qa.dec8fix` 运行；未清除旧QA或生产数据。Release模拟器、未签名真机目标和原生QA包构建通过。源码SHA256、原始JSON及构建日志见复测报告。修改尚未提交或推送。

### 专注音乐与全局键盘修复

最新报告：`reports/2026-12-08/music-keyboard/index.html`。本轮79项业务/回归（含此前76项）、16项CLI内购保护、33项原生音乐/键盘检查，共128项通过。两种Release及原生QA构建通过。11个deskpet音源在源副本与两种Release包中的SHA256一致。

```sh
QA_REPORT_DIR=reports/2026-12-08/music-keyboard/evidence zsh qa/run-features.sh
QA_NATIVE_BUNDLE_SUFFIX=qa.audio zsh qa/run-native.sh
```

原生入口 `--verify-music-keyboard`，专用包 `com.zpbjust.system.qa.audio`。逐曲验证真实文件解码和AVAudioPlayer播放状态；键盘测试验证真实窗口自动安装、UITextField/UITextView焦点与生产触摸处理函数。没有物理点按自动化，真机/iPad浮动键盘/第三方输入法、主观试听和后台锁屏音频仍待验收。

音源与原始来源记录位于 `System/Resources/FocusMusic`；曲库为4种环境音和7首轻音乐，所有非静音选项沿用觉醒原有VIP规则。旧白噪音ID仅作为历史备份兼容值保留。

### 天赋扩充与音源试听

最新报告 `reports/2026-12-08/talents-preview/index.html`。天赋由8项增加至20项，五个属性分支各4项；新增12个天赋具有实际结算效果，原ID及点数规则兼容。选曲区为每个非静音音源提供独立15秒试听，免费用户可试听锁定音源；试听不变更正式选曲或专注计时，结束后恢复正式音源，退出会取消回调。

```sh
QA_REPORT_DIR=reports/2026-12-08/talents-preview/evidence zsh qa/run-features.sh
QA_NATIVE_BUNDLE_SUFFIX=qa.talentsfix zsh qa/run-native.sh
```

115项业务/回归、16项CLI内购保护、40项原生音乐/试听/键盘检查，共171项通过。原生入口仍为 `--verify-music-keyboard`；新增 `--render-talents`、`--render-music` 为真实窗口截图入口。首次超时验证失败记录保留；修复使用绝对截止时间与独立会话ID，最终测试轮询超时回调最多17秒以容纳主线程调度，不构成毫秒精度保证。两种Release与原生QA构建通过。iCloud行为仅作说明，未添加独立开关。

### 同步、健康权限与操作反馈完善

最新报告 `reports/2026-12-08/polish/index.html`。设置新增当前设备独立iCloud开关，默认关闭；有效Pro且用户主动开启后才尝试同步，关闭保留本机数据及已有云端副本。Widget权益缓存与云开关分离，避免关闭同步影响Pro小组件。

健康授权入口覆盖设置、健康协议保存和任务核验。通知与健康授权串行请求；明确说明系统已有权限选择时可能不再弹窗，请求完成不能证明读取权限已允许。加入请求进行中保护、不可用/错误/空数据说明，完成备注不再写入原始健康读数。内置及本地双语政策同步更新，线上站点尚未重新部署。

显式保存有成功/失败提示；协议、奖励、抗熵协议删除需确认，取消及重复确认保护、历史保留规则均已验证。保存/确认弹窗前结束编辑，减少键盘遮挡及未提交文本遗漏。Swift界面文本中的彩色emoji改为SF图标或文字状态；不修改用户自填内容。

```sh
QA_REPORT_DIR=reports/2026-12-08/polish/evidence zsh qa/run-features.sh
QA_NATIVE_BUNDLE_SUFFIX=qa.polishfinal zsh qa/run-native.sh
```

126项业务/回归、16项CLI内购保护、25项原生集成、6项重启、17项操作细节/健康授权分支、8项健康进度/实时活动，共198项通过。原生入口 `--verify-polish`；健康授权用注入结果验证，不触发真实健康授权或读取健康数据。真实签名设备系统表单、iCloud跨设备同步及完整手指点按尚未验收。两种Release与QA构建通过；原生截图由 `--render-settings`、`--render-save-dialog`、`--render-delete-dialog` 生成。
