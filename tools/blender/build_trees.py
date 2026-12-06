"""Procedural tree doodads: wide-canopy "ashen" trees and palms, original designs.

Run inside Blender (exec this file). Globals read before running:
  BUILD   list of variant keys from VARIANTS (default: all)
  EXPORT  write .glb files to assets/models/doodads/grove/ (default False)
  REVIEW  png path for a contact sheet of everything built (default None)

Look: low-poly faceted geometry, colour painted into vertex colours (top light,
ground occlusion, per-clump hue jitter). One material per part; its base colour is
white so the vertex colours are the albedo (the "_w" suffix makes the Godot
post-import script turn vertex-colour albedo on). Blender: Z up, metres.
"""
import bpy
import bmesh
import math
import os
import random
from mathutils import Vector, Matrix, noise

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) if "__file__" in globals() else r"S:\projects\Project Aether"
OUT_DIR = os.path.join(ROOT_DIR, "assets", "models", "doodads", "grove")


# ---------------------------------------------------------------- helpers

def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def material(name, rough=0.85, two_sided=False):
    key = name + "_w"
    mat = bpy.data.materials.get(key)
    if mat:
        return mat
    mat = bpy.data.materials.new(key)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "paint"
    nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = 0.0
    mat.use_backface_culling = not two_sided
    return mat


def hsv(h, s, v):
    import colorsys
    return colorsys.hsv_to_rgb(h % 1.0, max(0.0, min(1.0, s)), max(0.0, min(1.0, v)))


class Mesh:
    """bmesh accumulator with a per-vertex paint colour (sRGB, stored linear)."""

    def __init__(self):
        self.bm = bmesh.new()
        self.col = {}

    def vert(self, co, rgb):
        v = self.bm.verts.new(co)
        self.col[v] = rgb
        return v

    def face(self, vs):
        try:
            return self.bm.faces.new(vs)
        except ValueError:
            return None

    def to_object(self, name, mat, parent, smooth=False):
        bm = self.bm
        bm.verts.index_update()
        me = bpy.data.meshes.new(name)
        layer = bm.loops.layers.color.new("paint")
        for f in bm.faces:
            f.smooth = smooth
            for loop in f.loops:
                r, g, b = self.col[loop.vert]
                loop[layer] = (r, g, b, 1.0)  # byte colour layers take sRGB
        bm.normal_update()
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = parent
        return ob


def frames(points):
    """Parallel-transport frames along a polyline: list of (tangent, normal, binormal)."""
    out = []
    t0 = (points[1] - points[0]).normalized()
    n = t0.orthogonal().normalized()
    for i, p in enumerate(points):
        if i == 0:
            t = t0
        elif i == len(points) - 1:
            t = (p - points[i - 1]).normalized()
        else:
            t = (points[i + 1] - points[i - 1]).normalized()
        n = (n - t * n.dot(t)).normalized()
        out.append((t, n, t.cross(n)))
    return out


def tube(m, points, radii, sides, color_fn, twist=0.0, wobble=0.0, seed=0, cap_top=True, flare=None):
    """Faceted tube along points. color_fn(height01, angle01, ring_index) -> rgb.
    flare(angle, ring_i) -> radius multiplier (buttress roots)."""
    fr = frames(points)
    rings = []
    for i, (p, r, (t, n, b)) in enumerate(zip(points, radii, fr)):
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides + twist * i
            rr = r * (1 + wobble * noise.noise(Vector((k * 0.9, i * 0.7, seed))))
            if flare:
                rr *= flare(a, i)
            d = n * math.cos(a) + b * math.sin(a)
            ring.append(m.vert(p + d * rr, color_fn(i / max(1, len(points) - 1), k / sides, i)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(sides):
            k2 = (k + 1) % sides
            m.face([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]])
    if cap_top:
        m.face(rings[-1])
    return rings


def bezier(p0, p1, p2, p3, n):
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        pts.append(p0 * u ** 3 + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t ** 3)
    return pts


def blob(m, centre, radii, color_fn, subdiv=1, jag=0.18, seed=0, flat_bottom=0.0, tufts=0.0, tuft_len=0.5):
    """Faceted leaf clump: an icosphere squashed to radii, jittered, optional flattened underside.
    tufts: chance per side/under face of a drooping leaf point (pyramid) replacing that face."""
    rnd = random.Random(seed)
    tmp = bmesh.new()
    bmesh.ops.create_icosphere(tmp, subdivisions=subdiv, radius=1.0)
    vmap = {}
    for v in tmp.verts:
        d = v.co.normalized()
        j = 1 + jag * noise.noise(d * 2.3 + Vector((seed, seed * 1.7, 0)))
        co = Vector((d.x * radii[0], d.y * radii[1], d.z * radii[2])) * j
        if flat_bottom and co.z < -radii[2] * flat_bottom:
            co.z = -radii[2] * flat_bottom + (co.z + radii[2] * flat_bottom) * 0.25
        vmap[v] = m.vert(centre + co, color_fn(d, centre + co))
    size = (radii[0] + radii[1]) * 0.5
    for f in tmp.faces:
        vs = [vmap[v] for v in f.verts]
        nz = f.normal.z
        if tufts and -0.75 < nz < 0.35 and rnd.random() < tufts:
            c = sum((v.co for v in vs), Vector()) / len(vs)
            d = (c - centre).normalized()
            tip_co = c + (Vector((d.x, d.y, 0)).normalized() * 0.45 + Vector((0, 0, -0.9))) * size * tuft_len * rnd.uniform(0.6, 1.2)
            tip = m.vert(tip_co, color_fn(Vector((d.x, d.y, -0.8)).normalized(), tip_co))
            for i in range(len(vs)):
                m.face([vs[i], vs[(i + 1) % len(vs)], tip])
        else:
            m.face(vs)
    tmp.free()


def strand(m, top, length, width, rgb_top, rgb_bot, seed=0, segs=4):
    """Hanging moss/vine: a thin 3-sided tapering prism that sways a little as it drops."""
    rnd = random.Random(seed)
    pts = [top]
    sway = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * length * 0.18
    for i in range(1, segs + 1):
        t = i / segs
        pts.append(top + Vector((0, 0, -length * t)) + sway * math.sin(t * 2.2))
    def col(h, a, i):
        t = i / segs
        return tuple(a0 * (1 - t) + b0 * t for a0, b0 in zip(rgb_top, rgb_bot))
    tube(m, pts, [width * (1 - 0.85 * i / segs) for i in range(segs + 1)], 3, col, cap_top=False)


# ---------------------------------------------------------------- ashen canopy tree

ASHEN_BARK = (0.33, 0.29, 0.33)       # grey-violet bark
ASHEN_LEAF_HUE = 0.74                  # violet; jitter toward teal per clump


def ashen_tree(name, seed=1, height=9.0, spread=4.6, limbs=4, leaf_hue=ASHEN_LEAF_HUE, leaf_sat=0.6, parent=None):
    rnd = random.Random(seed)
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    root.parent = parent

    bark = Mesh()
    leaves = Mesh()
    moss = Mesh()
    trunk_h = height * rnd.uniform(0.42, 0.5)
    base_r = height * 0.072
    lean = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)).normalized() * height * 0.05

    def bark_col(h, a, i, dark=0.0):
        streak = 0.5 + 0.5 * noise.noise(Vector((a * 9.0, h * 2.0, seed)))
        groove = 0.72 if (round(a * 16) % 2) else 1.0
        v = (0.5 + 0.5 * min(1.0, h * 1.6 + 0.1)) * (0.7 + 0.3 * streak) * groove * (1 - dark)
        mossy = max(0.0, 0.25 - h) * 1.6
        return tuple(c * v * (1 - mossy) + m * v * mossy for c, m in zip(ASHEN_BARK, (0.22, 0.3, 0.3)))

    # Trunk: S-curve with a twist, buttress flare at the foot.
    top = Vector((0, 0, trunk_h)) + lean
    pts = bezier(Vector((0, 0, -0.15)), Vector((0, 0, trunk_h * 0.35)) - lean * 0.6,
                 Vector((0, 0, trunk_h * 0.7)) + lean * 1.4, top, 7)
    radii = [base_r * (1.0 - 0.38 * (i / 7)) for i in range(8)]
    n_roots = rnd.choice((4, 5))
    root_phase = rnd.uniform(0, 6.28)

    def flare(a, i):
        if i > 2:
            return 1.0
        lobe = max(0.0, math.cos(n_roots * (a + root_phase) / 2.0) ** 2 * (1.0 if math.cos(n_roots * (a + root_phase) / 2.0) > 0 else 0.0))
        return 1.0 + (2.3, 0.95, 0.3)[i] * lobe
    tube(bark, pts, radii, 8, bark_col, twist=0.09, wobble=0.07, seed=seed, cap_top=False, flare=flare)

    # Limbs arc out and up from the top of the trunk; each ends in a canopy cluster.
    tips = []
    phase = rnd.uniform(0, 6.28)
    for li in range(limbs):
        ang = phase + 2 * math.pi * li / limbs + rnd.uniform(-0.35, 0.35)
        out = Vector((math.cos(ang), math.sin(ang), 0))
        reach = spread * rnd.uniform(0.62, 0.9)
        start = top - Vector((0, 0, trunk_h * rnd.uniform(0.0, 0.18)))
        end = start + out * reach + Vector((0, 0, height * rnd.uniform(0.28, 0.4)))
        c1 = start + out * reach * 0.25 + Vector((0, 0, height * 0.16))
        c2 = end - out * reach * 0.35 + Vector((0, 0, -height * 0.02))
        lp = bezier(start, c1, c2, end, 5)
        lr = [radii[-1] * 0.8 * (1 - 0.7 * i / 5) for i in range(6)]
        tube(bark, lp, lr, 6, lambda h, a, i: bark_col(0.6 + 0.4 * h, a, i), twist=0.12, wobble=0.05, seed=seed + li)
        tips.append((end, out))
        # A side twig off each limb, feeding a lower clump.
        if rnd.random() < 0.75:
            mid = lp[3]
            side = Vector((-out.y, out.x, 0)) * rnd.choice((-1, 1))
            tw_end = mid + (side * 0.8 + out * 0.6) * reach * 0.45 + Vector((0, 0, height * 0.06))
            tp = bezier(mid, mid + side * reach * 0.12 + Vector((0, 0, 0.3)), tw_end - side * 0.2, tw_end, 3)
            tube(bark, tp, [lr[3] * 0.7 * (1 - 0.7 * i / 3) for i in range(4)], 5, lambda h, a, i: bark_col(0.8, a, i), seed=seed + 30 + li)
            tips.append((tw_end, (side + out).normalized()))

    # Canopy: big flattened clumps over each tip, plus a crown clump, overlapping into one umbrella.
    canopy_top = max(t.z for t, _ in tips) + height * 0.12
    canopy_bot = min(t.z for t, _ in tips) - height * 0.08

    def leaf_col(hue, sat):
        def f(d, co):
            hgt = (co.z - canopy_bot) / max(0.1, canopy_top - canopy_bot)
            light = 0.2 + 0.36 * max(0.0, d.z) + 0.22 * hgt
            under = d.z < -0.3
            speck = 0.08 * noise.noise(co * 1.7)
            h = hue + 0.04 * noise.noise(co * 0.4 + Vector((seed, 0, 0))) + (0.06 if under else -0.02 * hgt)
            return hsv(h, sat * (1.15 - 0.3 * hgt), (light + speck) * (0.7 if under else 1.0) * 0.8)
        return f

    clumps = []
    for tip, out in tips:
        r = spread * rnd.uniform(0.36, 0.46)
        clumps.append((tip + Vector((0, 0, r * 0.15)), (r * rnd.uniform(1.0, 1.25), r * rnd.uniform(1.0, 1.25), r * rnd.uniform(0.55, 0.7)), True))
        # Satellite clump hanging past the tip: breaks the silhouette, adds the drooping fringe.
        sr = r * rnd.uniform(0.5, 0.65)
        clumps.append((tip + out * r * 0.9 + Vector((0, 0, -r * 0.3)), (sr, sr, sr * 0.65), True))
    # Inner layer between the limbs, lower and darker: gives the canopy depth from below.
    for k in range(limbs):
        a = phase + 2 * math.pi * (k + 0.5) / limbs
        p = top + Vector((math.cos(a), math.sin(a), 0)) * spread * 0.45 + Vector((0, 0, height * 0.16))
        ir = spread * rnd.uniform(0.3, 0.36)
        clumps.append((p, (ir, ir, ir * 0.6), False))
    cr = spread * 0.55
    clumps.append((top + Vector((0, 0, height * 0.4)), (cr, cr, cr * 0.5), False))
    for ci, (c, rad, outer) in enumerate(clumps):
        hue = leaf_hue + rnd.uniform(-0.05, 0.05)
        blob(leaves, c, rad, leaf_col(hue, leaf_sat + rnd.uniform(-0.08, 0.08)), subdiv=2 if max(rad) > spread * 0.3 else 1,
             jag=0.26, seed=seed * 13 + ci, flat_bottom=0.5, tufts=0.4 if outer else 0.15, tuft_len=0.38)
        # Hanging strands under the outer clumps.
        if outer:
            for s_i in range(rnd.randint(2, 4)):
                a = rnd.uniform(0, 6.28)
                off = Vector((math.cos(a) * rad[0], math.sin(a) * rad[1], 0)) * rnd.uniform(0.3, 0.8)
                st = c + off + Vector((0, 0, -rad[2] * 0.4))
                strand(moss, st, rnd.uniform(0.8, 2.2) * height / 9.0, 0.1,
                       hsv(hue - 0.2, leaf_sat * 0.45, 0.26), hsv(hue - 0.24, leaf_sat * 0.4, 0.16), seed=seed * 7 + ci * 5 + s_i)

    bark.to_object(name + "_bark", material("tree_bark_ashen"), root)
    leaves.to_object(name + "_leaves", material("tree_leaf_ashen", rough=0.95), root)
    moss.to_object(name + "_moss", material("tree_moss_ashen", rough=0.95), root)
    return root


# ---------------------------------------------------------------- palm

PALM_BARK = (0.52, 0.42, 0.30)


def palm_tree(name, seed=1, height=7.0, bend=1.8, fronds=8, frond_len=3.2, leaf_hue=0.26, leaf_sat=0.55, parent=None):
    rnd = random.Random(seed)
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    root.parent = parent
    bark = Mesh()
    leaves = Mesh()

    dirn = Vector((math.cos(seed * 2.1), math.sin(seed * 2.1), 0))
    segs = 20
    top = Vector((0, 0, height)) + dirn * bend
    pts = bezier(Vector((0, 0, -0.1)), Vector((0, 0, height * 0.45)), Vector((0, 0, height * 0.8)) + dirn * bend * 0.45, top, segs)
    base_r = 0.2 + height * 0.012
    radii = []
    for i in range(segs + 1):
        t = i / segs
        r = base_r * (1.3 - 0.5 * t) + base_r * 0.6 * max(0.0, 0.12 - t) / 0.12
        radii.append(r * (1.1 if i % 2 else 0.92))  # ring bands: alternate fat/thin rings

    def bark_col(h, a, i):
        band = 1.0 if i % 2 else 0.62
        v = (0.6 + 0.4 * h) * band * (0.9 + 0.1 * noise.noise(Vector((a * 7, i, seed))))
        return tuple(c * v for c in PALM_BARK)
    tube(bark, pts, radii, 7, bark_col, twist=0.05, seed=seed, cap_top=True)

    # Crown husk and a few coconuts.
    husk = lambda d, co: tuple(c * (0.55 + 0.3 * max(0, d.z)) for c in (0.45, 0.36, 0.22))
    blob(bark, top + Vector((0, 0, 0.05)), (base_r * 1.25, base_r * 1.25, base_r * 1.1), husk, subdiv=1, jag=0.1, seed=seed)
    for k in range(rnd.choice((0, 2, 3, 4))):
        a = rnd.uniform(0, 6.28)
        p = top + Vector((math.cos(a), math.sin(a), 0)) * base_r * 1.15 + Vector((0, 0, -0.18))
        blob(bark, p, (0.16, 0.16, 0.18), lambda d, co: tuple(c * (0.5 + 0.4 * max(0, d.z)) for c in (0.42, 0.33, 0.16)), subdiv=1, jag=0.05, seed=seed + k)

    # Fronds: arched rib with V-folded leaflet blade, serrated edge, tip droops.
    phase = rnd.uniform(0, 6.28)
    for fi in range(fronds):
        tier = fi % 2
        ang = phase + 2 * math.pi * fi / fronds + rnd.uniform(-0.15, 0.15)
        out = Vector((math.cos(ang), math.sin(ang), 0))
        side = Vector((-out.y, out.x, 0))
        L = frond_len * rnd.uniform(0.85, 1.1) * (0.85 if tier else 1.0)
        rise = rnd.uniform(0.35, 0.8) if tier else rnd.uniform(0.05, 0.4)
        n = 16
        rib = []
        for i in range(n + 1):
            t = i / n
            # Up then over: a parabola that droops past the middle.
            rib.append(top + out * L * t + Vector((0, 0, L * (rise * t - (0.55 + 0.25 * tier) * t * t))))
        hue = leaf_hue + rnd.uniform(-0.03, 0.03)
        prev = None
        for i, p in enumerate(rib):
            t = i / n
            w = L * 0.24 * math.sin(math.pi * min(1.0, t * 1.05)) + 0.02
            serr = 0.35 if i % 2 else 1.0
            fold = Vector((0, 0, -w * 0.6 * serr))           # leaflets hang down from the rib (V cross-section)
            light = 0.5 + 0.35 * (1 - t) * 0.5 + 0.25 * (rib[i].z - rib[-1].z) / max(0.1, L * 0.6)
            cm = hsv(hue, leaf_sat, min(1.0, light * 0.9))
            ce = hsv(hue + 0.02, leaf_sat * 0.9, min(1.0, light * 0.72))
            ring = (leaves.vert(p - side * w * serr + fold, ce), leaves.vert(p + Vector((0, 0, 0.03)), cm), leaves.vert(p + side * w * serr + fold, ce))
            if prev:
                leaves.face([prev[0], prev[1], ring[1], ring[0]])
                leaves.face([prev[1], prev[2], ring[2], ring[1]])
            prev = ring
        # Stalk from the crown to the blade.
        tube(bark, [top, rib[1]], [0.05, 0.035], 4, lambda h, a, i: (0.4, 0.42, 0.22), cap_top=False)

    bark.to_object(name + "_bark", material("tree_bark_palm"), root)
    leaves.to_object(name + "_fronds", material("tree_frond", rough=0.8, two_sided=True), root)
    return root


# ---------------------------------------------------------------- variants

VARIANTS = {
    "ashen_canopy_a": lambda p: ashen_tree("ashen_canopy_a", seed=3, height=9.5, spread=4.8, limbs=4, parent=p),
    "ashen_canopy_b": lambda p: ashen_tree("ashen_canopy_b", seed=11, height=8.0, spread=4.2, limbs=3, parent=p),
    "ashen_canopy_c": lambda p: ashen_tree("ashen_canopy_c", seed=27, height=11.0, spread=5.6, limbs=5, leaf_hue=0.72, parent=p),
    "ashen_teal": lambda p: ashen_tree("ashen_teal", seed=41, height=8.5, spread=4.4, limbs=4, leaf_hue=0.52, leaf_sat=0.5, parent=p),
    "palm_a": lambda p: palm_tree("palm_a", seed=2, height=7.0, bend=1.6, fronds=8, parent=p),
    "palm_b": lambda p: palm_tree("palm_b", seed=5, height=8.5, bend=2.6, fronds=9, frond_len=3.5, parent=p),
    "palm_short": lambda p: palm_tree("palm_short", seed=9, height=4.5, bend=0.6, fronds=7, frond_len=2.6, leaf_hue=0.22, parent=p),
}


def clear_previous():
    for ob in list(bpy.data.objects):
        if ob.name.split("_")[0] in ("ashen", "palm") or ob.name == "TREES":
            bpy.data.objects.remove(ob, do_unlink=True)
    for me in list(bpy.data.meshes):
        if me.users == 0:
            bpy.data.meshes.remove(me)


def export_glb(root, path):
    for ob in bpy.context.view_layer.objects:
        ob.select_set(False)
    root.select_set(True)
    for c in root.children_recursive:
        c.select_set(True)
    loc = root.location.copy()
    root.location = (0, 0, 0)
    bpy.context.view_layer.update()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_vertex_color="ACTIVE", export_animations=False)
    root.location = loc


def run():
    keys = globals().get("BUILD") or list(VARIANTS)
    clear_previous()
    built = []
    for i, k in enumerate(keys):
        ob = VARIANTS[k](None)
        ob.location = (i * 12.0, 0, 0)
        built.append(ob)
    bpy.context.view_layer.update()
    if globals().get("EXPORT"):
        for ob in built:
            export_glb(ob, os.path.join(OUT_DIR, ob.name + ".glb"))
    tris = {}
    for ob in built:
        tris[ob.name] = sum(sum(len(p.vertices) - 2 for p in c.data.polygons) for c in ob.children if c.type == "MESH")
    print("built", tris)
    return built


run()
