// The page of a Match (Spotify's Blend, a playlist made for two): the two circles on its cover move, a tap on them opens
// Spotify's stories of the Match, and the first time a Match is opened they open by themselves. Without this they are only
// behind the ⋯, as this look draws the cover itself and Spotify's, which had them on it, is concealed (PlaylistHeader.x).
//
// A Match is a playlist whose format list type is "blend", what Spotify's own additions to its header ask for (9.2.10, read off
// the binary). Its stories have no address known to open them, so they are opened the way the user would: Spotify's ⋯ sheet is
// asked for, kept out of sight, and once it has its "stories" row's action (BEPresentStoryContextMenuAction, its title read for
// the row) the sheet goes and the action is run. If the row does not come, a tap shows the sheet, so the tap is never lost.
//
// Meanwhile the circles grow over the page, which is what the user sees of the wait.
#import "Core/SGCore.h"
#import "Core/SGLanguage.h"
#import "MatchCircles.h"
#import "Playlist.h"
#import "Redesigned/ContextMenu/SGRContextMenuRows.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Shared/Player/PlayerEvents.h"
#import "Shared/Player/SGAccount.h"
#import <objc/message.h>
#import <objc/runtime.h>

// The Matches whose stories have opened by themselves: account to playlists.
#define SGRKeyMatchOpened @"spotifyglass.redesign.match.opened"
static const NSUInteger kMostKept = 100;

// From the page being on screen to its stories opening by themselves.
static const NSTimeInterval kBeforeOpening = 1.2;
// How long Spotify has to put its sheet up, the sheet to have the row, and the stories to come up.
static const NSTimeInterval kSheetWait = 3, kRowWait = 3, kStoryWait = 5;
static const NSTimeInterval kGrow = 0.95, kSetOff = 0.05;

static char kMatchKey, kMoreKey, kListKey, kPictureKey;

@interface SGRMatch : NSObject <UIGestureRecognizerDelegate>
@property (nonatomic, weak) UIViewController *header;
@property (nonatomic, weak) UIView *page, *block;
@property (nonatomic, weak) UIImageView *picture;
@property (nonatomic, copy) NSString *name, *link;
@property (nonatomic, strong) SGRMatchCover *cover;
- (void)fit;
@end

@interface SGRMatchStage : UIView
- (instancetype)initOver:(SGRMatch *)match;
- (void)growToTitle;
- (void)wait;
- (void)fill;
- (void)leave;
@end

// One opening of the stories, from the tap to their being up.
@interface SGRMatchOpening : NSObject
@property (nonatomic, strong) SGRMatch *match;
@property (nonatomic) BOOL byItself, ran;
@property (nonatomic, strong) SGRMatchStage *stage;
@property (nonatomic) CFTimeInterval stagedAt;
@property (nonatomic, strong) UIViewController *sheet;
@property (nonatomic, strong) id action;
- (void)begin;
- (void)sheetUp;
- (void)hideOwn:(UIViewController *)sheet;
- (void)found;
- (void)storiesUp;
- (void)end;
@end

static SGRMatchOpening *sg_opening;

static void later(NSTimeInterval seconds, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

#pragma mark - opened once

static NSArray<NSString *> *openedFor(NSString *account) {
    NSDictionary *all = [NSUserDefaults.standardUserDefaults dictionaryForKey:SGRKeyMatchOpened];
    NSArray *links = all[account];
    return [links isKindOfClass:NSArray.class] ? links : @[];
}

static void noteOpened(NSString *link) {
    NSString *account = SGAccount();
    if (!account || !link.length) return;
    NSArray<NSString *> *links = openedFor(account);
    if ([links containsObject:link]) return;
    links = [links arrayByAddingObject:link];
    if (links.count > kMostKept) links = [links subarrayWithRange:NSMakeRange(links.count - kMostKept, kMostKept)];
    NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:[NSUserDefaults.standardUserDefaults dictionaryForKey:SGRKeyMatchOpened] ?: @{}];
    all[account] = links;
    SGPrefsWriteUnmemoized(^{ [NSUserDefaults.standardUserDefaults setObject:all forKey:SGRKeyMatchOpened]; });
}

#pragma mark - the page

@interface SGRMatchElement : UIView
@property (nonatomic, weak) SGRMatch *match;
@end

static void openStories(SGRMatch *match, BOOL byItself) {
    if (sg_opening || !match.page.window) return;
    sg_opening = [SGRMatchOpening new];
    sg_opening.match = match;
    sg_opening.byItself = byItself;
    [sg_opening begin];
}

// What VoiceOver finds in place of the circles.
@implementation SGRMatchElement
- (BOOL)accessibilityActivate {
    SGRMatch *match = self.match;
    if (!match) return NO;
    openStories(match, NO);
    return YES;
}
@end

@implementation SGRMatch {
    SGRMatchElement *_element;
    __weak UIImage *_read;
    BOOL _waiting, _tried;
}

- (void)takePicture {
    UIImage *image = self.picture.image;
    if (!image || image == _read) return;
    _read = image;
    SGRMatchColors *colors = [SGRMatchColors of:image];
    // Another picture than the two circles is left as it is; it is tapped all the same.
    if (!colors) {
        SGLog(@"redesign match: the cover is not Spotify's two circles");
        [self.cover removeFromSuperview];
        self.cover = nil;
        return;
    }
    if (!self.cover) self.cover = [[SGRMatchCover alloc] initWithFrame:self.picture.bounds];
    self.cover.backgroundColor = colors.ground;
    self.cover.circles.colors = colors;
    if (self.cover.superview != self.picture) [self.picture addSubview:self.cover];
}

// The circles on the page: what takes the tap.
- (CGRect)target {
    UIImageView *picture = self.picture;
    UIView *page = self.page;
    if (!picture.window || !page) return CGRectNull;
    CGRect square = SGRMatchSquareIn(picture);
    CGFloat reach = square.size.width * SGRMatchReach;
    CGRect circles = CGRectMake(CGRectGetMidX(square) - reach, CGRectGetMidY(square) - reach, reach * 2, reach * 2);
    return [picture convertRect:CGRectIntersection(circles, picture.bounds) toView:page];
}

- (BOOL)shown {
    UIView *hero = self.picture.superview;
    return hero && !hero.hidden && hero.alpha > 0.5;
}

- (void)fit {
    [self takePicture];
    UIView *page = self.page;
    if (!page) return;
    if (!_element) {
        _element = [SGRMatchElement new];
        _element.match = self;
        _element.userInteractionEnabled = NO;
        _element.isAccessibilityElement = YES;
        _element.accessibilityTraits = UIAccessibilityTraitButton;
        _element.accessibilityLabel = SGL(@"Show the Blend stories");
        [page insertSubview:_element atIndex:0];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped)];
        tap.cancelsTouchesInView = NO;
        tap.delegate = self;
        [page addGestureRecognizer:tap];
    }
    CGRect target = self.target;
    BOOL shown = !CGRectIsNull(target) && self.shown;
    if (_element.hidden == shown) _element.hidden = !shown;
    if (shown && !CGRectEqualToRect(_element.frame, target)) _element.frame = target;
    [self maybeOpen];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)tap shouldReceiveTouch:(UITouch *)touch {
    if (!self.shown || !CGRectContainsPoint(self.target, [touch locationInView:self.page])) return NO;
    // A song scrolled up over the circles, or a button.
    for (UIView *v = touch.view; v && v != self.page; v = v.superview) {
        if ([v isKindOfClass:UIControl.class] || [v isKindOfClass:UITableViewCell.class] || [v isKindOfClass:UICollectionViewCell.class]) return NO;
    }
    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)tap shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}

- (void)tapped {
    openStories(self, NO);
}

// Not over anything else of the user's: a page left, scrolled, or with something in front of it waits for its next opening.
- (BOOL)free {
    UIView *page = self.page;
    if (!page.window) return NO;
    if (self.header.presentedViewController || SGPlayerIsOpen() || UIAccessibilityIsVoiceOverRunning()) return NO;
    UIScrollView *list = (UIScrollView *)SGRFindByIdentifier(page, SGRPlaylistListIdentifier, &kListKey);
    return !list.isDragging && !list.isDecelerating && list.contentOffset.y + list.adjustedContentInset.top < 60;
}

- (void)maybeOpen {
    if (_waiting || _tried || !self.page.window || !self.picture.image) return;
    NSString *account = SGAccount();
    if (!account || !self.link.length) return;
    if ([openedFor(account) containsObject:self.link]) {
        _tried = YES;
        return;
    }
    _waiting = YES;
    __weak SGRMatch *weakSelf = self;
    later(kBeforeOpening, ^{
        SGRMatch *match = weakSelf;
        if (!match) return;
        match->_waiting = NO;
        // Spotify is not in front: asked again on the page's next pass.
        if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
        match->_tried = YES;   // once a page, however it goes
        if (match.free) openStories(match, YES);
    });
}

@end

void SGRMatchFit(UIViewController *header, UIView *block, UIImageView *picture, NSString *name, NSURL *link) {
    SGRMatch *match = objc_getAssociatedObject(header, &kMatchKey);
    if (!match) {
        if (!picture || ![SGRPlaylistFormatListType(header) isEqualToString:@"blend"]) return;
        match = [SGRMatch new];
        match.header = header;
        objc_setAssociatedObject(header, &kMatchKey, match, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SGLog(@"redesign match: the page of a Match");
    }
    match.page = SGRPlaylistPageOf(header.viewIfLoaded);
    match.block = block;
    match.name = name;
    match.link = [link isKindOfClass:NSURL.class] ? link.absoluteString : nil;
    if (match.picture != picture) {
        match.picture = picture;
        // A cover that comes in after the page was laid out.
        __weak SGRMatch *weakMatch = match;
        SGRObserveImage(picture, &kPictureKey, ^(UIImageView *view) { [weakMatch fit]; });
    }
    [match fit];
}

#pragma mark - what is seen of an opening

@implementation SGRMatchStage {
    SGRMatchCircles *_circles;
    UIView *_ground;
    UILabel *_name, *_line;
    CGRect _from;
}

- (instancetype)initOver:(SGRMatch *)match {
    UIWindow *window = match.page.window;
    if (!window || !(self = [super initWithFrame:window.bounds])) return nil;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.accessibilityViewIsModal = YES;
    SGRMatchColors *colors = match.cover.circles.colors;
    _ground = [[UIView alloc] initWithFrame:self.bounds];
    _ground.autoresizingMask = self.autoresizingMask;
    _ground.backgroundColor = colors.ground ?: SGRNeutralField();
    _ground.alpha = 0;
    [self addSubview:_ground];
    if (colors) {
        _from = [match.picture convertRect:SGRMatchSquareIn(match.picture) toView:self];
        _circles = [[SGRMatchCircles alloc] initWithFrame:_from];
        _circles.colors = colors;
        [self addSubview:_circles];
    }
    _name = [self labelled:match.name style:UIFontTextStyleTitle1 weight:UIFontWeightBold color:SGRPrimary()];
    _line = [self labelled:SGL(@"You made a Blend.") style:UIFontTextStyleTitle3 weight:UIFontWeightMedium color:SGRPageSecondary()];
    [window addSubview:self];
    return self;
}

- (UILabel *)labelled:(NSString *)text style:(UIFontTextStyle)style weight:(UIFontWeight)weight color:(UIColor *)color {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = SGRFont(style, weight, UIContentSizeCategoryAccessibilityMedium);
    label.textColor = color;
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 2;
    label.alpha = 0;
    [self addSubview:label];
    return label;
}

- (void)growToTitle {
    CGSize size = self.bounds.size;
    CGFloat side = MIN(size.width, size.height * 0.55) * 0.92 / (2 * SGRMatchReach);
    CGPoint middle = CGPointMake(size.width / 2, size.height * 0.4);
    CGFloat width = MIN(size.width - 48, 520), top = middle.y + side * SGRMatchReach + 20;
    for (UILabel *label in @[_name, _line]) {
        CGFloat height = ceil([label sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
        label.frame = CGRectMake((size.width - width) / 2, top, width, height);
        top += height + 6;
    }
    void (^place)(void) = ^{
        self->_circles.center = middle;
        if (self->_from.size.width > 0) self->_circles.transform = CGAffineTransformMakeScale(side / self->_from.size.width, side / self->_from.size.width);
    };
    if (SGRReduceMotion()) {
        place();
        _circles.alpha = 0;
        SGRAnimate(SGRMotionFade, ^{ self->_circles.alpha = self->_ground.alpha = self->_name.alpha = self->_line.alpha = 1; }, nil);
        return;
    }
    // Quick, or the page's own circles are seen under the ones that leave them.
    [UIView animateWithDuration:0.18 animations:^{ self->_ground.alpha = 1; }];
    [UIView animateWithDuration:kGrow delay:0 usingSpringWithDamping:0.68 initialSpringVelocity:0 options:0 animations:place completion:nil];
    for (UILabel *label in @[_name, _line]) {
        label.transform = CGAffineTransformMakeTranslation(0, 14);
        [UIView animateWithDuration:0.4 delay:label == _name ? 0.3 : 0.4 options:UIViewAnimationOptionCurveEaseOut animations:^{
            label.alpha = 1;
            label.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

// Alive while Spotify fetches the stories, however long it takes.
- (void)wait {
    [_circles hint];
}

// The circles over the whole screen, as the stories come up over them.
- (void)fill {
    if (SGRReduceMotion() || !_circles) return;
    [UIView animateWithDuration:0.55 delay:0 options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self->_name.alpha = self->_line.alpha = 0;
        self->_circles.transform = CGAffineTransformScale(self->_circles.transform, 5, 5);
    } completion:nil];
}

- (void)leave {
    self.userInteractionEnabled = NO;
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{ self.alpha = 0; }
                     completion:^(BOOL finished) { [self removeFromSuperview]; }];
}

// The wait is Spotify's to end; a tap gives the page back.
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (CACurrentMediaTime() - sg_opening.stagedAt > 1.5) [sg_opening end];
}

@end

#pragma mark - an opening

static BOOL isSheet(UIViewController *controller) {
    static Class sheet;
    if (!sheet) sheet = NSClassFromString(@"_TtC24ContextMenu_InternalImpl25ContextMenuViewController");
    return sheet && [controller isKindOfClass:sheet];
}

static UIViewController *sheetIn(UIViewController *controller) {
    if (isSheet(controller)) return controller;
    for (UIViewController *child in controller.childViewControllers) {
        UIViewController *sheet = sheetIn(child);
        if (sheet) return sheet;
    }
    return nil;
}

// Spotify's ⋯ sheet, or the container of its sheets, which gets one only as it appears.
static BOOL mayHoldSheet(UIViewController *presented) {
    if (sheetIn(presented)) return YES;
    Class container = SGRSwiftClass(@"NavigationUI_SheetImpl", @"ContainerViewController");
    return container && [presented isKindOfClass:container] && !presented.childViewControllers.count;
}

@implementation SGRMatchOpening {
    NSTimer *_rows;
    BOOL _up, _going;
}

- (UIView *)container {
    return self.sheet.presentationController.containerView;
}

- (void)hideSheet {
    self.container.alpha = 0;
    self.container.userInteractionEnabled = NO;
}

// While it is being read; once it is let go, or shown because it had no such row, `sheet` is no longer it.
- (void)hideOwn:(UIViewController *)sheet {
    if (self.sheet && !self.ran && sheetIn(self.sheet) == sheet) [self hideSheet];
}

- (void)putStage {
    if (self.stage) return;
    self.stage = [[SGRMatchStage alloc] initOver:self.match];
    self.stagedAt = CACurrentMediaTime();
    [self.stage growToTitle];
}

- (void)begin {
    UIView *more = SGRFindByIdentifier(self.match.block, @"Components.UI.ContextMenuButton*", &kMoreKey);
    if (!more) {
        SGLog(@"redesign match: no ⋯ to open the stories from");
        sg_opening = nil;
        return;
    }
    [self.match.cover.circles rest];
    // By themselves, nothing is shown before the stories are known to be there.
    if (!self.byItself) [self putStage];
    __weak SGRMatchOpening *weakSelf = self;
    // The circles set off first: Spotify builds its sheet on the main thread, and what was asked to move in the same turn
    // would wait for it.
    later(kSetOff, ^{ [weakSelf askForSheet:more]; });
}

- (void)askForSheet:(UIView *)more {
    if (sg_opening != self) return;
    // The mod's menu takes the sheet that follows a touch on the pinned ⋯: this one is not its.
    SGRPinnedMoreSpend();
    SGRActivate(more);
    __weak SGRMatchOpening *weakSelf = self;
    later(kSheetWait, ^{
        SGRMatchOpening *opening = weakSelf;
        if (opening && !opening.sheet && !opening.action) [opening fail:@"Spotify's ⋯ sheet did not come"];
    });
}

- (void)sheetUp {
    if (sg_opening != self) return;
    _up = YES;
    [self hideSheet];
    if (self.action) {
        [self found];
        return;
    }
    CFTimeInterval until = CACurrentMediaTime() + kRowWait;
    __weak SGRMatchOpening *weakSelf = self;
    // repeats: Spotify fills the sheet when its answer comes and tells nobody; ends with the row, the opening or after kRowWait
    // timer: exact (the user waits for it)
    _rows = [NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
        SGRMatchOpening *opening = weakSelf;
        if (!opening || sg_opening != opening || opening.action) {
            [timer invalidate];
            return;
        }
        [opening readRows];
        if (opening.action || CACurrentMediaTime() < until) return;
        [timer invalidate];
        [opening fail:@"the ⋯ sheet has no stories row"];
    }];
}

// Every row built, those below the sheet's edge too, so that each action is asked for its title.
- (void)readRows {
    [self hideSheet];
    UIView *root = sheetIn(self.sheet).viewIfLoaded;
    [root layoutIfNeeded];
    UITableView *table = root ? (UITableView *)SGFirstView(root, ^BOOL(UIView *v) { return [v isKindOfClass:UITableView.class]; }) : nil;
    [table layoutIfNeeded];
    for (NSInteger section = 0; section < table.numberOfSections; section++) {
        for (NSInteger row = 0; row < [table numberOfRowsInSection:section] && !self.action; row++) {
            SGRContextMenuReadRow(table, [NSIndexPath indexPathForRow:row inSection:section]);
        }
    }
}

// The action is known and, once the sheet is up, let run as Spotify runs it: with the sheet gone.
- (void)found {
    if (_going || !_up || !self.action || sg_opening != self) return;   // -sheetUp comes back here
    _going = YES;
    [_rows invalidate];
    [self putStage];
    __weak SGRMatchOpening *weakSelf = self;
    dispatch_block_t run = ^{
        SGRMatchOpening *opening = weakSelf;
        if (!opening) return;
        later(MAX(0, opening.stagedAt + kGrow - CACurrentMediaTime()), ^{ [weakSelf run]; });
    };
    UIViewController *from = self.sheet.presentingViewController;
    if (from) [from dismissViewControllerAnimated:NO completion:run];
    else run();
}

- (void)run {
    if (sg_opening != self || self.ran) return;
    self.ran = YES;
    [self.stage wait];
    SGLog(@"redesign match: the stories opened, %@", self.byItself ? @"by themselves" : @"from the cover");
    noteOpened(self.match.link);
    ((id (*)(id, SEL, id))objc_msgSend)(self.action, NSSelectorFromString(@"execute:"), nil);
    __weak SGRMatchOpening *weakSelf = self;
    later(kStoryWait, ^{ [weakSelf end]; });
}

- (void)storiesUp {
    [self end];
}

- (void)fail:(NSString *)why {
    if (sg_opening != self) return;
    SGLog(@"redesign match: %@", why);
    UIViewController *sheet = self.sheet;
    if (self.byItself) {
        [sheet.presentingViewController dismissViewControllerAnimated:NO completion:nil];
    } else {
        UIView *container = self.container;
        container.userInteractionEnabled = YES;
        SGRAnimate(SGRMotionFade, ^{ container.alpha = 1; }, nil);
    }
    self.sheet = nil;
    [self end];
}

- (void)end {
    if (sg_opening != self) return;
    [_rows invalidate];
    // Ended by a tap while the sheet was still being read.
    UIViewController *sheet = self.sheet;
    if (!_going && sheet.presentingViewController && !sheet.isBeingDismissed) [sheet.presentingViewController dismissViewControllerAnimated:NO completion:nil];
    [self.stage leave];
    [self.match.cover.circles hint];
    sg_opening = nil;
}

@end

%hook UIViewController
- (void)presentViewController:(UIViewController *)presented animated:(BOOL)animated completion:(void (^)(void))completion {
    SGRMatchOpening *opening = sg_opening;
    if (!opening) {
        %orig;
        return;
    }
    if (opening.ran) {
        [opening.stage fill];
        %orig(presented, animated, ^{
            if (completion) completion();
            [opening storiesUp];
        });
        return;
    }
    if (opening.sheet || !mayHoldSheet(presented)) {
        %orig;
        return;
    }
    opening.sheet = presented;
    %orig(presented, NO, ^{
        if (completion) completion();
        [opening sheetUp];
    });
    [opening hideSheet];
}
%end

// Its container is there from its first appearance call on, before a frame is drawn; right after the call that presents it, it
// may not be yet, and the sheet was seen over the grown circles (simulator, iOS 26.5, 2026-12-29).
%hook _TtC24ContextMenu_InternalImpl25ContextMenuViewController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    [sg_opening hideOwn:(UIViewController *)self];
}

- (void)viewDidLayoutSubviews {
    %orig;
    [sg_opening hideOwn:(UIViewController *)self];
}
%end

static void noteAction(id action) {
    SGRMatchOpening *opening = sg_opening;
    if (!opening || opening.action) return;
    opening.action = action;
    dispatch_async(dispatch_get_main_queue(), ^{ [opening found]; });
}

@interface SGRMatchStoryAction : NSObject
- (NSString *)title;
@end

%group SGRMatchStories
%hook SGRMatchStoryAction
- (NSString *)title {
    noteAction(self);
    return %orig;
}
%end
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    // Only the two who have the Match can open its stories, so this class alone has them.
    Class action = NSClassFromString(@"_TtC21Blend_BlendEntityImpl31BEPresentStoryContextMenuAction");
    if (action) { %init(SGRMatchStories, SGRMatchStoryAction = action); }
    SGRequireClasses(@[
        @"_TtC21Blend_BlendEntityImpl31BEPresentStoryContextMenuAction",
        @"_TtC24ContextMenu_InternalImpl25ContextMenuViewController",
    ]);
}
