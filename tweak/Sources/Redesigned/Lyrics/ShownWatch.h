// What the share screen of Spotify's shows, for the Style button and the editor behind it (SpotifyShareCards.x).
//
// SGRShownWatch tells when a view, or one it is in, fades or hides. Spotify shows its song card's colors in place of Edit lyrics by fading the
// one out and the other in, with no layout after it, so the Style button, which went with Edit lyrics, did not come back
// with it. The watch holds the layers it listens to, so keep it on something they do not hold.
// Main thread; `changed` runs after the change.
#import <UIKit/UIKit.h>

@interface SGRShownWatch : NSObject
@property (nonatomic, weak, readonly) UIView *view;
- (instancetype)initWithView:(UIView *)view changed:(void (^)(void))changed;
@end

// The color on the screen at a point of `view`, in parts of its size: whatever draws it there. nil for a view that is not on
// one, or a point past its edge. Draws the window, so ask at a tap and not in a layout.
UIColor *SGRColorSeen(UIView *view, CGPoint part);
