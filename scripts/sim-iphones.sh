#!/usr/bin/env bash
# The mod's own pages that need no Spotify, on the smallest iPhone that runs it, a usual one and an iPhone Duo: the
# welcome tour, What's new and Share Lyrics, with a picture of each in out/sim-iphones/<phone>/.
#
#   scripts/sim-iphones.sh
#
# A phone whose simulator this Xcode does not have is named as skipped in out/sim-iphones/result.txt. The Duo is shown as
# its simulator starts; nothing here opens or closes it. Needs a Mac with a full Xcode.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=out/sim-iphones
rm -rf "$OUT" && mkdir -p "$OUT"
xcodebuild -version | tee "$OUT/xcode.txt"
xcrun simctl list runtimes devicetypes > "$OUT/simulators.txt"

(cd harness/onboarding && ./build.sh)
TOUR=harness/onboarding/build/OnboardingHarness.app
status=0
say() { echo "$*" | tee -a "$OUT/result.txt"; }

for name in "iPhone SE (3rd generation)" "iPhone 17" "iPhone Duo"; do
    udid=""
    for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
        udid=$(xcrun simctl create "vitrine-check" "$name" "$runtime" 2>/dev/null) && break || udid=""
    done
    [ -n "$udid" ] || { say "skipped: no simulator of $name here"; continue; }
    folder="$OUT/$(echo "$name" | tr ' A-Z' '-a-z' | tr -d '()')"
    mkdir -p "$folder"
    if ! xcrun simctl bootstatus "$udid" -b >/dev/null; then
        say "failed: $name did not start"; status=1
        xcrun simctl delete "$udid" || true
        continue
    fi
    xcrun simctl install "$udid" "$TOUR"
    for page in tour whatsnew; do
        xcrun simctl launch --terminate-running-process "$udid" com.vitrine.onboardingharness $page
        ready="$(xcrun simctl get_app_container "$udid" com.vitrine.onboardingharness data)/Documents/ready-$page"
        for _ in $(seq 180); do [ -f "$ready" ] && break; sleep 1; done
        [ -f "$ready" ] || { say "failed: $page did not open on $name"; status=1; }
        scripts/sim-shot.sh "$udid" "$folder/$page.png" || { say "failed: no picture of $page on $name"; status=1; }
    done
    rm -f harness/lyrics-share-app/build/*.png
    # A Duo cannot stand in for the other phones (main.m), which the two before it have laid out.
    own=0; [ "$name" != "iPhone Duo" ] || own=1
    if UDID="$udid" OWN_SIZE=$own sh harness/lyrics-share-app/run.sh > "$folder/share-lyrics.txt" 2>&1; then say "passed: $name ($runtime)"; tail -20 "$folder/share-lyrics.txt"
    else say "failed: Share Lyrics on $name, see share-lyrics.txt"; tail -20 "$folder/share-lyrics.txt"; status=1; fi
    cp harness/lyrics-share-app/build/*.png "$folder/" || true
    xcrun simctl shutdown "$udid" || true
    xcrun simctl delete "$udid" || true
done
exit $status
