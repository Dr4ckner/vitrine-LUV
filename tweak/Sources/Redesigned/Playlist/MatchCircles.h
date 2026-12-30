// The two circles on the cover of a Match (Spotify's Blend, a playlist made for two), drawn over Spotify's picture of them in
// its own colors and places, so that they can move. Main thread only.
#import <UIKit/UIKit.h>

@interface SGRMatchColors : NSObject
@property (nonatomic, readonly) UIColor *ground, *upper, *lower, *both;   // the cover's, its two circles' and where they meet
// Nil for a picture that is not two flat circles in the places Spotify gives them.
+ (instancetype)of:(UIImage *)cover;
@end

// How far a circle reaches from the middle of the cover, by the cover's side.
extern const CGFloat SGRMatchReach;

// A square, the cover's: the circles on nothing. What is under them is the caller's.
@interface SGRMatchCircles : UIView
@property (nonatomic, strong) SGRMatchColors *colors;
// The circles draw together, spring apart and send a ring out, again and again for a while, to say that they can be tapped.
// Still under Reduce Motion, and once only in Low Power Mode. Asked again while it plays, it plays on.
- (void)hint;
- (void)rest;
@end

// Over the whole of a cover's image view: the ground over Spotify's circles, and ours where they were.
@interface SGRMatchCover : UIView
@property (nonatomic, readonly) SGRMatchCircles *circles;
@end
// The square Spotify's cover takes up in `picture`, which it fills.
CGRect SGRMatchSquareIn(UIView *picture);
