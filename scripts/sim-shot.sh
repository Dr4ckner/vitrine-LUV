#!/usr/bin/env bash
# A picture of a simulator's screen. An iPhone Duo has two, and simctl asks which: then each gets a picture of its own,
# <name>-display<id>.png, and the one that is folded away can come out black.
#
#   scripts/sim-shot.sh <udid> <name>.png
set -euo pipefail
UDID="$1" PICTURE="$2"
said="$(xcrun simctl io "$UDID" screenshot "$PICTURE" 2>&1)" && exit 0
displays="$(grep -oE -- '--display=[0-9]+' <<< "$said" | sort -u || true)"
[ -n "$displays" ] || { echo "$said" >&2; exit 1; }
taken=1
for display in $displays; do
    xcrun simctl io "$UDID" screenshot "$display" "${PICTURE%.png}-display${display#--display=}.png" && taken=0
done
exit $taken
