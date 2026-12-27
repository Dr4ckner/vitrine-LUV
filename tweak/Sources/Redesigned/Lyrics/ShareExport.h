// Puts the mod's card in place of Spotify's in what Spotify hands to another app. Spotify makes its picture of the card
// before a look is picked, so the look on the card alone never reached a story.
#import <UIKit/UIKit.h>

// `value` with the card in it: a picture as an image, its file's bytes or those as base 64. nil when it is no picture.
id SGRShareSwappedPicture(id value, UIImage *card);
// The items of a pasteboard with the card as every story's sticker; the same array when there is none to change.
NSArray<NSDictionary<NSString *, id> *> *SGRShareSwappedItems(NSArray<NSDictionary<NSString *, id> *> *items, UIImage *card);
// The bytes for one pasteboard type; the same when there is nothing to change.
NSData *SGRShareSwappedData(NSData *data, NSString *type, UIImage *card);
