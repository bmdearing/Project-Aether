"""The aqueduct railway: tall stone viaducts that carry trains over the country, and what runs on them. Original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_rail.py -- [name ...]
Writes assets/models/doodads/rail/<name>.glb. Built from building_kit.py, textures from building_textures.py and
rail_textures.py. The line runs along X, z 0 is the bed the track lies on; tracks lie TRACK to either side with the
Aether conduit that feeds the trains between them. levels/world/WorldRail.gd chains the pieces and has the same numbers.

rail_half    half of a wide arch, SPAN long: its pier at -X, its crown at +X. Two make one arch
rail_span    one whole arch in SPAN, where an odd one is left over
rail_pier    PIER of pier, z 0 its top (TOP under the bed); each one below is wider by BATTER
rail_post    pilaster and parapet post over a pier; rail_post_lamp carries a lamp
rail_joint   parapet post over a bend in the middle of an arch
rail_end     closes a line's last joint
rail_track   PIECE of track, z 0 on the bed, its middle on X
rail_station stands in place of three spans, ground HIGH under the bed; its front (stairs) faces -Y
rail_engine, rail_coach  front +X, z 0 on the bed, middle on the track
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from building_kit import *  # noqa: E402,F403

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "doodads", "rail")
SPAN, TOP, PIECE, TRACK, HIGH = 16.0, 9.0, 4.0, 2.4, 8.0
PIER, BATTER = 24.0, (1.12, 1.05)       # along the line, across it
HALF = 5.6          # half the viaduct's width
RAIL = 0.42         # top of the rails over the bed
DARK = (0.62, 0.64, 0.68)
GREEN = (0.72, 1.0, 0.88)
CREAM = (1.0, 0.90, 0.70)
PANE = (0.32, 0.12, 0.68, 0.62)       # the part of the glass sheet without curtains


# ---------------------------------------------------------------- viaduct
WALL, THICK, CROWN = HALF - 0.5, 1.5, -1.6      # spandrels' half width, half a pier, top of the arches


def arch(b, x0, x1, half_arch):
    """Plain spandrels over an elliptical opening from x0 to x1 (or to its crown at x1), one flat ring round it."""
    n = 10 if half_arch else 14
    mid, r = (x1, x1 - x0) if half_arch else ((x0 + x1) / 2, (x1 - x0) / 2)
    sweep = math.pi / (2 if half_arch else 1)
    rise = CROWN + TOP

    def at(i, grow=0.0):
        t = sweep * i / n
        return mid - (r + grow) * math.cos(t), -TOP + (rise + grow) * math.sin(t)
    for s in (-1, 1):
        def f(mat, pts, tint, y):
            pts = [(x, y, z) for x, z in pts]
            b.face(mat, pts if s < 0 else pts[::-1], tint)
        for i in range(n):
            (xa, za), (xb, zb) = at(i), at(i + 1)
            f("cutstone", [(xa, za), (xb, zb), (xb, -0.9), (xa, -0.9)], grey(0.98), s * WALL)
            (xc, zc), (xd, zd) = at(i, 0.55), at(i + 1, 0.55)
            f("stone", [(xa, za), (xb, zb), (xd, zd), (xc, zc)], grey(1.08), s * (WALL + 0.1))
            q = [(xc, s * (WALL + 0.1), zc), (xd, s * (WALL + 0.1), zd), (xd, s * WALL, zd), (xc, s * WALL, zc)]
            b.face("stone", q if s < 0 else q[::-1], grey(1.05))
    for i in range(n):
        (xa, za), (xb, zb) = at(i), at(i + 1)
        w = WALL + 0.1
        b.face("cutstone", [(xa, w, za), (xb, w, zb), (xb, -w, zb), (xa, -w, za)], grey(0.78))


def deck(b):
    """Cornice, parapets, the bed and the conduit."""
    w = SPAN / 2
    for s in (-1, 1):
        y0, y1 = sorted((s * (HALF - 0.55), s * HALF))
        b.box("stone", (-w, min(s * 4.4, s * (HALF + 0.22)), -0.9), (w, max(s * 4.4, s * (HALF + 0.22)), -0.45), grey(1.08), skip="xX")
        b.box("cutstone", (-w, y0, -0.45), (w, y1, 1.0), grey(1.0), skip="xXz")
        b.box("stone", (-w, y0 - 0.1, 1.0), (w, y1 + 0.1, 1.2), grey(1.1), skip="xX")
    b.face("setts", [(-w, -5.1, 0), (w, -5.1, 0), (w, 5.1, 0), (-w, 5.1, 0)], grey(0.6))
    conduit(b, -w, w)


def pier_head(b, s):
    """Half a pier's width of wall from the springing up, and its cap, at the span's s end."""
    x0, x1 = sorted((s * SPAN / 2, s * (SPAN / 2 - THICK)))
    b.box("cutstone", (x0, -WALL, -TOP), (x1, WALL, -0.9), grey(0.98), skip="xXzZ")
    c0, c1 = sorted((s * SPAN / 2, s * (SPAN / 2 - THICK - 0.25)))
    b.box("stone", (c0, -WALL - 0.25, -TOP - 0.55), (c1, WALL + 0.25, -TOP), grey(1.05), skip="X" if s > 0 else "x")


def rail_half():
    b = Build("rail_half", 11)
    deck(b)
    pier_head(b, -1)
    arch(b, -SPAN / 2 + THICK, SPAN / 2, True)
    return b


def rail_span():
    b = Build("rail_span", 11)
    deck(b)
    pier_head(b, -1)
    pier_head(b, 1)
    arch(b, -SPAN / 2 + THICK, SPAN / 2 - THICK, False)
    return b


def rail_pier():
    b = Build("rail_pier", 12)
    x0, y0 = THICK, WALL - 0.1
    x1, y1 = x0 * BATTER[0], y0 * BATTER[1]
    top = [(-x0, -y0), (x0, -y0), (x0, y0), (-x0, y0)]
    low = [(-x1, -y1), (x1, -y1), (x1, y1), (-x1, y1)]
    for i in range(4):
        j = (i + 1) % 4
        b.face("cutstone", [(*low[i], -PIER), (*low[j], -PIER), (*top[j], 0), (*top[i], 0)], grey(0.95))
    return b


def conduit(b, x0, x1):
    """Copper trough of Aether between the tracks; the trains' shoes run along its lips."""
    for s in (-1, 1):
        a, c = sorted((s * 0.3, s * 0.42))
        b.box("metal", (x0, a, 0), (x1, c, 0.46), COPPER, skip="xXz", spread=0)
    b.face("aether", [(x0, -0.3, 0.36), (x1, -0.3, 0.36), (x1, 0.3, 0.36), (x0, 0.3, 0.36)],
           uv=[(x0 / 2, 0.2), (x1 / 2, 0.2), (x1 / 2, 0.8), (x0 / 2, 0.8)])
    n = round((x1 - x0) / 4)
    for i in range(n):
        x = x0 + 2 + i * 4
        b.box("metal", (x - 0.12, -0.52, 0), (x + 0.12, 0.52, 0.3), IRON, skip="z")
        b.box("metal", (x - 0.05, -0.42, 0.44), (x + 0.05, 0.42, 0.5), BRASS)


def rail_post(lamp=False):
    b = Build("rail_post_lamp" if lamp else "rail_post", 13)
    for s in (-1, 1):
        a, c = sorted((s * (WALL - 0.3), s * (WALL + 0.22)))
        b.box("cutstone", (-0.8, a, -TOP), (0.8, c, -0.9), grey(0.95), skip="zZ")
        a, c = sorted((s * (HALF - 0.68), s * (HALF + 0.42)))
        b.box("cutstone", (-0.62, a, -1.3), (0.62, c, 1.5), grey(1.0), skip="z")
        b.box("stone", (-0.76, a - 0.12, 1.5), (0.76, c + 0.12, 1.74), grey(1.1))
        if lamp:
            y = s * (HALF - 0.13)
            b.cyl("metal", 0, y, 1.74, 1.95, 0.24, 0.16, 8, IRON)
            b.cyl("metal", 0, y, 1.95, 4.5, 0.07, 0.05, 6, IRON)
            b.beam("metal", (0, y, 4.45), (0, y - s * 0.85, 4.75), 0.06, 0.06, IRON)
            b.beam("metal", (0, y, 3.8), (0, y - s * 0.6, 4.62), 0.04, 0.04, IRON)
            b.lamp(0, y - s * 0.8, 4.72, "aether" if s > 0 else "glass", 0.12, 0.2)
    # the joint in the bed
    b.box("stone", (-0.3, -5.1, -0.5), (0.3, 5.1, 0.02), grey(0.7), skip="xXyYz")
    return b


def rail_joint():
    b = Build("rail_joint", 14)
    for s in (-1, 1):
        a, c = sorted((s * (HALF - 0.68), s * (HALF + 0.3)))
        b.box("cutstone", (-0.45, a, CROWN - 0.05), (0.45, c, 1.3), grey(1.0))
    b.box("stone", (-0.3, -5.1, -0.5), (0.3, 5.1, 0.02), grey(0.7), skip="xXyYz")
    return b


def rail_track():
    """Rails on timber sleepers in ballast."""
    b = Build("rail_track", 15)
    w = PIECE / 2
    sec = [(-1.5, 0.02), (-1.2, 0.17), (1.2, 0.17), (1.5, 0.02)]
    for (y0, z0), (y1, z1) in zip(sec, sec[1:]):
        b.face("ballast", [(-w, y0, z0), (w, y0, z0), (w, y1, z1), (-w, y1, z1)], grey(0.95))
    for i in range(5):
        x = -w + 0.4 + i * 0.8
        b.box("timber", (x - 0.13, -1.12, 0.12), (x + 0.13, 1.12, 0.25), (0.62, 0.55, 0.5), skip="z")
        for s in (-1, 1):
            b.box("metal", (x - 0.1, s * 0.76 - 0.15, 0.25), (x + 0.1, s * 0.76 + 0.15, 0.275), IRON, skip="z")
    for s in (-1, 1):
        y = s * 0.76
        b.box("rust", (-w, y - 0.075, 0.27), (w, y + 0.075, 0.3), (0.8, 0.75, 0.75), skip="xXz")
        b.box("rust", (-w, y - 0.018, 0.3), (w, y + 0.018, 0.37), (0.7, 0.66, 0.66), skip="xXzZ")
        b.box("railhead", (-w, y - 0.038, 0.37), (w, y + 0.038, RAIL), grey(1.0), skip="xX", spread=0)
    return b


def rail_end():
    """Where a line stops: a wall over the last joint and a buffer stop on each track. The line comes from -X."""
    b = Build("rail_end", 16)
    b.box("cutstone", (-0.5, -HALF, -46), (0.9, HALF, 1.5), grey(0.95), skip="z")
    b.box("stone", (-0.7, -HALF - 0.2, 1.5), (1.1, HALF + 0.2, 1.8), grey(1.1))
    b.box("stone", (-0.55, -HALF - 0.25, -0.9), (1.15, HALF + 0.25, -0.45), grey(1.08))
    for y in (-TRACK, TRACK):
        for s in (-1, 1):
            b.beam("metal", (-3.4, y + s * 0.76, RAIL), (-1.5, y + s * 0.76, 1.5), 0.14, 0.14, RED)
            b.beam("metal", (-0.6, y + s * 0.76, RAIL), (-1.5, y + s * 0.76, 1.5), 0.14, 0.14, RED)
            b.tube("metal", [(-1.7, y + s * 0.95, 1.2), (-2.1, y + s * 0.95, 1.2)], 0.22, 10, STEEL)
        b.box("timber", (-1.75, y - 1.3, 1.0), (-1.45, y + 1.3, 1.45), (1.0, 0.8, 0.6))
        b.lamp(-1.4, y, 2.3, "glass", 0.05, 0.14)
        b.beam("metal", (-1.4, y, 1.4), (-1.4, y, 2.3), 0.05, 0.05, IRON)
    return b


# ---------------------------------------------------------------- rolling stock

def wheel(b, x, s, r=0.46):
    y = s * 0.76
    z = RAIL + r
    b.tube("metal", [(x, y - s * 0.02, z), (x, y + s * 0.1, z)] if s > 0 else [(x, y - 0.1, z), (x, y + 0.02, z)], r, 18, STEEL)
    b.ring("metal", (x, y + s * 0.12, z), (0, 1, 0), r * 0.98, 0.07, 18, IRON)
    b.tube("metal", [(x, y + s * 0.1, z), (x, y + s * 0.2, z)] if s > 0 else [(x, y - 0.2, z), (x, y - 0.1, z)], 0.12, 8, BRASS)


def bogie(b, cx, r=0.46, axles=(-1.0, 1.0)):
    for x in axles:
        for s in (-1, 1):
            wheel(b, cx + x, s, r)
        b.tube("metal", [(cx + x, -0.8, RAIL + r), (cx + x, 0.8, RAIL + r)], 0.06, 6, IRON, cap=False)
    a, c = cx + axles[0] - 0.65, cx + axles[-1] + 0.65
    for s in (-1, 1):
        y0, y1 = sorted((s * 1.0, s * 1.12))
        b.box("plate", (a, y0, RAIL + r - 0.05), (c, y1, RAIL + r + 0.26), DARK)
        for x in axles:
            b.box("metal", (cx + x - 0.2, y0 - 0.05, RAIL + r - 0.2), (cx + x + 0.2, y1 + 0.05, RAIL + r + 0.16), IRON)
        for x in ((axles[0] + axles[-1]) / 2 - 0.22, (axles[0] + axles[-1]) / 2, (axles[0] + axles[-1]) / 2 + 0.22):
            b.cyl("metal", cx + x, s * 1.06, RAIL + r + 0.26, RAIL + r + 0.52, 0.08, None, 6, STEEL)
    # shoe on the conduit's lip
    b.beam("metal", (cx, -0.9, 0.75), (cx, -2.02, 0.66), 0.09, 0.06, COPPER)
    b.beam("metal", (cx, 0.9, 0.75), (cx, 2.02, 0.66), 0.09, 0.06, COPPER)


def hull(b, mat, rings, tint=WHITE, smooth=True, caps=(False, False)):
    """Skin over cross-sections: each ring is (x, [(y, z), ...]) going up the -Y side, over and down."""
    for (x0, r0), (x1, r1) in zip(rings, rings[1:]):
        for i in range(len(r0) - 1):
            p = [(x0, *r0[i]), (x1, *r1[i]), (x1, *r1[i + 1]), (x0, *r0[i + 1])]
            along = (0, r0[i + 1][0] - r0[i][0], r0[i + 1][1] - r0[i][1])
            b.face(mat, p, tint, along, smooth=smooth)
    if caps[0]:
        b.face(mat, [(rings[0][0], y, z) for y, z in rings[0][1]][::-1], tint)
    if caps[1]:
        b.face(mat, [(rings[-1][0], y, z) for y, z in rings[-1][1]], tint)


def section(half, floor, side, top, n=8):
    """Tumblehome sides under a rounded roof."""
    pts = [(-half, floor), (-half, (floor + side) / 2), (-half * 0.985, side)]
    for i in range(1, n):
        a = math.pi * i / n
        pts.append((-half * 0.985 * math.cos(a), side + (top - side) * math.sin(a) ** 0.8))
    return pts + [(half * 0.985, side), (half, (floor + side) / 2), (half, floor)]


def rail_engine():
    """Aether-fed diesel: a long riveted hood behind a ram prow, cab at the back, 14 m."""
    b = Build("rail_engine", 21)
    # frame
    b.box("plate", (-6.8, -1.35, 0.95), (6.2, 1.35, 1.25), DARK)
    for s in (-1, 1):
        a, c = sorted((s * 1.35, s * 1.5))
        b.box("metal", (-6.8, a, 1.02), (5.9, c, 1.2), RED)
    bogie(b, -4.4, 0.5, (-1.25, 0.0, 1.25))
    bogie(b, 3.4, 0.5, (-1.25, 0.0, 1.25))
    # tanks between the bogies
    for s in (-1, 1):
        y = s * 0.95
        b.tube("plate", [(-2.2, y, 0.78), (1.2, y, 0.78)], 0.3, 10, DARK)
        b.flanges((-2.2, y, 0.78), (1.2, y, 0.78), 0.23, 4)
    # hood, stepping down into the prow
    hood = lambda k, t: section(1.3 * k, 1.25, 2.75 * t, 3.55 * t, 8)
    hull(b, "plate", [(-2.6, hood(1, 1)), (3.6, hood(1, 1))], GREEN)
    hull(b, "plate", [(3.6, hood(1, 1)), (4.7, hood(0.97, 0.96)), (5.6, hood(0.86, 0.86)), (6.3, hood(0.66, 0.74))], GREEN, caps=(False, True))
    for x in (-2.55, -0.9, 0.75, 2.4, 3.6):          # brass bands
        k = section(1.325, 1.25, 2.76, 3.585, 8)
        hull(b, "metal", [(x - 0.05, k), (x + 0.05, k)], BRASS, smooth=False)
    # ram: a plough of steel bars
    for i in range(9):
        y = -1.28 + i * 0.32
        tip = 7.45 - abs(y) * 0.95
        b.beam("metal", (6.0 - abs(y) * 0.3, y, 1.7), (tip, y * 0.92, 0.5), 0.1, 0.1, STEEL)
    for z, k in ((0.52, 1.0), (1.08, 0.5)):
        for s in (-1, 1):
            b.beam("metal", (6.0 + 1.42 * k, 0, z), (6.0 + 0.2 * k, s * 1.3, z), 0.12, 0.12, STEEL)
    b.box("metal", (5.6, -1.35, 1.0), (6.05, 1.35, 1.35), RED)
    for s in (-1, 1):
        b.tube("metal", [(6.05, s * 0.95, 1.18), (6.5, s * 0.95, 1.18)], 0.09, 8, STEEL)
        b.tube("metal", [(6.5, s * 0.95, 1.18), (6.58, s * 0.95, 1.18)], 0.24, 12, STEEL)
    # headlight in a brass drum, and two marker lamps
    b.tube("metal", [(5.7, 0, 2.55), (6.62, 0, 2.55)], [0.5, 0.46], 16, BRASS)
    b.ring("metal", (6.64, 0, 2.55), (1, 0, 0), 0.52, 0.1, 16, BRASS)
    b.tube("glass", [(6.6, 0, 2.55), (6.66, 0, 2.55)], 0.38, 14)
    for s in (-1, 1):
        b.tube("metal", [(6.0, s * 0.78, 1.72), (6.42, s * 0.78, 1.72)], 0.17, 10, BRASS)
        b.tube("glass", [(6.41, s * 0.78, 1.72), (6.45, s * 0.78, 1.72)], 0.13, 10)
    b.light("flood", 7.6, 0, 2.55, 26)
    # Aether coils glowing through louvres along the hood
    for s in (-1, 1):
        for i in range(3):
            x = -1.75 + i * 1.65
            y = s * 1.31
            p = [(x - 0.55, y, 1.75), (x + 0.55, y, 1.75), (x + 0.55, y, 2.45), (x - 0.55, y, 2.45)]
            b.face("aether", p if s < 0 else p[::-1], uv=[(0.1, 0.1), (0.9, 0.1), (0.9, 0.9), (0.1, 0.9)])
            for k in range(6):
                z = 1.75 + k * 0.14
                a, c = sorted((y - s * 0.02, y + s * 0.07))
                b.box("metal", (x - 0.6, a, z - 0.03), (x + 0.6, c, z + 0.03), IRON)
            for xx in (x - 0.6, x + 0.6):
                a, c = sorted((y - s * 0.02, y + s * 0.09))
                b.box("metal", (xx - 0.05, a, 1.68), (xx + 0.05, c, 2.55), BRASS)
        # exhaust pipe down the flank into a stack
        y = s * 1.42
        b.tube("metal", [(4.3, s * 1.1, 1.6), (4.1, y, 1.52), (-2.2, y, 1.52), (-2.45, s * 1.35, 1.65)], 0.1, 8, COPPER)
        b.flanges((3.9, y, 1.52), (-2.1, y, 1.52), 0.1, 6)
        # handrail
        b.tube("metal", [(3.4, s * 1.36, 2.72), (-2.5, s * 1.36, 2.72)], 0.025, 5, BRASS)
    # stacks and fan housings on top
    for x in (3.0, 2.2):
        b.cyl("metal", x, 0, 3.4, 4.15, 0.24, 0.2, 12, IRON)
        b.ring("metal", (x, 0, 4.12), (0, 0, 1), 0.27, 0.08, 12, BRASS)
        b.cyl("rust", x, 0, 4.0, 4.05, 0.18, None, 12, (0.2, 0.17, 0.16))
    for x in (0.6, -1.2):
        b.cyl("plate", x, 0, 3.35, 3.72, 0.62, 0.58, 16, DARK)
        b.ring("metal", (x, 0, 3.72), (0, 0, 1), 0.62, 0.09, 16, STEEL)
        for i in range(6):
            a = math.tau * i / 6
            b.beam("metal", (x, 0, 3.75), (x + math.cos(a) * 0.55, math.sin(a) * 0.55, 3.75), 0.1, 0.02, STEEL)
    # cab
    with b.at():
        rf = section(1.48, 1.25, 3.2, 3.95, 8)
        roof = rf[2:-2]
        for s in (-1, 1):
            with b.at(-5.9 if s < 0 else -2.6, s * 1.48, 0, 0 if s < 0 else 180):
                o = [(0.35, 1.2, 2.2, 3.05), (1.45, 2.3, 2.2, 3.05)]
                b.wall("plate", 3.3, 1.25, 3.2, o, 0.1)
                for q in o:
                    b.window(q, 1, 1, BRASS, None, None, 0.1)
                b.box("metal", (0, -0.05, 1.95), (3.3, 0.0, 2.05), BRASS, skip="Y")
                b.box("metal", (2.55, -0.04, 1.3), (2.62, 0.0, 3.1), IRON)
                b.box("metal", (3.1, -0.04, 1.3), (3.17, 0.0, 3.1), IRON)
        hull(b, "plate", [(-6.15, roof), (-2.35, roof)], DARK, caps=(True, True))
        b.face("plate", [(-6.15, -1.46, 3.2), (-6.15, 1.46, 3.2), (-2.35, 1.46, 3.2), (-2.35, -1.46, 3.2)], grey(0.5))
        b.box("plate", (-5.95, -1.46, 1.25), (-5.85, 1.46, 3.2), GREEN)
        b.box("plate", (-2.65, -1.46, 1.25), (-2.55, 1.46, 3.2), GREEN)
        for y in (-1.05, 1.05):
            b.box("glass", (-2.56, y - 0.28, 2.85), (-2.5, y + 0.28, 3.15))
    # back platform and buffers
    b.box("plate", (-6.95, -1.35, 0.95), (-5.95, 1.35, 1.25), DARK)
    b.rail_guard([(-6.85, -1.3, 1.25), (-6.85, -0.45, 1.25)], 0.95, BRASS)
    b.rail_guard([(-6.85, 0.45, 1.25), (-6.85, 1.3, 1.25)], 0.95, BRASS)
    b.box("metal", (-7.35, -0.12, 0.92), (-6.95, 0.12, 1.12), IRON)
    for s in (-1, 1):
        b.beam("metal", (-3.1, s * 1.52, 0.55), (-3.1, s * 1.52, 1.25), 0.45, 0.06, IRON)
    return b


COACH_FLOOR = 1.3


def rail_coach():
    """Saloon carriage, 14 m, open windows: you ride inside it."""
    b = Build("rail_coach", 22)
    f, side, half, x0, x1 = COACH_FLOOR, 3.35, 1.48, -6.6, 6.6
    b.box("plate", (x0 - 0.35, -1.3, 0.98), (x1 + 0.35, 1.3, 1.22), DARK)
    bogie(b, -4.5)
    bogie(b, 4.5)
    for s in (-1, 1):
        b.tube("plate", [(-2.6, s * 0.85, 0.72), (0.4, s * 0.85, 0.72)], 0.24, 10, DARK)
        b.box("plate", (1.0, min(s * 0.6, s * 1.15), 0.5), (2.6, max(s * 0.6, s * 1.15), 0.98), DARK)
    # openings: door at each end, six windows
    w = x1 - x0
    opens = [(2.1 + i * 1.55, 3.25 + i * 1.55, 2.12, 3.1) for i in range(6)]
    doors = [(0.45, 1.35, f, 3.15), (w - 1.35, w - 0.45, f, 3.15)]
    for s in (-1, 1):
        with b.at(x0 if s < 0 else x1, s * half, 0, 0 if s < 0 else 180):
            b.wall("coachwork", w, 1.12, side, opens + doors, 0.07, foot=0.8, head=0.85)
            for a, c, d, e in opens:              # brass frames
                for lo, hi in (((a - 0.05, -0.03, d - 0.06), (c + 0.05, 0.14, d)), ((a - 0.05, -0.03, e), (c + 0.05, 0.14, e + 0.05)),
                               ((a - 0.05, -0.03, d), (a, 0.14, e)), ((c, -0.03, d), (c + 0.05, 0.14, e)), ((a, 0.02, e - 0.27), (c, 0.06, e - 0.23))):
                    b.box("metal", lo, hi, BRASS)
            for a, c, d, e in doors:
                z = 2.15
                b.box("coachwork", (a, 0.02, d - 0.15), (c, 0.08, z), (0.75, 0.6, 0.55))
                b.box("coachwork", (a, 0.02, e - 0.12), (c, 0.08, e), (0.75, 0.6, 0.55))
                b.box("coachwork", (a, 0.02, z), (a + 0.12, 0.08, e - 0.12), (0.75, 0.6, 0.55))
                b.box("coachwork", (c - 0.12, 0.02, z), (c, 0.08, e - 0.12), (0.75, 0.6, 0.55))
                b.box("metal", (c - 0.18, -0.05, 2.0), (c - 0.05, 0.02, 2.07), BRASS)
                for lo, hi in (((a - 0.07, 0.03, d), (a + 0.03, 0.14, e)), ((c - 0.03, 0.03, d), (c + 0.07, 0.14, e)), ((a - 0.07, 0.03, e - 0.03), (c + 0.07, 0.14, e + 0.07))):
                    b.box("lumber", lo, hi, (0.7, 0.5, 0.36))      # architrave inside
                b.box("metal", (a - 0.05, -0.3, 0.72), (c + 0.05, 0.1, 0.78), IRON)
                b.box("metal", (a - 0.14, -0.06, 1.4), (a - 0.1, -0.02, 2.7), BRASS)
            b.box("metal", (0, -0.03, 2.0), (w, 0.0, 2.05), BRASS, skip="Y")
            b.box("metal", (0, -0.05, 1.12), (w, 0.0, 1.2), BRASS, skip="Y")
            # lining inside
            y = 0.1
            xs = sorted({0.0, w, *(v for o in opens + doors for v in o[:2])})
            zs = sorted({f, side, *(v for o in opens + doors for v in o[2:])})
            for a, c in zip(xs, xs[1:]):
                for d, e in zip(zs, zs[1:]):
                    if not any(o[0] < (a + c) / 2 < o[1] and o[2] < (d + e) / 2 < o[3] for o in opens + doors):
                        b.face("panel", [(c, y, d), (a, y, d), (a, y, e), (c, y, e)], grey(0.95))
            b.tube("metal", [(1.6, 0.34, 3.2), (w - 1.6, 0.34, 3.2)], 0.018, 5, BRASS)      # luggage rail
            b.box("lumber", (1.6, 0.12, 3.12), (w - 1.6, 0.34, 3.15), (0.7, 0.5, 0.36))
    ends = section(half, 1.12, side, 4.0, 8)
    roof = ends[2:-2]
    hull(b, "plate", [(x0 - 0.3, roof), (x1 + 0.3, roof)], DARK)
    ceil = [(y * 0.955, z - 0.07) for y, z in roof][::-1]
    hull(b, "panel", [(x0, ceil), (x1, ceil)], CREAM)
    for x in (x0 - 0.3, -3.3, 0, 3.3, x1 + 0.3):
        k = [(y * 1.012, z + 0.02) for y, z in roof]
        hull(b, "metal", [(x - 0.05, k), (x + 0.05, k)], BRASS, smooth=False)
    for x in (-4.6, -1.6, 1.6, 4.6):                # roof vents
        b.cyl("metal", x, 0, 3.95, 4.18, 0.16, None, 10, IRON)
        b.cyl("metal", x, 0, 4.18, 4.26, 0.27, 0.12, 10, COPPER)
    # ends with a gangway door
    for s in (-1, 1):
        x = x0 if s < 0 else x1
        pts = [(x, y, z) for y, z in ends]
        for k, out in ((x, s), (x - s * 0.1, -s)):
            q = [(k, y, z) for y, z in ends]
            b.face("coachwork" if out == s else "panel", q if out > 0 else q[::-1], grey(0.95))
            a, c = sorted((k, k + out * 0.05))
            b.box("coachwork", (a, -0.42, f), (c, 0.42, 3.2), (0.7, 0.55, 0.5))
            a, c = sorted((k + out * 0.03, k + out * 0.07))
            b.box("glass", (a, -0.26, 2.3), (c, 0.26, 3.0))
            b.box("metal", (min(k, k + out * 0.09), 0.28, 2.02), (max(k, k + out * 0.09), 0.36, 2.12), BRASS)
        a, c = sorted((x + s * 0.02, x + s * 0.42))
        b.box("sack", (a, -0.62, 1.2), (c, 0.62, 3.35), (0.25, 0.24, 0.24))
        a, c = sorted((x + s * 0.35, x + s * 0.75))
        b.box("metal", (a, -0.12, 0.92), (c, 0.12, 1.12), IRON)
    # inside: floor, facing benches, lamps
    b.face("lumber", [(x0, -1.4, f), (x1, -1.4, f), (x1, 1.4, f), (x0, 1.4, f)], (0.62, 0.45, 0.34), (1, 0, 0))
    b.face("sack", [(x0 + 0.2, -0.36, f + 0.012), (x1 - 0.2, -0.36, f + 0.012), (x1 - 0.2, 0.36, f + 0.012), (x0 + 0.2, 0.36, f + 0.012)], (0.62, 0.14, 0.12))
    for s in (-1, 1):
        y0, y1 = sorted((s * 0.5, s * 1.34))
        for i in range(7):
            x = -4.65 + i * 1.55
            b.box("panel", (x - 0.05, y0, f), (x + 0.05, y1, f + 1.0), grey(0.8))
            b.box("metal", (x - 0.07, y0, f + 1.0), (x + 0.07, y1, f + 1.05), BRASS)
            for d in (-1, 1):
                if (i == 0 and d < 0) or (i == 6 and d > 0):
                    continue
                a, c = sorted((x + d * 0.05, x + d * 0.16))
                b.box("hide", (a, y0 + 0.04, f + 0.45), (c, y1 - 0.02, f + 0.96), (0.62, 0.22, 0.16))
                a, c = sorted((x + d * 0.05, x + d * 0.52))
                b.box("hide", (a, y0 + 0.02, f + 0.32), (c, y1 - 0.02, f + 0.46), (0.68, 0.24, 0.17))
                b.box("panel", (a, y0 + 0.04, f), (c - d * 0.04 if d > 0 else c, y1 - 0.04, f + 0.32), grey(0.55))
    for x in (-3.9, 0.0, 3.9):
        b.lamp(x, 0, 3.9, "glass", 0.12, 0.11)
    return b


# ---------------------------------------------------------------- station

LONG = 24.0         # half its length: three spans
FRONT, BACK = -10.0, 8.6
EDGE = 4.05         # platform edges
FLOOR = 1.15        # platform over the bed
STAIR = (19.0, 1.4)     # where the stairs start and end along X; WorldRail lays a ramp over them


def rail_station():
    b = Build("rail_station", 31)
    L, G = LONG, -HIGH
    top = FLOOR - 0.5
    # ---- the building underneath: brick over a stone base, arched bays between piers
    bays = [-21, -15, -9, -3, 3, 9, 15, 21]

    def face_wall(width, outer, doors=()):
        """Bays 6 m wide: tall windows over low ones, or a door."""
        o = []
        for i in range(round(width / 6)):
            c = 3 + i * 6
            if i in doors:
                o.append((c - 1.2, c + 1.2, G, G + 3.3))
            else:
                o.append((c - 0.8, c + 0.8, G + 1.1, G + 3.1))
            o.append((c - 1.1, c + 1.1, G + 4.6, G + 6.9))
        b.wall("brick", width, G, top, o, 0.3)
        for q in o:
            if q[2] == G:
                b.door(q, 0.3, leaves=2, transom=0.6)
            else:
                b.window(q, 3 if q[3] > G + 4 else 2, 3, IRON, "stone", "stone", 0.3, 0.9)
        b.box("cutstone", (-0.1, -0.18, FOOT + G), (width + 0.1, 0, G + 0.6), grey(0.9), skip="YzZ") if not doors else None
        for i in range(round(width / 6) + 1):
            x = i * 6
            b.box("cutstone", (x - 0.42, -0.34, FOOT + G), (x + 0.42, 0.0, top - 0.3), grey(0.98), skip="Yz")
        b.box("stone", (-0.4, -0.42, G + 3.75), (width + 0.4, 0, G + 4.1), grey(1.08), skip="Y")
        b.box("stone", (-0.4, -0.5, top - 0.3), (width + 0.4, 0, top + 0.02), grey(1.08), skip="Y")
    with b.at(-L, FRONT):
        face_wall(2 * L, True, (1, 2))
    with b.at(L, BACK, 0, 180):
        face_wall(2 * L, True)
    for s in (-1, 1):       # ends: plain stone, the arcade runs into them
        with b.at(s * L, FRONT if s > 0 else BACK, 0, 90 * s):
            b.wall("cutstone", BACK - FRONT, G + FOOT, top)
    # foundations
    b.wall("cutstone", 0, G, G)
    for s in (-1, 1):
        with b.at(-L if s < 0 else L, FRONT if s < 0 else BACK, 0, 0 if s < 0 else 180):
            b.wall("cutstone", 2 * L, G + FOOT, G)
    # ---- platforms and the bed between them
    for y0, y1, s in ((FRONT, -EDGE, -1), (EDGE, BACK, 1)):
        b.box("flags", (-L, y0 + 0.01, top), (L, y1 - 0.01, FLOOR), grey(0.95), skip="zyY")
        e0, e1 = (y1 - 0.55, y1) if s < 0 else (y0, y0 + 0.55)
        b.box("stone", (-L, e0, FLOOR - 0.12), (L, e1, FLOOR + 0.02), (1.15, 1.02, 0.7), skip="xX")
        edge = -EDGE if s < 0 else EDGE
        q = [(-L, edge, 0), (L, edge, 0), (L, edge, FLOOR), (-L, edge, FLOOR)]
        b.face("brick", q[::-1] if s < 0 else q, grey(0.6))
    b.face("setts", [(-L, -EDGE, 0), (L, -EDGE, 0), (L, EDGE, 0), (-L, EDGE, 0)], grey(0.6))
    conduit(b, -L, L)
    # ---- stairs along the front
    xa, xb = STAIR
    y0, y1 = FRONT - 3.4, FRONT - 0.36
    rise = FLOOR - G
    run = (xa - xb - 2.0) / 2
    n = 13
    z = G
    x = xa
    for flight in range(2):
        for i in range(n):
            x2, z2 = x - run / n, z + rise / 2 / n
            b.face("flags", [(x2, y0, z2), (x, y0, z2), (x, y1, z2), (x2, y1, z2)], grey(1.0))
            b.face("stone", [(x, y0, z), (x, y1, z), (x, y1, z2), (x, y0, z2)], grey(0.8))
            b.face("cutstone", [(x2, y0, G + FOOT), (x, y0, G + FOOT), (x, y0, z2), (x2, y0, z2)], grey(0.95))
            x, z = x2, z2
        if flight == 0:
            b.box("cutstone", (x - 2.0, y0, G + FOOT), (x, y1, z), grey(0.95), skip="zXYZ")
            b.face("flags", [(x - 2.0, y0, z), (x, y0, z), (x, y1, z), (x - 2.0, y1, z)], grey(1.0))
            x -= 2.0
    # landing at the top, joined to the platform
    b.box("cutstone", (xb - 4.0, y0, G + FOOT), (xb, FRONT + 0.02, FLOOR - 0.12), grey(0.95), skip="z")
    b.face("flags", [(xb - 4.0, y0, FLOOR), (xb, y0, FLOOR), (xb, FRONT + 0.02, FLOOR), (xb - 4.0, FRONT + 0.02, FLOOR)], grey(1.0))
    b.box("stone", (xb - 4.1, y0 - 0.1, FLOOR - 0.12), (xb, y0, FLOOR + 0.03), grey(1.05))
    mid = xa - run
    zm = G + rise / 2
    outer = [(xa, y0 + 0.1, G), (mid, y0 + 0.1, zm), (mid - 2.0, y0 + 0.1, zm), (xb, y0 + 0.1, FLOOR), (xb - 3.95, y0 + 0.1, FLOOR)]
    b.rail_guard(outer, 1.05, IRON)
    b.rail_guard([(xb - 3.95, y0 + 0.1, FLOOR), (xb - 3.95, FRONT, FLOOR)], 1.05, IRON)
    for x, z in ((xa + 0.25, G), (xb - 3.95, FLOOR)):
        b.cyl("metal", x, y0 + 0.1, z, z + 3.2, 0.07, 0.05, 6, IRON)
        b.cyl("metal", x, y0 + 0.1, z, z + 0.3, 0.16, 0.1, 8, IRON)
        b.beam("metal", (x, y0 + 0.1, z + 3.15), (x, y0 + 0.75, z + 3.3), 0.05, 0.05, IRON)
        b.lamp(x, y0 + 0.7, z + 3.28, "glass", 0.1, 0.18)
    # railings on the platforms' outer edges, open at the landing
    b.rail_guard([(-L, FRONT + 0.12, FLOOR), (xb - 4.0, FRONT + 0.12, FLOOR)], 1.05, IRON)
    b.rail_guard([(xb, FRONT + 0.12, FLOOR), (L, FRONT + 0.12, FLOOR)], 1.05, IRON)
    b.rail_guard([(-L, BACK - 0.12, FLOOR), (L, BACK - 0.12, FLOOR)], 1.05, IRON)
    for s in (-1, 1):
        for a, c in ((FRONT + 0.12, -EDGE - 0.6), (EDGE + 0.6, BACK - 0.12)):
            b.rail_guard([(s * (L - 0.1), a, FLOOR), (s * (L - 0.1), c, FLOOR)], 1.05, IRON)
    # ---- iron shed: ribs over both platforms, sheeted, with a glazed lantern along the crown
    seg = 12
    cy, hy = (FRONT + BACK) / 2, (BACK - FRONT) / 2 - 0.45
    spring, crown = FLOOR + 3.4, FLOOR + 8.6

    def arch(t, grow=0.0):
        a = math.pi * t
        return cy - (hy + grow) * math.cos(a), spring + (crown - spring + grow) * math.sin(a) ** 0.9
    for i in range(9):
        x = -L + 0.8 + i * (2 * L - 1.6) / 8
        for y in (cy - hy, cy + hy):
            b.box("stone", (x - 0.28, y - 0.28, FLOOR), (x + 0.28, y + 0.28, FLOOR + 0.35), grey(1.0), skip="z")
            b.cyl("metal", x, y, FLOOR + 0.35, spring, 0.15, 0.12, 8, DARK)
            b.cyl("metal", x, y, spring - 0.3, spring, 0.14, 0.27, 8, BRASS)
        for k in range(seg):
            (ya, za), (yb, zb) = arch(k / seg), arch((k + 1) / seg)
            b.beam("metal", (x, ya, za), (x, yb, zb), 0.2, 0.34, DARK)
        if i % 2 == 0:
            for t in (0.2, 0.8):
                y, z = arch(t)
                b.beam("metal", (x, y, z), (x, y, z - 0.7), 0.04, 0.04, IRON)
                b.lamp(x, y, z - 0.6, "glass", 0.12, 0.22)
    a0, a1 = -L, L
    for k in range(seg):
        glazed = k in (seg // 2 - 2, seg // 2 + 1)
        (ya, za), (yb, zb) = arch(k / seg, 0.2), arch((k + 1) / seg, 0.2)
        n = Vector((0, zb - za, -(yb - ya))).normalized() * -0.08
        up = (0, yb - ya, zb - za)
        p = [(a0, ya, za), (a1, ya, za), (a1, yb, zb), (a0, yb, zb)]
        if glazed:
            m = 16
            for j in range(m):
                u, v = a0 + (a1 - a0) * j / m, a0 + (a1 - a0) * (j + 1) / m
                q = [(u, ya, za), (v, ya, za), (v, yb, zb), (u, yb, zb)]
                b.face("glass", q, grey(0.5), up)
                b.face("glass", [(x, y, z - 0.06) for x, y, z in q[::-1]], grey(0.5), up)
                b.beam("metal", (u, ya, za), (u, yb, zb), 0.09, 0.12, DARK)
        else:
            b.face("corrugated", p, (0.55, 0.62, 0.6), up)
            b.face("corrugated", [(x, y, z - 0.06) for x, y, z in p[::-1]], (0.62, 0.66, 0.64), up)
    for t in (0.0, 1.0):
        y, z = arch(t, 0.25)
        b.beam("metal", (-L, y, z), (L, y, z), 0.24, 0.24, COPPER)
    # gable screens at both ends, above the trains
    for s in (-1, 1):
        x = s * L
        pts = [arch(k / seg, 0.15) for k in range(seg + 1)]
        zc = FLOOR + 5.0
        inner = [p for p in pts if p[1] > zc]
        lo = (inner[0][0] - 0.05, zc)
        hi = (inner[-1][0] + 0.05, zc)
        ring = [lo, *inner, hi]
        q = [(x, y, z) for y, z in ring]
        w, h = hi[0] - lo[0], crown + 0.3 - zc
        for side, pts2 in ((0.0, q if s < 0 else q[::-1]), (0.05, q[::-1] if s < 0 else q)):
            b.face("glass", [(x - s * side, y, z) for _x, y, z in pts2], grey(0.42),
                   uv=[(PANE[0] + (PANE[2] - PANE[0]) * (y - lo[0]) / w, PANE[1] + (PANE[3] - PANE[1]) * (z - zc) / h) for _x, y, z in pts2])
        for i in range(9):
            y = lo[0] + (hi[0] - lo[0]) * i / 8
            z = max(zc, spring + (crown - spring) * max(0.0, 1 - ((y - cy) / hy) ** 2) ** 0.5)
            b.beam("metal", (x, y, zc), (x, y, z), 0.12, 0.12, DARK)
        b.beam("metal", (x, lo[0] - 0.4, zc), (x, hi[0] + 0.4, zc), 0.26, 0.3, COPPER)
    # ---- clock over the doors, ticket kiosk, benches, trunks
    with b.at(-12, FRONT - 0.05, 0):
        b.box("cutstone", (-2.2, -0.55, top), (2.2, 0.5, FLOOR + 3.1), grey(1.0), skip="z")
        b.box("stone", (-2.5, -0.75, FLOOR + 3.1), (2.5, 0.7, FLOOR + 3.45), grey(1.1))
        b.slope("slate", ((-2.5, -0.75, FLOOR + 3.45), (2.5, -0.75, FLOOR + 3.45)), ((-2.5, 0.0, FLOOR + 4.4), (2.5, 0.0, FLOOR + 4.4)))
        b.slope("slate", ((2.5, 0.7, FLOOR + 3.45), (-2.5, 0.7, FLOOR + 3.45)), ((2.5, 0.0, FLOOR + 4.4), (-2.5, 0.0, FLOOR + 4.4)))
        z = FLOOR + 1.6
        b.tube("metal", [(0, -0.5, z), (0, -0.72, z)], 1.15, 24, BRASS)
        a = [math.tau * i / 24 for i in range(24)]
        b.face("glass", [(math.sin(t) * 0.98, -0.75, z - math.cos(t) * 0.98) for t in a], CREAM,
               uv=[(0.5 + math.sin(t) * 0.17, 0.3 - math.cos(t) * 0.17) for t in a])
        for h in range(12):
            a = math.tau * h / 12
            r0, r1 = (0.72, 0.92)
            b.beam("metal", (math.sin(a) * r0, -0.77, z + math.cos(a) * r0), (math.sin(a) * r1, -0.77, z + math.cos(a) * r1), 0.07, 0.03, DARK)
        b.beam("metal", (0, -0.79, z), (0.42, -0.79, z + 0.3), 0.08, 0.02, DARK)
        b.beam("metal", (0, -0.79, z), (-0.2, -0.79, z + 0.78), 0.05, 0.02, DARK)
    with b.at(-6.2, FRONT + 1.6, FLOOR):              # ticket kiosk (its window faces +X, to the stairs' head)
        k = 1.15
        b.box("panel", (-k, -k, 0), (k, k, 1.0), grey(0.9), skip="z")
        b.box("metal", (-k - 0.06, -k - 0.06, 1.0), (k + 0.16, k + 0.06, 1.07), BRASS)
        for y in (-k + 0.06, k - 0.06):
            for x in (-k + 0.06, k - 0.06):
                b.box("panel", (x - 0.07, y - 0.07, 1.07), (x + 0.07, y + 0.07, 2.35), grey(0.8), skip="zZ")
        b.box("glass", (-k + 0.1, -k + 0.05, 1.07), (k - 0.1, -k + 0.08, 2.35), grey(0.8))
        b.box("glass", (-k + 0.1, k - 0.08, 1.07), (k - 0.1, k - 0.05, 2.35), grey(0.8))
        b.box("panel", (-k + 0.05, -k + 0.1, 1.07), (-k + 0.1, k - 0.1, 2.35), grey(0.8))
        for i in range(7):
            y = -0.75 + i * 0.25
            b.box("metal", (k - 0.08, y - 0.012, 1.07), (k - 0.05, y + 0.012, 2.35), BRASS, skip="zZ")
        b.box("panel", (-k - 0.12, -k - 0.12, 2.35), (k + 0.12, k + 0.12, 2.65), grey(0.85))
        b.box("metal", (-k - 0.17, -k - 0.17, 2.65), (k + 0.17, k + 0.17, 2.72), COPPER)
        b.lamp(0.4, 0, 2.33, "glass", 0.1, 0.12)
    for x, y, t in ((9, FRONT + 0.75, 0), (15, FRONT + 0.75, 0), (-15, FRONT + 0.75, 0), (-9, BACK - 0.75, 180), (3, BACK - 0.75, 180), (13, BACK - 0.75, 180)):
        with b.at(x, y, FLOOR, t + 180):
            for i in range(3):
                b.box("lumber", (-1.0, -0.05 - i * 0.16, 0.44), (1.0, 0.08 - i * 0.16, 0.48), (0.7, 0.5, 0.36))
            for i in range(3):
                b.box("lumber", (-1.0, 0.12, 0.58 + i * 0.16), (1.0, 0.16, 0.7 + i * 0.16), (0.7, 0.5, 0.36))
            for s in (-0.85, 0.85):
                b.box("metal", (s - 0.03, -0.4, 0), (s + 0.03, -0.34, 0.44), IRON)
                b.box("metal", (s - 0.03, 0.12, 0), (s + 0.03, 0.2, 1.05), IRON)
                b.box("metal", (s - 0.03, -0.4, 0.4), (s + 0.03, 0.2, 0.44), IRON)
    for x, y, w, h, t in ((19.6, FRONT + 1.0, 0.5, 0.5, 8), (20.9, FRONT + 1.0, 0.42, 0.62, -5), (19.7, FRONT + 1.02, 0.4, 0.38, -12)):
        up = 0.55 if t == -12 else 0.0
        with b.at(x, y, FLOOR + up, t):
            b.box("hide", (-w, -0.32, 0), (w, 0.32, h), (0.62, 0.42, 0.3))
            for q in (-w * 0.6, w * 0.6):
                b.box("metal", (q - 0.04, -0.34, -0.0), (q + 0.04, 0.34, h + 0.02), BRASS)
    return b


TARGETS = {f.__name__: f for f in (rail_half, rail_span, rail_pier, rail_post, rail_joint, rail_end, rail_track, rail_engine, rail_coach, rail_station)}
TARGETS["rail_post_lamp"] = lambda: rail_post(True)


def main():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or TARGETS:
        root = TARGETS[name]().finish(reach={"rail_engine": 0.8, "rail_coach": 0.9, "rail_track": 0.3}.get(name, 2.6))
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
        os.makedirs(OUT, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(OUT, name + ".glb")), use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
        tris = {c.name[len(name) + 1:]: sum(len(p.vertices) - 2 for p in c.data.polygons) for c in root.children if c.type == "MESH"}
        print("built", name, sum(tris.values()), tris)
        for c in list(root.children) + [root]:
            bpy.data.objects.remove(c, do_unlink=True)


if __name__ == "__main__":
    main()
