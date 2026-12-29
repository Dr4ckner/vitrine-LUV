#!/usr/bin/env bash
# Test branch only: pictures and texts of harness/translation-errors, before and now.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/errors; mkdir -p "$OUT"; udid=""; failed=0
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-errors "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
echo "$phone $runtime" | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null
shot() { # name, what to show, before
    xcrun simctl launch --terminate-running-process "$udid" com.vojta.translationerrors -show "$2" -before "$3" -out "$OUT/$1.txt" >/dev/null
    for _ in $(seq 60); do [ -s "$OUT/$1.txt" ] && break; sleep 1; done
    [ -s "$OUT/$1.txt" ] || { echo "nothing was told: $1"; failed=1; }
    sleep 3
    xcrun simctl io "$udid" screenshot "$OUT/$1.png" 2>/dev/null
}
for table in pt_BR de; do
    TABLE=$table sh harness/translation-errors/build.sh
    xcrun simctl install "$udid" harness/translation-errors/build/TranslationErrors.app
    for what in download limit reached; do
        shot "now-$what-$table" $what NO
        [ $table = de ] || shot "before-$what-$table" $what YES
    done
done
for f in "$OUT"/*-*.txt; do echo "$(basename "$f"): $(cat "$f")"; done
exit $failed
