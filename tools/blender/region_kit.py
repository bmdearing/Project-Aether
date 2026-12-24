"""Parts for the regional town buildings (build_regions.py): whole walls from a line of text, roofs over any plan,
open arcades, columns, domes, thatch, hearths.

Metres, Z up, front to -Y. A Style says what a people builds with; mass() stands up a block in it. Each floor's
openings are a line of marks spread evenly along the wall: w window, D front door, d plain door, G cart gate,
S shop window, v vent, . bare wall.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from town_kit import *  # noqa: E402,F403

WOOD = (0.62, 0.56, 0.52)


class Style:
    def __init__(self, wall, tint, win="win", wo=None, ow=1.1, sill=0.9, head=0.65, door="door", do=None, dw=1.3, dh=2.7,
                 base="stone", base_tint=WHITE, out=0.14, g0=0.4):
        self.wall, self.tint, self.win, self.wo, self.ow, self.sill, self.head = wall, tint, win, wo or {}, ow, sill, head
        self.door, self.do, self.dw, self.dh = door, do or {}, dw, dh
        self.base, self.base_tint, self.out, self.g0 = base, base_tint, out, g0


def holes(S, w, z0, z1, text):
    marks = text.split()
    cell = w / max(len(marks), 1)
    got = []
    for i, m in enumerate(marks):
        c = (i + 0.5) * cell

        def at(wide, lo, hi):
            return (c - wide / 2, c + wide / 2, lo, min(hi, z1 - 0.2))
        if m == "w":
            got.append((S.win, at(min(S.ow, cell - 0.4), z0 + S.sill, z1 - S.head), S.wo))
        elif m == "D":
            got.append((S.door, at(S.dw, z0, z0 + S.dh), S.do))
        elif m == "d":
            got.append(("door", at(1.05, z0, z0 + 2.2), {}))
        elif m == "G":
            got.append(("gate", at(min(cell - 0.5, 3.0), z0, z0 + 3.1), {"tint": S.do.get("tint", (0.6, 0.5, 0.42))}))
        elif m == "S":
            got.append(("win", at(cell - 0.6, z0 + 0.8, z0 + 2.75), {"cols": max(2, round(cell / 0.8)), "rows": 3, "sill": "timber", "lintel": "timber"}))
        elif m == "v":
            got.append(("win", at(0.7, z1 - 1.1, z1 - 0.5), {"cols": 2, "rows": 1, "lintel": None}))
    return got


def mass(b, S, x0, y0, x1, y1, z0, floors, front, side="w", back="w", left=None, right=None, tint=None, wall=None, foot=True, shade=0.92):
    """A block of floors (heights). front, side and back: one line for every floor, or a list. side and back marks repeat
    to suit the length. Returns the height of the wall top."""
    tint, wall = tint or S.tint, wall or S.wall
    if foot:
        footing(b, (x0, y0), (x1, y1), z0, S.base, S.base_tint, S.out)
    left, right = left if left is not None else side, right if right is not None else side
    z = z0
    for k, h in enumerate(floors):
        def line(v, length):
            t = v if isinstance(v, str) else v[min(k, len(v) - 1)]
            return " ".join([t] * max(1, round(length / 3.0))) if len(t) == 1 and t != "D" else t
        f = front if isinstance(front, str) else front[min(k, len(front) - 1)]
        storey(b, wall, (x0, y0), (x1, y1), z, z + h, holes(S, x1 - x0, z, z + h, f), holes(S, y1 - y0, z, z + h, line(right, y1 - y0)),
               holes(S, x1 - x0, z, z + h, line(back, x1 - x0)), holes(S, y1 - y0, z, z + h, line(left, y1 - y0)), tint, 0.55 if k == 0 else shade)
        z += h
    return z


# ---------------------------------------------------------------- roofs over any plan

def hipped(b, mat, x0, y0, x1, y1, eave, top, over=0.5, tint=WHITE, trim="metal", trim_tint=IRON):
    """Hipped roof whose ridge follows the longer side."""
    w, d = x1 - x0, y1 - y0
    if w >= d:
        hip(b, mat, (x0, y0), (x1, y1), eave, top, over, (w - d) / 2, tint, trim=trim, trim_tint=trim_tint)
    else:
        with b.at(0, 0, 0, 90):
            hip(b, mat, (y0, -x1), (y1, -x0), eave, top, over, (d - w) / 2, tint, trim=trim, trim_tint=trim_tint)


def gabled(b, mat, x0, y0, x1, y1, eave, ridge, wall, wall_tint=WHITE, tint=WHITE, street=True, ox=0.35, oy=0.4):
    """Gable roof with its walls. street: a gable faces the street; otherwise the slope does."""
    with b.at(0, 0, 0, 90 if street else 0):
        a = (y0, y1, -x1, -x0) if street else (x0, x1, y0, y1)
        saddle(b, mat, *a, eave, ridge, ox, oy, tint)
        ends(b, wall, *a, eave, ridge, wall_tint)


def parapet(b, mat, tint, x0, y0, x1, y1, z, h=0.7, cones=True, cap=None, t=0.28):
    """Flat roof behind a low wall, with rounded horns on its corners."""
    b.face(mat, [(x0, y0, z + 0.04), (x1, y0, z + 0.04), (x1, y1, z + 0.04), (x0, y1, z + 0.04)], mul(tint, 0.85))
    for p, q in (((x0, y0), (x1, y0 + t)), ((x0, y1 - t), (x1, y1)), ((x0, y0 + t), (x0 + t, y1 - t)), ((x1 - t, y0 + t), (x1, y1 - t))):
        b.box(mat, (*p, z), (*q, z + h), tint, skip="z", spread=0.0)
        if cap:
            b.box("cutstone", (p[0] - 0.07, p[1] - 0.07, z + h), (q[0] + 0.07, q[1] + 0.07, z + h + 0.12), cap)
    if cones:
        for x in (x0 + t / 2, x1 - t / 2):
            for y in (y0 + t / 2, y1 - t / 2):
                b.tube(mat, [(x, y, z), (x, y, z + h + 0.3), (x, y, z + h + 0.8)], [t * 0.95, t * 0.8, 0.03], 8, tint)


def dome(b, x, y, z, r, mat="metal", tint=VERDIGRIS, rib=COPPER, sides=20, tip=True, ribs=10):
    prof = [(1.0, 0), (1.04, 0.19), (0.97, 0.46), (0.78, 0.76), (0.46, 1.03), (0.16, 1.22), (0.03, 1.4)]
    lathe(b, mat, x, y, [(q * r, z + h * r) for q, h in prof], sides, tint)
    for i in range(ribs if rib else 0):
        a = math.tau * i / ribs
        for (r0, z0), (r1, z1) in zip(prof[:-1], prof[1:-1]):
            b.beam("metal", (x + math.cos(a) * r0 * r, y + math.sin(a) * r0 * r, z + z0 * r), (x + math.cos(a) * r1 * r, y + math.sin(a) * r1 * r, z + z1 * r), 0.06, 0.06, rib)
    if tip:
        b.cyl("metal", x, y, z + 1.35 * r, z + 1.35 * r + 1.1, 0.05, 0.01, 6, BRASS)
        b.ring("metal", (x, y, z + 1.35 * r + 0.65), (0, 1, 0), 0.24, 0.05, 12, BRASS)


def thatch(b, hx, hy, eave, top, over=1.2, reach=1.6, sweep=1.3, tint=WHITE, paint=(1.6, 0.45, 0.32), n=8, mat="thatch", bands=True, thick=0.3):
    """Tall roof, gable to the street, its ridge sweeping up and out past the eaves at both ends."""
    ev = hx + over

    def rim(t):
        return t * (hy + 0.9), t * (hy + 0.9 + reach), top + sweep * abs(t) ** 2.4

    def points(s, t):
        e, r, z = rim(t)
        return [Vector((s * ev, e, eave)), Vector((s * ev * 0.62, e + (r - e) * 0.3, eave + (z - eave) * 0.3)), Vector((0, r, z))]
    for s in (-1, 1):
        for i in range(n):
            p0, p1 = points(s, -1 + 2 * i / n), points(s, -1 + 2 * (i + 1) / n)
            for k in range(2):
                q = [p0[k], p1[k], p1[k + 1], p0[k + 1]]
                u = p0[k + 1] - p0[k]
                g = [mul(tint, v) for v in ((0.72, 0.72, 0.95, 0.95) if k == 0 else (0.95,) * 4)]
                b.face(mat, q if s > 0 else [q[1], q[0], q[3], q[2]], g, u)
                low = [p - Vector((s * 0.12, 0, thick)) if p.x else p - Vector((0, 0, thick * 1.4)) for p in q]
                b.face(mat, [low[1], low[0], low[3], low[2]] if s > 0 else low, grey(0.35), u)
            dn = Vector((-s * 0.12, 0, -thick))
            f = [p0[0] + dn, p1[0] + dn, p1[0], p0[0]]
            b.face(mat, f if s > 0 else f[::-1], mul(tint, 0.6))
        for t in (-1, 1):
            pts = points(s, t)
            pts[0] += Vector((s * 0.4, 0, -0.4))
            for p, q in zip(pts, pts[1:]):
                b.beam("timber", p + Vector((0, t * 0.05, 0)), q + Vector((0, t * 0.05, 0)), 0.14, 0.4, paint)
    for t in (-1, 1):
        _, r, z = rim(t)
        b.beam("timber", (0, r + t * 0.05, z - 0.5), (0, r + t * 0.35, z + 1.2), 0.26, 0.2, paint)
    for i in range(n):
        _, r0, z0 = rim(-1 + 2 * i / n)
        _, r1, z1 = rim(-1 + 2 * (i + 1) / n)
        b.tube(mat, [(0, r0, z0 + 0.05), (0, r1, z1 + 0.05)], 0.26, 7, mul(tint, 0.8), cap=False)
        if i and bands:
            b.cyl("metal", 0, r0 * 0.98, z0 - 0.02, z0 + 0.34, 0.3, sides=8, tint=IRON)


def thatch_gables(b, mat, hx, y0, y1, z, eave, top, over=1.2, tint=WHITE):
    """End walls that fill the space under a thatch()."""
    # The roof is steeper above its knee, 0.62 of the way in and 0.3 of the way up.
    ev = hx + over
    knee = eave + (top - eave) * 0.3
    if hx > ev * 0.62:
        side = eave + (ev - hx) / (ev * 0.38) * (knee - eave) - 0.35
        half = [(hx, z), (hx, max(side, z)), (ev * 0.62, knee - 0.35)]
    else:
        half = [(hx, z), (hx, top - (top - knee) * hx / (ev * 0.62) - 0.45)]
    pts = half + [(0.12, top - 0.75)]
    pts += [(-x, h) for x, h in pts[::-1]]
    for y, s in ((y0, 1), (y1, -1)):
        f = [(x, y, h) for x, h in pts]
        b.face(mat, f if s > 0 else f[::-1], tint)


# ---------------------------------------------------------------- open fronts

def screen(b, mat, tint, x0, x1, y, z0, z1, n, pier=0.5, top=0.45, t=0.4, pointed=False, trim="cutstone", trim_tint=WHITE, turn=0, at=(0, 0), rise=None):
    """Wall standing free, cut by n open arches from the floor up; seen from both sides."""
    w = x1 - x0
    cell = (w - pier) / n
    os_ = [(pier + i * cell, (i + 1) * cell, z0 + 0.001, z1 - top) for i in range(n)]
    with b.at(at[0], at[1], 0, turn):
        for x, yy, spin in ((x0, y, 0), (x1, y + t, 180)):
            with b.at(x, yy, 0, spin):
                k0 = len(b.parts.get(mat, []))
                b.wall(mat, w, z0, z1, os_, reveal=t / 2, foot=0.7)
                fs = b.parts[mat]
                for i in range(k0, len(fs)):
                    p, uv, cols, sm = fs[i]
                    fs[i] = (p, uv, [tuple(c * q for c, q in zip(k, tint)) for k in cols], sm)
                for o in os_:
                    arch(b, mat, o, rise or (o[1] - o[0]) / 2 * (1.5 if pointed else 1), trim, tint, trim_tint, pointed, t / 2, 0.22)
        for x, s in ((x0, -1), (x1, 1)):
            f = [(x, y, z0), (x, y + t, z0), (x, y + t, z1), (x, y, z1)]
            b.face(mat, f if s > 0 else f[::-1], mul(tint, 0.9))
        b.face(mat, [(x0, y, z1), (x1, y, z1), (x1, y + t, z1), (x0, y + t, z1)], tint)


def shell(b, mat, tint, x0, y0, x1, y1, z0, z1, sides="xXY", t=0.35):
    """Thick walls on some sides of an open workshop."""
    if "Y" in sides:
        b.box(mat, (x0, y1 - t, z0), (x1, y1, z1), tint, skip="z")
    if "x" in sides:
        b.box(mat, (x0, y0, z0), (x0 + t, y1 - t, z1), tint, skip="z")
    if "X" in sides:
        b.box(mat, (x1 - t, y0, z0), (x1, y1 - t, z1), tint, skip="z")


def column(b, x, y, z0, z1, r=0.34, tint=grey(1.05), band=BRONZE, flutes=8):
    b.box("cutstone", (x - r * 1.3, y - r * 1.3, z0), (x + r * 1.3, y + r * 1.3, z0 + 0.18), tint)
    lathe(b, "cutstone", x, y, [(r, z0 + 0.18), (r * 0.97, z0 + (z1 - z0) * 0.4), (r * 0.8, z1 - 0.42)], 12, tint)
    for k in range(flutes):
        a = math.tau * k / flutes
        c = Vector((math.cos(a), math.sin(a), 0))
        b.beam("cutstone", Vector((x, y, z0 + 0.2)) + c * r, Vector((x, y, z1 - 0.43)) + c * r * 0.81, 0.06, 0.06, tint)
    if band:
        b.cyl("metal", x, y, z0 + 0.18, z0 + 0.32, r * 1.14, sides=12, tint=band)
    b.cyl("cutstone", x, y, z1 - 0.42, z1 - 0.22, r * 0.82, r * 1.3, 12, tint)
    b.box("cutstone", (x - r * 1.35, y - r * 1.35, z1 - 0.22), (x + r * 1.35, y + r * 1.35, z1), tint)


def post(b, x, y, z0, z1, r=0.17, tint=(0.95, 0.8, 0.7), bands=2):
    """Turned timber post in iron collars."""
    b.cyl("timber", x, y, z0, z1, r, r * 0.88, 8, tint)
    for i in range(bands):
        z = z0 + 0.2 + (z1 - z0 - 0.5) * i / max(bands - 1, 1)
        b.cyl("metal", x, y, z, z + 0.12, r * 1.2, sides=8, tint=IRON)


# ---------------------------------------------------------------- trades and fittings

def hearth(b, x, y, z, mat="rock", tint=WHITE, w=1.2):
    """Raised fire with coals; its hood or stack is the building's own."""
    b.box(mat, (x - w, y - 0.8, z), (x + w, y + 0.8, z + 0.85), tint, skip="z")
    b.box("molten", (x - w + 0.35, y - 0.5, z + 0.85), (x + w - 0.35, y + 0.5, z + 0.95), skip="z")
    for _ in range(12):
        chunk(b, "ore", (x + b.rnd.uniform(0.4 - w, w - 0.4), y + b.rnd.uniform(-0.45, 0.45), z + 0.95), b.rnd.uniform(0.07, 0.12), (0.3, 0.28, 0.28))
    b.light("amber", x, y - 0.9, z + 1.5, 7)


def anvil(b, x, y, z):
    b.cyl("bark", x, y, z, z + 0.55, 0.36, sides=10)
    b.box("metal", (x - 0.22, y - 0.15, z + 0.55), (x + 0.22, y + 0.15, z + 0.75), IRON)
    b.box("metal", (x - 0.45, y - 0.2, z + 0.75), (x + 0.45, y + 0.2, z + 0.97), IRON)
    b.tube("metal", [(x - 0.45, y, z + 0.88), (x - 0.8, y, z + 0.94)], [0.12, 0.03], 8, IRON)


def trough(b, x, y, z, w=1.3):
    b.box("timber", (x - w / 2, y - 0.4, z), (x + w / 2, y + 0.4, z + 0.65), WOOD, skip="Z")
    b.face("metal", [(x - w / 2 + 0.08, y - 0.32, z + 0.6), (x + w / 2 - 0.08, y - 0.32, z + 0.6), (x + w / 2 - 0.08, y + 0.32, z + 0.6), (x - w / 2 + 0.08, y + 0.32, z + 0.6)], (0.1, 0.12, 0.14))


def fire_bowl(b, x, y, z, r=0.45, tint=COPPER, reach=8):
    lathe(b, "metal", x, y, [(r * 0.35, z), (r * 0.45, z + 0.2), (r, z + 0.55), (r * 1.05, z + 0.62)], 12, tint)
    b.cyl("molten", x, y, z + 0.45, z + 0.58, r * 0.88, sides=12)
    for i in range(5):
        a = math.tau * i / 5
        crystal(b, "molten", (x + math.cos(a) * r * 0.4, y + math.sin(a) * r * 0.4, z + 0.55), (math.cos(a) * 0.25, math.sin(a) * 0.25, 1), r * 0.2, r * 1.1)
    b.light("amber", x, y, z + 1.0, reach)


def pool(b, r, z, sides=16):
    b.face("water", [(r * math.cos(math.tau * i / sides), r * math.sin(math.tau * i / sides), z) for i in range(sides)], (0.0, 1.0, 1.0))


def riser(b, x, y, z0, z1, r=0.09, tint=COPPER, joints=4):
    b.tube("metal", [(x, y, z0), (x, y, z1)], r, 8, tint)
    b.flanges((x, y, z0 + 0.3), (x, y, z1 - 0.3), r, joints)


def jars(b, spots, z, tint=WHITE):
    for x, y in spots:
        s = b.rnd.uniform(0.85, 1.15)
        lathe(b, "claytile", x, y, [(0.1 * s, z), (0.27 * s, z + 0.42 * s), (0.1 * s, z + 0.78 * s), (0.15 * s, z + 0.92 * s)], 10, tint)


def lamp_post(b, z, kind="glass", x=0.0, y=0.0, size=0.17):
    """Leaves one street-wide light for the lamps hung on a post."""
    b.lights = [("aether" if kind == "aether" else "amber", Vector((x, y, z)), 11)]
