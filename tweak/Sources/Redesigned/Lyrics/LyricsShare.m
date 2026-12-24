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
#import "LyricsShare.h"
#import "LyricsShareLayout.h"

// The picture, in points: 1080 pixels wide, as tall as its lines.
static const CGFloat kCardWidth = 360, kCardScale = 3, kCardSide = 24, kCardCover = 56, kCardGap = 12, kCardLineGap = 8;

NSString *SGRLyricsCopyText(SGKaraokeLine *line, BOOL translated) {
    NSString *text = SGKaraokeLineText(line);
    return translated && line.translation.length ? [NSString stringWithFormat:@"%@\n%@", text, line.translation] : text;
}

BOOL SGRLyricsShareToggle(NSMutableIndexSet *chosen, NSUInteger row) {
    if ([chosen containsIndex:row]) [chosen removeIndex:row];
    else if (chosen.count < SGRLyricsShareMost) [chosen addIndex:row];
    else return NO;
    return YES;
}

UIImage *SGRLyricsCard(NSArray<NSString *> *lines, NSString *title, NSString *artist, UIImage *cover, UIColor *ground) {
    NSMutableAttributedString *words = [NSMutableAttributedString new];
    for (NSString *line in lines) {
        BOOL rightToLeft = SGKaraokeReadsRightToLeft(line);
        NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
        style.alignment = rightToLeft ? NSTextAlignmentRight : NSTextAlignmentLeft;
        style.baseWritingDirection = rightToLeft ? NSWritingDirectionRightToLeft : NSWritingDirectionLeftToRight;
        if (words.length) style.paragraphSpacingBefore = kCardLineGap;
        [words appendAttributedString:[[NSAttributedString alloc] initWithString:words.length ? [@"\n" stringByAppendingString:line] : line attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:26 weight:UIFontWeightBold],
            NSForegroundColorAttributeName: UIColor.whiteColor,
            NSParagraphStyleAttributeName: style,
        }]];
    }
    CGFloat inside = kCardWidth - 2 * kCardSide, top = kCardSide + kCardCover + 20;
    CGFloat tall = ceil([words boundingRectWithSize:CGSizeMake(inside, CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin context:nil].size.height);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = kCardScale;
    format.opaque = YES;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(kCardWidth, top + tall + kCardSide) format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [ground setFill];
        [context fillRect:context.format.bounds];
        CGFloat x = kCardSide;
        if (cover) {
            CGRect box = CGRectMake(kCardSide, kCardSide, kCardCover, kCardCover);
            CGFloat fill = MAX(kCardCover / cover.size.width, kCardCover / cover.size.height);
            CGSize size = CGSizeMake(cover.size.width * fill, cover.size.height * fill);
            CGContextSaveGState(context.CGContext);
            [[UIBezierPath bezierPathWithRoundedRect:box cornerRadius:SGRRadiusThumb] addClip];
            [cover drawInRect:CGRectMake(CGRectGetMidX(box) - size.width / 2, CGRectGetMidY(box) - size.height / 2, size.width, size.height)];
            CGContextRestoreGState(context.CGContext);
            x = CGRectGetMaxX(box) + kCardGap;
        }
        NSMutableParagraphStyle *oneLine = [NSMutableParagraphStyle new];
        oneLine.lineBreakMode = NSLineBreakByTruncatingTail;
        [title drawInRect:CGRectMake(x, kCardSide + 7, kCardWidth - kCardSide - x, 22) withAttributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold], NSForegroundColorAttributeName: UIColor.whiteColor, NSParagraphStyleAttributeName: oneLine}];
        [artist drawInRect:CGRectMake(x, kCardSide + 29, kCardWidth - kCardSide - x, 20) withAttributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:15], NSForegroundColorAttributeName: SGRSecondary(), NSParagraphStyleAttributeName: oneLine}];
        [words drawWithRect:CGRectMake(kCardSide, top, inside, tall) options:NSStringDrawingUsesLineFragmentOrigin context:nil];
    }];
}

#pragma mark - the styled picture

// How the picture is set on the editor's page.
typedef struct {
    CGFloat size;            // the words, in points
    UIFontWeight weight;
    NSTextAlignment alignment;
} SGRShareStyle;

static const CGFloat kWordsLeast = 14, kWordsMost = 44, kWordsUsual = 26, kPictureRadius = 18;

// Whether black reads better on the color than white does, by WCAG's contrast: the two are even at a luminance of 0.179.
static BOOL isLight(UIColor *color) {
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    if (![color getRed:&red green:&green blue:&blue alpha:&alpha]) return NO;
    CGFloat (^linear)(CGFloat) = ^CGFloat(CGFloat part) { return part <= 0.04045 ? MAX(part, 0) / 12.92 : pow((part + 0.055) / 1.055, 2.4); };
    return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue) > 0.179;
}

static UIColor *shaded(UIColor *color, CGFloat brightness, CGFloat saturation) {
    CGFloat hue = 0, vivid = 0, bright = 0, alpha = 0;
    if (![color getHue:&hue saturation:&vivid brightness:&bright alpha:&alpha]) return color;
    return [UIColor colorWithHue:hue saturation:MIN(1, vivid * saturation) brightness:brightness alpha:1];
}

static void drawFilling(UIImage *image, CGRect box) {
    if (image.size.width <= 0 || image.size.height <= 0) return;
    CGFloat fill = MAX(box.size.width / image.size.width, box.size.height / image.size.height);
    CGSize size = CGSizeMake(image.size.width * fill, image.size.height * fill);
    [image drawInRect:CGRectMake(CGRectGetMidX(box) - size.width / 2, CGRectGetMidY(box) - size.height / 2, size.width, size.height)];
}

// The cover's average color, nil for no cover.
static UIColor *averageOf(UIImage *cover) {
    if (!cover) return nil;
    uint8_t pixel[4] = {0};
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!context) return nil;
    CGContextSetInterpolationQuality(context, kCGInterpolationMedium);
    UIGraphicsPushContext(context);
    drawFilling(cover, CGRectMake(0, 0, 1, 1));
    UIGraphicsPopContext();
    CGContextRelease(context);
    return [UIColor colorWithRed:pixel[0] / 255.0 green:pixel[1] / 255.0 blue:pixel[2] / 255.0 alpha:1];
}

// The card on nothing, its corners round, so a story shows its own ground around it.
static UIImage *styledPicture(NSArray<NSString *> *lines, NSString *title, NSString *artist, UIImage *cover, UIColor *ground, SGRShareStyle style) {
    UIColor *ink = isLight(ground) ? [UIColor colorWithWhite:0.05 alpha:1] : UIColor.whiteColor;
    NSMutableAttributedString *words = [NSMutableAttributedString new];
    for (NSString *line in lines) {
        NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
        paragraph.alignment = style.alignment;
        paragraph.baseWritingDirection = SGKaraokeReadsRightToLeft(line) ? NSWritingDirectionRightToLeft : NSWritingDirectionLeftToRight;
        if (words.length) paragraph.paragraphSpacingBefore = kCardLineGap;
        [words appendAttributedString:[[NSAttributedString alloc] initWithString:words.length ? [@"\n" stringByAppendingString:line] : line attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:style.size weight:style.weight],
            NSForegroundColorAttributeName: ink,
            NSParagraphStyleAttributeName: paragraph,
        }]];
    }
    CGFloat inside = kCardWidth - 2 * kCardSide, top = kCardSide + kCardCover + 20;
    CGFloat tall = ceil([words boundingRectWithSize:CGSizeMake(inside, CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin context:nil].size.height);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = kCardScale;
    format.opaque = NO;
    CGRect card = CGRectMake(0, 0, kCardWidth, top + tall + kCardSide);
    return [[[UIGraphicsImageRenderer alloc] initWithSize:card.size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [[UIBezierPath bezierPathWithRoundedRect:card cornerRadius:kPictureRadius] addClip];
        [ground setFill];
        [context fillRect:card];
        CGFloat x = kCardSide;
        if (cover) {
            CGRect box = CGRectMake(kCardSide, kCardSide, kCardCover, kCardCover);
            CGContextSaveGState(context.CGContext);
            [[UIBezierPath bezierPathWithRoundedRect:box cornerRadius:SGRRadiusThumb] addClip];
            drawFilling(cover, box);
            CGContextRestoreGState(context.CGContext);
            x = CGRectGetMaxX(box) + kCardGap;
        }
        NSMutableParagraphStyle *oneLine = [NSMutableParagraphStyle new];
        oneLine.lineBreakMode = NSLineBreakByTruncatingTail;
        [title drawInRect:CGRectMake(x, kCardSide + 7, kCardWidth - kCardSide - x, 22) withAttributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold], NSForegroundColorAttributeName: ink, NSParagraphStyleAttributeName: oneLine}];
        [artist drawInRect:CGRectMake(x, kCardSide + 29, kCardWidth - kCardSide - x, 20) withAttributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:15], NSForegroundColorAttributeName: [ink colorWithAlphaComponent:0.75], NSParagraphStyleAttributeName: oneLine}];
        [words drawWithRect:CGRectMake(kCardSide, top, inside, tall) options:NSStringDrawingUsesLineFragmentOrigin context:nil];
    }];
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

static NSString *hexOf(UIColor *color) {
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    [color getRed:&red green:&green blue:&blue alpha:&alpha];
    int (^part)(CGFloat) = ^int(CGFloat value) { return (int)lround(MIN(1, MAX(0, value)) * 255); };
    return [NSString stringWithFormat:@"#%02X%02X%02X", part(red), part(green), part(blue)];
}

@interface SGRLyricsShareLook : UIViewController <UIColorPickerViewControllerDelegate>
@end

@implementation SGRLyricsShareLook {
    NSArray<NSString *> *_texts;
    NSString *_song, *_artist;
    UIImage *_cover, *_picture;
    NSArray<UIColor *> *_grounds;
    NSMutableArray<UIButton *> *_swatches;
    UIColor *_ground;
    SGRShareStyle _style;
    BOOL _drawing, _stale;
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
    UIColor *own = averageOf(cover) ?: ground;
    _grounds = @[shaded(own, 0.68, 1.2), shaded(own, 0.27, 0.8), [UIColor colorWithWhite:0.36 alpha:1], [UIColor colorWithWhite:0 alpha:1], [UIColor colorWithWhite:1 alpha:1]];
    _ground = _grounds.firstObject;
    _style = (SGRShareStyle){kWordsUsual, UIFontWeightBold, NSTextAlignmentLeft};
    self.title = SGL(@"Share Lyrics");
    return self;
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

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.blackColor;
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
    size.minimumValue = kWordsLeast;
    size.maximumValue = kWordsMost;
    size.value = _style.size;
    size.minimumTrackTintColor = UIColor.whiteColor;
    size.accessibilityLabel = SGL(@"Text size");
    [size addTarget:self action:@selector(sized:) forControlEvents:UIControlEventValueChanged];
    UIStackView *sizes = [[UIStackView alloc] initWithArrangedSubviews:@[letter(13), size, letter(20)]];
    sizes.alignment = UIStackViewAlignmentCenter;
    sizes.spacing = 12;

    NSMutableArray<UIImage *> *samples = [NSMutableArray array];
    for (NSNumber *weight in weights()) [samples addObject:sample(weight.doubleValue)];
    UISegmentedControl *fonts = segments(samples, [weights() indexOfObject:@(UIFontWeightBold)], self, @selector(weighted:));
    fonts.accessibilityLabel = SGL(@"Font");
    UISegmentedControl *sides = segments(@[[UIImage systemImageNamed:@"text.alignleft"], [UIImage systemImageNamed:@"text.aligncenter"], [UIImage systemImageNamed:@"text.alignright"]],
                                         0, self, @selector(aligned:));
    sides.accessibilityLabel = SGL(@"Alignment");
    UIStackView *type = [[UIStackView alloc] initWithArrangedSubviews:@[fonts, sides]];
    type.spacing = 14;
    [fonts.widthAnchor constraintEqualToAnchor:sides.widthAnchor multiplier:1.5].active = YES;

    UIStackView *colors = [UIStackView new];
    colors.distribution = UIStackViewDistributionEqualSpacing;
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
    _actions.distribution = UIStackViewDistributionFillEqually;
    _actions.spacing = 10;

    UIStackView *controls = [[UIStackView alloc] initWithArrangedSubviews:@[sizes, type, colors, _actions]];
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
    _above = @[
        [_preview.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-SGRShareSide],
        [controls.topAnchor constraintEqualToAnchor:_preview.bottomAnchor constant:SGRShareGap],
        [controls.centerXAnchor constraintEqualToAnchor:safe.centerXAnchor],
        [controls.widthAnchor constraintLessThanOrEqualToConstant:SGRShareWidest],
        across,
        [controls.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-SGRShareFoot],
    ];
    _beside = @[
        [_preview.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-SGRShareTop],
        [controls.leadingAnchor constraintEqualToAnchor:_preview.trailingAnchor constant:SGRShareGap],
        [controls.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-SGRShareSide],
        [controls.widthAnchor constraintEqualToAnchor:_preview.widthAnchor],
        [controls.centerYAnchor constraintEqualToAnchor:_preview.centerYAnchor],
    ];
    _controlsHeight = [controls systemLayoutSizeFittingSize:UILayoutFittingCompressedSize].height;
    [self markSwatch:0];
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

#pragma mark the choices

- (void)sized:(UISlider *)slider {
    CGFloat size = round(slider.value);
    if (size == _style.size) return;
    _style.size = size;
    [self redraw];
}

- (void)weighted:(UISegmentedControl *)control {
    _style.weight = weights()[control.selectedSegmentIndex].doubleValue;
    [self redraw];
}

- (void)aligned:(UISegmentedControl *)control {
    _style.alignment = control.selectedSegmentIndex == 0 ? NSTextAlignmentLeft : control.selectedSegmentIndex == 1 ? NSTextAlignmentCenter : NSTextAlignmentRight;
    [self redraw];
}

- (void)colored:(UIButton *)swatch {
    _ground = _grounds[swatch.tag];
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
    [self markSwatch:_grounds.count];
    [self redraw];
}

- (void)markSwatch:(NSUInteger)picked {
    for (UIButton *swatch in _swatches) {
        BOOL on = (NSUInteger)swatch.tag == picked;
        swatch.layer.borderWidth = on ? 3 : 1;
        swatch.layer.borderColor = (on ? UIColor.systemBlueColor : [UIColor colorWithWhite:1 alpha:0.25]).CGColor;
        swatch.selected = on;
    }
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
    UIImage *cover = _cover;
    UIColor *ground = _ground;
    SGRShareStyle style = _style;
    __weak SGRLyricsShareLook *weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        UIImage *picture = styledPicture(texts, song, artist, cover, ground, style);
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf drew:picture]; });
    });
}

- (void)drew:(UIImage *)picture {
    _drawing = NO;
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
    [UIPasteboard.generalPasteboard setItems:@[@{
        @"com.instagram.sharedSticker.stickerImage": png,
        @"com.instagram.sharedSticker.backgroundTopColor": hexOf(shaded(_ground, 0.35, 1)),
        @"com.instagram.sharedSticker.backgroundBottomColor": hexOf(shaded(_ground, 0.12, 1)),
    }] options:@{UIPasteboardOptionExpirationDate: [NSDate dateWithTimeIntervalSinceNow:300]}];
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

- (void)sharePicture {
    NSURL *file = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"Lyrics.png"]];
    NSError *error;
    if (![UIImagePNGRepresentation(_picture) writeToURL:file options:NSDataWritingAtomic error:&error]) {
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
    _chosen = [NSMutableIndexSet indexSet];
    if (chosen != NSNotFound) [_chosen addIndex:chosen];
    SPTPlayerTrack *track = SGKaraokeTrackFor(trackID);
    _song = track.trackTitle ?: @"";
    _artist = track.artistName ?: @"";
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
    [self.navigationController pushViewController:[[SGRLyricsShareLook alloc] initWithTexts:texts song:_song artist:_artist cover:_cover ground:_ground] animated:YES];
}

@end

void SGRShareLyrics(NSArray<SGKaraokeLine *> *lines, SGKaraokeLine *chosen, NSString *trackID) {
    if (!lines.count) return;
    NSUInteger row = chosen ? [lines indexOfObjectIdenticalTo:chosen] : NSNotFound;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[SGRLyricsPicker alloc] initWithLines:lines chosen:row track:trackID]];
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
