"""Town houses in the styles of the world's peoples, each with its industry showing. Original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_houses.py -- [name ...]
Writes assets/models/doodads/buildings/<name>.glb. Built from building_kit.py; the front faces -Y, z 0 is the
ground, foundations go to FOOT. Textures from building_textures.py and house_textures.py.

  house_victorian   brick terrace house, bay window, chimney pots, steam main
  house_clay        whitewash and red clay tile, arches, balcony, cistern tower
  house_gothic      black stone and steel ribs, spire, gear rose window
  house_norse       tarred timber under tiered shingle roofs, furnace stack
  house_desert      mud plaster, copper dome, wind tower with a turbine
  house_stepped     stone on a stepped platform, painted bands, copper sun-gear
  house_island      stilts, deck and a tall thatch roof, salvaged propeller
  house_hellenic    white walls, columned porch, bronze pipework, sun mirror
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from prop_kit import *  # noqa: E402,F403
from build_buildings import run  # noqa: E402

DARK = (0.30, 0.31, 0.35)        # black stone
TAR = (0.42, 0.36, 0.34)         # tarred timber
LIME = (1.0, 0.97, 0.90)
SAND = (0.86, 0.66, 0.46)
BLUE = (0.22, 0.42, 0.62)
OXBLOOD = (0.62, 0.17, 0.11)
BRONZE = (0.72, 0.50, 0.24)
VERDIGRIS = (0.36, 0.62, 0.54)


# ---------------------------------------------------------------- shared pieces

def arch_line(o, rise, pointed=False, n=4):
    """Curve of an arched head inside opening o, left to right."""
    a, c, top = o[0], o[1], o[3]
    w, mid, zs = (c - a) / 2, (a + c) / 2, top - rise
    left = []
    for i in range(n + 1):
        if pointed:
            t = math.radians(60) * i / n
            left.append((c - 2 * w * math.cos(t), zs + rise * math.sin(t) / math.sin(math.radians(60))))
        else:
            t = math.pi / 2 * i / n
            left.append((mid - w * math.cos(t), zs + rise * math.sin(t)))
    return left + [(2 * mid - x, z) for x, z in left[-2::-1]]


def arch(b, mat, o, rise, trim="cutstone", tint=WHITE, trim_tint=WHITE, pointed=False, reveal=0.22, wide=0.2):
    """Turns the square head of a wall opening into an arch: fills the corners and lays a raised surround."""
    line = arch_line(o, rise, pointed, 3 if pointed else 4)
    m = len(line) // 2
    for i, (p, q) in enumerate(zip(line, line[1:])):
        corner = (o[0], 0, o[3]) if i < m else (o[1], 0, o[3])
        b.face(mat, [corner, (p[0], 0, p[1]), (q[0], 0, q[1])], tint)
        b.face(mat, [(p[0], 0, p[1]), (p[0], reveal, p[1]), (q[0], reveal, q[1]), (q[0], 0, q[1])], tuple(k * 0.45 for k in tint))
    if trim:
        c = Vector(((o[0] + o[1]) / 2, 0, o[3] - rise))
        out = [Vector((x, -0.03, z)) + (Vector((x, 0, z)) - c).normalized() * wide * 0.45 for x, z in line]
        for p, q in zip(out, out[1:]):
            d = (q - p) * 0.06
            b.beam(trim, p - d, q + d, 0.12, wide, trim_tint)
        for x, s in ((o[0], -1), (o[1], 1)):
            b.box(trim, (min(x, x + s * wide * 0.9), -0.09, o[2]), (max(x, x + s * wide * 0.9), 0.03, o[3] - rise + 0.03), trim_tint, skip="Y")


def fill(b, mat, tint, kind, o, kw):
    """What stands in an opening: win, arch and lancet (windows), door, gate and archdoor, or open."""
    kw = dict(kw)
    trim, trim_tint = kw.pop("trim", "cutstone"), kw.pop("trim_tint", WHITE)
    pane = kw.pop("pane", None)
    rise = kw.pop("rise", (o[1] - o[0]) / 2)
    if kind == "win":
        b.window(o, **{"cols": 2, "rows": 3, **kw})
    elif kind in ("arch", "lancet"):
        if pane:
            y = 0.15
            b.face(pane, [(o[0], y, o[2]), (o[1], y, o[2]), (o[1], y, o[3]), (o[0], y, o[3])])
            b.box("metal", ((o[0] + o[1]) / 2 - 0.03, 0.08, o[2]), ((o[0] + o[1]) / 2 + 0.03, y, o[3]), IRON, skip="YzZ")
            for k in range(1, 5):
                z = o[2] + (o[3] - o[2]) * k / 5
                b.box("metal", (o[0], 0.1, z - 0.025), (o[1], y, z + 0.025), IRON, skip="YxX")
            b.box(trim, (o[0] - 0.14, -0.14, o[2] - 0.14), (o[1] + 0.14, 0.05, o[2]), trim_tint, skip="Y")
        else:
            b.window(o, **{"cols": 2, "rows": 4, "lintel": None, **kw})
        arch(b, mat, o, rise * (1.6 if kind == "lancet" else 1), trim, tint, trim_tint, kind == "lancet")
    elif kind in ("door", "gate"):
        b.door(o, **{"leaves": 2 if kind == "gate" else 1, **kw})
    elif kind in ("archdoor", "lancetdoor"):
        lanc = kind == "lancetdoor"
        rise *= 1.4 if lanc else 1
        b.door(o, **{"leaves": 2, "transom": rise, **kw})
        arch(b, mat, o, rise, trim, tint, trim_tint, lanc, wide=0.28)


def storey(b, mat, lo, hi, z0, z1, front=(), right=(), back=(), left=(), tint=WHITE, foot=0.55):
    """Four walls round a rectangle. Each side lists (kind, (x0, x1, z0, z1), options), measured from its left as seen."""
    (x0, y0), (x1, y1) = lo, hi
    for x, y, turn, width, holes in ((x0, y0, 0, x1 - x0, front), (x1, y0, 90, y1 - y0, right), (x1, y1, 180, x1 - x0, back), (x0, y1, -90, y1 - y0, left)):
        with b.at(x, y, 0, turn):
            painted(b, mat, width, z0, z1, [h[1] for h in holes], tint, foot)
            for h in holes:
                fill(b, mat, tint, h[0], h[1], h[2] if len(h) > 2 else {})


def painted(b, mat, width, z0, z1, holes, tint, foot=0.55):
    """Build.wall with a tint."""
    at = len(b.parts.get(mat, []))
    b.wall(mat, width, z0, z1, holes, foot=foot)
    faces = b.parts[mat]
    for i in range(at, len(faces)):
        pts, uv, cols, smooth = faces[i]
        faces[i] = (pts, uv, [tuple(c * t for c, t in zip(k, tint)) for k in cols], smooth)


def hip(b, mat, lo, hi, eave, top, over=0.5, ridge=0.0, tint=WHITE, thick=0.14, trim="metal", trim_tint=IRON):
    """Hipped roof; ridge: half length of the ridge along X (0 gives a pyramid)."""
    (x0, y0), (x1, y1) = lo, hi
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    e = [Vector(p) for p in ((x0 - over, y0 - over, eave), (x1 + over, y0 - over, eave), (x1 + over, y1 + over, eave), (x0 - over, y1 + over, eave))]
    r0, r1 = Vector((cx - ridge, cy, top)), Vector((cx + ridge, cy, top))
    up = Vector((0, 0, thick))
    for i, tips in enumerate(((r1, r0), (r1, r1), (r0, r1), (r0, r0))):
        p, q = e[i], e[(i + 1) % 4]
        t = [p + up, q + up] + [v + up for v in (tips if tips[0] != tips[1] else tips[:1])]
        lows = [tuple(c * 0.8 for c in tint)] * 2
        b.face(mat, t, lows + [tint] * (len(t) - 2), (tips[0] + tips[-1]) / 2 - (p + q) / 2)
        b.face(trim, [p, q, q + up, p + up], trim_tint)
        b.beam(trim, p + up, (r0 if i in (0, 3) else r1) + up, 0.16, 0.14, trim_tint)
    b.face("plank", e[::-1], grey(0.45))
    if ridge:
        b.beam(trim, r0 + up, r1 + up, 0.24, 0.16, trim_tint)


def spire(b, mat, x, y, r, z0, z1, sides=8, tint=WHITE, flare=1.25):
    """Pointed roof on a round or many-sided tower, kicked out at the eaves."""
    rings = ((r * flare, z0), (r * 0.86, z0 + (z1 - z0) * 0.16), (0.03, z1))
    c = [[Vector((x + math.cos(a) * q, y + math.sin(a) * q, z)) for a in (math.tau * (j + 0.5) / sides for j in range(sides))] for q, z in rings]
    for lo, hi in zip(c, c[1:]):
        for j in range(sides):
            k = (j + 1) % sides
            b.face(mat, [lo[j], lo[k], hi[k], hi[j]], tint, hi[j] - lo[j])
    b.face("plank", c[0][::-1], grey(0.4))


def taper(b, mat, lo, hi, z0, z1, batter, tint=WHITE, cap=None):
    """Block whose sides lean in by batter metres."""
    (x0, y0), (x1, y1) = lo, hi
    k = batter
    p = [Vector(v) for v in ((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0))]
    q = [Vector(v) for v in ((x0 + k, y0 + k, z1), (x1 - k, y0 + k, z1), (x1 - k, y1 - k, z1), (x0 + k, y1 - k, z1))]
    for i in range(4):
        j = (i + 1) % 4
        b.face(mat, [p[i], p[j], q[j], q[i]], [tuple(c * 0.7 for c in tint)] * 2 + [tint] * 2)
    b.face(cap or mat, q, tint)


def steps(b, x, y, z, wide, n, mat="stone", tint=WHITE, rise=0.16, run_=0.32):
    """Stairs down from height z toward -Y, the top tread's back at y."""
    for i in range(n):
        b.box(mat, (x - wide / 2, y - run_ * (i + 1), FOOT if i == n - 1 else z - rise * (i + 2) - 0.1), (x + wide / 2, y - run_ * i + 0.02, z - rise * i), tint, skip="z")


def tank(b, x, y, z0, z1, r, mat="plate", tint=WHITE, dome=COPPER, bands=3):
    b.cyl(mat, x, y, z0, z1, r, sides=14, tint=tint)
    b.tube("metal", [(x, y, z1), (x, y, z1 + r * 0.3), (x, y, z1 + r * 0.45)], [r, r * 0.65, r * 0.12], 14, dome)
    for i in range(bands):
        z = z0 + (z1 - z0) * (i + 0.5) / bands
        b.cyl("metal", x, y, z, z + 0.09, r + 0.035, sides=14, tint=BRASS)


def stack(b, x, y, z0, z1, r=0.2, tint=IRON):
    """Flue with a cowl."""
    b.cyl("metal", x, y, z0, z1, r, sides=10, tint=tint)
    b.cyl("metal", x, y, z0 + (z1 - z0) * 0.5, z0 + (z1 - z0) * 0.5 + 0.1, r * 1.15, sides=10, tint=BRASS)
    b.cyl("metal", x, y, z1 - 0.02, z1 + 0.2, r * 0.35, sides=5, tint=IRON)
    b.cyl("metal", x, y, z1 + 0.15, z1 + 0.42, r * 1.9, 0.05, 10, tint)


def balcony(b, x0, x1, y, z, out=1.1, tint=IRON, floor="plank"):
    """Railed balcony on a wall at y, facing -Y, on iron brackets."""
    b.box(floor, (x0, y - out, z - 0.12), (x1, y, z), along=(1, 0, 0))
    b.box("metal", (x0 - 0.04, y - out - 0.05, z - 0.18), (x1 + 0.04, y - out, z + 0.03), tint)
    for x in (x0 + 0.15, (x0 + x1) / 2, x1 - 0.15):
        b.beam("metal", (x, y, z - 0.9), (x, y - out * 0.85, z - 0.15), 0.07, 0.07, tint)
    b.rail_guard([(x0, y, z), (x0, y - out, z), (x1, y - out, z), (x1, y, z)], 0.95, tint)


def fan(b, c, facing, r, blades=6, tint=BRASS):
    """Turbine or propeller: a ring, a hub and pitched blades."""
    c, f = Vector(c), Vector(facing).normalized()
    u = f.orthogonal().normalized()
    v = f.cross(u)
    b.ring("metal", c, f, r * 1.08, r * 0.09, 20, IRON)
    b.tube("metal", [c - f * 0.14, c + f * 0.18, c + f * 0.3], [r * 0.17, r * 0.17, 0.03], 10, tint)
    for i in range(blades):
        a = math.tau * i / blades
        d = u * math.cos(a) + v * math.sin(a)
        s = (d.cross(f) + f * 0.55).normalized() * r * 0.17
        q = [c + d * r * 0.12 - s * 0.5, c + d * r * 0.12 + s * 0.5, c + d * r * 0.95 + s, c + d * r * 0.95 - s]
        e = f * 0.02
        b.face("metal", [p + e for p in q], tint)
        b.face("metal", [p - e for p in q[::-1]], tuple(k * 0.7 for k in tint))


def cog(b, x, y, z, r, tint=BRASS, teeth=16, spokes=6, thick=0.12):
    """Gear upright on a wall, facing -Y."""
    with frame(b, Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")):
        gear(b, r, thick, teeth, spokes, "metal", tint)


def disc(b, mat, x, y, z, r, tint=WHITE, sides=20):
    """Flat round face on a wall, facing -Y."""
    b.face(mat, [(x + math.cos(a) * r, y, z + math.sin(a) * r) for a in (math.tau * i / sides for i in range(sides))], tint)


def footing(b, lo, hi, top, mat="stone", tint=WHITE, out=0.14):
    b.box(mat, (lo[0] - out, lo[1] - out, FOOT), (hi[0] + out, hi[1] + out, top), tint, skip="z")


# ---------------------------------------------------------------- the houses

def house_victorian():
    b = Build("house_victorian", 61)
    hx, hy = 4.4, 4.6
    lo, hi = (-hx, -hy), (hx, hy)
    g0, g1, u1, a1 = 0.75, 4.05, 7.15, 9.75
    footing(b, lo, hi, g0)
    door = (6.0, 7.4, g0, 3.65)
    back = [("win", (1.2, 2.4, z + 0.9, z + 2.6)) for z in (g0, g1, u1 - 0.1)] + [("win", (6.2, 7.4, z + 0.9, z + 2.6)) for z in (g1, u1 - 0.1)] + [("door", (6.2, 7.3, g0, 2.95))]
    storey(b, "brick", lo, hi, g0, g1, [("archdoor", door, {"leaves": 1, "tint": (0.30, 0.42, 0.36)})], [("win", (6.0, 7.2, 1.6, 3.3))], [w for w in back if w[1][3] < g1])
    storey(b, "brick", lo, hi, g1, u1, [("win", (6.05, 7.35, 4.85, 6.6), {"rows": 4})], [], [w for w in back if g1 < w[1][3] < u1], foot=0.85)
    storey(b, "brick", lo, hi, u1, a1, [("arch", (1.5, 2.6, 7.75, 9.35)), ("arch", (3.85, 4.95, 7.75, 9.35)), ("arch", (6.15, 7.25, 7.75, 9.35))], [], [w for w in back if w[1][3] > u1], foot=0.85)
    # Stone bands, quoins and an iron-bracketed cornice.
    for z, h in ((g1 - 0.1, 0.22), (u1 - 0.1, 0.22), (a1 - 0.3, 0.3)):
        b.box("cutstone", (-hx - 0.09, -hy - 0.09, z), (hx + 0.09, hy + 0.09, z + h), grey(0.9))
    for x in (-hx, hx):
        for k in range(18):
            w = 0.42 if k % 2 else 0.28
            z = g0 + 0.49 * k
            b.box("cutstone", (min(x, x - math.copysign(w, x)) - 0.05, -hy - 0.05, z), (max(x, x - math.copysign(w, x)) + 0.05, -hy + 0.3, z + 0.42), grey(0.88), skip="Y")
    for i in range(12):
        x = -hx + 0.35 + i * (2 * hx - 0.7) / 11
        b.box("metal", (x - 0.07, -hy - 0.38, a1 - 0.3), (x + 0.07, -hy, a1), IRON, skip="Y")
    # Canted bay, two floors, with a lead roof.
    x0, d, w = -hx + 0.55, 0.95, 2.0
    side = d * math.sqrt(2)
    for z0, z1, top in ((g0, g1, 3.5), (g1, u1, 6.6)):
        for x, y, turn, width in ((x0, -hy, -45, side), (x0 + d, -hy - d, 0, w), (x0 + d + w, -hy - d, 45, side)):
            with b.at(x, y, 0, turn):
                o = (0.22, width - 0.22, z0 + 0.8, top)
                b.wall("brick", width, z0, z1, [o], foot=0.8)
                b.window(o, 3 if turn == 0 else 1, 4, lintel="cutstone")
    ring = [(x0 - 0.1, -hy), (x0 + d - 0.05, -hy - d - 0.12), (x0 + d + w + 0.05, -hy - d - 0.12), (x0 + 2 * d + w + 0.1, -hy)]
    for z in (g1 - 0.05, u1 - 0.05):
        for p, q in zip(ring, ring[1:]):
            b.beam("cutstone", (*p, z), (*q, z), 0.22, 0.24, grey(0.9))
    tip = [(x0 + d, -hy, u1 + 0.75), (x0 + d + w, -hy, u1 + 0.75)]
    for f in ([(*ring[0], u1), (*ring[1], u1), tip[0]], [(*ring[1], u1), (*ring[2], u1), tip[1], tip[0]], [(*ring[2], u1), (*ring[3], u1), tip[1]]):
        b.face("metal", f, VERDIGRIS)
    b.box("stone", (x0 + d, -hy - d - 0.1, FOOT), (x0 + d + w, -hy, g0), skip="z")
    for s, x in ((-1, x0), (1, x0 + 2 * d + w)):
        p = [(x, -hy, FOOT), (x - s * d, -hy - d, FOOT), (x - s * d, -hy - d, g0), (x, -hy, g0)]
        b.face("stone", p if s < 0 else p[::-1], grey(0.8))
    # Steps and area railings.
    dx = -hx + (door[0] + door[1]) / 2
    steps(b, dx, -hy - 0.1, g0, 2.0, 4, "cutstone", grey(0.95), 0.18)
    for x in (dx - 1.05, dx + 1.05):
        b.rail_guard([(x, -hy - 0.1, g0), (x, -hy - 1.4, 0.05)], 0.95)
        b.cyl("metal", x, -hy - 1.45, 0, 1.25, 0.06, sides=8, tint=IRON)
        b.cyl("metal", x, -hy - 1.45, 1.25, 1.42, 0.1, 0.02, 8, BRASS)
    b.bracket_lamp(dx + 1.25, -hy, 3.5, 0.55)
    # Slate roof with a gabled dormer pair.
    top = 13.4
    b.roof("slate", -hx, hx, -hy, hy, a1, top, 0.35)
    rise = (top - a1) / hy
    for s in (-1, 1):
        b.gable("brick", -hy, hy, a1, top, s * hx, s)
    for cx in (-2.0, 2.0):
        y, z = -hy + 0.75, a1 + 0.5
        o = (0.3, 1.5, z + 0.25, z + 1.65)
        with b.at(cx - 0.9, y):
            b.wall("plank", 1.8, z - 0.2, z + 1.8, [o], foot=0.8)
            b.window(o, 2, 3, sill="timber", lintel=None)
            b.face("plank", [(0, 0, z + 1.8), (1.8, 0, z + 1.8), (0.9, 0, z + 2.7)], grey(0.8))
        far = -hy + (z + 1.8 - a1) / rise
        rf = -hy + (z + 2.7 - a1) / rise
        for s in (-1, 1):
            x = cx + s * 0.9
            p = [(x, y, z - 0.2), (x, far, z + 1.8), (x, y, z + 1.8)]
            b.face("plank", p if s > 0 else p[::-1], grey(0.7))
            l0, l1 = ((x + s * 0.2, far, z + 1.65), (x + s * 0.2, y - 0.25, z + 1.65)), ((cx, rf + 0.1, z + 2.75), (cx, y - 0.25, z + 2.75))
            b.slope("slate", l0[::-1] if s > 0 else l0, l1[::-1] if s > 0 else l1, 0.09)
        b.cyl("metal", cx, y - 0.2, z + 2.8, z + 3.45, 0.05, 0.01, 6, BRASS)
    # Party-wall stacks with rows of pots.
    for s in (-1, 1):
        x = s * (hx - 0.3)
        b.box("brick", (x - 0.42, -1.5, a1 + 0.5), (x + 0.42, 1.5, 14.6), grey(0.85), skip="z")
        b.box("cutstone", (x - 0.52, -1.6, 14.6), (x + 0.52, 1.6, 14.85), grey(0.85))
        b.box("metal", (x - 0.45, -1.53, 13.9), (x + 0.45, 1.53, 14.0), IRON)
        for k in range(4):
            b.cyl("claytile", x, -1.1 + k * 0.73, 14.85, 15.65, 0.2, 0.16, 8, grey(0.9))
            b.cyl("claytile", x, -1.1 + k * 0.73, 15.55, 15.7, 0.21, sides=8, tint=grey(0.7))
    # Steam main: a pressure tank in the side yard feeds a copper riser.
    tx, ty = hx + 1.05, -1.6
    b.box("stone", (hx, ty - 0.95, FOOT), (tx + 0.95, ty + 0.95, 0.25), skip="z")
    tank(b, tx, ty, 0.25, 2.9, 0.75)
    b.gauge(tx, ty - 0.74, 1.75, 0.17)
    valve(b, tx + 0.35, ty - 0.95, 0.95, 0.22)
    rx = hx + 0.16
    b.tube("metal", [(tx, ty, 3.2), (tx, ty, 3.6), (tx - 0.25, ty, 3.8), (rx + 0.2, ty, 3.8), (rx, ty, 4.0), (rx, ty, 10.2), (rx, ty + 0.6, 10.8)], 0.11, 8, COPPER)
    b.flanges((rx, ty, 4.2), (rx, ty, 10.0), 0.11, 5)
    b.tube("metal", [(rx, ty, 6.9), (rx, -hy - 0.16, 6.9), (-hx + 4.8, -hy - 0.16, 6.9)], 0.06, 7, COPPER)
    b.tube("metal", [(-hx - 0.3, -hy - 0.42, a1 - 0.05), (hx + 0.3, -hy - 0.42, a1 - 0.05)], 0.09, 6, IRON)
    b.tube("metal", [(hx - 0.1, -hy - 0.42, a1 - 0.05), (hx - 0.1, -hy - 0.14, a1 - 0.6), (hx - 0.1, -hy - 0.14, 0.1)], 0.065, 6, IRON)
    return b


def house_clay():
    b = Build("house_clay", 62)
    hx, hy = 5.4, 4.3
    lo, hi = (-hx, -hy), (hx, hy)
    g0, g1, u1 = 0.35, 3.75, 6.75
    W = {"trim": "claytile", "trim_tint": (0.95, 0.8, 0.7)}
    footing(b, lo, hi, g0, "rock")
    storey(b, "stucco", lo, hi, g0, g1, [("archdoor", (4.1, 6.3, g0, 3.35), {**W, "tint": (0.75, 0.52, 0.36)}), ("arch", (1.2, 2.7, 1.25, 3.05), W), ("arch", (7.8, 9.3, 1.25, 3.05), W)],
           [("arch", (1.4, 2.6, 1.3, 3.0), W), ("arch", (5.6, 6.8, 1.3, 3.0), W)], [("door", (2.0, 3.2, g0, 2.6)), ("win", (6.4, 7.6, 1.3, 2.7))], [("arch", (2.4, 3.6, 1.3, 3.0), W)], LIME)
    sh = {"sill": "timber", "lintel": "timber"}
    storey(b, "stucco", lo, hi, g1, u1, [("win", (3.9, 5.0, g1 + 0.1, 6.0), {**sh, "rows": 4}), ("win", (5.7, 6.8, g1 + 0.1, 6.0), {**sh, "rows": 4}), ("arch", (1.4, 2.5, 4.6, 6.1), W), ("arch", (8.2, 9.3, 4.6, 6.1), W)],
           [("win", (3.6, 4.8, 4.6, 6.0), sh)], [("win", (2.2, 3.4, 4.6, 6.0), sh), ("win", (7.0, 8.2, 4.6, 6.0), sh)], [("win", (1.6, 2.8, 4.6, 6.0), sh), ("win", (5.4, 6.6, 4.6, 6.0), sh)], LIME, 0.92)
    # Painted dado, worn steps.
    for turn, x, y, w in ((0, -hx, -hy, 2 * hx), (90, hx, -hy, 2 * hy), (-90, -hx, hy, 2 * hy)):
        with b.at(x, y, 0, turn):
            for x0, x1 in ((0, 3.85), (6.55, w)) if turn == 0 else ((0, w),):
                b.box("stucco", (x0 - 0.02, -0.05, g0), (x1 + 0.02, 0.0, g0 + 0.6), (0.62, 0.25, 0.16), skip="Y")
    steps(b, -hx + 5.2, -hy - 0.1, g0, 3.0, 2, "claytile", grey(0.9), 0.17)
    # Beam ends, a balcony with a tiled canopy.
    for i in range(9):
        x = -hx + 0.6 + i * (2 * hx - 1.2) / 8
        b.beam("timber", (x, -hy + 0.1, u1 - 0.35), (x, -hy - 0.5, u1 - 0.35), 0.18, 0.2)
    balcony(b, -hx + 3.2, -hx + 7.5, -hy, g1, 1.25)
    b.slope("claytile", ((-hx + 3.0, -hy - 1.35, 6.05), (-hx + 7.7, -hy - 1.35, 6.05)), ((-hx + 3.0, -hy, 6.6), (-hx + 7.7, -hy, 6.6)), 0.1)
    for x in (-hx + 3.2, -hx + 7.5):
        b.beam("timber", (x, -hy - 1.2, g1), (x, -hy - 1.2, 6.1), 0.13)
    # Clay roof with rolled ridges and eaves tiles.
    hip(b, "claytile", lo, hi, u1, 8.9, 0.6, 1.7, trim="claytile", trim_tint=grey(0.85))
    for i in range(30):
        x = -hx - 0.45 + i * (2 * hx + 0.9) / 29
        b.tube("claytile", [(x, -hy - 0.66, u1 + 0.1), (x, -hy - 0.2, u1 + 0.3)], 0.1, 6, b.tone(WHITE, 0.15))
    # Cistern tower: arches below, a riveted copper tank in the open top.
    tx0, ty0, tx1, ty1 = hx - 3.0, hy - 3.1, hx + 0.35, hy + 0.35
    top = 10.3
    storey(b, "stucco", (tx0, ty0), (tx1, ty1), 6.0, top, [("arch", (0.8, 2.55, 8.0, 9.8), {**W, "cols": 3})], [("arch", (0.8, 2.6, 8.0, 9.8), {**W, "cols": 3})], [("arch", (0.8, 2.55, 8.0, 9.8), {**W, "cols": 3})],
           [("arch", (0.8, 2.6, 8.0, 9.8), {**W, "cols": 3})], LIME, 0.9)
    b.box("stucco", (tx0 - 0.12, ty0 - 0.12, top), (tx1 + 0.12, ty1 + 0.12, top + 0.25), LIME)
    cx, cy = (tx0 + tx1) / 2, (ty0 + ty1) / 2
    for x in (tx0 + 0.25, tx1 - 0.25):
        for y in (ty0 + 0.25, ty1 - 0.25):
            b.girder((x, y, top + 0.2), (x, y, top + 2.9), 0.16)
    tank(b, cx, cy, top + 0.35, top + 2.2, 1.15, "metal", COPPER, COPPER, 3)
    hip(b, "claytile", (tx0, ty0), (tx1, ty1), top + 2.9, top + 4.2, 0.35, trim="claytile", trim_tint=grey(0.85))
    b.cyl("metal", cx, cy, top + 4.2, top + 5.3, 0.04, 0.01, 6, BRASS)
    # Pump house pipe from the tank to the street, with a hand valve and gauge.
    px = hx + 0.17
    b.tube("metal", [(tx1 - 0.3, ty0 + 0.4, top + 0.7), (tx1 + 0.25, ty0 + 0.4, top + 0.7), (tx1 + 0.25, ty0 + 0.4, 7.4), (px, ty0, 7.1), (px, ty0 - 0.3, 6.6), (px, -2.9, 6.4), (px, -2.9, 0.1)], 0.1, 8, COPPER)
    b.flanges((px, -2.9, 0.8), (px, -2.9, 6.0), 0.1, 4)
    valve(b, px + 0.32, -2.9, 1.3, 0.24, facing=(1, 0, 0))
    with b.at(hx, -hy, 0, 90):
        b.gauge(0.75, 0, 1.9)
    stack(b, -hx + 1.4, 1.2, 7.4, 10.1, 0.26)
    b.box("stucco", (-hx + 0.95, 0.75, 7.0), (-hx + 1.85, 1.65, 8.9), LIME, skip="z")
    b.box("claytile", (-hx + 0.85, 0.65, 8.9), (-hx + 1.95, 1.75, 9.05), grey(0.9))
    # Riveted shutters, lamps and pots.
    for x in (1.0, 2.55, 7.8, 9.35):
        b.box("plate", (-hx + x, -hy - 0.07, 4.6), (-hx + x + 0.36, -hy, 5.95), (0.85, 1.15, 1.05), skip="Y")
    b.bracket_lamp(-hx + 3.4, -hy, 3.3, 0.5)
    b.bracket_lamp(-hx + 7.0, -hy, 3.3, 0.5)
    for x in (-hx + 3.4, -hx + 7.0, -hx + 0.6):
        b.tube("claytile", [(x, -hy - 0.65, 0), (x, -hy - 0.65, 0.35), (x, -hy - 0.65, 0.6)], [0.18, 0.32, 0.27], 10)
        tuft(b, x, -hy - 0.65, 0.55, 9, 0.7, (0.34, 0.5, 0.24))
    return b


def house_gothic():
    b = Build("house_gothic", 63)
    hx, hy = 4.2, 5.2
    lo, hi = (-hx, -hy), (hx, hy)
    g0, g1, u1, top = 0.6, 4.5, 8.4, 15.6
    S = {"trim": "cutstone", "trim_tint": (0.42, 0.42, 0.47)}
    L = {**S, "pane": "glass"}
    V = {**S, "pane": "aether"}
    footing(b, lo, hi, g0, "stone", DARK, 0.25)
    storey(b, "stone", lo, hi, g0, g1, [("lancetdoor", (3.1, 5.3, g0, 4.05), {**S, "tint": (0.42, 0.34, 0.36)}), ("lancet", (1.05, 1.95, 1.7, 3.8), L), ("lancet", (6.45, 7.35, 1.7, 3.8), L)],
           [("lancet", (y, y + 0.9, 1.7, 3.8), L) for y in (1.4, 4.75, 8.1)], [("door", (3.6, 4.8, g0, 2.8))], [("lancet", (y, y + 0.9, 1.7, 3.8), L) for y in (1.4, 4.75, 8.1)], DARK)
    storey(b, "stone", lo, hi, g1, u1, [("lancet", (x, x + 1.0, 5.2, 7.9), V if x == 3.7 else L) for x in (1.3, 3.7, 6.1)],
           [("lancet", (y, y + 0.9, 5.3, 7.8), L) for y in (1.4, 4.75, 8.1)], [("lancet", (x, x + 0.9, 5.3, 7.8), L) for x in (2.0, 5.5)], [("lancet", (y, y + 0.9, 5.3, 7.8), L) for y in (1.4, 4.75, 8.1)], DARK, 0.85)
    for z in (g1 - 0.1, u1 - 0.12):
        b.box("cutstone", (-hx - 0.12, -hy - 0.12, z), (hx + 0.12, hy + 0.12, z + 0.24), S["trim_tint"])
    # Steep gable to the street; the roof's ridge runs back from it.
    with b.at(0, 0, 0, 90):
        b.roof("slate", -hy, hy, -hx, hx, u1, top, 0.12, ends="metal")
        for s in (-1, 1):
            b.gable("stone", -hx, hx, u1, top, s * hy, s)
    gf = len(b.parts["stone"])
    for i in range(gf - 2, gf):
        pts, uv, cols, sm = b.parts["stone"][i]
        b.parts["stone"][i] = (pts, uv, [tuple(c * k for c, k in zip(q, DARK)) for q in cols], sm)
    # Rose window: a brass gear over violet glass.
    disc(b, "aether", 0, -hy - 0.05, 10.6, 1.12)
    cog(b, 0, -hy - 0.13, 10.6, 1.4, BRASS, 24, 8, 0.16)
    cog(b, 0, -hy - 0.2, 10.6, 0.55, IRON, 12, 6, 0.1)
    b.light("aether", 0, -hy - 0.9, 10.6, 9)
    # Steel ribs up the gable edge, with crockets.
    for s in (-1, 1):
        for i in range(9):
            t = i / 9
            p = Vector((s * (hx + 0.1) * (1 - t), -hy - 0.2, u1 + 0.25 + (top - u1) * t))
            b.box("metal", (p.x - 0.09, p.y - 0.09, p.z), (p.x + 0.09, p.y + 0.09, p.z + 0.12), IRON)
            b.cyl("metal", p.x, p.y, p.z + 0.12, p.z + 0.42, 0.09, 0.01, 4, IRON)
    b.cyl("metal", 0, -hy, top + 0.1, top + 2.2, 0.1, 0.01, 6, IRON)
    b.ring("metal", (0, -hy, top + 1.0), (0, 1, 0), 0.32, 0.05, 12, BRASS)
    # Stepped buttresses, steel straps, needle caps.
    spots = [(x, -hy, 0, -1) for x in (-hx + 0.1, hx - 0.1)] + [(s * hx, y, s, 0) for s in (-1, 1) for y in (-1.9, 1.5, hy - 0.4)]
    for x, y, nx, ny in spots:
        for out, z0, z1 in ((1.15, FOOT, 3.0), (0.8, 3.0, 6.0), (0.5, 6.0, 8.6)):
            ax, ay = nx * out, ny * out
            w = 0.36
            a = (min(x, x + ax) - (w if ny else 0), min(y, y + ay) - (w if nx else 0))
            c = (max(x, x + ax) + (w if ny else 0), max(y, y + ay) + (w if nx else 0))
            b.box("stone", (*a, z0), (*c, z1), DARK, skip="z")
            b.box("metal", (a[0] - 0.05, a[1] - 0.05, z1 - 0.14), (c[0] + 0.05, c[1] + 0.05, z1 + 0.05), IRON)
        px, py = x + nx * 0.3, y + ny * 0.3
        b.box("stone", (px - 0.28, py - 0.28, 8.6), (px + 0.28, py + 0.28, 9.5), DARK, skip="z")
        spire(b, "metal", px, py, 0.33, 9.5, 11.7, 4, IRON)
    # Eight-sided stair turret on the corner.
    cx, cy, r = hx + 0.55, -hy + 2.6, 1.35
    for j in range(8):
        a0, a1 = math.tau * (j - 0.5) / 8, math.tau * (j + 0.5) / 8
        p, q = Vector((cx + math.cos(a0) * r, cy + math.sin(a0) * r, 0)), Vector((cx + math.cos(a1) * r, cy + math.sin(a1) * r, 0))
        with b.at(p.x, p.y, 0, math.degrees(math.atan2(q.y - p.y, q.x - p.x))):
            w = (q - p).length
            slit = [(w / 2 - 0.2, w / 2 + 0.2, z, z + 1.7) for z in ((2.0, 6.0, 9.3) if j % 2 == 0 else (9.3,))]
            painted(b, "stone", w, FOOT, 11.6, slit, DARK, 0.8)
            for o in slit:
                fill(b, "stone", DARK, "lancet", o, V if o[2] > 9 else L)
    for z in (4.4, 8.3, 11.5):
        b.cyl("metal", cx, cy, z, z + 0.2, r + 0.1, sides=16, tint=IRON)
    spire(b, "slate", cx, cy, r + 0.15, 11.7, 18.6, 8)
    b.cyl("metal", cx, cy, 18.4, 20.0, 0.07, 0.01, 6, BRASS)
    b.light("aether", cx, cy - r - 0.6, 10.2, 8)
    # Portal: a second, deeper arch of steel, steps, violet lamps.
    for k, y in ((1.32, -0.18), (1.55, -0.34)):
        o = (4.2 - k, 4.2 + k, g0, 4.05 + (k - 1.1) * 1.4)
        line = arch_line(o, k * 1.4, True, 6)
        for p, q in zip(line, line[1:]):
            b.beam("metal", (p[0] - hx, -hy + y, p[1]), (q[0] - hx, -hy + y, q[1]), 0.18, 0.16, IRON)
        for x in (o[0], o[1]):
            b.beam("metal", (x - hx, -hy + y, g0 - 0.3), (x - hx, -hy + y, line[0][1]), 0.16, 0.18, IRON)
    steps(b, 0, -hy - 0.1, g0, 3.3, 3, "stone", DARK, 0.2)
    b.bracket_lamp(-2.1, -hy, 4.15, 0.6, "aether")
    b.bracket_lamp(2.1, -hy, 4.15, 0.6, "aether")
    # Flues on the left roof side, tied in with steel.
    for y in (0.2, 1.1, 2.0):
        stack(b, -hx + 0.8, y, 9.0, 14.2 - y * 0.5, 0.24)
    b.beam("metal", (-hx + 0.8, 0.2, 12.4), (-hx + 0.8, 2.0, 12.4), 0.08, 0.08, IRON)
    b.beam("metal", (-hx + 0.8, 1.1, 12.4), (-0.4, 1.1, 14.6), 0.07, 0.07, IRON)
    tank(b, -hx - 1.0, 3.2, FOOT, 2.4, 0.7, "plate", (0.7, 0.7, 0.8), IRON)
    b.tube("metal", [(-hx - 1.0, 3.2, 2.6), (-hx - 1.0, 3.2, 3.2), (-hx - 0.16, 3.2, 3.5), (-hx - 0.16, 3.2, 8.2), (-hx + 0.8, 2.6, 9.4)], 0.1, 8, IRON)
    return b


def house_norse():
    b = Build("house_norse", 64)
    hx, hy = 4.3, 5.2
    lo, hi = (-hx, -hy), (hx, hy)
    g0, g1, top = 0.9, 4.1, 10.6
    P = {"sill": "timber", "lintel": "timber", "rows": 2}
    footing(b, lo, hi, g0, "rock", grey(0.9), 0.35)
    storey(b, "plank", lo, hi, g0, g1, [("door", (3.55, 5.05, g0, 3.3), {"tint": (0.62, 0.28, 0.2)}), ("win", (1.1, 2.3, 1.9, 3.1), P), ("win", (6.3, 7.5, 1.9, 3.1), P)],
           [("win", (y, y + 1.2, 1.9, 3.1), P) for y in (1.6, 4.6, 7.6)], [("win", (2.0, 3.2, 1.9, 3.1), P)], [("win", (y, y + 1.2, 1.9, 3.1), P) for y in (1.6, 4.6)], TAR)
    # Log corners: crossed beam ends.
    for x in (-hx, hx):
        for y in (-hy, hy):
            for k in range(8):
                z = g0 + 0.2 + k * 0.4
                if k % 2:
                    b.beam("timber", (x - math.copysign(0.3, x), y, z), (x + math.copysign(0.45, x), y, z), 0.3, 0.36)
                else:
                    b.beam("timber", (x, y - math.copysign(0.3, y), z), (x, y + math.copysign(0.45, y), z), 0.3, 0.36)

    def tier(x, y0, y1, eave, ridge, over):
        with b.at(0, 0, 0, 90):
            b.roof("shingle", y0, y1, -x, x, eave, ridge, over, 0.2)
    # Skirt roof round the walls, then the steep main roof on a set-back clerestory.
    ix, iy = hx - 1.1, hy - 0.9
    for turn, w, dist, inner in ((0, hx, hy, iy), (90, hy, hx, ix), (180, hx, hy, iy), (270, hy, hx, ix)):
        side = (ix if turn % 180 == 0 else iy)
        with b.at(0, 0, 0, turn):
            b.slope("shingle", ((-w - 0.75, -dist - 0.75, g1 - 0.25), (w + 0.75, -dist - 0.75, g1 - 0.25)), ((-side, -inner, g1 + 1.5), (side, -inner, g1 + 1.5)), 0.14)
    storey(b, "plank", (-ix, -iy), (ix, iy), g1 + 1.0, 6.7, [("win", (x, x + 0.8, 5.8, 6.5), {**P, "rows": 1}) for x in (0.9, 2.8, 4.7)], [("win", (y, y + 0.9, 5.8, 6.5), {**P, "rows": 1}) for y in (1.2, 3.8, 6.4)],
           [], [("win", (y, y + 0.9, 5.8, 6.5), {**P, "rows": 1}) for y in (1.2, 3.8, 6.4)], TAR, 0.8)
    tier(ix, -iy, iy, 6.7, top, 0.6)
    with b.at(0, 0, 0, 90):
        for s in (-1, 1):
            b.gable("plank", -ix, ix, 6.7, top, s * iy, s)
    # Riveted steel sunburst in the gable, crossed beast heads on the ridge.
    disc(b, "glass", 0, -iy - 0.04, 7.75, 0.5)
    cog(b, 0, -iy - 0.1, 7.75, 0.72, BRASS, 14, 6, 0.1)
    for y in (-iy - 0.65, iy + 0.65):
        for s in (-1, 1):
            q = [(s * 0.55, y, top - 0.85), (0, y, top + 0.25), (-s * 0.55, y, top + 1.05), (-s * 1.15, y, top + 1.35), (-s * 1.5, y, top + 1.15)]
            b.tube("timber", q, [0.13, 0.15, 0.13, 0.16, 0.05], 6, (0.8, 0.35, 0.25))
            b.tube("metal", [(-s * 0.95, y, top + 1.3), (-s * 0.85, y, top + 1.65)], [0.05, 0.01], 5, BRASS)
    # Porch on carved posts with its own gable.
    py = -hy - 2.3
    b.box("rock", (-2.3, py - 0.1, FOOT), (2.3, -hy, g0 - 0.15), skip="zY")
    b.box("plank", (-2.3, py - 0.1, g0 - 0.15), (2.3, -hy, g0), TAR, along=(0, 1, 0))
    for x in (-1.95, 1.95):
        b.cyl("timber", x, py + 0.2, g0, 3.5, 0.2, 0.17, 8, (0.95, 0.8, 0.7))
        for z in (g0 + 0.25, 2.1, 3.2):
            b.cyl("metal", x, py + 0.2, z, z + 0.14, 0.24, sides=8, tint=IRON)
    b.beam("timber", (-2.3, py + 0.2, 3.6), (2.3, py + 0.2, 3.6), 0.3, 0.32)
    tier(2.3, py - 0.1, -hy + 0.9, 3.7, 5.9, 0.35)
    with b.at(0, 0, 0, 90):
        b.gable("plank", -2.3, 2.3, 3.7, 5.9, py + 0.1, -1)
    cog(b, 0, py + 0.02, 4.4, 0.42, IRON, 10, 5, 0.1)
    steps(b, 0, py - 0.1, g0, 2.4, 4, "rock", grey(0.95), 0.2)
    b.lamp(-1.5, py + 0.1, 3.45)
    b.lamp(1.5, py + 0.1, 3.45)
    # Furnace house: riveted firebox, tall stack, and a pipe that keeps snow off the eaves.
    fx, fy = hx + 1.15, 1.9
    b.box("rock", (hx, fy - 1.35, FOOT), (fx + 1.1, fy + 1.35, 0.5), skip="z")
    b.box("plate", (hx + 0.2, fy - 1.1, 0.5), (fx + 0.9, fy + 1.1, 2.6), (0.7, 0.7, 0.72))
    with b.at(fx, fy - 1.1):
        b.box("metal", (-0.5, -0.1, 0.8), (0.5, 0.0, 1.6), IRON)
        b.box("molten", (-0.38, -0.12, 0.92), (0.38, -0.1, 1.2))
        b.light("amber", 0, -0.7, 1.1, 5)
    b.cyl("plate", fx, fy, 2.6, 11.4, 0.48, 0.36, 14, (0.6, 0.6, 0.62))
    for z in (3.0, 5.2, 7.4, 9.6, 11.1):
        b.cyl("metal", fx, fy, z, z + 0.14, 0.53 - (z - 2.6) * 0.012, sides=14, tint=IRON)
    b.cyl("metal", fx, fy, 11.35, 11.7, 0.1, sides=6, tint=IRON)
    b.cyl("metal", fx, fy, 11.65, 12.2, 0.85, 0.06, 14, IRON)
    b.beam("metal", (fx, fy, 7.6), (ix, fy, 7.2), 0.08, 0.08, IRON)
    ez = g1 - 0.05
    b.tube("metal", [(fx - 0.5, fy - 1.0, 2.6), (fx - 0.5, fy - 1.3, 3.3), (hx + 0.75, fy - 1.4, ez), (hx + 0.75, -hy - 0.75, ez), (2.5, -hy - 0.75, ez)], 0.09, 8, COPPER)
    b.tube("metal", [(-hx - 0.75, hy, ez), (-hx - 0.75, -hy - 0.75, ez), (-2.5, -hy - 0.75, ez)], 0.09, 8, COPPER)
    # Winter wood along the left wall.
    for k in range(4):
        for i in range(9 - k % 2):
            y = -3.8 + i * 0.36 + (0.18 if k % 2 else 0)
            b.tube("bark", [(-hx - 1.05, y, 0.2 + k * 0.31), (-hx - 0.36, y, 0.2 + k * 0.31)], 0.165, 7, b.tone(WHITE, 0.2), cap_mat="logend")
    return b


def house_desert():
    b = Build("house_desert", 65)
    hx, hy = 5.0, 4.6
    lo, hi = (-hx, -hy), (hx, hy)
    g0, g1, u1 = 0.3, 3.9, 7.2
    T = {"trim": "stucco", "trim_tint": BLUE}
    N = {"trim": "stucco", "trim_tint": tuple(c * 0.85 for c in SAND), "cols": 2, "rows": 3}
    footing(b, lo, hi, g0, "stucco", SAND, 0.2)
    storey(b, "stucco", lo, hi, g0, g1, [("arch", (0.9, 1.6, 1.7, 3.0), N), ("arch", (8.4, 9.1, 1.7, 3.0), N)], [("arch", (y, y + 0.7, 1.7, 3.0), N) for y in (1.6, 4.2, 6.8)],
           [("door", (4.0, 5.2, g0, 2.6))], [("arch", (y, y + 0.7, 1.7, 3.0), N) for y in (2.2, 6.0)], SAND)
    # The upper floor sits back behind a terrace on the right.
    ux = 1.9
    storey(b, "stucco", (-hx, -hy), (ux, hy), g1, u1, [], [("archdoor", (1.4, 2.6, g1 + 0.05, 6.3), {"trim": "stucco", "trim_tint": BLUE, "leaves": 1})],
           [("arch", (2.0, 2.8, 5.0, 6.4), N)], [("arch", (y, y + 0.8, 5.0, 6.4), N) for y in (1.6, 4.4, 7.0)], SAND, 0.95)
    b.box("stucco", (ux, -hy, g1 - 0.1), (hx, hy, g1), tuple(c * 0.9 for c in SAND))

    def parapet(x0, y0, x1, y1, z, h=0.7):
        for p, q in (((x0, y0), (x1, y0 + 0.28)), ((x0, y1 - 0.28), (x1, y1)), ((x0, y0), (x0 + 0.28, y1)), ((x1 - 0.28, y0), (x1, y1))):
            b.box("stucco", (*p, z), (*q, z + h), SAND, skip="z")
        for x in (x0 + 0.14, x1 - 0.14):
            for y in (y0 + 0.14, y1 - 0.14):
                b.tube("stucco", [(x, y, z), (x, y, z + h + 0.3), (x, y, z + h + 0.8)], [0.27, 0.22, 0.03], 8, SAND)
    b.box("stucco", (-hx, -hy, u1 - 0.1), (ux, hy, u1), tuple(c * 0.9 for c in SAND))
    parapet(-hx - 0.05, -hy - 0.05, ux + 0.05, hy + 0.05, u1)
    parapet(ux - 0.2, -hy - 0.05, hx + 0.05, hy + 0.05, g1, 0.85)
    # Beam ends in rows.
    for z, x0, x1 in ((g1 - 0.45, -hx, hx), (u1 - 0.45, -hx, ux)):
        n = round((x1 - x0) / 0.8)
        for i in range(n):
            x = x0 + (i + 0.5) * (x1 - x0) / n
            b.beam("timber", (x, -hy + 0.1, z), (x, -hy - 0.45, z), 0.14, 0.14)
    # Tiled gate block, tall pointed arch, brass-strapped doors.
    gx = 1.75
    with b.at(-gx, -hy - 0.55):
        o = (0.55, 2.95, g0, 3.75)
        painted(b, "stucco", 2 * gx, 0, 5.0, [o], SAND, 0.75)
        fill(b, "stucco", BLUE, "lancetdoor", o, {**T, "tint": (0.42, 0.55, 0.52)})
        for z in (4.05, 4.62):
            b.box("stucco", (0.15, -0.05, z), (2 * gx - 0.15, 0, z + 0.32), BLUE, skip="Y")
        for i in range(9):
            b.box("metal", (0.35 + i * 0.35 - 0.07, -0.08, 4.42), (0.35 + i * 0.35 + 0.07, 0, 4.56), BRASS, skip="Y")
        b.box("stucco", (0, 0, 5.0), (2 * gx, 0.6, 5.3), SAND, skip="z")
        b.face("stucco", [(0, 0.55, 0), (0, 0, 0), (0, 0, 5.0), (0, 0.55, 5.0)], SAND)
        b.face("stucco", [(2 * gx, 0, 0), (2 * gx, 0.55, 0), (2 * gx, 0.55, 5.0), (2 * gx, 0, 5.0)], SAND)
    steps(b, 0, -hy - 0.6, g0, 3.0, 2, "cutstone", (1.0, 0.88, 0.7), 0.15)
    # Latticed timber bay over the street.
    bx0, bx1, bz0, bz1 = -hx + 0.8, -hx + 3.0, 4.6, 6.7
    y = -hy - 0.85
    b.box("glass", (bx0 + 0.1, y + 0.1, bz0 + 0.5), (bx1 - 0.1, -hy, bz1 - 0.2), grey(0.7), skip="YzZ")
    b.box("timber", (bx0, y, bz0), (bx1, -hy, bz0 + 0.55), (1.2, 1.0, 0.85), skip="Y")
    b.box("timber", (bx0 - 0.1, y - 0.1, bz1 - 0.2), (bx1 + 0.1, -hy, bz1), (1.2, 1.0, 0.85), skip="Y")
    for i in range(12):
        x = bx0 + 0.03 + i * (bx1 - bx0 - 0.06) / 11
        b.box("timber", (x - 0.03, y, bz0 + 0.5), (x + 0.03, y + 0.06, bz1 - 0.2), (1.2, 1.0, 0.85), skip="zZ")
    for i in range(5):
        z = bz0 + 0.75 + i * 0.27
        b.box("timber", (bx0, y - 0.01, z), (bx1, y + 0.05, z + 0.05), (1.2, 1.0, 0.85))
        for x in (bx0, bx1 - 0.05):
            b.box("timber", (x, y, z), (x + 0.05, -hy, z + 0.05), (1.2, 1.0, 0.85))
    for x in (bx0 + 0.2, bx1 - 0.2):
        b.beam("timber", (x, -hy, bz0 - 0.7), (x, y + 0.15, bz0), 0.13)
    # Copper dome on a drum, at the back of the upper roof.
    cx, cy = -hx + 2.3, 1.9
    b.cyl("stucco", cx, cy, u1, u1 + 0.9, 1.85, sides=20, tint=SAND)
    b.cyl("metal", cx, cy, u1 + 0.85, u1 + 1.0, 1.95, sides=20, tint=BRASS)
    prof = [(1.85, 0), (1.92, 0.35), (1.8, 0.85), (1.45, 1.4), (0.85, 1.9), (0.3, 2.25), (0.05, 2.6)]
    b.tube("metal", [(cx, cy, u1 + 1.0 + z) for _, z in prof], [r for r, _ in prof], 20, VERDIGRIS)
    for i in range(10):
        a = math.tau * i / 10
        for (r0, z0), (r1, z1) in zip(prof[:-1], prof[1:-1]):
            b.beam("metal", (cx + math.cos(a) * r0, cy + math.sin(a) * r0, u1 + 1.0 + z0), (cx + math.cos(a) * r1, cy + math.sin(a) * r1, u1 + 1.0 + z1), 0.06, 0.06, COPPER)
    b.cyl("metal", cx, cy, u1 + 3.5, u1 + 4.8, 0.05, 0.01, 6, BRASS)
    b.ring("metal", (cx, cy, u1 + 4.2), (0, 1, 0), 0.24, 0.05, 12, BRASS)
    # Wind tower: slotted head, a turbine in the street face.
    wx, wy, w = hx - 1.35, hy - 1.5, 1.15
    taper(b, "stucco", (wx - w - 0.15, wy - w - 0.15), (wx + w + 0.15, wy + w + 0.15), g1, 8.6, 0.15, SAND)
    b.box("stucco", (wx - w - 0.1, wy - w - 0.1, 8.6), (wx + w + 0.1, wy + w + 0.1, 8.85), BLUE)
    for turn in range(4):
        with b.at(wx, wy, 0, turn * 90):
            b.face("metal", [(-w + 0.1, -w + 0.45, 8.8), (w - 0.1, -w + 0.45, 8.8), (w - 0.1, -w + 0.45, 11.0), (-w + 0.1, -w + 0.45, 11.0)], grey(0.06))
            b.box("stucco", (-w, -w, 8.85), (-w + 0.3, -w + 0.3, 11.0), SAND, skip="zZ")
            if turn % 2:
                for i in range(1, 4):
                    x = -w + 2 * w * i / 4
                    b.box("stucco", (x - 0.07, -w, 8.85), (x + 0.07, -w + 0.45, 11.0), SAND, skip="zZ")
            else:
                fan(b, (0, -w + 0.12, 9.92), (0, -1, 0), 0.8, 7)
            for i in range(3):
                b.beam("timber", (-0.7 + i * 0.7, -w + 0.2, 8.2), (-0.7 + i * 0.7, -w - 0.55, 8.2), 0.12)
    b.box("stucco", (wx - w - 0.12, wy - w - 0.12, 11.0), (wx + w + 0.12, wy + w + 0.12, 11.35), SAND)
    # Terrace: awning, condenser jars, copper lines down the tower.
    b.slope("sack", ((ux + 0.1, -hy + 0.2, 6.0), (hx - 0.1, -hy + 0.2, 6.0)), ((ux + 0.1, -0.6, 6.5), (hx - 0.1, -0.6, 6.5)), 0.04, "sack", (0.95, 0.42, 0.28))
    for x in (ux + 0.25, hx - 0.25):
        for yy, z in ((-hy + 0.3, 6.0), (-0.7, 6.5)):
            b.beam("timber", (x, yy, g1), (x, yy, z), 0.1)
    for k in range(3):
        b.cyl("metal", hx - 0.35 + 0.0, 0.35 + k * 0.55, g1 + 0.02, 5.5, 0.22, sides=10, tint=COPPER)
    b.tube("metal", [(hx + 0.14, 0.9, 5.2), (hx + 0.14, 0.9, 0.2)], 0.09, 8, COPPER)
    b.tube("metal", [(hx - 0.35, 0.35, 5.5), (hx - 0.35, 0.35, 5.75), (hx - 0.35, 1.45, 5.75), (hx - 0.35, 2.0, 6.4)], 0.07, 8, COPPER)
    b.tube("metal", [(hx - 0.3, 0.9, 5.2), (hx + 0.14, 0.9, 5.2)], 0.09, 8, COPPER)
    b.flanges((hx + 0.14, 0.9, 0.6), (hx + 0.14, 0.9, 4.6), 0.09, 3)
    b.bracket_lamp(-2.15, -hy, 3.2, 0.7)
    b.bracket_lamp(2.15, -hy, 3.2, 0.7)
    return b


def house_stepped():
    b = Build("house_stepped", 66)
    pale = (0.92, 0.84, 0.72)
    red = OXBLOOD
    # Three-step platform with a broad stair between cheek blocks.
    tiers = ((7.0, 6.2, FOOT, 0.8), (6.2, 5.4, 0.8, 1.6), (5.4, 4.6, 1.6, 2.4))
    for x, y, z0, z1 in tiers:
        taper(b, "cutstone", (-x, -y), (x, y), z0, z1, 0.22 if z0 >= 0 else 0.4, pale)
        k = 0.0 if z0 >= 0 else 0.18
        b.box("stucco", (-x + 0.08 + k, -y + 0.08 + k, z1 - 0.2), (x - 0.08 - k, y - 0.08 - k, z1 + 0.02), red)
    steps(b, 0, -4.7, 2.42, 3.4, 11, "cutstone", pale, 0.22, 0.3)
    for s in (-1, 1):
        for y, z in ((-8.1, 0.75), (-7.1, 1.6), (-6.1, 2.45)):
            b.box("cutstone", (s * 2.1 - 0.4, y, FOOT), (s * 2.1 + 0.4, y + 1.6, z), pale, skip="z")
        # Fire bowls fed by a pipe.
        b.tube("metal", [(s * 2.1, -7.75, 0.75), (s * 2.1, -7.75, 1.0), (s * 2.1, -7.75, 1.3)], [0.16, 0.2, 0.4], 12, COPPER)
        b.cyl("molten", s * 2.1, -7.75, 1.22, 1.32, 0.34, sides=12)
        b.light("amber", s * 2.1, -7.9, 1.7, 7)
    # Walls lean in; the doorway is a stepped opening.
    hx, hy, z0, z1 = 4.7, 3.9, 2.4, 6.0
    W = {"sill": "cutstone", "lintel": "cutstone", "cols": 1, "rows": 2}
    storey(b, "cutstone", (-hx, -hy), (hx, hy), z0, z1, [("gate", (3.7, 5.7, z0, 4.9), {"tint": (0.62, 0.42, 0.3)}), ("win", (1.2, 1.9, 3.5, 4.8), W), ("win", (7.5, 8.2, 3.5, 4.8), W)],
           [("win", (y, y + 0.7, 3.5, 4.8), W) for y in (1.6, 3.55, 5.5)], [("win", (x, x + 0.7, 3.5, 4.8), W) for x in (2.0, 6.7)], [("win", (y, y + 0.7, 3.5, 4.8), W) for y in (1.6, 3.55, 5.5)], pale)
    for x in (-hx, hx):
        for y in (-hy, hy):
            taper(b, "cutstone", (x - 0.55, y - 0.55), (x + 0.55, y + 0.55), z0, z1, 0.12, pale)
    for k in range(3):          # stepped door surround
        w = 1.25 + k * 0.32
        b.box("cutstone", (-w - 0.32, -hy - 0.4 + k * 0.1, z0), (-w, -hy, 5.2 - k * 0.55), pale, skip="Y")
        b.box("cutstone", (w, -hy - 0.4 + k * 0.1, z0), (w + 0.32, -hy, 5.2 - k * 0.55), pale, skip="Y")
    b.box("cutstone", (-1.7, -hy - 0.45, 4.95), (1.7, -hy, 5.4), pale, skip="Y")
    # Cornice: red band with raised stepped frets, heavy slab over it.
    b.box("stucco", (-hx - 0.2, -hy - 0.2, z1), (hx + 0.2, hy + 0.2, z1 + 1.05), red)
    for turn, half, dist in ((0, hx, hy), (90, hy, hx), (180, hx, hy), (270, hy, hx)):
        n = round(2 * half / 1.55)
        with b.at(0, 0, 0, turn):
            for i in range(n):
                x = -half + (i + 0.5) * 2 * half / n
                for k, (w, h) in enumerate(((0.6, 0.22), (0.4, 0.44), (0.2, 0.66))):
                    b.box("cutstone", (x - w, -dist - 0.3 - k * 0.03, z1 + 0.18 + (h - 0.22)), (x + w, -dist - 0.2, z1 + 0.18 + h), pale, skip="Y")
    b.box("cutstone", (-hx - 0.5, -hy - 0.5, z1 + 1.05), (hx + 0.5, hy + 0.5, z1 + 1.45), pale)
    # Upper shrine storey and roof comb.
    ux, uy, v0, v1 = 3.0, 2.3, z1 + 1.45, z1 + 3.9
    storey(b, "stucco", (-ux, -uy), (ux, uy), v0, v1, [("win", (0.6, 1.3, v0 + 0.7, v0 + 1.8), W), ("win", (4.7, 5.4, v0 + 0.7, v0 + 1.8), W)], [("win", (1.95, 2.65, v0 + 0.7, v0 + 1.8), W)], [], [("win", (1.95, 2.65, v0 + 0.7, v0 + 1.8), W)], red, 0.8)
    b.box("cutstone", (-ux - 0.3, -uy - 0.3, v1), (ux + 0.3, uy + 0.3, v1 + 0.4), pale)
    for k in range(4):
        w = 2.7 - k * 0.6
        b.box("cutstone", (-w, 0.2, v1 + 0.4 + k * 0.6), (w, 0.9, v1 + 1.0 + k * 0.6), pale, skip="z")
        b.box("stucco", (-w + 0.2, 0.14, v1 + 0.52 + k * 0.6), (w - 0.2, 0.2, v1 + 0.86 + k * 0.6), BLUE if k % 2 else red, skip="Y")
    # The sun-gear: copper, turning a drive shaft down each side of the door.
    sz = v0 + 1.35
    disc(b, "molten", 0, -uy - 0.1, sz, 0.6)
    cog(b, 0, -uy - 0.24, sz, 1.35, COPPER, 20, 8, 0.2)
    cog(b, 0, -uy - 0.36, sz, 0.66, BRASS, 12, 6, 0.12)
    for i in range(12):
        a = math.tau * i / 12
        d = Vector((math.cos(a), 0, math.sin(a)))
        b.beam("metal", Vector((0, -uy - 0.24, sz)) + d * 1.35, Vector((0, -uy - 0.24, sz)) + d * (1.85 if i % 2 else 1.6), 0.08, 0.12, COPPER)
    b.light("amber", 0, -uy - 1.2, sz, 8)
    for s in (-1, 1):
        b.tube("metal", [(s * 2.05, -hy - 0.62, z0), (s * 2.05, -hy - 0.62, 7.6)], 0.09, 8, COPPER)
        b.flanges((s * 2.05, -hy - 0.62, z0 + 0.3), (s * 2.05, -hy - 0.62, 7.3), 0.09, 4)
        cog(b, s * 2.05, -hy - 0.62, 7.75, 0.42, BRASS, 10, 5, 0.12)
    # Steam vents at the back corners, boiler drum on the lower step.
    for x in (-hx + 0.6, hx - 0.6):
        b.box("cutstone", (x - 0.45, hy - 1.1, z1 + 1.45), (x + 0.45, hy - 0.2, z1 + 2.4), pale, skip="z")
        stack(b, x, hy - 0.65, z1 + 2.4, z1 + 4.4, 0.24, COPPER)
    tank(b, 5.75, 0.6, 1.6, 3.5, 0.55, "metal", COPPER, COPPER)
    b.tube("metal", [(5.75, 0.6, 3.7), (5.75, 0.6, 4.2), (4.86, 0.6, 4.4), (4.86, 0.6, 5.9)], 0.09, 8, COPPER)
    return b


def house_island():
    b = Build("house_island", 67)
    hx, hy, d0, z1, top = 3.6, 4.6, 1.7, 4.3, 10.2
    dx, dy = 5.0, 6.0
    # Steel stilts with timber bearers, cross-braced.
    xs, ys = (-dx + 0.4, 0.0, dx - 0.4), (-dy + 0.4, -1.9, 1.9, dy - 0.4)
    for x in xs:
        for y in ys:
            b.cyl("rustplate", x, y, FOOT, d0 - 0.3, 0.19, sides=10)
            b.cyl("metal", x, y, d0 - 0.5, d0 - 0.3, 0.27, sides=10, tint=IRON)
            b.cyl("rock", x, y, FOOT, 0.12, 0.42, 0.34, 8)
        b.beam("timber", (x, -dy, d0 - 0.22), (x, dy, d0 - 0.22), 0.22, 0.24)
    for x in (-dx + 0.4, dx - 0.4):
        for p, q in zip(ys, ys[1:]):
            b.beam("metal", (x, p, 0.2), (x, q, d0 - 0.4), 0.06, 0.06, IRON)
            b.beam("metal", (x, q, 0.2), (x, p, d0 - 0.4), 0.06, 0.06, IRON)
    b.box("plank", (-dx, -dy, d0 - 0.1), (dx, dy, d0), (1.1, 1.0, 0.9), along=(0, 1, 0))
    P = {"sill": "timber", "lintel": "timber", "rows": 2, "cols": 3}
    storey(b, "plank", (-hx, -hy + 0.9), (hx, hy), d0, z1, [("gate", (2.5, 4.7, d0, 3.95), {"tint": (0.95, 0.42, 0.3)}), ("win", (0.6, 1.9, 2.6, 3.7), P), ("win", (5.3, 6.6, 2.6, 3.7), P)],
           [("win", (y, y + 1.4, 2.6, 3.7), P) for y in (0.8, 3.5, 6.2)], [("win", (2.9, 4.3, 2.6, 3.7), P)], [("win", (y, y + 1.4, 2.6, 3.7), P) for y in (0.8, 3.5, 6.2)], (1.05, 0.92, 0.8), 0.75)
    for x in (-hx, -1.2, 1.2, hx):
        b.box("timber", (x - 0.13, -hy + 0.76, d0), (x + 0.13, -hy + 0.92, z1), (1.1, 0.55, 0.42), skip="Y")
    # Tall thatch, its ridge sweeping out past the eaves at both ends.
    n = 8
    ev = hx + 1.25

    def rim(t):
        """t from -1 to 1 along the ridge: eave and ridge points."""
        ry = t * (hy + 2.5)
        ey = t * (hy + 0.9)
        rz = top + 1.35 * abs(t) ** 2.4
        return ey, ry, rz
    eave = 3.35
    for s in (-1, 1):
        for i in range(n):
            t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
            (e0, r0, z0), (e1, r1, zz1) = rim(t0), rim(t1)
            rows0 = [(s * ev, e0, eave), (s * ev * 0.62, e0 + (r0 - e0) * 0.3, eave + (z0 - eave) * 0.3), (0, r0, z0)]
            rows1 = [(s * ev, e1, eave), (s * ev * 0.62, e1 + (r1 - e1) * 0.3, eave + (zz1 - eave) * 0.3), (0, r1, zz1)]
            for k in range(2):
                q = [rows0[k], rows1[k], rows1[k + 1], rows0[k + 1]]
                u = Vector(rows0[k + 1]) - Vector(rows0[k])
                g = [grey(0.72)] * 2 + [grey(0.95)] * 2 if k == 0 else [grey(0.95)] * 4
                b.face("thatch", q if s > 0 else [q[1], q[0], q[3], q[2]], g, u)
                low = [Vector(p) - Vector((s * 0.12, 0, 0.3)) if p[0] else Vector(p) - Vector((0, 0, 0.42)) for p in q]
                b.face("thatch", [low[1], low[0], low[3], low[2]] if s > 0 else low, grey(0.35), u)
            p, q = Vector(rows0[0]), Vector(rows1[0])
            dn = Vector((-s * 0.12, 0, -0.3))
            f = [p + dn, q + dn, q, p]
            b.face("thatch", f if s > 0 else f[::-1], grey(0.6))
        # Bargeboards, painted red, with a carved end.
        for t in (-1, 1):
            e, r, z = rim(t)
            pts = [Vector((s * (ev + 0.45), e - t * 0.0, eave - 0.45)), Vector((s * ev * 0.62, e + (r - e) * 0.3, eave + (z - eave) * 0.3)), Vector((0, r, z + 0.05))]
            for p, q in zip(pts, pts[1:]):
                b.beam("timber", p + Vector((0, t * 0.05, 0)), q + Vector((0, t * 0.05, 0)), 0.14, 0.42, (1.6, 0.45, 0.32))
    for t in (-1, 1):
        e, r, z = rim(t)
        b.beam("timber", (0, r + t * 0.05, z - 0.5), (0, r + t * 0.35, z + 1.3), 0.26, 0.2, (1.6, 0.45, 0.32))
    for i in range(n):          # ridge roll
        _, r0, z0 = rim(-1 + 2 * i / n)
        _, r1, q1 = rim(-1 + 2 * (i + 1) / n)
        b.tube("thatch", [(0, r0, z0 + 0.05), (0, r1, q1 + 0.05)], 0.26, 7, grey(0.8), cap=False)
        b.cyl("metal", 0, r0 * 0.98, z0 - 0.02, z0 + 0.34, 0.3, sides=8, tint=IRON) if 0 < i else None
    # Gable walls under the thatch.
    for y, s in ((-hy + 0.9, 1), (hy, -1)):
        p = [(-hx, y, z1), (hx, y, z1), (0.35, y, top - 1.0), (-0.35, y, top - 1.0)]
        b.face("plank", p if s > 0 else p[::-1], (0.85, 0.72, 0.6))
    # A salvaged propeller in the front gable, driving the lamps.
    fan(b, (0, -hy + 0.55, 6.4), (0, -1, 0), 1.15, 4, BRONZE)
    b.beam("timber", (-2.3, -hy + 0.75, 5.05), (2.3, -hy + 0.75, 5.05), 0.2, 0.26, (1.6, 0.45, 0.32))
    b.tube("metal", [(0.9, -hy + 0.72, 5.3), (0.9, -hy + 0.72, 4.5), (hx + 0.15, -hy + 0.72, 4.4), (hx + 0.15, -hy + 0.72, 2.6)], 0.06, 7, COPPER)
    # Stair, railings, lamps, a rain tank and a generator on the deck.
    steps(b, 0, -dy, d0, 2.4, 8, "timber", (1.1, 0.95, 0.8), 0.21, 0.34)
    for s in (-1, 1):
        b.rail_guard([(s * 1.3, -dy + 0.06, d0), (s * (dx - 0.06), -dy + 0.06, d0), (s * (dx - 0.06), dy - 0.06, d0)], 0.9)
        b.cyl("timber", s * 1.35, -dy + 0.1, 0, 4.0, 0.13, 0.1, 8, (1.6, 0.45, 0.32))
        b.beam("timber", (s * 1.35, -dy + 0.1, 3.85), (s * 1.35, -dy - 0.6, 4.0), 0.09, 0.09, (1.6, 0.45, 0.32))
        b.lamp(s * 1.35, -dy - 0.5, 3.95)
    tank(b, dx - 0.75, 2.6, d0, d0 + 1.7, 0.55, "rustplate", WHITE, IRON)
    b.box("plate", (-dx + 0.25, 1.4, d0), (-dx + 1.1, 3.2, d0 + 0.95), (0.9, 0.75, 0.6))
    for k in range(4):
        b.box("metal", (-dx + 0.2, 1.55 + k * 0.42, d0 + 0.2), (-dx + 1.14, 1.68 + k * 0.42, d0 + 0.75), IRON)
    b.tube("metal", [(-dx + 0.65, 3.0, d0 + 0.95), (-dx + 0.65, 3.0, d0 + 1.5), (-dx - 0.1, 3.0, d0 + 1.7)], 0.07, 8, RUSTED)
    drum(b, dx - 0.6, 1.4, d0)
    crate(b, -dx + 0.75, -4.4, 0.32, 12, d0)
    return b


def house_hellenic():
    b = Build("house_hellenic", 68)
    hx, hy = 5.2, 4.4
    lo, hi = (-hx, -hy), (hx, hy)
    g0, g1, u1 = 0.75, 4.45, 7.4
    W = {"frame": BLUE, "sill": "cutstone", "lintel": "cutstone"}
    footing(b, (lo[0], lo[1] - 2.6), hi, g0, "cutstone", grey(1.0), 0.1)
    for i in range(3):
        b.box("cutstone", (-hx - 0.45 * (3 - i) + 0.35, -hy - 2.7 - 0.36 * (3 - i), FOOT), (hx + 0.45 * (3 - i) - 0.35, hy, g0 - 0.19 * (3 - i)), grey(1.0), skip="z")
    storey(b, "stucco", lo, hi, g0, g1, [("gate", (4.3, 6.1, g0, 3.65), {"tint": (0.35, 0.62, 0.95)}), ("win", (1.2, 2.4, 1.7, 3.4), W), ("win", (8.0, 9.2, 1.7, 3.4), W)],
           [("win", (y, y + 1.2, 1.7, 3.4), W) for y in (1.4, 3.8, 6.2)], [("door", (4.6, 5.8, g0, 2.9)), ("win", (1.6, 2.8, 1.7, 3.4), W)], [("win", (y, y + 1.2, 1.7, 3.4), W) for y in (1.4, 6.2)], LIME, 0.7)
    # Porch: fluted columns, architrave with bronze discs, pediment.
    py = -hy - 2.25
    for i in range(6):
        x = -hx + 0.55 + i * (2 * hx - 1.1) / 5
        b.box("cutstone", (x - 0.45, py - 0.45, g0), (x + 0.45, py + 0.45, g0 + 0.18), grey(1.05))
        b.tube("cutstone", [(x, py, g0 + 0.18), (x, py, g0 + 1.5), (x, py, g1 - 0.45)], [0.36, 0.35, 0.28], 16, grey(1.05), cap=False)
        for k in range(10):
            a = math.tau * k / 10
            c = Vector((math.cos(a), math.sin(a), 0))
            b.beam("cutstone", Vector((x, py, g0 + 0.2)) + c * 0.36, Vector((x, py, g1 - 0.46)) + c * 0.285, 0.06, 0.06, grey(1.1))
        b.cyl("metal", x, py, g0 + 0.18, g0 + 0.34, 0.41, sides=16, tint=BRONZE)
        b.cyl("cutstone", x, py, g1 - 0.45, g1 - 0.25, 0.29, 0.46, 16, grey(1.05))
        b.box("cutstone", (x - 0.48, py - 0.48, g1 - 0.25), (x + 0.48, py + 0.48, g1 - 0.05), grey(1.05))
    b.box("cutstone", (-hx, py - 0.42, g1 - 0.05), (hx, -hy, g1 + 0.6), grey(1.0))
    for i in range(11):
        x = -hx + 0.5 + i * (2 * hx - 1.0) / 10
        b.tube("metal", [(x, py - 0.42, g1 + 0.27), (x, py - 0.5, g1 + 0.27)], 0.17, 12, BRONZE)
    b.box("cutstone", (-hx - 0.25, py - 0.7, g1 + 0.6), (hx + 0.25, -hy, g1 + 0.8), grey(1.05))
    # Upper floor set back behind a terrace, blue shutters, tiled low roof with its gable to the street.
    vy = -hy + 0.4
    e = g1 + 0.8
    storey(b, "stucco", (-hx + 0.3, vy), (hx - 0.3, hy), g1, u1, [("win", (x, x + 1.1, e + 0.35, u1 - 0.35), W) for x in (1.3, 7.5)] + [("door", (4.2, 5.7, e, u1 - 0.3), {"tint": (0.35, 0.62, 0.95), "leaves": 2})],
           [("win", (y, y + 1.1, e + 0.35, u1 - 0.35), W) for y in (1.4, 5.4)], [("win", (x, x + 1.1, e + 0.35, u1 - 0.35), W) for x in (1.8, 6.9)], [("win", (y, y + 1.1, e + 0.35, u1 - 0.35), W) for y in (1.4, 5.4)], LIME, 0.95)
    for x in (-hx + 1.05, -hx + 2.75, -hx + 7.25, -hx + 8.95):
        b.box("plank", (x, vy - 0.07, e + 0.35), (x + 0.5, vy, u1 - 0.35), (0.4, 0.8, 1.35), skip="Y")
    b.rail_guard([(-hx - 0.1, vy, e), (-hx - 0.1, py - 0.55, e), (hx + 0.1, py - 0.55, e), (hx + 0.1, vy, e)], 0.95, BRONZE)
    b.box("cutstone", (-hx - 0.1, vy - 0.35, u1), (hx + 0.1, hy + 0.35, u1 + 0.4), grey(1.05))
    top = 10.0
    with b.at(0, 0, 0, 90):
        b.roof("claytile", vy - 0.2, hy + 0.2, -hx, hx, u1 + 0.4, top, 0.3, ends="cutstone")
        for s, y in ((-1, vy - 0.1), (1, hy + 0.1)):
            b.gable("stucco", -hx, hx, u1 + 0.4, top, y, s)
    cog(b, 0, vy - 0.22, u1 + 1.35, 0.78, BRONZE, 18, 6, 0.16)
    cog(b, -1.35, vy - 0.18, u1 + 0.98, 0.45, BRASS, 11, 5, 0.12)
    cog(b, 1.35, vy - 0.18, u1 + 0.98, 0.45, BRASS, 11, 5, 0.12)
    for x, z in ((0, top + 0.2), (-hx - 0.1, u1 + 0.45), (hx + 0.1, u1 + 0.45)):
        b.tube("metal", [(x, vy - 0.35, z), (x, vy - 0.35, z + 0.35), (x, vy - 0.35, z + 0.95)], [0.2, 0.28, 0.02], 8, BRONZE)
    # Sun mirror on a tracking mount, feeding a bronze boiler.
    mx, my = 2.6, 1.8
    b.cyl("metal", mx, my, 8.4, 11.2, 0.14, sides=8, tint=IRON)
    for a in (0, 120, 240):
        b.beam("metal", (mx, my, 10.4), (mx + math.cos(math.radians(a)) * 0.9, my + math.sin(math.radians(a)) * 0.9, 8.7), 0.07, 0.07, IRON)
    with frame(b, Matrix.Translation((mx, my, 11.7)) @ Matrix.Rotation(math.radians(52), 4, "X")):
        rings = ((0.0, 0.0), (0.55, 0.07), (1.1, 0.28), (1.55, 0.58))
        sides = 16
        pt = [[Vector((math.cos(math.tau * j / sides) * r, math.sin(math.tau * j / sides) * r, z)) for j in range(sides)] for r, z in rings]
        for k in range(3):
            for j in range(sides):
                q = (j + 1) % sides
                f = [pt[k][j], pt[k + 1][j], pt[k + 1][q], pt[k][q]] if k else [pt[0][0], pt[1][j], pt[1][q]]
                b.face("metal", f, (1.25, 1.1, 0.75))
                b.face("metal", [v - Vector((0, 0, 0.04)) for v in f[::-1]], IRON)
        b.ring("metal", (0, 0, 0.58), (0, 0, 1), 1.6, 0.08, 20, BRONZE)
        for a in (0.5, 2.6, 4.7):
            b.beam("metal", (math.cos(a) * 1.5, math.sin(a) * 1.5, 0.58), (0, 0, 1.5), 0.04, 0.04, IRON)
        b.cyl("metal", 0, 0, 1.4, 1.7, 0.16, sides=8, tint=COPPER)
    tank(b, hx + 0.85, 1.6, FOOT, 2.7, 0.65, "metal", BRONZE, COPPER)
    b.gauge(hx + 0.85, 0.96, 1.7, 0.15)
    px = hx + 0.15
    b.tube("metal", [(hx + 0.85, 1.6, 2.95), (hx + 0.85, 1.6, 3.4), (px, 1.6, 3.7), (px, 1.6, 7.0), (px + 0.5, 1.6, 7.6), (px + 0.5, 1.6, 8.3), (3.6, 1.6, 9.3), (mx + 0.15, my, 9.6)], 0.1, 8, BRONZE)
    b.flanges((px, 1.6, 3.9), (px, 1.6, 6.8), 0.1, 4, BRASS)
    # Lamps and oil jars on the porch.
    for x in (-2.9, 2.9):
        b.lamp(x, py + 0.9, g1 - 0.05)
    for x in (-hx + 0.55, -hx + 1.15, hx - 0.6):
        b.tube("claytile", [(x, -hy - 0.5, g0), (x, -hy - 0.5, g0 + 0.45), (x, -hy - 0.5, g0 + 0.8), (x, -hy - 0.5, g0 + 0.95)], [0.1, 0.27, 0.1, 0.15], 10)
    return b


def crate(b, x, y, s, turn, z=0.0):
    from build_buildings import crate as plain
    plain(b, x, y, s, turn, z)


if __name__ == "__main__":
    run({f.__name__: f for f in (house_victorian, house_clay, house_gothic, house_norse, house_desert, house_stepped, house_island, house_hellenic)})
