"""Holding structures other than the Mine: the Quarry and the Lumber Camp, three grades each.

Run headless:  blender -b --factory-startup --python tools/blender/build_holdings.py -- [name ...]
Same rules as build_buildings.py: the front faces -Y, grades are layers on one origin (grade n shows layers
1 to n), everything stands inside the 30 m disc of levelled ground (WorldData.PAD_FLAT).
"""
import math
import os
import sys
from mathutils import Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from building_kit import *  # noqa: E402,F403
from build_buildings import barrel, cart, condenser, crate, floodlight, ore_heap, rail_track, run  # noqa: E402

PALE = (0.95, 0.93, 0.9)


def belt(b, length, z0, z1, props=(0.4, 0.8), load=None):
    """Open conveyor from the local origin along +X, climbing from z0 to z1."""
    slope = (z1 - z0) / length
    r = 0.55
    for s in (-1, 1):
        b.girder((0, s * r, z0), (length, s * r, z1), 0.24, RED)
    b.face("metal", [(0, r, z0 + 0.12), (0, -r, z0 + 0.12), (length, -r, z1 + 0.12), (length, r, z1 + 0.12)], grey(0.17))
    b.face("metal", [(0, -r, z0 - 0.1), (0, r, z0 - 0.1), (length, r, z1 - 0.1), (length, -r, z1 - 0.1)], grey(0.12))
    for x in (0.0, length):
        z = z0 + slope * x
        b.tube("metal", [(x, -r - 0.12, z), (x, r + 0.12, z)], 0.2, 10, STEEL)
    for t in props:
        x = length * t
        z = z0 + slope * x
        for s in (-1, 1):
            b.beam("metal", (x, s * 1.25, FOOT), (x, s * r, z), 0.16, 0.16, RED)
        b.beam("metal", (x, -1.0, z * 0.4), (x, 1.0, z * 0.4), 0.1, 0.1, RED)
    if load:
        for i in range(int(length / 0.7)):
            x = 0.4 + i * 0.7
            s = b.rnd.uniform(0.12, 0.24)
            with b.at(x, b.rnd.uniform(-0.2, 0.2), z0 + slope * x + 0.14, b.rnd.uniform(0, 90)):
                b.box(load, (-s, -s, 0), (s, s, s * 1.3), PALE, spread=0.2)


def chain(b, top, bottom, size=0.04):
    b.beam("metal", top, bottom, size, size, grey(0.18))


def shelter(b, w, d, h, roof="corrugated"):
    """Open-sided timber shed centred on the local origin."""
    for x in (-w / 2, 0, w / 2):
        for y, z in ((-d / 2, h + 0.5), (d / 2, h)):
            b.box("timber", (x - 0.12, y - 0.12, FOOT), (x + 0.12, y + 0.12, z), skip="z")
            s = -1 if x > 0 else 1
            b.beam("timber", (x, y, z - 0.8), (x + s * 0.7, y, z - 0.05), 0.1, 0.12)
    b.box("timber", (-w / 2 - 0.2, -d / 2 - 0.1, h + 0.42), (w / 2 + 0.2, -d / 2 + 0.1, h + 0.62))
    b.box("timber", (-w / 2 - 0.2, d / 2 - 0.1, h - 0.08), (w / 2 + 0.2, d / 2 + 0.1, h + 0.12))
    k = 0.5 / d
    a, c = -d / 2 - 0.5, d / 2 + 0.5
    b.slope(roof, ((w / 2 + 0.4, c, h + 0.14 - k * 0.5), (-w / 2 - 0.4, c, h + 0.14 - k * 0.5)), ((w / 2 + 0.4, a, h + 0.64 + k * 0.5), (-w / 2 - 0.4, a, h + 0.64 + k * 0.5)), 0.06)


def hut(b, w, d, z0, h, front, mat="plank", roof="corrugated", rise=1.2, side=(), back=()):
    """Closed shed centred on the local origin, gable roof along X. front: list of ("door"|"gate"|"window", opening)."""
    b.box("stone", (-w / 2 - 0.12, -d / 2 - 0.12, FOOT), (w / 2 + 0.12, d / 2 + 0.12, z0), skip="z")
    with b.at(-w / 2, -d / 2):
        b.wall(mat, w, z0, h, [o for k, o in front if k != "open"] + [o for k, o in front if k == "open"], reveal=0.22)
        for k, o in front:
            if k == "window":
                b.window(o, max(2, round((o[1] - o[0]) / 0.5)), 3, lintel="girder")
            elif k != "open":
                b.door(o, leaves=2 if k == "gate" else 1, tint=(0.75, 0.68, 0.6))
    with b.at(w / 2, d / 2, turn=180):
        b.wall(mat, w, z0, h, back)
        for o in back:
            b.window(o, 2, 3)
    for turn, s in ((90, 1), (-90, -1)):
        with b.at(s * w / 2, -s * d / 2, turn=turn):
            b.wall(mat, d, z0, h, side)
            for o in side:
                b.window(o, max(2, round((o[1] - o[0]) / 0.5)), 3)
        b.gable(mat, -d / 2, d / 2, h, h + rise, s * w / 2, s)
    if mat == "plank":
        for x in (-w / 2, w / 2):
            for y in (-d / 2, d / 2):
                b.box("timber", (x - 0.12, y - 0.12, z0), (x + 0.12, y + 0.12, h))
    b.roof(roof, -w / 2, w / 2, -d / 2, d / 2, h, h + rise, over=0.4, thick=0.1)


def flue(b, x, y, z0, z1, r=0.28, guys=()):
    """Riveted steel stack with a cowl; guys: ground points its stays run to."""
    b.cyl("plate", x, y, z0, z1, r, sides=12)
    for z in (z0 + 0.3, (z0 + z1) / 2, z1 - 0.4):
        b.cyl("metal", x, y, z, z + 0.12, r + 0.05, sides=12, tint=IRON)
    b.cyl("metal", x, y, z1 + 0.25, z1 + 0.65, r * 1.9, 0.05, 12, IRON)
    b.cyl("metal", x, y, z1 - 0.05, z1 + 0.3, 0.06, sides=5, tint=IRON)
    for g in guys:
        chain(b, (x, y, z1 - 0.4), g, 0.03)


# ---------------------------------------------------------------- the Quarry

QY = 1.0            # middle of the pit


def cut_block(b, x, y, z, w, d, h, turn=0.0):
    with b.at(x, y, z, turn):
        b.box("cutstone", (-w / 2, -d / 2, 0), (w / 2, d / 2, h), PALE, spread=0.07)


def quarry_1():
    """Grade 1: a stepped stone face, a timber derrick and a mason's shelter."""
    b = Build("quarry_1", 21)
    # Benches in a horseshoe, open to the front; each corner of a bench juts in or out like cut work.
    n, high = 22, 3.0
    angles = [math.radians(4 + 172 * i / n) for i in range(n + 1)]

    def lift(a):
        return min(1.0, math.sin(a) * 2.6) ** 0.8

    def radius(k, i):
        return 11.0 + 3.1 * k + (b0.random() - 0.5) * 1.3
    b0 = random.Random(5)
    rs = [[radius(k, i) for i in range(n)] for k in range(3)]
    back = [max(rs[2][max(i - 1, 0)], rs[2][min(i, n - 1)]) + 3.2 for i in range(n + 1)]

    def p(r, a, z):
        return Vector((math.cos(a) * r, QY + math.sin(a) * r, z))
    for k in range(3):
        for i in range(n):
            a0, a1 = angles[i], angles[i + 1]
            r = rs[k][i]
            la, lb = lift(a0), lift(a1)
            zl0, zl1 = (high * k * la - (FOOT * -1 if k == 0 else 0), high * k * lb - (FOOT * -1 if k == 0 else 0))
            zh0, zh1 = high * (k + 1) * la, high * (k + 1) * lb
            t = b.tone(PALE, 0.08)
            b.face("cutstone", [p(r, a1, zl1), p(r, a0, zl0), p(r, a0, zh0), p(r, a1, zh1)], t)
            out, out1 = (rs[k + 1][i],) * 2 if k < 2 else (back[i], back[i + 1])
            b.face("cutstone" if k < 2 else "rock", [p(r, a1, zh1), p(r, a0, zh0), p(out, a0, zh0), p(out1, a1, zh1)], b.tone(grey(0.9) if k < 2 else (0.78, 0.8, 0.6), 0.08))
            # Side of a bench that juts past its neighbour.
            if i:
                q = rs[k][i - 1]
                if abs(q - r) > 0.05:
                    f = [p(q, a0, zl0), p(r, a0, zl0), p(r, a0, zh0), p(q, a0, zh0)]
                    b.face("cutstone", f[::-1], t)
    # Turf and rubble slope down the outside.
    rim = []
    for i, a in enumerate(angles):
        r = back[i]
        h = 9.0 * lift(a) + noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, 1))) * 1.4 * lift(a)
        rim.append([p(r - 0.05, a, 9.0 * lift(a)), p(r + 1.5, a, h * 0.75), p(r + 4.2, a, h * 0.2 - 0.3), p(r + 5.0, a, -1.2)])
    for i in range(n):
        for j in range(3):
            u, v = rim[i], rim[i + 1]
            for t in ((v[j], u[j], u[j + 1]), (v[j], u[j + 1], v[j + 1])):
                b.face("rock", t, b.tone((0.8, 0.8, 0.62) if j == 0 else (0.95, 0.9, 0.84), 0.12))
    # Blocks left on the benches and fallen rubble.
    for a, k, s in ((38, 0, 1.3), (70, 1, 1.5), (104, 0, 1.6), (128, 1, 1.2), (150, 0, 1.4), (88, 1, 1.1)):
        a = math.radians(a)
        i = min(range(n), key=lambda j: abs((angles[j] + angles[j + 1]) / 2 - a))
        c = p(rs[k][i] + 1.4, a, high * (k + 1) * min(lift(angles[i]), lift(angles[i + 1])) - 0.05)
        cut_block(b, c.x, c.y, c.z, s, s * 0.8, s * 0.7, math.degrees(a) + b.rnd.uniform(-12, 12))
    for _ in range(46):
        a = math.radians(b.rnd.uniform(15, 165))
        c = p(b.rnd.uniform(8.6, 10.2), a, 0)
        s = b.rnd.uniform(0.12, 0.45)
        with b.at(c.x, c.y, -0.05, b.rnd.uniform(0, 90), b.rnd.uniform(-25, 25)):
            b.box("cutstone", (-s, -s * 0.8, -0.1), (s, s * 0.8, s * 1.1), PALE, spread=0.2)
    b.ladder((-3.0, QY + 10.0, 0.0), (-3.0, QY + 10.9, 3.6))
    b.ladder((4.5, QY + 12.6, 3.0), (4.5, QY + 13.6, 6.7))
    # Derrick: mast, boom, stays, a block in the air.
    mx, my = -4.6, 2.2
    b.box("stone", (mx - 0.9, my - 0.9, FOOT), (mx + 0.9, my + 0.9, 0.3), skip="z")
    b.beam("timber", (mx, my, 0.2), (mx, my, 9.4), 0.42)
    tip = Vector((mx + 6.0, my + 1.9, 8.1))
    b.beam("timber", (mx + 0.2, my + 0.05, 1.3), tip, 0.32)
    for z in (0.9, 5.0, 9.0):
        b.box("metal", (mx - 0.25, my - 0.25, z), (mx + 0.25, my + 0.25, z + 0.16), IRON)
    chain(b, (mx, my, 9.3), tip)
    chain(b, (mx, my, 9.0), tip - Vector((0.8, 0.25, 0.9)))
    for g in ((mx - 7.5, my - 5.5, 0.1), (mx + 3.0, my - 8.0, 0.1), (mx - 5.0, my + 5.5, 0.1)):
        chain(b, (mx, my, 9.3), g, 0.035)
        b.box("cutstone", (g[0] - 0.4, g[1] - 0.4, -0.4), (g[0] + 0.4, g[1] + 0.4, 0.35), PALE)
    b.tube("metal", [tip + Vector((0, -0.12, -0.2)), tip + Vector((0, 0.12, -0.2))], 0.26, 10, BRASS)
    b.beam("metal", tip - UP * 0.3, (tip.x, tip.y, 4.1), 0.045, 0.045, grey(0.15))
    for sx in (-1, 1):
        for sy in (-1, 1):
            chain(b, (tip.x, tip.y, 4.1), (tip.x + sx * 0.7, tip.y + sy * 0.5, 3.1))
    cut_block(b, tip.x, tip.y, 2.1, 1.7, 1.2, 1.0)
    for s in (-1, 1):       # winch at the foot
        b.beam("timber", (mx + s * 0.6, my - 1.5, 0), (mx + s * 0.6, my - 1.5, 1.15), 0.16)
        b.ring("metal", (mx + s * 0.78, my - 1.5, 1.05), (1, 0, 0), 0.42, 0.06, 12, IRON)
    b.tube("timber", [(mx - 0.55, my - 1.5, 1.05), (mx + 0.55, my - 1.5, 1.05)], 0.2, 8)
    # Track out of the pit, a flat wagon with a block on it.
    rail_track(b, 2.2, 7.0, -23.0)
    for y, load in ((-4.0, True), (-17.5, False)):
        with b.at(2.2, y, 0.21):
            for sy in (-0.75, 0.75):
                for sx in (-0.45, 0.45):
                    b.tube("metal", [(sx - 0.05, sy, 0.19), (sx + 0.05, sy, 0.19)], 0.2, 10, IRON)
            b.box("timber", (-0.75, -1.35, 0.32), (0.75, 1.35, 0.5))
            for e in (-1.3, 1.3):
                b.box("metal", (-0.78, e - 0.06, 0.28), (0.78, e + 0.06, 0.54), IRON)
            if load:
                b.box("cutstone", (-0.6, -1.0, 0.5), (0.6, 0.9, 1.4), PALE)
    # Finished blocks waiting between the track and the yard.
    for i in range(3):
        for j in range(2):
            for k in range(2 if (i, j) != (2, 0) else 1):
                cut_block(b, -2.0 - j * 1.75, -6.5 - i * 1.35, k * 0.92, 1.6, 1.15, 0.9, b.rnd.uniform(-3, 3))
    # Mason's shelter.
    with b.at(-9.5, -19.0, 0, 6):
        shelter(b, 5.4, 3.6, 2.6)
        b.box("timber", (-1.6, -0.6, 0), (1.6, 0.6, 0.55), skip="z")
        b.box("cutstone", (-1.3, -0.45, 0.55), (0.1, 0.45, 1.15), PALE)
        b.tube("cutstone", [(0.95, 0, 0.55), (0.95, 0, 1.5)], 0.33, 10, PALE)
        b.lamp(0, -1.7, 3.0, "glass", 0.25)
        crate(b, -2.0, 1.0, 0.4, 10)
        barrel(b, 2.0, 1.1)
        for x in (1.5, 1.75, 2.0):
            b.beam("timber", (x, 1.9, 0), (x + 0.1, 1.75, 1.5), 0.05)
    return b


def quarry_2():
    """Grade 2: a travelling gantry crane over the stacks and a steam saw house."""
    b = Build("quarry_2", 22)
    x0, x1, h, gy = -6.4, 4.8, 7.0, -8.2
    for x in (x0, x1):
        b.box("stone", (x - 0.45, -16.5, FOOT), (x + 0.45, 0.0, 0.14), skip="z")
        b.box("metal", (x - 0.05, -16.4, 0.14), (x + 0.05, -0.1, 0.27), STEEL, skip="z")
        for s in (-1, 1):
            b.girder((x, gy + s * 1.9, 0.75), (x, gy + s * 0.55, h), 0.3, RED)
            b.box("metal", (x - 0.2, gy + s * 1.9 - 0.45, 0.42), (x + 0.2, gy + s * 1.9 + 0.45, 0.8), IRON)
            b.tube("metal", [(x - 0.1, gy + s * 1.9, 0.5), (x + 0.1, gy + s * 1.9, 0.5)], 0.25, 12, STEEL)
        b.beam("metal", (x, gy - 1.9, 0.75), (x, gy + 1.9, 0.75), 0.18, 0.2, RED)
        b.beam("metal", (x, gy - 1.3, 3.6), (x, gy + 1.3, 3.6), 0.14, 0.16, RED)
        b.beam("metal", (x, gy - 1.85, 0.8), (x, gy + 1.25, 3.6), 0.07, 0.07, IRON)
        b.beam("metal", (x, gy + 1.85, 0.8), (x, gy - 1.25, 3.6), 0.07, 0.07, IRON)
    for s in (-1, 1):
        y = gy + s * 0.55
        b.girder((x0 - 0.8, y, h + 0.15), (x1 + 0.8, y, h + 0.15), 0.3, RED)
        b.beam("metal", (x0 - 0.8, y, h + 1.15), (x1 + 0.8, y, h + 1.15), 0.14, 0.14, RED)
        n = 8
        for i in range(n):
            xa, xb = (x0 - 0.8 + (x1 - x0 + 1.6) * q / n for q in (i, i + 1))
            za, zb = (h + 0.3, h + 1.15) if i % 2 else (h + 1.15, h + 0.3)
            b.beam("metal", (xa, y, za), (xb, y, zb), 0.09, 0.09, RED)
    tx = -2.9
    b.box("plate", (tx - 0.75, gy - 0.8, h + 0.32), (tx + 0.75, gy + 0.8, h + 1.0))
    b.tube("metal", [(tx, gy - 0.65, h + 1.15), (tx, gy + 0.65, h + 1.15)], 0.32, 12, BRASS)
    for s in (-0.25, 0.25):
        b.beam("metal", (tx + s, gy, h + 0.3), (tx + s, gy, 4.2), 0.045, 0.045, grey(0.15))
    b.box("metal", (tx - 0.35, gy - 0.14, 3.8), (tx + 0.35, gy + 0.14, 4.25), RED)
    for sx in (-1, 1):
        chain(b, (tx, gy, 3.85), (tx + sx * 0.75, gy, 3.05))
    cut_block(b, tx, gy, 2.15, 1.7, 1.1, 0.9)
    b.ladder((x1 + 0.35, gy, 0.8), (x1 + 0.35, gy, h))
    # Saw house: brick, tall doors, the blade working outside under a canopy.
    with b.at(14.0, -13.5, 0, 0):
        w, d = 9.0, 7.0
        hut(b, w, d, 0.4, 4.4, [("gate", (0.8, 3.6, 0.4, 3.5)), ("window", (5.0, 8.0, 1.3, 3.3))], "brick", "slate", 2.0,
            side=[(1.0, 2.6, 1.3, 3.2), (4.4, 6.0, 1.3, 3.2)], back=[(1.5, 2.8, 1.4, 3.0), (6.2, 7.5, 1.4, 3.0)])
        b.box("stone", (-w / 2 + 0.6, -d / 2 - 0.95, FOOT), (-w / 2 + 3.8, -d / 2 - 0.12, 0.25), skip="z")
        b.bracket_lamp(-w / 2 + 4.3, -d / 2, 3.4, 0.5)
        b.gauge(-w / 2 + 4.3, -d / 2, 1.9, 0.2)
        flue(b, 3.0, 1.6, 4.4, 10.5, 0.36, [(3.0 - 4.4, 3.4, 4.45), (4.4, -3.4, 4.45)])
        # Frame saw on the left wall: bed, blades, flywheel.
        sx = -w / 2 - 2.0
        b.box("stone", (sx - 1.5, -1.9, FOOT), (sx + 1.5, 1.9, 0.25), skip="z")
        b.box("cutstone", (sx - 0.9, -1.3, 0.45), (sx + 0.9, 1.3, 1.65), PALE)
        b.box("timber", (sx - 1.1, -1.5, 0.25), (sx + 1.1, 1.5, 0.45))
        for ex in (-1.25, 1.25):
            for y in (-1.65, 1.65):
                b.beam("metal", (sx + ex, y, 0.25), (sx + ex, y, 3.0), 0.16, 0.16, RED)
            b.beam("metal", (sx + ex, -1.65, 3.0), (sx + ex, 1.65, 3.0), 0.16, 0.2, RED)
        for y in (-1.65, 1.65):
            b.beam("metal", (sx - 1.25, y, 3.0), (sx + 1.25, y, 3.0), 0.16, 0.2, RED)
        for i in range(5):
            x = sx - 0.6 + i * 0.3
            b.box("metal", (x - 0.012, -1.7, 1.3), (x + 0.012, 1.7, 1.75), STEEL)
        for y in (-1.7, 1.7):
            b.beam("metal", (sx - 0.8, y, 1.75), (sx + 0.8, y, 1.75), 0.12, 0.12, IRON)
            for s in (-0.7, 0.7):
                b.beam("metal", (sx + s, y, 1.75), (sx + s, y, 3.0), 0.05, 0.05, IRON)
        fc = Vector((sx + 1.62, 0.6, 1.9))
        b.ring("metal", fc, (1, 0, 0), 1.05, 0.15, 18, IRON)
        for i in range(3):
            v = Vector((0, math.cos(math.pi * i / 3), math.sin(math.pi * i / 3)))
            b.beam("metal", fc - v * 0.95, fc + v * 0.95, 0.07, 0.07, IRON)
        b.tube("metal", [fc - Vector((0.25, 0, 0)), fc + Vector((0.4, 0, 0))], 0.11, 8, BRASS)
        b.tube("metal", [(w / 2 - 0.4, d / 2, 2.6), (w / 2 - 0.4, d / 2 + 0.4, 2.6), (w / 2 - 0.4, d / 2 + 0.4, 5.0), (w / 2 - 0.4, d / 2 - 0.2, 5.4)], 0.1, 8, COPPER)
        # Sawn slabs leaning by the door.
        for i in range(5):
            with b.at(2.0 + i * 0.16, -d / 2 - 0.95, 0, 0, -8):
                b.box("cutstone", (-0.05, -0.6, 0), (0.05, 0.6, 1.5), PALE, spread=0.05)
    return b


def quarry_3():
    """Grade 3: a stone crusher with a conveyor and gravel heap, a rock drill on the bench, floodlights."""
    b = Build("quarry_3", 23)
    cx, cy = -15.5, -6.0
    b.box("stone", (cx - 2.4, cy - 2.4, FOOT), (cx + 2.4, cy + 2.4, 0.4), skip="z")
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.girder((cx + sx * 1.9, cy + sy * 1.9, 0.3), (cx + sx * 1.9, cy + sy * 1.9, 5.2), 0.32, RED)
    for z in (2.9, 5.1):
        for s in (-1, 1):
            b.beam("metal", (cx - 1.9, cy + s * 1.9, z), (cx + 1.9, cy + s * 1.9, z), 0.2, 0.24, RED)
            b.beam("metal", (cx + s * 1.9, cy - 1.9, z), (cx + s * 1.9, cy + 1.9, z), 0.2, 0.24, RED)
    b.box("plate", (cx - 1.4, cy - 1.4, 2.4), (cx + 1.4, cy + 1.4, 4.6))
    b.box("metal", (cx - 1.5, cy - 1.5, 4.5), (cx + 1.5, cy + 1.5, 4.7), IRON)
    lo, hi = 1.4, 2.5
    c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for i in range(4):
        p, q = c[i], c[(i + 1) % 4]
        f = [(cx + p[0] * lo, cy + p[1] * lo, 4.7), (cx + q[0] * lo, cy + q[1] * lo, 4.7), (cx + q[0] * hi, cy + q[1] * hi, 6.6), (cx + p[0] * hi, cy + p[1] * hi, 6.6)]
        b.face("plate", f)
        b.face("plate", f[::-1], grey(0.4))
        b.beam("metal", f[2], f[3], 0.16, 0.16, IRON)
        b.face("cutstone", [(cx + p[0] * 2.2, cy + p[1] * 2.2, 6.1), (cx + q[0] * 2.2, cy + q[1] * 2.2, 6.1), (cx, cy, 6.9)], PALE)
    for i in range(12):
        s = b.rnd.uniform(0.2, 0.4)
        with b.at(cx + b.rnd.uniform(-1.4, 1.4), cy + b.rnd.uniform(-1.4, 1.4), 6.3, b.rnd.uniform(0, 90), 25):
            b.box("cutstone", (-s, -s, -s), (s, s, s), PALE, spread=0.15)
    for s in (-1, 1):       # flywheels and the drive
        w = Vector((cx + s * 1.62, cy, 3.5))
        b.ring("metal", w, (1, 0, 0), 1.1, 0.18, 18, IRON)
        for i in range(3):
            v = Vector((0, math.cos(math.pi * i / 3), math.sin(math.pi * i / 3)))
            b.beam("metal", w - v, w + v, 0.08, 0.08, IRON)
        b.tube("metal", [w - Vector((0.2, 0, 0)), w + Vector((0.2, 0, 0))], 0.15, 8, BRASS)
    b.gauge(cx + 0.5, cy - 1.4, 3.9, 0.2)
    b.ladder((cx - 0.7, cy + 2.15, 0.4), (cx - 0.7, cy + 2.15, 5.6))
    b.tube("metal", [(cx + 1.4, cy + 1.0, 3.0), (cx + 2.6, cy + 1.0, 3.0), (cx + 2.6, cy + 1.0, 0.8)], 0.12, 8, COPPER)
    b.cyl("plate", cx + 2.6, cy + 1.0, 0.0, 1.9, 0.62, sides=12)
    b.cyl("metal", cx + 2.6, cy + 1.0, 1.9, 2.2, 0.62, 0.2, 12, COPPER)
    b.flanges((cx + 2.6, cy + 1.0, 2.2), (cx + 2.6, cy + 1.0, 2.9), 0.12, 1)
    # Conveyor to the gravel heap.
    turn = -112
    with b.at(cx - 0.5, cy - 2.2, 0, turn):
        belt(b, 10.5, 1.3, 6.2, load="cutstone")
    ex, ey = cx - 0.5 + 10.9 * math.cos(math.radians(turn)), cy - 2.2 + 10.9 * math.sin(math.radians(turn))
    ore_heap(b, ex, ey, 3.6, 3.7, 6, (1.0, 0.95, 0.86))
    for _ in range(90):     # loose stone all over it
        t, a, s = b.rnd.random() ** 0.7, b.rnd.uniform(0, math.tau), b.rnd.uniform(0.1, 0.3)
        with b.at(ex + math.cos(a) * 3.6 * t, ey + math.sin(a) * 3.6 * t, 4.0 * (1 - t) ** 0.85 - 0.35, b.rnd.uniform(0, 90), b.rnd.uniform(-40, 40)):
            b.box("cutstone", (-s, -s * 0.8, 0), (s, s * 0.8, s * 1.3), PALE, spread=0.25)
    # Hillside loader: ramp of the pit's rock down to the crusher.
    b.box("timber", (cx - 1.2, cy + 2.4, 5.9), (cx + 1.2, cy + 5.2, 6.1))
    for x in (cx - 1.0, cx + 1.0):
        b.box("timber", (x - 0.14, cy + 4.9, FOOT), (x + 0.14, cy + 5.18, 5.9), skip="z")
        b.beam("timber", (x, cy + 5.0, 3.0), (x, cy + 2.5, 5.8), 0.16)
    b.rail_guard([(cx - 1.15, cy + 2.5, 6.1), (cx - 1.15, cy + 5.1, 6.1), (cx + 1.15, cy + 5.1, 6.1), (cx + 1.15, cy + 2.5, 6.1)])
    b.ladder((cx + 0.6, cy + 5.4, 0.0), (cx + 0.6, cy + 5.25, 6.3))
    # Rock drill on the first bench, steam hose down to the boiler.
    with b.at(7.2, QY + 10.6, 3.0, -28):
        for s in (-1, 1):
            b.beam("metal", (s * 0.8, -0.6, 0), (0, 0, 2.3), 0.12, 0.12, RED)
        b.beam("metal", (0, 1.0, 0), (0, 0, 2.3), 0.12, 0.12, RED)
        b.tube("metal", [(0, 0.25, 0.9), (0, 0.25, 3.1)], 0.2, 10, BRASS)
        b.tube("metal", [(0, 0.25, -0.1), (0, 0.25, 0.9)], 0.06, 6, STEEL)
        b.tube("metal", [(0.15, 0.25, 2.8), (0.9, 0.0, 2.5), (1.4, -0.6, 0.2)], 0.06, 6, COPPER)
    floodlight(b, 8.2, -5.2, 9.0, 0 - 40)
    floodlight(b, -8.8, -13.5, 9.0, 30)
    condenser(b, 20.6, -11.2)
    b.tube("metal", [(20.6, -11.2, 3.0), (20.6, -11.2, 3.35), (18.6, -11.2, 3.35)], 0.09, 8, COPPER)
    cart(b, 2.2, -11.5)
    return b


# ---------------------------------------------------------------- the Lumber Camp

def log(b, x, y, z, length, r, turn=0.0):
    """A felled log lying along local X."""
    with b.at(x, y, z, turn):
        k = b.rnd.uniform(0.88, 1.0)
        b.tube("bark", [(-length / 2, 0, 0), (length / 2, 0, 0)], [r, r * k], 9, b.tone(WHITE, 0.15), cap_mat="logend")


def log_deck(b, x, y, length, rows, r=0.42, turn=0.0):
    """Logs piled on two skids, held by stakes; rows: logs per layer, bottom first."""
    with b.at(x, y, 0, turn):
        w = rows[0] * r * 2.05
        for s in (-1, 1):
            b.box("timber", (s * length * 0.3 - 0.14, -w / 2 - 0.5, -0.5), (s * length * 0.3 + 0.14, w / 2 + 0.5, 0.2))
            for e in (-1, 1):
                b.beam("timber", (s * length * 0.3, e * (w / 2 + 0.2), -0.5), (s * length * 0.3, e * (w / 2 + 0.35), r * 2.6), 0.16)
        for k, n in enumerate(rows):
            for i in range(n):
                log(b, b.rnd.uniform(-0.25, 0.25), (i - (n - 1) / 2) * r * 2.05, 0.2 + r + k * r * 1.76, length + b.rnd.uniform(-0.5, 0.4), r * b.rnd.uniform(0.9, 1.0))


def board_stack(b, x, y, turn=0.0, layers=6, length=4.0, width=1.5):
    """Sawn boards drying, laths between the layers."""
    with b.at(x, y, 0, turn):
        for s in (-0.38, 0, 0.38):
            b.box("timber", (s * length - 0.1, -width / 2 - 0.05, -0.3), (s * length + 0.1, width / 2 + 0.05, 0.18), skip="z")
        for k in range(layers):
            z = 0.18 + k * 0.24
            j = b.rnd.uniform(-0.08, 0.08)
            b.box("lumber", (-length / 2 + j, -width / 2, z), (length / 2 + j, width / 2, z + 0.17), along=(1, 0, 0), spread=0.12)
            for s in (-0.38, 0, 0.38):
                b.box("timber", (s * length - 0.04, -width / 2, z + 0.17), (s * length + 0.04, width / 2, z + 0.24), skip="zZ")


def stump(b, x, y, r=0.42, h=0.55):
    a = b.rnd.uniform(0, 6)
    b.tube("bark", [(x, y, -0.5), (x, y, 0.1), (x, y, h)], [r * 1.5, r * 1.12, r], 9, b.tone(WHITE, 0.15), cap_mat="logend")
    for i in range(4):
        q = a + math.tau * i / 4
        b.beam("bark", (x + math.cos(q) * r * 0.8, y + math.sin(q) * r * 0.8, 0.12), (x + math.cos(q) * r * 2.3, y + math.sin(q) * r * 2.3, -0.15), 0.2, 0.2)


def lumber_1():
    """Grade 1: log piles, a hoist, a sawing shed and the crew's cabin."""
    b = Build("lumber_1", 31)
    log_deck(b, -14.5, 0.0, 7.5, [6, 5, 4, 3])
    log_deck(b, -14.5, 7.6, 7.0, [5, 4, 3])
    for x, y, t in ((-6.8, -6.6, 24), (-5.6, -5.4, 14), (-13.0, -6.2, 5)):
        log(b, x, y, 0.38, 6.0, 0.4, t)
    for x, y in ((-20, 14), (-12.5, 17.5), (-5, 20), (3.5, 24), (14, 22), (20, 16.5), (24, 7), (-24, 6), (-23, -6), (9.5, 19.5), (-16, 21.5)):
        stump(b, x + b.rnd.uniform(-1, 1), y + b.rnd.uniform(-1, 1), b.rnd.uniform(0.32, 0.55), b.rnd.uniform(0.35, 0.8))
    # Shear-leg hoist over the nearer pile's end.
    top = Vector((-9.0, 0.4, 7.4))
    for s in (-1, 1):
        b.beam("timber", (top.x + 0.6, top.y + s * 2.7, FOOT * 0.2), top + Vector((0, s * 0.15, 0.25)), 0.3)
    b.beam("timber", (top.x + 0.42, top.y - 1.85, 2.3), (top.x + 0.42, top.y + 1.85, 2.3), 0.2)
    b.box("metal", (top.x - 0.22, top.y - 0.4, top.z - 0.25), (top.x + 0.22, top.y + 0.4, top.z), IRON)
    chain(b, top, (top.x + 9.0, top.y - 1.0, 0.0), 0.04)
    b.beam("metal", top - UP * 0.2, (top.x, top.y, 3.4), 0.045, 0.045, grey(0.15))
    for s in (-1, 1):
        chain(b, (top.x, top.y, 3.4), (top.x, top.y + s * 1.6, 2.75))
    log(b, top.x, top.y, 2.35, 5.5, 0.4, 90)
    # Sawing shed: a log on trestles, half cut into boards.
    with b.at(0.5, -17.5, 0, -4):
        shelter(b, 8.0, 4.6, 3.0, "plank")
        for x in (-2.0, 2.0):
            for s in (-1, 1):
                b.beam("timber", (x, s * 0.75, 0), (x, -s * 0.25, 1.15), 0.14)
            b.box("timber", (x - 0.09, -0.6, 0.72), (x + 0.09, 0.6, 0.86))
        log(b, 0, 0, 1.22, 5.4, 0.36)
        b.box("metal", (0.4, -0.02, 0.5), (0.72, 0.02, 2.3), STEEL)
        for z in (0.5, 2.3):
            b.box("timber", (0.34, -0.35, z - 0.05), (0.78, 0.35, z + 0.05))
        b.lamp(0, -2.3, 3.45, "glass", 0.25)
        for i in range(4):
            with b.at(3.2 + i * 0.12, 1.9, 0, 0, 10):
                b.box("lumber", (-0.04, -0.14, 0), (0.04, 0.14, 2.7))
        b.cyl("lumber", -0.2, 0.2, -0.1, 0.22, 1.1, 0.1, 9, (1.0, 0.9, 0.75))
    board_stack(b, 8.5, -20.5, 4)
    board_stack(b, 8.5, -17.8, -2, 8)
    board_stack(b, 13.6, -19.4, 88, 5)
    # Chopping block with an axe in it, split wood by the cabin.
    stump(b, -7.6, -14.6, 0.4, 0.6)
    b.beam("timber", (-7.5, -14.6, 0.68), (-6.9, -14.9, 1.25), 0.05)
    b.box("metal", (-7.62, -14.68, 0.5), (-7.4, -14.6, 0.75), STEEL)
    # Cabin.
    with b.at(-14.5, -15.5, 0, 12):
        w, d = 6.4, 4.6
        hut(b, w, d, 0.4, 2.9, [("door", (0.8, 1.9, 0.4, 2.5)), ("window", (3.3, 5.0, 1.2, 2.35))], "plank", "slate", 1.7, side=[(1.6, 3.0, 1.2, 2.35)])
        b.box("stone", (-w / 2 + 0.55, -d / 2 - 0.6, FOOT), (-w / 2 + 2.15, -d / 2 - 0.12, 0.22), skip="z")
        b.bracket_lamp(-w / 2 + 2.4, -d / 2, 2.55, 0.4)
        cx = w / 2 + 0.45
        b.box("stone", (cx - 0.45, 0.2, FOOT), (cx + 0.45, 1.5, 2.6), skip="z")
        b.box("stone", (cx - 0.35, 0.45, 2.6), (cx + 0.35, 1.25, 5.3))
        b.cyl("metal", cx, 0.85, 5.3, 5.9, 0.17, sides=8, tint=IRON)
        for k, n in enumerate((8, 7, 8, 7)):
            for i in range(n):
                b.tube("bark", [(-w / 2 - 0.75, -1.3 + i * 0.3 + (k % 2) * 0.15, 0.14 + k * 0.25), (-w / 2 - 0.15, -1.3 + i * 0.3 + (k % 2) * 0.15, 0.14 + k * 0.25)], 0.14, 6, b.tone(WHITE, 0.2), cap_mat="logend")
    return b


def lumber_2():
    """Grade 2: a steam sawmill fed by a log ramp."""
    b = Build("lumber_2", 32)
    mx, my, w, d, z0, h = 6.0, 4.0, 17.0, 8.5, 0.35, 5.0
    b.box("stone", (mx - w / 2 - 0.12, my - d / 2 - 0.12, FOOT), (mx + w / 2 + 0.12, my + d / 2 + 0.12, z0), skip="z")
    x0, y0 = mx - w / 2, my - d / 2
    # Front: three open bays on girders; brick piers between.
    bays = [(0.9, 5.5, z0, 4.0), (6.2, 10.8, z0, 4.0), (11.5, 16.1, z0, 4.0)]
    with b.at(x0, y0):
        b.wall("brick", w, z0, h, bays, reveal=0.35)
        for a, c, _, t in bays:
            b.box("metal", (a - 0.3, -0.08, t), (c + 0.3, 0.02, t + 0.3), RED, skip="Y")
            b.box("metal", (a - 0.3, -0.16, t), (c + 0.3, -0.08, t + 0.05), RED, skip="Y")
            b.box("metal", (a - 0.3, -0.16, t + 0.25), (c + 0.3, -0.08, t + 0.3), RED, skip="Y")
            b.lamp((a + c) / 2, 0.8, 4.3, "glass", 0.5)
    b.face("plank", [(x0, y0, z0 + 0.01), (x0 + w, y0, z0 + 0.01), (x0 + w, y0 + d, z0 + 0.01), (x0, y0 + d, z0 + 0.01)], grey(0.75), (1, 0, 0))
    for y, s in ((my + d / 2 - 0.35, 1),):
        b.face("brick", [(x0, y, z0), (x0 + w, y, z0), (x0 + w, y, h), (x0, y, h)], grey(0.55))
    for x, s in ((x0 + 0.35, 1), (x0 + w - 0.35, -1)):
        f = [(x, y0, z0), (x, y0, h), (x, y0 + d, h), (x, y0 + d, z0)]
        b.face("brick", f[::-1] if s < 0 else f, grey(0.55))
        b.face("brick", f if s < 0 else f[::-1], grey(0.55))
    with b.at(x0 + w, y0 + d, turn=180):
        o = [(x, x + 1.5, 1.6, 3.6) for x in (1.4, 5.3, 10.2, 14.1)]
        b.wall("brick", w, z0, h, o)
        for q in o:
            b.window(q, 3, 4, lintel="girder")
    for turn, s in ((90, 1), (-90, -1)):
        with b.at(mx + s * w / 2, my - s * d / 2, turn=turn):
            o = [(1.2, 2.8, 1.6, 3.6), (5.7, 7.3, 1.6, 3.6)] if s > 0 else [(2.9, 5.6, 1.7, 4.2)]
            b.wall("brick", d, z0, h, o)
            if s > 0:
                for q in o:
                    b.window(q, 3, 4, lintel="girder")
            else:
                b.box("metal", (2.6, -0.12, 4.2), (5.9, 0.02, 4.45), RED, skip="Y")
                b.face("metal", [(2.9, 0.2, 1.7), (5.6, 0.2, 1.7), (5.6, 0.2, 4.2), (2.9, 0.2, 4.2)], grey(0.06))
        b.gable("plank", my - d / 2, my + d / 2, h, h + 2.6, mx + s * w / 2, s)
    b.roof("corrugated", x0, x0 + w, my - d / 2, my + d / 2, h, h + 2.6, over=0.5, thick=0.09)
    for x in (x0 + 5.85, x0 + 11.15):
        b.box("timber", (x - 0.15, y0 + 0.4, z0), (x + 0.15, y0 + 0.7, h))
        b.beam("timber", (x, y0 + 0.4, h - 0.1), (x, y0 + d - 0.4, h - 0.1), 0.24)
    # Louvred vents along the ridge.
    for x in (mx - 4.5, mx + 4.5):
        b.box("plate", (x - 1.0, my - 0.6, h + 2.1), (x + 1.0, my + 0.6, h + 3.4))
        b.roof("corrugated", x - 1.0, x + 1.0, my - 0.6, my + 0.6, h + 3.4, h + 3.85, over=0.2, thick=0.05, ends="metal")
    # Inside: carriage with a log, the great blade, rollers with boards.
    yy = y0 + 2.4
    for s in (-0.45, 0.45):
        b.box("metal", (x0 + 0.8, yy + s - 0.04, z0), (x0 + 12.5, yy + s + 0.04, z0 + 0.12), STEEL)
    b.box("timber", (x0 + 1.2, yy - 0.65, z0 + 0.3), (x0 + 6.4, yy + 0.65, z0 + 0.52))
    for x in (x0 + 1.8, x0 + 5.8):
        b.tube("metal", [(x, yy - 0.6, z0 + 0.27), (x, yy + 0.6, z0 + 0.27)], 0.17, 8, IRON)
        b.box("metal", (x - 0.1, yy + 0.35, z0 + 0.5), (x + 0.1, yy + 0.55, z0 + 1.5), RED)
    log(b, x0 + 3.8, yy, z0 + 0.98, 5.2, 0.44)
    sx = x0 + 7.6
    blade = Vector((sx, yy - 0.15, z0 + 1.0))
    n = 48
    rim = [blade + Vector((math.cos(math.tau * i / n), 0, math.sin(math.tau * i / n))) * (1.25 if i % 2 else 1.16) for i in range(n)]
    b.face("metal", rim, (0.42, 0.45, 0.5))
    b.face("metal", rim[::-1], (0.42, 0.45, 0.5))
    b.tube("metal", [blade - Vector((0, 0.12, 0)), blade + Vector((0, 1.6, 0))], 0.12, 8, BRASS)
    b.box("plate", (sx - 0.8, yy + 1.0, z0), (sx + 0.8, yy + 2.0, z0 + 1.5))
    b.gauge(sx, yy + 1.0, z0 + 1.15, 0.17)
    for i in range(8):
        x = sx + 1.6 + i * 0.75
        b.tube("metal", [(x, yy - 0.7, z0 + 0.7), (x, yy + 0.7, z0 + 0.7)], 0.1, 8, STEEL)
    for s in (-0.72, 0.72):
        b.beam("metal", (sx + 1.3, yy + s, z0 + 0.62), (sx + 7.4, yy + s, z0 + 0.62), 0.12, 0.18, RED)
        for x in (sx + 1.5, sx + 4.3, sx + 7.2):
            b.box("metal", (x - 0.06, yy + s - 0.06, z0), (x + 0.06, yy + s + 0.06, z0 + 0.6), RED)
    for i in range(3):
        b.box("lumber", (sx + 2.0, yy - 0.5, z0 + 0.8 + i * 0.09), (sx + 6.4, yy + 0.45, z0 + 0.87 + i * 0.09), along=(1, 0, 0), spread=0.15)
    # Log ramp up to the opening in the left wall.
    with b.at(-10.0 + 0.6, my + 0.05, 0):
        length = x0 - 0.1 + 9.4
        for s in (-0.6, 0.6):
            b.girder((0, s, 0.35), (length, s, 1.75), 0.26, RED)
        for i in range(9):
            x = length * (i + 0.5) / 9
            b.box("timber", (x - 0.07, -0.75, 0.42 + 1.4 * x / length), (x + 0.07, 0.75, 0.56 + 1.4 * x / length))
        for x in (length * 0.55, length * 0.92):
            for s in (-0.6, 0.6):
                b.box("metal", (x - 0.08, s - 0.08, FOOT), (x + 0.08, s + 0.08, 0.3 + 1.4 * x / length), RED, skip="z")
        b.beam("metal", (0.1, 0, 0.62), (length, 0, 2.02), 0.08, 0.05, grey(0.15))
    with b.at(-5.8, my + 0.05, 1.5, 0):
        b.tube("bark", [(-1.8, 0, -0.42), (1.8, 0, 0.42)], [0.38, 0.35], 9, cap_mat="logend")
    # Boiler and stack behind.
    ex, ey = mx + 4.6, my + d / 2 + 2.0
    b.box("brick", (ex - 2.6, ey - 1.2, FOOT), (ex + 1.6, ey + 1.2, 0.9), grey(0.85), skip="z")
    b.tube("plate", [(ex - 2.7, ey, 1.9), (ex + 1.7, ey, 1.9)], 1.0, 16)
    for x in (ex - 2.2, ex + 1.1):
        b.tube("metal", [(x, ey, 1.9), (x + 0.12, ey, 1.9)], 1.05, 16, BRASS)
    flue(b, ex + 1.0, ey, 2.7, 13.5, 0.42, [(ex + 5.5, ey + 4.0, 0), (ex - 3.0, ey + 5.5, 0), (mx + 4.5, my, h + 2.7)])
    b.tube("metal", [(ex - 1.6, ey, 2.8), (ex - 1.6, ey, 3.7), (ex - 1.6, ey - 2.2, 3.7)], 0.14, 8, COPPER)
    b.gauge(ex - 0.3, ey - 0.98, 2.0, 0.17)
    board_stack(b, 17.6, 6.5, 90, 9, 5.0)
    board_stack(b, 20.2, 6.5, 90, 7, 5.0)
    return b


def lumber_3():
    """Grade 3: a sawdust burner, a drying kiln, a log crane and floodlights."""
    b = Build("lumber_3", 33)
    # Burner: a steel cone with a glowing mesh dome.
    bx, by, r0, r1, top = 19.5, -8.5, 4.0, 2.1, 9.4
    b.cyl("stone", bx, by, FOOT, 0.4, r0 + 0.3, sides=18, cap=True)
    b.tube("plate", [(bx, by, 0.4), (bx, by, top)], [r0, r1], 18, cap=False)
    for z in (0.5, 3.4, 6.4, top - 0.1):
        b.cyl("metal", bx, by, z, z + 0.16, r0 + (r1 - r0) * (z - 0.4) / (top - 0.4) + 0.05, sides=18, tint=IRON)
    for i in range(9):
        a = math.tau * i / 9
        u = Vector((math.cos(a), math.sin(a), 0))
        b.beam("metal", Vector((bx, by, 0.4)) + u * (r0 + 0.08), Vector((bx, by, top)) + u * (r1 + 0.08), 0.12, 0.12, RED)
    b.tube("glass", [(bx, by, top), (bx, by, top + 0.55)], [r1 * 0.82, r1 * 0.7], 18, grey(0.9))
    rings = [(r1, top), (r1 * 0.88, top + 0.8), (r1 * 0.5, top + 1.5), (0.12, top + 1.8)]
    for i in range(14):
        a = math.tau * i / 14
        u = Vector((math.cos(a), math.sin(a), 0))
        for (ra, za), (rb, zb) in zip(rings, rings[1:]):
            b.beam("metal", Vector((bx, by, za)) + u * ra, Vector((bx, by, zb)) + u * rb, 0.06, 0.06, IRON)
    for r, z in rings[1:3]:
        for i in range(14):
            a0, a1 = math.tau * i / 14, math.tau * (i + 1) / 14
            b.beam("metal", (bx + r * math.cos(a0), by + r * math.sin(a0), z), (bx + r * math.cos(a1), by + r * math.sin(a1), z), 0.05, 0.05, IRON)
    b.light("amber", bx, by, top + 2.4, 16)
    with b.at(bx, by, 0, 0):
        b.box("metal", (-0.95, -r0 - 0.3, 0.4), (0.95, -r0 + 0.7, 2.5), IRON, skip="z")
        b.box("glass", (-0.55, -r0 - 0.33, 0.9), (0.55, -r0 - 0.29, 1.5), skip="Y")
        for x in (-0.28, 0.0, 0.28):
            b.box("metal", (x - 0.03, -r0 - 0.37, 0.9), (x + 0.03, -r0 - 0.33, 1.5), IRON)
        b.light("amber", 0, -r0 - 1.0, 1.4, 7)
    # Sawdust conveyor from the mill's end wall.
    sx, sy = 14.7, 2.0
    ang = math.degrees(math.atan2(by - sy, bx - sx))
    reach = math.hypot(by - sy, bx - sx) - 2.6
    with b.at(sx, sy, 0, ang):
        belt(b, reach, 2.4, 7.6, (0.35, 0.8))
        for s in (-1, 1):
            q = [(0, s * 0.62, 2.5), (reach, s * 0.62, 7.7), (reach, s * 0.62, 8.4), (0, s * 0.62, 3.2)]
            b.face("corrugated", q if s < 0 else q[::-1], grey(0.95), (0, 0, 1))
        lo, hi = ((0, 0.75, 3.15), (reach, 0.75, 8.35)), ((0, -0.75, 3.15), (reach, -0.75, 8.35))
        b.face("corrugated", [(0, -0.75, 3.25), (reach, -0.75, 8.45), (reach, 0.75, 8.45), (0, 0.75, 3.25)], grey(0.95), (0, 1, 0))
        b.face("plank", [(0, -0.75, 3.22), (reach, -0.75, 8.42), (reach, 0.75, 8.42), (0, 0.75, 3.22)][::-1], grey(0.4))
    # Drying kiln behind the mill, its doors to the left.
    with b.at(-3.0, 16.5, 0, 0):
        w, d, h = 11.0, 5.4, 3.6
        gates = [("gate", (0.8 + i * 3.4, 3.3 + i * 3.4, 0.3, 3.0)) for i in range(3)]
        hut(b, w, d, 0.3, h, gates, "brick", "corrugated", 1.3)
        for i in range(3):
            x = -w / 2 + 2.05 + i * 3.4
            b.cyl("metal", x, 1.2, h + 0.4, h + 2.3, 0.24, sides=10, tint=COPPER)
            b.cyl("metal", x, 1.2, h + 2.45, h + 2.8, 0.45, 0.08, 10, COPPER)
            b.cyl("metal", x, 1.2, h + 2.2, h + 2.5, 0.05, sides=5, tint=IRON)
        for z in (3.15, 3.4):
            b.tube("metal", [(-w / 2 - 0.1, -d / 2 - 0.16, z), (w / 2 + 0.4, -d / 2 - 0.16, z)], 0.09, 8, COPPER)
        b.flanges((-w / 2, -d / 2 - 0.16, 3.4), (w / 2, -d / 2 - 0.16, 3.4), 0.09, 5)
        for i in range(2):
            b.gauge(-w / 2 + 3.75 + i * 3.4, -d / 2, 1.8, 0.17)
    # Steel jib crane over the log piles.
    cx, cy = -8.2, -3.2
    b.box("stone", (cx - 1.1, cy - 1.1, FOOT), (cx + 1.1, cy + 1.1, 0.4), skip="z")
    k = 0.5
    for sx_ in (-1, 1):
        for sy_ in (-1, 1):
            b.beam("metal", (cx + sx_ * k, cy + sy_ * k, 0.3), (cx + sx_ * k, cy + sy_ * k, 9.0), 0.14, 0.14, RED)
    for i in range(6):
        za, zb = 0.4 + i * 1.43, 0.4 + (i + 1) * 1.43
        f = 1 if i % 2 else -1
        for s in (-1, 1):
            b.beam("metal", (cx + s * k, cy - f * k, za), (cx + s * k, cy + f * k, zb), 0.06, 0.06, IRON)
            b.beam("metal", (cx - f * k, cy + s * k, za), (cx + f * k, cy + s * k, zb), 0.06, 0.06, IRON)
    b.cyl("metal", cx, cy, 9.0, 9.35, 0.9, sides=14, tint=IRON)
    with b.at(cx, cy, 9.35, 150):
        b.box("plate", (-0.9, -0.8, 0), (0.9, 0.8, 1.9))
        b.box("glass", (0.905, -0.55, 0.8), (0.93, 0.55, 1.5), skip="x")
        b.box("metal", (-1.0, -0.9, 1.9), (1.0, 0.9, 2.0), IRON)
        b.box("plate", (-2.6, -0.6, 0.1), (-0.9, 0.6, 1.2), grey(0.8))
        for s in (-0.35, 0.35):
            b.girder((0.9, s, 0.3), (9.4, s, 1.6), 0.2, RED)
        for i in range(7):
            t0, t1 = i / 7, (i + 1) / 7
            b.beam("metal", (0.9 + 8.5 * t0, -0.35, 0.3 + 1.3 * t0), (0.9 + 8.5 * t1, 0.35, 0.3 + 1.3 * t1), 0.05, 0.05, IRON)
        chain(b, (0, 0, 3.4), (9.3, 0, 1.7), 0.05)
        chain(b, (0, 0, 3.4), (-2.4, 0, 1.2), 0.05)
        b.beam("metal", (0, 0, 2.0), (0, 0, 3.5), 0.2, 0.2, RED)
        b.beam("metal", (9.1, 0, 1.5), (9.1, 0, -3.6), 0.045, 0.045, grey(0.15))
        for s in (-1, 1):       # log grab
            b.beam("metal", (9.1, 0, -3.5), (9.1, s * 0.75, -4.1), 0.12, 0.12, IRON)
            b.beam("metal", (9.1, s * 0.75, -4.1), (9.1, s * 0.25, -4.9), 0.1, 0.1, IRON)
        log(b, 9.1, 0, -4.4, 5.0, 0.4)
    b.ladder((cx, cy - 0.62, 0.4), (cx, cy - 0.62, 9.3))
    floodlight(b, 13.5, -13.0, 9.0, -20)
    floodlight(b, -19.6, -8.0, 9.0, 40)
    condenser(b, -4.6, 9.8)
    b.tube("metal", [(-4.6, 9.8, 3.0), (-4.6, 9.8, 3.3), (-4.6, 13.6, 3.3)], 0.09, 8, COPPER)
    return b


if __name__ == "__main__":
    run({f.__name__: f for f in (quarry_1, quarry_2, quarry_3, lumber_1, lumber_2, lumber_3)})
