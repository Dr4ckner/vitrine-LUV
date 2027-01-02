// Home's cover at the top: Top picks one at a time, each its cover from the top edge of the screen to both sides, under
// Spotify's own filters, with the name, the line under it and a Play button on it. The page behind everything is the same
// cover out of focus, so its color goes on to the end of the page. HomeTopPicks.x sizes the shelf's cards and moves them
// a page at a time, HomeHeader.x keeps Spotify's header; here is what is drawn.
//
// A page wider than tall (an iPhone Duo open on its side, a phone whose app turns) has the cover in its leading half, fading
// into the page's color, and the text beyond the fold. A closed Duo is wide and short, so the card goes by the page's
// height too, and what is on the cover stays clear of the side with the clock and the tabs.
//
// White text stands on the cover and on the page's color, and a cover can be white: each is darkened by what its own light
// asks for, so the text keeps 4.5:1 (lightOf), and a dark cover stays as it is.
//
// The card Spotify draws has a picture of about 150pt. Its address is asked once per item, a playlist's of Spotify's server
// and any other's of Spotify's public embed, and the largest size there is of it is fetched. Low Data Mode keeps Spotify's.
// Where only a small one is to be had it stands at a size it is sharp at, over itself out of focus.
//
// Threading: main thread only, but for what reads a cover's pixels (lightOf): a cover is up to the page's width, and reading
// one on the main thread held up the swipe that brought it in.
#import <ImageIO/ImageIO.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Core/SGAsked.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Theme/AppLook.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SGPlace.h"
#import "Shared/SpotifyMetadata/SpotifyMetadata.h"
#import "Home.h"
#import "HomeHero.h"

// The card's height under the header: a share of the page's width, with the header's 112pt over it a cover a little taller
// than wide, and never more than a share of the page's height, so the shortcuts are on the first screen.
static const CGFloat kBodyShare = 0.89, kTallShare = 0.42, kWideShare = 0.46;
static const CGFloat kPlaySide = 56, kPlaySymbol = 22;
static const CGFloat kTextBottom = 2, kTextGap = 12;
static const CGFloat kLeastShade = 0.22;          // of black over a dark cover, for the status bar and the filters
static const CGFloat kTextLight = 0.16;           // the most light under white text: 1.05 / 0.21 is 5:1
static const CGFloat kPageLight = 0.11;           // under the tiles and cards, whose white film takes it to 4.5:1
// The dark under the clock: how far the page scrolls before it comes, over how much more, and how far below the clock it goes.
static const CGFloat kScrimFrom = 80, kScrimOver = 160, kScrimBelow = 28;
// A picture with fewer of the page's pixels than this share is a small one; the most and the least it is then drawn at.
static const CGFloat kLeastSharp = 0.4, kSquareMost = 240, kSquareLeast = 120;
static const int64_t kSharpWait = 4;              // seconds for the larger picture to come
static NSString *const kOriginal = @"ab67616d000082c1";
enum { kSoft = 12 };               // pixels a side the cover is brought down to, to be put out of focus

BOOL SGRHomeHero(void) {
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        on = SGRedesignedUI() && SGRedesignAvailable() && SGRHomeLook() && SGEnabled(SGRKeyHomeTopPicks) && SGEnabled(SGRKeyHomeHero)
            && !SGRLookNow() && UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPhone;
    });
    return on;
}

static BOOL isWide(CGSize page) {
    return page.width > page.height;
}

CGFloat SGRHomeHeroBody(CGSize page) {
    return round(isWide(page) ? page.height * kWideShare : MIN(page.width * kBodyShare, page.height * kTallShare));
}

#pragma mark - the cover's light

typedef struct {
    CGFloat top, bottom, all;   // how much black keeps white text readable over the top quarter, the bottom third and the whole
} SGRHeroShade;

static CGFloat linear(CGFloat c) {
    return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}

// Black of this alpha takes light `light` down to `most`.
static CGFloat shadeFor(CGFloat light, CGFloat most) {
    return light <= most ? 0 : 1 - pow(most / light, 1 / 2.4);
}

// The cover at kSoft by kSoft, 4 bytes a pixel, and the shade its light asks for. NO without a bitmap.
static BOOL soften(CGImageRef cover, uint8_t *pixels, SGRHeroShade *shade) {
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(pixels, kSoft, kSoft, 8, kSoft * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!context) return NO;
    CGContextSetInterpolationQuality(context, kCGInterpolationHigh);
    CGContextDrawImage(context, CGRectMake(0, 0, kSoft, kSoft), cover);
    CGContextRelease(context);
    CGFloat top = 0, bottom = 0, all = 0;
    for (NSUInteger i = 0; i < kSoft * kSoft; i++) {
        const uint8_t *p = pixels + i * 4;
        CGFloat light = 0.2126 * linear(p[0] / 255.0) + 0.7152 * linear(p[1] / 255.0) + 0.0722 * linear(p[2] / 255.0);
        NSUInteger row = i / kSoft;
        if (row < kSoft / 4) top = MAX(top, light);
        if (row >= kSoft * 2 / 3) bottom = MAX(bottom, light);
        all = MAX(all, light);
    }
    *shade = (SGRHeroShade){shadeFor(top, kTextLight), shadeFor(bottom, kTextLight), shadeFor(all, kPageLight)};
    return YES;
}

// What is read off a cover, once, and kept on it.
@interface SGRCoverLight : NSObject {
    @public SGRHeroShade shade;
}
@property (nonatomic, strong) UIImage *soft, *page;   // the cover out of focus, and the page behind drawn from it
@end
@implementation SGRCoverLight
@end

static UIImage *drawnSoft(CGImageRef pixels, CGSize size, void (^over)(CGContextRef context)) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    format.opaque = over != nil;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        // Drawn up once with a smooth curve between its few pixels. A view's own stretch from there is even.
        CGContextSetInterpolationQuality(context.CGContext, kCGInterpolationHigh);
        [[UIImage imageWithCGImage:pixels] drawInRect:(CGRect){CGPointZero, size}];
        if (over) over(context.CGContext);
    }];
}

static char kLightKey;

static SGRCoverLight *lightOf(UIImage *cover) {
    SGRCoverLight *known = objc_getAssociatedObject(cover, &kLightKey);
    if (known || !cover.CGImage) return known;
    uint8_t pixels[kSoft * kSoft * 4] = {0};
    SGRHeroShade shade;
    if (!soften(cover.CGImage, pixels, &shade)) return nil;
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef small = CGBitmapContextCreate(pixels, kSoft, kSoft, 8, kSoft * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGImageRef soft = small ? CGBitmapContextCreateImage(small) : NULL;
    CGContextRelease(small);
    SGRCoverLight *light = nil;
    if (soft) {
        light = [SGRCoverLight new];
        light->shade = shade;
        light.soft = drawnSoft(soft, CGSizeMake(96, 96), nil);
        light.page = drawnSoft(soft, CGSizeMake(96, 208), ^(CGContextRef context) {
            NSArray *colors = @[(id)[UIColor colorWithWhite:0 alpha:shade.all].CGColor, (id)[UIColor colorWithWhite:0 alpha:MAX(shade.all, 0.5)].CGColor];
            CGGradientRef dark = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, NULL);
            CGContextDrawLinearGradient(context, dark, CGPointMake(0, 208 * 0.4), CGPointMake(0, 208), kCGGradientDrawsBeforeStartLocation);
            CGGradientRelease(dark);
        });
        objc_setAssociatedObject(cover, &kLightKey, light, OBJC_ASSOCIATION_RETAIN);
    }
    CGImageRelease(soft);
    CGColorSpaceRelease(space);
    return light;
}

// At once for a cover read before, else a moment later. One queue, so a cover the card and the page both ask for is read once.
static void readLight(UIImage *cover, void (^done)(SGRCoverLight *light)) {
    SGRCoverLight *known = objc_getAssociatedObject(cover, &kLightKey);
    if (known) {
        done(known);
        return;
    }
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ queue = dispatch_queue_create("vitrine.home.light", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0)); });
    dispatch_async(queue, ^{
        SGRCoverLight *light = lightOf(cover);
        if (light) dispatch_async(dispatch_get_main_queue(), ^{ done(light); });
    });
}

#pragma mark - the page behind

@interface SGRHomeBackdropView : UIImageView
@end
@implementation SGRHomeBackdropView
@end

static __weak UIImage *sg_backdropCover;   // the cover the page shows, or is being drawn from
static UIImage *sg_backdrop;
static __weak SGRHomeBackdropView *sg_backdropView;

static void showBackdrop(BOOL animated) {
    SGRHomeBackdropView *view = sg_backdropView;
    if (!view || view.image == sg_backdrop) return;
    if (!animated || !view.window) {
        view.image = sg_backdrop;
        return;
    }
    [UIView transitionWithView:view duration:SGRCrossfade options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction
                    animations:^{ view.image = sg_backdrop; } completion:nil];
}

void SGRHomePlaceBackdrop(UIView *page) {
    static char kBackdropKey;
    SGRHomeBackdropView *view = objc_getAssociatedObject(page, &kBackdropKey);
    if (!view) {
        view = [SGRHomeBackdropView new];
        view.contentMode = UIViewContentModeScaleToFill;
        view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(page, &kBackdropKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (sg_backdropView != view) {
        sg_backdropView = view;
        showBackdrop(NO);
    }
    if (view.superview != page) [page insertSubview:view atIndex:0];
    if (!CGRectEqualToRect(view.frame, page.bounds)) view.frame = page.bounds;
}

void SGRHomeShowBackdrop(UIImage *cover) {
    if (cover && cover == sg_backdropCover) return;
    sg_backdropCover = cover;
    if (!cover.CGImage) {
        sg_backdrop = nil;
        showBackdrop(YES);
        return;
    }
    readLight(cover, ^(SGRCoverLight *light) {
        if (sg_backdropCover != cover) return;
        sg_backdrop = light.page;
        showBackdrop(YES);
    });
}

#pragma mark - Play

static BOOL plays(NSString *link) {
    for (NSString *kind in @[@"spotify:album:", @"spotify:playlist:", @"spotify:artist:", @"spotify:show:"]) if ([link hasPrefix:kind]) return YES;
    return NO;
}

// An artist plays as a list of Spotify's named after them (as SearchTopCard.x has it).
static BOOL isCurrent(NSString *link, SPTPlayerState *state) {
    NSString *now = SGURIString(state.contextURI), *artist = @"spotify:artist:";
    if (!now || !link) return NO;
    return [now isEqualToString:link] || ([link hasPrefix:artist] && [now hasSuffix:[@"artist_" stringByAppendingString:[link substringFromIndex:artist.length]]]);
}

static BOOL isPlaying(NSString *link) {
    SPTPlayerState *state = SGPlayerState();
    return !state.isPaused && isCurrent(link, state);
}

static void playOrPause(NSString *link) {
    SPTPlayerState *state = SGPlayerState();
    id<SPTPlayer> player = SGPlayer();
    if (!isCurrent(link, state)) {
        if (!SGPlayContext(link)) SGLog(@"redesign home: the cover's Play has no player yet");
    } else if (state.isPaused) {
        [player resume:nil];
    } else {
        [player pause:nil];
    }
}

// Glass, with Pause on it while its item is what plays. One for the shelf, which stays where it is while the covers go by
// under it: made with each card, its glass took more of the main thread than all the rest of a card that came in, and the
// swipe stopped for it (harness/home-hero, `swipes`). It stands beside the shelf and not in it, where it would be laid out on
// every frame of a swipe, and only shows: each card has the touch, so that a swipe can begin there.
@interface SGRHomeHeroPlay : UIButton <SGPlayerStateObserver>
@property (nonatomic, copy) NSString *link;
@end

@implementation SGRHomeHeroPlay {
    NSString *_symbol;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.tintColor = UIColor.whiteColor;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;   // an action of the card it plays (SGRHomeHeroView's actions)
    SGAddPlayerStateObserver(self);
    [self draw];
    return self;
}

- (void)draw {
    NSString *symbol = isPlaying(_link) ? @"pause.fill" : @"play.fill";
    if ([symbol isEqualToString:_symbol]) return;
    _symbol = symbol;
    UIImageSymbolConfiguration *size = [UIImageSymbolConfiguration configurationWithPointSize:kPlaySymbol weight:UIImageSymbolWeightBold];
    [self setImage:[UIImage systemImageNamed:symbol withConfiguration:size] forState:UIControlStateNormal];
}

- (void)setLink:(NSString *)link {
    if (link == _link || [link isEqualToString:_link]) return;
    _link = [link copy];
    [self draw];
}

- (void)playerStateDidChange:(SPTPlayerState *)state { [self draw]; }

- (void)layoutSubviews {
    [super layoutSubviews];
    static char kGlassKey;
    SGRGlassInside(self, &kGlassKey, kPlaySide);
}

@end

static char kShelfPlayKey;

void SGRHomePlacePlay(UIScrollView *shelf, UIView *card, SGRHomeHeroView *hero) {
    SGRHomeHeroPlay *play = objc_getAssociatedObject(shelf, &kShelfPlayKey);
    if (!play) {
        play = [SGRHomeHeroPlay new];
        objc_setAssociatedObject(shelf, &kShelfPlayKey, play, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    play.link = hero.link;
    BOOL hidden = !plays(hero.link);
    if (play.hidden != hidden) play.hidden = hidden;
    // Where the card at rest has it.
    CGRect frame = CGRectOffset(hero.playFrame, shelf.frame.origin.x + hero.frame.origin.x,
                                shelf.frame.origin.y + [card convertPoint:CGPointZero toView:shelf].y - shelf.bounds.origin.y + hero.frame.origin.y);
    if (!CGRectEqualToRect(play.frame, frame)) play.frame = frame;
    if (play.superview != shelf.superview) [shelf.superview insertSubview:play aboveSubview:shelf];
}

void SGRHomeRemovePlay(UIScrollView *shelf) {
    SGRHomeHeroPlay *play = objc_getAssociatedObject(shelf, &kShelfPlayKey);
    if (!play) return;
    [play removeFromSuperview];
    objc_setAssociatedObject(shelf, &kShelfPlayKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

#pragma mark - under the clock

@interface SGRHeroScrim : UIView
@end
@implementation SGRHeroScrim
+ (Class)layerClass { return CAGradientLayer.class; }
@end

// What scrolls up past the top goes dark there, so the clock reads over it. At rest the cover has its own dark.
void SGRHomeHeroScrim(UIScrollView *page, CGFloat scrolled) {
    static char kScrimKey;
    SGRHeroScrim *scrim = objc_getAssociatedObject(page, &kScrimKey);
    CGFloat alpha = round(MAX(0, MIN(1, (scrolled - kScrimFrom) / kScrimOver)) * 20) / 20;
    if (!scrim && alpha <= 0) return;
    if (!scrim) {
        scrim = [SGRHeroScrim new];
        scrim.userInteractionEnabled = NO;
        scrim.accessibilityElementsHidden = YES;
        CAGradientLayer *layer = (CAGradientLayer *)scrim.layer;
        layer.colors = @[(id)[UIColor colorWithWhite:0 alpha:0.85].CGColor, (id)[UIColor colorWithWhite:0 alpha:0.7].CGColor, (id)[UIColor colorWithWhite:0 alpha:0].CGColor];
        layer.locations = @[@0, @0.55, @1];
        objc_setAssociatedObject(page, &kScrimKey, scrim, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (scrim.superview != page.superview) [page.superview insertSubview:scrim aboveSubview:page];
    CGRect frame = CGRectMake(page.frame.origin.x, page.frame.origin.y, page.frame.size.width, page.window.safeAreaInsets.top + kScrimBelow);
    if (!CGRectEqualToRect(scrim.frame, frame)) scrim.frame = frame;
    if (scrim.alpha != alpha) scrim.alpha = alpha;
}

#pragma mark - the card

@interface SGRHomeHeroView ()
@property (nonatomic, strong) UIImageView *cover;
@property (nonatomic, strong) CALayer *fade;
@property (nonatomic, strong) CAGradientLayer *dark;
@property (nonatomic, strong) UIButton *kind;   // the shelf's name, and its Show all where Spotify offers one
@property (nonatomic, strong) UILabel *title, *line;
@property (nonatomic, copy) NSString *link;
@property (nonatomic) CGRect playFrame;
@property (nonatomic, strong) UIButton *tap;     // clear, where Play is drawn (SGRHomeHeroPlay)
@property (nonatomic, strong) UIView *square;   // a small picture, in a view of its own for the shadow
@property (nonatomic, strong) UIImage *picture, *soft;
@end

@implementation SGRHomeHeroView {
    SGRHeroShade _shade;
    CGFloat _lift, _textTop;
    BOOL _wide, _opens, _settled, _written;   // `_written`: new words since they were last placed
    UIEdgeInsets _sides;
    CGFloat _coverEnd;
    UIContentSizeCategory _textSize;
    NSString *_name;
}

static UILabel *heroLabel(UIView *host, UIColor *color) {
    UILabel *label = [UILabel new];
    label.textColor = color;
    label.isAccessibilityElement = NO;   // Spotify's button reads the whole card
    [host addSubview:label];
    return label;
}

// How much of the cover shows, stretched over it: gone at its foot, and in a wide page at the side of the text too.
static CGImageRef fadeImage(BOOL wide, BOOL rtl) {
    static NSMutableDictionary<NSNumber *, UIImage *> *kept;
    if (!kept) kept = [NSMutableDictionary dictionary];
    NSNumber *key = @(wide ? (rtl ? 2 : 1) : 0);
    if (kept[key]) return kept[key].CGImage;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    CGFloat side = 128;
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side) format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        NSArray *colors = @[(id)[UIColor colorWithWhite:0 alpha:1].CGColor, (id)[UIColor colorWithWhite:0 alpha:0].CGColor];
        CGGradientRef gone = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, NULL);
        CGContextDrawLinearGradient(context.CGContext, gone, CGPointMake(0, side * (wide ? 0.74 : 0.62)), CGPointMake(0, side), kCGGradientDrawsBeforeStartLocation);
        if (wide) {
            CGContextSetBlendMode(context.CGContext, kCGBlendModeDestinationIn);
            CGContextDrawLinearGradient(context.CGContext, gone, CGPointMake(side * (rtl ? 0.38 : 0.62), 0), CGPointMake(rtl ? 0 : side, 0),
                                        kCGGradientDrawsBeforeStartLocation | kCGGradientDrawsAfterEndLocation);
        }
        CGGradientRelease(gone);
        CGColorSpaceRelease(space);
    }];
    kept[key] = image;
    return image.CGImage;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _shade = (SGRHeroShade){kLeastShade, kLeastShade, kLeastShade};
    _cover = [UIImageView new];
    _cover.contentMode = UIViewContentModeScaleAspectFill;
    _cover.clipsToBounds = YES;
    [self addSubview:_cover];
    _dark = [CAGradientLayer layer];
    [_cover.layer addSublayer:_dark];
    _fade = [CALayer layer];
    _cover.layer.mask = _fade;
    _kind = [UIButton buttonWithType:UIButtonTypeCustom];
    _kind.isAccessibilityElement = NO;
    _kind.tintColor = SGRPrimary();
    [_kind setTitleColor:SGRPrimary() forState:UIControlStateNormal];
    [_kind addTarget:self action:@selector(showAll) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_kind];
    _title = heroLabel(self, SGRPrimary());
    _title.adjustsFontSizeToFitWidth = YES;
    _title.minimumScaleFactor = 0.55;
    _line = heroLabel(self, [UIColor colorWithWhite:1 alpha:0.85]);
    _tap = [UIButton buttonWithType:UIButtonTypeCustom];
    _tap.isAccessibilityElement = NO;
    [_tap addTarget:self action:@selector(playNow) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_tap];
    return self;
}

- (void)showAll {
    UIControl *control = SGRHomeTopPicksShowAll(NULL);
    if (control) SGRActivate(control);
}

- (BOOL)playNow {
    playOrPause(_link);
    return YES;
}

- (BOOL)openShelf {
    [self showAll];
    return YES;
}

// What is on the card besides opening it, for VoiceOver, which reads Spotify's button as one.
- (NSArray<UIAccessibilityCustomAction *> *)actions {
    NSMutableArray *actions = [NSMutableArray array];
    if (plays(_link)) [actions addObject:[[UIAccessibilityCustomAction alloc] initWithName:isPlaying(_link) ? SGL(@"Pause") : SGL(@"Play") target:self selector:@selector(playNow)]];
    if (_opens) [actions addObject:[[UIAccessibilityCustomAction alloc] initWithName:SGL(@"Show all") target:self selector:@selector(openShelf)]];
    return actions;
}

// Play and the shelf's name take a touch: the rest of the card is Spotify's button under it.
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha < 0.01) return nil;
    if (plays(_link) && CGRectContainsPoint(_playFrame, point)) return _tap;
    CGRect name = _kind.frame;
    name.origin.y -= 44 - name.size.height;
    name.size.height = 44;
    return _opens && CGRectContainsPoint(name, point) ? _kind : nil;
}

- (UIImageView *)coverView { return _cover; }

// Over the whole cover, or for a small one with no larger to come, in the middle of what the header and the text leave.
- (void)placePicture {
    CGSize all = _cover.bounds.size;
    CGFloat top = _lift + 8, room = (_wide ? all.height - 24 : _textTop - 16) - top;
    CGFloat side = floor(MIN(kSquareMost, MIN(room, all.width * 0.62)));
    BOOL small = _settled && _picture && side >= kSquareLeast
        && _picture.size.width * _picture.scale < all.width * (self.traitCollection.displayScale ?: 3) * kLeastSharp;
    UIImage *shown = small && _soft ? _soft : _picture;
    if (_cover.image != shown) {
        BOOL fades = self.window && _cover.image && !small != !_square.superview;
        if (fades) {
            CATransition *fade = [CATransition animation];
            fade.type = kCATransitionFade;
            fade.duration = SGRCrossfade;
            [self.layer addAnimation:fade forKey:@"picture"];
        }
        _cover.image = shown;
    }
    if (!small) {
        if (_square.superview) [_square removeFromSuperview];
        return;
    }
    if (!_square) {
        _square = [UIView new];
        _square.layer.shadowOpacity = 0.35;
        _square.layer.shadowRadius = 18;
        _square.layer.shadowOffset = CGSizeMake(0, 8);
        UIImageView *picture = [UIImageView new];
        picture.clipsToBounds = YES;
        picture.contentMode = UIViewContentModeScaleAspectFill;
        picture.layer.cornerCurve = kCACornerCurveContinuous;
        picture.layer.contentsRect = CGRectInset(CGRectMake(0, 0, 1, 1), 0.015, 0.015);   // as the cover's (HomeTopPicks.x)
        [_square addSubview:picture];
    }
    UIImageView *picture = _square.subviews.firstObject;
    if (picture.image != _picture) picture.image = _picture;
    if (_square.superview != self) [self insertSubview:_square aboveSubview:_cover];   // clear of the cover's fade
    CGRect frame = CGRectMake(round(CGRectGetMidX(_cover.frame) - side / 2), round(top + MAX(0, room - side) / 2), side, side);
    CGFloat radius = [_link hasPrefix:@"spotify:artist:"] ? side / 2 : 12;
    if (CGRectEqualToRect(_square.frame, frame) && picture.layer.cornerRadius == radius) return;
    _square.frame = frame;
    picture.frame = _square.bounds;
    picture.layer.cornerRadius = radius;
    _square.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:_square.bounds cornerRadius:radius].CGPath;
}

- (void)showCover:(UIImage *)image settled:(BOOL)settled {
    if (image == _picture && settled == _settled) return;
    BOOL other = image != _picture;
    _picture = image;
    _settled = settled;
    if (other) _soft = nil;
    [self placePicture];
    if (!other || !image) return;
    __weak SGRHomeHeroView *weakSelf = self;
    readLight(image, ^(SGRCoverLight *light) {
        SGRHomeHeroView *card = weakSelf;
        if (!card || card.picture != image) return;
        [card takeLight:light];
    });
}

- (void)takeLight:(SGRCoverLight *)light {
    _shade = (SGRHeroShade){MAX(light->shade.top, kLeastShade), MAX(light->shade.bottom, kLeastShade), light->shade.all};
    [self paintShade];
    _soft = light.soft;
    if (_settled) [self placePicture];
}

- (void)paintShade {
    CGFloat height = self.bounds.size.height;
    if (height < 1) return;
    CGFloat header = MIN(0.45, _lift / height);
    UIColor *clear = [UIColor colorWithWhite:0 alpha:0], *top = [UIColor colorWithWhite:0 alpha:_shade.top];
    // In a wide page no text stands on the cover's foot.
    UIColor *bottom = _wide ? clear : [UIColor colorWithWhite:0 alpha:_shade.bottom];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _dark.colors = @[(id)top.CGColor, (id)top.CGColor, (id)clear.CGColor, (id)clear.CGColor, (id)bottom.CGColor, (id)bottom.CGColor];
    _dark.locations = @[@0, @(header * 0.8), @(header + 0.12), @0.58, @0.76, @1];
    [CATransaction commit];
}

- (void)setKind:(NSString *)kind title:(NSString *)title line:(NSString *)line link:(NSString *)link {
    BOOL opens = SGRHomeTopPicksShowAll(NULL) != nil;
    if (opens != _opens || (kind != _name && ![kind isEqualToString:_name])) {
        _name = [kind copy];
        _opens = opens;
        _written = YES;
        [_kind setTitle:opens ? [kind stringByAppendingString:@"\u00a0"] : kind forState:UIControlStateNormal];
        // By side, not `chevron.forward`: the button is turned round to have it after the name (placeOver).
        BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
        UIImageSymbolConfiguration *size = [UIImageSymbolConfiguration configurationWithPointSize:11 weight:UIImageSymbolWeightBold];
        [_kind setImage:opens ? [UIImage systemImageNamed:rtl ? @"chevron.left" : @"chevron.right" withConfiguration:size] : nil forState:UIControlStateNormal];
    }
    if (title != _title.text && ![title isEqualToString:_title.text ?: @""]) {
        _title.text = title;
        _written = YES;
    }
    if (line != _line.text && ![line isEqualToString:_line.text ?: @""]) {
        _line.text = line;
        _written = YES;
    }
    if (link != _link && ![link isEqualToString:_link]) {
        _link = [link copy];
        _written = YES;
    }
}

- (void)placeOver:(UIView *)card shelf:(UIView *)shelf page:(UIScrollView *)page {
    CGRect across = [shelf convertRect:shelf.bounds toView:page];
    CGSize screen = page.bounds.size;
    // From the card's top at rest to the top of the page, and from the shelf's sides to the page's.
    CGFloat lift = MAX(0, [card convertPoint:CGPointZero toView:page].y + page.adjustedContentInset.top + page.frame.origin.y);
    CGFloat left = MAX(0, CGRectGetMinX(across)), right = MAX(0, screen.width - CGRectGetMaxX(across));
    CGRect frame = CGRectMake(-left, -lift, card.bounds.size.width + left + right, card.bounds.size.height + lift);
    BOOL rtl = SGRRightToLeft(self), wide = isWide(screen), moved = !CGRectEqualToRect(self.frame, frame);
    if (moved) self.frame = frame;
    CGRect all = self.bounds;
    UIEdgeInsets sides = SGRSideInsets(page);
    // Where the text begins and the cover ends in a wide page: the fold, or the middle.
    CGFloat coverEnd = all.size.width / 2, textStart = coverEnd + kTextGap;
    if (wide) {
        CGRect fold = SGFoldIn(page);
        if (fold.size.width > 0) {
            coverEnd = rtl ? all.size.width - CGRectGetMinX(fold) : CGRectGetMaxX(fold);
            textStart = coverEnd + kTextGap;
        }
    }
    CGRect covered = !wide ? all : CGRectMake(rtl ? all.size.width - coverEnd : 0, 0, coverEnd, all.size.height);
    if (moved || wide != _wide || !_fade.contents || !CGRectEqualToRect(_cover.frame, covered)) {
        _lift = lift;
        _wide = wide;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        _cover.frame = covered;
        _fade.frame = _dark.frame = _cover.bounds;
        _fade.contents = (__bridge id)fadeImage(wide, rtl);
        [CATransaction commit];
        [self paintShade];
    }
    // Most of a card's passes change nothing here, and the fonts and the words' sizes are most of what one costs.
    UIContentSizeCategory textSize = self.traitCollection.preferredContentSizeCategory;
    if (!moved && !_written && UIEdgeInsetsEqualToEdgeInsets(sides, _sides) && coverEnd == _coverEnd && [textSize isEqualToString:_textSize]) return;
    _written = NO;
    _sides = sides;
    _coverEnd = coverEnd;
    _textSize = textSize;
    UIFont *small = SGRFont(UIFontTextStyleFootnote, UIFontWeightSemibold, UIContentSizeCategoryExtraExtraLarge);
    UIFont *base = SGRFont(UIFontTextStyleLargeTitle, UIFontWeightHeavy, UIContentSizeCategoryExtraLarge);
    UIFont *large = [base fontWithSize:round(base.pointSize * (wide ? 1.5 : 1.2))];
    UIFont *line = SGRFont(UIFontTextStyleCallout, UIFontWeightRegular, UIContentSizeCategoryExtraExtraLarge);
    if (![_kind.titleLabel.font isEqual:small]) _kind.titleLabel.font = small;
    if (![_title.font isEqual:large]) _title.font = large;
    if (![_line.font isEqual:line]) _line.font = line;
    UISemanticContentAttribute after = rtl ? UISemanticContentAttributeForceLeftToRight : UISemanticContentAttributeForceRightToLeft;
    if (_kind.semanticContentAttribute != after) _kind.semanticContentAttribute = after;   // the chevron after the name

    // Leading to trailing first, turned round at the end.
    CGFloat leading = wide ? textStart : SGRSideMargin + (rtl ? sides.right : sides.left);
    CGFloat trailing = SGRSideMargin + (rtl ? sides.left : sides.right);
    // Not past the shelf's own side, where the card goes on under an iPhone Duo's clock: a touch there never reaches the card.
    CGFloat playX = all.size.width - MAX(trailing, rtl ? left : right) - kPlaySide;
    CGFloat room = MAX(0, (plays(_link) ? playX - kTextGap : playX + kPlaySide) - leading);
    CGFloat lineHeight = _line.text.length ? ceil(line.lineHeight) : 0, titleHeight = ceil(large.lineHeight), kindHeight = ceil(small.lineHeight);
    CGFloat block = lineHeight + titleHeight + kindHeight;
    // Beside the cover the block is in the middle of what is under the header.
    CGFloat foot = wide ? round(lift + (all.size.height - lift + block) / 2) : all.size.height - kTextBottom;
    CGFloat y = foot - lineHeight;
    [self place:_line at:CGRectMake(leading, y, room, lineHeight) rtl:rtl];
    y -= titleHeight;
    [self place:_title at:CGRectMake(leading, y, room, titleHeight) rtl:rtl];
    CGFloat name = MIN(room, ceil([_kind sizeThatFits:CGSizeMake(CGFLOAT_MAX, kindHeight)].width));
    [self place:_kind at:CGRectMake(leading, y - kindHeight, name, kindHeight) rtl:rtl];
    _textTop = y - kindHeight;
    [self placePicture];
    CGRect play = CGRectMake(playX, round((y + foot) / 2 - kPlaySide / 2), kPlaySide, kPlaySide);
    if (rtl) play.origin.x = all.size.width - CGRectGetMaxX(play);
    _playFrame = _tap.frame = play;
}

- (void)place:(UIView *)view at:(CGRect)frame rtl:(BOOL)rtl {
    if (rtl) frame.origin.x = self.bounds.size.width - CGRectGetMaxX(frame);
    if (!CGRectEqualToRect(view.frame, frame)) view.frame = frame;
}

@end

#pragma mark - the sharper picture

// Where the same picture may be larger, the largest first and `picture` itself last. An id of Spotify's is 40 characters, 16
// that say what and how large, then the picture's own. An album's 82c1 is the one it was sent as, of any size.
static NSArray<NSString *> *sizesOf(NSString *picture) {
    static NSDictionary<NSString *, NSArray<NSString *> *> *larger;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        larger = @{@"ab67616d": @[kOriginal, @"ab67616d0000b273"],   // an album
                   @"ab676161": @[@"ab6761610000e5eb"],              // an artist
                   @"ab67706c": @[@"ab67706c0000bebb", @"ab67706c0000da84"],   // the picture someone gave their playlist
                   @"ab67706f": @[@"ab67706f00000003"]};             // a playlist of Spotify's own
    });
    NSString *name = picture.lastPathComponent;
    NSMutableOrderedSet<NSString *> *sizes = [NSMutableOrderedSet orderedSet];
    if (name.length == 40) {
        NSString *start = [picture substringToIndex:picture.length - name.length];
        for (NSString *size in larger[[name substringToIndex:8]]) [sizes addObject:[start stringByAppendingFormat:@"%@%@", size, [name substringFromIndex:16]]];
    }
    [sizes addObject:[picture stringByReplacingOccurrencesOfString:@"//mosaic.scdn.co/300/" withString:@"//mosaic.scdn.co/640/"]];
    [sizes addObject:picture];
    return sizes.array;
}

// The four covers a playlist without a picture of its own is shown with, in reading order; nil for any other picture.
static NSArray<NSString *> *tilesOf(NSString *picture) {
    if (![picture hasPrefix:@"https://mosaic.scdn.co/"]) return nil;
    NSString *ids = [picture.lastPathComponent stringByReplacingOccurrencesOfString:@":" withString:@""];
    if (ids.length != 160) return nil;
    NSMutableArray<NSString *> *tiles = [NSMutableArray array];
    for (NSUInteger i = 0; i < 4; i++) [tiles addObject:[@"https://i.scdn.co/image/" stringByAppendingString:[ids substringWithRange:NSMakeRange(i * 40, 40)]]];
    return tiles;
}

static NSURLRequest *requestFor(NSString *address) {
    NSURL *url = [NSURL URLWithString:address];
    if (![url.scheme isEqualToString:@"https"]) return nil;
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:20];
    request.allowsConstrainedNetworkAccess = NO;
    // An original can be megabytes: over Wi-Fi only.
    if ([address containsString:kOriginal]) request.allowsExpensiveNetworkAccess = NO;
    return request;
}

// Decoded at no more than `pixels` a side.
static UIImage *decoded(NSData *bytes, CGFloat pixels) {
    CGImageSourceRef source = bytes.length ? CGImageSourceCreateWithData((__bridge CFDataRef)bytes, NULL) : NULL;
    if (!source) return nil;
    NSDictionary *how = @{(id)kCGImageSourceCreateThumbnailFromImageAlways: @YES, (id)kCGImageSourceCreateThumbnailWithTransform: @YES,
                          (id)kCGImageSourceShouldCacheImmediately: @YES, (id)kCGImageSourceThumbnailMaxPixelSize: @(pixels)};
    CGImageRef drawn = CGImageSourceCreateThumbnailAtIndex(source, 0, (__bridge CFDictionaryRef)how);
    CFRelease(source);
    UIImage *image = drawn ? [UIImage imageWithCGImage:drawn] : nil;
    CGImageRelease(drawn);
    return image;
}

// The first of `addresses` that is there. `done` runs on any thread, with nil for none.
static void load(NSArray<NSString *> *addresses, CGFloat pixels, void (^done)(UIImage *image)) {
    NSURLRequest *request = addresses.count ? requestFor(addresses.firstObject) : nil;
    if (!request) {
        done(nil);
        return;
    }
    [[NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        UIImage *image = decoded(data, pixels);
        if (image) done(image);
        else load([addresses subarrayWithRange:NSMakeRange(1, addresses.count - 1)], pixels, done);
    }] resume];
}

// The picture at `address` as large as it can be had. A mosaic is drawn of its four covers, since Spotify's has each at 320
// pixels at most, and is Spotify's when one of them is missing.
static void loadLargest(NSString *address, CGFloat pixels, void (^done)(UIImage *image)) {
    NSArray<NSString *> *tiles = tilesOf(address);
    if (!tiles) {
        load(sizesOf(address), pixels, done);
        return;
    }
    CGFloat side = round(pixels / 2);
    NSMutableDictionary<NSNumber *, UIImage *> *covers = [NSMutableDictionary dictionary];
    dispatch_group_t group = dispatch_group_create();
    [tiles enumerateObjectsUsingBlock:^(NSString *tile, NSUInteger i, BOOL *stop) {
        // 640 pixels are enough for half the page.
        NSMutableArray<NSString *> *sizes = [sizesOf(tile) mutableCopy];
        [sizes filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSString *one, id bindings) { return ![one containsString:kOriginal]; }]];
        dispatch_group_enter(group);
        load(sizes, side, ^(UIImage *image) {
            @synchronized (covers) { covers[@(i)] = image; }
            dispatch_group_leave(group);
        });
    }];
    dispatch_group_notify(group, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        if (covers.count < 4) {
            load(sizesOf(address), pixels, done);
            return;
        }
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
        format.scale = 1;
        format.opaque = YES;
        format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
        done([[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side * 2, side * 2) format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
            CGContextSetInterpolationQuality(context.CGContext, kCGInterpolationHigh);
            for (NSUInteger i = 0; i < 4; i++) [covers[@(i)] drawInRect:CGRectMake(i % 2 * side, i / 2 * side, side, side)];
        }]);
    });
}

static void askEmbed(NSString *link, void (^done)(NSString *picture)) {
    [[NSURLSession.sharedSession dataTaskWithRequest:requestFor([@"https://open.spotify.com/oembed?url=" stringByAppendingString:link])
                                   completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSDictionary *json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        NSString *picture = [json isKindOfClass:NSDictionary.class] ? json[@"thumbnail_url"] : nil;
        done([picture isKindOfClass:NSString.class] ? picture : nil);
    }] resume];
}

// The largest picture in what Spotify's server says of a playlist.
static NSString *playlistPicture(id json) {
    NSDictionary *attributes = [json isKindOfClass:NSDictionary.class] ? json[@"attributes"] : nil;
    NSArray *sizes = [attributes isKindOfClass:NSDictionary.class] ? attributes[@"pictureSize"] : nil;
    if (![sizes isKindOfClass:NSArray.class]) return nil;
    NSMutableDictionary<NSString *, NSString *> *byName = [NSMutableDictionary dictionary];
    for (NSDictionary *size in sizes) {
        if (![size isKindOfClass:NSDictionary.class]) continue;
        NSString *name = size[@"targetName"], *url = size[@"url"];
        if ([name isKindOfClass:NSString.class] && [url isKindOfClass:NSString.class]) byName[name] = url;
    }
    return byName[@"xlarge"] ?: byName[@"large"] ?: byName[@"default"] ?: byName.allValues.firstObject;
}

// The address of the item's picture. A playlist is asked of Spotify's server as the app asks, since the embed knows no
// private one.
static void askPicture(NSString *link, void (^done)(NSString *picture)) {
    if ([link isEqualToString:@"spotify:collection"] || [link hasPrefix:@"spotify:collection:tracks"] || [link hasSuffix:@":collection"]) {
        done(@"https://misc.scdn.co/liked-songs/liked-songs-640.png");
        return;
    }
    if (![link hasPrefix:@"spotify:playlist:"]) {
        askEmbed(link, done);
        return;
    }
    NSString *path = [NSString stringWithFormat:@"playlist/v2/playlist/%@?decorate=revision,attributes,length,owner&from=0&length=1", [link substringFromIndex:17]];
    SGSpotifyJSON(path, ^(id json, NSInteger status) {
        NSString *picture = playlistPicture(json);
        if (picture) done(picture);
        else askEmbed(link, done);
    });
}

static NSCache<NSString *, UIImage *> *sharpCovers(void) {
    static NSCache *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        cache = [NSCache new];
        // A cover across an iPhone's page is about 5.5 MB: eight of them, so one swiped back to is there at once.
        cache.countLimit = 8;
        cache.totalCostLimit = 46 * 1024 * 1024;
    });
    return cache;
}

void SGRHomeSharpCover(UIView *card, NSString *link, void (^done)(UIImage *cover)) {
    static char kSharpKey;
    UIImage *known = [sharpCovers() objectForKey:link];
    if (known) {
        done(known);
        return;
    }
    if (!plays(link) && ![link containsString:@":collection"]) {
        done(nil);
        return;
    }
    CGSize screen = card.window.bounds.size;
    CGFloat pixels = MAX(640, MIN(screen.width, screen.height) * (card.traitCollection.displayScale ?: 3));
    SGAsk(card, &kSharpKey, link, ^(void (^answer)(id, BOOL)) {
        // Spotify's own picture stays stretched over the page no longer than this.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, kSharpWait * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            if (![sharpCovers() objectForKey:link]) done(nil);
        });
        askPicture(link, ^(NSString *picture) {
            if (!picture) {
                answer(nil, NO);
                return;
            }
            loadLargest(picture, pixels, ^(UIImage *cover) { answer(cover, cover != nil); });
        });
    }, ^(SGAsked *asked) {
        UIImage *cover = asked.value;
        static NSUInteger logged;
        if (logged++ < 12) {
            SGLog(@"redesign home: the top cover of a %@ %@", [link componentsSeparatedByString:@":"].count > 1 ? [link componentsSeparatedByString:@":"][1] : @"?",
                  cover ? [NSString stringWithFormat:@"at %.0f pixels", cover.size.width * cover.scale] : @"has no larger picture");
        }
        if (cover) [sharpCovers() setObject:cover forKey:link cost:(NSUInteger)(CGImageGetBytesPerRow(cover.CGImage) * CGImageGetHeight(cover.CGImage))];
        done(cover);
    });
}
