#!/bin/sh
# run.sh: builds the test app for the simulator, opens it on an iPhone and takes a picture of each page into build/.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
APP="$HERE/build/LetraTeste.app"
mkdir -p "$APP"
cp "$HERE/Info.plist" "$APP/"
xcrun -sdk iphonesimulator clang -target "$(uname -m)-apple-ios17.0-simulator" -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
    -fobjc-arc -g -Wno-deprecated-declarations -I"$SRC" "$HERE/main.m" "$SRC/Core/Languages/pt_BR.m" "$SRC/Redesigned/Lyrics/LyricsShare.m" \
    "$SRC/Shared/Lyrics/KaraokeLines.m" "$SRC/Shared/Lyrics/KaraokeTiming.m" "$SRC/Shared/Lyrics/KaraokeBody.m" "$SRC/Shared/Lyrics/Romanise.m" "$SRC/Shared/AdBlock/Protobuf.m" \
    -framework UIKit -framework CoreGraphics -framework QuartzCore -framework CoreText -framework NaturalLanguage -framework Foundation -o "$APP/LetraTeste"
codesign -s - -f "$APP"
xcrun simctl list devices available
PHONE=$(xcrun simctl list devices available | grep -E "iPhone" | tail -1 | grep -oE "[0-9A-F-]{36}")
xcrun simctl boot "$PHONE" || true
xcrun simctl bootstatus "$PHONE"
xcrun simctl install "$PHONE" "$APP"
for page in lista editor opcoes; do
    xcrun simctl launch --terminate-running-process "$PHONE" teste.vitrine.letra "$page"
    READY="$(xcrun simctl get_app_container "$PHONE" teste.vitrine.letra data)/Documents/pronto-$page"
    for _ in $(seq 180); do [ -f "$READY" ] && break; sleep 1; done
    [ -f "$READY" ] || { echo "$page did not open"; exit 1; }
    xcrun simctl io "$PHONE" screenshot "$HERE/build/$page.png"
done
cp "$(xcrun simctl get_app_container "$PHONE" teste.vitrine.letra data)/Documents/copiada.png" "$HERE/build/"
