#!/usr/bin/env bash
# Test branch only: pictures of the Live Activity card and of its page's preview.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/card; mkdir -p "$OUT"; udid=""
# The extension as the IPA build makes it, for a phone.
cat > /tmp/Host.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>com.example.host</string><key>CFBundleShortVersionString</key><string>1.0</string><key>CFBundleVersion</key><string>1</string></dict></plist>
P
./scripts/build-extension.sh /tmp/Host.plist "$PWD/out/ext" 2>&1 | tee "$OUT/extension.txt"
ls -lR out/ext >> "$OUT/extension.txt"
grep -c "Nada a seguir" out/ext/SpotifyGlassLiveActivity.appex/SpotifyGlassLiveActivity | tee -a "$OUT/extension.txt"
sh harness/live-activity-card/build.sh
sh harness/live-activity-page/build.sh
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-card "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
echo "$phone $runtime" | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl install "$udid" harness/live-activity-card/build/LiveActivityCardHarness.app
xcrun simctl install "$udid" harness/live-activity-page/build/LiveActivityPageHarness.app
shot() { # name, bundle, arguments
    name=$1; shift
    xcrun simctl launch --terminate-running-process "$udid" "$@"
    for try in $(seq 15); do   # until it has drawn: a black screen is a small file
        sleep 4
        xcrun simctl io "$udid" screenshot "$OUT/$name.png" 2>/dev/null
        [ "$(stat -f %z "$OUT/$name.png")" -gt 120000 ] && break
    done
    echo "$name: try $try, $(stat -f %z "$OUT/$name.png") bytes" | tee -a "$OUT/phone.txt"
}
C=com.vojta.liveactivitycardharness; P=com.vojta.liveactivitypageharness
shot warmup $C en
for code in pt-BR de ru it ja; do shot "card-$code" $C $code; done
for code in en pt-BR ja; do shot "timer-$code" $C $code timer; done
shot page $P view=2 -spotifyglass.language pt-BR
shot page-note $P view=1 -spotifyglass.language pt-BR
