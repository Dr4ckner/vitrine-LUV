// The lyrics share pages in a small app of their own for the simulator, on lines made up here.
// Launched with "editor" it goes on to the second page; with "opcoes" it also moves that page's controls, taps Copy
// and writes what reached the pasteboard to Documents/copiada.png.
#import "Redesigned/Lyrics/LyricsShare.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Settings/SGPageStyle.h"

// The mod's own Portuguese, so the pictures show the words the phone will.
extern const char *const SGLanguage_pt_BR[];
NSString *SGL(NSString *english) {
    for (const char *const *pair = SGLanguage_pt_BR; pair[0]; pair += 2) {
        if (!strcmp(pair[0], english.UTF8String)) return @(pair[1]);
    }
    return english;
}

// What the picker takes from the rest of the mod; nothing here opens it.
const CGFloat SGRRadiusThumb = 6;
UIColor *SGRPrimary(void) { return UIColor.whiteColor; }
UIColor *SGRSecondary(void) { return [UIColor colorWithWhite:1 alpha:0.65]; }
UIColor *SGRTertiary(void) { return [UIColor colorWithWhite:1 alpha:0.4]; }
UIColor *SGRAccent(void) { return UIColor.greenColor; }
UIColor *SGRNeutralField(void) { return UIColor.blackColor; }
BOOL SGRedesignAvailable(void) { return YES; }
CGFloat SGRSheetCornerRadius(void) { return 0; }
void SGPresentDark(UIViewController *controller) { controller.overrideUserInterfaceStyle = UIUserInterfaceStyleDark; }
static UIViewController *root;
void SGPresentAfterMenu(UIViewController *controller) { [root presentViewController:controller animated:NO completion:nil]; }
void SGShareFile(NSURL *file, UIActivityViewControllerCompletionWithItemsHandler done) {}
void SGShowNotice(UIViewController *owner, NSString *title, NSString *message) {}
UITableViewCell *SGDequeueCell(UITableView *table, NSString *identifier) { return nil; }
void SGCheckCell(UITableViewCell *cell, BOOL checked, UIColor *color) {}
void SGLogWrite(NSString *message) {}
static NSString *const kSong = @"spotify:track:teste";
UIImage *SGRNowPlayingArtwork(NSString **trackURI, NSString **identity) {
    if (trackURI) *trackURI = kSong;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(300, 300)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [[UIColor colorWithRed:0.72 green:0.56 blue:0.42 alpha:1] setFill];
        [context fillRect:CGRectMake(0, 0, 300, 300)];
        [[UIColor colorWithRed:0.25 green:0.18 blue:0.15 alpha:1] setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(80, 90, 140, 140)] fill];
    }];
}
SPTPlayerState *SGPlayerState(void) { return nil; }
NSString *SGURIString(id uri) { return kSong; }
@interface TestTrack : NSObject
@property (nonatomic, copy) NSString *trackTitle, *artistName;
@end
@implementation TestTrack
@end
SPTPlayerTrack *SGKaraokeTrackFor(NSString *trackID) {
    TestTrack *track = [TestTrack new];
    track.trackTitle = @"Barco de Papel";
    track.artistName = @"Artista de Teste";
    return (SPTPlayerTrack *)track;
}
@implementation SGRPalette
+ (void)paletteForImage:(UIImage *)image request:(SGRPaletteRequest)request completion:(void (^)(SGRPalette *palette))completion {}
+ (void)tintForImage:(UIImage *)image surface:(UIColor *)surface strong:(BOOL)strong completion:(void (^)(UIColor *tint))completion {}
@end


// Tells run.sh that a page is on screen: an Intel Mac can take a minute to open the app, a new one a second.
static void ready(NSString *page) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        NSString *documents = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        [NSData.data writeToFile:[documents stringByAppendingPathComponent:[@"pronto-" stringByAppendingString:page]] atomically:YES];
    });
}

static void each(UIView *view, void (^visit)(UIView *)) {
    visit(view);
    for (UIView *inner in view.subviews) each(inner, visit);
}

static void moveControls(UIView *page) {
    each(page, ^(UIView *view) {
        if ([view isKindOfClass:UISlider.class]) {
            ((UISlider *)view).value = 32;
            [(UISlider *)view sendActionsForControlEvents:UIControlEventValueChanged];
        } else if ([view isKindOfClass:UISegmentedControl.class]) {
            UISegmentedControl *control = (UISegmentedControl *)view;
            control.selectedSegmentIndex = control.numberOfSegments == 4 ? 3 : 1;
            [control sendActionsForControlEvents:UIControlEventValueChanged];
        } else if ([view.accessibilityLabel isEqualToString:[SGL(@"Color") stringByAppendingString:@" 2"]]) {
            [(UIButton *)view sendActionsForControlEvents:UIControlEventTouchUpInside];
        }
    });
}

static void copyCard(UIViewController *page) {
    [UIApplication.sharedApplication sendAction:NSSelectorFromString(@"copyPicture") to:page from:nil forEvent:nil];
    NSString *documents = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    [UIImagePNGRepresentation(UIPasteboard.generalPasteboard.image) writeToFile:[documents stringByAppendingPathComponent:@"copiada.png"] atomically:YES];
}

@interface TestApp : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation TestApp
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    root = [UIViewController new];
    root.view.backgroundColor = UIColor.darkGrayColor;
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    NSArray<SGKaraokeLine *> *lines = SGKaraokeStaticLines(@[
        @"Um barco de papel no quintal", @"Desceu a rua com a chuva", @"Levou meu nome escrito a giz", @"E um bilhete pra lua",
        @"A noite acende devagar", @"O vento sabe o caminho", @"Quem guarda o mar no bolso", @"Nunca navega sozinho",
        @"Deixa a janela aberta", @"Que a manhã já vem", @"Tem café na mesa", @"E o rádio toca também"]);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        SGRShareLyrics(lines, lines[1], @"teste");
        BOOL options = [NSProcessInfo.processInfo.arguments containsObject:@"opcoes"];
        if (!options && ![NSProcessInfo.processInfo.arguments containsObject:@"editor"]) {
            ready(@"lista");
            return;
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            UINavigationController *nav = (UINavigationController *)root.presentedViewController;
            UIViewController<UITableViewDelegate> *picker = (UIViewController<UITableViewDelegate> *)nav.topViewController;
            for (UIView *view in picker.view.subviews) {
                if (![view isKindOfClass:UITableView.class]) continue;
                for (NSInteger row = 2; row < (options ? 7 : 4); row++) [picker tableView:(UITableView *)view didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]];
            }
            [UIApplication.sharedApplication sendAction:NSSelectorFromString(@"next") to:picker from:nil forEvent:nil];
            if (!options) {
                ready(@"editor");
                return;
            }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
                moveControls(nav.topViewController.view);
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
                    copyCard(nav.topViewController);
                    ready(@"opcoes");
                });
            });
        });
    });
    return YES;
}
@end

// What app-stubs.m has besides SGL.
UIColor *SGRInkOnAccent(UIColor *accent) { return UIColor.blackColor; }
UIFont *SGTitleFont(void) { return [UIFont systemFontOfSize:13]; }
UIFont *SGBoldTitleFont(void) { return [UIFont boldSystemFontOfSize:13]; }

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(TestApp.class)); }
}
