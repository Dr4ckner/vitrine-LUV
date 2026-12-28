// Test branch only: a real download that fails (-show space, refused or wrong), told as the Karaoke card tells it, in the
// language that -spotifyglass.language names. The reason is also written to the file -out names.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/ModelDownload/SGModelStore.h"

@interface TextsDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation TextsDelegate {
    SGModelStore *_store;
    BOOL _told;
}
- (void)tell {
    if (_told || _store.downloading || !_store.error) return;
    _told = YES;
    // As SGModelPicker.m's modelTapped and SGSingModelPicker.m's downloadMessageAfter:.
    NSString *failure = [NSString stringWithFormat:SGL(@"The last try failed: %@\n\n"), _store.error];
    NSString *message = [NSString stringWithFormat:SGL(@"%@%@%@ from Hugging Face. It waits for Wi-Fi unless you let it use cellular. It stays on this iPhone, and no audio leaves it."), failure, @"", @"210 MB"];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGL(@"Karaoke's voice model") message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:SGL(@"Download") style:UIAlertActionStyleDefault handler:nil]];
    alert.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self.window.rootViewController presentViewController:alert animated:NO completion:^{
        [self->_store.error writeToFile:[NSUserDefaults.standardUserDefaults stringForKey:@"out"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }];
}
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = [UIColor colorWithRed:0.16 green:0.1 blue:0.22 alpha:1];
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    NSString *show = [NSUserDefaults.standardUserDefaults stringForKey:@"show"];
    static SGModelFile file;
    file = (SGModelFile){.path = @"weights.bin", .size = [show isEqualToString:@"space"] ? 1ll << 50 : 4096, .sha256 = "0"};
    static SGModelFiles model;
    model = (SGModelFiles){.folder = [show isEqualToString:@"refused"] ? @"none" : @"m", .staging = @"download-m", .pausedKey = @"spotifyglass.harness.paused", .files = &file, .count = 1};
    _store = [[SGModelStore alloc] initWithModels:&model count:1 repo:@"http://127.0.0.1:8123/" folder:@"Texts" key:@"spotifyglass.harness.model"];
    _store.notification = @"harness";
    _store.tag = @"texts";
    _store.owner = @"Karaoke";
    _store.noun = @"the voice model";
    // Spotify has it; a new app does not yet.
    [NSFileManager.defaultManager createDirectoryAtURL:_store.folder.URLByDeletingLastPathComponent.URLByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(tell) name:@"harness" object:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [self->_store downloadOverCellular]; });
    return YES;
}
@end
int main(int argc, char *argv[]) { @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(TextsDelegate.class)); } }
