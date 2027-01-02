// Spotify's screens are alive under the redesign's, and so are their share buttons: the full screen lyrics page's under the
// karaoke view (Components.UI.LyricsControlsView.ShareButton in 9.2.10's binary) and the lyrics card's, which PlayerCards.x
// keeps in the player at no height (lyrics-share-button, next to lyrics-expand-button). Pressing one opens Spotify's own
// choice of lines. A press can come to nothing (no lyrics of Spotify's for the song, a screen busy with a menu), so each is
// checked, and the next way is tried.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Kit/SGRRepaint.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Navigation/Links.h"
#import "SpotifyShare.h"

static BOOL sg_asking;   // one at a time: a second tap while the first is on its way is dropped

static void after(NSTimeInterval delay, void (^then)(void)) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), then);
}

// nil without one that can be pressed. The name is on the button or on what wraps it.
static UIControl *shareButton(UIView *root, NSString *name) {
    UIView *named = SGFirstView(root, ^BOOL(UIView *view) { return [view.accessibilityIdentifier hasSuffix:name]; });
    UIControl *button = (UIControl *)SGFirstView(named, ^BOOL(UIView *view) { return [view isKindOfClass:UIControl.class]; });
    return button.enabled ? button : nil;
}

static UIControl *pageButton(void) {
    return sgr_lyricsPageRoot.window ? shareButton(sgr_lyricsPageRoot, @"LyricsControlsView.ShareButton") : nil;
}

static UIView *middleOf(UIView *page) {
    CGPoint middle = [page convertPoint:CGPointMake(CGRectGetMidX(page.bounds), CGRectGetMidY(page.bounds)) toView:page.window];
    return [page.window hitTest:middle withEvent:nil];
}

// Runs once no screen is on its way in or out: the menu Share Lyrics was chosen in is still closing, and Spotify's screen
// would be refused over it. Gives up waiting after a second.
static void whenSettled(int tries, void (^then)(void)) {
    UIViewController *top = SGTopController();
    BOOL busy = top.isBeingDismissed || top.isBeingPresented || top.transitionCoordinator || SGClassNamed(object_getClass(top), @"ContextMenu");
    if (tries > 0 && busy) after(0.05, ^{ whenSettled(tries - 1, then); });
    else then();
}

// Presses it and says whether a screen came of it: one presented, or one over the middle of `page`.
static void press(UIControl *button, NSString *name, UIView *page, void (^done)(BOOL opened)) {
    UIViewController *top = SGTopController();
    UIView *before = middleOf(page);
    if (!button || !SGRFire(button)) {
        SGLog(@"lyrics share: %@ %@", name, button ? @"takes no press" : @"is not there");
        done(NO);
        return;
    }
    after(1.5, ^{
        UIView *now = page.window ? middleOf(page) : nil;
        BOOL opened = SGTopController() != top || (now != before && ![now isDescendantOfView:page]);
        SGLog(@"lyrics share: %@ pressed, %@", name, opened ? @"its screen is open" : @"nothing opened");
        done(opened);
    });
}

// The lyrics page takes a moment to have its lines, and its button with them.
static void waitForPage(int tries, void (^then)(UIControl *button)) {
    UIControl *button = pageButton();
    if (button || tries <= 0) whenSettled(20, ^{ then(button); });
    else after(0.1, ^{ waitForPage(tries - 1, then); });
}

static void openPage(void (^done)(BOOL opened)) {
    if (!SGOpenSpotifyURI([NSURL URLWithString:@"spotify:lyrics:fullscreen"])) {
        SGLog(@"lyrics share: Spotify's page cannot be opened");
        done(NO);
        return;
    }
    waitForPage(30, ^(UIControl *button) { press(button, @"the opened page's button", sgr_lyricsPageRoot, done); });
}

BOOL SGRShareWithSpotify(UIView *page, void (^otherwise)(void)) {
    if (sg_asking) return YES;
    sg_asking = YES;
    void (^end)(BOOL) = ^(BOOL opened) {
        // Past the second of two quick taps, for when all of it failed at once.
        after(0.5, ^{ sg_asking = NO; });
        if (!opened) otherwise();
    };
    whenSettled(20, ^{
        if ([page isDescendantOfView:sgr_lyricsPageRoot]) {
            press(pageButton(), @"the page's button", page, end);
            return;
        }
        press(shareButton(page.window, @"lyrics-share-button"), @"the player card's button", page, ^(BOOL opened) {
            if (opened) end(YES);
            else openPage(end);
        });
    });
    return YES;
}
