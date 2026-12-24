"""Residence's own pieces (the City Figment style): the crescent, townhouses, mansion block, school, gardens, washing lines.

Run headless:  blender -b --factory-startup --python tools/blender/build_residence.py -- [name ...]
Writes assets/models/doodads/buildings/rs_*.glb (fronts face -Y) and small street pieces to town/rs_*.glb.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_downtown import *  # noqa: E402,F403
from build_trevinstir import row, g_gallery, g_steam  # noqa: E402

REACH = 17.0            # courtyard's middle to the crescent's doors
HOUSES = ((0, 9.0), (-15.5, 6.5), (15.5, 6.5), (-28.5, 6.5), (28.5, 6.5))      # angle, half width in degrees
CREAMY = (1.0, 0.95, 0.84)
PORTLAND = (0.98, 0.94, 0.87)
LAWN = (0.30, 0.42, 0.17)
HEDGE = (0.17, 0.30, 0.12)
DOORS = ((0.12, 0.30, 0.26), (0.42, 0.10, 0.10), (0.12, 0.18, 0.36), (0.36, 0.26, 0.08), (0.24, 0.12, 0.30))
BLOOMS = ((0.85, 0.22, 0.20), (0.92, 0.75, 0.30), (0.62, 0.32, 0.80), (0.95, 0.90, 0.86))


# ---------------------------------------------------------------- greenery and ironwork

def hedge(b, x0, y0, x1, y1, h, z=0.0, tint=HEDGE):
    """Clipped hedge with a ragged skin."""
    b.box("leaf", (x0, y0, z), (x1, y1, z + h), tint, skip="z", spread=0.2)
    n = max(2, round((x1 - x0 + y1 - y0) * 1.6))
    for _ in range(n):
        p = (b.rnd.uniform(x0, x1), b.rnd.uniform(y0, y1), z + h - 0.04)
        chunk(b, "leaf", p, b.rnd.uniform(0.14, 0.24), b.tone(tint, 0.3), 0.7)


def flowers(b, x, y, z, n=5, spread=0.3, h=0.3):
    """A clump of leaves with small bright heads."""
    c = b.rnd.choice(BLOOMS)
    tuft(b, x, y, z, 5, h, (0.24, 0.40, 0.16), 0.1, 0.6)
    for _ in range(n):
        p = (x + b.rnd.uniform(-spread, spread), y + b.rnd.uniform(-spread, spread) * 0.6, z + h * b.rnd.uniform(0.65, 1.05))
        chunk(b, "stucco", p, 0.055, b.tone(c, 0.2), 0.8)


def railing(b, a, c, h=1.1, z=0.0, step=0.28, plinth=True):
    """Spearhead railing from a to c (x, y) on a low stone kerb."""
    a, c = Vector((*a, z)), Vector((*c, z))
    d = c - a
    with b.at(a.x, a.y, z, math.degrees(math.atan2(d.y, d.x))):
        ln = d.length
        if plinth:
            b.box("cutstone", (0, -0.13, FOOT), (ln, 0.13, 0.22), grey(0.85), skip="z")
        for k in (0.36, h - 0.16):
            b.box("metal", (0, -0.02, k), (ln, 0.02, k + 0.045), IRON, skip="xX")
        n = max(1, round(ln / step))
        for i in range(n + 1):
            x = ln * i / n
            post = i % 7 == 0 or i == n
            r = 0.035 if post else 0.014
            b.box("metal", (x - r, -r, 0.2), (x + r, r, h + (0.1 if post else 0)), IRON, skip="zZ")
            b.cyl("metal", x, 0, h + (0.1 if post else 0) - 0.01, h + (0.27 if post else 0.13), r * 1.9, 0.004, 4, BRASS if post else IRON, cap=False)


def g_boxes(floors=(1,), n=2, ow=1.15):
    """Flower boxes under the windows of the given floors."""
    def go(b, m):
        for k in floors:
            z = m["zs"][k] + 0.62
            for o in spaced(2 * m["hx"], n, ow, 0, 1):
                x0, x1, y = o[0] - m["hx"] - 0.05, o[1] - m["hx"] + 0.05, m["y0"]
                b.box("timber", (x0, y - 0.36, z - 0.24), (x1, y - 0.1, z), (0.5, 0.42, 0.38))
                for i in range(3):
                    flowers(b, x0 + (x1 - x0) * (i + 0.5) / 3, y - 0.23, z - 0.02, 4, 0.2, 0.26)
    return go


# ---------------------------------------------------------------- the crescent

def front(b, w, floors, tint, seed, door_tint, mid=False, wall="brick"):
    """One house of the crescent: front at y 0, width 2w. floors: heights above G."""
    g = 0.62
    zs = [g]
    for h in floors:
        zs.append(zs[-1] + h)
    ww = 2 * w
    b.box("cutstone", (-w, -0.12, FOOT), (w, 0.3, g), grey(0.8), skip="z")
    dc = w if mid else (1.0 if seed % 2 else ww - 1.0)
    door = (dc - 0.62, dc + 0.62, g, g + 2.6)
    if mid:
        wins = [(0.35, 1.35, g + 0.8, g + 2.7), (ww - 1.35, ww - 0.35, g + 0.8, g + 2.7)]
    else:
        c = ww - 1.05 if seed % 2 else 1.05
        wins = [(c - 0.6, c + 0.6, g + 0.8, g + 2.7)]
    with b.at(-w, 0):
        holes = [("archdoor", door, {"leaves": 2 if mid else 1, "tint": door_tint})] + [("arch", o, {"rise": 0.4}) for o in wins]
        painted(b, "cutstone", ww, g, zs[1], [h[1] for h in holes], PORTLAND, 0.6)
        for h in holes:
            fill(b, "cutstone", PORTLAND, *(h if len(h) > 2 else (*h, {})))
        for i in range(1, 5):                   # joints of the rusticated ground floor
            z = g + (zs[1] - g) * i / 5
            if z > g + 2.95:
                b.box("cutstone", (0, -0.05, z), (ww, 0.02, z + 0.05), grey(0.6), skip="Y")
        n = 3 if mid else 2
        for k in range(1, len(floors)):
            lo, hi = zs[k], zs[k + 1]
            tall = k == 1
            ows = spaced(ww, n, 1.0, lo + (0.12 if tall else 0.75), hi - 0.55)
            painted(b, wall, ww, lo, hi, ows, tint, 0.85)
            for o in ows:
                b.window(o, 2, 5 if tall else 3, lintel="cutstone")
                if tall:
                    b.box("cutstone", (o[0] - 0.25, -0.24, o[3] + 0.26), (o[1] + 0.25, 0.0, o[3] + 0.4), grey(0.95))
    steps(b, dc - w, -0.12, g, 1.7, 4, "cutstone", grey(0.95), g / 4, 0.26)
    b.box("cutstone", (-w, -0.16, zs[1] - 0.16), (w, 0.04, zs[1] + 0.06), grey(0.95), skip="Y")
    balcony(b, -w + 0.12, w - 0.12, -0.02, zs[1] + 0.06, 0.8, IRON, "cutstone")
    for s in (-1, 1):                           # pilasters through the upper floors
        x = s * (w - 0.2)
        b.box("cutstone", (x - 0.2, -0.14, zs[1] + 0.1), (x + 0.2, 0.02, zs[-1] - 0.3), PORTLAND, skip="Yz")
        b.box("cutstone", (x - 0.28, -0.22, zs[-1] - 0.55), (x + 0.28, 0.02, zs[-1] - 0.3), PORTLAND, skip="Y")
    cornice(b, w, 0, zs[-1] + 0.08, 0.42, "cutstone", PORTLAND)
    return zs[-1]


def rs_crescent():
    """Five tall houses in a curve round the courtyard, a pediment and clock over the middle one, railed gardens before them."""
    b = Build("rs_crescent", 401)
    deep = 6.0
    for i, (a, half) in enumerate(HOUSES):
        rad, tan = math.radians(a), math.tan(math.radians(half))
        w, mid = REACH * tan, a == 0
        with b.at(REACH * math.sin(rad), REACH * math.cos(rad) - REACH, 0, -a):
            floors = (3.6, 3.5, 3.0, 2.8) if mid else (3.6, 3.5, 3.0)
            top = front(b, w, floors, PORTLAND if mid else b.tone(STOCK, 0.08), i + 1, DOORS[i], mid, "cutstone" if mid else "brick")
            wb = (REACH + deep) * tan
            for s in (-1, 1):                   # party walls and the back
                p = [(s * w, 0, 0), (s * wb, deep, 0), (s * wb, deep, top), (s * w, 0, top)]
                b.face("brick", p if s > 0 else p[::-1], STOCK)
            b.face("brick", [(wb, deep, 0), (-wb, deep, 0), (-wb, deep, top), (wb, deep, top)], STOCK)
            # Slate roof up to a lead flat, dormers.
            zr = top + 2.1
            wi, wr = (REACH + 1.2) * tan, (REACH + deep - 1.2) * tan
            blue = (0.8, 0.92, 1.05)
            b.face("slate", [(-w, -0.1, top), (w, -0.1, top), (wi, 1.2, zr), (-wi, 1.2, zr)], blue)
            b.face("slate", [(wb, deep, top), (-wb, deep, top), (-wr, deep - 1.2, zr), (wr, deep - 1.2, zr)], blue)
            b.face("slate", [(-wi, 1.2, zr), (wi, 1.2, zr), (wr, deep - 1.2, zr), (-wr, deep - 1.2, zr)], grey(0.8))
            b.beam("metal", (-wi, 1.2, zr), (wi, 1.2, zr), 0.16, 0.14, VERDIGRIS)
            for s in (-1, 1):
                p = [(s * w, -0.1, top), (s * wb, deep, top), (s * wr, deep - 1.2, zr), (s * wi, 1.2, zr)]
                b.face("brick", p if s > 0 else p[::-1], STOCK)
            if mid:
                # Pediment with a clock, the Aether lamp on top.
                gb = (-w - 0.15, top + 0.05), (w + 0.15, top + 0.05), (w + 0.15, top + 0.35), (0, top + 2.35), (-w - 0.15, top + 0.35)
                plate(b, "cutstone", list(gb), -0.3, 0.3, PORTLAND)
                for s in (-1, 1):
                    b.beam("cutstone", (s * (w + 0.3), -0.1, top + 0.38), (0, -0.1, top + 2.42), 0.9, 0.18, PORTLAND)
                clock(b, 0, -0.3, top + 1.1, 0.62)
                b.cyl("cutstone", 0, 0.0, top + 2.35, top + 2.9, 0.3, 0.22, 8, PORTLAND)
                b.cyl("aether", 0, 0.0, top + 2.95, top + 3.55, 0.2, sides=8)
                b.cyl("metal", 0, 0.0, top + 3.55, top + 4.0, 0.34, 0.03, 8, BRASS)
                b.light("aether", 0, -0.7, top + 3.2, 12)
            else:
                for x in (-0.9, 0.9):
                    dormer(b, x, 0.12, top + 0.25, 1.05, 1.45, -0.1, top, 1.6, "slate", blue, "plank", 0.5, i % 2 == 0)
            chimney(b, w - 0.1 if a >= 0 else -w + 0.1, 3.0, top - 0.2, zr + 1.5, 4, STOCK)
            s = 1 if (i + 1) % 2 else -1
            b.bracket_lamp(1.25 if mid else s * 0.15, -0.02, 3.3, 0.5, "aether" if mid else "glass")
            if mid:
                b.bracket_lamp(-1.25, -0.02, 3.3, 0.5, "aether")
    # The gardens in the bow of the curve; the railing is where the solid front is.
    y = -REACH * (1 - math.cos(math.radians(35))) - 1.05
    x = REACH * math.sin(math.radians(35)) - 0.1
    ring = [(REACH * math.sin(math.radians(t)), REACH * math.cos(math.radians(t)) - REACH) for t in range(35, -36, -7)]
    b.face("leaf", [(-x, y, 0.1), (x, y, 0.1)] + [(px, py + 0.1, 0.1) for px, py in ring], LAWN, (0, 1, 0))
    b.box("flags", (-1.1, y, FOOT), (1.1, -1.0, 0.14), grey(0.95), skip="z")
    for s in (-1, 1):
        p, q = sorted((s * 1.25, s * x))
        railing(b, (p, y), (q, y), 1.15)
        hedge(b, p + 0.25, y + 0.3, q - 0.25, y + 0.75, 0.85, 0.05)
        b.box("cutstone", (s * 1.45 - 0.24, y - 0.24, FOOT), (s * 1.45 + 0.24, y + 0.24, 1.5), PORTLAND, skip="z")
        b.box("cutstone", (s * 1.45 - 0.32, y - 0.32, 1.5), (s * 1.45 + 0.32, y + 0.32, 1.66), PORTLAND)
        b.cyl("glass", s * 1.45, y, 1.72, 2.1, 0.17, sides=8)
        b.cyl("metal", s * 1.45, y, 2.1, 2.34, 0.27, 0.03, 8, IRON)
        b.light("amber", s * 1.45, y - 0.4, 2.0, 9)
        for k, r in ((0.55, 0.62), (0.95, 0.46), (1.45, 0.3)):      # clipped yew
            b.cyl("leaf", s * 4.2, y + 1.9, k - 0.35, k + 0.35, r, r * 0.7, 9, b.tone(HEDGE, 0.2))
        for k in range(6):
            flowers(b, s * (2.0 + k * 0.9), y + 1.05, 0.08, 5, 0.3, 0.34)
        # Gate leaf, shut.
        for k in range(5):
            gx = s * (0.12 + k * 0.24)
            b.box("metal", (gx - 0.016, y - 0.016, 0.15), (gx + 0.016, y + 0.016, 1.05 + 0.07 * k), IRON, skip="zZ")
        for z in (0.25, 0.95):
            b.beam("metal", (s * 0.06, y, z), (s * 1.2, y, z), 0.04, 0.05, IRON)
    return b


# ---------------------------------------------------------------- houses

ROWS = {
    "rs_row_01": dict(w=6.5, heights=(3.4, 3.1, 2.8), wall="stucco", tint=CREAMY, win="arch", n=2, seed=41, side=-1, dormers=1,
                      door_tint=DOORS[0], gear=(g_gallery(1), g_boxes((2,)))),
    "rs_row_02": dict(w=7.5, heights=(3.4, 3.1, 2.8), wall="brick", upper="stucco", upper_tint=(0.80, 0.88, 0.90), head="mansard", dormers=2,
                      bays=("bay", -3.4, 0.7, 1.7), seed=42, pots=4, roof_tint=(0.8, 0.92, 1.05), door_tint=DOORS[1], gear=(g_boxes((2,)),)),
    "rs_row_03": dict(w=6.0, heights=(3.4, 3.0, 2.8, 2.6), wall="cutstone", tint=PORTLAND, upper="stucco", upper_tint=(0.93, 0.80, 0.66), head="flat",
                      seed=43, door_tint=DOORS[2], gear=(g_gallery(1), g_steam(2.75))),
    "rs_row_04": dict(w=7.0, heights=(3.4, 3.0), wall="brick", tint=STOCK, head="curved", bays=("oriel", -1.55, 0.7, 1.7), seed=44, pitch=0.95,
                      side=-1, door_tint=DOORS[4], pots=3),
    "rs_row_05": dict(w=6.5, heights=(3.4, 3.1, 2.7), wall="stucco", tint=(0.66, 0.78, 0.66), head="saddle", dormers=2, seed=45, bays=("bay", -2.9, 0.65, 1.5),
                      door_tint=DOORS[3], gear=(g_boxes((2,)),)),
    "rs_row_06": dict(w=7.0, heights=(3.4, 3.1, 2.8), wall="cutstone", tint=PORTLAND, upper="stucco", upper_tint=(0.90, 0.62, 0.55), head="mansard", dormers=2,
                      win="arch", seed=46, side=-1, door_tint=DOORS[2], gear=(g_gallery(1), g_boxes((2,)))),
}


def rs_mansion():
    """Block of flats: six storeys of brick and stone bands, a corner turret, iron balconies, a glazed porch."""
    b = Build("rs_mansion", 402)
    lo, hi = (-6.0, -4.6), (6.0, 4.6)
    zs = [0.7, 4.3, 7.3, 10.3, 13.2, 16.0]
    footing(b, lo, hi, 0.7, "cutstone", grey(0.85))
    g = [("arch", o) for o in (spaced(4.2, 2, 1.1, 1.6, 3.6, 0.8) + spaced(3.4, 2, 1.1, 1.6, 3.6, 7.6))]
    storey(b, "cutstone", lo, hi, zs[0], zs[1], g + [("archdoor", (5.35, 6.95, 0.7, 3.6), {"tint": DOORS[1]})], tint=PORTLAND)
    for k in range(1, 5):
        z0, z1 = zs[k], zs[k + 1]
        ows = [o for o in spaced(12.0, 6, 1.05, z0 + 0.7, z1 - 0.55)][:5]
        side = [("win", o) for o in spaced(9.2, 3, 1.0, z0 + 0.8, z1 - 0.6)]
        storey(b, "brick", lo, hi, z0, z1, [("win", o) for o in ows], side if k < 4 else [], [], [], PLUM if k < 4 else STOCK, 0.85)
        course(b, 6.0, -4.6, 4.6, z0 - 0.1, 0.22, 0.09, tint=PORTLAND)
        if k in (1, 3):
            for x in (-5.0, -1.0):
                balcony(b, x - 0.95, x + 2.95 if x < -2 else x + 0.95, -4.6, z0 + 0.12, 0.95)
    cornice(b, 6.0, -4.6, zs[5] + 0.05, 0.5, tint=PORTLAND)
    mansard(b, 6.0, -4.6, 4.6, zs[5], "slate", (0.8, 0.92, 1.05), "brick", PLUM, 2.6)
    for x in (-4.3, -1.5, 1.3):
        dormer(b, x, -4.5, zs[5] + 0.3, 1.3, 1.7, -4.6, zs[5], 2.7, "slate", (0.8, 0.92, 1.05), "plank", 0.6, x == -1.5)
    turret(b, 4.7, -3.7, 1.75, [(zs[0], zs[1], 1.7, 3.5)] + [(zs[k], zs[k + 1], zs[k] + 0.7, zs[k + 1] - 0.6) for k in range(1, 5)] + [(16.0, 19.0, 16.8, 18.4)],
           mat="brick", tint=PLUM, roof="metal", roof_tint=(0.42, 0.72, 0.62), tip=4.4)
    # Porch: a fan of glass on iron arms.
    b.slope("glass", ((-0.95, -5.9, 3.75), (1.25, -5.9, 3.75)), ((-0.95, -4.6, 4.2), (1.25, -4.6, 4.2)), 0.05, "metal", grey(0.6))
    for x in (-0.9, 1.2):
        b.beam("metal", (x, -4.6, 3.0), (x, -5.8, 3.72), 0.06, 0.06, VERDIGRIS)
    b.beam("metal", (-0.95, -5.9, 3.75), (1.25, -5.9, 3.75), 0.1, 0.12, BRASS)
    steps(b, 0.15, -4.72, 0.7, 2.4, 4, "cutstone", grey(0.95), 0.175, 0.28)
    for x in (-1.25, 1.55):
        b.bracket_lamp(x, -4.6, 3.1, 0.5)
    for x, n in ((-5.3, 4), (2.2, 5)):
        chimney(b, x, 1.0, zs[5], 21.2, n, PLUM)
    b.tube("metal", [(-5.75, -4.72, 0), (-5.75, -4.72, 15.4)], 0.09, 8, COPPER)
    b.flanges((-5.75, -4.72, 1.2), (-5.75, -4.72, 15), 0.09, 6)
    return b


def rs_school():
    """Board school: tall windows, a gable at each end, the bell in its own copper turret."""
    b = Build("rs_school", 403)
    lo, hi = (-7.4, -4.0), (7.4, 4.2)
    footing(b, lo, hi, 0.6, "cutstone", grey(0.85))
    eave = 7.2
    storey(b, "brick", lo, hi, 0.6, eave, [("win", o, {"cols": 3, "rows": 6}) for o in spaced(5.6, 3, 1.35, 1.7, 5.9, 4.6)],
           [("win", o) for o in spaced(8.2, 3, 1.1, 1.6, 3.6)], [], [("win", o) for o in spaced(8.2, 3, 1.1, 1.6, 3.6)], SOOTY)
    saddle(b, "slate", -7.4, 7.4, -4.0, 4.2, eave, eave + 3.9, 0.1, 0.35, (0.85, 0.9, 0.95))
    ends(b, "brick", -7.4, 7.4, -4.0, 4.2, eave, eave + 3.9, SOOTY)
    cornice(b, 7.4, -4.0, eave - 0.02, 0.28)
    for s in (-1, 1):                           # the two gabled wings, a door in each
        with b.at(s * 5.2, -4.0):
            w = 2.3
            o = (w - 0.65, w + 0.65, 0.6, 3.1)
            storey(b, "brick", (-w, -1.4), (w, 0.0), 0.6, eave + 0.6, [("archdoor", o, {"leaves": 2, "tint": DOORS[0] if s < 0 else DOORS[2]}), ("arch", (w - 0.75, w + 0.75, 4.5, 6.8))], tint=SOOTY)
            b.box("cutstone", (-w - 0.05, -1.5, FOOT), (w + 0.05, 0, 0.6), grey(0.85), skip="zY")
            with forward(b):
                saddle(b, "slate", -1.1, 4.0, -w, w, eave + 0.6, eave + 3.6, 0.0, 0.0, (0.85, 0.9, 0.95))
            curved(b, "brick", SOOTY, w, -1.4, eave + 0.6, eave + 4.3)
            oculus(b, 0, -1.42, eave + 1.8, 0.42)
            b.box("cutstone", (-1.35, -1.52, 3.78), (1.35, -1.38, 4.2), PORTLAND)
            for k in range(6):
                b.box("metal", (-1.05 + k * 0.38, -1.56, 3.88), (-0.88 + k * 0.38, -1.5, 4.1), BRASS, skip="Y")
            steps(b, 0, -1.5, 0.6, 2.0, 3, "cutstone", grey(0.95), 0.2, 0.3)
            b.bracket_lamp(-s * 1.4, -1.4, 3.5, 0.5)
    # Bell turret on the ridge.
    z = eave + 3.4
    b.box("brick", (-1.0, -0.9, z - 1.2), (1.0, 1.1, z + 0.6), SOOTY, skip="z")
    b.box("cutstone", (-1.15, -1.05, z + 0.6), (1.15, 1.25, z + 0.8), PORTLAND)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box("timber", (sx * 0.85 - 0.12, 0.1 + sy * 0.85 - 0.12, z + 0.8), (sx * 0.85 + 0.12, 0.1 + sy * 0.85 + 0.12, z + 2.7), (0.6, 0.55, 0.5), skip="z")
    lathe(b, "metal", 0, 0.1, [(0.6, z + 1.25), (0.5, z + 1.45), (0.36, z + 1.95), (0.12, z + 2.2)], 12, BRASS)
    spire(b, "metal", 0, 0.1, 1.45, z + 2.7, z + 5.6, 4, (0.42, 0.72, 0.62))
    b.cyl("metal", 0, 0.1, z + 5.5, z + 6.6, 0.05, 0.01, 6, BRASS)
    return b


def rs_carillon():
    """Bell tower over the quarter, seen between the roofs: brick shaft, four dials, open bell stage, copper cap."""
    b = Build("rs_carillon", 404)
    r = 3.0
    b.box("cutstone", (-r - 0.4, -r - 0.4, FOOT), (r + 0.4, r + 0.4, 3.0), PORTLAND, skip="z")
    b.box("brick", (-r, -r, 3.0), (r, r, 25.0), PLUM, skip="zZ")
    for z in (3.0, 10.0, 17.0, 24.6):
        b.box("cutstone", (-r - 0.2, -r - 0.2, z), (r + 0.2, r + 0.2, z + 0.45), PORTLAND)
    for t in range(4):
        with b.at(0, 0, 0, t * 90):
            for s in (-1, 1):
                b.box("brick", (s * r - 0.45, -r - 0.25, 3.0), (s * r + 0.45, -r + 0.2, 24.6), SOOTY, skip="zZ")
            for z in (5.2, 12.2):
                b.box("glass", (-0.45, -r - 0.05, z), (0.45, -r, z + 3.2), grey(0.9), skip="Y")
                b.box("cutstone", (-0.65, -r - 0.14, z - 0.2), (0.65, -r, z), PORTLAND)
            clock(b, 0, -r - 0.05, 20.8, 1.75)
            for s in (-1, 0, 1):
                b.box("cutstone", (s * r * 0.86 - 0.32, -r, 25.0), (s * r * 0.86 + 0.32, -r + 0.64, 30.0), PORTLAND, skip="z")
    b.box("cutstone", (-r - 0.3, -r - 0.3, 30.0), (r + 0.3, r + 0.3, 30.7), PORTLAND)
    for x, y, k in ((0, 0, 1.0), (-1.5, -1.3, 0.55), (1.5, 1.2, 0.6), (1.4, -1.4, 0.45)):
        z = 28.8 - 1.8 * k
        lathe(b, "metal", x, y, [(1.15 * k, z), (0.95 * k, z + 0.4 * k), (0.68 * k, z + 1.3 * k), (0.2, z + 1.8 * k)], 12, BRASS)
    b.cyl("aether", 0, 0, 25.1, 26.0, 0.5, sides=8)
    spire(b, "metal", 0, 0, r * 1.35, 30.7, 40.5, 8, (0.42, 0.72, 0.62))
    b.cyl("metal", 0, 0, 40.2, 43.0, 0.09, 0.02, 6, BRASS)
    return b


# ---------------------------------------------------------------- the street

def rs_treebed():
    """Railed bed at the kerb for a street tree (long axis X); the tree is set in it by its scene."""
    b = Build("rs_treebed", 411)
    x, y = 1.7, 0.72
    b.box("cutstone", (-x, -y, -0.25), (x, y, 0.2), grey(0.85), skip="z")
    b.face("soil", [(-x + 0.12, -y + 0.12, 0.215), (x - 0.12, -y + 0.12, 0.215), (x - 0.12, y - 0.12, 0.215), (-x + 0.12, y - 0.12, 0.215)], grey(0.7))
    for s in (-1, 1):
        railing(b, (-x + 0.06, s * (y - 0.07)), (x - 0.06, s * (y - 0.07)), 0.85, plinth=False, step=0.24)
        railing(b, (s * (x - 0.06), -y + 0.07), (s * (x - 0.06), y - 0.07), 0.85, plinth=False, step=0.24)
        hedge(b, min(s * 0.65, s * (x - 0.25)), -0.42, max(s * 0.65, s * (x - 0.25)), 0.42, 0.42, 0.2)
        for k in range(2):
            flowers(b, s * (0.55 + k * 0.6), -0.52, 0.2, 5, 0.22, 0.32)
    return b


def rs_garden():
    """A railed square of lawn with clipped corners, benches facing in and gates; its tree is set by the scene."""
    b = Build("rs_garden", 412)
    r = 4.2
    b.box("cutstone", (-r - 0.15, -r - 0.15, FOOT), (r + 0.15, r + 0.15, 0.12), grey(0.85), skip="z")
    b.face("leaf", [(-r, -r, 0.16), (r, -r, 0.16), (r, r, 0.16), (-r, r, 0.16)], LAWN, (0, 1, 0))
    b.box("ballast", (-r, -0.55, 0.1), (r, 0.55, 0.19), grey(1.1), skip="z")
    b.box("ballast", (-0.55, -r, 0.1), (0.55, r, 0.2), grey(1.1), skip="z")
    b.cyl("ballast", 0, 0, 0.1, 0.205, 1.75, sides=16, tint=grey(1.1))
    hoop(b, "cutstone", 1.0, 0.1, 0.55, 0.24, 12, PORTLAND)
    b.cyl("soil", 0, 0, 0.2, 0.45, 0.92, sides=12, tint=grey(0.7))
    for t in range(4):
        with b.at(0, 0, 0, t * 90):
            for s in (-1, 1):
                p, q = sorted((s * 0.6, s * r))
                railing(b, (p, -r), (q, -r), 1.1)
                hedge(b, min(s * 0.9, s * (r - 0.25)), -r + 0.25, max(s * 0.9, s * (r - 0.25)), -r + 0.7, 0.75, 0.1)
                b.box("cutstone", (s * 0.6 - 0.14, -r - 0.14, FOOT), (s * 0.6 + 0.14, -r + 0.14, 1.35), PORTLAND, skip="z")
                b.cyl("cutstone", s * 0.6, -r, 1.35, 1.6, 0.17, 0.05, 8, PORTLAND)
            for k in range(3):
                b.cyl("leaf", 2.7, -2.7, 0.15 + k * 0.45, 0.62 + k * 0.45, 0.6 - k * 0.16, 0.45 - k * 0.14, 8, b.tone(HEDGE, 0.2))
            for k in range(4):
                a = math.radians(20 + k * 17)
                flowers(b, 2.2 * math.cos(a), 2.2 * math.sin(a), 0.16, 5, 0.25, 0.32)
    return b


def rs_bandstand():
    """Eight iron posts under a copper cap, on a stone drum."""
    b = Build("rs_bandstand", 413)
    r = 2.9
    lathe(b, "cutstone", 0, 0, [(r + 0.25, FOOT), (r + 0.25, 0.75), (r + 0.4, 0.78), (r + 0.4, 0.92), (0.1, 0.93)], 16, PORTLAND)
    b.cyl("plank", 0, 0, 0.9, 0.95, r, sides=16)
    p = [(r * math.cos(math.tau * i / 8), r * math.sin(math.tau * i / 8)) for i in range(8)]
    for i in range(8):
        (x, y), (u, v) = p[i], p[(i + 1) % 8]
        b.cyl("metal", x, y, 0.92, 4.1, 0.075, 0.06, 8, VERDIGRIS)
        b.cyl("metal", x, y, 0.92, 1.25, 0.14, 0.1, 8, VERDIGRIS)
        b.beam("metal", (x, y, 4.05), (u, v, 4.05), 0.12, 0.2, VERDIGRIS)
        for t in (0.3, 0.7):
            m = (x + (u - x) * t, y + (v - y) * t)
            e = (x, y) if t < 0.5 else (u, v)
            b.beam("metal", (*e, 3.45), (*m, 3.97), 0.045, 0.07, BRASS)
        if i != 6:
            b.rail_guard([(x, y, 0.93), (u, v, 0.93)], 0.95, VERDIGRIS)
    spire(b, "metal", 0, 0, r * 1.12, 4.1, 5.7, 8, (0.42, 0.72, 0.62), 1.15)
    b.cyl("metal", 0, 0, 5.6, 6.1, 0.35, 0.25, 8, BRASS)
    b.cyl("aether", 0, 0, 6.1, 6.6, 0.17, sides=8)
    b.cyl("metal", 0, 0, 6.6, 7.0, 0.3, 0.02, 8, BRASS)
    b.lamp(0, 0, 4.3, "glass", 0.4, 0.22)
    with b.at(0, 0, 0, 22.5):
        for k in range(4):
            b.box("cutstone", (-0.8, -r - 0.4 - 0.3 * (k + 1), FOOT), (0.8, -r - 0.3 * k - 0.3, 0.92 - 0.19 * (k + 1)), grey(0.95), skip="z")
    return b


def rs_washing():
    """Two lines of washing across a street, 10 m along X between the eaves."""
    b = Build("rs_washing", 414)
    tints = ((0.95, 0.93, 0.88), (0.90, 0.88, 0.84), (0.55, 0.66, 0.78), (0.78, 0.34, 0.28), (0.90, 0.78, 0.48), (0.42, 0.52, 0.42), (0.95, 0.93, 0.88))
    for y, z0 in ((-1.05, 5.6), (1.05, 6.3)):
        def at(x):
            return z0 - 0.45 * (1 - (x / 5.0) ** 2)
        pts = [(x, y, at(x)) for x in (-5, -3, -1, 1, 3, 5)]
        b.tube("metal", pts, 0.018, 4, IRON)
        for s in (-1, 1):
            b.ring("metal", (s * 4.95, y, z0), (0, 1, 0), 0.13, 0.05, 10, IRON)
        x = -4.2
        while x < 3.7:
            kind, t = b.rnd.choice(("sheet", "shirt", "sheet", "sock", "shirt")), b.tone(b.rnd.choice(tints), 0.08)
            w = {"sheet": b.rnd.uniform(1.1, 1.7), "shirt": 0.72, "sock": 0.16}[kind]
            h = {"sheet": b.rnd.uniform(1.2, 1.6), "shirt": 0.85, "sock": 0.42}[kind]
            z = min(at(x), at(x + w)) - 0.01
            if kind == "sheet":
                n = 4
                for i in range(n):              # a few hanging folds, front and back
                    u, v = x + w * i / n, x + w * (i + 1) / n
                    p, q = (0.05 if i % 2 else -0.05), (-0.05 if i % 2 else 0.05)
                    f = [(u, y + p, z - h), (v, y + q, z - h), (v, y, z), (u, y, z)]
                    c = [mul(t, 0.75)] * 2 + [t] * 2
                    b.face("linen", f, c)
                    b.face("linen", f[::-1], c[::-1])
            elif kind == "shirt":
                b.box("linen", (x + 0.17, y - 0.03, z - h), (x + w - 0.17, y + 0.03, z), t)
                for s, sx in ((-1, x + 0.17), (1, x + w - 0.17)):
                    b.beam("linen", (sx, y, z - 0.08), (sx + s * 0.2, y, z - 0.5), 0.05, 0.17, t)
            else:
                for k in (0, 0.24):
                    b.box("linen", (x + k, y - 0.025, z - h), (x + k + 0.13, y + 0.025, z), t)
            x += w + b.rnd.uniform(0.15, 0.5)
    return b


def rs_letterbox():
    b = Build("rs_letterbox", 421)
    post = (0.62, 0.12, 0.10)
    lathe(b, "coachwork", 0, 0, [(0.34, -0.2), (0.34, 0.16), (0.27, 0.22), (0.27, 1.3), (0.35, 1.36), (0.35, 1.44), (0.2, 1.58), (0.03, 1.66)], 14, post)
    b.box("metal", (-0.14, -0.3, 1.1), (0.14, -0.2, 1.16), (0.05, 0.05, 0.06))
    b.box("metal", (-0.17, -0.31, 1.17), (0.17, -0.2, 1.21), BRASS)
    b.box("stucco", (-0.09, -0.29, 0.78), (0.09, -0.2, 0.98), (0.95, 0.92, 0.85))
    b.cyl("metal", 0, 0, 1.64, 1.76, 0.05, 0.02, 8, BRASS)
    return b


def rs_pram():
    """Perambulator: coachbuilt body, folding hood, four spoked wheels."""
    b = Build("rs_pram", 422)
    navy = (0.10, 0.14, 0.24)
    pts = [(-0.55, 0.72), (-0.35, 0.52), (0.35, 0.52), (0.55, 0.74), (0.55, 0.92), (-0.55, 0.92)]
    plate_y = (-0.24, 0.24)
    plate(b, "coachwork", pts, *plate_y, navy)
    b.box("linen", (-0.5, -0.2, 0.9), (0.5, 0.2, 0.97), (0.92, 0.88, 0.80))
    n = 5
    for i in range(n):
        a0, a1 = math.radians(95 + i * 19), math.radians(95 + (i + 1) * 19)
        p, q = ((-0.12 + 0.46 * math.cos(a), 0.92 + 0.46 * math.sin(a)) for a in (a0, a1))
        b.beam("sack", (p[0], 0, p[1]), (q[0], 0, q[1]), 0.5, 0.03, (0.16, 0.17, 0.2))
    for x, r in ((-0.36, 0.26), (0.36, 0.26)):
        for y in (-0.28, 0.28):
            b.ring("metal", (x, y, r + 0.02), (0, 1, 0), r, 0.04, 14, IRON)
            for k in range(4):
                a = math.pi * k / 4
                b.beam("metal", (x - r * math.cos(a), y, r + 0.02 - r * math.sin(a)), (x + r * math.cos(a), y, r + 0.02 + r * math.sin(a)), 0.015, 0.015, BRASS)
        b.beam("metal", (x, -0.28, r + 0.02), (x, 0.28, r + 0.02), 0.03, 0.03, IRON)
        b.beam("metal", (x, 0, r), (x * 0.6, 0, 0.54), 0.04, 0.04, BRASS)
    for y in (-0.2, 0.2):
        b.beam("metal", (0.5, y, 0.85), (0.85, y, 1.05), 0.03, 0.03, BRASS)
    b.beam("timber", (0.85, -0.24, 1.05), (0.85, 0.24, 1.05), 0.045, 0.045, (0.9, 0.7, 0.55))
    return b


def rs_bicycle():
    """A bicycle against its own stand (long axis X)."""
    b = Build("rs_bicycle", 423)
    green, r = (0.10, 0.26, 0.20), 0.34
    for x in (-0.52, 0.52):
        b.ring("metal", (x, 0, r), (0, 1, 0), r, 0.045, 16, (0.12, 0.12, 0.13))
        for k in range(5):
            a = math.pi * k / 5
            b.beam("metal", (x - r * math.cos(a), 0, r - r * math.sin(a)), (x + r * math.cos(a), 0, r + r * math.sin(a)), 0.01, 0.01, grey(0.8))
    crank, seat, head = (-0.06, 0, 0.3), (-0.2, 0, 0.82), (0.36, 0, 0.8)
    for p, q in ((crank, seat), (crank, head), (seat, head), (crank, (-0.52, 0, r)), (seat, (-0.52, 0, r)), ((0.33, 0, 0.92), (0.52, 0, r))):
        b.tube("metal", [p, q], 0.02, 6, green)
    b.box("hide", (-0.34, -0.08, 0.86), (-0.08, 0.08, 0.92), (0.6, 0.38, 0.24))
    b.tube("metal", [(0.24, -0.28, 0.98), (0.34, -0.2, 1.0), (0.34, 0.2, 1.0), (0.24, 0.28, 0.98)], 0.014, 6, BRASS)
    b.ring("metal", crank, (0, 1, 0), 0.1, 0.03, 10, BRASS)
    b.box("timber", (0.42, -0.17, 0.78), (0.74, 0.17, 1.0), (0.9, 0.74, 0.5))
    for x in (-0.3, 0.3):
        b.tube("metal", [(x, 0.12, -0.15), (x, 0.12, 0.5)], 0.025, 6, IRON)
    b.tube("metal", [(-0.3, 0.12, 0.5), (0.3, 0.12, 0.5)], 0.025, 6, IRON)
    return b


def rs_bins():
    """Dustbins and a crate of milk bottles by the area steps."""
    b = Build("rs_bins", 424)
    for x, y, t in ((-0.45, 0.05, grey(0.9)), (0.2, 0.12, (0.8, 0.78, 0.72))):
        lathe(b, "corrugated", x, y, [(0.26, -0.05), (0.31, 0.78)], 14, t)
        lathe(b, "metal", x, y, [(0.34, 0.76), (0.34, 0.83), (0.2, 0.93), (0.04, 0.95)], 14, grey(0.7))
        b.tube("metal", [(x - 0.1, y, 0.94), (x - 0.06, y, 1.02), (x + 0.06, y, 1.02), (x + 0.1, y, 0.94)], 0.018, 5, IRON)
    b.box("timber", (0.62, -0.2, 0.0), (1.1, 0.16, 0.24), (0.9, 0.74, 0.55))
    for i in range(4):
        for j in range(3):
            if b.rnd.random() < 0.8:
                b.cyl("stucco", 0.68 + i * 0.12, -0.14 + j * 0.12, 0.05, 0.36, 0.045, 0.025, 6, (0.97, 0.96, 0.92))
    return b


TOWN_RS = ("rs_treebed", "rs_letterbox", "rs_pram", "rs_bicycle", "rs_bins")
RESIDENCE = {k: row(**v) for k, v in ROWS.items()}
RESIDENCE |= {f.__name__: f for f in (rs_crescent, rs_mansion, rs_school, rs_carillon, rs_treebed, rs_garden, rs_bandstand, rs_washing,
                                      rs_letterbox, rs_pram, rs_bicycle, rs_bins)}

if __name__ == "__main__":
    export(RESIDENCE, lambda name: "town" if name in TOWN_RS else "buildings")
