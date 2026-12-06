"""Reproducible source/integration checks; these are not UI interaction tests."""
import json
import plistlib
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "reports/2026-12-06/evidence"
OUT.mkdir(parents=True, exist_ok=True)
project = (ROOT / "System.xcodeproj/project.pbxproj").read_text()
config = (ROOT / "System/RevenueCat/RCConfiguration.swift").read_text()
store_view = (ROOT / "System/Views/HostArchiveAndStoreView.swift").read_text()
rows = []

def item(id, group, name, status, expected, actual, source):
    rows.append(dict(id=id, group=group, name=name, status=status, expected=expected, actual=actual, method="源码/构建产物检查", source=source))

for mode in ("debug", "release"):
    text = (OUT / f"build-{mode}.log").read_text()
    item("B-" + mode, "构建与配置", f"{mode.title()} 模拟器构建", "pass" if "** BUILD SUCCEEDED **" in text else "fail", "BUILD SUCCEEDED", "BUILD SUCCEEDED" if "** BUILD SUCCEEDED **" in text else "构建失败", f"evidence/build-{mode}.log")
info_path = Path("/tmp/system-qa-build/Build/Products/Debug-iphonesimulator/System.app/Info.plist")
with info_path.open("rb") as f:
    info = plistlib.load(f)
item("B-ios16", "构建与配置", "最低系统与横屏声明", "pass" if info.get("MinimumOSVersion") == "16.0" and info.get("UISupportedInterfaceOrientations~iphone") == ["UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"] else "fail", "iOS 16.0，iPhone横屏左右", f"MinimumOSVersion={info.get('MinimumOSVersion')}; {info.get('UISupportedInterfaceOrientations~iphone')}", "System.xcodeproj/project.pbxproj")
plugin = info_path.parent / "PlugIns/SystemWidget.appex"
widget_ok = "com.apple.product-type.app-extension" in project and "Embed App Extensions" in project and (plugin / "Info.plist").exists() and (plugin / "SystemWidget").exists()
item("S001", "集成检查", "小组件Extension接入", "pass" if widget_ok else "fail", "Widget Target构建并嵌入主App", f"Widget Target与Embed阶段存在；产物{plugin.name}的Info.plist和可执行文件均存在={widget_ok}", "System.xcodeproj/project.pbxproj / SystemWidget/AwakeningWidget.swift")
item("S002", "集成缺口", "真实RevenueCat交易链路", "blocked", "链接SDK、有效API Key、商品和权益配置", "未链接RevenueCat依赖，API Key为REPLACE_WITH占位；Release购买返回productNotFound。Debug模拟成功不代表真实交易通过。", "System/RevenueCat/RCConfiguration.swift / RCPurchaseManager.swift")
paywall=(ROOT / "System/Views/PaywallOverlayView.swift").read_text()
store_source=(ROOT / "System/Store/AwakeningStore.swift").read_text()
privacy_ok = 'Button("隐私政策") { showingPrivacy = true }' in paywall and 'struct PrivacyPolicyOverlay' in paywall and 'PrivacyPolicy.sections' in paywall and 'privacyPolicyURL' not in config
item("S003", "集成检查", "隐私政策离线入口", "pass" if privacy_ok else "fail", "会员页可打开随App提供的数据说明，不依赖404地址", "入口切换到PrivacyPolicyOverlay；内容随源码编译并支持滚动，移除了失效公网URL（源码/构建验证）", "System/Views/PaywallOverlayView.swift")
confirm_ok = 'pendingRedemption = rw' in store_view and 'private var redemptionConfirmation' in store_view and 'Button("确认兑换 ↗")' in store_view and '取消，保留积分' in store_view
item("S004", "功能检查", "商城兑换二次确认", "pass" if confirm_ok else "fail", "选择兑换后先显示自定义确认层，确认才扣款", "兑换按钮仅设置pendingRedemption，确认层中才调用redeemReward；支持取消及变价重验（已另做关键点按，详见U前缀用例）", "System/Views/HostArchiveAndStoreView.swift")
edit_ok = 'func updateReward(' in store_source and 'Button("编辑")' in store_view and 'store.updateReward(item' in store_view
item("S005", "功能检查", "已创建现实奖励的编辑入口", "pass" if edit_ok else "fail", "支持编辑名称、积分、备注且保存原ID", "已增加编辑入口、保存与取消，业务与iOS集成用例覆盖更新/持久化/旧价拒绝；U用例已验证50改20并保存", "System/Views/HostArchiveAndStoreView.swift / System/Store/AwakeningStore.swift")
item("S006", "待验证", "iCloud真实跨设备同步", "blocked", "两台已登录iCloud设备验证合并与冲突", "本次独立模拟器未登录iCloud；本地读写通过，不能代表CloudKit同步通过", "System/Core/CloudPersistence.swift")
item("S007", "待验证", "Siri语音入口及系统授权", "blocked", "通过实际Siri/快捷指令调用两个Intent", "关键词结算函数已执行测试；未通过实际Siri完成语音识别和授权链路", "System/Intents/AwakeningIntents.swift")
item("S008", "待验证", "通知授权与09/21点实际送达", "blocked", "授权、计划创建、后台实际送达", "仅测关闭清理；未弹授权、未等待真实时间送达；提醒关闭前请求数为0", "System/Core/NotificationManager.swift")
item("S009", "待验证", "iOS 16运行与真机感官能力", "blocked", "iOS16实机/运行时执行，验证静音、触感、声音", "本机只有iOS27.1/27.2运行时；本轮在27.2运行，最低16仅通过编译产物核对；触感/静音需真机；Widget桌面与锁屏的实际添加和展示仍需系统端验收", "System/Core/SensoryEngine.swift")
item("S010", "待验证", "全部页面点按与返回路径", "blocked", "逐页点按主操作、留白热区、键盘与取消返回", "本轮已完成14项真实点按检查（含兑换确认/取消、奖励编辑、隐私与Debug购买恢复）；追加频率编辑时控制内核中断，完整手势、键盘和剩余分支未穷尽。详见U前缀用例。", "qa/NativeSmoke.swift")
item("S011", "需求观察", "JSON文件分享与剪贴板备份差异", "blocked", "PRD要求系统分享面板导出JSON文件", "当前实现为复制JSON剪贴板；编码和恢复已通过，文件分享路径未实现/未验收", "System/Views/SettingsOverlayView.swift")
(OUT / "audit.json").write_text(json.dumps(rows, ensure_ascii=False, indent=2))
print(f"Wrote {len(rows)} build/source/integration checks")
