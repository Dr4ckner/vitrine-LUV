#import "LyricsCards.h"
#import "ShownWatch.h"

static char kContext;

@implementation SGRShownWatch {
    NSArray<CALayer *> *_layers;
    void (^_changed)(void);
}

- (instancetype)initWithView:(UIView *)view changed:(void (^)(void))changed {
    if (!(self = [super init])) return nil;
    _view = view;
    _changed = [changed copy];
    NSMutableArray<CALayer *> *layers = [NSMutableArray array];
    for (UIView *each = view; each && ![each isKindOfClass:UIWindow.class]; each = each.superview) [layers addObject:each.layer];
    _layers = layers;
    for (CALayer *layer in layers) {
        for (NSString *path in @[@"opacity", @"hidden"]) [layer addObserver:self forKeyPath:path options:0 context:&kContext];
    }
    return self;
}

- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey, id> *)change context:(void *)context {
    if (context == &kContext) dispatch_async(dispatch_get_main_queue(), _changed);
}

- (void)dealloc {
    for (CALayer *layer in _layers) {
        for (NSString *path in @[@"opacity", @"hidden"]) [layer removeObserver:self forKeyPath:path context:&kContext];
    }
}

@end

UIColor *SGRColorSeen(UIView *view, CGPoint part) {
    UIWindow *window = view.window;
    if (!window) return nil;
    CGRect own = view.bounds, all = window.bounds;
    CGPoint at = [view convertPoint:CGPointMake(CGRectGetMinX(own) + own.size.width * part.x, CGRectGetMinY(own) + own.size.height * part.y) toView:window];
    if (!CGRectContainsPoint(all, at)) return nil;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    format.opaque = YES;
    format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
    __block BOOL drawn = NO;
    UIImage *dot = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(1, 1) format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        drawn = [window drawViewHierarchyInRect:CGRectMake(-at.x, -at.y, all.size.width, all.size.height) afterScreenUpdates:NO];
    }];
    return drawn ? SGRCardColorOf(dot) : nil;
}
