"""Glowing mushrooms of the deep caves, and the ember lily of the volcanic island. Original designs.

  blender -b --factory-startup --python tools/blender/build_fungi.py -- [name ...]

Writes assets/models/doodads/fungi/<name>.glb. Helpers come from build_trees.py. Vertex coloured;
model_post_import.gd gives the "fungus" material shaders/fungus.gdshader, which draws each surface
by its kind, kept in UV.x: see KIND. UV2.x runs round a cap (or across a leaf), UV2.y outward.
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

OUT = os.path.join(ROOT, "assets", "models", "doodads", "fungi")
Z = Vector((0, 0, 1))
KIND = {"stalk": 0, "cap": 1, "gills": 2, "leaf": 3, "glow": 4}

BONE, UMBER = (0.62, 0.58, 0.56), (0.24, 0.2, 0.22)
PLUM, INK, RUSSET = (0.38, 0.16, 0.34), (0.13, 0.2, 0.42), (0.46, 0.2, 0.13)
TEAL, AZURE, VIOLET = (0.12, 0.85, 0.72), (0.2, 0.55, 1.0), (0.6, 0.32, 1.0)
# (how far out, how high) from the crown to the rim, then underneath back to the stalk
SHAPES = {
    "parasol": ([(0.0, 1.0), (0.28, 0.96), (0.56, 0.8), (0.82, 0.48), (0.97, 0.12), (1.0, -0.06)], [(0.97, -0.04), (0.7, 0.3), (0.4, 0.42), (0.13, 0.36)]),
    "bell": ([(0.0, 1.0), (0.3, 0.93), (0.55, 0.72), (0.74, 0.4), (0.9, 0.04), (1.0, -0.24)], [(0.96, -0.2), (0.74, 0.18), (0.46, 0.42), (0.16, 0.4)]),
    "dish": ([(0.0, 0.62), (0.34, 0.72), (0.66, 0.9), (0.9, 0.96), (1.0, 0.8)], [(0.97, 0.74), (0.68, 0.44), (0.4, 0.16), (0.14, -0.1)]),
}


def around(a):
    return Vector((math.cos(a), math.sin(a), 0))


def mix(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(x * (1 - k) + y * k for x, y in zip(a, b))


def dim(c, k):
    return tuple(min(1.0, x * k) for x in c)


class Fungus(Mesh):
    """A Mesh whose vertices say what kind of surface they are (UV.x)."""

    def __init__(self):
        super().__init__()
        self.kind = "stalk"

    def vert(self, co, rgb, uv=None, uv2=None, nrm=None):
        return super().vert(co, rgb, ((KIND[self.kind] + 0.5) / 8.0, 0.5), uv2 or (0.0, 0.0), nrm)

    def strip(self, a, b, closed=True):
        n = len(a)
        for k in range(n if closed else n - 1):
            self.face([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])

    def done(self, name, root):
        self.to_object(name + "_fungus", material("fungus", rough=0.6, two_sided=True), root, smooth=True)


def cap(m, seed, at, r, h, shape, skin, glow, lean=(0, 0), sides=18, wave=0.05):
    """A mushroom's cap over the point `at` (the top of its stalk)."""
    rot = Matrix.Rotation(lean[0], 4, "X") @ Matrix.Rotation(lean[1], 4, "Y")
    over, under = SHAPES[shape]

    def ring(q, z, col):
        out = []
        for k in range(sides):
            a = 6.28319 * k / sides
            d = around(a)
            j = 1 + q * 0.1 * noise.noise(Vector((d.x * 1.3, d.y * 1.3, seed * 2.3)))
            dz = wave * r * q ** 3 * (math.sin(a * 3 + seed) + 0.6 * math.sin(a * 5 + seed * 2))
            # The gill coordinate folds back at half way round, so it has no seam.
            out.append(m.vert(at + rot @ (d * r * q * j + Z * (z * h + dz)), col, uv2=(abs(k / sides * 2 - 1), q)))
        return out

    m.kind = "cap"
    rows = [ring(max(q, 0.02), z, dim(mix(skin, dim(glow, 0.55), max(0.0, q - 0.75) * 1.3), 1.0 - 0.3 * q)) for q, z in over]
    m.face(rows[0])
    for a, b in zip(rows[:-1], rows[1:]):
        m.strip(b, a)
    m.kind = "gills"
    rows = [ring(q, z, dim(glow, 0.45 + 0.55 * q)) for q, z in [over[-1]] + under]
    for a, b in zip(rows[:-1], rows[1:]):
        m.strip(b, a)
    return rot


def stalk(m, seed, pts, r0, r1, sides=9, foot=1.7):
    """Pale fibres, swollen at the foot. pts from the ground up; the last is the cap's place."""
    m.kind = "stalk"
    n = len(pts)
    radii = [(r0 + (r1 - r0) * i / (n - 1)) * (1 + (foot - 1) * max(0, 1 - i / (n - 1) * 3.2) ** 1.5) for i in range(n)]
    tube(m, pts, radii, sides, lambda h, a, i: mix(UMBER, BONE, 0.15 + 0.95 * h ** 0.7), wobble=0.06, seed=seed, cap_top=False)


def skirt(m, seed, at, r, drop, glow, sides=14):
    """The torn veil left round a stalk."""
    m.kind = "gills"
    rows = []
    for q, z in ((0.42, 0.0), (0.8, -0.35), (1.0, -1.0)):
        rows.append([m.vert(at + around(6.28319 * k / sides) * r * q + Z * drop * (z + (0.3 * math.sin(k * 2.4 + seed) if q == 1.0 else 0)),
                            mix(BONE, dim(glow, 0.7), q * 0.5), uv2=(abs(k / sides * 2 - 1), q)) for k in range(sides)])
    for a, b in zip(rows[:-1], rows[1:]):
        m.strip(b, a)


def threads(m, rnd, at, r, count, length, glow, z=0.0):
    """Fine feelers hanging under the rim, a bead of light on each."""
    for i in range(count):
        d = around(6.28319 * (i + rnd.uniform(-0.35, 0.35)) / count)
        p, l = at + d * r * rnd.uniform(0.72, 0.9) + Z * z, length * rnd.uniform(0.4, 1.0)
        q = p - Z * l + d * l * 0.08
        m.kind = "stalk"
        tube(m, [p, p.lerp(q, 0.5) + d * 0.02, q], [0.012, 0.009, 0.006], 3, lambda h, a, i: dim(glow, 0.5))
        m.kind = "glow"
        bead(m, q, rnd.uniform(0.03, 0.05), glow)


def bead(m, at, r, col, sides=6):
    rows = [[m.vert(at + around(6.28319 * k / sides) * r * c + Z * r * s, col) for k in range(sides)] for c, s in ((0.25, -1.2), (0.95, -0.4), (0.8, 0.5), (0.2, 1.1))]
    for a, b in zip(rows[:-1], rows[1:]):
        m.strip(a, b)
    m.face(rows[-1])


def shelf(m, seed, at, d, r, skin, glow):
    """A bracket growing out of a stalk toward d."""
    side = Z.cross(d)
    n = 9

    def arc(q, z, col, pull=0.0):
        out = []
        for k in range(n):
            a = math.pi * (k / (n - 1) - 0.5)
            j = 1 + 0.09 * math.sin(k * 2.1 + seed)
            out.append(m.vert(at + d * (math.cos(a) * r * q * j - pull) + side * math.sin(a) * r * q * j + Z * z * r, col, uv2=(k / (n - 1), q)))
        return out
    m.kind = "cap"
    rows = [arc(q, z, c) for q, z, c in ((0.12, 0.2, dim(skin, 0.7)), (0.6, 0.15, skin), (0.93, 0.03, mix(skin, glow, 0.25)), (1.0, -0.05, mix(skin, glow, 0.5)))]
    for a, b in zip(rows[:-1], rows[1:]):
        m.strip(b, a, False)
    m.kind = "gills"
    rows = [arc(q, z, dim(glow, c)) for q, z, c in ((1.0, -0.05, 1.0), (0.6, -0.1, 0.8), (0.12, -0.32, 0.4))]
    for a, b in zip(rows[:-1], rows[1:]):
        m.strip(b, a, False)


def sprout(m, rnd, seed, foot, h, shape, skin, glow, lean=0.18, plump=1.0, sides=13):
    """One whole mushroom of height h."""
    off = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * h * lean
    top = foot + off + Z * h * 0.78
    stalk(m, seed, [foot - Z * 0.12, foot + off * 0.1 + Z * h * 0.12, foot + off * 0.5 + Z * h * 0.42, top + Z * h * 0.05], h * 0.1 * plump, h * 0.06 * plump, 7 if sides > 10 else 5)
    cap(m, seed, top, h * rnd.uniform(0.34, 0.44) * plump, h * 0.24, shape, skin, glow, (-off.y / h * 0.9, off.x / h * 0.9), sides)


# ---------------------------------------------------------------- the models

def tree_a(m, rnd):
    """A parasol a house could shelter under."""
    top = Vector((0.12, 0.05, 4.75))
    stalk(m, 3, [Vector((0, 0, -0.4)), Vector((0.02, 0, 0.35)), Vector((0.12, 0.02, 1.5)), Vector((0.02, 0.06, 3.1)), top + Z * 0.5], 0.4, 0.24, 11, 2.0)
    cap(m, 3, top, 2.25, 1.15, "parasol", PLUM, TEAL, (0.05, 0.07), 26)
    skirt(m, 3, Vector((0.05, 0.06, 3.65)), 0.72, 0.5, TEAL)
    threads(m, rnd, top, 2.2, 13, 1.1, TEAL, 0.12)
    for i, (a, h) in enumerate(((0.6, 1.0), (2.4, 0.7), (4.4, 0.85))):
        sprout(m, rnd, i + 5, around(a) * rnd.uniform(0.85, 1.1), h, "bell", PLUM, TEAL)


def tree_b(m, rnd):
    """Two bells leaning away from one foot."""
    for seed, foot, mid, top, r, h, lean in ((7, (-0.15, 0, -0.4), (-0.5, 0.1, 2.4), (-0.85, 0.1, 4.7), 1.4, 1.55, (-0.03, -0.16)), (8, (0.35, 0.1, -0.4), (0.8, 0.0, 1.7), (1.35, -0.1, 3.35), 1.05, 1.2, (0.05, 0.22))):
        foot, mid, top = Vector(foot), Vector(mid), Vector(top)
        stalk(m, seed, [foot, foot.lerp(mid, 0.35), mid, top + Z * h * 0.42], 0.3, 0.17, 10, 1.9)
        cap(m, seed, top, r, h, "bell", INK, AZURE, lean, 22)
        threads(m, rnd, top, r, 8, 0.7, AZURE, 0.02)
    for i, (a, h) in enumerate(((1.6, 0.8), (3.6, 0.6), (5.1, 0.95))):
        sprout(m, rnd, i + 15, around(a) * rnd.uniform(0.75, 1.05), h, "bell", INK, AZURE)


def tree_c(m, rnd):
    """A tall dish on a stalk stepped with brackets."""
    pts = [Vector((0, 0, -0.4)), Vector((0, 0, 0.4)), Vector((-0.14, 0.05, 1.8)), Vector((0.06, 0.1, 3.4)), Vector((0.1, 0.0, 5.3))]
    stalk(m, 12, pts, 0.38, 0.2, 11, 1.9)
    cap(m, 12, Vector((0.1, 0.0, 5.05)), 1.35, 0.75, "dish", RUSSET, VIOLET, (-0.05, 0.04), 22, 0.07)
    for i in range(8):
        t = 0.9 + i * 0.47
        a = i * 2.15
        k = next(j for j in range(1, len(pts)) if pts[j].z >= t)
        at = pts[k - 1].lerp(pts[k], (t - pts[k - 1].z) / (pts[k].z - pts[k - 1].z))
        shelf(m, i, at + around(a) * 0.12, around(a), 0.86 - 0.055 * i, RUSSET, VIOLET)
    sprout(m, rnd, 21, Vector((0.9, 0.5, 0)), 0.8, "dish", RUSSET, VIOLET)
    sprout(m, rnd, 22, Vector((-0.75, -0.7, 0)), 0.55, "dish", RUSSET, VIOLET)


def clump(m, rnd):
    """Man-high caps crowding each other."""
    for i, (x, y, h, s) in enumerate(((0, 0, 2.6, "parasol"), (0.85, 0.3, 1.8, "bell"), (-0.75, 0.45, 1.6, "parasol"), (-0.35, -0.85, 1.25, "bell"), (0.6, -0.75, 1.0, "parasol"),
                                      (1.35, -0.35, 0.7, "bell"), (-1.3, -0.3, 0.65, "bell"), (0.15, 1.1, 0.8, "bell"))):
        sprout(m, rnd, i + 31, Vector((x, y, 0)), h, s, mix(INK, PLUM, rnd.random() * 0.6), mix(AZURE, TEAL, rnd.random()), 0.1, 1.15)


def patch(m, rnd):
    """Ankle- to knee-high caps in a loose ring."""
    for i in range(13):
        a, d = 6.28319 * i / 13 + rnd.uniform(-0.2, 0.2), rnd.uniform(0.35, 1.0)
        sprout(m, rnd, i + 51, around(a) * d, rnd.uniform(0.22, 0.62), rnd.choice(("bell", "bell", "parasol")), mix(PLUM, INK, rnd.random()), mix(TEAL, AZURE, rnd.random() * 0.7), 0.2, sides=10)


def blade_leaf(m, base, a, length, width, rise, droop, col, tip, kind="leaf", segs=6, cup=0.25):
    """A strap leaf (or petal) arching out toward angle a, folded along its rib."""
    m.kind = kind
    d, side = around(a), around(a + math.pi / 2)
    rows = []
    for i in range(segs + 1):
        t = i / segs
        p = base + d * length * (t * 0.95 - 0.12 * t * t) + Z * length * (rise * t - droop * t * t)
        w = width * (math.sin(math.pi * min(1.0, 0.16 + t * 0.84)) ** 0.7 if i < segs else 0.02)
        rows.append([m.vert(p + side * w * s + Z * abs(s) * w * cup, mix(col, tip, t * 0.8 + abs(s) * 0.25), uv2=(s * 0.5 + 0.5, t)) for s in (-1, 0, 1)])
    for r0, r1 in zip(rows[:-1], rows[1:]):
        m.strip(r0, r1, False)


def ember_lily(m, rnd):
    """Grows where the ground is hot: oxblood straps veined with ember, and a bud lit from inside."""
    dark, edge = (0.12, 0.035, 0.045), (0.34, 0.08, 0.05)
    for i in range(9):
        blade_leaf(m, Vector((0, 0, -0.05)), i * 2.4 + rnd.uniform(-0.2, 0.2), rnd.uniform(1.15, 1.6), 0.15, rnd.uniform(0.75, 1.0), rnd.uniform(0.75, 1.0), dark, edge)
    for i, (x, y, h, s) in enumerate(((0, 0, 1.25, 1.0), (0.32, 0.22, 0.85, 0.7), (-0.28, 0.24, 0.7, 0.6))):
        top = Vector((x * 1.4, y * 1.4, h))
        m.kind = "stalk"
        tube(m, [Vector((x * 0.3, y * 0.3, -0.1)), Vector((x * 0.8, y * 0.8, h * 0.5)), top], [0.05 * s, 0.04 * s, 0.055 * s], 6, lambda t, a, i: (0.2, 0.09, 0.08))
        m.kind = "glow"
        bead(m, top + Z * 0.2 * s, 0.13 * s, (1.0, 0.45, 0.1), 8)
        for k in range(6):
            blade_leaf(m, top - Z * 0.02, 6.28319 * k / 6 + i, 0.5 * s, 0.13 * s, 1.35, 0.35 if k % 2 else 0.1, (0.62, 0.12, 0.05), (0.95, 0.5, 0.12), "leaf", 5, 0.5)


ALL = {"mushroom_tree_a": (tree_a, 1), "mushroom_tree_b": (tree_b, 2), "mushroom_tree_c": (tree_c, 3),
       "mushroom_clump": (clump, 4), "mushroom_patch": (patch, 5), "ember_lily": (ember_lily, 6)}


def main():
    os.makedirs(OUT, exist_ok=True)
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or list(ALL):
        fn, seed = ALL[name]
        m, root = Fungus(), new_root(name, None)
        fn(m, random.Random(seed))
        m.done(name, root)
        bpy.context.view_layer.update()
        export_glb(root, os.path.join(OUT, name + ".glb"))
        pts = [c.matrix_world @ Vector(b) for c in root.children_recursive for b in c.bound_box]
        print("FUNGI", name, sum(len(p.vertices) - 2 for c in root.children for p in c.data.polygons),
              [round(max(p[i] for p in pts) - min(p[i] for p in pts), 2) for i in range(3)])


main()
