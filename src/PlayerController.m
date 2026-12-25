#import "PlayerController.h"
#import "Controls.h"
#import "LoopPlayer.h"
#import "Pixels.h"
#import "Theme.h"
#import <QuartzCore/QuartzCore.h>

@implementation PlayerController {
    Loop *_loop;
    LoopText *_text;
    PixelTime *_time;
    PixelIcon *_playIcon;
    UILabel *_playLabel, *_pass;
    DotMeter *_meter;
    CADisplayLink *_link;
    float _levels[DotColumns];
    int _frames; // while scrubbing
}

- (id)initWithLoop:(Loop *)loop {
    if ((self = [super initWithNibName:nil bundle:nil])) _loop = [loop retain];
    return self;
}

- (UIView *)addTile:(CGFloat)x {
    UIView *tile = [[[UIView alloc] initWithFrame:CGRectMake(x, 248, 154, 154)] autorelease];
    tile.backgroundColor = Tile();
    tile.layer.cornerRadius = 5;
    [self.view addSubview:tile];
    return tile;
}

- (UILabel *)addButton:(CGFloat)x icon:(PixelIcon **)icon action:(SEL)action {
    *icon = [[[PixelIcon alloc] initWithOrigin:CGPointMake(x + 14, 424)] autorelease];
    (*icon).color = Paper();
    [self.view addSubview:*icon];
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = CGRectMake(x, 402, 154, 58);
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:button];
    return AddLabel(self.view, CGRectMake(x + 36, 423, 80, 16), Mono(10), Paper());
}

- (void)loadView {
    UIView *view = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 460)] autorelease];
    view.backgroundColor = Ink();
    self.view = view;

    UIColor *quiet = [Paper() colorWithAlphaComponent:0.6];
    AddLabel(view, CGRectMake(18, 16, 284, 20), Sans(15), Paper()).text = _loop.title;
    AddLabel(view, CGRectMake(18, 37, 284, 14), Mono(10), quiet).text = [_loop.artist uppercaseString];
    _pass = AddLabel(view, CGRectMake(18, 112, 140, 14), Mono(10), quiet);
    UILabel *duration = AddLabel(view, CGRectMake(162, 112, 140, 14), Mono(10), quiet);
    duration.textAlignment = NSTextAlignmentRight;
    duration.text = ClockString(_loop.duration);
    _time = [[[PixelTime alloc] initWithPoint:CGPointMake(18, 136) pixel:12 align:NSTextAlignmentLeft] autorelease];
    [view addSubview:_time];

    _meter = [[[DotMeter alloc] initWithOrigin:CGPointMake(14, 14)] autorelease];
    [[self addTile:4] addSubview:_meter];
    _text = [[[LoopText alloc] initWithOrigin:CGPointMake(14, 14) wave:_loop.wave] autorelease];
    [_text addTarget:self action:@selector(scrubbed) forControlEvents:UIControlEventEditingDidEnd];
    [[self addTile:162] addSubview:_text];

    PixelIcon *menuIcon;
    [self addButton:4 icon:&menuIcon action:@selector(menu)].text = @"MENU";
    menuIcon.icon = IconMenu;
    _playLabel = [self addButton:162 icon:&_playIcon action:@selector(toggle)];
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
    SetText(_pass, [NSString stringWithFormat:@"LOOP %02d", loaded ? player.passes + 1 : 1]);
    _time.color = playing ? Paper() : Gray();
    _playIcon.icon = playing ? IconStop : IconPlay;
    _playIcon.color = _playLabel.textColor = loaded ? Paper() : Gray();
    SetText(_playLabel, playing ? @"STOP" : @"PLAY");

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
