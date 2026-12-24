"""Builds the map rocks: boulders, crags, spires, stalagmites and stone arches.

Run in a background Blender, so an open one is left alone:
  blender -b --factory-startup -P tools/blender/build_rocks.py -- [--no-export] [name ...]
No names builds them all, to assets/models/doodads/rocks/<name>.glb.
build_bones.py builds bones on the same sculptor.

Each rock is sculpted from convex chunks (hulls of random points), fused with a
voxel remesh, then carved: chiselled facets, strata ledges, cracks and grain.
A decimated copy ships, wearing two sheets baked from the sculpt:
  <name>_paint   R ambient occlusion, G edge wear (0.5 = flat), B facet tone and cracks
  <name>_normal  tangent-space normal
The paint sheet's alpha is 1, less where build_ruins.py lets Aether glow.
The stone's colour is NOT in the model: data/tilesets/RockTint.gd takes it from
the map style's own cliff and ground sheets, so one set serves every biome.
Blender metres, Z up; an arch spans Y (Godot Z), as the doorway code expects.
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "doodads", "rocks")
MAT = "rock_stone"
POOL = {"lava": "rock_lava", "water": "rock_water", "aether": "rock_aether", "pit": "rock_pit"}


# ---------------------------------------------------------------- noise

def _hash(i, seed):
    """Lattice hash of integer points (n,3) to 0..1."""
    h = (i[:, 0] * 374761393 + i[:, 1] * 668265263 + i[:, 2] * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def noise(p, freq, seed, octaves=1):
    """Value noise, -1..1."""
    total, amp, norm = np.zeros(len(p)), 1.0, 0.0
    for o in range(octaves):
        q = p * freq * (2 ** o) + 1000.0
        i = np.floor(q).astype(np.int64)
        f = q - i
        f = f * f * (3 - 2 * f)
        v = np.zeros(len(p))
        for c in range(8):
            d = np.array([c & 1, (c >> 1) & 1, (c >> 2) & 1])
            w = np.prod(np.where(d, f, 1 - f), axis=1)
            v += w * _hash(i + d, seed + o * 17)
        total += (v * 2 - 1) * amp
        norm += amp
        amp *= 0.5
    return total / norm


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- chunks

class Rock:
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.seed = seed
        self.bm = bmesh.new()
        self.cuts = None   # bones: a mesh of what to cut away after fusing
        self.slots = []    # ruins: slots pressed into the stone: (slot to world, (depth, half width, half height), glows)
        self.pools = []    # flat sheets of lava, water, Aether or dark: (kind, outline)

    def chunk(self, at, size, points=16, taper=0.0, lean=(0, 0), yaw=None, flat_top=False, box=0.0, foot=False):
        """One angular lump: the hull of random points on an ellipsoid.
        box 0..1 pulls it toward a block; taper narrows the top."""
        r = self.rng
        d = r.normal(size=(points, 3))
        d /= np.linalg.norm(d, axis=1)[:, None]
        if box:
            cube = d / np.abs(d).max(axis=1)[:, None]
            d = d * (1 - box) + cube * box
        d *= r.uniform(0.86, 1.0, (points, 1))
        if flat_top:
            d[:, 2] = np.minimum(d[:, 2], r.uniform(0.6, 0.72))
        if foot:
            # Below the middle a rock keeps its width down into the ground.
            low = d[:, 2] < 0
            wide = np.linalg.norm(d[:, :2], axis=1)
            d[low, :2] *= (np.maximum(wide[low], r.uniform(0.86, 1.0, low.sum())) / np.maximum(wide[low], 0.05))[:, None]
            a = np.arange(9) / 9 * math.tau + r.uniform(-0.2, 0.2, 9)
            rim = r.uniform(0.82, 0.98, 9)
            d = np.vstack([d, np.stack([np.cos(a) * rim, np.sin(a) * rim, np.full(9, -0.95)], 1)])
        t = (d[:, 2] + 1) / 2
        d[:, :2] *= (1 - taper * t)[:, None]
        p = d * (np.array(size) / 2)
        p[:, 0] += lean[0] * t * size[2]
        p[:, 1] += lean[1] * t * size[2]
        a = r.uniform(0, math.tau) if yaw is None else yaw
        c, s = math.cos(a), math.sin(a)
        p = np.stack([p[:, 0] * c - p[:, 1] * s, p[:, 0] * s + p[:, 1] * c, p[:, 2]], 1) + np.array(at)
        vs = [self.bm.verts.new(q) for q in p]
        bmesh.ops.convex_hull(self.bm, input=vs)

    def sit(self, x, y, size, sink=0.3, **kw):
        """A chunk resting on the ground, its foot buried by a share of its height."""
        self.chunk((x, y, size[2] * (0.5 - sink)), (size[0], size[1], size[2]), foot=True, **kw)

    def pebbles(self, count, inner, outer, size=(0.2, 0.36), centre=(0, 0)):
        for i in range(count):
            a, d = self.rng.uniform(0, math.tau), self.rng.uniform(inner, outer)
            s = self.rng.uniform(*size)
            self.sit(centre[0] + math.cos(a) * d, centre[1] + math.sin(a) * d, (s * 1.25, s, s * 0.95), points=12, sink=0.3)

    def drum(self, low, high, w0, w1, sides=11, squash=1.0, rough=0.1, yaw=None):
        """A bed or length of stone between two centres: the hull of two uneven rings."""
        r = self.rng
        a0 = r.uniform(0, math.tau) if yaw is None else yaw
        reach = r.uniform(1 - rough * 2, 1.0, sides)
        vs = []
        for c, w in ((low, w0), (high, w1)):
            for i in range(sides):
                a = a0 + (i + r.uniform(-0.25, 0.25)) / sides * math.tau
                d = w / 2 * reach[i] * r.uniform(1 - rough, 1.0)
                vs.append(self.bm.verts.new((c[0] + math.cos(a) * d, c[1] + math.sin(a) * d * squash, c[2] + r.uniform(-0.04, 0.04) * w)))
        bmesh.ops.convex_hull(self.bm, input=vs)

    def block(self, at, size, yaw=0.0, pitch=0.0, chamfer=(0.08, 0.26), skew=0.07):
        """A squared bed with broken corners. pitch tips it about X (along an arch)."""
        r = self.rng
        pts = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    c = np.array([sx, sy, sz]) * (1 - r.uniform(0, skew * 2, 3))
                    for a in range(3):
                        q = c.copy()
                        q[a] -= np.sign(q[a]) * r.uniform(*chamfer) * 2
                        pts.append(q)
        p = np.array(pts) * np.array(size) / 2
        c, s = math.cos(pitch), math.sin(pitch)
        p = np.stack([p[:, 0], p[:, 1] * c - p[:, 2] * s, p[:, 1] * s + p[:, 2] * c], 1)
        c, s = math.cos(yaw), math.sin(yaw)
        p = np.stack([p[:, 0] * c - p[:, 1] * s, p[:, 0] * s + p[:, 1] * c, p[:, 2]], 1) + np.array(at)
        bmesh.ops.convex_hull(self.bm, input=[self.bm.verts.new(q) for q in p])

    def column(self, x, y, base, top, height, steps, squash=0.9, jitter=0.035, tip=0.0, neck=None):
        """Beds of rock narrowing from base to top width, hard and soft in turn:
        the soft ones sit back. neck(t) scales a bed."""
        z = -0.35
        weights = self.rng.uniform(0.6, 1.4, steps)
        beds = weights / weights.sum() * (height * (1 - tip) - z)

        def width(t):
            w = base + (top - base) * t ** 0.75
            return w * neck(t) if neck else w

        reach = height * (1 - tip)
        yaw = self.rng.uniform(0, math.tau)
        for i, h in enumerate(beds):
            soft = 0.86 if i % 2 else 1.0
            w0, w1 = width(max(z, 0) / reach) * soft, width(min(max(z + h, 0) / reach, 1.0)) * soft
            ox, oy = self.rng.uniform(-jitter, jitter, 2) * w0
            self.drum((x + ox, y + oy, z - h * 0.12), (x + ox, y + oy, z + h * 1.06), w0, w1 * 0.97 + w0 * 0.03, squash=squash, yaw=yaw + i * 0.13)
            z += h
        if tip:
            h = height * tip
            self.drum((x, y, z - h * 0.1), (x + top * 0.08, y, z + h * 0.8), top * 0.92, top * 0.5, sides=7, squash=squash)

    def needle(self, x, y, width, height, lean=(0, 0), steps=5):
        """A stalagmite: one drip cone with a slight wander, flared at the foot."""
        def at(t):
            wob = math.sin(t * 5.0 + x * 9.0) * 0.05 * width
            return (x + lean[0] * t * height + wob, y + lean[1] * t * height + wob * 0.6, -0.2 + t * (height + 0.2))

        def wide(t):
            return width * ((1 - t) ** 1.05 * 0.87 + 0.13) * (1.0 + 0.25 * max(0.0, 0.14 - t) / 0.14)

        n = steps + 3
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            self.drum(at(max(t0 - 0.02, 0)), at(t1), wide(t0) * self.rng.uniform(0.97, 1.05), wide(t1), sides=12, rough=0.05)


# ---------------------------------------------------------------- the rocks

def scatter_a(r):
    r.sit(-0.45, -0.3, (1.05, 0.95, 0.95))
    r.sit(0.45, 0.35, (1.15, 0.85, 0.8), flat_top=True)
    r.sit(0.35, -0.65, (0.7, 0.6, 0.55))
    r.sit(-0.6, 0.6, (0.6, 0.5, 0.42))
    r.pebbles(7, 0.85, 1.15)


def scatter_b(r):
    r.sit(0.2, 0.1, (1.5, 1.1, 1.12), flat_top=True, box=0.35)
    r.sit(-0.75, -0.35, (0.8, 0.7, 0.72))
    r.sit(0.55, -0.7, (0.55, 0.6, 0.42))
    r.pebbles(6, 0.9, 1.15)


def pair_a(r):
    r.sit(-0.5, -0.35, (1.0, 0.9, 1.75), taper=0.35, lean=(-0.08, 0.05), box=0.2)
    r.sit(0.5, 0.35, (1.35, 1.1, 1.05), flat_top=True)
    r.sit(0.35, -0.7, (0.6, 0.5, 0.5))
    r.pebbles(6, 0.9, 1.2)


def pair_b(r):
    r.sit(0.3, -0.35, (1.3, 1.2, 2.0), taper=0.3, lean=(0.1, 0.0))
    r.sit(-0.5, 0.45, (1.15, 1.0, 1.35), taper=0.2, lean=(-0.1, 0.05))
    r.sit(0.65, 0.65, (0.65, 0.6, 0.6))
    r.pebbles(5, 0.9, 1.15)


def boulder_a(r):
    r.sit(0, 0, (2.0, 1.8, 2.7), points=22, taper=0.25, box=0.25)
    r.sit(0.65, 0.5, (1.2, 1.1, 1.5), taper=0.2)
    r.sit(-0.7, -0.55, (1.0, 0.95, 0.95))
    r.sit(-0.65, 0.65, (0.75, 0.7, 0.6))
    r.pebbles(5, 1.0, 1.2)


def boulder_b(r):
    r.sit(0.1, 0, (2.1, 1.7, 2.5), points=18, taper=0.45, lean=(-0.14, 0.05), box=0.1)
    r.sit(0.75, -0.35, (1.15, 1.2, 1.7), taper=0.4, lean=(-0.12, 0.0))
    r.sit(-0.65, 0.65, (0.95, 0.9, 0.8))
    r.pebbles(5, 1.0, 1.25)


def boulder_c(r):
    r.block((-0.1, 0.1, 0.45), (1.95, 2.1, 1.5), yaw=0.2)
    r.block((0.05, 0.0, 1.45), (1.6, 1.6, 1.15), yaw=-0.25, chamfer=(0.12, 0.34))
    r.sit(0.75, -0.75, (0.9, 0.85, 1.0), box=0.3)
    r.pebbles(6, 1.0, 1.25)


def standing(r):
    r.drum((0, 0, -0.5), (0.05, 0.03, 1.7), 1.95, 1.65, sides=9, squash=0.85)
    r.drum((0.05, 0.03, 1.5), (0.14, 0.08, 3.2), 1.62, 1.15, sides=8, squash=0.85)
    r.drum((0.14, 0.08, 3.05), (0.24, 0.1, 4.15), 1.12, 0.45, sides=7, squash=0.85)
    r.sit(0.75, 0.55, (1.0, 0.95, 1.9), taper=0.35, lean=(-0.06, 0))
    r.sit(-0.75, -0.55, (1.0, 0.9, 1.2))
    r.pebbles(6, 1.0, 1.2)


def slabs_a(r):
    r.block((0, 0, 0.3), (2.3, 2.7, 0.85), yaw=0.1)
    r.block((0.1, 0.1, 0.85), (1.9, 2.2, 0.72), yaw=-0.12)
    r.block((0.0, -0.1, 1.35), (1.45, 1.65, 0.7), yaw=0.3)
    r.sit(1.0, -1.0, (0.8, 0.7, 0.6), box=0.4)
    r.pebbles(5, 1.1, 1.4)


def slabs_b(r):
    r.sit(0.1, 0, (1.0, 2.3, 2.9), points=20, box=0.65, taper=0.12, lean=(0.16, 0), yaw=0.15)
    r.sit(-0.65, 0.2, (0.75, 1.6, 1.9), points=18, box=0.6, taper=0.15, lean=(0.2, 0), yaw=0.05)
    r.sit(0.5, -1.0, (0.9, 0.8, 0.8), box=0.3)
    r.pebbles(5, 0.9, 1.3)


def crag_a(r):
    r.sit(0, 0.3, (2.8, 2.9, 3.5), points=24, taper=0.35, box=0.25)
    r.sit(0.5, -1.2, (2.1, 2.0, 2.3), points=20, taper=0.3, lean=(0, 0.1))
    r.sit(-0.9, 1.4, (1.6, 1.5, 1.7), taper=0.25)
    r.sit(-0.9, -1.2, (1.2, 1.3, 1.1))
    r.pebbles(7, 1.6, 2.0, (0.2, 0.45))


def crag_b(r):
    r.sit(0.2, -0.4, (3.0, 2.6, 2.7), points=22, box=0.45, flat_top=True)
    r.sit(-0.2, 1.1, (2.4, 2.2, 3.2), points=22, taper=0.4, lean=(0.05, -0.1))
    r.sit(0.6, -1.7, (1.5, 1.3, 1.3))
    r.pebbles(7, 1.7, 2.1, (0.2, 0.45))


def spire_a(r):
    r.column(0, 0, 3.9, 1.25, 6.0, 8, tip=0.2)
    r.column(-1.7, 0.9, 1.7, 0.7, 2.9, 4, tip=0.2)
    r.column(1.6, -1.1, 1.8, 1.0, 1.9, 3)
    r.sit(1.5, 1.4, (1.3, 1.1, 1.1), box=0.3)
    r.pebbles(7, 2.2, 2.7, (0.2, 0.45))


def spire_b(r):
    r.column(-0.7, 0.9, 3.3, 1.5, 5.0, 6, neck=lambda t: 1.0 - 0.25 * math.sin(t * math.pi))
    r.column(1.2, -1.3, 2.7, 1.1, 3.7, 5, tip=0.16)
    r.column(-1.6, -1.6, 1.7, 1.0, 1.7, 3)
    r.sit(1.4, 1.9, (1.5, 1.3, 1.1), box=0.3)
    r.pebbles(8, 2.4, 3.0, (0.2, 0.45))


def spire_c(r):
    r.column(0, 0, 4.4, 1.3, 8.1, 9, tip=0.2, jitter=0.1)
    r.column(1.8, 1.4, 2.4, 0.9, 5.0, 6, tip=0.2)
    r.column(-2.0, 0.6, 2.1, 0.9, 3.4, 4, tip=0.2)
    r.column(0.4, -2.2, 2.0, 1.1, 2.3, 3)
    r.pebbles(9, 2.8, 3.4, (0.25, 0.55))


def spire_d(r):
    r.column(-1.4, 0.4, 4.0, 2.4, 5.2, 6)
    r.column(1.7, -1.0, 3.4, 1.9, 4.0, 5)
    r.column(1.2, 2.2, 2.6, 1.4, 2.8, 4)
    r.column(-1.5, -2.6, 2.2, 1.3, 1.7, 3)
    r.pebbles(9, 3.2, 3.9, (0.25, 0.55))


def spire_small_a(r):
    r.column(0, 0.1, 1.25, 0.5, 2.05, 5, tip=0.18)
    r.column(0.5, -0.5, 0.75, 0.4, 1.05, 3)
    r.sit(-0.55, -0.4, (0.55, 0.5, 0.5), box=0.3)
    r.pebbles(5, 0.7, 0.9, (0.1, 0.22))


def spire_small_b(r):
    r.column(-0.2, 0.35, 1.15, 0.65, 1.9, 4)
    r.column(0.25, -0.55, 0.95, 0.45, 1.35, 4, tip=0.15)
    r.sit(0.5, 0.45, (0.5, 0.5, 0.45), box=0.3)
    r.pebbles(5, 0.8, 1.05, (0.1, 0.22))


def hoodoo_a(r):
    """A cap stone on a worn neck."""
    r.column(0, 0, 1.15, 0.85, 1.35, 4, neck=lambda t: 1.0 - 0.42 * t)
    r.drum((0.04, 0, 1.2), (0.06, 0, 1.62), 1.0, 1.1, squash=0.88)
    r.sit(0.45, 0.45, (0.5, 0.45, 0.45))
    r.pebbles(4, 0.6, 0.75, (0.1, 0.2))


def hoodoo_b(r):
    r.column(-0.1, 0.05, 1.35, 0.95, 1.75, 5, neck=lambda t: 1.0 - 0.45 * math.sin(t * math.pi * 0.62))
    r.drum((-0.05, 0.05, 1.6), (-0.05, 0.05, 2.08), 1.2, 1.32, squash=0.86)
    r.column(0.7, -0.35, 0.75, 0.5, 0.95, 3)
    r.pebbles(5, 0.75, 0.95, (0.1, 0.22))


def stalagmite_a(r):
    r.needle(0, 0, 0.95, 2.5, lean=(0.03, 0))
    r.needle(-0.55, 0.5, 0.65, 1.5, lean=(-0.06, 0.04))
    r.needle(0.5, -0.65, 0.6, 1.2, lean=(0.05, -0.06))
    r.needle(0.35, 0.75, 0.42, 0.7)
    r.needle(-0.5, -0.6, 0.45, 0.8)
    r.pebbles(5, 0.75, 1.05, (0.1, 0.24))


def stalagmite_b(r):
    r.needle(0.1, 0.1, 1.15, 3.1, lean=(-0.03, 0.02))
    r.needle(0.75, -0.5, 0.8, 2.0, lean=(0.06, -0.03))
    r.needle(-0.75, 0.4, 0.75, 1.4, lean=(-0.07, 0.03))
    r.needle(-0.35, -0.8, 0.5, 0.9)
    r.pebbles(6, 0.9, 1.2, (0.1, 0.26))


def stalagmite_c(r):
    r.needle(0, 0, 1.3, 3.9, lean=(0.02, 0.02), steps=6)
    r.needle(-0.8, -0.4, 0.9, 2.4, lean=(-0.05, -0.03))
    r.needle(0.75, 0.6, 0.8, 1.8, lean=(0.05, 0.04))
    r.needle(0.6, -0.8, 0.55, 1.0)
    r.pebbles(6, 0.95, 1.25, (0.12, 0.28))


def stalagmite_d(r):
    r.needle(0, 0.2, 1.5, 5.2, lean=(-0.015, 0.02), steps=7)
    r.needle(0.8, -0.8, 1.05, 3.4, lean=(0.03, -0.03), steps=6)
    r.needle(-0.85, 0.9, 0.85, 2.1, lean=(-0.05, 0.05))
    r.needle(-0.6, -0.9, 0.6, 1.2)
    r.pebbles(6, 1.1, 1.5, (0.14, 0.32))


def _arch(r, height, thick, depth, chamfer, lopsided):
    """Two bedded piers and a bridge of wedged blocks. The way through is at
    least 8.8 m wide and 6 m high on the 18 m span."""
    rng = r.rng
    spring = height * 0.56
    for side in (-1, 1):
        z = -1.0
        while z < spring:
            h = rng.uniform(1.1, 1.9)
            t = max(z, 0) / spring
            outer = 8.6 - 1.5 * t + rng.uniform(-0.25, 0.25) + (0.4 if side == lopsided else 0)
            inner = 4.6 + rng.uniform(0, 0.35)
            r.block((rng.uniform(-0.15, 0.15), side * (outer + inner) / 2, z + h / 2),
                    (depth * (1.12 - 0.22 * t) * rng.uniform(0.92, 1.05), outer - inner, h * 1.12), yaw=rng.uniform(-0.07, 0.07), chamfer=chamfer)
            z += h
        for bx in (-1, 1):
            s = rng.uniform(1.5, 2.2)
            r.sit(bx * depth * 0.46, side * rng.uniform(6.5, 7.5), (s * 1.1, s * 1.3, s * 1.5), points=18, taper=0.35, box=0.3)
    # Bridge: an ellipse whose underside clears 6.2 m at the crown.
    rise = height - thick * 0.6 - spring
    n = 7
    for i in range(n):
        a = math.pi * (0.06 + 0.88 * i / (n - 1))
        y, z = -math.cos(a) * 6.1, spring + math.sin(a) * rise
        slope = math.atan2(math.cos(a) * rise, math.sin(a) * 6.1)
        z = max(z, 6.2 + thick * 0.5 if abs(y) < 3.6 else 0)
        r.block((rng.uniform(-0.2, 0.2), y, z), (depth * rng.uniform(0.78, 0.95), 3.3, thick * rng.uniform(1.0, 1.2)),
                yaw=rng.uniform(-0.08, 0.08), pitch=slope * 0.8, chamfer=chamfer)
    for i in range(3):
        y = rng.uniform(-3.2, 3.2)
        r.block((rng.uniform(-0.4, 0.4), y, height + thick * 0.05), (depth * rng.uniform(0.45, 0.65), rng.uniform(1.8, 3.0), thick * 0.55),
                yaw=rng.uniform(-0.3, 0.3), chamfer=chamfer)


def arch_a(r):
    _arch(r, 11.0, 2.4, 4.4, (0.1, 0.28), -1)


def arch_b(r):
    _arch(r, 9.4, 1.9, 3.8, (0.05, 0.16), 1)


def arch_c(r):
    _arch(r, 10.4, 2.6, 4.0, (0.2, 0.42), 1)


def rim(r, inner, crest, outer, height, count, rough=0.12, turn=0.0, at=(0, 0), low=0.0):
    """A closed wall round a hole, in wedges: steep inside, sloping out to the ground.
    inner, crest, outer: radii; height(i): of a wedge's crest; low: height of its inner foot."""
    u = r.rng.uniform
    bend = [u(1 - rough, 1 + rough) for _ in range(count)]
    for i in range(count):
        h, k = height(i), bend[i]
        pts = []
        for e in (-0.62, 0.0, 0.62):
            a = turn + (i + 0.5 + e) / count * math.tau
            c, s = math.cos(a), math.sin(a)
            top = h * (1.0 if e == 0.0 else u(1 - rough * 2.4, 1.0))
            mid = (crest + outer) / 2
            for d, z in ((inner, -0.25), (inner, low), (crest * k, top), (crest * k + (outer - crest) * 0.16, top * u(0.86, 0.98)),
                         (mid * k, top * u(0.36, 0.5)), (outer * k, 0.02), (outer * k, -0.25)):
                pts.append(r.bm.verts.new((at[0] + c * d, at[1] + s * d, z)))
        bmesh.ops.convex_hull(r.bm, input=pts)


def pool(r, kind, radius, z, squash=1.0, n=20):
    r.pools.append((kind, [(math.cos(i / n * math.tau) * radius, math.sin(i / n * math.tau) * radius * squash, z) for i in range(n)]))


def crater_a(r):
    """A small volcano: a broken cone round a lava throat."""
    u = r.rng.uniform
    rim(r, 0.8, 0.98, 2.15, lambda i: u(1.3, 1.95), 11)
    rim(r, 1.0, 1.5, 2.3, lambda i: u(0.65, 1.0), 9, turn=0.3)
    r.sit(1.9, -0.9, (0.8, 0.75, 0.9), box=0.3)
    r.pebbles(8, 2.2, 2.5, (0.18, 0.4))
    pool(r, "lava", 1.0, 1.0)


def crater_b(r):
    """A burst vent: a low torn lip round a lava pool."""
    u = r.rng.uniform
    rim(r, 0.72, 0.9, 1.45, lambda i: u(0.4, 0.78), 9, rough=0.15)
    r.sit(-1.15, 0.5, (0.7, 0.65, 0.65), box=0.3)
    r.pebbles(8, 1.4, 1.7, (0.15, 0.32))
    pool(r, "lava", 0.85, 0.24)


def crater_c(r):
    """A wide fire pit with a ragged rim, broken down on one side."""
    u = r.rng.uniform
    rim(r, 1.1, 1.28, 1.85, lambda i: 0.34 if i == 8 else u(0.65, 1.12), 12, rough=0.13)
    r.sit(1.45, 0.75, (0.75, 0.7, 0.75), box=0.3)
    r.pebbles(7, 1.8, 2.05, (0.16, 0.34))
    pool(r, "lava", 1.22, 0.26)


def geyser_a(r):
    """A hot spring on its own mineral steps."""
    rim(r, 0.5, 0.62, 0.9, lambda i: 0.17, 13, rough=0.05)
    rim(r, 0.32, 0.4, 0.66, lambda i: 0.4, 11, rough=0.04, turn=0.2)
    r.pebbles(5, 0.88, 1.0, (0.1, 0.18))
    pool(r, "water", 0.38, 0.33)


def geyser_b(r):
    rim(r, 0.7, 1.0, 1.3, lambda i: 0.2, 15, rough=0.05)
    rim(r, 0.5, 0.74, 0.98, lambda i: 0.52, 13, rough=0.05, turn=0.2)
    rim(r, 0.32, 0.42, 0.72, lambda i: 0.95, 11, rough=0.05, turn=0.4)
    rim(r, 0.2, 0.27, 0.45, lambda i: 0.3, 9, rough=0.05, at=(1.0, -0.65))
    r.pebbles(6, 1.35, 1.55, (0.1, 0.22))
    pool(r, "water", 0.4, 0.88)
    r.pools.append(("water", [(1.0 + math.cos(i / 12 * math.tau) * 0.25, -0.65 + math.sin(i / 12 * math.tau) * 0.25, 0.25) for i in range(12)]))


def _rift(r, kind, spine, width, slabs, z=0.03):
    """Broken ground heaved up along a jagged line. spine: (x, y) points; width(t): the
    gap's half width; slabs: (length, reach out, height at the lip) ranges."""
    pts = [np.array(p, float) for p in spine]
    seg = [np.linalg.norm(b - a) for a, b in zip(pts[:-1], pts[1:])]
    whole = sum(seg)
    left, right = [], []

    def at(d):
        for a, b, l in zip(pts[:-1], pts[1:], seg):
            if d <= l or b is pts[-1]:
                along = (b - a) / l
                return a + along * min(d, l), along
            d -= l

    u = r.rng.uniform
    for side in (-1, 1):
        d = 0.0
        while d < whole:
            l = u(*slabs[0])
            c, along = at(min(d + l / 2, whole))
            t = min((d + l / 2) / whole, 1.0)
            out = np.array([-along[1], along[0]]) * side
            fall = 0.45 + 0.55 * math.sin(math.pi * min(max(t, 0.06), 0.94))
            reach, lip = u(*slabs[1]) * fall, u(*slabs[2]) * fall
            g = width(t)
            hull = []
            for e in (-0.56, 0.56):
                p = c + along * e * l
                lift = lip * u(0.75, 1.1)
                for q, h in ((g * u(0.8, 1.15), lift), (g + reach * 0.35, lift * 0.8), (g + reach, 0.0)):
                    x, y = p + out * q
                    hull += [r.bm.verts.new((x, y, h)), r.bm.verts.new((x, y, -0.25))]
            bmesh.ops.convex_hull(r.bm, input=hull)
            d += l * 0.93
    n = 14
    for i in range(n + 1):
        t = i / n
        c, along = at(t * whole)
        # Runs out to nothing at the ends, or it shows past the last slab.
        o = np.array([-along[1], along[0]]) * (width(t) + 0.1) * min(1.0, 7 * t, 7 * (1 - t))
        right.append((*(c - o), z))
        left.append((*(c + o), z))
    for i in range(n):
        r.pools.append((kind, [right[i], right[i + 1], left[i + 1], left[i]]))


def fissure_a(r):
    """A split in dry ground, its lips heaved shin-high."""
    _rift(r, "pit", [(-1.9, -0.35), (-0.9, 0.2), (0.1, -0.12), (1.0, 0.25), (1.9, -0.1)], lambda t: 0.08 + 0.24 * math.sin(math.pi * t),
          ((0.4, 0.7), (0.6, 1.0), (0.28, 0.5)))
    r.pebbles(8, 1.2, 1.6, (0.12, 0.28))


def crack_a(r):
    """Aether showing through a cave floor."""
    _rift(r, "aether", [(-1.6, -0.5), (-0.7, 0.15), (0.1, -0.2), (0.8, 0.35), (1.6, 0.2)], lambda t: 0.05 + 0.12 * math.sin(math.pi * t),
          ((0.35, 0.65), (0.3, 0.6), (0.12, 0.26)))
    _rift(r, "aether", [(0.1, -0.2), (0.45, -0.75), (0.35, -1.35)], lambda t: 0.09 * (1 - t) + 0.03, ((0.3, 0.5), (0.25, 0.45), (0.1, 0.2)))
    r.pebbles(5, 0.9, 1.3, (0.08, 0.16))


def crack_b(r):
    for a in (0.3, 2.3, 4.5):
        c, s = math.cos(a), math.sin(a)
        path = [(c * d - s * w, s * d + c * w) for d, w in ((0.0, 0.0), (0.5, 0.16), (1.0, -0.1), (1.5, 0.08))]
        _rift(r, "aether", path, lambda t: 0.13 * (1 - t) + 0.03, ((0.3, 0.55), (0.28, 0.5), (0.12, 0.3)))
    r.pebbles(5, 0.9, 1.3, (0.08, 0.16))


# name: (builder, seed, tris, texture px, look). look: facet size and depth, strata
# (bed height, ledge depth), crack spacing and depth, grain.
def look(facet, chisel, bed=0.0, ledge=0.0, crack=0.0, cut=0.0, grain=0.012, flute=0.0):
    # reach and cage: occlusion distance and bake cage, shares of the size. voxel: finest detail, metres.
    return dict(facet=facet, chisel=chisel, bed=bed, ledge=ledge, crack=crack, cut=cut, grain=grain, flute=flute,
                mat=MAT, reach=0.16, cage=0.045, voxel=0.011, detail=210.0)


SMALL = look(0.42, 0.05, crack=0.75, cut=0.02)
BIG = look(0.6, 0.08, crack=1.0, cut=0.03)
BEDDED = look(0.7, 0.07, bed=0.42, ledge=0.10, crack=1.0, cut=0.03, grain=0.018)
BEDDED_SMALL = look(0.32, 0.03, bed=0.17, ledge=0.04, crack=0.5, cut=0.014)
DRIP = look(0.4, 0.03, flute=0.035, grain=0.01)
TERRACE = look(0.5, 0.01, bed=0.09, ledge=0.018, flute=0.018, grain=0.008)
ARCH = look(1.5, 0.16, bed=1.1, ledge=0.16, crack=2.2, cut=0.07, grain=0.03)

ROCKS = {
    "scatter_a": (scatter_a, 11, 800, 512, SMALL),
    "scatter_b": (scatter_b, 12, 750, 512, SMALL),
    "pair_a": (pair_a, 13, 750, 512, SMALL),
    "pair_b": (pair_b, 14, 750, 512, SMALL),
    "boulder_a": (boulder_a, 15, 800, 512, BIG),
    "boulder_b": (boulder_b, 16, 800, 512, BIG),
    "boulder_c": (boulder_c, 17, 800, 512, BIG),
    "standing": (standing, 18, 900, 512, BIG),
    "slabs_a": (slabs_a, 19, 800, 512, look(0.6, 0.05, bed=0.3, ledge=0.05, crack=0.9, cut=0.03)),
    "slabs_b": (slabs_b, 20, 750, 512, BIG),
    "crag_a": (crag_a, 21, 1100, 1024, look(0.8, 0.12, crack=1.3, cut=0.05, grain=0.02)),
    "crag_b": (crag_b, 22, 1100, 1024, look(0.8, 0.12, crack=1.3, cut=0.05, grain=0.02)),
    "spire_a": (spire_a, 23, 1500, 1024, BEDDED),
    "spire_b": (spire_b, 24, 1500, 1024, BEDDED),
    "spire_c": (spire_c, 25, 1800, 1024, BEDDED),
    "spire_d": (spire_d, 26, 1800, 1024, BEDDED),
    "spire_small_a": (spire_small_a, 27, 800, 512, BEDDED_SMALL),
    "spire_small_b": (spire_small_b, 28, 800, 512, BEDDED_SMALL),
    "hoodoo_a": (hoodoo_a, 29, 700, 512, BEDDED_SMALL),
    "hoodoo_b": (hoodoo_b, 30, 800, 512, BEDDED_SMALL),
    "stalagmite_a": (stalagmite_a, 31, 900, 512, DRIP),
    "stalagmite_b": (stalagmite_b, 32, 900, 512, DRIP),
    "stalagmite_c": (stalagmite_c, 33, 1000, 512, DRIP),
    "stalagmite_d": (stalagmite_d, 34, 1100, 512, DRIP),
    "crater_a": (crater_a, 41, 1500, 1024, look(0.55, 0.07, crack=0.9, cut=0.035, grain=0.016)),
    "crater_b": (crater_b, 42, 1000, 512, BIG),
    "crater_c": (crater_c, 43, 1200, 1024, BIG),
    "geyser_a": (geyser_a, 44, 700, 512, TERRACE),
    "geyser_b": (geyser_b, 45, 1000, 512, TERRACE),
    "fissure_a": (fissure_a, 46, 1100, 1024, SMALL),
    "crack_a": (crack_a, 47, 900, 512, SMALL),
    "crack_b": (crack_b, 48, 900, 512, SMALL),
    "arch_a": (arch_a, 35, 2600, 1024, ARCH),
    "arch_b": (arch_b, 36, 2600, 1024, ARCH),
    "arch_c": (arch_c, 37, 2600, 1024, ARCH),
}


# ---------------------------------------------------------------- sculpt

def get_vn(me):
    n = len(me.vertices)
    v, nn = np.empty(n * 3), np.empty(n * 3)
    me.vertices.foreach_get("co", v)
    me.vertex_normals.foreach_get("vector", nn)
    return v.reshape(-1, 3), nn.reshape(-1, 3)


def set_v(me, v):
    me.vertices.foreach_set("co", v.ravel())
    me.update()


def spread(me, x, times):
    """Averages a per-vertex value over neighbours, so a push never tears a rim."""
    e = np.empty(len(me.edges) * 2, np.int64)
    me.edges.foreach_get("vertices", e)
    a, b = e[0::2], e[1::2]
    n = len(x)
    links = np.bincount(a, minlength=n) + np.bincount(b, minlength=n) + 1.0
    for _ in range(times):
        x = (x + np.bincount(a, x[b], n) + np.bincount(b, x[a], n)) / links
    return x


def nearest(points, seeds, k):
    tree = KDTree(len(seeds))
    for i, s in enumerate(seeds):
        tree.insert(s, i)
    tree.balance()
    idx, dist = np.empty((len(points), k), np.int64), np.empty((len(points), k))
    for i, p in enumerate(points):
        for j, (_co, si, d) in enumerate(tree.find_n(p, k)):
            idx[i, j], dist[i, j] = si, d
    return idx, dist


def press(me, slots):
    """Sinks each slot's floor below the face it is cut in. Far quicker than a boolean.
    Floors that glow go into the "glow" colour layer."""
    v, _n = get_vn(me)
    lit = np.zeros(len(v))
    for m, (d, w, h), glows in slots:
        back = np.linalg.inv(m)
        q = v @ back[:3, :3].T + back[:3, 3]
        near = np.flatnonzero((np.abs(q[:, 0]) < d * 1.8) & (np.abs(q[:, 1]) < w * 1.4) & (np.abs(q[:, 2]) < h + w * 0.4))
        p = q[near]
        f = (1 - smoothstep(w * 0.8, w * 1.25, np.abs(p[:, 1]))) * (1 - smoothstep(h - w * 0.2, h + w * 0.25, np.abs(p[:, 2])))
        v[near] += (f * np.minimum(-d - p[:, 0], 0))[:, None] * m[:3, 0]
        if glows:
            lit[near] = np.maximum(lit[near], smoothstep(0.45, 0.8, f))
    set_v(me, v)
    if lit.any():
        g = me.color_attributes.new("glow", "FLOAT_COLOR", "POINT")
        g.data.foreach_set("color", np.stack([lit, lit, lit, np.ones(len(lit))], 1).ravel())


def sculpt(rock, lk, extent):
    """Fused, carved dense mesh. Returns the object, with a "tone" vertex colour."""
    me = bpy.data.meshes.new("sculpt")
    rock.bm.to_mesh(me)
    rock.bm.free()
    ob = bpy.data.objects.new("sculpt", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    mod = ob.modifiers.new("fuse", "REMESH")
    mod.mode = "VOXEL"
    mod.voxel_size = voxel = max(extent / lk["detail"], lk["voxel"]) if lk["mat"] == MAT else lk["voxel"]
    bpy.ops.object.modifier_apply(modifier=mod.name)
    if rock.cuts and rock.cuts.verts:
        cm = bpy.data.meshes.new("cuts")
        rock.cuts.to_mesh(cm)
        cutter = bpy.data.objects.new("cuts", cm)
        bpy.context.collection.objects.link(cutter)
        cut = ob.modifiers.new("cut", "BOOLEAN")
        cut.operation, cut.solver, cut.use_self, cut.object = "DIFFERENCE", "EXACT", True, cutter
        bpy.ops.object.modifier_apply(modifier=cut.name)
        bpy.data.objects.remove(cutter)
        again = ob.modifiers.new("even", "REMESH")
        again.mode, again.voxel_size = "VOXEL", voxel
        bpy.ops.object.modifier_apply(modifier=again.name)
    sm = ob.modifiers.new("soften", "SMOOTH")
    sm.iterations = 2
    bpy.ops.object.modifier_apply(modifier=sm.name)
    me = ob.data
    rng, seed = rock.rng, rock.seed
    if rock.slots:
        press(me, rock.slots)
    v, n = get_vn(me)
    tone = np.zeros(len(v))

    # Chiselled facets: random planes near the surface; each vertex is pressed
    # back to the lowest plane of its nearest few.
    area = sum(p.area for p in me.polygons)
    count = max(int(area / lk["facet"] ** 2 * 1.6), 30)
    pick = rng.choice(len(v), count, replace=False)
    seeds = v[pick]
    sn = n[pick] + rng.normal(scale=0.22, size=(count, 3))
    sn /= np.linalg.norm(sn, axis=1)[:, None]
    st = rng.uniform(-1, 1, count)
    warped = v + np.stack([noise(v, 1.5 / lk["facet"], seed + a, 2) for a in range(3)], 1) * lk["facet"] * 0.16
    idx, dist = nearest(warped, seeds, 4)
    off = np.zeros(len(v))
    for j in range(4):
        i = idx[:, j]
        facing = np.einsum("ij,ij->i", n, sn[i])
        gap = np.einsum("ij,ij->i", seeds[i] - v, sn[i]) / np.maximum(facing, 0.35)
        off = np.where(facing > 0.3, np.minimum(off, gap), off)
    off = spread(me, np.clip(off, -lk["chisel"], 0), 5)
    tone += st[idx[:, 0]] * 0.55

    if lk["crack"]:
        c = max(int(area / lk["crack"] ** 2), 6)
        cs = v[rng.choice(len(v), c, replace=False)]
        w2 = v + np.stack([noise(v, 2.2 / lk["crack"], seed + 40 + a, 3) for a in range(3)], 1) * lk["crack"] * 0.22
        _, cd = nearest(w2, cs, 2)
        edge = (cd[:, 1] - cd[:, 0]) / lk["crack"]
        broken = smoothstep(-0.15, 0.25, noise(v, 0.9 / lk["crack"], seed + 50))  # cracks come and go
        line = (1 - smoothstep(0.0, 0.055, edge)) * broken
        off -= line * lk["cut"]
        tone -= line * 1.4

        fine = max(int(area / (lk["crack"] * 0.38) ** 2), 12)
        fs = v[rng.choice(len(v), min(fine, len(v) // 4), replace=False)]
        _, fd = nearest(w2, fs, 2)
        hair = (1 - smoothstep(0.0, 0.05, (fd[:, 1] - fd[:, 0]) / (lk["crack"] * 0.38))) * smoothstep(0.05, 0.4, noise(v, 1.3 / lk["crack"], seed + 52))
        off -= hair * lk["cut"] * 0.45
        tone -= hair * 0.9

    push = off[:, None] * n
    if lk["bed"]:
        z = v[:, 2] + noise(v, 0.35 / lk["bed"], seed + 60, 2) * lk["bed"] * 0.55
        b = z / lk["bed"]
        layer = np.floor(b).astype(np.int64)
        f = b - layer
        lr = _hash(np.stack([layer, layer * 0, layer * 0], 1), seed + 61)
        side = 1 - np.abs(n[:, 2]) ** 2
        groove = 1 - smoothstep(0.0, 0.13, np.minimum(f, 1 - f))
        ledge = (-(lr * 0.8) - 0.9 * groove - 0.25 * (1 - f)) * lk["ledge"] * side
        flat = n * np.array([1, 1, 0.0])
        push += flat * ledge[:, None]
        tone += (lr - 0.5) * 0.7 * side - groove * side * 0.6
    if lk["flute"]:
        # Drip runnels down a stalagmite.
        squashed = v * np.array([1, 1, 0.12])
        fl = noise(squashed, 5.5, seed + 70, 2)
        rings = noise(v * np.array([0.3, 0.3, 1.0]), 6.0, seed + 71, 2)
        push += n * (fl * lk["flute"] + rings * lk["flute"] * 0.55)[:, None]
        tone += fl * 0.6 + rings * 0.3
    grain = noise(v, 0.09 / lk["grain"], seed + 80, 3)
    broad = noise(v, 0.5, seed + 81, 2)
    pits = smoothstep(0.35, 0.62, noise(v, 0.06 / lk["grain"], seed + 82, 2))  # weathered hollows
    grain = grain - pits * 1.1
    push += n * (grain * lk["grain"])[:, None]
    tone += grain * 0.35 + broad * 0.3
    set_v(me, v + push)

    col = me.color_attributes.new("tone", "FLOAT_COLOR", "POINT")
    t = np.clip(tone * 0.32 + 0.5, 0, 1)
    col.data.foreach_set("color", np.stack([t, t, t, np.ones(len(t))], 1).ravel())
    me.shade_smooth()
    return ob


def lowpoly(high, tris, ground):
    low = high.copy()
    low.data = high.data.copy()
    low.name = "low"
    bpy.context.collection.objects.link(low)
    # Nobody sees the buried foot.
    bm = bmesh.new()
    bm.from_mesh(low.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if max(q.co.z for q in f.verts) < ground], context="FACES")
    bm.to_mesh(low.data)
    bm.free()
    # Each loose stone gets its own share, or the pebbles collapse to scraps.
    select(low)
    before = set(bpy.data.objects)
    bpy.ops.mesh.separate(type="LOOSE")
    parts = [low] + [o for o in bpy.data.objects if o not in before]
    area = [sum(p.area for p in o.data.polygons) for o in parts]
    scraps = [o for o, a in zip(parts, area) if a < max(area) * 0.002]
    keep = [(o, a ** 0.6) for o, a in zip(parts, area) if o not in scraps]
    for o in scraps:
        bpy.data.objects.remove(o)
    whole = sum(a for _o, a in keep)
    for o, a in keep:
        select(o)
        mod = o.modifiers.new("cut", "DECIMATE")
        mod.ratio = min(1.0, max(tris * a / whole, 40) / max(len(o.data.polygons) * 2, 1))
        bpy.ops.object.modifier_apply(modifier=mod.name)
    low = keep[0][0]
    select(*[o for o, _a in keep[1:]], low)
    if len(keep) > 1:
        bpy.ops.object.join()
    for layer in ("tone", "glow"):
        if layer in low.data.color_attributes:
            low.data.color_attributes.remove(low.data.color_attributes[layer])
    low.data.shade_smooth()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.006, area_weight=0.3)
    bpy.ops.object.mode_set(mode="OBJECT")
    return low


def select(*obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[-1]


def paint_material(reach):
    """Emits R = occlusion, G = edge wear, B = tone."""
    m = bpy.data.materials.new("sculpt_paint")
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    out, em, mix = (t.nodes.new(k) for k in ("ShaderNodeOutputMaterial", "ShaderNodeEmission", "ShaderNodeCombineColor"))
    ao, geo, ramp, col = (t.nodes.new(k) for k in ("ShaderNodeAmbientOcclusion", "ShaderNodeNewGeometry", "ShaderNodeMapRange", "ShaderNodeVertexColor"))
    ao.inputs["Distance"].default_value = reach
    ao.samples = 24
    ramp.inputs["From Min"].default_value = 0.38
    ramp.inputs["From Max"].default_value = 0.62
    col.layer_name = "tone"
    t.links.new(ao.outputs["AO"], mix.inputs[0])
    t.links.new(geo.outputs["Pointiness"], ramp.inputs["Value"])
    t.links.new(ramp.outputs["Result"], mix.inputs[1])
    t.links.new(col.outputs["Color"], mix.inputs[2])
    t.links.new(mix.outputs[0], em.inputs["Color"])
    t.links.new(em.outputs[0], out.inputs["Surface"])
    return m


def mend(px_data, holes):
    """Fills texels whose ray missed or hit the inside of a fold from their neighbours."""
    img, ok = px_data.copy(), ~holes
    img[holes] = 0
    for _ in range(40):
        if ok.all():
            break
        total, count = np.zeros_like(img), np.zeros(ok.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            m = np.roll(ok, (dy, dx), (0, 1))
            total += np.roll(img, (dy, dx), (0, 1)) * m[..., None]
            count += m
        new = ~ok & (count > 0)
        img[new] = total[new] / count[new][:, None]
        ok |= new
    img[~ok] = px_data[~ok]
    return img


def bake(high, low, name, px, extent, lk):
    high.data.materials.clear()
    high.data.materials.append(paint_material(extent * lk["reach"]))
    m = bpy.data.materials.new(lk["mat"])
    m.use_nodes = True
    t = m.node_tree
    bsdf = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.92
    low.data.materials.clear()
    low.data.materials.append(m)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    sc.cycles.use_denoising = False
    sc.render.bake.use_selected_to_active = True
    sc.render.bake.cage_extrusion = extent * lk["cage"]
    sc.render.bake.max_ray_distance = extent * lk["cage"] * 2.2
    sc.render.bake.margin = 12
    low.hide_render = False
    select(high, low)
    for kind, tag in (("EMIT", "paint"), ("NORMAL", "normal")):
        img = bpy.data.images.new(f"{name}_{tag}", px, px, alpha=tag == "paint" and "glow" in high.data.color_attributes)
        img.colorspace_settings.name = "Non-Color"
        node = t.nodes.new("ShaderNodeTexImage")
        node.image = img
        t.nodes.active = node
        bpy.ops.object.bake(type=kind)
        buf = np.empty(px * px * 4, np.float32)
        img.pixels.foreach_get(buf)
        buf = buf.reshape(px, px, 4)
        if tag == "paint":
            holes = buf[..., 0] < 0.09
        buf = mend(buf, holes)
        buf[..., 3] = 1
        if tag == "paint" and "glow" in high.data.color_attributes:
            lit = bake_glow(high, t, node, px)
            buf[..., 3] = 1 - 0.8 * lit
        img.pixels.foreach_set(buf.ravel())
        img.update()
        img.file_format = "PNG"
        img.pack()
        if tag == "paint":
            t.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
        else:
            nm = t.nodes.new("ShaderNodeNormalMap")
            t.links.new(node.outputs["Color"], nm.inputs["Color"])
            t.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])


def bake_glow(high, tree, node, px):
    """The glowing slot floors, 0..1 per texel."""
    paint = high.data.materials[0].node_tree
    em = next(n for n in paint.nodes if n.type == "EMISSION")
    old = em.inputs["Color"].links[0].from_socket
    col = paint.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "glow"
    paint.links.new(col.outputs["Color"], em.inputs["Color"])
    keep, node.image = node.image, bpy.data.images.new("glow", px, px)
    node.image.colorspace_settings.name = "Non-Color"
    bpy.ops.object.bake(type="EMIT")
    buf = np.empty(px * px * 4, np.float32)
    node.image.pixels.foreach_get(buf)
    node.image = keep
    paint.links.new(old, em.inputs["Color"])
    return np.clip(buf.reshape(px, px, 4)[..., 0], 0, 1)


def lay_pools(low, pools):
    """Adds the flat sheets to the model, each on its own material."""
    obs = []
    for kind, loop in pools:
        bm = bmesh.new()
        c = sum((Vector(p) for p in loop), Vector()) / len(loop)
        uv = bm.loops.layers.uv.new(low.data.uv_layers[0].name)
        mid = bm.verts.new(c)
        rim = [bm.verts.new(p) for p in loop]
        for i in range(len(rim)):
            f = bm.faces.new((mid, rim[i], rim[(i + 1) % len(rim)]))
            for q in f.loops:
                q[uv].uv = (0.0, 0.0) if q.vert is mid else (1.0, 0.0)  # u: how near the rim
        bm.normal_update()
        me = bpy.data.meshes.new(kind)
        bm.to_mesh(me)
        me.materials.append(bpy.data.materials.get(POOL[kind]) or bpy.data.materials.new(POOL[kind]))
        ob = bpy.data.objects.new(kind, me)
        bpy.context.collection.objects.link(ob)
        obs.append(ob)
    if obs:
        select(*obs, low)
        bpy.ops.object.join()


def build(name, export=True, maker=Rock):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fn, seed, tris, px, lk = ROCKS[name]
    rock = maker(seed)
    fn(rock)
    co = np.array([q.co for q in rock.bm.verts])
    extent = float((co.max(0) - co.min(0)).max())
    high = sculpt(rock, lk, extent)
    ground = -1.0 if "arch" in name else -0.12
    low = lowpoly(high, tris, ground)
    bake(high, low, name, px, extent, lk)
    lay_pools(low, rock.pools)
    low.name = low.data.name = name
    size = [round(d, 2) for d in low.dimensions]
    print(f"ROCK {name}: sculpt {len(high.data.polygons)} faces, low {sum(len(p.vertices) - 2 for p in low.data.polygons)} tris, size {size}", flush=True)
    if export:
        os.makedirs(OUT, exist_ok=True)
        select(low)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), use_selection=True, use_active_scene=True, export_yup=True,
                                  export_animations=False, export_image_format="AUTO", export_tangents=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    names = [a for a in args if a in ROCKS] or list(ROCKS)
    for key in names:
        build(key, "--no-export" not in args)
