#!/bin/sh
# Test branch only: main.m with the stubs of harness/lyrics-translation/check.m, for the simulator. TABLE names the language.
set -e
cd "$(dirname "$0")"
SRC=$(cd ../../tweak/Sources && pwd)
TABLE=${TABLE:-pt_BR}
APP=build/TranslationErrors.app
rm -rf build; mkdir -p "$APP"
sed -e 's/^static BOOL sg_portuguese/BOOL sg_portuguese/' -e "s/SGLanguage_pt_BR/SGLanguage_$TABLE/g" -e 's/^int main(/int check_main(/' ../lyrics-translation/check.m > build/check.m
xcrun -sdk iphonesimulator clang -target "$(uname -m)-apple-ios18.0-simulator" -fobjc-arc -g -O0 -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" -Wno-deprecated-declarations \
    -I"$SRC" -DSGMusixmatchMinute=0.1 "-DSG_TRANSLATION_SOURCES=\"$SRC/Shared/LyricsTranslation\"" main.m build/check.m ../scene.m \
    "$SRC/Shared/LyricsSources/Musixmatch.m" "$SRC/Core/SGLRU.m" "$SRC/Core/SGKeychain.m" "$SRC/Core/Languages/$TABLE.m" "$SRC/Shared/LyricsTranslation/LyricsTranslation.m" "$SRC/Shared/LyricsTranslation/SavedTranslations.m" \
    "$SRC/Shared/Lyrics/KaraokeTiming.m" "$SRC/Shared/Lyrics/KaraokeBody.m" "$SRC/Shared/AdBlock/Protobuf.m" "$SRC/Shared/LocalFiles/LocalFiles.m" \
    -framework UIKit -framework CoreGraphics -framework QuartzCore -framework Security -framework NaturalLanguage -framework Foundation -o "$APP/TranslationErrors"
sed -n '/^<?xml/,/^<\/dict><\/plist>/p' ../sing/build-sim.sh | sed -e 's/SingHarness/TranslationErrors/g' -e 's/com.vojta.singharness/com.vojta.translationerrors/' > "$APP/Info.plist"
plutil -lint "$APP/Info.plist"
codesign -f -s - "$APP" >/dev/null 2>&1
echo "built $APP"
