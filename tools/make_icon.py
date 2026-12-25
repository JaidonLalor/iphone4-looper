#!/usr/bin/env python3
"""Draw the home screen icon: a drifting pattern of dithered cells, read like the player's scrub
panel. Cream has been played, matcha is still to come, and the playhead is between them.

usage: make_icon.py <folder> [zoomed preview.png]
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tools"))
from icon import *

PLAYHEAD = (24, 3)  # dot across, row of cells down

def art(x, y):
    if not dot(x, y): return INK
    x, y = dot(x, y)
    column, row = x // CELL, y // CELL
    head, line = PLAYHEAD
    if row == line and head - 1 <= x <= head + 2: return WHITE if head <= x < head + 2 else INK
    if shade(column, row) <= PATTERN[y % 4][x % 4]: return INK
    return CREAM if (row, x) < (line, head) else MATCHA

save(art)
