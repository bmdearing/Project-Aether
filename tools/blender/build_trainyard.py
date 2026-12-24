"""Trainyard's own pieces (the City Figment style): the roundhouse and its turntable, yard buildings, rolling stock, signals.

Run headless:  blender -b --factory-startup --python tools/blender/build_trainyard.py -- [name ...]
Writes assets/models/doodads/buildings/ty_*.glb (fronts face -Y), rail/ty_*.glb (long axis X, z 0 on the bed like
build_rail.py's trains) and town/ty_*.glb. StreetBuilder places them and knows LANES, GANTRY_LEG and REACH.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_harbor import *  # noqa: E402,F403
from build_rail import RAIL, bogie, wheel, section, rail_track as open_track  # noqa: E402
from build_rail import hull as skin  # noqa: E402

LANES = 6.5             # the main line's outer tracks, either side of the middle one
GANTRY_LEG = 9.6
REACH = 17.0            # turntable's middle to the stall doors
TABLE = 8.6             # turntable's radius
STALLS = ((0, 9.0), (-15.5, 6.5), (15.5, 6.5), (-28.5, 6.5), (28.5, 6.5))      # angle, half width in degrees
COAL = (0.17, 0.17, 0.19)
ENGINE = (0.20, 0.22, 0.25)
SIGNAL = (0.85, 0.16, 0.10)


# ---------------------------------------------------------------- rolling stock

def track(b, x0, x1, step=0.8, z=0.0):
    """Rails on sleepers from x0 to x1, z the bed."""
    n = max(1, round((x1 - x0) / step))
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        b.box("timber", (x - 0.13, -1.12, z + 0.1), (x + 0.13, 1.12, z + 0.25), (0.62, 0.55, 0.5), skip="z")
    for s in (-1, 1):
        y = s * 0.76
        b.box("rust", (x0, y - 0.05, z + 0.25), (x1, y + 0.05, z + 0.37), (0.7, 0.66, 0.66), skip="z")
        b.box("railhead", (x0, y - 0.038, z + 0.37), (x1, y + 0.038, z + RAIL), grey(1.0), spread=0)


def frame(b, h, tint=IRON):
    """Wagon underframe h long each way: sills, buffers, couplings, two bogies."""
    for s in (-1, 1):
        a, c = sorted((s * 1.2, s * 1.4))
        b.box("metal", (-h, a, 1.0), (h, c, 1.28), tint)
        for x in (-h, h):
            d = 1 if x > 0 else -1
            b.tube("metal", [(x, s * 0.9, 1.14), (x + d * 0.42, s * 0.9, 1.14)], 0.09, 6, STEEL)
            b.tube("metal", [(x + d * 0.38, s * 0.9, 1.14), (x + d * 0.46, s * 0.9, 1.14)], 0.24, 10, STEEL)
    for x in (-h, h - 0.16):
        b.box("metal", (x, -1.4, 0.95), (x + 0.16, 1.4, 1.32), SIGNAL)
    for x in (-h, h):
        b.beam("metal", (x, 0, 1.1), (x + (0.4 if x > 0 else -0.4), 0, 0.85), 0.12, 0.16, IRON)
    for x in (-h + 1.9, h - 1.9):
        bogie(b, x, 0.42, (-0.85, 0.85))


def loco(b, back=-6.6, eye=False, cab=True):
    """Aether-fired heavy engine, front at +X: long black boiler, brass bands, plough, one great lamp."""
    r, z = 1.3, 2.75
    b.box("plate", (back, -1.05, 1.05), (6.2, 1.05, 1.45), ENGINE)
    # Drivers with their rods, small wheels under the smokebox.
    drivers = [2.0, 0.2, -1.6] if cab else [2.0]
    for x in drivers:
        for s in (-1, 1):
            wheel(b, x, s, 0.82)
    for x in (4.0, 5.1) if cab else (5.1,):
        for s in (-1, 1):
            wheel(b, x, s, 0.44)
    for s in (-1, 1):
        y = s * 1.14
        b.beam("metal", (drivers[0] + 0.2, y, RAIL + 0.6), (drivers[-1] - 0.2, y, RAIL + 0.6), 0.09, 0.2, STEEL)
        b.beam("metal", (drivers[0] + 0.2, y, RAIL + 0.6), (4.3, y, 1.35), 0.08, 0.14, STEEL)
        b.tube("metal", [(3.9, s * 1.28, 1.4), (5.3, s * 1.28, 1.4)], 0.36, 12, ENGINE)
        b.flanges((3.9, s * 1.28, 1.4), (5.3, s * 1.28, 1.4), 0.36, 2)
        a, c = sorted((s * 1.0, s * 1.55))
        b.box("plate", (max(back, -3.2), a, 1.95), (5.4, c, 2.03), ENGINE)
        b.tube("metal", [(5.2, s * 1.2, 3.35), (max(back, -3.0), s * 1.2, 3.35)], 0.035, 5, BRASS)
        b.tube("metal", [(4.7, s * 0.9, 3.6), (4.9, s * 1.42, 2.8), (4.6, s * 1.4, 1.75)], 0.13, 8, COPPER)
    # Boiler, bands, smokebox and its door.
    b.tube("plate", [(max(back, -3.2), 0, z), (4.1, 0, z)], r, 18, ENGINE, cap=False)
    b.tube("plate", [(4.1, 0, z), (5.7, 0, z)], r + 0.07, 18, mul(ENGINE, 0.75))
    x = 4.05
    while x > max(back, -3.2):
        b.ring("metal", (x, 0, z), (1, 0, 0), r + 0.02, 0.07, 18, BRASS)
        x -= 1.35
    b.tube("metal", [(5.7, 0, z), (5.95, 0, z), (6.08, 0, z)], [1.08, 0.95, 0.3], 18, ENGINE)
    b.ring("metal", (5.72, 0, z), (1, 0, 0), 1.12, 0.1, 18, BRASS)
    for a in (-0.6, 0.0, 0.6):
        b.beam("metal", (5.98, -0.85, z + a), (5.98, 0.85, z + a), 0.06, 0.09, STEEL)
    if eye:                                 # the brass sun with an Aether eye for a face
        b.tube("metal", [(6.0, 0, z), (6.25, 0, z)], [0.95, 0.8], 18, BRASS)
        b.tube("aether", [(6.22, 0, z), (6.5, 0, z)], [0.56, 0.26], 12)
        for i in range(12):
            a = math.tau * i / 12
            q = 1.75 if i % 2 == 0 else 1.3
            b.beam("metal", (6.05, 0.8 * math.cos(a), z + 0.8 * math.sin(a)), (5.95, q * math.cos(a), z + q * math.sin(a)), 0.1, 0.14, BRASS)
    lz = z + r + 0.42
    b.tube("metal", [(5.0, 0, lz), (5.85, 0, lz)], [0.34, 0.42], 14, BRASS)
    b.tube("glass", [(5.8, 0, lz), (5.9, 0, lz)], 0.34, 14)
    b.light("flood", 7.6, 0, lz, 24)
    # Chimney, dome, sand box, safety valves.
    lathe(b, "metal", 4.5, 0, [(0.5, z + r - 0.1), (0.34, z + r + 0.25), (0.36, z + r + 0.85), (0.52, z + r + 1.0), (0.5, z + r + 1.12), (0.3, z + r + 1.1)], 14, ENGINE)
    for x, s, t in ((2.6, 1.0, BRASS), (0.5, 0.8, ENGINE)):
        if x > back:
            lathe(b, "metal", x, 0, [(0.52 * s, z + r - 0.12), (0.46 * s, z + r + 0.35), (0.3 * s, z + r + 0.6), (0.01, z + r + 0.68)], 12, t)
    # Plough and buffer beam.
    b.box("metal", (6.1, -1.45, 1.0), (6.35, 1.45, 1.5), SIGNAL)
    for s in (-1, 1):
        b.tube("metal", [(6.35, s * 0.95, 1.25), (6.75, s * 0.95, 1.25)], 0.1, 8, STEEL)
        b.tube("metal", [(6.72, s * 0.95, 1.25), (6.82, s * 0.95, 1.25)], 0.27, 12, STEEL)
        b.tube("glass", [(6.3, s * 1.2, 1.75), (6.42, s * 1.2, 1.75)], 0.13, 8)
    for i in range(9):
        y = -1.28 + i * 0.32
        b.beam("metal", (6.25 - abs(y) * 0.2, y, 1.1), (7.3 - abs(y) * 0.8, y * 0.95, 0.5), 0.09, 0.09, STEEL)
    if not cab:
        return
    # Cab, then a short bunker heaped with coal over the last bogie.
    with b.at(0, 0, 0):
        for s in (-1, 1):
            a, c = sorted((s * 1.42, s * 1.5))
            b.box("plate", (-4.9, a, 1.45), (-3.1, c, 2.7), ENGINE)
            for x in (-4.9, -3.2):
                b.box("plate", (x, a, 2.7), (x + 0.12, c, 3.7), ENGINE)
            b.box("glass", (-4.0, a + 0.02, 2.75), (-3.2, c - 0.02, 3.6), grey(0.8), skip="xXzZ")
            b.box("plate", (-6.6, a, 1.45), (-4.9, c, 2.9), ENGINE)
        b.box("plate", (-3.2, -1.45, 1.45), (-3.1, 1.45, 3.75), ENGINE)
        b.box("plate", (-6.65, -1.5, 1.45), (-6.55, 1.5, 2.9), ENGINE)
        b.box("plate", (-4.95, -1.45, 1.45), (-4.85, 1.45, 2.6), ENGINE)
        skin(b, "plate", [(-5.2, section(1.62, 3.6, 3.7, 4.2, 6)), (-2.8, section(1.62, 3.6, 3.7, 4.2, 6))], mul(ENGINE, 0.8), caps=(True, True))
        heap(b, -6.55, -4.95, 1.4, 2.6, 0.55)
        b.light("amber", -4.0, 0, 2.6, 5)
    bogie(b, -5.2, 0.44, (-0.8, 0.8))


def heap(b, x0, x1, half, z, rise, mat="ore", tint=COAL, nx=5, ny=4):
    """Lumpy load of coal between two ends."""
    def p(i, j):
        u, v = i / nx, j / ny
        k = math.sin(math.pi * u) ** 0.5 * math.sin(math.pi * v) ** 0.7 if 0 < i < nx and 0 < j < ny else 0
        return (x0 + (x1 - x0) * u, -half + 2 * half * v, z + rise * k * lump[i][j])
    lump = [[b.rnd.uniform(0.7, 1.2) for _ in range(ny + 1)] for _ in range(nx + 1)]
    for i in range(nx):
        for j in range(ny):
            b.face(mat, [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], mul(tint, b.rnd.uniform(0.8, 1.3)))


def ty_loco():
    b = Build("ty_loco", 301)
    loco(b)
    return b


def ty_box():
    """Covered goods wagon: planked, iron-braced, sliding door."""
    b = Build("ty_box", 302)
    h, w, z0, z1 = 4.8, 1.42, 1.28, 3.45
    frame(b, h)
    skin(b, "corrugated", [(-h - 0.08, section(w + 0.1, z1 - 0.06, z1, z1 + 0.62, 6)), (h + 0.08, section(w + 0.1, z1 - 0.06, z1, z1 + 0.62, 6))], RUSTED, caps=(True, True))
    t = (0.46, 0.20, 0.14)
    b.box("plank", (-h, -w, z0), (h, w, z1), t, skip="zZ")
    for s in (-1, 1):
        y = s * (w + 0.03)
        for x in (-h, -h + 1.65, -1.15, 1.15, h - 1.65, h):
            b.beam("metal", (x, y, z0), (x, y, z1), 0.07, 0.13, IRON)
        for a, c in ((-h, -h + 1.65), (h, h - 1.65), (-1.15, -h + 1.65), (1.15, h - 1.65)):
            b.beam("metal", (a, y, z0 + 0.1), (c, y, z1 - 0.1), 0.05, 0.1, IRON)
        a, c = sorted((s * w, s * (w + 0.1)))
        b.box("plank", (-1.05, a, z0 + 0.08), (1.05, c, z1 - 0.1), mul(t, 1.3))
        b.beam("metal", (-2.4, s * (w + 0.12), z1 - 0.06), (1.3, s * (w + 0.12), z1 - 0.06), 0.06, 0.08, IRON)
        b.beam("metal", (-0.9, s * (w + 0.12), z0 + 0.2), (0.9, s * (w + 0.12), z1 - 0.25), 0.04, 0.1, IRON)
        b.box("stucco", (2.0, a, z0 + 0.9), (2.9, c - 0.04 if s > 0 else c, z0 + 1.4), CREAM)
        for x in (2.15, 2.4, 2.65):
            b.box("metal", (x, min(a, s * (w + 0.12)), z0 + 1.0), (x + 0.15, max(c, s * (w + 0.12)), z0 + 1.3), IRON)
    b.ladder((h + 0.08, 0.9, 1.0), (h + 0.08, 0.9, z1), 0.4, IRON)
    return b


def ty_hopper():
    """Coal hopper: riveted sloping sides, ribs, a heaped load."""
    b = Build("ty_hopper", 303)
    h, w, z0, z1 = 4.4, 1.5, 1.28, 3.2
    frame(b, h)
    t = (0.34, 0.36, 0.36)
    for s in (-1, 1):
        p = [(-h, s * 1.05, z0), (h, s * 1.05, z0), (h, s * w, z1), (-h, s * w, z1)]
        b.face("plate", p if s < 0 else p[::-1], t)
        q = [(-h, s * (w - 0.08), z1 - 0.5), (h, s * (w - 0.08), z1 - 0.5), (h, s * (w - 0.08), z1), (-h, s * (w - 0.08), z1)]
        b.face("plate", q[::-1] if s < 0 else q, mul(t, 0.6))
        for i in range(7):
            x = -h + 2 * h * i / 6
            b.beam("metal", (x, s * 1.08, z0), (x, s * (w + 0.04), z1), 0.1, 0.12, IRON)
        b.beam("metal", (-h, s * w, z1), (h, s * w, z1), 0.16, 0.12, IRON)
    for x, d in ((-h, -1), (h, 1)):
        p = [(x, -1.05, z0), (x, 1.05, z0), (x, w, z1), (x, -w, z1)]
        b.face("plate", p if d > 0 else p[::-1], t)
        b.face("plate", p[::-1] if d > 0 else p, mul(t, 0.6))
        b.beam("metal", (x, -w, z1), (x, w, z1), 0.12, 0.16, IRON)
    heap(b, -h + 0.05, h - 0.05, w - 0.08, z1 - 0.25, 0.85, nx=9, ny=5)
    for x in (-1.3, 1.3):
        b.box("metal", (x - 0.55, -0.7, 0.62), (x + 0.55, 0.7, 1.28), IRON)
    return b


def ty_tank():
    """Aether tanker: a banded copper-ended drum with glowing sight slots."""
    b = Build("ty_tank", 304)
    h, r, z = 4.6, 1.12, 2.45
    frame(b, h)
    b.box("plank", (-h, -1.4, 1.26), (h, 1.4, 1.34), TIMBER)
    t = (0.30, 0.38, 0.36)
    b.tube("plate", [(-3.9, 0, z), (3.9, 0, z)], r, 20, t, cap=False)
    for s in (-1, 1):
        b.tube("metal", [(s * 3.9, 0, z), (s * 4.2, 0, z), (s * 4.32, 0, z)], [r, r * 0.8, r * 0.3], 20, COPPER)
    for x in (-3.9, -1.95, 0.0, 1.95, 3.9):
        b.ring("metal", (x, 0, z), (1, 0, 0), r + 0.02, 0.09, 20, BRASS)
    for x in (-2.9, 2.9):
        b.box("metal", (x - 0.3, -1.0, 1.3), (x + 0.3, 1.0, z - 0.75), IRON)
    for s in (-1, 1):
        for x in (-0.98, 0.98):
            a, c = sorted((s * (r - 0.05), s * (r + 0.07)))
            b.box("metal", (x - 0.66, a, z - 0.24), (x + 0.66, c, z + 0.24), BRASS)
            y = s * (r + 0.085)
            p = [(x - 0.56, y, z - 0.15), (x + 0.56, y, z - 0.15), (x + 0.56, y, z + 0.15), (x - 0.56, y, z + 0.15)]
            b.face("aether", p if s < 0 else p[::-1])
        b.rail_guard([(-1.5, s * 0.5, z + r), (1.5, s * 0.5, z + r)], 0.55, IRON)
    lathe(b, "metal", 0, 0, [(0.5, z + r - 0.1), (0.5, z + r + 0.3), (0.3, z + r + 0.42), (0.01, z + r + 0.45)], 14, BRASS)
    b.box("plank", (-1.6, -0.55, z + r + 0.02), (1.6, 0.55, z + r + 0.08), TIMBER)
    b.ladder((0.0, -1.5, 1.2), (0.0, -0.8, z + r), 0.4, IRON)
    b.light("aether", 0, -2.0, 2.4, 6)
    return b


def ty_flat():
    """Flat wagon carrying a chained gun barrel for the ironclads."""
    b = Build("ty_flat", 305)
    h = 5.0
    frame(b, h)
    b.box("plank", (-h, -1.45, 1.26), (h, 1.45, 1.4), TIMBER)
    for x in (-3.0, 0.2, 2.6):
        b.box("timber", (x - 0.25, -1.1, 1.4), (x + 0.25, 1.1, 1.8), TIMBER)
        for s in (-1, 1):
            b.beam("timber", (x, s * 0.95, 1.75), (x, s * 0.62, 2.15), 0.3, 0.22, TIMBER)
    z = 2.4
    b.tube("metal", [(-4.5, 0, z), (-4.2, 0, z), (-1.4, 0, z), (-1.35, 0, z), (1.2, 0, z), (1.25, 0, z), (4.4, 0, z), (4.45, 0, z), (4.75, 0, z)],
           [0.5, 0.78, 0.76, 0.64, 0.58, 0.5, 0.4, 0.5, 0.5], 18, STEEL)
    b.cyl("metal", -4.6, 0, z - 0.2, z + 0.2, 0.2, sides=8, tint=BRASS)
    for x, r in ((-1.4, 0.77), (1.2, 0.59)):
        b.ring("metal", (x, 0, z), (1, 0, 0), r, 0.08, 18, BRASS)
    for x, r in ((-2.2, 0.8), (1.8, 0.54)):
        b.tube("metal", [(x, -1.4, 1.42), (x, -r * 0.8, z + r * 0.6), (x, 0, z + r + 0.02), (x, r * 0.8, z + r * 0.6), (x, 1.4, 1.42)], 0.05, 5, RUSTED)
    with b.at(3.9, 0.95, 1.4, 14):
        crate(b, 0, 0, 0.32, 0)
    return b


# ---------------------------------------------------------------- the roundhouse

def ty_roundhouse():
    """Five stalls round the turntable, engines looking out; the great one in the middle under the clock gable."""
    b = Build("ty_roundhouse", 311)
    back, tip = 6.0, REACH - 12.75 - 0.05
    b.box("setts", (-13.0, -tip + 0.1, FOOT), (13.0, back, 0.06), grey(0.7), skip="z")
    for a, half in STALLS:
        rad = math.radians(a)
        w = REACH * math.tan(math.radians(half))
        mid = a == 0
        x, y = REACH * math.sin(rad), REACH * math.cos(rad) - REACH
        top, door = (9.4, 6.4) if mid else (7.4, 5.3)
        deep = 6.0
        with b.at(x, y, 0, -a):
            dw = 2.1 if mid else 1.72
            # Wall over the door, brick piers with cut stone, a flat iron arch.
            b.box("brick", (-w, 0.0, door), (w, 0.5, top), PLUM, skip="z")
            for s in (-1, 1):
                p, q = sorted((s * dw, s * w))
                b.box("brick", (p, 0.0, 0.0), (q, 0.5, door), SOOTY, skip="z")
                b.box("cutstone", (s * w - 0.36, -0.22, FOOT), (s * w + 0.36, 0.3, 1.2), grey(0.8), skip="z")
                b.box("brick", (s * w - 0.3, -0.16, 1.2), (s * w + 0.3, 0.3, top + 0.2), PLUM, skip="z")
                b.box("cutstone", (s * w - 0.4, -0.26, top + 0.2), (s * w + 0.4, 0.4, top + 0.55), grey(0.9))
            b.box("metal", (-dw - 0.3, -0.12, door), (dw + 0.3, 0.1, door + 0.42), IRON)
            for i in range(5):
                b.cyl("metal", -dw + 2 * dw * i / 4, -0.16, door + 0.14, door + 0.28, 0.07, sides=6, tint=BRASS)
            b.box("cutstone", (-w, -0.12, top - 0.05), (w, 0.55, top + 0.18), grey(0.85))
            # Stall number, lamp, smoke louvre.
            b.tube("metal", [(0, -0.02, door + 0.95), (0, -0.14, door + 0.95)], 0.42, 14, BRASS)
            b.tube("stucco", [(0, -0.13, door + 0.95), (0, -0.16, door + 0.95)], 0.33, 14, CREAM)
            if not mid:
                b.bracket_lamp(-w + 0.05, -0.16, 4.2, 0.6)
            # Dark hall behind: side walls, back wall with lit windows, roof.
            wb = (REACH + deep) * math.tan(math.radians(half))
            for s in (-1, 1):
                p = [(s * w, 0.4, 0), (s * wb, deep, 0), (s * wb, deep, top - 0.8), (s * w, 0.4, top)]
                b.face("brick", p[::-1] if s > 0 else p, mul(SOOT, 0.5))
                b.face("brick", p if s > 0 else p[::-1], SOOTY)
            b.face("brick", [(-wb, deep, 0), (wb, deep, 0), (wb, deep, top - 0.8), (-wb, deep, top - 0.8)], mul(SOOT, 0.45))
            b.face("brick", [(wb, deep, 0), (-wb, deep, 0), (-wb, deep, top - 0.8), (wb, deep, top - 0.8)], SOOTY)
            for s in (-1, 1):
                b.box("glass", (s * dw * 0.55 - 0.5, deep - 0.08, 2.6), (s * dw * 0.55 + 0.5, deep - 0.02, 4.9), grey(0.8), skip="Y")
            b.face("slate", [(-w, 0.3, top + 0.16), (w, 0.3, top + 0.16), (wb, deep + 0.2, top - 0.7), (-wb, deep + 0.2, top - 0.7)], grey(0.9))
            if not mid:
                b.box("corrugated", (-0.8, 1.4, top - 0.1), (0.8, 4.2, top + 0.85), RUSTED, skip="z")
                b.box("corrugated", (-1.0, 1.2, top + 0.85), (1.0, 4.4, top + 0.95), mul(RUSTED, 0.8))
                stack(b, 0, 2.8, top + 0.9, top + 2.6, 0.28, IRON)
            # What stands inside.
            if a in (0, -15.5):
                k = 1.18 if mid else 1.0
                with b.at(0, 0.2 if mid else 1.6, -0.2, -90):
                    if mid:
                        with b.at(-3.6, 0, 0.0):
                            loco(b, -1.4, eye=True, cab=False)
                    else:
                        with b.at(-4.6, 0, 0.0):
                            loco(b, -1.0, cab=False)
            elif a == 15.5:                 # under repair: a wheelset on stands before the forge
                b.cyl("molten", 0.7, 3.6, 0.9, 1.0, 0.55, sides=10)
                b.cyl("brick", 0.7, 3.6, 0.0, 0.92, 0.72, sides=10, tint=SOOTY)
                b.light("amber", 0.5, 2.6, 1.9, 10)
                with b.at(-0.6, 1.4, 0.0, 90):
                    for s in (-1, 1):
                        wheel(b, 0, s, 0.82)
                    b.tube("metal", [(0, -0.8, RAIL + 0.82), (0, 0.8, RAIL + 0.82)], 0.1, 8, STEEL)
                b.girder((-dw, 2.2, 4.7), (dw, 2.2, 4.7), 0.5, OCHRE)
                b.tube("metal", [(-0.6, 2.2, 4.6), (-0.6, 2.2, 2.9)], 0.04, 5, IRON)
            else:                           # shut doors
                for s in (-1, 1):
                    p, q = sorted((s * 0.03, s * dw))
                    b.box("plank", (p, 0.12, 0.1), (q, 0.26, door), TEALED)
                    for z in (0.6, 2.4, 4.4):
                        b.box("metal", (p + 0.05, 0.06, z), (q - 0.05, 0.14, z + 0.14), IRON)
                    b.beam("metal", (s * 0.15, 0.08, 0.7), (s * (dw - 0.1), 0.08, 2.4), 0.05, 0.12, IRON)
                    b.box("glass", (s * dw / 2 - 0.42, 0.06, 3.1), (s * dw / 2 + 0.42, 0.13, 4.0), grey(0.9), skip="Y")
    # Clock gable over the middle stall, with the railway's winged wheel.
    w = REACH * math.tan(math.radians(9.0))
    stepped(b, "brick", PLUM, w + 0.2, 0.0, 9.5, 13.4, 5, 0.5)
    clock(b, 0, -0.1, 11.0, 0.95)
    for s in (-1, 1):
        for k in range(4):
            b.beam("metal", (s * 0.9, -0.2, 8.0 - k * 0.2), (s * (2.6 - k * 0.45), -0.2, 8.75 - k * 0.42), 0.08, 0.2, BRASS)
    b.ring("metal", (0, -0.2, 7.95), (0, 1, 0), 0.62, 0.16, 16, BRASS)
    for i in range(6):
        a = math.tau * i / 6
        b.beam("metal", (0, -0.2, 7.95), (0.6 * math.cos(a), -0.2, 7.95 + 0.6 * math.sin(a)), 0.07, 0.09, BRASS)
    with forward(b):
        saddle(b, "slate", 0.5, 6.0, -w, w, 9.5, 12.4, 0.0, 0.15)
        ends(b, "brick", 0.5, 6.0, -w, w, 9.5, 12.4, SOOTY)
    # Water tower on the left wing, sand tower on the right, each on the courtyard's line.
    for s in (-1, 1):
        x = s * 11.55
        b.box("brick", (x - 1.4, -tip + 0.35, FOOT), (x + 1.4, -1.2, 7.4), SOOTY, skip="z")
        b.box("cutstone", (x - 1.55, -tip + 0.2, FOOT), (x + 1.55, -1.05, 0.9), grey(0.75), skip="z")
        b.box("cutstone", (x - 1.55, -tip + 0.2, 7.4), (x + 1.55, -1.05, 7.75), grey(0.9))
        b.box("metal", (x - 0.65, -tip + 0.26, 0.9), (x + 0.65, -tip + 0.36, 3.1), TEALED, skip="Y")
        for z in (4.0, 5.8):
            b.box("glass", (x - 0.4, -tip + 0.28, z), (x + 0.4, -tip + 0.36, z + 1.1), grey(0.9), skip="Y")
            b.box("cutstone", (x - 0.55, -tip + 0.22, z - 0.16), (x + 0.55, -tip + 0.36, z), grey(0.9), skip="Y")
        b.bracket_lamp(x, -tip + 0.35, 3.5, 0.0)
        b.light("flood", x - s * 1.2, -tip - 1.4, 6.2, 22)
    lathe(b, "plate", -11.55, -2.55, [(1.0, 7.7), (1.5, 8.2), (1.5, 11.2), (1.62, 11.25), (0.01, 12.3)], 16, RUSTED)
    for z in (8.4, 9.6, 10.8):
        b.cyl("metal", -11.55, -2.55, z, z + 0.12, 1.55, sides=16, tint=IRON)
    b.box("corrugated", (10.4, -tip + 0.5, 7.75), (12.7, -1.35, 10.6), RUSTED, skip="z")
    with b.at(11.55, -2.7, 0):
        saddle(b, "corrugated", -1.25, 1.25, -1.35, 1.35, 10.6, 11.9, 0.15, 0.15, RUSTED)
        ends(b, "corrugated", -1.15, 1.15, -1.35, 1.35, 10.6, 11.9, RUSTED)
    # Chain and bollards across the mouth, where nobody may walk.
    xs = [-10.0 + i * 20.0 / 8 for i in range(9)]
    for x in xs:
        lathe(b, "metal", x, -tip + 0.2, [(0.17, FOOT), (0.17, 0.75), (0.24, 0.85), (0.2, 1.0), (0.01, 1.1)], 8, IRON)
    for x0, x1 in zip(xs, xs[1:]):
        b.tube("metal", [(x0, -tip + 0.2, 0.88), ((x0 + x1) / 2, -tip + 0.2, 0.62), (x1, -tip + 0.2, 0.88)], 0.045, 5, RUSTED)
    return b


def ty_table():
    """The turntable, its middle at the origin, the bridge along X: a plated deck nearly flush with the ground."""
    b = Build("ty_table", 312)
    n = 40
    ring_ = lambda r, z: [(r * math.cos(math.tau * i / n), r * math.sin(math.tau * i / n), z) for i in range(n)]
    rim, lip, pit = ring_(TABLE + 0.55, 0.0), ring_(TABLE + 0.5, 0.09), ring_(TABLE, 0.09)
    for i in range(n):
        j = (i + 1) % n
        b.face("cutstone", [rim[i], rim[j], lip[j], lip[i]], grey(0.8))
        b.face("cutstone", [lip[i], lip[j], pit[j], pit[i]], grey(0.9))
        b.face("plate", [pit[i], pit[j], (0, 0, 0.05)], mul(IRON, 0.85))
    for r, t in ((TABLE - 0.5, STEEL), (3.4, BRASS)):
        a, c = ring_(r, 0.13), ring_(r + 0.14, 0.13)
        for i in range(n):
            j = (i + 1) % n
            b.face("metal", [a[i], c[i], c[j], a[j]], t)
    b.box("plank", (-TABLE + 0.1, -2.1, 0.0), (TABLE - 0.1, 2.1, 0.12), TIMBER, along=(0, 1, 0), skip="z")
    for s in (-1, 1):
        a, c = sorted((s * 2.1, s * 2.3))
        b.box("metal", (-TABLE + 0.15, a, 0.0), (TABLE - 0.15, c, 0.2), OCHRE, skip="z")
        b.box("railhead", (-TABLE, s * 0.76 - 0.05, 0.12), (TABLE, s * 0.76 + 0.05, 0.2), grey(1.0), skip="z", spread=0)
    lathe(b, "metal", 0, 0, [(0.7, 0.12), (0.6, 0.2), (0.3, 0.22), (0.01, 0.22)], 16, BRASS)
    return b


def ty_fan():
    """The tracks from the turntable to the stalls; origin the turntable's middle, the stalls towards +Y."""
    b = Build("ty_fan", 313)
    for a, _ in STALLS:
        with b.at(0, 0, 0, 90 - a):
            track(b, TABLE + 0.5, REACH + 1.0, z=-0.22)
    return b


# ---------------------------------------------------------------- yard buildings

def ty_goods():
    """Goods shed: four doors over a loading dock, an iron awning, a glazed lantern along the ridge."""
    b = Build("ty_goods", 321)
    hx, hy, g0, top, ridge = 7.6, 5.2, 1.05, 7.0, 10.4
    lo, hi = (-hx, -hy + 1.4), (hx, hy)
    y = lo[1]
    footing(b, lo, hi, g0, "cutstone", grey(0.7))
    b.box("cutstone", (-hx, -hy, FOOT), (hx, y, g0), grey(0.62), skip="z")
    b.box("timber", (-hx, -hy - 0.1, g0 - 0.3), (hx, -hy, g0 - 0.02), TIMBER)
    front = [("gate", (0.9 + i * 3.75, 3.1 + i * 3.75, g0, 4.0), {"tint": (0.50, 0.21, 0.14)}) for i in range(4)] + \
            [("win", (0.9 + i * 3.75, 3.1 + i * 3.75, 5.1, 6.4), {"cols": 4, "rows": 2}) for i in range(4)]
    side = [("arch", (o[0], o[1], 2.4, 5.2), {"cols": 2, "rows": 4}) for o in spaced(hy - y, 2, 1.5, 0, 0)]
    storey(b, "brick", lo, hi, g0, top, front, side, [], side, PLUM, 0.6)
    course(b, hx, y, hy, top - 0.15, 0.2, 0.08)
    saddle(b, "slate", -hx, hx, y, hy, top, ridge, 0.2, 0.3)
    ends(b, "brick", -hx, hx, y, hy, top, ridge, PLUM)
    my = (y + hy) / 2
    b.box("glass", (-hx + 1.6, my - 0.9, ridge - 0.6), (hx - 1.6, my + 0.9, ridge + 0.6), grey(0.75), skip="zZ")
    for i in range(9):
        x = -hx + 1.6 + i * (2 * hx - 3.2) / 8
        for s in (-1, 1):
            b.beam("metal", (x, my + s * 0.92, ridge - 0.5), (x, my + s * 0.92, ridge + 0.6), 0.07, 0.07, IRON)
    with b.at(0, my, 0):
        saddle(b, "corrugated", -hx + 1.4, hx - 1.4, -1.1, 1.1, ridge + 0.6, ridge + 1.2, 0.0, 0.1, RUSTED)
        ends(b, "corrugated", -hx + 1.6, hx - 1.6, -0.9, 0.9, ridge + 0.6, ridge + 1.15, RUSTED)
    # Awning with a cut valance on brackets.
    e = -hy - 0.5
    b.face("corrugated", [(-hx, e, 4.35), (hx, e, 4.35), (hx, y, 5.0), (-hx, y, 5.0)], RUSTED)
    b.face("plank", [(-hx, y, 4.92), (hx, y, 4.92), (hx, e, 4.27), (-hx, e, 4.27)], grey(0.5))
    for i in range(20):
        x = -hx + 2 * hx * i / 20
        b.box("timber", (x + 0.02, e - 0.05, 3.98 + 0.1 * (i % 2)), (x + 2 * hx / 20 - 0.02, e, 4.42), CREAM if i % 2 else TEALED)
    for x in (-hx + 0.3, -3.75, 0.0, 3.75, hx - 0.3):
        b.beam("metal", (x, y, 3.2), (x, e + 0.3, 4.3), 0.09, 0.12, IRON)
        b.beam("metal", (x, y, 4.75), (x, e + 0.1, 4.25), 0.09, 0.14, IRON)
    for x in (-3.75, 3.75):
        b.lamp(x, -hy + 0.4, 4.1, "glass", 0.35, 0.2)
    for i in range(3):
        b.box("cutstone", (-0.8, -hy - 0.9 + 0.3 * i, FOOT), (0.8, -hy - 0.6 + 0.3 * i, 0.26 * (i + 1)), grey(0.8), skip="z")
    crate(b, 1.9, -hy + 0.7, 0.42, 12, g0)
    crate(b, 2.8, -hy + 0.65, 0.34, -8, g0)
    crate(b, -5.6, -hy + 0.7, 0.45, 6, g0)
    for x in (-2.4, -1.7):
        lathe(b, "plank", x, -hy + 0.6, [(0.27, g0), (0.36, g0 + 0.45), (0.27, g0 + 0.9)], 10, (0.8, 0.62, 0.48))
    return b


def barrel(b, mat, x0, x1, half, z, rise, tint, n=10):
    """Round roof from x0 to x1."""
    pts = [(-half * math.cos(math.pi * i / n), z + rise * math.sin(math.pi * i / n)) for i in range(n + 1)]
    skin(b, mat, [(x0, pts), (x1, pts)], tint)
    return pts


def ty_works():
    """Engine works: a round iron roof, its whole front glass over two tall doors, a boiler on the crane inside."""
    b = Build("ty_works", 322)
    hx, hy, g0, top, rise = 7.0, 6.0, 0.25, 7.6, 4.6
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0, "cutstone", grey(0.7))
    front = [("gate", (1.0, 5.2, g0, 6.0), {"tint": (0.18, 0.34, 0.32)}), ("gate", (8.8, 13.0, g0, 6.0), {"tint": (0.18, 0.34, 0.32)}), ("door", (6.4, 7.6, g0, 2.7), {"tint": (0.50, 0.21, 0.14)}), ("win", (6.0, 8.0, 3.7, 6.0), {"cols": 3, "rows": 3})]
    side = [("arch", (o[0], o[1], 1.8, 6.2), {"cols": 3, "rows": 5}) for o in spaced(2 * hy, 3, 2.0, 0, 0)]
    storey(b, "brick", lo, hi, g0, top, front, side, [], side, SOOTY, 0.55)
    b.box("cutstone", (-hx - 0.12, -hy - 0.16, top - 0.1), (hx + 0.12, hy + 0.1, top + 0.22), grey(0.85))
    with b.at(0, 0, 0, 90):
        barrel(b, "corrugated", -hy - 0.35, hy, hx + 0.2, top + 0.2, rise, RUSTED)
        barrel(b, "metal", -hy - 0.4, -hy - 0.1, hx + 0.32, top + 0.2, rise + 0.12, BRONZED)
    y, n = -hy + 0.05, 12
    arc = [(hx * math.cos(math.pi * i / n), top + 0.2 + rise * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for (xa, za), (xb, zb) in zip(arc, arc[1:]):
        b.face("glass", [(0, y, top + 0.2), (xa, y, za), (xb, y, zb)], grey(b.rnd.uniform(0.75, 1.0)))
        b.beam("metal", (0, y - 0.05, top + 0.2), (xa, y - 0.05, za), 0.09, 0.09, IRON)
        m = 0.58
        b.beam("metal", (xa * m, y - 0.05, top + 0.2 + (za - top - 0.2) * m), (xb * m, y - 0.05, top + 0.2 + (zb - top - 0.2) * m), 0.09, 0.09, IRON)
        p = [(-xa, hy, za), (-xb, hy, zb), (0, hy, top + 0.2)]
        b.face("brick", p, SOOTY)
    gx = [(1.15 * math.cos(math.pi * i / 8), top + 0.2 + 1.15 * math.sin(math.pi * i / 8)) for i in range(9)]
    for (xa, za), (xb, zb) in zip(gx, gx[1:]):
        b.face("metal", [(0, y - 0.12, top + 0.2), (xa, y - 0.12, za), (xb, y - 0.12, zb)], BRASS)
    b.box("stucco", (-3.6, -hy - 0.3, top - 1.25), (3.6, -hy - 0.12, top - 0.2), NAVY)
    rnd, x = random.Random(11), -3.2
    while x < 2.8:
        k = rnd.choice((0.26, 0.4, 0.5))
        b.box("metal", (x, -hy - 0.36, top - 1.0), (x + k, -hy - 0.29, top - 0.45), BRASS, skip="Y")
        x += k + rnd.choice((0.13, 0.13, 0.4))
    for x in (-5.4, 5.4):
        b.bracket_lamp(x * 0.42, -hy, 3.3, 0.7)
    for x, z in ((-3.6, 17.0), (3.8, 14.5)):
        lathe(b, "brick", x, 3.6, [(0.95, top), (0.7, z), (0.9, z + 0.2), (0.9, z + 0.7), (0.66, z + 0.8)], 14, PLUM)
        b.cyl("metal", x, 3.6, z - 2.0, z - 1.8, 0.82, sides=14, tint=IRON)
    for s in (-1, 1):
        lathe(b, "metal", s * 1.5, 0.5, [(0.45, top + rise), (0.45, top + rise + 0.8), (0.75, top + rise + 0.85), (0.02, top + rise + 1.35)], 10, RUSTED)
    return b


def ty_signal():
    """Signal box: a glazed lever room over a brick base, stairs up the side, a semaphore on its roof."""
    b = Build("ty_signal", 323)
    hx, hy, g0, z1, z2, ridge = 3.4, 2.6, 0.3, 5.0, 7.9, 9.9
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0, "cutstone", grey(0.7))
    storey(b, "brick", lo, hi, g0, z1, [("arch", (0.8, 2.0, 1.4, 3.4), {"cols": 2, "rows": 3}), ("door", (2.9, 4.0, g0, 2.6), {"tint": TEALED}), ("arch", (4.8, 6.0, 1.4, 3.4), {"cols": 2, "rows": 3})], [("arch", (2.0, 3.2, 1.4, 3.4), {"cols": 2, "rows": 3})], [], [], PLUM, 0.6)
    e = 0.45
    b.box("timber", (-hx - e, -hy - e, z1), (hx + e, hy, z1 + 0.3), TIMBER)
    for s in (-1, 1):
        for x in (-hx + 0.2, 0, hx - 0.2):
            b.beam("timber", (x, -hy, z1 - 0.7), (x, -hy - e, z1), 0.14, 0.14, TIMBER)
    c = [(-hx - e + 0.05, -hy - e + 0.05), (hx + e - 0.05, -hy - e + 0.05), (hx + e - 0.05, hy), (-hx - e + 0.05, hy)]
    b.box("plank", (c[0][0], c[0][1], z1 + 0.3), (c[2][0], c[2][1], z1 + 1.15), CREAM, skip="zZ")
    b.box("glass", (c[0][0] + 0.03, c[0][1] + 0.03, z1 + 1.15), (c[2][0] - 0.03, c[2][1] - 0.03, z2 - 0.15), grey(0.95), skip="zZY")
    b.box("plank", (c[0][0], hy - 0.1, z1 + 1.15), (c[2][0], hy, z2), CREAM)
    for (p, q), n in zip(((c[0], c[1]), (c[1], c[2]), (c[0], c[3])), (8, 6, 6)):
        for i in range(n + 1):
            x, y = p[0] + (q[0] - p[0]) * i / n, p[1] + (q[1] - p[1]) * i / n
            b.beam("timber", (x, y, z1 + 1.1), (x, y, z2), 0.12 if i in (0, n) else 0.07, 0.12 if i in (0, n) else 0.07, CREAM)
        for z in (z1 + 1.15, z1 + 1.95, z2 - 0.1):
            b.beam("timber", (*p, z), (*q, z), 0.1, 0.12, CREAM)
    saddle(b, "slate", -hx - e, hx + e, -hy - e, hy, z2, ridge, 0.35, 0.45)
    ends(b, "plank", -hx - e, hx + e, -hy - e, hy, z2, ridge, CREAM)
    b.box("stucco", (-1.7, -hy - e - 0.12, z1 + 0.42), (1.7, -hy - e - 0.02, z1 + 1.0), NAVY)
    for i in range(7):
        b.box("metal", (-1.45 + i * 0.42, -hy - e - 0.17, z1 + 0.52), (-1.18 + i * 0.42, -hy - e - 0.11, z1 + 0.9), BRASS, skip="Y")
    chimney(b, 2.2, 1.4, z2, ridge + 1.2, 2, PLUM)
    arm(b, -2.4, 0.0, 9.2, 13.2, (0.72,))
    b.bracket_lamp(-0.9, -hy, 3.2, 0.5)
    for i in range(6):
        b.beam("metal", (hx - 0.4 + 0.1 * i, -hy - 0.12, 0.2), (hx - 0.4 + 0.1 * i, -hy - 0.12, z1), 0.03, 0.03, STEEL)
    return b


def arm(b, x, y, z0, z1, arms=(0.8,), up=True, tint=IRON):
    """Semaphore post along Z, its arms to -X facing -Y, spectacles and a lamp each."""
    b.beam("metal", (x, y, z0), (x, y, z1), 0.2, 0.2, tint)
    lathe(b, "metal", x, y, [(0.16, z1), (0.1, z1 + 0.2), (0.16, z1 + 0.35), (0.01, z1 + 0.75)], 8, BRASS)
    for i, k in enumerate(arms):
        z = z0 + (z1 - z0) * k
        a = 0.62 if (up and i == 0) else 0.0
        d = (-math.cos(a), math.sin(a))
        p = lambda r, o=0.0: (x + d[0] * r, y - 0.16 - o, z + d[1] * r)
        b.beam("metal", p(0.1), p(1.75), 0.05, 0.3, SIGNAL)
        b.beam("metal", p(1.25, 0.01), p(1.42, 0.01), 0.05, 0.31, CREAM)
        b.beam("metal", p(-0.45), p(0.1), 0.05, 0.4, IRON)
        for r, m in ((-0.2, "glass"), (-0.42, "aether")):
            q = p(r)
            b.tube(m, [(q[0], q[1] - 0.05, q[2]), (q[0], q[1] - 0.09, q[2])], 0.12, 8)


def ty_office():
    """Yardmaster's office: three brick floors, a clock on the corner turret, telegraph wires on the roof."""
    b = Build("ty_office", 324)
    hx, hy, g0, fh = 4.8, 4.8, 0.45, 3.3
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0, "cutstone", grey(0.75))
    top = g0 + 3 * fh
    for k in range(3):
        z0 = g0 + k * fh
        f = [("arch", (o[0], o[1], z0 + 0.95, z0 + 2.7), {"cols": 2, "rows": 3}) for o in spaced(2 * hx, 4, 1.15, 0, 0)]
        if k == 0:
            f[1:3] = [("gate", (3.55, 6.05, g0, 3.0), {"tint": TEALED})]
        s = [("arch", (o[0], o[1], z0 + 0.95, z0 + 2.7), {"cols": 2, "rows": 3}) for o in spaced(2 * hy, 3, 1.1, 0, 0)]
        storey(b, "brick", lo, hi, z0, z0 + fh, f, s, [], s, STOCK if k else SOOTY, 0.85 if k else 0.55)
        course(b, hx, -hy, hy, z0 + fh - 0.12, 0.2, 0.08)
    cornice(b, hx, -hy, top, 0.35)
    mansard(b, hx, -hy, hy, top + 0.1, wall_tint=STOCK)
    # Clock turret rising from the front.
    z = top + 0.1
    b.box("brick", (-1.4, -hy - 0.12, z), (1.4, -hy + 2.6, z + 4.4), STOCK, skip="z")
    b.box("cutstone", (-1.6, -hy - 0.3, z + 4.4), (1.6, -hy + 2.8, z + 4.7), grey(0.9))
    clock(b, 0, -hy - 0.12, z + 2.7, 0.95)
    p = [(-1.5, -hy - 0.2, z + 4.7), (1.5, -hy - 0.2, z + 4.7), (1.5, -hy + 2.7, z + 4.7), (-1.5, -hy + 2.7, z + 4.7)]
    tip = (0, -hy + 1.25, z + 7.6)
    for i in range(4):
        b.face("slate", [p[i], p[(i + 1) % 4], tip], grey(0.95))
    lathe(b, "aether", 0, -hy + 1.25, [(0.05, z + 7.5), (0.22, z + 7.8), (0.02, z + 8.4)], 6)
    b.box("corrugated", (-1.9, -hy - 1.3, 3.5), (1.9, -hy, 3.62), RUSTED)
    for s in (-1, 1):
        b.beam("metal", (s * 1.7, -hy, 2.7), (s * 1.7, -hy - 1.15, 3.48), 0.07, 0.1, IRON)
        b.bracket_lamp(s * 2.3, -hy, 3.0, 0.5)
        for zz in (z + 4.2, z + 4.9):
            b.beam("timber", (s * 3.2 - 0.8, 1.5, zz), (s * 3.2 + 0.8, 1.5, zz), 0.1, 0.1, TIMBER)
            for d in (-0.7, 0.7):
                b.cyl("stucco", s * 3.2 + d, 1.5, zz + 0.05, zz + 0.22, 0.06, sides=6, tint=TEAL)
        b.beam("timber", (s * 3.2, 1.5, z + 1.0), (s * 3.2, 1.5, z + 5.3), 0.14, 0.14, TIMBER)
    return b


def ty_coaling():
    """Coaling tower: a timber bunker on iron legs over the wall, chutes hanging toward the track, a skip hoist up its side."""
    b = Build("ty_coaling", 325)
    hx, hy, z0, z1 = 4.0, 3.6, 7.4, 14.0
    b.box("cutstone", (-hx - 0.3, -hy - 0.1, FOOT), (hx + 0.3, hy + 0.3, 0.5), grey(0.65), skip="z")
    b.box("brick", (-hx + 0.5, -hy + 1.6, 0.5), (hx - 0.5, hy, z0 - 1.0), SOOTY, skip="z")
    b.box("glass", (-2.4, -hy + 1.52, 2.0), (-1.0, -hy + 1.6, 3.6), grey(0.9), skip="Y")
    b.box("plank", (0.4, -hy + 1.5, 0.5), (2.2, -hy + 1.6, 3.0), TEALED, skip="Y")
    for x in (-hx, -hx / 3, hx / 3, hx):
        for y in (-hy + 0.2, hy - 0.2):
            b.beam("metal", (x, y, 0.4), (x, y, z0), 0.34, 0.34, RUSTED)
    for i, (xa, xb) in enumerate(((-hx, -hx / 3), (hx, hx / 3))):
        for p, q in ((0.6, z0 - 0.2), (z0 - 0.2, 0.6)):
            b.beam("metal", (xa, -hy + 0.2, p), (xb, -hy + 0.2, q), 0.1, 0.14, RUSTED)
    b.girder((-hx - 0.2, -hy + 0.2, z0), (hx + 0.2, -hy + 0.2, z0), 0.5, RUSTED)
    # Bunker, its foot drawn in.
    t = (0.52, 0.46, 0.42)
    lower = [(-2.6, -2.2, z0 - 0.9), (2.6, -2.2, z0 - 0.9), (2.6, 2.2, z0 - 0.9), (-2.6, 2.2, z0 - 0.9)]
    upper = [(-hx, -hy, z0 + 0.6), (hx, -hy, z0 + 0.6), (hx, hy, z0 + 0.6), (-hx, hy, z0 + 0.6)]
    for i in range(4):
        j = (i + 1) % 4
        b.face("rustplate", [lower[i], lower[j], upper[j], upper[i]], grey(0.8))
    b.box("plank", (-hx, -hy, z0 + 0.6), (hx, hy, z1), t, skip="zZ")
    for z in (z0 + 0.6, z0 + 2.6, z0 + 4.6, z1 - 0.15):
        for y in (-hy - 0.05, hy + 0.05):
            b.beam("metal", (-hx - 0.1, y, z), (hx + 0.1, y, z), 0.14, 0.24, IRON)
        for x in (-hx - 0.05, hx + 0.05):
            b.beam("metal", (x, -hy - 0.1, z), (x, hy + 0.1, z), 0.14, 0.24, IRON)
    b.box("stucco", (-hx + 0.6, -hy - 0.08, z0 + 3.0), (hx - 0.6, -hy, z0 + 4.2), CREAM, skip="Y")
    for i, k in enumerate((0.5, 0.36, 0.5, 0.5, 0.3, 0.5, 0.42)):
        b.box("metal", (-2.9 + i * 0.85, -hy - 0.12, z0 + 3.25), (-2.9 + i * 0.85 + k, -hy - 0.07, z0 + 3.95), IRON, skip="Y")
    saddle(b, "corrugated", -hx, hx, -hy, hy, z1, z1 + 2.0, 0.3, 0.3, RUSTED)
    ends(b, "corrugated", -hx, hx, -hy, hy, z1, z1 + 2.0, RUSTED)
    for x in (-2.0, 2.0):                   # chutes
        b.box("metal", (x - 0.5, -hy - 0.25, z0 + 0.2), (x + 0.5, -hy + 0.4, z0 + 1.1), IRON)
        b.beam("rustplate", (x, -hy - 0.1, z0 + 0.4), (x, -hy - 1.25, z0 - 1.6), 0.8, 0.3, grey(0.9))
        b.tube("metal", [(x, -hy - 1.1, z0 - 1.3), (x, -hy - 0.15, z0 + 2.2)], 0.03, 5, IRON)
    with b.at(hx + 0.9, 0.6, 0):
        for s in (-1, 1):
            b.beam("metal", (0, s * 0.7, 0.2), (0, s * 0.7, z1 + 2.6), 0.2, 0.2, RUSTED)
        for k in range(8):
            z = 0.6 + k * 2.0
            b.beam("metal", (0, -0.7, z), (0, 0.7, z + 2.0), 0.08, 0.1, RUSTED)
        b.box("rustplate", (-0.6, -0.65, 9.4), (0.6, 0.65, 10.6), grey(0.9), skip="Z")
        b.ring("metal", (0, 0, z1 + 2.4), (1, 0, 0), 0.6, 0.14, 14, IRON)
        b.box("corrugated", (-0.9, -1.0, z1 + 3.2), (0.9, 1.0, z1 + 3.3), RUSTED)
        for s in (-1, 1):
            b.beam("metal", (0, s * 0.7, z1 + 2.4), (0, s * 0.7, z1 + 3.2), 0.14, 0.14, RUSTED)
    b.lamp(0, -hy - 0.4, z0 - 0.3, "glass", 0.4, 0.22)
    b.light("flood", 0, -hy - 1.6, z0 - 1.2, 16)
    return b


def ty_watertower():
    """Water tower on a lattice of iron legs, its filling arm out to one side."""
    b = Build("ty_watertower", 326)
    r, z0, z1 = 2.6, 6.8, 11.0
    legs = [(math.cos(math.tau * (i + 0.5) / 6), math.sin(math.tau * (i + 0.5) / 6)) for i in range(6)]
    for i, (x, y) in enumerate(legs):
        u, v = legs[(i + 1) % 6]
        b.box("cutstone", (x * 2.7 - 0.35, y * 2.7 - 0.35, -0.6), (x * 2.7 + 0.35, y * 2.7 + 0.35, 0.35), grey(0.8), skip="z")
        b.beam("metal", (x * 2.7, y * 2.7, 0.3), (x * 2.2, y * 2.2, z0), 0.24, 0.24, RUSTED)
        for a, c in ((0.6, 3.4), (3.6, z0 - 0.2)):
            ka, kc = 2.7 - 0.5 * a / z0, 2.7 - 0.5 * c / z0
            b.beam("metal", (x * ka, y * ka, a), (u * kc, v * kc, c), 0.07, 0.09, RUSTED)
            b.beam("metal", (u * ka, v * ka, a), (x * kc, y * kc, c), 0.07, 0.09, RUSTED)
        b.beam("metal", (x * 2.45, y * 2.45, 3.5), (u * 2.45, v * 2.45, 3.5), 0.12, 0.14, RUSTED)
    b.cyl("timber", 0, 0, z0 - 0.05, z0 + 0.2, r + 0.55, sides=18, tint=TIMBER)
    b.cyl("plank", 0, 0, z0 + 0.2, z1, r, r * 0.95, 18, (0.66, 0.48, 0.36), cap=False)
    for z in (z0 + 0.5, z0 + 1.4, z0 + 2.4, z0 + 3.5):
        b.cyl("metal", 0, 0, z, z + 0.13, r + 0.05, sides=18, tint=IRON, cap=False)
    lathe(b, "corrugated", 0, 0, [(r + 0.25, z1 - 0.05), (0.3, z1 + 1.5), (0.01, z1 + 1.55)], 18, RUSTED)
    lathe(b, "aether", 0, 0, [(0.08, z1 + 1.5), (0.24, z1 + 1.8), (0.02, z1 + 2.4)], 6)
    b.tube("metal", [(0, 0, -0.2), (0, 0, z0)], 0.32, 10, COPPER)
    b.flanges((0, 0, 0.6), (0, 0, z0 - 0.4), 0.32, 4)
    b.tube("metal", [(0, -1.4, z0 + 0.0), (0, -2.9, z0 - 0.3), (0, -4.0, z0 - 1.1)], 0.17, 8, COPPER)
    b.tube("hide", [(0, -4.0, z0 - 1.1), (0, -4.1, z0 - 2.4)], [0.17, 0.2], 8, grey(0.7))
    b.ladder((-r - 0.2, 0, 0.2), (-r - 0.2, 0, z1), 0.45, IRON)
    return b


# ---------------------------------------------------------------- signals and yard clutter

def ty_gantry():
    """Signal gantry astride the main line (the line runs along X): lattice legs, a walkway, three posts."""
    b = Build("ty_gantry", 331)
    z = 6.3
    for s in (-1, 1):
        y = s * GANTRY_LEG
        b.box("cutstone", (-0.75, y - 0.45, -0.6), (0.75, y + 0.45, 0.4), grey(0.8), skip="z")
        for x in (-0.5, 0.5):
            b.beam("metal", (x, y, 0.3), (x, y, z + 1.0), 0.18, 0.18, RUSTED)
        for k in range(6):
            a, c = (-0.5, 0.5)[::1 if k % 2 else -1]
            b.beam("metal", (a, y, 0.4 + k), (c, y, 1.4 + k), 0.07, 0.09, RUSTED)
        b.ladder((0.62, y + s * 0.05, 0.4), (0.62, y + s * 0.05, z + 1.0), 0.4, IRON)
        for x in (-0.5, 0.5):
            b.beam("metal", (x, y, z - 1.3), (x, y - s * 1.4, z), 0.1, 0.12, RUSTED)
        b.lamp(0, y - s * 2.0, z - 0.1, "glass", 0.35, 0.22)
    n = 14
    for x in (-0.5, 0.5):
        for h in (z, z + 1.0):
            b.beam("metal", (x, -GANTRY_LEG, h), (x, GANTRY_LEG, h), 0.13, 0.16, RUSTED)
        for i in range(n):
            ya, yb = -GANTRY_LEG + 2 * GANTRY_LEG * i / n, -GANTRY_LEG + 2 * GANTRY_LEG * (i + 1) / n
            p, q = (z, z + 1.0) if i % 2 else (z + 1.0, z)
            b.beam("metal", (x, ya, p), (x, yb, q), 0.06, 0.08, RUSTED)
    b.box("plank", (-0.5, -GANTRY_LEG, z + 0.06), (0.5, GANTRY_LEG, z + 0.12), TIMBER, along=(1, 0, 0))
    for s in (-1, 0, 1):
        with b.at(0.0, s * LANES, 0, 90):
            arm(b, 0.0, -0.5, z + 1.0, z + 3.6, (0.82, 0.42), up=s != 0)
            b.lamp(0.0, -0.65, z, "aether" if s == 0 else "glass", 0.3, 0.2)
    b.light("flood", 0, 0, z - 0.6, 22)
    return b


def ty_buffer():
    """End of the line: rails bent up to a timber beam, red lamp on top. The line comes from -X."""
    b = Build("ty_buffer", 332)
    for s in (-1, 1):
        y = s * 0.76
        b.tube("metal", [(-1.6, y, 0.1), (-0.5, y, 0.35), (0.25, y, 1.0), (0.35, y, 1.45)], 0.09, 6, RUSTED)
        b.beam("metal", (0.35, y, 1.2), (1.3, y, 0.0), 0.12, 0.14, RUSTED)
        b.tube("metal", [(0.1, s * 0.9, 1.15), (-0.35, s * 0.9, 1.15)], 0.1, 8, STEEL)
        b.tube("metal", [(-0.32, s * 0.9, 1.15), (-0.42, s * 0.9, 1.15)], 0.26, 12, STEEL)
    b.box("timber", (0.08, -1.5, 0.85), (0.42, 1.5, 1.45), SIGNAL)
    for y in (-1.1, -0.35, 0.4, 1.15):
        b.box("stucco", (0.05, y - 0.16, 0.86), (0.09, y + 0.16, 1.44), CREAM, skip="X")
    b.box("timber", (0.5, -1.2, -0.2), (1.1, 1.2, 0.3), TIMBER, skip="z")
    b.lamp(0.25, 0, 1.85, "glass", 0.05, 0.16)
    b.box("metal", (0.15, -0.08, 1.4), (0.35, 0.08, 1.6), IRON)
    return b


def ty_post():
    """A lone semaphore with its ladder and balance weight."""
    b = Build("ty_post", 333)
    b.box("cutstone", (-0.35, -0.35, -0.5), (0.35, 0.35, 0.3), grey(0.8), skip="z")
    arm(b, 0, 0, 0.2, 4.6, (0.86, 0.6), tint=grey(0.75))
    b.ladder((0, 0.55, 0.2), (0, 0.16, 4.4), 0.36, IRON)
    b.beam("metal", (0.1, -0.14, 1.0), (0.75, -0.14, 0.85), 0.05, 0.08, IRON)
    b.cyl("metal", 0.7, -0.14, 0.7, 1.0, 0.16, sides=8, tint=IRON)
    b.beam("metal", (0.12, -0.14, 0.9), (0.12, -0.14, 4.3), 0.03, 0.03, STEEL)
    return b


def ty_switch():
    """Points levers in their frame, with a lamp."""
    b = Build("ty_switch", 334)
    b.box("timber", (-0.9, -0.45, -0.1), (0.9, 0.45, 0.14), TIMBER)
    b.box("metal", (-0.75, -0.25, 0.14), (0.75, 0.25, 0.42), IRON)
    for i, (x, t) in enumerate(((-0.5, SIGNAL), (0.0, TEAL), (0.5, OCHRE))):
        d = -0.35 if i == 1 else 0.3
        b.beam("metal", (x, 0, 0.35), (x, d, 1.35), 0.06, 0.08, STEEL)
        b.beam("metal", (x, d * 0.7, 1.05), (x, d * 1.1, 1.45), 0.08, 0.1, t)
    b.beam("metal", (0.95, 0, 0.0), (0.95, 0, 1.5), 0.09, 0.09, IRON)
    b.lamp(0.95, 0, 1.85, "glass", 0.05, 0.15)
    return b


def ty_wheels():
    """Wheelsets waiting on a length of rail."""
    b = Build("ty_wheels", 335)
    track(b, -2.4, 2.4, 1.2, -0.2)
    for x, r in ((-1.55, 0.46), (-0.5, 0.46), (0.95, 0.82)):
        with b.at(x, 0, -0.2):
            for s in (-1, 1):
                wheel(b, 0, s, r)
            b.tube("metal", [(0, -0.8, RAIL + r), (0, 0.8, RAIL + r)], 0.09, 8, STEEL)
    return b


STOCK_TY = {f.__name__: f for f in (ty_loco, ty_box, ty_hopper, ty_tank, ty_flat, ty_table, ty_fan, ty_gantry)}
TOWN_TY = {f.__name__: f for f in (ty_buffer, ty_post, ty_switch, ty_wheels)}
YARD = {f.__name__: f for f in (ty_roundhouse, ty_goods, ty_works, ty_signal, ty_office, ty_coaling, ty_watertower)} | STOCK_TY | TOWN_TY

if __name__ == "__main__":
    export(YARD, lambda name: "town" if name in TOWN_TY else "rail" if name in STOCK_TY else "buildings")
