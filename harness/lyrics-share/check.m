// Share Lyrics' choice, the text a line is copied as and the picture, on lines made up here.
#import "Redesigned/Lyrics/LyricsCards.h"
#import "Redesigned/Lyrics/LyricsShare.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Settings/SGPageStyle.h"

// What the picker takes from the rest of the mod; nothing here opens it.
const CGFloat SGRRadiusThumb = 6;
UIColor *SGRPrimary(void) { return UIColor.whiteColor; }
UIColor *SGRSecondary(void) { return [UIColor colorWithWhite:1 alpha:0.65]; }
UIColor *SGRTertiary(void) { return [UIColor colorWithWhite:1 alpha:0.4]; }
UIColor *SGRAccent(void) { return UIColor.greenColor; }
UIColor *SGRNeutralField(void) { return UIColor.blackColor; }
BOOL SGRedesignAvailable(void) { return YES; }
CGFloat SGRSheetCornerRadius(void) { return 0; }
void SGPresentDark(UIViewController *controller) {}
void SGPresentAfterMenu(UIViewController *controller) {}
void SGShareFile(NSURL *file, UIActivityViewControllerCompletionWithItemsHandler done) {}
void SGShowNotice(UIViewController *owner, NSString *title, NSString *message) {}
UITableViewCell *SGDequeueCell(UITableView *table, NSString *identifier) { return nil; }
void SGCheckCell(UITableViewCell *cell, BOOL checked, UIColor *color) {}
void SGLogWrite(NSString *message) {}
UIImage *SGRNowPlayingArtwork(NSString **trackURI, NSString **identity) { return nil; }
SPTPlayerState *SGPlayerState(void) { return nil; }
NSString *SGURIString(id uri) { return nil; }
SPTPlayerTrack *SGKaraokeTrackFor(NSString *trackID) { return nil; }
@implementation SGRPalette
+ (void)paletteForImage:(UIImage *)image request:(SGRPaletteRequest)request completion:(void (^)(SGRPalette *palette))completion {}
+ (void)tintForImage:(UIImage *)image surface:(UIColor *)surface strong:(BOOL)strong completion:(void (^)(UIColor *tint))completion {}
@end

static int failed;
static void check(BOOL ok, NSString *what) {
    if (ok) return;
    failed++;
    printf("FAIL %s\n", what.UTF8String);
}

// How much of a strip of the picture, in its pixels, is light.
static NSUInteger lightIn(UIImage *image, CGRect strip) {
    CGImageRef part = CGImageCreateWithImageInRect(image.CGImage, strip);
    size_t width = CGImageGetWidth(part), height = CGImageGetHeight(part);
    NSMutableData *pixels = [NSMutableData dataWithLength:width * height];
    CGColorSpaceRef gray = CGColorSpaceCreateDeviceGray();
    CGContextRef context = CGBitmapContextCreate(pixels.mutableBytes, width, height, 8, width, gray, (CGBitmapInfo)kCGImageAlphaNone);
    CGContextDrawImage(context, CGRectMake(0, 0, width, height), part);
    NSUInteger light = 0;
    for (NSUInteger i = 0; i < pixels.length; i++) light += ((const uint8_t *)pixels.bytes)[i] > 200;
    CGContextRelease(context);
    CGColorSpaceRelease(gray);
    CGImageRelease(part);
    return light;
}

static UIImage *card(SGRCardLook look, NSArray<NSString *> *lines, NSString *title, NSString *artist, UIImage *cover, UIColor *ground) {
    return SGRCardPicture(look, lines, title, artist, cover, nil, SGRCardBackdrop(cover), ground, (SGRCardType){26, UIFontWeightBold, NSTextAlignmentLeft});
}

int main(int argc, char **argv) {
    @autoreleasepool {
        SGKaraokeLine *line = SGKaraokeStaticLines(@[@"Paper boats across the kitchen floor"]).firstObject;
        check([SGRLyricsCopyText(line, YES) isEqualToString:@"Paper boats across the kitchen floor"], @"no translation, nothing added");
        line.translation = @"Barcos de papel por la cocina";
        check([SGRLyricsCopyText(line, NO) isEqualToString:@"Paper boats across the kitchen floor"], @"a hidden translation is left out");
        check([SGRLyricsCopyText(line, YES) isEqualToString:@"Paper boats across the kitchen floor\nBarcos de papel por la cocina"], @"a shown one is under the line");

        NSMutableIndexSet *chosen = [NSMutableIndexSet indexSet];
        for (NSUInteger row = 0; row < SGRLyricsShareMost; row++) check(SGRLyricsShareToggle(chosen, row * 2), @"a line is taken in");
        check(!SGRLyricsShareToggle(chosen, 1) && chosen.count == SGRLyricsShareMost, @"one more than the most is not");
        check(SGRLyricsShareToggle(chosen, 4) && ![chosen containsIndex:4], @"a chosen line comes out at the most");
        check(SGRLyricsShareToggle(chosen, 1) && [chosen containsIndex:1], @"and leaves room for another");

        UIImage *cover = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(300, 200)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [UIColor.systemOrangeColor setFill];
            [context fillRect:CGRectMake(0, 0, 300, 200)];
            [UIColor.systemPurpleColor setFill];
            [context fillRect:CGRectMake(100, 50, 100, 100)];
        }];
        UIColor *ground = [UIColor colorWithRed:0.25 green:0.12 blue:0.3 alpha:1];
        UIImage *one = card(SGRCardLookOriginal, @[@"A short line"], @"A Made Up Song", @"Nobody", cover, ground);
        UIImage *most = card(SGRCardLookOriginal, @[@"Paper boats across the kitchen floor", @"And the kettle singing slow", @"שורה קצרה שהמצאנו כאן",
                                        @"I left the porch light on for the moths", @"They never asked me where I go"],
                                      @"A Made Up Song With a Title Much Too Long for One Row", @"Nobody, Somebody Else and Another", cover, ground);
        UIImage *bare = card(SGRCardLookOriginal, @[@"שורה קצרה"], nil, nil, nil, ground);
        check(CGImageGetWidth(one.CGImage) == 1080 && CGImageGetWidth(most.CGImage) == 1080, @"1080 pixels wide");
        check(one.size.height == one.size.width && most.size.height > one.size.height + 80, @"square, and taller where its lines need it");
        CGFloat top = 300, tall = CGImageGetHeight(bare.CGImage) - top - 192;   // over the mark
        check(lightIn(bare, CGRectMake(540, top, 540, tall)) > 0 && lightIn(bare, CGRectMake(0, top, 540, tall)) == 0, @"a right to left line keeps to the right");
        check(lightIn(one, CGRectMake(0, top, 540, tall)) > 0, @"a left to right one starts at the left");
        // The mark is all there, with nothing light under it.
        CGFloat bottom = CGImageGetHeight(most.CGImage);
        check(lightIn(most, CGRectMake(0, bottom - 60, 1080, 60)) == 0 && lightIn(most, CGRectMake(0, bottom - 135, 1080, 70)) > 0, @"the mark is not cut");
        // The other looks have one height, whatever they hold, and stand without a cover.
        for (NSInteger look = SGRCardLookCover; look < SGRCardLookCount; look++) {
            for (UIImage *art in @[cover, NSNull.null]) {
                UIImage *picture = card(look, @[@"Paper boats across the kitchen floor", @"And the kettle singing slow", @"I left the porch light on for the moths",
                                                @"They never asked me where I go", @"Incomprehensibilities"], @"A Made Up Song", @"Nobody", (id)art == NSNull.null ? nil : art, ground);
                check(CGImageGetWidth(picture.CGImage) == 1080 && CGImageGetHeight(picture.CGImage) == 1080, [NSString stringWithFormat:@"look %ld is 1080 square", (long)look]);
                if (argc > 1) [UIImagePNGRepresentation(picture) writeToFile:[@(argv[1]) stringByAppendingFormat:@"/look-%ld%@.png", (long)look, (id)art == NSNull.null ? @"-bare" : @""] atomically:YES];
            }
        }
        // The color changes the looks that offer one alone, and the photo those that stand on one.
        UIImage *photo = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(200, 200)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [UIColor.systemTealColor setFill];
            [context fillRect:CGRectMake(0, 0, 200, 200)];
        }];
        for (NSInteger look = 0; look < SGRCardLookCount; look++) {
            NSData *(^drawn)(UIColor *, UIImage *) = ^(UIColor *color, UIImage *on) {
                SGRCardType type = {.size = 26, .weight = UIFontWeightBold, .alignment = NSTextAlignmentLeft, .picked = YES};
                return UIImagePNGRepresentation(SGRCardPicture(look, @[@"A short line"], @"A Made Up Song", @"Nobody", cover, on, SGRCardBackdrop(on ?: cover), color, type));
            };
            NSData *usual = drawn(ground, nil);
            BOOL byColor = ![usual isEqualToData:drawn(UIColor.systemRedColor, nil)], byPhoto = ![usual isEqualToData:drawn(ground, photo)];
            check(byColor == SGRLookTakesColor(look), [NSString stringWithFormat:@"look %ld changes with the color only where it is offered", (long)look]);
            check(byPhoto == SGRLookTakesPhoto(look), [NSString stringWithFormat:@"look %ld changes with the photo only where it is offered", (long)look]);
        }
        if (argc > 1) {
            NSURL *folder = [NSURL fileURLWithPath:@(argv[1])];
            NSError *error;
            [UIImagePNGRepresentation(one) writeToURL:[folder URLByAppendingPathComponent:@"one.png"] options:0 error:&error];
            check([UIImagePNGRepresentation(most) writeToURL:[folder URLByAppendingPathComponent:@"most.png"] options:0 error:&error],
                  [NSString stringWithFormat:@"the pictures are written: %@", error]);
        }
        if (!failed) printf("share lyrics: all checks pass\n");
        return failed;
    }
}
