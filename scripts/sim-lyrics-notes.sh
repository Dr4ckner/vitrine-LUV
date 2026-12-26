#!/usr/bin/env bash
# Test branch only: pictures of harness/lyrics-notes, this checkout's and main's.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=$PWD/out/notes; WORK=$(mktemp -d); mkdir -p "$OUT"; udid=""
git archive origin/main tweak/Sources | tar -x -C "$WORK"
for runtime in $(xcrun simctl list runtimes available | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+' | sort -rV); do
    for phone in "iPhone 15" "iPhone 17"; do
        udid=$(xcrun simctl create vitrine-notes "$phone" "$runtime" 2>/dev/null) && break 2 || udid=""
    done
done
echo "$phone $runtime" | tee "$OUT/phone.txt"
xcrun simctl bootstatus "$udid" -b >/dev/null
ARCH=$(uname -m); export ARCH
shot() { # name, arguments
    name=$1; shift
    xcrun simctl launch --terminate-running-process "$udid" com.vojta.lyricsnotes "$@" >/dev/null
    sleep 20
    xcrun simctl io "$udid" screenshot "$OUT/$name.png" 2>/dev/null
}
for tree in now before; do
    [ $tree = now ] && export SRC=$PWD/tweak/Sources || export SRC=$WORK/tweak/Sources
    sh harness/lyrics-notes/build.sh
    xcrun simctl install "$udid" harness/lyrics-notes/build/LyricsNotes.app
    shot $tree-sheet-pt -spotifyglass.language pt-BR -show sheet -author 0
    shot $tree-ask-pt -spotifyglass.language pt-BR -show ask -state 1
    [ $tree = now ] || continue
    shot now-editors-pt -spotifyglass.language pt-BR -show sheet -author 1
    shot now-community-de -spotifyglass.language de -show sheet -author 2
    shot now-stop-pt -spotifyglass.language pt-BR -show ask -state 2
    shot now-failed-pt -spotifyglass.language pt-BR -show ask -state 10
    shot now-sheet-en -spotifyglass.language en -show sheet -author 0
done
ls "$OUT"
