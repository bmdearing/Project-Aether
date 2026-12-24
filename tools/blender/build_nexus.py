"""The Memory Nexus (the Hub): the engine's armature, colonnade, archive, stalls, crafting stations, crystals. Original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_nexus.py -- [name ...]
Writes assets/models/doodads/memory/nx_*.glb. The front faces -Y, z 0 is the floor. levels/hub/MemoryNexus.gd places
them. Everything wears the Nexus's own materials (pale and dark marble, gold, blued steel, memory glass): the Build
below swaps the building kit's materials for those, so parts borrowed from other kits match.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from town_kit import *  # noqa: E402,F403
import build_dungeon as dg  # noqa: E402
import build_props as props  # noqa: E402
from prop_kit import *  # noqa: E402,F403

MARBLE, DARK, GOLD, STEEL_, WOOD, CLOTH, MEM = "nxmarble", "nxdark", "nxgold", "nxsteel", "nxwood", "nxcloth", "memory"
SWAP = {"cutstone": MARBLE, "stone": MARBLE, "brick": DARK, "stucco": CLOTH, "timber": WOOD, "plank": WOOD, "panel": WOOD, "bark": WOOD, "logend": WOOD,
        "hide": CLOTH, "linen": CLOTH, "sack": CLOTH, "glass": MEM, "aether": MEM, "rust": STEEL_, "rustplate": STEEL_, "plate": STEEL_}
INDIGO, PLUM_, CREAM_, TEAL_ = (0.16, 0.15, 0.42), (0.34, 0.13, 0.36), (0.80, 0.72, 0.56), (0.08, 0.30, 0.38)
BLUE, VIOLET, SEA, AMBER = (1.0, 1.0, 1.0), (1.0, 0.45, 1.0), (0.5, 1.0, 0.75), (1.0, 0.62, 0.22)
HUES = (BLUE, BLUE, BLUE, VIOLET, VIOLET, SEA, AMBER)


class Build(Build):  # noqa: F405
    def face(self, mat, pts, tint=WHITE, *a, **k):
        first = tint[0] if isinstance(tint, list) else tint
        if mat == "metal":
            mat = GOLD if first[0] > first[2] * 1.45 else STEEL_
            top = max(first)
            fix = (lambda c: grey(min(1.0, 0.85 * max(c) / 0.9 + 0.12))) if mat == GOLD else (lambda c: grey(min(1.0, 0.45 + max(c))))
            tint = [fix(c) for c in tint] if isinstance(tint, list) else fix(tint)
            del top
        elif mat in SWAP:
            mat = SWAP[mat]
            if mat not in (CLOTH, MEM):
                fix = lambda c: grey(min(1.0, max(c)))  # noqa: E731
                tint = [fix(c) for c in tint] if isinstance(tint, list) else fix(tint)
        super().face(mat, pts, tint, *a, **k)


def put(b, other, x=0.0, y=0.0, z=0.0, turn=0.0, size=1.0):
    """Adds another builder's finished Build at a spot."""
    with b.at(x, y, z, turn), frame(b, Matrix.Scale(size, 4)):
        for mat, faces in other.parts.items():
            for pts, uv, cols, smooth in faces:
                b.face(mat, pts, list(cols), smooth=smooth, uv=uv)


# ---------------------------------------------------------------- parts

def polar(r, a):
    """Spot on an arc: angle from the back (+Y), degrees, clockwise; turn a piece by -a to face the middle."""
    return r * math.sin(math.radians(a)), r * math.cos(math.radians(a))


def fluted(b, x, y, z0, z1, r0, r1, n=10, mat=MARBLE, cap=True):
    """Column shaft with sharp flutes."""
    rows = []
    for z, r in ((z0, r0), (z0 + (z1 - z0) * 0.35, r0 * 0.99), (z1, r1)):
        rows.append([Vector((x + math.cos(math.tau * i / (2 * n)) * r * (1 if i % 2 else 0.88), y + math.sin(math.tau * i / (2 * n)) * r * (1 if i % 2 else 0.88), z)) for i in range(2 * n)])
    for p, q in zip(rows, rows[1:]):
        for i in range(2 * n):
            j = (i + 1) % (2 * n)
            b.face(mat, [p[i], p[j], q[j], q[i]])
    if cap:
        b.face(mat, rows[-1])


def column(b, x, y, h, r=0.32, z=0.0):
    b.box(DARK, (x - r * 1.5, y - r * 1.5, z - 0.3), (x + r * 1.5, y + r * 1.5, z + 0.24), skip="z")
    b.cyl(GOLD, x, y, z + 0.24, z + 0.34, r * 1.3, r * 1.2, 14)
    b.cyl(MARBLE, x, y, z + 0.34, z + 0.5, r * 1.22, r * 1.02, 14)
    fluted(b, x, y, z + 0.5, z + h - 0.62, r, r * 0.84, cap=False)
    b.tube(GOLD, [(x, y, z + h - 0.62), (x, y, z + h - 0.54), (x, y, z + h - 0.46)], [r * 0.9, r * 1.06, r * 0.9], 14)
    b.tube(MARBLE, [(x, y, z + h - 0.46), (x, y, z + h - 0.3), (x, y, z + h - 0.16)], [r * 0.86, r * 0.98, r * 1.4], 14)
    for i in range(8):                          # leaves of the capital
        a = math.tau * i / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-d.y, d.x, 0)) * r * 0.26
        c = Vector((x, y, 0))
        p0, p1, p2 = c + d * r * 0.95 + UP * (z + h - 0.48), c + d * r * 1.18 + UP * (z + h - 0.28), c + d * r * 1.5 + UP * (z + h - 0.2)
        b.face(GOLD, [p0 - s, p0 + s, p1 + s, p1 - s])
        b.face(GOLD, [p1 - s, p1 + s, p2])
    b.box(MARBLE, (x - r * 1.45, y - r * 1.45, z + h - 0.16), (x + r * 1.45, y + r * 1.45, z + h))


def arc(b, mat, r0, r1, z0, z1, a0, a1, n, tint=WHITE, ends=True):
    """Curved bar between two radii and heights; angles as in polar()."""
    def p(r, a, z):
        return Vector((*polar(r, a), z))
    for i in range(n):
        a, c = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
        b.face(mat, [p(r0, c, z0), p(r0, a, z0), p(r0, a, z1), p(r0, c, z1)][::-1], tint)
        b.face(mat, [p(r1, a, z0), p(r1, c, z0), p(r1, c, z1), p(r1, a, z1)][::-1], tint)
        b.face(mat, [p(r0, a, z1), p(r1, a, z1), p(r1, c, z1), p(r0, c, z1)][::-1], tint)
        b.face(mat, [p(r0, c, z0), p(r1, c, z0), p(r1, a, z0), p(r0, a, z0)][::-1], tint)
    if ends:
        b.face(mat, [p(r0, a0, z0), p(r1, a0, z0), p(r1, a0, z1), p(r0, a0, z1)][::-1], tint)
        b.face(mat, [p(r1, a1, z0), p(r0, a1, z0), p(r0, a1, z1), p(r1, a1, z1)][::-1], tint)


def shard(b, p, d, r, length, tint=BLUE, mat=MEM):
    """One crystal: an uneven prism with a skewed point, flat facets."""
    p, d = Vector(p), Vector(d).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    n = b.rnd.choice((5, 6, 6, 7))
    turn = b.rnd.uniform(0, 6)
    low, mid = [], []
    for i in range(n):
        a = turn + math.tau * (i + b.rnd.uniform(-0.22, 0.22)) / n
        q = u * math.cos(a) + v * math.sin(a)
        k = b.rnd.uniform(0.85, 1.12)
        low.append(p - d * length * 0.12 + q * r * 0.72 * k)
        mid.append(p + d * length * b.rnd.uniform(0.6, 0.78) + q * r * k)
    tip = p + d * length + u * r * b.rnd.uniform(-0.3, 0.3) + v * r * b.rnd.uniform(-0.3, 0.3)
    for i in range(n):
        j = (i + 1) % n
        k = b.rnd.uniform(0.72, 1.0)
        t = mul(tint, k)
        b.face(mat, [low[i], low[j], mid[j]], t)
        b.face(mat, [low[i], mid[j], mid[i]], t)
        b.face(mat, [mid[i], mid[j], tip], mul(tint, min(1.0, k + 0.12)))


def cluster(b, x, y, z, n, h, r, lean=0.55, tint=BLUE):
    """A tall shard with smaller ones crowding its foot."""
    shard(b, (x, y, z), (b.rnd.uniform(-0.12, 0.12), b.rnd.uniform(-0.12, 0.12), 1), r, h, tint)
    for i in range(n):
        a = math.tau * (i + b.rnd.uniform(-0.3, 0.3)) / n
        k = b.rnd.uniform(0.35, 0.78)
        s = b.rnd.uniform(0.5, 1.15)
        shard(b, (x + math.cos(a) * r * s, y + math.sin(a) * r * s, z), (math.cos(a) * lean * s, math.sin(a) * lean * s, 1), r * b.rnd.uniform(0.35, 0.62), h * k, tint)


def jar(b, x, y, z, h=0.3, r=0.085, tint=None):
    """A memory in a jar: gold foot and lid."""
    b.cyl(GOLD, x, y, z, z + 0.03, r * 1.12, sides=7)
    b.cyl(MEM, x, y, z + 0.03, z + h - 0.05, r, r * 0.92, 7, tint or b.rnd.choice(HUES), cap=False)
    b.tube(GOLD, [(x, y, z + h - 0.05), (x, y, z + h - 0.01), (x, y, z + h + 0.03)], [r * 1.08, r * 0.8, r * 0.25], 7)


def plinth(b, w, d, h, mat=DARK, z=0.0):
    """Counter block: dark marble between gold mouldings, pale top."""
    x, y = w / 2, d / 2
    b.box(MARBLE, (-x - 0.06, -y - 0.06, z), (x + 0.06, y + 0.06, z + 0.12), skip="z")
    b.box(GOLD, (-x - 0.03, -y - 0.03, z + 0.12), (x + 0.03, y + 0.03, z + 0.16), skip="zZ")
    b.box(mat, (-x, -y, z + 0.12), (x, y, z + h - 0.1), skip="zZ")
    b.box(GOLD, (-x - 0.03, -y - 0.03, z + h - 0.14), (x + 0.03, y + 0.03, z + h - 0.09), skip="zZ")
    b.box(MARBLE, (-x - 0.08, -y - 0.08, z + h - 0.09), (x + 0.08, y + 0.08, z + h))


def inlay(b, w, y, z0, z1, n):
    """Gold sunburst panels on a front at y."""
    for i in range(n):
        x0, x1 = -w / 2 + w * i / n + 0.06, -w / 2 + w * (i + 1) / n - 0.06
        m = (x0 + x1) / 2
        for lo, hi in (((x0, z0), (x1, z0 + 0.03)), ((x0, z1 - 0.03), (x1, z1)), ((x0, z0), (x0 + 0.03, z1)), ((x1 - 0.03, z0), (x1, z1))):
            b.box(GOLD, (lo[0], y - 0.015, lo[1]), (hi[0], y, hi[1]), skip="Y")
        for k in range(5):
            a = math.radians(30 + 30 * k)
            ln = min((x1 - x0) * 0.46, z1 - z0 - 0.08)
            b.beam(GOLD, (m, y - 0.006, z0 + 0.04), (m + math.cos(a) * ln * 0.92, y - 0.006, z0 + 0.04 + math.sin(a) * ln * 0.92), 0.014, 0.012)
        b.cyl(MEM, m, y, z0 + 0.03, z0 + 0.1, 0.05, sides=8)


def hoop_y(b, mat, x, y, z, r, t, sides=20, tint=WHITE):
    b.ring(mat, (x, y, z), (0, 1, 0), r, t, sides, tint)


# ---------------------------------------------------------------- the engine's armature

RING, RING_Z = 6.2, 7.0             # radius, height of its middle over the dais top
GAP = (48, 118)                      # the broken stretch, degrees from +X


def rim(b, a0, a1, step=7.5):
    """A stretch of the great ring: two gold-edged steel rims, memory glass between, coils round it."""
    n = max(1, round((a1 - a0) / step))

    def p(r, a, y):
        t = math.radians(a)
        return Vector((r * math.cos(t), y, r * math.sin(t)))
    for i in range(n):
        a, c = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
        for y in (-0.42, 0.42):
            for mat, r0, r1, w in ((STEEL_, RING - 0.34, RING + 0.34, 0.11), (GOLD, RING - 0.42, RING - 0.34, 0.16), (GOLD, RING + 0.34, RING + 0.42, 0.16)):
                q0, q1 = y - w, y + w
                b.face(mat, [p(r0, a, q0), p(r1, a, q0), p(r1, c, q0), p(r0, c, q0)])
                b.face(mat, [p(r0, c, q1), p(r1, c, q1), p(r1, a, q1), p(r0, a, q1)])
                b.face(mat, [p(r1, a, q0), p(r1, a, q1), p(r1, c, q1), p(r1, c, q0)])
                b.face(mat, [p(r0, c, q0), p(r0, c, q1), p(r0, a, q1), p(r0, a, q0)])
        if i % 2 == 0:
            m = (a + c) / 2
            b.beam(GOLD, p(RING, m, -0.5), p(RING, m, 0.5), 0.12, 0.5)
    b.tube(MEM, [p(RING, a0 + (a1 - a0) * i / n, 0) for i in range(n + 1)], 0.2, 8, BLUE)
    for end, way in ((a0, -1), (a1, 1)):       # torn ends: struts and shards
        for y, r in ((-0.42, RING), (0.42, RING + 0.15), (0.42, RING - 0.2)):
            b.beam(STEEL_, p(r, end, y), p(r + b.rnd.uniform(-0.15, 0.15), end + way * b.rnd.uniform(3, 8), y + b.rnd.uniform(-0.1, 0.1)), 0.09, 0.09)
        t = math.radians(end + way * 90)
        shard(b, p(RING, end, 0), (math.cos(t), 0.1, math.sin(t)), 0.24, 1.0)


def nx_engine():
    """The Reality Engine's armature: a broken ring twelve metres across, coils and turbines at its feet."""
    b = Build("nx_engine", 701)
    with b.at(0, 0, RING_Z):
        rim(b, GAP[1] - 360, GAP[0])
        for a in (-200, -160, -20, 20):        # coil housings
            t = math.radians(a)
            with b.at(RING * math.cos(t), 0, RING * math.sin(t)), frame(b, Matrix.Rotation(-t + math.pi / 2, 4, "Y")):
                for k in range(5):
                    b.ring(GOLD if k % 2 == 0 else STEEL_, ((k - 2) * 0.2, 0, 0), (1, 0, 0), 0.82 if k % 2 == 0 else 0.7, 0.17, 14)
    for s in (-1, 1):
        # Marble buttresses carry the ring.
        foot = [(s * 5.0, -0.3), (s * 2.7, -0.3), (s * 2.5, 0.75), (s * 3.05, 1.7), (s * 4.0, 2.25), (s * 4.75, 2.1)]
        pts = foot if s < 0 else foot[::-1]
        b.face(MARBLE, [(x, -0.75, z) for x, z in pts])
        b.face(MARBLE, [(x, 0.75, z) for x, z in pts[::-1]])
        for (x0, z0), (x1, z1) in zip(pts, pts[1:] + pts[:1]):
            b.face(MARBLE, [(x0, -0.75, z0), (x0, 0.75, z0), (x1, 0.75, z1), (x1, -0.75, z1)])
        for y in (-0.78, 0.78):
            b.beam(GOLD, (s * 2.55, y, 0.75), (s * 4.0, y, 2.22), 0.08, 0.12)
            b.beam(GOLD, (s * 2.7, y, 0.1), (s * 5.0, y, 0.1), 0.08, 0.14)
        # Turbine: a gold-banded drum on its side with a glowing eye.
        tx = s * 3.8
        b.tube(STEEL_, [(tx, -2.5, 1.0), (tx, -2.35, 1.0), (tx, -0.7, 1.0)], [0.62, 0.78, 0.78], 18)
        for y in (-2.3, -1.6, -0.95):
            b.ring(GOLD, (tx, y, 1.0), (0, 1, 0), 0.86, 0.12, 18)
        b.tube(MEM, [(tx, -2.5, 1.0), (tx, -2.58, 1.0)], [0.46, 0.36], 14)
        for k in range(8):
            a = math.tau * k / 8
            b.beam(GOLD, (tx + math.cos(a) * 0.12, -2.6, 1 + math.sin(a) * 0.12), (tx + math.cos(a) * 0.6, -2.53, 1 + math.sin(a) * 0.6), 0.05, 0.05)
        b.box(DARK, (tx - 0.75, -2.3, -0.3), (tx + 0.75, -0.75, 0.4), skip="z")
        b.box(GOLD, (tx - 0.78, -2.33, 0.36), (tx + 0.78, -0.72, 0.44))
        # Feed pipes sweep up onto the ring and in toward the engine.
        b.tube(GOLD, [(tx, -1.2, 1.7), (tx + s * 0.3, -1.1, 2.6), (tx + s * 1.0, -0.8, 3.4), (tx + s * 1.55, -0.45, 4.0)], 0.13, 9)
        b.tube(STEEL_, [(tx - s * 0.7, -1.9, 0.9), (tx - s * 1.5, -2.4, 0.5), (tx - s * 2.1, -3.2, 0.12), (tx - s * 2.6, -4.6, 0.1)], 0.11, 8)
        b.tube(MEM, [(tx - s * 2.12, -3.25, 0.12), (tx - s * 2.36, -3.9, 0.11)], 0.15, 8)
        # Console facing the player.
        with b.at(s * 5.35, -2.3, 0, s * 38):
            b.box(DARK, (-0.45, -0.25, -0.9), (0.45, 0.3, 0.85), skip="z")
            q = [(-0.5, -0.35, 0.85), (0.5, -0.35, 0.85), (0.5, 0.3, 1.2), (-0.5, 0.3, 1.2)]
            b.face(STEEL_, q)
            b.face(STEEL_, [(-0.5, 0.3, 0.85), (0.5, 0.3, 0.85), (0.5, 0.3, 1.2), (-0.5, 0.3, 1.2)][::-1])
            for x in (-0.5, 0.5):
                e = [(x, -0.35, 0.85), (x, 0.3, 0.85), (x, 0.3, 1.2)]
                b.face(STEEL_, e if x > 0 else e[::-1])
            for x in (-0.25, 0.25):
                b.tube(GOLD, [(x, -0.04, 1.01), (x, -0.07, 1.06)], 0.17, 12)
                b.tube(MEM, [(x, -0.07, 1.06), (x, -0.075, 1.07)], 0.13, 12)
            for x in (-0.36, 0.0, 0.36):
                b.beam(GOLD, (x, -0.24, 0.92), (x, -0.32, 1.12), 0.025, 0.025)
        b.light("memory", s * 3.8, -3.2, 1.3, 6)
    b.box(DARK, (-2.7, -0.6, -0.3), (2.7, 0.6, 0.3), skip="z")
    b.box(GOLD, (-2.7, -0.63, 0.24), (2.7, 0.63, 0.34))
    return b


def nx_fragment():
    """A piece torn out of the ring, middle at the origin."""
    b = Build("nx_fragment", 702)
    with b.at(0, 0, -RING):
        rim(b, 80, 100)
    return b


def nx_core():
    """The memory hung in the ring: a great double-ended crystal in a gold girdle."""
    b = Build("nx_core", 703)
    for s in (1, -1):
        shard(b, (0, 0, 0), (0.03, 0.02, s), 0.78, 2.5 if s > 0 else 2.2)
        for i in range(7):
            a = math.tau * (i + 0.5 * (s > 0)) / 7
            shard(b, (math.cos(a) * 0.45, math.sin(a) * 0.45, 0), (math.cos(a) * 0.55, math.sin(a) * 0.55, s), 0.36, b.rnd.uniform(1.0, 1.7), b.rnd.choice((BLUE, BLUE, (0.8, 0.75, 1.0))))
    b.ring(GOLD, (0, 0, 0), (0, 0, 1), 1.2, 0.16, 24)
    for i in range(8):
        a = math.tau * i / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        b.tube(GOLD, [d * 1.12 + UP * 0.1, d * 1.25 + UP * 0.55, d * 0.85 + UP * 0.95], [0.06, 0.05, 0.01], 5)
        b.tube(GOLD, [d * 1.12 - UP * 0.1, d * 1.25 - UP * 0.55, d * 0.85 - UP * 0.95], [0.06, 0.05, 0.01], 5)
    return b


def nx_gimbal():
    """A graduated gold ring, 1 m to its outer edge, turning round the core."""
    b = Build("nx_gimbal", 704)
    b.ring(GOLD, (0, 0, 0), (0, 0, 1), 1.0, 0.035, 48)
    b.ring(STEEL_, (0, 0, 0), (0, 0, 1), 0.94, 0.02, 48)
    for i in range(48):
        a = math.tau * i / 48
        d = Vector((math.cos(a), math.sin(a), 0))
        b.beam(GOLD, d * (0.86 if i % 4 == 0 else 0.92), d * 0.97, 0.012, 0.012)
    for i in range(4):
        a = math.tau * i / 4
        shard(b, (math.cos(a), math.sin(a), -0.05), (0, 0, 1), 0.05, 0.16)
    return b


# ---------------------------------------------------------------- lamps, gates, clock

def nx_focus():
    """The floor lens the core shines down on, where the feed pipes end: low enough to walk over."""
    b = Build("nx_focus", 705)
    b.cyl(DARK, 0, 0, -0.1, 0.06, 1.42, 1.34, 32)
    b.ring(GOLD, (0, 0, 0.06), (0, 0, 1), 1.24, 0.08, 32)
    b.ring(GOLD, (0, 0, 0.08), (0, 0, 1), 0.62, 0.035, 24)
    b.tube(MEM, [(0, 0, 0.02), (0, 0, 0.07), (0, 0, 0.1)], [1.16, 1.1, 0.4], 32)
    for i in range(16):
        a = math.tau * (i + 0.5) / 16
        d = Vector((math.cos(a), math.sin(a), 0))
        b.beam(GOLD, d * (0.66 if i % 2 else 0.86) + UP * 0.085, d * 1.2 + UP * 0.085, 0.03, 0.03)
    for s in (-1, 1):                          # collars where the pipes plug in
        b.tube(GOLD, [(s * 1.2, 0.42, 0.1), (s * 1.2, 0.12, 0.1)], 0.17, 12)
    return b


def nx_socket():
    """What the lens shows with the Escapement gone: a dark seat, its prongs sprung, the glass cracked round it."""
    b = Build("nx_socket", 706)
    b.cyl(DARK, 0, 0, 0.09, 0.125, 0.6, 0.57, 28)
    b.cyl(STEEL_, 0, 0, 0.12, 0.135, 0.46, 0.44, 24)
    b.cyl(DARK, 0, 0, 0.13, 0.14, 0.37, 0.37, 24)
    b.ring(GOLD, (0, 0, 0.145), (0, 0, 1), 0.12, 0.03, 14)
    for i in range(6):                         # prongs that held it, two of them broken off
        a = math.tau * i / 6 + 0.2
        d = Vector((math.cos(a), math.sin(a), 0))
        top = 0.05 if i in (1, 4) else 0.17
        b.beam(GOLD, d * 0.53 + UP * 0.1, d * (0.55 + top * 0.5) + UP * (0.12 + top), 0.05, 0.035)
    return b


def nx_escapement():
    """The Reality Engine's missing part: an escape wheel, a splinter of memory for its hub. Lies flat, middle at the origin."""
    b = Build("nx_escapement", 707)
    b.ring(GOLD, (0, 0, 0), (0, 0, 1), 0.4, 0.06, 40)
    b.ring(STEEL_, (0, 0, 0), (0, 0, 1), 0.345, 0.025, 40)
    for i in range(20):                        # hooked teeth, all leaning one way
        a = math.tau * i / 20
        p = lambda r, t, z: (r * math.cos(a + t), r * math.sin(a + t), z)  # noqa: E731
        out = [p(0.385, -0.1, 0), p(0.385, 0.1, 0), p(0.5, 0.2, 0), p(0.51, 0.16, 0)]
        up = [(x, y, 0.022) for x, y, _ in out]
        down = [(x, y, -0.022) for x, y, _ in out]
        b.face(GOLD, up)
        b.face(GOLD, down[::-1])
        for k in range(4):
            j = (k + 1) % 4
            b.face(GOLD, [down[k], down[j], up[j], up[k]])
    for i in range(5):                         # curved spokes
        a = math.tau * i / 5
        b.tube(GOLD, [(r * math.cos(a + t), r * math.sin(a + t), 0) for r, t in ((0.1, 0.0), (0.2, 0.22), (0.3, 0.32), (0.38, 0.34))], [0.026, 0.02, 0.018, 0.022], 6)
    b.ring(GOLD, (0, 0, 0), (0, 0, 1), 0.13, 0.07, 18)
    for s in (1, -1):
        shard(b, (0, 0, 0), (0, 0, s), 0.095, 0.17 if s > 0 else 0.1)
    # The pallet: a steel anchor over the rim, two memory stones for its claws.
    b.tube(STEEL_, [(-0.3, 0.3, 0.05), (-0.2, 0.4, 0.075), (0, 0.44, 0.085), (0.2, 0.4, 0.075), (0.3, 0.3, 0.05)], [0.018, 0.026, 0.034, 0.026, 0.018], 6)
    b.tube(GOLD, [(0, 0.44, 0.02), (0, 0.44, 0.13)], [0.045, 0.035], 10)
    for s in (-1, 1):
        b.beam(MEM, (s * 0.31, 0.31, 0.055), (s * 0.28, 0.25, 0.04), 0.045, 0.05)
    return b


def nx_lamp():
    """Street lamp of the Nexus: a globe of memory glass in a gold claw, 3.4 m."""
    b = Build("nx_lamp", 705)
    b.box(DARK, (-0.34, -0.34, -0.2), (0.34, 0.34, 0.16), skip="z")
    b.box(MARBLE, (-0.27, -0.27, 0.16), (0.27, 0.27, 0.62))
    b.box(GOLD, (-0.3, -0.3, 0.6), (0.3, 0.3, 0.67))
    fluted(b, 0, 0, 0.67, 2.3, 0.12, 0.085, 6, STEEL_)
    for z, r in ((0.7, 0.17), (1.45, 0.14), (2.3, 0.16)):
        b.tube(GOLD, [(0, 0, z - 0.05), (0, 0, z), (0, 0, z + 0.05)], [r * 0.7, r, r * 0.7], 10)
    b.tube(MEM, [(0, 0, 2.52), (0, 0, 2.62), (0, 0, 2.8), (0, 0, 2.98), (0, 0, 3.08)], [0.12, 0.23, 0.29, 0.22, 0.1], 12)
    for i in range(5):
        a = math.tau * i / 5
        d = Vector((math.cos(a), math.sin(a), 0))
        b.tube(GOLD, [d * 0.06 + UP * 2.3, d * 0.27 + UP * 2.5, d * 0.335 + UP * 2.8, d * 0.25 + UP * 3.04, d * 0.05 + UP * 3.16], [0.028, 0.026, 0.022, 0.02, 0.02], 5)
    b.tube(GOLD, [(0, 0, 3.1), (0, 0, 3.2), (0, 0, 3.5)], [0.12, 0.07, 0.005], 8)
    b.light("memory", 0, 0, 2.8, 8)
    return b


def nx_gate():
    """Archway over a bridge: two marble piers, a gold fan of ribs, a dark name board (the game writes on it)."""
    b = Build("nx_gate", 706)
    for s in (-1, 1):
        x = s * 2.5
        b.box(DARK, (x - 0.42, -0.42, -0.3), (x + 0.42, 0.42, 0.3), skip="z")
        b.box(GOLD, (x - 0.38, -0.38, 0.3), (x + 0.38, 0.38, 0.38))
        b.box(MARBLE, (x - 0.3, -0.3, 0.38), (x + 0.3, 0.3, 3.0))
        for f in (-1, 1):
            b.box(GOLD, (x - 0.05, f * 0.3 - (0.03 if f < 0 else 0), 0.6), (x + 0.05, f * 0.3 + (0.03 if f > 0 else 0), 2.7))
            b.box(MEM, (x - 0.09, f * 0.3 - (0.05 if f < 0 else 0), 1.5), (x + 0.09, f * 0.3 + (0.05 if f > 0 else 0), 2.0))
        b.box(GOLD, (x - 0.38, -0.38, 3.0), (x + 0.38, 0.38, 3.12))
        b.tube(GOLD, [(x, 0, 3.12), (x, 0, 3.3)], [0.2, 0.1], 8)
        shard(b, (x, 0, 3.3), (0, 0, 1), 0.13, 0.75)
    pts = [(-2.25 + 4.5 * i / 14, 3.1 + 1.0 * math.sin(math.pi * i / 14)) for i in range(15)]
    for y in (-0.16, 0.16):
        for (xa, za), (xb, zb) in zip(pts, pts[1:]):
            b.beam(GOLD, (xa, y, za), (xb, y, zb), 0.08, 0.13)
            b.beam(STEEL_, (xa, y, za - 0.32), (xb, y, zb - 0.32), 0.05, 0.07)
        for xa, za in pts[1:-1]:
            b.beam(GOLD, (xa, y, za), (xa, y, za - 0.32), 0.035, 0.035)
    for k in range(7):                          # sunburst over the board
        a = math.radians(30 + 20 * k)
        b.beam(GOLD, (0, 0, 3.55), (math.cos(a) * 1.5, 0, 3.55 + math.sin(a) * 1.12), 0.035, 0.05)
    b.box(GOLD, (-1.34, -0.1, 3.0), (1.34, 0.1, 3.56))
    b.box(DARK, (-1.27, -0.12, 3.06), (1.27, 0.12, 3.5))
    return b


def nx_portal():
    """Frame a portal opens in: 3 m clear between two coiled pylons."""
    b = Build("nx_portal", 707)
    for s in (-1, 1):
        x = s * 1.75
        b.box(DARK, (x - 0.36, -0.42, -0.3), (x + 0.36, 0.42, 0.42), skip="z")
        b.box(GOLD, (x - 0.39, -0.45, 0.38), (x + 0.39, 0.45, 0.47))
        b.tube(MARBLE, [(x, 0, 0.47), (x, 0, 2.5)], [0.25, 0.2], 10)
        for k in range(5):
            b.tube(GOLD if k % 2 == 0 else STEEL_, [(x, 0, 0.75 + k * 0.36), (x, 0, 0.9 + k * 0.36)], 0.34 - k * 0.012, 12)
        b.tube(MEM, [(x, 0, 2.5), (x, 0, 2.7), (x, 0, 2.85)], [0.16, 0.24, 0.14], 10)
        # Horns lean in over the portal and nearly touch.
        b.tube(GOLD, [(x, 0, 2.85), (x * 1.02, 0, 3.1), (x * 0.8, 0, 3.5), (x * 0.42, 0, 3.72), (x * 0.12, 0, 3.74)], [0.13, 0.15, 0.12, 0.08, 0.015], 8)
        for k in range(3):
            shard(b, (x + s * 0.3, (k - 1) * 0.28, 0.0), (s * 0.5, (k - 1) * 0.3, 1), 0.1, 0.8 + 0.25 * (k == 1))
    shard(b, (0, 0, 3.55), (0, 0, 1), 0.12, 0.55)
    # A step of dark marble with a gold edge, low enough to walk over.
    arc(b, DARK, 0.0, 1.5, -0.1, 0.02, 0, 360, 24, ends=False)
    arc(b, GOLD, 1.42, 1.52, -0.1, 0.03, 0, 360, 24, ends=False)
    return b


def nx_clock():
    """Station clock that keeps the Nexus's time: 7 m, four marble legs, a face on each side (hands are added in game)."""
    b = Build("nx_clock", 708)
    b.box(DARK, (-1.25, -1.25, -0.3), (1.25, 1.25, 0.25), skip="z")
    b.box(GOLD, (-1.2, -1.2, 0.25), (1.2, 1.2, 0.33))
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.beam(MARBLE, (sx * 0.95, sy * 0.95, 0.3), (sx * 0.62, sy * 0.62, 3.9), 0.32, 0.32)
            b.beam(GOLD, (sx * 1.0, sy * 1.0, 0.33), (sx * 0.96, sy * 0.96, 0.7), 0.42, 0.42)
    for z, w in ((1.5, 0.84), (2.9, 0.71)):
        for s in (-1, 1):
            b.beam(GOLD, (-w, s * w, z), (w, s * w, z), 0.08, 0.12)
            b.beam(GOLD, (s * w, -w, z), (s * w, w, z), 0.08, 0.12)
    # The works hang between the legs: weights of memory glass on chains.
    for x, y, z in ((-0.25, 0.1, 1.1), (0.2, -0.12, 1.9), (0.05, 0.25, 0.75)):
        b.tube(STEEL_, [(x, y, z + 0.6), (x, y, 4.0)], 0.015, 4)
        jar(b, x, y, z, 0.6, 0.13, BLUE)
    b.box(MARBLE, (-0.85, -0.85, 3.9), (0.85, 0.85, 4.15))
    b.box(DARK, (-0.95, -0.7, 4.15), (0.95, 0.7, 6.2))
    b.box(GOLD, (-1.03, -0.78, 4.12), (1.03, 0.78, 4.24))
    b.box(GOLD, (-1.03, -0.78, 6.15), (1.03, 0.78, 6.3))
    for s in (-1, 1):
        with b.at(0, 0, 5.2, 0 if s < 0 else 180):
            b.tube(MEM, [(0, -0.7, 0), (0, -0.76, 0)], 0.8, 28, (0.62, 0.72, 0.9))
            b.ring(GOLD, (0, -0.76, 0), (0, 1, 0), 0.92, 0.12, 28)
            for i in range(12):
                a = math.tau * i / 12
                k = 0.52 if i % 3 == 0 else 0.62
                b.beam(DARK, (math.cos(a) * k, -0.775, math.sin(a) * k), (math.cos(a) * 0.74, -0.775, math.sin(a) * 0.74), 0.02, 0.07)
    b.face(DARK, [(-0.95, -0.7, 6.3), (0.95, -0.7, 6.3), (0, 0, 7.4)])
    b.face(DARK, [(0.95, 0.7, 6.3), (-0.95, 0.7, 6.3), (0, 0, 7.4)])
    b.face(DARK, [(0.95, -0.7, 6.3), (0.95, 0.7, 6.3), (0, 0, 7.4)])
    b.face(DARK, [(-0.95, 0.7, 6.3), (-0.95, -0.7, 6.3), (0, 0, 7.4)])
    b.cyl(GOLD, 0, 0, 7.2, 7.55, 0.12, 0.05, 8)
    shard(b, (0, 0, 7.5), (0, 0, 1), 0.13, 0.8)
    b.light("memory", 0, -1.8, 5.0, 8)
    return b


# ---------------------------------------------------------------- traders' colonnade and archive (built round a platform's middle)

def nx_colonnade():
    """Traders: a half ring of marble columns under an awning of indigo and plum cloth; one end has fallen."""
    b = Build("nx_colonnade", 709)
    n, a0, a1, h = 7, -102.0, 102.0, 4.3
    st = (a1 - a0) / (n - 1)
    for i in range(n):
        x, y = polar(6.45, a0 + st * i)
        if i == n - 1:                          # the broken one
            b.box(DARK, (x - 0.48, y - 0.48, -0.3), (x + 0.48, y + 0.48, 0.24), skip="z")
            b.cyl(GOLD, x, y, 0.24, 0.34, 0.42, 0.38, 14)
            fluted(b, x, y, 0.34, 1.7, 0.32, 0.3)
            for k in range(4):
                shard(b, (x + b.rnd.uniform(-0.15, 0.15), y + b.rnd.uniform(-0.15, 0.15), 1.6), (b.rnd.uniform(-0.4, 0.4), b.rnd.uniform(-0.4, 0.4), 1), 0.1, b.rnd.uniform(0.4, 0.8))
        else:
            with b.at(x, y, 0, -(a0 + st * i)):
                column(b, 0, 0, h)
    end = a1 - st * 0.62
    arc(b, MARBLE, 6.15, 6.75, h, h + 0.34, a0 - 2, end, 20)
    arc(b, GOLD, 6.08, 6.82, h + 0.34, h + 0.46, a0 - 2, end, 20)
    arc(b, GOLD, 6.12, 6.16, h + 0.08, h + 0.16, a0 - 2, end, 20)
    # Awning: cloth between gold ribs, falling inward.
    ribs = 22
    for i in range(ribs + 1):
        a = a0 + (a1 - st - a0) * i / ribs
        p, q = Vector((*polar(6.3, a), h + 0.75)), Vector((*polar(4.05, a), h - 0.35))
        b.beam(GOLD, p, q, 0.05, 0.05)
        b.beam(GOLD, Vector((*polar(6.3, a), h + 0.4)), p, 0.05, 0.05)
        if i == ribs:
            break
        c = a0 + (a1 - st - a0) * (i + 1) / ribs
        t = (INDIGO, PLUM_)[(i // 2) % 2]
        r = [(6.35, h + 0.8), (5.2, h + 0.16), (4.0, h - 0.33)]
        for (ra, za), (rb, zb) in zip(r, r[1:]):
            m = [Vector((*polar(ra, a), za)), Vector((*polar(ra, c), za)), Vector((*polar(rb, c), zb)), Vector((*polar(rb, a), zb))]
            b.face(CLOTH, m[::-1], t)
            b.face(CLOTH, [v - UP * 0.03 for v in m], mul(t, 0.65))
        # Scalloped edge.
        e0, e1 = Vector((*polar(4.0, a), h - 0.33)), Vector((*polar(4.0, c), h - 0.33))
        mid = (e0 + e1) / 2
        v = [e0, e0 - UP * 0.16, mid - UP * 0.3, e1 - UP * 0.16, e1]
        b.face(CLOTH, v, mul(t, 1.15))
        b.face(CLOTH, v[::-1], mul(t, 0.7))
    arc(b, GOLD, 3.98, 4.04, h - 0.36, h - 0.3, a0, a1 - st, ribs)
    # Lamps hang from the ring between the columns.
    for i in range(n - 2):
        x, y = polar(5.2, a0 + st * (i + 0.5))
        b.cyl(STEEL_, x, y, h - 0.55, h + 0.1, 0.012, sides=4)
        b.tube(GOLD, [(x, y, h - 0.65), (x, y, h - 0.55)], [0.16, 0.04], 8)
        b.tube(MEM, [(x, y, h - 0.98), (x, y, h - 0.85), (x, y, h - 0.65)], [0.06, 0.15, 0.11], 8, AMBER)
        if i % 2 == 0:
            b.light("lantern", x, y, h - 1.15, 6)
    # Low wall between the columns, goods on it.
    for i in range(n - 2):
        a = a0 + st * i
        arc(b, DARK, 6.3, 6.6, -0.2, 0.85, a + 4.5, a + st - 4.5, 4)
        arc(b, MARBLE, 6.22, 6.68, 0.85, 0.95, a + 4.5, a + st - 4.5, 4)
        for k in range(3):
            x, y = polar(6.45, a + st * (0.28 + 0.22 * k) + b.rnd.uniform(-2, 2))
            if b.rnd.random() < 0.55:
                jar(b, x, y, 0.95, b.rnd.uniform(0.3, 0.5), 0.11)
            else:
                b.tube(b.rnd.choice((GOLD, MARBLE)), [(x, y, 0.95), (x, y, 1.08), (x, y, 1.26), (x, y, 1.34), (x, y, 1.42)], [0.09, 0.17, 0.14, 0.06, 0.1], 9)
    return b


def nx_archive():
    """The archive: a curved wall of shelves, memories in jars and books, a ladder on a rail; one bay has come apart."""
    b = Build("nx_archive", 710)
    n, w, top = 8, 22.5, 4.3
    r = 6.35
    half = r * math.tan(math.radians(w / 2)) - 0.12
    for i in range(n):
        a = -w * (n - 1) / 2 + w * i
        x, y = polar(r, a)
        broken = i == 0
        with b.at(x, y, 0, -a):
            hgt = 1.95 if broken else top
            b.box(MARBLE, (-half, -0.34, -0.2), (half, 0.34, 0.14), skip="z")
            b.face(WOOD, [(half, 0.32, 0.1), (-half, 0.32, 0.1), (-half, 0.32, hgt), (half, 0.32, hgt)], grey(0.8))
            b.face(WOOD, [(-half, 0.26, 0.1), (half, 0.26, 0.1), (half, 0.26, hgt), (-half, 0.26, hgt)], grey(0.55))
            for k in range(3):                  # drawers with gold pulls
                x0 = -half + 2 * half * k / 3
                b.box(WOOD, (x0 + 0.03, -0.3, 0.18), (x0 + 2 * half / 3 - 0.03, 0.2, 0.82), skip="Y")
                b.box(GOLD, (x0 + half / 3 - 0.1, -0.33, 0.55), (x0 + half / 3 + 0.1, -0.3, 0.63), skip="Y")
            zs = [0.86, 1.4, 1.95] if broken else [0.86, 1.4, 1.95, 2.55, 3.15, 3.7]
            for k, z in enumerate(zs):
                b.box(WOOD, (-half, -0.28, z), (half, 0.27, z + 0.05), skip="Y")
                b.box(GOLD, (-half, -0.3, z), (half, -0.28, z + 0.05), skip="Y")
                if z == zs[-1] and broken:
                    for q in range(3):
                        shard(b, (-0.6 + q * 0.5, 0, z + 0.03), (b.rnd.uniform(-0.3, 0.3), 0, 1), 0.1, b.rnd.uniform(0.35, 0.8))
                elif (k + i) % 2 == 0:
                    m = 6
                    for q in range(m):
                        if b.rnd.random() < 0.9:
                            jar(b, -half + 2 * half * (q + 0.5) / m + b.rnd.uniform(-0.03, 0.03), -0.06, z + 0.05, b.rnd.uniform(0.3, 0.4), 0.1)
                else:
                    u = -half + 0.06
                    while u < half - 0.14:
                        t, e = b.rnd.uniform(0.07, 0.13), b.rnd.uniform(0.28, 0.4)
                        if b.rnd.random() < 0.85:
                            b.box(CLOTH, (u, -0.17, z + 0.05), (u + t - 0.006, 0.2, z + 0.05 + e), b.rnd.choice((INDIGO, PLUM_, TEAL_, CREAM_, (0.42, 0.30, 0.16))), skip="Yz", spread=0.25)
                        u += t
        if i < n and not broken:
            for z, h2, out, m in ((top, 0.3, 0.42, MARBLE), (top + 0.3, 0.1, 0.5, GOLD)):
                arc(b, m, r - out, r + out - 0.06, z, z + h2, a - w / 2, a + w / 2, 3, ends=i in (1, n - 1))
    for i in range(1, n + 1):                   # pilasters
        a = -w * n / 2 + w * i
        with b.at(*polar(r, a), 0, -a):
            b.box(DARK, (-0.2, -0.46, -0.2), (0.2, 0.4, 0.3), skip="z")
            b.box(MARBLE, (-0.14, -0.4, 0.3), (0.14, 0.34, top - 0.2))
            b.box(GOLD, (-0.19, -0.45, top - 0.2), (0.19, 0.38, top))
            b.box(GOLD, (-0.03, -0.42, 0.5), (0.03, -0.4, top - 0.4), skip="Y")
            if i % 2 == 0:
                b.beam(GOLD, (0, -0.4, 3.0), (0, -0.85, 3.12), 0.05, 0.05)
                b.tube(GOLD, [(0, -0.85, 3.0), (0, -0.85, 3.14)], [0.17, 0.05], 8)
                b.tube(MEM, [(0, -0.85, 2.66), (0, -0.85, 2.8), (0, -0.85, 3.0)], [0.06, 0.15, 0.12], 8)
                b.light("memory", 0, -1.1, 2.6, 6)
    arc(b, GOLD, r - 0.62, r - 0.57, 3.42, 3.48, -w * n / 2 + w, w * n / 2, 21)
    with b.at(*polar(r, 33.75), 0, -33.75):     # the ladder leans on its rail
        for s in (-0.24, 0.24):
            b.beam(WOOD, (s, -1.35, 0.06), (s, -0.6, 3.7), 0.05, 0.08)
            b.tube(GOLD, [(s - 0.03, -1.36, 0.07), (s + 0.03, -1.36, 0.07)], 0.07, 8)
        for k in range(1, 9):
            q = Vector((0, -1.35, 0.06)).lerp(Vector((0, -0.6, 3.7)), k / 9)
            b.beam(GOLD, q - Vector((0.24, 0, 0)), q + Vector((0.24, 0, 0)), 0.03, 0.03)
    return b


def nx_column():
    """A column broken off, memory growing out of the break, its drum beside it."""
    b = Build("nx_column", 711)
    b.box(DARK, (-0.62, -0.62, -0.3), (0.62, 0.62, 0.3), skip="z")
    b.cyl(GOLD, 0, 0, 0.3, 0.42, 0.55, 0.5, 16)
    fluted(b, 0, 0, 0.42, 2.7, 0.42, 0.38)
    b.ring(GOLD, (0, 0, 1.5), (0, 0, 1), 0.44, 0.06, 16)
    cluster(b, 0, 0, 2.6, 5, 1.1, 0.2)
    with frame(b, Matrix.Translation((0.95, -0.75, 0.36)) @ Matrix.Rotation(1.1, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")):
        fluted(b, 0, 0, -0.5, 0.45, 0.38, 0.37)
        b.face(MARBLE, [Vector((math.cos(math.tau * i / 20) * 0.35, math.sin(math.tau * i / 20) * 0.35, -0.5)) for i in range(20)][::-1])
    return b


def nx_mooring():
    """Bollard holding one end of a great chain; the chain leaves toward -Y at 0.75 m."""
    b = Build("nx_mooring", 712)
    b.box(DARK, (-0.6, -0.6, -0.4), (0.6, 0.6, 0.3), skip="z")
    b.box(GOLD, (-0.56, -0.56, 0.3), (0.56, 0.56, 0.37))
    b.tube(MARBLE, [(0, 0.1, 0.37), (0, 0.12, 1.2)], [0.36, 0.28], 12)
    b.tube(GOLD, [(0, 0.12, 1.2), (0, 0.12, 1.3), (0, 0.12, 1.42)], [0.4, 0.4, 0.1], 12)
    b.ring(STEEL_, (0, -0.3, 0.75), (1, 0, 0), 0.34, 0.11, 14)
    b.box(STEEL_, (-0.12, -0.22, 0.55), (0.12, 0.0, 0.95))
    return b


# ---------------------------------------------------------------- crystals

def nx_crystal_a():
    b = Build("nx_crystal_a", 713)
    cluster(b, 0, 0, 0, 9, 3.0, 0.52, 0.6)
    cluster(b, 1.1, 0.5, 0, 5, 1.4, 0.3, 0.7)
    return b


def nx_crystal_b():
    b = Build("nx_crystal_b", 714)
    cluster(b, 0, 0, 0, 7, 2.1, 0.42, 0.8)
    cluster(b, -0.95, -0.3, 0, 5, 1.6, 0.34, 0.6, (0.85, 0.7, 1.0))
    cluster(b, 0.8, -0.6, 0, 4, 0.9, 0.24, 0.8)
    return b


def nx_crystal_small():
    b = Build("nx_crystal_small", 715)
    cluster(b, 0, 0, 0, 6, 0.95, 0.17, 0.8)
    return b


# ---------------------------------------------------------------- what the vendors stand at

def nx_gear_shop():
    """Armourer's stall: counter, a cuirass on its stand, blades and a shield on the rack."""
    b = Build("nx_gear_shop", 720)
    with b.at(0, -0.1):
        plinth(b, 2.5, 0.8, 1.05)
        inlay(b, 2.4, -0.4, 0.2, 0.88, 3)
    for s in (-1, 1):                           # rack behind
        b.box(WOOD, (s * 1.25 - 0.06, 0.75, 0), (s * 1.25 + 0.06, 0.9, 2.6))
        b.tube(GOLD, [(s * 1.25, 0.82, 2.6), (s * 1.25, 0.82, 2.72), (s * 1.25, 0.82, 2.9)], [0.1, 0.12, 0.01], 8)
    b.box(DARK, (-1.2, 0.84, 0.6), (1.2, 0.88, 2.4))
    for z in (0.55, 2.35):
        b.box(GOLD, (-1.25, 0.74, z), (1.25, 0.9, z + 0.09))
    for x, tilt in ((-0.95, 4), (-0.7, -3), (0.72, 3), (0.97, -4)):     # swords, points down
        with b.at(x, 0.72, 0.68), frame(b, Matrix.Rotation(math.radians(tilt), 4, "Y")):
            b.face(STEEL_, [(0, -0.02, 0), (0.05, 0, 0.2), (0.05, 0, 1.1), (0, -0.02, 1.1)])
            b.face(STEEL_, [(0, -0.02, 0), (0, -0.02, 1.1), (-0.05, 0, 1.1), (-0.05, 0, 0.2)], grey(0.7))
            b.box(GOLD, (-0.17, -0.05, 1.1), (0.17, 0.03, 1.16))
            b.cyl(CLOTH, 0, -0.01, 1.16, 1.38, 0.025, sides=6, tint=PLUM_)
            b.tube(GOLD, [(0, -0.01, 1.38), (0, -0.01, 1.43), (0, -0.01, 1.47)], [0.02, 0.045, 0.02], 7)
    b.tube(STEEL_, [(0, 0.8, 1.62), (0, 0.72, 1.62), (0, 0.62, 1.62)], [0.48, 0.42, 0.12], 20)  # round shield
    b.ring(GOLD, (0, 0.74, 1.62), (0, 1, 0), 0.5, 0.07, 20)
    b.tube(MEM, [(0, 0.63, 1.62), (0, 0.56, 1.62)], [0.11, 0.05], 8)
    for k in range(6):
        a = math.tau * k / 6
        b.beam(GOLD, (math.cos(a) * 0.12, 0.63, 1.62 + math.sin(a) * 0.12), (math.cos(a) * 0.45, 0.71, 1.62 + math.sin(a) * 0.45), 0.03, 0.03)
    # On the counter: a cuirass and an open box of rounds.
    with b.at(-0.7, -0.05, 1.05):
        b.cyl(WOOD, 0, 0, 0, 0.12, 0.16, 0.06, 8)
        rows = [(0.17, 0.12, 0.12), (0.19, 0.13, 0.22), (0.25, 0.17, 0.42), (0.24, 0.15, 0.56), (0.12, 0.1, 0.63)]
        loops = [[Vector((math.cos(math.tau * i / 12) * rx, math.sin(math.tau * i / 12) * ry, z)) for i in range(12)] for rx, ry, z in rows]
        for p, q in zip(loops, loops[1:]):
            for i in range(12):
                j = (i + 1) % 12
                b.face(STEEL_, [p[i], p[j], q[j], q[i]], smooth=True)
        b.face(DARK, loops[-1], grey(0.4))
        b.beam(GOLD, (0, -0.135, 0.2), (0, -0.165, 0.55), 0.03, 0.02)
        for s in (-1, 1):
            b.tube(STEEL_, [(s * 0.2, 0, 0.6), (s * 0.31, 0, 0.55), (s * 0.35, 0, 0.42)], [0.09, 0.11, 0.08], 8)
    with b.at(0.65, -0.1, 1.05, -14):
        b.box(WOOD, (-0.26, -0.17, 0), (0.26, 0.17, 0.14))
        b.box(GOLD, (-0.27, -0.18, 0.1), (0.27, 0.18, 0.14), skip="zZ")
        for i in range(5):
            for j in range(3):
                b.tube(GOLD, [(-0.2 + i * 0.1, -0.1 + j * 0.1, 0.14), (-0.2 + i * 0.1, -0.1 + j * 0.1, 0.2), (-0.2 + i * 0.1, -0.1 + j * 0.1, 0.25)], [0.028, 0.026, 0.004], 5)
    b.light("lantern", 0, -0.5, 1.9, 4)
    return b


def nx_exchange():
    """Teller's window: a gold grille over a marble counter, scales, a vault door behind."""
    b = Build("nx_exchange", 721)
    plinth(b, 2.0, 0.8, 1.05)
    inlay(b, 1.9, -0.4, 0.2, 0.88, 2)
    for s in (-1, 1):
        b.box(MARBLE, (s * 0.94 - 0.1, -0.02, 1.05), (s * 0.94 + 0.1, 0.2, 2.45))
    b.box(MARBLE, (-1.12, -0.08, 2.45), (1.12, 0.26, 2.62))
    b.box(GOLD, (-1.16, -0.12, 2.62), (1.16, 0.3, 2.7))
    for i in range(13):                         # bars, cut away for the hatch
        x = -0.78 + 0.13 * i
        z0 = 1.05 if abs(x) > 0.36 else 1.45
        b.cyl(GOLD, x, 0.09, z0, 2.45, 0.014, sides=5)
    b.beam(GOLD, (-0.84, 0.09, 1.95), (0.84, 0.09, 1.95), 0.03, 0.05)
    b.beam(GOLD, (-0.4, 0.09, 1.45), (0.4, 0.09, 1.45), 0.03, 0.05)
    hoop_y(b, GOLD, 0, 0.09, 1.95, 0.3, 0.04, 20)
    b.tube(MEM, [(0, 0.05, 1.95), (0, 0.13, 1.95)], 0.12, 10, AMBER)
    # Vault behind.
    b.box(DARK, (-0.95, 0.5, 0), (0.95, 1.05, 2.3))
    b.tube(STEEL_, [(0, 0.5, 1.25), (0, 0.42, 1.25)], [0.82, 0.76], 24)
    hoop_y(b, GOLD, 0, 0.44, 1.25, 0.84, 0.09, 24)
    for k in range(8):
        a = math.tau * k / 8
        b.tube(GOLD, [(math.cos(a) * 0.62, 0.42, 1.25 + math.sin(a) * 0.62), (math.cos(a) * 0.62, 0.38, 1.25 + math.sin(a) * 0.62)], 0.05, 6)
    # Scales and stacked coin.
    with b.at(0.66, -0.2, 1.05):
        b.tube(GOLD, [(0, 0, 0), (0, 0, 0.03), (0, 0, 0.06), (0, 0, 0.42)], [0.1, 0.09, 0.02, 0.015], 8)
        b.beam(GOLD, (-0.2, 0, 0.43), (0.2, 0, 0.39), 0.02, 0.02)
        for s, z in ((-1, 0.2), (1, 0.14)):
            b.tube(GOLD, [(s * 0.2, 0, z), (s * 0.2, 0, z + 0.03)], [0.03, 0.085], 9)
            for e in (-0.07, 0.07):
                b.beam(GOLD, (s * 0.2 + e, 0, z + 0.03), (s * 0.2, 0, 0.42 - 0.01 * s), 0.006, 0.006)
    for x, y, h in ((-0.72, -0.25, 0.16), (-0.6, -0.18, 0.1), (-0.66, -0.12, 0.2), (-0.5, -0.27, 0.05)):
        b.cyl(GOLD, x, y, 1.05, 1.05 + h, 0.045, sides=9)
    b.light("lantern", 0, -0.5, 2.2, 4)
    return b


def nx_lens_bench():
    """The Lenscrafter's bench: a great lens on a swinging arm, a grinding wheel, a rack of blanks."""
    b = Build("nx_lens_bench", 722)
    with b.at(0, -0.15):
        plinth(b, 2.0, 0.75, 0.95, WOOD)
        inlay(b, 1.9, -0.375, 0.2, 0.78, 2)
    with b.at(-0.72, 0.0, 0.95):                # the big lens
        b.tube(GOLD, [(0, 0, 0), (0, 0, 0.05), (0, 0, 0.1), (0, 0, 0.75)], [0.14, 0.13, 0.04, 0.03], 9)
        b.beam(GOLD, (0, 0, 0.72), (0.38, -0.12, 1.0), 0.035, 0.05)
        with b.at(0.42, -0.14, 1.02, -14, 12):
            b.ring(GOLD, (0, 0, 0), (0, 1, 0), 0.34, 0.05, 22)
            b.tube(MEM, [(0, -0.05, 0), (0, 0, 0), (0, 0.05, 0)], [0.16, 0.3, 0.16], 18)
    with b.at(0.62, -0.15, 0.95):               # grinding wheel
        for s in (-1, 1):
            b.box(STEEL_, (-0.1, s * 0.13 - 0.02, 0), (0.1, s * 0.13 + 0.02, 0.26))
        b.tube(MARBLE, [(0, -0.07, 0.24), (0, 0.07, 0.24)], 0.2, 16)
        b.tube(GOLD, [(0, -0.19, 0.24), (0, 0.19, 0.24)], 0.03, 7)
        b.beam(GOLD, (0, -0.19, 0.24), (0.1, -0.19, 0.12), 0.02, 0.02)
    for i in range(4):                          # blanks lying about
        x, y = -0.25 + 0.2 * i, -0.32 + 0.1 * (i % 2)
        b.tube(GOLD, [(x, y, 0.95), (x, y, 0.965)], 0.075, 12)
        b.tube(MEM, [(x, y, 0.965), (x, y, 0.98)], [0.06, 0.03], 10, HUES[i + 2])
    # Rack of finished lenses at the back.
    b.box(WOOD, (0.35, 1.0, 0), (1.05, 1.12, 2.0))
    for i in range(2):
        for j in range(4):
            x, z = 0.53 + 0.34 * i, 0.55 + 0.4 * j
            hoop_y(b, GOLD, x, 0.98, z, 0.15, 0.03, 14)
            b.tube(MEM, [(x, 1.0, z), (x, 0.96, z)], [0.12, 0.05], 12, b.rnd.choice(HUES))
    b.light("memory", -0.2, -0.5, 1.9, 4)
    return b


def nx_lenscrafter():
    """The Lenscrafter: a clockwork artisan in an indigo robe, one great lens for an eye. Faces -Y."""
    b = Build("nx_lenscrafter", 723)
    rings = [(0.0, 0.42, 0.36), (0.5, 0.33, 0.28), (0.95, 0.24, 0.2), (1.25, 0.29, 0.21), (1.42, 0.27, 0.19), (1.52, 0.12, 0.11)]
    n = 16
    loops = []
    for z, rx, ry in rings:
        fold = 0.07 * max(0.0, 1 - z)
        loops.append([Vector((math.cos(math.tau * i / n) * rx * (1 + fold * (-1) ** i), math.sin(math.tau * i / n) * ry * (1 + fold * (-1) ** i), z)) for i in range(n)])
    for p, q in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            b.face(CLOTH, [p[i], p[j], q[j], q[i]], mul(INDIGO, 0.7 if p[0].z < 0.9 and i % 2 else 1.0))
    b.ring(GOLD, (0, 0, 0.95), (0, 0, 1), 0.25, 0.05, 16)
    for z in (1.08, 1.2, 1.32):
        b.tube(GOLD, [(0, -0.2, z), (0, -0.24, z)], 0.022, 6)
    # Stole of plum cloth.
    for s in (-1, 1):
        q = [(s * 0.1, -0.215, 1.45), (s * 0.2, -0.2, 1.42), (s * 0.24, -0.27, 0.75), (s * 0.13, -0.3, 0.72)]
        b.face(CLOTH, q if s < 0 else q[::-1], PLUM_)
        b.beam(GOLD, (s * 0.13, -0.305, 0.74), (s * 0.24, -0.275, 0.77), 0.02, 0.03)
    # Head: a gold mask, vents, the lens.
    b.tube(STEEL_, [(0, 0, 1.5), (0, 0, 1.62)], 0.06, 8)
    b.tube(GOLD, [(0, 0, 1.6), (0, 0, 1.66), (0, 0, 1.78), (0, 0, 1.88), (0, 0, 1.95)], [0.08, 0.13, 0.15, 0.12, 0.03], 12)
    b.tube(GOLD, [(0.05, -0.1, 1.77), (0.05, -0.23, 1.76)], [0.075, 0.085], 14)
    b.tube(MEM, [(0.05, -0.225, 1.76), (0.05, -0.25, 1.76)], [0.07, 0.03], 12, BLUE)
    b.tube(MEM, [(-0.07, -0.12, 1.77), (-0.07, -0.15, 1.77)], [0.03, 0.02], 8, AMBER)
    for k in range(3):
        b.beam(STEEL_, (-0.035, -0.142, 1.64 + 0.022 * k), (0.035, -0.142, 1.64 + 0.022 * k), 0.012, 0.008)
    # Hood behind the mask.
    hood = [(0.0, 0.19, 1.99), (0.15, 0.1, 1.93), (0.2, 0.0, 1.78), (0.19, 0.0, 1.58), (0.2, 0.02, 1.45)]
    back = Vector((0, 0.24, 1.74))
    for s in (-1, 1):
        for (x0, y0, z0), (x1, y1, z1) in zip(hood, hood[1:]):
            q = [Vector((s * x0, y0 - 0.06, z0)), Vector((s * x1, y1 - 0.06, z1)), back]
            for f in (q, q[::-1]):
                b.face(CLOTH, f, mul(INDIGO, 0.85))
    # Arms: sleeves, jointed steel hands resting toward the bench.
    for s in (-1, 1):
        b.tube(CLOTH, [(s * 0.24, 0, 1.38), (s * 0.36, -0.08, 1.12), (s * 0.27, -0.34, 1.06)], [0.09, 0.09, 0.12], 9, INDIGO)
        b.tube(GOLD, [(s * 0.27, -0.33, 1.06), (s * 0.25, -0.42, 1.05)], [0.05, 0.045], 8)
        for k in range(4):
            b.tube(STEEL_, [(s * 0.25 + (k - 1.5) * 0.022, -0.42, 1.05), (s * 0.24 + (k - 1.5) * 0.026, -0.5, 1.05), (s * 0.23 + (k - 1.5) * 0.024, -0.54, 1.0)], [0.011, 0.01, 0.006], 5)
    return b


def nx_reader():
    """Reading engine: a dark marble pulpit whose gold arms hold a tome open in the air (nx_tome floats at 1.85 m)."""
    b = Build("nx_reader", 724)
    b.cyl(MARBLE, 0, 0, -0.1, 0.14, 0.85, 0.8, 8)
    b.ring(GOLD, (0, 0, 0.15), (0, 0, 1), 0.78, 0.07, 8)
    b.tube(DARK, [(0, 0, 0.14), (0, 0, 0.35), (0, 0, 0.8), (0, 0, 1.0)], [0.55, 0.34, 0.3, 0.55], 8)
    b.tube(GOLD, [(0, 0, 1.0), (0, 0, 1.08)], [0.6, 0.6], 8)
    b.tube(MEM, [(0, 0, 1.08), (0, 0, 1.13)], [0.42, 0.3], 16)
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        d = Vector((math.cos(a), math.sin(a), 0))
        b.tube(GOLD, [d * 0.5 + UP * 1.05, d * 0.8 + UP * 1.35, d * 0.78 + UP * 1.75, d * 0.55 + UP * 2.0], [0.05, 0.04, 0.03, 0.008], 6)
        shard(b, d * 0.78 + UP * 1.72, (0, 0, 1), 0.05, 0.25)
    for k in range(5):                          # books piled at the foot
        with b.at(-0.75, -0.45, 0.14 + 0.075 * k, b.rnd.uniform(-25, 25)):
            b.box(CLOTH, (-0.2, -0.14, 0), (0.2, 0.14, 0.07), (INDIGO, PLUM_, TEAL_, CREAM_, PLUM_)[k])
            b.box(GOLD, (-0.202, -0.05, 0.0), (0.202, 0.05, 0.072), skip="xX")
    b.light("memory", 0, -0.4, 1.7, 5)
    return b


def nx_tome():
    """Open book, its pages alight. Middle at the origin, the reader's side toward -Y."""
    b = Build("nx_tome", 725)
    for s in (-1, 1):
        cover = [(0, -0.03), (s * 0.2, 0.03), (s * 0.4, 0.05)]
        page = [(0, 0.0), (s * 0.1, 0.085), (s * 0.24, 0.085), (s * 0.37, 0.07)]
        for prof, mat, t, yy in ((cover, CLOTH, INDIGO, 0.29), (page, CLOTH, (0.98, 0.93, 0.8), 0.26)):
            for (x0, z0), (x1, z1) in zip(prof, prof[1:]):
                q = [(x0, -yy, z0), (x1, -yy, z1), (x1, yy, z1), (x0, yy, z0)]
                q = q if s > 0 else q[::-1]
                b.face(mat, q, t)
                b.face(mat, [(x, y, z - 0.02) for x, y, z in q[::-1]], mul(t, 0.7))
        for k in range(6):                      # glowing lines
            b.beam(MEM, (s * 0.12, 0.17 - k * 0.065, 0.092), (s * (0.33 if k % 3 else 0.26), 0.17 - k * 0.065, 0.08), 0.012, 0.006)
        for y in (-0.27, 0.27):
            b.box(GOLD, (min(s * 0.33, s * 0.42), y - 0.04, 0.025), (max(s * 0.33, s * 0.42), y + 0.04, 0.062))
    return b


def nx_catalogue():
    """Catalogue of Uniques: a cabinet of card drawers, a crown under a glass dome on top."""
    b = Build("nx_catalogue", 726)
    plinth(b, 1.7, 0.75, 1.1, WOOD)
    for i in range(5):
        for j in range(3):
            x, z = -0.66 + 0.33 * i, 0.22 + 0.25 * j
            b.box(WOOD, (x - 0.145, -0.4, z), (x + 0.145, -0.37, z + 0.21), skip="Y")
            b.box(GOLD, (x - 0.05, -0.415, z + 0.11), (x + 0.05, -0.4, z + 0.16), skip="Y")
    b.cyl(DARK, 0, 0, 1.1, 1.2, 0.36, 0.33, 18)
    b.ring(GOLD, (0, 0, 1.21), (0, 0, 1), 0.36, 0.05, 18)
    b.cyl(CLOTH, 0, 0, 1.2, 1.32, 0.18, 0.15, 12, PLUM_)
    b.ring(GOLD, (0, 0, 1.36), (0, 0, 1), 0.155, 0.02, 14)
    for i in range(7):                          # the crown
        a = math.tau * i / 7
        d = Vector((math.cos(a), math.sin(a), 0))
        s = Vector((-d.y, d.x, 0)) * 0.05
        q = [d * 0.15 + UP * 1.36 - s, d * 0.15 + UP * 1.36 + s, d * 0.18 + UP * (1.58 if i % 2 else 1.5)]
        b.face(GOLD, q)
        b.face(GOLD, q[::-1])
        b.tube(MEM, [d * 0.155 + UP * 1.36, d * 0.175 + UP * 1.36], [0.022, 0.012], 6, AMBER)
    for i in range(8):                          # the dome is its ribs: glass would hide the crown
        a = math.tau * i / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        b.tube(GOLD, [d * 0.33 + UP * 1.2, d * 0.33 + UP * 1.55, d * 0.23 + UP * 1.8, d * 0.02 + UP * 1.9], 0.011, 5)
    b.ring(GOLD, (0, 0, 1.56), (0, 0, 1), 0.34, 0.015, 24)
    b.tube(GOLD, [(0, 0, 1.88), (0, 0, 1.93), (0, 0, 2.0)], [0.05, 0.05, 0.01], 8)
    b.light("lantern", 0, -0.55, 1.7, 4)
    return b


def nx_stash():
    """Strongbox: a banded trunk with a combination wheel and a lit window."""
    b = Build("nx_stash", 727)
    w, d, h = 0.78, 0.46, 0.68
    b.box(DARK, (-w - 0.1, -d - 0.1, -0.1), (w + 0.1, d + 0.1, 0.1), skip="z")
    b.box(WOOD, (-w, -d, 0.1), (w, d, h), skip="zZ")
    n = 8
    lid = [(-d * math.cos(math.pi * i / n), h + 0.42 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for (y0, z0), (y1, z1) in zip(lid, lid[1:]):
        b.face(WOOD, [(-w, y0, z0), (w, y0, z0), (w, y1, z1), (-w, y1, z1)])
    for s in (-1, 1):
        q = [(s * w, y, z) for y, z in lid]
        b.face(WOOD, q if s > 0 else q[::-1])
    for x in (-w + 0.06, -0.32, 0.32, w - 0.06):
        big = [(y * 1.035, h + (z - h) * 1.06 + 0.005) for y, z in lid]
        for (y0, z0), (y1, z1) in zip(big, big[1:]):
            b.face(GOLD, [(x - 0.05, y0, z0), (x + 0.05, y0, z0), (x + 0.05, y1, z1), (x - 0.05, y1, z1)])
        b.box(GOLD, (x - 0.05, -d - 0.018, 0.1), (x + 0.05, d + 0.018, h), skip="zZ")
    for z in (0.1, h - 0.06, h + 0.02):
        b.box(STEEL_, (-w - 0.02, -d - 0.025, z), (w + 0.02, d + 0.025, z + 0.055), skip="zZ")
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box(GOLD, (sx * w - 0.07, sy * d - 0.07, 0.08), (sx * w + 0.07, sy * d + 0.07, 0.26))
    b.tube(GOLD, [(0, -d, 0.5), (0, -d - 0.06, 0.5)], [0.19, 0.17], 16)
    b.tube(MEM, [(0, -d - 0.06, 0.5), (0, -d - 0.075, 0.5)], [0.11, 0.08], 14)
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        b.beam(GOLD, (0, -d - 0.09, 0.5), (math.cos(a) * 0.21, -d - 0.09, 0.5 + math.sin(a) * 0.21), 0.025, 0.025)
        b.tube(GOLD, [(math.cos(a) * 0.21, -d - 0.12, 0.5 + math.sin(a) * 0.21), (math.cos(a) * 0.21, -d - 0.06, 0.5 + math.sin(a) * 0.21)], 0.03, 7)
    return b


def slate_base(b, w):
    plinth(b, w, w, 0.88)
    for k in range(4):
        with b.at(0, 0, 0, 90 * k):
            inlay(b, w * 0.95, -w / 2, 0.2, 0.7, 1)


def nx_recombiner():
    """Two Slates turned in two gold rings, a coil between to fuse them (the Slates float at 1.45 m)."""
    b = Build("nx_recombiner", 728)
    slate_base(b, 1.3)
    for s in (-1, 1):
        b.ring(GOLD, (s * 0.34, 0, 1.47), (0, 1, 0.0), 0.42, 0.06, 24)
        b.ring(STEEL_, (s * 0.34, 0, 1.47), (0, 1, 0.0), 0.35, 0.02, 24)
        b.tube(GOLD, [(s * 0.34, 0, 0.88), (s * 0.34, 0, 0.96), (s * 0.34, 0, 1.08)], [0.13, 0.06, 0.05], 9)
        b.tube(GOLD, [(s * 0.58, 0.5, 0.88), (s * 0.62, 0.5, 1.6), (s * 0.4, 0.42, 2.1), (s * 0.08, 0.2, 2.2)], [0.06, 0.05, 0.045, 0.03], 7)
    b.tube(STEEL_, [(0, 0.1, 2.05), (0, 0.1, 2.35)], [0.14, 0.18], 12)
    for k in range(3):
        b.ring(GOLD, (0, 0.1, 2.1 + 0.09 * k), (0, 0, 1), 0.21, 0.045, 14)
    shard(b, (0, 0.1, 2.08), (0, 0, -1), 0.08, 0.4)
    return b


def nx_splitter():
    """A Slate lies under a blade of memory glass in a tall gold guillotine."""
    b = Build("nx_splitter", 729)
    slate_base(b, 1.15)
    for s in (-1, 1):
        b.box(MARBLE, (-0.09, s * 0.5 - 0.08, 0.88), (0.09, s * 0.5 + 0.08, 2.2))
        b.box(GOLD, (-0.03, s * 0.42 - 0.01, 0.9), (0.03, s * 0.42 + 0.01, 2.2))
        b.box(GOLD, (-0.12, s * 0.5 - 0.11, 0.88), (0.12, s * 0.5 + 0.11, 0.98))
    b.box(GOLD, (-0.13, -0.64, 2.2), (0.13, 0.64, 2.34))
    b.box(STEEL_, (-0.07, -0.4, 1.72), (0.07, 0.4, 1.94))
    q = [(0, -0.4, 1.5), (0, 0.4, 1.22), (0, 0.4, 1.74), (0, -0.4, 1.74)]
    for x, f in ((0.02, q), (-0.02, q[::-1])):
        b.face(MEM, [(x, y, z) for _, y, z in f])
    b.tube(STEEL_, [(0, 0, 1.94), (0, 0, 2.2)], 0.03, 6)
    b.ring(GOLD, (0.0, 0.0, 2.52), (1, 0, 0), 0.2, 0.04, 16)
    return b


# ---------------------------------------------------------------- the workshop

STATIONS, OPEN = 10, 60.0            # how many stand round the ring, the gap toward the bridge (degrees)


def nx_shaftworks():
    """The workshop's power: a boiler and mast in the middle, an overhead ring shaft, a belt down to each station.
    Local -Y points to the bridge; the stations stand 5.5 m out."""
    b = Build("nx_shaftworks", 730)
    b.cyl(MARBLE, 0, 0, -0.2, 0.16, 1.25, 1.2, 12)
    b.ring(GOLD, (0, 0, 0.17), (0, 0, 1), 1.16, 0.08, 24)
    b.tube(STEEL_, [(0, 0, 0.16), (0, 0, 0.3), (0, 0, 2.1), (0, 0, 2.5), (0, 0, 2.7)], [0.8, 0.86, 0.86, 0.55, 0.3], 18)
    for z in (0.35, 0.95, 1.55, 2.08):
        b.ring(GOLD, (0, 0, z), (0, 0, 1), 0.92, 0.09, 18)
    for k in range(4):                          # fire doors with memory burning behind
        with b.at(0, 0, 0, 90 * k):
            b.box(GOLD, (-0.3, -0.96, 0.45), (0.3, -0.8, 0.92))
            for i in range(4):
                b.box(MEM, (-0.24 + 0.125 * i, -0.975, 0.52), (-0.15 + 0.125 * i, -0.95, 0.86), AMBER, skip="Y")
            b.gauge(0, -0.86, 1.3, 0.16)
    fluted(b, 0, 0, 2.6, 5.9, 0.26, 0.2, 8, MARBLE)
    b.tube(GOLD, [(0, 0, 4.0), (0, 0, 4.12), (0, 0, 4.5), (0, 0, 4.62)], [0.28, 0.46, 0.46, 0.28], 14)
    b.tube(GOLD, [(0, 0, 5.85), (0, 0, 6.0), (0, 0, 6.15)], [0.24, 0.4, 0.2], 12)
    cluster(b, 0, 0, 6.05, 5, 1.2, 0.2, 0.7)
    r = 6.15
    b_ang = []
    step = (360.0 - OPEN) / (STATIONS - 1)
    for i in range(STATIONS):
        b_ang.append(180.0 + OPEN / 2 + step * i)
    arc(b, GOLD, r - 0.09, r + 0.09, 4.12, 4.3, 180 + OPEN / 2 - 6, 540 - OPEN / 2 + 6, 40)
    for i, a in enumerate(b_ang):
        with b.at(*polar(r, a), 0, -a):
            if i % 2 == 0:                      # spokes to the mast, posts to the floor
                b.beam(STEEL_, (0, 0, 4.22), (0, -(r - 0.4), 4.3), 0.09, 0.16)
                b.beam(GOLD, (0, -(r - 0.4) * 0.45, 4.27), (0, -0.4, 5.6), 0.03, 0.03)
            b.tube(GOLD, [(-0.62, -0.12, 4.0), (-0.36, -0.12, 4.0)], 0.27, 14)   # pulley and belt
            b.tube(STEEL_, [(-0.66, -0.12, 4.0), (0.1, -0.12, 4.0)], 0.05, 7)
            b.beam(STEEL_, (0.06, -0.12, 4.0), (0.06, -0.02, 4.22), 0.06, 0.06)
            for y in (-0.38, 0.14):
                b.box(CLOTH, (-0.57, y - 0.012, 1.3), (-0.41, y + 0.012, 4.0), (0.20, 0.12, 0.13), skip="zZ")
    for i in range(0, STATIONS - 1, 2):
        a = b_ang[i] + step / 2
        with b.at(*polar(r + 0.35, a), 0, -a):
            b.box(DARK, (-0.28, -0.28, -0.3), (0.28, 0.28, 0.35), skip="z")
            b.box(GOLD, (-0.24, -0.24, 0.35), (0.24, 0.24, 0.42))
            fluted(b, 0, 0, 0.42, 3.95, 0.15, 0.12, 6, STEEL_)
            b.tube(GOLD, [(0, 0, 3.95), (0, 0, 4.12)], [0.15, 0.25], 10)
            b.beam(GOLD, (0, 0, 4.2), (0, -0.36, 4.2), 0.12, 0.1)
            b.beam(GOLD, (0, 0, 3.0), (0, -0.62, 3.02), 0.04, 0.04)
            b.tube(GOLD, [(0, -0.62, 2.92), (0, -0.62, 3.06)], [0.17, 0.05], 8)
            b.tube(MEM, [(0, -0.62, 2.58), (0, -0.62, 2.72), (0, -0.62, 2.92)], [0.06, 0.15, 0.12], 8, AMBER)
            b.light("lantern", 0, -0.9, 2.5, 6)
    return b


def table(b, w=1.7, d=0.75, h=0.9):
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box(WOOD, (sx * (w / 2 - 0.08) - 0.05, sy * (d / 2 - 0.08) - 0.05, 0), (sx * (w / 2 - 0.08) + 0.05, sy * (d / 2 - 0.08) + 0.05, h - 0.08))
            b.box(GOLD, (sx * (w / 2 - 0.08) - 0.06, sy * (d / 2 - 0.08) - 0.06, 0), (sx * (w / 2 - 0.08) + 0.06, sy * (d / 2 - 0.08) + 0.06, 0.1))
    b.box(WOOD, (-w / 2 + 0.05, -d / 2 + 0.05, h - 0.2), (w / 2 - 0.05, d / 2 - 0.05, h - 0.06), grey(0.8))
    b.box(MARBLE, (-w / 2, -d / 2, h - 0.06), (w / 2, d / 2, h))
    b.box(GOLD, (-w / 2 - 0.012, -d / 2 - 0.012, h - 0.05), (w / 2 + 0.012, d / 2 + 0.012, h - 0.02), skip="zZ")
    b.box(WOOD, (-w / 2 + 0.08, -d / 2 + 0.1, 0.22), (w / 2 - 0.08, d / 2 - 0.1, 0.27))


def coals(b, x0, x1, y0, y1, z, n):
    for _ in range(n):
        chunk(b, MEM, (b.rnd.uniform(x0, x1), b.rnd.uniform(y0, y1), z), b.rnd.uniform(0.05, 0.09), (1.0, b.rnd.uniform(0.28, 0.5), 0.1), 0.6)


def st_forge():
    """Hearth under a gold-banded hood, anvil in front."""
    b = Build("st_forge", 740)
    with b.at(0.3, 0.25):
        b.box(MARBLE, (-0.8, -0.5, 0), (0.8, 0.5, 0.14), skip="z")
        b.box(DARK, (-0.72, -0.44, 0.14), (0.72, 0.44, 0.72), skip="z")
        b.box(GOLD, (-0.75, -0.47, 0.72), (0.75, 0.47, 0.8))
        b.box(DARK, (-0.72, 0.28, 0.8), (0.72, 0.44, 1.5))
        b.box(DARK, (-0.6, -0.34, 0.78), (0.6, 0.26, 0.82), grey(0.4))
        coals(b, -0.5, 0.5, -0.25, 0.18, 0.84, 24)
        for s in (-1, 1):
            b.box(GOLD, (s * 0.66 - 0.04, -0.42, 0.8), (s * 0.66 + 0.04, -0.34, 1.5))
        lo, hi = [(-0.78, -0.48, 1.5), (0.78, -0.48, 1.5), (0.78, 0.48, 1.5), (-0.78, 0.48, 1.5)], [(-0.2, 0.0, 2.15), (0.2, 0.0, 2.15), (0.2, 0.4, 2.15), (-0.2, 0.4, 2.15)]
        for i in range(4):
            j = (i + 1) % 4
            b.face(STEEL_, [lo[i], lo[j], hi[j], hi[i]])
        b.face(DARK, lo[::-1], grey(0.3))
        b.box(GOLD, (-0.81, -0.51, 1.46), (0.81, 0.51, 1.54), skip="zZ")
        b.box(STEEL_, (-0.2, 0.0, 2.15), (0.2, 0.4, 2.75))
        b.box(GOLD, (-0.24, -0.04, 2.7), (0.24, 0.44, 2.78))
    put(b, props.anvil_block(), -0.72, -0.35, 0, 20, 0.85)
    b.light("lantern", 0.3, -0.35, 1.15, 5)
    return b


def st_smelter():
    """Small blast furnace: metal runs from its tap into a mould."""
    b = Build("st_smelter", 741)
    with b.at(0, 0.25):
        b.cyl(MARBLE, 0, 0, 0, 0.14, 0.8, 0.76, 12)
        b.tube(DARK, [(0, 0, 0.14), (0, 0, 0.9), (0, 0, 1.6), (0, 0, 2.2)], [0.62, 0.7, 0.55, 0.36], 14)
        for z, r in ((0.3, 0.68), (0.9, 0.74), (1.6, 0.59), (2.2, 0.42)):
            b.ring(GOLD, (0, 0, z), (0, 0, 1), r, 0.07, 18)
        b.tube(MEM, [(0, 0, 2.18), (0, 0, 2.26)], [0.3, 0.2], 12, (1.0, 0.4, 0.12))
        b.box(GOLD, (-0.2, -0.76, 0.42), (0.2, -0.55, 0.82))
        b.box(MEM, (-0.13, -0.78, 0.48), (0.13, -0.74, 0.76), (1.0, 0.45, 0.12))
        b.tube(STEEL_, [(0.62, 0, 0.7), (0.95, 0, 0.7), (1.0, 0, 1.1), (1.0, 0, 1.9)], 0.09, 8)
        b.gauge(-0.32, -0.62, 1.2, 0.12)
    b.beam(MEM, (0, -0.52, 0.5), (0, -0.75, 0.3), 0.09, 0.04, (1.0, 0.45, 0.12))
    b.box(STEEL_, (-0.34, -1.0, 0), (0.34, -0.62, 0.26))
    for k in range(3):
        b.box(MEM, (-0.28 + 0.2 * k, -0.95, 0.25), (-0.13 + 0.2 * k, -0.67, 0.275), (1.0, 0.42 - 0.1 * k, 0.1), skip="z")
    for k in range(5):
        b.box(GOLD if k % 2 else STEEL_, (0.62 + 0.02 * (k % 2), -0.75, 0.09 * k), (0.92 + 0.02 * (k % 2), -0.35, 0.09 * k + 0.075))
    b.light("lantern", 0, -0.95, 0.8, 4)
    return b


def st_refinery():
    """Two filter columns fed from a hopper of ore."""
    b = Build("st_refinery", 742)
    b.box(DARK, (-0.95, -0.1, 0), (0.95, 0.65, 0.18), skip="z")
    b.box(GOLD, (-0.97, -0.12, 0.18), (0.97, 0.67, 0.24))
    for x, h, t in ((-0.55, 1.9, BLUE), (0.1, 1.55, SEA)):
        b.tube(STEEL_, [(x, 0.28, 0.24), (x, 0.28, 0.6)], 0.27, 14)
        b.cyl(MEM, x, 0.28, 0.6, h - 0.3, 0.23, sides=14, tint=t)
        for k in range(4):
            a = math.tau * (k + 0.5) / 4
            b.cyl(GOLD, x + math.cos(a) * 0.25, 0.28 + math.sin(a) * 0.25, 0.6, h - 0.3, 0.018, sides=5)
        b.tube(GOLD, [(x, 0.28, h - 0.3), (x, 0.28, h - 0.2), (x, 0.28, h)], [0.29, 0.29, 0.09], 14)
        b.ring(GOLD, (x, 0.28, 0.6), (0, 0, 1), 0.3, 0.06, 14)
    b.tube(GOLD, [(-0.55, 0.28, 1.85), (-0.55, 0.28, 2.1), (-0.2, 0.28, 2.15), (0.1, 0.28, 1.95), (0.1, 0.28, 1.5)], 0.055, 8)
    b.tube(GOLD, [(0.1, 0.02, 0.45), (0.1, -0.35, 0.45), (0.1, -0.42, 0.25)], 0.05, 8)
    valve(b, -0.55, -0.12, 0.45, 0.13, BRASS)
    lo, hi = 0.14, 0.36                         # hopper
    for i in range(4):
        with b.at(0.68, 0.28, 0, 90 * i):
            b.face(STEEL_, [(-lo, -lo, 0.75), (lo, -lo, 0.75), (hi, -hi, 1.3), (-hi, -hi, 1.3)])
            b.box(GOLD, (-hi - 0.02, -hi - 0.02, 1.27), (hi + 0.02, -hi + 0.02, 1.33))
            b.box(STEEL_, (-hi, -hi, 0.24), (-hi + 0.05, -hi + 0.05, 1.28))
    for _ in range(16):
        chunk(b, b.rnd.choice((STEEL_, DARK, GOLD)), (0.68 + b.rnd.uniform(-0.24, 0.24), 0.28 + b.rnd.uniform(-0.24, 0.24), 1.27), b.rnd.uniform(0.07, 0.12))
    b.tube(STEEL_, [(0.0, -0.45, 0), (0.0, -0.45, 0.22)], [0.17, 0.2], 10)
    b.tube(MEM, [(0.0, -0.45, 0.19), (0.0, -0.45, 0.2)], 0.17, 10, SEA)
    return b


def st_tannery():
    """A hide on its frame, a dye vat, rolled leather."""
    b = Build("st_tannery", 743)
    put(b, props.hide_rack(), 0.15, 0.35, 0, 0, 0.95)
    b.tube(WOOD, [(-0.62, -0.35, 0), (-0.62, -0.35, 0.62)], [0.36, 0.42], 12)
    for z in (0.12, 0.5):
        b.ring(GOLD, (-0.62, -0.35, z), (0, 0, 1), 0.43 if z > 0.3 else 0.4, 0.04, 12)
    b.tube(MEM, [(-0.62, -0.35, 0.6), (-0.62, -0.35, 0.625)], [0.37, 0.36], 12, (0.55, 0.3, 0.55))
    b.beam(WOOD, (-0.8, -0.3, 0.5), (-0.35, -0.5, 1.25), 0.04, 0.04)
    b.box(WOOD, (0.15, -0.65, 0), (0.95, -0.25, 0.4))
    b.box(GOLD, (0.13, -0.67, 0.36), (0.97, -0.23, 0.42), skip="zZ")
    for k, (y, z) in enumerate(((-0.55, 0.49), (-0.37, 0.49), (-0.46, 0.64))):
        b.tube(CLOTH, [(0.2, y, z), (0.9, y, z)], 0.085, 9, ((0.42, 0.24, 0.15), (0.30, 0.16, 0.13), PLUM_)[k])
        b.ring(GOLD, (0.55, y, z), (1, 0, 0), 0.095, 0.02, 9)
    return b


def st_loom():
    """Loom with a half-woven indigo cloth."""
    b = Build("st_loom", 744)
    for s in (-1, 1):
        for y in (-0.45, 0.45):
            b.box(WOOD, (s * 0.8 - 0.05, y - 0.05, 0), (s * 0.8 + 0.05, y + 0.05, 1.1 if y < 0 else 2.0))
            b.box(GOLD, (s * 0.8 - 0.065, y - 0.065, 0), (s * 0.8 + 0.065, y + 0.065, 0.12))
        b.box(WOOD, (s * 0.8 - 0.045, -0.45, 0.95), (s * 0.8 + 0.045, 0.45, 1.04))
        b.beam(WOOD, (s * 0.8, 0.45, 1.95), (s * 0.8, -0.1, 1.75), 0.07, 0.07)
        b.tube(GOLD, [(s * 0.8, 0.45, 2.0), (s * 0.8, 0.45, 2.1)], [0.06, 0.02], 7)
    for y, z, r in ((-0.45, 1.0, 0.075), (0.45, 1.0, 0.09), (-0.45, 0.4, 0.1)):
        b.tube(WOOD if r < 0.1 else CLOTH, [(-0.78, y, z), (0.78, y, z)], r, 9, WHITE if r < 0.1 else INDIGO)
    b.box(WOOD, (-0.85, 0.4, 1.9), (0.85, 0.5, 2.0))
    # Cloth, then bare warp.
    for k in range(6):
        t = INDIGO if k % 2 == 0 else ((0.75, 0.55, 0.2) if k == 3 else PLUM_)
        y0, y1 = -0.45 + 0.07 * k, -0.45 + 0.07 * (k + 1)
        q = [(-0.62, y0, 1.08), (0.62, y0, 1.08), (0.62, y1, 1.08), (-0.62, y1, 1.08)]
        b.face(CLOTH, q, t)
        b.face(CLOTH, [(x, y, z - 0.01) for x, y, z in q[::-1]], mul(t, 0.6))
    f = [(-0.62, -0.53, 0.45), (0.62, -0.53, 0.45), (0.62, -0.53, 1.03), (-0.62, -0.53, 1.03)]
    b.face(CLOTH, f, INDIGO)
    b.beam(CLOTH, (-0.62, -0.54, 0.62), (0.62, -0.54, 0.62), 0.01, 0.05, (0.75, 0.55, 0.2))
    for i in range(21):
        x = -0.6 + 0.06 * i
        b.beam(CLOTH, (x, -0.03, 1.08), (x, 0.42, 1.08 + (0.12 if i % 2 else 0.0)), 0.008, 0.008, CREAM_)
    for y in (0.08, 0.2):
        b.box(GOLD, (-0.68, y - 0.012, 1.3), (0.68, y + 0.012, 1.34))
        b.box(GOLD, (-0.68, y - 0.012, 0.88), (0.68, y + 0.012, 0.91))
        for s in (-1, 1):
            b.beam(CLOTH, (s * 0.5, y, 1.34), (s * 0.5, 0.0, 1.78), 0.01, 0.01, CREAM_)
    b.beam(WOOD, (-0.7, -0.02, 1.78), (0.7, -0.02, 1.78), 0.06, 0.06)
    for i, t in enumerate((INDIGO, PLUM_, (0.75, 0.55, 0.2), TEAL_)):     # bobbins
        b.cyl(CLOTH, -0.45 + 0.3 * i, 0.45, 2.0, 2.18, 0.06, sides=8, tint=t)
        b.cyl(GOLD, -0.45 + 0.3 * i, 0.45, 2.18, 2.22, 0.045, sides=8)
    return b


def st_gem_bench():
    """Gem cutter's table: wheel, eyeglass on an arm, stones sorted by colour."""
    b = Build("st_gem_bench", 745)
    table(b)
    with b.at(-0.5, 0.05, 0.9):
        b.tube(GOLD, [(0, 0, 0), (0, 0, 0.06), (0, 0, 0.1)], [0.26, 0.26, 0.08], 14)
        b.tube(STEEL_, [(0, 0, 0.12), (0, 0, 0.15)], 0.22, 18)
        b.beam(GOLD, (0.2, 0.2, 0), (0.2, 0.2, 0.35), 0.03, 0.03)
        b.beam(GOLD, (0.2, 0.2, 0.33), (0.05, 0.0, 0.2), 0.025, 0.025)
        shard(b, (0.05, 0.0, 0.2), (-0.2, -0.2, -1), 0.03, 0.09, VIOLET)
    with b.at(0.1, 0.2, 0.9):
        b.tube(GOLD, [(0, 0, 0), (0, 0, 0.04), (0, 0, 0.5)], [0.09, 0.03, 0.02], 8)
        b.beam(GOLD, (0, 0, 0.48), (0.05, -0.35, 0.42), 0.025, 0.025)
        b.ring(GOLD, (0.05, -0.42, 0.4), (0, 0.35, 1), 0.12, 0.025, 14)
        b.tube(MEM, [(0.05, -0.427, 0.38), (0.05, -0.413, 0.42)], [0.095, 0.05], 12)
    for i, t in enumerate(((1.0, 0.18, 0.2), AMBER, SEA, BLUE, VIOLET)):
        x = 0.28 + 0.12 * i
        b.box(WOOD, (x - 0.055, -0.3, 0.9), (x + 0.055, -0.06, 0.93))
        for k in range(4):
            shard(b, (x + b.rnd.uniform(-0.03, 0.03), -0.25 + 0.05 * k, 0.94), (b.rnd.uniform(-0.6, 0.6), b.rnd.uniform(-0.6, 0.6), 1), 0.02, 0.06, t)
    # Rough stones wait at the back.
    b.box(DARK, (-0.82, 0.42, 0), (0.82, 0.62, 1.0))
    b.box(GOLD, (-0.84, 0.4, 1.0), (0.84, 0.64, 1.06))
    for x, t, h in ((-0.6, VIOLET, 0.55), (-0.15, (1.0, 0.18, 0.2), 0.4), (0.25, SEA, 0.5), (0.62, BLUE, 0.65)):
        cluster(b, x, 0.52, 1.05, 4, h, 0.09, 0.7, t)
    return b


def st_engineering_bench():
    """Engineer's bench: vice, gun parts, gears on the board."""
    b = Build("st_engineering_bench", 746)
    table(b)
    b.box(WOOD, (-0.85, 0.36, 0.9), (0.85, 0.42, 1.95), grey(0.9))
    for z in (0.9, 1.92):
        b.box(GOLD, (-0.88, 0.33, z), (0.88, 0.45, z + 0.06))
    for x, z, r, t, m in ((-0.52, 1.5, 0.24, 14, GOLD), (-0.17, 1.33, 0.14, 9, STEEL_), (-0.12, 1.66, 0.17, 10, GOLD)):
        with frame(b, Matrix.Translation((x, 0.31, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")):
            gear(b, r, 0.05, t, 5, m)
    for i in range(4):                          # tools on hooks
        x = 0.2 + 0.17 * i
        b.beam(WOOD, (x, 0.33, 1.25), (x, 0.33, 1.48), 0.03, 0.03)
        b.beam(STEEL_, (x, 0.33, 1.48), (x, 0.33, 1.7), 0.02, 0.02)
        if i % 2:
            b.box(STEEL_, (x - 0.06, 0.31, 1.66), (x + 0.06, 0.35, 1.72))
        else:
            b.ring(STEEL_, (x, 0.33, 1.73), (0, 1, 0), 0.05, 0.02, 8)
    with b.at(-0.55, -0.22, 0.9):               # vice holding a barrel
        b.box(STEEL_, (-0.1, -0.08, 0), (0.1, 0.08, 0.1))
        for y in (-0.08, 0.04):
            b.box(STEEL_, (-0.1, y, 0.1), (0.1, y + 0.04, 0.24))
        b.tube(GOLD, [(0, -0.22, 0.12), (0, -0.08, 0.12)], 0.02, 6)
        b.beam(GOLD, (-0.08, -0.22, 0.12), (0.08, -0.22, 0.12), 0.015, 0.015)
        pipe(b, (-0.38, 0, 0.21), (0.36, 0, 0.21), 0.035, WHITE, STEEL_, 9, 0.3, False)
        b.ring(GOLD, (0.3, 0, 0.21), (1, 0, 0), 0.05, 0.02, 9)
    with b.at(0.25, -0.12, 0.9, 12):            # receiver, stock, scope
        b.box(STEEL_, (-0.16, -0.035, 0.0), (0.16, 0.035, 0.1))
        b.box(GOLD, (-0.06, -0.04, 0.02), (0.08, 0.04, 0.08))
        b.beam(WOOD, (0.16, 0, 0.05), (0.48, 0.0, 0.03), 0.05, 0.1)
        b.tube(GOLD, [(-0.12, 0, 0.14), (0.1, 0, 0.14)], 0.025, 8)
        b.tube(MEM, [(-0.125, 0, 0.14), (-0.12, 0, 0.14)], 0.022, 8)
    for k in range(6):
        b.cyl(GOLD, -0.12 + 0.05 * k, -0.3, 0.9, 0.98, 0.016, sides=6)
    jar(b, 0.72, -0.2, 0.9, 0.3, 0.07, AMBER)
    return b


def flask(b, x, y, z, r, tint, neck=0.12):
    b.tube(MEM, [(x, y, z), (x, y, z + r * 0.5), (x, y, z + r * 1.3), (x, y, z + r * 1.9)], [r * 0.7, r, r * 0.75, r * 0.28], 10, tint)
    b.cyl(MEM, x, y, z + r * 1.9, z + r * 1.9 + neck, r * 0.25, sides=8, tint=mul(tint, 0.5))
    b.cyl(GOLD, x, y, z + r * 1.9 + neck, z + r * 1.9 + neck + 0.03, r * 0.34, sides=8)


def st_laboratory():
    """Alchemist's table: a still over a burner, flasks, a rack of phials."""
    b = Build("st_laboratory", 747)
    table(b)
    green, red = (0.35, 1.0, 0.4), (1.0, 0.25, 0.25)
    with b.at(-0.45, 0.02, 0.9):
        for k in range(3):
            a = math.tau * k / 3 + 0.5
            b.beam(GOLD, (math.cos(a) * 0.2, math.sin(a) * 0.2, 0), (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.24), 0.02, 0.02)
        b.ring(GOLD, (0, 0, 0.24), (0, 0, 1), 0.16, 0.03, 12)
        b.tube(GOLD, [(0, 0, 0), (0, 0, 0.07)], [0.08, 0.05], 8)
        b.tube(MEM, [(0, 0, 0.07), (0, 0, 0.12), (0, 0, 0.22)], [0.03, 0.045, 0.004], 7, AMBER)
        flask(b, 0, 0, 0.25, 0.2, green, 0.1)
    b.tube(GOLD, [(-0.45, 0.02, 1.76), (-0.44, 0.02, 1.9), (-0.25, 0.02, 1.9), (0.0, 0.02, 1.62), (0.05, 0.02, 1.45)], [0.05, 0.045, 0.035, 0.03, 0.03], 8)
    for k in range(5):                          # condenser coil
        b.ring(GOLD, (0.06, 0.02, 1.2 + 0.06 * k), (0, 0, 1), 0.1, 0.02, 12)
    b.cyl(STEEL_, 0.06, 0.02, 0.9, 1.5, 0.018, sides=6)
    flask(b, 0.35, 0.12, 0.9, 0.12, red)
    flask(b, 0.62, 0.05, 0.9, 0.15, BLUE)
    flask(b, 0.45, -0.2, 0.9, 0.08, AMBER, 0.06)
    b.box(WOOD, (-0.2, -0.32, 0.9), (0.24, -0.22, 0.94))
    b.box(WOOD, (-0.2, -0.32, 1.02), (0.24, -0.22, 1.045))
    for k in range(5):
        b.cyl(MEM, -0.15 + 0.085 * k, -0.27, 0.94, 1.12, 0.022, sides=6, tint=(green, red, BLUE, VIOLET, AMBER)[k])
    b.box(WOOD, (-0.85, 0.36, 0.9), (0.85, 0.4, 1.7), grey(0.7))
    for z in (1.4, 1.68):
        b.box(WOOD, (-0.85, 0.2, z), (0.85, 0.4, z + 0.035))
        b.box(GOLD, (-0.85, 0.19, z), (0.85, 0.2, z + 0.035), skip="Y")
    for k in range(6):
        jar(b, 0.18 + 0.12 * k, 0.3, 1.435, 0.2, 0.045, HUES[k])
        jar(b, -0.74 + 0.29 * k, 0.3, 1.715, 0.26, 0.07, HUES[6 - k])
    return b


def st_salvage_station():
    """Breaker's press: two toothed rollers over a bin of broken gear."""
    b = Build("st_salvage_station", 748)
    for s in (-1, 1):
        b.box(DARK, (s * 0.75 - 0.13, -0.28, 0), (s * 0.75 + 0.13, 0.42, 1.55))
        b.box(GOLD, (s * 0.75 - 0.15, -0.3, 1.5), (s * 0.75 + 0.15, 0.44, 1.6))
        b.box(GOLD, (s * 0.75 - 0.15, -0.3, 0), (s * 0.75 + 0.15, 0.44, 0.1))
    for y in (-0.1, 0.28):
        b.tube(STEEL_, [(-0.62, y, 1.15), (0.62, y, 1.15)], 0.13, 12)
        for k in range(7):
            with frame(b, Matrix.Translation((-0.54 + 0.18 * k, y, 1.15)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(0.2 * k, 4, "Z")):
                b.tube(STEEL_, [(0, 0, -0.035), (0, 0, 0.035)], 0.19, 6)
    with frame(b, Matrix.Translation((0.92, 0.09, 1.15)) @ Matrix.Rotation(math.pi / 2, 4, "Y")):
        gear(b, 0.34, 0.07, 16, 6, GOLD)
    with frame(b, Matrix.Translation((0.92, 0.09, 0.68)) @ Matrix.Rotation(math.pi / 2, 4, "Y")):
        gear(b, 0.18, 0.07, 9, 4, STEEL_)
    for q in ([(-0.62, -0.25, 1.35), (0.62, -0.25, 1.35), (0.62, -0.5, 1.8), (-0.62, -0.5, 1.8)], [(0.62, 0.42, 1.35), (-0.62, 0.42, 1.35), (-0.62, 0.62, 1.8), (0.62, 0.62, 1.8)]):
        b.face(STEEL_, q)
        b.face(STEEL_, q[::-1], grey(0.6))
        b.beam(GOLD, q[2], q[3], 0.05, 0.05)
    b.box(WOOD, (-0.58, -0.6, 0.0), (0.58, 0.3, 0.5), skip="Z")
    b.box(GOLD, (-0.6, -0.62, 0.45), (0.6, 0.32, 0.51), skip="zZ")
    b.box(DARK, (-0.56, -0.58, 0.36), (0.56, 0.28, 0.4), grey(0.35))
    for _ in range(26):
        p = (b.rnd.uniform(-0.48, 0.48), b.rnd.uniform(-0.5, 0.2), b.rnd.uniform(0.4, 0.5))
        k = b.rnd.random()
        with b.at(*p, b.rnd.uniform(0, 360), b.rnd.uniform(-50, 50)):
            if k < 0.35:
                b.beam(b.rnd.choice((STEEL_, GOLD)), (-0.13, 0, 0), (0.13, 0, 0.02), 0.035, 0.012)
            elif k < 0.6:
                gear(b, 0.09, 0.025, 8, 3, b.rnd.choice((STEEL_, GOLD)))
            else:
                chunk(b, b.rnd.choice((STEEL_, GOLD)), (0, 0, 0), 0.06, WHITE, 0.4)
    return b


def st_extractor():
    """Draws a property out of an item: a tall glass cylinder between gold jaws, a pump beside it."""
    b = Build("st_extractor", 749)
    green = (0.35, 1.0, 0.4)
    b.cyl(DARK, 0, 0.15, 0, 0.45, 0.62, 0.56, 12)
    b.ring(GOLD, (0, 0.15, 0.46), (0, 0, 1), 0.6, 0.1, 16)
    b.cyl(MEM, 0, 0.15, 0.48, 1.75, 0.4, sides=16, tint=green)
    b.ring(GOLD, (0, 0.15, 1.1), (0, 0, 1), 0.43, 0.04, 16)
    for k in range(6):
        a = math.tau * k / 6
        b.cyl(GOLD, math.cos(a) * 0.44, 0.15 + math.sin(a) * 0.44, 0.48, 1.75, 0.022, sides=5)
    b.tube(GOLD, [(0, 0.15, 1.73), (0, 0.15, 1.85), (0, 0.15, 2.0), (0, 0.15, 2.25)], [0.5, 0.5, 0.3, 0.12], 16)
    b.tube(GOLD, [(0, 0.15, 2.2), (0.3, 0.15, 2.4), (0.72, 0.15, 2.15), (0.78, 0.15, 1.1)], 0.055, 8)
    b.tube(STEEL_, [(0.78, 0.15, 0), (0.78, 0.15, 1.1)], 0.18, 12)
    for z in (0.12, 0.6, 1.05):
        b.ring(GOLD, (0.78, 0.15, z), (0, 0, 1), 0.21, 0.05, 12)
    b.gauge(0.78, -0.03, 0.82, 0.1)
    with b.at(-0.72, -0.05):                    # tray for the item, phials for what comes out
        b.box(WOOD, (-0.22, -0.3, 0), (0.22, 0.3, 0.72))
        b.box(GOLD, (-0.24, -0.32, 0.68), (0.24, 0.32, 0.74))
        for k in range(3):
            jar(b, -0.02, -0.18 + 0.18 * k, 0.74, 0.28, 0.065, (green, VIOLET, BLUE)[k])
    b.box(GOLD, (-0.16, -0.5, 0.2), (0.16, -0.38, 0.32))
    b.light("memory", 0, -0.6, 1.2, 4)
    return b


# ---------------------------------------------------------------- ground for what floats in the void

def nx_island():
    """A torn-off piece of land, 10 m across its top (z 0): turf, earth, hanging rock with memory in it."""
    b = Build("nx_island", 750)
    n, rows = 26, []
    seed = Vector((3.1, 7.7, 1.3))
    for k, (r, z) in enumerate(((0.0, 0.0), (2.6, 0.0), (4.4, -0.02), (5.0, -0.25), (4.7, -0.9), (3.8, -1.9), (2.7, -3.3), (1.7, -4.8), (0.8, -6.3), (0.0, -7.6))):
        row = []
        for i in range(n):
            a = math.tau * (i + 0.5 * (k % 2)) / n
            d = Vector((math.cos(a), math.sin(a), 0))
            w = 1 + 0.2 * noise.noise(d * 1.6 + seed) + (0.24 * noise.noise(d * 3.0 + seed * 2 + UP * z * 0.6) if k > 3 else 0)
            row.append(d * r * w + UP * (z + (0.7 * noise.noise(d * 2.2 + UP * z + seed) if 3 < k < 9 else 0)))
        rows.append(row)
    for k, (p, q) in enumerate(zip(rows, rows[1:])):
        mat = "turf" if k < 3 else DARK
        for i in range(n):
            j = (i + 1) % n
            t = grey(b.rnd.uniform(0.8, 1.0)) if k >= 3 else b.tone((0.16, 0.30, 0.20), 0.18)
            m = CLOTH if mat == "turf" else DARK
            tri = [[p[i], q[i], q[j]], [p[i], q[j], p[j]]] if k % 2 else [[p[i], q[i], p[j]], [p[j], q[i], q[j]]]
            for f in tri:
                b.face(m, f, t)
    for _ in range(11):
        a, z = b.rnd.uniform(0, math.tau), b.rnd.uniform(-4.5, -1.2)
        r = 4.3 * (1 + z / 7.0)
        d = Vector((math.cos(a), math.sin(a), 0))
        shard(b, d * r * 0.85 + UP * z, d * 0.8 - UP, b.rnd.uniform(0.2, 0.4), b.rnd.uniform(1.0, 2.0))
    return b


NEXUS = {f.__name__: f for f in (nx_engine, nx_fragment, nx_core, nx_gimbal, nx_focus, nx_socket, nx_escapement, nx_lamp, nx_gate, nx_portal, nx_clock, nx_colonnade, nx_archive, nx_column, nx_mooring,
                                 nx_crystal_a, nx_crystal_b, nx_crystal_small, nx_gear_shop, nx_exchange, nx_lens_bench, nx_lenscrafter, nx_reader, nx_tome, nx_catalogue,
                                 nx_stash, nx_recombiner, nx_splitter, nx_shaftworks, nx_island, st_forge, st_smelter, st_refinery, st_tannery, st_loom, st_gem_bench,
                                 st_engineering_bench, st_laboratory, st_salvage_station, st_extractor)}

if __name__ == "__main__":
    export(NEXUS, lambda name: "memory", 1.4)
