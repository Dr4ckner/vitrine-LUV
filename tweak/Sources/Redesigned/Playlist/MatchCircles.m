#import "MatchCircles.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Settings/SGMotion.h"

// Measured on a cover (iPhone 15, 9.2.10, 2026-12-29), by its side: the circles' radius, and how far each center is from the
// cover's, right and up for the upper one, left and down for the other.
static const CGFloat kRadius = 0.183, kAway = 0.0894;
const CGFloat SGRMatchReach = kRadius + kAway;

// The side everything is laid out for; the view scales it to its own.
static const CGFloat kSide = 390;
static const NSTimeInterval kCycle = 5.5;
const NSTimeInterval SGRMatchMeeting = 1.35;
static const float kCycles = 8;
static NSString *const kHint = @"match.hint", *const kMeet = @"match.meet";
// The light around a circle, by its radius, and how strong it is at most.
static const CGFloat kLight = 1.9;
static const float kLit = 0.5;

#pragma mark - the colors

typedef struct { CGFloat r, g, b; } Tone;

static CGFloat apart(Tone a, Tone b) {
    return MAX(fabs(a.r - b.r), MAX(fabs(a.g - b.g), fabs(a.b - b.b)));
}

static UIColor *colorOf(Tone tone) {
    return [UIColor colorWithRed:tone.r green:tone.g blue:tone.b alpha:1];
}

@implementation SGRMatchColors

+ (instancetype)of:(UIImage *)cover {
    CGImageRef image = cover.CGImage;
    if (!image || cover.size.height < 1 || fabs(cover.size.width / cover.size.height - 1) > 0.02) return nil;
    enum { kGrid = 96 };
    static uint8_t pixels[kGrid * kGrid * 4];
    memset(pixels, 0, sizeof pixels);
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(pixels, kGrid, kGrid, 8, kGrid * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!context) return nil;
    CGContextDrawImage(context, CGRectMake(0, 0, kGrid, kGrid), image);
    CGContextRelease(context);
    // From the middle, in sides: right and down.
    Tone (^at)(CGFloat, CGFloat) = ^Tone(CGFloat x, CGFloat y) {
        int column = (int)MAX(0, MIN(kGrid - 1, (0.5 + x) * kGrid)), row = (int)MAX(0, MIN(kGrid - 1, (0.5 + y) * kGrid));
        const uint8_t *p = pixels + (row * kGrid + column) * 4;
        return (Tone){.r = p[0] / 255.0, .g = p[1] / 255.0, .b = p[2] / 255.0};
    };
    Tone ground = at(-0.46, -0.46), both = at(0, 0);
    Tone upper = at(kAway * 1.6, -kAway * 1.6), lower = at(-kAway * 1.6, kAway * 1.6);
    static const CGFloat kSame = 0.07, kOther = 0.12;
    for (int corner = 1; corner < 4; corner++) {
        if (apart(ground, at(corner & 1 ? 0.46 : -0.46, corner & 2 ? 0.46 : -0.46)) > kSame) return nil;
    }
    if (apart(upper, ground) < kOther || apart(lower, ground) < kOther || apart(upper, lower) < kOther) return nil;
    // Each circle just inside its edge and the ground just outside it, on the sides away from the other one.
    for (int step = 0; step < 5; step++) {
        CGFloat angle = -M_PI_4 + (step - 2) * M_PI_4, x = cos(angle), y = sin(angle);
        CGFloat in = kRadius * 0.86, out = kRadius * 1.14;
        if (apart(upper, at(kAway + in * x, -kAway + in * y)) > kSame || apart(ground, at(kAway + out * x, -kAway + out * y)) > kSame) return nil;
        if (apart(lower, at(-kAway - in * x, kAway - in * y)) > kSame || apart(ground, at(-kAway - out * x, kAway - out * y)) > kSame) return nil;
    }
    SGRMatchColors *colors = [self new];
    colors->_ground = colorOf(ground);
    colors->_upper = colorOf(upper);
    colors->_lower = colorOf(lower);
    colors->_both = colorOf(both);
    return colors;
}

@end

#pragma mark - the circles

// Where the circles are at a time of a movement: how far the upper one is from its place, right and down, the other's being
// the same the other way, how large both are and how strong their light is.
typedef struct { CGFloat x, y, scale, light; } Pose;
typedef Pose (*Movement)(CGFloat time);

// Turned around the middle by an angle, clockwise, and as far from it as `spread` says.
static Pose turned(CGFloat angle, CGFloat spread, CGFloat scale, CGFloat light) {
    CGFloat far = kAway * kSide * M_SQRT2 * spread, at = angle - M_PI_4;
    return (Pose){.x = far * cos(at) - kAway * kSide, .y = far * sin(at) + kAway * kSide, .scale = scale, .light = light};
}

// On the page: they sway around each other and light up, and are at rest for a moment between two times.
static Pose swaying(CGFloat time) {
    CGFloat up = pow(sin(M_PI * time), 2);
    return turned(0.3 * sin(2 * M_PI * time) * up, 1 - 0.16 * up, 1 + 0.045 * up, up);
}

// Where the circles that are about to meet were found.
static Pose sg_start;

// Once, on the way to the middle of the screen: once around each other, nearly one circle halfway.
static Pose meeting(CGFloat time) {
    CGFloat up = pow(sin(M_PI * time), 2), way = time * time * time * (time * (6 * time - 15) + 10);
    Pose pose = turned(2 * M_PI * way, 1 - 0.72 * up, 1 - 0.06 * up, way);
    CGFloat left = pow(1 - MIN(1, time / 0.4), 2) * (1 + 2 * MIN(1, time / 0.4));
    pose.x += sg_start.x * left;
    pose.y += sg_start.y * left;
    pose.scale += (sg_start.scale - 1) * left;
    pose.light += (1 - pose.light) * sg_start.light * left;
    return pose;
}

// Close enough together that what is between two is a straight line: no easing of its own, the movement has it.
enum { kSteps = 60 };

static CAKeyframeAnimation *moving(NSString *path, Movement movement, NSTimeInterval duration, float cycles, id (^value)(Pose pose)) {
    CAKeyframeAnimation *animation = [CAKeyframeAnimation animationWithKeyPath:path];
    animation.duration = duration;
    animation.repeatCount = cycles;
    NSMutableArray *values = [NSMutableArray arrayWithCapacity:kSteps + 1];
    for (int i = 0; i <= kSteps; i++) [values addObject:value(movement((CGFloat)i / kSteps))];
    animation.values = values;
    return animation;
}

@implementation SGRMatchCircles {
    CALayer *_stage, *_upper, *_lower, *_meet, *_both;   // _both, the upper circle again, is cut to the lower one by _meet
    NSArray<CAGradientLayer *> *_lights;                 // the upper one's, the lower one's
    BOOL _lit;
}

static CALayer *circle(CGPoint center) {
    CALayer *layer = [CALayer layer];
    layer.bounds = CGRectMake(0, 0, kRadius * kSide * 2, kRadius * kSide * 2);
    layer.position = center;
    layer.cornerRadius = kRadius * kSide;
    return layer;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    CGFloat away = kAway * kSide, middle = kSide / 2;
    CGPoint upper = CGPointMake(middle + away, middle - away), lower = CGPointMake(middle - away, middle + away);
    _stage = [CALayer layer];
    _stage.bounds = CGRectMake(0, 0, kSide, kSide);
    NSMutableArray<CAGradientLayer *> *lights = [NSMutableArray array];
    for (int i = 0; i < 2; i++) {
        CAGradientLayer *light = [CAGradientLayer layer];
        light.type = kCAGradientLayerRadial;
        light.startPoint = CGPointMake(0.5, 0.5);
        light.endPoint = CGPointMake(1, 1);
        light.bounds = CGRectMake(0, 0, kRadius * kSide * 2 * kLight, kRadius * kSide * 2 * kLight);
        light.position = i ? lower : upper;
        light.opacity = 0;
        [_stage addSublayer:light];
        [lights addObject:light];
    }
    _lights = lights;
    _lower = circle(lower);
    _upper = circle(upper);
    _meet = circle(lower);
    _meet.masksToBounds = YES;
    _both = circle([self bothAt:swaying(0)]);
    [_meet addSublayer:_both];
    for (CALayer *layer in @[_lower, _upper, _meet]) [_stage addSublayer:layer];
    [self.layer addSublayer:_stage];
    return self;
}

// The upper circle as the lower one's own layer sees it.
- (CGPoint)bothAt:(Pose)pose {
    CGFloat far = 2 * kAway * kSide, radius = kRadius * kSide;
    return CGPointMake(radius + (far + 2 * pose.x) / pose.scale, radius + (2 * pose.y - far) / pose.scale);
}

- (void)setColors:(SGRMatchColors *)colors {
    _colors = colors;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _upper.backgroundColor = colors.upper.CGColor;
    _lower.backgroundColor = colors.lower.CGColor;
    _both.backgroundColor = colors.both.CGColor;
    // The circle's own edge is at 1 / kLight of the way out; it is under it up to there.
    [_lights enumerateObjectsUsingBlock:^(CAGradientLayer *light, NSUInteger i, BOOL *stop) {
        UIColor *color = i ? colors.lower : colors.upper;
        light.colors = @[(id)color.CGColor, (id)[color colorWithAlphaComponent:0.9].CGColor, (id)[color colorWithAlphaComponent:0.28].CGColor, (id)[color colorWithAlphaComponent:0].CGColor];
        light.locations = @[@0, @(1 / kLight), @(1.35 / kLight), @1];
    }];
    [CATransaction commit];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _stage.position = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
    CGFloat scale = self.bounds.size.width / kSide;
    _stage.transform = CATransform3DMakeScale(scale, scale, 1);
    [CATransaction commit];
}

- (void)move:(Movement)movement for:(NSTimeInterval)duration times:(float)cycles as:(NSString *)key {
    NSValue *(^moved)(CGFloat, Pose) = ^NSValue *(CGFloat way, Pose pose) {
        return [NSValue valueWithCATransform3D:CATransform3DScale(CATransform3DMakeTranslation(way * pose.x, way * pose.y, 0), pose.scale, pose.scale, 1)];
    };
    CAKeyframeAnimation *upper = moving(@"transform", movement, duration, cycles, ^id(Pose pose) { return moved(1, pose); });
    CAKeyframeAnimation *lower = moving(@"transform", movement, duration, cycles, ^id(Pose pose) { return moved(-1, pose); });
    for (CALayer *layer in @[_upper, _lights[0]]) [layer addAnimation:upper forKey:key];
    for (CALayer *layer in @[_lower, _meet, _lights[1]]) [layer addAnimation:lower forKey:key];
    [_both addAnimation:moving(@"position", movement, duration, cycles, ^id(Pose pose) { return [NSValue valueWithCGPoint:[self bothAt:pose]]; }) forKey:key];
    // Lit for good, they stay so.
    if (_lit && movement != meeting) return;
    CAKeyframeAnimation *light = moving(@"opacity", movement, duration, cycles, ^id(Pose pose) { return @(kLit * pose.light); });
    for (CALayer *layer in _lights) [layer addAnimation:light forKey:[key stringByAppendingString:@".light"]];
}

- (void)hint {
    if (!self.window || SGRReduceMotion() || [_upper animationForKey:kHint]) return;
    [self move:swaying for:kCycle times:SGLowPowerStills() ? 1 : kCycles as:kHint];
}

- (Pose)seen {
    CALayer *upper = _upper.presentationLayer ?: _upper, *light = _lights[0].presentationLayer ?: _lights[0];
    CATransform3D transform = upper.transform;
    return (Pose){.x = transform.m41, .y = transform.m42, .scale = transform.m11, .light = light.opacity / kLit};
}

- (void)meetFrom:(SGRMatchCircles *)other {
    if (!self.window || SGRReduceMotion()) return;
    sg_start = other ? [other seen] : swaying(0);
    _lit = YES;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (CALayer *light in _lights) light.opacity = kLit;
    [CATransaction commit];
    [self move:meeting for:SGRMatchMeeting times:1 as:kMeet];
}

- (void)settle {
    NSArray<CALayer *> *circles = @[_upper, _lower, _meet, _both];
    _lit = NO;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (CALayer *layer in [circles arrayByAddingObjectsFromArray:_lights]) {
        CALayer *seen = layer.presentationLayer;
        NSMutableArray<NSString *> *paths = [NSMutableArray arrayWithObject:layer == _both ? @"position" : @"transform"];
        if (![circles containsObject:layer]) [paths addObject:@"opacity"];
        NSMutableArray *from = [NSMutableArray array];
        for (NSString *path in paths) [from addObject:[seen valueForKeyPath:path] ?: NSNull.null];
        [layer removeAllAnimations];
        if (paths.count > 1) layer.opacity = 0;
        [paths enumerateObjectsUsingBlock:^(NSString *path, NSUInteger i, BOOL *stop) {
            if (from[i] == NSNull.null) return;
            CABasicAnimation *home = [CABasicAnimation animationWithKeyPath:path];
            home.fromValue = from[i];
            home.duration = 0.4;
            home.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
            [layer addAnimation:home forKey:path];
        }];
    }
    [CATransaction commit];
}

- (void)rest {
    for (CALayer *layer in [@[_upper, _lower, _meet, _both] arrayByAddingObjectsFromArray:_lights]) [layer removeAllAnimations];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) [self rest];
}

@end

#pragma mark - on the cover

CGRect SGRMatchSquareIn(UIView *picture) {
    CGRect bounds = picture.bounds;
    CGFloat side = MAX(bounds.size.width, bounds.size.height);
    return CGRectMake(CGRectGetMidX(bounds) - side / 2, CGRectGetMidY(bounds) - side / 2, side, side);
}

@implementation SGRMatchCover

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _circles = [SGRMatchCircles new];
    [self addSubview:_circles];
    // UIKit posts it on main. What moved is taken away while Spotify is not in front, and what was asked to move then never does.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(hintSoon) name:UIApplicationDidBecomeActiveNotification object:nil];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _circles.frame = SGRMatchSquareIn(self);
}

// The page has come to the screen, for the first time or back from another.
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self hintSoon];
}

- (void)hintSoon {
    if (!self.window) return;
    __weak SGRMatchCover *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [weakSelf.circles hint]; });
}

@end
