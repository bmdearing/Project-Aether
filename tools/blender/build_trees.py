"""Procedural flora doodads (original designs): ashen canopy trees, palms, broadleaf, pines,
acacias, dead trees, thorns, bushes, grass, flowers, ferns, reeds, lilypads, mushrooms, cactus.

Run inside Blender (exec this file). Globals read before running:
  BUILD   list of variant keys from VARIANTS (default: all)
  EXPORT  write .glb files to assets/models/doodads/grove/ (default False)
  REVIEW  png path for a contact sheet of everything built (default None)

Look: crowns are cards of painted leaves (leaf_textures.py) round smooth dark cores,
lit as one soft mass; trunks and branches are smooth tubes wrapped in painted bark
(bark_textures.py), grain running along them. Colour is painted into vertex colours (top
light, ground occlusion, per-clump hue jitter). One material per part; its base colour is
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
        self.uv = {}      # leaf cards: place on the leaf sheet
        self.uv2 = {}     # (random number of the card, flutter 0..1; -1 = solid core)
        self.nrm = {}     # shading normal, where it isn't the face's own
        self.bark = {}    # face -> its corners' places on the bark sheet

    def vert(self, co, rgb, uv=None, uv2=None, nrm=None):
        v = self.bm.verts.new(co)
        self.col[v] = rgb
        if uv is not None:
            self.uv[v], self.uv2[v] = uv, uv2
        if nrm is not None:
            self.nrm[v] = nrm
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
        uvs = [(bm.loops.layers.uv.new(n), d) for n, d in (("UVMap", self.uv), ("Leaf", self.uv2))] if self.uv else []
        bark_uv = bm.loops.layers.uv.new("UVMap") if self.bark else None
        for f in bm.faces:
            f.smooth = smooth or bool(self.nrm)
            if bark_uv:
                # Knobs with no grain of their own (coconuts, husks) take the sheet flat on.
                places = self.bark.get(f) or [((v.co.x + v.co.y) * 0.8, v.co.z * 0.8) for v in f.verts]
                for loop, place in zip(f.loops, places):
                    loop[bark_uv].uv = place
            for uv_layer, d in uvs:
                for loop in f.loops:
                    loop[uv_layer].uv = d.get(loop.vert, (0.5, 0.5) if d is self.uv else (0.5, -1.0))
            for loop in f.loops:
                r, g, b = self.col[loop.vert]
                loop[layer] = (r, g, b, 1.0)  # byte colour layers take sRGB
        bm.normal_update()
        normals = [self.nrm.get(v, v.normal).copy() for v in bm.verts] if self.nrm else None
        bm.to_mesh(me)
        bm.free()
        if normals:
            me.normals_split_custom_set_from_vertices(normals)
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


def tube(m, points, radii, sides, color_fn, twist=0.0, wobble=0.0, seed=0, cap_top=True, flare=None, sheet=0.0):
    """Tube along points. color_fn(height01, angle01, ring_index) -> rgb.
    flare(angle, ring_i) -> radius multiplier (buttress roots).
    sheet: about how many metres one bark sheet covers; wraps it round the tube, grain along it."""
    fr = frames(points)
    if sheet:
        # A whole number of sheets round, and the same stretch along, so the bark stays square.
        girth = 2 * math.pi * sum(radii) / len(radii)
        around = max(1, round(girth / sheet))
        run = random.Random("%s %.3f" % (seed, points[-1].x)).random()
        along = [run]
        for p, q in zip(points[:-1], points[1:]):
            along.append(along[-1] + (q - p).length * around / girth)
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
            f = m.face([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]])
            if sheet and f:
                u0, u1 = around * k / sides, around * (k + 1) / sides
                m.bark[f] = [(u0, along[i]), (u1, along[i]), (u1, along[i + 1]), (u0, along[i + 1])]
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


CELL = 0.485  # leaf_textures.py: share of the sheet one cluster covers


def cell_uv(k, u, v):
    """Place (u, v up) in cluster k (0-3) of a leaf sheet."""
    return ((1 - CELL) * (k % 2) + u * CELL, (1 - CELL) * (k // 2) + v * CELL)


def core(m, centre, radii, color_fn, crown, subdiv=1, jag=0.2, seed=0, shade=0.32):
    """The dark smooth heart of a clump: stops you seeing through between the leaves."""
    tmp = bmesh.new()
    bmesh.ops.create_icosphere(tmp, subdivisions=subdiv, radius=1.0)
    vmap = {}
    for v in tmp.verts:
        d = v.co.normalized()
        j = 1 + jag * noise.noise(d * 2.3 + Vector((seed, seed * 1.7, 0)))
        co = centre + Vector((d.x * radii[0], d.y * radii[1], d.z * radii[2])) * j
        vmap[v] = m.vert(co, tuple(c * shade for c in color_fn(d, co)), (0.5, 0.5), (0.5, -1.0), soft_normal(co, centre, radii, crown))
    for f in tmp.faces:
        m.face([vmap[v] for v in f.verts])
    tmp.free()


def soft_normal(co, centre, radii, crown):
    """Normal of the clump's ellipsoid leaning to the whole crown's, so leaves shade as a mass."""
    q = co - centre
    n = Vector((q.x / radii[0] ** 2, q.y / radii[1] ** 2, q.z / radii[2] ** 2))
    n = n.normalized() if n.length > 1e-6 else Vector((0, 0, 1))
    c = co - crown
    return (n * 0.65 + (c.normalized() if c.length > 1e-6 else n) * 0.35 + Vector((0, 0, 0.12))).normalized()


def leaf_clump(m, centre, radii, color_fn, crown, cards, size, seed=0, droop=0.35, heart=0.72, subdiv=1, lit=1.0):
    """A clump of foliage: cards of painted leaves all over an ellipsoid, tips outward,
    round a dark core. size: card edge in metres. color_fn(direction, place) -> rgb."""
    rnd = random.Random(seed * 31 + 7)
    centre = Vector(centre)
    if heart:
        core(m, centre, [r * heart for r in radii], color_fn, crown, subdiv, seed=seed)
    for d in fib_dirs(cards, rnd.uniform(0, 6.28)):
        d = (d + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.22).normalized()
        k = rnd.uniform(0.78, 1.0)
        p = centre + Vector((d.x * radii[0], d.y * radii[1], d.z * radii[2])) * k
        n = Vector((d.x / radii[0], d.y / radii[1], d.z / radii[2])).normalized()
        face = (n + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.6).normalized()
        grow = Vector((d.x, d.y, 0.25 - droop)) + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.55
        grow = grow - face * grow.dot(face)
        if grow.length < 0.05:
            grow = face.orthogonal()
        grow.normalize()
        side = grow.cross(face)
        s = size * rnd.uniform(0.8, 1.2)
        cell, flip, r = rnd.randrange(4), rnd.random() < 0.5, rnd.random()
        tone = rnd.uniform(0.94, 1.07) * (0.8 + 0.2 * (k - 0.78) / 0.22) * lit
        vs = []
        for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)):
            # Slightly cupped: the corners bend back round the clump.
            co = p + side * (u - 0.5) * s + grow * (v - 0.45) * s - n * s * (0.1 if v else 0.04)
            rgb = color_fn(d, co)
            vs.append(m.vert(co, tuple(min(1.0, c * tone * (1.06 if v else 0.86)) for c in rgb),
                             cell_uv(cell, 1 - u if flip else u, v), (r, float(v)), soft_normal(co, centre, radii, crown)))
        m.face(vs)


def spray(m, base, out, length, width, drop, cell, r, col_in, col_out, tilt=0.0, segs=2):
    """One pine branch: a strip of needles from the trunk, arching down to its tip."""
    side = Vector((-out.y, out.x, tilt)).normalized()
    prev = None
    for i in range(segs + 1):
        t = i / segs
        p = base + out * length * t + Vector((0, 0, -drop * t * t))
        c = tuple(a * (1 - t) + b * t for a, b in zip(col_in, col_out))
        nrm = (out * 0.55 + Vector((0, 0, 0.8))).normalized()
        ring = [m.vert(p + side * width * (u - 0.5) - Vector((0, 0, abs(u - 0.5) * width * 0.25)), c, cell_uv(cell, u, t), (r, t),
                       (nrm + side * (u - 0.5) * 0.7).normalized()) for u in (0, 1)]
        if prev:
            m.face([prev[0], prev[1], ring[1], ring[0]])
        prev = ring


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


def ashen_tree(name, seed=1, height=9.0, spread=4.6, limbs=4, leaf_hue=ASHEN_LEAF_HUE, leaf_sat=0.6, parent=None,
               trunk_k=0.072, buttress=1.0, clump_z=1.0, strands=True, bark_rgb=ASHEN_BARK, leaf_mat="tree_leaf_ashen"):
    """Wide-canopy tree. Defaults: the ashen look; thin trunk + flat clumps + no strands = acacia."""
    rnd = random.Random(seed)
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    root.parent = parent

    bark = Mesh()
    leaves = Mesh()
    moss = Mesh()
    trunk_h = height * rnd.uniform(0.42, 0.5)
    base_r = height * trunk_k
    lean = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)).normalized() * height * 0.05

    def bark_col(h, a, i, dark=0.0):
        streak = 0.5 + 0.5 * noise.noise(Vector((a * 9.0, h * 2.0, seed)))
        v = (0.5 + 0.5 * min(1.0, h * 1.6 + 0.1)) * (0.75 + 0.25 * streak) * 0.92 * (1 - dark)
        mossy = max(0.0, 0.25 - h) * 1.6
        return tuple(c * v * (1 - mossy) + m * v * mossy for c, m in zip(bark_rgb, (0.22, 0.3, 0.3)))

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
        return 1.0 + (2.3, 0.95, 0.3)[i] * lobe * buttress
    tube(bark, pts, radii, 12, bark_col, twist=0.09, wobble=0.07, seed=seed, cap_top=False, flare=flare, sheet=1.6)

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
        tube(bark, lp, lr, 6, lambda h, a, i: bark_col(0.6 + 0.4 * h, a, i), twist=0.12, wobble=0.05, seed=seed + li, sheet=1.3)
        tips.append((end, out))
        # A side twig off each limb, feeding a lower clump.
        if rnd.random() < 0.75:
            mid = lp[3]
            side = Vector((-out.y, out.x, 0)) * rnd.choice((-1, 1))
            tw_end = mid + (side * 0.8 + out * 0.6) * reach * 0.45 + Vector((0, 0, height * 0.06))
            tp = bezier(mid, mid + side * reach * 0.12 + Vector((0, 0, 0.3)), tw_end - side * 0.2, tw_end, 3)
            tube(bark, tp, [lr[3] * 0.7 * (1 - 0.7 * i / 3) for i in range(4)], 5, lambda h, a, i: bark_col(0.8, a, i), seed=seed + 30 + li, sheet=1.0)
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

    crown = Vector((0, 0, canopy_bot)) + Vector((top.x, top.y, 0))
    fine = clump_z < 1.0
    clumps = []
    for tip, out in tips:
        r = spread * rnd.uniform(0.36, 0.46)
        clumps.append((tip + Vector((0, 0, r * 0.15)), (r * rnd.uniform(1.0, 1.25), r * rnd.uniform(1.0, 1.25), r * rnd.uniform(0.55, 0.7) * clump_z), True))
        # Satellite clump hanging past the tip: breaks the silhouette, adds the drooping fringe.
        sr = r * rnd.uniform(0.5, 0.65)
        clumps.append((tip + out * r * 0.9 + Vector((0, 0, -r * 0.3 * clump_z)), (sr, sr, sr * 0.65 * clump_z), True))
    # Inner layer between the limbs, lower and darker: gives the canopy depth from below.
    for k in range(limbs):
        a = phase + 2 * math.pi * (k + 0.5) / limbs
        p = top + Vector((math.cos(a), math.sin(a), 0)) * spread * 0.45 + Vector((0, 0, height * 0.16))
        ir = spread * rnd.uniform(0.3, 0.36)
        clumps.append((p, (ir, ir, ir * 0.6 * clump_z), False))
    cr = spread * 0.55
    clumps.append((top + Vector((0, 0, height * (0.4 if clump_z >= 1 else 0.3))), (cr, cr, cr * 0.5 * clump_z), False))
    for ci, (c, rad, outer) in enumerate(clumps):
        hue = leaf_hue + rnd.uniform(-0.05, 0.05)
        big = max(rad) > spread * 0.3
        leaf_clump(leaves, c, rad, leaf_col(hue, leaf_sat + rnd.uniform(-0.08, 0.08)), crown, 52 if big else 24,
                   (0.54 if big else 0.74) * max(rad), seed=seed * 13 + ci, droop=0.15 if fine else 0.6, heart=0.6 if fine else 0.72)
        # Hanging strands under the outer clumps.
        if outer and strands:
            for s_i in range(rnd.randint(2, 4)):
                a = rnd.uniform(0, 6.28)
                off = Vector((math.cos(a) * rad[0], math.sin(a) * rad[1], 0)) * rnd.uniform(0.3, 0.8)
                st = c + off + Vector((0, 0, -rad[2] * 0.4))
                strand(moss, st, rnd.uniform(0.8, 2.2) * height / 9.0, 0.1,
                       hsv(hue - 0.2, leaf_sat * 0.45, 0.26), hsv(hue - 0.24, leaf_sat * 0.4, 0.16), seed=seed * 7 + ci * 5 + s_i)

    bark.to_object(name + "_bark", material("tree_bark_ashen"), root, smooth=True)
    leaves.to_object(name + "_leaves", material(leaf_mat, rough=0.95, two_sided=True), root)
    if moss.col:
        moss.to_object(name + "_moss", material("tree_moss_ashen", rough=0.95), root)
    else:
        moss.bm.free()
    return root


# ---------------------------------------------------------------- palm

PALM_BARK = (0.52, 0.42, 0.30)


def palm_tree(name, seed=1, height=7.0, bend=1.8, fronds=8, frond_len=3.2, leaf_hue=0.26, leaf_sat=0.55, parent=None, detail=1.0):
    rnd = random.Random(seed)
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    root.parent = parent
    bark = Mesh()
    leaves = Mesh()

    dirn = Vector((math.cos(seed * 2.1), math.sin(seed * 2.1), 0))
    segs = max(3, int(20 * detail))
    top = Vector((0, 0, height)) + dirn * bend
    pts = bezier(Vector((0, 0, -0.1)), Vector((0, 0, height * 0.45)), Vector((0, 0, height * 0.8)) + dirn * bend * 0.45, top, segs)
    base_r = 0.2 + height * 0.012
    radii = []
    for i in range(segs + 1):
        t = i / segs
        r = base_r * (1.3 - 0.5 * t) + base_r * 0.6 * max(0.0, 0.12 - t) / 0.12
        radii.append(r * (1.05 if i % 2 else 0.97))  # ring bands: alternate fat/thin rings

    def bark_col(h, a, i):
        band = 1.0 if i % 2 else 0.86
        v = (0.6 + 0.4 * h) * band * (0.9 + 0.1 * noise.noise(Vector((a * 7, i, seed))))
        return tuple(c * v for c in PALM_BARK)
    tube(bark, pts, radii, 9 if detail >= 1 else 4, bark_col, seed=seed, cap_top=True, sheet=1.5)

    # Crown husk and a few coconuts.
    husk = lambda d, co: tuple(c * (0.55 + 0.3 * max(0, d.z)) for c in (0.45, 0.36, 0.22))
    blob(bark, top + Vector((0, 0, 0.05)), (base_r * 1.25, base_r * 1.25, base_r * 1.1), husk, subdiv=1, jag=0.1, seed=seed)
    for k in range(rnd.choice((0, 2, 3, 4)) if detail >= 1 else 0):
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
        n = max(3, int(8 * detail))
        rib = []
        for i in range(n + 1):
            t = i / n
            # Up then over: a parabola that droops past the middle.
            rib.append(top + out * L * t + Vector((0, 0, L * (rise * t - (0.55 + 0.25 * tier) * t * t))))
        hue = leaf_hue + rnd.uniform(-0.03, 0.03)
        light = lambda t, p: 0.5 + 0.18 * (1 - t) + 0.25 * (p.z - rib[-1].z) / max(0.1, L * 0.6)
        frond_strip(leaves, rib, side, L * 0.21, hue, leaf_sat, light, fi, rnd.random())
        # Stalk from the crown to the blade.
        tube(bark, [top, rib[1]], [0.05, 0.035], 4, lambda h, a, i: (0.4, 0.42, 0.22), cap_top=False)

    bark.to_object(name + "_bark", material("tree_bark_palm"), root, smooth=True)
    leaves.to_object(name + "_fronds", material("tree_frond", rough=0.8, two_sided=True), root)
    return root


# ---------------------------------------------------------------- shared flora helpers

GREEN_HUE = 0.3


def new_root(name, parent):
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    root.parent = parent
    return root


def blade(m, base, out, height, width, bend, col_base, col_tip, segs=3, twist=0.0):
    """Tapered strip from base, leaning `bend` (0..1) toward out; tip is a single vertex.
    Thin foliage is drawn two-sided by its material."""
    side = Vector((-out.y, out.x, 0)).normalized()
    side = (side * math.cos(twist) + Vector((0, 0, 1)).cross(side) * math.sin(twist) * 0.3).normalized()
    prev = None
    for i in range(segs + 1):
        t = i / segs
        p = base + out * (height * bend * t * t) + Vector((0, 0, height * (t - 0.35 * bend * bend * t * t)))
        c = tuple(a * (1 - t) + b * t for a, b in zip(col_base, col_tip))
        if i == segs:
            tip = m.vert(p, c)
            m.face([prev[0], prev[1], tip])
            break
        w = width * (1 - t * 0.85)
        ring = (m.vert(p - side * w / 2, c), m.vert(p + side * w / 2, c))
        if prev:
            m.face([prev[0], prev[1], ring[1], ring[0]])
        prev = ring


def frond_strip(m, rib, side, w, hue, sat, light, cell, r):
    """A V-folded strip along rib wearing one painted frond (leaflets hang from the rib)."""
    prev = None
    n = len(rib) - 1
    for i, p in enumerate(rib):
        t = i / n
        v = min(1.0, light(t, p))
        cm, ce = hsv(hue, sat, v * 0.95), hsv(hue + 0.02, sat * 0.9, v * 0.8)
        fold = Vector((0, 0, -w * (0.35 + 0.35 * t)))
        u0 = (1 - CELL) * (cell % 2)
        ring = [m.vert(p + side * w * s + (fold if s else Vector((0, 0, 0.02 * w))), ce if s else cm, (u0 + CELL * (s + 1) / 2, t), (r, t),
                       (Vector((0, 0, 1)) + side * s * 0.6).normalized()) for s in (-1, 0, 1)]
        if prev:
            m.face([prev[0], prev[1], ring[1], ring[0]])
            m.face([prev[1], prev[2], ring[2], ring[1]])
        prev = ring


def frond(m, base, out, L, rise, droop, hue, sat, n=12, width_k=0.24, light=1.0, cell=0, r=0.5):
    """Arched leaf (ferns)."""
    side = Vector((-out.y, out.x, 0))
    rib = []
    for i in range(n + 1):
        t = i / n
        rib.append(base + out * L * t + Vector((0, 0, L * (rise * t - droop * t * t))))
    frond_strip(m, rib, side, L * width_k, hue, sat,
                lambda t, p: (0.42 + 0.2 * t + 0.25 * (p.z - rib[-1].z) / max(0.1, L * 0.6)) * light, cell, r)


def canopy_colour(seed, bot, top, hue, sat, under_k=0.6):
    def f(d, co):
        hgt = (co.z - bot) / max(0.1, top - bot)
        light = 0.2 + 0.38 * max(0.0, d.z) + 0.24 * hgt
        under = d.z < -0.3
        speck = 0.07 * noise.noise(co * 1.9 + Vector((seed, 0, 0)))
        return hsv(hue + 0.03 * noise.noise(co * 0.5), sat * (1.1 - 0.3 * hgt), (light + speck) * (under_k if under else 1.0) * 0.85)
    return f


def bark_colour(rgb, seed):
    def f(h, a, i):
        v = (0.5 + 0.5 * min(1.0, h * 1.5 + 0.1)) * 0.92 * (0.85 + 0.15 * noise.noise(Vector((a * 6, h * 3, seed))))
        return tuple(c * v for c in rgb)
    return f


def fib_dirs(n, seed):
    out = []
    ga = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(1 - z * z)
        a = i * ga + seed
        out.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
    return out


# ---------------------------------------------------------------- broadleaf (tall oval crown)

BROAD_BARK = (0.38, 0.3, 0.23)


def broad_tree(name, seed=1, height=9.0, crown_w=2.6, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    bark, leaves = Mesh(), Mesh()
    base_r = height * 0.048
    lean = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)).normalized() * height * 0.03
    trunk_top = Vector((0, 0, height * 0.55)) + lean
    pts = bezier(Vector((0, 0, -0.1)), Vector((0, 0, height * 0.25)), trunk_top - lean * 0.5 - Vector((0, 0, height * 0.1)), trunk_top, 6)
    foot = [pts[0], pts[0].lerp(pts[1], 0.22), pts[0].lerp(pts[1], 0.5)]
    widths = [base_r * 1.12, base_r * 1.06, base_r] + [base_r * (1 - 0.55 * i / 6) for i in range(1, 7)]
    n_roots = 4 + seed % 2
    tube(bark, foot + pts[1:], widths, 10, bark_colour(BROAD_BARK, seed), twist=0.04, wobble=0.06, seed=seed, cap_top=True,
         flare=lambda a, i: 1.0 + (0.75, 0.26, 0.08)[i] * (0.5 + 0.5 * math.cos(n_roots * a + seed)) if i < 3 else 1.0, sheet=1.4)
    centre = Vector((0, 0, height * 0.6)) + lean
    rz = height * 0.36
    for li in range(3):
        a = rnd.uniform(0, 6.28)
        st = pts[3]
        en = centre + Vector((math.cos(a) * crown_w * 0.6, math.sin(a) * crown_w * 0.6, rnd.uniform(-0.1, 0.3) * rz))
        tube(bark, bezier(st, st + (en - st) * 0.3 + Vector((0, 0, 0.6)), en - (en - st) * 0.2, en, 3),
             [base_r * 0.5 * (1 - 0.6 * i / 3) for i in range(4)], 6, bark_colour(BROAD_BARK, seed + li), seed=seed + li, sheet=1.1)
    bot, top = centre.z - rz, centre.z + rz
    hue = GREEN_HUE + rnd.uniform(-0.02, 0.03)
    crown = centre - Vector((0, 0, rz * 0.4))
    leaf_clump(leaves, centre, (crown_w * 0.95, crown_w * 0.95, rz * 0.72), canopy_colour(seed, bot, top, hue, 0.6), crown, 64, crown_w * 0.52,
               seed=seed, droop=0.1, heart=0.58)
    for k, d in enumerate(fib_dirs(12, seed)):
        if d.z < -0.7:
            continue
        r = crown_w * rnd.uniform(0.45, 0.6) * (1.15 if d.z < 0 else 1.0)
        c = centre + Vector((d.x * crown_w * 0.78, d.y * crown_w * 0.78, d.z * rz * 0.7))
        leaf_clump(leaves, c, (r, r, r * (0.7 if d.z < 0 else 0.85)), canopy_colour(seed, bot, top, hue + rnd.uniform(-0.02, 0.02), 0.6),
                   crown, 46, r * 0.74, seed=seed * 5 + k)
    bark.to_object(name + "_bark", material("tree_bark_broad"), root, smooth=True)
    leaves.to_object(name + "_leaves", material("tree_leaf_broad", rough=0.95, two_sided=True), root)
    return root


# ---------------------------------------------------------------- pine

PINE_BARK = (0.34, 0.25, 0.2)


def pine_tree(name, seed=1, height=9.0, width=2.4, tiers=6, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    bark, leaves = Mesh(), Mesh()
    pts = [Vector((0, 0, -0.1)), Vector((0, 0, height * 0.5)), Vector((0, 0, height * 0.92))]
    tube(bark, pts, [height * 0.03, height * 0.02, height * 0.006], 8 if tiers > 2 else 5, bark_colour(PINE_BARK, seed), seed=seed, sheet=1.3)
    z0 = height * 0.16
    span = height - z0
    hue = 0.36 + rnd.uniform(-0.02, 0.02)
    # A slim dark cone up the middle, then rings of drooping needle sprays.
    cone = [leaves.vert(Vector((math.cos(k * 1.047) * width * 0.34, math.sin(k * 1.047) * width * 0.34, z0 + span * 0.04)), hsv(hue, 0.5, 0.07),
                        (0.5, 0.5), (0.5, -1.0), Vector((math.cos(k * 1.047), math.sin(k * 1.047), 0.3)).normalized()) for k in range(6)]
    apex = leaves.vert(Vector((0, 0, height * 0.97)), hsv(hue, 0.5, 0.12), (0.5, 0.5), (0.5, -1.0), Vector((0, 0, 1)))
    for k in range(6):
        leaves.face([cone[k], cone[(k + 1) % 6], apex])
    rows = tiers * 2 if tiers > 2 else 4
    for t in range(rows):
        f = t / (rows - 1)
        z = z0 + span * (0.03 + 0.9 * f ** 0.92)
        r = (width * (1 - f) ** 0.85 + 0.28 * height / 9.0) * 1.08
        n = max(5, round((13 if tiers > 2 else 8) * (1 - 0.5 * f)))
        phase = rnd.uniform(0, 6.28)
        for k in range(n):
            a = phase + 2 * math.pi * (k + rnd.uniform(-0.2, 0.2)) / n
            L = r * rnd.uniform(0.86, 1.12)
            v = rnd.uniform(0.9, 1.1)
            rise = 0.22 * f
            spray(leaves, Vector((0, 0, z + L * 0.2)), Vector((math.cos(a), math.sin(a), rise)), L, max(0.4 * height / 9.0, L * (0.82 if tiers > 2 else 1.1)),
                  L * rnd.uniform(0.42, 0.6), rnd.randrange(4), rnd.random(), hsv(hue, 0.5, (0.2 + 0.12 * f) * v),
                  hsv(hue + 0.02, 0.48, (0.52 + 0.24 * f) * v), tilt=rnd.uniform(-0.25, 0.25), segs=2 if tiers > 2 else 1)
    # The leader: two crossed sprays standing up at the very top.
    for a in (0.3, 1.87):
        s = Vector((math.cos(a), math.sin(a), 0)) * height * 0.018
        vs = [leaves.vert(Vector((0, 0, height * (0.9 + 0.13 * v))) + s * (2 * u - 1), hsv(hue, 0.45, 0.5 + 0.25 * v), cell_uv(1, u, v), (0.5, float(v)),
                          Vector((0, 0, 1))) for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))]
        leaves.face(vs)
    bark.to_object(name + "_bark", material("tree_bark_pine"), root, smooth=True)
    leaves.to_object(name + "_leaves", material("tree_leaf_pine", rough=0.95, two_sided=True), root)
    return root


# ---------------------------------------------------------------- dead trees and thorns

DEAD_BARK = (0.4, 0.36, 0.31)


def _branch(m, rnd, start, d, length, radius, depth, max_depth, col, up=0.35, kids=(2, 3)):
    bend = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.2, 0.5))) * length * 0.18
    end = start + d * length
    pts = bezier(start, start + d * length * 0.35 + bend, end - d * length * 0.25 + bend * 0.5, end, 3 if depth else 4)
    tube(m, pts, [radius * (1 - 0.65 * i / (len(pts) - 1)) for i in range(len(pts))], 9 if depth == 0 else (6 if depth == 1 else 4),
         col, seed=rnd.random() * 10, sheet=1.1)
    if depth >= max_depth:
        return
    for k in range(rnd.randint(*kids)):
        t = rnd.uniform(0.3 if depth == 0 else 0.45, 0.95)
        i = min(len(pts) - 1, int(t * (len(pts) - 1) + 0.5))
        a = rnd.uniform(0, 6.28)
        nd = (d * 0.6 + Vector((math.cos(a), math.sin(a), 0)) * rnd.uniform(0.5, 0.9) + Vector((0, 0, up))).normalized()
        _branch(m, rnd, pts[i], nd, length * (rnd.uniform(0.75, 0.95) if depth == 0 else rnd.uniform(0.55, 0.72)), radius * 0.58, depth + 1, max_depth, col, up, kids)


def dead_tree(name, seed=1, height=7.5, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    bark = Mesh()
    lean = Vector((rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), 1)).normalized()
    _branch(bark, rnd, Vector((0, 0, -0.1)), lean, height * 0.5, height * 0.05, 0, 3, bark_colour(DEAD_BARK, seed), up=0.3, kids=(3, 4))
    bark.to_object(name + "_bark", material("tree_bark_dead"), root, smooth=True)
    return root


def thorn_bush(name, seed=1, size=2.8, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    bark = Mesh()
    for k in range(rnd.randint(6, 9)):
        a = rnd.uniform(0, 6.28)
        d = Vector((math.cos(a) * 0.8, math.sin(a) * 0.8, rnd.uniform(0.4, 1.0))).normalized()
        _branch(bark, rnd, Vector((rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), -0.05)), d, size * rnd.uniform(0.35, 0.5),
                0.045, 1, 3, bark_colour(DEAD_BARK, seed + k), up=0.2, kids=(2, 3))
    bark.to_object(name + "_bark", material("tree_bark_dead"), root, smooth=True)
    return root


# ---------------------------------------------------------------- fallen logs and stumps

HEARTWOOD = (0.62, 0.47, 0.3)


def end_grain(m, rim, out, seed, broken=0.0, hollow=0.0):
    """Closes a cut or snapped end: growth rings drawn in from the bark's rim.
    broken: how far splinters stand out (metres). hollow: share left open; returns that inner rim."""
    c = sum(rim, Vector()) / len(rim)
    steps = [1.0, 0.93, 0.84, 0.74, 0.62, 0.5, 0.37, 0.22, 0.08]
    steps = [s for s in steps if s > hollow + 0.04] + ([hollow] if hollow else [])
    prev = None
    for j, s in enumerate(steps):
        ring = []
        for k, p in enumerate(rim):
            co = c + (p - c) * s
            if broken and j:
                spike = noise.noise(Vector((k * 1.9 + seed, s * 7.0, seed * 0.7)))
                co += out * broken * (max(spike, -0.35) * 1.3 - 0.1) * (1.0 - 0.3 * s)
            v = (0.62 if j % 2 else 0.95) * (0.86 + 0.24 * noise.noise(Vector((k * 0.8, j * 0.6, seed))))
            v *= 0.55 if j == 0 else (0.7 + 0.3 * s)  # dark under the bark and at the rotten heart
            ring.append(m.vert(co, tuple(q * v for q in HEARTWOOD)))
        if prev:
            n = len(ring)
            for k in range(n):
                m.face([prev[k], prev[(k + 1) % n], ring[(k + 1) % n], ring[k]])
        prev = ring
    if not hollow:
        m.face(prev)
    return prev


def hollow_wall(m, near, far, rings=4):
    """The rotten inside of a hollow trunk, from one inner rim to the other (or a floor)."""
    rows = [near]
    for i in range(1, rings):
        t = i / rings
        dark = 0.12 + 0.5 * abs(2 * t - 1) ** 2
        rows.append([m.vert(a.co.lerp(b.co, t), tuple(q * dark for q in HEARTWOOD)) for a, b in zip(near, far)])
    rows.append(far)
    n = len(near)
    for a, b in zip(rows[:-1], rows[1:]):
        for k in range(n):
            m.face([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])


def ragged(ring, axis, depth, seed):
    """Tears the last ring of a tube along its axis."""
    for k, v in enumerate(ring):
        v.co += axis * depth * noise.noise(Vector((k * 1.3, seed * 2.1, seed)))


def branch_stub(bark, wood, at, d, length, radius, col, seed):
    pts = [at, at + d * length * 0.5, at + d * length]
    rings = tube(bark, pts, [radius * 1.35, radius, radius * 0.88], 7, col, seed=seed, cap_top=False, sheet=0.9)
    ragged(rings[-1], d, radius * 0.7, seed)
    end_grain(wood, [v.co.copy() for v in rings[-1]], d, seed, broken=radius * 0.5)


def brackets(m, places, seed):
    """Shelf fungus: (place, outward direction, width) each."""
    rnd = random.Random(seed)
    for p, d, w in places:
        side = Vector((0, 0, 1)).cross(d).normalized()
        top, under = [], []
        for i in range(7):
            a = math.pi * i / 6
            q = p + side * math.cos(a) * w * 0.5 + d * (math.sin(a) * w * 0.42 - 0.04)
            v = rnd.uniform(0.85, 1.05)
            top.append(m.vert(q + Vector((0, 0, 0.012)), (0.78 * v, 0.62 * v, 0.42 * v)))
            under.append(m.vert(q - Vector((0, 0, 0.03)), (0.75 * v, 0.7 * v, 0.6 * v)))
        crown = m.vert(p + Vector((0, 0, w * 0.2)), (0.4, 0.24, 0.14))
        root = m.vert(p - Vector((0, 0, w * 0.22)), (0.45, 0.38, 0.3))
        for i in range(6):
            m.face([crown, top[i], top[i + 1]])
            m.face([top[i], under[i], under[i + 1], top[i + 1]])
            m.face([root, under[i + 1], under[i]])


def fallen_log(name, seed=1, length=5.4, radius=0.7, bend=0.3, hollow=0.0, stubs=2, fungus=0, bark_rgb=BROAD_BARK, bark_mat="tree_bark_broad", parent=None):
    """A trunk lying along Y, half settled into the ground, snapped at both ends."""
    rnd = random.Random(seed)
    root = new_root(name, parent)
    bark, wood, caps = Mesh(), Mesh(), Mesh()
    sides, n = 16, 7
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(Vector((math.sin(t * math.pi) * bend, (t - 0.5) * length, radius * (0.82 - 0.1 * t) + 0.05 * math.sin(t * 5 + seed))))
    radii = [radius * (1.06 - 0.24 * i / n) for i in range(n + 1)]
    radii[0] *= 1.08
    base = bark_colour(bark_rgb, seed)
    col = lambda h, a, i: base(0.7, a, i)
    rings = tube(bark, pts, radii, sides, col, wobble=0.1, seed=seed, cap_top=False, sheet=1.5)
    y = Vector((0, 1, 0))
    ragged(rings[0], y, 0.35, seed)
    ragged(rings[-1], y, 0.45, seed + 3)
    # The near end faces -Y, so its rim runs the other way round.
    near = [v.co.copy() for v in reversed(rings[0])]
    far = [v.co.copy() for v in rings[-1]]
    a = end_grain(wood, near, -y, seed, broken=0.0 if hollow else 0.2, hollow=hollow)
    b = end_grain(wood, far, y, seed + 1, broken=0.0 if hollow else 0.34, hollow=hollow)
    if hollow:
        hollow_wall(wood, a, list(reversed(b)))
    for k in range(stubs):
        t = rnd.uniform(0.25, 0.8) if stubs == 1 else 0.25 + 0.5 * k / (stubs - 1) + rnd.uniform(-0.06, 0.06)
        ang = rnd.uniform(0.35, 1.1) * (1 if k % 2 else -1)
        d = Vector((math.sin(ang), 0.35, math.cos(ang))).normalized()
        c = pts[int(t * n)]
        branch_stub(bark, wood, c + d * radius * 0.7, d, rnd.uniform(0.5, 0.85), radius * rnd.uniform(0.2, 0.28), col, seed + 11 + k)
    places = []
    for k in range(fungus):
        i = rnd.randint(1, n - 1)
        s = 1 if rnd.random() < 0.7 else -1
        ang = rnd.uniform(-0.1, 0.5)
        d = Vector((s * math.cos(ang), 0, math.sin(ang)))
        places.append((pts[i] + Vector((0, rnd.uniform(-0.3, 0.3), 0)) + d * radii[i] * 0.95, Vector((s, 0, 0)), rnd.uniform(0.34, 0.55)))
    if places:
        brackets(caps, places, seed)
        caps.to_object(name + "_fungus", material("tree_cap"), root)
    bark.to_object(name + "_bark", material(bark_mat + "_log"), root, smooth=True)
    wood.to_object(name + "_wood", material("tree_heartwood", rough=0.95), root)
    return root


def stump(name, seed=1, height=2.2, radius=0.6, roots=5, spread=1.0, hollow=0.0, fungus=0, bark_rgb=BROAD_BARK, bark_mat="tree_bark_broad", parent=None):
    """The foot of a snapped tree: flared roots, a torn top, hollow or splintered."""
    rnd = random.Random(seed)
    root = new_root(name, parent)
    bark, wood, caps = Mesh(), Mesh(), Mesh()
    sides = roots * 5
    levels = [-0.12, 0.08, 0.25, 0.5, 0.95, 0.7 * height, 0.86 * height, height]
    levels = sorted(set(z for z in levels if z <= height))
    pts = [Vector((0.06 * math.sin(z * 1.7 + seed), 0.05 * z, z)) for z in levels]
    radii = [radius * (1 + 0.24 * math.exp(-max(z, 0) * 3.0) - 0.1 * z / height) for z in levels]

    def flare(a, i):
        k = 0.5 + 0.5 * math.cos(roots * a + seed + 0.5 * math.sin(a * 2 + seed))
        return 1 + spread * 0.85 * k ** 2 * math.exp(-max(levels[i], 0) * 3.4)

    col = bark_colour(bark_rgb, seed)
    rings = tube(bark, pts, radii, sides, col, wobble=0.1, seed=seed, cap_top=False, flare=flare, sheet=1.4)
    up = Vector((0, 0, 1))
    ragged(rings[-1], up, height * 0.32, seed)
    ragged(rings[-2], up, height * 0.1, seed)
    rim = [v.co.copy() for v in rings[-1]]
    inner = end_grain(wood, rim, up, seed, broken=0.0 if hollow else min(0.5, height * 0.3), hollow=hollow)
    if hollow:
        floor = [wood.vert(Vector((v.co.x * 0.8, v.co.y * 0.8, height * 0.3)), tuple(c * 0.14 for c in HEARTWOOD)) for v in inner]
        hollow_wall(wood, inner, floor)
        wood.face(floor)
    places = []
    for k in range(fungus):
        a, z = rnd.uniform(-0.7, 0.9), rnd.uniform(0.45, 0.72 * height)
        d = Vector((math.cos(a), math.sin(a), 0))
        places.append((d * radius * 0.92 + up * z, d, rnd.uniform(0.34, 0.52)))
    if places:
        brackets(caps, places, seed)
        caps.to_object(name + "_fungus", material("tree_cap"), root)
    bark.to_object(name + "_bark", material(bark_mat + "_log"), root, smooth=True)
    wood.to_object(name + "_wood", material("tree_heartwood", rough=0.95), root)
    return root


# ---------------------------------------------------------------- bushes

def bush(name, seed=1, width=2.4, height=1.6, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    leaves = Mesh()
    hue = GREEN_HUE + rnd.uniform(-0.03, 0.03)
    col = canopy_colour(seed, 0.0, height, hue, 0.6, under_k=0.55)
    crown = Vector((0, 0, 0))
    leaf_clump(leaves, Vector((0, 0, height * 0.5)), (width * 0.3, width * 0.3, height * 0.42), col, crown, 44, width * 0.24, seed=seed, droop=0.1, heart=0.58)
    n = rnd.randint(4, 6)
    for k in range(n):
        a = 6.28 * k / n + rnd.uniform(-0.3, 0.3)
        r = width * rnd.uniform(0.2, 0.28)
        c = Vector((math.cos(a) * width * 0.28, math.sin(a) * width * 0.28, r * 0.75 + height * rnd.uniform(0.0, 0.25)))
        leaf_clump(leaves, c, (r, r, r * 0.85), col, crown, 38, r * 0.86, seed=seed * 3 + k, droop=0.2, heart=0.56)
    leaves.to_object(name + "_leaves", material("tree_leaf_bush", rough=0.95, two_sided=True), root)
    return root


# ---------------------------------------------------------------- grass, flowers, ferns, reeds

def grass(name, seed=1, blades=18, height=0.8, spread=1.2, tall=False, flowers=0, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    g = Mesh()
    fl = Mesh()
    hue = GREEN_HUE + 0.02
    tips = []
    for b in range(blades):
        a = rnd.uniform(0, 6.28)
        rr = spread * 0.4 * math.sqrt(rnd.random())
        base = Vector((math.cos(a) * rr, math.sin(a) * rr, -0.02))
        out = Vector((math.cos(a + rnd.uniform(-0.6, 0.6)), math.sin(a + rnd.uniform(-0.6, 0.6)), 0))
        h = height * rnd.uniform(0.55, 1.0)
        w = (0.035 if tall else 0.07) * (0.6 + height) * rnd.uniform(0.8, 1.2)
        bend = rnd.uniform(0.15, 0.4) if tall else rnd.uniform(0.3, 0.6)
        v_tip = rnd.uniform(0.62, 0.8)
        blade(g, base, out, h, w, bend, hsv(hue, 0.6, 0.16), hsv(hue - (0.04 if tall else 0.0), 0.55, v_tip), segs=3 if h > 0.6 else 2)
        tips.append(base + out * h * bend + Vector((0, 0, h * (1 - 0.35 * bend * bend))))
    for k in range(flowers):
        a = rnd.uniform(0, 6.28)
        rr = spread * 0.35 * math.sqrt(rnd.random())
        base = Vector((math.cos(a) * rr, math.sin(a) * rr, 0))
        h = height * rnd.uniform(0.9, 1.25)
        blade(g, base, Vector((math.cos(a), math.sin(a), 0)), h, 0.025, 0.12, hsv(hue, 0.6, 0.2), hsv(hue, 0.5, 0.5), segs=2)
        top = base + Vector((math.cos(a), math.sin(a), 0)) * h * 0.12 + Vector((0, 0, h * 0.99))
        pr = rnd.uniform(0.06, 0.1)
        centre = fl.vert(top + Vector((0, 0, 0.02)), (0.95, 0.85, 0.35))
        ring = []
        for p in range(10):
            pa = p * math.pi / 5 + a
            r = pr if p % 2 == 0 else pr * 0.4
            ring.append(fl.vert(top + Vector((math.cos(pa) * r, math.sin(pa) * r, 0.015 if p % 2 else -0.01)), (0.9, 0.9, 0.95) if p % 2 == 0 else (0.7, 0.7, 0.8)))
        for p in range(10):
            fl.face([ring[p], ring[(p + 1) % 10], centre])
    if tall:
        # Seed heads: a few blades end in a slim spike.
        for t in tips[: blades // 4]:
            blade(g, t - Vector((0, 0, 0.18)), Vector((1, 0, 0)), 0.32, 0.045, 0.05, hsv(hue - 0.06, 0.45, 0.55), hsv(hue - 0.08, 0.4, 0.8), segs=1)
    g.to_object(name + "_grass", material("tree_grass", rough=0.9, two_sided=True), root)
    if flowers:
        fl.to_object(name + "_flowers", material("tree_flower", rough=0.8, two_sided=True), root)
    else:
        fl.bm.free()
    return root


def fern(name, seed=1, fronds=8, length=1.2, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    m = Mesh()
    phase = rnd.uniform(0, 6.28)
    for k in range(fronds):
        a = phase + 6.28 * k / fronds + rnd.uniform(-0.2, 0.2)
        out = Vector((math.cos(a), math.sin(a), 0))
        L = length * rnd.uniform(0.75, 1.1)
        frond(m, Vector((0, 0, 0.02)), out, L, rnd.uniform(0.9, 1.3), rnd.uniform(0.9, 1.2), GREEN_HUE + 0.03, 0.6, n=6, width_k=0.17, cell=k, r=rnd.random())
    m.to_object(name + "_fronds", material("tree_frond", rough=0.8, two_sided=True), root)
    return root


def reeds(name, seed=1, stems=26, height=2.0, spread=1.4, cattails=0, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    g, heads = Mesh(), Mesh()
    hue = GREEN_HUE - 0.03
    for k in range(stems):
        a = rnd.uniform(0, 6.28)
        rr = spread * 0.4 * math.sqrt(rnd.random())
        base = Vector((math.cos(a) * rr, math.sin(a) * rr, -0.05))
        out = Vector((math.cos(a), math.sin(a), 0))
        blade(g, base, out, height * rnd.uniform(0.6, 1.0), 0.05, rnd.uniform(0.05, 0.25), hsv(hue, 0.55, 0.18), hsv(hue - 0.03, 0.5, 0.7), segs=3)
    for k in range(cattails):
        a = rnd.uniform(0, 6.28)
        rr = spread * 0.3 * math.sqrt(rnd.random())
        base = Vector((math.cos(a) * rr, math.sin(a) * rr, -0.05))
        h = height * rnd.uniform(1.0, 1.3)
        top = base + Vector((rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1), h))
        tube(g, [base, top], [0.015, 0.01], 3, lambda hh, aa, i: hsv(hue, 0.5, 0.25 + 0.3 * hh), cap_top=False)
        mid = top - Vector((0, 0, 0.22))
        tube(heads, [mid - Vector((0, 0, 0.18)), mid, top - Vector((0, 0, 0.08))], [0.045, 0.055, 0.035], 6,
             lambda hh, aa, i: tuple(c * (0.6 + 0.4 * hh) for c in (0.42, 0.28, 0.16)), cap_top=True)
    g.to_object(name + "_grass", material("tree_grass", rough=0.9, two_sided=True), root)
    if cattails:
        heads.to_object(name + "_heads", material("tree_bark_cattail"), root)
    else:
        heads.bm.free()
    return root


def lilypads(name, seed=1, pads=3, flower=True, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    m, fl = Mesh(), Mesh()
    for k in range(pads):
        a = rnd.uniform(0, 6.28)
        c = Vector((math.cos(a), math.sin(a), 0)) * (0.0 if k == 0 else rnd.uniform(0.35, 0.6))
        r = rnd.uniform(0.22, 0.38)
        notch = rnd.uniform(0, 6.28)
        centre = m.vert(c + Vector((0, 0, 0.01)), hsv(GREEN_HUE, 0.55, 0.4))
        ring = []
        segs = 12
        for s_i in range(segs + 1):
            sa = notch + 0.35 + (6.28 - 0.7) * s_i / segs
            rr = r * (1 + 0.05 * math.sin(s_i * 2.3))
            ring.append(m.vert(c + Vector((math.cos(sa) * rr, math.sin(sa) * rr, 0.025)), hsv(GREEN_HUE + 0.02, 0.6, 0.55)))
        for s_i in range(segs):
            m.face([ring[s_i], ring[s_i + 1], centre])
        if flower and k == 0:
            top = c + Vector((0, 0, 0.04))
            for p in range(8):
                pa = p * 6.28 / 8
                b1 = fl.vert(top + Vector((math.cos(pa) * 0.04, math.sin(pa) * 0.04, 0)), (0.85, 0.82, 0.9))
                b2 = fl.vert(top + Vector((math.cos(pa + 0.4) * 0.04, math.sin(pa + 0.4) * 0.04, 0)), (0.85, 0.82, 0.9))
                tip = fl.vert(top + Vector((math.cos(pa + 0.2) * 0.12, math.sin(pa + 0.2) * 0.12, 0.09)), (1.0, 1.0, 1.0))
                fl.face([b1, b2, tip])
    m.to_object(name + "_pads", material("tree_leaf_pad", rough=0.6), root)
    if flower:
        fl.to_object(name + "_flowers", material("tree_flower", rough=0.8, two_sided=True), root)
    else:
        fl.bm.free()
    return root


# ---------------------------------------------------------------- mushrooms and cactus (baked colours)

def mushrooms(name, seed=1, count=5, cap_rgb=(0.55, 0.3, 0.18), size=1.0, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    stem, cap = Mesh(), Mesh()
    for k in range(count):
        a = rnd.uniform(0, 6.28)
        rr = 0.0 if k == 0 else rnd.uniform(0.15, 0.45) * size
        base = Vector((math.cos(a) * rr, math.sin(a) * rr, -0.02))
        h = size * (0.55 if k == 0 else rnd.uniform(0.18, 0.4))
        sr = h * 0.13
        top = base + Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), h))
        tube(stem, [base, base.lerp(top, 0.5), top], [sr * 1.3, sr, sr * 0.9], 6,
             lambda hh, aa, i: tuple(c * (0.55 + 0.4 * hh) for c in (0.88, 0.84, 0.74)), cap_top=False)
        cr, ch = h * rnd.uniform(0.45, 0.6), h * rnd.uniform(0.3, 0.42)
        prof = [(cr * 0.55, -ch * 0.15, 0.25), (cr, 0.0, 0.45), (cr * 0.85, ch * 0.55, 0.8), (cr * 0.45, ch * 0.92, 1.0)]
        rings = []
        for pr, pz, lv in prof:
            ring = []
            for s_i in range(8):
                sa = 6.28 * s_i / 8
                ring.append(cap.vert(top + Vector((math.cos(sa) * pr, math.sin(sa) * pr, pz)), tuple(c * lv for c in cap_rgb)))
            rings.append(ring)
        for j in range(len(rings) - 1):
            for s_i in range(8):
                s2 = (s_i + 1) % 8
                cap.face([rings[j][s_i], rings[j][s2], rings[j + 1][s2], rings[j + 1][s_i]])
        cap.face(rings[-1])
        cap.face(list(reversed(rings[0])))
    stem.to_object(name + "_stem", material("tree_stem"), root)
    cap.to_object(name + "_cap", material("tree_cap"), root)
    return root


def cactus(name, seed=1, height=2.8, arms=2, parent=None):
    rnd = random.Random(seed)
    root = new_root(name, parent)
    m = Mesh()
    r = height * 0.075
    rib = lambda a, i: 1.0 + 0.13 * math.cos(8 * a)
    col = lambda h, a, i: hsv(0.3, 0.5, (0.32 + 0.3 * h) * (0.75 + 0.25 * math.cos(8 * a * 6.28)))
    n = 6
    pts = [Vector((0, 0, -0.05 + height * i / n)) for i in range(n + 1)]
    radii = [r] * n + [r * 0.6]
    tube(m, pts + [Vector((0, 0, height + r * 0.2))], radii + [r * 0.15], 16, col, flare=rib, cap_top=True)
    for k in range(arms):
        a = rnd.uniform(0, 6.28) if k == 0 else a + math.pi + rnd.uniform(-0.6, 0.6)
        out = Vector((math.cos(a), math.sin(a), 0))
        z = height * rnd.uniform(0.35, 0.55)
        ar = r * 0.7
        s0 = Vector((0, 0, z)) + out * r * 0.5
        elbow = s0 + out * height * 0.18
        up = elbow + Vector((0, 0, height * rnd.uniform(0.22, 0.32)))
        apts = bezier(s0, elbow, elbow, up, 5) + [up + Vector((0, 0, ar * 0.25))]
        tube(m, apts, [ar] * 5 + [ar * 0.6, ar * 0.15], 12, col, flare=rib, cap_top=True)
    m.to_object(name + "_body", material("tree_cactus"), root)
    return root


# ---------------------------------------------------------------- variants

# ---------------------------------------------------------------- greatwood (giant forest canopy)

def greatwood(name, seed=1, height=44.0, spread=21.0, limbs=6, parent=None, leaf_hue=ASHEN_LEAF_HUE, leaf_sat=0.6):
    """Giant of an ancient forest: a huge bare twisted trunk on arching roots, and one wide
    ragged parasol of leaves high overhead that you walk under. Crown radius is about spread."""
    rnd = random.Random(seed)
    root = new_root(name, parent)
    bark, leaves, moss = Mesh(), Mesh(), Mesh()
    trunk_h = height * 0.6
    r0 = height * 0.052
    lean = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)).normalized() * height * 0.05

    def bark_col(h, a, i):
        streak = 0.5 + 0.5 * noise.noise(Vector((a * 11.0, h * 3.0, seed)))
        v = (0.55 + 0.45 * min(1.0, h * 1.4 + 0.15)) * (0.72 + 0.28 * streak) * 0.9
        mossy = max(0.0, 0.3 - h) * 1.5
        return tuple(c * v * (1 - mossy) + m * v * mossy for c, m in zip(ASHEN_BARK, (0.22, 0.3, 0.3)))

    top = Vector((0, 0, trunk_h)) + lean
    rings = 10
    pts = bezier(Vector((0, 0, -2.5)), Vector((0, 0, trunk_h * 0.35)) - lean * 1.2,
                 Vector((0, 0, trunk_h * 0.7)) + lean * 1.6, top, rings)
    # Waisted in the middle, swelling again where the limbs leave.
    radii = [r0 * (1.75, 1.45, 1.15, 0.98, 0.88, 0.82, 0.78, 0.76, 0.8, 0.88, 0.85)[i] for i in range(rings + 1)]
    lobes = 6
    tube(bark, pts, radii, 18, bark_col, twist=0.13, wobble=0.12, seed=seed, cap_top=True, sheet=4.2,
         flare=lambda a, i: 1.0 + 0.16 * math.cos(a * lobes) * (1.3 - i / rings))

    # Roots: leave the trunk well above the ground, arch out and dive in.
    phase = rnd.uniform(0, 6.28)
    n_roots = 8
    for k in range(n_roots):
        a = phase + 2 * math.pi * k / n_roots + rnd.uniform(-0.2, 0.2)
        out = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-out.y, out.x, 0)) * rnd.uniform(-1, 1) * r0 * 0.9
        reach = r0 * rnd.uniform(3.0, 4.4)
        st = out * r0 * 0.75 + Vector((0, 0, r0 * rnd.uniform(1.6, 2.8)))
        en = out * reach + side + Vector((0, 0, -2.2))
        rp = bezier(st, st + out * r0 * 0.9 - Vector((0, 0, r0 * 0.4)),
                    out * reach * 0.72 + side * 0.5 + Vector((0, 0, r0 * rnd.uniform(0.6, 1.3))), en, 6)
        rr = r0 * rnd.uniform(0.4, 0.52)
        tube(bark, rp, [rr * (1.15 - 0.8 * i / 6) for i in range(7)], 6, lambda h, b, i: bark_col(0.28 * (1 - h), b, i),
             twist=0.1, wobble=0.12, seed=seed + k, cap_top=False, sheet=3.4)

    # Limbs sweep up and out like the ribs of a parasol, each forking once.
    tips = []
    for li in range(limbs):
        a = phase + 2 * math.pi * li / limbs + rnd.uniform(-0.22, 0.22)
        out = Vector((math.cos(a), math.sin(a), 0))
        reach = spread * rnd.uniform(0.6, 0.74)
        st = pts[-1] - Vector((0, 0, trunk_h * rnd.uniform(0.02, 0.16)))
        en = st + out * reach + Vector((0, 0, height * rnd.uniform(0.16, 0.24)))
        lp = bezier(st, st + out * reach * 0.3 + Vector((0, 0, height * 0.1)), en - out * reach * 0.35 - Vector((0, 0, height * 0.01)), en, 6)
        lr = [r0 * 0.5 * (1 - 0.72 * i / 6) for i in range(7)]
        tube(bark, lp, lr, 7, lambda h, b, i: bark_col(0.6 + 0.4 * h, b, i), twist=0.12, wobble=0.07, seed=seed + 20 + li, sheet=3.0)
        tips.append((en, out))
        side = Vector((-out.y, out.x, 0)) * (1 if li % 2 else -1)
        mid = lp[3]
        te = mid + (side * 0.62 + out * 0.5) * reach * 0.6 + Vector((0, 0, height * 0.07))
        tube(bark, bezier(mid, mid + side * reach * 0.15 + Vector((0, 0, 0.8)), te - side * 0.8, te, 4),
             [lr[3] * 0.7 * (1 - 0.65 * i / 4) for i in range(5)], 5, lambda h, b, i: bark_col(0.85, b, i), seed=seed + 40 + li, sheet=2.4)
        tips.append((te, (side + out).normalized()))

    canopy_top = max(t.z for t, _ in tips) + height * 0.1
    canopy_bot = min(t.z for t, _ in tips) - height * 0.06

    def leaf_col(hue, sat):
        def f(d, co):
            hgt = max(0.0, min(1.0, (co.z - canopy_bot) / (canopy_top - canopy_bot)))
            light = 0.2 + 0.36 * max(0.0, d.z) + 0.24 * hgt + 0.09 * noise.noise(co * 0.35)
            h = hue + 0.05 * noise.noise(co * 0.09 + Vector((seed, 0, 0))) + (0.05 if d.z < -0.3 else 0.0)
            return hsv(h, sat * (1.15 - 0.3 * hgt), light * (0.66 if d.z < -0.3 else 1.0) * 0.82)
        return f

    clumps = []
    for tip, out in tips:
        r = spread * rnd.uniform(0.27, 0.34)
        clumps.append((tip + Vector((0, 0, r * 0.12)), (r * rnd.uniform(1.0, 1.2), r * rnd.uniform(1.0, 1.2), r * rnd.uniform(0.4, 0.5)), 2))
        for s in range(2):
            sr = r * rnd.uniform(0.42, 0.6)
            sd = (out + Vector((-out.y, out.x, 0)) * rnd.uniform(-0.9, 0.9)).normalized()
            clumps.append((tip + sd * r * 0.95 - Vector((0, 0, r * rnd.uniform(0.12, 0.3))), (sr, sr, sr * 0.55), 1))
    cr = spread * 0.42
    clumps.append((top + Vector((0, 0, height * 0.24)), (cr, cr, cr * 0.42), 2))
    crown = Vector((top.x, top.y, canopy_bot - height * 0.1))
    for ci, (c, rad, sub) in enumerate(clumps):
        hue = leaf_hue + rnd.uniform(-0.05, 0.05)
        leaf_clump(leaves, c, rad, leaf_col(hue, leaf_sat + rnd.uniform(-0.08, 0.08)), crown, 56 if sub == 2 else 22,
                   max(rad) * (0.52 if sub == 2 else 0.76), seed=seed * 13 + ci, droop=0.6, heart=0.52 if sub == 2 else 0)
        if rnd.random() < 0.75:
            for s_i in range(rnd.randint(1, 3)):
                a = rnd.uniform(0, 6.28)
                off = Vector((math.cos(a) * rad[0], math.sin(a) * rad[1], 0)) * rnd.uniform(0.3, 0.85)
                strand(moss, c + off - Vector((0, 0, rad[2] * 0.3)), height * rnd.uniform(0.06, 0.17), 0.26,
                       hsv(hue - 0.2, leaf_sat * 0.45, 0.26), hsv(hue - 0.24, leaf_sat * 0.4, 0.16), seed=seed * 7 + ci * 5 + s_i)
    bark.to_object(name + "_bark", material("tree_bark_ashen"), root, smooth=True)
    leaves.to_object(name + "_leaves", material("tree_leaf_ashen", rough=0.95, two_sided=True), root)
    moss.to_object(name + "_moss", material("tree_moss_ashen", rough=0.95), root)
    return root


# ---------------------------------------------------------------- far trees (open world, seen from 200 m to the horizon)

def far_tree(name, crown, trunk, seed=1, bark_rgb=BROAD_BARK, bark_mat="tree_bark_broad", leaf_mat="tree_leaf_broad", cards=22, parent=None):
    """A hundred or two triangles with the silhouette of a near tree. crown: list of
    (centre, radii); trunk: (height, base radius, top radius)."""
    root = new_root(name, parent)
    bark, leaves = Mesh(), Mesh()
    h, r1, r2 = trunk
    tube(bark, [Vector((0, 0, -1.0)), Vector((0, 0, h))], [r1, r2], 6, bark_colour(bark_rgb, seed), seed=seed, cap_top=False, sheet=r1 * 3.0)
    bot = min(c[2] - r[2] for c, r in crown)
    top = max(c[2] + r[2] for c, r in crown)
    for k, (c, r) in enumerate(crown):
        leaf_clump(leaves, c, r, canopy_colour(seed, bot, top, GREEN_HUE, 0.6), Vector((0, 0, bot)), cards, max(r) * 0.85, seed=seed * 5 + k,
                   heart=0.86, lit=0.95)
    bark.to_object(name + "_bark", material(bark_mat + "_log"), root, smooth=True)
    leaves.to_object(name + "_leaves", material(leaf_mat, rough=0.95, two_sided=True), root)
    return root


def far_greatwood(name, parent=None):
    ring = [((math.cos(a) * 13.0, math.sin(a) * 13.0, 33.0 + 1.5 * (k % 2)), (8.6, 8.6, 3.6)) for k, a in enumerate(2 * math.pi * i / 5 for i in range(5))]
    return far_tree(name, ring + [((0, 0, 37.0), (9.5, 9.5, 4.2))], (34.0, 3.4, 1.7), seed=3, bark_rgb=ASHEN_BARK,
                    bark_mat="tree_bark_ashen", leaf_mat="tree_leaf_ashen", cards=16, parent=parent)


VARIANTS = {
    "log_a": lambda p: fallen_log("log_a", seed=3, stubs=2, fungus=3, parent=p),
    "log_b": lambda p: fallen_log("log_b", seed=9, length=5.0, radius=0.62, bend=0.75, stubs=3, parent=p),
    "log_hollow": lambda p: fallen_log("log_hollow", seed=14, length=5.2, radius=0.85, bend=0.2, hollow=0.7, stubs=1, fungus=6, bark_rgb=ASHEN_BARK, bark_mat="tree_bark_ashen", parent=p),
    "log_pine": lambda p: fallen_log("log_pine", seed=21, length=5.8, radius=0.56, bend=0.12, stubs=4, bark_rgb=PINE_BARK, bark_mat="tree_bark_pine", parent=p),
    "stump_a": lambda p: stump("stump_a", seed=5, height=2.1, radius=0.62, hollow=0.66, fungus=4, parent=p),
    "stump_b": lambda p: stump("stump_b", seed=12, height=1.25, radius=0.7, roots=5, spread=1.15, bark_rgb=ASHEN_BARK, bark_mat="tree_bark_ashen", parent=p),
    "greatwood_a": lambda p: greatwood("greatwood_a", seed=5, height=44.0, spread=21.0, limbs=6, parent=p),
    "greatwood_b": lambda p: greatwood("greatwood_b", seed=23, height=38.0, spread=19.0, limbs=5, leaf_hue=0.71, parent=p),
    "greatwood_far": lambda p: far_greatwood("greatwood_far", parent=p),
    "broadleaf_far": lambda p: far_tree("broadleaf_far", [((0, 0, 5.6), (2.9, 2.9, 2.5)), ((0.5, -0.3, 7.6), (2.0, 2.0, 1.7))], (4.5, 0.45, 0.25), seed=4, parent=p),
    "pine_far": lambda p: pine_tree("pine_far", seed=3, height=9.0, width=2.3, tiers=2, parent=p),
    "palm_far": lambda p: palm_tree("palm_far", seed=2, height=7.0, bend=1.6, fronds=6, frond_len=3.2, detail=0.25, parent=p),
    "acacia_far": lambda p: far_tree("acacia_far", [((0, 0, 5.6), (4.0, 3.6, 1.0))], (5.2, 0.35, 0.2), seed=6, leaf_mat="tree_leaf_acacia", parent=p),
    "ashen_canopy_a": lambda p: ashen_tree("ashen_canopy_a", seed=3, height=9.5, spread=4.8, limbs=4, parent=p),
    "ashen_canopy_b": lambda p: ashen_tree("ashen_canopy_b", seed=11, height=8.0, spread=4.2, limbs=3, parent=p),
    "ashen_canopy_c": lambda p: ashen_tree("ashen_canopy_c", seed=27, height=11.0, spread=5.6, limbs=5, leaf_hue=0.72, parent=p),
    "ashen_teal": lambda p: ashen_tree("ashen_teal", seed=41, height=8.5, spread=4.4, limbs=4, leaf_hue=0.52, leaf_sat=0.5, parent=p),
    "palm_a": lambda p: palm_tree("palm_a", seed=2, height=7.0, bend=1.6, fronds=8, parent=p),
    "palm_b": lambda p: palm_tree("palm_b", seed=5, height=8.5, bend=2.6, fronds=9, frond_len=3.5, parent=p),
    "palm_short": lambda p: palm_tree("palm_short", seed=9, height=4.5, bend=0.6, fronds=7, frond_len=2.6, leaf_hue=0.22, parent=p),
    "broadleaf_a": lambda p: broad_tree("broadleaf_a", seed=4, height=9.0, crown_w=2.4, parent=p),
    "broadleaf_b": lambda p: broad_tree("broadleaf_b", seed=8, height=7.5, crown_w=2.8, parent=p),
    "broadleaf_c": lambda p: broad_tree("broadleaf_c", seed=15, height=10.5, crown_w=2.2, parent=p),
    "pine_a": lambda p: pine_tree("pine_a", seed=3, height=9.0, width=2.3, tiers=6, parent=p),
    "pine_b": lambda p: pine_tree("pine_b", seed=7, height=11.0, width=2.6, tiers=7, parent=p),
    "pine_small": lambda p: pine_tree("pine_small", seed=12, height=4.0, width=1.4, tiers=4, parent=p),
    "acacia_a": lambda p: ashen_tree("acacia_a", seed=6, height=7.0, spread=4.0, limbs=3, leaf_hue=0.27, leaf_sat=0.5, trunk_k=0.04,
                                    buttress=0.3, clump_z=0.55, strands=False, bark_rgb=(0.42, 0.34, 0.26), leaf_mat="tree_leaf_acacia", parent=p),
    "acacia_b": lambda p: ashen_tree("acacia_b", seed=19, height=8.5, spread=4.6, limbs=4, leaf_hue=0.25, leaf_sat=0.5, trunk_k=0.035,
                                    buttress=0.3, clump_z=0.5, strands=False, bark_rgb=(0.42, 0.34, 0.26), leaf_mat="tree_leaf_acacia", parent=p),
    "dead_tree_a": lambda p: dead_tree("dead_tree_a", seed=5, height=7.5, parent=p),
    "dead_tree_b": lambda p: dead_tree("dead_tree_b", seed=13, height=6.0, parent=p),
    "thorns_a": lambda p: thorn_bush("thorns_a", seed=2, size=3.6, parent=p),
    "thorns_b": lambda p: thorn_bush("thorns_b", seed=9, size=2.8, parent=p),
    "bush_a": lambda p: bush("bush_a", seed=1, width=2.6, height=1.7, parent=p),
    "bush_b": lambda p: bush("bush_b", seed=6, width=1.8, height=1.3, parent=p),
    "bush_small": lambda p: bush("bush_small", seed=11, width=1.1, height=0.8, parent=p),
    "grass_short": lambda p: grass("grass_short", seed=1, blades=16, height=0.5, spread=1.2, parent=p),
    "grass_medium": lambda p: grass("grass_medium", seed=4, blades=22, height=1.0, spread=1.6, parent=p),
    "grass_tall": lambda p: grass("grass_tall", seed=7, blades=26, height=1.8, spread=1.4, tall=True, parent=p),
    "flowers_a": lambda p: grass("flowers_a", seed=3, blades=10, height=0.6, spread=0.9, flowers=6, parent=p),
    "flowers_b": lambda p: grass("flowers_b", seed=8, blades=8, height=0.8, spread=1.1, flowers=9, parent=p),
    "fern_a": lambda p: fern("fern_a", seed=2, fronds=8, length=1.3, parent=p),
    "fern_b": lambda p: fern("fern_b", seed=5, fronds=10, length=0.9, parent=p),
    "reeds": lambda p: reeds("reeds", seed=3, stems=26, height=2.0, parent=p),
    "cattails": lambda p: reeds("cattails", seed=6, stems=18, height=2.2, cattails=7, parent=p),
    "lilypads_a": lambda p: lilypads("lilypads_a", seed=1, pads=3, flower=True, parent=p),
    "lilypads_b": lambda p: lilypads("lilypads_b", seed=4, pads=2, flower=False, parent=p),
    "mushrooms_brown": lambda p: mushrooms("mushrooms_brown", seed=2, count=5, cap_rgb=(0.55, 0.32, 0.2), size=1.6, parent=p),
    "mushrooms_violet": lambda p: mushrooms("mushrooms_violet", seed=7, count=6, cap_rgb=(0.42, 0.3, 0.62), size=1.4, parent=p),
    "cactus_a": lambda p: cactus("cactus_a", seed=2, height=2.8, arms=2, parent=p),
    "cactus_b": lambda p: cactus("cactus_b", seed=5, height=2.2, arms=1, parent=p),
}


def clear_previous():
    for ob in list(bpy.data.objects):
        if any(ob.name == k or ob.name.startswith(k + "_") for k in VARIANTS):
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
        ob.location = (i * globals().get("GAP", 12.0), 0, 0)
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
