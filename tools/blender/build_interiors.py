"""Closed Figment maps' own pieces (Dungeon and Deep families): what stands at the back of the boss's room (iv_*),
a scene for each room's wall (in_*) and what runs along the floor or beside the way to the Vault (is_*, in_*post).

Run headless:  blender -b --factory-startup --python tools/blender/build_interiors.py -- [name ...]
Writes doodads/buildings/iv_*.glb, town/in_*.glb and props/is_*.glb. Fronts face -Y; scenes stand with their back
to a wall at y 0..2.4. Floor pieces run along X and lie flat. InteriorBuilder.gd and JourneyBuilder.gd place them.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from journey_kit import *  # noqa: E402,F403

BLACKIRON = (0.30, 0.29, 0.30)
STONE = (0.72, 0.70, 0.66)
MOSSTONE = (0.58, 0.66, 0.56)
PAPER = (0.93, 0.87, 0.72)
WALNUT = (0.62, 0.46, 0.34)
CRYSTAL_ROCK = (0.72, 0.70, 0.78)


def bars(b, x0, x1, y, z0, z1, gap=0.17, skip=(), tint=BLACKIRON):
    """A barred front along X, with rails; skip: index range left out."""
    n = round((x1 - x0) / gap)
    for i in range(n + 1):
        if i not in skip:
            x = x0 + (x1 - x0) * i / n
            b.box("metal", (x - 0.022, y - 0.022, z0), (x + 0.022, y + 0.022, z1), tint, skip="zZ")
    for z in (z0 + 0.05, (z0 + z1) / 2, z1 - 0.05):
        b.box("metal", (x0, y - 0.035, z - 0.04), (x1, y + 0.035, z + 0.04), tint) if not skip else None
    b.box("metal", (x0, y - 0.05, z1 - 0.1), (x1, y + 0.05, z1), tint)


def chain(b, a, c, sag=0.3, r=0.035):
    a, c = Vector(a), Vector(c)
    n = max(3, round((c - a).length / 0.22))
    pts = [a.lerp(c, i / n) - UP * sag * 4 * (i / n) * (1 - i / n) for i in range(n + 1)]
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        d = (q - p).normalized()
        s = d.orthogonal().normalized() if i % 2 else d.cross(d.orthogonal()).normalized()
        b.beam("metal", p - d * 0.03 + s * r, q + d * 0.03 + s * r, 0.02, 0.02, RUSTED)
        b.beam("metal", p - d * 0.03 - s * r, q + d * 0.03 - s * r, 0.02, 0.02, RUSTED)


def crystal(b, p, d, ln, r, mat="aether", tint=WHITE):
    """Six-sided crystal from p along d."""
    p, d = Vector(p), Vector(d).normalized()
    b.tube(mat, [p, p + d * ln * 0.12, p + d * ln * 0.72, p + d * ln], [r * 0.7, r, r * 0.82, 0.01], 6, tint, cap=False)


def books(b, x0, x1, y, z, h=0.3, depth=0.2):
    x = x0
    cols = ((0.42, 0.12, 0.10), (0.14, 0.22, 0.32), (0.18, 0.28, 0.18), (0.40, 0.30, 0.16), (0.28, 0.16, 0.30))
    while x < x1 - 0.05:
        w = b.rnd.uniform(0.07, 0.15)
        if b.rnd.random() > 0.12:
            b.box("linen", (x, y, z), (min(x + w, x1), y + depth, z + h * b.rnd.uniform(0.72, 1.0)), mul(b.rnd.choice(cols), 0.55), skip="Yz")
        x += w + 0.006


def bookcase(b, x0, x1, y0, y1, h, shelves=6, tint=WALNUT):
    b.box("timber", (x0, y1 - 0.05, 0), (x1, y1, h), mul(tint, 0.6))
    for x in (x0, x1 - 0.07):
        b.box("timber", (x, y0, 0), (x + 0.07, y1, h), tint)
    b.box("timber", (x0 - 0.06, y0 - 0.08, h), (x1 + 0.06, y1, h + 0.14), tint)
    b.box("timber", (x0, y0, 0), (x1, y1, 0.14), tint)
    for i in range(shelves):
        z = 0.14 + (h - 0.14) * i / shelves
        b.box("timber", (x0 + 0.07, y0, z - 0.03), (x1 - 0.07, y1, z + 0.01), tint)
        books(b, x0 + 0.1, x1 - 0.1, y0 + 0.05, z + 0.01, (h - 0.14) / shelves * 0.78, y1 - y0 - 0.14)



def stool(b, x, y, h=0.5, tint=OAK):
    b.cyl("timber", x, y, h - 0.05, h, 0.19, sides=9, tint=tint)
    for i in range(3):
        a = math.tau * i / 3
        b.beam("timber", (x + math.cos(a) * 0.17, y + math.sin(a) * 0.17, 0), (x + math.cos(a) * 0.1, y + math.sin(a) * 0.1, h - 0.05), 0.04, 0.04, tint)


def desk(b, x0, x1, y0, y1, h=0.78, tint=WALNUT):
    b.box("timber", (x0, y0, h - 0.06), (x1, y1, h), tint)
    for x in (x0 + 0.05, x1 - 0.5):
        b.box("timber", (x, y0 + 0.06, 0), (x + 0.45, y1 - 0.06, h - 0.06), mul(tint, 0.8))
        for k in range(3):
            b.box("metal", (x + 0.18, y0 + 0.03, 0.14 + k * 0.22), (x + 0.27, y0 + 0.06, 0.18 + k * 0.22), BRASS)


# ---------------------------------------------------------------- Cellblock

def iv_vaultdoor():
    """The Deep Cell: two tiers of cells and, between them, a round vault door hanging open on whatever was kept behind it."""
    b = Build("iv_vaultdoor", 1001)
    w, d, h = 8.6, 2.8, 6.0
    st = STONE
    b.box("cutstone", (-w, d - 0.3, -0.3), (w, d, h), mul(st, 0.6))
    # Iron wall with the round opening.
    r, cz, seg = 2.05, 2.55, 24
    c = lambda i, k: (math.cos(math.tau * i / seg) * k, 0.4, cz + math.sin(math.tau * i / seg) * k)
    out = 3.3
    for i in range(seg):
        a0, a1 = math.tau * i / seg, math.tau * (i + 1) / seg
        sq = lambda a: (max(-out, min(out, math.cos(a) * out * 1.42)), 0.4, max(-0.2, min(h, cz + math.sin(a) * out * 1.42)))
        b.face("rustplate", [sq(a0), sq(a1), c(i + 1, r), c(i, r)][::-1], b.tone((0.85, 0.78, 0.72), 0.12), None, False)
        p, q = c(i, r), c(i + 1, r)
        b.face("metal", [p, q, (q[0], 1.5, q[2]), (p[0], 1.5, p[2])][::-1], mul(IRON, 0.8), None, True)
    b.ring("metal", (0, 0.36, cz), (0, 1, 0), r + 0.12, 0.34, 32, BLACKIRON)
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        b.tube("metal", [(math.cos(a) * (r + 0.55), 0.42, cz + math.sin(a) * (r + 0.55)), (math.cos(a) * (r + 0.55), 0.24, cz + math.sin(a) * (r + 0.55))], 0.13, 8, BRASS)
    b.face("plate", [(-r, 1.5, 0.2), (r, 1.5, 0.2), (r, 1.5, 4.8), (-r, 1.5, 4.8)], DARK)
    for i in range(4):                           # claw marks burning through the back
        x = -0.8 + i * 0.5
        b.beam("aether", (x, 1.47, 4.0 - 0.2 * (i % 2)), (x - 0.5, 1.47, 1.2 + 0.25 * i), 0.09, 0.04)
    b.light("aetherflood", 0, -0.8, 2.6, 10)
    for x in (-5.5, 5.5):
        b.light("flood", x, -3.2, 4.4, 11)
    # The door itself, torn off and thrown against the gallery.
    with frame(b, Matrix.Translation((-5.9, -0.95, 1.98)) @ Matrix.Rotation(math.radians(-17), 4, "X")):
        o = Vector((0, 0, 0))
        b.tube("metal", [o + Vector((0, 0.32, 0)), o + Vector((0, 0.12, 0)), o - Vector((0, 0.2, 0))], [r * 0.92, r + 0.02, r + 0.02], 28, BLACKIRON)
        b.tube("rustplate", [o - Vector((0, 0.18, 0)), o - Vector((0, 0.3, 0))], [r * 0.86, r * 0.8], 28, (0.8, 0.72, 0.66))
        b.ring("metal", o - Vector((0, 0.42, 0)), (0, 1, 0), 0.75, 0.09, 20, BRASS)
        for i in range(3):
            a = math.tau * i / 3 + 0.3
            v = Vector((math.cos(a), 0, math.sin(a)))
            b.beam("metal", o - Vector((0, 0.42, 0)) - v * 0.75, o - Vector((0, 0.42, 0)) + v * 0.75, 0.07, 0.07, BRASS)
        for i in range(8):                       # bolts
            a = math.tau * i / 8
            v = Vector((math.cos(a), 0, math.sin(a)))
            b.tube("metal", [o + v * (r * 0.45) - Vector((0, 0.32, 0)), o + v * (r + (0.22 if i % 3 else 0.02)) - Vector((0, 0.32, 0))], 0.09, 7, STEEL)
        b.box("metal", (r - 0.1, -0.25, -0.8), (r + 0.35, 0.15, 0.8), BLACKIRON)
    # Cells on both sides, two tiers with a gallery.
    for s in (-1, 1):
        for lvl in range(2):
            z = 0.0 if not lvl else 3.0
            for i in range(2):
                x0, x1 = sorted((s * (3.5 + i * 2.55), s * (3.5 + (i + 1) * 2.55)))
                b.box("cutstone", (x1 - 0.14 if s > 0 else x0, 0.5, z), (x1 if s > 0 else x0 + 0.14, d - 0.3, z + 2.8), st)
                torn = (s, lvl, i) in ((1, 0, 0), (-1, 1, 1))
                bars(b, x0 + 0.1, x1 - 0.1, 0.55, z + 0.05, z + 2.65, 0.19, range(4, 9) if torn else ())
                b.box("plank", (x0 + 0.3, 1.7, z + 0.45), (x1 - 0.3, 2.4, z + 0.55), GREYWOOD)
                if torn:
                    b.tube("metal", [(x0 + 0.9, 0.55, z + 0.1), (x0 + 0.7, 0.1, z + 1.2), (x0 + 0.9, 0.5, z + 2.6)], 0.025, 5, BLACKIRON)
            b.box("cutstone", tuple(sorted((s * 3.4, s * w))[:1]) + (0.35, z + 2.75), tuple(sorted((s * 3.4, s * w))[1:]) + (d, z + 3.0), st)
        xs = sorted((s * 3.4, s * w))
        b.box("rustplate", (xs[0], -0.55, 2.9), (xs[1], 0.45, 3.0), (0.8, 0.72, 0.66))
        b.rail_guard([(xs[0] + 0.05, -0.5, 3.0), (xs[1] - 0.05, -0.5, 3.0)], 0.95, BLACKIRON)
        for x in (xs[0] + 0.3, xs[1] - 0.3):
            b.beam("metal", (x, 0.4, 2.1), (x, -0.45, 2.9), 0.08, 0.08, BLACKIRON)
        b.ladder((s * 8.1, -0.6, 0), (s * 8.1, -0.6, 3.9), 0.5)
        b.lamp(s * 6.0, -0.25, 2.88, drop=0.15)
        chain(b, (s * 2.4, 0.2, 5.6), (s * 1.3, -0.4, 0.15), 0.35)
    b.box("cutstone", (-w, 0.2, h - 0.25), (w, d, h + 0.2), st)
    return b


def in_cells():
    """Three cells: one kept, one slept in, one broken out of."""
    b = Build("in_cells", 1002)
    b.box("cutstone", (-3.1, 2.1, 0), (3.1, 2.3, 2.9), mul(STONE, 0.6))
    b.box("cutstone", (-3.1, 0.0, 2.6), (3.1, 2.3, 2.9), STONE)
    for x in (-3.1, -1.09, 0.93, 2.9):
        b.box("cutstone", (x, 0.0, 0), (x + 0.2, 2.2, 2.7), STONE)
    for i, x in enumerate((-2.88, -0.87, 1.15)):
        bars(b, x, x + 1.75, 0.1, 0.02, 2.55, 0.16, range(3, 8) if i == 2 else ())
        b.box("plank", (x + 0.1, 1.35, 0.42), (x + 1.65, 2.05, 0.5), GREYWOOD)
        b.box("sack", (x + 0.15, 1.4, 0.5), (x + 1.2, 2.0, 0.58), (0.7, 0.66, 0.6))
        b.cyl("metal", x + 0.3, 0.6, 0, 0.28, 0.12, 0.15, 9, RUSTED, cap=False)
    for k, (x, y) in enumerate(((1.9, -0.6), (2.3, -0.85))):
        b.beam("metal", (x, y, 0.03), (x + 1.2, y - 0.3 + k * 0.5, 0.05), 0.045, 0.045, BLACKIRON)
    chain(b, (0.0, 2.05, 1.9), (0.5, 1.0, 0.55), 0.25)
    b.bracket_lamp(-0.98, 0.0, 2.45, 0.4)
    return b


def in_guardpost():
    """Warders' post: ledger desk, keys on their board, a rack of truncheons and carbines, a stove."""
    b = Build("in_guardpost", 1003)
    desk(b, -1.2, 0.7, 0.2, 1.1)
    b.box("linen", (-0.7, 0.35, 0.78), (0.05, 0.85, 0.83), PAPER)
    b.lamp(0.45, 0.65, 1.32, drop=0.02, size=0.13)
    b.box("metal", (0.33, 0.55, 0.78), (0.57, 0.75, 0.82), BRASS)
    stool(b, -0.3, 1.5)
    b.box("plank", (-1.3, 2.12, 1.3), (0.5, 2.2, 2.3), WALNUT)
    for i in range(15):
        x, z = -1.15 + (i % 5) * 0.36, 2.12 - (i // 5) * 0.3
        b.box("metal", (x - 0.015, 2.06, z), (x + 0.015, 2.12, z + 0.03), IRON)
        if i not in (4, 7, 11):
            b.ring("metal", (x, 2.07, z - 0.05), (0, 1, 0), 0.035, 0.012, 7, BRASS)
            b.box("metal", (x - 0.01, 2.06, z - 0.2), (x + 0.01, 2.08, z - 0.08), BRASS)
    b.box("timber", (-3.0, 1.7, 0), (-1.7, 2.2, 0.35), WALNUT)
    b.box("timber", (-3.0, 2.05, 0.35), (-1.7, 2.2, 1.8), WALNUT)
    b.box("timber", (-3.0, 1.88, 1.25), (-1.7, 2.1, 1.33), WALNUT)
    for i in range(5):
        x = -2.85 + i * 0.25
        b.beam("timber", (x, 1.85, 0.35), (x, 1.93, 0.85), 0.05, 0.09, OAK)
        b.beam("metal", (x, 1.93, 0.85), (x, 2.0, 1.65), 0.035, 0.035, STEEL)
    b.cyl("metal", 2.1, 1.4, 0.18, 1.15, 0.42, sides=12, tint=BLACKIRON)
    b.cyl("metal", 2.1, 1.4, 1.15, 1.22, 0.48, sides=12, tint=IRON)
    b.tube("metal", [(2.1, 1.4, 1.2), (2.1, 1.4, 2.3), (2.1, 2.2, 2.6)], 0.09, 8, RUSTED)
    b.box("molten", (1.92, 0.96, 0.4), (2.28, 1.0, 0.62), skip="Y")
    b.light("amber", 2.1, 0.7, 0.8, 5)
    b.box("metal", (2.75, 1.5, 0), (3.1, 2.15, 1.9), (0.36, 0.42, 0.40))
    stool(b, 1.2, 0.7, 0.45)
    return b


def in_surgery():
    """The room nobody talks about: a strapped table under a lamp arm, aether on a drip, instruments, a drain."""
    b = Build("in_surgery", 1004)
    with frame(b, Matrix.Translation((0, 0.9, 0.95)) @ Matrix.Rotation(math.radians(-9), 4, "Y")):
        b.box("metal", (-1.05, -0.38, -0.06), (1.05, 0.38, 0.0), STEEL)
        b.box("hide", (-1.0, -0.33, 0.0), (1.0, 0.33, 0.08), (0.42, 0.26, 0.2))
        for x in (-0.7, 0.0, 0.65):
            b.box("hide", (x - 0.04, -0.4, 0.08), (x + 0.04, 0.4, 0.11), (0.2, 0.12, 0.08))
            b.box("metal", (x - 0.06, -0.42, 0.02), (x + 0.06, -0.36, 0.13), BRASS)
    b.cyl("metal", 0, 0.9, 0, 0.12, 0.45, 0.3, 12, IRON)
    b.cyl("metal", 0, 0.9, 0.1, 0.9, 0.11, sides=9, tint=IRON)
    b.tube("metal", [(1.7, 2.0, 0), (1.7, 2.0, 2.4), (0.9, 1.4, 2.7), (0.1, 0.9, 2.45)], 0.04, 7, BRASS)
    b.cyl("metal", 0.1, 0.9, 2.25, 2.5, 0.42, 0.12, 14, BRASS, cap=False)
    b.cyl("glass", 0.1, 0.9, 2.28, 2.36, 0.2, sides=10)
    b.light("amber", 0.1, 0.8, 2.0, 7)
    b.cyl("metal", -1.7, 1.2, 0, 2.0, 0.03, sides=6, tint=STEEL)
    for a in range(3):
        q = math.tau * a / 3
        b.beam("metal", (-1.7, 1.2, 0.2), (-1.7 + math.cos(q) * 0.3, 1.2 + math.sin(q) * 0.3, 0.02), 0.03, 0.03, STEEL)
    b.cyl("aether", -1.7, 1.08, 1.5, 1.85, 0.1, sides=8)
    b.tube("hide", [(-1.7, 1.08, 1.5), (-1.5, 0.95, 1.0), (-0.9, 0.85, 1.12)], 0.015, 4, (0.3, 0.1, 0.1))
    b.light("aether", -1.7, 0.8, 1.6, 5)
    b.box("metal", (1.35, 0.4, 0.8), (2.1, 0.9, 0.84), STEEL)
    for x in (1.4, 2.05):
        for y in (0.45, 0.85):
            b.cyl("metal", x, y, 0, 0.8, 0.02, sides=5, tint=STEEL)
    for i in range(6):
        b.box("metal", (1.42 + i * 0.1, 0.5, 0.84), (1.45 + i * 0.1, 0.78, 0.86), (0.9, 0.9, 0.9))
    for i in range(3):
        x = -3.0 + i * 0.62 if i < 1 else 2.0 + i * 0.32
        b.box("metal", (x, 1.7, 0), (x + 0.6 * (1 if i < 1 else 0.5), 2.2, 2.0), (0.62, 0.68, 0.62))
    b.cyl("plate", 0, -0.3, 0.0, 0.025, 0.3, sides=12, tint=BLACKIRON)
    b.box("linen", (-3.0, 1.4, 0), (-2.5, 1.65, 0.5), (0.55, 0.22, 0.18))
    return b


def is_drain():
    """Floor gutter under iron grating, lit from below."""
    b = Build("is_drain", 1005)
    b.box("cutstone", (-2, -0.5, -0.1), (2, 0.5, 0.012), mul(STONE, 0.8), skip="zxX")
    b.box("molten", (-2, -0.3, 0.0), (2, 0.3, 0.02), (0.55, 0.4, 0.25), skip="zyYxX")
    for y in (-0.36, 0.36):
        b.box("metal", (-2, y - 0.06, 0), (2, y + 0.06, 0.045), BLACKIRON, skip="zxX")
    for i in range(20):
        x = -1.9 + i * 0.2
        b.box("metal", (x - 0.045, -0.3, 0.02), (x + 0.045, 0.3, 0.045), BLACKIRON, skip="zyY")
    return b


# ---------------------------------------------------------------- Foundry Pit

def iv_furnace():
    """The Mother Furnace: a riveted blast furnace with its tap open, runners of iron pouring from it, hot-blast mains and a ladle on its crane."""
    b = Build("iv_furnace", 1011)
    cy = 2.3
    prof = [(2.9, -0.2), (2.9, 0.9), (2.55, 1.3), (2.75, 2.6), (2.35, 4.6), (1.7, 6.4), (1.7, 7.1)]
    for (ra, za), (rb, zb) in zip(prof, prof[1:]):
        b.tube("rustplate" if za > 1 else "brick", [(0, cy, za), (0, cy, zb)], [ra, rb], 20, b.tone((0.92, 0.8, 0.72), 0.06), cap=False)
    for r, z in ((2.62, 1.35), (2.8, 2.6), (2.62, 3.5), (2.4, 4.6), (2.08, 5.5), (1.76, 6.4)):
        b.cyl("metal", 0, cy, z - 0.09, z + 0.09, r + 0.05, sides=20, tint=BLACKIRON)
        for i in range(20):
            a = math.tau * (i + 0.5) / 20
            if math.sin(a) < 0.2:
                b.box("metal", (math.cos(a) * (r + 0.07) - 0.04, cy + math.sin(a) * (r + 0.07) - 0.04, z - 0.04), (math.cos(a) * (r + 0.07) + 0.04, cy + math.sin(a) * (r + 0.07) + 0.04, z + 0.04), BRASS)
    # The mouth.
    b.box("brick", (-1.35, -1.0, -0.2), (-0.8, 0.6, 2.2), (0.9, 0.75, 0.7))
    b.box("brick", (0.8, -1.0, -0.2), (1.35, 0.6, 2.2), (0.9, 0.75, 0.7))
    b.box("rustplate", (-1.55, -1.15, 2.2), (1.55, 0.6, 2.65), (0.85, 0.75, 0.7))
    b.face("molten", [(-0.8, -0.35, 0.1), (0.8, -0.35, 0.1), (0.8, -0.35, 2.2), (-0.8, -0.35, 2.2)])
    b.face("molten", [(-0.5, -2.0, 0.06), (0.5, -2.0, 0.06), (0.65, -0.35, 0.55), (-0.65, -0.35, 0.55)])
    for s in (-1, 1):
        b.box("brick", (s * 0.75 - 0.2, -2.0, -0.2), (s * 0.75 + 0.2, -0.9, 0.35), (0.9, 0.75, 0.7))
    b.light("flood", 0, -4.2, 4.2, 15)
    for x in (-6.8, 6.8):
        b.light("flood", x, -2.6, 3.6, 11)
    for a in (-52, 52):                          # peepholes
        q = math.radians(a - 90)
        p = Vector((math.cos(q) * 2.72, cy + math.sin(q) * 2.72, 2.1))
        o = Vector((math.cos(q), math.sin(q), 0))
        b.tube("metal", [p - o * 0.2, p + o * 0.12], 0.34, 12, BRASS)
        b.tube("molten", [p + o * 0.1, p + o * 0.14], 0.24, 12)
    # Bustle main and hot-blast stoves on each side.
    ring = [(math.cos(math.radians(a)) * 3.3, cy + math.sin(math.radians(a)) * 3.3, 3.2) for a in range(-180, 1, 15)]
    b.tube("metal", ring, 0.3, 10, RUSTED)
    for a in (-150, -125, -55, -30):
        q = math.radians(a)
        b.tube("metal", [(math.cos(q) * 3.3, cy + math.sin(q) * 3.3, 3.0), (math.cos(q) * 3.1, cy + math.sin(q) * 3.1, 1.9), (math.cos(q) * 2.6, cy + math.sin(q) * 2.6, 1.6)], 0.14, 8, COPPER)
    for s in (-1, 1):
        for x, r in ((5.4, 1.25), (8.4, 1.25)):
            b.cyl("rustplate", s * x, 2.4, -0.2, 5.3, r, sides=16, tint=(0.85, 0.76, 0.7), cap=False)
            dome(b, "metal", s * x, 2.4, [(r * math.cos(math.radians(t)), 5.3 + 0.9 * math.sin(math.radians(t))) for t in (0, 35, 65, 88)], 16, BLACKIRON)
            for z in (0.5, 2.4, 4.2):
                b.cyl("metal", s * x, 2.4, z, z + 0.14, r + 0.05, sides=16, tint=BLACKIRON)
            b.box("metal", (s * x - 0.45, 1.02, 0.7), (s * x + 0.45, 1.25, 1.6), BLACKIRON)
            b.box("molten", (s * x - 0.3, 0.98, 0.85), (s * x + 0.3, 1.03, 1.05), skip="Y")
            b.gauge(s * x, 1.13, 3.2, 0.2)
        b.tube("metal", [(s * 8.4, 2.4, 6.1), (s * 8.4, 2.4, 6.6), (s * 5.4, 2.4, 6.6), (s * 1.6, 2.4, 6.6)], 0.32, 10, RUSTED)
        b.tube("metal", [(s * 5.4, 2.4, 6.1), (s * 5.4, 2.4, 6.6)], 0.32, 10, RUSTED)
        b.tube("metal", [(s * 4.2, 2.0, 3.2), (s * 3.3, 2.3, 3.2)], 0.3, 10, RUSTED)
    # Crane girder with a ladle.
    b.girder((-9.4, -0.9, 6.3), (9.4, -0.9, 6.3), 0.45, (0.55, 0.42, 0.16))
    b.box("metal", (3.6, -1.3, 6.4), (4.8, -0.5, 7.0), BLACKIRON)
    for y in (-1.25, -0.55):
        b.beam("metal", (4.2, y, 6.3), (4.2, y, 4.0), 0.05, 0.05, IRON)
    with b.at(4.2, -0.9, 0):
        b.tube("rustplate", [(0, 0, 2.6), (0, 0, 3.9)], [0.6, 0.78], 14, (0.7, 0.62, 0.58), cap=False)
        b.cyl("rustplate", 0, 0, 2.55, 2.62, 0.6, sides=14)
        b.cyl("molten", 0, 0, 3.72, 3.76, 0.72, sides=14)
        b.ring("metal", (0, 0, 3.9), (0, 0, 1), 0.8, 0.12, 14, BLACKIRON)
    b.light("amber", 4.2, -1.6, 4.4, 9)
    for s in (-1, 1):
        b.rail_guard([(s * 3.3, -0.9, 0), (s * 4.0, 0.7, 0)], 1.0, (0.55, 0.42, 0.16))
    return b


def in_hammer():
    """Steam hammer over a glowing billet."""
    b = Build("in_hammer", 1012)
    for s in (-1, 1):
        for y in (0.5, 1.5):
            b.beam("metal", (s * 1.25, y, 0), (s * 0.55, 1.0, 3.0), 0.3, 0.34, BLACKIRON)
        b.box("metal", (s * 1.25 - 0.4, 0.2, 0), (s * 1.25 + 0.4, 1.8, 0.18), BLACKIRON)
    b.box("rustplate", (-0.85, 0.6, 2.85), (0.85, 1.4, 3.15))
    b.cyl("metal", 0, 1.0, 3.15, 4.3, 0.42, sides=14, tint=(0.35, 0.16, 0.12))
    for z in (3.2, 4.2):
        b.cyl("metal", 0, 1.0, z, z + 0.1, 0.48, sides=14, tint=BRASS)
    b.cyl("metal", 0, 1.0, 1.7, 3.0, 0.11, sides=9, tint=STEEL)
    b.box("metal", (-0.34, 0.7, 1.25), (0.34, 1.3, 1.85), IRON)
    b.box("metal", (-0.55, 0.5, 0), (0.55, 1.5, 0.72), BLACKIRON)
    b.box("molten", (-0.75, 0.86, 0.72), (0.6, 1.14, 0.98))
    b.light("amber", 0, 0.2, 1.2, 9)
    b.tube("metal", [(0.42, 1.0, 3.9), (1.6, 1.4, 3.9), (1.9, 2.1, 3.4), (1.9, 2.1, 0)], 0.11, 8, COPPER)
    b.beam("metal", (-0.75, 1.0, 0.85), (-2.0, 0.6, 0.9), 0.06, 0.06, IRON)
    b.beam("metal", (-0.75, 1.0, 0.8), (-2.0, 0.75, 0.75), 0.06, 0.06, IRON)
    b.cyl("plank", 2.5, 0.9, 0, 0.8, 0.42, 0.38, 12, OAK, cap=False)
    b.cyl("water", 2.5, 0.9, 0.65, 0.67, 0.38, sides=12)
    for i in range(4):
        b.box("ore", (-2.9 + (i % 2) * 0.45, 1.3, 0.0 + (i // 2) * 0.2), (-2.5 + (i % 2) * 0.45, 2.1, 0.19 + (i // 2) * 0.2), (0.5, 0.45, 0.42))
    b.gauge(0.0, 0.58, 3.6, 0.13)
    return b


def in_casting():
    """Casting bench: sand moulds still glowing, a tilted ladle on its gantry."""
    b = Build("in_casting", 1013)
    b.box("brick", (-3.0, 0.7, 0), (3.0, 2.2, 0.55), (0.85, 0.75, 0.7))
    b.box("soil", (-2.9, 0.8, 0.5), (2.9, 2.1, 0.6), (0.8, 0.75, 0.7))
    for i in range(6):
        x = -2.5 + i
        b.box("metal", (x - 0.36, 0.95, 0.55), (x + 0.36, 1.95, 0.72), BLACKIRON)
        b.box("molten", (x - 0.24, 1.05, 0.7), (x + 0.24, 1.85, 0.735), grey(1.0 - 0.12 * i), skip="z")
    b.light("amber", -1.4, 0.4, 1.4, 9)
    for x in (-3.0, 3.0):
        b.beam("metal", (x, 1.45, 0), (x, 1.45, 3.4), 0.2, 0.2, BLACKIRON)
        b.beam("metal", (x, 1.45, 2.7), (x - math.copysign(0.7, x), 1.45, 3.35), 0.1, 0.1, BLACKIRON)
    b.girder((-3.1, 1.45, 3.4), (3.1, 1.45, 3.4), 0.3, (0.55, 0.42, 0.16))
    b.box("metal", (-2.0, 1.2, 3.1), (-1.4, 1.7, 3.5), BLACKIRON)
    chain(b, (-1.7, 1.2, 3.1), (-1.7, 1.1, 2.3), 0.0)
    chain(b, (-1.7, 1.7, 3.1), (-1.7, 1.8, 2.3), 0.0)
    with frame(b, Matrix.Translation((-1.7, 1.45, 1.95)) @ Matrix.Rotation(math.radians(24), 4, "Y")):
        b.tube("rustplate", [(0, 0, -0.4), (0, 0, 0.4)], [0.36, 0.46], 12, (0.75, 0.65, 0.6), cap=False)
        b.cyl("rustplate", 0, 0, -0.42, -0.38, 0.36, sides=12)
        b.cyl("molten", 0, 0, 0.26, 0.3, 0.42, sides=12)
        b.ring("metal", (0, 0, 0.4), (0, 0, 1), 0.47, 0.08, 12, BLACKIRON)
    b.beam("molten", (-1.3, 1.45, 1.95), (-1.25, 1.45, 0.72), 0.06, 0.06)
    return b


def in_boilers():
    """A pair of Lancashire boilers set in brick, their fire doors open."""
    b = Build("in_boilers", 1014)
    for s in (-1, 1):
        x = s * 1.5
        b.box("brick", (x - 1.4, 0.55, 0), (x + 1.4, 2.4, 1.6), (0.9, 0.78, 0.72))
        b.tube("rustplate", [(x, 0.4, 1.7), (x, 2.4, 1.7)], 1.2, 20, (0.85, 0.76, 0.7))
        b.ring("metal", (x, 0.38, 1.7), (0, 1, 0), 1.18, 0.12, 20, BLACKIRON)
        for q in (-0.5, 0.5):
            b.tube("metal", [(x + q, 0.42, 1.3), (x + q, 0.26, 1.3)], 0.36, 14, BLACKIRON)
            b.tube("molten", [(x + q, 0.27, 1.3), (x + q, 0.24, 1.3)], 0.25, 12)
        b.gauge(x - 0.35, 0.38, 2.25, 0.16)
        b.gauge(x + 0.35, 0.38, 2.25, 0.16)
        b.cyl("metal", x, 1.4, 2.8, 3.3, 0.2, sides=10, tint=BRASS)
        b.tube("metal", [(x, 1.4, 3.2), (x, 1.4, 3.6), (x, 2.4, 3.6)], 0.14, 8, COPPER)
        valve(b, x, 1.0, 3.05, 0.22)
        b.light("amber", x, -0.5, 1.3, 8)
    m = Mound(0.8, 0.6, 0.55, 3)
    with b.at(0, -0.1):
        m.skin(b, "ore", (0.10, 0.10, 0.11), 4, 12, 0.3)
    b.beam("timber", (0.5, -0.3, 0.5), (1.2, 0.35, 1.0), 0.04, 0.04, OAK)
    return b


def is_slag():
    """Runner of molten iron between iron kerbs."""
    b = Build("is_slag", 1015)
    b.box("molten", (-2, -0.3, 0), (2, 0.3, 0.03), skip="zyYxX")
    for s in (-1, 1):
        b.box("metal", (-2, s * 0.4 - 0.12, 0), (2, s * 0.4 + 0.12, 0.07), BLACKIRON, skip="zxX")
    for x in (-1.5, -0.5, 0.5, 1.5):
        b.box("metal", (x - 0.05, -0.32, 0.03), (x + 0.05, 0.32, 0.06), BLACKIRON, skip="zyY")
    return b


# ---------------------------------------------------------------- Undercroft

def iv_engine():
    """The Index: an engine of brass pipes and drawers three storeys high that remembers every book here, its aether core turning."""
    b = Build("iv_engine", 1021)
    b.box("timber", (-10.5, 2.6, 0), (10.5, 3.0, 6.0), mul(WALNUT, 0.6))
    b.box("cutstone", (-4.4, -0.8, -0.2), (4.4, 2.8, 0.35), STONE)
    b.box("cutstone", (-3.6, -1.3, -0.2), (3.6, -0.8, 0.18), STONE)
    # Core: orrery rings round a glowing sphere.
    c = Vector((0, 0.9, 3.1))
    dome(b, "aether", c.x, c.y, [(0.85 * math.cos(math.radians(a)), c.z + 0.85 * math.sin(math.radians(a))) for a in range(-88, 89, 22)], 14, WHITE)
    for ax, r in (((0, 1, 0), 1.9), ((0.5, 0.8, 0.3), 1.6), ((-0.6, 0.5, 0.6), 1.35), ((0.1, 0.3, 1), 1.15)):
        b.ring("metal", c, ax, r, 0.11, 32, BRASS)
    for i in range(24):
        a = math.tau * i / 24
        b.box("metal", (c.x + math.cos(a) * 1.9 - 0.05, c.y - 0.12, c.z + math.sin(a) * 1.9 - 0.05), (c.x + math.cos(a) * 1.9 + 0.05, c.y + 0.12, c.z + math.sin(a) * 1.9 + 0.05), BRASS)
    b.cyl("metal", 0, 0.9, 0.35, 1.2, 0.8, 0.4, 12, BRASS)
    b.light("aetherflood", 0, -3.0, 3.6, 13)
    for x in (-7.6, 7.6):
        b.light("flood", x, -2.4, 3.8, 11)
    # Organ pipes behind.
    for i in range(27):
        x = -3.9 + i * 0.3
        h = 6.1 - 1.7 * abs(math.sin(i * 0.36)) - 0.05 * abs(i - 13)
        b.tube("metal", [(x, 2.35, 0.35), (x, 2.35, 0.9), (x, 2.35, 1.0), (x, 2.35, h)], [0.05, 0.05, 0.125, 0.125], 9, BRASS if i % 3 else COPPER)
        b.box("plate", (x - 0.05, 2.2, 1.12), (x + 0.05, 2.24, 1.28), DARK, skip="Y")
    # Drawer banks and bookcases on each side, with a gallery.
    for s in (-1, 1):
        x0, x1 = sorted((s * 4.6, s * 7.2))
        b.box("timber", (x0, 1.4, 0), (x1, 2.6, 3.0), WALNUT)
        for i in range(7):
            for k in range(8):
                x, z = x0 + 0.1 + i * 0.345, 0.15 + k * 0.35
                o = 0.28 if (i * 5 + k * 3 + s) % 17 == 0 else 0.0
                b.box("timber", (x, 1.34 - o, z), (x + 0.32, 1.42, z + 0.31), b.tone(OAK, 0.15), skip="Y")
                b.box("metal", (x + 0.12, 1.3 - o, z + 0.13), (x + 0.2, 1.35 - o, z + 0.18), BRASS)
        xa, xb = sorted((s * 7.3, s * 10.4))
        with b.at(0, 0):
            bookcase(b, xa, xb, 1.9, 2.6, 2.95, 6)
        b.box("plank", (sorted((s * 4.5, s * 10.5))[0], 0.7, 3.0), (sorted((s * 4.5, s * 10.5))[1], 2.6, 3.12), WALNUT)
        b.rail_guard([(sorted((s * 4.5, s * 10.5))[0], 0.75, 3.12), (sorted((s * 4.5, s * 10.5))[1], 0.75, 3.12)], 0.95, BRASS)
        for x in (4.7, 7.25, 10.3):
            b.cyl("metal", s * x, 0.85, 0, 3.0, 0.07, sides=8, tint=BRASS)
        for x in (s * 5.9, s * 8.9):
            with b.at(x, 0, 3.12):
                bookcase(b, -1.4, 1.4, 1.9, 2.6, 2.7, 5)
        b.ladder((s * 7.25, 0.2, 0), (s * 7.25, 0.72, 4.0), 0.55, BRASS)
        for x in (5.9, 8.9):
            b.lamp(s * x, 1.0, 2.98, "aether" if x < 6 else "glass", 0.1, 0.15)
        b.tube("metal", [(s * 2.0, 0.9, 0.6), (s * 3.4, 0.9, 0.6), (s * 4.0, 1.6, 1.2), (s * 4.6, 1.9, 1.2)], 0.16, 9, COPPER)
    # The reader's console.
    b.box("timber", (-1.1, -0.75, 0.35), (1.1, -0.25, 1.25), WALNUT)
    b.face("timber", [(-1.15, -0.85, 1.2), (1.15, -0.85, 1.2), (1.15, -0.2, 1.5), (-1.15, -0.2, 1.5)], WALNUT)
    for i in range(12):
        for k in range(3):
            b.cyl("metal", -0.88 + i * 0.16, -0.7 + k * 0.15, 1.26 + k * 0.07, 1.33 + k * 0.07, 0.045, sides=7, tint=IVORYKEY)
    return b


IVORYKEY = (0.95, 0.90, 0.78)


def in_stacks():
    """Tall stacks with a rolling ladder, one shelf fallen and its books across the floor."""
    b = Build("in_stacks", 1022)
    for x0, x1 in ((-3.1, -1.05), (-1.0, 1.0), (1.05, 3.1)):
        bookcase(b, x0, x1, 1.7, 2.3, 4.2, 8)
    b.tube("metal", [(-3.1, 1.55, 3.7), (3.1, 1.55, 3.7)], 0.03, 7, BRASS)
    b.ladder((0.4, 0.8, 0), (0.4, 1.5, 3.9), 0.55, OAK)
    for i in range(22):
        x, y = b.rnd.uniform(-2.6, 0.1), b.rnd.uniform(0.2, 1.5)
        with b.at(x, y, 0.0 + 0.06 * (i % 3), b.rnd.uniform(0, 360), b.rnd.uniform(-6, 6)):
            b.box("linen", (-0.13, -0.1, 0), (0.13, 0.1, 0.06), mul(b.rnd.choice(((0.42, 0.12, 0.10), (0.14, 0.22, 0.32), (0.18, 0.28, 0.18), (0.40, 0.30, 0.16))), 0.6))
    for i in range(3):
        b.box("linen", (1.7, 0.7, i * 0.09), (2.1, 1.0, 0.08 + i * 0.09), mul(((0.42, 0.12, 0.10), (0.14, 0.22, 0.32), (0.40, 0.30, 0.16))[i], 0.6))
    b.lamp(1.9, 0.85, 0.66, "aether", 0.02, 0.12)
    return b


def in_specimens():
    """Glass-fronted cabinets of things in jars, some still lit from within."""
    b = Build("in_specimens", 1023)
    for k, x0 in enumerate((-3.0, -0.98, 1.04)):
        b.box("timber", (x0, 1.6, 0), (x0 + 1.96, 2.3, 0.8), WALNUT)
        for i in range(2):
            b.box("timber", (x0 + 0.08 + i * 0.92, 1.56, 0.1), (x0 + 0.96 + i * 0.92, 1.62, 0.72), OAK, skip="Y")
            b.cyl("metal", x0 + 0.85 + i * 0.26, 1.54, 0.4, 0.45, 0.03, sides=6, tint=BRASS)
        b.box("timber", (x0, 2.24, 0.8), (x0 + 1.96, 2.3, 3.0), mul(WALNUT, 0.6))
        for x in (x0, x0 + 1.88):
            b.box("timber", (x, 1.7, 0.8), (x + 0.08, 2.3, 3.0), WALNUT)
        b.box("timber", (x0 - 0.04, 1.6, 3.0), (x0 + 2.0, 2.3, 3.18), WALNUT)
        for s in range(3):
            z = 0.84 + s * 0.72
            b.box("timber", (x0 + 0.08, 1.74, z - 0.04), (x0 + 1.88, 2.26, z), WALNUT)
            for i in range(5):
                if b.rnd.random() < 0.12:
                    continue
                x, r, h = x0 + 0.28 + i * 0.36, b.rnd.uniform(0.09, 0.14), b.rnd.uniform(0.28, 0.5)
                lit = (i * 3 + s * 2 + k) % 4 == 0
                b.cyl("aether" if lit else "pane", x, 2.0, z, z + h, r, sides=9, tint=WHITE if lit else (0.6, 0.7, 0.5))
                b.cyl("metal", x, 2.0, z + h, z + h + 0.05, r + 0.015, sides=9, tint=BRASS)
    b.light("aether", 0, 1.0, 1.9, 7)
    desk(b, -1.0, 1.0, 0.2, 0.95)
    b.tube("metal", [(0.4, 0.6, 0.78), (0.4, 0.6, 0.95), (0.4, 0.75, 1.1), (0.4, 0.5, 1.25)], [0.12, 0.04, 0.04, 0.06], 8, BRASS)
    b.box("linen", (-0.7, 0.35, 0.78), (-0.1, 0.8, 0.8), PAPER)
    return b


def in_press():
    """Hand press and type cases, printed sheets drying on a line."""
    b = Build("in_press", 1024)
    for s in (-1, 1):
        b.beam("timber", (s * 0.6, 1.4, 0), (s * 0.6, 1.4, 2.5), 0.2, 0.24, WALNUT)
        b.box("timber", (s * 0.6 - 0.2, 0.7, 0), (s * 0.6 + 0.2, 2.0, 0.16), WALNUT)
    b.beam("timber", (-0.85, 1.4, 2.45), (0.85, 1.4, 2.45), 0.3, 0.3, WALNUT)
    b.cyl("metal", 0, 1.4, 1.35, 2.4, 0.09, sides=9, tint=STEEL)
    b.box("metal", (-0.45, 1.05, 1.22), (0.45, 1.75, 1.36), BLACKIRON)
    b.beam("metal", (0, 1.4, 1.75), (0.95, 0.7, 1.75), 0.05, 0.05, BRASS)
    b.box("timber", (-0.5, 0.3, 0.85), (0.5, 2.1, 0.98), WALNUT)
    b.box("linen", (-0.36, 0.4, 0.98), (0.36, 0.98, 0.99), PAPER)
    for s in (-1, 1):
        b.beam("timber", (s * 0.4, 0.45, 0), (s * 0.4, 0.45, 0.85), 0.1, 0.1, WALNUT)
        x = s * 2.2
        b.box("timber", (x - 0.75, 1.3, 0), (x + 0.75, 2.1, 0.9), mul(WALNUT, 0.85))
        with frame(b, Matrix.Translation((x, 1.7, 1.05)) @ Matrix.Rotation(math.radians(24), 4, "X")):
            b.box("timber", (-0.75, -0.45, -0.05), (0.75, 0.45, 0.05), OAK)
            for i in range(8):
                b.box("timber", (-0.7 + i * 0.18, -0.4, 0.05), (-0.67 + i * 0.18, 0.4, 0.09), WALNUT)
            for y in (-0.4, -0.13, 0.13, 0.38):
                b.box("timber", (-0.72, y, 0.05), (0.72, y + 0.03, 0.09), WALNUT)
    b.tube("sack", [(-3.0, 2.0, 2.6), (0, 2.0, 2.45), (3.0, 2.0, 2.6)], 0.012, 4, ROPE)
    for i in range(9):
        x = -2.75 + i * 0.62
        if abs(x) > 0.8:
            two(b, "linen", [(x, 1.98, 2.5), (x + 0.42, 1.98, 2.5), (x + 0.44, 1.93, 1.95), (x + 0.02, 1.94, 1.92)], b.tone(PAPER, 0.08), (0, 1, 0))
    b.lamp(-1.35, 1.0, 1.42, drop=0.02, size=0.13)
    b.cyl("metal", -1.35, 1.0, 0.0, 0.98, 0.05, sides=7, tint=BRASS)
    return b


def is_carpet():
    """Runner of violet carpet with brass-coloured borders."""
    b = Build("is_carpet", 1025)
    v = (0.10, 0.04, 0.14)
    b.box("linen", (-2, -0.85, 0), (2, 0.85, 0.018), v, skip="zxX")
    for s in (-1, 1):
        b.box("linen", (-2, s * 0.72 - 0.05, 0.018), (2, s * 0.72 + 0.05, 0.021), (0.36, 0.24, 0.08), skip="zxXyY")
    for i in range(5):
        x = -1.6 + i * 0.8
        b.face("linen", [(x - 0.26, 0, 0.021), (x, -0.4, 0.021), (x + 0.26, 0, 0.021), (x, 0.4, 0.021)], (0.36, 0.24, 0.08))
        b.face("linen", [(x - 0.17, 0, 0.024), (x, -0.27, 0.024), (x + 0.17, 0, 0.024), (x, 0.27, 0.024)], (0.17, 0.05, 0.10))
    return b


# ---------------------------------------------------------------- Mine

def iv_borer():
    """The Company's great borer where it broke through: a seven-metre cutting head on a riveted barrel, half out of the rock."""
    b = Build("iv_borer", 1031)
    c, r = Vector((0, 0.6, 3.3)), 3.3
    F = Vector((0, -1, 0))
    b.tube("rustplate", [(0, 7.5, 3.3), (0, 1.0, 3.3)], r - 0.25, 26, (0.82, 0.70, 0.60), cap=False)
    for y in (1.3, 3.0, 4.8):
        b.tube("metal", [(0, y, 3.3), (0, y + 0.3, 3.3)], r - 0.12, 26, (1.0, 0.74, 0.22))
    b.tube("metal", [(0, 1.0, 3.3), (0, 0.55, 3.3)], r, 28, (0.6, 0.55, 0.5))
    b.tube("metal", [(0, 0.55, 3.3), (0, 0.1, 3.3), (0, -0.5, 3.3), (0, -0.95, 3.3)], [r * 0.93, r * 0.86, r * 0.4, 0.12], 24, (0.85, 0.74, 0.62))
    for i in range(6):                           # cutter arms with teeth
        a = math.tau * i / 6 + 0.2
        v = Vector((math.cos(a), 0, math.sin(a)))
        b.beam("metal", c + v * 0.3 - Vector((0, 1.45, 0)), c + v * (r - 0.1) - Vector((0, 0.65, 0)), 0.42, 0.34, (1.0, 0.74, 0.22))
        for k in range(6):
            t = 0.12 + k * 0.16
            p = c + v * (0.3 + (r - 0.4) * t) - Vector((0, 1.45 - 0.8 * t, 0))
            b.tube("metal", [p + F * 0.12, p + F * 0.55], [0.17, 0.02], 6, STEEL)
        w = c + (Vector((math.cos(a + 0.5), 0, math.sin(a + 0.5)))) * (r * 0.62) - Vector((0, 0.5, 0))
        b.tube("metal", [w + F * -0.25, w + F * 0.2], 0.42, 12, BLACKIRON)
        b.ring("metal", w + F * 0.2, (0, 1, 0), 0.42, 0.1, 12, STEEL)
    b.tube("aether", [(0, -0.86, 3.3), (0, -1.02, 3.3)], 0.34, 12)
    b.light("aether", 0, -1.9, 3.3, 9)
    # Working lamps, side gangways, the rubble it brought down.
    for s in (-1, 1):
        b.box("rustplate", (sorted((s * 3.1, s * 4.6))[0], 1.4, 1.7), (sorted((s * 3.1, s * 4.6))[1], 6.0, 1.8), (0.8, 0.7, 0.62))
        b.rail_guard([(s * 4.55, 1.45, 1.8), (s * 4.55, 6.0, 1.8)], 1.0, (1.0, 0.74, 0.22))
        for y in (1.6, 3.6):
            b.beam("metal", (s * 4.4, y, -0.2), (s * 4.4, y, 1.7), 0.14, 0.14, BLACKIRON)
        b.ladder((s * 3.9, 0.75, 0), (s * 3.9, 1.38, 2.7), 0.55)
        q = Vector((s * 2.7, 0.7, 5.9))
        b.tube("metal", [q, q + F * 0.5], [0.2, 0.36], 12, BRASS, cap=False)
        b.tube("glass", [q + F * 0.44, q + F * 0.47], 0.32, 12)
        b.light("flood", s * 3.2, -4.4, 4.6, 14)
        b.tube("metal", [(s * 2.2, 1.6, 5.6), (s * 3.6, 2.2, 5.2), (s * 4.2, 3.2, 3.6), (s * 4.2, 6.0, 3.6)], 0.16, 8, COPPER)
        b.gauge(s * 3.15, 0.52, 3.3, 0.22)
    for i in range(26):
        a = b.rnd.uniform(-1.0, 1.0)
        chunk(b, "rock", (a * 5.4, b.rnd.uniform(-1.5, 1.0) + abs(a) * 0.6, 0.12), b.rnd.uniform(0.18, 0.6), (0.8, 0.76, 0.7), 0.7)
    return b


def in_winch():
    """Pit-head winding gear: a cage at the shaft mouth, its drum and brake lever."""
    b = Build("in_winch", 1032)
    for x in (-2.0, -0.2):
        for y in (0.4, 1.9):
            b.beam("timber", (x, y, 0), (x, y, 3.6), 0.2, 0.2, OAK)
    for y in (0.4, 1.9):
        b.beam("timber", (-2.2, y, 3.55), (0.0, y, 3.55), 0.2, 0.24, OAK)
    b.beam("timber", (-1.1, 0.3, 3.75), (-1.1, 2.0, 3.75), 0.22, 0.22, OAK)
    cartwheel(b, (-1.1, 1.15, 3.35), 0.5, RUSTED, (0, 1, 0), 6)
    b.beam("metal", (-1.55, 1.15, 3.35), (-1.1, 1.15, 2.4), 0.04, 0.04, IRON)
    b.box("metal", (-1.85, 0.6, 0.25), (-0.35, 1.7, 0.33), RUSTED)
    b.box("metal", (-1.85, 0.6, 2.3), (-0.35, 1.7, 2.4), RUSTED)
    for x in (-1.82, -0.38):
        for y in (0.63, 1.15, 1.67):
            b.beam("metal", (x, y, 0.3), (x, y, 2.35), 0.06, 0.06, RUSTED)
    bars(b, -1.82, -0.38, 1.67, 0.33, 1.3, 0.2, (), RUSTED)
    b.lamp(-1.1, 1.1, 2.3, drop=0.1, size=0.14)
    b.tube("sack", [(0.9, 1.15, 0.95), (2.2, 1.15, 0.95)], 0.42, 14, ROPE)
    for x in (0.85, 2.25):
        b.tube("metal", [(x - 0.06, 1.15, 0.95), (x + 0.06, 1.15, 0.95)], 0.68, 16, BLACKIRON)
        b.beam("timber", (x, 0.5, 0), (x, 1.15, 0.95), 0.16, 0.16, OAK)
        b.beam("timber", (x, 1.8, 0), (x, 1.15, 0.95), 0.16, 0.16, OAK)
    b.beam("metal", (0.9, 1.15, 1.35), (-0.6, 1.15, 3.35), 0.035, 0.035, IRON)
    b.beam("metal", (2.6, 0.7, 0), (2.8, 0.5, 1.3), 0.06, 0.06, RED)
    with b.at(1.4, -0.3, 0):
        m = Mound(0.75, 0.5, 0.4, 8)
        m.skin(b, "ore", (0.45, 0.36, 0.30), 4, 12, 0.3)
    return b


def in_pump():
    """Beam pump that keeps the workings dry, still nodding on its last steam."""
    b = Build("in_pump", 1033)
    b.box("cutstone", (-2.8, 0.3, 0), (2.8, 2.1, 0.3), STONE)
    b.box("cutstone", (-0.35, 0.9, 0.3), (0.35, 1.5, 2.4), STONE)
    with frame(b, Matrix.Translation((0, 1.2, 2.6)) @ Matrix.Rotation(math.radians(8), 4, "Y")):
        plate(b, "metal", [(-2.3, -0.1), (0, -0.28), (2.3, -0.1), (2.3, 0.1), (0, 0.28), (-2.3, 0.1)], -0.1, 0.1, (0.16, 0.32, 0.22))
        b.tube("metal", [(0, -0.35, 0), (0, 0.35, 0)], 0.16, 10, BRASS)
    b.cyl("metal", -2.1, 1.2, 0.3, 1.7, 0.42, sides=14, tint=(0.16, 0.32, 0.22))
    for z in (0.35, 1.0, 1.6):
        b.cyl("metal", -2.1, 1.2, z, z + 0.1, 0.47, sides=14, tint=BRASS)
    b.cyl("metal", -2.1, 1.2, 1.7, 2.85, 0.05, sides=7, tint=STEEL)
    b.cyl("metal", 2.1, 1.2, 0.3, 1.0, 0.3, sides=12, tint=RUSTED)
    b.cyl("metal", 2.1, 1.2, 1.0, 2.3, 0.06, sides=7, tint=STEEL)
    b.tube("rust", [(2.1, 1.2, 0.7), (2.7, 1.5, 0.7), (2.7, 2.1, 0.7), (2.7, 2.1, 3.0)], 0.16, 9)
    ironwheel(b, (1.0, 0.55, 1.1), 0.85, 0.14, tint=BLACKIRON)
    b.beam("metal", (1.0, 0.7, 1.1), (1.15, 1.0, 2.4), 0.07, 0.07, STEEL)
    b.gauge(-2.1, 0.75, 1.3, 0.13)
    b.lamp(-0.0, 0.8, 2.2, drop=0.12, size=0.14)
    return b


def in_minecamp():
    """Where the shift ate: plank table, helmets on pegs, a stove, powder kegs somebody should have moved."""
    b = Build("in_minecamp", 1034)
    b.box("plank", (-1.3, 0.4, 0.74), (0.9, 1.1, 0.8), OAK)
    for x in (-1.15, 0.75):
        b.beam("timber", (x, 0.45, 0), (x, 1.05, 0.74), 0.07, 0.07, OAK)
        b.beam("timber", (x, 1.05, 0), (x, 0.45, 0.74), 0.07, 0.07, OAK)
    for y in (-0.05, 1.45):
        b.box("plank", (-1.2, y, 0.4), (0.8, y + 0.25, 0.45), OAK)
        for x in (-1.0, 0.6):
            b.box("timber", (x, y + 0.03, 0), (x + 0.08, y + 0.22, 0.4), OAK)
    for i, x in enumerate((-0.9, -0.3, 0.3)):
        b.cyl("metal", x, 0.6 + 0.2 * (i % 2), 0.8, 0.9, 0.05, sides=7, tint=STEEL)
        b.cyl("metal", x + 0.2, 0.7, 0.8, 0.82, 0.11, sides=9, tint=STEEL)
    b.lamp(-0.1, 0.75, 1.32, drop=0.02, size=0.13)
    b.box("plank", (-2.4, 2.1, 1.6), (0.4, 2.2, 1.78), GREYWOOD)
    for i in range(5):
        x = -2.2 + i * 0.55
        b.tube("metal", [(x, 2.0, 1.42), (x, 1.98, 1.52), (x, 1.98, 1.66)], [0.17, 0.15, 0.04], 9, BRASS if i % 2 else RUSTED)
        two(b, "hide", [(x - 0.14, 2.06, 1.4), (x + 0.14, 2.06, 1.4), (x + 0.18, 2.02, 0.7), (x - 0.18, 2.02, 0.7)], b.tone((0.5, 0.4, 0.3), 0.2))
    for x, y, z in ((1.7, 1.7, 0), (2.25, 1.65, 0), (2.8, 1.75, 0), (1.95, 1.7, 0.62), (2.5, 1.7, 0.62)):
        b.tube("plank", [(x, y, z), (x, y, z + 0.3), (x, y, z + 0.6)], [0.22, 0.27, 0.22], 11, (0.75, 0.3, 0.22))
        for q in (0.12, 0.46):
            b.cyl("metal", x, y, z + q, z + q + 0.04, 0.265, sides=11, tint=IRON)
    for i in range(3):
        b.beam("timber", (1.5 + i * 0.12, 0.4, 0), (1.5 + i * 0.16, 1.3, 1.05), 0.04, 0.04, OAK)
        b.tube("metal", [(1.2 + i * 0.16, 1.3, 0.95), (1.5 + i * 0.16, 1.32, 1.08), (1.8 + i * 0.16, 1.3, 0.95)], [0.01, 0.04, 0.01], 5, STEEL)
    return b


def is_rails():
    """Two metres of mine track."""
    b = Build("is_rails", 1035)
    for x in (-0.75, -0.25, 0.25, 0.75):
        b.box("timber", (x - 0.09, -0.6 + b.rnd.uniform(-0.05, 0.05), -0.06), (x + 0.09, 0.6 + b.rnd.uniform(-0.05, 0.05), 0.05), GREYWOOD, skip="z")
    for s in (-1, 1):
        b.box("metal", (-1.02, s * 0.36 - 0.035, 0.05), (1.02, s * 0.36 + 0.035, 0.12), RUSTED, skip="zxX")
        b.box("railhead", (-1.02, s * 0.36 - 0.025, 0.12), (1.02, s * 0.36 + 0.025, 0.128), skip="zxX")
    return b


# ---------------------------------------------------------------- Caves

def iv_geode():
    """A geode the size of a chapel, split open; its crystals are pure aether and grow toward the light they make."""
    b = Build("iv_geode", 1041)
    b.rnd.seed(41)
    c = Vector((0, 3.4, 3.3))
    n, rings = 26, (( 1.0, 0.0), (0.93, 1.3), (0.74, 2.5), (0.42, 3.2), (0.0, 3.4))
    rx, rz = 5.6, 4.6
    wob = [1 + 0.10 * math.sin(i * 1.9) + b.rnd.uniform(-0.05, 0.05) for i in range(n)]
    def pt(i, k, grow=0.0, y0=0.0):
        a, (f, d) = math.tau * i / n, rings[k]
        w = wob[i % n]
        return Vector((c.x + math.cos(a) * (rx * f + grow) * w, c.y - 2.4 + d * 1.0 + y0 + 0.25 * math.sin(i * 2.7), c.z + math.sin(a) * (rz * f + grow) * w))
    for i in range(n):
        for k in range(len(rings) - 1):          # crystal-lined hollow
            q = [pt(i, k), pt(i + 1, k), pt(i + 1, k + 1), pt(i, k + 1)]
            b.face("stucco", q, b.tone((0.74, 0.52, 0.92), 0.3), Vector((0, -1, 0)), True)
        a, o = pt(i, 0), pt(i, 0, 0.9, 0.3)      # broken rim and outer shell
        a2, o2 = pt(i + 1, 0), pt(i + 1, 0, 0.9, 0.3)
        b.face("stucco", [o, o2, a2, a], b.tone((0.62, 0.58, 0.66), 0.2), Vector((0, -1, 0)), True)
        s, s2 = pt(i, 0, 1.3, 3.6), pt(i + 1, 0, 1.3, 3.6)
        b.face("rock", [o, o2, s2, s], b.tone((0.6, 0.58, 0.56), 0.2), None, True)
    for i in range(64):                          # crystals from the lining toward its middle
        a = b.rnd.uniform(0, math.tau)
        f = b.rnd.uniform(0.35, 0.98)
        d = 3.4 * math.sqrt(max(0.0, 1 - f * f))
        p = Vector((c.x + math.cos(a) * rx * f, c.y - 2.2 + d, c.z + math.sin(a) * rz * f))
        if p.z < 0.1:
            continue
        aim = (c + Vector((0, -2.2, 0)) - p).normalized() + Vector((b.rnd.uniform(-0.35, 0.35), b.rnd.uniform(-0.6, 0.0), b.rnd.uniform(-0.35, 0.35)))
        big = i % 4 == 0
        crystal(b, p, aim, b.rnd.uniform(1.7, 2.9) if big else b.rnd.uniform(0.5, 1.2), b.rnd.uniform(0.22, 0.36) if big else b.rnd.uniform(0.08, 0.16), "aether" if i % 3 else "stucco", WHITE if i % 3 else (0.75, 0.55, 1.0))
    b.light("aetherflood", 0, -0.6, 3.2, 20)
    for i in range(18):
        x = b.rnd.uniform(-6.5, 6.5)
        y = b.rnd.uniform(-1.6, 0.8)
        chunk(b, "rock", (x, y, 0.1), b.rnd.uniform(0.2, 0.55), CRYSTAL_ROCK, 0.7)
        if i % 3 == 0:
            crystal(b, (x, y, 0.1), (b.rnd.uniform(-0.5, 0.5), -0.3, 1), b.rnd.uniform(0.5, 1.1), 0.12)
    return b


def in_growth():
    """Crystals broken through the floor, half mined out: scaffold, picks and a full crate."""
    b = Build("in_growth", 1042)
    for p, d, ln, r in (((0, 1.2, -0.2), (0.1, -0.1, 1), 3.0, 0.42), ((-0.7, 1.0, -0.2), (-0.6, -0.2, 1), 2.1, 0.3), ((0.6, 0.9, -0.2), (0.5, -0.3, 1), 1.8, 0.28), ((0.2, 0.5, -0.2), (0.1, -0.8, 1), 1.2, 0.2), ((-0.3, 1.8, -0.2), (-0.2, 0.3, 1), 2.3, 0.3), ((1.0, 1.6, -0.2), (0.8, 0.2, 1), 1.4, 0.2)):
        crystal(b, p, d, ln, r)
    b.light("aether", 0, 0.0, 1.6, 10)
    for i in range(12):
        a = math.tau * i / 12
        chunk(b, "rock", (math.cos(a) * 1.35, 1.2 + math.sin(a) * 1.0, 0.1), b.rnd.uniform(0.25, 0.5), CRYSTAL_ROCK, 0.6)
    for x in (1.7, 2.9):
        for y in (0.5, 1.8):
            b.beam("timber", (x, y, 0), (x, y, 2.0), 0.09, 0.09, OAK)
    b.box("plank", (1.5, 0.4, 1.3), (3.05, 1.95, 1.38), OAK)
    b.ladder((2.3, -0.1, 0), (2.3, 0.4, 1.7), 0.45, OAK)
    b.box("plank", (-2.7, 0.3, 0), (-1.9, 0.9, 0.45), OAK, skip="Z")
    for i in range(7):
        crystal(b, (-2.6 + (i % 4) * 0.2, 0.45 + (i // 4) * 0.25, 0.25), (b.rnd.uniform(-0.4, 0.4), b.rnd.uniform(-0.4, 0.4), 1), 0.42, 0.07)
    b.beam("timber", (-1.7, 0.1, 0.03), (-1.0, -0.4, 0.05), 0.04, 0.04, OAK)
    b.lamp(2.9, 0.4, 2.0, drop=0.1, size=0.13)
    return b


def in_remains():
    """A great skull and spine coming out of the rock, older than the cave; somebody has been leaving candles."""
    b = Build("in_remains", 1043)
    iv = (0.90, 0.84, 0.70)
    b.tube("bone", [(0, 1.6, 1.0), (0, 0.9, 1.25), (0, 0.2, 1.0), (0, -0.7, 0.62), (0, -1.3, 0.45)], [0.5, 1.0, 0.95, 0.6, 0.35], 12, iv)
    for s in (-1, 1):
        b.tube("bone", [(s * 0.78, -0.1, 1.28), (s * 0.95, -0.22, 1.3)], [0.3, 0.32], 10, (0.10, 0.08, 0.07))
        b.tube("bone", [(s * 0.6, 0.9, 1.7), (s * 1.3, 1.1, 2.4), (s * 1.6, 0.4, 3.1), (s * 1.4, -0.5, 3.3)], [0.24, 0.2, 0.13, 0.02], 8, iv)
        b.tube("bone", [(s * 0.7, 0.7, 0.5), (s * 0.6, -0.4, 0.18), (s * 0.28, -1.25, 0.12)], [0.18, 0.15, 0.1], 8, iv)
        for k in range(6):
            b.tube("bone", [(s * (0.52 - k * 0.05), -0.45 - k * 0.15, 0.52 - k * 0.02), (s * (0.52 - k * 0.05), -0.5 - k * 0.15, 0.26)], [0.06, 0.01], 5, IVORYKEY)
    for i in range(5):
        y, z = 1.7 + i * 0.12, 1.2 + i * 0.4
        x = 0.9 * i * 0.5
        b.tube("bone", [(x - 0.2, y, z), (x + 0.2, y, z + 0.06)], 0.28 - i * 0.02, 8, iv)
        b.tube("bone", [(x, y, z + 0.2), (x + 0.05, y - 0.1, z + 0.62)], [0.1, 0.02], 6, iv)
    for i in range(14):
        a = b.rnd.uniform(-2.7, 2.7)
        chunk(b, "rock", (a, 1.6 + b.rnd.uniform(-0.3, 0.5), b.rnd.uniform(0.1, 0.5)), b.rnd.uniform(0.3, 0.65), (0.62, 0.6, 0.58), 0.7)
    for i in range(11):
        x, y = -1.6 + i * 0.32, -1.55 + 0.35 * math.sin(i * 1.7)
        h = b.rnd.uniform(0.1, 0.28)
        b.cyl("linen", x, y, 0, h, 0.045, sides=6, tint=PAPER)
        b.cyl("glass", x, y, h, h + 0.07, 0.016, 0.002, 5)
    b.light("amber", 0, -1.8, 0.7, 8)
    return b


def in_survey():
    """Cavers' base: rope coils, a chart table, a theodolite, a rope ladder going up into the dark."""
    b = Build("in_survey", 1044)
    b.box("plank", (-1.0, 0.6, 0.78), (0.8, 1.5, 0.84), OAK)
    for x in (-0.9, 0.7):
        for y in (0.7, 1.4):
            b.beam("timber", (x, y, 0), (x, y, 0.78), 0.06, 0.06, OAK)
    b.box("linen", (-0.8, 0.7, 0.84), (0.4, 1.35, 0.85), PAPER)
    for k in range(5):
        b.beam("linen", (-0.7 + k * 0.2, 0.75 + 0.07 * k, 0.853), (-0.45 + k * 0.2, 1.2 - 0.05 * k, 0.853), 0.012, 0.004, (0.3, 0.12, 0.1))
    b.lamp(0.6, 1.0, 1.36, drop=0.02, size=0.13)
    for a in range(3):
        q = math.tau * a / 3
        b.beam("timber", (1.9 + math.cos(q) * 0.45, 0.9 + math.sin(q) * 0.45, 0), (1.9, 0.9, 1.3), 0.045, 0.045, OAK)
    b.cyl("metal", 1.9, 0.9, 1.3, 1.45, 0.12, sides=10, tint=BRASS)
    b.tube("metal", [(1.9, 1.15, 1.6), (1.9, 0.6, 1.65)], [0.05, 0.075], 9, BRASS)
    b.ring("metal", (1.9, 0.9, 1.6), (1, 0, 0), 0.16, 0.03, 14, BRASS)
    for x in (-2.35, -1.95):
        b.tube("sack", [(x, 1.9, 0), (x, 1.95, 2.0), (x, 2.0, 4.2)], 0.025, 5, ROPE)
    for i in range(12):
        b.beam("timber", (-2.4, 1.9, 0.3 + i * 0.33), (-1.9, 1.9, 0.3 + i * 0.33), 0.045, 0.045, OAK)
    for i in range(3):
        b.ring("sack", (2.6, 1.5, 0.08 + i * 0.12), (0, 0, 1), 0.33 - i * 0.02, 0.12, 14, ROPE)
    crates(b, ((-1.6, 0.3, 0.6, 0), (2.7, 0.4, 0.55, 0)))
    bag(b, (-0.9, 0.1, 0), 20, 1.0)
    return b


def in_ropepost():
    """Cavers' stake: iron pin, a turn of rope, a small aether lamp."""
    b = Build("in_ropepost", 1045)
    b.beam("metal", (0, 0, -0.4), (0.05, 0, 1.35), 0.06, 0.06, RUSTED)
    b.ring("sack", (0.03, 0, 1.0), (0, 0, 1), 0.07, 0.06, 8, ROPE)
    b.tube("metal", [(0.05, 0, 1.35), (0.05, -0.2, 1.45), (0.05, -0.32, 1.35)], 0.02, 5, IRON)
    b.lamp(0.05, -0.32, 1.35, "aether", 0.04, 0.1)
    for i in range(5):
        a = math.tau * i / 5
        chunk(b, "rock", (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.06), 0.16, (0.62, 0.6, 0.58))
    return b


# ---------------------------------------------------------------- Underground Sea

def iv_submarine():
    """The Marrow, lost with all hands, or so the notice said: a riveted boat rolled against the rock, her side torn, her lights on."""
    b = Build("iv_submarine", 1051)
    hull, weed = (0.74, 0.82, 0.74), (0.10, 0.22, 0.14)
    with frame(b, Matrix.Translation((0, 3.0, 2.1)) @ Matrix.Rotation(math.radians(-5), 4, "Y") @ Matrix.Rotation(math.radians(11), 4, "X")):
        prof = [(-9.2, 0.15), (-8.6, 0.8), (-7.0, 1.6), (-4.5, 2.1), (0.0, 2.25), (4.0, 2.05), (7.0, 1.3), (9.0, 0.45)]
        n = 20
        P = lambda x, r, i: (x, math.cos(math.tau * i / n) * r, math.sin(math.tau * i / n) * r)
        cuts = [(-9.2, 0.15), (-8.6, 0.8), (-7.0, 1.6), (-4.5, 2.1), (-2.2, 2.2), (0.0, 2.25), (2.0, 2.18), (4.0, 2.05), (7.0, 1.3), (9.0, 0.45)]
        for k, ((xa, ra), (xb, rb)) in enumerate(zip(cuts, cuts[1:])):
            for i in range(n):
                if k == 6 and 9 <= i <= 12:       # the breach, facing the player
                    continue
                m = "rustplate" if (i * 7 + k * 5) % 6 == 0 else "stucco"
                b.face(m, [P(xa, ra, i), P(xb, rb, i), P(xb, rb, i + 1), P(xa, ra, i + 1)][::-1], b.tone(hull if m == "stucco" else (0.9, 0.8, 0.72), 0.12), (1, 0, 0), True)
            b.tube("metal", [(xa - 0.05, 0, 0), (xa + 0.05, 0, 0)], ra + 0.04, 20, RUSTED)
        # Inside the breach.
        b.face("plate", [(1.6, -0.3, -1.6), (4.4, -0.3, -1.6), (4.4, -0.3, 1.8), (1.6, -0.3, 1.8)], DARK)
        for x in (2.2, 3.0, 3.7):
            b.beam("metal", (x, -1.95, -1.0), (x + 0.1, -1.7, 1.2), 0.1, 0.12, RUSTED)
        b.tube("sealight", [(2.4, -0.8, -0.2), (3.6, -0.8, -0.2)], 0.36, 10)
        for i in range(7):                       # torn plate round its edge
            a = math.tau * i / 7
            with frame(b, Matrix.Translation((3.0 + math.cos(a) * 1.15, -2.05, 0.1 + math.sin(a) * 1.2)) @ Matrix.Rotation(-a, 4, "Y")):
                two(b, "rustplate", [(0, 0, -0.45), (0.1, 0, 0.45), (0.55, -0.45, 0.1)], (0.9, 0.8, 0.72), (0, 0, 1))
        for x in (-5.4, -3.6, -1.8, 0.2, 5.2):   # portholes
            r = 2.1 if abs(x) < 4 else 1.88
            p = Vector((x, -r * 0.985 - 0.02, 0.35))
            b.tube("metal", [p + Vector((0, 0.15, 0)), p - Vector((0, 0.1, 0))], 0.36, 14, BRASS)
            b.tube("sealight", [p - Vector((0, 0.08, 0)), p - Vector((0, 0.13, 0))], 0.25, 12)
        # Conning tower, periscope, deck and gun.
        b.box("plank", (-5.0, -0.7, 2.15), (4.6, 0.7, 2.32), GREYWOOD)
        b.tube("stucco", [(-1.0, 0, 2.1), (-1.0, 0, 3.9)], [1.15, 0.95], 14, hull)
        b.ring("metal", (-1.0, 0, 3.9), (0, 0, 1), 0.98, 0.14, 14, BRASS)
        for a in (-120, -90, -60):
            q = math.radians(a)
            p = Vector((-1.0 + math.cos(q) * 1.02, math.sin(q) * 1.02, 3.3))
            o = Vector((math.cos(q), math.sin(q), 0))
            b.tube("sealight", [p, p + o * 0.06], 0.16, 10)
        b.tube("metal", [(-1.3, 0, 3.8), (-1.3, 0, 5.9), (-1.3, -0.35, 5.95)], 0.09, 8, BRASS)
        b.cyl("metal", 2.6, 0, 2.3, 2.9, 0.3, 0.22, 10, IRON)
        b.tube("metal", [(3.3, 0, 3.0), (2.6, 0, 3.05), (0.9, 0, 3.5)], [0.16, 0.16, 0.09], 9, IRON)
        b.rail_guard([(-5.0, -0.65, 2.32), (-2.4, -0.65, 2.32)], 0.8, RUSTED)
        # Screw and rudder at the stern (+X).
        b.tube("metal", [(8.9, 0, 0), (9.7, 0, 0)], [0.3, 0.12], 9, BRASS)
        for i in range(4):
            a = math.tau * i / 4 + 0.4
            v, u = Vector((0, math.cos(a), math.sin(a))), Vector((0.45, -math.sin(a) * 0.35, math.cos(a) * 0.35))
            two(b, "metal", [Vector((9.3, 0, 0)) + v * 0.15 - u * 0.25, Vector((9.3, 0, 0)) + v * 1.15 - u * 0.5, Vector((9.3, 0, 0)) + v * 1.15 + u * 0.5, Vector((9.3, 0, 0)) + v * 0.15 + u * 0.25], BRASS, v)
        two(b, "stucco", [(8.0, 0, 0.6), (9.2, 0, 0.5), (9.4, 0, 2.0), (8.6, 0, 2.0)], hull)
        for i in range(16):                      # weed and shells
            x, a = b.rnd.uniform(-7, 7), b.rnd.uniform(-2.6, -0.5)
            r = 2.1 if abs(x) < 4 else 1.6
            p = (x, math.cos(a) * -r if False else -abs(math.cos(a)) * r, abs(math.sin(a)) * r * (1 if i % 3 else -0.4))
            for k in range(4):
                q = x + (k - 1.5) * 0.12
                ln = b.rnd.uniform(0.5, 1.3)
                two(b, "leaf", [(q - 0.05, p[1] - 0.05, p[2]), (q + 0.05, p[1] - 0.05, p[2]), (q + 0.02, p[1] - 0.12, p[2] - ln)][::-1], b.tone(weed, 0.3), (0, 0, 1))
    b.light("seaflood", 3.6, -3.4, 3.6, 14)
    b.light("seaflood", -4.6, -3.4, 3.8, 14)
    with b.at(0, 3.4):
        m = Mound(10.0, 3.3, 1.0, 17)
        m.skin(b, "stucco", (0.26, 0.27, 0.22), 5, 26, 0.12)
    for i in range(18):
        chunk(b, "rock", (b.rnd.uniform(-9, 9), b.rnd.uniform(0.0, 1.2), 0.15), b.rnd.uniform(0.2, 0.55), (0.6, 0.66, 0.6), 0.6)
    return b


def in_divers():
    """Divers' station: a brass suit on its stand, the hand pump, hoses coiled."""
    b = Build("in_divers", 1052)
    can = (0.62, 0.52, 0.34)
    with b.at(-1.4, 1.1):
        for s in (-1, 1):
            b.tube("sack", [(s * 0.17, 0, 0.12), (s * 0.18, 0, 0.55), (s * 0.13, 0, 0.98)], [0.13, 0.15, 0.17], 9, can)
            b.box("metal", (s * 0.17 - 0.13, -0.22, 0), (s * 0.17 + 0.13, 0.14, 0.14), BLACKIRON)
            b.tube("sack", [(s * 0.3, 0, 1.55), (s * 0.46, -0.05, 1.2), (s * 0.44, -0.15, 0.88)], [0.13, 0.12, 0.09], 8, can)
        b.tube("sack", [(0, 0, 0.9), (0, 0, 1.2), (0, 0, 1.55), (0, 0, 1.68)], [0.27, 0.29, 0.33, 0.2], 12, can)
        dome(b, "metal", 0, 0, [(0.36, 1.58), (0.28, 1.7), (0.3, 1.9), (0.24, 2.1), (0.05, 2.18)], 14, BRASS)
        for a in (-90, -20, 200):
            q = math.radians(a)
            o = Vector((math.cos(q), math.sin(q), 0))
            p = Vector((0, 0, 1.92)) + o * 0.27
            b.tube("metal", [p, p + o * 0.06], 0.12, 10, BRASS)
            b.tube("sealight", [p + o * 0.055, p + o * 0.07], 0.085, 10)
    b.light("sea", -1.4, 0.3, 1.9, 7)
    b.box("timber", (0.3, 0.6, 0), (1.7, 1.5, 0.75), OAK)
    for x in (0.65, 1.35):
        b.cyl("metal", x, 1.05, 0.75, 1.3, 0.16, sides=10, tint=BRASS)
        b.cyl("metal", x, 1.05, 1.3, 1.6, 0.03, sides=6, tint=STEEL)
    b.beam("metal", (0.65, 1.05, 1.6), (1.35, 1.05, 1.45), 0.06, 0.06, IRON)
    ironwheel(b, (1.95, 1.05, 1.0), 0.55, 0.08, (1, 0, 0), BLACKIRON)
    for i in range(4):
        b.ring("hide", (2.6, 0.6, 0.07 + i * 0.1), (0, 0, 1), 0.42 - 0.02 * i, 0.1, 16, (0.22, 0.20, 0.18))
    b.tube("hide", [(1.35, 0.9, 1.2), (0.6, 0.2, 0.06), (-0.4, 0.1, 0.05), (-1.1, 0.7, 0.2), (-1.4, 1.42, 1.6)], 0.04, 6, (0.22, 0.20, 0.18))
    b.box("timber", (-3.0, 2.0, 0), (-2.3, 2.2, 2.1), GREYWOOD)
    b.beam("metal", (-2.8, 1.9, 1.7), (-2.8, 1.8, 0.6), 0.05, 0.05, STEEL)
    b.box("metal", (2.2, 1.7, 0), (3.0, 2.2, 1.9), (0.36, 0.46, 0.42))
    return b


def in_salvage():
    """Salvors' haul: a ship's anchor, a netted heap of crates, a bell, a chest nobody closed."""
    b = Build("in_salvage", 1053)
    with frame(b, Matrix.Translation((-1.9, 1.5, 0.15)) @ Matrix.Rotation(math.radians(-14), 4, "X") @ Matrix.Rotation(math.radians(10), 4, "Y")):
        b.beam("metal", (0, 0, 0.2), (0, 0, 2.7), 0.2, 0.2, RUSTED)
        b.tube("metal", [(-1.0, 0, 0.95), (-0.75, 0, 0.35), (0, 0, 0.1), (0.75, 0, 0.35), (1.0, 0, 0.95)], [0.05, 0.13, 0.17, 0.13, 0.05], 8, RUSTED)
        for s in (-1, 1):
            two(b, "metal", [(s * 1.1, 0, 1.15), (s * 1.2, 0, 0.6), (s * 0.72, 0, 0.72)], RUSTED)
        b.beam("timber", (0, -0.75, 2.35), (0, 0.75, 2.35), 0.17, 0.17, GREYWOOD)
        b.ring("metal", (0, 0, 2.85), (1, 0, 0), 0.2, 0.05, 12, RUSTED)
    chain(b, (-1.9, 0.9, 2.7), (-0.4, 0.2, 0.1), 0.2, 0.05)
    crates(b, ((0.3, 1.5, 0.85, 0), (1.25, 1.55, 0.8, 0), (0.75, 1.5, 0.7, 0.85)))
    drum(b, 2.1, 1.6, 0, (0.45, 0.5, 0.45))
    for i in range(9):                           # net over the heap
        x = -0.1 + i * 0.28
        b.tube("sack", [(x, 1.0, 0.0), (x, 1.02, 0.85), (0.5 + (x - 1) * 0.4, 1.2, 1.6), (x, 2.1, 1.2)], 0.014, 4, ROPE)
    for z, y in ((0.3, 1.0), (0.65, 1.0), (1.05, 1.05), (1.35, 1.12)):
        b.beam("sack", (-0.15, y, z), (2.2, y, z), 0.014, 0.014, ROPE)
    with b.at(0.9, 0.15, 0, -14):
        b.box("timber", (-0.5, -0.32, 0), (0.5, 0.32, 0.45), OAK, skip="Z")
        b.box("metal", (-0.44, -0.26, 0.25), (0.44, 0.26, 0.36), BRASS)
        with frame(b, Matrix.Translation((0, 0.32, 0.45)) @ Matrix.Rotation(math.radians(-70), 4, "X")):
            b.box("timber", (-0.5, -0.64, 0), (0.5, 0, 0.14), OAK)
        for x in (-0.42, 0.42):
            b.box("metal", (x - 0.04, -0.34, 0), (x + 0.04, 0.34, 0.46), BRASS, skip="Zz")
    b.tube("metal", [(2.5, 0.5, 0.0), (2.5, 0.5, 0.1), (2.5, 0.5, 0.5), (2.5, 0.5, 0.65)], [0.4, 0.34, 0.24, 0.08], 14, BRASS)
    b.lamp(-0.6, 1.2, 1.4, drop=0.02, size=0.14)
    b.cyl("timber", -0.6, 1.2, 0, 1.0, 0.09, sides=7, tint=GREYWOOD)
    return b


def in_idol():
    """The drowned city's saint in a niche: a stone figure with a lit globe in its hands, offerings of shell at its feet."""
    b = Build("in_idol", 1054)
    st = (0.44, 0.52, 0.46)
    b.box("cutstone", (-1.9, 0.3, 0), (1.9, 2.3, 0.35), MOSSTONE)
    b.box("cutstone", (-1.5, 0.7, 0.35), (1.5, 2.3, 0.7), MOSSTONE)
    for s in (-1, 1):
        b.tube("stucco", [(s * 1.25, 1.5, 0.7), (s * 1.25, 1.5, 0.85), (s * 1.25, 1.5, 3.3), (s * 1.25, 1.5, 3.5)], [0.32, 0.24, 0.2, 0.34], 12, st)
    arc = [(1.55 * math.cos(math.radians(a)), 3.5 + 0.95 * math.sin(math.radians(a))) for a in range(0, 181, 20)]
    for (xa, za), (xb, zb) in zip(arc, arc[1:]):
        b.beam("stucco", (xa, 1.5, za), (xb, 1.5, zb), 0.5, 0.34, st)
    b.tube("stucco", [(0, 1.5, 0.7), (0, 1.5, 1.2), (0, 1.5, 2.1), (0, 1.5, 2.5), (0, 1.5, 2.65)], [0.55, 0.42, 0.36, 0.34, 0.14], 12, st)
    b.tube("stucco", [(0, 1.45, 2.6), (0, 1.43, 2.85), (0, 1.45, 3.1), (0, 1.5, 3.2)], [0.13, 0.22, 0.2, 0.06], 11, st)
    b.tube("stucco", [(0, 1.62, 2.5), (0, 1.66, 2.95), (0, 1.6, 3.3)], [0.42, 0.34, 0.12], 11, mul(st, 0.85))
    for s in (-1, 1):
        b.tube("stucco", [(s * 0.36, 1.45, 2.4), (s * 0.5, 1.2, 2.0), (s * 0.16, 0.92, 1.9)], [0.13, 0.12, 0.08], 8, st)
    dome(b, "sealight", 0, 0.85, [(0.24 * math.cos(math.radians(a)), 2.05 + 0.24 * math.sin(math.radians(a))) for a in range(-88, 89, 22)], 12, WHITE)
    b.light("sea", 0, 0.3, 2.1, 10)
    for i in range(12):
        x, y = b.rnd.uniform(-1.6, 1.6), b.rnd.uniform(-0.3, 0.25)
        b.tube("bone", [(x - 0.1, y, 0.03), (x, y, 0.1), (x + 0.12, y, 0.02)], [0.02, 0.09, 0.01], 7, b.tone((0.95, 0.82, 0.72), 0.15))
    for i in range(5):
        x = -1.7 + i * 0.85
        for k in range(4):
            q = x + k * 0.1
            two(b, "leaf", [(q - 0.05, 0.28, 0.35), (q + 0.05, 0.28, 0.35), (q + 0.02, 0.2, 0.02)][::-1], (0.10, 0.22, 0.14), (0, 0, 1))
    return b


def in_buoypost():
    """Salvors' way-lamp: a lit float on a chain-hung iron post."""
    b = Build("in_buoypost", 1055)
    b.cyl("metal", 0, 0, -0.4, 0.12, 0.34, 0.26, 10, BLACKIRON)
    b.cyl("metal", 0, 0, 0.1, 1.9, 0.055, sides=7, tint=RUSTED)
    b.tube("metal", [(0, 0, 1.9), (0, -0.2, 2.05), (0, -0.42, 1.95)], 0.035, 6, RUSTED)
    dome(b, "sealight", 0, -0.42, [(0.19 * math.cos(math.radians(a)), 1.62 + 0.19 * math.sin(math.radians(a))) for a in range(-88, 89, 22)], 10, WHITE)
    b.cyl("metal", 0, -0.42, 1.8, 1.92, 0.1, 0.05, 8, BRASS)
    for ax in ((1, 0, 0), (0, 1, 0)):
        b.ring("metal", (0, -0.42, 1.62), ax, 0.2, 0.025, 14, BRASS)
    b.light("sea", 0, -0.5, 1.4, 8)
    return b


TARGETS = {f.__name__: f for f in (iv_vaultdoor, in_cells, in_guardpost, in_surgery, is_drain, iv_furnace, in_hammer, in_casting, in_boilers, is_slag,
                                   iv_engine, in_stacks, in_specimens, in_press, is_carpet, iv_borer, in_winch, in_pump, in_minecamp, is_rails,
                                   iv_geode, in_growth, in_remains, in_survey, in_ropepost, iv_submarine, in_divers, in_salvage, in_idol, in_buoypost)}

if __name__ == "__main__":
    export(TARGETS, lambda n: {"iv": "buildings", "is": "props", "in": "town"}[n[:2]])
