"""Buildings for settlements and Holdings, put together from building_kit.py. Original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_buildings.py -- [name ...]
Writes assets/models/doodads/buildings/<name>.glb. The front faces -Y; z 0 is the ground, foundations go to FOOT.

  house_a             two-storey townhouse, 10 x 8 m
  mine_1/2/3          the Mine's grades, layers on one origin: grade n shows layers 1 to n
"""
import bpy
import math
import os
import sys
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from building_kit import *  # noqa: E402,F403

OUT = os.path.join(HERE, "..", "..", "assets", "models", "doodads", "buildings")


def house_a():
    b = Build("house_a", 4)
    hx, hy = 5.0, 4.0
    g0, g1, u0, u1 = 0.45, 3.55, 3.85, 6.55     # ground floor, upper floor
    jut = 0.55                                  # the upper floor overhangs the street
    b.box("stone", (-hx - 0.14, -hy - 0.14, FOOT), (hx + 0.14, hy + 0.14, g0), skip="z")
    # Ground floor: brick.
    door = (1.0, 2.25, g0, 2.95)
    shop = (4.3, 8.7, 1.25, 2.95)
    with b.at(-hx, -hy):
        b.wall("brick", 2 * hx, g0, g1, [door, shop])
        b.door(door, transom=0.42)
        b.window(shop, 6, 3, lintel="girder")
        for x in (0.0, 2 * hx - 0.42):
            b.box("stone", (x - 0.05, -0.06, g0), (x + 0.47, 0.0, g1), grey(0.95), skip="Y")
        for i in range(3):
            b.box("stone", (door[0] - 0.35, -0.44 - 0.34 * i, FOOT if i == 2 else -0.3), (door[1] + 0.35, -0.14 - 0.34 * i + 0.04, g0 - 0.15 * i), grey(1.0), skip="z")
        b.gauge(3.35, 0.0, 1.75)
    side = [(1.3, 2.5, 1.35, 2.85), (5.4, 6.6, 1.35, 2.85)]
    with b.at(hx, -hy, turn=90):
        b.wall("brick", 2 * hy, g0, g1, side[:1])
        b.window(side[0], 2, 3)
    with b.at(-hx, hy, turn=-90):
        b.wall("brick", 2 * hy, g0, g1, side)
        for o in side:
            b.window(o, 2, 3)
    back = [(1.6, 2.8, g0, 2.6), (4.4, 5.6, 1.35, 2.85), (7.2, 8.4, 1.35, 2.85)]
    with b.at(hx, hy, turn=180):
        b.wall("brick", 2 * hx, g0, g1, back)
        b.door(back[0])
        for o in back[1:]:
            b.window(o, 2, 3)
        b.box("stone", (1.3, -0.9, FOOT), (3.1, -0.14, g0 - 0.15), skip="z")
    # Floor band: girders on brackets carry the overhang.
    fy = -hy - jut
    b.box("timber", (-hx - 0.08, fy, g1), (hx + 0.08, hy + 0.08, u0), grey(0.9))
    b.box("metal", (-hx - 0.1, fy - 0.06, g1 + 0.04), (hx + 0.1, fy, u0 - 0.04), IRON, skip="Y")
    b.box("metal", (-hx - 0.1, fy - 0.14, u0 - 0.06), (hx + 0.1, fy, u0), IRON, skip="Y")
    b.box("metal", (-hx - 0.1, fy - 0.14, g1), (hx + 0.1, fy, g1 + 0.06), IRON, skip="Y")
    for x in (-4.78, -2.35, -0.95, 4.78):
        b.beam("timber", (x, -hy, g1 - 0.75), (x, fy + 0.1, g1), 0.18, 0.18)
        b.box("timber", (x - 0.1, -hy - 0.12, g1 - 0.95), (x + 0.1, -hy, g1), skip="Y")
    # Upper floor: riveted steel between timber posts.
    ups = [(0.95, 2.35, 4.65, 6.05), (4.3, 5.7, 4.65, 6.05), (7.65, 9.05, 4.65, 6.05)]
    with b.at(-hx, fy):
        b.wall("plate", 2 * hx, u0, u1, ups, foot=0.7)
        for o in ups:
            b.window(o, 2, 3, sill="timber", lintel="timber")
        for x in (0.0, 3.33, 6.67, 10.0):
            b.box("timber", (x - 0.13, -0.1, u0), (x + 0.13, 0.04, u1), skip="Y")
        for x0, x1 in ((3.46, 4.18), (6.54, 5.82)):
            b.beam("timber", (x0, -0.03, u0 + 0.1), (x1, -0.03, u0 + 0.75), 0.1, 0.12)
        b.box("timber", (-0.13, -0.08, u1 - 0.18), (10.13, 0.04, u1), skip="Y")
    for turn, x, y, posts in ((90, hx, fy, 1), (-90, -hx, hy, -1)):
        depth = 2 * hy + jut
        w = [(1.7, 2.9, 4.65, 6.05), (5.6, 6.8, 4.65, 6.05)]
        with b.at(x, y, turn=turn):
            b.wall("plate", depth, u0, u1, w, foot=0.7)
            for o in w:
                b.window(o, 2, 3, sill="timber", lintel="timber")
            for p in (0.05, depth / 2, depth - 0.05):
                b.box("timber", (p - 0.13, -0.1, u0), (p + 0.13, 0.04, u1), skip="Y")
            b.box("timber", (0, -0.08, u1 - 0.18), (depth, 0.04, u1), skip="Y")
    with b.at(hx, hy, turn=180):
        w = [(1.7, 2.9, 4.65, 6.05), (7.1, 8.3, 4.65, 6.05)]
        b.wall("plate", 2 * hx, u0, u1, w, foot=0.7)
        for o in w:
            b.window(o, 2, 3, sill="timber", lintel="timber")
        for p in (0.05, hx, 2 * hx - 0.05):
            b.box("timber", (p - 0.13, -0.1, u0), (p + 0.13, 0.04, u1), skip="Y")
    # Roof.
    ridge = 10.7
    my = (fy + hy) / 2
    rise = (ridge - u1) / ((hy - fy) / 2)
    b.roof("slate", -hx, hx, fy, hy, u1, ridge)
    for s in (-1, 1):
        x = s * hx
        b.gable("plank", fy, hy, u1, ridge, x, s)
        b.box("timber", (x - 0.06, fy, u1 - 0.1), (x + 0.06, hy, u1 + 0.12))
        b.box("timber", (x - 0.06, my - 0.11, u1), (x + 0.06, my + 0.11, ridge - 0.1))
        b.tube("metal", [(x, my - 0.95 * s, u1 + 1.1), (x + s * 0.1, my - 0.95 * s, u1 + 1.1)], 0.42, 14, BRASS)
        b.tube("glass", [(x, my - 0.95 * s, u1 + 1.1), (x + s * 0.11, my - 0.95 * s, u1 + 1.1)], 0.33, 14)
    # Dormer.
    dz, dw, top = u1 + 0.75, 1.05, u1 + 2.45
    dy = fy + 0.42
    o = (0.4, 2 * dw - 0.4, dz + 0.3, dz + 1.45)
    with b.at(-dw + 0.3, dy):
        b.wall("plate", 2 * dw, dz - 0.5, top, [o], foot=0.8)
        b.window(o, 2, 2, sill="timber", lintel="timber")
        b.face("plate", [(0, 0, top), (2 * dw, 0, top), (dw, 0, top + 0.72)], grey(0.75))
    for s in (-1, 1):
        x = 0.3 + s * dw
        far = fy + (top - u1) / rise
        p = [(x, dy, dz - 0.5), (x, far, top), (x, dy, top)]
        b.face("plate", p if s > 0 else p[::-1], grey(0.8))
        rz = top + 0.72
        rf = fy + (rz - u1) / rise + 0.15
        xe = x + s * 0.25
        ze = top - 0.72 / dw * 0.25
        ef = fy + (ze - u1) / rise
        lo, hi = ((xe, ef, ze), (xe, dy - 0.3, ze)), ((0.3, rf, rz), (0.3, dy - 0.3, rz))
        if s > 0:
            lo, hi = lo[::-1], hi[::-1]
        b.slope("slate", lo, hi, 0.1)
    # Brick chimney up the left wall, steel flues.
    cx, cy = -hx - 0.55, 1.1
    b.box("brick", (cx - 0.5, cy - 0.85, FOOT), (cx + 0.56, cy + 0.85, 3.4), grey(0.92), skip="z")
    b.box("stone", (cx - 0.56, cy - 0.91, 3.4), (cx + 0.56, cy + 0.91, 3.6))
    b.box("brick", (cx - 0.36, cy - 0.62, 3.6), (cx + 0.56, cy + 0.62, 11.3), grey(0.85))
    b.box("stone", (cx - 0.48, cy - 0.74, 11.3), (cx + 0.68, cy + 0.74, 11.55))
    for z in (5.4, 8.2, 10.6):
        b.box("metal", (cx - 0.4, cy - 0.66, z), (cx + 0.6, cy + 0.66, z + 0.1), IRON)
    for y, h in ((cy - 0.32, 12.7), (cy + 0.32, 12.3)):
        b.cyl("metal", cx + 0.1, y, 11.5, h, 0.17, sides=10, tint=IRON)
        b.cyl("metal", cx + 0.1, y, h + 0.12, h + 0.36, 0.33, 0.05, 10, IRON)
        b.cyl("metal", cx + 0.1, y, h - 0.02, h + 0.14, 0.05, sides=5, tint=IRON)
    # Boiler lean-to on the right.
    lx, ly0, ly1 = hx + 2.3, -0.4, hy - 0.2
    b.box("stone", (hx, ly0 - 0.1, FOOT), (lx + 0.1, ly1 + 0.1, 0.25), skip="zx")
    with b.at(hx, ly0):
        o = (0.55, 1.65, 0.25, 2.15)
        b.wall("plank", 2.3, 0.25, 2.55, [o])
        b.door(o, tint=(0.7, 0.75, 0.72))
    with b.at(lx, ly0, turn=90):
        o = (1.3, 2.9, 1.0, 1.9)
        b.wall("plank", ly1 - ly0, 0.25, 2.55, [o])
        b.window(o, 3, 2, sill="timber", lintel=None)
    with b.at(lx, ly1, turn=180):
        b.wall("plank", 2.3, 0.25, 2.55)
    for y, f in ((ly0, 1), (ly1, -1)):
        p = [(hx, y, 2.55), (lx, y, 2.55), (hx, y, 3.4)]
        b.face("plank", p if f > 0 else p[::-1], grey(0.8))
    b.slope("corrugated", ((lx + 0.35, ly0 - 0.3, 2.45), (lx + 0.35, ly1 + 0.3, 2.45)), ((hx, ly0 - 0.3, 3.42), (hx, ly1 + 0.3, 3.42)), 0.06)
    # Boiler tank in front of it, pipes to the wall and up to the roof.
    ty, tx = -1.75, hx + 1.0
    b.box("stone", (tx - 0.75, ty - 0.75, FOOT), (tx + 0.75, ty + 0.75, 0.22), skip="z")
    b.cyl("plate", tx, ty, 0.22, 2.3, 0.6, sides=14)
    b.tube("metal", [(tx, ty, 2.3), (tx, ty, 2.5), (tx, ty, 2.62)], [0.6, 0.42, 0.12], 14, COPPER)
    for z in (0.55, 1.95):
        b.cyl("metal", tx, ty, z, z + 0.1, 0.635, sides=14, tint=BRASS)
    b.gauge(tx, ty - 0.58, 1.5, 0.15)
    wx = hx + 0.17
    b.tube("metal", [(tx, ty, 2.6), (tx, ty, 2.95), (tx - 0.15, ty, 3.1), (wx + 0.15, ty, 3.1), (wx, ty, 3.25), (wx, ty, 6.2), (wx + 0.25, ty, 6.5), (wx + 0.55, ty, 6.6), (wx + 0.6, ty, 6.75), (wx + 0.6, ty, 8.3)], 0.09, 8, COPPER)
    b.flanges((wx, ty, 3.4), (wx, ty, 6.1), 0.09, 3)
    b.cyl("metal", wx + 0.6, ty, 8.3, 8.55, 0.2, 0.06, 8, BRASS)
    # Gutter and downpipe.
    gz = u1 - rise * 0.45 + 0.02
    b.tube("metal", [(-hx - 0.45, fy - 0.52, gz), (hx + 0.45, fy - 0.52, gz)], 0.085, 6, COPPER)
    b.tube("metal", [(-hx - 0.02, fy - 0.5, gz), (-hx - 0.02, fy - 0.2, gz - 0.35), (-hx - 0.02, fy - 0.16, u0), (-hx - 0.02, fy - 0.16, g1), (-hx - 0.02, -hy - 0.2, g1 - 0.6), (-hx - 0.02, -hy - 0.2, 0.1)], 0.065, 6, COPPER)
    # Street side: canopy over the door, amber lamp, violet Aether lamp.
    dx = -hx + 1.62
    b.bracket_lamp(-hx + 0.62, -hy, 2.85, 0.5, "aether")
    b.bracket_lamp(-hx + 9.35, -hy, 2.95, 0.5)
    b.slope("corrugated", ((dx - 0.95, -hy - 1.05, 3.02), (dx + 0.95, -hy - 1.05, 3.02)), ((dx - 0.95, -hy, 3.42), (dx + 0.95, -hy, 3.42)), 0.05, tint=(0.8, 0.85, 0.85))
    for x in (dx - 0.85, dx + 0.85):
        b.beam("metal", (x, -hy, 2.6), (x, -hy - 0.95, 3.02), 0.045, 0.045, IRON)
    # Vent and lightning rod on the ridge.
    b.cyl("metal", 2.6, my, ridge, ridge + 0.75, 0.24, sides=10, tint=COPPER)
    b.tube("metal", [(2.6, my, ridge + 0.85), (2.6, my, ridge + 1.0), (2.6, my, ridge + 1.3)], [0.42, 0.36, 0.04], 10, COPPER)
    b.cyl("metal", 2.6, my, ridge + 0.7, ridge + 0.9, 0.06, sides=5, tint=IRON)
    b.cyl("metal", -hx - 0.4, my, ridge + 0.2, ridge + 1.7, 0.03, 0.01, 5, BRASS)
    return b


# ---------------------------------------------------------------- the Mine

PX, PY = -8.0, 1.0          # the adit's mouth
HX, HY = 6.0, 8.5           # the shaft
EX, EY = 6.0, -6.5          # the engine house


def hill(x, y):
    """Height of the spoil hill the adit runs into."""
    cx, cy = PX - 0.5, PY + 9.0
    d = math.hypot((x - cx) / 10.5, (y - cy) / 9.6)
    d += noise.noise(Vector((x * 0.16, y * 0.16, 2.0))) * 0.35
    k = max(0.0, 1 - d ** 2.2)
    n = noise.noise(Vector((x * 0.2, y * 0.2, 4.0))) * 2.4 + noise.noise(Vector((x * 0.42, y * 0.42, 9.0))) * 1.3
    z = 7.4 * k ** 0.8 + n * min(1.0, k * 1.6)
    z = z if z < 6.2 else 6.2 + (z - 6.2) * 0.35
    ledge = 1.9                                     # beds of rock standing out as steps
    t = z / ledge - math.floor(z / ledge)
    return -0.8 + ledge * (math.floor(z / ledge) + 0.35 * t + 0.65 * max(0.0, min(1.0, (t - 0.55) / 0.35)))


def rail_track(b, x, y0, y1, gauge=0.9):
    n = int(abs(y1 - y0) / 0.75)
    for i in range(n):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        b.box("timber", (x - 0.8, y - 0.11, -0.05), (x + 0.8, y + 0.11, 0.1), grey(0.9), skip="z")
    for s in (-1, 1):
        cx = x + s * gauge / 2
        b.box("metal", (cx - 0.035, min(y0, y1), 0.1), (cx + 0.035, max(y0, y1), 0.21), STEEL, skip="z")


def ore_heap(b, x, y, r, h, seed, tint=(0.62, 0.5, 0.42)):
    sides, rings = 11, 4
    pts = []
    for i in range(rings + 1):
        t = i / rings
        row = []
        for j in range(sides):
            a = math.tau * j / sides
            k = 1 + 0.2 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, seed + t * 2)))
            row.append((x + math.cos(a) * r * (1 - t) * k, y + math.sin(a) * r * (1 - t) * k, -0.3 + (h + 0.3) * t ** 0.85))
        pts.append(row)
    for a, c in zip(pts, pts[1:]):
        for j in range(sides):
            q = (j + 1) % sides
            b.face("rock", [a[j], a[q], c[q], c[j]], b.tone(tint, 0.15))
    for i in range(14):
        a, d = b.rnd.uniform(0, math.tau), b.rnd.uniform(0.75, 1.25) * r
        s = b.rnd.uniform(0.1, 0.24)
        with b.at(x + math.cos(a) * d, y + math.sin(a) * d, 0, b.rnd.uniform(0, 90), b.rnd.uniform(-20, 20)):
            b.box("rock", (-s, -s * 0.8, -0.1), (s, s * 0.8, s * 1.1), tint, spread=0.25)


def cart(b, x, y, load=True):
    with b.at(x, y, 0.21):
        for sy in (-0.42, 0.42):
            for sx in (-0.45, 0.45):
                b.tube("metal", [(sx - 0.05, sy, 0.17), (sx + 0.05, sy, 0.17)], 0.19, 10, IRON)
        b.box("metal", (-0.38, -0.8, 0.22), (0.38, 0.8, 0.36), IRON)
        lo, hi, z0, z1 = (0.42, 0.66), (0.62, 0.92), 0.36, 1.12
        c = [(sx, sy) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            p, q = c[i], c[(i + 1) % 4]
            b.face("plate", [(p[0] * lo[0], p[1] * lo[1], z0), (q[0] * lo[0], q[1] * lo[1], z0), (q[0] * hi[0], q[1] * hi[1], z1), (p[0] * hi[0], p[1] * hi[1], z1)], grey(1.0))
            b.beam("metal", (p[0] * hi[0], p[1] * hi[1], z1), (q[0] * hi[0], q[1] * hi[1], z1), 0.08, 0.08, IRON)
        if load:
            m = (0, 0, z1 + 0.28)
            for i in range(4):
                p, q = c[i], c[(i + 1) % 4]
                b.face("rock", [(p[0] * hi[0], p[1] * hi[1], z1 - 0.06), (q[0] * hi[0], q[1] * hi[1], z1 - 0.06), m], (0.62, 0.5, 0.42))
            for i in range(7):
                s = b.rnd.uniform(0.1, 0.17)
                with b.at(b.rnd.uniform(-0.4, 0.4), b.rnd.uniform(-0.65, 0.65), z1 + 0.05, b.rnd.uniform(0, 90), 20):
                    b.box("rock", (-s, -s, -s), (s, s, s), (0.62, 0.5, 0.42), spread=0.25)


def barrel(b, x, y, tint=(0.8, 0.75, 0.7)):
    b.tube("plank", [(x, y, 0), (x, y, 0.45), (x, y, 0.9)], [0.27, 0.34, 0.27], 10, tint)
    for z in (0.14, 0.7):
        b.cyl("metal", x, y, z, z + 0.06, 0.325, sides=10, tint=IRON)


def crate(b, x, y, s, turn, z=0.0):
    with b.at(x, y, z, turn):
        b.box("plank", (-s, -s, 0), (s, s, 2 * s), skip="z")
        for e in (-1, 1):
            for f in (-1, 1):
                b.box("timber", (e * s - 0.05, f * s - 0.05, 0), (e * s + 0.05, f * s + 0.05, 2 * s + 0.03))


def mine_1():
    """Grade 1: a timbered adit, a cart track, an ore stage and a tool shed."""
    b = Build("mine_1", 11)
    # Hill, cut open where the adit goes in.
    step = 1.15
    x0, y0, nx, ny = PX - 12.5, PY - 1.2, 21, 19
    jit = {}

    def pt(i, j):
        if (i, j) not in jit:
            x = x0 + i * step + noise.noise(Vector((i * 1.3, j * 1.7, 0))) * 0.5
            y = y0 + j * step + noise.noise(Vector((i * 1.1, j * 1.9, 7))) * 0.5
            z = hill(x, y)
            if abs(x - PX) < 2.3 and y < PY + 3.0:       # keep clear of the mouth
                z = min(z, -0.8)
            jit[(i, j)] = Vector((x, y, z))
        return jit[(i, j)]
    for i in range(nx):
        for j in range(ny):
            q = [pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)]
            if max(p.z for p in q) < -0.7:
                continue
            for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3])) if (i + j) % 2 else ((q[0], q[1], q[3]), (q[1], q[2], q[3])):
                n = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
                c = (0.80, 0.80, 0.62) if n.z > 0.86 else (1.0, 0.95, 0.9)
                b.face("rock", t, b.tone(c, 0.13))
    # Adit: timber sets, plank lagging, stone cheeks, dark inside.
    w, h, deep = 1.45, 2.75, 9.0
    front = PY - 1.6
    for y in (front, PY - 0.2, PY + 1.3, PY + 3.4, PY + 5.6):
        for s in (-1, 1):
            b.beam("timber", (PX + s * (w + 0.22), y, -0.6), (PX + s * (w + 0.02), y, h), 0.32, 0.32)
        b.box("timber", (PX - w - 0.5, y - 0.18, h), (PX + w + 0.5, y + 0.18, h + 0.36))
    for s in (-1, 1):
        x = PX + s * (w + 0.2)
        p = [(x, front, -0.6), (x, PY + deep, -0.6), (x, PY + deep, h), (x, front, h)]
        b.face("plank", p if s < 0 else p[::-1], [grey(0.75), grey(0.03), grey(0.03), grey(0.75)] if s < 0 else [grey(0.75), grey(0.03), grey(0.03), grey(0.75)][::-1], (0, 1, 0))
        b.box("stone", (min(x, x + s * 0.7), front + 0.1, FOOT), (max(x, x + s * 0.7), PY + 4.0, h - 0.1), grey(0.95), skip="z")
        b.box("stone", (min(x, x + s * 1.5), PY + 0.2, FOOT), (max(x, x + s * 1.5), PY + 3.0, h - 0.9), grey(0.85), skip="z")
    b.face("plank", [(PX - w - 0.2, PY + deep, h), (PX + w + 0.2, PY + deep, h), (PX + w + 0.2, front, h), (PX - w - 0.2, front, h)][::-1], [grey(0.6), grey(0.6), grey(0.03), grey(0.03)])
    b.face("rock", [(PX - 2, PY + deep, -0.6), (PX + 2, PY + deep, -0.6), (PX + 2, PY + deep, h), (PX - 2, PY + deep, h)], grey(0.02))
    b.face("rock", [(PX - w, front, 0.0), (PX + w, front, 0.0), (PX + w, PY + deep, 0.0), (PX - w, PY + deep, 0.0)], [grey(0.7), grey(0.7), grey(0.03), grey(0.03)])
    b.slope("corrugated", ((PX - w - 1.0, front - 0.7, h + 0.36), (PX + w + 1.0, front - 0.7, h + 0.36)), ((PX - w - 1.0, PY + 3.4, h + 1.0), (PX + w + 1.0, PY + 3.4, h + 1.0)), 0.07)
    b.box("plank", (PX - 1.15, front - 0.24, h + 0.02), (PX + 1.15, front - 0.18, h + 0.34), (0.9, 0.7, 0.5))
    b.lamp(PX - w - 0.05, front - 0.3, h + 0.1, "glass", 0.25)
    b.lamp(PX + w + 0.05, front - 0.3, h + 0.1, "glass", 0.25)
    b.lamp(PX, PY + 3.4, h, "glass", 0.2)
    # Track, cart, buffer stop.
    end = -15.0
    rail_track(b, PX, PY + deep, end)
    cart(b, PX, -5.4)
    cart(b, PX, -10.6)
    for s in (-1, 1):
        b.beam("timber", (PX + s * 0.45, end - 0.3, -0.5), (PX + s * 0.45, end - 0.3, 1.15), 0.24)
        b.beam("timber", (PX + s * 0.45, end - 1.5, 0.0), (PX + s * 0.45, end - 0.3, 0.9), 0.18)
    b.box("timber", (PX - 0.95, end - 0.2, 0.62), (PX + 0.95, end + 0.08, 0.98), RED)
    # Ore stage beside the track: a plank deck with bins.
    sx0, sx1, sy0, sy1 = PX - 5.4, PX - 1.35, -13.4, -8.6
    for x in (sx0 + 0.2, sx1 - 0.2):
        for y in (sy0 + 0.2, (sy0 + sy1) / 2, sy1 - 0.2):
            b.box("timber", (x - 0.13, y - 0.13, FOOT), (x + 0.13, y + 0.13, 0.8), skip="zZ")
    b.box("plank", (sx0, sy0, 0.8), (sx1, sy1, 0.95), grey(1.0), along=(1, 0, 0))
    for i in range(4):
        b.box("timber", (sx0 - 0.35 - 0.32 * i, sy0 + 1.6, -0.4), (sx0 - 0.03 - 0.32 * i, sy0 + 3.0, 0.76 - 0.19 * i))
    ore_heap(b, PX - 3.9, -4.4, 2.0, 1.5, 3)
    crate(b, sx0 + 0.8, sy1 - 0.8, 0.45, 8, 0.95)
    crate(b, sx0 + 1.9, sy1 - 0.75, 0.38, -14, 0.95)
    with b.at(0, 0, 0.95):
        barrel(b, sx1 - 0.6, sy0 + 0.6)
        barrel(b, sx1 - 1.35, sy0 + 0.55)
        barrel(b, sx1 - 0.7, sy0 + 1.4)
    # Tool shed.
    with b.at(-1.2, -11.5, 0, 8):
        W, D = 4.2, 3.2
        b.box("stone", (-W / 2 - 0.1, -D / 2 - 0.1, FOOT), (W / 2 + 0.1, D / 2 + 0.1, 0.25), skip="z")
        d, o = (0.5, 1.6, 0.25, 2.2), (2.3, 3.6, 1.1, 2.0)
        with b.at(-W / 2, -D / 2):
            b.wall("plank", W, 0.25, 2.75, [d, o])
            b.door(d, tint=(0.6, 0.72, 0.68))
            b.window(o, 3, 2, sill="timber", lintel="timber")
        with b.at(W / 2, D / 2, turn=180):
            b.wall("plank", W, 0.25, 2.2)
        for turn, s in ((90, 1), (-90, -1)):
            with b.at(s * W / 2, -s * D / 2, turn=turn):
                b.wall("plank", D, 0.25, 2.2)
                p = [(0, 0, 2.2), (D, 0, 2.2), (0, 0, 2.75)] if s > 0 else [(0, 0, 2.2), (D, 0, 2.2), (D, 0, 2.75)]
                b.face("plank", p, grey(0.7))
        for x in (-W / 2, W / 2):
            for y, z in ((-D / 2, 2.72), (D / 2, 2.2)):
                b.box("timber", (x - 0.1, y - 0.1, 0.2), (x + 0.1, y + 0.1, z), skip="z")
        b.slope("corrugated", ((W / 2 + 0.35, D / 2 + 0.4, 2.1), (-W / 2 - 0.35, D / 2 + 0.4, 2.1)), ((W / 2 + 0.35, -D / 2 - 0.45, 2.87), (-W / 2 - 0.35, -D / 2 - 0.45, 2.87)), 0.06)
        b.cyl("metal", 1.3, 0.6, 2.2, 3.7, 0.1, sides=8, tint=IRON)
        b.cyl("metal", 1.3, 0.6, 3.75, 3.95, 0.2, 0.04, 8, IRON)
        b.bracket_lamp(-0.1, -D / 2, 2.4, 0.4)
        # Pit props stacked by the wall.
        for i, (y, z) in enumerate(((0.2, 0.14), (0.5, 0.14), (0.8, 0.14), (0.35, 0.39), (0.65, 0.39), (0.5, 0.64))):
            b.tube("timber", [(-W / 2 - 0.4 - y, -1.5, z), (-W / 2 - 0.4 - y, 1.3, z)], 0.145, 7, b.tone(WHITE, 0.2))
    return b


def mine_2():
    """Grade 2: a steel lifting tower over a shaft house, wound from a brick engine house."""
    b = Build("mine_2", 12)
    top = 17.0
    # Shaft house.
    s = 3.1
    b.box("stone", (HX - s - 0.15, HY - s - 0.15, FOOT), (HX + s + 0.15, HY + s + 0.15, 0.35), skip="z")
    gate = (1.6, 4.6, 0.35, 3.1)
    for turn in (0, 90, 180, 270):
        a = math.radians(turn)
        ox, oy = HX + (-s * math.cos(a) + s * math.sin(a)), HY + (-s * math.sin(a) - s * math.cos(a))
        with b.at(ox, oy, turn=turn):
            if turn == 0:
                b.wall("plate", 2 * s, 0.35, 4.6, [gate])
                b.door(gate, leaves=2, tint=(0.75, 0.6, 0.5))
            else:
                o = [(1.0, 2.4, 1.9, 3.2), (3.8, 5.2, 1.9, 3.2)]
                b.wall("plate", 2 * s, 0.35, 4.6, o)
                for w in o:
                    b.window(w, 3, 3, sill="metal", lintel=None)
            for x in (0.0, 2 * s):
                b.box("metal", (x - 0.12, -0.08, 0.35), (x + 0.12, 0.05, 4.6), IRON, skip="Y")
    b.box("metal", (HX - s - 0.3, HY - s - 0.3, 4.6), (HX + s + 0.3, HY + s + 0.3, 4.8), IRON)
    b.box("corrugated", (HX - s - 0.1, HY - s - 0.1, 4.8), (HX + s + 0.1, HY + s + 0.1, 4.95), grey(0.9), skip="z")
    # Tower: four legs tapering up, cross braced, back legs raked toward the engine house.
    z0, wide, narrow = 4.9, 2.2, 1.25
    levels = [z0, 7.6, 10.2, 12.7, top - 2.0]

    def leg(sx, sy, z):
        t = (z - z0) / (top - 2.0 - z0)
        k = wide + (narrow - wide) * t
        return Vector((HX + sx * k, HY + sy * k, z))
    cs = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for sx, sy in cs:
        b.girder(leg(sx, sy, z0 - 0.1), leg(sx, sy, levels[-1]), 0.3, RED)
    for za, zb in zip(levels, levels[1:]):
        for i in range(4):
            p, q = cs[i], cs[(i + 1) % 4]
            b.beam("metal", leg(*p, zb), leg(*q, zb), 0.16, 0.2, RED)
            b.beam("metal", leg(*p, za), leg(*q, zb), 0.09, 0.09, IRON)
            b.beam("metal", leg(*q, za), leg(*p, zb), 0.09, 0.09, IRON)
    for sx in (-1, 1):
        foot = Vector((HX + sx * 2.7, EY + 5.6, FOOT))
        head = leg(sx, -1, levels[-1] - 0.2)
        g = foot.lerp(head, (0.6 - FOOT) / (head.z - FOOT))
        b.girder(g, head, 0.36, RED)
        b.box("stone", (g.x - 0.6, g.y - 0.6, FOOT), (g.x + 0.6, g.y + 0.6, 0.75), skip="z")
        for k in (0.35, 0.65):
            m = g.lerp(head, k)
            if sx < 0:
                n = Vector((HX + 2.7, g.y, g.z)).lerp(leg(1, -1, levels[-1] - 0.2), k)
                b.beam("metal", m, n, 0.14, 0.18, RED)
    # Sheave deck, wheels, cap roof.
    d = levels[-1]
    b.box("metal", (HX - 2.1, HY - 2.1, d), (HX + 2.1, HY + 2.1, d + 0.14), IRON)
    with b.at(0, 0, d + 0.14):
        c = [(HX - 2.05, HY - 2.05, 0), (HX + 2.05, HY - 2.05, 0), (HX + 2.05, HY + 2.05, 0), (HX - 2.05, HY + 2.05, 0), (HX - 2.05, HY - 2.05, 0)]
        b.rail_guard(c)
    hub = d + 1.45
    for x in (HX - 0.55, HX + 0.55):
        b.ring("metal", (x, HY, hub), (1, 0, 0), 1.3, 0.16, 20, STEEL)
        for i in range(4):
            a = math.pi * i / 4
            v = Vector((0, math.cos(a), math.sin(a))) * 1.16
            b.beam("metal", Vector((x, HY, hub)) - v, Vector((x, HY, hub)) + v, 0.06, 0.08, STEEL)
        # Winding rope: down the shaft, and back to the engine house.
        b.beam("metal", (x, HY + 1.28, hub), (x, HY + 1.28, 4.8), 0.05, 0.05, grey(0.15))
        a = Vector((0, 0.45, 0.89)) * 1.28
        b.beam("metal", Vector((x, HY, hub)) + Vector((0, -0.62, 1.12)), (x, EY + 2.6, 5.5), 0.05, 0.05, grey(0.15))
    b.tube("metal", [(HX - 1.05, HY, hub), (HX + 1.05, HY, hub)], 0.12, 8, BRASS)
    for x in (HX - 1.1, HX + 1.1):
        for y in (-1.0, 1.0):
            b.beam("metal", (x, HY + y, d + 0.1), (x, HY + y * 0.2, hub), 0.16, 0.16, RED)
    rz = d + 3.35
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.beam("metal", (HX + sx * 1.7, HY + sy * 1.7, d), (HX + sx * 1.7, HY + sy * 1.7, rz), 0.13, 0.13, RED)
    b.roof("corrugated", HX - 1.7, HX + 1.7, HY - 1.7, HY + 1.7, rz, rz + 0.85, over=0.35, thick=0.07, ends="metal")
    b.cyl("metal", HX, HY, rz + 0.9, rz + 1.5, 0.06, sides=6, tint=IRON)
    b.lamp(HX, HY, rz + 2.1, "aether", 0.05, 0.24)
    b.ladder((HX + 1.0, HY + wide + 0.25, 4.95), (HX + 0.6, HY + narrow + 0.35, d + 0.9))
    # Engine house: brick, tall iron windows, roof lantern.
    hx, hy, e = 4.5, 3.4, 5.0
    b.box("stone", (EX - hx - 0.15, EY - hy - 0.15, FOOT), (EX + hx + 0.15, EY + hy + 0.15, 0.6), skip="z")
    front = [(0.9, 2.3, 1.5, 4.0), (6.7, 8.1, 1.5, 4.0)]
    gate = (3.3, 5.7, 0.6, 3.7)
    with b.at(EX - hx, EY - hy):
        b.wall("brick", 2 * hx, 0.6, e, front + [gate])
        for o in front:
            b.window(o, 3, 5, lintel="girder")
        b.door(gate, leaves=2, transom=0.7, tint=(0.75, 0.6, 0.5))
        b.box("stone", (3.0, -1.0, FOOT), (6.0, -0.15, 0.42), skip="z")
        b.box("stone", (3.0, -1.4, FOOT), (6.0, -1.0, 0.2), skip="z")
        b.gauge(2.8, 0.0, 2.2, 0.2)
        b.gauge(2.8, 0.0, 2.75, 0.14)
    with b.at(EX + hx, EY + hy, turn=180):
        o = [(0.9, 2.3, 1.5, 4.0), (6.7, 8.1, 1.5, 4.0)]
        b.wall("brick", 2 * hx, 0.6, e, o)
        for w in o:
            b.window(w, 3, 5, lintel="girder")
        # Hooded slot the ropes run through.
        b.box("plate", (2 * hx - (HX - EX) - hx - 1.1, -0.5, e - 0.5), (2 * hx - (HX - EX) - hx + 1.1, 0.1, e + 1.5), grey(0.85))
    for turn, sx in ((90, 1), (-90, -1)):
        o = [(1.0, 2.4, 1.5, 4.0), (4.4, 5.8, 1.5, 4.0)]
        with b.at(EX + sx * hx, EY - sx * hy, turn=turn):
            b.wall("brick", 2 * hy, 0.6, e, o)
            for w in o:
                b.window(w, 3, 5, lintel="girder")
            for x in (0.0, hy, 2 * hy):
                b.box("brick", (x - 0.25, -0.16, 0.6), (x + 0.25, 0.0, e), grey(0.9), skip="Y")
        b.gable("brick", EY - hy, EY + hy, e, e + 2.6, EX + sx * hx, sx)
        b.tube("metal", [(EX + sx * hx, EY, e + 1.05), (EX + sx * (hx + 0.12), EY, e + 1.05)], 0.6, 16, BRASS)
        b.tube("glass", [(EX + sx * hx, EY, e + 1.05), (EX + sx * (hx + 0.13), EY, e + 1.05)], 0.48, 16)
    b.box("stone", (EX - hx - 0.1, EY - hy - 0.12, e - 0.18), (EX + hx + 0.1, EY - hy, e), skip="Y")
    b.roof("slate", EX - hx, EX + hx, EY - hy, EY + hy, e, e + 2.6)
    lz = e + 2.25
    for s_ in (-1, 1):
        with b.at(EX - s_ * -2.6 if s_ > 0 else EX - 2.6, EY + s_ * 0.8, turn=0 if s_ < 0 else 180):
            o = (0.15, 5.05, lz + 0.1, lz + 0.75)
            b.wall("plate", 5.2, lz - 0.4, lz + 0.85, [o], reveal=0.1)
            b.window(o, 8, 1, sill=None, lintel=None, reveal=0.1)
    for s_ in (-1, 1):
        p = [(EX + s_ * 2.6, EY - 0.8, lz - 0.4), (EX + s_ * 2.6, EY + 0.8, lz - 0.4), (EX + s_ * 2.6, EY + 0.8, lz + 0.85), (EX + s_ * 2.6, EY, lz + 1.4), (EX + s_ * 2.6, EY - 0.8, lz + 0.85)]
        b.face("plate", p if s_ > 0 else p[::-1], grey(0.8))
    b.roof("corrugated", EX - 2.6, EX + 2.6, EY - 0.8, EY + 0.8, lz + 0.85, lz + 1.4, over=0.25, thick=0.06, ends="metal")
    # Steam pipes from the engine house to the shaft house.
    for i, x in enumerate((EX - 3.3, EX - 3.7)):
        y0, y1, z = EY + hy, HY - s, 3.5 + i * 0.35
        b.tube("metal", [(x, y0 - 0.1, z), (x, y1 - 1.0, z), (x + 0.4, y1 - 0.6, z), (HX - 2.6 + i * 0.3, y1 - 0.4, z), (HX - 2.3 + i * 0.3, y1 + 0.1, z)], 0.12, 8, COPPER)
        b.flanges((x, y0, z), (x, y1 - 1.0, z), 0.12, 3)
    for y in (EY + hy + 1.6, EY + hy + 4.4):
        b.box("metal", (EX - 3.6, y - 0.07, FOOT), (EX - 3.4, y + 0.07, 3.36), IRON, skip="z")
        b.box("metal", (EX - 3.95, y - 0.07, 3.28), (EX - 3.1, y + 0.07, 3.4), IRON)
    b.bracket_lamp(EX - 1.75, EY - hy, 3.6, 0.6)
    b.bracket_lamp(EX + 1.75, EY - hy, 3.6, 0.6)
    ore_heap(b, HX - 5.2, HY - 4.6, 1.7, 1.2, 8)
    return b


def floodlight(b, x, y, h, turn):
    """Lattice mast with two shaded lamps facing local -Y."""
    b.box("stone", (x - 0.5, y - 0.5, FOOT), (x + 0.5, y + 0.5, 0.3), skip="z")
    w = 0.24
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.beam("metal", (x + sx * w, y + sy * w, 0.2), (x + sx * w * 0.6, y + sy * w * 0.6, h), 0.05, 0.05, IRON)
    n = int(h / 1.3)
    for i in range(n):
        za, zb = 0.3 + (h - 0.3) * i / n, 0.3 + (h - 0.3) * (i + 1) / n
        f = 1 if i % 2 else -1
        for sx in (-1, 1):
            b.beam("metal", (x + sx * w * 0.85, y - f * w * 0.85, za), (x + sx * w * 0.8, y + f * w * 0.8, zb), 0.03, 0.03, IRON)
            b.beam("metal", (x - f * w * 0.85, y + sx * w * 0.85, za), (x + f * w * 0.8, y + sx * w * 0.8, zb), 0.03, 0.03, IRON)
    with b.at(x, y, h, turn):
        b.box("metal", (-1.0, -0.08, 0), (1.0, 0.08, 0.12), IRON)
        for sx in (-0.62, 0.62):
            with b.at(sx, -0.1, 0.42, tilt=28):
                b.tube("metal", [(0, 0.3, 0), (0, 0.1, 0), (0, -0.28, 0)], [0.14, 0.3, 0.42], 12, IRON, cap=False)
                b.tube("glass", [(0, -0.2, 0), (0, -0.23, 0)], 0.37, 12)
        b.light("flood", 0, -1.2, 0, 24)


def mine_3():
    """Grade 3: smokestack and boilers, a conveyor to a loading silo, floodlights."""
    b = Build("mine_3", 13)
    # Smokestack.
    sx, sy = EX + 8.0, EY + 1.2
    b.box("stone", (sx - 1.9, sy - 1.9, FOOT), (sx + 1.9, sy + 1.9, 0.7), skip="z")
    b.box("brick", (sx - 1.6, sy - 1.6, 0.7), (sx + 1.6, sy + 1.6, 4.2), grey(0.95), skip="z")
    b.box("stone", (sx - 1.75, sy - 1.75, 4.2), (sx + 1.75, sy + 1.75, 4.5))
    b.tube("brick", [(sx, sy, 4.5), (sx, sy, 12.0), (sx, sy, 20.5)], [1.35, 1.12, 0.92], 16, grey(0.9), cap=False)
    b.tube("brick", [(sx, sy, 20.5), (sx, sy, 21.1), (sx, sy, 21.9)], [0.92, 1.15, 1.15], 16, grey(0.45), cap=False)
    b.tube("stone", [(sx, sy, 21.9), (sx, sy, 22.15)], 1.25, 16, grey(0.5), cap=False)
    b.tube("brick", [(sx, sy, 22.15), (sx, sy, 20.5)], 0.8, 16, grey(0.1), cap=False)
    for i in range(16):
        a0, a1 = math.tau * i / 16, math.tau * (i + 1) / 16
        p = [(sx + r * math.cos(a), sy + r * math.sin(a), 22.15) for r, a in ((0.8, a0), (1.25, a0), (1.25, a1), (0.8, a1))]
        b.face("stone", p, grey(0.4))
    for z in (7.0, 10.0, 13.0, 16.0, 19.0):
        r = 1.35 - (z - 4.5) / 16 * 0.43
        b.cyl("metal", sx, sy, z, z + 0.16, r + 0.06, sides=16, tint=IRON)
    b.ladder((sx, sy - 1.62, 4.4), (sx, sy - 1.2, 21.0))
    # Two boilers between the engine house and the stack.
    for i, y in enumerate((EY - 1.9, EY + 0.2)):
        x0, x1 = EX + 4.9, sx - 1.5
        b.box("brick", (x0 - 0.1, y - 0.95, FOOT), (x1, y + 0.95, 0.9), grey(0.85), skip="z")
    for y in (EY - 1.9, EY + 0.2):
        b.tube("plate", [(EX + 4.85, y, 1.75), (sx - 1.75, y, 1.75)], 0.88, 16)
        for x in (EX + 5.2, sx - 2.1):
            b.tube("metal", [(x, y, 1.75), (x + 0.12, y, 1.75)], 0.93, 16, BRASS)
        b.cyl("metal", EX + 5.7, y, 2.5, 3.2, 0.22, sides=10, tint=BRASS)
    b.tube("metal", [(EX + 5.7, EY - 1.9, 3.1), (EX + 5.7, EY - 0.9, 3.6), (EX + 5.7, EY + 0.2, 3.1)], 0.12, 8, COPPER)
    b.tube("metal", [(EX + 5.7, EY - 0.9, 3.5), (EX + 5.7, EY - 0.9, 4.1), (EX + 4.4, EY - 0.9, 4.1)], 0.14, 8, COPPER)
    # Conveyor from the shaft house up to the silo.
    ax, bx, cy = HX + 3.1, HX + 14.0, HY
    za, zb = 2.6, 9.2
    r = 1.1
    dx, dz = bx - ax, zb - za
    p = [(ax, za), (bx, zb)]

    def at(t, off=0.0):
        return ax + dx * t, za + dz * t + off
    for s in (-1, 1):
        n = 6
        for i in range(n):
            (xa, z1), (xb, z2) = at(i / n), at((i + 1) / n)
            y = cy + s * r
            q = [(xa, y, z1), (xb, y, z2), (xb, y, z2 + 1.95), (xa, y, z1 + 1.95)]
            b.face("corrugated", q if s < 0 else q[::-1], grey(0.95), (0, 0, 1))
            b.beam("metal", (xa, y + s * 0.05, z1 - 0.1), (xa, y + s * 0.05, z1 + 2.0), 0.1, 0.12, RED)
            wx = (xa + xb) / 2
            wz = (z1 + z2) / 2 + 0.95
            h = dz / dx * 0.45
            q = [(wx - 0.45, y + s * 0.03, wz - h), (wx + 0.45, y + s * 0.03, wz + h), (wx + 0.45, y + s * 0.03, wz + h + 0.55), (wx - 0.45, y + s * 0.03, wz - h + 0.55)]
            uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
            b.face("glass", q if s < 0 else q[::-1], grey(0.85), uv=uv if s < 0 else uv[::-1])
        b.girder((ax, cy + s * r, za - 0.2), (bx, cy + s * r, zb - 0.2), 0.34, RED)
    b.face("plate", [(ax, cy + r, za), (bx, cy + r, zb), (bx, cy - r, zb), (ax, cy - r, za)], grey(0.5))
    for s in (-1, 1):
        lo = ((ax - 0.1, cy + s * 1.35, za + 1.85), (bx + 0.2, cy + s * 1.35, zb + 1.85))
        hi = ((ax - 0.1, cy, za + 2.45), (bx + 0.2, cy, zb + 2.45))
        if s > 0:
            lo, hi = lo[::-1], hi[::-1]
        b.slope("corrugated", lo, hi, 0.05)
    for t in (0.36, 0.72):
        x, z = at(t, -0.35)
        for s in (-1, 1):
            b.beam("metal", (x, cy + s * 1.9, FOOT), (x, cy + s * 0.95, z), 0.2, 0.2, RED)
        for k in (0.45, 0.8):
            zz = z * k
            half = 1.9 - 0.95 * (zz - FOOT) / (z - FOOT)
            b.beam("metal", (x, cy - half, zz), (x, cy + half, zz), 0.12, 0.12, RED)
        b.beam("metal", (x, cy - 1.45, 0.2), (x, cy + 1.2, z * 0.8), 0.07, 0.07, IRON)
        b.beam("metal", (x, cy + 1.45, 0.2), (x, cy - 1.2, z * 0.8), 0.07, 0.07, IRON)
    # Silo on legs, with a chute over a wagon track.
    qx = bx + 2.0
    b.cyl("plate", qx, cy, 5.2, 11.4, 2.3, sides=16)
    b.tube("metal", [(qx, cy, 11.4), (qx, cy, 11.7), (qx, cy, 12.9), (qx, cy, 13.3)], [2.5, 2.4, 0.5, 0.45], 16, IRON)
    b.tube("plate", [(qx, cy, 3.3), (qx, cy, 5.2)], [0.6, 2.3], 16, grey(0.8))
    b.cyl("metal", qx, cy, 2.75, 3.35, 0.62, 0.55, 10, BRASS)
    for z in (5.15, 7.2, 9.2, 11.3):
        b.cyl("metal", qx, cy, z, z + 0.14, 2.37, sides=16, tint=IRON)
    for sx_ in (-1, 1):
        for sy_ in (-1, 1):
            x, y = qx + sx_ * 1.75, cy + sy_ * 1.75
            b.box("stone", (x - 0.45, y - 0.45, FOOT), (x + 0.45, y + 0.45, 0.35), skip="z")
            b.girder((x, y, 0.3), (x, y, 5.6), 0.3, RED)
        b.beam("metal", (qx + sx_ * 1.75, cy - 1.75, 3.2), (qx + sx_ * 1.75, cy + 1.75, 5.0), 0.09, 0.09, IRON)
        b.beam("metal", (qx + sx_ * 1.75, cy + 1.75, 3.2), (qx + sx_ * 1.75, cy - 1.75, 5.0), 0.09, 0.09, IRON)
    b.ladder((qx, cy - 2.45, 0.2), (qx, cy - 2.45, 12.0))
    b.gauge(qx + 0.9, cy - 2.12, 6.4, 0.28)
    rail_track(b, qx, cy + 7.0, cy - 13.0)
    cart(b, qx, cy)
    cart(b, qx, cy - 5.6)
    cart(b, qx, cy - 8.0, True)
    floodlight(b, PX + 4.6, -4.2, 9.0, 35)
    floodlight(b, qx - 3.4, cy - 7.5, 9.5, -25)
    kx, ky = EX - 6.1, EY + 1.6
    condenser(b, kx, ky)
    b.tube("metal", [(kx, ky, 3.0), (kx, ky, 3.3), (kx + 0.3, ky, 3.45), (EX - 4.4, ky, 3.45)], 0.09, 8, COPPER)
    return b


def condenser(b, kx, ky):
    """Violet Aether column in a brass cage."""
    b.box("stone", (kx - 0.9, ky - 0.9, FOOT), (kx + 0.9, ky + 0.9, 0.4), skip="z")
    b.cyl("metal", kx, ky, 0.4, 0.75, 0.7, 0.62, 12, BRASS)
    b.cyl("aether", kx, ky, 0.75, 2.25, 0.42, sides=12)
    b.cyl("metal", kx, ky, 2.25, 2.6, 0.62, 0.7, 12, BRASS)
    b.light("aether", kx - 0.9, ky - 0.9, 1.6, 9)
    b.tube("metal", [(kx, ky, 2.6), (kx, ky, 2.8), (kx, ky, 3.05)], [0.55, 0.3, 0.1], 12, COPPER)
    for i in range(6):
        a = math.tau * i / 6
        b.cyl("metal", kx + 0.56 * math.cos(a), ky + 0.56 * math.sin(a), 0.7, 2.3, 0.045, sides=6, tint=BRASS)


def run(targets):
    """Builds and exports the targets named after "--", or all of them."""
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in names or targets:
        root = targets[name]().finish()
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(OUT, name + ".glb")), use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
        tris = {c.name[len(name) + 1:]: sum(len(p.vertices) - 2 for p in c.data.polygons) for c in root.children if c.type == "MESH"}
        print(name, sum(tris.values()), tris)


if __name__ == "__main__":
    run({f.__name__: f for f in (house_a, mine_1, mine_2, mine_3)})
