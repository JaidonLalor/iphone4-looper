#!/usr/bin/env python3
"""Build an SDK whose link stubs match the phone's real iOS libraries.

usage: make-sdk.py <dyld_shared_cache_armv7> <base sdk> <output sdk>

Headers and crt objects come from the base SDK. Every .tbd stub is regenerated
from the symbols the phone's libraries export.
"""
import mmap, os, re, shutil, struct, sys

LC_SYMTAB, LC_DYSYMTAB, LC_ID_DYLIB, LC_REEXPORT = 0x2, 0xB, 0xD, 0x8000001F

cache_path, base, out = sys.argv[1:4]
if os.path.exists(out):
    sys.exit(f"{out} already exists")
with open(cache_path, "rb") as f:
    m = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
u32 = lambda o, n=1: struct.unpack_from(f"<{n}I", m, o)
cstr = lambda o: m[o:m.find(b"\0", o)].decode("latin-1")
assert m[:7] == b"dyld_v1", "not a dyld shared cache"

map_off, map_n, img_off, img_n = u32(16, 4)
maps = [struct.unpack_from("<QQQ", m, map_off + 32 * i) for i in range(map_n)]

def file_offset(addr):
    for a, size, off in maps:
        if a <= addr < a + size:
            return addr - a + off
    raise ValueError(hex(addr))

version = lambda v: f"{v >> 16}.{v >> 8 & 255}.{v & 255}"
quote = lambda names: ", ".join("'%s'" % n for n in names)

shutil.copytree(base, out, symlinks=True,
                ignore=lambda d, names: [n for n in names if n.endswith(".tbd")])

libs = symbols_total = 0
for i in range(img_n):
    addr, _, _, path_off = struct.unpack_from("<QQQI", m, img_off + 32 * i)
    o = file_offset(addr)
    magic, _, _, _, ncmds = u32(o, 5)
    if magic != 0xFEEDFACE:
        continue
    name = cur = compat = symtab = dysym = None
    reexports = []
    p = o + 28
    for _ in range(ncmds):
        cmd, size = u32(p, 2)
        if cmd == LC_ID_DYLIB:
            s, _, cur, compat = u32(p + 8, 4)
            name = cstr(p + s)
        elif cmd == LC_REEXPORT:
            reexports.append(cstr(p + u32(p + 8)[0]))
        elif cmd == LC_SYMTAB:
            symtab = u32(p + 8, 4)
        elif cmd == LC_DYSYMTAB:
            dysym = u32(p + 8, 6)
        p += size
    if not (name and symtab and dysym):
        continue
    syms, classes, ivars = set(), set(), set()
    for k in range(dysym[2], dysym[2] + dysym[3]):
        strx, ntype = struct.unpack_from("<IB", m, symtab[0] + 12 * k)
        if ntype & 0x10 or not ntype & 1:
            continue
        s = cstr(symtab[2] + strx)
        if s.startswith("_OBJC_CLASS_$_"):
            classes.add("_" + s[14:])
        elif s.startswith("_OBJC_IVAR_$_"):
            ivars.add("_" + s[13:])
        elif not s.startswith("_OBJC_METACLASS_$_"):
            syms.add(s)
    lines = ["---", "archs: [ armv7 ]", "platform: ios", f"install-name: '{name}'",
             f"current-version: {version(cur)}", f"compatibility-version: {version(compat)}",
             "exports:", "  - archs: [ armv7 ]"]
    for key, vals in (("re-exports", reexports), ("symbols", sorted(syms)),
                      ("objc-classes", sorted(classes)), ("objc-ivars", sorted(ivars))):
        if vals:
            lines.append(f"    {key}: [ {quote(vals)} ]")
    stub = out + re.sub(r"\.dylib$", "", name) + ".tbd"
    os.makedirs(os.path.dirname(stub), exist_ok=True)
    with open(stub, "w") as f:
        f.write("\n".join(lines + ["...", ""]))
    libs += 1
    symbols_total += len(syms) + len(classes)

    # Names the linker searches for: -lz finds libz.tbd, -framework IOKit finds IOKit.framework/IOKit.tbd
    alias = None
    if mt := re.match(r"(.*/lib[^./]+(?:\+\+)?)\.[^/]*\.tbd$", stub):
        alias = mt[1] + ".tbd"
    elif mt := re.match(r"(.*/([^/]+)\.framework)/Versions/[^/]+/\2\.tbd$", stub):
        alias = f"{mt[1]}/{mt[2]}.tbd"
    if alias and not os.path.lexists(alias):
        os.symlink(os.path.relpath(stub, os.path.dirname(alias)), alias)

print(f"{libs} libraries, {symbols_total} symbols -> {out}")
