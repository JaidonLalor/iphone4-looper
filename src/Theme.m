#import "Theme.h"

#define RGB(r, g, b) static UIColor *color; if (!color) color = [[UIColor colorWithRed:r / 255.0 green:g / 255.0 blue:b / 255.0 alpha:1] retain]; return color

UIColor *Ink(void) { RGB(15, 16, 14); }
UIColor *Paper(void) { RGB(228, 230, 224); }
UIColor *Tint(void) { RGB(207, 215, 192); }
UIColor *Gray(void) { RGB(104, 108, 100); }
UIColor *Tile(void) { RGB(62, 75, 50); }
UIColor *Moss(void) { RGB(43, 53, 34); }
UIColor *Leaf(void) { RGB(96, 117, 74); }
UIColor *Matcha(void) { RGB(166, 187, 133); }

UIFont *Sans(CGFloat size) { return [UIFont fontWithName:@"Geist-Regular" size:size]; }
UIFont *Mono(CGFloat size) { return [UIFont fontWithName:@"JetBrainsMono-Regular" size:size]; }

UILabel *AddLabel(UIView *view, CGRect frame, UIFont *font, UIColor *color) {
    UILabel *label = [[[UILabel alloc] initWithFrame:frame] autorelease];
    label.font = font;
    label.textColor = color;
    label.backgroundColor = [UIColor clearColor];
    [view addSubview:label];
    return label;
}

void SetText(UILabel *label, NSString *text) {
    if (![label.text isEqualToString:text]) label.text = text;
}
