"""Bridge modules for the open world's roads (levels/world/WorldBridges.gd), original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_bridges.py -- [review.png]
Writes assets/models/doodads/bridges/*.glb.

Modules run along X, SPAN (timber) or STONE_SPAN metres from joint to joint, deck top at z 0, road WIDTH
wide. The game puts them end to end, stretched a little to fit and sheared to follow
the deck's slope, so nothing may stick out past the joints except cutwaters.
  stone_span   half a pier at each joint, one arch between, parapets
  timber_span  trestle bents at the joints, planks, rails
  *_end        the bank: abutment and gate pillars with lanterns, deck ends at x 0
  map_bridge   the World Map's symbol: one humpbacked bridge, 1 unit long and wide
"""
import bpy
import math
import os
import random
import sys
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(HERE, "build_trees.py"), encoding="utf8").read()
_ns = {"__file__": os.path.join(HERE, "build_trees.py"), "__name__": "trees"}
exec(compile(_src[:_src.rindex("\nrun()")], "build_trees.py", "exec"), _ns)
Mesh, material, new_root, export_glb = _ns["Mesh"], _ns["material"], _ns["new_root"], _ns["export_glb"]
OUT = os.path.join(_ns["ROOT_DIR"], "assets", "models", "doodads", "bridges")

SPAN = 12.0         # timber
STONE_SPAN = 18.0
WIDTH = 7.0
PIER = 1.6          # half thickness of a pier along the road
FOOT = -26.0        # piers go this deep
STONE = (0.45, 0.43, 0.39)
TRIM = (0.55, 0.52, 0.46)
PAVE = (0.33, 0.31, 0.29)
WOOD = (0.42, 0.31, 0.21)
DARK = (0.27, 0.2, 0.15)
IRON = (0.2, 0.2, 0.22)

rnd = random.Random(7)


def shade(rgb, k):
    return tuple(max(0.0, min(1.0, c * k)) for c in rgb)


def box(m, lo, hi, rgb, jitter=0.0, under=0.6):
    """Axis box; bottom darker than top, each box its own tone."""
    t = 1.0 + rnd.uniform(-jitter, jitter)
    vs = []
    for z, k in ((lo[2], under), (hi[2], 1.0)):
        for x, y in ((lo[0], lo[1]), (hi[0], lo[1]), (hi[0], hi[1]), (lo[0], hi[1])):
            vs.append((Vector((x, y, z)), shade(rgb, t * k)))
    for q, f in (((3, 2, 1, 0), 0.7), ((4, 5, 6, 7), 1.08), ((0, 1, 5, 4), 0.92), ((1, 2, 6, 5), 0.86), ((2, 3, 7, 6), 0.92), ((3, 0, 4, 7), 0.86)):
        m.face([m.vert(vs[i][0], shade(vs[i][1], f)) for i in q])


def quad(m, pts, cols):
    m.face([m.vert(Vector(p), c) for p, c in zip(pts, cols)])


def depth_shade(z):
    return 0.45 + 0.55 * max(0.0, min(1.0, (z + 14.0) / 14.0))


def stone_span():
    root = new_root("stone_span", None)
    s, pave = Mesh(), Mesh()
    h = STONE_SPAN / 2
    w = WIDTH / 2 + 0.55
    spring, crown = -6.4, -1.15
    n = 14
    open_h = h - PIER
    arch = [(-open_h * math.cos(math.pi * i / n), spring + (crown - spring) * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for side in (-1, 1):
        y = side * w
        # Spandrel wall above the arch.
        for i in range(n):
            (x0, z0), (x1, z1) = arch[i], arch[i + 1]
            p = [(x0, y, z0), (x1, y, z1), (x1, y, 0), (x0, y, 0)]
            c = [shade(STONE, 0.7), shade(STONE, 0.7), STONE, STONE]
            quad(s, p if side < 0 else p[::-1], c if side < 0 else c[::-1])
            # Voussoirs: a raised ring of stones round the arch.
            mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
            d = Vector((mx / open_h ** 2, 0, (mz - spring) / (crown - spring) ** 2)).normalized()
            t = Vector((x1 - x0, 0, z1 - z0)) * 0.46
            tone = shade(TRIM, rnd.uniform(0.82, 1.05))
            o = Vector((0, side * 0.14, 0))
            c0 = Vector((mx, y, mz))
            a, b = c0 - t + o, c0 + t + o
            up = d * 0.62
            front = [a, b, b + up, a + up]
            quad(s, front if side < 0 else front[::-1], [tone] * 4)
            for e0, e1 in ((a, b), (b, b + up), (b + up, a + up), (a + up, a)):
                q = [e1, e0, e0 - o, e1 - o]
                quad(s, q if side < 0 else q[::-1], [shade(tone, 0.6)] * 4)
        # String course under the parapet, then the parapet with coping stones.
        box(s, (-h, min(y, y + side * 0.22), -0.28), (h, max(y, y + side * 0.22), 0.06), TRIM, 0.05)
        yi = side * (WIDTH / 2)
        box(s, (-h, min(yi, y), 0.0), (h, max(yi, y), 0.85), STONE, 0.04)
        k = 9
        for i in range(k):
            x0 = -h + STONE_SPAN * i / k
            y0, y1 = sorted((yi - side * 0.1, y + side * 0.14))
            box(s, (x0 + 0.03, y0, 0.85), (x0 + STONE_SPAN / k - 0.03, y1, 1.08 + rnd.uniform(-0.02, 0.02)), TRIM, 0.12)
    # Arch underside.
    for i in range(n):
        (x0, z0), (x1, z1) = arch[i], arch[i + 1]
        quad(s, [(x0, w, z0), (x1, w, z1), (x1, -w, z1), (x0, -w, z0)], [shade(STONE, 0.45)] * 4)
    # Half piers with pointed cutwaters.
    for e in (-1, 1):
        xj, xi = e * h, e * open_h
        zs = [spring, -10.0, -15.0, FOOT]
        for i in range(3):
            za, zb = zs[i], zs[i + 1]
            ca, cb = shade(STONE, depth_shade(za) * 0.85), shade(STONE, depth_shade(zb) * 0.85)
            p = [(xi, w, za), (xi, -w, za), (xi, -w, zb), (xi, w, zb)]
            quad(s, p if e < 0 else p[::-1], [ca, ca, cb, cb])
            for side in (-1, 1):
                nose = (xj, side * (w + 1.5))
                p = [(xi, side * w, za), (nose[0], nose[1], za), (nose[0], nose[1], zb), (xi, side * w, zb)]
                flip = (e * side) < 0
                quad(s, p if not flip else p[::-1], [ca, ca, cb, cb])
        for side in (-1, 1):
            # Sloped cap of the cutwater, running up into the spandrel.
            tri = [Vector((xi, side * w, spring)), Vector((xj, side * (w + 1.5), spring)), Vector((xj, side * w, spring + 1.7))]
            f = tri if (e * side) > 0 else tri[::-1]
            s.face([s.vert(p, shade(TRIM, 0.8)) for p in f[::-1]])
            # Buttress strip up to the string course.
            y0, y1 = sorted((side * w, side * (w + 0.3)))
            x0, x1 = sorted((xj, xj - e * 0.55))
            box(s, (x0, y0, spring + 0.6), (x1, y1, -0.28), TRIM, 0.05)
    # Paved deck: rows of setts.
    rows = 24
    for i in range(rows):
        x0 = -h + STONE_SPAN * i / rows
        x1 = x0 + STONE_SPAN / rows
        cols = 9
        for k in range(cols):
            y0 = -WIDTH / 2 + WIDTH * k / cols
            y1 = y0 + WIDTH / cols
            rut = 0.82 if k in (2, 6) else 1.0
            c = shade(PAVE, rnd.uniform(0.82, 1.1) * rut)
            quad(pave, [(x0, y0, 0), (x1, y0, 0), (x1, y1, 0), (x0, y1, 0)], [c] * 4)
    s.to_object("stone_span_stone", material("bridge_stone"), root)
    pave.to_object("stone_span_paving", material("bridge_paving"), root)
    return root


def lantern(m, iron, glow, x, y, z):
    box(iron, (x - 0.08, y - 0.08, z), (x + 0.08, y + 0.08, z + 0.5), IRON)
    box(iron, (x - 0.3, y - 0.3, z + 0.5), (x + 0.3, y + 0.3, z + 0.58), IRON)
    box(glow, (x - 0.2, y - 0.2, z + 0.58), (x + 0.2, y + 0.2, z + 1.05), (1.0, 0.78, 0.42), under=1.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(iron, (x + sx * 0.24 - 0.04, y + sy * 0.24 - 0.04, z + 0.58), (x + sx * 0.24 + 0.04, y + sy * 0.24 + 0.04, z + 1.05), IRON)
    box(iron, (x - 0.34, y - 0.34, z + 1.05), (x + 0.34, y + 0.34, z + 1.14), IRON)
    box(iron, (x - 0.16, y - 0.16, z + 1.14), (x + 0.16, y + 0.16, z + 1.32), IRON)


def stone_end():
    """The bank side is -X; the deck starts at x 0."""
    root = new_root("stone_end", None)
    s, iron, glow = Mesh(), Mesh(), Mesh()
    w = WIDTH / 2 + 0.55
    box(s, (-3.0, -w - 0.3, FOOT), (0.0, w + 0.3, -0.04), STONE, under=0.4)
    for side in (-1, 1):
        c = side * (w + 0.25)
        box(s, (-1.7, c - 0.95, -5.0), (0.1, c + 0.95, 0.3), TRIM, 0.04)
        box(s, (-1.45, c - 0.7, 0.3), (-0.05, c + 0.7, 2.5), STONE, 0.04, under=0.85)
        box(s, (-1.65, c - 0.9, 2.5), (0.15, c + 0.9, 2.8), TRIM, 0.04)
        box(s, (-1.25, c - 0.5, 2.8), (-0.25, c + 0.5, 3.0), STONE, 0.04)
        lantern(s, iron, glow, -0.75, c, 3.0)
        # Wing wall running back into the bank.
        y0, y1 = sorted((side * WIDTH / 2, side * w))
        box(s, (-3.0, y0, -5.0), (-1.45, y1, 0.75), STONE, 0.04, under=0.5)
        box(s, (-3.05, y0 - 0.1, 0.75), (-1.45, y1 + 0.1, 0.95), TRIM, 0.04)
    s.to_object("stone_end_stone", material("bridge_stone"), root)
    iron.to_object("stone_end_iron", material("bridge_iron", rough=0.5), root)
    glow.to_object("stone_end_glow", material("bridge_glow"), root)
    return root


def beam(m, a, b, t, rgb):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = d.cross(Vector((1, 0, 0)))
    if u.length < 0.1:
        u = d.cross(Vector((0, 1, 0)))
    u = u.normalized() * t / 2
    v = d.cross(u).normalized() * t / 2
    tone = rnd.uniform(0.85, 1.1)
    r0 = [a + u + v, a - u + v, a - u - v, a + u - v]
    r1 = [p + (b - a) for p in r0]
    for i in range(4):
        j = (i + 1) % 4
        k = (1.0, 0.85, 0.7, 0.9)[i] * tone
        m.face([m.vert(r0[i], shade(rgb, k * depth_shade(r0[i].z))), m.vert(r0[j], shade(rgb, k * depth_shade(r0[j].z))),
                m.vert(r1[j], shade(rgb, k * depth_shade(r1[j].z))), m.vert(r1[i], shade(rgb, k * depth_shade(r1[i].z)))])
    m.face([m.vert(p, shade(rgb, tone)) for p in r1])
    m.face([m.vert(p, shade(rgb, tone * 0.7)) for p in r0[::-1]])


def timber_span():
    root = new_root("timber_span", None)
    m = Mesh()
    h = SPAN / 2
    w = WIDTH / 2
    # Stringers and planks.
    for y in (-w + 0.4, -w / 3, w / 3, w - 0.4):
        box(m, (-h, y - 0.16, -0.62), (h, y + 0.16, -0.14), DARK, 0.06)
    n = 26
    for i in range(n):
        x0 = -h + SPAN * i / n
        lift = rnd.uniform(-0.025, 0.0)
        box(m, (x0 + 0.02, -w - rnd.uniform(0.05, 0.3), -0.14 + lift), (x0 + SPAN / n - 0.02, w + rnd.uniform(0.05, 0.3), lift), WOOD, 0.2)
    # One bent at the middle and one at each joint (each module draws its left one).
    for x in (-h + 0.22, 0.0):
        box(m, (x - 0.2, -w - 0.35, -1.0), (x + 0.2, w + 0.35, -0.62), DARK, 0.06)
        for y, s in ((-w + 0.15, -1), (0, 0), (w - 0.15, 1)):
            beam(m, (x, y + s * 2.0, FOOT), (x, y, -1.0), 0.42, WOOD)
        beam(m, (x + 0.24, -w - 0.55, -4.6), (x + 0.24, w - 0.1, -1.4), 0.2, DARK)
        beam(m, (x - 0.24, w + 0.55, -4.6), (x - 0.24, -w + 0.1, -1.4), 0.2, DARK)
    # Rails.
    for side in (-1, 1):
        y = side * w
        for i in range(4):
            x = -h + SPAN * (i + 0.5) / 4
            box(m, (x - 0.11, y - 0.11, -0.6), (x + 0.11, y + 0.11, 1.12 + rnd.uniform(-0.04, 0.04)), WOOD, 0.1)
        box(m, (-h, y - 0.08, 0.92), (h, y + 0.08, 1.06), WOOD, 0.08)
        box(m, (-h, y - 0.05, 0.46), (h, y + 0.05, 0.6), WOOD, 0.08)
    m.to_object("timber_span_wood", material("bridge_wood"), root)
    return root


def timber_end():
    root = new_root("timber_end", None)
    m, iron, glow = Mesh(), Mesh(), Mesh()
    w = WIDTH / 2
    box(m, (-0.5, -w - 0.4, -7.0), (0.0, w + 0.4, -0.02), DARK, 0.05, under=0.5)
    for side in (-1, 1):
        y = side * (w + 0.35)
        box(m, (-0.55, y - 0.27, -7.0), (0.0, y + 0.27, 2.7), WOOD, 0.05, under=0.6)
        box(m, (-0.62, y - 0.34, 2.7), (0.07, y + 0.34, 2.85), DARK)
        lantern(m, iron, glow, -0.28, y, 2.85)
    m.to_object("timber_end_wood", material("bridge_wood"), root)
    iron.to_object("timber_end_iron", material("bridge_iron", rough=0.5), root)
    glow.to_object("timber_end_glow", material("bridge_glow"), root)
    return root


def map_bridge():
    """Unit symbol: 1 long (X), 1 wide (Y); its deck humps to z 0.16, the ends at 0."""
    root = new_root("map_bridge", None)
    m = Mesh()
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
            box(m, (x - 0.05, side * 0.45 - 0.09, -0.3), (x + 0.05, side * 0.45 + 0.09, 0.26), (0.84, 0.8, 0.72))
    m.to_object("map_bridge_stone", material("bridge_map"), root)
    return root


def review(path, objs):
    sc = bpy.context.scene
    x = 0.0
    for ob, dx in objs:
        ob.location = (x, 0, 0)
        x += dx
    sc.render.resolution_x, sc.render.resolution_y = 1400, 700
    for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = e
            break
        except TypeError:
            pass
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (0.8, 0.2, 0.6)
    sc.collection.objects.link(sun)
    wd = bpy.data.worlds.new("w")
    wd.use_nodes = True
    next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.35, 0.42, 0.5, 1)
    sc.world = wd
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    tgt = Vector((x * 0.42, 0, -1.5))
    cam.location = tgt + Vector((-8, -34, 13))
    cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 26
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    built = [stone_end(), stone_span(), timber_span(), timber_end(), map_bridge()]
    for ob in built:
        export_glb(ob, os.path.join(OUT, ob.name + ".glb"))
        print(ob.name, sum(sum(len(p.vertices) - 2 for p in c.data.polygons) for c in ob.children))
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if args:
        built[4].scale = (6, 4, 6)
        review(args[0], list(zip(built, (9.0, 17.0, 8.0, 7.0, 0))))


main()
