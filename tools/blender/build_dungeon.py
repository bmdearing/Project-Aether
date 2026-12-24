"""Furniture and fittings of the dungeon maps: Cellblock, Foundry Pit, Mine, Undercroft. Original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_dungeon.py -- [name ...]
Writes assets/models/doodads/props/<name>.glb. Built from building_kit.py and prop_kit.py; the back is at +Y, against
the wall, the front faces -Y, z 0 is the floor. Real sizes: the wrapper scenes of the lights undo RoomDresser's scale.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from prop_kit import *  # noqa: E402,F403

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "doodads", "props")
OAK, PALE, SOOT = (0.92, 0.72, 0.54), (1.0, 0.92, 0.78), (0.34, 0.33, 0.34)
PAPER = (1.0, 0.93, 0.78)
LEATHER = ((0.95, 0.27, 0.2), (0.34, 0.56, 0.4), (0.36, 0.42, 0.72), (0.95, 0.66, 0.34), (0.6, 0.36, 0.26), (1.0, 0.86, 0.58))


GAIN = {"rust": 1.7, "rustplate": 1.7, "sack": 1.7, "metal": 1.25, "hide": 1.2, "bark": 1.2}


class Build(Build):  # noqa: F405
    """Paler paint than out of doors: these stand in lamplight."""

    def face(self, mat, pts, tint=WHITE, *a, **k):
        g = GAIN.get(mat, 1.0)
        lift = lambda c: tuple(min(v * g, 1.0) for v in c)
        super().face(mat, pts, [lift(c) for c in tint] if isinstance(tint, list) else lift(tint), *a, **k)


# ---------------------------------------------------------------- parts

def chain(b, pts, size=0.05, tint=SOOT):
    """Links along a path."""
    pts = [Vector(p) for p in pts]
    step, k, left = size * 1.55, 0, 0.0
    for p, q in zip(pts, pts[1:]):
        d = q - p
        n = d.normalized()
        side = n.orthogonal().normalized()
        t = left
        while t < d.length:
            b.ring("metal", p + n * t, side if k % 2 else n.cross(side), size, size * 0.42, 6, b.tone(tint, 0.15))
            t += step
            k += 1
        left = t - d.length


def sag(a, c, drop, n=7):
    a, c = Vector(a), Vector(c)
    return [a.lerp(c, i / n) - UP * drop * math.sin(math.pi * i / n) for i in range(n + 1)]


def cuff(b, p, axis=(0, 1, 0), r=0.075):
    b.ring("metal", p, axis, r, 0.02, 8, IRON)
    b.ring("metal", Vector(p) + Vector(axis).normalized() * 0.02, axis, r + 0.008, 0.016, 8, SOOT)


def slab(b, mat, outline, y0, y1, tint=WHITE):
    """An XZ outline (counter-clockwise from the front) pushed from y0 back to y1."""
    b.face(mat, [(x, y0, z) for x, z in outline], tint)
    b.face(mat, [(x, y1, z) for x, z in reversed(outline)], tint)
    for (x0, z0), (x1, z1) in zip(outline, outline[1:] + outline[:1]):
        b.face(mat, [(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)], tint)


def rivet_row(b, a, c, n, r=0.018, out=(0, -1, 0), tint=IRON):
    a, c, o = Vector(a), Vector(c), Vector(out)
    for i in range(n):
        p = a.lerp(c, i / max(n - 1, 1))
        b.tube("metal", [p, p + o * r * 0.7], [r, r * 0.5], 5, tint)


def book(b, lo, hi, tint, skip="Yz"):
    b.box("hide", lo, hi, tint, skip=skip, spread=0.25)


def flat_book(b, x, y, z, turn, w=0.24, d=0.32, h=0.06):
    c = b.rnd.choice(LEATHER)
    with b.at(x, y, z, turn):
        b.box("hide", (-w / 2, -d / 2, 0), (w / 2, d / 2, 0.012), c)
        b.box("stucco", (-w / 2 + 0.012, -d / 2 + 0.012, 0.012), (w / 2 - 0.012, d / 2 - 0.012, h - 0.012), PALE, skip="zZ")
        b.box("hide", (-w / 2, -d / 2, h - 0.012), (w / 2, d / 2, h), c)
        b.box("hide", (-w / 2 - 0.01, -d / 2, 0), (-w / 2 + 0.006, d / 2, h), c)


def open_book(b, x, y, z, turn, s=1.0):
    with b.at(x, y, z, turn):
        b.box("hide", (-0.27 * s, -0.19 * s, 0), (0.27 * s, 0.19 * s, 0.014), LEATHER[0])
        for k in (-1, 1):
            p = [(0, 0.03), (k * 0.09, 0.062), (k * 0.25, 0.03)]
            for (x0, z0), (x1, z1) in zip(p, p[1:]):
                q = [(x0 * s, -0.17 * s, z0 * s), (x1 * s, -0.17 * s, z1 * s), (x1 * s, 0.17 * s, z1 * s), (x0 * s, 0.17 * s, z0 * s)]
                b.face("stucco", q if k > 0 else q[::-1], PAPER)


def candle(b, x, y, z, h=0.16, r=0.028):
    b.cyl("stucco", x, y, z, z + h, r, r * 0.9, 7, PAPER)
    b.tube("glass", [(x, y, z + h), (x, y, z + h + 0.03), (x, y, z + h + 0.075)], [0.006, 0.015, 0.002], 6)


def shelf_of_books(b, x0, x1, y0, y1, z, room, full=0.9):
    x = x0 + 0.01
    while x < x1 - 0.05:
        if b.rnd.random() > full:
            x += b.rnd.uniform(0.08, 0.3)
            continue
        if b.rnd.random() < 0.08 and x < x1 - 0.32:
            for i in range(b.rnd.randint(2, 3)):
                flat_book(b, x + 0.14, y0 + 0.17, z + i * 0.062, 90 + b.rnd.uniform(-9, 9), 0.2, 0.27)
            x += 0.31
            continue
        w, h = b.rnd.uniform(0.045, 0.1), room * b.rnd.uniform(0.62, 0.92)
        w = min(w, x1 - x)
        book(b, (x, y0 + b.rnd.uniform(0.02, 0.07), z), (x + w - 0.004, y1, z + h), b.rnd.choice(LEATHER))
        x += w


def case(b, x0, x1, shelves, top, y0=-0.2, y1=0.2, full=0.9):
    """One bay of shelves between two uprights."""
    for x in (x0, x1):
        b.box("timber", (x - 0.035, y0 - 0.015, 0), (x + 0.035, y1, top), OAK)
    b.face("plank", [(x0, y1 - 0.02, 0), (x1, y1 - 0.02, 0), (x1, y1 - 0.02, top), (x0, y1 - 0.02, top)], (0.32, 0.25, 0.2))
    foot = 0.12
    step = (top - foot) / shelves
    for i in range(shelves + 1):
        z = foot + step * i
        b.box("timber", (x0 + 0.035, y0, z - 0.035), (x1 - 0.035, y1, z), OAK, skip="xXY")
        if i < shelves:
            shelf_of_books(b, x0 + 0.045, x1 - 0.045, y0 + 0.03, y1 - 0.03, z, step - 0.05, full)
    b.box("timber", (x0, y0 + 0.02, 0), (x1, y0 + 0.05, foot - 0.03), OAK, skip="Y")


def one_chair(b, x, y, turn, z=0.0):
    with b.at(x, y, z, turn):
        chair_parts(b)


def chair_parts(b):
    for s in (-1, 1):
        b.beam("timber", (s * 0.2, -0.2, 0), (s * 0.2, -0.2, 0.44), 0.05, 0.05, OAK)
        b.beam("timber", (s * 0.2, 0.2, 0), (s * 0.2, 0.26, 1.12), 0.05, 0.05, OAK)
        b.beam("timber", (s * 0.2, -0.2, 0.18), (s * 0.2, 0.21, 0.18), 0.03, 0.03, OAK)
    b.box("plank", (-0.24, -0.25, 0.43), (0.24, 0.23, 0.475), OAK)
    b.box("hide", (-0.2, -0.21, 0.475), (0.2, 0.17, 0.5), LEATHER[0], skip="z")
    for z0, z1 in ((0.62, 0.72), (0.84, 1.08)):
        b.beam("timber", (-0.21, 0.225 + (z0 - 0.4) * 0.05, (z0 + z1) / 2), (0.21, 0.225 + (z0 - 0.4) * 0.05, (z0 + z1) / 2), 0.03, z1 - z0, OAK)
    rivet_row(b, (-0.17, -0.25, 0.455), (0.17, -0.25, 0.455), 5, 0.012, tint=BRASS)


def table_parts(b, half=1.2, deep=0.52, h=0.78):
    n = 5
    for i in range(n):
        y = -deep + 2 * deep * i / n
        b.box("plank", (-half + b.rnd.uniform(0, 0.03), y + 0.004, h - 0.07), (half - b.rnd.uniform(0, 0.03), y + 2 * deep / n - 0.004, h), OAK, along=(1, 0, 0))
    for s in (-1, 1):
        x = s * (half - 0.28)
        b.beam("timber", (x, -deep + 0.1, h - 0.12), (x, deep - 0.1, h - 0.12), 0.1, 0.1, OAK)
        for k in (-1, 1):
            b.beam("timber", (x, k * (deep - 0.16), h - 0.1), (x, k * (deep - 0.05), 0), 0.1, 0.1, OAK)
        b.beam("timber", (x, -deep + 0.1, 0.2), (x, deep - 0.1, 0.2), 0.07, 0.07, OAK)
        for k in (-1, 1):
            b.box("metal", (s * half - 0.06, k * (deep - 0.05) - 0.05, h - 0.08), (s * half + 0.006, k * (deep - 0.05) + 0.05, h + 0.006), IRON)
    b.beam("timber", (-half + 0.28, 0, 0.2), (half - 0.28, 0, 0.2), 0.07, 0.07, OAK)


def lantern(b, x, y, z, s=1.0, mat="glass"):
    """A square oil lantern hanging from z."""
    b.ring("metal", (x, y, z - 0.05 * s), (0, 1, 0), 0.06 * s, 0.012, 8, IRON)
    b.cyl("metal", x, y, z - 0.2 * s, z - 0.1 * s, 0.13 * s, 0.035 * s, 6, IRON)
    b.cyl(mat, x, y, z - 0.46 * s, z - 0.2 * s, 0.075 * s, sides=6)
    for i in range(6):
        a = math.tau * i / 6
        c, d = math.cos(a) * 0.105 * s, math.sin(a) * 0.105 * s
        b.beam("metal", (x + c, y + d, z - 0.47 * s), (x + c, y + d, z - 0.19 * s), 0.014, 0.014, IRON)
    b.cyl("metal", x, y, z - 0.53 * s, z - 0.46 * s, 0.13 * s, 0.12 * s, 6, IRON)


# ---------------------------------------------------------------- cellblock

def dg_bench():
    b = Build("dg_bench", 401)
    for y in (-0.2, 0.01):
        b.box("plank", (-1.12, y, 0.41), (1.12, y + 0.2, 0.48), OAK, along=(1, 0, 0))
    for x in (-0.82, 0.82):
        b.box("cutstone", (x - 0.13, -0.17, 0), (x + 0.13, 0.18, 0.41), (0.62, 0.6, 0.57))
        b.box("metal", (x - 0.03, -0.215, 0.4), (x + 0.03, 0.22, 0.495), SOOT)
    b.ring("metal", (0.45, -0.21, 0.4), (0, 1, 0), 0.05, 0.014, 8, IRON)
    chain(b, [(0.45, -0.22, 0.35), (0.47, -0.24, 0.05), (0.62, -0.42, 0.03), (0.4, -0.5, 0.03)], 0.034)
    cuff(b, (0.33, -0.5, 0.03), (0, 0, 1))
    return b


def dg_bunk():
    """Two iron cots, one over the other; a blanket slides off the top one."""
    b = Build("dg_bunk", 402)
    w, d = 1.0, 0.42
    for x in (-w, w):
        for y in (-d, d):
            b.cyl("rust", x, y, 0, 1.82, 0.032, sides=7, tint=(0.62, 0.6, 0.6))
            b.cyl("metal", x, y, 1.82, 1.87, 0.045, 0.02, 7, IRON)
            b.cyl("metal", x, y, 0, 0.03, 0.06, sides=7, tint=IRON)
        for z in (0.95, 1.7):
            b.beam("rust", (x, -d, z), (x, d, z), 0.03, 0.03)
    for z in (0.42, 1.32):
        for y in (-d, d):
            b.beam("rust", (-w, y, z), (w, y, z), 0.035, 0.06)
        for i in range(7):
            x = -w + 0.14 + i * 0.285
            b.beam("rust", (x, -d, z), (x, d, z), 0.05, 0.012)
        # a thin mattress, hollowed by whoever lay on it
        nx, ny = 8, 3
        t = b.tone((0.5, 0.44, 0.35), 0.1)

        def top(i, j):
            u, v = i / nx * 2 - 1, j / ny * 2 - 1
            return (u * (w - 0.05), v * (d - 0.03), z + 0.15 - 0.05 * (1 - u * u) * (1 - v * v) + math.sin(i * 2.3 + j) * 0.008)
        for i in range(nx):
            for j in range(ny):
                b.face("sack", [top(i, j), top(i + 1, j), top(i + 1, j + 1), top(i, j + 1)], t, smooth=True)
            for y, k in ((0, 1), (ny, -1)):
                p, q = top(i, y), top(i + 1, y)
                f = [(p[0], p[1], z + 0.02), (q[0], q[1], z + 0.02), q, p]
                b.face("sack", f if k > 0 else f[::-1], t)
        for i, k in ((0, 1), (nx, -1)):
            f = [(top(i, ny)[0], d - 0.03, z + 0.02), (top(i, 0)[0], -d + 0.03, z + 0.02)] + [top(i, j) for j in range(ny + 1)]
            b.face("sack", f if k > 0 else f[::-1], t)
    fold = [(d * 0.6, 1.49), (-d + 0.02, 1.49), (-d - 0.05, 1.42), (-d - 0.055, 1.1), (-d - 0.03, 0.86)]
    for (y0, z0), (y1, z1) in zip(fold, fold[1:]):
        for i in range(4):
            x0, x1 = 0.05 + i * 0.17, 0.05 + (i + 1) * 0.17
            u, v = (0.02 * ((i + k) % 2) for k in (0, 1))
            b.face("sack", [(x0, y1 - u, z1), (x1, y1 - v, z1), (x1, y0 - v, z0), (x0, y0 - u, z0)], (0.36, 0.33, 0.36))
            b.face("sack", [(x0, y0 - u, z0), (x1, y0 - v, z0), (x1, y1 - v, z1), (x0, y1 - u, z1)], (0.25, 0.23, 0.25))
    return b


def dg_gibbet():
    """An iron cage hung from a gallows arm."""
    b = Build("dg_gibbet", 403)
    b.box("timber", (-0.11, 0.6, 0), (0.11, 0.82, 3.05), OAK)
    b.box("timber", (-0.45, 0.62, 0), (0.45, 0.8, 0.14), OAK)
    b.box("timber", (-0.09, 0.0, 0), (0.09, 0.9, 0.14), OAK)
    for s in (-1, 1):
        b.beam("timber", (s * 0.4, 0.71, 0.1), (0, 0.71, 0.75), 0.09, 0.09, OAK)
    b.beam("timber", (0, 0.9, 2.95), (0, -0.55, 2.95), 0.15, 0.17, OAK)
    b.beam("timber", (0, 0.68, 2.2), (0, 0.05, 2.88), 0.1, 0.1, OAK)
    for z in (0.5, 2.6):
        b.box("metal", (-0.125, 0.585, z), (0.125, 0.835, z + 0.07), SOOT)
    y = -0.35
    b.ring("metal", (0, y, 2.84), (1, 0, 0), 0.06, 0.02, 8, IRON)
    chain(b, [(0, y, 2.78), (0, y, 2.5)], 0.05)
    lo, hi, r = 0.42, 2.08, 0.4
    for z, k in ((lo, 1.0), (lo + 0.75, 1.0), (hi, 0.86)):
        b.ring("rust", (0, y, z), (0, 0, 1), r * k + 0.02, 0.035, 14)
    b.cyl("rust", 0, y, lo - 0.03, lo, r, sides=14, tint=(0.6, 0.55, 0.5))
    for i in range(10):
        a = math.tau * (i + 0.5) / 10
        c, s = math.cos(a), math.sin(a)
        b.tube("rust", [(c * r, y + s * r, lo), (c * r, y + s * r, 1.4), (c * r * 0.86, y + s * r * 0.86, hi), (c * 0.05, y + s * 0.05, 2.42)], 0.017, 5, cap=False)
    b.cyl("metal", 0, y, 2.38, 2.48, 0.08, 0.05, 8, IRON)
    b.box("metal", (0.3, y - 0.3, 1.1), (0.38, y - 0.2, 1.26), SOOT)
    return b


def dg_casket():
    """A riveted iron coffin on end, its door ajar, spiked within; steam works the door."""
    b = Build("dg_casket", 404)
    shape = [(-0.27, 0.12), (0.27, 0.12), (0.46, 1.35), (0.34, 1.95), (0.16, 2.12), (-0.16, 2.12), (-0.34, 1.95), (-0.46, 1.35)]
    inner = [(x * 0.86, 0.12 + (z - 0.12) * 0.955 + 0.05) for x, z in shape]
    tint = (0.62, 0.62, 0.66)
    y0, y1 = -0.16, 0.34
    n = len(shape)
    for i in range(n):
        (x0, z0), (x1, z1), (u0, w0), (u1, w1) = shape[i], shape[(i + 1) % n], inner[i], inner[(i + 1) % n]
        b.face("rustplate", [(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)], tint)
        b.face("metal", [(x0, y0, z0), (x1, y0, z1), (u1, y0, w1), (u0, y0, w0)], IRON)
        b.face("rustplate", [(u0, y0, w0), (u1, y0, w1), (u1, y1 - 0.05, w1), (u0, y1 - 0.05, w0)], (0.25, 0.2, 0.18))
        rivet_row(b, (x0 * 0.93, y0, z0 + 0.02 if z0 < 1 else z0 - 0.02), (x1 * 0.93, y0, z1 - 0.02 if z1 > 1 else z1 + 0.02), max(2, round(math.hypot(x1 - x0, z1 - z0) / 0.17)), 0.016)
    b.face("rustplate", [(x, y1, z) for x, z in reversed(shape)], tint)
    b.face("rustplate", [(x, y1 - 0.05, z) for x, z in inner], (0.2, 0.15, 0.13))
    b.box("metal", (-0.5, -0.3, 0), (0.5, 0.42, 0.12), SOOT)
    # the door, hinged at its left edge
    b.stack.append(b.stack[-1] @ Matrix.Translation((-0.46, y0 - 0.02, 0)) @ Matrix.Rotation(math.radians(-68), 4, "Z") @ Matrix.Translation((0.46, 0, 0)))
    slab(b, "rustplate", shape, -0.07, 0.0, tint)
    for z, w in ((0.55, 0.32), (1.35, 0.45), (1.8, 0.36)):
        b.box("metal", (-w, -0.1, z - 0.04), (w, -0.07, z + 0.04), IRON)
        rivet_row(b, (-w + 0.05, -0.1, z), (w - 0.05, -0.1, z), 5)
    b.box("metal", (-0.15, -0.1, 1.62), (0.15, -0.065, 1.7), (0.05, 0.05, 0.05))
    for x, z in ((-0.12, 0.6), (0.12, 0.6), (-0.2, 0.95), (0, 0.95), (0.2, 0.95), (-0.24, 1.3), (0, 1.3), (0.24, 1.3), (-0.12, 1.6), (0.12, 1.6)):
        b.tube("metal", [(x, 0.0, z), (x, 0.16, z)], [0.022, 0.002], 5, STEEL)
    b.stack.pop()
    for z in (0.75, 1.55):
        b.cyl("metal", -0.46, y0 - 0.03, z, z + 0.16, 0.035, sides=7, tint=IRON)
    pipe(b, (0.6, 0.2, 0.0), (0.6, 0.2, 1.5), 0.04, BRASS, "metal", 8, flange=False)
    b.tube("metal", [(0.6, 0.2, 1.45), (0.6, 0.2, 1.56), (0.42, 0.2, 1.56)], 0.04, 8, BRASS)
    valve(b, 0.6, 0.13, 1.0, 0.13)
    return b


def dg_shackles():
    """A whipping post: iron-bound timber, chains and cuffs."""
    b = Build("dg_shackles", 405)
    b.box("cutstone", (-0.4, -0.4, 0), (0.4, 0.4, 0.18), (0.6, 0.58, 0.55))
    b.box("timber", (-0.15, -0.15, 0.18), (0.15, 0.15, 2.5), OAK)
    for z in (0.3, 1.25, 2.2):
        b.box("metal", (-0.17, -0.17, z), (0.17, 0.17, z + 0.09), SOOT)
        rivet_row(b, (-0.1, -0.17, z + 0.045), (0.1, -0.17, z + 0.045), 2)
    b.beam("timber", (-0.62, 0, 2.35), (0.62, 0, 2.35), 0.14, 0.14, OAK)
    for s in (-1, 1):
        b.box("metal", (s * 0.58 - 0.05, -0.085, 2.27), (s * 0.58 + 0.05, 0.085, 2.43), SOOT)
        b.ring("metal", (s * 0.52, -0.02, 2.24), (0, 1, 0), 0.05, 0.015, 8, IRON)
        end = 1.42 if s < 0 else 1.75
        chain(b, [(s * 0.52, -0.03, 2.18), (s * 0.5, -0.05, end)], 0.036)
        cuff(b, (s * 0.5, -0.05, end - 0.1), (0.3 * s, 1, 0.2))
    chain(b, sag((-0.16, -0.18, 1.28), (0.16, -0.18, 1.28), 0.35), 0.036)
    chain(b, [(0.1, -0.2, 0.3), (0.28, -0.35, 0.2), (0.52, -0.5, 0.03), (0.35, -0.66, 0.03)], 0.036)
    cuff(b, (0.27, -0.7, 0.03), (0, 0, 1), 0.09)
    return b


def dg_restraint():
    """An operating table: tilted on a geared trunnion, straps, a lamp on an arm."""
    b = Build("dg_restraint", 406)
    b.box("rustplate", (-0.55, -0.42, 0), (0.55, 0.42, 0.1), (0.6, 0.6, 0.62))
    for s in (-1, 1):
        slab(b, "rustplate", [(-0.3, 0.1), (0.3, 0.1), (0.1, 0.86), (-0.1, 0.86)], s * 0.33 - 0.03, s * 0.33 + 0.03, (0.7, 0.7, 0.72))
    b.tube("metal", [(0, -0.42, 0.8), (0, 0.42, 0.8)], 0.05, 10, IRON)
    with b.at(0, -0.4, 0.8):
        b.stack.append(b.stack[-1] @ Matrix.Rotation(math.radians(90), 4, "X"))
        gear(b, 0.24, 0.05, 16, 4, "metal", BRASS)
        b.stack.pop()
    b.stack.append(b.stack[-1] @ Matrix.Translation((0, 0, 0.86)) @ Matrix.Rotation(math.radians(-13), 4, "Y"))
    b.box("rustplate", (-1.05, -0.36, 0), (1.05, 0.36, 0.05), (0.72, 0.72, 0.75))
    b.box("hide", (-1.0, -0.31, 0.05), (0.62, 0.31, 0.12), (0.3, 0.14, 0.1))
    b.box("hide", (0.68, -0.17, 0.05), (1.0, 0.17, 0.17), (0.3, 0.14, 0.1))
    for x in (-0.72, -0.2, 0.35):
        b.box("hide", (x - 0.045, -0.37, 0.115), (x + 0.045, 0.37, 0.14), (0.42, 0.3, 0.2))
        b.box("metal", (x - 0.06, -0.12, 0.138), (x + 0.06, -0.02, 0.155), BRASS)
        for s in (-1, 1):
            b.box("hide", (x - 0.045, s * 0.37 - 0.012, -0.12), (x + 0.045, s * 0.37 + 0.012, 0.14), (0.42, 0.3, 0.2))
    for s in (-1, 1):
        b.box("metal", (0.8, s * 0.2 - 0.02, 0.05), (0.9, s * 0.2 + 0.02, 0.32), IRON)
    b.stack.pop()
    b.tube("metal", [(0.5, 0.38, 0.1), (0.5, 0.38, 1.75), (0.45, 0.2, 2.0), (0.25, 0.0, 2.02)], 0.028, 7, IRON)
    b.tube("metal", [(0.25, 0, 2.05), (0.25, 0, 1.98), (0.25, 0, 1.82)], [0.04, 0.1, 0.24], 12, IRON, cap=False)
    b.tube("metal", [(0.25, 0, 1.82), (0.25, 0, 1.97)], [0.235, 0.09], 12, STEEL, cap=False)
    b.cyl("glass", 0.25, 0, 1.84, 1.93, 0.07, 0.05, 8)
    return b


def dg_chain_pile():
    b = Build("dg_chain_pile", 407)
    for i, (r, z, n) in enumerate(((0.44, 0.04, 14), (0.33, 0.1, 11), (0.36, 0.16, 11), (0.2, 0.2, 7))):
        x, y = b.rnd.uniform(-0.07, 0.07), b.rnd.uniform(-0.07, 0.07)
        chain(b, [(x + math.cos(math.tau * k / n) * r * b.rnd.uniform(0.88, 1.1), y + math.sin(math.tau * k / n) * r, z + b.rnd.uniform(-0.02, 0.02)) for k in range(n + 1)], 0.062)
    chain(b, [(0.4, 0, 0.05), (0.66, -0.2, 0.04), (0.8, -0.08, 0.04), (1.0, -0.2, 0.05)], 0.062)
    pts = [(1.2, -0.25, 0.2 + math.sin(a) * 0.2) for a in (-1.45, -0.9, -0.3, 0.3, 0.9, 1.45)]
    b.tube("rust", pts, [0.03, 0.125, 0.19, 0.19, 0.125, 0.03], 12, (0.6, 0.6, 0.62))
    for x, y, a in ((-0.52, 0.3, (0.2, 0, 1)), (-0.3, -0.5, (1, 0.2, 1))):
        cuff(b, (x, y, 0.06), a, 0.1)
    return b


def dg_refuse():
    """What a prison sweeps into a corner: rotten straw, sacks, broken boards, a slop bucket."""
    b = Build("dg_refuse", 408)
    m = Mound(0.95, 0.8, 0.55, 5, 0.3, 1.7)
    m.skin(b, "hay", (0.42, 0.36, 0.26), 6, 16, 0.25)

    def board(b):
        k = b.rnd.uniform(0.35, 0.75)
        b.box("plank", (-k, -0.09, 0), (k, 0.09, 0.035), b.tone(OAK, 0.3), along=(1, 0, 0))
    lie(b, m, board, 13, 0.95, -0.02, 28)
    bag(b, (0.35, -0.3, m.z(0.35, -0.3) - 0.05), 30, 0.8, False, (0.6, 0.55, 0.48))
    bag(b, (-0.45, 0.2, m.z(-0.45, 0.2) - 0.05), 110, 0.8, False, (0.5, 0.45, 0.4))
    with b.at(-0.75, -0.62, 0.15, 25, 82):
        b.tube("plank", [(0, 0, -0.16), (0, 0, 0.18)], [0.13, 0.17], 10, (0.55, 0.48, 0.42), cap=False)
        b.tube("plank", [(0, 0, 0.18), (0, 0, -0.14)], [0.155, 0.12], 10, (0.3, 0.26, 0.22), cap=False)
        b.face("plank", [(math.cos(a) * 0.12, math.sin(a) * 0.12, -0.13) for a in (math.tau * i / 10 for i in range(10))], (0.25, 0.2, 0.18))
        b.face("plank", [(math.cos(a) * 0.13, math.sin(a) * 0.13, -0.16) for a in (-math.tau * i / 10 for i in range(10))], (0.5, 0.45, 0.4))
        for z in (-0.1, 0.12):
            b.ring("metal", (0, 0, z), (0, 0, 1), 0.172, 0.022, 10, IRON)
    for _ in range(14):
        p, _n = m.spot(b.rnd, 1.2)
        chunk(b, "cutstone", p, b.rnd.uniform(0.04, 0.1), (0.55, 0.53, 0.5), 0.6)
    return b


# ---------------------------------------------------------------- pipes

def _flange(b, p, d, r, tint=IRON):
    p, d = Vector(p), Vector(d).normalized()
    b.tube("metal", [p - d * 0.035, p + d * 0.035], r * 1.5, 10, tint)


def dg_pipes_a():
    """A riser manifold: three pipes up from the floor into a header, a wheel and a gauge."""
    b = Build("dg_pipes_a", 409)
    for x, r, t, top in ((-0.55, 0.1, (0.7, 0.66, 0.62), 1.75), (0.0, 0.13, (0.6, 0.56, 0.54), 1.75), (0.5, 0.08, COPPER, 1.75)):
        mat = "metal" if t == COPPER else "rust"
        b.tube(mat, [(x, 0, 0), (x, 0, top)], r, 10, t, cap=False)
        _flange(b, (x, 0, 0.04), UP, r)
        _flange(b, (x, 0, 0.62), UP, r)
    b.tube("rustplate", [(-0.95, 0, 1.75), (-0.88, 0, 1.75), (0.88, 0, 1.75), (0.95, 0, 1.75)], [0.1, 0.19, 0.19, 0.1], 12, (0.72, 0.68, 0.66))
    for x in (-0.85, 0.85):
        _flange(b, (x, 0, 1.75), (1, 0, 0), 0.15)
        b.beam("metal", (x * 0.9, 0.05, 0), (x * 0.9, 0.05, 1.6), 0.07, 0.07, SOOT)
    b.tube("metal", [(0.3, 0, 1.9), (0.3, 0, 2.3), (0.3, 0.12, 2.42), (0.3, 0.24, 2.42)], 0.07, 9, COPPER)
    b.tube("rust", [(-0.35, 0, 1.9), (-0.35, 0, 2.55), (-0.35, 0.1, 2.68), (-0.35, 0.24, 2.68)], 0.09, 9, (0.65, 0.6, 0.58))
    valve(b, 0.0, -0.17, 1.15, 0.24)
    b.gauge(0.5, -0.16, 1.32, 0.13)
    b.tube("metal", [(0.5, -0.04, 1.32), (0.5, -0.15, 1.32)], 0.02, 6, BRASS)
    return b


def dg_pipes_b():
    """A knee-high run with a pressure drum on saddles."""
    b = Build("dg_pipes_b", 410)
    for z, r, t in ((0.24, 0.12, (0.62, 0.58, 0.55)), (0.52, 0.07, COPPER)):
        b.tube("rust" if t != COPPER else "metal", [(-1.4, 0.12, z), (1.4, 0.12, z)], r, 10, t)
        for x in (-1.3, -0.2, 1.3):
            _flange(b, (x, 0.12, z), (1, 0, 0), r)
    b.tube("rustplate", [(-0.62, -0.05, 0.98), (-0.52, -0.05, 0.98), (0.52, -0.05, 0.98), (0.62, -0.05, 0.98)], [0.14, 0.31, 0.31, 0.14], 14, (0.7, 0.66, 0.62))
    for x in (-0.36, 0.36):
        b.box("metal", (x - 0.05, -0.27, 0), (x + 0.05, 0.27, 0.74), SOOT)
        b.ring("metal", (x, -0.05, 0.98), (1, 0, 0), 0.33, 0.05, 14, IRON)
    b.tube("metal", [(0.95, 0.12, 0.52), (0.95, 0.12, 0.98), (0.88, 0.05, 1.0), (0.58, -0.05, 1.0)], 0.05, 8, COPPER)
    b.tube("rust", [(-0.15, -0.05, 1.27), (-0.15, -0.05, 1.45), (-0.15, 0.05, 1.55), (-0.15, 0.27, 1.55)], 0.06, 8)
    valve(b, 0.95, -0.02, 0.75, 0.15)
    b.gauge(0.16, -0.38, 1.05, 0.12)
    return b


# ---------------------------------------------------------------- lights

def dg_cage_lamp():
    """Prison lamp: a caged bulb on an iron standard."""
    b = Build("dg_cage_lamp", 411)
    b.cyl("metal", 0, 0, 0, 0.07, 0.26, 0.23, 10, SOOT)
    b.cyl("metal", 0, 0, 0.07, 0.2, 0.12, 0.05, 10, SOOT)
    b.cyl("rust", 0, 0, 0.2, 1.68, 0.035, sides=8, tint=(0.5, 0.5, 0.52))
    for z in (0.75, 1.3):
        b.cyl("metal", 0, 0, z, z + 0.05, 0.055, sides=8, tint=IRON)
    b.cyl("metal", 0, 0, 1.66, 1.76, 0.06, 0.13, 10, IRON)
    b.tube("glass", [(0, 0, 1.76), (0, 0, 1.86), (0, 0, 1.98), (0, 0, 2.05)], [0.055, 0.095, 0.085, 0.02], 10)
    for i in range(6):
        a = math.tau * i / 6
        c, s = math.cos(a), math.sin(a)
        b.tube("metal", [(c * 0.125, s * 0.125, 1.75), (c * 0.14, s * 0.14, 1.9), (c * 0.11, s * 0.11, 2.05), (c * 0.03, s * 0.03, 2.13)], 0.009, 4, IRON, cap=False)
    b.ring("metal", (0, 0, 1.92), (0, 0, 1), 0.148, 0.016, 12, IRON)
    b.cyl("metal", 0, 0, 2.11, 2.17, 0.045, 0.015, 8, IRON)
    b.tube("hide", [(0.04, 0.03, 1.7), (0.07, 0.05, 1.2), (0.05, 0.04, 0.5), (0.16, 0.1, 0.06), (0.3, 0.2, 0.02)], 0.012, 5, (0.12, 0.1, 0.1))
    return b


def dg_brazier():
    """A basket of coals on three legs, hammered from scrap plate."""
    b = Build("dg_brazier", 412)
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        c, s = math.cos(a), math.sin(a)
        b.tube("rust", [(c * 0.5, s * 0.5, 0), (c * 0.3, s * 0.3, 0.45), (c * 0.38, s * 0.38, 1.0)], 0.035, 6, (0.55, 0.52, 0.52))
        b.cyl("metal", c * 0.5, s * 0.5, 0, 0.03, 0.07, sides=6, tint=SOOT)
    b.ring("metal", (0, 0, 0.42), (0, 0, 1), 0.33, 0.035, 12, SOOT)
    n = 12
    prof = [(0.12, 0.72), (0.4, 0.86), (0.54, 1.12), (0.57, 1.2)]
    ang = [(math.cos(math.tau * i / n), math.sin(math.tau * i / n)) for i in range(n)]
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        for (c0, s0), (c1, s1) in zip(ang, ang[1:] + ang[:1]):
            q = [(c0 * r0, s0 * r0, z0), (c1 * r0, s1 * r0, z0), (c1 * r1, s1 * r1, z1), (c0 * r1, s0 * r1, z1)]
            b.face("rustplate", q, (0.62, 0.6, 0.6))
            b.face("rustplate", [(x * 0.95, y * 0.95, z + 0.01) for x, y, z in q[::-1]], (0.35, 0.28, 0.25))
    b.face("rustplate", [(c * 0.12, s * 0.12, 0.72) for c, s in reversed(ang)], (0.4, 0.4, 0.4))
    b.ring("metal", (0, 0, 1.19), (0, 0, 1), 0.6, 0.05, n, IRON)
    # the bed of coals, just under the rim
    bed = [[(c * r, s * r, z + b.rnd.uniform(-0.015, 0.015)) for c, s in ang] for r, z in ((0.5, 1.09), (0.3, 1.15))]
    for i in range(n):
        j = (i + 1) % n
        b.face("molten", [bed[0][i], bed[0][j], bed[1][j], bed[1][i]], (1.0, 0.8, 0.6))
        b.face("molten", [bed[1][i], bed[1][j], (0, 0, 1.2)], (1.0, 0.8, 0.6))
    for _ in range(44):
        a, d = b.rnd.uniform(0, math.tau), 0.46 * math.sqrt(b.rnd.random())
        hot = b.rnd.random() < 0.25
        chunk(b, "molten" if hot else "ore", (math.cos(a) * d, math.sin(a) * d, 1.19 - d * 0.18), b.rnd.uniform(0.05, 0.09), WHITE if hot else (0.2, 0.18, 0.18), 0.8)
    for s in (-1, 1):
        b.ring("metal", (s * 0.62, 0, 1.1), (0, 1, 0), 0.075, 0.018, 8, IRON)
    return b


def dg_aether_lamp():
    """The Undercroft's own light: a crystal in a brass claw on a turned column."""
    b = Build("dg_aether_lamp", 413)
    b.cyl("cutstone", 0, 0, 0, 0.14, 0.3, 0.28, 8, (0.62, 0.62, 0.66))
    b.cyl("cutstone", 0, 0, 0.14, 0.3, 0.2, 0.13, 8, (0.62, 0.62, 0.66))
    b.tube("metal", [(0, 0, z) for z in (0.3, 0.4, 0.5, 1.15, 1.25, 1.35, 1.5)], [0.07, 0.09, 0.045, 0.035, 0.07, 0.045, 0.12], 10, BRASS)
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        c, s = math.cos(a), math.sin(a)
        b.tube("metal", [(c * 0.08, s * 0.08, 1.48), (c * 0.19, s * 0.19, 1.62), (c * 0.17, s * 0.17, 1.85), (c * 0.09, s * 0.09, 1.96)], [0.022, 0.02, 0.016, 0.004], 5, BRASS)
    crystal(b, "aether", (0, 0, 1.56), (0.05, 0.03, 1), 0.085, 0.52)
    for i in range(4):
        a = math.tau * i / 4 + 0.3
        crystal(b, "aether", (math.cos(a) * 0.06, math.sin(a) * 0.06, 1.55), (math.cos(a) * 0.5, math.sin(a) * 0.5, 1), 0.04, b.rnd.uniform(0.18, 0.3))
    return b


def dg_frost_lamp():
    """Shards of lit ice in an iron cresset, its rim hung with icicles."""
    b = Build("dg_frost_lamp", 430)
    for i in range(4):
        a = math.tau * i / 4 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        b.tube("metal", [(c * 0.46, s * 0.46, 0), (c * 0.24, s * 0.24, 0.16), (c * 0.07, s * 0.07, 0.36)], 0.032, 6, IRON)
        b.cyl("metal", c * 0.46, s * 0.46, 0, 0.03, 0.065, sides=6, tint=SOOT)
        # The cage: four ribs that curl out at the top.
        b.tube("metal", [(c * 0.13, s * 0.13, 1.12), (c * 0.34, s * 0.34, 1.26), (c * 0.38, s * 0.38, 1.56), (c * 0.33, s * 0.33, 1.84), (c * 0.42, s * 0.42, 1.98)],
               [0.028, 0.026, 0.024, 0.02, 0.008], 6, IRON)
    b.tube("metal", [(0, 0, z) for z in (0.26, 0.44, 0.5, 0.56, 1.02, 1.1, 1.18)], [0.08, 0.055, 0.09, 0.05, 0.045, 0.13, 0.16], 8, IRON)
    for z, r in ((1.27, 0.345), (1.62, 0.375)):
        b.ring("metal", (0, 0, z), (0, 0, 1), r, 0.024, 12, SOOT)
    crystal(b, "frostlight", (0.0, 0.0, 1.14), (0.05, 0.03, 1), 0.13, 0.86)
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        c, s = math.cos(a), math.sin(a)
        crystal(b, "frostlight", (c * 0.09, s * 0.09, 1.14), (c * 0.5, s * 0.5, 1), b.rnd.uniform(0.06, 0.09), b.rnd.uniform(0.3, 0.52))
    for i in range(11):
        a = math.tau * (i + b.rnd.uniform(-0.3, 0.3)) / 11
        h, p = b.rnd.uniform(0.1, 0.34), Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1.26))
        b.tube("ice", [p, p - UP * h * 0.5, p - UP * h], [0.024, 0.014, 0.002], 5, WHITE)
    return b


def dg_sea_lamp():
    """A diver's helmet of a lamp: a globe of sea-light behind brass bars, green with age."""
    b = Build("dg_sea_lamp", 431)
    old, worn = (0.36, 0.62, 0.54), (0.52, 0.66, 0.5)
    b.cyl("cutstone", 0, 0, 0, 0.16, 0.36, 0.32, 8, (0.5, 0.58, 0.58))
    b.cyl("cutstone", 0, 0, 0.16, 0.36, 0.25, 0.17, 8, (0.5, 0.58, 0.58))
    b.tube("metal", [(0, 0, z) for z in (0.36, 0.46, 0.56, 1.02, 1.12, 1.2, 1.28)], [0.11, 0.13, 0.065, 0.055, 0.1, 0.24, 0.27], 12, old)
    b.ring("metal", (0, 0, 1.27), (0, 0, 1), 0.28, 0.035, 12, worn)
    for i in range(8):
        a = math.tau * i / 8
        p = Vector((math.cos(a) * 0.285, math.sin(a) * 0.285, 1.3))
        b.tube("metal", [p, p + UP * 0.035], [0.022, 0.014], 5, worn)
    globe = [math.pi * i / 7 for i in range(1, 7)]
    b.tube("sealight", [(0, 0, 1.54 - math.cos(t) * 0.25) for t in globe], [math.sin(t) * 0.25 for t in globe], 12, WHITE)
    for i in range(6):
        a = math.tau * i / 6
        b.tube("metal", [(math.cos(a) * math.sin(t) * 0.285, math.sin(a) * math.sin(t) * 0.285, 1.54 - math.cos(t) * 0.285) for t in globe], 0.016, 5, old)
    b.ring("metal", (0, 0, 1.54), (0, 0, 1), 0.285, 0.022, 12, worn)
    b.tube("metal", [(0, 0, z) for z in (1.78, 1.82, 1.86, 1.9)], [0.14, 0.13, 0.05, 0.03], 10, old)
    b.ring("metal", (0, 0, 1.96), (0, 1, 0), 0.055, 0.014, 8, worn)
    return b


def dg_mine_lantern():
    """An oil lantern on a prop driven into a rubble foot."""
    b = Build("dg_mine_lantern", 414)
    for i in range(7):
        a = math.tau * i / 7
        chunk(b, "rock", (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.05), b.rnd.uniform(0.11, 0.17), (0.6, 0.56, 0.5), 0.8)
    b.beam("timber", (0.0, 0.16, 0), (0.0, 0.14, 2.15), 0.12, 0.12, OAK)
    b.beam("timber", (0, 0.2, 2.02), (0, -0.2, 2.02), 0.08, 0.08, OAK)
    b.beam("timber", (0, 0.12, 1.65), (0, -0.08, 1.98), 0.06, 0.06, OAK)
    b.box("metal", (-0.07, 0.06, 1.5), (0.07, 0.22, 1.55), SOOT)
    lantern(b, 0, -0.12, 1.98, 1.15)
    return b


# ---------------------------------------------------------------- mine

def dg_pit_set():
    """A timber set holding the wall back: legs, cap, wedges and lagging boards."""
    b = Build("dg_pit_set", 415)

    def log(a, c, r):
        a, c = Vector(a), Vector(c)
        b.tube("bark", [a, a.lerp(c, 0.5) + Vector((b.rnd.uniform(-0.03, 0.03), b.rnd.uniform(-0.03, 0.03), 0)), c], [r, r * 0.95, r * 0.9], 9, (0.8, 0.68, 0.55), cap_mat="logend")
    for s in (-1, 1):
        log((s * 1.35, 0, 0), (s * 1.15, 0, 2.95), 0.16)
        b.beam("timber", (s * 0.6, 0, 2.95), (s * 1.2, 0, 2.3), 0.12, 0.12, OAK)
        b.box("timber", (s * 1.35 - 0.25, -0.2, 0), (s * 1.35 + 0.25, 0.2, 0.08), OAK)
        b.box("metal", (s * 1.17 - 0.2, -0.19, 2.72), (s * 1.17 + 0.2, 0.19, 2.79), SOOT)
        b.box("timber", (s * 0.95 - 0.12, -0.12, 3.24), (s * 0.95 + 0.12, 0.12, 3.34), PALE)
    log((-1.65, 0, 3.08), (1.65, 0, 3.12), 0.17)
    z = 0.25
    while z < 2.8:
        h = b.rnd.uniform(0.18, 0.27)
        if b.rnd.random() < 0.86:
            t = b.rnd.uniform(-0.03, 0.03)
            b.beam("plank", (-1.55 + b.rnd.uniform(0, 0.25), 0.22, z + h / 2 - t), (1.55 - b.rnd.uniform(0, 0.25), 0.22, z + h / 2 + t), 0.05, h - 0.02, OAK, 0.25)
        z += h
    for x, y, s in ((0.5, 0.05, 0.2), (0.75, -0.1, 0.13), (0.3, -0.1, 0.1), (-0.6, 0.05, 0.12), (-0.85, 0.0, 0.18), (0.95, 0.08, 0.16)):
        chunk(b, "rock", (x, y, s * 0.5), s, (0.62, 0.57, 0.5), 0.8)
    with b.at(-0.35, -0.12, 0, 0):
        b.beam("timber", (0, -0.08, 0.02), (0.08, 0.16, 0.98), 0.045, 0.045, PALE)
        b.tube("metal", [(-0.3, 0.13, 0.86), (-0.12, 0.15, 0.95), (0.08, 0.16, 0.98), (0.28, 0.15, 0.95), (0.44, 0.13, 0.85)], [0.006, 0.026, 0.036, 0.026, 0.006], 6, STEEL)
    return b


# ---------------------------------------------------------------- undercroft

def dg_bookcase():
    b = Build("dg_bookcase", 416)
    case(b, -0.9, 0.9, 5, 2.15)
    b.box("timber", (-1.0, -0.27, 2.15), (1.0, 0.2, 2.24), OAK)
    b.box("timber", (-0.95, -0.24, 2.09), (0.95, -0.2, 2.15), OAK)
    for i in range(3):
        flat_book(b, 0.4, -0.02, 2.24 + i * 0.062, 70 + i * 13)
    b.cyl("metal", -0.5, -0.03, 2.24, 2.26, 0.09, sides=10, tint=BRASS)
    candle(b, -0.5, -0.03, 2.26, 0.17)
    for x, t in ((0.2, 40), (-0.55, -25)):
        flat_book(b, x, -0.42, 0, t)
    return b


def dg_library():
    """A wall of books in five bays, with a brass rail and a ladder on it."""
    b = Build("dg_library", 417)
    top, w = 3.1, 1.08
    for i in range(5):
        x = -2.7 + i * w
        case(b, x, x + w, 6, top, full=0.86 if i != 3 else 0.5)
    for i in range(6):
        x = -2.7 + i * w
        b.box("timber", (x - 0.07, -0.27, 0), (x + 0.07, -0.2, top), OAK)
        b.box("timber", (x - 0.1, -0.3, 0), (x + 0.1, -0.2, 0.2), OAK)
        b.box("metal", (x - 0.05, -0.285, 1.55), (x + 0.05, -0.27, 1.72), BRASS)
    b.box("timber", (-2.86, -0.34, top), (2.86, 0.2, top + 0.12), OAK)
    b.box("timber", (-2.94, -0.4, top + 0.12), (2.94, 0.2, top + 0.2), OAK)
    b.tube("metal", [(-2.75, -0.36, 2.62), (2.75, -0.36, 2.62)], 0.022, 7, BRASS)
    for i in range(6):
        b.beam("metal", (-2.7 + i * w, -0.27, 2.62), (-2.7 + i * w, -0.37, 2.62), 0.03, 0.03, BRASS)
    for s in (-1, 1):
        b.beam("timber", (-1.05 + s * 0.22, -0.95, 0), (-1.05 + s * 0.22, -0.38, 2.75), 0.045, 0.08, OAK)
    for i in range(9):
        k = (i + 0.8) / 9.6
        b.beam("timber", (-1.27, -0.95 + 0.57 * k, 2.75 * k), (-0.83, -0.95 + 0.57 * k, 2.75 * k), 0.035, 0.05, OAK)
    for x, y, t in ((0.9, -0.55, 20), (1.05, -0.52, 60), (1.3, -0.7, -30), (0.7, -0.75, 80), (1.75, -0.5, 10)):
        flat_book(b, x, y, 0, t)
    flat_book(b, 0.93, -0.55, 0.06, 48)
    open_book(b, 1.5, -0.95, 0, 35, 0.8)
    return b


def dg_table():
    """A reading table, left in the middle of something."""
    b = Build("dg_table", 418)
    table_parts(b)
    open_book(b, -0.1, -0.15, 0.78, -6)
    for i in range(4):
        flat_book(b, 0.72, 0.14, 0.78 + i * 0.062, 80 + b.rnd.uniform(-22, 22), 0.25 - i * 0.012, 0.33 - i * 0.015)
    flat_book(b, -0.75, -0.2, 0.78, 15)
    b.cyl("metal", -0.62, 0.24, 0.78, 0.795, 0.09, sides=10, tint=BRASS)
    for x, y, h in ((-0.62, 0.24, 0.19), (-0.55, 0.29, 0.1), (-0.68, 0.28, 0.13)):
        candle(b, x, y, 0.795, h)
    b.cyl("glass", 0.3, 0.26, 0.78, 0.8, 0.001, sides=5)
    b.cyl("metal", 0.32, 0.25, 0.78, 0.85, 0.05, 0.03, 8, (0.12, 0.12, 0.16))
    return b


def dg_table_set():
    """The same table with its chairs; one has gone over."""
    b = Build("dg_table_set", 419)
    table_parts(b, 1.0, 0.48)
    one_chair(b, -0.35, -0.72, 172)
    one_chair(b, 0.45, 0.74, -14)
    b.stack.append(b.stack[-1] @ Matrix.Translation((0.95, -0.95, 0.24)) @ Matrix.Rotation(math.radians(38), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "Y") @ Matrix.Translation((0, 0, -0.45)))
    chair_parts(b)
    b.stack.pop()
    for i in range(2):
        flat_book(b, 0.5, 0.1, 0.78 + i * 0.062, 20 + 40 * i)
    b.cyl("metal", -0.4, 0.1, 0.78, 0.8, 0.07, sides=9, tint=BRASS)
    candle(b, -0.4, 0.1, 0.8, 0.12)
    for x, y, t in ((0.0, -0.12, 12), (-0.12, -0.2, -20)):
        with b.at(x, y, 0.782 + (0.004 if t > 0 else 0), t):
            b.face("stucco", [(-0.1, -0.14, 0), (0.1, -0.14, 0), (0.1, 0.14, 0), (-0.1, 0.14, 0)], PAPER)
    return b


def dg_chair():
    b = Build("dg_chair", 420)
    chair_parts(b)
    return b


def dg_lectern():
    """A great book chained to its stand."""
    b = Build("dg_lectern", 421)
    b.box("timber", (-0.34, -0.26, 0), (0.34, 0.26, 0.1), OAK)
    b.box("timber", (-0.26, -0.19, 0.1), (0.26, 0.19, 0.18), OAK)
    b.tube("timber", [(0, 0, z) for z in (0.18, 0.3, 0.4, 0.85, 1.0)], [0.13, 0.08, 0.1, 0.07, 0.12], 8, OAK)
    b.stack.append(b.stack[-1] @ Matrix.Translation((0, 0.02, 1.1)) @ Matrix.Rotation(math.radians(24), 4, "X"))
    b.box("plank", (-0.42, -0.3, -0.03), (0.42, 0.3, 0.02), OAK, along=(1, 0, 0))
    b.box("timber", (-0.42, -0.34, -0.03), (0.42, -0.3, 0.07), OAK)
    open_book(b, 0, 0.0, 0.02, 0, 1.35)
    for s in (-1, 1):
        b.box("metal", (s * 0.4 - 0.03, 0.24, -0.04), (s * 0.4 + 0.03, 0.31, 0.03), BRASS)
    b.stack.pop()
    chain(b, sag((0.36, -0.2, 1.02), (0.1, -0.02, 0.82), 0.22, 5), 0.026, IRON)
    b.cyl("metal", 0.36, 0.26, 1.22, 1.25, 0.05, sides=8, tint=BRASS)
    candle(b, 0.36, 0.26, 1.25, 0.12)
    return b


TARGETS = {n: f for n, f in list(globals().items()) if n.startswith("dg_")}


def main():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or TARGETS:
        root = TARGETS[name]().finish(reach=0.8)
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(OUT, name + ".glb")), use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
        print("built", name, sum(len(p.vertices) - 2 for c in root.children if c.type == "MESH" for p in c.data.polygons))
        for c in list(root.children) + [root]:
            bpy.data.objects.remove(c, do_unlink=True)


if __name__ == "__main__":
    main()
