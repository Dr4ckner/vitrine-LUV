#!/usr/bin/env bash
# Test branch only: pictures and texts of harness/karaoke-texts, this checkout's and main's.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/karaoke; WORK=$(mktemp -d); mkdir -p "$OUT"; udid=""
git archive origin/main tweak/Sources | tar -x -C "$WORK"
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-karaoke "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
echo "$phone $runtime" | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null
shot() { # name, language, what to show
    xcrun simctl launch --terminate-running-process "$udid" com.vojta.karaoketexts -spotifyglass.language "$2" -show "$3" -out "$OUT/$1.txt" >/dev/null
    sleep "${4:-12}"
    xcrun simctl io "$udid" screenshot "$OUT/$1.png" 2>/dev/null
}
for tree in now before; do
    [ $tree = now ] && export SRC=$PWD/tweak/Sources || export SRC=$WORK/tweak/Sources
    sh harness/karaoke-texts/build.sh
    xcrun simctl install "$udid" harness/karaoke-texts/build/KaraokeTexts.app
    shot $tree-airplay-pt pt-BR airplay 20
    shot $tree-hot-pt pt-BR hot
    [ $tree = now ] || continue
    shot now-stage-pt pt-BR stage
    shot now-elsewhere-pt pt-BR elsewhere
    for code in de es fr it ja ko nl pl ru vi zh-Hans en; do shot "now-hot-$code" "$code" hot 5; done
done
ls "$OUT"
