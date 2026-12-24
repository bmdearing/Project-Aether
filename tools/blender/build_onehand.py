"""The other one-handed melee models: Cutlass, Dagger, Athame, Mace, War Pick. Same kit, look and options as build_swords.py:
    blender -b --factory-startup --python tools/blender/build_onehand.py -- <name> [--review <dir>] [--draft] [--views hilt,tip]
"""
import math
import os
import sys
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_greatswords as gs
from build_greatswords import (BRASS, EDGE, IRON, STEEL, Sword, at, bolt, curve, flip, lathe, lerps, loft, metal, on_face,
                               prism, rivet, station, sweep, torus, tower, wrapped)
from build_swords import DARK_FULLER, SILVER, ball, carved, cutting, rod, wired


def cutlass():
    """A short, heavy chopping blade with a clipped point, behind an iron bowl that covers the whole hand."""
    s = Sword("Cutlass", {
        "blade": metal("blade", **{**STEEL, "base": (0.33, 0.335, 0.35), "pits": 0.5}), "edge": metal("edge", **EDGE),
        "fuller": metal("fuller", **DARK_FULLER), "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS),
        "wood": carved("wood", (0.13, 0.055, 0.022), (0.035, 0.014, 0.008), (0.23, 0.115, 0.055), 0.6, (1, 1, 0.12), 0.45),
    })
    z0, z1 = 0.07, 0.62
    x = lambda z: -0.04 * ((z - z0) / (z1 - z0)) ** 2
    body = []
    for z, w in ((0.07, 0.0205), (0.16, 0.0205), (0.26, 0.021), (0.36, 0.022)):
        body.append(cutting(z, x(z) + w, x(z) - 0.0205, 0.0048 - 0.002 * (z - z0), 0.6, 0.0036, (0.12, 0.36, 0.0016)))
    for z, e, k in ((0.42, 0.0232, 0.0205), (0.48, 0.0245, 0.0205), (0.525, 0.0235, 0.0192), (0.56, 0.019, 0.0145), (0.592, 0.009, 0.0065), (0.612, -0.003, 0.0055), (0.62, -0.0082, 0.0094)):
        body.append(cutting(z, x(z) + e, x(z) - k, 0.0041, 0.55, 0.003, None, 0.25 + 0.75 * min(1.0, (e + k) / 0.04)))
    s.blade(body, 0.1, ("edge", "blade", "fuller", "fuller", "blade", "blade"), strips=2)
    # Bowl guard: a dished sheet, wider in front of the knuckles, with a rolled brass rim.
    shift = Matrix.Translation((0.017, 0, 0)) @ Matrix.Diagonal((1.0, 0.86, 1.0, 1.0))
    s.add(lathe([(0.0665, 0.012), (0.0625, 0.034), (0.0525, 0.054), (0.0385, 0.0655), (0.0375, 0.0685), (0.041, 0.0692), (0.056, 0.0572), (0.0675, 0.036), (0.073, 0.014)], 28), "iron", shift, angle=50)
    s.add(lathe([(0.036, 0.0665), (0.0345, 0.069), (0.0365, 0.0715), (0.0405, 0.0715), (0.042, 0.069), (0.0395, 0.0668)], 28), "brass", shift, angle=60)
    for i in range(5):
        a = math.pi * (i - 2) / 3.1
        s.add(ball(0.0042, 0.7, 8), "brass", Matrix.Translation((0.017 + 0.05 * math.cos(a), 0.043 * math.sin(a), 0.0605)), angle=60)
    s.add(tower([(0.066, 0.0245, 0.0125), (0.076, 0.0225, 0.0095)], 14, 0.7), "brass", bevel=0.001)
    bow = curve([(0.084, 0.041), (0.0885, 0.018), (0.083, -0.018), (0.063, -0.05), (0.032, -0.068), (0.004, -0.0715)], 18)
    s.add(sweep(bow, lerps(0.0034, 0.0026, 18), [0.0155 - 0.0085 * (i / 18) for i in range(19)], 0.35), "iron", angle=50)
    # Turned wooden grip.
    rows = []
    for i in range(29):
        f = i / 28
        r = 0.0162 + 0.0013 * math.sin(math.pi * f) - 0.0013 * (0.5 + 0.5 * math.cos(2 * math.pi * 7 * f)) ** 4
        rows.append((-0.06 + 0.118 * f, r, r * 0.92))
    s.add(tower(rows, 14), "wood", angle=60)
    s.add(tower([(-0.062, 0.0155, 0.0145), (-0.0605, 0.018, 0.0168), (-0.054, 0.018, 0.0168), (-0.0525, 0.0155, 0.0145)], 14), "brass", angle=45)
    s.add(tower([(-0.085, 0.006, 0.006), (-0.081, 0.0145, 0.0138), (-0.072, 0.0182, 0.017), (-0.062, 0.0165, 0.0155)], 14), "iron", angle=50)
    s.add(lathe([(-0.0925, 0.0035), (-0.09, 0.006), (-0.082, 0.006)], 8, False), "brass", bevel=0.0006)
    return s, {}


def dagger():
    """A slim double-edged dirk: short guard hooked toward the point, ring pommel."""
    s = Sword("Dagger", {
        "blade": metal("blade", **STEEL), "edge": metal("edge", **EDGE), "fuller": metal("fuller", **DARK_FULLER),
        "iron": metal("iron", **IRON), "silver": metal("silver", **SILVER),
        "leather": wrapped("leather", (0.085, 0.016, 0.013), (0.024, 0.006, 0.006), (0.16, 0.042, 0.032), 0.0115, 1.0, ((0.72, 0.7, 0.66), 0.85)),
    })
    body = [station(z, w, 0.0042, w * 0.64, 0.0034, 0.0038, 0.0014) for z, w in ((0.052, 0.0168), (0.1, 0.0158), (0.15, 0.0144))]
    body.append(station(0.175, 0.0135, 0.0039, 0.0084, 0.003, 0.0008))
    for z, w in ((0.215, 0.0112), (0.25, 0.0078), (0.274, 0.0042), (0.29, 0.0005)):
        body.append(station(z, w, 0.0037 * (0.2 + 0.8 * w / 0.0112), w * 0.62, 0.0028 * (0.2 + 0.8 * w / 0.0112), min(0.0008, w * 0.15)))
    s.blade(body, 0.0, strips=1)
    s.add(tower([(0.04, 0.0165, 0.0135), (0.044, 0.0205, 0.0155), (0.056, 0.0205, 0.0155), (0.061, 0.0165, 0.0105)], 8, 0.6), "iron", bevel=0.0011)
    arm = curve([(0.014, 0.05), (0.032, 0.049), (0.047, 0.055), (0.053, 0.071)], 9)
    for path in (arm, flip(arm)):
        s.add(sweep(path, lerps(0.0062, 0.0034, 9), lerps(0.0068, 0.0038, 9), 0.45), "iron", angle=45)
        s.add(ball(0.0056, 1.0, 10), "silver", at(x=path[-1][0], z=path[-1][1] + 0.002), angle=60)
    s.both(prism([(0, 0.038), (0.0078, 0.05), (0, 0.069), (-0.0078, 0.05)], 0.0032), "silver", at(y=-0.0155), bevel=0.0009)
    s.add(tower([(-0.05, 0.0132, 0.0124), (-0.015, 0.0155, 0.0143), (0.012, 0.0155, 0.0143), (0.044, 0.0142, 0.0132)]), "leather")
    for z in (0.036, -0.054):
        s.add(tower([(z, 0.0145, 0.0135), (z + 0.0015, 0.0165, 0.0154), (z + 0.0055, 0.0165, 0.0154), (z + 0.007, 0.0145, 0.0135)], 14), "silver", angle=45)
    s.add(tower([(-0.064, 0.0068, 0.0058), (-0.058, 0.0125, 0.0112), (-0.052, 0.0138, 0.0128)], 12), "iron", angle=50)
    s.add(torus(Vector((0, 0, -0.0755)), 0.0125, 0.0036, 20, 8), "iron", angle=60)
    return s, {}


def athame():
    """Ritual knife: a black leaf blade with a line of Aether down it, a crescent guard, and a lit stone held in the
    pommel's claws."""
    s = Sword("Athame", {
        "blade": metal("blade", (0.06, 0.058, 0.07), (0.03, 0.027, 0.034), (0.5, 0.49, 0.54), 0.32, 0.5, brush=0.6),
        "edge": metal("edge", **{**EDGE, "base": (0.42, 0.42, 0.46)}),
        "groove": metal("groove", (0.03, 0.028, 0.034), (0.015, 0.013, 0.016), (0.2, 0.2, 0.22), 0.4, 0.5),
        "brass": metal("brass", **BRASS), "bone": carved("bone", (0.6, 0.5, 0.35), (0.27, 0.18, 0.1), (0.78, 0.69, 0.53), 0.3, (1, 1, 0.1), 0.45),
        "wire": wired("wire", (0.5, 0.33, 0.13), 0.0034),
    })
    body = []
    for z, w in ((0.05, 0.0092), (0.066, 0.0104), (0.088, 0.0152), (0.115, 0.0192), (0.142, 0.0196), (0.175, 0.0172), (0.21, 0.0132), (0.245, 0.0084), (0.27, 0.0042), (0.286, 0.0005)):
        k = 0.22 + 0.78 * min(1.0, w / 0.0132)
        body.append(station(z, w, 0.0046 * k, w * 0.7, 0.0034 * k, min(0.0036, w * 0.24), 0.0016 * k if 0.08 < z < 0.23 else 0.0))
    s.blade(body, 0.07, ("edge", "blade", "groove"), strips=1)
    s.glow(prism([(0, 0.086), (0.0017, 0.1), (0.0019, 0.14), (0.0013, 0.2), (0, 0.224), (-0.0013, 0.2), (-0.0019, 0.14), (-0.0017, 0.1)], 0.0078))
    # Crescent moon guard, horns up round the blade.
    outer = [(0.049 * math.cos(a), 0.0815 + 0.044 * math.sin(a)) for a in (math.pi + math.pi * (i / 16) for i in range(17))]
    inner = [(0.0405 * math.cos(a), 0.0835 + 0.0255 * math.sin(a)) for a in (2 * math.pi - math.pi * (i / 16) for i in range(1, 16))]
    s.add(prism(outer + inner, 0.0095), "brass", bevel=0.0018)
    s.add(tower([(0.039, 0.0155, 0.0135), (0.043, 0.0182, 0.0155), (0.054, 0.0175, 0.0145), (0.059, 0.0125, 0.0095)], 16), "brass", angle=45)
    for sg in (1, -1):
        s.both(rivet(0.0028), "bone", on_face(sg * 0.031, 0.0046, 0.0515))
    s.add(tower([(-0.044, 0.0132, 0.0124), (-0.012, 0.0152, 0.0141), (0.012, 0.0152, 0.0141), (0.042, 0.0138, 0.0128)], 14), "wire")
    s.add(tower([(-0.0035, 0.015, 0.014), (-0.002, 0.0172, 0.0161), (0.002, 0.0172, 0.0161), (0.0035, 0.015, 0.014)], 14), "bone", angle=50)
    s.add(tower([(-0.059, 0.0118, 0.0112), (-0.054, 0.0162, 0.0152), (-0.046, 0.0156, 0.0146), (-0.042, 0.0134, 0.0126)], 14), "bone", angle=50)
    for i in range(4):
        m = Matrix.Rotation(math.pi / 4 + math.pi / 2 * i, 4, "Z")
        s.add(rod([(0.0105, 0, -0.055), (0.0128, 0, -0.066), (0.0105, 0, -0.077), (0.0052, 0, -0.0835)], 0.0032, 0.0009, 7, 6), "bone", m, angle=60)
    s.glow(ball(0.0094, 1.0, 12), at(z=-0.0685))
    return s, {}


def mace():
    """Seven cusped flanges on an iron shaft."""
    s = Sword("Mace", {
        "steel": metal("steel", **{**STEEL, "base": (0.4, 0.405, 0.42)}), "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS),
        "leather": wrapped("leather", (0.075, 0.028, 0.014), (0.02, 0.009, 0.006), (0.15, 0.06, 0.03), 0.0175, 1.0, ((0.78, 0.55, 0.24), 0.85)),
    })
    s.add(lathe([(0.052, 0.0132), (0.2, 0.0128), (0.345, 0.0124)], 12), "iron")
    s.add(lathe([(0.332, 0.0125), (0.336, 0.018), (0.348, 0.0205), (0.41, 0.0215), (0.47, 0.0205), (0.484, 0.018), (0.488, 0.0125)], 16), "iron", angle=45)
    flange = [(0.012, 0.343), (0.028, 0.35), (0.043, 0.37), (0.0415, 0.381), (0.058, 0.4), (0.0605, 0.4125), (0.058, 0.425), (0.0415, 0.443), (0.043, 0.454), (0.028, 0.472), (0.012, 0.478)]
    for k in range(7):
        m = at(rz=k * 360 / 7)
        s.add(prism(flange, 0.0066), "steel", m, bevel=0.0021)
        for y in (-1, 1):
            s.add(rivet(0.0042, 8), "brass", m @ Matrix.Translation((0.034, y * 0.0031, 0.4125)) @ Matrix.Rotation(-y * math.pi / 2, 4, "X"))
    # Ringed collars along the shaft and a bud on top.
    for z, r in ((0.318, 0.0185), (0.2, 0.0168)):
        s.add(lathe([(z - 0.008, 0.012), (z - 0.006, r - 0.002), (z - 0.003, r - 0.002), (z - 0.002, r), (z + 0.002, r), (z + 0.003, r - 0.002), (z + 0.006, r - 0.002), (z + 0.008, 0.012)], 14), "brass", angle=40)
    s.add(lathe([(0.484, 0.014), (0.488, 0.0185), (0.4935, 0.0185), (0.497, 0.012), (0.503, 0.0135), (0.512, 0.0105), (0.522, 0.0012)], 14), "brass", angle=40)
    # Disc between hand and shaft, so the fist can't slide up.
    s.add(lathe([(0.05, 0.0165), (0.052, 0.0265), (0.055, 0.0285), (0.0585, 0.0285), (0.0615, 0.0265), (0.0645, 0.016)], 18), "iron", angle=35)
    s.add(tower([(-0.066, 0.0158, 0.0152), (-0.03, 0.0172, 0.0165), (0.01, 0.0174, 0.0167), (0.052, 0.0162, 0.0156)]), "leather")
    s.add(lathe([(-0.071, 0.016), (-0.069, 0.0188), (-0.0635, 0.0188), (-0.0615, 0.016)], 14), "brass", angle=45)
    s.add(lathe([(-0.108, 0.0055), (-0.103, 0.0145), (-0.09, 0.0222), (-0.078, 0.0205), (-0.07, 0.0162)], 8, False), "iron", bevel=0.0014)
    s.add(lathe([(-0.116, 0.0035), (-0.1135, 0.0068), (-0.105, 0.0075)], 6, False), "brass", bevel=0.0007)
    return s, {}


def war_pick():
    """A curved beak in front (+X), a four-toothed hammer behind, on an ash haft strapped with iron."""
    s = Sword("War Pick", {
        "steel": metal("steel", **{**STEEL, "base": (0.4, 0.405, 0.42)}), "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS),
        "wood": carved("wood", (0.2, 0.1, 0.045), (0.065, 0.03, 0.014), (0.31, 0.18, 0.09), 0.5, (1, 1, 0.1), 0.5),
        "leather": wrapped("leather", (0.042, 0.022, 0.012), (0.012, 0.007, 0.005), (0.095, 0.053, 0.03), 0.017, 1.0),
    })
    s.add(tower([(0.05, 0.0152, 0.0138), (0.25, 0.0142, 0.0128), (0.505, 0.0142, 0.0128)], 8, 0.75), "wood", bevel=0.001)
    # Head: block, beak, hammer, top spike.
    s.add(tower([(0.487, 0.0165, 0.015), (0.493, 0.0225, 0.019), (0.563, 0.0225, 0.019), (0.571, 0.0165, 0.014)], 8, 0.5), "steel", bevel=0.0018)
    beak = curve([(0.016, 0.529), (0.065, 0.533), (0.118, 0.523), (0.16, 0.499), (0.19, 0.462)], 12)
    s.add(sweep(beak, [0.0185 * (1 - (i / 12) ** 1.3) + 0.0008 for i in range(13)], [0.0125 * (1 - (i / 12) ** 1.5) + 0.0008 for i in range(13)], 0.75), "steel", angle=30)
    back = Matrix.Translation((-0.018, 0, 0.529)) @ Matrix.Rotation(-math.pi / 2, 4, "Y")
    s.add(lathe([(0.0, 0.0165), (0.012, 0.0138), (0.028, 0.0145), (0.036, 0.0215), (0.05, 0.0225), (0.053, 0.0205)], 8, False), "steel", back @ Matrix.Rotation(math.pi / 8, 4, "Z"), bevel=0.0014)
    for a, b in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        s.add(lathe([(0.049, 0.0088), (0.053, 0.0088), (0.0625, 0.0012)], 4, False), "steel", back @ Matrix.Translation((a * 0.0072, b * 0.0072, 0)) @ Matrix.Rotation(math.pi / 4, 4, "Z"), bevel=0.0006)
    s.add(sweep([(0.0185, 0.529), (0.026, 0.5295)], [0.0208, 0.0204], [0.0148, 0.0145], 0.5), "brass", bevel=0.001)
    s.add(lathe([(0.566, 0.0125), (0.572, 0.0135), (0.578, 0.0095), (0.625, 0.001)], 4, False), "steel", at(rz=45), bevel=0.0012)
    s.both(bolt(0.0082, 0.0052), "brass", on_face(0, 0.0185, 0.529), bevel=0.0009)
    # Straps down both flats, riveted through.
    strap = [(-0.0075, 0.31), (0, 0.292), (0.0075, 0.31), (0.0075, 0.5), (-0.0075, 0.5)]
    s.both(prism(strap, 0.0034), "iron", at(y=-0.0138), bevel=0.001)
    for z in (0.325, 0.385, 0.445):
        s.both(rivet(0.0042), "brass", on_face(0, 0.0153, z))
    s.add(tower([(0.268, 0.0142, 0.0128), (0.27, 0.0165, 0.015), (0.28, 0.0165, 0.015), (0.282, 0.0142, 0.0128)], 14, 0.85), "iron", angle=45)
    s.add(tower([(-0.066, 0.0162, 0.0152), (-0.03, 0.0174, 0.0164), (0.015, 0.0174, 0.0164), (0.066, 0.0166, 0.0154)]), "leather")
    for z in (0.062, -0.07):
        s.add(tower([(z, 0.0165, 0.0155), (z + 0.0015, 0.019, 0.0179), (z + 0.0075, 0.019, 0.0179), (z + 0.009, 0.0165, 0.0155)], 14), "iron", angle=45)
    s.add(lathe([(-0.104, 0.004), (-0.098, 0.0135), (-0.086, 0.0198), (-0.074, 0.0188), (-0.067, 0.0155)], 8, False), "iron", bevel=0.0013)
    return s, {}


WEAPONS = {"cutlass": cutlass, "dagger": dagger, "athame": athame, "mace": mace, "war_pick": war_pick}
FAMILY = {"cutlass": "blade", "dagger": "thrust", "athame": "thrust", "mace": "blunt", "war_pick": "blunt"}

if __name__ == "__main__":
    gs.main(WEAPONS, FAMILY.get)
