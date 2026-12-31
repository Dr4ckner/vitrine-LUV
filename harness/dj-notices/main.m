// Test branch only: the DJ's notices in the mod's own SGAlbumQueueNotice (cut out of AlbumQueueMenu.x by build.sh).
#import <UIKit/UIKit.h>
#import "Shared/AlbumQueue/AlbumQueue.h"
#import "Core/SGLanguage.h"

extern const char *const TABLE[];
static BOOL sg_english;
NSString *SGL(NSString *english) {
    for (const char *const *pair = TABLE; !sg_english && *pair; pair += 2) if (!strcmp(*pair, english.UTF8String)) return @(pair[1]);
    return english;
}
static UIVisualEffect *SGGlassEffect(void) {
    Class glass = NSClassFromString(@"UIGlassEffect");
    return glass ? ((id (*)(id, SEL, NSInteger))[glass methodForSelector:@selector(effectWithStyle:)])(glass, @selector(effectWithStyle:), 0)
                 : [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark];
}
static void SGShapeGlass(UIView *glass, CGFloat radius, BOOL capsule) {
    glass.layer.cornerRadius = capsule ? glass.bounds.size.height / 2 : radius;
    glass.clipsToBounds = YES;
}
#include "build/notice.inc"

@interface NoticesDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation NoticesDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = [UIColor colorWithRed:0.16 green:0.1 blue:0.22 alpha:1];
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    NSUserDefaults *arguments = NSUserDefaults.standardUserDefaults;
    sg_english = [arguments boolForKey:@"before"];
    NSArray<NSString *> *texts = @[@"Local playback isn't ready for the transition yet.", @"DJ's current segment isn't available yet.",
        @"DJ didn't load another segment. Try again.", @"DJ didn't pause before changing sets.", @"DJ did not start a new set. Please try again.",
        @"DJ isn't ready to accept a request right now.", @"DJ couldn't send the request. Please try again."];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        // All seven at once, each moved under the one before: sg_notice is let go so the next does not take its place.
        CGFloat y = 60;
        for (NSString *text in texts) {
            sg_notice = nil;
            NSString *title = text == texts[0] ? @"Next DJ Set unavailable" : @"Couldn't change DJ set";
            [SGAlbumQueueNotice showIn:self.window title:SGL(title) detail:SGL(text) symbol:@"exclamationmark.circle" persistent:YES];
            sg_notice.center = CGPointMake(CGRectGetMidX(self.window.bounds), y + CGRectGetHeight(sg_notice.bounds) / 2);
            y += CGRectGetHeight(sg_notice.bounds) + 14;
        }
        [@"shown" writeToFile:[arguments stringForKey:@"out"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
    return YES;
}
@end
int main(int argc, char *argv[]) { @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(NoticesDelegate.class)); } }
