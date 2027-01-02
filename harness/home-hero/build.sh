#!/bin/sh
# Builds Home with the cover at the top as an app for the simulator (main.m says what is in it): scripts/sim-home.sh runs it.
# ARCH is the simulator's, arm64 unless it says x86_64 (an Intel Mac).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
# SOURCES is another version's tweak/Sources, to compare with (scripts/sim-home.sh swipes <commit>).
SRC=$(cd "${SOURCES:-$HERE/../../tweak/Sources}" && pwd)
OUT=$HERE/build
APP=$OUT/HomeHeroHarness.app
rm -rf "$OUT"; mkdir -p "$OUT/gen" "$OUT/obj" "$APP/covers"
HOME_=$SRC/Redesigned/Home
KIT=$SRC/Redesigned/Kit

for name in HomeTopPicks HomeCards HomeHeader HomeSections HomeHeadings; do
    "$THEOS/bin/logos.pl" -c generator=internal "$HOME_/$name.x" > "$OUT/gen/$name.m"
done
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
TARGET=${ARCH:-arm64}-apple-ios17.0-simulator
for file in "$HERE"/main.m "$HERE"/stubs.m "$HERE"/profile.m "$HERE"/../app-stubs.m "$OUT"/gen/*.m \
    "$HOME_"/HomeHero.m "$HOME_"/HomeTiles.m "$HOME_"/HomeShelves.m \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGViewTree.m "$SRC"/Core/SGGlass.m "$SRC"/Core/SGLegacyGlass.m "$SRC"/Core/SGGlassTouch.m \
    "$SRC"/Core/SGBackdrop.m "$SRC"/Core/SGFlagForce.m "$SRC"/Core/SGUIMode.m "$SRC"/Core/SGAsked.m \
    "$KIT"/SGRTokens.m "$KIT"/SGRGlass.m "$KIT"/SGRPass.m "$KIT"/SGRGlyph.m "$KIT"/SGRPalette.m "$KIT"/SGRRestyle.m "$KIT"/SGRSideways.m \
    "$SRC"/Core/SGBackdropLuma.m "$KIT"/SGRedesign.m; do
    xcrun -sdk iphonesimulator clang -target "$TARGET" -isysroot "$SDK" -fobjc-arc -g -O0 -Wno-deprecated-declarations \
        -I"$SRC" -I"$HOME_" -I"$KIT" -c "$file" -o "$OUT/obj/$(basename "$file" .m).o"
done
xcrun -sdk iphonesimulator swiftc -target "$TARGET" -sdk "$SDK" -module-name Harness -parse-as-library -wmo -emit-library -static -o "$OUT/libcards.a" \
    "$HERE"/Card.swift "$HOME_"/HomeCardAlbum.swift "$HOME_"/HomeFeed.swift
xcrun -sdk iphonesimulator swiftc -target "$TARGET" -sdk "$SDK" "$OUT"/obj/*.o -Xlinker -force_load -Xlinker "$OUT/libcards.a" -Xlinker -ObjC \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreImage -framework CoreText -framework Foundation -framework ImageIO -framework Symbols \
    -o "$APP/HomeHeroHarness"
cp "$HERE"/covers/*.jpg "$APP/covers/"

cat > "$APP/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>HomeHeroHarness</string>
<key>CFBundleIdentifier</key><string>com.vitrine.homeheroharness</string>
<key>CFBundleName</key><string>HomeHeroHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/></dict>
</dict></plist>
PLIST
codesign -f -s - "$APP" >/dev/null 2>&1
echo "built $APP"
