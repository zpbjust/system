#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
qa_build_dir="${TMPDIR:-/tmp}/awakening-qa-logic"
qa_report_dir="${QA_REPORT_DIR:-reports/2026-12-06/evidence}"
mkdir -p "$qa_build_dir" "$qa_report_dir"
qa_sources=(System/Core/Models.swift System/Core/Theme.swift System/Core/BuiltInCatalog.swift System/Store/AwakeningStore.swift System/RevenueCat/RCConfiguration.swift System/RevenueCat/RCPurchaseManager.swift qa/Support.swift qa/LogicTests.swift)
xcrun swiftc -swift-version 5 -D DEBUG -D QA_SIMULATED_PURCHASES -parse-as-library "${qa_sources[@]}" -o "$qa_build_dir/LogicTests"
TZ=Asia/Shanghai "$qa_build_dir/LogicTests" "$qa_report_dir/logic-debug.json"
xcrun swiftc -swift-version 5 -parse-as-library "${qa_sources[@]}" -o "$qa_build_dir/LogicTestsRelease"
TZ=Asia/Shanghai "$qa_build_dir/LogicTestsRelease" "$qa_report_dir/logic-release.json" --release-iap
xcrun swiftc -swift-version 5 -D DEBUG -parse-as-library "${qa_sources[@]}" -o "$qa_build_dir/LogicTestsOrdinaryDebug"
TZ=Asia/Shanghai "$qa_build_dir/LogicTestsOrdinaryDebug" "$qa_report_dir/logic-ordinary-debug.json" --release-iap
QA_REPORT_DIR="$qa_report_dir" python3 - <<'PY'
import json, sys, os
from pathlib import Path
rows=[]
for name in ('logic-debug.json','logic-release.json','logic-ordinary-debug.json'):
    rows.extend(json.loads((Path(os.environ['QA_REPORT_DIR'])/name).read_text()))
sys.exit(1 if any(row['status']=='fail' for row in rows) else 0)
PY
