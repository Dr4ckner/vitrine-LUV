// The lyrics share pages in a small app of their own for the simulator, on lines made up here.
// Launched with "editor" it goes on to the second page; with "opcoes" it also moves that page's controls, taps Copy
// and writes what reached the pasteboard to Documents/copiada.png. With "tamanhos" it lays the editor out at the size of
// every iPhone, in windows of its own, and writes a picture of each and Documents/tamanhos.txt, whose last line says
// whether everything had room. With "spotify" it runs spotify.m's checks and writes Documents/spotify.txt. With "cartoes" it writes each look's picture, on this cover and on a white one, to
// Documents/cartao-….png. A real iPhone Duo's bars and fold are not in it.
#import "Redesigned/Lyrics/LyricsCards.h"
#import "Redesigned/Lyrics/LyricsShare.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Settings/SGPageStyle.h"

void SGRTestSpotifyShare(UIViewController *root, void (^done)(NSString *report));   // spotify.m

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
void SGLogWrite(NSString *message) { NSLog(@"%@", message); }
static NSString *const kSong = @"spotify:track:teste";
UIImage *SGRNowPlayingArtwork(NSString **trackURI, NSString **identity) {
    if (trackURI) *trackURI = kSong;
    // A sunset over water, drawn here.
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(300, 300)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        NSArray *sky = @[(id)[UIColor colorWithRed:0.23 green:0.09 blue:0.31 alpha:1].CGColor, (id)[UIColor colorWithRed:0.64 green:0.16 blue:0.47 alpha:1].CGColor,
                         (id)[UIColor colorWithRed:1 green:0.44 blue:0.34 alpha:1].CGColor, (id)[UIColor colorWithRed:1 green:0.71 blue:0.38 alpha:1].CGColor];
        CGFloat stops[] = {0, 0.45, 0.8, 1};
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGGradientRef gradient = CGGradientCreateWithColors(space, (__bridge CFArrayRef)sky, stops);
        CGContextDrawLinearGradient(context.CGContext, gradient, CGPointZero, CGPointMake(0, 195), kCGGradientDrawsAfterEndLocation);
        [[UIColor colorWithRed:1 green:0.86 blue:0.55 alpha:1] setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(75, 105, 90, 90)] fill];
        [[UIColor colorWithRed:0.45 green:0.16 blue:0.36 alpha:1] setFill];
        [context fillRect:CGRectMake(0, 192, 300, 108)];
        [[UIColor colorWithRed:1 green:0.80 blue:0.55 alpha:0.6] setFill];
        for (int i = 0; i < 9; i++) [context fillRect:CGRectMake(85 + (i * 13) % 20, 200 + i * 9, 70 - i * 5, 2)];
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);
    }];
}
SPTPlayerState *SGPlayerState(void) { return nil; }
NSString *SGURIString(id uri) { return kSong; }
@interface TestTrack : NSObject
@property (nonatomic, copy) NSString *trackTitle, *artistName;
@property (nonatomic, copy) NSDictionary *metadata;
@end
@implementation TestTrack
@end
SPTPlayerTrack *SGKaraokeTrackFor(NSString *trackID) {
    TestTrack *track = [TestTrack new];
    track.trackTitle = @"Barco de Papel";
    track.artistName = @"Artista de Teste";
    track.metadata = @{@"artist_uri": @"spotify:artist:teste", @"artist_name:1": @"Convidada"};
    return (SPTPlayerTrack *)track;
}
// Photos drawn here in place of an artist's, a second late as from a server: a figure before a stage light.
void SGSpotifyArtistPhotos(NSArray<NSString *> *artistURIs, void (^done)(NSArray<UIImage *> *photos)) {
    static NSMutableArray<UIImage *> *photos;
    if (!photos) {
        photos = [NSMutableArray array];
        for (int i = 0; i < 7; i++) {
            [photos addObject:[[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(300, 200 + i * 40)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
                CGRect all = context.format.bounds;
                CGFloat middle = CGRectGetMidX(all), tall = all.size.height;
                [[UIColor colorWithHue:i / 7.0 saturation:0.7 brightness:0.45 alpha:1] setFill];
                [context fillRect:all];
                [[UIColor colorWithHue:i / 7.0 saturation:0.35 brightness:1 alpha:1] setFill];
                [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(middle - 90, tall * 0.1, 180, 180)] fill];
                [[UIColor colorWithHue:i / 7.0 saturation:0.8 brightness:0.15 alpha:1] setFill];
                [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(middle - 32, tall * 0.28, 64, 78)] fill];
                [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(middle - 75, tall * 0.28 + 84, 150, tall) cornerRadius:55] fill];
            }]];
        }
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ done(photos); });
}
@implementation SGRPalette
+ (void)paletteForImage:(UIImage *)image request:(SGRPaletteRequest)request completion:(void (^)(SGRPalette *palette))completion {}
+ (void)tintForImage:(UIImage *)image surface:(UIColor *)surface strong:(BOOL)strong completion:(void (^)(UIColor *tint))completion {}
@end


static void each(UIView *view, void (^visit)(UIView *)) {
    visit(view);
    for (UIView *inner in view.subviews) each(inner, visit);
}

// Whether every small card of the editor has its picture; they come after the large one. YES on a page without them.
static BOOL drawn(void) {
    __block BOOL all = YES;
    each(root.view.window, ^(UIView *view) {
        if ([view isKindOfClass:NSClassFromString(@"SGRLyricsLookButton")] && ![view valueForKey:@"card"]) all = NO;
    });
    return all;
}

// Tells run.sh that a page is on screen: an Intel Mac can take a minute to open the app, a new one a second. The cards are
// drawn off the main thread, so it waits for those too; run.sh gives up on a page whose cards never come.
static void ready(NSString *page) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if (!drawn()) {
            ready(page);
            return;
        }
        [NSData.data writeToFile:[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:[@"pronto-" stringByAppendingString:page]] atomically:YES];
    });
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

// Copies again until a picture has arrived: a slow Mac can still be drawing it, or starting the pasteboard, when the
// page is up. run.sh waits for the file and fails without it.
static void copyCard(UIViewController *page, NSInteger triesLeft) {
    [UIApplication.sharedApplication sendAction:NSSelectorFromString(@"copyPicture") to:page from:nil forEvent:nil];
    NSData *png = UIImagePNGRepresentation(UIPasteboard.generalPasteboard.image);
    if (png) {
        NSString *documents = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        [png writeToFile:[documents stringByAppendingPathComponent:@"copiada.png"] atomically:YES];
        return;
    }
    NSLog(@"copy: no picture yet, %ld tries left", (long)triesLeft);
    if (triesLeft > 0) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ copyCard(page, triesLeft - 1); });
}

#pragma mark - every size

@interface SGRLyricsShareLook : UIViewController
- (instancetype)initWithTexts:(NSArray<NSString *> *)texts song:(NSString *)song artist:(NSString *)artist cover:(UIImage *)cover ground:(UIColor *)ground;
@end

typedef struct { const char *name; CGFloat width, height; UIEdgeInsets safe; int look; } PhoneSize;

// The sheet's own size and safe area: the screen's less the gap above it.
static const PhoneSize kSizes[] = {
    {"se-zoom", 320, 538, {0, 0, 0, 0}}, {"se-zoom-deitado", 568, 320, {0, 0, 0, 0}},
    {"se", 375, 637, {0, 0, 0, 0}}, {"se-deitado", 667, 375, {0, 0, 0, 0}},
    {"mini", 375, 758, {0, 0, 34, 0}}, {"mini-deitado", 812, 375, {0, 50, 21, 50}},
    {"17", 402, 802, {0, 0, 34, 0}}, {"17-pro-max", 440, 884, {0, 0, 34, 0}}, {"17-pro-max-deitado", 956, 440, {0, 62, 21, 62}},
    {"duo-fechado", 466, 658, {0, 0, 34, 84}}, {"duo-fechado-deitado", 678, 446, {0, 0, 34, 84}},
    {"duo-aberto", 951, 655, {0, 0, 34, 84}}, {"duo-aberto-em-pe", 669, 869, {0, 0, 34, 0}},
    {"15-original", 393, 783, {0, 0, 34, 0}, 0}, {"15-capa", 393, 783, {0, 0, 34, 0}, 1}, {"15-desfoque", 393, 783, {0, 0, 34, 0}, 2},
    {"15-poster", 393, 783, {0, 0, 34, 0}, 3}, {"15-vinil", 393, 783, {0, 0, 34, 0}, 4}, {"15-faixas", 393, 783, {0, 0, 34, 0}, 5},
    {"se-faixas", 375, 637, {0, 0, 0, 0}, 5}, {"se-deitado-faixas", 667, 375, {0, 0, 0, 0}, 5},
    {"duo-aberto-capa", 951, 655, {0, 0, 34, 84}, 1}, {"duo-aberto-desfoque", 951, 655, {0, 0, 34, 84}, 2},
    {"duo-aberto-poster", 951, 655, {0, 0, 34, 84}, 3}, {"duo-aberto-vinil", 951, 655, {0, 0, 34, 84}, 4},
};

// An iPhone Duo puts its side strip and its own column of bar buttons into every window, so no other phone can be laid out
// on one: there the page is measured on the screen it has, with the safe area the system gives it.
static BOOL ownSizeOnly(void) { return [NSProcessInfo.processInfo.arguments containsObject:@"este"]; }

static NSString *documents(void) { return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject; }

static void laySizesFrom(NSUInteger index, NSMutableString *report, BOOL good) {
    if (index == (ownSizeOnly() ? 1 : sizeof kSizes / sizeof *kSizes)) {
        [report appendString:good ? @"OK\n" : @"FALHOU\n"];
        [report writeToFile:[documents() stringByAppendingPathComponent:@"tamanhos.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        return;
    }
    CGSize screen = root.view.window.bounds.size;
    PhoneSize size = ownSizeOnly() ? (PhoneSize){"este", screen.width, screen.height, UIEdgeInsetsZero, 0} : kSizes[index];
    static UIWindow *window;
    window = [[UIWindow alloc] initWithWindowScene:root.view.window.windowScene];
    window.frame = CGRectMake(0, 0, size.width, size.height);
    UIViewController *page = [[SGRLyricsShareLook alloc] initWithTexts:@[@"Um barco de papel no quintal", @"Desceu a rua com a chuva", @"Levou meu nome escrito a giz"]
                                                                  song:@"Barco de Papel" artist:@"Artista de Teste" cover:SGRNowPlayingArtwork(NULL, NULL) ground:UIColor.brownColor];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    SGPresentDark(nav);
    if (@available(iOS 17.0, *)) if (!ownSizeOnly()) nav.traitOverrides.verticalSizeClass = size.height < 460 ? UIUserInterfaceSizeClassCompact : UIUserInterfaceSizeClassRegular;
    window.rootViewController = nav;
    window.hidden = NO;
    // The simulator's own safe area out, the size's in.
    UIEdgeInsets own = window.safeAreaInsets;
    if (!ownSizeOnly()) nav.additionalSafeAreaInsets = UIEdgeInsetsMake(size.safe.top - own.top, size.safe.left - own.left, size.safe.bottom - own.bottom, size.safe.right - own.right);
    [window layoutIfNeeded];
    if (size.look) each(page.view, ^(UIView *view) {
        if ([view isKindOfClass:NSClassFromString(@"SGRLyricsLookButton")] && view.tag == size.look) [(UIControl *)view sendActionsForControlEvents:UIControlEventTouchUpInside];
    });
    // The Intel Mac takes a while over the first blur and the small cards.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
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

static void writeCards(void) {
    UIImage *white = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(300, 300)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.whiteColor setFill];
        [context fillRect:CGRectMake(0, 0, 300, 300)];
    }];
    NSArray<NSString *> *lines = @[@"Um barco de papel no quintal", @"Desceu a rua com a chuva", @"Levou meu nome escrito a giz", @"E um bilhete pra lua"];
    NSArray<UIImage *> *covers = @[SGRNowPlayingArtwork(NULL, NULL), white];
    // Two lines, a title and artists too long for the usual type, and a word wider than the card at the largest size.
    for (NSInteger look = 0; look < SGRCardLookCount; look++) {
        UIImage *longest = SGRCardPicture(look, @[@"Evite passar pela minha rua", @"Extraordinariamente"], @"Um barco de papel pra voltar", @"Artista de Teste, Convidada", covers[0], nil, SGRCardBackdrop(covers[0]),
                                          SGRCardShade(SGRCardColorOf(covers[0]), 0.68, 1.2), (SGRCardType){44, UIFontWeightBlack, NSTextAlignmentLeft, 1});
        [UIImagePNGRepresentation(longest) writeToFile:[documents() stringByAppendingFormat:@"/cartao-%ld-longo.png", (long)look] atomically:YES];
    }
    for (NSUInteger i = 0; i < covers.count; i++) {
        UIColor *ground = SGRCardShade(SGRCardColorOf(covers[i]), 0.68, 1.2);
        for (NSInteger look = 0; look < SGRCardLookCount; look++) {
            // As square as Spotify's card of two lines, with the square corners a file has.
            UIImage *square = SGRCardPicture(look, lines, @"Barco de Papel", @"Artista de Teste", covers[i], nil, SGRCardBackdrop(covers[i]), ground,
                                             (SGRCardType){26, look == SGRCardLookPoster ? UIFontWeightBlack : UIFontWeightBold, NSTextAlignmentLeft, 1, NO, YES});
            if (!i) [UIImagePNGRepresentation(square) writeToFile:[documents() stringByAppendingFormat:@"/cartao-%ld-quadrado.png", (long)look] atomically:YES];
            UIImage *picture = SGRCardPicture(look, lines, @"Barco de Papel", @"Artista de Teste", covers[i], nil, SGRCardBackdrop(covers[i]), ground,
                                              (SGRCardType){26, look == SGRCardLookPoster ? UIFontWeightBlack : UIFontWeightBold, NSTextAlignmentLeft});
            [UIImagePNGRepresentation(picture) writeToFile:[documents() stringByAppendingFormat:@"/cartao-%ld%s.png", (long)look, i ? "-branca" : ""] atomically:YES];
        }
    }
}

@interface TestApp : UIResponder <UIApplicationDelegate>
@end

@implementation TestApp
@end

// An app built with the iOS 27 SDK opens only through a scene (Info.plist names this one).
@interface TestScene : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation TestScene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connection {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    root = [UIViewController new];
    root.view.backgroundColor = UIColor.darkGrayColor;
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    NSArray<SGKaraokeLine *> *lines = SGKaraokeStaticLines(@[
        @"Um barco de papel no quintal", @"Desceu a rua com a chuva", @"Levou meu nome escrito a giz", @"E um bilhete pra lua",
        @"A noite acende devagar", @"O vento sabe o caminho", @"Quem guarda o mar no bolso", @"Nunca navega sozinho",
        @"Deixa a janela aberta", @"Que a manhã já vem", @"Tem café na mesa", @"E o rádio toca também"]);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if ([NSProcessInfo.processInfo.arguments containsObject:@"spotify"]) {
            SGRTestSpotifyShare(root, ^(NSString *report) {
                [report writeToFile:[documents() stringByAppendingPathComponent:@"spotify.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
            });
            return;
        }
        if ([NSProcessInfo.processInfo.arguments containsObject:@"tamanhos"]) {
            laySizesFrom(0, [NSMutableString string], YES);
            return;
        }
        if ([NSProcessInfo.processInfo.arguments containsObject:@"cartoes"]) {
            writeCards();
            ready(@"cartoes");
            return;
        }
        // The Style editor; "fotos-…" goes on to pick the fourth photo, on each look that takes one.
        NSString *page = NSProcessInfo.processInfo.arguments.lastObject;
        BOOL photos = [page hasPrefix:@"fotos-"];
        if (photos || [page isEqualToString:@"estilo"]) {
            UIImage *cover = SGRNowPlayingArtwork(NULL, NULL);
            SGRCardStyle *style = [[SGRCardStyle alloc] initWithCover:cover];
            style.look = photos ? [page substringFromIndex:6].integerValue : SGRCardLookCover;
            style.type = (SGRCardType){34, UIFontWeightBlack, NSTextAlignmentCenter, 1};
            SGRStyleLyricsCard(@[@"Um barco de papel no quintal", @"Desceu a rua com a chuva"], @"Barco de Papel", @"Artista de Teste", @[@"spotify:artist:teste"], cover, style, ^(SGRCardStyle *chosen) {});
            if (!photos) {
                ready(@"estilo");
                return;
            }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 4 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
                each(root.view.window, ^(UIView *view) {
                    if ([view.accessibilityLabel isEqualToString:[SGL(@"Photo") stringByAppendingString:@" 4"]]) [(UIButton *)view sendActionsForControlEvents:UIControlEventTouchUpInside];
                });
                ready(page);
            });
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
                    copyCard(nav.topViewController, 40);
                    ready(@"opcoes");
                });
            });
        });
    });
}
@end

// What app-stubs.m has besides SGL.
UIColor *SGRInkOnAccent(UIColor *accent) { return UIColor.blackColor; }
UIFont *SGTitleFont(void) { return [UIFont systemFontOfSize:13]; }
UIFont *SGBoldTitleFont(void) { return [UIFont boldSystemFontOfSize:13]; }

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(TestApp.class)); }
}
