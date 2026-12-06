"""Helmets traced from historical profiles (reference: the user's helmet charts, 2026-12-05).

Each helm is ONE thin shell lofted through horizontal rings read off the reference's side
and front views: (z_front, z_back, front, back, half_width), metres from the head frame
(hc = centre of the nose ring, the face's -Y front). A ring's height runs from z_front at
the face to z_back at the nape, so a sallet's tail or a kettle's brim are just rings.
Detail is paint (rim line, rivets), not extra pieces: WC3 helms are a silhouette plus paint.
Needs fk (facet_kit namespace) for Surface.
"""
import math
from mathutils import Vector

# (z_front, z_back, front, back, half_width); first row is the crown, rows go down/out
KETTLE = [(0.205, 0.205, 0.05, 0.05, 0.05), (0.18, 0.18, 0.105, 0.11, 0.1), (0.13, 0.13, 0.138, 0.142, 0.13),
          (0.08, 0.08, 0.147, 0.152, 0.136), (0.065, 0.065, 0.152, 0.156, 0.14),   # skull to the band
          (0.055, 0.055, 0.19, 0.195, 0.18), (0.035, 0.035, 0.225, 0.23, 0.215)]   # brim, drooping
SALLET = [(0.2, 0.2, 0.06, 0.07, 0.06), (0.17, 0.17, 0.118, 0.13, 0.108), (0.12, 0.12, 0.142, 0.155, 0.126),
          (0.06, 0.06, 0.15, 0.165, 0.131), (0.0, -0.015, 0.152, 0.178, 0.133),
          (-0.03, -0.075, 0.15, 0.235, 0.14)]                                       # visor edge / tail
BEVOR = [(-0.02, 0.0, 0.158, 0.02, 0.14), (-0.09, -0.07, 0.145, 0.03, 0.125), (-0.165, -0.15, 0.105, 0.04, 0.09)]
NASAL = [(0.245, 0.245, 0.02, 0.02, 0.02), (0.2, 0.2, 0.09, 0.095, 0.085), (0.14, 0.14, 0.13, 0.138, 0.122),
         (0.075, 0.09, 0.145, 0.15, 0.132), (0.06, 0.03, 0.147, 0.155, 0.134)]
PROFILES = {"kettle": KETTLE, "sallet": SALLET, "nasal": NASAL}


def head_frame(fig):
    L = fig.m.loops
    hc = sum((fig.m.co[i] for i in L["nose"]), Vector()) / len(L["nose"])
    return Vector((0.0, hc.y + 0.012, hc.z))


def helm(fig, rows, Surface, n=16, weights=None, arc=None, size=1.0):
    """Loft the rows into one Surface. arc=(a0, a1) degrees keeps only that part of each ring
    (0 = the face, 180 = the nape): a bevor is the front arc."""
    c = head_frame(fig)
    w = weights or {"Head": 1.0}
    s = Surface(wrap=arc is None)
    closed = arc is None
    a0, a1 = arc or (-180.0, 180.0)
    cols = n if closed else n + 1
    grid = []
    for r, (zf, zb, rf, rb, hw) in enumerate(rows):
        row = []
        wr = w(r / max(1, len(rows) - 1)) if callable(w) else w
        for k in range(cols):
            a = math.radians(a0 + (a1 - a0) * k / n)
            ca, sa = math.cos(a), math.sin(a)
            t = (1 - ca) / 2  # 0 at the face, 1 at the nape
            ry = rf if ca > 0 else rb
            # superellipse (p > 2): helmets are fuller at the "corners" than an ellipse
            p = 2.4
            sx = math.copysign(abs(sa) ** (2 / p), sa)
            sy = math.copysign(abs(ca) ** (2 / p), ca)
            co = c + Vector((sx * hw * size, -sy * ry * size, zf + (zb - zf) * t))
            row.append(s.v(co, wr, (k / n, 1.0 - r / max(1, len(rows) - 1))))
        grid.append(row)
    if closed:
        zf, zb, rf, rb, hw = rows[0]
        apex = s.v(c + Vector((0, (rb - rf) * 0.3, max(zf, zb) + 0.02)), w if not callable(w) else w(0.0), (0.5, 1.0))
        s.poles.add(apex)
        for k in range(cols):
            s.f((apex, grid[0][k], grid[0][(k + 1) % cols]), Vector((0, 0, 1)))
    for a, b in zip(grid, grid[1:]):
        for k in range(cols if closed else cols - 1):
            k2 = (k + 1) % cols
            mid = (s.co[a[k]] + s.co[b[k2]]) / 2
            s.f((a[k], a[k2], b[k2], b[k]), mid - Vector((c.x, c.y, mid.z)))
    return s


def slit(fig, Surface, z=0.045, rows=SALLET, width=0.065, n=6):
    """Eye slit as a thin dark band just proud of a helm's face at height z."""
    c = head_frame(fig)
    # front radius at z, interpolated from the rows
    fr = [(r[0], r[2], r[4]) for r in rows]
    for (z0, f0, w0), (z1, f1, w1) in zip(fr, fr[1:]):
        if z1 <= z <= z0:
            k = (z0 - z) / ((z0 - z1) or 1)
            rf, hw = f0 + (f1 - f0) * k, w0 + (w1 - w0) * k
            break
    else:
        rf, hw = fr[-1][1], fr[-1][2]
    s = Surface()
    top, bot = [], []
    for k in range(n + 1):
        a = math.radians(-58 + 116 * k / n)
        ca, sa = math.cos(a), math.sin(a)
        p = 2.4
        sx = math.copysign(abs(sa) ** (2 / p), sa)
        sy = abs(ca) ** (2 / p)
        co = c + Vector((sx * hw * 1.02, -sy * rf * 1.02 - 0.002, z))
        top.append(s.v(co + Vector((0, 0, 0.008)), {"Head": 1.0}, (k / n, 1.0)))
        bot.append(s.v(co - Vector((0, 0, 0.008)), {"Head": 1.0}, (k / n, 0.0)))
    for k in range(n):
        mid = (s.co[top[k]] + s.co[bot[k + 1]]) / 2
        s.f((top[k], top[k + 1], bot[k + 1], bot[k]), mid - Vector((c.x, c.y, mid.z)))
    return s
