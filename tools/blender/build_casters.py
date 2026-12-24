"""Caster weapons and off-hand foci: Staff, Wand, Spell Gauntlet (and its left), Rod, Tome, Grimoire, Talisman, Fetish.
Same kit, look and options as build_swords.py. The off-hand ones stand in the left hand with their -Y side to the player.
    blender -b --factory-startup --python tools/blender/build_casters.py -- <name> [--review <dir>] [--draft] [--views hilt,full]
"""
import math
import os
import sys
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_greatswords as gs
from build_greatswords import (BRASS, FRONT, IRON, STEEL, Nodes, Sword, at, bolt, curve, lathe, lerps, loft, metal, on_face,
                               oval, prism, rivet, sweep, torus, tower, wrapped)
from build_swords import SILVER, ball, carved, rod, wired

ASH = ((0.2, 0.1, 0.045), (0.065, 0.03, 0.014), (0.31, 0.18, 0.09), 0.5, (1, 1, 0.1), 0.5)
DARK_WOOD = ((0.085, 0.036, 0.018), (0.025, 0.011, 0.007), (0.16, 0.078, 0.04), 0.5, (1, 1, 0.1), 0.48)
BONE = ((0.6, 0.5, 0.35), (0.27, 0.18, 0.1), (0.78, 0.69, 0.53), 0.3, (1, 1, 0.1), 0.45)
CLAY = ((0.62, 0.59, 0.52), (0.36, 0.32, 0.27), (0.78, 0.76, 0.7), 0.06, (1, 1, 1), 0.28)


# --- surfaces ---

def hide(name, base, dark, light, tool=None, gilt=(0.85, 0.6, 0.25)):
    """Bookbinder's leather: pebbled grain, rubbed edges. tool = (x, z, half width, half height): two gilt lines
    tooled round that panel."""
    n = Nodes(name)
    grain, worn = n.noise(520, 4, offset=2.0), n.step(0.45, 0.72, n.noise(34, 5, offset=5.0))
    col = n.mix(n.math("MULTIPLY", worn, 0.55), base, light)
    col = n.mix(n.math("MULTIPLY", n.step(0.52, 0.72, grain), 0.8), col, dark)
    col = n.mix(n.math("MULTIPLY", n.edges(0.003), 0.8), col, tuple(min(1.0, c * 1.8) for c in light))
    rough, met, h = n.math("ADD", 0.55, n.math("MULTIPLY", grain, 0.25)), 0.0, n.math("MULTIPLY", grain, 0.35)
    if tool:
        cx, cz, hw, hh = tool
        d = n.math("MAXIMUM", n.math("SUBTRACT", n.math("ABSOLUTE", n.math("SUBTRACT", n.x, cx)), hw), n.math("SUBTRACT", n.math("ABSOLUTE", n.math("SUBTRACT", n.z, cz)), hh))
        line = n.math("MAXIMUM", *(n.math("SUBTRACT", 1.0, n.step(w, w + 0.0004, n.math("ABSOLUTE", n.math("SUBTRACT", d, off)))) for off, w in ((0.0, 0.0008), (-0.0045, 0.0003))))
        line = n.math("MULTIPLY", line, n.step(0.3, 0.42, n.noise(210, 3, offset=8.0)))
        col = n.mix(line, col, gilt)
        rough, met = n.math("SUBTRACT", rough, n.math("MULTIPLY", line, 0.3)), n.math("MULTIPLY", line, 0.6)
        h = n.math("SUBTRACT", h, n.math("MULTIPLY", line, 0.8))
    col = n.mix(1.0, col, n.mix(n.step(0.1, 0.9, n.ao(0.012)), (0.3, 0.26, 0.24), (1, 1, 1)), "MULTIPLY")
    return n.done(col, rough, met, h, 0.0007)


def paper(name, base, dark):
    """The edge of a page block: leaves stacked through the book's thickness."""
    n = Nodes(name)
    leaf = n.noise(1100, 3, (0.012, 1, 0.012))
    foxed = n.step(0.5, 0.75, n.noise(45, 4, offset=3.0))
    col = n.mix(n.step(0.42, 0.66, leaf), base, dark)
    col = n.mix(n.math("MULTIPLY", foxed, 0.45), col, tuple(c * 0.6 for c in base))
    col = n.mix(1.0, col, n.mix(n.step(0.05, 0.85, n.ao(0.01)), (0.3, 0.24, 0.18), (1, 1, 1)), "MULTIPLY")
    return n.done(col, 0.85, 0.0, n.math("SUBTRACT", 0.0, leaf), 0.0007)


def feather(name, base, tip, z0, z1):
    """Barbs slanting off a pale quill, dark toward the tip (z0)."""
    n = Nodes(name)
    barb = n.math("ABSOLUTE", n.math("SINE", n.math("MULTIPLY", n.math("ADD", n.z, n.math("ABSOLUTE", n.x)), 1500)))
    col = n.mix(n.step(z0, z1, n.math("ADD", n.z, n.math("MULTIPLY", n.noise(80, 3), 0.012))), tip, base)
    col = n.mix(n.math("MULTIPLY", barb, 0.45), col, tuple(c * 0.35 for c in base))
    return n.done(col, 0.8, 0.0, barb, 0.0004)


# --- geometry ---

def crystal(r, up, down, waist=0.0, n=6):
    """A cut stone standing on its point."""
    return lathe([(-down, 0.0), (-down * 0.45, r * 0.86), (-waist, r), (waist + up * 0.12, r), (up * 0.62, r * 0.66), (up, 0.0)], n, False)


def facing(z, y):
    """Turns a crystal's axis to the player at height z, standing off y."""
    return Matrix.Translation((0, -y, z)) @ FRONT


def slab(x0, x1, z0, z1, depth):
    return prism([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], depth)


def collar(s, mat, z, r, h=0.01, n=16):
    s.add(lathe([(z - h / 2, r - 0.003), (z - h / 2 + 0.0015, r), (z + h / 2 - 0.0015, r), (z + h / 2, r - 0.003)], n), mat, angle=45)


def staff():
    """Unleash: a crystal hung inside two crossed brass rings, so it can throw from any side."""
    s = Sword("Staff", {
        "wood": carved("wood", *ASH), "brass": metal("brass", **BRASS), "iron": metal("iron", **IRON),
        "leather": wrapped("leather", (0.032, 0.04, 0.085), (0.01, 0.012, 0.026), (0.075, 0.09, 0.16), 0.019),
        "copper": wired("copper", (0.62, 0.27, 0.12), 0.0046),
    })
    for i in range(4):
        z0, z1 = -0.485 + 0.24 * i, -0.485 + 0.24 * (i + 1)
        s.add(tower([(z0, 0.0172 - 0.0006 * i, 0.0164 - 0.0006 * i), (z1, 0.0166 - 0.0006 * i, 0.0158 - 0.0006 * i)], 10), "wood", angle=50)
    for a, b in ((-0.08, 0.08), (-0.345, -0.195)):
        s.add(tower([(a, 0.0178, 0.017), ((a + b) / 2, 0.0186, 0.0177), (b, 0.0176, 0.0168)]), "leather")
        for z in (a, b):
            collar(s, "brass", z, 0.0202, 0.008, 14)
    s.add(lathe([(-0.53, 0.004), (-0.522, 0.0125), (-0.508, 0.0195), (-0.495, 0.0205), (-0.44, 0.0195), (-0.436, 0.0175)], 8, False), "iron", bevel=0.0014)
    # Neck: straps, a copper winding, then a turned cup.
    strap = [(-0.0058, 0.275), (0, 0.255), (0.0058, 0.275), (0.0058, 0.395), (-0.0058, 0.395)]
    for k in range(4):
        m = Matrix.Rotation(math.pi / 2 * k, 4, "Z")
        s.add(prism(strap, 0.003), "brass", m @ at(y=-0.0152), bevel=0.0009)
        s.add(rivet(0.0034), "iron", m @ on_face(0, 0.0166, 0.29))
    collar(s, "iron", 0.345, 0.0192, 0.01, 14)
    s.add(lathe([(0.393, 0.015), (0.397, 0.0195), (0.443, 0.0195), (0.447, 0.015)], 14), "copper", angle=60)
    for z in (0.392, 0.448):
        collar(s, "brass", z, 0.0222, 0.008)
    s.add(lathe([(0.45, 0.0165), (0.462, 0.0135), (0.474, 0.0145), (0.492, 0.0235), (0.499, 0.0245), (0.503, 0.021), (0.505, 0.0)], 16), "brass", angle=35)
    # Two rings on one centre, pinned where they cross, a stub claw above and below the stone.
    c = 0.571
    s.add(torus(Vector((0, 0, c)), 0.0655, 0.0052, 30, 8), "brass", angle=60)
    s.add(torus(Vector((0, 0, c)), 0.056, 0.0042, 26, 6), "brass", Matrix.Rotation(math.pi / 2, 4, "Z"), angle=60)
    for sg in (1, -1):
        s.add(lathe([(0.053, 0.0045), (0.056, 0.0098), (0.0665, 0.0105), (0.073, 0.008)], 10), "iron", Matrix.Translation((0, 0, c)) @ (Matrix() if sg > 0 else Matrix.Rotation(math.pi, 4, "X")), angle=40)
        for k in range(3):
            m = Matrix.Translation((0, 0, c)) @ Matrix.Rotation(2 * math.pi / 3 * k + 0.5, 4, "Z") @ (Matrix() if sg > 0 else Matrix.Rotation(math.pi, 4, "X"))
            s.add(rod([(0.003, 0, 0.056), (0.0085, 0, 0.044), (0.0125, 0, 0.032), (0.0115, 0, 0.021)], 0.0027, 0.001, 5, 5), "iron", m, angle=60)
        s.add(lathe([(-0.004, 0.0062), (0.0, 0.0085), (0.007, 0.0085), (0.0145, 0.0012)], 8, False), "iron", Matrix.Translation((sg * 0.0675, 0, c)) @ Matrix.Rotation(sg * math.pi / 2, 4, "Y"), bevel=0.0008)
    s.add(lathe([(0.0705, 0.0085), (0.076, 0.0088), (0.08, 0.0055), (0.086, 0.0068), (0.118, 0.0008)], 6, False), "brass", at(z=c), bevel=0.0009)
    s.glow(crystal(0.0225, 0.045, 0.045, 0.006), at(z=c), gem=True)
    return s, {"offhand_grip": (0, 0, -0.27)}


def wand():
    """Spell Library: a short dark wand bound in silver wire, a brass vine climbing to a stone held in three claws."""
    s = Sword("Wand", {
        "wood": carved("wood", *DARK_WOOD), "brass": metal("brass", **BRASS), "silver": metal("silver", **SILVER) if isinstance(SILVER, dict) else wired("silver", SILVER, 0.003),
        "wire": wired("wire", (0.62, 0.62, 0.64), 0.0034),
    })
    s.add(tower([(-0.055, 0.0128, 0.0122), (-0.02, 0.0156, 0.0148), (0.02, 0.0158, 0.015), (0.056, 0.0132, 0.0126)], 14), "wire")
    s.add(lathe([(-0.096, 0.003), (-0.091, 0.009), (-0.08, 0.0148), (-0.069, 0.0158), (-0.061, 0.0125), (-0.057, 0.0145), (-0.052, 0.0145), (-0.05, 0.012)], 12), "brass", angle=35)
    s.glow(ball(0.0065, 0.7, 8), at(z=-0.0965), gem=True)
    s.add(lathe([(0.05, 0.012), (0.053, 0.0168), (0.058, 0.0175), (0.062, 0.0145), (0.067, 0.0158), (0.072, 0.0115)], 14), "brass", angle=40)
    s.add(lathe([(0.068, 0.0108), (0.09, 0.0118), (0.13, 0.0098), (0.19, 0.0082), (0.252, 0.0072)], 10), "wood", angle=60)
    skin = lambda f: 0.0126 - 0.0044 * f ** 0.8                    # the vine's radius: just proud of the shaft
    vine = [(skin(f) * math.cos(a), skin(f) * math.sin(a), 0.076 + 0.168 * f) for f, a in ((i / 20, 5.2 * math.pi * i / 20) for i in range(21))]
    s.add(rod(vine, 0.0026, 0.0017, 44, 5), "brass", angle=70)
    for f, side in ((0.3, 1), (0.52, -1), (0.74, 1)):
        a = 5.2 * math.pi * f
        d = Matrix.Translation((0, 0, 0.076 + 0.168 * f)) @ Matrix.Rotation(a, 4, "Z")
        r = skin(f)
        s.add(rod([(r, 0, 0), (r + 0.0045, 0.002 * side, 0.005), (r + 0.0052, 0.005 * side, 0.0125)], 0.0025, 0.0004, 5, 5, 0.5), "brass", d, angle=60)
    s.add(lathe([(0.244, 0.0085), (0.248, 0.0115), (0.254, 0.0118), (0.258, 0.0085), (0.264, 0.0092), (0.268, 0.0062)], 12), "brass", angle=40)
    for k in range(3):
        s.add(rod([(0.006, 0, 0.259), (0.0142, 0, 0.27), (0.0152, 0, 0.286), (0.0088, 0, 0.301)], 0.0027, 0.0008, 8, 6), "brass", Matrix.Rotation(2 * math.pi / 3 * k + 0.4, 4, "Z"), angle=60)
    s.glow(crystal(0.0112, 0.026, 0.017, 0.002), at(z=0.286), gem=True)
    return s, {}


def rod_focus():
    """Passive: an engineer's conductor. Clay insulators, a lit glass tube, and a stone caged between four brass vanes."""
    s = Sword("Rod", {
        "iron": metal("iron", **{**IRON, "base": (0.13, 0.135, 0.15)}), "brass": metal("brass", **BRASS), "clay": carved("clay", *CLAY),
        "leather": wrapped("leather", (0.022, 0.02, 0.022), (0.007, 0.006, 0.007), (0.06, 0.055, 0.055), 0.0165),
        "copper": wired("copper", (0.62, 0.27, 0.12), 0.0044),
    })
    s.add(tower([(-0.066, 0.0148, 0.014), (0, 0.0166, 0.0157), (0.066, 0.015, 0.0142)], 14), "leather")
    s.add(lathe([(-0.106, 0.006), (-0.101, 0.0135), (-0.088, 0.0195), (-0.075, 0.0185), (-0.068, 0.0152)], 8, False), "brass", bevel=0.0012)
    collar(s, "brass", 0.069, 0.0186, 0.009)
    s.add(lathe([(0.07, 0.0125), (0.106, 0.0125)], 8, False), "iron", bevel=0.001)
    s.add(lathe([(0.1, 0.013), (0.104, 0.0168), (0.142, 0.0168), (0.146, 0.013)], 14), "copper", angle=60)
    for z in (0.099, 0.147):
        s.add(lathe([(z - 0.006, 0.0145), (z - 0.0045, 0.021), (z, 0.0228), (z + 0.0045, 0.021), (z + 0.006, 0.0145)], 14), "clay", angle=60)
    # Glass gauge between two caps.
    for z in (0.16, 0.21):
        s.add(lathe([(z - 0.006, 0.0135), (z - 0.004, 0.018), (z + 0.004, 0.018), (z + 0.006, 0.0135)], 14), "brass", angle=40)
    s.glow(lathe([(0.163, 0.0092), (0.207, 0.0092)], 10))
    for k in range(3):
        s.add(rod([(0.0148, 0, 0.158), (0.0148, 0, 0.212)], 0.0022, 0.0022, 1, 5), "iron", Matrix.Rotation(2 * math.pi / 3 * k + 0.52, 4, "Z"), angle=60)
    s.add(lathe([(0.214, 0.0145), (0.222, 0.0118), (0.232, 0.0135), (0.246, 0.0222), (0.252, 0.0228), (0.255, 0.018)], 14), "iron", angle=35)
    vane = [(0.011, 0.248), (0.026, 0.252), (0.0385, 0.272), (0.0415, 0.3), (0.0355, 0.33), (0.0175, 0.352), (0.009, 0.352), (0.013, 0.345), (0.0265, 0.326), (0.0305, 0.3), (0.0285, 0.278), (0.0205, 0.262), (0.011, 0.259)]
    for k in range(4):
        m = Matrix.Rotation(math.pi / 2 * k + math.pi / 4, 4, "Z")
        s.add(prism(vane, 0.0056), "brass", m, bevel=0.0013)
        s.add(rivet(0.0042), "iron", m @ Matrix.Translation((0.0405, 0, 0.3)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    s.add(lathe([(0.342, 0.0115), (0.346, 0.0148), (0.355, 0.0145), (0.36, 0.0085), (0.366, 0.0095), (0.382, 0.001)], 8, False), "iron", bevel=0.001)
    s.glow(crystal(0.0205, 0.036, 0.036, 0.007, 8), at(z=0.3), gem=True)
    return s, {}


def _book(s, w, z0, z1, th, board="cover", spine="spine", bands=5, square=0.006):
    """Boards, page block and a rounded spine on the grip axis, open edge toward +X."""
    for sg in (1, -1):
        s.add(slab(0.004, w, z0, z1, 0.0052), board, at(y=sg * (th / 2 - 0.0026)), bevel=0.0015)
    s.add(slab(0.002, w - square, z0 + square, z1 - square, th - 0.0096), "pages", bevel=0.0008)
    s.add(tower([(z0, 0.0125, th / 2 - 0.0005), (z1, 0.0125, th / 2 - 0.0005)], 16, 0.8), spine, at(x=0.004), bevel=0.0012, angle=50)
    for i in range(bands):
        z = z0 + (z1 - z0) * (i + 0.5) / bands
        s.add(tower([(z - 0.005, 0.0125, th / 2), (z - 0.003, 0.015, th / 2 + 0.0018), (z + 0.003, 0.015, th / 2 + 0.0018), (z + 0.005, 0.0125, th / 2)], 16, 0.8), spine, at(x=0.004), angle=60)


def _corners(s, mat, w, z0, z1, th, size, pin):
    for zc, up in ((z0, 1), (z1, -1)):
        tri = [(w + 0.0016, zc - 0.0016 * up), (w + 0.0016, zc + size * up), (w - size * 0.42, zc + size * 0.42 * up), (w - size, zc - 0.0016 * up)]
        for sg in (1, -1):
            s.add(prism(tri, 0.0082), mat, at(y=sg * (th / 2 - 0.0026)), bevel=0.0013)
        s.add(rivet(0.0036), pin, on_face(w - size * 0.27, th / 2 + 0.0012, zc + size * 0.27 * up))


def tome():
    """Spell Library: a scholar's book in blue leather with gilt lines, a sun boss set with a stone, and a clasp."""
    w, z0, z1, th = 0.165, -0.045, 0.195, 0.046
    cx, cz = 0.09, (z0 + z1) / 2
    blue = ((0.028, 0.05, 0.13), (0.01, 0.016, 0.045), (0.07, 0.11, 0.22))
    s = Sword("Tome", {
        "cover": hide("cover", *blue, tool=(cx, cz, w - cx - 0.012, (z1 - z0) / 2 - 0.012)), "spine": hide("spine", *blue),
        "pages": paper("pages", (0.72, 0.62, 0.44), (0.4, 0.3, 0.18)), "brass": metal("brass", **BRASS), "iron": metal("iron", **IRON),
        "ribbon": hide("ribbon", (0.3, 0.02, 0.02), (0.1, 0.008, 0.008), (0.45, 0.06, 0.05)),
    })
    _book(s, w, z0, z1, th)
    _corners(s, "brass", w, z0, z1, th, 0.036, "iron")
    f = th / 2
    # Sun boss: a ring, eight rays, a stone.
    for k in range(8):
        a = math.pi / 4 * k
        r = 0.041 if k % 2 == 0 else 0.034
        s.add(prism([(0.019, -0.0052), (r, 0), (0.019, 0.0052)], 0.0032), "brass", Matrix.Translation((cx, -f - 0.0006, cz)) @ Matrix.Rotation(a, 4, "Y"), bevel=0.0009)
    s.add(lathe([(-0.002, 0.0225), (0.0022, 0.0225), (0.0045, 0.0195), (0.0042, 0.0165), (0.002, 0.0145), (0.002, 0.0)], 20), "brass", Matrix.Translation((cx, -f, cz)) @ FRONT, angle=35)
    s.glow(lathe([(0.0, 0.0138), (0.0045, 0.0138), (0.0095, 0.0075), (0.0095, 0.0)], 8, False), Matrix.Translation((cx, -f, cz)) @ FRONT, gem=True)
    # Clasp across the open edge.
    s.add(slab(w - 0.028, w + 0.0042, cz - 0.0085, cz + 0.0085, th + 0.0036), "spine", bevel=0.0015)
    s.add(prism([(w - 0.036, cz), (w - 0.029, cz - 0.0125), (w - 0.016, cz - 0.0125), (w - 0.016, cz + 0.0125), (w - 0.029, cz + 0.0125)], 0.0042), "brass", at(y=-f - 0.0022), bevel=0.0012)
    s.add(slab(w + 0.0028, w + 0.0074, cz - 0.0115, cz + 0.0115, 0.019), "brass", bevel=0.0012)
    s.add(rivet(0.0044), "iron", on_face(w - 0.0235, f + 0.0042, cz))
    s.add(sweep(curve([(0.05, z0 + 0.01), (0.051, z0 - 0.012), (0.046, z0 - 0.03), (0.052, z0 - 0.05)], 8), [0.0052] * 9, [0.0007] * 9, 0.2), "ribbon", angle=60)
    return s, {}


def grimoire():
    """Dark Knowledge: a thick black book strapped shut in iron. The eye on the cover is awake, and ringed in teeth."""
    w, z0, z1, th = 0.162, -0.045, 0.195, 0.064
    cx, cz = 0.086, 0.078
    black = ((0.02, 0.014, 0.017), (0.007, 0.005, 0.006), (0.065, 0.04, 0.04))
    s = Sword("Grimoire", {
        "cover": hide("cover", *black), "spine": hide("spine", *black), "lid": hide("lid", (0.13, 0.035, 0.035), (0.04, 0.011, 0.012), (0.24, 0.085, 0.075)),
        "pages": paper("pages", (0.42, 0.32, 0.2), (0.16, 0.1, 0.06)), "iron": metal("iron", **{**IRON, "base": (0.16, 0.155, 0.155), "stain": (0.085, 0.045, 0.03)}),
        "bone": carved("bone", *BONE),
    })
    _book(s, w, z0, z1, th, bands=4, square=0.007)
    _corners(s, "iron", w, z0, z1, th, 0.04, "bone")
    f = th / 2
    for z in (z0 + 0.052, z1 - 0.052):
        s.add(slab(-0.0095, w + 0.0045, z - 0.0085, z + 0.0085, th + 0.0056), "iron", bevel=0.0018)
        for x in (0.018, 0.05, 0.122):
            s.add(rivet(0.0042), "bone", on_face(x, f + 0.0026, z))
    # Eye: dark ball in a slit of lids, teeth all round.
    m = Matrix.Translation((cx, -f, cz))
    s.add(lathe([(-0.003, 0.0265), (0.0015, 0.0265), (0.003, 0.0225), (0.001, 0.0)], 18), "cover", m @ FRONT, angle=40)
    arc = curve([(-0.0335, 0.0), (-0.018, 0.0125), (0.0, 0.0165), (0.018, 0.0125), (0.0335, 0.0)], 10)
    thick = [0.0024 + 0.0044 * math.sin(math.pi * i / 10) for i in range(11)]
    for sg in (1, -1):
        s.add(sweep([(x, z * sg) for x, z in arc], thick, [0.0052 + 0.0025 * math.sin(math.pi * i / 10) for i in range(11)], 0.6), "lid", m, angle=50)
    for k in range(14):
        a = 2 * math.pi * (k + 0.5) / 14
        x, z = 0.0415 * math.cos(a), 0.0285 * math.sin(a)
        d = Vector((math.cos(a), -0.55, math.sin(a))).normalized()
        s.add(lathe([(-0.004, 0.0034), (0.001, 0.0036), (0.0125, 0.0003)], 5), "bone", m @ Matrix.Translation((x * 0.93, 0, z * 0.93)) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(), angle=60)
    s.glow(lathe([(0.0, 0.0155), (0.004, 0.0142), (0.0068, 0.0095), (0.0078, 0.0)], 14), m @ FRONT, gem=True)
    s.add(prism([(0, -0.0125), (0.0026, 0), (0, 0.0125), (-0.0026, 0)], 0.003), "iron", m @ at(y=-0.0075))
    # Lock on the open edge.
    s.add(slab(w - 0.012, w + 0.0105, cz - 0.019, cz + 0.019, 0.03), "iron", bevel=0.002)
    s.add(lathe([(-0.002, 0.0072), (0.0016, 0.0072), (0.0028, 0.0055), (0.0012, 0.0045), (0.0012, 0.0)], 12), "bone", Matrix.Translation((w + 0.0105, 0, cz)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), angle=40)
    return s, {}


def talisman():
    """Stance Buff: a sun disc on a corded grip, raised in the hand like a ward, prayer beads hanging at its sides."""
    s = Sword("Talisman", {
        "brass": metal("brass", **BRASS), "dark": metal("dark", **{**BRASS, "base": (0.17, 0.095, 0.04), "stain": (0.05, 0.03, 0.018)}),
        "bone": carved("bone", *BONE), "cord": wrapped("cord", (0.2, 0.03, 0.022), (0.05, 0.009, 0.008), (0.34, 0.08, 0.06), 0.0068),
    })
    s.add(tower([(-0.052, 0.0128, 0.0122), (0, 0.0152, 0.0144), (0.052, 0.013, 0.0124)], 14), "cord")
    s.add(lathe([(-0.09, 0.002), (-0.085, 0.0075), (-0.074, 0.0135), (-0.063, 0.0138), (-0.056, 0.0105), (-0.052, 0.0138), (-0.047, 0.0125)], 12), "bone", angle=40)
    s.add(lathe([(0.048, 0.0125), (0.051, 0.0165), (0.057, 0.0165), (0.061, 0.0115), (0.072, 0.0092), (0.084, 0.0098), (0.092, 0.0135), (0.1015, 0.0125)], 14), "brass", angle=40)
    c = 0.137
    disc = Matrix.Translation((0, 0, c)) @ FRONT
    s.add(lathe([(-0.0055, 0.036), (-0.0042, 0.0385), (0.0042, 0.0385), (0.0055, 0.036), (0.003, 0.0325), (0.003, 0.0)], 32), "dark", disc, angle=35)
    s.add(torus(Vector((0, 0, c)), 0.0385, 0.0042, 32, 8), "brass", angle=60)
    for k in range(12):
        a = 2 * math.pi * k / 12
        if k == 9:                                                    # the grip is here
            continue
        long = k % 2 == 1
        ray = [(0.039, -0.0052 if long else -0.0038), (0.064 if long else 0.054, 0), (0.039, 0.0052 if long else 0.0038)]
        s.add(prism(ray, 0.0052), "brass", Matrix.Translation((0, 0, c)) @ Matrix.Rotation(-a, 4, "Y"), bevel=0.0011)
    # Both faces: a ring of bone studs round a stone in a star setting.
    for turn in (Matrix(), Matrix.Rotation(math.pi, 4, "Z")):
        m = turn @ disc
        for k in range(8):
            a = 2 * math.pi * (k + 0.5) / 8
            s.add(rivet(0.0034, 6), "bone", m @ Matrix.Translation((0.0275 * math.cos(a), 0.0275 * math.sin(a), 0.003)))
            s.add(prism([(0.012, -0.0032), (0.0225, 0), (0.012, 0.0032)], 0.003), "brass", turn @ Matrix.Translation((0, -0.0042, c)) @ Matrix.Rotation(math.pi / 4 * k, 4, "Y"))
        s.add(lathe([(0.0, 0.0158), (0.0062, 0.0158), (0.0078, 0.0138), (0.005, 0.0122), (0.005, 0.0)], 16), "brass", m, angle=40)
        s.glow(lathe([(0.004, 0.0122), (0.0078, 0.0118), (0.0125, 0.0062), (0.0125, 0.0)], 8, False), m, gem=True)
    # Beads from the ring's sides.
    for sg in (1, -1):
        for i in range(5):
            f = i / 4
            s.add(ball(0.0043 if i < 4 else 0.0058, 1.0, 7), "bone" if i % 2 == 0 else "dark", at(sg * (0.0405 + 0.004 * math.sin(math.pi * f)), -0.001, c - 0.02 - 0.0098 * i), angle=60)
        s.add(lathe([(-0.02, 0.0045), (-0.004, 0.0032), (0.0, 0.0014)], 7), "cord", at(sg * 0.0405, -0.001, c - 0.0655), angle=50)
    return s, {}


def fetish():
    """Status Amplifier: a small horned skull lashed to a crooked stick. Its eyes are lit; feathers, teeth and beads
    hang from the binding."""
    s = Sword("Fetish", {
        "wood": carved("wood", *DARK_WOOD), "bone": carved("bone", *BONE), "horn": carved("horn", (0.07, 0.052, 0.042), (0.022, 0.016, 0.014), (0.24, 0.18, 0.13), 0.5, (0.3, 0.3, 1), 0.4),
        "leather": wrapped("leather", (0.075, 0.028, 0.014), (0.02, 0.009, 0.006), (0.15, 0.06, 0.03), 0.0155),
        "cord": wrapped("cord", (0.3, 0.03, 0.02), (0.08, 0.01, 0.008), (0.45, 0.09, 0.06), 0.0046),
        "feather": feather("feather", (0.26, 0.24, 0.24), (0.035, 0.032, 0.04), 0.07, 0.125), "dark": metal("dark", (0.016, 0.012, 0.011), (0.008, 0.006, 0.006), (0.03, 0.025, 0.02), 0.8, 0.0, wear=0.0, brush=0.2),
    })
    s.add(rod([(0.0, 0, -0.095), (0.0, 0, -0.03), (0.0, 0, 0.06), (0.006, 0, 0.13), (-0.003, 0.004, 0.21), (0.003, 0.004, 0.31)], 0.0128, 0.0085, 14, 8), "wood", angle=60)
    s.add(rod([(0.004, 0.002, 0.115), (0.02, 0.005, 0.14), (0.026, 0.004, 0.168)], 0.0068, 0.003, 5, 6), "wood", angle=60)
    s.add(tower([(-0.056, 0.0146, 0.0142), (0, 0.0164, 0.0158), (0.056, 0.0146, 0.0142)], 14), "leather")
    s.add(tower([(0.135, 0.0145, 0.014), (0.15, 0.0175, 0.0168), (0.178, 0.0175, 0.0168), (0.19, 0.014, 0.0135)], 12), "cord")
    # Skull seen from the front: broad brow, long muzzle.
    y = -0.017
    rows = [(0.171, 0.0062, 0.0058, 0.0), (0.176, 0.0102, 0.0082, 0.0), (0.189, 0.0112, 0.0094, 0.0), (0.206, 0.0128, 0.0115, 0.001), (0.222, 0.0205, 0.0145, 0.003),
            (0.235, 0.0292, 0.0168, 0.004), (0.247, 0.0325, 0.0188, 0.004), (0.259, 0.0305, 0.0205, 0.004), (0.272, 0.0262, 0.0205, 0.005), (0.284, 0.0178, 0.0155, 0.006), (0.29, 0.0075, 0.0075, 0.006)]
    s.add(loft([[(px, py + y + c, pz) for px, py, pz in oval(rx, ry, z, 14, 0.85)] for z, rx, ry, c in rows], True), "bone", angle=60)
    for sg in (1, -1):
        eye = Matrix.Translation((sg * 0.0165, y - 0.0085, 0.241)) @ Vector((sg * 0.55, -1, 0.05)).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
        s.add(lathe([(-0.004, 0.0098), (0.0036, 0.0098), (0.0052, 0.0082), (0.0026, 0.0068), (0.0014, 0.0)], 12), "bone", eye, angle=50)
        s.add(lathe([(0.0, 0.0071), (0.0032, 0.0071), (0.0021, 0.0)], 10), "dark", eye)
        s.glow(ball(0.0038, 1.0, 8), eye @ at(z=0.0036))
        s.add(prism([(0.0012, 0.18), (0.0048, 0.183), (0.0052, 0.194), (0.0022, 0.203)], 0.006), "dark", Matrix.Translation((0, y - 0.0072, 0)) @ Matrix.Diagonal((sg, 1, 1, 1)))
        s.add(rod([(sg * 0.021, y + 0.004, 0.268), (sg * 0.044, y + 0.006, 0.281), (sg * 0.062, y + 0.001, 0.306), (sg * 0.058, y - 0.008, 0.337), (sg * 0.043, y - 0.012, 0.352)], 0.0088, 0.0008, 13, 8), "horn", angle=60)
        s.add(lathe([(-0.004, 0.0085), (0.0, 0.0108), (0.005, 0.0098)], 9), "bone", Matrix.Translation((sg * 0.0245, y + 0.004, 0.2705)) @ Vector((sg, 0, 0.5)).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4(), angle=60)
    for i in range(5):                                                # upper teeth
        s.add(lathe([(-0.0075, 0.0004), (0.0, 0.0018), (0.002, 0.0018)], 5), "bone", at((i - 2) * 0.0037, y - 0.0052 + 0.0008 * abs(i - 2), 0.1725))
    # Hanging things.
    leaf = [(0, 0), (0.0062, -0.012), (0.0088, -0.034), (0.0068, -0.055), (0, -0.071), (-0.0058, -0.052), (-0.0078, -0.032), (-0.0055, -0.012)]
    for x, yy, tilt, k in ((-0.017, -0.004, 20, 1.0), (-0.012, -0.013, 7, 0.85), (0.017, -0.006, -17, 0.95), (0.012, 0.012, -30, 0.8), (-0.011, 0.012, 32, 0.8)):
        m = Matrix.Translation((x, yy, 0.152)) @ Matrix.Rotation(math.radians(tilt), 4, "Y")
        s.add(prism([(px * k, pz * k) for px, pz in leaf], 0.0014), "feather", m)
        s.add(rod([(0, -0.0006, 0.008), (0, -0.0008, -0.03 * k), (0, -0.0006, -0.066 * k)], 0.0013, 0.0005, 3, 5), "bone", m, angle=60)
    for i in range(4):
        s.add(ball(0.0046 - 0.0003 * i, 1.0, 7), "horn" if i % 2 else "bone", at(0.003 + 0.0012 * i, -0.0185, 0.139 - 0.0092 * i), angle=60)
    s.add(lathe([(-0.021, 0.0003), (-0.008, 0.0036), (0.001, 0.0034)], 7), "bone", at(0.0072, -0.0185, 0.1055), angle=60)
    return s, {}


def _segment(p, q, w, d, square=0.62, n=8):
    """A finger plate from p to q, half width w, half depth d, waisted at the ends."""
    p, q = Vector(p), Vector(q)
    t = (q - p).normalized()
    side = Vector((1, 0, 0))
    side = (side - t * side.dot(t)).normalized()
    out = t.cross(side)
    rows = []
    for f, k in ((0.0, 0.78), (0.14, 1.0), (0.82, 0.96), (1.0, 0.74)):
        c = p.lerp(q, f)
        rows.append([c + side * x * k + out * y * k for x, y, _ in oval(w, d, 0, n, square)])
    return loft(rows, True)


def _gauntlet(left):
    """Mana Stars: a closed fist in dark plate. The stone on the back feeds a lit channel to every knuckle, so each
    punch throws. Knuckles at +Z, back of the hand toward the player (-Y), thumb inward."""
    s = Sword("Spell Gauntlet L" if left else "Spell Gauntlet", {
        "plate": metal("plate", (0.062, 0.07, 0.1), (0.028, 0.03, 0.042), (0.5, 0.52, 0.58), 0.3, 0.55, brush=0.6, wear=1.0),
        "brass": metal("brass", **BRASS), "leather": hide("leather", (0.075, 0.034, 0.02), (0.022, 0.01, 0.007), (0.15, 0.075, 0.045)),
        "copper": wired("copper", (0.62, 0.27, 0.12), 0.0042), "clay": carved("clay", *CLAY),
    })
    s.weapon_type, s.hide_hand = "Spell Gauntlet" + (" (left)" if left else ""), True
    body = lambda rows, c=0.0, n=14, p=0.72: loft([[(x, y + cy, z) for x, y, _ in oval(rx, ry, 0, n, p)] for z, rx, ry, cy in rows], True)
    # Leather hand under everything.
    s.add(body([(-0.07, 0.031, 0.026, 0.004), (-0.045, 0.031, 0.022, 0.007), (0.0, 0.0365, 0.021, 0.009), (0.045, 0.039, 0.021, 0.01), (0.058, 0.036, 0.017, 0.009)]), "leather", angle=60)
    # Back plates: three lames toward the knuckles, each over the next.
    for z0, z1, rx, lift in ((-0.05, -0.012, 0.0385, 0.0), (-0.018, 0.024, 0.0425, 0.0014), (0.018, 0.056, 0.0455, 0.003)):
        def arch(z, k):
            top = [((rx * k) * math.cos(a), 0.006 - (0.029 + lift) * k * math.sin(a) ** 0.8, z) for a in (math.pi * (0.04 + 0.92 * i / 8) for i in range(9))]
            return top + [(x * 0.93, y + 0.0035, z) for x, y, _ in reversed(top)]
        s.add(loft([arch(z0, 0.965), arch(z0 + 0.004, 1.0), arch(z1 - 0.004, 1.0), arch(z1, 0.965)], True), "plate", angle=35)
    # Fingers curled into the palm, a brass stud on each knuckle.
    for k in range(4):
        x, sz = (k - 1.5) * 0.0222, (0.94, 1.03, 1.0, 0.88)[k]        # index is on the thumb's side
        kn = (x, -0.017, 0.062)
        joints = [kn, (x * 0.98, 0.012, 0.062 + 0.026 * sz), (x * 0.95, 0.04, 0.066), (x * 0.94, 0.041, 0.034), (x * 0.94, 0.026, 0.024)]
        for (p, q), (w, d) in zip(zip(joints, joints[1:]), ((0.0108, 0.0102), (0.0104, 0.0096), (0.0098, 0.009), (0.0088, 0.008))):
            s.add(_segment(p, q, w * sz, d * sz), "plate", angle=40)
        for j in joints[1:3]:
            s.add(rod([(j[0] - 0.0105 * sz, j[1], j[2]), (j[0] + 0.0105 * sz, j[1], j[2])], 0.0072 * sz, 0.0072 * sz, 1, 7), "leather", angle=50)
        d = Vector((0, -0.62, 1)).normalized()
        base = Matrix.Translation((x, -0.0195, 0.063)) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        s.add(lathe([(-0.006, 0.0112), (0.0035, 0.0112), (0.0065, 0.0088), (0.0062, 0.0062), (0.0045, 0.0)], 10), "brass", base, angle=40)
        s.glow(lathe([(0.004, 0.0062), (0.0075, 0.0052), (0.0105, 0.0)], 6, False), base, gem=True)
        # Channel from the stone out to it.
        a, b = Vector((x * 0.42, 0, 0.018)), Vector((x * 0.96, 0, 0.0535))
        n = Vector((-(b - a).z, 0, (b - a).x)).normalized() * 0.0012
        lift = -0.0262 + abs(k - 1.5) * 0.0022
        s.glow(prism([(a + n).xz[:], (b + n).xz[:], (b - n).xz[:], (a - n).xz[:]], 0.0045), at(y=lift, rx=0))
    # Thumb lies across the fingers' side.
    thumb = [(-0.036, 0.006, -0.018), (-0.0515, 0.018, 0.012), (-0.05, 0.034, 0.042), (-0.034, 0.05, 0.058)]
    for (p, q), (w, d) in zip(zip(thumb, thumb[1:]), ((0.0132, 0.0125), (0.0118, 0.011), (0.0105, 0.0095))):
        s.add(_segment(p, q, w, d), "plate", angle=40)
    s.add(ball(0.0115, 0.9, 9), "leather", at(*thumb[1]), angle=60)
    # The stone, in a ring on the back.
    face = Matrix.Translation((0, -0.0235, 0.0)) @ FRONT
    s.add(lathe([(-0.004, 0.0215), (0.006, 0.0215), (0.0092, 0.0185), (0.0085, 0.0158), (0.005, 0.0145), (0.005, 0.0)], 18), "brass", face, angle=38)
    s.glow(lathe([(0.004, 0.0142), (0.0092, 0.0138), (0.0155, 0.0072), (0.0155, 0.0)], 8, False), face, gem=True)
    for k in range(4):
        a = math.pi / 4 + math.pi / 2 * k
        s.add(rivet(0.0034), "plate", face @ Matrix.Translation((0.0195 * math.cos(a), 0.0195 * math.sin(a), 0.0075)))
    # Wrist and flared cuff with a rolled brass rim; copper leads run up into the stone.
    s.add(body([(-0.066, 0.034, 0.031, 0.0), (-0.061, 0.037, 0.034, 0.0), (-0.048, 0.037, 0.034, 0.0), (-0.043, 0.034, 0.031, 0.0)], p=0.85), "brass", angle=45)
    s.add(body([(-0.158, 0.069, 0.066, 0.0), (-0.142, 0.063, 0.06, 0.0), (-0.1, 0.047, 0.044, 0.0), (-0.07, 0.0378, 0.0348, 0.0), (-0.062, 0.034, 0.031, 0.0)], n=16, p=0.85), "plate", angle=40)
    s.add(body([(-0.167, 0.067, 0.064, 0.0), (-0.164, 0.0725, 0.0695, 0.0), (-0.157, 0.0725, 0.0695, 0.0), (-0.153, 0.067, 0.064, 0.0)], n=16, p=0.85), "brass", angle=50)
    s.add(body([(-0.109, 0.0495, 0.0465, 0.0), (-0.106, 0.0525, 0.0495, 0.0), (-0.099, 0.05, 0.047, 0.0), (-0.096, 0.0455, 0.0425, 0.0)], n=16, p=0.85), "brass", angle=50)
    for sg in (1, -1):
        s.add(rod([(sg * 0.023, -0.0605, -0.14), (sg * 0.021, -0.05, -0.1), (sg * 0.0205, -0.041, -0.06), (sg * 0.016, -0.0365, -0.028), (sg * 0.0105, -0.03, -0.012)], 0.0038, 0.0034, 10, 5), "copper", angle=70)
        s.add(lathe([(-0.006, 0.0052), (-0.004, 0.0078), (0.004, 0.0078), (0.006, 0.0052)], 10), "clay", at(sg * 0.023, -0.0605, -0.137, rx=-20), angle=50)
    ridge = [(0, -0.146), (0.0058, -0.134), (0.0045, -0.118), (-0.0045, -0.118), (-0.0058, -0.134)]
    s.glow(prism(ridge, 0.006), Matrix.Translation((0, -0.0565, -0.13)) @ Matrix.Rotation(math.radians(-20), 4, "X") @ Matrix.Translation((0, 0, 0.13)), gem=True)
    if left:
        for ob in s.parts + s.glows:
            ob.data.transform(Matrix.Diagonal((-1, 1, 1, 1)))
            ob.data.flip_normals()
    return s, {}


CASTERS = {"staff": staff, "wand": wand, "rod": rod_focus, "tome": tome, "grimoire": grimoire, "talisman": talisman, "fetish": fetish,
           "spell_gauntlet": lambda: _gauntlet(False), "spell_gauntlet_left": lambda: _gauntlet(True)}
FAMILY = {"staff": "staff", "wand": "wand", "spell_gauntlet": "fist", "spell_gauntlet_left": "fist"}

if __name__ == "__main__":
    gs.main(CASTERS, lambda key: FAMILY.get(key, "focus"))
