#!/bin/bash
# Builds build/Barmodoro.app. Needs the Xcode Command Line Tools.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$DIR/build/Barmodoro.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$DIR/Info.plist" "$APP/Contents/Info.plist"
swiftc -O -swift-version 5 \
    -target "$(uname -m)-apple-macos13.0" \
    "$DIR"/Sources/*.swift \
    -o "$APP/Contents/MacOS/Barmodoro"
# Ad-hoc signature: enough to run on the Mac that built it.
codesign --force --sign - "$APP"
echo "Built $APP"
