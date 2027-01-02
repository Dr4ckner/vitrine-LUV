#import "SGShowCover.h"

// spotify.metadata.Show.cover_image, ImageGroup.image, Image.file_id and .width.
enum { kShowCover = 69, kGroupImage = 1, kImageFile = 1, kImageWidth = 3 };
// spotify.metadata.Episode.cover_image, an ImageGroup too.
enum { kEpisodeCover = 68, kRowWidth = 144 };
// spotify.metadata.Track.album and Album.cover_group.
enum { kTrackAlbum = 3, kAlbumCovers = 17 };
// spotify.metadata.Artist.portrait, .biography and .portrait_group, and Biography.portrait and .portrait_group. A portrait is
// one photo's sizes one after the other, a group the same in an ImageGroup (metadata.proto in 9.2.10's binary).
enum { kArtistPortrait = 11, kArtistBiography = 12, kArtistGroup = 17, kBiographyPortrait = 2, kBiographyGroup = 3 };

static NSString *idOf(NSData *file) {
    if (file.length != 20) return nil;
    NSMutableString *digits = [NSMutableString string];
    const uint8_t *bytes = file.bytes;
    for (NSUInteger i = 0; i < file.length; i++) [digits appendFormat:@"%02x", bytes[i]];
    return digits;
}

// Of the images at `number`, the narrowest of `width` pixels or more, else the widest.
static NSString *imageIn(NSArray<SGPBField *> *images, uint32_t number, uint64_t width) {
    NSData *file = nil;
    uint64_t best = 0;
    for (SGPBField *image in images) {
        if (image.number != number || image.wire != 2) continue;
        NSArray<SGPBField *> *fields = SGPBParse(image.payload);
        NSData *candidate = SGPBFirst(fields, kImageFile).payload;
        uint64_t wide = SGPBFirst(fields, kImageWidth).varint / 2;   // a sint32
        BOOL better = best < width ? wide > best : wide >= width && wide < best;
        if (candidate.length != 20 || (file && !better)) continue;
        file = candidate;
        best = wide;
    }
    return idOf(file);
}

static NSString *pictureIn(NSData *group, uint64_t width) {
    return imageIn(SGPBParse(group), kGroupImage, width);
}

NSString *SGShowCoverIn(NSData *reply) {
    __block NSString *cover = nil;
    SGMetadataEach(reply, ^(NSString *uri, uint64_t kind, NSArray<SGPBField *> *message) {
        if (kind == SGMetadataShow && !cover) cover = pictureIn(SGPBFirst(message, kShowCover).payload, UINT64_MAX);
    });
    return cover;
}

NSString *SGEpisodeCoverIn(NSArray<SGPBField *> *episode) {
    return pictureIn(SGPBFirst(episode, kEpisodeCover).payload, kRowWidth);
}

NSString *SGTrackCoverIn(NSArray<SGPBField *> *track) {
    NSArray<SGPBField *> *album = SGPBParse(SGPBFirst(track, kTrackAlbum).payload);
    NSArray<SGPBField *> *covers = SGPBParse(SGPBFirst(album, kAlbumCovers).payload);
    return idOf(SGPBFirst(SGPBParse(SGPBFirst(covers, kGroupImage).payload), kImageFile).payload);
}

NSArray<NSString *> *SGArtistPhotosIn(NSArray<SGPBField *> *artist) {
    NSMutableArray<NSString *> *photos = [NSMutableArray array];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    void (^take)(NSString *) = ^(NSString *photo) {
        // Every size of one picture shares its last 24 digits; the first 16 are the size.
        NSString *which = photo.length == 40 ? [photo substringFromIndex:16] : nil;
        if (!photo || !which || [seen containsObject:which]) return;
        [seen addObject:which];
        [photos addObject:photo];
    };
    // The groups at `group`, or where there is none the one photo whose sizes are at `portrait`.
    void (^among)(NSArray<SGPBField *> *, uint32_t, uint32_t) = ^(NSArray<SGPBField *> *fields, uint32_t group, uint32_t portrait) {
        NSUInteger before = photos.count;
        for (SGPBField *field in fields) if (field.number == group && field.wire == 2) take(pictureIn(field.payload, UINT64_MAX));
        if (photos.count == before) take(imageIn(fields, portrait, UINT64_MAX));
    };
    among(artist, kArtistGroup, kArtistPortrait);
    for (SGPBField *field in artist) {
        if (field.number == kArtistBiography && field.wire == 2) among(SGPBParse(field.payload), kBiographyGroup, kBiographyPortrait);
    }
    return photos;
}
