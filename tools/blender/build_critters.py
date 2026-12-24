"""Critters: small harmless animals for the open world.

    blender -b --factory-startup --python tools/blender/build_critters.py -- [names] [review=<folder>]

Each body is a handful of tapered limbs (chains of points with radii) fused by a voxel
remesh, smoothed and decimated, then painted per vertex. There is no skeleton: every
vertex carries the part it belongs to and how far it follows it (UV), and how far it
follows the knee (UV2.x), and shaders/critter.gdshader swings the parts round the pivots
written to assets/materials/critters/<name>.tres. Faces -Y, feet on z = 0, metres.
"""
import math
import os
import random
import sys
import bmesh
import bpy
from mathutils import Matrix, Vector, noise

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "models", "critters")
MATS = os.path.join(ROOT, "assets", "materials", "critters")
BODY, HEAD, FL, FR, HL, HR, TAIL, WL, WR = range(9)


def rgb(h):
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return Vector([x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c])


def ramp(a, b, x):
    x = max(0.0, min(1.0, (x - a) / (b - a)))
    return x * x * (3 - 2 * x)


class Critter:
    def __init__(self, name, voxel, tris, **extra):
        self.name, self.voxel, self.tris, self.extra = name, voxel, tris, extra
        self.chains, self.pivots, self.knees, self.rigid = [], {}, {}, []

    def chain(self, part, pts, wide=1.0):
        """pts: (x, y, z, radius) from the body outward. wide squashes or widens it in x."""
        self.chains.append((part, [(Vector(p[:3]), p[3]) for p in pts], wide))

    def leg(self, parts, pts, knee):
        """A leg and its mirror image. knee: index of the joint that bends."""
        for part, s in zip(parts, (1, -1)):
            self.chain(part, [(p[0] * s, p[1], p[2], p[3]) for p in pts])
            self.pivots[part] = Vector((pts[0][0] * s, pts[0][1], pts[0][2]))
            self.knees[part] = Vector((pts[knee][0] * s, pts[knee][1], pts[knee][2]))

    def solid(self, part, verts, faces, colour, weight=1.0, shine=0.0):
        """A rigid piece laid on after the body: ears, eyes, antlers, a beak."""
        self.rigid.append((part, [Vector(v) for v in verts], faces, rgb(colour), weight, shine))

    def both(self, part, verts, faces, colour, **kw):
        self.solid(part, verts, faces, colour, **kw)
        self.solid(part, [(-v[0], v[1], v[2]) for v in verts], [f[::-1] for f in faces], colour, **kw)

    def eye(self, at, r, colour="0b0908", part=HEAD):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
        vs = [tuple(v.co + Vector(at)) for v in bm.verts]
        self.both(part, vs, [[v.index for v in f.verts] for f in bm.faces], colour, shine=1.0)
        bm.free()

    def ear(self, base, tip, width, colour, inner, part=HEAD):
        """A cupped leaf, seen from both sides."""
        base, tip = Vector(base), Vector(tip)
        d = tip - base
        side = d.cross(Vector((0, 1, 0))).normalized() * width
        back = side.cross(d).normalized()
        back = back if back.y > 0 else -back
        mid = base + d * 0.45
        pts = [base - side * 0.45, base + side * 0.45, mid - side, mid + side, tip, mid + back * width * 0.75, base + back * width * 0.5]
        out = [(0, 6, 5, 2), (6, 1, 3, 5), (2, 5, 4), (5, 3, 4)]
        self.both(part, pts, self._facing(pts, out, back), colour)
        pts2 = [p - back * width * 0.12 for p in pts]
        self.both(part, pts2, self._facing(pts2, out, -back), inner)

    @staticmethod
    def _facing(pts, faces, way):
        res = []
        for f in faces:
            a, b, c = (Vector(pts[i]) for i in f[:3])
            res.append(f if (b - a).cross(c - a).dot(way) > 0 else f[::-1])
        return res

    def tube(self, part, pts, colour, sides=4):
        """An open-ended taper through (x, y, z, r): an antler branch, a thin leg. Mirrored."""
        vs, fs = [], []
        ps = [(Vector(p[:3]), p[3]) for p in pts]
        for i, (p, r) in enumerate(ps):
            t = (ps[min(i + 1, len(ps) - 1)][0] - ps[max(i - 1, 0)][0]).normalized()
            u = t.cross(Vector((0.3, 1, 0.2))).normalized()
            v = t.cross(u)
            vs += [tuple(p + (u * math.cos(2 * math.pi * k / sides) + v * math.sin(2 * math.pi * k / sides)) * r) for k in range(sides)]
        for i in range(len(ps) - 1):
            for k in range(sides):
                k2 = (k + 1) % sides
                fs.append((i * sides + k, i * sides + k2, (i + 1) * sides + k2, (i + 1) * sides + k))
        fs.append(tuple((len(ps) - 1) * sides + k for k in range(sides)))
        self.both(part, vs, fs, colour)

    # ---------------------------------------------------------------- building

    def _fused(self):
        bm = bmesh.new()
        for _part, pts, wide in self.chains:
            squash = Matrix.Diagonal((wide, 1, 1, 1))
            for p, r in pts:
                bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r, matrix=squash @ Matrix.Translation(p))
            for (a, ra), (b, rb) in zip(pts, pts[1:]):
                d = b - a
                m = Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
                bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=ra, radius2=rb, depth=d.length, matrix=squash @ m)
        me = bpy.data.meshes.new(self.name)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        rm = ob.modifiers.new("r", "REMESH")
        rm.mode, rm.voxel_size = "VOXEL", self.voxel
        sm = ob.modifiers.new("s", "SMOOTH")
        sm.factor, sm.iterations = 0.5, 3
        self._apply(ob)
        full = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        dc = ob.modifiers.new("d", "DECIMATE")
        dc.ratio = min(1.0, self.tris / full)      # its symmetry option folds faces over along the spine
        self._apply(ob)
        return ob

    @staticmethod
    def _apply(ob):
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        ob.modifiers.clear()
        ob.data = me

    def _follow(self, p):
        """(part, follow, knee) of a body vertex: the nearest limb, more the further out along it."""
        best = None
        for part, pts, _wide in self.chains:
            for i in range(len(pts) - 1):
                (a, ra), (b, rb) = pts[i], pts[i + 1]
                d = b - a
                t = max(0.0, min(1.0, (p - a).dot(d) / d.length_squared))
                dist = (p - a - d * t).length - (ra + (rb - ra) * t)
                if best is None or dist < best[0] - (0.0 if part else 1e-4):
                    best = (dist, part)
        part = best[1]
        if part == BODY:
            return BODY, 0.0, 0.0
        pts = next(c[1] for c in self.chains if c[0] == part)
        pivot = self.pivots.get(part, pts[0][0])
        if part in self.knees:
            knee = self.knees[part]
            soft = pts[0][1] * 1.2
            follow = ramp(pivot.z + soft * 0.3, pivot.z - soft, p.z) if self.extra.get("legs", "down") == "down" else ramp(0.0, soft, (p - pivot).length)
            bend = (knee - pivot).length * 0.16
            return part, follow, ramp(knee.z + bend, knee.z - bend, p.z)
        length = sum((b[0] - a[0]).length for a, b in zip(pts, pts[1:]))
        return part, ramp(0.0, length * 0.55, (p - pivot).length), 0.0

    def build(self, paint):
        ob = self._fused()
        me = ob.data
        rows = []                       # part, follow, knee, colour, shine per vertex
        for v in me.vertices:
            part, follow, knee = self._follow(v.co)
            c = paint(v.co, v.normal, part)
            n = noise.noise(v.co * (0.5 / self.voxel) * 0.35)
            rows.append((part, follow, knee, c * (1.0 + 0.16 * n) * (0.86 + 0.14 * v.normal.z), 0.0))
        verts = [v.co.copy() for v in me.vertices]
        faces = [tuple(p.vertices) for p in me.polygons]
        for part, vs, fs, c, weight, shine in self.rigid:
            base = len(verts)
            verts += vs
            faces += [tuple(base + i for i in f) for f in fs]
            follow = weight if isinstance(weight, list) else [weight] * len(vs)      # the wings give one a vertex
            rows += [(part, w, 0.0, c, shine) for w in follow]
        low = min(v.z for v in verts) if self.extra.get("ground", True) else 0.0
        out = bpy.data.meshes.new(self.name)
        out.from_pydata([v - Vector((0, 0, low)) for v in verts], [], faces)
        out.update()
        out.uv_layers.new(name="UVMap")
        out.uv_layers.new(name="Knee")
        out.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        # Fetched only now: adding a layer moves the ones before it.
        uv, uv2, col = out.uv_layers["UVMap"], out.uv_layers["Knee"], out.color_attributes["Col"]
        for loop in out.loops:
            part, follow, knee, c, shine = rows[loop.vertex_index]
            uv.data[loop.index].uv = (part, 1.0 - follow)      # the exporter flips v
            uv2.data[loop.index].uv = (knee, 1.0)
            col.data[loop.index].color = (max(c.x, 0), max(c.y, 0), max(c.z, 0), 1.0 - shine)
        for p in out.polygons:
            p.use_smooth = True
        out.color_attributes.active_color = col
        mat = bpy.data.materials.new("critter_" + self.name)
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.85
        out.materials.append(mat)
        ob.data = out
        self.low = low
        print("CRITTER", self.name, "tris", sum(len(p.vertices) - 2 for p in out.polygons), "size", [round(x, 2) for x in ob.dimensions])
        return ob

    def write_material(self):
        def g(p):
            return "%.4f, %.4f, %.4f" % (p.x, p.z - self.low, -p.y)
        pivots = []
        for part in range(9):
            pts = next((c[1] for c in self.chains if c[0] == part), None)
            pivots.append(self.pivots.get(part, pts[0][0] if pts else Vector()))
        knees = [self.knees.get(p, Vector()) for p in (FL, HL)]
        params = {"pivots": "PackedVector3Array(%s)" % ", ".join(g(p) for p in pivots),
                  "front_knee": "Vector3(%s)" % g(knees[0]), "hind_knee": "Vector3(%s)" % g(knees[1])}
        params.update(self.extra.get("shader", {}))
        os.makedirs(MATS, exist_ok=True)
        with open(os.path.join(MATS, self.name + ".tres"), "w", encoding="utf-8", newline="\n") as f:
            f.write('[gd_resource type="ShaderMaterial" load_steps=2 format=3]\n\n'
                    '[ext_resource type="Shader" path="res://shaders/critter.gdshader" id="1"]\n\n[resource]\nshader = ExtResource("1")\n')
            for k, v in params.items():
                f.write("shader_parameter/%s = %s\n" % (k, v))


def mix(a, b, k):
    return a.lerp(b, max(0.0, min(1.0, k)))


# ---------------------------------------------------------------- the animals

def deer(stag=False):
    c = Critter("stag" if stag else "deer", 0.011, 1150, shader={"swing": 0.55, "knee_bend": 1.0, "hop_height": 0.32, "bob": 0.02})
    k = 1.08 if stag else 1.0
    c.chain(BODY, [(0, 0.50, 0.90, 0.135), (0, 0.30, 0.88, 0.17), (0, 0.0, 0.84, 0.175), (0, -0.28, 0.87, 0.175 * k), (0, -0.40, 0.93, 0.12 * k)], 0.82)
    c.chain(HEAD, [(0, -0.36, 0.96, 0.12 * k), (0, -0.52, 1.16, 0.078 * k), (0, -0.60, 1.34, 0.062 * k), (0, -0.66, 1.40, 0.068), (0, -0.77, 1.35, 0.049), (0, -0.86, 1.315, 0.037)])
    c.pivots[HEAD] = Vector((0, -0.36, 0.95))
    c.leg((FL, FR), [(0.085, -0.31, 0.76, 0.075), (0.085, -0.30, 0.55, 0.042), (0.085, -0.31, 0.42, 0.029), (0.085, -0.30, 0.12, 0.021), (0.085, -0.33, 0.03, 0.028)], 2)
    c.leg((HL, HR), [(0.09, 0.42, 0.82, 0.12), (0.095, 0.38, 0.62, 0.07), (0.095, 0.52, 0.42, 0.033), (0.095, 0.48, 0.12, 0.023), (0.095, 0.45, 0.03, 0.029)], 2)
    c.chain(TAIL, [(0, 0.60, 0.95, 0.035), (0, 0.68, 0.86, 0.03), (0, 0.70, 0.80, 0.014)])
    coat, pale, dark, hoof = rgb("8d5b36"), rgb("d9c3a0"), rgb("5a3a25"), rgb("221a16")
    c.eye((0.052, -0.70, 1.405), 0.017)
    c.ear((0.045, -0.62, 1.44), (0.19, -0.58, 1.53), 0.042, "7c5233", "c9a98a")
    c.solid(HEAD, [(-0.024, -0.905, 1.325), (0.024, -0.905, 1.325), (0.018, -0.915, 1.297), (-0.018, -0.915, 1.297), (0, -0.89, 1.338)],
            [(0, 3, 2, 1), (0, 1, 4)], "15100e", shine=0.6)
    if stag:
        bone = "a78c68"
        c.tube(HEAD, [(0.035, -0.63, 1.45, 0.018), (0.10, -0.55, 1.60, 0.016), (0.20, -0.50, 1.74, 0.013), (0.25, -0.56, 1.90, 0.010), (0.21, -0.66, 2.02, 0.003)], bone)
        c.tube(HEAD, [(0.055, -0.60, 1.51, 0.012), (0.09, -0.74, 1.58, 0.009), (0.09, -0.80, 1.68, 0.003)], bone, 3)
        c.tube(HEAD, [(0.16, -0.52, 1.68, 0.011), (0.17, -0.66, 1.74, 0.008), (0.16, -0.71, 1.84, 0.003)], bone, 3)
        c.tube(HEAD, [(0.235, -0.53, 1.84, 0.010), (0.32, -0.50, 1.93, 0.007), (0.35, -0.55, 2.01, 0.003)], bone, 3)

    def paint(p, n, part):
        col = mix(coat, dark, ramp(0.2, 1.0, n.z) * 0.45)
        col = mix(col, pale, ramp(-0.15, -0.75, n.z) * (0.9 if part == BODY else 0.4))
        if part in (FL, FR, HL, HR):
            col = mix(col, dark, ramp(0.5, 0.15, p.z) * 0.6)
            col = mix(col, hoof, ramp(0.075, 0.05, p.z))
        if part == HEAD:
            if stag:
                col = mix(col, dark, 0.55 * ramp(1.34, 1.18, p.z))
            col = mix(col, pale, ramp(-0.80, -0.86, p.y) * 0.7 + 0.8 * ramp(1.36, 1.32, p.z) * ramp(-0.62, -0.70, p.y))
        if part in (TAIL, BODY):
            col = mix(col, pale, ramp(0.55, 0.62, p.y) * ramp(1.0, 0.92, p.z))
        return col
    return c, paint


def hare():
    c = Critter("hare", 0.0045, 700, shader={"swing": 0.8, "knee_bend": 0.7, "hop_height": 0.16, "hops": 1.0})
    c.chain(BODY, [(0, 0.13, 0.125, 0.082), (0, 0.04, 0.145, 0.085), (0, -0.07, 0.150, 0.066), (0, -0.12, 0.165, 0.050)], 0.86)
    c.chain(HEAD, [(0, -0.11, 0.18, 0.045), (0, -0.155, 0.225, 0.043), (0, -0.19, 0.225, 0.037), (0, -0.225, 0.212, 0.024)])
    c.leg((FL, FR), [(0.036, -0.10, 0.12, 0.028), (0.036, -0.105, 0.07, 0.016), (0.036, -0.11, 0.03, 0.013), (0.036, -0.135, 0.012, 0.013)], 1)
    c.leg((HL, HR), [(0.062, 0.12, 0.12, 0.058), (0.070, 0.07, 0.07, 0.038), (0.070, 0.15, 0.025, 0.018), (0.070, 0.05, 0.014, 0.016)], 1)
    c.chain(TAIL, [(0, 0.205, 0.145, 0.022), (0, 0.232, 0.165, 0.024)])
    coat, pale, dark = rgb("8a6c4c"), rgb("d8cbb4"), rgb("4a382a")
    c.eye((0.034, -0.185, 0.236), 0.0095)
    c.ear((0.016, -0.140, 0.262), (0.045, -0.085, 0.385), 0.022, "7a5e42", "c79f88")

    def paint(p, n, part):
        col = mix(coat, dark, ramp(0.1, 1.0, n.z) * 0.4)
        col = mix(col, pale, ramp(0.0, -0.7, n.z) * 0.9)
        if part == TAIL:
            col = pale
        if part == HEAD:
            col = mix(col, pale, ramp(-0.205, -0.235, p.y) * 0.6)
        return col
    return c, paint


def fox():
    c = Critter("fox", 0.0065, 950, shader={"swing": 0.6, "knee_bend": 0.8, "hop_height": 0.14, "bob": 0.012})
    c.chain(BODY, [(0, 0.23, 0.34, 0.075), (0, 0.08, 0.33, 0.082), (0, -0.10, 0.33, 0.088), (0, -0.19, 0.36, 0.070)], 0.85)
    c.chain(HEAD, [(0, -0.18, 0.38, 0.068), (0, -0.25, 0.44, 0.060), (0, -0.30, 0.465, 0.060), (0, -0.37, 0.445, 0.032), (0, -0.425, 0.435, 0.017)])
    c.leg((FL, FR), [(0.05, -0.15, 0.30, 0.042), (0.05, -0.15, 0.17, 0.021), (0.05, -0.15, 0.05, 0.016), (0.05, -0.175, 0.018, 0.019)], 1)
    c.leg((HL, HR), [(0.055, 0.20, 0.32, 0.060), (0.058, 0.18, 0.22, 0.034), (0.058, 0.245, 0.13, 0.018), (0.058, 0.225, 0.045, 0.015), (0.058, 0.20, 0.018, 0.019)], 2)
    c.chain(TAIL, [(0, 0.28, 0.35, 0.028), (0, 0.38, 0.32, 0.050), (0, 0.50, 0.27, 0.060), (0, 0.60, 0.24, 0.040), (0, 0.66, 0.235, 0.015)])
    coat, pale, dark = rgb("9c4d22"), rgb("ddd0bd"), rgb("241a17")
    c.eye((0.033, -0.345, 0.472), 0.0095)
    c.ear((0.034, -0.275, 0.510), (0.055, -0.268, 0.590), 0.030, "2a1d18", "d9b79c")
    c.solid(HEAD, [(-0.010, -0.440, 0.446), (0.010, -0.440, 0.446), (0, -0.446, 0.430), (0, -0.428, 0.454)], [(0, 2, 1), (0, 1, 3)], "0e0b0a", shine=0.7)

    def paint(p, n, part):
        col = mix(coat, dark, ramp(0.4, 1.0, n.z) * 0.22)
        if part == BODY:
            col = mix(col, pale, ramp(-0.1, -0.7, n.z) * 0.8)
        if part in (FL, FR, HL, HR):
            col = mix(col, dark, ramp(0.20, 0.12, p.z))
        if part == TAIL:
            col = mix(col, pale, ramp(0.55, 0.60, p.y))
        if part == HEAD:
            col = mix(col, pale, ramp(0.46, 0.435, p.z) * ramp(-0.16, -0.22, p.y))
        return col
    return c, paint


CROW, CROW_SHEEN = "17171d", "2a2c3d"


def crow_paint(p, n, part):
    return mix(rgb(CROW), rgb(CROW_SHEEN), ramp(0.1, 1.0, n.z))


def beak(c, y, z):
    c.solid(HEAD, [(-0.013, y, z), (0.013, y, z), (0, y, z + 0.014), (0, y, z - 0.013), (0, y - 0.062, z - 0.010)],
            [(0, 4, 2), (2, 4, 1), (1, 4, 3), (3, 4, 0)], "0c0c0e", shine=0.5)


def crow():
    c = Critter("crow", 0.0045, 420, shader={"swing": 0.7, "knee_bend": 0.0, "hop_height": 0.07, "bob": 0.004})
    c.chain(BODY, [(0, 0.10, 0.125, 0.036), (0, 0.03, 0.150, 0.058), (0, -0.05, 0.178, 0.055), (0, -0.085, 0.198, 0.042)])
    c.chain(HEAD, [(0, -0.085, 0.20, 0.040), (0, -0.115, 0.238, 0.034), (0, -0.140, 0.243, 0.026)])
    c.chain(TAIL, [(0, 0.12, 0.120, 0.028), (0, 0.20, 0.095, 0.022), (0, 0.25, 0.080, 0.018)], 1.5)
    for s in (1, -1):
        c.chain(BODY, [(0.045 * s, -0.045, 0.180, 0.026), (0.052 * s, 0.04, 0.155, 0.030), (0.036 * s, 0.14, 0.120, 0.020), (0.018 * s, 0.21, 0.100, 0.010)])
    c.eye((0.028, -0.138, 0.251), 0.0065, "3a3126")
    beak(c, -0.160, 0.240)
    for part, s in ((FL, 1), (FR, -1)):        # two feet, walking on the front pair's swing
        c.pivots[part] = Vector((0.024 * s, 0.01, 0.10))
        c.knees[part] = Vector((0.024 * s, 0.01, 0.05))
        for pts in ([(0.024, 0.015, 0.11, 0.006), (0.026, 0.005, 0.006, 0.004)], [(0.026, 0.028, 0.004, 0.003), (0.026, -0.035, 0.004, 0.003)]):
            c.tube(part, [(p[0], p[1], p[2], p[3]) for p in pts], "131214", 3)
            c.rigid.pop() if s > 0 else c.rigid.pop(-2)
    return c, crow_paint


def crow_flying():
    c = Critter("crow_flying", 0.005, 330, ground=False, shader={"swing": 0.0})
    c.chain(BODY, [(0, 0.12, 0.0, 0.034), (0, 0.03, 0.0, 0.052), (0, -0.07, 0.0, 0.048)])
    c.chain(HEAD, [(0, -0.07, 0.0, 0.042), (0, -0.135, 0.010, 0.033), (0, -0.165, 0.010, 0.025)])
    c.eye((0.027, -0.160, 0.018), 0.0065, "3a3126")
    beak(c, -0.185, 0.008)
    # Wings and tail are single sheets with fingered tips, drawn from both sides.
    wing = [(0.035, -0.075), (0.20, -0.105), (0.33, -0.070), (0.455, -0.030), (0.405, 0.020), (0.455, 0.045), (0.385, 0.065), (0.40, 0.115),
            (0.32, 0.100), (0.20, 0.130), (0.035, 0.095)]
    for part, s in ((WL, 1), (WR, -1)):
        c.pivots[part] = Vector((0.03 * s, 0, 0.012))
        for lift, up in ((0.014, True), (0.010, False)):
            # a row down the middle, so the wing can bend as it beats
            vs = [(x * s, y, lift + 0.03 * math.sin(min(x / 0.33, 1) * math.pi)) for x, y in wing]
            fs = [(0, 1, 9, 10), (1, 2, 8, 9), (2, 3, 4, 8), (4, 5, 6, 8), (6, 7, 8)]
            for f in fs:
                a, b, d = (Vector(vs[i]) for i in f[:3])
                good = ((b - a).cross(d - a).z > 0) == up
                xs = [abs(vs[i][0]) for i in f]
                c.rigid.append((part, [Vector(vs[i]) for i in f], [tuple(range(len(f)))[::1 if good else -1]], rgb(CROW_SHEEN if up else CROW), [ramp(0.0, 0.42, x) for x in xs], 0.0))
    fan = [(-0.022, 0.10), (0.022, 0.10), (0.065, 0.255), (0.025, 0.275), (-0.025, 0.275), (-0.065, 0.255)]
    for z, up in ((0.006, True), (0.002, False)):
        vs = [(x, y, z) for x, y in fan]
        c.solid(TAIL, vs, [tuple(range(6))[::1 if up else -1]], CROW_SHEEN if up else CROW)
    c.pivots[TAIL] = Vector((0, 0.10, 0.004))
    return c, crow_paint


def frog():
    c = Critter("frog", 0.0024, 560, shader={"swing": 1.0, "knee_bend": 0.9, "hop_height": 0.13, "hops": 1.0})
    c.chain(BODY, [(0, 0.045, 0.026, 0.020), (0, 0.015, 0.036, 0.030), (0, -0.020, 0.046, 0.028), (0, -0.045, 0.050, 0.020), (0, -0.060, 0.047, 0.012)], 1.2)
    c.chain(BODY, [(0.017, -0.032, 0.068, 0.0095), (0.0165, -0.03, 0.063, 0.0095)])
    c.chain(BODY, [(-0.017, -0.032, 0.068, 0.0095), (-0.0165, -0.03, 0.063, 0.0095)])
    c.leg((FL, FR), [(0.026, -0.020, 0.036, 0.010), (0.037, -0.018, 0.020, 0.007), (0.038, -0.032, 0.006, 0.006), (0.043, -0.044, 0.004, 0.006)], 1)
    c.leg((HL, HR), [(0.026, 0.038, 0.026, 0.014), (0.052, 0.002, 0.030, 0.012), (0.050, 0.046, 0.012, 0.0075), (0.060, 0.012, 0.005, 0.0065), (0.066, -0.008, 0.004, 0.006)], 1)
    c.eye((0.0215, -0.036, 0.070), 0.0062, "c79a2a", BODY)
    c.eye((0.0252, -0.0385, 0.0705), 0.0034, "080705", BODY)
    skin, pale, dark = rgb("5d7d2e"), rgb("d3cf9c"), rgb("2f4420")

    def paint(p, n, part):
        spots = noise.noise(p * 70)
        col = mix(skin, dark, ramp(0.05, 0.3, spots) * 0.8)
        return mix(col, pale, ramp(-0.1, -0.6, n.z))
    return c, paint


def lizard():
    c = Critter("lizard", 0.0028, 600, shader={"swing": 0.7, "knee_bend": 0.2, "sway": 0.022})
    c.chain(BODY, [(0, 0.085, 0.024, 0.014), (0, 0.03, 0.026, 0.020), (0, -0.03, 0.028, 0.020), (0, -0.065, 0.031, 0.015)], 1.15)
    c.chain(HEAD, [(0, -0.062, 0.032, 0.014), (0, -0.095, 0.037, 0.0165), (0, -0.120, 0.034, 0.011), (0, -0.134, 0.032, 0.007)], 1.1)
    c.chain(TAIL, [(0, 0.085, 0.024, 0.014), (0, 0.15, 0.017, 0.010), (0, 0.22, 0.010, 0.0065), (0, 0.30, 0.007, 0.0045)])
    c.leg((FL, FR), [(0.018, -0.045, 0.026, 0.008), (0.045, -0.040, 0.022, 0.006), (0.056, -0.060, 0.005, 0.006), (0.062, -0.072, 0.004, 0.0055)], 1)
    c.leg((HL, HR), [(0.018, 0.070, 0.024, 0.009), (0.046, 0.056, 0.024, 0.0072), (0.054, 0.084, 0.005, 0.006), (0.066, 0.070, 0.004, 0.0055)], 1)
    c.eye((0.0145, -0.105, 0.043), 0.0042)
    sand, pale, dark = rgb("a8824f"), rgb("e0cd9f"), rgb("5b3d22")

    def paint(p, n, part):
        bands = 0.5 + 0.5 * math.sin(p.y * 150 + 1.5 * noise.noise(p * 40))
        col = mix(sand, dark, ramp(0.55, 0.9, bands) * ramp(-0.1, 0.5, n.z) * 0.8)
        return mix(col, pale, ramp(0.0, -0.6, n.z))
    return c, paint


def crab():
    c = Critter("crab", 0.0035, 420, shader={"swing": 0.35, "knee_bend": 0.0, "sideways": 1.0, "bob": 0.003})
    c.chain(BODY, [(0, 0.022, 0.050, 0.024), (0, -0.018, 0.052, 0.026)], 2.3)
    shell, pale, dark = "a8432a", "d79a6e", "5e2418"
    # Legs in two sets a side that step in turn, on the shader's four leg parts.
    for part, s in ((FL, 1), (HL, 1), (FR, -1), (HR, -1)):
        c.pivots[part] = Vector((0.045 * s, 0, 0.048))
        c.knees[part] = Vector((0.09 * s, 0, 0.06))
        for y in ((-0.024, 0.014) if part in (FL, FR) else (-0.005, 0.033)):
            c.tube(part, [(0.045, y * 0.7, 0.046, 0.007), (0.088, y * 1.5, 0.068, 0.0065), (0.112, y * 2.1, 0.034, 0.005), (0.122, y * 2.4, 0.0, 0.0015)], "8f3823")
            c.rigid.pop() if s > 0 else c.rigid.pop(-2)
    c.tube(BODY, [(0.045, -0.032, 0.048, 0.008), (0.078, -0.062, 0.052, 0.009), (0.060, -0.088, 0.050, 0.017), (0.040, -0.104, 0.050, 0.013), (0.020, -0.112, 0.052, 0.002)], "b84e30", 6)
    c.tube(BODY, [(0.054, -0.094, 0.042, 0.007), (0.030, -0.112, 0.040, 0.006), (0.016, -0.110, 0.044, 0.0015)], pale)
    c.tube(BODY, [(0.016, -0.040, 0.066, 0.0035), (0.018, -0.046, 0.082, 0.003)], dark)
    c.eye((0.018, -0.046, 0.085), 0.0058, part=BODY)

    def paint(p, n, part):
        col = mix(rgb(shell), rgb(dark), ramp(0.1, 0.4, noise.noise(p * 55)) * 0.5)
        return mix(col, rgb(pale), ramp(0.0, -0.6, n.z))
    return c, paint


ALL = {"deer": deer, "stag": lambda: deer(True), "hare": hare, "fox": fox, "crow": crow, "crow_flying": crow_flying, "frog": frog, "lizard": lizard, "crab": crab}


def review(ob, path):
    sc = bpy.context.scene
    size = max(ob.dimensions)
    mid = sum((Vector(b) for b in ob.bound_box), Vector()) / 8
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", size * 1.25
    cam.data.clip_start = 0.001
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (0.7, 0.2, 0.6)
    sc.collection.objects.link(cam)
    sc.collection.objects.link(sun)
    sc.camera = cam
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.38, 0.42, 1)
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = 420
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE"
    for i, d in enumerate(((1, -0.15, 0.12), (0.75, -1, 0.35), (0.6, 1, 0.9))):
        d = Vector(d).normalized()
        cam.location = mid + d * size * 3
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = path + "_%d.png" % i
        bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    folder = next((a.split("=", 1)[1] for a in args if a.startswith("review=")), None)
    os.makedirs(OUT, exist_ok=True)
    for name in [a for a in args if a in ALL] or list(ALL):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        random.seed(name)
        c, paint = ALL[name]()
        ob = c.build(paint)
        if folder:
            review(ob, os.path.join(folder, name))
            continue
        ob.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_animations=False, export_normals=True, export_yup=True)
        c.write_material()


main()
