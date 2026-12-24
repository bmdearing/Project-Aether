"""Swamp and bog flora (original designs): bald cypresses hung with moss, willows, stilt-rooted
trees, drowned snags, stumps, logs, cypress knees, bog plants and shallow peat pools.

  blender -b --factory-startup --python tools/blender/build_bog.py -- [name ...] [review=<file.png>]

Writes assets/models/doodads/grove/<name>.glb. Same look, helpers and material names as
build_trees.py, so TreeTint recolours wood, leaves and hanging moss with the ground style's
palette; tree_sedge, tree_pitcher and tree_cotton keep their baked colours. WorldFlora gives
bog_moss and bog_water their shaders.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector, noise

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUILD, EXPORT = ["bush_small"], False      # build_trees.py builds something as it loads
exec(compile(open(os.path.join(ROOT, "tools", "blender", "build_trees.py"), encoding="utf-8").read(), "build_trees.py", "exec"))
clear_previous()
for ob in list(bpy.data.objects):            # the startup cube, camera and lamp
    bpy.data.objects.remove(ob, do_unlink=True)

CYPRESS_BARK = (0.42, 0.35, 0.3)
MOSS_TOP, MOSS_TIP = (0.36, 0.42, 0.3), (0.62, 0.66, 0.5)
Z = Vector((0, 0, 1))


def around(a):
    return Vector((math.cos(a), math.sin(a), 0))


def wood(rgb, seed, moss=0.0):
    """Bark, greener low down."""
    base = bark_colour(rgb, seed)

    def f(h, a, i):
        c = base(h, a, i)
        k = moss * max(0.0, 1 - h * 2.2) * (0.6 + 0.6 * noise.noise(Vector((a * 7, h * 5, seed))))
        return tuple(x * (1 - k) + y * k for x, y in zip(c, (0.24, 0.32, 0.16)))
    return f


def beard(m, top, length, rnd, threads=3, width=0.05):
    """Hanging moss: a few thin threads of uneven length from one spot."""
    for k in range(threads):
        off = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * width * 2.2
        strand(m, top + off, length * rnd.uniform(0.45, 1.0), width * rnd.uniform(0.6, 1.1), MOSS_TOP, MOSS_TIP, seed=rnd.random() * 999, segs=2)


def whip(m, top, out, length, width, hue, rnd):
    """A willow's hanging shoot: a leafy strip that leans out, then drops straight."""
    side = Vector((-out.y, out.x, 0))
    turn = rnd.uniform(-0.7, 0.7)
    side = (side * math.cos(turn) + out * math.sin(turn)).normalized()
    cell, r, lit = rnd.randrange(4), rnd.random(), rnd.uniform(0.88, 1.1)
    u0 = (1 - CELL) * (cell % 2)
    v0 = (1 - CELL) * (cell // 2)
    prev = None
    for i in range(5):
        t = i / 4
        p = top + out * length * 0.16 * math.sin(t * 1.9) - Z * length * t
        c = hsv(hue + 0.02 * t, 0.58, (0.34 + 0.34 * t) * lit)
        w = width * (1 - 0.35 * t)
        n = (out * 0.8 + Z * 0.5).normalized()
        ring = [m.vert(p + side * w * s, c, (u0 + CELL * (s + 1) / 2, v0 + CELL * t), (r, t), n) for s in (-1, 1)]
        if prev:
            m.face([prev[0], prev[1], ring[1], ring[0]])
        prev = ring


def flat_colour(seed, bot, top, hue):
    return canopy_colour(seed, bot, top, hue, 0.55)


# ---------------------------------------------------------------- trees

def cypress(name, seed, height, spread, tiers=5):
    """Bald cypress: a trunk swollen and fluted at the foot, bare for half its height, then flat
    feathery shelves with moss hanging under them."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    bark, leaves, moss = Mesh(), Mesh(), Mesh()
    r0 = height * 0.034
    lean = around(rnd.uniform(0, 6.28)) * height * 0.035
    ks = [0, 0.03, 0.08, 0.15, 0.24, 0.4, 0.6, 0.8, 1.0]
    pts = [Vector((0, 0, height * k - (0.4 if k == 0 else 0))) + lean * math.sin(k * 2.4) for k in ks]
    radii = [r0 * f for f in (3.3, 2.75, 2.05, 1.5, 1.2, 1.0, 0.8, 0.5, 0.16)]
    ribs = 7
    tube(bark, pts, radii, 21, wood(CYPRESS_BARK, seed, 0.75), seed=seed, sheet=1.5,
         flare=lambda a, i: 1.0 + (0.3, 0.27, 0.22, 0.15, 0.08, 0.03, 0, 0, 0)[i] * math.cos(ribs * a + seed))
    bot, top = height * 0.42, height * 1.04
    hue = GREEN_HUE - 0.03 + rnd.uniform(-0.02, 0.02)
    a = rnd.uniform(0, 6.28)
    for k in range(tiers * 2):
        t = k / (tiers * 2 - 1)
        h = height * (0.5 + 0.44 * t)
        a += 2.4 + rnd.uniform(-0.3, 0.3)
        out = around(a)
        i = max(j for j in range(len(ks)) if ks[j] * height <= h)
        i = min(i, len(ks) - 2)
        st = pts[i].lerp(pts[i + 1], (h / height - ks[i]) / (ks[i + 1] - ks[i]))
        reach = spread * (1.0 - 0.5 * t) * rnd.uniform(0.75, 1.05)
        en = st + out * reach + Z * reach * rnd.uniform(0.05, 0.22)
        limb = bezier(st, st + out * reach * 0.35 + Z * reach * 0.16, en - out * reach * 0.3, en, 4)
        lr = r0 * (0.42 - 0.2 * t)
        tube(bark, limb, [lr * (1 - 0.18 * j) for j in range(5)], 5, wood(CYPRESS_BARK, seed + k), seed=seed + k, sheet=0.9)
        for at, size in ((limb[-1], 1.0), (limb[2] + Vector((-out.y, out.x, 0)) * reach * rnd.choice((-0.28, 0.28)), 0.72)):
            r = reach * 0.44 * size
            leaf_clump(leaves, at + Z * r * 0.2, (r, r, r * 0.36), flat_colour(seed, bot, top, hue + rnd.uniform(-0.02, 0.02)),
                       Vector((0, 0, bot)), 20 if size == 1.0 else 13, r * 0.8, seed=seed * 7 + k * 3 + int(size), droop=0.35, heart=0.5)
        for j in (2, 3, 4):
            if rnd.random() < 0.8:
                beard(moss, limb[j] - Z * lr, height * rnd.uniform(0.07, 0.17), rnd)
    leaf_clump(leaves, pts[-1], (spread * 0.4, spread * 0.4, spread * 0.24), flat_colour(seed, bot, top, hue), Vector((0, 0, bot)), 26,
               spread * 0.34, seed=seed, droop=0.1, heart=0.5)
    bark.to_object(name + "_bark", material("tree_bark_broad"), root, smooth=True)
    leaves.to_object(name + "_leaves", material("tree_leaf_acacia", rough=0.95, two_sided=True), root)
    moss.to_object(name + "_moss", material("tree_moss", rough=0.95), root)
    return root


def willow(name, seed, height, spread):
    """Weeping willow: a short leaning trunk, a low dome, and curtains nearly to the ground."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    bark, leaves, whips = Mesh(), Mesh(), Mesh()
    r0 = height * 0.062
    lean = around(rnd.uniform(0, 6.28)) * height * 0.08
    fork = Vector((0, 0, height * 0.4)) + lean
    pts = bezier(Vector((0, 0, -0.3)), Vector((0, 0, height * 0.16)) - lean * 0.5, fork - Z * height * 0.12, fork, 6)
    tube(bark, pts, [r0 * f for f in (1.7, 1.3, 1.08, 1.0, 0.95, 0.95, 0.9)], 12, wood(BROAD_BARK, seed, 0.8), wobble=0.12, seed=seed, sheet=1.4,
         flare=lambda a, i: 1.0 + (0.3, 0.16, 0.05, 0, 0, 0, 0)[i] * math.cos(5 * a + seed))
    hue = GREEN_HUE - 0.06
    bot, top = height * 0.1, height
    centre = fork + Z * height * 0.3
    for k in range(6):
        out = around(6.28 * k / 6 + rnd.uniform(-0.25, 0.25))
        en = fork + out * spread * rnd.uniform(0.5, 0.68) + Z * height * rnd.uniform(0.28, 0.42)
        tube(bark, bezier(fork - Z * 0.2, fork + out * spread * 0.12 + Z * height * 0.18, en - out * spread * 0.2, en, 4),
             [r0 * 0.52 * (1 - 0.18 * j) for j in range(5)], 6, wood(BROAD_BARK, seed + k), seed=seed + k, sheet=1.0)
        r = spread * 0.42
        leaf_clump(leaves, en, (r, r, r * 0.55), flat_colour(seed, bot, top, hue), centre - Z * 2, 30, r * 0.7, seed=seed * 3 + k, droop=0.7, heart=0.55)
    leaf_clump(leaves, centre + Z * height * 0.12, (spread * 0.55, spread * 0.55, height * 0.16), flat_colour(seed, bot, top, hue), centre - Z * 2, 46,
               spread * 0.32, seed=seed, droop=0.5, heart=0.6)
    for ring, (rr, n, z) in enumerate(((1.0, 44, 0.66), (0.82, 34, 0.76), (0.6, 22, 0.8))):
        for k in range(n):
            out = around(6.28 * (k + rnd.uniform(-0.35, 0.35)) / n)
            p = fork.xy.to_3d() + out * spread * rr * rnd.uniform(0.86, 1.04) + Z * height * z * rnd.uniform(0.94, 1.06)
            # Longest on the outside; parted here and there so you can see in.
            whip(whips, p, out, p.z * (0.82 - 0.16 * ring) * (0.62 + 0.38 * abs(math.sin(k * 0.7 + seed))), spread * 0.075, hue, rnd)
    bark.to_object(name + "_bark", material("tree_bark_broad"), root, smooth=True)
    leaves.to_object(name + "_leaves", material("tree_leaf_broad", rough=0.95, two_sided=True), root)
    whips.to_object(name + "_whips", material("tree_frond", rough=0.9, two_sided=True), root)
    return root


def stilt_tree(name, seed, height, spread, stilts=9):
    """A tree the water left standing on its roots: the trunk starts at head height, on arching stilts."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    bark, leaves, moss = Mesh(), Mesh(), Mesh()
    r0 = height * 0.04
    foot = height * 0.2
    lean = around(rnd.uniform(0, 6.28)) * height * 0.1
    top = Vector((0, 0, height * 0.66)) + lean
    pts = bezier(Vector((0, 0, foot * 0.8)), Vector((0, 0, height * 0.35)) - lean * 0.6, top - Z * height * 0.15 + lean * 0.3, top, 5)
    tube(bark, pts, [r0 * f for f in (0.7, 1.15, 1.0, 0.9, 0.8, 0.65)], 9, wood(CYPRESS_BARK, seed, 0.4), wobble=0.12, seed=seed, sheet=1.2)
    for k in range(stilts):
        out = around(6.28 * k / stilts + rnd.uniform(-0.25, 0.25))
        reach = height * rnd.uniform(0.13, 0.27)
        st = Vector((0, 0, foot * rnd.uniform(0.95, 1.6))) + out * r0 * 0.3
        en = out * reach - Z * 0.35
        rp = bezier(st, st + out * reach * 0.55 + Z * foot * 0.12, out * reach * 0.98 + Z * foot * 0.6, en, 6)
        rr = r0 * rnd.uniform(0.3, 0.46)
        tube(bark, rp, [rr * (1.1 - 0.07 * i) for i in range(7)], 5, lambda h, a, i: wood(CYPRESS_BARK, seed, 0.9)(0.5 * (1 - h), a, i), seed=seed + k, sheet=0.8, cap_top=False)
        if rnd.random() < 0.45:
            beard(moss, rp[2] - Z * rr, foot * rnd.uniform(0.3, 0.6), rnd, 2, 0.035)
    bot, high = height * 0.45, height
    for k in range(5):
        out = around(6.28 * k / 5 + rnd.uniform(-0.3, 0.3))
        en = top + out * spread * rnd.uniform(0.5, 0.75) + Z * height * rnd.uniform(0.02, 0.2)
        tube(bark, bezier(pts[-2], pts[-2] + out * spread * 0.2 + Z * height * 0.06, en - out * spread * 0.15, en, 3),
             [r0 * 0.5 * (1 - 0.2 * j) for j in range(4)], 5, wood(CYPRESS_BARK, seed + k), seed=seed + k, sheet=0.9)
        r = spread * rnd.uniform(0.42, 0.52)
        leaf_clump(leaves, en, (r, r, r * 0.55), flat_colour(seed, bot, high, GREEN_HUE), Vector((0, 0, bot)), 34, r * 0.72, seed=seed * 5 + k, droop=0.3, heart=0.55)
        beard(moss, en - Z * r * 0.35, height * rnd.uniform(0.1, 0.2), rnd)
    leaf_clump(leaves, top + Z * height * 0.2, (spread * 0.5, spread * 0.5, height * 0.12), flat_colour(seed, bot, high, GREEN_HUE), Vector((0, 0, bot)), 36,
               spread * 0.36, seed=seed, droop=0.2, heart=0.55)
    bark.to_object(name + "_bark", material("tree_bark_ashen"), root, smooth=True)
    leaves.to_object(name + "_leaves", material("tree_leaf_broad", rough=0.95, two_sided=True), root)
    moss.to_object(name + "_moss", material("tree_moss", rough=0.95), root)
    return root


def splinters(m, top, r, d, rnd, col, n=7, most=2.6):
    """The torn end of a snapped trunk."""
    side = d.orthogonal().normalized()
    other = d.cross(side)
    for k in range(n):
        a, b = 6.28 * k / n, 6.28 * (k + 1) / n
        p, q = (top + (side * math.cos(x) + other * math.sin(x)) * r for x in (a, b))
        tip = top + (side * math.cos((a + b) / 2) + other * math.sin((a + b) / 2)) * r * 0.75 + d * r * rnd.uniform(0.2, 1.0) * most
        inner = top - d * r * 0.3
        c = col(1.0, k / n, 0)
        pale = tuple(min(1.0, x * 1.5) for x in c)
        vs = [m.vert(p, c), m.vert(q, c), m.vert(tip, pale), m.vert(inner, tuple(x * 0.35 for x in c))]
        m.face([vs[0], vs[1], vs[2]])
        m.face([vs[1], vs[3], vs[2]])
        m.face([vs[3], vs[0], vs[2]])


def snag(name, seed, height, limbs):
    """A drowned tree: grey, snapped off, a few broken limbs trailing moss."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    bark, moss = Mesh(), Mesh()
    r0 = height * 0.055
    lean = around(rnd.uniform(0, 6.28)) * height * rnd.uniform(0.06, 0.16)
    top = Vector((0, 0, height)) + lean
    pts = bezier(Vector((0, 0, -0.4)), Vector((0, 0, height * 0.35)) - lean * 0.4, top - Z * height * 0.3, top, 6)
    col = wood(DEAD_BARK, seed, 0.9)
    radii = [r0 * f for f in (2.1, 1.25, 1.0, 0.88, 0.78, 0.7, 0.62)]
    tube(bark, pts, radii, 12, col, wobble=0.12, seed=seed, cap_top=False, sheet=1.3,
         flare=lambda a, i: 1.0 + (0.32, 0.12, 0.05, 0, 0, 0, 0)[i] * math.cos(5 * a + seed))
    splinters(bark, top, radii[-1], (pts[-1] - pts[-2]).normalized(), rnd, col)
    for k in range(limbs):
        i = rnd.choice((3, 4, 5))
        out = around(2.4 * k + rnd.uniform(-0.4, 0.4))
        L = height * rnd.uniform(0.16, 0.34)
        d = (out + Z * rnd.uniform(0.0, 0.5)).normalized()
        en = pts[i] + d * L
        limb = bezier(pts[i], pts[i] + d * L * 0.4 + Z * L * 0.12, en - Z * L * 0.1, en, 4)
        lr = r0 * rnd.uniform(0.26, 0.4)
        tube(bark, limb, [lr * (1 - 0.16 * j) for j in range(5)], 6, wood(DEAD_BARK, seed + k), seed=seed + k, sheet=0.9, cap_top=False)
        splinters(bark, en, lr * 0.36, d, rnd, wood(DEAD_BARK, seed + k), 4)
        for j in (2, 3, 4):
            if rnd.random() < 0.75:
                beard(moss, limb[j], height * rnd.uniform(0.08, 0.2), rnd, 3, 0.045)
    bark.to_object(name + "_bark", material("tree_bark_dead"), root, smooth=True)
    moss.to_object(name + "_moss", material("tree_moss", rough=0.95), root)
    return root


def far_cypress(name):
    return far_tree(name, [((1.6, 0.4, 6.7), (2.0, 1.8, 0.7)), ((-1.7, 0.6, 7.6), (1.9, 1.8, 0.7)), ((0.5, -1.4, 8.7), (1.8, 1.8, 0.7)), ((-0.4, 1.1, 9.9), (1.6, 1.6, 0.7)), ((0, 0, 11.6), (1.4, 1.4, 0.8))],
                    (10.5, 0.75, 0.12), seed=4, bark_rgb=CYPRESS_BARK, leaf_mat="tree_leaf_acacia", cards=12)


def far_willow(name):
    return far_tree(name, [((0, 0, 4.6), (3.5, 3.5, 2.7)), ((0, 0, 6.3), (2.6, 2.6, 1.5))], (3.0, 0.5, 0.4), seed=9, cards=26)


# ---------------------------------------------------------------- dead wood

def knees(name, seed, count, size):
    """Cypress knees: blunt cones the roots push up out of the mud."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    bark = Mesh()
    for k in range(count):
        p = around(rnd.uniform(0, 6.28)) * size * 1.5 * math.sqrt(rnd.random())
        h = size * rnd.uniform(0.35, 1.0)
        tilt = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * h * 0.14
        r = h * rnd.uniform(0.2, 0.28) + 0.04
        pts = [p - Z * 0.25, p + Z * h * 0.12, p + Z * h * 0.45 + tilt * 0.4, p + Z * h * 0.8 + tilt, p + Z * h + tilt * 1.2]
        tube(bark, pts, [r * 1.5, r * 1.1, r * 0.72, r * 0.52, r * 0.2], 8, wood(CYPRESS_BARK, seed + k, 0.6), wobble=0.25, seed=seed + k, sheet=0.6)
    bark.to_object(name + "_bark", material("tree_bark_broad"), root, smooth=True)
    return root


def moss_cap(m, centre, along, length, r, rnd):
    """A cushion of moss lying over the top of a log or stump."""
    side = Vector((-along.y, along.x, 0)).normalized()
    rows = []
    for i in range(7):
        t = i / 6
        w = r * 1.02 * math.sin(math.pi * min(1, max(0.0, t * 0.94 + 0.03))) ** 0.5
        row = []
        for j in range(6):
            a = (j / 5 - 0.5) * 2.1 * (w / r)
            lift = r * (1.05 + 0.07 * noise.noise(Vector((i * 0.9, j * 0.8, centre.x))) - (0.09 if j in (0, 5) or i in (0, 6) else 0))
            row.append(m.vert(centre + along * length * (t - 0.5) + side * math.sin(a) * lift + Z * math.cos(a) * lift,
                              tuple(c * (0.75 + 0.35 * math.cos(a)) for c in (0.27, 0.36, 0.11))))
        rows.append(row)
    for i in range(6):
        for j in range(5):
            m.face([rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]])


def hollow_end(m, p, r, d, col, seed):
    """The open end of a rotten log: a rim and a dark tube going in."""
    side = d.orthogonal().normalized()
    other = d.cross(side)
    n = 12
    rings = []
    for rr, depth, dark in ((1.0, 0.0, 1.0), (0.74, 0.04, 1.5), (0.68, -0.7, 0.3), (0.05, -0.9, 0.1)):
        rings.append([m.vert(p + (side * math.cos(6.28319 * k / n) + other * math.sin(6.28319 * k / n)) * r * rr * (1 + 0.07 * math.sin(k * 2.3 + seed)) + d * r * depth,
                             tuple(min(1.0, c * dark) for c in col(0.9, k / n, 0))) for k in range(n)])
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(n):
            m.face([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])


def log(name, seed, length, r):
    """A fallen trunk half sunk in the bog, hollow at one end, under moss and shelf fungus."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    bark, moss, shelf = Mesh(), Mesh(), Mesh()
    d = Vector((1, 0, 0))
    a, b = Vector((-length / 2, 0, r * 0.62)), Vector((length / 2, 0, r * 0.35))
    pts = [a.lerp(b, i / 6) + Vector((0, math.sin(i * 0.9 + seed) * r * 0.14, 0)) for i in range(7)]
    col = wood(DEAD_BARK, seed, 0.0)
    radii = [r * (1.0 - 0.05 * i) for i in range(7)]
    tube(bark, pts, radii, 12, col, wobble=0.1, seed=seed, cap_top=False, sheet=1.2)
    hollow_end(bark, pts[0], radii[0], -d, col, seed)
    splinters(bark, pts[-1], radii[-1], d, rnd, col, 9, 1.5)
    for k in range(3):
        i = rnd.randrange(1, 6)
        out = Vector((rnd.uniform(-0.3, 0.6), rnd.choice((-1, 1)) * rnd.uniform(0.4, 1), rnd.uniform(0.3, 1))).normalized()
        en = pts[i] + out * r * rnd.uniform(1.8, 3.0)
        tube(bark, [pts[i], pts[i].lerp(en, 0.6), en], [r * 0.26, r * 0.18, r * 0.08], 6, wood(DEAD_BARK, seed + k), seed=seed + k, sheet=0.6)
    moss_cap(moss, pts[2], d, length * 0.42, r * 0.97, rnd)
    moss_cap(moss, pts[5], d, length * 0.2, r * 0.8, rnd)
    for k in range(6):
        x = rnd.uniform(-0.4, 0.35) * length
        s = -1 if k % 2 else 1
        w = r * rnd.uniform(0.2, 0.36)
        c = Vector((x, s * r * 0.86, r * rnd.uniform(0.65, 1.05)))
        rim = [shelf.vert(c + Vector((math.cos(t) * w, s * math.sin(t) * w, 0)), (0.82, 0.66, 0.42)) for t in (i * math.pi / 6 for i in range(7))]
        up, down = shelf.vert(c + Z * w * 0.28, (0.5, 0.29, 0.15)), shelf.vert(c - Z * w * 0.3, (0.6, 0.5, 0.36))
        for p, q in zip(rim[:-1], rim[1:]):
            shelf.face([p, q, up] if s > 0 else [q, p, up])
            shelf.face([q, p, down] if s > 0 else [p, q, down])
    bark.to_object(name + "_bark", material("tree_bark_dead"), root, smooth=True)
    moss.to_object(name + "_moss", material("bog_moss", rough=0.95), root, smooth=True)
    shelf.to_object(name + "_fungus", material("tree_cap"), root)
    return root


def stump(name, seed, height, r):
    """A rotted hollow stump on spreading roots, its rim torn."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    bark, moss = Mesh(), Mesh()
    col = wood(DEAD_BARK, seed, 1.0)
    pts = [Vector((0, 0, z * height)) for z in (-0.25, 0.1, 0.35, 0.7, 1.0)]
    tube(bark, pts, [r * 1.75, r * 1.3, r * 1.05, r * 0.96, r * 0.92], 15, col, wobble=0.08, seed=seed, cap_top=False, sheet=1.2,
         flare=lambda a, i: 1.0 + (0.34, 0.24, 0.1, 0.03, 0)[i] * math.cos(5 * a + seed))
    hollow_end(bark, pts[-1], r * 0.92, Z, col, seed)
    splinters(bark, pts[-1] - Z * 0.02, r * 0.9, Z, rnd, col, 11, 0.8)
    for k in range(5):
        out = around(6.28 * k / 5 - seed / 5 + rnd.uniform(-0.2, 0.2))
        L = r * rnd.uniform(2.2, 3.4)
        tube(bark, bezier(out * r * 0.8 + Z * height * 0.22, out * r * 1.6 + Z * height * 0.16, out * L * 0.8 + Z * 0.08, out * L - Z * 0.25, 4),
             [r * 0.36 * (1 - 0.17 * i) for i in range(5)], 6, wood(DEAD_BARK, seed + k, 0.7), seed=seed + k, sheet=0.8, cap_top=False)
    for k in range(5):
        beard(moss, around(rnd.uniform(0, 6.28)) * r * 0.98 + Z * height * rnd.uniform(0.8, 0.98), height * 0.4, rnd, 3, 0.03)
    bark.to_object(name + "_bark", material("tree_bark_dead"), root, smooth=True)
    moss.to_object(name + "_moss", material("tree_moss", rough=0.95), root)
    return root


# ---------------------------------------------------------------- plants

def mound(m, centre, r, h, col, seed, sides=12, rows=4):
    """A low cushion, its edge under the ground."""
    rings = []
    for i in range(rows):
        t = i / rows
        z = -0.12 + (h + 0.12) * math.sin(t * math.pi / 2)
        rr = r * math.cos(t * math.pi / 2) ** 0.7
        ring = []
        for k in range(sides):
            d = around(6.28319 * k / sides)
            j = 1 + 0.2 * noise.noise(Vector((d.x * 1.4, d.y * 1.4 + t, seed)))
            p = centre + d * rr * j + Z * z * j
            ring.append(m.vert(p, col(t, p)))
        rings.append(ring)
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(sides):
            m.face([a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]])
    peak = m.vert(centre + Z * h, col(1.0, centre + Z * h))
    for k in range(sides):
        m.face([rings[-1][k], rings[-1][(k + 1) % sides], peak])


def sphagnum_colour(seed):
    """Peat moss: green cushions going to wine red and straw."""
    def f(t, p):
        n = noise.noise(p * 1.7 + Vector((seed, 0, 0)))
        a, b = (0.25, 0.33, 0.1), ((0.4, 0.15, 0.1) if n > 0.12 else (0.42, 0.4, 0.16))
        k = min(1.0, abs(n - 0.05) * 1.7)
        v = (0.45 + 0.55 * t) * (0.92 + 0.2 * noise.noise(p * 6))
        return tuple((x * (1 - k) + y * k) * v for x, y in zip(a, b))
    return f


def tussock(name, seed, blades, height):
    """Sedge tussock: a peat pillar under a shock of arching blades."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    g, peat = Mesh(), Mesh()
    r, h = height * 0.28, height * 0.34
    mound(peat, Vector(), r, h, lambda t, p: tuple(c * (0.5 + 0.5 * t) for c in (0.3, 0.23, 0.15)), seed, 9, 3)
    for k in range(blades):
        out = around(rnd.uniform(0, 6.28))
        blade(g, out * r * 0.55 * rnd.random() + Z * h * 0.85, out, height * rnd.uniform(0.6, 1.0), 0.032, rnd.uniform(0.35, 1.0),
              hsv(GREEN_HUE - 0.05, 0.65, 0.2), hsv(GREEN_HUE - 0.11, 0.6, 0.62), segs=4, twist=rnd.uniform(-0.5, 0.5))
    for k in range(blades):               # last year's leaves, hanging down over the peat
        out = around(rnd.uniform(0, 6.28))
        top = out * r * 0.5 + Z * h * rnd.uniform(0.8, 1.0)
        side = Vector((-out.y, out.x, 0)) * 0.014
        mid, tip = top + out * r * 0.75 + Z * 0.02, top + out * r * rnd.uniform(1.0, 1.5) - Z * h * rnd.uniform(0.6, 1.0)
        dark, dry = (0.2, 0.18, 0.09), (0.5, 0.44, 0.24)
        a, b, c, d = g.vert(top - side, dark), g.vert(top + side, dark), g.vert(mid + side, dry), g.vert(mid - side, dry)
        g.face([a, b, c, d])
        g.face([d, c, g.vert(tip, dry)])
    peat.to_object(name + "_peat", material("bog_moss"), root, smooth=True)
    g.to_object(name + "_sedge", material("tree_sedge", rough=0.9, two_sided=True), root)
    return root


def cotton(name, seed, stems, height):
    """Bog cotton: thin stems nodding under white tufts."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    g, tufts = Mesh(), Mesh()
    for k in range(stems * 2):
        out = around(rnd.uniform(0, 6.28))
        base = around(rnd.uniform(0, 6.28)) * 0.45 * math.sqrt(rnd.random())
        blade(g, base, out, height * rnd.uniform(0.4, 0.75), 0.022, rnd.uniform(0.1, 0.4), hsv(GREEN_HUE - 0.05, 0.5, 0.2), hsv(GREEN_HUE - 0.1, 0.5, 0.65))
        if k % 2:
            continue
        top = base + Z * height * rnd.uniform(0.75, 1.1) + out * 0.08
        tube(g, [base, top], [0.009, 0.006], 3, lambda h, a, i: hsv(GREEN_HUE - 0.05, 0.45, 0.25 + 0.3 * h), cap_top=False)
        for j in range(12):                     # a tassel of fine threads, blown one way
            d = (around(rnd.uniform(0, 6.28)) * 0.75 + out * 0.45 + Z * rnd.uniform(-0.75, 0.7)).normalized()
            L = rnd.uniform(0.045, 0.085)
            side = d.orthogonal().normalized() * 0.013
            tip = top + d * L - Z * L * 0.25
            white = [tuple(c * v for c in (0.98, 0.96, 0.9)) for v in (0.7, 1.0)]
            tufts.face([tufts.vert(top - side * 0.4, white[0]), tufts.vert(tip - side, white[1]), tufts.vert(tip + side, white[1]), tufts.vert(top + side * 0.4, white[0])])
    g.to_object(name + "_sedge", material("tree_sedge", rough=0.9, two_sided=True), root)
    tufts.to_object(name + "_tufts", material("tree_cotton", rough=1.0, two_sided=True), root, smooth=True)
    return root


def pitchers(name, seed, count, height):
    """Pitcher plants: ribbed trumpets, green going to red veins at the lip, each under a hood."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    m = Mesh()
    n = 10
    for k in range(count):
        out = around(6.28 * k / count + rnd.uniform(-0.3, 0.3))
        side = Vector((-out.y, out.x, 0))
        h = height * rnd.uniform(0.5, 1.0)
        base = out * rnd.uniform(0.03, 0.2) - Z * 0.03
        red = rnd.uniform(0.6, 1.0)

        def col(t, a, dark=1.0):
            vein = 0.75 + 0.25 * math.cos(a * 5)
            q = min(1.0, max(0.0, t * 1.5 - 0.5)) * red
            c = tuple(x * (1 - q) + y * q for x, y in zip((0.42, 0.52, 0.2), (0.62, 0.12, 0.14)))
            return tuple(x * vein * (0.5 + 0.5 * t) * dark for x in c)
        rings = []
        for t, r in ((0, 0.016), (0.25, 0.024), (0.55, 0.042), (0.8, 0.058), (0.95, 0.062), (1.0, 0.078), (0.97, 0.052), (0.6, 0.03)):
            c = base + Z * h * t + out * h * 0.22 * t * t
            inner = len(rings) >= 6
            rings.append([m.vert(c + (out * math.cos(6.28319 * j / n) + side * math.sin(6.28319 * j / n)) * r * h / 0.6,
                                 col(t, 6.28319 * j / n, 0.3 if inner else 1.0)) for j in range(n)])
        for a, b in zip(rings[:-1], rings[1:]):
            for j in range(n):
                m.face([a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]])
        # The hood: a leaf rising from the back of the lip and folding over the mouth.
        lip = base + Z * h + out * h * 0.22
        s = h / 0.6
        rows = []
        for i in range(5):
            t = i / 4
            p = lip - out * 0.07 * s + Z * 0.12 * s * math.sin(t * 2.2) + out * 0.2 * s * t * t
            w = 0.075 * s * math.sin(math.pi * (0.22 + 0.76 * t))
            rows.append([m.vert(p + side * w * x - Z * abs(x) * w * 0.35, col(0.8 + 0.2 * t, x * 1.2)) for x in (-1, 0, 1)])
        for a, b in zip(rows[:-1], rows[1:]):
            for j in (0, 1):
                m.face([a[j], a[j + 1], b[j + 1], b[j]])
    m.to_object(name + "_pitchers", material("tree_pitcher", rough=0.5, two_sided=True), root, smooth=True)
    return root


def cabbage(name, seed, count, length):
    """Bog arum: big upright paddle leaves, cupped along the rib."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    m = Mesh()
    for k in range(count):
        out = around(2.4 * k + rnd.uniform(-0.2, 0.2))
        side = Vector((-out.y, out.x, 0))
        L = length * rnd.uniform(0.65, 1.0)
        lean = 0.25 + 0.75 * k / count
        prev = None
        for i in range(7):
            t = i / 6
            p = out * (0.04 + L * lean * (0.25 * t + 0.6 * t * t)) + Z * L * (t * 1.05 - 0.5 * lean * t * t)
            w = L * 0.2 * (0.12 if t < 0.2 else math.sin(math.pi * min(1.0, (t - 0.13) / 0.87)) ** 0.75 + 0.01)
            v = 0.3 + 0.4 * t
            ring = [m.vert(p + side * w * x + (Z * 0.45 - out * 0.4) * abs(x) * w, hsv(GREEN_HUE - 0.03 - 0.03 * t, 0.68, v * (1.2 if x == 0 else 0.78) * (0.9 + 0.1 * (i % 2)))) for x in (-1, -0.5, 0, 0.5, 1)]
            if prev:
                for j in range(4):
                    m.face([prev[j], prev[j + 1], ring[j + 1], ring[j]])
            prev = ring
    m.to_object(name + "_blades", material("tree_sedge", rough=0.9, two_sided=True), root, smooth=True)
    return root


def hummock(name, seed, size):
    """Peat moss cushions grown together."""
    rnd = random.Random(seed)
    root = new_root(name, None)
    m = Mesh()
    col = sphagnum_colour(seed)
    mound(m, Vector(), size * 0.55, size * 0.3, col, seed, 14, 5)
    for k in range(5):
        r = size * rnd.uniform(0.2, 0.36)
        mound(m, around(6.28 * k / 5 + rnd.uniform(-0.3, 0.3)) * size * rnd.uniform(0.4, 0.62), r, r * rnd.uniform(0.4, 0.6), col, seed + k + 1, 10, 4)
    m.to_object(name + "_sphagnum", material("bog_moss", rough=1.0), root, smooth=True)
    return root


def cattail_bed(name, seed, stems, height, heads):
    root = reeds(name, seed, stems, height, 1.3, heads)
    for ob in root.children:
        if ob.data.materials[0].name.startswith("tree_grass"):
            ob.data.materials[0] = material("tree_sedge", rough=0.9, two_sided=True)
        else:
            ob.data.materials[0] = material("tree_cap")
    return root


# ---------------------------------------------------------------- pools

WATER_Z = 0.1


def pool(name, seed, r, stretch=1.0):
    """A peat pool to lay on near-level ground: a bank of moss and mud that slopes down under the
    ground outside it, and dark water inside, WATER_Z over the origin."""
    root = new_root(name, None)
    bank, water = Mesh(), Mesh()
    n = 40
    col = sphagnum_colour(seed)

    def shore(a):
        d = around(a)
        return r * (1 + 0.3 * noise.noise(Vector((d.x * 1.3, d.y * 1.3, seed))) + 0.08 * noise.noise(Vector((d.x * 4, d.y * 4, seed + 9))))
    rows = ((-0.6, -0.35, 0.0), (-0.12, 0.03, 0.0), (0.1, 0.13, 0.2), (0.4, 0.2, 0.75), (0.85, 0.13, 1.0), (1.5, -0.12, 0.9), (2.1, -0.7, 0.7))
    rings = []
    for off, z, green in rows:
        ring = []
        for k in range(n):
            a = 6.28319 * k / n
            d = around(a)
            bump = 1 + 0.55 * noise.noise(Vector((d.x * 3.1, d.y * 3.1, seed + 3)))
            wide = 1 + 0.75 * noise.noise(Vector((d.x * 2.2, d.y * 2.2, seed + 6))) if off > 0 else 1.0
            p = d * (shore(a) + off * wide)
            p = Vector((p.x * stretch, p.y, z * (bump if z > 0.1 else 1.0)))
            c = col(0.75, p * 1.3)
            mud = tuple(x * (0.7 + 0.3 * noise.noise(p * 2)) for x in (0.16, 0.115, 0.075))
            ring.append(bank.vert(p, tuple(x * green + y * (1 - green) for x, y in zip(c, mud))))
        rings.append(ring)
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(n):
            bank.face([a[(k + 1) % n], a[k], b[k], b[(k + 1) % n]])
    # Water: UV.x runs 0 at the bank to 1 in the middle, for the shader's scum and depth.
    mid = water.vert(Vector((0, 0, WATER_Z)), (1, 1, 1))
    prev = None
    rings = []
    for f, depth in ((0.0, 0.0), (0.3, 0.45), (0.65, 0.85)):
        rings.append([water.vert(Vector((around(6.28319 * k / n).x * (shore(6.28319 * k / n) + 0.12) * (1 - f) * stretch,
                                         around(6.28319 * k / n).y * (shore(6.28319 * k / n) + 0.12) * (1 - f), WATER_Z)), (depth, depth, depth)) for k in range(n)])
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(n):
            water.face([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])
    for k in range(n):
        water.face([rings[-1][k], rings[-1][(k + 1) % n], mid])
    bank.to_object(name + "_bank", material("bog_moss", rough=1.0), root, smooth=True)
    water.to_object(name + "_water", material("bog_water", rough=0.1), root)
    return root


ALL = {
    "cypress_a": lambda n: cypress(n, 3, 12.5, 3.6),
    "cypress_b": lambda n: cypress(n, 11, 10.5, 4.0, 4),
    "cypress_far": far_cypress,
    "willow_a": lambda n: willow(n, 5, 7.5, 3.9),
    "willow_far": far_willow,
    "stilt_tree_a": lambda n: stilt_tree(n, 4, 8.5, 3.0),
    "stilt_tree_b": lambda n: stilt_tree(n, 17, 6.5, 2.7, 7),
    "snag_a": lambda n: snag(n, 6, 7.0, 5),
    "snag_b": lambda n: snag(n, 14, 4.4, 3),
    "cypress_knees_a": lambda n: knees(n, 2, 9, 0.8),
    "cypress_knees_b": lambda n: knees(n, 8, 5, 0.55),
    "bog_log_a": lambda n: log(n, 3, 5.0, 0.42),
    "bog_log_b": lambda n: log(n, 10, 3.2, 0.3),
    "bog_stump": lambda n: stump(n, 7, 1.1, 0.55),
    "bog_cattails": lambda n: cattail_bed(n, 6, 46, 1.45, 7),
    "bog_reeds": lambda n: cattail_bed(n, 3, 60, 1.3, 0),
    "tussock_a": lambda n: tussock(n, 1, 60, 1.1),
    "tussock_b": lambda n: tussock(n, 6, 40, 0.75),
    "bog_cotton": lambda n: cotton(n, 3, 13, 0.65),
    "pitcher_plants": lambda n: pitchers(n, 5, 8, 0.6),
    "bog_arum": lambda n: cabbage(n, 4, 9, 0.95),
    "moss_hummock": lambda n: hummock(n, 9, 1.3),
    "bog_pool_a": lambda n: pool(n, 2, 4.0),
    "bog_pool_b": lambda n: pool(n, 13, 4.6, 1.45),
    "bog_pool_small": lambda n: pool(n, 21, 2.2),
}


def review(roots, path):
    """Contact sheet: one tile a model, lit from the upper left."""
    scene = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in engines), scene.render.engine)
    for m in bpy.data.materials:           # leaf cards need their sheet to be judged
        sheet = {"tree_leaf_acacia_w": "acacia", "tree_leaf_broad_w": "broad", "tree_frond_w": "frond"}.get(m.name)
        if sheet and m.use_nodes:
            nt = m.node_tree
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(os.path.join(ROOT, "assets", "textures", "leaves", sheet + ".png"), check_existing=True)
            bsdf = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
            nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
            m.surface_render_method = "DITHERED"
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    next(x for x in world.node_tree.nodes if x.type == "BACKGROUND").inputs[0].default_value = (0.55, 0.62, 0.7, 1)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.5, (0.8, 0.2, -0.7)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    for ob in (sun, cam):
        scene.collection.objects.link(ob)
    scene.camera = cam
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 420
    for root in roots:
        for other in roots:
            for c in other.children_recursive:
                c.hide_render = other is not root
        pts = [c.matrix_world @ Vector(b) for c in root.children_recursive for b in c.bound_box]
        lo, hi = (Vector([f(p[i] for p in pts) for i in range(3)]) for f in (min, max))
        mid, size = (lo + hi) / 2, (hi - lo).length
        cam.location = mid + Vector((0.6, -1, 0.35 if size > 4 else 0.7)).normalized() * size * 1.45
        cam.rotation_euler = (mid - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(path, root.name + ".png")
        bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = next((a.split("=", 1)[1] for a in args if a.startswith("review=")), "")
    names = [a for a in args if "=" not in a] or list(ALL)
    roots = []
    for name in names:
        ob = ALL[name](name)
        roots.append(ob)
        bpy.context.view_layer.update()
        export_glb(ob, os.path.join(OUT_DIR, name + ".glb"))
        pts = [c.matrix_world @ Vector(b) for c in ob.children_recursive for b in c.bound_box]
        print("BOG", name, sum(len(p.vertices) - 2 for c in ob.children for p in c.data.polygons),
              [round(max(p[i] for p in pts) - min(p[i] for p in pts), 2) for i in range(3)])
    if folder:
        review(roots, folder)


main()
