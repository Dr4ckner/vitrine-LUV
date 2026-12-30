// What Home's files ask of the rest of the tweak, which is not in this app.
#import <QuartzCore/QuartzCore.h>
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
#import "Shared/SpotifyMetadata/SpotifyMetadata.h"

BOOL SGRedesignForceFlags(void);
// Counted for the page `swipes` (main.m).
NSUInteger HarnessCalls[SGRHomeProbeCount];
CFTimeInterval HarnessTime[SGRHomeProbeCount];
CFTimeInterval SGRHomeProbeBegin(void) { return CACurrentMediaTime(); }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {
    HarnessCalls[probe]++;
    HarnessTime[probe] += CACurrentMediaTime() - began;
}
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
// A playlist with no picture of its own, as the server describes it: a mosaic of the first four albums (main.m's Network).
void SGSpotifyJSON(NSString *path, void (^done)(id json, NSInteger status)) {
    if ([NSProcessInfo.processInfo.arguments containsObject:@"small"]) {
        done(nil, 404);
        return;
    }
    NSMutableString *tiles = [NSMutableString string];
    for (int i = 0; i < 4; i++) [tiles appendFormat:@"ab67616d00001e02%024x", i];
    done(@{@"attributes": @{@"pictureSize": @[@{@"targetName": @"default", @"url": [@"https://mosaic.scdn.co/300/" stringByAppendingString:tiles]}]}}, 200);
}
SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key) { return nil; }
SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol) { return row; }
