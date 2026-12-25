/* Find where a long "extended" edit repeats itself, to the exact sample.
 *
 *   ffmpeg -i song.mp3 -map 0:a:0 -t 900 -ac 2 -ar 44100 -f f32le song.f32
 *   find_loop song.f32 [shortest repeat to consider, default 45 s] [longest]
 *
 * Prints the strongest repeat periods, then for the best one a map with one character per
 * 2 s: how closely the audio there matches the audio one period later (9 = identical).
 * Build: clang -O2 find_loop.c -framework Accelerate -o find_loop
 */
#include <Accelerate/Accelerate.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

enum { RATE = 44100, STEP = 10, LOG2N = 23 };

static double similarity(const float *x, long a, long b, long n) {
    double ab = 0, aa = 1e-12, bb = 1e-12;
    for (long i = 0; i < n; i++) {
        double p = x[2*(a+i)] + x[2*(a+i)+1], q = x[2*(b+i)] + x[2*(b+i)+1];
        ab += p * q; aa += p * p; bb += q * q;
    }
    return ab / sqrt(aa * bb);
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: find_loop in.f32 [shortest] [longest]\n"); return 2; }
    double shortest = argc > 2 ? atof(argv[2]) : 45;
    FILE *f = fopen(argv[1], "rb");
    if (!f) { perror(argv[1]); return 1; }
    fseek(f, 0, SEEK_END);
    long frames = ftell(f) / 8, half = 1L << (LOG2N - 1), n = frames / STEP;
    if (n > half) n = half;
    rewind(f);
    float *x = malloc(frames * 8);
    if (fread(x, 8, frames, f) != (size_t)frames) return 1;

    // Autocorrelation at 4.4 kHz, by FFT, normalized by the energy of the overlapping parts.
    float *low = calloc(half * 2, 4);
    double *energy = calloc(n + 1, 8);
    for (long i = 0; i < n; i++) {
        for (int j = 0; j < STEP * 2; j++) low[i] += x[i * STEP * 2 + j];
        energy[i + 1] = energy[i] + low[i] * low[i];
    }
    DSPSplitComplex z = { malloc(half * 4), malloc(half * 4) };
    FFTSetup fft = vDSP_create_fftsetup(LOG2N, kFFTRadix2);
    vDSP_ctoz((DSPComplex *)low, 2, &z, 1, half);
    vDSP_fft_zrip(fft, &z, 1, LOG2N, FFT_FORWARD);
    float dc = z.realp[0] * z.realp[0], ny = z.imagp[0] * z.imagp[0];
    for (long i = 0; i < half; i++) { z.realp[i] = z.realp[i] * z.realp[i] + z.imagp[i] * z.imagp[i]; z.imagp[i] = 0; }
    z.realp[0] = dc; z.imagp[0] = ny;
    vDSP_fft_zrip(fft, &z, 1, LOG2N, FFT_INVERSE);
    vDSP_ztoc(&z, 1, (DSPComplex *)low, 2, half);
    double scale = energy[n] / low[0];

    long first = shortest * RATE / STEP, last = n - 30L * RATE / STEP, best = 0;
    if (argc > 3 && atof(argv[3]) * RATE / STEP < last) last = atof(argv[3]) * RATE / STEP;
    for (long k = first; k < last; k++) low[k] = low[k] * scale / sqrt(energy[n - k] * (energy[n] - energy[k]) + 1e-12);
    printf("repeats:");
    for (int found = 0; found < 6; found++) {
        long top = first;
        for (long k = first; k < last; k++) if (low[k] > low[top]) top = k;
        printf("  %.2fs %.3f", top * STEP / (double)RATE, low[top]);
        if (!best) best = top;
        for (long k = top - RATE / STEP / 2; k < top + RATE / STEP / 2; k++) if (k >= first && k < last) low[k] = -1;
    }

    // Exact period: the shift that matches best where the two passes are most alike.
    long at = 0, period = best * STEP, window = 4L * RATE;
    double top = -1;
    for (long t = 0; t + period + window + 100 < frames; t += window) {
        double s = similarity(x, t, t + period, window);
        if (s > top) { top = s; at = t; }
    }
    long center = period; top = -1;
    for (long p = center - 60; p <= center + 60; p++) {
        double s = similarity(x, at, at + p, window);
        if (s > top) { top = s; period = p; }
    }
    printf("\nperiod %ld samples (%.3f s), best match %.5f at %.0f s\n", period, period / (double)RATE, top, at / (double)RATE);
    for (long t = 0, i = 0; t + period + 2 * RATE <= frames; t += 2 * RATE, i++) {
        if (i % 60 == 0) printf("\n%4lds ", i * 2);
        double s = similarity(x, t, t + period, 2 * RATE);
        putchar(s > 0.99 ? '9' : s < 0.1 ? '.' : '0' + (int)(s * 9));
    }
    putchar('\n');
    return 0;
}
