#!/usr/bin/env bash
# What two parts of the mod do in a while, before and after a change, in out/sim-battery/result.txt: the frames the lyrics
# page draws and the processor time it takes in the simulator (harness/lyrics), with and without Low Power Mode, and the
# artworks the lock screen's lyrics offer with the app in front and behind (harness/lock-lyrics). A count is the same on
# every machine; the processor time is this Mac's, not a phone's.
#
#   scripts/sim-battery.sh <commit>     that commit and this checkout
#
# Needs a Mac, Intel or Apple silicon, with a full Xcode, and THEOS. No Spotify in it.
set -euo pipefail
cd "$(dirname "$0")/.."
BASE=${1:?the commit to compare with}
OUT=$PWD/out/sim-battery
WORK=$(mktemp -d)
rm -rf "$OUT" && mkdir -p "$OUT"
udid=""
# shellcheck disable=SC2329
finish() { [ -z "$udid" ] || xcrun simctl delete "$udid" || true; rm -rf "$WORK"; }
trap finish EXIT
say() { echo "$@" | tee -a "$OUT/result.txt"; }

git archive "$BASE" tweak/Sources | tar -x -C "$WORK"
say "Lock screen lyrics, before"
BASELINE=1 SRC=$WORK/tweak/Sources OUT=$WORK/lock sh harness/lock-lyrics/build.sh | tee -a "$OUT/result.txt"
say "Lock screen lyrics, after"
sh harness/lock-lyrics/build.sh | tee -a "$OUT/result.txt"

ARCH=$(uname -m)
export ARCH BASE
sh harness/lyrics/build.sh old
sh harness/lyrics/build.sh new
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-battery "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
[ -n "$udid" ] || { echo "sim-battery: no iPhone simulator here" >&2; exit 1; }
say "Lyrics page, $phone, ${runtime##*.}"
xcrun simctl bootstatus "$udid" -b >/dev/null
for tree in old new; do xcrun simctl install "$udid" harness/lyrics/build/$tree/LyricsHarness.app; done
# A Mac that has just started a simulator is busy with it for a while.
sleep 60

status=0
for round in 1 2 3 4 5 6; do
    # Each goes first as often as the other, as a Mac is not equally busy throughout.
    trees=(old new)
    [ $((round % 2)) = 1 ] || trees=(new old)
    for low in 0 1; do
        for tree in "${trees[@]}"; do
            log=$OUT/$tree-$low-$round.txt
            xcrun simctl launch --terminate-running-process --stderr="$log" "$udid" "com.vojta.lyricsharness.$tree" \
                -song duet -at 20000 -battery 20 -lowPower $low >/dev/null
            for _ in $(seq 60); do
                if grep "^battery:" "$log" >/dev/null 2>&1; then break; fi
                sleep 1
            done
            line=$(grep "^battery:" "$log") || { line="did not finish"; status=1; }
            say "$([ $tree = old ] && echo before || echo after), Low Power Mode $([ $low = 1 ] && echo on || echo off), round $round: ${line#battery: }"
        done
    done
done
for low in 0 1; do
    for tree in old new; do
        cat "$OUT/$tree-$low"-*.txt | awk -v what="$([ $tree = old ] && echo before || echo after), Low Power Mode $([ $low = 1 ] && echo on || echo off)" '
            /^battery:/ { n++; frames += $2; page += $8; main += $14; app += $18 }
            END { if (n) printf "MEAN %s: %.1f frames a second, page %.2f ms, main thread %.1f ms, whole app %.1f ms a second\n", what, frames / n, page / n, main / n, app / n }' | tee -a "$OUT/result.txt"
    done
done
xcrun simctl launch --terminate-running-process "$udid" com.vojta.lyricsharness.new -song duet -at 20000 -lowPower 1 >/dev/null
sleep 8
xcrun simctl io "$udid" screenshot "$OUT/low-power.png" 2>/dev/null || true
exit $status
