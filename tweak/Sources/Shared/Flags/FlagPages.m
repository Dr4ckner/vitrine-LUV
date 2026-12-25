// Labs: Spotify's flags for features it built and did not ship; every row forces one flag. Only those
// about music and playback are here; the rest (AI chat, podcast comments) are on the All flags page.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Flags.h"

static int compareKey(const void *key, const void *def) {
    return strcmp(key, ((const SGFlagDef *)def)->key);
}

NSArray<SGModSection *> *SGKnownFlags(NSArray<SGModSection *> *sections) {
    NSMutableArray<SGModSection *> *kept = [NSMutableArray array];
    for (SGModSection *section in sections) {
        NSIndexSet *rows = [section.rows indexesOfObjectsPassingTest:^BOOL(SGModRow *row, NSUInteger i, BOOL *stop) {
            return !row.flag || bsearch(row.key.UTF8String, SGFlagTable, SGFlagCount, sizeof *SGFlagTable, compareKey);
        }];
        if (!rows.count) continue;
        section.rows = [section.rows objectsAtIndexes:rows];
        [kept addObject:section];
    }
    return kept;
}

UIViewController *SGLabsPage(void) {
    return [[SGModPage alloc] initWithTitle:@"Labs" intro:@"Unreleased features; some do nothing on your version." sections:SGKnownFlags(@[
        SGSection(@"Library", @[
            SGFlagRow(@"Local files from the Files app", @"ios-feature-localfiles.documents_enabled"),
        ]),
        SGSection(@"Home screen widget", @[
            SGFlagRow(@"Progress bar", @"ios-widgets-widgetremoteconfig-impl.progress_bar_enabled"),
        ]),
        SGNotedSection(@"Sleep timer", @[
            SGFormerly(SGFlagRow(@"Spotify's own fade out", @"ios-feature-sleeptimer.enable_fade_out"), @"Fade out"),
            SGFlagRow(@"One minute option", @"ios-feature-sleeptimer.enable_one_minute_option"),
            SGFlagRow(@"Options sheet", @"ios-feature-sleeptimer.use_options_sheet"),
        ], @"Options sheet is always on in Redesigned UI."),
        SGSection(@"Player", @[
            SGFlagRow(@"Snake on the cover art", @"ios-feature-cover-art-snake.enabled"),
        ]),
    ]) footer:nil];
}

SGModSection *SGDJLabsSection(void) {
    return SGKnownFlags(@[SGNotedSection(@"Spotify's own", @[
        SGFormerly(SGFlagRow(@"Spotify's auto mix in DJ", @"ios-playlistcuration-mats.auto_mix_enabled_for_dj"), @"Auto mix"),
        SGFormerly(SGFlagRow(@"Spotify's auto mix in the ⋯ menu", @"ios-playlistcuration-mats.dj_auto_mix_context_menu_enabled"), @"Auto mix in the context menu"),
    ], @"On forces this feature on. Off lets Spotify decide.")]).firstObject;
}
