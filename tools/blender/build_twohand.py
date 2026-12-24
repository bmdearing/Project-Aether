"""The two-handers and polearms, each shaped for its moveset (documents/Weapon_Movesets_Design.md): Greataxe (Fell),
Maul (Quake), Spear (Reach), Volt Lance (Discharge; still the "Shock Lance" type in the game), Halberd (Reap).
Same kit, look and options as build_swords.py:
    blender -b --factory-startup --python tools/blender/build_twohand.py -- <name> [--review <dir>] [--draft] [--views hilt,tip]
"""
import math
import os
import sys
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_greatswords as gs
from build_greatswords import (BRASS, EDGE, IRON, STEEL, Sword, at, bolt, curve, lathe, lerps, loft, metal, on_face,
                               prism, rivet, station, sweep, torus, tower, wrapped)
from build_swords import DARK_FULLER, SILVER, ball, carved, rod, wired

ASH = ((0.2, 0.1, 0.045), (0.065, 0.03, 0.014), (0.31, 0.18, 0.09), 0.5, (1, 1, 0.1), 0.5)
DARK_WOOD = ((0.085, 0.036, 0.018), (0.025, 0.011, 0.007), (0.16, 0.078, 0.04), 0.5, (1, 1, 0.1), 0.48)


def haft(s, mat, z0, z1, r0, r1, pieces, n=10):
    """A shaft in butted lengths, so no single island is long enough to starve the atlas."""
    for i in range(pieces):
        a, b = i / pieces, (i + 1) / pieces
        rows = [(z0 + (z1 - z0) * f, (r0 + (r1 - r0) * f), (r0 + (r1 - r0) * f) * 0.94) for f in (a, b)]
        s.add(tower(rows, n), mat, angle=50)


def collar(s, mat, z, r, h=0.012, n=14):
    s.add(lathe([(z - h / 2, r - 0.003), (z - h / 2 + 0.0015, r), (z + h / 2 - 0.0015, r), (z + h / 2, r - 0.003)], n), mat, angle=45)


def bit(s, socket, waist, edge, bevel, thick, mats=("steel", "edge"), side=1):
    """An axe blade: socket -> waist -> bevel line -> cutting edge. The first three are (x, z) curves through the same
    number of points, bottom to top; bevel is how far the ground edge runs in from the lip. thick: half thicknesses."""
    n = 12
    rows, lips = [], []
    a, b, e = (curve(c, n) for c in (socket, waist, edge))
    for i in range(n + 1):
        p0, p1, p3 = (Vector((q[i][0] * side, 0, q[i][1])) for q in (a, b, e))
        p2 = p3 + (p1 - p3).normalized() * bevel
        up = lambda p, t: p + Vector((0, t, 0))
        # Sweep from waist to lip along a curve that leaves the waist nearly level, so horn and beard are hollow.
        bend = Vector((p1.x + 0.72 * (p2.x - p1.x), 0, p1.z + 0.12 * (p2.z - p1.z)))
        side_a = [(p0, thick[0]), (p1, thick[1])]
        for t in (0.3, 0.55, 0.78):
            side_a.append((p1 * (1 - t) ** 2 + bend * (2 * t * (1 - t)) + p2 * t * t, thick[1] + (thick[2] - thick[1]) * t))
        side_a.append((p2, thick[2]))
        rows.append([up(p, t) for p, t in side_a] + [up(p, -t) for p, t in reversed(side_a)])
        lips.append([up(p2, thick[2]), p3, up(p2, -thick[2])])
    s.add(loft(rows, True), mats[0], angle=28)
    s.add(loft(lips, True), mats[1], angle=50)


def greataxe():
    """Fell: one great bearded blade for splitting downward, a short poll spike behind it, and a haft strapped with
    iron where it catches a blow."""
    s = Sword("Greataxe", {
        "steel": metal("steel", **{**STEEL, "base": (0.3, 0.305, 0.32), "stain_k": 0.6}), "edge": metal("edge", **EDGE),
        "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS), "wood": carved("wood", *ASH),
        "leather": wrapped("leather", (0.075, 0.028, 0.014), (0.02, 0.009, 0.006), (0.15, 0.06, 0.03), 0.021),
    })
    haft(s, "wood", -0.33, 0.6, 0.0178, 0.0168, 4)
    bit(s, [(0.02, 0.585), (0.02, 0.615), (0.02, 0.655), (0.02, 0.695), (0.02, 0.72)],
        [(0.078, 0.572), (0.085, 0.605), (0.09, 0.65), (0.086, 0.7), (0.078, 0.728)],
        [(0.128, 0.445), (0.186, 0.515), (0.212, 0.62), (0.197, 0.735), (0.142, 0.82)], 0.024, (0.0145, 0.0072, 0.0044))
    # Eye, cap spike and poll.
    s.add(tower([(0.572, 0.0215, 0.0195), (0.58, 0.027, 0.0235), (0.722, 0.027, 0.0235), (0.732, 0.0215, 0.0185)], 8, 0.5), "iron", bevel=0.0022)
    s.add(sweep([(0.02, 0.652), (0.036, 0.652)], [0.052, 0.046], [0.0185, 0.0125], 0.3), "iron", bevel=0.0014)
    s.add(lathe([(0.726, 0.0165), (0.734, 0.019), (0.742, 0.0135), (0.752, 0.0145), (0.812, 0.0012)], 4, False), "steel", at(rz=45), bevel=0.0014)
    s.add(sweep(curve([(-0.018, 0.655), (-0.05, 0.657), (-0.082, 0.65), (-0.112, 0.63)], 8), lerps(0.026, 0.0012, 8, 1.2), lerps(0.0165, 0.001, 8, 1.3), 0.7), "steel", angle=30)
    s.add(sweep([(-0.021, 0.655), (-0.032, 0.656)], [0.031, 0.029], [0.0205, 0.0195], 0.4), "brass", bevel=0.0013)
    for z in (0.612, 0.692):
        s.both(bolt(0.0072, 0.005), "brass", on_face(0, 0.0232, z), bevel=0.0009)
    # Straps on all four sides of the haft: the block catches here.
    strap = [(-0.0078, 0.29), (0, 0.27), (0.0078, 0.29), (0.0078, 0.585), (-0.0078, 0.585)]
    for k in range(4):
        m = Matrix.Rotation(math.pi / 2 * k, 4, "Z")
        s.add(prism(strap, 0.0036), "iron", m @ at(y=-0.0172), bevel=0.001)
        for z in (0.31, 0.42, 0.53):
            s.add(rivet(0.0044), "brass", m @ on_face(0, 0.0188, z))
    for z in (0.365, 0.475):
        collar(s, "iron", z, 0.0218, 0.014)
    # Two bound grips, a swell at the foot.
    for a, b in ((-0.075, 0.085), (-0.3, -0.145)):
        s.add(tower([(a, 0.0186, 0.0176), ((a + b) / 2, 0.0194, 0.0184), (b, 0.0184, 0.0174)]), "leather")
        for z in (a, b):
            collar(s, "brass", z, 0.0212, 0.009)
    s.add(lathe([(-0.375, 0.006), (-0.37, 0.017), (-0.356, 0.0245), (-0.34, 0.0235), (-0.325, 0.0185)], 8, False), "iron", bevel=0.0016)
    return s, {"offhand_grip": (0, 0, -0.22)}


def maul():
    """Quake: a block of iron with broad stepped faces, held on by straps, made to come straight down."""
    s = Sword("Maul", {
        "steel": metal("steel", **{**STEEL, "base": (0.34, 0.345, 0.36), "stain_k": 0.6, "pits": 0.5}), "iron": metal("iron", **{**IRON, "pits": 0.5}),
        "brass": metal("brass", **BRASS), "wood": carved("wood", *DARK_WOOD),
        "leather": wrapped("leather", (0.042, 0.022, 0.012), (0.012, 0.007, 0.005), (0.095, 0.053, 0.03), 0.022),
    })
    haft(s, "wood", -0.42, 0.74, 0.0188, 0.0182, 4)
    # Head: an eight-sided drum along X, waisted, flaring to the faces.
    z = 0.815
    turn = Matrix.Translation((0, 0, z)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(math.pi / 8, 4, "Z")
    s.add(lathe([(-0.112, 0.074), (-0.094, 0.07), (-0.05, 0.066), (0.05, 0.066), (0.094, 0.07), (0.112, 0.074)], 8, False), "iron", turn, bevel=0.003)
    for sg in (1, -1):
        f = turn if sg > 0 else Matrix.Translation((0, 0, z)) @ Matrix.Rotation(-math.pi / 2, 4, "Y") @ Matrix.Rotation(math.pi / 8, 4, "Z")
        s.add(lathe([(0.108, 0.077), (0.116, 0.0845), (0.146, 0.0845), (0.154, 0.077), (0.154, 0.058), (0.161, 0.054)], 8, False), "steel", f, bevel=0.0032)
        s.add(lathe([(0.084, 0.0725), (0.086, 0.0775), (0.098, 0.079), (0.1, 0.0745)], 8, False), "brass", f, bevel=0.0014)
        # Four blunt studs on each face.
        for k in range(4):
            a = math.pi / 4 + math.pi / 2 * k
            s.add(lathe([(0.158, 0.0125), (0.166, 0.0115), (0.17, 0.007)], 8), "iron", f @ Matrix.Translation((0.029 * math.cos(a), 0.029 * math.sin(a), 0)), angle=40)
    # Strap over the top and down both flats, bolted through.
    s.add(tower([(0.728, 0.024, 0.024), (0.738, 0.033, 0.0335), (0.752, 0.036, 0.0365)], 8, 0.55), "iron", bevel=0.002)
    s.add(tower([(0.874, 0.034, 0.05), (0.886, 0.034, 0.05), (0.893, 0.026, 0.04)], 8, 0.5), "steel", bevel=0.002)
    s.add(lathe([(0.89, 0.017), (0.898, 0.0165), (0.907, 0.0115)], 6, False), "brass", bevel=0.0012)
    s.both(prism([(-0.026, z - 0.055), (0.026, z - 0.055), (0.026, z + 0.055), (-0.026, z + 0.055)], 0.007), "steel", at(y=-0.0645), bevel=0.0018)
    s.both(bolt(0.0125, 0.0075), "brass", on_face(0, 0.0672, z), bevel=0.0013)
    for x in (-0.017, 0.017):
        for dz in (-0.043, 0.043):
            s.both(rivet(0.0048), "brass", on_face(x, 0.0675, z + dz))
    langet = [(-0.0095, 0.51), (0, 0.488), (0.0095, 0.51), (0.0095, 0.745), (-0.0095, 0.745)]
    for k in range(4):
        m = Matrix.Rotation(math.pi / 2 * k, 4, "Z")
        s.add(prism(langet, 0.0042), "iron", m @ at(y=-0.0186), bevel=0.0012)
        for zz in (0.53, 0.61, 0.69):
            s.add(rivet(0.0046), "brass", m @ on_face(0, 0.0205, zz))
    collar(s, "iron", 0.57, 0.0242, 0.018)
    for a, b in ((-0.08, 0.09), (-0.34, -0.165)):
        s.add(tower([(a, 0.0195, 0.0185), ((a + b) / 2, 0.0203, 0.0193), (b, 0.0195, 0.0185)]), "leather")
        for zz in (a, b):
            collar(s, "iron", zz, 0.0225, 0.011)
    s.add(lathe([(-0.468, 0.009), (-0.462, 0.021), (-0.446, 0.0285), (-0.428, 0.0275), (-0.412, 0.0195)], 8, False), "iron", bevel=0.0018)
    s.add(lathe([(-0.4765, 0.004), (-0.474, 0.0078), (-0.463, 0.0085)], 6, False), "brass", bevel=0.0008)
    return s, {"offhand_grip": (0, 0, -0.25)}


def spear():
    """Reach: a long ridged leaf on a slender ash shaft. The iron foot is for the butt strike."""
    s = Sword("Spear", {
        "blade": metal("blade", **STEEL), "edge": metal("edge", **EDGE), "ridge": metal("ridge", **DARK_FULLER),
        "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS), "wood": carved("wood", *ASH),
        "leather": wrapped("leather", (0.085, 0.016, 0.013), (0.024, 0.006, 0.006), (0.16, 0.042, 0.032), 0.017),
        "cord": wrapped("cord", (0.3, 0.23, 0.13), (0.09, 0.06, 0.035), (0.46, 0.37, 0.23), 0.0048),
    })
    body = []
    for z, w in ((1.13, 0.0098), (1.152, 0.0118), (1.172, 0.0205), (1.196, 0.0305), (1.222, 0.0345), (1.26, 0.0325), (1.31, 0.026), (1.355, 0.0178), (1.39, 0.0098), (1.412, 0.0042), (1.424, 0.0005)):
        k = 0.2 + 0.8 * min(1.0, w / 0.0205)
        body.append(station(z, w, 0.0082 * k, w * 0.72, 0.0036 * k, min(0.0036, w * 0.2)))
    s.blade(body, 1.16, ("edge", "blade", "ridge"), strips=1)
    haft(s, "wood", -0.36, 1.02, 0.0165, 0.015, 5)
    # Socket with a turned neck, and tongues down the shaft.
    s.add(lathe([(1.0, 0.0165), (1.004, 0.0185), (1.05, 0.0165), (1.1, 0.0125), (1.13, 0.0108), (1.148, 0.0092)], 12), "iron", angle=45)
    for z, r in ((1.108, 0.0162), (1.122, 0.0148)):
        collar(s, "brass", z, r, 0.008, 12)
    tongue = [(-0.006, 0.875), (0, 0.855), (0.006, 0.875), (0.006, 1.01), (-0.006, 1.01)]
    for sg in (0, math.pi / 2):
        m = Matrix.Rotation(sg, 4, "Z")
        s.both(prism(tongue, 0.003), "iron", m @ at(y=-0.0145), bevel=0.0009)
        for z in (0.895, 0.965):
            s.both(rivet(0.0036), "brass", m @ on_face(0, 0.0158, z))
    s.add(tower([(0.79, 0.0168, 0.016), (0.85, 0.0168, 0.016)], 12), "cord")
    s.add(tower([(0.2, 0.0172, 0.0164), (0.235, 0.0172, 0.0164)], 12), "cord")
    for a, b in ((-0.08, 0.08), (0.335, 0.505)):
        s.add(tower([(a, 0.0174, 0.0166), ((a + b) / 2, 0.018, 0.0172), (b, 0.0172, 0.0164)]), "leather")
        for z in (a, b):
            collar(s, "brass", z, 0.0196, 0.008)
    s.add(lathe([(-0.44, 0.0025), (-0.425, 0.0095), (-0.412, 0.0135), (-0.405, 0.0195), (-0.396, 0.0205), (-0.388, 0.0185), (-0.335, 0.0178), (-0.332, 0.0165)], 8, False), "iron", bevel=0.0013)
    return s, {"offhand_grip": (0, 0, 0.42)}


def shock_lance():
    """Discharge: an Aether cell in a brass cage feeds copper windings and a spike between three prongs. The cable
    runs back to a switch collar just ahead of the front hand."""
    s = Sword("Shock Lance", {
        "steel": metal("steel", **{**STEEL, "base": (0.42, 0.425, 0.44)}), "iron": metal("iron", **{**IRON, "base": (0.13, 0.135, 0.15)}),
        "brass": metal("brass", **BRASS), "copper": wired("copper", (0.62, 0.27, 0.12), 0.0052),
        "clay": carved("clay", (0.62, 0.59, 0.52), (0.36, 0.32, 0.27), (0.78, 0.76, 0.7), 0.06, (1, 1, 1), 0.28),
        "leather": wrapped("leather", (0.022, 0.02, 0.022), (0.007, 0.006, 0.007), (0.06, 0.055, 0.055), 0.017),
        "cable": wrapped("cable", (0.03, 0.026, 0.024), (0.01, 0.009, 0.008), (0.07, 0.06, 0.052), 0.006),
    })
    haft(s, "iron", -0.27, 0.6, 0.0158, 0.0155, 3)
    # Windings between fired-clay insulators.
    for i in range(3):
        a = 0.585 + 0.075 * i
        s.add(lathe([(a, 0.016), (a + 0.004, 0.0212), (a + 0.054, 0.0212), (a + 0.058, 0.016)], 12), "copper", angle=60)
    for i in range(4):
        a = 0.576 + 0.075 * i
        s.add(lathe([(a - 0.008, 0.017), (a - 0.0065, 0.026), (a - 0.002, 0.0285), (a + 0.002, 0.0285), (a + 0.0065, 0.026), (a + 0.008, 0.017)], 12), "clay", angle=60)
    # The cell: lit glass, caged by four brass bars.
    for z in (0.822, 0.925):
        s.add(lathe([(z - 0.009, 0.019), (z - 0.006, 0.0295), (z + 0.006, 0.0295), (z + 0.009, 0.019)], 12), "brass", angle=40)
    s.glow(lathe([(0.828, 0.0168), (0.832, 0.0182), (0.915, 0.0182), (0.919, 0.0168)], 14))
    for k in range(4):
        m = Matrix.Rotation(math.pi / 4 + math.pi / 2 * k, 4, "Z")
        s.add(rod([(0.0255, 0, 0.822), (0.0268, 0, 0.873), (0.0255, 0, 0.925)], 0.0032, 0.0032, 2, 5), "brass", m, angle=60)
    s.add(lathe([(0.93, 0.0235), (0.94, 0.0225), (0.96, 0.0165), (0.985, 0.0145), (0.99, 0.0115)], 14), "iron", angle=40)
    # Spike, a clay sleeve to hold it clear, and three prongs closing round it.
    s.add(lathe([(0.982, 0.0135), (0.985, 0.0158), (0.997, 0.0158), (1.0, 0.0125), (1.003, 0.0145), (1.013, 0.0145), (1.016, 0.0105)], 12), "clay", angle=60)
    s.add(lathe([(1.01, 0.009), (1.03, 0.0105), (1.085, 0.0088), (1.205, 0.0006)], 4, False), "steel", at(rz=45), bevel=0.0011)
    for k in range(3):
        m = Matrix.Rotation(2 * math.pi / 3 * k + math.pi / 6, 4, "Z")
        path = curve([(0.012, 0.948), (0.03, 0.962), (0.042, 0.995), (0.0405, 1.04), (0.0285, 1.085), (0.019, 1.112)], 9)
        s.add(sweep(path, lerps(0.0062, 0.0014, 9), lerps(0.0072, 0.0018, 9), 0.45), "steel", m, angle=42)
        s.add(ball(0.0044, 1.0, 6), "brass", m @ at(x=0.0425, z=0.999), angle=60)
    s.glow(torus(Vector((0, 0, 0)), 0.0125, 0.0024, 12, 5), at(z=1.0225, rx=90))
    # Cable: out of the lowest insulator, one turn round the shaft, into the switch collar.
    pts = [(0.022 * math.cos(a), 0.022 * math.sin(a), 0.558 - 0.05 * (i / 16)) for i, a in ((i, math.pi * 0.7 + 2.6 * math.pi * i / 16) for i in range(17))]
    s.add(rod([(0.014, 0.012, 0.572)] + pts + [(pts[-1][0] * 0.8, pts[-1][1] * 0.8, 0.488)], 0.0036, 0.0036, 22, 5), "cable", angle=70)
    s.add(tower([(0.46, 0.0165, 0.0165), (0.464, 0.0235, 0.0235), (0.49, 0.0235, 0.0235), (0.496, 0.0165, 0.0165)], 8, 0.7), "brass", bevel=0.0013)
    s.both(bolt(0.006, 0.0055, 8), "clay", on_face(0, 0.0215, 0.477), angle=40)
    for a, b in ((-0.08, 0.09), (0.28, 0.445)):
        s.add(tower([(a, 0.0168, 0.0162), ((a + b) / 2, 0.0176, 0.0168), (b, 0.0168, 0.0162)]), "leather")
        for z in (a, b):
            collar(s, "brass", z, 0.0194, 0.009)
    s.add(lathe([(-0.335, 0.004), (-0.327, 0.0125), (-0.312, 0.0205), (-0.292, 0.0215), (-0.272, 0.0165)], 8, False), "brass", bevel=0.0013)
    return s, {"offhand_grip": (0, 0, 0.36)}


def halberd():
    """Reap: a deep crescent for the sweeps, a down-turned beak to hook with, and a long spike for whatever charges."""
    s = Sword("Halberd", {
        "blade": metal("blade", **STEEL), "edge": metal("edge", **EDGE), "steel": metal("steel", **{**STEEL, "base": (0.3, 0.305, 0.32), "stain_k": 0.55}),
        "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS), "wood": carved("wood", *DARK_WOOD),
        "leather": wrapped("leather", (0.022, 0.05, 0.036), (0.007, 0.015, 0.011), (0.06, 0.105, 0.08), 0.018),
    })
    body = [station(z, w, t, w * 0.55, t * 0.5, w * 0.14) for z, w, t in ((1.125, 0.0125, 0.0095), (1.15, 0.0135, 0.0095), (1.17, 0.0155, 0.009), (1.24, 0.0112, 0.0068), (1.31, 0.006, 0.0042), (1.345, 0.0005, 0.0005))]
    s.blade(body, 1.16, ("edge", "blade", "edge"), strips=1)
    haft(s, "wood", -0.36, 0.96, 0.0168, 0.0158, 5)
    s.add(tower([(0.945, 0.0185, 0.0172), (0.952, 0.0215, 0.0198), (1.118, 0.0205, 0.0188), (1.13, 0.0155, 0.0135), (1.136, 0.0125, 0.0105)], 8, 0.55), "iron", bevel=0.0017)
    bit(s, [(0.016, 0.985), (0.016, 1.0), (0.016, 1.03), (0.016, 1.06), (0.016, 1.08)],
        [(0.062, 0.978), (0.066, 1.0), (0.068, 1.03), (0.067, 1.062), (0.064, 1.086)],
        [(0.114, 0.9), (0.15, 0.95), (0.164, 1.03), (0.153, 1.112), (0.12, 1.165)], 0.019, (0.0115, 0.0056, 0.0036))
    s.add(sweep(curve([(-0.014, 1.034), (-0.05, 1.045), (-0.092, 1.036), (-0.122, 1.003), (-0.134, 0.962)], 12), [0.022 * (1 - (i / 12) ** 1.2) + 0.0009 for i in range(13)], [0.0105 * (1 - (i / 12) ** 1.5) + 0.0008 for i in range(13)], 0.7), "steel", angle=30)
    for sg in (1, -1):
        s.add(sweep([(sg * 0.016, 1.033), (sg * 0.0255, 1.033)], [0.05 if sg > 0 else 0.0265] * 2, [0.0152, 0.0128], 0.3), "brass", bevel=0.0012)
    for z in (0.99, 1.075):
        s.both(bolt(0.006, 0.0042), "brass", on_face(0, 0.019, z), bevel=0.0008)
    langet = [(-0.0066, 0.7), (0, 0.68), (0.0066, 0.7), (0.0066, 0.955), (-0.0066, 0.955)]
    for k in range(4):
        m = Matrix.Rotation(math.pi / 2 * k, 4, "Z")
        s.add(prism(langet, 0.0032), "iron", m @ at(y=-0.0156), bevel=0.0009)
        for z in (0.72, 0.8, 0.88):
            s.add(rivet(0.0038), "brass", m @ on_face(0, 0.017, z))
    collar(s, "iron", 0.76, 0.0205, 0.012)
    collar(s, "iron", 0.6, 0.0186, 0.012)
    for a, b in ((-0.08, 0.08), (0.265, 0.435)):
        s.add(tower([(a, 0.0177, 0.0168), ((a + b) / 2, 0.0183, 0.0174), (b, 0.0175, 0.0166)]), "leather")
        for z in (a, b):
            collar(s, "brass", z, 0.0199, 0.008)
    s.add(lathe([(-0.435, 0.0025), (-0.405, 0.0125), (-0.396, 0.0195), (-0.385, 0.0205), (-0.375, 0.0185), (-0.338, 0.0182), (-0.335, 0.0165)], 8, False), "iron", bevel=0.0013)
    return s, {"offhand_grip": (0, 0, 0.35)}


WEAPONS = {"greataxe": greataxe, "maul": maul, "spear": spear, "shock_lance": shock_lance, "halberd": halberd}
FAMILY = {"greataxe": "heavy", "maul": "heavy", "spear": "spear", "shock_lance": "spear", "halberd": "halberd"}

if __name__ == "__main__":
    gs.main(WEAPONS, FAMILY.get)
