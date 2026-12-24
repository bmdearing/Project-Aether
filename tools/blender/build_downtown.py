"""Downtown's own pieces (the City Figment style): offices, landmarks, the elevated railway, street furniture.

Run headless:  blender -b --factory-startup --python tools/blender/build_downtown.py -- [name ...]
Writes assets/models/doodads/buildings/dt_*.glb, and street furniture to assets/models/doodads/town/.
Fronts face -Y. The railway pieces run along X; StreetBuilder places them and knows their sizes (EL_*).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_trevinstir import *  # noqa: E402,F403

LIMESTONE = (1.02, 0.96, 0.86)
SOOT = (0.62, 0.60, 0.60)
BRONZED = (0.42, 0.33, 0.24)
TEALED = (0.20, 0.36, 0.36)
UNLIT = (0.13, 0.17, 0.22)       # a dark window: the glass material always glows, so these are metal


# ---------------------------------------------------------------- shared

def curtain(b, width, z0, floors, fh, n, mat="cutstone", tint=WHITE, spandrel=BRONZED, pier=0.55, dark=0.3, deep=0.3):
    """Tall piers with glass and metal panels between them, in the local XZ plane, outside facing -Y.
    dark: share of windows with nobody in."""
    z1 = z0 + floors * fh
    bw = (width - pier) / n
    for i in range(n + 1):
        x = i * bw
        b.box(mat, (x, -0.02, z0), (x + pier, deep, z1), tint, skip="Yz")
    for k in range(floors):
        z = z0 + k * fh
        for i in range(n):
            x0, x1 = i * bw + pier, (i + 1) * bw
            lo, hi = z + 0.95, z + fh - 0.25
            mat_, lit = ("metal", UNLIT) if b.rnd.random() < dark else ("glass", grey(b.rnd.uniform(0.7, 1.0)))
            b.face(mat_, [(x0, deep, lo), (x1, deep, lo), (x1, deep, hi), (x0, deep, hi)], lit)
            b.box("metal", (x0, 0.12, hi), (x1, deep, z + fh), spandrel, skip="xXYZ")
            b.box("metal", (x0, 0.12, z), (x1, deep, lo), spandrel, skip="xXYz")
            m = (x0 + x1) / 2
            b.box("metal", (m - 0.035, 0.2, lo), (m + 0.035, deep, hi), IRON, skip="YzZ")
            b.box("metal", (x0, 0.22, hi - 0.62), (x1, deep, hi - 0.56), IRON, skip="YxX")
            b.box("metal", (m - 0.1, 0.05, z + 0.12), (m + 0.1, 0.12, lo - 0.12), BRASS, skip="Y")


def flank(b, width, z0, floors, fh, n, dark=0.55):
    """Small plain windows on a side wall, in its local frame: corner buildings show their sides."""
    for k in range(floors):
        for i in range(n):
            x, lo, hi = width * (i + 0.5) / n, z0 + k * fh + 1.0, z0 + (k + 1) * fh - 0.5
            mat, t = ("metal", UNLIT) if b.rnd.random() < dark else ("glass", grey(b.rnd.uniform(0.7, 1.0)))
            b.face(mat, [(x - 0.5, -0.02, lo), (x + 0.5, -0.02, lo), (x + 0.5, -0.02, hi), (x - 0.5, -0.02, hi)], t)
            b.box("metal", (x - 0.03, -0.04, lo), (x + 0.03, -0.02, hi), IRON, skip="YzZ")
            b.box("cutstone", (x - 0.6, -0.09, lo - 0.14), (x + 0.6, 0.0, lo), grey(0.85), skip="Y")
            b.box("cutstone", (x - 0.6, -0.06, hi), (x + 0.6, 0.0, hi + 0.2), grey(0.85), skip="Y")


def fins(b, x0, x1, y, z, h, n, mat="cutstone", tint=WHITE, step=0.35):
    """Stepped crest along a parapet, tallest in the middle."""
    for i in range(n):
        t = 1 - abs(2 * (i + 0.5) / n - 1)
        x = x0 + (x1 - x0) * (i + 0.5) / n
        b.box(mat, (x - 0.2, y - 0.12, z - 0.8), (x + 0.2, y + 0.35, z + h * (step + (1 - step) * t)), tint, skip="z")


def slab(b, lo, hi, z0, z1, tint=LIMESTONE, mat="cutstone"):
    b.box(mat, (*lo, z0), (*hi, z1), tint)


def clock(b, x, y, z, r):
    """Lit dial facing -Y."""
    b.tube("metal", [(x, y + 0.02, z), (x, y - 0.14, z)], r * 1.1, 24, IRON)
    disc(b, "glass", x, y - 0.16, z, r, grey(0.95), 24)
    b.ring("metal", (x, y - 0.18, z), (0, 1, 0), r * 1.14, r * 0.11, 24, BRASS)
    for i in range(12):
        a = math.tau * i / 12
        b.beam("metal", (x + math.cos(a) * r * 0.78, y - 0.19, z + math.sin(a) * r * 0.78), (x + math.cos(a) * r * 0.95, y - 0.19, z + math.sin(a) * r * 0.95), 0.04, r * 0.06, IRON)
    b.beam("metal", (x, y - 0.22, z - r * 0.14), (x, y - 0.22, z + r * 0.8), 0.03, r * 0.06, IRON)
    b.beam("metal", (x - r * 0.1, y - 0.24, z - r * 0.07), (x + r * 0.5, y - 0.24, z + r * 0.36), 0.03, r * 0.09, IRON)


# ---------------------------------------------------------------- offices

def office(w, d, floors, fh=3.3, n=4, mat="cutstone", tint=LIMESTONE, spandrel=BRONZED, paint=GREEN, crown="fins", side=0, seed=1, emblem=None, gear=()):
    """Shop below, piers and glass above, a crown against the sky."""
    def make():
        b = Build("office", seed)
        hx, hy, g0, g1 = w / 2, d / 2, 0.3, 4.6
        top = g1 + 0.3 + floors * fh
        footing(b, (-hx + 0.14, -hy + 0.1), (hx - 0.14, hy), g0, "cutstone", grey(0.75))
        holes, door, windows = shop_holes(w, g0, g1, side, True, mul(paint, 1.3))
        storey(b, "cutstone", (-hx, -hy), (hx, hy), g0, g1, holes, tint=tint)
        shopfront(b, hx, -hy, g0, g1, paint, door, windows, name=emblem or "office")
        steps(b, (door[0] + door[1]) / 2 - hx, -hy - 0.1, g0, 2.1, 2, "cutstone", grey(0.95), g0 / 2, 0.3)
        slab(b, (-hx, -hy - 0.12), (hx, hy), g1, g1 + 0.3, tint)
        body = "brick" if mat == "brick" else "stucco"
        shade = SOOTY if mat == "brick" else mul(tint, 0.62)
        for x, y, turn, width in ((hx, -hy + 0.3, 90, d - 0.3), (hx, hy, 180, w), (-hx, hy, -90, d - 0.3)):
            with b.at(x, y, 0, turn):
                painted(b, body, width, g1 + 0.3, top, [], shade, 0.85)
                flank(b, width, g1 + 0.3, floors, fh, max(2, round(width / 3.2)))
        with b.at(-hx, -hy):
            curtain(b, w, g1 + 0.3, floors, fh, n, mat, tint, spandrel)
        slab(b, (-hx, -hy - 0.25), (hx, -hy + 0.5), top, top + 0.35, mul(tint, 0.95))
        flat(b, hx, -hy, hy, top, 1.0, body, shade)
        if crown == "fins":
            fins(b, -hx + 0.3, hx - 0.3, -hy, top + 1.1, 1.9, 2 * n + 1, "cutstone", tint)
        elif crown == "steps":
            for i, (k, h) in enumerate(((0.72, 1.0), (0.46, 1.9), (0.2, 2.8))):
                b.box("cutstone", (-hx * k, -hy - 0.1, top + 0.3), (hx * k, -hy + 0.45 + 0.02 * i, top + 1.0 + h), tint, skip="z")
            disc(b, "aether", 0, -hy - 0.12, top + 2.6, 0.42, grey(0.8), 6)
        elif crown == "attic":
            with b.at(-hx * 0.78, -hy + 1.6):
                curtain(b, w * 0.78, top, 1, 3.0, n, mat, tint, spandrel, 0.4)
            b.box(body, (-hx * 0.78, -hy + 1.9, top), (hx * 0.78, hy - 1, top + 3.0), shade, skip="zy")
            slab(b, (-hx * 0.8, -hy + 1.45), (hx * 0.8, hy - 0.9), top + 3.0, top + 3.3, mul(tint, 0.95))
        if emblem:
            sign(b, hx - 0.4, -hy, g1 + 0.6, emblem, paint)
        for g in gear:
            g(b, dict(hx=hx, hy=hy, y0=-hy, zs=[g0, g1], eave=top, ridge=top + 1.0))
        return b
    return make


def g_watertank(x, y=1.5):
    """Plank water tank on iron legs, as on every tall roof."""
    def go(b, m):
        z = m["eave"]
        for sx in (-1, 1):
            for sy in (-1, 1):
                b.beam("metal", (x + sx * 1.0, y + sy * 1.0, z), (x + sx * 0.8, y + sy * 0.8, z + 2.6), 0.12, 0.12, IRON)
        b.box("metal", (x - 1.1, y - 1.1, z + 2.5), (x + 1.1, y + 1.1, z + 2.7), IRON)
        b.cyl("plank", x, y, z + 2.7, z + 5.1, 1.25, sides=14, tint=(0.8, 0.66, 0.56))
        for k in range(3):
            b.cyl("metal", x, y, z + 3.0 + k * 0.8, z + 3.08 + k * 0.8, 1.29, sides=14, tint=IRON)
        b.tube("metal", [(x, y, z + 5.1), (x, y, z + 6.0)], [1.4, 0.05], 14, VERDIGRIS)
    return go


def g_vents(x):
    def go(b, m):
        z = m["eave"]
        for i in range(3):
            stack(b, x + i * 0.9, 1.0 + 0.5 * (i % 2), z, z + 2.4 + 0.7 * (i % 2), 0.26, COPPER if i == 1 else IRON)
        b.box("plate", (x - 0.4, 2.2, z), (x + 2.2, 3.6, z + 1.5), (0.7, 0.75, 0.75), skip="z")
    return go


OFFICES = {
    "dt_office_01": dict(w=11.0, d=10.0, floors=5, n=4, paint=NAVY, crown="fins", seed=101, emblem="cog", gear=(g_vents(-3.6),)),
    "dt_office_02": dict(w=8.5, d=9.5, floors=6, fh=3.1, n=3, mat="brick", tint=WHITE, spandrel=TEALED, paint=WINE, crown="steps", side=1, seed=102, gear=(g_watertank(1.6),)),
    "dt_office_03": dict(w=13.0, d=10.0, floors=4, fh=3.5, n=5, tint=(0.92, 0.80, 0.68), spandrel=TEALED, paint=TEAL, crown="attic", seed=103, emblem="key"),
    "dt_office_04": dict(w=9.5, d=9.5, floors=7, fh=3.0, n=4, tint=(0.78, 0.76, 0.74), spandrel=(0.30, 0.20, 0.16), paint=OCHRE, crown="steps", side=-1, seed=104, gear=(g_vents(-3.0),)),
    "dt_office_05": dict(w=7.0, d=9.0, floors=5, fh=3.2, n=2, mat="brick", tint=PLUM, spandrel=BRONZED, paint=GREEN, crown="fins", side=1, seed=105, emblem="mug", gear=(g_watertank(-1.2),)),
}


# ---------------------------------------------------------------- landmarks

def dt_exchange():
    """The Aether Exchange: a colonnade under a great clock, and a copper and glass dome over the trading floor."""
    b = Build("dt_exchange", 111)
    hx, hy, g0, g1 = 11.0, 6.5, 1.2, 11.0
    T = LIMESTONE
    footing(b, (-hx, -hy), (hx, hy), g0, "cutstone", grey(0.8), 0.25)
    steps(b, 0, -hy - 0.2, g0, 15.0, 6, "cutstone", grey(0.95), g0 / 6, 0.32)
    # The hall behind the columns.
    y = -hy + 2.4
    tall = [("arch", o, {"cols": 3, "rows": 7}) for o in spaced(5.4, 2, 1.8, 2.6, 9.0, 1.2)] + [("archdoor", (9.4, 12.6, g0, 7.6), {"tint": (0.42, 0.28, 0.18)})] + [("arch", o, {"cols": 3, "rows": 7}) for o in spaced(5.4, 2, 1.8, 2.6, 9.0, 15.4)]
    side = [("arch", o, {"cols": 2, "rows": 7}) for o in spaced(2 * hy - 2.4, 3, 1.6, 2.6, 9.0)]
    storey(b, "cutstone", (-hx, y), (hx, hy), g0, g1, tall, side, [], side, T, 0.7)
    for s in (-1, 1):       # end pavilions
        x0, x1 = (-hx, -hx + 2.4) if s < 0 else (hx - 2.4, hx)
        storey(b, "cutstone", (x0, -hy), (x1, y), g0, g1, [("win", (0.75, 1.65, 2.8, 8.6), {"cols": 1, "rows": 8})], tint=T, foot=0.7)
    for i in range(6):
        x = -7.0 + i * 2.8
        b.box("cutstone", (x - 0.8, -hy + 0.05, g0), (x + 0.8, -hy + 1.65, g0 + 0.45), T, skip="z")
        lathe(b, "cutstone", x, -hy + 0.85, [(0.72, g0 + 0.45), (0.66, g0 + 0.8), (0.6, g0 + 0.9), (0.52, g1 - 1.0), (0.74, g1 - 0.45), (0.8, g1 - 0.4)], 14, T)
        b.box("cutstone", (x - 0.8, -hy + 0.05, g1 - 0.4), (x + 0.8, -hy + 1.65, g1), T, skip="Z")
        b.cyl("metal", x, -hy + 0.85, g1 - 1.02, g1 - 0.92, 0.6, sides=14, tint=BRASS)
    b.face("plank", [(-hx + 2.4, y, g1), (hx - 2.4, y, g1), (hx - 2.4, -hy, g1), (-hx + 2.4, -hy, g1)], grey(0.5))
    # Entablature with raised brass bars, and the stepped attic.
    slab(b, (-hx - 0.1, -hy - 0.1), (hx + 0.1, hy + 0.1), g1, g1 + 1.5, T)
    slab(b, (-hx - 0.5, -hy - 0.5), (hx + 0.5, hy + 0.5), g1 + 1.5, g1 + 1.95, mul(T, 0.95))
    rnd, x = random.Random(4), -6.0
    while x < 6.0:
        k = rnd.choice((0.2, 0.34, 0.46))
        b.box("metal", (x, -hy - 0.2, g1 + 0.45), (x + k, -hy - 0.08, g1 + 1.05), BRASS, skip="Y")
        x += k + rnd.choice((0.14, 0.14, 0.5))
    z = g1 + 1.95
    slab(b, (-8.2, -hy + 0.6), (8.2, hy - 0.4), z, z + 1.8, T)
    slab(b, (-5.6, -hy + 0.3), (5.6, hy - 1.0), z, z + 3.2, T)
    slab(b, (-3.4, -hy), (3.4, -hy + 2.6), z, z + 5.6, T)
    slab(b, (-3.7, -hy - 0.3), (3.7, -hy + 2.9), z + 5.6, z + 6.0, mul(T, 0.95))
    clock(b, 0, -hy, z + 2.9, 2.1)
    for s in (-1, 1):
        for k in range(3):
            b.box("metal", (s * (2.75 + 0.22 * k) - 0.06, -hy - 0.12, z + 0.5), (s * (2.75 + 0.22 * k) + 0.06, -hy, z + 5.2 - k * 0.7), BRASS, skip="Y")
        lathe(b, "cutstone", s * 8.9, -hy + 0.9, [(0.75, z), (0.75, z + 0.7), (0.45, z + 0.9), (0.4, z + 2.2), (0.62, z + 2.4)], 12, T)
        lathe(b, "aether", s * 8.9, -hy + 0.9, [(0.16, z + 2.4), (0.42, z + 2.9), (0.02, z + 4.0)], 6)
        b.light("aether", s * 8.9, -hy + 0.4, z + 3.0, 14)
        with b.at(s * 5.6, -hy - 0.4):
            lathe(b, "metal", 0, 0, [(0.24, 0.7), (0.2, 1.4), (0.09, 1.6), (0.08, 3.6)], 8, IRON)
            b.lamp(0, 0, 4.1, "glass", 0.05, 0.26)
    # Dome: a ring of windows, copper ribs over glass, a beacon.
    cy, r, zd = 1.2, 4.2, z + 3.2
    lathe(b, "cutstone", 0, cy, [(r + 0.3, zd), (r + 0.3, zd + 0.5)], 16, T)
    for i in range(16):
        a, c = math.tau * i / 16, math.tau * (i + 1) / 16
        p, q = (r * math.cos(a), cy + r * math.sin(a)), (r * math.cos(c), cy + r * math.sin(c))
        b.face("glass", [(*p, zd + 0.5), (*q, zd + 0.5), (*q, zd + 2.2), (*p, zd + 2.2)], grey(0.9))
        b.beam("metal", (*p, zd + 0.4), (*p, zd + 2.3), 0.22, 0.22, VERDIGRIS)
        prev = None
        for k in range(6):
            t = math.pi / 2 * k / 5.6
            ring = [((r + 0.1) * math.cos(t) * math.cos(v), cy + (r + 0.1) * math.cos(t) * math.sin(v), zd + 2.3 + 3.9 * math.sin(t)) for v in (a, c)]
            if prev:
                mat = "glass" if k in (2, 3) and i % 2 else "metal"
                b.face(mat, [prev[0], prev[1], ring[1], ring[0]], grey(0.8) if mat == "glass" else VERDIGRIS)
                b.beam("metal", prev[0], ring[0], 0.16, 0.14, BRASS)
            prev = ring
    b.ring("metal", (0, cy, zd + 2.3), (0, 0, 1), r + 0.35, 0.35, 16, VERDIGRIS)
    zl = zd + 6.1
    for i in range(6):
        a = math.tau * i / 6
        b.cyl("metal", 0.75 * math.cos(a), cy + 0.75 * math.sin(a), zl, zl + 1.6, 0.08, sides=6, tint=BRASS)
    lathe(b, "aether", 0, cy, [(0.2, zl), (0.5, zl + 0.6), (0.02, zl + 1.6)], 6)
    b.light("aether", 0, cy, zl + 0.8, 22)
    spire(b, "metal", 0, cy, 0.95, zl + 1.6, zl + 4.2, 8, VERDIGRIS, 1.15)
    b.cyl("metal", 0, cy, zl + 4.1, zl + 6.2, 0.07, 0.01, 6, BRASS)
    return b


def dt_tower():
    """Skyscraper for the skyline: three set-back stages, a finned crown, a beacon and an airship mast."""
    b = Build("dt_tower", 112)
    z = 0.0
    for half, floors, n in ((6.5, 5, 5), (5.0, 5, 4), (3.6, 3, 3)):
        h = floors * 3.4
        for turn in range(4):
            with b.at(0, 0, 0, 90 * turn):
                with b.at(-half, -half):
                    curtain(b, 2 * half, z, floors, 3.4, n, "cutstone", (0.80, 0.74, 0.68), BRONZED, 0.6, 0.45)
                fins(b, -half + 0.3, half - 0.3, -half, z + h + 0.4, 1.9, 2 * n + 1, "cutstone", (0.86, 0.80, 0.72))
        b.box("corrugated", (-half, -half, z + h - 0.05), (half, half, z + h + 0.1), grey(0.6), skip="z")
        z += h
    b.box("cutstone", (-2.4, -2.4, z), (2.4, 2.4, z + 2.4), (0.86, 0.80, 0.72), skip="z")
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        b.cyl("metal", 1.7 * math.cos(a), 1.7 * math.sin(a), z + 2.4, z + 5.0, 0.14, sides=6, tint=VERDIGRIS)
    lathe(b, "aether", 0, 0, [(0.4, z + 2.4), (0.95, z + 3.4), (0.05, z + 4.9)], 6)
    b.light("aether", 0, 0, z + 3.6, 26)
    spire(b, "metal", 0, 0, 2.1, z + 5.0, z + 9.0, 8, VERDIGRIS, 1.1)
    b.tube("metal", [(0, 0, z + 8.6), (0, 0, z + 16.0)], [0.16, 0.05], 6, IRON)
    for k in range(3):
        b.ring("metal", (0, 0, z + 10.0 + k * 1.8), (0, 0, 1), 0.6 - k * 0.12, 0.1, 10, BRASS)
    return b


def dt_theatre():
    """The Orpheum: a lit marquee, a blade sign four floors tall and a fan of brass over the door."""
    b = Build("dt_theatre", 113)
    hx, hy, g0, g1, top = 7.0, 5.0, 0.3, 4.6, 14.0
    paint, T = (0.34, 0.07, 0.09), (0.94, 0.84, 0.70)
    footing(b, (-hx, -hy), (hx, hy), g0, "cutstone", grey(0.75))
    doors = [("door", (4.4 + i * 1.8, 5.9 + i * 1.8, g0, 3.3), {"leaves": 2, "transom": 0.7, "tint": (0.5, 0.16, 0.14)}) for i in range(3)]
    storey(b, "cutstone", (-hx, -hy), (hx, hy), g0, g1, [("win", (1.0, 3.2, 1.0, 3.3), {"cols": 3})] + doors + [("win", (10.8, 13.0, 1.0, 3.3), {"cols": 3})], tint=T)
    storey(b, "stucco", (-hx, -hy + 0.3), (hx, hy), g1, top, tint=mul(T, 0.7), foot=0.85)
    for x, turn in ((hx, 90), (-hx, -90)):
        with b.at(x, -hy + 0.3 if turn > 0 else hy, 0, turn):
            flank(b, 2 * hy - 0.3, g1, 3, (top - g1) / 3, 3)
    for s in (-1, 1):
        x0 = -hx if s < 0 else hx - 3.6
        with b.at(x0, -hy):
            curtain(b, 3.6, g1, 3, (top - g1) / 3, 2, "cutstone", T, BRONZED, 0.5, 0.1)
    # The middle: a tall lit panel with brass ribs fanning out of it.
    b.box("stucco", (-3.4, -hy - 0.1, g1), (3.4, -hy + 0.3, top + 1.2), paint, skip="Yz")
    disc(b, "glass", 0, -hy - 0.14, 8.0, 1.5, grey(0.95), 24)
    b.ring("metal", (0, -hy - 0.16, 8.0), (0, 1, 0), 1.7, 0.2, 24, BRASS)
    for i in range(9):
        a = math.radians(18 + 18 * i)
        b.beam("metal", (1.8 * math.cos(a), -hy - 0.16, 8.0 + 1.8 * math.sin(a)), (min(3.1, max(-3.1, 6 * math.cos(a))), -hy - 0.16, 8.0 + min(6 * math.sin(a), 6.4)), 0.08, 0.16, BRASS)
    slab(b, (-hx, -hy - 0.2), (hx, hy), top, top + 0.3, T)
    for k, h in ((3.8, 1.7), (2.4, 2.7), (1.1, 3.6)):
        b.box("cutstone", (-k, -hy - 0.15, top + 0.2), (k, -hy + 0.5, top + h), T, skip="z")
    # Marquee: a deep canopy edged with bulbs.
    y0 = -hy - 2.3
    b.box("metal", (-4.6, y0, 3.7), (4.6, -hy, 4.6), paint)
    b.box("glass", (-4.3, y0 - 0.05, 3.9), (4.3, y0, 4.4), grey(1.0), skip="Y")
    rnd, x = random.Random(9), -3.8
    while x < 3.7:
        k = rnd.choice((0.12, 0.22, 0.28))
        b.box("metal", (x, y0 - 0.09, 3.98), (x + k, y0 - 0.05, 4.32), IRON, skip="Y")
        x += k + rnd.choice((0.1, 0.1, 0.35))
    for i in range(24):
        x = -4.5 + 9.0 * i / 23
        for z in (3.76, 4.54):
            b.box("glass", (x - 0.05, y0 - 0.1, z - 0.05), (x + 0.05, y0 - 0.0, z + 0.05), skip="Y")
    for s in (-1, 1):
        b.beam("metal", (s * 3.9, y0 + 0.2, 4.6), (s * 3.9, -hy, 6.6), 0.07, 0.07, BRASS)
    b.light("flood", 0, y0 + 0.9, 3.3, 10)
    # Blade sign.
    sx = -hx + 0.55
    b.box("metal", (sx - 0.22, -hy - 1.7, 6.0), (sx + 0.22, -hy - 0.4, 14.6), paint)
    for s in (-1, 1):
        b.box("glass", (sx + (0.22 if s > 0 else -0.26), -hy - 1.45, 6.6), (sx + (0.26 if s > 0 else -0.22), -hy - 0.65, 14.0), grey(0.95), skip="x" if s > 0 else "X")
        for k in range(8):
            b.box("metal", (sx + s * 0.27 - 0.02, -hy - 1.3, 6.9 + k * 0.9), (sx + s * 0.27 + 0.02, -hy - 0.8, 7.4 + k * 0.9), IRON)
    for z in (7.0, 13.5):
        b.beam("metal", (sx, -hy, z), (sx, -hy - 0.45, z), 0.1, 0.1, IRON)
    lathe(b, "aether", sx, -hy - 1.05, [(0.1, 14.6), (0.26, 15.0), (0.02, 15.7)], 6)
    b.light("aether", sx, -hy - 1.9, 10.5, 12)
    flat(b, hx, -hy + 0.3, hy, top, 0.8, "stucco", mul(T, 0.7), False)
    return b


def dt_store():
    """Department store: iron and glass on every floor, striped awnings, a corner lantern."""
    b = Build("dt_store", 114)
    hx, hy, g0, g1, fh = 8.0, 5.5, 0.3, 4.8, 3.6
    T, P = (0.98, 0.90, 0.78), (0.10, 0.26, 0.24)
    top = g1 + 0.35 + 3 * fh
    footing(b, (-hx, -hy), (hx, hy), g0, "cutstone", grey(0.75))
    holes, door, windows = shop_holes(2 * hx, g0, g1, 0, True, mul(P, 1.4))
    storey(b, "cutstone", (-hx, -hy), (hx, hy), g0, g1, holes, tint=T)
    shopfront(b, hx, -hy, g0, g1, P, door, windows, name="emporium goods")
    steps(b, 0, -hy - 0.1, g0, 3.0, 2, "cutstone", grey(0.95), g0 / 2, 0.3)
    slab(b, (-hx, -hy - 0.15), (hx, hy), g1, g1 + 0.35, T)
    for x, y, turn, width in ((hx, -hy + 0.3, 90, 2 * hy - 0.3), (hx, hy, 180, 2 * hx), (-hx, hy, -90, 2 * hy - 0.3)):
        with b.at(x, y, 0, turn):
            painted(b, "brick", width, g1 + 0.35, top, [], SOOTY, 0.85)
            flank(b, width, g1 + 0.35, 3, fh, round(width / 3))
    with b.at(-hx, -hy):
        curtain(b, 2 * hx, g1 + 0.35, 3, fh, 6, "cutstone", T, VERDIGRIS, 0.42, 0.08)
    slab(b, (-hx, -hy - 0.35), (hx, -hy + 0.5), top, top + 0.45, T)
    flat(b, hx, -hy, hy, top + 0.2, 1.0, "brick", SOOTY)
    for x0 in (-7.4, 1.6):
        awning(x0, x0 + 5.8, -hy, 3.95, (0.12, 0.34, 0.30), 9, 1.5)(b)
    b.box("cutstone", (-2.2, -hy - 0.12, top + 0.4), (2.2, -hy + 0.5, top + 3.4), T, skip="z")
    clock(b, 0, -hy - 0.12, top + 1.95, 1.05)
    for s in (-1, 1):
        lathe(b, "cutstone", s * (hx - 1.0), -hy + 1.0, [(1.15, top + 0.2), (1.15, top + 1.6), (0.95, top + 1.7)], 10, T)
        lathe(b, "glass", s * (hx - 1.0), -hy + 1.0, [(0.85, top + 1.7), (0.85, top + 3.3)], 10, grey(0.9))
        spire(b, "metal", s * (hx - 1.0), -hy + 1.0, 1.05, top + 3.3, top + 5.6, 10, VERDIGRIS, 1.2)
    return b


# ---------------------------------------------------------------- the elevated railway

EL_LENGTH, EL_LEG, EL_UNDER, EL_DECK = 10.0, 7.0, 6.2, 7.1      # one span, legs either side, clear height, top of rails


def el_leg(b, x, y):
    """Riveted column on a stone foot."""
    b.box("cutstone", (x - 0.5, y - 0.5, FOOT), (x + 0.5, y + 0.5, 0.6), grey(0.8), skip="z")
    b.girder((x, y, 0.6), (x, y, EL_UNDER), 0.42, TEALED)
    for z in (0.62, 3.3, EL_UNDER - 0.35):
        b.box("metal", (x - 0.27, y - 0.27, z), (x + 0.27, y + 0.27, z + 0.16), TEALED)


def el_track(b, x0, x1):
    """Two girders, open sleepers and rails, a railing each side."""
    for y in (-1.5, 1.5):
        b.girder((x0, y, EL_UNDER + 0.42), (x1, y, EL_UNDER + 0.42), 0.6, TEALED)
    n = round((x1 - x0) / 0.72)
    for i in range(n):
        x = x0 + (i + 0.5) * (x1 - x0) / n
        b.box("timber", (x - 0.13, -2.3, EL_UNDER + 0.72), (x + 0.13, 2.3, EL_UNDER + 0.88), (0.6, 0.54, 0.5))
    for y in (-0.78, 0.78):
        b.box("metal", (x0, y - 0.05, EL_UNDER + 0.88), (x1, y + 0.05, EL_DECK - 0.08), STEEL, skip="z")
    for y in (-2.25, 2.25):
        b.rail_guard([(x0, y, EL_UNDER + 0.88), (x1, y, EL_UNDER + 0.88)], 0.9, TEALED)


def dt_el_span():
    """Ten metres of elevated track over the avenue, on one pair of columns."""
    b = Build("dt_el_span", 121)
    L = EL_LENGTH / 2
    for s in (-1, 1):
        el_leg(b, 0, s * EL_LEG)
        b.beam("metal", (0, s * (EL_LEG - 0.2), EL_UNDER - 1.5), (0, s * (EL_LEG - 1.7), EL_UNDER + 0.05), 0.16, 0.16, TEALED)
        b.tube("metal", [(0, s * 2.7, EL_UNDER), (0, s * 2.7, EL_UNDER - 0.45)], 0.03, 5, IRON)
        b.tube("metal", [(0, s * 2.7, EL_UNDER - 0.4), (0, s * 2.7, EL_UNDER - 0.62)], [0.08, 0.36], 10, VERDIGRIS)
        b.cyl("glass", 0, s * 2.7, EL_UNDER - 0.72, EL_UNDER - 0.6, 0.15, sides=8)
    b.light("amber", 0, 0, EL_UNDER - 1.0, 11)
    b.girder((0, -EL_LEG - 0.3, EL_UNDER + 0.05), (0, EL_LEG + 0.3, EL_UNDER + 0.05), 0.55, TEALED)
    el_track(b, -L, L)
    for s in (-1, 1):       # cross bracing under the track
        b.beam("metal", (0, -1.5, EL_UNDER + 0.2), (s * L, 1.5, EL_UNDER + 0.2), 0.08, 0.08, TEALED)
    return b


def dt_el_station():
    """Platform over a crossing, on four columns: planked deck, shelter, name board and clock."""
    b = Build("dt_el_station", 122)
    L, z = EL_LENGTH / 2, EL_UNDER
    for sx in (-1, 1):
        for sy in (-1, 1):
            el_leg(b, sx * EL_LEG, sy * EL_LEG)
        b.girder((sx * EL_LEG, -EL_LEG - 0.3, z + 0.05), (sx * EL_LEG, EL_LEG + 0.3, z + 0.05), 0.5, TEALED)
        b.girder((-EL_LEG - 0.3, sx * EL_LEG, z + 0.05), (EL_LEG + 0.3, sx * EL_LEG, z + 0.05), 0.5, TEALED)
    for k in (-3.3, 0.0, 3.3):
        b.girder((k, -EL_LEG, z + 0.3), (k, EL_LEG, z + 0.3), 0.4, TEALED)
    b.box("plank", (-L, -L, z + 0.6), (L, L, z + 0.86), (0.8, 0.7, 0.62), along=(1, 0, 0))
    for s in (-1, 1):
        for y in (-0.78, 0.78):
            b.box("metal", (-L, y - 0.05, z + 0.86), (L, y + 0.05, EL_DECK - 0.08), STEEL, skip="z")
            b.box("metal", (y - 0.05, -L, z + 0.86), (y + 0.05, L, EL_DECK - 0.09), STEEL, skip="z")
        # Shelters in opposite corners, railings along the rest.
        cx, cy = s * 3.7, s * 3.7
        for dx in (-1.1, 1.1):
            for dy in (-1.1, 1.1):
                b.cyl("metal", cx + dx, cy + dy, z + 0.86, z + 3.5, 0.07, sides=6, tint=IRON)
        hip(b, "corrugated", (cx - 1.3, cy - 1.3), (cx + 1.3, cy + 1.3), z + 3.5, z + 4.5, 0.35, 0.0, VERDIGRIS)
        b.lamp(cx, cy, z + 3.4, "aether" if s > 0 else "glass", 0.2, 0.17)
        for t in (2.5, L):
            b.rail_guard([(-s * t, s * L, z + 0.86), (-s * (t - 2.5 if t == L else 0) - s * 2.5, s * L, z + 0.86)] if t == L else [(-s * L, s * 2.5, z + 0.86), (-s * L, s * L, z + 0.86)], 0.95, TEALED)
    for turn in (0, 90, 180, 270):        # a board with brass letters hangs over each road
        with b.at(0, 0, 0, turn):
            b.box("metal", (-1.9, -EL_LEG - 0.34, z - 0.95), (1.9, -EL_LEG - 0.24, z - 0.2), NAVY)
            b.box("metal", (-2.0, -EL_LEG - 0.38, z - 1.02), (2.0, -EL_LEG - 0.2, z - 0.95), BRASS)
            rnd, x = random.Random(5), -1.6
            while x < 1.5:
                k = rnd.choice((0.1, 0.18, 0.24))
                b.box("metal", (x, -EL_LEG - 0.37, z - 0.76), (x + k, -EL_LEG - 0.34, z - 0.4), BRASS, skip="Y")
                x += k + rnd.choice((0.08, 0.08, 0.28))
    b.light("amber", 0, 0, z - 1.0, 13)
    return b


def dt_tram():
    """Railcar for the elevated line: riveted and streamlined, with lit windows and a brass collector."""
    b = Build("dt_tram", 123)
    L, w, z0, z1 = 5.2, 1.35, 0.45, 3.1
    P, C = (0.42, 0.10, 0.09), (0.92, 0.84, 0.66)
    prof = [(-L, 0.55), (-L + 0.35, 0.85), (-L + 1.1, 1.0), (L - 1.1, 1.0), (L - 0.35, 0.85), (L, 0.55)]
    for (xa, ka), (xc, kc) in zip(prof, prof[1:]):
        for s in (-1, 1):
            for lo, hi, mat, t in ((z0, 1.35, "metal", P), (1.35, 1.5, "metal", BRASS), (1.5, 2.45, "glass", grey(0.95)), (2.45, z1 - 0.2, "metal", C)):
                q = [(xa, s * w * ka, lo), (xc, s * w * kc, lo), (xc, s * w * kc, hi), (xa, s * w * ka, hi)]
                b.face(mat, q if s < 0 else q[::-1], t)
            q = [(xa, s * w * ka, z1 - 0.2), (xc, s * w * kc, z1 - 0.2), (xc, 0, z1 + 0.15), (xa, 0, z1 + 0.15)]
            b.face("metal", q if s < 0 else q[::-1], mul(C, 0.8))
        b.face("metal", [(xa, w * ka, z0), (xc, w * kc, z0), (xc, -w * kc, z0), (xa, -w * ka, z0)], IRON)
    for s in (-1, 1):
        e = w * 0.55
        for lo, hi, mat, t in ((z0, 1.35, "metal", P), (1.35, 1.5, "metal", BRASS), (1.5, 2.45, "glass", grey(0.95)), (2.45, z1 - 0.2, "metal", C)):
            q = [(s * L, -e, lo), (s * L, e, lo), (s * L, e, hi), (s * L, -e, hi)]
            b.face(mat, q if s > 0 else q[::-1], t)
        q = [(s * L, -e, z1 - 0.2), (s * L, e, z1 - 0.2), (s * L, 0, z1 + 0.15)]
        b.face("metal", q if s > 0 else q[::-1], C)
        b.tube("metal", [(s * L, 0, 1.0), (s * (L + 0.16), 0, 1.0)], [0.2, 0.24], 12, BRASS)
        b.tube("glass", [(s * (L + 0.15), 0, 1.0), (s * (L + 0.18), 0, 1.0)], 0.19, 12)
        for i in range(8):
            x = -3.85 + i * 1.1
            b.box("metal", (x - 0.06, s * w - 0.04, 1.5), (x + 0.06, s * w + 0.04, 2.45), P)
        for x in (-3.0, 3.0):
            for d in (-0.7, 0.7):
                b.tube("metal", [(x + d, s * 0.7, 0.42), (x + d, s * 0.86, 0.42)], 0.42, 14, IRON)
    b.beam("metal", (0, 0, z1 + 0.1), (-1.6, 0, z1 + 1.0), 0.06, 0.06, BRASS)
    b.box("metal", (-1.0, -0.6, z1 + 0.05), (1.4, 0.6, z1 + 0.3), IRON)
    b.light("amber", 0, 0, 2.0, 9)
    return b


# ---------------------------------------------------------------- the street

def loft(b, mat, rings, tint, caps=True):
    """Skin over rings of points, each ring counter-clockwise seen from +X."""
    for r, q in zip(rings, rings[1:]):
        n = len(r)
        for i in range(n):
            j = (i + 1) % n
            b.face(mat, [r[i], r[j], q[j], q[i]][::-1], tint, smooth=True)
    if caps:
        b.face(mat, rings[0][::-1], tint)
        b.face(mat, rings[-1], tint)


def hoopring(x, w, z0, z1, k=0.3):
    """Rounded box section across the car at x: half width w, from z0 to z1."""
    c = min(w, (z1 - z0) / 2) * k
    return [(x, -w, z0), (x, w, z0), (x, w, z1 - c * 1.6), (x, w - c * 0.5, z1 - c * 0.5), (x, w - c * 1.8, z1), (x, -w + c * 1.8, z1), (x, -w + c * 0.5, z1 - c * 0.5), (x, -w, z1 - c * 1.6)]


def motorcar(paint, seed):
    """Long-bonneted saloon with side exhausts; nose toward +X."""
    def make():
        b = Build("car", seed)
        loft(b, "metal", [hoopring(*r) for r in ((-2.35, 0.55, 0.5, 0.95, 0.6), (-2.1, 0.76, 0.42, 1.05, 0.5), (-1.2, 0.82, 0.4, 1.08), (0.35, 0.8, 0.4, 1.08), (0.6, 0.62, 0.42, 1.08, 0.5), (1.95, 0.46, 0.45, 1.02, 0.6))], paint)
        loft(b, "metal", [hoopring(*r) for r in ((-1.75, 0.6, 1.0, 1.3, 0.5), (-1.35, 0.7, 1.0, 1.58, 0.5), (-0.9, 0.72, 1.0, 1.68, 0.5), (0.1, 0.7, 1.0, 1.66, 0.5), (0.42, 0.66, 1.0, 1.1, 0.4))], mul(paint, 0.85))
        for s in (-1, 1):
            for x0, x1 in ((-1.2, -0.62), (-0.5, 0.05)):
                q = [(x0, s * 0.735, 1.14), (x1, s * 0.735, 1.14), (x1, s * 0.725, 1.48), (x0, s * 0.725, 1.48)]
                b.face("metal", q if s < 0 else q[::-1], UNLIT)
            # Wings sweep over the wheels into the running board.
            for x, r in ((1.45, 0.46), (-1.5, 0.46)):
                b.tube("metal", [(x + r * 1.25 * math.cos(a), s * 0.8, 0.38 + r * 1.12 * math.sin(a)) for a in (math.radians(d) for d in range(-8, 200, 26))], [0.10] + [0.17] * 6 + [0.12], 8, mul(paint, 0.7))
                b.tube("metal", [(x, s * 0.68, 0.38), (x, s * 0.9, 0.38)], 0.38, 16, (0.10, 0.10, 0.11))
                b.tube("metal", [(x, s * 0.9, 0.38), (x, s * 0.93, 0.38)], [0.22, 0.17], 12, BRASS)
            b.box("metal", (-0.95, min(s * 0.72, s * 1.0), 0.32), (0.95, max(s * 0.72, s * 1.0), 0.38), IRON)
            for i in range(3):
                x = 0.85 + i * 0.3
                b.tube("metal", [(x, s * 0.5, 0.85), (x - 0.05, s * 0.68, 0.8), (x - 0.3, s * 0.72, 0.55)], 0.05, 6, COPPER)
            b.tube("metal", [(1.85, s * 0.5, 0.95), (2.05, s * 0.5, 0.95)], [0.08, 0.15], 10, BRASS)
            b.tube("glass", [(2.04, s * 0.5, 0.95), (2.07, s * 0.5, 0.95)], 0.13, 10)
        b.face("glass", [(0.44, -0.55, 1.12), (0.44, 0.55, 1.12), (0.16, 0.5, 1.56), (0.16, -0.5, 1.56)], UNLIT)
        b.box("metal", (1.93, -0.36, 0.45), (2.02, 0.36, 1.08), BRASS)
        for i in range(6):
            y = -0.27 + i * 0.108
            b.box("metal", (2.02, y - 0.018, 0.5), (2.05, y + 0.018, 1.03), IRON, skip="x")
        b.beam("metal", (2.2, -0.75, 0.45), (2.2, 0.75, 0.45), 0.07, 0.12, STEEL)
        b.beam("metal", (-2.42, -0.7, 0.45), (-2.42, 0.7, 0.45), 0.07, 0.12, STEEL)
        b.tube("metal", [(-2.3, 0, 0.78), (-2.46, 0, 0.78)], 0.36, 14, mul(paint, 0.7))
        return b
    return make


def dt_kiosk():
    """Eight-sided news stand under a copper roof, papers racked round the hatch."""
    b = Build("dt_kiosk", 133)
    r, P = 1.25, (0.10, 0.26, 0.22)
    c = [(r * math.cos(math.tau * (i + 0.5) / 8), r * math.sin(math.tau * (i + 0.5) / 8)) for i in range(8)]
    for i in range(8):
        p, q = c[i], c[(i + 1) % 8]
        wide = math.dist(p, q)
        with b.at(*p, 0, math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))):
            b.box("stucco", (0, 0, -0.3), (wide, 0.08, 1.0), P, skip="xXYz")
            b.box("stucco", (0, 0, 2.1), (wide, 0.08, 2.5), P, skip="xXYZ")
            b.face("glass", [(0, 0.05, 1.0), (wide, 0.05, 1.0), (wide, 0.05, 2.1), (0, 0.05, 2.1)], grey(0.95))
            b.box("metal", (-0.05, -0.05, -0.3), (0.05, 0.05, 2.5), BRASS, skip="zZ")
            b.box("timber", (0.06, -0.22, 0.95), (wide - 0.06, 0.0, 1.0), (1.1, 0.95, 0.8))
            for k in range(3):
                b.box("sack", (0.12 + k * 0.28, -0.05, 1.05), (0.34 + k * 0.28, 0.02, 1.36), ((0.95, 0.9, 0.78), (0.8, 0.5, 0.35), (0.7, 0.78, 0.8))[(i + k) % 3], skip="Y")
    spire(b, "metal", 0, 0, 1.35, 2.5, 3.5, 8, VERDIGRIS, 1.3)
    lathe(b, "aether", 0, 0, [(0.08, 3.4), (0.16, 3.65), (0.01, 4.0)], 6)
    b.light("amber", 0, -1.7, 2.2, 7)
    return b


def dt_clock():
    """Four-faced street clock on an iron post."""
    b = Build("dt_clock", 134)
    lathe(b, "metal", 0, 0, [(0.42, -0.3), (0.42, 0.3), (0.26, 0.45), (0.2, 1.2), (0.12, 1.4), (0.1, 3.5), (0.22, 3.7)], 10, TEALED)
    b.box("metal", (-0.5, -0.5, 3.7), (0.5, 0.5, 4.75), TEALED)
    for turn in range(0, 360, 90):
        with b.at(0, 0, 0, turn):
            clock(b, 0, -0.5, 4.22, 0.4)
    hip(b, "metal", (-0.5, -0.5), (0.5, 0.5), 4.75, 5.15, 0.12, 0.0, VERDIGRIS, 0.05)
    lathe(b, "metal", 0, 0, [(0.05, 5.15), (0.09, 5.3), (0.01, 5.6)], 6, BRASS)
    b.light("amber", 0, -1.0, 3.6, 8)
    return b


def dt_pillar():
    """Poster column with a domed copper cap."""
    b = Build("dt_pillar", 135)
    lathe(b, "cutstone", 0, 0, [(0.78, -0.3), (0.78, 0.35), (0.66, 0.45)], 14, grey(0.85))
    b.cyl("stucco", 0, 0, 0.4, 3.0, 0.6, sides=14, tint=(0.16, 0.24, 0.22), cap=False)
    papers = ((0.92, 0.84, 0.66), (0.62, 0.16, 0.12), (0.16, 0.30, 0.42), (0.80, 0.56, 0.20), (0.90, 0.88, 0.80))
    for i in range(10):
        a = 36 * i + b.rnd.uniform(-5, 5)
        z = 0.62 + (i % 2) * 1.12 + b.rnd.uniform(0, 0.08)
        with b.at(0, 0, 0, a):
            b.box("sack", (-0.3, -0.66, z), (0.3, -0.58, z + 1.02), papers[i % 5], skip="Y")
            b.box("sack", (-0.22, -0.675, z + 0.62), (0.22, -0.66, z + 0.8), papers[(i + 2) % 5], skip="Y")
            for k in range(3):
                b.box("sack", (-0.2, -0.67, z + 0.14 + k * 0.13), (0.2 - 0.07 * k, -0.66, z + 0.19 + k * 0.13), (0.15, 0.13, 0.12), skip="Y")
    b.cyl("metal", 0, 0, 3.0, 3.16, 0.82, sides=14, tint=VERDIGRIS)
    lathe(b, "metal", 0, 0, [(0.72, 3.16), (0.6, 3.5), (0.3, 3.75), (0.08, 3.85), (0.02, 4.3)], 14, VERDIGRIS)
    return b


TOWN_DT = {"dt_car_01": motorcar((0.10, 0.16, 0.20), 131), "dt_car_02": motorcar((0.34, 0.08, 0.07), 132),
           "dt_kiosk": dt_kiosk, "dt_clock": dt_clock, "dt_pillar": dt_pillar}
DOWNTOWN = {k: office(**v) for k, v in OFFICES.items()}
DOWNTOWN |= {f.__name__: f for f in (dt_exchange, dt_tower, dt_theatre, dt_store, dt_el_span, dt_el_station, dt_tram)} | TOWN_DT

if __name__ == "__main__":
    export(DOWNTOWN, lambda name: "town" if name in TOWN_DT else "buildings")
