// The mod's looks on Spotify's own lyrics share screen, which Share Lyrics opens (SpotifyShare.m). Spotify's card is the
// first look and what the screen opens with: nothing of the mod's is on it then but the Style button, next to Spotify's
// Edit lyrics. It opens the mod's editor (LyricsShare.m) for the look, size, weight, side, and color or photo.
//
// Edit lyrics itself opens, where Spotify has given it to the account, Spotify's editor with its colors, the song's pictures,
// its type and stickers (Stickers_EnhancedShareCardPageImpl). The flags for it are off by default in 9.2.10, so they are
// turned on here; an override from the All flags page goes before them.
//
// The card is Share_ECMKit.ShareLyricsForegroundView (9.2.10's binary). The picture of the look goes over it, inside it. What
// Spotify shares is a picture it made of the card earlier, seen on a phone with 9.2.10: the look was on the screen and the
// story had Spotify's card. So the picture is changed where Spotify hands it over (ShareExport.m). Its lines, its
// destinations and its link stay Spotify's.
#import "Core/SGCore.h"
#import "Core/SGLanguage.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Shared/Player/PlayerState.h"
#import "LyricsCards.h"
#import "LyricsShare.h"
#import "ShareExport.h"
#import "ShownWatch.h"

static char kPictureKey, kButtonKey, kPaintKey, kWatchKey;

// For as long as one share screen is open; the next opens with Spotify's card again. nil is Spotify's.
static SGRCardStyle *sgr_style;
static UIImage *sgr_picture;   // of sgr_style, as last drawn for the card on screen
static __weak UIViewController *sgr_screen;
static UIColor *sgr_own;   // the color of Spotify's card there, as last seen without a look over it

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

static UIImage *pictureFor(NSArray<NSString *> *lines, CGFloat shape, BOOL square) {
    // The last one: the card is laid out again and again.
    static NSString *last;
    static UIImage *picture, *backdrop, *backdropOf;
    static SGRCardStyle *style;
    SPTPlayerTrack *track = SGPlayerState().track;
    UIImage *cover = playingCover(), *photo = sgr_style.photo ?: cover;
    NSString *key = [NSString stringWithFormat:@"%d %.2f %p %@ %@", square, shape, cover, SGURIString(track.URI), [lines componentsJoinedByString:@"\n"]];
    if (style == sgr_style && [key isEqualToString:last]) return picture;
    if (photo != backdropOf) {
        backdropOf = photo;
        backdrop = SGRCardBackdrop(photo);
    }
    SGRCardType type = sgr_style.type;
    type.shape = shape;
    type.square = square;
    type.picked = sgr_style.colored;
    picture = SGRCardPicture(sgr_style.look, lines, track.trackTitle ?: @"", SGRLyricsArtists(track), cover, photo, backdrop, sgr_style.ground, type);
    style = sgr_style;
    last = key;
    return picture;
}

// Between a square and twice as tall as wide: the looks need room under one another.
static CGFloat shapeOf(UIView *card) {
    CGSize size = card.bounds.size;
    return size.width > 0 ? MIN(2, MAX(1, size.height / size.width)) : 1;
}

// Spotify's own card out of sight under the look, or back: its parts, and the paint of the card and of what lies right
// behind it at the card's size.
static void hideOwn(UIView *card, UIView *over, BOOL hidden) {
    for (UIView *part in card.subviews) if (part != over) part.alpha = hidden ? 0 : 1;
    UIView *view = card;
    for (int up = 0; view && up < 4; up++, view = view.superview) {
        if (fabs(view.bounds.size.width - card.bounds.size.width) > 30 || fabs(view.bounds.size.height - card.bounds.size.height) > 30) break;
        UIColor *paint = objc_getAssociatedObject(view, &kPaintKey);
        if (hidden && view.backgroundColor && !CGColorEqualToColor(view.backgroundColor.CGColor, UIColor.clearColor.CGColor)) {
            objc_setAssociatedObject(view, &kPaintKey, view.backgroundColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            view.backgroundColor = UIColor.clearColor;
        } else if (!hidden && paint) {
            view.backgroundColor = paint;
            objc_setAssociatedObject(view, &kPaintKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
}

static void dress(UIView *card) {
    SGRSharePictureView *over = objc_getAssociatedObject(card, &kPictureKey);
    if (!sgr_style && !over.superview) return;
    CGSize size = card.bounds.size;
    if (size.width < 40 || size.height < 40) return;
    NSArray<NSString *> *lines = sgr_style ? linesOn(card) : nil;
    if (!lines.count) {
        if (sgr_style) SGLog(@"lyrics share: Spotify's card has no lines to read");
        [over removeFromSuperview];
        hideOwn(card, nil, NO);
        return;
    }
    if (!over) {
        over = [SGRSharePictureView new];
        over.contentMode = UIViewContentModeScaleAspectFit;
        objc_setAssociatedObject(card, &kPictureKey, over, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    sgr_picture = pictureFor(lines, shapeOf(card), NO);
    if (over.image != sgr_picture) over.image = sgr_picture;
    if (!CGRectEqualToRect(over.frame, card.bounds)) over.frame = card.bounds;
    if (over.superview != card) [card addSubview:over];
    else if (card.subviews.lastObject != over) [card bringSubviewToFront:over];
    hideOwn(card, over, YES);
}

%hook _TtC12Share_ECMKit25ShareLyricsForegroundView
- (void)layoutSubviews {
    %orig;
    dress((UIView *)self);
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

@interface SGRPasteboard : UIPasteboard
@end

#pragma mark - the button

static void pickStyle(void) {
    UIView *card = cardIn(sgr_screen.view);
    NSArray<NSString *> *lines = card ? linesOn(card) : nil;
    if (!lines.count) return;
    SPTPlayerTrack *track = SGPlayerState().track;
    UIImage *cover = playingCover();
    SGRCardStyle *style = sgr_style ?: [[SGRCardStyle alloc] initWithCover:cover];
    if (!sgr_style) sgr_own = SGRColorSeen(card, CGPointMake(0.03, 0.5)) ?: sgr_own;   // between the card's edge and its words
    if (sgr_own) style.own = sgr_own;
    SGRCardType type = style.type;
    type.shape = shapeOf(card);
    style.type = type;
    SGRStyleLyricsCard(lines, track.trackTitle ?: @"", SGRLyricsArtists(track), SGRLyricsArtistURIs(track), cover, style, ^(SGRCardStyle *chosen) {
        sgr_style = chosen.plain ? nil : chosen;
        if (!sgr_style) sgr_picture = nil;
        __block NSUInteger cards = 0;
        SGForEachView(sgr_screen.view, ^(UIView *view) {
            if (!isCard(view)) return;
            dress(view);
            cards++;
        });
        SGLog(@"lyrics share: look %ld on %lu cards of Spotify's", (long)chosen.look, (unsigned long)cards);
    });
}

static UIButton *styleButton(void) {
    UIButtonConfiguration *look = [UIButtonConfiguration filledButtonConfiguration];
    look.baseBackgroundColor = [UIColor colorWithWhite:1 alpha:0.12];
    look.baseForegroundColor = UIColor.whiteColor;
    look.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    look.image = [UIImage systemImageNamed:@"paintpalette"];
    look.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
    look.imagePadding = 6;
    look.contentInsets = NSDirectionalEdgeInsetsMake(6, 12, 6, 12);
    look.attributedTitle = [[NSAttributedString alloc] initWithString:SGL(@"Style") attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightBold]}];
    UIButton *button = [UIButton buttonWithConfiguration:look primaryAction:[UIAction actionWithHandler:^(UIAction *action) { pickStyle(); }]];
    button.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    return button;
}

static BOOL seenIn(UIView *view, UIView *root) {
    for (; view && view != root; view = view.superview) if (view.hidden || view.alpha < 0.01) return NO;
    return YES;
}

// Next to Edit lyrics, the two in the middle together; where that is not found, over the card's upper corner.
static void place(UIViewController *screen) {
    UIButton *button = objc_getAssociatedObject(screen, &kButtonKey);
    UIView *root = screen.view, *window = root.window, *card = cardIn(root);
    UIView *edit = SGFirstView(window, ^BOOL(UIView *view) { return [view.accessibilityIdentifier isEqualToString:@"LyricsShareFormat.editButton"]; });
    SGRShownWatch *watch = objc_getAssociatedObject(screen, &kWatchKey);
    if (edit && watch.view != edit) objc_setAssociatedObject(screen, &kWatchKey, [[SGRShownWatch alloc] initWithView:edit changed:^{
        if (sgr_screen) place(sgr_screen);
    }], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // With Edit lyrics in sight its card is on its way, if not there yet.
    button.hidden = !window || (edit ? !seenIn(edit, window) : !card);
    if (button.hidden) return;
    CGSize size = [button systemLayoutSizeFittingSize:UILayoutFittingCompressedSize];
    BOOL mirrored = root.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    CGFloat gap = 8, aside = (mirrored ? 1 : -1) * (size.width + gap) / 2;
    UIView *home = root;
    CGRect at = card ? [card convertRect:card.bounds toView:root] : CGRectZero;
    CGRect frame = CGRectMake(mirrored ? CGRectGetMinX(at) + gap : CGRectGetMaxX(at) - gap - size.width, CGRectGetMinY(at) + gap, size.width, size.height);
    // One as wide as the screen has no room next to it.
    if (edit && edit.bounds.size.width + gap + size.width < window.bounds.size.width - 32) {
        CGAffineTransform moved = CGAffineTransformMakeTranslation(aside, 0);
        if (!CGAffineTransformEqualToTransform(edit.transform, moved)) edit.transform = moved;
        CGRect beside = [edit convertRect:edit.bounds toView:window];
        beside.origin.x = mirrored ? CGRectGetMinX(beside) - gap - size.width : CGRectGetMaxX(beside) + gap;
        beside.size.width = size.width;
        // In the first view that has room for it: a touch outside its parent would not reach it.
        home = edit.superview;
        while (home.superview && !CGRectContainsRect(CGRectInset(home.bounds, -0.5, -0.5), [window convertRect:beside toView:home])) home = home.superview;
        frame = [window convertRect:beside toView:home];
        void (^again)(UIView *) = ^(UIView *view) {
            if (sgr_screen) place(sgr_screen);
        };
        SGRWatchLayout(edit.superview, again);
    }
    if (button.superview != home) {
        [home addSubview:button];
        SGLog(@"lyrics share: the Style button is %@", home == root ? @"on the card" : @"next to Edit lyrics");
    } else if (home.subviews.lastObject != button) [home bringSubviewToFront:button];
    if (!CGRectEqualToRect(button.frame, frame)) button.frame = frame;
}

// Spotify's own editor shows Spotify's card, so that is what it leaves on the share screen: a look over it would hide what was
// changed there.
%hook _TtC34Stickers_EnhancedShareCardPageImpl31EnhancedShareCardViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    UIViewController *screen = sgr_screen;
    if (!sgr_style || !screen) return;
    sgr_style = nil;
    sgr_picture = nil;
    SGForEachView(screen.view, ^(UIView *view) { if (isCard(view)) dress(view); });
}
%end

#pragma mark - what leaves

// The card to share in place of Spotify's: while a look is on and the lyrics card is the one in sight, not the song's next to it.
static UIImage *cardToShare(BOOL square) {
    if (!sgr_style || !sgr_picture) return nil;
    UIView *card = cardIn(sgr_screen.view);
    UIWindow *window = card.window;
    if (!window) return nil;
    CGRect at = [card convertRect:card.bounds toView:window];
    CGFloat middle = CGRectGetMidX(window.bounds);
    if (CGRectGetMinX(at) > middle || CGRectGetMaxX(at) < middle) return nil;
    return square ? pictureFor(linesOn(card), shapeOf(card), YES) : sgr_picture;
}

%group Leaving
%hook SGRPasteboard
- (void)setItems:(NSArray<NSDictionary<NSString *, id> *> *)items options:(NSDictionary *)options {
    UIImage *card = NSThread.isMainThread ? cardToShare(NO) : nil;
    if (card) {
        NSArray *changed = SGRShareSwappedItems(items, card);
        SGLog(@"lyrics share: an app is handed %@", changed == items ? @"no card to change" : @"the look");
        items = changed;
    }
    %orig(items, options);
}
- (void)setItems:(NSArray<NSDictionary<NSString *, id> *> *)items {
    UIImage *card = NSThread.isMainThread ? cardToShare(NO) : nil;
    %orig(card ? SGRShareSwappedItems(items, card) : items);
}
- (void)setData:(NSData *)data forPasteboardType:(NSString *)type {
    UIImage *card = NSThread.isMainThread ? cardToShare(NO) : nil;
    %orig(card ? SGRShareSwappedData(data, type, card) : data, type);
}
%end

%hook UIActivityViewController
- (instancetype)initWithActivityItems:(NSArray *)items applicationActivities:(NSArray<__kindof UIActivity *> *)activities {
    UIImage *card = cardToShare(YES);
    if (!card) return %orig;
    NSMutableArray *changed = [NSMutableArray array];
    for (id item in items) [changed addObject:[item isKindOfClass:UIImage.class] ? card : item];
    return %orig(changed, activities);
}
%end
%end

// The pasteboard's own class is a private one under UIPasteboard, with these methods of its own. Hooked as the first share
// screen opens.
static void hookLeaving(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{ %init(Leaving, SGRPasteboard = object_getClass(UIPasteboard.generalPasteboard)); });
}

%hook _TtC16Share_LyricsImpl31LyricsShareFormatViewController
- (void)viewDidLayoutSubviews {
    %orig;
    UIViewController *screen = (UIViewController *)self;
    if (!objc_getAssociatedObject(screen, &kButtonKey)) {
        sgr_screen = screen;
        sgr_style = nil;
        sgr_picture = nil;
        sgr_own = nil;
        objc_setAssociatedObject(screen, &kButtonKey, styleButton(), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        hookLeaving();
    }
    place(screen);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    NSSet<NSString *> *flags = [NSSet setWithObjects:@"ios-feature-lyrics.enhanced_share_card_enabled", @"ios-feature-lyrics.lyrics_edit_enabled",
                                                     @"ios-feature-stickers.enable_enhanced_share_card", nil];
    SGRegisterFlagForcer(NO, ^id(NSString *key) { return [flags containsObject:key] ? @YES : nil; }, nil);
    SGRequireClasses(@[@"_TtC12Share_ECMKit25ShareLyricsForegroundView", @"_TtC16Share_LyricsImpl31LyricsShareFormatViewController"]);
}
