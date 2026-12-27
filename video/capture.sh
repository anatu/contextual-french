#!/bin/zsh
# Captures real app screens for the pitch video into video/build/screens.
set -euo pipefail
cd "$(dirname "$0")/.."
out=video/build; mkdir -p $out/screens
xcodegen generate -q
device=$(xcrun simctl create "Pitch iPhone" "iPhone 17 Pro")
trap 'xcrun simctl delete $device' EXIT
xcrun simctl bootstatus $device -b >/dev/null
xcrun simctl status_bar $device override --time 14:20 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 --operatorName ""
# Show the on-screen keyboard even though the Mac has one.
for domain in com.apple.keyboard.preferences com.apple.Preferences; do
  xcrun simctl spawn $device defaults write $domain AutomaticMinimizationEnabled -bool NO
done
rm -rf $out/capture.xcresult $out/attachments
tests=(Station PickMeaning Cafe Conversation)
TEST_RUNNER_CAPTURE_DEMO=1 xcodebuild test -project ContextualFrench.xcodeproj -scheme App -destination "id=$device" \
  -derivedDataPath $out/derived -resultBundlePath $out/capture.xcresult \
  ${tests/#/-only-testing:AppUITests/DemoCapture/test} | grep -E "error:|Test Case.*(passed|failed)" || true
rm -rf $out/screens; mkdir $out/screens
xcrun xcresulttool export attachments --path $out/capture.xcresult --output-path $out/attachments >/dev/null
python3 - $out/attachments $out/screens <<'P'
import json, os, re, shutil, sys
source, target = sys.argv[1:]
for test in json.load(open(f"{source}/manifest.json")):
    for item in test["attachments"]:
        name = re.sub(r"_\d+_[0-9A-F-]{36}", "", item["suggestedHumanReadableName"])
        shutil.copy(f"{source}/{item['exportedFileName']}", f"{target}/{name}")
P
rm -rf $out/capture.xcresult $out/attachments
ls $out/screens | sed 's/-[0-9]*\.png//' | sort | uniq -c
