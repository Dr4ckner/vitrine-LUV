// Home redesign: every card Home keeps is the same Encore button, told apart where it lays out:
//   id=Shortcut.Card.Home          a shortcut tile 181x48 r=4 that clips, in a ConfigurableUIEventObservingView
//                                  r=4 (trees/clean/home/01.txt:36-37): the cover radius, continuous, and its
//                                  picture run across it (HomeTiles.m)
//   id=Components.UI.HomeCard      a shelf card, its picture Encore.ImageView 149x149 > UIImageView with no radius
//                                  of its own (10.txt:2280-2286): cut at the cover radius, continuous, over the
//                                  4pt Spotify bakes into the picture (an artist's round one sits inside it)
//   in Discovery_MediumDensityCardKit.DJMDCView   the DJ card 370x192 r=8 that clips (01.txt:477-478): the card
//                                  radius, and without the Beta badge. The transcript Spotify's DJ talks through
//                                  (Discovery_MediumDensityCardKit.TranscriptView) stays, as it is without the
//                                  redesign: taken off, the card had nothing to say
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Kit/SGRRestingCovers.h"
#import "Home.h"

// Below this a card's picture is a glyph or a placeholder, not a cover.
static const CGFloat kCoverMinWidth = 80, kSheetRadius = 14;

static char kImageKey;

static void roundCorners(UIView *view, CGFloat radius) {
    CALayer *layer = view.layer;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
}

static void roundCover(UIView *card) {
    UIView *holder = SGRFindByIdentifier(card, @"Encore.ImageView", &kImageKey);
    if (holder.bounds.size.width < kCoverMinWidth) return;
    for (UIView *sub in holder.subviews) {
        if (![sub isKindOfClass:UIImageView.class]) continue;
        roundCorners(sub, SGRRadiusCover);
        if (!sub.layer.masksToBounds) sub.layer.masksToBounds = YES;
    }
}

// The badge's own labels are plain UILabels the Kit keeps transparent; the Swift views around them take their alpha
// again on every pass.
static void calmDJ(UIView *card) {
    for (UIView *sub in card.subviews) {
        if (!SGClassNamed(sub.class, @"BetaBadge")) continue;
        if (sub.alpha != 0) sub.alpha = 0;
        sub.accessibilityElementsHidden = YES;
        SGForEachView(sub, ^(UIView *v) {
            if ([v isKindOfClass:UILabel.class]) SGRSuppress(v);
        });
    }
}

// The button's content (Encore's card, the cover's holder, a tile's row with its playing indicator) is laid out after
// the button's own pass otherwise; brought up to date now, the styling reads final frames.
static void settle(UIView *button) {
    if (!SGRHomeLook()) return;
    for (UIView *sub in button.subviews) [sub layoutIfNeeded];
}

// With the cover at the top (HomeHero.m) a shelf's card is a sheet of the page's own color, lighter, with the rim glass has: a
// plain fill, as HomeTiles.m says of its tiles. The sheet draws the card whole: the cover to its top and sides, and the
// card's name and the rest on a line under it, in from them. Spotify's own picture and lines go transparent and are only read. Their places are
// not: the picture is 2pt in, and a line has no frame yet, or one as tall as the room under the picture, when this runs, which
// left cards without text on the phone (2026-12-26).
static const CGFloat kSheetFill = 0.12, kSheetEdge = 0.18, kSheetText = 10, kSheetGap = 2;
static const NSUInteger kModelTries = 6;
static char kSheetKey;

@interface SGRCardSheet : UIView
@property (nonatomic, strong) UIImageView *cover;
@property (nonatomic, strong) UILabel *lead, *second;
@property (nonatomic, copy) NSArray<UILabel *> *theirs;
@property (nonatomic, copy) NSString *item, *name;   // the button's label, and what Spotify's model names the item it was read for
@property (nonatomic, weak) UIImage *seen;    // the picture the card was last styled for
@property (nonatomic) NSUInteger tries;       // how often the model was not there to read
@property (nonatomic) BOOL round;             // an artist's picture, a circle in its square
@end
@implementation SGRCardSheet
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;   // the button reads the whole card out already
    self.clipsToBounds = YES;
    self.backgroundColor = [UIColor colorWithWhite:1 alpha:kSheetFill];
    self.layer.borderColor = [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? 0.5 : kSheetEdge].CGColor;
    roundCorners(self, kSheetRadius);
    _cover = [UIImageView new];
    _cover.contentMode = UIViewContentModeScaleAspectFill;
    _cover.clipsToBounds = YES;
    _lead = [UILabel new];
    _lead.textColor = SGRPrimary();
    _second = [UILabel new];
    _second.textColor = [UIColor colorWithWhite:1 alpha:0.85];   // Spotify's gray is for black
    for (UIView *part in @[_cover, _lead, _second]) [self addSubview:part];
    return self;
}
@end

// Spotify's picture on the sheet, once there is one: until then its placeholder shows.
static void sheetPicture(SGRCardSheet *sheet, UIImageView *theirs) {
    UIImage *image = theirs.image;
    if (sheet.cover.image != image) sheet.cover.image = image;
    UIView *holder = theirs.superview;
    CGFloat alpha = image ? 0 : 1;
    if (holder.alpha != alpha) holder.alpha = alpha;
}

static void writeLine(UILabel *mine, NSString *text, UIFont *font) {
    if (text != mine.text && ![mine.text isEqualToString:text]) mine.text = text;
    if (font && ![mine.font isEqual:font]) mine.font = font;
}

static void sheetLines(UIView *card, SGRCardSheet *sheet) {
    NSMutableArray<UILabel *> *theirs = [NSMutableArray array];
    SGForEachView(card, ^(UIView *v) {
        if (![v isKindOfClass:UILabel.class] || v == sheet.lead || v == sheet.second) return;
        if (((UILabel *)v).text.length && SGShownUnder(v, card)) [theirs addObject:(UILabel *)v];
    });
    for (UILabel *label in sheet.theirs) if (![theirs containsObject:label]) label.alpha = 1;
    for (UILabel *label in theirs) if (label.alpha != 0) label.alpha = 0;
    sheet.theirs = theirs;
    // The name leads, whichever line Spotify has it on ("Album" stands over it in Jump back in); a sponsored line stays out.
    UILabel *name = theirs.firstObject;
    for (UILabel *label in theirs) if ([label.text isEqualToString:sheet.name]) name = label;
    NSMutableArray<NSString *> *rest = [NSMutableArray array];
    UIFont *small = nil;
    for (UILabel *label in theirs) {
        if (label == name || [label.accessibilityIdentifier containsString:@"SponsoredLabel"]) continue;
        [rest addObject:label.text ?: @""];
        small = small ?: label.font;
    }
    writeLine(sheet.lead, name.text ?: sheet.name, name.font);
    writeLine(sheet.second, rest.count ? [rest componentsJoinedByString:@" • "] : nil, small);

    // The two lines in the middle of what is under the cover, the name at the same height with and without a second one.
    CGFloat width = card.bounds.size.width, under = MAX(0, card.bounds.size.height - width), room = MAX(0, width - 2 * kSheetText);
    CGFloat first = ceil([sheet.lead sizeThatFits:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX)].height);
    CGFloat next = rest.count ? ceil([sheet.second sizeThatFits:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX)].height) : ceil(first * 0.9);
    // No room for two (a card of Recents at a large text size): the name alone.
    BOOL both = first + kSheetGap + next <= under;
    CGFloat y = width + MAX(0, round((under - first - (both ? kSheetGap + next : 0)) / 2));
    NSTextAlignment side = card.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft ? NSTextAlignmentRight : NSTextAlignmentLeft;
    CGRect lead = CGRectMake(kSheetText, y, room, first), second = CGRectMake(kSheetText, y + first + kSheetGap, room, next);
    if (!CGRectEqualToRect(sheet.lead.frame, lead)) sheet.lead.frame = lead;
    if (!CGRectEqualToRect(sheet.second.frame, second)) sheet.second.frame = second;
    if (sheet.second.hidden == both) sheet.second.hidden = !both;
    if (sheet.lead.textAlignment != side) sheet.lead.textAlignment = sheet.second.textAlignment = side;
}

static UIImageView *pictureOf(UIView *card) {
    UIImageView *picture = nil;
    for (UIView *sub in SGRFindByIdentifier(card, @"Encore.ImageView", &kImageKey).subviews) {
        if ([sub isKindOfClass:UIImageView.class]) picture = (UIImageView *)sub;
    }
    return picture;
}

static void sheet(UIView *card, BOOL shown) {
    SGRCardSheet *sheet = objc_getAssociatedObject(card, &kSheetKey);
    if (!shown) {
        if (!sheet) return;
        for (UILabel *label in sheet.theirs) label.alpha = 1;
        UIView *holder = SGRFindByIdentifier(card, @"Encore.ImageView", &kImageKey);
        if (holder.alpha == 0) holder.alpha = 1;
        [sheet removeFromSuperview];
        objc_setAssociatedObject(card, &kSheetKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (!sheet) {
        sheet = [[SGRCardSheet alloc] initWithFrame:card.bounds];
        sheet.layer.borderWidth = 1 / MAX(1, card.traitCollection.displayScale);
        objc_setAssociatedObject(card, &kSheetKey, sheet, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (sheet.superview != card) [card insertSubview:sheet atIndex:0];
    if (!CGRectEqualToRect(sheet.frame, card.bounds)) sheet.frame = card.bounds;

    NSString *item = card.accessibilityLabel;
    if (!sheet.item || ![sheet.item isEqualToString:item]) {
        NSString *name, *link = SGRHomeCardModel(card, &name);
        sheet.round = [link hasPrefix:@"spotify:artist:"];
        sheet.name = name;
        BOOL read = link || ++sheet.tries >= kModelTries;   // no model yet: read again on the next pass, a few times
        sheet.item = read ? item : nil;
        if (read) sheet.tries = 0;
    }
    // A cover comes with rounded corners in its bitmap (HomeTopPicks.x): 1.5% of each side is left out.
    CGFloat width = card.bounds.size.width, in = sheet.round ? kSheetText : 0;
    CGRect place = CGRectMake(in, in, width - 2 * in, width - 2 * in), part = sheet.round ? CGRectMake(0, 0, 1, 1) : CGRectInset(CGRectMake(0, 0, 1, 1), 0.015, 0.015);
    if (!CGRectEqualToRect(sheet.cover.frame, place)) sheet.cover.frame = place;
    if (!CGRectEqualToRect(sheet.cover.layer.contentsRect, part)) sheet.cover.layer.contentsRect = part;
    UIImageView *picture = pictureOf(card);
    if (picture) {
        __weak UIView *weakCard = card;
        SGRObserveImage(picture, NULL, ^(UIImageView *view) {
            UIView *now = weakCard;
            SGRCardSheet *on = now ? objc_getAssociatedObject(now, &kSheetKey) : nil;
            if (!on || ![view isDescendantOfView:now]) return;
            sheetPicture(on, view);
            if (!view.image || on.seen == view.image) return;   // set again by a pass of the button's own: another would follow it
            on.seen = view.image;
            on.tries = 0;
            [now setNeedsLayout];   // a new picture may be a new item
        });
        sheetPicture(sheet, picture);
    }
    sheetLines(card, sheet);
}

UIImageView *SGRHomeSheetCover(UIView *card) {
    return ((SGRCardSheet *)objc_getAssociatedObject(card, &kSheetKey)).cover;
}

static void style(UIView *button) {
    NSString *identifier = button.accessibilityIdentifier;
    // Spotify reuses a button across kinds (a tile's became a shelf card on the phone, 2026-10-11): what the other
    // kind put on it comes off first.
    if ([identifier isEqualToString:@"Shortcut.Card.Home"]) {
        settle(button);
        sheet(button, NO);
        SGRHomeStyleLargeCard(button);
        CGFloat radius = SGRHomeLook() ? SGRHomeTileRadius : SGRRadiusCover;
        roundCorners(button, radius);
        if (button.superview.layer.cornerRadius > 0) roundCorners(button.superview, radius);
        SGRHomeStyleTile(button);
        return;
    }
    if ([identifier isEqualToString:@"Components.UI.HomeCard"]) {
        settle(button);
        SGRHomeUnstyleTile(button);
        BOOL onSheet = SGRHomeHero() && !SGRHomeInTopPicks(button) && button.bounds.size.width >= kCoverMinWidth;
        if (!onSheet) sheet(button, NO);   // before the large card reads the labels
        if (!SGRHomeStyleLargeCard(button) && !onSheet) roundCover(button);
        if (onSheet) sheet(button, YES);
        SGRHomeNoteMovingCard(button, NO);
        return;
    }
    static Class dj;
    if (!dj) dj = NSClassFromString(@"_TtC30Discovery_MediumDensityCardKit9DJMDCView");
    if (dj && [button.superview isKindOfClass:dj]) {
        roundCorners(button, SGRRadiusCard);
        calmDJ(button);
        static dispatch_once_t once;
        dispatch_once(&once, ^{ SGLog(@"redesign home: DJ card at the card radius, its Beta badge gone"); });
    }
}

%hook _TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton
- (void)layoutSubviews {
    %orig;
    CFTimeInterval began = SGRHomeProbeBegin();
    style((UIView *)self);
    SGRHomeProbeEnd(SGRHomeProbeCards, began);
}
- (void)didMoveToWindow {
    %orig;
    UIView *button = (UIView *)self;
    if (button.window && SGFlag(SGRKeyRestingCovers, NO) && [button.accessibilityIdentifier isEqualToString:@"Components.UI.HomeCard"]) SGRHomeNoteMovingCard(button, YES);
}
%end

// Spotify gives a reused card or tile its new text, and a feed switched by the filter its new cards, without
// laying the button out again: a label of its own (Encore.Label-internal, the tile title's -internal) given text
// under a card or tile marks the button, so the next layout pass styles it with the text as it is then. Spotify's
// SPTEncoreLabel is KVO-observed, so the Kit's per-instance observers cannot take it (SGRRestyle.h).
static void relayoutButtonAround(UIView *view);

// Whether `label` has words its button was not told of. A button's own pass can write the same ones again, or lay the label
// out: marked for that, the button had pass after pass, each with all its labels. None at all is not news: what the label
// has next is.
static BOOL isNews(UIView *label, NSString *text) {
    static char kToldKey;
    if (!text.length || [text isEqualToString:objc_getAssociatedObject(label, &kToldKey) ?: @""]) return NO;
    objc_setAssociatedObject(label, &kToldKey, text, OBJC_ASSOCIATION_COPY_NONATOMIC);
    return YES;
}

static void retextedUnder(UIView *label) {
    CFTimeInterval began = SGRHomeProbeBegin();
    NSString *identifier = label.accessibilityIdentifier;
    BOOL ours = [identifier hasSuffix:@"-internal"] || [identifier hasSuffix:@".playback"];
    if (ours && isNews(label, ((UILabel *)label).text)) relayoutButtonAround(label);
    SGRHomeProbeEnd(SGRHomeProbeLabels, began);
    if (ours) SGRHomeProbeEnd(SGRHomeProbeLabelsMatched, began);
}

// The walk is 20 to 30 ns a call (measured 2026-10-12 against an isDescendantOfView: check on Home's list, which is
// no cheaper and would miss a label that joins the window before its card does), so no cheaper gate is kept.
static void relayoutButtonAround(UIView *label) {
    static Class backing;
    if (!backing) backing = NSClassFromString(@"_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton");
    UIView *button = label.superview;
    for (NSUInteger depth = 0; button && depth < 16 && ![button isKindOfClass:backing]; depth++) button = button.superview;
    if (![button isKindOfClass:backing]) return;
    NSString *identifier = button.accessibilityIdentifier;
    if ([identifier isEqualToString:@"Shortcut.Card.Home"] || [identifier isEqualToString:@"Components.UI.HomeCard"]) [button setNeedsLayout];
}

// The hooks the Home look needs (SGRKeyHomeLook): none of them install while it is off.
%group SGRHomeLook

// The tile's playing indicator comes and goes with what plays, on its own, without the tile laying out: shown or
// hidden, the tile's pass is asked for again, and HomeTiles.m moves it to the trailing edge or lets the title have
// the room back.
%hook _TtC11Home_ECMKit36ShortcutCardHomePlayingIndicatorView
- (void)setHidden:(BOOL)hidden {
    BOOL was = ((UIView *)self).hidden;
    %orig;
    if (was == hidden) return;
    CFTimeInterval began = SGRHomeProbeBegin();
    relayoutButtonAround((UIView *)self);
    SGRHomeProbeEnd(SGRHomeProbeFrames, began);
}
%end

// A new card's labels get their text before the card is in the window, under no button yet: once Spotify's label
// joins the window under a card or tile, that button is marked, so the pass that styles it sees the labels.
%hook SPTEncoreLabel
- (void)didMoveToWindow {
    %orig;
    UIView *label = (UIView *)self;
    if (!label.window) return;
    CFTimeInterval began = SGRHomeProbeBegin();
    // Spotify's card and tile text (id Encore.Label, Shortcut.Card.Home.Content.title); the rest of its labels pass.
    NSString *identifier = label.accessibilityIdentifier;
    BOOL ours = [identifier isEqualToString:@"Encore.Label"] || [identifier hasSuffix:@".Content.title"];
    if (ours) relayoutButtonAround(label);
    SGRHomeProbeEnd(SGRHomeProbeLabels, began);
    if (ours) SGRHomeProbeEnd(SGRHomeProbeLabelsMatched, began);
}
// A label Spotify wrote to and only then named, or by a way of its own, is caught as it takes its size.
- (void)layoutSubviews {
    %orig;
    if (!SGRHomeHero()) return;
    UIView *label = (UIView *)self;
    if (![label.accessibilityIdentifier hasPrefix:@"Encore.Label"]) return;
    for (UIView *sub in label.subviews) {
        if (![sub isKindOfClass:UILabel.class] || !isNews(sub, ((UILabel *)sub).text)) continue;
        relayoutButtonAround(label);
        return;
    }
}
%end

%hook UILabel
- (void)setText:(NSString *)text {
    %orig;
    retextedUnder((UIView *)self);
}
- (void)setAttributedText:(NSAttributedString *)text {
    %orig;
    retextedUnder((UIView *)self);
}
%end

%end   // SGRHomeLook

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[
        @"_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton",
        @"_TtC30Discovery_MediumDensityCardKit9DJMDCView",
    ]);
    if (!SGRHomeLook()) return;
    %init(SGRHomeLook);
    SGRequireClasses(@[@"_TtC11Home_ECMKit36ShortcutCardHomePlayingIndicatorView", @"SPTEncoreLabel"]);
}
