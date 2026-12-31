#!/usr/bin/env bash
# Test branch only: pictures and texts of harness/dj-notices, before and now.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/notices; mkdir -p "$OUT"; udid=""; failed=0
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-notices "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
echo "$phone $runtime" | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null
shot() { # name, what to show, before
    xcrun simctl launch --terminate-running-process "$udid" com.vojta.djnotices -before "$2" -out "$OUT/$1.txt" >/dev/null
    for _ in $(seq 60); do [ -s "$OUT/$1.txt" ] && break; sleep 1; done
    [ -s "$OUT/$1.txt" ] || { echo "nothing was told: $1"; failed=1; }
    sleep 3
    xcrun simctl io "$udid" screenshot "$OUT/$1.png" 2>/dev/null
}
for table in pt_BR de ru; do
    TABLE=$table sh harness/dj-notices/build.sh
    xcrun simctl install "$udid" harness/dj-notices/build/DJNotices.app
    shot "now-$table" NO
    [ $table = pt_BR ] && shot before YES
done
exit $failed
