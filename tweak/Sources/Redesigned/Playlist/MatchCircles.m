#import "MatchCircles.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Settings/SGMotion.h"

// Measured on a cover (iPhone 15, 9.2.10, 2026-12-29), by its side: the circles' radius, and how far each center is from the
// cover's, right and up for the upper one, left and down for the other.
static const CGFloat kRadius = 0.183, kAway = 0.0894;
const CGFloat SGRMatchReach = kRadius + kAway;

// The side everything is laid out for; the view scales it to its own.
static const CGFloat kSide = 390;
static const NSTimeInterval kCycle = 4.5;
static const float kCycles = 10;
static NSString *const kHint = @"match.hint";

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

// Where the circles are at a time of the cycle: the upper one's place, the other's being the same the other way, and how
// large both are.
typedef struct { CGFloat time, x, y, scale; } Pose;
static const Pose kPoses[] = {
    {.time = 0, .x = 0, .y = 0, .scale = 1},        {.time = 0.07, .x = -13, .y = 12, .scale = 0.97}, {.time = 0.15, .x = 6, .y = -5, .scale = 1.04},
    {.time = 0.23, .x = -2, .y = 2, .scale = 1},    {.time = 0.34, .x = 0, .y = 0, .scale = 1},       {.time = 0.67, .x = 3, .y = -2, .scale = 1.01},
    {.time = 1, .x = 0, .y = 0, .scale = 1},
};
enum { kPoseCount = sizeof kPoses / sizeof *kPoses };

static CAKeyframeAnimation *keyframes(NSString *path, float cycles) {
    CAKeyframeAnimation *animation = [CAKeyframeAnimation animationWithKeyPath:path];
    animation.duration = kCycle;
    animation.repeatCount = cycles;
    return animation;
}

static CAKeyframeAnimation *posed(NSString *path, float cycles, id (^value)(Pose pose)) {
    CAKeyframeAnimation *animation = keyframes(path, cycles);
    NSMutableArray *values = [NSMutableArray array], *times = [NSMutableArray array], *timings = [NSMutableArray array];
    for (int i = 0; i < kPoseCount; i++) {
        [values addObject:value(kPoses[i])];
        [times addObject:@(kPoses[i].time)];
        if (i) [timings addObject:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut]];
    }
    animation.values = values;
    animation.keyTimes = times;
    animation.timingFunctions = timings;
    return animation;
}

@implementation SGRMatchCircles {
    CALayer *_stage, *_upper, *_lower, *_meet, *_both;   // _both, the upper circle again, is cut to the lower one by _meet
    NSArray<CALayer *> *_rings;                          // two around the upper one, two around the lower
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
    NSMutableArray<CALayer *> *rings = [NSMutableArray array];
    for (int i = 0; i < 4; i++) {
        CALayer *ring = circle(i < 2 ? upper : lower);
        ring.borderWidth = 2;
        ring.opacity = 0;
        [_stage addSublayer:ring];
        [rings addObject:ring];
    }
    _rings = rings;
    _lower = circle(lower);
    _upper = circle(upper);
    _meet = circle(lower);
    _meet.masksToBounds = YES;
    _both = circle([self bothAt:kPoses[0]]);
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
    [_rings enumerateObjectsUsingBlock:^(CALayer *ring, NSUInteger i, BOOL *stop) { ring.borderColor = (i < 2 ? colors.upper : colors.lower).CGColor; }];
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

- (void)hint {
    if (!self.window || SGRReduceMotion() || [_upper animationForKey:kHint]) return;
    float cycles = SGLowPowerStills() ? 1 : kCycles;
    NSValue *(^moved)(CGFloat, Pose) = ^NSValue *(CGFloat way, Pose pose) {
        return [NSValue valueWithCATransform3D:CATransform3DScale(CATransform3DMakeTranslation(way * pose.x, way * pose.y, 0), pose.scale, pose.scale, 1)];
    };
    [_upper addAnimation:posed(@"transform", cycles, ^id(Pose pose) { return moved(1, pose); }) forKey:kHint];
    for (CALayer *layer in @[_lower, _meet]) [layer addAnimation:posed(@"transform", cycles, ^id(Pose pose) { return moved(-1, pose); }) forKey:kHint];
    [_both addAnimation:posed(@"position", cycles, ^id(Pose pose) { return [NSValue valueWithCGPoint:[self bothAt:pose]]; }) forKey:kHint];
    [_rings enumerateObjectsUsingBlock:^(CALayer *ring, NSUInteger i, BOOL *stop) {
        CGFloat late = i % 2 ? 0.062 : 0;
        NSArray<NSNumber *> *times = @[@0, @(0.12 + late), @(0.13 + late), @(0.38 + late), @1];
        CAKeyframeAnimation *fade = keyframes(@"opacity", cycles), *grow = keyframes(@"transform.scale", cycles);
        fade.values = @[@0, @0, @0.75, @0, @0];
        grow.values = @[@1, @1, @1, @1.42, @1.42];
        CAMediaTimingFunction *even = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
        CAMediaTimingFunction *out = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        for (CAKeyframeAnimation *animation in @[fade, grow]) {
            animation.keyTimes = times;
            animation.timingFunctions = @[even, even, out, even];
            [ring addAnimation:animation forKey:[kHint stringByAppendingString:animation.keyPath ?: @""]];
        }
    }];
}

- (void)rest {
    for (CALayer *layer in [@[_upper, _lower, _meet, _both] arrayByAddingObjectsFromArray:_rings]) [layer removeAllAnimations];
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
