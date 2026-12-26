// The mod's looks on Spotify's own lyrics share screen, which Share Lyrics opens (KaraokePage.x). Spotify's card is the
// first look and what the screen opens with: nothing of the mod's is on it then but the button that picks another.
//
// The card is Share_ECMKit.ShareLyricsForegroundView (9.2.10's binary). The picture of another look goes over the whole of
// that view, inside it, so whatever Spotify makes its shared picture from takes it along, and its lines, its destinations
// and its link stay Spotify's. Not proven on a phone: a destination that draws the card some other way gets Spotify's.
#import "Core/SGCore.h"
#import "Core/SGLanguage.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Shared/Player/PlayerState.h"
#import "LyricsCards.h"

static char kPictureKey, kButtonKey;

// For as long as one share screen is open; the next opens with Spotify's card again.
static SGRCardLook sgr_look = SGRCardLookOriginal;
static __weak UIViewController *sgr_screen;

@interface SGRSharePictureView : UIImageView
@end
@implementation SGRSharePictureView
@end

static UIImage *playingCover(void) {
    // Until the playing song's own picture is in, the last one published is another song's.
    NSString *shows;
    UIImage *cover = SGRNowPlayingArtwork(&shows, NULL);
    return [shows isEqualToString:SGURIString(SGPlayerState().track.URI)] ? cover : nil;
}

// The lines on Spotify's card: its lyrics are the largest type there.
static NSArray<NSString *> *linesOn(UIView *card) {
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    __block CGFloat largest = 0;
    SGForEachView(card, ^(UIView *view) {
        if (![view isKindOfClass:UILabel.class] || !((UILabel *)view).text.length) return;
        [labels addObject:(UILabel *)view];
        largest = MAX(largest, ((UILabel *)view).font.pointSize);
    });
    [labels filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(UILabel *label, NSDictionary *bindings) { return label.font.pointSize >= largest - 0.5; }]];
    [labels sortUsingComparator:^NSComparisonResult(UILabel *a, UILabel *b) {
        return [@([a convertPoint:CGPointZero toView:card].y) compare:@([b convertPoint:CGPointZero toView:card].y)];
    }];
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    for (UILabel *label in labels) {
        for (NSString *line in [label.text componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
            NSString *words = [line stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
            if (words.length) [lines addObject:words];
        }
    }
    return lines;
}

static UIImage *pictureFor(NSArray<NSString *> *lines, CGFloat shape) {
    // The last one: the card is laid out again and again, and drawn once more to be shared.
    static NSString *last;
    static UIImage *picture, *backdrop, *backdropOf;
    SPTPlayerTrack *track = SGPlayerState().track;
    UIImage *cover = playingCover();
    NSString *key = [NSString stringWithFormat:@"%ld %.2f %p %@ %@", (long)sgr_look, shape, cover, SGURIString(track.URI), [lines componentsJoinedByString:@"\n"]];
    if ([key isEqualToString:last]) return picture;
    if (cover != backdropOf) {
        backdropOf = cover;
        backdrop = SGRCardBackdrop(cover);
    }
    UIColor *ground = SGRCardShade(SGRCardColorOf(cover) ?: SGRNeutralField(), 0.68, 1.2);
    SGRCardType type = {26, sgr_look == SGRCardLookPoster ? UIFontWeightBlack : UIFontWeightBold, NSTextAlignmentLeft, shape};
    picture = SGRCardPicture(sgr_look, lines, track.trackTitle ?: @"", track.artistName ?: @"", cover, backdrop, ground, type);
    last = key;
    return picture;
}

%hook _TtC12Share_ECMKit25ShareLyricsForegroundView
- (void)layoutSubviews {
    %orig;
    UIView *card = (UIView *)self;
    SGRSharePictureView *over = objc_getAssociatedObject(card, &kPictureKey);
    if (sgr_look == SGRCardLookOriginal) {
        [over removeFromSuperview];
        return;
    }
    CGSize size = card.bounds.size;
    if (size.width < 40 || size.height < 40) return;
    NSArray<NSString *> *lines = linesOn(card);
    if (!lines.count) {
        SGLog(@"lyrics share: Spotify's card has no lines to read");
        [over removeFromSuperview];
        return;
    }
    if (!over) {
        over = [SGRSharePictureView new];
        over.contentMode = UIViewContentModeScaleAspectFit;
        objc_setAssociatedObject(card, &kPictureKey, over, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // Not much wider than tall: the looks need room under one another.
    UIImage *picture = pictureFor(lines, MIN(2, MAX(1.1, size.height / size.width)));
    if (over.image != picture) over.image = picture;
    if (!CGRectEqualToRect(over.frame, card.bounds)) over.frame = card.bounds;
    if (over.superview != card) [card addSubview:over];
    else if (card.subviews.lastObject != over) [card bringSubviewToFront:over];
}
%end

static BOOL isCard(UIView *view) {
    static Class kind;
    if (!kind) kind = NSClassFromString(@"_TtC12Share_ECMKit25ShareLyricsForegroundView");
    return kind && [view isKindOfClass:kind];
}

static UIView *cardIn(UIView *root) {
    return SGFirstView(root, ^BOOL(UIView *view) { return isCard(view); });
}

static void pick(SGRCardLook look) {
    sgr_look = look;
    UIView *root = sgr_screen.view;
    __block NSUInteger cards = 0;
    SGForEachView(root, ^(UIView *view) {
        if (!isCard(view)) return;
        [view setNeedsLayout];
        cards++;
    });
    SGLog(@"lyrics share: look %ld on %lu cards of Spotify's", (long)look, (unsigned long)cards);
}

static UIButton *lookButton(void) {
    UIButtonConfiguration *look = [UIButtonConfiguration filledButtonConfiguration];
    look.baseBackgroundColor = [UIColor colorWithWhite:0.16 alpha:0.95];
    look.baseForegroundColor = UIColor.whiteColor;
    look.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    look.image = [UIImage systemImageNamed:@"paintpalette"];
    look.imagePadding = 6;
    look.title = SGL(@"Style");
    UIButton *button = [UIButton buttonWithConfiguration:look primaryAction:nil];
    button.showsMenuAsPrimaryAction = YES;
    button.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    // Asked as the menu opens, for its mark on the look that is on.
    button.menu = [UIMenu menuWithChildren:@[[UIDeferredMenuElement elementWithUncachedProvider:^(void (^done)(NSArray<UIMenuElement *> *)) {
        NSArray<NSString *> *names = @[SGL(@"Original"), SGL(@"Cover"), SGL(@"Blur"), SGL(@"Poster"), SGL(@"Vinyl")];
        NSMutableArray<UIAction *> *looks = [NSMutableArray array];
        for (NSInteger i = 0; i < SGRCardLookCount; i++) {
            UIAction *action = [UIAction actionWithTitle:names[i] image:nil identifier:nil handler:^(UIAction *chosen) { pick(i); }];
            action.state = i == sgr_look ? UIMenuElementStateOn : UIMenuElementStateOff;
            [looks addObject:action];
        }
        done(looks);
    }]]];
    return button;
}

%hook _TtC16Share_LyricsImpl31LyricsShareFormatViewController
- (void)viewDidLayoutSubviews {
    %orig;
    UIViewController *screen = (UIViewController *)self;
    UIView *root = screen.view;
    UIButton *button = objc_getAssociatedObject(screen, &kButtonKey);
    if (!button) {
        sgr_screen = screen;
        sgr_look = SGRCardLookOriginal;
        button = lookButton();
        objc_setAssociatedObject(screen, &kButtonKey, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [button sizeToFit];
    }
    UIView *card = cardIn(root);
    button.hidden = !card;
    if (!card) return;
    if (button.superview != root) [root addSubview:button];
    else if (root.subviews.lastObject != button) [root bringSubviewToFront:button];
    // Under the card where there is room for it, else over the card's foot.
    CGRect at = [card convertRect:card.bounds toView:root];
    CGFloat high = MAX(44, button.bounds.size.height), floor = CGRectGetMaxY(root.bounds) - root.safeAreaInsets.bottom;
    CGFloat y = MIN(CGRectGetMaxY(at) + 8, floor - high);
    CGRect frame = CGRectMake(CGRectGetMidX(at) - button.bounds.size.width / 2, y, button.bounds.size.width, high);
    if (!CGRectEqualToRect(button.frame, frame)) button.frame = frame;
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"_TtC12Share_ECMKit25ShareLyricsForegroundView", @"_TtC16Share_LyricsImpl31LyricsShareFormatViewController"]);
}
