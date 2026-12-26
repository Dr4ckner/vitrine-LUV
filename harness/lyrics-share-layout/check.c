// Share Lyrics' editor (LyricsShareLayout.h) on every size of iPhone that runs Spotify 9.2.10: the picture and the controls
// both have room, and the two are beside each other where the picture comes out larger so. The page is a sheet, so its height here is
// the screen's less the gap above it and the navigation bar; on an iPhone Duo with its bars at the side, less the gap alone.
#include <assert.h>
#include <stdio.h>
#include "LyricsShareLayout.h"

// What the five rows take: 82 + 34 + 36 + 38 with gaps of 14, and 72 under them after one of 16.
static const double kControls = 320;
// The last row, which does not scroll, and as much of the others as shows two of them.
static const double kControlsLeast = 72 + 16 + 100;

static void page(const char *phone, double width, double height, bool beside) {
    bool two = SGRShareBeside(width, height, kControls);
    double most = two ? height - 2 * SGRShareTop : height - SGRShareTop - SGRShareGap - SGRShareFoot - SGRShareLeastPicture;
    double controls = kControls < most ? kControls : most;
    double pictureHeight = two ? height - 2 * SGRShareTop : height - SGRShareTop - SGRShareGap - controls - SGRShareFoot;
    double aside = SGRShareControlsAside(width), side = two ? width - 2 * SGRShareSide - SGRShareGap - aside : width - 2 * SGRShareSide;
    printf("%-34s %4.0f x %3.0f  %s, picture %3.0f x %3.0f, controls %3.0f\n", phone, width, height, two ? "beside" : "above ", side, pictureHeight, controls);
    assert(two == beside);
    assert(pictureHeight >= 190);
    assert(side >= SGRShareLeastSide && (!two || aside >= SGRShareLeastSide));
    assert(controls >= kControlsLeast);
}

// `top` is the gap over the sheet, `foot` the home indicator's.
static void phone(const char *name, double width, double height, double top, double foot, double notch) {
    char sideways[64];
    page(name, width, height - top - 56 - foot, false);
    snprintf(sideways, sizeof sideways, "%s, on its side", name);
    page(sideways, height - 2 * notch, width - 54 - (foot > 0 ? 21 : 0), true);
}

int main(void) {
    phone("iPhone SE, Display Zoom", 320, 568, 30, 0, 0);
    phone("iPhone SE and 8", 375, 667, 30, 0, 0);
    phone("iPhone 8 Plus", 414, 736, 30, 0, 0);
    phone("iPhone 12 mini, Display Zoom", 320, 693, 54, 34, 44);
    phone("iPhone 12 mini and X", 375, 812, 54, 34, 50);
    phone("iPhone 14", 390, 844, 57, 34, 47);
    phone("iPhone 17", 402, 874, 72, 34, 62);
    phone("iPhone 11", 414, 896, 58, 34, 48);
    phone("iPhone Air", 420, 912, 78, 34, 68);
    phone("iPhone 17 Pro Max", 440, 956, 72, 34, 62);
    page("iPhone Duo closed", 466 - 84, 678 - 20 - 34, false);
    page("iPhone Duo closed, on its side", 678 - 84, 466 - 20 - 34, true);
    page("iPhone Duo open", 951 - 84, 669 - 14 - 34, true);
    page("iPhone Duo open, upright", 669, 951 - 82 - 56 - 34, false);
    page("iPhone Duo, half of the screen", 475 - 84, 669 - 14 - 34, false);
    puts("lyrics share layout: every size has room for the picture and the controls");
    return 0;
}
