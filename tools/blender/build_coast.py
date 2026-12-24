"""Coast life (original designs): coral heads and a reef arch, seaweed, shells.

  blender -b --factory-startup --python tools/blender/build_coast.py -- [name ...] [review=<folder>]

Writes assets/models/doodads/coast/<name>.glb. Helpers come from build_trees.py. Everything is
vertex coloured; model_post_import.gd gives coast_reef and coast_weed their shaders. The reef
shader draws each surface by its kind, kept in UV.x: see KIND.
Wrecks and flotsam are in build_wrecks.py.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector, noise

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUILD, EXPORT = ["bush_small"], False      # build_trees.py builds something as it loads
exec(compile(open(os.path.join(ROOT, "tools", "blender", "build_trees.py"), encoding="utf-8").read(), "build_trees.py", "exec"))
clear_previous()
for ob in list(bpy.data.objects):            # the startup cube, camera and lamp
    bpy.data.objects.remove(ob, do_unlink=True)

OUT = os.path.join(ROOT, "assets", "models", "doodads", "coast")
Z = Vector((0, 0, 1))
KIND = {"crust": 0, "polyp": 1, "brain": 2, "fan": 3, "shell": 4, "flesh": 5}

ROSE, PLUM, AMBER = (0.86, 0.36, 0.42), (0.46, 0.24, 0.56), (0.9, 0.56, 0.18)
TEAL, OLIVE, BLUE = (0.16, 0.5, 0.46), (0.5, 0.52, 0.2), (0.28, 0.42, 0.78)
CREAM, RUST = (0.94, 0.86, 0.68), (0.7, 0.3, 0.16)


def around(a):
    return Vector((math.cos(a), math.sin(a), 0))


def mix(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(x * (1 - k) + y * k for x, y in zip(a, b))


def dim(c, k):
    return tuple(min(1.0, x * k) for x in c)


class Reef(Mesh):
    """A Mesh whose vertices say what kind of surface they are (UV.x)."""

    def __init__(self):
        super().__init__()
        self.kind = "crust"

    def vert(self, co, rgb, uv=None, uv2=None, nrm=None):
        return super().vert(co, rgb, ((KIND[self.kind] + 0.5) / 8.0, 0.5), uv2 or (0.0, 0.0), nrm)

    def done(self, name, root):
        self.to_object(name + "_reef", material("coast_reef", rough=0.6, two_sided=True), root, smooth=True)


def lump(m, centre, radii, col, seed, sides=14, rows=6, rough=0.2, freq=1.6, sink=0.15):
    """A rounded head standing on the ground, its edge sunk. col(t, p) with t 0 at the foot, 1 on top."""
    rx, ry, h = radii
    rings = []
    for i in range(rows):
        t = i / rows
        a = t * math.pi / 2
        ring = []
        for k in range(sides):
            d = around(6.28319 * k / sides)
            q = Vector((d.x * math.cos(a), d.y * math.cos(a), math.sin(a)))
            j = 1 + rough * noise.noise(q * freq + Vector((seed * 3.7, 0, 0)))
            p = centre + Vector((d.x * rx * math.cos(a) ** 0.75 * j, d.y * ry * math.cos(a) ** 0.75 * j, h * math.sin(a) * j - (sink if i == 0 else 0)))
            ring.append(m.vert(p, col(t, p)))
        rings.append(ring)
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(sides):
            m.face([a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]])
    p = centre + Z * h * (1 + rough * noise.noise(Z * freq + Vector((seed * 3.7, 0, 0))))
    peak = m.vert(p, col(1.0, p))
    for k in range(sides):
        m.face([rings[-1][k], rings[-1][(k + 1) % sides], peak])


def crust(seed):
    """Old reef rock: grey-brown, patched with pink and olive growth."""
    def f(t, p):
        n = noise.noise(p * 1.5 + Vector((seed, 3, 0)))
        c = mix((0.36, 0.3, 0.27), (0.56, 0.48, 0.4), t)
        c = mix(c, (0.66, 0.34, 0.4), (n - 0.1) * 2.2)
        return dim(mix(c, (0.38, 0.4, 0.2), (-n - 0.12) * 2.4), 0.6 + 0.45 * t)
    return f


def bommie(m, seed, r, h, lumps=3):
    """The rock a coral head grows on."""
    rnd = random.Random(seed)
    m.kind = "crust"
    lump(m, Vector(), (r, r * 0.85, h), crust(seed), seed, 14, 5, 0.35)
    for k in range(lumps):
        s = r * rnd.uniform(0.35, 0.55)
        lump(m, around(6.28 * k / lumps + rnd.uniform(-0.4, 0.4)) * r * rnd.uniform(0.65, 0.95), (s, s, h * rnd.uniform(0.35, 0.7)), crust(seed + k), seed + k, 9, 4, 0.35)


def staghorn(m, rnd, at, d, length, r, depth, body, tip):
    """Forking antlers, pale at the ends."""
    m.kind = "polyp"
    bend = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(0.1, 0.9))) * 0.3
    mid = at + d * length * 0.5
    d2 = (d + bend).normalized()
    en = mid + d2 * length * 0.5
    last = depth == 0
    c0, c1 = mix(body, tip, 0.12 * (3 - depth)), mix(body, tip, 1.0 if last else 0.12 * (4 - depth))
    tube(m, [at, mid, en], [r, r * 0.84, r * (0.42 if last else 0.72)], 5, lambda h, a, i: dim(mix(c0, c1, h ** 1.6), 0.72 + 0.1 * (3 - depth)))
    if last:
        return
    turn = rnd.uniform(0, 6.28)
    kids = rnd.choice((2, 3)) if depth > 1 else 2
    for k in range(kids):
        out = around(turn + 6.28 * k / kids)
        staghorn(m, rnd, en - d2 * r * 0.4, (d2 * 0.85 + out * rnd.uniform(0.45, 0.8) + Z * 0.3).normalized(), length * rnd.uniform(0.66, 0.86), r * 0.72, depth - 1, body, tip)


def plate(m, seed, foot, centre, r, body, rim, sides=20):
    """A table coral: a wavy dish on a short stalk, the edge pale."""
    m.kind = "polyp"
    tube(m, [foot, foot.lerp(centre, 0.6), centre - Z * r * 0.05], [r * 0.2, r * 0.13, r * 0.26], 7, lambda h, a, i: dim(body, 0.4 + 0.25 * h), cap_top=False)
    tilt = Vector((noise.noise(Vector((seed, 1, 0))), noise.noise(Vector((seed, 5, 0))), 0)) * 0.35

    def ring(k_r, dz, col):
        out = []
        for k in range(sides):
            d = around(6.28319 * k / sides)
            j = 1 + 0.26 * noise.noise(Vector((d.x * 1.8, d.y * 1.8, seed))) + 0.07 * math.sin(k * 2.6 + seed)
            wave = 0.045 * r * math.sin(k * 1.9 + seed) * k_r ** 3
            p = d * r * k_r * j
            out.append(m.vert(centre + p + Z * (dz * r + wave + p.dot(tilt)), col))
        return out
    top = [ring(q, z, c) for q, z, c in ((0.3, 0.02, dim(body, 0.8)), (0.62, 0.05, body), (0.88, 0.1, mix(body, rim, 0.35)), (1.0, 0.13, rim))]
    low = [ring(q, z, c) for q, z, c in ((1.0, 0.09, dim(rim, 0.75)), (0.62, -0.02, dim(body, 0.42)), (0.24, -0.08, dim(body, 0.3)))]
    for a, b in zip(top[:-1], top[1:]):
        for k in range(sides):
            m.face([a[k], b[k], b[(k + 1) % sides], a[(k + 1) % sides]])
    m.face(top[0])
    rows = [top[-1]] + low
    for a, b in zip(rows[:-1], rows[1:]):
        for k in range(sides):
            m.face([a[k], b[k], b[(k + 1) % sides], a[(k + 1) % sides]])


def brain(m, seed, at, r, body, groove, squash=0.8):
    m.kind = "brain"
    lump(m, at, (r, r * 0.92, r * squash * 1.25), lambda t, p: dim(mix(groove, body, 0.35 + 0.65 * t), 0.62 + 0.42 * t), seed, 18, 7, 0.14, 1.4, r * 0.25)


def fan(m, seed, foot, face, size, body, vein):
    """A sea fan: a lace sheet (the shader cuts the holes) with thick veins, square to face."""
    rnd = random.Random(seed)
    side = Vector((-face.y, face.x, 0)).normalized()
    n = 13

    def at(a, q):
        reach = size * (1 + 0.16 * noise.noise(Vector((a * 2.2, seed, 0))) - 0.13 * abs(a)) * q
        p = foot + side * math.sin(a) * reach + Z * math.cos(a) * reach
        return p + face * size * 0.16 * math.sin(a * 2.0 + seed) * q
    m.kind = "fan"
    rows = []
    for q in (0.08, 0.3, 0.55, 0.8, 1.0):
        rows.append([m.vert(at(-1.15 + 2.3 * k / (n - 1), q), mix(vein, body, q), uv2=((-1.15 + 2.3 * k / (n - 1)) * 0.5 + 0.7, q * size)) for k in range(n)])
    for a, b in zip(rows[:-1], rows[1:]):
        for k in range(n - 1):
            m.face([a[k], a[k + 1], b[k + 1], b[k]])
    m.kind = "polyp"
    tube(m, [foot - Z * 0.15, at(0, 0.16)], [size * 0.045, size * 0.035], 5, lambda h, a, i: dim(vein, 0.8))
    for k in range(5):
        a = -0.95 + 1.9 * k / 4 + rnd.uniform(-0.1, 0.1)
        tube(m, [at(a * 0.25, 0.08), at(a * 0.75, 0.35), at(a, 0.66), at(a * 1.05, 0.93)], [size * s for s in (0.03, 0.022, 0.014, 0.006)], 4, lambda h, x, i: mix(vein, body, h * 0.6))


def sponge(m, rnd, foot, d, length, r, body):
    """A tube sponge: open at the top, dark inside."""
    m.kind = "polyp"
    top = foot + d * length
    lip = dim(body, 1.25)
    rings = tube(m, [foot, foot + d * length * 0.35, foot + d * length * 0.75, top], [r * 0.6, r * 0.92, r, r * 1.12], 9,
                 lambda h, a, i: dim(mix(body, lip, h ** 2), 0.5 + 0.5 * h), wobble=0.22, seed=rnd.random() * 99, cap_top=False)
    rim = rings[-1]
    inner = [m.vert(top + (v.co - top) * 0.68 - d * r * 0.05, dim(body, 0.75)) for v in rim]
    deep = [m.vert(top + (v.co - top) * 0.5 - d * r * 1.5, dim(body, 0.12)) for v in rim]
    for a, b in ((rim, inner), (inner, deep)):
        for k in range(len(rim)):
            j = (k + 1) % len(rim)
            m.face([a[k], a[j], b[j], b[k]])
    m.face(deep)


def sponges(m, seed, at, count, length, r, body, lean=0.35):
    rnd = random.Random(seed)
    for k in range(count):
        out = around(6.28 * k / count + rnd.uniform(-0.4, 0.4))
        f = 0.3 if k == 0 else 1.0
        sponge(m, rnd, at + out * r * 1.5 * f - Z * 0.1, (Z + out * lean * f * rnd.uniform(0.5, 1.3)).normalized(), length * rnd.uniform(0.5, 1.0) * (1.2 if k == 0 else 1), r * rnd.uniform(0.75, 1.1), body)


# ---------------------------------------------------------------- coral heads

def coral_table(name, seed):
    m, root = Reef(), new_root(name, None)
    bommie(m, seed, 1.0, 0.55)
    plate(m, seed, Vector((0.1, 0, 0.3)), Vector((0.2, 0.1, 1.35)), 1.15, TEAL, (0.72, 0.86, 0.62))
    plate(m, seed + 1, Vector((-0.5, -0.4, 0.2)), Vector((-0.75, -0.55, 0.95)), 0.72, dim(TEAL, 1.15), (0.78, 0.86, 0.6))
    plate(m, seed + 2, Vector((0.6, -0.6, 0.1)), Vector((0.95, -0.75, 0.62)), 0.55, OLIVE, (0.86, 0.84, 0.5))
    brain(m, seed, Vector((-0.55, 0.75, 0)), 0.42, ROSE, dim(ROSE, 0.4))
    sponges(m, seed, Vector((-1.1, 0.15, 0)), 4, 0.5, 0.09, AMBER)
    m.done(name, root)
    return root


def coral_stag(name, seed, body, tip, depth=3):
    m, root = Reef(), new_root(name, None)
    rnd = random.Random(seed)
    bommie(m, seed, 0.85, 0.42)
    for k in range(8):
        out = around(6.28 * k / 8 + rnd.uniform(-0.3, 0.3))
        q = 0.1 if k == 0 else rnd.uniform(0.3, 0.65)
        staghorn(m, rnd, out * q + Z * (0.42 - 0.42 * q), (Z + out * (0.2 if k == 0 else rnd.uniform(0.35, 0.95))).normalized(), rnd.uniform(0.48, 0.62), 0.085, depth, body, tip)
    m.done(name, root)
    return root


def coral_brain(name, seed):
    m, root = Reef(), new_root(name, None)
    bommie(m, seed, 1.15, 0.35, 4)
    brain(m, seed, Vector((-0.2, 0.1, 0.1)), 0.95, (0.74, 0.7, 0.32), (0.2, 0.26, 0.12))
    brain(m, seed + 1, Vector((0.85, -0.45, 0)), 0.55, (0.36, 0.62, 0.44), (0.1, 0.22, 0.18))
    brain(m, seed + 2, Vector((0.65, 0.85, 0)), 0.4, ROSE, dim(ROSE, 0.35))
    fan(m, seed, Vector((-1.0, -0.5, 0.15)), Vector((0.5, -0.85, 0)), 0.85, PLUM, dim(PLUM, 0.5))
    sponges(m, seed + 5, Vector((0.2, -1.05, 0)), 3, 0.42, 0.08, (0.85, 0.42, 0.2))
    m.done(name, root)
    return root


def coral_fan(name, seed):
    m, root = Reef(), new_root(name, None)
    bommie(m, seed, 0.9, 0.5)
    fan(m, seed, Vector((0.05, 0.1, 0.35)), Vector((0.15, -1, 0)).normalized(), 1.75, (0.82, 0.24, 0.32), (0.4, 0.07, 0.14))
    fan(m, seed + 3, Vector((-0.55, -0.3, 0.25)), Vector((-0.55, -0.85, 0)).normalized(), 1.15, (0.9, 0.5, 0.2), (0.5, 0.18, 0.08))
    fan(m, seed + 7, Vector((0.65, -0.3, 0.2)), Vector((0.6, -0.8, 0)).normalized(), 0.95, PLUM, dim(PLUM, 0.45))
    brain(m, seed, Vector((0.1, -0.85, 0)), 0.36, (0.74, 0.7, 0.32), (0.2, 0.26, 0.12))
    m.done(name, root)
    return root


def coral_sponge(name, seed):
    m, root = Reef(), new_root(name, None)
    bommie(m, seed, 0.95, 0.5)
    sponges(m, seed, Vector((0, 0.1, 0.4)), 7, 1.35, 0.17, (0.82, 0.5, 0.15), 0.28)
    sponges(m, seed + 1, Vector((-0.75, -0.4, 0.1)), 5, 0.7, 0.12, PLUM)
    sponges(m, seed + 2, Vector((0.75, -0.45, 0.1)), 5, 0.55, 0.13, ROSE)
    plate(m, seed, Vector((0.6, 0.6, 0.2)), Vector((0.85, 0.7, 0.72)), 0.55, BLUE, (0.7, 0.8, 0.95))
    m.done(name, root)
    return root


def coral_arch(name, seed):
    """A reef arch 6 m across, spanning Y, grown over with everything the reef has."""
    m, root = Reef(), new_root(name, None)
    rnd = random.Random(seed)
    m.kind = "crust"
    n = 25
    pts = []
    for i in range(n):
        a = math.pi * i / (n - 1)
        pts.append(Vector((0.25 * math.sin(a * 2 + 1), -2.65 * math.cos(a) * (1 + 0.06 * math.sin(a)), 3.75 * math.sin(a) ** 0.72 - 0.4)))
    col = crust(seed)
    rr = [0.6 + 0.62 * abs(math.cos(math.pi * i / (n - 1))) ** 1.6 + 0.08 * math.sin(i * 1.3) for i in range(n)]
    rings = tube(m, pts, rr, 20, lambda h, a, i: (1, 1, 1), cap_top=False)
    for i, ring in enumerate(rings):
        for v in ring:
            d = v.co - pts[i]
            v.co = pts[i] + d * (1 + 0.45 * noise.noise(v.co * 0.9 + Vector((seed, 0, 0))) + 0.34 * abs(noise.noise(v.co * 1.9)) - 0.5 * max(0.0, noise.noise(v.co * 2.9 + Vector((9, 0, 0))) - 0.15))
            m.col[v] = dim(col(0.5 + 0.5 * max(-1, min(1, d.normalized().z)), v.co * 1.6), 0.75 + 1.3 * noise.noise(v.co * 2.9 + Vector((9, 0, 0))) * -0.5 + 0.1)

    def top(i, lean=0.0):
        """A spot on the upper or outer side of the arch at ring i."""
        out = ((pts[i] - Vector((0, 0, 1.2))).normalized() + Vector((lean, 0, 0))).normalized()
        best = max(rings[i], key=lambda v: (v.co - pts[i]).normalized().dot(out))
        return best.co - out * 0.12, out
    for i, lean, r, body in ((6, 0.3, 0.8, TEAL), (17, -0.3, 0.85, OLIVE), (3, 1.4, 0.5, OLIVE), (20, 1.6, 0.6, TEAL), (4, -1.6, 0.6, BLUE), (21, -1.5, 0.5, dim(TEAL, 1.2))):
        p, out = top(i, lean)
        plate(m, seed + i, p, p + (out + Z).normalized() * r * 0.6, r, body, mix(body, CREAM, 0.7), 14)
    for i, lean, body in ((9, 0.3, AMBER), (14, -0.5, (0.8, 0.4, 0.5))):
        p, out = top(i, lean)
        for k in range(4):
            staghorn(m, rnd, p, (out + around(k * 1.6) * 0.6).normalized(), 0.36, 0.06, 2, body, CREAM)
    for i, lean in ((5, 1.2), (19, -1.2), (12, 0.9), (2, -1.5), (22, 1.3)):
        p, out = top(i, lean)
        fan(m, seed + i, p, Vector((1 if lean > 0 else -1, 0.25, 0)).normalized(), 0.8, (0.76, 0.24, 0.32) if i % 2 else PLUM, (0.36, 0.07, 0.16))
    for i, lean in ((8, 0.6), (16, 0.7), (18, 1.7), (7, -1.6)):
        p, out = top(i, lean)
        sponges(m, seed + i, p, 3, 0.45, 0.09, (0.8, 0.5, 0.16) if i % 2 else ROSE)
    for y, x in ((-3.3, 0.6), (3.2, -0.7), (3.4, 0.5)):
        brain(m, seed + int(y * 10), Vector((x, y, 0)), rnd.uniform(0.4, 0.6), (0.74, 0.7, 0.32), (0.2, 0.26, 0.12))
    m.done(name, root)
    return root


# ---------------------------------------------------------------- weed

def ribbon(m, pts, width, col, r, face=None, ruffle=0.0, flutter=1.0):
    """A strip of weed along pts; UV2 = (its own random number, how freely it moves)."""
    prev = None
    n = len(pts) - 1
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized()
        side = (face or Z).cross(d)
        side = side.normalized() if side.length > 0.05 else Vector((1, 0, 0))
        t = i / n
        w = width * (0.45 + 1.3 * t if t < 0.4 else 0.97 * max(0.0, 1 - ((t - 0.4) / 0.6) ** 2.5) + 0.03)
        lift = side.cross(d) * ruffle * width * math.sin(i * 2.3 + r * 30)
        ring = [m.vert(p + side * w * s * 0.5 + lift * s, dim(col(t), 0.92 if s < 0 else 1.05), (0.5, t), (r, t * flutter)) for s in (-1, 1)]
        if prev:
            m.face([prev[0], prev[1], ring[1], ring[0]])
        prev = ring


def weed_done(m, name, root):
    m.to_object(name + "_weed", material("coast_weed", rough=0.5, two_sided=True), root, smooth=True)


def eelgrass(name, seed, blades=70, spread=1.3, height=0.62):
    rnd = random.Random(seed)
    m, root = Mesh(), new_root(name, None)
    for k in range(blades):
        a = rnd.uniform(0, 6.28)
        base = around(a) * spread * 0.5 * math.sqrt(rnd.random())
        h = height * rnd.uniform(0.5, 1.0)
        lean = around(a + rnd.uniform(-1, 1)) * h * rnd.uniform(0.15, 0.6)
        hue = rnd.uniform(0.24, 0.33)
        ribbon(m, bezier(base - Z * 0.05, base + Z * h * 0.5, base + lean * 0.5 + Z * h, base + lean + Z * h * 0.85, 4), rnd.uniform(0.028, 0.045),
               lambda t, hue=hue: hsv(hue, 0.6, 0.2 + 0.36 * t), rnd.random(), around(rnd.uniform(0, 6.28)))
    weed_done(m, name, root)
    return root


def wrack(name, seed, fronds=26, size=0.75):
    """Bladder wrack: forking olive straps with float bladders, in a low mop."""
    rnd = random.Random(seed)
    m, root = Mesh(), new_root(name, None)

    def frond(at, d, length, w, depth, r):
        en = at + d * length
        en.z = max(en.z, 0.03)
        c0 = hsv(0.13 + 0.03 * r, 0.75, 0.2 + 0.09 * (2 - depth))
        c1 = hsv(0.13 + 0.03 * r, 0.72, 0.32 + 0.12 * (2 - depth))
        ribbon(m, [at, at.lerp(en, 0.5) + Z * length * 0.08, en], w, lambda t: mix(c0, c1, t), r, Z, 0.15, 0.4)
        if rnd.random() < 0.55:
            blob(m, en, (w * 0.42, w * 0.42, w * 0.42), lambda *a: hsv(0.12, 0.62, 0.55), 1, 0.0)
        if depth:
            for s in (-1, 1):
                q = (d + Vector((-d.y, d.x, 0)) * s * rnd.uniform(0.35, 0.7) - Z * 0.22).normalized()
                frond(en - d * 0.02, q, length * 0.72, w * 0.85, depth - 1, r)
    for k in range(fronds):
        out = around(6.28 * k / fronds + rnd.uniform(-0.2, 0.2))
        frond(out * 0.05, (out + Z * rnd.uniform(0.15, 1.1)).normalized(), size * rnd.uniform(0.32, 0.5), 0.06, 2, rnd.random())
    weed_done(m, name, root)
    return root


def kelp_heap(name, seed, straps=20, size=1.5):
    """Kelp thrown up by a storm: long ruffled straps lying over each other from their holdfasts."""
    rnd = random.Random(seed)
    m, root = Mesh(), new_root(name, None)
    for k in range(straps):
        a = rnd.choice((0.3, 2.6, 4.4)) + rnd.uniform(-0.75, 0.75)
        at = around(rnd.uniform(0, 6.28)) * size * 0.16 * rnd.random()
        turn = rnd.uniform(-0.5, 0.5)
        length = size * rnd.uniform(0.6, 1.0)
        pts = [at + Z * 0.16]
        for i in range(8):
            step = around(a) * length / 8
            a += turn * 0.35 + rnd.uniform(-0.15, 0.15)
            t = (i + 1) / 8
            pts.append(pts[-1] + step)
            pts[-1].z = 0.035 + 0.2 * math.exp(-t * 3.5) + 0.05 * abs(math.sin(i * 1.7 + k)) + 0.004 * k
        hue, lit = rnd.uniform(0.07, 0.13), rnd.uniform(0.8, 1.15)
        ribbon(m, pts, rnd.uniform(0.13, 0.21), lambda t: hsv(hue, 0.78, (0.2 + 0.24 * t) * lit), rnd.random(), Z, 0.12, 0.12)
    for k in range(7):
        out = around(6.28 * k / 7)
        tube(m, [out * 0.04 + Z * 0.26, out * 0.13 + Z * 0.13, out * 0.25 + Z * 0.02], [0.035, 0.028, 0.012], 5, lambda h, a, i: hsv(0.08, 0.65, 0.3))
    weed_done(m, name, root)
    return root


# ---------------------------------------------------------------- shells

def spiral(m, seed, at, size, turns, body, lip, axis_tilt=1.25, yaw=0.0, spikes=True):
    """A sea snail's shell lying on its side: a tube that widens as it winds down its axis."""
    m.kind = "shell"
    n = int(turns * 12)
    turn = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(axis_tilt, 4, "Y")
    pts, rr = [], []
    for i in range(n + 1):
        g = math.exp(-(n - i) / 12 * 0.55)
        a = 6.28319 * i / 12
        pts.append(turn @ Vector((math.cos(a) * 0.23 * g, math.sin(a) * 0.23 * g, 0.62 - 0.78 * g)) * 1.0)
        rr.append(0.25 * g * size)
    pts = [at + (p - at) * size for p in pts]
    rings = tube(m, pts, rr, 9, lambda h, a, i: dim(mix(body, CREAM, 0.5 + 0.5 * math.sin(a * 6.283 * 3)), 0.75 + 0.3 * h), cap_top=False)
    mouth = rings[-1]
    c = sum((v.co for v in mouth), Vector()) / len(mouth)
    d = (pts[-1] - pts[-2]).normalized()
    flare = [m.vert(c + (v.co - c) * 1.35 + d * size * 0.06, lip) for v in mouth]
    deep = [m.vert(c + (v.co - c) * 0.7 - d * size * 0.12, dim(lip, 0.3)) for v in mouth]
    for a, b in ((mouth, flare), (flare, deep)):
        for k in range(9):
            m.face([a[k], a[(k + 1) % 9], b[(k + 1) % 9], b[k]])
    m.face(deep)
    if spikes:
        axis = (turn.to_3x3() @ Z).normalized()
        for i in range(n - 13, n, 2):
            out = pts[i] - at
            out = (out - axis * out.dot(axis)).normalized()
            tube(m, [pts[i] + (out + axis * 0.5) * rr[i] * 0.7, pts[i] + (out + axis * 0.7) * rr[i] * 1.55], [rr[i] * 0.3, rr[i] * 0.03], 5, lambda h, a, k: mix(body, CREAM, 0.4 + 0.6 * h))


def scallop(m, at, r, yaw, tilt, body, ribs=9, cup=0.32, hinge=0.0):
    """One ribbed valve, hinge at its origin, opening along +X, hollow side down."""
    m.kind = "shell"
    turn = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y")
    n = ribs * 2 + 1
    rows = []
    for j, q in enumerate((0.06, 0.35, 0.65, 0.88, 1.0)):
        row = []
        for k in range(n):
            a = -1.25 + 2.5 * k / (n - 1)
            rib = 1 if k % 2 else 0
            reach = r * q * (1.0 - 0.1 * a * a) * (1 + (0.09 * rib if j == 4 else 0))
            z = r * cup * math.sin(min(1.0, q * 1.02) * math.pi * 0.86 + 0.25) * (1 - 0.35 * abs(a)) + r * 0.05 * rib * q
            row.append(m.vert(turn @ Vector((math.cos(a) * reach, math.sin(a) * reach, z)), dim(mix(body, CREAM, (0.55 if rib else 0.1) + 0.3 * math.sin(q * 14)), 0.6 + 0.45 * q)))
        rows.append(row)
    for a, b in zip(rows[:-1], rows[1:]):
        for k in range(n - 1):
            m.face([a[k], b[k], b[k + 1], a[k + 1]])


def starfish(m, at, r, yaw, body, arms=5):
    m.kind = "polyp"
    n = arms * 4
    low, mid = [], []
    for k in range(n):
        a = yaw + 6.28319 * k / n
        q = (1.0, 0.46, 0.27, 0.46)[k % 4]
        low.append(m.vert(at + around(a) * r * q - Z * 0.01, dim(body, 0.6)))
        mid.append(m.vert(at + around(a) * r * q * 0.62 + Z * r * (0.09 if k % 4 == 0 else 0.14), body if k % 4 else mix(body, CREAM, 0.4)))
    for k in range(n):
        m.face([low[k], low[(k + 1) % n], mid[(k + 1) % n], mid[k]])
    c = m.vert(at + Z * r * 0.22, mix(body, CREAM, 0.35))
    for k in range(n):
        m.face([mid[k], mid[(k + 1) % n], c])


def urchin(m, rnd, at, r, body):
    m.kind = "shell"
    blob(m, at + Z * r * 0.55, (r * 0.6, r * 0.6, r * 0.5), lambda *a: dim(body, 0.7), 1, 0.05)
    for d in fib_dirs(34, 3):
        if d.z > -0.25:
            p = at + Z * r * 0.55 + Vector((d.x, d.y, d.z * 0.85)) * r * 0.55
            tube(m, [p, p + d * r * rnd.uniform(0.55, 0.85)], [r * 0.045, r * 0.008], 3, lambda h, a, i: mix(body, CREAM, h * 0.6), cap_top=False)


def shell_conch(name, seed):
    m, root = Reef(), new_root(name, None)
    spiral(m, seed, Vector((0, 0, 0.3)), 1.0, 4.5, (0.78, 0.42, 0.22), (0.95, 0.6, 0.55), 1.35, 0.4)
    spiral(m, seed + 1, Vector((0.75, -0.45, 0.11)), 0.36, 4, (0.5, 0.36, 0.5), (0.85, 0.7, 0.8), 1.4, 2.4, False)
    m.done(name, root)
    return root


def shell_clam(name, seed):
    """A giant clam, gaping, its mantle spread along the lip."""
    m, root = Reef(), new_root(name, None)
    body = (0.62, 0.56, 0.46)
    n, L, W = 33, 0.62, 0.42
    m.kind = "shell"
    for s in (-1, 1):
        rows = []
        for j, q in enumerate((0.0, 0.3, 0.6, 0.85, 1.0)):
            row = []
            for k in range(n):
                u = -1 + 2 * k / (n - 1)
                fold = math.sin(u * math.pi * 3.5 + 1.57)
                bulge = math.sin(q * 2.0) * (1 - 0.55 * u * u)
                x = L * u * (0.72 + 0.3 * q)
                y = s * (W * bulge * (1 + 0.15 * fold * q) - 0.0 + 0.02)
                z = -0.08 + (0.62 + 0.1 * fold) * q * (1 - 0.38 * u * u)
                row.append(m.vert(Vector((x, y * (0.95 + 0.3 * q), z)), dim(mix(body, CREAM, 0.5 * q + 0.2 * fold), 0.55 + 0.5 * q)))
            rows.append(row)
        for a, b in zip(rows[:-1], rows[1:]):
            for k in range(n - 1):
                m.face([a[k], a[k + 1], b[k + 1], b[k]] if s < 0 else [b[k], b[k + 1], a[k + 1], a[k]])
        # The mantle: from the lip, over and down into the shell.
        m.kind = "flesh"
        lip = rows[-1]
        prev = lip
        for inn, up, c in ((0.88, 0.035, (0.1, 0.5, 0.62)), (0.55, -0.01, (0.16, 0.22, 0.66)), (0.12, -0.12, (0.22, 0.1, 0.4))):
            row = [m.vert(Vector((v.co.x * 0.95, v.co.y * inn, v.co.z + up)), dim(c, 0.8 + 0.35 * math.sin(k * 1.3) ** 2)) for k, v in enumerate(lip)]
            for k in range(n - 1):
                m.face([prev[k], prev[k + 1], row[k + 1], row[k]])
            prev = row
        m.kind = "shell"
    m.kind = "crust"
    lump(m, Vector((0.1, 0, 0)), (0.75, 0.6, 0.16), crust(seed), seed, 12, 4, 0.4)
    m.done(name, root)
    return root


def shell_scatter(name, seed):
    m, root = Reef(), new_root(name, None)
    rnd = random.Random(seed)
    starfish(m, Vector((0.1, 0.05, 0.02)), 0.3, 0.4, (0.84, 0.36, 0.14))
    starfish(m, Vector((-0.62, 0.42, 0.02)), 0.18, 1.3, (0.56, 0.22, 0.42))
    scallop(m, Vector((-0.45, -0.3, 0.02)), 0.26, 0.7, 0.0, ROSE)
    scallop(m, Vector((0.6, 0.35, 0.03)), 0.2, 2.6, 0.1, (0.85, 0.55, 0.25))
    scallop(m, Vector((0.35, -0.6, 0.02)), 0.17, 4.2, 0.0, (0.55, 0.4, 0.5))
    spiral(m, seed, Vector((0.62, -0.25, 0.08)), 0.27, 4, (0.62, 0.44, 0.28), (0.95, 0.75, 0.62), 1.4, 1.0, False)
    urchin(m, rnd, Vector((-0.15, 0.62, 0)), 0.17, (0.3, 0.12, 0.36))
    m.done(name, root)
    return root


ALL = {
    "coral_table": lambda n: coral_table(n, 3),
    "coral_stag_a": lambda n: coral_stag(n, 5, AMBER, (1.0, 0.9, 0.62)),
    "coral_stag_b": lambda n: coral_stag(n, 11, (0.36, 0.34, 0.72), (0.8, 0.86, 1.0)),
    "coral_brain": lambda n: coral_brain(n, 7),
    "coral_fan": lambda n: coral_fan(n, 4),
    "coral_sponge": lambda n: coral_sponge(n, 9),
    "coral_arch": lambda n: coral_arch(n, 6),
    "eelgrass": lambda n: eelgrass(n, 2),
    "bladder_wrack": lambda n: wrack(n, 3),
    "kelp_heap": lambda n: kelp_heap(n, 8),
    "shell_conch": lambda n: shell_conch(n, 1),
    "shell_clam": lambda n: shell_clam(n, 2),
    "shell_scatter": lambda n: shell_scatter(n, 5),
}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in [a for a in args if "=" not in a] or list(ALL):
        ob = ALL[name](name)
        bpy.context.view_layer.update()
        export_glb(ob, os.path.join(OUT, name + ".glb"))
        pts = [c.matrix_world @ Vector(b) for c in ob.children_recursive for b in c.bound_box]
        print("COAST", name, sum(len(p.vertices) - 2 for c in ob.children for p in c.data.polygons),
              [round(max(p[i] for p in pts) - min(p[i] for p in pts), 2) for i in range(3)])


main()
