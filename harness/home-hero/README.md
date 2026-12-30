# Home with the cover at the top

    scripts/sim-home.sh

An app for the simulator that runs the hooks of Home's files (`HomeTopPicks.x`, `HomeHeader.x`, `HomeSections.x`,
`HomeHeadings.x`, `HomeCards.x`) and `HomeHero.m` over stand-ins for Spotify's views, with the class names, identifiers and
tree those files describe. The covers and names in it are made up. The script takes the pictures and fails when the cover does
not reach the top and the sides of the page, on an iPhone and in windows of an iPhone Duo's two sizes.

The cards' lines are written and placed late and at the sizes seen on an iPhone 15 (2026-12-26), and `reuse` hands the top
shelf's view to another shelf, as Spotify does. `swipes` moves the covers back and forth for 12 s and says how long the main
thread was busy, how often for more than a frame, and what each hook took; `profile` says where, in
`swipes-profile.txt` (samples of a millisecond that each function was in). `restless` has a card's button write its card again
on each of its passes, which must not end in passes without end. `scripts/sim-home.sh swipes <commit>` compares with that
commit's sources on the same Mac, by turns. The simulator's times are a Mac's: compare two versions on it, not it with a phone. Spotify's pictures are answered by the app itself (`Network` in main.m): `mosaic` is a
playlist shown with four covers, `small` has no larger picture to be had. That the addresses asked for exist takes Spotify.

Spotify is not in it, so it does not show whether Spotify's own views are still as described, how its filters look, or whether
Play starts anything.
