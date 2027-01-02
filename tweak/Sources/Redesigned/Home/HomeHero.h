// The cover at the top of Home (HomeHero.m), for the files that place it: HomeTopPicks.x and HomeHeader.x. Apart from Home.h,
// which is also read where there is no UIKit.
#pragma once
#import <UIKit/UIKit.h>

// HomeHero.m, for the shelf's cards while SGRHomeHero().
CGFloat SGRHomeHeroBody(CGSize page);            // a card's height under the header
@interface SGRHomeHeroView : UIView
@property (nonatomic, readonly) UIImageView *coverView;
@property (nonatomic, readonly) UIImage *picture;       // the one last given to showCover:settled:
// Puts it on coverView. `settled` says that no larger one is coming: one too small for the page is then drawn at a size it
// is sharp at, over itself out of focus.
- (void)showCover:(UIImage *)image settled:(BOOL)settled;
- (void)setKind:(NSString *)kind title:(NSString *)title line:(NSString *)line link:(NSString *)link;
- (void)placeOver:(UIView *)card shelf:(UIView *)shelf page:(UIScrollView *)page;   // over the card, on to the page's top and sides
@property (nonatomic, readonly) NSString *link;
@property (nonatomic, readonly) CGRect playFrame;       // where Play is on the card, in this view
- (NSArray<UIAccessibilityCustomAction *> *)actions;   // Play and Show all, for the button that VoiceOver reads the card by
@end
// Play for the card shown, over the shelf: one that stays put while the cards move. On every pass of the shelf.
void SGRHomePlacePlay(UIScrollView *shelf, UIView *card, SGRHomeHeroView *hero);
void SGRHomeRemovePlay(UIScrollView *shelf);
void SGRHomePlaceBackdrop(UIView *page);         // at the back of the page's view
void SGRHomeShowBackdrop(UIImage *cover);        // nil takes the color away
// The item's picture as large as Spotify has it, up to the page's width, at once when it is known. nil when it cannot be had
// or is late, and it can still come after that. Not called back once `card` asked for another.
void SGRHomeSharpCover(UIView *card, NSString *link, void (^done)(UIImage *cover));
void SGRHomeHeroPlaced(void);                    // HomeTopPicks.x: the feed has another top inset, the cards on screen place theirs again
// The dark under the clock, by how far the page is scrolled.
void SGRHomeHeroScrim(UIScrollView *page, CGFloat scrolled);
