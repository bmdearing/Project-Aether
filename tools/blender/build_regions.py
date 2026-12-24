"""Town buildings for the seven regional styles beside Trevinstir's brick: what a town needs besides its houses.

Run headless:  blender -b --factory-startup --python tools/blender/build_regions.py -- [name or style ...]
Writes assets/models/doodads/buildings/<style>_<role>.glb, and <style>_lamp.glb to doodads/town/.
Styles: clay, gothic, norse, desert, stepped, island, hellenic. Roles in each:
  home_1, home_2   smaller dwellings beside house_<style>, _b and _c
  shop, inn, forge, hall, store   trade, beds, metalwork, government, goods
  well             middle of a square
  lamp             street light
Fronts face -Y. home_1 and shop of clay, gothic, desert and hellenic have blank sides and can stand wall to wall.
Parts are in region_kit.py. After building, run tools/measure_town_kits.gd (footprints for whoever lays out a town).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from region_kit import *  # noqa: E402,F403

ROSE = (0.93, 0.62, 0.50)
HONEY = (0.96, 0.72, 0.42)


# ================================================================ clay: whitewash, red tile, arches, water

TRIM = (0.95, 0.8, 0.7)
CLAY = Style("stucco", LIME, "arch", {"trim": "claytile", "trim_tint": TRIM}, 1.15, 0.9, 0.7, "archdoor",
             {"trim": "claytile", "trim_tint": TRIM, "tint": (0.75, 0.52, 0.36)}, 1.8, 2.95, "rock", WHITE, 0.14, 0.35)


def dado(b, x0, x1, y, z, tint=(0.62, 0.25, 0.16), gaps=()):
    xs = [x0] + [v for g in gaps for v in g] + [x1]
    for a, c in zip(xs[::2], xs[1::2]):
        b.box("stucco", (a, y - 0.05, z), (c, y, z + 0.6), tint, skip="Y")


def beam_ends(b, x0, x1, y, z, step=0.9, out=0.45):
    n = max(2, round((x1 - x0) / step))
    for i in range(n):
        x = x0 + (i + 0.5) * (x1 - x0) / n
        b.beam("timber", (x, y + 0.1, z), (x, y - out, z), 0.15, 0.17)


def clay_home_1():
    """Terrace house: ochre walls, a timber balcony on two windows, pots on the sill."""
    b = Build("", 101)
    x, y = 3.25, 4.0
    e = mass(b, CLAY, -x, -y, x, y, 0.35, (3.2, 2.9), ("w D", "d d"), ".", "w", tint=HONEY)
    gabled(b, "claytile", -x, -y, x, y, e, e + 2.2, "stucco", HONEY, street=False, ox=0.0, oy=0.5)
    dado(b, -x, 0.6, -y, 0.35)
    beam_ends(b, -x + 0.2, x - 0.2, -y, e - 0.3)
    balcony(b, -x + 0.4, x - 0.4, -y, 3.55, 1.0)
    for k in (-2.3, -0.9, 2.2):
        lathe(b, "claytile", k, -y - 0.7, [(0.12, 3.55), (0.2, 3.85), (0.17, 3.9)], 8)
        tuft(b, k, -y - 0.7, 3.85, 8, 0.45, (0.34, 0.5, 0.24))
    steps(b, 1.62, -y - 0.1, 0.35, 2.2, 2, "claytile", grey(0.9), 0.17)
    b.bracket_lamp(0.3, -y, 3.0, 0.5)
    chimney(b, -2.4, 1.2, e, e + 2.6, 1, HONEY, True, "stucco", 0.35)
    riser(b, x - 0.2, -y - 0.12, 0.1, e - 0.5, 0.07)
    return b


def clay_home_2():
    """Farmer's house: one floor with a two-floor corner, a walled court and its gate."""
    b = Build("", 102)
    e = mass(b, CLAY, -5.0, -1.2, 5.0, 3.8, 0.35, (3.2,), "w D w", "w", "w", tint=ROSE)
    hipped(b, "claytile", -5.0, -1.2, 5.0, 3.8, e, e + 1.7, 0.5, trim="claytile", trim_tint=grey(0.85))
    t = mass(b, CLAY, 1.8, -4.2, 5.2, 0.2, 0.35, (3.2, 2.8), ("w", "w"), "w", ".", left=(".", "w"), tint=ROSE)
    hipped(b, "claytile", 1.8, -4.2, 5.2, 0.2, t, t + 1.5, 0.45, trim="claytile", trim_tint=grey(0.85))
    beam_ends(b, 1.9, 5.1, -4.2, t - 0.3, 0.7)
    # Court wall with a tiled coping, a round gate, a cistern inside.
    b.box("claytile", (-5.0, -4.1, FOOT), (1.8, -1.2, 0.2), grey(0.75), skip="z")
    b.box("stucco", (-5.0, -4.2, FOOT), (-4.7, -1.2, 2.1), ROSE, skip="z")
    screen(b, "stucco", ROSE, -3.0, -0.6, -4.2, 0.0, 3.0, 1, 0.4, 0.4, 0.35, trim="claytile", trim_tint=TRIM)
    for a, c in ((-5.0, -3.0), (-0.6, 1.8)):
        b.box("stucco", (a, -4.2, FOOT), (c, -3.88, 2.1), ROSE, skip="z")
        b.box("claytile", (a - 0.08, -4.32, 2.1), (c, -3.76, 2.25), grey(0.9))
    b.box("claytile", (-3.1, -4.32, 3.0), (-0.5, -3.73, 3.16), grey(0.9))
    tank(b, -4.1, -2.1, 0.2, 2.6, 0.55, "metal", COPPER, COPPER)
    b.tube("metal", [(-4.1, -2.1, 2.8), (-4.1, -2.1, 3.3), (-4.1, -1.15, 3.3)], 0.06, 7, COPPER)
    jars(b, ((0.9, -1.9), (0.4, -2.3), (-0.3, -4.7)), 0.2)
    b.bracket_lamp(1.0, -1.2, 2.9, 0.45)
    stack(b, -3.2, 1.4, e + 0.6, e + 2.8, 0.22)
    return b


def clay_shop():
    """Shop under an awning, living rooms over it behind a tiled canopy."""
    b = Build("", 103)
    x, y = 3.75, 4.25
    e = mass(b, CLAY, -x, -y, x, y, 0.35, (3.5, 3.0), ("S D", "w w w"), ".", "w", tint=(1.0, 0.92, 0.76))
    gabled(b, "claytile", -x, -y, x, y, e, e + 2.4, "stucco", (1.0, 0.92, 0.76), street=False, ox=0.0, oy=0.55)
    awning(-x + 0.25, 0.1, -y, 3.55, (0.30, 0.46, 0.36), 6, 1.5)(b)
    sign(b, 3.4, -y, 4.2, "vial", (0.28, 0.42, 0.34))
    dado(b, -x, 0.7, -y, 0.35, (0.24, 0.42, 0.40))
    beam_ends(b, -x + 0.2, x - 0.2, -y, e - 0.3)
    steps(b, 1.87, -y - 0.1, 0.35, 2.2, 2, "claytile", grey(0.9), 0.17)
    b.box("cutstone", (-x, -y - 0.08, 3.75), (x, -y, 3.95), (0.95, 0.85, 0.72), skip="Y")
    tank(b, 2.2, 1.8, e + 0.5, e + 2.9, 0.7, "metal", COPPER, COPPER)
    crate(b, -3.0, -y - 0.6, 0.34, 8)
    crate(b, -2.2, -y - 0.6, 0.3, -12)
    return b


def clay_inn():
    """Posada: an arcade under a long gallery, two hipped wings, a palm court gate, a copper still for a sign."""
    b = Build("", 104)
    e = mass(b, CLAY, -4.0, -2.4, 4.0, 5.0, 0.35, (3.6, 3.1), ("w D w", "d w d"), ".", "w", foot=True)
    gabled(b, "claytile", -4.0, -4.9, 4.0, 5.0, e, e + 2.6, "stucco", LIME, street=False, ox=0.0, oy=0.4)
    for s in (-1, 1):
        x0, x1 = (-8.2, -4.0) if s < 0 else (4.0, 8.2)
        t = mass(b, CLAY, x0, -5.0, x1, 5.0, 0.35, (3.6, 3.1, 0.9), ("w w", "w w", "."), ("w", "w", "."), ("w", "w", "."))
        hipped(b, "claytile", x0, -5.0, x1, 5.0, t, t + 2.1, 0.55, trim="claytile", trim_tint=grey(0.85))
        dado(b, x0, x1, -5.0, 0.35)
        beam_ends(b, x0 + 0.1, x1 - 0.1, -5.0, t - 0.35)
        b.bracket_lamp(s * 6.1, -5.0, 3.5, 0.6)
    b.box("claytile", (-4.0, -5.0, FOOT), (4.0, -2.4, 0.35), grey(0.85), skip="z")
    screen(b, "stucco", LIME, -4.0, 4.0, -5.0, 0.35, 3.95, 3, 0.6, 0.5, 0.45, trim="claytile", trim_tint=TRIM)
    b.box("plank", (-4.0, -5.0, 3.85), (4.0, -2.4, 3.97), along=(0, 1, 0))
    b.rail_guard([(-4.0, -4.85, 3.97), (4.0, -4.85, 3.97)], 0.95)
    for x in (-3.8, -1.3, 1.3, 3.8):
        post(b, x, -4.8, 3.97, e + 0.05, 0.12)
    b.beam("timber", (-4.0, -4.8, e), (4.0, -4.8, e), 0.2, 0.24)
    b.lamp(0, -3.7, 3.8)
    steps(b, 0, -5.05, 0.35, 7.0, 2, "claytile", grey(0.9), 0.17)
    # The still over the middle arch.
    b.beam("metal", (0, -5.0, 6.2), (0, -6.3, 6.2), 0.08, 0.08, IRON)
    lathe(b, "metal", 0, -6.0, [(0.3, 4.9), (0.5, 5.1), (0.5, 5.4), (0.2, 5.75), (0.12, 6.0), (0.05, 6.2)], 12, COPPER)
    b.tube("metal", [(0.12, -6.0, 5.95), (0.6, -6.0, 5.9), (0.75, -6.0, 5.2)], 0.05, 7, COPPER)
    for x in (-7.6, 7.6):
        chimney(b, x * 0.93, 2.6, e + 1.4, e + 4.0, 2, LIME, True, "stucco", 0.4)
    drum(b, -3.2, -5.6, 0.0, (0.5, 0.36, 0.26), "timber")
    drum(b, 3.2, -5.6, 0.0, (0.5, 0.36, 0.26), "timber")
    return b


def clay_forge():
    """Open arches round a fire; the hood swells into a great white cone."""
    b = Build("", 105)
    x, y, e = 5.5, 4.2, 3.9
    b.box("rock", (-x - 0.1, -y - 0.1, FOOT), (x + 0.1, y + 0.1, 0.22), grey(0.8), skip="z")
    shell(b, "stucco", LIME, -x, -y, 1.6, y, 0.22, e, "xY")
    screen(b, "stucco", LIME, -x, 1.6, -y, 0.22, e, 2, 0.6, 0.5, 0.45, trim="claytile", trim_tint=TRIM)
    mass(b, CLAY, 1.6, -y, x, y, 0.22, (e - 0.22,), "D", "w", "w", left=".", foot=False)
    hipped(b, "claytile", -x, -y, x, y, e, e + 1.9, 0.5, trim="claytile", trim_tint=grey(0.85))
    hearth(b, -3.4, 2.2, 0.22, "rock")
    lathe(b, "stucco", -3.4, 2.3, [(1.7, 2.3), (1.6, 3.4), (1.25, 5.0), (0.75, 7.2), (0.62, 8.6), (0.8, 8.7), (0.8, 9.0)], 14, LIME)
    for z in (5.6, 7.4):
        b.cyl("metal", -3.4, 2.3, z, z + 0.14, 1.12 - (z - 5.6) * 0.17, sides=14, tint=IRON)
    anvil(b, -1.4, 0.0, 0.22)
    trough(b, 0.6, 2.8, 0.22)
    cog(b, -1.95, -y - 0.06, 3.35, 0.45, COPPER, 14, 5, 0.12)
    sign(b, 4.9, -y, 3.1, "anvil", BLACK)
    b.bracket_lamp(2.2, -y, 3.1, 0.45)
    boiler(-x, 0.4, 0.0, (0.80, 0.55, 0.42), 5.5)(b)
    return b


def clay_hall():
    """Town hall like a mission: a bell gable over the door, arcades both sides, a clock and a copper cupola."""
    b = Build("", 106)
    S, g = CLAY, 0.8
    e = mass(b, S, -4.6, -6.0, 4.6, 7.0, g, (8.2,), ".", ".", ".", tint=LIME)
    gabled(b, "claytile", -4.6, -6.0, 4.6, 7.0, e, e + 3.0, "stucco", LIME, ox=0.0)
    # Street front, set a little forward, with its curved gable and three bells.
    with b.at(-4.6, -6.35):
        o = [("archdoor", (3.2, 6.0, g, 5.0), {**S.do, "tint": (0.45, 0.24, 0.16)}), ("arch", (1.0, 2.1, 5.6, 7.8), {**S.wo, "rows": 4}), ("arch", (7.1, 8.2, 5.6, 7.8), {**S.wo, "rows": 4})]
        painted(b, "stucco", 9.2, g, e, [h[1] for h in o], LIME)
        for h in o:
            fill(b, "stucco", LIME, *h)
    for s in (-1, 1):
        f = [(s * 4.6, -6.35, FOOT), (s * 4.6, -6.0, FOOT), (s * 4.6, -6.0, e), (s * 4.6, -6.35, e)]
        b.face("stucco", f if s > 0 else f[::-1], LIME)
        b.box("cutstone", (s * 4.3 - 0.35, -6.55, 0), (s * 4.3 + 0.35, -6.2, e + 0.1), (0.98, 0.86, 0.72), skip="z")
    b.box("rock", (-4.75, -6.5, FOOT), (4.75, -6.0, g), skip="z")
    curved(b, "stucco", LIME, 4.6, -6.35, e, e + 5.4, 0.6)
    for x, z in ((-1.35, e + 1.0), (1.35, e + 1.0), (0, e + 2.75)):
        b.face("metal", [(x - 0.55, -6.4, z), (x + 0.55, -6.4, z), (x + 0.55, -6.4, z + 1.1), (x + 0.3, -6.4, z + 1.5), (x - 0.3, -6.4, z + 1.5), (x - 0.55, -6.4, z + 1.1)], grey(0.06))
        lathe(b, "metal", x, -6.62, [(0.42, z + 0.2), (0.32, z + 0.4), (0.26, z + 0.85), (0.08, z + 1.0)], 12, BRONZE)
        b.beam("timber", (x - 0.7, -6.62, z + 1.1), (x + 0.7, -6.62, z + 1.1), 0.14, 0.14)
    disc(b, "glass", 0, -6.42, 6.9, 0.95)
    cog(b, 0, -6.46, 6.9, 1.2, BRASS, 20, 6, 0.1)
    b.beam("metal", (0, -6.56, 6.8), (0, -6.56, 7.65), 0.03, 0.09, IRON)
    b.beam("metal", (-0.05, -6.56, 6.9), (0.55, -6.56, 7.15), 0.03, 0.1, IRON)
    steps(b, 0, -6.5, g, 5.0, 4, "claytile", grey(0.9), 0.2)
    # Arcaded aisles.
    for s in (-1, 1):
        x0, x1 = (-8.4, -4.6) if s < 0 else (4.6, 8.4)
        b.box("claytile", (x0, -5.0, FOOT), (x1, 6.6, g - 0.1), grey(0.8), skip="z")
        screen(b, "stucco", LIME, x0, x1, -5.0, g - 0.1, 4.4, 1, 0.6, 0.55, 0.4, trim="claytile", trim_tint=TRIM)
        # Along the outer side: turned so its street face looks out.
        screen(b, "stucco", LIME, 0, 11.6, 0, g - 0.1, 4.4, 4, 0.6, 0.55, 0.4, trim="claytile", trim_tint=TRIM, turn=90 * s, at=(s * 8.4, -5.0 if s > 0 else 6.6))
        q = ((8.75, -5.4, 4.3), (8.75, 6.9, 4.3)), ((4.6, -5.4, 5.7), (4.6, 6.9, 5.7))
        lo, hi = [[(s * p[0], p[1], p[2]) for p in (pair if s > 0 else pair[::-1])] for pair in q]
        b.slope("claytile", lo, hi, 0.1)
        for yy in (-2.5, 1.0, 4.5):
            with b.at(s * 4.6, yy, 0, 90 * s):
                b.box("glass", (-0.45, -0.04, 6.2), (0.45, 0.0, 7.7), skip="Y")
                b.box("claytile", (-0.6, -0.12, 6.05), (0.6, 0.0, 6.2), TRIM)
                b.box("claytile", (-0.6, -0.12, 7.7), (0.6, 0.0, 7.85), TRIM)
        b.lamp(s * 6.5, -3.4, 4.2)
    # Cupola on the ridge.
    lathe(b, "stucco", 0, 2.0, [(1.9, e + 1.0), (1.9, e + 4.1)], 8, LIME)
    b.cyl("cutstone", 0, 2.0, e + 4.0, e + 4.25, 2.1, sides=8, tint=(0.98, 0.86, 0.72))
    dome(b, 0, 2.0, e + 4.2, 1.8, tint=VERDIGRIS, sides=16, ribs=8)
    return b


def clay_store():
    """Bodega: long, low and buttressed, with cart doors and copper ventilators along the ridge."""
    b = Build("", 107)
    x, y = 7.0, 4.6
    e = mass(b, CLAY, -x, -y, x, y, 0.35, (4.4,), "v G v G v", "v", "v")
    hipped(b, "claytile", -x, -y, x, y, e, e + 2.3, 0.6, trim="claytile", trim_tint=grey(0.85))
    for k in (-x, -4.2, 0.0, 4.2, x):
        for s in (-1, 1):
            with b.at(k, s * y, 0, 90 if s < 0 else -90):      # x now runs in from the street
                plate(b, "stucco", [(-1.0, FOOT), (0.0, FOOT), (0.0, 3.3), (-0.8, 0.3)], -0.4, 0.4, LIME)
                b.beam("claytile", (-0.86, 0, 0.32), (0.0, 0, 3.4), 0.92, 0.1, grey(0.9))
    for k in (-2.0, 0.0, 2.0):
        b.cyl("metal", k, 0, e + 1.9, e + 3.2, 0.3, sides=10, tint=COPPER)
        b.cyl("metal", k, 0, e + 3.15, e + 3.7, 0.62, 0.05, 10, VERDIGRIS)
    for k in (-2.8, 2.8):
        b.bracket_lamp(k - 1.75 if k > 0 else k + 1.75, -y, 3.9, 0.5)
    for i in range(3):
        drum(b, -0.7 + i * 0.7, -y - 0.6, 0.0, (0.5, 0.36, 0.26), "timber")
    return b


def clay_well():
    """Tiled fountain: an eight-sided basin, a painted column, two bowls."""
    b = Build("", 108)
    b.cyl("claytile", 0, 0, FOOT, 0.16, 5.0, sides=8, tint=grey(0.85))
    b.cyl("cutstone", 0, 0, FOOT, 0.32, 4.4, sides=8, tint=(0.98, 0.88, 0.74))
    hoop(b, "stucco", 3.4, 0.3, 1.0, 0.4, 8, (0.22, 0.45, 0.62))
    hoop(b, "claytile", 3.4, 1.0, 1.16, 0.7, 8, grey(0.95))
    pool(b, 3.25, 0.85, 8)
    lathe(b, "stucco", 0, 0, [(0.9, 0.3), (0.7, 1.1), (0.45, 1.3), (0.4, 2.4), (0.6, 2.6)], 8, LIME)
    for r, z in ((1.6, 2.5), (0.85, 4.1)):
        lathe(b, "claytile", 0, 0, [(r * 0.3, z), (r * 0.8, z + 0.2), (r, z + 0.5), (r * 0.94, z + 0.52)], 16, TRIM)
        b.face("water", [(r * 0.94 * math.cos(math.tau * i / 16), r * 0.94 * math.sin(math.tau * i / 16), z + 0.48) for i in range(16)], (0.0, 1.0, 1.0))
    lathe(b, "stucco", 0, 0, [(0.35, 2.9), (0.25, 4.0), (0.3, 4.2)], 8, LIME)
    lathe(b, "metal", 0, 0, [(0.2, 4.5), (0.3, 4.9), (0.1, 5.4), (0.02, 6.0)], 10, COPPER)
    for i in range(4):
        with b.at(0, 0, 0, i * 90 + 22.5):
            b.tube("metal", [(0.3, 0, 1.9), (0.8, 0, 2.0), (1.05, 0, 1.85)], 0.08, 8, COPPER)
            b.tube("water", [(1.05, 0, 1.8), (1.25, 0, 1.5), (1.35, 0, 0.86)], 0.05, 6, (1.0, 1.0, 1.0))
            jars(b, ((4.05, 0),), 0.32)
            tuft(b, 4.05, 0, 1.15, 9, 0.7, (0.34, 0.5, 0.24))
    b.light("amber", 0, 0, 3.6, 10)
    return b


def clay_lamp():
    b = Build("", 109)
    b.box("stucco", (-0.3, -0.3, -0.4), (0.3, 0.3, 0.8), LIME)
    b.box("claytile", (-0.38, -0.38, 0.8), (0.38, 0.38, 0.92), grey(0.95))
    b.tube("metal", [(0, 0, 0.9), (0, 0, 3.3), (0, -0.25, 3.75), (0, -0.7, 3.85), (0, -0.95, 3.6)], 0.05, 8, IRON)
    b.ring("metal", (0, -0.28, 3.3), (1, 0, 0), 0.26, 0.04, 12, IRON)
    b.lamp(0, -0.95, 3.65, "glass", 0.1, 0.2)
    lamp_post(b, 3.2, y=-0.95)
    return b


# ================================================================ gothic: black stone, steel ribs, violet glass

STEELY = {"trim": "cutstone", "trim_tint": (0.42, 0.42, 0.47)}
ASH = (0.40, 0.41, 0.46)
GOTHIC = Style("stone", DARK, "lancet", {**STEELY, "pane": "glass"}, 0.95, 0.9, 0.45, "lancetdoor", {**STEELY, "tint": (0.42, 0.34, 0.36)}, 1.7, 3.3, "stone", DARK, 0.2, 0.55)
VIOLET = {**STEELY, "pane": "aether"}


def needles(b, x, y, z, h=1.6, r=0.24):
    b.box("cutstone", (x - r, y - r, z), (x + r, y + r, z + 0.5), ASH)
    b.tube("metal", [(x, y, z + 0.5), (x, y, z + 0.5 + h)], [r * 1.2, 0.02], 4, IRON)


def crest(b, x0, x1, y, z, along=True):
    """Iron spikes along a ridge."""
    n = round((x1 - x0) / 0.5)
    for i in range(n + 1):
        p = x0 + (x1 - x0) * i / n
        a, c = ((p, y) if along else (y, p)), 0.5 if i % 2 else 0.28
        b.cyl("metal", *a, z, z + c, 0.05, 0.01, 4, IRON)


def buttress(b, x, y, nx, ny, tops=((1.1, 2.6), (0.75, 5.0), (0.45, 7.0)), w=0.34, cap=True):
    z = FOOT
    for out, top in tops:
        ax, ay = nx * out, ny * out
        a = (min(x, x + ax) - (w if ny else 0), min(y, y + ay) - (w if nx else 0))
        c = (max(x, x + ax) + (w if ny else 0), max(y, y + ay) + (w if nx else 0))
        b.box("stone", (*a, z), (*c, top), DARK, skip="z")
        b.box("cutstone", (a[0] - 0.05, a[1] - 0.05, top), (c[0] + 0.05, c[1] + 0.05, top + 0.14), ASH)
        z = top
    if cap:
        needles(b, x + nx * tops[-1][0] * 0.5, y + ny * tops[-1][0] * 0.5, tops[-1][1] + 0.14, 1.3, 0.2)


def gothic_home_1():
    """Narrow terrace house, three floors under a steep gable, a violet pane at the top."""
    b = Build("", 111)
    x, y = 3.0, 4.5
    e = mass(b, GOTHIC, -x, -y, x, y, 0.55, (3.6, 3.0, 2.8), ("w D", "w w", "w w"), ".", "w")
    gabled(b, "slate", -x, -y, x, y, e, e + 5.2, "stone", DARK, ox=0.0, oy=0.15)
    for z in (4.05, 7.05):
        course(b, x, -y, y, z, 0.2, 0.08, tint=ASH)
    disc(b, "aether", 0, -y - 0.05, e + 1.7, 0.6)
    cog(b, 0, -y - 0.12, e + 1.7, 0.78, BRASS, 16, 6, 0.1)
    b.light("aether", 0, -y - 0.8, e + 1.7, 7)
    for s in (-1, 1):
        for i in range(6):
            t = i / 6
            b.cyl("metal", s * x * (1 - t), -y - 0.1, e + 0.3 + 5.2 * t, e + 0.75 + 5.2 * t, 0.08, 0.01, 4, IRON)
    b.cyl("metal", 0, -y, e + 5.2, e + 7.0, 0.08, 0.01, 6, IRON)
    steps(b, 1.5, -y - 0.1, 0.55, 2.2, 3, "stone", DARK, 0.18)
    b.bracket_lamp(0.2, -y, 3.5, 0.5, "aether")
    stack(b, -2.3, 1.5, e + 0.8, e + 4.6, 0.22)
    stack(b, -2.3, 2.3, e + 0.8, e + 4.0, 0.22)
    return b


def gothic_home_2():
    """Low house with a round stair tower and a steel-hooped steam flue."""
    b = Build("", 112)
    T = (0.46, 0.42, 0.42)
    e = mass(b, GOTHIC, -4.4, -3.4, 3.4, 3.8, 0.55, (3.5,), "w D w", "w", "w", tint=T)
    gabled(b, "slate", -4.4, -3.4, 3.4, 3.8, e, e + 5.0, "stone", T, street=False, ox=0.2, oy=0.3)
    crest(b, -4.4, 3.4, 0.2, e + 5.15)
    for cx in (-2.9, 1.0):
        dormer(b, cx, -2.6, e + 0.75, 1.3, 1.5, -3.4, e, 1.39, "slate", peak=1.4)
    turret(b, 3.6, -3.0, 1.55, [(0.55, 4.05, 1.6, 3.2), (4.05, 7.2, 4.9, 6.5)], "stone", T, 8, "slate", tip=5.2)
    steps(b, -0.5, -3.5, 0.55, 2.4, 3, "stone", DARK, 0.18)
    b.bracket_lamp(-1.85, -3.4, 3.3, 0.5, "aether")
    stack(b, -3.6, 2.2, e + 1.4, e + 6.2, 0.26)
    for x, y, nx, ny in ((-4.4, -3.1, -1, 0), (-4.4, 3.5, -1, 0)):
        buttress(b, x, y, nx, ny, ((0.9, 2.2), (0.5, 4.2)))
    return b


def gothic_shop():
    """Apothecary's front: pointed show windows either side of the door, violet jars, an iron canopy."""
    b = Build("", 113)
    x, y, g = 3.75, 4.5, 0.55
    footing(b, (-x, -y), (x, y), g, "stone", DARK, 0.2)
    wide = {**STEELY, "pane": "glass", "rise": 0.95}
    storey(b, "stone", (-x, -y), (x, y), g, 4.6, [("lancet", (0.4, 2.35, 1.2, 4.1), wide), ("lancetdoor", (2.95, 4.55, g, 4.1), GOTHIC.do), ("lancet", (5.15, 7.1, 1.2, 4.1), wide)], [], holes(GOTHIC, 7.5, g, 4.6, "w d"), [], DARK)
    e = mass(b, GOTHIC, -x, -y, x, y, 4.6, (3.2,), "w w w", ".", "w", foot=False)
    course(b, x, -y, y, 4.5, 0.22, 0.12, tint=ASH)
    gabled(b, "slate", -x, -y, x, y, e, e + 5.6, "stone", DARK, ox=0.0, oy=0.15)
    oculus(b, 0, -y - 0.02, e + 1.8, 0.55, ASH)
    for s in (-1, 1):
        needles(b, s * (x - 0.3), -y + 0.1, e - 0.1, 2.2, 0.28)
        for k in range(3):
            lathe(b, "aether", s * 2.35 + (k - 1) * 0.5, -y - 0.14, [(0.05, 1.22), (0.13, 1.3), (0.14, 1.5), (0.04, 1.62), (0.05, 1.72)], 8)
        b.box("cutstone", (s * 2.35 - 1.1, -y - 0.34, 1.05), (s * 2.35 + 1.1, -y, 1.22), ASH, skip="Y")
    b.light("aether", 0, -y - 1.0, 2.4, 7)
    sign(b, 3.4, -y, 5.2, "vial", (0.12, 0.08, 0.2))
    steps(b, 0, -y - 0.1, g, 2.2, 3, "stone", DARK, 0.18)
    stack(b, -2.6, 1.6, e + 1.0, e + 5.2, 0.24)
    return b


def gothic_inn():
    """Coaching inn: twin gables, a great pointed carriage arch, a round corner tower, lit windows by the dozen."""
    b = Build("", 114)
    g = 0.55
    e = mass(b, GOTHIC, -7.0, -4.8, 6.4, 5.0, g, (3.9, 3.2, 3.0), (". . . .", "w w w w w w", "w w w w w w"), "w", "w")
    front = [("lancetdoor", (0.0, 2.9, g - 0.3, 4.0), {**STEELY, "tint": (0.36, 0.28, 0.28)}), ("lancetdoor", (0.0, 1.8, g, 3.9), GOTHIC.do)]
    for (kind, o, kw), x in zip(front, (-5.9, 0.4)):
        with b.at(x, -5.15):
            w = o[1] + 0.9
            painted(b, "stone", w, g - 0.5, 4.6, [(o[0] + 0.45, o[1] + 0.45, o[2], o[3])], DARK, 0.8)
            fill(b, "stone", DARK, kind, (o[0] + 0.45, o[1] + 0.45, o[2], o[3]), kw)
            b.box("cutstone", (-0.08, -0.1, 4.6), (w + 0.08, 0.36, 4.78), ASH)
            for xx, s in ((0, -1), (w, 1)):
                f = [(xx, 0, FOOT), (xx, 0.36, FOOT), (xx, 0.36, 4.6), (xx, 0, 4.6)]
                b.face("stone", f if s > 0 else f[::-1], DARK)
    for x in (-1.4, 4.4):
        with b.at(x, -4.86):
            fill(b, "stone", DARK, "lancet", (-0.75, 0.75, 1.5, 3.9), {**STEELY, "pane": "glass"})
    for z in (4.35, 7.55):
        b.box("cutstone", (-7.1, -4.9, z), (6.5, 5.1, z + 0.2), ASH)
    gabled(b, "slate", -7.0, -4.8, 6.4, 5.0, e, e + 6.0, "stone", DARK, street=False, ox=0.1, oy=0.3)
    crest(b, -7.0, 6.4, 0.1, e + 6.15)
    for cx in (-4.45, 1.7):     # street gables
        with b.at(cx, 0, 0, 90):
            saddle(b, "slate", -5.0, 0.0, -2.3, 2.3, e, e + 4.6, 0.1, 0.2)
        b.face("stone", [(cx - 2.3, -4.95, e), (cx + 2.3, -4.95, e), (cx, -4.95, e + 4.6)], DARK)
        disc(b, "aether", cx, -5.0, e + 1.6, 0.5)
        cog(b, cx, -5.06, e + 1.6, 0.68, BRASS, 14, 6, 0.1)
        b.cyl("metal", cx, -4.95, e + 4.6, e + 6.4, 0.07, 0.01, 6, IRON)
    turret(b, 6.4, -4.4, 2.0, [(g, 4.45, 1.6, 3.6), (4.45, 7.65, 5.3, 7.0), (7.65, 11.4, 8.6, 10.6)], "stone", DARK, 10, "slate", tip=6.4)
    sign(b, 3.2, -4.9, 5.2, "mug", (0.2, 0.06, 0.08))
    for x in (-6.4, -1.9, 3.1):
        b.bracket_lamp(x, -5.0, 4.0, 0.6, "aether" if x < 3 else "glass")
    steps(b, 1.75, -5.25, g, 2.8, 3, "stone", DARK, 0.18)
    for x in (-5.9, 3.6):
        chimney(b, x, 2.4, e + 2.0, e + 7.4, 4, DARK, False, "stone")
    return b


def gothic_forge():
    """Pointed steel-ribbed bays round the fire and two tall hooped stacks."""
    b = Build("", 115)
    x, y, e = 5.6, 4.4, 4.6
    b.box("stone", (-x - 0.1, -y - 0.1, FOOT), (x + 0.1, y + 0.1, 0.22), DARK, skip="z")
    shell(b, "stone", DARK, -x, -y, x, y, 0.22, e, "xXY", 0.4)
    screen(b, "stone", DARK, -x, x, -y, 0.22, e, 3, 0.7, 0.5, 0.5, True, "cutstone", ASH)
    gabled(b, "slate", -x, -y, x, y, e, e + 5.4, "stone", DARK, street=False, ox=0.15, oy=0.3)
    crest(b, -x, x, 0, e + 5.55)
    for k in (-3.3, 3.3):
        hearth(b, k, 2.7, 0.22, "stone", DARK)
        lathe(b, "stone", k, 3.0, [(1.25, 2.6), (1.0, 4.4), (0.7, 6.4), (0.6, 12.6), (0.8, 12.8), (0.8, 13.2)], 8, DARK)
        for z in (7.6, 9.6, 11.6):
            b.cyl("metal", k, 3.0, z, z + 0.2, 0.74, sides=8, tint=IRON)
    b.beam("metal", (-3.3, 3.0, 11.0), (3.3, 3.0, 11.0), 0.12, 0.2, IRON)
    b.beam("metal", (-3.3, 3.0, 8.6), (3.3, 3.0, 11.0), 0.08, 0.1, IRON)
    b.beam("metal", (3.3, 3.0, 8.6), (-3.3, 3.0, 11.0), 0.08, 0.1, IRON)
    anvil(b, -1.2, 0.4, 0.22)
    anvil(b, 2.2, 0.2, 0.22)
    trough(b, 0.3, 2.8, 0.22)
    for s in (-1, 1):
        for yy in (-3.8, 0.0, 3.8):
            buttress(b, s * x, yy, s, 0, ((1.0, 2.2), (0.55, 4.0)))
        needles(b, s * 1.87, -y - 0.1, 4.6, 1.2, 0.2)
        b.bracket_lamp(s * 1.87, -y, 3.3, 0.5, "aether")
    cog(b, 0, -y - 0.1, e + 0.7, 0.7, IRON, 14, 6, 0.14)
    sign(b, 5.2, -y, 3.5, "anvil", BLACK)
    return b


def gothic_hall():
    """Council house built like a cathedral: twin spired towers, a gear rose over the portal, buttressed nave."""
    b = Build("", 116)
    g, e, hx, y0, y1 = 0.9, 10.4, 5.2, -5.5, 10.0
    big = Style("stone", DARK, "lancet", {**STEELY, "pane": "aether"}, 1.5, 1.8, 0.9, base_tint=DARK)
    mass(b, big, -hx, y0, hx, y1, g, (e - g,), ".", "w w w w", "w w")
    gabled(b, "slate", -hx, y0, hx, y1, e, e + 8.0, "stone", DARK, ox=0.0, oy=0.3)
    crest(b, y0, y1, 0, e + 8.15, False)
    # West front between the towers.
    with b.at(-3.0, y0 - 0.5):
        o = (1.4, 4.6, g, 5.8)
        painted(b, "stone", 6.0, g, e + 4.0, [o], DARK)
        fill(b, "stone", DARK, "lancetdoor", o, {**STEELY, "tint": (0.40, 0.26, 0.28)})
    b.face("stone", [(-3.0, y0 - 0.5, e + 4.0), (3.0, y0 - 0.5, e + 4.0), (0, y0 - 0.5, e + 8.6)], DARK)
    b.face("stone", [(3.0, y0, e + 4.0), (-3.0, y0, e + 4.0), (0, y0, e + 8.6)], DARK)
    for s in (-1, 1):
        b.beam("metal", (s * 3.0, y0 - 0.5, e + 4.0), (0, y0 - 0.5, e + 8.7), 0.4, 0.3, IRON)
        for k, wide in ((1.9, 0.25), (2.25, 0.5)):
            line = arch_line((-k, k, g, 5.9 + (k - 1.6) * 1.6), k * 1.4, True, 6)
            for p, q in zip(line, line[1:]):
                b.beam("metal", (p[0], y0 - 0.5 - wide, p[1]), (q[0], y0 - 0.5 - wide, q[1]), 0.24, 0.22, IRON)
            b.beam("metal", (s * k, y0 - 0.5 - wide, 0.2), (s * k, y0 - 0.5 - wide, line[0][1]), 0.22, 0.24, IRON)
    disc(b, "aether", 0, y0 - 0.56, 9.7, 2.1, WHITE, 28)
    cog(b, 0, y0 - 0.7, 9.7, 2.55, BRASS, 32, 12, 0.24)
    cog(b, 0, y0 - 0.84, 9.7, 1.05, IRON, 16, 8, 0.16)
    b.light("aether", 0, y0 - 2.0, 9.7, 14)
    steps(b, 0, y0 - 0.6, g, 5.4, 5, "stone", DARK, 0.18, 0.4)
    # Towers.
    for s in (-1, 1):
        cx, cy, r = s * 4.7, y0 + 0.9, 1.75
        z = 17.5
        lan = {**STEELY, "pane": "glass"}
        rows = [("lancet", (1.1, 2.4, 2.6, 5.4), lan), ("lancet", (1.1, 2.4, 7.0, 10.4), lan), ("lancet", (0.95, 2.55, 12.2, 16.6), VIOLET)]
        storey(b, "stone", (cx - r, cy - r - 0.3), (cx + r, cy + r), 0, z, rows, rows[1:] if s > 0 else rows[2:], rows[2:], rows[1:] if s < 0 else rows[2:], DARK, 0.7)
        b.box("stone", (cx - r - 0.25, cy - r - 0.55, FOOT), (cx + r + 0.25, cy + r + 0.25, 1.0), DARK, skip="z")
        for k in (6.0, 11.3, z - 0.1):
            b.box("cutstone", (cx - r - 0.14, cy - r - 0.44, k), (cx + r + 0.14, cy + r + 0.14, k + 0.28), ASH)
        for ax in (-1, 1):
            for ay in (-1, 1):
                needles(b, cx + ax * (r - 0.1), cy - 0.15 + ay * (r + 0.05), z + 0.2, 2.4, 0.28)
        spire(b, "slate", cx, cy - 0.15, r * 0.98, z + 0.15, z + 10.5, 8, flare=1.12)
        b.cyl("metal", cx, cy - 0.15, z + 10.3, z + 12.4, 0.09, 0.01, 6, BRASS)
        b.ring("metal", (cx, cy - 0.15, z + 11.2), (0, 1, 0), 0.4, 0.07, 14, BRASS)
        b.light("aether", cx, cy - r - 1.2, 14.0, 9)
        for yy in (0.2, 3.6, 7.0, 9.8):
            buttress(b, s * hx, yy, s, 0, ((1.9, 3.4), (1.3, 6.6), (0.7, 9.4)), 0.4)
        b.lamp(s * 2.7, y0 - 1.2, 4.6, "aether", 0.4, 0.22)
        b.beam("metal", (s * 2.7, y0 - 0.5, 4.6), (s * 2.7, y0 - 1.3, 4.6), 0.07, 0.07, IRON)
        riser(b, s * (hx + 0.14), 1.9, 0.1, 9.8, 0.1, COPPER, 5)
    # Crossing lantern.
    spire(b, "slate", 0, 5.5, 1.0, e + 7.4, e + 14.0, 8)
    return b


def gothic_store():
    """Steel-ribbed warehouse: high slate roof, a hoist bay, slits for windows."""
    b = Build("", 117)
    x, y = 6.0, 5.4
    S = Style("stone", DARK, "lancet", GOTHIC.wo, 0.6, 2.2, 0.5, base_tint=DARK, g0=0.3)
    e = mass(b, S, -x, -y, x, y, 0.3, (4.8,), "w G . G w", "w", "w")
    hipped(b, "slate", -x, -y, x, y, e, e + 5.6, 0.35)
    crest(b, -0.6, 0.6, 0, e + 5.7)
    # Loading bay through the eaves.
    with b.at(-1.3, -y - 0.15):
        painted(b, "stone", 2.6, 0.3, e + 2.6, [(0.5, 2.1, e - 0.3, e + 1.9)], DARK, 0.8)
        b.door((0.5, 2.1, e - 0.3, e + 1.9), tint=(0.42, 0.34, 0.36), leaves=2)
    for s in (-1, 1):
        f = [(s * 1.3, -y - 0.15, 0.3), (s * 1.3, -y + 2.4, 0.3), (s * 1.3, -y + 2.4, e + 2.6), (s * 1.3, -y - 0.15, e + 2.6)]
        b.face("stone", f if s > 0 else f[::-1], DARK)
    with b.at(0, 0, 0, 90):
        saddle(b, "slate", -y - 0.15, -y + 3.4, -1.3, 1.3, e + 2.6, e + 4.9, 0.2, 0.2)
    b.face("stone", [(-1.3, -y - 0.15, e + 2.6), (1.3, -y - 0.15, e + 2.6), (0, -y - 0.15, e + 4.9)], DARK)
    g_hoist(b, -y - 0.15, e + 4.4)
    for s in (-1, 1):
        for yy in (-4.6, 0, 4.6):
            buttress(b, s * x, yy, s, 0, ((1.0, 2.4), (0.55, 4.4)))
        for xx in (-x + 0.4, -1.0, 1.0, x - 0.4):
            if s < 0:
                buttress(b, xx, -y, 0, -1, ((0.7, 2.4), (0.4, 4.6)), 0.28, abs(xx) > 3)
        b.bracket_lamp(s * 4.75, -y, 3.9, 0.5, "aether")
    stack(b, 3.4, 2.4, e + 2.0, e + 6.8, 0.3)
    return b


def g_hoist(b, y, z):
    b.girder((0, y + 0.3, z), (0, y - 1.6, z), 0.24)
    b.tube("metal", [(0, y - 1.35, z - 0.1), (0, y - 1.35, z - 1.5)], 0.025, 5, IRON)
    b.ring("metal", (0, y - 1.35, z - 0.25), (1, 0, 0), 0.18, 0.07, 10, BRASS)
    b.cyl("metal", 0, y - 1.35, z - 1.8, z - 1.5, 0.05, 0.12, 6, IRON)


def gothic_well():
    """Market cross: eight steel ribs meeting in a spire over an Aether crystal in a basin."""
    b = Build("", 118)
    for r, z in ((5.0, 0.2), (4.4, 0.4), (3.8, 0.6)):
        b.cyl("stone", 0, 0, FOOT, z, r, sides=8, tint=(0.40, 0.41, 0.46))
    hoop(b, "stone", 1.6, 0.6, 1.5, 0.35, 8, DARK)
    hoop(b, "cutstone", 1.6, 1.5, 1.64, 0.55, 8, ASH)
    pool(b, 1.5, 1.3, 8)
    lathe(b, "aether", 0, 0, [(0.12, 1.2), (0.55, 2.1), (0.45, 3.0), (0.01, 4.6)], 6)
    for i in range(5):
        a = math.tau * i / 5
        crystal(b, "aether", (0.5 * math.cos(a), 0.5 * math.sin(a), 1.3), (math.cos(a) * 0.45, math.sin(a) * 0.45, 1), 0.14, 1.1)
    b.light("aether", 0, 0, 3.2, 16)
    for i in range(8):
        with b.at(0, 0, 0, i * 45 + 22.5):
            b.box("stone", (2.75, -0.28, 0.5), (3.3, 0.28, 4.2), DARK, skip="z")
            needles(b, 3.02, 0, 4.2, 1.7, 0.26)
            b.tube("metal", [(2.9, 0, 4.0), (2.4, 0, 5.4), (1.5, 0, 6.8), (0.5, 0, 8.2), (0.1, 0, 10.4)], [0.14, 0.13, 0.12, 0.1, 0.06], 6, IRON)
        a0, a1 = math.radians(i * 45 + 22.5), math.radians(i * 45 + 67.5)
        w = 3.02
        line = arch_line((0, 1, 0, 1), 1.0, True, 4)
        for p, q in zip(line, line[1:]):
            u, v = [Vector((w * (math.cos(a0) * (1 - t) + math.cos(a1) * t), w * (math.sin(a0) * (1 - t) + math.sin(a1) * t), 2.9 + 1.5 * h)) for t, h in (p, q)]
            b.beam("metal", u, v, 0.14, 0.16, IRON)
    b.ring("metal", (0, 0, 6.8), (0, 0, 1), 1.6, 0.16, 16, BRASS)
    spire(b, "metal", 0, 0, 0.6, 8.6, 12.4, 8, IRON)
    b.ring("metal", (0, 0, 11.6), (0, 1, 0), 0.42, 0.07, 14, BRASS)
    return b


def gothic_lamp():
    """Iron claw holding a violet light."""
    b = Build("", 119)
    b.cyl("stone", 0, 0, -0.4, 0.35, 0.34, 0.28, 8, DARK)
    lathe(b, "metal", 0, 0, [(0.16, 0.3), (0.08, 0.7), (0.07, 3.1), (0.14, 3.2), (0.1, 3.3)], 8, IRON)
    for i in range(4):
        with b.at(0, 0, 0, i * 90 + 45):
            b.tube("metal", [(0.08, 0, 3.1), (0.36, 0, 3.4), (0.34, 0, 3.9), (0.08, 0, 4.45)], [0.05, 0.05, 0.04, 0.015], 6, IRON)
            b.tube("metal", [(0.07, 0, 0.9), (0.3, 0, 0.35), (0.42, 0, 0.0)], [0.04, 0.05, 0.03], 5, IRON)
    lathe(b, "aether", 0, 0, [(0.05, 3.3), (0.2, 3.6), (0.16, 3.9), (0.01, 4.3)], 6)
    b.cyl("metal", 0, 0, 4.4, 5.0, 0.05, 0.01, 6, BRASS)
    lamp_post(b, 3.7, "aether")
    return b


# ================================================================ norse: tarred timber, shingle, turf, furnaces

PLAIN = {"sill": "timber", "lintel": "timber", "rows": 2}
NORSE = Style("plank", TAR, "win", PLAIN, 1.15, 1.0, 0.75, "door", {"tint": (0.62, 0.28, 0.2)}, 1.4, 2.4, "rock", grey(0.9), 0.3, 0.7)
CARVED = (0.8, 0.35, 0.25)


def log_corners(b, x0, y0, x1, y1, z0, z1):
    for x, sx in ((x0, -1), (x1, 1)):
        for y, sy in ((y0, -1), (y1, 1)):
            for k in range(int((z1 - z0) / 0.4)):
                z = z0 + 0.2 + k * 0.4
                if k % 2:
                    b.beam("timber", (x - sx * 0.3, y, z), (x + sx * 0.42, y, z), 0.28, 0.34)
                else:
                    b.beam("timber", (x, y - sy * 0.3, z), (x, y + sy * 0.42, z), 0.28, 0.34)


def beasts(b, x, y, z, turn=0, k=1.0):
    """Crossed dragon heads on a gable's peak."""
    with b.at(x, y, z, turn):
        for s in (-1, 1):
            q = [(s * 0.55, 0, -0.85), (0, 0, 0.25), (-s * 0.55, 0, 1.05), (-s * 1.15, 0, 1.35), (-s * 1.5, 0, 1.15)]
            b.tube("timber", [tuple(v * k for v in p) for p in q], [0.13 * k, 0.15 * k, 0.13 * k, 0.16 * k, 0.05 * k], 6, CARVED)
            b.tube("metal", [(-s * 0.95 * k, 0, 1.3 * k), (-s * 0.85 * k, 0, 1.65 * k)], [0.05 * k, 0.01], 5, BRASS)


def furnace(b, x, y, top, r=0.42):
    b.box("rock", (x - 0.95, y - 1.05, FOOT), (x + 0.95, y + 1.05, 0.45), skip="z")
    b.box("plate", (x - 0.75, y - 0.85, 0.45), (x + 0.75, y + 0.85, 2.2), (0.7, 0.7, 0.72))
    with b.at(x, y - 0.85):
        b.box("metal", (-0.45, -0.1, 0.7), (0.45, 0.0, 1.45), IRON)
        b.box("molten", (-0.33, -0.12, 0.82), (0.33, -0.1, 1.1))
        b.light("amber", 0, -0.7, 1.1, 5)
    b.cyl("plate", x, y, 2.2, top, r, r * 0.78, 12, (0.6, 0.6, 0.62))
    for i in range(4):
        z = 2.6 + (top - 3.2) * i / 3
        b.cyl("metal", x, y, z, z + 0.14, r * 1.1, sides=12, tint=IRON)
    b.cyl("metal", x, y, top, top + 0.3, 0.1, sides=6, tint=IRON)
    b.cyl("metal", x, y, top + 0.25, top + 0.75, r * 1.8, 0.05, 12, IRON)


def woodpile(b, x, y0, y1, rows=4):
    n = int((y1 - y0) / 0.36)
    for k in range(rows):
        for i in range(n - k % 2):
            y = y0 + 0.18 + i * 0.36 + (0.18 if k % 2 else 0)
            b.tube("bark", [(x - 0.35, y, 0.2 + k * 0.31), (x + 0.35, y, 0.2 + k * 0.31)], 0.165, 7, b.tone(WHITE, 0.2), cap_mat="logend")


def norse_home_1():
    """Small log house, thatched, its steep gable to the lane."""
    b = Build("", 121)
    x, y = 3.0, 3.8
    e = mass(b, NORSE, -x, -y, x, y, 0.7, (2.9,), "w D", "w", "w", tint=(0.62, 0.52, 0.46))
    log_corners(b, -x, -y, x, y, 0.7, e)
    gabled(b, "thatch", -x, -y, x, y, e, e + 4.4, "plank", (0.62, 0.52, 0.46), ox=0.75, oy=0.7)
    beasts(b, 0, -y - 0.75, e + 4.4, 0, 0.7)
    disc(b, "glass", 0, -y - 0.04, e + 1.3, 0.38)
    cog(b, 0, -y - 0.09, e + 1.3, 0.52, IRON, 10, 5, 0.08)
    steps(b, 1.5, -y - 0.3, 0.7, 1.9, 3, "rock", grey(0.95), 0.2)
    b.bracket_lamp(0.35, -y, 2.95, 0.5)
    b.box("rock", (-2.6, 0.6, e), (-1.6, 1.6, e + 4.9), grey(0.8), skip="z")
    b.cyl("metal", -2.1, 1.1, e + 4.9, e + 5.7, 0.2, sides=8, tint=IRON)
    woodpile(b, -x - 0.65, -1.9, 1.9, 3)
    return b


def norse_home_2():
    """Longhouse: low walls under a hull-shaped shingle roof, smoke louvre and byre door."""
    b = Build("", 122)
    x, y = 6.4, 3.0
    e = mass(b, NORSE, -x, -y, x, y, 0.6, (2.9,), "w D w G", ".", "w", tint=(0.55, 0.46, 0.42))
    with b.at(0, 0, 0, 90):
        thatch(b, y, x - 0.4, e - 0.3, e + 3.9, 0.85, 0.8, 0.8, (0.8, 0.75, 0.7), CARVED, 8, "shingle", False, 0.18)
        thatch_gables(b, "plank", y, -x, x, e - 0.02, e - 0.3, e + 3.9, 0.85, (0.55, 0.46, 0.42))
    for k in range(7):          # leaning posts along the front
        px = -x + 0.3 + k * (2 * x - 0.6) / 6
        if k in (2, 6):
            continue
        b.beam("timber", (px, -y - 0.95, 0.0), (px, -y - 0.1, e - 0.1), 0.2, 0.24, (0.95, 0.8, 0.7))
    b.box("timber", (-0.7, -0.5, e + 3.5), (0.7, 0.5, e + 4.7), WOOD, skip="z")
    gabled(b, "shingle", -0.7, -0.5, 0.7, 0.5, e + 4.7, e + 5.2, "plank", TAR, street=False, ox=0.25, oy=0.25)
    steps(b, -1.6, -y - 0.3, 0.6, 1.9, 3, "rock", grey(0.95), 0.18)
    b.bracket_lamp(-0.4, -y, 2.7, 0.5)
    return b


def norse_shop():
    """Trader's booth-house: open counter under the porch, furs and shields above."""
    b = Build("", 123)
    x, y = 3.8, 4.0
    e = mass(b, NORSE, -x, -y, x, y, 0.7, (3.0, 2.4), ("S D", "w w"), "w", "w")
    log_corners(b, -x, -y, x, y, 0.7, 3.7)
    gabled(b, "shingle", -x, -y, x, y, e, e + 5.0, "plank", TAR, ox=0.7, oy=0.6)
    beasts(b, 0, -y - 0.7, e + 5.0)
    py = -y - 2.0
    b.box("rock", (-x, py - 0.1, FOOT), (x, -y, 0.55), skip="zY")
    b.box("plank", (-x, py - 0.1, 0.55), (x, -y, 0.7), TAR, along=(0, 1, 0))
    b.slope("shingle", ((-x - 0.5, py - 0.6, 2.95), (x + 0.5, py - 0.6, 2.95)), ((-x - 0.5, -y, 3.95), (x + 0.5, -y, 3.95)), 0.14)
    for px in (-x + 0.2, -0.2, x - 0.2):
        post(b, px, py + 0.1, 0.7, 3.15)
    b.beam("timber", (-x, py + 0.1, 3.1), (x, py + 0.1, 3.1), 0.22, 0.24)
    b.box("plank", (-x + 0.4, py + 0.3, 1.5), (-0.5, py + 0.95, 1.62), (1.1, 0.95, 0.8), along=(1, 0, 0))
    b.box("plank", (-x + 0.45, py + 0.35, 0.7), (-0.55, py + 0.43, 1.5), TAR)
    for i in range(3):          # furs over the counter
        px = -3.0 + i * 0.95
        b.box("hide", (px, py + 0.27, 1.05), (px + 0.65, py + 0.32, 1.66), b.tone((0.9, 0.75, 0.6), 0.25))
    for px in (-2.55, 0, 2.55):
        b.tube("metal", [(px, -y - 0.02, 6.05 if px else 6.6), (px, -y - 0.12, 6.05 if px else 6.6)], 0.48, 16, (0.45, 0.18, 0.14) if px else BRASS)
        b.ring("metal", (px, -y - 0.12, 6.05 if px else 6.6), (0, 1, 0), 0.52, 0.09, 16, IRON)
    steps(b, 1.9, py - 0.1, 0.7, 2.2, 3, "rock", grey(0.95), 0.2)
    sign(b, 3.5, py, 2.25, "key", (0.24, 0.12, 0.08))
    b.lamp(-1.9, py + 0.7, 2.95)
    furnace(b, x + 1.0, 1.8, 9.2, 0.34)
    return b


def norse_inn():
    """Mead hall: shingle roof in two tiers over a long porch, beast heads at every gable, two furnaces."""
    b = Build("", 124)
    x, y, g = 7.6, 4.6, 0.9
    e = mass(b, NORSE, -x, -y, x, y, g, (3.2,), "w w . D . w w", "w", "w")
    log_corners(b, -x, -y, x, y, g, e)
    # Skirt roof, clerestory, steep upper roof.
    ix, iy = x - 1.2, y - 1.1
    for turn, w, dist, side, inner in ((0, x, y, ix, iy), (90, y, x, iy, ix), (180, x, y, ix, iy), (270, y, x, iy, ix)):
        with b.at(0, 0, 0, turn):
            b.slope("shingle", ((-w - 0.8, -dist - 0.8, e - 0.3), (w + 0.8, -dist - 0.8, e - 0.3)), ((-side, -inner, e + 1.5), (side, -inner, e + 1.5)), 0.14)
    low = Style("plank", TAR, "win", {**PLAIN, "rows": 1}, 0.9, 1.35, 0.3)
    u = mass(b, low, -ix, -iy, ix, iy, e + 0.6, (2.2,), "w w w w w", "w", "w", foot=False)
    gabled(b, "shingle", -ix, -iy, ix, iy, u, u + 4.4, "plank", TAR, street=False, ox=0.8, oy=0.7)
    for s in (-1, 1):
        beasts(b, s * (ix + 0.85), 0, u + 4.4, 90)
    # Great porch.
    py = -y - 2.8
    b.box("rock", (-2.9, py - 0.1, FOOT), (2.9, -y, g - 0.15), skip="zY")
    b.box("plank", (-2.9, py - 0.1, g - 0.15), (2.9, -y, g), TAR, along=(0, 1, 0))
    for px in (-2.5, -1.25, 1.25, 2.5):
        post(b, px, py + 0.3, g, 4.2, 0.22, bands=3)
    b.beam("timber", (-2.9, py + 0.3, 4.3), (2.9, py + 0.3, 4.3), 0.34, 0.36)
    gabled(b, "shingle", -2.9, py - 0.1, 2.9, -y + 1.6, 4.45, 7.9, "plank", TAR, ox=0.5, oy=0.5)
    beasts(b, 0, py - 0.65, 7.9)
    disc(b, "glass", 0, py - 0.14, 5.5, 0.55)
    cog(b, 0, py - 0.22, 5.5, 0.8, BRASS, 14, 6, 0.12)
    # Drinking horn on chains.
    b.tube("metal", [(-0.75, py + 0.25, 3.9), (-0.45, py + 0.25, 3.5), (0.1, py + 0.25, 3.4), (0.6, py + 0.25, 3.7)], [0.04, 0.12, 0.2, 0.28], 10, (1.1, 0.95, 0.7))
    for px in (-0.4, 0.45):
        b.beam("metal", (px, py + 0.25, 3.6), (px, py + 0.25, 4.2), 0.03, 0.03, IRON)
    steps(b, 0, py - 0.1, g, 3.4, 4, "rock", grey(0.95), 0.2)
    for s in (-1, 1):
        b.lamp(s * 1.9, py + 0.3, 4.1)
        b.bracket_lamp(s * 5.4, -y, 3.5, 0.6)
        furnace(b, s * (x + 1.4), 1.6, 10.5)
        for k in range(3):
            drum(b, s * (3.6 + k * 0.72), -y - 0.75, 0.0, (0.5, 0.36, 0.26), "timber")
    return b


def norse_forge():
    """Open timber frame on stone posts, turf-thatched, round a boulder hearth with a tall iron stack."""
    b = Build("", 125)
    x, y, e = 5.2, 4.2, 3.5
    b.box("rock", (-x - 0.1, -y - 0.1, FOOT), (x + 0.1, y + 0.1, 0.25), grey(0.85), skip="z")
    b.box("rock", (-x, y - 0.6, 0.25), (x, y, e), grey(0.9), skip="z")
    b.box("rock", (x - 0.6, -0.4, 0.25), (x, y - 0.6, e), grey(0.9), skip="z")
    for px in (-x + 0.25, -1.75, 1.75, x - 0.25):
        for yy in (-y + 0.25, 0.0):
            if yy == 0.0 and abs(px) < 2:
                continue
            b.box("rock", (px - 0.32, yy - 0.32, 0.2), (px + 0.32, yy + 0.32, 0.95))
            post(b, px, yy, 0.95, e, 0.2)
            for s in (-1, 1):
                b.beam("timber", (px, yy, e - 1.0), (px + s * 0.8, yy, e - 0.1), 0.15, 0.15, WOOD)
    for yy in (-y + 0.25, 0.0):
        b.beam("timber", (-x, yy, e), (x, yy, e), 0.32, 0.34, WOOD)
    gabled(b, "shingle", -x, -y, x, y, e + 0.15, e + 4.6, "plank", TAR, street=False, ox=0.7, oy=0.7)
    for s in (-1, 1):
        beasts(b, s * (x + 0.75), 0, e + 4.6, 90, 0.8)
    hearth(b, -2.6, 2.3, 0.25, "rock")
    for i in range(9):
        a = math.tau * i / 9
        chunk(b, "rock", (-2.6 + math.cos(a) * 1.35, 2.3 + math.sin(a) * 1.0, 0.5), 0.36, grey(0.9))
    lathe(b, "plate", -2.6, 2.4, [(1.25, 2.2), (0.6, 3.6), (0.5, 9.6)], 12, (0.6, 0.6, 0.62))
    for z in (5.5, 7.5, 9.2):
        b.cyl("metal", -2.6, 2.4, z, z + 0.15, 0.62, sides=12, tint=IRON)
    b.cyl("metal", -2.6, 2.4, 9.9, 10.5, 0.95, 0.05, 12, IRON)
    for k in range(3):
        b.beam("metal", (-2.6 + 0.4 * math.cos(k * 2.1), 2.4 + 0.4 * math.sin(k * 2.1), 9.5), (-2.6 + 0.5 * math.cos(k * 2.1), 2.4 + 0.5 * math.sin(k * 2.1), 10.0), 0.05, 0.05, IRON)
    anvil(b, 0.0, 0.0, 0.25)
    trough(b, 1.4, 2.4, 0.25)
    cog(b, 3.6, -y + 0.0, 2.7, 0.6, IRON, 14, 5, 0.12)
    sign(b, -x + 0.3, -y + 0.1, 2.5, "anvil", BLACK)
    b.lamp(0, -y + 0.25, e - 0.1)
    woodpile(b, -x - 0.6, -0.5, 3.2)
    return b


def norse_hall():
    """Thing-hall in the stave manner: four roofs stacked over a cross of gables, a needle spire on top."""
    b = Build("", 126)
    g = 1.2
    b.box("rock", (-7.6, -7.6, FOOT), (7.6, 7.6, g - 0.2), grey(0.9), skip="z")
    b.box("plank", (-7.6, -7.6, g - 0.2), (7.6, 7.6, g), TAR, along=(0, 1, 0))
    dark = TAR

    def skirt(r, inner, z, rise, over=0.8):
        for turn in range(4):
            with b.at(0, 0, 0, turn * 90):
                b.slope("shingle", ((-r - over, -r - over, z), (r + over, -r - over, z)), ((-inner, -inner, z + rise), (inner, -inner, z + rise)), 0.16)
    # Open gallery round the foot.
    for turn in range(4):
        with b.at(0, 0, 0, turn * 90):
            for i in range(8):
                px = -7.1 + i * 14.2 / 7
                if turn == 0 and i in (3, 4):
                    continue
                post(b, px, -7.1, g, 3.6, 0.17)
            b.beam("timber", (-7.2, -7.1, 3.65), (7.2, -7.1, 3.65), 0.26, 0.28, WOOD)
            if turn:
                b.rail_guard([(-7.1, -7.1, g), (7.1, -7.1, g)], 0.95, IRON)
    skirt(7.1, 5.0, 3.5, 1.9)
    wide = Style("plank", dark, "win", PLAIN, 1.2, 1.0, 1.6, "door", {"tint": (0.62, 0.28, 0.2), "leaves": 2}, 2.2, 3.3)
    mass(b, wide, -5.2, -5.2, 5.2, 5.2, g, (4.6,), "w D w", "w", "w", foot=False)
    small = Style("plank", dark, "win", {**PLAIN, "rows": 1}, 0.9, 0.9, 0.35)
    mass(b, small, -4.7, -4.7, 4.7, 4.7, 5.2, (1.9,), "w w w", "w w w", "w w w", foot=False)
    skirt(4.7, 3.2, 7.0, 2.2)
    mass(b, small, -3.2, -3.2, 3.2, 3.2, 8.6, (2.2,), "w w", "w w", "w w", foot=False)
    # Four gables crossing.
    for turn in range(4):
        with b.at(0, 0, 0, turn * 90):
            with b.at(0, 0, 0, 90):
                saddle(b, "shingle", -4.3, 0.0, -2.6, 2.6, 10.6, 14.6, 0.5, 0.6)
            b.face("plank", [(-2.6, -4.25, 10.6), (2.6, -4.25, 10.6), (0, -4.25, 14.6)], dark)
            b.box("plank", (-2.6, -4.25, 9.8), (2.6, -3.2, 10.6), dark)
            disc(b, "glass", 0, -4.29, 11.9, 0.6)
            cog(b, 0, -4.36, 11.9, 0.86, BRASS if turn == 0 else IRON, 14, 6, 0.12)
            beasts(b, 0, -4.9, 14.6)
    # Belfry and spire.
    mass(b, small, -1.5, -1.5, 1.5, 1.5, 13.4, (3.0,), "w", "w", "w", foot=False)
    for ax in (-1, 1):
        for ay in (-1, 1):
            b.beam("timber", (ax * 1.5, ay * 1.5, 13.4), (ax * 1.5, ay * 1.5, 16.5), 0.24, 0.24, CARVED)
    spire(b, "shingle", 0, 0, 1.9, 16.4, 24.0, 4, flare=1.25)
    b.cyl("metal", 0, 0, 23.8, 26.0, 0.09, 0.01, 6, BRASS)
    b.ring("metal", (0, 0, 24.8), (0, 1, 0), 0.45, 0.07, 14, BRASS)
    # Porch gable and fires.
    gabled(b, "shingle", -2.3, -8.6, 2.3, -5.0, 4.4, 7.2, "plank", dark, ox=0.4, oy=0.5)
    beasts(b, 0, -9.05, 7.2)
    for s in (-1, 1):
        post(b, s * 1.95, -8.3, 0, 4.4, 0.24, CARVED, 3)
        b.lamp(s * 1.2, -7.6, 4.2)
        b.box("rock", (s * 3.6 - 0.45, -9.4, FOOT), (s * 3.6 + 0.45, -8.5, 0.9), skip="z")
        fire_bowl(b, s * 3.6, -8.95, 0.9, 0.5, IRON)
        furnace(b, s * 8.9, 4.0, 11.0)
        b.tube("metal", [(s * 8.6, 3.1, 2.2), (s * 8.3, 2.6, 3.0), (s * 8.1, 1.6, 3.35), (s * 8.1, -7.9, 3.35)], 0.1, 8, COPPER)
    steps(b, 0, -7.6, g, 3.2, 6, "rock", grey(0.95), 0.2)
    return b


def norse_store():
    """Storehouse on staddles: a small foot, a wider upper floor, steel collars against vermin."""
    b = Build("", 127)
    for px in (-3.4, 0, 3.4):
        for py in (-3.0, 0, 3.0):
            b.cyl("rock", px, py, FOOT, 0.7, 0.4, 0.28, 8)
            b.cyl("metal", px, py, 0.7, 0.82, 0.62, 0.5, 10, IRON)
            b.box("timber", (px - 0.16, py - 0.16, 0.8), (px + 0.16, py + 0.16, 1.4), WOOD)
        b.beam("timber", (px, -3.9, 1.5), (px, 3.9, 1.5), 0.28, 0.28, WOOD)
    b.box("plank", (-4.0, -3.7, 1.6), (4.0, 3.7, 1.75), TAR, along=(1, 0, 0))
    S = Style("plank", (0.62, 0.40, 0.32), "win", {**PLAIN, "rows": 1}, 0.8, 1.5, 0.4, "door", {"leaves": 2, "tint": (0.5, 0.4, 0.34)}, 2.2, 2.4)
    mass(b, S, -3.5, -3.2, 3.5, 3.2, 1.75, (2.8,), "v D v", "v", "v", foot=False)
    log_corners(b, -3.5, -3.2, 3.5, 3.2, 1.75, 4.55)
    b.box("plank", (-4.5, -4.2, 4.5), (4.5, 4.2, 4.7), TAR, along=(0, 1, 0))
    for px in (-4.2, -1.4, 1.4, 4.2):
        for s in (-1, 1):
            b.beam("timber", (px * 0.82, s * 3.2, 3.7), (px, s * 4.1, 4.5), 0.2, 0.2, CARVED)
    e = mass(b, S, -4.4, -4.1, 4.4, 4.1, 4.7, (2.4,), "v D v", "v v v", "v v v", foot=False)
    gabled(b, "shingle", -4.4, -4.1, 4.4, 4.1, e, e + 4.2, "plank", S.tint, ox=0.8, oy=0.7)
    beasts(b, 0, -4.95, e + 4.2, 0, 0.85)
    g_hoist(b, -4.1, e + 3.0)
    steps(b, 0, -3.7, 1.75, 2.4, 7, "timber", WOOD, 0.24, 0.32)
    b.bracket_lamp(1.6, -3.2, 3.9, 0.7)
    crate(b, 3.0, -4.6, 0.36, 10)
    crate(b, 2.2, -4.7, 0.32, -14)
    return b


def norse_well():
    """Carved runestone over a roofed well, iron fire baskets round it."""
    b = Build("", 128)
    b.cyl("rock", 0, 0, FOOT, 0.15, 5.0, sides=14, tint=grey(0.9))
    b.cyl("rock", 0, 0, FOOT, 0.3, 4.2, sides=14, tint=grey(0.95))
    with b.at(0, -0.9):
        hoop(b, "rock", 1.3, 0.3, 1.15, 0.4, 10)
        hoop(b, "timber", 1.3, 1.15, 1.28, 0.55, 10, WOOD)
        pool(b, 1.15, 0.75, 10)
        for s in (-1, 1):
            post(b, s * 1.75, 0, 0.2, 3.1, 0.16, CARVED)
        b.tube("timber", [(-1.75, 0, 2.3), (1.75, 0, 2.3)], 0.13, 8, WOOD)
        cog(b, 1.95, 0.0, 2.3, 0.4, IRON, 10, 5, 0.1)
        b.tube("metal", [(0, 0, 2.2), (0, 0, 1.5)], 0.025, 5, IRON)
        b.cyl("timber", 0, 0, 1.2, 1.55, 0.18, 0.22, 8, WOOD)
        gabled(b, "shingle", -2.0, -1.2, 2.0, 1.2, 3.1, 4.4, "plank", TAR, street=False, ox=0.4, oy=0.4)
        for s in (-1, 1):
            beasts(b, s * 2.45, 0, 4.4, 90, 0.5)
    # Runestone, its cuts lit violet.
    plate(b, "rock", [(-1.2, 0.2), (1.2, 0.2), (1.3, 3.4), (0.9, 5.2), (0.1, 6.0), (-0.8, 5.5), (-1.25, 3.2)], 2.0, 2.7, grey(1.0))
    for i, (px, pz, l) in enumerate(((-0.6, 1.5, 0.9), (-0.1, 1.5, 0.9), (0.5, 1.5, 0.9), (-0.5, 3.0, 0.8), (0.1, 3.0, 0.8), (0.6, 3.0, 0.8), (0.0, 4.3, 0.8))):
        b.beam("aether", (px, 1.98, pz), (px, 1.98, pz + l), 0.03, 0.08)
        s = 1 if i % 2 else -1
        b.beam("aether", (px, 1.98, pz + l * 0.55), (px + s * 0.25, 1.98, pz + l * (0.8 if i % 3 else 0.3)), 0.03, 0.08)
    b.light("aether", 0, 1.0, 3.6, 9)
    for s in (-1, 1):
        for y in (-3.2, 2.4):
            fire_bowl(b, s * 3.2, y, 0.3, 0.42, IRON, 7)
            b.cyl("rock", s * 3.2, y, 0.2, 0.4, 0.3, sides=8)
    return b


def norse_lamp():
    b = Build("", 129)
    b.cyl("rock", 0, 0, -0.4, 0.35, 0.36, 0.28, 8)
    b.box("timber", (-0.12, -0.12, 0.3), (0.12, 0.12, 3.4), WOOD)
    b.tube("timber", [(0, 0, 3.2), (0, -0.1, 3.7), (0, -0.55, 4.05), (0, -1.05, 4.0), (0, -1.3, 3.8)], [0.14, 0.15, 0.13, 0.14, 0.04], 6, CARVED)
    b.beam("timber", (0, -0.1, 2.7), (0, -0.7, 3.85), 0.1, 0.1, WOOD)
    for z in (0.5, 2.5, 3.2):
        b.box("metal", (-0.15, -0.15, z), (0.15, 0.15, z + 0.12), IRON)
    b.lamp(0, -0.95, 3.9, "glass", 0.25, 0.2)
    lamp_post(b, 3.2, y=-0.95)
    return b


# ================================================================ desert: mud plaster, copper domes, wind towers

SHADE = tuple(c * 0.85 for c in SAND)
DESERT = Style("stucco", SAND, "arch", {"trim": "stucco", "trim_tint": SHADE}, 0.85, 1.2, 0.75, "lancetdoor",
               {"trim": "stucco", "trim_tint": BLUE, "tint": (0.42, 0.55, 0.52)}, 1.6, 3.0, "stucco", SAND, 0.15, 0.3)
PALM = (1.2, 1.0, 0.85)


def lattice(b, x0, x1, y, z0, z1, out=0.85):
    """Timber window bay over the street."""
    f = y - out
    b.box("glass", (x0 + 0.1, f + 0.1, z0 + 0.5), (x1 - 0.1, y, z1 - 0.2), grey(0.7), skip="YzZ")
    b.box("timber", (x0, f, z0), (x1, y, z0 + 0.55), PALM, skip="Y")
    b.box("timber", (x0 - 0.1, f - 0.1, z1 - 0.2), (x1 + 0.1, y, z1), PALM, skip="Y")
    n = round((x1 - x0) / 0.2)
    for i in range(n + 1):
        x = x0 + 0.03 + i * (x1 - x0 - 0.06) / n
        b.box("timber", (x - 0.03, f, z0 + 0.5), (x + 0.03, f + 0.06, z1 - 0.2), PALM, skip="zZ")
    for i in range(int((z1 - z0 - 0.7) / 0.27)):
        z = z0 + 0.75 + i * 0.27
        b.box("timber", (x0, f - 0.01, z), (x1, f + 0.05, z + 0.05), PALM)
    for x in (x0 + 0.2, x1 - 0.2):
        b.beam("timber", (x, y, z0 - 0.7), (x, f + 0.15, z0), 0.13)


def wind_tower(b, x, y, z0, z1, w=1.0, tint=SAND, band=BLUE):
    taper(b, "stucco", (x - w - 0.15, y - w - 0.15), (x + w + 0.15, y + w + 0.15), z0, z1, 0.15, tint)
    b.box("stucco", (x - w - 0.1, y - w - 0.1, z1), (x + w + 0.1, y + w + 0.1, z1 + 0.22), band)
    for turn in range(4):
        with b.at(x, y, 0, turn * 90):
            b.face("metal", [(-w + 0.1, -w + 0.4, z1 + 0.2), (w - 0.1, -w + 0.4, z1 + 0.2), (w - 0.1, -w + 0.4, z1 + 2.3), (-w + 0.1, -w + 0.4, z1 + 2.3)], grey(0.06))
            b.box("stucco", (-w, -w, z1 + 0.22), (-w + 0.28, -w + 0.28, z1 + 2.3), tint, skip="zZ")
            if turn % 2:
                for i in (1, 2, 3):
                    q = -w + 2 * w * i / 4
                    b.box("stucco", (q - 0.07, -w, z1 + 0.22), (q + 0.07, -w + 0.4, z1 + 2.3), tint, skip="zZ")
            else:
                fan(b, (0, -w + 0.12, z1 + 1.25), (0, -1, 0), w * 0.7, 7)
    b.box("stucco", (x - w - 0.12, y - w - 0.12, z1 + 2.3), (x + w + 0.12, y + w + 0.12, z1 + 2.6), tint)


def portal(b, x, y, wide, g, top, door_top, out=0.5, tint=SAND, band=BLUE):
    """Tall framed doorway standing out of the wall, two painted bands and brass studs over a pointed arch."""
    with b.at(x - wide / 2, y - out):
        dw = wide * 0.66
        o = (wide / 2 - dw / 2, wide / 2 + dw / 2, g, door_top)
        painted(b, "stucco", wide, 0, top, [o], tint, 0.75)
        fill(b, "stucco", band, "lancetdoor", o, {**DESERT.do, "trim_tint": band})
        h = (top - door_top) * 0.24
        for z in (door_top + h * 0.7, door_top + h * 2.6):
            b.box("stucco", (0.15, -0.05, z), (wide - 0.15, 0, z + h), band, skip="Y")
        n = round(wide / 0.4)
        for i in range(n):
            q = 0.3 + i * (wide - 0.6) / (n - 1)
            b.box("metal", (q - 0.07, -0.08, door_top + h * 2.0), (q + 0.07, 0, door_top + h * 2.0 + 0.14), BRASS, skip="Y")
        b.box("stucco", (0, 0, top), (wide, out + 0.2, top + 0.25), tint, skip="z")
        for q, s in ((0, -1), (wide, 1)):
            f = [(q, 0, FOOT), (q, out, FOOT), (q, out, top), (q, 0, top)]
            b.face("stucco", f if s > 0 else f[::-1], tint)


def desert_home_1():
    """Lane house: two floors, a lattice bay, washing-line roof with a cone at each corner."""
    b = Build("", 131)
    x, y, T = 3.25, 4.2, (0.92, 0.76, 0.58)
    e = mass(b, DESERT, -x, -y, x, y, 0.3, (3.4, 3.0), ("D v", ". w"), ".", "w", tint=T)
    parapet(b, "stucco", T, -x, -y, x, y, e)
    beam_ends(b, -x + 0.2, x - 0.2, -y, e - 0.35, 0.8)
    lattice(b, -2.8, -0.7, -y, 4.2, 6.2)
    b.box("stucco", (-0.1, -y - 0.04, 0.3), (x, -y, 1.0), (0.16, 0.44, 0.36), skip="Y")
    b.slope("sack", ((0.2, 0.0, e + 2.1), (x - 0.2, 0.0, e + 2.1)), ((0.2, y - 0.3, e + 2.6), (x - 0.2, y - 0.3, e + 2.6)), 0.04, "sack", (0.30, 0.46, 0.62))
    for px in (0.3, x - 0.3):
        for py, h in ((0.1, 2.1), (y - 0.4, 2.6)):
            b.beam("timber", (px, py, e), (px, py, e + h), 0.1)
    tank(b, -1.8, 1.8, e, e + 1.6, 0.6, "metal", COPPER, COPPER, 2)
    riser(b, x - 0.25, -y - 0.12, 0.1, e - 0.6, 0.07)
    steps(b, -1.62, -y - 0.1, 0.3, 2.0, 2, "cutstone", (1.0, 0.88, 0.7), 0.15)
    b.bracket_lamp(-0.3, -y, 2.8, 0.5)
    jars(b, ((1.4, -y - 0.4), (2.0, -y - 0.4)), 0.0, TRIM)
    return b


def desert_home_2():
    """Beehive house: three plaster domes round a small walled yard."""
    b = Build("", 132)
    T = (0.94, 0.80, 0.62)
    b.box("stucco", (-5.0, -3.9, FOOT), (4.6, 4.2, 0.12), mul(T, 0.8), skip="z")
    for x, y, r, h in ((-2.4, 1.5, 2.4, 2.5), (2.4, 1.8, 2.1, 2.2), (-3.0, -2.0, 1.55, 1.9)):
        lathe(b, "stucco", x, y, [(r * 1.03, FOOT), (r, 0.0), (r * 0.97, h)], 18, T)
        lathe(b, "stucco", x, y, [(r * 0.97, h), (r * 0.9, h + r * 0.55), (r * 0.68, h + r * 1.15), (r * 0.36, h + r * 1.65), (r * 0.14, h + r * 1.85)], 18, T)
        b.cyl("metal", x, y, h + r * 1.8, h + r * 1.8 + 0.5, r * 0.15, sides=10, tint=COPPER)
        b.cyl("metal", x, y, h + r * 1.8 + 0.45, h + r * 1.8 + 0.8, r * 0.28, 0.03, 10, VERDIGRIS)
        for k in range(8):
            a = math.tau * k / 8 + 0.2
            d = Vector((math.cos(a), math.sin(a), 0))
            b.beam("timber", Vector((x, y, h + r * 0.3)) + d * r * 0.85, Vector((x, y, h + r * 0.3)) + d * r * 1.2, 0.11)
    with b.at(-2.4, 1.5):
        portal(b, 0, -2.1, 2.1, 0.12, 3.5, 2.6, 0.55, T)
    with b.at(2.4, 1.8 - 2.08):
        fill(b, "stucco", T, "arch", (-0.5, 0.5, 1.0, 2.1), DESERT.wo)
    # Yard wall and gate.
    for a, c in ((0.9, 4.6),):
        b.box("stucco", (a, -3.9, FOOT), (c, -3.6, 1.7), T, skip="z")
    b.box("stucco", (4.3, -3.6, FOOT), (4.6, 0.6, 1.7), T, skip="z")
    for x in (-1.1, 0.9):
        b.tube("stucco", [(x, -3.75, FOOT), (x, -3.75, 2.0), (x, -3.75, 2.7)], [0.32, 0.28, 0.03], 8, T)
    for i in range(5):
        b.box("timber", (-1.0 + i * 0.38, -3.8, 0.15), (-0.7 + i * 0.38, -3.72, 1.5 - 0.1 * abs(i - 2)), PALM)
    jars(b, ((3.7, -2.9), (3.1, -3.1), (3.8, -2.2)), 0.12, TRIM)
    b.lamp(-2.4, -1.35, 3.2)
    return b


def desert_shop():
    """Bazaar front: a deep awning over the counter, carpets, a small copper dome."""
    b = Build("", 133)
    x, y = 3.75, 4.3
    e = mass(b, DESERT, -x, -y, x, y, 0.3, (3.7, 2.8), ("S D", "w w w"), ".", "w")
    parapet(b, "stucco", SAND, -x, -y, x, y, e)
    beam_ends(b, -x + 0.2, x - 0.2, -y, e - 0.35, 0.75)
    awning(-x + 0.2, 0.15, -y, 3.75, (0.62, 0.20, 0.16), 6, 1.9)(b)
    b.box("stucco", (-x, -y - 0.05, 4.0), (x, -y, 4.4), BLUE, skip="Y")
    for i, t in enumerate(((0.55, 0.14, 0.12), (0.16, 0.30, 0.46), (0.62, 0.42, 0.14))):
        px = -x + 0.5 + i * 1.1
        b.box("sack", (px, -y - 0.5, 0.95), (px + 0.85, -y - 0.42, 1.75), t, along=UP)
        b.box("sack", (px + 0.12, -y - 0.52, 1.08), (px + 0.73, -y - 0.5, 1.62), mul(t, 1.7), along=UP)
    b.box("timber", (-x + 0.3, -y - 0.6, 0.0), (-0.1, -y, 0.95), PALM, skip="z")
    for i in range(6):
        px = -x + 0.6 + i * 0.52
        lathe(b, "metal", px, -y - 0.25, [(0.05, 0.95), (0.13, 1.08), (0.06, 1.28), (0.08, 1.34)], 8, BRASS if i % 2 else COPPER)
    b.cyl("stucco", -1.6, 1.4, e, e + 0.9, 1.75, sides=16, tint=SAND)
    dome(b, -1.6, 1.4, e + 0.85, 1.6)
    steps(b, 1.87, -y - 0.1, 0.3, 2.0, 2, "cutstone", (1.0, 0.88, 0.7), 0.15)
    sign(b, 3.45, -y, 4.9, "key", (0.12, 0.26, 0.38))
    b.bracket_lamp(0.55, -y, 3.1, 0.5)
    return b


def desert_inn():
    """Caravanserai: a great gate between round towers, galleries of arched rooms, a wind tower behind."""
    b = Build("", 134)
    x, y = 8.0, 5.4
    e = mass(b, DESERT, -x, -y, x, y, 0.3, (3.8, 3.2), (". . . . . .", "w w . . w w"), "w", "w")
    parapet(b, "stucco", SAND, -x, -y, x, y, e, cap=None)
    for s in (-1, 1):           # ground floor arcade each side of the gate
        x0, x1 = (-6.6, -2.2) if s < 0 else (2.2, 6.6)
        b.box("cutstone", (x0, -y - 1.7, FOOT), (x1, -y, 0.3), (1.0, 0.88, 0.7), skip="z")
        screen(b, "stucco", SAND, x0, x1, -y - 1.7, 0.3, 3.9, 2, 0.45, 0.5, 0.4, True, "stucco", BLUE)
        b.box("stucco", (x0, -y - 1.7, 3.8), (x1, -y, 4.1), SAND)
        b.rail_guard([(x0, -y - 1.6, 4.1), (x1, -y - 1.6, 4.1)], 0.95, BRONZE)
        for px in (x0 + 1.3, x1 - 1.3):
            with b.at(px, -y - 0.03):
                fill(b, "stucco", SAND, "arch", (-0.6, 0.6, 1.0, 2.9), {**DESERT.wo, "trim_tint": BLUE})
        lathe(b, "stucco", s * 7.6, -y - 0.6, [(1.75, FOOT), (1.6, 0.4), (1.35, e + 1.6)], 14, SAND)
        b.cyl("stucco", s * 7.6, -y - 0.6, e + 1.5, e + 1.8, 1.5, sides=14, tint=BLUE)
        dome(b, s * 7.6, -y - 0.6, e + 1.8, 1.3, sides=14, ribs=8)
        for z in (2.2, 5.4):
            with b.at(s * 7.6, -y - 0.6 - 1.5):
                b.box("glass", (-0.18, -0.03, z), (0.18, 0.1, z + 1.1), skip="Y")
                b.box("stucco", (-0.3, -0.08, z + 1.1), (0.3, 0.1, z + 1.25), SHADE)
                b.box("stucco", (-0.3, -0.08, z - 0.15), (0.3, 0.1, z), SHADE)
        b.lamp(s * 4.4, -y - 1.9, 3.5)
        b.beam("metal", (s * 4.4, -y - 1.7, 3.5), (s * 4.4, -y - 2.0, 3.5), 0.06, 0.06, IRON)
    portal(b, 0, -y, 4.3, 0.3, 8.6, 5.6, 1.0)
    beam_ends(b, -6.2, -2.4, -y, e - 0.35, 0.8)
    beam_ends(b, 2.4, 6.2, -y, e - 0.35, 0.8)
    steps(b, 0, -y - 1.1, 0.3, 4.0, 2, "cutstone", (1.0, 0.88, 0.7), 0.15)
    wind_tower(b, 4.6, 2.6, e, e + 3.2, 1.05)
    b.cyl("stucco", -4.0, 1.6, e, e + 0.9, 2.3, sides=20, tint=SAND)
    dome(b, -4.0, 1.6, e + 0.85, 2.15)
    b.slope("sack", ((-1.4, -1.5, e + 2.2), (2.6, -1.5, e + 2.2)), ((-1.4, 1.8, e + 2.7), (2.6, 1.8, e + 2.7)), 0.04, "sack", (0.95, 0.42, 0.28))
    for px in (-1.3, 2.5):
        for py, h in ((-1.4, 2.2), (1.7, 2.7)):
            b.beam("timber", (px, py, e), (px, py, e + h), 0.1)
    # Coffee pot over the gate.
    b.beam("metal", (0, -y - 1.0, 7.9), (0, -y - 2.3, 7.9), 0.08, 0.08, IRON)
    lathe(b, "metal", 0, -y - 2.0, [(0.38, 6.6), (0.42, 6.75), (0.2, 7.2), (0.24, 7.4), (0.05, 7.7), (0.03, 7.9)], 12, BRASS)
    b.tube("metal", [(0.3, -y - 2.0, 6.9), (0.6, -y - 2.0, 7.05), (0.72, -y - 2.0, 7.4)], [0.09, 0.06, 0.03], 7, BRASS)
    return b


def desert_forge():
    """Pointed arches and a pierced smoke dome over the fire; a kiln bakes beside it."""
    b = Build("", 135)
    x, y, e = 5.0, 4.4, 4.0
    b.box("cutstone", (-x - 0.1, -y - 0.1, FOOT), (x + 0.1, y + 0.1, 0.22), (0.9, 0.78, 0.62), skip="z")
    shell(b, "stucco", SAND, -x, -y, x, y, 0.22, e, "xXY", 0.45)
    screen(b, "stucco", SAND, -x, x, -y, 0.22, e, 3, 0.6, 0.5, 0.5, True, "stucco", BLUE)
    b.face("stucco", [(-x, y, e - 0.05), (x, y, e - 0.05), (x, -y, e - 0.05), (-x, -y, e - 0.05)], mul(SAND, 0.4))
    parapet(b, "stucco", SAND, -x, -y, x, y, e)
    hearth(b, -1.8, 2.4, 0.22, "stucco", SHADE)
    lathe(b, "stucco", -1.8, 2.2, [(1.5, 2.2), (1.4, e + 0.1)], 14, mul(SAND, 0.7))
    b.cyl("stucco", -1.8, 1.4, e, e + 1.0, 2.3, sides=18, tint=SAND)
    dome(b, -1.8, 1.4, e + 0.95, 2.2, "stucco", SAND, None, 18, False)
    for k in range(8):
        a = math.tau * k / 8
        stack(b, -1.8 + math.cos(a) * 1.55, 1.4 + math.sin(a) * 1.55, e + 1.9, e + 3.1, 0.1, COPPER) if k % 2 else None
    stack(b, -1.8, 1.4, e + 3.6, e + 6.2, 0.36, COPPER)
    anvil(b, 0.8, 0.0, 0.22)
    trough(b, 2.6, 3.0, 0.22)
    beam_ends(b, -x + 0.2, x - 0.2, -y, e - 0.25, 0.9)
    # Kiln.
    kx = x + 1.9
    lathe(b, "stucco", kx, 0.6, [(1.7, FOOT), (1.65, 0.6), (1.5, 1.8), (1.0, 3.0), (0.5, 3.7), (0.45, 4.6)], 16, (0.80, 0.48, 0.34))
    for z in (0.9, 2.2):
        b.cyl("metal", kx, 0.6, z, z + 0.14, 1.68 if z < 1 else 1.42, sides=16, tint=IRON)
    with b.at(kx, 0.6 - 1.6):
        b.box("metal", (-0.5, -0.12, 0.3), (0.5, 0.2, 1.3), IRON)
        b.box("molten", (-0.36, -0.14, 0.42), (0.36, -0.12, 1.05))
        b.light("amber", 0, -0.8, 1.0, 6)
    sign(b, -x + 0.3, -y, 3.3, "anvil", BLACK)
    b.bracket_lamp(1.62, -y, 3.2, 0.5)
    return b


def desert_hall():
    """Palace of the council: a great ribbed dome on a drum, a tall gate, four slim towers with turbines."""
    b = Build("", 136)
    x, y, g = 7.5, 7.0, 0.9
    T = (0.95, 0.82, 0.64)
    for k in range(3):
        b.box("cutstone", (-x - 2.2 + k * 0.5, -y - 2.4 + k * 0.5, FOOT), (x + 2.2 - k * 0.5, y + 1.2 - k * 0.3, g * (k + 1) / 3), (1.0, 0.88, 0.7), skip="z")
    S = Style("stucco", T, "arch", {"trim": "stucco", "trim_tint": BLUE}, 1.3, 1.4, 1.2, base="stucco", base_tint=T)
    e = mass(b, S, -x, -y, x, y, g, (6.6,), "w w . . w w", "w", "w", foot=False)
    parapet(b, "stucco", T, -x, -y, x, y, e, 0.9)
    for z in (e - 0.75,):
        b.box("stucco", (-x - 0.05, -y - 0.05, z), (x + 0.05, y + 0.05, z + 0.4), BLUE)
    portal(b, 0, -y, 5.6, g, 10.2, 7.0, 1.2, T)
    for s in (-1, 1):
        b.tube("stucco", [(s * 2.8, -y - 0.9, FOOT), (s * 2.8, -y - 0.9, 10.9), (s * 2.8, -y - 0.9, 12.0)], [0.5, 0.42, 0.04], 10, T)
        b.lamp(s * 2.1, -y - 1.9, 5.6, "glass", 0.4, 0.24)
        b.beam("metal", (s * 2.1, -y - 1.2, 5.6), (s * 2.1, -y - 2.0, 5.6), 0.07, 0.07, IRON)
    # Drum with lit slots, dome.
    b.cyl("stucco", 0, 0.8, e, e + 1.2, 5.3, sides=24, tint=T)
    lathe(b, "stucco", 0, 0.8, [(4.7, e + 1.2), (4.7, e + 3.6)], 24, T)
    for i in range(16):
        a = math.tau * i / 16
        with b.at(4.68 * math.cos(a), 0.8 + 4.68 * math.sin(a), 0, math.degrees(a) + 90):
            b.box("glass", (-0.3, -0.06, e + 1.6), (0.3, 0.0, e + 3.0), skip="Y")
            b.box("stucco", (-0.85, -0.14, e + 1.2), (-0.5, 0.05, e + 3.5), BLUE)
    b.cyl("metal", 0, 0.8, e + 3.5, e + 3.75, 5.0, sides=24, tint=BRASS)
    dome(b, 0, 0.8, e + 3.75, 4.75, sides=28, ribs=16)
    b.light("amber", 0, -4.4, e + 2.4, 9)
    # Towers.
    for sx in (-1, 1):
        for sy in (-1, 1):
            tx, ty, h = sx * (x + 0.2), sy * (y - 0.4), 15.5 if sy < 0 else 13.0
            lathe(b, "stucco", tx, ty, [(1.3, FOOT), (1.2, 0.6), (0.95, h)], 12, T)
            for z in (e + 1.5, h - 0.3):
                b.cyl("stucco", tx, ty, z, z + 0.35, 1.2, sides=12, tint=BLUE)
            for i in range(6):
                a = math.tau * i / 6
                b.cyl("stucco", tx + 0.75 * math.cos(a), ty + 0.75 * math.sin(a), h, h + 1.7, 0.12, sides=6, tint=T)
            fan(b, (tx, ty, h + 0.85), (0, -1, 0), 0.62, 6, COPPER)
            b.cyl("stucco", tx, ty, h + 1.7, h + 1.9, 1.05, sides=12, tint=T)
            dome(b, tx, ty, h + 1.9, 0.9, sides=12, ribs=6)
        riser(b, sx * (x + 0.14), 0.0, 0.1, e - 0.9, 0.12, COPPER, 5)
    steps(b, 0, -y - 1.4, g, 5.6, 5, "cutstone", (1.0, 0.88, 0.7), 0.18, 0.42)
    return b


def desert_store():
    """Granary: three plaster vaults side by side, a ramp to each door, copper vents."""
    b = Build("", 137)
    w, y, wall = 4.4, 5.6, 2.6
    b.box("stucco", (-1.5 * w - 0.2, -y - 0.2, FOOT), (1.5 * w + 0.2, y + 0.2, 0.3), SHADE, skip="z")
    n = 10
    for k in (-1, 0, 1):
        T = b.tone(SAND, 0.06)
        cx = k * w
        r = w / 2
        ring = [(cx + r * math.cos(math.pi * i / n), wall + 1.25 * r * math.sin(math.pi * i / n)) for i in range(n + 1)]
        for (xa, za), (xb, zb) in zip(ring, ring[1:]):
            b.face("stucco", [(xa, -y, za), (xa, y, za), (xb, y, zb), (xb, -y, zb)], T, (0, 1, 0), smooth=True)
        for s in (-1, 1):
            f = [(cx - r, s * y, wall)] + [(px, s * y, pz) for px, pz in ring[-2:0:-1]] + [(cx + r, s * y, wall)]
            b.face("stucco", f[::-1] if s < 0 else f, T)
        storey(b, "stucco", (cx - r, -y), (cx + r, y), 0.3, wall, [("gate", (r - 0.95, r + 0.95, 0.3, 2.45), {"tint": (0.42, 0.55, 0.52)})], [], [], [], T)
        with b.at(cx, -y - 0.02):
            b.box("glass", (-0.4, -0.02, wall + 0.75), (0.4, 0, wall + 1.35), skip="Y")
            b.box("stucco", (-1.5, -0.1, wall + 0.1), (1.5, 0, wall + 0.42), BLUE, skip="Y")
        for py in (-3.2, 0.0, 3.2):
            stack(b, cx, py, wall + r * 1.2, wall + r * 1.25 + 1.3, 0.22, COPPER)
        b.slope("cutstone", ((cx - 1.1, -y - 1.6, 0.0), (cx + 1.1, -y - 1.6, 0.0)), ((cx - 1.1, -y - 0.2, 0.3), (cx + 1.1, -y - 0.2, 0.3)), 0.05, "cutstone", (1.0, 0.88, 0.7))
        for s in (-1, 1):
            b.tube("stucco", [(cx + s * r, -y, FOOT), (cx + s * r, -y, wall + 0.5), (cx + s * r, -y, wall + 1.3)], [0.42, 0.36, 0.04], 8, T)
    for px in (-w / 2, w / 2):
        b.lamp(px, -y - 0.62, 2.7)
        b.beam("metal", (px, -y - 0.2, 2.72), (px, -y - 0.7, 2.72), 0.05, 0.05, IRON)
    jars(b, ((-w / 2 - 0.35, -y - 0.75), (w / 2 + 0.4, -y - 0.8), (w * 1.5 + 0.1, -y - 0.8)), 0.0, TRIM)
    return b


def desert_well():
    """Star-shaped tiled pool, a turbine-driven copper pump under a small dome on eight pillars."""
    b = Build("", 138)
    P = (1.0, 0.88, 0.7)
    b.cyl("cutstone", 0, 0, FOOT, 0.16, 5.2, sides=16, tint=P)
    for turn in (0, 45):
        with b.at(0, 0, 0, turn):
            b.box("cutstone", (-3.2, -3.2, FOOT), (3.2, 3.2, 0.32 + turn * 0.0004), P, skip="z")
            for q in range(4):
                with b.at(0, 0, 0, q * 90):
                    b.box("stucco", (-3.0, -3.0, 0.3), (3.0, -2.7, 0.8), BLUE)
                    b.box("cutstone", (-3.1, -3.1, 0.8), (3.1, -2.6, 0.92), P)
    pool(b, 3.4, 0.6, 16)
    b.cyl("cutstone", 0, 0, 0.3, 1.0, 1.9, sides=8, tint=P)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        b.cyl("stucco", 1.6 * math.cos(a), 1.6 * math.sin(a), 1.0, 3.6, 0.16, 0.14, 8, SAND)
        b.cyl("stucco", 1.6 * math.cos(a), 1.6 * math.sin(a), 3.3, 3.6, 0.15, 0.26, 8, BLUE)
    b.cyl("stucco", 0, 0, 3.6, 4.1, 1.95, sides=16, tint=SAND)
    b.cyl("metal", 0, 0, 4.05, 4.2, 2.05, sides=16, tint=BRASS)
    dome(b, 0, 0, 4.2, 1.9, sides=20, ribs=8)
    lathe(b, "metal", 0, 0, [(0.5, 1.0), (0.55, 1.4), (0.3, 1.7), (0.22, 2.6), (0.4, 2.8), (0.1, 3.1)], 12, COPPER)
    for i in range(4):
        with b.at(0, 0, 0, i * 90 + 45):
            b.tube("metal", [(0.3, 0, 1.5), (1.4, 0, 1.6), (2.0, 0, 1.45)], 0.08, 8, COPPER)
            b.tube("water", [(2.0, 0, 1.4), (2.2, 0, 1.1), (2.28, 0, 0.6)], 0.05, 6, (1.0, 1.0, 1.0))
    b.light("amber", 0, 0, 3.0, 10)
    return b


def desert_lamp():
    b = Build("", 139)
    lathe(b, "stucco", 0, 0, [(0.4, -0.4), (0.38, 0.5), (0.24, 0.7), (0.17, 2.6), (0.3, 2.75)], 8, SAND)
    b.cyl("stucco", 0, 0, 2.2, 2.4, 0.24, sides=8, tint=BLUE)
    b.cyl("metal", 0, 0, 2.75, 2.85, 0.36, sides=8, tint=BRASS)
    lathe(b, "glass", 0, 0, [(0.2, 2.85), (0.24, 3.3)], 8)
    for i in range(8):
        a = math.tau * i / 8
        b.beam("metal", (0.25 * math.cos(a), 0.25 * math.sin(a), 2.85), (0.27 * math.cos(a), 0.27 * math.sin(a), 3.35), 0.035, 0.035, BRASS)
    dome(b, 0, 0, 3.35, 0.36, sides=12, tip=False, ribs=0)
    b.cyl("metal", 0, 0, 3.8, 4.2, 0.04, 0.01, 6, BRASS)
    lamp_post(b, 3.5)
    return b


# ================================================================ stepped: cut stone, painted bands, sun gears

CUT = (0.92, 0.84, 0.72)
JADE = (0.18, 0.46, 0.38)
STONE_W = {"sill": "cutstone", "lintel": "cutstone", "cols": 1, "rows": 2}
STEPPED = Style("cutstone", CUT, "win", STONE_W, 0.75, 1.1, 0.75, "gate", {"tint": (0.62, 0.42, 0.3), "leaves": 2}, 1.7, 2.5, "cutstone", CUT, 0.2, 0.6)


def slab(b, x0, y0, x1, y1, z, out=0.4, band=OXBLOOD, frets=True, h=0.75):
    """Painted band with stepped frets, and the heavy roof slab over it. Returns its top."""
    b.box("stucco", (x0 - 0.12, y0 - 0.12, z), (x1 + 0.12, y1 + 0.12, z + h), band)
    if frets:
        for turn, half, dist, mid in ((0, (x1 - x0) / 2, -y0, (x0 + x1) / 2), (90, (y1 - y0) / 2, x1, (y0 + y1) / 2), (180, (x1 - x0) / 2, y1, -(x0 + x1) / 2), (270, (y1 - y0) / 2, -x0, -(y0 + y1) / 2)):
            n = max(2, round(2 * half / 1.4))
            with b.at(0, 0, 0, turn):
                for i in range(n):
                    c = mid - half + (i + 0.5) * 2 * half / n
                    for k, (w, q) in enumerate(((0.5, 0.36), (0.26, 0.62))):
                        b.box("cutstone", (c - w, -dist - 0.2 - k * 0.03, z + 0.12), (c + w, -dist - 0.12, z + q * h / 0.75), CUT, skip="Y")
    b.box("cutstone", (x0 - out, y0 - out, z + h), (x1 + out, y1 + out, z + h + 0.32), CUT)
    return z + h + 0.32


def plinth(b, x0, y0, x1, y1, tiers, band=OXBLOOD, step=0.7):
    """Stepped platform under a building; tiers: heights of each step's top, outermost first."""
    n = len(tiers)
    for i, top in enumerate(tiers):
        o = step * (n - i)
        low = FOOT if i == 0 else tiers[i - 1]
        taper(b, "cutstone", (x0 - o, y0 - o), (x1 + o, y1 + o), low, top, 0.12, CUT)
        b.box("stucco", (x0 - o + 0.05, y0 - o + 0.05, top - 0.2), (x1 + o - 0.05, y1 + o - 0.05, top - 0.03), band)


def sun_gear(b, x, y, z, r=1.0):
    disc(b, "molten", x, y - 0.04, z, r * 0.45)
    cog(b, x, y - 0.14, z, r, COPPER, 18, 8, 0.16)
    cog(b, x, y - 0.24, z, r * 0.5, BRASS, 12, 6, 0.1)
    for i in range(12):
        d = Vector((math.cos(math.tau * i / 12), 0, math.sin(math.tau * i / 12)))
        c = Vector((x, y - 0.14, z))
        b.beam("metal", c + d * r, c + d * r * (1.36 if i % 2 else 1.18), 0.07, 0.1, COPPER)


def comb(b, x, y, z, w, n=3, band=(OXBLOOD, BLUE), d=0.6, h=0.55):
    """Stepped crest on a roof."""
    for k in range(n):
        q = w * (1 - k / n)
        b.box("cutstone", (x - q, y, z + k * h), (x + q, y + d, z + (k + 1) * h), CUT, skip="z")
        b.box("stucco", (x - q + 0.15, y - 0.05, z + k * h + 0.12), (x + q - 0.15, y, z + (k + 1) * h - 0.12), band[k % 2], skip="Y")


def stepped_home_1():
    """Small slab-roofed house on one step, a jade band, a mask-less crest."""
    b = Build("", 141)
    x, y = 3.0, 3.4
    plinth(b, -x, -y, x, y, (0.6,), JADE)
    e = mass(b, STEPPED, -x, -y, x, y, 0.6, (2.9,), "w D", "w", "w", foot=False)
    t = slab(b, -x, -y, x, y, e, band=JADE)
    comb(b, 0, 0.0, t, 1.5, 2, (JADE, OXBLOOD))
    steps(b, 1.5, -y - 0.55, 0.6, 1.9, 3, "cutstone", CUT, 0.2)
    b.box("cutstone", (0.35, -y - 0.22, 3.1), (2.65, -y, 3.4), CUT)
    stack(b, -2.2, 2.4, t, t + 1.7, 0.2, COPPER)
    b.bracket_lamp(0.2, -y, 2.9, 0.5)
    lathe(b, "claytile", -2.4, -y - 1.1, [(0.2, 0), (0.36, 0.4), (0.28, 0.65)], 10)
    tuft(b, -2.4, -y - 1.1, 0.6, 10, 0.9, (0.24, 0.42, 0.16))
    return b


def stepped_home_2():
    """Two blocks at a corner, the higher one with a roof terrace and awning."""
    b = Build("", 142)
    plinth(b, -4.4, -3.2, 4.4, 3.4, (0.45, 0.9), OXBLOOD, 0.6)
    e = mass(b, STEPPED, -4.4, -1.0, 4.4, 3.4, 0.9, (2.8,), ". . w", "w", "w", foot=False)
    t = slab(b, -4.4, -1.0, 4.4, 3.4, e, 0.3)
    u = mass(b, STEPPED, -4.4, -3.2, -0.2, 3.0, 0.9, (3.0, 2.6), ("w D", "w w"), ("w", "w"), "w", left="w", foot=False)
    t2 = slab(b, -4.4, -3.2, -0.2, 3.0, u, 0.35, BLUE)
    comb(b, -2.3, 0.4, t2, 1.6, 3)
    b.rail_guard([(0.1, -1.1, t), (4.5, -1.1, t), (4.5, 3.4, t)], 0.95, COPPER)
    b.slope("sack", ((0.4, -0.7, t + 2.0), (4.2, -0.7, t + 2.0)), ((0.4, 2.6, t + 2.4), (4.2, 2.6, t + 2.4)), 0.04, "sack", (0.25, 0.48, 0.42))
    for px in (0.5, 4.1):
        for py, h in ((-0.6, 2.0), (2.5, 2.4)):
            b.beam("timber", (px, py, t), (px, py, t + h), 0.1)
    steps(b, -1.25, -4.2, 0.9, 1.9, 4, "cutstone", CUT, 0.22)
    tank(b, 3.4, -2.0, 0.9, 2.9, 0.55, "metal", COPPER, COPPER)
    b.tube("metal", [(3.4, -2.0, 3.1), (3.4, -2.0, 3.4), (3.4, -1.0, 3.4)], 0.07, 7, COPPER)
    b.bracket_lamp(-2.35, -3.2, 3.2, 0.5)
    jars(b, ((1.0, -1.7), (1.7, -1.6), (2.2, -2.3)), 0.9)
    return b


def stepped_shop():
    """Goldworker's shop: wide counter between leaning piers, feathered awning, a small sun gear."""
    b = Build("", 143)
    x, y = 3.9, 3.8
    plinth(b, -x, -y, x, y, (0.5,), OXBLOOD, 0.6)
    e = mass(b, STEPPED, -x, -y, x, y, 0.5, (3.3,), "S D", "w", "w", foot=False)
    for px in (-x, x):
        for py in (-y, y):
            taper(b, "cutstone", (px - 0.45, py - 0.45), (px + 0.45, py + 0.45), 0.5, e, 0.1, CUT)
    t = slab(b, -x, -y, x, y, e, 0.55)
    u = mass(b, STEPPED, -2.4, -1.6, 2.4, 2.6, t, (2.6,), "w . w", "w", "w", foot=False, tint=OXBLOOD, wall="stucco")
    t2 = slab(b, -2.4, -1.6, 2.4, 2.6, u, 0.25, BLUE, False, 0.35)
    comb(b, 0, 0.3, t2, 1.7, 3)
    sun_gear(b, 0, -1.6, t + 1.35, 0.8)
    awning(-x + 0.6, 0.0, -y, 3.55, (0.18, 0.42, 0.36), 6, 1.6)(b)
    steps(b, 1.95, -y - 0.5, 0.5, 2.1, 3, "cutstone", CUT, 0.18)
    for i in range(5):
        lathe(b, "metal", -3.0 + i * 0.6, -y - 0.35, [(0.12, 1.3), (0.16, 1.42), (0.05, 1.6)], 8, BRASS)
    b.box("cutstone", (-3.4, -y - 0.6, 0.4), (-0.3, -y, 1.3), CUT, skip="z")
    b.bracket_lamp(0.4, -y, 3.1, 0.5)
    stack(b, 3.0, 2.6, t, t + 2.2, 0.22, COPPER)
    return b


def stepped_inn():
    """Travellers' house: three blocks rising to the middle, a pillared porch, bowls of fire at the stair."""
    b = Build("", 144)
    plinth(b, -8.0, -4.6, 8.0, 4.8, (0.5, 1.0), OXBLOOD, 0.7)
    g = 1.0
    for s in (-1, 1):
        x0, x1 = (-8.0, -3.4) if s < 0 else (3.4, 8.0)
        e = mass(b, STEPPED, x0, -4.6, x1, 4.8, g, (3.2, 2.8), ("w w", "w w"), "w", "w", foot=False)
        t = slab(b, x0, -4.6, x1, 4.8, e, 0.4, BLUE)
        comb(b, (x0 + x1) / 2, 0.0, t, 1.7, 3)
        b.box("cutstone", (x0 - 0.12, -4.72, 4.1), (x1 + 0.12, 4.92, 4.35), CUT)
        b.bracket_lamp(s * 5.7, -4.6, 3.6, 0.6)
    e = mass(b, STEPPED, -3.4, -2.6, 3.4, 4.6, g, (3.4, 3.0, 2.6), ("w D w", "w . w", "w . w"), ".", "w", foot=False)
    t = slab(b, -3.4, -2.6, 3.4, 4.6, e)
    comb(b, 0, 0.6, t, 2.6, 4)
    sun_gear(b, 0, -2.6, 8.7, 1.25)
    b.light("amber", 0, -4.0, 8.7, 8)
    for px in (-2.7, -1.1, 1.1, 2.7):       # porch pillars, square and banded
        taper(b, "cutstone", (px - 0.32, -4.5), (px + 0.32, -3.86), g, 4.2, 0.05, CUT)
        for z in (1.5, 3.4):
            b.box("stucco", (px - 0.33, -4.52, z), (px + 0.33, -3.84, z + 0.3), JADE)
    b.box("cutstone", (-3.4, -4.7, 4.2), (3.4, -2.6, 4.6), CUT)
    b.rail_guard([(-3.4, -4.6, 4.6), (3.4, -4.6, 4.6)], 0.95, COPPER)
    b.lamp(0, -3.7, 4.2)
    steps(b, 0, -5.5, g, 3.4, 5, "cutstone", CUT, 0.2)
    for s in (-1, 1):
        b.box("cutstone", (s * 2.3 - 0.45, -7.1, FOOT), (s * 2.3 + 0.45, -5.4, 0.8), CUT, skip="z")
        fire_bowl(b, s * 2.3, -6.4, 0.8, 0.46)
    # A gourd cup for a sign.
    b.beam("metal", (0, -4.7, 5.9), (0, -5.9, 5.9), 0.07, 0.07, IRON)
    b.beam("metal", (0, -4.7, 4.6), (0, -4.7, 5.95), 0.07, 0.07, IRON)
    lathe(b, "metal", 0, -5.7, [(0.1, 4.95), (0.34, 5.15), (0.3, 5.4), (0.14, 5.55), (0.2, 5.7), (0.02, 5.9)], 12, COPPER)
    return b


def stepped_forge():
    """Open pillared floor under a smoking stepped stack, the fire at its heart."""
    b = Build("", 145)
    x, y, e = 5.0, 4.2, 3.9
    plinth(b, -x, -y, x, y, (0.4,), OXBLOOD, 0.6)
    shell(b, "cutstone", CUT, -x, -y, x, y, 0.4, e, "Y", 0.5)
    shell(b, "cutstone", CUT, -x, 0.6, x, y, 0.4, e, "xX", 0.5)
    for px in (-x + 0.4, -1.7, 1.7, x - 0.4):
        taper(b, "cutstone", (px - 0.42, -y), (px + 0.42, -y + 0.84), 0.4, e, 0.08, CUT)
        b.box("stucco", (px - 0.42, -y - 0.02, 2.9), (px + 0.42, -y + 0.86, 3.25), OXBLOOD)
    b.face("cutstone", [(-x, y, e), (x, y, e), (x, -y, e), (-x, -y, e)], grey(0.35))
    t = slab(b, -x, -y, x, y, e)
    hearth(b, 0, 2.2, 0.4, "cutstone", CUT, 1.5)
    for k, (w, h) in enumerate(((2.6, 1.0), (1.95, 1.0), (1.35, 1.1), (0.85, 1.3))):
        z = t + sum(v[1] for v in ((2.6, 1.0), (1.95, 1.0), (1.35, 1.1), (0.85, 1.3))[:k])
        taper(b, "cutstone", (-w, 1.6 - w), (w, 1.6 + w), z, z + h, 0.1, CUT)
        b.box("stucco", (-w + 0.04, 1.6 - w + 0.04, z + h - 0.24), (w - 0.04, 1.6 + w - 0.04, z + h - 0.06), (OXBLOOD, BLUE)[k % 2])
    b.cyl("molten", 0, 1.6, t + 4.35, t + 4.45, 0.5, sides=12)
    b.light("amber", 0, 1.6, t + 5.4, 7)
    lathe(b, "cutstone", 0, 2.2, [(1.4, 2.4), (1.1, e)], 10, mul(CUT, 0.7))
    anvil(b, -1.6, -0.6, 0.4)
    trough(b, 2.6, 2.6, 0.4)
    sun_gear(b, 0, -y - 0.1, e + 0.42, 0.55)
    for s in (-1, 1):
        tank(b, s * (x - 1.0), 2.6, t, t + 1.8, 0.55, "metal", COPPER, COPPER, 2)
        b.tube("metal", [(s * (x - 1.0), 2.0, t + 1.0), (s * 2.0, 1.6, t + 1.0)], 0.09, 8, COPPER)
        b.lamp(s * 3.2, -y + 0.5, e)
    sign(b, x - 0.3, -y, 2.7, "anvil", BLACK)
    return b


def stepped_hall():
    """Step pyramid of the council: four terraces, one great stair, a shrine with the sun gear turning on top."""
    b = Build("", 146)
    tiers = ((11.0, 0, 2.6), (9.0, 2.6, 5.2), (7.0, 5.2, 7.8), (5.2, 7.8, 10.2))
    for i, (r, z0, z1) in enumerate(tiers):
        taper(b, "cutstone", (-r, -r), (r, r), FOOT if i == 0 else z0, z1, 0.45 if i else 0.75, CUT)
        q = r - 0.32
        band = (OXBLOOD, BLUE, OXBLOOD, JADE)[i]
        b.box("stucco", (-q, -q, z1 - 0.75), (q, q, z1 - 0.3), band)
        b.box("cutstone", (-q - 0.12, -q - 0.12, z1 - 0.28), (q + 0.12, q + 0.12, z1 + 0.05), CUT)
        n = round(q / 0.9)
        for turn in range(4):
            with b.at(0, 0, 0, turn * 90):
                for k in range(n):
                    x = -q + (k + 0.5) * 2 * q / n
                    if turn == 0 and abs(x) < 3.0:
                        continue
                    b.box("cutstone", (x - 0.35, -q - 0.1, z1 - 0.68), (x + 0.35, -q, z1 - 0.48), CUT, skip="Y")
                    b.box("cutstone", (x - 0.15, -q - 0.12, z1 - 0.48), (x + 0.15, -q, z1 - 0.34), CUT, skip="Y")
                if i == 0 and turn != 2:
                    for s in (-1, 1):       # doors into the base
                        with b.at(s * 6.6, -10.62):
                            b.box("cutstone", (-1.3, -0.35, 0), (1.3, 0.5, 2.2), CUT, skip="z")
                            b.box("plank", (-0.75, -0.4, 0.05), (0.75, -0.34, 1.8), (0.62, 0.42, 0.3))
                            b.box("glass", (-0.75, -0.4, 1.82), (0.75, -0.34, 2.0))
    # Stair up the front. Its treads run as one ramp for the feet to follow.
    top, run_ = 10.2, 9.6
    n = 34
    y1 = -4.75
    for i in range(n):
        z = top * (i + 1) / n
        ya = y1 - run_ * (n - i) / n
        b.box("cutstone", (-1.9, ya, FOOT if i == 0 else z - top / n - 0.35), (1.9, y1 if i > n - 3 else ya + run_ * 2.2 / n, z), CUT, skip="z", spread=0.05)
    for s in (-1, 1):
        x0, x1 = s * 1.9, s * 2.7
        a, c = min(x0, x1), max(x0, x1)
        p = [(y1 - run_ - 0.8, 0.0), (y1 - run_ - 0.8, 0.9), (y1, top + 0.7), (y1, 0.0)]
        for x, k in ((a, -1), (c, 1)):
            f = [(x, yy, z) for yy, z in p]
            b.face("cutstone", f if k < 0 else f[::-1], CUT) if k < 0 else b.face("cutstone", f[::-1], CUT)
        for (ya, za), (yb, zb) in zip(p[:2], p[1:3]):
            b.face("stucco" if za > 0.5 else "cutstone", [(a, ya, za), (c, ya, za), (c, yb, zb), (a, yb, zb)], OXBLOOD if za > 0.5 else CUT)
        b.box("cutstone", (a, y1 - run_ - 0.8, FOOT), (c, y1, 0.0), CUT)
        fire_bowl(b, s * 3.6, y1 - run_ - 0.3, 0.9, 0.6)
        b.box("cutstone", (s * 3.6 - 0.6, y1 - run_ - 0.9, FOOT), (s * 3.6 + 0.6, y1 - run_ + 0.3, 0.9), CUT, skip="z")
        fire_bowl(b, s * 3.5, -4.4, 10.2, 0.45)
        riser(b, s * 3.0, -4.9, 7.8, 10.4, 0.12, COPPER, 3)
        cog(b, s * 4.4, -8.95, 4.0, 0.8, COPPER, 14, 6, 0.16)
    # Shrine.
    g = 10.2
    big = Style("cutstone", CUT, "win", STONE_W, 0.8, 1.4, 0.9, "gate", {"tint": (0.62, 0.42, 0.3), "leaves": 2}, 2.2, 3.0)
    e = mass(b, big, -4.0, -3.2, 4.0, 3.6, g, (4.0,), "w D w", "w", "w", foot=False)
    t = slab(b, -4.0, -3.2, 4.0, 3.6, e, 0.55, h=1.0)
    comb(b, 0, 0.0, t, 3.4, 5, h=0.8, d=0.8)
    sun_gear(b, 0, -0.05, t + 1.9, 1.7)
    b.light("amber", 0, -1.8, t + 1.9, 14)
    for s in (-1, 1):
        stack(b, s * 3.2, 2.6, t, t + 3.0, 0.3, COPPER)
        tank(b, s * 6.0, 3.0, 7.8, 10.2, 0.7, "metal", COPPER, COPPER)
    return b


def stepped_store():
    """Storehouse: a long corbelled block with leaning walls and three square doors."""
    b = Build("", 147)
    x, y = 6.6, 4.2
    plinth(b, -x, -y, x, y, (0.35,), OXBLOOD, 0.5)
    e = mass(b, STEPPED, -x, -y, x, y, 0.35, (3.6,), "G v G v G", "v", "v", foot=False)
    for px in (-x, -2.65, 2.65, x):
        for py in (-y, y):
            taper(b, "cutstone", (px - 0.5, py - 0.55), (px + 0.5, py + 0.55), 0.35, e, 0.12, CUT)
    t = slab(b, -x, -y, x, y, e, 0.6)
    for k in range(3):          # vault mounting in steps
        w, d = x - 0.6 - k * 0.55, y - 0.4 - k * 1.05
        taper(b, "cutstone", (-w, -d), (w, d), t + k * 0.75, t + (k + 1) * 0.75, 0.1, CUT)
        b.box("stucco", (-w + 0.04, -d + 0.04, t + (k + 1) * 0.75 - 0.2), (w - 0.04, d - 0.04, t + (k + 1) * 0.75 - 0.05), (BLUE, OXBLOOD, JADE)[k])
    for px in (-3.0, 0, 3.0):
        stack(b, px, 0, t + 2.2, t + 3.6, 0.24, COPPER)
    for px in (-1.35, 1.35):
        b.bracket_lamp(px * 1.95, -y - 0.45, 3.2, 0.45)
    crate(b, -1.4, -y - 0.9, 0.38, 12)
    crate(b, 1.3, -y - 0.9, 0.34, -8)
    return b


def stepped_well():
    """Sunken square pool with stepped rims, four sun pillars, a copper serpent pouring into it."""
    b = Build("", 148)
    for i, (r, z) in enumerate(((5.0, 0.2), (4.4, 0.45))):
        taper(b, "cutstone", (-r, -r), (r, r), FOOT, z, 0.06, CUT)
    for turn in range(4):
        with b.at(0, 0, 0, turn * 90):
            b.box("cutstone", (-3.4, -3.4, 0.4), (3.4, -2.8, 1.1), CUT)
            b.box("stucco", (-3.42, -3.44, 0.6), (3.42, -3.38, 0.9), JADE)
            b.box("cutstone", (-2.8, -2.8, 0.4), (2.8, -2.4, 0.8), CUT)
            taper(b, "cutstone", (-3.7, -3.7), (-2.7, -2.7), 0.4, 3.2, 0.14, CUT)
            b.box("stucco", (-3.62, -3.62, 2.5), (-2.78, -2.78, 2.8), OXBLOOD)
            b.box("cutstone", (-3.75, -3.75, 3.2), (-2.65, -2.65, 3.45), CUT)
            fire_bowl(b, -3.2, -3.2, 3.45, 0.4, COPPER, 7)
    b.face("water", [(-2.5, -2.5, 0.68), (2.5, -2.5, 0.68), (2.5, 2.5, 0.68), (-2.5, 2.5, 0.68)], (0.0, 1.0, 1.0))
    for k, (w, z0, z1) in enumerate(((1.1, 0.4, 1.4), (0.75, 1.4, 2.2))):
        taper(b, "cutstone", (-w, -w), (w, w), z0, z1, 0.08, CUT)
    q = [(0.55 * math.cos(t * 1.5) * (1 - t / 9), 0.55 * math.sin(t * 1.5) * (1 - t / 9), 2.2 + t * 0.42) for t in range(8)]
    q += [(0.0, -0.4, 5.5), (0.0, -0.95, 5.55), (0.0, -1.35, 5.2)]
    b.tube("metal", q, [0.14] + [0.24] * 7 + [0.22, 0.3, 0.12], 8, COPPER)
    b.ring("metal", (0, -0.7, 5.5), (0, 1, 0), 0.46, 0.14, 12, JADE)
    b.tube("water", [(0, -1.35, 5.1), (0, -1.75, 4.0), (0, -1.95, 0.7)], [0.08, 0.1, 0.14], 7, (1.0, 1.0, 1.0))
    return b


def stepped_lamp():
    b = Build("", 149)
    taper(b, "cutstone", (-0.42, -0.42), (0.42, 0.42), -0.4, 0.4, 0.04, CUT)
    taper(b, "cutstone", (-0.28, -0.28), (0.28, 0.28), 0.4, 2.6, 0.06, CUT)
    b.box("stucco", (-0.27, -0.27, 1.9), (0.27, 0.27, 2.2), OXBLOOD)
    b.box("cutstone", (-0.4, -0.4, 2.6), (0.4, 0.4, 2.78), CUT)
    fire_bowl(b, 0, 0, 2.78, 0.38)
    lamp_post(b, 3.8)
    return b


# ================================================================ island: stilts, thatch, red posts, salvage

RED_POST = (1.6, 0.45, 0.32)
REED = (1.05, 0.92, 0.8)
ISLAND = Style("plank", REED, "win", {"sill": "timber", "lintel": "timber", "rows": 2, "cols": 3}, 1.35, 0.9, 0.55, "door", {"tint": (0.95, 0.42, 0.3), "leaves": 2}, 1.8, 2.15)
SALT = (0.86, 0.95, 1.0)


def deck(b, x0, y0, x1, y1, z, step=2.6, rail=True, gap=1.3, stairs=0.0):
    """Plank floor on steel stilts, railed, with a stair down the front at x = stairs (None for none)."""
    nx, ny = max(1, round((x1 - x0 - 0.8) / step)), max(1, round((y1 - y0 - 0.8) / step))
    for i in range(nx + 1):
        x = x0 + 0.4 + i * (x1 - x0 - 0.8) / nx
        for j in range(ny + 1):
            y = y0 + 0.4 + j * (y1 - y0 - 0.8) / ny
            b.cyl("rustplate", x, y, FOOT, z - 0.3, 0.17, sides=8)
            b.cyl("rock", x, y, FOOT, 0.12, 0.4, 0.32, 8)
        b.beam("timber", (x, y0, z - 0.22), (x, y1, z - 0.22), 0.2, 0.24)
    if z > 1.2:
        for x in (x0 + 0.4, x1 - 0.4):
            b.beam("metal", (x, y0 + 0.4, 0.2), (x, y1 - 0.4, z - 0.4), 0.06, 0.06, IRON)
            b.beam("metal", (x, y1 - 0.4, 0.2), (x, y0 + 0.4, z - 0.4), 0.06, 0.06, IRON)
    b.box("plank", (x0, y0, z - 0.1), (x1, y1, z), (1.1, 1.0, 0.9), along=(0, 1, 0))
    if stairs is not None:
        n = max(2, round(z / 0.21))
        steps(b, stairs, y0, z, 2 * gap - 0.2, n, "timber", (1.1, 0.95, 0.8), z / n, 0.32)
    if rail:
        c = stairs if stairs is not None else x0
        if c - gap > x0 + 0.4:
            b.rail_guard([(c - gap, y0 + 0.06, z), (x0 + 0.06, y0 + 0.06, z), (x0 + 0.06, y1 - 0.06, z)], 0.9)
        if c + gap < x1 - 0.4:
            b.rail_guard([(c + gap, y0 + 0.06, z), (x1 - 0.06, y0 + 0.06, z), (x1 - 0.06, y1 - 0.06, z)], 0.9)


def torch_posts(b, y, z, x=1.35, top=2.4):
    for s in (-1, 1):
        b.cyl("timber", s * x, y, 0, z + top, 0.13, 0.1, 8, RED_POST)
        b.beam("timber", (s * x, y, z + top - 0.15), (s * x, y - 0.7, z + top), 0.09, 0.09, RED_POST)
        b.lamp(s * x, y - 0.6, z + top - 0.05)


def island_home_1():
    """Fisher's hut: one room on low stilts, a net on the rail, a dugout's worth of floats."""
    b = Build("", 151)
    z = 0.9
    deck(b, -3.2, -4.4, 3.2, 3.2, z)
    e = mass(b, ISLAND, -2.4, -2.4, 2.4, 2.9, z, (2.3,), "D", "w", "w", foot=False, tint=SALT)
    thatch(b, 2.4, 2.7, e - 0.7, e + 4.2, 1.0, 1.1, 0.9, n=6)
    thatch_gables(b, "plank", 2.4, -2.4, 2.9, e, e - 0.7, e + 4.2, 1.0, SALT)
    for i in range(9):          # net and floats
        x = -3.05
        y = -3.9 + i * 0.32
        b.beam("sack", (x - 0.1, y, z + 0.95), (x - 0.16, y + 0.2, z + 0.1), 0.025, 0.025, (0.6, 0.62, 0.5))
        b.beam("sack", (x - 0.1, y + 0.2, z + 0.95), (x - 0.16, y, z + 0.1), 0.025, 0.025, (0.6, 0.62, 0.5))
    for i in range(4):
        chunk(b, "glass", (-3.25, -3.7 + i * 0.75, z + 0.25), 0.13, (0.5, 0.9, 0.8), 1.0)
    torch_posts(b, -4.3, z)
    drum(b, 2.6, 1.6, z)
    b.tube("metal", [(2.3, 0.9, e + 0.5), (2.3, 0.9, e + 3.2)], 0.12, 8, RUSTED)
    return b


def island_home_2():
    """A-frame down to the deck, a round window made from a ship's porthole ring."""
    b = Build("", 152)
    z = 1.3
    deck(b, -4.0, -5.0, 4.0, 4.0, z)
    thatch(b, 2.7, 3.2, z + 0.2, z + 7.0, 0.9, 1.3, 1.1, (1.0, 0.95, 0.85))
    for y, s in ((-2.6, 1), (3.2, -1)):
        f = [(-3.2, y, z), (3.2, y, z), (2.15, y, z + 1.9), (0.15, y, z + 6.2), (-0.15, y, z + 6.2), (-2.15, y, z + 1.9)]
        b.face("plank", f if s > 0 else f[::-1], REED)
    with b.at(0, -2.62):
        b.door((-0.85, 0.85, z, z + 2.15), 0.1, (0.95, 0.42, 0.3), 2)
    disc(b, "glass", 0, -2.68, z + 3.5, 0.62)
    b.ring("metal", (0, -2.7, z + 3.5), (0, 1, 0), 0.8, 0.2, 16, BRASS)
    for i in range(8):
        a = math.tau * i / 8
        b.tube("metal", [(0.7 * math.cos(a), -2.78, z + 3.5 + 0.7 * math.sin(a)), (0.7 * math.cos(a), -2.86, z + 3.5 + 0.7 * math.sin(a))], 0.05, 6, IRON)
    b.beam("timber", (-2.0, -2.7, z + 2.5), (2.0, -2.7, z + 2.5), 0.16, 0.24, RED_POST)
    torch_posts(b, -4.9, z)
    tank(b, 3.3, 2.6, z, z + 1.7, 0.5, "rustplate", WHITE, IRON)
    crate(b, -3.3, -4.0, 0.32, 14, z)
    lathe(b, "claytile", 3.2, -4.2, [(0.18, z), (0.32, z + 0.35), (0.26, z + 0.6)], 10)
    tuft(b, 3.2, -4.2, z + 0.55, 10, 0.8, (0.24, 0.46, 0.18))
    return b


def island_shop():
    """Open-fronted store: the whole street side is counter, hung with fish, lanterns and rope."""
    b = Build("", 153)
    z = 0.6
    deck(b, -4.2, -4.4, 4.2, 3.8, z, rail=False, stairs=2.6, gap=1.1)
    x, y0, y1 = 3.4, -2.2, 3.2
    e = z + 2.7
    shell(b, "plank", REED, -x, y0, x, y1, z, e, "xXY", 0.12)
    for px in (-x, -0.9, 1.6, x):
        post(b, px, y0, z, e, 0.16, RED_POST)
    b.beam("timber", (-x, y0, e - 0.1), (x, y0, e - 0.1), 0.2, 0.26, RED_POST)
    thatch(b, x, 3.4, e - 0.6, e + 4.6, 1.2, 1.4)
    thatch_gables(b, "plank", x, y0 + 0.1, y1, e, e - 0.6, e + 4.6, 1.2, mul(REED, 0.85))
    b.box("plank", (-x + 0.2, y0 - 0.5, z + 0.95), (1.4, y0 + 0.25, z + 1.05), (1.2, 1.0, 0.85), along=(1, 0, 0))
    b.box("plank", (-x + 0.25, y0 - 0.42, z), (1.35, y0 - 0.34, z + 0.95), SALT)
    for k in range(3):          # shelves inside
        b.box("timber", (-x + 0.2, y1 - 0.55, z + 0.5 + k * 0.7), (x - 0.2, y1 - 0.12, z + 0.56 + k * 0.7), WOOD)
        for i in range(9):
            q = -x + 0.6 + i * 0.72
            lathe(b, "claytile" if (i + k) % 3 else "metal", q, y1 - 0.34, [(0.1, z + 0.56 + k * 0.7), (0.15, z + 0.75 + k * 0.7), (0.07, z + 0.95 + k * 0.7)], 7, b.tone(WHITE if (i + k) % 3 else BRASS, 0.2))
    for i in range(6):          # fish on a line
        q = -x + 0.5 + i * 0.5
        b.tube("metal", [(q, y0 - 0.1, e - 0.25), (q, y0 - 0.1, e - 0.5), (q, y0 - 0.1, e - 0.8), (q, y0 - 0.1, e - 0.88)], [0.02, 0.09, 0.03, 0.09], 6, (0.7, 0.8, 0.85))
    b.light("amber", 0, 0.6, e - 0.5, 7)
    b.lamp(0.6, y0 - 0.15, e - 0.2)
    fan(b, (0, y0 + 0.0, e + 1.9), (0, -1, 0), 0.8, 4, BRONZE)
    sign(b, x - 0.1, y0 - 0.1, e - 0.75, "fish", (0.14, 0.32, 0.36))
    crate(b, -3.6, -3.4, 0.36, 10, z)
    crate(b, -2.8, -3.6, 0.32, -10, z)
    return b


def island_inn():
    """Longhouse on stilts with a broad veranda, three roofs in a row, salvaged running lights."""
    b = Build("", 154)
    z = 1.5
    deck(b, -8.4, -5.6, 8.4, 4.4, z, 2.8)
    e = mass(b, ISLAND, -7.4, -2.4, 7.4, 3.8, z, (2.8,), "w w D w w", "w", "w", foot=False)
    # Side wings: roofs running across; the middle one stands higher with its gable to the water.
    with b.at(0, 0.7, 0, 90):
        thatch(b, 3.1, 7.4, e - 0.5, e + 4.3, 1.3, 1.1, 0.9)
    with b.at(0, 0.7):
        with b.at(0, 0, 0, 90):
            thatch_gables(b, "plank", 3.1, -7.4, 7.4, e, e - 0.5, e + 4.3, 1.3, mul(REED, 0.85))
    thatch(b, 2.9, 4.4, e + 0.4, e + 7.2, 1.2, 1.5, 1.3)
    b.box("plank", (-2.9, -4.4, e - 0.05), (2.9, -2.4, e + 0.1), REED, along=(0, 1, 0))
    thatch_gables(b, "plank", 2.9, -4.2, 4.0, e, e + 0.4, e + 7.2, 1.2, mul(REED, 0.85))
    for x in (-2.8, -1.0, 1.0, 2.8):
        post(b, x, -4.2, z, e, 0.18, RED_POST)
    for s in (-1, 1):
        for x in (4.6, 7.4):
            post(b, s * x, -4.6, z, e - 0.75, 0.14, RED_POST)
        b.beam("timber", (s * 2.9, -4.6, e - 0.7), (s * 7.6, -4.6, e - 0.7), 0.18, 0.2, RED_POST)
        q = ((3.0, -5.0, e - 0.75), (8.3, -5.0, e - 0.75)), ((3.0, -2.5, e + 0.1), (8.3, -2.5, e + 0.1))
        lo, hi = [[(s * p[0], p[1], p[2]) for p in (pair if s > 0 else pair[::-1])] for pair in q]
        b.slope("thatch", lo, hi, 0.2, "plank")
        b.lamp(s * 5.6, -4.3, e - 0.85)
        # Running lights, red and green, from a wreck.
        b.tube("metal", [(s * 1.7, -4.3, e + 1.4), (s * 1.7, -4.55, e + 1.4)], 0.26, 12, BRASS)
        disc(b, "molten" if s < 0 else "aether", s * 1.7, -4.57, e + 1.4, 0.2)
        b.tube("rustplate", [(s * 6.4, 4.4, 0.4), (s * 6.4, 4.4, e + 4.8)], 0.24, 10)
    fan(b, (0, -4.35, e + 3.0), (0, -1, 0), 1.2, 4, BRONZE)
    b.beam("timber", (-2.6, -4.3, e + 0.35), (2.6, -4.3, e + 0.35), 0.2, 0.3, RED_POST)
    # Bowl on a rope for a sign.
    b.beam("sack", (0, -4.4, e), (0, -4.4, e - 0.5), 0.04, 0.04)
    lathe(b, "timber", 0, -4.4, [(0.1, e - 0.85), (0.32, e - 0.68), (0.38, e - 0.45)], 12, (1.2, 0.9, 0.7))
    torch_posts(b, -5.5, z)
    for i in range(3):
        drum(b, -7.6, 1.0 + i * 0.7, z)
    return b


def island_forge():
    """Ground-level smithy ringed with breakwater stone under one great pole roof, boiler plate for a hood."""
    b = Build("", 155)
    b.cyl("rock", 0, 0, FOOT, 0.25, 5.6, sides=16, tint=grey(0.85))
    e = 3.9
    for i in range(10):
        a = math.tau * (i + 0.5) / 10
        x, y = 4.7 * math.cos(a), 4.7 * math.sin(a)
        post(b, x, y, 0.2, e, 0.17, RED_POST)
        for k in (0, 1, 2):
            if i in (0, 1, 2, 3, 4) and k:
                chunk(b, "rock", (5.0 * math.cos(a + k * 0.21), 5.0 * math.sin(a + k * 0.21), 0.55), 0.55, grey(0.9))
    b.ring("timber", (0, 0, e), (0, 0, 1), 4.9, 0.3, 10, RED_POST)
    # Conical thatch in two tiers with a smoke gap.
    for r0, z0, r1, z1 in ((6.2, e - 0.7, 1.9, e + 2.9), (2.7, e + 3.0, 0.1, e + 5.4)):
        n = 18
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            p = [Vector((r0 * math.cos(a), r0 * math.sin(a), z0)) for a in (a0, a1)]
            q = [Vector((r1 * math.cos(a), r1 * math.sin(a), z1)) for a in (a0, a1)]
            b.face("thatch", [p[0], p[1], q[1], q[0]], [grey(0.75)] * 2 + [grey(0.95)] * 2, q[0] - p[0])
            dn = Vector((0, 0, -0.28))
            b.face("thatch", [q[0] + dn, q[1] + dn, p[1] + dn, p[0] + dn], grey(0.4), q[0] - p[0])
            b.face("thatch", [p[0] + dn, p[1] + dn, p[1], p[0]], grey(0.6))
    for i in range(8):
        a = math.tau * i / 8
        b.beam("timber", (1.8 * math.cos(a), 1.8 * math.sin(a), e + 2.5), (1.8 * math.cos(a), 1.8 * math.sin(a), e + 3.6), 0.12, 0.12, RED_POST)
    b.cyl("metal", 0, 0, e + 5.2, e + 5.6, 0.35, 0.3, 10, IRON)
    hearth(b, 0, 1.4, 0.25, "rock")
    lathe(b, "rustplate", 0, 1.4, [(1.4, 2.0), (0.6, 3.3), (0.5, e + 3.6)], 12, WHITE)
    anvil(b, -1.6, -1.0, 0.25)
    trough(b, 2.2, 0.4, 0.25)
    b.lamp(1.45, -4.45, e - 0.1)
    sign(b, 3.0, -4.0, 2.4, "anvil", BLACK)
    b.tube("rustplate", [(-4.2, 0.4, 0.9), (-4.2, 2.6, 0.9)], 0.62, 14, WHITE)
    for y in (0.6, 1.5, 2.4):
        b.tube("metal", [(-4.2, y, 0.9), (-4.2, y + 0.09, 0.9)], 0.66, 14, IRON)
    return b


def island_hall():
    """Great meeting house: the tallest roof on the island, a carved and painted face, a ship's bell and wheel."""
    b = Build("", 156)
    z = 1.9
    deck(b, -7.4, -9.0, 7.4, 8.4, z, 2.9, gap=2.0)
    hx, y0, y1 = 5.0, -5.0, 7.4
    e = mass(b, ISLAND, -hx, y0, hx, y1, z, (3.2,), "w D w", "w", "w", foot=False)
    top = e + 11.0
    with b.at(0, 1.2):
        thatch(b, hx, 6.6, e - 0.9, top, 1.9, 3.2, 2.6, n=10)
        thatch_gables(b, "plank", hx, y0 - 1.2, y1 - 1.2, e, e - 0.9, top, 1.9, mul(REED, 0.8))
    # Painted gable: stacked chevrons, a ship's wheel, the turning screw.
    y = y0 - 0.06
    for k, t in enumerate((RED_POST, (0.9, 0.85, 0.75), (0.24, 0.50, 0.62), RED_POST)):
        zz = e + 0.5 + k * 1.9
        w = 3.9 - k * 0.85
        for s in (-1, 1):
            b.beam("timber", (s * w, y, zz), (0, y, zz + w * 0.62), 0.1, 0.36, t)
    b.beam("timber", (-hx, y, e + 0.05), (hx, y, e + 0.05), 0.26, 0.42, RED_POST)
    fan(b, (0, y - 0.35, e + 2.0), (0, -1, 0), 1.7, 4, BRONZE)
    b.ring("timber", (0, y - 0.2, e + 5.6), (0, 1, 0), 0.95, 0.16, 16, (1.2, 0.8, 0.5))
    for i in range(8):
        a = math.tau * i / 8
        b.beam("timber", (0, y - 0.2, e + 5.6), (1.25 * math.cos(a), y - 0.2, e + 5.6 + 1.25 * math.sin(a)), 0.07, 0.07, (1.2, 0.8, 0.5))
    # Carved porch posts and the bell.
    for x in (-4.4, -2.2, 2.2, 4.4):
        b.cyl("timber", x, -7.0, z, e + (0.9 if abs(x) > 3 else 3.4), 0.26, 0.22, 10, RED_POST)
        for k in range(4):
            zz = z + 0.4 + k * 0.75
            b.box("timber", (x - 0.3, -7.36, zz), (x + 0.3, -7.0, zz + 0.4), ((0.24, 0.50, 0.62), (0.95, 0.88, 0.75))[k % 2])
            b.box("metal", (x - 0.17, -7.4, zz + 0.16), (x - 0.07, -7.34, zz + 0.28), BRASS)
            b.box("metal", (x + 0.07, -7.4, zz + 0.16), (x + 0.17, -7.34, zz + 0.28), BRASS)
    b.beam("timber", (-4.6, -7.0, e + 0.4), (4.6, -7.0, e + 0.4), 0.26, 0.34, RED_POST)
    b.beam("metal", (0, -7.0, e + 0.3), (0, -7.0, e - 0.2), 0.05, 0.05, IRON)
    lathe(b, "metal", 0, -7.0, [(0.5, e - 1.0), (0.38, e - 0.75), (0.28, e - 0.3), (0.05, e - 0.15)], 14, BRASS)
    for s in (-1, 1):
        b.lamp(s * 3.3, -7.0, e + 0.2)
        fire_bowl(b, s * 6.2, -8.2, z, 0.5, RUSTED)
        tank(b, s * 6.6, 5.6, z, z + 2.4, 0.6, "rustplate", WHITE, IRON)
        b.tube("metal", [(s * 6.6, 5.0, z + 2.0), (s * 5.1, 4.4, z + 2.2)], 0.08, 7, COPPER)
    torch_posts(b, -8.9, z, 2.1)
    return b


def island_store():
    """Rice store on tall stilts, round iron rat guards, a ladder, thatch down over its sides."""
    b = Build("", 157)
    z = 2.6
    for x in (-2.6, 2.6):
        for y in (-3.4, 0, 3.4):
            b.cyl("rock", x, y, FOOT, 0.15, 0.45, 0.36, 8)
            b.cyl("timber", x, y, 0, z, 0.2, 0.17, 8, RED_POST)
            b.cyl("metal", x, y, z - 0.6, z - 0.42, 0.62, 0.42, 12, IRON)
        b.beam("timber", (x, -4.2, z - 0.1), (x, 4.2, z - 0.1), 0.28, 0.3, WOOD)
    b.box("plank", (-3.3, -4.6, z), (3.3, 4.2, z + 0.12), (1.1, 1.0, 0.9), along=(1, 0, 0))
    S = Style("plank", (0.95, 0.75, 0.55), "win", {"sill": None, "lintel": "timber"}, 0.8, 1.0, 0.4, "door", {"tint": (0.24, 0.50, 0.62), "leaves": 2}, 1.6, 1.9)
    e = mass(b, S, -2.8, -3.4, 2.8, 3.8, z + 0.12, (2.3,), "v D v", "v v", "v", foot=False)
    with b.at(0, 0.2):
        thatch(b, 2.8, 3.7, e - 1.0, e + 4.8, 1.2, 1.2, 1.1)
        thatch_gables(b, "plank", 2.8, -3.6, 3.6, e, e - 1.0, e + 4.8, 1.2, mul(S.tint, 0.9))
    g_hoist(b, -3.6, e + 3.0)
    b.ladder((0, -5.6, 0), (0, -4.6, z + 0.1), 0.7, RUSTED)
    # Sacks and boat gear in the shade below.
    for i, (x, y) in enumerate(((-1.2, -1.0), (-0.3, -1.2), (0.7, -0.8), (-0.7, -0.2), (0.3, 0.0))):
        bag(b, (x, y, 0.0), 30 * i, 1.0, i % 2 == 0)
    drum(b, 1.6, 1.4)
    b.lamp(1.7, -4.5, z + 0.0)
    return b


def island_well():
    """Rain-catcher: a ring of carved posts round a tiled tank, copper sail funnels above."""
    b = Build("", 158)
    b.cyl("rock", 0, 0, FOOT, 0.16, 4.8, sides=16, tint=grey(0.9))
    b.cyl("plank", 0, 0, 0.1, 0.34, 4.0, sides=16, tint=(1.1, 1.0, 0.9))
    hoop(b, "rustplate", 2.0, 0.3, 1.2, 0.2, 14)
    hoop(b, "timber", 2.0, 1.2, 1.34, 0.5, 14, RED_POST)
    pool(b, 1.95, 1.0, 14)
    b.cyl("rustplate", 0, 0, 0.3, 4.4, 0.2, sides=10)
    for r, z, t in ((2.2, 4.2, COPPER), (1.3, 5.6, VERDIGRIS)):
        n = 12
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            p, q = [[(k * math.cos(a), k * math.sin(a), h) for a in (a0, a1)] for k, h in ((0.2, z), (r, z + 0.75))]
            f = [p[0], p[1], q[1], q[0]]
            b.face("metal", f[::-1], t)
            b.face("metal", [(v[0], v[1], v[2] - 0.05) for v in f], mul(t, 0.7))
        b.ring("metal", (0, 0, z + 0.75), (0, 0, 1), r + 0.04, 0.08, 12, BRASS)
    b.cyl("rustplate", 0, 0, 4.4, 5.7, 0.16, sides=10)
    b.cyl("metal", 0, 0, 5.7, 7.6, 0.06, 0.02, 6, IRON)
    fan(b, (0, 0, 7.4), (0, -1, 0), 0.7, 4, BRONZE)
    for i in range(6):
        with b.at(0, 0, 0, i * 60 + 30):
            b.cyl("timber", 3.5, 0, 0, 2.7, 0.2, 0.17, 8, RED_POST)
            for k in range(3):
                b.box("timber", (3.4, -0.24, 0.7 + k * 0.6), (3.78, 0.24, 1.05 + k * 0.6), ((0.24, 0.50, 0.62), (0.95, 0.88, 0.75))[k % 2])
            b.beam("timber", (3.5, 0, 2.6), (3.95, 0, 3.0), 0.1, 0.1, RED_POST)
            b.lamp(3.5, 0, 3.25, "glass", 0.05, 0.14)
            b.beam("sack", (3.5, 0, 2.6), (2.2, 0, 4.9), 0.03, 0.03)
    b.lights = [("amber", Vector((3.4 * math.cos(a), 3.4 * math.sin(a), 3.0)), 9) for a in (0.5, 2.6, 4.7)]
    for i in range(3):
        a = math.tau * i / 3
        b.tube("metal", [(0.2 * math.cos(a), 0.2 * math.sin(a), 2.2), (0.8 * math.cos(a), 0.8 * math.sin(a), 2.2), (1.0 * math.cos(a), 1.0 * math.sin(a), 2.0)], 0.07, 7, COPPER)
        b.tube("water", [(1.0 * math.cos(a), 1.0 * math.sin(a), 1.98), (1.1 * math.cos(a), 1.1 * math.sin(a), 1.0)], 0.05, 6, (1.0, 1.0, 1.0))
    return b


def island_lamp():
    b = Build("", 159)
    b.cyl("rock", 0, 0, -0.4, 0.22, 0.36, 0.28, 8)
    b.cyl("timber", 0, 0, 0.1, 3.5, 0.11, 0.08, 8, RED_POST)
    for z in (0.5, 1.2, 2.9):
        b.cyl("sack", 0, 0, z, z + 0.16, 0.125, sides=8, tint=(1.0, 0.9, 0.7))
    b.beam("timber", (0, 0.35, 3.15), (0, -1.0, 3.55), 0.09, 0.09, RED_POST)
    b.lamp(0, -0.9, 3.5, "glass", 0.18, 0.2)
    for i in range(3):
        b.beam("sack", (0.0, 0.05 - 0.2 * i, 3.25 + 0.06 * i), (0.06, 0.05 - 0.2 * i, 2.6 + 0.1 * i), 0.08, 0.02, RED_POST)
    lamp_post(b, 3.0, y=-0.9)
    return b


# ================================================================ hellenic: white walls, columns, bronze, mirrors

HELL_W = {"frame": BLUE, "sill": "cutstone", "lintel": "cutstone"}
HELLENIC = Style("stucco", LIME, "win", HELL_W, 1.1, 0.95, 0.75, "gate", {"tint": (0.35, 0.62, 0.95), "leaves": 2}, 1.6, 2.6, "cutstone", grey(1.0), 0.12, 0.5)
MARBLE = grey(1.05)


def entablature(b, x0, x1, y0, y1, z, discs=True, h=0.6):
    """Stone beam over a row of columns, bronze discs along the street side. Returns its top."""
    b.box("cutstone", (x0, y0, z), (x1, y1, z + h), MARBLE)
    if discs:
        n = max(2, round((x1 - x0) / 0.95))
        for i in range(n):
            x = x0 + (i + 0.5) * (x1 - x0) / n
            b.tube("metal", [(x, y0, z + h * 0.5), (x, y0 - 0.08, z + h * 0.5)], h * 0.27, 12, BRONZE)
    b.box("cutstone", (x0 - 0.22, y0 - 0.25, z + h), (x1 + 0.22, y1, z + h + 0.18), MARBLE)
    return z + h + 0.18


def crown(b, x, y, z, k=1.0):
    b.tube("metal", [(x, y, z), (x, y, z + 0.35 * k), (x, y, z + 0.95 * k)], [0.2 * k, 0.28 * k, 0.02], 8, BRONZE)


def mirror_dish(b, x, y, z0, z, r=1.5, tilt=52):
    b.cyl("metal", x, y, z0, z - r * 0.3, 0.13, sides=8, tint=IRON)
    for a in (0, 120, 240):
        b.beam("metal", (x, y, z - r * 0.8), (x + math.cos(math.radians(a)) * r * 0.55, y + math.sin(math.radians(a)) * r * 0.55, z0), 0.07, 0.07, IRON)
    with frame(b, Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(tilt), 4, "X")):
        rings = ((0.0, 0.0), (0.36 * r, 0.045 * r), (0.71 * r, 0.18 * r), (r, 0.37 * r))
        n = 16
        pt = [[Vector((math.cos(math.tau * j / n) * q, math.sin(math.tau * j / n) * q, h)) for j in range(n)] for q, h in rings]
        for k in range(3):
            for j in range(n):
                q = (j + 1) % n
                f = [pt[k][j], pt[k + 1][j], pt[k + 1][q], pt[k][q]] if k else [pt[0][0], pt[1][j], pt[1][q]]
                b.face("metal", f, (1.25, 1.1, 0.75))
                b.face("metal", [v - Vector((0, 0, 0.04)) for v in f[::-1]], IRON)
        b.ring("metal", (0, 0, 0.37 * r), (0, 0, 1), r * 1.03, 0.08, 20, BRONZE)
        for a in (0.5, 2.6, 4.7):
            b.beam("metal", (math.cos(a) * r, math.sin(a) * r, 0.37 * r), (0, 0, r), 0.04, 0.04, IRON)
        b.cyl("metal", 0, 0, r * 0.9, r * 1.1, 0.14, sides=8, tint=COPPER)


def shutters(b, spans, y, z0, z1, tint=(0.4, 0.8, 1.35)):
    for a, c in spans:
        for x in (a - 0.55, c + 0.07):
            b.box("plank", (x, y - 0.07, z0), (x + 0.48, y, z1), tint, skip="Y")


def pergola(b, x0, x1, y0, y1, z, h=2.3, vine=True):
    for x in (x0 + 0.1, x1 - 0.1):
        for y in (y0 + 0.1, y1 - 0.1):
            b.beam("timber", (x, y, z), (x, y, z + h), 0.13, 0.13, PALM)
        b.beam("timber", (x, y0 - 0.2, z + h), (x, y1 + 0.2, z + h), 0.13, 0.16, PALM)
    n = max(3, round((y1 - y0) / 0.5))
    for i in range(n):
        y = y0 + (i + 0.5) * (y1 - y0) / n
        b.beam("timber", (x0 - 0.25, y, z + h + 0.12), (x1 + 0.25, y, z + h + 0.12), 0.08, 0.1, PALM)
    if vine:
        for _ in range(round((x1 - x0) * (y1 - y0) * 1.6)):
            tuft(b, b.rnd.uniform(x0, x1), b.rnd.uniform(y0, y1), z + h + 0.2, 6, 0.42, (0.26, 0.42, 0.18), 0.2, 1.3)


def hellenic_home_1():
    """Lane house: white, flat-roofed, blue-shuttered, a vine pergola on the roof."""
    b = Build("", 161)
    x, y = 3.25, 4.0
    e = mass(b, HELLENIC, -x, -y, x, y, 0.5, (3.1, 2.8), ("D w", "w w"), ".", "w")
    parapet(b, "stucco", LIME, -x, -y, x, y, e, 0.75, False, MARBLE)
    c = [-x + (i + 0.5) * x for i in (0, 1)]
    shutters(b, [(c[0] - 0.55, c[0] + 0.55), (c[1] - 0.55, c[1] + 0.55)], -y, 4.55, 5.65)
    b.box("cutstone", (-x, -y - 0.08, 3.5), (x, -y, 3.72), MARBLE, skip="Y")
    pergola(b, -x + 0.5, x - 0.5, -1.4, 2.8, e + 0.04)
    b.box("cutstone", (c[0] - 1.25, -y - 0.55, 3.3), (c[0] + 1.25, -y, 3.5), MARBLE)
    for s in (-1, 1):
        column(b, c[0] + s * 1.0, -y - 0.35, 0.3, 3.3, 0.16, flutes=0)
    steps(b, c[0], -y - 0.1, 0.5, 2.7, 3, "cutstone", MARBLE, 0.17)
    riser(b, x - 0.2, -y - 0.11, 0.1, e, 0.07, BRONZE)
    b.bracket_lamp(0.15, -y, 3.1, 0.45)
    jars(b, ((2.7, -y - 0.4), (2.1, -y - 0.4)), 0.0)
    return b


def hellenic_home_2():
    """Courtyard house: a columned loggia on a walled garden, one fig, a small sun mirror on the tiles."""
    b = Build("", 162)
    T = (0.97, 0.86, 0.72)
    e = mass(b, HELLENIC, -5.0, -0.8, 5.0, 4.0, 0.5, (3.3,), "w D w", "w", "w", tint=T)
    hipped(b, "claytile", -5.2, -2.7, 5.2, 4.2, e + 0.15, e + 2.0, 0.2, trim="claytile", trim_tint=grey(0.85))
    b.box("cutstone", (-5.0, -2.6, FOOT), (5.0, -0.8, 0.5), MARBLE, skip="z")
    for i in range(5):
        column(b, -4.6 + i * 2.3, -2.3, 0.5, e - 0.35, 0.24)
    b.box("cutstone", (-5.1, -2.6, e - 0.35), (5.1, -2.0, e + 0.15), MARBLE)
    # Garden wall.
    b.box("cutstone", (-5.0, -5.4, FOOT), (5.0, -2.6, 0.12), grey(0.85), skip="z")
    for lo, hi in (((-5.0, -5.4), (-1.1, -5.1)), ((1.1, -5.4), (5.0, -5.1)), ((-5.0, -5.1), (-4.7, -2.6)), ((4.7, -5.1), (5.0, -2.6))):
        b.box("stucco", (*lo, FOOT), (*hi, 1.4), T, skip="z")
        b.box("claytile", (lo[0] - 0.06, lo[1] - 0.06, 1.4), (hi[0] + 0.06, hi[1] + 0.06, 1.52), grey(0.9))
    for s in (-1, 1):
        b.box("cutstone", (s * 1.1 - 0.28, -5.55, FOOT), (s * 1.1 + 0.28, -4.95, 2.0), MARBLE, skip="z")
        crown(b, s * 1.1, -5.25, 2.0, 0.7)
    b.tube("bark", [(3.3, -4.0, 0.0), (3.2, -3.95, 0.9), (3.45, -4.1, 1.7)], [0.17, 0.13, 0.09], 7)
    for i in range(16):
        a, r = b.rnd.uniform(0, 6.28), b.rnd.uniform(0.1, 0.85)
        chunk(b, "leaf", (3.4 + r * math.cos(a), -4.05 + r * math.sin(a), b.rnd.uniform(1.8, 2.8)), b.rnd.uniform(0.26, 0.42), b.tone((0.2, 0.34, 0.16), 0.25), 1.0)
    jars(b, ((-4.1, -4.5), (-3.5, -4.6), (-4.2, -3.8)), 0.12)
    mirror_dish(b, -2.6, 1.6, e + 1.2, e + 3.2, 1.1)
    tank(b, 5.75, 1.8, FOOT, 2.3, 0.55, "metal", BRONZE, COPPER)
    b.lamp(0, -1.6, e - 0.1)
    return b


def hellenic_shop():
    """Stoa shop: two columns and a deep shaded counter, rooms with blue shutters above."""
    b = Build("", 163)
    x, y = 3.75, 4.3
    b.box("cutstone", (-x, -y, FOOT), (x, -y + 1.7, 0.4), MARBLE, skip="z")
    mass(b, HELLENIC, -x, -y + 1.7, x, y, 0.4, (3.4,), "S D", ".", "w")
    for s in (-1, 1):           # side piers
        b.box("stucco", (s * (x - 0.225) - 0.225, -y, 0.4), (s * (x - 0.225) + 0.225, -y + 1.7, 3.3), LIME, skip="z")
    for px in (-1.15, 1.15):
        column(b, px, -y + 0.4, 0.4, 3.3, 0.26)
    b.box("plank", (-x, -y, 3.62), (x, -y + 1.7, 3.8), grey(0.7), along=(0, 1, 0))
    t = entablature(b, -x + 0.22, x - 0.22, -y, -y + 0.6, 3.3, True, 0.5)
    e = mass(b, HELLENIC, -x, -y + 0.05, x, y, 3.8, (3.0,), "w w w", ".", "w", foot=False)
    c = [-x + (i + 0.5) * 2.5 for i in range(3)]
    shutters(b, [(q - 0.55, q + 0.55) for q in c], -y + 0.05, 4.75, 6.05)
    gabled(b, "claytile", -x, -y, x, y, e, e + 1.9, "stucco", LIME, ox=0.0, oy=0.0)
    b.box("cutstone", (-x, -y - 0.1, e - 0.12), (x, -y + 0.2, e + 0.12), MARBLE)
    cog(b, 0, -y - 0.03, e + 0.85, 0.55, BRONZE, 14, 6, 0.1)
    crown(b, 0, -y + 0.1, e + 2.0)
    b.box("cutstone", (-x + 0.5, -y + 1.0, 0.4), (-0.2, -y + 1.5, 1.25), MARBLE)
    jars(b, ((-2.9, -y + 1.25), (-2.3, -y + 1.25), (-1.7, -y + 1.25), (-0.8, -y + 1.25)), 1.25)
    sign(b, 3.45, -y, 4.4, "vial", (0.14, 0.28, 0.44))
    steps(b, 0, -y, 0.4, 6.6, 2, "cutstone", MARBLE, 0.2)
    b.lamp(0, -y + 0.9, 3.6)
    return b


def hellenic_inn():
    """Guest house: a stoa on two floors along the whole front, end pavilions with pediments, a bronze wine jar."""
    b = Build("", 164)
    g = 0.6
    e = mass(b, HELLENIC, -4.6, -2.6, 4.6, 5.0, g, (3.7, 3.2), ("w D w", "w d w"), ".", "w")
    b.box("cutstone", (-4.6, -5.0, FOOT), (4.6, -2.6, g), MARBLE, skip="z")
    for i in range(5):
        column(b, -3.9 + i * 1.95, -4.6, g, 4.0, 0.28)
        column(b, -3.9 + i * 1.95, -4.6, 4.78, e - 0.35, 0.2, flutes=0)
    b.box("plank", (-4.6, -4.7, 4.55), (4.6, -2.6, 4.75), grey(0.7), along=(0, 1, 0))
    entablature(b, -4.6, 4.6, -5.0, -4.3, 4.0)
    b.rail_guard([(-4.6, -4.85, 4.78), (4.6, -4.85, 4.78)], 0.95, BRONZE)
    b.box("cutstone", (-4.6, -4.95, e - 0.35), (4.6, -4.3, e), MARBLE)
    gabled(b, "claytile", -4.6, -4.9, 4.6, 5.0, e, e + 2.5, "stucco", LIME, street=False, ox=0.0, oy=0.35)
    for s in (-1, 1):
        x0, x1 = (-8.4, -4.6) if s < 0 else (4.6, 8.4)
        t = mass(b, HELLENIC, x0, -5.6, x1, 5.2, g, (3.7, 3.6), ("w", "w"), "w", "w")
        b.box("cutstone", (x0 - 0.12, -5.72, 4.2), (x1 + 0.12, 5.32, 4.45), MARBLE)
        b.box("cutstone", (x0 - 0.3, -5.9, t), (x1 + 0.3, 5.5, t + 0.35), MARBLE)
        gabled(b, "claytile", x0 - 0.1, -5.7, x1 + 0.1, 5.3, t + 0.35, t + 2.1, "stucco", LIME, ox=0.15, oy=0.2)
        cog(b, (x0 + x1) / 2, -5.78, t + 1.0, 0.5, BRONZE, 14, 6, 0.1)
        for q in ((x0 + x1) / 2, x0, x1):
            crown(b, q, -5.75, t + (2.2 if x0 < q < x1 else 0.35))
        c = (x0 + x1) / 2
        shutters(b, [(c - 0.55, c + 0.55)], -5.6, 5.3, 7.15)
        b.bracket_lamp(c, -5.6, 3.9, 0.55)
    steps(b, 0, -5.0, g, 5.4, 3, "cutstone", MARBLE, 0.2)
    b.lamp(0, -3.6, 4.5)
    # Amphora on a bracket.
    b.beam("metal", (0, -5.0, 6.6), (0, -6.4, 6.6), 0.07, 0.07, IRON)
    b.beam("metal", (0, -4.7, 4.8), (0, -4.95, 6.6), 0.07, 0.07, IRON)
    lathe(b, "metal", 0, -6.1, [(0.06, 5.0), (0.3, 5.45), (0.36, 5.75), (0.14, 6.05), (0.12, 6.3), (0.2, 6.4), (0.02, 6.55)], 14, BRONZE)
    for k in (-1, 1):
        b.tube("metal", [(k * 0.13, -6.1, 6.3), (k * 0.36, -6.1, 6.25), (k * 0.33, -6.1, 5.85)], 0.035, 6, BRONZE)
    mirror_dish(b, 2.2, 2.4, e + 1.4, e + 4.3, 1.4)
    jars(b, ((-4.0, -3.2), (-3.4, -3.1), (4.0, -3.2)), g)
    return b


def hellenic_forge():
    """Smith's portico: four stout columns before a bronze-bound furnace dome."""
    b = Build("", 165)
    x, y, e = 5.4, 4.4, 3.9
    b.box("cutstone", (-x - 0.4, -y - 0.4, FOOT), (x + 0.4, y + 0.1, 0.15), MARBLE, skip="z")
    b.box("cutstone", (-x, -y, FOOT), (x, y, 0.32), MARBLE, skip="z")
    shell(b, "stucco", LIME, -x, -0.6, x, y, 0.32, e, "xXY", 0.45)
    for px in (-x + 0.5, -1.9, 1.9, x - 0.5):
        column(b, px, -y + 0.5, 0.32, e, 0.36)
    for px in (-x + 0.5, x - 0.5):
        column(b, px, -1.6, 0.32, e, 0.32)
    t = entablature(b, -x, x, -y, -y + 0.9, e)
    for s in (-1, 1):
        b.box("cutstone", (min(s * x, s * (x - 0.8)), -y + 0.9, e), (max(s * x, s * (x - 0.8)), y, t), MARBLE)
    gabled(b, "claytile", -x, -y, x, y, t, t + 2.5, "stucco", LIME, ox=0.2, oy=0.3)
    cog(b, 0, -y - 0.05, t + 1.0, 0.72, BRONZE, 16, 6, 0.14)
    for s in (-1, 1):
        cog(b, s * 1.3, -y - 0.03, t + 0.62, 0.42, BRASS, 11, 5, 0.1)
        crown(b, s * x, -y, t + 0.1)
    crown(b, 0, -y, t + 2.65)
    # Furnace.
    lathe(b, "stucco", -1.6, 2.2, [(1.6, 0.3), (1.55, 1.4), (1.2, 2.4), (0.7, 3.1), (0.45, 3.6), (0.4, 9.2)], 16, (0.86, 0.56, 0.42))
    for z, r in ((0.6, 1.62), (1.7, 1.52)):
        b.cyl("metal", -1.6, 2.2, z, z + 0.16, r, sides=16, tint=BRONZE)
    with b.at(-1.6, 0.68):
        b.box("metal", (-0.55, -0.12, 0.5), (0.55, 0.25, 1.4), BRONZE)
        b.box("molten", (-0.4, -0.14, 0.6), (0.4, -0.12, 1.2))
        b.light("amber", 0, -0.8, 1.3, 8)
    stack(b, -1.6, 2.2, t + 1.4, t + 5.0, 0.42, BRONZE)
    anvil(b, 0.8, 0.0, 0.32)
    trough(b, 3.0, 3.0, 0.32)
    sign(b, x - 0.2, -y, 3.0, "anvil", BLACK)
    b.lamp(0, -y + 1.6, e)
    return b


def hellenic_hall():
    """Council temple: columns all round, three steps, gears turning in the pediment, a great mirror over a bronze drum."""
    b = Build("", 166)
    x, y0, y1, g = 7.0, -8.0, 9.0, 1.2
    for k in range(3):
        o = 0.5 * (2 - k)
        b.box("cutstone", (-x - o - 0.3, y0 - o - 0.3, FOOT), (x + o + 0.3, y1 + o + 0.3, g * (k + 1) / 3), MARBLE, skip="z")
    top = 7.6
    for i in range(6):
        px = -x + 0.4 + i * (2 * x - 0.8) / 5
        column(b, px, y0 + 0.4, g, top, 0.5, flutes=10)
        column(b, px, y1 - 0.4, g, top, 0.5, flutes=6)
    for i in range(1, 7):
        py = y0 + 0.4 + i * (y1 - y0 - 0.8) / 7
        for s in (-1, 1):
            column(b, s * (x - 0.4), py, g, top, 0.5, flutes=6)
    S = Style("stucco", LIME, "win", HELL_W, 1.2, 1.8, 1.6, "gate", {"tint": (0.72, 0.5, 0.28), "leaves": 2, "transom": 0.8}, 2.8, 5.0)
    mass(b, S, -4.6, y0 + 3.4, 4.6, y1 - 2.0, g, (top - g,), "w D w", "w", "w", foot=False)
    b.face("plank", [(-x, y1, top), (x, y1, top), (x, y0, top), (-x, y0, top)], grey(0.45))
    # Entablature all round.
    b.box("cutstone", (-x, y0, top), (x, y1, top + 1.0), MARBLE, skip="z")
    for turn, half, dist, mid in ((0, x, -y0, 0), (180, x, y1, 0), (90, (y1 - y0) / 2, x, (y0 + y1) / 2), (270, (y1 - y0) / 2, x, -(y0 + y1) / 2)):
        n = round(2 * half / 1.4)
        with b.at(0, 0, 0, turn):
            for i in range(n):
                q = mid - half + (i + 0.5) * 2 * half / n
                b.tube("metal", [(q, -dist, top + 0.5), (q, -dist - 0.1, top + 0.5)], 0.27, 14, BRONZE)
                b.box("cutstone", (q + half / n - 0.18, -dist - 0.1, top + 0.12), (q + half / n + 0.18, -dist, top + 0.88), grey(0.95), skip="Y")
    t = top + 1.3
    b.box("cutstone", (-x - 0.4, y0 - 0.4, top + 1.0), (x + 0.4, y1 + 0.4, t), MARBLE)
    gabled(b, "claytile", -x - 0.2, y0 - 0.2, x + 0.2, y1 + 0.2, t, t + 3.6, "stucco", LIME, ox=0.25, oy=0.3)
    # Pediment works.
    yy = y0 - 0.25
    cog(b, 0, yy - 0.12, t + 1.45, 1.25, BRONZE, 22, 8, 0.22)
    cog(b, 0, yy - 0.26, t + 1.45, 0.55, COPPER, 12, 6, 0.14)
    for s in (-1, 1):
        cog(b, s * 2.05, yy - 0.1, t + 0.95, 0.8, BRASS, 15, 6, 0.18)
        cog(b, s * 3.35, yy - 0.1, t + 0.68, 0.5, COPPER, 11, 5, 0.14)
        crown(b, s * (x + 0.3), y0 - 0.35, t, 1.5)
        crown(b, s * (x + 0.3), y1 + 0.35, t, 1.5)
        b.box("cutstone", (s * 5.2 - 0.6, y0 - 3.4, FOOT), (s * 5.2 + 0.6, y0 - 2.2, 1.3), MARBLE, skip="z")
        fire_bowl(b, s * 5.2, y0 - 2.8, 1.3, 0.62, BRONZE)
        b.lamp(s * 2.8, y0 + 1.8, top - 0.1, "glass", 1.2, 0.24)
    crown(b, 0, y0 - 0.35, t + 3.8, 1.7)
    steps(b, 0, y0 - 1.3, g, 7.0, 6, "cutstone", MARBLE, 0.2, 0.36)
    # Bronze drum on the ridge with the great mirror.
    b.cyl("cutstone", 0, 3.2, t + 1.4, t + 4.4, 2.1, sides=16, tint=MARBLE)
    b.cyl("metal", 0, 3.2, t + 4.4, t + 4.7, 2.3, sides=16, tint=BRONZE)
    mirror_dish(b, 0, 3.2, t + 4.7, t + 7.6, 2.5)
    return b


def hellenic_store():
    """Oil and grain store: blind arcade, tiled roof, huge jars sunk along the wall."""
    b = Build("", 167)
    x, y = 6.6, 4.4
    e = mass(b, HELLENIC, -x, -y, x, y, 0.4, (4.2,), "v G v G v", "v", "v")
    for i in range(6):
        px = -x + i * 2 * x / 5
        b.box("cutstone", (max(px - 0.28, -x - 0.12), -y - 0.16, 0.2), (min(px + 0.28, x + 0.12), -y, e - 0.4), MARBLE, skip="Y")
    b.box("cutstone", (-x - 0.16, -y - 0.22, e - 0.4), (x + 0.16, y + 0.12, e), MARBLE)
    gabled(b, "claytile", -x, -y, x, y, e, e + 2.4, "stucco", LIME, street=False, ox=0.35, oy=0.45)
    for px in (-4.0, 0.0, 4.0):
        b.box("stucco", (px - 0.5, -0.5, e + 1.7), (px + 0.5, 0.5, e + 3.0), LIME, skip="z")
        for s in (0, 90, 180, 270):
            with b.at(px, 0, 0, s):
                for k in range(3):
                    b.box("metal", (-0.36, -0.54, e + 2.35 + k * 0.18), (0.36, -0.49, e + 2.43 + k * 0.18), BRONZE, skip="Y")
        b.box("claytile", (px - 0.62, -0.62, e + 3.0), (px + 0.62, 0.62, e + 3.12), grey(0.9))
    for i, px in enumerate((-0.75, 0.0, 0.75)):
        lathe(b, "claytile", px, -y - 0.65, [(0.18, 0), (0.42, 0.55), (0.38, 1.05), (0.2, 1.3), (0.27, 1.42)], 12, b.tone(WHITE, 0.12))
    for px in (-5.3, 5.3):
        b.bracket_lamp(px, -y, 3.2, 0.5)
    tank(b, x + 0.95, 1.4, FOOT, 3.2, 0.75, "metal", BRONZE, COPPER)
    b.tube("metal", [(x + 0.95, 1.4, 3.5), (x + 0.95, 1.4, 3.9), (x, 1.4, 3.9)], 0.08, 7, BRONZE)
    return b


def hellenic_well():
    """Round temple over a spring: eight columns, a bronze cap, a basin with four lions' spouts."""
    b = Build("", 168)
    for r, z in ((5.0, 0.2), (4.5, 0.4), (4.0, 0.6)):
        b.cyl("cutstone", 0, 0, FOOT, z, r, sides=24, tint=MARBLE)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        column(b, 3.2 * math.cos(a), 3.2 * math.sin(a), 0.6, 4.3, 0.27, flutes=6)
    hoop(b, "cutstone", 3.2, 4.3, 4.9, 0.7, 24, MARBLE)
    b.cyl("cutstone", 0, 0, 4.9, 5.1, 3.75, sides=24, tint=MARBLE)
    cap = [(3.3, 5.1), (3.05, 5.75), (2.4, 6.4), (1.4, 6.85), (0.5, 7.0), (0.45, 7.3)]
    lathe(b, "metal", 0, 0, cap, 24, BRONZE)
    for i in range(12):
        c = Vector((math.cos(math.tau * i / 12), math.sin(math.tau * i / 12), 0))
        for (r0, z0), (r1, z1) in zip(cap[:4], cap[1:5]):
            b.beam("metal", c * r0 + UP * z0, c * r1 + UP * z1, 0.08, 0.08, COPPER)
    crown(b, 0, 0, 7.3, 1.4)
    hoop(b, "cutstone", 1.55, 0.6, 1.4, 0.3, 16, MARBLE)
    hoop(b, "metal", 1.55, 1.0, 1.14, 0.36, 16, BRONZE)
    pool(b, 1.5, 1.2, 16)
    lathe(b, "cutstone", 0, 0, [(0.5, 0.6), (0.4, 1.6), (0.32, 2.4), (0.5, 2.6)], 12, MARBLE)
    lathe(b, "metal", 0, 0, [(0.3, 2.6), (0.75, 2.85), (0.8, 2.95), (0.1, 2.9)], 16, BRONZE)
    lathe(b, "aether", 0, 0, [(0.08, 2.9), (0.26, 3.2), (0.02, 3.8)], 6)
    b.light("aether", 0, 0, 3.4, 9)
    for i in range(4):
        with b.at(0, 0, 0, i * 90 + 45):
            b.tube("metal", [(0.35, 0, 2.0), (0.62, 0, 2.05), (0.8, 0, 1.98)], [0.16, 0.2, 0.1], 8, BRONZE)
            b.tube("water", [(0.8, 0, 1.95), (1.0, 0, 1.7), (1.08, 0, 1.2)], 0.05, 6, (1.0, 1.0, 1.0))
    return b


def hellenic_lamp():
    """Bronze tripod lantern on a small column."""
    b = Build("", 169)
    b.box("cutstone", (-0.34, -0.34, -0.4), (0.34, 0.34, 0.2), MARBLE)
    column(b, 0, 0, 0.2, 2.7, 0.18)
    for i in range(3):
        with b.at(0, 0, 0, i * 120 + 90):
            b.tube("metal", [(0.22, 0, 2.7), (0.16, 0, 3.0), (0.3, 0, 3.4)], 0.035, 6, BRONZE)
    lathe(b, "metal", 0, 0, [(0.1, 3.2), (0.34, 3.4), (0.38, 3.5)], 12, BRONZE)
    lathe(b, "glass", 0, 0, [(0.26, 3.46), (0.27, 3.7), (0.16, 3.9), (0.02, 4.0)], 10)
    lamp_post(b, 3.8)
    return b


ROLES = ("home_1", "home_2", "shop", "inn", "forge", "hall", "store", "well", "lamp")
STYLES = ("clay", "gothic", "norse", "desert", "stepped", "island", "hellenic")
TARGETS = {s + "_" + r: globals()[s + "_" + r] for s in STYLES for r in ROLES}

if __name__ == "__main__":
    # A bare style name stands for all nine of its buildings.
    if "--" in sys.argv:
        at = sys.argv.index("--") + 1
        sys.argv[at:] = [n for a in sys.argv[at:] for n in ([a + "_" + r for r in ROLES] if a in STYLES else [a])]
    export(TARGETS, lambda name: "town" if name.endswith("_lamp") else "buildings")
