"""Set pieces for quest areas and lairs in the open world: camps, wrecks, ruins, dens. Original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_sites.py -- [name ...]
Writes assets/models/doodads/sites/<name>.glb, with collision (building_post_import.gd). Built from building_kit.py
and prop_kit.py. The front faces -Y, z 0 is the ground, feet go below it for slopes.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from prop_kit import *  # noqa: E402,F403
from build_buildings import barrel, crate  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "doodads", "sites")
CANVAS = (0.82, 0.76, 0.62)
CHAR = (0.16, 0.14, 0.13)
MOSSY = (0.82, 0.86, 0.74)


def two(b, mat, pts, tint, along=None):
    """Thin sheet seen from both sides."""
    pts = [Vector(p) for p in pts]
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized() * 0.02
    b.face(mat, [p + n for p in pts], tint, along)
    b.face(mat, [p - n for p in pts[::-1]], tuple(c * 0.6 for c in tint), along)


def logs(b, a, c, r, tint=WHITE, sharp=False):
    a, c = Vector(a), Vector(c)
    b.tube("bark", [a, c] + ([c + (c - a).normalized() * r * 3] if sharp else []), [r, r * 0.9] + ([0.01] if sharp else []), 7, b.tone(tint, 0.15), cap_mat="logend")


def long_bone(b, a, c, r, tint=WHITE):
    a, c = Vector(a), Vector(c)
    d = c - a
    b.tube("bone", [a, a + d * 0.08, a + d * 0.2, a + d * 0.8, a + d * 0.92, c], [r * 1.5, r * 1.8, r, r, r * 1.7, r * 1.4], 6, b.tone(tint, 0.12))


def skull(b, p, turn, s, tint=WHITE):
    """Long-jawed skull, horned."""
    with b.at(*p, turn):
        b.tube("bone", [(0, 0.5 * s, 0.32 * s), (0, 0.25 * s, 0.4 * s), (0, -0.05 * s, 0.38 * s), (0, -0.45 * s, 0.24 * s), (0, -0.95 * s, 0.14 * s)], [0.16 * s, 0.33 * s, 0.31 * s, 0.17 * s, 0.09 * s], 8, tint)
        for q in (-1, 1):
            b.tube("bone", [(q * 0.2 * s, 0.35 * s, 0.55 * s), (q * 0.45 * s, 0.75 * s, 0.75 * s), (q * 0.5 * s, 1.15 * s, 0.65 * s)], [0.1 * s, 0.07 * s, 0.01], 6, tuple(c * 0.7 for c in tint))
            b.box("bone", (q * 0.19 * s - 0.07 * s, -0.2 * s, 0.4 * s), (q * 0.19 * s + 0.07 * s, -0.04 * s, 0.56 * s), CHAR)
            b.beam("bone", (q * 0.2 * s, 0.3 * s, 0.1 * s), (q * 0.05 * s, -0.8 * s, 0.03 * s), 0.07 * s, 0.09 * s, tint)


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

def tent():
    b = Build("tent", 201)
    w, d, h = 1.55, 1.9, 2.15
    for s in (-1, 1):
        rows = [[(s * w * (1 - k) + s * 0.05, y, 0.02 + h * k - 0.13 * math.sin(math.pi * k) * (1 if abs(y) < 1.5 else 0.3)) for k in (0, 0.33, 0.66, 1.0)] for y in (-d, -d / 3, d / 3, d)]
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(3):
                q = [r0[k], r1[k], r1[k + 1], r0[k + 1]]
                two(b, "sack", q if s > 0 else q[::-1], b.tone(CANVAS, 0.06), (0, 0, 1))
    two(b, "sack", [(w, d, 0), (-w, d, 0), (0, d, h)], tuple(c * 0.85 for c in CANVAS), (0, 0, 1))
    two(b, "sack", [(-w, -d, 0), (-0.55, -d - 0.25, 0), (-0.12, -d, h * 0.92), (-0.1, -d, h * 0.95)], CANVAS, (0, 0, 1))
    for y in (-d - 0.05, d + 0.05):
        for s in (-1, 1):
            b.beam("timber", (s * (w + 0.12), y, -0.2), (-s * 0.14, y, h + 0.28), 0.08)
    b.beam("timber", (0, -d - 0.25, h + 0.02), (0, d + 0.25, h + 0.02), 0.08)
    for s in (-1, 1):
        for y in (-d, 0, d):
            b.beam("sack", (s * w * 0.55, y, h * 0.45), (s * (w + 0.8), y * 1.15, 0.0), 0.02, 0.02, (0.5, 0.42, 0.3))
            b.cyl("timber", s * (w + 0.8), y * 1.15, -0.2, 0.16, 0.035, sides=5)
    b.box("hide", (0.2, -1.2, 0.0), (1.0, 1.2, 0.12), (0.8, 0.7, 0.6))
    bag(b, (-0.6, 1.1, 0), 20, 0.8)
    return b


def campfire():
    b = Build("campfire", 202)
    embers(b, 0, 0, 0.55, 10)
    for i in range(10):
        a = math.tau * i / 10
        chunk(b, "rock", (math.cos(a) * 0.72, math.sin(a) * 0.72, 0.05), b.rnd.uniform(0.13, 0.19))
    for i in range(3):
        a = math.tau * i / 3 + 0.4
        b.beam("metal", (math.cos(a) * 0.85, math.sin(a) * 0.85, -0.1), (-math.cos(a) * 0.04, -math.sin(a) * 0.04, 1.75), 0.045, 0.045, RUSTED)
    b.cyl("metal", 0, 0, 0.98, 1.65, 0.012, sides=4, tint=IRON)
    b.tube("metal", [(0, 0, 0.62), (0, 0, 0.72), (0, 0, 0.95), (0, 0, 1.0)], [0.12, 0.23, 0.25, 0.22], 10, (0.2, 0.2, 0.2))
    for a, k in ((20, 1.9), (150, 2.1), (265, 2.0)):
        with b.at(0, 0, 0, a):
            logs(b, (k, -0.75, 0.2), (k, 0.75, 0.2), 0.21)
    return b


def cage():
    b = Build("cage", 203)
    for x in (-0.8, 0.8):
        b.beam("timber", (x, -1.2, 0.02), (x, 1.2, 0.02), 0.2, 0.24)
    b.box("rustplate", (-0.95, -0.95, 0.14), (0.95, 0.95, 0.22))
    b.box("rustplate", (-1.0, -1.0, 2.1), (1.0, 1.0, 2.18))
    for turn in range(4):
        with b.at(0, 0, 0, turn * 90):
            for i in range(9):
                x = -0.9 + i * 0.225
                b.cyl("metal", x, -0.92, 0.2, 2.12, 0.028 if i % 8 else 0.05, sides=6, tint=RUSTED)
            b.box("metal", (-0.95, -0.95, 1.1), (0.95, -0.89, 1.18), RUSTED)
    b.box("metal", (0.25, -1.02, 0.95), (0.5, -0.9, 1.3), BRASS)
    b.ring("metal", (0, 0, 2.35), (0, 1, 0), 0.2, 0.05, 10, IRON)
    b.box("hay", (-0.8, -0.8, 0.22), (0.8, 0.8, 0.3))
    return b


def watch_post():
    b = Build("watch_post", 204)
    h = 5.2
    legs = [(x, y) for x in (-1.25, 1.25) for y in (-1.25, 1.25)]
    for x, y in legs:
        logs(b, (x * 1.3, y * 1.3, -1.2), (x, y, h + 2.1), 0.14)
    for turn in range(4):
        with b.at(0, 0, 0, turn * 90):
            for z0, z1 in ((0.4, 2.6), (2.6, 4.8)):
                b.beam("timber", (-1.55 + z0 * 0.05, -1.5 + z0 * 0.045, z0), (1.5 - z1 * 0.05, -1.55 + z1 * 0.045, z1), 0.09, 0.13)
            b.box("rustplate" if turn % 2 else "plank", (-1.55, -1.6, h), (1.55, -1.52, h + 0.95), along=(0, 0, 1))
    b.box("plank", (-1.55, -1.55, h - 0.12), (1.55, 1.55, h), along=(1, 0, 0))
    for s in (-1, 1):
        lo, hi = ((-1.9, s * 1.95, h + 1.95), (1.9, s * 1.95, h + 1.95)), ((-1.9, 0, h + 3.0), (1.9, 0, h + 3.0))
        b.slope("corrugated", lo if s < 0 else lo[::-1], hi if s < 0 else hi[::-1], 0.05, tint=(0.9, 0.75, 0.65))
    b.ladder((0, -2.0, -0.2), (0, -1.6, h + 0.4), 0.5, RUSTED)
    b.lamp(0, -1.2, h + 2.4)
    b.cyl("metal", 1.0, 0, h + 0.95, h + 1.15, 0.05, sides=6, tint=IRON)
    b.tube("metal", [(1.0, 0, h + 1.2), (1.35, -0.35, h + 1.28), (1.75, -0.75, h + 1.36)], [0.06, 0.07, 0.1], 8, BRASS)
    return b


def palisade():
    b = Build("palisade", 205)
    x = -2.2
    while x < 2.2:
        r = b.rnd.uniform(0.13, 0.18)
        logs(b, (x, b.rnd.uniform(-0.05, 0.05), -1.0), (x + b.rnd.uniform(-0.08, 0.08), b.rnd.uniform(-0.12, 0.05), b.rnd.uniform(2.1, 2.7)), r, sharp=True)
        x += r * 2.05
    for z in (0.7, 1.7):
        b.beam("timber", (-2.3, 0.2, z), (2.3, 0.2, z), 0.12, 0.14)
    for px in (-1.1, 0.9):
        with frame(b, Matrix.Translation((px, -0.22, 1.1)) @ Matrix.Rotation(math.pi / 2, 4, "X")):
            sheet(b, 1.3, 1.2, "rustplate", 0.08)
    for px in (-1.8, 0.1, 1.7):
        logs(b, (px, -0.1, 0.1), (px + 0.1, -1.4, 1.1), 0.08, sharp=True)
    return b


def notice_board():
    b = Build("notice_board", 206)
    for x in (-0.95, 0.95):
        b.beam("timber", (x, 0, -0.6), (x, 0, 2.35), 0.14)
    b.box("plank", (-0.95, -0.05, 0.95), (0.95, 0.03, 2.05), along=(1, 0, 0))
    for s in (-1, 1):
        lo, hi = ((-1.25, s * 0.45, 2.2), (1.25, s * 0.45, 2.2)), ((-1.25, 0, 2.55), (1.25, 0, 2.55))
        b.slope("shingle", lo if s < 0 else lo[::-1], hi if s < 0 else hi[::-1], 0.05)
    for x, z, w, h, t in ((-0.7, 1.75, 0.4, 0.5, 3), (-0.2, 1.8, 0.34, 0.42, -4), (0.35, 1.7, 0.46, 0.6, 2), (0.75, 1.5, 0.3, 0.36, -6), (-0.55, 1.2, 0.36, 0.4, -2), (0.0, 1.25, 0.32, 0.38, 5)):
        c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
        q = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
        b.face("stucco", [(x + c * p - s * r, -0.065, z + s * p + c * r) for p, r in q], b.tone((0.92, 0.82, 0.62), 0.08))
        b.box("metal", (x - 0.02, -0.085, z + h * 0.38), (x + 0.02, -0.06, z + h * 0.38 + 0.04), BRASS)
    b.bracket_lamp(0.95, -0.05, 2.0, 0.35)
    return b


# ---------------------------------------------------------------- wrecks

def wheel(b, c, axis, r, broken=0):
    b.ring("metal", c, axis, r, 0.09, 18, RUSTED)
    ax = Vector(axis).normalized()
    u = ax.orthogonal().normalized()
    v = ax.cross(u)
    b.tube("metal", [Vector(c) - ax * 0.14, Vector(c) + ax * 0.14], r * 0.16, 8, IRON)
    for i in range(8 - broken):
        a = math.tau * i / 8
        b.beam("timber", Vector(c), Vector(c) + (u * math.cos(a) + v * math.sin(a)) * (r - 0.06), 0.07, 0.07)


def wagon_wreck():
    """Steam wagon on its side, load spilled."""
    b = Build("wagon_wreck", 211)
    with frame(b, Matrix.Translation((0, 0, 0.35)) @ Matrix.Rotation(math.radians(-62), 4, "Y") @ Matrix.Rotation(math.radians(4), 4, "X")):
        b.box("plank", (-0.95, -1.4, 0.75), (0.95, 2.3, 0.87), along=(0, 1, 0))
        for x in (-0.95, 0.95):
            b.box("plank", (x - 0.04, -1.4, 0.87), (x + 0.04, 2.3, 1.45), along=(0, 1, 0))
        b.box("plank", (-0.95, 2.26, 0.87), (0.95, 2.34, 1.45))
        for x in (-0.6, 0.6):
            b.girder((x, -3.3, 0.66), (x, 2.4, 0.66), 0.14, RUSTED)
        b.tube("plate", [(0, -3.2, 1.35), (0, -1.5, 1.35)], 0.55, 14, (0.85, 0.7, 0.6))
        for y in (-3.1, -2.35, -1.6):
            b.tube("metal", [(0, y, 1.35), (0, y + 0.08, 1.35)], 0.58, 14, BRASS)
        b.cyl("metal", 0, -2.8, 1.8, 2.6, 0.15, 0.19, 10, IRON)
        wheel(b, (1.1, 1.5, 0.65), (1, 0, 0), 0.65)
        wheel(b, (-1.1, 1.5, 0.65), (1, 0, 0), 0.65, 3)
        wheel(b, (1.1, -2.4, 0.5), (1, 0, 0), 0.5)
        for y in (0.0, 1.1, 2.2):
            b.tube("metal", [(0.95, y, 1.4), (0.85, y, 2.1), (0.3, y, 2.5), (-0.1, y, 2.55)], 0.03, 5, RUSTED)
    wheel(b, (-2.4, -1.6, 0.12), (0.15, 0.1, 1), 0.55, 2)
    crate(b, 2.3, 0.6, 0.4, 25)
    crate(b, 2.9, -0.4, 0.3, 70)
    crate(b, -1.7, 1.9, 0.35, 12)
    barrel(b, 1.9, 1.9)
    drum(b, 2.6, -1.7, 0.0, lying=35)
    bag(b, (1.7, -0.9, 0), 40)
    bag(b, (3.2, 0.9, 0), 110)
    for _ in range(9):
        x, y = b.rnd.uniform(-3, 3.4), b.rnd.uniform(-3.4, 3)
        with b.at(x, y, 0.03, b.rnd.uniform(0, 180)):
            b.box("plank", (-0.6, -0.08, 0), (0.6, 0.08, 0.04), along=(1, 0, 0))
    return b


def airship_hull():
    """Forward half of a crashed airship: bare ribs, torn skin, the gondola crushed under it."""
    b = Build("airship_hull", 212)
    length, sides = 22.0, 12
    prof = [(0.0, 0.4), (0.08, 1.9), (0.2, 3.3), (0.36, 4.2), (0.52, 4.5), (0.68, 4.3), (0.84, 3.9), (1.0, 3.4)]

    def pt(i, j):
        t, r = prof[i]
        a = math.tau * j / sides
        sag = 1.0 - 0.28 * t
        return Vector((math.sin(a) * r * 1.1, -length / 2 + t * length, 3.1 + 0.9 * (1 - t) - math.cos(a) * r * sag))
    n = len(prof)
    skinned = {(i, j) for i in range(n - 1) for j in range(sides) if (i < 2 or b.rnd.random() < 0.52 - 0.055 * i)}
    for i in range(n):
        for j in range(sides):
            if i > 5 and j in (5, 6, 7) and i == 7:
                continue
            b.beam("metal", pt(i, j), pt(i, (j + 1) % sides), 0.12, 0.2, RUSTED if (i + j) % 3 else IRON)
    for j in range(sides):
        for i in range(n - 1):
            if b.rnd.random() < 0.9 or i < 3:
                b.beam("metal", pt(i, j), pt(i + 1, j), 0.09, 0.12, RUSTED if (i * j) % 2 else IRON)
    for i, j in skinned:
        q = [pt(i, j), pt(i, (j + 1) % sides), pt(i + 1, (j + 1) % sides), pt(i + 1, j)]
        c = sum(q, Vector()) / 4
        tone = b.tone((0.62, 0.55, 0.45) if i > 1 else (0.5, 0.42, 0.36), 0.12)
        q = [p.lerp(c, 0.02) for p in q]
        if (q[1] - q[0]).cross(q[2] - q[0]).dot(c - Vector((0, c.y, 3.1))) < 0:
            q = q[::-1]
        two(b, "sack" if i > 0 else "plate", q, tone, (0, 1, 0))
    b.tube("metal", [(0, -length / 2 - 0.9, 4.0), (0, -length / 2, 4.0), (0, -length / 2 + 0.4, 4.0)], [0.05, 0.42, 0.5], 12, BRASS)
    # Gondola, heeled over and half buried beside the keel.
    with frame(b, Matrix.Translation((3.6, 1.5, 0.35)) @ Matrix.Rotation(math.radians(17), 4, "Y") @ Matrix.Rotation(math.radians(9), 4, "Z")):
        for turn, x, y, w in ((0, -1.2, -3.4, 2.4), (90, 1.2, -3.4, 6.8), (180, 1.2, 3.4, 2.4), (270, -1.2, 3.4, 6.8)):
            with b.at(x, y, 0, turn):
                holes = [(0.5, 1.9, 1.05, 1.9)] if w < 3 else [(0.6 + k * 1.55, 1.7 + k * 1.55, 1.05, 1.9) for k in range(4)]
                b.wall("plank", w, -1.2, 2.3, holes, foot=0.7)
                for o in holes:
                    b.window(o, 2, 1, BRASS, sill=None, lintel=None, lit=0.12)
        b.box("rustplate", (-1.3, -3.5, 2.3), (1.3, 3.5, 2.42))
        b.box("metal", (-1.28, -3.48, 0.6), (1.28, 3.48, 0.7), BRASS)
        b.rail_guard([(-1.25, -3.45, 2.42), (1.25, -3.45, 2.42), (1.25, 1.0, 2.42)], 0.7, RUSTED)
    # Tail fin fallen flat, skin scraps.
    with frame(b, Matrix.Translation((-5.4, 6.5, 0.2)) @ Matrix.Rotation(math.radians(-14), 4, "Y") @ Matrix.Rotation(math.radians(30), 4, "Z")):
        two(b, "rustplate", [(-1.8, -2.2, 0), (1.6, -1.4, 0), (1.6, 2.2, 0), (-0.8, 2.2, 0)], (0.9, 0.8, 0.7))
        for p, q in (((-1.8, -2.2), (1.6, -1.4)), ((1.6, -1.4), (1.6, 2.2)), ((1.6, 2.2), (-0.8, 2.2)), ((-0.8, 2.2), (-1.8, -2.2))):
            b.beam("metal", (*p, 0), (*q, 0), 0.14, 0.14, RUSTED)
    for x, y in ((-6.5, -3), (5.5, -7), (6.8, 6.0), (-4.5, -8.5), (2.0, 11.5)):
        with b.at(x, y, 0.06, b.rnd.uniform(0, 360)):
            sheet(b, 1.8, 1.3, "rustplate", 0.25, rusty(b))
    return b


def airship_engine():
    """Engine pod dug into its own furrow."""
    b = Build("airship_engine", 213)
    with frame(b, Matrix.Translation((0, 0, 0.75)) @ Matrix.Rotation(math.radians(24), 4, "X") @ Matrix.Rotation(math.radians(12), 4, "Y")):
        b.tube("plate", [(0, -1.7, 0), (0, -1.3, 0), (0, 0.6, 0), (0, 1.7, 0), (0, 2.1, 0)], [0.62, 0.85, 0.9, 0.55, 0.2], 14, (0.9, 0.75, 0.6))
        for y in (-1.2, -0.3, 0.6):
            b.tube("metal", [(0, y, 0), (0, y + 0.1, 0)], 0.93, 14, BRASS)
        b.tube("metal", [(0, -2.3, 0), (0, -1.6, 0)], [0.1, 0.28], 10, BRASS)
        for i in range(4):
            a = math.tau * i / 4 + 0.5
            d, s = Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0.5, math.cos(a))).normalized() * 0.17
            r = 1.0 if i == 1 else 2.0
            q = [Vector((0, -1.95, 0)) + v for v in (d * 0.2 - s * 0.6, d * 0.2 + s * 0.6, d * r + s, d * r - s)]
            two(b, "plank", q, (0.8, 0.6, 0.45), d)
        for s in (-1, 1):
            for k in range(3):
                b.tube("metal", [(s * 0.8, -0.9 + k * 0.5, 0.3), (s * 1.15, -0.85 + k * 0.5, 0.35), (s * 1.2, -0.2 + k * 0.5, 0.3)], 0.08, 7, RUSTED)
        b.girder((0, 0, 0.8), (0.3, 0.4, 2.2), 0.2, RUSTED)
        b.girder((0, -0.8, 0.8), (-0.4, -0.7, 1.7), 0.2, RUSTED)
    m = Mound(2.4, 3.0, 0.7, 5)
    with b.at(0, -1.2, 0):
        m.skin(b, "soil", grey(0.9))
    for _ in range(10):
        p, _n = m.spot(b.rnd, 1.1)
        chunk(b, "rock", (p.x, p.y - 1.2, max(0.05, p.z)), b.rnd.uniform(0.12, 0.3), grey(0.8))
    return b


# ---------------------------------------------------------------- ruins

def ruin_tower():
    """Broken round tower, open on one side, a stair winding up what's left."""
    b = Build("ruin_tower", 221)
    r, t, n = 3.6, 0.75, 20
    top = [2.0 + 8.5 * max(0.0, math.cos((i - 11) / n * math.tau) * 0.5 + 0.5) ** 1.3 + b.rnd.uniform(-0.6, 0.6) for i in range(n)]
    top = [round(z / 0.33) * 0.33 for z in top]
    for i in range(n):
        if i in (0, 1):
            continue
        a0, a1 = math.tau * i / n - math.pi / 2 - 0.3, math.tau * (i + 1) / n - math.pi / 2 - 0.3
        z = top[i]
        o0, o1 = (Vector((math.cos(a) * r, math.sin(a) * r, 0)) for a in (a0, a1))
        i0, i1 = o0 * (1 - t / r), o1 * (1 - t / r)
        up, dn = Vector((0, 0, z)), Vector((0, 0, FOOT))
        c = b.tone(MOSSY, 0.08)
        slit = i in (7, 11, 15) and z > 5
        for z0, z1, tone in ((FOOT, 0.4, 0.7), (0.4, z, 1.0)):
            q = tuple(k * tone for k in c)
            A, B = Vector((0, 0, z0)), Vector((0, 0, z1))
            b.face("stone", [o0 + A, o1 + A, o1 + B, o0 + B], q, (0, 0, 1))
            b.face("stone", [i1 + A, i0 + A, i0 + B, i1 + B], tuple(k * 0.75 for k in q), (0, 0, 1))
        b.face("stone", [o0 + up, o1 + up, i1 + up, i0 + up], c)
        for p, q in ((o0, i0), (i1, o1)):
            b.face("stone", [p + dn, q + dn, q + up, p + up][::-1], tuple(k * 0.8 for k in c), (0, 0, 1))
        if slit:
            m = (o0 + o1) / 2
            with b.at(m.x * 1.003, m.y * 1.003, 0, math.degrees((a0 + a1) / 2) + 90):
                b.box("stone", (-0.12, -0.04, 3.4), (0.12, 0.05, 4.8), CHAR)
                b.box("cutstone", (-0.3, -0.1, 4.8), (0.3, 0.05, 5.0), grey(0.8))
        if 3 <= i <= 15:
            zt = 0.35 + (i - 3) * 0.5
            if zt < z - 0.6:
                w = [i0 * 0.99, i1 * 0.99, i1 * 0.66, i0 * 0.66]
                b.face("cutstone", [w[3] + Vector((0, 0, zt)), w[0] + Vector((0, 0, zt)), w[1] + Vector((0, 0, zt)), w[2] + Vector((0, 0, zt))], grey(0.8))
                b.face("cutstone", [w[2] + Vector((0, 0, zt - 0.28)), w[2] + Vector((0, 0, zt)), w[3] + Vector((0, 0, zt)), w[3] + Vector((0, 0, zt - 0.28))][::-1], grey(0.65))
                b.face("cutstone", [w[0] + Vector((0, 0, zt)), w[3] + Vector((0, 0, zt)), w[3] + Vector((0, 0, zt - 0.5)), w[0] + Vector((0, 0, zt - 0.5))], grey(0.6))
                b.face("cutstone", [w[3] + Vector((0, 0, zt - 0.28)), w[2] + Vector((0, 0, zt - 0.28)), w[1] + Vector((0, 0, zt - 0.28)), w[0] + Vector((0, 0, zt - 0.28))], grey(0.4))
    # A steel hoop once held it together; it hangs where the wall is gone.
    for z in (2.6, 5.2):
        for i in range(2, n - 1):
            if top[i] > z + 0.2:
                a0, a1 = math.tau * i / n - math.pi / 2 - 0.3, math.tau * (i + 1) / n - math.pi / 2 - 0.3
                b.beam("metal", (math.cos(a0) * (r + 0.05), math.sin(a0) * (r + 0.05), z), (math.cos(a1) * (r + 0.05), math.sin(a1) * (r + 0.05), z), 0.08, 0.22, RUSTED)
    m = Mound(2.6, 2.2, 0.8, 9)
    with b.at(0.8, -4.6, 0):
        m.skin(b, "rock", grey(0.8), 4, 12)
    for _ in range(26):
        a, d = b.rnd.uniform(0, math.tau), b.rnd.uniform(3.9, 7.5)
        s = b.rnd.uniform(0.18, 0.5)
        with b.at(math.cos(a) * d, math.sin(a) * d, s * 0.2, b.rnd.uniform(0, 90), b.rnd.uniform(-25, 25)):
            b.box("cutstone" if b.rnd.random() < 0.3 else "stone", (-s, -s * 0.6, -s * 0.5), (s, s * 0.6, s * 0.5), MOSSY)
    return b


def ruin_wall():
    b = Build("ruin_wall", 222)
    hs = [1.1, 2.0, 2.9, 3.6, 3.3, 3.5, 3.4, 2.4, 1.5, 0.7]
    for i, h in enumerate(hs):
        x = -3.5 + i * 0.7
        lo = 2.35 if i in (4, 5) else FOOT
        b.box("stone", (x, -0.35, lo), (x + 0.7, 0.35, h), MOSSY)
    b.box("cutstone", (-0.95, -0.42, 2.3), (0.95, 0.42, 2.62), grey(0.85))
    for x in (-0.85, 0.7):
        b.box("cutstone", (x, -0.4, FOOT), (x + 0.15, 0.4, 2.3), grey(0.8))
    b.beam("stone", (-3.3, -0.3, FOOT), (-2.6, -0.9, 1.6), 0.6, 0.5, MOSSY)
    for _ in range(12):
        s = b.rnd.uniform(0.15, 0.42)
        with b.at(b.rnd.uniform(-4.4, 4.6), b.rnd.choice((-1, 1)) * b.rnd.uniform(0.7, 2.0), s * 0.25, b.rnd.uniform(0, 90), b.rnd.uniform(-20, 20)):
            b.box("stone", (-s, -s * 0.6, -s * 0.5), (s, s * 0.6, s * 0.5), MOSSY)
    return b


def standing_stone():
    """Monolith split by an Aether vein, clamped by some later engineer."""
    b = Build("standing_stone", 223)
    lv = [(-1.2, 0.95, 0.6), (0.0, 0.9, 0.55), (1.6, 0.8, 0.5), (3.1, 0.62, 0.42), (3.9, 0.36, 0.28)]
    for k, ((z0, w0, d0), (z1, w1, d1)) in enumerate(zip(lv, lv[1:])):
        lean0, lean1 = z0 * 0.05, z1 * 0.05
        p = [Vector((x * w0 + lean0, y * d0, z0)) for x, y in ((-1, -1), (1, -1), (1.05, 1), (-1, 0.95))]
        q = [Vector((x * w1 + lean1, y * d1, z1)) for x, y in ((-1, -1), (1, -1), (1.05, 1), (-1, 0.95))]
        for i in range(4):
            j = (i + 1) % 4
            b.face("rock", [p[i], p[j], q[j], q[i]], b.tone(MOSSY, 0.1))
        if k == len(lv) - 2:
            b.face("rock", q, MOSSY)
    zig = [(0.1, 0.1), (-0.12, 0.8), (0.16, 1.5), (0.0, 2.2), (0.24, 2.9), (0.16, 3.45)]
    for (x0, z0), (x1, z1) in zip(zig, zig[1:]):
        for y, s in ((-1, 1), (1, -1)):
            d0, d1 = 0.55 - z0 * 0.043 + 0.012, 0.55 - z1 * 0.043 + 0.012
            q = [(x0 - 0.05, y * d0, z0), (x0 + 0.05, y * d0, z0), (x1 + 0.05, y * d1, z1), (x1 - 0.05, y * d1, z1)]
            b.face("aether", q if s > 0 else q[::-1])
    for z, w, d in ((1.0, 0.88, 0.56), (2.5, 0.76, 0.5)):
        x = z * 0.05
        for y in (-1, 1):
            b.box("metal", (x - w, y * d - 0.05, z), (x + w + 0.05, y * d + 0.05, z + 0.16), BRASS)
        for s in (-1, 1):
            b.box("metal", (x + s * w - 0.05, -d, z), (x + s * w + 0.07, d, z + 0.16), BRASS)
    b.light("aether", 0, -1.2, 1.8, 6)
    for _ in range(7):
        a = b.rnd.uniform(0, 6.28)
        chunk(b, "rock", (math.cos(a) * 1.25, math.sin(a) * 1.0, 0.05), b.rnd.uniform(0.12, 0.28), MOSSY)
    return b


def aether_altar():
    b = Build("aether_altar", 224)
    b.cyl("cutstone", 0, 0, -1.2, 0.28, 2.6, sides=12, tint=grey(0.75))
    b.cyl("stone", 0, 0, 0.28, 0.55, 1.9, sides=12, tint=MOSSY)
    b.ring("metal", (0, 0, 0.62), (0, 0, 1), 1.75, 0.16, 24, BRASS)
    for i in range(8):
        a = math.tau * i / 8
        c = Vector((math.cos(a), math.sin(a), 0))
        b.beam("metal", c * 0.75 + UP * 0.6, c * 1.65 + UP * 0.6, 0.09, 0.09, COPPER)
        if i % 2:
            b.cyl("metal", c.x * 2.25, c.y * 2.25, 0.28, 1.15, 0.12, 0.08, 8, IRON)
            b.cyl("aether", c.x * 2.25, c.y * 2.25, 1.15, 1.35, 0.1, 0.02, 6)
    for i in range(9):
        a = b.rnd.uniform(0, 6.28)
        d = Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1.2 if i else 6))
        crystal(b, "aether", (math.cos(a) * 0.32 * bool(i), math.sin(a) * 0.32 * bool(i), 0.5), d, 0.3 if i == 0 else 0.15, 2.4 if i == 0 else b.rnd.uniform(0.8, 1.5))
    b.light("aether", 0, 0, 2.6, 11)
    return b


def star_shrine():
    """Round dais with a tall brass-bound ring to look at the sky through; the game hangs the stars in it (StarShrine.gd)."""
    b = Build("star_shrine", 225)
    # Each step has a sloped edge, so you walk up it.
    b.cyl("cutstone", 0, 0, -1.4, 0.0, 4.5, sides=16, tint=grey(0.72))
    for z, r, mat, t in ((0.0, 4.5, "cutstone", grey(0.72)), (0.18, 3.8, "cutstone", grey(0.82)), (0.36, 3.1, "stone", MOSSY)):
        b.cyl(mat, 0, 0, z, z + (0.18 if z < 0.3 else 0.14), r, r - 0.34, sides=16, tint=t)
    b.ring("metal", (0, 0, 0.52), (0, 0, 1), 2.35, 0.1, 32, BRASS)
    b.ring("metal", (0, 0, 0.52), (0, 0, 1), 1.55, 0.07, 28, COPPER)
    for i in range(7):      # one inlaid stud for each constellation
        a = math.tau * i / 7 - math.pi / 2
        b.cyl("aether", math.cos(a) * 1.95, math.sin(a) * 1.95, 0.48, 0.56, 0.11, 0.07, 6)
    # The ring: dressed stone blocks, bound in brass, broken open at the top.
    c, r, y0 = Vector((0, 0, 3.0)), 2.15, 0.9
    gap, n = math.radians(38), 15
    for i in range(n):
        a0 = math.pi / 2 + gap / 2 + (math.tau - gap) * i / n + 0.012
        a1 = math.pi / 2 + gap / 2 + (math.tau - gap) * (i + 1) / n - 0.012
        w = 0.34 + b.rnd.uniform(-0.02, 0.03)
        ends = []
        for a in (a0, a1):
            d = Vector((math.cos(a), 0, math.sin(a)))
            ends.append([c + d * (r - 0.02) + Vector((0, y0 - w, 0)), c + d * (r + 0.52) + Vector((0, y0 - w, 0)),
                         c + d * (r + 0.52) + Vector((0, y0 + w, 0)), c + d * (r - 0.02) + Vector((0, y0 + w, 0))])
        p, q = ends
        t = b.tone(MOSSY if b.rnd.random() < 0.4 else grey(0.85), 0.12)
        for k in range(4):
            j = (k + 1) % 4
            b.face("cutstone", [p[k], p[j], q[j], q[k]], t)
        b.face("cutstone", p[::-1], t)
        b.face("cutstone", q, t)
    m = 40
    for y in (y0 - 0.38, y0 + 0.38):
        pts = [c + Vector((math.cos(a) * (r + 0.05), y - 0.0, math.sin(a) * (r + 0.05))) for a in
               (math.pi / 2 + gap / 2 + (math.tau - gap) * i / m for i in range(m + 1))]
        b.tube("metal", pts, 0.055, 6, BRASS)
    for s in (-1, 1):       # pointed ends either side of the gap
        a = math.pi / 2 + s * gap / 2
        d = Vector((math.cos(a), 0, math.sin(a)))
        crystal(b, "aether", c + d * (r + 0.25) + Vector((0, y0, 0)), Vector((s * -0.25, 0, 1)), 0.13, 0.75)
        # Buttresses
        b.beam("cutstone", (s * 2.2, y0, 0.3), (s * 2.05, y0, 1.5), 0.62, 0.8, grey(0.7))
        b.beam("cutstone", (s * 1.2, y0, 0.3), (s * 1.2, y0, 0.95), 0.9, 0.8, grey(0.75))
    b.box("cutstone", (-0.9, y0 - 0.45, 0.3), (0.9, y0 + 0.45, 0.72), grey(0.78))
    # Waist-high slab in front, where you lay your hand.
    b.cyl("stone", 0, -1.15, 0.45, 1.05, 0.3, 0.24, 8, grey(0.8))
    b.cyl("metal", 0, -1.15, 1.05, 1.12, 0.46, 0.46, 14, BRASS)
    b.cyl("aether", 0, -1.15, 1.12, 1.17, 0.26, 0.2, 7)
    b.light("aether", 0, -0.6, 1.9, 7)
    for _ in range(9):
        a = b.rnd.uniform(0, 6.28)
        chunk(b, "rock", (math.cos(a) * 4.4, math.sin(a) * 4.4, 0.05), b.rnd.uniform(0.12, 0.3), MOSSY)
    return b


# ---------------------------------------------------------------- dens

def bone_heap():
    b = Build("bone_heap", 231)
    m = Mound(1.3, 1.1, 0.35, 3)
    m.skin(b, "soil", grey(0.8), 4, 12)
    for _ in range(16):
        p, _n = m.spot(b.rnd, 1.1)
        a, l = b.rnd.uniform(0, 6.28), b.rnd.uniform(0.35, 0.9)
        long_bone(b, p + Vector((0, 0, 0.05)), p + Vector((math.cos(a) * l, math.sin(a) * l, b.rnd.uniform(0.02, 0.3))), b.rnd.uniform(0.025, 0.045))
    skull(b, (0.2, -0.6, 0.12), 20, 0.4)
    skull(b, (-0.7, 0.3, 0.1), 200, 0.34)
    return b


def ribcage():
    """What is left of something far bigger than a horse."""
    b = Build("ribcage", 232)
    spine = [Vector((0, y, 1.5 + 0.35 * math.sin((y + 3) * 0.6))) for y in (-3.4, -2.6, -1.8, -1.0, -0.2, 0.6, 1.4, 2.2, 3.0, 3.8, 4.6)]
    for i, p in enumerate(spine):
        s = 1.0 - max(0, i - 6) * 0.16
        b.tube("bone", [p - Vector((0, 0.3, 0)), p + Vector((0, 0.3, 0))], [0.17 * s, 0.13 * s], 7, b.tone(WHITE, 0.08))
        b.beam("bone", p, p + Vector((0, 0.15, 0.42 * s)), 0.05, 0.16 * s)
        if 1 <= i <= 7:
            for q in (-1, 1):
                if (i, q) in ((3, 1), (6, -1)):
                    continue
                w = 1.25 - abs(i - 3.5) * 0.12
                b.tube("bone", [p, p + Vector((q * w * 0.7, 0, 0.1)), p + Vector((q * w * 1.05, 0.05, -0.6)), Vector((q * w * 0.95, p.y + 0.12, 0.35)), Vector((q * w * 0.55, p.y + 0.2, -0.1))], [0.08, 0.075, 0.07, 0.06, 0.03], 6, b.tone(WHITE, 0.1))
    skull(b, (0.3, -4.6, 0.0), 12, 1.25)
    long_bone(b, (1.9, 2.4, 0.08), (3.0, 1.2, 0.1), 0.11)
    long_bone(b, (-2.0, 1.0, 0.08), (-2.4, 2.7, 0.1), 0.11)
    return b


def beast_den():
    """Boulders over a dark hollow, the way in worn smooth."""
    b = Build("beast_den", 233)
    for x, y, z, s, f in ((-2.3, 0.3, 0.7, 1.5, 1.1), (2.4, 0.2, 0.8, 1.6, 1.1), (0.2, 1.9, 1.1, 2.0, 1.0), (-1.4, 1.6, 1.9, 1.5, 0.8), (1.5, 1.4, 2.1, 1.6, 0.75), (0.0, 0.5, 2.7, 1.7, 0.55), (-3.2, 1.6, 0.4, 1.2, 1.0), (3.3, 1.7, 0.4, 1.2, 1.0), (-2.7, -1.2, 0.2, 0.7, 1.0), (2.8, -1.3, 0.2, 0.8, 0.9)):
        chunk(b, "rock", (x, y, z), s, grey(0.9), f, 0.06)
    b.box("soil", (-1.3, 0.4, -0.4), (1.3, 0.6, 2.2), grey(0.05))
    m = Mound(2.4, 2.2, 0.28, 7)
    with b.at(0, -1.6, 0):
        m.skin(b, "soil", grey(0.9), 4, 14)
    for a, c in (((-1.2, -1.9, 0.2), (-0.5, -2.4, 0.24)), ((0.9, -2.3, 0.2), (1.6, -1.8, 0.25)), ((0.1, -3.0, 0.15), (0.7, -3.3, 0.12))):
        long_bone(b, a, c, 0.05)
    skull(b, (1.4, -2.7, 0.1), 40, 0.45)
    for x, y in ((-3.6, 0.2), (3.7, 0.4), (-1.9, -2.0), (2.1, 3.3)):
        tuft(b, x, y, 0.0, 9, 0.7, (0.45, 0.5, 0.26))
    return b


def dragon_nest():
    """Ring of torn trees and bones round a scorched bowl, three eggs in it."""
    b = Build("dragon_nest", 234)
    for ring, r, z, n in ((0, 5.2, 0.35, 15), (1, 4.8, 0.95, 13), (2, 5.0, 1.5, 11)):
        for i in range(n):
            a = math.tau * (i + 0.4 * ring) / n + b.rnd.uniform(-0.1, 0.1)
            if ring and abs(math.sin((a + math.pi / 2) / 2)) < 0.2:
                continue            # the low side it lands on
            c = Vector((math.cos(a) * r, math.sin(a) * r, z + b.rnd.uniform(-0.12, 0.12)))
            t = Vector((-math.sin(a), math.cos(a), b.rnd.uniform(-0.18, 0.18)))
            l = b.rnd.uniform(1.4, 2.1)
            w = b.rnd.uniform(0.16, 0.3)
            b.tube("bark", [c - t * l, c, c + t * l * 0.8, c + t * l * 1.25], [w * 1.1, w, w * 0.7, 0.03], 7, b.tone(CHAR if b.rnd.random() < 0.55 else grey(0.6), 0.2), cap_mat="logend")
    for i in range(11):
        a = math.tau * i / 11 + 0.2
        c = Vector((math.cos(a) * 5.0, math.sin(a) * 5.0, 0.6))
        o = Vector((math.cos(a + 0.35), math.sin(a + 0.35), 0))
        b.tube("bone", [c, c + o * 1.2 + UP * 0.8, c + o * 1.5 + UP * b.rnd.uniform(1.7, 2.6)], [0.14, 0.11, 0.01], 6, b.tone(WHITE, 0.12))
    m = Mound(4.6, 4.6, 0.3, 4, 0.4)
    m.skin(b, "soil", CHAR, 6, 18)
    for i in range(7):
        a = b.rnd.uniform(0, 6.28)
        p = Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 0.2))
        for _ in range(3):
            q = p + Vector((b.rnd.uniform(-0.8, 0.8), b.rnd.uniform(-0.8, 0.8), -0.04))
            b.beam("molten", p, q, 0.07, 0.05)
            p = q
    for x, y, s, t in ((-0.5, 0.4, 1.0, (0.5, 0.2, 0.16)), (0.55, 0.5, 0.92, (0.42, 0.18, 0.15)), (0.05, -0.45, 0.86, (0.56, 0.26, 0.18))):
        with b.at(x, y, 0.25, 0, b.rnd.uniform(-14, 14)):
            b.tube("rock", [(0, 0, 0), (0, 0, 0.12 * s), (0, 0, 0.45 * s), (0, 0, 0.8 * s), (0, 0, 1.02 * s), (0, 0, 1.08 * s)], [0.12 * s, 0.3 * s, 0.4 * s, 0.29 * s, 0.1 * s, 0.01], 12, tuple(c * 2 for c in t))
    b.light("amber", 0, 0, 1.6, 9)
    skull(b, (2.7, -1.9, 0.2), 130, 0.8)
    long_bone(b, (-2.6, -1.4, 0.35), (-1.4, -2.3, 0.35), 0.1)
    long_bone(b, (-2.9, 1.9, 0.35), (-1.9, 2.6, 0.4), 0.09)
    return b


def dig_frame():
    """Headframe over a shaft somebody should not have sunk."""
    b = Build("dig_frame", 235)
    for x in (-1.5, 1.5):
        for y in (-1.5, 1.5):
            b.beam("timber", (x * 1.25, y * 1.25, -1.0), (x * 0.45, y * 0.45, 5.4), 0.24, 0.24)
    for z, k in ((1.6, 1.06), (3.4, 0.76)):
        for turn in range(4):
            with b.at(0, 0, 0, turn * 90):
                b.beam("timber", (-1.5 * k, -1.5 * k, z), (1.5 * k, -1.5 * k, z), 0.16, 0.2)
    b.girder((-0.9, 0, 5.4), (0.9, 0, 5.4), 0.3, RUSTED)
    wheel(b, (0, 0, 4.95), (1, 0, 0), 0.5)
    b.cyl("metal", 0, -0.5, 0.9, 4.95, 0.025, sides=5, tint=IRON)
    b.tube("rustplate", [(0, -0.5, 0.35), (0, -0.5, 0.95)], [0.3, 0.42], 10)
    for turn in range(4):
        with b.at(0, 0, 0, turn * 90):
            b.box("timber", (-1.35, -1.35, -0.6), (1.35, -1.05, 0.4))
    b.box("soil", (-1.1, -1.1, -0.5), (1.1, 1.1, 0.05), grey(0.04))
    for i in range(6):
        a = math.tau * i / 6
        crystal(b, "aether", (math.cos(a) * 0.85, math.sin(a) * 0.85, 0.0), (math.cos(a) * -0.3, math.sin(a) * -0.3, 1), 0.12, b.rnd.uniform(0.4, 0.9))
    b.light("aether", 0, 0, 0.9, 8)
    for x, y, rx, h in ((-4.2, 1.2, 1.9, 1.3), (3.9, 2.2, 1.6, 1.0)):
        m = Mound(rx, rx * 0.85, h, x)
        with b.at(x, y, 0):
            m.skin(b, "soil", grey(1.0), 5, 14)
            for _ in range(8):
                p, _n = m.spot(b.rnd, 1.0)
                chunk(b, "rock", p, b.rnd.uniform(0.12, 0.3), grey(0.85))
    b.lamp(-1.4, -1.55, 2.4)
    barrel(b, 2.7, -1.6)
    crate(b, 2.9, -0.5, 0.4, 14)
    for k in range(5):
        with b.at(-3.0 + k * 0.1, -2.4 - k * 0.02, 0.05 + k * 0.05, 8 * k):
            b.box("plank", (-1.1, -0.1, 0), (1.1, 0.1, 0.05), along=(1, 0, 0))
    return b


TARGETS = {f.__name__: f for f in (tent, campfire, cage, watch_post, palisade, notice_board, wagon_wreck, airship_hull, airship_engine,
                                   ruin_tower, ruin_wall, standing_stone, aether_altar, star_shrine, bone_heap, ribcage, beast_den, dragon_nest, dig_frame)}


def main():
    os.makedirs(OUT, exist_ok=True)
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or TARGETS:
        root = TARGETS[name]().finish(reach=1.2)
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(OUT, name + ".glb")), use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
        print("built", name, sum(sum(len(p.vertices) - 2 for p in c.data.polygons) for c in root.children if c.type == "MESH"))
        for c in list(root.children) + [root]:
            bpy.data.objects.remove(c, do_unlink=True)


main()
