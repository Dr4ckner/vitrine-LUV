// The cover at the top of Home (HomeHero.m), for the files that place it: HomeTopPicks.x and HomeHeader.x. Apart from Home.h,
// which is also read where there is no UIKit.
#pragma once
#import <UIKit/UIKit.h>

// HomeHero.m, for the shelf's cards while SGRHomeHero().
CGFloat SGRHomeHeroBody(CGSize page);            // a card's height under the header
@interface SGRHomeHeroView : UIView
@property (nonatomic, readonly) UIImageView *coverView;
- (void)showCover:(UIImage *)image;              // reads the light of a new picture; the caller sets it on coverView
- (void)setKind:(NSString *)kind title:(NSString *)title line:(NSString *)line link:(NSString *)link;
- (void)placeOver:(UIView *)card shelf:(UIView *)shelf page:(UIScrollView *)page;   // over the card, on to the page's top and sides
- (NSArray<UIAccessibilityCustomAction *> *)actions;   // Play and Show all, for the button that VoiceOver reads the card by
@end
void SGRHomePlaceBackdrop(UIView *page);         // at the back of the page's view
void SGRHomeShowBackdrop(UIImage *cover);        // nil takes the color away
// The item's picture at 640 pixels, at once when it is known. Not called back when it cannot be had, or `card` asked for another since.
void SGRHomeSharpCover(UIView *card, NSString *link, void (^done)(UIImage *cover));
void SGRHomeHeroPlaced(void);                    // HomeTopPicks.x: the feed has another top inset, the cards on screen place theirs again
// The dark under the clock, by how far the page is scrolled.
void SGRHomeHeroScrim(UIScrollView *page, CGFloat scrolled);
