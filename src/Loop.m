#import "Loop.h"

static NSString *const kLibrary = @"/var/mobile/Library/Looper";

@implementation Loop

@synthesize folder = _folder, title = _title, artist = _artist, duration = _duration, wave = _wave, beat = _beat, firstBeat = _firstBeat;

+ (NSArray *)all {
    NSMutableArray *loops = [NSMutableArray array];
    NSFileManager *files = [NSFileManager defaultManager];
    NSArray *names = [[files contentsOfDirectoryAtPath:kLibrary error:NULL] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    for (NSString *name in names) {
        Loop *loop = [[[Loop alloc] initWithFolder:[kLibrary stringByAppendingPathComponent:name]] autorelease];
        if (loop) [loops addObject:loop];
    }
    return loops;
}

- (id)initWithFolder:(NSString *)folder {
    if (!(self = [super init])) return nil;
    _folder = [folder copy];
    NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:[self pathTo:@"info.plist"]];
    unsigned long long bytes = [[[NSFileManager defaultManager] attributesOfItemAtPath:[self pathTo:@"audio.pcm"] error:NULL] fileSize];
    if (!info || !bytes) {
        [self release];
        return nil;
    }
    _title = [[info objectForKey:@"title"] copy];
    _artist = [[info objectForKey:@"artist"] copy];
    _duration = bytes / 4 / 44100.0;
    _wave = [[info objectForKey:@"wave"] retain];
    _beat = [[info objectForKey:@"beat"] doubleValue] ?: 0.6;
    _firstBeat = [[info objectForKey:@"firstBeat"] doubleValue];
    return self;
}

- (NSString *)pathTo:(NSString *)file {
    return [_folder stringByAppendingPathComponent:file];
}

- (void)dealloc {
    [_folder release];
    [_title release];
    [_artist release];
    [_wave release];
    [super dealloc];
}

@end

NSString *ClockString(double seconds) {
    int s = seconds;
    return [NSString stringWithFormat:@"%d:%02d", s / 60, s % 60];
}
