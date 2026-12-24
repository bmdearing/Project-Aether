"""Forest Figment maps' own pieces: a windmill farm (Plains), a sawmill and its log flume (Aspen Grove),
a sealed barrow (Hills), a hydro dam and its power line (River Valley), with what stands along the way to each.

Run headless:  blender -b --factory-startup --python tools/blender/build_forest.py -- [name ...]
Writes doodads/buildings/fr_*.glb (large, fronts face -Y), town/fr_*.glb (small), props/fr_flume.glb and fr_line.glb.
JourneyBuilder.gd places them. Spans run 10 m along X with their ends at z 0.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from journey_kit import *  # noqa: E402,F403


# ---------------------------------------------------------------- Plains: the windmill farm

def fr_windmill():
    """Tower mill in full sail between a red barn and a pair of grain silos; steam engine shed against its foot."""
    b = Build("fr_windmill", 701)
    cy, n, h = 7.5, 12, 14.0
    r0, r1 = 4.4, 2.9
    b.cyl("cutstone", 0, cy, -0.6, 0.6, r0 + 0.4, sides=n, tint=FIELDSTONE)
    levels = [0.6, 4.4, 8.2, 11.4, h]
    for k, (za, zb) in enumerate(zip(levels, levels[1:])):
        ra, rb = (r0 + (r1 - r0) * z / h for z in (za, zb))
        for i in range(n):
            a0, a1 = math.tau * (i + 0.5) / n, math.tau * (i + 1.5) / n
            q = [(ra * math.cos(a0), cy + ra * math.sin(a0), za), (ra * math.cos(a1), cy + ra * math.sin(a1), za), (rb * math.cos(a1), cy + rb * math.sin(a1), zb), (rb * math.cos(a0), cy + rb * math.sin(a0), zb)]
            b.face("stucco", q, [grey(0.72 if k == 0 else 0.92)] * 2 + [grey(0.95)] * 2)
        b.cyl("timber", 0, cy, zb - 0.12, zb + 0.12, rb + 0.1, sides=n, tint=OAK)
    for z, w in ((2.6, 0.0), (5.6, 0.55), (9.2, 0.5)):       # door and windows up the front
        y = cy - (r0 + (r1 - r0) * z / h) * math.cos(math.pi / n)
        if not w:
            with b.at(-0.9, y - 0.12, 0):
                b.box("timber", (-0.2, -0.1, 0.6), (2.0, 0.5, 3.5), OAK)
                b.door((0.0, 1.8, 0.6, 3.3), -0.1, (0.42, 0.32, 0.24), 2)
        else:
            with b.at(-w, y - 0.05, 0, 0):
                b.box("timber", (-0.15, -0.05, z - 0.15), (2 * w + 0.15, 0.6, z + 1.45), OAK)
                b.window((0, 2 * w, z, z + 1.3), 2, 3, IRON, None, None, -0.02, 0.95)
    steps(b, 0, cy - r0 - 0.3, 0.6, 2.6, 4, "cutstone", FIELDSTONE, 0.15, 0.34)
    b.bracket_lamp(1.6, cy - r0 + 0.25, 3.7, 0.7)
    # Reefing stage round the waist.
    z = 4.4
    rr = r0 + (r1 - r0) * z / h
    pts = [(math.cos(math.tau * (i + 0.5) / n) * (rr + 1.3), cy + math.sin(math.tau * (i + 0.5) / n) * (rr + 1.3), z) for i in range(n + 1)]
    for i in range(n):
        a0, a1 = math.tau * (i + 0.5) / n, math.tau * (i + 1.5) / n
        inner = [(math.cos(a) * rr, cy + math.sin(a) * rr, z) for a in (a0, a1)]
        b.face("plank", [inner[0], pts[i], pts[i + 1], inner[1]], OAK)
        b.face("plank", [inner[1], pts[i + 1], pts[i], inner[0]], grey(0.5))
        b.beam("timber", Vector(inner[0]) - UP * 1.4, Vector(pts[i]) - UP * 0.1, 0.12, 0.12, OAK)
    b.rail_guard(pts, 1.0, IRON)
    # Cap, windshaft and four sails.
    b.cyl("metal", 0, cy, h, h + 0.3, r1 + 0.25, sides=16, tint=IRON)
    prof = [((r1 + 0.3) * math.cos(math.radians(a)), h + 0.3 + 3.0 * math.sin(math.radians(a))) for a in (0, 25, 50, 72, 86)]
    dome(b, "metal", 0, cy, prof, 16, COPPER)
    b.cyl("metal", 0, cy, h + 3.2, h + 4.4, 0.12, 0.02, 6, BRASS)
    hub = Vector((0, cy - r1 - 1.5, h + 1.0))
    b.tube("metal", [(0, cy, h + 1.3), hub], 0.3, 10, IRON)
    b.tube("metal", [hub + Vector((0, 0.3, 0)), hub - Vector((0, 0.45, 0))], [0.65, 0.3], 10, BRASS)
    for k in range(4):
        a = math.tau * k / 4 + 0.42
        d, s = Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0.22, math.cos(a)))
        b.beam("timber", hub, hub + d * 9.4, 0.2, 0.24, OAK)
        for i in range(12):
            p = hub + d * (1.8 + i * 0.66)
            b.beam("timber", p - s * 0.25, p + s * 1.75, 0.06, 0.06, OAK)
        for w in (0.85, 1.75):
            b.beam("timber", hub + d * 1.8 + s * w, hub + d * 9.1 + s * w, 0.06, 0.06, OAK)
        f = 9.1 if k != 2 else 5.4        # one sail half reefed
        two(b, "linen", [hub + d * 1.9 + s * 0.05, hub + d * f + s * 0.05, hub + d * f + s * 1.7, hub + d * 1.9 + s * 1.7], b.tone(SKIN, 0.05), d)
    b.beam("timber", (0, cy + 2.8, h + 1.6), (0, cy + 8.6, 0.6), 0.2, 0.2, OAK)
    # Barn, gable to the yard.
    x0, x1, y0, y1, e, rg = -15.5, -7.0, 3.0, 15.0, 5.0, 8.8
    mx = (x0 + x1) / 2
    for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, 0, turn):
            holes = [(2.45, 6.05, 0.0, 3.9)] if turn == 0 else (spaced(w, 3, 1.0, 2.0, 3.2) if turn != 180 else [])
            painted(b, "plank", w, -0.5, e, holes, BARNRED) if turn == 0 else b.wall("plank", w, -0.5, e, holes, foot=0.6)
            for o in holes:
                b.door(o, leaves=2, tint=(0.75, 0.3, 0.22)) if o[2] < 0.5 else b.window(o, 2, 2, IRON, "timber", "timber", lit=0.8)
    with frame(b, Matrix.Translation((mx, (y0 + y1) / 2, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z")):
        hx, hy = (y1 - y0) / 2, (x1 - x0) / 2
        b.roof("corrugated", -hx, hx, -hy, hy, e, rg, 0.5)
        for s in (-1, 1):
            p = [(s * hx, -hy, e), (s * hx, hy, e), (s * hx, 0, rg)]
            b.face("plank", p if s > 0 else p[::-1], BARNRED)
    b.box("timber", (mx - 0.9, y0 - 0.12, 5.3), (mx + 0.9, y0 + 0.02, 7.1), OAK)
    b.box("hay", (mx - 0.75, y0 - 0.2, 5.4), (mx + 0.75, y0, 6.3), STRAW)
    b.beam("timber", (mx, y0 + 0.5, 8.0), (mx, y0 - 1.5, 8.0), 0.2, 0.22, OAK)
    b.beam("metal", (mx, y0 - 1.3, 7.9), (mx, y0 - 1.3, 5.2), 0.03, 0.03, IRON)
    b.bracket_lamp(mx - 2.4, y0, 4.4, 0.6)
    for k, (x, y, zz) in enumerate(((-13.9, 1.4, 0), (-12.7, 1.6, 0), (-13.3, 1.5, 0.72), (-8.0, 1.9, 0))):
        with b.at(x, y, zz, b.rnd.uniform(-12, 12)):
            b.box("hay", (-0.62, -0.42, 0), (0.62, 0.42, 0.72), STRAW)
    # Silos and the auger that fills them.
    for x, y, r, zz in ((8.6, 6.0, 2.1, 9.2), (13.0, 7.2, 2.1, 10.6)):
        b.cyl("cutstone", x, y, -0.5, 0.5, r + 0.25, sides=16, tint=FIELDSTONE)
        b.cyl("corrugated", x, y, 0.5, zz, r, sides=16, tint=(0.95, 0.93, 0.9), cap=False)
        for q in range(5):
            b.cyl("metal", x, y, 1.0 + q * (zz - 1.4) / 4, 1.14 + q * (zz - 1.4) / 4, r + 0.05, sides=16, tint=IRON)
        b.cyl("metal", x, y, zz, zz + 1.5, r + 0.15, 0.25, 16, COPPER)
        b.cyl("metal", x, y, zz + 1.4, zz + 1.9, 0.3, sides=8, tint=IRON)
        b.ladder((x - 0.5, y - r - 0.15, 0), (x - 0.5, y - r - 0.15, zz), 0.45)
    b.tube("rust", [(7.4, 1.6, 0.6), (8.6, 6.0, 11.0)], 0.24, 9)
    b.box("plank", (6.6, 0.9, -0.2), (8.2, 2.2, 0.85), OAK)
    b.box("hay", (6.75, 1.05, 0.5), (8.05, 2.05, 0.95), STRAW)
    for x, y in ((9.6, 1.6), (10.3, 1.9), (9.9, 2.6)):
        bag(b, (x, y, 0), b.rnd.uniform(0, 360), 1.0)
    b.light("amber", 0, cy - r0 - 1.5, 3.2, 14)
    return b


def fr_fence():
    """A length of farm fence along the lane with a lantern on its tall post."""
    b = Build("fr_fence", 702)
    xs = (-1.8, 0.0, 1.8)
    for i, x in enumerate(xs):
        b.beam("timber", (x, 0, -0.6), (x + b.rnd.uniform(-0.04, 0.04), 0, 1.25 if i else 2.5), 0.15, 0.15, OAK)
    for z in (0.42, 0.95):
        for x0, x1 in zip(xs, xs[1:]):
            b.beam("timber", (x0 - 0.15, -0.1, z + b.rnd.uniform(-0.05, 0.05)), (x1 + 0.15, -0.1, z + b.rnd.uniform(-0.05, 0.05)), 0.06, 0.15, OAK)
    b.beam("timber", (-1.8, 0, 2.4), (-1.8, -0.6, 2.4), 0.08, 0.08, OAK)
    b.lamp(-1.8, -0.5, 2.36, drop=0.1)
    for x in (-1.1, 0.6, 1.4):
        tuft(b, x, 0.1, 0, 6, 0.5, (0.42, 0.48, 0.18))
    return b


def fr_traction():
    """Traction engine left hitched to its threshing drum."""
    b = Build("fr_traction", 703)
    green = (0.14, 0.32, 0.20)
    b.tube("metal", [(-1.9, 0, 1.45), (-1.7, 0, 1.45), (0.9, 0, 1.45)], [0.45, 0.52, 0.52], 14, green)
    for x in (-1.4, -0.4, 0.6):
        b.tube("metal", [(x - 0.04, 0, 1.45), (x + 0.04, 0, 1.45)], 0.55, 14, BRASS)
    b.box("metal", (0.8, -0.6, 0.7), (1.7, 0.6, 2.1), green)
    b.box("plank", (1.7, -0.65, 0.75), (2.9, 0.65, 0.85), OAK)
    b.box("rustplate", (2.3, -0.65, 0.85), (2.95, 0.65, 1.6))
    b.cyl("metal", -1.55, 0, 1.9, 3.3, 0.16, 0.2, 12, IRON)
    b.cyl("metal", -1.55, 0, 3.2, 3.42, 0.27, 0.22, 12, BRASS)
    b.cyl("metal", 0.2, 0, 1.9, 2.3, 0.2, 0.1, 10, BRASS)
    for s in (-1, 1):
        ironwheel(b, (1.35, s * 0.95, 0.98), 0.98, 0.42, lugs=18)
        ironwheel(b, (-1.55, s * 0.68, 0.6), 0.6, 0.26)
    ironwheel(b, (0.35, -0.78, 2.15), 0.55, 0.12, tint=RED)
    for x in (-1.9, 1.0, 2.9):
        b.beam("metal", (x, 0.55, 1.6 if x < 2 else 0.9), (x, 0.55, 2.95), 0.05, 0.05, IRON)
        b.beam("metal", (x, -0.55, 1.6 if x < 2 else 0.9), (x, -0.55, 2.95), 0.05, 0.05, IRON)
    b.box("corrugated", (-1.1, -0.8, 2.95), (3.1, 0.8, 3.02), (0.8, 0.8, 0.78))
    b.lamp(-1.95, 0, 1.9, drop=0.05, size=0.13)
    with b.at(0.6, 2.6, 0.55, 4):                # a hay waggon alongside
        b.box("plank", (-1.6, -0.75, 0.3), (1.6, 0.75, 0.4), OAK)
        b.box("hay", (-1.5, -0.7, 0.4), (1.5, 0.7, 1.35), STRAW)
        b.box("hay", (-1.2, -0.5, 1.35), (1.1, 0.5, 1.75), STRAW)
        for x in (-1.1, 1.1):
            for s in (-1, 1):
                cartwheel(b, (x, s * 0.88, 0.0), 0.55)
    return b


def fr_scarecrow():
    """Scarecrow in an old Directorate coat over a square of standing wheat."""
    b = Build("fr_scarecrow", 704)
    for i in range(7):
        for j in range(5):
            x, y = -1.8 + i * 0.6 + b.rnd.uniform(-0.15, 0.15), -1.2 + j * 0.6 + b.rnd.uniform(-0.15, 0.15)
            if abs(x) > 0.35 or abs(y) > 0.35:
                tuft(b, x, y, 0, 6, b.rnd.uniform(0.8, 1.05), (0.80, 0.62, 0.24), 0.1, 0.25)
    b.beam("timber", (0, 0, -0.5), (0.05, 0, 2.4), 0.1, 0.1, GREYWOOD)
    b.beam("timber", (-0.95, 0, 1.9), (0.95, 0, 1.98), 0.08, 0.08, GREYWOOD)
    coat = (0.10, 0.11, 0.16)
    b.tube("linen", [(0, 0, 0.85), (0.02, 0, 1.4), (0.04, 0, 1.95), (0.04, 0, 2.08)], [0.42, 0.28, 0.32, 0.12], 9, coat, cap=False)
    for s in (-1, 1):
        b.tube("linen", [(s * 0.2, 0, 1.92), (s * 0.85, 0, 1.94 + s * 0.03)], [0.15, 0.12], 7, coat)
        tuft(b, s * 0.92, 0, 1.94, 6, 0.28, STRAW, 0.05, 1.2)
    b.tube("sack", [(0.04, 0, 2.05), (0.05, 0, 2.25), (0.05, 0, 2.5)], [0.1, 0.19, 0.1], 8, (0.9, 0.76, 0.5))
    b.tube("hide", [(0.05, 0, 2.38), (0.05, 0, 2.41), (0.05, 0, 2.43), (0.05, 0, 2.7)], [0.42, 0.42, 0.2, 0.13], 10, (0.3, 0.22, 0.16))
    return b


def fr_well():
    """Farm well under a shingled hood, with its bucket and trough."""
    b = Build("fr_well", 705)
    b.cyl("cutstone", 0, 0, -0.4, 0.85, 0.95, 0.9, 12, FIELDSTONE, cap=False)
    b.tube("cutstone", [(0, 0, 0.85), (0, 0, -0.3)], 0.7, 12, grey(0.45), cap=False)
    b.ring("cutstone", (0, 0, 0.88), (0, 0, 1), 1.0, 0.3, 12, FIELDSTONE)
    b.cyl("water", 0, 0, 0.1, 0.12, 0.7, sides=12)
    for s in (-1, 1):
        b.beam("timber", (s * 0.95, 0, 0), (s * 0.95, 0, 2.5), 0.14, 0.14, OAK)
    b.tube("timber", [(-1.0, 0, 1.75), (1.15, 0, 1.75)], 0.1, 8, OAK)
    b.beam("metal", (1.15, 0, 1.75), (1.15, 0.35, 1.5), 0.04, 0.04, IRON)
    b.beam("sack", (0.1, 0, 1.75), (0.1, 0, 1.15), 0.03, 0.03, ROPE)
    b.cyl("plank", 0.1, 0, 0.85, 1.2, 0.15, 0.18, 9, OAK)
    b.roof("shingle", -1.1, 1.1, -0.85, 0.85, 2.25, 2.95, 0.15, 0.08)
    b.lamp(-0.6, -0.3, 2.2, drop=0.2, size=0.14)
    b.box("cutstone", (1.5, -0.9, -0.2), (2.2, 0.9, 0.5), FIELDSTONE, skip="Z")
    b.face("water", [(1.55, -0.85, 0.4), (2.15, -0.85, 0.4), (2.15, 0.85, 0.4), (1.55, 0.85, 0.4)])
    return b


# ---------------------------------------------------------------- Aspen Grove: the sawmill

def fr_sawmill():
    """Open saw hall with its great blade halfway through a trunk, the engine house and stack beside it, sawn stock in the yard."""
    b = Build("fr_sawmill", 711)
    # The hall: posts, trusses, a long roof with a lantern.
    x0, x1, y0, y1, e, r = -8.5, 7.5, 2.0, 12.0, 6.2, 9.6
    for x in (x0, -4.5, -0.5, 3.5, x1):
        for y in (y0, y1):
            b.box("cutstone", (x - 0.35, y - 0.35, -0.6), (x + 0.35, y + 0.35, 0.35), FIELDSTONE)
            b.beam("timber", (x, y, 0.3), (x, y, e), 0.34, 0.34, OAK)
            s = 1 if y == y0 else -1
            b.beam("timber", (x, y, e - 1.6), (x, y + s * 1.5, e - 0.1), 0.2, 0.2, OAK)
        b.beam("timber", (x, y0, e - 0.1), (x, y1, e - 0.1), 0.26, 0.32, OAK)
        b.beam("timber", (x, 7, e), (x, 7, r - 0.2), 0.22, 0.22, OAK)
    for y in (y0, y1):
        b.beam("timber", (x0 - 0.4, y, e), (x1 + 0.4, y, e), 0.3, 0.34, OAK)
    b.roof("shingle", x0, x1, y0, y1, e + 0.1, r, 0.8)
    b.box("glass", (-4.5, 6.2, r - 0.2), (3.5, 7.8, r + 0.7), skip="zZxX")
    b.roof("corrugated", -5.0, 4.0, 5.8, 8.2, r + 0.65, r + 1.4, 0.3, 0.08, "metal")
    b.box("plank", (x0, y1 - 0.1, 0), (x1, y1, e), OAK, along=(0, 0, 1))
    b.box("plank", (x0 - 0.2, y0 - 0.2, 0.0), (x1 + 0.2, y1, 0.3), OAK)
    # Blade, carriage, trunk.
    c = Vector((0.3, 4.6, 1.9))
    b.tube("metal", [c - Vector((0, 0.04, 0)), c + Vector((0, 0.04, 0))], 2.0, 32, (0.78, 0.78, 0.8))
    for i in range(32):
        a = math.tau * i / 32
        d, t = Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0, math.cos(a)))
        two(b, "metal", [c + d * 1.97 - t * 0.14, c + d * 1.97 + t * 0.16, c + d * 2.2 + t * 0.16], (0.85, 0.85, 0.86), d)
    b.tube("metal", [c - Vector((0, 0.35, 0)), c + Vector((0, 2.8, 0))], 0.16, 10, IRON)
    b.tube("metal", [c - Vector((0, 0.2, 0)), c - Vector((0, 0.06, 0))], 0.5, 14, BRASS)
    for x in (-6.5, -3.0, 2.0, 5.5):
        b.beam("metal", (x, 3.6, 0.35), (x, 5.8, 0.35), 0.12, 0.18, RUSTED)
    for y in (4.0, 5.3):
        b.girder((-8.0, y, 0.55), (7.0, y, 0.55), 0.22, RUSTED)
    b.box("rustplate", (-6.8, 3.9, 0.7), (-0.6, 5.4, 0.95), (0.8, 0.7, 0.62))
    b.tube("bark", [(-7.2, 4.6, 1.62), (0.6, 4.6, 1.55)], [0.72, 0.62], 12, cap_mat="logend")
    b.box("lumber", (2.6, 3.95, 0.8), (6.6, 5.2, 1.5), WHITE)
    ironwheel(b, (0.3, 7.6, 1.9), 1.0, 0.25, tint=RED)
    b.beam("timber", (0.3, 7.6, 2.95), (9.5, 7.6, 3.4), 0.24, 0.03, (0.3, 0.22, 0.16))
    b.beam("timber", (0.3, 7.6, 0.9), (9.5, 7.6, 2.0), 0.24, 0.03, (0.3, 0.22, 0.16))
    for x in (-5, 0.5, 5):
        b.lamp(x, 3.2, e - 0.3, drop=1.0, size=0.24)
    m = Mound(2.1, 1.3, 1.1, 5)
    with b.at(1.6, 1.0, 0):
        m.skin(b, "lumber", WHITE)
    # Engine house and stack.
    cabin(b, 8.6, 14.4, 4.0, 11.0, 4.4, 6.6, "brick", "corrugated", [(0.6, 1.8, 1.2, 3.0), (2.3, 3.7, 0.0, 2.8), (4.2, 5.4, 1.2, 3.0)], 2)
    b.cyl("cutstone", 16.0, 9.6, -0.6, 1.4, 1.25, sides=8, tint=FIELDSTONE)
    b.tube("brick", [(16.0, 9.6, 1.4), (16.0, 9.6, 15.0)], [1.0, 0.68], 10)
    b.cyl("cutstone", 16.0, 9.6, 14.6, 15.2, 0.85, sides=10, tint=FIELDSTONE)
    for z in (4, 7, 10, 13):
        b.cyl("metal", 16.0, 9.6, z, z + 0.12, 1.02 - z * 0.022, sides=10, tint=IRON)
    b.tube("metal", [(14.4, 8.4, 3.6), (15.4, 9.0, 3.6)], 0.4, 10, RUSTED)
    # Head pond trough where the flume comes in, and the log deck below it.
    for x in (-15.5, -10.5):
        for y in (4.5, 9.0):
            b.beam("timber", (x, y, -0.6), (x, y, 3.2), 0.28, 0.28, GREYWOOD)
    for lo, hi in (((-16.2, 4.0, 3.2), (-9.8, 9.5, 3.4)), ((-16.2, 4.0, 3.4), (-9.8, 4.2, 4.4)), ((-16.2, 9.3, 3.4), (-9.8, 9.5, 4.4)), ((-16.2, 4.2, 3.4), (-16.0, 9.3, 4.4)), ((-10.0, 4.2, 3.4), (-9.8, 9.3, 4.4))):
        b.box("plank", lo, hi, GREYWOOD)
    b.face("water", [(-16, 4.2, 4.15), (-10, 4.2, 4.15), (-10, 9.3, 4.15), (-16, 9.3, 4.15)])
    for y, rr in ((5.0, 0.3), (5.8, 0.36), (6.9, 0.28)):
        b.tube("bark", [(-15.6, y, 4.2), (-10.3, y + 0.3, 4.2)], rr, 9, cap_mat="logend")
    two(b, "water", [(-12.4, 3.98, 4.1), (-11.4, 3.98, 4.1), (-11.3, 3.5, 0.0), (-12.5, 3.5, 0.0)], WHITE)
    logpile(b, -12.9, 1.0, 0, 5.4, 4, 0.34)
    b.light("amber", 0, 2.6, 4.0, 15)
    return b


def fr_trestle():
    """Flume trestle: the trough lies at 3.6 m."""
    b = Build("fr_trestle", 712)
    for s in (-1, 1):
        b.tube("timber", [(0, s * 1.15, -0.7), (0, s * 0.48, 3.45)], 0.13, 7, GREYWOOD)
    b.beam("timber", (0, -0.75, 3.5), (0, 0.75, 3.5), 0.18, 0.2, GREYWOOD)
    b.beam("timber", (0, -0.95, 1.2), (0, 0.95, 1.2), 0.1, 0.14, GREYWOOD)
    b.beam("timber", (0.1, -1.0, 0.3), (0.1, 0.62, 2.9), 0.07, 0.12, GREYWOOD)
    b.beam("timber", (-0.1, 1.0, 0.3), (-0.1, -0.62, 2.9), 0.07, 0.12, GREYWOOD)
    return b


def fr_flume():
    """Ten metres of plank trough with water running down it and a log riding along."""
    b = Build("fr_flume", 713)
    b.box("plank", (-5, -0.45, 0.0), (5, 0.45, 0.07), GREYWOOD, along=(1, 0, 0))
    for s in (-1, 1):
        q = [(-5, s * 0.45, 0.05), (5, s * 0.45, 0.05), (5, s * 0.68, 0.62), (-5, s * 0.68, 0.62)]
        two(b, "plank", q if s < 0 else q[::-1], GREYWOOD, (1, 0, 0))
        for x in (-4.9, -2.5, 0, 2.5, 4.9):
            b.beam("timber", (x, s * 0.5, -0.05), (x, s * 0.74, 0.66), 0.09, 0.09, GREYWOOD)
    for x in (-4.9, -2.5, 0, 2.5, 4.9):
        b.beam("timber", (x, -0.55, -0.05), (x, 0.55, -0.05), 0.1, 0.12, GREYWOOD)
    b.face("water", [(-5, -0.6, 0.42), (5, -0.6, 0.42), (5, 0.6, 0.42), (-5, 0.6, 0.42)])
    b.tube("bark", [(-1.9, 0.05, 0.44), (1.6, -0.08, 0.44)], 0.24, 8, cap_mat="logend")
    return b


def fr_donkey():
    """Steam donkey: a winch on log skids that drags trunks out of the wood, one on its cable."""
    b = Build("fr_donkey", 714)
    for s in (-1, 1):
        b.tube("bark", [(-2.2, s * 0.75, 0.25), (2.2, s * 0.75, 0.25)], 0.27, 9, cap_mat="logend")
    b.box("plank", (-1.8, -0.9, 0.5), (1.9, 0.9, 0.62), GREYWOOD)
    b.cyl("rustplate", 1.0, 0, 0.62, 2.3, 0.62, sides=14, tint=(0.8, 0.68, 0.6))
    for z in (0.8, 1.5, 2.2):
        b.cyl("metal", 1.0, 0, z, z + 0.08, 0.66, sides=14, tint=BRASS)
    b.cyl("metal", 1.0, 0, 2.3, 2.6, 0.62, 0.22, 14, IRON)
    stack(b, 1.0, 0, 2.6, 3.9, 0.17, RUSTED)
    b.box("molten", (0.36, -0.2, 0.85), (0.4, 0.2, 1.15), skip="X")
    b.light("amber", 0.1, 0, 1.0, 6)
    b.tube("sack", [(-0.7, -0.55, 1.15), (-0.7, 0.55, 1.15)], 0.33, 12, ROPE)
    for s in (-1, 1):
        ironwheel(b, (-0.7, s * 0.68, 1.15), 0.55, 0.1, tint=RED)
        b.beam("metal", (-1.2, s * 0.8, 0.6), (-0.7, s * 0.8, 1.15), 0.12, 0.12, IRON)
        b.beam("metal", (-0.2, s * 0.8, 0.6), (-0.7, s * 0.8, 1.15), 0.12, 0.12, IRON)
    b.tube("metal", [(-0.7, -0.1, 0.84), (-2.6, -0.3, 0.7)], 0.03, 5, IRON)
    b.tube("bark", [(-2.7, -1.9, 0.38), (-2.5, 1.9, 0.33)], [0.4, 0.32], 10, cap_mat="logend")
    b.gauge(1.0, -0.62, 1.9, 0.14)
    return b


def fr_loggers():
    """The loggers' shelter: a lean-to of bark, a chopping block, axes and a saw, stacked cordwood."""
    b = Build("fr_loggers", 715)
    for x in (-1.9, 1.9):
        b.tube("timber", [(x, -1.0, -0.5), (x, -1.0, 2.5)], 0.1, 7, GREYWOOD)
        b.tube("timber", [(x, 1.3, -0.5), (x, 1.3, 1.3)], 0.1, 7, GREYWOOD)
    b.slope("bark", ((-2.3, -1.5, 2.75), (2.3, -1.5, 2.75)), ((-2.3, 1.7, 1.15), (2.3, 1.7, 1.15)), 0.08)
    for k in range(4):                           # cordwood under the low side
        for i in range(9):
            b.tube("bark", [(-1.75 + i * 0.4, 0.75, 0.14 + k * 0.25), (-1.75 + i * 0.4, 1.5, 0.14 + k * 0.25)], 0.12, 6, b.tone(WHITE, 0.15), cap_mat="logend")
    b.box("hide", (-1.6, -0.7, 0.0), (0.1, 0.1, 0.14), (0.42, 0.14, 0.12))
    b.lamp(1.2, -1.1, 2.5, drop=0.25)
    b.cyl("bark", 1.3, -2.2, -0.1, 0.55, 0.34, 0.31, 10)
    b.beam("timber", (1.35, -2.2, 0.55), (1.65, -2.75, 1.15), 0.045, 0.045, OAK)
    b.box("metal", (1.22, -2.28, 0.5), (1.5, -2.2, 0.72), STEEL)
    two(b, "metal", [(-2.5, -1.0, 0.95), (-2.35, 1.0, 1.05), (-2.35, 1.0, 1.3), (-2.42, 0, 1.38), (-2.5, -1.0, 1.2)], STEEL, (0, 0, 1))
    return b


# ---------------------------------------------------------------- Hills: the barrow

def fr_barrow():
    """A king's barrow: a stone front let into a great turf mound, its slab door sealed with aether, broken menhirs about it."""
    b = Build("fr_barrow", 721)
    st = (0.86, 0.88, 0.84)
    with b.at(0, 11.2, 0):
        m = Mound(15.5, 10.2, 8.2, 4, 0.10, 2.3)
        m.skin(b, "leaf", TURF, 9, 34, 0.08, True)
        for _ in range(90):
            p, _n = m.spot(b.rnd, 0.92)
            if p.y > -8.6 or abs(p.x) > 6.5:
                tuft(b, p.x, p.y, p.z - 0.05, 5, b.rnd.uniform(0.4, 0.8), (0.34, 0.46, 0.17))
    # The front: a forecourt wall curving out from the portal, stones laid dry.
    for s in (-1, 1):
        for i in range(9):
            t = i / 8
            x, y = s * (2.9 + 7.6 * t), 1.9 - 1.9 * t ** 1.6
            h = 5.6 - 3.7 * t + b.rnd.uniform(-0.25, 0.25)
            with b.at(x, y, 0, -s * 24 * t):
                z = -0.6
                while z < h:
                    k = b.rnd.uniform(0.55, 0.85)
                    b.box("rock", (-0.62 + b.rnd.uniform(-0.06, 0), b.rnd.uniform(-0.12, 0.05), z), (0.62 + b.rnd.uniform(0, 0.06), 2.2, min(z + k - 0.03, h)), st, spread=0.16, skip="Y")
                    z += k
        b.box("rock", (s * 2.1 - 0.7, 0.2, -0.6), (s * 2.1 + 0.7, 2.6, 4.9), st)
        with b.at(s * 5.2, -2.2, 0, s * 8, 3):          # menhirs, one snapped
            b.tube("rock", [(0, 0, -0.6), (0, 0, 1.4), (0, 0, 3.0), (0, 0, 3.9 if s > 0 else 2.2)], [0.85, 0.8, 0.62, 0.28] if s > 0 else [0.85, 0.8, 0.66, 0.6], 6, st)
            for k in range(3):
                b.ring("aether", (0, -0.76 + 0.05 * k, 1.0 + k * 0.62), (0, 1, 0), 0.22 - 0.04 * k, 0.045, 12)
    with b.at(-4.0, -3.6, 0.45, 35):
        b.tube("rock", [(-1.0, 0, 0), (0.6, 0, 0.05), (1.2, 0, 0.1)], [0.6, 0.45, 0.2], 6, st)
    b.box("rock", (-3.6, -0.15, 4.9), (3.6, 2.8, 6.2), st)
    b.box("rock", (-2.7, 0.3, 6.2), (2.7, 2.8, 7.0), mul(st, 0.9))
    b.box("rock", (-1.4, 1.5, -0.4), (1.4, 2.4, 4.9), mul(st, 0.72))       # the slab
    for r in (1.05, 0.7, 0.34):
        b.ring("aether", (0, 1.44, 2.7), (0, 1, 0), r, 0.09, 24)
    for k in range(6):
        a = math.tau * k / 6 + 0.26
        b.beam("aether", (math.cos(a) * 1.05, 1.45, 2.7 + math.sin(a) * 1.05), (math.cos(a) * 1.32, 1.45, 2.7 + math.sin(a) * 1.32), 0.07, 0.06)
    b.box("aether", (-1.42, 1.42, 0.0), (-1.36, 1.5, 4.85))
    b.box("aether", (1.36, 1.42, 0.0), (1.42, 1.5, 4.85))
    b.light("aether", 0, -0.4, 2.8, 15)
    for k, (x, z) in enumerate(((-2.6, 5.5), (-1.3, 5.6), (0, 5.5), (1.3, 5.6), (2.6, 5.5))):  # carved lintel
        b.ring("rock", (x, -0.17, z), (0, 1, 0), 0.38, 0.1, 12, mul(st, 0.55))
        b.ring("rock", (x, -0.17, z), (0, 1, 0), 0.18, 0.08, 10, mul(st, 0.55))
    for x in range(-2, 3):                       # paved way in
        for y in range(3):
            b.box("rock", (x * 1.05 - 0.48, -0.9 - y * 1.05, -0.3), (x * 1.05 + 0.48, 0.05 - y * 1.05, 0.05 + b.rnd.uniform(0, 0.04)), st, spread=0.14, skip="z")
    # Someone has been digging: planks, a lamp, a robbers' cut in the flank.
    b.beam("timber", (7.0, -1.8, 0), (7.6, -0.4, 2.8), 0.14, 0.14, OAK)
    b.beam("timber", (9.0, -1.8, 0), (8.4, -0.4, 2.8), 0.14, 0.14, OAK)
    b.beam("timber", (7.4, -0.5, 2.7), (8.6, -0.5, 2.7), 0.12, 0.12, OAK)
    b.lamp(8.0, -0.7, 2.65, drop=0.3)
    crates(b, ((6.4, -2.4, 0.7, 0), (9.9, -1.9, 0.8, 0)))
    return b


def fr_cairn():
    """Waymark cairn with a caged aether light in its top."""
    b = Build("fr_cairn", 722)
    z = -0.2
    for k in range(6):
        r = 0.72 - k * 0.085
        for i in range(max(4, 7 - k)):
            a = math.tau * i / max(4, 7 - k) + k * 0.5
            chunk(b, "rock", (math.cos(a) * r * 0.55, math.sin(a) * r * 0.55, z + 0.18), r * 0.5, (0.86, 0.88, 0.84), 0.6)
        z += 0.3
    b.cyl("rock", 0, 0, -0.2, z, 0.5, 0.2, 7, (0.7, 0.72, 0.68))
    b.cyl("aether", 0, 0, z, z + 0.34, 0.11, 0.05, 6)
    for a in range(4):
        q = math.tau * a / 4
        b.beam("metal", (math.cos(q) * 0.2, math.sin(q) * 0.2, z - 0.1), (0, 0, z + 0.55), 0.03, 0.03, IRON)
    b.light("aether", 0, 0, z + 0.4, 6)
    return b


def fr_dolmen():
    """Three uprights and a capstone, offerings beneath."""
    b = Build("fr_dolmen", 723)
    st = (0.86, 0.88, 0.84)
    for x, y, h, t in ((-1.35, 0.1, 2.1, 8), (1.3, 0.2, 2.0, -6), (0, 1.35, 2.2, 0)):
        with b.at(x, y, 0, t, b.rnd.uniform(-3, 3)):
            b.tube("rock", [(0, 0, -0.5), (0, 0, 1.0), (0, 0, h)], [0.62, 0.58, 0.45], 6, b.tone(st, 0.1))
    with frame(b, Matrix.Translation((0, 0.45, 2.35)) @ Matrix.Rotation(math.radians(6), 4, "X") @ Matrix.Rotation(math.radians(-4), 4, "Y")):
        top = [(math.cos(math.tau * i / 9) * (2.15 + 0.25 * math.sin(i * 2.3)), math.sin(math.tau * i / 9) * (1.55 + 0.2 * math.cos(i * 1.7))) for i in range(9)]
        for i in range(9):
            p, q = top[i], top[(i + 1) % 9]
            b.face("rock", [(p[0] * 0.92, p[1] * 0.92, -0.22), (q[0] * 0.92, q[1] * 0.92, -0.22), (*q, 0.12), (*p, 0.12)], mul(st, 0.8))
            b.face("rock", [(*p, 0.12), (*q, 0.12), (q[0] * 0.7, q[1] * 0.7, 0.36), (p[0] * 0.7, p[1] * 0.7, 0.36)], st)
        b.face("rock", [(x * 0.7, y * 0.7, 0.36) for x, y in top], st)
        b.face("rock", [(x * 0.92, y * 0.92, -0.22) for x, y in top[::-1]], mul(st, 0.5))
    b.box("rock", (-0.5, 0.1, -0.2), (0.5, 0.7, 0.45), mul(st, 0.9))
    bowl(b, "metal", 0, 0.4, [(0.08, 0.45), (0.12, 0.52), (0.26, 0.68), (0.18, 0.64)], 10, BRASS)
    b.cyl("aether", 0, 0.4, 0.6, 0.66, 0.18, sides=8)
    b.light("aether", 0, -0.3, 1.2, 7)
    for x in (-0.75, 0.7):
        b.cyl("linen", x, -0.2, 0, 0.22, 0.05, sides=6, tint=(0.95, 0.9, 0.78))
    return b


def fr_beacon():
    """Warning beacon: an iron fire basket on a stone stub, wood stacked for it."""
    b = Build("fr_beacon", 724)
    b.cyl("cutstone", 0, 0, -0.5, 1.5, 1.35, 1.1, 10, FIELDSTONE)
    b.cyl("cutstone", 0, 0, 1.5, 1.72, 1.28, sides=10, tint=FIELDSTONE)
    steps(b, 0, -1.15, 1.45, 1.1, 5, "cutstone", FIELDSTONE, 0.27, 0.27)
    for a in range(3):
        q = math.tau * a / 3 + 0.5
        b.beam("metal", (math.cos(q) * 0.8, math.sin(q) * 0.8, 1.7), (math.cos(q) * 0.3, math.sin(q) * 0.3, 3.4), 0.09, 0.09, IRON)
    for i in range(10):
        q = math.tau * i / 10
        b.beam("metal", (math.cos(q) * 0.35, math.sin(q) * 0.35, 3.35), (math.cos(q) * 0.72, math.sin(q) * 0.72, 4.3), 0.05, 0.05, RUSTED)
    for z, r in ((3.4, 0.4), (3.85, 0.58), (4.3, 0.76)):
        b.ring("metal", (0, 0, z), (0, 0, 1), r, 0.07, 14, RUSTED)
    with b.at(0, 0, 3.55):
        embers(b, 0, 0, 0.4, 16)
    for i in range(6):
        b.tube("bark", [(1.5 + (i % 3) * 0.3, -0.6, 0.14 + (i // 3) * 0.26), (1.5 + (i % 3) * 0.3, 0.7, 0.14 + (i // 3) * 0.26)], 0.13, 7, cap_mat="logend")
    return b


def fr_shepherd():
    """Shepherd's hut on iron wheels, with a stove, steps and a hurdle pen."""
    b = Build("fr_shepherd", 725)
    with b.at(0, 0.6, 0.75):
        x0, x1, y0, y1 = -1.9, 1.9, -0.95, 0.95
        for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
            with b.at(x, y, 0, turn):
                holes = [(0.5, 1.35, 0.7, 1.45), (2.2, 3.0, 0.05, 1.85)] if turn == 0 else []
                painted(b, "corrugated", w, 0, 2.0, holes, (0.40, 0.55, 0.45))
                for o in holes:
                    b.door(o, tint=(0.75, 0.62, 0.42)) if o[2] < 0.3 else b.window(o, 2, 2, IRON, None, None)
        arc = [(-1.15, 1.9), (-0.85, 2.3), (0, 2.55), (0.85, 2.3), (1.15, 1.9)]
        for (ya, za), (yb, zb) in zip(arc, arc[1:]):
            two(b, "corrugated", [(x0 - 0.2, ya, za), (x1 + 0.2, ya, za), (x1 + 0.2, yb, zb), (x0 - 0.2, yb, zb)], (0.7, 0.72, 0.7), (0, 1, 0.01))
        for x in (x0, x1):
            pts = [(x, y, z) for y, z in arc]
            two(b, "plank", pts, (0.5, 0.6, 0.5))
        b.box("timber", (x0, y0, -0.15), (x1, y1, 0.0), OAK)
        stack(b, -1.3, 0.4, 2.2, 3.3, 0.09, RUSTED)
        b.bracket_lamp(1.6, y0, 1.8, 0.35)
    for x in (-1.3, 1.3):
        for y in (-0.45, 1.65):
            ironwheel(b, (x, y, 0.42), 0.42, 0.12)
    for k in range(3):
        b.box("plank", (0.3, -0.75 - k * 0.25, 0.55 - k * 0.22), (1.1, -0.5 - k * 0.25, 0.6 - k * 0.22), OAK)
    for (xa, ya), (xb, yb) in (((-3.0, -2.2), (-1.0, -2.6)), ((-3.0, -2.2), (-3.2, 0.2))):      # hurdles
        for z in (0.25, 0.55, 0.85):
            b.beam("timber", (xa, ya, z), (xb, yb, z), 0.04, 0.07, OAK)
        for t in (0, 0.5, 1):
            b.beam("timber", (xa + (xb - xa) * t, ya + (yb - ya) * t, -0.2), (xa + (xb - xa) * t, ya + (yb - ya) * t, 1.05), 0.07, 0.07, OAK)
    return b


# ---------------------------------------------------------------- River Valley: the dam

def fr_dam():
    """Masonry dam across the valley head: three spillways pouring into a stilling basin, turbine halls lit from
    within at both ends, a gate house with its winches on the crest."""
    b = Build("fr_dam", 731)
    top, y0, y1, hx = 13.0, 4.0, 9.5, 17.0
    st = (0.88, 0.89, 0.86)
    bays = (-5.2, 0.0, 5.2)
    # Battered face, pier by pier.
    edges = [-hx, -7.6, -6.9 + 0.0, 6.9, 7.6, hx]
    for x0, x1 in ((-hx, -7.2), (7.2, hx)):
        b.face("cutstone", [(x0, y0 - 1.6, -0.6), (x1, y0 - 1.6, -0.6), (x1, y0, top), (x0, y0, top)], [mul(st, 0.62)] * 2 + [st] * 2)
        b.box("cutstone", (x0, y0, -0.6), (x1, y1, top), st, skip="yz")
    for x in (-7.2, -2.6, 2.6, 7.2):
        b.face("cutstone", [(x - 0.75, y0 - 2.6, -0.6), (x + 0.75, y0 - 2.6, -0.6), (x + 0.75, y0 - 0.9, top), (x - 0.75, y0 - 0.9, top)], [mul(st, 0.62)] * 2 + [st] * 2)
        for s in (-1, 1):
            q = [(x + s * 0.75, y0 - 2.6, -0.6), (x + s * 0.75, y1, -0.6), (x + s * 0.75, y1, top), (x + s * 0.75, y0 - 0.9, top)]
            b.face("cutstone", q if s > 0 else q[::-1], mul(st, 0.85))
        b.box("cutstone", (x - 0.95, y0 - 1.1, top - 0.1), (x + 0.95, y1, top + 0.35), st)
    for x in bays:                               # apron, water, gate
        prof = [(y0 + 1.5, top - 3.0), (y0 + 0.6, top - 3.6), (y0 - 0.2, top - 6.5), (y0 - 0.9, 3.2), (y0 - 2.2, 0.9), (y0 - 3.6, 0.35)]
        for (ya, za), (yb, zb) in zip(prof, prof[1:]):
            b.face("cutstone", [(x - 1.85, yb + 0.12, zb - 0.12), (x + 1.85, yb + 0.12, zb - 0.12), (x + 1.85, ya + 0.12, za - 0.12), (x - 1.85, ya + 0.12, za - 0.12)], mul(st, 0.6))
            b.face("water", [(x - 1.7, yb, zb), (x + 1.7, yb, zb), (x + 1.7, ya, za), (x - 1.7, ya, za)], WHITE, (0, ya - yb, za - zb), True)
        for k in range(9):
            chunk(b, "snow", (x + b.rnd.uniform(-1.6, 1.6), y0 - 3.4 + b.rnd.uniform(-0.5, 0.4), 0.4), b.rnd.uniform(0.18, 0.34), WHITE, 0.6)
        b.box("rustplate", (x - 1.85, y0 + 1.5, top - 2.9), (x + 1.85, y0 + 1.7, top - 0.2), (0.7, 0.62, 0.56))
        for q in (-1.0, 0, 1.0):
            b.box("metal", (x + q - 0.08, y0 + 1.36, top - 2.9), (x + q + 0.08, y0 + 1.5, top - 0.2), RUSTED)
        for q in (-0.9, 0.9):
            b.tube("metal", [(x + q, y0 + 1.6, top - 0.3), (x + q, y0 + 1.6, top + 2.1)], 0.09, 8, BRASS)
        ironwheel(b, (x, y0 + 1.0, top + 1.5), 0.55, 0.16, tint=RED)
        b.box("rustplate", (x - 1.2, y0 + 1.2, top + 0.9), (x + 1.2, y0 + 2.0, top + 2.0), (0.6, 0.55, 0.5))
        b.beam("metal", (x - 1.85, y0 + 1.6, top + 0.8), (x + 1.85, y0 + 1.6, top + 0.8), 0.3, 0.3, IRON)
    # Stilling basin with a low kerb.
    b.box("cutstone", (-8.0, -1.9, -0.5), (8.0, -1.4, 0.75), st)
    for s in (-1, 1):
        b.box("cutstone", (s * 7.75 - 0.25, -1.9, -0.5), (s * 7.75 + 0.25, y0 - 1.0, 0.75), st)
    b.face("water", [(-7.6, -1.4, 0.42), (7.6, -1.4, 0.42), (7.6, y0, 0.42), (-7.6, y0, 0.42)])
    # Crest: roadway, parapet with lamps, the gate house.
    b.box("cutstone", (-hx, y0 - 0.35, top), (hx, y0 - 0.1, top + 1.0), st, skip="z")
    b.box("cutstone", (-hx - 0.1, y0 - 0.55, top - 0.5), (hx + 0.1, y0, top), mul(st, 0.95))
    for x in (-15.5, -9.5, 9.5, 15.5):
        b.cyl("metal", x, y0 + 0.2, top, top + 2.6, 0.07, sides=8, tint=IRON)
        b.lamp(x, y0 + 0.2, top + 3.1, drop=0.05, size=0.22)
    # Turbine halls: arched glass, penstocks, a glowing rotor in each.
    for s in (-1, 1):
        x0, x1 = sorted((s * 8.4, s * 16.4))
        with b.at(x0, 0.2, 0):
            holes = [(0.7, 2.5, 1.0, 4.6), (3.1, 4.9, 0.0 if s > 0 else 1.0, 4.6), (5.5, 7.3, 1.0, 4.6)]
            b.wall("cutstone", 8.0, -0.6, 6.0, holes, foot=0.65)
            for o in holes:
                b.door(o, leaves=2, tint=(0.24, 0.42, 0.40), transom=1.4) if o[2] < 0.5 else b.window(o, 3, 5, BRASS)
            for x in (0.0, 2.8, 5.2, 8.0):
                b.box("cutstone", (x - 0.28, -0.25, -0.6), (x + 0.28, 0.1, 6.0), st)
            b.box("cutstone", (-0.4, -0.4, 6.0), (8.4, 0.3, 6.6), st)
        for x, sd in ((x0, -1), (x1, 1)):
            q = [(x, 0.2, -0.6), (x, y0, -0.6), (x, y0, 6.0), (x, 0.2, 6.0)]
            b.face("cutstone", q if sd > 0 else q[::-1], mul(st, 0.85))
        b.slope("metal", ((x0 - 0.3, -0.2, 6.5), (x1 + 0.3, -0.2, 6.5)), ((x0 - 0.3, y0, 8.2), (x1 + 0.3, y0, 8.2)), 0.12, tint=VERDIGRIS)
        for k in range(3):
            x = x0 + 1.6 + k * 2.4
            b.tube("rust", [(x, y0 + 0.2, 9.8), (x, y0 - 1.0, 9.3), (x, y0 - 1.3, 7.4)], 0.42, 10)
            b.flanges((x, y0 - 1.05, 9.1), (x, y0 - 1.3, 7.6), 0.42, 2)
        b.light("aether" if s < 0 else "amber", (x0 + x1) / 2, -1.6, 3.0, 13)
        # Generator out front, half sunk, its windings alight.
        gx = s * 12.4 if s < 0 else 10.0
        b.cyl("cutstone", gx, -2.3, -0.4, 0.4, 1.35, sides=14, tint=st)
        b.cyl("metal", gx, -2.3, 0.4, 0.75, 1.15, sides=14, tint=BRASS)
        b.cyl("aether", gx, -2.3, 0.75, 1.15, 0.95, sides=14)
        b.cyl("metal", gx, -2.3, 1.15, 1.9, 1.15, 0.7, 14, IRON)
        b.cyl("metal", gx, -2.3, 1.9, 2.4, 0.24, sides=8, tint=BRASS)
    # Where the power line starts.
    lattice(b, 14.0, y0 + 2.8, top, top + 6.0, 1.0, 0.3, 4, RUSTED, 0.07, 0.13)
    for z in (top + 4.4, top + 5.6):
        b.beam("metal", (12.7, y0 + 2.8, z), (15.3, y0 + 2.8, z), 0.12, 0.12, RUSTED)
        for x in (12.8, 15.2):
            b.cyl("aether", x, y0 + 2.8, z - 0.45, z - 0.05, 0.09, sides=6)
    return b


def fr_pylon():
    """Small steel pylon; the line hangs at 7.4 m."""
    b = Build("fr_pylon", 732)
    lattice(b, 0, 0, -0.4, 7.6, 0.75, 0.22, 5, (0.46, 0.44, 0.42), 0.055, 0.1)
    for s in (-1, 1):
        b.box("cutstone", (s * 0.75 - 0.25, -1.0, -0.6), (s * 0.75 + 0.25, 1.0, 0.18), FIELDSTONE)
    for z, w in ((6.3, 1.3), (7.7, 1.0)):
        b.beam("metal", (0, -w, z), (0, w, z), 0.1, 0.12, (0.46, 0.44, 0.42))
        for s in (-1, 1):
            b.beam("metal", (0, s * w, z), (0, 0, z + 0.55), 0.05, 0.05, (0.46, 0.44, 0.42))
            b.cyl("aether", 0, s * w * 0.95, z - 0.36, z - 0.06, 0.07, sides=6)
    b.cyl("metal", 0, 0, 7.6, 8.7, 0.05, 0.02, 6, IRON)
    return b


def fr_line():
    """Four sagging conductors between two pylons."""
    b = Build("fr_line", 733)
    for y, z in ((-1.24, -1.46), (1.24, -1.46), (-0.95, -0.06), (0.95, -0.06)):
        b.tube("metal", [(-5 + 10 * i / 6, y, z - 0.5 * (1 - ((i - 3) / 3) ** 2)) for i in range(7)], 0.018, 3, (0.12, 0.11, 0.1), cap=False)
    return b


def fr_fisher():
    """Fisherman's hut with a net rack and an upturned skiff."""
    b = Build("fr_fisher", 734)
    cabin(b, -1.9, 1.5, 0.0, 2.6, 2.2, 3.3, "plank", "shingle", [(0.5, 1.4, 0.95, 1.7), (2.0, 2.9, 0.0, 1.95)], 1, over=0.35)
    stack(b, -1.2, 1.9, 2.6, 4.0, 0.1, RUSTED)
    b.bracket_lamp(1.25, 0.0, 2.0, 0.4)
    for x in (2.2, 2.2 + 1.0):
        b.beam("timber", (x, -0.4, -0.3), (x, -0.4, 1.9), 0.08, 0.08, GREYWOOD)
    b.beam("timber", (2.0, -0.4, 1.85), (3.4, -0.4, 1.85), 0.07, 0.07, GREYWOOD)
    for i in range(7):
        x = 2.15 + i * 0.18
        b.beam("sack", (x, -0.42, 1.85), (x + 0.1, -0.5, 0.35), 0.015, 0.015, ROPE)
    for z in (0.5, 0.85, 1.2, 1.55):
        b.beam("sack", (2.15, -0.46, z), (3.3, -0.46, z), 0.015, 0.015, ROPE)
    with frame(b, Matrix.Translation((-1.2, -1.6, 0.85)) @ Matrix.Rotation(math.radians(8), 4, "Z") @ Matrix.Rotation(math.pi, 4, "X")):
        skiff(b, 3.4, 1.15, (0.5, 0.62, 0.66))
    for x in (-2.0, -0.4):
        b.beam("timber", (x, -2.1, 0.12), (x, -1.1, 0.12), 0.14, 0.2, GREYWOOD)
    return b


def fr_barge():
    """River barge hauled out on rollers, half unloaded."""
    b = Build("fr_barge", 735)
    ln, w = 6.6, 2.3
    with frame(b, Matrix.Translation((0, 0.4, 0.3)) @ Matrix.Rotation(math.radians(4), 4, "X")):
        skiff(b, ln, w, (0.42, 0.34, 0.30))
        for s in (-1, 1):
            b.box("plank", (-2.2, s * 0.98 - 0.05, 0.45), (2.2, s * 0.98 + 0.05, 0.85), (0.5, 0.42, 0.36))
        crates(b, ((-1.5, 0.2, 0.85, 0.42), (-0.5, -0.3, 0.7, 0.42), (-1.2, 0.1, 0.6, 1.27)))
        bag(b, (0.6, 0.2, 0.42), 80, 1.1)
        bag(b, (1.5, 0.1, 0.42), 30, 1.0)
        b.beam("timber", (2.4, 0, 0.3), (2.4, 0, 3.0), 0.1, 0.1, OAK)
        b.lamp(2.4, -0.15, 2.9, drop=0.15)
    for x in (-1.9, 0.2, 2.1):
        b.tube("bark", [(x, -1.4, 0.14), (x + 0.1, 1.8, 0.14)], 0.15, 8, cap_mat="logend")
    crates(b, ((-2.6, -1.8, 0.75, 0), (-1.7, -2.0, 0.6, 0)))
    return b


def fr_pumphouse():
    """Brick pump house drawing river water, its wheel and gauge outside."""
    b = Build("fr_pumphouse", 736)
    cabin(b, -1.6, 1.8, -0.2, 2.6, 2.7, 3.9, "brick", "slate", [(0.5, 1.4, 0.0, 2.1), (2.0, 2.9, 1.0, 2.1)], 1, over=0.3)
    b.gauge(0.1, -0.2, 1.7, 0.18)
    b.tube("rust", [(2.0, 1.2, 0.9), (2.9, 1.2, 0.9), (2.9, 1.2, 0.35), (2.9, -2.0, 0.35), (2.9, -2.4, -0.3)], 0.2, 10)
    b.flanges((2.9, 1.0, 0.35), (2.9, -1.9, 0.35), 0.2, 3)
    valve(b, 2.9, -0.5, 0.95, 0.3)
    b.cyl("metal", 2.9, -0.4, 0.5, 0.95, 0.06, sides=6, tint=BRASS)
    stack(b, -1.0, 2.0, 3.0, 5.0, 0.15, RUSTED)
    drum(b, -2.2, 0.4, 0, (0.6, 0.5, 0.42))
    b.bracket_lamp(-0.25, -0.2, 2.45, 0.45)
    return b


TARGETS = {f.__name__: f for f in (fr_windmill, fr_fence, fr_traction, fr_scarecrow, fr_well, fr_sawmill, fr_trestle, fr_flume, fr_donkey, fr_loggers,
                                   fr_barrow, fr_cairn, fr_dolmen, fr_beacon, fr_shepherd, fr_dam, fr_pylon, fr_line, fr_fisher, fr_barge, fr_pumphouse)}
LARGE = ("fr_windmill", "fr_sawmill", "fr_barrow", "fr_dam", "fr_pylon")

if __name__ == "__main__":
    export(TARGETS, lambda n: "props" if n in ("fr_flume", "fr_line") else "buildings" if n in LARGE else "town")
