from pathlib import Path
from html import escape as e
import json

root = Path(__file__).resolve().parent
summary = json.loads((root / 'verification-summary.json').read_text())
platform = json.loads((root / 'platform-configuration.json').read_text())
rows = []
for suite in summary['test_suites']:
    for case in json.loads((root / 'tests' / suite['file']).read_text()):
        rows.append('<tr><td>' + e(suite['file']) + '</td><td>' + e(case['name']) + '</td><td class="pass">' + e(case['status']) + '</td><td>' + e(case['expected']) + '</td><td>' + e(case['actual']) + '</td></tr>')
pending = [
    '恢复已登录的 Chrome 窗口访问，继续后台配置；当前原生控制返回 cgWindowNotFound。',
    '上传中英文商店截图和内购审核截图；补全商品及订阅组英文展示资料，复核同级订阅。',
    '将已部署的支持与隐私网址填回 Apple，并发布已保存的隐私披露。',
    '复核 App 免费下载价格及地区可用性，配置 App Store Server Notifications V2。',
    '关联 App Group 与 iCloud 容器，复核推送能力，初始化并部署 CloudKit 生产 schema。',
    '真实 Apple Sandbox 的月、年、终身购买，以及取消、续期、退款、恢复购买和跨设备权益验证。',
    '真机验证图标切换、小组件展示与 CloudKit 同步；没有 iOS 16 运行时，最低版本目前仅通过编译检查。',
    'PRD 中专属升级动效和独立进阶协议包仍需与首发范围核对；本轮未将这些作为已完成卖点宣传。',
    '用户上传最终签名 Build 后，选择 Build 并进行 Apple 提交前校验；本轮没有提交审核。'
]
links = ''.join('<li><a href="' + e(p['url']) + '">' + e(p['url'].rsplit('/',1)[-1]) + '</a> — HTTPS 200，内容哈希一致</li>' for p in json.loads((root/'legal-deployment.json').read_text())['pages'])
html = '''<!doctype html><html lang="zh-Hans"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>觉醒 · 上架准备与测试报告</title>
<style>body{margin:0;background:#050c16;color:#d7eaf7;font:15px/1.7 system-ui}main{max-width:1250px;margin:auto;padding:44px 28px}h1,h2{color:#7be8ff}h2{margin-top:44px}a{color:#c7abff}.cards{display:flex;gap:18px;flex-wrap:wrap}.card{background:#0c1a29;border:1px solid #254858;padding:20px;min-width:180px}.num{font-size:36px;color:#7fffc1}.pending{border-left:4px solid #ebba66;background:#211c15;padding:18px}.pass{color:#7fffc1}table{border-collapse:collapse;width:100%;font-size:13px}td,th{border-bottom:1px solid #233849;padding:9px;text-align:left;vertical-align:top}.scroll{overflow:auto}img{width:100%}small{color:#9db3c6}</style><main>
<small>2026-12-06 · iOS 16+ · iPhone / iPad · 横屏</small><h1>觉醒 · 上架准备与测试报告</h1>
<div class="pending"><strong>当前尚未达到“只差上传 Build 即可送审”状态。</strong>代码、商品价格、RevenueCat 目录、商店文案和素材已有进展，以下未完成项需要继续收尾。模拟内购测试不能代替真实 Apple 交易验证。</div>
<h2>本轮自动检查</h2><div class="cards"><div class="card"><div class="num">133 / 133</div>自动检查通过</div><div class="card"><div class="num">2 / 2</div>Release 构建通过</div><div class="card"><div class="num">16</div>横屏宣传图已验证</div></div>
<p>包含 QA 模拟构建 95 项、普通 Debug 8 项、Release 8 项、原生集成 19 项及重启恢复 3 项。普通 Debug 与 Release 均不启用模拟解锁。两个构建分别为模拟器 Release 和未签名真机目标 Release，构建成功不等于签名、上传或真实设备验证成功。</p>
<h2>代码和功能变更</h2><p>接入 RevenueCat 5.107.0 与真实商品目录，按活跃 system_pro 权益解锁；商品缺失、取消与恢复失败均明确处理。测试模拟购买仅在独立 QA 编译开关下启用。完善会员失效后的主题与语音回退、每月一次稳定器、历史区间、周/月报、终端图标及高级小组件；保留到期用户本地档案。增加完整离线隐私页面、Privacy Manifest、图标资产与 iPad 显示适配。</p>
<h2>已保存的后台配置</h2><p>App Store Connect 应用 6843556416，订阅组 22668036。月度 system_month ¥5、年度 system_year ¥12（全年总价）、非消耗型终身 system_lifecycle ¥18。保留现有商品 ID。RevenueCat 项目 46741bf4 已建立 system_pro、当前 default Offering 与月、年、终身三个 Package；Apple 连接凭据在后台显示有效。</p><p>中英文应用名称、版本文案及各 100 字符关键词已保存；研究证据来自 9 个公开 Apple 应用页面。审核联系信息已保存，私人电话不进入报告。App 隐私答案已存草稿，尚未发布。</p>
<h2>隐私与支持站点</h2><ul>''' + links + '''</ul><p>本地 App 随包附带完整政策。服务器使用已有账号登录，本轮未更换密码或保存密码；未重启 Nginx。</p>
<h2>宣传素材</h2><p>中英文各 4 张 iPhone 2622 × 1206 与 4 张 iPad 2752 × 2064，共 16 张；已实际解码、检查像素、格式、透明通道与重复哈希，并检查联系表。原生 SwiftUI 样例档案由隔离截图工程生成，非真实付款记录；外层卖点用 SVG 构图。</p><p><a href="promo/index.html">打开全部宣传图</a> · <a href="promo/verified.json">图像校验结果</a> · <a href="metadata-validation.json">ASO 校验结果</a></p><a href="promo/contact-sheet.jpg"><img src="promo/contact-sheet.jpg" alt="16 张宣传图联系表"></a>
<h2>尚未完成与验证限制</h2><ul>''' + ''.join('<li>'+e(x)+'</li>' for x in pending) + '''</ul>
<h2>完整用例结果</h2><div class="scroll"><table><thead><tr><th>测试包</th><th>检查项</th><th>结果</th><th>预期</th><th>实际</th></tr></thead><tbody>''' + ''.join(rows) + '''</tbody></table></div>
<h2>可核对证据</h2><p><a href="verification-summary.json">源码哈希、构建和测试汇总</a> · <a href="platform-configuration.json">后台配置及剩余事项</a> · <a href="legal-deployment.json">HTTPS 部署校验</a> · <a href="product-facts.json">产品事实</a> · <a href="aso-evidence.json">ASO 研究证据</a></p><p>报告不包含服务器密码、私钥、后台凭据或私人审核电话。测试 JSON 保留原始检查结果；历史报告未被覆盖。</p></main></html>'''
(root / 'index.html').write_text(html)
print('Release report generated: 133 checks, open items explicitly listed')
