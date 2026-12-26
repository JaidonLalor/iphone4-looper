#!/usr/bin/env python3
"""Describe a loop for Looper: title, artist, and the loudness pattern drawn on its player.

usage: add_loop.py <title> <artist> [<beat> <first>]     (audio already in loops/<title>/audio.pcm)

The dancer needs the length of a beat and where a downbeat falls, both in seconds. Left out,
they stay as they were.

To make the audio: decode with ffmpeg, find the repeat with find_loop.c, cut with cut_loop.c.
Then run: make loops
"""
import array, pathlib, plistlib, sys

PARTS, SHADES = 81, 16

title, artist, *beat = sys.argv[1:]
folder = pathlib.Path(__file__).resolve().parent.parent / "loops" / title
audio = array.array("h", (folder / "audio.pcm").read_bytes())
size = len(audio) // PARTS
loudness = []
for i in range(PARTS):
    part = audio[i * size:(i + 1) * size:14]
    loudness.append((sum(v * v for v in part) / len(part)) ** 0.5)
ranked = sorted(loudness)
quiet, loud = ranked[PARTS // 20], ranked[-PARTS // 20]
wave = bytes(round(min(SHADES, max(1, 2 + (SHADES - 2) * (v - quiet) / (loud - quiet + 1)))) for v in loudness)
file = folder / "info.plist"
info = plistlib.loads(file.read_bytes()) if file.exists() else {}
info.update(title=title, artist=artist, wave=wave)
if beat: info.update(beat=float(beat[0]), firstBeat=float(beat[1]))
file.write_bytes(plistlib.dumps(info))
print(f"{title:18} {len(audio) / 88200:6.1f} s  {wave.hex()[1::2] if max(wave) < 16 else ' '.join(map(str, wave))}")
