// Whether Share Lyrics' editor (LyricsShare.m) has its picture beside the controls or above them.
//
//   +-------------+      +---------------------------+
//   |   picture   |      |             looks         |
//   | looks, size |      |   picture   size, font    |
//   | font, color |      |             Copy, Save... |
//   | Copy, Save  |      +---------------------------+
//   +-------------+
//
// Above them on a phone held upright, down to an iPhone SE with Display Zoom (320 x 568 pt). Beside them where the page is
// wide enough for both and the picture comes out larger there: on an open iPhone Duo, where it has the page's whole height,
// over the landscape lyrics and on a closed Duo on its side. The controls but the last row scroll where the page is short.
//
// Numbers alone, so harness/lyrics-share-layout can check them.
#include <stdbool.h>

// Around the page, between the picture and the controls, over the picture, and under the controls.
enum { SGRShareSide = 16, SGRShareGap = 18, SGRShareTop = 12, SGRShareFoot = 8 };
// The widest the controls get, the narrowest a side is, and the least height of a picture above them.
// `Aside` is the widest the controls get next to the picture, which has the rest.
enum { SGRShareWidest = 480, SGRShareAside = 340, SGRShareLeastSide = 240, SGRShareLeastPicture = 200 };

// How tall a picture of the shape most have, 4 wide to 5 tall, gets in a room.
static inline double SGRSharePictureIn(double width, double height) {
    return height < width * 1.25 ? height : width * 1.25;
}

static inline double SGRShareControlsAside(double width) {
    double half = (width - 2 * SGRShareSide - SGRShareGap) / 2;
    return half < SGRShareAside ? half : SGRShareAside;
}

// `width` and `height` are the page's inside its safe area, `controls` the height of the controls.
static inline bool SGRShareBeside(double width, double height, double controls) {
    if (width < 2 * SGRShareLeastSide + 2 * SGRShareSide + SGRShareGap) return false;
    double over = SGRSharePictureIn(width - 2 * SGRShareSide, height - SGRShareTop - SGRShareGap - controls - SGRShareFoot);
    double next = SGRSharePictureIn(width - 2 * SGRShareSide - SGRShareGap - SGRShareControlsAside(width), height - 2 * SGRShareTop);
    return next > over;
}
