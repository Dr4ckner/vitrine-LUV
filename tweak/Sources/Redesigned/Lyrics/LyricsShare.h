// Share Lyrics: a sheet to choose lines of the song in, and a picture of them with the song's cover, title and artist
// for the system share sheet. Spotify's own picker comes first (SpotifyShare.m). This one is for
// where that has no button to open it: it works from the lines on the page, wherever they came from.
//
// Main thread only.
#import <UIKit/UIKit.h>
#import "Shared/Lyrics/Lyrics.h"
#import "LyricsCards.h"

@class SPTPlayerTrack;

// How many lines one picture takes.
enum { SGRLyricsShareMost = 5 };

// Opens the picker over the top controller, after the menu it was picked from. `lines` are the ones with words,
// `chosen` the one it starts on, nil for none.
void SGRShareLyrics(NSArray<SGKaraokeLine *> *lines, SGKaraokeLine *chosen, NSString *trackID);

// How a card looks: what the editor's controls set.
@interface SGRCardStyle : NSObject
@property (nonatomic) SGRCardLook look;
@property (nonatomic) SGRCardType type;
@property (nonatomic, strong) UIColor *ground;
@property (nonatomic, strong) UIColor *own;   // the color offered first, which an unpicked ground has: the cover's, or that of Spotify's card
@property (nonatomic, readonly) BOOL plain;   // nothing chosen: the original look with its own type and color
@property (nonatomic, strong) UIImage *photo;  // what the looks on a photo stand on, nil for the song's cover
@property (nonatomic) BOOL colored;           // whether the color was picked rather than taken from the cover
- (instancetype)initWithCover:(UIImage *)cover;
@end

// The editor alone, for the card on Spotify's share screen (SpotifyShareCards.x): it opens on `style` and hands back the
// one chosen as Done is tapped. `artists` are the song's, whose photos it offers next to the cover.
void SGRStyleLyricsCard(NSArray<NSString *> *texts, NSString *song, NSString *artist, NSArray<NSString *> *artists, UIImage *cover, SGRCardStyle *style, void (^done)(SGRCardStyle *style));

// A line as text, its translation under it when that is shown.
NSString *SGRLyricsCopyText(SGKaraokeLine *line, BOOL translated);
// Every artist of the song, as Spotify's own card names them; empty for none.
NSString *SGRLyricsArtists(SPTPlayerTrack *track);
// Their addresses, the same way.
NSArray<NSString *> *SGRLyricsArtistURIs(SPTPlayerTrack *track);
// Takes `row` into the choice or out of it. NO, and no change, for one more than a picture takes.
BOOL SGRLyricsShareToggle(NSMutableIndexSet *chosen, NSUInteger row);
