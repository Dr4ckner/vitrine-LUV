#!/usr/bin/env bash
# Test branch only: pictures and texts of harness/download-texts, this checkout's and main's.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/downloads; WORK=$(mktemp -d); mkdir -p "$OUT" "$WORK/www/m"; udid=""
git archive origin/main tweak/Sources | tar -x -C "$WORK"
head -c 4096 /dev/zero > "$WORK/www/m/weights.bin"
python3 -m http.server 8123 --bind 127.0.0.1 --directory "$WORK/www" > "$OUT/server.txt" 2>&1 &
server=$!; trap 'kill $server' EXIT
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-downloads "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
echo "$phone $runtime" | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null
shot() { # name, language, what to show
    xcrun simctl launch --terminate-running-process "$udid" com.vojta.downloadtexts -spotifyglass.language "$2" -show "$3" -out "$OUT/$1.txt" >/dev/null
    for _ in $(seq 90); do [ -s "$OUT/$1.txt" ] && break; sleep 1; done
    [ -s "$OUT/$1.txt" ] || { echo "nothing was told: $1"; failed=1; }
    sleep 3
    xcrun simctl io "$udid" screenshot "$OUT/$1.png" 2>/dev/null
}
failed=0
for tree in now before; do
    [ $tree = now ] && export SRC=$PWD/tweak/Sources || export SRC=$WORK/tweak/Sources
    sh harness/download-texts/build.sh
    xcrun simctl install "$udid" harness/download-texts/build/DownloadTexts.app
    for what in space refused wrong; do shot $tree-$what-pt pt-BR $what; done
    [ $tree = now ] || continue
    for code in de es fr it ja ko nl pl ru vi zh-Hans en; do shot "now-space-$code" "$code" space; done
done
for f in "$OUT"/*-*.txt; do echo "$(basename "$f"): $(cat "$f")"; done
exit $failed
