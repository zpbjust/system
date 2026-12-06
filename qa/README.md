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
