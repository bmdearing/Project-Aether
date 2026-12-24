"""The Starborn: demons that come down inside meteors. A body of night sky under a broken crust of
meteoric iron, horns that close into a crescent, a small star held between them.

Run headless:  blender -b --factory-startup --python tools/blender/build_starborn.py -- [demon imp] [review=<folder>]
Writes assets/models/characters/starborn_<key>.glb (with review= it only renders a sheet there).

The body is the Quaternius Superhero_Male (hero_characters.py), reshaped by bone and decimated. The
crust is grown on it: points spread over the armoured parts, each the middle of a Voronoi plate laid
on the surface with a gap to its neighbours. Two materials, drawn in game by starborn_void.gdshader and
starborn_crust.gdshader (starborn_post_import.gd). Vertex colour: red = brightness (void: how far it
burns as starlight; crust: tone), green = heat (the crust's edges, where the light leaks out).
UVs are metres on the resting body.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
HK = {"BUILD": [], "__file__": __file__}
exec(open(os.path.join(HERE, "hero_characters.py"), encoding="utf-8").read(), HK)
ROOT = HK["ROOT"]
KC = {"ROOT": ROOT}
exec(open(os.path.join(HERE, "keyframe_clips.py"), encoding="utf-8").read(), KC)
Builder, lathe = HK["Builder"], HK["lathe"]
VOID, CRUST = 0, 1

# parts: bone prefix -> (scale across the limb or trunk, scale along x for trunk bones)
PLANS = {
    "demon": {
        "seed": 4, "family": "brawler", "body_tris": 1250,
        "bulk": {"spine_03": 1.24, "spine_02": 1.14, "spine_01": 0.95, "clavicle": 1.28, "neck": 1.35, "upperarm": 1.2,
                 "lowerarm": 1.42, "hand": 1.22, "pelvis": 0.98, "thigh": 1.08, "calf": 1.16, "foot": 1.2, "ball": 1.2, "Head": 0.98},
        "plate": 0.158, "small": 0.114, "claw": 0.15,
        "horns": [[(0.055, -0.03, 0.09), (0.17, -0.05, 0.13), (0.27, -0.07, 0.25), (0.27, -0.09, 0.4), (0.17, -0.1, 0.51), (0.045, -0.1, 0.55)]],
        "horn_r": 0.056, "star": (0.0, -0.09, 0.36), "star_r": 0.07,
        "shards": 4, "shard_len": 0.27,
    },
    "imp": {
        "seed": 9, "family": "caster", "body_tris": 1250,
        "bulk": {"spine_03": 0.86, "spine_02": 0.8, "spine_01": 0.76, "clavicle": 0.85, "neck": 0.85, "upperarm": 0.76,
                 "lowerarm": 0.95, "hand": 1.25, "pelvis": 0.8, "thigh": 0.78, "calf": 0.85, "foot": 1.25, "ball": 1.25, "Head": 1.22},
        "plate": 0.14, "small": 0.108, "claw": 0.12,
        "horns": [[(0.07, -0.02, 0.1), (0.15, 0.05, 0.17), (0.2, 0.17, 0.2), (0.2, 0.3, 0.28), (0.15, 0.36, 0.4)]],
        "horn_r": 0.042, "star": (0.0, -0.165, 0.1), "star_r": 0.045,
        "shards": 3, "shard_len": 0.2,
    },
}
# Clips kept: only what the animation sets name.
CLIPS = {"demon": ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Punch_Cross", "Death01"],
         "imp": ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Spell_Simple_Shoot", "Death01"]}


def key_of(weights, table):
    """Weighted mean of a table keyed by bone prefix."""
    tot = acc = 0.0
    for n, w in weights.items():
        k = next((k for k in table if n.startswith(k)), None)
        if k is None:       # fingers go with the hand
            k = "hand" if n.split("_")[0] in ("index", "middle", "ring", "pinky", "thumb") else None
        acc += w * (table[k] if k else 1.0)
        tot += w
    return acc / tot if tot else 1.0


def reshape(h, plan):
    """Swells or thins each part about its own axis, and rubs the face smooth."""
    me = h.body.data
    bm = bmesh.new()        # the import splits the skin along its texture seams
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    bm.to_mesh(me)
    bm.free()
    J = h.joint
    axes = {}
    for s in ("_l", "_r"):
        for a, b in (("upperarm", "lowerarm"), ("lowerarm", "hand"), ("thigh", "calf"), ("calf", "foot")):
            axes[a + s] = (J(a + s), J(b + s))
    for v in me.vertices:
        w = h.weights(v)
        if not w:
            continue
        k = key_of(w, plan["bulk"])
        top = max(w, key=w.get)
        side = "_l" if v.co.x > 0 else "_r"
        p = v.co.copy()
        if top in axes:
            a, b = axes[top]
            t = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
            c = a.lerp(b, t)
        elif top.startswith(("foot", "ball")):
            c = Vector((J("foot" + side).x, J("foot" + side).y, 0.0))
        elif top.startswith(("spine", "pelvis", "neck")):
            c = Vector((0.0, J("spine_02").y, p.z))
        elif top.startswith("clavicle"):
            c = Vector((0.0, J("spine_03").y, J("spine_03").z))
        elif top == "Head":
            c = J("Head") + Vector((0, 0, 0.03))
        else:
            c = J("hand" + side)
        v.co = c + (p - c) * k
    # no nose, lips or ears: the face is a dark window with eyes in it
    bm = bmesh.new()
    bm.from_mesh(me)
    dl = bm.verts.layers.deform.active
    gi = next(g.index for g in h.body.vertex_groups if g.name == "Head")
    head = [v for v in bm.verts if v[dl].get(gi, 0.0) > 0.7]
    for _ in range(26):
        bmesh.ops.smooth_vert(bm, verts=head, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(me)
    bm.free()
    h._bvh = None


def decimate(h, tris):
    now = sum(len(p.vertices) - 2 for p in h.body.data.polygons)
    m = h.body.modifiers.new("Less", "DECIMATE")
    m.ratio = tris / now
    m.use_symmetry = True
    bpy.context.view_layer.objects.active = h.body
    bpy.ops.object.modifier_move_to_index(modifier="Less", index=0)
    bpy.ops.object.modifier_apply(modifier="Less")
    h._bvh = None


class Skin:
    """The body's surface for things grown on it: points, normals and the weights there."""

    def __init__(self, h):
        self.h, me = h, h.body.data
        self.bvh = h.bvh()
        self.w = [h.weights(v) for v in me.vertices]
        self.kd = KDTree(len(me.vertices))
        for v in me.vertices:
            self.kd.insert(v.co, v.index)
        self.kd.balance()

    def weights(self, p):
        acc = {}
        for _, i, d in self.kd.find_n(p, 3):
            for b, w in self.w[i].items():
                acc[b] = acc.get(b, 0.0) + w / (d + 0.004)
        best = sorted(acc.items(), key=lambda e: -e[1])[:4]
        return dict(best)

    def drop(self, p, n):
        """The surface under p, looking along -n."""
        hit = self.bvh.ray_cast(p + n * 0.09, -n, 0.2)
        if hit[0] is None:
            hit = self.bvh.find_nearest(p)
        return hit[0]


def armoured(p, n, w):
    """Size class of the crust at a spot: 0 bare, 1 large plates, 2 small ones."""
    top = max(w, key=w.get)
    x, front = abs(p.x), n.y < -0.25
    if top.startswith("Head"):
        return 2 if n.y > -0.35 or n.z > 0.75 else 0
    if top.startswith(("spine_03", "clavicle", "neck")):
        return 0 if (front and x < 0.075) or n.z < -0.6 else 1
    if top.startswith("spine_02"):
        return 0 if front and x < 0.09 else 1
    if top.startswith("spine_01"):
        return 1 if not front else 0
    if top.startswith("pelvis"):
        return 1 if x > 0.09 or not front else 0
    if top.startswith("upperarm"):
        return 2 if n.z > 0.05 else 0
    if top.startswith("lowerarm"):
        return 2 if n.z > -0.45 else 0
    if top.startswith("hand"):
        return 2 if n.z > 0.55 else 0
    if top.startswith("thigh"):
        return 1 if n.x * p.x > -0.15 * x and (n.y < 0.1 or n.x * p.x > 0.3 * x) else 0
    if top.startswith("calf"):
        return 2 if n.y < 0.2 and n.x * p.x > -0.5 * x else 0
    if top.startswith("foot"):
        return 2 if n.z > 0.3 else 0
    return 0


def frame(n):
    a = n.cross(Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0))).normalized()
    return a, n.cross(a).normalized()


class Crust(Builder):
    """Builder with a tone and a heat per vertex, and UVs in metres."""

    def __init__(self):
        super().__init__()
        self.col = {}

    def cv(self, co, weights, tone=0.5, heat=0.0):
        v = self.v(co, weights, (co.x + co.y * 0.6, co.z + co.y * 0.4))
        self.col[v] = (tone, heat, 0.0, 1.0)
        return v

    def paint(self):
        layer = self.bm.loops.layers.float_color.new("Col")
        for f in self.bm.faces:
            for l in f.loops:
                l[layer] = self.col[l.vert]


def scatter(h, plan, rng):
    """Points on the armoured parts, no two closer than their plates are wide. Mirrored."""
    skin = h.skin
    me = h.body.data
    tris = []
    for p in me.polygons:
        c = p.center
        if c.x < -0.001:
            continue
        kind = armoured(c, p.normal, skin.weights(c))
        if kind:
            tris.append((p, kind))
    areas = [p.area for p, _ in tris]
    pts = []
    for _ in range(9000):
        p, kind = rng.choices(tris, areas)[0]
        a, b, c = [me.vertices[i].co for i in rng.sample(list(p.vertices), 3)]
        u, v = sorted((rng.random(), rng.random()))
        q = a * u + b * (v - u) + c * (1 - v)
        r = plan["plate"] if kind == 1 else plan["small"]
        if q.x < r * 0.45:
            if p.normal.y < -0.25 and q.z > 1.0:      # the breast stays open down the middle
                continue
            q.x = 0.0
        if all((q - o).length > (r + s) * 0.5 for o, _, s in pts):
            pts.append((q, p.normal.copy(), r))
    out = []
    for q, n, r in pts:
        if q.x == 0.0:
            n.x = 0.0
        out.append((q, n.normalized(), r))
        if q.x > 0.0:
            out.append((Vector((-q.x, q.y, q.z)), Vector((-n.x, n.y, n.z)).normalized(), r))
    return out


def plates(h, cb, plan, rng):
    skin = h.skin
    pts = scatter(h, plan, rng)
    for i, (q, n, r) in enumerate(pts):
        a, b = frame(n)
        sides = 7
        turn = rng.random() * math.tau
        poly = [Vector((math.cos(turn + math.tau * k / sides), math.sin(turn + math.tau * k / sides))) * r * 0.92 for k in range(sides)]
        for j, (o, m, _) in enumerate(pts):
            if j == i or (o - q).length > r * 2.4 or n.dot(m) < -0.2:
                continue
            d = Vector(((o - q).dot(a), (o - q).dot(b)))
            if d.length < 1e-4:
                continue
            half, d = d.length * 0.5 - r * 0.055, d.normalized()
            cut = []
            for k, p in enumerate(poly):        # clip to the near side of the half-way line
                nxt = poly[(k + 1) % len(poly)]
                s0, s1 = p.dot(d) - half, nxt.dot(d) - half
                if s0 <= 0:
                    cut.append(p)
                if s0 * s1 < 0:
                    cut.append(p.lerp(nxt, s0 / (s0 - s1)))
            poly = cut
            if len(poly) < 3:
                break
        # short edges go: they only cost triangles
        k = 0
        while len(poly) > 4 and k < len(poly):
            if (poly[k] - poly[(k + 1) % len(poly)]).length < r * 0.5:
                poly[k] = (poly[k] + poly[(k + 1) % len(poly)]) * 0.5
                poly.pop((k + 1) % len(poly))
            else:
                k += 1
        if len(poly) < 3:
            continue
        lift = 0.012 + r * rng.uniform(0.08, 0.17)
        tone = rng.uniform(0.25, 0.8)
        w = skin.weights(q)
        low, high = [], []
        for p in poly:
            s = skin.drop(q + a * p.x + b * p.y, n)
            low.append(cb.cv(s - n * 0.012, w, tone, 1.0))
            high.append(cb.cv(s.lerp(q, 0.13) + n * lift * rng.uniform(0.75, 1.1), w, tone, 0.12))
        top = cb.cv(skin.drop(q, n) + n * lift * 1.45, w, min(tone + 0.2, 1.0), 0.0)
        for k in range(len(poly)):
            j = (k + 1) % len(poly)
            cb.f([low[k], low[j], high[j], high[k]])
            cb.f([high[k], high[j], top])
    return len(pts)


def spike(cb, base, tip, radius, weights, sides=4, tone=0.5, tip_heat=0.0, bend=Vector((0, 0, 0))):
    d = (tip - base).normalized()
    a, b = frame(d)
    mid = base.lerp(tip, 0.45) + bend
    rings = [[cb.cv(c + (a * math.cos(math.tau * k / sides) + b * math.sin(math.tau * k / sides)) * r, weights, tone, heat)
              for k in range(sides)] for c, r, heat in ((base, radius, 0.7), (mid, radius * 0.72, tip_heat * 0.25))]
    end = cb.cv(tip, weights, tone, tip_heat)
    for k in range(sides):
        j = (k + 1) % sides
        cb.f([rings[0][k], rings[0][j], rings[1][j], rings[1][k]])
        cb.f([rings[1][k], rings[1][j], end])


def curve(pts, count):
    """Catmull-Rom through pts, count points."""
    out = []
    for i in range(count):
        u = i * (len(pts) - 1) / (count - 1)
        k = min(int(u), len(pts) - 2)
        f = u - k
        a, b, c, d = (pts[max(0, min(len(pts) - 1, k + o))] for o in (-1, 0, 1, 2))
        out.append((b * 2 + (c - a) * f + (a * 2 - b * 5 + c * 4 - d) * f * f + (b * 3 - a - c * 3 + d) * f ** 3) * 0.5)
    return out


def horn(cb, pts, r, weights):
    """A ridged horn along pts, its tip hot."""
    pts = curve(pts, 8)
    n = len(pts)
    prev = side = None
    sides = 5
    for i, p in enumerate(pts):
        t = i / (n - 1)
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = frame(d)[0] if side is None else (side - d * side.dot(d)).normalized()     # carried along, so it can't twist
        a, b = side, d.cross(side)
        if i == n - 1:
            ring = [cb.cv(p, weights, 0.9, 1.0)] * sides
        else:
            rr = r * (1 - t) ** 0.7
            ring = [cb.cv(p + (a * math.cos(math.tau * k / sides) + b * math.sin(math.tau * k / sides)) * rr, weights,
                          0.35 + 0.35 * t, max(0.0, t - 0.45) * 1.5) for k in range(sides)]
        if prev:
            for k in range(sides):
                j = (k + 1) % sides
                cb.f([prev[k], prev[j], ring[j], ring[k]] if i < n - 1 else [prev[k], prev[j], ring[k]])
        prev = ring


def star(cb, c, r, weights):
    """Eight-faced, drawn out up and down."""
    ax = [Vector((r * 0.45, 0, 0)), Vector((0, r * 0.45, 0)), Vector((-r * 0.45, 0, 0)), Vector((0, -r * 0.45, 0))]
    ring = [cb.cv(c + d, weights, 1.0) for d in ax]
    for tip, flip in ((Vector((0, 0, r)), False), (Vector((0, 0, -r)), True)):
        e = cb.cv(c + tip, weights, 1.0)
        for k in range(4):
            j = (k + 1) % 4
            cb.f([ring[j], ring[k], e] if flip else [ring[k], ring[j], e])


def material(name):
    """A stand-in for Blender; the game swaps in its shader by name. Reads the colours, or the
    exporter leaves them out."""
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    at = nt.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "Col"
    nt.links.new(at.outputs["Color"], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.5
    return m


def build(key):
    plan = PLANS[key]
    rng = random.Random(plan["seed"])
    HK["fresh_scene"]()
    h = HK["Hero"]("Starborn" + key.title(), "Superhero_Male")
    for o in h.parts:
        if o is not h.body:
            bpy.data.objects.remove(o, do_unlink=True)
    h.parts = [h.body]
    reshape(h, plan)
    me = h.body.data
    decimate(h, plan["body_tris"])
    h.skin = Skin(h)
    mats = [material("starborn_void"), material("starborn_crust")]

    cb = Crust()
    n = plates(h, cb, plan, rng)
    # talons over the knuckles: the clips keep the hands closed
    for s in ("_l", "_r"):
        for finger in ("index", "middle", "ring", "pinky"):
            a, b = h.joint(finger + "_01" + s), h.joint(finger + "_02" + s)
            d = (b - a).normalized()
            L = plan["claw"] * (0.8 if finger == "pinky" else 1.0)
            spike(cb, b - d * 0.02 + Vector((0, 0, 0.004)), b + d * L + Vector((0, 0, -0.3 * L)), 0.017, {finger + "_01" + s: 1.0}, 4, 0.7, 0.9, Vector((0, 0, 0.014)))
    for s in (1, -1):
        sfx = "_l" if s > 0 else "_r"
        # toes, elbows, knees
        foot = h.joint("ball" + sfx)
        for k in (-1, 0, 1):
            at = Vector((foot.x + k * 0.034, foot.y - 0.045, 0.03))
            spike(cb, at, at + Vector((k * 0.02, -0.12, -0.022)), 0.022, {"ball" + sfx: 1.0}, 4, 0.7, 0.5)
        el = h.joint("lowerarm" + sfx)
        spike(cb, el + Vector((s * 0.03, 0.035, 0)), el + Vector((-s * 0.05, 0.2, 0.02)), 0.032, {"lowerarm" + sfx: 1.0}, 4, 0.5, 0.6)
        kn = h.joint("calf" + sfx)
        spike(cb, kn + Vector((0, -0.045, -0.01)), kn + Vector((0, -0.14, 0.12)), 0.036, {"calf" + sfx: 1.0}, 4, 0.5, 0.4)
        # brow and jaw tusks frame the face
        head = h.joint("Head")
        for a, b, r in (((0.075, -0.075, 0.12), (0.03, -0.155, 0.075), 0.022), ((0.062, -0.05, 0.0), (0.05, -0.17, -0.05), 0.022)):
            k = plan["bulk"]["Head"]
            spike(cb, head + Vector((a[0] * s, a[1], a[2])) * k, head + Vector((b[0] * s, b[1], b[2])) * k, r, {"Head": 1.0}, 4, 0.6, 0.3)
        for pts in plan["horns"]:
            horn(cb, [head + Vector((p[0] * s, p[1], p[2])) for p in pts], plan["horn_r"], {"Head": 1.0})
        # shards of the meteor still in its shoulders
        for i in range(plan["shards"]):
            t = i / max(plan["shards"] - 1, 1)
            at = h.joint("clavicle" + sfx).lerp(h.joint("upperarm" + sfx), 0.35 + 0.65 * t) + Vector((0, 0.09 - 0.05 * t, 0.0))
            d = Vector((s * (0.25 + 0.5 * t), rng.uniform(0.25, 0.8), rng.uniform(0.7, 1.1))).normalized()
            hit = h.skin.bvh.ray_cast(at + d * 0.5, -d)
            at = hit[0] if hit[0] else at
            spike(cb, at - d * 0.03, at + d * plan["shard_len"] * rng.uniform(0.5, 1.15), 0.034, h.skin.weights(at), 4, rng.uniform(0.3, 0.8), 0.8)
    # a ridge down the back
    for i, z in enumerate((1.46, 1.34, 1.21, 1.07)):
        y = h.surface_y(0.0, z, front=False)
        if y is not None:
            at = Vector((0, y, z))
            spike(cb, at - Vector((0, 0.03, 0)), at + Vector((0, 0.15 - 0.02 * i, 0.09)), 0.034, h.skin.weights(at), 4, 0.5, 0.7)
    bmesh.ops.recalc_face_normals(cb.bm, faces=cb.bm.faces[:])
    cb.paint()
    crust = cb.object(h, h.name + "_Crust", [mats[CRUST]], smooth=False)

    # light: eyes, the star, burning on the void's material
    lb = Crust()
    head = h.joint("Head")
    star(lb, head + Vector(plan["star"]), plan["star_r"], {"Head": 1.0})
    for s in (1, -1):
        for x, z, L in ((0.034, 0.075, 0.03), (0.05, 0.045, 0.018)):
            k = plan["bulk"]["Head"]
            c = head + Vector((x * s, 0, z)) * k
            pts = []
            for dx, dz in ((s, 0.6), (0.15 * s, 0.4), (-s, -0.35), (0.1 * s, -0.25)):
                p = c + Vector((dx * L * k, 0, dz * L * k))
                y = h.surface_y(p.x, p.z)
                pts.append(Vector((p.x, (y if y is not None else head.y - 0.1) - 0.007, p.z)))
            vs = [lb.cv(p, {"Head": 1.0}, 1.0) for p in pts]
            lb.f(vs if s < 0 else vs[::-1])
    lb.paint()
    light = lb.object(h, h.name + "_Light", [mats[VOID]], smooth=False)

    # the body itself: starlight gathers in the breast
    me = h.body.data
    me.materials.clear()
    me.materials.append(mats[VOID])
    while len(me.color_attributes):
        me.color_attributes.remove(me.color_attributes[0])
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    heart = Vector((0, h.surface_y(0, 1.3) or -0.12, 1.3))
    uv = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        p.use_smooth = True
        p.material_index = 0
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            col.data[li].color = (0.55 * max(0.0, 1 - (c - heart).length / 0.17), 0, 0, 1)
            uv.data[li].uv = (c.x + c.y * 0.6, c.z + c.y * 0.4)
    for o in (crust, light):
        o.data.color_attributes.active_color = o.data.color_attributes["Col"]
    print("STARBORN", key, "plates", n, "tris", h.triangles(), "body", sum(len(p.vertices) - 2 for p in me.polygons))
    return h, plan


# Wide feet: the shared brawler stance stands these heavy legs on one line.
STANCE = {"brawler": KC["sym"]({"thigh_l": (0, -15, 0), "calf_l": (0, 2, 0), "foot_l": (0, 13, 0)})}


def combat_clips(rig, family):
    """keyframe_clips.humanoid_clips with STANCE added to the ready pose."""
    src = open(os.path.join(HERE, "clips_humanoid.py"), encoding="utf-8").read()
    ns = {"KC": KC, "RIG": rig, "FAMILY": family, "STANCE": STANCE.get(family, {})}
    exec(src.replace("kf.plant(", "READY = merge(READY, STANCE)\nkf.plant(", 1), ns)
    names = list(ns["build_actions"]())
    return names + (demon_clips(ns) if family == "brawler" else [])


def demon_clips(ns):
    """The Starborn Demon's own two. StarbornDemon.gd repeats their timing: the breath pours from
    frame 31 of 87, the leap leaves the ground at 15 and lands at 39 of 57."""
    merge, sym, mix, ready, kf = KC["merge"], KC["sym"], KC["mix"], ns["READY"], ns["kf"]
    rear = merge(ready, sym({"upperarm_l": (30, -50, 0), "lowerarm_l": (-10, 0, 0), "hand_l": (20, 0, 0)}), {
        "pelvis": {"rot": (-8, 0, 0), "loc": (0, 0.07, 0.03)}, "spine_01": (-14, 0, 0), "spine_02": (-16, 0, 0),
        "spine_03": (-10, 0, 0), "neck_01": (-8, 0, 0), "Head": (-14, 0, 0)})
    pour = merge(ready, sym({"upperarm_l": (75, -35, 0), "lowerarm_l": (5, 0, 0), "hand_l": (25, 0, 0)}), {
        "pelvis": {"rot": (6, 0, 0), "loc": (0, -0.1, -0.08)}, "spine_01": (10, 0, 0), "spine_02": (12, 0, 0),
        "spine_03": (6, 0, 0), "neck_01": (-6, 0, 0), "Head": (-6, 0, 0)})
    shake = merge(pour, {"spine_02": (3, 0, 0), "Head": (3, 0, 0)}, sym({"upperarm_l": (4, -4, 0)}))
    kf.clip("Nebula_Breath", [
        (1, ready, "SINE", "EASE_IN_OUT"), (26, rear, "EXPO", "EASE_IN"), (31, pour, "SINE"), (43, shake, "SINE"),
        (55, pour, "SINE"), (67, shake, "SINE"), (76, pour, "SINE", "EASE_IN_OUT"), (87, ready)], "Nebula_Breath_Armature")
    legs = sym({"thigh_l": (-20, 0, 0), "calf_l": (42, 0, 0), "foot_l": (-20, 0, 0)})
    crouch = merge(ready, legs, sym({"upperarm_l": (80, -12, 0), "lowerarm_l": (15, 0, 0)}), {
        "pelvis": {"rot": (12, 0, 0), "loc": (0, 0.05, -0.24)}, "spine_01": (10, 0, 0), "spine_02": (8, 0, 0), "Head": (-14, 0, 0)})
    rise = merge(ready, sym({"thigh_l": (24, 0, 0), "calf_l": (10, 0, 0), "upperarm_l": (-90, -14, 0), "lowerarm_l": (20, 0, 0)}), {
        "pelvis": {"rot": (-8, 0, 0), "loc": (0, 0, 0.06)}, "spine_01": (-8, 0, 0), "spine_02": (-8, 0, 0), "_free": True})
    apex = merge(ready, sym({"thigh_l": (-42, 0, 0), "calf_l": (62, 0, 0), "upperarm_l": (-115, -18, 0), "lowerarm_l": (35, 0, 0)}), {
        "pelvis": {"rot": (-6, 0, 0), "loc": (0, 0, 0.05)}, "spine_01": (-10, 0, 0), "spine_02": (-10, 0, 0), "Head": (8, 0, 0), "_free": True})
    slam = merge(ready, legs, sym({"upperarm_l": (12, 4, 0), "lowerarm_l": (30, 0, 0)}), {
        "pelvis": {"rot": (18, 0, 0), "loc": (0, -0.04, -0.28)}, "spine_01": (16, 0, 0), "spine_02": (16, 0, 0), "spine_03": (8, 0, 0), "Head": (-20, 0, 0)})
    kf.clip("Star_Leap", [
        (1, ready, "SINE", "EASE_IN_OUT"), (12, crouch, "EXPO", "EASE_IN"), (16, rise, "SINE", "EASE_IN_OUT"),
        (28, apex, "SINE"), (34, apex, "EXPO", "EASE_IN"), (39, slam, "SINE"), (47, mix(slam, ready, 0.15), "SINE", "EASE_IN_OUT"),
        (57, ready)], "Star_Leap_Armature")
    return ["Nebula_Breath", "Star_Leap"]


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = next((a.split("=", 1)[1] for a in args if a.startswith("review=")), None)
    keys = [a for a in args if a in PLANS] or list(PLANS)
    for key in keys:
        h, plan = build(key)
        HK["ual_clip"]("Idle_Loop")
        clips = CLIPS[key] + combat_clips(h.rig, plan["family"]) if not folder else []
        if folder:
            HK["pose"](h, "Idle_Loop", 0.3)
            HK["review"](h, os.path.join(folder, "starborn_%s.png" % key), ((0, -1, 0.1), (0.9, -1, 0.25), (0.2, 1, 0.25)), Vector((0, 0, 1.1)), 1.25)
            for part, bone in (("hand", "hand_l"), ("head", "Head")):
                at = h.rig.matrix_world @ h.rig.pose.bones[bone].head
                HK["review"](h, os.path.join(folder, "starborn_%s_%s.png" % (key, part)), ((0, -1, 0.1), (0.9, -1, 0.25), (1, 0.3, 0.1)), at, 0.3)
        else:
            path = os.path.join(ROOT, "assets", "models", "characters", "starborn_%s.glb" % key)
            HK["export"](h, path, clips)
            print("exported", path, os.path.getsize(path))


main()
