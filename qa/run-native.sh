#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
qa_native_root="${TMPDIR:-/tmp}/awakening-native-qa"
mkdir -p "$qa_native_root"
export QA_NATIVE_ROOT="$qa_native_root"
export QA_NATIVE_BUNDLE_SUFFIX="${QA_NATIVE_BUNDLE_SUFFIX:-qa}"
python3 - <<'PY'
import os, shutil
from pathlib import Path
out=Path(os.environ['QA_NATIVE_ROOT'])
for name in ('System','SystemWidget','System.xcodeproj'):
    shutil.copytree(name,out/name,dirs_exist_ok=True)
(out/'System/SystemApp.swift').write_text(Path('qa/NativeSmoke.swift').read_text())
p=out/'System.xcodeproj/project.pbxproj'
suffix=os.environ['QA_NATIVE_BUNDLE_SUFFIX']
p.write_text(p.read_text().replace('PRODUCT_BUNDLE_IDENTIFIER = com.zpbjust.system;', f'PRODUCT_BUNDLE_IDENTIFIER = com.zpbjust.system.{suffix};').replace('PRODUCT_BUNDLE_IDENTIFIER = com.zpbjust.system.widget;', f'PRODUCT_BUNDLE_IDENTIFIER = com.zpbjust.system.{suffix}.widget;'))
PY
xcodebuild -project "$qa_native_root/System.xcodeproj" -scheme System -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath "$qa_native_root/build" CODE_SIGNING_ALLOWED=NO 'SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG QA_SIMULATED_PURCHASES' ARCHS=arm64 ONLY_ACTIVE_ARCH=YES -jobs 2 build > "$qa_native_root/build.log" 2>&1
echo "$qa_native_root/build/Build/Products/Debug-iphonesimulator/System.app"
