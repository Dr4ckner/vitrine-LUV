#!/usr/bin/env python3
"""Compile what the mod keeps of one account from the sources, and sign in as another one (README.md)."""
from pathlib import Path
import re, subprocess, tempfile

sources = Path(__file__).resolve().parents[2] / 'tweak/Sources'


def taken(path, *names):
    """The functions of these names, whole, in the order given."""
    source, found = (sources / path).read_text(encoding='utf-8'), []
    for name in names:
        match = re.search(r'^[A-Za-z_][^\n]*\b' + name + r'\([^\n]*\) \{\n.*?^\}', source, re.M | re.S)
        assert match, f'{path}: no {name}'
        found.append(match.group(0))
    return '\n'.join(found) + '\n'


prelude = r'''
#import <Foundation/Foundation.h>
static NSString *sAccount;
static NSString *SGAccount(void) { return sAccount; }
static NSMutableDictionary *sStore;
@interface Store : NSObject
@end
@implementation Store
- (NSDictionary *)dictionaryForKey:(NSString *)key {
    id value = sStore[key];
    return [value isKindOfClass:NSDictionary.class] ? value : nil;
}
- (void)setObject:(id)value forKey:(NSString *)key { sStore[key] = [value copy]; }
- (void)removeObjectForKey:(NSString *)key { [sStore removeObjectForKey:key]; }
@end
@interface Defaults : NSObject
+ (Store *)standardUserDefaults;
@end
@implementation Defaults
+ (Store *)standardUserDefaults {
    static Store *store;
    if (!store) store = [Store new];
    return store;
}
@end
#define NSUserDefaults Defaults
#define SGLog(...) ((void)0)
static void SGPrefsWriteUnmemoized(void (^write)(void)) { write(); }
static int sFailed;
#define CHECK(...) do { if (!(__VA_ARGS__)) { sFailed++; printf("FAILED line %d: %s\n", __LINE__, #__VA_ARGS__); } } while (0)
'''

queue = prelude + r'''
#define SGKeyDJQueueSession @"session"
static const NSUInteger kSavedMax = 200;
// A track is its address here.
@interface SPTPlayerTrack : NSObject
+ (instancetype)trackWithURI:(NSURL *)uri andUID:(NSString *)uid;
@end
@implementation SPTPlayerTrack
+ (instancetype)trackWithURI:(NSURL *)uri andUID:(NSString *)uid { return (id)uri.absoluteString; }
@end
static NSArray<NSString *> *sMovedBefore;
static NSString *sSavedLine;
static NSMutableArray<NSString *> *sQueued;
static NSArray<NSString *> *movedURIs(void) { return sMovedBefore ?: @[]; }
static BOOL queueByHand(NSArray<SPTPlayerTrack *> *songs) {
    [sQueued addObjectsFromArray:(id)songs];
    return YES;
}
// What waits for the core to settle runs when a case says so.
static void (^sLater)(void);
#undef dispatch_after
#undef dispatch_time
#undef dispatch_get_main_queue
#undef NSEC_PER_SEC
#undef DISPATCH_TIME_NOW
#define dispatch_time(from, after) 0
#define dispatch_get_main_queue() 0
#define dispatch_after(when, where, ...) (sLater = __VA_ARGS__)
#define NSEC_PER_SEC 1000000000ull
#define DISPATCH_TIME_NOW 0
''' + taken('Shared/Player/DJQueueState.inc', 'ofAnotherAccount', 'lastOf', 'queueMovedBefore') + r'''
int main(int argc, const char **argv) { @autoreleasepool {
    // Whose the songs are, who is signed in at the first state, and who by the time the core has settled; "-" is not known.
    NSString *(^name)(int) = ^NSString *(int i) { return strcmp(argv[i], "-") ? @(argv[i]) : nil; };
    BOOL wanted = !strcmp(argv[4], "queued");
    NSMutableDictionary *session = [@{@"moved": @[@"spotify:track:1", @"spotify:track:2"]} mutableCopy];
    if (name(1)) session[@"account"] = name(1);
    sStore = [@{SGKeyDJQueueSession: session} mutableCopy];
    sQueued = [NSMutableArray array];
    sAccount = name(2);
    queueMovedBefore();
    CHECK(sLater && !sQueued.count);
    sAccount = name(3);
    if (sLater) sLater();
    CHECK([sQueued isEqualToArray:wanted ? @[@"spotify:track:1", @"spotify:track:2"] : @[]]);
    // Nothing of them is left to be stored again, under whichever account.
    CHECK(!sMovedBefore && ![sStore[SGKeyDJQueueSession][@"moved"] count]);
    return sFailed;
} }
'''

shelves = prelude + r'''
#define SGRKeyHomeShelvesSeen @"shelves"
static const NSTimeInterval kSeenFor = 30 * 24 * 3600, kSeenWriteEvery = 3600;
static NSString *sWhose;
''' + taken('Redesigned/Home/HomeShelves.m', 'seen', 'SGRHomeNoteShelf', 'SGRHomeShelvesSeen') + r'''
int main(int argc, const char **argv) { @autoreleasepool {
    NSDate *now = [NSDate date];
    NSDictionary *table = @{@"More like …": @{@"first": now, @"last": now}, @"Chief Keef": @{@"first": now, @"last": now},
                            @"Long gone": @{@"first": now, @"last": [now dateByAddingTimeInterval:-31 * 24 * 3600]}};
    BOOL old = !strcmp(argv[1], "old");
    sStore = [@{SGRKeyHomeShelvesSeen: old ? table : @{@"account": @"one", @"shelves": table}} mutableCopy];
    CHECK(SGRHomeShelvesSeen().count == 2);   // before Spotify says who is signed in
    sAccount = @"one";
    CHECK(SGRHomeShelvesSeen().count == 2);
    SGRHomeNoteShelf(@"Recents");
    CHECK(SGRHomeShelvesSeen().count == 3);
    CHECK([sStore[SGRKeyHomeShelvesSeen][@"account"] isEqual:@"one"] && [sStore[SGRKeyHomeShelvesSeen][@"shelves"] count] == 3);
    sAccount = nil;
    CHECK(SGRHomeShelvesSeen().count == 3);
    sAccount = @"two";
    CHECK(SGRHomeShelvesSeen().count == 0);
    SGRHomeNoteShelf(@"Recents");
    CHECK([SGRHomeShelvesSeen() isEqualToArray:@[@"Recents"]]);
    CHECK([sStore[SGRKeyHomeShelvesSeen][@"account"] isEqual:@"two"] && [sStore[SGRKeyHomeShelvesSeen][@"shelves"] count] == 1);
    return sFailed;
} }
'''

others = prelude + r'''
static NSString *const kAsked = @"asked";
static const NSTimeInterval kEvery = 3600;
#define SGKeyListeningStats @""
static BOOL SGEnabled(NSString *key) { return YES; }
static BOOL SGListeningCountsOthers(void) { return YES; }
static int sAsks;
static void ask(void) { sAsks++; }
''' + re.sub(r'\n    SGSpotifyList\(.*\n    \}\);\n\}', '\n    ask();\n}', taken('Shared/ListeningStats/OtherDevices.m', 'SGListeningAskOthers'), flags=re.S).replace('dispatch_block_t', 'id') + r'''
int main(void) { @autoreleasepool {
    // Up to beta.26 the time was stored alone.
    sStore = [@{kAsked: @([NSDate date].timeIntervalSince1970)} mutableCopy];
    sAccount = @"one";
    SGListeningAskOthers(nil); CHECK(sAsks == 1);
    SGListeningAskOthers(nil); CHECK(sAsks == 1);
    sAccount = @"two";
    SGListeningAskOthers(nil); CHECK(sAsks == 2);
    SGListeningAskOthers(nil); CHECK(sAsks == 2);
    sStore[kAsked] = @{@"account": @"two", @"at": @([NSDate date].timeIntervalSince1970 - 3601)};
    SGListeningAskOthers(nil); CHECK(sAsks == 3);
    sAccount = nil;
    SGListeningAskOthers(nil); CHECK(sAsks == 4);
    SGListeningAskOthers(nil); CHECK(sAsks == 4);
    return sFailed;
} }
'''

cases = {
    'queue': (queue, ['one one one queued', 'one two two left', 'one - two left', 'one - one queued', 'one - - queued', '- - two queued']),
    'shelves': (shelves, ['new', 'old']),
    'others': (others, ['']),
}
failed = False
with tempfile.TemporaryDirectory() as folder:
    for name, (program, runs) in cases.items():
        source, built = Path(folder) / f'{name}.m', Path(folder) / name
        source.write_text(program, encoding='utf-8')
        subprocess.run(['xcrun', 'clang', '-fobjc-arc', '-Wall', '-Werror', '-Wno-unused-function', '-Wno-unused-variable', '-framework', 'Foundation',
                        str(source), '-o', str(built)], check=True)
        for run in runs:
            wrong = subprocess.run([str(built), *run.split()]).returncode
            print(f'{name} {run}: {"FAILED" if wrong else "passed"}')
            failed = failed or wrong
raise SystemExit(1 if failed else 0)
