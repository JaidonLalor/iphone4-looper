/* Cut a seamless loop from raw 44.1 kHz stereo float audio.
 *
 *   ffmpeg -i song.mp3 -map 0:a:0 -ac 2 -ar 44100 -f f32le song.f32
 *   cut_loop song.f32 <start sample> <length in samples> loop.pcm
 *
 * The length must be the exact repeat period of the music. The first 10 ms fades from
 * the audio that follows the loop's end into the loop's start, so the join is continuous.
 * Output is raw 16-bit stereo, the format Looper plays.
 */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define FADE 441

int main(int argc, char **argv) {
    if (argc != 5) { fprintf(stderr, "usage: cut_loop in.f32 start length out.pcm\n"); return 2; }
    long start = atol(argv[2]), length = atol(argv[3]), total = length + FADE;
    float *x = malloc(total * 8);
    int16_t *out = malloc(length * 4);
    FILE *in = fopen(argv[1], "rb");
    if (!in || fseek(in, start * 8, SEEK_SET) || fread(x, 8, total, in) != (size_t)total) {
        fprintf(stderr, "could not read %ld frames at %ld\n", total, start); return 1;
    }
    for (long i = 0; i < FADE; i++) {
        float g = (float)i / FADE;
        for (int c = 0; c < 2; c++) x[2*i+c] = g * x[2*i+c] + (1 - g) * x[2*(length+i)+c];
    }
    float peak = 0;
    for (long i = 0; i < 2 * length; i++) peak = fmaxf(peak, fabsf(x[i]));
    float gain = peak > 0.98f ? 0.98f / peak : 1;
    for (long i = 0; i < 2 * length; i++) out[i] = (int16_t)lrintf(x[i] * gain * 32767);
    FILE *f = fopen(argv[4], "wb");
    if (!f || fwrite(out, 4, length, f) != (size_t)length || fclose(f)) { perror(argv[4]); return 1; }
    printf("%ld frames, %.3f s, peak %.3f, gain %.3f\n", length, length / 44100.0, peak, gain);
    return 0;
}
