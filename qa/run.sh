#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
qa_build_dir="${TMPDIR:-/tmp}/awakening-qa-logic"
mkdir -p "$qa_build_dir" reports/2026-12-06/evidence
qa_sources=(System/Core/Models.swift System/Core/Theme.swift System/Core/BuiltInCatalog.swift System/Store/AwakeningStore.swift System/RevenueCat/RCConfiguration.swift System/RevenueCat/RCPurchaseManager.swift qa/Support.swift qa/LogicTests.swift)
xcrun swiftc -swift-version 5 -D DEBUG -parse-as-library "${qa_sources[@]}" -o "$qa_build_dir/LogicTests"
TZ=Asia/Shanghai "$qa_build_dir/LogicTests" reports/2026-12-06/evidence/logic-debug.json
xcrun swiftc -swift-version 5 -parse-as-library "${qa_sources[@]}" -o "$qa_build_dir/LogicTestsRelease"
TZ=Asia/Shanghai "$qa_build_dir/LogicTestsRelease" reports/2026-12-06/evidence/logic-release.json --release-iap
python3 - <<'PY'
import json, sys
from pathlib import Path
rows=[]
for name in ('logic-debug.json','logic-release.json'):
    rows.extend(json.loads((Path('reports/2026-12-06/evidence')/name).read_text()))
sys.exit(1 if any(row['status']=='fail' for row in rows) else 0)
PY
