#import <UIKit/UIKit.h>

// The look: black, white, gray and matcha. One huge pixel clock, everything else small.

UIColor *Ink(void);    // player background, text on light
UIColor *Paper(void);  // menu background, text and icons on dark
UIColor *Tint(void);   // the selected row on the menu
UIColor *Gray(void);   // switched off
UIColor *Quiet(void);  // small text on dark
UIColor *Tile(void);   // panels on the player
UIColor *Pine(void);   // the play button
UIColor *Moss(void);   // unlit dots on a tile
UIColor *Leaf(void);   // dark matcha
UIColor *Matcha(void); // light matcha

UIFont *Sans(CGFloat size);
UILabel *AddLabel(UIView *view, CGRect frame, UIFont *font, UIColor *color);
void SetText(UILabel *label, NSString *text); // skips the redraw if nothing changed
