#!/usr/bin/env python3
"""Make a monospaced TrueType font space correctly on iOS 4.

iOS 4 gives every letter of a fixed-pitch font the width of the font's widest glyph. Coding
fonts contain extra-wide ligatures, so their text comes out stretched. This clears the
fixed-pitch flag and corrects the maximum width, so each glyph's own width is used.

usage: fix_mono.py in.ttf out.ttf
"""
import struct, sys

data = bytearray(open(sys.argv[1], "rb").read())
tables = {}
for i in range(struct.unpack_from(">H", data, 4)[0]):
    record = 12 + 16 * i
    tag, _, offset, length = struct.unpack_from(">4sLLL", data, record)
    tables[tag.decode()] = (record, offset, length)

def checksum(offset, length):
    padded = bytes(data[offset:offset + length]) + b"\0" * (-length % 4)
    return sum(struct.unpack(f">{len(padded) // 4}L", padded)) & 0xFFFFFFFF

hhea, hmtx, post, head = (tables[t][1] for t in ("hhea", "hmtx", "post", "head"))
metrics = struct.unpack_from(">H", data, hhea + 34)[0]
widths = [struct.unpack_from(">H", data, hmtx + 4 * i)[0] for i in range(metrics)]
struct.pack_into(">H", data, hhea + 10, max(set(widths), key=widths.count))
struct.pack_into(">L", data, post + 12, 0)
struct.pack_into(">L", data, head + 8, 0)
for record, offset, length in tables.values():
    struct.pack_into(">L", data, record + 4, checksum(offset, length))
struct.pack_into(">L", data, head + 8, (0xB1B0AFBA - checksum(0, len(data))) & 0xFFFFFFFF)
open(sys.argv[2], "wb").write(data)
