"""Two more versions of each regional house (build_houses.py): another height, another face, other colours and gear.

Run headless:  blender -b --factory-startup --python tools/blender/build_house_variants.py -- [name ...]
Writes assets/models/doodads/buildings/house_<style>_<b or c>.glb.

A version is made from the finished house: grow() repeats a band of it upward (a floor more), cut() takes a band out
(a floor less), both slicing cleanly through whatever crosses the edge; then extra pieces go on, colours change, and the whole may be
mirrored or stretched a little. New ones only need a recipe in VERSIONS.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_houses import *  # noqa: E402,F403
from build_houses import crate  # noqa: E402

EVERY = lambda c: True


# ---------------------------------------------------------------- slicing

WHOLE = "whole"      # a place's answer for pieces that move up or down with the roof, never sliced


def norse_band(c):
    if c.z > 7.2 or 3.3 < abs(c.x) < 4.3 and c.z > 5.95:
        return WHOLE
    return c.y > -4.35 or c.z > 6.6


def split(face, z):
    """A face's parts below and above height z, either None."""
    pts, uv, cols, smooth = face
    low, high = ([], [], []), ([], [], [])
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        p, q = pts[i], pts[j]
        for part, inside in ((low, p.z <= z + 1e-5), (high, p.z >= z - 1e-5)):
            if inside:
                for a, v in zip(part, (p, uv[i], cols[i])):
                    a.append(v)
        if (p.z - z) * (q.z - z) < 0 and abs(p.z - z) > 1e-5 and abs(q.z - z) > 1e-5:
            t = (z - p.z) / (q.z - p.z)
            for part in (low, high):
                part[0].append(p.lerp(q, t))
                part[1].append(tuple(a + (c - a) * t for a, c in zip(uv[i], uv[j])))
                part[2].append(tuple(a + (c - a) * t for a, c in zip(cols[i], cols[j])))

    def done(part):
        if len(part[0]) < 3 or max(p.z for p in part[0]) - min(p.z for p in part[0]) < 1e-5 and max(p.z for p in pts) - min(p.z for p in pts) > 1e-5:
            return None
        return (part[0], part[1], part[2], smooth)
    return done(low), done(high)


def lift(face, dz):
    return ([p + Vector((0, 0, dz)) for p in face[0]], face[1], face[2], face[3])


def band(b, z0, z1, where, times):
    """Rebuilds the house with what lies between z0 and z1 kept `times` times over."""
    h = z1 - z0
    for mat, faces in b.parts.items():
        out = []
        for f in faces:
            here = where(sum(f[0], Vector()) / len(f[0]))
            if not here or here is WHOLE:
                out.append(lift(f, h * (times - 1)) if here else f)
                continue
            flat = max(p.z for p in f[0]) - min(p.z for p in f[0]) < 1e-5
            z = f[0][0].z
            if flat:
                pieces = (f, None, None) if z <= z0 + 1e-4 else (None, None, f) if z >= z1 - 1e-4 else (None, f, None)
            else:
                low, rest = split(f, z0)
                mid, high = split(rest, z1) if rest else (None, None)
                pieces = (low, mid, high)
            if pieces[0]:
                out.append(pieces[0])
            if pieces[1]:
                out += [lift(pieces[1], h * k) for k in range(times)]
            if pieces[2]:
                out.append(lift(pieces[2], h * (times - 1)))
        b.parts[mat] = out
    lights = []
    for kind, p, reach in b.lights:
        if not where(p) or p.z < z0:
            lights.append((kind, p, reach))
        elif p.z > z1:
            lights.append((kind, p + Vector((0, 0, h * (times - 1))), reach))
        else:
            lights += [(kind, p + Vector((0, 0, h * k)), reach) for k in range(min(times, 1))]
    b.lights = lights


def grow(z0, z1, where=EVERY):
    return lambda b: band(b, z0, z1, where, 2)


def cut(z0, z1, where=EVERY):
    return lambda b: band(b, z0, z1, where, 0)


def drop(where):
    """Takes away the faces whose middle lies in a place."""
    def go(b):
        for mat in b.parts:
            b.parts[mat] = [f for f in b.parts[mat] if not where(sum(f[0], Vector()) / len(f[0]))]
        b.lights = [x for x in b.lights if not where(x[1])]
    return go


def inside(x0, x1, y0, y1, z0, z1):
    return lambda c: x0 < c.x < x1 and y0 < c.y < y1 and z0 < c.z < z1


# ---------------------------------------------------------------- colour

def dye(mat, tint, to=None, only=None):
    """Tints a material, or turns it into another; only: just the parts painted this colour (then tint replaces it)."""
    def go(b):
        keep, moved = [], []
        for pts, uv, cols, smooth in b.parts.get(mat, []):
            hit = only is None or all(all(abs(a - c) < 0.13 for a, c in zip(q, only)) or all(abs(a * 1.43 - c) < 0.13 for a, c in zip(q, only)) for q in cols)
            if hit:
                k = tint if only is None else tuple(t / max(o, 0.02) for t, o in zip(tint, only))
                moved.append((pts, uv, [tuple(a * c for a, c in zip(q, k)) for q in cols], smooth))
            else:
                keep.append((pts, uv, cols, smooth))
        b.parts[mat] = keep
        b.parts.setdefault(to or mat, []).extend(moved)
        if not b.parts[mat]:
            del b.parts[mat]
    return go


# ---------------------------------------------------------------- shape

def scale(x=1.0, y=1.0):
    def go(b):
        k = Vector((x, y, 1))
        for mat in b.parts:
            b.parts[mat] = [([Vector((p.x * k.x, p.y * k.y, p.z)) for p in f[0]], f[1], f[2], f[3]) for f in b.parts[mat]]
        b.lights = [(a, Vector((p.x * k.x, p.y * k.y, p.z)), r) for a, p, r in b.lights]
    return go


def mirror(b):
    for mat in b.parts:
        b.parts[mat] = [([Vector((-p.x, p.y, p.z)) for p in f[0]][::-1], f[1][::-1], f[2][::-1], f[3]) for f in b.parts[mat]]
    b.lights = [(a, Vector((-p.x, p.y, p.z)), r) for a, p, r in b.lights]


# ---------------------------------------------------------------- things to add; x is the left wall, y0..y1 along it

def shed(x, y0, y1, h=2.9, wall="plank", roof="corrugated", tint=WHITE, base=0.0):
    """Lean-to workshop: open front half, bench, belt wheel, flue."""
    def go(b):
        w = 2.7
        b.box("cutstone", (x - w - 0.1, y0 - 0.1, FOOT if base == 0 else base - 0.2), (x, y1 + 0.1, base + 0.15), grey(0.8), skip="z")
        for px in (x - w + 0.1, x - 0.1):
            for py in (y0 + 0.1, y1 - 0.1):
                b.beam("timber", (px, py, base + 0.1), (px, py, base + (h - 0.65 if px < x - 1 else h - 0.05)), 0.18)
        b.box(wall, (x - w + 0.04, y0 + (y1 - y0) * 0.45, base + 0.15), (x - w + 0.12, y1, base + h - 0.7), tint, along=UP)
        b.box(wall, (x - w, y1 - 0.12, base + 0.15), (x, y1 - 0.04, base + h - 0.6), tint, along=UP)
        lo, hi = ((x - w - 0.35, y1 + 0.3, base + h - 0.72), (x - w - 0.35, y0 - 0.35, base + h - 0.72)), ((x, y1 + 0.3, base + h + 0.05), (x, y0 - 0.35, base + h + 0.05))
        b.slope(roof, lo, hi, 0.07, tint=WHITE)
        b.box("timber", (x - w + 0.25, y1 - 0.95, base + 0.9), (x - 0.2, y1 - 0.2, base + 1.02), (1.1, 0.95, 0.8))
        for px in (x - w + 0.35, x - 0.35):
            b.beam("timber", (px, y1 - 0.8, base + 0.1), (px, y1 - 0.8, base + 0.9), 0.12)
        cog(b, x - w * 0.5, y1 - 0.2, base + 1.75, 0.45, RUSTED, 14, 5, 0.1)
        b.box("metal", (x - w + 0.5, y1 - 0.75, base + 1.02), (x - w + 0.85, y1 - 0.45, base + 1.35), IRON)
        stack(b, x - 0.55, y1 - 0.55, base + h - 0.3, base + h + 1.9, 0.15, RUSTED)
        with b.at(x - w * 0.5, y0 + 0.1):
            b.lamp(0, 0, base + h - 0.5)
        crate(b, x - w + 0.5, y0 + 0.75, 0.36, 20, base + 0.15)
    return go


def awning(x0, x1, y, z, tint=(0.75, 0.22, 0.16), stripes=6, out=1.5):
    """Shop front: striped awning on iron arms, a hanging gear for a sign."""
    def go(b):
        w = (x1 - x0) / stripes
        for i in range(stripes):
            c = tint if i % 2 else (1.0, 0.94, 0.8)
            a = x0 + i * w
            b.slope("sack", ((a, y - out, z - 0.65), (a + w, y - out, z - 0.65)), ((a, y, z), (a + w, y, z)), 0.03, "sack", tint=c)
            b.box("sack", (a, y - out - 0.02, z - 0.9), (a + w, y - out + 0.01, z - 0.64), c, along=UP)
        for a in (x0 + 0.1, x1 - 0.1):
            b.beam("metal", (a, y, z - 1.0), (a, y - out, z - 0.68), 0.05, 0.05, IRON)
        gx = x1 + 0.35
        b.beam("metal", (gx, y, z + 0.35), (gx, y - 1.2, z + 0.35), 0.06, 0.06, IRON)
        with b.at(gx, y - 0.75, 0, 90):
            cog(b, 0, 0, z - 0.2, 0.42, BRASS, 12, 5, 0.08)
    return go


def boiler(x, y, base=0.0, tint=(0.75, 0.75, 0.8), tall=5.5):
    """Horizontal boiler along the left wall, with firebox, dome and stack."""
    def go(b):
        cx = x - 0.95
        for py in (y - 0.9, y + 0.9):
            b.box("cutstone", (cx - 0.55, py - 0.2, FOOT if base == 0 else base - 0.1), (cx + 0.55, py + 0.2, base + 0.55), grey(0.8), skip="z")
        b.tube("plate", [(cx, y - 1.45, base + 1.15), (cx, y + 1.45, base + 1.15)], 0.68, 14, tint)
        for py in (y - 1.4, y - 0.45, y + 0.5, y + 1.32):
            b.tube("metal", [(cx, py, base + 1.15), (cx, py + 0.08, base + 1.15)], 0.715, 14, BRASS)
        b.cyl("metal", cx, y, base + 1.75, base + 2.15, 0.26, 0.2, 10, COPPER)
        with b.at(cx, y - 1.45):
            b.box("metal", (-0.3, -0.08, base + 0.85), (0.3, 0, base + 1.35), IRON)
            b.box("molten", (-0.2, -0.1, base + 0.95), (0.2, -0.08, base + 1.1))
            b.gauge(0.0, -0.02, base + 1.58, 0.1)
        b.light("amber", cx, y - 2.0, base + 1.0, 4)
        stack(b, cx, y + 1.1, base + 1.7, base + tall, 0.2, RUSTED)
        b.tube("metal", [(cx, y, base + 2.15), (cx, y, base + 2.5), (x + 0.05, y, base + 2.7)], 0.08, 8, COPPER)
    return go


def mast(x, y, z0, z1):
    """Signal mast: ladder rungs, insulators, a violet lamp and stays."""
    def go(b):
        b.cyl("metal", x, y, z0, z1, 0.11, 0.05, 8, RUSTED)
        for i in range(int((z1 - z0) / 0.45)):
            b.beam("metal", (x - 0.2, y, z0 + 0.3 + i * 0.45), (x + 0.2, y, z0 + 0.3 + i * 0.45), 0.03, 0.03, IRON)
        for k, w in ((0.72, 1.1), (0.86, 0.75)):
            z = z0 + (z1 - z0) * k
            b.beam("timber", (x - w, y, z), (x + w, y, z), 0.1)
            for s in (-1, 0.55, -0.55, 1):
                b.cyl("aether" if abs(s) < 1 else "cutstone", x + s * w * 0.92, y, z + 0.05, z + 0.24, 0.06, 0.04, 6)
        b.cyl("aether", x, y, z1, z1 + 0.3, 0.09, 0.01, 6)
        b.light("aether", x, y, z1, 6)
    return go


def gallery(x0, x1, y, z, turn=0, at=(0, 0), out=1.1):
    """A balcony on any wall."""
    def go(b):
        with b.at(at[0], at[1], 0, turn):
            balcony(b, x0, x1, y, z, out)
    return go


def block(mat, lo, hi, tint=WHITE):
    return lambda b: b.box(mat, lo, hi, tint, skip="z")


# ---------------------------------------------------------------- the versions

VERSIONS = {
    # brick: a storey taller in yellow stock with a shop; two floors and a workshop in painted red
    "house_victorian_b": (house_victorian, [grow(3.95, 7.05), dye("brick", (1.28, 1.16, 0.80)), dye("slate", (0.85, 0.92, 1.1)), dye("metal", (0.55, 0.22, 0.18), only=VERDIGRIS), boiler(-4.4, 0.6), mirror]),
    "house_victorian_c": (house_victorian, [cut(3.95, 7.05), dye("brick", (0.92, 0.62, 0.58)), dye("cutstone", (1.08, 1.0, 0.86)), dye("slate", (0.78, 0.72, 0.68), "shingle"), shed(-4.4, -3.6, 1.2), scale(1.06, 0.96)]),
    # clay: three floors in ochre; a low farmhouse in rose, without its balcony
    "house_clay_b": (house_clay, [grow(3.62, 6.62), dye("stucco", (0.96, 0.70, 0.40), only=LIME), awning(-4.6, -2.3, -4.3, 3.35, (0.30, 0.46, 0.36)), boiler(-5.4, 0.8), mirror]),
    "house_clay_c": (house_clay, [drop(inside(-2.6, 2.5, -6, -4.32, 2.7, 6.9)), cut(3.62, 6.62), dye("stucco", (0.93, 0.62, 0.50), only=LIME), dye("claytile", (0.82, 0.78, 0.80)), shed(-5.4, -2.6, 2.4, 2.8, "stucco", "claytile", (0.93, 0.62, 0.50)), scale(1.08, 1.0)]),
    # gothic: a third row of lancets in cold blue stone; a single-floor chapel house, copper roofed
    "house_gothic_b": (house_gothic, [grow(4.72, 8.2), dye("stone", (0.92, 1.02, 1.22)), dye("slate", (0.75, 0.85, 1.05)), scale(0.94, 0.94), mirror]),
    "house_gothic_c": (house_gothic, [cut(4.72, 8.2), dye("stone", (1.45, 1.28, 1.16)), dye("slate", (0.42, 0.72, 0.62), "metal"), scale(1.08, 1.05)]),
    # norse: two rows of upper lights, oxblood boards; low and long, turf-brown with a boathouse shed
    "house_norse_b": (house_norse, [grow(5.63, 6.66, norse_band), dye("plank", (1.45, 0.62, 0.48)), dye("shingle", (0.85, 0.9, 1.0)), mast(-5.6, 3.6, 0.0, 11.5), mirror]),
    "house_norse_c": (house_norse, [cut(5.63, 6.66, norse_band), dye("plank", (1.55, 1.45, 1.25)), dye("shingle", (1.15, 1.05, 0.9), "thatch"), shed(-4.3, 0.6, 4.6, 2.9, "plank", "shingle", TAR), scale(1.0, 1.1)]),
    # desert: a third floor behind a balcony, white and green; the low house with a shop
    "house_desert_b": (house_desert, [grow(3.85, 7.15, lambda c: c.x < 2.2 and c.y > -4.72), gallery(1.0, 3.0, 0, 7.2, 90, (1.9, -4.6)), dye("stucco", (0.98, 0.90, 0.78), only=SAND), dye("stucco", (0.16, 0.44, 0.36), only=BLUE), boiler(-5.0, 0.6), mirror]),
    "house_desert_c": (house_desert, [drop(inside(-4.4, -1.8, -5.7, -4.61, 3.85, 7.0)), drop(inside(1.7, 5.2, -4.8, 1.75, 3.92, 6.7)), cut(3.86, 7.1, lambda c: not (abs(c.x) < 1.8 and c.y < -4.72)), dye("stucco", (0.80, 0.48, 0.34), only=SAND), dye("metal", COPPER, only=VERDIGRIS), awning(2.1, 4.7, -4.6, 3.4, (0.20, 0.42, 0.60)), scale(1.06, 1.0)]),
    # stepped: a second shrine floor in weathered grey and jade; a low one on a single step
    "house_stepped_b": (house_stepped, [grow(7.5, 9.86, lambda c: (c.y > -2.34 or c.z > 9.8 and abs(c.y + 2.6) < 0.01) and abs(c.x) < 3.4 and c.y < 2.7), dye("cutstone", (0.82, 0.88, 0.86)), dye("stucco", (0.18, 0.46, 0.38), only=OXBLOOD), mast(-4.1, 3.2, 7.4, 13.5), mirror]),
    "house_stepped_c": (house_stepped, [cut(0.12, 1.66), drop(lambda c: c.z < 0.2 and (abs(c.x) > 5.45 or abs(c.y) > 4.65 and not (abs(c.x) < 2.6 and -5.85 < c.y < 0))), block("cutstone", (-5.4, -4.6, FOOT), (5.4, 4.6, 0.08), (0.92, 0.84, 0.72)), dye("cutstone", (1.05, 0.86, 0.68)), dye("stucco", (0.80, 0.52, 0.16), only=OXBLOOD), scale(1.0, 1.0), awning(-4.4, -2.9, -3.9, 3.6, (0.20, 0.40, 0.55), 4, 1.1)]),
    # island: low on its stilts in weathered grey; long and blue-painted with a signal mast
    "house_island_b": (house_island, [cut(0.36, 1.2), drop(lambda c: c.y < -7.02 and c.z < 0.5), block("timber", (-1.2, -7.4, FOOT), (1.2, -7.0, 0.23), (1.1, 0.95, 0.8)), dye("plank", (0.86, 0.95, 1.0)), dye("timber", (0.24, 0.50, 0.62), only=(1.6, 0.45, 0.32)), dye("thatch", (0.86, 0.84, 0.80)), scale(0.94, 0.92), mirror]),
    "house_island_c": (house_island, [dye("plank", (1.0, 0.86, 0.66)), dye("timber", (1.35, 0.95, 0.35), only=(1.6, 0.45, 0.32)), dye("thatch", (0.92, 0.80, 0.70), "shingle"), mast(-4.4, -3.2, 1.7, 9.6), scale(1.12, 1.08)]),
    # hellenic: a third floor in pale terracotta; one floor behind its columns, red and gold
    "house_hellenic_b": (house_hellenic, [grow(5.3, 7.32, lambda c: c.y > -4.13 or c.z > 7.25), gallery(3.4, 6.4, 0, 7.29, 0, (-5.2, -4.0), 1.0), dye("stucco", (0.96, 0.78, 0.62)), dye("plank", (0.5, 0.62, 0.45), only=(0.4, 0.8, 1.35)), boiler(-5.2, 0.4), mirror]),
    "house_hellenic_c": (house_hellenic, [cut(5.28, 7.3), dye("stucco", (0.94, 0.90, 0.84)), dye("claytile", (0.42, 0.56, 0.80)), shed(-5.2, -2.6, 2.2, 3.0, "stucco", "claytile", (0.94, 0.90, 0.84)), scale(1.0, 1.06)]),
}


def made(name):
    def go():
        base, moves = VERSIONS[name]
        b = base()
        for m in moves:
            m(b)
        b.name = name
        b.parts = {k: v for k, v in b.parts.items() if v}
        return b
    return go


if __name__ == "__main__":
    run({n: made(n) for n in VERSIONS})
