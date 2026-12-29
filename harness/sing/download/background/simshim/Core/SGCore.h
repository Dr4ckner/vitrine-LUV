// Stands in for tweak/Sources/Core/SGCore.h in sim.m: the log goes to the app's own file.
#import <UIKit/UIKit.h>
void SGHarnessLog(NSString *text);
#define SGLog(fmt, ...) SGHarnessLog([NSString stringWithFormat:(fmt), ##__VA_ARGS__])
// The app language is English here, so a text is itself.
#define SGL(text) (text)
static inline NSString *SGErrorCode(NSError *error) { return [NSString stringWithFormat:@"%@ %ld", error.domain, (long)error.code]; }
