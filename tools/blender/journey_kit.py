"""Shared pieces of the countryside Figment sets (build_forest.py, build_wetland.py, build_wilds.py): cabins, water and
cart wheels, turf mounds, hulls, sandbags, lantern posts. Same conventions as build_desert.py: metres, fronts face -Y."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_desert import *  # noqa: E402,F403

FIELDSTONE = (0.80, 0.80, 0.76)
OAK = (0.78, 0.64, 0.48)
GREYWOOD = (0.62, 0.60, 0.56)
TURF = (0.24, 0.34, 0.13)
STRAW = (0.95, 0.80, 0.45)
BARNRED = (0.62, 0.20, 0.14)
ROPE = (0.86, 0.72, 0.50)


def cabin(b, x0, x1, y0, y1, h, ridge, wall="plank", roof="shingle", front=(), side=1, foot=-0.5, z=0.0, paint=OAK, lit=0.95, over=0.45):
    """Gabled building, ridge along X. front: openings of the front wall; one that starts at the floor is a door."""
    for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, z, turn):
            holes = list(front) if turn == 0 else (spaced(w, side, 1.0, 1.1, 2.2) if turn != 180 and side else [])
            b.wall(wall, w, foot, h, holes, foot=0.65)
            for o in holes:
                if o[2] < 0.6:
                    b.door(o, leaves=2 if o[1] - o[0] > 1.6 else 1, tint=(0.42, 0.32, 0.24))
                else:
                    b.window(o, 2, 2, IRON, sill="timber", lintel="timber", lit=lit)
    with b.at(0, 0, z):
        b.roof(roof, x0, x1, y0, y1, h, ridge, over)
        for s, x in ((-1, x0), (1, x1)):
            b.gable(wall, y0, y1, h, ridge, x, s)


def paddlewheel(b, c, r, width, paddles=14, tint=GREYWOOD, axis="X"):
    """Water wheel: two rims, spokes and paddles on an iron axle."""
    c = Vector(c)
    ax = Vector((1, 0, 0)) if axis == "X" else Vector((0, 1, 0))
    u = Vector((0, 1, 0)) if axis == "X" else Vector((1, 0, 0))
    for s in (-1, 1):
        o = c + ax * s * width / 2
        b.ring("timber", o, ax, r, 0.2, paddles * 2, tint)
        b.ring("metal", o, ax, r * 0.62, 0.1, paddles, RUSTED)
        for i in range(paddles // 2):
            a = math.tau * i / (paddles // 2)
            b.beam("timber", o, o + (u * math.cos(a) + UP * math.sin(a)) * (r - 0.1), 0.12, 0.12, tint)
    for i in range(paddles):
        a = math.tau * i / paddles
        d = u * math.cos(a) + UP * math.sin(a)
        two(b, "plank", [c + d * (r - 0.6) - ax * width / 2, c + d * (r - 0.6) + ax * width / 2, c + d * (r + 0.12) + ax * width / 2, c + d * (r + 0.12) - ax * width / 2], b.tone(tint, 0.12), d)
    b.tube("metal", [c - ax * (width / 2 + 0.6), c + ax * (width / 2 + 0.6)], 0.16, 10, IRON)


def cartwheel(b, c, r, tint=OAK, axis=(0, 1, 0), spokes=8):
    c, ax = Vector(c), Vector(axis).normalized()
    b.ring("timber", c, ax, r, 0.12, 18, tint)
    b.ring("metal", c, ax, r + 0.03, 0.04, 18, IRON)
    u = ax.orthogonal().normalized()
    v = ax.cross(u)
    for i in range(spokes):
        a = math.tau * i / spokes
        b.beam("timber", c, c + (u * math.cos(a) + v * math.sin(a)) * (r - 0.05), 0.06, 0.06, tint)
    b.tube("metal", [c - ax * 0.12, c + ax * 0.12], r * 0.16, 8, IRON)


def ironwheel(b, c, r, width, axis=(0, 1, 0), tint=IRON, lugs=0):
    """Traction wheel: a broad tyre, spokes, cleats round the rim."""
    c, ax = Vector(c), Vector(axis).normalized()
    b.tube("metal", [c - ax * width / 2, c + ax * width / 2], r, 20, tint, cap=False)
    b.tube("metal", [c + ax * width / 2, c - ax * width / 2], r * 0.9, 20, mul(tint, 0.6), cap=False)
    u = ax.orthogonal().normalized()
    v = ax.cross(u)
    for s in (-1, 1):
        b.ring("metal", c + ax * s * width * 0.48, ax, r, r * 0.12, 20, tint)
        for i in range(8):
            a = math.tau * i / 8
            b.beam("metal", c + ax * s * width * 0.2, c + ax * s * width * 0.42 + (u * math.cos(a) + v * math.sin(a)) * r * 0.92, 0.07, 0.07, RED)
    b.tube("metal", [c - ax * width * 0.6, c + ax * width * 0.6], r * 0.17, 10, BRASS)
    for i in range(lugs):
        a = math.tau * i / lugs
        d = u * math.cos(a) + v * math.sin(a)
        b.beam("metal", c + d * r - ax * width * 0.45, c + d * r + ax * width * 0.45, 0.07, 0.07, mul(tint, 0.8))


def turf(b, rx, ry, h, seed, tint=TURF, tufts=26, rings=7, sides=22, mat="leaf"):
    """Grass-grown mound at the local origin."""
    m = Mound(rx, ry, h, seed, 0.18, 2.0)
    m.skin(b, mat, tint, rings, sides, 0.1, True)
    for _ in range(tufts):
        p, _n = m.spot(b.rnd, 0.95)
        tuft(b, p.x, p.y, p.z - 0.05, 6, b.rnd.uniform(0.3, 0.6), (0.34, 0.46, 0.17))
    return m


def sandbags(b, a, c, rows=3, tint=(0.85, 0.74, 0.55)):
    """A wall of sandbags from a to c."""
    a, c = Vector(a), Vector(c)
    d = (c - a).normalized()
    n = max(2, round((c - a).length / 0.58))
    turn = math.degrees(math.atan2(d.y, d.x))
    for r in range(rows):
        for i in range(n - r % 2):
            p = a.lerp(c, (i + 0.5 + 0.5 * (r % 2)) / n)
            with b.at(p.x, p.y, p.z + r * 0.23, turn + b.rnd.uniform(-7, 7)):
                k = b.tone(tint, 0.14)
                b.tube("sack", [(-0.33, 0, 0.13), (-0.24, 0, 0.13), (0.24, 0, 0.13), (0.33, 0, 0.13)], [0.05, 0.145, 0.145, 0.05], 7, k)


def lantern_post(b, h=3.2, lean=0.0, kind="glass", tint=GREYWOOD, arm=0.7):
    """A pole with an arm toward -Y and a lantern on it."""
    top = Vector((lean, 0, h))
    b.tube("timber", [(0, 0, -0.7), (lean * 0.45, 0, h * 0.5), top], [0.13, 0.11, 0.09], 7, tint)
    b.beam("timber", top - UP * 0.25, top + Vector((0, -arm - 0.1, -0.12)), 0.09, 0.1, tint)
    b.beam("metal", top - UP * 0.85, top + Vector((0, -arm * 0.7, -0.2)), 0.04, 0.04, IRON)
    b.lamp(lean, -arm, h - 0.16, kind, 0.12, 0.19)


def skiff(b, ln=3.6, w=1.15, tint=GREYWOOD, water=False):
    """Flat-bottomed boat, long axis X, keel on z 0."""
    n = 8
    rows = []
    for i in range(n + 1):
        t = i / n * 2 - 1
        k = max(0.12, 1 - abs(t) ** 2.6)
        lift = 0.34 * abs(t) ** 3
        rows.append([(t * ln / 2, -w / 2 * k, 0.5 + lift), (t * ln / 2 * 0.94, -w / 2 * k * 0.68, lift * 0.8), (t * ln / 2 * 0.94, w / 2 * k * 0.68, lift * 0.8), (t * ln / 2, w / 2 * k, 0.5 + lift)])
    for p, q in zip(rows, rows[1:]):
        for i in range(3):
            two(b, "plank", [p[i], p[i + 1], q[i + 1], q[i]][::-1], b.tone(tint, 0.1), (1, 0, 0))
        for i in (0, 3):
            b.beam("timber", p[i], q[i], 0.07, 0.08, mul(tint, 0.85))
    for x in (-ln * 0.2, ln * 0.18):
        b.box("plank", (x - 0.13, -w * 0.42, 0.36), (x + 0.13, w * 0.42, 0.41), tint)


def logpile(b, x, y, z, ln, n, r=0.26, tint=WHITE):
    """Trunks stacked in a pyramid, lying along X, n in the bottom row."""
    for row in range(n):
        for i in range(n - row):
            k = r * b.rnd.uniform(0.86, 1.05)
            yy, zz = y + (i - (n - row - 1) / 2) * r * 2.02, z + r + row * r * 1.74
            j = b.rnd.uniform(-0.25, 0.25)
            b.tube("bark", [(x - ln / 2 + j, yy, zz), (x + ln / 2 + j, yy, zz)], k, 9, b.tone(tint, 0.12), cap_mat="logend")
