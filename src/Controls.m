#import "Controls.h"
#import "Theme.h"

static const CGFloat kSide = 126;

static void fillDot(CGFloat x, CGFloat y, CGFloat size) {
    CGContextFillEllipseInRect(UIGraphicsGetCurrentContext(), CGRectMake(x - size / 2, y - size / 2, size, size));
}

#pragma mark - Meter

@implementation DotMeter {
    UIView *_lit[DotColumns];
    int _height[DotColumns];
}

static const CGFloat kPitch = 14, kDot = 7;

static UIImage *dots(int columns, UIColor *fill) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(columns * kPitch, DotRows * kPitch), NO, 0);
    [fill setFill];
    for (int x = 0; x < columns; x++)
        for (int y = 0; y < DotRows; y++) fillDot((x + 0.5) * kPitch, (y + 0.5) * kPitch, kDot);
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

- (id)initWithOrigin:(CGPoint)origin {
    if (!(self = [super initWithFrame:CGRectMake(origin.x, origin.y, kSide, kSide)])) return nil;
    [self addSubview:[[[UIImageView alloc] initWithImage:dots(DotColumns, Moss())] autorelease]];
    UIImage *column = dots(1, Paper());
    for (int i = 0; i < DotColumns; i++) {
        UIImageView *lit = [[[UIImageView alloc] initWithImage:column] autorelease];
        lit.contentMode = UIViewContentModeBottom;
        lit.clipsToBounds = YES;
        lit.frame = CGRectMake(i * kPitch, kSide, kPitch, 0);
        [self addSubview:lit];
        _lit[i] = lit;
    }
    return self;
}

- (void)showLevels:(const float *)levels {
    for (int i = 0; i < DotColumns; i++) {
        int height = levels[i] * DotRows + 0.5;
        if (height == _height[i]) continue;
        _height[i] = height;
        _lit[i].frame = CGRectMake(i * kPitch, (DotRows - height) * kPitch, kPitch, height * kPitch);
    }
}

@end

#pragma mark - Loop text

// Ordered dithering: a dot is on if the shade, 0 to 16, is above its place in this pattern.
static const int kPattern[4][4] = { {0, 8, 2, 10}, {12, 4, 14, 6}, {3, 11, 1, 9}, {15, 7, 13, 5} };

static UIImage *textImage(NSData *wave, UIColor *color) {
    const unsigned char *shades = [wave length] == TextColumns * TextLines ? [wave bytes] : NULL;
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(kSide, kSide), YES, 0);
    CGContextRef c = UIGraphicsGetCurrentContext();
    [Tile() setFill];
    CGContextFillRect(c, CGRectMake(0, 0, kSide, kSide));
    [color setFill];
    for (int y = 0; y < kSide; y++) {
        for (int x = 0; x < kSide; x++) {
            int cell = y / (int)kPitch * TextColumns + x / (int)kPitch;
            if ((shades ? shades[cell] : 8) > kPattern[y % 4][x % 4]) CGContextFillRect(c, CGRectMake(x, y, 1, 1));
        }
    }
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

@implementation LoopText {
    UIImage *_ahead, *_played;
    int _shown; // cursor position in half points, so it only redraws when that moves
}

@synthesize progress = _progress, scrubbing = _scrubbing;

- (id)initWithOrigin:(CGPoint)origin wave:(NSData *)wave {
    if (!(self = [super initWithFrame:CGRectMake(origin.x, origin.y, kSide, kSide)])) return nil;
    _ahead = [textImage(wave, Matcha()) retain];
    _played = [textImage(wave, Paper()) retain];
    return self;
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return CGRectContainsPoint(CGRectInset(self.bounds, -14, -14), point); // the whole tile
}

- (void)setProgress:(double)progress {
    _progress = progress;
    int shown = progress * TextLines * kSide * 2;
    if (shown == _shown) return;
    _shown = shown;
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    CGContextRef c = UIGraphicsGetCurrentContext();
    int line = _shown / (int)(kSide * 2);
    CGFloat x = _shown % (int)(kSide * 2) / 2.0, y = line * kPitch;
    [_ahead drawAtPoint:CGPointZero];
    CGContextSaveGState(c);
    CGRect played[] = { CGRectMake(0, 0, kSide, y), CGRectMake(0, y, x, kPitch) };
    CGContextClipToRects(c, played, 2);
    [_played drawAtPoint:CGPointZero];
    CGContextRestoreGState(c);
    [Ink() setFill];
    CGContextFillRect(c, CGRectMake(MIN(x, kSide - 2) - 1, y, 4, kPitch));
    [[UIColor whiteColor] setFill];
    CGContextFillRect(c, CGRectMake(MIN(x, kSide - 2), y, 2, kPitch));
}

- (void)touch:(UITouch *)touch {
    CGPoint p = [touch locationInView:self];
    int line = MIN(TextLines - 1, MAX(0, (int)(p.y / kPitch)));
    self.progress = (line + MIN(0.999, MAX(0, p.x / kSide))) / TextLines;
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    _scrubbing = YES;
    [self touch:touch];
    return YES;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    [self touch:touch];
    return YES;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    [self sendActionsForControlEvents:UIControlEventEditingDidEnd];
    _scrubbing = NO;
}

- (void)cancelTrackingWithEvent:(UIEvent *)event { _scrubbing = NO; }

- (void)dealloc {
    [_ahead release];
    [_played release];
    [super dealloc];
}

@end
