"""The one-handed sword models, one per moveset: Shortsword (guard), Gladius (low), Saber (rapid), Katana (iaijutsu),
Rapier (thrust), Estoc (readied parry).

Run headless, one process per name, with the options of build_greatswords.py, whose shaders, geometry and bake this uses:
    blender -b --factory-startup --python tools/blender/build_swords.py -- <name> [--review <dir>] [--draft] [--views hilt,tip]
Single-edged blades cut toward +X (the strike side) and curve toward -X.
"""
import math
import os
import sys
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_greatswords as gs
from build_greatswords import (BRASS, EDGE, IRON, STEEL, Nodes, Sword, at, bolt, curve, flip, lathe, lerps, loft, metal, on_face,
                               prism, rivet, station, sweep, torus, tower, wrapped)

DARK_FULLER = {**STEEL, "base": (0.17, 0.175, 0.19), "stain": (0.09, 0.083, 0.08), "rough": 0.42}
SILVER = dict(base=(0.56, 0.55, 0.52), stain=(0.2, 0.18, 0.16), bright=(0.93, 0.92, 0.89), rough=0.3, metallic=0.6, brush=0.4)


# --- shaders the greatswords had no use for ---

def carved(name, base, dark, light, rings, stretch, rough):
    """Wood or bone: long grain, darker pores, worn high spots. rings: how strongly the grain bands show."""
    n = Nodes(name)
    band = n.noise(70, 4, stretch, 2.0)
    line = n.math("ABSOLUTE", n.math("SINE", n.math("MULTIPLY", band, 38.0)))
    pore = n.step(0.62, 0.72, n.noise(420, 2, stretch, 6.0))
    col = n.mix(n.math("MULTIPLY", line, rings), base, dark)
    col = n.mix(n.math("MULTIPLY", n.step(0.4, 0.7, n.noise(30, 3, offset=4.0)), 0.5), col, light)
    col = n.mix(n.math("MULTIPLY", pore, 0.6), col, dark)
    col = n.mix(n.math("MULTIPLY", n.edges(0.002), 0.6), col, light)
    col = n.mix(1.0, col, n.mix(n.step(0.1, 0.9, n.ao(0.012)), (0.3, 0.25, 0.22), (1, 1, 1)), "MULTIPLY")
    return n.done(col, n.math("ADD", rough, n.math("MULTIPLY", line, 0.12)), 0.0, n.math("SUBTRACT", 0.0, n.math("ADD", n.math("MULTIPLY", line, rings * 0.4), pore)), 0.0004)


def corded(name, cloth, skin, pitch):
    """Katana grip: flat cord crossed over pale ray skin, a diamond window on each face."""
    n = Nodes(name)
    turn = n.math("DIVIDE", n.math("ARCTAN2", n.y, n.x), 2 * math.pi)
    up = n.math("DIVIDE", n.z, pitch)
    a, b = (n.math("ABSOLUTE", n.math("SUBTRACT", n.math("FRACT", v), 0.5))
            for v in (n.math("ADD", up, turn), n.math("ADD", n.math("SUBTRACT", up, turn), 0.5)))
    window = n.math("SUBTRACT", 1.0, n.step(0.2, 0.235, n.math("MAXIMUM", a, b)))
    nubs = n.step(0.45, 0.65, n.noise(900, 1, offset=3.0))
    weave = n.math("ABSOLUTE", n.math("SINE", n.math("MULTIPLY", n.math("ADD", a, b), 75.0)))
    cord = n.mix(weave, tuple(c * 0.45 for c in cloth), cloth)
    cord = n.mix(n.math("MULTIPLY", n.step(0.45, 0.75, n.noise(60, 4, offset=5.0)), 0.5), cord, tuple(min(1.0, c * 2.0 + 0.015) for c in cloth))
    rim = n.math("MULTIPLY", n.step(0.15, 0.225, n.math("MAXIMUM", a, b)), window)
    col = n.mix(window, cord, n.mix(nubs, tuple(c * 0.55 for c in skin), skin))
    col = n.mix(n.math("MULTIPLY", rim, 0.8), col, (0.012, 0.01, 0.01))
    # Where one cord dives under the other.
    fold = n.step(0.4, 0.5, n.math("MINIMUM", a, b))
    col = n.mix(n.math("MULTIPLY", fold, 0.7), col, tuple(c * 0.25 for c in cloth))
    h = n.math("SUBTRACT", n.math("MULTIPLY", weave, 0.2), n.math("ADD", window, n.math("MULTIPLY", fold, 0.4)))
    return n.done(col, n.math("SUBTRACT", 0.85, n.math("MULTIPLY", window, 0.3)), 0.0, h, 0.0016)


def wired(name, colour, pitch):
    """Grip bound in twisted wire, every fourth turn a plain bright strand."""
    n = Nodes(name)
    turn = n.math("DIVIDE", n.math("ARCTAN2", n.y, n.x), 2 * math.pi)
    p = n.math("ADD", n.math("DIVIDE", n.z, pitch), turn)
    round_ = n.math("SINE", n.math("MULTIPLY", n.math("FRACT", p), math.pi))
    plain = n.step(0.74, 0.76, n.math("FRACT", n.math("DIVIDE", n.math("FLOOR", p), 4.0)))
    twist = n.math("ABSOLUTE", n.math("SINE", n.math("ADD", n.math("MULTIPLY", turn, 2 * math.pi * 16), n.math("MULTIPLY", n.z, 1500))))
    lay = n.math("MAXIMUM", plain, twist)
    col = n.mix(lay, tuple(c * 0.3 for c in colour), colour)
    col = n.mix(plain, col, tuple(min(1.0, c * 1.5) for c in colour))
    col = n.mix(n.step(0.1, 0.75, round_), tuple(c * 0.08 for c in colour), col)
    return n.done(col, 0.36, 0.6, n.math("ADD", round_, n.math("MULTIPLY", lay, 0.3)), 0.0011)


# --- geometry ---

def rod(points, r0, r1=None, n=10, m=8, flat=1.0):
    """A round bar through 3D points (Catmull-Rom), tapering r0 to r1. flat squashes it across its own bend."""
    p = [Vector(q) for q in points]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    path = []
    for i in range(n + 1):
        t = i / n * (len(p) - 3)
        k = min(int(t), len(p) - 4)
        t -= k
        a, b, c, d = p[k:k + 4]
        path.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    r1 = r0 if r1 is None else r1
    rows, u = [], None
    for i, q in enumerate(path):
        t = (path[min(i + 1, n)] - path[max(i - 1, 0)]).normalized()
        u = (u - t * u.dot(t)).normalized() if u else t.cross(Vector((0.13, 1, 0.07))).normalized()
        v, r = t.cross(u), r0 + (r1 - r0) * i / n
        rows.append([q + (u * math.cos(w) * flat + v * math.sin(w)) * r for w in (2 * math.pi * k / m for k in range(m))])
    return loft(rows, True)


def ball(r, squash=1.0, seg=12):
    return lathe([(-r * squash * math.cos(a), max(0.0004, r * math.sin(a))) for a in (math.pi * k / 7 for k in range(8))], seg)


def cutting(z, edge, spine, t, ridge, back=0.0026, groove=None, k=1.0):
    """Single-edged cross-section between two x positions. ridge: share of the width where the bevel starts, from the
    spine. groove = (from, to, depth) as shares. k thins it toward the point."""
    w, c = (edge - spine) / 2, (edge + spine) / 2
    x = lambda share: -w + 2 * w * share
    a, b, d = groove or (ridge * 0.45, ridge, 0.0)
    t *= k
    return station(z, w, t, b=x(ridge + (1 - ridge) * 0.55), tb=t * 0.52, f=x(b), fd=d * k, c=c, m=x((a + b) / 2), f2=-x(a), b2=w * 0.95, tb2=back * k)


def dished(rows, lobes=0, depth=0.0, n=32, ry=1.0):
    """Rings (z, radius) round the blade line, optionally lobed."""
    out = []
    for z, r in rows:
        ring = []
        for i in range(n):
            a = 2 * math.pi * (i + 0.5) / n
            q = r * (1 - depth * (0.5 + 0.5 * math.cos(lobes * a)) ** 3) if lobes else r
            ring.append((q * math.cos(a), q * math.sin(a) * ry, z))
        out.append(ring)
    return loft(out, True)


# --- the six swords ---

def shortsword():
    """Guard: a broad, stiff arming blade behind the stoutest guard of the six: a flared bar with a shield plate
    standing over the blade's root on each face, and a disc pommel."""
    s = Sword("Shortsword", {
        "blade": metal("blade", **STEEL), "edge": metal("edge", **EDGE), "fuller": metal("fuller", **DARK_FULLER),
        "iron": metal("iron", **{**IRON, "base": (0.19, 0.19, 0.2), "stain": (0.07, 0.062, 0.056), "bright": (0.62, 0.61, 0.59)}),
        "brass": metal("brass", **BRASS),
        "leather": wrapped("leather", (0.018, 0.034, 0.062), (0.006, 0.01, 0.018), (0.05, 0.08, 0.125), 0.0165, 1.0, ((0.78, 0.55, 0.24), 0.85)),
    })
    body = []
    for z, w in ((0.066, 0.0265), (0.2, 0.0246), (0.35, 0.0224)):
        body.append(station(z, w, 0.0056, w * 0.66, 0.0046, 0.0062, 0.0021))
    body.append(station(0.41, 0.0214, 0.0052, 0.0141, 0.0041, 0.0012, 0.0))
    for z, w in ((0.52, 0.0192), (0.575, 0.0168), (0.62, 0.0125), (0.648, 0.0068), (0.664, 0.0008)):
        k = 0.25 + 0.75 * min(1.0, w / 0.0192)
        body.append(station(z, w, 0.0049 * k, w * 0.66, 0.0038 * k, min(0.0012, w * 0.15)))
    s.blade(body, 0.0, strips=2)
    s.add(tower([(0.047, 0.021, 0.0165), (0.052, 0.027, 0.0195), (0.072, 0.027, 0.0195), (0.078, 0.022, 0.0155)], 8, 0.55), "iron", bevel=0.0013)
    arm = curve([(0.018, 0.062), (0.05, 0.062), (0.082, 0.065), (0.104, 0.071)], 8)
    hw = [0.0092, 0.0085, 0.008, 0.0078, 0.008, 0.0088, 0.0102, 0.012, 0.0136]
    for path in (arm, flip(arm)):
        s.add(sweep(path, hw, lerps(0.0098, 0.0072, 8), 0.45), "iron", angle=42)
        sg = 1 if path is arm else -1
        s.add(sweep([(sg * 0.1, 0.0698), (sg * 0.109, 0.0726)], [0.0142, 0.015], [0.0088, 0.0088], 0.35), "brass", angle=42)
    # Shield plate: a small heater, point toward the tip, on two rivets with a boss.
    heater = [(-0.0205, 0.047), (0.0205, 0.047), (0.0225, 0.079), (0.0165, 0.1), (0.0, 0.119), (-0.0165, 0.1), (-0.0225, 0.079)]
    s.both(prism(heater, 0.0044), "iron", at(y=-0.0202), bevel=0.0013)
    inner = [(x * 0.68, 0.079 + (z - 0.079) * 0.68) for x, z in heater]
    s.both(prism(inner, 0.0024), "brass", at(y=-0.0234), bevel=0.0009)
    s.both(rivet(0.0068, 12), "iron", on_face(0, 0.0244, 0.079))
    s.add(tower([(-0.066, 0.0148, 0.0138), (-0.03, 0.0172, 0.0158), (0.01, 0.0174, 0.016), (0.05, 0.0162, 0.015)]), "leather")
    s.add(tower([(0.041, 0.0176, 0.0164), (0.05, 0.0192, 0.0178)], 14), "brass", bevel=0.001)
    s.add(tower([(-0.071, 0.0168, 0.0158), (-0.061, 0.016, 0.015)], 14), "brass", bevel=0.001)
    s.add(lathe([(-0.0125, 0.0155), (-0.0105, 0.0205), (-0.006, 0.0248), (0.006, 0.0248), (0.0105, 0.0205), (0.0125, 0.0155)], 22), "iron", at(z=-0.092, rx=90), angle=28)
    s.both(lathe([(-0.001, 0.0115), (0.0018, 0.0115), (0.0029, 0.01), (0.0016, 0.0086), (0.003, 0.0)], 16), "brass", on_face(0, 0.0125, -0.092), angle=28)
    s.add(lathe([(-0.126, 0.005), (-0.1235, 0.0075), (-0.113, 0.0075)], 6, False), "brass", bevel=0.0008)
    return s, {}


def gladius():
    """Low: a wasp-waisted blade with a long point for stabbing under a guard. No quillons: a wooden half-oval faced
    in brass, a ridged bone grip and a ball pommel."""
    s = Sword("Gladius", {
        "blade": metal("blade", **{**STEEL, "base": (0.4, 0.4, 0.4), "stain": (0.2, 0.18, 0.165)}), "edge": metal("edge", **EDGE),
        "fuller": metal("fuller", **{**STEEL, "base": (0.27, 0.27, 0.275), "stain": (0.13, 0.12, 0.112)}),
        "brass": metal("brass", **BRASS),
        "wood": carved("wood", (0.12, 0.042, 0.018), (0.035, 0.012, 0.007), (0.2, 0.085, 0.04), 0.6, (1, 1, 0.12), 0.42),
        "bone": carved("bone", (0.66, 0.55, 0.38), (0.32, 0.22, 0.12), (0.82, 0.73, 0.57), 0.28, (1, 1, 0.1), 0.45),
    })
    body = []
    for z, w in ((0.062, 0.0285), (0.1, 0.0272), (0.17, 0.0243), (0.25, 0.0226), (0.32, 0.0229), (0.39, 0.0252), (0.44, 0.0272), (0.475, 0.0274),
                 (0.505, 0.0248), (0.545, 0.0186), (0.585, 0.0112), (0.612, 0.0055), (0.626, 0.0008)):
        k = 0.22 + 0.78 * min(1.0, w / 0.0226)
        body.append(station(z, w, 0.0062 * k, w * 0.72, 0.0034 * k, min(0.0018, w * 0.12)))
    s.blade(body, 0.0, strips=2)
    # Half-oval guard, flat against the blade.
    s.add(tower([(0.036, 0.0235, 0.0185), (0.041, 0.0335, 0.0235), (0.05, 0.0405, 0.0268), (0.0605, 0.0415, 0.0275)], 20, 0.85), "wood", angle=50)
    s.add(tower([(0.0598, 0.0412, 0.0272), (0.0612, 0.0428, 0.0288), (0.0655, 0.0428, 0.0288), (0.0672, 0.0408, 0.0268)], 20, 0.85), "brass", angle=40)
    s.both(bolt(0.0036, 0.0022, 8), "brass", at(x=0.0335, z=0.0665), angle=40)
    # Bone grip: four finger swells.
    rows = []
    for i in range(25):
        f = i / 24
        r = 0.0152 + 0.0022 * abs(math.sin(math.pi * 4 * f)) ** 0.7
        rows.append((-0.054 + 0.092 * f, r, r * 0.92))
    s.add(tower(rows, 14), "bone", angle=70)
    for z in (-0.056, 0.034):
        s.add(tower([(z - 0.002, 0.0168, 0.0156), (z, 0.0188, 0.0174), (z + 0.004, 0.0188, 0.0174), (z + 0.006, 0.0168, 0.0156)], 14), "brass", angle=50)
    s.add(ball(0.0262, 0.86, 18), "wood", at(z=-0.08), angle=60)
    s.add(tower([(-0.0835, 0.0262, 0.0262), (-0.082, 0.0272, 0.0272), (-0.078, 0.0272, 0.0272), (-0.0765, 0.0262, 0.0262)], 20), "brass", angle=40)
    s.add(lathe([(-0.115, 0.003), (-0.112, 0.0068), (-0.107, 0.0072), (-0.1035, 0.0045), (-0.1025, 0.0095), (-0.0995, 0.0105)], 12), "brass", angle=40)
    return s, {}


def saber():
    """Rapid: light, narrow and curved, blued and gilt like an officer's. A stirrup hilt closes round the knuckles."""
    s = Sword("Saber", {
        "blade": metal("blade", **{**STEEL, "base": (0.42, 0.43, 0.45)}, blued=(0.3, 0.37, (0.028, 0.05, 0.16))),
        "edge": metal("edge", **EDGE),
        "fuller": metal("fuller", **DARK_FULLER, blued=(0.3, 0.37, (0.014, 0.024, 0.09))),
        "brass": metal("brass", **{**BRASS, "base": (0.58, 0.37, 0.12)}), "iron": metal("iron", **IRON),
        "leather": wrapped("leather", (0.022, 0.02, 0.022), (0.007, 0.006, 0.007), (0.06, 0.055, 0.055), 0.0115, 1.0, ((0.82, 0.6, 0.27), 0.85)),
    })
    z0, z1 = 0.068, 0.8
    x = lambda z: -0.068 * ((z - z0) / (z1 - z0)) ** 2
    body = []
    for z in (0.068, 0.16, 0.26, 0.36, 0.45, 0.53, 0.6):
        f = (z - z0) / (z1 - z0)
        body.append(cutting(z, x(z) + 0.0165 - 0.002 * f, x(z) - 0.0165 + 0.002 * f, 0.0043 - 0.001 * f, 0.58, 0.0031 - 0.0008 * f, (0.14, 0.5, 0.0016)))
    for z, w, g in ((0.645, 1.0, 0.0), (0.69, 0.97, 0.0), (0.73, 0.84, 0.0), (0.762, 0.62, 0.0), (0.785, 0.34, 0.0), (0.8, 0.04, 0.0)):
        body.append(cutting(z, x(z) - 0.0149 + 0.0298 * w, x(z) - 0.0149, 0.0034, 0.5, 0.0022, None, 0.3 + 0.7 * w))
    s.blade(body, 0.1, ("edge", "blade", "fuller", "fuller", "blade", "blade"), strips=2)
    # Cross: a langet up and down each face, a curled rear quillon, and the bow in front.
    s.add(tower([(0.05, 0.022, 0.015), (0.054, 0.026, 0.0175), (0.066, 0.026, 0.0175), (0.071, 0.021, 0.0135)], 8, 0.6), "brass", bevel=0.0012)
    leaf = [(0, 0.024), (0.0075, 0.04), (0.0105, 0.06), (0.0075, 0.082), (0, 0.104), (-0.0075, 0.082), (-0.0105, 0.06), (-0.0075, 0.04)]
    s.both(prism(leaf, 0.0036), "brass", at(y=-0.0178), bevel=0.0012)
    s.both(rivet(0.0052, 10), "iron", on_face(0, 0.0192, 0.06))
    rear = curve([(-0.018, 0.06), (-0.034, 0.0605), (-0.049, 0.056), (-0.058, 0.044), (-0.0585, 0.032)], 12)
    s.add(sweep(rear, lerps(0.0062, 0.0034, 12), lerps(0.0092, 0.0056, 12)), "brass", angle=50)
    s.add(ball(0.0078, 0.95, 12), "brass", at(x=-0.0583, z=0.028), angle=60)
    bow = curve([(0.018, 0.06), (0.044, 0.061), (0.062, 0.05), (0.068, 0.02), (0.065, -0.022), (0.05, -0.058), (0.022, -0.078), (0.0, -0.08)], 28)
    s.add(sweep(bow, [0.0052 - 0.0022 * math.sin(math.pi * i / 28) for i in range(29)], [0.0085 + 0.0035 * math.sin(math.pi * i / 28) for i in range(29)], 0.35), "brass", angle=50)
    # Two lighter bars off the bow, over the backs of the fingers.
    for side in (-1, 1):
        s.add(rod([(0.012, side * 0.013, 0.061), (0.034, side * 0.026, 0.058), (0.055, side * 0.024, 0.036), (0.066, side * 0.006, 0.0)], 0.0034, 0.0026, 9, 7), "brass", angle=60)
    s.add(tower([(-0.064, 0.0142, 0.0132), (-0.03, 0.0165, 0.015), (0.01, 0.0168, 0.0152), (0.052, 0.0152, 0.014)]), "leather")
    s.add(tower([(0.043, 0.0166, 0.0154), (0.051, 0.0178, 0.0164)], 14), "brass", bevel=0.0009)
    # Backstrap down the spine side into a beaked cap.
    strap = curve([(-0.0145, 0.05), (-0.0165, 0.01), (-0.0162, -0.03), (-0.0135, -0.062)], 8)
    s.add(sweep(strap, [0.002] * 9, [0.0062] * 9, 0.3), "brass", angle=42)
    s.add(tower([(-0.09, 0.006, 0.0065), (-0.086, 0.0135, 0.0125), (-0.076, 0.0178, 0.0162), (-0.066, 0.0172, 0.0158), (-0.06, 0.0152, 0.0142)], 14), "brass", angle=50)
    s.add(lathe([(-0.097, 0.0032), (-0.0945, 0.0055), (-0.087, 0.0055)], 8, False), "iron", bevel=0.0006)
    return s, {}


def katana():
    """Iaijutsu: a ridged, curved blade with a wavering temper line, a pierced four-lobed guard, and cord crossed over
    ray skin. No bow or quillon to catch on the draw."""
    s = Sword("Katana", {
        "ji": metal("ji", (0.3, 0.315, 0.345), (0.2, 0.205, 0.22), (0.96, 0.97, 0.98), 0.2, 0.62, stain_k=0.3, brush=0.35, pits=0.0, wear=0.4, temper=(0.0085, 0.0032, (0.78, 0.8, 0.82))),
        "shinogi": metal("shinogi", (0.2, 0.21, 0.235), (0.13, 0.135, 0.15), (0.85, 0.86, 0.88), 0.16, 0.62, stain_k=0.3, brush=0.3, pits=0.0, wear=0.5),
        "groove": metal("groove", (0.1, 0.105, 0.12), (0.06, 0.06, 0.07), (0.6, 0.6, 0.62), 0.3, 0.6, brush=0.3, pits=0.0),
        "iron": metal("iron", **{**IRON, "base": (0.085, 0.078, 0.075), "stain": (0.05, 0.03, 0.022)}), "brass": metal("brass", **BRASS),
        "cord": corded("cord", (0.03, 0.045, 0.085), (0.72, 0.68, 0.58), 0.032),
    })
    z0, z1 = 0.058, 0.785
    x = lambda z: -0.046 * ((z - z0) / (z1 - z0)) ** 1.8
    body = []
    for i in range(8):
        z = 0.058 + 0.092 * i
        f = (z - z0) / (z1 - z0)
        w = 0.0158 - 0.0032 * f
        body.append(cutting(z, x(z) + w, x(z) - w, 0.004 - 0.0008 * f, 0.34, 0.0028 - 0.0005 * f, (0.12, 0.34, 0.0011) if z < 0.6 else None))
    w = 0.0128
    for z, k in ((0.742, 1.0), (0.756, 0.93), (0.768, 0.74), (0.778, 0.43), (0.785, 0.04)):
        body.append(cutting(z, x(z) - w + 2 * w * k, x(z) - w, 0.0033, 0.34, 0.0024, None, 0.25 + 0.75 * k))
    s.blade(body, 0.0, ("ji", "ji", "groove", "groove", "shinogi", "shinogi"), strips=2)
    s.add(tower([(0.056, 0.0182, 0.0066), (0.084, 0.0172, 0.0058)], 10, 0.5), "brass", bevel=0.001)     # habaki
    # Four-lobed guard with a raised rim and two brass-lined openings beside the blade.
    s.add(dished([(0.0497, 0.034), (0.0488, 0.0355), (0.0486, 0.039), (0.0496, 0.0404), (0.0546, 0.0404), (0.0556, 0.039), (0.0554, 0.0355), (0.0545, 0.034)], 4, 0.15, 40, 0.93), "iron", angle=38)
    for sg in (1, -1):
        for zz, tilt in ((0.0546, 0), (0.0496, 0)):
            s.add(torus(Vector((0, 0, 0)), 0.0062, 0.0014, 14, 6), "brass", Matrix.Translation((sg * 0.0265, 0, zz)) @ Matrix.Rotation(math.pi / 2, 4, "X"), angle=60)
    s.add(tower([(0.0535, 0.0205, 0.0108), (0.0588, 0.0195, 0.0098)], 16, 0.8), "brass", bevel=0.0008)
    s.add(tower([(0.034, 0.0166, 0.0142), (0.0355, 0.0178, 0.0152), (0.0465, 0.0182, 0.0156), (0.048, 0.017, 0.0146)], 16), "iron", angle=40)
    s.add(tower([(-0.2, 0.0165, 0.0142), (-0.14, 0.0158, 0.0134), (-0.08, 0.0156, 0.0132), (-0.02, 0.016, 0.0136), (0.036, 0.0168, 0.0144)], 16), "cord")
    s.add(tower([(-0.217, 0.0095, 0.0078), (-0.2135, 0.0155, 0.0132), (-0.207, 0.0182, 0.0157), (-0.198, 0.0182, 0.0157), (-0.196, 0.0168, 0.0144)], 16), "iron", angle=40)
    # Ornaments caught under the cord, one lower on each face, and the peg.
    leaf = [(0, -0.016), (0.0038, -0.007), (0.0042, 0.003), (0.0018, 0.013), (-0.0024, 0.016), (-0.0044, 0.006), (-0.0036, -0.006)]
    for turn, z in ((0.0, -0.085), (math.pi, -0.055)):
        s.add(prism(leaf, 0.0032), "brass", Matrix.Rotation(turn, 4, "Z") @ at(y=-0.0135, z=z), bevel=0.0009)
    s.both(torus(Vector((0, 0, 0)), 0.0036, 0.0011, 10, 5), "brass", at(y=-0.0152, z=-0.2055), angle=60)
    return s, {}


def rapier():
    """Thrust: the longest, narrowest blade, inside a swept hilt: ring over ring in front of the hand, long quillons
    and a knuckle bow."""
    s = Sword("Rapier", {
        "blade": metal("blade", **STEEL), "edge": metal("edge", **EDGE), "fuller": metal("fuller", **DARK_FULLER),
        "iron": metal("iron", **{**SILVER, "base": (0.36, 0.36, 0.37), "stain": (0.13, 0.12, 0.115)}), "brass": metal("brass", **BRASS),
        "wire": wired("wire", (0.52, 0.34, 0.13), 0.0036),
    })
    ric = [station(z, 0.0098, 0.005, 0.0074, f=0.0024) for z in (0.062, 0.118)]
    body = [station(0.128, 0.0126, 0.0048, 0.0088, 0.0035, 0.0032, 0.0014)]
    for z in (0.28, 0.42):
        w = 0.0126 - 0.0056 * (z - 0.128) / 0.9
        body.append(station(z, w, 0.0045, w * 0.68, 0.0032, 0.003, 0.0014))
    for z in (0.48, 0.65, 0.85, 0.98):
        w = 0.0126 - 0.0056 * (z - 0.128) / 0.9
        body.append(station(z, w, 0.004 - 0.0011 * (z - 0.48) / 0.5, w * 0.6, 0.0026 - 0.0006 * (z - 0.48) / 0.5, 0.0009))
    body += [station(1.02, 0.0042, 0.0022, 0.0026, 0.0014, 0.0006), station(1.045, 0.0006, 0.0006, 0.0004, 0.0004, 0.0001)]
    s.blade(ric + body, 0.123)
    s.add(tower([(0.049, 0.0165, 0.0135), (0.053, 0.0195, 0.0155), (0.066, 0.0195, 0.0155), (0.071, 0.0145, 0.0105)], 8, 0.6), "iron", bevel=0.0011)
    # Quillons in a shallow S, turned finials.
    arm = [(0.014, 0, 0.06), (0.05, 0, 0.0605), (0.09, 0, 0.066), (0.122, 0, 0.081)]
    for pts in (arm, [(-px, 0, 0.12 - pz) for px, _, pz in arm]):
        s.add(rod(pts, 0.0056, 0.0036, 9), "iron", angle=60)
        e, d = Vector(pts[-1]), (Vector(pts[-1]) - Vector(pts[-2])).normalized()
        s.add(lathe([(-0.006, 0.0038), (-0.004, 0.0062), (-0.001, 0.0048), (0.004, 0.0082), (0.009, 0.0078), (0.0135, 0.0036), (0.015, 0.0006)], 10), "brass", Matrix.Translation(e) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(), angle=40)
    # Arms of the hilt: two hooks up beside the ricasso, carrying the rings.
    for sg in (1, -1):
        s.add(rod([(sg * 0.012, 0, 0.064), (sg * 0.0245, 0, 0.078), (sg * 0.0255, 0, 0.097), (sg * 0.0065, 0, 0.112)], 0.0036, 0.003, 9, 6), "iron", angle=60)
    def ring(rx, ry, z, lift, r, n=12):
        return rod([(rx * math.cos(a), -ry * math.sin(a), z + lift * math.sin(a)) for a in (math.pi * i / 6 for i in range(7))], r, r, n, 6)
    for m in (Matrix(), Matrix.Rotation(math.pi, 4, "Z")):
        s.add(ring(0.0255, 0.036, 0.097, 0.007, 0.003), "iron", m, angle=60)
        s.add(ring(0.032, 0.05, 0.063, 0.006, 0.0038), "iron", m, angle=60)
        # Sweeping bars from the big ring to the small one.
        for sg in (1, -1):
            s.add(rod([(sg * 0.02, -0.041, 0.068), (sg * 0.004, -0.0445, 0.082), (-sg * 0.013, -0.0305, 0.102)], 0.0026, 0.0024, 6, 6), "iron", m, angle=60)
        s.add(ball(0.0056, 1.0, 9), "brass", m @ at(y=-0.05, z=0.069), angle=60)
        s.add(ball(0.0046, 1.0, 9), "brass", m @ at(y=-0.036, z=0.104), angle=60)
    # Knuckle bow, with a branch back to the big ring.
    s.add(rod([(0.016, 0, 0.06), (0.044, 0, 0.054), (0.06, 0, 0.03), (0.0635, 0, -0.01), (0.054, 0, -0.045), (0.033, 0, -0.068), (0.012, 0, -0.077)], 0.0045, 0.0034, 14), "iron", angle=60)
    s.add(ball(0.0062, 1.2, 10), "brass", at(x=0.0632, z=0.004), angle=60)
    s.add(rod([(0.0632, 0, 0.006), (0.058, 0.02, 0.028), (0.042, 0.036, 0.052), (0.02, 0.0405, 0.0675)], 0.003, 0.0028, 9, 7), "iron", angle=60)
    s.add(tower([(-0.066, 0.0132, 0.0124), (-0.03, 0.0156, 0.0145), (0.008, 0.016, 0.0148), (0.05, 0.0144, 0.0134)], 14), "wire")
    for z in (-0.068, 0.044):
        s.add(tower([(z - 0.002, 0.0142, 0.0134), (z, 0.0166, 0.0156), (z + 0.004, 0.0166, 0.0156), (z + 0.006, 0.0142, 0.0134)], 14), "brass", angle=45)
    # Fluted olive pommel, heavy enough to balance the blade.
    flutes = []
    for z, r, k in ((-0.127, 0.0085, 0.0), (-0.123, 0.0128, 0.06), (-0.112, 0.0188, 0.12), (-0.098, 0.0204, 0.12), (-0.084, 0.0162, 0.1), (-0.073, 0.0112, 0.0)):
        flutes.append([(r * (1 - k * (i % 2)) * math.cos(math.pi * i / 9), r * (1 - k * (i % 2)) * math.sin(math.pi * i / 9), z) for i in range(18)])
    s.add(loft(flutes, True), "iron", angle=24)
    s.add(lathe([(-0.14, 0.0022), (-0.137, 0.0058), (-0.131, 0.0066), (-0.126, 0.0088)], 12), "brass", angle=40)
    return s, {}


def estoc():
    """Readied parry: an edgeless spike of a blade, too thick to bend, on a long plain cross (user's reference): slim
    round bars, the ends turned sideways, one toward each flat of the blade, with ball tips."""
    s = Sword("Estoc", {
        "blade": metal("blade", (0.105, 0.108, 0.118), (0.05, 0.046, 0.044), (0.72, 0.73, 0.75), 0.34, 0.55, brush=0.8),
        "ridge": metal("ridge", **{**EDGE, "base": (0.5, 0.51, 0.53)}),
        "hollow": metal("hollow", (0.16, 0.165, 0.18), (0.075, 0.07, 0.068), (0.72, 0.73, 0.75), 0.36, 0.55),
        "iron": metal("iron", **IRON), "silver": metal("silver", **SILVER),
        "leather": wrapped("leather", (0.022, 0.05, 0.036), (0.007, 0.015, 0.011), (0.06, 0.105, 0.08), 0.0145, 1.0, ((0.72, 0.7, 0.66), 0.85)),
    })
    body = []
    for z in (0.062, 0.3, 0.6, 0.86):
        q = 1 - 0.42 * (z - 0.062) / 0.8
        body.append(station(z, 0.0148 * q, 0.0108 * q, 0.0072 * q, 0.0046 * q, 0.0014 * q))
    body += [station(0.935, 0.0064, 0.0049, 0.0032, 0.0022, 0.0006), station(0.972, 0.0026, 0.0022, 0.0014, 0.0011, 0.0003), station(0.988, 0.0005, 0.0005, 0.0003, 0.0003, 0.0001)]
    s.blade(body, 0.0, ("ridge", "hollow", "ridge"))
    s.add(tower([(0.049, 0.0165, 0.0155), (0.053, 0.0205, 0.0178), (0.069, 0.0205, 0.0178), (0.073, 0.0175, 0.0145)], 8, 0.55), "silver", bevel=0.0013)
    # Stub langets gripping the root of the blade.
    s.both(prism([(-0.0062, 0.066), (0.0062, 0.066), (0.0062, 0.083), (0.004, 0.0865), (-0.004, 0.0865), (-0.0062, 0.083)], 0.0042), "silver", at(y=-0.0125), bevel=0.001)
    arm = [(0.012, 0, 0.061), (0.045, 0, 0.061), (0.08, 0, 0.061), (0.108, -0.002, 0.061), (0.124, -0.012, 0.061), (0.131, -0.028, 0.061)]
    for pts in (arm, [(-x, -y, z) for x, y, z in arm]):
        s.add(rod(pts, 0.0062, 0.0046, 16, 10), "silver", angle=60)
        end, d = Vector(pts[-1]), (Vector(pts[-1]) - Vector(pts[-2])).normalized()
        turn = Matrix.Translation(end) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        s.add(lathe([(-0.003, 0.0046), (-0.0015, 0.0066), (0.001, 0.0066), (0.0025, 0.0046)], 12), "silver", turn, angle=45)
        s.add(ball(0.0092, 1.0, 14), "silver", turn @ at(z=0.009), angle=60)
    s.add(tower([(-0.074, 0.0142, 0.0132), (-0.035, 0.0168, 0.0155), (0.008, 0.0172, 0.0158), (0.05, 0.0158, 0.0146)]), "leather")
    s.add(tower([(0.041, 0.0172, 0.016), (0.05, 0.019, 0.0176)], 14), "silver", bevel=0.001)
    s.add(tower([(-0.08, 0.0168, 0.0158), (-0.07, 0.0156, 0.0146)], 14), "silver", bevel=0.001)
    # Eight-sided spike pommel: the other end strikes too.
    s.add(lathe([(-0.148, 0.004), (-0.128, 0.0112), (-0.11, 0.0202), (-0.1, 0.0212), (-0.088, 0.0168), (-0.078, 0.0142)], 8, False), "iron", bevel=0.0013)
    s.add(lathe([(-0.109, 0.0202), (-0.107, 0.0228), (-0.1035, 0.0228), (-0.1015, 0.0208)], 8, False), "silver", bevel=0.0006)
    return s, {}


SWORDS = {"shortsword": shortsword, "gladius": gladius, "saber": saber, "katana": katana, "rapier": rapier, "estoc": estoc}

if __name__ == "__main__":
    gs.main(SWORDS, lambda key: "thrust" if key in ("rapier", "estoc") else "blade")
