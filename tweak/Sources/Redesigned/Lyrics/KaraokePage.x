// The karaoke view goes over the lyrics part of the full screen lyrics page (trees/lyrics.txt:
// Lyrics_FullscreenElementPageImpl.LyricsView, between the header and the controls), so Spotify's
// header, close button and controls stay working. It is laid over rather than swapped in: Spotify's
// list rests underneath (RestingLyrics.x) and comes back the moment a track has no synced lyrics.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Kit/SGRRepaint.h"
#import "SGRKaraokeView.h"

static char kKaraokeKey;

// Spotify's page is alive under the karaoke view, its share button too (Components.UI.LyricsControlsView.ShareButton in
// 9.2.10's binary), and that button opens Spotify's own choice of lines and share cards. nil without one that can be
// pressed: a song Spotify has no lyrics for, or a version that names it otherwise.
static UIControl *spotifyShareButton(void) {
    UIView *named = SGFirstView(sgr_lyricsPageRoot, ^BOOL(UIView *view) {
        return [view.accessibilityIdentifier hasSuffix:@"LyricsControlsView.ShareButton"];
    });
    // The name is on the button or on what wraps it.
    UIControl *button = (UIControl *)SGFirstView(named, ^BOOL(UIView *view) { return [view isKindOfClass:UIControl.class]; });
    return button.enabled ? button : nil;
}

// Presses it. `otherwise` runs when nothing came of the press, so that Share Lyrics never does nothing.
static BOOL shareWithSpotify(UIView *host, void (^otherwise)(void)) {
    UIControl *button = spotifyShareButton();
    if (!button || !SGRFire(button)) {
        SGLog(@"lyrics share: Spotify's button %@", button ? @"takes no press" : @"is not there");
        return NO;
    }
    __weak UIView *weakHost = host;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1500 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        UIView *page = weakHost;
        UIWindow *window = page.window;
        if (!window) return;
        CGPoint middle = [page convertPoint:CGPointMake(CGRectGetMidX(page.bounds), CGRectGetMidY(page.bounds)) toView:window];
        BOOL still = [[window hitTest:middle withEvent:nil] isDescendantOfView:page];
        SGLog(@"lyrics share: Spotify's button pressed, %@", still ? @"nothing opened" : @"its screen is open");
        if (still) otherwise();
    });
    return YES;
}

%hook _TtC32Lyrics_FullscreenElementPageImpl10LyricsView
- (void)layoutSubviews {
    %orig;
    UIView *host = (UIView *)self;
    SGRKaraokeView *view = objc_getAssociatedObject(host, &kKaraokeKey);
    if (!view) {
        SGLog(@"karaoke: page opened, playing %@", SGKaraokePlayingTrack());
        view = [[SGRKaraokeView alloc] initWithFrame:host.bounds];
        objc_setAssociatedObject(host, &kKaraokeKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        __weak UIView *weakHost = host;
        view.shareElsewhere = ^BOOL(void (^otherwise)(void)) { return shareWithSpotify(weakHost, otherwise); };
    }
    if (view.superview == host) [host bringSubviewToFront:view];
    else [host addSubview:view];
    view.frame = host.bounds;
    [view syncSiblings];
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"_TtC32Lyrics_FullscreenElementPageImpl10LyricsView"]);
}
