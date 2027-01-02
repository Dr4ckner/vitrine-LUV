#!/bin/sh
# Builds the check of when the lock screen's lyrics are offered, as a Mac Catalyst tool for this Mac: LyricsArtwork.x
# through Logos as the tweak builds it, KaraokeTiming.m and main.m, and runs it.
set -e
# SRC may point at another checkout of tweak/Sources, to count what it offers: BASELINE=1 prints the counts alone.
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=${SRC:-$HERE/../../tweak/Sources}
OUT=${OUT:-$HERE/build}
rm -rf "$OUT"; mkdir -p "$OUT/gen"
"$THEOS/bin/logos.pl" -c generator=internal "$SRC/Shared/LockScreenLyrics/LyricsArtwork.x" > "$OUT/gen/LyricsArtwork.m"

SDK=$(xcrun --sdk macosx --show-sdk-path)
xcrun clang -target "$(uname -m)-apple-ios26.0-macabi" -isysroot "$SDK" -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" \
    -fobjc-arc -g -O0 -Wall -I"$SRC" -I"$SRC/Shared/LockScreenLyrics" \
    "$HERE/main.m" "$HERE/over-motion.m" "$OUT/gen/LyricsArtwork.m" "$SRC/Shared/Lyrics/KaraokeTiming.m" \
    -framework UIKit -framework CoreGraphics -framework MediaPlayer -o "$OUT/lock-lyrics"
"$OUT/lock-lyrics"
