// The `tiles` launch word: the foot of Home under the bars, with Redesigned/Home/HomeTiles.m run for real on mocks of
// Spotify's shortcut tiles (the tree in that file). The covers are drawn here; the names are long and short ones.
#import <UIKit/UIKit.h>
#import "Redesigned/Home/Home.h"
#import "Redesigned/Kit/SGRRestyle.h"
#import "Redesigned/Kit/SGRTokens.h"

BOOL SGRHomeLook(void) { return YES; }                        // HomeShelves.m
BOOL SGRHomeHero(void) { return NO; }                         // HomeHero.m
CFTimeInterval SGRHomeProbeBegin(void) { return 0; }          // HomePerf.x
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {}
BOOL SGRAccentSwap(CGFloat *r, CGFloat *g, CGFloat *b) { return NO; }   // SGRAccent.x
// SGRRestyle.m, which needs more of Spotify than this app has. A mock cover never changes.
BOOL SGRObserveImage(UIImageView *view, const void *key, void (^changed)(UIImageView *view)) { return YES; }
BOOL SGRRightToLeft(UIView *view) { return view.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft; }
UIView *SGRFindByIdentifier(UIView *root, NSString *identifier, const void *cacheKey) {
    if ([root.accessibilityIdentifier isEqualToString:identifier]) return root;
    for (UIView *sub in root.subviews) {
        UIView *found = SGRFindByIdentifier(sub, identifier, NULL);
        if (found) return found;
    }
    return nil;
}

static UIImage *coverOf(UIColor *color, UIColor *mark) {
    CGRect all = CGRectMake(0, 0, 96, 96);
    return [[[UIGraphicsImageRenderer alloc] initWithSize:all.size] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        UIRectFill(all);
        [mark setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(26, 18, 44, 44)] fill];
        UIRectFill(CGRectMake(16, 72, 64, 10));
    }];
}

@interface SGHarnessTile : UIButton
@end
@implementation SGHarnessTile
- (instancetype)initWithName:(NSString *)name cover:(UIImage *)cover {
    if (!(self = [super initWithFrame:CGRectMake(0, 0, 181, 48)])) return nil;
    self.accessibilityIdentifier = @"Shortcut.Card.Home";
    self.clipsToBounds = YES;
    self.layer.cornerRadius = SGRHomeTileRadius;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    UIView *fill = [[UIView alloc] initWithFrame:self.bounds];
    fill.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    fill.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self addSubview:fill];
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 173, 48)];
    row.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self addSubview:row];
    UIView *square = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 48, 48)];
    [row addSubview:square];
    UIView *holder = [[UIView alloc] initWithFrame:square.bounds];
    holder.accessibilityIdentifier = @"Encore.ImageView";
    [square addSubview:holder];
    UIImageView *image = [[UIImageView alloc] initWithImage:cover];
    image.frame = holder.bounds;
    [holder addSubview:image];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(56, 0, 109, 48)];
    title.accessibilityIdentifier = @"Shortcut.Card.Home.Content.title-internal";
    title.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    title.text = name;
    [row addSubview:title];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    SGRHomeStyleTile(self);
}
@end

// As wide as `width`, with a row of large cards and the tiles under it.
UIView *sgHarnessTiles(CGFloat width) {
    UIView *page = [UIView new];
    NSArray<NSString *> *names = @[@"the eternal sunshine tour live at the arena", @"portou", @"eternal sunshine", @"Midnights (The Til Dawn Edition)",
                                   @"Ariana's chill", @"Christmas!", @"The Highlights (Deluxe)", @"Songs for a long drive home in December", @"Discover Weekly", @"Liked Songs",
                                   @"Rock Classics", @"White Album"];
    NSArray<UIColor *> *colors = @[UIColor.systemBlueColor, UIColor.systemOrangeColor, UIColor.brownColor, UIColor.systemIndigoColor, UIColor.systemTealColor,
                                   UIColor.systemYellowColor, UIColor.systemRedColor, UIColor.systemPinkColor, UIColor.systemGreenColor, UIColor.purpleColor,
                                   UIColor.darkGrayColor, UIColor.whiteColor];
    CGFloat y = 8, card = round(width * 0.6);
    for (NSUInteger i = 0; i < 2; i++) {
        UIImageView *large = [[UIImageView alloc] initWithImage:coverOf(colors[i ? 4 : 11], colors[i ? 5 : 6])];
        large.frame = CGRectMake(16 + i * (card + 16), y, card, card);
        large.layer.cornerRadius = 20;
        large.clipsToBounds = YES;
        [page addSubview:large];
    }
    y += card + 24;
    CGFloat side = (width - 32 - 8) / 2;
    for (NSUInteger i = 0; i < 2 * names.count; i++) {
        NSUInteger one = i % names.count;
        SGHarnessTile *tile = [[SGHarnessTile alloc] initWithName:names[one] cover:coverOf(colors[one], colors[(one + 5) % colors.count])];
        tile.frame = CGRectMake(16 + (i % 2) * (side + 8), y + (i / 2) * 56, side, 48);
        [page addSubview:tile];
    }
    page.frame = CGRectMake(0, 0, width, y + names.count * 56);
    page.clipsToBounds = YES;
    return page;
}
