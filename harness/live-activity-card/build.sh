#!/bin/sh
# The Live Activity's own card (extension/LiveActivity/LiveActivityWidget.swift) in an app's window, to see its words in
# each language, which a simulator's lock screen is slow to show. Its words are the generated ones the extension gets.
#
#     ./build.sh && xcrun simctl install <udid> build/LiveActivityCardHarness.app
#     xcrun simctl launch <udid> com.vojta.liveactivitycardharness pt-BR [timer]
set -e
cd "$(dirname "$0")"
ROOT=$(cd ../.. && pwd)
APP=build/LiveActivityCardHarness.app
rm -rf build; mkdir -p "$APP"
python3 "$ROOT/scripts/live-activity-words.py" build/CardWords.swift
# One file, for the views' sake, without the extension's own start.
{ sed '/^@main$/d' "$ROOT/extension/LiveActivity/LiveActivityWidget.swift"; cat cards.swift; } > build/Card.swift

SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun -sdk iphonesimulator swiftc -target x86_64-apple-ios18.0-simulator -sdk "$SDK" -parse-as-library -module-name LiveActivityCardHarness \
    build/Card.swift build/CardWords.swift "$ROOT/extension/LiveActivity/Controls.swift" \
    "$ROOT/tweak/Sources/Shared/LiveActivity/LiveActivityShared.swift" -o "$APP/LiveActivityCardHarness"

cat > "$APP/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>LiveActivityCardHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.liveactivitycardharness</string>
<key>CFBundleName</key><string>LiveActivityCardHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
</dict></plist>
PLIST
echo "built harness/live-activity-card/$APP"
