#!/usr/bin/env bash
set -euo pipefail
WORKSPACE=".swiftpm/xcode/package.xcworkspace"
SCHEME="OTPFields"
DERIVED="./DerivedData"

xcodebuild -workspace "$WORKSPACE" -scheme "$SCHEME" -destination 'platform=macOS,arch=arm64' -derivedDataPath "$DERIVED" clean build

xcodebuild -workspace "$WORKSPACE" -scheme "$SCHEME" -destination 'platform=macOS,variant=Mac Catalyst' -derivedDataPath "$DERIVED" clean build

SIMS=$(xcrun simctl list devices available | sed -n 's/^[[:space:]]*//p' | grep -E 'iPhone|iPad' | awk -F '(' '{print $1}' | sed 's/[[:space:]]*$//' | sort -u)
for sim in $SIMS; do
  xcodebuild -workspace "$WORKSPACE" -scheme "$SCHEME" -destination "platform=iOS Simulator,name=$sim" -derivedDataPath "$DERIVED" build || true
done

