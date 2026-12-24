"""Builds the bones lying about the maps, on the rock sculptor (build_rocks.py).

  blender -b --factory-startup -P tools/blender/build_bones.py -- [--no-export] [name ...]

Skulls and bones are fused from limbs (chains of points with a width) and balls,
sockets are cut out, then the rock carve, decimate and bake run with a bone look.
In game RockTint gives the "rock_bone" material its ivory and the map's snow or sand.
Beasts are our own: a horned drake, a tusker, and the big folk of the bone pile.
Skulls face +Y in their own frame; at() moves, turns, tips and scales what follows.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

import build_rocks as rocks

BONE = rocks.look(0.3, 0.006, crack=0.5, cut=0.004, grain=0.0035)
BONE.update(mat="rock_bone", reach=0.07, cage=0.012, voxel=0.0095, fine=0.35)


class Bones(rocks.Rock):
    def __init__(self, seed):
        super().__init__(seed)
        self.m = Matrix()
        self.cuts = bmesh.new()

    def at(self, x=0.0, y=0.0, z=0.0, yaw=0.0, pitch=0.0, roll=0.0, scale=1.0):
        """pitch lifts the nose, roll tips to the side (degrees)."""
        turn = Matrix.Rotation(math.radians(yaw), 4, "Z") @ Euler((math.radians(pitch), math.radians(roll), 0)).to_matrix().to_4x4()
        self.m = Matrix.Translation((x, y, z)) @ turn @ Matrix.Scale(scale, 4)

    def _hull(self, bm, points):
        bmesh.ops.convex_hull(bm, input=[bm.verts.new(self.m @ Vector(p)) for p in points])

    def ball(self, c, r, cut=False):
        r = (r, r, r) if isinstance(r, (int, float)) else r
        pts = []
        for i in range(8):
            z = math.cos(math.pi * (i + 0.5) / 8)
            w = math.sqrt(1 - z * z)
            pts += [(c[0] + math.cos(a) * w * r[0], c[1] + math.sin(a) * w * r[1], c[2] + z * r[2]) for a in (k * math.tau / 14 for k in range(14))]
        self._hull(self.cuts if cut else self.bm, pts)

    def limb(self, pts, flat=1.0):
        """Points (x, y, z, radius) joined up. flat squashes the section sideways."""
        def ring(p):
            out = []
            for i in range(6):
                z = math.cos(math.pi * (i + 0.5) / 6)
                w = math.sqrt(1 - z * z)
                out += [(p[0] + math.cos(a) * w * p[3] * flat, p[1] + math.sin(a) * w * p[3], p[2] + z * p[3]) for a in (k * math.tau / 10 for k in range(10))]
            return out
        for a, b in zip(pts[:-1], pts[1:]):
            self._hull(self.bm, ring(a) + ring(b))

    def loft(self, rings):
        """Oval sections (y, z, half width, half height) along Y."""
        for a, b in zip(rings[:-1], rings[1:]):
            pts = []
            for y, z, w, h in (a, b):
                pts += [(math.cos(t) * w, y, z + math.sin(t) * h) for t in (k * math.tau / 14 for k in range(14))]
            self._hull(self.bm, pts)

    def both(self, fn):
        for s in (-1, 1):
            fn(s)

    def long_bone(self, x, y, length, yaw, thick=0.07, z=None, pitch=0.0):
        """A thigh or shin: waisted shaft, two knuckles at one end, a ball at the other."""
        self.at(x, y, thick * 0.9 if z is None else z, yaw=yaw, pitch=pitch)
        h = length / 2
        self.limb([(0, -h, 0, thick * 1.15), (0, -h * 0.6, 0.01, thick * 0.72), (0, 0, 0.025, thick * 0.6), (0, h * 0.65, 0.01, thick * 0.74), (0, h, 0, thick * 1.05)])
        for s in (-1, 1):
            self.ball((s * thick * 0.85, h + thick * 0.35, -0.01), (thick * 0.95, thick * 1.2, thick * 1.1))
        self.ball((thick * 0.75, -h - thick * 0.5, 0.02), thick * 1.15)
        self.ball((-thick * 0.8, -h + thick * 0.1, 0.0), thick * 0.9)

    def vertebra(self, y, z, r, spine):
        self.ball((0, y, z), (r, r * 0.8, r))
        self.limb([(0, y, z + r * 0.4, r * 0.4), (0, y - r * 0.7, z + r + spine, r * 0.24)], flat=0.6)
        for s in (-1, 1):
            self.limb([(0, y, z, r * 0.45), (s * r * 2.0, y - r * 0.3, z + r * 0.35, r * 0.26)])

    # ------------------------------------------------ skulls

    def drake(self, horns=True, jaw=True):
        """Long toothed skull, 1.7 m nose to nape, resting on its lower jaw."""
        self.loft([(-0.42, 0.62, 0.2, 0.17), (-0.15, 0.62, 0.32, 0.25), (0.15, 0.6, 0.31, 0.22), (0.42, 0.52, 0.2, 0.15),
                   (0.8, 0.45, 0.17, 0.115), (1.12, 0.43, 0.165, 0.11), (1.26, 0.41, 0.1, 0.075)])
        self.limb([(0, 0.35, 0.66, 0.05), (0, 0.8, 0.56, 0.035), (0, 1.1, 0.53, 0.045)])

        def side(s):
            # Brow, cheek bar, jaw hinge.
            self.limb([(s * 0.16, 0.44, 0.66, 0.05), (s * 0.31, 0.2, 0.77, 0.07), (s * 0.34, -0.12, 0.76, 0.075), (s * 0.27, -0.38, 0.7, 0.08)])
            self.limb([(s * 0.2, 0.55, 0.42, 0.06), (s * 0.37, 0.2, 0.42, 0.06), (s * 0.4, -0.12, 0.44, 0.065), (s * 0.31, -0.4, 0.52, 0.09)])
            self.limb([(s * 0.37, 0.0, 0.43, 0.045), (s * 0.35, -0.06, 0.74, 0.045)])
            self.ball((s * 0.35, 0.18, 0.59), (0.17, 0.155, 0.115), cut=True)
            self.ball((s * 0.37, -0.22, 0.6), (0.13, 0.11, 0.09), cut=True)
            self.ball((s * 0.1, 1.2, 0.47), (0.05, 0.085, 0.05), cut=True)
            self.ball((s * 0.2, 0.62, 0.52), (0.06, 0.12, 0.045), cut=True)
            for k in range(7):
                y = 0.42 + k * 0.125
                long = 0.17 if k in (4, 5) else 0.1 + 0.02 * (k % 2)
                self.limb([(s * (0.185 - 0.012 * k), y, 0.39, 0.036), (s * (0.19 - 0.012 * k), y + 0.02, 0.38 - long, 0.012)])
            if horns:
                self.limb([(s * 0.22, -0.3, 0.76, 0.1), (s * 0.36, -0.6, 0.9, 0.082), (s * 0.5, -0.92, 0.93, 0.058), (s * 0.55, -1.2, 0.84, 0.02)])
            if jaw:
                self.limb([(s * 0.33, -0.4, 0.42, 0.07), (s * 0.35, -0.3, 0.16, 0.085), (s * 0.27, 0.3, 0.08, 0.075), (s * 0.14, 1.05, 0.07, 0.07), (s * 0.03, 1.2, 0.08, 0.075)])
                for k in range(5):
                    self.limb([(s * (0.235 - 0.026 * k), 0.5 + k * 0.14, 0.11, 0.034), (s * (0.235 - 0.026 * k), 0.49 + k * 0.14, 0.25, 0.011)])
        self.both(side)

    def tusker(self):
        """Tall domed skull with a trunk hole and long curling tusks."""
        self.ball((0, -0.1, 0.72), (0.44, 0.42, 0.46))
        self.ball((0, 0.02, 1.02), (0.32, 0.3, 0.24))
        self.loft([(0.05, 0.55, 0.38, 0.32), (0.35, 0.42, 0.31, 0.24), (0.62, 0.3, 0.26, 0.17)])
        self.ball((0, 0.4, 0.74), (0.15, 0.2, 0.13), cut=True)

        def side(s):
            self.limb([(s * 0.26, 0.36, 0.72, 0.08), (s * 0.42, 0.18, 0.76, 0.075), (s * 0.45, -0.15, 0.66, 0.07)])
            self.limb([(s * 0.3, 0.42, 0.36, 0.075), (s * 0.47, 0.1, 0.4, 0.065), (s * 0.46, -0.25, 0.46, 0.08)])
            self.ball((s * 0.43, 0.2, 0.57), (0.13, 0.14, 0.115), cut=True)
            self.ball((s * 0.46, -0.16, 0.56), (0.1, 0.1, 0.07), cut=True)
            self.limb([(s * 0.17, 0.3, 0.42, 0.13), (s * 0.23, 0.68, 0.23, 0.125)])
            self.limb([(s * 0.23, 0.62, 0.25, 0.085), (s * 0.34, 0.95, 0.12, 0.085), (s * 0.46, 1.3, 0.13, 0.076), (s * 0.5, 1.62, 0.3, 0.06),
                       (s * 0.42, 1.8, 0.56, 0.042), (s * 0.27, 1.82, 0.78, 0.015)])
            for k in range(3):
                self.ball((s * 0.15, 0.2 + k * 0.13, 0.14), (0.05, 0.06, 0.08))
        self.both(side)

    def folk(self, horns=0.0):
        """A big-folk skull about 0.5 m tall, no lower jaw: cranium, brow, cheeks, teeth."""
        self.ball((0, -0.06, 0.31), (0.195, 0.235, 0.2))
        self.loft([(0.04, 0.2, 0.165, 0.16), (0.15, 0.17, 0.135, 0.14), (0.19, 0.11, 0.1, 0.08)])
        self.limb([(-0.15, 0.13, 0.32, 0.036), (0, 0.185, 0.315, 0.036), (0.15, 0.13, 0.32, 0.036)])
        self.limb([(0, 0.18, 0.31, 0.026), (0, 0.215, 0.235, 0.022)])

        def side(s):
            self.limb([(s * 0.09, 0.19, 0.17, 0.036), (s * 0.165, 0.12, 0.19, 0.038), (s * 0.185, -0.03, 0.2, 0.03)])
            self.ball((s * 0.078, 0.2, 0.25), (0.056, 0.085, 0.048), cut=True)
            self.ball((s * 0.02, 0.22, 0.165), (0.02, 0.05, 0.036), cut=True)
            for k in range(3):
                self.limb([(s * (0.02 + k * 0.036), 0.2 - k * 0.012, 0.075, 0.021), (s * (0.02 + k * 0.036), 0.2 - k * 0.012, 0.025, 0.015)])
            if horns:
                self.limb([(s * 0.12, 0.02, 0.44, 0.05), (s * 0.21, 0.02, 0.52, 0.04), (s * 0.25, 0.05, 0.52 + horns, 0.01)])
        self.both(side)


# ---------------------------------------------------------------- the bones

def bones_drake(b):
    b.at(-0.15, -0.35, -0.02, yaw=-24, roll=5)
    b.drake()
    b.long_bone(0.95, -0.35, 1.25, yaw=22)
    b.long_bone(-0.95, 0.35, 1.1, yaw=-38, thick=0.062)
    b.at(0.7, 0.95, 0.1, yaw=60, roll=70)
    b.vertebra(0, 0, 0.1, 0.12)
    b.at(-0.75, -0.95, 0.09, yaw=130, roll=-60)
    b.vertebra(0, 0, 0.09, 0.1)


def bones_ribs(b):
    """A carcass sunk to its spine: ribs curving up out of the ground."""
    b.at(0, 0, 0.0, yaw=4)
    n = 9
    for i in range(16):
        y = -1.6 + i * 0.205
        b.vertebra(y, 0.1 + 0.05 * math.sin(i * 0.6), 0.1 - 0.035 * max(0, i - 9) / 6, 0.09)
    for i in range(n):
        t = i / (n - 1)
        y = -1.45 + i * 0.235
        size = 0.72 + 0.42 * math.sin(math.pi * (0.25 + 0.65 * t))
        for s in (-1, 1):
            broken = b.rng.uniform() < 0.24
            reach = b.rng.uniform(0.45, 0.62) if broken else b.rng.uniform(0.92, 1.0)
            pts = []
            for k in range(7):
                a = k / 6 * reach
                th = a * 2.55
                pts.append((s * (0.09 + math.sin(th) * 0.6 * size), y - 0.2 * a - 0.03 * s, 0.1 + (1 - math.cos(th)) * 0.56 * size, 0.047 - (0.004 if broken else 0.024) * a))
            b.limb(pts)
    b.long_bone(0.95, 1.25, 0.85, yaw=70, thick=0.055)


def bones_tusker(b):
    b.at(0.05, -0.5, -0.06, yaw=14, pitch=-3, roll=-6)
    b.tusker()
    b.long_bone(-0.95, -0.2, 1.35, yaw=-12, thick=0.082)
    b.long_bone(0.75, -0.95, 1.0, yaw=62, thick=0.075)
    b.at(-0.6, 0.95, 0.1, yaw=-40, roll=65)
    b.vertebra(0, 0, 0.115, 0.13)


def bones_pile(b):
    b.at(0, 0, -0.1)
    b.ball((0, 0, 0), (1.05, 1.2, 0.36))  # what the heap has sunk into
    for x, y, long, yaw, z, pitch in ((0.55, -0.55, 1.2, 28, 0.2, 3), (-0.5, 0.35, 1.3, -20, 0.27, -5), (0.35, 0.75, 1.15, 72, 0.22, 4), (-0.7, -0.7, 1.05, 105, 0.13, 0),
                                     (0.1, 0.0, 1.25, 50, 0.36, 7), (-0.25, -0.35, 1.1, -62, 0.34, -6), (1.1, 0.3, 0.95, -10, 0.07, 0), (-1.2, 0.2, 0.9, 12, 0.06, 0)):
        b.long_bone(x, y, long, yaw, thick=0.06, z=z, pitch=pitch)
    b.at(0.05, 0.3, 0.42, yaw=-165, pitch=-8, roll=8, scale=1.15)
    b.folk(horns=0.16)
    b.at(-0.35, -0.55, 0.3, yaw=150, pitch=4, roll=-14)
    b.folk()
    b.at(0.6, -0.15, 0.3, yaw=-110, pitch=-6, roll=12)
    b.folk()
    b.at(0.45, -1.2, -0.02, yaw=-160, roll=16)
    b.folk()
    b.at(-0.65, 0.95, 0.02, yaw=40, roll=-24, scale=1.05)
    b.folk(horns=0.1)
    for i in range(6):
        a = i * 1.05 + 0.4
        b.at(math.cos(a) * 0.85, math.sin(a) * 0.95, 0.12, yaw=math.degrees(a) + 90, pitch=8, roll=30)
        b.limb([(0, -0.4, 0, 0.032), (0.1, -0.1, 0.07, 0.034), (0.08, 0.22, 0.08, 0.03), (-0.04, 0.46, 0.0, 0.02)])


def bones_skull(b):
    """One horned drake skull, its jaw long gone, sunk to the teeth."""
    b.at(0, 0, -0.42, pitch=4, roll=-9, yaw=8)
    b.drake(jaw=False)
    b.at(0.55, 0.75, 0.06, yaw=35, roll=80)
    b.vertebra(0, 0, 0.09, 0.1)


rocks.ROCKS.update({
    "bones_drake": (bones_drake, 51, 1900, 1024, BONE),
    "bones_ribs": (bones_ribs, 52, 1900, 1024, BONE),
    "bones_tusker": (bones_tusker, 53, 1700, 1024, BONE),
    "bones_pile": (bones_pile, 54, 2400, 1024, BONE),
    "bones_skull": (bones_skull, 55, 1100, 1024, BONE),
})
ALL = [n for n in rocks.ROCKS if n.startswith("bones_")]

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for key in [a for a in args if a in ALL] or ALL:
        rocks.build(key, "--no-export" not in args, Bones)
