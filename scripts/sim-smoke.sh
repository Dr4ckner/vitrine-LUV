#!/usr/bin/env bash
# Opens the whole app (Spotify with the tweak, scripts/sim-build.sh) in the iOS Simulator and says whether it stays up:
# pictures, the view tree, the tweak's log and any crash report go into out/sim-smoke/. Apple silicon only.
#
#   scripts/sim-smoke.sh <Spotify or built Vitrine .ipa>
#   PHONE="iPhone Duo" scripts/sim-smoke.sh <ipa>     on a simulator of that model, made for it if there is none
#
# Signed out it reaches what Spotify shows before a login. A simulator that is signed in keeps its login, and is then
# checked on Home. Nothing here signs in, plays a song or changes an account.
# Fails when the build fails, the app is not running at the end, or the tweak's driver never answers.
set -euo pipefail
cd "$(dirname "$0")/.."

IPA="${1:?usage: scripts/sim-smoke.sh <ipa>}"
OUT=out/sim-smoke
export SG_DRIVER=1 SIM_PORT="${SIM_PORT:-8086}"
export PHONE_PORT="$SIM_PORT"
rm -rf "$OUT" && mkdir -p "$OUT"
touch "$OUT/.started"

DEVICE=()
if [ -n "${PHONE:-}" ]; then
    NAME="Vitrine $PHONE" UDID=""
    if ! xcrun simctl list devices available | grep -F "$NAME (" >/dev/null; then
        # The newest runtime that has the model: not every one does.
        for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
            UDID="$(xcrun simctl create "$NAME" "$PHONE" "$runtime" 2>/dev/null)" && break
        done
        [ -n "$UDID" ] || { echo "sim-smoke: this Xcode has no simulator of $PHONE" >&2; exit 1; }
    fi
    DEVICE=(--device "$NAME")
fi

./scripts/sim-build.sh "$IPA" ${DEVICE[@]+"${DEVICE[@]}"} 2>&1 | tee "$OUT/build.txt"
UDID="$(sed -n 's/^==> installing on .*(\(.*\))$/\1/p' "$OUT/build.txt")"
[ -n "$UDID" ] || { echo "sim-smoke: sim-build.sh named no simulator" >&2; exit 1; }

running() { [[ "$(xcrun simctl spawn "$UDID" launchctl list)" == *UIKitApplication:com.spotify.client* ]]; }

status=0
# The first launch on a cold machine is slow; the pictures show how far it got at each step.
for second in 10 30 60; do
    sleep $((second - ${last:-0})); last=$second
    xcrun simctl io "$UDID" screenshot "$OUT/launch-${second}s.png" >/dev/null 2>&1 || true
done

if ./scripts/phone.py state > "$OUT/state.json"; then
    ./scripts/phone.py tree > "$OUT/tree.txt" || true
    ./scripts/phone.py log > "$OUT/log.json" || true
    # The settings are the mod's own page, so this also proves that its hooks are in.
    if ./scripts/phone.py settings.open > "$OUT/settings.json"; then
        sleep 3
        xcrun simctl io "$UDID" screenshot "$OUT/settings.png" >/dev/null 2>&1 || true
    else
        echo "sim-smoke: Mod Settings did not open (expected while signed out)"
    fi
else
    echo "sim-smoke: the tweak's driver does not answer" >&2
    status=1
fi

running || { echo "sim-smoke: Spotify is no longer running" >&2; status=1; }
find "$HOME/Library/Logs/DiagnosticReports" -name 'Spotify*' -newer "$OUT/.started" -exec cp {} "$OUT/" \; 2>/dev/null || true
rm -f "$OUT/.started"
[ $status = 0 ] && echo "sim-smoke: Spotify opened with the tweak and stayed up"
exit $status
