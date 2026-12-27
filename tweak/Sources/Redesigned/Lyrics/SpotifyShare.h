// Spotify's own Share Lyrics (its choice of lines, its cards, Instagram), opened from the redesign's lyrics.
#import <UIKit/UIKit.h>

// Tries, in turn: the share button of Spotify's lyrics page when `page` is on it, the one of the player's lyrics card, and
// Spotify's lyrics page opened for it. `page` is the lyrics shown, `otherwise` runs when nothing came of any of them.
// Always answers YES, the shape SGRKaraokeView's shareElsewhere asks for.
BOOL SGRShareWithSpotify(UIView *page, void (^otherwise)(void));
