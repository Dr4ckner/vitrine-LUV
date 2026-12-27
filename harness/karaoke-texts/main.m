// Test branch only: what Karaoke says of its state (Sing.x's own detailOf), as an alert (-show <name>) in the language that
// -spotifyglass.language names, and every such text written to the file -out names.
#include "build/Sing.m"

static NSString *said(NSString *name) {
    sg_refused = nil;
    sg_stopped = nil;
    sg_neuralFailed = nil;
    sg_resting = NO;
    if ([name isEqualToString:@"airplay"]) sg_refused = kOverAirPlay;
    if ([name isEqualToString:@"elsewhere"]) sg_refused = kElsewhere;
    if ([name isEqualToString:@"podcast"]) sg_refused = kNotASong;
    if (sg_refused) return detailOf(SGSingStateFailed);
    if ([name isEqualToString:@"stage"]) return SGStageStatusDetail();
    if ([name isEqualToString:@"resting"]) sg_resting = YES;
    NSDictionary<NSString *, NSNumber *> *states = @{@"nomodel": @(SGSingStateNoModel), @"downloading": @(SGSingStateDownloading), @"resting": @(SGSingStateWaiting),
        @"ready": @(SGSingStateWaiting), @"preparing": @(SGSingStatePreparing), @"ahead": @(SGSingStateBuffering), @"singing": @(SGSingStateSinging),
        @"slow": @(SGSingStateBehind), @"hot": @(SGSingStateHot), @"failed": @(SGSingStateFailed)};
    return detailOf(states[name].integerValue);
}

@interface TextsDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation TextsDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = [UIColor colorWithRed:0.16 green:0.1 blue:0.22 alpha:1];
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSMutableString *all = [NSMutableString string];
    for (NSString *name in @[@"airplay", @"elsewhere", @"podcast", @"nomodel", @"stage", @"downloading", @"resting", @"ready", @"preparing", @"ahead", @"singing",
                             @"slow", @"hot", @"failed"]) [all appendFormat:@"%@: %@\n", name, said(name)];
    [all writeToFile:[defaults stringForKey:@"out"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        NSString *name = [defaults stringForKey:@"show"];
        // As SGSingCard.m's explainState.
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL([name isEqualToString:@"stage"] ? @"Stage" : @"Karaoke") message:said(name)
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:SGL(@"OK") style:UIAlertActionStyleCancel handler:nil]];
        alert.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        [root presentViewController:alert animated:NO completion:nil];
    });
    return YES;
}
@end
int main(int argc, char *argv[]) { @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(TextsDelegate.class)); } }
