#!/usr/bin/env python3
"""Draw the home screen icon: a drifting pattern of dithered cells, read like the player's scrub
panel. Cream has been played, matcha is still to come, and the playhead is between them.

usage: make_icon.py <folder> [zoomed preview.png]
"""
import math, struct, sys, zlib

INK, CREAM, MATCHA, WHITE = (13, 14, 13), (232, 234, 226), (166, 187, 133), (255, 255, 255)
MARGIN, SIZE = 7.5, 42  # of black around the pattern, and its width, in points
CELLS = 7  # across and down
PLAYHEAD = (24, 3)  # dot across, row of cells down
PATTERN = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def shade(column, row):
    """How light a cell is: 0 is black, 16 is solid."""
    return 8 + 8 * math.sin(column * 0.9 + row * 0.7) * math.cos(row * 0.8 - column * 0.35)

def art(x, y):
    """The color of the dot at a point. Dots are 1 point."""
    x, y = math.floor(x - MARGIN), math.floor(y - MARGIN)
    if not (0 <= x < SIZE and 0 <= y < SIZE): return INK
    column, row = x * CELLS // SIZE, y * CELLS // SIZE
    head, line = PLAYHEAD
    if row == line and head - 1 <= x <= head + 2: return WHITE if head <= x < head + 2 else INK
    if shade(column, row) <= PATTERN[y % 4][x % 4]: return INK
    return CREAM if (row, x) < (line, head) else MATCHA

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
    c = art(x, y)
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
