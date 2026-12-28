#!/bin/sh
# Test branch only: main.m with the sources in SRC, for the simulator.
set -e
cd "$(dirname "$0")"
SRC=${SRC:-../../tweak/Sources}
APP=build/DownloadTexts.app
rm -rf build; mkdir -p "$APP"
xcrun -sdk iphonesimulator clang -target "$(uname -m)-apple-ios18.0-simulator" -fobjc-arc -g -O0 -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" -Wno-deprecated-declarations \
    -I"$SRC" main.m ../scene.m "$SRC/Shared/ModelDownload/SGModelStore.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLanguage.m" "$SRC"/Core/Languages/*.m "$SRC/Core/SGUIMode.m" "$SRC/Core/SGFlagForce.m" \
    -framework UIKit -framework QuartzCore -framework Foundation -framework Network -o "$APP/DownloadTexts"
sed -n '/^<?xml/,/^<\/dict><\/plist>/p' ../sing/build-sim.sh | sed -e 's/SingHarness/DownloadTexts/g' -e 's/com.vojta.singharness/com.vojta.downloadtexts/' \
    -e 's|<key>UILaunchScreen</key><dict/>|&<key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/><key>NSAllowsArbitraryLoads</key><true/></dict>|' > "$APP/Info.plist"
plutil -lint "$APP/Info.plist"
codesign -f -s - "$APP" >/dev/null 2>&1
echo "built $APP"
