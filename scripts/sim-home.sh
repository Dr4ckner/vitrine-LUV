#!/usr/bin/env bash
# Pictures of Home with the cover at the top (harness/home-hero) in the simulator, in out/sim-home/: the first cover, the next
# one, scrolled, without it, right to left, and in windows of an iPhone Duo's two sizes. It fails when a page does not finish
# or its cover does not reach the edges of the page.
#
#   scripts/sim-home.sh [swipes]
#
# Needs a Mac, Intel or Apple silicon, with a full Xcode, and THEOS. No Spotify in it.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/sim-home
ID=com.vitrine.homeheroharness
rm -rf "$OUT" && mkdir -p "$OUT"
udid=""
# shellcheck disable=SC2329
finish() { [ -z "$udid" ] || xcrun simctl delete "$udid" || true; }
trap finish EXIT

ARCH=$(uname -m) sh harness/home-hero/build.sh
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-home "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
[ -n "$udid" ] || { echo "sim-home: no iPhone simulator here" >&2; exit 1; }
{ echo "$phone $runtime"; xcodebuild -version; } | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100 || true
xcrun simctl install "$udid" harness/home-hero/build/HomeHeroHarness.app

status=0
# page <name> <word>...: the app opened with those words, its picture and its log.
page() {
    local name=$1
    shift
    xcrun simctl launch --terminate-running-process --stderr="$OUT/$name.txt" "$udid" "$ID" "$@" -spotifyglass.redesign YES >/dev/null
    for _ in $(seq 90); do
        if grep -F "[harness] done" "$OUT/$name.txt" >/dev/null 2>&1; then break; fi
        sleep 1
    done
    sleep 2
    xcrun simctl io "$udid" screenshot "$OUT/$name.png" 2>/dev/null
    grep -F "[harness]" "$OUT/$name.txt" | sed "s/^.*\[harness\]/$name:/" | tee -a "$OUT/result.txt" || true
    grep -F "[harness] done" "$OUT/$name.txt" >/dev/null || { echo "failed: $name did not finish" | tee -a "$OUT/result.txt"; status=1; }
    ! grep -F "WRONG" "$OUT/$name.txt" >/dev/null || status=1
}
# What a swipe from cover to cover takes of the main thread, in result.txt, and where, in swipes-profile.txt. The last of the
# three is without the cover: what the stand-ins take by themselves. `scripts/sim-home.sh swipes` stops here.
page swipes swipes
page swipes-profile swipes profile
page swipes-off swipes -spotifyglass.redesign.home.hero NO
if [ "${1:-}" = swipes ]; then
    # What each pane of glass over the covers adds.
    page swipes-no-play swipes no-play
    page swipes-no-chips swipes no-chips
    page swipes-no-bar swipes no-bar
    page swipes-no-glass swipes no-play no-chips no-bar
    page swipes-again swipes
fi
[ "${1:-}" != swipes ] || exit $status
page first
page second second
page second-row second orthogonal
page down down
page reuse reuse
page back back
page mosaic mosaic
page small small
page small-duo-closed small duo-closed
page small-duo-open small duo-open
page off -spotifyglass.redesign.home.hero NO
page rtl rtl
page duo-closed duo-closed
page duo-open duo-open
exit $status
