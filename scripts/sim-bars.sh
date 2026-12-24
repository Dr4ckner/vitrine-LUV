#!/usr/bin/env bash
# Pictures of the glass bars and Home's shortcut tiles (harness/tabbar) in the simulator, in out/sim-bars/<tree>/: over
# Home's tiles, over a white page and over even grays, which show how readable the bars' text is over each brightness.
#
#   scripts/sim-bars.sh              this checkout
#   scripts/sim-bars.sh <commit>     that commit as well, to compare; and this checkout with the glass never darkened
#
# Needs an Apple silicon Mac with a full Xcode, and THEOS.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/sim-bars
WORK=$(mktemp -d)
rm -rf "$OUT" && mkdir -p "$OUT"
udid=""
# shellcheck disable=SC2329
finish() { [ -z "$udid" ] || xcrun simctl delete "$udid" || true; rm -rf "$WORK"; }
trap finish EXIT

trees=("now:$PWD/tweak/Sources")
if [ $# -gt 0 ]; then
    git archive "$1" tweak/Sources | tar -x -C "$WORK"
    trees+=("before:$WORK/tweak/Sources")
    mkdir "$WORK/plain" && cp -R tweak/Sources "$WORK/plain/"
    # Boundaries nothing reaches: the system's own glass over everything.
    sed -i '' 's/kBounds = {.*}/kBounds = {2, 3}/' "$WORK/plain/Sources/Redesigned/Kit/SGRBackdropLuma.m"
    trees+=("plain:$WORK/plain/Sources")
fi

for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-bars "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
[ -n "$udid" ] || { echo "sim-bars: no iPhone simulator here" >&2; exit 1; }
{ echo "$phone $runtime"; xcodebuild -version; } | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null

for tree in "${trees[@]}"; do
    folder="$OUT/${tree%%:*}"
    mkdir -p "$folder"
    SRC="${tree#*:}" sh harness/tabbar/build.sh
    xcrun simctl install "$udid" harness/tabbar/build/TabBarHarness.app
    for page in tiles white gray=0 gray=40 gray=80 gray=120 gray=160 gray=200 gray=255; do
        xcrun simctl launch --terminate-running-process "$udid" com.vojta.tabbarharness none "$page" >/dev/null
        sleep 5
        xcrun simctl io "$udid" screenshot "$folder/$page.png" 2>/dev/null
    done
done
xcrun simctl spawn "$udid" log show --last 10m --predicate 'eventMessage CONTAINS "bar glass"' --style compact > "$OUT/log.txt" || true
ls "$OUT"/*
