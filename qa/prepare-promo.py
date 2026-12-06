import shutil
from pathlib import Path
out=Path('/tmp/awakening-promo-native')
for name in ('System','SystemWidget','System.xcodeproj'):
 shutil.copytree(name,out/name,dirs_exist_ok=True)
p=out/'System.xcodeproj/project.pbxproj'
p.write_text(p.read_text().replace('PRODUCT_BUNDLE_IDENTIFIER = com.zpbjust.system;', 'PRODUCT_BUNDLE_IDENTIFIER = com.zpbjust.system.promo;').replace('PRODUCT_BUNDLE_IDENTIFIER = com.zpbjust.system.widget;', 'PRODUCT_BUNDLE_IDENTIFIER = com.zpbjust.system.promo.widget;'))
s=Path('qa/PromoApp.swift').read_text().replace('import SwiftUI','import SwiftUI\nimport UIKit')
s=s.replace('                    }\n                }','''                    }
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    if let window = UIApplication.shared.connectedScenes.compactMap({$0 as? UIWindowScene}).flatMap(\\.windows).first(where:{$0.isKeyWindow}) {
                        let renderer=UIGraphicsImageRenderer(bounds:window.bounds)
                        let image=renderer.image{_ in window.drawHierarchy(in:window.bounds,afterScreenUpdates:true)}
                        let docs=FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
                        try? image.pngData()?.write(to:docs.appendingPathComponent("promo-"+scene+".png"))
                    }
                }''')
(out/'System/SystemApp.swift').write_text(s)
# Known configured prices appear only in the disposable screenshot fixture.
p=out/'System/RevenueCat/RCPurchaseManager.swift';s=p.read_text()
for price in ('¥5','¥12','¥18'):s=s.replace('priceDisplay: "加载价格…"',f'priceDisplay: "{price}"',1)
p.write_text(s)
