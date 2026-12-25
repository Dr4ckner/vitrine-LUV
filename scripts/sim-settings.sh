#!/usr/bin/env bash
# Mod Settings' main page (harness/mod-settings) in the simulator, folded to its essential rows, unfolded and folded
# again, in both looks, and the settings search over the folded page. The pictures and each page's rows are in
# out/sim-settings/. It fails when a page has other rows than it should, or the search misses a folded one.
#
#   scripts/sim-settings.sh
#
# Needs a Mac, Intel or Apple silicon, with a full Xcode, and THEOS. No Spotify in it.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=out/sim-settings
ID=com.vitrine.modsettingsharness
APP=harness/mod-settings/build/ModSettingsHarness.app
rm -rf "$OUT" && mkdir -p "$OUT"
udid=""
# shellcheck disable=SC2329
finish() { [ -z "$udid" ] || xcrun simctl delete "$udid" || true; }
trap finish EXIT

HARNESS_ARCH=$(uname -m) sh harness/mod-settings/build.sh
codesign -s - -f "$APP"

for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-settings "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
[ -n "$udid" ] || { echo "sim-settings: no iPhone simulator here" >&2; exit 1; }
{ echo "$phone $runtime"; xcodebuild -version; } | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null

status=0
say() { echo "$*" | tee -a "$OUT/result.txt"; }

# page <name> <word>...: a fresh install opened with those words, its picture and its log once the last has run.
page() {
    local name=$1
    shift
    xcrun simctl uninstall "$udid" "$ID" 2>/dev/null || true
    xcrun simctl install "$udid" "$APP"
    xcrun simctl launch --terminate-running-process --stderr="$PWD/$OUT/$name.txt" "$udid" "$ID" "$@" >/dev/null
    for _ in $(seq 90); do
        if grep -F "[harness] done" "$OUT/$name.txt" >/dev/null 2>&1; then break; fi
        sleep 1
    done
    grep -F "[harness] done" "$OUT/$name.txt" >/dev/null || { say "failed: $name did not finish"; status=1; }
    sleep 2
    xcrun simctl io "$udid" screenshot "$OUT/$name.png" 2>/dev/null
}
# has|lacks <name> <row>...: what the page's last dump lists.
rows() { sed -n '/Redesigned UI stored/h;/Redesigned UI stored/!H;${x;p;}' "$OUT/$1.txt" | sed -n 's/.*\] section [0-9]*: //p'; }
has() {
    local name=$1 row
    shift
    for row in "$@"; do rows "$name" | grep -F "$row" >/dev/null || { say "failed: $name has no row $row"; status=1; }; done
}
lacks() {
    local name=$1 row
    shift
    for row in "$@"; do ! rows "$name" | grep -F "$row" >/dev/null || { say "failed: $name still has the row $row"; status=1; }; done
}

essential=("Appearance" "Tab bar & mini player" "Settings language" "Home" "Player" "Lyrics" "Karaoke" "Audio effects" "Lock screen" "Premium, ads & privacy" "About")
rest=("Library" "Albums" "Artists" "Podcasts" "Vibrations" "AirPods gestures" "API keys" "Labs" "All flags" "Listening stats")
for look in redesign native; do
    setup=(bars)
    [ $look = native ] || setup+=(redesign)
    page $look-folded "${setup[@]}" dump
    page $look-folded-end "${setup[@]}" dump bottom bottom
    page $look-unfolded "${setup[@]}" "tap=Show all settings" dump
    page $look-unfolded-end "${setup[@]}" "tap=Show all settings" dump bottom bottom
    # Tapped where it is, at the end of the page: where the reader is left.
    page $look-unfolded-from-end "${setup[@]}" bottom "tap=Show all settings" layout dump
    page $look-folded-again "${setup[@]}" "tap=Show all settings" "tap=Show fewer settings" dump bottom bottom
    for name in folded folded-end folded-again; do
        has $look-$name "${essential[@]}" "Show all settings"
        lacks $look-$name "${rest[@]}" "Show fewer settings"
    done
    for name in unfolded unfolded-end unfolded-from-end; do
        has $look-$name "${essential[@]}" "${rest[@]}" "Show fewer settings"
        lacks $look-$name "Show all settings"
    done
    # A folded row is still found, and a tap on what was found opens its page.
    page $look-search "${setup[@]}" search type=podcasts dump
    has $look-search "Podcasts"
    lacks $look-search "Show all settings"
    page $look-search-opens "${setup[@]}" search type=podcasts tap=Podcasts
    grep -F "done on SGPodcastsSettingsPage" "$OUT/$look-search-opens.txt" >/dev/null || { say "failed: $look-search-opens is not the Podcasts page"; status=1; }
done
[ $status != 0 ] || say "passed: the rows of every page"
exit $status
