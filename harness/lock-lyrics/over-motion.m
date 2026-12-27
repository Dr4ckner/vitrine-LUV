// Stand-ins for SGLyricsClip.m's two functions over moving artwork, which this check never offers. They are apart from
// main.m, without SGLyricsClip.h, as build.sh also compiles older sources, where the two take one argument less.
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

BOOL SGLyricsClipWriteOverMotion(void) { return NO; }
CGImageRef SGLyricsClipMotionFrame(void) { return NULL; }
