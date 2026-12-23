"""Pieces shared by the loose props in build_props.py: heaps, broken rock, open pipes, gears, bent sheets."""
import math
import os
import random
import sys
from contextlib import contextmanager
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from building_kit import *  # noqa: E402,F403

RUST = [(1.0, 0.95, 0.9), (0.8, 0.72, 0.68), (1.0, 0.85, 0.72), (0.62, 0.6, 0.6)]
RUSTED = (0.42, 0.25, 0.18)     # the plain metal texture, rusted
_T = (1 + 5 ** 0.5) / 2
_ICO = [Vector(v).normalized() for v in ((-1, _T, 0), (1, _T, 0), (-1, -_T, 0), (1, -_T, 0), (0, -1, _T), (0, 1, _T), (0, -1, -_T), (0, 1, -_T), (_T, 0, -1), (_T, 0, 1), (-_T, 0, -1), (-_T, 0, 1))]
_TRI = ((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
        (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1))


@contextmanager
def frame(b, m):
    b.stack.append(b.stack[-1] @ m)
    yield
    b.stack.pop()


def rusty(b):
    return b.tone(b.rnd.choice(RUST), 0.12)


def aim(p, normal, spin=0.0, lean=0.0):
    """Frame at p with Z along normal, spun about it, then leaned (degrees)."""
    q = Vector((0, 0, 1)).rotation_difference(Vector(normal)).to_matrix().to_4x4()
    return Matrix.Translation(p) @ q @ Matrix.Rotation(math.radians(spin), 4, "Z") @ Matrix.Rotation(math.radians(lean), 4, "X")


def chunk(b, mat, p, s, tint=WHITE, flat=0.8, spread=0.15):
    """One broken lump about 2 s across."""
    r = b.rnd
    m = Matrix.Translation(p) @ Matrix.Rotation(r.uniform(0, 6.28), 4, "Z") @ Matrix.Rotation(r.uniform(-0.6, 0.6), 4, "X")
    k = Vector((r.uniform(0.8, 1.25), r.uniform(0.75, 1.1), flat * r.uniform(0.75, 1.15)))
    v = [Vector((q.x * k.x, q.y * k.y, q.z * k.z)) * s * r.uniform(0.78, 1.18) for q in _ICO]
    off = (r.random(), r.random())
    with frame(b, m):
        for t in _TRI:
            b.face(mat, [v[i] for i in t], b.tone(tint, spread), off=off)


class Mound:
    """Lumpy heap: a skin to stand pieces on. at(x, y) gives the surface point and its normal."""

    def __init__(self, rx, ry, h, seed=0, rough=0.25, peak=1.5):
        self.rx, self.ry, self.h, self.seed, self.rough, self.peak = rx, ry, h, seed, rough, peak

    def z(self, x, y):
        a = Vector((x * 0.9, y * 0.9, self.seed * 3.7))
        d = math.hypot(x / self.rx, y / self.ry) * (1 + self.rough * noise.noise(a * 0.8))
        k = max(0.0, 1 - d)
        return self.h * (1 - (1 - k) ** self.peak) * (1 + self.rough * 0.7 * noise.noise(a * 1.7 + Vector((5, 1, 2)))) - 0.12 * min(1, d * d)

    def at(self, x, y):
        e = 0.12
        n = Vector((self.z(x - e, y) - self.z(x + e, y), self.z(x, y - e) - self.z(x, y + e), 2 * e)).normalized()
        return Vector((x, y, self.z(x, y))), n

    def spot(self, rnd, edge=0.95):
        a, d = rnd.uniform(0, math.tau), math.sqrt(rnd.random()) * edge
        return self.at(math.cos(a) * d * self.rx, math.sin(a) * d * self.ry)

    def skin(self, b, mat, tint=WHITE, rings=6, sides=16, spread=0.12, smooth=False):
        rows = []
        for i in range(rings + 1):
            d = 1.12 * i / rings
            row = []
            for j in range(sides):
                a = math.tau * (j + 0.5 * (i % 2)) / sides
                x, y = math.cos(a) * d * self.rx, math.sin(a) * d * self.ry
                row.append(Vector((x, y, self.z(x, y) if i < rings else -0.35)))
            rows.append(row)
        for i in range(rings):
            for j in range(sides):
                q = (j + 1) % sides
                a, c = rows[i], rows[i + 1]
                if i == 0:
                    b.face(mat, [a[0], c[j], c[q]], b.tone(tint, spread), smooth=smooth)
                elif i % 2:
                    b.face(mat, [a[j], c[j], c[q]], b.tone(tint, spread), smooth=smooth)
                    b.face(mat, [a[j], c[q], a[q]], b.tone(tint, spread), smooth=smooth)
                else:
                    b.face(mat, [a[j], c[j], a[q]], b.tone(tint, spread), smooth=smooth)
                    b.face(mat, [a[q], c[j], c[q]], b.tone(tint, spread), smooth=smooth)


def lie(b, mound, make, n, edge=0.9, sink=0.0, lean=14):
    """Lays n pieces on a mound; make(b) builds one round the local origin, flat on Z."""
    for _ in range(n):
        p, nm = mound.spot(b.rnd, edge)
        with frame(b, aim(p - nm * sink, nm, b.rnd.uniform(0, 360), b.rnd.uniform(-lean, lean))):
            make(b)


def pipe(b, a, c, r, tint=WHITE, mat="rust", sides=10, wall=0.13, flange=True):
    """Open-ended pipe: you see down its dark bore."""
    a, c = Vector(a), Vector(c)
    d = (c - a).normalized()
    b.tube(mat, [a, c], r, sides, tint, cap=False)
    u = d.orthogonal().normalized()
    v = d.cross(u)
    ri = r * (1 - wall)
    deep = min((c - a).length * 0.5, r * 5)
    for end, way in ((a, d), (c, -d)):
        ro = r * (1.28 if flange else 1.0)
        if flange:
            b.tube(mat, [end, end + way * r * 0.28], ro, sides, tint, cap=False)
            b.face(mat, [end + way * r * 0.28 + (u * math.cos(t) + v * math.sin(t)) * ro for t in (math.tau * i / sides * (1 if way == d else -1) for i in range(sides))], tint)
        for i in range(sides):
            c0, c1 = ((u * math.cos(t) + v * math.sin(t)) for t in (math.tau * i / sides, math.tau * (i + 1) / sides))
            rim = [end + c0 * ro, end + c0 * ri, end + c1 * ri, end + c1 * ro]
            bore = [end + c0 * ri, end + way * deep + c0 * ri, end + way * deep + c1 * ri, end + c1 * ri]
            cols = [tuple(x * k for x in tint) for k in (0.55, 0.04, 0.04, 0.55)]
            if way != d:
                rim, bore, cols = rim[::-1], bore[::-1], cols[::-1]
            b.face(mat, rim, tint)
            b.face(mat, bore, cols)
        back = [end + way * deep + (u * math.cos(t) + v * math.sin(t)) * ri for t in (math.tau * i / sides for i in range(sides))]
        b.face(mat, back[::-1] if way == d else back, grey(0.03))


def gear(b, r, thick=0.14, teeth=14, spokes=5, mat="rust", tint=WHITE):
    """Cog lying flat on Z at the local origin."""
    h = thick / 2
    ro, rt, ri, hub = r * 0.88, r, r * 0.68, r * 0.24
    out = []
    for i in range(teeth):
        for f, q in ((0.0, ro), (0.28, ro), (0.36, rt), (0.64, rt), (0.72, ro)):
            a = math.tau * (i + f) / teeth
            out.append((math.cos(a) * q, math.sin(a) * q, math.cos(a) * ri, math.sin(a) * ri))
    n = len(out)
    for i in range(n):
        p, q = out[i], out[(i + 1) % n]
        b.face(mat, [(p[0], p[1], -h), (q[0], q[1], -h), (q[0], q[1], h), (p[0], p[1], h)], tint)
        b.face(mat, [(p[0], p[1], h), (q[0], q[1], h), (q[2], q[3], h), (p[2], p[3], h)], tint)
        b.face(mat, [(q[0], q[1], -h), (p[0], p[1], -h), (p[2], p[3], -h), (q[2], q[3], -h)], tint)
    m = 16
    for i in range(m):
        a0, a1 = math.tau * i / m, math.tau * (i + 1) / m
        p, q = (math.cos(a0) * ri, math.sin(a0) * ri), (math.cos(a1) * ri, math.sin(a1) * ri)
        b.face(mat, [(*q, -h), (*p, -h), (*p, h), (*q, h)], tuple(x * 0.7 for x in tint))
    b.tube(mat, [(0, 0, -h * 1.7), (0, 0, h * 1.7)], hub, 10, tint)
    b.tube(mat, [(0, 0, h * 1.7), (0, 0, h * 1.75)], hub * 0.5, 8, grey(0.08))
    for i in range(spokes):
        a = math.tau * i / spokes
        d = Vector((math.cos(a), math.sin(a), 0))
        b.beam(mat, d * hub * 0.8, d * (ri + 0.02), r * 0.14, thick * 0.6, tint)


def sheet(b, w, d, mat="rustplate", bend=0.12, tint=WHITE, nx=4, ny=3, torn=0.12):
    """Crumpled sheet lying on Z, both sides drawn, edges torn."""
    seed = b.rnd.uniform(0, 90)
    curl = b.rnd.uniform(-1, 1) * bend

    def pt(i, j):
        x, y = (i / nx - 0.5) * w, (j / ny - 0.5) * d
        if i in (0, nx) or j in (0, ny):
            x += noise.noise(Vector((i * 1.7, j * 1.3, seed))) * torn * w
            y += noise.noise(Vector((i * 1.1, j * 1.9, seed + 9))) * torn * d
        z = noise.noise(Vector((x * 1.3, y * 1.3, seed + 20))) * bend + curl * (2 * x / w) ** 2
        return Vector((x, y, z))
    under = Vector((0, 0, -0.025))
    off = (b.rnd.random(), b.rnd.random())
    dark = tuple(x * 0.7 for x in tint)
    for i in range(nx):
        for j in range(ny):
            q = [pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)]
            b.face(mat, q, tint, (0, 1, 0), off=off)
            b.face(mat, [p + under for p in q[::-1]], dark, (0, 1, 0), off=off)
    rim = [pt(i, 0) for i in range(nx)] + [pt(nx, j) for j in range(ny)] + [pt(i, ny) for i in range(nx, 0, -1)] + [pt(0, j) for j in range(ny, 0, -1)]
    for p, q in zip(rim, rim[1:] + rim[:1]):
        b.face("rust", [p + under, q + under, q, p], tint)


def valve(b, x, y, z, r=0.28, tint=RED, facing=(0, -1, 0)):
    """Hand wheel on a stem, its hub at (x, y, z)."""
    c, f = Vector((x, y, z)), Vector(facing)
    b.ring("metal", c, f, r, r * 0.2, 14, tint)
    u = f.orthogonal().normalized()
    v = f.cross(u)
    for k in range(2):
        d = (u if k else v) * (r - 0.02)
        b.beam("metal", c - d, c + d, r * 0.13, r * 0.13, tint)
    b.tube("metal", [c + f * 0.05, c - f * 0.3], r * 0.13, 6, IRON)


def bag(b, p, turn=0.0, size=1.0, up=False, tint=WHITE):
    """Full sack: lying on its side, or standing with a tied neck."""
    s = size
    with b.at(*p, turn):
        rings = ([(0.0, 0.21), (0.08, 0.27), (0.35, 0.28), (0.58, 0.22), (0.68, 0.08), (0.73, 0.06), (0.82, 0.13)] if up
                 else [(-0.42, 0.10), (-0.34, 0.24), (-0.12, 0.29), (0.14, 0.29), (0.34, 0.23), (0.42, 0.10)])
        t = b.tone(tint, 0.12)
        prev = None
        for q, r in rings:
            row = []
            for j in range(10):
                a = math.tau * j / 10
                w = 1 + 0.12 * noise.noise(Vector((math.cos(a), math.sin(a), q * 3 + p[0] * 7 + p[1] * 5)))
                if up:
                    row.append(Vector((math.cos(a) * r * w * s, math.sin(a) * r * w * s * 0.85, q * s)))
                else:
                    row.append(Vector((q * s, -math.cos(a) * r * w * s, (0.17 + math.sin(a) * r * 0.62 * w) * s)))
            if prev:
                for j in range(10):
                    k = (j + 1) % 10
                    b.face("sack", [prev[j], prev[k], row[k], row[j]] if up else [prev[j], row[j], row[k], prev[k]], t, smooth=True)
            else:
                b.face("sack", row[::-1] if up else row, t)
            prev = row
        b.face("sack", prev if up else prev[::-1], t)


def drum(b, x, y, z=0.0, tint=WHITE, mat="rustplate", lying=None):
    """Steel drum with two ribs, standing or rolled over (lying: heading in degrees)."""
    m = Matrix.Translation((x, y, z)) if lying is None else Matrix.Translation((x, y, z + 0.31)) @ Matrix.Rotation(math.radians(lying), 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Translation((0, 0, -0.45))
    with frame(b, m):
        b.tube(mat, [(0, 0, 0), (0, 0, 0.9)], 0.3, 12, tint, cap=False)
        for q in (0.0, 0.3, 0.57, 0.87):
            b.tube("rust", [(0, 0, q), (0, 0, q + 0.03)], 0.315, 12, tint)
        b.tube("rust", [(0, 0, 0.88), (0, 0, 0.885)], 0.29, 12, grey(0.6))
        b.tube("metal", [(0.16, 0, 0.885), (0.16, 0, 0.92)], 0.04, 6, BRASS)


def crystal(b, mat, p, d, r, length, tint=WHITE):
    p, d = Vector(p), Vector(d).normalized()
    b.tube(mat, [p - d * 0.1, p + d * length * 0.72, p + d * length], [r, r * 0.85, r * 0.05], 6, tint, cap=False)


def tuft(b, x, y, z, n, h, tint, r=0.12, lean=0.5, mat="leaf"):
    """Spray of pointed leaves."""
    for i in range(n):
        a = math.tau * i / n + b.rnd.uniform(-0.4, 0.4)
        k = b.rnd.uniform(0.7, 1.1)
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-d.y, d.x, 0)) * h * 0.16
        p = Vector((x, y, z)) + d * r * 0.3
        m = p + d * h * lean * 0.45 * k + UP * h * 0.7 * k
        e = p + d * h * lean * 1.2 * k + UP * h * (1.0 - lean * 0.4) * k
        c = b.tone(tint, 0.2)
        dk = tuple(v * 0.45 for v in c)
        b.face(mat, [p - s * 0.4, p + s * 0.4, m + s, m - s], [dk, dk, c, c], (0, 0, 1))
        b.face(mat, [m - s, m + s, e], c, (0, 0, 1))
