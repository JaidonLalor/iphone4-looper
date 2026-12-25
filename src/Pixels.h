#import <UIKit/UIKit.h>

// Bitmap lettering and icons, drawn as separate square pixels.

// A time such as "3:28".
@interface PixelTime : UIView
- (id)initWithPoint:(CGPoint)top pixel:(CGFloat)pixel align:(NSTextAlignment)align; // 7 pixels tall
@property (nonatomic, copy) NSString *text;
@property (nonatomic, retain) UIColor *color;
@end

typedef enum { IconPlay, IconStop, IconMenu } Icon;

@interface PixelIcon : UIView
- (id)initWithOrigin:(CGPoint)origin; // 14 pt square
@property (nonatomic) Icon icon;
@property (nonatomic, retain) UIColor *color;
@end

// The word "looper", its two o's joined into an endless loop. A light runs round it when playing.
@interface Logo : UIView
- (id)initWithOrigin:(CGPoint)origin;
@property (nonatomic) BOOL running;
@end
