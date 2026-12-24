"""Farmland round the towns: crop patches, fence, irrigation pipe, barn and shed. Original, code-built.

Run headless:  blender -b --factory-startup --python tools/blender/build_farm.py [-- name ...]
Crops go to doodads/farm/: 6 m squares, rows along X a metre apart, set edge to edge by tools/build_town.gd
(_farms) and only ever drawn as MultiMeshes (WorldTowns). The rest is solid: barn and shed in buildings/,
fence and pipe in town/, both 6 m long and chained along X.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from town_kit import *  # noqa: E402,F403
from prop_kit import *  # noqa: E402,F403

ROWS = [-2.5, -1.5, -0.5, 0.5, 1.5, 2.5]
HALF = 3.0


def leaf(b, p, d, length, wide, tint, rise=0.5, droop=0.35, mat="leaf"):
    """One bent blade from p, heading d: up, then over."""
    p, d = Vector(p), Vector(d)
    s = Vector((-d.y, d.x, 0)) * wide * 0.5
    m = p + d * length * 0.5 + UP * length * rise
    e = p + d * length + UP * length * (rise - droop)
    dark = tuple(v * 0.55 for v in tint)
    b.face(mat, [p - s * 0.4, p + s * 0.4, m + s, m - s], [dark, dark, tint, tint], UP)
    b.face(mat, [m - s, m + s, e], tint, UP)


def heading(b):
    a = b.rnd.uniform(0, math.tau)
    return Vector((math.cos(a), math.sin(a), 0))


def crop_wheat():
    """Ripe wheat, two lines to the row: thin straws, fat ears nodding one way."""
    b = Build("crop_wheat", 301)
    r = b.rnd
    for row in ROWS:
        for y in (row - 0.25, row + 0.25):
            x = -HALF
            while x < HALF:
                a = r.uniform(-0.9, 0.9)
                s = Vector((math.cos(a), math.sin(a), 0))
                p = Vector((x, y + r.uniform(-0.2, 0.2), -0.08))
                q = p + Vector((r.uniform(-0.04, 0.16), r.uniform(-0.08, 0.08), r.uniform(0.72, 1.0)))
                c = b.tone((1.0, 0.80, 0.40), 0.18)
                low = tuple(v * 0.4 for v in c)
                b.face("leaf", [p - s * 0.022, p + s * 0.022, q], [low, low, c], UP)
                e = q + Vector((r.uniform(0.05, 0.11), 0, r.uniform(0.08, 0.14)))
                m = q.lerp(e, 0.4)
                b.face("leaf", [q - UP * 0.03, m + s * 0.02, e, m - s * 0.02], b.tone((1.0, 0.84, 0.46), 0.12), UP)
                x += r.uniform(0.052, 0.076)
    return b


def crop_maize():
    b = Build("crop_maize", 302)
    r = b.rnd
    for y in ROWS:
        for i in range(12):
            x = -HALF + 0.25 + i * 0.5 + r.uniform(-0.08, 0.08)
            h = r.uniform(1.75, 2.25)
            green = b.tone((0.42, 0.62, 0.25), 0.18)
            at = Vector((x, y + r.uniform(-0.07, 0.07), 0))
            b.tube("leaf", [at - UP * 0.1, at + UP * h * 0.85], [0.025, 0.014], 3, tuple(v * 0.8 for v in green), cap=False)
            a = r.uniform(0, math.pi)
            for k in range(6):
                t = a + k * math.pi + r.uniform(-0.5, 0.5)
                leaf(b, at + UP * h * (0.16 + 0.12 * k), (math.cos(t), math.sin(t), 0), r.uniform(0.5, 0.75), 0.10, green, 0.42, 0.5)
            for k in range(3):
                leaf(b, at + UP * h * 0.82, heading(b), 0.22, 0.03, (0.95, 0.80, 0.45), 1.2, 0.2)
            if r.random() < 0.7:
                c = at + UP * h * 0.45
                b.tube("leaf", [c, c + heading(b) * 0.09 + UP * 0.22], [0.045, 0.015], 4, (0.80, 0.80, 0.38), cap=False)
    return b


def crop_cabbage():
    b = Build("crop_cabbage", 303)
    r = b.rnd
    for y in ROWS:
        for i in range(9):
            at = Vector((-HALF + 0.33 + i * 0.667 + r.uniform(-0.06, 0.06), y + r.uniform(-0.05, 0.05), 0.05))
            k = r.uniform(0.8, 1.15)
            c = b.tone((0.36, 0.54, 0.31) if r.random() < 0.8 else (0.42, 0.30, 0.44), 0.14)
            a0 = r.uniform(0, 1)
            for j in range(7):
                a = a0 + math.tau * j / 7
                leaf(b, at, (math.cos(a), math.sin(a), 0), 0.34 * k, 0.26 * k, c, 0.42, 0.12)
            pale = tuple(min(1.0, v * 1.2) for v in c)
            b.tube("leaf", [at, at + UP * 0.09 * k, at + UP * 0.2 * k, at + UP * 0.26 * k], [0.08 * k, 0.14 * k, 0.11 * k, 0.03 * k], 6, pale, cap=False)
    return b


def crop_sunflower():
    b = Build("crop_sunflower", 304)
    r = b.rnd
    for y in ROWS:
        for i in range(9):
            h = r.uniform(1.45, 1.95)
            at = Vector((-HALF + 0.33 + i * 0.667 + r.uniform(-0.1, 0.1), y + r.uniform(-0.1, 0.1), 0))
            green = b.tone((0.40, 0.56, 0.24), 0.15)
            b.tube("leaf", [at - UP * 0.1, at + UP * h], [0.025, 0.016], 3, green, cap=False)
            for k in range(5):
                leaf(b, at + UP * h * (0.25 + 0.13 * k), heading(b), 0.34, 0.2, green, 0.25, 0.4)
            # They all watch the same sky.
            f = Vector((r.uniform(-0.25, 0.25), -1, r.uniform(0.3, 0.7))).normalized()
            u = f.cross(UP).normalized()
            v = u.cross(f)
            c = at + UP * h + f * 0.05
            for j in range(9):
                a = math.tau * j / 9
                d = u * math.cos(a) + v * math.sin(a)
                s = (v * math.cos(a) - u * math.sin(a)) * 0.05
                b.face("leaf", [c + d * 0.07 - s, c + d * 0.07 + s, c + d * 0.2], b.tone((1.0, 0.78, 0.12), 0.1), UP)
            b.face("leaf", [c + f * 0.015 + (u * math.cos(math.tau * j / 7) + v * math.sin(math.tau * j / 7)) * 0.095 for j in range(7)], (0.28, 0.17, 0.09), UP)
    return b


def fm_fence():
    """Six metres of split-rail fence, wired below."""
    b = Build("fm_fence", 311)
    r = b.rnd
    for x in (-3.0, -1.0, 1.0):
        b.beam("timber", (x + 0.02, 0, -0.9), (x + r.uniform(-0.05, 0.05), r.uniform(-0.04, 0.04), 1.2), 0.13, 0.13, grey(0.95))
    for z, d in ((0.98, 0.09), (0.6, -0.09)):
        for x in (-3.0, -1.0, 1.0):
            b.beam("timber", (x - 0.08, d, z + r.uniform(-0.05, 0.05)), (x + 2.08, d, z + r.uniform(-0.05, 0.05)), 0.055, 0.11, grey(1.05))
    b.tube("metal", [(-3, 0.07, 0.3), (3, 0.07, 0.3)], 0.008, 3, IRON, cap=False)
    return b


def fm_pipe():
    """Six metres of irrigation pipe on trestles, a brass sprinkler in the middle."""
    b = Build("fm_pipe", 312)
    z = 0.62
    b.tube("metal", [(-3, 0, z), (3, 0, z)], 0.075, 8, COPPER, cap=False)
    for x in (-2.95, 0.0, 2.95):
        b.tube("metal", [(x - 0.05, 0, z), (x + 0.05, 0, z)], 0.115, 8, IRON)
    for x in (-1.5, 1.5):
        for s in (-1, 1):
            b.beam("timber", (x, s * 0.3, -0.6), (x, -s * 0.05, z + 0.12), 0.07)
        b.beam("timber", (x, -0.2, 0.28), (x, 0.2, 0.28), 0.05)
    b.tube("metal", [(0, 0, z), (0, 0, 1.45)], 0.03, 6, BRASS)
    b.beam("metal", (-0.28, 0, 1.45), (0.28, 0, 1.45), 0.035, 0.035, BRASS)
    valve(b, 0.0, -0.22, z, 0.13, RED)
    return b


def fm_barn():
    """Timber barn on a brick foot: great doors, hayloft hoist, tin roof, iron vent."""
    b = Build("fm_barn", 321)
    hx, hy, eave, ridge = 6.5, 4.5, 4.4, 7.6
    red = (1.0, 0.62, 0.52)
    b.box("brick", (-hx, -hy, FOOT), (hx, hy, 0.7), skip="z")
    b.box("cutstone", (-hx - 0.06, -hy - 0.06, 0.7), (hx + 0.06, hy + 0.06, 0.82), skip="z")
    b.box("plank", (-hx, -hy, 0.8), (hx, hy, eave), red, along=(0, 0, 1), skip="zZ")
    ends(b, "plank", -hx, hx, -hy, hy, eave, ridge, red)
    saddle(b, "corrugated", -hx, hx, -hy, hy, eave, ridge, ox=0.6, oy=0.55, tint=(0.85, 0.72, 0.64))
    for x in (-hx, hx):
        for y in (-hy, hy):
            b.box("timber", (x - 0.14, y - 0.14, 0.8), (x + 0.14, y + 0.14, eave), grey(1.1), skip="zZ")
    # Doors on the long front, a braced pair on an iron track.
    y = -hy
    for s in (-1, 1):
        lo, hi = (min(0, s * 1.9) + 0.02, max(0, s * 1.9) - 0.02)
        b.box("plank", (lo, y - 0.14, 0.0), (hi, y - 0.04, 3.5), (0.9, 0.86, 0.78), along=(0, 0, 1))
        for z in (0.25, 1.75, 3.25):
            b.box("timber", (lo, y - 0.2, z - 0.1), (hi, y - 0.13, z + 0.1), grey(1.2))
        b.beam("timber", (lo + 0.1, y - 0.17, 0.3 if s > 0 else 1.7), (hi - 0.1, y - 0.17, 1.7 if s > 0 else 0.3), 0.06, 0.16, grey(1.2))
        b.beam("timber", (lo + 0.1, y - 0.17, 1.8 if s > 0 else 3.2), (hi - 0.1, y - 0.17, 3.2 if s > 0 else 1.8), 0.06, 0.16, grey(1.2))
        b.box("metal", (s * 0.25 - 0.03, y - 0.24, 1.2), (s * 0.25 + 0.03, y - 0.19, 1.7), IRON)
    b.beam("metal", (-3.9, y - 0.12, 3.62), (3.9, y - 0.12, 3.62), 0.08, 0.14, IRON)
    b.box("cutstone", (-2.1, y - 1.2, FOOT), (2.1, y, 0.02))
    # Hayloft in the east gable, bales in it, a hoist over it.
    b.box("timber", (hx - 0.02, -0.95, 4.35), (hx + 0.1, 0.95, 6.0), grey(0.9))
    b.box("plank", (hx + 0.06, -0.8, 4.5), (hx + 0.12, 0.8, 5.85), grey(0.12))
    for q in (-0.4, 0.4):
        b.box("hay", (hx + 0.02, q - 0.37, 4.5), (hx + 0.32, q + 0.37, 5.05))
    b.beam("timber", (hx - 0.4, 0, 6.5), (hx + 1.6, 0, 6.5), 0.18, 0.2, grey(1.1))
    b.ring("metal", (hx + 1.4, 0, 6.2), (0, 1, 0), 0.16, 0.05, 10, IRON)
    b.tube("timber", [(hx + 1.4, 0, 6.05), (hx + 1.4, 0, 3.4)], 0.02, 4, (0.9, 0.8, 0.6))
    # Side windows, ridge vent, lamp over the doors.
    for x in (-4.8, 4.8):
        b.box("timber", (x - 0.62, y - 0.1, 1.5), (x + 0.62, y + 0.02, 2.7), grey(1.15))
        b.face("glass", [(x - 0.48, y - 0.12, 1.62), (x + 0.48, y - 0.12, 1.62), (x + 0.48, y - 0.12, 2.58), (x - 0.48, y - 0.12, 2.58)])
        b.box("timber", (x - 0.03, y - 0.15, 1.62), (x + 0.03, y - 0.11, 2.58), grey(1.1))
    for x in (-3.0, 3.0):
        b.cyl("metal", x, 0, ridge - 0.1, ridge + 0.7, 0.32, None, 10, IRON)
        b.cyl("metal", x, 0, ridge + 0.7, ridge + 1.15, 0.52, 0.06, 10, COPPER)
    with b.at(0, y - 0.05, 0):
        b.bracket_lamp(0, 0, 4.1)
    return b


def fm_shed():
    """Garden shed: planks, one door, a lean tin roof."""
    b = Build("fm_shed", 322)
    w, d = 1.7, 1.25
    c = (0.80, 0.95, 0.85)
    b.box("stone", (-w - 0.08, -d - 0.08, FOOT), (w + 0.08, d + 0.08, 0.12))
    b.box("plank", (-w, -d, 0.12), (w, d, 2.05), c, along=(0, 0, 1), skip="zZ")
    for x, s in ((-w, -1), (w, 1)):
        p = [(x, -d, 2.05), (x, d, 2.05), (x, -d, 2.6)]
        b.face("plank", p if s > 0 else p[::-1], c)
    b.face("plank", [(-w, -d, 2.05), (w, -d, 2.05), (w, -d, 2.6), (-w, -d, 2.6)], c, UP)
    top = [(-w - 0.25, -d - 0.35, 2.76), (w + 0.25, -d - 0.35, 2.76), (w + 0.25, d + 0.3, 2.04), (-w - 0.25, d + 0.3, 2.04)]
    b.face("corrugated", top, (0.8, 0.7, 0.64), (0, 1, -0.28))
    b.face("plank", [(x, y, z - 0.07) for x, y, z in top[::-1]], grey(0.5))
    for i in range(4):
        p, q = Vector(top[i]), Vector(top[(i + 1) % 4])
        b.face("metal", [p - UP * 0.07, q - UP * 0.07, q, p], IRON)
    b.box("timber", (-0.95, -d - 0.07, 0.12), (0.05, -d, 2.0), (0.9, 0.8, 0.7))
    b.box("plank", (-0.87, -d - 0.1, 0.16), (-0.03, -d - 0.05, 1.92), (0.62, 0.72, 0.68), along=(0, 0, 1))
    b.box("metal", (-0.17, -d - 0.15, 0.95), (-0.12, -d - 0.09, 1.15), BRASS)
    b.box("timber", (0.45, -d - 0.07, 1.1), (1.25, -d, 1.75), (0.9, 0.8, 0.7))
    b.face("glass", [(0.52, -d - 0.09, 1.17), (1.18, -d - 0.09, 1.17), (1.18, -d - 0.09, 1.68), (0.52, -d - 0.09, 1.68)])
    b.beam("timber", (1.45, -d - 0.35, 0.0), (1.38, -d - 0.02, 1.5), 0.035)
    b.box("metal", (1.36, -d - 0.4, 0.0), (1.56, -d - 0.32, 0.28), STEEL)
    return b


CROPS = [crop_wheat, crop_maize, crop_cabbage, crop_sunflower]
TARGETS = {f.__name__: f for f in CROPS + [fm_fence, fm_pipe, fm_barn, fm_shed]}

if __name__ == "__main__":
    export(TARGETS, lambda name: "farm" if name.startswith("crop") else "town" if name in ("fm_fence", "fm_pipe") else "buildings")
