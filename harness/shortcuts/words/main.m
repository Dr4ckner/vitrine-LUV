// Each language's answers as LiveActivity.x fills them in: found in the table, not the English, nothing left unfilled.
#import <Foundation/Foundation.h>
#define L(x) extern const char *const SGLanguage_##x[];
L(de) L(es) L(fr) L(it) L(ja) L(ko) L(nl) L(pl) L(pt_BR) L(ru) L(vi) L(zh_Hans)
int main(void) {
    @autoreleasepool {
        struct { const char *name; const char *const *pairs; } all[] = {{"pt-BR", SGLanguage_pt_BR}, {"de", SGLanguage_de}, {"es", SGLanguage_es}, {"fr", SGLanguage_fr},
            {"it", SGLanguage_it}, {"ja", SGLanguage_ja}, {"ko", SGLanguage_ko}, {"nl", SGLanguage_nl}, {"pl", SGLanguage_pl}, {"ru", SGLanguage_ru}, {"vi", SGLanguage_vi}, {"zh-Hans", SGLanguage_zh_Hans}};
        NSString *source = [NSString stringWithContentsOfFile:@"tweak/Sources/Shared/LiveActivity/LiveActivity.x" encoding:NSUTF8StringEncoding error:nil];
        NSRange from = [source rangeOfString:@"static NSString *sleepTimerText"], to = [source rangeOfString:@"@interface SGLiveActivityWatcher"];
        NSString *part = [source substringWithRange:NSMakeRange(from.location, to.location - from.location)];
        NSMutableArray *words = [NSMutableArray arrayWithObject:@"Spotify is not ready yet. Play a song, then try again."];
        [[NSRegularExpression regularExpressionWithPattern:@"SGL\\(@\"([^\"]+)\"\\)" options:0 error:nil] enumerateMatchesInString:part options:0 range:NSMakeRange(0, part.length)
            usingBlock:^(NSTextCheckingResult *m, NSMatchingFlags f, BOOL *s) { [words addObject:[part substringWithRange:[m rangeAtIndex:1]]]; }];
        int bad = words.count == 12 ? 0 : 1;
        for (int i = 0; i < 12; i++) {
            NSMutableDictionary *table = [NSMutableDictionary dictionary];
            for (const char *const *p = all[i].pairs; *p; p += 2) table[@(p[0])] = @(p[1]);
            for (NSString *english in words) {
                NSString *text = table[english];
                if (!text || [text isEqualToString:english]) { bad++; printf("FAIL %s: %s\n", all[i].name, english.UTF8String); continue; }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wformat-nonliteral"
                if ([english containsString:@"%ld"]) text = [NSString stringWithFormat:text, 30L];
                else if ([english containsString:@"%@"]) text = [NSString stringWithFormat:text, @"Low Tide"];
#pragma clang diagnostic pop
                if ([text containsString:@"%"]) { bad++; printf("FAIL %s: unfilled\n", all[i].name); }
                printf("%s: %s\n", all[i].name, text.UTF8String);
            }
        }
        printf(bad ? "%d failed\n" : "all passed\n", bad);
        return bad ? 1 : 0;
    }
}
