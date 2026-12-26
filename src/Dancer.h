#import <UIKit/UIKit.h>

// A little pixel person who grooves to the music, and sits down when it stops.
@interface Dancer : UIView
- (id)initWithOrigin:(CGPoint)origin; // 28 by 32 pt
- (void)danceAtBeat:(double)beat;     // beats since a downbeat, with fractions
- (void)restAtTime:(double)seconds;   // any steady clock, for the slow nod
@end
