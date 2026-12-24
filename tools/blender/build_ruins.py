"""Builds the ruins on the maps: columns, obelisks, arches, walls, statues, graves
and rubble, all from one lost people's masonry, on the rock sculptor (build_rocks.py).

  blender -b --factory-startup -P tools/blender/build_ruins.py -- [--no-export] [name ...]

Their marks: eight-sided shafts, chamfered blocks, and a cut diamond on a straight
channel that once carried Aether. A channel cut with glow=True still does: its floor
is written to the paint sheet's alpha (1 = none), which shaders/rock.gdshader lights.
In game RockTint gives the stone the map's own colour, so one set serves every biome.
Wall pieces face +X (into the room); arches span Y. at() moves what follows.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import numpy as np
from mathutils import Matrix, Vector

import build_bones as bones
import build_rocks as rocks

CUT = rocks.look(0.5, 0.012, crack=1.2, cut=0.016, grain=0.007)
CUT.update(reach=0.07, cage=0.014, voxel=0.01, detail=300.0)
GREAT = rocks.look(1.1, 0.04, crack=2.4, cut=0.035, grain=0.016)
GREAT.update(reach=0.05, cage=0.012, voxel=0.02, detail=300.0)
FIGURE = rocks.look(0.4, 0.006, crack=1.5, cut=0.014, grain=0.006)
FIGURE.update(reach=0.06, cage=0.012, voxel=0.01, detail=300.0)


class Ruin(bones.Bones):
    def u(self, a, b):
        return self.rng.uniform(a, b)

    def ashlar(self, at, size, yaw=0.0, tilt=0.0, roll=0.0, edge=0.035, chips=2, deep=0.22):
        """A cut block with even chamfers and a few knocked-off corners. Angles in radians."""
        h = np.array(size) / 2
        lost = set(self.rng.choice(8, chips, replace=False)) if chips else set()
        pts, i = [], 0
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    e = np.full(3, edge)
                    if i in lost:
                        e = np.maximum(self.rng.uniform(0.3, 1.0, 3) * deep * min(size), edge)
                    i += 1
                    for a in range(3):
                        q = h - e
                        q[a] = h[a]
                        pts.append(q * (sx, sy, sz))
        turn = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y") @ Matrix.Rotation(roll, 4, "X")
        self._hull(self.bm, [turn @ Vector(p) for p in pts])

    def prism(self, z0, z1, w0, w1=None, sides=8, x=0.0, y=0.0, edge=0.03, snap=None):
        """An upright many-sided length, a flat side to +X. w: width across flats.
        snap=(rise, direction): a broken top, sloping."""
        w1 = w0 if w1 is None else w1
        pts = []
        for z, w in ((z0, w0 - edge * 2), (z0 + edge, w0), (z1 - edge, w1), (z1, w1 - edge * 2)):
            r = w / 2 / math.cos(math.pi / sides)
            for i in range(sides):
                a = (i + 0.5) / sides * math.tau
                px, py = math.cos(a) * r, math.sin(a) * r
                zz = z
                if snap and z >= z1 - edge:
                    zz += (px * math.cos(snap[1]) + py * math.sin(snap[1])) / max(w1, 0.01) * snap[0] + self.u(-0.12, 0.04) * w1
                pts.append((x + px, y + py, zz))
        self._hull(self.bm, pts)

    def groove(self, at, size, yaw=0.0, tilt=0.0, roll=0.0, glow=False):
        """Cuts a slot. at: on the surface; size: (depth, width, height); local X looks out."""
        turn = self.m @ Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y") @ Matrix.Rotation(roll, 4, "X")
        self.slots.append((np.array(turn), (size[0], size[1] / 2, size[2] / 2), glow))

    def diamond(self, at, r, yaw=0.0, tilt=0.0, width=0.06, depth=0.05, glow=False):
        """Their mark: an upright diamond, r from middle to point."""
        turn = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y")
        side = math.hypot(r * 0.68, r)
        lean = math.atan2(0.68, 1.0)
        for sy, sz in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            c = turn @ Vector((0, sy * r * 0.34, sz * r * 0.5))
            self.groove(c, (depth, width, side + width), yaw, tilt, sy * sz * lean, glow)

    def stack(self, rings, n=16):
        """Upright oval sections (z, x, y, half depth, half width), joined up."""
        for a, b in zip(rings[:-1], rings[1:]):
            self._hull(self.bm, [(x + math.cos(t) * rx, y + math.sin(t) * ry, z) for z, x, y, rx, ry in (a, b) for t in (k * math.tau / n for k in range(n))])

    def tumbled(self, x, y, size, lift=0.0, sunk=0.25):
        """A fallen block, half settled into the ground."""
        self.ashlar((x, y, lift + size[2] * (0.5 - sunk)), size, self.u(0, math.tau), self.u(-0.28, 0.28), self.u(-0.28, 0.28), edge=0.025, chips=3)

    def scraps(self, count, inner, outer, size=(0.12, 0.28), centre=(0, 0)):
        for _ in range(count):
            a, d, s = self.u(0, math.tau), self.u(inner, outer), self.u(*size)
            self.tumbled(centre[0] + math.cos(a) * d, centre[1] + math.sin(a) * d, (s * 1.4, s, s * 0.8), sunk=0.2)


# ---------------------------------------------------------------- columns

def _foot(r, w=1.5):
    r.prism(-0.3, 0.3, w, sides=4, edge=0.05)
    r.prism(0.27, 0.5, w * 0.86, w * 0.8, edge=0.05)


def _shaft(r, z0, z1, w0, w1, drums, snap=None):
    """Drums with a slot down every second side."""
    step = (z1 - z0) / drums
    for i in range(drums):
        a, b = z0 + step * i, z0 + step * (i + 1)
        wa, wb = (w0 + (w1 - w0) * (i + k) / drums for k in (0, 1))
        last = snap if i == drums - 1 else None
        r.prism(a - 0.01, b + 0.01, wa, wb, edge=0.035, snap=last)
        for k in range(4):
            yaw = k * math.pi / 2
            d = (wa + wb) / 4
            tall = step - 0.24 - (0.25 if last else 0.0)
            r.groove((math.cos(yaw) * d, math.sin(yaw) * d, (a + b) / 2 - (0.12 if last else 0.0)), (0.045, 0.13, tall), yaw)


def column_a(r):
    """Whole, with its flared head."""
    _foot(r)
    _shaft(r, 0.48, 3.75, 1.02, 0.88, 4)
    r.prism(3.74, 3.92, 1.04, 1.04, edge=0.05)
    r.prism(3.9, 4.28, 0.92, 1.42, edge=0.04)
    r.prism(4.25, 4.62, 1.55, 1.6, sides=4, edge=0.06)
    r.scraps(3, 0.85, 1.05)


def column_b(r):
    """Snapped at two thirds; the rest lies at its foot."""
    _foot(r)
    _shaft(r, 0.48, 2.75, 1.02, 0.94, 3, snap=(0.55, 0.7))
    r.tumbled(0.95, 0.65, (0.62, 0.5, 0.45))
    r.tumbled(0.85, -0.75, (0.45, 0.42, 0.34))
    r.scraps(5, 0.95, 1.25)


def column_c(r):
    """A stump with a drum rolled off it."""
    _foot(r)
    _shaft(r, 0.48, 1.35, 1.02, 0.98, 1, snap=(0.4, 2.4))
    r.at(0.55, 1.15, 0.38, yaw=25, pitch=0, roll=88)
    r.prism(-0.42, 0.42, 0.94, 0.92, edge=0.04)
    r.at()
    r.scraps(5, 0.95, 1.3)


def column_fallen(r):
    """A whole shaft lying in its drums, the head beyond it."""
    y = -1.75
    for i, (long, w) in enumerate(((0.95, 1.0), (0.85, 0.95), (0.8, 0.92))):
        r.at(r.u(-0.1, 0.1), y + long / 2, w * 0.34, yaw=r.u(-9, 9), pitch=-90 + r.u(-4, 4))
        r.prism(-long / 2, long / 2, w, w * 0.97, edge=0.04, snap=(0.35, 1.0) if i == 0 else None)
        for k in range(4):
            a = k * math.pi / 2
            r.groove((math.cos(a) * w / 2, math.sin(a) * w / 2, 0), (0.045, 0.13, long - 0.24), a)
        y += long + r.u(0.06, 0.16)
    r.at(0.15, y + 0.4, 0.42, yaw=20, pitch=-64)
    r.prism(-0.3, 0.05, 0.85, 1.25, edge=0.04)
    r.prism(0.03, 0.3, 1.35, 1.38, sides=4, edge=0.05)
    r.at()
    r.scraps(6, 0.75, 1.2)


# ---------------------------------------------------------------- obelisks

def _needle(r, z0, z1, w0, w1, glow, snap=None, mark=None):
    """A square tapering shaft with a channel up each face."""
    r.prism(z0, z1, w0, w1, sides=4, edge=0.05, snap=snap)
    lean = math.atan2((w0 - w1) / 2, z1 - z0)
    for k in range(4):
        yaw = k * math.pi / 2

        def face(z):
            d = (w0 + (w1 - w0) * (z - z0) / (z1 - z0)) / 2
            return (math.cos(yaw) * d, math.sin(yaw) * d, z)

        a, b = z0 + 0.12, z1 - (0.35 if snap else 0.1)
        if mark:
            r.diamond(face(mark), 0.36, yaw, -lean, width=0.07, depth=0.05, glow=glow)
            spans = ((a, mark - 0.42), (mark + 0.42, b))
        else:
            spans = ((a, b),)
        for lo, hi in spans:
            if hi > lo:
                r.groove(face((lo + hi) / 2), (0.05, 0.08, hi - lo), yaw, -lean, glow=glow)


def obelisk_a(r):
    r.prism(-0.3, 0.26, 2.0, sides=4, edge=0.06)
    r.prism(0.24, 0.62, 1.6, 1.52, sides=4, edge=0.05)
    _needle(r, 0.6, 3.7, 1.16, 0.8, True, mark=2.15)
    r.prism(3.69, 3.86, 0.96, sides=4, edge=0.04)
    r._hull(r.bm, [(sx * 0.4, sy * 0.4, 3.84) for sx in (-1, 1) for sy in (-1, 1)] + [(sx * 0.03, sy * 0.03, 4.55) for sx in (-1, 1) for sy in (-1, 1)])
    r.scraps(4, 1.05, 1.2)


def obelisk_b(r):
    """Snapped; its light is going, and its point lies beside it."""
    r.prism(-0.3, 0.26, 2.0, sides=4, edge=0.06)
    r.prism(0.24, 0.62, 1.6, 1.52, sides=4, edge=0.05)
    _needle(r, 0.6, 2.4, 1.16, 0.96, True, snap=(0.6, 0.5))
    r.at(1.35, 0.5, 0.36, yaw=65, pitch=0, roll=96)
    r.prism(-0.6, 0.5, 0.92, 0.8, sides=4, edge=0.04, snap=None)
    r._hull(r.bm, [(sx * 0.4, sy * 0.4, 0.48) for sx in (-1, 1) for sy in (-1, 1)] + [(sx * 0.03, sy * 0.03, 1.15) for sx in (-1, 1) for sy in (-1, 1)])
    r.at()
    r.tumbled(0.9, -1.0, (0.5, 0.42, 0.38))
    r.scraps(5, 1.1, 1.4)


# ---------------------------------------------------------------- arches (18 m doorways are scaled to fit)

SPRING, SPAN, RISE, DEEP = 3.3, 4.45, 2.6, 1.0


def _pier(r, side, top=SPRING):
    y = side * 5.2
    r.ashlar((0, y, -0.2), (1.9, 1.85, 1.5), edge=0.1, chips=1, deep=0.12)
    r.ashlar((0, y, top / 2 + 0.2), (1.36, 1.3, top), chips=0)  # no daylight between the courses
    z = 0.55
    while z < top - 0.01:
        h = r.u(0.75, 0.95)
        h = top - z if top - z - h < 0.4 else h
        if r.u(0, 1) < 0.5:
            r.ashlar((0, y, z + h / 2), (1.5, 1.45, h), edge=0.065, chips=1, deep=0.18)
        else:
            for s in (-1, 1):
                r.ashlar((0, y + s * 0.37, z + h / 2), (1.5, 0.75, h), edge=0.065, chips=1, deep=0.18)
        z += h
    r.ashlar((0, y, top + 0.08), (1.75, 1.7, 0.42), edge=0.08, chips=1, deep=0.2)


def _ring(r, keep, n=13):
    """The wedges of the arch; keep(i) says which still stand."""
    for i in range(n):
        if not keep(i):
            continue
        key = i == n // 2
        deep = DEEP * (1.4 if key else r.u(0.94, 1.06))
        wide = 1.55 if key else 1.3 * r.u(0.95, 1.05)
        def wedge(t0, t1, ins, outs, bevel):
            pts = []
            # Chamfered where it meets its neighbours, so the joints read.
            for t, k in ((t0, bevel), (t0 + bevel * 0.12, 0.0), (t1 - bevel * 0.12, 0.0), (t1, bevel)):
                a = math.pi * (1 - t)
                c, s = math.cos(a), math.sin(a)
                for d, w in ((ins + k, wide - k * 2), (outs - k, wide - k * 2)):
                    pts += [(sx * w / 2, c * (SPAN + d), SPRING + 0.25 + s * (RISE + d)) for sx in (-1, 1)]
            r._hull(r.bm, pts)

        wedge(i / n - 0.002, (i + 1) / n + 0.002, 0.0, deep, 0.08)
        if key:
            for yaw in (0.0, math.pi):
                r.diamond((math.cos(yaw) * wide / 2, 0, SPRING + 0.25 + RISE + deep / 2), 0.5, yaw, width=0.13, depth=0.1)


def ruin_arch_a(r):
    _pier(r, -1)
    _pier(r, 1)
    _ring(r, lambda i: True)


def ruin_arch_b(r):
    """Its crown has fallen."""
    _pier(r, -1)
    _pier(r, 1)
    _ring(r, lambda i: i < 5 or i > 9)
    r.tumbled(1.25, 4.9, (1.1, 0.95, 0.8))
    r.tumbled(-1.3, 5.3, (0.9, 0.75, 0.7))
    r.tumbled(1.3, -5.2, (0.95, 0.9, 0.7))


def ruin_arch_lintel(r):
    """Two great posts and a cracked beam."""
    for side in (-1, 1):
        y = side * 5.1
        r.ashlar((0, y, -0.2), (2.1, 1.8, 1.5), edge=0.1, chips=1, deep=0.12)
        r.ashlar((0, y, 1.8), (1.6, 1.4, 2.6), edge=0.08, chips=1, deep=0.15)
        r.ashlar((0, y, 4.15), (1.5, 1.3, 2.2), edge=0.08, chips=1, deep=0.15)
        r.ashlar((0, y, 5.45), (1.85, 1.7, 0.5), edge=0.08, chips=2)
        for yaw in (0.0, math.pi):
            r.groove((math.cos(yaw) * 0.78, y, 2.9), (0.09, 0.2, 3.9), yaw)
    r.ashlar((0, -2.95, 6.2), (1.7, 6.1, 1.1), edge=0.1, chips=2, deep=0.3)
    r.ashlar((0, 3.05, 6.17), (1.66, 5.95, 1.08), edge=0.1, chips=3, deep=0.35, roll=0.012)
    for yaw in (0.0, math.pi):
        for y in (-3.4, 3.4):
            r.diamond((math.cos(yaw) * 0.85, y, 6.18), 0.4, yaw, width=0.13, depth=0.09)


# ---------------------------------------------------------------- walls

def _courses(r, length, thick, top, skip=None, h=0.34):
    """Rows of blocks up to top(y); skip(y0, y1, z) leaves an opening."""
    z, row = -0.2, 0
    while z < 4.0:
        y = -length / 2 - (0.25 if row % 2 else 0.0)
        while y < length / 2:
            w = r.u(0.45, 0.8)
            y1 = min(y + w, length / 2)
            y0 = max(y, -length / 2)
            mid = (y0 + y1) / 2
            if y1 - y0 > 0.16 and z + h * 0.6 < top(mid) and not (skip and skip(y0, y1, z)):
                r.ashlar((r.u(-0.02, 0.02), mid, z + h / 2), (thick * r.u(0.93, 1.03), y1 - y0 + 0.01, h + 0.01), yaw=r.u(-0.02, 0.02), edge=0.03, chips=1, deep=0.3)
            y += w
        z += h
        row += 1


def ruin_wall_a(r):
    """A corner of wall, worn down in steps."""
    _courses(r, 2.4, 0.62, lambda y: 1.75 - max(0.0, y + 0.3) * 0.95)
    for x, y, s in ((0.6, 0.7, 0.42), (0.65, -0.3, 0.32), (0.45, 1.25, 0.36)):
        r.tumbled(x, y, (s * 1.35, s, s * 0.85))
    r.scraps(5, 0.6, 1.1, centre=(0.2, 0.2))


def ruin_wall_b(r):
    """A higher piece with half a window left in it."""
    def gone(y0, y1, z):
        return y1 > -0.05 and y0 < 0.75 and z > 0.95
    _courses(r, 3.2, 0.66, lambda y: 3.0 - abs(y + 0.75) * 0.55 if y < 0.35 else 2.05 - (y - 0.7) * 0.9, gone)
    r.ashlar((0.05, 0.33, 0.98), (0.86, 0.95, 0.16), edge=0.03, chips=1)
    r.tumbled(0.75, 0.6, (0.6, 0.48, 0.4))
    r.tumbled(0.7, -0.6, (0.46, 0.4, 0.32))
    r.scraps(6, 0.7, 1.3, centre=(0.25, 0.3))


# ---------------------------------------------------------------- statues

def _plinth(r):
    r.prism(-0.3, 0.32, 2.7, sides=4, edge=0.07)
    r.prism(0.3, 0.55, 2.2, sides=4, edge=0.06)
    r.prism(0.53, 1.6, 1.86, 1.78, sides=4, edge=0.05)
    r.prism(1.58, 1.86, 2.1, sides=4, edge=0.07)
    for k in range(4):
        yaw = k * math.pi / 2
        d = 0.91
        r.diamond((math.cos(yaw) * d, math.sin(yaw) * d, 1.06), 0.34, yaw, width=0.08, depth=0.06)
        for s in (-1, 1):
            c, q = math.cos(yaw), math.sin(yaw)
            r.groove((c * d - q * s * 0.58, q * d + c * s * 0.58, 1.06), (0.05, 0.42, 0.07), yaw)


def _robe(r, top, folds=13):
    """The gown from the plinth up to top, a share of the way to the waist."""
    def at(t):
        return 0.62 - 0.3 * t ** 0.7, 0.7 - 0.3 * t ** 0.7

    z = lambda t: 1.84 + 1.75 * t
    r.stack([(z(t), 0, 0, *(q * 0.93 for q in at(t))) for t in np.linspace(0, top, 5)])
    for i in range(folds):
        a = (i + r.u(-0.2, 0.2)) / folds * math.tau
        w = r.u(0.075, 0.12)
        pts = []
        for t in np.linspace(0, top, 4):
            rx, ry = at(t)
            sway = a + 0.1 * math.sin(t * 3 + i)
            pts.append((math.cos(sway) * rx * 0.94, math.sin(sway) * ry * 0.94, z(t), w * (1 - 0.55 * t)))
        r.limb(pts)


def _hood(r):
    """A deep cowl over a smooth, veiled face. The head's middle is the origin, facing +X."""
    r.ball((0.02, 0, 0.0), (0.21, 0.17, 0.25))
    r.ball((-0.09, 0, 0.05), (0.29, 0.29, 0.33))
    arc = [(0.17 - 0.1 * abs(math.cos(a)) * (math.sin(a) < 0.2), math.cos(a) * 0.235, 0.03 + math.sin(a) * (0.32 if math.sin(a) > 0 else 0.3), 0.062) for a in np.linspace(-0.9, math.pi + 0.9, 13)]
    r.limb(arc)
    for a, b in zip(arc[:-1], arc[1:]):
        r.limb([a, (a[0] - 0.2, a[1] * 0.9, a[2] * 0.95, 0.07)])
    r.limb([(-0.1, 0, 0.3, 0.1), (-0.3, 0, 0.12, 0.12), (-0.24, 0, -0.25, 0.16)])


def statue_a(r):
    """A veiled warden leaning on a grounded sword."""
    _plinth(r)
    _robe(r, 1.0)
    r.stack([(3.5, 0, 0, 0.31, 0.4), (3.75, 0, 0, 0.27, 0.35), (4.15, 0.0, 0, 0.32, 0.46), (4.42, -0.02, 0, 0.29, 0.5), (4.6, -0.03, 0, 0.17, 0.26), (4.75, -0.02, 0, 0.13, 0.15)])
    r.limb([(math.cos(a) * 0.32, math.sin(a) * 0.4, 3.6, 0.06) for a in np.linspace(0, math.tau, 13)])
    # Mantle: a ring of folds off the shoulders.
    r.stack([(4.0, 0, 0, 0.4, 0.6), (4.2, 0, 0, 0.37, 0.58), (4.42, -0.01, 0, 0.3, 0.5), (4.62, -0.03, 0, 0.17, 0.26)])
    for a in np.linspace(0, math.tau, 21)[:-1]:
        c, s = math.cos(a), math.sin(a)
        r.limb([(c * 0.16 - 0.03, s * 0.24, 4.6, 0.05), (c * 0.3, s * 0.52, 4.38, 0.055), (c * 0.39, s * 0.6, 4.02, 0.06)])
    for s in (-1, 1):
        r.limb([(0.0, s * 0.5, 4.36, 0.15), (0.14, s * 0.58, 3.88, 0.15), (0.5, s * 0.2, 3.62, 0.115), (0.62, s * 0.05, 3.6, 0.09)])
        r.limb([(0.16, s * 0.55, 3.82, 0.13), (0.32, s * 0.42, 3.5, 0.12), (0.36, s * 0.34, 3.28, 0.1)])  # hanging sleeve
    r.ashlar((0.64, 0, 2.66), (0.075, 0.2, 1.62), edge=0.022, chips=0)
    r.ashlar((0.64, 0, 3.42), (0.12, 0.62, 0.1), edge=0.025, chips=0)
    r.limb([(0.64, 0, 3.4, 0.05), (0.64, 0, 3.74, 0.05)])
    r.ball((0.64, 0, 3.8), 0.09)
    r.at(0.03, 0, 4.93, scale=0.88)
    _hood(r)
    r.at()


def statue_b(r):
    """Broken at the knees; the head lies in front."""
    _plinth(r)
    _robe(r, 0.42)
    r.prism(2.45, 2.72, 0.92, 0.88, sides=10, edge=0.03, snap=(0.42, 2.6))
    r.ashlar((0.64, 0, 2.2), (0.075, 0.2, 0.72), edge=0.022, chips=2)
    r.at(1.95, 0.75, 0.3, yaw=-20, pitch=16, roll=-38, scale=1.15)
    _hood(r)
    r.stack([(-0.42, -0.06, 0, 0.17, 0.2), (-0.2, -0.05, 0, 0.16, 0.17)])
    r.at()
    r.tumbled(1.75, -0.65, (0.8, 0.6, 0.5))
    r.tumbled(1.3, -1.35, (0.55, 0.45, 0.4))
    r.scraps(6, 1.6, 1.95)


# ---------------------------------------------------------------- graves and rubble

def _headstone(r, x=0.0, h=1.55, tilt=0.0):
    r.at(x, 0, 0)
    r.m = r.m @ Matrix.Rotation(tilt, 4, "Y")
    w = 0.46
    outline = [(-w, -0.3), (w, -0.3), (w, h * 0.72), (w * 0.55, h), (-w * 0.55, h), (-w, h * 0.72)]
    pts = []
    for d, k in ((-0.15, 0.93), (-0.115, 1.0), (0.115, 1.0), (0.15, 0.93)):
        pts += [(d, y * k, h / 2 + (z - h / 2) * (k * 0.5 + 0.5)) for y, z in outline]
    r._hull(r.bm, pts)
    r.diamond((0.15, 0, h * 0.66), 0.25, width=0.05, depth=0.035)
    for i, half in enumerate((0.27, 0.2)):
        r.groove((0.15, 0, h * 0.36 - i * 0.12), (0.025, half * 2, 0.035))
    r.at()


def grave(r):
    """A sunken ledger stone and its headstone."""
    _headstone(r, -1.05, 1.35, -0.07)
    r.ashlar((-1.05, 0, 0.02), (0.55, 1.2, 0.36), edge=0.04, chips=1)
    r.ashlar((0.0, -0.02, 0.06), (1.15, 0.98, 0.3), tilt=0.03, edge=0.04, chips=1)
    r.ashlar((0.98, 0.04, 0.02), (0.78, 0.96, 0.3), yaw=0.05, tilt=-0.05, edge=0.04, chips=2)
    r.groove((0.0, 0, 0.21), (0.03, 0.05, 0.8), 0, -math.pi / 2)
    r.scraps(5, 0.75, 1.0)


def tombstone(r):
    r.ashlar((0, 0, 0.0), (0.85, 1.35, 0.4), edge=0.045, chips=1)
    r.ashlar((-0.02, 0, 0.28), (0.6, 1.15, 0.24), edge=0.04, chips=1)
    r.at(-0.02, 0, 0.36)
    base = r.m.copy()
    _headstone(r, -0.02, 1.95, -0.03)
    r.m = base
    r.at()
    r.scraps(4, 0.65, 0.8)


def rubble_a(r):
    """A heap of cut blocks where something stood."""
    for x, y, z, s in ((0, 0, 0, (0.95, 0.8, 0.62)), (-0.55, 0.45, 0, (0.75, 0.6, 0.5)), (0.55, -0.5, 0, (0.8, 0.6, 0.5)), (0.6, 0.45, 0, (0.65, 0.55, 0.45)),
                       (-0.5, -0.5, 0, (0.7, 0.6, 0.48)), (-0.05, 0.05, 0.42, (0.8, 0.62, 0.48)), (0.25, -0.1, 0.72, (0.5, 0.45, 0.38))):
        r.tumbled(x, y, s, z)
    r.scraps(9, 0.8, 1.15)


def rubble_b(r):
    """Knee-high scatter: broken paving and block ends."""
    for x, y, s in ((0, 0.1, (0.8, 0.65, 0.3)), (0.65, -0.35, (0.55, 0.45, 0.3)), (-0.65, -0.25, (0.6, 0.45, 0.26)), (-0.3, 0.75, (0.45, 0.4, 0.28)), (0.5, 0.6, (0.4, 0.35, 0.26))):
        r.tumbled(x, y, s, sunk=0.2)
    r.scraps(10, 0.5, 1.15, (0.1, 0.22))


def stair_kerb(r):
    """Round the way down to a crypt (build_crypts.py), level with the ground: opening 2.4 by 4.8 m, front -Y."""
    for s in (-1, 1):
        y = -3.0
        while y < 2.95:
            n = min(y + r.u(0.7, 1.1), 3.0)
            w, top = r.u(0.5, 0.66), r.u(0.0, 0.07)
            r.ashlar((s * (1.2 + w / 2), (y + n) / 2, (top - 0.9) / 2), (w, n - y + 0.01, top + 0.9), edge=0.035, chips=2)
            y = n
    for y in (-2.7, 2.7):
        x = -1.2
        while x < 1.15:
            n = min(x + r.u(0.6, 0.9), 1.2)
            deep = 0.9 if y < 0 else 0.5
            r.ashlar(((x + n) / 2, y, (0.04 - deep) / 2), (n - x + 0.01, 0.58, 0.04 + deep), edge=0.035, chips=2)
            x = n


def stair_leaf(r):
    """Half the slab that seals it: 1.32 by 5.1 m from the seam at x 0 out to +X, cracked across."""
    y = -2.55
    for n in (-0.75, 0.95, 2.55):
        r.ashlar((0.66, (y + n) / 2, r.u(-0.02, 0.0)), (1.31, n - y - 0.012, 0.2), roll=r.u(-0.006, 0.006), edge=0.03, chips=2, deep=0.35)
        y = n
    r.diamond((0.66, 0.1, 0.1), 0.42, 0, -math.pi / 2, width=0.07)


def ruin_paving(r):
    """A patch of old floor, level with the ground."""
    for i in range(3):
        y = -1.45 + (i % 2) * 0.1
        while y < 1.2:
            n = y + r.u(0.75, 1.3)
            if r.u(0, 1) > 0.14:
                r.ashlar((-0.88 + i * 0.88, (y + n) / 2, r.u(-0.05, 0.01)), (0.86, n - y - 0.02, 0.2), tilt=r.u(-0.03, 0.03), roll=r.u(-0.03, 0.03), edge=0.03, chips=2, deep=0.35)
            y = n
    r.scraps(5, 0.9, 1.5, (0.08, 0.16))


rocks.ROCKS.update({
    "column_a": (column_a, 61, 1300, 1024, CUT),
    "column_b": (column_b, 62, 1200, 1024, CUT),
    "column_c": (column_c, 63, 1000, 512, CUT),
    "column_fallen": (column_fallen, 64, 1300, 1024, CUT),
    "obelisk_a": (obelisk_a, 65, 1100, 1024, CUT),
    "obelisk_b": (obelisk_b, 66, 1200, 1024, CUT),
    "ruin_arch_a": (ruin_arch_a, 67, 2600, 1024, GREAT),
    "ruin_arch_b": (ruin_arch_b, 68, 2600, 1024, GREAT),
    "ruin_arch_lintel": (ruin_arch_lintel, 69, 2000, 1024, GREAT),
    "ruin_wall_a": (ruin_wall_a, 70, 1500, 1024, CUT),
    "ruin_wall_b": (ruin_wall_b, 71, 2200, 1024, CUT),
    "statue_a": (statue_a, 72, 2600, 1024, FIGURE),
    "statue_b": (statue_b, 73, 2200, 1024, FIGURE),
    "grave": (grave, 74, 1000, 512, CUT),
    "tombstone": (tombstone, 75, 800, 512, CUT),
    "rubble_a": (rubble_a, 76, 1200, 512, CUT),
    "rubble_b": (rubble_b, 77, 900, 512, CUT),
    "stair_kerb": (stair_kerb, 78, 1200, 1024, CUT),
    "stair_leaf": (stair_leaf, 79, 700, 1024, CUT),
    "ruin_paving": (ruin_paving, 80, 800, 512, CUT),
})
ALL = "column_a column_b column_c column_fallen obelisk_a obelisk_b ruin_arch_a ruin_arch_b ruin_arch_lintel ruin_wall_a ruin_wall_b statue_a statue_b grave tombstone rubble_a rubble_b stair_kerb stair_leaf ruin_paving".split()

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for key in [a for a in args if a in ALL] or ALL:
        rocks.build(key, "--no-export" not in args, Ruin)
