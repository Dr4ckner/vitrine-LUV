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

static void roundCover(UIView *card, BOOL onSheet) {
    UIView *holder = SGRFindByIdentifier(card, @"Encore.ImageView", &kImageKey);
    if (holder.bounds.size.width < kCoverMinWidth) return;
    for (UIView *sub in holder.subviews) {
        if (![sub isKindOfClass:UIImageView.class]) continue;
        roundCorners(sub, onSheet ? kSheetRadius : SGRRadiusCover);
        // On a sheet its foot meets the text, with only the corners Spotify's picture has.
        CACornerMask top = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner, corners = onSheet ? top : top | kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
        if (sub.layer.maskedCorners != corners) sub.layer.maskedCorners = corners;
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
// plain fill, as HomeTiles.m says of its tiles. The cover fills its top to the sides, and the card's lines stand in from
// the sides under it. Spotify has them flush with the cover's edge, which on a sheet is the sheet's edge, so they are drawn
// again here, as wide as the sheet has room for, over Spotify's, which go transparent and keep their place and height.
static const CGFloat kSheetFill = 0.12, kSheetEdge = 0.18, kSheetText = 10;
static char kSheetKey;

@interface SGRCardSheet : UIView
@property (nonatomic, copy) NSArray<UILabel *> *theirs;
@property (nonatomic, strong) NSMutableArray<UILabel *> *mine;   // in the card, above Spotify's views, not in the sheet
@end
@implementation SGRCardSheet
@end

static void sheetLines(UIView *card, SGRCardSheet *sheet) {
    NSMutableArray<UILabel *> *theirs = [NSMutableArray array];
    SGForEachView(card, ^(UIView *v) {
        if (![v isKindOfClass:UILabel.class] || [sheet.mine containsObject:(UILabel *)v]) return;
        if (((UILabel *)v).text.length && SGShownUnder(v, card)) [theirs addObject:(UILabel *)v];
    });
    for (UILabel *label in sheet.theirs) if (![theirs containsObject:label]) label.alpha = 1;
    sheet.theirs = theirs;
    while (sheet.mine.count > theirs.count) {
        [sheet.mine.lastObject removeFromSuperview];
        [sheet.mine removeLastObject];
    }
    CGFloat width = card.bounds.size.width, top = CGFLOAT_MAX;
    BOOL rtl = card.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    for (UILabel *label in theirs) top = MIN(top, [label convertRect:label.bounds toView:card].origin.y);
    for (NSUInteger i = 0; i < theirs.count; i++) {
        UILabel *label = theirs[i];
        if (i == sheet.mine.count) {
            UILabel *made = [UILabel new];
            made.userInteractionEnabled = NO;
            made.accessibilityElementsHidden = YES;   // the button reads the whole card out already
            made.lineBreakMode = NSLineBreakByTruncatingTail;
            [sheet.mine addObject:made];
        }
        UILabel *mine = sheet.mine[i];
        if (mine.superview != card) [card addSubview:mine];
        if (label.alpha != 0) label.alpha = 0;
        CGRect at = [label convertRect:label.bounds toView:card];
        CGFloat lead = MAX(0, rtl ? width - CGRectGetMaxX(at) : CGRectGetMinX(at)), room = MAX(0, width - lead - 2 * kSheetText);
        CGRect frame = CGRectMake(rtl ? kSheetText : lead + kSheetText, at.origin.y, room, at.size.height);
        if (!CGRectEqualToRect(mine.frame, frame)) mine.frame = frame;
        if (![mine.text isEqualToString:label.text]) mine.text = label.text;
        if (![mine.font isEqual:label.font]) mine.font = label.font;
        if (mine.numberOfLines != label.numberOfLines) mine.numberOfLines = label.numberOfLines;
        NSTextAlignment side = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
        if (mine.textAlignment != side) mine.textAlignment = side;
        // Spotify's gray under the name is for black.
        UIColor *color = at.origin.y > top + 1 ? [UIColor colorWithWhite:1 alpha:0.85] : SGRPrimary();
        if (![mine.textColor isEqual:color]) mine.textColor = color;
    }
}

static void sheet(UIView *card, BOOL shown) {
    SGRCardSheet *sheet = objc_getAssociatedObject(card, &kSheetKey);
    if (!shown) {
        if (!sheet) return;
        for (UILabel *label in sheet.theirs) label.alpha = 1;
        for (UILabel *label in sheet.mine) [label removeFromSuperview];
        [sheet removeFromSuperview];
        objc_setAssociatedObject(card, &kSheetKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (!sheet) {
        sheet = [SGRCardSheet new];
        sheet.mine = [NSMutableArray array];
        sheet.userInteractionEnabled = NO;
        sheet.accessibilityElementsHidden = YES;
        sheet.backgroundColor = [UIColor colorWithWhite:1 alpha:kSheetFill];
        sheet.layer.borderColor = [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? 0.5 : kSheetEdge].CGColor;
        sheet.layer.borderWidth = 1 / MAX(1, card.traitCollection.displayScale);
        roundCorners(sheet, kSheetRadius);
        objc_setAssociatedObject(card, &kSheetKey, sheet, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (sheet.superview != card) [card insertSubview:sheet atIndex:0];
    if (!CGRectEqualToRect(sheet.frame, card.bounds)) sheet.frame = card.bounds;
    sheetLines(card, sheet);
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
        if (!SGRHomeStyleLargeCard(button)) roundCover(button, onSheet);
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

static void retextedUnder(UIView *label) {
    CFTimeInterval began = SGRHomeProbeBegin();
    NSString *identifier = label.accessibilityIdentifier;
    BOOL ours = [identifier hasSuffix:@"-internal"] || [identifier hasSuffix:@".playback"];
    if (ours) relayoutButtonAround(label);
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
