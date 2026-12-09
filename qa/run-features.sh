#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
qa_build_dir="${TMPDIR:-/tmp}/awakening-dec8-logic"
qa_report_dir="${QA_REPORT_DIR:-reports/2026-12-08/evidence}"
mkdir -p "$qa_build_dir" "$qa_report_dir"
# macOS CLI exercises the unchanged business logic; iOS UI is built separately.
python3 - "$qa_build_dir" <<'PY'
from pathlib import Path
import sys
source=Path('System/Core/Theme.swift').read_text()
Path(sys.argv[1],'ThemeTypes.swift').write_text(source.split('struct ChamferedShape:',1)[0])
PY
qa_sources=(System/Core/Models.swift "$qa_build_dir/ThemeTypes.swift" System/Core/BuiltInCatalog.swift System/Store/AwakeningStore.swift System/RevenueCat/RCConfiguration.swift System/RevenueCat/RCPurchaseManager.swift qa/Support.swift)
xcrun swiftc -swift-version 5 -D DEBUG -D QA_SIMULATED_PURCHASES -parse-as-library "${qa_sources[@]}" qa/FeatureTests20261208.swift -o "$qa_build_dir/Features"
TZ=Asia/Shanghai "$qa_build_dir/Features" "$qa_report_dir/features.json"
xcrun swiftc -swift-version 5 -parse-as-library "${qa_sources[@]}" qa/LogicTests.swift -o "$qa_build_dir/IAPRelease"
TZ=Asia/Shanghai "$qa_build_dir/IAPRelease" "$qa_report_dir/logic-release.json" --release-iap
xcrun swiftc -swift-version 5 -D DEBUG -parse-as-library "${qa_sources[@]}" qa/LogicTests.swift -o "$qa_build_dir/IAPDebug"
TZ=Asia/Shanghai "$qa_build_dir/IAPDebug" "$qa_report_dir/logic-ordinary-debug.json" --release-iap
python3 - "$qa_report_dir" <<'PY'
import json,sys
from pathlib import Path
rows=sum((json.loads((Path(sys.argv[1])/n).read_text()) for n in ['features.json','logic-release.json','logic-ordinary-debug.json']),[])
sys.exit(1 if any(x['status']=='fail' for x in rows) else 0)
PY
