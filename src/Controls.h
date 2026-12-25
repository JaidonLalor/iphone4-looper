#import <UIKit/UIKit.h>

// Both controls fill the same 126 pt square, so they line up side by side.

// Dots whose columns light up with the music, bass on the left.
@interface DotMeter : UIView
- (id)initWithOrigin:(CGPoint)origin;
- (void)showLevels:(const float *)levels; // DotColumns values from 0 to 1
@end
enum { DotColumns = 9, DotRows = 9 };

// The whole loop as nine lines of nine cells, read like text: denser where it is louder, with a
// cursor at the current moment. Touch or drag anywhere to go there. Sends EditingDidEnd when
// the finger lifts.
@interface LoopText : UIControl
- (id)initWithOrigin:(CGPoint)origin wave:(NSData *)wave;
@property (nonatomic) double progress; // 0 to 1
@property (nonatomic, readonly) BOOL scrubbing; // progress is then the finger's to set
@end
enum { TextColumns = 9, TextLines = 9 };
