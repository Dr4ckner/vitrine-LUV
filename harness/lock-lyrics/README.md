# Lock screen lyrics harness

When the lock screen is given a line of the song as its large artwork. `Shared/LockScreenLyrics/LyricsArtwork.x` runs on
the Mac as a Mac Catalyst tool over a made-up player whose song has a line every 0.2 s. It counts the artworks offered
with the app in front, on the lock screen, with a car's scene active, and paused, and checks that none is offered in
front and that the line being sung is there as soon as the app leaves the front. Nothing is drawn.

    THEOS=$HOME/theos ./build.sh

`BASELINE=1 SRC=<checkout>/tweak/Sources ./build.sh` counts what another checkout does, and checks nothing.
