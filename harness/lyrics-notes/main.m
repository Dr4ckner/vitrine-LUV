// Test branch only: the line meanings' sheet (-show sheet) and the Karaoke button's question (-show ask) in the language
// that -spotifyglass.language names, with the real tables of Core/Languages.
#import <UIKit/UIKit.h>
#import "Redesigned/Lyrics/SGRSingButton.h"
#import "Redesigned/Lyrics/MeaningSheet.h"
UIColor *SGRAccentColor(void) { return nil; }
void SGRHoldClear(UIView *view) {}
void SGRSetSheetPaintRoot(UIView *root) {}
BOOL SGRSetTemporaryAlphaGuard(UIView *view, BOOL (^guard)(void)) { return NO; }
BOOL SGRWatchLayout(UIView *view, void (^laidOut)(UIView *view)) { return NO; }
UIViewController *SGTopController(void) {
    UIWindowScene *scene = (UIWindowScene *)UIApplication.sharedApplication.connectedScenes.anyObject;
    UIViewController *top = scene.windows.firstObject.rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    return top;
}
void SGPresentAfterMenu(UIViewController *controller) { [SGTopController() presentViewController:controller animated:NO completion:nil]; }
@implementation SGLyricsMeaning
@end
static SGLyricsMeaning *meaning(SGLyricsMeaningAuthor author, NSString *body) {
    SGLyricsMeaning *made = [SGLyricsMeaning new];
    made.author = author; made.body = body; made.fragment = @"x"; made.url = @"https://genius.com/1";
    return made;
}
@interface SGHarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation SGHarnessDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = [UIColor colorWithRed:0.16 green:0.1 blue:0.22 alpha:1];
    SGRSingButton *button = [[SGRSingButton alloc] initWithFrame:CGRectMake(300, 120, 44, 44)];
    [root.view addSubview:button];
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    SGLyricsMeaningAuthor first = (SGLyricsMeaningAuthor)[defaults integerForKey:@"author"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if ([[defaults stringForKey:@"show"] isEqualToString:@"ask"]) { [button accessibilityActivate]; return; }
        SGRShowMeanings(@"Acendi um farol na beira do mar", @[meaning(first, @"O farol é a casa de infância, vista de longe por quem foi embora."),
                        meaning(SGLyricsMeaningByEditors, @"Outra leitura."), meaning(SGLyricsMeaningByCommunity, @"Mais uma.")]);
    });
    return YES;
}
@end
int main(int argc, char *argv[]) { @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(SGHarnessDelegate.class)); } }
