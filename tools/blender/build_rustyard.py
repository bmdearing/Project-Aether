"""The Rustyard, Trevinstir's breakers' yard: homes made of wrecks, scrap mountains, the breaking shed, a magnet crane.

Run headless:  blender -b --factory-startup --python tools/blender/build_rustyard.py -- [name ...]
Writes assets/models/doodads/buildings/tv_rust_*.glb (the wall goes to town/). Built from town_kit.py and the scrap
props in build_props.py. Front to -Y, z 0 is the ground. tools/build_town.gd places them.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_trevinstir import *  # noqa: E402,F403
from build_props import bit_beam, bit_gear, bit_pipe, bit_plate, bit_rod, bit_tin  # noqa: E402

TIN = (0.80, 0.70, 0.62)
PATCH = [(0.55, 0.62, 0.60), (0.78, 0.66, 0.50), (0.62, 0.36, 0.28), (0.85, 0.80, 0.72)]


def porthole(b, c, out, r=0.42):
    """Brass-rimmed lit window at c, facing out."""
    c, out = Vector(c), Vector(out).normalized()
    b.tube("metal", [c - out * 0.15, c + out * 0.1], r, 14, BRASS)
    b.tube("glass", [c + out * 0.1, c + out * 0.11], r * 0.78, 14, grey(0.95))


def patches(b, x0, x1, y, z0, z1, n):
    """Odd sheets riveted over a wall at y, facing -Y."""
    for i in range(n):
        w, h = b.rnd.uniform(0.6, 1.2), b.rnd.uniform(0.5, 1.0)
        x, z = b.rnd.uniform(x0 + w / 2, x1 - w / 2), b.rnd.uniform(z0 + h / 2, z1 - h / 2)
        with frame(b, Matrix.Translation((x, y - 0.03 - 0.012 * i, z)) @ Matrix.Rotation(b.rnd.uniform(-0.12, 0.12), 4, "Y")):
            b.box(b.rnd.choice(("rustplate", "corrugated")), (-w / 2, -0.03, -h / 2), (w / 2, 0.02, h / 2), b.rnd.choice(PATCH), skip="Y")


def shed_roof(b, x0, x1, y0, y1, z0, z1, mat="corrugated", tint=TIN, over=0.35):
    """One slope rising from the front (z0) to the back (z1)."""
    k = (z1 - z0) / (y1 - y0) * over
    b.slope(mat, ((x0 - over, y0 - over, z0 - k), (x1 + over, y0 - over, z0 - k)), ((x0 - over, y1 + over, z1 + k), (x1 + over, y1 + over, z1 + k)), 0.07, "plank", tint)


def cheeks(b, mat, x0, x1, y0, y1, z0, z1, z2, tint=WHITE):
    """Side and back walls' tops under a shed_roof: from z0 up to z1 in front and z2 behind."""
    b.face(mat, [(x1, y0, z0), (x1, y1, z0), (x1, y1, z2), (x1, y0, z1)], mul(tint, 0.8))
    b.face(mat, [(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z2)], mul(tint, 0.8))
    b.face(mat, [(x1, y1, z0), (x0, y1, z0), (x0, y1, z2), (x1, y1, z2)], mul(tint, 0.8))
    b.face(mat, [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], mul(tint, 0.8))


def tv_rust_boiler():
    """A liner's boiler on stone cradles, lived in: portholes, a tin porch, a lean-to at its fire end."""
    b = Build("tv_rust_boiler", 81)
    r, cz = 2.5, 2.55
    b.box("stone", (-6.4, -3.7, -2.5), (7.4, 2.9, 0.08), grey(0.7), skip="z")
    b.tube("rustplate", [(-5.2, 0, cz), (4.4, 0, cz)], r, 22, grey(0.95), cap=False)
    b.tube("rustplate", [(-6.3, 0, cz), (-6.0, 0, cz), (-5.2, 0, cz)], [r * 0.25, r * 0.74, r], 22, grey(0.9))
    b.tube("rust", [(4.4, 0, cz), (4.55, 0, cz)], r * 1.02, 22, RUST[1])
    for x in (-5.2, -2.6, 0.0, 2.6):
        b.tube("rust", [(x - 0.09, 0, cz), (x + 0.09, 0, cz)], r * 1.03, 22, RUST[0], cap=False)
    for x in (-4.4, -0.9, 3.0):
        b.box("stone", (x - 0.4, -1.9, 0.0), (x + 0.4, 1.9, 0.95), grey(0.85), skip="z")
    for x in (-4.1, -1.7):
        d = Vector((0, -0.98, 0.2))
        porthole(b, Vector((x, 0, cz)) + d * r, d, 0.5)
    porthole(b, (-3.1, 1.0, cz + 2.2), (0, 0.4, 0.9), 0.4)
    # Porch let into the side.
    storey(b, "corrugated", (0.3, -3.5), (3.0, -1.0), 0.08, 2.8, [("door", (0.8, 1.9, 0.08, 2.25), {"tint": (0.5, 0.8, 0.75)})], [], [], [("win", (0.7, 1.7, 1.1, 2.0), {"cols": 2, "rows": 2})], TIN, 0.7)
    shed_roof(b, 0.3, 3.0, -3.5, -0.6, 2.8, 3.7, tint=PATCH[2])
    b.bracket_lamp(2.6, -3.5, 2.6, 0.45)
    # Lean-to kitchen.
    storey(b, "plank", (4.5, -2.0), (7.0, 2.2), 0.08, 2.5, [("win", (0.7, 1.8, 1.0, 2.0), {"cols": 2, "rows": 2})], [("door", (1.4, 2.4, 0.08, 2.15))], [], [], (0.85, 0.78, 0.7), 0.7)
    cheeks(b, "plank", 4.5, 7.0, -2.0, 2.2, 2.5, 2.5, 3.5, (0.85, 0.78, 0.7))
    shed_roof(b, 4.5, 7.0, -2.0, 2.2, 2.5, 3.5)
    patches(b, 4.5, 5.2, -2.0, 0.3, 2.2, 1)
    # On top: flue, dome and a rain drum with its downpipe.
    stack(b, -3.4, 0.2, cz + r - 0.2, 7.6, 0.3, RUSTED)
    stack(b, 6.2, 1.2, 3.0, 5.4, 0.18, RUSTED)
    lathe(b, "metal", -0.6, 0, [(0.62, cz + r - 0.2), (0.62, cz + r + 0.45), (0.4, cz + r + 0.8), (0.05, cz + r + 0.9)], 14, COPPER)
    b.box("timber", (1.6, -0.7, cz + r - 0.25), (3.2, 0.7, cz + r + 0.12), grey(0.9), skip="z")
    drum(b, 2.0, 0, cz + r + 0.12, RUST[2])
    drum(b, 2.75, 0.05, cz + r + 0.12, (0.6, 0.75, 0.7))
    b.tube("metal", [(3.2, 0, cz + r + 0.4), (4.1, -0.4, cz + r - 0.1), (4.75, -2.15, 2.0), (4.75, -2.15, 0.1)], 0.06, 6, COPPER)
    with b.at(-5.7, -2.75):
        lie(b, Mound(0.8, 0.6, 0.45, 3), bit_gear, 3, 0.7, -0.03, 8)
    return b


def tv_rust_stack():
    """Three rooms piled up crooked: hull plate, tin, then planks, with a stair of ladders up the side."""
    b = Build("tv_rust_stack", 82)
    b.box("stone", (-4.3, -3.3, -2.5), (4.3, 3.3, 0.1), grey(0.7), skip="z")
    storey(b, "rustplate", (-4.0, -3.0), (4.0, 3.0), 0.1, 3.1, [("gate", (0.7, 3.3, 0.1, 2.6), {"tint": (0.42, 0.24, 0.16)}), ("door", (4.6, 5.6, 0.1, 2.2), {"tint": (0.8, 0.6, 0.35)}), ("win", (6.2, 7.4, 1.1, 2.2), {"cols": 3, "rows": 2})],
           [("win", (2.2, 3.6, 1.1, 2.2), {"cols": 3, "rows": 2})], [], [("win", (1.0, 2.2, 1.1, 2.2))], grey(0.95), 0.7)
    patches(b, -0.7, 2.0, -3.0, 2.2, 3.0, 2)
    b.box("rust", (-4.3, -3.3, 3.1), (4.3, 3.3, 3.28), RUST[1])
    b.rail_guard([(-4.2, 3.2, 3.28), (-4.2, -3.2, 3.28), (4.2, -3.2, 3.28), (4.2, 0.0, 3.28)], 1.0, RUSTED)
    with b.at(0.5, 0.55, 0, 7):
        storey(b, "corrugated", (-3.0, -2.1), (3.0, 2.3), 3.28, 5.9, [("door", (0.5, 1.4, 3.28, 5.3)), ("win", (2.2, 3.6, 4.1, 5.2), {"cols": 3, "rows": 2}), ("win", (4.2, 5.4, 4.1, 5.2), {"cols": 2, "rows": 2})],
               [("win", (1.4, 2.6, 4.1, 5.2))], [], [("win", (1.4, 2.6, 4.1, 5.2))], (0.72, 0.86, 0.84), 0.8)
        patches(b, -1.0, 2.9, -2.1, 5.2, 5.85, 2)
        for x in (-2.8, 2.8):
            b.girder((x, -2.0, 5.95), (x, 2.2, 5.95), 0.22, RUSTED)
        b.box("rust", (-3.3, -2.5, 6.05), (3.3, 2.6, 6.2), RUST[2])
    with b.at(-0.4, 0.8, 0, -9):
        storey(b, "plank", (-2.1, -1.7), (2.1, 1.7), 6.2, 8.4, [("win", (0.6, 1.8, 6.9, 7.9), {"cols": 2, "rows": 2}), ("win", (2.4, 3.6, 6.9, 7.9), {"cols": 2, "rows": 2})], [("door", (1.2, 2.1, 6.2, 8.1))], [], [], (0.9, 0.8, 0.7), 0.8)
        cheeks(b, "plank", -2.1, 2.1, -1.7, 1.7, 8.4, 8.4, 9.3, (0.9, 0.8, 0.7))
        shed_roof(b, -2.1, 2.1, -1.7, 1.7, 8.4, 9.3, tint=PATCH[3], over=0.45)
    # Props under what overhangs, ladders, flues, a wind fan for the lamps.
    for x in (-2.4, 3.7):
        b.beam("timber", (x, -2.9, 3.28), (x + 0.1, -1.9, 6.05), 0.15, 0.15, TIMBER)
    b.ladder((4.05, -3.12, 0.1), (4.05, -3.3, 4.2), 0.5, RUSTED)
    b.ladder((-2.9, -2.35, 3.3), (-2.9, -2.05, 7.1), 0.45, RUSTED)
    stack(b, -3.3, 2.4, 3.2, 8.2, 0.2, RUSTED)
    stack(b, 2.6, 1.9, 6.1, 9.9, 0.2, COPPER)
    b.beam("metal", (2.7, -1.2, 6.2), (2.7, -1.2, 9.6), 0.1, 0.1, RUSTED)
    with frame(b, Matrix.Translation((2.7, -1.45, 9.6)) @ Matrix.Rotation(math.pi / 2, 4, "X")):
        for i in range(6):
            a = math.tau * i / 6
            with frame(b, Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0.62, 0, 0)) @ Matrix.Rotation(0.5, 4, "X")):
                sheet(b, 0.9, 0.34, "corrugated", 0.02, RUST[i % 4], 1, 1, 0.02)
        b.tube("metal", [(0, 0, -0.3), (0, 0, 0.12)], 0.14, 8, BRASS)
    b.bracket_lamp(1.2, -3.0, 2.95, 0.5)
    b.bracket_lamp(-0.4, -1.5, 5.75, 0.4)
    return b


def tv_rust_hull():
    """A barge turned over on plank walls, her keel for a ridge."""
    b = Build("tv_rust_hull", 83)
    b.box("stone", (-6.4, -2.9, -2.5), (5.9, 2.9, 0.1), grey(0.7), skip="z")
    wall = (0.92, 0.82, 0.70)
    storey(b, "plank", (-6.1, -2.4), (5.4, 2.4), 0.1, 3.1, [("win", (0.8, 2.1, 1.0, 2.1), {"cols": 3, "rows": 2}), ("door", (3.4, 4.6, 0.1, 2.3), {"tint": (0.4, 0.7, 0.9)}), ("win", (5.6, 6.9, 1.0, 2.1), {"cols": 3, "rows": 2}), ("win", (8.4, 9.7, 1.0, 2.1), {"cols": 3, "rows": 2})],
           [("win", (1.7, 3.1, 1.0, 2.1), {"cols": 3, "rows": 2})], [], [("door", (1.9, 2.9, 0.1, 2.3))], wall, 0.7)
    st = [(-7.4, 2.2, 1.5, 0.7, 1.5), (-6.4, 2.8, 2.4, 1.35, 1.35), (-2.0, 3.1, 2.9, 1.5, 1.2), (3.0, 3.0, 2.7, 1.5, 1.25), (6.0, 2.1, 1.5, 1.3, 1.5), (7.6, 0.5, 0.2, 0.8, 1.8)]
    with b.at(0, 0, 4.35, 0, 180):
        hull(b, st, (0.42, 0.44, 0.44), RUST[2], "rustplate", "plank", 0.35, RUST[1])
    b.beam("timber", (-6.9, 0, 5.75), (5.6, 0, 5.9), 0.2, 0.3, TIMBER)
    # Her name board still over the door, a dormer let through the planking, flues.
    b.box("timber", (-3.1, -2.62, 2.42), (-1.1, -2.45, 2.8), (0.35, 0.8, 0.75))
    for i in range(5):
        b.box("metal", (-2.8 + i * 0.32, -2.65, 2.53), (-2.62 + i * 0.32, -2.6, 2.7), BRASS)
    porthole(b, (1.2, -2.75, 4.55), (0, -0.9, 0.45), 0.42)
    porthole(b, (-3.6, -2.75, 4.55), (0, -0.9, 0.45), 0.42)
    stack(b, 3.6, 0.7, 5.2, 7.8, 0.22, RUSTED)
    stack(b, -5.2, -0.4, 5.2, 7.0, 0.17, COPPER)
    b.tube("metal", [(5.9, -2.2, 3.0), (5.9, -2.2, 0.9)], 0.07, 6, COPPER)
    drum(b, 5.9, -2.2, 0.1, (0.6, 0.75, 0.7))
    # Her anchor by the door, and a net hung to dry.
    b.ring("rust", (-1.9, -2.75, 1.95), (0, 1, 0), 0.16, 0.05, 10, RUST[0])
    b.beam("rust", (-1.9, -2.75, 1.8), (-1.9, -2.75, 0.3), 0.1, 0.1, RUST[1])
    b.tube("rust", [(-2.5, -2.75, 0.85), (-2.3, -2.75, 0.4), (-1.9, -2.75, 0.22), (-1.5, -2.75, 0.4), (-1.3, -2.75, 0.85)], 0.07, 6, RUST[1])
    b.bracket_lamp(-0.6, -2.4, 2.85, 0.5)
    return b


def tv_rust_car():
    """A railway carriage off its rails, on sleepers and spare wheels, with a tin veranda."""
    b = Build("tv_rust_car", 84)
    wine = (0.50, 0.20, 0.17)
    for x in (-4.4, -1.4, 1.6, 4.4):
        for k in range(3):
            b.box("timber", (x - 0.75, -1.35 + 0.02 * k, -0.6 + 0.35 * k + (0 if k else -1.6)), (x + 0.75, 1.35, -0.28 + 0.35 * k), grey(0.8 + 0.1 * k))
    for x in (-3.0, 3.0):
        for y in (-1.25, 1.25):
            with frame(b, Matrix.Translation((x, y, 0.45)) @ Matrix.Rotation(math.pi / 2, 4, "X")):
                b.ring("rust", (0, 0, 0), (0, 0, 1), 0.5, 0.11, 16, RUST[1])
                gear(b, 0.42, 0.08, 6, 6, "rust", RUST[3])
    b.box("rust", (-6.0, -1.5, 0.75), (6.0, 1.5, 1.05), RUST[1])
    side = [("win", (o[0], o[1], 2.0, 3.1), {"cols": 2, "rows": 2, "frame": BRASS}) for o in spaced(9.0, 6, 1.0, 0, 0, 0.4)]
    storey(b, "metal", (-5.8, -1.4), (5.8, 1.4), 1.05, 3.5, side + [("door", (10.0, 10.9, 1.05, 3.1), {"tint": (0.8, 0.55, 0.3)})], [("win", (0.9, 1.9, 2.0, 3.1), {"cols": 2, "rows": 2})], side, [], wine, 0.75)
    b.box("metal", (-5.85, -1.45, 1.72), (5.85, 1.45, 1.8), BRASS, skip="zZ")
    patches(b, -5.4, 3.0, -1.4, 1.1, 1.75, 4)
    # Clerestory roof.
    saddle(b, "corrugated", -5.8, 5.8, -1.4, 1.4, 3.5, 4.05, 0.3, 0.25, TIN)
    b.box("glass", (-4.6, -0.5, 3.9), (4.6, 0.5, 4.35), grey(0.75), skip="zZ")
    b.box("rust", (-4.8, -0.65, 4.35), (4.8, 0.65, 4.47), RUST[2])
    stack(b, -4.9, 0.6, 3.7, 6.1, 0.17, RUSTED)
    # Veranda and steps.
    b.box("plank", (1.6, -3.6, 0.85), (5.8, -1.5, 1.0), along=(0, 1, 0))
    b.box("timber", (1.6, -3.5, -1.5), (1.8, -3.3, 0.85), TIMBER)
    b.box("timber", (5.6, -3.5, -1.5), (5.8, -3.3, 0.85), TIMBER)
    for x in (1.75, 5.65):
        b.beam("timber", (x, -3.45, 1.0), (x, -3.45, 3.1), 0.12, 0.12, TIMBER)
    b.slope("corrugated", ((1.3, -3.8, 3.05), (6.1, -3.8, 3.05)), ((1.3, -1.4, 3.5), (6.1, -1.4, 3.5)), 0.05, "plank", PATCH[1])
    b.rail_guard([(1.7, -1.5, 1.0), (1.7, -3.5, 1.0), (3.4, -3.5, 1.0)], 0.9, RUSTED)
    for k in range(4):
        b.box("timber", (4.0, -4.7 + 0.28 * k, -0.3), (5.3, -4.42 + 0.28 * k, 0.22 + 0.21 * k), grey(0.9), skip="z")
    b.lamp(3.6, -2.6, 3.2)
    drum(b, 2.2, -3.0, 1.0, RUST[2])
    return b


def tv_rust_breaker():
    """The breaking shed: a tall iron frame half clad in tin, a press with two flywheels, a boiler going under it."""
    b = Build("tv_rust_breaker", 85)
    hx, hy, e, top = 12.0, 6.5, 8.2, 11.0
    b.box("stone", (-hx - 0.4, -hy - 0.4, -2.5), (hx + 0.4, hy + 0.4, 0.1), grey(0.6), skip="z")
    red = (0.50, 0.24, 0.17)
    xs = (-12, -6, 0, 6, 12)
    for x in xs:
        for s in (-1, 1):
            b.girder((x, s * hy, 0.1), (x, s * hy, e), 0.42, red)
            b.beam("metal", (x, s * hy, e), (x, 0, top - 0.15), 0.16, 0.26, red)
            b.beam("metal", (x, s * hy, e - 1.6), (x, s * (hy - 1.8), e + 0.5), 0.12, 0.12, red)
        b.beam("metal", (x, -hy, e), (x, hy, e), 0.14, 0.22, red)
        b.beam("metal", (x, 0, e), (x, 0, top - 0.2), 0.12, 0.12, red)
    for s in (-1, 1):
        b.girder((-hx, s * hy, e), (hx, s * hy, e), 0.36, red)
        b.girder((-hx, s * (hy - 0.6), 6.6), (hx, s * (hy - 0.6), 6.6), 0.32, IRON)
    # Roof in sheets, some lifted, some gone.
    for s in (-1, 1):
        for i in range(8):
            if (s, i) in ((-1, 5), (1, 2)):
                continue
            x0, x1, lift = -12.4 + i * 3.1, -9.3 + i * 3.1, b.rnd.uniform(0, 0.07)
            lo, hi = (s * (hy + 0.7), e - 0.1 + lift), (0, top + lift)
            pts = (((x0, lo[0], lo[1]), (x1, lo[0], lo[1])), ((x0, 0, hi[1]), (x1, 0, hi[1])))
            if s > 0:
                pts = ((pts[0][1], pts[0][0]), (pts[1][1], pts[1][0]))
            b.slope("corrugated", *pts, 0.05, "corrugated", b.rnd.choice([TIN, PATCH[1], PATCH[2], PATCH[0]]))
    # Tin on the back and part of the ends.
    for i in range(10):
        w = 2.4
        h = b.rnd.uniform(6.4, 8.0)
        b.box(b.rnd.choice(("corrugated", "corrugated", "rustplate")), (-hx + i * w, hy + 0.12, 0.1), (-hx + (i + 1) * w, hy + 0.2, h), b.rnd.choice([TIN, RUST[0], PATCH[0], PATCH[2]]), skip="z")
    for s in (-1, 1):
        for i in range(3):
            b.box("corrugated", (s * (hx + 0.16) - 0.04, 6.5 - (i + 1) * 2.2, 0.1), (s * (hx + 0.16) + 0.04, 6.5 - i * 2.2, b.rnd.uniform(5.2, 7.6)), b.rnd.choice([TIN, RUST[0], PATCH[1]]), skip="z")
    # The press.
    for x in (-6.4, -2.6):
        b.box("metal", (x - 0.45, 0.6, 0.1), (x + 0.45, 2.6, 5.4), (0.24, 0.33, 0.32), skip="z")
    b.box("metal", (-7.1, 0.4, 5.4), (-1.9, 2.8, 6.4), (0.24, 0.33, 0.32))
    b.box("metal", (-6.8, 0.2, 0.1), (-2.2, 3.0, 0.9), IRON, skip="z")
    b.cyl("metal", -4.5, 1.6, 3.6, 5.4, 0.55, sides=14, tint=STEEL)
    b.box("rust", (-5.9, 0.7, 2.9), (-3.1, 2.5, 3.6), RUST[0])
    b.box("rust", (-5.6, 0.8, 0.9), (-3.4, 2.4, 1.7), RUST[2])
    for x in (-7.6, -1.4):
        with frame(b, Matrix.Translation((x, 1.6, 5.0)) @ Matrix.Rotation(math.pi / 2, 4, "Y")):
            gear(b, 1.75, 0.26, 26, 6, "metal", (0.45, 0.20, 0.15))
    b.tube("metal", [(-8.0, 1.6, 5.0), (-1.0, 1.6, 5.0)], 0.16, 10, STEEL)
    b.gauge(-6.4, 0.6, 3.0, 0.24)
    b.gauge(-2.6, 0.6, 3.0, 0.24)
    b.tube("metal", [(-2.6, 2.7, 3.9), (0.5, 4.8, 4.2), (0.5, 4.8, 0.1)], 0.13, 8, COPPER)
    # Travelling hoist with a boiler on its chains.
    for x in (3.4, 4.4):
        b.girder((x, -hy + 0.6, 6.95), (x, hy - 0.6, 6.95), 0.3, (0.75, 0.52, 0.24))
    b.box("metal", (3.1, -1.6, 7.1), (4.7, 0.0, 7.7), IRON)
    for x in (2.6, 5.2):
        b.tube("metal", [(3.9, -0.8, 7.1), (x, -0.8, 4.4)], 0.05, 5, IRON)
    b.tube("rustplate", [(1.9, -0.8, 3.6), (5.9, -0.8, 3.6)], 0.95, 18, grey(0.9), cap_mat="rust")
    for x in (2.4, 5.4):
        b.tube("rust", [(x - 0.07, -0.8, 3.6), (x + 0.07, -0.8, 3.6)], 1.0, 18, RUST[1])
    # What has come through already, sorted: plate, pipe, cogs.
    for k in range(9):
        with frame(b, Matrix.Translation((9.2, 3.0, 0.18 + 0.13 * k)) @ Matrix.Rotation(b.rnd.uniform(-0.06, 0.06), 4, "Z")):
            sheet(b, 3.4, 2.4, "rustplate", 0.03, rusty(b), 2, 1, 0.03)
    for k, (y, z) in enumerate(((-3.6, 0.4), (-2.95, 0.4), (-2.3, 0.4), (-3.28, 0.95), (-2.62, 0.95), (-2.95, 1.5))):
        pipe(b, (7.6, y, z), (11.2, y, z), 0.3, rusty(b), sides=10)
    with b.at(-9.6, -3.2):
        m = Mound(2.0, 1.7, 1.4, 7, 0.3)
        m.skin(b, "rust", (0.5, 0.45, 0.42), 5, 14, 0.25)
        lie(b, m, bit_gear, 9, 0.85, -0.05, 25)
        lie(b, m, bit_plate, 8, 0.95, -0.05, 14)
    for x in (-6, 6):
        b.lamp(x, -hy + 0.9, 6.4, size=0.24)
    b.light("flood", 0, -2.0, 7.4, 20)
    return b


def lattice(b, y0, z0, y1, z1, tip, n, wide, tint):
    """Crane jib in the YZ plane from its foot (y0, z0 low; y1, z1 high) to tip."""
    for s in (-1, 1):
        lo, hi = Vector((s * wide, y0, z0)), Vector((s * wide, y1, z1))
        t, u = tip + Vector((s * 0.2, 0, 0)), tip + Vector((s * 0.2, 0.2, 0.3))
        b.beam("metal", lo, t, 0.16, 0.16, tint)
        b.beam("metal", hi, u, 0.14, 0.14, tint)
        for i in range(n):
            q = hi.lerp(u, (i + 0.5) / n)
            b.beam("metal", lo.lerp(t, i / n), q, 0.07, 0.07, tint)
            b.beam("metal", q, lo.lerp(t, (i + 1) / n), 0.07, 0.07, tint)


def tv_rust_magnet():
    """Magnet crane on a stone drum: a generator house, a lattice jib over -Y, and a coil hung with scrap."""
    b = Build("tv_rust_magnet", 86)
    ochre = (0.80, 0.52, 0.20)
    b.cyl("stone", 0, 0, -2.5, 1.2, 3.3, 3.1, 20, grey(0.75))
    b.cyl("metal", 0, 0, 1.2, 1.7, 2.7, 2.5, 20, IRON)
    b.box("plate", (-2.3, -2.6, 1.7), (2.3, 4.4, 1.95), RUSTED)
    storey(b, "rustplate", (-2.1, -2.2), (-0.2, 1.6), 1.95, 4.6, [("win", (0.3, 1.6, 2.9, 4.2), {"cols": 2})], [("win", (0.6, 2.2, 2.9, 4.2), {"cols": 2})], [], [("win", (0.8, 2.6, 2.9, 4.2), {"cols": 3})], (0.72, 0.80, 0.74), 0.9)
    shed_roof(b, -2.1, -0.2, -2.2, 1.6, 4.6, 4.9, tint=PATCH[1], over=0.25)
    # Generator: copper windings between iron cheeks, a flue behind.
    b.tube("metal", [(0.5, 1.2, 2.9), (2.1, 1.2, 2.9)], 0.85, 16, COPPER)
    for x in (0.45, 1.3, 2.05):
        b.tube("metal", [(x, 1.2, 2.9), (x + 0.12, 1.2, 2.9)], 0.98, 16, IRON)
    for z in (0, 1, 2):
        b.ring("aether", (2.2, 1.2, 2.9), (1, 0, 0), 0.65 - z * 0.2, 0.06, 14, WHITE)
    b.box("rust", (-1.9, 2.4, 1.95), (1.9, 4.3, 3.8), RUST[1])
    stack(b, 1.2, 3.4, 3.8, 6.8, 0.24, RUSTED)
    tip = Vector((0, -11.0, 13.5))
    lattice(b, -2.2, 2.2, -1.4, 3.6, tip, 9, 0.95, ochre)
    for s in (-1, 1):
        b.beam("metal", (s * 0.9, 1.9, 1.95), (s * 0.4, 0.4, 9.8), 0.18, 0.18, ochre)
        b.tube("metal", [(s * 0.4, 0.4, 9.8), tip + Vector((s * 0.2, 0.2, 0.3))], 0.045, 5, IRON)
        b.tube("metal", [(s * 0.4, 0.4, 9.8), (s * 0.9, 4.1, 3.8)], 0.05, 5, IRON)
    b.beam("metal", (-0.5, 0.4, 9.8), (0.5, 0.4, 9.8), 0.22, 0.22, ochre)
    b.ring("metal", tip, (1, 0, 0), 0.6, 0.12, 14, BRASS)
    # The coil on its chains, its feed cable, and what it has hold of.
    c = tip + Vector((0, -0.5, -6.3))
    b.tube("metal", [tip + Vector((0, -0.5, 0)), c + UP * 1.5], 0.05, 6, IRON)
    for i in range(3):
        a = math.tau * i / 3
        b.tube("metal", [c + UP * 1.5, c + Vector((math.cos(a) * 1.0, math.sin(a) * 1.0, 0.3))], 0.045, 5, IRON)
    b.tube("metal", [c - UP * 0.25, c + UP * 0.3], 1.35, 20, (0.24, 0.26, 0.28))
    b.tube("metal", [c + UP * 0.3, c + UP * 0.62], [0.8, 0.7], 16, COPPER)
    b.ring("aether", c + UP * 0.02, (0, 0, 1), 1.40, 0.08, 20, WHITE)
    b.tube("metal", [tip + Vector((0.3, 0.3, 0)), c + Vector((0.9, 0.5, 3.0)), c + Vector((0.5, 0, 0.6))], 0.05, 6, BLACK)
    for i in range(22):
        make = b.rnd.choice((bit_plate, bit_beam, bit_gear, bit_pipe, bit_rod))
        a, d = b.rnd.uniform(0, 6.28), b.rnd.uniform(0, 1.15)
        with frame(b, aim(c + Vector((math.cos(a) * d, math.sin(a) * d, -0.35 - b.rnd.uniform(0, 0.9) * (1.3 - d))), (b.rnd.uniform(-0.5, 0.5), b.rnd.uniform(-0.5, 0.5), 1), b.rnd.uniform(0, 360), b.rnd.uniform(-50, 50))):
            make(b)
    b.ladder((-2.5, -1.0, -0.4), (-2.35, -1.0, 1.95), 0.5, RUSTED)
    b.light("aether", *(c + Vector((0, 0, -1.4))), 9)
    b.light("flood", 0, -2.8, 5.0, 18)
    return b


def big_plate(b):
    sheet(b, b.rnd.uniform(2.2, 4.4), b.rnd.uniform(1.6, 2.6), b.rnd.choice(("rustplate", "rustplate", "corrugated")), tint=rusty(b), nx=3, ny=2, bend=0.5)


def big_beam(b):
    k, s, t = b.rnd.uniform(1.8, 3.6), b.rnd.uniform(0.3, 0.45), rusty(b)
    for z, w, h in ((-s * 0.42, s, s * 0.16), (s * 0.42, s, s * 0.16), (0, s * 0.16, s * 0.7)):
        b.beam("rust", (-k, 0, z), (k, 0, z), w, h, t)


def big_pipe(b):
    k = b.rnd.uniform(1.2, 2.6)
    pipe(b, (-k, 0, 0.2), (k, 0, 0.3), b.rnd.uniform(0.25, 0.55), rusty(b), sides=10)


def big_gear(b):
    gear(b, b.rnd.uniform(0.8, 1.7), 0.28, b.rnd.choice((14, 18, 22)), 5, tint=rusty(b))


def big_drum(b):
    drum(b, 0, 0, 0, b.rnd.choice(PATCH + RUST), lying=b.rnd.uniform(0, 360))


def mountain(b, m, counts, low=24):
    m.skin(b, "rust", (0.46, 0.41, 0.39), 9, 24, 0.3)
    for make, n in counts:
        lie(b, m, make, n, 0.92, -0.12, 22)
    lie(b, m, bit_plate, low, 1.02, -0.03, 14)
    lie(b, m, bit_pipe, low // 3, 1.0, -0.03, 20)


def tv_rust_heap():
    """The mountain: ten metres of plate, beam and boiler, a ship's funnel stuck in its side."""
    b = Build("tv_rust_heap", 87)
    m = Mound(9.5, 7.6, 9.2, 11, 0.28, 1.35)
    mountain(b, m, ((big_plate, 42), (big_beam, 18), (big_pipe, 9), (big_gear, 7), (big_drum, 5)), 18)
    with frame(b, Matrix.Translation((-3.4, -2.6, 3.4)) @ Matrix.Rotation(math.radians(38), 4, "Y") @ Matrix.Rotation(math.radians(28), 4, "X")):
        b.tube("rustplate", [(0, 0, -1.5), (0, 0, 5.2)], 1.05, 18, (0.95, 0.72, 0.45), cap=False)
        b.tube("rust", [(0, 0, 4.0), (0, 0, 5.3)], 1.08, 18, grey(0.35), cap_mat="rust")
        b.ring("metal", (0, 0, 3.9), (0, 0, 1), 1.12, 0.1, 18, BRASS)
    with frame(b, Matrix.Translation((3.6, -2.4, 4.0)) @ Matrix.Rotation(math.radians(64), 4, "X") @ Matrix.Rotation(0.5, 4, "Y")):
        gear(b, 2.3, 0.36, 28, 7, tint=RUST[2])
    b.beam("rust", (0.6, 0.8, 7.0), (1.9, 1.6, 12.6), 0.34, 0.1, RUST[1])
    b.beam("rust", (0.7, 0.8, 7.0), (2.0, 1.6, 12.6), 0.1, 0.34, RUST[1])
    return b


def tv_rust_heap_b():
    """A long low bank of engines, boilers and tin."""
    b = Build("tv_rust_heap_b", 88)
    m = Mound(8.6, 4.4, 4.6, 23, 0.32, 1.5)
    mountain(b, m, ((big_plate, 28), (big_beam, 10), (big_pipe, 9), (big_gear, 6), (big_drum, 6)), 18)
    with frame(b, Matrix.Translation((-2.4, -1.6, 2.2)) @ Matrix.Rotation(math.radians(20), 4, "Z") @ Matrix.Rotation(math.radians(14), 4, "Y")):
        b.tube("rustplate", [(-2.4, 0, 0), (2.2, 0, 0)], 1.1, 18, grey(0.92), cap_mat="rust")
        for x in (-1.8, 0, 1.7):
            b.tube("rust", [(x - 0.07, 0, 0), (x + 0.07, 0, 0)], 1.15, 18, RUST[1])
    with frame(b, Matrix.Translation((3.8, -1.5, 2.0)) @ Matrix.Rotation(math.radians(70), 4, "X")):
        gear(b, 1.6, 0.3, 24, 6, tint=RUST[0])
    return b


def tv_rust_wreck():
    """The after half of a steamer drawn up the beach, cut open amidships: plating, then bare ribs. The cut end is at +X."""
    b = Build("tv_rust_wreck", 89)
    st = [(-15, 1.9, 0.5, 0.6, 3.3), (-13, 3.0, 1.9, 2.2, 3.1), (-8, 3.9, 3.5, 2.9, 2.7), (0, 4.2, 4.1, 3.0, 2.4), (14, 4.2, 4.1, 3.0, 2.4)]
    black, below, white = (0.42, 0.40, 0.40), (0.85, 0.42, 0.32), (0.95, 0.88, 0.78)

    def ribs(x):
        i = next(i for i in range(len(st) - 1) if x <= st[i + 1][0])
        t = (x - st[i][0]) / (st[i + 1][0] - st[i][0])
        _, d, w, k, h = (p + (q - p) * t for p, q in zip(st[i], st[i + 1]))
        return [Vector(v) for v in ((x, 0, -k), (x, w * 0.72, -k * 0.82), (x, w, 0.25), (x, (w + d) / 2 + 0.02, h * 0.55), (x, d, h), (x, d + 0.02, h + 0.8))]

    def other(p):
        return Vector((p.x, -p.y, p.z))
    with b.at(0, 0, 1.9, 0, 9):          # settled on her bilge
        n = 23
        xs = [-15 + 29 * i / n for i in range(n + 1)]
        tints = [below, below, black, black, white]
        for i, (x0, x1) in enumerate(zip(xs, xs[1:])):
            p, q = ribs(x0), ribs(x1)
            for s in (1, -1):
                for k, t in enumerate(tints):
                    # Whole aft, then torn, then only ribs; the bottom goes last.
                    gone = x1 > 1.5 + b.rnd.uniform(-3, 3) + (5 if k < 2 else 0) + (2 if s > 0 else 0) or (x1 > -9 and b.rnd.random() < 0.05)
                    if gone:
                        continue
                    f = [p[k], q[k], q[k + 1], p[k + 1]]
                    f = f if s > 0 else [other(v) for v in f][::-1]
                    f = f[::-1]
                    b.face("rustplate", f, b.tone(t, 0.1))
                    b.face("rust", f[::-1], b.tone((0.40, 0.33, 0.30), 0.2))
            for s in (1, -1):
                line = [v if s > 0 else other(v) for v in p]
                if x0 > -11:
                    cut = 5 if b.rnd.random() < 0.75 or x0 < 0 else b.rnd.choice((3, 4))
                    for u, v in zip(line[:cut], line[1:cut + 1]):
                        b.beam("rust", u, v, 0.2, 0.16, RUST[i % 4])
        b.beam("rust", (-14, 0, -2.4), (-9, 0, -2.95), 0.35, 0.4, RUST[1])
        b.beam("rust", (-9, 0, -2.95), (14.5, 0, -3.02), 0.35, 0.4, RUST[1])
        # What is left of her deck, bulkheads and house.
        for x0, x1 in ((-14.5, -8), (-8, -2.5)):
            a, c = ribs(x0)[4], ribs(x1)[4]
            b.face("plank", [a, c, other(c), other(a)][::-1], (0.8, 0.7, 0.62), (1, 0, 0))
            b.face("plank", [a, c, other(c), other(a)], grey(0.4), (1, 0, 0))
        for x in (-8, -2.5):
            r = ribs(x)[:5]
            f = [other(v) for v in r[:0:-1]] + r
            b.face("rustplate", f, RUST[1])
            b.face("rustplate", f[::-1], RUST[0])
        storey(b, "rustplate", (-12.0, -2.4), (-6.0, 2.4), 2.7, 5.2, [("win", (0.8, 1.8, 3.6, 4.5)), ("win", (2.6, 3.6, 3.6, 4.5))], [], [("win", (2.6, 3.6, 3.6, 4.5))], [], white, 0.8)
        b.box("plank", (-12.4, -2.8, 5.2), (-5.6, 2.8, 5.35), (0.7, 0.6, 0.5))
        b.tube("rustplate", [(-9.6, 0, 5.3), (-9.6, 0, 7.6)], 1.0, 16, (0.95, 0.70, 0.42), cap_mat="rust")
        # Screw and rudder.
        with frame(b, Matrix.Translation((-15.3, 0, -0.9)) @ Matrix.Rotation(math.pi / 2, 4, "Y")):
            b.tube("metal", [(0, 0, -0.3), (0, 0, 0.9)], 0.24, 10, BRASS)
            for i in range(4):
                a = math.tau * i / 4
                with frame(b, Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0.85, 0, 0)) @ Matrix.Rotation(0.6, 4, "X")):
                    sheet(b, 1.3, 0.75, "metal", 0.04, BRASS, 2, 2, 0.05)
        b.box("rustplate", (-16.6, -0.08, -2.2), (-15.6, 0.08, 2.2), RUST[0])
    # Cut plates laid out on the sand, props under her side.
    for x, y in ((6, -6.2), (9.5, -6.6), (12.4, 5.6)):
        with frame(b, aim((x, y, 0.15), (0.05, 0.05, 1), b.rnd.uniform(0, 360))):
            big_plate(b)
    for x in (-10, -5, 0):
        b.beam("timber", (x, -7.2, -1.2), (x + 0.2, -3.9, 2.4), 0.3, 0.3, TIMBER)
    return b


GLYPHS = {
    "R": "0001 0111 1112 1202 6210", "U": "0100 0010 1011", "S": "1101 0102 0212 1210 1000", "T": "0111 5150",
    "Y": "0152 1152 5250", "A": "0051 5110 7282", "D": "0001 0161 6113 1314 1460 6000",
}
_X = {"0": 0.0, "1": 1.0, "5": 0.5, "6": 0.55, "7": 0.22, "8": 0.78}
_Z = {"0": 0.0, "1": 1.0, "2": 0.48, "3": 0.68, "4": 0.32}


def lettering(b, text, z, w, h, y, tint):
    """Letters cut from bar, centred on x 0, facing -Y. A stroke is x z x z by the tables above."""
    step_x = w * 1.42
    x = -(len(text) * step_x - (step_x - w)) / 2
    for ch in text:
        for s in GLYPHS[ch].split():
            p, q = Vector((x + _X[s[0]] * w, y, z + _Z[s[1]] * h)), Vector((x + _X[s[2]] * w, y, z + _Z[s[3]] * h))
            d = (q - p).normalized() * 0.09
            b.beam("metal", p - d, q + d, 0.12, 0.2, tint, 0.03)
        x += step_x


def tv_rust_gate():
    """Arch over the way in: towers of girder and scrap, the yard's name in brass, a ship's cog over all. 13 m between."""
    b = Build("tv_rust_gate", 90)
    red = (0.50, 0.24, 0.17)
    for s in (-1, 1):
        for x in (7.0, 8.8):
            for y in (-0.9, 0.9):
                b.girder((s * x, y, -2.0), (s * x, y, 8.8), 0.3, red)
        for z in (0.3, 2.9, 5.5):
            for y in (-0.9, 0.9):
                b.beam("metal", (s * 7.0, y, z), (s * 8.8, y, z + 2.4), 0.12, 0.12, red)
                b.beam("metal", (s * 8.8, y, z), (s * 7.0, y, z + 2.4), 0.12, 0.12, red)
        # Scrap packed into the cage.
        for z, make in ((0.5, "boiler"), (2.5, "cogs"), (4.6, "plate")):
            if make == "boiler":
                b.tube("rustplate", [(s * 7.9, 0, 0), (s * 7.9, 0, 2.4)], 0.82, 14, grey(0.9), cap_mat="rust")
            elif make == "cogs":
                for k in range(5):
                    with b.at(s * 7.9, 0, 2.6 + k * 0.36, k * 13):
                        gear(b, 0.85 - 0.05 * (k % 3), 0.24, 14, 5, tint=RUST[k % 4])
            else:
                for k in range(8):
                    with b.at(s * 7.9, 0, 4.7 + k * 0.3, b.rnd.uniform(-15, 15)):
                        b.box("rustplate", (-0.8, -0.75, 0), (0.8, 0.75, 0.2), rusty(b))
        b.box("stone", (s * 7.9 - 1.6, -2.05, -2.5), (s * 7.9 + 1.4, 2.05, 0.3), grey(0.75), skip="z")
        with b.at(s * 6.75, -1.0, 4.6):
            b.bracket_lamp(0, 0, 0, 0.6)
    for y in (-0.7, 0.7):
        for z in (7.2, 9.4):
            b.girder((-9.0, y, z), (9.0, y, z), 0.3, red)
        for i in range(12):
            x = -9 + i * 1.5
            b.beam("metal", (x, y, 7.2 if i % 2 else 9.4), (x + 1.5, y, 9.4 if i % 2 else 7.2), 0.09, 0.09, RUSTED)
    b.box("rustplate", (-6.5, -0.76, 7.4), (6.5, 0.76, 9.25), grey(0.62), skip="xX")
    for turn in (0, 180):
        with b.at(0, 0, 0, turn):
            lettering(b, "RUSTYARD", 7.65, 0.98, 1.35, -0.95, (1.0, 0.72, 0.32))
    with frame(b, Matrix.Translation((0, 0, 11.3)) @ Matrix.Rotation(math.pi / 2, 4, "X")):
        gear(b, 1.9, 0.4, 22, 6, "metal", (0.72, 0.46, 0.22))
    for s in (-1, 1):
        b.beam("metal", (s * 3.2, 0, 9.5), (s * 1.0, 0, 10.8), 0.2, 0.2, red)
    return b


def tv_rust_wall():
    """Six metres of yard wall: whatever plate was to hand between girders. Both sides show."""
    b = Build("tv_rust_wall", 91)
    for x in (-2.9, 0.0, 2.9):
        b.girder((x, 0.0, -1.5), (x + b.rnd.uniform(-0.06, 0.06), 0, 3.7), 0.24, RUSTED)
    x = -3.0
    for i, w in enumerate((1.3, 0.9, 1.5, 1.1, 1.35)):
        h = (3.3, 4.1, 2.9, 3.8, 3.4)[i]
        with frame(b, Matrix.Translation((x + w / 2, -0.17 - 0.05 * (i % 2), h / 2 - 0.3)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(b.rnd.uniform(-0.05, 0.05), 4, "Z")):
            sheet(b, w + 0.1, h + 0.6, ("rustplate", "corrugated", "rustplate", "corrugated", "rustplate")[i], 0.05, (PATCH[0], RUST[0], RUST[2], PATCH[1], PATCH[2])[i], 2, 4, 0.03)
        x += w - 0.03
    b.beam("rust", (-3.0, -0.05, 2.6), (3.0, -0.05, 2.5), 0.1, 0.2, RUST[1])
    b.beam("rust", (-3.0, -0.05, 0.9), (3.0, -0.05, 1.0), 0.1, 0.2, RUST[1])
    with frame(b, Matrix.Translation((-1.2, -0.32, 1.7)) @ Matrix.Rotation(math.pi / 2, 4, "X")):
        gear(b, 0.7, 0.1, 16, 5, tint=RUST[0])
    b.tube("rust", [(-3.0, 0.05, 3.75), (0.2, 0.05, 3.85), (3.0, 0.05, 3.7)], 0.13, 8, RUST[2])
    for x in (-1.9, 0.9, 2.2):
        b.beam("rust", (x, 0.05, 3.7), (x + 0.15, 0.0, 4.4), 0.07, 0.07, RUST[3])
    return b


TARGETS = {f.__name__: f for f in (tv_rust_boiler, tv_rust_stack, tv_rust_hull, tv_rust_car, tv_rust_breaker, tv_rust_magnet, tv_rust_heap, tv_rust_heap_b,
                                   tv_rust_wreck, tv_rust_gate, tv_rust_wall)}

if __name__ == "__main__":
    export(TARGETS, lambda name: "town" if name == "tv_rust_wall" else "buildings")
