// `match` on the launch line: the page of a Match, Spotify's ⋯ sheet with its stories row and the stories it opens, for
// Redesigned/Playlist/Match.x. The page opens at rest. Words with it:
//   still     the stories opened before, so nothing opens by itself: the circles alone
//   tap       the same, and the circles are tapped
//   norow     the same, but the sheet has no such row: the tap has to show the sheet
//   photo     a cover that is not the two circles, tapped
//   scrolled  the first time, with the list scrolled meanwhile: nothing opens
// With none of them it is the first time, and the stories open by themselves, once.
#import <UIKit/UIKit.h>
#import "Core/SGPrefs.h"
#import "Core/SGViewTree.h"
#import "Redesigned/Kit/SGRRestyle.h"

static BOOL word(NSString *word) { return [NSProcessInfo.processInfo.arguments containsObject:word]; }
static void check(BOOL ok, NSString *what) { NSLog(@"[harness] %@ %@", ok ? @"PASS" : @"WRONG", what); }
static void at(NSTimeInterval seconds, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

@interface _TtC24ContextMenu_InternalImpl25ContextMenuViewController : UIViewController
@property (nonatomic, strong) UITableView *table;
@end

static __weak UIViewController *sg_page;
static NSInteger sg_stories, sg_sheets;
static BOOL sg_underSheet, sg_seen;

@interface SGHStories : UIViewController @end
@implementation SGHStories
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.31 green:0.61 blue:0.96 alpha:1];
    UILabel *label = [[UILabel alloc] initWithFrame:self.view.bounds];
    label.text = @"Spotify's stories";
    label.textAlignment = NSTextAlignmentCenter;
    label.font = [UIFont boldSystemFontOfSize:28];
    [self.view addSubview:label];
}
@end

// Spotify's action behind the row (Blend_BlendEntityImpl).
@interface _TtC21Blend_BlendEntityImpl31BEPresentStoryContextMenuAction : NSObject @end
@implementation _TtC21Blend_BlendEntityImpl31BEPresentStoryContextMenuAction
- (NSString *)title { return @"View stories"; }
- (id)execute:(id)context {
    sg_stories++;
    sg_underSheet = sg_page.presentedViewController != nil;
    SGHStories *stories = [SGHStories new];
    stories.modalPresentationStyle = UIModalPresentationFullScreen;
    // Spotify asks its server first.
    at(0.4, ^{ [sg_page presentViewController:stories animated:YES completion:nil]; });
    return nil;
}
@end

// The sheet's rows, the stories' the last and past its edge; they come a moment after it.
@interface SGHSheet : NSObject <UITableViewDataSource>
@property (nonatomic) BOOL loaded;
@property (nonatomic, strong) NSArray *actions;
@end
@implementation SGHSheet
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section { return self.loaded ? 16 : 0; }
- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = UIColor.clearColor;
    cell.textLabel.textColor = UIColor.whiteColor;
    BOOL story = path.row == 15 && !word(@"norow");
    cell.textLabel.text = story ? [self.actions.firstObject title] : [NSString stringWithFormat:@"Row %ld", (long)path.row + 1];
    return cell;
}
- (void)opened {
    sg_sheets++;
    _TtC24ContextMenu_InternalImpl25ContextMenuViewController *menu = [_TtC24ContextMenu_InternalImpl25ContextMenuViewController new];
    [menu loadViewIfNeeded];
    self.loaded = NO;
    menu.table.dataSource = self;
    [sg_page presentViewController:menu animated:YES completion:nil];
    at(0.5, ^{
        self.loaded = YES;
        [menu.table reloadData];
    });
}
@end

static UIView *named(NSString *name) {
    return SGFirstView(sg_page.view, ^BOOL(UIView *v) { return [NSStringFromClass(v.class) isEqualToString:name]; });
}

static UIView *stage(void) {
    return SGFirstView(sg_page.view.window, ^BOOL(UIView *v) { return [NSStringFromClass(v.class) isEqualToString:@"SGRMatchStage"]; });
}

static BOOL tapped(void) { return word(@"tap") || word(@"norow") || word(@"photo"); }

// Before the page's first pass, which asks whether this Match was opened before.
__attribute__((constructor(101))) static void opened(void) {
    if (!word(@"match")) return;
    BOOL before = tapped() || word(@"still");
    [NSUserDefaults.standardUserDefaults setObject:before ? @{@"harness": @[@"spotify:playlist:harness"]} : @{} forKey:@"spotifyglass.redesign.match.opened"];
}

// Whether Spotify's sheet was ever on screen while the circles were grown over the page.
static void watchSheet(CFTimeInterval until) {
    UIViewController *up = sg_page.presentedViewController;
    if (stage() && [NSStringFromClass(up.class) containsString:@"ContextMenu"] && up.viewIfLoaded.window && up.presentationController.containerView.alpha > 0) sg_seen = YES;
    if (CACurrentMediaTime() < until) at(0.02, ^{ watchSheet(until); });
}

static CALayer *upperCircle(void) { return named(@"SGRMatchCircles").layer.sublayers.firstObject.sublayers[5]; }

// Runs the block once the test holds, or after that many looks 0.1 s apart, which the block's own checks then report. Looks
// and not seconds: a simulator that stops for ten of them has not given the page any.
static void when(BOOL (^holds)(void), NSInteger looks, dispatch_block_t block) {
    if (looks <= 0 || holds()) return block();
    at(0.1, ^{ when(holds, looks - 1, block); });
}

static BOOL moving(void) { return upperCircle().animationKeys.count || UIAccessibilityIsReduceMotionEnabled(); }

static void play(UIViewController *page, UIView *block, UIScrollView *list) {
    // The page's pass once it is on screen.
    [block.superview setNeedsLayout];
    static SGHSheet *sheet;
    sheet = [SGHSheet new];
    sheet.actions = @[[_TtC21Blend_BlendEntityImpl31BEPresentStoryContextMenuAction new]];
    UIControl *more = (UIControl *)SGRFindByIdentifier(block, @"Components.UI.ContextMenuButton*", NULL);
    [more addTarget:sheet action:@selector(opened) forControlEvents:UIControlEventTouchUpInside];

    BOOL tap = tapped();
    // The mock's page starts before its header is where it ends up.
    if (word(@"scrolled")) at(0.8, ^{ list.contentOffset = CGPointMake(0, 200); });

    watchSheet(CACurrentMediaTime() + 30);

    // The first time, before the stories come up by themselves.
    // Opening by themselves puts the circles at rest, so only the other cases wait for them to move.
    BOOL moves = !word(@"photo") && (tap || word(@"still") || word(@"scrolled"));
    dispatch_block_t look = ^{
        UIView *circles = named(@"SGRMatchCircles"), *element = named(@"SGRMatchElement");
        check((circles != nil) == !word(@"photo"), circles ? @"the circles are drawn" : @"the cover is left as it is");
        check(element && !element.hidden && element.frame.size.width > 100 && element.accessibilityLabel.length, [NSString stringWithFormat:@"what VoiceOver finds is at %@", NSStringFromCGRect(element.frame)]);
        if (circles) NSLog(@"[harness] the circles' square is %@ in the window", NSStringFromCGRect([circles convertRect:circles.bounds toView:nil]));
        if (moves) check(moving(), @"the circles move");
        if (!tap) return;
        // The tap's own recognizer, let through by its delegate or not where the finger would land.
        UITapGestureRecognizer *recognizer = nil;
        for (UIGestureRecognizer *each in page.view.gestureRecognizers) {
            if ([NSStringFromClass([each.delegate class]) isEqualToString:@"SGRMatch"]) recognizer = (UITapGestureRecognizer *)each;
        }
        check(recognizer != nil, @"the page has the tap");
        UIView *hit = [page.view hitTest:CGPointMake(CGRectGetMidX(element.frame), CGRectGetMidY(element.frame)) withEvent:nil];
        BOOL inPage = [hit isDescendantOfView:page.view], control = NO;
        for (UIView *v = hit; v && v != page.view; v = v.superview) control = control || [v isKindOfClass:UIControl.class] || [v isKindOfClass:UICollectionViewCell.class];
        check(inPage && !control, [NSString stringWithFormat:@"a finger on the circles lands on %@", NSStringFromClass(hit.class)]);
        [element accessibilityActivate];
        check((stage() != nil), @"the circles grow at once");
    };
    dispatch_block_t result = ^{
        UIViewController *up = page.presentedViewController;
        if (word(@"norow")) {
            check(sg_stories == 0 && [NSStringFromClass(up.class) containsString:@"ContextMenu"], @"with no row for the stories, Spotify's sheet is up");
            check(up.presentationController.containerView.alpha == 1 && up.presentationController.containerView.userInteractionEnabled, @"and it can be seen and used");
        } else if (word(@"still") || word(@"scrolled")) {
            check(sg_stories == 0 && sg_sheets == 0 && !up, @"nothing opened by itself");
        } else {
            check(sg_stories == 1 && [up isKindOfClass:SGHStories.class], [NSString stringWithFormat:@"the stories opened %ld times, %@ is up", (long)sg_stories, NSStringFromClass(up.class)]);
            check(!sg_underSheet, @"once Spotify's sheet had gone");
        }
        // With no such row the sheet is shown as the circles go.
        if (!word(@"norow")) check(!sg_seen, @"Spotify's sheet was not seen");
        check(stage() == nil, @"the grown circles are gone");
        if (word(@"still") || word(@"scrolled") || word(@"norow")) {
            NSLog(@"[harness] done");
            return;
        }
        NSLog(@"[harness] stories");
        [page dismissViewControllerAnimated:YES completion:nil];
        at(4, ^{ when(^BOOL { return word(@"photo") || moving(); }, 30, ^{
            check(sg_stories == 1 && !page.presentedViewController, @"back on the page, they do not open again");
            if (!word(@"photo")) check(upperCircle().animationKeys.count > 0, @"and the circles move again");
            NSLog(@"[harness] done");
        }); });
    };
    at(tap || word(@"still") ? 2 : 1, ^{
        when(^BOOL { return !moves || moving(); }, 50, ^{
            look();
            // Where nothing is to open, it is given the time to.
            if (word(@"still") || word(@"scrolled") || word(@"norow")) at(7, result);
            else when(^BOOL { return [page.presentedViewController isKindOfClass:SGHStories.class] && !stage(); }, 100, ^{ at(0.5, result); });
        });
    });
}

// From when the app is in front: a slow simulator takes seconds to bring it there, which the times above are not for.
void SGHMatchScript(UIViewController *page, UIView *block, UIScrollView *list) {
    sg_page = page;
    __block id token = [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        [NSNotificationCenter.defaultCenter removeObserver:token];
        token = nil;
        play(page, block, list);
    }];
}
