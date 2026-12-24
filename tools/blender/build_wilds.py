"""Wilds Figment maps' own pieces: the hunters' land-train (Savannah) and a fallen war walker on an old battlefield (Scrubland).

Run headless:  blender -b --factory-startup --python tools/blender/build_wilds.py -- [name ...]
Writes doodads/buildings/wd_*.glb (large, fronts face -Y) and town/wd_*.glb (small). JourneyBuilder.gd places them.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from journey_kit import *  # noqa: E402,F403

OCHRED = (0.72, 0.42, 0.18)
IVORY = (0.95, 0.90, 0.78)
DRAB = (0.46, 0.46, 0.36)


def tracks(b, x, y, ln, r, w, wheels=5, tint=IRON):
    """One caterpillar track, long axis X, standing on z 0."""
    n = 8
    loop = [(x + ln / 2 - r + r * math.sin(math.pi * i / n), r - r * math.cos(math.pi * i / n)) for i in range(n + 1)]
    loop += [(x - ln / 2 + r - r * math.sin(math.pi * i / n), r + r * math.cos(math.pi * i / n)) for i in range(n + 1)]
    pts = []
    for (xa, za), (xb, zb) in zip(loop, loop[1:] + loop[:1]):
        k = max(1, round(math.hypot(xb - xa, zb - za) / 0.42))
        pts += [(xa + (xb - xa) * i / k, za + (zb - za) * i / k) for i in range(k)]
    for (xa, za), (xb, zb) in zip(pts, pts[1:] + pts[:1]):
        b.beam("metal", (xa, y, za), ((xa + xb) / 2 + (xb - xa) * 0.42, y, (za + zb) / 2 + (zb - za) * 0.42), w, 0.1, b.tone(tint, 0.15))
    for i in range(wheels):
        q = x - ln / 2 + r + (ln - 2 * r) * i / (wheels - 1)
        for s in (-1, 1):
            b.tube("metal", [(q, y + s * w * 0.3, r), (q, y + s * w * 0.52, r)], r * 0.8, 14, RUSTED)
            b.tube("metal", [(q, y + s * w * 0.5, r), (q, y + s * w * 0.6, r)], r * 0.25, 8, BRASS)


# ---------------------------------------------------------------- Savannah: the land-train

def wd_landtrain():
    """The hunt's rolling lodge on caterpillar tracks: a boiler engine in front, a two-storey saloon with a verandah,
    trophies over the door, an observation gun on the roof."""
    b = Build("wd_landtrain", 901)
    cy = 6.0
    paint, brass = (0.20, 0.34, 0.28), BRASS
    # Engine at -X.
    for s in (-1, 1):
        tracks(b, -11.2, cy + s * 2.3, 8.4, 1.25, 1.1, 5)
    b.girder((-15.0, cy - 1.2, 2.2), (-6.6, cy - 1.2, 2.2), 0.4, IRON)
    b.girder((-15.0, cy + 1.2, 2.2), (-6.6, cy + 1.2, 2.2), 0.4, IRON)
    b.box("rustplate", (-14.8, cy - 1.7, 2.4), (-6.8, cy + 1.7, 2.6), (0.6, 0.55, 0.5))
    b.tube("metal", [(-15.2, cy, 4.2), (-14.8, cy, 4.2), (-9.6, cy, 4.2)], [1.25, 1.5, 1.5], 18, paint)
    for x in (-14.6, -13.2, -11.8, -10.4):
        b.tube("metal", [(x - 0.07, cy, 4.2), (x + 0.07, cy, 4.2)], 1.55, 18, brass)
    b.tube("metal", [(-15.45, cy, 4.2), (-15.15, cy, 4.2)], [0.9, 1.1], 16, IRON)
    b.tube("glass", [(-15.62, cy, 5.75), (-15.35, cy, 5.75)], 0.36, 12)
    b.tube("metal", [(-15.4, cy, 5.75), (-14.7, cy, 5.75)], 0.42, 12, brass)
    b.cyl("metal", -14.0, cy, 5.6, 8.6, 0.4, 0.46, 14, IRON)
    b.cyl("metal", -14.0, cy, 8.5, 9.1, 0.52, 0.8, 14, brass)
    b.cyl("metal", -12.3, cy, 5.6, 6.5, 0.5, 0.3, 12, brass)
    b.cyl("aether", -10.9, cy, 5.6, 6.3, 0.4, sides=10)
    b.cyl("metal", -10.9, cy, 6.3, 6.6, 0.5, 0.1, 10, brass)
    for turn, x, y, w in ((0, -9.6, cy - 1.8, 2.9), (90, -6.7, cy - 1.8, 3.6), (180, -6.7, cy + 1.8, 2.9), (270, -9.6, cy + 1.8, 3.6)):
        with b.at(x, y, 2.6, turn):
            o = (0.5, w - 0.5, 1.4, 2.7)
            painted(b, "metal", w, 0, 3.4, [o], paint)
            b.window(o, 3, 1, brass, None, None)
    b.box("rustplate", (-10.0, cy - 2.2, 6.0), (-6.3, cy + 2.2, 6.15), (0.6, 0.55, 0.5))
    # Saloon.
    for s in (-1, 1):
        tracks(b, 5.0, cy + s * 2.9, 17.0, 1.05, 1.0, 9)
        b.girder((-4.4, cy + s * 1.9, 2.0), (14.4, cy + s * 1.9, 2.0), 0.45, IRON)
    b.tube("metal", [(-6.6, cy, 2.1), (-4.4, cy, 2.1)], 0.2, 8, IRON)
    b.box("plank", (-4.6, cy - 4.3, 2.25), (14.6, cy + 3.4, 2.45), OAK, along=(1, 0, 0))
    z, x0, x1, y0, y1 = 2.45, -4.0, 14.0, cy - 2.6, cy + 3.0
    for lvl, h in enumerate((3.3, 2.9)):
        if lvl:
            x0, x1 = -1.5, 11.5
        for turn, x, y, w in ((0, x0, y0, x1 - x0), (90, x1, y0, y1 - y0), (180, x1, y1, x1 - x0), (270, x0, y1, y1 - y0)):
            with b.at(x, y, z, turn):
                n = 7 if w > 8 else 2
                holes = [(w * (i + 0.5) / n - 0.65, w * (i + 0.5) / n + 0.65, 0.9, 2.5) for i in range(n)]
                if turn == 0 and not lvl:
                    holes[3] = (w / 2 - 0.9, w / 2 + 0.9, 0.0, 2.6)
                painted(b, "metal", w, 0, h, holes, paint)
                for o in holes:
                    b.door(o, leaves=2, tint=(0.6, 0.4, 0.25)) if o[2] < 0.3 else b.window(o, 3, 2, brass, None, None)
                b.box("metal", (0, -0.07, 0.62), (w, 0, 0.72), brass, skip="Y")
                b.box("metal", (-0.05, -0.12, h - 0.16), (w + 0.05, 0, h + 0.05), brass, skip="Y")
        z += h
        b.box("plank", (x0 - 0.5, y0 - (1.8 if not lvl else 0.4), z), (x1 + 0.5, y1 + 0.4, z + 0.16), (0.55, 0.45, 0.36))
        z += 0.16
    b.rail_guard([(-4.5, y0 - 1.75, 5.91), (14.5, y0 - 1.75, 5.91)], 1.0, brass)
    for i in range(9):                           # verandah posts, bunting between them
        x = -4.3 + i * 2.33
        b.cyl("metal", x, y0 - 1.65, 2.45, 5.75, 0.07, sides=8, tint=brass)
        if i < 8:
            for k in range(5):
                q = x + 0.25 + k * 0.42
                dz = 0.28 * math.sin(math.pi * (k + 0.5) / 5)
                two(b, "linen", [(q, y0 - 1.68, 5.7 - dz), (q + 0.32, y0 - 1.68, 5.7 - dz), (q + 0.16, y0 - 1.7, 5.3 - dz)][::-1], (STRIPE, SKIN, OCHRED)[(i + k) % 3])
        if i % 2 == 0:
            b.lamp(x + 1.1, y0 - 1.0, 5.72, drop=0.15)
    for lo, hi in (((-4.5, 3.2)), ((6.8, 14.5))):
        b.rail_guard([(lo, y0 - 1.65, 2.45), (hi, y0 - 1.65, 2.45)], 0.95, brass)
    steps(b, 5.0, y0 - 1.75, 2.45, 2.8, 11, "plank", OAK, 0.22, 0.3)
    # Trophy skull over the door, tusks up.
    with b.at(5.0, y0 - 1.75, 6.9):
        b.tube("bone", [(0, 0.3, 0.6), (0, 0, 0.35), (0, -0.35, -0.2), (0, -0.55, -0.75)], [0.3, 0.55, 0.42, 0.2], 9, IVORY)
        for s in (-1, 1):
            b.tube("bone", [(s * 0.3, -0.3, -0.3), (s * 0.9, -0.75, -0.6), (s * 1.5, -0.95, 0.1), (s * 1.6, -0.8, 1.0)], [0.16, 0.15, 0.11, 0.02], 8, IVORY)
            b.box("bone", (s * 0.28 - 0.1, -0.42, 0.1), (s * 0.28 + 0.1, -0.2, 0.3), (0.1, 0.08, 0.06))
    # Roof: water tank, harpoon gun, awning, pennants.
    zr = z
    b.tube("rustplate", [(8.0, cy, zr + 0.9), (11.0, cy, zr + 0.9)], 0.8, 14, (0.8, 0.68, 0.6))
    b.cyl("metal", 1.0, cy, zr, zr + 1.1, 0.35, 0.22, 10, IRON)
    with frame(b, Matrix.Translation((1.0, cy, zr + 1.35)) @ Matrix.Rotation(math.radians(200), 4, "Z") @ Matrix.Rotation(math.radians(-17), 4, "Y")):
        b.tube("metal", [(-1.0, 0, 0), (0.9, 0, 0), (2.4, 0, 0)], [0.24, 0.2, 0.13], 10, brass)
        b.tube("metal", [(2.4, 0, 0), (3.3, 0, 0), (3.35, 0, 0), (3.8, 0, 0)], [0.05, 0.05, 0.16, 0.01], 6, STEEL)
    for x in (4.5, 7.0):
        b.beam("timber", (x, cy - 1.8, zr), (x, cy - 1.8, zr + 1.9), 0.07)
        b.beam("timber", (x, cy + 1.6, zr), (x, cy + 1.6, zr + 2.3), 0.07)
    two(b, "linen", [(4.3, cy - 2.1, zr + 1.8), (7.2, cy - 2.1, zr + 1.8), (7.2, cy + 1.8, zr + 2.35), (4.3, cy + 1.8, zr + 2.35)], SKIN, (0, 1, 0))
    for x in (-1.6, 11.6):
        b.cyl("metal", x, y0 - 0.2, zr, zr + 3.2, 0.05, sides=6, tint=IRON)
        two(b, "linen", [(x, y0 - 0.2, zr + 3.1), (x, y0 - 0.2, zr + 2.3), (x + 1.8, y0 - 0.35, zr + 2.75)], STRIPE, (1, 0, 0))
    b.light("amber", 5.0, y0 - 3.2, 4.4, 15)
    return b


def wd_flag():
    """Hunt marker: a leaning pole, a long pennant, a horned skull, a lamp."""
    b = Build("wd_flag", 902)
    top = Vector((0.25, 0, 4.3))
    b.tube("timber", [(0, 0, -0.7), top], [0.1, 0.06], 7, OAK)
    pts = [(top.x + 0.02, 4.2, 3.2), (0.95, 4.05, 3.15), (1.7, 4.12, 3.35), (2.3, 3.95, 3.6)]
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        two(b, "linen", [(p[0], 0.08 * i, p[2]), (q[0], 0.08 * i + 0.1, q[2]), (q[0], 0.08 * i + 0.1, q[1]), (p[0], 0.08 * i, p[1])], STRIPE if i % 2 == 0 else SKIN, (0, 0, 1))
    b.tube("bone", [(0.12, -0.1, 2.25), (0.12, -0.2, 2.08), (0.12, -0.3, 1.75)], [0.12, 0.17, 0.08], 8, IVORY)
    for s in (-1, 1):
        b.tube("bone", [(0.12 + s * 0.12, -0.16, 2.2), (0.12 + s * 0.45, -0.18, 2.25), (0.12 + s * 0.6, -0.12, 2.65)], [0.06, 0.045, 0.008], 6, IVORY)
    b.lamp(0.08, -0.32, 1.65, drop=0.05, size=0.13)
    for i in range(6):
        a = math.tau * i / 6
        chunk(b, "rock", (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.08), 0.2, SAND_STONE)
    return b


def wd_hide():
    """Hunter's blind: a thatched platform on tall legs with a mounted long gun."""
    b = Build("wd_hide", 903)
    h = 3.3
    for x in (-1.2, 1.2):
        for y in (-1.0, 1.0):
            b.tube("timber", [(x * 1.35, y * 1.4, -0.6), (x, y, h), (x * 0.96, y * 0.96, h + 1.9)], 0.09, 7, OAK)
    for s in (-1, 1):
        b.beam("timber", (-1.5, s * 1.3, 0.5), (1.3, s * 1.1, 2.7), 0.07, 0.07, OAK)
        b.beam("timber", (s * 1.5, -1.3, 0.5), (s * 1.3, 1.1, 2.7), 0.07, 0.07, OAK)
    b.box("plank", (-1.45, -1.25, h), (1.45, 1.25, h + 0.1), OAK, along=(1, 0, 0))
    for turn, w in ((0, 1.45), (90, 1.25), (180, 1.45), (270, 1.25)):
        d = 1.25 if turn % 180 == 0 else 1.45
        if turn == 180:
            continue
        with b.at(0, 0, h + 0.1, turn):
            b.box("thatch", (-w, -d - 0.04, 0), (w, -d + 0.04, 0.85), STRAW)
    b.roof("thatch", -1.6, 1.6, -1.4, 1.4, h + 1.85, h + 3.0, 0.4, 0.2)
    b.ladder((0, 2.0, 0), (0, 1.3, h + 0.3), 0.5, OAK)
    with frame(b, Matrix.Translation((0.2, -1.2, h + 1.05)) @ Matrix.Rotation(math.radians(-80), 4, "Z") @ Matrix.Rotation(math.radians(9), 4, "Y")):
        b.box("timber", (-0.7, -0.04, -0.12), (0.1, 0.04, 0.03), (0.4, 0.26, 0.16))
        b.tube("metal", [(-0.1, 0, 0), (1.3, 0, 0)], 0.03, 7, STEEL)
        b.tube("metal", [(-0.3, 0, 0.11), (0.3, 0, 0.11)], 0.04, 7, BRASS)
    b.lamp(-1.0, 0.8, h + 1.8, drop=0.2, size=0.13)
    return b


def wd_cagewagon():
    """Cage wagon with its door torn off from the inside."""
    b = Build("wd_cagewagon", 904)
    with frame(b, Matrix.Translation((0, 0, 0.95)) @ Matrix.Rotation(math.radians(-5), 4, "Y")):
        b.box("plank", (-2.0, -1.0, 0), (2.0, 1.0, 0.14), OAK)
        b.box("rustplate", (-2.05, -1.05, 2.0), (2.05, 1.05, 2.1), (0.8, 0.66, 0.56))
        for i in range(15):
            x = -1.95 + i * 0.279
            for s in (-1, 1):
                if s < 0 and i in (7, 8, 9, 10):
                    continue
                bend = 0.3 if s < 0 and i in (6, 11) else 0
                b.tube("metal", [(x, s * 0.97, 0.1), (x + (0.12 if i == 11 else -0.12) * (bend > 0), s * (0.97 + bend), 1.1), (x, s * 0.97, 2.05)], 0.032, 6, RUSTED)
        for i in range(7):
            for s in (-1, 1):
                b.cyl("metal", s * 1.96, -0.9 + i * 0.3, 0.1, 2.05, 0.032, sides=6, tint=RUSTED)
        b.box("hay", (-1.7, -0.7, 0.14), (1.3, 0.8, 0.22), STRAW)
    for x, r in ((-1.4, 0.72), (1.4, 0.72)):
        for s in (-1, 1):
            cartwheel(b, (x, s * 1.2, r), r)
    b.beam("timber", (-2.0, 0, 0.9), (-3.4, 0, 0.12), 0.12, 0.12, OAK)
    with b.at(0.7, -2.1, 0.06, 24):              # the door, flat on the ground
        for i in range(5):
            b.beam("metal", (-0.55 + i * 0.27, -0.85, 0), (-0.55 + i * 0.27 + 0.05 * (i % 2), 0.85, 0.05 * i % 0.13), 0.05, 0.05, RUSTED)
        for y in (-0.85, 0.0, 0.85):
            b.beam("metal", (-0.6, y, 0), (0.6, y, 0.03), 0.07, 0.07, RUSTED)
    return b


def wd_trophies():
    """The hunt's skinning ground: a gantry with a great ribcage hung in chains, hides pegged out, tusks stacked."""
    b = Build("wd_trophies", 905)
    for x in (-1.9, 1.9):
        for s in (-1, 1):
            b.tube("timber", [(x + s * 0.15, s * 0.8, -0.5), (x, 0, 3.4)], 0.1, 7, OAK)
    b.beam("timber", (-2.3, 0, 3.4), (2.3, 0, 3.4), 0.2, 0.22, OAK)
    for x in (-0.9, 0.9):
        b.beam("metal", (x, 0, 3.3), (x, 0, 2.7), 0.05, 0.05, IRON)
    b.tube("bone", [(-1.3, 0, 2.55), (-0.5, 0, 2.72), (0.5, 0, 2.72), (1.3, 0, 2.5)], 0.13, 8, IVORY)
    for i in range(6):
        x = -1.0 + i * 0.4
        k = 1 - abs(i - 2.5) * 0.12
        for s in (-1, 1):
            b.tube("bone", [(x, 0, 2.68), (x, s * 0.6 * k, 2.3), (x + 0.04, s * 0.62 * k, 1.75), (x + 0.08, s * 0.2, 1.3)], [0.06, 0.055, 0.05, 0.02], 6, b.tone(IVORY, 0.08))
    for y in (-1.9,):
        for x in (-1.3, 0.7):
            two(b, "hide", [(x - 0.7, y - 0.5, 0.05), (x + 0.6, y - 0.6, 0.05), (x + 0.75, y + 0.45, 0.05), (x, y + 0.62, 0.05), (x - 0.65, y + 0.4, 0.05)], b.tone((0.75, 0.55, 0.35), 0.2))
            for dx, dy in ((-0.7, -0.5), (0.6, -0.6), (0.75, 0.45), (-0.65, 0.4)):
                b.cyl("timber", x + dx, y + dy, -0.1, 0.16, 0.03, sides=5)
    for i in range(5):
        b.tube("bone", [(2.4 + 0.12 * i, -1.3, 0.1 + 0.07 * i), (2.6 + 0.1 * i, -0.4, 0.12 + 0.07 * i), (2.5 + 0.1 * i, 0.5, 0.3 + 0.08 * i)], [0.13, 0.11, 0.02], 7, b.tone(IVORY, 0.08))
    return b


# ---------------------------------------------------------------- Scrubland: the battlefield

def wd_walker():
    """A Directorate war walker brought to its knees: a gun house the size of a barn on four legs, one torn away,
    its core still burning through the breach."""
    b = Build("wd_walker", 911)
    t, dk = DRAB, mul(DRAB, 0.6)
    cy = 7.0
    hip = 5.2
    with frame(b, Matrix.Translation((0, cy, hip)) @ Matrix.Rotation(math.radians(9), 4, "Y") @ Matrix.Rotation(math.radians(8), 4, "X")):
        # Hull: a faceted slab of plate, casemate over it.
        lo = [(-7.0, -2.4), (-5.6, -4.0), (5.0, -4.0), (7.0, -2.2), (7.0, 2.2), (5.0, 4.0), (-5.6, 4.0), (-7.0, 2.4)]
        for i in range(8):
            p, q = lo[i], lo[(i + 1) % 8]
            for (ka, za), (kb, zb), c in (((0.72, -1.5), (1.0, 0.0), dk), ((1.0, 0.0), (1.0, 1.4), t), ((1.0, 1.4), (0.8, 2.6), mul(t, 1.15))):
                if i == 3 and za >= 0:            # the breach
                    continue
                b.face("stucco" if za < 0 or (i + int(zb * 3)) % 3 else "rustplate", [(p[0] * ka, p[1] * ka, za), (q[0] * ka, q[1] * ka, za), (q[0] * kb, q[1] * kb, zb), (p[0] * kb, p[1] * kb, zb)], b.tone(c, 0.08))
            b.beam("metal", (*p, 0), (*q, 0), 0.3, 0.3, RUSTED)
            b.beam("metal", (p[0], p[1], 0), (p[0], p[1], 1.4), 0.22, 0.22, RUSTED)
        b.face("stucco", [(x * 0.8, y * 0.8, 2.6) for x, y in lo], mul(t, 1.1))
        b.face("rustplate", [(x * 0.72, y * 0.72, -1.5) for x, y in lo[::-1]], dk)
        for k in range(18):                      # rivets and bolted plates along the front
            b.box("metal", (-5.0 + k * 0.56, -4.08, 0.25), (-4.9 + k * 0.56, -3.98, 0.35), RUSTED)
        for x in (-3.6, 0.4):
            b.box("rustplate", (x, -4.14, 0.35), (x + 2.3, -3.98, 1.2), mul(t, 0.85))
        for x in (-4.6, -0.6, 3.2):              # vision slits, one lit
            b.box("glass" if x > 0 else "metal", (x, -4.1, 0.7), (x + 0.7, -3.97, 0.85), WHITE if x > 0 else (0.05, 0.05, 0.06), skip="Y")
        # Directorate roundel.
        b.tube("metal", [(-2.0, -4.2, 0.72), (-2.0, -4.1, 0.72)], 0.55, 16, STRIPE)
        b.ring("metal", (-2.0, -4.2, 0.72), (0, 1, 0), 0.6, 0.1, 16, BRASS)
        # Inside the breach: ribs, pipes, the core.
        for y in (-1.6, -0.4, 0.8, 1.9):
            b.beam("metal", (6.6, y, -0.2), (5.6, y, 2.4), 0.16, 0.2, RUSTED)
        b.tube("aether", [(5.4, -0.9, 0.7), (5.4, 0.9, 0.7)], 0.75, 14)
        for y in (-1.1, 0.0, 1.1):
            b.tube("metal", [(5.4, y - 0.09, 0.7), (5.4, y + 0.09, 0.7)], 0.86, 14, BRASS)
        b.light("aether", 7.8, -0.6, 0.8, 16)
        # Turret with a long gun, drooping.
        b.cyl("metal", -1.0, 0, 2.5, 2.9, 2.5, sides=16, tint=IRON)
        ring = [(math.cos(math.tau * (i + 0.5) / 8), math.sin(math.tau * (i + 0.5) / 8)) for i in range(8)]
        for i in range(8):
            p, q = ring[i], ring[(i + 1) % 8]
            b.face("stucco", [(-1 + p[0] * 2.5, p[1] * 2.3, 2.9), (-1 + q[0] * 2.5, q[1] * 2.3, 2.9), (-1 + q[0] * 2.0, q[1] * 1.8, 5.0), (-1 + p[0] * 2.0, p[1] * 1.8, 5.0)], b.tone(t, 0.1))
        b.face("stucco", [(-1 + p[0] * 2.0, p[1] * 1.8, 5.0) for p in ring], mul(t, 1.15))
        with frame(b, Matrix.Translation((-1.0, -1.8, 3.9)) @ Matrix.Rotation(math.radians(-28), 4, "Z") @ Matrix.Rotation(math.radians(12), 4, "X")):
            b.box("rustplate", (-0.8, -0.6, -0.6), (0.8, 0.5, 0.6), dk)
            b.tube("metal", [(0, -0.4, 0), (0, -2.4, 0), (0, -2.45, 0), (0, -6.2, 0)], [0.42, 0.4, 0.27, 0.22], 14, IRON)
            b.tube("metal", [(0, -6.0, 0), (0, -6.9, 0)], 0.36, 14, IRON)
            b.tube("metal", [(0, -6.88, 0), (0, -6.92, 0)], 0.2, 14, (0.03, 0.03, 0.03))
        b.cyl("metal", -1.8, 0.4, 5.0, 5.4, 0.5, 0.4, 10, IRON)
        stack(b, -4.6, 1.2, 2.5, 5.2, 0.3, RUSTED)
        stack(b, -4.6, -0.6, 2.5, 4.4, 0.3, RUSTED)
        b.cyl("metal", 1.8, 1.6, 2.5, 6.8, 0.05, 0.02, 6, IRON)
    # Legs: three folded or splayed, one lying in front.
    def leg(h, k, f, w=0.55):
        h, k, f = Vector(h), Vector(k), Vector(f)
        b.tube("metal", [h - Vector((0, 0.8, 0)), h + Vector((0, 0.8, 0))], 0.95, 14, IRON)
        b.beam("metal", h, k, w * 2.0, w * 1.5, t)
        b.tube("metal", [k - Vector((0, 0.7, 0)), k + Vector((0, 0.7, 0))], 0.75, 12, BRASS)
        b.beam("metal", k, f + UP * 0.5, w * 1.5, w * 1.2, mul(t, 0.9))
        b.beam("metal", h.lerp(k, 0.3) + UP * 0.6, k.lerp(f, 0.35) + UP * 0.5, 0.18, 0.18, STEEL)
        b.cyl("metal", f.x, f.y, -0.5, 0.55, 1.5, 1.0, 10, IRON)
        for i in range(4):
            a = math.tau * i / 4 + 0.4
            b.beam("metal", (f.x + math.cos(a) * 0.8, f.y + math.sin(a) * 0.8, 0.45), (f.x + math.cos(a) * 1.9, f.y + math.sin(a) * 1.9, 0.0), 0.45, 0.3, IRON)
    leg((-6.0, cy - 3.6, 6.2), (-10.4, cy - 5.0, 7.2), (-12.6, cy - 5.6, 0))
    leg((-6.0, cy + 3.6, 7.0), (-10.2, cy + 5.2, 8.0), (-13.0, cy + 5.6, 0))
    leg((5.8, cy + 3.6, 5.4), (10.2, cy + 5.0, 3.4), (13.4, cy + 4.6, 0))
    b.tube("metal", [(5.6, cy - 4.3, 4.4), (5.6, cy - 2.9, 4.6)], 0.95, 14, IRON)      # the torn hip
    for k in range(5):
        b.tube("metal", [(5.7, cy - 4.0, 4.3), (6.2 + 0.2 * k, cy - 4.4 - 0.12 * k, 3.4), (6.0 + 0.3 * k, cy - 4.3 - 0.2 * k, 2.4 + 0.2 * k)], 0.06, 5, (RED, IRON, BRASS)[k % 3])
    with frame(b, Matrix.Translation((10.2, 1.0, 0.55)) @ Matrix.Rotation(math.radians(-14), 4, "Z")):
        b.beam("rustplate", (-3.6, 0, 0.1), (0.4, 0, 0.35), 1.1, 0.85, t)
        b.tube("metal", [(0.5, -0.7, 0.35), (0.5, 0.7, 0.35)], 0.75, 12, BRASS)
        b.beam("rustplate", (0.5, 0, 0.35), (3.8, 0.5, 0.1), 0.85, 0.7, mul(t, 0.9))
        b.tube("metal", [(3.7, 0.5, 0.2), (4.6, 0.62, 0.3)], [1.0, 1.4], 10, IRON)
    for x, y, rx, ry, h in ((0, 3.6, 6.5, 1.6, 0.9), (-12.6, cy - 5.6, 2.4, 2.0, 0.6), (3, 10.5, 9, 3.0, 1.2)):         # earth thrown up where it fell
        with b.at(x, y):
            turf(b, rx, ry, h, int(x) + 70, (0.40, 0.30, 0.19), 6, 5, 16, "stucco")
    for x, y in ((4.0, 0.2), (-4.5, 0.6), (7.4, -0.8), (-7.6, 0.4), (0.5, 0.2)):
        with b.at(x, y, 0.08, b.rnd.uniform(0, 360)):
            sheet(b, 1.7, 1.2, "rustplate", 0.25, rusty(b))
    return b


def wd_wire():
    """A length of barbed-wire entanglement on screw pickets."""
    b = Build("wd_wire", 912)
    xs = (-1.9, -0.6, 0.7, 1.9)
    for i, x in enumerate(xs):
        for y in (-0.42, 0.42):
            b.beam("metal", (x, y, -0.3), (x + b.rnd.uniform(-0.12, 0.12), y * 0.9, 1.15), 0.05, 0.05, RUSTED)
    for z in (0.35, 0.72, 1.08):
        for y in (-0.42, 0.42):
            b.beam("metal", (-1.95, y, z), (1.95, y, z + b.rnd.uniform(-0.08, 0.08)), 0.018, 0.018, RUSTED)
    pts = [(-1.9 + 3.8 * i / 60, 0.38 * math.cos(i * 0.9), 0.6 + 0.42 * math.sin(i * 0.9)) for i in range(61)]
    b.tube("metal", pts, 0.013, 3, RUSTED, cap=False)
    for p in pts[::2]:
        b.beam("metal", Vector(p) - Vector((0.05, 0, 0.05)), Vector(p) + Vector((0.05, 0, 0.05)), 0.012, 0.012, IRON)
    two(b, "linen", [(0.3, -0.44, 1.05), (0.65, -0.44, 1.08), (0.6, -0.5, 0.55), (0.42, -0.47, 0.62)][::-1], (0.42, 0.14, 0.12))
    return b


def wd_gunpit():
    """Field gun behind sandbags, shells stacked, its shield holed."""
    b = Build("wd_gunpit", 913)
    for (a, c), rows in ((((-2.6, -1.3, 0), (-0.8, -2.0, 0)), 4), (((0.8, -2.0, 0), (2.6, -1.3, 0)), 4), (((-2.6, -1.2, 0), (-2.9, 0.9, 0)), 3), (((2.6, -1.2, 0), (2.9, 0.9, 0)), 3)):
        sandbags(b, a, c, rows, (0.80, 0.68, 0.48))
    for s in (-1, 1):
        cartwheel(b, (s * 0.85, 0, 0.62), 0.62, DRAB, (1, 0, 0), 10)
    b.beam("metal", (-0.9, 0, 0.62), (0.9, 0, 0.62), 0.12, 0.12, IRON)
    for s in (-1, 1):
        b.beam("metal", (s * 0.2, 0.1, 0.6), (s * 0.55, 2.4, 0.08), 0.14, 0.16, DRAB)
    with frame(b, Matrix.Translation((0, 0, 0.98)) @ Matrix.Rotation(math.radians(-9), 4, "X")):
        b.tube("metal", [(0, 0.9, 0), (0, 0.2, 0), (0, 0.15, 0), (0, -2.3, 0)], [0.17, 0.17, 0.12, 0.08], 10, IRON)
        b.tube("metal", [(0, 0.4, -0.17), (0, -1.0, -0.17)], 0.08, 8, BRASS)
        b.tube("metal", [(0, -2.2, 0), (0, -2.5, 0)], 0.12, 10, IRON)
    for s in (-1, 1):
        q = [(s * 0.14, -0.35, 0.5), (s * 0.95, -0.25, 0.5), (s * 0.95, -0.15, 1.45), (s * 0.14, -0.2, 1.6)]
        two(b, "rustplate", q if s > 0 else q[::-1], DRAB)
    for i in range(7):
        x = 1.5 + (i % 4) * 0.22 + 0.11 * (i // 4)
        b.tube("metal", [(x, 1.2, 0.1 + (i // 4) * 0.18), (x, 1.75, 0.1 + (i // 4) * 0.18), (x, 2.0, 0.1 + (i // 4) * 0.18)], [0.09, 0.09, 0.01], 8, BRASS)
    crates(b, ((-1.8, 1.2, 0.6, 0), (-1.75, 1.95, 0.55, 0)))
    return b


def wd_armourcar():
    """Armoured car, burnt out, nose down in a shell hole."""
    b = Build("wd_armourcar", 914)
    t = (0.50, 0.40, 0.32)
    m = Mound(2.9, 2.3, 0.55, 12)
    with b.at(-0.5, 0.2):
        m.skin(b, "stucco", (0.36, 0.27, 0.17), 5, 18)
    with frame(b, Matrix.Translation((0.1, 0.1, 0.7)) @ Matrix.Rotation(math.radians(-9), 4, "Y") @ Matrix.Rotation(math.radians(6), 4, "X")):
        prof = [(-2.3, 0.45, 0.0, 0.75), (-1.1, 0.62, 0.0, 0.95), (-0.9, 0.8, 0.0, 1.55), (1.6, 0.8, 0.0, 1.6), (2.2, 0.7, 0.1, 0.9)]
        for (xa, wa, la, ha), (xb, wb, lb, hb) in zip(prof, prof[1:]):
            for s in (-1, 1):
                q = [(xa, s * wa, la), (xb, s * wb, lb), (xb, s * wb, hb), (xa, s * wa, ha)]
                b.face("rustplate", q if s < 0 else q[::-1], b.tone(t, 0.12))
            b.face("rustplate", [(xa, -wa, ha), (xb, -wb, hb), (xb, wb, hb), (xa, wa, ha)], b.tone(mul(t, 1.1), 0.1))
        for i, sd in ((0, -1), (-1, 1)):
            x, w, l, h = prof[i]
            q = [(x, -w, l), (x, w, l), (x, w, h), (x, -w, h)]
            b.face("rustplate", q if sd > 0 else q[::-1], mul(t, 0.8))
        for k in range(5):
            b.box("metal", (-2.34, -0.35 + k * 0.16, 0.15), (-2.28, -0.27 + k * 0.16, 0.65), IRON)
        b.cyl("rustplate", 0.4, 0, 1.55, 2.15, 0.62, 0.55, 10, t)
        b.tube("metal", [(0.0, -0.35, 1.88), (-1.0, -1.15, 1.95)], 0.05, 7, IRON)
        b.box("rustplate", (-0.4, -0.84, 0.5), (0.35, -0.8, 1.35), CHAR)
        b.box("metal", (-0.95, -0.5, 1.15), (-0.86, 0.5, 1.32), (0.03, 0.03, 0.03))
        for x in (-1.6, 1.5):
            for s in (-1, 1):
                if (x, s) == (1.5, -1):
                    b.tube("metal", [(x, s * 0.7, 0.0), (x, s * 1.0, 0.0)], 0.12, 8, IRON)
                    continue
                ironwheel(b, (x, s * 0.92, 0.0), 0.5, 0.22, tint=(0.2, 0.18, 0.17))
    with frame(b, Matrix.Translation((1.9, -2.0, 0.13)) @ Matrix.Rotation(math.radians(82), 4, "X")):
        ironwheel(b, (0, 0, 0), 0.5, 0.22, tint=(0.2, 0.18, 0.17))
    return b


def wd_dugout():
    """Trench command post: a sandbagged dugout with a lit doorway, a field telephone and a shot-through signpost."""
    b = Build("wd_dugout", 915)
    with b.at(0, 2.3):
        turf(b, 2.9, 2.0, 2.1, 21, (0.40, 0.30, 0.19), 12, 6, 18, "stucco")
    b.box("timber", (-1.0, -0.85, -0.3), (-0.78, 1.0, 1.75), OAK)
    b.box("timber", (0.78, -0.85, -0.3), (1.0, 1.0, 1.75), OAK)
    b.box("timber", (-1.2, -0.95, 1.75), (1.2, 1.0, 1.98), OAK)
    b.box("plank", (-0.78, 0.2, -0.2), (0.78, 0.25, 1.75), (0.12, 0.10, 0.08))
    b.face("glass", [(-0.25, 0.19, 0.9), (0.25, 0.19, 0.9), (0.25, 0.19, 1.4), (-0.25, 0.19, 1.4)])
    b.lamp(0, -0.5, 1.74, drop=0.1, size=0.14)
    for s in (-1, 1):
        sandbags(b, (s * 1.1, -0.9, 0), (s * 2.7, -0.3, 0), 5, (0.80, 0.68, 0.48))
    sandbags(b, (-1.3, -0.8, 1.98), (1.3, -0.8, 1.98), 2, (0.80, 0.68, 0.48))
    b.box("hide", (1.5, -1.7, 0), (2.0, -1.35, 0.42), (0.36, 0.26, 0.16))
    b.tube("metal", [(1.55, -1.52, 0.48), (1.95, -1.52, 0.48)], 0.05, 7, BRASS)
    b.beam("timber", (-2.3, -1.6, -0.4), (-2.2, -1.6, 2.1), 0.09, 0.09, OAK)
    for z, a in ((1.85, 12), (1.5, -28)):
        with b.at(-2.2, -1.68, z, a):
            b.box("plank", (-0.65, -0.03, -0.12), (0.65, 0.03, 0.12), OAK)
    crates(b, ((2.7, -1.5, 0.6, 0),))
    return b


TARGETS = {f.__name__: f for f in (wd_landtrain, wd_flag, wd_hide, wd_cagewagon, wd_trophies, wd_walker, wd_wire, wd_gunpit, wd_armourcar, wd_dugout)}
LARGE = ("wd_landtrain", "wd_walker")

if __name__ == "__main__":
    export(TARGETS, lambda n: "buildings" if n in LARGE else "town")
