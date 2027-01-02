// A line of lyrics as a short video for the lock screen's full-screen artwork (LyricsArtwork.x): the
// line, and the next one dimmed under it, over the cover blurred, in a design of its own, or over the moving artwork. Core Graphics, Core Text, Core Image
// and AVFoundation only, so harness/lyrics-clip renders the same files on the Mac.
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, SGLyricsClipStyle) {
    SGLyricsClipStill = 0,   // one frame, held
    SGLyricsClipAnimated,    // the cover breathes behind the words, in a loop
    // Stills too, so each costs what Still costs.
    SGLyricsClipPoster,      // large bold words on a flat color of the cover
    SGLyricsClipRecord,      // the cover as a record above serif words, on a near-black field
    SGLyricsClipChat,        // the line a sent message, the next one a received one
    SGLyricsClipMusic,       // the way the Music app sets lyrics: large bold words from a fixed place down, the lines
                             // after it dimmed and more out of focus the further they are, on the cover's own colors
};

// The 3:4 size of a clip `pixels` wide, both sides a multiple of 16 for the encoder.
CGSize SGLyricsClipSize(CGFloat pixels);
// What `style` puts behind the words, made once per track: the cover blurred and darkened for Still and
// Animated, the design's own field for the others. A NULL cover leaves a plain one.
CGImageRef SGLyricsClipBackdrop(CGImageRef cover, CGSize size, SGLyricsClipStyle style) CF_RETURNS_RETAINED;
// How many of the lines to come Music has room for at most.
extern const NSInteger SGLyricsClipMusicComing;
// The clip's first frame, for the lock screen's preview image. `line` or `next` may be nil. For Music, `next` is the
// lines to come, one a row (SGLyricsClipMusicComing of them); the ones that do not fit are left out.
CGImageRef SGLyricsClipFrame(CGImageRef backdrop, NSString *line, NSString *next, CGSize size, SGLyricsClipStyle style) CF_RETURNS_RETAINED;
// Writes the clip as H.264 to `file`, replacing it, and returns once it is written; NO if it was not.
BOOL SGLyricsClipWrite(NSURL *file, CGImageRef backdrop, NSString *line, NSString *next, CGSize size, SGLyricsClipStyle style);

// The words over moving artwork instead: `motion` is a local video, played from `from` seconds into the
// song, taken round its length, for `seconds`, round its end as often as needed; when the video is no
// longer than that, the whole of it, turned to start there, so the lock screen's loop has no seam. The
// line sung last shows dimmed above the line. Music keeps its own design, with no line above and `next` as for
// SGLyricsClipFrame; every other style is drawn as Still. Written at the largest 3:4 cut of the video, about its
// middle, at the video's frame rate up to 30 fps. NO for a video stood on its side by its transform, or
// one that does not read. Blocks, so never on the main queue.
BOOL SGLyricsClipWriteOverMotion(NSURL *file, NSURL *motion, NSString *previous, NSString *line, NSString *next,
                                 double from, double seconds, SGLyricsClipStyle style);
// The end of a line's artwork ID, so a clip kept under it is the one wanted: the style, which a clip falling
// back to the cover is drawn in, and with moving artwork m and the first 16 characters of its file's name (the
// store names files by a SHA-1 of their address), so another video for the track redraws the line showing.
NSString *SGLyricsClipLook(NSURL *motion, SGLyricsClipStyle style);
// That clip's first frame, for the preview image, NULL where the clip would not be written.
CGImageRef SGLyricsClipMotionFrame(NSURL *motion, NSString *previous, NSString *line, NSString *next, double from,
                                   SGLyricsClipStyle style) CF_RETURNS_RETAINED;
