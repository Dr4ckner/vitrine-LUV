// The share cards of Share Lyrics (LyricsShare.m): Spotify's own look, and five made around the song's cover. A picture
// is 1080 pixels wide with round corners on nothing, so a story it is put on shows its own ground around it. Any thread.
#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, SGRCardLook) {
    SGRCardLookOriginal,   // the lines on one color, as Spotify's card: the first, and what the editor opens with
    SGRCardLookCover,      // the cover over the whole card, the lines at its foot
    SGRCardLookBlur,       // the lines on the cover out of focus
    SGRCardLookPoster,     // the lines in capitals, as large as they go
    SGRCardLookVinyl,      // the cover as a sleeve with its record half out
    SGRCardLookStrips,     // each row of the lines on a strip of its own at the foot of the photo, and the song on a black bar under it
    SGRCardLookCount,
};

// How the words are set.
typedef struct {
    CGFloat size;          // in points of a card 360 wide; those of one height draw them smaller when they do not fit
    UIFontWeight weight;
    NSTextAlignment alignment;
    CGFloat shape;         // how tall one of those is for its width, 0 for SGRCardShape
    BOOL picked;           // the ground was picked, so the strips take it; they are white otherwise
    BOOL square;           // no round corners, for an app that takes the picture without its see-through parts, as black
} SGRCardType;

// What a look stands on. The original and the poster are on one color, and the strips can take one; the others are on a photo,
// where a picked color would hardly show.
static inline BOOL SGRLookTakesColor(SGRCardLook look) { return look == SGRCardLookOriginal || look == SGRCardLookPoster || look == SGRCardLookStrips; }
static inline BOOL SGRLookTakesPhoto(SGRCardLook look) { return look != SGRCardLookOriginal && look != SGRCardLookPoster; }

// How tall those are for their width: square, as Spotify's own card. The original is taller where its lines need it.
static const CGFloat SGRCardShape = 1;

// The cover's average color, nil for no cover.
UIColor *SGRCardColorOf(UIImage *cover);
UIColor *SGRCardShade(UIColor *color, CGFloat brightness, CGFloat saturation);
// The cover out of focus, and dark enough that white words read on all of it; nil for no cover. Worth keeping: it is the
// slow part of a card.
UIImage *SGRCardBackdrop(UIImage *cover);
// `photo` is what a look that takes one stands on, nil for the cover, and `backdrop` is made of it. All three may be nil; such
// a look then stands on `ground`. The small cover and the record's sleeve stay the song's.
UIImage *SGRCardPicture(SGRCardLook look, NSArray<NSString *> *lines, NSString *title, NSString *artist, UIImage *cover, UIImage *photo, UIImage *backdrop, UIColor *ground, SGRCardType type);
