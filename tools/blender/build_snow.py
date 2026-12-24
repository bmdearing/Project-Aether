"""Snow Figment maps' own pieces: a hunting lodge (Frostwood), a stave church (Taiga), a mammoth being cut from the ice
(Tundra), a bronze colossus in the glacier (Glacier Pass) and a king's tomb of ice (Frozen Crypt), with what stands
along the way to each.

Run headless:  blender -b --factory-startup --python tools/blender/build_snow.py -- [name ...]
Writes doodads/buildings/sn_*.glb (large, fronts face -Y), town/sn_*.glb (small) and props/sn_seam.glb (the crypt's
floor strip, along X). JourneyBuilder.gd places the open maps' pieces, InteriorBuilder.gd and RoomDresser.gd the crypt's.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_coast_maps import *  # noqa: E402,F403

LOG = (0.86, 0.66, 0.46)
TAR = (0.62, 0.46, 0.34)
OXBLOOD = (0.62, 0.20, 0.14)
COLD = (0.70, 0.74, 0.80)
FUR = [(0.50, 0.36, 0.24), (0.72, 0.62, 0.50), (0.36, 0.30, 0.27), (0.62, 0.44, 0.28)]
BONE = (0.84, 0.73, 0.56)
BRONZE = (0.78, 0.60, 0.36)


def drift(b, x, y, rx, ry, h, seed=0, rings=4, sides=14):
    with b.at(x, y):
        Mound(rx, ry, h, seed).skin(b, "snow", WHITE, rings, sides, smooth=True)


def roof_y(b, mat, x0, x1, y0, y1, eave, ridge, over=0.45, thick=0.16, ends="timber", snow=True):
    """roof() with its ridge toward -Y instead of along X, snow lying on it."""
    with frame(b, Matrix.Rotation(math.radians(90), 4, "Z")):
        b.roof(mat, y0, y1, -x1, -x0, eave, ridge, over, thick, ends)
        if snow:
            b.roof("snow", y0 + 0.15, y1 - 0.15, -x1 + 0.1, -x0 - 0.1, eave + thick + 0.1, ridge + thick + 0.05, over - 0.05, 0.14, "snow")


def roof_x(b, mat, x0, x1, y0, y1, eave, ridge, over=0.45, thick=0.16, ends="timber"):
    b.roof(mat, x0, x1, y0, y1, eave, ridge, over, thick, ends)
    b.roof("snow", x0 + 0.15, x1 - 0.15, y0 + 0.1, y1 - 0.1, eave + thick + 0.1, ridge + thick + 0.05, over - 0.05, 0.14, "snow")


def gable_y(b, mat, x0, x1, eave, ridge, y, tint=WHITE, front=True):
    m = (x0 + x1) / 2
    f = [(x0, y, eave), (x1, y, eave), (m, y, ridge)]
    b.face(mat, f if front else f[::-1], tint)


def log_corner(b, x, y, z0, z1, d=0.3):
    """Crossed log ends at a corner."""
    z, k = z0 + d / 2, 0
    while z < z1 - d / 4:
        v = (0.5, 0, 0) if k % 2 else (0, 0.5, 0)
        b.tube("bark", [(x - v[0], y - v[1], z), (x + v[0], y + v[1], z)], d * 0.52, 7, LOG, cap_mat="logend")
        z += d * 0.93
        k += 1


def log_house(b, x0, x1, y0, y1, h, fronts, sides=1, back=2, door_tint=OXBLOOD, lit=0.95):
    for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
        with b.at(x, y, 0, turn):
            holes = fronts if turn == 0 else spaced(w, back if turn == 180 else sides, 1.1, 1.2, 2.7)
            b.wall("plank", w, -0.5, h, holes, foot=0.7)
            for o in holes:
                b.door(o, tint=door_tint) if o[2] < 0.7 else b.window(o, 2, 3, (0.5, 0.3, 0.2), sill="timber", lintel="timber", lit=lit)
            z = 0.2                              # courses of half logs between the openings
            while z < h - 0.1:
                edges = [0.0] + sorted(sum(([o[0] - 0.1, o[1] + 0.1] for o in holes if o[2] - 0.15 < z < o[3] + 0.15), [])) + [w]
                for p, q in zip(edges[::2], edges[1::2]):
                    if q - p > 0.2:
                        b.tube("bark", [(p, 0.03, z), (q, 0.03, z)], 0.2, 6, b.tone(LOG, 0.1), cap=False)
                z += 0.37
    for x in (x0, x1):
        for y in (y0, y1):
            log_corner(b, x, y, -0.2, h)


def antlers(b, x, y, z, s=1.0, tint=BONE):
    for e in (-1, 1):
        pts = [(x + e * 0.08 * s, y, z), (x + e * 0.55 * s, y - 0.15 * s, z + 0.3 * s), (x + e * 0.8 * s, y - 0.2 * s, z + 0.9 * s), (x + e * 0.65 * s, y - 0.15 * s, z + 1.4 * s)]
        b.tube("bone", pts, [0.07 * s, 0.06 * s, 0.045 * s, 0.015 * s], 6, tint)
        for k, (p, d) in enumerate(((pts[1], (0.12, -0.3, 0.45)), (pts[2], (0.45, -0.15, 0.4)), (pts[1], (0.5, -0.1, 0.2)))):
            p = Vector(p)
            b.tube("bone", [p, p + Vector((e * d[0], d[1], d[2])) * s], [0.045 * s, 0.012 * s], 5, tint)


def stone_stack(b, x, y, w, z1, tint=COLD):
    b.box("cutstone", (x - w, y - w * 0.8, -0.5), (x + w, y + w * 0.8, z1 * 0.5), tint)
    b.box("cutstone", (x - w * 0.7, y - w * 0.6, z1 * 0.5), (x + w * 0.7, y + w * 0.6, z1), tint)
    b.box("snow", (x - w * 0.85, y - w * 0.75, z1), (x + w * 0.85, y + w * 0.75, z1 + 0.14))
    b.box("metal", (x - w * 0.4, y - w * 0.35, z1 + 0.12), (x + w * 0.4, y + w * 0.35, z1 + 0.18), DARK)


# ---------------------------------------------------------------- Frostwood: the hunting lodge

def sn_lodge():
    """The lodge: a tall log hall gable to the front with a window up to the ridge, two lower wings, a covered porch hung
    with lanterns, antlers over the door, stone chimneys, hides stretched along the wall."""
    b = Build("sn_lodge", 801)
    hx, y0, y1, h, ridge = 4.6, 4.0, 15.0, 5.2, 10.6
    log_house(b, -hx, hx, y0, y1, h, [(1.0, 2.5, 1.2, 3.6), (3.5, 5.7, 0.5, 3.5), (6.7, 8.2, 1.2, 3.6)], 2, 2)
    roof_y(b, "shingle", -hx, hx, y0, y1, h, ridge, 1.0, 0.2)
    gable_y(b, "plank", -hx, hx, h, ridge, y0 + 0.02)
    gable_y(b, "plank", -hx, hx, h, ridge, y1 - 0.02, front=False)
    b.face("glass", [(-2.6, y0 - 0.05, h + 0.25), (2.6, y0 - 0.05, h + 0.25), (0.25, y0 - 0.05, ridge - 1.6), (-0.25, y0 - 0.05, ridge - 1.6)], grey(0.95))
    for x in (-1.5, 0, 1.5):
        b.beam("timber", (x, y0 - 0.1, h + 0.2), (x, y0 - 0.1, ridge - 1.4 - abs(x) * 1.25), 0.16)
    b.beam("timber", (-2.0, y0 - 0.1, h + 1.7), (2.0, y0 - 0.1, h + 1.7), 0.16)
    b.beam("timber", (-3.4, y0 - 0.1, h + 0.12), (3.4, y0 - 0.1, h + 0.12), 0.3)
    for s in (-1, 1):                            # barge boards crossed at the ridge
        b.beam("timber", (s * 6.0, y0 - 1.1, h - 1.0), (-s * 0.9, y0 - 1.1, ridge + 1.35), 0.24, 0.4, (0.8, 0.5, 0.36))
    antlers(b, 0, y0 - 1.3, ridge - 0.4, 1.7)
    # Wings.
    for s in (-1, 1):
        x0, x1 = sorted((s * hx, s * 12.6))
        log_house(b, x0, x1, 6.6, 12.8, 3.4, spaced(8.0, 3, 1.1, 1.2, 2.7) if s < 0 else [(0.9, 2.0, 1.2, 2.7), (3.4, 4.8, 0.3, 2.7), (6.1, 7.2, 1.2, 2.7)], 1, 2)
        roof_x(b, "shingle", x0 - (0.3 if s < 0 else -0.4), x1 + (0.3 if s > 0 else -0.4), 6.6, 12.8, 3.4, 6.4, 0.5)
        b.gable("plank", 6.6, 12.8, 3.4, 6.4, s * 12.58, s)
        stone_stack(b, s * 10.4, 12.6, 0.9, 8.6)
    stone_stack(b, 3.0, 13.0, 1.1, 13.2)
    # Porch.
    b.box("plank", (-5.4, 0.8, 0.2), (5.4, y0, 0.45), grey(0.8), along=(1, 0, 0))
    steps(b, 0, 0.8, 0.45, 3.2, 2, "timber", grey(0.8), 0.2, 0.35)
    for x in (-5.1, -2.1, 2.1, 5.1):
        b.cyl("bark", x, 1.1, 0.0, 3.6, 0.2, 0.17, 8, LOG)
        b.beam("timber", (x, 1.1, 2.9), (x + (0.8 if x < 0 else -0.8), 1.1, 3.6), 0.14)
    b.beam("bark", (-5.6, 1.1, 3.7), (5.6, 1.1, 3.7), 0.3, tint=LOG)
    b.slope("shingle", ((-5.9, 0.4, 3.75), (5.9, 0.4, 3.75)), ((-5.9, y0, 4.8), (5.9, y0, 4.8)), 0.14)
    b.slope("snow", ((-5.8, 0.45, 3.95), (5.8, 0.45, 3.95)), ((-5.8, y0, 5.0), (5.8, y0, 5.0)), 0.14, "snow")
    for x in (-3.6, 3.6):
        lantern(b, x, 1.1, 3.1, (1.0, 0.86, 0.62))
        b.light("amber", x, 0.6, 2.7, 11)
    b.rail_guard([(-5.1, 1.1, 0.45), (-2.1, 1.1, 0.45)], 0.95, LOG)
    b.rail_guard([(2.1, 1.1, 0.45), (5.1, 1.1, 0.45)], 0.95, LOG)
    antlers(b, 0, 0.9, 3.7, 0.9)
    # Hides stretched on frames against the wings, firewood, drifts.
    for x, t in ((-10.8, 0), (-7.2, 1), (10.9, 2)):
        for e in (-0.8, 0.8):
            b.beam("timber", (x + e, 6.0, 0), (x + e, 6.35, 2.5), 0.09)
        for z in (0.4, 2.3):
            b.beam("timber", (x - 0.95, 6.03 + z * 0.14, z), (x + 0.95, 6.03 + z * 0.14, z), 0.08)
        out = [(0.0, 2.2), (0.55, 2.1), (0.4, 1.5), (0.65, 0.6), (0.2, 0.75), (-0.2, 0.75), (-0.65, 0.6), (-0.4, 1.5), (-0.55, 2.1)]
        c = Vector((x, 6.0 + 1.4 * 0.14, 1.4))
        for p, q in zip(out, out[1:] + out[:1]):
            two(b, "hide", [(x + p[0], 5.98 + p[1] * 0.14, p[1]), (x + q[0], 5.98 + q[1] * 0.14, q[1]), c], mul(FUR[t], 1.5), (0, 0, 1))
    for k in range(4):
        for i in range(7 - k):
            b.tube("bark", [(6.2 + 0.32 * i + 0.16 * k, 5.4, 0.17 + 0.28 * k), (6.2 + 0.32 * i + 0.16 * k, 6.3, 0.17 + 0.28 * k)], 0.16, 7, LOG, cap_mat="logend")
    drift(b, -13.0, 7.0, 2.2, 3.4, 1.3, 3)
    drift(b, 13.2, 9.5, 2.0, 4.0, 1.5, 4)
    drift(b, -6.4, 4.6, 1.5, 1.4, 0.9, 5)
    drift(b, 6.2, 3.0, 1.4, 2.0, 0.8, 6)
    return b


def sn_lantern():
    """Trail post: a peeled pole with a shed antler and a hung lantern."""
    b = Build("sn_lantern", 802)
    b.tube("bark", [(0, 0, -0.5), (0.03, 0, 1.6), (0, 0, 3.0)], [0.12, 0.1, 0.08], 7, LOG)
    b.beam("timber", (0, 0.2, 2.65), (0, -0.85, 2.8), 0.08)
    b.beam("timber", (0, 0, 2.2), (0, -0.5, 2.72), 0.06)
    with frame(b, Matrix.Translation((0, 0.0, 0.0))):
        antlers(b, 0, -0.12, 1.75, 0.5)
    lantern(b, 0, -0.75, 2.45, (1.0, 0.84, 0.58))
    b.light("amber", 0, -0.85, 2.1, 8)
    b.cyl("snow", 0, 0, 2.98, 3.12, 0.13, 0.03, 7)
    drift(b, 0, 0, 0.55, 0.5, 0.25, 7, 3, 9)
    return b


def runner(b, x0, x1, y, z=0.0, h=0.4):
    b.tube("timber", [(x0, y, z + 0.05), (x1 - 0.5, y, z + 0.05), (x1, y, z + 0.18), (x1 + 0.35, y, z + 0.6)], 0.05, 6, (0.85, 0.65, 0.45))
    for k in range(3):
        x = x0 + 0.25 + (x1 - x0 - 0.9) * k / 2
        b.beam("timber", (x, y, z + 0.05), (x, y * 0.85, z + h), 0.06)


def sn_sled():
    """A trapper's sled, loaded: furs roped down, traps, snowshoes, a lantern."""
    b = Build("sn_sled", 803)
    for y in (-0.45, 0.45):
        runner(b, -1.7, 1.5, y)
    b.box("plank", (-1.7, -0.5, 0.4), (1.4, 0.5, 0.47), (0.85, 0.7, 0.5), along=(1, 0, 0))
    b.beam("timber", (-1.7, -0.42, 0.45), (-2.0, -0.42, 1.35), 0.06)
    b.beam("timber", (-1.7, 0.42, 0.45), (-2.0, 0.42, 1.35), 0.06)
    b.beam("timber", (-2.0, -0.5, 1.32), (-2.0, 0.5, 1.32), 0.07)
    for k in range(5):
        with b.at(-0.5 + 0.03 * k, 0, 0.47 + 0.13 * k, b.rnd.uniform(-7, 7)):
            b.box("hide", (-1.0 + 0.05 * k, -0.52, 0), (0.95 - 0.06 * k, 0.52, 0.13), FUR[k % 4])
    for x in (-1.0, -0.1):
        b.box("linen", (x - 0.03, -0.55, 0.45), (x + 0.03, 0.55, 1.15), (0.6, 0.5, 0.35))
    crates(b, ((1.05, 0.0, 0.5, 0.47),))
    for y in (-0.25, 0.25):
        b.ring("metal", (0.85, y - 0.55, 0.65), (0.2, 1, 0.1), 0.2, 0.04, 10, RUSTED)
    for k, x in enumerate((-2.6, -2.95)):        # snowshoes stood in the snow
        with b.at(x, 0.3 + 0.1 * k, 0.55, 15 * k):
            for p, q in (((0, 0, -0.55), (0.17, 0, -0.1)), ((0.17, 0, -0.1), (0.13, 0, 0.35)), ((0.13, 0, 0.35), (-0.13, 0, 0.35)), ((-0.13, 0, 0.35), (-0.17, 0, -0.1)), ((-0.17, 0, -0.1), (0, 0, -0.55))):
                b.beam("timber", p, q, 0.04)
            for z in (-0.1, 0.1, 0.25):
                b.beam("linen", (-0.15, 0, z), (0.15, 0, z), 0.02, 0.02, (0.6, 0.5, 0.35))
    lantern(b, 1.75, -0.45, 0.75, (1.0, 0.86, 0.6))
    b.light("amber", 1.7, -0.8, 0.8, 6)
    drift(b, 0.4, 1.0, 1.6, 0.7, 0.45, 9, 3, 11)
    return b


def sn_smokehouse():
    """A-frame smokehouse, haunches hung in its open mouth over the embers."""
    b = Build("sn_smokehouse", 804)
    for s in (-1, 1):
        two(b, "shingle", [(s * 1.9, -0.4, -0.1), (s * 1.9, 3.0, -0.1), (0, 3.0, 3.6), (0, -0.4, 3.6)], WHITE, (0, 0, 1))
        for y in (-0.4, 3.0):
            b.beam("timber", (s * 2.0, y, -0.2), (-s * 0.25, y, 4.0), 0.15)
        two(b, "snow", [(s * 1.62, -0.35, 0.75), (s * 1.62, 2.95, 0.75), (s * 0.05, 2.95, 3.72), (s * 0.05, -0.35, 3.72)], WHITE)
    b.face("plank", [(1.85, 2.9, 0), (-1.85, 2.9, 0), (0, 2.9, 3.5)], grey(0.5))
    b.face("plank", [(-1.85, 2.88, 0), (1.85, 2.88, 0), (0, 2.88, 3.5)], grey(0.4))
    for z in (2.35, 1.75):
        w = 1.85 * (1 - z / 3.6)
        b.beam("timber", (-w, 0.3, z), (w, 0.3, z), 0.07)
        for k in range(3):
            x = -w * 0.65 + w * 0.65 * k
            b.tube("hide", [(x, 0.3, z - 0.08), (x, 0.3, z - 0.3), (x, 0.3, z - 0.52), (x, 0.3, z - 0.62)], [0.03, 0.13, 0.15, 0.05], 7, (0.50, 0.20, 0.15))
    embers(b, 0, 0.8, 0.45, 7)
    b.box("cutstone", (-0.8, 0.0, -0.2), (0.8, 0.15, 0.2), COLD)
    for x, y, r in ((-2.3, 1.2, 0), (-2.3, 1.55, 0), (-2.3, 1.38, 0.3)):
        b.tube("bark", [(x, y, 0.16 + r), (x - 1.0, y, 0.16 + r)], 0.17, 7, LOG, cap_mat="logend")
    b.cyl("timber", 2.4, -0.4, -0.1, 0.55, 0.32, 0.3, 9, LOG)
    b.beam("timber", (2.4, -0.4, 0.55), (2.75, -0.55, 1.15), 0.05)
    b.box("metal", (2.3, -0.47, 0.5), (2.5, -0.33, 0.72), IRON)
    drift(b, 2.3, 2.2, 1.0, 1.6, 0.8, 5, 3, 11)
    return b


# ---------------------------------------------------------------- Taiga: the stave church

def dragon_head(b, x, y, z, s, turn):
    with b.at(x, y, z, turn):
        b.tube("timber", [(0, 0, 0), (0, -0.5 * s, 0.35 * s), (0, -0.7 * s, 0.9 * s), (0, -1.1 * s, 1.15 * s), (0, -1.5 * s, 1.0 * s)], [0.14 * s, 0.13 * s, 0.11 * s, 0.13 * s, 0.04 * s], 6, TAR)
        b.tube("timber", [(0, -0.75 * s, 1.0 * s), (0, -0.5 * s, 1.5 * s)], [0.08 * s, 0.01], 5, TAR)


def tier(b, hx, y0, y1, z0, z1, ridge, along_y=True, windows=0, lit=0.95):
    """One stage of the church: stave walls and its steep snowy roof."""
    for turn, x, y, w in ((0, -hx, y0, 2 * hx), (90, hx, y0, y1 - y0), (180, hx, y1, 2 * hx), (270, -hx, y1, y1 - y0)):
        with b.at(x, y, z0, turn):
            holes = spaced(w, windows, 0.5, 0.35, z1 - z0 - 0.35) if windows and turn != 180 else []
            b.wall("plank", w, 0, z1 - z0, holes, foot=0.7)
            for o in holes:
                b.window(o, 1, 2, TAR, sill=None, lintel=None, lit=lit)
            n = max(2, int(w / 0.8))
            for k in range(n + 1):
                x2 = w * k / n
                if all(not o[0] - 0.08 < x2 < o[1] + 0.08 for o in holes):
                    b.beam("timber", (x2, -0.04, 0), (x2, -0.04, z1 - z0), 0.12, tint=TAR)
    if along_y:
        roof_y(b, "shingle", -hx, hx, y0, y1, z1, ridge, 0.6, 0.16)
        gable_y(b, "plank", -hx, hx, z1, ridge, y0)
        gable_y(b, "plank", -hx, hx, z1, ridge, y1, front=False)


def sn_church():
    """The stave church: three shrinking tiers of steep shingled roofs under a spire, dragon heads on the ridges, a low
    gallery round the foot, a carved porch, a separate bell tower and a picket of staves."""
    b = Build("sn_church", 811)
    cy = 9.0
    b.box("cutstone", (-6.4, 3.0, -0.6), (6.4, 15.6, 0.4), COLD)
    # Gallery with a lean-to roof all round.
    for turn, x, y, w in ((0, -5.9, 3.5, 11.8), (90, 5.9, 3.5, 11.6), (180, 5.9, 15.1, 11.8), (270, -5.9, 15.1, 11.6)):
        with b.at(x, y, 0.4, turn):
            holes = [(4.9, 6.9, 0.0, 2.1)] if turn == 0 else []
            b.wall("plank", w, 0, 1.2 if turn else 1.2, [(4.9, 6.9, 0.0, 1.2)] if turn == 0 else [], foot=0.8, head=0.8)
            for k in range(11):
                x2 = w * k / 10
                if not (holes and 4.95 < x2 < 6.85):
                    b.cyl("timber", x2, 0, 0, 2.3, 0.09, sides=6, tint=TAR)
            b.beam("timber", (0, 0, 2.3), (w, 0, 2.3), 0.18, tint=TAR)
            b.slope("shingle", ((-0.6, -0.6, 2.2), (w + 0.6, -0.6, 2.2)), ((1.5, 1.8, 3.9), (w - 1.5, 1.8, 3.9)), 0.12)
            b.slope("snow", ((-0.5, -0.5, 2.4), (w + 0.5, -0.5, 2.4)), ((1.5, 1.8, 4.06), (w - 1.5, 1.8, 4.06)), 0.12, "snow")
    tier(b, 4.2, 5.2, 13.4, 0.4, 5.6, 9.2, windows=3)
    tier(b, 2.7, 6.6, 12.0, 6.4, 9.4, 12.8, windows=3)
    tier(b, 1.4, 7.9, 10.7, 10.9, 13.4, 15.4, windows=1)
    b.cyl("shingle", 0, cy + 0.3, 14.2, 21.0, 1.25, 0.05, 8, WHITE)
    b.cyl("snow", 0, cy + 0.3, 14.4, 16.2, 1.29, 0.98, 8)
    b.cyl("metal", 0, cy + 0.3, 20.7, 22.4, 0.06, 0.03, 6, BRASS)
    b.ring("metal", (0, cy + 0.3, 22.0), (0, 1, 0), 0.34, 0.07, 12, BRASS)
    for z, y0, y1, s in ((9.5, 4.6, 14.0, 1.2), (13.1, 6.0, 12.6, 0.95), (15.6, 7.3, 11.3, 0.7)):
        dragon_head(b, 0, y0 + 0.3, z - 0.3, s, 0)
        dragon_head(b, 0, y1 - 0.3, z - 0.3, s, 180)
    # Porch.
    for s in (-1, 1):
        b.box("timber", (s * 1.35 - 0.2, 2.0, 0), (s * 1.35 + 0.2, 2.4, 3.2), OXBLOOD)
        for k in range(4):
            b.ring("timber", (s * 1.35, 1.98, 0.8 + 0.6 * k), (0, 1, 0), 0.14, 0.05, 8, OCHRE)
    b.box("timber", (-1.6, 2.0, 3.1), (1.6, 2.4, 3.45), OXBLOOD)
    roof_y(b, "shingle", -1.5, 1.5, 2.0, 4.4, 3.3, 5.6, 0.45)
    gable_y(b, "plank", -1.5, 1.5, 3.3, 5.6, 2.1, OXBLOOD)
    dragon_head(b, 0, 1.8, 5.4, 0.8, 0)
    b.box("cutstone", (-1.5, 1.4, -0.4), (1.5, 3.4, 0.2), COLD)
    with b.at(-1.0, 5.15, 0.4):
        b.box("glass", (0.1, -0.1, 0.05), (1.9, 0.0, 2.4), grey(0.85), skip="Y")
        for x in (0.0, 1.0, 2.0):
            b.beam("timber", (x, -0.14, 0), (x, -0.14, 2.5), 0.14, tint=OXBLOOD)
    b.light("amber", 0, 1.6, 2.6, 13)
    for s in (-1, 1):
        lantern(b, s * 1.35, 1.75, 2.7, (1.0, 0.84, 0.58))
    # Bell tower.
    with b.at(10.6, 8.2):
        b.box("cutstone", (-2.0, -2.0, -0.6), (2.0, 2.0, 0.4), COLD)
        for s in (-1, 1):
            for t in (-1, 1):
                b.beam("timber", (s * 1.7, t * 1.7, 0.3), (s * 1.15, t * 1.15, 7.4), 0.3, tint=TAR)
        for turn in (0, 90, 180, 270):
            with b.at(0, 0, 0, turn):
                two(b, "plank", [(-1.7, -1.72, 0.4), (1.7, -1.72, 0.4), (1.38, -1.4, 4.4), (-1.38, -1.4, 4.4)], TAR, (0, 0, 1))
                b.beam("timber", (-1.35, -1.36, 4.6), (1.2, -1.2, 7.2), 0.14, tint=TAR)
                b.beam("timber", (1.35, -1.36, 4.6), (-1.2, -1.2, 7.2), 0.14, tint=TAR)
                b.face("shingle", [(-1.9, -1.9, 7.3), (1.9, -1.9, 7.3), (0, 0, 11.4)])
                b.face("shingle", [(1.9, -1.9, 7.3), (-1.9, -1.9, 7.3), (0, 0, 7.9)], grey(0.4))
                b.face("snow", [(-1.75, -1.8, 7.55), (1.75, -1.8, 7.55), (0, -0.1, 11.3)])
        b.tube("metal", [(0, 0, 6.8), (0, 0, 6.5), (0, 0, 5.8), (0, 0, 5.4), (0, 0, 5.25)], [0.12, 0.45, 0.55, 0.75, 0.85], 12, BRASS)
        b.beam("timber", (-1.3, 0, 6.9), (1.3, 0, 6.9), 0.22, tint=TAR)
        b.cyl("metal", 0, 0, 11.3, 12.4, 0.05, 0.02, 5, BRASS)
        b.light("amber", 0, -1.0, 5.0, 8)
    # Grave markers and the picket in front.
    for x, y, a in ((-9.0, 5.0, 4), (-10.6, 6.8, -6), (-8.6, 8.8, 7), (-11.2, 10.4, -3), (-9.4, 12.0, 5)):
        grave_mark(b, x, y, a)
    for s in (-1, 1):
        for k in range(16):
            x = s * (2.4 + 0.72 * k)
            b.beam("timber", (x, 0, -0.3), (x, 0, 1.25 + 0.12 * (k % 2)), 0.2, 0.08, b.tone(TAR, 0.15))
        for z in (0.4, 0.95):
            b.beam("timber", (s * 2.2, 0.1, z), (s * 13.4, 0.1, z), 0.08, 0.1, TAR)
        b.beam("timber", (s * 2.2, 0, -0.4), (s * 2.2, 0, 2.0), 0.24, tint=OXBLOOD)
        b.cyl("snow", s * 2.2, 0, 2.0, 2.16, 0.18, 0.04, 6)
    drift(b, -6.8, 5.0, 1.4, 3.0, 1.1, 5)
    drift(b, 7.2, 12.0, 1.6, 3.4, 1.4, 6)
    drift(b, 5.0, 1.2, 3.2, 1.0, 0.7, 8)
    drift(b, -11.0, 8.5, 2.6, 4.6, 0.45, 9)
    return b


def grave_mark(b, x, y, tilt=0):
    with b.at(x, y, 0, tilt * 2, tilt):
        b.beam("timber", (0, 0, -0.3), (0, 0, 1.9), 0.13, tint=TAR)
        b.beam("timber", (-0.42, 0, 1.25), (0.42, 0, 1.25), 0.11, tint=TAR)
        for s in (-1, 1):
            b.beam("timber", (0, 0, 2.1), (s * 0.55, 0, 1.45), 0.06, 0.3, (0.7, 0.5, 0.36))
            b.beam("snow", (0, 0, 2.17), (s * 0.55, 0, 1.53), 0.06, 0.28)


def sn_wayshrine():
    """Wayside shrine: a carved post with a little roof over an icon and its lamp."""
    b = Build("sn_wayshrine", 812)
    b.box("timber", (-0.12, -0.12, -0.5), (0.12, 0.12, 1.7), TAR)
    b.box("timber", (-0.36, -0.2, 1.7), (0.36, 0.2, 1.8), OXBLOOD)
    b.box("timber", (-0.33, 0.1, 1.8), (0.33, 0.18, 2.5), OXBLOOD)
    for s in (-1, 1):
        b.box("timber", (s * 0.31 - 0.04, -0.16, 1.8), (s * 0.31 + 0.04, 0.18, 2.5), OXBLOOD)
        b.slope("shingle", ((s * 0.62, -0.38, 2.36), (s * 0.62, 0.34, 2.36)) if s > 0 else ((s * 0.62, 0.34, 2.36), (s * 0.62, -0.38, 2.36)), ((0, -0.38, 3.0), (0, 0.34, 3.0)) if s > 0 else ((0, 0.34, 3.0), (0, -0.38, 3.0)), 0.06)
        b.beam("snow", (s * 0.6, -0.02, 2.47), (s * 0.02, -0.02, 3.09), 0.66, 0.08)
    b.box("metal", (-0.2, 0.06, 1.95), (0.2, 0.1, 2.42), BRASS)
    b.box("linen", (-0.09, 0.04, 2.0), (0.09, 0.07, 2.2), (0.5, 0.16, 0.14))
    b.tube("linen", [(0, 0.05, 2.22), (0, 0.05, 2.36)], 0.07, 8, (0.9, 0.7, 0.5))
    b.cyl("glass", 0, -0.08, 1.8, 1.95, 0.06, sides=7, tint=(1.0, 0.5, 0.35))
    b.light("amber", 0, -0.35, 2.0, 7)
    drift(b, 0, 0.05, 0.6, 0.5, 0.28, 3, 3, 9)
    return b


def sn_sleigh():
    """A painted horse sleigh left by the way, rugs still on its seat."""
    b = Build("sn_sleigh", 813)
    for y in (-0.55, 0.55):
        runner(b, -1.5, 1.6, y, h=0.5)
    prof = [(-1.5, 0.5), (1.0, 0.5), (1.55, 1.0), (1.7, 1.6), (1.55, 1.6), (1.1, 0.95), (0.4, 0.85), (-0.5, 0.95), (-1.2, 1.5), (-1.75, 1.75)]
    for y in (-0.66, 0.66):
        plate(b, "timber", prof, y - 0.035, y + 0.035, OXBLOOD)
    b.box("plank", (-1.4, -0.63, 0.5), (1.2, 0.63, 0.56), (0.8, 0.62, 0.45))
    b.box("plank", (-1.15, -0.63, 0.9), (-0.4, 0.63, 0.98), OXBLOOD)
    two(b, "timber", [(-1.45, -0.63, 0.6), (-1.45, 0.63, 0.6), (-1.75, 0.63, 1.75), (-1.75, -0.63, 1.75)], OXBLOOD, (0, 0, 1))
    b.box("hide", (-1.2, -0.55, 0.98), (-0.45, 0.2, 1.12), FUR[1])
    two(b, "hide", [(-0.45, -0.5, 1.1), (-0.45, 0.2, 1.1), (-0.2, 0.25, 0.62), (-0.2, -0.55, 0.62)], FUR[1], (0, 0, 1))
    for y in (-0.7, 0.7):                        # shafts dropped in the snow
        b.tube("timber", [(1.3, y * 0.9, 0.5), (2.4, y, 0.16), (3.6, y * 0.8, 0.12)], 0.045, 6, (0.8, 0.6, 0.42))
    for k in range(5):
        chunk(b, "metal", (2.6 + 0.16 * k, -0.35 + 0.05 * (-1) ** k, 0.12), 0.07, BRASS)
    lantern(b, 1.65, -0.8, 1.55, (1.0, 0.84, 0.58))
    b.light("amber", 1.6, -1.1, 1.5, 6)
    drift(b, -0.6, 1.2, 1.9, 0.8, 0.55, 8, 3, 11)
    return b


def sn_graves():
    """A small burial ground: roofed crosses in the drifts, a low picket, one lamp burning."""
    b = Build("sn_graves", 814)
    for x, y, a in ((-1.7, 0.6, 5), (-0.3, 1.1, -7), (1.2, 0.7, 3), (0.5, -0.7, -4)):
        grave_mark(b, x, y, a)
        drift(b, x, y - 0.75, 0.5, 0.95, 0.3, int(x * 10) + 20, 3, 9)
    for k in range(9):
        x = -2.4 + 0.6 * k
        if k not in (3, 4):
            b.beam("timber", (x, -1.9, -0.2), (x + b.rnd.uniform(-0.06, 0.06), -1.9, b.rnd.uniform(0.65, 0.85)), 0.13, 0.06, TAR)
    for x0, x1 in ((-2.5, -1.1), (0.5, 2.5)):
        b.beam("timber", (x0, -1.85, 0.4), (x1, -1.85, 0.4), 0.05, 0.08, TAR)
    b.cyl("cutstone", -0.55, -0.9, -0.1, 0.25, 0.2, 0.17, 8, COLD)
    b.cyl("glass", -0.55, -0.9, 0.25, 0.5, 0.1, sides=8, tint=(1.0, 0.5, 0.35))
    b.cyl("metal", -0.55, -0.9, 0.5, 0.62, 0.14, 0.03, 8, IRON)
    b.light("amber", -0.55, -1.1, 0.7, 6)
    return b


def sn_bell():
    """An alarm bell in a snow-roofed frame, for finding the way in a blizzard."""
    b = Build("sn_bell", 815)
    b.box("cutstone", (-1.3, -0.8, -0.4), (1.3, 0.8, 0.2), COLD)
    for s in (-1, 1):
        b.beam("timber", (s * 1.0, 0, 0.1), (s * 0.85, 0, 2.9), 0.2, tint=TAR)
        b.beam("timber", (s * 0.98, -0.65, 0.15), (s * 0.9, 0, 1.6), 0.12, tint=TAR)
        b.beam("timber", (s * 0.98, 0.65, 0.15), (s * 0.9, 0, 1.6), 0.12, tint=TAR)
    b.beam("timber", (-1.1, 0, 2.75), (1.1, 0, 2.75), 0.2, tint=OXBLOOD)
    roof_x(b, "shingle", -1.15, 1.15, -0.5, 0.5, 2.85, 3.6, 0.25, 0.08)
    b.tube("metal", [(0, 0, 2.6), (0, 0, 2.4), (0, 0, 1.95), (0, 0, 1.7), (0, 0, 1.6)], [0.08, 0.27, 0.34, 0.46, 0.52], 12, BRASS)
    b.tube("metal", [(0, 0, 1.75), (0, 0, 1.45)], [0.03, 0.09], 7, IRON)
    cord(b, (0, 0, 1.45), (0.1, -0.1, 0.75), 0, 0.02, 2)
    drift(b, 1.4, 0.7, 0.9, 0.7, 0.5, 4, 3, 10)
    return b


# ---------------------------------------------------------------- Tundra: the mammoth

def ice_lump(b, pts, z0, z1, seed, shrink=0.82, tint=WHITE):
    """Faceted ice prism on an outline, its top broken inward."""
    r = random.Random(seed)
    c = Vector((sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts), 0))
    lo = [Vector((x, y, z0)) for x, y in pts]
    mid = [c.lerp(Vector((x, y, 0)), r.uniform(0.94, 1.05)) + Vector((0, 0, z0 + (z1 - z0) * r.uniform(0.45, 0.7))) for x, y in pts]
    hi = [c.lerp(Vector((x, y, 0)), shrink * r.uniform(0.86, 1.08)) + Vector((0, 0, z1 * r.uniform(0.86, 1.05))) for x, y in pts]
    n = len(pts)
    for a, bb in ((lo, mid), (mid, hi)):
        for i in range(n):
            j = (i + 1) % n
            b.face("ice", [a[i], a[j], bb[j]], tint)
            b.face("ice", [a[i], bb[j], bb[i]], tint)
    top = sum(hi, Vector()) / n + Vector((0, 0, 0.12))
    for i in range(n):
        b.face("snow", [hi[i], hi[(i + 1) % n], top])


def sn_mammoth():
    """A mammoth twice the size any should be, its skeleton half cut from a block of old ice: staging and ladders on it, a
    steam boiler thawing the rest, spoil heaps, the expedition's crane lifting a rib."""
    b = Build("sn_mammoth", 821)
    cy = 7.6
    P = lambda x, y, z: Vector((x, cy + y, z))
    # Ice still round the legs and hind quarters.
    ice_lump(b, [(-10.5, 3.6), (-6.0, 2.6), (-2.2, 3.4), (0.2, 4.2), (0.8, 8.8), (-2.0, 12.4), (-7.0, 13.0), (-10.8, 10.4)], -0.5, 5.6, 5, 0.86)
    ice_lump(b, [(-11.8, 6.0), (-9.0, 4.4), (-7.0, 6.0), (-7.2, 11.0), (-10.4, 12.6), (-12.4, 9.6)], -0.5, 8.4, 6, 0.7)
    ice_lump(b, [(0.2, 9.0), (3.2, 8.2), (6.4, 9.6), (5.6, 12.8), (1.0, 13.0)], -0.5, 2.6, 7, 0.85)
    ice_lump(b, [(1.6, 3.6), (3.6, 3.0), (4.6, 4.4), (3.0, 5.6), (1.4, 5.2)], -0.5, 1.3, 8, 0.8)
    # Spine from hips to skull.
    spine = [(-8.0, 6.6), (-5.6, 8.2), (-2.6, 9.2), (0.8, 9.7), (3.6, 9.6), (5.4, 9.0), (6.6, 8.6)]
    for (x0, z0), (x1, z1) in zip(spine, spine[1:]):
        b.tube("bone", [P(x0, 0, z0), P(x1, 0, z1)], 0.3, 8, BONE)
        for k in range(4):
            t = (k + 0.5) / 4
            x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
            tall = 0.7 + 1.0 * math.exp(-((x - 2.4) / 2.4) ** 2)
            b.beam("bone", P(x, 0, z), P(x - 0.25, 0, z + tall), 0.24, 0.3, b.tone(BONE, 0.08))
    b.tube("bone", [P(-8.0, 0, 6.6), P(-9.6, 0, 5.2), P(-10.2, 0, 3.6)], [0.26, 0.18, 0.06], 7, BONE)
    # Ribs.
    for k in range(9):
        x = -3.6 + 0.88 * k
        top = 9.0 + 0.6 * math.sin((x + 5) / 3.2)
        wide, deep = 2.0 - 0.09 * abs(k - 4), 5.6 - 0.34 * abs(k - 4)
        for s in (-1, 1):
            if (k, s) in ((3, -1), (6, -1)):
                pts = [P(x, 0, top), P(x, s * wide * 0.8, top - 0.7), P(x + 0.1, s * wide, top - 2.0)]
                b.tube("bone", pts, [0.17, 0.19, 0.1], 6, b.tone(BONE, 0.1))
                continue
            pts = [P(x, 0, top), P(x, s * wide * 0.85, top - 0.7), P(x + 0.05, s * wide * 1.12, top - deep * 0.5), P(x + 0.2, s * wide * 0.85, top - deep * 0.85), P(x + 0.35, s * wide * 0.3, top - deep)]
            b.tube("bone", pts, [0.17, 0.2, 0.19, 0.15, 0.08], 6, b.tone(BONE, 0.1))
    b.tube("bone", [P(-1.6, 0, 4.1), P(3.6, 0, 4.6)], 0.24, 7, BONE)
    # Shoulder blades, pelvis, legs.
    for s in (-1, 1):
        plate_pts = [P(3.0, s * 1.95, 9.1), P(4.9, s * 1.8, 8.6), P(4.6, s * 2.1, 6.3), P(3.9, s * 2.15, 6.2)]
        two(b, "bone", plate_pts, b.tone(BONE, 0.08), (0, 0, 1))
        b.beam("bone", plate_pts[0].lerp(plate_pts[1], 0.5), plate_pts[2].lerp(plate_pts[3], 0.5), 0.2, 0.26, BONE)
        two(b, "bone", [P(-8.6, s * 0.4, 7.2), P(-6.2, s * 0.4, 8.0), P(-6.4, s * 1.9, 6.4), P(-7.8, s * 1.7, 5.8)], BONE, (0, 0, 1))
        fx = 4.2 + (0.7 if s < 0 else -0.8)
        for pts, r in (([P(4.2, s * 2.05, 6.3), P(fx - 0.4, s * 2.0, 3.6)], 0.34), ([P(fx - 0.4, s * 2.0, 3.6), P(fx + 0.1, s * 1.95, 0.7)], 0.27), ([P(-7.0, s * 1.8, 6.0), P(-6.4, s * 1.9, 3.4)], 0.36), ([P(-6.4, s * 1.9, 3.4), P(-7.2, s * 1.9, 0.6)], 0.27)):
            p, q = pts
            b.tube("bone", [p, p.lerp(q, 0.12), p.lerp(q, 0.3), p.lerp(q, 0.8), q], [r * 1.2, r * 1.3, r * 0.8, r * 0.8, r * 1.35], 8, b.tone(BONE, 0.06))
        b.tube("bone", [P(fx + 0.15, s * 1.95, 0.8), P(fx + 0.25, s * 1.95, 0.3), P(fx + 0.35, s * 1.95, -0.1)], [0.42, 0.55, 0.62], 9, BONE)
    # Skull and tusks, turned toward whoever comes.
    with frame(b, Matrix.Translation(P(7.6, -0.4, 8.4)) @ Matrix.Rotation(math.radians(-38), 4, "Z") @ Matrix.Rotation(math.radians(10), 4, "Y")):
        b.tube("bone", [(-0.9, 0, 0.2), (-0.4, 0, 0.5), (0.5, 0, 0.6), (1.2, 0, 0.1), (1.6, 0, -0.9), (1.75, 0, -1.9)], [0.75, 1.25, 1.35, 1.0, 0.72, 0.5], 10, BONE)
        b.tube("bone", [(0.1, 0, 1.3), (0.2, 0, 2.05)], [1.0, 0.45], 9, BONE)
        for s in (-1, 1):
            b.tube("soil", [(1.0, s * 0.72, 0.35), (1.25, s * 0.95, 0.3)], [0.36, 0.3], 8, DARK)
            b.tube("aether", [(1.2, s * 0.8, 0.32), (1.3, s * 0.93, 0.31)], [0.14, 0.1], 6)
            b.tube("bone", [(0.0, s * 0.8, -0.7), (0.6, s * 0.7, -1.9), (1.4, s * 0.35, -2.3)], [0.34, 0.26, 0.15], 7, BONE)
            tusk = [(1.6, s * 0.45, -1.5), (2.4, s * 0.8, -3.0), (3.8, s * 1.5, -4.0), (5.4, s * 1.9, -3.8), (6.4, s * 1.5, -2.5), (6.5, s * 0.8, -1.3)]
            b.tube("bone", tusk[:5 if s > 0 else 6], [0.34, 0.33, 0.29, 0.23, 0.14, 0.03][:5 if s > 0 else 6], 9, (1.0, 0.93, 0.78))
    b.light("aether", 8.4, cy - 2.4, 8.2, 9)
    # Staging on the front, ladders, planks, lamps.
    for x in (-3.6, -0.4, 2.8):
        for y in (3.0, 4.6):
            b.beam("timber", (x, y, -0.4), (x, y, 6.6), 0.16)
        for z in (3.0, 5.6):
            b.beam("timber", (x, 2.8, z), (x, 4.8, z), 0.12)
    for z in (3.06, 5.66):
        b.box("plank", (-4.0, 2.9, z), (3.2, 4.7, z + 0.08), (0.85, 0.7, 0.52), along=(1, 0, 0))
    for x in (-3.6, -0.4):
        b.beam("timber", (x, 3.0, 0.2), (x + 3.2, 3.0, 2.9), 0.09)
    b.rail_guard([(-3.6, 3.0, 5.74), (2.8, 3.0, 5.74)], 0.9, (0.7, 0.55, 0.4))
    b.ladder((-2.0, 2.2, 0), (-2.0, 2.9, 3.3), 0.5, (0.7, 0.55, 0.38))
    b.ladder((1.4, 2.6, 3.1), (1.4, 2.95, 5.9), 0.5, (0.7, 0.55, 0.38))
    b.lamp(-3.6, 2.8, 5.4)
    b.lamp(2.8, 2.8, 2.9)
    # Crane with a rib slung from it.
    b.girder((11.4, 6.4, -0.2), (11.4, 6.4, 7.6), 0.5, OCHRE)
    b.girder((11.4, 6.4, 7.4), (8.6, 2.6, 10.4), 0.36, OCHRE)
    b.beam("metal", (11.4, 6.4, 7.6), (12.9, 8.4, 3.0), 0.05, 0.05, IRON)
    b.box("rustplate", (10.6, 6.6, 0), (12.6, 8.8, 1.7), OCHRE)
    b.cyl("metal", 11.4, 6.4, -0.2, 0.3, 1.1, sides=12, tint=IRON)
    b.beam("metal", (8.6, 2.6, 10.3), (8.6, 2.6, 4.7), 0.04, 0.04, IRON)
    b.tube("bone", [(7.4, 2.4, 3.6), (8.0, 2.5, 4.3), (8.9, 2.6, 4.4), (9.8, 2.7, 3.8), (10.2, 2.8, 2.9)], [0.12, 0.19, 0.2, 0.16, 0.07], 7, BONE)
    for x in (7.9, 9.4):
        b.beam("linen", (x, 2.55, 4.25), (8.6, 2.6, 5.0), 0.05, 0.05, (0.7, 0.6, 0.4))
    # Boiler and its steam lances.
    with b.at(-6.2, 0.9, 1.15):
        b.tube("rustplate", [(-1.6, 0, 0), (-1.4, 0, 0), (1.3, 0, 0), (1.5, 0, 0)], [0.6, 0.8, 0.8, 0.6], 12, OCHRE)
        for x in (-0.9, 0, 0.9):
            b.tube("metal", [(x - 0.05, 0, 0), (x + 0.05, 0, 0)], 0.84, 12, BRASS)
        for s in (-1, 1):
            b.beam("timber", (-1.9, s * 0.5, -1.05), (1.8, s * 0.5, -1.05), 0.16, 0.18, (0.7, 0.5, 0.35))
            b.beam("metal", (-0.9, s * 0.5, -1.0), (-0.9, s * 0.4, -0.5), 0.12, 0.12, IRON)
            b.beam("metal", (0.9, s * 0.5, -1.0), (0.9, s * 0.4, -0.5), 0.12, 0.12, IRON)
        b.cyl("metal", -1.1, 0, 0.7, 2.6, 0.2, sides=8, tint=IRON)
        b.tube("molten", [(1.5, 0, -0.1), (1.54, 0, -0.1)], 0.35, 10)
        b.gauge(0.4, -0.82, 0.1, 0.16)
    b.light("amber", -4.2, 0.6, 1.2, 9)
    for q in ((-3.0, 3.8, 1.0), (-7.6, 3.6, 2.6)):
        b.tube("hide", [(-6.4, 1.5, 1.7), ((-6.4 + q[0]) / 2, 2.4, 0.3), q], 0.07, 6, (0.35, 0.2, 0.16))
    for x, y, s in ((3.6, 1.4, 0.55), (4.6, 1.9, 0.7), (4.2, 0.9, 0.4), (-9.6, 2.4, 0.7), (-10.6, 1.8, 0.5)):
        chunk(b, "ice", (x, y, s * 0.4), s)
    crates(b, ((6.0, 1.2, 0.8, 0), (6.9, 1.5, 0.65, 0), (6.2, 1.3, 0.55, 0.8)))
    drift(b, -12.4, 4.0, 1.8, 2.6, 1.0, 3)
    drift(b, 8.0, 12.0, 4.0, 1.8, 1.2, 4)
    return b


def sn_firedrum():
    """An oil drum burning on a stand of stones, a pennant on a wand beside it."""
    b = Build("sn_firedrum", 822)
    for k in range(6):
        a = math.tau * k / 6
        chunk(b, "rock", (0.42 * math.cos(a), 0.42 * math.sin(a), 0.04), 0.17, COLD)
    b.cyl("rustplate", 0, 0, 0.12, 1.05, 0.32, sides=12, tint=RUSTED, cap=False)
    b.cyl("rustplate", 0, 0, 0.9, 1.04, 0.29, 0.31, 12, grey(0.2), cap=False)
    for z in (0.4, 0.72):
        b.cyl("metal", 0, 0, z, z + 0.05, 0.34, sides=12, tint=IRON)
    for k in range(4):
        a = math.tau * k / 4 + 0.4
        b.box("molten", (0.31 * math.cos(a) - 0.05, 0.31 * math.sin(a) - 0.05, 0.25), (0.31 * math.cos(a) + 0.05, 0.31 * math.sin(a) + 0.05, 0.34))
    b.cyl("molten", 0, 0, 0.9, 0.96, 0.3, sides=10)
    for x, y, h in ((0.05, 0.02, 0.75), (-0.13, 0.08, 0.5), (0.12, -0.1, 0.45)):
        b.cyl("molten", x, y, 0.94, 0.94 + h, 0.13, 0.01, 6)
    b.light("amber", 0, 0, 1.6, 10)
    b.tube("timber", [(0.7, 0.2, -0.3), (0.74, 0.2, 2.9)], 0.03, 5, BAMBOO)
    two(b, "linen", [(0.73, 0.2, 2.85), (1.4, 0.3, 2.7), (1.4, 0.28, 2.5), (0.73, 0.2, 2.4)], SIGNAL, (0, 0, 1))
    return b


def sn_tents():
    """Expedition camp: two pyramid tents banked with snow, skis, a stove, stores."""
    b = Build("sn_tents", 823)
    for x, y, s, t in ((-1.4, 0.7, 1.35, (0.82, 0.50, 0.20)), (1.9, 1.0, 1.15, (0.80, 0.70, 0.50))):
        top = Vector((x, y, s * 2.0))
        for turn in range(4):
            a0, a1 = math.radians(45 + 90 * turn), math.radians(135 + 90 * turn)
            p, q = Vector((x + math.cos(a0) * s * 1.41, y + math.sin(a0) * s * 1.41, 0)), Vector((x + math.cos(a1) * s * 1.41, y + math.sin(a1) * s * 1.41, 0))
            two(b, "sack", [p, q, top], b.tone(t, 0.06), (0, 0, 1))
            b.beam("timber", p, top + (top - p) * 0.07, 0.06, tint=BAMBOO)
        b.tube("linen", [(x, y - s * 0.86, 0.45), (x, y - s * 0.62, 0.5)], [0.36, 0.3], 10, DARK)
        b.ring("linen", (x, y - s * 0.86, 0.45), (0, 1, 0.25), 0.38, 0.09, 12, mul(t, 0.8))
        drift(b, x - s * 0.7, y + s * 0.8, s * 1.0, s * 0.6, 0.5, int(x * 7) + 30, 3, 10)
    b.cyl("metal", 0.3, -1.0, 0.0, 0.5, 0.24, sides=10, tint=IRON)
    b.cyl("molten", 0.3, -1.0, 0.48, 0.52, 0.19, sides=10)
    b.cyl("metal", 0.3, -1.0, 0.52, 0.78, 0.17, sides=10, tint=BRASS)
    b.light("amber", 0.3, -1.3, 0.8, 7)
    for k, x in enumerate((-3.1, -2.95, -2.75, -2.6)):
        b.beam("timber", (x, -0.3, -0.2), (x + 0.1, -0.2, 2.0), 0.09, 0.03, OXBLOOD if k < 2 else BAMBOO)
    crates(b, ((3.2, -0.6, 0.6, 0), (2.6, -0.9, 0.5, 0), (3.2, -0.6, 0.42, 0.6)))
    drum(b, 3.6, 0.3, 0, OCHRE)
    return b


def sn_coredrill():
    """Ice core drill on a tripod, cores laid out in a tray, a small engine."""
    b = Build("sn_coredrill", 824)
    top = Vector((0, 0.3, 4.6))
    for a in (-90, 30, 150):
        b.beam("metal", (1.7 * math.cos(math.radians(a)), 0.3 + 1.7 * math.sin(math.radians(a)), -0.2), top, 0.12, 0.12, OCHRE)
    b.ring("metal", (0, 0.3, 4.4), (1, 0, 0), 0.24, 0.09, 12, IRON)
    b.cyl("metal", 0, 0.3, 0.1, 4.1, 0.09, sides=8, tint=(0.55, 0.55, 0.55))
    b.cyl("metal", 0, 0.3, 1.5, 2.0, 0.26, sides=10, tint=BRASS)
    b.beam("metal", (-0.8, 0.3, 1.75), (0.8, 0.3, 1.75), 0.06, 0.06, IRON)
    b.cyl("ice", 0, 0.3, -0.1, 0.16, 0.6, 0.45, 10)
    b.cyl("aether", 0, 0.3, 0.14, 0.18, 0.2, sides=10)
    b.light("aether", 0, -0.3, 0.7, 6)
    with b.at(2.0, -0.6, 0, 10):
        b.box("rustplate", (-0.6, -0.4, 0.15), (0.6, 0.4, 0.85), OCHRE)
        b.cyl("metal", 0.35, 0, 0.85, 1.5, 0.08, sides=7, tint=IRON)
        b.ring("metal", (-0.3, -0.45, 0.5), (0, 1, 0), 0.32, 0.08, 14, IRON)
        for y in (-0.35, 0.35):
            b.beam("timber", (-0.9, y, 0.08), (0.9, y, 0.08), 0.12, 0.14)
    b.box("plank", (-2.8, -1.4, 0.55), (-0.6, -0.6, 0.62), (0.85, 0.7, 0.5))
    for x in (-2.6, -0.8):
        b.beam("timber", (x, -1.3, 0), (x, -1.3, 0.55), 0.08)
        b.beam("timber", (x, -0.7, 0), (x, -0.7, 0.55), 0.08)
    for k in range(4):
        b.tube("ice", [(-2.6, -1.25 + 0.17 * k, 0.7), (-1.0 + 0.1 * k, -1.25 + 0.17 * k, 0.7)], 0.075, 8)
    drift(b, 1.4, 1.8, 1.1, 0.7, 0.4, 2, 3, 10)
    return b


def sn_radio():
    """The expedition's radio mast and instrument box, guyed down, a hand generator, a lamp blinking at its top."""
    b = Build("sn_radio", 825)
    lattice(b, 0, 0.4, -0.3, 8.4, 0.42, 0.12, 9, OCHRE, 0.04, 0.07)
    for a in (30, 150, 270):
        for z in (4.6, 7.8):
            b.beam("metal", (0, 0.4, z), (2.6 * math.cos(math.radians(a)), 0.4 + 2.6 * math.sin(math.radians(a)), 0), 0.02, 0.02, IRON)
    b.ring("metal", (0, 0.4, 7.6), (0, 1, 0), 0.8, 0.05, 16, BRASS)
    b.cyl("glass", 0, 0.4, 8.4, 8.7, 0.1, sides=7, tint=(1.0, 0.45, 0.3))
    b.light("amber", 0, 0.2, 8.6, 8)
    b.box("coachwork", (0.9, -0.6, 0.35), (2.1, 0.1, 1.35), (0.45, 0.5, 0.36))
    b.box("snow", (0.85, -0.65, 1.35), (2.15, 0.15, 1.46))
    for x in (1.0, 2.0):
        b.beam("timber", (x, -0.25, 0), (x, -0.25, 0.4), 0.5, 0.1)
    for x in (1.2, 1.55):
        b.gauge(x, -0.6, 1.0, 0.13)
    b.tube("metal", [(1.85, -0.6, 0.8), (1.85, -0.85, 0.85), (1.85, -0.95, 0.85)], [0.05, 0.12, 0.2], 9, BRASS)
    b.tube("hide", [(0.95, -0.2, 0.6), (0.5, 0.0, 0.1), (0.1, 0.3, 0.6)], 0.03, 5, DARK)
    crates(b, ((-1.3, -0.5, 0.6, 0),))
    return b


# ---------------------------------------------------------------- Glacier Pass: the colossus

def sn_colossus():
    """A bronze giant of an older age waist-deep in the glacier, one arm braced on the ice, the other half raised, its
    chest cracked open on a core that still burns; ropes and ladders of those who found it."""
    b = Build("sn_colossus", 831)
    cy = 9.0
    P = lambda x, y, z: Vector((x, cy + y, z))
    t = lambda k=1.0: b.tone(mul(BRONZE, k), 0.08)
    # The glacier behind and around it.
    ice_lump(b, [(-15.0, 9.0), (-10.0, 7.0), (-6.0, 9.4), (-5.0, 16.0), (-14.5, 16.0)], -0.5, 13.5, 11, 0.74)
    ice_lump(b, [(-6.5, 11.6), (0.0, 12.2), (6.5, 11.4), (7.5, 16.0), (-7.0, 16.0)], -0.5, 11.0, 12, 0.85)
    ice_lump(b, [(6.0, 10.0), (10.5, 6.6), (15.0, 8.6), (15.0, 16.0), (6.5, 16.0)], -0.5, 15.0, 13, 0.7)
    ice_lump(b, [(-5.6, 5.4), (-2.0, 4.2), (2.4, 4.4), (5.6, 5.8), (6.4, 12.0), (-6.4, 12.0)], -0.5, 2.7, 14, 0.9)
    ice_lump(b, [(-11.4, 3.2), (-8.0, 2.0), (-5.0, 4.0), (-6.2, 8.4), (-11.0, 8.4)], -0.5, 2.0, 15, 0.86)
    # Torso: banded bronze, the breastplate split over the core.
    prof = [(2.6, 1.8), (2.9, 3.0), (3.5, 4.8), (4.1, 6.6), (4.2, 8.0), (3.3, 9.0), (1.5, 9.7)]
    n = 14
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            mid = (a0 + a1) / 2
            q = [P(r0 * math.cos(a0), 0.62 * r0 * math.sin(a0), z0), P(r0 * math.cos(a1), 0.62 * r0 * math.sin(a1), z0), P(r1 * math.cos(a1), 0.62 * r1 * math.sin(a1), z1), P(r1 * math.cos(a0), 0.62 * r1 * math.sin(a0), z1)]
            if math.sin(mid) < -0.88 and 4.5 < z0 < 7.0:
                continue                         # the split
            b.face("metal", q, t())
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            if not (math.sin((a0 + a1) / 2) < -0.88 and 4.5 < z0 < 9.0):
                b.beam("metal", P(r0 * 1.01 * math.cos(a0), 0.63 * r0 * math.sin(a0), z0), P(r0 * 1.01 * math.cos(a1), 0.63 * r0 * math.sin(a1), z0), 0.2, 0.26, VERDIGRIS)
    b.tube("aether", [P(0, -1.2, 5.4), P(0, -1.5, 6.4), P(0, -1.2, 7.4)], [0.5, 1.0, 0.5], 10)
    b.box("rust", (-1.6, cy - 1.2, 4.8), (1.6, cy - 0.9, 8.0), grey(0.25))
    for a in (0, 60, 120):
        d = Vector((math.cos(math.radians(a)), 0, math.sin(math.radians(a)))) * 1.25
        b.beam("metal", P(0, -1.75, 6.4) - d, P(0, -1.75, 6.4) + d, 0.12, 0.16, BRASS)
    b.ring("metal", P(0, -1.8, 6.4), (0, 1, 0), 1.25, 0.2, 18, BRASS)
    b.light("aether", 0, cy - 4.2, 6.4, 20)
    # Head: helm with a slit of light and a broken crest.
    with frame(b, Matrix.Translation(P(0.2, -0.7, 9.7)) @ Matrix.Rotation(math.radians(14), 4, "X") @ Matrix.Rotation(math.radians(-8), 4, "Y")):
        b.tube("metal", [(0, 0.2, -0.6), (0, 0.1, 0.4)], [1.0, 0.85], 10, mul(BRONZE, 0.6))
        b.tube("metal", [(0, 0, 0.1), (0, -0.05, 0.9), (0, 0, 1.9), (0, 0.1, 2.7), (0, 0.15, 3.0)], [1.0, 1.3, 1.32, 0.9, 0.2], 12, t(1.05))
        b.tube("metal", [(0, -0.02, 1.62), (0, -0.02, 1.95)], 1.4, 12, VERDIGRIS)
        for s in (-1, 1):
            b.box("aether", (s * 0.52 - 0.32, -1.36, 1.28), (s * 0.52 + 0.32, -1.18, 1.52), skip="Y")
            b.beam("metal", (s * 0.1, -1.4, 1.62), (s * 1.0, -1.12, 1.8), 0.2, 0.22, BRONZE)
            two(b, "metal", [(s * 0.95, -0.9, 1.2), (s * 1.35, 0.2, 1.3), (s * 1.2, 0.1, -0.1), (s * 0.75, -0.95, 0.0)], t(), (0, 0, 1))
        b.beam("metal", (0, -1.42, 1.6), (0, -1.5, 0.5), 0.2, 0.26, BRONZE)
        for k in range(6):
            h = (1.0, 1.35, 1.5, 0.6, 0.35, 0.9)[k]
            b.beam("metal", (0, -0.9 + 0.36 * k, 2.55), (0, -1.0 + 0.44 * k, 2.7 + h), 0.12, 0.34, VERDIGRIS)
    b.light("aether", 0.2, cy - 3.4, 11.0, 8)

    def limb(pts, rads, cuffs=()):
        for (p, r0), (q, r1) in zip(zip(pts, rads), list(zip(pts, rads))[1:]):
            b.tube("metal", [p, q], [r0, r1], 10, t())
        for k in cuffs:
            d = (pts[k + 1] - pts[k]).normalized()
            b.tube("metal", [pts[k] - d * 0.12, pts[k] + d * 0.3], rads[k] * 1.12, 10, VERDIGRIS)

    def hand(at, d, up, s=1.0):
        side = d.cross(up).normalized()
        b.beam("metal", at, at + d * 1.5 * s, 1.5 * s, 0.6 * s, BRONZE)
        for k in range(4):
            root = at + d * 1.5 * s + side * (k - 1.5) * 0.4 * s
            m = root + d * 0.75 * s + up * 0.12 * s
            b.tube("metal", [root, m, m + d * 0.45 * s - up * 0.45 * s], [0.19 * s, 0.17 * s, 0.11 * s], 6, t(0.9))
        r = at + d * 0.5 * s - side * 0.75 * s
        b.tube("metal", [r, r - side * 0.5 * s + d * 0.4 * s, r - side * 0.45 * s + d * 0.95 * s], [0.22 * s, 0.18 * s, 0.11 * s], 6, t(0.9))
    for s in (-1, 1):                            # shoulders
        b.tube("metal", [P(s * 3.0, 0, 8.2), P(s * 4.0, -0.1, 8.5), P(s * 5.4, -0.2, 7.7)], [1.3, 1.85, 1.2], 11, t(1.05))
        b.tube("metal", [P(s * 4.1, -0.1, 8.45), P(s * 4.4, -0.12, 8.3)], 1.95, 11, VERDIGRIS)
    limb([P(-5.0, -0.3, 7.6), P(-7.2, -1.4, 5.4), P(-7.9, -3.6, 2.8)], [1.05, 0.95, 0.75], (1,))
    b.tube("metal", [P(-7.5, -1.4, 5.0), P(-6.9, -1.4, 5.8)], 1.05, 10, BRASS)
    hand(P(-7.9, -3.6, 2.6), Vector((-0.1, -0.95, -0.25)).normalized(), Vector((0, -0.25, 0.97)).normalized(), 1.15)
    limb([P(5.0, -0.3, 7.6), P(7.0, -2.2, 6.9), P(8.0, -4.4, 9.6)], [1.05, 0.95, 0.72], (1,))
    b.tube("metal", [P(6.6, -2.2, 6.6), P(7.4, -2.2, 7.2)], 1.05, 10, BRASS)
    hand(P(8.05, -4.5, 9.8), Vector((0.1, -0.35, 0.93)).normalized(), Vector((0, -0.93, -0.35)).normalized(), 1.1)
    # Icicles off the raised arm and shoulders, snow lying on it.
    for x, y, z, h in ((6.2, -1.5, 6.2, 1.6), (6.8, -2.0, 5.9, 1.1), (7.4, -3.2, 7.2, 1.3), (-5.6, -0.6, 6.0, 1.4), (-6.3, -1.0, 5.4, 0.9), (4.6, -1.4, 6.9, 1.5), (-4.4, -1.5, 6.9, 1.2)):
        b.cyl("ice", x, cy + y, z - h, z, 0.01, 0.16, 6)
    for s in (-1, 1):
        with b.at(s * 4.2, cy - 0.1, 10.05):
            Mound(1.4, 1.2, 0.45, 5 + s).skin(b, "snow", WHITE, 3, 10, smooth=True)
    # Those who found it: ladder, stage, ropes, lamps.
    b.ladder((-1.9, 3.4, 0.0), (-1.6, 5.6, 4.9), 0.55, (0.7, 0.55, 0.38))
    b.box("plank", (-3.0, 5.0, 4.6), (2.6, 6.4, 4.7), (0.85, 0.7, 0.52), along=(1, 0, 0))
    for x in (-2.8, 2.4):
        b.beam("timber", (x, 5.1, 1.5), (x, 5.1, 4.6), 0.15)
        b.beam("timber", (x, 6.3, 1.5), (x, 6.3, 4.6), 0.15)
    b.lamp(2.4, 4.9, 4.4)
    cord(b, (3.6, 6.6, 8.8), (5.4, 2.2, 0.05), 0.3, 0.035)
    cord(b, (-3.4, 6.6, 8.8), (-4.0, 1.8, 0.05), 0.3, 0.035)
    crates(b, ((5.2, 1.4, 0.75, 0), (6.1, 1.8, 0.6, 0)))
    drift(b, 9.4, 5.0, 3.0, 1.8, 1.0, 3)
    drift(b, -12.6, 5.6, 2.0, 2.6, 1.3, 4)
    return b


def sn_stanchion():
    """Iron ice stake with an eye for the guide rope at 1.1 m and a carbide lamp."""
    b = Build("sn_stanchion", 832)
    b.tube("metal", [(0, 0, -0.4), (0, 0, 1.75)], [0.05, 0.045], 7, OCHRE)
    b.ring("metal", (0, 0, 1.1), (1, 0, 0), 0.12, 0.045, 9, IRON)
    b.beam("metal", (0, 0, 1.75), (0, -0.28, 1.85), 0.04, 0.04, IRON)
    b.cyl("glass", 0, -0.28, 1.5, 1.72, 0.09, sides=8)
    b.cyl("metal", 0, -0.28, 1.72, 1.85, 0.13, 0.03, 8, BRASS)
    b.light("amber", 0, -0.4, 1.6, 7)
    b.cyl("ice", 0, 0, -0.2, 0.18, 0.3, 0.12, 7)
    return b


def sn_hand():
    """A bronze hand the height of a man, reaching out of the ice."""
    b = Build("sn_hand", 833)
    t = lambda: b.tone(BRONZE, 0.1)
    ice_lump(b, [(-2.0, -0.9), (0.2, -1.5), (1.9, -0.6), (1.7, 1.3), (-0.4, 1.8), (-2.1, 0.9)], -0.4, 0.9, 21, 0.8)
    with frame(b, Matrix.Translation((0, 0, 0.5)) @ Matrix.Rotation(math.radians(12), 4, "X") @ Matrix.Rotation(math.radians(-14), 4, "Y")):
        b.tube("metal", [(0, 0, -0.6), (0, 0, 0.9)], [0.75, 0.62], 10, t())
        b.tube("metal", [(0, 0, 0.7), (0, 0, 1.05)], 0.78, 10, VERDIGRIS)
        b.box("metal", (-0.8, -0.32, 1.0), (0.8, 0.32, 2.5), t())
        b.ring("aether", (0, -0.34, 1.75), (0, 1, 0), 0.34, 0.07, 14)
        for k in range(4):
            x, ln = -0.6 + 0.4 * k, (0.85, 1.0, 0.95, 0.75)[k]
            pts = [(x, 0, 2.45), (x * 1.1, -0.1, 2.45 + ln), (x * 1.12, -0.5, 2.5 + ln * 1.55), (x * 1.1, -0.95, 2.5 + ln * 1.5)]
            b.tube("metal", pts, [0.21, 0.19, 0.16, 0.08], 7, t())
            for q in pts[1:3]:
                chunk(b, "metal", q, 0.22, VERDIGRIS)
        b.tube("metal", [(0.75, 0, 1.4), (1.35, -0.2, 1.95), (1.4, -0.65, 2.5)], [0.25, 0.21, 0.1], 7, t())
    b.light("aether", 0, -1.4, 2.2, 8)
    return b


def sn_gear():
    """Great bronze wheels sheared off and frozen in."""
    b = Build("sn_gear", 834)
    ice_lump(b, [(-2.4, -0.7), (0.0, -1.1), (2.6, -0.5), (2.2, 1.4), (-1.0, 1.7), (-2.6, 0.8)], -0.4, 0.8, 22, 0.82)
    with frame(b, Matrix.Translation((-0.4, 0.2, 1.3)) @ Matrix.Rotation(math.radians(76), 4, "X") @ Matrix.Rotation(math.radians(18), 4, "Z")):
        gear(b, 1.7, 0.36, 16, 6, "metal", BRONZE)
    with frame(b, Matrix.Translation((1.7, -0.5, 0.75)) @ Matrix.Rotation(math.radians(38), 4, "X") @ Matrix.Rotation(math.radians(24), 4, "Y")):
        gear(b, 0.95, 0.26, 12, 5, "metal", VERDIGRIS)
    b.tube("metal", [(-2.4, -0.6, 0.4), (0.6, 0.6, 1.7)], 0.17, 9, mul(BRONZE, 0.7))
    return b


def sn_icecut():
    """Ice cutters' pitch: a saw frame over the face, cut blocks on a sledge, tongs, a brazier."""
    b = Build("sn_icecut", 835)
    for i, (x, y, z) in enumerate(((-1.9, 0.9, 0), (-0.95, 0.9, 0), (-1.45, 0.95, 0.72), (-1.9, 1.75, 0), (-0.95, 1.75, 0))):
        with b.at(x, y, z, (i * 3) % 7 - 3):
            b.box("ice", (-0.44, -0.4, 0), (0.44, 0.4, 0.7))
            b.box("snow", (-0.42, -0.38, 0.7), (0.42, 0.38, 0.73))
    for y in (-0.9, -0.2):
        runner(b, 0.2, 2.6, y)
    b.box("plank", (0.2, -1.0, 0.4), (2.4, -0.1, 0.47), (0.85, 0.7, 0.5), along=(1, 0, 0))
    for x in (0.75, 1.7):
        b.box("ice", (x - 0.42, -0.95, 0.47), (x + 0.42, -0.15, 1.15))
    for x in (1.0, 2.8):
        b.beam("timber", (x, 1.0, -0.2), (x + (0.25 if x < 2 else -0.25), 1.5, 2.6), 0.12)
        b.beam("timber", (x, 2.0, -0.2), (x + (0.25 if x < 2 else -0.25), 1.5, 2.6), 0.12)
    b.beam("timber", (1.0, 1.5, 2.6), (2.8, 1.5, 2.6), 0.13)
    b.beam("metal", (1.9, 1.5, 2.55), (1.9, 1.5, 1.6), 0.03, 0.03, IRON)
    for s in (-1, 1):
        b.tube("metal", [(1.9, 1.5, 1.65), (1.9 + s * 0.4, 1.5, 1.3), (1.9 + s * 0.42, 1.5, 0.85)], 0.035, 5, IRON)
    b.box("ice", (1.5, 1.15, 0.45), (2.3, 1.85, 1.1))
    with b.at(-0.6, -0.9, 0.0, 20, 8):           # two-handed saw stood in the snow
        plate(b, "metal", [(-0.12, 0.0), (0.12, 0.0), (0.2, 1.5), (-0.2, 1.5)], -0.012, 0.012, (0.6, 0.6, 0.62))
        b.beam("timber", (-0.35, 0, 1.55), (0.35, 0, 1.55), 0.07)
    b.cyl("rust", -2.4, -0.7, 0.35, 0.75, 0.22, 0.34, 9)
    b.cyl("molten", -2.4, -0.7, 0.66, 0.74, 0.3, sides=9)
    for a in (0, 120, 240):
        b.beam("metal", (-2.4 + 0.35 * math.cos(math.radians(a)), -0.7 + 0.35 * math.sin(math.radians(a)), 0), (-2.4, -0.7, 0.5), 0.05, 0.05, IRON)
    b.light("amber", -2.4, -0.9, 1.1, 7)
    return b


# ---------------------------------------------------------------- Frozen Crypt

CRYPT = (0.52, 0.60, 0.70)


def king(b, tint=(0.66, 0.74, 0.86), h=2.6, crown=True):
    """A crowned (or helmed) man standing with his hands on a sword; feet at 0."""
    s = h / 2.6
    with frame(b, Matrix.Scale(s, 4)):
        for e in (-1, 1):
            b.tube("metal", [(e * 0.2, 0, 0), (e * 0.2, 0, 0.6), (e * 0.17, 0, 1.15)], [0.13, 0.15, 0.18], 7, tint)
            b.tube("metal", [(e * 0.4, 0, 1.95), (e * 0.52, -0.1, 1.5), (e * 0.1, -0.34, 1.32)], [0.15, 0.12, 0.09], 7, tint)
            b.tube("metal", [(e * 0.32, 0, 1.98), (e * 0.52, 0, 1.9)], [0.22, 0.12], 8, BRASS)
        b.tube("metal", [(0, 0, 1.05), (0, 0, 1.4), (0, 0, 1.85), (0, 0, 2.08)], [0.3, 0.27, 0.37, 0.14], 9, tint)
        b.tube("bone", [(0, -0.02, 2.08), (0, -0.03, 2.25), (0, 0, 2.48)], [0.11, 0.16, 0.12], 8, BONE)
        for e in (-1, 1):
            b.box("aether", (e * 0.06 - 0.025, -0.19, 2.24), (e * 0.06 + 0.025, -0.15, 2.28), skip="Y")
        if crown:
            b.cyl("metal", 0, 0, 2.4, 2.5, 0.17, sides=8, tint=BRASS)
        else:
            b.tube("metal", [(0, 0.02, 2.3), (0, 0.02, 2.48), (0, 0.02, 2.62)], [0.19, 0.18, 0.02], 8, tint)
            b.beam("metal", (0, -0.17, 2.4), (0, -0.19, 2.2), 0.05, 0.04, tint)
        for k in range(8 if crown else 0):
            a = math.tau * k / 8
            b.cyl("metal", 0.16 * math.cos(a), 0.16 * math.sin(a), 2.48, 2.68, 0.03, 0.005, 4, BRASS)
        b.beam("metal", (0, -0.38, 1.25), (0, -0.38, 0.02), 0.11, 0.03, (0.6, 0.66, 0.72))
        b.beam("metal", (-0.24, -0.38, 1.25), (0.24, -0.38, 1.25), 0.05, 0.05, BRASS)
        b.beam("metal", (0, -0.38, 1.25), (0, -0.38, 1.5), 0.05, 0.05, BRASS)
        two(b, "linen", [(-0.36, 0.2, 1.95), (0.36, 0.2, 1.95), (0.5, 0.34, 0.05), (-0.5, 0.34, 0.05)], (0.25, 0.12, 0.30), (0, 0, 1))


def shards(b, spots):
    """Leaning ice crystals: (x, y, radius, height, lean x, lean y)."""
    for x, y, r, h, lx, ly in spots:
        p, q = Vector((x, y, -0.2)), Vector((x + lx, y + ly, h))
        b.tube("ice", [p, p.lerp(q, 0.72), q], [r, r * 0.85, 0.02], 6)


def sn_kingtomb():
    """The king in his ice: a pointed stone niche across the end wall, the dead king standing in it behind a sheet of ice
    split down the middle, crystals burst from the floor to either side, two guards in lesser niches. 9.6 m wide, 2.9 deep."""
    b = Build("sn_kingtomb", 841)
    y1 = 2.9
    b.box("cutstone", (-4.8, 1.0, -0.2), (4.8, y1, 0.3), CRYPT)
    b.box("cutstone", (-1.9, 0.5, -0.2), (1.9, y1, 0.6), mul(CRYPT, 1.1))
    b.box("cutstone", (-4.6, 2.4, 0.3), (4.6, y1, 4.4), mul(CRYPT, 0.6))
    for x, w in ((-4.55, 0.35), (-1.75, 0.4), (1.75, 0.4), (4.55, 0.35)):
        b.box("cutstone", (x - w, 1.3, 0.3), (x + w, y1, 3.6), CRYPT)
        b.box("cutstone", (x - w - 0.1, 1.2, 3.5), (x + w + 0.1, y1, 3.8), mul(CRYPT, 1.15))
        b.box("cutstone", (x - w - 0.1, 1.2, 0.3), (x + w + 0.1, y1, 0.75), mul(CRYPT, 1.1))
    for s in (-1, 1):                            # pointed heads
        b.beam("cutstone", (s * 1.6, 1.9, 3.7), (0, 1.9, 4.75), 1.1, 0.42, CRYPT)
        for t in (-1, 1):
            b.beam("cutstone", (s * 3.15 + t * 1.2, 1.95, 3.6), (s * 3.15, 1.95, 4.35), 0.9, 0.32, CRYPT)
    with b.at(0, 1.85, 0.6):
        king(b, h=2.9)
    for s in (-1, 1):
        with b.at(s * 3.15, 2.0, 0.3):
            king(b, (0.54, 0.60, 0.70), 2.3, False)
        # Ice over the king, split.
        ice_pane = [(s * 0.22, 1.0, 0.6), (s * 1.35, 1.1, 0.6), (s * 1.35, 1.2, 2.3), (s * 0.75, 1.1, 1.75), (s * 0.35, 1.05, 1.2)]
        two(b, "ice", ice_pane, WHITE)
        two(b, "ice", [(s * 1.35, 1.2, 2.6), (s * 1.35, 1.25, 3.6), (s * 0.5, 1.25, 4.1), (s * 0.8, 1.15, 3.2)], WHITE)
        shards(b, ((s * 2.2, 0.8, 0.26, 1.9, s * 0.5, -0.3), (s * 2.7, 0.7, 0.2, 1.2, s * 0.5, -0.4), (s * 1.8, 0.4, 0.16, 0.9, s * 0.2, -0.4), (s * 4.3, 0.9, 0.3, 2.4, s * 0.1, -0.35), (s * 3.8, 0.6, 0.18, 1.0, -s * 0.3, -0.3), (s * 4.6, 1.2, 0.2, 3.1, s * 0.05, -0.1)))
        for k in range(5):
            b.cyl("ice", s * (0.5 + 0.9 * k), 1.35, 4.25 - 0.18 * k - 0.25 * (k % 3 + 1), 4.3 - 0.18 * k, 0.01, 0.1, 5)
        for x in (1.55, 2.15):
            b.cyl("linen", s * x, 0.85, 0.3, 0.3 + 0.25 * (x < 2) + 0.2, 0.06, sides=6, tint=(0.9, 0.88, 0.84))
            b.cyl("aether", s * x, 0.85, 0.5 + 0.25 * (x < 2), 0.62 + 0.25 * (x < 2), 0.035, 0.005, 5)
    b.ring("aether", (0, 1.25, 4.35), (0, 1, 0), 0.26, 0.06, 12)
    b.light("aetherflood", 0, -1.6, 2.4, 11)
    return b


def guard_niche(b, x, seed):
    """A guard dead on his feet in a pointed niche, ice over his legs."""
    with b.at(x, 0):
        b.box("cutstone", (-0.85, -0.3, -0.1), (0.85, 0.75, 0.22), CRYPT)
        for s in (-1, 1):
            b.box("cutstone", (s * 0.8 - 0.16, 0.0, 0.2), (s * 0.8 + 0.16, 0.75, 2.75), CRYPT)
            b.beam("cutstone", (s * 0.85, 0.38, 2.7), (0, 0.38, 3.25), 0.75, 0.26, mul(CRYPT, 1.1))
        b.box("cutstone", (-0.7, 0.6, 0.2), (0.7, 0.75, 2.9), mul(CRYPT, 0.5))
        with b.at(0, 0.3, 0.22):
            king(b, (0.54, 0.60, 0.70), 2.2, False)
        e = 1 if seed % 2 else -1
        two(b, "ice", [(-0.64 * e, -0.1, 0.2), (0.64 * e, -0.12, 0.2), (0.64 * e, -0.05, 0.95), (0.1 * e, -0.1, 0.7), (-0.64 * e, -0.02, 1.25)], WHITE)
        shards(b, ((-0.75 * e, -0.3, 0.14, 1.0, -0.1, -0.15), (0.6 * e, -0.4, 0.17, 0.75, 0.2, -0.15)))
        for k in range(4):
            b.cyl("ice", -0.45 + 0.3 * k, 0.05, 2.35 - 0.12 * ((k + seed) % 3), 2.8, 0.01, 0.07, 5)


def sn_guards():
    """The king's household: three guards in a row of niches, the middle one's sword fallen, candles still at his feet."""
    b = Build("sn_guards", 842)
    for k, x in enumerate((-1.95, 0, 1.95)):
        guard_niche(b, x, k)
    for x, h in ((-0.95, 0.5), (0.95, 0.36), (1.12, 0.22), (-1.1, 0.26)):
        b.cyl("bone", x, -0.45, 0, h, 0.07, sides=6, tint=(1.0, 0.96, 0.86))
        b.cyl("aether", x, -0.45, h, h + 0.12, 0.035, 0.005, 5)
    b.light("aetherflood", 0, -1.8, 1.7, 7)
    return b


def sn_icefall():
    """Frozen seep down a broken wall: stacked curtains of ice over a drowned stair of blocks, a chest caught in it."""
    b = Build("sn_icefall", 843)
    for k in range(15):
        x = -2.2 + 0.31 * k
        h = 3.7 - 0.9 * abs(math.sin(k * 1.9)) - 0.25 * abs(x)
        r = 0.2 + 0.06 * (k % 3)
        b.tube("ice", [(x, 0.45, h + 0.4), (x, 0.36, h * 0.7), (x + 0.04, 0.24, h * 0.35), (x + 0.06, 0.05, -0.1)], [r * 0.6, r, r * 0.8, r * 1.5], 7)
    shards(b, ((-2.2, -0.3, 0.2, 0.9, -0.25, -0.2), (-1.0, -0.45, 0.17, 0.6, 0.1, -0.3), (2.2, -0.25, 0.2, 1.1, 0.25, -0.2), (1.6, -0.4, 0.14, 0.7, 0.1, -0.2)))
    for x, y, s in ((-1.6, -0.55, 0.22), (1.3, -0.8, 0.27), (0.35, -1.0, 0.15)):
        chunk(b, "ice", (x, y, s * 0.4), s)
    with b.at(0.2, -0.45, 0.0, 14, 6):
        b.box("plank", (-0.5, -0.3, 0), (0.5, 0.3, 0.45), (0.8, 0.6, 0.42))
        b.box("plank", (-0.5, -0.3, 0.47), (0.5, 0.3, 0.68), (0.8, 0.6, 0.42))
        for x in (-0.42, 0, 0.42):
            b.box("metal", (x - 0.04, -0.32, 0), (x + 0.04, 0.32, 0.7), BRASS)
    b.light("aether", 0, -0.9, 1.6, 5)
    return b


def coffin(b, x, y, turn, lid, spikes):
    """A stone coffin on blocks, brim-full of ice; its lid shut, or slid off against the side."""
    with b.at(x, y, 0, turn):
        for s in (-1, 1):
            b.box("cutstone", (s * 0.8 - 0.2, -0.4, -0.1), (s * 0.8 + 0.2, 0.4, 0.25), mul(CRYPT, 0.8))
        b.box("cutstone", (-1.2, -0.5, 0.25), (1.2, 0.5, 0.95), CRYPT)
        if lid:
            b.box("cutstone", (-1.28, -0.56, 0.95), (1.28, 0.56, 1.1), mul(CRYPT, 1.15))
            b.beam("cutstone", (-0.95, 0, 1.12), (0.95, 0, 1.12), 0.3, 0.16, mul(CRYPT, 1.25))
            b.box("snow", (-1.2, -0.2, 1.08), (0.2, 0.52, 1.13))
        else:
            b.box("ice", (-1.08, -0.38, 0.9), (1.08, 0.38, 0.98))
            with frame(b, Matrix.Translation((0.25, -0.85, 0.5)) @ Matrix.Rotation(math.radians(62), 4, "X")):
                b.box("cutstone", (-1.25, -0.55, -0.07), (1.25, 0.55, 0.07), mul(CRYPT, 1.15))
                b.beam("cutstone", (-0.95, 0, -0.1), (0.95, 0, -0.1), 0.3, 0.1, mul(CRYPT, 1.25))
            shards(b, ((-0.6, 0.0, 0.17, spikes, -0.2, 0.05), (-0.25, 0.1, 0.13, spikes * 0.8, 0.1, 0.1), (0.4, -0.05, 0.15, spikes * 0.9, 0.25, 0.1)))


def sn_tombs():
    """Two coffins under a stone shelf of grave goods: one shut, one burst by the ice that grew inside it."""
    b = Build("sn_tombs", 844)
    coffin(b, -1.4, 0.3, 4, True, 0)
    coffin(b, 1.45, 0.4, -5, False, 2.1)
    b.box("cutstone", (-2.7, 0.95, -0.1), (2.7, 1.15, 2.9), mul(CRYPT, 0.7))
    b.box("cutstone", (-2.6, 0.65, 1.75), (2.6, 1.15, 1.9), CRYPT)
    for x in (-2.3, 0, 2.3):
        b.box("cutstone", (x - 0.12, 0.7, 1.4), (x + 0.12, 1.1, 1.75), CRYPT)
    for x, r, h, m, t in ((-2.1, 0.16, 0.42, "metal", BRASS), (-1.65, 0.12, 0.3, "bone", BONE), (-1.2, 0.17, 0.36, "metal", VERDIGRIS), (0.5, 0.13, 0.5, "metal", BRASS), (2.2, 0.16, 0.34, "bone", BONE)):
        b.tube(m, [(x, 0.88, 1.9), (x, 0.88, 1.9 + h * 0.5), (x, 0.88, 1.9 + h * 0.85), (x, 0.88, 1.9 + h)], [r * 0.6, r, r * 0.5, r * 0.65], 8, t)
    for x in (-0.6, -0.25):                      # skulls among them
        b.tube("bone", [(x, 0.74, 1.93), (x, 0.86, 2.0), (x, 0.99, 2.02)], [0.07, 0.12, 0.05], 7, BONE)
    for k in range(9):
        b.cyl("ice", -2.4 + 0.6 * k, 0.75, 1.75 - 0.2 - 0.12 * (k % 3), 1.78, 0.01, 0.06, 5)
    shards(b, ((-2.7, 0.1, 0.17, 1.2, -0.15, -0.2), (0.1, 0.5, 0.14, 1.0, 0.05, -0.1)))
    b.light("aether", 0.6, -0.5, 1.5, 6)
    return b


def sn_seam():
    """Two metres of cracked floor with frozen Aether light in it, running to the king. Along X."""
    b = Build("sn_seam", 845)
    r = b.rnd
    ys = [0.0] + [r.uniform(-0.13, 0.13) for _ in range(5)] + [0.0]
    ws = [0.10] + [r.uniform(0.07, 0.17) for _ in range(5)] + [0.10]
    xs = [-1.0 + k / 3 for k in range(7)]
    for k in range(6):
        for m, g, z in (("ice", 1.9, 0.012), ("aether", 0.42, 0.02)):
            b.face(m, [(xs[k], ys[k] - ws[k] * g, z), (xs[k + 1], ys[k + 1] - ws[k + 1] * g, z), (xs[k + 1], ys[k + 1] + ws[k + 1] * g, z), (xs[k], ys[k] + ws[k] * g, z)])
    for x, s, a in ((-0.55, 1, 0.5), (0.3, -1, 0.6), (0.72, 1, 0.38)):
        b.face("ice", [(x - 0.07, 0, 0.01), (x + 0.07, 0, 0.01), (x + 0.2, s * a, 0.01)][::s])
    return b


TARGETS = {f.__name__: f for f in (sn_lodge, sn_lantern, sn_sled, sn_smokehouse, sn_church, sn_wayshrine, sn_sleigh, sn_graves, sn_bell, sn_mammoth, sn_firedrum, sn_tents, sn_coredrill, sn_radio,
                                   sn_colossus, sn_stanchion, sn_hand, sn_gear, sn_icecut, sn_kingtomb, sn_guards, sn_icefall, sn_tombs, sn_seam)}
LARGE = ("sn_lodge", "sn_church", "sn_mammoth", "sn_colossus", "sn_kingtomb", "sn_radio")
PROPS = ("sn_seam",)

if __name__ == "__main__":
    export(TARGETS, lambda n: "props" if n in PROPS else "buildings" if n in LARGE else "town")
