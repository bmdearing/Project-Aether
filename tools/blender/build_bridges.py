"""Bridge modules for the open world's roads (levels/world/WorldBridges.gd), original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_bridges.py -- [name ...]
Writes assets/models/doodads/bridges/<name>.glb. Built from building_kit.py with the buildings' shared textures.

Modules run along X, SPAN (timber) or STONE_SPAN metres from joint to joint, deck top at z 0, road WIDTH
wide. The game puts them end to end, stretched a little to fit and sheared to follow
the deck's slope, so nothing may stick out past the joints except cutwaters.
  stone_span   half a pier at each joint, one arch between, parapets
  timber_span  trestle bents at the joints, planks, rails
  *_end        the bank: abutment and gate pillars with lanterns, deck ends at x 0
  map_bridge   the World Map's symbol: one humpbacked bridge, 1 unit long and wide (vertex colours only)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import building_kit  # noqa: E402
from building_kit import *  # noqa: E402,F403

OUT = os.path.join(HERE, "..", "..", "assets", "models", "doodads", "bridges")
SPAN = 12.0         # timber
STONE_SPAN = 18.0
WIDTH = 7.0
PIER = 1.6          # half thickness of a pier along the road
FOOT = -26.0        # piers go this deep
building_kit.TILES["cutstone"] = 4.5        # a whole number to a span, so the courses run on over the joints
WOOD = (0.95, 0.82, 0.68)
DARK = (0.62, 0.52, 0.44)


def one_block(b):
    """UVs that put one block of the cut stone sheet (4 by 8, building_textures.py) on a quad."""
    c, r = b.rnd.randrange(4), 2 * b.rnd.randrange(4)
    return [(c / 4, r / 8), ((c + 1) / 4, r / 8), ((c + 1) / 4, (r + 1) / 8), (c / 4, (r + 1) / 8)]


def damp(z):
    """Darker towards the water and below it."""
    return grey(0.5 + 0.5 * max(0.0, min(1.0, (z + 13.0) / 11.0)))


def stone_span():
    b = Build("stone_span", 7)
    h = STONE_SPAN / 2
    w = WIDTH / 2 + 0.55
    spring, crown = -6.4, -1.15
    n = 14
    open_h = h - PIER
    arch = [(-open_h * math.cos(math.pi * i / n), spring + (crown - spring) * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for side in (-1, 1):
        y = side * w

        def f(mat, pts, tint, uv=None):
            """Points as seen on the -Y side; turned round for the other."""
            if side > 0:
                pts, tint = pts[::-1], tint[::-1] if isinstance(tint, list) else tint
                uv = uv[::-1] if uv else None
            b.face(mat, pts, tint, uv=uv)
        # Wall over the arch and over the half piers.
        for i in range(n):
            (x0, z0), (x1, z1) = arch[i], arch[i + 1]
            f("cutstone", [(x0, y, z0), (x1, y, z1), (x1, y, 0), (x0, y, 0)], [damp(z0), damp(z1), grey(0.98), grey(0.98)])
            # A raised ring of stones round the arch.
            mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
            d = Vector((mx / open_h ** 2, 0, (mz - spring) / (crown - spring) ** 2)).normalized()
            t = Vector((x1 - x0, 0, z1 - z0)) * 0.485
            o = Vector((0, side * 0.14, 0))
            p, q, up = Vector((mx, y, mz)) - t + o, Vector((mx, y, mz)) + t + o, d * 0.62
            tone = b.tone(grey(0.98), 0.08)
            f("cutstone", [p, q, q + up, p + up], tone, one_block(b))
            for e0, e1 in ((p, q), (q, q + up), (q + up, p + up), (p + up, p)):
                f("cutstone", [e1, e0, e0 - o, e1 - o], grey(0.75))
        for e in (-1, 1):
            xa, xb = sorted((e * open_h, e * h))
            f("cutstone", [(xa, y, spring), (xb, y, spring), (xb, y, 0), (xa, y, 0)], [damp(spring), damp(spring), grey(0.98), grey(0.98)])
        # String course, parapet, coping stones.
        yi = side * (WIDTH / 2)
        lo, hi = sorted((y - side * 0.1, y + side * 0.22))
        b.box("stone", (-h, lo, -0.28), (h, hi, 0.06), grey(1.0), skip="xX", spread=0)
        lo, hi = sorted((yi, y))
        b.box("cutstone", (-h, lo, 0.0), (h, hi, 0.85), grey(1.0), skip="xXzZ", spread=0)
        k = 9
        lo, hi = sorted((yi - side * 0.1, y + side * 0.14))
        for i in range(k):
            x0 = -h + STONE_SPAN * i / k
            b.box("stone", (x0 + 0.015, lo, 0.85), (x0 + STONE_SPAN / k - 0.015, hi, 1.08 + b.rnd.uniform(-0.015, 0.015)), grey(1.0), spread=0.08)
    for i in range(n):          # underside of the arch
        (x0, z0), (x1, z1) = arch[i], arch[i + 1]
        b.face("cutstone", [(x0, w, z0), (x1, w, z1), (x1, -w, z1), (x0, -w, z0)], grey(0.85))
    # Half piers with pointed cutwaters.
    zs = [spring, -10.0, -15.0, FOOT]
    for e in (-1, 1):
        xj, xi = e * h, e * open_h
        for za, zb in zip(zs, zs[1:]):
            ca, cb = damp(za), damp(zb)

            def wall(p, q):
                """From p to q going round the pier; e turns it over."""
                pts, cols = [(*p, zb), (*q, zb), (*q, za), (*p, za)], [cb, cb, ca, ca]
                b.face("cutstone", pts if e < 0 else pts[::-1], cols if e < 0 else cols[::-1])
            wall((xj, -w - 1.5), (xi, -w))
            wall((xi, -w), (xi, w))
            wall((xi, w), (xj, w + 1.5))
        for side in (-1, 1):
            # Sloped cap of the cutwater, running up into the wall.
            p = [(xi, side * w, spring), (xj, side * w, spring + 1.7), (xj, side * (w + 1.5), spring)]
            b.face("stone", p if e * side > 0 else p[::-1], grey(0.95))
            # Buttress strip up to the string course.
            y0, y1 = sorted((side * (w - 0.05), side * (w + 0.3)))
            x0, x1 = sorted((xj, xj - e * 0.55))
            b.box("cutstone", (x0, y0, spring + 0.6), (x1, y1, -0.28), grey(1.0), skip="X" if e > 0 else "x", spread=0)
    # Road: setts, worn where the wheels run.
    ys = [-WIDTH / 2, -1.95, -1.65, -1.15, -0.85, 0.85, 1.15, 1.65, 1.95, WIDTH / 2]
    ks = [0.72, 0.8, 0.6, 0.6, 0.8, 0.8, 0.6, 0.6, 0.8, 0.72]
    for y0, y1, k0, k1 in zip(ys, ys[1:], ks, ks[1:]):
        b.face("setts", [(-h, y0, 0), (h, y0, 0), (h, y1, 0), (-h, y1, 0)], [grey(k0), grey(k0), grey(k1), grey(k1)])
    return b


def lantern(b, x, y, z):
    b.box("metal", (x - 0.08, y - 0.08, z), (x + 0.08, y + 0.08, z + 0.5), IRON, skip="z")
    b.box("metal", (x - 0.3, y - 0.3, z + 0.5), (x + 0.3, y + 0.3, z + 0.58), IRON)
    b.box("glass", (x - 0.2, y - 0.2, z + 0.58), (x + 0.2, y + 0.2, z + 1.05), WHITE, skip="zZ", spread=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box("metal", (x + sx * 0.24 - 0.04, y + sy * 0.24 - 0.04, z + 0.58), (x + sx * 0.24 + 0.04, y + sy * 0.24 + 0.04, z + 1.05), IRON, skip="zZ")
    b.box("metal", (x - 0.34, y - 0.34, z + 1.05), (x + 0.34, y + 0.34, z + 1.14), IRON)
    b.box("metal", (x - 0.16, y - 0.16, z + 1.14), (x + 0.16, y + 0.16, z + 1.32), IRON, skip="z")


def stone_end():
    """The bank side is -X; the deck starts at x 0."""
    b = Build("stone_end", 8)
    w = WIDTH / 2 + 0.55
    b.box("cutstone", (-3.0, -w - 0.3, FOOT), (0.0, w + 0.3, -0.04), grey(0.9), skip="zZ", spread=0)
    b.face("setts", [(-3.0, -w - 0.3, -0.04), (0.0, -w - 0.3, -0.04), (0.0, w + 0.3, -0.04), (-3.0, w + 0.3, -0.04)], grey(0.72))
    for side in (-1, 1):
        c = side * (w + 0.25)
        b.box("cutstone", (-1.7, c - 0.95, -5.0), (0.1, c + 0.95, 0.3), grey(1.0), skip="z", spread=0.04)
        b.box("cutstone", (-1.45, c - 0.7, 0.3), (-0.05, c + 0.7, 2.5), grey(1.0), skip="zZ", spread=0.04)
        b.box("stone", (-1.65, c - 0.9, 2.5), (0.15, c + 0.9, 2.8), grey(1.0), spread=0.04)
        b.box("cutstone", (-1.25, c - 0.5, 2.8), (-0.25, c + 0.5, 3.0), grey(1.0), skip="z", spread=0.04)
        lantern(b, -0.75, c, 3.0)
        # Wing wall running back into the bank.
        y0, y1 = sorted((side * WIDTH / 2, side * w))
        b.box("cutstone", (-3.0, y0, -5.0), (-1.45, y1, 0.75), grey(0.95), skip="zX", spread=0)
        b.box("stone", (-3.05, y0 - 0.1, 0.75), (-1.45, y1 + 0.1, 0.95), grey(1.0), spread=0.04)
    return b


def timber_span():
    b = Build("timber_span", 9)
    h = SPAN / 2
    w = WIDTH / 2
    # Stringers and planks.
    for y in (-w + 0.4, -w / 3, w / 3, w - 0.4):
        b.box("timber", (-h, y - 0.16, -0.62), (h, y + 0.16, -0.14), DARK, skip="xX")
    n = 26
    for i in range(n):
        x0 = -h + SPAN * i / n
        lift = b.rnd.uniform(-0.025, 0.0)
        b.box("timber", (x0 + 0.02, -w - b.rnd.uniform(0.05, 0.3), -0.14 + lift), (x0 + SPAN / n - 0.02, w + b.rnd.uniform(0.05, 0.3), lift), WOOD, spread=0.18)
    # One bent at the middle and one at each joint (each module draws its left one).
    for x in (-h + 0.22, 0.0):
        b.box("timber", (x - 0.2, -w - 0.35, -1.0), (x + 0.2, w + 0.35, -0.62), DARK)
        for y, s in ((-w + 0.15, -1), (0, 0), (w - 0.15, 1)):
            b.beam("timber", (x, y + s * 2.0, FOOT), (x, y, -1.0), 0.42, tint=WOOD)
        b.beam("timber", (x + 0.24, -w - 0.55, -4.6), (x + 0.24, w - 0.1, -1.4), 0.2, tint=DARK)
        b.beam("timber", (x - 0.24, w + 0.55, -4.6), (x - 0.24, -w + 0.1, -1.4), 0.2, tint=DARK)
    # Rails.
    for side in (-1, 1):
        y = side * w
        for i in range(4):
            x = -h + SPAN * (i + 0.5) / 4
            b.box("timber", (x - 0.11, y - 0.11, -0.6), (x + 0.11, y + 0.11, 1.12 + b.rnd.uniform(-0.04, 0.04)), WOOD)
        b.box("timber", (-h, y - 0.08, 0.92), (h, y + 0.08, 1.06), WOOD, skip="xX")
        b.box("timber", (-h, y - 0.05, 0.46), (h, y + 0.05, 0.6), WOOD, skip="xX")
    return b


def timber_end():
    b = Build("timber_end", 10)
    w = WIDTH / 2
    b.box("timber", (-0.5, -w - 0.4, -7.0), (0.0, w + 0.4, -0.02), DARK, (0, 1, 0), skip="z")
    for side in (-1, 1):
        y = side * (w + 0.35)
        b.box("timber", (-0.55, y - 0.27, -7.0), (0.0, y + 0.27, 2.7), WOOD, skip="z")
        b.box("timber", (-0.62, y - 0.34, 2.7), (0.07, y + 0.34, 2.85), DARK)
        lantern(b, -0.28, y, 2.85)
    return b


# ---------------------------------------------------------------- the World Map's symbol

def shade(rgb, k):
    return tuple(max(0.0, min(1.0, c * k)) for c in rgb)


def quad(m, pts, cols):
    m.face([m.vert(Vector(p), c) for p, c in zip(pts, cols)])


def plain_box(m, lo, hi, rgb, under=0.6):
    """Axis box; bottom darker than top."""
    vs = []
    for z, k in ((lo[2], under), (hi[2], 1.0)):
        for x, y in ((lo[0], lo[1]), (hi[0], lo[1]), (hi[0], hi[1]), (lo[0], hi[1])):
            vs.append((Vector((x, y, z)), shade(rgb, k)))
    for q, f in (((3, 2, 1, 0), 0.7), ((4, 5, 6, 7), 1.08), ((0, 1, 5, 4), 0.92), ((1, 2, 6, 5), 0.86), ((2, 3, 7, 6), 0.92), ((3, 0, 4, 7), 0.86)):
        m.face([m.vert(vs[i][0], shade(vs[i][1], f)) for i in q])


def map_bridge():
    """Unit symbol: 1 long (X), 1 wide (Y); its deck humps to z 0.16, the ends at 0."""
    src = open(os.path.join(HERE, "build_trees.py"), encoding="utf8").read()
    trees = {"__file__": os.path.join(HERE, "build_trees.py"), "__name__": "trees"}
    exec(compile(src[:src.rindex("\nrun()")], "build_trees.py", "exec"), trees)
    root = trees["new_root"]("map_bridge", None)
    m = trees["Mesh"]()
    n = 12
    hump = lambda x: 0.16 * (1 - (2 * x) ** 2)
    for i in range(n):
        x0, x1 = -0.5 + i / n, -0.5 + (i + 1) / n
        z0, z1 = hump(x0), hump(x1)
        deck = shade((0.62, 0.52, 0.4), 1.0 if i % 2 else 0.9)
        quad(m, [(x0, -0.36, z0), (x1, -0.36, z1), (x1, 0.36, z1), (x0, 0.36, z0)], [deck] * 4)
        for side in (-1, 1):
            a, b = sorted((side * 0.36, side * 0.5))
            top = 0.09
            quad(m, [(x0, a, z0 + top), (x1, a, z1 + top), (x1, b, z1 + top), (x0, b, z0 + top)], [(0.86, 0.82, 0.74)] * 4)
            yi, yo = side * 0.36, side * 0.5
            p = [(x0, yi, z0), (x0, yi, z0 + top), (x1, yi, z1 + top), (x1, yi, z1)]
            quad(m, p if side < 0 else p[::-1], [(0.6, 0.57, 0.52)] * 4)
            # Outer wall with two arches cut into its foot.
            def foot(x):
                u = (abs(x) - 0.23) / 0.17
                return -0.25 if abs(u) >= 1 else -0.25 + 0.3 * math.sqrt(1 - u * u)
            p = [(x0, yo, foot(x0)), (x1, yo, foot(x1)), (x1, yo, z1 + top), (x0, yo, z0 + top)]
            quad(m, p if side < 0 else p[::-1], [(0.5, 0.48, 0.44), (0.5, 0.48, 0.44), (0.72, 0.69, 0.63), (0.72, 0.69, 0.63)] if side < 0 else [(0.72, 0.69, 0.63), (0.72, 0.69, 0.63), (0.5, 0.48, 0.44), (0.5, 0.48, 0.44)])
    for x in (-0.47, 0.47):
        for side in (-1, 1):
            plain_box(m, (x - 0.05, side * 0.45 - 0.09, -0.3), (x + 0.05, side * 0.45 + 0.09, 0.26), (0.84, 0.8, 0.72))
    m.to_object("map_bridge_stone", trees["material"]("bridge_map"), root)
    return root


TARGETS = {f.__name__: f for f in (stone_span, stone_end, timber_span, timber_end, map_bridge)}


def main():
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or TARGETS:
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
        made = TARGETS[name]()
        root = made.finish(reach=2.0) if isinstance(made, Build) else made
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(OUT, name + ".glb")), use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
        print("built", name, sum(sum(len(p.vertices) - 2 for p in c.data.polygons) for c in root.children))


if __name__ == "__main__":
    main()
