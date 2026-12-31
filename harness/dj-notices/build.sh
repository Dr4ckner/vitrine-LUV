#!/bin/sh
# Test branch only. TABLE names the language.
set -e
cd "$(dirname "$0")"
SRC=$(cd ../../tweak/Sources && pwd)
TABLE=${TABLE:-pt_BR}
APP=build/DJNotices.app
rm -rf build; mkdir -p "$APP"
sed -n '/^static UIWindow \*activeWindow/,/^@interface SGAlbumQueueRow/p' "$SRC/Shared/AlbumQueue/AlbumQueueMenu.x" | sed '$d' > build/notice.inc
xcrun -sdk iphonesimulator clang -target "$(uname -m)-apple-ios18.0-simulator" -fobjc-arc -g -O0 -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
    -Wno-deprecated-declarations -Wno-undeclared-selector -I"$SRC" -I. "-DTABLE=SGLanguage_$TABLE" main.m ../scene.m "$SRC/Core/Languages/$TABLE.m" \
    -framework UIKit -framework CoreGraphics -framework QuartzCore -framework Foundation -o "$APP/DJNotices"
sed -n '/^<?xml/,/^<\/dict><\/plist>/p' ../sing/build-sim.sh | sed -e 's/SingHarness/DJNotices/g' -e 's/com.vojta.singharness/com.vojta.djnotices/' > "$APP/Info.plist"
plutil -lint "$APP/Info.plist"
codesign -f -s - "$APP" >/dev/null 2>&1
