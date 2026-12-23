"""Larger parts for town houses that stand wall to wall: roofs, gables, dormers, bays, shop fronts, signs.

Metres, Z up, front to -Y, middle of the plot at x 0. Built on building_kit.py and build_houses.py; used by
build_trevinstir.py. y is always the plane of the wall a part hangs on.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_houses import *  # noqa: E402,F403
from build_house_variants import awning, boiler, gallery, mast, shed  # noqa: E402,F401
from build_buildings import crate  # noqa: E402,F401

CREAM = (0.93, 0.87, 0.74)
SOOTY = (0.82, 0.74, 0.74)
STOCK = (1.28, 1.14, 0.80)       # yellow brick
PLUM = (0.86, 0.60, 0.62)
PALE = (1.45, 1.36, 1.22)
GREEN = (0.10, 0.24, 0.19)       # painted shop fronts, on stucco
NAVY = (0.09, 0.14, 0.25)
WINE = (0.32, 0.07, 0.07)
OCHRE = (0.70, 0.46, 0.16)
TEAL = (0.10, 0.30, 0.32)
BLACK = (0.10, 0.10, 0.11)


def mul(t, k):
    return tuple(c * k for c in t)


def spaced(w, n, ow, z0, z1, x0=0.0):
    """n openings evenly along a wall of width w, measured from its left."""
    return [(x0 + w * (i + 0.5) / n - ow / 2, x0 + w * (i + 0.5) / n + ow / 2, z0, z1) for i in range(n)]


def plate(b, mat, pts, y0, y1, tint=WHITE, edge=None, edge_tint=WHITE):
    """Upright slab from y0 (front) to y1, its outline (x, z) counter-clockwise seen from the front."""
    b.face(mat, [(x, y0, z) for x, z in pts], tint)
    b.face(mat, [(x, y1, z) for x, z in pts[::-1]], mul(tint, 0.8))
    for (x0, z0), (x1, z1) in zip(pts, pts[1:] + pts[:1]):
        b.face(edge or mat, [(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)], edge_tint if edge else mul(tint, 0.9))


def course(b, hx, y0, y1, z, h=0.2, out=0.08, mat="cutstone", tint=(0.9, 0.9, 0.9)):
    b.box(mat, (-hx - 0.01, y0 - out, z), (hx + 0.01, y1 + out, z + h), tint)


def cornice(b, hx, y, z, out=0.36, mat="cutstone", tint=(0.9, 0.9, 0.9), step=0.7):
    """Eaves shelf on brackets."""
    b.box(mat, (-hx, y - out, z - 0.12), (hx, y, z), tint, skip="Y")
    n = max(2, round(2 * hx / step))
    for i in range(n):
        x = -hx + (i + 0.5) * 2 * hx / n
        b.box(mat, (x - 0.07, y - out * 0.8, z - 0.38), (x + 0.07, y, z - 0.12), mul(tint, 0.92), skip="YZ")


def gutter(b, hx, y, z, side=1, tint=IRON):
    b.tube("metal", [(-hx, y - 0.07, z), (hx, y - 0.07, z)], 0.07, 6, tint)
    x = side * (hx - 0.12)
    b.tube("metal", [(x, y - 0.07, z), (x, y + 0.24, z - 0.5), (x, y + 0.24, 0.1)], 0.055, 6, tint)


# ---------------------------------------------------------------- roofs

def saddle(b, mat, x0, x1, y0, y1, eave, ridge, ox=0.0, oy=0.35, tint=WHITE, thick=0.14):
    """Gable roof, ridge along X, with its own overhang each way."""
    my, rise = (y0 + y1) / 2, (ridge - eave) / ((y1 - y0) / 2)
    a, c = x0 - ox, x1 + ox
    for s in (-1, 1):
        ye, ze = (y0 if s < 0 else y1) + s * oy, eave - rise * oy
        top = [(a, ye, ze + thick), (c, ye, ze + thick), (c, my, ridge + thick), (a, my, ridge + thick)]
        low = [(a, ye, ze), (c, ye, ze), (c, my, ridge), (a, my, ridge)]
        up = Vector((0, my - ye, ridge - ze))
        lo, hi = mul(tint, 0.82), tint
        b.face(mat, top if s < 0 else top[::-1], [lo, lo, hi, hi] if s < 0 else [hi, hi, lo, lo], up)
        b.face("plank", low[::-1] if s < 0 else low, grey(0.5), up)
        eav = [low[0], low[1], top[1], top[0]]
        b.face("metal", eav if s < 0 else eav[::-1], IRON)
        for x in (a, c):
            b.beam("timber" if ox > 0.1 else "cutstone", (x, ye, ze + 0.04), (x, my, ridge + 0.04), 0.14 if ox < 0.1 else 0.1, 0.34, grey(0.88))
    b.box("metal", (a - 0.02, my - 0.14, ridge + thick - 0.05), (c + 0.02, my + 0.14, ridge + thick + 0.06), IRON)


def ends(b, mat, x0, x1, y0, y1, eave, ridge, tint=WHITE):
    """The two brick triangles under a saddle roof."""
    my = (y0 + y1) / 2
    for x, s in ((x0, -1), (x1, 1)):
        p = [(x, y0, eave), (x, y1, eave), (x, my, ridge)]
        k = [mul(tint, 0.95), mul(tint, 0.95), mul(tint, 0.65)]
        b.face(mat, p if s > 0 else p[::-1], k if s > 0 else k[::-1])


def forward(b):
    """Frame whose X axis runs front to back: a saddle roof built in it has its gable on the street."""
    return b.at(0, 0, 0, 90)


def mansard(b, hx, y0, y1, z, mat="slate", tint=WHITE, wall="brick", wall_tint=WHITE, h=2.7, inset=0.95, cap=0.7):
    """Steep lower roof with a shallow metal top, between brick end walls."""
    my = (y0 + y1) / 2
    for s in (-1, 1):
        ye, yi = (y0 if s < 0 else y1), (y0 + inset if s < 0 else y1 - inset)
        q = [(-hx, ye + s * 0.12, z), (hx, ye + s * 0.12, z), (hx, yi, z + h), (-hx, yi, z + h)]
        b.face(mat, q if s < 0 else q[::-1], [mul(tint, 0.8)] * 2 + [tint] * 2 if s < 0 else [tint] * 2 + [mul(tint, 0.8)] * 2, Vector((0, yi - ye, h)))
        t = [(-hx, yi, z + h), (hx, yi, z + h), (hx, my, z + h + cap), (-hx, my, z + h + cap)]
        b.face("corrugated", t if s < 0 else t[::-1], grey(0.9), Vector((0, my - yi, cap)))
        b.beam("metal", (-hx, yi, z + h), (hx, yi, z + h), 0.18, 0.14, IRON)
    with forward(b):
        for x in (-hx, hx):
            lo, hi = (-x, -x + 0.3) if x > 0 else (-x - 0.3, -x)
            pts = [(y0 - 0.02, z), (y1 + 0.02, z), (y1 - inset + 0.12, z + h + 0.2), (my, z + h + cap + 0.25), (y0 + inset - 0.12, z + h + 0.2)]
            plate(b, wall, pts, lo, hi, wall_tint, "cutstone", grey(0.85))


def flat(b, hx, y0, y1, z, h=0.9, wall="brick", tint=WHITE, front=True):
    """Tin deck behind a parapet; front=False leaves the street side to a gable or sign."""
    b.face("corrugated", [(-hx, y0, z + 0.05), (hx, y0, z + 0.05), (hx, y1, z + 0.05), (-hx, y1, z + 0.05)], grey(0.8))
    t = 0.3
    for lo, hi in (((-hx, y0, z), (hx, y0 + t, z + h)), ((-hx, y1 - t, z), (hx, y1, z + h)), ((-hx, y0 + t, z), (-hx + t, y1 - t, z + h)), ((hx - t, y0 + t, z), (hx, y1 - t, z + h)))[0 if front else 1:]:
        b.box(wall, lo, hi, tint, skip="z")
        b.box("cutstone", (lo[0] - 0.04, lo[1] - 0.06, z + h), (hi[0] + 0.04, hi[1] + 0.06, z + h + 0.12), grey(0.9))


def stepped(b, mat, tint, hx, y, eave, ridge, n=5, thick=0.38, cap=(0.95, 0.92, 0.86)):
    """Crow-stepped street gable standing in front of a roof."""
    h = (ridge + 0.75 - eave) / n
    for i in range(n):
        wx = hx * (1 - i / n) if i else hx
        z = eave + i * h
        b.box(mat, (-wx, y - 0.02, z), (wx, y + thick, z + h), tint, skip="z", spread=0.0)
        nx = hx * (1 - (i + 1) / n) if i < n - 1 else 0.0
        for s in (-1, 1):
            b.box("cutstone", (min(s * wx, s * nx) - 0.05, y - 0.1, z + h), (max(s * wx, s * nx) + 0.05, y + thick + 0.05, z + h + 0.1), cap)


def curved(b, mat, tint, hx, y, eave, top, thick=0.38):
    """Bell gable: shoulders that sweep up to a small pediment."""
    pts = [(-hx, eave), (hx, eave), (hx, eave + 0.55)]
    k = top - eave - 0.55
    for i in range(1, 6):
        a = math.pi / 2 * i / 5
        pts.append((hx - (hx - hx * 0.42) * math.sin(a), eave + 0.55 + k * 0.62 * (1 - math.cos(a))))
    pts += [(hx * 0.42, eave + 0.55 + k * 0.82), (0, top)]
    pts += [(-x, z) for x, z in pts[-2:1:-1]]
    plate(b, mat, pts, y - 0.02, y + thick, tint, "cutstone", (0.95, 0.92, 0.86))
    line = pts[2:]
    for p, q in zip(line, line[1:]):
        b.beam("cutstone", (p[0], y + 0.12, p[1] + 0.02), (q[0], y + 0.12, q[1] + 0.02), 0.62, 0.12, (0.92, 0.89, 0.82))


def oculus(b, x, y, z, r=0.45, tint=(0.95, 0.92, 0.86)):
    """Round lit window laid on a gable."""
    disc(b, "glass", x, y - 0.05, z, r)
    b.ring("cutstone", (x, y - 0.05, z), (0, 1, 0), r + 0.17, 0.18, 14, tint)
    b.box("metal", (x - 0.025, y - 0.09, z - r), (x + 0.025, y - 0.05, z + r), IRON, skip="Y")
    b.box("metal", (x - r, y - 0.09, z - 0.025), (x + r, y - 0.05, z + 0.025), IRON, skip="Y")


def dormer(b, cx, y, z, w, h, y0, z0, rise, roof="slate", tint=WHITE, cheek="plank", peak=0.8, flat_top=False):
    """Window standing out of a slope that climbs from (y0, z0) by rise per metre."""
    o = (0.16, w - 0.16, z + 0.22, z + h - 0.12)
    far = y0 + (z + h - z0) / rise
    with b.at(cx - w / 2, y):
        b.wall(cheek, w, z - 0.25, z + h, [o], foot=0.8)
        b.window(o, 2, 3, sill="timber", lintel=None)
        if not flat_top:
            b.face(cheek, [(0, 0, z + h), (w, 0, z + h), (w / 2, 0, z + h + peak)], grey(0.85))
    for s in (-1, 1):
        x = cx + s * w / 2
        p = [(x, y, z - 0.25), (x, far, z + h), (x, y, z + h)]
        b.face(cheek, p if s > 0 else p[::-1], grey(0.7))
        if flat_top:
            continue
        rf = min(y0 + (z + h + peak - z0) / rise, far + 1.2)
        l0, l1 = ((x + s * 0.18, far, z + h - 0.12), (x + s * 0.18, y - 0.22, z + h - 0.12)), ((cx, rf + 0.1, z + h + peak + 0.04), (cx, y - 0.22, z + h + peak + 0.04))
        b.slope(roof, l0[::-1] if s > 0 else l0, l1[::-1] if s > 0 else l1, 0.09, tint=tint)
    if flat_top:
        b.box("metal", (cx - w / 2 - 0.14, y - 0.2, z + h), (cx + w / 2 + 0.14, far + 0.15, z + h + 0.13), VERDIGRIS)


def chimney(b, x, y, z0, z1, pots=3, tint=WHITE, along=True, mat="brick", wide=0.42):
    """Brick stack with a stone cap and clay pots; along: its long side runs front to back."""
    half = 0.22 + pots * 0.3
    hx, hy = (wide, half) if along else (half, wide)
    b.box(mat, (x - hx, y - hy, z0), (x + hx, y + hy, z1), mul(tint, 0.88), skip="z")
    b.box("cutstone", (x - hx - 0.09, y - hy - 0.09, z1), (x + hx + 0.09, y + hy + 0.09, z1 + 0.22), grey(0.85))
    b.box("metal", (x - hx - 0.03, y - hy - 0.03, z1 - 0.7), (x + hx + 0.03, y + hy + 0.03, z1 - 0.6), IRON)
    for k in range(pots):
        d = (k - (pots - 1) / 2) * 0.6
        px, py = (x, y + d) if along else (x + d, y)
        t = b.rnd.uniform(0.55, 0.95)
        b.cyl("claytile", px, py, z1 + 0.22, z1 + 0.22 + t, 0.18, 0.15, 8, grey(0.9))
        b.cyl("claytile", px, py, z1 + 0.16 + t, z1 + 0.3 + t, 0.2, sides=8, tint=grey(0.7))


# ---------------------------------------------------------------- fronts

def bay(b, x0, y, d, w, floors, mat="brick", tint=WHITE, base="stone", cap=VERDIGRIS, cols=3, g0=0.0):
    """Canted bay from x0; floors: (z0, z1, window bottom, window top). Without a base it hangs on a corbel."""
    side = d * math.sqrt(2)
    for z0, z1, lo, hi in floors:
        for x, yy, turn, width in ((x0, y, -45, side), (x0 + d, y - d, 0, w), (x0 + d + w, y - d, 45, side)):
            with b.at(x, yy, 0, turn):
                o = (0.2, width - 0.2, lo, hi)
                painted(b, mat, width, z0, z1, [o], tint, 0.8)
                b.window(o, cols if turn == 0 else 1, 4, lintel="cutstone")
    ring = [(x0 - 0.08, y), (x0 + d - 0.05, y - d - 0.1), (x0 + d + w + 0.05, y - d - 0.1), (x0 + 2 * d + w + 0.08, y)]
    for z in [f[1] - 0.05 for f in floors] + ([floors[0][0]] if not base else []):
        for p, q in zip(ring, ring[1:]):
            b.beam("cutstone", (*p, z), (*q, z), 0.2, 0.22, grey(0.92))
    top = floors[-1][1]
    tip = [(x0 + d, y, top + 0.75), (x0 + d + w, y, top + 0.75)]
    for f in ([(*ring[0], top), (*ring[1], top), tip[0]], [(*ring[1], top), (*ring[2], top), tip[1], tip[0]], [(*ring[2], top), (*ring[3], top), tip[1]]):
        b.face("metal", f, cap)
    z0 = floors[0][0]
    if base:
        for p, q in zip([(x0, y), (x0 + d, y - d), (x0 + d + w, y - d)], [(x0 + d, y - d), (x0 + d + w, y - d), (x0 + 2 * d + w, y)]):
            b.face(base, [(*p, FOOT), (*q, FOOT), (*q, z0), (*p, z0)], grey(0.85))
    else:
        low = (x0 + d + w / 2, y, z0 - 1.1)
        for p, q in zip(ring, ring[1:]):
            b.face("cutstone", [(*p, z0), low, (*q, z0)], grey(0.8))


def shopfront(b, hx, y, g0, z1, paint, door, windows, name=None, lamps=True):
    """Painted timber front laid over a wall whose openings shop_holes() cut: pilasters, riser panels, fascia."""
    p = mul(paint, 1.0)
    xs = sorted({-hx + 0.12, hx - 0.12, *(v for o in windows + [door] for v in (o[0] - hx - 0.1, o[1] - hx + 0.1))})
    for x in xs:
        x = max(-hx + 0.12, min(hx - 0.12, x))
        b.box("stucco", (x - 0.11, y - 0.1, g0), (x + 0.11, y + 0.02, z1 - 0.7), p, skip="Y")
        b.box("stucco", (x - 0.14, y - 0.14, g0), (x + 0.14, y + 0.02, g0 + 0.3), p, skip="Y")
    for o in windows:
        b.box("stucco", (o[0] - hx, y - 0.05, g0), (o[1] - hx, y + 0.02, o[2]), p, skip="Y")
        b.box("stucco", (o[0] - hx + 0.15, y - 0.08, g0 + 0.16), (o[1] - hx - 0.15, y - 0.04, o[2] - 0.12), mul(p, 1.5), skip="Y")
    b.box("stucco", (-hx + 0.02, y - 0.16, z1 - 0.72), (hx - 0.02, y + 0.02, z1 - 0.12), p, skip="Y")
    b.box("metal", (-hx + 0.3, y - 0.18, z1 - 0.62), (hx - 0.3, y - 0.15, z1 - 0.58), BRASS, skip="Y")
    b.box("metal", (-hx + 0.3, y - 0.18, z1 - 0.26), (hx - 0.3, y - 0.15, z1 - 0.22), BRASS, skip="Y")
    b.box("stucco", (-hx, y - 0.32, z1 - 0.12), (hx, y + 0.02, z1 + 0.02), p, skip="Y")
    if name:      # raised letters no one can read: a row of brass bars
        rnd = random.Random(name)
        x = -min(hx - 0.7, len(name) * 0.14)
        while x < min(hx - 0.7, len(name) * 0.14):
            w = rnd.choice((0.08, 0.14, 0.18))
            b.box("metal", (x, y - 0.19, z1 - 0.52), (x + w, y - 0.16, z1 - 0.32), BRASS, skip="Y")
            x += w + rnd.choice((0.05, 0.05, 0.2))
    if lamps:
        for s in (-1, 1):
            b.tube("metal", [(s * hx * 0.55, y, z1 + 0.2), (s * hx * 0.55, y - 0.5, z1 + 0.35), (s * hx * 0.55, y - 0.62, z1 + 0.12)], 0.03, 6, BRASS)
            b.tube("metal", [(s * hx * 0.55, y - 0.62, z1 + 0.16), (s * hx * 0.55, y - 0.62, z1)], [0.05, 0.17], 8, BRASS)
            b.cyl("glass", s * hx * 0.55, y - 0.62, z1 - 0.04, z1 + 0.02, 0.1, sides=8)


def shop_holes(w, g0, z1, side=1, double=False, leaf=(0.2, 0.3, 0.26)):
    """Wall openings for shopfront(): (holes for storey, door, windows). side: which end the door is at, 0 the middle."""
    top, dw = z1 - 0.8, 1.5 if double else 1.15
    if side == 0:
        door = (w / 2 - dw / 2, w / 2 + dw / 2, g0, top)
        win = [(0.45, door[0] - 0.35, g0 + 0.7, top), (door[1] + 0.35, w - 0.45, g0 + 0.7, top)]
    elif side > 0:
        door = (w - 0.45 - dw, w - 0.45, g0, top)
        win = [(0.45, door[0] - 0.35, g0 + 0.7, top)]
    else:
        door = (0.45, 0.45 + dw, g0, top)
        win = [(door[1] + 0.35, w - 0.45, g0 + 0.7, top)]
    holes = [("win", o, {"cols": max(2, round((o[1] - o[0]) / 0.75)), "rows": 3, "sill": None, "lintel": None, "frame": mul(leaf, 1.2)}) for o in win]
    holes.append(("door", door, {"transom": 0.55, "leaves": 2 if double else 1, "tint": leaf}))
    return holes, door, win


def timbers(b, x0, x1, y, z0, z1, n, braces=(), tint=(0.62, 0.56, 0.52)):
    """Half-timbering over plaster: n bays, a mid rail, braces in the bays listed (-1 or 1 for its lean)."""
    s = 0.2
    for z in (z0 + s / 2, z1 - s / 2):
        b.box("timber", (x0, y - 0.07, z - s / 2), (x1, y + 0.02, z + s / 2), tint, skip="Y")
    for i in range(n + 1):
        x = min(max(x0 + (x1 - x0) * i / n, x0 + s / 2), x1 - s / 2)
        b.box("timber", (x - s / 2, y - 0.06, z0 + s), (x + s / 2, y + 0.02, z1 - s), tint, skip="YzZ")
    for i, lean in braces:
        a, c = x0 + (x1 - x0) * i / n + s, x0 + (x1 - x0) * (i + 1) / n - s
        if lean < 0:
            a, c = c, a
        b.beam("timber", (a, y - 0.03, z0 + s), (c, y - 0.03, z1 - s), 0.07, 0.16, tint)


def sign(b, x, y, z, kind, tint=GREEN):
    """Board on an iron arm, its emblem standing out on both faces."""
    b.beam("metal", (x, y, z + 0.6), (x, y - 1.35, z + 0.6), 0.05, 0.05, IRON)
    b.beam("metal", (x, y, z + 0.95), (x, y - 0.8, z + 0.6), 0.035, 0.035, IRON)
    with b.at(x, y - 0.8, 0, 90):
        for dx in (-0.35, 0.35):
            b.box("metal", (dx - 0.012, -0.012, z + 0.42), (dx + 0.012, 0.012, z + 0.6), IRON)
        b.box("stucco", (-0.5, -0.04, z - 0.5), (0.5, 0.04, z + 0.42), tint)
        for lo, hi in (((-0.54, -0.055, z + 0.38), (0.54, 0.055, z + 0.46)), ((-0.54, -0.055, z - 0.54), (0.54, 0.055, z - 0.46))):
            b.box("metal", lo, hi, BRASS)
        e = 0.075

        def bar(x0, z0, x1, z1):
            b.box("metal", (x0, -e, z + z0), (x1, e, z + z1), BRASS)
        if kind == "anvil":
            bar(-0.3, 0.05, 0.36, 0.2), bar(-0.12, -0.15, 0.14, 0.05), bar(-0.22, -0.27, 0.24, -0.15)
        elif kind == "gun":
            bar(-0.4, 0.02, 0.24, 0.12), bar(-0.02, -0.05, 0.3, 0.05), bar(0.16, -0.32, 0.3, -0.05), bar(0.0, -0.14, 0.05, -0.05)
        elif kind == "saw":
            bar(-0.4, 0.0, 0.2, 0.16), bar(0.2, -0.12, 0.36, 0.22)
            for i in range(6):
                bar(-0.38 + i * 0.1, -0.06, -0.33 + i * 0.1, 0.0)
        elif kind == "mug":
            bar(-0.22, -0.3, 0.12, 0.2), bar(0.12, 0.05, 0.28, 0.11), bar(0.22, -0.2, 0.28, 0.05), bar(0.12, -0.2, 0.28, -0.14)
        elif kind == "fish":
            bar(-0.3, -0.1, 0.16, 0.12), bar(-0.38, -0.04, -0.3, 0.06), bar(0.16, -0.03, 0.26, 0.05), bar(0.26, -0.16, 0.36, 0.18)
        elif kind == "vial":
            bar(-0.06, 0.05, 0.06, 0.3), bar(-0.22, -0.32, 0.22, 0.05)
        elif kind == "key":
            bar(-0.36, -0.12, -0.12, 0.12), bar(-0.12, -0.03, 0.34, 0.04), bar(0.16, -0.16, 0.21, -0.03), bar(0.28, -0.16, 0.33, -0.03)
        else:
            for s in (-1, 1):
                cog(b, 0, s * 0.05, z - 0.03, 0.3, BRASS, 10, 5, 0.05)


def posts(b, x0, x1, y, z0, z1, n, tint=IRON, r=0.09):
    for i in range(n):
        x = x0 + (x1 - x0) * i / max(n - 1, 1)
        b.cyl("metal", x, y, z0, z1, r, r * 0.8, 8, tint)
        b.cyl("metal", x, y, z0, z0 + 0.25, r * 1.6, r * 1.2, 8, tint)
        b.cyl("metal", x, y, z1 - 0.18, z1, r * 1.1, r * 1.7, 8, tint)


def turret(b, x, y, r, floors, mat="brick", tint=WHITE, sides=8, roof="slate", roof_tint=WHITE, tip=3.6, foot=True):
    """Many-sided corner tower; floors: (z0, z1, window bottom, top)."""
    c = [(x + r * math.cos(math.tau * (i + 0.5) / sides), y + r * math.sin(math.tau * (i + 0.5) / sides)) for i in range(sides)]
    for i in range(sides):
        p, q = c[i], c[(i + 1) % sides]
        turn = math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))
        wide = math.dist(p, q)
        with b.at(p[0], p[1], 0, turn):
            for k, (z0, z1, lo, hi) in enumerate(floors):
                o = (wide / 2 - 0.38, wide / 2 + 0.38, lo, hi)
                painted(b, mat, wide, z0, z1, [o], tint, 0.6 if k == 0 else 0.85)
                b.window(o, 1, 4, lintel="cutstone")
                b.box("cutstone", (-0.06, -0.08, z1 - 0.1), (wide + 0.06, 0.05, z1 + 0.1), grey(0.9), skip="Y")
            if foot:
                b.face("stone", [(0, -0.05, FOOT), (wide, -0.05, FOOT), (wide, -0.05, floors[0][0] + 0.02), (0, -0.05, floors[0][0] + 0.02)], grey(0.85))
    top = floors[-1][1]
    spire(b, roof, x, y, r * 1.02, top, top + tip, sides, roof_tint)
    b.cyl("metal", x, y, top + tip - 0.1, top + tip + 0.9, 0.05, 0.01, 6, BRASS)


def lathe(b, mat, x, y, prof, sides=16, tint=WHITE):
    b.tube(mat, [(x, y, z) for _, z in prof], [r for r, _ in prof], sides, tint)


def hoop(b, mat, r, z0, z1, thick, n=16, tint=WHITE):
    """Low round wall made of straight blocks."""
    s = 2 * (r + thick / 2) * math.tan(math.pi / n)
    for i in range(n):
        a = math.tau * i / n
        with b.at(r * math.cos(a), r * math.sin(a), 0, math.degrees(a) + 90):
            b.box(mat, (-s / 2, -thick / 2, z0), (s / 2, thick / 2, z1), tint, skip="xXz")


def export(targets, folder, reach=2.2):
    """Builds the targets named after "--" (or all) into assets/models/doodads/<folder>; folder may depend on the name."""
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in names or targets:
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
        b = targets[name]()
        b.name = name
        root = b.finish(reach=reach)
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
        out = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "doodads", folder(name)))
        os.makedirs(out, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
        tris = {c.name[len(name) + 1:]: sum(len(p.vertices) - 2 for p in c.data.polygons) for c in root.children if c.type == "MESH"}
        print("built", name, sum(tris.values()), len(tris), tris)
