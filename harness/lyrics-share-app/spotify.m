// SpotifyShare.m against made-up screens of Spotify's: a player with a lyrics card at no height, a full screen lyrics page
// whose button comes late, and buttons that open nothing. Says which screen Share Lyrics ended on in each case.
#import "Core/SGCore.h"
#import "Redesigned/Lyrics/SpotifyShare.h"

__weak UIView *sgr_lyricsPageRoot;
static UIViewController *sg_root;
static UIViewController *(^sg_opens)(void);   // what spotify:lyrics:fullscreen shows; nil refuses the address
static NSUInteger sg_opened;

UIViewController *SGTopController(void) {
    UIViewController *top = sg_root;
    while (top.presentedViewController) top = top.presentedViewController;
    return top;
}

BOOL SGRFire(UIControl *control) {
    [control sendActionsForControlEvents:UIControlEventTouchUpInside];
    return YES;
}

BOOL SGOpenSpotifyURI(NSURL *uri) {
    sg_opened++;
    if (!sg_opens || ![uri.absoluteString isEqualToString:@"spotify:lyrics:fullscreen"]) return NO;
    [sg_root presentViewController:sg_opens() animated:YES completion:nil];
    return YES;
}

static UIView *button(NSString *name, BOOL works) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.accessibilityIdentifier = name;
    [button addAction:[UIAction actionWithHandler:^(UIAction *action) {
        if (!works) return;
        UIViewController *picker = [UIViewController new];
        picker.title = @"picker";
        [SGTopController() presentViewController:picker animated:YES completion:nil];
    }] forControlEvents:UIControlEventTouchUpInside];
    return button;
}

static UIViewController *lyricsPage(BOOL works, NSTimeInterval late) {
    UIViewController *page = [UIViewController new];
    page.title = @"page";
    page.modalPresentationStyle = UIModalPresentationFullScreen;
    page.view.backgroundColor = UIColor.purpleColor;
    sgr_lyricsPageRoot = page.view;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(late * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [page.view addSubview:button(@"Components.UI.LyricsControlsView.ShareButton", works)];
    });
    return page;
}

typedef struct { const char *name; int card; int page; BOOL onPage, menu; const char *ends; NSUInteger otherwise, opened; } Case;   // 0 none, 1 dead, 2 works

static const Case kCases[] = {
    {"o cartao do player", 2, 2, NO, NO, "picker", 0, 0},
    {"o cartao, com um menu fechando", 2, 2, NO, YES, "picker", 0, 0},
    {"sem cartao, pela pagina", 0, 2, NO, NO, "picker", 0, 1},
    {"cartao que nao abre, pela pagina", 1, 2, NO, NO, "picker", 0, 1},
    {"nada abre", 1, 1, NO, NO, "page", 1, 1},
    {"endereco recusado", 0, 0, NO, NO, "player", 1, 1},
    {"ja na pagina", 0, 2, YES, NO, "picker", 0, 0},
    {"ja na pagina, botao parado", 0, 1, YES, NO, "page", 1, 0},
};

static void runFrom(NSUInteger index, NSMutableString *report, BOOL good, void (^done)(NSString *)) {
    if (index == sizeof kCases / sizeof *kCases) {
        [report appendString:good ? @"OK\n" : @"FALHOU\n"];
        done(report);
        return;
    }
    Case test = kCases[index];
    for (UIView *view in sg_root.view.subviews) [view removeFromSuperview];
    UIView *lyrics = [[UIView alloc] initWithFrame:sg_root.view.bounds], *card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 100, 0)];
    card.clipsToBounds = YES;
    if (test.card) [card addSubview:button(@"lyrics-share-button", test.card == 2)];
    [sg_root.view addSubview:card];
    [sg_root.view addSubview:lyrics];
    sg_opened = 0;
    sg_opens = test.page ? ^{ return lyricsPage(test.page == 2, 0.8); } : nil;
    UIView *shown = lyrics;
    if (test.onPage) {
        UIViewController *page = lyricsPage(test.page == 2, 0);
        shown = [[UIView alloc] initWithFrame:page.view.bounds];
        [page.view addSubview:shown];
        [sg_root presentViewController:page animated:NO completion:nil];
    }
    __block NSUInteger otherwise = 0;
    void (^share)(void) = ^{
        SGRShareWithSpotify(shown, ^{ otherwise++; });
        SGRShareWithSpotify(shown, ^{ otherwise++; });   // a second tap
    };
    if (test.menu) {
        UIViewController *menu = [UIViewController new];
        [sg_root presentViewController:menu animated:NO completion:^{
            [menu dismissViewControllerAnimated:YES completion:nil];
            share();
        }];
    } else dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2), dispatch_get_main_queue(), share);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 9 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        NSString *ends = SGTopController().title ?: @"player";
        BOOL right = [ends isEqualToString:@(test.ends)] && otherwise == test.otherwise && sg_opened == test.opened;
        [report appendFormat:@"%@ %s: terminou em %@, lista do mod %lu, pagina aberta %lu\n", right ? @"ok" : @"ERRADO", test.name, ends, (unsigned long)otherwise, (unsigned long)sg_opened];
        void (^next)(void) = ^{ runFrom(index + 1, report, good && right, done); };
        if (sg_root.presentedViewController) [sg_root dismissViewControllerAnimated:NO completion:next];
        else next();
    });
}

void SGRTestSpotifyShare(UIViewController *root, void (^done)(NSString *report)) {
    sg_root = root;
    runFrom(0, [NSMutableString string], YES, done);
}
