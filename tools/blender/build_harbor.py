"""Harbor's own pieces (the City Figment style): the ironclad on its slip, dock buildings, skyline works, quay face, cargo.

Run headless:  blender -b --factory-startup --python tools/blender/build_harbor.py -- [name ...]
Writes assets/models/doodads/buildings/hb_*.glb, and quayside clutter to assets/models/doodads/town/.
Fronts face -Y. The quay face is QUAY_LENGTH long with its top at z 0; StreetBuilder stretches it to fit.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_downtown import *  # noqa: E402,F403

TARRED = (0.34, 0.30, 0.28)
HULLGREY = (0.62, 0.68, 0.70)
REDLEAD = (0.80, 0.22, 0.14)
ROPE = (0.86, 0.72, 0.50)
QUAY_LENGTH = 10.0


# ---------------------------------------------------------------- the slip

def hb_ironclad():
    """A warship's bow coming out of its building shed, on a slip between two stagings."""
    b = Build("hb_ironclad", 201)
    hx, y0, y1, eave, ridge = 12.6, -6.0, 8.0, 19.0, 23.5
    # Shed: lattice portal frames, tin roof with glass strips, closed back and sides.
    b.box("cutstone", (-hx, y0, FOOT), (hx, y1, 0.12), grey(0.6), skip="z")
    for y in (y0 + 0.4, (y0 + y1) / 2, y1 - 0.4):
        for s in (-1, 1):
            for dx in (0.0, 1.1):
                b.beam("metal", (s * (hx - 0.25 - dx), y, 0.1), (s * (hx - 0.25 - dx), y, eave), 0.26, 0.3, RUSTED)
            for k in range(9):
                a, c = (hx - 0.25, hx - 1.35)[::1 if k % 2 else -1]
                b.beam("metal", (s * a, y, 0.4 + k * 2.05), (s * c, y, 0.4 + (k + 1) * 2.05), 0.1, 0.12, RUSTED)
            b.beam("metal", (s * (hx - 0.2), y, eave), (0, y, ridge), 0.26, 0.34, RUSTED)
            b.beam("metal", (s * (hx - 0.2), y, eave - 1.3), (0, y, ridge - 2.2), 0.2, 0.26, RUSTED)
            for k in range(6):
                t, u = k / 6, (k + 1) / 6
                b.beam("metal", (s * (hx - 0.2) * (1 - t), y, eave - 1.3 + (ridge - 0.9 - eave) * t), (s * (hx - 0.2) * (1 - u), y, eave + (ridge - eave) * u), 0.09, 0.1, RUSTED)
    for s in (-1, 1):
        x = s * hx
        for z0, z1, mat, t in ((0.1, 2.6, "brick", SOOTY), (2.6, 9.0, "corrugated", RUSTED), (9.0, 11.6, "glass", grey(0.7)), (11.6, eave, "corrugated", RUSTED)):
            p = [(x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1)]
            b.face(mat, p if s > 0 else p[::-1], t)
            q = [(x - s * 0.1, *v[1:]) for v in p]
            b.face(mat, q[::-1] if s > 0 else q, mul(t, 0.7))
        for k in range(8):
            y = y0 + (y1 - y0) * k / 7
            b.beam("metal", (x, y, 9.0), (x, y, 11.6), 0.1, 0.1, IRON)
    with forward(b):
        saddle(b, "corrugated", y0, y1, -hx, hx, eave, ridge, 0.5, 0.35, RUSTED)
        for s in (-1, 1):
            for x in (y0 + 3.2, y0 + 9.2):
                f = [(x, s * 9.4, eave + 1.38), (x + 2.6, s * 9.4, eave + 1.38), (x + 2.6, s * 3.0, eave + 3.66), (x, s * 3.0, eave + 3.66)]
                b.face("glass", f if s < 0 else f[::-1], grey(0.8))
    b.face("corrugated", [(hx, y1, 0.1), (-hx, y1, 0.1), (-hx, y1, eave), (hx, y1, eave)], RUSTED)
    b.face("corrugated", [(-hx, y1 - 0.1, 0.1), (hx, y1 - 0.1, 0.1), (hx, y1 - 0.1, eave), (-hx, y1 - 0.1, eave)], mul(RUSTED, 0.6))
    b.face("glass", [(hx, y1, eave), (-hx, y1, eave), (0, y1, ridge)], grey(0.6))
    b.face("glass", [(-hx, y1 - 0.1, eave), (hx, y1 - 0.1, eave), (0, y1 - 0.1, ridge)], grey(0.8))
    # Name board and lamps across the mouth, the travelling crane inside.
    b.box("metal", (-5.0, y0 - 0.1, eave + 0.6), (5.0, y0 + 0.1, eave + 2.2), NAVY)
    for z in (eave + 0.55, eave + 2.15):
        b.box("metal", (-5.1, y0 - 0.16, z), (5.1, y0 + 0.12, z + 0.1), BRASS)
    rnd, x = random.Random(9), -4.5
    while x < 4.2:
        k = rnd.choice((0.3, 0.5, 0.62))
        b.box("metal", (x, y0 - 0.17, eave + 1.0), (x + k, y0 - 0.1, eave + 1.75), BRASS, skip="Y")
        x += k + rnd.choice((0.18, 0.18, 0.6))
    for x in (-8.6, 8.6):
        b.tube("metal", [(x, y0, eave - 0.2), (x, y0 - 0.9, eave + 0.1), (x, y0 - 1.1, eave - 0.3)], 0.06, 6, IRON)
        b.tube("metal", [(x, y0 - 1.1, eave - 0.25), (x, y0 - 1.1, eave - 0.75)], [0.12, 0.6], 12, TEALED)
        b.cyl("glass", x, y0 - 1.1, eave - 0.98, eave - 0.72, 0.26, sides=10)
        b.light("flood", x, y0 - 1.6, eave - 2.0, 30)
    b.girder((-hx + 1.4, 2.0, 17.6), (hx - 1.4, 2.0, 17.6), 0.8, OCHRE)
    b.box("metal", (3.2, 1.2, 17.9), (5.0, 2.8, 18.9), IRON)
    b.tube("metal", [(4.1, 1.3, 17.9), (4.1, 1.3, 15.2)], 0.05, 5, IRON)

    # The ship, bow to the street. Hull frame: x forward, waterline at 0.
    zw = 5.0
    st = [(-7.6, 7.4, 6.9, 4.2, 8.4), (-4.5, 7.2, 6.4, 4.2, 8.6), (-1.0, 6.4, 5.2, 4.1, 8.9), (2.4, 4.9, 3.4, 3.9, 9.3), (5.0, 3.1, 1.7, 3.5, 9.8), (6.9, 1.3, 0.55, 2.8, 10.3), (7.7, 0.16, 0.08, 1.7, 10.6)]
    with b.at(0, 1.2, zw, -90):
        hull(b, st, HULLGREY, REDLEAD, "plate", stripe=mul(HULLGREY, 0.75), bulwark=0.9)
        for (xa, da, wa, _, ha), (xb, db, wb, _, hb_) in zip(st, st[1:]):
            for s in (-1, 1):        # armour belt, rubbing strake, waterline
                for za, zb, k in ((0.25, 0.25, 0.14), (0.62 * ha, 0.62 * hb_, 0.3)):
                    fa, fb = (wa, wb) if k < 0.2 else ((wa + da) / 2 + 0.02 + (da - wa) * 0.08, (wb + db) / 2 + 0.02 + (db - wb) * 0.08)
                    b.beam("metal", (xa, s * fa, za), (xb, s * fb, zb), k * 0.6, k, BRASS if k < 0.2 else IRON)
        # Ram, stem bar and the brass figure: a sunburst round an Aether eye.
        b.beam("metal", (7.72, 0, -1.8), (7.86, 0, 11.4), 0.24, 0.3, IRON)
        b.tube("metal", [(6.6, 0, -2.0), (8.0, 0, -1.7), (9.3, 0, -1.3)], [1.0, 0.75, 0.12], 12, BRONZED)
        lathe_at = [(7.8, 0, 8.6), (8.15, 0, 8.6)]
        b.tube("metal", lathe_at, [1.25, 1.1], 18, BRASS)
        b.tube("aether", [(8.12, 0, 8.6), (8.42, 0, 8.6)], [0.62, 0.3], 12)
        for i in range(12):
            a = math.tau * i / 12
            r = 2.3 if i % 2 == 0 else 1.75
            b.beam("metal", (7.95, 1.1 * math.cos(a), 8.6 + 1.1 * math.sin(a)), (7.75, r * math.cos(a), 8.6 + r * math.sin(a)), 0.12, 0.16, BRASS)
        for s in (-1, 1):        # hawse pipes, chains and anchors
            b.ring("metal", (5.6, s * 2.45, 7.6), (0.35, s, 0), 0.42, 0.16, 12, IRON)
            b.tube("metal", [(5.7, s * 2.55, 7.5), (6.1, s * 2.5, 5.6), (6.1, s * 2.3, 4.2)], 0.09, 6, RUSTED)
            b.beam("metal", (6.1, s * 2.35, 4.4), (6.1, s * 2.25, 2.4), 0.22, 0.26, IRON)
            b.tube("metal", [(5.0, s * 2.55, 3.2), (5.4, s * 2.5, 2.4), (6.1, s * 2.4, 2.15), (6.8, s * 2.1, 2.4), (7.2, s * 1.9, 3.2)], [0.06, 0.18, 0.22, 0.18, 0.06], 6, IRON)
            for k in range(3):
                b.ring("metal", (-5.6 + k * 2.4, s * (7.16 - 0.42 * k), 6.6 + 0.1 * k), (0.06, s, 0), 0.3, 0.08, 10, BRASS)
        # Forward turret, conning tower.
        lathe(b, "plate", -2.6, 0, [(3.0, 8.6), (3.0, 9.4), (2.5, 9.5), (2.4, 11.2), (1.9, 11.9), (0.01, 12.1)], 18, HULLGREY)
        for s in (-1, 1):
            b.tube("metal", [(-0.6, s * 0.8, 10.7), (2.2, s * 0.8, 11.0), (5.4, s * 0.8, 11.35)], [0.42, 0.34, 0.24], 12, STEEL)
            b.ring("metal", (5.4, s * 0.8, 11.35), (1, 0, 0.1), 0.24, 0.1, 12, BRASS)
    # Keel blocks, shores and stagings.
    for i in range(6):
        y = -5.0 + i * 2.4
        b.box("timber", (-1.1, y - 0.35, 0.1), (1.1, y + 0.35, 1.0 if i else 1.5), TIMBER)
    for s in (-1, 1):
        for i in range(5):
            y, w = 6.0 - i * 2.5, (6.4, 6.0, 5.0, 3.6, 2.1)[i]
            b.beam("timber", (s * (w + 3.0), y, 0.1), (s * w, y, 4.6), 0.3, 0.3, TIMBER)
        rows, xs = (-4.6, -1.0, 2.6, 6.2), (10.4, 8.6)
        for y in rows:
            for x in xs:
                b.beam("timber", (s * x, y, 0.1), (s * x, y, 14.6), 0.2, 0.2, TIMBER)
        for z in (4.2, 7.6, 11.0, 14.0):
            b.box("plank", (min(s * 8.3, s * 10.7), -5.0, z), (max(s * 8.3, s * 10.7), 6.6, z + 0.1), grey(0.8))
            b.beam("timber", (s * 8.45, -5.0, z + 1.0), (s * 8.45, 6.6, z + 1.0), 0.08, 0.08, TIMBER)
        for i, (ya, yb) in enumerate(zip(rows, rows[1:])):
            for k, z in enumerate((0.3, 4.2, 7.6, 11.0)):
                p, q = (ya, yb) if (i + k) % 2 else (yb, ya)
                b.beam("timber", (s * 10.5, p, z), (s * 10.5, q, z + 3.2), 0.1, 0.12, TIMBER)
        b.ladder((s * 9.6, -4.9, 0.1), (s * 9.6, -4.3, 7.8), 0.5, IRON)
        for y, z in ((-4.7, 6.6), (1.0, 10.0), (-4.7, 13.0)):
            b.lamp(s * 8.5, y, z, "glass", 0.2, 0.2)
        # Rivet forges glowing on the slip and on the staging.
        b.cyl("metal", s * 5.6, -4.9, 0.1, 0.95, 0.45, 0.6, 10, IRON)
        b.cyl("molten", s * 5.6, -4.9, 0.95, 1.05, 0.5, sides=10)
        b.light("amber", s * 5.6, -5.2, 1.8, 12)
        b.light("flood", s * 7.4, -7.2, 9.0, 18)
    # A plank fence with an iron gate keeps the yard off the slip.
    for s in (-1, 1):
        for i in range(5):
            x = 2.6 + i * 2.0
            b.box("plank", (min(s * x, s * (x + 1.94)), y0 - 0.55, 0.0), (max(s * x, s * (x + 1.94)), y0 - 0.45, 1.5 + 0.08 * (i % 2)), TIMBER)
        b.box("cutstone", (s * 2.3 - 0.3, y0 - 0.8, FOOT), (s * 2.3 + 0.3, y0 - 0.2, 1.9), grey(0.8), skip="z")
    for k in range(9):
        b.beam("metal", (-1.84 + k * 0.46, y0 - 0.5, 0.05), (-1.84 + k * 0.46, y0 - 0.5, 1.65), 0.05, 0.05, IRON)
    for z in (0.3, 1.4):
        b.beam("metal", (-2.0, y0 - 0.5, z), (2.0, y0 - 0.5, z), 0.07, 0.08, IRON)
    return b


# ---------------------------------------------------------------- dock buildings

def hoist(b, x, y, z, reach=1.7):
    """Hoist beam under its little tin hood, a crate on the rope."""
    b.beam("metal", (x, y + 0.5, z), (x, y - reach, z), 0.2, 0.28, IRON)
    b.beam("metal", (x, y, z - 1.1), (x, y - reach * 0.75, z - 0.1), 0.1, 0.12, IRON)
    b.box("corrugated", (x - 0.75, y - reach - 0.15, z + 0.75), (x + 0.75, y + 0.1, z + 0.83), RUSTED)
    for s in (-1, 1):
        b.beam("timber", (x + s * 0.65, y - reach, z + 0.1), (x + s * 0.65, y - reach, z + 0.76), 0.09, 0.09, TIMBER)
    b.ring("metal", (x, y - reach + 0.25, z - 0.3), (1, 0, 0), 0.2, 0.1, 10, BRASS)


def store(w, d, floors, fh, tint, doors, gable=True, seed=1, band=CREAM, tank=False):
    """Bonded store: stacks of loading doors up the front, iron shutters between, a hoist over each stack."""
    def make():
        b = Build("store", seed)
        hx, hy, g0 = w / 2, d / 2, 0.35
        top = g0 + 0.6 + floors * fh
        lo, hi = (-hx, -hy), (hx, hy)
        footing(b, lo, hi, g0, "cutstone", grey(0.7))
        n = max(2, round(w / 2.4))
        for k in range(floors):
            z0, z1 = g0 + k * fh + (0.6 if k else 0), g0 + (k + 1) * fh + 0.6
            holes = []
            for i in range(n):
                cx = w * (i + 0.5) / n
                if i in doors:
                    holes.append(("gate", (cx - 1.05, cx + 1.05, z0 + (0.05 if k else 0.0), z0 + 2.6), {"tint": (0.16, 0.30, 0.28) if seed % 2 else (0.50, 0.21, 0.14)}))
                else:
                    holes.append(("arch", (cx - 0.55, cx + 0.55, z0 + 0.95, z0 + 2.4), {"cols": 2, "rows": 3}))
            m = max(2, round(d / 4.6))
            side = [("arch", (o[0], o[1], z0 + 0.95, z0 + 2.3), {"cols": 2, "rows": 3}) for o in spaced(d, m, 1.0, 0, 0)]
            storey(b, "brick", lo, hi, z0, z1, holes, side, [], side, SOOTY if k == 0 else tint, 0.5 if k == 0 else 0.85)
            course(b, hx, -hy, hy, z1 - 0.12, 0.16, 0.06)
            for i in doors:
                cx = -hx + w * (i + 0.5) / n
                if k:
                    b.box("timber", (cx - 1.3, -hy - 0.75, z0 - 0.06), (cx + 1.3, -hy, z0 + 0.06), TIMBER)
                    for s in (-1.1, 1.1):
                        b.beam("metal", (cx + s, -hy, z0 - 0.75), (cx + s, -hy - 0.62, z0 - 0.06), 0.06, 0.06, IRON)
                else:
                    b.bracket_lamp(cx + 1.35, -hy, 3.0, 0.6)
        # Iron tie plates, and the owner's painted band.
        for i in range(1, n):
            for k in range(1, floors):
                b.box("metal", (-hx + w * i / n - 0.16, -hy - 0.05, g0 + k * fh + 0.35), (-hx + w * i / n + 0.16, -hy, g0 + k * fh + 0.67), IRON, skip="Y")
        z = g0 + floors * fh + 0.1 - 1.0
        rise = 0.0
        if gable:
            rise = hx * 0.62
            with forward(b):
                saddle(b, "slate", -hy + 0.3, hy, -hx, hx, top, top + rise, 0.0, 0.1)
                ends(b, "brick", -hy, hy, -hx, hx, top, top + rise, tint)
            stepped(b, "brick", tint, hx, -hy, top, top + rise, 6)
            oculus(b, 0, -hy - 0.02, top + rise * 0.32, 0.55)
            hoist(b, 0, -hy, top + rise * 0.72)
        else:
            flat(b, hx, -hy, hy, top, 1.5, "brick", tint)
            b.box("stucco", (-hx + 0.35, -hy - 0.04, top + 0.25), (hx - 0.35, -hy, top + 1.25), band, skip="Y")
            rnd, x = random.Random(seed), -hx + 0.8
            while x < hx - 1.3:
                k = rnd.choice((0.26, 0.42, 0.5))
                b.box("metal", (x, -hy - 0.07, top + 0.45), (x + k, -hy - 0.04, top + 1.05), IRON, skip="Y")
                x += k + rnd.choice((0.13, 0.13, 0.42))
            for i in doors:
                hoist(b, -hx + w * (i + 0.5) / n, -hy, top - 0.2)
            if tank:
                g_watertank(hx * 0.35, 1.2)(b, dict(eave=top))
            b.box("brick", (-hx * 0.7, 0.5, top), (-hx * 0.1, 3.2, top + 2.6), tint, skip="z")
            b.box("corrugated", (-hx * 0.7 - 0.15, 0.35, top + 2.6), (-hx * 0.1 + 0.15, 3.35, top + 2.72), RUSTED)
        b.tube("metal", [(hx - 0.2, -hy - 0.07, top - 0.2), (hx - 0.2, -hy - 0.07, 0.1)], 0.07, 6, IRON)
        for i, (x, s) in enumerate(((hx - 0.7, 0.45), (hx - 1.5, 0.36))):
            crate(b, x, -hy - 0.5, s, i * 20)
        return b
    return make


def hb_netloft():
    """Tarred timber net loft: boat doors below, a sail floor above, nets hung from the balcony."""
    b = Build("hb_netloft", 211)
    hx, hy, g0, z1, eave, ridge = 4.4, 4.6, 0.2, 4.0, 7.4, 11.2
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0, "stone", grey(0.8))
    side = [("win", o, {"cols": 2, "rows": 2}) for o in spaced(2 * hy, 2, 1.1, 1.5, 2.8)]
    up = [("win", o, {"cols": 2, "rows": 3}) for o in spaced(2 * hy, 3, 1.0, 5.0, 6.6)]
    storey(b, "plank", lo, hi, g0, z1, [("gate", (0.9, 4.1, g0, 3.4), {"tint": TEALED}), ("door", (5.6, 6.7, g0, 2.5), {"tint": TEALED}), ("win", (7.1, 8.2, 1.3, 2.5), {"cols": 2, "rows": 2})], side, [], side, TARRED, 0.8)
    storey(b, "plank", lo, hi, z1, eave, [("win", (0.7, 2.3, 4.9, 6.5), {"cols": 3, "rows": 3}), ("door", (3.8, 5.0, z1 + 0.1, 6.3), {"tint": TEALED}), ("win", (6.5, 8.1, 4.9, 6.5), {"cols": 3, "rows": 3})], up, [], up, TARRED, 0.9)
    with forward(b):
        saddle(b, "corrugated", -hy, hy, -hx, hx, eave, ridge, 0.4, 0.3, RUSTED)
        ends(b, "plank", -hy, hy, -hx, hx, eave, ridge, TARRED)
    b.box("glass", (-0.7, -hy - 0.05, 8.2), (0.7, -hy, 9.4), grey(0.95), skip="Y")
    b.beam("timber", (0, -hy - 0.08, 8.1), (0, -hy - 0.08, 9.5), 0.08, 0.08, TIMBER)
    for z in (8.15, 9.45):
        b.beam("timber", (-0.8, -hy - 0.08, z), (0.8, -hy - 0.08, z), 0.1, 0.1, TIMBER)
    y = -hy - 1.2
    b.box("plank", (-hx, y, z1 - 0.05), (hx, -hy, z1 + 0.07), TIMBER)
    for x in (-hx + 0.1, -0.1, hx - 0.1):
        b.beam("timber", (x, y + 0.1, FOOT), (x, y + 0.1, z1 + 1.1), 0.16, 0.16, TIMBER)
    b.beam("timber", (-hx, y + 0.08, z1 + 1.08), (hx, y + 0.08, z1 + 1.08), 0.09, 0.12, TIMBER)
    for x0, x1, t in ((-4.0, -0.6, (0.40, 0.50, 0.46)), (0.4, 3.6, (0.62, 0.40, 0.26))):   # nets over the rail
        n = 7
        for i in range(n):
            u, v = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
            da, db = z1 - 0.5 - 0.5 * math.sin(math.pi * i / n), z1 - 0.5 - 0.5 * math.sin(math.pi * (i + 1) / n)
            ya, yb = y - 0.03 - 0.1 * (i % 2), y - 0.03 - 0.1 * ((i + 1) % 2)
            b.face("sack", [(u, ya, da), (v, yb, db), (v, y + 0.02, z1 + 1.16), (u, y + 0.02, z1 + 1.16)], [mul(t, 0.6), mul(t, 0.6), t, t])
        for i in range(4):
            lathe(b, "metal", x0 + 0.4 + i * (x1 - x0 - 0.8) / 3, y - 0.2, [(0.02, z1 + 0.2), (0.14, z1 + 0.34), (0.02, z1 + 0.48)], 6, OCHRE)
    sign(b, hx - 0.3, -hy - 1.15, 4.9, "fish", NAVY)
    b.bracket_lamp(0.55, -hy, 3.0, 0.5)
    stack(b, 2.2, 2.4, 8.6, 12.0, 0.18, RUSTED)
    return b


def hb_cannery():
    """Cannery: saw-tooth glass roof over brick, twin boilers' stacks, a fish on the name board."""
    b = Build("hb_cannery", 212)
    hx, hy, g0, top = 7.4, 5.6, 0.3, 6.4
    lo, hi = (-hx, -hy), (hx, hy)
    footing(b, lo, hi, g0, "cutstone", grey(0.7))
    front = [("gate", (0.9, 3.9, g0, 3.6), {"tint": (0.18, 0.34, 0.40)})] + [("win", (o[0], o[1], 1.7, 5.2), {"cols": 4, "rows": 5}) for o in spaced(7.6, 3, 1.9, 0, 0, 4.4)] + [("door", (12.7, 13.8, g0, 2.6), {"tint": (0.18, 0.34, 0.40)})]
    side = [("win", (o[0], o[1], 1.9, 5.0), {"cols": 3, "rows": 5}) for o in spaced(2 * hy, 3, 1.8, 0, 0)]
    storey(b, "brick", lo, hi, g0, top, front, side, [], side, PLUM, 0.55)
    b.box("cutstone", (-hx - 0.08, -hy - 0.12, top - 0.05), (hx + 0.08, hy + 0.1, top + 0.2), grey(0.85))
    n = 4
    s = 2 * hx / n
    for i in range(n):        # teeth: glass to the left, tin to the right
        x0, x1, z = -hx + i * s, -hx + (i + 1) * s, top + 0.2
        b.face("glass", [(x0, hy, z), (x0, -hy, z), (x0 + 0.5, -hy, z + 2.5), (x0 + 0.5, hy, z + 2.5)], grey(0.9))
        b.face("corrugated", [(x0 + 0.5, -hy, z + 2.5), (x1, -hy, z), (x1, hy, z), (x0 + 0.5, hy, z + 2.5)], RUSTED, (1, 0, -0.8))
        for y, w in ((-hy, 1), (hy, -1)):
            p = [(x0, y, z), (x1, y, z), (x0 + 0.5, y, z + 2.5)]
            b.face("brick", p if w > 0 else p[::-1], PLUM)
            b.beam("metal", (x0 + 0.5, y, z + 2.5), (x1, y, z), 0.16, 0.16, IRON)
            b.beam("metal", (x0, y, z), (x0 + 0.5, y, z + 2.5), 0.16, 0.16, IRON)
        for k in range(1, 6):
            y = -hy + 2 * hy * k / 6
            b.beam("metal", (x0, y, z), (x0 + 0.5, y, z + 2.5), 0.08, 0.08, IRON)
    b.box("stucco", (-3.4, -hy - 0.32, top - 0.35), (4.6, -hy - 0.14, top + 1.05), (0.12, 0.26, 0.32))
    for z in (top - 0.4, top + 1.0):
        b.box("metal", (-3.5, -hy - 0.36, z), (4.7, -hy - 0.12, z + 0.08), BRASS)
    rnd, x = random.Random(3), -1.6
    b.tube("metal", [(-2.9, -hy - 0.36, top + 0.35), (-2.4, -hy - 0.36, top + 0.35), (-1.95, -hy - 0.36, top + 0.35)], [0.05, 0.24, 0.05], 8, BRASS)
    while x < 4.0:
        k = rnd.choice((0.26, 0.4, 0.5))
        b.box("metal", (x, -hy - 0.38, top + 0.05), (x + k, -hy - 0.32, top + 0.65), BRASS, skip="Y")
        x += k + rnd.choice((0.13, 0.13, 0.4))
    for x in (3.0, 5.6):
        lathe(b, "brick", x, 3.2, [(0.95, top), (0.72, 14.2), (0.92, 14.4), (0.92, 14.9), (0.7, 15.0)], 14, PLUM)
        b.cyl("metal", x, 3.2, 12.4, 12.6, 0.82, sides=14, tint=IRON)
    b.bracket_lamp(-3.2, -hy, 3.2, 0.7)
    b.bracket_lamp(5.0, -hy, 3.2, 0.7)
    return b


# ---------------------------------------------------------------- skyline

def hb_gasometer():
    """Gas holder: a riveted bell risen in its ring of iron columns."""
    b = Build("hb_gasometer", 221)
    r, h, n = 13.0, 26.0, 16
    b.cyl("brick", 0, 0, -1.0, 3.0, r + 1.0, sides=32, tint=SOOTY)
    b.cyl("plate", 0, 0, 3.0, 11.0, r, sides=32, tint=RUSTED, cap=False)
    b.cyl("plate", 0, 0, 11.0, 19.0, r - 0.6, sides=32, tint=mul(RUSTED, 1.15), cap=False)
    b.cyl("metal", 0, 0, 10.7, 11.1, r + 0.25, sides=32, tint=IRON)
    lathe(b, "plate", 0, 0, [(r - 0.6, 19.0), (r * 0.7, 20.2), (r * 0.3, 20.9), (0.01, 21.0)], 32, RUSTED)
    c = [((r + 0.9) * math.cos(math.tau * i / n), (r + 0.9) * math.sin(math.tau * i / n)) for i in range(n)]
    for i in range(n):
        p, q = c[i], c[(i + 1) % n]
        b.beam("metal", (*p, 3.0), (*p, h), 0.5, 0.5, IRON)
        lathe(b, "metal", *p, [(0.45, h), (0.3, h + 0.8), (0.02, h + 1.6)], 6, BRASS)
        for k, z in enumerate((10.5, 18.2, h - 0.3)):
            b.beam("metal", (*p, z), (*q, z), 0.3, 0.5, IRON)
            b.beam("metal", (*p, z - 7.2), (*q, z - 0.3), 0.12, 0.12, IRON)
            b.beam("metal", (*q, z - 7.2), (*p, z - 0.3), 0.12, 0.12, IRON)
    for i in range(0, n, 4):
        lathe(b, "aether", *c[i], [(0.2, h + 1.4), (0.5, h + 2.0), (0.02, h + 3.0)], 6)
    return b


def hb_powerhouse():
    """Pumping station with three great smokestacks, lit windows for the skyline."""
    b = Build("hb_powerhouse", 222)
    hx, hy, top = 12.0, 7.0, 15.0
    footing(b, (-hx, -hy), (hx, hy), 0.4, "cutstone", grey(0.7))
    wide = [("arch", (o[0], o[1], 3.0, 12.5), {"cols": 3, "rows": 8}) for o in spaced(2 * hx, 6, 2.2, 0, 0)]
    side = [("arch", (o[0], o[1], 3.0, 12.5), {"cols": 3, "rows": 8}) for o in spaced(2 * hy, 3, 2.2, 0, 0)]
    storey(b, "brick", (-hx, -hy), (hx, hy), 0.4, top, wide, side, wide, side, SOOTY, 0.7)
    b.box("cutstone", (-hx - 0.3, -hy - 0.3, top), (hx + 0.3, hy + 0.3, top + 0.6), grey(0.8))
    saddle(b, "slate", -hx, hx, -hy, hy, top + 0.6, 20.0, 0.2, 0.3)
    ends(b, "brick", -hx, hx, -hy, hy, top + 0.6, 20.0, SOOTY)
    for i, (x, z) in enumerate(((-7.5, 40.0), (0.0, 45.0), (7.5, 38.0))):
        lathe(b, "brick", x, 2.5, [(2.4, 10.0), (2.1, 20.0), (1.45, z), (1.9, z + 0.4), (1.9, z + 1.6), (1.5, z + 1.8)], 18, STOCK if i == 1 else SOOTY)
        for k in range(1, 4):
            zz = 20 + (z - 20) * k / 4
            b.cyl("metal", x, 2.5, zz, zz + 0.3, 2.1 - 0.65 * k / 4 + 0.06, sides=18, tint=IRON)
        b.cyl("stucco", x, 2.5, z - 4.0, z - 2.4, 1.62, 1.56, 18, CREAM, cap=False)
    return b


# ---------------------------------------------------------------- quay

def hb_quayface():
    """Ten metres of quay wall, the coping flush with the paving: water side at -Y, the edge line at y 0."""
    b = Build("hb_quayface", 231)
    h = QUAY_LENGTH / 2
    b.box("cutstone", (-h, -0.35, -6.0), (h, 0.2, -0.3), grey(0.62), skip="zZxX")
    b.box("cutstone", (-h, -0.5, -0.34), (h, 0.75, 0.14), grey(0.92), skip="zxX")
    b.box("cutstone", (-h, -0.42, -2.5), (h, -0.3, -2.1), (0.36, 0.42, 0.34), skip="YxX")     # weed at the tide line
    for x in (-3.75, -1.25, 1.25, 3.75):
        b.box("timber", (x - 0.18, -0.8, -5.0), (x + 0.18, -0.34, -0.1), (0.5, 0.48, 0.42))
        for z in (-0.7, -2.0):
            b.box("metal", (x - 0.22, -0.84, z), (x + 0.22, -0.33, z + 0.16), RUSTED)
    b.beam("timber", (-h, -0.86, -1.3), (h, -0.86, -1.3), 0.2, 0.28, (0.5, 0.48, 0.42))
    for x in (-2.5, 2.5):
        lathe(b, "metal", x, 0.15, [(0.32, 0.14), (0.22, 0.26), (0.2, 0.62), (0.36, 0.74), (0.34, 0.87), (0.05, 0.94)], 12, IRON)
        b.cyl("metal", x, 0.15, 0.3, 0.36, 0.24, sides=12, tint=BRASS)
    b.ladder((0.0, -0.62, -5.0), (0.0, -0.62, 0.25), 0.5, RUSTED)
    return b


# ---------------------------------------------------------------- quayside clutter

def hb_cargo():
    """A sling of crates and casks under its net, half unloaded."""
    b = Build("hb_cargo", 241)
    b.box("timber", (-1.5, -1.1, 0.0), (1.5, 1.1, 0.14), TIMBER)
    for x, y, s, t, z in ((-0.75, -0.3, 0.6, 4, 0.14), (0.6, 0.25, 0.55, -8, 0.14), (-0.5, 0.0, 0.5, 18, 1.34), (0.55, -0.72, 0.32, 30, 0.14)):
        crate(b, x, y, s, t, z)
    for x, y, z in ((1.15, -0.55, 0.14), (0.5, 0.2, 1.24)):
        lathe(b, "plank", x, y, [(0.27, z), (0.36, z + 0.45), (0.27, z + 0.9)], 12, (0.8, 0.62, 0.48))
        for k in (0.12, 0.72):
            b.cyl("metal", x, y, z + k, z + k + 0.07, 0.32, sides=12, tint=IRON)
    for a, c in (((-1.45, -1.0, 0.1), (0.9, 0.8, 1.9)), ((1.45, -1.0, 0.1), (-0.95, 0.6, 2.3)), ((-1.45, 1.0, 0.1), (0.2, -0.5, 2.3))):
        a, c = Vector(a), Vector(c)
        m = (a + c) / 2 + Vector((0, 0, 0.55))
        b.tube("sack", [a, m, c], 0.035, 5, ROPE)
    return b


def hb_nets():
    """Drying rack: nets slung between posts, cork floats, a coil below."""
    b = Build("hb_nets", 242)
    for x in (-1.9, 0, 1.9):
        for s in (-1, 1):
            b.beam("timber", (x, s * 0.7, -0.2), (x, 0, 2.3), 0.11, 0.11, TIMBER)
    b.beam("timber", (-2.2, 0, 2.3), (2.2, 0, 2.3), 0.12, 0.12, TIMBER)
    for s, t in ((-1, (0.36, 0.48, 0.44)), (1, (0.64, 0.42, 0.26))):
        n = 10
        for i in range(n):
            u, v = -2.0 + 4.0 * i / n, -2.0 + 4.0 * (i + 1) / n
            za, zb = [0.45 + 0.35 * abs(math.sin(k * 1.1)) for k in (i, i + 1)]
            p = [(u, s * (0.5 + 0.08 * (i % 2)), za), (v, s * (0.5 + 0.08 * ((i + 1) % 2)), zb), (v, s * 0.06, 2.36), (u, s * 0.06, 2.36)]
            b.face("sack", p if s < 0 else p[::-1], [mul(t, 0.55), mul(t, 0.55), t, t])
            b.face("sack", p[::-1] if s < 0 else p, mul(t, 0.6))
        for i in range(6):
            x = -1.7 + i * 0.68
            lathe(b, "metal", x, s * 0.45, [(0.02, 0.9), (0.12, 1.02), (0.02, 1.14)], 6, OCHRE if i % 2 else REDLEAD)
    for k in range(4):
        b.ring("sack", (1.2, -1.0, 0.06 + k * 0.1), (0, 0, 1), 0.36 - 0.02 * k, 0.11, 12, ROPE)
    return b


def hb_anchor():
    """A great anchor laid up on timbers with a heap of its chain."""
    b = Build("hb_anchor", 243)
    for x in (-1.0, 0.9):
        b.box("timber", (x - 0.15, -1.0, 0.0), (x + 0.15, 1.0, 0.26), TIMBER)
    b.beam("metal", (-1.7, 0, 0.45), (1.5, 0, 0.45), 0.26, 0.3, IRON)
    b.tube("metal", [(0.4, -1.45, 0.45), (1.1, -1.05, 0.45), (1.55, 0, 0.45), (1.1, 1.05, 0.45), (0.4, 1.45, 0.45)], [0.05, 0.17, 0.24, 0.17, 0.05], 8, IRON)
    for s in (-1, 1):
        b.face("metal", [(0.35, s * 1.5, 0.62), (0.95, s * 1.55, 0.5), (0.75, s * 0.95, 0.5)][::s], RUSTED)
        b.face("metal", [(0.35, s * 1.5, 0.6), (0.95, s * 1.55, 0.48), (0.75, s * 0.95, 0.48)][::-s], RUSTED)
    b.beam("timber", (-1.35, 0, 0.0), (-1.35, 0.0, 1.9), 0.2, 0.24, TIMBER)
    b.ring("metal", (-1.85, 0, 0.45), (0, 1, 0), 0.26, 0.09, 12, IRON)
    for i in range(16):
        a, r = i * 1.9, 0.25 + 0.5 * b.rnd.random()
        b.ring("metal", (-1.7 + r * math.cos(a), -1.0 + r * math.sin(a), 0.1 + 0.025 * i), (math.cos(a * 2), math.sin(a * 2), 0.9), 0.15, 0.06, 7, RUSTED)
    return b


def hb_buoys():
    """Channel buoys ashore for paint, one with its Aether lamp."""
    b = Build("hb_buoys", 244)
    for x, y, s, t in ((-0.8, 0.2, 1.0, REDLEAD), (0.95, -0.25, 0.8, (0.16, 0.34, 0.30))):
        with b.at(x, y, 0, 0):
            lathe(b, "plate", 0, 0, [(0.3 * s, 0), (0.78 * s, 0.35 * s), (0.78 * s, 0.9 * s), (0.34 * s, 1.35 * s)], 14, t)
            b.cyl("metal", 0, 0, 0.58 * s, 0.7 * s, 0.8 * s, sides=14, tint=CREAM)
            for i in range(4):
                a = math.tau * (i + 0.5) / 4
                b.beam("metal", (0.32 * s * math.cos(a), 0.32 * s * math.sin(a), 1.3 * s), (0.16 * s * math.cos(a), 0.16 * s * math.sin(a), 2.3 * s), 0.05, 0.05, IRON)
            b.cyl("metal", 0, 0, 2.28 * s, 2.36 * s, 0.24 * s, sides=8, tint=BRASS)
            lathe(b, "aether" if s == 1.0 else "glass", 0, 0, [(0.12 * s, 2.36 * s), (0.16 * s, 2.55 * s), (0.04 * s, 2.75 * s)], 6)
    return b


def hb_pots():
    """Lobster pots, fish boxes and a barrel of floats."""
    b = Build("hb_pots", 245)
    for i, (x, y, z, turn) in enumerate(((-0.8, 0.2, 0, 0), (-0.75, 0.25, 0.55, 8), (0.05, 0.4, 0, -12))):
        with b.at(x, y, z, turn):
            b.box("timber", (-0.4, -0.3, 0.0), (0.4, 0.3, 0.06), TIMBER)
            for dx in (-0.38, 0, 0.38):
                b.tube("timber", [(dx, -0.28, 0.05), (dx, -0.2, 0.4), (dx, 0, 0.52), (dx, 0.2, 0.4), (dx, 0.28, 0.05)], 0.025, 5, TIMBER)
            for k in range(5):
                a = math.pi * (k + 0.5) / 5
                b.beam("timber", (-0.4, 0.28 * math.cos(a), 0.05 + 0.46 * math.sin(a)), (0.4, 0.28 * math.cos(a), 0.05 + 0.46 * math.sin(a)), 0.03, 0.05, TIMBER)
    for k in range(3):
        with b.at(0.95, -0.35, k * 0.26, k * 7):
            b.box("plank", (-0.45, -0.3, 0.0), (0.45, 0.3, 0.24), (0.8, 0.72, 0.6))
    with b.at(0.95, -0.35, 0.78):
        for i in range(9):
            x, y = -0.32 + 0.08 * i, -0.12 + 0.12 * (i % 3)
            b.tube("metal", [(x - 0.14, y, 0.02), (x, y, 0.05), (x + 0.12, y, 0.02), (x + 0.2, y, 0.05)], [0.02, 0.06, 0.02, 0.05], 5, (0.6, 0.68, 0.72))
    return b


TOWN_HB = {f.__name__: f for f in (hb_cargo, hb_nets, hb_anchor, hb_buoys, hb_pots)}
HARBOR = {
    "hb_store_01": store(12.0, 11.0, 5, 3.2, STOCK, (0, 3), True, 251),
    "hb_store_02": store(9.6, 10.5, 6, 3.1, WHITE, (1,), False, 252, CREAM, True),
    "hb_store_03": store(7.2, 10.0, 4, 3.3, PLUM, (1,), True, 253),
    "hb_store_04": store(14.4, 11.0, 4, 3.4, (0.92, 0.84, 0.80), (1, 4), False, 254, (0.62, 0.78, 0.74)),
}
HARBOR |= {f.__name__: f for f in (hb_ironclad, hb_netloft, hb_cannery, hb_gasometer, hb_powerhouse, hb_quayface)} | TOWN_HB

if __name__ == "__main__":
    export(HARBOR, lambda name: "town" if name in TOWN_HB else "buildings")
