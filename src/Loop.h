#import <Foundation/Foundation.h>

// One folder in the library: audio.pcm and info.plist.
@interface Loop : NSObject

+ (NSArray *)all;

@property (nonatomic, readonly) NSString *folder;
@property (nonatomic, readonly) NSString *title;
@property (nonatomic, readonly) NSString *artist;
@property (nonatomic, readonly) double duration;
@property (nonatomic, readonly) NSData *wave; // loudness of 81 equal parts, 0 to 16
- (NSString *)pathTo:(NSString *)file;

@end

NSString *ClockString(double seconds); // 208 -> "3:28"
