"""Wetland Figment maps' own pieces: a paddle steamer aground (Bayou) and a stepped temple (Jungle), with what stands along the way.

Run headless:  blender -b --factory-startup --python tools/blender/build_wetland.py -- [name ...]
Writes doodads/buildings/wt_*.glb (large, fronts face -Y) and town/wt_*.glb (small). JourneyBuilder.gd places them.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from journey_kit import *  # noqa: E402,F403

MOSS = (0.20, 0.26, 0.10)
HANG = (0.42, 0.46, 0.34)
MOSSTONE = (0.62, 0.68, 0.54)
CARVED = (0.46, 0.50, 0.38)


def hanging(b, x, y, z, n=5, h=0.7, w=0.5):
    """Moss or vine strips hanging from (x, y, z), spread along X."""
    for i in range(n):
        q = x + (i / max(1, n - 1) - 0.5) * w
        ln = h * b.rnd.uniform(0.5, 1.1)
        k = b.rnd.uniform(0.05, 0.1)
        t = b.tone(HANG, 0.2)
        two(b, "leaf", [(q - k, y, z), (q + k, y, z), (q + k * 0.5, y - 0.03, z - ln), (q - k * 0.2, y + 0.02, z - ln * 1.1)][::-1], t, (0, 0, 1))


# ---------------------------------------------------------------- Bayou: the steamer

def wt_steamer():
    """The Bayou's last packet boat, hard aground and heeling: two decks of lit cabins, twin stacks, her stern wheel in the mud."""
    b = Build("wt_steamer", 801)
    paint, trim = (0.95, 0.92, 0.84), (0.40, 0.12, 0.10)
    cy = 6.5
    with frame(b, Matrix.Translation((0, cy, 0.55)) @ Matrix.Rotation(math.radians(5.5), 4, "X") @ Matrix.Rotation(math.radians(-2.2), 4, "Y")):
        # Hull: a long shallow box with a raked bow at -X.
        secs = [(-15.5, 0.5, 1.7), (-13.0, 2.6, 1.25), (-9.0, 3.9, 1.1), (0, 4.2, 1.0), (10.5, 4.1, 1.05), (11.0, 4.0, 1.1)]
        for (xa, wa, za), (xb, wb, zb) in zip(secs, secs[1:]):
            for s in (-1, 1):
                q = [(xa + 0.8, s * wa * 0.8, -1.4), (xb, s * wb * 0.86, -1.4), (xb, s * wb, zb), (xa, s * wa, za)]
                b.face("stucco", q if s < 0 else q[::-1], [mul(paint, 0.42)] * 2 + [mul(paint, 0.85)] * 2, (1, 0, 0))
                b.beam("timber", (xa, s * wa, za), (xb, s * wb, zb), 0.18, 0.24, trim)
            b.face("plank", [(xa, -wa, za), (xb, -wb, zb), (xb, wb, zb), (xa, wa, za)], GREYWOOD, (1, 0, 0))
        b.box("stucco", (10.9, -4.0, -1.4), (11.05, 4.0, 1.1), mul(paint, 0.6))
        # Two decks of cabins, posts and railings all round, the texas and pilot house over.
        z = 1.05
        for d, (x0, x1, hw, h) in enumerate(((-7.5, 9.0, 2.7, 2.7), (-6.5, 8.6, 2.5, 2.5))):
            for turn, x, y, w in ((0, x0, -hw, x1 - x0), (90, x1, -hw, hw * 2), (180, x1, hw, x1 - x0), (270, x0, hw, hw * 2)):
                with b.at(x, y, z, turn):
                    n = 9 if w > 8 else 2
                    holes = []
                    for i in range(n):
                        c = w * (i + 0.5) / n
                        holes.append((c - 0.42, c + 0.42, 0.05, 2.05) if (i % 3 == 1 and w > 8) else (c - 0.4, c + 0.4, 0.85, 1.95))
                    painted(b, "stucco", w, 0, h, holes, paint)
                    for i, o in enumerate(holes):
                        if o[2] < 0.5:
                            b.door(o, tint=(0.36, 0.5, 0.46))
                        else:
                            b.window(o, 2, 2, trim, None, None, lit=0.95 if (i * 7 + d) % 5 else 0.12)
            hw2, xa, xb = 4.0, x0 - 1.6, x1 + 1.2
            b.box("plank", (xa, -hw2, z + h), (xb, hw2, z + h + 0.14), GREYWOOD, along=(1, 0, 0))
            b.box("stucco", (xa - 0.05, -hw2 - 0.08, z + h - 0.12), (xb + 0.05, -hw2, z + h + 0.2), trim)
            b.box("stucco", (xa - 0.05, hw2, z + h - 0.12), (xb + 0.05, hw2 + 0.08, z + h + 0.2), trim)
            n = 9
            for i in range(n + 1):
                x = xa + 0.1 + (xb - xa - 0.2) * i / n
                for s in (-1, 1):
                    if (i, s) in ((3, -1),) and d == 0:
                        continue
                    b.beam("stucco", (x, s * (hw2 - 0.12), z), (x, s * (hw2 - 0.12), z + h), 0.13, 0.13, paint)
                    for t in (-1, 1):          # gingerbread brackets
                        b.beam("stucco", (x, s * (hw2 - 0.12), z + h - 0.5), (x + t * 0.45, s * (hw2 - 0.12), z + h - 0.06), 0.05, 0.05, paint)
                if i < n and not (d == 0 and i in (3, 4)):
                    b.rail_guard([(x, -hw2 + 0.12, z), (x + (xb - xa - 0.2) / n, -hw2 + 0.12, z)], 0.95, trim)
                if i % 3 == 1:
                    b.lamp(x + 0.7, -hw2 + 0.5, z + h - 0.02, drop=0.15, size=0.15)
                    hanging(b, x - 0.6, -hw2 - 0.1, z + h - 0.1, 6, 1.0, 1.0)
            z += h + 0.14
        b.box("stucco", (-4.5, -1.5, z), (5.5, 1.5, z + 1.5), paint)
        b.box("plank", (-4.8, -1.8, z + 1.5), (5.8, 1.8, z + 1.62), trim)
        px = -3.0                                 # pilot house
        for turn in range(4):
            with b.at(px, 0, z + 1.62, turn * 90):
                with b.at(-1.2, -1.2):
                    painted(b, "stucco", 2.4, 0, 2.1, [(0.2, 2.2, 0.8, 1.8)], paint)
                    b.window((0.2, 2.2, 0.8, 1.8), 4, 1, trim, None, None, lit=0.9)
        b.cyl("metal", px, 0, z + 3.7, z + 4.5, 2.0, 0.15, 4, VERDIGRIS)
        b.cyl("metal", px, 0, z + 4.4, z + 5.4, 0.06, 0.02, 6, BRASS)
        # Twin stacks with flared crowns, one bent.
        for s in (-1, 1):
            tip = Vector((-7.2, s * 1.7, 12.6)) if s < 0 else Vector((-8.3, s * 1.5, 11.0))
            mid = Vector((-7.0, s * 1.7, 8.4))
            b.tube("metal", [(-7.0, s * 1.7, 0.9), mid, tip], 0.42, 12, (0.24, 0.22, 0.22))
            d = (tip - mid).normalized()
            b.tube("metal", [tip, tip + d * 0.25, tip + d * 0.8, tip + d * 0.9], [0.44, 0.5, 0.95, 0.95], 12, BRASS)
            b.beam("metal", (-7.0, s * 1.7, 7.6), (-4.5, s * 1.2, 6.6), 0.04, 0.04, IRON)
        b.beam("metal", (-7.0, -1.7, 7.9), (-7.0, 1.7, 7.9), 0.1, 0.1, IRON)
        # Boilers under the foredeck roof, the fire still in.
        for y in (-0.9, 0.9):
            b.tube("rustplate", [(-11.6, y, 1.85), (-11.4, y, 1.85), (-8.0, y, 1.85)], [0.5, 0.68, 0.68], 12, (0.8, 0.7, 0.62))
            b.cyl("molten", -11.62, y, 1.6, 2.0, 0.16, sides=6)
        b.light("amber", -12.2, -0.4, 2.0, 7)
        # Stern wheel in its frame.
        paddlewheel(b, (13.6, 0, 1.7), 2.7, 6.4, 14, (0.62, 0.22, 0.17), "Y")
        for s in (-1, 1):
            b.beam("timber", (10.5, s * 3.75, 1.2), (14.4, s * 3.75, 1.7), 0.3, 0.5, GREYWOOD)
            b.beam("metal", (6.0, s * 3.75, 6.2), (14.4, s * 3.75, 2.0), 0.07, 0.07, IRON)
        # Landing stage dropped off the bow side.
        b.beam("timber", (-13.4, -2.2, 1.7), (-13.6, -3.2, 6.0), 0.16, 0.16, GREYWOOD)
    for k in range(8):
        t = k / 8
        b.box("plank", (-10.5, 2.0 - 4.4 * t - 0.5, 1.25 * (1 - t)), (-8.9, 2.0 - 4.4 * t + 0.02, 1.25 * (1 - t) + 0.1), GREYWOOD)
    b.beam("timber", (-10.5, 2.0, 1.1), (-10.5, -2.4, -0.1), 0.14, 0.2, GREYWOOD)
    b.beam("timber", (-8.9, 2.0, 1.1), (-8.9, -2.4, -0.1), 0.14, 0.2, GREYWOOD)
    for x, y, rx, ry, h in ((-13, 4.0, 3.0, 1.8, 0.9), (3, 2.2, 6.0, 1.7, 0.8), (12, 3.2, 3.6, 2.2, 1.1), (0, 11.0, 13, 2.2, 1.0)):   # mud banked against her
        with b.at(x, y):
            turf(b, rx, ry, h, int(x) + 40, (0.55, 0.45, 0.28), 10, 5, 16, "soil")
    b.light("amber", 0, -0.6, 4.2, 14)
    return b


def wt_lantern():
    """Crooked cypress stake with a violet lantern and hanging moss, one of the pairs that mark the dry way."""
    b = Build("wt_lantern", 802)
    lantern_post(b, 3.1, 0.22, "aether", GREYWOOD, 0.65)
    b.beam("timber", (-0.35, 0.1, -0.5), (0.2, 0.0, 1.5), 0.09, 0.09, GREYWOOD)
    b.beam("sack", (0.0, -0.08, 1.1), (0.24, -0.08, 1.35), 0.2, 0.12, ROPE)
    hanging(b, 0.1, -0.35, 2.95, 4, 0.8, 0.3)
    b.tube("bone", [(0.12, -0.14, 1.62), (0.12, -0.22, 1.74), (0.12, -0.18, 1.9)], [0.07, 0.14, 0.09], 7, (0.95, 0.9, 0.78))
    return b


def wt_stilthut():
    """A trapper's hut on stilts: tin roof, a ladder, hides and eel traps hung below."""
    b = Build("wt_stilthut", 803)
    h = 1.7
    for x in (-1.9, 0, 1.9):
        for y in (-1.5, 1.5):
            b.tube("timber", [(x * 1.1, y * 1.12, -0.8), (x, y, h)], 0.12, 7, GREYWOOD)
    b.box("plank", (-2.3, -2.4, h), (2.3, 1.9, h + 0.12), GREYWOOD, along=(1, 0, 0))
    cabin(b, -1.9, 1.9, -1.0, 1.6, 2.1, 3.1, "plank", "corrugated", [(0.5, 1.4, 0.8, 1.6), (2.2, 3.1, 0.0, 1.9)], 1, 0.0, h + 0.12, over=0.4)
    b.rail_guard([(-2.3, -2.4, h + 0.12), (0.4, -2.4, h + 0.12)], 0.9, RUSTED)
    b.ladder((1.4, -3.0, 0), (1.4, -2.35, h + 0.3), 0.6, GREYWOOD)
    b.lamp(-0.9, -1.9, h + 2.3, drop=0.2)
    b.beam("timber", (-0.9, -1.0, h + 2.3), (-0.9, -2.0, h + 2.3), 0.06, 0.06, GREYWOOD)
    stack(b, 1.3, 1.0, h + 2.4, h + 3.9, 0.1, RUSTED)
    for x in (-1.5, -0.8):
        two(b, "hide", [(x - 0.28, -2.44, h - 0.05), (x + 0.28, -2.44, h - 0.05), (x + 0.34, -2.46, h - 0.75), (x, -2.46, h - 1.0), (x - 0.34, -2.46, h - 0.7)][::-1], b.tone((0.6, 0.45, 0.3), 0.2))
    for x, y in ((0.4, -1.9), (0.9, -1.3)):
        b.tube("timber", [(x - 0.4, y, 0.2), (x + 0.1, y, 0.24), (x + 0.5, y, 0.2)], [0.2, 0.22, 0.08], 8, OAK)
    hanging(b, 0, -2.45, h, 7, 0.6, 3.6)
    return b


def wt_still():
    """A moonshiner's still: copper pot over a fire, its coil into a barrel, jars on a plank."""
    b = Build("wt_still", 804)
    for i in range(8):
        a = math.tau * i / 8
        chunk(b, "rock", (-0.7 + math.cos(a) * 0.62, 0.2 + math.sin(a) * 0.62, 0.18), 0.26, MOSSTONE)
    b.cyl("molten", -0.7, 0.2, 0.0, 0.3, 0.42, 0.2, 9)
    b.light("amber", -0.7, -0.6, 0.6, 7)
    b.tube("metal", [(-0.7, 0.2, 0.42), (-0.7, 0.2, 0.55), (-0.7, 0.2, 1.1), (-0.7, 0.2, 1.4), (-0.7, 0.2, 1.75)], [0.5, 0.66, 0.68, 0.45, 0.16], 14, COPPER)
    b.tube("metal", [(-0.7, 0.2, 1.75), (-0.65, 0.2, 2.1), (-0.2, 0.2, 2.15), (0.9, 0.2, 1.4)], [0.16, 0.12, 0.09, 0.06], 9, COPPER)
    b.cyl("plank", 1.05, 0.2, 0, 1.15, 0.5, 0.46, 12, OAK, cap=False)
    b.cyl("water", 1.05, 0.2, 1.0, 1.02, 0.45, sides=12)
    for z in (0.2, 0.9):
        b.cyl("metal", 1.05, 0.2, z, z + 0.07, 0.52, sides=12, tint=RUSTED)
    b.tube("metal", [(1.05 + 0.3 * math.cos(k * 0.8), 0.2 + 0.3 * math.sin(k * 0.8), 1.32 - k * 0.022) for k in range(16)], 0.035, 5, COPPER)
    for x in (-0.2, 1.4):
        b.beam("timber", (x, -1.1, 0), (x, -1.1, 0.55), 0.2, 0.2, GREYWOOD)
    b.box("plank", (-0.5, -1.3, 0.55), (1.7, -0.9, 0.62), GREYWOOD)
    for i in range(6):
        b.cyl("aether" if i % 3 == 1 else "metal", -0.3 + i * 0.34, -1.1, 0.62, 0.86, 0.075, 0.06, 7, (0.7, 0.75, 0.7))
    crates(b, ((-1.9, -0.6, 0.65, 0),))
    lo, hi = ((-2.0, -0.7, 2.75), (1.9, -0.7, 2.75)), ((-2.0, 1.5, 2.25), (1.9, 1.5, 2.25))
    b.slope("plank", lo, hi, 0.05, tint=(0.8, 0.66, 0.56))
    for x in (-1.9, 1.8):
        for y, z in ((-0.6, 2.7), (1.4, 2.25)):
            b.tube("timber", [(x, y, -0.5), (x, y, z)], 0.08, 6, GREYWOOD)
    return b


def wt_eelrack():
    """Racks of eels and herbs drying over a smudge fire, a skiff drawn up beside."""
    b = Build("wt_eelrack", 805)
    for x in (-1.7, 1.0):
        for s in (-1, 1):
            b.tube("timber", [(x, s * 0.7 + 0.8, -0.4), (x, -s * 0.08 + 0.8, 2.2)], 0.07, 6, GREYWOOD)
    for z, y in ((2.05, 0.8), (1.3, 0.52), (1.3, 1.08)):
        b.beam("timber", (-1.9, y, z), (1.2, y, z), 0.06, 0.06, GREYWOOD)
    for i in range(15):
        x, (z, y) = -1.65 + i * 0.18, ((2.02, 0.78), (1.28, 0.5))[i % 2]
        ln = b.rnd.uniform(0.45, 0.7)
        b.tube("hide", [(x, y, z), (x + 0.02, y - 0.03, z - ln * 0.5), (x - 0.02, y, z - ln)], [0.035, 0.05, 0.012], 5, b.tone((0.35, 0.3, 0.24), 0.25))
    with b.at(-0.35, 0.8):
        embers(b, 0, 0, 0.3, 5)
    with b.at(0.2, -1.4, 0.04, 9):
        skiff(b, 3.9, 1.15, (0.52, 0.5, 0.42))
        b.beam("timber", (-1.4, 0.2, 0.45), (1.6, -0.35, 0.6), 0.05, 0.05, OAK)
    lantern = (2.0, 0.6)
    with b.at(*lantern):
        lantern_post(b, 2.4, 0.1, "glass", GREYWOOD, 0.5)
    return b


# ---------------------------------------------------------------- Jungle: the temple

def wt_ziggurat():
    """Stepped temple swallowed by the jungle: five terraces, one steep stair, a carved mouth for a door at its top with a light inside."""
    b = Build("wt_ziggurat", 811)
    st = MOSSTONE
    cy, half, z = 9.6, 14.5, -0.6
    levels = ((14.5, 9.4, 2.6), (12.2, 7.9, 5.4), (9.9, 6.4, 8.2), (7.6, 4.9, 11.0), (5.4, 3.5, 13.4))
    for k, (hx, hy, top) in enumerate(levels):
        c = b.tone(st, 0.06)
        b.box("cutstone", (-hx, cy - hy, z), (hx, cy + hy, top - 0.5), c, skip="zZ")
        b.box("cutstone", (-hx - 0.25, cy - hy - 0.25, top - 0.5), (hx + 0.25, cy + hy + 0.25, top), mul(c, 1.08))
        for s in (-1, 1):                        # recessed panels either side of the stair
            n = 5 - k if k < 4 else 1
            for i in range(n):
                x = s * (3.4 + (hx - 4.0) * (i + 0.5) / n)
                w = min(0.8, (hx - 4.0) / n * 0.36)
                if w > 0.25:
                    b.box("cutstone", (x - w, cy - hy - 0.04, max(z, 0) + 0.35), (x + w, cy - hy + 0.2, top - 0.85), mul(st, 0.42), skip="Y")
                    b.ring("cutstone", (x, cy - hy - 0.08, (max(z, 0) + top - 0.5) / 2), (0, 1, 0), w * 0.75, 0.12, 8, st)
        for _ in range(12 - k):                  # growth along the ledges
            x = b.rnd.uniform(-hx, hx)
            if abs(x) > 3.2:
                tuft(b, x, cy - hy + b.rnd.uniform(0.0, 0.8), top, 7, b.rnd.uniform(0.5, 1.1), (0.22, 0.42, 0.14))
                hanging(b, x, cy - hy - 0.3, top - 0.1, 6, b.rnd.uniform(0.9, 2.0), 1.3)
        z = top
    # Stair with flanking ramps, broken here and there.
    n, z1 = 38, 13.4
    ya, yb = -1.4, cy - levels[-1][1] + 0.2
    for i in range(n):
        zt, y = z1 * (i + 1) / n, ya + (yb - ya) * i / n
        b.box("cutstone", (-2.1 + (0.35 if i in (9, 10, 23) else 0), y, zt - 0.5), (2.1 - (0.5 if i in (15, 16) else 0), y + (yb - ya) / n + 0.25, zt), b.tone(st, 0.1), skip="zY")
    for s in (-1, 1):
        x0, x1 = sorted((s * 2.1, s * 2.9))
        q = [(ya - 0.6, -0.6), (yb, -0.6), (yb, z1 + 0.5), (ya - 0.6, 0.7)]
        with frame(b, Matrix.Translation((0, 0, 0))):
            for x, sd in ((x0, -1), (x1, 1)):
                f = [(x, y, zz) for y, zz in q]
                b.face("cutstone", f if sd > 0 else f[::-1], mul(st, 0.85))
            b.face("cutstone", [(x0, ya - 0.6, 0.7), (x1, ya - 0.6, 0.7), (x1, yb, z1 + 0.5), (x0, yb, z1 + 0.5)], st)
            b.face("cutstone", [(x0, ya - 0.6, -0.6), (x1, ya - 0.6, -0.6), (x1, ya - 0.6, 0.7), (x0, ya - 0.6, 0.7)], st)
        # Serpent heads at the foot.
        with b.at(s * 2.5, ya - 1.0, 0.0):
            b.box("cutstone", (-0.6, -1.0, -0.5), (0.6, 0.6, 0.55), st)
            b.box("cutstone", (-0.55, -1.15, 0.85), (0.55, 0.6, 1.5), st)
            b.box("cutstone", (-0.42, -0.9, 0.55), (0.42, 0.4, 0.85), mul(st, 0.3))
            for q in (-0.35, 0.35):
                b.box("cutstone", (q - 0.07, -1.1, 0.55), (q + 0.07, -0.98, 0.9), mul(st, 1.2))
                b.cyl("aether", q * 1.45, -0.5, 1.15, 1.35, 0.12, sides=7)
    # The house on top: a mouth of a door, a tall pierced comb behind.
    y0 = cy - 2.6
    with b.at(-4.2, y0, 13.4):
        o = (3.0, 5.4, 0.0, 3.0)
        painted(b, "cutstone", 8.4, 0, 4.2, [o], st)
        b.face("plate", [(3.0, 1.2, 0), (5.4, 1.2, 0), (5.4, 1.2, 3.0), (3.0, 1.2, 3.0)], DARK)
        b.ring("aether", (4.2, 1.1, 1.6), (0, 1, 0), 0.85, 0.12, 20)
        b.box("aether", (4.05, 1.08, 1.45), (4.35, 1.15, 1.75), skip="Y")
        for i in range(6):                       # teeth over the door
            x = 3.1 + i * 0.4
            b.face("cutstone", [(x, -0.12, 3.05), (x + 0.36, -0.12, 3.05), (x + 0.18, -0.16, 2.5)][::-1], mul(st, 1.25))
        for x in (1.8, 6.6):
            b.box("cutstone", (x - 0.65, -0.3, 2.3), (x + 0.65, 0, 3.3), st)
            b.cyl("aether", x, -0.32, 2.65, 2.95, 0.22, sides=8)
        b.box("cutstone", (2.6, -0.35, 3.05), (5.8, 0, 3.75), st)
    b.box("cutstone", (-4.2, y0 + 1.25, 13.4), (4.2, cy + 2.2, 17.6), mul(st, 0.9), skip="z")
    b.box("cutstone", (-4.6, y0 - 0.35, 17.6), (4.6, cy + 2.5, 18.2), st)
    for r, (hw, n) in enumerate(((3.6, 7), (2.9, 5), (2.0, 3))):
        zz = 18.2 + r * 1.35
        for i in range(n):
            x = (i / (n - 1) - 0.5) * 2 * hw
            b.box("cutstone", (x - 0.28, cy + 0.2, zz), (x + 0.28, cy + 1.0, zz + 1.0), st)
        b.box("cutstone", (-hw - 0.4, cy + 0.1, zz + 1.0), (hw + 0.4, cy + 1.1, zz + 1.35), st)
    b.light("aether", 0, y0 - 1.0, 15.0, 15)
    for s in (-1, 1):                            # braziers beside the stair on the first ledge
        bowl(b, "cutstone", s * 4.4, cy - 8.7, [(0.35, 2.6), (0.3, 3.1), (0.75, 3.6), (0.6, 3.6), (0.5, 3.45)], 10, st)
        b.cyl("aether", s * 4.4, cy - 8.7, 3.4, 3.52, 0.58, sides=10)
        b.light("aether", s * 4.4, cy - 9.3, 4.0, 9)
    for x, y, s in ((-8.0, -1.0, 0.9), (6.8, -1.6, 0.7), (10.5, -0.6, 1.0), (-11.8, -0.4, 0.6)):     # fallen blocks
        with b.at(x, y, 0.1, b.rnd.uniform(0, 90), b.rnd.uniform(-16, 16)):
            b.box("cutstone", (-s, -s * 0.7, -0.3), (s, s * 0.7, s * 0.9), st)
        tuft(b, x + s, y - 0.4, 0, 7, 0.9, (0.22, 0.42, 0.14))
    return b


def wt_totem():
    """Way-pillar of three stacked faces, the middle one's eyes lit."""
    b = Build("wt_totem", 812)
    st = CARVED
    b.box("stucco", (-0.62, -0.62, -0.4), (0.62, 0.62, 0.3), st)
    for k, (w, z, h) in enumerate(((0.5, 0.3, 0.95), (0.46, 1.3, 0.95), (0.4, 2.3, 0.85))):
        b.box("stucco", (-w, -w, z), (w, w, z + h), b.tone(st, 0.08))
        b.box("stucco", (-w - 0.07, -w - 0.09, z + h * 0.72), (w + 0.07, -w + 0.02, z + h * 0.86), st)
        b.box("stucco", (-0.09, -w - 0.16, z + h * 0.36), (0.09, -w, z + h * 0.74), st)
        b.box("stucco", (-w * 0.6, -w - 0.03, z + h * 0.1), (w * 0.6, -w + 0.02, z + h * 0.26), mul(st, 0.3), skip="Y")
        for s in (-1, 1):
            b.box("aether" if k == 1 else "stucco", (s * w * 0.5 - 0.1, -w - 0.03, z + h * 0.5), (s * w * 0.5 + 0.1, -w + 0.02, z + h * 0.66), WHITE if k == 1 else mul(st, 0.3), skip="Y")
            b.box("stucco", (s * w - 0.02 if s > 0 else -w - 0.1, -0.16, z + h * 0.25), (w + 0.1 if s > 0 else -w + 0.02, 0.16, z + h * 0.7), st)
    b.box("stucco", (-0.52, -0.52, 3.15), (0.52, 0.52, 3.35), st)
    b.light("aether", 0, -0.9, 1.9, 5)
    hanging(b, 0, -0.55, 3.2, 5, 0.9, 0.9)
    for x, y in ((0.7, -0.5), (-0.7, 0.3), (0.2, 0.75)):
        tuft(b, x, y, 0, 6, 0.55, (0.22, 0.42, 0.14))
    return b


def wt_head():
    """Colossal head, sunk to the lip and tilted, ferns growing on its crown."""
    b = Build("wt_head", 813)
    st = CARVED
    with frame(b, Matrix.Translation((0, 0.4, 0.9)) @ Matrix.Rotation(math.radians(13), 4, "Y") @ Matrix.Rotation(math.radians(-10), 4, "X")):
        b.tube("stucco", [(0, 0, -1.4), (0, 0, -0.4), (0, 0, 0.7), (0, 0, 1.4), (0, 0, 1.9)], [1.35, 1.55, 1.6, 1.4, 0.9], 12, st)
        b.tube("stucco", [(0, 0, 0.95), (0, 0, 1.35)], 1.68, 12, mul(st, 0.85))
        b.beam("stucco", (0, -1.5, 0.75), (0, -1.86, -0.1), 0.42, 0.4, st)
        b.box("stucco", (-0.55, -1.75, -0.62), (0.55, -1.3, -0.45), st)
        b.box("stucco", (-0.5, -1.68, -0.47), (0.5, -1.3, -0.38), mul(st, 0.25))
        b.box("stucco", (-0.5, -1.72, -0.38), (0.5, -1.3, -0.22), st)
        for s in (-1, 1):
            b.beam("stucco", (s * 0.2, -1.62, 0.8), (s * 1.05, -1.25, 0.72), 0.2, 0.2, st)
            with b.at(s * 0.62, -1.42, 0.42, s * 22):
                b.box("stucco", (-0.28, -0.1, -0.14), (0.28, 0.1, 0.14), mul(st, 0.28))
            b.cyl("stucco", s * 1.62, 0, -0.35, 0.5, 0.26, sides=8, tint=st)
        for _ in range(9):
            a, r = b.rnd.uniform(0, math.tau), b.rnd.uniform(0.2, 1.0)
            tuft(b, math.cos(a) * r, math.sin(a) * r, 1.75 - r * 0.35, 6, 0.6, (0.22, 0.42, 0.14))
        hanging(b, 0.7, -1.62, 1.3, 7, 1.3, 1.1)
    for i in range(8):
        a = math.tau * i / 8
        tuft(b, math.cos(a) * 2.0, 0.4 + math.sin(a) * 1.8, 0, 6, 0.7, (0.22, 0.42, 0.14))
    return b


def wt_camp():
    """The expedition that did not come back: a sagging tent, a field desk, specimen cases and a wind-up lamp still going."""
    b = Build("wt_camp", 814)
    w, d, h = 1.5, 1.6, 2.1
    with b.at(-0.5, 0.9, 0, 8):
        for s in (-1, 1):
            rows = [[(s * w * (1 - k), y, 0.02 + h * k - 0.22 * math.sin(math.pi * k)) for k in (0, 0.33, 0.66, 1.0)] for y in (-d, 0, d)]
            for r0, r1 in zip(rows, rows[1:]):
                for k in range(3):
                    q = [r0[k], r1[k], r1[k + 1], r0[k + 1]]
                    two(b, "sack", q if s > 0 else q[::-1], b.tone((0.62, 0.66, 0.46), 0.08), (0, 0, 1))
        two(b, "sack", [(w, d, 0), (-w, d, 0), (0, d, h)], (0.5, 0.54, 0.38), (0, 0, 1))
        for y in (-d, d):
            b.beam("timber", (0, y, -0.2), (0, y, h + 0.1), 0.07)
        b.box("hide", (0.2, -1.2, 0), (0.95, 1.1, 0.3), (0.42, 0.34, 0.24))
        hanging(b, 0.6, -0.3, 1.35, 5, 0.8, 0.6)
    b.box("plank", (1.3, -1.4, 0.74), (2.6, -0.7, 0.8), OAK)
    for x in (1.4, 2.5):
        b.beam("timber", (x, -1.35, 0), (x, -0.75, 0.74), 0.05, 0.05, OAK)
        b.beam("timber", (x, -0.75, 0), (x, -1.35, 0.74), 0.05, 0.05, OAK)
    b.box("linen", (1.5, -1.3, 0.8), (2.2, -0.85, 0.815), (0.95, 0.88, 0.7))
    b.cyl("metal", 2.4, -0.95, 0.8, 0.9, 0.12, sides=10, tint=BRASS)
    b.cyl("aether", 2.4, -0.95, 0.9, 1.15, 0.08, sides=8)
    b.light("aether", 2.4, -1.1, 1.2, 7)
    crates(b, ((1.9, 0.6, 0.75, 0), (1.95, 0.62, 0.55, 0.75), (-2.3, -0.9, 0.6, 0)))
    for x in (-1.6, -0.9):
        b.box("hide", (x - 0.3, -1.75, 0), (x + 0.3, -1.35, 0.42), b.tone((0.4, 0.26, 0.16), 0.15))
        b.box("metal", (x - 0.05, -1.78, 0.2), (x + 0.05, -1.74, 0.32), BRASS)
    return b


def wt_altar():
    """Offering stone under a leaning monolith, a channel cut in it still running with aether."""
    b = Build("wt_altar", 815)
    st = MOSSTONE
    b.box("cutstone", (-2.0, -1.4, -0.4), (2.0, 1.6, 0.25), st, skip="z")
    b.box("cutstone", (-1.2, -0.7, 0.25), (1.2, 0.4, 0.95), st)
    b.box("cutstone", (-1.35, -0.85, 0.95), (1.35, 0.55, 1.15), mul(st, 1.05))
    b.box("aether", (-0.9, -0.2, 1.13), (0.9, -0.08, 1.17), skip="z")
    b.ring("aether", (0, -0.14, 1.15), (0, 0, 1), 0.4, 0.09, 14)
    b.box("aether", (-0.05, -0.87, 0.25), (0.05, -0.68, 1.16), skip="Y")
    b.light("aether", 0, -0.8, 1.7, 8)
    with frame(b, Matrix.Translation((0.1, 1.2, 0)) @ Matrix.Rotation(math.radians(-7), 4, "X") @ Matrix.Rotation(math.radians(5), 4, "Y")):
        plate(b, "stucco", [(-0.95, 0), (0.95, 0), (0.85, 2.9), (0.4, 3.35), (-0.5, 3.2), (-0.85, 2.7)], -0.26, 0.26, CARVED)
        b.ring("cutstone", (0, -0.28, 2.2), (0, 1, 0), 0.52, 0.14, 10, mul(st, 0.4))
        for k in range(3):
            b.box("cutstone", (-0.5, -0.29, 0.75 + k * 0.32), (0.5, -0.2, 0.86 + k * 0.32), mul(st, 0.4), skip="Y")
        hanging(b, -0.2, -0.32, 3.1, 6, 1.4, 1.2)
    for x, y in ((-1.9, -1.4), (1.9, -1.2), (-1.7, 1.4), (1.8, 1.5)):
        tuft(b, x, y, 0.1, 7, 0.7, (0.22, 0.42, 0.14))
    return b


TARGETS = {f.__name__: f for f in (wt_steamer, wt_lantern, wt_stilthut, wt_still, wt_eelrack, wt_ziggurat, wt_totem, wt_head, wt_camp, wt_altar)}
LARGE = ("wt_steamer", "wt_ziggurat")

if __name__ == "__main__":
    export(TARGETS, lambda n: "buildings" if n in LARGE else "town")
