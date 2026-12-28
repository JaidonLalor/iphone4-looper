"""What the home screen icons share: colors, dither pattern, black badge with a thin outline.

An icon is a function that gives the color at a point of the 57 point badge.
"""
import math, struct, sys, zlib

INK, CREAM, MATCHA, WHITE = (13, 14, 13), (232, 234, 226), (166, 187, 133), (255, 255, 255)
MARGIN, SIZE = 7.5, 42  # of black around the drawing, and its width, in points
CELL = 6  # points across a cell of even shade
PATTERN = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def shade(column, row):
    """How light a cell is: 0 is black, 16 is solid."""
    return 8 + 8 * math.sin(column * 0.9 + row * 0.7) * math.cos(row * 0.8 - column * 0.35)

def dot(x, y):
    """The dot at a point, or None in the margin. Dots are 1 point."""
    x, y = math.floor(x - MARGIN), math.floor(y - MARGIN)
    return (x, y) if 0 <= x < SIZE and 0 <= y < SIZE else None

def mix(a, b, t): return tuple(p + (q - p) * t for p, q in zip(a, b))

def depth(x, y, size, radius):
    """Distance inside the edge of the rounded square."""
    dx, dy = max(radius - x, x - size + radius), max(radius - y, y - size + radius)
    if dx > 0 and dy > 0: return radius - math.hypot(dx, dy)
    return min(x, y, size - x, size - y)

def color(art, x, y):
    """The icon at a point. Returns r, g, b, alpha."""
    inside = depth(x, y, 57, 10)
    if inside < 0: return (0, 0, 0, 0)
    c = art(x, y)
    if inside < 0.7: c = mix(c, (255, 255, 255), 0.16 - 0.04 * y / 57)  # outline
    return (*c, 1)

def draw(art, scale, path):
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
                r, g, b, a = color(art, x, y)
                total = [total[0] + r * a, total[1] + g * a, total[2] + b * a, total[3] + a]
            if total[3]: raw += bytes(round(v / total[3]) for v in total[:3]) + bytes([round(255 * total[3] / samples ** 2)])
            else: raw += bytes(4)
    chunk = lambda kind, data: struct.pack(">L", len(data)) + kind + data + struct.pack(">L", zlib.crc32(kind + data))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">LLBBBBB", width, height, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))

def save(art):
    """Write both sizes to the folder given on the command line, and a zoomed preview if asked."""
    draw(art, 1, sys.argv[1] + "/Icon.png")
    draw(art, 2, sys.argv[1] + "/Icon@2x.png")
    if len(sys.argv) > 2: draw(art, 8, sys.argv[2])
