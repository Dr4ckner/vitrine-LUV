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

# page <name> <seconds> <word>...: a fresh install opened with those words, its picture and its log.
page() {
    local name=$1 wait=$2
    shift 2
    xcrun simctl uninstall "$udid" "$ID" 2>/dev/null || true
    xcrun simctl install "$udid" "$APP"
    xcrun simctl launch --terminate-running-process --stderr="$PWD/$OUT/$name.txt" "$udid" "$ID" "$@" >/dev/null
    sleep "$wait"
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
    page $look-folded 8 "${setup[@]}" dump
    page $look-folded-end 8 "${setup[@]}" dump bottom
    page $look-unfolded 9 "${setup[@]}" "tap=Show all settings" dump
    page $look-unfolded-end 10 "${setup[@]}" "tap=Show all settings" dump bottom
    page $look-folded-again 11 "${setup[@]}" "tap=Show all settings" "tap=Show fewer settings" dump bottom
    for name in folded folded-end folded-again; do
        has $look-$name "${essential[@]}" "Show all settings"
        lacks $look-$name "${rest[@]}" "Show fewer settings"
    done
    for name in unfolded unfolded-end; do
        has $look-$name "${essential[@]}" "${rest[@]}" "Show fewer settings"
        lacks $look-$name "Show all settings"
    done
    # A folded row is still found, and a tap on what was found opens its page.
    page $look-search 11 "${setup[@]}" search type=podcasts dump
    has $look-search "Podcasts"
    page $look-search-opens 12 "${setup[@]}" search type=podcasts tap=Podcasts
done
[ $status != 0 ] || say "passed: the rows of every page"
exit $status
