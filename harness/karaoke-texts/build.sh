#!/bin/sh
# Test branch only: harness/sing/build-sim.sh with main.m here.
set -e
cd "$(dirname "$0")"
SRC=${SRC:-../../tweak/Sources}
SING=$SRC/Shared/Sing
APP=build/KaraokeTexts.app
rm -rf build; mkdir -p "$APP"
"$THEOS/bin/logos.pl" -c generator=internal "$SRC/Shared/Player/SpeedPitch.x" > build/SpeedPitch.m
"$THEOS/bin/logos.pl" -c generator=internal "$SING/Sing.x" > build/Sing.m
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
cc() {
    xcrun -sdk iphonesimulator clang -target "$(uname -m)-apple-ios18.0-simulator" -fobjc-arc -g -O0 -isysroot "$SDK" -Wno-deprecated-declarations \
        -I. -I"$SRC" -I"$SING" -I"$SRC/Shared/Player" "$@"
}
cc -Dmain=simMain -c ../sing/sim/main.m -o build/sim.o
cc main.m build/sim.o ../scene.m build/SpeedPitch.m "$SRC/Shared/Player/SGTimePitch.m" "$SRC/Shared/Player/SGTrimSilence.m" "$SRC/Shared/Player/SGMixerLimit.m" \
    "$SING/SGSingModel.m" "$SRC/Shared/ModelDownload/SGModelStore.m" "$SING/SGSingLoader.m" "$SING/SGSingSeparator.m" "$SING/SGSingEngine.m" "$SING/SGSingMasks.m" "$SING/SGSingCache.m" "$SING/SGSingStage.m" "$SING/SingParts.m" \
    "$SRC/Core/SGRebind.m" "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGLanguage.m" "$SRC"/Core/Languages/*.m "$SRC/Core/SGUIMode.m" "$SRC/Core/SGFlagForce.m" \
    -framework UIKit -framework QuartzCore -framework MediaPlayer -framework AudioToolbox -framework AVFoundation -framework Accelerate -framework CoreML -framework CoreMotion -framework Foundation -framework Network -lz \
    -o "$APP/KaraokeTexts"
sed -e 's/SingHarness/KaraokeTexts/g' -e 's/com.vojta.singharness/com.vojta.karaoketexts/' ../sing/build-sim.sh | sed -n '/^<?xml/,/^<\/dict><\/plist>/p' > "$APP/Info.plist"
plutil -lint "$APP/Info.plist"
codesign -f -s - "$APP" >/dev/null 2>&1
echo "built $APP"
