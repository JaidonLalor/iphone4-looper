#!/usr/bin/env python3
"""Draw the home screen icon: a tiny antialiased "l", enlarged until its
gray pixels show, each one dithered. Under glass, like the icons of the time.

usage: make_icon.py <folder> [zoomed preview.png]
"""
import math, struct, sys, zlib

TOP, BOTTOM, MATCHA = (20, 21, 20), (6, 7, 6), (174, 196, 140)

# How dark each gray pixel of the letter is, 0 to f. After JetBrains Mono, the app's small type.
LETTER = [
    ".368863..",
    "9ffffc4..",
    "579bff5..",
    "...9ff4..",
    "...8ff5..",
    "...9ff4..",
    "...8ff5..",
    "...9ff5..",
    "...7ff9.2",
    "...3dffff",
    "....48a95",
]
CELL, DOT = 4, 1  # in points
PATTERN = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def lit(x, y):
    """Is there ink here? In points from the icon's corner."""
    x, y = x - (57 - CELL * len(LETTER[0])) // 2, y - (57 - CELL * len(LETTER)) // 2
    if not (0 <= x < CELL * len(LETTER[0]) and 0 <= y < CELL * len(LETTER)): return False
    shade = LETTER[int(y // CELL)][int(x // CELL)]
    return shade != "." and int(shade, 16) * 17 / 16 > PATTERN[int(y // DOT) % 4][int(x // DOT) % 4]

def over(base, color, alpha): return tuple(b + (c - b) * alpha for b, c in zip(base, color))

def depth(x, y, size, radius):
    """Distance inside the edge of the rounded square."""
    dx, dy = max(radius - x, x - size + radius), max(radius - y, y - size + radius)
    if dx > 0 and dy > 0: return radius - math.hypot(dx, dy)
    return min(x, y, size - x, size - y)

def color(x, y, size, scale):
    """The icon at one point, in points of the finished size. Returns r, g, b, alpha."""
    inside = depth(x, y, size, 10 * scale)
    if inside < 0: return (0, 0, 0, 0)
    v = y / size
    c = over(TOP, BOTTOM, v)
    if lit(x / scale, y / scale): c = MATCHA
    # Shine: the lower edge is a wide ellipse, as on Apple's icons of the time.
    if ((x / size - 0.5) / 1.05) ** 2 + ((v + 0.5) / 0.98) ** 2 < 1: c = over(c, (255, 255, 255), 0.17 - 0.22 * v)
    if inside < scale / 2: c = over(c, (255, 255, 255), 0.62 - 0.34 * v)  # light outline
    return (*c, 1)

def png(path, width, height, pixel):
    raw = b"".join(b"\0" + b"".join(pixel(x, y) for x in range(width)) for y in range(height))
    chunk = lambda kind, data: struct.pack(">L", len(data)) + kind + data + struct.pack(">L", zlib.crc32(kind + data))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">LLBBBBB", width, height, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))

def draw(scale, path, zoom=1):
    # iOS leaves the icons of apps in /Applications as they are: it wants the corners already
    # rounded, on a slightly larger canvas that has room for a shadow.
    size, samples = 57 * scale, 4
    def pixel(px, py):
        total = [0, 0, 0, 0]
        for i in range(samples * samples):
            x = (px + (i % samples + 0.5) / samples) / zoom - scale
            y = (py + (i // samples + 0.5) / samples) / zoom - scale // 2
            r, g, b, a = color(x, y, size, scale)
            total = [total[0] + r * a, total[1] + g * a, total[2] + b * a, total[3] + a]
        if not total[3]: return bytes(4)
        return bytes(round(v / total[3]) for v in total[:3]) + bytes([round(255 * total[3] / samples ** 2)])
    png(path, 59 * scale * zoom, 60 * scale * zoom, pixel)

draw(1, sys.argv[1] + "/Icon.png")
draw(2, sys.argv[1] + "/Icon@2x.png")
if len(sys.argv) > 2: draw(2, sys.argv[2], zoom=4)
