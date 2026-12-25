#!/usr/bin/env python3
"""Draw the home screen icon: a tiny antialiased "l", enlarged until its gray pixels show,
each one dithered.

usage: make_icon.py <folder> [zoomed preview.png]
"""
import math, struct, sys, zlib

TOP, BOTTOM, CREAM = (32, 33, 32), (14, 15, 14), (232, 234, 226)

# How light each gray pixel of the letter is, 0 to f. After Baskerville SemiBold.
LETTER = [
    "1586.",
    "4cf8.",
    ".5f8.",
    ".4f8.",
    ".4f8.",
    ".4f8.",
    ".5f8.",
    ".5ff5",
]
LEFT, UP = 17.5, 10.5  # points from the icon's corner, which centers it
CELL = 4.5  # points per gray pixel; dots stay 1 point, so they stay sharp
PATTERN = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def lit(x, y):
    """Is this point inside a dot of the letter?"""
    x, y = math.floor(x - LEFT), math.floor(y - UP)
    if not (0 <= x < CELL * len(LETTER[0]) and 0 <= y < CELL * len(LETTER)): return False
    shade = LETTER[int(y / CELL)][int(x / CELL)]
    return shade != "." and int(shade, 16) * 16 / 15 > PATTERN[y % 4][(x - 1) % 4] + 0.5  # shifted so the left edge is even

def mix(a, b, t): return tuple(p + (q - p) * t for p, q in zip(a, b))

def depth(x, y, size, radius):
    """Distance inside the edge of the rounded square."""
    dx, dy = max(radius - x, x - size + radius), max(radius - y, y - size + radius)
    if dx > 0 and dy > 0: return radius - math.hypot(dx, dy)
    return min(x, y, size - x, size - y)

def color(x, y):
    """The icon at a point. Returns r, g, b, alpha."""
    inside = depth(x, y, 57, 10)
    if inside < 0: return (0, 0, 0, 0)
    c = CREAM if lit(x, y) else mix(TOP, BOTTOM, y / 57)
    if inside < 0.5: c = mix(c, (255, 255, 255), 0.26 - 0.12 * y / 57)  # outline
    return (*c, 1)

def draw(scale, path):
    # iOS leaves the icons of apps in /Applications as they are: it wants the corners already
    # rounded, on a slightly larger canvas that has room for a shadow.
    width, height, samples = 59 * scale, 60 * scale, 4
    raw = b""
    for py in range(height):
        raw += b"\0"
        for px in range(width):
            total = [0, 0, 0, 0]
            for i in range(samples * samples):
                x = (px + (i % samples + 0.5) / samples) / scale - 1
                y = (py + (i // samples + 0.5) / samples) / scale - 0.5
                r, g, b, a = color(x, y)
                total = [total[0] + r * a, total[1] + g * a, total[2] + b * a, total[3] + a]
            if total[3]: raw += bytes(round(v / total[3]) for v in total[:3]) + bytes([round(255 * total[3] / samples ** 2)])
            else: raw += bytes(4)
    chunk = lambda kind, data: struct.pack(">L", len(data)) + kind + data + struct.pack(">L", zlib.crc32(kind + data))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">LLBBBBB", width, height, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))

draw(1, sys.argv[1] + "/Icon.png")
draw(2, sys.argv[1] + "/Icon@2x.png")
if len(sys.argv) > 2: draw(8, sys.argv[2])
