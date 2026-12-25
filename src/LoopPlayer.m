#import "LoopPlayer.h"
#import <AudioToolbox/AudioToolbox.h>
#import <AudioUnit/AudioUnit.h>
#import <libkern/OSAtomic.h>

static const double kSampleRate = 44100;
static const int kRampFrames = 1024; // fade on play and stop, so neither clicks

static void check(OSStatus status, const char *what) {
    if (status) NSLog(@"Looper: %s failed (%ld)", what, (long)status);
}

@interface LoopPlayer () {
@public
    NSString *_path;
    NSData *_data;
    const SInt16 *_samples;
    UInt32 _frames;
    AudioUnit _unit;
    // Shared with the audio thread: aligned 32-bit values, so reads and writes are atomic.
    volatile UInt32 _frame;
    volatile int _passes;
    volatile int _targetRamp;
    volatile int32_t _seek; // frame to jump to, or -1
    int _ramp; // audio thread only
    BOOL _playing;
}
- (void)interrupted:(BOOL)began;
@end

static OSStatus render(void *ref, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *time,
                       UInt32 bus, UInt32 count, AudioBufferList *io) {
    LoopPlayer *p = (LoopPlayer *)ref;
    SInt16 *out = io->mBuffers[0].mData;
    UInt32 frame = p->_frame;
    int ramp = p->_ramp, target = p->_targetRamp;
    for (UInt32 i = 0; i < count; i++) {
        if (p->_seek >= 0) { // fade out, jump, fade back in
            if (ramp > 0) ramp--;
            if (ramp == 0) {
                int32_t seek = p->_seek;
                frame = seek;
                OSAtomicCompareAndSwap32(seek, -1, &p->_seek); // unless a newer one just came in
            }
        } else if (ramp < target) ramp++;
        else if (ramp > target) ramp--;
        if (ramp == 0) {
            *out++ = 0;
            *out++ = 0;
            continue;
        }
        *out++ = p->_samples[2 * frame] * ramp / kRampFrames;
        *out++ = p->_samples[2 * frame + 1] * ramp / kRampFrames;
        if (++frame == p->_frames) {
            frame = 0;
            p->_passes++;
        }
    }
    p->_ramp = ramp;
    p->_frame = frame;
    return noErr;
}

static void interruption(void *ref, UInt32 state) {
    [(LoopPlayer *)ref interrupted:state == kAudioSessionBeginInterruption];
}

@implementation LoopPlayer

+ (LoopPlayer *)shared {
    static LoopPlayer *player;
    if (!player) player = [[LoopPlayer alloc] init];
    return player;
}

- (id)init {
    if (!(self = [super init])) return nil;
    _seek = -1;

    check(AudioSessionInitialize(NULL, NULL, interruption, self), "audio session");
    UInt32 category = kAudioSessionCategory_MediaPlayback; // ignores the mute switch, keeps playing when locked
    check(AudioSessionSetProperty(kAudioSessionProperty_AudioCategory, sizeof category, &category), "category");

    AudioComponentDescription desc = {
        .componentType = kAudioUnitType_Output,
        .componentSubType = kAudioUnitSubType_RemoteIO,
        .componentManufacturer = kAudioUnitManufacturer_Apple,
    };
    check(AudioComponentInstanceNew(AudioComponentFindNext(NULL, &desc), &_unit), "output unit");

    AudioStreamBasicDescription format = {
        .mSampleRate = kSampleRate,
        .mFormatID = kAudioFormatLinearPCM,
        .mFormatFlags = kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
        .mBytesPerPacket = 4,
        .mFramesPerPacket = 1,
        .mBytesPerFrame = 4,
        .mChannelsPerFrame = 2,
        .mBitsPerChannel = 16,
    };
    check(AudioUnitSetProperty(_unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0, &format, sizeof format), "format");

    // Without this the unit stops being asked for audio once the screen locks.
    UInt32 maxFrames = 4096;
    check(AudioUnitSetProperty(_unit, kAudioUnitProperty_MaximumFramesPerSlice, kAudioUnitScope_Global, 0, &maxFrames, sizeof maxFrames), "slice size");

    AURenderCallbackStruct callback = { render, self };
    check(AudioUnitSetProperty(_unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &callback, sizeof callback), "callback");
    check(AudioUnitInitialize(_unit), "initialize");
    return self;
}

- (void)load:(NSString *)path audio:(NSData *)audio {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(stopUnit) object:nil];
    AudioOutputUnitStop(_unit); // returns once the audio thread is done with the old samples
    [_path release];
    [_data release];
    _path = [path copy];
    _data = [audio retain];
    _samples = [_data bytes];
    _frames = [_data length] / 4;
    _frame = 0;
    _passes = 0;
    _seek = -1;
    _ramp = _targetRamp = 0;
    _playing = NO;
}

- (void)play {
    if (!_frames) return;
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(stopUnit) object:nil];
    check(AudioSessionSetActive(true), "activate");
    _targetRamp = kRampFrames;
    check(AudioOutputUnitStart(_unit), "start");
    _playing = YES;
}

- (void)stop {
    _targetRamp = 0;
    _playing = NO;
    [self performSelector:@selector(stopUnit) withObject:nil afterDelay:0.2]; // after the fade
}

- (void)toggle {
    if (_playing) [self stop];
    else [self play];
    NSLog(@"Looper: %@", _playing ? @"playing" : @"stopped");
}

- (void)stopUnit {
    AudioOutputUnitStop(_unit);
}

- (void)seek:(double)seconds {
    if (!_frames) return;
    double length = self.duration;
    seconds = fmod(fmod(seconds, length) + length, length);
    _seek = MIN(_frames - 1, (UInt32)(seconds * kSampleRate));
}

// Goertzel filters: the strength of one frequency per column over the last 23 ms.
- (void)getLevels:(float *)levels count:(int)count {
    enum { window = 1024 };
    float mono[window];
    if (_frames < window) return;
    const SInt16 *s = _samples + 2 * MIN(_frame, _frames - window);
    for (int i = 0; i < window; i++) mono[i] = (s[2 * i] + s[2 * i + 1]) / 65536.0f;
    for (int band = 0; band < count; band++) {
        float hz = 60 * powf(2, band * 7.5f / (count - 1)); // 60 Hz to 11 kHz
        float k = 2 * cosf(2 * M_PI * hz / kSampleRate), a = 0, b = 0;
        for (int i = 0; i < window; i++) {
            float next = mono[i] + k * a - b;
            b = a;
            a = next;
        }
        float power = MAX(1e-9f, a * a + b * b - k * a * b) * 4 / ((float)window * window);
        float loudness = (10 * log10f(power) + 56 + band * 3.5f) / 44; // treble is quieter, so lift it
        levels[band] = MIN(1, MAX(0, loudness));
    }
}

- (void)interrupted:(BOOL)began {
    if (began) AudioOutputUnitStop(_unit);
    else if (_playing) [self play];
}

- (NSString *)path { return _path; }
- (BOOL)playing { return _playing; }
- (int)passes { return _passes; }
- (double)duration { return _frames / kSampleRate; }
- (double)position {
    int32_t seek = _seek;
    return (seek >= 0 ? seek : _frame) / kSampleRate;
}

- (void)dealloc {
    if (_unit) {
        AudioOutputUnitStop(_unit);
        AudioComponentInstanceDispose(_unit);
    }
    [_path release];
    [_data release];
    [super dealloc];
}

@end
