#!/bin/sh
# run.sh: builds the test app for the simulator, opens it on an iPhone and takes a picture of each page into build/.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "$HERE/../../tweak/Sources" && pwd)
APP="$HERE/build/LetraTeste.app"
mkdir -p "$APP"
cp "$HERE/Info.plist" "$APP/"
xcrun -sdk iphonesimulator clang -target "$(uname -m)-apple-ios17.0-simulator" -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
    -fobjc-arc -g -Wno-deprecated-declarations -I"$SRC" "$HERE/main.m" "$HERE/spotify.m" "$SRC/Redesigned/Lyrics/SpotifyShare.m" "$SRC/Redesigned/Lyrics/ShareExport.m" "$SRC/Redesigned/Lyrics/ShownWatch.m" "$SRC/Core/SGViewTree.m" "$SRC/Core/Languages/pt_BR.m" "$SRC/Redesigned/Lyrics/LyricsShare.m" "$SRC/Redesigned/Lyrics/LyricsCards.m" \
    "$SRC/Shared/Lyrics/KaraokeLines.m" "$SRC/Shared/Lyrics/KaraokeTiming.m" "$SRC/Shared/Lyrics/KaraokeBody.m" "$SRC/Shared/Lyrics/Romanise.m" "$SRC/Shared/AdBlock/Protobuf.m" \
    -framework UIKit -framework CoreImage -framework CoreGraphics -framework QuartzCore -framework CoreText -framework NaturalLanguage -framework Foundation -o "$APP/LetraTeste"
codesign -s - -f "$APP"
[ "${HARNESS_BUILD_ONLY:-0}" = 0 ] || exit 0
xcrun simctl list devices available
# UDID names the simulator; without it, the last iPhone listed.
PHONE=${UDID:-}
[ -n "$PHONE" ] || PHONE=$(xcrun simctl list devices available | grep -E "iPhone" | tail -1 | grep -oE "[0-9A-F-]{36}")
xcrun simctl boot "$PHONE" || true
xcrun simctl bootstatus "$PHONE"
xcrun simctl install "$PHONE" "$APP"
for page in lista editor estilo fotos-1 fotos-2 fotos-4 fotos-5 cartoes opcoes; do
    xcrun simctl launch --terminate-running-process "$PHONE" teste.vitrine.letra "$page"
    READY="$(xcrun simctl get_app_container "$PHONE" teste.vitrine.letra data)/Documents/pronto-$page"
    for _ in $(seq 180); do [ -f "$READY" ] && break; sleep 1; done
    [ -f "$READY" ] || { echo "$page did not open"; exit 1; }
    "$HERE/../../scripts/sim-shot.sh" "$PHONE" "$HERE/build/$page.png"
done
DATA="$(xcrun simctl get_app_container "$PHONE" teste.vitrine.letra data)/Documents"
# Written once the page is open and has its controls moved, which a slow Mac takes longer over.
for _ in $(seq 60); do [ -f "$DATA/copiada.png" ] && break; sleep 1; done
cp "$DATA/copiada.png" "$DATA"/cartao-*.png "$HERE/build/"
# Which of Spotify's share buttons is pressed, and what opens when none does anything.
rm -f "$DATA/spotify.txt"
xcrun simctl launch --terminate-running-process "$PHONE" teste.vitrine.letra spotify
for _ in $(seq 180); do [ -f "$DATA/spotify.txt" ] && break; sleep 1; done
cat "$DATA/spotify.txt"
tail -1 "$DATA/spotify.txt" | grep -qx OK
# The editor at the size of every iPhone: a few seconds each, on this one simulator. With OWN_SIZE=1, at its own alone.
rm -f "$DATA/tamanhos.txt"
xcrun simctl launch --terminate-running-process "$PHONE" teste.vitrine.letra tamanhos $([ "${OWN_SIZE:-0}" = 0 ] || echo este)
for _ in $(seq 240); do [ -f "$DATA/tamanhos.txt" ] && break; sleep 1; done
cp "$DATA"/tamanho-*.png "$HERE/build/"
cat "$DATA/tamanhos.txt"
tail -1 "$DATA/tamanhos.txt" | grep -qx OK
