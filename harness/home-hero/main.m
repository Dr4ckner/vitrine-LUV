// Home with the cover at the top (Redesigned/Home/HomeHero.m) in an app of its own: the hooks of HomeTopPicks.x, HomeHeader.x,
// HomeSections.x, HomeHeadings.x and HomeCards.x run for real, over stand-ins that carry the names, the identifiers and the
// tree of Spotify's views as those files describe them. The covers are drawn for this. What this cannot tell is whether
// Spotify's own views still are as described: that takes Spotify.
//
// Launch words: `duo-closed`, `duo-open` (a window of that size and its safe area, scaled down to this phone's screen),
// `second` (the next cover, by the shelf's own snap), `down` (scrolled), `rtl`,
// `mosaic` (a playlist with four covers for one), `small` (no larger picture to be had), `swipes` (the covers swiped back and
// forth for 12 s, and what that took of the main thread; with `profile`, where). Settings go in as -key value.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Core/SGPrefs.h"
#import "Headers/SPTPlayer.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Home/HomeHero.h"

@interface SGHarnessSimpleCard : UIView
- (void)show:(NSString *)link title:(NSString *)title;
@end

#define NAMED(name) __attribute__((objc_runtime_name(name)))

extern NSUInteger HarnessCalls[SGRHomeProbeCount];
extern CFTimeInterval HarnessTime[SGRHomeProbeCount];
void HarnessProfileStart(void);   // profile.m
void HarnessProfileEnd(void);
static NSUInteger sectionsMeasured;
static NSMutableDictionary<NSString *, NSNumber *> *layoutTime;

static BOOL word(NSString *word) { return [NSProcessInfo.processInfo.arguments containsObject:word]; }

static UIImage *coverNamed(NSString *name) {
    return [UIImage imageWithContentsOfFile:[NSBundle.mainBundle pathForResource:name ofType:@"jpg" inDirectory:@"covers"]];
}

static NSArray<NSArray<NSString *> *> *albums(void) {   // the picture, the name, the artist
    return @[@[@"mare", @"Maré Alta", @"Lia Serrano"], @[@"serra", @"Serra Acima", @"Trio Ipê"], @[@"noturno", @"Noturno", @"Vale Negro"],
             @[@"volta", @"Volta.", @"Kaio Brandt"], @[@"pele", @"Pele", @"Dandara Reis"], @[@"flor", @"Flor de Vidro", @"Nina Alvorada"],
             @[@"domingo", @"Domingo Lento", @"Vários artistas"], @[@"liquido", @"Líquido", @"Orbe"], @[@"foco", @"Foco profundo", @"Vários artistas"],
             @[@"rodo", @"Rodoviária 82", @"Os Cometas"], @[@"treino", @"Treino", @"Vários artistas"], @[@"curtidas", @"Músicas Curtidas", @"Playlist"]];
}

#pragma mark - Spotify's pictures

// Answers for Spotify's embed and its pictures, whose id ends in the place in albums(): an album's cover at 640 pixels, and no
// original. With `small` nothing is to be had.
@interface Network : NSURLProtocol
@end
@implementation Network
+ (BOOL)canInitWithRequest:(NSURLRequest *)request { return [request.URL.scheme isEqualToString:@"https"]; }
+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request { return request; }
- (NSData *)answer {
    NSString *address = self.request.URL.absoluteString;
    if (word(@"small")) return nil;
    NSRange embed = [address rangeOfString:@"harness-"];
    if (embed.length) {
        NSString *name = [address substringFromIndex:NSMaxRange(embed)];
        NSUInteger index = [albums() indexOfObjectPassingTest:^BOOL(NSArray<NSString *> *album, NSUInteger i, BOOL *stop) { return [album[0] isEqualToString:name]; }];
        if (index == NSNotFound) return nil;
        return [NSJSONSerialization dataWithJSONObject:@{@"thumbnail_url": [NSString stringWithFormat:@"https://i.scdn.co/image/ab67616d00001e02%024lx", (unsigned long)index]} options:0 error:nil];
    }
    if (![address containsString:@"ab67616d0000b273"] || [address containsString:@"mosaic"]) return nil;
    unsigned long index = strtoul([address substringFromIndex:address.length - 8].UTF8String, NULL, 16);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    UIImage *cover = coverNamed(albums()[index % albums().count][0]);
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(640, 640) format:format] JPEGDataWithCompressionQuality:0.9 actions:^(UIGraphicsImageRendererContext *context) {
        [cover drawInRect:CGRectMake(0, 0, 640, 640)];
    }];
}
- (void)startLoading {
    NSData *data = [self answer];
    NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:self.request.URL statusCode:data ? 200 : 404 HTTPVersion:@"HTTP/1.1" headerFields:nil];
    [self.client URLProtocol:self didReceiveResponse:response cacheStoragePolicy:NSURLCacheStorageNotAllowed];
    if (data) [self.client URLProtocol:self didLoadData:data];
    [self.client URLProtocolDidFinishLoading:self];
}
- (void)stopLoading {}
@end

#pragma mark - Spotify's classes, by name

static void writeAgain(UIView *view) {
    if ([view isKindOfClass:SGRHomeHeroView.class] || [NSStringFromClass(view.class) hasPrefix:@"SGR"]) return;
    if ([view isKindOfClass:UILabel.class]) ((UILabel *)view).text = ((UILabel *)view).text;
    if ([view isKindOfClass:UIImageView.class]) ((UIImageView *)view).image = ((UIImageView *)view).image;
    if ([NSStringFromClass(view.class) isEqualToString:@"SPTEncoreLabel"]) [view setNeedsLayout];
    for (UIView *sub in view.subviews) writeAgain(sub);
}

NAMED("_TtC19LegacyUI_ECMCoreKit31InteractableLayoutBackingButton") @interface Backing : UIButton @end
@implementation Backing
- (void)layoutSubviews {
    [super layoutSubviews];
    // With `restless` a pass of the button writes its card again as it is, which Spotify's may do.
    if (word(@"restless")) writeAgain(self);
}
- (void)didMoveToWindow { [super didMoveToWindow]; }
@end
@interface Label : UILabel @end
@implementation Label @end
// Spotify's line of a card: a view around the label, which fills it.
NAMED("SPTEncoreLabel") @interface Line : UIView @end
@implementation Line
- (void)didMoveToWindow { [super didMoveToWindow]; }
- (void)layoutSubviews {
    [super layoutSubviews];
    self.subviews.firstObject.frame = self.bounds;
}
@end
NAMED("_TtC11Home_ECMKit36ShortcutCardHomePlayingIndicatorView") @interface Indicator : UIView @end
@implementation Indicator
- (void)setHidden:(BOOL)hidden { [super setHidden:hidden]; }
@end
NAMED("_TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton") @interface HeadingButton : UIButton @end
@implementation HeadingButton
- (void)layoutSubviews { [super layoutSubviews]; }
@end
NAMED("_TtC16Home_CarouselKit29TouchCancellingCollectionView") @interface Shelf : UICollectionView @end
@implementation Shelf
- (void)layoutSubviews { [super layoutSubviews]; }
- (void)setContentSize:(CGSize)size { [super setContentSize:size]; }
- (NSArray *)accessibilityElements { return [super accessibilityElements]; }
@end
NAMED("_TtGC12Element_List18ElementContentViewV16Home_EvoPageImpl13HomeStructure_") @interface Content : UIView @end
@implementation Content @end
NAMED("_TtGC12Element_List11ElementViewV16Home_EvoPageImpl13HomeStructure_") @interface Element : UIView @end
@implementation Element @end
NAMED("_TtC27Home_AnchorsAndShortcutsKit8Shortcut") @interface ShortcutContent : UIView @end
@implementation ShortcutContent @end
NAMED("_TtC19Home_FunkisPageImpl17HomeHeaderElement") @interface HeaderElement : UIView @end
@implementation HeaderElement @end
NAMED("_TtC19Home_FunkisPageImpl14HomeHeaderView") @interface HeaderView : UIView @end
@implementation HeaderView @end

// A section of the page: as tall as the list in it lays out.
NAMED("_TtC12Element_List18CollectionViewCell") @interface Section : UICollectionViewCell @end
@implementation Section
// Spotify's cell has a content view of its own class, an element in it and the section's list in that.
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) object_setClass(self.contentView, Content.class);
    return self;
}
- (UICollectionView *)root { return (UICollectionView *)self.contentView.subviews.firstObject.subviews.firstObject; }
- (void)hold:(UICollectionView *)root {
    [self.contentView.subviews.firstObject removeFromSuperview];
    Element *element = [[Element alloc] initWithFrame:self.contentView.bounds];
    root.frame = element.bounds;
    for (UIView *v in @[element, root]) v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    element.clipsToBounds = YES;
    [element addSubview:root];
    [self.contentView addSubview:element];
}
- (UICollectionViewLayoutAttributes *)preferredLayoutAttributesFittingAttributes:(UICollectionViewLayoutAttributes *)attributes {
    sectionsMeasured++;
    UICollectionViewLayoutAttributes *fitting = [attributes copy];
    [self layoutIfNeeded];
    [self.root layoutIfNeeded];
    fitting.size = CGSizeMake(attributes.size.width, ceil(self.root.collectionViewLayout.collectionViewContentSize.height));
    return fitting;
}
@end

#pragma mark - cards and tiles

static UIView *pictureIn(UIView *square, UIImage *cover) {
    UIView *holder = [[UIView alloc] initWithFrame:square.bounds];
    holder.accessibilityIdentifier = @"Encore.ImageView";
    UIImageView *image = [[UIImageView alloc] initWithImage:cover];
    image.frame = holder.bounds;
    holder.autoresizingMask = image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [holder addSubview:image];
    [square addSubview:holder];
    return holder;
}

static Label *label(NSString *text, CGFloat size, UIFontWeight weight, UIColor *color, CGRect frame) {
    Label *label = [[Label alloc] initWithFrame:frame];
    label.accessibilityIdentifier = @"Encore.Label-internal";
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    return label;
}

static Line *line(NSString *text, CGFloat size, UIFontWeight weight, UIColor *color) {
    Line *line = [Line new];
    line.accessibilityIdentifier = @"Encore.Label";
    [line addSubview:label(text, size, weight, color, CGRectZero)];
    return line;
}

static UIImage *round_(UIImage *cover) {
    return [[[UIGraphicsImageRenderer alloc] initWithSize:cover.size] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [[UIBezierPath bezierPathWithOvalInRect:(CGRect){CGPointZero, cover.size}] addClip];
        [cover drawAtPoint:CGPointZero];
    }];
}

@interface CardCell : UICollectionViewCell
@end
@implementation CardCell
- (void)show:(NSArray<NSString *> *)album {
    [self.contentView.subviews.firstObject removeFromSuperview];
    SGHarnessSimpleCard *element = [[SGHarnessSimpleCard alloc] initWithFrame:self.contentView.bounds];
    BOOL artist = [album[2] isEqualToString:@"Artista"];
    BOOL playlist = word(@"mosaic") && [album[0] isEqualToString:@"mare"];
    [element show:[playlist ? @"spotify:playlist:harness-" : artist ? @"spotify:artist:harness-" : @"spotify:album:harness-" stringByAppendingString:album[0]] title:album[1]];
    Backing *card = [[Backing alloc] initWithFrame:element.bounds];
    element.autoresizingMask = card.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    card.accessibilityIdentifier = @"Components.UI.HomeCard";
    card.accessibilityLabel = [NSString stringWithFormat:@"%@, %@", album[1], album[2]];
    // As on the phone (2026-12-26): the picture 2pt in, and the lines written and placed after the card is on screen, a card
    // with one line having it as tall as all the room.
    UIImage *cover = coverNamed(album[0]);
    [card addSubview:pictureIn([[UIView alloc] initWithFrame:CGRectMake(2, 2, 145, 145)], artist ? round_(cover) : cover)];
    card.subviews.firstObject.autoresizingMask = UIViewAutoresizingNone;
    BOOL one = album[2].length == 0;
    Line *name = line(nil, 13, UIFontWeightMedium, UIColor.whiteColor);
    Line *rest = line(nil, 12, UIFontWeightRegular, [UIColor colorWithWhite:0.7 alpha:1]);
    [card addSubview:name];
    if (!one) [card addSubview:rest];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 3), dispatch_get_main_queue(), ^{
        ((UILabel *)name.subviews.firstObject).text = album[1];
        ((UILabel *)rest.subviews.firstObject).text = artist ? album[2] : [@"Álbum • " stringByAppendingString:album[2]];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 3), dispatch_get_main_queue(), ^{
            name.frame = CGRectMake(2, 153, 145, one ? 53 : 34);
            rest.frame = CGRectMake(2, 187, 145, 16);
        });
    });
    [element addSubview:card];
    [self.contentView addSubview:element];
    self.contentView.clipsToBounds = YES;
}
@end

@interface TileCell : UICollectionViewCell
@end
@implementation TileCell
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) object_setClass(self.contentView, ShortcutContent.class);
    return self;
}
- (void)show:(NSArray<NSString *> *)album {
    [self.contentView.subviews.firstObject removeFromSuperview];
    UIView *content = [[UIView alloc] initWithFrame:self.contentView.bounds];
    CGFloat side = content.bounds.size.height, width = content.bounds.size.width;
    Backing *tile = [[Backing alloc] initWithFrame:content.bounds];
    tile.accessibilityIdentifier = @"Shortcut.Card.Home";
    tile.clipsToBounds = YES;
    UIView *fill = [[UIView alloc] initWithFrame:tile.bounds], *row = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width - 8, side)];
    fill.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    UIView *square = [[UIView alloc] initWithFrame:CGRectMake(0, 0, side, side)];
    pictureIn(square, coverNamed(album[0]));
    Label *title = label(album[1], 13, UIFontWeightBold, UIColor.whiteColor, CGRectMake(side + 8, 0, width - side - 24, side));
    title.accessibilityIdentifier = @"Shortcut.Card.Home.Content.title-internal";
    [row addSubview:square];
    [row addSubview:title];
    [tile addSubview:fill];
    [tile addSubview:row];
    [content addSubview:tile];
    [self.contentView addSubview:content];
}
@end

@interface Heading : UICollectionReusableView
@end
@implementation Heading
- (void)show:(NSString *)text {
    [self.subviews.firstObject removeFromSuperview];
    UIView *heading = [[UIView alloc] initWithFrame:self.bounds];
    heading.accessibilityIdentifier = @"Components.UI.SectionHeadingHome";
    HeadingButton *button = [[HeadingButton alloc] initWithFrame:CGRectMake(0, 6, self.bounds.size.width - 80, 22)];
    Label *title = label(text, 17, UIFontWeightBold, UIColor.whiteColor, CGRectMake(0, 0, 300, 21));
    [title sizeToFit];
    [button addSubview:title];
    UIButton *all = [[UIButton alloc] initWithFrame:CGRectMake(self.bounds.size.width - 76, 6, 76, 22)];
    all.accessibilityIdentifier = @"Components.UI.NavigationButtonHome";
    [all setTitle:@"Mostrar tudo" forState:UIControlStateNormal];
    all.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [heading addSubview:button];
    [heading addSubview:all];
    [self addSubview:heading];
    [self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    UIView *heading = self.subviews.firstObject;
    CGFloat width = self.bounds.size.width;
    BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    heading.frame = self.bounds;
    heading.subviews.firstObject.frame = CGRectMake(rtl ? 100 : 0, 6, width - 100, 22);
    heading.subviews.lastObject.frame = CGRectMake(rtl ? 0 : width - 92, 6, 92, 22);
    UIView *text = heading.subviews.firstObject.subviews.firstObject;
    text.frame = CGRectMake(rtl ? width - 100 - text.bounds.size.width : 0, 0, text.bounds.size.width, 21);
}
@end

@interface Source : NSObject <UICollectionViewDataSource>
@property (nonatomic, copy) NSArray<NSArray<NSString *> *> *albums;
@property (nonatomic, copy) NSString *heading;   // nil for the shortcuts
@end
@implementation Source
- (NSInteger)collectionView:(UICollectionView *)view numberOfItemsInSection:(NSInteger)section { return (NSInteger)self.albums.count; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)view cellForItemAtIndexPath:(NSIndexPath *)path {
    UICollectionViewCell *cell = [view dequeueReusableCellWithReuseIdentifier:@"cell" forIndexPath:path];
    [(id)cell show:self.albums[(NSUInteger)path.item]];
    return cell;
}
- (UICollectionReusableView *)collectionView:(UICollectionView *)view viewForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)path {
    Heading *heading = [view dequeueReusableSupplementaryViewOfKind:kind withReuseIdentifier:@"heading" forIndexPath:path];
    [heading show:self.heading];
    return heading;
}
@end

// A shelf as Spotify lays one out: cards of 149 by 206 in one row that holds them all, 16 in from the page's sides, under a
// heading of 39. How the row scrolls is not known: the list itself does, or with the word `orthogonal` the section alone.
static UICollectionView *shelfWith(Source *source) {
    UICollectionViewCompositionalLayoutConfiguration *configuration = [UICollectionViewCompositionalLayoutConfiguration new];
    NSUInteger count = source.albums.count;
    UICollectionViewCompositionalLayout *layout = [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger index, id<NSCollectionLayoutEnvironment> environment) {
        NSCollectionLayoutDimension *tall = [NSCollectionLayoutDimension absoluteDimension:206];
        NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:149] heightDimension:tall]];
        NSCollectionLayoutSize *all = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:149 * count + 16 * (count - 1)] heightDimension:tall];
        NSCollectionLayoutGroup *row = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:all subitems:@[item]];
        row.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:16];
        NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:row];
        section.contentInsets = NSDirectionalEdgeInsetsMake(0, 16, 0, 16);
        if (word(@"orthogonal")) section.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous;
        NSCollectionLayoutSize *heading = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1] heightDimension:[NSCollectionLayoutDimension absoluteDimension:39]];
        section.boundarySupplementaryItems = @[[NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:heading elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTop]];
        section.boundarySupplementaryItems.firstObject.pinToVisibleBounds = YES;
        return section;
    } configuration:configuration];
    UICollectionView *shelf = [[Shelf alloc] initWithFrame:CGRectMake(0, 0, 393, 240) collectionViewLayout:layout];
    [shelf registerClass:CardCell.class forCellWithReuseIdentifier:@"cell"];
    [shelf registerClass:Heading.class forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"heading"];
    shelf.showsHorizontalScrollIndicator = NO;
    shelf.backgroundColor = UIColor.blackColor;
    shelf.dataSource = source;
    return shelf;
}

static UICollectionView *gridWith(Source *source) {
    NSUInteger columns = word(@"duo-open") ? 4 : 2;
    NSCollectionLayoutDimension *tall = [NSCollectionLayoutDimension absoluteDimension:56];
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0 / columns] heightDimension:tall]];
    NSCollectionLayoutGroup *row = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:[NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1] heightDimension:tall] subitem:item count:(NSInteger)columns];
    row.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:8];
    NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:row];
    section.interGroupSpacing = 8;
    section.contentInsets = NSDirectionalEdgeInsetsMake(0, 16, 0, 16);
    UICollectionView *grid = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 393, 240) collectionViewLayout:[[UICollectionViewCompositionalLayout alloc] initWithSection:section]];
    [grid registerClass:TileCell.class forCellWithReuseIdentifier:@"cell"];
    grid.scrollEnabled = NO;
    grid.backgroundColor = UIColor.clearColor;
    grid.dataSource = source;
    return grid;
}

#pragma mark - the page

NAMED("_TtC16Home_EvoPageImpl33EvoLoadableResourceViewController") @interface FeedController : UIViewController <UICollectionViewDataSource>
@property (nonatomic, strong) UICollectionView *list;
@property (nonatomic, copy) NSArray<Source *> *sources;
@property (nonatomic, strong) NSMutableArray<UICollectionView *> *roots;
@end
@implementation FeedController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.accessibilityIdentifier = @"HomePageView-home";
    NSArray *all = albums();
    Source *grid = [Source new];
    grid.albums = @[all[11], all[2], all[10], all[4], all[8], all[1], all[9], all[3]];
    NSMutableArray *sources = [NSMutableArray arrayWithObject:grid];
    NSArray *shelves = @[@[@"Continue ouvindo", @[all[0], all[1], all[2], all[3], all[4]]], @[@"Feito para você", @[all[5], all[6], all[7], all[8], all[10]]],
                         @[@"Tocados recentemente", @[@[@"pele", @"Dandara Reis", @"Artista"], @[@"rodo", @"Minha playlist", @""], all[0], all[7]]], @[@"Novidades", @[all[2], all[5], all[1], all[6]]]];
    for (NSArray *shelf in shelves) {
        Source *source = [Source new];
        source.heading = shelf[0];
        source.albums = shelf[1];
        [sources addObject:source];
    }
    self.sources = sources;
    self.roots = [NSMutableArray array];
    for (Source *source in sources) [self.roots addObject:source.heading ? shelfWith(source) : gridWith(source)];
    UICollectionViewCompositionalLayout *layout = [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger index, id<NSCollectionLayoutEnvironment> environment) {
        NSCollectionLayoutSize *size = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1] heightDimension:[NSCollectionLayoutDimension estimatedDimension:240]];
        NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup verticalGroupWithLayoutSize:size subitems:@[[NSCollectionLayoutItem itemWithLayoutSize:size]]];
        NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:group];
        section.contentInsets = NSDirectionalEdgeInsetsMake(index ? 24 : 0, 0, 0, 0);
        return section;
    }];
    self.list = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:layout];
    self.list.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.list.backgroundColor = UIColor.blackColor;
    self.list.dataSource = self;
    // One kind of cell for each section, so that a section keeps its own list.
    for (NSUInteger i = 0; i < sources.count; i++) [self.list registerClass:Section.class forCellWithReuseIdentifier:@(i).stringValue];
    [self.view addSubview:self.list];
}
- (void)viewDidLayoutSubviews { [super viewDidLayoutSubviews]; }
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)view { return (NSInteger)self.sources.count; }
- (NSInteger)collectionView:(UICollectionView *)view numberOfItemsInSection:(NSInteger)section { return 1; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)view cellForItemAtIndexPath:(NSIndexPath *)path {
    Section *cell = [view dequeueReusableCellWithReuseIdentifier:@(path.section).stringValue forIndexPath:path];
    if (cell.root != self.roots[(NSUInteger)path.section]) [cell hold:self.roots[(NSUInteger)path.section]];
    return cell;
}
@end

static const CGFloat kHeader = 50;
NAMED("_TtC19Home_FunkisPageImpl20FunkisViewController") @interface HomeController : UIViewController
@property (nonatomic, strong) FeedController *feed;
@property (nonatomic, strong) HeaderElement *element;
@property (nonatomic, strong) UIStackView *stack;
@end
@implementation HomeController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.blackColor;
    self.feed = [FeedController new];
    self.feed.additionalSafeAreaInsets = UIEdgeInsetsMake(kHeader, 0, 0, 0);
    [self addChildViewController:self.feed];
    self.feed.view.frame = self.view.bounds;
    self.feed.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.feed.view];
    [self.feed didMoveToParentViewController:self];
    self.element = [HeaderElement new];
    HeaderView *header = [HeaderView new];
    header.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UILabel *face = [UILabel new];
    face.text = @"L";
    face.textAlignment = NSTextAlignmentCenter;
    face.font = [UIFont boldSystemFontOfSize:15];
    face.textColor = UIColor.whiteColor;
    face.backgroundColor = [UIColor colorWithRed:0.85 green:0.35 blue:0.45 alpha:1];
    face.layer.cornerRadius = 16;
    face.clipsToBounds = YES;
    [face.widthAnchor constraintEqualToConstant:32].active = [face.heightAnchor constraintEqualToConstant:32].active = YES;
    NSMutableArray<UIView *> *parts = [NSMutableArray arrayWithObject:face];
    for (NSString *name in @[@"Tudo", @"Música", @"Podcasts"]) {
        UIButtonConfiguration *look = [name isEqualToString:@"Tudo"] ? UIButtonConfiguration.filledButtonConfiguration : UIButtonConfiguration.grayButtonConfiguration;
        if (@available(iOS 26.0, *)) if (parts.count > 1 && !word(@"no-chips")) look = [UIButtonConfiguration glassButtonConfiguration];
        look.title = name;
        look.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
        look.buttonSize = UIButtonConfigurationSizeSmall;
        look.baseForegroundColor = parts.count > 1 ? UIColor.whiteColor : UIColor.blackColor;
        if (parts.count == 1) look.baseBackgroundColor = [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1];
        [parts addObject:[UIButton buttonWithConfiguration:look primaryAction:nil]];
    }
    self.stack = [[UIStackView alloc] initWithArrangedSubviews:parts];
    self.stack.spacing = 8;
    self.stack.alignment = UIStackViewAlignmentCenter;
    self.stack.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:self.stack];
    [NSLayoutConstraint activateConstraints:@[[self.stack.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:16], [self.stack.centerYAnchor constraintEqualToAnchor:header.centerYAnchor]]];
    [self.element addSubview:header];
    [self.view addSubview:self.element];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.element.frame = CGRectMake(0, self.view.safeAreaInsets.top, self.view.bounds.size.width, kHeader);
}
- (void)traitCollectionDidChange:(UITraitCollection *)previous { [super traitCollectionDidChange:previous]; }
- (void)viewSafeAreaInsetsDidChange { [super viewSafeAreaInsetsDidChange]; }
@end

#pragma mark - swipes

// The shelf moved from cover to cover as a finger would, 0.25 s each and 0.45 s at rest. A turn of the run loop is what the main
// thread did without a break: one longer than a frame is a hitch, whoever's work it was.
@interface Swiper : NSObject
@property (nonatomic, strong) UICollectionView *shelf;
@property (nonatomic, copy) void (^done)(void);
@end
@implementation Swiper {
    CADisplayLink *_link;
    CFTimeInterval _start, _woke, _worst, _busy;
    NSUInteger _turns, _late, _calls[SGRHomeProbeCount], _measured;
    CFTimeInterval _time[SGRHomeProbeCount];
    CFRunLoopObserverRef _observer;
}
static const CFTimeInterval kSwipe = 0.25, kRest = 0.45, kSwiping = 12;
- (void)start {
    memcpy(_calls, HarnessCalls, sizeof(_calls));
    memcpy(_time, HarnessTime, sizeof(_time));
    _measured = sectionsMeasured;
    _observer = CFRunLoopObserverCreateWithHandler(NULL, kCFRunLoopAfterWaiting | kCFRunLoopBeforeWaiting, YES, LONG_MAX, ^(CFRunLoopObserverRef observer, CFRunLoopActivity activity) {
        CFTimeInterval now = CACurrentMediaTime();
        if (activity == kCFRunLoopAfterWaiting) {
            self->_woke = now;
            return;
        }
        if (self->_woke <= 0) return;
        CFTimeInterval took = now - self->_woke;
        self->_turns++;
        self->_busy += took;
        self->_worst = MAX(self->_worst, took);
        if (took > 1 / 60.0) self->_late++;
    });
    CFRunLoopAddObserver(CFRunLoopGetMain(), _observer, kCFRunLoopCommonModes);
    [layoutTime removeAllObjects];
    if (word(@"profile")) HarnessProfileStart();
    _start = CACurrentMediaTime();
    // repeats: every frame of a swipe moves the shelf; ends after kSwiping
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick)];
    [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}
- (void)tick {
    CFTimeInterval at = CACurrentMediaTime() - _start;
    if (at >= kSwiping) {
        [_link invalidate];
        CFRunLoopObserverInvalidate(_observer);
        CFRelease(_observer);
        [self tell];
        for (NSString *owner in [[layoutTime keysSortedByValueUsingSelector:@selector(compare:)] reverseObjectEnumerator]) {
            if (layoutTime[owner].doubleValue > 0.002) NSLog(@"[harness]   laid out %@, %.1f ms", owner, layoutTime[owner].doubleValue * 1000);
        }
        if (word(@"profile")) HarnessProfileEnd();
        self.done();
        return;
    }
    NSInteger pages = [self.shelf numberOfItemsInSection:0], swipe = (NSInteger)(at / (kSwipe + kRest)), period = 2 * (pages - 1);
    NSInteger (^page)(NSInteger) = ^NSInteger(NSInteger i) { return i % period < pages ? i % period : period - i % period; };
    CGFloat along = MIN(1, (at - swipe * (kSwipe + kRest)) / kSwipe), eased = 1 - pow(1 - along, 3);
    CGFloat x = (page(swipe) + (page(swipe + 1) - page(swipe)) * eased) * self.shelf.bounds.size.width;
    if (fabs(self.shelf.contentOffset.x - x) > 0.01) self.shelf.contentOffset = CGPointMake(x, self.shelf.contentOffset.y);
}
- (void)tell {
    static const char *const names[SGRHomeProbeCount] = {"section sizing", "header", "headings", "cards", "tiles", "labels", "labels matched",
        "indicator shown", "list attrs", "shelf layout", "large card", "tint asks", "feed model"};
    NSLog(@"[harness] swipes: main thread busy %.0f ms in %lu turns, %lu over a frame, the longest %.1f ms; %lu sections measured", _busy * 1000, (unsigned long)_turns,
          (unsigned long)_late, _worst * 1000, (unsigned long)(sectionsMeasured - _measured));
    for (NSUInteger i = 0; i < SGRHomeProbeCount; i++) {
        NSUInteger calls = HarnessCalls[i] - _calls[i];
        if (calls) NSLog(@"[harness]   %s: %lu calls, %.1f ms", names[i], (unsigned long)calls, (HarnessTime[i] - _time[i]) * 1000);
    }
}
@end

#pragma mark - the app

// A window as large as an iPhone Duo's, shrunk to this screen, with the side that has its clock kept free.
@interface HarnessWindow : UIWindow
@end
@implementation HarnessWindow
- (UIEdgeInsets)safeAreaInsets {
    return word(@"duo-open") || word(@"duo-closed") ? UIEdgeInsetsMake(8, 0, 20, 84) : [super safeAreaInsets];
}
@end

@interface App : UIResponder <UIApplicationDelegate, UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation App
- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    UISceneConfiguration *configuration = [UISceneConfiguration configurationWithName:nil sessionRole:session.role];
    configuration.delegateClass = App.class;
    return configuration;
}
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    [NSURLProtocol registerClass:Network.class];
    if (word(@"no-play")) class_replaceMethod(NSClassFromString(@"SGRHomeHeroPlay"), @selector(layoutSubviews), imp_implementationWithBlock(^(UIView *play) {}), "v@:");
    if (word(@"profile")) {
        // Whose layout the commits do: the outermost pass, by what the view stands in.
        SEL selector = @selector(layoutSublayersOfLayer:);
        Method method = class_getInstanceMethod(UIView.class, selector);
        void (*theirs)(id, SEL, CALayer *) = (void (*)(id, SEL, CALayer *))method_getImplementation(method);
        method_setImplementation(method, imp_implementationWithBlock(^(UIView *view, CALayer *layer) {
            static int depth;
            CFTimeInterval began = CACurrentMediaTime();
            depth++;
            theirs(view, selector, layer);
            if (--depth) return;
            CFTimeInterval took = CACurrentMediaTime() - began;
            NSString *owner = nil;
            for (UIView *v = view; v && !owner; v = v.superview) {
                if ([v isKindOfClass:Shelf.class]) owner = @"a shelf";
                else if ([v isKindOfClass:UITabBar.class]) owner = @"the tab bar";
                else if ([v isKindOfClass:HeaderView.class]) owner = @"the filters";
                else if ([NSStringFromClass(v.class) isEqualToString:@"SGRHomeHeroPlay"]) owner = @"Play";
            }
            owner = [NSString stringWithFormat:@"%@: %@", owner ?: @"elsewhere", NSStringFromClass(view.class)];
            if (!layoutTime) layoutTime = [NSMutableDictionary dictionary];
            layoutTime[owner] = @([layoutTime[owner] doubleValue] + took);
        }));
    }
    if (word(@"rtl")) UIView.appearance.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    HomeController *home = [HomeController new];
    self.window = [[HarnessWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    CGSize screen = self.window.bounds.size, duo = word(@"duo-open") ? CGSizeMake(951, 669) : word(@"duo-closed") ? CGSizeMake(466, 678) : CGSizeZero;
    if (duo.width > 0) {
        home.additionalSafeAreaInsets = UIEdgeInsetsMake(8, 0, 20, 84);
        self.window.rootViewController = home;
        CGFloat scale = screen.width / duo.width;
        self.window.bounds = (CGRect){CGPointZero, duo};
        self.window.center = CGPointMake(screen.width / 2, screen.height / 2);
        self.window.transform = CGAffineTransformMakeScale(scale, scale);
        self.window.clipsToBounds = YES;
    } else {
        // The system's own tab bar, for what a bar shows of the page.
        UITabBarController *tabs = [UITabBarController new];
        NSMutableArray<UIViewController *> *pages = [NSMutableArray arrayWithObject:home];
        for (int i = 0; i < 3; i++) [pages addObject:[UIViewController new]];
        NSArray *names = @[@"Início", @"Buscar", @"Biblioteca", @"Criar"], *symbols = @[@"house.fill", @"magnifyingglass", @"books.vertical", @"plus"];
        for (NSUInteger i = 0; i < 4; i++) pages[i].tabBarItem = [[UITabBarItem alloc] initWithTitle:names[i] image:[UIImage systemImageNamed:symbols[i]] tag:(NSInteger)i];
        tabs.viewControllers = pages;
        if (word(@"no-bar")) tabs.tabBar.hidden = YES;
        tabs.tabBar.tintColor = [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1];
        self.window.rootViewController = tabs;
    }
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self.window makeKeyAndVisible];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [self act:home]; });
}
- (void)act:(HomeController *)home {
    UICollectionView *shelf = home.feed.roots[1], *list = home.feed.list;
    if (word(@"second") && word(@"orthogonal")) {
        for (UIView *sub in shelf.subviews) {
            if (![sub isKindOfClass:UIScrollView.class]) continue;
            UIScrollView *row = (UIScrollView *)sub;
            NSLog(@"[harness] the row scrolls %@ in %@, by pages: %d", NSStringFromCGSize(row.contentSize), NSStringFromCGRect(row.frame), row.pagingEnabled);
            [row setContentOffset:CGPointMake(row.bounds.size.width, 0) animated:YES];
        }
    } else if (word(@"second")) {
        NSLog(@"[harness] the shelf scrolls %@", NSStringFromCGSize(shelf.contentSize));
        // A flick a third of the way, landed where the shelf's own snap sends it.
        shelf.contentOffset = CGPointMake(shelf.bounds.size.width / 3, 0);
        CGPoint to = [shelf.collectionViewLayout targetContentOffsetForProposedContentOffset:CGPointMake(shelf.bounds.size.width * 3, 0) withScrollingVelocity:CGPointMake(2, 0)];
        shelf.contentOffset = to;
        NSLog(@"[harness] a flick lands on %.1f, a page is %.1f", to.x, shelf.bounds.size.width);
    }
    if (word(@"reuse") || word(@"back")) {
        // Spotify gives the top shelf's view to another shelf once the page has scrolled past it.
        Source *last = home.feed.sources.lastObject;
        [home.feed.roots replaceObjectAtIndex:1 withObject:shelfWith(home.feed.sources[1])];
        [home.feed.roots replaceObjectAtIndex:home.feed.roots.count - 1 withObject:shelf];
        list.contentOffset = CGPointMake(0, 700);
        dispatch_async(dispatch_get_main_queue(), ^{
            shelf.dataSource = last;
            [shelf reloadData];
        });
        // And back up, where the cover has to be again.
        if (word(@"back")) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ list.contentOffset = CGPointMake(0, -list.adjustedContentInset.top); });
    }
    if (word(@"swipes")) {
        Swiper *swiper = [Swiper new];
        swiper.shelf = shelf;
        swiper.done = ^{
            shelf.contentOffset = CGPointZero;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [self tell:home]; });
        };
        NSLog(@"[harness] swiping");
        [swiper start];
        return;
    }
    if (word(@"down")) list.contentOffset = CGPointMake(0, 330);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [self tell:home]; });
}
// What the pictures should show, in numbers: the first cover on the page and what is on it.
- (void)tell:(HomeController *)home {
    UIView *view = home.view;
    UICollectionView *shelf = home.feed.roots[1];
    __block UIView *hero = nil;
    void (^__block find)(UIView *) = ^(UIView *v) {
        if ([v isKindOfClass:SGRHomeHeroView.class]) {
            CGRect frame = [v convertRect:v.bounds toView:view];
            if (CGRectGetMidX(frame) > 0 && CGRectGetMidX(frame) < view.bounds.size.width) hero = v;
        }
        for (UIView *sub in v.subviews) find(sub);
    };
    find(shelf);
    CGRect at = [hero convertRect:hero.bounds toView:view];
    NSLog(@"[harness] page %@, cover %@, shelf %@, chips alpha %.2f", NSStringFromCGSize(view.bounds.size), hero ? NSStringFromCGRect(at) : @"none",
          NSStringFromCGRect([shelf convertRect:shelf.bounds toView:view]), home.stack.alpha);
    for (UIView *sub in hero.subviews) {
        NSString *text = [sub isKindOfClass:UILabel.class] ? ((UILabel *)sub).text : [sub isKindOfClass:UIButton.class] ? ((UIButton *)sub).currentTitle : nil;
        NSLog(@"[harness]   %@ %@ %@%@", NSStringFromClass(sub.class), NSStringFromCGRect(sub.frame), text ?: @"", sub.hidden ? @" hidden" : @"");
    }
    // Play is one for the shelf, at the card's trailing side while the shelf rests.
    for (UIView *sub in shelf.superview.subviews) {
        if (![NSStringFromClass(sub.class) isEqualToString:@"SGRHomeHeroPlay"]) continue;
        CGRect play = [sub convertRect:sub.bounds toView:view], meant = [hero convertRect:[[hero valueForKey:@"playFrame"] CGRectValue] toView:view];
        NSLog(@"[harness]   Play %@%@", NSStringFromCGRect(play), sub.hidden ? @" hidden" : @"");
        if (hero && (fabs(play.origin.x - meant.origin.x) > 1 || fabs(play.origin.y - meant.origin.y) > 1)) NSLog(@"[harness] WRONG: Play is not on the card, %@", NSStringFromCGRect(meant));
        if ([shelf.superview.subviews indexOfObject:sub] < [shelf.superview.subviews indexOfObject:shelf]) NSLog(@"[harness] WRONG: Play is under the cards");
        UIView *hit = [view hitTest:CGPointMake(CGRectGetMidX(play), CGRectGetMidY(play)) withEvent:nil];
        if (hero && CGRectGetMinY(at) > -1 && hit != [hero valueForKey:@"tap"]) NSLog(@"[harness] WRONG: a touch on Play goes to %@", NSStringFromClass(hit.class));
    }
    for (UIView *sub in hero.subviews) {
        UILabel *name = [sub isKindOfClass:UIButton.class] ? ((UIButton *)sub).titleLabel : nil;
        if (name.text.length && name.alpha < 1) NSLog(@"[harness] WRONG: the shelf's name \"%@\" does not show", name.text);
    }
    // The mosaic is drawn of four covers across the page, any other is 640 wide, and one that stayed small stands in a square.
    SGRHomeHeroView *shown = (SGRHomeHeroView *)hero;
    CGFloat pixels = shown.picture.size.width * shown.picture.scale;
    BOOL square = NO;
    for (UIView *sub in hero.subviews) if (sub != shown.coverView && [sub.subviews.firstObject isKindOfClass:UIImageView.class] && sub.class == UIView.class) square = YES;
    if (hero) NSLog(@"[harness] the picture is %.0f pixels wide%@", pixels, square ? @", in a square" : @"");
    if (hero && (square != word(@"small") || pixels < (word(@"small") ? 1 : word(@"mosaic") ? 1000 : 640))) NSLog(@"[harness] WRONG: not the picture that is to be had");
    BOOL top = word(@"down") || word(@"reuse") || (hero && fabs(CGRectGetMinY(at)) < 1), sides = word(@"down") || word(@"reuse") || (hero && fabs(CGRectGetMinX(at)) < 1 && fabs(CGRectGetMaxX(at) - view.bounds.size.width) < 1);
    NSLog(@"[harness] %@", !SGRHomeHero() ? @"done, without the cover" : top && sides ? @"done, the cover is at the edges" : @"done, WRONG: the cover is not at the edges");
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(App.class)); }
}
