// Counts and checks the artworks Shared/LockScreenLyrics/LyricsArtwork.x offers the lock screen as the app comes to the
// front and leaves it. The player, the lyrics' store and the drawing are stubs. Exits with the number of failures.
#import <MediaPlayer/MediaPlayer.h>
#import <objc/runtime.h>
#import "LockScreenLyrics.h"
#import "SGLyricsClip.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/NowPlayingExtras.h"
#import "Shared/Player/PlayerState.h"

static const NSInteger kLineMs = 200;
static const NSUInteger kLineCount = 300;

static int failures;

static void check(BOOL ok, NSString *what) {
    if (getenv("BASELINE")) return;
    printf("%s %s\n", ok ? "ok  " : "FAIL", what.UTF8String);
    if (!ok) failures++;
}

static void run(NSTimeInterval seconds) {
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:seconds]];
}

#pragma mark - the player

@implementation SPTPlayerTrack {
@public
    NSString *_name;
}
- (id)URI { return [@"spotify:track:" stringByAppendingString:_name]; }
- (NSString *)trackTitle { return _name; }
@end

@implementation SPTPlayerState {
@public
    SPTPlayerTrack *_track;
    BOOL _paused;
}
- (SPTPlayerTrack *)track { return _track; }
- (BOOL)isPaused { return _paused; }
- (double)playbackSpeed { return 1; }
- (double)position { return SGKaraokePositionMs() / 1000.0; }
- (double)positionAsOfTimestamp { return self.position; }
@end

static SPTPlayerState *sg_state;
static id<SGPlayerStateObserver> sg_observer;
static CFAbsoluteTime sg_began;
static NSInteger sg_heldMs;

void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) { sg_observer = observer; }
SPTPlayerState *SGPlayerState(void) { return sg_state; }
NSString *SGURIString(id uri) { return uri; }
NSString *SGKaraokePlayingTrack(void) { return sg_state->_track->_name; }
NSInteger SGKaraokePositionMs(void) {
    return sg_state->_paused ? sg_heldMs : (NSInteger)((CFAbsoluteTimeGetCurrent() - sg_began) * 1000);
}

static void play(NSString *name) {
    SPTPlayerState *state = [SPTPlayerState new];
    state->_track = [SPTPlayerTrack new];
    state->_track->_name = name;
    sg_state = state;
    sg_began = CFAbsoluteTimeGetCurrent();
    [sg_observer playerStateDidChange:state];
}

static void pauseAt(NSInteger ms) {
    sg_state->_paused = YES;
    sg_heldMs = ms;
    [sg_observer playerStateDidChange:sg_state];
}

#pragma mark - the lyrics

NSNotificationName const SGKaraokeLinesKeptNotification = @"linesKept";
static NSUInteger sg_asked;       // looks for a song's lyrics
static BOOL sg_kept = YES;        // the song's lines are in

NSArray<SGKaraokeLine *> *SGKaraokeLinesForTrack(NSString *track) {
    static NSArray *lines;
    if (!lines) {
        NSMutableArray *made = [NSMutableArray array];
        for (NSUInteger i = 0; i < kLineCount; i++) {
            SGKaraokeWord *word = [SGKaraokeWord new];
            word.text = [NSString stringWithFormat:@"line %lu", (unsigned long)i];
            SGKaraokeLine *line = [SGKaraokeLine new];
            line.start = word.start = (NSInteger)i * kLineMs;
            line.end = word.end = line.start + kLineMs - 20;
            line.words = @[word];
            [made addObject:line];
        }
        lines = made;
    }
    return sg_kept ? lines : nil;
}
void SGKaraokeRequestLyrics(NSString *track) { sg_asked++; }
BOOL SGKaraokeLooking(NSString *track) { return YES; }
NSInteger SGKaraokeDelayMs(void) { return 0; }
SGKaraokeLine *SGLyricsRomanisedLine(SGKaraokeLine *line, BOOL japanese) { return nil; }
BOOL SGLyricsLooksJapanese(NSArray<SGKaraokeLine *> *lines) { return NO; }
void SGLyricsSyncSavedTranslationOnce(NSString *track, NSArray<SGKaraokeLine *> *lines) {}

#pragma mark - the settings, the drawing and the system

SGLockArtwork SGLockScreenArtwork(void) { return SGLockArtworkLyrics; }
BOOL SGFlag(NSString *key, BOOL fallback) { return fallback; }
NSInteger SGInt(NSString *key, NSInteger fallback) { return fallback; }
void SGObservePrefs(void (^changed)(void)) {}
void SGLockMotionShowPlain(BOOL plain) {}
void SGLockLyricsSetLarge(BOOL shown) {}
CGFloat SGMotionPixels(void) { return 900; }

const NSInteger SGLyricsClipMusicComing = 4;
CGSize SGLyricsClipSize(CGFloat pixels) { return CGSizeMake(pixels, pixels / 0.75); }
CGImageRef SGLyricsClipBackdrop(CGImageRef cover, CGSize size, SGLyricsClipStyle style) { return NULL; }
CGImageRef SGLyricsClipFrame(CGImageRef backdrop, NSString *line, NSString *next, CGSize size, SGLyricsClipStyle style) { return NULL; }
BOOL SGLyricsClipWrite(NSURL *file, CGImageRef backdrop, NSString *line, NSString *next, CGSize size, SGLyricsClipStyle style) { return NO; }
BOOL SGLyricsClipWriteOverMotion(NSURL *file, NSURL *motion, NSString *previous, NSString *line, NSString *next, double from, double seconds) { return NO; }
NSString *SGLyricsClipLook(NSURL *motion, SGLyricsClipStyle style) { return @"5"; }
CGImageRef SGLyricsClipMotionFrame(NSURL *motion, NSString *previous, NSString *line, NSString *next, double from) { return NULL; }

NSNotificationName const SGNowPlayingCoverDidChangeNotification = @"coverChanged";
UIImage *SGNowPlayingCover(NSString *title, NSString **mark) { return nil; }
static NSUInteger sg_offered;
// The system's class does not give back the ID it was made with.
static char kIDKey;
static id (*sg_initArtwork)(id, SEL, NSString *, id, id);
static id initArtwork(id self, SEL _cmd, NSString *artworkID, id preview, id video) {
    id made = sg_initArtwork(self, _cmd, artworkID, preview, video);
    objc_setAssociatedObject(made, &kIDKey, artworkID, OBJC_ASSOCIATION_COPY);
    return made;
}
static NSString *sg_offeredID, *sg_offeredTitle;
void SGNowPlayingSetExtras(NSString *owner, NSDictionary *extras, NSString *title) {
    if (extras.count) sg_offered++;
    sg_offeredID = objc_getAssociatedObject(extras.allValues.firstObject, &kIDKey);
    sg_offeredTitle = title;
}

// The number of the line offered, -1 for none.
static NSInteger offeredLine(void) {
    NSArray<NSString *> *parts = [sg_offeredID componentsSeparatedByString:@"-"];
    return parts.count < 2 ? -1 : parts[1].integerValue;
}

#pragma mark - the app's scenes

@interface SGHarnessScene : NSObject
@property (nonatomic, copy) NSString *role;
@end
@implementation SGHarnessScene
- (id)session { return self; }
@end

static void tell(NSNotificationName name, SGHarnessScene *scene) {
    [NSNotificationCenter.defaultCenter postNotificationName:name object:scene];
}

// The artworks offered in `seconds` from now.
static NSUInteger offeredIn(NSTimeInterval seconds, const char *when) {
    NSUInteger before = sg_offered;
    run(seconds);
    NSUInteger count = sg_offered - before;
    printf("     %s: %lu artworks in %.0f s of a song with %.0f lines a second\n", when, (unsigned long)count, seconds, 1000.0 / kLineMs);
    return count;
}

int main(void) {
    @autoreleasepool {
        Method init = class_getInstanceMethod(MPMediaItemAnimatedArtwork.class,
                                              @selector(initWithArtworkID:previewImageRequestHandler:videoAssetFileURLRequestHandler:));
        sg_initArtwork = (void *)method_setImplementation(init, (IMP)initArtwork);
        SGHarnessScene *phone = [SGHarnessScene new], *car = [SGHarnessScene new];
        phone.role = UIWindowSceneSessionRoleApplication;
        car.role = @"CPTemplateApplicationSceneSessionRoleApplication";

        play(@"first");
        check(offeredIn(2, "before any scene is active") >= 5, @"with no word of the app's scene, each line is offered");

        tell(UISceneDidActivateNotification, phone);
        run(0.3);
        check(offeredIn(3, "the app in front") == 0, @"in front, no line is offered");
        sg_kept = NO;
        play(@"second");
        check(sg_asked > 0 && !sg_offeredID, @"another song in front: its lyrics are asked for and the last song's artwork goes");
        sg_kept = YES;
        tell(SGKaraokeLinesKeptNotification, nil);
        [sg_observer playerStateDidReport:sg_state];
        run(1);
        check(!sg_offeredID, @"its lines in, still none is offered");

        tell(UISceneWillDeactivateNotification, phone);
        NSInteger sung = SGKaraokePositionMs() / kLineMs;
        check([sg_offeredTitle isEqualToString:@"second"] && labs(offeredLine() - sung) <= 1,
              [NSString stringWithFormat:@"the app leaves the front: the line being sung is there at once (%ld, sung %ld)", (long)offeredLine(), (long)sung]);
        check(offeredIn(2, "on the lock screen") >= 5, @"on the lock screen, each line is offered");
        tell(UISceneDidActivateNotification, car);
        check(offeredIn(2, "the phone locked in a car") >= 5, @"so it is with a car's scene active");

        tell(UISceneDidActivateNotification, phone);
        tell(UISceneWillDeactivateNotification, car);
        run(0.3);
        check(offeredIn(1, "the car let go, the app in front") == 0, @"the car's scene going does not count as the phone's");
        pauseAt(40 * kLineMs + 50);
        tell(UISceneWillDeactivateNotification, phone);
        check(offeredLine() == 40, [NSString stringWithFormat:@"paused and moved in front, the lock screen has the line it stands on (%ld)", (long)offeredLine()]);
        check(offeredIn(1, "paused on the lock screen") == 0, @"and nothing more while it is paused");
        if (!getenv("BASELINE")) printf("%d failed\n", failures);
    }
    return failures;
}
