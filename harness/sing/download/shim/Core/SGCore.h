// Stands in for tweak/Sources/Core/SGCore.h in the download check: SGSingModel.m needs only SGLog, here printed
// to stderr so the run shows it, and SGModelStore.m the two below.
#import <Foundation/Foundation.h>

#define SGLog(fmt, ...) fprintf(stderr, "[spotifyglass] %s\n", [NSString stringWithFormat:(fmt), ##__VA_ARGS__].UTF8String)
// The app language is English here, so a text is itself.
#define SGL(text) (text)
static inline NSString *SGErrorCode(NSError *error) { return [NSString stringWithFormat:@"%@ %ld", error.domain, (long)error.code]; }
