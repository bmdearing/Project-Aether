"""Desert Figment maps' own pieces: a fallen airship (Dunes), an aether drilling field (Badlands),
a temple cut into the cliff (Mesa) and an observatory (Plateau), with what stands along the way to each.

Run headless:  blender -b --factory-startup --python tools/blender/build_desert.py -- [name ...]
Writes doodads/buildings/ds_*.glb (large, fronts face -Y), town/ds_*.glb (small) and props/ds_wire.glb.
JourneyBuilder.gd places them. Spans run 10 m along X with their ends at z 0.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_park import *  # noqa: E402,F403
from prop_kit import *  # noqa: E402,F403

CHAR = (0.12, 0.10, 0.09)
SKIN = (0.86, 0.80, 0.68)
STRIPE = (0.50, 0.17, 0.12)
CANVAS = (0.82, 0.72, 0.55)
RED_STONE = (0.92, 0.50, 0.32)
SAND_STONE = (0.95, 0.80, 0.60)
LIMEWASH = (0.96, 0.90, 0.78)
DARK = (0.16, 0.10, 0.08)


def two(b, mat, pts, tint, along=None):
    """Thin sheet seen from both sides."""
    pts = [Vector(p) for p in pts]
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized() * 0.02
    b.face(mat, [p + n for p in pts], tint, along)
    b.face(mat, [p - n for p in pts[::-1]], tuple(c * 0.6 for c in tint), along)


def embers(b, x, y, r, reach=8):
    b.cyl("soil", x, y, -0.2, 0.05, r, r * 0.8, 10, CHAR)
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        b.tube("bark", [(x + math.cos(a) * r * 0.85, y + math.sin(a) * r * 0.85, 0.06), (x + math.cos(a + 0.5) * r * 0.1, y + math.sin(a + 0.5) * r * 0.1, r * 0.6)], r * 0.12, 6, CHAR)
    for i in range(7):
        a = math.tau * i / 7
        chunk(b, "molten", (x + math.cos(a) * r * 0.35, y + math.sin(a) * r * 0.35, 0.1), r * 0.17)
    b.light("amber", x, y, 0.9, reach)


# ---------------------------------------------------------------- camps


def dome(b, mat, x, y, prof, sides, tint, skip=()):
    """Turned shell, [(radius, z)], leaving out the sides in skip."""
    for (ra, za), (rb, zb) in zip(prof, prof[1:]):
        for i in range(sides):
            if i in skip:
                continue
            a0, a1 = math.tau * i / sides, math.tau * (i + 1) / sides
            q = [(x + ra * math.cos(a0), y + ra * math.sin(a0), za), (x + ra * math.cos(a1), y + ra * math.sin(a1), za),
                 (x + rb * math.cos(a1), y + rb * math.sin(a1), zb), (x + rb * math.cos(a0), y + rb * math.sin(a0), zb)]
            two(b, mat, q, b.tone(tint, 0.05))


def crates(b, spots):
    for x, y, s, z in spots:
        with b.at(x, y, z, b.rnd.uniform(0, 90)):
            b.box("plank", (-s / 2, -s / 2, 0), (s / 2, s / 2, s), b.tone((0.85, 0.72, 0.58), 0.15))
            for e in (-1, 1):
                b.box("timber", (-s / 2 - 0.03, e * s / 2 - 0.05, 0), (s / 2 + 0.03, e * s / 2 + 0.05, 0.1), grey(0.75))
                b.box("timber", (-s / 2 - 0.03, e * s / 2 - 0.05, s - 0.1), (s / 2 + 0.03, e * s / 2 + 0.05, s + 0.02), grey(0.75))


# ---------------------------------------------------------------- Dunes: the airship

def hull_ring(x):
    """(radius, centre height) of the airship's hull at x: tail at -17, broken off at 17."""
    t = (x + 17) / 34
    return 6.4 * (1 - (1 - min(1, t / 0.55)) ** 2.2) ** 0.6 * (1 - 0.1 * t) + 0.5, 4.3 + 1.6 * (1 - t)


def ds_airship():
    """A liner down in the sand, broadside on: its tail whole, the middle torn open, bare ribs where the bow broke off."""
    b = Build("ds_airship", 601)
    n, sides = 14, 18
    xs = [-17 + 34 * i / n for i in range(n + 1)]
    cy = 7.0

    def pt(i, j):
        r, z = hull_ring(xs[i])
        a = math.tau * j / sides
        sag = 1 - 0.20 * max(0, i - 6) / 8 * max(0, math.cos(a))
        return Vector((xs[i], cy + math.sin(a) * r * 1.08, z + math.cos(a) * r * sag))
    whole = 6
    for i in range(n):
        for j in range(sides):
            front = math.sin(math.tau * (j + 0.5) / sides) < 0
            low = math.cos(math.tau * (j + 0.5) / sides) < -0.75
            keep = i < whole or b.rnd.random() < (0.72 if not front else 0.38) - 0.075 * (i - whole)
            if not keep or low:
                continue
            q = [pt(i, j), pt(i + 1, j), pt(i + 1, (j + 1) % sides), pt(i, (j + 1) % sides)]
            t = STRIPE if j in (5, 12) else SKIN
            t = b.tone(t, 0.08) if i < whole else mul(b.tone(t, 0.14), 0.82)
            if i >= whole:                      # torn: a corner has come away
                k = b.rnd.randrange(4)
                q[k] = q[k].lerp(q[(k + 2) % 4], b.rnd.uniform(0.1, 0.55))
            two(b, "linen", q, t, (1, 0, 0))
    for i in range(n + 1):
        for j in range(sides):
            if i > whole or i % 3 == 0:
                gone = i > 11 and j in (1, 2, 16) and b.rnd.random() < 0.75
                if not gone:
                    b.beam("metal", pt(i, j), pt(i, (j + 1) % sides), 0.16, 0.3, RUSTED if (i + j) % 3 else IRON)
            if i < n and i >= whole - 1 and b.rnd.random() < 0.88:
                b.beam("metal", pt(i, j), pt(i + 1, j), 0.12, 0.14, RUSTED if (i * j) % 2 else IRON)
            elif i < whole - 1 and j % 3 == 0:
                b.beam("metal", pt(i, j), pt(i + 1, j), 0.07, 0.07, (0.5, 0.4, 0.3))
    b.beam("metal", (-15, cy, 0.4), (17, cy, 0.25), 0.5, 0.3, RUSTED)      # the keel, on the sand
    for i in range(whole, n):                    # gas cells hanging slack inside
        if i % 2 == 0:
            r, z = hull_ring(xs[i])
            two(b, "linen", [(xs[i], cy - r * 0.4, z + r * 0.6), (xs[i] + 1.7, cy - r * 0.2, z + r * 0.62), (xs[i] + 1.9, cy + r * 0.5, 1.4), (xs[i] - 0.2, cy + r * 0.3, 0.9)], (0.62, 0.50, 0.36), (0, 0, 1))
    # Tail: cone, four fins with brass edges, the rudder hanging loose.
    r, z = hull_ring(-17)
    b.tube("metal", [(-17, cy, z), (-18.4, cy, z + 0.1)], [r * 1.05, 0.12], 12, BRASS)
    for k, a in enumerate((8, 97, 188, 276)):
        d = Vector((0, math.sin(math.radians(a)), math.cos(math.radians(a))))
        root = Vector((-13, cy, hull_ring(-13)[1]))
        if d.z < -0.6:
            continue
        f = [root + Vector((4.2, 0, 0)) + d * 4.2, root + Vector((-3.6, 0, 0)) + d * 2.0, root + Vector((-4.4, 0, 0)) + d * 8.4, root + Vector((-0.8, 0, 0)) + d * 8.6]
        two(b, "linen", f, STRIPE if k == 0 else SKIN, (1, 0, 0))
        for p, q in zip(f, f[1:] + f[:1]):
            b.beam("metal", p, q, 0.16, 0.16, BRASS)
        for e in (0.33, 0.66):
            b.beam("metal", f[0].lerp(f[1], e), f[3].lerp(f[2], e), 0.1, 0.12, IRON)
    # The passenger car under the whole part, crushed into the sand, some lamps still burning.
    with frame(b, Matrix.Translation((-5.5, -0.9, 0.0)) @ Matrix.Rotation(math.radians(-7), 4, "X") @ Matrix.Rotation(math.radians(-3), 4, "Y")):
        ln, w, h = 11.0, 3.2, 2.9
        for turn, x, y, ww in ((0, -ln / 2, 0, ln), (90, ln / 2, 0, w), (180, ln / 2, w, ln), (270, -ln / 2, w, w)):
            with b.at(x, y, 0, turn):
                holes = spaced(ww, 7, 1.0, 1.0, 2.2) if ww > 5 else spaced(ww, 2, 0.8, 1.0, 2.2)
                b.wall("coachwork", ww, -0.8, h, holes, foot=0.7)
                for i, o in enumerate(holes):
                    b.window(o, 2, 1, BRASS, sill=None, lintel=None, lit=0.95 if i in (1, 2, 5) else 0.12)
                b.box("metal", (0, -0.08, 0.72), (ww, 0, 0.84), BRASS, skip="Y")
                b.box("metal", (0, -0.12, h - 0.1), (ww, 0, h + 0.1), BRASS, skip="Y")
        b.box("rustplate", (-ln / 2, 0, h), (ln / 2, w, h + 0.12))
        for x in (-4.4, -1.6, 1.4, 4.4):
            b.girder((x, w / 2, h), (x, w / 2 + 1.6, h + 2.6), 0.22, RUSTED)
    b.light("amber", -6.5, -2.3, 2.0, 12)
    # An engine still on its outrigger, one blade in the sand.
    with frame(b, Matrix.Translation((7.0, -0.6, 1.0)) @ Matrix.Rotation(math.radians(12), 4, "Y")):
        b.tube("plate", [(-1.7, 0, 0), (-1.2, 0, 0), (0.8, 0, 0), (1.9, 0, 0)], [0.55, 0.85, 0.9, 0.35], 12, (0.9, 0.75, 0.6))
        b.tube("metal", [(-2.1, 0, 0), (-1.6, 0, 0)], [0.1, 0.3], 10, BRASS)
        for a in (0.4, 2.5, 4.6):
            d, s = Vector((0, math.cos(a), math.sin(a))), Vector((0.5, -math.sin(a), math.cos(a))).normalized() * 0.18
            two(b, "plank", [Vector((-1.8, 0, 0)) + v for v in (d * 0.2 - s * 0.6, d * 0.2 + s * 0.6, d * 1.9 + s, d * 1.9 - s)], (0.8, 0.6, 0.45), d)
        b.girder((0, 0.6, 0.4), (0.4, 3.0, 2.0), 0.25, RUSTED)
        b.girder((-0.8, 0.6, 0.4), (-0.6, 3.0, 2.0), 0.25, RUSTED)
    # Aether leaking from the split lift tanks amidships.
    for x, y, a in ((5.2, 5.4, 20), (8.0, 8.6, -35)):
        with b.at(x, y, 0.75, a):
            b.tube("plate", [(-2.0, 0, 0), (-1.7, 0, 0), (1.7, 0, 0), (2.0, 0, 0)], [0.35, 0.8, 0.8, 0.35], 12, (0.8, 0.7, 0.62))
            for e in (-1.2, 1.2):
                b.tube("metal", [(e - 0.08, 0, 0), (e + 0.08, 0, 0)], 0.86, 12, BRASS)
            b.tube("aether", [(-0.6, 0, 0), (0.6, 0, 0)], 0.83, 12)
    b.light("aether", 6.4, 5.0, 2.2, 13)
    for x, y in ((11, -1.5), (3.0, -2.2), (14.5, 1.0), (-13.5, -0.5), (12.5, 11.5)):
        with b.at(x, y, 0.07, b.rnd.uniform(0, 360)):
            sheet(b, 1.9, 1.4, "rustplate", 0.25, rusty(b))
    return b


def ds_fin():
    """A torn-off tail fin standing in the sand: the first sign of the wreck."""
    b = Build("ds_fin", 602)
    with frame(b, Matrix.Rotation(math.radians(13), 4, "Y") @ Matrix.Rotation(math.radians(-9), 4, "X")):
        out = [(-2.9, -0.8), (2.4, -0.8), (1.7, 5.2), (-0.4, 5.6)]
        plate(b, "linen", out, -0.09, 0.09, SKIN, "metal", BRASS)
        plate(b, "linen", [(-0.9, 2.0), (1.95, 2.0), (1.83, 3.4), (-0.5, 3.4)], -0.11, 0.11, STRIPE)
        for k in range(1, 4):
            t = k / 4
            p, q = Vector((-2.9 + 5.3 * t, 0, -0.8)), Vector((-0.4 + 2.1 * t, 0, 5.6 - 0.4 * t))
            for y in (-0.12, 0.12):
                b.beam("metal", p + Vector((0, y, 0)), q + Vector((0, y, 0)), 0.09, 0.05, RUSTED)
        two(b, "linen", [(2.35, 0, -0.5), (3.4, 0.4, 0.1), (3.1, 0.5, 1.5), (2.2, 0, 1.2)], mul(SKIN, 0.8), (0, 0, 1))
    for x, y in ((-2.2, -1.4), (2.6, 1.2)):
        with b.at(x, y, 0.06, b.rnd.uniform(0, 360)):
            sheet(b, 1.4, 1.0, "rustplate", 0.25, rusty(b))
    return b


def ds_freight():
    """The freight cradle, burst: crates, trunks and drums, its parachute over the top."""
    b = Build("ds_freight", 603)
    with frame(b, Matrix.Rotation(math.radians(8), 4, "Y")):
        for y in (-1.1, 1.1):
            b.girder((-2.4, y, 0.12), (2.4, y, 0.12), 0.2, RUSTED)
        for x in (-2.3, 0, 2.3):
            b.beam("metal", (x, -1.1, 0.2), (x, 1.1, 0.2), 0.14, 0.14, RUSTED)
            b.beam("metal", (x, 1.1, 0.2), (x + 0.1, 1.15, 2.1), 0.1, 0.1, RUSTED)
            if x < 1:
                b.beam("metal", (x, -1.1, 0.2), (x - 0.1, -1.2, 2.0), 0.1, 0.1, RUSTED)
        crates(b, ((-1.6, -0.4, 1.0, 0.25), (-0.4, 0.4, 0.9, 0.25), (-1.4, 0.7, 0.7, 0.25), (-1.3, -0.3, 0.75, 1.27)))
    crates(b, ((2.9, -0.8, 0.8, 0.0), (1.2, -2.1, 0.65, -0.06)))
    for x, y, t in ((0.9, -0.2, (0.48, 0.24, 0.16)), (2.3, 1.7, (0.28, 0.34, 0.30))):
        with b.at(x, y, 0.3 if x < 2 else 0, b.rnd.uniform(0, 90)):       # travelling trunks
            b.box("hide", (-0.5, -0.3, 0), (0.5, 0.3, 0.6), t)
            for e in (-0.46, 0, 0.46):
                b.box("metal", (e - 0.04, -0.32, 0), (e + 0.04, 0.32, 0.62), BRASS)
    drum(b, 3.0, 0.6, 0, (0.5, 0.3, 0.62), lying=30)
    pts = [[(-2.6 + i * 1.3, 1.0 + j * 0.9 + 0.3 * math.sin(i * 2.1), max(0.03, 2.15 - j * 0.95 + 0.25 * math.sin(i * 1.9 + j))) for i in range(5)] for j in range(4)]
    for r0, r1 in zip(pts, pts[1:]):
        for i in range(4):
            two(b, "linen", [r0[i], r0[i + 1], r1[i + 1], r1[i]], STRIPE if i % 2 else SKIN, (0, 0, 1))
    return b


def ds_castaway():
    """The survivors' camp: hull skin over spars, bunks of seat cushions, a signal lamp and a cold fire."""
    b = Build("ds_castaway", 604)
    top = [(-2.0, 1.4, 1.7), (2.0, 1.4, 1.6), (2.1, -1.1, 2.4), (-2.1, -1.1, 2.55)]
    for x, y, z in top:
        b.beam("metal", (x * 1.03, y, -0.2), (x, y, z + 0.12), 0.08, 0.08, RUSTED)
    n = 4
    rows = [[Vector(top[0]).lerp(Vector(top[1]), i / n).lerp(Vector(top[3]).lerp(Vector(top[2]), i / n), j / 2) - Vector((0, 0, 0.35 * math.sin(math.pi * i / n) * (0.4 + 0.6 * math.sin(math.pi * j / 2)))) for i in range(n + 1)] for j in range(3)]
    for r0, r1 in zip(rows, rows[1:]):
        for i in range(n):
            two(b, "linen", [r0[i], r0[i + 1], r1[i + 1], r1[i]], STRIPE if i == 1 else SKIN, (0, 1, 0))
    two(b, "linen", [(-2.0, 1.4, 1.7), (2.0, 1.4, 1.6), (2.2, 2.0, 0), (-2.2, 2.0, 0)], mul(SKIN, 0.85), (0, 0, 1))
    for x, t in ((-1.2, (0.42, 0.14, 0.12)), (0.9, (0.42, 0.14, 0.12))):
        b.box("hide", (x - 0.4, -0.6, 0), (x + 0.4, 1.2, 0.22), t)
        b.box("hide", (x - 0.4, 0.9, 0.22), (x + 0.4, 1.25, 0.42), t)
    embers(b, 0.3, -2.5, 0.45, 6)
    for i in range(8):
        a = math.tau * i / 8
        chunk(b, "rock", (0.3 + math.cos(a) * 0.62, -2.5 + math.sin(a) * 0.62, 0.04), b.rnd.uniform(0.12, 0.17), SAND_STONE)
    crates(b, ((2.5, -1.9, 0.6, 0),))
    b.cyl("metal", -2.3, -2.2, 0, 1.5, 0.05, sides=6, tint=RUSTED)        # signal lamp on a stand
    with b.at(-2.3, -2.2, 1.6, 200, -20):
        b.tube("metal", [(0, 0.25, 0), (0, -0.1, 0), (0, -0.25, 0)], [0.12, 0.24, 0.28], 12, BRASS)
        b.tube("glass", [(0, -0.24, 0), (0, -0.27, 0)], 0.24, 12)
    b.light("amber", -2.3, -2.4, 1.9, 9)
    return b


# ---------------------------------------------------------------- Badlands: the drilling field

def lattice(b, x, y, z0, z1, r0, r1, bays, tint, brace=0.12, leg=0.26):
    """Four-legged braced tower."""
    def c(k, i):
        t = k / bays
        r = r0 + (r1 - r0) * t
        sx, sy = ((-1, -1), (1, -1), (1, 1), (-1, 1))[i % 4]
        return Vector((x + sx * r, y + sy * r, z0 + (z1 - z0) * t))
    for k in range(bays):
        for i in range(4):
            b.beam("metal", c(k, i), c(k + 1, i), leg, leg, tint)
            b.beam("metal", c(k + 1, i), c(k + 1, i + 1), brace, brace * 1.4, tint)
            b.beam("metal", c(k, i), c(k + 1, i + 1), brace, brace, mul(tint, 0.85))
            b.beam("metal", c(k, i + 1), c(k + 1, i), brace, brace, mul(tint, 0.85))


def vat(b, x, y, r, h, tint, glow=True, z=0.0):
    """Riveted storage tank on a footing, a lit sight glass down its front."""
    b.cyl("cutstone", x, y, z - 0.4, z + 0.25, r + 0.25, sides=14, tint=SAND_STONE)
    b.cyl("rustplate", x, y, z + 0.25, z + h, r, sides=14, tint=tint, cap=False)
    b.cyl("rustplate", x, y, z + h, z + h + r * 0.35, r, r * 0.12, 14, mul(tint, 0.85))
    for k in range(4):
        q = z + 0.35 + (h - 0.5) * k / 3
        b.cyl("metal", x, y, q, q + 0.1, r + 0.05, sides=14, tint=RUSTED)
    if glow:
        b.box("aether", (x - 0.1, y - r - 0.12, z + 0.9), (x + 0.1, y - r + 0.1, z + h - 0.6), skip="Y")
        for q in (z + 0.8, z + h - 0.6):
            b.box("metal", (x - 0.18, y - r - 0.18, q), (x + 0.18, y - r + 0.1, q + 0.14), BRASS)


def ds_derrick():
    """The great rig: a 25 m derrick over the bore, its engine house and boiler to one side, tanks to the other."""
    b = Build("ds_derrick", 611)
    cy = 7.0
    paint = (0.50, 0.24, 0.15)
    b.box("plank", (-5.2, cy - 5.2, 1.5), (5.2, cy + 5.2, 1.7), (0.7, 0.6, 0.5))
    for x in (-5, -1.7, 1.7, 5):
        b.girder((x, cy - 5.2, 1.3), (x, cy + 5.2, 1.3), 0.35, IRON)
        for y in (-4.9, 0, 4.9):
            b.box("cutstone", (x - 0.35, cy + y - 0.35, -0.6), (x + 0.35, cy + y + 0.35, 1.12), SAND_STONE)
    lattice(b, 0, cy, 1.7, 24.0, 4.0, 1.0, 7, paint)
    b.box("plank", (-1.7, cy - 1.7, 24.0), (1.7, cy + 1.7, 24.15), grey(0.7))
    b.rail_guard([(-1.7, cy - 1.7, 24.15), (1.7, cy - 1.7, 24.15), (1.7, cy + 1.7, 24.15), (-1.7, cy + 1.7, 24.15), (-1.7, cy - 1.7, 24.15)], 1.0, RUSTED)
    b.ring("metal", (0, cy, 25.0), (1, 0, 0), 0.8, 0.16, 16, IRON)
    b.beam("metal", (-0.5, cy, 25.0), (0.5, cy, 25.0), 0.16, 0.16, IRON)
    b.cyl("aether", 0, cy - 1.7, 24.4, 24.9, 0.22, sides=8)
    b.ladder((2.6, cy - 4.4, 1.7), (0.9, cy - 1.6, 24.0), 0.5)
    # The string of pipe, the turntable, and the bore's light coming up round it.
    b.cyl("metal", 0, cy, 1.7, 24.4, 0.16, sides=8, tint=(0.4, 0.4, 0.42))
    b.box("metal", (-0.5, cy - 0.5, 9.0), (0.5, cy + 0.5, 10.6), BRASS)
    b.cyl("metal", 0, cy, 1.7, 2.3, 1.2, 1.0, 14, IRON)
    b.cyl("aether", 0, cy, 2.0, 2.42, 0.8, sides=14)
    b.cyl("aether", 0, cy, 0.0, 1.5, 0.5, sides=10)
    b.light("aether", 0, cy - 1.8, 3.4, 16)
    for k in range(5):                           # lengths of pipe racked in the derrick
        b.beam("metal", (-2.6 + k * 0.28, cy + 2.6, 1.7), (-1.6 + k * 0.2, cy + 1.7, 13.0), 0.16, 0.16, RUSTED)
    # Steps up the front.
    steps(b, 0, cy - 5.2, 1.7, 2.6, 8, "plank", (0.7, 0.6, 0.5), 0.21, 0.3)
    b.rail_guard([(-5.2, cy - 5.2, 1.7), (-1.5, cy - 5.2, 1.7)], 1.0, RUSTED)
    b.rail_guard([(1.5, cy - 5.2, 1.7), (5.2, cy - 5.2, 1.7), (5.2, cy + 5.2, 1.7)], 1.0, RUSTED)
    # Engine house.
    x0, x1, y0, y1 = -13.6, -6.0, 3.4, 11.0
    for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, 0, turn):
            holes = [(1.0, 2.6, 1.3, 3.3), (3.2, 5.2, 0.0, 3.1), (5.7, 7.0, 1.3, 3.3)] if turn == 0 else spaced(w, 3, 1.5, 1.3, 3.2)
            b.wall("corrugated", w, -0.5, 4.4, holes, foot=0.6)
            for o in holes:
                if o[2] < 0.5:
                    b.door(o, leaves=2, tint=(0.45, 0.32, 0.22))
                else:
                    b.window(o, 3, 2, IRON, sill=None, lintel=None, lit=0.9)
    b.roof("corrugated", x0, x1, y0, y1, 4.4, 6.6, 0.4, ends="metal")
    for s, x in ((-1, x0), (1, x1)):
        b.gable("corrugated", y0, y1, 4.4, 6.6, x, s)
    stack(b, -12.2, 9.6, 5.0, 13.5, 0.45, RUSTED)
    stack(b, -10.4, 9.6, 5.0, 12.0, 0.38, RUSTED)
    b.bracket_lamp(-9.4, y0, 3.7)
    # The boiler out in front of it, its belt drive to the rig floor.
    with b.at(-9.6, 1.6, 1.35):
        b.tube("rustplate", [(-2.6, 0, 0), (-2.3, 0, 0), (2.3, 0, 0), (2.6, 0, 0)], [0.8, 1.05, 1.05, 0.8], 14, (0.8, 0.6, 0.5))
        for x in (-1.8, 0, 1.8):
            b.tube("metal", [(x - 0.06, 0, 0), (x + 0.06, 0, 0)], 1.1, 14, BRASS)
            b.box("cutstone", (x - 0.3, -0.7, -1.8), (x + 0.3, 0.7, -0.6), SAND_STONE)
        b.cyl("metal", 0.9, 0, 1.0, 1.7, 0.3, 0.2, 10, BRASS)
    b.tube("metal", [(-7.2, 1.6, 1.6), (-6.2, 1.6, 1.6), (-6.2, 4.0, 1.6), (-5.2, 4.0, 1.9)], 0.14, 8, RUSTED)
    b.ring("metal", (-5.75, cy + 0.5, 2.5), (1, 0, 0), 1.7, 0.24, 20, IRON)
    for k in range(3):
        d = Vector((0, math.cos(k * math.pi / 3), math.sin(k * math.pi / 3))) * 1.6
        c = Vector((-5.75, cy + 0.5, 2.5))
        b.beam("metal", c - d, c + d, 0.12, 0.12, IRON)
    # Tanks and the main that leaves for the pipeline.
    vat(b, 8.4, 3.0, 2.0, 5.4, (0.85, 0.72, 0.62))
    vat(b, 12.6, 5.2, 2.0, 5.4, (0.78, 0.66, 0.58))
    vat(b, 8.8, 9.6, 2.3, 7.2, (0.82, 0.7, 0.6))
    b.tube("rust", [(6.0, cy, 1.0), (6.5, cy, 0.8), (6.5, 0.4, 0.8), (14.5, 0.4, 0.8), (14.5, 0.4, 2.2)], 0.26, 10)
    b.flanges((7.0, 0.4, 0.8), (14.0, 0.4, 0.8), 0.26, 4)
    valve(b, 10.6, -0.05, 1.2, 0.35)
    b.beam("metal", (8.4, 3.0, 6.4), (12.6, 5.2, 6.4), 0.9, 0.08, RUSTED)
    b.light("aether", 10.5, 0.2, 2.6, 10)
    return b


def ds_pumpjack():
    """Nodding donkey over an aether well, its beam at mid stroke."""
    b = Build("ds_pumpjack", 612)
    red = (0.52, 0.18, 0.12)
    b.box("cutstone", (-2.6, -0.9, -0.4), (2.6, 0.9, 0.2), SAND_STONE)
    for y in (-0.6, 0.6):
        b.girder((-2.4, y, 0.32), (2.4, y, 0.32), 0.22, IRON)
        for x in (-0.9, 0.9):
            b.beam("metal", (x, y, 0.4), (0, y * 0.35, 3.5), 0.16, 0.16, red)
        b.beam("metal", (-0.55, y * 0.75, 1.6), (0.55, y * 0.75, 1.6), 0.1, 0.1, red)
    with frame(b, Matrix.Translation((0, 0, 3.65)) @ Matrix.Rotation(math.radians(11), 4, "Y")):
        b.girder((-2.5, 0, 0), (2.4, 0, 0), 0.36, red)
        arc = [(2.4 + 0.75 * math.cos(math.radians(a)), 0.95 * math.sin(math.radians(a))) for a in (-70, -35, 0, 35, 70)]
        plate(b, "metal", [(2.2, -0.9), *arc, (2.2, 0.9)], -0.16, 0.16, red)
    b.beam("metal", (3.02, 0, 0.9), (3.02, 0, 3.2), 0.05, 0.05, (0.6, 0.6, 0.6))
    b.cyl("metal", 3.02, 0, -0.2, 0.9, 0.22, sides=10, tint=BRASS)
    b.cyl("aether", 3.02, 0, 0.42, 0.68, 0.25, sides=10)
    b.tube("rust", [(3.02, 0, 0.3), (3.02, 1.4, 0.3), (0.5, 1.4, 0.3)], 0.1, 8)
    for y in (-0.42, 0.42):                      # cranks and counterweights
        b.beam("metal", (-2.0, y, 1.2), (-2.35, y, 4.0), 0.09, 0.09, red)
        b.cyl("metal", -1.6, y, 0.5, 0.5, 0.1, sides=6)
        with frame(b, Matrix.Translation((-1.75, y, 1.05)) @ Matrix.Rotation(math.radians(35), 4, "Y")):
            b.box("metal", (-0.75, -0.09, -0.32), (0.45, 0.09, 0.32), IRON)
    b.box("rustplate", (-2.5, -0.35, 0.42), (-1.1, 0.35, 0.95), (0.7, 0.6, 0.55))
    b.light("aether", 3.0, -0.6, 1.1, 8)
    return b


def ds_tanks():
    """Two gathering tanks on cradles, a loading arm between them, spill trays below."""
    b = Build("ds_tanks", 613)
    for x in (-1.6, 1.6):
        with b.at(x, 0.4, 1.75):
            b.tube("rustplate", [(0, -2.4, 0), (0, -2.15, 0), (0, 2.15, 0), (0, 2.4, 0)], [0.75, 1.15, 1.15, 0.75], 14, (0.85, 0.7, 0.6))
            for y in (-1.6, 0, 1.6):
                b.tube("metal", [(0, y - 0.05, 0), (0, y + 0.05, 0)], 1.19, 14, RUSTED)
            for y in (-1.3, 1.3):
                b.box("metal", (-1.0, y - 0.15, -1.95), (1.0, y + 0.15, -0.7), RUSTED)
            b.cyl("metal", 0, 0, 1.1, 1.45, 0.35, sides=10, tint=BRASS)
            b.tube("aether", [(0, -2.42, 0), (0, -2.46, 0)], 0.3, 10)
            b.tube("metal", [(0, -2.36, 0), (0, -2.45, 0)], 0.38, 10, BRASS)
    b.tube("metal", [(-1.6, 0.4, 3.2), (-1.6, 0.4, 3.5), (1.6, 0.4, 3.5), (1.6, 0.4, 3.2)], 0.1, 8, RUSTED)
    b.tube("metal", [(0, 0.4, 3.5), (0, -2.0, 3.5), (0, -2.6, 2.6)], 0.1, 8, RUSTED)
    valve(b, 0, -2.2, 1.2, 0.26)
    b.cyl("metal", 0, -1.9, 0, 1.4, 0.06, sides=6, tint=RUSTED)
    for x, y, l in ((-0.3, -2.9, None), (0.45, -3.0, None), (2.6, -2.9, 40)):
        drum(b, x, y, 0, (0.5, 0.32, 0.62), lying=l)
    b.light("aether", 0, -2.8, 1.8, 9)
    return b


def ds_drillcamp():
    """The crew's hut: tin roof on a timber frame, bunks' stovepipe, water barrel, tools and pipe at the door."""
    b = Build("ds_drillcamp", 614)
    x0, x1, y0, y1 = -2.6, 2.6, -1.3, 2.3
    for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, 0, turn):
            holes = [(0.7, 1.9, 1.1, 2.0), (3.0, 4.1, 0.0, 2.2)] if turn == 0 else ([(1.2, 2.4, 1.1, 2.0)] if turn != 180 else [])
            b.wall("plank", w, -0.4, 2.7 if turn != 180 else 2.1, holes, foot=0.6)
            for o in holes:
                b.door(o, tint=(0.4, 0.3, 0.22)) if o[2] < 0.5 else b.window(o, 2, 2, IRON, sill="timber", lintel="timber", lit=0.95)
    b.slope("corrugated", ((x0 - 0.4, y0 - 1.5, 3.05), (x1 + 0.4, y0 - 1.5, 3.05)), ((x0 - 0.4, y1 + 0.3, 2.05), (x1 + 0.4, y1 + 0.3, 2.05)), 0.08)
    for x in (x0 - 0.2, x1 + 0.2):
        b.beam("timber", (x, y0 - 1.35, -0.2), (x, y0 - 1.35, 3.0), 0.12)
    b.box("plank", (x0 - 0.3, y0 - 1.5, 0.0), (x1 + 0.3, y0, 0.14), (0.7, 0.6, 0.5))
    stack(b, 1.6, 1.6, 2.0, 4.0, 0.13, RUSTED)
    b.lamp(0, y0 - 1.2, 2.9)
    drum(b, -2.1, y0 - 0.6, 0.14, (0.6, 0.5, 0.42))
    for k, (y, z) in enumerate(((0.0, 0.15), (0.34, 0.15), (0.17, 0.44))):
        pipe(b, (3.3 + y, -2.4, z), (3.3 + y, 2.2, z), 0.15, rusty(b), sides=8)
    return b


def ds_pipepost():
    """Trestle for the overground pipeline; the pipe lies at 3.4 m."""
    b = Build("ds_pipepost", 615)
    for s in (-1, 1):
        b.girder((0, s * 0.85, -0.6), (0, s * 0.3, 3.3), 0.2, RUSTED)
        b.box("cutstone", (-0.3, s * 0.88 - 0.3, -0.7), (0.3, s * 0.88 + 0.3, 0.2), SAND_STONE)
    for z, w in ((1.1, 0.64), (2.2, 0.48)):
        b.beam("metal", (0, -w, z), (0, w, z), 0.1, 0.12, RUSTED)
    b.beam("metal", (0, -0.72, 0.3), (0, 0.48, 2.2), 0.07, 0.07, RUSTED)
    b.beam("metal", (0, 0.72, 0.3), (0, -0.48, 2.2), 0.07, 0.07, RUSTED)
    b.box("metal", (-0.18, -0.6, 2.98), (0.18, 0.6, 3.12), IRON)
    b.tube("metal", [(-0.16, 0, 3.4), (0.16, 0, 3.4)], 0.4, 12, BRASS)
    return b


def ds_pipe():
    """A length of the pipeline with a lit sight ring in the middle."""
    b = Build("ds_pipe", 616)
    b.tube("rust", [(-5, 0, 0), (5, 0, 0)], 0.28, 10, (0.95, 0.85, 0.78))
    b.flanges((-5, 0, 0), (5, 0, 0), 0.28, 3, RUSTED)
    b.tube("aether", [(-0.16, 0, 0), (0.16, 0, 0)], 0.32, 10)
    for x in (-0.24, 0.24):
        b.tube("metal", [(x - 0.07, 0, 0), (x + 0.07, 0, 0)], 0.42, 10, BRASS)
    return b


# ---------------------------------------------------------------- Mesa: the temple

def pillar(b, x, y, z0, z1, r, tint, engaged=False):
    """Column with a stepped base and a flared capital."""
    b.box("cutstone", (x - r * 1.45, y - r * 1.45, z0), (x + r * 1.45, y + r * 1.45, z0 + r * 0.7), tint)
    b.tube("cutstone", [(x, y, z0 + r * 0.7), (x, y, z0 + (z1 - z0) * 0.4), (x, y, z1 - r * 1.7)], [r, r * 0.97, r * 0.82], 12, tint, cap=False)
    b.tube("cutstone", [(x, y, z1 - r * 1.8), (x, y, z1 - r * 1.6)], r * 1.0, 12, mul(tint, 0.9))
    b.tube("cutstone", [(x, y, z1 - r * 1.6), (x, y, z1 - r * 0.5)], [r * 0.84, r * 1.4], 12, tint, cap=False)
    b.box("cutstone", (x - r * 1.5, y - r * 1.5, z1 - r * 0.5), (x + r * 1.5, y + r * 1.5, z1), tint)


def ds_temple():
    """Rock-cut front: six columns under a pediment, a round shrine between half pediments above, the cliff left rough about it.
    An expedition's scaffold stands at one side; something inside is lit."""
    b = Build("ds_temple", 621)
    t, d = RED_STONE, mul(RED_STONE, 0.8)
    back, top = 3.4, 17.5
    # The recess the front is carved in.
    b.box("rock", (-9.0, back, -0.5), (9.0, back + 1.6, top), (0.95, 0.56, 0.38), skip="Y")
    b.box("rock", (-9.0, -0.4, top - 0.8), (9.0, back + 1.6, top + 1.4), (0.95, 0.56, 0.38))
    for s in (-1, 1):                            # rough cliff to each side, stepped back
        for k, (x0, x1, y, z) in enumerate(((8.6, 11.4, -0.6, top + 1.6), (11.0, 13.6, 0.4, top - 1.2), (13.2, 15.4, 1.4, top - 4.0))):
            bays = 5
            for i in range(bays):
                z0, z1 = z * i / bays - (0.6 if i == 0 else 0), z * (i + 1) / bays
                j = b.rnd.uniform(-0.35, 0.35)
                b.box("rock", (min(s * x0, s * x1) - b.rnd.uniform(0, 0.25), y + j, z0), (max(s * x0, s * x1) + b.rnd.uniform(0, 0.25), back + 2.6, z1), b.tone((0.95, 0.56, 0.38), 0.1), skip="Y")
        for x, y, r in ((10.0, -1.2, 0.8), (12.2, -0.4, 1.1), (14.4, 0.6, 0.9)):
            chunk(b, "rock", (s * x, y, 0.2), r, (0.95, 0.56, 0.38))
    # Platform and steps.
    b.box("cutstone", (-8.2, -1.2, -0.5), (8.2, back, 0.9), t, skip="z")
    steps(b, 0, -1.2, 0.9, 7.0, 5, "cutstone", mul(t, 0.95), 0.18, 0.36)
    # Lower order.
    h1 = 8.0
    with b.at(-7.6, 1.6):
        holes = [(6.1, 9.1, 0.9, 6.2), (1.5, 2.9, 0.9, 4.6), (12.3, 13.7, 0.9, 4.6)]
        painted(b, "cutstone", 15.2, 0.9, h1, holes, t)
        for o in holes:
            b.face("plate", [(o[0], 1.55, o[2]), (o[1], 1.55, o[2]), (o[1], 1.55, o[3]), (o[0], 1.55, o[3])], DARK)
            b.box("cutstone", (o[0] - 0.4, -0.22, o[2]), (o[0], 0.0, o[3] + 0.4), t)
            b.box("cutstone", (o[1], -0.22, o[2]), (o[1] + 0.4, 0.0, o[3] + 0.4), t)
            b.box("cutstone", (o[0] - 0.6, -0.34, o[3]), (o[1] + 0.6, 0.0, o[3] + 0.55), t)
    # The lit seal in the middle door: rings of aether round a dark eye.
    with b.at(0, 3.0, 3.5):
        for r in (1.25, 0.8, 0.38):
            b.ring("aether", (0, 0, 0), (0, 1, 0), r, 0.11, 24)
        for k in range(8):
            a = math.tau * k / 8
            b.beam("aether", (math.cos(a) * 0.42, 0, math.sin(a) * 0.42), (math.cos(a) * 1.2, 0, math.sin(a) * 1.2), 0.05, 0.05)
    b.light("aether", 0, 0.6, 3.6, 16)
    for x in (-6.9, -4.3, -2.1, 2.1, 4.3, 6.9):
        pillar(b, x, -0.1, 0.9, h1, 0.55, t)
    b.box("cutstone", (-7.9, -0.95, h1), (7.9, back, h1 + 0.8), t)
    b.box("cutstone", (-8.2, -1.25, h1 + 0.8), (8.2, back, h1 + 1.1), mul(t, 0.92))
    for k in range(17):                          # frieze
        x = -7.4 + k * 0.925
        b.box("cutstone", (x - 0.18, -1.05, h1 + 0.15), (x + 0.18, -0.95, h1 + 0.7), d, skip="Y")
    z2 = h1 + 1.1
    plate(b, "cutstone", [(-4.6, z2), (4.6, z2), (0, z2 + 1.9)], -0.9, 1.4, t)
    b.tube("cutstone", [(0, -1.0, z2 + 0.75), (0, -0.88, z2 + 0.75)], 0.5, 14, mul(t, 1.1))
    b.ring("aether", (0, -1.0, z2 + 0.75), (0, 1, 0), 0.5, 0.08, 14)
    # Upper order: half pediments each side of a round shrine.
    h2 = 14.6
    b.box("cutstone", (-7.9, 1.0, z2), (7.9, back, z2 + 1.0), t)
    for s in (-1, 1):
        for x in (4.2, 7.0):
            pillar(b, s * x, 0.6, z2 + 0.2, h2 - 0.6, 0.4, t)
        lo, hi = sorted((s * 3.6, s * 7.6))
        b.box("cutstone", (lo, 1.4, z2 + 0.5), (hi, back, h2 - 0.6), d)
        b.box("cutstone", (min(s * 3.5, s * 7.7), -0.1, h2 - 0.6), (max(s * 3.5, s * 7.7), back, h2), t)
        tri = [(s * 3.6, h2), (s * 7.6, h2), (s * 3.6, h2 + 1.7)]
        plate(b, "cutstone", tri if s > 0 else [tri[1], tri[0], tri[2]], 0.0, back, t)
        b.box("cutstone", (s * 5.6 - 0.6, 1.1, z2 + 1.4), (s * 5.6 + 0.6, 1.5, z2 + 3.6), DARK)
        # A guardian in each niche, worn smooth.
        b.tube("cutstone", [(s * 5.6, 1.0, z2 + 1.2), (s * 5.6, 1.0, z2 + 2.4), (s * 5.6, 1.0, z2 + 2.9)], [0.42, 0.36, 0.2], 8, t)
        b.tube("cutstone", [(s * 5.6, 1.0, z2 + 2.85), (s * 5.6, 1.0, z2 + 3.1), (s * 5.6, 1.0, z2 + 3.35)], [0.16, 0.24, 0.12], 8, t)
    b.cyl("cutstone", 0, 1.6, z2 + 0.2, h2 - 0.4, 1.5, sides=14, tint=d)
    for k in range(5):
        a = math.radians(-90 + (k - 2) * 38)
        pillar(b, math.cos(a) * 2.0, 1.6 + math.sin(a) * 2.0, z2 + 0.2, h2 - 0.5, 0.26, t)
    b.box("cutstone", (-0.5, 0.0, z2 + 1.2), (0.5, 0.35, z2 + 3.4), DARK)
    bowl(b, "cutstone", 0, 1.6, [(2.5, h2 - 0.5), (2.5, h2 + 0.0), (2.0, h2 + 0.1), (1.0, h2 + 1.3), (0.35, h2 + 1.8), (0.35, h2 + 2.1), (0.6, h2 + 2.4), (0.5, h2 + 2.9), (0.05, h2 + 3.2)], 14, t)
    # Scaffold on the right: poles, two lifts of boards, a floodlight, ladders.
    xs, ys = (9.2, 11.6, 14.0), (-3.0, -1.5)
    for x in xs:
        for y in ys:
            b.beam("timber", (x, y, -0.3), (x, y, 7.4), 0.13)
    for z in (2.6, 5.2):
        for y in ys:
            b.beam("timber", (xs[0] - 0.3, y, z), (xs[-1] + 0.3, y, z), 0.1)
        b.box("plank", (xs[0] - 0.2, ys[0] - 0.1, z + 0.05), (xs[-1] + 0.2, ys[1] + 0.1, z + 0.13), (0.8, 0.68, 0.52))
        b.rail_guard([(xs[0], ys[0], z + 0.13), (xs[-1], ys[0], z + 0.13)], 0.95, IRON)
    b.beam("timber", (xs[0], ys[0], 0.2), (xs[1], ys[0], 2.5), 0.08)
    b.beam("timber", (xs[1], ys[0], 2.8), (xs[2], ys[0], 5.1), 0.08)
    b.ladder((9.9, -3.5, 0), (9.9, -3.15, 3.6), 0.45)
    b.ladder((13.1, -2.4, 2.7), (13.1, -1.9, 6.2), 0.45)
    with b.at(9.2, -3.0, 7.5, -50, 15):
        b.tube("metal", [(0, 0.35, 0), (0, -0.1, 0), (0, -0.3, 0)], [0.15, 0.32, 0.38], 12, BRASS)
        b.tube("glass", [(0, -0.29, 0), (0, -0.32, 0)], 0.34, 12)
    b.light("amber", 8.6, -3.4, 7.0, 14)
    # Fire bowls at the foot of the steps.
    for s in (-1, 1):
        b.box("cutstone", (s * 5.2 - 0.5, -3.1, -0.4), (s * 5.2 + 0.5, -2.1, 0.8), t)
        bowl(b, "metal", s * 5.2, -2.6, [(0.2, 0.8), (0.3, 1.0), (0.75, 1.45), (0.62, 1.45), (0.5, 1.3)], 12, BRASS)
        b.cyl("aether", s * 5.2, -2.6, 1.3, 1.42, 0.55, sides=10)
        b.light("aether", s * 5.2, -2.9, 1.9, 8)
    return b


def ds_stele():
    """Carved way-stone, a pair of which mark the temple road; its glyphs still hold a little light."""
    b = Build("ds_stele", 622)
    t = RED_STONE
    b.box("cutstone", (-0.75, -0.5, -0.4), (0.75, 0.5, 0.35), t)
    b.box("cutstone", (-0.62, -0.38, 0.35), (0.62, 0.38, 0.55), mul(t, 0.9))
    out = [(-0.5, 0.55), (0.5, 0.55), (0.42, 3.0), (0.25, 3.3), (0, 3.42), (-0.25, 3.3), (-0.42, 3.0)]
    plate(b, "cutstone", out, -0.24, 0.24, t)
    for f in (-1, 1):
        with b.at(0, 0, 0, 0 if f < 0 else 180):
            b.ring("aether", (0, -0.25, 2.75), (0, 1, 0), 0.24, 0.05, 14)
            b.box("aether", (-0.05, -0.27, 2.7), (0.05, -0.24, 2.8), skip="Y")
            for k in range(4):
                z = 2.2 - k * 0.38
                w = (0.3, 0.2, 0.28, 0.16)[k]
                b.box("cutstone", (-w, -0.265, z), (w, -0.24, z + 0.09), mul(t, 0.45), skip="Y")
                b.box("cutstone", (-0.28 + 0.1 * k, -0.265, z - 0.19), (-0.16 + 0.1 * k, -0.24, z - 0.05), mul(t, 0.45), skip="Y")
    return b


def ds_shrine():
    """Small wayside shrine: a canopy on four columns over a broken idol, offerings at its feet."""
    b = Build("ds_shrine", 623)
    t = RED_STONE
    b.box("cutstone", (-2.2, -2.0, -0.4), (2.2, 2.0, 0.35), t, skip="z")
    b.box("cutstone", (-1.9, -1.7, 0.35), (1.9, 1.7, 0.55), mul(t, 0.95), skip="z")
    for sx in (-1, 1):
        for sy in (-1, 1):
            if (sx, sy) == (1, -1):              # one is down
                b.tube("cutstone", [(1.4, -1.2, 0.55), (1.4, -1.2, 1.3)], 0.24, 10, t)
                b.tube("cutstone", [(2.5, -2.2, 0.22), (3.3, -0.6, 0.22)], 0.23, 10, t)
                continue
            pillar(b, sx * 1.4, sy * 1.2, 0.55, 3.4, 0.24, t)
    b.box("cutstone", (-1.9, -1.7, 3.4), (0.9, 1.7, 3.8), t)
    b.box("cutstone", (0.9, -0.2, 3.4), (1.9, 1.7, 3.8), mul(t, 0.95))
    b.box("cutstone", (-1.6, -1.3, 3.8), (0.7, 1.4, 4.05), mul(t, 0.9))
    b.box("cutstone", (-0.6, 0.2, 0.55), (0.6, 1.2, 1.3), t)
    b.tube("cutstone", [(0, 0.7, 1.3), (0, 0.7, 1.9), (0, 0.7, 2.35), (0, 0.66, 2.55)], [0.45, 0.36, 0.42, 0.18], 9, mul(t, 0.9))
    with frame(b, Matrix.Translation((0.7, -0.4, 0.72)) @ Matrix.Rotation(0.9, 4, "X")):   # its head
        b.tube("cutstone", [(0, 0, -0.2), (0, 0, 0), (0, 0, 0.24)], [0.14, 0.24, 0.12], 9, mul(t, 0.9))
    for x, y in ((-0.45, -0.5), (-0.2, -0.75), (0.15, -0.95), (-0.75, -0.8)):
        b.cyl("linen", x, y, 0.55, 0.55 + b.rnd.uniform(0.12, 0.3), 0.05, sides=6, tint=(0.95, 0.9, 0.78))
    bowl(b, "metal", -1.0, -0.2, [(0.08, 0.55), (0.12, 0.65), (0.28, 0.85), (0.2, 0.8)], 10, BRASS)
    b.cyl("aether", -1.0, -0.2, 0.76, 0.82, 0.2, sides=8)
    b.light("aether", -0.8, -0.6, 1.3, 8)
    return b


def ds_dig():
    """The expedition's trench: a half-freed colossal head, shored planks, a sieve, crates, a lamp on a tripod."""
    b = Build("ds_dig", 624)
    t = RED_STONE
    m = Mound(2.3, 1.7, 1.0, 9)
    with b.at(0.4, 1.4):
        m.skin(b, "soil", (0.95, 0.62, 0.45))
    with frame(b, Matrix.Translation((0.2, 0.5, 0.75)) @ Matrix.Rotation(math.radians(-24), 4, "X") @ Matrix.Rotation(math.radians(14), 4, "Y")):
        b.tube("cutstone", [(0, 0, -0.9), (0, 0, -0.5), (0, 0, 0.2), (0, 0, 0.75), (0, 0, 1.0)], [0.75, 0.95, 1.05, 0.95, 0.6], 12, t)
        b.box("cutstone", (-1.15, -1.1, 0.72), (1.15, 0.9, 1.05), mul(t, 0.92))              # crown
        b.box("cutstone", (-0.85, -0.9, 1.05), (0.85, 0.7, 1.45), t)
        b.beam("cutstone", (0, -1.0, 0.5), (0, -1.22, -0.1), 0.24, 0.24, t)                   # nose, brows, eyes, mouth
        for s in (-1, 1):
            b.beam("cutstone", (s * 0.12, -1.05, 0.5), (s * 0.68, -0.84, 0.46), 0.14, 0.14, t)
            b.box("cutstone", (s * 0.42 - 0.17, -1.0, 0.18), (s * 0.42 + 0.17, -0.85, 0.34), DARK)
        b.box("cutstone", (-0.34, -1.02, -0.42), (0.34, -0.85, -0.3), mul(t, 0.4))
    for x in (-2.4, 2.4):
        b.beam("timber", (x, -1.6, -0.3), (x, -1.6, 1.0), 0.12)
        b.beam("timber", (x, 1.0, -0.3), (x, 1.0, 1.0), 0.12)
        b.box("plank", (x - 0.05, -1.7, 0.0), (x + 0.05, 1.1, 0.7), (0.8, 0.66, 0.5))
    b.beam("timber", (-1.6, -2.3, 0), (-1.2, -2.3, 1.0), 0.07)                                 # sieve
    b.beam("timber", (-0.4, -2.3, 0), (-0.8, -2.3, 1.0), 0.07)
    b.box("plank", (-1.7, -2.7, 0.95), (-0.3, -1.9, 1.12), (0.8, 0.66, 0.5))
    crates(b, ((2.0, -2.5, 0.65, 0), (2.7, -2.1, 0.5, 0)))
    for a in (0, 120, 240):
        b.beam("timber", (-2.9 + 0.5 * math.cos(math.radians(a)), -2.4 + 0.5 * math.sin(math.radians(a)), 0), (-2.9, -2.4, 2.0), 0.05)
    b.lamp(-2.9, -2.4, 2.3, size=0.2)
    return b


# ---------------------------------------------------------------- Plateau: the observatory

def ds_observatory():
    """Stone drum under a copper dome, its shutter open on a brass telescope; a keeper's house on one side,
    an aether receiver mast on the other."""
    b = Build("ds_observatory", 631)
    cy, r, n = 6.4, 6.0, 16
    b.cyl("cutstone", 0, cy, -0.6, 0.7, r + 0.45, sides=n, tint=SAND_STONE)
    z1 = 6.0
    c = [(r * math.cos(math.tau * (i + 0.5) / n), cy + r * math.sin(math.tau * (i + 0.5) / n)) for i in range(n)]
    for i in range(n):
        p, q = c[i], c[(i + 1) % n]
        turn = math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))
        w = math.dist(p, q)
        front = i == 11
        with b.at(p[0], p[1], 0, turn):
            holes = [(w / 2 - 0.75, w / 2 + 0.75, 0.7, 3.4)] if front else ([(w / 2 - 0.5, w / 2 + 0.5, 2.4, 4.8)] if i % 2 else [])
            b.wall("stucco", w, 0.7, z1, holes, foot=0.7)
            for o in holes:
                if front:
                    b.door(o, leaves=2, tint=(0.24, 0.42, 0.40), transom=0.6)
                else:
                    b.window(o, 2, 4, BRASS, lit=0.95)
            b.box("cutstone", (-0.22, -0.16, 0.7), (0.22, 0.1, z1), SAND_STONE)
            b.box("cutstone", (-0.15, -0.35, z1), (w + 0.15, 0.2, z1 + 0.5), SAND_STONE)
            b.box("metal", (-0.05, -0.2, z1 + 0.5), (w + 0.05, 0.1, z1 + 0.8), BRASS)
    steps(b, 0, cy - r - 0.35, 0.7, 3.4, 4, "cutstone", SAND_STONE, 0.175, 0.36)
    for s in (-1, 1):
        b.bracket_lamp(s * 1.35, cy - r + 0.02, 3.6, 0.6)
    # Dome: copper gone green on top, ribs, the shutter gap facing the way in and up.
    ds = 20
    gap = (14, 15)
    R = r - 0.15
    prof = [(R * math.cos(math.radians(a)), z1 + 0.8 + R * 0.98 * math.sin(math.radians(a))) for a in (0, 14, 28, 42, 56, 70, 82)]
    dome(b, "metal", 0, cy, prof, ds, (0.62, 0.42, 0.28), gap)
    for i in range(ds):
        a = math.tau * i / ds
        if i % 2 == 0 or i in (14, 16):
            for (ra, za), (rb, zb) in zip(prof, prof[1:]):
                b.beam("metal", (ra * 1.01 * math.cos(a), cy + ra * 1.01 * math.sin(a), za), (rb * 1.01 * math.cos(a), cy + rb * 1.01 * math.sin(a), zb), 0.16 if i in (14, 16) else 0.09, 0.14, BRASS if i in (14, 16) else VERDIGRIS)
    b.cyl("metal", 0, cy, prof[-1][1] - 0.05, prof[-1][1] + 0.35, prof[-1][0] + 0.15, 0.3, 16, VERDIGRIS)
    b.cyl("metal", 0, cy, prof[-1][1] + 0.3, prof[-1][1] + 1.8, 0.07, 0.02, 6, BRASS)
    b.cyl("soil", 0, cy, z1 + 0.7, z1 + 0.82, R - 0.1, sides=n, tint=grey(0.25))
    # Telescope through the shutter.
    base = Vector((0, cy + 0.8, z1 + 1.6))
    d = Vector((0, -math.cos(math.radians(38)), math.sin(math.radians(38))))
    b.tube("metal", [base - d * 1.6, base - d * 1.2, base - d * 0.6], [0.3, 0.34, 0.34], 14, IRON)
    b.tube("metal", [base - d * 0.6, base + d * 3.4], 0.62, 14, BRASS)
    b.tube("metal", [base + d * 3.2, base + d * 6.4, base + d * 7.2], [0.78, 0.78, 0.95], 14, BRASS)
    b.tube("aether", [base + d * 7.15, base + d * 7.24], 0.8, 14)
    for k in (0.4, 3.2, 5.0):
        b.tube("metal", [base + d * k, base + d * (k + 0.2)], 0.86, 14, IRON)
    b.beam("metal", (-1.0, cy + 0.8, z1 + 0.8), (-0.6, cy + 0.8, z1 + 1.9), 0.3, 0.5, IRON)
    b.beam("metal", (1.0, cy + 0.8, z1 + 0.8), (0.6, cy + 0.8, z1 + 1.9), 0.3, 0.5, IRON)
    b.light("aether", 0, cy - 2.4, z1 + 4.6, 12)
    # Keeper's house.
    x0, x1, y0, y1 = -12.6, -5.4, 3.6, 9.2
    for turn, x, y, w in ((0, x0, y0, x1 - x0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, 0, turn):
            holes = [(0.9, 2.0, 1.2, 2.8), (2.8, 3.9, 0.3, 2.7), (4.7, 5.8, 1.2, 2.8)] if turn == 0 else spaced(w, 2, 1.1, 1.2, 2.8)
            b.wall("stucco", w, -0.5, 3.6, holes, foot=0.65)
            for o in holes:
                b.door(o, tint=(0.24, 0.42, 0.40)) if o[2] < 0.5 else b.window(o, 2, 3, IRON, lit=0.95)
    b.roof("claytile", x0, x1 + 0.6, y0, y1, 3.6, 5.6, 0.4)
    b.gable("stucco", y0, y1, 3.6, 5.6, x0, -1)
    chimney(b, -11.2, 7.6, 4.2, 6.6, 2, SAND_STONE, mat="cutstone")
    # Receiver mast with its rings, on a low plinth, cable to the dome.
    b.box("cutstone", (8.2, 4.4, -0.5), (12.0, 8.2, 0.7), SAND_STONE, skip="z")
    lattice(b, 10.1, 6.3, 0.7, 12.5, 1.2, 0.35, 6, (0.42, 0.40, 0.38), 0.08, 0.16)
    for k, rr in enumerate((1.7, 1.25, 0.8)):
        z = 9.4 + k * 1.3
        b.ring("metal", (10.1, 6.3, z), (0, 0, 1), rr, 0.12, 20, BRASS)
        for a in range(4):
            q = math.tau * a / 4 + 0.785
            b.beam("metal", (10.1 + math.cos(q) * 0.45, 6.3 + math.sin(q) * 0.45, z), (10.1 + math.cos(q) * (rr - 0.05), 6.3 + math.sin(q) * (rr - 0.05), z), 0.06, 0.06, BRASS)
    b.cyl("aether", 10.1, 6.3, 12.6, 13.7, 0.3, 0.22, 8)
    b.cyl("metal", 10.1, 6.3, 13.7, 15.2, 0.12, 0.02, 6, BRASS)
    b.light("aether", 10.1, 5.4, 12.6, 12)
    b.tube("metal", [(9.8, 6.3, 9.3), (7.8, 6.3, 8.0), (5.6, 6.4, 7.0)], 0.05, 5, IRON)
    b.box("coachwork", (8.7, 3.6, 0), (10.0, 4.4, 1.7), (0.24, 0.42, 0.40))
    for x in (9.05, 9.65):
        b.gauge(x, 3.6, 1.25, 0.17)
    # Terrace wall and a sundial before the door.
    for s in (-1, 1):
        b.box("cutstone", (min(s * 5.6, s * 12.8), -2.0, -0.5), (max(s * 5.6, s * 12.8), -1.6, 0.75), SAND_STONE)
        b.box("cutstone", (s * 5.6 - 0.35, -2.15, -0.5), (s * 5.6 + 0.35, -1.45, 1.15), SAND_STONE)
    return b


def ds_pole():
    """Telegraph pole; its wires hang at 6.2 m."""
    b = Build("ds_pole", 632)
    b.tube("timber", [(0, 0, -0.6), (0, 0, 7.0)], [0.15, 0.1], 8, grey(0.8))
    b.cyl("metal", 0, 0, 7.0, 7.08, 0.14, sides=8, tint=IRON)
    for z, w in ((6.5, 1.0), (5.8, 0.75)):
        b.beam("timber", (0, -w, z), (0, w, z), 0.1, 0.12, grey(0.75))
        for s in (-1, 1):
            b.beam("metal", (0, s * w * 0.6, z), (0, s * 0.08, z - 0.5), 0.03, 0.04, IRON)
            for y in (w * 0.92, w * 0.45):
                b.cyl("aether", 0.0, s * y, z + 0.06, z + 0.22, 0.05, 0.035, 6)
    return b


def ds_wire():
    """Four sagging wires between two poles."""
    b = Build("ds_wire", 633)
    for y, z in ((-0.92, 0.45), (0.92, 0.45), (-0.69, -0.25), (0.69, -0.25)):
        pts = [(-5 + 10 * i / 6, y, z - 0.42 * (1 - ((i - 3) / 3) ** 2)) for i in range(7)]
        b.tube("metal", pts, 0.012, 3, (0.12, 0.11, 0.1), cap=False)
    return b


def ds_windpump():
    """Wind pump over a stone trough, on a braced tower."""
    b = Build("ds_windpump", 634)
    lattice(b, 0, 0, -0.3, 7.6, 1.25, 0.28, 5, (0.62, 0.58, 0.52), 0.07, 0.12)
    b.box("plank", (-0.7, -0.7, 7.0), (0.7, 0.7, 7.08), grey(0.7))
    hub = Vector((0, -0.75, 8.1))
    b.tube("metal", [(0, 0.5, 8.1), hub], 0.12, 8, IRON)
    b.tube("metal", [hub, hub + Vector((0, -0.18, 0))], [0.22, 0.1], 10, BRASS)
    for i in range(16):
        a = math.tau * i / 16
        d, s = Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0.45, math.cos(a)))
        two(b, "metal", [hub + d * 0.55 - s * 0.09, hub + d * 0.55 + s * 0.09, hub + d * 1.85 + s * 0.26, hub + d * 1.85 - s * 0.26], (0.72, 0.68, 0.6) if i % 4 else RED, d)
    for rr in (0.6, 1.55):
        b.ring("metal", hub, (0, 1, 0), rr, 0.05, 16, IRON)
    b.beam("metal", (0, 0.4, 8.1), (0, 2.3, 8.2), 0.07, 0.07, IRON)
    two(b, "metal", [(0, 1.7, 7.75), (0, 2.9, 7.55), (0, 2.9, 8.8), (0, 1.7, 8.55)], RED, (0, 1, 0))
    b.cyl("metal", 0, 0, -0.3, 7.6, 0.05, sides=6, tint=RUSTED)
    b.tube("rust", [(0, 0, 1.1), (1.7, 0, 1.1), (1.9, 0, 0.85)], 0.07, 8)
    b.box("cutstone", (1.5, -1.3, -0.3), (2.9, 1.3, 0.12), SAND_STONE)
    for lo, hi in (((1.5, -1.3), (1.7, 1.3)), ((2.7, -1.3), (2.9, 1.3)), ((1.7, -1.3), (2.7, -1.1)), ((1.7, 1.1), (2.7, 1.3))):
        b.box("cutstone", (*lo, 0.12), (*hi, 0.75), SAND_STONE)
    b.face("water", [(1.7, -1.1, 0.6), (2.7, -1.1, 0.6), (2.7, 1.1, 0.6), (1.7, 1.1, 0.6)])
    return b


def ds_weather():
    """Weather station: louvred box on legs, a vane mast with cup wheel, a theodolite, a chart table."""
    b = Build("ds_weather", 635)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.beam("timber", (-1.5 + sx * 0.45, 0.4 + sy * 0.4, -0.2), (-1.5 + sx * 0.4, 0.4 + sy * 0.35, 1.3), 0.08, tint=LIMEWASH)
    b.box("stucco", (-2.05, -0.1, 1.3), (-0.95, 0.9, 1.4), LIMEWASH)
    for k in range(6):
        z = 1.42 + k * 0.14
        b.box("stucco", (-2.0 + 0.02 * (k % 2), -0.06, z), (-1.0, 0.86, z + 0.09), LIMEWASH)
    b.box("stucco", (-1.95, 0.0, 1.4), (-1.05, 0.8, 2.25), mul(LIMEWASH, 0.5))
    b.roof("stucco", -2.05, -0.95, -0.1, 0.9, 2.28, 2.55, 0.12, 0.05, "metal")
    b.cyl("metal", 0.6, 1.0, -0.3, 5.0, 0.06, 0.04, 8, IRON)
    for a in (30, 150, 270):
        b.beam("metal", (0.6, 1.0, 3.4), (0.6 + 1.7 * math.cos(math.radians(a)), 1.0 + 1.7 * math.sin(math.radians(a)), 0.0), 0.02, 0.02, IRON)
    for k in range(4):
        a = math.tau * k / 4 + 0.4
        p = Vector((0.6 + 0.5 * math.cos(a), 1.0 + 0.5 * math.sin(a), 5.0))
        b.beam("metal", (0.6, 1.0, 5.0), p, 0.03, 0.03, BRASS)
        t = Vector((-math.sin(a), math.cos(a), 0)) * 0.1
        b.tube("metal", [p - t, p + t], [0.13, 0.02], 8, BRASS)
    b.beam("metal", (0.1, 0.8, 4.4), (1.2, 1.24, 4.4), 0.03, 0.03, BRASS)
    two(b, "metal", [(0.1, 0.8, 4.28), (-0.35, 0.62, 4.15), (-0.35, 0.62, 4.65), (0.1, 0.8, 4.52)], RED)
    for a in (90, 210, 330):                     # theodolite
        b.beam("timber", (1.7 + 0.5 * math.cos(math.radians(a)), -0.9 + 0.5 * math.sin(math.radians(a)), 0), (1.7, -0.9, 1.25), 0.05)
    b.cyl("metal", 1.7, -0.9, 1.25, 1.33, 0.14, sides=10, tint=BRASS)
    b.ring("metal", (1.7, -0.9, 1.52), (1, 0, 0), 0.17, 0.03, 14, BRASS)
    b.tube("metal", [(1.7, -0.66, 1.46), (1.7, -1.2, 1.6)], [0.05, 0.075], 10, BRASS)
    b.box("plank", (-0.7, -1.7, 0.78), (0.6, -0.9, 0.84), (0.8, 0.66, 0.5))
    for x in (-0.6, 0.5):
        for y in (-1.6, -1.0):
            b.beam("timber", (x, y, 0), (x, y, 0.78), 0.06)
    b.box("linen", (-0.5, -1.55, 0.84), (0.3, -1.05, 0.855), (0.95, 0.88, 0.7))
    b.lamp(0.45, -1.1, 1.42, size=0.11)
    b.beam("metal", (0.45, -0.95, 0.84), (0.45, -0.95, 1.45), 0.03, 0.03, IRON)
    b.beam("metal", (0.45, -0.95, 1.43), (0.45, -1.12, 1.43), 0.03, 0.03, IRON)
    return b


def ds_survey():
    """Surveyors' camp: an open-sided tent over a map table, crates, a trig pillar with its brass cap."""
    b = Build("ds_survey", 636)
    top = 2.9
    for s in (-1, 1):
        rows = [[(x, s * 1.7 * k, top - 0.95 * k - 0.07 * math.sin(math.pi * (x + 2.2) / 4.4)) for x in (-2.2, 0, 2.2)] for k in (0, 0.5, 1.0)]
        for r0, r1 in zip(rows, rows[1:]):
            for i in range(2):
                two(b, "sack", [r0[i], r0[i + 1], r1[i + 1], r1[i]], b.tone(CANVAS, 0.05), (0, 0, 1))
        for i in range(8):                       # scalloped edge
            x = -2.2 + i * 0.55
            two(b, "sack", [(x, s * 1.72, 1.94), (x + 0.55, s * 1.72, 1.94), (x + 0.45, s * 1.73, 1.66), (x + 0.1, s * 1.73, 1.66)], VERDIGRIS, (0, 0, 1))
        for x in (-2.15, 2.15):
            b.beam("timber", (x, s * 1.66, -0.2), (x, s * 1.66, 2.0), 0.08)
    for x in (-2.2, 2.2):
        b.beam("timber", (x, 0, -0.2), (x, 0, top + 0.1), 0.1)
    b.beam("timber", (-2.3, 0, top), (2.3, 0, top), 0.09)
    b.box("plank", (-1.2, -0.6, 0.8), (0.7, 0.6, 0.87), (0.8, 0.66, 0.5))
    for x in (-1.1, 0.6):
        for y in (-0.5, 0.5):
            b.beam("timber", (x, y, 0), (x, y, 0.8), 0.07)
    b.box("linen", (-1.0, -0.45, 0.87), (0.4, 0.4, 0.885), (0.95, 0.88, 0.7))
    for k in range(3):
        b.tube("linen", [(-0.9 + 0.1 * k, 0.5, 0.93 + 0.0 * k), (0.1 + 0.1 * k, 0.47, 0.93)], 0.045, 8, (0.95, 0.88, 0.72))
    b.lamp(-0.2, 0, top - 0.05, drop=0.3)
    crates(b, ((1.5, 0.9, 0.6, 0), (1.55, 0.95, 0.42, 0.6), (-1.7, 1.0, 0.5, 0)))
    b.tube("cutstone", [(3.0, -1.2, -0.3), (3.0, -1.2, 1.25)], [0.38, 0.27], 4, LIMEWASH)
    b.cyl("metal", 3.0, -1.2, 1.25, 1.33, 0.14, sides=10, tint=BRASS)
    return b


TARGETS = {f.__name__: f for f in (ds_airship, ds_fin, ds_freight, ds_castaway, ds_derrick, ds_pumpjack, ds_tanks, ds_drillcamp, ds_pipepost, ds_pipe,
                                   ds_temple, ds_stele, ds_shrine, ds_dig, ds_observatory, ds_pole, ds_wire, ds_windpump, ds_weather, ds_survey)}
LARGE = ("ds_airship", "ds_derrick", "ds_temple", "ds_observatory", "ds_pole", "ds_windpump", "ds_pipe")

if __name__ == "__main__":
    export(TARGETS, lambda n: "props" if n == "ds_wire" else "buildings" if n in LARGE else "town")
