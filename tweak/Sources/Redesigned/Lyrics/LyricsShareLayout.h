// Whether Share Lyrics' editor (LyricsShare.m) has its picture beside the controls or above them.
//
//   +-------------+      +---------------------------+
//   |   picture   |      |             size, font    |
//   | size, font  |      |   picture   colors        |
//   | colors      |      |             Copy, Save... |
//   | Copy, Save  |      +---------------------------+
//   +-------------+
//
// Above them on a phone held upright, down to an iPhone SE with Display Zoom (320 x 568 pt), and on an open iPhone Duo.
// Beside them where the page is short and wide, as over the landscape lyrics and on a closed Duo on its side: under
// controls as wide as the page the picture was left 50 pt high on an SE.
//
// Numbers alone, so harness/lyrics-share-layout can check them.
#include <stdbool.h>

// Around the page, between the picture and the controls, over the picture, and under the controls.
enum { SGRShareSide = 16, SGRShareGap = 18, SGRShareTop = 12, SGRShareFoot = 8 };
// The widest the controls get, the narrowest a side is, and the least height of a picture above them.
enum { SGRShareWidest = 480, SGRShareLeastSide = 240, SGRShareLeastPicture = 200 };

// `width` and `height` are the page's inside its safe area, `controls` the height of the controls.
static inline bool SGRShareBeside(double width, double height, double controls) {
    bool two = width >= 2 * SGRShareLeastSide + 2 * SGRShareSide + SGRShareGap;
    return two && height - SGRShareTop - SGRShareGap - controls - SGRShareFoot < SGRShareLeastPicture;
}
