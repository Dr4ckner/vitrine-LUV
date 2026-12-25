#!/usr/bin/env bash
# The rule of Share Lyrics' editor (LyricsShareLayout.h) on every size of iPhone. Run it from anywhere, on Linux too:
# harness/lyrics-share-layout/build.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$(mktemp -d)"; trap 'rm -rf "$OUT"' EXIT
clang -Wall -Werror -I"$HERE/../../tweak/Sources/Redesigned/Lyrics" "$HERE/check.c" -o "$OUT/check" && "$OUT/check"
