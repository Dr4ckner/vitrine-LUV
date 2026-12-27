#import "Core/SGCore.h"
#import "ShareExport.h"

// What 9.2.10's binary names: Instagram, Facebook and Snapchat take a sticker under a key of their own, a WhatsApp status
// one object with the picture in it.
static NSString *const kSticker = @"stickerImage", *const kStatus = @"com.whatsapp.media-share-external.data";

static NSData *fileOf(UIImage *card) {
    static UIImage *last;
    static NSData *file;
    if (card != last) {
        file = UIImagePNGRepresentation(card);
        last = card;
    }
    return file;
}

id SGRShareSwappedPicture(id value, UIImage *card) {
    if ([value isKindOfClass:UIImage.class]) return card;
    if ([value isKindOfClass:NSData.class]) return [UIImage imageWithData:value] ? fileOf(card) : nil;
    if ([value isKindOfClass:NSString.class] && [value length] > 100) {
        NSData *data = [[NSData alloc] initWithBase64EncodedString:value options:NSDataBase64DecodingIgnoreUnknownCharacters];
        return data && [UIImage imageWithData:data] ? [fileOf(card) base64EncodedStringWithOptions:0] : nil;
    }
    return nil;
}

// The status' object, whose card is in front of a color or a video, or else is the whole of it.
static NSDictionary *swappedStatus(NSDictionary *status, UIImage *card) {
    for (NSString *key in @[@"foreground_media", @"background_media"]) {
        id swapped = SGRShareSwappedPicture(status[key], card);
        if (!swapped) continue;
        NSMutableDictionary *changed = [status mutableCopy];
        changed[key] = swapped;
        return changed;
    }
    return nil;
}

NSData *SGRShareSwappedData(NSData *data, NSString *type, UIImage *card) {
    if ([type hasSuffix:kSticker]) return SGRShareSwappedPicture(data, card) ?: data;
    if (![type isEqualToString:kStatus] || ![data isKindOfClass:NSData.class]) return data;
    NSPropertyListFormat format = NSPropertyListBinaryFormat_v1_0;
    id status = [NSPropertyListSerialization propertyListWithData:data options:0 format:&format error:nil];
    BOOL list = [status isKindOfClass:NSDictionary.class];
    if (!list) status = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    NSDictionary *changed = [status isKindOfClass:NSDictionary.class] ? swappedStatus(status, card) : nil;
    SGLog(@"lyrics share: a status as %@, %@", list ? @"a property list" : status ? @"JSON" : @"something else", changed ? @"with the look" : @"left as it is");
    if (!changed) return data;
    return (list ? [NSPropertyListSerialization dataWithPropertyList:changed format:format options:0 error:nil]
                 : [NSJSONSerialization dataWithJSONObject:changed options:0 error:nil]) ?: data;
}

NSArray<NSDictionary<NSString *, id> *> *SGRShareSwappedItems(NSArray<NSDictionary<NSString *, id> *> *items, UIImage *card) {
    NSMutableArray *all = [NSMutableArray array];
    BOOL any = NO;
    for (NSDictionary *item in items) {
        NSMutableDictionary *changed = [item mutableCopy];
        for (NSString *type in item) {
            id value = item[type], swapped = nil;
            if ([type hasSuffix:kSticker]) swapped = SGRShareSwappedPicture(value, card);
            else if ([type isEqualToString:kStatus]) swapped = [value isKindOfClass:NSDictionary.class] ? swappedStatus(value, card) : SGRShareSwappedData(value, type, card);
            if (!swapped || swapped == value) continue;
            changed[type] = swapped;
            any = YES;
        }
        [all addObject:changed];
    }
    return any ? all : items;
}
