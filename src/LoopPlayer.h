#import <Foundation/Foundation.h>

// Plays raw 16-bit 44.1 kHz stereo audio in an endless loop with no gap at the join.
// There is one player, so a loop keeps going while you browse the menu.
@interface LoopPlayer : NSObject

+ (LoopPlayer *)shared;
- (void)load:(NSString *)path audio:(NSData *)audio;
- (void)play;
- (void)stop;
- (void)toggle;
@property (nonatomic, readonly) int passes; // times it has come round since loading
- (void)seek:(double)seconds; // wraps around the loop
- (void)getLevels:(float *)levels count:(int)count; // loudness now, bass to treble, 0 to 1

@property (nonatomic, readonly) NSString *path; // what is loaded, or nil
@property (nonatomic, readonly) BOOL playing;
@property (nonatomic, readonly) double duration;
@property (nonatomic, readonly) double position;

@end
