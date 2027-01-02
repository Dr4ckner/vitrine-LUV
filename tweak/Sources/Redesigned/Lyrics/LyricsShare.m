#import "Core/SGCore.h"
#import "Core/SGGlass.h"
#import "Core/SGLanguage.h"
#import "Settings/SGPageStyle.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Shared/Lyrics/KaraokeLines.h"
#import "Shared/SpotifyMetadata/SpotifyMetadata.h"
#import "LyricsCards.h"
#import "LyricsShare.h"
#import "LyricsShareLayout.h"

// The picker's header.
static const CGFloat kCardCover = 56, kCardGap = 12;

NSString *SGRLyricsCopyText(SGKaraokeLine *line, BOOL translated) {
    NSString *text = SGKaraokeLineText(line);
    return translated && line.translation.length ? [NSString stringWithFormat:@"%@\n%@", text, line.translation] : text;
}

NSString *SGRLyricsArtists(SPTPlayerTrack *track) {
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    if (track.artistName.length) [names addObject:track.artistName];
    NSDictionary *metadata = track.metadata;
    for (NSUInteger i = 1; i < 8; i++) {
        NSString *name = metadata[[NSString stringWithFormat:@"artist_name:%lu", (unsigned long)i]];
        if (![name isKindOfClass:NSString.class] || !name.length) break;
        [names addObject:name];
    }
    return [names componentsJoinedByString:@", "];
}

NSArray<NSString *> *SGRLyricsArtistURIs(SPTPlayerTrack *track) {
    NSMutableOrderedSet<NSString *> *uris = [NSMutableOrderedSet orderedSet];
    NSDictionary *metadata = track.metadata;
    for (NSUInteger i = 0; i < 8; i++) {
        NSString *uri = metadata[i ? [NSString stringWithFormat:@"artist_uri:%lu", (unsigned long)i] : @"artist_uri"];
        if (![uri isKindOfClass:NSString.class] && !i) uri = SGURIString(track.artistURI);
        if (![uri isKindOfClass:NSString.class]) break;
        if ([uri hasPrefix:@"spotify:artist:"]) [uris addObject:uri];
    }
    return uris.array;
}

BOOL SGRLyricsShareToggle(NSMutableIndexSet *chosen, NSUInteger row) {
    if ([chosen containsIndex:row]) [chosen removeIndex:row];
    else if (chosen.count < SGRLyricsShareMost) [chosen addIndex:row];
    else return NO;
    return YES;
}

// The white button across the foot of both pages.
static UIButton *footButton(NSString *title, id target, SEL action) {
    UIButtonConfiguration *look = [UIButtonConfiguration filledButtonConfiguration];
    look.baseBackgroundColor = UIColor.whiteColor;
    look.baseForegroundColor = UIColor.blackColor;
    look.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    look.attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold], NSForegroundColorAttributeName: UIColor.blackColor}];
    UIButton *button = [UIButton buttonWithConfiguration:look primaryAction:nil];
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button.heightAnchor constraintEqualToConstant:52].active = YES;
    return button;
}

#pragma mark - the editor

static const CGFloat kWordsSmallest = 14, kWordsLargest = 44, kWordsUsual = 26, kLookWide = 48, kLookTall = 48, kPhoto = 44;

// The song on the web, which opens it in Spotify; nil for one that has no page there, such as a local file.
static NSURL *linkTo(NSString *trackID) {
    NSString *name = [trackID componentsSeparatedByString:@":"].lastObject;
    if (name.length != 22 || [trackID containsString:@"local"]) return nil;
    return [NSURL URLWithString:[@"https://open.spotify.com/track/" stringByAppendingString:name]];
}

static NSString *nameOf(SGRCardLook look) {
    switch (look) {
        case SGRCardLookCover: return SGL(@"Cover");
        case SGRCardLookBlur: return SGL(@"Blur");
        case SGRCardLookPoster: return SGL(@"Poster");
        case SGRCardLookVinyl: return SGL(@"Vinyl");
        case SGRCardLookStrips: return SGL(@"Strips");
        default: return SGL(@"Original");
    }
}

// A look to pick: a small card of it over its name.
@interface SGRLyricsLookButton : UIControl
@property (nonatomic, strong) UIImage *card;
@end

@implementation SGRLyricsLookButton {
    UIView *_ring;
    UIImageView *_card;
    UILabel *_name;
}

- (instancetype)initWithLook:(SGRCardLook)look {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    self.tag = look;
    _card = [UIImageView new];
    _card.contentMode = UIViewContentModeScaleAspectFill;
    _card.clipsToBounds = YES;
    _card.layer.cornerRadius = 9;
    _card.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    _card.frame = CGRectMake(0, 0, kLookWide, kLookTall);
    _ring = [UIView new];
    _ring.layer.cornerRadius = 11;
    _ring.layer.borderColor = UIColor.systemBlueColor.CGColor;   // as a picked color and photo
    [_ring addSubview:_card];
    [_ring.widthAnchor constraintEqualToConstant:kLookWide].active = YES;
    [_ring.heightAnchor constraintEqualToConstant:kLookTall].active = YES;
    _name = [UILabel new];
    _name.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    _name.text = nameOf(look);
    _name.adjustsFontSizeToFitWidth = YES;
    _name.minimumScaleFactor = 0.7;
    _name.textAlignment = NSTextAlignmentCenter;
    UIStackView *both = [[UIStackView alloc] initWithArrangedSubviews:@[_ring, _name]];
    both.axis = UILayoutConstraintAxisVertical;
    both.alignment = UIStackViewAlignmentCenter;
    both.spacing = 5;
    both.userInteractionEnabled = NO;
    both.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:both];
    [NSLayoutConstraint activateConstraints:@[
        [both.topAnchor constraintEqualToAnchor:self.topAnchor constant:3],
        [both.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        [both.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [both.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [_name.widthAnchor constraintLessThanOrEqualToAnchor:both.widthAnchor],
    ]];
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = _name.text;
    self.selected = NO;
    return self;
}

- (void)setSelected:(BOOL)selected {
    [super setSelected:selected];
    _ring.layer.borderWidth = selected ? 2.5 : 0;
    // Smaller inside the ring, which would lie over the card's words otherwise.
    _card.transform = selected ? CGAffineTransformMakeScale((kLookWide - 8) / kLookWide, (kLookWide - 8) / kLookWide) : CGAffineTransformIdentity;
    _name.textColor = selected ? UIColor.whiteColor : SGRSecondary();
    self.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
}

- (void)setCard:(UIImage *)card {
    _card.image = card;
}

- (UIImage *)card {
    return _card.image;
}
@end

static NSString *hexOf(UIColor *color) {
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    [color getRed:&red green:&green blue:&blue alpha:&alpha];
    int (^part)(CGFloat) = ^int(CGFloat value) { return (int)lround(MIN(1, MAX(0, value)) * 255); };
    return [NSString stringWithFormat:@"#%02X%02X%02X", part(red), part(green), part(blue)];
}

// The color a card takes from its cover.
static UIColor *groundOf(UIImage *cover, UIColor *without) {
    return SGRCardShade(SGRCardColorOf(cover) ?: without, 0.68, 1.2);
}

@implementation SGRCardStyle

- (instancetype)initWithCover:(UIImage *)cover {
    if (!(self = [super init])) return nil;
    _type = (SGRCardType){.size = kWordsUsual, .weight = UIFontWeightBold, .alignment = NSTextAlignmentLeft};
    _own = _ground = groundOf(cover, SGRNeutralField());
    return self;
}

- (void)setOwn:(UIColor *)own {
    _own = own;
    if (!_colored) _ground = own;
}

- (BOOL)plain {
    return _look == SGRCardLookOriginal && !_colored && _type.size == kWordsUsual && _type.weight == UIFontWeightBold && _type.alignment == NSTextAlignmentLeft;
}

@end

@interface SGRLyricsShareLook : UIViewController <UIColorPickerViewControllerDelegate>
// Set before the page opens: it styles a card that is shared elsewhere, so Done takes the place of where the picture goes.
@property (nonatomic, copy) void (^styled)(SGRCardStyle *style);
- (void)startWith:(SGRCardStyle *)style;
@property (nonatomic, strong) NSURL *link;   // to the song, for where a picture can carry one
@property (nonatomic, copy) NSArray<NSString *> *artists;   // whose photos are offered next to the cover
@end

@implementation SGRLyricsShareLook {
    NSArray<NSString *> *_texts;
    NSString *_song, *_artist;
    UIImage *_cover, *_backdrop, *_picture;
    UIImage *_photo;   // nil for the cover; _backdrop is made of what stands here
    NSMutableArray<UIButton *> *_photos;   // the cover's first
    UIStackView *_colorRow, *_photoStack;   // next to one another in one row, of which a look shows what it takes
    UIActivityIndicatorView *_waiting;
    BOOL _asked;
    NSUInteger _looksTurn;   // the small cards drawn for an earlier choice are dropped
    NSArray<UIColor *> *_grounds;
    NSMutableArray<UIButton *> *_swatches;
    UIColor *_ground;
    SGRCardLook _look;
    SGRCardType _type;
    NSArray<SGRLyricsLookButton *> *_looks;
    UISegmentedControl *_fonts;
    BOOL _drawing, _stale, _looksDrawn, _colored;
    UIImageView *_preview;
    UIStackView *_actions;
    NSArray<NSLayoutConstraint *> *_above, *_beside;   // the picture over the controls, or next to them
    CGFloat _controlsHeight;
}

- (instancetype)initWithTexts:(NSArray<NSString *> *)texts song:(NSString *)song artist:(NSString *)artist cover:(UIImage *)cover ground:(UIColor *)ground {
    if (!(self = [super initWithNibName:nil bundle:nil])) return nil;
    _texts = texts;
    _song = song;
    _artist = artist;
    _cover = cover;
    UIColor *own = SGRCardColorOf(cover) ?: ground;
    _grounds = @[groundOf(cover, ground), SGRCardShade(own, 0.27, 0.8), [UIColor colorWithWhite:0.36 alpha:1], [UIColor colorWithWhite:0 alpha:1], [UIColor colorWithWhite:1 alpha:1]];
    _ground = _grounds.firstObject;
    _type = (SGRCardType){.size = kWordsUsual, .weight = UIFontWeightBold, .alignment = NSTextAlignmentLeft};
    self.title = SGL(@"Share Lyrics");
    return self;
}

- (void)startWith:(SGRCardStyle *)style {
    _look = style.look;
    _type = style.type;
    _photo = style.photo;
    _colored = style.colored;
    NSMutableArray<UIColor *> *grounds = [_grounds mutableCopy];
    grounds[0] = style.own;
    grounds[1] = SGRCardShade(style.own, 0.27, 0.8);
    _grounds = grounds;
    _ground = style.own;
    if (_colored) _ground = style.ground;
    self.title = SGL(@"Style");
}

static UISegmentedControl *segments(NSArray *items, NSInteger picked, id target, SEL action) {
    UISegmentedControl *control = [[UISegmentedControl alloc] initWithItems:items];
    control.selectedSegmentIndex = picked;
    [control addTarget:target action:action forControlEvents:UIControlEventValueChanged];
    [control.heightAnchor constraintEqualToConstant:36].active = YES;
    return control;
}

static NSArray<NSNumber *> *weights(void) {
    return @[@(UIFontWeightRegular), @(UIFontWeightSemibold), @(UIFontWeightBold), @(UIFontWeightBlack)];
}

// "Aa" in one weight, as a picture: a segmented control sets one font for all its titles.
static UIImage *sample(UIFontWeight weight) {
    NSDictionary *look = @{NSFontAttributeName: [UIFont systemFontOfSize:17 weight:weight], NSForegroundColorAttributeName: UIColor.whiteColor};
    CGSize size = [@"Aa" sizeWithAttributes:look];
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(ceil(size.width), ceil(size.height))] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [@"Aa" drawAtPoint:CGPointZero withAttributes:look];
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

static UIButton *actionButton(NSString *title, NSString *glyph, id target, SEL action) {
    UIButtonConfiguration *look = [UIButtonConfiguration filledButtonConfiguration];
    look.baseBackgroundColor = [UIColor colorWithWhite:1 alpha:0.12];
    look.baseForegroundColor = UIColor.whiteColor;
    look.image = [UIImage systemImageNamed:glyph];
    look.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightSemibold];
    look.imagePlacement = NSDirectionalRectEdgeTop;
    look.imagePadding = 6;
    look.contentInsets = NSDirectionalEdgeInsetsMake(8, 2, 8, 2);
    look.background.cornerRadius = 16;
    look.cornerStyle = UIButtonConfigurationCornerStyleFixed;
    look.titleLineBreakMode = NSLineBreakByTruncatingTail;
    look.attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:14 weight:UIFontWeightMedium], NSForegroundColorAttributeName: UIColor.whiteColor}];
    UIButton *button = [UIButton buttonWithConfiguration:look primaryAction:nil];
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    [button.heightAnchor constraintEqualToConstant:72].active = YES;
    return button;
}

static UILabel *letter(CGFloat size) {
    UILabel *label = [UILabel new];
    label.text = @"A";
    label.font = [UIFont systemFontOfSize:size];
    label.textColor = UIColor.whiteColor;
    label.isAccessibilityElement = NO;
    [label setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    return label;
}

- (UIButton *)swatchAt:(NSUInteger)index {
    UIButton *swatch = [UIButton buttonWithType:UIButtonTypeCustom];
    swatch.tag = index;
    swatch.layer.cornerRadius = 19;
    swatch.clipsToBounds = YES;
    [swatch.widthAnchor constraintEqualToConstant:38].active = YES;
    [swatch.heightAnchor constraintEqualToConstant:38].active = YES;
    return swatch;
}

// One row whatever the look takes, so the picture and the controls stay where they are as the looks change.
- (UIScrollView *)rowWithColors {
    _photos = [NSMutableArray array];
    _waiting = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _waiting.color = UIColor.whiteColor;
    _photoStack = [[UIStackView alloc] initWithArrangedSubviews:@[_waiting]];
    UIStackView *both = [[UIStackView alloc] initWithArrangedSubviews:@[_photoStack, _colorRow]];
    both.alignment = UIStackViewAlignmentCenter;
    both.translatesAutoresizingMaskIntoConstraints = NO;
    for (UIStackView *stack in @[_photoStack, _colorRow, both]) stack.spacing = 12;
    UIScrollView *row = [UIScrollView new];
    row.showsHorizontalScrollIndicator = NO;
    [row addSubview:both];
    // In the middle while it fits; a longer one scrolls.
    NSLayoutConstraint *snug = [row.contentLayoutGuide.widthAnchor constraintEqualToAnchor:both.widthAnchor];
    snug.priority = UILayoutPriorityDefaultLow;   // under what makes the controls as wide as the page
    [NSLayoutConstraint activateConstraints:@[
        [both.topAnchor constraintEqualToAnchor:row.contentLayoutGuide.topAnchor],
        [both.bottomAnchor constraintEqualToAnchor:row.contentLayoutGuide.bottomAnchor],
        [both.centerXAnchor constraintEqualToAnchor:row.contentLayoutGuide.centerXAnchor],
        [both.widthAnchor constraintLessThanOrEqualToAnchor:row.contentLayoutGuide.widthAnchor],
        [row.contentLayoutGuide.widthAnchor constraintGreaterThanOrEqualToAnchor:row.frameLayoutGuide.widthAnchor],
        snug,
        [_photoStack.heightAnchor constraintEqualToConstant:kPhoto],
        [both.heightAnchor constraintEqualToConstant:kPhoto],
        [row.heightAnchor constraintEqualToConstant:kPhoto],
    ]];
    if (_cover) [self addPhoto:_cover];
    if (_photo) [self addPhoto:_photo];
    return row;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    // A black card has an edge on it.
    self.view.backgroundColor = [UIColor colorWithWhite:0.09 alpha:1];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(close)];

    _preview = [UIImageView new];
    _preview.contentMode = UIViewContentModeScaleAspectFit;
    _preview.translatesAutoresizingMaskIntoConstraints = NO;
    for (NSNumber *axis in @[@(UILayoutConstraintAxisHorizontal), @(UILayoutConstraintAxisVertical)]) {
        [_preview setContentHuggingPriority:1 forAxis:axis.integerValue];
        [_preview setContentCompressionResistancePriority:1 forAxis:axis.integerValue];
    }
    [self.view addSubview:_preview];

    UISlider *size = [UISlider new];
    size.minimumValue = kWordsSmallest;
    size.maximumValue = kWordsLargest;
    size.value = _type.size;
    size.minimumTrackTintColor = UIColor.whiteColor;
    size.accessibilityLabel = SGL(@"Text size");
    [size addTarget:self action:@selector(sized:) forControlEvents:UIControlEventValueChanged];
    UIStackView *sizes = [[UIStackView alloc] initWithArrangedSubviews:@[letter(13), size, letter(20)]];
    sizes.alignment = UIStackViewAlignmentCenter;
    sizes.spacing = 12;

    NSMutableArray<UIImage *> *samples = [NSMutableArray array];
    for (NSNumber *weight in weights()) [samples addObject:sample(weight.doubleValue)];
    UISegmentedControl *fonts = _fonts = segments(samples, [weights() indexOfObject:@(_type.weight)], self, @selector(weighted:));
    fonts.accessibilityLabel = SGL(@"Font");
    NSMutableArray<UIImage *> *marks = [NSMutableArray array];
    // An empty picture for a symbol this iOS lacks, so that each side keeps its place.
    for (NSString *symbol in @[@"text.alignleft", @"text.aligncenter", @"text.alignright"]) [marks addObject:[UIImage systemImageNamed:symbol] ?: [UIImage new]];
    UISegmentedControl *sides = segments(marks,
                                         _type.alignment == NSTextAlignmentLeft ? 0 : _type.alignment == NSTextAlignmentCenter ? 1 : 2, self, @selector(aligned:));
    sides.accessibilityLabel = SGL(@"Alignment");
    UIStackView *type = [[UIStackView alloc] initWithArrangedSubviews:@[fonts, sides]];
    type.spacing = 14;
    [fonts.widthAnchor constraintEqualToAnchor:sides.widthAnchor multiplier:1.5].active = YES;

    UIStackView *colors = [UIStackView new];
    _swatches = [NSMutableArray array];
    for (NSUInteger i = 0; i < _grounds.count; i++) {
        UIButton *swatch = [self swatchAt:i];
        swatch.backgroundColor = _grounds[i];
        swatch.accessibilityLabel = [NSString stringWithFormat:@"%@ %lu", SGL(@"Color"), (unsigned long)i + 1];
        [swatch addTarget:self action:@selector(colored:) forControlEvents:UIControlEventTouchUpInside];
        [colors addArrangedSubview:swatch];
        [_swatches addObject:swatch];
    }
    UIButton *any = [self swatchAt:_grounds.count];
    any.accessibilityLabel = SGL(@"Custom color");
    CAGradientLayer *wheel = [CAGradientLayer layer];
    wheel.type = kCAGradientLayerConic;
    wheel.frame = CGRectMake(0, 0, 38, 38);
    wheel.startPoint = CGPointMake(0.5, 0.5);
    wheel.endPoint = CGPointMake(0.5, 0);
    NSMutableArray *hues = [NSMutableArray array];
    for (NSInteger i = 0; i <= 6; i++) [hues addObject:(__bridge id)[UIColor colorWithHue:i / 6.0 saturation:0.75 brightness:1 alpha:1].CGColor];
    wheel.colors = hues;
    [any.layer addSublayer:wheel];
    [any addTarget:self action:@selector(anyColor) forControlEvents:UIControlEventTouchUpInside];
    [colors addArrangedSubview:any];
    [_swatches addObject:any];

    _actions = [[UIStackView alloc] initWithArrangedSubviews:@[
        actionButton(@"Stories", @"camera", self, @selector(toStories)),
        actionButton(SGL(@"Copy"), @"doc.on.doc", self, @selector(copyPicture)),
        actionButton(SGL(@"Save"), @"square.and.arrow.down", self, @selector(savePicture)),
        actionButton(SGL(@"More"), @"square.and.arrow.up", self, @selector(sharePicture)),
    ]];
    if (self.styled) _actions = [[UIStackView alloc] initWithArrangedSubviews:@[footButton(SGL(@"Done"), self, @selector(finish))]];
    _actions.distribution = UIStackViewDistributionFillEqually;
    _actions.spacing = 10;

    NSMutableArray<SGRLyricsLookButton *> *looks = [NSMutableArray array];
    for (NSInteger look = 0; look < SGRCardLookCount; look++) {
        SGRLyricsLookButton *button = [[SGRLyricsLookButton alloc] initWithLook:look];
        button.selected = look == _look;
        [button addTarget:self action:@selector(looked:) forControlEvents:UIControlEventTouchUpInside];
        [looks addObject:button];
    }
    _looks = looks;
    UIStackView *strip = [[UIStackView alloc] initWithArrangedSubviews:looks];
    strip.distribution = UIStackViewDistributionFillEqually;

    _colorRow = colors;
    UIStackView *choices = [[UIStackView alloc] initWithArrangedSubviews:@[strip, sizes, type, [self rowWithColors]]];
    choices.axis = UILayoutConstraintAxisVertical;
    choices.spacing = 14;
    choices.translatesAutoresizingMaskIntoConstraints = NO;
    // They scroll where the page is too short for all of them, so where the picture goes is always in reach.
    UIScrollView *scroll = [UIScrollView new];
    scroll.alwaysBounceVertical = NO;
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [scroll addSubview:choices];
    NSLayoutConstraint *whole = [scroll.heightAnchor constraintEqualToAnchor:choices.heightAnchor];
    whole.priority = UILayoutPriorityDefaultHigh - 10;
    [NSLayoutConstraint activateConstraints:@[
        [choices.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [choices.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [choices.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [choices.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [choices.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],
        whole,
    ]];

    UIStackView *controls = [[UIStackView alloc] initWithArrangedSubviews:@[scroll, _actions]];
    controls.axis = UILayoutConstraintAxisVertical;
    controls.spacing = 16;
    controls.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:controls];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_preview.topAnchor constraintEqualToAnchor:safe.topAnchor constant:SGRShareTop],
        [_preview.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:SGRShareSide],
    ]];
    NSLayoutConstraint *across = [controls.widthAnchor constraintEqualToAnchor:safe.widthAnchor constant:-2 * SGRShareSide];
    across.priority = UILayoutPriorityDefaultHigh;
    NSLayoutConstraint *half = [controls.widthAnchor constraintEqualToAnchor:_preview.widthAnchor];
    half.priority = UILayoutPriorityDefaultHigh;
    _above = @[
        [_preview.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-SGRShareSide],
        [controls.topAnchor constraintEqualToAnchor:_preview.bottomAnchor constant:SGRShareGap],
        [controls.centerXAnchor constraintEqualToAnchor:safe.centerXAnchor],
        [controls.widthAnchor constraintLessThanOrEqualToConstant:SGRShareWidest],
        across,
        [_preview.heightAnchor constraintGreaterThanOrEqualToConstant:SGRShareLeastPicture],
        [controls.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-SGRShareFoot],
    ];
    _beside = @[
        [_preview.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-SGRShareTop],
        [controls.leadingAnchor constraintEqualToAnchor:_preview.trailingAnchor constant:SGRShareGap],
        [controls.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-SGRShareSide],
        [controls.widthAnchor constraintLessThanOrEqualToConstant:SGRShareAside],
        half,
        [controls.centerYAnchor constraintEqualToAnchor:_preview.centerYAnchor],
        [controls.heightAnchor constraintLessThanOrEqualToAnchor:_preview.heightAnchor],
    ];
    _controlsHeight = [choices systemLayoutSizeFittingSize:UILayoutFittingCompressedSize].height + controls.spacing + [_actions systemLayoutSizeFittingSize:UILayoutFittingCompressedSize].height;
    [self showRows];
    [self redraw];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
}

// Asked on every pass, as the page changes size while it is up: the phone turns, an iPhone Duo opens or closes.
- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    CGSize room = UIEdgeInsetsInsetRect(self.view.bounds, self.view.safeAreaInsets).size;
    if (room.width <= 0 || room.height <= 0) return;
    BOOL beside = SGRShareBeside(room.width, room.height, _controlsHeight);
    NSArray<NSLayoutConstraint *> *wanted = beside ? _beside : _above;
    if (wanted.firstObject.active) return;
    [NSLayoutConstraint deactivateConstraints:beside ? _above : _beside];
    [NSLayoutConstraint activateConstraints:wanted];
}

- (void)close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)finish {
    SGRCardStyle *style = [[SGRCardStyle alloc] initWithCover:_cover];
    style.own = _grounds.firstObject;
    style.look = _look;
    style.type = _type;
    style.ground = _ground;
    // The card's own color picked is none picked, but for the strips, which are white then.
    style.colored = _colored && (_look == SGRCardLookStrips || ![_ground isEqual:style.own]);
    style.photo = _photo;
    self.styled(style);
    [self close];
}

#pragma mark the choices

- (void)looked:(SGRLyricsLookButton *)button {
    if (button.tag == _look) return;
    BOOL wasPoster = _look == SGRCardLookPoster, poster = button.tag == SGRCardLookPoster;
    _look = button.tag;
    for (SGRLyricsLookButton *each in _looks) each.selected = each == button;
    // A poster is set in the heaviest type and the others in bold, until another is picked.
    if (poster != wasPoster) {
        NSNumber *weight = @(poster ? UIFontWeightBlack : UIFontWeightBold);
        _type.weight = weight.doubleValue;
        _fonts.selectedSegmentIndex = [weights() indexOfObject:weight];
    }
    [self showRows];
    [self redraw];
}

// The colors only where the card is on one, or has strips of it, and the photos where it is on one.
- (void)showRows {
    BOOL colors = SGRLookTakesColor(_look), photos = SGRLookTakesPhoto(_look) && (_photos.count || self.artists.count);
    [self markSwatch:_colored ? MIN([_grounds indexOfObject:_ground], _grounds.count) : _look == SGRCardLookStrips ? _grounds.count - 1 : 0];
    if (_colorRow.hidden == colors) _colorRow.hidden = !colors;
    if (_photoStack.hidden == photos) _photoStack.hidden = !photos;
    if (!photos || _asked) return;
    _asked = YES;
    if (!self.artists.count) return;
    [_waiting startAnimating];
    __weak SGRLyricsShareLook *weakSelf = self;
    SGSpotifyArtistPhotos(self.artists, ^(NSArray<UIImage *> *photos) { [weakSelf offer:photos]; });
}

- (void)offer:(NSArray<UIImage *> *)photos {
    [_waiting stopAnimating];
    for (UIImage *photo in photos) if (photo != _photo) [self addPhoto:photo];
    if (!_photos.count) _photoStack.hidden = YES;
}

- (void)addPhoto:(UIImage *)photo {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.tag = _photos.count;
    [button setImage:photo forState:UIControlStateNormal];
    button.imageView.contentMode = UIViewContentModeScaleAspectFill;
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentFill;
    button.contentVerticalAlignment = UIControlContentVerticalAlignmentFill;
    button.layer.cornerRadius = 9;
    button.clipsToBounds = YES;
    button.accessibilityLabel = photo == _cover ? SGL(@"Cover") : [NSString stringWithFormat:@"%@ %lu", SGL(@"Photo"), (unsigned long)_photos.count + (_cover ? 0 : 1)];
    [button.widthAnchor constraintEqualToConstant:kPhoto].active = YES;
    [button addTarget:self action:@selector(photographed:) forControlEvents:UIControlEventTouchUpInside];
    [_photos addObject:button];
    [_photoStack insertArrangedSubview:button atIndex:_photos.count - 1];
    [self markPhotos];
}

- (void)photographed:(UIButton *)button {
    UIImage *photo = [button imageForState:UIControlStateNormal];
    if (photo == _cover) photo = nil;
    if (photo == _photo) return;
    _photo = photo;
    _backdrop = nil;
    _looksDrawn = NO;
    [self markPhotos];
    [self redraw];
}

static void mark(UIButton *choice, BOOL on) {
    choice.layer.borderWidth = on ? 3 : 1;
    choice.layer.borderColor = (on ? UIColor.systemBlueColor : [UIColor colorWithWhite:1 alpha:0.25]).CGColor;
    choice.selected = on;
}

- (void)markPhotos {
    for (UIButton *button in _photos) {
        UIImage *photo = [button imageForState:UIControlStateNormal];
        mark(button, photo == (_photo ?: _cover));
    }
}

- (void)sized:(UISlider *)slider {
    CGFloat size = round(slider.value);
    if (size == _type.size) return;
    _type.size = size;
    [self redraw];
}

- (void)weighted:(UISegmentedControl *)control {
    _type.weight = weights()[control.selectedSegmentIndex].doubleValue;
    [self redraw];
}

- (void)aligned:(UISegmentedControl *)control {
    _type.alignment = control.selectedSegmentIndex == 0 ? NSTextAlignmentLeft : control.selectedSegmentIndex == 1 ? NSTextAlignmentCenter : NSTextAlignmentRight;
    [self redraw];
}

- (void)colored:(UIButton *)swatch {
    _ground = _grounds[swatch.tag];
    _colored = swatch.tag > 0 || _look == SGRCardLookStrips;
    _looksDrawn = NO;
    [self markSwatch:swatch.tag];
    [self redraw];
}

- (void)anyColor {
    UIColorPickerViewController *picker = [UIColorPickerViewController new];
    picker.supportsAlpha = NO;
    picker.selectedColor = _ground;
    picker.delegate = self;
    SGPresentDark(picker);
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)colorPickerViewController:(UIColorPickerViewController *)picker didSelectColor:(UIColor *)color continuously:(BOOL)continuously {
    _ground = color;
    _colored = YES;
    if (!continuously) _looksDrawn = NO;
    [self markSwatch:_grounds.count];
    [self redraw];
}

- (void)markSwatch:(NSUInteger)picked {
    for (UIButton *swatch in _swatches) mark(swatch, (NSUInteger)swatch.tag == picked);
}

// Drawn off the main thread, one at a time: choices made meanwhile, as the slider moves, are drawn once after it.
- (void)redraw {
    _actions.userInteractionEnabled = NO;
    if (_drawing) {
        _stale = YES;
        return;
    }
    _drawing = YES;
    NSArray<NSString *> *texts = _texts;
    NSString *song = _song, *artist = _artist;
    UIImage *cover = _cover, *photo = _photo, *kept = _backdrop;
    UIColor *ground = _ground;
    SGRCardLook look = _look;
    SGRCardType type = _type;
    type.picked = _colored;
    __weak SGRLyricsShareLook *weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        UIImage *backdrop = kept ?: SGRCardBackdrop(photo ?: cover);
        UIImage *picture = SGRCardPicture(look, texts, song, artist, cover, photo, backdrop, ground, type);
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf drew:picture on:backdrop of:photo]; });
    });
}

// The whole of a card at the size of a small one, on its color: the original is as tall as its lines, so it can be of
// another shape, and filling the small one with it cut its words off at the sides.
static UIImage *smallCard(UIImage *picture, UIColor *ground) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 3;
    CGSize box = CGSizeMake(kLookWide, kLookTall), size = picture.size;
    if (size.width <= 0 || size.height <= 0) return picture;
    CGFloat fit = MIN(box.width / size.width, box.height / size.height);
    return [[[UIGraphicsImageRenderer alloc] initWithSize:box format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [ground setFill];
        [context fillRect:CGRectMake(0, 0, box.width, box.height)];
        CGContextSetInterpolationQuality(context.CGContext, kCGInterpolationHigh);
        [picture drawInRect:CGRectMake((box.width - size.width * fit) / 2, (box.height - size.height * fit) / 2, size.width * fit, size.height * fit)];
    }];
}

// The small cards of the looks, in the color and on the photo picked: again when another is.
- (void)drawLooks {
    _looksDrawn = YES;
    NSArray<NSString *> *texts = _texts;
    NSString *song = _song, *artist = _artist;
    UIImage *cover = _cover, *photo = _photo, *backdrop = _backdrop;
    UIColor *ground = _ground;
    BOOL picked = _colored;
    NSUInteger turn = ++_looksTurn;
    __weak SGRLyricsShareLook *weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        for (NSInteger look = 0; look < SGRCardLookCount; look++) {
            SGRCardType type = {.size = kWordsUsual, .weight = look == SGRCardLookPoster ? UIFontWeightBlack : UIFontWeightBold, .alignment = NSTextAlignmentLeft, .picked = picked};
            UIImage *picture = SGRCardPicture(look, texts, song, artist, cover, photo, backdrop, ground, type);
            UIImage *card = smallCard(picture, ground);
            dispatch_async(dispatch_get_main_queue(), ^{
                SGRLyricsShareLook *page = weakSelf;
                if (page && page->_looksTurn == turn) page->_looks[look].card = card;
            });
        }
    });
}

- (void)drew:(UIImage *)picture on:(UIImage *)backdrop of:(UIImage *)photo {
    _drawing = NO;
    // Another photo was picked meanwhile: the drawing that follows makes its own backdrop.
    if (photo == _photo) {
        _backdrop = backdrop;
        if (!_looksDrawn) [self drawLooks];
    }
    _picture = picture;
    _preview.image = picture;
    _actions.userInteractionEnabled = YES;
    if (!_stale) return;
    _stale = NO;
    [self redraw];
}

#pragma mark where it goes

// Instagram takes the card as a sticker over two colors; with no Instagram the share sheet opens.
- (void)toStories {
    NSData *png = UIImagePNGRepresentation(_picture);
    NSString *app = [NSBundle.mainBundle objectForInfoDictionaryKey:@"FacebookAppID"];
    NSURL *stories = [app isKindOfClass:NSString.class] ? [NSURL URLWithString:[@"instagram-stories://share?source_application=" stringByAppendingString:app]] : nil;
    if (!png || !stories || ![UIApplication.sharedApplication canOpenURL:stories]) {
        [self sharePicture];
        return;
    }
    UIColor *around = (SGRLookTakesPhoto(_look) ? SGRCardColorOf(_photo ?: _cover) : nil) ?: _ground;
    NSMutableDictionary *story = [@{
        @"com.instagram.sharedSticker.stickerImage": png,
        @"com.instagram.sharedSticker.backgroundTopColor": hexOf(SGRCardShade(around, 0.35, 1)),
        @"com.instagram.sharedSticker.backgroundBottomColor": hexOf(SGRCardShade(around, 0.12, 1)),
    } mutableCopy];
    if (_link) story[@"com.instagram.sharedSticker.contentURL"] = _link.absoluteString;
    [UIPasteboard.generalPasteboard setItems:@[story] options:@{UIPasteboardOptionExpirationDate: [NSDate dateWithTimeIntervalSinceNow:300]}];
    [UIApplication.sharedApplication openURL:stories options:@{} completionHandler:^(BOOL opened) {
        if (!opened) [self sharePicture];
    }];
}

- (void)copyPicture {
    if (!_picture) return;
    UIPasteboard.generalPasteboard.image = _picture;
    SGShowNotice(self, SGL(@"Picture copied"), nil);
}

- (void)savePicture {
    NSData *png = UIImagePNGRepresentation(_picture);
    // From its PNG: saved as it is, Photos would keep a JPEG with black corners.
    UIImage *image = png ? [UIImage imageWithData:png] : nil;
    if (image) UIImageWriteToSavedPhotosAlbum(image, self, @selector(image:saved:context:), NULL);
}

- (void)image:(UIImage *)image saved:(NSError *)error context:(void *)context {
    SGShowNotice(self, error ? SGL(@"Could not make the picture") : SGL(@"Saved to Photos"), error.localizedDescription);
}

// Square corners here: apps that take the file as a JPEG, Instagram's stories among them, paint the round ones' outside black.
- (void)sharePicture {
    SGRCardType type = _type;
    type.square = YES;
    type.picked = _colored;
    UIImage *picture = SGRCardPicture(_look, _texts, _song, _artist, _cover, _photo, _backdrop, _ground, type);
    NSURL *file = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"Lyrics.png"]];
    NSError *error;
    if (![UIImagePNGRepresentation(picture) writeToURL:file options:NSDataWritingAtomic error:&error]) {
        SGShowNotice(self, SGL(@"Could not make the picture"), error.localizedDescription);
        return;
    }
    SGShareFile(file, nil);
}

@end

#pragma mark - the picker

@interface SGRLyricsPicker : UIViewController <UITableViewDataSource, UITableViewDelegate>
@end

@implementation SGRLyricsPicker {
    NSArray<SGKaraokeLine *> *_lines;
    NSMutableIndexSet *_chosen;
    // The song's as the picker opened: the player can move on while it is up.
    NSString *_song, *_artist;
    NSURL *_link;
    NSArray<NSString *> *_artists;
    UIImage *_cover;
    UIColor *_ground;
    UITableView *_table;
    UILabel *_count;
    UIButton *_next;
    BOOL _placed;
}

- (instancetype)initWithLines:(NSArray<SGKaraokeLine *> *)lines chosen:(NSUInteger)chosen track:(NSString *)trackID {
    if (!(self = [super initWithNibName:nil bundle:nil])) return nil;
    _lines = lines;
    _link = linkTo(trackID);
    _chosen = [NSMutableIndexSet indexSet];
    if (chosen != NSNotFound) [_chosen addIndex:chosen];
    SPTPlayerTrack *track = SGKaraokeTrackFor(trackID);
    _song = track.trackTitle ?: @"";
    _artist = SGRLyricsArtists(track);
    _artists = SGRLyricsArtistURIs(track);
    _ground = SGRNeutralField();
    // Until the playing song's own picture is in, the last one published is another song's.
    NSString *shows;
    UIImage *cover = SGRNowPlayingArtwork(&shows, NULL);
    if ([shows isEqualToString:SGURIString(SGPlayerState().track.URI)]) _cover = cover;
    if (_cover) {
        [SGRPalette paletteForImage:_cover request:(SGRPaletteRequest){.mainColor = YES} completion:^(SGRPalette *palette) {
            if (palette) self->_ground = palette.fieldColor;
        }];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.blackColor;

    UIImageView *cover = [[UIImageView alloc] initWithImage:_cover];
    cover.contentMode = UIViewContentModeScaleAspectFill;
    cover.clipsToBounds = YES;
    cover.layer.cornerRadius = SGRRadiusThumb;
    cover.hidden = !_cover;
    [cover.widthAnchor constraintEqualToConstant:kCardCover].active = YES;
    [cover.heightAnchor constraintEqualToConstant:kCardCover].active = YES;

    _count = [UILabel new];
    _count.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    _count.textColor = UIColor.whiteColor;
    UILabel *song = [UILabel new];
    song.font = [UIFont systemFontOfSize:14];
    song.textColor = SGRSecondary();
    song.text = _song.length && _artist.length ? [NSString stringWithFormat:@"%@ — %@", _song, _artist] : (_song.length ? _song : _artist);
    UIStackView *words = [[UIStackView alloc] initWithArrangedSubviews:@[_count, song]];
    words.axis = UILayoutConstraintAxisVertical;
    words.spacing = 3;

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    [close setImage:[UIImage systemImageNamed:@"xmark.circle.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:26]] forState:UIControlStateNormal];
    close.tintColor = SGRSecondary();
    close.accessibilityLabel = SGL(@"Close");
    [close addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [close.widthAnchor constraintEqualToConstant:44].active = YES;
    [close.heightAnchor constraintEqualToConstant:44].active = YES;

    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[cover, words, close]];
    header.alignment = UIStackViewAlignmentCenter;
    header.spacing = kCardGap;
    header.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:header];

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _table.dataSource = self;
    _table.delegate = self;
    _table.backgroundColor = UIColor.clearColor;
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.rowHeight = UITableViewAutomaticDimension;
    _table.estimatedRowHeight = 60;
    _table.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_table];

    _next = footButton(SGL(@"Next"), self, @selector(next));
    [self.view addSubview:_next];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [header.topAnchor constraintEqualToAnchor:safe.topAnchor constant:18],
        [header.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:20],
        [header.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-12],
        [_table.topAnchor constraintEqualToAnchor:header.bottomAnchor constant:14],
        [_table.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [_table.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [_next.topAnchor constraintEqualToAnchor:_table.bottomAnchor constant:10],
        [_next.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:16],
        [_next.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-16],
        [_next.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-8],
    ]];
    [self recount];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:animated];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (_placed || !_chosen.count || _table.bounds.size.height <= 0) return;
    _placed = YES;
    [_table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:_chosen.firstIndex inSection:0] atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
}

- (void)recount {
    _count.text = [NSString stringWithFormat:SGL(@"Lines selected: %lu"), (unsigned long)_chosen.count];
    _next.enabled = _chosen.count > 0;
}

- (void)close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return _lines.count;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = [table dequeueReusableCellWithIdentifier:@"line"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"line"];
    BOOL chosen = [_chosen containsIndex:path.row], full = !chosen && _chosen.count >= SGRLyricsShareMost;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    UIListContentConfiguration *content = [UIListContentConfiguration cellConfiguration];
    content.text = SGKaraokeLineText(_lines[path.row]);
    content.textProperties.font = [UIFont systemFontOfSize:19 weight:UIFontWeightSemibold];
    content.textProperties.color = chosen ? UIColor.whiteColor : full ? SGRTertiary() : SGRSecondary();
    content.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(16, 30, 16, 30);
    cell.contentConfiguration = content;
    UIBackgroundConfiguration *pill = [UIBackgroundConfiguration clearConfiguration];
    pill.backgroundColor = [UIColor colorWithWhite:1 alpha:chosen ? 0.22 : 0.07];
    pill.cornerRadius = 12;
    pill.backgroundInsets = NSDirectionalEdgeInsetsMake(4, 16, 4, 16);
    cell.backgroundConfiguration = pill;
    UIAccessibilityTraits traits = UIAccessibilityTraitButton;
    if (chosen) traits |= UIAccessibilityTraitSelected;
    if (full) traits |= UIAccessibilityTraitNotEnabled;
    cell.accessibilityTraits = traits;
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    if (!SGRLyricsShareToggle(_chosen, path.row)) return;
    // Every row: the ones not chosen dim or come back as the choice fills or empties, those made ahead of sight too.
    NSMutableArray<NSIndexPath *> *rows = [NSMutableArray array];
    for (NSUInteger row = 0; row < _lines.count; row++) [rows addObject:[NSIndexPath indexPathForRow:row inSection:0]];
    [table reconfigureRowsAtIndexPaths:rows];
    [self recount];
}

- (void)next {
    if (!_chosen.count) return;
    NSMutableArray<NSString *> *texts = [NSMutableArray array];
    for (SGKaraokeLine *line in [_lines objectsAtIndexes:_chosen]) [texts addObject:SGKaraokeLineText(line)];
    SGRLyricsShareLook *editor = [[SGRLyricsShareLook alloc] initWithTexts:texts song:_song artist:_artist cover:_cover ground:_ground];
    editor.link = _link;
    editor.artists = _artists;
    [self.navigationController pushViewController:editor animated:YES];
}

@end

static void present(UIViewController *page) {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.view.tintColor = SGRAccent();
    SGPresentDark(nav);
    UISheetPresentationController *sheet = nav.sheetPresentationController;
    sheet.detents = @[UISheetPresentationControllerDetent.largeDetent];
    sheet.prefersGrabberVisible = YES;
    if (SGBelowiOS26()) sheet.preferredCornerRadius = SGRSheetCornerRadius();
    // Over the landscape lyrics it stays a card on the bottom edge that can be pulled down, as a meaning's sheet does.
    sheet.prefersEdgeAttachedInCompactHeight = YES;
    SGPresentAfterMenu(nav);
}

void SGRStyleLyricsCard(NSArray<NSString *> *texts, NSString *song, NSString *artist, NSArray<NSString *> *artists, UIImage *cover, SGRCardStyle *style, void (^done)(SGRCardStyle *style)) {
    SGRLyricsShareLook *page = [[SGRLyricsShareLook alloc] initWithTexts:texts song:song artist:artist cover:cover ground:SGRNeutralField()];
    page.styled = done;
    page.artists = artists;
    [page startWith:style];
    present(page);
}

void SGRShareLyrics(NSArray<SGKaraokeLine *> *lines, SGKaraokeLine *chosen, NSString *trackID) {
    if (!lines.count) return;
    NSUInteger row = chosen ? [lines indexOfObjectIdenticalTo:chosen] : NSNotFound;
    present([[SGRLyricsPicker alloc] initWithLines:lines chosen:row track:trackID]);
}
