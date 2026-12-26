#import "MenuController.h"
#import "Loop.h"
#import "LoopPlayer.h"
#import "Pixels.h"
#import "PlayerController.h"
#import "Theme.h"
#import <QuartzCore/QuartzCore.h>

#pragma mark - Row

@interface LoopCell : UITableViewCell {
    Loop *_loop;
    UIView *_tint;
    UILabel *_number, *_title, *_time;
}
- (void)show:(Loop *)loop number:(int)number;
- (void)update; // call often: shows whether it is selected and playing
@end

@implementation LoopCell

- (id)initWithReuseIdentifier:(NSString *)identifier {
    if (!(self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier])) return nil;
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    _tint = [[[UIView alloc] initWithFrame:CGRectMake(4, 0, 312, 40)] autorelease];
    _tint.backgroundColor = Tint();
    _tint.layer.cornerRadius = 5;
    [self.contentView addSubview:_tint];
    _number = AddLabel(self.contentView, CGRectMake(18, 11, 30, 18), Sans(13), Gray());
    _title = AddLabel(self.contentView, CGRectMake(50, 9, 200, 22), Sans(15), Ink());
    _time = AddLabel(self.contentView, CGRectMake(242, 11, 60, 18), Sans(13), Gray());
    _time.textAlignment = NSTextAlignmentRight;
    return self;
}

- (void)show:(Loop *)loop number:(int)number {
    [_loop autorelease];
    _loop = [loop retain];
    _number.text = [NSString stringWithFormat:@"%d", number];
    _title.text = loop.title;
    _time.text = ClockString(loop.duration);
    [self update];
}

- (void)update {
    LoopPlayer *player = [LoopPlayer shared];
    BOOL selected = [_loop.folder isEqualToString:player.path], playing = selected && player.playing;
    _tint.hidden = !selected;
    _title.textColor = playing ? Leaf() : Ink();
    _number.textColor = _time.textColor = playing ? Leaf() : Gray();
}

- (void)setHighlighted:(BOOL)highlighted animated:(BOOL)animated {
    [super setHighlighted:highlighted animated:animated];
    self.contentView.alpha = highlighted ? 0.4 : 1;
}

- (void)dealloc {
    [_loop release];
    [super dealloc];
}

@end

#pragma mark - Menu

@implementation MenuController {
    NSArray *_loops;
    UITableView *_table;
    Logo *_logo;
    NSTimer *_timer;
    // The loaded loop, along the bottom
    UIView *_now;
    UILabel *_nowTitle, *_nowPass;
    PixelTime *_nowTime;
    PixelIcon *_nowIcon;
}

- (void)addNowButton:(CGRect)frame action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = frame;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [_now addSubview:button];
}

- (void)loadView {
    UIView *view = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 460)] autorelease];
    view.backgroundColor = Paper();
    self.view = view;
    _logo = [[[Logo alloc] initWithOrigin:CGPointMake(18, 20)] autorelease];
    [view addSubview:_logo];

    _table = [[[UITableView alloc] initWithFrame:CGRectMake(0, 60, 320, 324) style:UITableViewStylePlain] autorelease];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.rowHeight = 40;
    _table.alwaysBounceVertical = NO;
    _table.dataSource = self;
    _table.delegate = self;
    [view addSubview:_table];

    _now = [[[UIView alloc] initWithFrame:CGRectMake(4, 392, 312, 64)] autorelease];
    _now.backgroundColor = Ink();
    _now.layer.cornerRadius = 5;
    [view addSubview:_now];
    _nowTitle = AddLabel(_now, CGRectMake(14, 12, 160, 20), Sans(15), Paper());
    _nowPass = AddLabel(_now, CGRectMake(14, 34, 160, 18), Sans(13), Quiet());
    _nowTime = [[[PixelTime alloc] initWithPoint:CGPointMake(248, 21) pixel:3 align:NSTextAlignmentRight] autorelease];
    [_now addSubview:_nowTime];
    _nowIcon = [[[PixelIcon alloc] initWithOrigin:CGPointMake(280, 25)] autorelease];
    _nowIcon.color = Paper();
    [_now addSubview:_nowIcon];
    [self addNowButton:CGRectMake(0, 0, 258, 64) action:@selector(openCurrent)];
    [self addNowButton:CGRectMake(258, 0, 54, 64) action:@selector(toggle)];
}

- (Loop *)current {
    for (Loop *loop in _loops) if ([loop.folder isEqualToString:[LoopPlayer shared].path]) return loop;
    return nil;
}

- (void)refresh {
    [[_table visibleCells] makeObjectsPerformSelector:@selector(update)];
    LoopPlayer *player = [LoopPlayer shared];
    _logo.running = player.playing;

    Loop *loop = [self current];
    _now.hidden = !loop;
    if (!loop) return;
    SetText(_nowTitle, loop.title);
    SetText(_nowPass, [NSString stringWithFormat:@"Loop %d", player.passes + 1]);
    _nowTime.text = ClockString(player.position);
    _nowTime.color = player.playing ? Matcha() : Gray();
    _nowIcon.icon = player.playing ? IconStop : IconPlay;
}

- (void)open:(Loop *)loop animated:(BOOL)animated {
    PlayerController *player = [[[PlayerController alloc] initWithLoop:loop] autorelease];
    [self.navigationController pushViewController:player animated:animated];
}

- (void)toggle {
    [[LoopPlayer shared] toggle];
    [self refresh];
}

- (void)openCurrent {
    [self open:[self current] animated:YES];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_loops release];
    _loops = [[Loop all] retain];
    [_table reloadData];
    [self refresh];
    _timer = [NSTimer scheduledTimerWithTimeInterval:0.25 target:self selector:@selector(refresh) userInfo:nil repeats:YES];
    NSLog(@"Looper: menu, %d loops, font %@", (int)[_loops count], Sans(10) ? @"ok" : @"MISSING");
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [_timer invalidate];
    _timer = nil;
    _logo.running = NO; // stops its timer
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return [_loops count];
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    LoopCell *cell = (LoopCell *)[table dequeueReusableCellWithIdentifier:@"loop"];
    if (!cell) cell = [[[LoopCell alloc] initWithReuseIdentifier:@"loop"] autorelease];
    [cell show:[_loops objectAtIndex:path.row] number:path.row + 1];
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:NO];
    [self open:[_loops objectAtIndex:path.row] animated:YES];
}

- (void)openLoopNamed:(NSString *)title {
    if ([title isEqualToString:@"play"]) {
        [[LoopPlayer shared] toggle];
        return;
    }
    BOOL inMenu = self.navigationController.topViewController == self;
    [self.navigationController popToRootViewControllerAnimated:![title length]];
    for (Loop *loop in [Loop all]) {
        if ([loop.title isEqualToString:title]) {
            [self open:loop animated:inMenu];
            return;
        }
    }
}

- (void)dealloc {
    [_loops release];
    [super dealloc];
}

@end
