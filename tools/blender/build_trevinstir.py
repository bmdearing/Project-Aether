"""Trevinstir's own buildings: row houses, shops, workshops, civic and harbour buildings, the fountain, street pieces.

Run headless:  blender -b --factory-startup --python tools/blender/build_trevinstir.py -- [name ...]
Writes assets/models/doodads/buildings/tv_*.glb, and small street pieces to assets/models/doodads/town/.
Fronts face -Y. Row houses fill their plot (WIDTH in tools/build_town.gd) edge to edge, so any two can share a wall:
nothing but thin roof edges passes the sides. New row houses only need a line in ROWS.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from town_kit import *  # noqa: E402,F403

G0 = 0.5        # ground floor above the pavement
TIMBER = (0.62, 0.56, 0.52)


# ---------------------------------------------------------------- row houses

def row(w=7.0, d=9.0, heights=(3.4, 3.0, 2.8), wall="brick", tint=WHITE, upper=None, upper_tint=WHITE, ground="house", paint=GREEN,
        n=2, ow=1.15, win="win", side=1, head="saddle", roof="slate", roof_tint=WHITE, pitch=1.0, dormers=0, bays=None, emblem=None,
        door_tint=(0.28, 0.40, 0.36), jetty=0.0, pots=3, seed=1, bands=True, gear=()):
    """One house of a terrace.
    ground: house, shop or arch (a cart way through). head: saddle, gable, stepped, curved, mansard, flat.
    bays: ("bay" from the ground | "oriel" | "tall" oriel through every upper floor, left edge x). upper: material above the shop."""
    def make():
        b = Build("row", seed)
        hx, hy = w / 2, d / 2
        zs = [G0]
        for h in heights:
            zs.append(zs[-1] + h)
        eave = zs[-1]
        up, ut = upper or wall, upper_tint if upper else tint
        if up == "frame":
            up = "stucco"
        footing(b, (-hx + 0.14, -hy), (hx - 0.14, hy), G0)
        # Ground floor.
        z1 = zs[1]
        bx = bays[1] if bays else 0
        if ground == "shop":
            holes, door, windows = shop_holes(w, G0, z1, side, w > 8.5, mul(paint, 1.3))
        elif ground == "arch":
            holes, door = [], None
        else:
            c = w - 1.15 if side > 0 else 1.15
            door = (c - 0.6, c + 0.6, G0, G0 + 2.65)
            holes = [("archdoor", door, {"leaves": 1, "tint": door_tint})] if win == "arch" else [("door", door, {"transom": 0.45, "tint": door_tint})]
            if not (bays and bays[0] == "bay"):
                m = max(1, n - 1)
                room = w - 2.1
                holes += [(win, o, {"cols": 2, "rows": 4}) for o in spaced(room, m, ow, G0 + 0.85, G0 + 2.65, 0.1 if side > 0 else 2.0)]
        back = [("win", (0.9, 2.0, z + 0.9, z + 2.3)) for z in zs[:-1]] + [("win", (w - 2.0, w - 0.9, z + 0.9, z + 2.3)) for z in zs[1:-1]] + [("door", (w - 2.1, w - 1.0, G0, G0 + 2.2))]
        if ground == "arch":
            # Two piers and a vaulted way between them.
            a = 1.55
            for s in (-1, 1):
                x0, x1 = (-hx, -a) if s < 0 else (a, hx)
                storey(b, wall, (x0, -hy), (x1, hy), G0 - 0.5, z1, [("win", ((x1 - x0) / 2 - 0.4, (x1 - x0) / 2 + 0.4, 1.4, 2.7), {"cols": 1})] if x1 - x0 > 1.5 else [], tint=tint)
            b.face("plank", [(-a, hy, z1), (a, hy, z1), (a, -hy, z1), (-a, -hy, z1)], grey(0.4))
            for y, t in ((-hy, 0), (hy, 180)):
                with b.at(0, y, 0, t):
                    with b.at(-a, 0):
                        b.wall(wall, 2 * a, z1 - 1.3, z1, [(0.001, 2 * a - 0.001, z1 - 1.299, z1 - 0.12)], foot=1.0)
                        arch(b, wall, (0.0, 2 * a, -0.3, z1 - 0.12), 1.15, "cutstone", tint, wide=0.34)
            for k in range(5):
                y = -hy + 1 + k * (d - 2) / 4
                b.girder((-a, y, z1 - 0.18), (a, y, z1 - 0.18), 0.22)
            b.box("stone", (-a, -hy, FOOT), (a, hy, 0.04), grey(0.7), skip="z")
            with b.at(0, -hy + 2.2):
                b.lamp(0, 0, z1 - 0.3)
        else:
            storey(b, wall, (-hx, -hy), (hx, hy), G0, z1, holes, [], [k for k in back if k[1][3] < z1], tint=tint)
            c = (door[0] + door[1]) / 2 - hx
            steps(b, c, -hy - 0.12, G0, door[1] - door[0] + 0.5, 3, "cutstone", grey(0.95), G0 / 3, 0.3)
            if ground == "house":
                s = -side
                b.bracket_lamp(c + s * 0.95, -hy, G0 + 2.5, 0.45, "aether" if seed % 5 == 0 else "glass")
        if ground == "shop":
            shopfront(b, hx, -hy, G0, z1, paint, door, windows, name=emblem or "goods")
        # Upper floors, each a little further out if the house is jettied.
        y0 = -hy
        for k in range(1, len(heights)):
            lo, hi = zs[k], zs[k + 1]
            y0 -= jetty if k == 1 else 0
            wins = [(win, o, {"cols": 2, "rows": 4 if hi - lo > 2.9 else 3, **({"sill": "timber", "lintel": "timber"} if upper in ("frame", "plank") else {})})
                    for o in spaced(w, n, ow, lo + 0.75, hi - 0.62)]
            if bays:
                bw = 2 * bays[2] + bays[3]
                wins = [q for q in wins if q[1][1] - hx < bx - 0.1 or q[1][0] - hx > bx + bw + 0.1 or (bays[0] == "oriel" and k > 1)]
            storey(b, up, (-hx, y0), (hx, hy), lo, hi, wins, [], [q for q in back if lo < q[1][3] < hi], tint=ut, foot=0.85)
            if upper == "frame":
                timbers(b, -hx, hx, y0, lo, hi, n * 2, [(0, 1), (n * 2 - 1, -1)] if k % 2 else [(0, -1), (n * 2 - 1, 1)])
            elif bands:
                course(b, hx, y0, hy, lo - 0.08, 0.18, 0.06)
        if jetty:
            b.face("plank", [(-hx, y0, zs[1]), (-hx, -hy, zs[1]), (hx, -hy, zs[1]), (hx, y0, zs[1])], grey(0.5))
            for i in range(round(w / 0.8)):
                x = -hx + 0.2 + i * (w - 0.4) / (round(w / 0.8) - 1)
                b.box("timber", (x - 0.09, y0 - 0.1, zs[1] - 0.2), (x + 0.09, -hy, zs[1]), TIMBER)
        if bays:
            kind, x, bd, bw = bays
            floors = [(zs[k], zs[k + 1], zs[k] + 0.7, zs[k + 1] - 0.55) for k in range(len(heights))]
            floors = floors[:2] if kind == "bay" else floors[1:2] if kind == "oriel" else floors[1:]
            bay(b, x, y0, bd, bw, floors, up if kind != "bay" else wall, ut if kind != "bay" else tint, "stone" if kind == "bay" else None,
                (VERDIGRIS, IRON, COPPER)[seed % 3], cols=2 if bw < 1.6 else 3)
        # What meets the sky.
        depth = hy - y0
        ridge = eave + (depth / 2) * pitch
        rise = 0.0
        if head == "saddle":
            saddle(b, roof, -hx, hx, y0, hy, eave, ridge, 0.0, 0.32, roof_tint)
            ends(b, up, -hx, hx, y0, hy, eave, ridge, ut)
            cornice(b, hx, y0, eave - 0.02, 0.28, "timber" if upper in ("frame", "plank") else "cutstone", TIMBER if upper in ("frame", "plank") else grey(0.9))
            rise = pitch
        elif head in ("gable", "stepped", "curved"):
            ridge = eave + hx * pitch * 1.15
            with forward(b):
                saddle(b, roof, y0 + (0.3 if head != "gable" else 0.0), hy, -hx, hx, eave, ridge, 0.0 if head != "gable" else 0.32, 0.0, roof_tint)
                ends(b, up, y0, hy, -hx, hx, eave, ridge, ut)
            if head == "stepped":
                stepped(b, up, ut, hx, y0, eave, ridge, 5)
            elif head == "curved":
                curved(b, up, ut, hx, y0, eave, ridge + 0.7)
            elif upper == "frame":
                timbers(b, -hx, hx, y0, eave - 0.1, eave + 0.1, 1)
                b.beam("timber", (0, y0 - 0.03, eave), (0, y0 - 0.03, ridge - 0.3), 0.08, 0.2, TIMBER)
                for s in (-1, 1):
                    b.beam("timber", (s * hx * 0.5, y0 - 0.03, eave), (s * hx * 0.12, y0 - 0.03, eave + (ridge - eave) * 0.75), 0.07, 0.16, TIMBER)
            oculus(b, 0, y0 - 0.02, eave + (ridge - eave) * 0.42, min(0.5, w * 0.075))
            course(b, hx, y0, hy, eave - 0.1, 0.18, 0.06)
        elif head == "mansard":
            cornice(b, hx, y0, eave, 0.34)
            mansard(b, hx, y0, hy, eave, roof, roof_tint, up, ut)
            rise, ridge = 2.7 / 0.95, eave + 3.3
        elif head == "flat":
            cornice(b, hx, y0, eave + 0.05, 0.42)
            flat(b, hx, y0, hy, eave, 0.8, up, ut)
            ridge = eave + 0.8
        for i in range(dormers):
            cx = -hx + (i + 0.5) * w / dormers
            if head == "mansard":
                dormer(b, cx, y0 + 0.08, eave + 0.3, 1.3, 1.75, y0, eave, rise, roof, roof_tint, "plank", 0.6, seed % 2 == 0)
            else:
                dormer(b, cx, y0 + 0.7, eave + 0.7 * rise - 0.1, 1.4, 1.5, y0, eave, rise, roof, roof_tint)
        if pots:
            s = -side
            y = 0.3 if head in ("saddle", "mansard") else hy * 0.45
            chimney(b, s * (hx - 0.42), y, eave - 0.2, ridge + 1.3, pots, tint)
        if emblem:
            sign(b, -side * (hx - 0.3), -hy, z1 + 0.35 + (0.3 if jetty else 0), emblem, paint)
        gutter_side = -side
        if head in ("saddle", "mansard"):
            gutter(b, hx, y0 - (0.3 if head == "saddle" else 0.36), eave - (0.3 * rise if head == "saddle" else 0.02), gutter_side, COPPER if seed % 2 else IRON)
        for g in gear:
            g(b, dict(hx=hx, hy=hy, y0=y0, zs=zs, eave=eave, ridge=ridge))
        return b
    return make


# ---- gear a row house can carry: each takes (b, sizes)

def g_steam(x):
    """Copper riser up the front with branches at each floor and a gauge."""
    def go(b, m):
        y = m["y0"] - 0.12
        b.tube("metal", [(x, y, 0.0), (x, y, m["eave"] - 0.45)], 0.08, 8, COPPER)
        b.flanges((x, y, 0.8), (x, y, m["eave"] - 0.8), 0.08, len(m["zs"]) + 1)
        for z in m["zs"][1:-1]:
            b.tube("metal", [(x, y, z + 0.3), (x + 0.5, y, z + 0.3), (x + 0.5, y + 0.2, z + 0.3)], 0.045, 6, COPPER)
        b.gauge(x + 0.3, y + 0.12, 1.75, 0.13)
        valve(b, x, y - 0.16, 1.2, 0.17)
    return go


def g_tank(x, r=0.85):
    """Water tank on legs on a flat roof."""
    def go(b, m):
        z = m["eave"]
        for sx in (-1, 1):
            for sy in (-1, 1):
                b.beam("metal", (x + sx * r * 0.7, 1 + sy * r * 0.7, z), (x + sx * r * 0.7, 1 + sy * r * 0.7, z + 1.3), 0.1, 0.1, RUSTED)
        tank(b, x, 1, z + 1.3, z + 3.2, r, "plate", (0.7, 0.55, 0.48), RUSTED)
    return go


def g_mast(x, h=4.5):
    return lambda b, m: mast(x, 1.2, m["ridge"] - 0.8, m["ridge"] + h)(b)


def g_gallery(floor, x0=None, x1=None):
    return lambda b, m: balcony(b, x0 if x0 is not None else -m["hx"] + 0.2, x1 if x1 is not None else m["hx"] - 0.2, m["y0"], m["zs"][floor], 1.0)


def g_hoist(b, m):
    """Beam and hook over a loading door in the gable."""
    y, z = m["y0"], m["ridge"] - 0.75
    b.girder((0, y + 0.3, z), (0, y - 1.6, z), 0.24)
    b.tube("metal", [(0, y - 1.35, z - 0.1), (0, y - 1.35, z - 1.5)], 0.025, 5, IRON)
    b.ring("metal", (0, y - 1.35, z - 0.25), (1, 0, 0), 0.18, 0.07, 10, BRASS)
    b.cyl("metal", 0, y - 1.35, z - 1.8, z - 1.5, 0.05, 0.12, 6, IRON)


def g_awning(x0, x1, tint):
    return lambda b, m: awning(x0, x1, m["y0"], m["zs"][1] - 0.75, tint, 5, 1.3)(b)


def g_fan(x, z):
    def go(b, m):
        b.tube("metal", [(x, m["y0"] + 0.02, z), (x, m["y0"] - 0.1, z)], 0.55, 16, IRON)
        fan(b, (x, m["y0"] - 0.16, z), (0, -1, 0), 0.45, 6, BRASS)
    return go


def g_stairs(b, m):
    """Iron fire stairs zigzagging between galleries on every upper floor."""
    x0, x1, y = -m["hx"] + 0.3, m["hx"] - 0.3, m["y0"]
    for k, z in enumerate(m["zs"][1:-1]):
        balcony(b, x0, x1, y, z, 1.15)
        if k:
            lo = m["zs"][k]
            a, c = (x0 + 0.5, x0 + 2.9) if k % 2 else (x1 - 0.5, x1 - 2.9)
            for yy in (y - 1.0, y - 0.5):
                b.beam("metal", (a, yy, lo), (c, yy, z), 0.05, 0.14, IRON)
            for i in range(9):
                t = (i + 0.5) / 9
                b.box("metal", (a + (c - a) * t - 0.12, y - 1.0, lo + (z - lo) * t), (a + (c - a) * t + 0.12, y - 0.5, lo + (z - lo) * t + 0.03), IRON)


ROWS = {
    # tall and plain brick, dormer in slate
    "tv_row_01": dict(w=6.0, heights=(3.4, 3.0, 2.8), dormers=1, seed=1, side=1),
    "tv_row_02": dict(w=7.5, heights=(3.4, 3.1, 2.9), tint=STOCK, win="arch", n=3, ow=1.05, dormers=2, seed=2, side=-1, door_tint=(0.45, 0.16, 0.13)),
    "tv_row_03": dict(w=7.0, heights=(3.4, 3.0), head="mansard", dormers=2, bays=("bay", -3.2, 0.7, 1.7), seed=3, pots=4, roof_tint=(0.8, 0.92, 1.1)),
    # street gables
    "tv_row_04": dict(w=6.5, heights=(3.4, 3.0, 2.8), head="stepped", tint=PLUM, seed=4, pitch=1.25, side=-1),
    "tv_row_05": dict(w=7.5, heights=(3.5, 3.1), head="curved", tint=STOCK, win="arch", seed=5, pitch=0.95, bays=("oriel", -1.55, 0.7, 1.7), n=3, ow=1.0),
    "tv_row_06": dict(w=6.0, heights=(3.2, 2.8), upper="frame", upper_tint=CREAM, head="gable", jetty=0.45, pitch=1.25, seed=6, roof="shingle", pots=2),
    # plaster and half timber
    "tv_row_07": dict(w=8.0, heights=(3.2, 2.8, 2.6), upper="frame", upper_tint=(0.90, 0.74, 0.52), jetty=0.4, n=3, ow=1.0, dormers=0, seed=7, roof="claytile", side=-1, pitch=0.95),
    "tv_row_08": dict(w=7.0, heights=(3.4, 3.0, 2.8), upper="stucco", upper_tint=(0.60, 0.68, 0.62), head="flat", n=3, ow=1.0, seed=8, gear=(g_tank(1.6),)),
    "tv_row_09": dict(w=5.5, heights=(3.2, 2.9, 2.8, 2.6), tint=SOOTY, head="flat", seed=9, side=-1, gear=(g_steam(2.35),), door_tint=(0.24, 0.30, 0.48)),
    "tv_row_10": dict(w=6.5, heights=(3.2, 2.8), upper="plank", upper_tint=(0.85, 0.95, 1.0), head="gable", roof="corrugated", pitch=1.0, seed=10, gear=(g_mast(1.8),), bands=False),
    # low workers' houses
    "tv_row_11": dict(w=6.0, heights=(3.0, 1.9), n=2, ow=0.9, head="saddle", roof="corrugated", roof_tint=(0.95, 0.72, 0.6), pitch=0.8, seed=11, pots=2, tint=SOOTY, bands=False),
    "tv_row_12": dict(w=7.0, d=8.0, heights=(3.1,), wall="stone", tint=(1.15, 1.08, 1.0), head="saddle", dormers=2, seed=12, pots=3, side=-1, pitch=1.15, door_tint=(0.24, 0.30, 0.48)),
    # the tall ones
    "tv_row_13": dict(w=9.0, d=10.0, heights=(3.3, 2.8, 2.8, 2.8, 2.6), n=4, ow=1.0, tint=SOOTY, head="flat", seed=13, gear=(g_stairs, g_tank(-2.4, 1.0))),
    "tv_row_14": dict(w=8.0, heights=(3.5, 3.1, 2.9), wall="cutstone", tint=(0.96, 0.92, 0.84), upper="brick", upper_tint=WHITE, head="mansard", dormers=3, bays=("tall", -1.6, 0.7, 1.8), n=3, ow=0.95, seed=14, roof_tint=(0.62, 0.85, 0.76)),
    "tv_row_15": dict(w=8.0, heights=(3.9, 3.0, 2.8), ground="arch", n=3, ow=1.0, tint=WHITE, dormers=1, seed=15, bays=("oriel", -1.45, 0.6, 1.7)),
    # shops
    "tv_shop_01": dict(w=7.0, heights=(3.7, 3.0, 2.7), ground="shop", paint=GREEN, emblem="mug", seed=21, head="saddle", dormers=1, n=2, tint=WHITE),
    "tv_shop_02": dict(w=8.0, heights=(3.7, 3.0), ground="shop", paint=NAVY, emblem="fish", seed=22, side=-1, head="curved", tint=PALE, pitch=0.9, n=3, ow=1.0, gear=(g_awning(-2.2, 3.5, (0.20, 0.34, 0.55)),)),
    "tv_shop_03": dict(w=6.5, heights=(3.6, 2.8, 2.6), ground="shop", paint=WINE, emblem="vial", seed=23, upper="frame", upper_tint=CREAM, jetty=0.35, head="gable", roof="shingle", pitch=1.2, n=2),
    "tv_shop_04": dict(w=9.0, heights=(3.8, 3.0, 2.8), ground="shop", paint=TEAL, emblem="cog", seed=24, side=0, head="mansard", dormers=3, n=4, ow=1.0, tint=STOCK, win="arch", pots=4),
    "tv_shop_05": dict(w=7.0, heights=(3.6, 2.9), ground="shop", paint=OCHRE, emblem="key", seed=25, head="stepped", tint=SOOTY, pitch=1.1, n=2, side=-1, gear=(g_awning(-1.5, 3.1, (0.62, 0.22, 0.14)),)),
}


# ---------------------------------------------------------------- standing alone

def tv_cottage():
    """Harbour family's house: stone below, tarred boards above, a net loft over the lean-to."""
    b = Build("tv_cottage", 31)
    lo, hi = (-3.8, -3.2), (3.8, 3.2)
    footing(b, lo, hi, G0, "rock")
    storey(b, "stone", lo, hi, G0, 3.2, [("door", (3.2, 4.4, G0, 2.75), {"tint": (0.24, 0.42, 0.5)}), ("win", (1.0, 2.3, 1.3, 2.7)), ("win", (5.3, 6.6, 1.3, 2.7))], [("win", (2.5, 3.7, 1.3, 2.6))], [("win", (3.0, 4.2, 1.3, 2.6))], [], (1.1, 1.05, 1.0))
    saddle(b, "slate", -3.8, 3.8, -3.2, 3.2, 3.2, 6.6, 0.35, 0.4)
    ends(b, "plank", -3.8, 3.8, -3.2, 3.2, 3.2, 6.6, (0.6, 0.5, 0.46))
    dormer(b, -1.7, -2.5, 3.85, 1.4, 1.45, -3.2, 3.2, 1.06, cheek="plank")
    dormer(b, 1.7, -2.5, 3.85, 1.4, 1.45, -3.2, 3.2, 1.06, cheek="plank")
    chimney(b, 3.4, 0, 3.0, 7.6, 2, mat="stone")
    steps(b, 0, -3.35, G0, 1.7, 3, "stone", grey(1.0), G0 / 3)
    b.bracket_lamp(0.95, -3.2, 2.7, 0.45)
    shed(-3.8, -2.2, 2.4, 2.7, "plank", "corrugated", (0.8, 0.9, 1.0))(b)
    mast(3.2, 2.6, 3.0, 9.0)(b)
    return b


def tv_villa():
    """A mill owner's house: corner tower, porch on iron posts, conservatory of glass and copper."""
    b = Build("tv_villa", 32)
    lo, hi = (-5.4, -4.4), (5.4, 4.4)
    g1, u1 = 4.1, 7.5
    footing(b, lo, hi, 0.75, "cutstone", grey(0.85))
    A = [("arch", o) for o in spaced(5.2, 2, 1.2, 1.7, 3.5, 5.3)]
    storey(b, "brick", lo, hi, 0.75, g1, [("archdoor", (3.6, 5.0, 0.75, 3.6), {"tint": (0.35, 0.14, 0.12)})] + A, [("win", o) for o in spaced(8.8, 3, 1.2, 1.7, 3.4)], [("win", o) for o in spaced(10.8, 3, 1.2, 1.7, 3.4)], [("win", (5.6, 6.8, 1.7, 3.4))], STOCK)
    storey(b, "brick", lo, hi, g1, u1, [("arch", (3.7, 4.9, 5.0, 6.8))] + [("arch", (o[0], o[1], 5.0, 6.8)) for _, o in A], [("win", o) for o in spaced(8.8, 3, 1.2, 5.0, 6.7)], [("win", o) for o in spaced(10.8, 3, 1.2, 5.0, 6.7)], [("win", (5.6, 6.8, 5.0, 6.7))], STOCK, 0.85)
    course(b, 5.4, -4.4, 4.4, g1 - 0.1, 0.22)
    cornice(b, 5.4, -4.4, u1, 0.45)
    hip(b, "slate", lo, hi, u1, 11.4, 0.55, 1.4, (0.8, 0.92, 1.05), trim_tint=VERDIGRIS)
    dormer(b, 1.9, -3.5, 8.25, 1.5, 1.5, -4.4, u1, 0.85, "slate", (0.8, 0.92, 1.05))
    turret(b, -4.7, -3.9, 1.95, [(0.75, g1, 1.6, 3.4), (g1, u1, 4.9, 6.8), (u1, 10.4, 8.2, 9.8)], tint=STOCK, roof_tint=(0.42, 0.72, 0.62), roof="metal", tip=4.2)
    # Porch.
    b.box("cutstone", (-2.3, -6.4, FOOT), (4.9, -4.4, 0.72), grey(0.9), skip="z")
    posts(b, -2.1, 4.7, -6.2, 0.72, 3.55, 5, VERDIGRIS)
    b.slope("corrugated", ((-2.6, -6.7, 3.5), (5.2, -6.7, 3.5)), ((-2.6, -4.4, 4.15), (5.2, -4.4, 4.15)), 0.08)
    b.box("metal", (-2.4, -6.3, 3.36), (5.0, -6.1, 3.52), VERDIGRIS)
    b.rail_guard([(-0.3 + 0.7, -6.2, 0.72), (4.7, -6.2, 0.72), (4.7, -4.5, 0.72)], 0.9)
    steps(b, -1.0, -6.4, 0.72, 2.2, 4, "cutstone", grey(0.95), 0.18)
    with b.at(-1.0, -5.6):
        b.lamp(0, 0, 3.4, "aether")
    # Conservatory.
    x0, x1, y0, y1 = 5.4, 8.2, -1.6, 3.0
    b.box("brick", (x0, y0, FOOT), (x1, y1, 0.95), STOCK, skip="xz")
    for p, q in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1))):
        n = 4
        for i in range(n):
            a, c = (Vector((*p, 0)).lerp(Vector((*q, 0)), (i + k) / n) for k in (0, 1))
            b.face("glass", [(a.x, a.y, 0.95), (c.x, c.y, 0.95), (c.x, c.y, 3.0), (a.x, a.y, 3.0)], grey(0.7))
            b.beam("metal", (a.x, a.y, 0.9), (a.x, a.y, 3.05), 0.08, 0.08, VERDIGRIS)
        b.beam("metal", (*p, 3.0), (*q, 3.0), 0.12, 0.12, VERDIGRIS)
        b.beam("metal", (*p, 2.1), (*q, 2.1), 0.05, 0.05, VERDIGRIS)
    b.slope("metal", ((x1 + 0.15, y0 - 0.15, 3.0), (x1 + 0.15, y1 + 0.15, 3.0)), ((x0, y0 - 0.15, 3.9), (x0, y1 + 0.15, 3.9)), 0.06, "metal", VERDIGRIS)
    chimney(b, 4.7, 1.2, u1, 12.4, 4, STOCK)
    chimney(b, -3.6, 2.4, u1, 12.0, 3, STOCK, False)
    return b


def tv_inn():
    """The Copper Kettle's frontage: two timbered gables, a long gallery, a carriage arch and a kettle for a sign."""
    b = Build("tv_inn", 33)
    hx, hy, g1, u1, a1 = 7.5, 5.0, 4.0, 7.0, 9.7
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, G0)
    front = [("gate", (0.7, 3.5, G0 - 0.4, 3.5), {"tint": (0.4, 0.3, 0.24)}), ("archdoor", (6.7, 8.3, G0, 3.4), {"tint": (0.5, 0.18, 0.12)})] + [("arch", o, {"cols": 3}) for o in spaced(6.0, 3, 1.4, 1.35, 3.2, 8.6)] + [("arch", (4.4, 5.7, 1.35, 3.2))]
    storey(b, "brick", lo, hi, G0, g1, front, [("win", o) for o in spaced(10, 3, 1.2, 1.4, 3.1)], [("win", o) for o in spaced(15, 5, 1.2, 1.4, 3.1)], [("win", o) for o in spaced(10, 3, 1.2, 1.4, 3.1)])
    W = {"sill": "timber", "lintel": "timber"}
    for k, (z0, z1) in enumerate(((g1, u1), (u1, a1))):
        y0 = -hy - 0.5
        storey(b, "stucco", (-hx - 0.0, y0), (hx, hy), z0, z1, [("win", o, W) for o in spaced(15, 6, 1.1, z0 + 0.85, z1 - 0.6)], [("win", o, W) for o in spaced(10, 3, 1.1, z0 + 0.85, z1 - 0.6)], [("win", o, W) for o in spaced(15, 5, 1.1, z0 + 0.85, z1 - 0.6)], [("win", o, W) for o in spaced(10, 3, 1.1, z0 + 0.85, z1 - 0.6)], CREAM, 0.85)
        timbers(b, -hx, hx, y0, z0, z1, 12, [(0, 1), (11, -1), (5, 1), (6, -1)] if k else [(0, -1), (11, 1)])
    b.face("plank", [(-hx, -hy - 0.5, g1), (-hx, -hy, g1), (hx, -hy, g1), (hx, -hy - 0.5, g1)], grey(0.5))
    saddle(b, "claytile", -hx, hx, -hy - 0.5, hy, a1, 13.6, 0.35, 0.45)
    ends(b, "stucco", -hx, hx, -hy - 0.5, hy, a1, 13.6, CREAM)
    for cx in (-4.4, 4.4):      # cross gables
        with b.at(cx, 0, 0, 90):
            saddle(b, "claytile", -hy - 0.55, 0.0, -2.5, 2.5, a1, 13.0, 0.4, 0.35)
        y = -hy - 0.53
        b.face("stucco", [(cx - 2.5, y, a1), (cx + 2.5, y, a1), (cx, y, 13.0)], CREAM)
        b.beam("timber", (cx, y - 0.02, a1), (cx, y - 0.02, 12.7), 0.08, 0.2, TIMBER)
        for s in (-1, 1):
            b.beam("timber", (cx + s * 1.6, y - 0.02, a1), (cx + s * 0.2, y - 0.02, 11.9), 0.07, 0.16, TIMBER)
        oculus(b, cx, y - 0.06, a1 + 1.0, 0.42, TIMBER)
    balcony(b, -1.9, 1.9, -hy - 0.5, u1, 1.1, VERDIGRIS)
    # The kettle.
    x, y = 0.0, -hy - 2.3
    b.beam("metal", (x, -hy - 0.5, 6.3), (x, y - 0.2, 6.3), 0.09, 0.09, IRON)
    b.beam("metal", (x, y, 6.3), (x, y, 5.95), 0.03, 0.03, IRON)
    lathe(b, "metal", x, y, [(0.30, 4.95), (0.52, 5.1), (0.55, 5.3), (0.42, 5.6), (0.2, 5.72), (0.06, 5.75), (0.07, 5.85), (0.0, 5.95)], 14, COPPER)
    b.tube("metal", [(x + 0.45, y, 5.2), (x + 0.72, y, 5.35), (x + 0.85, y, 5.62)], [0.12, 0.08, 0.05], 8, COPPER)
    b.ring("metal", (x, y, 5.7), (0, 1, 0), 0.42, 0.05, 14, BRASS)
    c = -hx + 7.5
    steps(b, c, -hy - 0.12, G0, 2.4, 3, "cutstone", grey(0.95), G0 / 3)
    b.bracket_lamp(-1.35, -hy, 3.3, 0.7)
    b.bracket_lamp(1.05, -hy, 3.3, 0.7)
    chimney(b, -hx + 0.5, 1.8, a1, 14.9, 4)
    chimney(b, hx - 0.5, 1.8, a1, 14.9, 4)
    for i in range(3):
        drum(b, 6.4 - i * 0.75, -hy - 0.55, 0.0, (0.5, 0.36, 0.26), "timber")
    return b


def tv_hall():
    """Guildhall: arcaded stone front, council windows, and a clock tower with its works in the open."""
    b = Build("tv_hall", 34)
    hx, hy, g0, g1, u1 = 8.5, 6.0, 1.0, 5.4, 10.4
    S, D = (1.0, 0.95, 0.86), (0.9, 0.86, 0.78)
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0, "cutstone", grey(0.8), 0.25)
    sides = [("win", o) for o in spaced(12, 4, 1.3, 2.1, 4.3)]
    storey(b, "cutstone", lo, hi, g0, g1, [("arch", o, {"cols": 3}) for o in spaced(5.6, 2, 1.7, 1.9, 4.6, 0.3)] + [("archdoor", (7.3, 9.7, g0, 4.9), {"tint": (0.32, 0.20, 0.14)})] + [("arch", o, {"cols": 3}) for o in spaced(5.6, 2, 1.7, 1.9, 4.6, 11.1)], sides, [("win", o) for o in spaced(17, 5, 1.3, 2.1, 4.3)], sides, S)
    tall = [("arch", (o[0], o[1], 6.4, 9.6), {"rows": 4}) for o in spaced(12, 4, 1.3, 0, 0)]
    storey(b, "brick", lo, hi, g1, u1, [("arch", (o[0], o[1], 6.4, 9.6), {"rows": 6, "cols": 3}) for o in spaced(5.6, 2, 1.6, 0, 0, 0.3) + spaced(5.6, 2, 1.6, 0, 0, 11.1)], tall, [("arch", (o[0], o[1], 6.4, 9.6), {"rows": 6}) for o in spaced(17, 5, 1.4, 0, 0)], tall, WHITE, 0.85)
    course(b, hx, -hy, hy, g1 - 0.15, 0.35, 0.18, tint=D)
    cornice(b, hx, -hy, u1 + 0.05, 0.6, tint=D, step=1.3)
    for x in (-hx + 0.3, -hx + 5.95, hx - 5.95, hx - 0.3):
        b.box("cutstone", (x - 0.3, -hy - 0.16, g0), (x + 0.3, -hy + 0.02, u1 - 0.35), D, skip="Yz")
    hip(b, "slate", lo, hi, u1, 14.6, 0.5, 3.5, (0.8, 0.9, 1.0), trim_tint=VERDIGRIS)
    for s in (-1, 1):
        for x in (4.3, 6.7):
            dormer(b, s * x, -hy + 0.9, u1 + 0.65, 1.5, 1.5, -hy, u1, 0.7, "slate", (0.8, 0.9, 1.0))
    # Clock tower over the door.
    t, y0, y1 = 2.6, -hy - 1.2, -hy + 4.0
    b.box("cutstone", (-t - 0.15, y0 - 0.15, FOOT), (t + 0.15, y1, g0), grey(0.8), skip="z")
    front = [("archdoor", (1.4, 3.8, g0, 4.9), {"tint": (0.32, 0.20, 0.14)})]
    storey(b, "cutstone", (-t, y0), (t, y1), g0, g1, front, tint=S)
    storey(b, "brick", (-t, y0), (t, y1), g1, 11.2, [("arch", (1.6, 3.6, 6.4, 10.2), {"rows": 7, "cols": 3})], foot=0.85)
    storey(b, "brick", (-t, y0), (t, y1), 11.2, 17.6, [("arch", (0.8, 1.7, 12.0, 13.6)), ("arch", (3.5, 4.4, 12.0, 13.6))], [("arch", (2.1, 3.1, 12.0, 13.6))], [("arch", (2.1, 3.1, 14.0, 16.0))], [("arch", (2.1, 3.1, 12.0, 13.6))], foot=0.85)
    ym = (y0 + y1) / 2
    for z, h, out in ((g1 - 0.15, 0.35, 0.16), (11.1, 0.35, 0.16), (17.5, 0.5, 0.4)):
        b.box("cutstone", (-t - out, y0 - out, z), (t + out, y1 + out, z + h), D)
    for x in (-t, t):
        for y in (y0, y1):
            b.box("cutstone", (x - 0.28, y - 0.28, g0), (x + 0.28, y + 0.28, 17.5), D, skip="zZ")
    for turn, (cx, cy) in ((0, (0, y0)), (90, (t, ym)), (-90, (-t, ym))):
        with b.at(cx, cy, 0, turn):
            z = 15.6
            b.tube("metal", [(0, 0.02, z), (0, -0.14, z)], 1.55, 24, IRON)
            disc(b, "glass", 0, -0.16, z, 1.4, grey(0.95), 24)
            b.ring("metal", (0, -0.18, z), (0, 1, 0), 1.6, 0.16, 24, BRASS)
            for i in range(12):
                a = math.tau * i / 12
                b.beam("metal", (math.cos(a) * 1.1, -0.19, z + math.sin(a) * 1.1), (math.cos(a) * 1.34, -0.19, z + math.sin(a) * 1.34), 0.04, 0.09, IRON)
            b.beam("metal", (0, -0.22, z - 0.2), (0.0, -0.22, z + 1.1), 0.03, 0.09, IRON)
            b.beam("metal", (-0.14, -0.24, z - 0.1), (0.68, -0.24, z + 0.5), 0.03, 0.12, IRON)
            cog(b, 0, -0.2, z, 0.3, BRASS, 10, 4, 0.06)
            if turn == 0:
                cog(b, 1.75, -0.2, z - 1.75, 0.62, BRASS, 12, 5, 0.12)
                cog(b, 0.72, -0.22, z - 2.35, 0.48, COPPER, 12, 5, 0.12)
    # Lantern stage: bronze posts round a violet beacon under a copper cap.
    b.box("cutstone", (-t + 0.3, y0 + 0.3, 18.0), (t - 0.3, y1 - 0.3, 18.5), D)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        b.cyl("metal", 1.75 * math.cos(a), ym + 1.75 * math.sin(a), 18.5, 21.0, 0.12, 0.1, 8, VERDIGRIS)
    lathe(b, "aether", 0, ym, [(0.25, 18.6), (0.7, 19.2), (0.55, 20.1), (0.02, 20.9)], 6)
    for r in (1.15,):
        b.ring("metal", (0, ym, 19.4), (0, 0, 1), r, 0.12, 20, BRASS)
        b.ring("metal", (0, ym, 19.6), (1, 0.3, 0), r, 0.1, 20, BRASS)
    b.light("aether", 0, ym, 19.8, 16)
    b.box("metal", (-t + 0.35, y0 + 0.35, 21.0), (t - 0.35, y1 - 0.35, 21.25), VERDIGRIS)
    spire(b, "metal", 0, ym, 2.3, 21.25, 25.5, 8, VERDIGRIS, 1.1)
    b.cyl("metal", 0, ym, 25.4, 26.8, 0.07, 0.01, 6, BRASS)
    steps(b, 0, y0 - 0.15, g0, 4.4, 6, "cutstone", grey(0.95), g0 / 6, 0.34)
    for s in (-1, 1):
        b.bracket_lamp(s * 1.75, y0, 4.0, 0.7)
        chimney(b, s * 7.6, 2.5, u1, 15.6, 4)
    return b


# ---------------------------------------------------------------- workshops

def tv_smithy():
    """Open-fronted forge: hearth under a great brick hood, anvil, quench trough, trip hammer on a belt wheel."""
    b = Build("tv_smithy", 41)
    hx, hy, e = 5.5, 4.5, 3.9
    b.box("stone", (-hx - 0.1, -hy - 0.1, FOOT), (hx + 0.1, hy + 0.1, 0.22), grey(0.8), skip="z")
    T = SOOTY
    storey(b, "brick", (1.2, -hy), (hx, hy), 0.22, e, [("shop", (0, 0, 0, 0))][:0] + [("door", (0.5, 1.6, 0.22, 2.6), {"tint": (0.45, 0.2, 0.14)}), ("win", (2.2, 3.7, 1.2, 2.8))], [("win", (3.5, 5.5, 1.3, 2.9), {"cols": 4})], [], [], T)
    b.box("brick", (-hx, hy - 0.35, 0.22), (1.2, hy, e), T, skip="z")
    b.box("brick", (-hx, -0.6, 0.22), (-hx + 0.35, hy - 0.35, e), T, skip="z")
    for x in (-hx + 0.25, -2.15, 1.0):
        b.box("timber", (x - 0.17, -hy + 0.05, 0.22), (x + 0.17, -hy + 0.39, e), TIMBER)
        b.box("stone", (x - 0.26, -hy - 0.04, 0.2), (x + 0.26, -hy + 0.48, 0.7), grey(0.95))
    b.box("timber", (-hx, -hy + 0.05, e - 0.32), (1.2, -hy + 0.4, e), TIMBER)
    for x, s in ((-2.15, -1), (-2.15, 1), (-hx + 0.3, 1), (1.0, -1)):
        b.beam("timber", (x, -hy + 0.22, e - 1.2), (x + s * 0.9, -hy + 0.22, e - 0.25), 0.16, 0.16, TIMBER)
    with forward(b):
        saddle(b, "slate", -hy, hy, -hx, hx, e, 7.6, 0.4, 0.4, SOOTY)
        ends(b, "plank", -hy, hy, -hx, hx, e, 7.6, (0.75, 0.6, 0.55))
    oculus(b, 0, -hy - 0.03, 5.4, 0.55, TIMBER)
    # Hearth and hood.
    x, y = -3.3, 2.6
    b.box("stone", (x - 1.3, y - 0.9, 0.2), (x + 1.3, y + 1.5, 1.05), grey(0.8))
    b.box("molten", (x - 0.8, y - 0.6, 1.05), (x + 0.8, y + 0.7, 1.16))
    for i in range(14):
        chunk(b, "ore", (x + b.rnd.uniform(-0.8, 0.8), y + b.rnd.uniform(-0.6, 0.6), 1.16), b.rnd.uniform(0.07, 0.13), (0.3, 0.28, 0.28))
    b.light("amber", x, y - 0.7, 1.7, 7)
    for (z0, r0), (z1, r1) in zip([(2.2, 1.35), (3.6, 0.75)], [(3.6, 0.75), (10.2, 0.62)]):
        p = [(x - r0, y - r0 + 0.2, z0), (x + r0, y - r0 + 0.2, z0), (x + r0, y + r0 + 0.2, z0), (x - r0, y + r0 + 0.2, z0)]
        q = [(x - r1, y - r1 + 0.2, z1), (x + r1, y - r1 + 0.2, z1), (x + r1, y + r1 + 0.2, z1), (x - r1, y + r1 + 0.2, z1)]
        for i in range(4):
            j = (i + 1) % 4
            b.face("brick", [p[i], p[j], q[j], q[i]], mul(T, 0.9))
    b.box("cutstone", (x - 0.75, y - 0.55, 10.2), (x + 0.75, y + 0.95, 10.45), grey(0.8))
    for k in (-0.32, 0.32):
        b.cyl("claytile", x + k, y + 0.2, 10.45, 11.2, 0.22, 0.18, 8, grey(0.8))
    b.box("metal", (x - 0.68, y - 0.48, 8.9), (x + 0.68, y + 0.88, 9.0), IRON)
    # Anvil, quench trough, trip hammer.
    b.cyl("bark", -1.2, 0.4, 0.2, 0.75, 0.36, sides=10)
    b.box("metal", (-1.42, 0.25, 0.75), (-0.98, 0.55, 0.95), IRON)
    b.box("metal", (-1.65, 0.2, 0.95), (-0.75, 0.6, 1.17), IRON)
    b.tube("metal", [(-1.65, 0.4, 1.08), (-2.0, 0.4, 1.14)], [0.12, 0.03], 8, IRON)
    b.box("timber", (-0.4, 2.4, 0.2), (0.9, 3.2, 0.85), TIMBER)
    b.face("metal", [(-0.32, 2.48, 0.8), (0.82, 2.48, 0.8), (0.82, 3.12, 0.8), (-0.32, 3.12, 0.8)], (0.1, 0.12, 0.14))
    cog(b, 0.4, -hy + 0.1, 3.1, 0.62, BRASS, 16, 5, 0.12)
    cog(b, -0.55, -hy + 0.05, 2.75, 0.4, COPPER, 12, 5, 0.12)
    sign(b, 3.4, -hy, 3.0, "anvil", BLACK)
    b.bracket_lamp(2.05, -hy, 2.9, 0.5)
    for i in range(5):
        b.beam("metal", (3.0 + i * 0.16, -hy - 0.55, 0.2), (3.05 + i * 0.16, -hy - 0.06, 2.0 + 0.12 * (i % 3)), 0.05, 0.05, RUSTED)
    return b


def tv_machine():
    """Machine shop: saw-tooth roof with north lights, a wall of windows, line shaft and flywheel, boiler and stack."""
    b = Build("tv_machine", 42)
    hx, hy, e, g0 = 8.0, 5.5, 5.4, 0.3
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0)
    big = [("win", o, {"cols": 5, "rows": 5, "lintel": "girder"}) for o in spaced(9.4, 3, 2.5, 1.3, 4.2, 0.3)]
    storey(b, "brick", lo, hi, g0, e, big + [("gate", (10.4, 14.0, g0, 4.1), {"tint": (0.30, 0.42, 0.40)})], [("win", o, {"cols": 4, "rows": 5, "lintel": "girder"}) for o in spaced(11, 3, 2.2, 1.3, 4.2)], [("win", o, {"cols": 4, "rows": 4}) for o in spaced(16, 4, 2.2, 1.6, 4.2)], [], SOOTY)
    for x in (-hx, -4.85, -1.7, 1.55, hx):
        b.box("brick", (max(x - 0.25, -hx - 0.12), -hy - 0.14, g0), (min(x + 0.25, hx + 0.12), -hy + 0.02, e), PLUM, skip="Yz")
    course(b, hx, -hy, hy, e - 0.18, 0.24, 0.16)
    # Saw teeth: each a glazed upright facing left and a tin slope falling right.
    n = 4
    s = 2 * hx / n
    for i in range(n):
        a, c = -hx + i * s, -hx + (i + 1) * s
        z0, z1 = e + 0.06, e + 2.5
        with b.at(a, hy, 0, -90):
            o = (0.4, 2 * hy - 0.4, z0 + 0.35, z1 - 0.2)
            b.wall("plate", 2 * hy, z0, z1, [o], foot=0.9)
            b.window(o, 9, 2, sill=None, lintel=None)
        b.face("corrugated", [(a, -hy, z1), (c, -hy, z0), (c, hy, z0), (a, hy, z1)], grey(0.95), (-1, 0, 0.5))
        for y, k in ((-hy, 1), (hy, -1)):
            f = [(a, y, z0), (c, y, z0), (a, y, z1)]
            b.face("brick", f if k > 0 else f[::-1], SOOTY)
            b.beam("metal", (a, y, z1 + 0.05), (c, y, z0 + 0.05), 0.2, 0.12, IRON)
        b.box("metal", (a - 0.1, -hy - 0.1, z1 - 0.02), (a + 0.16, hy + 0.1, z1 + 0.12), IRON)
    # Flywheel and shaft on the front.
    y = -hy - 0.4
    cog(b, 0.15, y + 0.12, 4.75, 0.7, BRASS, 18, 6, 0.14)
    b.tube("metal", [(-6.8, y, 4.75), (1.4, y, 4.75)], 0.07, 8, STEEL)
    for x in (-6.7, -4.85, -1.7, 1.2):
        b.box("metal", (x - 0.1, y - 0.12, 4.6), (x + 0.1, -hy, 4.9), IRON)
    for x in (-3.3, -6.1):
        b.ring("metal", (x, y, 4.75), (1, 0, 0), 0.42, 0.1, 16, RED)
        for k in range(3):
            d = Vector((0, math.cos(k * 1.047), math.sin(k * 1.047))) * 0.36
            b.beam("metal", Vector((x, y, 4.75)) - d, Vector((x, y, 4.75)) + d, 0.05, 0.05, RED)
    boiler(-hx, 1.4, 0.0, (0.72, 0.62, 0.55), 11.5)(b)
    b.box("brick", (-hx - 2.6, -2.2, FOOT), (-hx - 1.2, -0.8, 1.2), SOOTY, skip="z")
    lathe(b, "brick", -hx - 1.9, -1.5, [(0.75, 1.2), (0.55, 13.0), (0.72, 13.3), (0.72, 13.8), (0.5, 13.85)], 12, SOOTY)
    for z in (4, 7, 10):
        b.cyl("metal", -hx - 1.9, -1.5, z, z + 0.12, 0.76 - z * 0.016, sides=12, tint=IRON)
    sign(b, 2.0, -hy, 3.4, "cog", BLACK)
    b.bracket_lamp(6.4, -hy, 4.3, 0.7)
    b.slope("stone", ((2.2, -hy - 1.5, 0.0), (6.2, -hy - 1.5, 0.0)), ((2.2, -hy - 0.1, g0), (6.2, -hy - 0.1, g0)), 0.06, "stone")
    for x in (3.2, 4.9):
        b.box("metal", (x - 0.05, -hy - 1.9, 0.02), (x + 0.05, -hy + 0.1, g0 + 0.06), STEEL)
    return b


def tv_carpenter():
    """Joiner's yard: tall boarded barn with a loading door and hoist, racks of sawn boards, a saw bench under the lean-to."""
    b = Build("tv_carpenter", 43)
    hx, hy, g1, e = 4.6, 5.2, 3.6, 6.3
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, 0.3)
    storey(b, "brick", lo, hi, 0.3, 1.2, tint=SOOTY)
    P = (1.35, 1.1, 0.9)
    storey(b, "plank", lo, hi, 1.2, g1, [("win", (0.7, 2.2, 1.6, 3.0))], [("win", o) for o in spaced(10.4, 3, 1.3, 1.6, 3.0)], [("win", o) for o in spaced(9.2, 2, 1.3, 1.6, 3.0)], [], P, 0.9)
    storey(b, "plank", lo, hi, g1, e, [("win", (0.9, 2.1, 4.3, 5.7)), ("gate", (3.5, 5.7, g1 + 0.1, 6.0), {"tint": (0.42, 0.55, 0.42)}), ("win", (7.1, 8.3, 4.3, 5.7))], [("win", o) for o in spaced(10.4, 3, 1.2, 4.3, 5.7)], [], [("win", o) for o in spaced(10.4, 3, 1.2, 4.3, 5.7)], P, 0.95)
    with b.at(-hx, -hy - 0.02):
        b.door((3.1, 7.4, 0.3, 3.3), 0.1, (0.55, 0.72, 0.55), 2)
    for z in (1.15, g1 - 0.1, e - 0.1):
        b.box("timber", (-hx - 0.05, -hy - 0.08, z), (hx + 0.05, hy + 0.08, z + 0.2), TIMBER)
    for x in (-hx, hx):
        for y in (-hy, hy):
            b.box("timber", (x - 0.14, y - 0.14, 0.3), (x + 0.14, y + 0.14, e), TIMBER)
    with forward(b):
        saddle(b, "shingle", -hy, hy, -hx, hx, e, 10.6, 0.55, 0.45)
        ends(b, "plank", -hy, hy, -hx, hx, e, 10.6, P)
    oculus(b, 0, -hy - 0.03, 7.6, 0.5, TIMBER)
    g_hoist(b, dict(y0=-hy, ridge=10.2))
    # Lean-to with saw bench on the left, board rack on the right.
    shed(-hx, -4.4, 2.8, 3.2, "plank", "shingle", P)(b)
    b.ring("metal", (-hx - 1.4, -2.9, 1.15), (1, 0, 0), 0.5, 0.06, 20, STEEL)
    b.tube("metal", [(-hx - 1.42, -2.9, 1.15), (-hx - 1.38, -2.9, 1.15)], 0.47, 20, STEEL)
    b.box("timber", (-hx - 2.1, -4.0, 0.95), (-hx - 1.45, -1.9, 1.07), TIMBER)
    b.box("timber", (-hx - 1.35, -4.0, 0.95), (-hx - 0.7, -1.9, 1.07), TIMBER)
    for y in (-3.8, 0.2):
        for x in (hx + 0.35, hx + 1.55):
            b.box("timber", (x - 0.08, y - 0.08, FOOT), (x + 0.08, y + 0.08, 3.0), TIMBER)
        for z in (0.5, 1.4, 2.3):
            b.box("timber", (hx + 0.3, y - 0.07, z - 0.12), (hx + 1.6, y + 0.07, z), TIMBER)
    for z in (0.5, 1.4, 2.3):
        for k in range(3):
            w = 0.32
            for i in range(3):
                if b.rnd.random() < 0.85:
                    x = hx + 0.42 + i * 0.36
                    dy = b.rnd.uniform(-0.3, 0.3)
                    b.box("lumber", (x, -4.6 + dy, z + k * 0.13), (x + w, 1.0 + dy, z + k * 0.13 + 0.1), along=(0, 1, 0))
    sign(b, -3.9, -hy, 3.6, "saw", (0.24, 0.32, 0.22))
    b.bracket_lamp(-1.75, -hy, 3.4, 0.5)
    return b


def tv_gunsmith():
    """Shop front below, barrel works above: steel shutters, a proofing tube out of the side wall, a brass rifle for a sign."""
    b = row(w=8.0, heights=(3.8, 3.2, 2.7), ground="shop", paint=(0.16, 0.10, 0.08), emblem="gun", seed=44, head="flat", tint=PLUM, n=3, ow=1.3, side=1, pots=2)()
    hx, hy, e = 4.0, 4.5, 0.5 + 3.8 + 3.2 + 2.7
    # The rifle along the parapet.
    z, y = e + 1.5, -hy - 0.05
    b.tube("metal", [(-3.3, y, z + 0.12), (0.9, y, z + 0.12)], 0.09, 10, BRASS)
    b.tube("metal", [(-2.4, y, z - 0.06), (0.9, y, z - 0.06)], 0.06, 8, COPPER)
    b.box("metal", (0.7, y - 0.13, z - 0.22), (1.9, y + 0.13, z + 0.26), IRON)
    plate(b, "timber", [(1.85, z - 0.2), (2.2, z - 0.25), (3.3, z - 0.55), (3.35, z + 0.05), (2.2, z + 0.12), (1.85, z + 0.2)], y - 0.1, y + 0.1, (1.2, 0.75, 0.5))
    plate(b, "timber", [(1.75, z - 0.2), (1.62, z - 0.65), (1.88, z - 0.68), (2.1, z - 0.2)], y - 0.08, y + 0.08, (1.2, 0.75, 0.5))
    b.tube("metal", [(0.8, y, z + 0.42), (1.8, y, z + 0.42)], [0.11, 0.09], 10, IRON)
    b.ring("metal", (1.35, y, z - 0.32), (0, 1, 0), 0.17, 0.04, 12, BRASS)
    for x in (-2.0, 1.2, 2.8):
        b.beam("metal", (x, -hy + 0.1, e + 0.8), (x, -hy + 0.1, z), 0.07, 0.07, IRON)
    # Shutters folded back beside the upper windows, ventilators on the deck.
    for x in (-hx + 0.32, hx - 0.32):
        for z0 in (4.3 + 0.75, 7.5 + 0.75):
            b.box("plate", (x - 0.26, -hy - 0.07, z0), (x + 0.26, -hy, z0 + 1.6), (0.6, 0.62, 0.66), skip="Y")
    for x in (-1.6, 0.6):
        stack(b, x, 1.4, e, e + 2.2, 0.26, RUSTED)
    return b


def tv_steamhouse():
    """District steam: brick drum of a boiler house, twin stacks, copper mains leaving underground for the streets."""
    b = Build("tv_steamhouse", 45)
    hx, hy, e, g0 = 5.5, 5.0, 6.0, 0.3
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0)
    storey(b, "brick", lo, hi, g0, e, [("arch", (0.9, 3.1, 1.2, 5.0), {"cols": 4, "rows": 7}), ("gate", (4.1, 6.9, g0, 3.7), {"tint": (0.4, 0.3, 0.26)}), ("arch", (7.9, 10.1, 1.2, 5.0), {"cols": 4, "rows": 7})], [("arch", o, {"cols": 3, "rows": 7}) for o in spaced(10, 3, 1.8, 1.2, 5.0)], [("win", o) for o in spaced(11, 3, 1.8, 1.4, 4.0)], [("arch", o, {"cols": 3, "rows": 7}) for o in spaced(10, 3, 1.8, 1.2, 5.0)], WHITE)
    cornice(b, hx, -hy, e, 0.4)
    # Barrel roof in tin with a glazed ridge.
    n = 10
    arc = [(-(hx + 0.25) * math.cos(math.pi * i / n), e + 2.7 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for (x0, z0), (x1, z1) in zip(arc, arc[1:]):
        mid = abs(x0 + x1) < 1.0
        b.face("corrugated", [(x0, -hy - 0.3, z0), (x0, hy + 0.3, z0), (x1, hy + 0.3, z1), (x1, -hy - 0.3, z1)][::-1], grey(0.95), (x1 - x0, 0, z1 - z0))
    for y, k in ((-hy - 0.02, 1), (hy + 0.02, -1)):
        f = [(x, y, z) for x, z in arc[::-1]]
        b.face("brick", f if k > 0 else f[::-1], WHITE)
        for p, q in zip(arc, arc[1:]):
            b.beam("cutstone", (p[0], y - 0.12 * k, p[1]), (q[0], y - 0.12 * k, q[1]), 0.35, 0.22, grey(0.9))
    disc(b, "glass", 0, -hy - 0.07, e + 1.2, 0.95)
    cog(b, 0, -hy - 0.1, e + 1.2, 1.15, BRASS, 20, 6, 0.12)
    for x in (-3.2, 3.2):
        b.box("brick", (x - 0.95, 1.6, e), (x + 0.95, 3.5, e + 3.2), WHITE, skip="z")
        lathe(b, "plate", x, 2.55, [(0.7, e + 3.2), (0.55, 15.2), (0.75, 15.4), (0.75, 15.9), (0.45, 15.95)], 14, (0.7, 0.55, 0.5))
        for z in (11.2, 13.4):
            b.cyl("metal", x, 2.55, z, z + 0.14, 0.72, sides=14, tint=BRASS)
    b.tube("metal", [(-3.2, 2.55, 13.4), (3.2, 2.55, 13.4)], 0.05, 6, IRON)
    for s in (-1, 1):
        for k in range(2):
            y = -2.6 + k * 0.9
            x = s * (hx + 0.35)
            b.tube("metal", [(s * (hx - 0.1), y, 3.2), (x - s * 0.1, y, 3.2), (x, y, 3.0), (x, y, -0.5)], 0.2, 10, COPPER)
            b.flanges((x, y, 2.6), (x, y, 0.3), 0.2, 2)
        b.gauge(s * 1.9, -hy, 2.0, 0.24)
        valve(b, s * 1.9, -hy - 0.2, 1.3, 0.24)
        b.bracket_lamp(s * 1.75, -hy, 3.6, 0.6)
    return b


# ---------------------------------------------------------------- harbour

def tv_warehouse():
    """Bonded warehouse: five floors of loading doors under a hoist, iron shutters, painted band."""
    b = Build("tv_warehouse", 51)
    hx, hy, g0 = 6.0, 7.0, 0.4
    zs = [g0, 4.2, 7.4, 10.4]
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0)
    for k, (z0, z1) in enumerate(zip(zs, zs[1:])):
        gate = ("gate", (4.7, 7.3, z0 + (0.05 if k else 0), z0 + 2.9), {"tint": (0.52, 0.22, 0.16)})
        sidew = [("arch", (o[0], o[1], z0 + 1.0, z0 + 2.4), {"cols": 2, "rows": 3}) for o in spaced(14, 4, 1.1, 0, 0)]
        storey(b, "brick", lo, hi, z0, z1, [("arch", (1.5, 2.9, z0 + 0.9, z0 + 2.6)), gate, ("arch", (9.1, 10.5, z0 + 0.9, z0 + 2.6))], sidew, sidew[:3], sidew, STOCK if k else SOOTY, 0.55 if k == 0 else 0.85)
        course(b, hx, -hy, hy, z1 - 0.1, 0.18, 0.07)
        if k:
            b.box("timber", (-1.6, -hy - 0.7, z0 - 0.05), (1.6, -hy, z0 + 0.07), TIMBER)
            for x in (-1.4, 1.4):
                b.beam("metal", (x, -hy, z0 - 0.7), (x, -hy - 0.6, z0 - 0.05), 0.06, 0.06, IRON)
    with forward(b):
        saddle(b, "slate", -hy + 0.3, hy, -hx, hx, zs[-1], 15.0, 0.0, 0.1)
        ends(b, "brick", -hy, hy, -hx, hx, zs[-1], 15.0, STOCK)
    stepped(b, "brick", STOCK, hx, -hy, zs[-1], 15.0, 6)
    oculus(b, 0, -hy - 0.02, 12.2, 0.75)
    g_hoist(b, dict(y0=-hy, ridge=15.0))
    b.box("stucco", (-hx + 0.4, -hy - 0.03, 6.55), (-1.75, -hy, 7.15), CREAM, skip="Y")
    b.box("stucco", (1.75, -hy - 0.03, 6.55), (hx - 0.4, -hy, 7.15), CREAM, skip="Y")
    b.bracket_lamp(-1.75, -hy, 3.6, 0.7)
    for i, (x, s) in enumerate(((3.0, 0.5), (4.1, 0.42), (3.4, 0.36))):
        crate(b, x, -hy - 0.8, s, i * 25, 0.0 if i < 2 else 0.95)
    return b


def tv_customs():
    """Harbour office: a stout octagon with a lit lantern room that ships steer by."""
    b = Build("tv_customs", 52)
    floors = [(0.6, 4.0, 1.5, 3.2), (4.0, 7.2, 4.9, 6.5), (7.2, 10.2, 8.0, 9.5)]
    turret(b, 0, 0, 3.6, floors, "stone", (1.2, 1.14, 1.05), 8, tip=0.01)
    b.cyl("cutstone", 0, 0, 10.2, 10.5, 4.2, sides=8, tint=grey(0.9))
    b.rail_guard([(4.0 * math.cos(math.tau * (i + 0.5) / 8), 4.0 * math.sin(math.tau * (i + 0.5) / 8), 10.5) for i in range(9)], 0.95, VERDIGRIS)
    b.cyl("glass", 0, 0, 10.9, 13.2, 1.7, sides=8)
    b.cyl("cutstone", 0, 0, 10.5, 10.9, 1.9, sides=8, tint=grey(0.85))
    for i in range(8):
        a = math.tau * i / 8
        b.beam("metal", (1.75 * math.cos(a), 1.75 * math.sin(a), 10.9), (1.75 * math.cos(a), 1.75 * math.sin(a), 13.2), 0.12, 0.12, VERDIGRIS)
    spire(b, "metal", 0, 0, 1.9, 13.2, 15.6, 8, VERDIGRIS, 1.2)
    b.cyl("metal", 0, 0, 15.5, 17.0, 0.06, 0.01, 6, BRASS)
    b.light("flood", 0, 0, 12.2, 26)
    s = 2 * 3.6 * math.sin(math.pi / 8)
    y = -3.6 * math.cos(math.pi / 8)
    with b.at(-s / 2, y - 0.03):
        b.box("cutstone", (0.45, -0.12, 0.6), (s - 0.45, 0.02, 3.6), grey(0.9), skip="Y")
        with b.at(0, -0.12):
            b.door((0.75, s - 0.75, 0.6, 3.1), 0.06, (0.2, 0.34, 0.45))
    steps(b, 0, y - 0.1, 0.6, 2.2, 4, "cutstone", grey(0.95), 0.15)
    b.bracket_lamp(1.05, y - 0.05, 3.1, 0.5)
    return b


def tv_quay():
    """Twelve metres of stone quay, 9 deep: top at z 0, face down into the water at -Y."""
    b = Build("tv_quay", 53)
    b.box("cutstone", (-6, -4.5, -7.0), (6, 4.5, -0.3), grey(0.75), skip="zZ")
    b.box("cutstone", (-6, -4.7, -0.32), (6, 4.5, -0.001), grey(0.95), skip="zZ")
    b.box("flags", (-6, -4.1, -0.1), (6, 4.5, 0.0), grey(0.9), skip="zxXyY")
    b.box("cutstone", (-6, -4.7, -0.1), (6, -4.1, 0.0), grey(0.9), skip="zxXY")
    for x in (-4.5, -1.5, 1.5, 4.5):
        b.box("timber", (x - 0.2, -5.05, -6.0), (x + 0.2, -4.7, -0.15), (0.6, 0.6, 0.55))
        b.box("metal", (x - 0.24, -5.1, -1.0), (x + 0.24, -4.68, -0.8), RUSTED)
    for x in (-3, 3):
        lathe(b, "metal", x, -4.0, [(0.32, 0.0), (0.22, 0.12), (0.2, 0.5), (0.36, 0.62), (0.34, 0.75), (0.05, 0.82)], 12, IRON)
    b.ladder((0, -4.85, -6.0), (0, -4.85, 0.1), 0.5, RUSTED)
    return b


def tv_crane():
    """Steam quay crane: turntable, boiler for a counterweight, lattice jib over the water at -Y."""
    b = Build("tv_crane", 54)
    b.cyl("cutstone", 0, 0, -1.0, 0.5, 2.2, sides=16, tint=grey(0.85))
    b.cyl("metal", 0, 0, 0.5, 0.75, 1.9, sides=20, tint=RUSTED)
    with frame(b, Matrix.Translation((0, 0, 0.82))):
        gear(b, 2.05, 0.14, 26, 6, "metal", IRON)
    b.box("plate", (-1.3, -1.6, 0.95), (1.3, 2.2, 1.2), RUSTED)
    storey(b, "plate", (-1.1, -1.4), (1.1, 0.5), 1.2, 3.5, [("win", (0.4, 1.8, 2.0, 3.0))], [("win", (0.4, 1.5, 2.0, 3.0))], [], [("win", (0.4, 1.5, 2.0, 3.0))], (0.65, 0.3, 0.22), 0.8)
    b.box("corrugated", (-1.35, -1.7, 3.5), (1.35, 0.7, 3.62))
    b.cyl("plate", 0, 1.4, 1.2, 3.6, 0.8, sides=14, tint=(0.6, 0.6, 0.62))
    stack(b, 0, 1.4, 3.5, 5.6, 0.2, RUSTED)
    tip = Vector((0, -8.5, 9.5))
    for s in (-1, 1):
        a = Vector((s * 0.8, -1.5, 1.3))
        t = tip + Vector((s * 0.18, 0, 0))
        lo, hi = a, a + Vector((0, 0.5, 0.75))
        b.beam("metal", lo, t, 0.14, 0.14, RUSTED)
        b.beam("metal", hi, t + Vector((0, 0.1, 0.25)), 0.12, 0.12, RUSTED)
        for i in range(8):
            p, q = lo.lerp(t, i / 8), hi.lerp(t + Vector((0, 0.1, 0.25)), (i + 0.5) / 8)
            b.beam("metal", p, q, 0.06, 0.06, RUSTED)
            b.beam("metal", q, lo.lerp(t, (i + 1) / 8), 0.06, 0.06, RUSTED)
        b.beam("metal", (s * 0.7, 1.6, 3.6), t + Vector((0, 0.1, 0.3)), 0.05, 0.05, IRON)
    b.ring("metal", tip, (1, 0, 0), 0.45, 0.1, 14, BRASS)
    b.tube("metal", [tip + Vector((0, -0.4, 0)), tip + Vector((0, -0.4, -6.0))], 0.03, 5, IRON)
    h = tip + Vector((0, -0.4, -6.3))
    b.box("metal", tuple(h - Vector((0.2, 0.2, 0))), tuple(h + Vector((0.2, 0.2, 0.4))), RUSTED)
    b.tube("metal", [h, h - Vector((0, 0, 0.25)), h - Vector((0, 0.18, 0.4)), h - Vector((0, 0.34, 0.25))], 0.05, 6, IRON)
    return b


def tv_pier():
    """Twelve metres of timber pier, 5 wide, running along Y: deck at z 0 on braced piles."""
    b = Build("tv_pier", 55)
    for k in range(16):
        y = -6 + 0.75 * k
        b.box("timber", (-2.5, y + 0.02, -0.12), (2.5, y + 0.73, b.rnd.uniform(-0.015, 0.015)), b.tone((0.62, 0.58, 0.54), 0.15), skip="", along=(1, 0, 0))
    for x in (-2.1, 0, 2.1):
        b.box("timber", (x - 0.14, -6, -0.42), (x + 0.14, 6, -0.12), TIMBER, skip="Z")
    for y in (-4, 0, 4):
        b.box("timber", (-2.6, y - 0.16, -0.72), (2.6, y + 0.16, -0.42), TIMBER)
        for x in (-2.2, 2.2):
            b.cyl("bark", x, y, -8.0, 0.0 if y else 0.75, 0.2, 0.17, 7, (0.5, 0.46, 0.42))
            if not y:
                b.cyl("metal", x, y, 0.66, 0.78, 0.2, sides=7, tint=RUSTED)
        b.beam("timber", (-2.2, y + 0.2, -0.6), (2.2, y + 0.2, -3.4), 0.12, 0.2, TIMBER)
        b.beam("timber", (2.2, y - 0.2, -0.6), (-2.2, y - 0.2, -3.4), 0.12, 0.2, TIMBER)
    b.ladder((2.62, 2.0, -5.0), (2.62, 2.0, 0.3), 0.45, RUSTED)
    return b


def tv_shed():
    """Transit shed, 24 by 12: iron posts, wide sliding gates, a corrugated roof with a glazed lantern."""
    b = Build("tv_shed", 56)
    hx, hy, e = 12.0, 6.0, 5.0
    b.box("stone", (-hx - 0.1, -hy - 0.1, -1.0), (hx + 0.1, hy + 0.1, 0.12), grey(0.8), skip="z")
    gates = [("gate", (o, o + 3.6, 0.12, 4.0), {"tint": t}) for o, t in ((1.2, (0.2, 0.34, 0.36)), (7.2, (0.2, 0.34, 0.36)), (13.2, (0.45, 0.2, 0.14)), (19.2, (0.2, 0.34, 0.36)))]
    side = [("arch", o, {"cols": 3}) for o in spaced(12, 3, 1.6, 1.4, 3.6)]
    storey(b, "brick", (-hx, -hy), (hx, hy), 0.12, e, gates, side, gates, side, STOCK, 0.6)
    saddle(b, "corrugated", -hx, hx, -hy, hy, e, 7.6, 0.5, 0.9, (0.75, 0.72, 0.7))
    ends(b, "brick", -hx, hx, -hy, hy, e, 7.6, STOCK)
    b.box("glass", (-8, -1.0, 7.2), (8, 1.0, 8.3), grey(0.7), skip="zZ")
    saddle(b, "corrugated", -8.2, 8.2, -1.1, 1.1, 8.3, 9.0, 0.15, 0.25, RUSTED)
    for x in (-hx, -6, 0, 6, hx):
        for s in (-1, 1):
            b.box("cutstone", (x - 0.22, s * hy - 0.12, 0.1), (x + 0.22, s * hy + 0.12, e - 0.1), grey(0.85), skip="z")
    for x in (-6, 6):
        b.bracket_lamp(x, -hy - 0.1, 4.3, 0.7)
    return b


def tv_gantry():
    """Portal crane on four legs: a cab and winding house over the quay, its jib out over the water at -Y."""
    b = Build("tv_gantry", 57)
    red = (0.62, 0.22, 0.16)
    for x in (-4, 4):
        for y in (-3, 4):
            b.beam("metal", (x, y, 0.5), (x * 0.72, y * 0.72 + 0.1, 9.0), 0.42, 0.42, red)
            b.box("metal", (x - 0.35, y - 0.7, 0.0), (x + 0.35, y + 0.7, 0.55), IRON)
        b.beam("metal", (x * 0.94, -2.8, 2.0), (x * 0.94, 3.8, 2.0), 0.25, 0.3, red)
        b.beam("metal", (x * 0.94, -2.8, 2.0), (x * 0.74, 3.0, 8.4), 0.14, 0.14, red)
        b.beam("metal", (x * 0.94, 3.8, 2.0), (x * 0.74, -2.1, 8.4), 0.14, 0.14, red)
        b.box("rust", (x - 0.05, -6, 0.0), (x + 0.05, 6, 0.06), RUSTED, skip="z")
    for y in (-2.1, 3.0):
        b.beam("metal", (-2.95, y, 8.6), (2.95, y, 8.6), 0.3, 0.45, red)
    b.box("plate", (-3.3, -2.7, 9.0), (3.3, 3.5, 9.3), RUSTED)
    b.rail_guard([(-3.2, -2.6, 9.3), (3.2, -2.6, 9.3), (3.2, 3.4, 9.3), (-3.2, 3.4, 9.3), (-3.2, -2.6, 9.3)], 1.0, IRON)
    b.cyl("metal", 0, 0.3, 9.3, 9.9, 1.8, 1.6, 18, IRON)
    storey(b, "plate", (-1.6, -1.8), (1.6, 3.4), 9.9, 12.6, [("win", (0.5, 2.7, 10.8, 12.2), {"cols": 3})], [("win", (0.7, 2.0, 10.8, 12.2))], [], [("win", (0.7, 2.0, 10.8, 12.2))], (0.3, 0.36, 0.36), 0.9)
    b.box("corrugated", (-1.85, -2.1, 12.6), (1.85, 3.7, 12.75), RUSTED)
    b.box("plate", (-1.5, 3.4, 10.0), (1.5, 4.9, 11.9), IRON)
    stack(b, 0.9, 2.5, 12.6, 14.6, 0.2, RUSTED)
    tip = Vector((0, -13.0, 21.0))
    n = 9
    for s in (-1, 1):
        lo, hi = Vector((s * 1.1, -1.8, 10.4)), Vector((s * 1.1, -1.2, 11.7))
        t, u = tip + Vector((s * 0.2, 0, 0)), tip + Vector((s * 0.2, 0.2, 0.3))
        b.beam("metal", lo, t, 0.16, 0.16, red)
        b.beam("metal", hi, u, 0.14, 0.14, red)
        for i in range(n):
            q = hi.lerp(u, (i + 0.5) / n)
            b.beam("metal", lo.lerp(t, i / n), q, 0.07, 0.07, red)
            b.beam("metal", q, lo.lerp(t, (i + 1) / n), 0.07, 0.07, red)
        b.beam("metal", (s * 0.9, 2.6, 12.7), (s * 0.5, 1.2, 17.5), 0.16, 0.16, red)
        b.tube("metal", [(s * 0.5, 1.2, 17.5), tip + Vector((s * 0.2, 0.2, 0.3))], 0.04, 5, IRON)
        b.tube("metal", [(s * 0.5, 1.2, 17.5), (s * 0.9, 4.6, 11.9)], 0.05, 5, IRON)
    b.beam("metal", (-0.6, 1.2, 17.5), (0.6, 1.2, 17.5), 0.2, 0.2, red)
    b.ring("metal", tip, (1, 0, 0), 0.6, 0.12, 14, BRASS)
    b.tube("metal", [tip + Vector((0, -0.5, 0)), tip + Vector((0, -0.5, -13.0))], 0.035, 5, IRON)
    crate(b, 0, tip.y - 0.5, 0.8, 20, tip.z - 15.4)
    b.ladder((-3.6, 0.4, 0.4), (-3.0, 0.4, 9.3), 0.45, IRON)
    b.light("flood", 0, -3.0, 9.4, 22)
    return b


def tv_lighthouse():
    """The mole's light: a banded stone tower, a gallery and a violet-hearted lantern."""
    b = Build("tv_lighthouse", 58)
    b.cyl("cutstone", 0, 0, -1.0, 1.2, 5.2, 5.0, 16, grey(0.8))
    zs = [1.2, 5.0, 8.8, 12.6, 16.4]
    for k, (z0, z1) in enumerate(zip(zs, zs[1:])):
        r0, r1 = 3.1 - 0.26 * k, 3.1 - 0.26 * (k + 1)
        b.cyl("stucco", 0, 0, z0, z1, r0, r1, 20, (0.95, 0.92, 0.86) if k % 2 == 0 else (0.62, 0.2, 0.16), cap=False)
        a = 0.6 + k * 1.5
        rm = (r0 + r1) / 2
        with b.at(rm * math.sin(a), -rm * math.cos(a), 0, math.degrees(a)):
            b.box("glass", (-0.3, -0.08, z0 + 1.5), (0.3, 0.1, z0 + 2.6), grey(0.95), skip="Y")
            b.box("cutstone", (-0.45, -0.12, z0 + 2.6), (0.45, 0.1, z0 + 2.8), grey(0.95), skip="Y")
    b.cyl("cutstone", 0, 0, 16.2, 16.7, 2.4, 3.0, 20, grey(0.95))
    b.rail_guard([(2.85 * math.cos(math.tau * i / 12), 2.85 * math.sin(math.tau * i / 12), 16.7) for i in range(13)], 1.0, VERDIGRIS)
    b.cyl("cutstone", 0, 0, 16.7, 17.3, 1.75, sides=12, tint=grey(0.9))
    b.cyl("glass", 0, 0, 17.3, 20.0, 1.55, sides=12)
    for i in range(12):
        a = math.tau * i / 12
        b.beam("metal", (1.6 * math.cos(a), 1.6 * math.sin(a), 17.3), (1.6 * math.cos(a), 1.6 * math.sin(a), 20.0), 0.09, 0.09, VERDIGRIS)
    spire(b, "metal", 0, 0, 1.85, 20.0, 22.0, 12, VERDIGRIS, 1.1)
    lathe(b, "aether", 0, 0, [(0.12, 21.9), (0.3, 22.4), (0.02, 23.2)], 6)
    b.light("flood", 0, 0, 18.8, 40)
    with b.at(0, -3.0):
        b.box("cutstone", (-0.95, -0.35, 1.2), (0.95, 0.3, 3.9), grey(0.9), skip="Y")
        with b.at(-0.6, -0.35):
            b.door((0, 1.2, 1.2, 3.4), 0.06, (0.2, 0.34, 0.45))
    steps(b, 0, -5.0, 1.2, 2.4, 5, "cutstone", grey(0.95), 0.24)
    return b


def hull(b, stations, side, below=(0.42, 0.13, 0.10), mat="plate", deck="plank", bulwark=0.8, stripe=None):
    """Ship's hull, bow at +X, waterline at z 0. Stations run stern to bow:
    (x, half width at deck, half width at the water, keel depth, deck height)."""
    def ribs(st):
        x, d, w, k, h = st
        return [(x, 0, -k), (x, -w * 0.72, -k * 0.82), (x, -w, 0.25), (x, -(w + d) / 2 - 0.02, h * 0.55), (x, -d, h), (x, -d - 0.02, h + bulwark)]
    tints = [below, below, side, side, stripe or side]
    cum = 0.0
    for st, nx in zip(stations, stations[1:]):
        p, q = ribs(st), ribs(nx)
        for i, t in enumerate(tints):
            f = [p[i + 1], q[i + 1], q[i], p[i]][::-1]
            m = [(x, -y, z) for x, y, z in f][::-1]
            b.face(mat, f, t)
            b.face(mat, m, t)
        for s in (1, -1):
            inner = [(p[4][0], p[4][1] * 0.985 * s, p[4][2]), (q[4][0], q[4][1] * 0.985 * s, q[4][2]), (q[5][0], q[5][1] * 0.985 * s, q[5][2]), (p[5][0], p[5][1] * 0.985 * s, p[5][2])]
            b.face(mat, inner[::-1] if s > 0 else inner, mul(side, 0.8))
            b.beam("timber", Vector(p[5]) * 1.0 if s > 0 else Vector((p[5][0], -p[5][1], p[5][2])), Vector(q[5]) if s > 0 else Vector((q[5][0], -q[5][1], q[5][2])), 0.2, 0.1, TIMBER)
        b.face(deck, [(p[4][0], p[4][1], p[4][2]), (q[4][0], q[4][1], q[4][2]), (q[4][0], -q[4][1], q[4][2]), (p[4][0], -p[4][1], p[4][2])], (1.0, 0.92, 0.8), (1, 0, 0))
    e = ribs(stations[0])
    b.face(mat, e + [(x, -y, z) for x, y, z in e[:0:-1]], side)


def tv_steamer():
    """Coastal steamer, 42 m: black iron hull, red below, two holds with derricks, bridge aft, one tall banded funnel."""
    b = Build("tv_steamer", 59)
    black, white, buff = (0.16, 0.17, 0.19), (0.92, 0.88, 0.8), (0.75, 0.52, 0.26)
    st = [(-21, 1.9, 0.5, 0.6, 3.3), (-19, 3.0, 1.9, 2.2, 3.1), (-14, 3.9, 3.5, 2.9, 2.7), (-6, 4.2, 4.1, 3.0, 2.4), (4, 4.2, 4.1, 3.0, 2.4), (11, 3.8, 3.3, 3.0, 2.7), (16.5, 2.7, 1.7, 2.9, 3.2), (19.8, 1.2, 0.4, 2.4, 3.7), (21.4, 0.12, 0.05, 0.6, 4.0)]
    hull(b, st, black, (0.55, 0.14, 0.10), "metal", stripe=white)
    # Holds and derricks.
    for x0, x1 in ((-3.5, 1.5), (6.0, 10.5)):
        b.box("timber", (x0, -1.9, 2.3), (x1, 1.9, 3.4), (0.5, 0.46, 0.4), skip="z")
        b.box("sack", (x0 - 0.06, -1.96, 3.3), (x1 + 0.06, 1.96, 3.46), (0.42, 0.45, 0.4), skip="z")
    for mx, ways in ((3.8, (-1, 1)), (13.2, (-1,))):
        b.cyl("timber", mx, 0, 2.3, 15.0, 0.24, 0.12, 9, (0.9, 0.72, 0.5))
        b.cyl("metal", mx, 0, 14.9, 15.7, 0.05, 0.02, 5, BRASS)
        for w in ways:
            b.beam("timber", (mx + 0.3 * w, 0, 3.6), (mx + 4.6 * w, 0.4, 9.2), 0.16, 0.16, (0.9, 0.72, 0.5))
            b.tube("metal", [(mx, 0, 13.4), (mx + 4.6 * w, 0.4, 9.2), (mx + 4.6 * w, 0.4, 5.2)], 0.025, 4, IRON)
        for s in (-1, 1):
            for dx in (-1.6, 1.6):
                b.tube("metal", [(mx, 0, 13.6), (mx + dx, s * 3.9, 3.0)], 0.025, 4, IRON)
        b.box("metal", (mx - 0.7, -0.7, 2.4), (mx + 0.7, 0.7, 3.0), RUSTED)
    # Deckhouse, bridge and funnel aft of the holds.
    house = [("win", (o[0], o[1], 3.4, 4.3), {"cols": 2, "rows": 2}) for o in spaced(9.4, 5, 0.9, 0, 0)]
    storey(b, "metal", (-15.0, -2.7), (-5.6, 2.7), 2.4, 5.0, house, [("door", (0.6, 1.5, 2.6, 4.6)), ("win", (3.3, 4.5, 3.4, 4.3))], house, [], white, 0.8)
    b.box("plank", (-15.6, -3.3, 5.0), (-5.0, 3.3, 5.16), (0.7, 0.6, 0.5))
    b.rail_guard([(-15.5, -3.2, 5.16), (-5.1, -3.2, 5.16), (-5.1, 3.2, 5.16), (-15.5, 3.2, 5.16), (-15.5, -3.2, 5.16)], 1.0, (0.8, 0.8, 0.78))
    storey(b, "timber", (-8.4, -2.0), (-5.7, 2.0), 5.16, 7.6, [("win", (0.5, 2.2, 6.1, 7.2), {"cols": 2, "rows": 2})], [("win", (0.4, 3.6, 6.1, 7.2), {"cols": 4, "rows": 2})], [("win", (0.5, 2.2, 6.1, 7.2), {"cols": 2, "rows": 2})], [], (1.1, 0.8, 0.55), 0.9)
    b.box("metal", (-8.8, -2.4, 7.6), (-5.3, 2.4, 7.74), white)
    b.cyl("metal", -11.2, 0, 5.1, 12.0, 1.05, 1.0, 18, buff)
    b.cyl("metal", -11.2, 0, 10.6, 12.2, 1.06, 1.06, 18, black)
    b.ring("metal", (-11.2, 0, 10.5), (0, 0, 1), 1.08, 0.09, 18, BRASS)
    for s in (-1, 1):
        lathe(b, "metal", -9.2, s * 1.7, [(0.2, 5.1), (0.2, 6.4), (0.42, 6.9), (0.45, 7.0)], 10, buff)
        with b.at(-13.4, s * 2.6, 5.5):
            hull(b, [(-1.9, 0.35, 0.2, 0.05, 0.75), (-1.0, 0.62, 0.5, 0.2, 0.62), (0.8, 0.62, 0.5, 0.2, 0.62), (2.0, 0.05, 0.03, 0.05, 0.85)], white, white, "timber", "timber", 0.05)
        for x in (-12, -9, -3, 0, 3, 6, 9):
            b.ring("metal", (x, s * 4.17, 1.5), (0, 1, 0), 0.2, 0.06, 10, BRASS)
    b.lamp(-5.0, 0, 8.3)
    b.beam("metal", (18.0, 0, 3.4), (18.0, 0, 5.2), 0.07, 0.07, IRON)
    for s in (-1, 1):
        b.tube("metal", [(17.4, s * 2.3, 3.0), (17.9, s * 2.5, 1.4), (17.9, s * 2.35, 0.6)], 0.1, 6, RUSTED)
    return b


def tv_barge():
    """Sailing barge, 20 m: tarred timber, leeboards, tan sails brailed up to the mast."""
    b = Build("tv_barge", 60)
    tar = (0.62, 0.5, 0.42)
    hull(b, [(-10, 1.9, 1.3, 0.5, 1.5), (-8, 2.5, 2.2, 1.1, 1.3), (0, 2.7, 2.6, 1.2, 1.1), (6, 2.5, 2.2, 1.2, 1.3), (9, 1.4, 0.8, 1.0, 1.7), (10.4, 0.1, 0.05, 0.4, 1.95)], tar, (0.3, 0.3, 0.27), "timber", "plank", 0.45, (0.35, 0.8, 0.75))
    for x0, x1 in ((-4.4, 0.6), (3.2, 5.6)):
        b.box("timber", (x0, -1.4, 1.05), (x1, 1.4, 1.75), (0.6, 0.55, 0.48), skip="z")
        b.box("sack", (x0 - 0.05, -1.45, 1.7), (x1 + 0.05, 1.45, 1.82), (0.45, 0.42, 0.34), skip="z")
    storey(b, "timber", (-8.0, -1.4), (-5.2, 1.4), 1.2, 2.6, [("win", (0.9, 1.7, 1.7, 2.3), {"cols": 2, "rows": 1})], [], [("win", (0.9, 1.7, 1.7, 2.3), {"cols": 2, "rows": 1})], [], (0.5, 0.75, 0.7), 0.8)
    b.box("plank", (-8.2, -1.6, 2.6), (-5.0, 1.6, 2.72), TIMBER)
    b.cyl("timber", 1.9, 0, 1.0, 14.0, 0.2, 0.09, 9, (0.9, 0.72, 0.5))
    b.beam("timber", (1.7, 0.1, 2.6), (-7.4, 0.1, 3.4), 0.16, 0.16, (0.9, 0.72, 0.5))
    b.beam("timber", (1.6, 0.0, 3.4), (-4.6, 0.1, 12.6), 0.13, 0.13, (0.9, 0.72, 0.5))
    for k in range(6):
        z0, z1 = 3.0 + k * 1.6, 3.0 + (k + 1) * 1.6
        r = 0.42 - 0.03 * k + (0.08 if k % 2 else 0)
        b.cyl("sack", 1.5 - 0.0 * k, 0, z0, z1, r, 0.42 - 0.03 * (k + 1) + (0 if k % 2 else 0.08), 8, (0.62, 0.3, 0.18))
    for s in (-1, 1):
        for x in (0.9, 2.9):
            b.tube("metal", [(1.9, 0, 12.0), (x, s * 2.55, 1.6)], 0.025, 4, IRON)
        b.box("timber", (-0.6, s * 2.78 - 0.06, -0.6), (1.4, s * 2.78 + 0.06, 1.5), (0.4, 0.3, 0.24))
    b.tube("metal", [(1.9, 0, 13.6), (10.3, 0, 2.3)], 0.03, 4, IRON)
    b.lamp(-6.6, 0, 3.6)
    return b


def tv_boat():
    """Rowing boat, 4.6 m, oars shipped."""
    b = Build("tv_boat", 62)
    hull(b, [(-2.2, 0.55, 0.35, 0.12, 0.55), (-1.2, 0.85, 0.7, 0.22, 0.45), (0.6, 0.85, 0.7, 0.24, 0.45), (1.7, 0.45, 0.3, 0.2, 0.55), (2.4, 0.04, 0.02, 0.05, 0.75)], (0.5, 0.95, 0.95), (0.9, 0.8, 0.7), "timber", "timber", 0.08)
    for x in (-1.3, 0.1, 1.2):
        b.box("timber", (x - 0.13, -0.78 if x < 1 else -0.55, 0.5), (x + 0.13, 0.78 if x < 1 else 0.55, 0.55), (0.9, 0.75, 0.55))
    for s in (-1, 1):
        b.beam("timber", (-1.9, s * 0.35, 0.6), (1.5, s * 0.25, 0.62), 0.05, 0.05, (0.95, 0.8, 0.6))
    return b


# ---------------------------------------------------------------- the courtyard

def tv_fountain():
    """Fountain of the seven streets: a stepped stone basin, seven bronze pipe mouths, three falls, a crowned Aether crystal."""
    b = Build("tv_fountain", 61)
    n = 21
    for r, z in ((8.6, 0.16), (8.0, 0.32), (7.4, 0.48)):
        b.cyl("cutstone", 0, 0, FOOT, z, r, sides=28, tint=grey(0.9 if z > 0.4 else 0.82))
    hoop(b, "cutstone", 6.6, 0.4, 1.12, 0.5, n, grey(0.9))
    hoop(b, "cutstone", 6.6, 1.12, 1.3, 0.8, n, grey(1.0))
    hoop(b, "metal", 6.87, 0.66, 0.9, 0.08, n, BRONZE)
    b.cyl("stone", 0, 0, 0.3, 0.5, 6.4, sides=28, tint=(0.5, 0.55, 0.62))
    P = "water"
    b.face(P, [(6.36 * math.cos(math.tau * i / 28), 6.36 * math.sin(math.tau * i / 28), 1.0) for i in range(28)], (0.0, 1.0, 1.0))
    # Column and tiers.
    lathe(b, "cutstone", 0, 0, [(1.9, 0.4), (1.8, 1.3), (1.3, 1.5), (1.1, 2.6), (1.35, 2.9)], 14, grey(0.95))
    tiers = ((3.1, 2.9, 0.75), (2.0, 5.1, 0.55), (1.15, 6.9, 0.4))
    for r, z, h in tiers:
        lathe(b, "metal", 0, 0, [(r * 0.28, z - 0.05), (r * 0.62, z + h * 0.25), (r * 0.93, z + h * 0.7), (r, z + h), (r + 0.1, z + h + 0.04), (r + 0.1, z + h + 0.12), (r - 0.06, z + h + 0.14)], 28, BRONZE)
        b.face(P, [((r - 0.04) * math.cos(math.tau * i / 28), (r - 0.04) * math.sin(math.tau * i / 28), z + h + 0.17) for i in range(28)], (0.0, 1.0, 1.0))
        b.cyl("metal", 0, 0, z + h * 0.45, z + h * 0.6, r * 0.86, r * 0.92, 28, VERDIGRIS)
    lathe(b, "metal", 0, 0, [(0.62, 3.6), (0.5, 3.9), (0.42, 4.7), (0.62, 5.1)], 14, VERDIGRIS)
    lathe(b, "metal", 0, 0, [(0.4, 5.6), (0.32, 5.9), (0.28, 6.6), (0.42, 6.95)], 12, VERDIGRIS)
    # Falling sheets: each tier spills onto the next.
    for (r, z, h), low in zip(tiers, (1.0, 3.78, 5.78)):
        top = z + h + 0.17
        ring = [[((r + 0.1 + out) * math.cos(math.tau * i / 28), (r + 0.1 + out) * math.sin(math.tau * i / 28), zz) for i in range(28)] for out, zz in ((0.0, top), (0.16, top - (top - low) * 0.3), (0.26, low))]
        cum = [0.0, (top - low) * 0.3, top - low]
        for k in range(2):
            for i in range(28):
                j = (i + 1) % 28
                b.face(P, [ring[k + 1][i], ring[k + 1][j], ring[k][j], ring[k][i]], (1.0, 1.0, 1.0), smooth=True,
                       uv=[(i / 4, -cum[k + 1] / 2), ((i + 1) / 4, -cum[k + 1] / 2), ((i + 1) / 4, -cum[k] / 2), (i / 4, -cum[k] / 2)])
    # Seven pipe mouths, one for each street, throwing arcs into the basin.
    for i in range(7):
        a = math.tau * i / 7
        with b.at(0, 0, 0, math.degrees(a)):
            b.tube("metal", [(1.2, 0, 1.6), (2.1, 0, 1.75), (2.7, 0, 2.05), (3.0, 0, 2.05)], [0.24, 0.2, 0.17, 0.26], 10, COPPER)
            b.flanges((1.3, 0, 1.63), (2.1, 0, 1.75), 0.21, 2)
            arc = [(3.0 + 0.42 * t, 0, 2.05 + 0.10 * t - 0.17 * t * t) for t in range(5)]
            for p, q in zip(arc, arc[1:]):
                for s in (-1, 1):
                    w = 0.15
                    f = [(q[0], -w, q[2]), (q[0], w, q[2]), (p[0], w, p[2]), (p[0], -w, p[2])]
                    b.face(P, f if s > 0 else f[::-1], (1.0, 1.0, 1.0), uv=[(0, -(q[0] - 3) / 1.2), (0.3, -(q[0] - 3) / 1.2), (0.3, -(p[0] - 3) / 1.2), (0, -(p[0] - 3) / 1.2)])
            # Bronze lamp posts on the rim between the mouths.
            with b.at(0, 0, 0, 180 / 7):
                b.cyl("metal", 6.6, 0, 1.3, 1.55, 0.2, 0.12, 8, BRONZE)
                b.cyl("metal", 6.6, 0, 1.55, 3.1, 0.06, 0.05, 8, BRONZE)
                b.lamp(6.6, 0, 3.65, "aether" if i % 2 else "glass", 0.0, 0.16)
                b.beam("metal", (6.6, 0, 3.05), (6.6, 0, 3.25), 0.3, 0.3, BRONZE)
    # Crown: a gear ring, claws and the crystal.
    with frame(b, Matrix.Translation((0, 0, 7.75))):
        gear(b, 0.95, 0.18, 14, 7, "metal", BRASS)
    for i in range(7):
        a = math.tau * i / 7
        c, s = math.cos(a), math.sin(a)
        b.tube("metal", [(0.55 * c, 0.55 * s, 7.75), (0.95 * c, 0.95 * s, 8.4), (0.8 * c, 0.8 * s, 9.3), (0.42 * c, 0.42 * s, 9.9)], [0.09, 0.08, 0.06, 0.02], 6, BRONZE)
    lathe(b, "aether", 0, 0, [(0.12, 7.8), (0.6, 8.7), (0.5, 9.6), (0.01, 11.2)], 6)
    for i in range(5):
        a = math.tau * i / 5
        crystal(b, "aether", (0.3 * math.cos(a), 0.3 * math.sin(a), 7.9), (math.cos(a) * 0.55, math.sin(a) * 0.55, 1.0), 0.16, 1.1)
    b.light("aether", 0, 0, 9.0, 22)
    b.light("aether", 0, 0, 2.2, 9)
    return b


# ---------------------------------------------------------------- street pieces (doodads/town)

def tv_lamp():
    """Street lamp: fluted iron post, two amber lanterns on scrolled arms and a violet pilot."""
    b = Build("tv_lamp", 71)
    lathe(b, "metal", 0, 0, [(0.26, -0.4), (0.26, 0.25), (0.17, 0.4), (0.13, 0.9), (0.08, 1.05), (0.07, 3.7), (0.12, 3.8), (0.05, 3.95)], 10, IRON)
    b.beam("metal", (-0.62, 0, 3.75), (0.62, 0, 3.75), 0.06, 0.06, IRON)
    for s in (-1, 1):
        b.tube("metal", [(s * 0.06, 0, 3.3), (s * 0.35, 0, 3.42), (s * 0.55, 0, 3.72)], 0.025, 5, IRON)
        b.lamp(s * 0.6, 0, 3.75, "glass", 0.08, 0.15)
    b.lights = [("amber", Vector((0, 0, 3.4)), 11)]
    b.cyl("aether", 0, 0, 3.95, 4.2, 0.07, 0.01, 6)
    return b


def tv_stall():
    """Market stall: striped canvas on poles over a plank counter with crates and scales."""
    b = Build("tv_stall", 72)
    tint = (0.55, 0.16, 0.13)
    for x in (-1.4, 1.4):
        for y, h in ((-0.9, 2.25), (0.9, 2.7)):
            b.beam("timber", (x, y, -0.4), (x, y, h), 0.09)
    for i in range(7):
        a, w = -1.6 + i * 3.2 / 7, 3.2 / 7
        c = tint if i % 2 else (1.0, 0.94, 0.8)
        b.slope("sack", ((a, -1.25, 2.12), (a + w, -1.25, 2.12)), ((a, 1.05, 2.78), (a + w, 1.05, 2.78)), 0.03, "sack", c)
        b.box("sack", (a, -1.28, 1.9), (a + w, -1.25, 2.14), c)
    b.box("plank", (-1.45, -0.85, 0.85), (1.45, 0.0, 0.93), along=(1, 0, 0))
    b.box("plank", (-1.45, -0.83, 0.1), (1.45, -0.77, 0.85), (0.9, 0.8, 0.7))
    for i, t in enumerate(((0.75, 0.35, 0.12), (0.5, 0.62, 0.2), (0.72, 0.15, 0.1))):
        x = -1.0 + i * 0.75
        b.box("timber", (x - 0.3, -0.75, 0.93), (x + 0.3, -0.15, 1.05), (1.2, 1, 0.8))
        for _ in range(9):
            chunk(b, "stucco", (x + b.rnd.uniform(-0.22, 0.22), -0.45 + b.rnd.uniform(-0.22, 0.22), 1.08), 0.075, t)
    b.cyl("metal", 1.2, -0.4, 0.93, 1.45, 0.03, sides=6, tint=BRASS)
    b.beam("metal", (0.95, -0.4, 1.42), (1.45, -0.4, 1.42), 0.03, 0.03, BRASS)
    for x in (0.97, 1.43):
        b.cyl("metal", x, -0.4, 1.12, 1.16, 0.05, 0.13, 10, BRASS)
        b.beam("metal", (x, -0.4, 1.14), (x, -0.4, 1.42), 0.01, 0.01, BRASS)
    crate(b, -0.9, 0.5, 0.36, 10)
    crate(b, 0.8, 0.55, 0.32, -15)
    return b


def tv_bench():
    b = Build("tv_bench", 73)
    for x in (-0.75, 0.75):
        b.tube("metal", [(x, -0.3, -0.2), (x, -0.25, 0.42), (x, 0.18, 0.42), (x, 0.32, 0.95)], 0.035, 6, IRON)
        b.tube("metal", [(x, 0.25, -0.2), (x, 0.18, 0.42)], 0.035, 6, IRON)
    for k in range(4):
        b.box("timber", (-0.95, -0.28 + k * 0.12, 0.43), (0.95, -0.18 + k * 0.12, 0.48), (1.2, 1.0, 0.85))
    for k in range(3):
        b.box("timber", (-0.95, 0.22 + k * 0.04, 0.58 + k * 0.13), (0.95, 0.26 + k * 0.04, 0.68 + k * 0.13), (1.2, 1.0, 0.85))
    return b


def tv_planter():
    """Clipped bush in a riveted copper tub."""
    b = Build("tv_planter", 74)
    lathe(b, "metal", 0, 0, [(0.42, -0.2), (0.44, 0.05), (0.55, 0.62), (0.6, 0.64), (0.6, 0.72), (0.5, 0.7)], 12, VERDIGRIS)
    b.cyl("soil", 0, 0, 0.55, 0.66, 0.5, sides=12)
    for i in range(16):
        a, r = b.rnd.uniform(0, 6.28), b.rnd.uniform(0, 0.38)
        chunk(b, "leaf", (r * math.cos(a), r * math.sin(a), b.rnd.uniform(0.85, 1.55)), b.rnd.uniform(0.2, 0.32), b.tone((0.16, 0.30, 0.12), 0.25), 1.0)
    return b


def tv_bollard():
    b = Build("tv_bollard", 75)
    lathe(b, "metal", 0, 0, [(0.16, -0.3), (0.16, 0.1), (0.11, 0.18), (0.1, 0.75), (0.15, 0.82), (0.13, 0.95), (0.02, 1.02)], 10, IRON)
    return b


TOWN = (tv_lamp, tv_stall, tv_bench, tv_planter, tv_bollard, tv_boat)
TARGETS = {k: row(**v) for k, v in ROWS.items()}
TARGETS |= {f.__name__: f for f in (tv_cottage, tv_villa, tv_inn, tv_hall, tv_smithy, tv_machine, tv_carpenter, tv_gunsmith, tv_steamhouse,
                                    tv_warehouse, tv_customs, tv_quay, tv_crane, tv_pier, tv_shed, tv_gantry, tv_lighthouse,
                                    tv_steamer, tv_barge, tv_fountain) + TOWN}

if __name__ == "__main__":
    export(TARGETS, lambda name: "town" if name in [f.__name__ for f in TOWN] else "buildings")
