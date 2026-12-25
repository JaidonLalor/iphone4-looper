#import "MenuController.h"
#import "Loop.h"
#import "LoopPlayer.h"
#import "Pixels.h"
#import "PlayerController.h"
#import "Theme.h"

#pragma mark - Row

@interface LoopCell : UITableViewCell {
    Loop *_loop;
    UILabel *_number, *_title, *_time;
}
- (void)show:(Loop *)loop number:(int)number;
- (void)update; // call often: shows whether it is playing, and where
@end

@implementation LoopCell

- (id)initWithReuseIdentifier:(NSString *)identifier {
    if (!(self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier])) return nil;
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    _number = AddLabel(self.contentView, CGRectMake(18, 12, 30, 16), Mono(10), Gray());
    _title = AddLabel(self.contentView, CGRectMake(50, 9, 200, 22), Sans(15), Ink());
    _time = AddLabel(self.contentView, CGRectMake(242, 12, 60, 16), Mono(10), Gray());
    _time.textAlignment = NSTextAlignmentRight;
    return self;
}

- (void)show:(Loop *)loop number:(int)number {
    [_loop autorelease];
    _loop = [loop retain];
    _number.text = [NSString stringWithFormat:@"%02d", number];
    _title.text = loop.title;
    [self update];
}

- (void)update {
    LoopPlayer *player = [LoopPlayer shared];
    BOOL current = [_loop.folder isEqualToString:player.path], playing = current && player.playing;
    _title.textColor = playing ? Leaf() : Ink();
    _number.textColor = _time.textColor = playing ? Leaf() : Gray();
    SetText(_time, ClockString(current ? player.position : _loop.duration));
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
}

- (void)loadView {
    UIView *view = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 460)] autorelease];
    view.backgroundColor = Paper();
    self.view = view;
    _logo = [[[Logo alloc] initWithOrigin:CGPointMake(18, 20)] autorelease];
    [view addSubview:_logo];

    _table = [[[UITableView alloc] initWithFrame:CGRectMake(0, 60, 320, 400) style:UITableViewStylePlain] autorelease];
    _table.backgroundColor = [UIColor clearColor];
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.rowHeight = 40;
    _table.alwaysBounceVertical = NO;
    _table.dataSource = self;
    _table.delegate = self;
    [view addSubview:_table];
}

- (void)refresh {
    [[_table visibleCells] makeObjectsPerformSelector:@selector(update)];
    _logo.running = [LoopPlayer shared].playing;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_loops release];
    _loops = [[Loop all] retain];
    [_table reloadData];
    [self refresh];
    _timer = [NSTimer scheduledTimerWithTimeInterval:0.25 target:self selector:@selector(refresh) userInfo:nil repeats:YES];
    NSLog(@"Looper: menu, %d loops, font %@", (int)[_loops count], Sans(10) && Mono(10) ? @"ok" : @"MISSING");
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

- (void)open:(Loop *)loop animated:(BOOL)animated {
    PlayerController *player = [[[PlayerController alloc] initWithLoop:loop] autorelease];
    [self.navigationController pushViewController:player animated:animated];
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:NO];
    [self open:[_loops objectAtIndex:path.row] animated:YES];
}

- (void)openLoopNamed:(NSString *)title {
    [self.navigationController popToRootViewControllerAnimated:NO];
    for (Loop *loop in [Loop all]) {
        if ([loop.title isEqualToString:title]) {
            [self open:loop animated:NO];
            return;
        }
    }
}

- (void)dealloc {
    [_loops release];
    [super dealloc];
}

@end
