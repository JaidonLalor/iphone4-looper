#!/usr/bin/env python3
"""Move where a loop starts, without cutting it again. The loop has no seam, so nothing is lost.

usage: start_loop.py <title> <samples>      (44100 a second, negative for earlier)

Aim for 23 ms before the first beat: Looper fades in for that long when you press play.
Then run: make loops
"""
import pathlib, plistlib, re, subprocess, sys

title, shift = sys.argv[1], int(sys.argv[2])
root = pathlib.Path(__file__).resolve().parent.parent
file = root / "loops" / title / "audio.pcm"
audio = file.read_bytes()
length = len(audio) // 4
shift %= length
file.write_bytes(audio[shift * 4:] + audio[:shift * 4])

notes = root / "loops.txt"
line = re.compile(rf"^({re.escape(title)} \| .* \| )(\d+)( \| {length})$", re.M)
text, found = line.subn(lambda m: f"{m[1]}{int(m[2]) + shift}{m[3]}", notes.read_text())
if not found: print(f"{title} is not in loops.txt with this length, so its start there is unchanged")
notes.write_text(text)

info = plistlib.loads((file.parent / "info.plist").read_bytes())
beat = []
if "beat" in info: # the dancer's downbeat moves too, kept within the first four beats
    beat = [str(info["beat"]), str(round((info["firstBeat"] - shift / 44100) % (4 * info["beat"]), 4))]
subprocess.run([sys.executable, root / "tools/add_loop.py", title, info["artist"], *beat], check=True)
