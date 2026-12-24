"""Shipwrecks and what they leave on the beach: a steamer's bow, the ribs of an old timber ship,
a stove-in rowing boat, washed-up cargo, driftwood.

  blender -b --factory-startup --python tools/blender/build_wrecks.py -- [name ...]

Writes assets/models/doodads/sites/ (solid) and planks to doodads/props/. Same parts and materials as
Trevinstir's ships, so the wrecks look like boats that once docked there. Bows point +X.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from town_kit import *  # noqa: E402,F403
from mathutils import noise  # noqa: E402

OLD = (0.84, 0.8, 0.74)        # sun-bleached timber
WET = (0.36, 0.42, 0.24)       # weed and slime near the ground


@contextmanager
def lying(b, x=0.0, y=0.0, z=0.0, turn=0.0, heel=0.0, pitch=0.0):
    """Frame for a hull: turned, then bow up by pitch, then heeled over (degrees)."""
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Rotation(math.radians(-pitch), 4, "Y") @ Matrix.Rotation(math.radians(heel), 4, "X")
    b.stack.append(b.stack[-1] @ m)
    yield
    b.stack.pop()


def slimed(b, p, tint, reach=0.9):
    """Greener and darker where a point stands near the ground."""
    z = (b.stack[-1] @ Vector(p)).z
    k = max(0.0, min(1.0, 1 - z / reach)) * 0.8
    return tuple(c * (1 - k) + w * k for c, w in zip(tint, WET))


def slab(b, mat, out, inn, tint, inner, edges, along):
    """A hull plank: outer face, inner face, and the sides that show (0 low, 1 far, 2 high, 3 near)."""
    t = b.tone(tint, 0.14)
    off = (b.rnd.random(), b.rnd.random())
    b.face(mat, out, [slimed(b, p, t) for p in out], along, off=off)
    b.face(mat, inn[::-1], [slimed(b, p, tuple(c * inner for c in t)) for p in inn[::-1]], along, off=off)
    for e in edges:
        j = (e + 1) % 4
        b.face(mat, [out[j], out[e], inn[e], inn[j]], tuple(c * 0.75 for c in t))


def shell(b, at, ns, ng, thick, gone, look, spring=0.0):
    """Both sides of a hull. at(s, g) -> point on the starboard side (y < 0): s stern to bow, g keel to rail.
    gone(side, i, j): this plank is missing. look(j, side) -> (material, tint, inner shade)."""
    for side in (1, -1):
        def p(s, g, inset=0.0):
            q = Vector(at(min(1, max(0, s)), g))
            q.y = min(0.0, q.y + inset)
            return Vector((q.x, q.y * side, q.z))
        have = {(i, j) for i in range(ns) for j in range(ng) if not gone(side, i, j)}
        for i, j in have:
            s0, s1, g0, g1 = i / ns, (i + 1) / ns, j / ng, (j + 1) / ng
            loose = b.rnd.uniform(0, spring) if (i - 1, j) not in have else 0.0
            c = [(s0, g0, loose), (s1, g0, 0), (s1, g1, 0), (s0, g1, loose)]
            out = [p(s, g) + Vector((0, -side * l, 0)) for s, g, l in c]
            inn = [p(s, g, thick) + Vector((0, -side * l, 0)) for s, g, l in c]
            edges = [k for k, n in enumerate(((i, j - 1), (i + 1, j), (i, j + 1), (i - 1, j))) if n not in have]
            if side < 0:
                out, inn = out[::-1], inn[::-1]
                edges = [(2 - k) % 4 for k in edges]
            m, tint, inner = look(j, side)
            slab(b, m, out, inn, tint, inner, edges, p(s1, g0) - p(s0, g0))


def rib(b, mat, at, s, side, size, tint, top=1.0, inset=0.1, steps=6):
    pts = []
    for k in range(steps + 1):
        q = Vector(at(s, top * k / steps))
        q.y = min(-0.02, q.y + inset)
        pts.append(Vector((q.x, q.y * side, q.z)))
    for p, q in zip(pts, pts[1:]):
        b.beam(mat, p, q + (q - p) * 0.04, size, size, slimed(b, (p + q) / 2, tint))
    return pts


# ---------------------------------------------------------------- the steamer

def wreck_bow():
    """The fore end of an iron steamer, broken off short, heeled over in the sand."""
    b = Build("wreck_bow", 71)
    L, H, W = 8.2, 4.4, 2.35
    rnd = b.rnd

    def at(s, g):
        fine = 1 - s ** 2.6
        w = W * fine * g ** (0.32 + 1.1 * s) * (1 + 0.16 * s * g)
        return (L * s + 0.95 * g * s ** 3 - 3.6, -w, H * g * (1 + 0.22 * s * s) + 0.35 * s ** 4 * (1 - g))
    torn = [rnd.uniform(0.0, 3.2) for _ in range(8)]
    holes = {(1, 4, 3), (1, 5, 3), (1, 5, 4), (1, 3, 5), (-1, 4, 2), (-1, 6, 4), (-1, 3, 4), (-1, 4, 4)}

    def gone(side, i, j):
        return i < torn[(j * 3 + (side > 0) * 5) % 8] * (0.5 + 0.1 * j) or (side, i, j) in holes

    def look(j, side):
        if j < 2:
            return "rustplate", (0.72, 0.42, 0.34), 0.5
        if j == 7:
            return "rustplate", (0.95, 0.88, 0.78), 0.55
        return "rustplate", (0.62, 0.6, 0.6), 0.5
    with lying(b, 0, 0, -0.75, 0, 17, 5):
        shell(b, at, 11, 8, 0.07, gone, look)
        for k in range(9):
            s = 0.03 + 0.1 * k
            for side in (1, -1):
                rib(b, "metal", at, s, side, 0.13, RUSTED, 1.0 if k > 1 else rnd.uniform(0.5, 0.85), 0.14)
            if k % 2 == 0 and k > 0:
                x, y, z = at(s, 0.9)
                b.beam("metal", (x, y + 0.1, z), (x, -y - 0.1, z), 0.14, 0.2, RUSTED)
        b.beam("metal", at(0, 0), at(1, 0), 0.26, 0.3, RUSTED)
        stem = [Vector(at(1.0, g / 6)) for g in range(7)]
        for p, q in zip(stem, stem[1:]):
            b.beam("metal", p, q + (q - p) * 0.05, 0.2, 0.26, RUSTED)
        # What is left of the deck, and the rail.
        for k in range(26):
            y = -2.1 + 4.2 * (k + 0.5) / 26
            far = max((s / 40 for s in range(41) if -at(s / 40, 0.93)[1] > abs(y) + 0.1), default=0)
            near = 0.42 + 0.22 * noise.noise(Vector((k * 0.45, 3, 0))) + rnd.uniform(0, 0.12)
            if far - near > 0.06 and rnd.random() > 0.12:
                p, q = at(near, 0.93), at(far, 0.93)
                b.beam("bleached", (p[0], y, p[2]), (q[0], y, q[2]), 0.15, 0.05, OLD)
        for side in (1, -1):
            rail = []
            for k in range(5, 11):
                x, y, z = at(k / 10.5, 1.0)
                lean = rnd.uniform(-0.06, 0.06)
                if (side, k) not in ((1, 7), (-1, 6)):
                    b.beam("metal", (x, y * side, z - 0.05), (x + lean, y * side, z + 0.85), 0.05, 0.05, RUSTED)
                rail.append((x + lean, y * side, z + 0.85 - (0.4 if (side, k) in ((1, 7), (-1, 6)) else 0)))
            b.tube("metal", rail, 0.03, 5, RUSTED)
        # Winch, hawse pipes and a stump of mast.
        x, _, z = at(0.72, 0.93)
        b.box("metal", (x - 0.35, -0.5, z), (x + 0.35, 0.5, z + 0.28), RUSTED)
        b.tube("metal", [(x, -0.65, z + 0.5), (x, 0.65, z + 0.5)], 0.22, 10, RUSTED)
        x, _, z = at(0.5, 0.93)
        b.tube("bleached", [(x, 0, z - 0.6), (x - 0.1, 0.05, z + 1.5), (x - 0.18, 0.1, z + 2.1)], [0.2, 0.18, 0.12], 9, OLD)
        for side in (1, -1):
            x, y, z = at(0.86, 0.72)
            b.ring("metal", (x, (y - 0.04) * side, z), (0.35, -side, 0.1), 0.24, 0.09, 12, RUSTED)
    # The anchor chain, down from the low side into the sand.
    way = [Vector(p) for p in ((3.55, -1.35, 2.2), (3.72, -1.8, 1.3), (3.95, -2.2, 0.55), (4.25, -2.6, 0.14), (4.75, -3.0, 0.05), (5.1, -3.5, -0.04))]
    for p, q in zip(way, way[1:]):
        n = max(1, round((q - p).length / 0.19))
        for k in range(n):
            d = (q - p).normalized()
            flat = d.orthogonal().normalized()
            b.ring("metal", p.lerp(q, k / n), flat if k % 2 else d.cross(flat), 0.13, 0.042, 6, RUSTED)
    for x, y, a, l in ((-4.2, 1.6, 30, 1.2), (-4.6, -0.9, 100, 0.9), (-3.0, -2.9, 160, 1.4)):
        with b.at(x, y, 0.0, a, rnd.uniform(8, 20)):
            b.box("rustplate", (-l / 2, -0.4, -0.02), (l / 2, 0.4, 0.05), (0.66, 0.55, 0.5))
    return b


# ---------------------------------------------------------------- the timber ship

def wreck_ribs():
    """An old wooden ship picked clean: keel, stem and ribs, a few planks still on."""
    b = Build("wreck_ribs", 83)
    L, H, W = 9.6, 3.1, 1.95
    rnd = b.rnd

    def at(s, g):
        c = 2 * s - 1
        fine = 1 - abs(c) ** 2.8
        return (L * c / 2 + (0.6 * g if s > 0.94 else 0), -W * fine * g ** (0.42 + 0.5 * abs(c)) * (1 - 0.1 * max(0, g - 0.8) * 5), H * g * (1 + 0.32 * c * c) + 0.7 * abs(c) ** 5 * (1 - g))
    keep = {(side, i, j) for side in (1, -1) for i in range(1, 13) for j in range(7) if j < 2.2 + 1.7 * noise.noise(Vector((i * 0.42, side * 3.0, 1.5))) + (0.8 if side > 0 else 0) and rnd.random() > 0.16}
    keep |= {(1, i, 5) for i in range(6, 11)} | {(1, i, 4) for i in range(8, 11)}
    with lying(b, 0, 0, -0.62, 0, 11, 2):
        shell(b, at, 14, 8, 0.07, lambda side, i, j: (side, i, j) not in keep, lambda j, side: ("bleached", OLD, 0.7), 0.14)
        for k in range(13):
            s = 0.06 + 0.88 * k / 12
            for side in (1, -1):
                top = rnd.uniform(0.72, 1.0) if rnd.random() > 0.3 else rnd.uniform(0.35, 0.6)
                pts = rib(b, "bleached", at, s, side, 0.17, OLD, top, 0.12, 7)
                end, d = pts[-1], (pts[-1] - pts[-2]).normalized()
                b.tube("bleached", [end - d * 0.05, end + d * rnd.uniform(0.12, 0.32)], [0.1, 0.02], 4, OLD)
            if 0 < k < 12:
                x, y, z = at(s, 0.13)
                b.beam("bleached", (x, y * 0.95, z), (x, -y * 0.95, z), 0.16, 0.16, slimed(b, (x, 0, z), OLD))
        keel = [Vector(at(k / 12, 0)) for k in range(13)]
        for p, q in zip(keel, keel[1:]):
            b.beam("bleached", p, q, 0.26, 0.32, slimed(b, p, OLD))
        stem = [Vector(at(1, 0)), Vector((L / 2 + 0.35, 0, 1.8)), Vector((L / 2 + 0.6, 0, 3.0)), Vector((L / 2 + 1.0, 0, 4.2))]
        for p, q in zip(stem, stem[1:]):
            b.beam("bleached", p, q + (q - p) * 0.05, 0.24, 0.34, OLD)
        b.beam("bleached", at(0, 0), (-L / 2 - 0.25, 0, 3.4), 0.24, 0.32, OLD)
        # The mast, snapped and lying over the side with a rag of rigging.
        b.tube("bleached", [(0.6, 0, 0.35), (0.62, 0.02, 1.9)], [0.21, 0.19], 9, OLD)
        b.tube("bleached", [(0.75, 0.15, 2.25), (-0.4, 2.1, 1.75), (-1.5, 4.1, 1.05)], [0.18, 0.15, 0.1], 9, OLD)
        b.beam("bleached", (-1.6, 2.5, 1.55), (0.6, 3.6, 1.1), 0.12, 0.12, OLD)
    for k in range(6):
        with b.at(rnd.uniform(-4, 4), rnd.choice((-1, 1)) * rnd.uniform(2.1, 3.0), 0.0, rnd.uniform(0, 180), rnd.uniform(-6, 6)):
            l = rnd.uniform(0.8, 1.7)
            b.box("bleached", (-l / 2, -0.12, -0.03), (l / 2, 0.12, 0.05), OLD)
    return b


# ---------------------------------------------------------------- the small things

def rowboat_at(s, g):
    c = 2 * s - 1
    w = 0.86 * (1 - max(0.0, c) ** 2.4) * (1 - 0.36 * max(0.0, -c) ** 2)
    return (2.3 * c + 0.25 * g * max(0, c) ** 3, -w * g ** 0.5, 0.72 * g * (1 + 0.3 * c * c) + 0.14 * max(0, c) ** 4 * (1 - g))


def wreck_boat():
    """A rowing boat with its side stove in, half full of sand."""
    b = Build("wreck_boat", 91)
    holes = {(-1, 5, 2), (-1, 6, 2), (-1, 5, 3), (-1, 6, 3), (-1, 7, 3), (-1, 6, 4), (-1, 5, 4), (-1, 5, 1), (1, 9, 4), (1, 2, 1), (1, 8, 4)}
    paint = (0.45, 0.72, 0.76)
    with lying(b, 0, 0, -0.1, 0, -24, 4):
        shell(b, rowboat_at, 12, 5, 0.035, lambda side, i, j: (side, i, j) in holes,
              lambda j, side: ("bleached", paint if j > 2 else OLD, 0.8), 0.07)
        for k in range(1, 10):
            for side in (1, -1):
                rib(b, "bleached", rowboat_at, 0.04 + k * 0.095, side, 0.05, OLD, 0.97, 0.05, 5)
        e = [Vector(rowboat_at(0, g / 4)) for g in range(5)]
        b.face("bleached", e + [Vector((p.x, -p.y, p.z)) for p in e[:0:-1]], OLD, (0, 1, 0))
        b.face("bleached", [p + Vector((0.05, 0, 0)) for p in (e + [Vector((p.x, -p.y, p.z)) for p in e[:0:-1]])[::-1]], tuple(c * 0.7 for c in OLD), (0, 1, 0))
        b.beam("bleached", rowboat_at(0, 0), rowboat_at(1, 0), 0.08, 0.1, OLD)
        b.beam("bleached", rowboat_at(1, 0), Vector(rowboat_at(1, 1)) + Vector((0.03, 0, 0.1)), 0.08, 0.1, OLD)
        for side in (1, -1):
            pts = [Vector(rowboat_at(k / 10, 1)) for k in range(11)]
            for i, (p, q) in enumerate(zip(pts, pts[1:])):
                if not (side < 0 and i in (4, 5)):
                    b.beam("bleached", (p.x, p.y * side, p.z), (q.x, q.y * side, q.z), 0.08, 0.05, paint)
        for s, whole in ((0.25, True), (0.5, False), (0.72, True)):
            x, y, z = rowboat_at(s, 0.72)
            b.box("bleached", (x - 0.12, y, z), (x + 0.12, -y if whole else y * 0.1, z + 0.04), OLD)
    # Sand drifted into the low side, an oar against the rail.
    b.beam("bleached", (-1.9, 1.5, 0.03), (0.35, 0.55, 0.62), 0.05, 0.05, OLD)
    with b.at(-2.15, 1.6, -0.02, -23, 0):
        b.box("bleached", (-0.32, -0.08, 0.0), (0.32, 0.08, 0.035), OLD)
    return b


def cask(b, r, h, tint):
    """A barrel standing on z 0."""
    b.tube("bleached", [(0, 0, 0.0), (0, 0, h * 0.25), (0, 0, h * 0.5), (0, 0, h * 0.75), (0, 0, h)], [r * 0.8, r * 0.95, r, r * 0.95, r * 0.8], 12, tint)
    for z, k in ((0.08, 0.86), (0.32, 0.985), (0.68, 0.985), (0.92, 0.86)):
        b.tube("metal", [(0, 0, h * z - 0.025), (0, 0, h * z + 0.025)], r * k + 0.012, 12, RUSTED, cap=False)


def crate(b, s, tint):
    b.box("plank", (-s / 2, -s / 2, 0), (s / 2, s / 2, s), tint)
    e = 0.05
    for x in (-1, 1):
        for y in (-1, 1):
            b.beam("bleached", (x * s / 2, y * s / 2, -0.01), (x * s / 2, y * s / 2, s + 0.01), 0.09, 0.09, tint)
        for z in (e, s - e):
            b.beam("bleached", (x * s / 2, -s / 2, z), (x * s / 2, s / 2, z), 0.07, 0.09, tint)
            b.beam("bleached", (-s / 2, x * s / 2, z), (s / 2, x * s / 2, z), 0.07, 0.09, tint)


def wreck_cargo():
    """Cargo the tide brought in: casks, crates, a coil of rope, glass net floats."""
    b = Build("wreck_cargo", 97)
    with b.at(-0.7, 0.25, -0.12, 20, 12):
        crate(b, 0.95, OLD)
    with b.at(0.45, 0.65, -0.2, 65, -9):
        crate(b, 0.7, (0.75, 0.66, 0.55))
    with b.at(0.55, -0.3, 0.22, 15, 88):
        cask(b, 0.34, 0.95, (0.8, 0.62, 0.45))
    with b.at(-0.65, -0.85, -0.22, 0, 14):
        cask(b, 0.33, 0.9, OLD)
    for k in range(3):
        b.tube("sack", [(1.35 + (0.3 - 0.03 * k) * math.cos(a), 0.35 + (0.3 - 0.03 * k) * math.sin(a), 0.05 + 0.08 * k) for a in (math.tau * i / 14 for i in range(15))], 0.042, 5, (0.85, 0.74, 0.55), cap=False)
    for x, y, r, t in ((0.1, -1.15, 0.13, (0.25, 0.75, 0.65)), (0.36, -1.3, 0.1, (0.3, 0.6, 0.75)), (-0.02, -1.42, 0.09, (0.25, 0.75, 0.65))):
        n = 6
        b.tube("metal", [(x, y, r * (1 - math.cos(math.pi * i / n)) - 0.02) for i in range(n + 1)], [max(0.004, r * math.sin(math.pi * i / n)) for i in range(n + 1)], 10, t, cap=False)
    return b


def driftwood():
    """A bleached trunk with its root plate, and a second bough across it."""
    b = Build("driftwood", 101)
    rnd = b.rnd
    pale = (1.0, 0.97, 0.92)
    b.tube("bleached", [(-1.9, 0.0, 0.36), (-0.9, 0.12, 0.34), (0.2, 0.05, 0.28), (1.2, -0.15, 0.22), (2.1, -0.2, 0.24), (2.7, -0.05, 0.36)], [0.36, 0.3, 0.27, 0.22, 0.15, 0.03], 11, pale)
    for k in range(9):
        a = math.tau * k / 9 + rnd.uniform(-0.2, 0.2)
        out = Vector((0, math.cos(a), math.sin(a)))
        r = rnd.uniform(0.55, 0.95)
        p = Vector((-1.8, 0, 0.36))
        pts = [p + out * 0.12, p + out * r * 0.5 + Vector((-0.22, 0, 0)), p + out * r + Vector((-0.3 - rnd.uniform(0, 0.3), 0, rnd.uniform(-0.1, 0.15)))]
        b.tube("bleached", pts, [0.17, 0.1, 0.02], 6, pale)
    for x, d, l in ((0.3, (0.35, 0.75, 0.6), 1.1), (1.1, (0.5, -0.6, 0.75), 0.9), (-0.5, (0.3, -0.85, 0.45), 0.6)):
        p, d = Vector((x, 0, 0.28)), Vector(d).normalized()
        b.tube("bleached", [p, p + d * l * 0.55, p + d * l + Vector((0.12, 0, -0.05))], [0.12, 0.08, 0.02], 7, pale)
    b.tube("bleached", [(-0.6, -1.15, 0.05), (0.1, -0.4, 0.42), (0.6, 0.5, 0.62), (0.7, 1.1, 0.5)], [0.1, 0.09, 0.07, 0.02], 7, pale)
    return b


def flotsam():
    """Loose planks and a broken spar, flat enough to walk over."""
    b = Build("flotsam", 103)
    rnd = b.rnd
    for x, y, a, l, w in ((0, 0, 12, 1.9, 0.24), (0.3, 0.32, 25, 1.5, 0.2), (-0.3, -0.4, -30, 1.2, 0.22), (0.75, -0.35, 80, 0.9, 0.2), (-0.8, 0.35, 105, 1.0, 0.18)):
        with b.at(x, y, 0.02 + rnd.uniform(0, 0.05), a, rnd.uniform(-5, 5)):
            t = b.tone(OLD if rnd.random() > 0.3 else (0.45, 0.72, 0.76))
            lo, hi = -l / 2, l / 2
            # Snapped at one end.
            top = [(lo, -w / 2, 0.05), (hi, -w / 2, 0.05), (hi + 0.16, -w * 0.1, 0.05), (hi + 0.02, w * 0.15, 0.05), (hi + 0.2, w / 2, 0.05), (lo, w / 2, 0.05)]
            b.face("bleached", top, t, (1, 0, 0))
            for p, q in zip(top, top[1:] + top[:1]):
                b.face("bleached", [(p[0], p[1], -0.03), (q[0], q[1], -0.03), q, p], tuple(c * 0.75 for c in t), (1, 0, 0))
    b.tube("bleached", [(-1.0, -0.75, 0.05), (0.9, -0.95, 0.07)], [0.07, 0.05], 7, OLD)
    return b


SITES = [wreck_bow, wreck_ribs, wreck_boat, wreck_cargo, driftwood]
if __name__ == "__main__":
    export({f.__name__: f for f in SITES + [flotsam]}, lambda name: "props" if name == "flotsam" else "sites")
