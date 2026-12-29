// Test branch only: the alert of a failed translation, as SGRKaraokeView.m makes it, before (-before YES) and now.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"

extern BOOL sg_portuguese;   // check.m's: its SGL reads the table

@interface ErrorsDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation ErrorsDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    sg_portuguese = YES;
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = [UIColor colorWithRed:0.16 green:0.1 blue:0.22 alpha:1];
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    NSUserDefaults *arguments = NSUserDefaults.standardUserDefaults;
    NSString *error = @{
        @"download": @"Download English and Portuguese in Settings > Apps > Translate > Languages, then try again.",
        @"limit": @"Gemini's limit for this key is reached for now. Wait a moment, or switch to a lighter model in Vitrine settings > API keys.",
        @"reached": @"Gemini could not be reached.",
    }[[arguments stringForKey:@"show"]];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        NSString *message = [arguments boolForKey:@"before"] ? SGL(error) : SGLyricsErrorText(error);
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(SGLyricsErrorTitle(error)) message:message preferredStyle:UIAlertControllerStyleAlert];
        if ([error hasPrefix:@"Download "]) {
            [alert addAction:[UIAlertAction actionWithTitle:SGL(@"Cancel") style:UIAlertActionStyleCancel handler:nil]];
            [alert addAction:[UIAlertAction actionWithTitle:SGL(@"Open Settings") style:UIAlertActionStyleDefault handler:nil]];
        } else {
            [alert addAction:[UIAlertAction actionWithTitle:SGL(@"OK") style:UIAlertActionStyleCancel handler:nil]];
        }
        alert.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        [root presentViewController:alert animated:NO completion:^{
            [message writeToFile:[arguments stringForKey:@"out"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        }];
    });
    return YES;
}
@end
int main(int argc, char *argv[]) { @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(ErrorsDelegate.class)); } }
