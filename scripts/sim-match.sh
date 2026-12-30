#!/usr/bin/env bash
# Pictures of a Match's page (harness/playlist, its word `match`) in the simulator, in out/sim-match/: the circles at rest and as
# they move, the stories opening by a tap and by themselves, and what happens when they cannot. It fails when a check does.
#
#   scripts/sim-match.sh
#
# Needs a Mac, Intel or Apple silicon, with a full Xcode, and THEOS. No Spotify in it.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/sim-match
ID=com.vojta.playlistharness
rm -rf "$OUT" && mkdir -p "$OUT"
udid=""
# shellcheck disable=SC2329
finish() { [ -z "$udid" ] || xcrun simctl delete "$udid" || true; }
trap finish EXIT

ARCH=$(uname -m) sh harness/playlist/build.sh
codesign -f -s - harness/playlist/build/PlaylistHarness.app >/dev/null 2>&1 || true
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-match "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
[ -n "$udid" ] || { echo "sim-match: no iPhone simulator here" >&2; exit 1; }
{ echo "$phone $runtime"; xcodebuild -version; } | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100 || true
xcrun simctl install "$udid" harness/playlist/build/PlaylistHarness.app

status=0
# page <name> <word>...: the app opened with those words, its picture at the end and its log. Three are filmed: it slows the
# simulator down, and the rest show nothing that these do not.
page() {
    local name=$1 film=""
    shift
    case $name in still|first|tap)
        xcrun simctl io "$udid" recordVideo --codec h264 --force "$OUT/$name.mp4" >/dev/null 2>&1 &
        film=$!
        sleep 2 ;;
    esac
    xcrun simctl launch --terminate-running-process --stderr="$OUT/$name.txt" "$udid" "$ID" match "$@" >/dev/null
    for _ in $(seq 60); do
        if grep -F "[harness] done" "$OUT/$name.txt" >/dev/null 2>&1; then break; fi
        sleep 1
    done
    xcrun simctl io "$udid" screenshot "$OUT/$name.png" 2>/dev/null
    if [ -n "$film" ]; then kill -INT "$film" && wait "$film" || true; fi
    grep -F "[harness]" "$OUT/$name.txt" | sed "s/^.*\[harness\]/$name:/" | tee -a "$OUT/result.txt" || true
    grep -F "[harness] done" "$OUT/$name.txt" >/dev/null || { echo "failed: $name did not finish" | tee -a "$OUT/result.txt"; status=1; }
    ! grep -F "[harness] WRONG" "$OUT/$name.txt" >/dev/null || status=1
}
page still still
page first first
page tap tap
page norow norow
page photo photo
page scrolled scrolled
page square tap -spotifyglass.redesign.fullBleedCovers NO
exit $status
