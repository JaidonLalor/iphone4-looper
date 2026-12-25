#import "Pixels.h"
#import "Theme.h"

// Fills one rectangle per '#'. Pixels bigger than 4 pt get a hairline gap so the grid shows.
static void drawRows(const char *const *rows, int count, CGFloat x, CGFloat y, CGFloat pixel) {
    CGContextRef c = UIGraphicsGetCurrentContext();
    CGFloat gap = pixel > 4 ? 1 : 0;
    for (int row = 0; row < count; row++)
        for (int col = 0; rows[row][col]; col++)
            if (rows[row][col] == '#')
                CGContextFillRect(c, CGRectMake(x + col * pixel, y + row * pixel, pixel - gap, pixel - gap));
}

#pragma mark - Time

static const char *const kGlyphs[][7] = {
    {".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."},
    {"..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."},
    {"####.", "....#", "....#", ".###.", "#....", "#....", "#####"},
    {"####.", "....#", "....#", ".###.", "....#", "....#", "####."},
    {"#...#", "#...#", "#...#", "#####", "....#", "....#", "....#"},
    {"#####", "#....", "#....", "####.", "....#", "....#", "####."},
    {".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."},
    {"#####", "....#", "....#", "...#.", "..#..", "..#..", "..#.."},
    {".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."},
    {".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."},
    {".", ".", "#", ".", "#", ".", "."},                                 // :
};

@implementation PixelTime {
    CGFloat _pixel, _x;
    NSTextAlignment _align;
}

@synthesize text = _text, color = _color;

- (id)initWithPoint:(CGPoint)top pixel:(CGFloat)pixel align:(NSTextAlignment)align {
    if (!(self = [super initWithFrame:CGRectMake(top.x, top.y, 0, 7 * pixel)])) return nil;
    _pixel = pixel;
    _x = top.x;
    _align = align;
    self.opaque = NO;
    self.userInteractionEnabled = NO;
    return self;
}

static int glyphFor(unichar ch) { return ch == ':' ? 10 : ch - '0'; }

- (void)setText:(NSString *)text {
    if ([text isEqualToString:_text]) return;
    [_text release];
    _text = [text copy];
    int columns = -1;
    for (NSUInteger i = 0; i < [_text length]; i++) columns += strlen(kGlyphs[glyphFor([_text characterAtIndex:i])][0]) + 1;
    CGRect frame = self.frame;
    frame.size.width = MAX(0, columns) * _pixel;
    CGFloat shift = _align == NSTextAlignmentCenter ? 0.5 : _align == NSTextAlignmentRight ? 1 : 0;
    frame.origin.x = floor(_x - frame.size.width * shift);
    self.frame = frame;
    [self setNeedsDisplay];
}

- (void)setColor:(UIColor *)color {
    if (color == _color) return;
    [_color release];
    _color = [color retain];
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    [_color setFill];
    CGFloat x = 0;
    for (NSUInteger i = 0; i < [_text length]; i++) {
        const char *const *rows = kGlyphs[glyphFor([_text characterAtIndex:i])];
        drawRows(rows, 7, x, 0, _pixel);
        x += (strlen(rows[0]) + 1) * _pixel;
    }
}

- (void)dealloc {
    [_text release];
    [_color release];
    [super dealloc];
}

@end

#pragma mark - Icons

static const char *const kIcons[][7] = {
    {"##.....", "####...", "######.", "#######", "######.", "####...", "##....."},
    {".......", ".#####.", ".#####.", ".#####.", ".#####.", ".#####.", "......."},
    {".......", "#.#####", ".......", "#.#####", ".......", "#.#####", "......."},
};

@implementation PixelIcon

@synthesize icon = _icon, color = _color;

- (id)initWithOrigin:(CGPoint)origin {
    if (!(self = [super initWithFrame:CGRectMake(origin.x, origin.y, 14, 14)])) return nil;
    self.opaque = NO;
    self.userInteractionEnabled = NO;
    return self;
}

- (void)setIcon:(Icon)icon {
    if (icon == _icon) return;
    _icon = icon;
    [self setNeedsDisplay];
}

- (void)setColor:(UIColor *)color {
    if (color == _color) return;
    [_color release];
    _color = [color retain];
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    [_color setFill];
    drawRows(kIcons[_icon], 7, 0, 0, 2);
}

- (void)dealloc {
    [_color release];
    [super dealloc];
}

@end

#pragma mark - Logo

static const CGFloat kLogoPixel = 2.5;
static const char *const kLogo[] = {
    "#...........................",
    "#...........................",
    "#...........####...###..#.##",
    "#...........#...#.#...#.##..",
    "#...........#...#.#####.#...",
    "#...........#...#.#.....#...",
    "#...........####...###..#...",
    "............#...............",
    "............#...............",
};
// The joined o's as one path, traced like a figure eight. Offsets from (2, 2) in the word.
static const signed char kLoop[][2] = {
    {4,2},{4,1},{3,0},{2,0},{1,0},{0,1},{0,2},{0,3},{1,4},{2,4},{3,4},{4,3},
    {4,2},{4,1},{5,0},{6,0},{7,0},{8,1},{8,2},{8,3},{7,4},{6,4},{5,4},{4,3},
};
enum { LoopLength = sizeof kLoop / sizeof *kLoop, TailLength = 5 };

@implementation Logo {
    NSTimer *_timer;
    int _head;
}

@synthesize running = _running;

- (id)initWithOrigin:(CGPoint)origin {
    if (!(self = [super initWithFrame:CGRectMake(origin.x, origin.y, 28 * kLogoPixel, 9 * kLogoPixel)])) return nil;
    self.opaque = NO;
    self.userInteractionEnabled = NO;
    return self;
}

- (void)setRunning:(BOOL)running {
    if (running == _running) return;
    _running = running;
    [_timer invalidate]; // the timer holds on to self, so stop it before letting go of the logo
    _timer = running ? [NSTimer scheduledTimerWithTimeInterval:0.08 target:self selector:@selector(step) userInfo:nil repeats:YES] : nil;
    [self setNeedsDisplay];
}

- (void)step {
    _head = (_head + 1) % LoopLength;
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    [Ink() setFill];
    drawRows(kLogo, 9, 0, 0, kLogoPixel);
    CGContextRef c = UIGraphicsGetCurrentContext();
    for (int pass = 0; pass < 2; pass++) { // the whole loop, then the light on top
        if (pass && !_running) break;
        [(pass ? Matcha() : Leaf()) setFill];
        for (int i = 0; i < (pass ? TailLength : LoopLength); i++) {
            const signed char *p = kLoop[pass ? (_head - i + LoopLength) % LoopLength : i];
            CGContextFillRect(c, CGRectMake((2 + p[0]) * kLogoPixel, (2 + p[1]) * kLogoPixel, kLogoPixel, kLogoPixel));
        }
    }
}

@end
