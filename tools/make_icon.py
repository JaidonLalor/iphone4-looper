#!/usr/bin/env python3
"""Draw the home screen icon: a music note in the player's dithered cream and matcha, in front of
the visualizer's dots, which fade in from two corners.

usage: make_icon.py <folder> [zoomed preview.png]
"""
from icon import *

PITCH = 4  # points between dots. The first is half a point in, so they run off the edge.
LEVELS = [10, 10, 9, 8, 7, 6, 5, 5, 4, 4, 3, 3, 2, 2, 2]  # dots in each column, from the bottom
CORNER = [0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 3, 3, 4, 5, 6]  # and hanging from the top
GREENS = [(96, 117, 74), (48, 59, 37), (24, 30, 20)]  # from the edge of the badge inward
BRIGHT, CORNER_BRIGHT = 0.58, 0.41

def curve(a, b, c, d):
    """Points along a bezier curve."""
    return [tuple((1-t)**3*p + 3*(1-t)**2*t*q + 3*(1-t)*t*t*r + t**3*s for p, q, r, s in zip(a, b, c, d)) for t in (i / 24 for i in range(25))]

FLAG = [(19, 2)] + curve((22.5, 2), (23.5, 10), (35, 12), (34.5, 22)) + curve((34.5, 22), (34.4, 26), (33, 28.5), (31, 31)) \
    + curve((31, 31), (32.5, 22), (28, 17.5), (22.5, 15.5)) + [(19, 15.5)]

def note(x, y):
    """Whether a point is on the note. It is drawn on the 42 point square."""
    if 19 <= x < 22.5 and 2 <= y < 33: return True  # stem
    dx, dy, c, s = x - 14, y - 34, math.cos(-0.35), math.sin(-0.35)
    if ((dx * c + dy * s) / 8.6) ** 2 + ((dy * c - dx * s) / 6.3) ** 2 < 1: return True  # head
    inside = False
    for (x1, y1), (x2, y2) in zip(FLAG, FLAG[1:] + FLAG[:1]):
        if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1): inside = not inside
    return inside

def crowded(x, y):
    """Whether a visualizer dot here would touch the note."""
    return any(note(x + math.cos(k * math.pi / 4) + a, y + math.sin(k * math.pi / 4) + b)
               for k in range(8) for a in (-1.5, 0, 1.5) for b in (-1.5, 0, 1.5))

def green(t, bright):
    """A dot's color. t is 0 at the edge of the badge and 1 where the dots end."""
    t = min(t, 1) * 2
    return mix(INK, mix(GREENS[0], GREENS[1], t) if t < 1 else mix(GREENS[1], GREENS[2], t - 1), bright)

def meter():
    """The visualizer's dots, by column and row."""
    found, last = {}, len(LEVELS) - 1
    for i in range(last + 1):
        for k in range(LEVELS[i]): found[i, last - k] = green(k / (LEVELS[i] - 1), BRIGHT)
        for k in range(CORNER[i]): found[i, k] = green((k + (last - i) * 0.6) / 6.5, CORNER_BRIGHT)
    return {(i, j): c for (i, j), c in found.items() if not crowded(0.5 + i * PITCH - MARGIN, 0.5 + j * PITCH - MARGIN)}

def pixels():
    """The note's 1 point dots."""
    found = {}
    for y in range(int(SIZE)):
        for x in range(int(SIZE)):
            if not note(x + 0.5, y + 0.5): continue
            bright = 6 + shade(x // CELL, y // CELL) * 0.75 > PATTERN[y % 4][x % 4] + 0.5
            found[x, y] = (CREAM if y < SIZE / 2 else MATCHA) if bright else INK
    return found

DOTS, NOTE = meter(), pixels()

def art(x, y):
    if dot(x, y) in NOTE: return NOTE[dot(x, y)]
    i, j = round((x - 0.5) / PITCH), round((y - 0.5) / PITCH)
    if math.hypot(x - 0.5 - i * PITCH, y - 0.5 - j * PITCH) < 1: return DOTS.get((i, j), INK)
    return INK

save(art)
