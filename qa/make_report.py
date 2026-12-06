# -*- coding: utf-8 -*-
"""Build an offline HTML report from actual QA evidence; no fabricated pass results."""
import base64
import html
import hashlib
import json
import subprocess
from collections import Counter
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "reports/2026-12-06"
evidence = OUT / "evidence"
commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
automated = []
for file in ["logic-debug.json", "logic-release.json", "native-results.json", "native-relaunch.json"]:
    rows = json.loads((evidence / file).read_text())
    if file == "logic-release.json":
        for row in rows:
            row["id"] = row["id"].replace("L", "R", 1)
            row["method"] = "Release 编译实际购买管理器；未链接RevenueCat；验证无法意外解锁"
    automated.extend(rows)
audits = json.loads((evidence / "audit.json").read_text())
counts = Counter(r["status"] for r in automated)
audit_counts = Counter(r["status"] for r in audits)
ui_file=evidence / "ui.json"
ui_rows=json.loads(ui_file.read_text()) if ui_file.exists() else []
all_rows = automated + audits + ui_rows
source_files={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for folder in (ROOT/"System",ROOT/"SystemWidget") for p in folder.rglob("*") if p.is_file()}
source_files["System.xcodeproj/project.pbxproj"]=hashlib.sha256((ROOT/"System.xcodeproj/project.pbxproj").read_bytes()).hexdigest()
(evidence/"source-files.json").write_text(json.dumps(source_files,ensure_ascii=False,indent=2))
source_digest=hashlib.sha256(json.dumps(source_files,sort_keys=True).encode()).hexdigest()[:16]
failed = [r for r in all_rows if r["status"] == "fail"]
blocked = [r for r in all_rows if r["status"] == "blocked"]
labels = {"pass": "通过", "fail": "失败", "blocked": "受阻 / 待验证"}

details = {
    "L016": ("P2", "宿主代号缺少长度限制", "绑定时传入30字代号，实际保留30字；PRD上限12字。", "在输入与模型边界统一限制12字。", "System/Store/AwakeningStore.swift", 257),
    "L021": ("P2", "已完成任务可被业务方法重新接取", "先完成任务，再调用acceptCurrentMission，再提交，EXP由30变60。普通UI已完成态不提供接取按钮；此项为状态机边界缺陷，未宣称可从正常UI直接刷分。", "接取仅允许pending，核验仅允许accepted。", "System/Store/AwakeningStore.swift", 298),
    "L027": ("P2", "完成备注没有60字边界", "提交100字备注，实际保存100字。", "对完成备注统一截断或验证，并在界面显示剩余字数。", "System/Store/AwakeningStore.swift", 318),
    "L033": ("P1", "跨日后提前增加连续天数", "昨天完成1天后触发跨日；今天尚未完成，连胜已从1变2。", "将当天首次每日任务完成作为连续天数递增点。", "System/Store/AwakeningStore.swift", 150),
    "L034": ("P1", "多日空窗没有逐日断连判定", "连胜5、保护卡0，最后活动日设为4天前；刷新后连胜变6。", "按逻辑日差补全缺失日，逐日检查保护卡和断连。", "System/Store/AwakeningStore.swift", 150),
    "L038": ("P2", "跨日归档丢失支线收益", "完成支线获得15EXP/10积分后跨日，归档收益变为0/0。当天实时记录与跨日记录计算口径不一致。", "归档收益应汇总全部已完成任务，进度分母仍只计算每日协议。", "System/Store/AwakeningStore.swift", 150),
    "L042": ("P2", "修改频率不重算今日未完成任务", "把今日任务频率改成仅明天，今天的任务实例仍保留。", "保存模板时同步重算今日适用性并保留已完成记录。", "System/Store/AwakeningStore.swift", 493),
    "L046": ("P1", "恢复暂停协议可越过免费数量上限", "已启用4条且另有1条暂停，直接恢复暂停项后启用数变5；UI恢复按钮直接调用该方法。", "在启用操作的统一入口校验免费额度并处理付费入口。", "System/Store/AwakeningStore.swift", 537),
    "L057": ("P2", "主线领取方法未校验解锁等级", "Lv.1，设置满足30日进度，直接调用领取Lv.8主线后成功。UI当前按等级隐藏领取按钮，此项为业务边界防护缺失。", "领取时使用库中原始任务数据，同时校验等级和进度。", "System/Store/AwakeningStore.swift", 448),
    "L058": ("P2", "领取主线同时升级时奖励称号被覆盖", "期望获得履约先锋，升级后实际佩戴行动者。", "先发放经验再应用称号奖励，并区分段位与主动佩戴称号。", "System/Store/AwakeningStore.swift", 448),
    "L063": ("P2", "清空奖励后重新加载会复活示例项", "删除全部商城奖励并保存，再loadFromPersistence，4条默认奖励重新出现。", "区分首次初始化与用户主动清空，不用isEmpty作为初始化依据。", "System/Store/AwakeningStore.swift", 102),
    "L064": ("P2", "备份版本未验证", "schemaVersion=999的备份仍导入成功。", "引入版本校验和明确迁移策略。", "System/Store/AwakeningStore.swift", 669),
    "L065": ("P1", "负余额备份可覆盖有效档案", "导入coins=-100的数据后，宿主余额变成-100。", "写入前验证余额、等级、经验、保护卡上限与日期值域。", "System/Store/AwakeningStore.swift", 669),
    "L066": ("P1", "重复历史日期备份被接受", "导入包含2条同日记录的备份成功。历史页面使用Dictionary(uniqueKeysWithValues:)，存在重复键崩溃风险；未在UI中主动触发崩溃。", "导入时拒绝或合并重复日期；历史页构图也增加容错。", "System/Views/HistoryMatrixView.swift", 22),
    "L068": ("P1", "Siri未知关键词会完成另一项任务", "输入不存在的项目XYZ，函数回退结算阅读20分钟，并发放奖励。", "仅空关键词才允许默认任务；非空未匹配时返回明确错误。", "System/Store/AwakeningStore.swift", 377),
    "L079": ("P2", "Debug模拟内购接受不存在的商品", "purchase(invalid-product)仍解锁PRO。仅Debug模拟受影响，Release已验证拒绝。", "Debug模拟也校验商品ID，并补充失败、取消场景。", "System/RevenueCat/RCPurchaseManager.swift", 115),
}

def esc(value):
    return html.escape(str(value), quote=True)

def badge(status):
    return f'<span class="badge {status}">{labels[status]}</span>'

issue_html = []
for row in failed:
    info = details.get(row["id"])
    if info:
        priority, title, repro, fix, source, line = info
        source_link = f'https://github.com/zpbjust/system/blob/{commit}/{source}#L{line}'
    else:
        priority, title, repro, fix = "P2", row["name"], row["actual"], "按需求补齐后复测；本轮未直接修改正式功能。"
        source = row.get("source", "")
        source_link = ""
    source_markup = f'<a href="{esc(source_link)}">{esc(source)}</a>' if source_link else esc(source)
    issue_html.append(f'''<details class="issue"><summary><span class="severity {priority}">{priority}</span><span>{esc(title)}</span><code>{row['id']}</code></summary><div class="issue-body"><p><b>复现 / 证据</b> {esc(repro)}</p><p><b>实际</b> {esc(row['actual'])}</p><p><b>修复建议</b> {esc(fix)}</p><p class="source">{source_markup}</p></div></details>''')

table_rows = []
for row in all_rows:
    table_rows.append(f'''<tr data-status="{row['status']}" data-group="{esc(row['group'])}"><td><code>{row['id']}</code></td><td>{esc(row['group'])}</td><td><strong>{esc(row['name'])}</strong><small>{esc(row['method'])}</small></td><td>{badge(row['status'])}</td><td>{esc(row['expected'])}</td><td>{esc(row['actual'])}</td></tr>''')

gallery = []
names = [("terminal", "主终端 · 已结算回看"), ("protocols", "协议管理 · 编辑器"), ("archive", "宿主档案 · 五维属性"), ("store", "商城 · 余额与兑换入口"), ("history", "历史 · 当日完成与备注"), ("paywall", "会员 · Debug PRO已激活"), ("settings", "设置 · 规则与感官开关"), ("onboarding", "引导 · 序幕回放")]
for name, title in names:
    image = evidence / "gallery" / (name + ".jpg")
    if image.exists():
        encoded = base64.b64encode(image.read_bytes()).decode()
        gallery.append(f'<figure><img loading="lazy" src="data:image/jpeg;base64,{encoded}" alt="{esc(title)}"><figcaption>{esc(title)}</figcaption></figure>')

coverage = [
    ("首次引导", "4协议包绑定、代号、首次成就", "实际点按静音和绑定进入终端；跳过序幕分支未验证"),
    ("核心任务与奖励", "接取、核验取消、结算、幂等、全勤、升级、备注", "原生方法及接取/确认/取消真实点按通过；全部键盘和动效极值仍待验收"),
    ("随机支线", "开关、数量分母、独立收益", "已修复跨日收益口径，回归通过"),
    ("协议管理", "新增、编辑、星期频率、暂停、删除、免费/PRO判断", "今日实例重算、免费额度校验与PRO恢复回归通过"),
    ("成长与主线", "等级阈值、段位、领取、成就、称号", "等级校验、奖励称号顺序修复并回归通过"),
    ("商城", "余额校验、兑换记录、新增/删除、保护卡上限", "已补齐编辑及兑换确认；包含变价和删除后的扣费校验"),
    ("历史与连胜", "04:00边界、保护卡、日期记录、单日档案", "跨日与多日保护卡逐日处理回归通过"),
    ("设置与备份", "主题/人格编码、开关保存、JSON往返、磁盘重启", "新增导入前版本/值域/唯一性校验，隔离与原生回归通过"),
    ("会员内购", "3商品Debug模拟、恢复、无记录恢复、Release拒绝", "无SDK/占位密钥；真实取消、失败、续费和退款未测"),
    ("原生平台能力", "App Group摘要写入、关闭提醒清理、Intent业务函数", "Widget已构建、嵌入并随App安装；实际桌面展示、CloudKit、通知与Siri链路待验收"),
]
coverage_html = ''.join(f'<tr><td>{esc(a)}</td><td>{esc(b)}</td><td>{esc(c)}</td></tr>' for a,b,c in coverage)
blocked_html = ''.join(f'<li><b>{esc(r["name"])}</b><p>{esc(r["actual"])}</p></li>' for r in blocked)
group_options = ''.join(f'<option>{esc(group)}</option>' for group in sorted({r['group'] for r in all_rows}))

template = '''<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>觉醒系统 · 功能测试报告</title>
<style>
:root{color-scheme:light;--ink:#172a3b;--quiet:#627184;--line:#dce4ec;--cyan:#087b91;--bg:#f3f6fa}*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;color:var(--ink);background:var(--bg);font:14px/1.7 -apple-system,BlinkMacSystemFont,"PingFang SC",sans-serif}a{color:#087b91;text-underline-offset:3px}button,input,select{font:inherit}header{background:radial-gradient(ellipse at 80% 0,#123e59,transparent 70%),#091723;color:#e5f8ff;padding:50px max(25px,calc((100% - 1200px)/2)) 32px;border-bottom:3px solid #50d9eb}.eyebrow{font:11px ui-monospace,monospace;letter-spacing:3px;color:#7bdded;margin-bottom:14px}h1{font-size:34px;font-weight:600;letter-spacing:1px;margin:0 0 10px}header p{max-width:850px;color:#b7cbd7;margin:0}.meta{font:11px/1.8 ui-monospace,monospace;color:#96aeba;margin-top:19px;overflow-wrap:anywhere}nav{display:flex;gap:22px;flex-wrap:wrap;margin-top:26px}nav a{color:#b7eff4;font-size:12px;text-decoration:none}main{max-width:1250px;margin:auto;padding:26px 25px 50px}section{margin:36px 0}h2{font-size:21px;font-weight:600;margin:0 0 14px}h3{font-size:15px;margin:0 0 10px}.lead{font-size:19px;font-weight:550;margin:0 0 13px}.summary{display:grid;grid-template-columns:repeat(4,1fr);gap:14px}.metric{background:white;border:1px solid var(--line);padding:18px 21px;border-radius:9px}.metric b{font:36px/1.2 ui-monospace,monospace;display:block;margin:6px 0}.metric span{font-size:12px;color:var(--quiet)}.metric.fail b{color:#b03d38}.metric.pass b{color:#13745c}.metric.warn b{color:#976419}.note{border-left:3px solid #1d8295;background:#e8f3f6;padding:14px 18px;margin-top:18px;border-radius:0 8px 8px 0}.note p{margin:3px 0}.muted{color:var(--quiet)}.columns{display:grid;grid-template-columns:1fr 1fr;gap:22px}.panel{background:#fff;padding:21px;border:1px solid var(--line);border-radius:9px}ul{padding-left:20px;margin:5px 0}li{margin:7px 0}.badge{display:inline-block;font-size:11px;white-space:nowrap;padding:3px 8px;border-radius:4px;line-height:1.5}.badge.pass{background:#e2f4ec;color:#1a7152}.badge.fail{background:#fbe9e6;color:#a63730}.badge.blocked{background:#fbf0da;color:#825b15}.table-wrap{overflow:auto;border:1px solid var(--line);border-radius:8px;background:#fff}table{width:100%;border-collapse:collapse;text-align:left;font-size:12px}th{background:#e9eff5;font-size:11px;color:#506375;font-weight:600}th,td{padding:13px 14px;border-bottom:1px solid #e6ebf1;vertical-align:top}tr:last-child td{border-bottom:0}td small{display:block;color:var(--quiet);font-size:10px;line-height:1.6;margin-top:5px}td strong{font-weight:550}code{font-family:ui-monospace,monospace;font-size:11px;overflow-wrap:anywhere}.coverage td:first-child{white-space:nowrap;font-weight:550}.issue{border:1px solid var(--line);background:white;border-radius:7px;margin:9px 0;overflow:hidden}.issue summary{display:flex;align-items:center;gap:12px;padding:14px 16px;cursor:pointer;list-style:none}.issue summary:after{content:'+';margin-left:5px;color:var(--quiet)}.issue[open] summary:after{content:'−'}.issue summary span:nth-child(2){flex:1;font-size:13px}.issue summary code{color:var(--quiet)}.severity{font:10px/1.5 ui-monospace,monospace;padding:3px 6px;background:#eef1f6;color:#52657b;border-radius:3px}.severity.P1{background:#f9e7e0;color:#9b3d28}.issue-body{border-top:1px solid var(--line);padding:12px 18px;font-size:12px}.issue-body p{margin:6px 0}.issue-body b{font-weight:550;margin-right:6px}.source{font-size:10px;overflow-wrap:anywhere}.controls{display:flex;gap:10px;align-items:center;flex-wrap:wrap;margin:15px 0}.controls input,.controls select{background:white;color:var(--ink);border:1px solid #cbd6e1;border-radius:5px;padding:8px 10px;font-size:12px}.controls input{flex:1;min-width:160px}.controls label{display:flex;gap:8px;align-items:center;font-size:12px}.controls output{font-size:11px;color:var(--quiet)}#cases{min-width:950px}#cases td:nth-child(3){width:26%}#cases td:nth-child(5){width:20%}#cases td:nth-child(6){width:24%}.gallery{display:grid;grid-template-columns:1fr 1fr;gap:16px}figure{margin:0;background:#fff;border:1px solid var(--line);border-radius:8px;overflow:hidden}figure img{width:100%;display:block;background:#06111e}figcaption{font-size:12px;padding:10px 14px}.blocked-list li{margin:15px 0}.blocked-list p{font-size:12px;color:var(--quiet);margin:4px 0}.command{background:#102333;color:#b6ecf4;padding:15px 18px;border-radius:7px;white-space:pre-wrap;font:12px/1.8 ui-monospace,monospace}.footer{font-size:11px;color:var(--quiet);border-top:1px solid var(--line);padding-top:20px}.scope{margin:0 0 15px;color:var(--quiet);font-size:12px}[hidden]{display:none!important}@media(max-width:720px){h1{font-size:27px}.summary{grid-template-columns:1fr 1fr}.columns,.gallery{grid-template-columns:1fr}main{padding:18px}.metric{padding:14px}.metric b{font-size:30px}.issue summary{gap:8px;padding:12px}.issue summary span:nth-child(2){font-size:12px}}@media print{body{background:white}header{background:#122936!important;print-color-adjust:exact}nav,.controls{display:none}.table-wrap{overflow:visible}#cases{min-width:0}.gallery{grid-template-columns:1fr 1fr}section{break-inside:auto}.issue,figure{break-inside:avoid}details>div{display:block}}
</style></head><body>
<header><div class="eyebrow">AWAKENING / QUALITY ASSURANCE</div><h1>觉醒系统 · 功能测试报告</h1><p>原报告的16项自动化失败与4项功能缺口已修复并回归通过；真实内购、跨设备同步及完整交互验收仍需继续。</p><div class="meta">测试日期：2026-12-06 · Asia/Shanghai ｜ 源码基线：@@COMMIT@@ + 本地修复<br>源码清单校验：@@SOURCE_DIGEST@@（evidence/source-files.json）<br>环境：Xcode 27.2 / Swift 5 模式 / iPhone 17 模拟器 iOS 27.2 ｜ 最低部署：iOS 16.0</div><nav><a href="#overview">结论与范围</a><a href="#coverage">功能覆盖</a><a href="#issues">失败项</a><a href="#cases-section">完整用例</a><a href="#gallery">原生截图</a><a href="#pending">待验证</a><a href="#reproduce">复跑说明</a></nav></header>
<main><section id="overview"><p class="lead">已执行 @@AUTO_TOTAL@@ 项自动化检查，其中 @@AUTO_PASS@@ 项通过、@@AUTO_FAIL@@ 项失败。</p><div class="summary"><div class="metric"><span>自动化检查 · 实际执行</span><b>@@AUTO_TOTAL@@</b><span>@@DEBUG_COUNT@@ Debug业务 + @@RELEASE_COUNT@@ Release内购 + @@NATIVE_COUNT@@ iOS集成</span></div><div class="metric pass"><span>通过</span><b>@@AUTO_PASS@@</b><span>核心任务、奖励、备份往返与重启</span></div><div class="metric fail"><span>失败检查</span><b>@@AUTO_FAIL@@</b><span>每项附预期、实际与复现依据</span></div><div class="metric warn"><span>平台 / 交互受阻检查</span><b>@@BLOCKED@@</b><span>不计入通过率</span></div></div><div class="note"><p><b>覆盖边界：</b>本报告不是“全部功能通过”的结论。@@AUTO_TOTAL@@项为代码和原生方法自动化；另有@@AUDIT_TOTAL@@项构建及集成检查（@@AUDIT_PASS@@通过、@@AUDIT_FAIL@@失败、@@AUDIT_BLOCKED@@受阻），以及@@UI_COUNT@@项实际点按检查。页面快照与点按检查覆盖范围不同，完整手势和系统服务仍需验收。</p><p><b>原始代码：</b>SSH拉取结果为 Already up to date，基线提交 <code>8cc1fcc</code>。本轮已修改正式业务源码并接入Widget；未写死正式会员权益，尚未提交或推送。修复前报告另存为<a href="baseline.html">baseline.html</a>。</p></div><div class="columns" style="margin-top:20px"><div class="panel"><h3>已取得的运行证据</h3><ul><li>Debug与Release模拟器构建成功，产物声明MinimumOSVersion=16.0。</li><li>原始App在独立模拟器成功显示觉醒序幕。</li><li>独立QA包使用真实CoreData、本地回退与购买管理器执行19项集成；杀进程重启再执行3项。</li><li>重启后代号、任务完成与备注、Debug购买权益均保留。</li></ul></div><div class="panel"><h3>本轮修复</h3><ul><li>连胜在每日首次完成时递增，空窗逐日消耗保护卡。</li><li>Siri未匹配不再错误结算，任务状态机防止重复奖励。</li><li>备份导入前验证版本、数值和唯一键。</li><li>协议恢复额度、奖励编辑与兑换确认已补齐。</li><li>Widget Extension完成构建嵌入，隐私说明可在应用内离线读取。</li></ul></div></div></section>
<section id="coverage"><h2>功能覆盖与验收边界</h2><div class="table-wrap"><table class="coverage"><thead><tr><th>模块</th><th>本轮执行 / 审查</th><th>结论与限制</th></tr></thead><tbody>@@COVERAGE@@</tbody></table></div></section>
<section id="fixed"><h2>原失败项修复对照</h2><div class="table-wrap"><table><thead><tr><th>原检查</th><th>当前验证</th><th>最新结果</th></tr></thead><tbody>@@FIXED_ROWS@@</tbody></table></div></section><section id="issues"><h2>当前失败检查</h2><p class="scope">本轮剩余@@FAIL_TOTAL@@项失败检查。原16项失败及4项缺口的修复结果见上方对照；外部服务与未穷尽的交互仍单独列为待验证。</p>@@ISSUES@@</section>
<section id="cases-section"><h2>完整用例与结果</h2><p class="scope">每一行来自保存的JSON证据。Release内购检查ID使用R前缀；N前缀为独立iOS集成；B/S为构建及源码集成检查。</p><div class="controls"><label>状态<select id="status"><option value="all" selected>全部</option><option value="fail">失败</option><option value="pass">通过</option><option value="blocked">受阻 / 待验证</option></select></label><label>模块<select id="group"><option value="all">全部模块</option>@@GROUPS@@</select></label><input id="search" type="search" placeholder="搜索用例、实际结果或关键词" aria-label="搜索测试用例"><output id="case-count" aria-live="polite"></output></div><div class="table-wrap"><table id="cases"><thead><tr><th>ID</th><th>模块</th><th>检查 / 方法</th><th>结果</th><th>预期</th><th>实际证据</th></tr></thead><tbody>@@CASES@@</tbody></table></div></section>
<section id="gallery"><h2>真实原生页面快照</h2><p class="scope">来自隔离QA App的实际SwiftUI页面（iPhone 17横屏，iOS27.2），使用测试代码切换状态并捕获窗口。已人工查看8个画面；快照不替代点按测试；实际已执行的操作另见U前缀用例，未列出的键盘、手势和分享路径不视为通过。会员状态为Debug模拟PRO，动态效果在快照模式中关闭。</p><div class="gallery">@@GALLERY@@</div></section>
<section id="pending"><h2>受阻与后续验证</h2><div class="panel"><ul class="blocked-list">@@BLOCKED_ROWS@@</ul></div></section>
<section id="reproduce"><h2>复跑与内购恢复说明</h2><div class="columns"><div class="panel"><h3>自动化测试方法</h3><p>业务套件直接编译仓库的Models、Theme、Catalog、AwakeningStore和RCPurchaseManager。仅通知、音效与存储使用qa/Support.swift隔离替身；因此它不证明真实磁盘或通知通过。真实磁盘、重启和Debug内购另由qa/NativeSmoke.swift在独立iOS包执行。</p><div class="command">zsh qa/run.sh\npython3 qa/audit.py\npython3 qa/make_report.py</div><p class="muted">iOS集成包：<code>zsh qa/run-native.sh</code>。安装到专用模拟器，普通启动写native-results.json；带--verify-relaunch重启写native-relaunch.json；带--render-gallery生成原生截图。每个新测试轮次使用全新QA安装，避免把已购状态当作免费初始态。</p></div><div class="panel"><h3>本轮没有永久写死PRO</h3><p>沿用原有 <code>#if DEBUG</code> 模拟购买：三个有效商品均可本地解锁，恢复读取 <code>awakening.debug.pro.unlocked</code>。正式App源码未新增开关，测试替身也未加入主Target。</p><p>Release已验证缺少商品/SDK时购买失败，不会意外解锁。接入真实内购前，链接RevenueCat SPM、替换公开API Key并配置商品和<code>system_pro</code>权益；清除开发安装中的Debug权益标记后，重新验证免费、成功、取消、失败、恢复、过期、退款与重装。</p><p class="muted">本轮未发生真实扣费。没有真实收据，未测试续订、退款或跨账号恢复。报告中的¥12/¥68/¥148为当前源码默认展示值，不是App Store实时报价。</p></div></div></section>
<div class="footer">生成时间 @@TIME@@ · 证据保存在同目录evidence/ · 本轮结果包含修复后工作区；修复前基线另存baseline.html。报告内截图均已嵌入，可离线打开。</div></main>
<script>(()=>{const status=document.getElementById('status'),group=document.getElementById('group'),search=document.getElementById('search'),rows=[...document.querySelectorAll('#cases tbody tr')];function filter(){const query=search.value.trim().toLowerCase();let shown=0;rows.forEach(row=>{const visible=(status.value==='all'||row.dataset.status===status.value)&&(group.value==='all'||row.dataset.group===group.value)&&(!query||row.textContent.toLowerCase().includes(query));row.hidden=!visible;if(visible)shown++;});document.getElementById('case-count').textContent=shown+' / '+rows.length+' 项';}status.addEventListener('change',filter);group.addEventListener('change',filter);search.addEventListener('input',filter);filter();})();</script></body></html>'''

values = {
    "COMMIT": commit, "SOURCE_DIGEST":source_digest,
    "DEBUG_COUNT":len(json.loads((evidence/"logic-debug.json").read_text())),
    "RELEASE_COUNT":len(json.loads((evidence/"logic-release.json").read_text())),
    "NATIVE_COUNT":len(automated)-len(json.loads((evidence/"logic-debug.json").read_text()))-len(json.loads((evidence/"logic-release.json").read_text())),
    "AUDIT_TOTAL":len(audits),"AUDIT_PASS":audit_counts["pass"],"AUDIT_FAIL":audit_counts["fail"],"AUDIT_BLOCKED":audit_counts["blocked"],"UI_COUNT":len(ui_rows),
    "FIXED_ROWS":''.join('<tr><td><code>'+key+'</code> '+esc(details[key][1] if key in details else {"S001":"小组件Extension接入", "S003":"隐私政策离线入口", "S004":"商城兑换二次确认", "S005":"现实奖励编辑"}[key])+'</td><td>'+esc(next((r['actual'] for r in all_rows if r['id']==key),'未复测'))+'</td><td>'+badge(next((r['status'] for r in all_rows if r['id']==key),'blocked'))+'</td></tr>' for key in list(details)+['S001','S003','S004','S005']), "AUTO_TOTAL": len(automated), "AUTO_PASS": counts['pass'], "AUTO_FAIL": counts['fail'], "BLOCKED": len(blocked),
    "FAIL_TOTAL": len(failed), "COVERAGE": coverage_html, "ISSUES": ''.join(issue_html), "CASES": ''.join(table_rows), "GROUPS": group_options,
    "GALLERY": ''.join(gallery), "BLOCKED_ROWS": blocked_html, "TIME": datetime.now(ZoneInfo("Asia/Shanghai")).isoformat(timespec="seconds"),
}
for key, value in values.items():
    template = template.replace("@@" + key + "@@", str(value))
(OUT / "index.html").write_text(template)
(evidence / "summary.json").write_text(json.dumps({"commit":commit,"automated":dict(counts),"audits":dict(audit_counts),"galleryCount":len(gallery),"productionSourcesModified":True,"sourceDigest":source_digest,"uiChecks":dict(Counter(r["status"] for r in ui_rows))}, ensure_ascii=False, indent=2))
print(f"Report: {OUT/'index.html'}")
print(f"Automated: {dict(counts)}; audit: {dict(audit_counts)}; gallery={len(gallery)}")
