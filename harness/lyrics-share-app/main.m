// The lyrics share pages in a small app of their own for the simulator, on lines made up here.
// Launched with "editor" it goes on to the second page; with "opcoes" it also moves that page's controls, taps Copy
// and writes what reached the pasteboard to Documents/copiada.png. With "tamanhos" it lays the editor out at the size of
// every iPhone, in windows of its own, and writes a picture of each and Documents/tamanhos.txt, whose last line says
// whether everything had room. A real iPhone Duo's bars and fold are not in it.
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

#pragma mark - every size

@interface SGRLyricsShareLook : UIViewController
- (instancetype)initWithTexts:(NSArray<NSString *> *)texts song:(NSString *)song artist:(NSString *)artist cover:(UIImage *)cover ground:(UIColor *)ground;
@end

typedef struct { const char *name; CGFloat width, height; UIEdgeInsets safe; } PhoneSize;

// The sheet's own size and safe area: the screen's less the gap above it.
static const PhoneSize kSizes[] = {
    {"se-zoom", 320, 538, {0, 0, 0, 0}}, {"se-zoom-deitado", 568, 320, {0, 0, 0, 0}},
    {"se", 375, 637, {0, 0, 0, 0}}, {"se-deitado", 667, 375, {0, 0, 0, 0}},
    {"mini", 375, 758, {0, 0, 34, 0}}, {"mini-deitado", 812, 375, {0, 50, 21, 50}},
    {"17", 402, 802, {0, 0, 34, 0}}, {"17-pro-max", 440, 884, {0, 0, 34, 0}}, {"17-pro-max-deitado", 956, 440, {0, 62, 21, 62}},
    {"duo-fechado", 466, 658, {0, 0, 34, 84}}, {"duo-fechado-deitado", 678, 446, {0, 0, 34, 84}},
    {"duo-aberto", 951, 655, {0, 0, 34, 84}}, {"duo-aberto-em-pe", 669, 869, {0, 0, 34, 0}},
};

static NSString *documents(void) { return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject; }

static void laySizesFrom(NSUInteger index, NSMutableString *report, BOOL good) {
    if (index == sizeof kSizes / sizeof *kSizes) {
        [report appendString:good ? @"OK\n" : @"FALHOU\n"];
        [report writeToFile:[documents() stringByAppendingPathComponent:@"tamanhos.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        return;
    }
    PhoneSize size = kSizes[index];
    static UIWindow *window;
    window = [[UIWindow alloc] initWithWindowScene:root.view.window.windowScene];
    window.frame = CGRectMake(0, 0, size.width, size.height);
    UIViewController *page = [[SGRLyricsShareLook alloc] initWithTexts:@[@"Um barco de papel no quintal", @"Desceu a rua com a chuva", @"Levou meu nome escrito a giz"]
                                                                  song:@"Barco de Papel" artist:@"Artista de Teste" cover:SGRNowPlayingArtwork(NULL, NULL) ground:UIColor.brownColor];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    SGPresentDark(nav);
    if (@available(iOS 17.0, *)) nav.traitOverrides.verticalSizeClass = size.height < 460 ? UIUserInterfaceSizeClassCompact : UIUserInterfaceSizeClassRegular;
    window.rootViewController = nav;
    window.hidden = NO;
    // The simulator's own safe area out, the size's in.
    UIEdgeInsets own = window.safeAreaInsets;
    nav.additionalSafeAreaInsets = UIEdgeInsetsMake(size.safe.top - own.top, size.safe.left - own.left, size.safe.bottom - own.bottom, size.safe.right - own.right);
    [window layoutIfNeeded];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        UIView *preview = nil, *controls = nil;
        for (UIView *view in page.view.subviews) {
            if ([view isKindOfClass:UIImageView.class]) preview = view;
            if ([view isKindOfClass:UIStackView.class]) controls = view;
        }
        CGRect room = CGRectInset(UIEdgeInsetsInsetRect(page.view.bounds, page.view.safeAreaInsets), -0.5, -0.5);
        BOOL fits = CGRectContainsRect(room, preview.frame) && CGRectContainsRect(room, controls.frame) && !CGRectIntersectsRect(preview.frame, controls.frame)
            && preview.frame.size.height >= 180 && controls.frame.size.width >= 239;
        [report appendFormat:@"%@ %s: imagem %@, controles %@, area %@\n", fits ? @"ok" : @"NAO CABE", size.name,
                             NSStringFromCGRect(preview.frame), NSStringFromCGRect(controls.frame), NSStringFromCGRect(room)];
        UIImage *picture = [[[UIGraphicsImageRenderer alloc] initWithSize:window.bounds.size] imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:YES];
        }];
        [UIImagePNGRepresentation(picture) writeToFile:[documents() stringByAppendingFormat:@"/tamanho-%s.png", size.name] atomically:YES];
        window.hidden = YES;
        laySizesFrom(index + 1, report, good && fits);
    });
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
        if ([NSProcessInfo.processInfo.arguments containsObject:@"tamanhos"]) {
            laySizesFrom(0, [NSMutableString string], YES);
            return;
        }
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
