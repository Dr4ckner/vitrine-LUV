#import "Redesigned/Kit/SGRTokens.h"
#import "Shared/Lyrics/KaraokeLines.h"
#import "LyricsCards.h"
#import <CoreImage/CoreImage.h>
#import <CoreText/CoreText.h>

// In points: a card is drawn 360 wide at three pixels to the point.
static const CGFloat kWide = 360, kScale = 3, kSide = 24, kCorner = 18, kThumb = 56, kGap = 12, kLineGap = 8, kMark = 20, kWordsLeast = 10;

static CGFloat luminance(CGFloat red, CGFloat green, CGFloat blue) {
    CGFloat (^linear)(CGFloat) = ^CGFloat(CGFloat part) { return part <= 0.04045 ? MAX(part, 0) / 12.92 : pow((part + 0.055) / 1.055, 2.4); };
    return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue);
}

// Whether black reads better on the color than white does, by WCAG's contrast: the two are even at a luminance of 0.179.
static BOOL isLight(UIColor *color) {
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    return [color getRed:&red green:&green blue:&blue alpha:&alpha] && luminance(red, green, blue) > 0.179;
}

UIColor *SGRCardShade(UIColor *color, CGFloat brightness, CGFloat saturation) {
    CGFloat hue = 0, vivid = 0, bright = 0, alpha = 0;
    if (![color getHue:&hue saturation:&vivid brightness:&bright alpha:&alpha]) return color;
    return [UIColor colorWithHue:hue saturation:MIN(1, vivid * saturation) brightness:brightness alpha:1];
}

static void drawFilling(UIImage *image, CGRect box) {
    if (image.size.width <= 0 || image.size.height <= 0) return;
    CGFloat fill = MAX(box.size.width / image.size.width, box.size.height / image.size.height);
    CGSize size = CGSizeMake(image.size.width * fill, image.size.height * fill);
    [image drawInRect:CGRectMake(CGRectGetMidX(box) - size.width / 2, CGRectGetMidY(box) - size.height / 2, size.width, size.height)];
}

static void drawClipped(UIImage *image, UIBezierPath *shape) {
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSaveGState(context);
    [shape addClip];
    drawFilling(image, shape.bounds);
    CGContextRestoreGState(context);
}

// `image` over the whole of a bitmap `side` pixels across, for its pixels to be read. The caller releases it.
static CGContextRef bitmapOf(UIImage *image, size_t side) CF_RETURNS_RETAINED;
static CGContextRef bitmapOf(UIImage *image, size_t side) {
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(NULL, side, side, 8, side * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!context) return NULL;
    CGContextSetInterpolationQuality(context, kCGInterpolationMedium);
    // UIKit draws from the top down.
    CGContextTranslateCTM(context, 0, side);
    CGContextScaleCTM(context, 1, -1);
    UIGraphicsPushContext(context);
    drawFilling(image, CGRectMake(0, 0, side, side));
    UIGraphicsPopContext();
    return context;
}

UIColor *SGRCardColorOf(UIImage *cover) {
    CGContextRef context = cover ? bitmapOf(cover, 1) : NULL;
    if (!context) return nil;
    const uint8_t *pixel = CGBitmapContextGetData(context);
    UIColor *color = [UIColor colorWithRed:pixel[0] / 255.0 green:pixel[1] / 255.0 blue:pixel[2] / 255.0 alpha:1];
    CGContextRelease(context);
    return color;
}

UIImage *SGRCardBackdrop(UIImage *cover) {
    static const size_t kPixels = 128;
    static const CGFloat kRadius = 14, kVivid = 1.45, kBrightest = 0.16;
    CGContextRef small = cover ? bitmapOf(cover, kPixels) : NULL;
    if (!small) return nil;
    CGImageRef sharp = CGBitmapContextCreateImage(small);
    CGContextRelease(small);
    if (!sharp) return nil;
    static CIContext *renderer;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ renderer = [CIContext contextWithOptions:nil]; });
    CIImage *input = [CIImage imageWithCGImage:sharp];
    CIImage *soft = [[[input imageByClampingToExtent] imageByApplyingFilter:@"CIGaussianBlur" withInputParameters:@{kCIInputRadiusKey: @(kRadius)}]
        imageByApplyingFilter:@"CIColorControls" withInputParameters:@{kCIInputSaturationKey: @(kVivid)}];
    CGImageRef blurred = [renderer createCGImage:soft fromRect:input.extent];
    CGImageRelease(sharp);
    if (!blurred) return nil;
    CGContextRef bitmap = bitmapOf([UIImage imageWithCGImage:blurred], kPixels);
    CGImageRelease(blurred);
    if (!bitmap) return nil;

    // All of it darkened alike, until its brightest spot keeps white words at 5:1.
    uint8_t *pixels = CGBitmapContextGetData(bitmap);
    size_t row = CGBitmapContextGetBytesPerRow(bitmap);
    CGFloat most = -1, red = 0, green = 0, blue = 0;
    for (size_t y = 0; y < kPixels; y++) {
        for (size_t x = 0; x < kPixels; x++) {
            const uint8_t *pixel = pixels + y * row + x * 4;
            CGFloat bright = 0.2126 * pixel[0] + 0.7152 * pixel[1] + 0.0722 * pixel[2];
            if (bright <= most) continue;
            most = bright;
            red = pixel[0] / 255.0;
            green = pixel[1] / 255.0;
            blue = pixel[2] / 255.0;
        }
    }
    CGFloat keep = 0.9;
    while (keep > 0.05 && luminance(red * keep, green * keep, blue * keep) > kBrightest) keep -= 0.02;
    for (size_t y = 0; y < kPixels; y++) {
        for (size_t x = 0; x < kPixels; x++) {
            for (size_t part = 0; part < 3; part++) pixels[y * row + x * 4 + part] *= keep;
        }
    }
    CGImageRef dark = CGBitmapContextCreateImage(bitmap);
    CGContextRelease(bitmap);
    UIImage *backdrop = dark ? [UIImage imageWithCGImage:dark] : nil;
    CGImageRelease(dark);
    return backdrop;
}

#pragma mark - the parts of a card

// A leading as good as 1, under which the lines have no room between them.
static const CGFloat kTight = 0.999;

// The lines, one under the other. Every second one takes `other` where that is given.
static NSAttributedString *wordsOf(NSArray<NSString *> *lines, UIColor *ink, UIColor *other, SGRCardType type, CGFloat leading) {
    NSMutableAttributedString *words = [NSMutableAttributedString new];
    [lines enumerateObjectsUsingBlock:^(NSString *line, NSUInteger i, BOOL *stop) {
        BOOL rightToLeft = SGKaraokeReadsRightToLeft(line);
        NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
        // Left and right are where a line starts and ends, so they change places for one read from the right.
        paragraph.alignment = type.alignment == NSTextAlignmentCenter ? NSTextAlignmentCenter
                            : (type.alignment == NSTextAlignmentRight) == rightToLeft ? NSTextAlignmentLeft : NSTextAlignmentRight;
        paragraph.baseWritingDirection = rightToLeft ? NSWritingDirectionRightToLeft : NSWritingDirectionLeftToRight;
        paragraph.lineHeightMultiple = leading;
        if (words.length) paragraph.paragraphSpacingBefore = leading < 1 ? 0 : kLineGap;
        [words appendAttributedString:[[NSAttributedString alloc] initWithString:words.length ? [@"\n" stringByAppendingString:line] : line attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:type.size weight:type.weight],
            NSForegroundColorAttributeName: i % 2 && other ? other : ink,
            NSParagraphStyleAttributeName: paragraph,
        }]];
    }];
    return words;
}

static CGFloat heightOf(NSAttributedString *words, CGFloat width) {
    return ceil([words boundingRectWithSize:CGSizeMake(width, CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin context:nil].size.height);
}

// How wide the longest word is: one wider than its line would be cut in two.
static CGFloat widestWord(NSArray<NSString *> *lines, SGRCardType type) {
    CGFloat widest = 0;
    NSDictionary *look = @{NSFontAttributeName: [UIFont systemFontOfSize:type.size weight:type.weight]};
    for (NSString *line in lines) {
        for (NSString *word in [line componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceCharacterSet]) widest = MAX(widest, [word sizeWithAttributes:look].width);
    }
    return widest;
}

// The words, smaller until they fit `room`; `tall` is what they take.
static NSAttributedString *fitted(NSArray<NSString *> *lines, UIColor *ink, UIColor *other, SGRCardType type, CGFloat leading, CGSize room, CGFloat *tall) {
    NSAttributedString *words = wordsOf(lines, ink, other, type, leading);
    *tall = heightOf(words, room.width);
    while (type.size > kWordsLeast && (*tall > room.height || widestWord(lines, type) > room.width)) {
        type.size--;
        words = wordsOf(lines, ink, other, type, leading);
        *tall = heightOf(words, room.width);
    }
    return words;
}

static void drawWords(NSAttributedString *words, CGRect box) {
    [words drawWithRect:box options:NSStringDrawingUsesLineFragmentOrigin context:nil];
}

// The font at which `text` fits `width`, no smaller than three quarters of `size`: past that its end gives way to an ellipsis.
static UIFont *fontFitting(NSString *text, CGFloat size, UIFontWeight weight, CGFloat width) {
    CGFloat least = size * 0.75;
    UIFont *font = [UIFont systemFontOfSize:size weight:weight];
    while (size - 0.5 >= least && [text sizeWithAttributes:@{NSFontAttributeName: font}].width > width) font = [UIFont systemFontOfSize:size -= 0.5 weight:weight];
    return font;
}

// The song over its artist, 42 high.
static void drawSong(NSString *title, NSString *artist, CGFloat x, CGFloat y, CGFloat width, UIColor *ink) {
    NSMutableParagraphStyle *oneLine = [NSMutableParagraphStyle new];
    oneLine.lineBreakMode = NSLineBreakByTruncatingTail;
    UIFont *over = fontFitting(title, 17, UIFontWeightSemibold, width), *under = fontFitting(artist, 15, UIFontWeightRegular, width);
    // A smaller title stands down on the artist.
    CGFloat down = 22 - MIN(22, ceil(over.lineHeight) + 1);
    [title drawInRect:CGRectMake(x, y + down, width, 22) withAttributes:@{
        NSFontAttributeName: over, NSForegroundColorAttributeName: ink, NSParagraphStyleAttributeName: oneLine}];
    [artist drawInRect:CGRectMake(x, y + 22, width, 20) withAttributes:@{
        NSFontAttributeName: under, NSForegroundColorAttributeName: [ink colorWithAlphaComponent:0.8], NSParagraphStyleAttributeName: oneLine}];
}

static NSDictionary *markType(UIColor *ink) {
    return @{NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightBold], NSForegroundColorAttributeName: ink};
}

static CGFloat markWidth(void) {
    return kMark + 6 + ceil([@"Spotify" sizeWithAttributes:markType(UIColor.whiteColor)].width);
}

// Where the song plays, as Spotify's own card says it. `under` is what the three bars let through.
static void drawMark(CGFloat x, CGFloat y, UIColor *ink, UIColor *under) {
    [ink setFill];
    [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(x, y, kMark, kMark)] fill];
    static const CGFloat bars[3][5] = {{0.22, 0.37, 0.80, 0.42, 0.085}, {0.25, 0.53, 0.75, 0.57, 0.07}, {0.28, 0.67, 0.69, 0.71, 0.058}};
    [under setStroke];
    for (int i = 0; i < 3; i++) {
        UIBezierPath *bar = [UIBezierPath bezierPath];
        [bar moveToPoint:CGPointMake(x + bars[i][0] * kMark, y + bars[i][1] * kMark)];
        [bar addQuadCurveToPoint:CGPointMake(x + bars[i][2] * kMark, y + bars[i][3] * kMark) controlPoint:CGPointMake(x + 0.55 * kMark, y + (bars[i][1] - 0.12) * kMark)];
        bar.lineWidth = bars[i][4] * kMark;
        bar.lineCapStyle = kCGLineCapRound;
        [bar stroke];
    }
    NSDictionary *type = markType(ink);
    [@"Spotify" drawAtPoint:CGPointMake(x + kMark + 6, y + (kMark - [@"Spotify" sizeWithAttributes:type].height) / 2) withAttributes:type];
}

// The foot three of the looks share: the song at one end, the mark at the other.
static void drawFoot(NSString *title, NSString *artist, CGFloat x, CGFloat tall, UIColor *ink, UIColor *under) {
    CGFloat mark = kWide - kSide - markWidth(), y = tall - kSide - 42;
    drawSong(title, artist, x, y, mark - kGap - x, ink);
    drawMark(mark, y + (42 - kMark) / 2, ink, under);
}

// The song and its artist in capitals on one row about `middle`, one over the other where that is too narrow, and the mark.
static void drawBar(NSString *title, NSString *artist, CGFloat middle) {
    NSString *song = title.localizedUppercaseString, *by = artist.localizedUppercaseString;
    NSDictionary *bold = @{NSFontAttributeName: [UIFont systemFontOfSize:14 weight:UIFontWeightBold], NSForegroundColorAttributeName: UIColor.whiteColor, NSKernAttributeName: @0.6};
    NSDictionary *plain = @{NSFontAttributeName: [UIFont systemFontOfSize:14], NSForegroundColorAttributeName: [UIColor colorWithWhite:1 alpha:0.8], NSKernAttributeName: @0.6};
    CGFloat mark = kWide - kSide - markWidth(), room = mark - kGap - kSide;
    CGSize one = [song sizeWithAttributes:bold], two = [by sizeWithAttributes:plain];
    if (one.width + 8 + two.width <= room) {
        [song drawAtPoint:CGPointMake(kSide, middle - one.height / 2) withAttributes:bold];
        [by drawAtPoint:CGPointMake(kSide + one.width + 8, middle - two.height / 2) withAttributes:plain];
    } else drawSong(song, by, kSide, middle - 21, room, UIColor.whiteColor);
    drawMark(mark, middle - kMark / 2, UIColor.whiteColor, UIColor.blackColor);
}

static UIImage *drawCard(CGFloat tall, BOOL square, UIColor *ground, void (^draw)(CGContextRef context, CGRect card)) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = kScale;
    format.opaque = NO;
    CGRect card = CGRectMake(0, 0, kWide, tall);
    return [[[UIGraphicsImageRenderer alloc] initWithSize:card.size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [[UIBezierPath bezierPathWithRoundedRect:card cornerRadius:square ? 0 : kCorner] addClip];
        [ground setFill];
        [context fillRect:card];
        CGContextSetInterpolationQuality(context.CGContext, kCGInterpolationHigh);
        draw(context.CGContext, card);
    }];
}

// From clear at `from` to `color` at `full`, and on to the foot.
static void drawFade(CGContextRef context, UIColor *color, CGFloat from, CGFloat full, CGRect card) {
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    NSArray *colors = @[(__bridge id)[color colorWithAlphaComponent:0].CGColor, (__bridge id)color.CGColor];
    CGGradientRef gradient = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, NULL);
    CGContextDrawLinearGradient(context, gradient, CGPointMake(0, from), CGPointMake(0, full), kCGGradientDrawsAfterEndLocation);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);
}

// How much of `veil` has to lie over the cover for white words to read at 4.5:1 on its brightest part.
static CGFloat veilOver(UIImage *cover, UIColor *veil) {
    static const size_t kPixels = 24;
    CGContextRef context = cover ? bitmapOf(cover, kPixels) : NULL;
    if (!context) return 0;
    const uint8_t *pixels = CGBitmapContextGetData(context);
    size_t row = CGBitmapContextGetBytesPerRow(context);
    CGFloat red = 0, green = 0, blue = 0, alpha = 0, need = 0.35;
    [veil getRed:&red green:&green blue:&blue alpha:&alpha];
    for (size_t y = 0; y < kPixels; y++) {
        for (size_t x = 0; x < kPixels; x++) {
            const uint8_t *pixel = pixels + y * row + x * 4;
            while (need < 0.9 && luminance(pixel[0] / 255.0 * (1 - need) + red * need, pixel[1] / 255.0 * (1 - need) + green * need,
                                           pixel[2] / 255.0 * (1 - need) + blue * need) > 0.183) need += 0.02;
        }
    }
    CGContextRelease(context);
    return need;
}

static void drawRecord(CGContextRef context, UIImage *cover, CGPoint middle, CGFloat radius) {
    CGContextSaveGState(context);
    CGContextSetShadowWithColor(context, CGSizeMake(0, 4), 16, [UIColor colorWithWhite:0 alpha:0.5].CGColor);
    [[UIColor colorWithWhite:0.06 alpha:1] setFill];
    [[UIBezierPath bezierPathWithArcCenter:middle radius:radius startAngle:0 endAngle:2 * M_PI clockwise:YES] fill];
    CGContextRestoreGState(context);
    // The grooves, and the two bands of light a record shows.
    for (CGFloat groove = radius * 0.40; groove < radius - 2; groove += 2.5) {
        UIBezierPath *ring = [UIBezierPath bezierPathWithArcCenter:middle radius:groove startAngle:0 endAngle:2 * M_PI clockwise:YES];
        ring.lineWidth = 0.6;
        [[UIColor colorWithWhite:1 alpha:0.06] setStroke];
        [ring stroke];
    }
    for (int side = 0; side < 2; side++) {
        CGFloat toward = -M_PI / 3 + side * M_PI;
        for (int step = 1; step <= 8; step++) {
            UIBezierPath *light = [UIBezierPath bezierPathWithArcCenter:middle radius:radius - 2 startAngle:toward - step * 0.04 endAngle:toward + step * 0.04 clockwise:YES];
            [light addLineToPoint:middle];
            [light closePath];
            [[UIColor colorWithWhite:1 alpha:0.018] setFill];
            [light fill];
        }
    }
    drawClipped(cover, [UIBezierPath bezierPathWithArcCenter:middle radius:radius * 0.34 startAngle:0 endAngle:2 * M_PI clockwise:YES]);
    [[UIColor colorWithWhite:0.06 alpha:1] setFill];
    [[UIBezierPath bezierPathWithArcCenter:middle radius:3 startAngle:0 endAngle:2 * M_PI clockwise:YES] fill];
}

#pragma mark - the strips

static const CGFloat kStripSide = 8, kStripGap = 3, kVerseGap = 8, kBar = 76, kBarOver = 12;

// The rows `line` breaks into at `width`.
static NSArray<NSString *> *rowsAt(NSString *line, NSDictionary *look, CGFloat width) {
    NSMutableArray<NSString *> *rows = [NSMutableArray array];
    CTTypesetterRef setter = CTTypesetterCreateWithAttributedString((__bridge CFAttributedStringRef)[[NSAttributedString alloc] initWithString:line attributes:look]);
    for (CFIndex from = 0; from < (CFIndex)line.length;) {
        CFIndex count = MAX(1, CTTypesetterSuggestLineBreak(setter, from, width));
        NSString *row = [[line substringWithRange:NSMakeRange(from, count)] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        if (row.length) [rows addObject:row];
        from += count;
    }
    CFRelease(setter);
    return rows;
}

// The same number of rows, as even as they get: a last word is not left on a strip alone.
static NSArray<NSString *> *evenRows(NSString *line, NSDictionary *look, CGFloat width) {
    NSArray<NSString *> *rows = rowsAt(line, look, width);
    if (rows.count < 2) return rows;
    for (CGFloat less = width * 0.95; less > width * 0.5; less -= width * 0.05) {
        NSArray<NSString *> *narrower = rowsAt(line, look, less);
        if (narrower.count > rows.count) break;
        rows = narrower;
    }
    return rows;
}

// Draws the lines on their strips up from `foot`, or with `draw` NO only says how high they stand.
static CGFloat strips(NSArray<NSString *> *lines, UIColor *paper, UIColor *ink, SGRCardType type, CGFloat width, CGFloat foot, BOOL draw) {
    NSDictionary *look = @{NSFontAttributeName: [UIFont systemFontOfSize:type.size weight:type.weight], NSForegroundColorAttributeName: ink};
    CGFloat text = ceil([look[NSFontAttributeName] lineHeight]), row = text + 4, tall = 0;
    NSMutableArray<NSArray<NSString *> *> *all = [NSMutableArray array];
    for (NSString *line in lines) {
        NSArray<NSString *> *rows = evenRows(line, look, width - 2 * kStripSide);
        [all addObject:rows];
        tall += (tall ? kVerseGap : 0) + rows.count * row + (rows.count - 1) * kStripGap;
    }
    if (!draw) return tall;
    CGFloat y = foot - tall;
    for (NSUInteger i = 0; i < lines.count; i++) {
        // Left and right are where a line starts and ends, so they change places for one read from the right.
        BOOL atRight = (type.alignment == NSTextAlignmentRight) != SGKaraokeReadsRightToLeft(lines[i]);
        for (NSString *words in all[i]) {
            CGFloat wide = ceil([words sizeWithAttributes:look].width) + 2 * kStripSide, spare = width - wide;
            CGFloat x = kSide + (type.alignment == NSTextAlignmentCenter ? spare / 2 : atRight ? spare : 0);
            [paper setFill];
            UIRectFill(CGRectMake(x, y, wide, row));
            [words drawAtPoint:CGPointMake(x + kStripSide, y + 2) withAttributes:look];
            y += row + kStripGap;
        }
        y += kVerseGap - kStripGap;
    }
    return tall;
}

#pragma mark - the cards

UIImage *SGRCardPicture(SGRCardLook look, NSArray<NSString *> *lines, NSString *title, NSString *artist, UIImage *cover, UIImage *photo, UIImage *backdrop, UIColor *ground, SGRCardType type) {
    const CGFloat inside = kWide - 2 * kSide, tall = round(kWide * (type.shape > 0 ? type.shape : SGRCardShape)), foot = tall - kSide - 42;
    if (!photo) photo = cover;
    // What the photo's looks put under white words: the photo's own color, dark.
    UIColor *deep = SGRCardShade((SGRLookTakesPhoto(look) ? SGRCardColorOf(photo) : nil) ?: ground, 0.13, 1.3);
    BOOL light = isLight(ground);
    UIColor *ink = light ? [UIColor colorWithWhite:0.05 alpha:1] : UIColor.whiteColor, *white = UIColor.whiteColor;
    CGFloat side = cover ? kSide + kThumb + kGap : kSide, wordsTall = 0;
    UIBezierPath *(^thumbAt)(CGFloat) = ^(CGFloat y) { return [UIBezierPath bezierPathWithRoundedRect:CGRectMake(kSide, y, kThumb, kThumb) cornerRadius:SGRRadiusThumb]; };

    switch (look) {
        case SGRCardLookCover: {
            type.size *= 0.92;
            NSAttributedString *words = fitted(lines, white, nil, type, 1, CGSizeMake(inside, foot - 20 - kSide), &wordsTall);
            CGFloat veil = veilOver(photo, deep);
            CGFloat top = foot - 20 - wordsTall;
            return drawCard(tall, type.square, deep, ^(CGContextRef context, CGRect card) {
                drawFilling(photo, card);
                // No darker than the words need, so the photo stays the picture; the foot goes on into the color.
                drawFade(context, [deep colorWithAlphaComponent:veil], top - 110, top, card);
                drawFade(context, [deep colorWithAlphaComponent:0.75], top + wordsTall * 0.6, tall, card);
                drawWords(words, CGRectMake(kSide, top, inside, wordsTall));
                drawFoot(title, artist, kSide, tall, white, deep);
            });
        }
        case SGRCardLookBlur: {
            CGFloat top = kSide + kThumb + 22, room = tall - kSide - kMark - 16 - top;
            NSAttributedString *words = fitted(lines, white, nil, type, 1, CGSizeMake(inside, room), &wordsTall);
            return drawCard(tall, type.square, deep, ^(CGContextRef context, CGRect card) {
                drawFilling(backdrop, card);
                [[deep colorWithAlphaComponent:0.12] setFill];
                UIRectFillUsingBlendMode(card, kCGBlendModeNormal);
                if (cover) drawClipped(cover, thumbAt(kSide));
                drawSong(title, artist, side, kSide + 7, kWide - kSide - side, white);
                drawWords(words, CGRectMake(kSide, top + (room - wordsTall) / 2, inside, wordsTall));
                drawMark(kSide, tall - kSide - kMark, white, deep);
            });
        }
        case SGRCardLookPoster: {
            NSMutableArray<NSString *> *capitals = [NSMutableArray array];
            for (NSString *line in lines) [capitals addObject:line.localizedUppercaseString];
            type.size *= 1.42;
            // The second color of the two the lines take in turns: lighter on a dark ground, deep on a light one.
            UIColor *first = light ? SGRCardShade(ground, 0.17, 1.3) : white, *second = light ? white : SGRCardShade(ground, 0.98, 0.45);
            // White on a light ground reads only as display type does, at 3:1; under that the lines keep one color.
            CGFloat red = 0, green = 0, blue = 0, alpha = 0;
            [ground getRed:&red green:&green blue:&blue alpha:&alpha];
            if (light && luminance(red, green, blue) > 0.30) second = nil;
            NSAttributedString *words = fitted(capitals, first, second, type, 0.86, CGSizeMake(inside, foot - 24 - kSide), &wordsTall);
            return drawCard(tall, type.square, ground, ^(CGContextRef context, CGRect card) {
                drawWords(words, CGRectMake(kSide, kSide - 4, inside, wordsTall));
                if (cover) drawClipped(cover, thumbAt(tall - kSide - kThumb + 7));
                drawFoot(title, artist, side, tall, first, ground);
            });
        }
        case SGRCardLookVinyl: {
            // Smaller the shorter the card, so the words keep their room.
            const CGFloat sleeve = MIN(176, MAX(96, 176 - (kWide * 1.25 - tall) * 0.75)), top = kSide + sleeve + 20;
            type.size *= 0.92;
            NSAttributedString *words = fitted(lines, white, nil, type, 1, CGSizeMake(inside, foot - 16 - top), &wordsTall);
            return drawCard(tall, type.square, deep, ^(CGContextRef context, CGRect card) {
                drawFilling(backdrop, card);
                [[deep colorWithAlphaComponent:0.25] setFill];
                UIRectFillUsingBlendMode(card, kCGBlendModeNormal);
                CGRect box = CGRectMake(kSide, kSide, sleeve, sleeve);
                drawRecord(context, cover, CGPointMake(CGRectGetMaxX(box) + 36, CGRectGetMidY(box)), sleeve / 2 - 4);
                CGContextSaveGState(context);
                CGContextSetShadowWithColor(context, CGSizeMake(3, 3), 14, [UIColor colorWithWhite:0 alpha:0.6].CGColor);
                [SGRCardShade(deep, 0.3, 0.8) setFill];
                UIRectFill(box);
                CGContextRestoreGState(context);
                if (cover) drawClipped(cover, [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:3]);
                drawWords(words, CGRectMake(kSide, top, inside, wordsTall));
                drawFoot(title, artist, kSide, tall, white, deep);
            });
        }
        case SGRCardLookStrips: {
            UIColor *paper = type.picked ? ground : white, *words = isLight(paper) ? [UIColor colorWithWhite:0.05 alpha:1] : white;
            // The strips stand on the photo's lower edge, a little over the bar.
            const CGFloat edge = tall - kBar, on = edge + kBarOver;
            type.size *= 0.88;
            while (type.size > kWordsLeast && (widestWord(lines, type) > inside - 2 * kStripSide || strips(lines, paper, words, type, inside, 0, NO) > on - kSide)) type.size--;
            SGRCardType fits = type;
            CGFloat red = 1, green = 1, blue = 1, alpha = 1;
            [(SGRCardColorOf(photo) ?: ground) getRed:&red green:&green blue:&blue alpha:&alpha];
            BOOL pale = photo && luminance(red, green, blue) > 0.6;
            return drawCard(tall, YES, UIColor.blackColor, ^(CGContextRef context, CGRect card) {
                CGRect top = CGRectMake(0, 0, kWide, edge);
                [deep setFill];
                UIRectFill(top);
                if (photo) drawClipped(photo, [UIBezierPath bezierPathWithRect:top]);
                // Only a pale photo is darkened, for white strips to stand out from it.
                if (pale) {
                    [[deep colorWithAlphaComponent:0.15] setFill];
                    UIRectFillUsingBlendMode(top, kCGBlendModeNormal);
                }
                strips(lines, paper, words, fits, inside, on, YES);
                drawBar(title, artist, (on + tall) / 2);
            });
        }
        default: {
            // At least as tall as the others and then as its lines, so only a word wider than the card makes them smaller.
            // Spotify's card has its words a little larger than these would be, further in, and its lines with no room between them.
            const CGFloat margin = 28, thumb = 44, inside = kWide - 2 * margin, beside = cover ? margin + thumb + kGap : margin;
            type.size *= 1.045;
            while (type.size > kWordsLeast && widestWord(lines, type) > inside) type.size--;
            NSAttributedString *words = wordsOf(lines, ink, nil, type, kTight);
            CGFloat top = margin + thumb + 20, high = heightOf(words, inside);
            const CGFloat full = MAX(tall, top + high + 20 + kMark + margin), mark = full - margin - kMark;
            return drawCard(full, type.square, ground, ^(CGContextRef context, CGRect card) {
                if (cover) drawClipped(cover, [UIBezierPath bezierPathWithRoundedRect:CGRectMake(margin, margin, thumb, thumb) cornerRadius:SGRRadiusThumb]);
                drawSong(title, artist, beside, margin + 1, kWide - margin - beside, ink);
                drawWords(words, CGRectMake(margin, top + (mark - 20 - top - high) / 2, inside, high));
                drawMark(margin, mark, ink, ground);
            });
        }
    }
}
