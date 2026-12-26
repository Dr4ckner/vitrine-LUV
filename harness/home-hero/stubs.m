// What Home's files ask of the rest of the tweak, which is not in this app.
#import <UIKit/UIKit.h>
#import "Redesigned/Home/Home.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRHeaderInfo.h"
#import "Redesigned/Kit/SGRPlayingColour.h"
#import "Redesigned/Kit/SGRRepaint.h"
#import "Redesigned/Kit/SGRWide.h"
#import "Redesigned/Theme/AppLook.h"
#import "Settings/SGModPage.h"
#import "Shared/Navigation/BarTabs.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SGPlace.h"

BOOL SGRedesignForceFlags(void);
CFTimeInterval SGRHomeProbeBegin(void) { return 0; }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {}
void SGRHomeNoteMovingCard(UIView *card, BOOL entered) {}
UIColor *SGRAccentColor(void) { return nil; }
BOOL SGRAccentSwap(CGFloat *r, CGFloat *g, CGFloat *b) { return NO; }
const CGFloat SGRHeaderInfoBottom = 14, SGRHeaderColumn = 672;
NSNotificationName const SGRPlayingColourDidChangeNotification = @"SGRPlayingColourDidChange";
UIColor *SGRPlayingColour(void) { return nil; }
void SGRHardTopEdge(UIScrollView *scrollView) {}
void SGRHoldClear(UIView *view) {}
void SGRHoldClearClass(Class cls) {}
void SGRSetSheetPaintRoot(UIView *root) {}
@implementation SGRWidePane
+ (SGRWidePane *)on:(UIView *)page { return nil; }
@end
SGRLook *SGRLookNow(void) { return nil; }
BOOL (^SGBarTabOpen)(NSString *ident);
UIView *SGBarTab(NSString *ident) { return nil; }
NSString *SGStockTabTitle(NSString *ident) { return nil; }
NSString *const SGPlayerTransitionEndedNotification = @"SGPlayerTransitionEnded";
BOOL SGPlayerIsOpen(void) { return NO; }
BOOL SGPlayerCovers(UIWindow *window) { return NO; }
NSString *SGURIString(id uri) { return [uri isKindOfClass:NSURL.class] ? [uri absoluteString] : uri; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {}
SPTPlayerState *SGPlayerState(void) { return nil; }
id SGPlayer(void) { return nil; }
BOOL SGPlayContext(NSString *context) { return YES; }
NSString *SGAccount(void) { return @"harness"; }
SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key) { return nil; }
SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol) { return row; }
