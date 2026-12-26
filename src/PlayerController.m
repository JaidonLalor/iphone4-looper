#import "PlayerController.h"
#import "Controls.h"
#import "Dancer.h"
#import "LoopPlayer.h"
#import "Pixels.h"
#import "Theme.h"
#import <QuartzCore/QuartzCore.h>

static const BOOL kShowDancer = NO; // set to YES to bring him back, bottom right

@implementation PlayerController {
    Loop *_loop;
    LoopText *_text;
    PixelTime *_time;
    PixelIcon *_playIcon;
    UILabel *_playLabel, *_pass;
    DotMeter *_meter;
    Dancer *_dancer;
    CADisplayLink *_link;
    float _levels[DotColumns];
    int _frames; // while scrubbing
}

- (id)initWithLoop:(Loop *)loop {
    if ((self = [super initWithNibName:nil bundle:nil])) _loop = [loop retain];
    return self;
}

- (UIView *)addTile:(CGFloat)x {
    UIView *tile = [[[UIView alloc] initWithFrame:CGRectMake(x, 254, 154, 154)] autorelease];
    tile.backgroundColor = Tile();
    tile.layer.cornerRadius = 5;
    [self.view addSubview:tile];
    return tile;
}

- (UIButton *)addButton:(CGRect)frame action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = frame;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:button];
    return button;
}

- (PixelIcon *)addIcon:(CGPoint)origin {
    PixelIcon *icon = [[[PixelIcon alloc] initWithOrigin:origin] autorelease];
    [self.view addSubview:icon];
    return icon;
}

- (void)loadView {
    UIView *view = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 460)] autorelease];
    view.backgroundColor = Ink();
    self.view = view;

    [self addButton:CGRectMake(0, 0, 150, 60) action:@selector(menu)];
    PixelIcon *menuIcon = [self addIcon:CGPointMake(18, 20)];
    menuIcon.icon = IconMenu;
    menuIcon.color = Quiet();
    AddLabel(view, CGRectMake(40, 18, 80, 18), Sans(13), Quiet()).text = @"Menu";

    AddLabel(view, CGRectMake(176, 15, 140, 24), Sans(18), Paper()).text = _loop.title;
    UILabel *artist = AddLabel(view, CGRectMake(176, 38, 140, 24), Sans(18), Quiet());
    artist.numberOfLines = 0;
    artist.text = [_loop.artist stringByReplacingOccurrencesOfString:@" & " withString:@"\n& "];
    [artist sizeToFit];

    // Beside the clock, the tops of the letters level with its top edge
    _pass = AddLabel(view, CGRectMake(258, 138, 60, 18), Sans(13), Quiet());
    AddLabel(view, CGRectMake(258, 156, 60, 18), Sans(13), Quiet()).text = ClockString(_loop.duration);
    _time = [[[PixelTime alloc] initWithPoint:CGPointMake(18, 142) pixel:12 align:NSTextAlignmentLeft] autorelease];
    [view addSubview:_time];

    _meter = [[[DotMeter alloc] initWithOrigin:CGPointMake(14, 14)] autorelease];
    [[self addTile:4] addSubview:_meter];
    _text = [[[LoopText alloc] initWithOrigin:CGPointMake(14, 14) wave:_loop.wave] autorelease];
    [_text addTarget:self action:@selector(scrubbed) forControlEvents:UIControlEventEditingDidEnd];
    [[self addTile:162] addSubview:_text];

    UIButton *play = [self addButton:CGRectMake(4, 412, 154, 44) action:@selector(toggle)];
    play.backgroundColor = Pine();
    play.layer.cornerRadius = 5;
    _playIcon = [self addIcon:CGPointMake(18, 427)];
    _playLabel = AddLabel(view, CGRectMake(40, 425, 80, 18), Sans(13), Matcha());
    if (kShowDancer) {
        _dancer = [[[Dancer alloc] initWithOrigin:CGPointMake(274, 424)] autorelease];
        [view addSubview:_dancer];
    }
}

- (BOOL)loaded {
    return [[LoopPlayer shared].path isEqualToString:_loop.folder];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    if (![self loaded]) [self performSelectorInBackground:@selector(readAudio) withObject:nil];
}

- (void)readAudio {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    NSData *audio = [NSData dataWithContentsOfFile:[_loop pathTo:@"audio.pcm"]];
    [self performSelectorOnMainThread:@selector(start:) withObject:audio waitUntilDone:YES];
    [pool release];
}

- (void)start:(NSData *)audio {
    if (!_link) return; // went back to the menu before it finished loading
    [[LoopPlayer shared] load:_loop.folder audio:audio];
    NSLog(@"Looper: ready, %@, %.1f s", _loop.title, [LoopPlayer shared].duration);
}

- (void)menu {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)toggle {
    if ([self loaded]) [[LoopPlayer shared] toggle];
}

- (void)scrubbed {
    [[LoopPlayer shared] seek:_text.progress * _loop.duration];
}

- (void)frame:(CADisplayLink *)link {
    LoopPlayer *player = [LoopPlayer shared];
    BOOL loaded = [self loaded], playing = loaded && player.playing;
    _text.userInteractionEnabled = loaded;
    if (_text.scrubbing) {
        if (playing && ++_frames % 4 == 0) [self scrubbed]; // snippets of what passes the cursor
    } else _text.progress = loaded ? player.position / _loop.duration : 0;

    _time.text = ClockString(_text.progress * _loop.duration);
    SetText(_pass, [NSString stringWithFormat:@"Loop %d", loaded ? player.passes + 1 : 1]);
    _time.color = playing ? Paper() : Gray();
    _playIcon.icon = playing ? IconStop : IconPlay;
    _playIcon.color = _playLabel.textColor = loaded ? Matcha() : Gray();
    SetText(_playLabel, playing ? @"Stop" : @"Play");
    if (playing) [_dancer danceAtBeat:(player.position - _loop.firstBeat) / _loop.beat];
    else [_dancer restAtTime:link.timestamp];

    float now[DotColumns] = {0};
    if (playing) [player getLevels:now count:DotColumns];
    for (int i = 0; i < DotColumns; i++) _levels[i] = MAX(now[i], _levels[i] - 0.07f); // jump up, fall slowly
    [_meter showLevels:_levels];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(frame:)];
    _link.frameInterval = 2; // 30 fps
    [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [_link invalidate]; // also releases the link's hold on self
    _link = nil;
}

- (void)dealloc {
    [_loop release];
    [super dealloc];
}

@end
