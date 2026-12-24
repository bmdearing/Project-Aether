"""The greatsword models, one per moveset: Zweihander (cleave), Claymore (guard), Flamberge (halfsword).

Run headless, one process per name:
    blender -b --factory-startup --python tools/blender/build_greatswords.py -- <name> [--review <dir>] [--draft] [--views hilt,tip]
Writes assets/models/weapons/<name>.glb and its weapons_manifest.json row. --draft skips the export.

Grip space as in build_melee_weapons.py: +Z tip, origin in the main fist, -Y face. Each sword is one mesh with one
baked 1024 atlas (colour, normal, roughness + metal). The blade's front is laid out in three strips across the top of
the atlas and its back mirrors it; the hilt is packed underneath.
"""
import bpy
import bmesh
import json
import math
import os
import sys
import time
import types
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
# That script ends in a bare main(), which re-exports every weapon: load it without that line.
_src = open(os.path.join(HERE, "build_melee_weapons.py"), encoding="utf-8").read().rstrip()
assert _src.endswith("\nmain()")
bmw = types.SimpleNamespace(**(lambda g: (exec(compile(_src[:-len("main()")], "build_melee_weapons.py", "exec"), g), g)[1])({"__name__": "build_melee_weapons"}))
at, lathe, loft, tube, prism, marker = bmw.at, bmw.lathe, bmw.loft, bmw.tube, bmw.prism, bmw.marker

OUT = os.path.join(HERE, "..", "..", "assets", "models", "weapons")
SIZE = 1024
PAD = 6 / SIZE


# --- shaders the atlas is baked from ---

class Nodes:
    """Short-hand for building a procedural surface in metres."""

    def __init__(self, name):
        self.mat = bpy.data.materials.new(name)
        self.mat.use_nodes = True
        self.t = self.mat.node_tree
        self.t.nodes.clear()
        self.pos = self.new("ShaderNodeNewGeometry").outputs["Position"]
        s = self.new("ShaderNodeSeparateXYZ")
        self.t.links.new(self.pos, s.inputs[0])
        self.x, self.y, self.z = s.outputs

    def new(self, kind, **props):
        n = self.t.nodes.new(kind)
        for k, v in props.items():
            setattr(n, k, v)
        return n

    def put(self, sock, v):
        if isinstance(v, bpy.types.NodeSocket):
            self.t.links.new(v, sock)
        elif isinstance(v, tuple) and len(v) == 3 and sock.type == "RGBA":
            sock.default_value = (*v, 1.0)
        else:
            sock.default_value = v

    def math(self, op, a, b=0.0, c=0.0):
        n = self.new("ShaderNodeMath", operation=op)
        for s, v in zip(n.inputs, (a, b, c)):
            self.put(s, v)
        return n.outputs[0]

    def step(self, a, b, v):
        n = self.new("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        for k, s in (("Value", v), ("From Min", a), ("From Max", b)):
            self.put(n.inputs[k], s)
        return n.outputs[0]

    def noise(self, scale, detail=3.0, stretch=(1, 1, 1), offset=0.0):
        m = self.new("ShaderNodeMapping")
        m.inputs["Scale"].default_value = stretch
        m.inputs["Location"].default_value = (offset, offset * 1.7, offset * 0.6)
        self.t.links.new(self.pos, m.inputs[0])
        n = self.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        self.t.links.new(m.outputs[0], n.inputs["Vector"])
        return n.outputs[0]

    def mix(self, f, a, b, blend="MIX"):
        n = self.new("ShaderNodeMix", data_type="RGBA", blend_type=blend)
        for s, v in ((n.inputs[0], f), (n.inputs[6], a), (n.inputs[7], b)):
            self.put(s, v)
        return n.outputs[2]

    def ao(self, dist):
        n = self.new("ShaderNodeAmbientOcclusion", samples=16)
        n.inputs["Distance"].default_value = dist
        return n.outputs["AO"]

    def edges(self, radius):
        """0..1 near an outer edge, broken up by noise."""
        b = self.new("ShaderNodeBevel", samples=8)
        b.inputs["Radius"].default_value = radius
        d = self.new("ShaderNodeVectorMath", operation="DOT_PRODUCT")
        self.t.links.new(b.outputs[0], d.inputs[0])
        self.t.links.new(self.new("ShaderNodeNewGeometry").outputs["Normal"], d.inputs[1])
        near = self.step(0.004, 0.09, self.math("SUBTRACT", 1.0, d.outputs["Value"]))
        return self.math("MULTIPLY", near, self.step(0.3, 0.55, self.noise(160, 3)))

    def done(self, colour, rough, metal, height, strength, bevel=0.0007):
        """Keeps the finished sockets; pass_() wires one of them to the output."""
        bump = self.new("ShaderNodeBump")
        bump.inputs["Distance"].default_value = strength
        self.put(bump.inputs["Height"], height)
        bev = self.new("ShaderNodeBevel", samples=8)
        bev.inputs["Radius"].default_value = bevel
        self.t.links.new(bev.outputs[0], bump.inputs["Normal"])
        orm = self.new("ShaderNodeCombineColor")
        for s, v in zip(orm.inputs, (1.0, rough, metal)):
            self.put(s, v)
        self.colour, self.orm, self.normal = colour, orm.outputs[0], bump.outputs[0]
        self.emit, self.bsdf = self.new("ShaderNodeEmission"), self.new("ShaderNodeBsdfDiffuse")
        self.out = self.new("ShaderNodeOutputMaterial")
        self.t.links.new(self.normal, self.bsdf.inputs["Normal"])
        return self

    def pass_(self, kind):
        if kind == "normal":
            self.t.links.new(self.bsdf.outputs[0], self.out.inputs[0])
        else:
            self.t.links.new(self.colour if kind == "colour" else self.orm, self.emit.inputs[0])
            self.t.links.new(self.emit.outputs[0], self.out.inputs[0])


def metal(name, base, stain, bright, rough, metallic, stain_k=0.5, wear=1.0, brush=1.0, pits=0.25, temper=None, blued=None):
    """Worked metal: lengthwise polish lines, stains, darker recesses, rubbed edges.
    temper = (depth, wave, colour): a hardened band along the edge. blued = (from z, to z, colour): heat colour that fades out."""
    n = Nodes(name)
    cloud = n.step(0.42, 0.72, n.noise(38, 5, offset=3.0))
    fine = n.noise(700, 2, (1, 1, 0.03), 1.0)
    pit = n.step(0.7, 0.78, n.noise(330, 2, offset=7.0))
    cavity = n.ao(0.014)
    col = n.mix(n.math("MULTIPLY", cloud, stain_k), base, stain)
    col = n.mix(n.math("MULTIPLY", pit, pits), col, stain)
    if blued:
        z = n.math("ADD", n.z, n.math("MULTIPLY", n.math("SUBTRACT", n.noise(60, 3, offset=9.0), 0.5), 0.05))
        col = n.mix(n.step(blued[0], blued[1], z), n.mix(n.math("MULTIPLY", cloud, 0.4), blued[2], stain), col)
    if temper:
        d = n.new("ShaderNodeAttribute", attribute_name="edge_d").outputs["Fac"]
        wave = n.math("MULTIPLY", n.math("SUBTRACT", n.noise(75, 2, (0, 0, 1), 4.0), 0.5), temper[1] * 2)
        off = n.math("SUBTRACT", n.math("ADD", d, wave), temper[0])
        hard = n.math("SUBTRACT", 1.0, n.step(-0.0004, 0.0009, off))
        line_ = n.math("SUBTRACT", 1.0, n.step(0.0, 0.0011, n.math("ABSOLUTE", off)))
        col = n.mix(n.math("MULTIPLY", line_, 0.8), n.mix(hard, col, temper[2]), bright)
    line = n.math("MULTIPLY_ADD", fine, 0.36 * brush, 1.0 - 0.18 * brush)
    col = n.mix(1.0, col, n.mix(line, (0, 0, 0), (1, 1, 1)), "MULTIPLY")
    rub = n.math("MULTIPLY", n.edges(0.0016), n.math("MULTIPLY", n.step(0.55, 0.9, cavity), wear))
    col = n.mix(rub, col, bright)
    col = n.mix(1.0, col, n.mix(n.step(0.1, 0.95, cavity), (0.26, 0.22, 0.2), (1, 1, 1)), "MULTIPLY")
    r = n.math("ADD", rough, n.math("MULTIPLY", cloud, 0.14))
    r = n.math("ADD", r, n.math("MULTIPLY", n.math("SUBTRACT", fine, 0.5), 0.22 * brush))
    r = n.math("SUBTRACT", r, n.math("MULTIPLY", rub, 0.12))
    m = n.math("SUBTRACT", metallic, n.math("MULTIPLY", cloud, 0.15))
    h = n.math("SUBTRACT", n.math("MULTIPLY", fine, 0.25 * brush), n.math("MULTIPLY", pit, pits))
    return n.done(col, r, m, h, 0.00035)


def wrapped(name, base, dark, light, pitch, turns=1.0, cord=None, axis=0.0):
    """Leather strap wound in a spiral; cord = (colour, metal) runs a twisted wire along every seam."""
    n = Nodes(name)
    turn = n.math("DIVIDE", n.math("ARCTAN2", n.y, n.math("SUBTRACT", n.x, axis)), 2 * math.pi)
    p = n.math("FRACT", n.math("ADD", n.math("DIVIDE", n.z, pitch), n.math("MULTIPLY", turn, turns)))
    side = n.math("ABSOLUTE", n.math("SUBTRACT", p, 0.5))          # 0.5 on the seam, 0 mid strap
    seam = n.step(0.37, 0.49, side)
    grain = n.noise(420, 4, offset=2.0)
    worn = n.step(0.42, 0.7, n.noise(55, 4, offset=5.0))
    col = n.mix(n.math("MULTIPLY", worn, 0.6), base, light)
    col = n.mix(n.step(0.5, 0.75, grain), col, dark)
    col = n.mix(n.math("MULTIPLY", seam, 0.85), col, dark)
    rough = n.math("ADD", 0.62, n.math("MULTIPLY", grain, 0.25))
    h = n.math("SUBTRACT", n.math("MULTIPLY", grain, 0.22), seam)
    met = 0.0
    if cord:
        wire = n.step(0.425, 0.44, side)
        twist = n.math("ABSOLUTE", n.math("SINE", n.math("ADD", n.math("MULTIPLY", turn, 2 * math.pi * 17), n.math("MULTIPLY", n.z, 900))))
        col = n.mix(wire, col, n.mix(twist, tuple(c * 0.3 for c in cord[0]), cord[0]))
        rough = n.math("SUBTRACT", rough, n.math("MULTIPLY", wire, 0.4))
        met = n.math("MULTIPLY", wire, cord[1])
        h = n.math("ADD", h, n.math("MULTIPLY", wire, n.math("MULTIPLY_ADD", twist, 0.7, 1.2)))
    col = n.mix(1.0, col, n.mix(n.step(0.1, 0.9, n.ao(0.012)), (0.3, 0.26, 0.24), (1, 1, 1)), "MULTIPLY")
    return n.done(col, rough, met, h, 0.0011)


# --- geometry ---

class Sword:
    def __init__(self, name, surfaces):
        self.name, self.surfaces, self.slots = name, surfaces, list(surfaces)
        self.parts, self.glows, self.blade_top = [], [], 1.0
        self.root = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(self.root)

    def _object(self, name, geo, mats, angle):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in geo[0]], [], geo[1])
        for s in self.slots:
            me.materials.append(self.surfaces[s].mat)
        me.polygons.foreach_set("material_index", mats)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob["angle"] = angle
        self.parts.append(ob)
        return ob

    def add(self, geo, mat, matrix=None, bevel=0.0, angle=40.0):
        """A closed hilt piece. bevel (metres) cuts its hard edges; angle is where shading breaks."""
        verts = [matrix @ Vector(v) if matrix else Vector(v) for v in geo[0]]
        ob = self._object("Hilt", (verts, geo[1]), [self.slots.index(mat)] * len(geo[1]), angle)
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bevel:
            sharp = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > math.radians(32)]
            bmesh.ops.bevel(bm, geom=sharp, offset=bevel, segments=1, affect="EDGES", clamp_overlap=True, material=-1)
        bm.to_mesh(ob.data)
        bm.free()
        return self

    def glow(self, geo, matrix=None, bevel=0.0, gem=False):
        """A piece kept out of the bake in the "accent" material, which the game recolours by damage type.
        gem: "accent_gem" instead, a cut stone that still takes light on its facets."""
        self.add(geo, self.slots[0], matrix, bevel=bevel, angle=20.0 if gem else 40.0)
        ob = self.parts.pop()
        mat = bmw.material("accent")
        if gem:
            mat = bpy.data.materials.get("accent_gem") or mat.copy()
            mat.name = "accent_gem"
            next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Emission Strength"].default_value = 0.35
            ob.data.polygons.foreach_set("use_smooth", [False] * len(ob.data.polygons))
        ob.data.materials.clear()
        ob.data.materials.append(mat)
        ob.data.polygons.foreach_set("material_index", [0] * len(ob.data.polygons))
        ob.data.uv_layers.new(name="UVMap")
        ob.hide_render = True
        self.glows.append(ob)
        return self

    def both(self, geo, mat, matrix, **kw):
        """The piece and its half turn about the blade line."""
        self.add(geo, mat, matrix, **kw)
        return self.add(geo, mat, Matrix.Rotation(math.pi, 4, "Z") @ matrix, **kw)

    def blade(self, stations, plain_below, mats=("edge", "blade", "fuller"), strips=3):
        """stations: dicts z, w (half width), b (bevel's inner half width), t (half thickness), tb (at the bevel),
        f / fd (fuller or rib half width and depth), c (sideways offset). plain_below: no edge under this z.
        b2 / tb2 / f2 / m reshape the -X half for a single edge (m: where the fuller's middle runs); then give six
        mats, edge to spine. Every vertex keeps its distance from the edge in the attribute edge_d."""
        z0, z1 = stations[0]["z"], stations[-1]["z"]
        single = len(mats) == 6
        cuts = [z0 + (z1 - z0) * k / strips for k in range(strips + 1)]
        rows = []
        for s in stations:
            rows.append(s)
        for cut in cuts[1:-1]:                                      # the strips need a ring on each cut
            i = next(k for k, s in enumerate(rows) if s["z"] >= cut)
            if rows[i]["z"] - cut < 1e-5:
                continue
            a, b = rows[i - 1], rows[i]
            f = (cut - a["z"]) / (b["z"] - a["z"])
            rows.insert(i, {k: a[k] + (b[k] - a[k]) * f for k in a})
        self.scale = 0.985 / ((z1 - z0) / strips)                   # atlas units per metre
        verts, arcs, from_edge = [], [], []
        for s in rows:
            c, w, b, t, tb, f, fd = (s[k] for k in ("c", "w", "b", "t", "tb", "f", "fd"))
            half = [(w, 0), (b, -tb), (f, -t), (s["m"], -(t - fd)), (-s["f2"], -t), (-s["b2"], -s["tb2"]), (-w, 0)]
            ring = half + [(x, -y) for x, y in half[5:0:-1]]
            verts += [(c + x, y, s["z"]) for x, y in ring]
            from_edge += [w - x if single else w - abs(x) for x, y in ring]
            arc = [0.0]
            for p, q in zip(half, half[1:]):
                arc.append(arc[-1] + math.dist(p, q))
            arcs.append([a - arc[3] for a in arc])
        self.strip = 2 * max(max(a[6], -a[0]) for a in arcs) * self.scale + PAD * 2
        self.blade_top = 1.0 - strips * self.strip
        faces, mat_ids, uvs = [], [], []
        def uv(r, k, seg, back):
            return ((rows[r]["z"] - cuts[seg]) * self.scale + 0.0075 + (2.0 if back else 0.0), 1.0 - self.strip * (seg + 0.5) + arcs[r][k] * self.scale)
        for r in range(len(rows) - 1):
            mid = (rows[r]["z"] + rows[r + 1]["z"]) / 2
            seg = min(strips - 1, int((mid - z0) / (z1 - z0) * strips))
            for i in range(12):
                j = (i + 1) % 12
                back = i >= 6
                # Ring index -> front index. The back (6..11, 0) runs from -X to +X in its own mirrored copy.
                ki, kj = (i, i + 1) if not back else (12 - i, 11 - i) if single else (i - 6, i - 5)
                faces.append((r * 12 + i, r * 12 + j, (r + 1) * 12 + j, (r + 1) * 12 + i))
                uvs.append([uv(r, ki, seg, back), uv(r, kj, seg, back), uv(r + 1, kj, seg, back), uv(r + 1, ki, seg, back)])
                m = mats[1] if mid < plain_below else mats[min(ki, kj)] if single else mats[(0, 1, 2, 2, 1, 0)[ki]]
                mat_ids.append(self.slots.index(m))
        for ring in (range(12), range((len(rows) - 1) * 12, len(rows) * 12)):
            faces.append(tuple(ring))
            uvs.append([(2.5, 0.5)] * 12)
            mat_ids.append(self.slots.index(mats[1]))
        ob = self._object("Blade", (verts, faces), mat_ids, 180.0)
        ob.data.attributes.new("edge_d", "FLOAT", "POINT").data.foreach_set("value", from_edge)
        layer = ob.data.uv_layers.new(name="UVMap")
        for poly in ob.data.polygons:
            for li, p in zip(poly.loop_indices, uvs[poly.index]):
                layer.data[li].uv = p
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        # Shading breaks along the blade's lines (edge, bevel, fuller), never across them.
        for e in bm.edges:
            a, b = e.verts[0].index, e.verts[1].index
            e.smooth = not (a % 12 == b % 12 and a % 6 != 3) and len(e.link_faces) == 2 and all(len(f.verts) == 4 for f in e.link_faces)
        bm.to_mesh(ob.data)
        bm.free()
        return self

    def join(self):
        for ob in self.parts:
            ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
            if ob["angle"] < 180.0:
                ob.data.set_sharp_from_angle(angle=math.radians(ob["angle"]))
        blade = [o for o in self.parts if o.name.startswith("Blade")]
        hilt = [o for o in self.parts if o not in blade]
        hilt = _join(hilt, "Hilt")
        _unwrap(hilt, self.blade_top)
        ob = _join([hilt] + blade, self.name + "_Mesh")
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(ob.data)
        bm.free()
        ob.parent = self.root
        self.mesh = ob
        return self


def _join(obs, name):
    bpy.context.view_layer.update()                                 # new objects can't be joined before this
    for o in bpy.context.view_layer.objects:
        o.select_set(o in obs)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    obs[0].name = name
    return obs[0]


def _unwrap(ob, height):
    """Smart projection, islands shelf-packed into the strip of atlas under the blade."""
    _join([ob], ob.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, correct_aspect=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    lay = bm.loops.layers.uv.verify()
    seen, islands = set(), []
    for f in bm.faces:
        if f in seen:
            continue
        seen.add(f)
        stack, isl = [f], []
        while stack:
            g = stack.pop()
            isl.append(g)
            for l in g.loops:
                o = l.link_loop_radial_next
                if o.face not in seen and (l[lay].uv - o.link_loop_next[lay].uv).length < 1e-5 and (l.link_loop_next[lay].uv - o[lay].uv).length < 1e-5:
                    seen.add(o.face)
                    stack.append(o.face)
        loops = [l for g in isl for l in g.loops]
        pts = np.array([l[lay].uv[:] for l in loops])
        best = min((np.ptp(pts @ np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]]), axis=0).tolist() + [a] for a in np.linspace(0, math.pi, 36, False)), key=lambda e: e[0] * e[1])
        a = best[2] + (math.pi / 2 if best[1] > best[0] else 0.0)
        pts = pts @ np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]])
        pts -= pts.min(axis=0)
        islands.append((loops, pts, *pts.max(axis=0)))
    islands.sort(key=lambda e: -e[3])

    def place(s):
        """Shelves with gap filling: every island goes on the first shelf it fits."""
        shelves, spots, top = [], [], 0.0
        for _, _, w, h in islands:
            w, h = w * s + PAD, h * s + PAD
            if w > 1.0:
                return None
            shelf = next((q for q in shelves if q[1] + w <= 1.0), None)
            if shelf is None:
                shelf = [top, 0.0]
                shelves.append(shelf)
                top += h
                if top > height:
                    return None
            spots.append((shelf[1], shelf[0]))
            shelf[1] += w
        return spots
    lo, hi = 0.0, 50.0
    for _ in range(40):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if place(mid) else (lo, mid)
    for (loops, pts, _, _), (x, y) in zip(islands, place(lo)):
        for l, p in zip(loops, pts):
            l[lay].uv = (p[0] * lo + x + PAD / 2, p[1] * lo + y + PAD / 2)
    area3 = sum(f.calc_area() for f in bm.faces)
    area2 = sum(abs(sum(a[lay].uv.cross(b[lay].uv) for a, b in zip(f.loops, list(f.loops)[1:] + [f.loops[0]]))) / 2 for f in bm.faces)
    print("hilt texels/m: %d" % (math.sqrt(area2 / area3) * SIZE))
    bm.to_mesh(ob.data)
    bm.free()


def oval(rx, ry, z, n=12, power=1.0, c=0.0):
    pts = []
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        x, y = math.cos(a), math.sin(a)
        pts.append((c + rx * math.copysign(abs(x) ** power, x), ry * math.copysign(abs(y) ** power, y), z))
    return pts


def tower(rows, n=12, power=1.0):
    """Stack of ovals: [(z, rx, ry), ...]."""
    return loft([oval(rx, ry, z, n, power) for z, rx, ry in rows], True)


def sweep(path, hw, hd, chamfer=0.4):
    """A flat bar along an (x, z) path: hw half width in the blade's plane, hd half depth, chamfered corners."""
    pts = [Vector((x, 0, z)) for x, z in path]
    out = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        n = Vector((-t.z, 0, t.x))
        w, d = hw[i], hd[i]
        c = chamfer * min(w, d)
        out.append([p + n * a + Vector((0, b, 0)) for a, b in ((w, -d + c), (w, d - c), (w - c, d), (-w + c, d), (-w, d - c), (-w, -d + c), (-w + c, -d), (w - c, -d))])
    return loft(out, True)


def curve(points, n):
    """Catmull-Rom through (x, z) points."""
    p = [Vector(q) for q in points]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    out = []
    for i in range(n + 1):
        t = i / n * (len(p) - 3)
        k = min(int(t), len(p) - 4)
        t -= k
        a, b, c, d = p[k:k + 4]
        out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out


def lerps(a, b, n, power=1.0):
    return [a + (b - a) * (i / n) ** power for i in range(n + 1)]


def torus(centre, ring, thick, n=14, m=8):
    """A closed ring in the blade's plane."""
    verts, faces = [], []
    for i in range(n):
        out = Vector((math.cos(2 * math.pi * i / n), 0, math.sin(2 * math.pi * i / n)))
        for k in range(m):
            b = 2 * math.pi * k / m
            verts.append(centre + out * (ring + thick * math.cos(b)) + Vector((0, thick * math.sin(b), 0)))
            faces.append((i * m + k, i * m + (k + 1) % m, (i + 1) % n * m + (k + 1) % m, (i + 1) % n * m + k))
    return verts, faces, []


def flip(path):
    return [(-x, z) for x, z in path]


def station(z, w, t, b=None, tb=None, f=0.004, fd=0.0, c=0.0, b2=None, tb2=None, f2=None, m=0.0):
    b, tb = w * 0.7 if b is None else b, t if tb is None else tb
    return dict(z=z, w=w, b=b, t=t, tb=tb, f=f, fd=fd, c=c, m=m,
                b2=b if b2 is None else b2, tb2=tb if tb2 is None else tb2, f2=f if f2 is None else f2)


def bolt(r, h, seg=6):
    return lathe([(-0.002, r), (h * 0.7, r), (h, r * 0.78)], seg, False)


def rivet(r, seg=8):
    return lathe([(-0.001, r), (r * 0.3, r * 0.92), (r * 0.6, r * 0.55), (r * 0.7, 0.0)], seg)


FRONT = Matrix.Rotation(math.pi / 2, 4, "X")                        # +Z of a piece -> out of the blade's face (-Y)


def on_face(x, depth, z):
    return Matrix.Translation((x, -depth, z)) @ FRONT


# --- the three swords ---

STEEL = dict(base=(0.36, 0.37, 0.39), stain=(0.17, 0.16, 0.16), bright=(0.86, 0.87, 0.88), rough=0.33, metallic=0.58, stain_k=0.4)
EDGE = dict(base=(0.74, 0.75, 0.77), stain=(0.42, 0.41, 0.41), bright=(0.95, 0.95, 0.95), rough=0.2, metallic=0.62, stain_k=0.3, brush=0.6, pits=0.3)
IRON = dict(base=(0.11, 0.11, 0.12), stain=(0.04, 0.036, 0.034), bright=(0.5, 0.49, 0.47), rough=0.42, metallic=0.45, brush=0.5, wear=0.6)
BRASS = dict(base=(0.5, 0.31, 0.1), stain=(0.16, 0.09, 0.035), bright=(0.92, 0.7, 0.34), rough=0.34, metallic=0.58, brush=0.4)


def zweihander():
    """Cleave: the biggest of the three. A broad, square-shouldered cutting blade, wide scrolled quillons with side
    rings, a bare ricasso under forward-swept parrying hooks, and a grip long enough to swing from the end."""
    s = Sword("Zweihander", {
        "blade": metal("blade", **STEEL), "edge": metal("edge", **EDGE),
        "fuller": metal("fuller", **{**STEEL, "base": (0.17, 0.175, 0.19), "stain": (0.09, 0.083, 0.08), "rough": 0.42}),
        "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS),
        "leather": wrapped("leather", (0.075, 0.028, 0.014), (0.02, 0.009, 0.006), (0.15, 0.06, 0.03), 0.021),
    })
    ric = [station(z, 0.023, 0.0068, 0.0205, f=0.0085, fd=fd) for z, fd in ((0.07, 0.0), (0.12, 0.0), (0.135, 0.0024), (0.3, 0.0024))]
    body = [station(0.325, 0.036, 0.0066, 0.0245, f=0.0085, fd=0.0024)]
    for f in (0.15, 0.3, 0.45, 0.56):
        body.append(station(0.325 + 0.93 * f, 0.036 - 0.0055 * f, 0.0066 - 0.002 * f, 0.0245 - 0.004 * f, f=0.0085, fd=0.0024 - 0.0006 * f))
    body.append(station(0.9, 0.0327, 0.0052, 0.0218, f=0.0062, fd=0.0))
    for z, w in ((1.05, 0.0318), (1.17, 0.0306), (1.215, 0.0275), (1.245, 0.0215), (1.265, 0.013), (1.276, 0.0012)):
        body.append(station(z, w, 0.0046 if z < 1.2 else 0.0046 * (0.3 + 0.7 * w / 0.0306), w * 0.66, f=w * 0.19))
    s.blade(ric + body, 0.31)
    # Parrying hooks, swept toward the point.
    hook = [(0.016, 0.262), (0.034, 0.266), (0.058, 0.283), (0.079, 0.314), (0.086, 0.342), (0.071, 0.325), (0.053, 0.312), (0.037, 0.312), (0.016, 0.324)]
    for side in (1, -1):
        s.add(prism([(x * side, z) for x, z in hook], 0.011), "blade", bevel=0.0022)
    # Block, quillons that dip and curl under at the ends, and a ring standing off each face.
    s.add(tower([(0.05, 0.024, 0.019), (0.055, 0.03, 0.022), (0.083, 0.03, 0.022), (0.089, 0.025, 0.018)], 8, 0.55), "iron", bevel=0.0014)
    arm = curve([(0.02, 0.069), (0.07, 0.071), (0.125, 0.078), (0.172, 0.079), (0.196, 0.063), (0.189, 0.043), (0.173, 0.045), (0.174, 0.057)], 18)
    for path in (arm, flip(arm)):
        s.add(sweep(path, [0.0105 - 0.004 * (i / 18) for i in range(19)], [0.0095 - 0.002 * (i / 18) for i in range(19)]), "iron", angle=42)
        side = 1 if path is arm else -1
        s.add(sweep([(side * 0.1, 0.0748), (side * 0.108, 0.0758)], [0.0122] * 2, [0.0115] * 2), "brass", bevel=0.001)
    ring = []
    for i in range(13):
        a = math.pi * i / 12
        out, r = Vector((math.cos(a), -math.sin(a), 0)), 0.0064 - 0.0012 * math.sin(a)
        c = Vector((0.058 * out.x, 0.05 * out.y - 0.008, 0.071 + 0.012 * math.sin(a)))
        ring.append([c + (out * math.cos(b) + Vector((0, 0, 1.25 * math.sin(b)))) * r for b in (2 * math.pi * k / 10 for k in range(10))])
    s.both(loft(ring, True), "iron", Matrix(), angle=50)
    for x in (-0.017, 0.017):
        s.both(bolt(0.0058, 0.0045), "brass", on_face(x, 0.0215, 0.069), bevel=0.0006)
    # Riveted langet over the ricasso.
    langet = [(-0.0125, 0.085), (0.0125, 0.085), (0.0125, 0.15), (0.0, 0.172), (-0.0125, 0.15)]
    s.both(prism(langet, 0.003), "iron", at(y=-0.0082), bevel=0.0009)
    for z in (0.107, 0.143):
        s.both(rivet(0.0042), "brass", on_face(0, 0.0096, z))
    # Grip in two swells with a turned collar between the hands.
    s.add(tower([(-0.304, 0.0148, 0.0138), (-0.26, 0.0165, 0.0152), (-0.2, 0.0178, 0.0162), (-0.128, 0.0158, 0.0146)]), "leather")
    s.add(tower([(-0.112, 0.016, 0.0148), (-0.06, 0.0178, 0.0162), (0.0, 0.018, 0.0165), (0.05, 0.0168, 0.0155)]), "leather")
    s.add(tower([(-0.131, 0.0168, 0.0158), (-0.126, 0.0198, 0.0184), (-0.1225, 0.0178, 0.0166), (-0.1175, 0.0178, 0.0166), (-0.114, 0.0198, 0.0184), (-0.109, 0.0168, 0.0158)], 14), "brass", angle=50)
    s.add(tower([(0.043, 0.0185, 0.0172), (0.053, 0.0205, 0.019)], 14), "brass", bevel=0.001)
    s.add(tower([(-0.31, 0.0175, 0.0165), (-0.299, 0.0165, 0.0155)], 14), "brass", bevel=0.001)
    # Pear pommel in eight flats, peened over a hex nut.
    s.add(lathe([(-0.375, 0.0135), (-0.368, 0.022), (-0.352, 0.0285), (-0.335, 0.0255), (-0.318, 0.0175), (-0.308, 0.0165)], 8, False), "iron", bevel=0.0016)
    s.add(lathe([(-0.387, 0.0062), (-0.384, 0.0095), (-0.373, 0.0095)], 6, False), "brass", bevel=0.0008)
    return s, {"offhand_grip": (0, 0, -0.2)}


def claymore():
    """Guard: the point sits at 1.02 m, where GuardedArms.scn has its blade_tip bone. Arms sloped toward the point to catch a blade, ending in open quatrefoils; long langets; wheel pommel."""
    s = Sword("Claymore", {
        "blade": metal("blade", **STEEL), "edge": metal("edge", **EDGE),
        "fuller": metal("fuller", **{**STEEL, "base": (0.17, 0.175, 0.19), "stain": (0.09, 0.083, 0.08), "rough": 0.42}),
        "iron": metal("iron", **{**IRON, "base": (0.2, 0.195, 0.19), "stain": (0.075, 0.062, 0.052), "bright": (0.62, 0.6, 0.57), "rough": 0.4}),
        "brass": metal("brass", **{**BRASS, "base": (0.48, 0.22, 0.1), "stain": (0.15, 0.065, 0.035), "bright": (0.92, 0.54, 0.34)}),
        "leather": wrapped("leather", (0.042, 0.022, 0.012), (0.012, 0.007, 0.005), (0.095, 0.053, 0.03), 0.0185, 1.0, ((0.8, 0.42, 0.22), 0.85)),
    })
    body = [station(0.07, 0.0305, 0.0066, 0.0215, 0.0052, 0.0075, 0.0025)]
    for z in (0.18, 0.3, 0.4):
        k = (z - 0.07) / 1.0
        body.append(station(z, 0.0305 - 0.0085 * k, 0.0066 - 0.0024 * k, (0.0305 - 0.0085 * k) * 0.7, 0.0052 - 0.0018 * k, 0.0075 - 0.003 * k, 0.0025))
    body.append(station(0.46, 0.0272, 0.0057, 0.019, 0.0044, 0.0014, 0.0))
    for z in (0.62, 0.78, 0.9):
        k = (z - 0.07) / 1.0
        w = 0.0305 - 0.0085 * k
        body.append(station(z, w, 0.0066 - 0.0024 * k, w * 0.7, 0.0052 - 0.0018 * k, 0.0014))
    for z, w in ((0.94, 0.0208), (0.975, 0.0162), (1.002, 0.0096), (1.02, 0.001)):
        body.append(station(z, w, 0.0044 * (0.25 + 0.75 * w / 0.0215), w * 0.68, 0.0034 * (0.25 + 0.75 * w / 0.0215), min(0.0014, w * 0.15)))
    s.blade(body, 0.0)
    s.add(tower([(0.05, 0.023, 0.0175), (0.056, 0.029, 0.0205), (0.079, 0.029, 0.0205), (0.088, 0.022, 0.0155)], 8, 0.55), "iron", bevel=0.0014)
    arm = curve([(0.018, 0.068), (0.055, 0.08), (0.1, 0.104), (0.137, 0.127)], 8)
    for sgn in (1, -1):
        path = arm if sgn > 0 else flip(arm)
        s.add(sweep(path, lerps(0.0115, 0.0062, 8), lerps(0.0098, 0.0062, 8), 0.45), "iron", angle=42)
        # Collar, then four open rings round a boss.
        d = Vector((sgn * 0.85, 0, 0.527))
        base = Vector((sgn * 0.137, 0, 0.127))
        s.add(lathe([(-0.004, 0.0085), (-0.002, 0.0105), (0.002, 0.0105), (0.004, 0.0085)], 12), "brass", Matrix.Translation(base) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(), angle=50)
        centre = base + d * 0.023
        for q in range(4):
            u = Matrix.Rotation(math.pi / 2 * q, 3, "Y") @ d
            c = centre + u * 0.0122
            s.add(torus(c, 0.0088, 0.0036), "iron", angle=60)
        s.add(lathe([(-0.0055, 0.003), (-0.0042, 0.0052), (0.0042, 0.0052), (0.0055, 0.003)], 8), "brass", Matrix.Translation(centre) @ FRONT, angle=50)
    # Langets: long tongues down the blade.
    tongue = [(-0.0145, 0.08), (0.0145, 0.08), (0.0135, 0.125), (0.0085, 0.16), (0.0, 0.187), (-0.0085, 0.16), (-0.0135, 0.125)]
    s.both(prism(tongue, 0.0036), "iron", at(y=-0.0082), bevel=0.0011)
    for z, r in ((0.107, 0.0045), (0.146, 0.0036)):
        s.both(rivet(r), "brass", on_face(0, 0.01, z))
    s.both(lathe([(-0.002, 0.0115), (0.0018, 0.0115), (0.003, 0.0095), (0.0022, 0.0085), (0.0022, 0.0)], 16), "brass", on_face(0, 0.0195, 0.068), angle=30)
    s.add(tower([(-0.176, 0.0142, 0.0132), (-0.14, 0.0165, 0.0152), (-0.09, 0.0172, 0.016), (-0.04, 0.0178, 0.0164), (0.01, 0.0178, 0.0164), (0.05, 0.0165, 0.0152)]), "leather")
    s.add(tower([(0.042, 0.018, 0.0168), (0.047, 0.0198, 0.0184), (0.053, 0.0198, 0.0184)], 14), "brass", angle=50)
    s.add(tower([(-0.186, 0.0165, 0.0155), (-0.181, 0.0178, 0.0168), (-0.171, 0.0155, 0.0145)], 14), "iron", angle=50)
    # Wheel pommel with a raised copper boss on each face.
    s.add(lathe([(-0.0135, 0.0175), (-0.0115, 0.023), (-0.0065, 0.0285), (0.0065, 0.0285), (0.0115, 0.023), (0.0135, 0.0175)], 24), "iron", at(z=-0.21, rx=90), angle=28)
    s.both(lathe([(-0.001, 0.0128), (0.002, 0.0128), (0.0032, 0.0112), (0.002, 0.0098), (0.0034, 0.0), ], 16), "brass", on_face(0, 0.0135, -0.21), angle=28)
    s.add(lathe([(-0.249, 0.0058), (-0.2465, 0.0085), (-0.234, 0.0085)], 6, False), "brass", bevel=0.0008)
    return s, {"offhand_grip": (0, 0, -0.12)}


def flamberge():
    """Halfsword: a waved, blued blade with a thrusting point. The long ricasso is bound in leather between two collars
    and roofed by crescent lugs: that is where the leading hand goes (marker halfsword_grip)."""
    s = Sword("Flamberge", {
        "blade": metal("blade", (0.1, 0.122, 0.175), (0.05, 0.052, 0.066), (0.66, 0.68, 0.72), 0.3, 0.55, brush=0.7),
        "edge": metal("edge", **EDGE),
        "fuller": metal("fuller", (0.2, 0.22, 0.27), (0.08, 0.085, 0.1), (0.8, 0.81, 0.84), 0.3, 0.55, wear=1.0),
        "iron": metal("iron", **IRON), "brass": metal("brass", **BRASS),
        "leather": wrapped("leather", (0.028, 0.02, 0.019), (0.008, 0.006, 0.006), (0.085, 0.056, 0.044), 0.017, 1.0, ((0.78, 0.55, 0.24), 0.85)),
        "bind": wrapped("bind", (0.105, 0.014, 0.011), (0.026, 0.006, 0.006), (0.18, 0.036, 0.026), 0.019, -1.0),
    })
    rows = [station(z, 0.0175, 0.0062, 0.0155, f=0.004) for z in (0.07, 0.2, 0.36)]
    z0, z1, waves, n = 0.385, 1.13, 7.5, 90
    for i in range(n + 1):
        f = i / n
        z = z0 + (z1 - z0) * f
        env = min(1.0, f / 0.07) * (1.0 - 0.62 * f)
        w = 0.0262 - 0.0105 * f
        phase = 2 * math.pi * waves * (f ** 0.92)
        c = 0.0098 * env * math.sin(phase)
        t = 0.0068 - 0.0022 * f
        rows.append(station(z, w, t, w * 0.62, t * 0.72, 0.0024 - 0.0008 * f, 0.0, c))
    end = rows[-1]
    for z, k in ((1.15, 0.72), (1.172, 0.36), (1.19, 0.05)):
        rows.append(station(z, end["w"] * k, end["t"] * (0.25 + 0.75 * k), end["b"] * k, end["tb"] * (0.25 + 0.75 * k), end["f"] * k, 0.0, end["c"] * k))
    s.blade(rows, 0.37)
    # Bound ricasso between collars.
    s.add(tower([(0.112, 0.0196, 0.0088), (0.17, 0.0212, 0.0102), (0.25, 0.0212, 0.0102), (0.31, 0.0196, 0.0088)], 14, 0.75), "bind", angle=55)
    for z in (0.106, 0.31):
        s.add(tower([(z - 0.004, 0.0205, 0.0098), (z, 0.0225, 0.0118), (z + 0.007, 0.0225, 0.0118), (z + 0.011, 0.0205, 0.0098)], 14, 0.75), "brass", angle=55)
    lug = [(0.012, 0.324), (0.03, 0.324), (0.05, 0.331), (0.065, 0.348), (0.07, 0.374), (0.06, 0.361), (0.047, 0.352), (0.033, 0.352), (0.021, 0.362), (0.012, 0.376)]
    for side in (1, -1):
        s.add(prism([(x * side, z) for x, z in lug], 0.0105), "iron", bevel=0.002)
    s.add(tower([(0.05, 0.022, 0.0175), (0.056, 0.0275, 0.0205), (0.08, 0.0275, 0.0205), (0.092, 0.0205, 0.0125)], 8, 0.55), "iron", bevel=0.0014)
    # Quillons in one S: the strike side rises to the blade, the other drops to cover the hand. Fishtail ends.
    arm = curve([(0.018, 0.068), (0.06, 0.064), (0.103, 0.071), (0.135, 0.095), (0.148, 0.122)], 12)
    turned = [(-x, 0.136 - z) for x, z in arm]
    hw = [0.0108, 0.0102, 0.0095, 0.0088, 0.008, 0.0073, 0.0068, 0.0066, 0.0068, 0.0078, 0.0094, 0.0114, 0.0132]
    for path in (arm, turned):
        s.add(sweep(path, hw, lerps(0.0096, 0.0052, 12)), "iron", angle=42)
        e, d = Vector((path[-1][0], 0, path[-1][1])), Vector((path[-1][0] - path[-2][0], 0, path[-1][1] - path[-2][1])).normalized()
        s.add(lathe([(-0.0062, 0.004), (-0.0045, 0.0072), (0.0045, 0.0072), (0.0062, 0.004)], 12), "brass", Matrix.Translation(e - d * 0.003) @ FRONT, angle=50)
        i = 5
        a, b = path[i], path[i + 1]
        s.add(sweep([a, b], [hw[i] + 0.0022] * 2, [0.0098] * 2), "brass", bevel=0.001)
    s.both(prism([(0, 0.05), (0.0105, 0.068), (0, 0.086), (-0.0105, 0.068)], 0.004), "brass", at(y=-0.0205), bevel=0.0012)
    s.both(rivet(0.0045), "iron", on_face(0, 0.0222, 0.068))
    # Waisted grip, fluted scent-stopper pommel tapering to a striking nut.
    s.add(tower([(-0.198, 0.0148, 0.0138), (-0.15, 0.0172, 0.0158), (-0.105, 0.017, 0.0156), (-0.06, 0.0162, 0.0149), (-0.01, 0.0178, 0.0164), (0.05, 0.0165, 0.0152)]), "leather")
    s.add(tower([(0.043, 0.0182, 0.017), (0.053, 0.0202, 0.0188)], 14), "brass", bevel=0.001)
    s.add(tower([(-0.206, 0.0178, 0.0168), (-0.194, 0.0162, 0.0152)], 14), "brass", bevel=0.001)
    flutes = []
    for z, r, k in ((-0.284, 0.0125, 0.0), (-0.279, 0.0155, 0.1), (-0.262, 0.0215, 0.14), (-0.243, 0.0238, 0.14), (-0.224, 0.0195, 0.12), (-0.208, 0.0145, 0.0)):
        flutes.append([(r * (1 - k * (i % 2)) * math.cos(math.pi * i / 10), r * (1 - k * (i % 2)) * math.sin(math.pi * i / 10), z) for i in range(20)])
    s.add(loft(flutes, True), "iron", angle=24)
    s.add(lathe([(-0.301, 0.0045), (-0.297, 0.0088), (-0.282, 0.0105)], 6, False), "brass", bevel=0.0009)
    return s, {"offhand_grip": (0, 0, -0.12), "halfsword_grip": (0, 0, 0.21)}


SWORDS = {"zweihander": zweihander, "claymore": claymore, "flamberge": flamberge}


# --- bake, review, export ---

def bake(sword, samples):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "OPTIX"
        prefs.get_devices()
        for d in prefs.devices:
            d.use = d.type == "OPTIX"
        scene.cycles.device = "GPU"
    except TypeError:
        pass
    scene.cycles.use_denoising = False
    scene.render.bake.margin = 5
    _join([sword.mesh], sword.mesh.name)
    images = {}
    for kind, count in (("colour", samples), ("orm", samples), ("normal", samples)):
        img = bpy.data.images.new("%s_%s" % (sword.name.replace(" ", ""), kind), SIZE, SIZE, alpha=False)
        img.colorspace_settings.name = "sRGB" if kind == "colour" else "Non-Color"
        images[kind] = img
        for n in sword.surfaces.values():
            n.pass_(kind)
            tex = n.new("ShaderNodeTexImage", image=img)
            n.t.nodes.active = tex
        scene.cycles.samples = count
        started = time.time()
        bpy.ops.object.bake(type="NORMAL" if kind == "normal" else "EMIT")
        print("baked %s in %.1f s" % (kind, time.time() - started), flush=True)
        img.pack()
    mat = bpy.data.materials.new(sword.name.replace(" ", "") + "_steel")
    mat.use_nodes = True
    t = mat.node_tree
    bsdf = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    tex = {}
    for kind, img in images.items():
        tex[kind] = t.nodes.new("ShaderNodeTexImage")
        tex[kind].image = img
    sep, nor = t.nodes.new("ShaderNodeSeparateColor"), t.nodes.new("ShaderNodeNormalMap")
    t.links.new(tex["colour"].outputs[0], bsdf.inputs["Base Color"])
    t.links.new(tex["orm"].outputs[0], sep.inputs[0])
    t.links.new(sep.outputs[1], bsdf.inputs["Roughness"])
    t.links.new(sep.outputs[2], bsdf.inputs["Metallic"])
    t.links.new(tex["normal"].outputs[0], nor.inputs["Color"])
    t.links.new(nor.outputs[0], bsdf.inputs["Normal"])
    me = sword.mesh.data
    me.materials.clear()
    me.materials.append(mat)
    me.polygons.foreach_set("material_index", [0] * len(me.polygons))
    if "edge_d" in me.attributes:
        me.attributes.remove(me.attributes["edge_d"])
    if sword.glows:
        for ob in sword.glows:
            ob.hide_render = False
        _join([sword.mesh] + sword.glows, sword.mesh.name)
    # The blade's back was parked outside the atlas so it would not bake twice; it now reads the front's texels.
    for d in me.uv_layers.active.data:
        if d.uv.x > 1.5:
            d.uv.x -= 2.0
    return images


def review(sword, folder, views=()):
    scene = bpy.context.scene
    for img in bpy.data.images:
        if img.name.startswith(sword.name.replace(" ", "")):
            img.filepath_raw, img.file_format = os.path.join(folder, "atlas_%s.png" % img.name.lower()), "PNG"
            img.save()
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 40
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("Review")
    scene.world = world
    world.use_nodes = True
    t = world.node_tree
    bg = next(n for n in t.nodes if n.type == "BACKGROUND")
    ramp, tc, sep = t.nodes.new("ShaderNodeValToRGB"), t.nodes.new("ShaderNodeTexCoord"), t.nodes.new("ShaderNodeSeparateXYZ")
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = (0.05, 0.045, 0.04, 1), (0.42, 0.5, 0.62, 1)
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.42, 0.62
    m = t.nodes.new("ShaderNodeMapRange")
    m.inputs["From Min"].default_value = -1
    t.links.new(tc.outputs["Generated"], sep.inputs[0])
    t.links.new(sep.outputs[2], m.inputs[0])
    t.links.new(m.outputs[0], ramp.inputs[0])
    t.links.new(ramp.outputs[0], bg.inputs[0])
    for rot, e in (((52, 0, -35), 3.2), ((75, 0, 120), 1.0)):
        sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
        sun.data.energy, sun.data.angle = e, 0.12
        sun.rotation_euler = [math.radians(a) for a in rot]
        scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 60
    lo, hi = min(v.co.z for v in sword.mesh.data.vertices), max(v.co.z for v in sword.mesh.data.vertices)
    # A builder can bring its own views; z may then be a whole centre point.
    for tag, d, z, r, res in getattr(sword, "views", None) or (("full", (0.25, -1, 0.1), (lo + hi) / 2, (hi - lo) * 0.52, (520, 1500)), ("hilt", (0.5, -1, 0.35), 0.1, 0.24, (1100, 1100)),
                              ("back", (-0.7, 0.8, 0.45), 0.12, 0.24, (900, 900)), ("top", (0.12, -0.35, 1), 0.06, 0.17, (1100, 700)), ("tip", (0.45, -1, 0.2), hi - 0.17, 0.2, (700, 1100))):
        if views and tag not in views:
            continue
        d = Vector(d).normalized()
        cam.data.sensor_fit = "VERTICAL"
        cam.data.clip_start = 0.01
        cam.location = Vector(z if isinstance(z, tuple) else (0, 0, z)) + d * (r / math.tan(cam.data.angle_y / 2))
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        scene.render.resolution_x, scene.render.resolution_y = res
        scene.render.filepath = os.path.join(folder, "%s_%s.png" % (sword.name.lower().replace(" ", "_"), tag))
        bpy.ops.render.render(write_still=True)


def export(key, sword, markers, family):
    path = os.path.abspath(os.path.join(OUT, key + ".glb"))
    for o in bpy.context.view_layer.objects:
        o.select_set(o is sword.root or o.parent is sword.root)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=True, export_animations=False)
    # Several of these may run at once: re-read the manifest right before writing the one row.
    file = os.path.join(OUT, "weapons_manifest.json")
    raw = open(file, encoding="utf-8", newline="").read()
    data = json.loads(raw)
    row = {"file": "res://assets/models/weapons/%s.glb" % key, "family": family, "weapon_type": getattr(sword, "weapon_type", sword.name), "hide_hand": getattr(sword, "hide_hand", False)}
    for name, (x, y, z) in markers.items():
        row[name] = [round(float(v), 4) + 0.0 for v in (x, z, -y)]
    data[key] = row
    text = json.dumps(data, indent=2) + ("\n" if raw.endswith("\n") else "")
    with open(file, "w", encoding="utf-8", newline="\r\n" if "\r\n" in raw else "\n") as f:
        f.write(text)
    print("exported", path)


def main(swords=SWORDS, family=lambda key: "heavy"):
    args = sys.argv[sys.argv.index("--") + 1:]
    key = args[0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "cycles" not in bpy.context.preferences.addons:
        bpy.ops.preferences.addon_enable(module="cycles")
    sword, markers = swords[key]()
    sword.join()
    for name, spot in markers.items():
        marker(sword.root, name, spot)
    print(key, "tris:", len(sword.mesh.data.polygons))
    bake(sword, 12 if "--draft" in args else 48)
    if "--draft" not in args:
        export(key, sword, markers, family(key))
    if "--review" in args:
        review(sword, args[args.index("--review") + 1], args[args.index("--views") + 1].split(",") if "--views" in args else ())


if __name__ == "__main__":
    main()
