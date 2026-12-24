"""Coast Figment maps' own pieces: a stranded submarine (Beach), a light station (Shore), a sea fort on legs (Ocean),
an islanders' longhouse (Tropical Island) and a sulphur works (Volcanic Island), with what stands along the way to each.

Run headless:  blender -b --factory-startup --python tools/blender/build_coast_maps.py -- [name ...]
Writes doodads/buildings/cm_*.glb (large, fronts face -Y), town/cm_*.glb (small) and props/cm_*.glb (spans).
JourneyBuilder.gd places them. Spans run 10 m along X with their ends at z 0.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_desert import *  # noqa: E402,F403
from region_kit import thatch, thatch_gables  # noqa: E402

SEAGREEN = (0.56, 0.68, 0.60)
HULLRED = (0.78, 0.34, 0.25)
WEED = (0.22, 0.30, 0.16)
CHALK = (0.94, 0.93, 0.88)
SIGNAL = (0.72, 0.16, 0.10)
SLATE = (0.52, 0.56, 0.60)
CONCRETE = (0.66, 0.67, 0.64)
FORT = (0.44, 0.40, 0.36)
BAMBOO = (0.92, 0.80, 0.50)
STRAW = (0.95, 0.82, 0.55)
SULPHUR = (0.95, 0.82, 0.20)
BASALT = (0.34, 0.31, 0.30)
CLOTHS = [(0.76, 0.26, 0.16), (0.92, 0.70, 0.24), (0.20, 0.50, 0.50), (0.90, 0.86, 0.74)]


def cord(b, p, q, sag=0.4, r=0.03, n=6, tint=(0.55, 0.45, 0.32), sides=4):
    p, q = Vector(p), Vector(q)
    b.tube("linen", [p.lerp(q, i / n) - Vector((0, 0, sag * (1 - (2 * i / n - 1) ** 2))) for i in range(n + 1)], r, sides, tint, cap=False)


def rope_coil(b, x, y, z=0.0, r=0.4, n=3):
    for k in range(n):
        b.ring("linen", (x, y, z + 0.05 + 0.08 * k), (0, 0, 1), r - 0.03 * k, 0.09, 12, (0.72, 0.6, 0.42))


def house(b, x0, x1, y0, y1, h, ridge, wall, roof, front, tint=WHITE, frame_tint=IRON, door_tint=(0.3, 0.42, 0.42), side=1, back=2, lit=0.95):
    """Plain gabled house, ridge along X. front: openings; ones starting under 0.6 m are doors."""
    for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, 0, turn):
            holes = front if turn == 0 else spaced(w, back if turn == 180 else side, 1.0, 1.2, 2.7)
            b.wall(wall, w, -0.5, h, holes, foot=0.6)
            for o in holes:
                b.door(o, tint=door_tint) if o[2] < 0.6 else b.window(o, 2, 3, frame_tint, lit=lit)
    b.roof(roof, x0, x1, y0, y1, h, ridge, 0.4)
    for s, x in ((-1, x0), (1, x1)):
        b.gable(wall, y0, y1, h, ridge, x, s)


# ---------------------------------------------------------------- Beach: the submarine

def cm_submarine():
    """A submarine stranded broadside on, heeled over: conning tower, deck gun, saw-toothed bow, a hole torn in her side
    with the engine room lit behind it, and the shipwrights' staging against her."""
    b = Build("cm_submarine", 701)
    cy = 6.2
    n, sides = 16, 16
    xs = [-17 + 34 * i / n for i in range(n + 1)]

    def rad(x):
        t = (x + 17) / 34
        return 3.5 * max(0.05, min(1, t / 0.34)) ** 0.55 * max(0.05, min(1, (1 - t) / 0.26)) ** 0.5

    with frame(b, Matrix.Translation((0, cy, 2.55)) @ Matrix.Rotation(math.radians(9), 4, "X") @ Matrix.Rotation(math.radians(-3), 4, "Y")):
        def pt(i, j):
            r, a = rad(xs[i]), math.tau * j / sides
            return Vector((xs[i], math.sin(a) * r, math.cos(a) * r * 1.08))
        torn = {(9, 11), (10, 11), (9, 12), (10, 12), (11, 12), (10, 10)}
        for i in range(n):
            for j in range(sides):
                if (i, j) in torn:
                    continue
                q = [pt(i, j), pt(i + 1, j), pt(i + 1, (j + 1) % sides), pt(i, (j + 1) % sides)]
                low = math.cos(math.tau * (j + 0.5) / sides) < -0.1
                t = b.tone(HULLRED if low else SEAGREEN, 0.12)
                if low and b.rnd.random() < 0.2:
                    t = b.tone(WEED, 0.2)
                b.face("rustplate" if low else "plate", q, t, (1, 0, 0))
                if (i + 1, j) in torn or (i - 1, j) in torn or (i, j + 1) in torn or (i, j - 1) in torn:
                    b.face("rustplate", [Vector((p.x, p.y * 0.96, p.z * 0.96)) for p in q[::-1]], RUSTED, (1, 0, 0))
        for x in (-11, -5.5, 0, 5.5, 10.5):      # frames standing proud, a brass band amidships
            r = rad(x)
            pts = [Vector((x, math.sin(math.tau * j / sides) * r * 1.012, math.cos(math.tau * j / sides) * r * 1.093)) for j in range(sides)]
            for p, q in zip(pts, pts[1:] + pts[:1]):
                b.beam("metal", p, q, 0.12, 0.16, BRASS if x == 0 else IRON)
        # Engine room behind the tear.
        b.box("rust", (1.6, -0.4, -2.0), (7.4, 0.2, 1.6), grey(0.35))
        for z in (-0.8, 0.5):
            b.tube("metal", [(2.0, -1.2, z), (7.0, -1.2, z)], 0.28, 8, BRASS)
        b.cyl("aether", 4.4, -1.5, -1.4, 0.9, 0.42, sides=10)
        for z in (-1.4, 0.8):
            b.cyl("metal", 4.4, -1.5, z, z + 0.18, 0.5, sides=10, tint=BRASS)
        # Deck, conning tower, periscopes, gun.
        b.box("plank", (-11.5, -0.95, 3.72), (11.0, 0.95, 3.9), grey(0.62), along=(1, 0, 0))
        for k in range(12):
            for y in (-0.9, 0.9):
                b.beam("metal", (-11.0 + 2.0 * k, y, 3.3), (-11.0 + 2.0 * k, y, 3.75), 0.08, 0.08, IRON)
        prof = [(-3.6, 0.0), (-2.4, -1.15), (1.6, -1.25), (3.4, 0.0), (1.6, 1.25), (-2.4, 1.15)]
        for (x0, y0), (x1, y1) in zip(prof, prof[1:] + prof[:1]):
            b.face("plate", [(x0, y0, 3.7), (x1, y1, 3.7), (x1 * 0.92, y1, 7.0), (x0 * 0.92, y0, 7.0)], b.tone(SEAGREEN, 0.08))
        b.face("plank", [(x * 0.92, y, 6.7) for x, y in prof], grey(0.6))
        rim = [(x * 0.92, y, 7.0) for x, y in prof]
        for p, q in zip(rim, rim[1:] + rim[:1]):
            b.beam("metal", p, q, 0.16, 0.18, BRASS)
        b.rail_guard([(-3.4, -0.9, 6.95), (-5.4, -0.8, 6.95), (-5.4, 0.8, 6.95), (-3.4, 0.9, 6.95)], 1.0, IRON)
        b.box("plank", (-5.5, -0.85, 6.8), (-3.2, 0.85, 6.95), grey(0.6))
        b.beam("metal", (-5.2, 0, 3.9), (-5.2, 0, 6.8), 0.14, 0.14, IRON)
        for x, z in ((0.4, 10.4), (-0.7, 9.4)):
            b.cyl("metal", x, 0, 6.6, z, 0.13, sides=8, tint=(0.5, 0.5, 0.5))
            b.box("metal", (x - 0.18, -0.34, z), (x + 0.18, 0.12, z + 0.36), BRASS)
            b.box("glass", (x - 0.12, -0.36, z + 0.08), (x + 0.12, -0.33, z + 0.28), skip="Y")
        with b.at(0.2, -1.27, 5.3):              # her number, on the tower
            for k, w in enumerate((0.16, 0.5, 0.5)):
                b.box("stucco", (-0.9 + k * 0.7, -0.03, -0.5), (-0.9 + k * 0.7 + w, 0.0, 0.5), CHALK, skip="Y")
                if w > 0.2:
                    b.box("plate", (-0.76 + k * 0.7, -0.05, -0.36 + 0.4 * (k - 1)), (-0.63 + k * 0.7, -0.01, 0.02 + 0.36 * (k - 1)), SEAGREEN, skip="Y")
        b.cyl("metal", 6.6, 0, 3.85, 4.5, 0.75, 0.55, 12, IRON)
        b.box("metal", (6.0, -0.5, 4.5), (7.4, 0.5, 5.2), SEAGREEN)
        b.tube("metal", [(7.2, 0, 4.95), (8.4, 0, 5.1), (11.4, 0, 5.5)], [0.24, 0.17, 0.12], 10, IRON)
        for k in range(9):                       # net cutter over the bow
            p, q = Vector((11.0 + 0.62 * k, 0, 4.0 - 0.1 * k)), Vector((11.62 + 0.62 * k, 0, 3.9 - 0.1 * k))
            b.beam("metal", p, q, 0.14, 0.14, IRON)
            b.face("metal", [p, q, (p + q) / 2 + Vector((0.1, 0, 0.55))], IRON)
            b.face("metal", [q, p, (p + q) / 2 + Vector((0.1, 0, 0.55))], IRON)
        b.beam("metal", (16.4, 0, 3.1), (16.9, 0, 0.3), 0.14, 0.14, IRON)
        for z in (0.7, -0.8):                    # torpedo doors
            b.tube("metal", [(14.6, -1.55, z), (15.5, -1.45, z)], 0.42, 12, BRASS)
        # Propeller, rudder, planes.
        for y in (-1.3,):
            b.tube("metal", [(-14.4, y, -0.6), (-17.0, y, -0.6)], 0.16, 8, BRASS)
            hub = Vector((-17.0, y, -0.6))
            b.tube("metal", [hub, hub + Vector((-0.5, 0, 0))], [0.32, 0.08], 10, BRASS)
            for a in range(4):
                d = Vector((0, math.cos(a * 1.571 + 0.5), math.sin(a * 1.571 + 0.5)))
                s = Vector((0.3, -d.z * 0.42, d.y * 0.42))
                two(b, "metal", [hub + d * 0.2 - s * 0.4, hub + d * 0.2 + s * 0.4, hub + d * 1.6 + s, hub + d * 1.6 - s], BRASS, d)
        plate(b, "plate", [(-17.6, -2.2), (-15.4, -2.0), (-15.4, 2.4), (-17.2, 1.9)], -0.08, 0.08, HULLRED)
        b.box("plate", (11.8, -3.6, 0.6), (13.6, -1.4, 0.76), SEAGREEN)
    b.light("aether", 4.4, 1.6, 2.6, 14)
    # Sand heaped along her keel.
    for x, y, rx, ry, h in ((-9, 4.2, 6.5, 2.6, 1.0), (11, 4.4, 6.0, 2.6, 1.1), (0, 9.4, 14, 3.0, 1.6)):
        with b.at(x, y):
            Mound(rx, ry, h, int(x) + 40).skin(b, "soil", SAND_STONE, 5, 14)
    # Staging and ladder by the tear, plates stacked, a lamp.
    for x in (0.6, 4.4, 8.2):
        for y in (0.2, 1.8):
            b.beam("timber", (x, y, -0.4), (x, y, 5.0), 0.14)
        b.beam("timber", (x, 0.1, 2.4), (x, 1.9, 2.4), 0.12)
        b.beam("timber", (x, 0.1, 4.0), (x, 1.9, 4.0), 0.12)
    for x in (0.6, 4.4):
        b.beam("timber", (x, 0.2, 0.2), (x + 3.8, 0.2, 2.3), 0.08)
    for z in (2.46, 4.06):
        b.box("plank", (0.2, 0.1, z), (8.6, 1.9, z + 0.07), (0.8, 0.68, 0.52), along=(1, 0, 0))
    b.ladder((9.2, 0.0, 0), (8.5, 0.7, 4.3), 0.5, (0.6, 0.48, 0.32))
    b.lamp(4.4, 0.1, 4.0)
    for k in range(3):
        with b.at(-3.0 + 0.15 * k, 0.0, 0.08 + 0.12 * k, 8 * k):
            sheet(b, 2.6, 1.6, "plate", 0.02, b.tone(SEAGREEN, 0.1), torn=0.0)
    drum(b, -5.6, 0.2, 0, SIGNAL)
    drum(b, -6.4, 0.7, 0, (0.5, 0.42, 0.3))
    return b


def cm_flag():
    """A stake with a red pennant: the lane between the mines is cleared this side."""
    b = Build("cm_flag", 702)
    b.tube("timber", [(0, 0, -0.5), (0.05, 0, 2.5)], [0.05, 0.035], 6, (0.85, 0.75, 0.6))
    two(b, "linen", [(0.05, 0, 2.4), (0.55, 0.1, 2.28), (0.55, 0.1, 1.98), (0.04, 0, 1.85)], SIGNAL, (0, 0, 1))
    two(b, "linen", [(0.55, 0.1, 2.28), (1.1, -0.02, 2.1), (1.1, -0.02, 2.06), (0.55, 0.1, 1.98)], mul(SIGNAL, 0.85), (0, 0, 1))
    b.box("plank", (-0.24, -0.05, 1.05), (0.26, -0.01, 1.4), CHALK)
    b.beam("metal", (-0.1, -0.06, 1.12), (0.12, -0.06, 1.33), 0.05, 0.02, SIGNAL)
    b.beam("metal", (0.12, -0.06, 1.12), (-0.1, -0.06, 1.33), 0.05, 0.02, SIGNAL)
    b.cyl("linen", 0, 0, 0.9, 0.98, 0.08, sides=6, tint=SIGNAL)
    return b


def horned(b, r, tint, broken=False):
    for k in range(6):
        a0, a1 = math.pi * k / 6 - math.pi / 2, math.pi * (k + 1) / 6 - math.pi / 2
        b.tube("rustplate", [(0, 0, r * math.sin(a0)), (0, 0, r * math.sin(a1))], [max(0.02, r * math.cos(a0)), max(0.02, r * math.cos(a1))], 12, b.tone(tint, 0.06), cap=False)
    b.tube("metal", [(0, 0, -0.07), (0, 0, 0.07)], r * 1.04, 12, IRON)
    for el, m in ((55, 4), (5, 5), (-45, 4)):
        for i in range(m):
            a, e = math.tau * (i + el / 100) / m, math.radians(el)
            d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
            b.tube("metal", [d * r * 0.95, d * r * 1.2], 0.07, 6, BRASS)
            b.tube("aether", [d * r * 1.2, d * r * 1.27], 0.05, 6)


def cm_mine():
    """Two horned sea mines washed up, one on its anchor sinker, chain across the sand."""
    b = Build("cm_mine", 703)
    with b.at(-0.9, 0.2, 0.62, 20, 15):
        horned(b, 0.95, (0.42, 0.34, 0.30))
    with b.at(1.5, 0.7, 1.35):
        horned(b, 0.75, (0.50, 0.28, 0.2))
    b.box("rust", (1.0, 0.2, -0.2), (2.0, 1.2, 0.6))
    for x in (1.1, 1.9):
        b.ring("metal", (x, 0.1, 0.12), (1, 0, 0), 0.18, 0.08, 10, IRON)
    for k in range(13):
        x, y = -0.2 + 0.13 * k, -0.9 - 0.3 * math.sin(k * 0.6)
        b.ring("metal", (x, y, 0.06 + 0.03 * (k % 2)), (0, 0.4 if k % 2 else 0.0, 1), 0.09, 0.035, 6, RUSTED)
    b.light("aether", 0.2, -0.4, 1.4, 6)
    return b


def cm_divebell(name="cm_divebell"):
    """Diving bell hung from its frame, the hand pump and hoses beside it."""
    b = Build(name, 704)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.beam("timber", (sx * 1.9, sy * 1.2, -0.4), (sx * 0.9, 0, 4.3), 0.17, tint=grey(0.8))
        b.beam("timber", (sx * 1.65, -0.95, 0.75), (sx * 1.65, 0.95, 0.75), 0.12)
    b.girder((-1.4, 0, 4.35), (1.4, 0, 4.35), 0.26, RUSTED)
    for k in range(5):
        b.ring("metal", (0, 0, 3.98 - 0.16 * k), (1, 0, 0) if k % 2 else (0, 1, 0), 0.1, 0.04, 6, IRON)
    prof = [(1.0, 0.85), (0.98, 1.9), (0.85, 2.6), (0.5, 3.05), (0.15, 3.2)]
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        b.cyl("metal", 0, 0, z0, z1, r0, r1, 14, (0.66, 0.40, 0.26), cap=False)
    for z, r in ((0.85, 1.04), (1.9, 1.02), (2.6, 0.9)):
        b.cyl("metal", 0, 0, z, z + 0.12, r, sides=14, tint=BRASS)
    for a in (-90, -18, 54, 126, 198):
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        c = d * 0.95 + Vector((0, 0, 1.6))
        b.tube("metal", [c, c + d * 0.13], 0.29, 12, BRASS)
        b.tube("glass", [c, c + d * 0.15], 0.2, 12)
    b.light("amber", 0, -1.6, 1.6, 7)
    with b.at(2.7, -0.4):                        # pump
        b.box("timber", (-0.6, -0.4, 0), (0.6, 0.4, 0.55), (0.42, 0.24, 0.18))
        for x in (-0.3, 0.3):
            b.cyl("metal", x, 0, 0.55, 1.05, 0.15, sides=10, tint=BRASS)
        b.beam("metal", (-0.8, 0, 1.3), (0.8, 0, 1.12), 0.07, 0.07, IRON)
        b.beam("metal", (0, 0, 0.55), (0, 0, 1.25), 0.08, 0.08, IRON)
    pts = [(2.3, -0.5, 0.45), (1.9, -1.2, 0.08), (0.9, -1.7, 0.07), (-0.4, -1.5, 0.07), (-1.3, -1.9, 0.07), (-1.9, -1.3, 0.2)]
    b.tube("hide", pts, 0.06, 6, (0.35, 0.18, 0.14))
    rope_coil(b, -2.4, -0.7)
    return b


def cm_salvage():
    """Salvors' camp: sail awning, a hand winch bedded in the sand, torpedo on trestles, crates."""
    b = Build("cm_salvage", 705)
    for x, z in ((-2.3, 2.5), (0.9, 2.6)):
        b.beam("timber", (x, -0.6, -0.4), (x, -0.6, z), 0.09)
        b.beam("timber", (x, 1.9, -0.4), (x, 1.9, z - 0.8), 0.09)
        cord(b, (x, -0.6, z), (x - 0.2, -1.9, 0.02), 0.05, 0.015, 2)
    rows = [[(-2.5 + 1.2 * i, -0.75 + 1.4 * j, 2.52 - 0.4 * j - 0.16 * math.sin(math.pi * i / 3) - 0.1 * (j == 1)) for i in range(4)] for j in range(3)]
    for r0, r1 in zip(rows, rows[1:]):
        for i in range(3):
            two(b, "sack", [r0[i], r0[i + 1], r1[i + 1], r1[i]], b.tone(CANVAS, 0.06), (0, 1, 0))
    for x in (-1.7, 0.2):                        # torpedo on trestles
        b.beam("timber", (x, 0.3, 0), (x, 0.6, 0.75), 0.08)
        b.beam("timber", (x, 0.9, 0), (x, 0.6, 0.75), 0.08)
    b.tube("metal", [(-2.6, 0.6, 0.98), (-2.2, 0.6, 0.98), (0.6, 0.6, 0.98), (0.95, 0.6, 0.98), (1.05, 0.6, 0.98)], [0.1, 0.24, 0.24, 0.17, 0.05], 12, (0.62, 0.62, 0.6))
    b.tube("metal", [(0.3, 0.6, 0.98), (0.42, 0.6, 0.98)], 0.25, 12, SIGNAL)
    for a in range(4):
        d = Vector((0, math.cos(a * 1.571 + 0.785), math.sin(a * 1.571 + 0.785)))
        two(b, "metal", [Vector((-2.65, 0.6, 0.98)) + d * 0.08, Vector((-2.2, 0.6, 0.98)) + d * 0.2, Vector((-2.35, 0.6, 0.98)) + d * 0.42, Vector((-2.7, 0.6, 0.98)) + d * 0.42], BRASS)
    with b.at(2.5, -0.4, 0, 18):                 # winch
        for y in (-0.55, 0.55):
            plate(b, "timber", [(-0.6, -0.3), (0.6, -0.3), (0.2, 1.1), (-0.2, 1.1)], y - 0.06, y + 0.06, grey(0.75))
        b.tube("linen", [(0, -0.5, 0.75), (0, 0.5, 0.75)], 0.27, 10, (0.72, 0.6, 0.42))
        b.ring("metal", (0, -0.75, 0.75), (0, 1, 0), 0.5, 0.07, 14, IRON)
        for a in range(3):
            d = Vector((math.cos(a * 2.09), 0, math.sin(a * 2.09))) * 0.5
            b.beam("metal", (0, -0.75, 0.75), Vector((0, -0.75, 0.75)) + d, 0.05, 0.05, IRON)
        cord(b, (0.2, 0, 0.5), (1.9, 0.1, 0.03), 0.12, 0.035, 4)
    crates(b, ((-3.0, -0.9, 0.7, 0), (-2.9, -1.7, 0.55, 0), (1.2, 1.8, 0.8, 0)))
    b.lamp(0.9, -0.62, 2.45, size=0.16)
    embers(b, -0.7, -1.7, 0.4, 5)
    return b


# ---------------------------------------------------------------- Shore: the light station

def cm_lightstation():
    """The light: a banded stone tower 21 m high, the keepers' house in its lee, the engine house with its fog horns,
    a storm wall with a gate in front."""
    b = Build("cm_lightstation", 711)
    cy, n = 8.0, 14
    b.cyl("cutstone", 0, cy, -0.6, 1.1, 4.0, 3.8, n, SLATE)
    lv = [(3.1, 1.1), (2.85, 4.6), (2.62, 8.1), (2.42, 11.6), (2.28, 15.2)]
    for k, ((r0, z0), (r1, z1)) in enumerate(zip(lv, lv[1:])):
        b.cyl("stucco", 0, cy, z0, z1, r0, r1, n, CHALK if k % 2 == 0 else SIGNAL, cap=False)
    b.cyl("cutstone", 0, cy, 15.2, 15.7, 2.5, 3.2, n, SLATE)
    b.cyl("metal", 0, cy, 15.7, 15.85, 3.3, sides=n, tint=IRON)
    ringpts = [(3.15 * math.cos(math.tau * i / n), cy + 3.15 * math.sin(math.tau * i / n), 15.85) for i in range(n + 1)]
    b.rail_guard(ringpts, 1.0, IRON)
    b.cyl("cutstone", 0, cy, 15.85, 16.6, 1.75, sides=10, tint=CHALK)
    for i in range(10):
        a0, a1 = math.tau * i / 10, math.tau * (i + 1) / 10
        p, q = Vector((1.7 * math.cos(a0), cy + 1.7 * math.sin(a0), 16.6)), Vector((1.7 * math.cos(a1), cy + 1.7 * math.sin(a1), 16.6))
        b.beam("metal", p, p + Vector((0, 0, 2.3)), 0.09, 0.09, BRASS)
        b.beam("metal", p + Vector((0, 0, 1.15)), q + Vector((0, 0, 1.15)), 0.06, 0.06, BRASS)
    b.cyl("glass", 0, cy, 16.6, 18.9, 0.75, 0.75, 10)
    for z in (16.9, 17.7, 18.5):
        b.cyl("metal", 0, cy, z, z + 0.1, 0.85, sides=10, tint=BRASS)
    b.cyl("metal", 0, cy, 18.9, 20.2, 2.05, 0.4, 10, VERDIGRIS)
    b.cyl("metal", 0, cy, 20.2, 20.7, 0.4, 0.3, 8, BRASS)
    b.cyl("metal", 0, cy, 20.7, 22.4, 0.05, 0.02, 5, IRON)
    b.light("flood", 0, cy - 2.6, 17.6, 26)
    steps(b, 0, cy - 3.6, 1.1, 2.0, 6, "cutstone", SLATE, 0.18, 0.3)
    b.box("cutstone", (-0.95, cy - 3.75, 1.1), (0.95, cy - 2.6, 3.9), SLATE)
    with b.at(-0.95, cy - 3.77, 1.1):
        b.wall("cutstone", 1.9, 0, 2.8, [(0.4, 1.5, 0.0, 2.2)], foot=0.6)
        b.door((0.4, 1.5, 0.0, 2.2), tint=SIGNAL)
    b.bracket_lamp(0, cy - 3.8, 3.75)
    for z, a in ((6.2, -90), (9.6, -65), (13.2, -110)):
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        r = 2.85 - (z - 4.6) * 0.058
        with b.at(d.x * r, cy + d.y * r, z, a + 90):
            b.box("cutstone", (-0.42, -0.1, -0.62), (0.42, 0.2, 0.62), SLATE)
            b.box("glass", (-0.27, -0.13, -0.45), (0.27, 0.0, 0.45), skip="Y")
    # Keepers' house, west.
    with b.at(0, 0):
        house(b, -14.2, -5.0, 5.0, 11.0, 3.7, 6.3, "stucco", "slate", [(0.9, 2.0, 1.2, 2.8), (2.9, 4.0, 1.2, 2.8), (4.9, 6.0, 0.2, 2.6), (7.0, 8.1, 1.2, 2.8)], door_tint=SIGNAL, frame_tint=CHALK)
        chimney(b, -13.0, 8.0, 4.8, 7.6, 2, SLATE, mat="cutstone")
        chimney(b, -6.4, 8.0, 4.8, 7.6, 2, SLATE, mat="cutstone")
        b.bracket_lamp(-7.4, 5.0, 3.1)
    b.box("cutstone", (-5.0, 6.6, -0.5), (-2.6, 9.4, 3.0), SLATE)           # link to the tower
    b.slope("slate", ((-5.0, 6.4, 3.0), (-2.6, 6.4, 3.0)), ((-5.0, 9.4, 4.0), (-2.6, 9.4, 4.0)))
    # Engine house with the fog horns, east.
    house(b, 5.6, 12.4, 5.6, 10.8, 3.4, 5.4, "brick", "slate", [(0.8, 2.0, 1.2, 2.8), (2.6, 4.2, 0.1, 2.7), (4.8, 6.0, 1.2, 2.8)], frame_tint=IRON, side=1, back=2)
    stack(b, 11.4, 9.6, 4.0, 8.4, 0.28, RUSTED)
    for s in (-1, 1):
        x = 9.0 + s * 1.05
        b.cyl("metal", x, 8.2, 5.0, 6.6, 0.16, sides=8, tint=IRON)
        b.tube("metal", [(x, 8.2, 6.6), (x, 7.7, 7.1), (x, 6.2, 7.2), (x, 4.6, 7.2), (x, 3.9, 7.2)], [0.16, 0.2, 0.32, 0.75, 1.1], 14, SIGNAL, cap=False)
        b.tube("metal", [(x, 3.95, 7.2), (x, 4.6, 7.2), (x, 6.0, 7.2)], [1.05, 0.7, 0.25], 14, grey(0.2), cap=False)
        b.ring("metal", (x, 3.9, 7.2), (0, 1, 0), 1.1, 0.1, 16, BRASS)
        b.beam("metal", (x, 5.7, 5.3), (x, 5.4, 6.9), 0.1, 0.1, IRON)
    with b.at(13.6, 8.0, 1.2, 90):               # compressed air tank
        b.tube("rustplate", [(-1.9, 0, 0), (-1.6, 0, 0), (1.6, 0, 0), (1.9, 0, 0)], [0.6, 0.9, 0.9, 0.6], 12, SEAGREEN)
        for x in (-1.1, 1.1):
            b.tube("metal", [(x - 0.05, 0, 0), (x + 0.05, 0, 0)], 0.94, 12, BRASS)
            b.box("cutstone", (x - 0.25, -0.7, -1.7), (x + 0.25, 0.7, -0.6), SLATE)
    # Storm wall, gateposts, a flagstaff.
    for x0, x1 in ((-15.0, -2.0), (2.0, 15.0)):
        b.box("cutstone", (x0, -0.4, -0.5), (x1, 0.4, 1.0), SLATE)
        b.box("cutstone", (x0, -0.5, 1.0), (x1, 0.5, 1.2), CHALK)
    for s in (-1, 1):
        b.box("cutstone", (s * 1.8 - 0.45, -0.55, -0.5), (s * 1.8 + 0.45, 0.55, 1.9), SLATE)
        b.box("cutstone", (s * 1.8 - 0.55, -0.65, 1.9), (s * 1.8 + 0.55, 0.65, 2.1), CHALK)
        b.cyl("glass", s * 1.8, 0, 2.1, 2.55, 0.2, sides=8)
        b.cyl("metal", s * 1.8, 0, 2.55, 2.8, 0.28, 0.04, 8, IRON)
        b.box("cutstone", (s * 14.6 - 0.4, 0, -0.5), (s * 14.6 + 0.4, 10.5, 1.0), SLATE)
    b.light("amber", 0, -0.8, 2.4, 10)
    b.cyl("metal", 4.6, 2.6, -0.4, 9.5, 0.08, 0.05, 8, CHALK)
    b.beam("metal", (3.5, 2.6, 7.4), (5.7, 2.6, 7.4), 0.07, 0.07, CHALK)
    for x, z, t in ((3.7, 6.6, 0), (4.2, 6.1, 1), (5.3, 6.7, 2)):
        two(b, "linen", [(x, 2.6, z + 0.6), (x + 0.5, 2.7, z + 0.55), (x + 0.5, 2.7, z), (x, 2.6, z)], CLOTHS[t], (0, 0, 1))
    return b


def cm_stormpost():
    """Iron-shod oak post with a storm lamp; the hand rope runs through its ring at 1.1 m."""
    b = Build("cm_stormpost", 712)
    b.box("timber", (-0.13, -0.13, -0.5), (0.13, 0.13, 1.7), grey(0.75))
    for z in (0.0, 1.55):
        b.box("metal", (-0.15, -0.15, z), (0.15, 0.15, z + 0.12), IRON)
    b.ring("metal", (0, 0, 1.1), (1, 0, 0), 0.19, 0.05, 10, IRON)
    b.beam("metal", (0, 0, 1.7), (0, 0, 2.15), 0.06, 0.06, IRON)
    b.cyl("glass", 0, 0, 1.78, 2.1, 0.13, sides=8)
    b.cyl("metal", 0, 0, 2.1, 2.3, 0.2, 0.05, 8, IRON)
    b.cyl("metal", 0, 0, 1.7, 1.78, 0.17, sides=8, tint=IRON)
    b.light("amber", 0, -0.3, 1.95, 7)
    return b


def cm_rope():
    """The hand rope between two storm posts."""
    b = Build("cm_rope", 713)
    cord(b, (-5, 0, 0), (5, 0, 0), 0.38, 0.035, 8, (0.75, 0.64, 0.46), 5)
    return b


def cm_lifeboat():
    """Lifeboat shed with its doors open, the boat out on her slip carriage."""
    b = Build("cm_lifeboat", 714)
    x0, x1, y0, y1 = -2.4, 2.4, -0.6, 4.8
    for turn, x, y, w in ((90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, 0, turn):
            b.wall("plank", w, -0.4, 3.1, spaced(w, 1, 1.0, 1.3, 2.3), foot=0.5)
            for o in spaced(w, 1, 1.0, 1.3, 2.3):
                b.window(o, 2, 2, CHALK, sill=None, lintel=None, lit=0.8)
    with frame(b, Matrix.Rotation(math.radians(90), 4, "Z")):   # ridge along Y
        b.roof("shingle", y0 - 0.0, y1, -x1, -x0, 3.1, 4.7, 0.35)
        b.gable("plank", -x1, -x0, 3.1, 4.7, y1, 1)
        b.gable("plank", -x1, -x0, 3.1, 4.7, y0 + 0.02, -1)
    for s in (-1, 1):
        with b.at(s * 2.3, y0, 0, -90 - s * 28):
            plate(b, "plank", [(-0.0, 0.05), (2.2, 0.05), (2.2, 3.0), (0.0, 3.0)] if s < 0 else [(0.0, 0.05), (2.2, 0.05), (2.2, 3.0), (0.0, 3.0)], -0.05, 0.05, SIGNAL)
    for s in (-1, 1):
        b.beam("timber", (s * 0.8, 4.0, 0.12), (s * 0.8, -5.2, 0.06), 0.2, 0.2, grey(0.6))
    for k in range(6):
        b.beam("timber", (-1.2, -4.8 + 1.3 * k, 0.02), (1.2, -4.8 + 1.3 * k, 0.02), 0.18, 0.12, grey(0.55))
    st = [(-5.0, 0.06, 0.85, 1.75), (-4.2, 0.62, 0.5, 1.5), (-2.4, 1.05, 0.38, 1.35), (-0.4, 1.0, 0.4, 1.38), (1.0, 0.5, 0.6, 1.6)]
    for (ya, wa, ka, ga), (yb, wb, kb, gb) in zip(st, st[1:]):
        for s in (-1, 1):
            q = [Vector((0, ya, ka)), Vector((0, yb, kb)), Vector((s * wb * 0.8, yb, (kb + gb) / 2)), Vector((s * wa * 0.8, ya, (ka + ga) / 2))]
            two(b, "bleached", q, SIGNAL, (0, 1, 0))
            q = [q[3], q[2], Vector((s * wb, yb, gb)), Vector((s * wa, ya, ga))]
            two(b, "bleached", q, CHALK, (0, 1, 0))
            b.beam("timber", q[3], q[2], 0.1, 0.1, (0.4, 0.3, 0.22))
    for y in (-3.4, -1.8, -0.4):
        b.box("plank", (-0.9, y - 0.13, 1.08), (0.9, y + 0.13, 1.14), (0.8, 0.66, 0.5))
    for y in (-3.6, -0.4):
        for s in (-1, 1):
            b.tube("metal", [(s * 0.7, y, 0.38), (s * 0.95, y, 0.38)], 0.24, 10, IRON)
    b.lamp(0, -0.95, 3.5)
    rope_coil(b, 2.9, -1.4)
    return b


def cm_signalmast():
    """Storm-signal mast: yard, cones and drum hoisted for a gale, its hut and halyard cleats."""
    b = Build("cm_signalmast", 715)
    b.box("cutstone", (-0.7, -0.7, -0.4), (0.7, 0.7, 0.5), SLATE)
    b.cyl("timber", 0, 0, 0.4, 9.6, 0.15, 0.09, 8, CHALK)
    b.beam("timber", (-2.2, 0, 7.6), (2.2, 0, 7.6), 0.13, tint=CHALK)
    for a in (40, 160, 280):
        b.beam("metal", (0, 0, 7.4), (2.2 * math.cos(math.radians(a)), 2.2 * math.sin(math.radians(a)), 0), 0.02, 0.02, IRON)
    b.cyl("rust", -1.7, 0, 5.9, 6.9, 0.55, 0.03, 10, grey(0.3))
    b.cyl("rust", 1.7, 0, 5.9, 6.9, 0.03, 0.55, 10, grey(0.3))
    b.cyl("rust", 1.7, 0, 4.7, 5.5, 0.42, sides=10, tint=grey(0.3))
    for x, z in ((-1.7, 5.9), (1.7, 4.7)):
        cord(b, (x, 0, 7.6), (x, 0, z), 0, 0.015, 1)
        cord(b, (x, 0, z), (0.1, 0, 1.2), 0.1, 0.012, 3)
    b.cyl("glass", 0, 0, 9.6, 10.0, 0.18, sides=8)
    b.cyl("metal", 0, 0, 10.0, 10.25, 0.26, 0.04, 8, SIGNAL)
    b.light("amber", 0, 0, 9.8, 10)
    b.box("plank", (-2.6, 0.4, -0.2), (-1.2, 1.7, 2.0), SEAGREEN)
    b.box("plank", (-2.2, 0.36, 0.1), (-1.5, 0.4, 1.8), CHALK)
    b.slope("shingle", ((-2.8, 0.1, 2.0), (-1.0, 0.1, 2.0)), ((-2.8, 1.8, 2.5), (-1.0, 1.8, 2.5)))
    return b


def cm_buoyyard():
    """Buoys hauled up for painting: a bell buoy on its side, a red can on blocks, a green cone, paint pots."""
    b = Build("cm_buoyyard", 716)
    with b.at(-1.3, 0.5, 0.95, 25):
        b.tube("rustplate", [(-0.9, 0, 0), (-0.5, 0, 0), (0.4, 0, 0), (0.6, 0, 0)], [0.35, 0.95, 0.95, 0.6], 12, SIGNAL)
        for a in range(4):
            d = Vector((0, math.cos(a * 1.571 + 0.785), math.sin(a * 1.571 + 0.785)))
            b.beam("metal", Vector((0.5, 0, 0)) + d * 0.6, Vector((2.3, 0, 0)) + d * 0.22, 0.08, 0.08, IRON)
        b.tube("metal", [(1.2, 0, 0), (1.35, 0, 0), (1.7, 0, 0)], [0.36, 0.3, 0.12], 10, BRASS)
        b.tube("glass", [(2.3, 0, 0), (2.6, 0, 0)], 0.16, 8)
        b.tube("metal", [(2.6, 0, 0), (2.7, 0, 0)], 0.24, 8, IRON)
    for x, y in ((1.5, 0.3), (2.3, 0.9)):
        b.beam("timber", (x - 0.1, y - 0.7, 0.1), (x - 0.1, y + 0.7, 0.1), 0.2, 0.2, grey(0.6))
    b.cyl("rustplate", 1.9, 0.6, 0.2, 1.9, 0.62, sides=12, tint=SIGNAL)
    b.cyl("rustplate", 1.9, 0.6, 1.0, 1.4, 0.63, sides=12, tint=CHALK)
    b.ring("metal", (1.9, 0.6, 2.0), (0, 1, 0), 0.18, 0.06, 10, IRON)
    b.cyl("rustplate", 0.6, 1.9, 0.0, 0.7, 0.75, sides=12, tint=(0.16, 0.36, 0.26))
    b.cyl("rustplate", 0.6, 1.9, 0.7, 2.0, 0.75, 0.1, 12, (0.16, 0.36, 0.26))
    for x, y, t in ((0.7, -0.7, SIGNAL), (1.05, -0.5, CHALK), (0.9, -1.05, (0.16, 0.36, 0.26))):
        b.cyl("metal", x, y, 0, 0.26, 0.14, sides=8, tint=IRON)
        b.cyl("stucco", x, y, 0.2, 0.265, 0.12, sides=8, tint=t)
    for k in range(9):
        b.ring("metal", (-2.6 + 0.17 * k, -0.9 - 0.12 * math.sin(k), 0.07), (0, 0.5 * (k % 2), 1), 0.12, 0.05, 6, RUSTED)
    return b


# ---------------------------------------------------------------- Ocean: the sea fort

def cm_seafort():
    """Three plated gun towers on splayed concrete legs, joined by catwalks: the middle one with a searchlight,
    the west with a heavy gun, the east with a wireless mast. A landing stage and stairs at the front."""
    b = Build("cm_seafort", 721)

    def tower(cx, cy, r, z0, floors, legs=1.0):
        n = 8
        for sx in (-1, 1):
            for sy in (-1, 1):
                p, q = Vector((cx + sx * (r + 1.0) * legs, cy + sy * (r + 0.7) * legs, -4.0)), Vector((cx + sx * r * 0.55, cy + sy * r * 0.55, z0))
                b.beam("cutstone", p, q, 0.85, 0.85, CONCRETE)
                b.beam("cutstone", p.lerp(q, 0.46), p.lerp(q, 0.58), 0.95, 0.95, mul(WEED, 1.6))
            b.beam("metal", (cx + sx * (r + 0.2) * 0.8, cy - r * 0.8, z0 * 0.42), (cx + sx * r * 0.62, cy + r * 0.62, z0 * 0.9), 0.16, 0.16, RUSTED)
        for s in (-1, 1):
            b.beam("metal", (cx - r * 0.9, cy + s * r * 0.8, z0 * 0.4), (cx + r * 0.62, cy + s * r * 0.62, z0 * 0.92), 0.16, 0.16, RUSTED)
            b.beam("metal", (cx + r * 0.9, cy + s * r * 0.8, z0 * 0.4), (cx - r * 0.62, cy + s * r * 0.62, z0 * 0.92), 0.16, 0.16, RUSTED)
        h = 2.9
        c = [(r * math.cos(math.tau * (i + 0.5) / n), r * math.sin(math.tau * (i + 0.5) / n)) for i in range(n)]
        b.face("rust", [(cx + x, cy + y, z0) for x, y in c[::-1]], grey(0.5))
        for k in range(floors):
            z = z0 + h * k
            for i in range(n):
                p, q = c[i], c[(i + 1) % n]
                w = math.dist(p, q)
                with b.at(cx + p[0], cy + p[1], z, math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))):
                    front = i in (4, 5, 6)
                    holes = [(w / 2 - 0.45, w / 2 + 0.45, 1.1, 2.0)] if front else []
                    if front and i == 5 and k == 0:
                        holes = [(w / 2 - 0.55, w / 2 + 0.55, 0.1, 2.2)]
                    b.wall("rustplate", w, 0, h, holes, foot=0.8)
                    for o in holes:
                        if o[2] < 0.5:
                            b.door(o, tint=SIGNAL)
                        else:
                            b.window(o, 2, 1, IRON, sill=None, lintel=None, lit=0.95 if (i + k) % 3 else 0.2)
                    b.box("metal", (-0.05, -0.1, h - 0.16), (w + 0.05, 0.02, h + 0.06), mul(FORT, 0.8))
        top = z0 + h * floors
        b.face("plank", [(cx + x * 1.02, cy + y * 1.02, top + 0.08) for x, y in c], grey(0.55))
        g = [(cx + x * 1.0, cy + y * 1.0, top + 0.08) for x, y in c]
        b.rail_guard(g + g[:1], 1.0, IRON)
        w = [(cx + x * 1.3, cy + y * 1.3, z0) for x, y in c]
        for i in range(n):                       # gallery round the lower floor
            p, q = Vector(w[i]), Vector(w[(i + 1) % n])
            u, v = Vector((cx + c[i][0], cy + c[i][1], z0)), Vector((cx + c[(i + 1) % n][0], cy + c[(i + 1) % n][1], z0))
            two(b, "rust", [u, v, q, p], grey(0.7))
            b.beam("metal", p, q, 0.12, 0.2, RUSTED)
            b.beam("metal", p, u - Vector((0, 0, 1.0)), 0.08, 0.08, RUSTED)
        b.rail_guard(w + w[:1], 1.0, IRON)
        return top

    mid = tower(0, 7.5, 4.1, 6.4, 2)
    west = tower(-12.6, 9.0, 3.3, 5.8, 1)
    east = tower(12.6, 9.0, 3.3, 5.8, 1)
    for s in (-1, 1):                            # catwalks
        p, q = Vector((s * 5.2, 7.9, 6.35)), Vector((s * 8.5, 8.8, 5.85))
        for y in (-0.6, 0.6):
            o = Vector((0, y, 0))
            b.beam("metal", p + o, q + o, 0.12, 0.3, RUSTED)
        two(b, "plank", [p + Vector((0, -0.6, 0.15)), q + Vector((0, -0.6, 0.15)), q + Vector((0, 0.6, 0.15)), p + Vector((0, 0.6, 0.15))], grey(0.7), (1, 0, 0))
        for y in (-0.6, 0.6):
            b.rail_guard([p + Vector((0, y, 0.15)), q + Vector((0, y, 0.15))], 1.0, IRON)
    # Middle: control room and searchlight.
    b.cyl("rustplate", 0, 7.5, mid, mid + 2.2, 1.9, sides=8, tint=FORT)
    b.cyl("glass", 0, 7.5, mid + 1.2, mid + 1.8, 1.93, sides=8)
    b.cyl("metal", 0, 7.5, mid + 2.2, mid + 2.6, 2.3, 1.6, 8, RUSTED)
    with b.at(0, 7.5, mid + 3.6, 0, 0):
        for s in (-1, 1):
            b.beam("metal", (s * 0.95, 0, -1.1), (s * 0.95, 0, 0.2), 0.16, 0.2, IRON)
        b.tube("metal", [(0, 0.9, 0.0), (0, 0.5, 0), (0, -0.8, 0.0)], [0.35, 0.82, 0.86], 14, IRON)
        b.tube("glass", [(0, -0.78, 0), (0, -0.86, 0)], 0.76, 14)
        b.ring("metal", (0, -0.84, 0), (0, 1, 0), 0.84, 0.1, 14, BRASS)
    b.light("flood", 0, 5.6, mid + 3.6, 22)
    # West: the heavy gun behind its shield.
    with b.at(-12.6, 9.0, west + 0.1, -12):
        b.cyl("metal", 0, 0, 0, 0.6, 1.5, 1.3, 12, IRON)
        b.box("rustplate", (-1.2, -1.2, 0.5), (1.2, 0.8, 2.1), FORT)
        b.face("rustplate", [(-1.5, -1.3, 0.4), (1.5, -1.3, 0.4), (1.1, -0.9, 2.5), (-1.1, -0.9, 2.5)], mul(FORT, 1.1))
        for x in (-0.4, 0.4):
            b.tube("metal", [(x, -1.0, 1.5), (x, -2.6, 1.8), (x, -5.6, 2.4)], [0.28, 0.2, 0.15], 10, IRON)
            b.tube("metal", [(x, -5.5, 2.38), (x, -5.9, 2.46)], 0.22, 10, IRON)
    # East: wireless mast.
    lattice(b, 12.6, 9.0, east, east + 9.0, 0.9, 0.16, 6, RUSTED, 0.06, 0.12)
    for k, r in enumerate((1.5, 1.1, 0.7)):
        b.ring("metal", (12.6, 9.0, east + 6.0 + k * 1.1), (0, 0, 1), r, 0.09, 16, BRASS)
        for a in range(3):
            q = math.tau * a / 3
            b.beam("metal", (12.6, 9.0, east + 6.0 + k * 1.1), (12.6 + r * math.cos(q), 9.0 + r * math.sin(q), east + 6.0 + k * 1.1), 0.05, 0.05, BRASS)
    b.cyl("aether", 12.6, 9.0, east + 9.0, east + 9.8, 0.2, sides=8)
    b.light("aether", 12.6, 8.2, east + 8.6, 12)
    # Landing stage and stairs.
    for x in (-3.4, 0, 3.4):
        for y in (-1.4, 0.8):
            b.cyl("timber", x, y, -3.0, 1.5, 0.17, sides=7, tint=grey(0.6))
    b.box("plank", (-3.8, -1.7, 0.8), (3.8, 1.1, 0.95), grey(0.72), along=(1, 0, 0))
    steps(b, -2.4, -1.65, 0.95, 1.6, 4, "timber", grey(0.7), 0.2, 0.3)
    for x in (1.2, 2.3):
        b.beam("metal", (x, 0.6, 0.95), (x, 2.8, 6.4), 0.12, 0.24, RUSTED)
    for k in range(12):
        t = (k + 0.5) / 12
        b.box("metal", (1.2, 0.5 + 2.2 * t, 0.95 + 5.45 * t), (2.3, 0.8 + 2.2 * t, 1.0 + 5.45 * t), IRON)
    b.lamp(3.2, -1.2, 2.6)
    b.beam("metal", (3.2, -1.0, 0.95), (3.2, -1.0, 2.75), 0.07, 0.07, IRON)
    b.beam("metal", (3.2, -1.0, 2.7), (3.2, -1.25, 2.7), 0.06, 0.06, IRON)
    b.tube("metal", [(-3.4, 3.0, 5.5), (-4.4, 0.4, 7.6)], 0.09, 6, OCHRE)
    cord(b, (-4.4, 0.4, 7.6), (-4.4, 0.4, 2.2), 0, 0.025, 1, (0.2, 0.2, 0.2))
    return b


def cm_beacon():
    """Channel beacon: an iron pile with a ladder, a day mark and a lamp. Red to the way it faces."""
    b = Build("cm_beacon", 722)
    for i in range(3):
        a = math.radians(90 + 120 * i)
        b.beam("metal", (0.75 * math.cos(a), 0.75 * math.sin(a), -0.8), (0.1 * math.cos(a), 0.1 * math.sin(a), 2.6), 0.11, 0.11, RUSTED)
        a2 = a + math.tau / 3
        b.beam("metal", (0.45 * math.cos(a), 0.45 * math.sin(a), 0.75), (0.45 * math.cos(a2), 0.45 * math.sin(a2), 0.75), 0.07, 0.07, RUSTED)
    b.cyl("metal", 0, 0, 2.4, 4.3, 0.09, sides=8, tint=IRON)
    b.cyl("rust", 0, 0, 2.6, 2.7, 0.5, sides=8, tint=IRON)
    for a in (0, 90):
        with b.at(0, 0, 0, a + 45):
            plate(b, "metal", [(-0.5, 2.95), (0.5, 2.95), (0.0, 3.9)], -0.02, 0.02, SIGNAL)
    b.cyl("glass", 0, 0, 4.3, 4.65, 0.17, sides=8)
    b.cyl("metal", 0, 0, 4.65, 4.9, 0.25, 0.04, 8, IRON)
    b.light("amber", 0, 0, 4.5, 8)
    for z in (0.05, 0.3):
        b.cyl("leaf", 0, 0, z - 0.2, z, 0.12, sides=6, tint=WEED)
    return b


def cm_seaplane():
    """A flying boat down in the shallows, nose under, one wing up."""
    b = Build("cm_seaplane", 723)
    with frame(b, Matrix.Translation((0, 0.6, 0.75)) @ Matrix.Rotation(math.radians(13), 4, "X") @ Matrix.Rotation(math.radians(11), 4, "Y")):
        st = [(-4.6, 0.12, 0.55), (-3.0, 0.4, 0.35), (-1.0, 0.72, 0.1), (1.2, 0.78, 0.0), (2.8, 0.62, 0.05), (3.6, 0.12, 0.2)]
        for (xa, ra, za), (xb, rb, zb) in zip(st, st[1:]):
            b.tube("coachwork", [(xa, 0, za), (xb, 0, zb)], [ra, rb], 10, b.tone((0.86, 0.80, 0.66), 0.05), cap=False)
        b.tube("metal", [(0.1, 0, 0.05), (0.25, 0, 0.05)], 0.8, 10, SIGNAL)
        b.box("glass", (1.0, -0.45, 0.62), (1.9, 0.45, 1.05), grey(0.7))
        b.box("metal", (0.95, -0.5, 1.02), (1.95, 0.5, 1.1), BRASS)
        for s, ln in ((-1, 2.6), (1, 5.0)):      # wings: one torn short
            f = [(1.0, s * 0.3, 1.5), (-0.8, s * 0.3, 1.45), (-0.7, s * ln, 1.75), (0.8, s * (ln - (0.7 if s < 0 else 0)), 1.8)]
            two(b, "linen", f, (0.86, 0.80, 0.66), (0, 1, 0))
            for p, q in zip(f, f[1:] + f[:1]):
                b.beam("metal", p, q, 0.09, 0.09, BRASS)
            for k in range(1, 4):
                b.beam("timber", Vector(f[0]).lerp(Vector(f[3]), k / 4) + Vector((0, 0, 0.03)), Vector(f[1]).lerp(Vector(f[2]), k / 4) + Vector((0, 0, 0.03)), 0.06, 0.06)
            b.beam("metal", (0.3, s * 0.6, 0.3), (0.3, s * 2.0, 1.55), 0.08, 0.08, IRON)
        b.tube("metal", [(-0.6, 0, 2.1), (-0.2, 0, 2.1), (0.9, 0, 2.1), (1.2, 0, 2.1)], [0.2, 0.42, 0.42, 0.2], 10, SEAGREEN)
        for y in (-0.3, 0.3):
            b.beam("metal", (0.3, y, 1.5), (0.3, y * 0.6, 1.8), 0.08, 0.08, IRON)
        for a in (0.5, 2.6, 4.7):
            d, s = Vector((0, math.cos(a), math.sin(a))), Vector((0.1, -math.sin(a), math.cos(a))) * 0.1
            two(b, "plank", [Vector((-0.65, 0, 2.1)) + v for v in (d * 0.1 - s, d * 0.1 + s, d * 1.1 + s, d * 1.1 - s)], (0.7, 0.5, 0.36), d)
        plate(b, "linen", [(-4.9, 0.6), (-3.6, 0.6), (-4.1, 2.3), (-4.9, 2.2)], -0.04, 0.04, SIGNAL, "metal", BRASS)
        two(b, "linen", [(-4.8, -1.3, 0.9), (-4.8, 1.3, 0.9), (-3.8, 1.1, 0.9), (-3.8, -1.1, 0.9)], (0.86, 0.80, 0.66), (0, 1, 0))
    return b


def cm_raft():
    """Divers' raft aground on the sandbar: drums, planks, a mast with a lamp, suits hung up to dry."""
    b = Build("cm_raft", 724)
    for x in (-1.5, -0.5, 0.5, 1.5):
        for y in (-0.8, 0.8):
            drum(b, x, y, 0.0, b.tone((0.42, 0.42, 0.38), 0.2), lying=90)
    b.box("plank", (-2.2, -1.5, 0.62), (2.2, 1.5, 0.72), grey(0.75), along=(1, 0, 0))
    for y in (-1.3, 1.3):
        b.beam("timber", (-2.3, y, 0.6), (2.3, y, 0.6), 0.14)
    b.beam("timber", (-1.7, 1.0, 0.7), (-1.7, 1.0, 3.6), 0.1)
    b.beam("timber", (1.6, 1.0, 0.7), (1.6, 1.0, 2.7), 0.1)
    cord(b, (-1.7, 1.0, 2.7), (1.6, 1.0, 2.6), 0.12, 0.02, 4)
    for x, t in ((-0.8, (0.5, 0.34, 0.2)), (0.6, (0.44, 0.40, 0.28))):
        two(b, "hide", [(x - 0.3, 1.0, 2.5), (x + 0.3, 1.0, 2.5), (x + 0.36, 0.98, 1.6), (x - 0.36, 0.98, 1.6)], t, (0, 0, 1))
        for s in (-1, 1):
            two(b, "hide", [(x + s * 0.3, 1.0, 2.5), (x + s * 0.55, 1.0, 1.9), (x + s * 0.4, 1.0, 1.85), (x + s * 0.2, 1.0, 2.2)], t, (0, 0, 1))
            two(b, "hide", [(x + s * 0.04, 0.98, 1.65), (x + s * 0.36, 0.98, 1.65), (x + s * 0.32, 0.98, 0.95), (x + s * 0.1, 0.98, 0.95)], t, (0, 0, 1))
    b.cyl("metal", 1.4, -0.7, 0.72, 0.85, 0.3, sides=12, tint=BRASS)        # helmet
    b.tube("metal", [(1.4, -0.7, 0.85), (1.4, -0.7, 1.1), (1.4, -0.7, 1.32), (1.4, -0.7, 1.4)], [0.2, 0.28, 0.2, 0.06], 12, (0.7, 0.42, 0.26))
    b.tube("glass", [(1.4, -0.93, 1.1), (1.4, -1.01, 1.1)], 0.12, 10)
    b.lamp(-1.7, 0.85, 3.4, size=0.17)
    crates(b, ((-1.4, -0.8, 0.6, 0.72), (-0.5, -1.0, 0.45, 0.72)))
    rope_coil(b, 0.5, -0.8, 0.72, 0.35)
    return b


# ---------------------------------------------------------------- Tropical Island: the islanders' village

def pile_house(b, x, y, hx, hy, floor, eave, top, lit=True, over=1.2):
    """Bamboo house on stilts under a deep thatch, open veranda in front."""
    with b.at(x, y):
        for px in spread(hx, max(2, int(hx / 1.7))):
            for py in (-hy - 1.0, -hy * 0.2, hy):
                b.cyl("bleached", px, py, -1.5, floor, 0.16, sides=7, tint=grey(0.7))
        b.box("lumber", (-hx - 0.3, -hy - 1.3, floor), (hx + 0.3, hy + 0.3, floor + 0.14), (0.86, 0.72, 0.52), along=(1, 0, 0))
        for turn, px, py, w in ((0, -hx, -hy, 2 * hx), (90, hx, -hy, 2 * hy), (180, hx, hy, 2 * hx), (270, -hx, hy, 2 * hy)):
            with b.at(px, py, floor + 0.14, turn):
                h = eave - floor
                holes = spaced(w, max(1, int(w / 2.6)), 1.0, 0.9, 1.9)
                if turn == 0:
                    holes[len(holes) // 2] = (w / 2 - 0.75, w / 2 + 0.75, 0.0, 2.2) if len(holes) % 2 else holes[len(holes) // 2]
                b.wall("lumber", w, 0, h, holes, foot=0.7)
                for o in holes:
                    b.box("glass" if lit else "bleached", (o[0], 0.16, o[2]), (o[1], 0.2, o[3]), grey(0.75) if lit else DARK, skip="Y")
                    for e in range(1, 4):
                        ex = o[0] + (o[1] - o[0]) * e / 4
                        if o[2] > 0.3:
                            b.beam("bleached", (ex, 0.05, o[2]), (ex, 0.05, o[3]), 0.05, tint=BAMBOO)
                for e in range(int(w / 0.9) + 1):
                    ex = min(w, e * w / int(w / 0.9))
                    if all(not (o[0] - 0.05 < ex < o[1] + 0.05) for o in holes):
                        b.beam("bleached", (ex, -0.04, 0), (ex, -0.04, h), 0.09, tint=b.tone(BAMBOO, 0.1))
        for px in spread(hx, max(2, int(hx / 1.7))):
            b.cyl("bleached", px, -hy - 1.1, floor, eave - 0.1, 0.1, sides=6, tint=BAMBOO)
        thatch(b, hx, hy, eave, top, over, tint=STRAW)
        thatch_gables(b, "lumber", hx, -hy, hy, eave, eave, top, over, (0.9, 0.7, 0.48))


def spread(hx, n):
    return [-hx + 2 * hx * i / n for i in range(n + 1)]


def cm_longhouse():
    """The chief's longhouse: a high prowed thatch on stilts with a carved front, a wide stair, two smaller houses beside
    it, lanterns, and tall carved posts before the stair."""
    b = Build("cm_longhouse", 731)
    pile_house(b, 0, 8.4, 6.6, 3.4, 1.9, 4.9, 11.0, over=1.5)
    steps(b, 0, 3.7, 2.04, 3.0, 9, "bleached", (0.8, 0.64, 0.46), 0.21, 0.32)
    for s in (-1, 1):
        b.rail_guard([(s * 6.8, 3.75, 2.04), (s * 1.7, 3.75, 2.04)], 0.95, BAMBOO)
        b.beam("bleached", (s * 1.6, 3.7, 2.04), (s * 1.6, 0.8, 0.1), 0.14, 0.24, BAMBOO)
        # Guardian posts.
        with b.at(s * 3.0, -0.2):
            totem(b, 4.6, s)
        pile_house(b, s * 12.6, 7.4, 2.6, 2.3, 1.5, 3.7, 6.9, over=1.0)
        steps(b, s * 12.6, 3.9, 1.64, 1.3, 7, "bleached", (0.8, 0.64, 0.46), 0.21, 0.28)
        # Plank bridges between the houses.
        p, q = Vector((s * 6.9, 6.4, 1.95)), Vector((s * 9.7, 6.4, 1.6))
        for i in range(6):
            r = p.lerp(q, (i + 0.5) / 6) - Vector((0, 0, 0.12 * math.sin(math.pi * (i + 0.5) / 6)))
            b.box("lumber", (r.x - 0.2, 5.8, r.z), (r.x + 0.2, 7.0, r.z + 0.07), (0.86, 0.72, 0.52), along=(0, 1, 0))
        for y in (5.8, 7.0):
            cord(b, p + Vector((0, y - 6.4, 0.9)), q + Vector((0, y - 6.4, 0.9)), 0.15, 0.035, 4)
        for x in (s * 5.0, s * 2.4):
            lantern(b, x, 3.3, 4.3, CLOTHS[1 if abs(x) > 3 else 0])
        b.light("amber", s * 3.4, 2.8, 3.4, 11)
    # The house front: painted boards and a shell disc over the door.
    plate(b, "lumber", [(-2.4, 4.95), (2.4, 4.95), (0, 8.2)], 3.3, 3.42, (0.56, 0.22, 0.14), "bleached", BAMBOO)
    b.ring("metal", (0, 3.25, 6.0), (0, 1, 0), 0.62, 0.12, 16, BRASS)
    b.tube("aether", [(0, 3.3, 6.0), (0, 3.2, 6.0)], 0.5, 16)
    b.light("aether", 0, 2.4, 6.0, 8)
    for s in (-1, 1):
        for k in range(3):
            b.beam("bleached", (s * (0.9 + 0.35 * k), 3.27, 5.15), (s * (0.35 + 0.2 * k), 3.27, 7.2 - 0.5 * k), 0.08, tint=CLOTHS[(k + 1) % 4])
    return b


def lantern(b, x, y, z, tint):
    cord(b, (x, y, z + 0.6), (x, y, z), 0, 0.015, 1)
    b.tube("glass", [(x, y, z), (x, y, z - 0.14), (x, y, z - 0.42), (x, y, z - 0.56)], [0.1, 0.21, 0.21, 0.1], 8, tint)
    for q in (z, z - 0.56):
        b.cyl("bleached", x, y, q - 0.03, q + 0.03, 0.12, sides=8, tint=(0.4, 0.28, 0.18))


def totem(b, h, seed=0):
    """Carved post: stacked faces with painted brows."""
    w = 0.42
    n = int(h / 1.35)
    for k in range(n):
        z, r = -0.3 if k == 0 else k * 1.35, w * (1 - 0.06 * k)
        t = b.tone((0.62, 0.40, 0.26), 0.12)
        b.box("bleached", (-r, -r, z), (r, r, (k + 1) * 1.35 - 0.08), t)
        z = k * 1.35
        b.box("bleached", (-r - 0.06, -r - 0.06, z + 1.24), (r + 0.06, r + 0.06, z + 1.37), mul(CLOTHS[(k + seed) % 3], 0.8))
        b.beam("bleached", (0, -r - 0.05, z + 0.95), (0, -r - 0.2, z + 0.5), 0.18, 0.16, t)
        for s in (-1, 1):
            b.box("bleached", (s * 0.22 - 0.1, -r - 0.05, z + 0.66), (s * 0.22 + 0.1, -r, z + 0.82), (0.95, 0.9, 0.75))
            b.box("bleached", (s * 0.22 - 0.045, -r - 0.07, z + 0.68), (s * 0.22 + 0.045, -r, z + 0.79), DARK)
            b.beam("bleached", (s * 0.04, -r - 0.07, z + 0.92), (s * 0.38, -r - 0.05, z + 1.02), 0.1, 0.1, mul(CLOTHS[(k + 1 + seed) % 3], 0.9))
        b.box("bleached", (-0.26, -r - 0.05, z + 0.2), (0.26, -r, z + 0.38), DARK)
        for e in range(4):
            b.box("bleached", (-0.23 + 0.12 * e, -r - 0.07, z + 0.28), (-0.15 + 0.12 * e, -r, z + 0.38), (0.95, 0.9, 0.75))
    b.cyl("bleached", 0, 0, n * 1.35, n * 1.35 + 0.5, w * 0.6, 0.05, 6, mul(CLOTHS[seed % 3], 0.8))


def cm_totem():
    """A carved guardian post with shell and flower offerings."""
    b = Build("cm_totem", 732)
    totem(b, 2.8, 1)
    b.box("cutstone", (-0.8, -0.8, -0.3), (0.8, 0.8, 0.14), SAND_STONE)
    for k in range(9):
        a = math.pi + math.pi * k / 8
        chunk(b, "rock", (0.95 * math.cos(a), 0.95 * math.sin(a), 0.05), b.rnd.uniform(0.09, 0.15), (0.95, 0.9, 0.82))
    bowl(b, "bleached", 0.1, -0.62, [(0.08, 0.14), (0.14, 0.18), (0.24, 0.32), (0.18, 0.28)], 9, (0.6, 0.4, 0.25))
    for k in range(5):
        chunk(b, "linen", (0.1 + 0.1 * math.cos(k * 1.3), -0.62 + 0.1 * math.sin(k * 1.3), 0.33), 0.06, CLOTHS[k % 3])
    return b


def cm_torch():
    """Bamboo torch pole; the line of flags ties on at 3.2 m."""
    b = Build("cm_torch", 733)
    b.tube("bleached", [(0, 0, -0.5), (0, 0, 1.2), (0.03, 0, 3.3)], [0.08, 0.07, 0.055], 7, BAMBOO)
    for z in (0.5, 1.2, 1.9, 2.6):
        b.cyl("bleached", 0.01, 0, z, z + 0.05, 0.085, sides=7, tint=(0.6, 0.45, 0.26))
    b.cyl("bleached", 0.03, 0, 3.2, 3.6, 0.06, 0.17, 8, (0.45, 0.3, 0.18))
    b.cyl("molten", 0.03, 0, 3.56, 3.62, 0.14, sides=8)
    b.cyl("molten", 0.03, 0, 3.6, 4.0, 0.12, 0.02, 6)
    b.light("amber", 0.03, 0, 3.9, 8)
    b.ring("linen", (0.03, 0, 3.15), (0, 0, 1), 0.08, 0.05, 8, CLOTHS[0])
    return b


def cm_flags():
    """Line of cloth flags between two torch poles."""
    b = Build("cm_flags", 734)
    n, sag = 12, 0.55
    f = lambda x: -sag * (1 - (x / 5) ** 2)
    b.tube("linen", [(x, 0, f(x)) for x in (-5, -3.5, -1.7, 0, 1.7, 3.5, 5)], 0.02, 4, (0.6, 0.5, 0.35), cap=False)
    for k in range(n):
        x = -4.6 + 9.2 * k / (n - 1)
        w, y = 0.17, 0.05 * (-1) ** k
        two(b, "linen", [(x - w, 0, f(x - w)), (x + w, 0, f(x + w)), (x + w * 0.2, y, f(x) - 0.5), (x - w * 0.2, y, f(x) - 0.5)], CLOTHS[k % 4], (0, 0, 1))
    return b


def cm_hut():
    """A fisherman's stilt hut."""
    b = Build("cm_hut", 735)
    pile_house(b, 0, 0.8, 1.9, 1.5, 0.9, 2.9, 5.3, over=0.8)
    steps(b, 0, -1.95, 1.04, 1.1, 4, "bleached", (0.8, 0.64, 0.46), 0.21, 0.26)
    lantern(b, 1.2, -1.75, 2.6, CLOTHS[1])
    b.light("amber", 1.2, -2.0, 2.3, 7)
    for x, y in ((2.6, -0.8), (2.9, -0.2)):
        b.cyl("hay", x, y, 0, 0.6, 0.3, 0.36, 9, STRAW)
    return b


def cm_canoe():
    """Outrigger canoe pulled up, its crab-claw sail half furled, paddles, a net."""
    b = Build("cm_canoe", 736)
    st = [(-3.4, 0.05, 0.85), (-2.5, 0.3, 0.28), (0, 0.42, 0.14), (2.5, 0.3, 0.28), (3.4, 0.05, 0.85)]
    red = (0.55, 0.22, 0.14)
    for (xa, wa, za), (xb, wb, zb) in zip(st, st[1:]):
        for s in (-1, 1):
            two(b, "bleached", [(xa, 0, za), (xb, 0, zb), (xb, s * wb, 0.78 + abs(xb) * 0.06), (xa, s * wa, 0.78 + abs(xa) * 0.06)], (0.7, 0.48, 0.3), (1, 0, 0))
            b.beam("bleached", (xa, s * wa, 0.8 + abs(xa) * 0.06), (xb, s * wb, 0.8 + abs(xb) * 0.06), 0.09, 0.09, red)
    b.tube("bleached", [(-2.2, -1.9, 0.35), (-1.8, -1.9, 0.18), (1.8, -1.9, 0.18), (2.2, -1.9, 0.35)], [0.05, 0.14, 0.14, 0.05], 8, (0.62, 0.42, 0.26))
    for x in (-1.2, 1.2):
        b.tube("bleached", [(x, 0.45, 0.86), (x, -1.2, 0.86), (x, -1.9, 0.3)], 0.05, 6, BAMBOO)
    b.tube("bleached", [(0.4, 0, 0.3), (0.2, 0, 3.6)], 0.06, 6, BAMBOO)
    two(b, "linen", [(0.35, 0, 1.0), (1.9, 0.25, 2.5), (1.1, 0.15, 3.1), (0.22, 0, 3.5)], CLOTHS[1], (0, 0, 1))
    b.beam("bleached", (0.35, 0, 1.0), (2.0, 0.25, 2.6), 0.06, tint=BAMBOO)
    for x, a in ((-2.6, 1.4), (-2.2, 1.2)):
        b.beam("bleached", (x, 0.6, 0), (x + 0.2, a - 0.3, 1.5), 0.05)
        b.box("bleached", (x + 0.05, 0.5, -0.02), (x + 0.28, 0.58, 0.4), red)
    b.box("bark", (1.2, 0.9, 0), (2.2, 1.6, 0.18), (0.5, 0.45, 0.32))
    return b


def cm_fishrack():
    """Drying rack hung with fish, baskets beneath."""
    b = Build("cm_fishrack", 737)
    for x in (-1.7, 1.7):
        b.beam("bleached", (x, -0.55, -0.2), (x, 0.1, 2.3), 0.09, tint=BAMBOO)
        b.beam("bleached", (x, 0.55, -0.2), (x, -0.1, 2.3), 0.09, tint=BAMBOO)
    for z, y in ((2.1, 0.0), (1.35, 0.27), (1.35, -0.27)):
        b.beam("bleached", (-2.0, y, z), (2.0, y, z), 0.07, tint=BAMBOO)
        for k in range(8):
            x = -1.5 + 0.43 * k
            t = b.tone(((0.62, 0.68, 0.72), (0.80, 0.52, 0.40), (0.66, 0.62, 0.42))[k % 3], 0.1)
            two(b, "hide", [(x, y, z - 0.04), (x + 0.1, y, z - 0.24), (x + 0.02, y, z - 0.46), (x - 0.08, y, z - 0.24)], t, (0, 0, 1))
            two(b, "hide", [(x + 0.02, y, z - 0.42), (x + 0.1, y, z - 0.6), (x - 0.06, y, z - 0.6)], t, (0, 0, 1))
    for x, y, t in ((-1.0, -1.1, CLOTHS[2]), (0.5, -1.2, (0.8, 0.4, 0.2))):
        b.cyl("hay", x, y, 0, 0.42, 0.27, 0.36, 10, STRAW)
        for k in range(5):
            chunk(b, "hide", (x + 0.16 * math.cos(k * 1.3), y + 0.16 * math.sin(k * 1.3), 0.43), 0.1, t)
    return b


# ---------------------------------------------------------------- Volcanic Island: the sulphur works

def kiln(b, x, y, r, h):
    b.cyl("brick", x, y, -0.4, 0.5, r + 0.25, sides=14, tint=BASALT)
    for k in range(4):
        q0, q1 = 0.5 + (h - 0.5) * k / 4, 0.5 + (h - 0.5) * (k + 1) / 4
        f = lambda q: r * (1 - 0.5 * ((q - 0.5) / (h - 0.5)) ** 2.0)
        b.cyl("brick", x, y, q0, q1, f(q0), f(q1), 14, b.tone((0.62, 0.42, 0.34), 0.08), cap=False)
        b.cyl("metal", x, y, q1 - 0.12, q1, f(q1) + 0.06, sides=14, tint=RUSTED)
    b.cyl("molten", x, y, h - 0.2, h - 0.1, r * 0.45, sides=12)
    with b.at(x, y - r + 0.1):                   # draught arch with the fire in it
        plate(b, "cutstone", [(-0.95, -0.3), (0.95, -0.3), (0.95, 1.2), (0.5, 1.85), (-0.5, 1.85), (-0.95, 1.2)], -0.35, 0.3, BASALT)
        plate(b, "molten", [(-0.6, 0.0), (0.6, 0.0), (0.6, 1.0), (0.3, 1.4), (-0.3, 1.4), (-0.6, 1.0)], -0.38, -0.3)


def cm_smelter():
    """The sulphur works: three kilns in a row before the refinery and its chimney, a runnel of molten sulphur to the
    casting pans, ore bins under the ropeway's end tower, blocks of yellow stacked for shipping."""
    b = Build("cm_smelter", 741)
    for x in (-5.4, 0, 5.4):
        kiln(b, x, 5.4, 2.1, 6.0)
        b.light("amber", x, 2.6, 1.4, 11)
    b.box("cutstone", (-8.4, 2.6, -0.5), (8.4, 8.0, 0.16), BASALT)
    # Charging deck behind the kilns.
    for x in (-8, -2.7, 2.7, 8):
        for y in (7.9, 9.6):
            b.beam("metal", (x, y, 0), (x, y, 6.2), 0.24, 0.24, RUSTED)
        b.beam("metal", (x, 7.9, 1.0), (x, 9.6, 5.8), 0.1, 0.1, RUSTED)
    for x0, x1 in ((-8, -2.7), (-2.7, 2.7), (2.7, 8)):
        b.beam("metal", (x0, 7.9, 3.6), (x1, 7.9, 6.0), 0.1, 0.1, RUSTED)
    b.box("plank", (-8.6, 7.4, 6.2), (8.6, 10.0, 6.36), grey(0.55), along=(1, 0, 0))
    b.rail_guard([(-8.6, 7.4, 6.36), (8.6, 7.4, 6.36)], 1.0, IRON)
    b.girder((-8.6, 7.5, 6.0), (8.6, 7.5, 6.0), 0.4, RUSTED)
    # Refinery shed.
    x0, x1, y0, y1 = -9.5, 9.5, 10.2, 16.0
    for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, 0, turn):
            holes = spaced(w, 6 if w > 8 else 2, 1.5, 6.9 if turn == 0 else 3.0, 8.7 if turn == 0 else 6.0)
            b.wall("corrugated", w, -0.5, 9.2, holes, foot=0.6)
            for o in holes:
                b.window(o, 3, 2, IRON, sill=None, lintel=None, lit=0.95)
    b.roof("corrugated", x0, x1, y0, y1, 9.2, 11.6, 0.4, ends="metal")
    for s, x in ((-1, x0), (1, x1)):
        b.gable("corrugated", y0, y1, 9.2, 11.6, x, s)
    # Chimney.
    b.box("brick", (10.0, 11.2, -0.5), (13.2, 14.4, 3.0), BASALT)
    b.cyl("brick", 11.6, 12.8, 3.0, 20.0, 1.35, 0.85, 12, (0.58, 0.40, 0.33), cap=False)
    for z in (6.5, 11.0, 15.5):
        b.cyl("metal", 11.6, 12.8, z, z + 0.18, 1.38 - 0.03 * (z - 3), sides=12, tint=RUSTED)
    b.cyl("brick", 11.6, 12.8, 20.0, 20.8, 0.95, 1.1, 12, BASALT)
    b.cyl("molten", 11.6, 12.8, 20.6, 20.7, 0.8, sides=12)
    b.light("amber", 11.6, 12.0, 21.2, 12)
    b.tube("rust", [(9.5, 12.8, 7.6), (10.6, 12.8, 7.6)], 0.6, 10)
    # Gas pipes from the kiln tops into the shed.
    for x in (-5.4, 0, 5.4):
        b.tube("rust", [(x + 1.4, 5.6, 4.7), (x + 2.3, 6.4, 5.1), (x + 2.3, 7.2, 7.8), (x + 2.3, 10.2, 7.8)], 0.32, 9)
    # Runnel and casting pans.
    b.box("cutstone", (-6.6, 1.1, -0.4), (6.6, 2.1, 0.45), BASALT)
    b.box("molten", (-6.4, 1.35, 0.4), (6.4, 1.85, 0.48))
    for k in range(4):
        x = -5.1 + 3.4 * k
        b.box("cutstone", (x - 1.1, -1.6, -0.4), (x + 1.1, 0.7, 0.3), BASALT)
        b.box("stucco", (x - 0.9, -1.4, 0.24), (x + 0.9, 0.5, 0.34), SULPHUR)
        b.box("molten", (x - 0.12, 0.4, 0.33), (x + 0.12, 1.4, 0.42))
    for i, (x, y) in enumerate(((-9.4, -0.6), (-10.6, -0.4), (-9.9, 0.8))):
        for k in range(3 - i):
            b.box("stucco", (x - 0.5, y - 0.5, 0.62 * k), (x + 0.5, y + 0.5, 0.62 * k + 0.58), b.tone(SULPHUR, 0.1))
    # Ropeway end tower over the ore bins.
    lattice(b, -12.6, 8.6, -0.3, 9.0, 1.5, 0.9, 4, RUSTED, 0.1, 0.2)
    b.ring("metal", (-12.6, 8.6, 9.4), (0, 0, 1), 1.6, 0.18, 20, IRON)
    b.cyl("metal", -12.6, 8.6, 9.0, 9.8, 0.16, sides=8, tint=IRON)
    for a in range(5):
        q = math.tau * a / 5
        b.beam("metal", (-12.6, 8.6, 9.4), (-12.6 + 1.55 * math.cos(q), 8.6 + 1.55 * math.sin(q), 9.4), 0.09, 0.09, IRON)
    with b.at(-12.6, 5.0, 0):
        b.box("plank", (-1.6, -1.2, 1.2), (1.6, 1.2, 2.8), grey(0.65))
        for s in (-1, 1):
            for y in (-1.1, 1.1):
                b.beam("timber", (s * 1.5, y, -0.4), (s * 1.5, y, 2.9), 0.2, tint=grey(0.6))
        with b.at(0, 0, 2.7):
            Mound(1.4, 1.0, 0.7, 3).skin(b, "rock", SULPHUR, 4, 10)
    b.tube("metal", [(-12.6, 8.0, 9.2), (-10.6, 8.6, 7.4)], 0.05, 5, IRON)
    b.bracket_lamp(-2.7, 7.4, 5.6)
    b.bracket_lamp(2.7, 7.4, 5.6)
    return b


def cm_ropetower():
    """Ropeway trestle: the cables lie on its arms at 7.4 m."""
    b = Build("cm_ropetower", 742)
    lattice(b, 0, 0, -0.4, 7.3, 0.75, 0.3, 5, RUSTED, 0.07, 0.13)
    b.beam("metal", (0, -1.5, 7.35), (0, 1.5, 7.35), 0.16, 0.22, RUSTED)
    for s in (-1, 1):
        b.beam("metal", (0, s * 1.3, 7.3), (0, s * 0.3, 6.4), 0.08, 0.08, RUSTED)
        for x in (-0.25, 0.25):
            b.ring("metal", (x, s * 1.35, 7.5), (0, 1, 0), 0.18, 0.08, 10, IRON)
    b.box("cutstone", (-1.0, -1.0, -0.5), (1.0, 1.0, 0.12), BASALT)
    b.ladder((0.7, -0.5, 0.1), (0.34, -0.3, 7.2), 0.35)
    return b


def cm_ropeway():
    """Ten metres of ropeway: out cable and back, one bucket of ore riding each."""
    b = Build("cm_ropeway", 743)
    f = lambda x: 0.28 - 0.5 * (1 - (x / 5) ** 2)
    for y, x, full in ((-1.35, -1.6, True), (1.35, 2.2, False)):
        b.tube("metal", [(k, y, f(k)) for k in (-5, -2.5, 0, 2.5, 5)], 0.035, 5, (0.16, 0.15, 0.14), cap=False)
        z = f(x)
        for s in (-1, 1):
            b.ring("metal", (x + s * 0.2, y, z + 0.1), (0, 1, 0), 0.1, 0.06, 8, IRON)
        b.beam("metal", (x, y - 0.42, z - 1.15), (x, y - 0.42, z - 0.25), 0.05, 0.08, IRON)
        b.beam("metal", (x, y + 0.42, z - 1.15), (x, y + 0.42, z - 0.25), 0.05, 0.08, IRON)
        b.beam("metal", (x, y - 0.45, z - 0.25), (x, y + 0.45, z - 0.25), 0.07, 0.07, IRON)
        b.beam("metal", (x, y, z - 0.25), (x, y, z + 0.08), 0.07, 0.07, IRON)
        for turn, w, d in ((0, 0.6, 0.4), (90, 0.4, 0.6), (180, 0.6, 0.4), (270, 0.4, 0.6)):
            with b.at(x, y, z - 1.55, turn):
                two(b, "rustplate", [(-w * 0.7, -d * 0.8, 0), (w * 0.7, -d * 0.8, 0), (w, -d, 0.7), (-w, -d, 0.7)], RUSTED)
        b.box("rustplate", (x - 0.42, y - 0.32, z - 1.58), (x + 0.42, y + 0.32, z - 1.52), RUSTED)
        if full:
            for k in range(6):
                chunk(b, "rock", (x - 0.35 + 0.14 * k, y + 0.12 * (-1) ** k, z - 0.86), 0.2, SULPHUR)
    return b


def cm_vent():
    """A capped steam vent: a pressure head on the crusted ground, valve wheels, gauges, and yellow all round."""
    b = Build("cm_vent", 744)
    Mound(2.3, 2.0, 0.7, 21).skin(b, "rock", mul(SULPHUR, 0.8), 5, 14)
    b.cyl("cutstone", 0, 0, 0.3, 0.85, 1.0, 0.9, 12, BASALT)
    b.cyl("rust", 0, 0, 0.8, 2.3, 0.42, sides=12)
    for z in (0.85, 1.6, 2.25):
        b.cyl("metal", 0, 0, z, z + 0.14, 0.6, sides=12, tint=RUSTED)
    b.cyl("metal", 0, 0, 2.35, 2.9, 0.42, 0.1, 12, BRASS)
    b.tube("rust", [(0.3, 0, 1.3), (1.5, 0, 1.3), (1.8, 0, 1.0), (1.8, 0, -0.2)], 0.17, 9)
    b.tube("rust", [(-0.3, 0.1, 1.9), (-1.2, 0.3, 1.9), (-1.4, 0.3, 2.3), (-1.4, 0.3, 3.3)], 0.12, 8)
    valve(b, 0, -0.48, 1.35, 0.32, SIGNAL)
    valve(b, 1.0, -0.2, 1.3, 0.24, SIGNAL)
    b.gauge(-0.3, -0.5, 2.0, 0.16)
    for k in range(9):
        a = k * 2.4
        chunk(b, "rock", (1.7 * math.cos(a), 1.5 * math.sin(a), 0.18), b.rnd.uniform(0.15, 0.32), b.tone(SULPHUR, 0.12))
    b.light("amber", 0, -1.2, 1.6, 6)
    return b


def cm_oreload():
    """Sulphur loading stage: a chute from a timber bin, a tub on rails, spilled yellow."""
    b = Build("cm_oreload", 745)
    for x in (-1.3, 1.3):
        for y in (0.2, 2.2):
            b.beam("timber", (x, y, -0.4), (x, y, 3.3), 0.2, tint=grey(0.6))
    b.box("plank", (-1.45, 0.1, 1.7), (1.45, 2.3, 3.3), grey(0.62))
    b.box("soil", (-1.3, 0.2, 3.2), (1.3, 2.2, 3.28), SULPHUR)
    with b.at(0, 1.2, 3.2):
        Mound(1.2, 0.95, 0.6, 5).skin(b, "rock", SULPHUR, 4, 10)
    two(b, "rustplate", [(-0.5, 0.1, 1.9), (0.5, 0.1, 1.9), (0.4, -1.0, 1.25), (-0.4, -1.0, 1.25)], RUSTED)
    for s in (-1, 1):
        two(b, "rustplate", [(s * 0.5, 0.1, 1.9), (s * 0.5, 0.1, 2.3), (s * 0.4, -1.0, 1.6), (s * 0.4, -1.0, 1.25)], RUSTED)
        b.beam("metal", (-3.0, -1.4 + s * 0.35, 0.08), (3.0, -1.4 + s * 0.35, 0.08), 0.07, 0.12, IRON)
    for k in range(8):
        b.beam("timber", (-2.8 + 0.8 * k, -2.0, 0.0), (-2.8 + 0.8 * k, -0.8, 0.0), 0.16, 0.1, grey(0.5))
    with b.at(0.0, -1.4, 0.4):
        for turn, w, d in ((0, 0.75, 0.5), (90, 0.5, 0.75), (180, 0.75, 0.5), (270, 0.5, 0.75)):
            with b.at(0, 0, 0, turn):
                two(b, "rustplate", [(-w * 0.75, -d * 0.75, 0), (w * 0.75, -d * 0.75, 0), (w, -d, 0.75), (-w, -d, 0.75)], RUSTED)
        for k in range(7):
            chunk(b, "rock", (-0.45 + 0.15 * k, 0.14 * (-1) ** k, 0.68), 0.22, b.tone(SULPHUR, 0.1))
        for x in (-0.4, 0.4):
            for y in (-0.4, 0.4):
                b.ring("metal", (x, y, -0.13), (0, 1, 0), 0.15, 0.07, 10, IRON)
    with b.at(-2.4, 0.9):
        Mound(1.1, 0.9, 0.8, 8).skin(b, "rock", SULPHUR, 4, 10)
    b.beam("timber", (-2.2, 0.3, 0.6), (-1.6, -0.1, 1.5), 0.05)
    b.lamp(1.3, 0.0, 3.0)
    return b


def cm_blocks():
    """Cast sulphur stacked for shipping under a tarpaulin, a sledge beside it."""
    b = Build("cm_blocks", 746)
    for k in range(3):
        for i in range(4 - (k == 2)):
            for j in range(2):
                x, y = -1.7 + 1.05 * i + 0.1 * (k % 2), -0.5 + 1.0 * j
                b.box("stucco", (x, y, 0.1 + 0.62 * k), (x + 0.98, y + 0.94, 0.1 + 0.62 * k + 0.58), b.tone(SULPHUR, 0.14))
    for x in (-1.6, 0, 1.6):
        b.beam("timber", (x, -0.7, 0.04), (x, 1.6, 0.04), 0.16, 0.12, grey(0.5))
    rows = [[(x, y, z) for x in (0.4, 1.5, 2.7)] for y, z in ((-0.62, 0.5), (-0.6, 2.0), (0.5, 2.06), (1.55, 1.98), (1.62, 0.4))]
    for r0, r1 in zip(rows, rows[1:]):
        for i in range(2):
            two(b, "sack", [r0[i], r0[i + 1], r1[i + 1], r1[i]], b.tone((0.5, 0.48, 0.4), 0.08), (0, 1, 0))
    for y in (-1.9, -1.3):
        b.beam("timber", (-1.8, y, 0.08), (0.6, y, 0.08), 0.1, 0.16, grey(0.6))
    b.box("plank", (-1.7, -2.0, 0.16), (0.4, -1.2, 0.24), grey(0.7))
    b.box("stucco", (-1.4, -1.95, 0.24), (-0.45, -1.25, 0.8), SULPHUR)
    return b


TARGETS = {f.__name__: f for f in (cm_submarine, cm_flag, cm_mine, cm_divebell, cm_salvage, cm_lightstation, cm_stormpost, cm_rope, cm_lifeboat, cm_signalmast, cm_buoyyard,
                                   cm_seafort, cm_beacon, cm_seaplane, cm_raft, cm_longhouse, cm_totem, cm_torch, cm_flags, cm_hut, cm_canoe, cm_fishrack,
                                   cm_smelter, cm_ropetower, cm_ropeway, cm_vent, cm_oreload, cm_blocks)}
LARGE = ("cm_submarine", "cm_lightstation", "cm_seafort", "cm_longhouse", "cm_smelter", "cm_ropetower", "cm_signalmast", "cm_lifeboat")
PROPS = ("cm_rope", "cm_flags", "cm_ropeway")

if __name__ == "__main__":
    export(TARGETS, lambda n: "props" if n in PROPS else "buildings" if n in LARGE else "town")
