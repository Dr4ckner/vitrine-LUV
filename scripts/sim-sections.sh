#!/usr/bin/env bash
# Test branch only: the album page's footer, its headings in Portuguese, measured with each switch off.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/sections; mkdir -p "$OUT"
(cd harness/stock-tabs && ./build.sh) 2>&1 | tee "$OUT/stock-tabs.txt"
sh harness/album/build.sh
APP=harness/album/build/AlbumHarness.app; X=$(mktemp -d)/S.xcassets; mkdir -p "$X" "$APP/SPTStrings.bundle" "$APP/pt.lproj" "$APP/en.lproj"
echo '{"info":{"author":"xcode","version":1}}' > "$X/Contents.json"
asset() { mkdir "$X/_i18n.$1.dataset"; printf '%s' "$2" > "$X/_i18n.$1.dataset/s.json"
  echo '{"data":[{"idiom":"universal","filename":"s.json"}],"info":{"author":"xcode","version":1}}' > "$X/_i18n.$1.dataset/Contents.json"; }
asset en '["More by %1$@","Related music videos","Merch","You might also like"]'
asset pt '["Mais de %1$@","Videoclipes relacionados","Merchandise","Do que talvez você vai gostar"]'
xcrun actool --compile "$APP/SPTStrings.bundle" --platform iphonesimulator --minimum-deployment-target 17.0 "$X" >/dev/null
plutil -create xml1 "$APP/SPTStrings.bundle/Info.plist"
plutil -insert CFBundleIdentifier -string com.vitrine.strings "$APP/SPTStrings.bundle/Info.plist"
udid=""
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    udid=$(xcrun simctl create vitrine-sections "iPhone 17" "$runtime" 2>/dev/null) && break || udid=""
done
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl install "$udid" "$APP"
run() { # language, switch
  xcrun simctl terminate "$udid" com.vojta.albumharness 2>/dev/null || true
  xcrun simctl launch --stdout="$OUT/$1-$2.txt" --stderr="$OUT/$1-$2.txt" "$udid" com.vojta.albumharness -AppleLanguages "($1)" \
    -spotifyglass.redesign.album.notes NO -spotifyglass.redesign.album.motion NO "-spotifyglass.redesign.album.hide.$2" NO >/dev/null
  for _ in $(seq 15); do sleep 2; grep -q "footer" "$OUT/$1-$2.txt" && break; done
  echo "== $1 $2"; grep -iE "footer|headings:" "$OUT/$1-$2.txt" || echo none
}
{ run pt warmup; for s in moreBy videos merch youMightLike other; do run pt $s; done; run en merch; } | tee "$OUT/result.txt"
