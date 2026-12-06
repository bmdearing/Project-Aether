"""Hero characters: named characters on the Quaternius Universal Base Characters (CC0, UAL rig).

The base bodies and heads are artist meshes (tools/blender/data/ubc/). Gear is cut from the body
itself: a region of body faces, pushed out along the normals and given thickness, keeps the body's
skin weights, so it deforms with the body. Region edges get a raised trim band.

Run in Blender through the MCP: set BUILD / EXPORT / REVIEW_DIR globals before exec.
Exports assets/models/characters/hero_<key>.glb.
"""
import math
import os
import random

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = r"S:\projects\Project Aether"
DATA = os.path.join(ROOT, "tools", "blender", "data", "ubc")
UAL_GLB = os.path.join(ROOT, "assets", "animations", "Universal Animation Library[Standard]", "Unreal-Godot",
                       "UAL1_Standard.glb")
SCENE = "HERO_Build"

BUILD = globals().get("BUILD", ["aurelia"])
EXPORT = globals().get("EXPORT", False)
REVIEW_DIR = globals().get("REVIEW_DIR")
REVIEW_TAG = globals().get("REVIEW_TAG", "")
CLIPS = ["Idle_Loop", "Walk_Loop", "Spell_Simple_Enter", "Spell_Simple_Idle_Loop", "Spell_Simple_Shoot", "Sword_Attack",
         "Hit_Chest", "Death01"]

# (sRGB colour, roughness, metallic, emission strength)
MATS = {
    "hero_plate_black": ((0.035, 0.035, 0.04), 0.32, 0.85, 0),
    "hero_gilt": ((0.83, 0.6, 0.22), 0.3, 1.0, 0),
    "hero_crimson_plate": ((0.42, 0.03, 0.04), 0.35, 0.7, 0),
    "hero_crimson_silk": ((0.48, 0.04, 0.06), 0.62, 0.0, 0),
    "hero_cloth_black": ((0.03, 0.03, 0.035), 0.8, 0.0, 0),
    "hero_leather": ((0.06, 0.045, 0.04), 0.6, 0.0, 0),
    "hero_gem_fire": ((1.0, 0.45, 0.08), 0.2, 0.0, 6.0),
    "eye_glow": ((0.45, 1.0, 0.45), 0.4, 0.0, 4.0),
}


def srgb(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def material(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    col, rough, metal, emit = MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (*srgb(col), 1)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if emit:
        p.inputs["Emission Color"].default_value = (*srgb(col), 1)
        p.inputs["Emission Strength"].default_value = emit
    return m


# --- scene and base -----------------------------------------------------------------------------

def fresh_scene():
    sc = bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)
    bpy.context.window.scene = sc
    for o in list(sc.collection.all_objects):
        bpy.data.objects.remove(o, do_unlink=True)
    return sc


def import_gltf(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def ual_clip(name):
    act = bpy.data.actions.get(name + "_Armature")
    if act is None:
        for o in import_gltf(UAL_GLB):
            bpy.data.objects.remove(o, do_unlink=True)
        act = bpy.data.actions[name + "_Armature"]
    return act


class Hero:
    """A base body on its own rig. Body space: metres, feet on z=0, facing -Y, left side +X."""

    def __init__(self, name, base="Superhero_Female"):
        self.name = name
        objs = import_gltf(os.path.join(DATA, base + "_FullBody.gltf"))
        self.rig = next(o for o in objs if o.type == "ARMATURE")
        self.rig.name = name
        meshes = [o for o in objs if o.type == "MESH"]
        self.body = max(meshes, key=lambda o: len(o.data.vertices))
        self.body.name = name + "_Body"
        self.parts = [o for o in meshes]
        for o in meshes:
            if o is not self.body:
                o.name = name + "_" + o.name.split(".")[0]
        bpy.context.view_layer.update()
        self.mw = self.rig.matrix_world.copy()
        self.groups = {g.index: g.name for g in self.body.vertex_groups}
        self._bvh = None

    # landmarks: bone heads in rest pose, world space
    def joint(self, bone, tail=False):
        b = self.rig.data.bones[bone]
        return self.mw @ (b.tail_local if tail else b.head_local)

    def weights(self, v):
        return {self.groups[g.group]: g.weight for g in v.groups if g.weight > 0.0}

    def bone_w(self, v, prefixes):
        return sum(w for n, w in self.weights(v).items() if n.startswith(prefixes))

    def bvh(self):
        if self._bvh is None:
            dg = bpy.context.evaluated_depsgraph_get()
            self._bvh = BVHTree.FromObject(self.body, dg)
        return self._bvh

    def surface_y(self, x, z, front=True):
        """y of the body surface at (x, z), seen from the front (-Y) or the back."""
        o = Vector((x, -1.0 if front else 1.0, z))
        hit = self.bvh().ray_cast(o, Vector((0, 1 if front else -1, 0)))
        return hit[0].y if hit[0] else None

    def add(self, obj):
        obj.parent = self.rig
        if not any(m.type == "ARMATURE" for m in obj.modifiers):
            m = obj.modifiers.new("Armature", "ARMATURE")
            m.object = self.rig
        self.parts.append(obj)
        return obj

    def attach(self, path, name):
        """Import a mesh skinned to the UAL skeleton (pack hair, etc.) and bind it to this rig."""
        objs = import_gltf(path)
        mesh = next(o for o in objs if o.type == "MESH" and o.vertex_groups)
        for o in objs:
            if o is not mesh:
                bpy.data.objects.remove(o, do_unlink=True)
        mw = mesh.matrix_world.copy()
        mesh.parent = self.rig
        mesh.matrix_world = mw
        for m in list(mesh.modifiers):
            mesh.modifiers.remove(m)
        mesh.name = self.name + "_" + name
        return self.add(mesh)

    def triangles(self):
        return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in self.parts)


def new_object(name, me):
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def assign(ob, mats):
    for m in mats:
        ob.data.materials.append(m)


# --- gear cut from the body ---------------------------------------------------------------------

def shell(hero, name, pick, offset, mat, trim=None, push=None, cuts=(), trim_width=0.014, trim_rise=0.005,
          simplify=0):
    """Body faces where pick(face_centre, mean_weights) is true, cut clean by planes, pushed out by
    offset (m) along their normals. push(co, n) -> extra Vector per vertex (bulk, flare).
    cuts: (point, normal) planes; the side the normal points to is removed.
    trim: material for a raised band laid along every open edge.
    Single-sided surfaces (glTF doubleSided): no solidify, it spikes on thin parts.
    Weights come with the faces. Returns the object."""
    src = hero.body
    me = src.data.copy()
    me.name = name
    ob = new_object(name, me)
    ob.matrix_world = src.matrix_world
    for g in src.vertex_groups:
        ob.vertex_groups.new(name=g.name)
    bm = bmesh.new()
    bm.from_mesh(me)
    dl = bm.verts.layers.deform.active
    names = {g.index: g.name for g in src.vertex_groups}

    def face_w(f):
        acc = {}
        for v in f.verts:
            for gi, w in v[dl].items():
                acc[names[gi]] = acc.get(names[gi], 0.0) + w / len(f.verts)
        return acc

    kill = [f for f in bm.faces if not pick(f.calc_center_median(), face_w(f))]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    for co, no in cuts:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5,
                               plane_co=Vector(co), plane_no=Vector(no), clear_outer=True)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    # drop slivers the cuts leave
    bmesh.ops.dissolve_degenerate(bm, dist=0.002, edges=bm.edges[:])
    bm.normal_update()
    for v in bm.verts:
        d = v.normal * offset
        if push:
            d += push(v.co.copy(), v.normal.copy())
        v.co += d
    if simplify:
        # rigid plate does not follow muscle, navel or toes: smooth the form away, then keep it at
        # least `offset` off the body everywhere
        bvh = hero.bvh()
        inner = [v for v in bm.verts if not v.is_boundary]
        for _ in range(simplify):
            bmesh.ops.smooth_vert(bm, verts=inner, factor=0.6, use_axis_x=True, use_axis_y=True, use_axis_z=True)
            for v in inner:
                hit, nrm, _, dist = bvh.find_nearest(v.co)
                if hit is not None:
                    side = (v.co - hit).dot(nrm)
                    if side < offset * 0.9:
                        v.co = hit + nrm * offset * 0.9
    for f in bm.faces:
        f.material_index = 0
    bm.normal_update()
    if trim:
        trim_band(bm, dl, trim_width, trim_rise)
    bm.to_mesh(me)
    bm.free()
    me.materials.clear()
    me.materials.append(material(mat))
    if trim:
        me.materials.append(material(trim))
    for p in me.polygons:
        p.use_smooth = True
    return hero.add(ob)


def trim_band(bm, dl, width, rise, mat=1):
    """A raised band along every open edge of bm: from just past the edge back over the surface by
    width, lifted by rise. New verts copy the edge vertex's weights."""
    edges = [e for e in bm.edges if e.is_boundary]
    inward = {}
    for e in edges:
        f = e.link_faces[0]
        mid = (e.verts[0].co + e.verts[1].co) / 2
        t = (f.calc_center_median() - mid)
        for v in e.verts:
            inward.setdefault(v, Vector())
            inward[v] += t
    made = {}

    def pair(v):
        if v not in made:
            n = v.normal
            t = inward[v] - n * inward[v].dot(n)
            t = t.normalized() if t.length > 1e-6 else Vector((0, 0, 0))
            a = bm.verts.new(v.co + n * rise * 0.6 - t * 0.002)
            b = bm.verts.new(v.co + n * rise + t * width)
            for x in (a, b):
                x[dl].clear()
                for gi, w in v[dl].items():
                    x[dl][gi] = w
            made[v] = (a, b)
        return made[v]

    for e in edges:
        v0, v1 = e.verts
        f = e.link_faces[0]
        # keep the band facing the same way as the face it sits on
        loop = next(l for l in f.loops if l.edge == e)
        if loop.vert is not v0:
            v0, v1 = v1, v0
        a0, b0 = pair(v0)
        a1, b1 = pair(v1)
        try:
            nf = bm.faces.new((a1, a0, b0, b1))
            nf.material_index = mat
            nf.smooth = True
        except ValueError:
            pass


def drop_body_faces(hero, pick):
    """Delete body faces hidden under gear (saves triangles, stops skin poking through)."""
    me = hero.body.data
    bm = bmesh.new()
    bm.from_mesh(me)
    dl = bm.verts.layers.deform.active
    names = {g.index: g.name for g in hero.body.vertex_groups}

    def face_w(f):
        acc = {}
        for v in f.verts:
            for gi, w in v[dl].items():
                acc[names[gi]] = acc.get(names[gi], 0.0) + w / len(f.verts)
        return acc

    kill = [f for f in bm.faces if pick(f.calc_center_median(), face_w(f))]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(me)
    bm.free()


def wsum(w, *prefixes):
    return sum(v for n, v in w.items() if n.startswith(prefixes))


class Builder:
    """Free-form geometry (panels, blades, staff) with explicit skin weights."""

    def __init__(self):
        self.bm = bmesh.new()
        self.dl = self.bm.verts.layers.deform.verify()
        self.uv = self.bm.loops.layers.uv.verify()
        self.groups = []
        self.vuv = {}

    def gi(self, bone):
        if bone not in self.groups:
            self.groups.append(bone)
        return self.groups.index(bone)

    def v(self, co, weights, uv=(0.5, 0.5)):
        vert = self.bm.verts.new(co)
        tot = sum(weights.values()) or 1.0
        for b, w in weights.items():
            if w > 0:
                vert[self.dl][self.gi(b)] = w / tot
        self.vuv[vert] = uv
        return vert

    def f(self, verts, mat=0):
        face = self.bm.faces.new(verts)
        face.material_index = mat
        for loop in face.loops:
            loop[self.uv].uv = self.vuv[loop.vert]
        return face

    def mesh(self, verts_faces, weights, mat=0, xform=Matrix()):
        """Add a (verts, faces) mesh rigidly bound to weights."""
        vs = [self.v(xform @ Vector(c), weights) for c in verts_faces[0]]
        for f in verts_faces[1]:
            self.f([vs[i] for i in f], mat)

    def object(self, hero, name, mats, smooth=True, thick=0.0):
        if thick:
            bmesh.ops.solidify(self.bm, geom=self.bm.faces[:], thickness=thick)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts[:], dist=1e-5)
        self.bm.normal_update()
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        ob = new_object(name, me)
        for b in self.groups:
            ob.vertex_groups.new(name=b)
        for m in mats:
            me.materials.append(material(m) if isinstance(m, str) else m)
        for p in me.polygons:
            p.use_smooth = smooth
        return hero.add(ob)


def lathe(profile, sides, z_axis=True):
    """profile [(z, r)] -> (verts, faces) around +Z."""
    verts, faces = [], []
    for z, r in profile:
        for k in range(sides):
            a = 2 * math.pi * k / sides
            verts.append((r * math.cos(a), r * math.sin(a), z))
    for i in range(len(profile) - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    return verts, faces


def blade(points, width, depth=0.012):
    """A curved flat blade along points (Vectors), tapering to a point: (verts, faces)."""
    verts, faces = [], []
    n = len(points)
    for i, p in enumerate(points):
        t = i / (n - 1)
        tan = (points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized()
        side = tan.cross(Vector((0, 1, 0))).normalized()
        w = width * (1 - t) ** 0.8
        for s, d in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
            verts.append(tuple(p + side * w * s + Vector((0, depth * d * (1 - t * 0.7), 0))))
    for i in range(n - 1):
        for k in range(4):
            a, b = i * 4 + k, i * 4 + (k + 1) % 4
            faces.append((a, b, b + 4, a + 4))
    faces.append((3, 2, 1, 0))
    return verts, faces


# --- clips, review, export ----------------------------------------------------------------------

def pose(hero, clip, t):
    act = ual_clip(clip)
    hero.rig.animation_data_create()
    hero.rig.animation_data.action = act
    f0, f1 = act.frame_range
    bpy.context.scene.frame_set(int(f0 + (f1 - f0) * t))


def export(hero, path, clips):
    ad = hero.rig.animation_data or hero.rig.animation_data_create()
    for t in list(ad.nla_tracks):
        ad.nla_tracks.remove(t)
    for c in clips:
        act = ual_clip(c)
        tr = ad.nla_tracks.new()
        tr.name = c
        tr.strips.new(c, int(act.frame_range[0]), act)
    ad.action = None
    for ob in bpy.context.view_layer.objects:
        ob.select_set(False)
    live = set(bpy.context.view_layer.objects)
    for ob in [hero.rig] + hero.parts:
        if ob not in live:
            continue
        ob.hide_set(False)
        ob.select_set(True)
    bpy.context.view_layer.objects.active = hero.rig
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, use_active_scene=True, export_yup=True,
                              export_apply=True, export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True, export_optimize_animation_size=True,
                              export_def_bones=False, export_image_format="AUTO")
    for t in list(ad.nla_tracks):
        t.mute = True
    ad.action = ual_clip("Idle_Loop")
    return path


def _stage():
    sc = bpy.context.scene
    if not sc.world:
        sc.world = bpy.data.worlds.new("HERO_World")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.3, 0.32, 0.36, 1)
    bg.inputs[1].default_value = 0.7
    for name, energy, rot in (("Key", 3.2, (50, 0, -35)), ("Fill", 0.9, (65, 0, 140)), ("Rim", 2.2, (105, 0, 200))):
        ob = bpy.data.objects.get("HERO_" + name)
        if ob is None:
            ob = bpy.data.objects.new("HERO_" + name, bpy.data.lights.new("HERO_" + name, "SUN"))
        if ob.name not in sc.collection.objects:
            sc.collection.objects.link(ob)
        ob.data.energy = energy
        ob.rotation_euler = tuple(math.radians(a) for a in rot)
    cam = bpy.data.objects.get("HERO_Cam") or bpy.data.objects.new("HERO_Cam", bpy.data.cameras.new("HERO_Cam"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    sc.camera = cam
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    return cam


def review(hero, path, views, centre, radius, size=(1600, 900)):
    """One wide image, the character rendered once per view direction, side by side."""
    import tempfile
    sc = bpy.context.scene
    cam = _stage()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = radius * 2.2
    sc.render.resolution_x, sc.render.resolution_y = size[1], size[1]
    tiles = []
    for i, d in enumerate(views):
        d = Vector(d).normalized()
        cam.location = Vector(centre) + d * 6
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(tempfile.gettempdir(), "hero_tile_%d.png" % i)
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(sc.render.filepath, check_existing=False)
        tiles.append(np.array(img.pixels[:]).reshape(img.size[1], img.size[0], 4))
        bpy.data.images.remove(img)
    sheet = np.concatenate(tiles, axis=1)
    out = bpy.data.images.new("hero_sheet", sheet.shape[1], sheet.shape[0])
    out.pixels = sheet.ravel()
    out.filepath_raw = path
    out.file_format = "PNG"
    out.save()
    bpy.data.images.remove(out)
    return path


# --- gear textures: procedural surfaces baked into one atlas -----------------------------------

# kind, base sRGB, roughness, metallic, scratch/wear lightness, bump strength
SURFACES = {
    "hero_plate_black": ("metal", (0.06, 0.06, 0.068), 0.45, 0.85, 0.3, 0.12),
    "hero_crimson_plate": ("metal", (0.4, 0.04, 0.045), 0.42, 0.7, 0.25, 0.12),
    "hero_gilt": ("metal", (0.78, 0.56, 0.24), 0.32, 1.0, 0.2, 0.08),
    "hero_crimson_silk": ("cloth", (0.45, 0.04, 0.055), 0.7, 0.0, 0.15, 0.12),
    "hero_cloth_black": ("cloth", (0.07, 0.066, 0.075), 0.88, 0.0, 0.12, 0.12),
    "hero_leather": ("leather", (0.075, 0.05, 0.04), 0.62, 0.0, 0.2, 0.3),
}


def proc_material(name):
    """A Cycles material for baking: base colour varied by noise, cavities darkened (AO), bevelled
    edges worn bright, fine scratches (metal), weave or grain (cloth, leather) in the bump."""
    kind, base, rough, metal, wear, bump = SURFACES[name]
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N = nt.nodes.new
    L = nt.links.new
    out = N("ShaderNodeOutputMaterial")
    p = N("ShaderNodeBsdfPrincipled")
    L(p.outputs[0], out.inputs[0])
    tc = N("ShaderNodeTexCoord")
    geo = N("ShaderNodeNewGeometry")
    # colour variation
    nz = N("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 9.0
    nz.inputs["Detail"].default_value = 6.0
    L(tc.outputs["Object"], nz.inputs["Vector"])
    dark = tuple(c * 0.6 for c in srgb(base)) + (1,)
    lite = tuple(min(1.0, c * 1.35 + 0.01) for c in srgb(base)) + (1,)
    var = N("ShaderNodeMix")
    var.data_type = "RGBA"
    var.inputs[6].default_value = dark
    var.inputs[7].default_value = lite
    L(nz.outputs["Fac"], var.inputs[0])
    col = var.outputs[2]
    # edge wear from a bevelled normal
    bev = N("ShaderNodeBevel")
    bev.inputs["Radius"].default_value = 0.006
    dot = N("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    L(bev.outputs[0], dot.inputs[0])
    L(geo.outputs["Normal"], dot.inputs[1])
    edge = N("ShaderNodeMapRange")
    edge.inputs["From Min"].default_value = 0.995
    edge.inputs["From Max"].default_value = 0.93
    L(dot.outputs["Value"], edge.inputs["Value"])
    wnz = N("ShaderNodeTexNoise")
    wnz.inputs["Scale"].default_value = 40.0
    L(tc.outputs["Object"], wnz.inputs["Vector"])
    wmul = N("ShaderNodeMath")
    wmul.operation = "MULTIPLY"
    L(edge.outputs[0], wmul.inputs[0])
    L(wnz.outputs["Fac"], wmul.inputs[1])
    worn = N("ShaderNodeMix")
    worn.data_type = "RGBA"
    L(wmul.outputs[0], worn.inputs[0])
    L(col, worn.inputs[6])
    worn.inputs[7].default_value = tuple(min(1.0, c + wear) for c in srgb(base)) + (1,) if kind == "metal" else \
        tuple(min(1.0, c * 1.8 + wear * 0.3) for c in srgb(base)) + (1,)
    col = worn.outputs[2]
    # scratches (metal) or weave/grain (cloth, leather) as a mask and a bump height
    mp = N("ShaderNodeMapping")
    L(tc.outputs["Object"], mp.inputs["Vector"])
    if kind == "metal":
        mp.inputs["Scale"].default_value = (90, 6, 90)
        tx = N("ShaderNodeTexNoise")
        tx.inputs["Scale"].default_value = 3.0
        tx.inputs["Detail"].default_value = 2.0
        ramp = N("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position = 0.62
        ramp.color_ramp.elements[1].position = 0.66
        L(mp.outputs[0], tx.inputs["Vector"])
        L(tx.outputs["Fac"], ramp.inputs[0])
        h = N("ShaderNodeTexVoronoi")  # hammered
        h.inputs["Scale"].default_value = 45.0
        L(tc.outputs["Object"], h.inputs["Vector"])
        height = h.outputs["Distance"]
        smix = N("ShaderNodeMix")
        smix.data_type = "RGBA"
        sm = N("ShaderNodeMath")
        sm.operation = "MULTIPLY"
        sm.inputs[1].default_value = 0.0
        L(ramp.outputs[0], sm.inputs[0])
        L(sm.outputs[0], smix.inputs[0])
        L(col, smix.inputs[6])
        smix.inputs[7].default_value = tuple(min(1.0, c + wear * 0.6) for c in srgb(base)) + (1,)
        col = smix.outputs[2]
    elif kind == "cloth":
        tx = N("ShaderNodeTexWave")
        tx.wave_type = "BANDS"
        tx.inputs["Scale"].default_value = 90.0
        tx.inputs["Distortion"].default_value = 0.6
        L(tc.outputs["Object"], tx.inputs["Vector"])
        tx2 = N("ShaderNodeTexWave")
        tx2.wave_type = "BANDS"
        tx2.bands_direction = "Y"
        tx2.inputs["Scale"].default_value = 90.0
        tx2.inputs["Distortion"].default_value = 0.6
        L(tc.outputs["Object"], tx2.inputs["Vector"])
        add = N("ShaderNodeMath")
        L(tx.outputs["Fac"], add.inputs[0])
        L(tx2.outputs["Fac"], add.inputs[1])
        height = add.outputs[0]
        fold = N("ShaderNodeTexNoise")  # soft fold shading
        fold.inputs["Scale"].default_value = 4.0
        mp.inputs["Scale"].default_value = (2, 2, 0.4)
        L(mp.outputs[0], fold.inputs["Vector"])
        fm = N("ShaderNodeMix")
        fm.data_type = "RGBA"
        fm.blend_type = "MULTIPLY"
        fm.inputs[0].default_value = 0.5
        L(col, fm.inputs[6])
        L(fold.outputs["Color"], fm.inputs[7])
        col = fm.outputs[2]
    else:
        tx = N("ShaderNodeTexVoronoi")
        tx.inputs["Scale"].default_value = 220.0
        L(tc.outputs["Object"], tx.inputs["Vector"])
        height = tx.outputs["Distance"]
    bp = N("ShaderNodeBump")
    bp.inputs["Strength"].default_value = bump
    bp.inputs["Distance"].default_value = 0.002
    L(height, bp.inputs["Height"])
    L(bev.outputs[0], bp.inputs["Normal"])
    L(bp.outputs[0], p.inputs["Normal"])
    # cavity dirt
    ao = N("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.06
    aor = N("ShaderNodeMapRange")
    aor.inputs["To Min"].default_value = 0.35
    L(ao.outputs["AO"], aor.inputs["Value"])
    dm = N("ShaderNodeMix")
    dm.data_type = "RGBA"
    dm.blend_type = "MULTIPLY"
    dm.inputs[0].default_value = 1.0
    L(col, dm.inputs[6])
    gray = N("ShaderNodeCombineColor")
    for i in range(3):
        L(aor.outputs[0], gray.inputs[i])
    L(gray.outputs[0], dm.inputs[7])
    L(dm.outputs[2], p.inputs["Base Color"])
    # roughness: higher in the cavities and on cloth, varied by noise
    rr = N("ShaderNodeMapRange")
    rr.inputs["To Min"].default_value = rough - 0.08
    rr.inputs["To Max"].default_value = rough + 0.12
    L(nz.outputs["Fac"], rr.inputs["Value"])
    L(rr.outputs[0], p.inputs["Roughness"])
    p.inputs["Metallic"].default_value = metal
    return m


def bake_gear(hero, objs, name, size=1024, samples=24, keep_textured=False):
    """Bake every gear material on objs into one atlas: colour, metal/rough (glTF layout: G rough,
    B metal) and normal. Faces whose material is not in SURFACES keep it (gems). New UVs.
    keep_textured: image-textured materials (the body skin) are baked in too, sampled through
    their old UVs, and replaced by the atlas."""
    sc = bpy.context.scene
    for o in objs:
        me = o.data
        if keep_textured and me.uv_layers:
            for extra in list(me.uv_layers)[1:]:
                me.uv_layers.remove(extra)
            src = me.uv_layers[0]
            src.name = "_src"
            src.active_render = True
            me.uv_layers.new(name="UVMap")
            me.uv_layers.active = me.uv_layers["UVMap"]
        else:
            while me.uv_layers:
                me.uv_layers.remove(me.uv_layers[0])
            me.uv_layers.new(name="UVMap")
        for i, m in enumerate(me.materials):
            if m and m.name in SURFACES:
                me.materials[i] = proc_material(m.name)
    bpy.context.view_layer.update()
    for ob in bpy.context.view_layer.objects:
        if ob:
            ob.select_set(False)
    for o in objs:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.004, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.uv.pack_islands(margin=0.004, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")

    def target(tag, colour):
        img = bpy.data.images.get(name + "_" + tag)
        if img:
            bpy.data.images.remove(img)
        img = bpy.data.images.new(name + "_" + tag, size, size, alpha=False)
        img.generated_color = colour
        if tag != "color":
            img.colorspace_settings.name = "Non-Color"
        return img

    mats = {m for o in objs for m in o.data.materials if m}
    try:
        sc.render.engine = "CYCLES"
    except TypeError:
        pass
    sc.cycles.samples = samples
    try:
        sc.cycles.device = "GPU"
    except Exception:
        pass
    sc.render.bake.margin = 6

    def bake(img, kind, **kw):
        for m in mats:
            nt = m.node_tree
            n = nt.nodes.get("_bake") or nt.nodes.new("ShaderNodeTexImage")
            n.name = "_bake"
            n.image = img
            nt.nodes.active = n
        bpy.ops.object.bake(type=kind, **kw)

    def emit_bake(img, socket):
        """Bake one Principled input exactly (no lighting, metals included) via the emission pass."""
        saved = {}
        for m in mats:
            p = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if p is None:
                continue
            ec, es = p.inputs["Emission Color"], p.inputs["Emission Strength"]
            saved[m] = (tuple(ec.default_value), es.default_value, [l.from_socket for l in ec.links])
            for l in list(ec.links):
                m.node_tree.links.remove(l)
            src = p.inputs[socket]
            if src.links:
                m.node_tree.links.new(src.links[0].from_socket, ec)
            else:
                v = src.default_value
                ec.default_value = tuple(v) if hasattr(v, "__len__") else (v, v, v, 1)
            es.default_value = 1.0
        bake(img, "EMIT")
        for m, (c, st, links) in saved.items():
            p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            ec = p.inputs["Emission Color"]
            for l in list(ec.links):
                m.node_tree.links.remove(l)
            ec.default_value = c
            p.inputs["Emission Strength"].default_value = st
            for fs in links:
                m.node_tree.links.new(fs, ec)

    color = target("color", (0, 0, 0, 1))
    emit_bake(color, "Base Color")
    rough = target("rough", (0.5, 0.5, 0.5, 1))
    bake(rough, "ROUGHNESS")
    normal = target("normal", (0.5, 0.5, 1, 1))
    bake(normal, "NORMAL", normal_space="TANGENT")
    metal = target("metal", (0, 0, 0, 1))
    emit_bake(metal, "Metallic")
    # pack metal/rough: R 1, G roughness, B metallic
    rp = np.array(rough.pixels[:]).reshape(size, size, 4)
    mpx = np.array(metal.pixels[:]).reshape(size, size, 4)
    orm = np.ones((size, size, 4))
    orm[..., 1] = rp[..., 0]
    orm[..., 2] = mpx[..., 0]
    mr = target("mr", (1, 1, 1, 1))
    mr.pixels = orm.ravel()
    for img in (color, normal, mr):
        img.pack()
    bpy.data.images.remove(rough)
    bpy.data.images.remove(metal)
    # the exported material
    gm = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    gm.use_nodes = True
    nt = gm.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    p = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(p.outputs[0], out.inputs[0])
    t1 = nt.nodes.new("ShaderNodeTexImage")
    t1.image = color
    nt.links.new(t1.outputs[0], p.inputs["Base Color"])
    t2 = nt.nodes.new("ShaderNodeTexImage")
    t2.image = mr
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(t2.outputs[0], sep.inputs[0])
    nt.links.new(sep.outputs[1], p.inputs["Roughness"])
    nt.links.new(sep.outputs[2], p.inputs["Metallic"])
    t3 = nt.nodes.new("ShaderNodeTexImage")
    t3.image = normal
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(t3.outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], p.inputs["Normal"])
    for o in objs:
        me = o.data
        for i, m in enumerate(me.materials):
            if m and (m.name in SURFACES or keep_textured):
                me.materials[i] = gm
        if "_src" in me.uv_layers:
            me.uv_layers.remove(me.uv_layers["_src"])
            me.uv_layers["UVMap"].active_render = True
        # collapse duplicate slots
        uniq = []
        remap = []
        for m in me.materials:
            if m not in uniq:
                uniq.append(m)
            remap.append(uniq.index(m))
        idx = [remap[p_.material_index] for p_ in me.polygons]
        me.materials.clear()
        for m in uniq:
            me.materials.append(m)
        for p_, i in zip(me.polygons, idx):
            p_.material_index = i
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE"
    return gm


# --- Aurelia ------------------------------------------------------------------------------------

STRAND_ELEMENTS = (("frost", (0.55, 0.85, 1.0)), ("storm", (0.72, 0.45, 1.0)), ("fire", (1.0, 0.42, 0.1)),
                   ("earth", (0.45, 0.95, 0.35)))


def textured_material(name, base, normal=None, rough=0.55, alpha=False):
    """A plain glTF-exportable material: base colour image (+ its alpha), optional normal map."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    p = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(p.outputs[0], out.inputs[0])
    tx = nt.nodes.new("ShaderNodeTexImage")
    tx.image = base
    nt.links.new(tx.outputs[0], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = rough
    if alpha:
        nt.links.new(tx.outputs[1], p.inputs["Alpha"])
        m.blend_method = "CLIP"
    if normal:
        nx = nt.nodes.new("ShaderNodeTexImage")
        nx.image = normal
        normal.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(nx.outputs[0], nm.inputs["Color"])
        nt.links.new(nm.outputs[0], p.inputs["Normal"])
    return m


def _image(mat, socket_target):
    for n in mat.node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image and socket_target(n):
            return n.image
    return None


def _feeds(n, name):
    stack = [n]
    while stack:
        x = stack.pop()
        for o in x.outputs:
            for l in o.links:
                if l.to_socket.name == name:
                    return True
                stack.append(l.to_node)
    return False


def resized(img, size=1024):
    if max(img.size) <= size:
        return img
    c = img.copy()
    c.scale(size, size)
    c.pack()
    return c


def tinted_hair(ob, colour, name):
    """Hair/brow pieces: the strand texture darkened to colour (sRGB), cut out by its alpha."""
    src = ob.active_material
    base = _image(src, lambda n: _feeds(n, "Base Color"))
    w, h = base.size
    px = np.array(base.pixels[:]).reshape(h, w, 4)
    lum = px[..., :3].mean(axis=2, keepdims=True)
    px[..., :3] = np.clip(lum * np.array(srgb(colour)) * 2.2, 0, 1)
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels = px.ravel()
    img.pack()
    ob.data.materials.clear()
    ob.data.materials.append(textured_material(name, resized(img, 512), None, 0.7, alpha=True))


def recolour_skin(hero, tint, name):
    """The body texture's shading and detail kept, its hue replaced by tint (sRGB)."""
    mat = hero.body.active_material
    src = _image(mat, lambda n: _feeds(n, "Base Color"))
    nrm = _image(mat, lambda n: _feeds(n, "Normal"))
    w, h = src.size
    px = np.array(src.pixels[:]).reshape(h, w, 4)
    lum = px[..., 0] * 0.3 + px[..., 1] * 0.55 + px[..., 2] * 0.15
    lum = lum / max(np.percentile(lum, 70), 1e-3)
    t = np.array(srgb(tint))
    out = np.clip(lum[..., None] * t[None, None, :], 0, 1)
    # lips, nails and the like are redder than skin: keep a little of their difference
    red = np.clip(px[..., 0] - px[..., 1] * 1.25, 0, 1)[..., None]
    out = np.clip(out * (1 - red * 1.5) + red * np.array(srgb((0.28, 0.06, 0.2))) * 1.5, 0, 1)
    img = bpy.data.images.new(name, w, h)
    img.pixels = np.concatenate([out, px[..., 3:4]], axis=2).ravel()
    img.scale(1024, 1024)
    img.pack()
    new = textured_material(name, img, resized(nrm), 0.68)
    hero.body.data.materials.clear()
    hero.body.data.materials.append(new)
    return new


def strand_texture(seed=3):
    """Four columns, one per element (u across a band, v = 0 root to 1 tip). Each band is a bundle
    of wisps: soft streaks that drift across the band along its length, white-hot where they
    crowd the middle, tinted by the element at the edges, frayed and fading at the tip. Alpha
    carries the falloff (the game draws the bands additively)."""
    rng = np.random.default_rng(seed)
    W, H = 512, 256
    CW = W // 4
    img = np.zeros((H, W, 4))
    u = np.linspace(0, 1, CW)[None, :]
    v = np.linspace(0, 1, H)[:, None]
    for c, (_, col) in enumerate(STRAND_ELEMENTS):
        dens = np.zeros((H, CW))
        for _ in range(9):
            c0 = rng.uniform(0.25, 0.75)
            drift = rng.uniform(-0.25, 0.25)
            wob = rng.uniform(0.02, 0.06)
            ph = rng.uniform(0, 6.28)
            centre = c0 + drift * v + wob * np.sin(v * rng.uniform(6, 14) + ph)
            width = rng.uniform(0.035, 0.09) * (1 + 0.8 * v)  # wisps spread toward the tip
            amp = rng.uniform(0.45, 1.0) * (0.75 + 0.25 * np.sin(v * rng.uniform(8, 20) + ph))
            dens += amp * np.exp(-((u - centre) / width) ** 2)
        dens += 0.5 * np.exp(-((u - 0.5) / 0.32) ** 2)  # soft body under the wisps
        fade = np.clip(v / 0.05, 0.25, 1.0) * (1 - v ** 2.2 * 0.92)
        a = np.clip(dens * 0.55, 0, 1) * fade
        white = np.clip(dens * 0.45 - 0.2, 0, 1) * (1 - v * 0.5)
        base = np.array(srgb(col))[None, None, :]
        rgb = base * (1 - white[..., None]) + white[..., None]
        x0 = c * CW
        img[:, x0:x0 + CW, :3] = np.clip(rgb, 0, 1)
        img[:, x0:x0 + CW, 3] = a
    im = bpy.data.images.get("hero_strands")
    if im:
        bpy.data.images.remove(im)
    im = bpy.data.images.new("hero_strands", W, H, alpha=True)
    im.pixels = img.ravel()
    im.pack()
    m = bpy.data.materials.get("hero_strands") or bpy.data.materials.new("hero_strands")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    p = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(p.outputs[0], out.inputs[0])
    tx = nt.nodes.new("ShaderNodeTexImage")
    tx.image = im
    nt.links.new(tx.outputs[0], p.inputs["Base Color"])
    nt.links.new(tx.outputs[0], p.inputs["Emission Color"])
    nt.links.new(tx.outputs[1], p.inputs["Alpha"])
    p.inputs["Emission Strength"].default_value = 2.5
    m.blend_method = "BLEND"
    return m


def strands(hero, roots, rng, segs=28):
    """Wings of elemental power, after Tyrael's: from each shoulder blade five broad wispy bands of
    light fan out from nearly straight up to out-and-down, each long and strongly wavy, bending
    outward as it goes, tapering to a frayed tip. One element per band, mixed."""
    b = Builder()
    w = {"spine_03": 1.0}
    fan = ((84, 1.15, -30), (62, 1.35, -32), (38, 1.45, -26), (14, 1.35, -20), (-12, 1.15, -16))
    order = [0, 2, 1, 3, 2, 0, 3, 1, 0, 2]
    for side, root in ((1, roots[0]), (-1, roots[1])):
        for i, (elev, length, bend) in enumerate(fan):
            el = order[i + (0 if side > 0 else 5)]
            u0 = el * 0.25
            e0 = math.radians(elev + rng.uniform(-5, 5))
            L = length * rng.uniform(0.92, 1.06)
            amp = rng.uniform(0.045, 0.07)
            waves = rng.uniform(1.1, 1.6)
            ph = rng.uniform(0, 2 * math.pi)
            back = rng.uniform(0.18, 0.32)
            w_max = rng.uniform(0.07, 0.095)
            q = Vector(root)
            path = [q.copy()]
            for k in range(1, segs + 1):
                t = k / segs
                e = e0 + math.radians(bend) * t
                d = Vector((side * math.cos(e), back, math.sin(e))).normalized()
                q = q + d * (L / segs)
                path.append(q.copy())
            rows = []
            for k, q in enumerate(path):
                t = k / segs
                tan = (path[min(k + 1, segs)] - path[max(k - 1, 0)]).normalized()
                wv = tan.cross(Vector((0, 1, 0)))
                wv = wv.normalized() if wv.length > 1e-4 else Vector((1, 0, 0))
                q = q + wv * amp * math.sin(ph + t * waves * 2 * math.pi) * min(1.0, t * 2.5)
                width = w_max * min(1.0, 0.3 + t * 3.5) * (1 - t) ** 0.6 + 0.004
                rows.append((b.v(q + wv * width, w, (u0 + 0.004, t)), b.v(q - wv * width, w, (u0 + 0.246, t))))
            for (a0, a1), (b0, b1) in zip(rows, rows[1:]):
                b.f((a0, b0, b1, a1) if side > 0 else (a1, b1, b0, a0))
    return b


def ripple_uv(ob, root, seed=0):
    """UV2 for shaders/elemental_strands.gdshader: x 0 at the root to 1 at the tip, y a phase per strand."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    seen, isl = set(), {}
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, comp = [v], []
        seen.add(v.index)
        while stack:
            x = stack.pop()
            comp.append(x)
            for e in x.link_edges:
                o = e.other_vert(x)
                if o.index not in seen:
                    seen.add(o.index)
                    stack.append(o)
        far = max(comp, key=lambda q: (q.co - root).length)
        ph = (math.sin(round(far.co.x, 2) * 127.1 + round(far.co.z, 2) * 311.7 + seed) * 43758.5453) % 1.0
        d0 = min((q.co - root).length for q in comp)
        d1 = max((q.co - root).length for q in comp)
        for q in comp:
            isl[q.index] = (((q.co - root).length - d0) / ((d1 - d0) or 1.0), ph)
    bm.free()
    me = ob.data
    active = me.uv_layers.active
    uv2 = me.uv_layers.get("Ripple") or me.uv_layers.new(name="Ripple")
    me.uv_layers.active = active
    for loop in me.loops:
        uv2.data[loop.index].uv = isl[loop.vertex_index]


def staff_meshes():
    """Two-metre staff in grip space (+Z tip): black shaft, gilt bands, four claws round a fire gem."""
    claws = []
    for k in range(4):
        a = math.pi / 2 * k + math.pi / 4
        pts = [Vector((0.012, 0, 0.9)), Vector((0.06, 0, 0.95)), Vector((0.115, 0, 1.03)), Vector((0.13, 0, 1.14)),
               Vector((0.09, 0, 1.24))]
        v, f = blade(pts, 0.018, 0.01)
        rot = Matrix.Rotation(a, 4, "Z")
        claws.append(([tuple(rot @ Vector(c)) for c in v], f))
    return [
        (lathe([(-0.85, 0.0), (-0.84, 0.019), (0.88, 0.017), (0.9, 0.0)], 8), 0),
        (lathe([(0.82, 0.0), (0.83, 0.026), (0.93, 0.03), (0.95, 0.0)], 8), 1),
        (lathe([(-0.9, 0.0), (-0.84, 0.024), (-0.78, 0.0)], 8), 1),
        (lathe([(0.1, 0.021), (0.12, 0.024), (0.14, 0.021)], 8), 1),
        (lathe([(-0.1, 0.021), (-0.12, 0.024), (-0.14, 0.021)], 8), 1),
    ] + [(c, 1) for c in claws] + [(lathe([(0.98, 0.0), (1.08, 0.055), (1.22, 0.0)], 4), 2)]


def grip_rest_matrix(hero, up=Vector((-0.25, -0.2, 1.0))):
    """Rest-space matrix for a staff held in the right hand: the staff stands along `up` in the
    Idle pose. Built in the posed hand and carried back to rest through the hand bone."""
    pose(hero, "Idle_Loop", 0.3)
    bpy.context.view_layer.update()
    pb = hero.rig.pose.bones["hand_r"]
    posed = hero.mw @ pb.matrix
    rest = hero.mw @ hero.rig.data.bones["hand_r"].matrix_local
    palm = (hero.mw @ hero.rig.pose.bones["middle_01_r"].head + hero.mw @ hero.rig.pose.bones["hand_r"].head) / 2
    palm += (hero.mw @ hero.rig.pose.bones["index_01_r"].head - hero.mw @ hero.rig.pose.bones["pinky_01_r"].head).normalized().cross(
        (hero.mw @ hero.rig.pose.bones["middle_01_r"].head - hero.mw @ hero.rig.pose.bones["hand_r"].head).normalized()) * 0.0
    rot = Vector((0, 0, 1)).rotation_difference(up.normalized()).to_matrix().to_4x4()
    in_pose = Matrix.Translation(palm) @ rot
    hero.rig.animation_data.action = None
    return rest @ posed.inverted() @ in_pose


def frame(axis):
    a = Vector(axis).normalized()
    u = a.cross(Vector((0, 0, 1)) if abs(a.z) < 0.9 else Vector((1, 0, 0))).normalized()
    return u, a.cross(u).normalized(), a


def cap(b, centre, axis, radius, angle, weights, rows=6, sides=18, squash=(1.0, 1.0, 1.0), mat=0, rim=1,
        spin=0.0):
    """A spherical cap (plate dome) around axis, opening angle in degrees, its last row a rim band.
    squash scales the cap along (u, v, axis). weights: dict or fn(point) -> dict."""
    u, v, a = frame(axis)
    c = Vector(centre)
    wf = weights if callable(weights) else (lambda p, w=weights: w)

    def pt(th, ph):
        d = (u * (math.sin(th) * math.cos(ph + spin) * squash[0]) + v * (math.sin(th) * math.sin(ph + spin) * squash[1])
             + a * (math.cos(th) * squash[2]))
        return c + d * radius

    apex = b.v(pt(0, 0), wf(pt(0, 0)), (0.5, 0.0))
    rings = []
    ang = math.radians(angle)
    for r in range(1, rows + 2):
        th = ang * min(r, rows) / rows + (math.radians(4) if r == rows + 1 else 0)
        rr = []
        for k in range(sides):
            ph = 2 * math.pi * k / sides
            p = pt(th, ph)
            if r == rows + 1:
                p += (p - c).normalized() * 0.006
            rr.append(b.v(p, wf(p), (k / sides, r / (rows + 1))))
        rings.append(rr)
    for k in range(sides):
        b.f((apex, rings[0][k], rings[0][(k + 1) % sides]), mat)
    for r in range(len(rings) - 1):
        m = rim if r == len(rings) - 2 else mat
        for k in range(sides):
            k1 = (k + 1) % sides
            b.f((rings[r][k], rings[r + 1][k], rings[r + 1][k1], rings[r][k1]), m)


def hood(h, centre, head, neck, spine3, crown, offset=0.017):
    """A close cowl hood. Built in rings around the face opening: ring 0 is the oval opening itself
    (so its edge is smooth), the last ring closes at the back of the head; the lower rings lie on
    the neck and shoulders as a mantle. Rays from the head centre find the skull and body; the
    cloth stands just off them, a little looser behind the crown. Returns a Builder (0 cloth, 1 trim)."""
    b = Builder()
    bvh = h.bvh()
    e0 = math.radians(-12)
    F = Vector((0, -math.cos(e0), math.sin(e0)))
    U = Vector((1, 0, 0))
    V = F.cross(U).normalized()
    if V.z < 0:
        V = -V
    A, E_UP, E_DN = math.radians(57), math.radians(55), math.radians(78)
    n_phi, n_rho = 64, 16
    floor_z = spine3.z + 0.07

    def rho0(phi):
        e = E_UP if math.sin(phi) >= 0 else E_DN
        return 1.0 / math.sqrt((math.cos(phi) / A) ** 2 + (math.sin(phi) / e) ** 2)

    def weights(p):
        if p.z > head.z + 0.03:
            return {"Head": 1.0}
        if p.z > neck.z:
            f = (p.z - neck.z) / (head.z + 0.03 - neck.z)
            return {"Head": f, "neck_01": 1 - f}
        f = max(0.0, min(1.0, (neck.z - p.z) / max(neck.z - floor_z, 1e-3)))
        side = min(1.0, abs(p.x) / 0.2)
        w = {"neck_01": 1 - f, "spine_03": f * (1 - 0.6 * side)}
        if side > 0.3:
            w["clavicle_l" if p.x > 0 else "clavicle_r"] = f * 0.6 * side
        return w

    rows, floor = [], []
    for j in range(n_rho):
        t = j / (n_rho - 1)
        tt = t ** 1.35  # rings denser near the opening
        row, frow = [], []
        for k in range(n_phi):
            phi = 2 * math.pi * k / n_phi
            rho = rho0(phi) + (math.pi * 0.985 - rho0(phi)) * tt
            d = F * math.cos(rho) + (U * math.cos(phi) + V * math.sin(phi)) * math.sin(rho)
            hit = bvh.ray_cast(centre, d, 0.4)
            dist = (hit[0] - centre).length if hit[0] else 0.2
            dist = min(dist, 0.26)
            back = max(0.0, d.y)
            loose = offset + 0.006 + 0.016 * back * max(0.0, d.z + 0.4) + 0.006 * max(0.0, d.z)
            r = dist + 0.008 + (loose - 0.008) * min(1.0, tt * 3.0)
            p = centre + d * r
            if p.z < floor_z:
                p.z = floor_z
            row.append(p)
            frow.append(dist + 0.006)
        rows.append(row)
        floor.append(frow)
    for _ in range(5):
        new = [r[:] for r in rows]
        for j in range(1, n_rho - 1):
            for k in range(n_phi):
                nb = [rows[j - 1][k], rows[j + 1][k], rows[j][(k - 1) % n_phi], rows[j][(k + 1) % n_phi]]
                q = rows[j][k].lerp(sum(nb, Vector()) / 4, 0.5)
                dd = q - centre
                if dd.length < floor[j][k]:
                    q = centre + dd.normalized() * floor[j][k]
                q.z = max(q.z, floor_z)
                new[j][k] = q
        rows = new
    # below the jaw the cloth falls like a tent to the shoulders instead of hugging the neck
    top_z = head.z + 0.0
    for j in range(1, n_rho):
        for k in range(n_phi):
            q = rows[j][k]
            if q.z >= top_z:
                continue
            f = min(1.0, (top_z - q.z) / max(top_z - floor_z, 1e-3))
            ax = Vector((0, neck.y + 0.012, q.z))
            hd = Vector((q.x - ax.x, q.y - ax.y, 0))
            want = 0.085 + 0.1 * f ** 0.8
            if hd.length < want:
                rows[j][k] = ax + hd.normalized() * want
    # a little peak over the brow
    for j in (1, 2, 3):
        for k in range(n_phi):
            phi = 2 * math.pi * k / n_phi
            up = max(0.0, math.sin(phi)) ** 3
            rows[j][k] = rows[j][k] + F * 0.012 * up * (1.0 - (j - 1) / 3)
    verts = [[b.v(p, weights(p), (k / n_phi, j / n_rho)) for k, p in enumerate(row)] for j, row in enumerate(rows)]
    tail = b.v(sum(rows[-1], Vector()) / n_phi, {"Head": 1.0}, (0.5, 1.0))
    for j in range(n_rho - 1):
        for k in range(n_phi):
            k1 = (k + 1) % n_phi
            b.f((verts[j][k], verts[j + 1][k], verts[j + 1][k1], verts[j][k1]))
    for k in range(n_phi):
        b.f((verts[-1][k], tail, verts[-1][(k + 1) % n_phi]))
    b.bm.normal_update()
    # outward normals: flip if the first face points into the head
    b.bm.faces.ensure_lookup_table()
    f0 = b.bm.faces[0]
    if (f0.calc_center_median() - centre).dot(f0.normal) < 0:
        bmesh.ops.reverse_faces(b.bm, faces=b.bm.faces[:])
        b.bm.normal_update()
    trim_band(b.bm, b.dl, 0.009, 0.0035)
    return b


def aurelia():
    rng = random.Random(7)
    h = Hero("Aurelia", "Superhero_Female")
    h.bvh()  # measure the whole body before gear cuts holes in it
    recolour_skin(h, (0.56, 0.68, 0.86), "hero_aurelia_skin")
    for o in h.parts:
        if o.name.endswith("_Eyes"):
            o.data.materials.clear()
            o.data.materials.append(material("eye_glow"))
        elif "brow" in o.name.lower():
            tinted_hair(o, (0.06, 0.05, 0.08), "hero_aurelia_brows")

    J = h.joint
    pelvis, spine3, neck, head = J("pelvis"), J("spine_03"), J("neck_01"), J("Head")
    sh_l, sh_r = J("upperarm_l"), J("upperarm_r")
    elb_l, elb_r, wr_l, wr_r = J("lowerarm_l"), J("lowerarm_r"), J("hand_l"), J("hand_r")
    knee_l, knee_r = J("calf_l"), J("calf_r")
    crown = max((h.body.matrix_world @ v.co).z for v in h.body.data.vertices)
    hip_z = pelvis.z
    hv = [h.body.matrix_world @ v.co for v in h.body.data.vertices if h.bone_w(v, ("Head",)) > 0.9]
    head_c = Vector((0, sum(p.y for p in hv) / len(hv), (min(p.z for p in hv) + crown) / 2 + 0.01))

    # cuirass: the torso from the hips to a scooped neckline, clean armholes
    shell(h, "Cuirass", lambda c, w: wsum(w, "spine", "pelvis", "clavicle", "neck") > 0.4 and c.z > hip_z - 0.08 and abs(c.x) < 0.22,
          0.014, "hero_plate_black", trim="hero_gilt", simplify=10,
          cuts=[((0, 0, hip_z - 0.03), (0, 0, -1)),
                ((0, 0, neck.z - 0.035), (0, -0.45, 1)),
                ((0.158, 0, 0), (1, 0, -0.15)), ((-0.158, 0, 0), (-1, 0, -0.15))],
          push=lambda co, n: Vector((0, -0.006, 0)) * max(0.0, 1 - abs(co.z - (spine3.z - 0.02)) / 0.1) * max(0.0, -n.y))
    shell(h, "Belt", lambda c, w: wsum(w, "pelvis", "spine", "thigh") > 0.6 and abs(c.z - hip_z) < 0.08,
          0.019, "hero_leather", trim="hero_gilt", trim_width=0.008, simplify=3,
          cuts=[((0, 0, hip_z + 0.03), (0, 0, 1)), ((0, 0, hip_z - 0.035), (0, 0, -1))])
    shell(h, "Leggings", lambda c, w: wsum(w, "thigh", "pelvis") > 0.4 and c.z < hip_z + 0.08,
          0.004, "hero_cloth_black",
          cuts=[((0, 0, hip_z + 0.02), (0, 0, 1)), ((0, 0, knee_l.z - 0.03), (0, 0, -1))])
    shell(h, "Greaves", lambda c, w: wsum(w, "calf", "foot", "ball") > 0.4,
          0.012, "hero_plate_black", trim="hero_gilt", simplify=14,
          cuts=[((0, 0, knee_l.z + 0.015), (0, 0, 1))])
    for s, elb, wr in ((1, elb_l, wr_l), (-1, elb_r, wr_r)):
        shell(h, "Vambrace" + ("_l" if s > 0 else "_r"),
              lambda c, w, s=s: wsum(w, "lowerarm") > 0.3 and c.x * s > 0,
              0.011, "hero_plate_black", trim="hero_gilt", simplify=6,
              cuts=[((elb.x + s * 0.06, 0, 0), (-s, 0, 0)), ((wr.x - s * 0.012, 0, 0), (s, 0, 0))],
              push=lambda co, n, s=s, elb=elb, wr=wr: n * 0.004 * max(0.0, min(1.0, (co.x - elb.x) * s / max(abs(wr.x - elb.x), 1e-3))))
    shell(h, "Gloves", lambda c, w: wsum(w, "hand", "index", "middle", "ring", "pinky", "thumb") > 0.5,
          0.003, "hero_leather")
    drop_body_faces(h, lambda c, w: wsum(w, "spine", "pelvis") > 0.7 and hip_z + 0.03 < c.z < neck.z - 0.07 and abs(c.x) < 0.14)

    # pauldrons and knee cops: crimson plate domes, each rimmed in gilt
    b = Builder()
    for s, sh in ((1, sh_l), (-1, sh_r)):
        side = "_l" if s > 0 else "_r"
        for k, (dx, dz, r, ang, tilt) in enumerate(((0.0, 0.015, 0.1, 80, 0.62), (0.05, -0.012, 0.088, 66, 1.05))):
            centre = sh + Vector((s * (0.005 + dx), 0.005, dz))
            axis = Vector((s * math.sin(tilt), 0, math.cos(tilt)))
            wts = {"clavicle" + side: 0.35, "upperarm" + side: 0.65} if k == 0 else {"upperarm" + side: 1.0}
            cap(b, centre, axis, r, ang, wts, squash=(1.0, 1.1, 0.72))
    for s, kn in ((1, knee_l), (-1, knee_r)):
        side = "_l" if s > 0 else "_r"
        fy = h.surface_y(kn.x, kn.z, True)
        cap(b, Vector((kn.x, fy + 0.028, kn.z + 0.01)), (0, -1, 0.2), 0.058, 66,
            {"calf" + side: 0.55, "thigh" + side: 0.45}, rows=4, sides=14, squash=(1.0, 1.25, 0.7))
    b.object(h, "PlatesCrimson", ["hero_crimson_plate", "hero_gilt"])

    # long dark hair (the pack's rigged hairstyle), tinted near-black with a violet sheen
    hair = h.attach(os.path.join(DATA, "hair", "Hair_Long.gltf"), "Hair")
    tinted_hair(hair, (0.07, 0.05, 0.1), "hero_aurelia_hair")

    # WoW-style tabard skirt: matching crimson panels front and back from the belt to the knee
    # (the chest band and emblem are painted onto the torso by lowpoly_bake.py)
    def panel(name, xs, top, length, front, flare, rows=6, split=True):
        b = Builder()
        grid = []
        for r in range(rows + 1):
            f = r / rows
            z = top - length * f
            row = []
            for x in xs:
                xx = x * (1 + flare * f)
                ys = [h.surface_y(sx, zz, front) for sx in (xx * 0.6, xx) for zz in (z, z + 0.06)]
                ys = [y for y in ys if y is not None] or [y for y in (h.surface_y(sx, top - 0.05, front) for sx in (xx * 0.6, xx, 0.1, -0.1)) if y is not None]
                y = (min(ys) - 0.022) if front else (max(ys) + 0.024)
                tt = max(-1.0, min(1.0, xx / max(abs(xs[0]) * (1 + flare * f), 1e-3)))
                wts = {"pelvis": 1 - 0.65 * f, "thigh_l": 0.35 * f * (1 + tt), "thigh_r": 0.35 * f * (1 - tt)}
                if r == rows and front:
                    z -= 0.06 * (1 - abs(tt))
                row.append(b.v(Vector((xx, y, z)), wts, ((x - xs[0]) / (xs[-1] - xs[0]), f)))
            grid.append(row)
        for r in range(rows):
            for c in range(len(xs) - 1):
                if split and not front and c == (len(xs) - 1) // 2 and r >= rows // 2:
                    continue  # the split between the back flaps
                q = (grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c])
                b.f(q if front else tuple(reversed(q)))
        bmesh.ops.remove_doubles(b.bm, verts=b.bm.verts[:], dist=1e-5)
        b.bm.normal_update()
        trim_band(b.bm, b.dl, 0.014, 0.003)
        return b.object(h, name, ["hero_crimson_silk", "hero_gilt"])

    panel("Tabard", [-0.09, -0.045, 0.0, 0.045, 0.09], hip_z + 0.0, 0.46, True, 0.12)
    panel("Flaps", [-0.09, -0.045, 0.0, 0.045, 0.09], hip_z + 0.0, 0.46, False, 0.12, split=False)

    # collar blades rising behind the hood
    b = Builder()
    by = h.surface_y(0, spine3.z + 0.05, False) + 0.02
    for s in (1, -1):
        pts = [Vector((s * (0.11 + 0.06 * t + 0.05 * math.sin(math.pi * t)), by + 0.04 * t,
                       neck.z - 0.03 + (crown + 0.1 - neck.z) * t)) for t in (0, 0.2, 0.4, 0.6, 0.8, 1.0)]
        b.mesh(blade(pts, 0.065, 0.008), {"spine_03": 0.75, "neck_01": 0.25}, 0)
    b.object(h, "CollarBlades", ["hero_crimson_plate"])

    # long swept-back ears through the hood's sides, mapped to a skin texel
    b = Builder()
    for s in (1, -1):
        base = head_c + Vector((s * 0.07, 0.015, -0.02))
        tip = base + Vector((s * 0.15, 0.075, 0.075))
        pts = [base.lerp(tip, t) + Vector((0, 0, 0.012 * math.sin(math.pi * t))) for t in (0, 0.3, 0.6, 1.0)]
        b.mesh(blade(pts, 0.022, 0.006), {"Head": 1.0}, 0)
    ear = b.object(h, "Ears", [h.body.active_material])
    best, skin_uv = 9, None
    uvl = h.body.data.uv_layers.active.data
    for poly in h.body.data.polygons:
        d = (h.body.matrix_world @ poly.center - (head_c + Vector((0.065, -0.03, -0.01)))).length
        if d < best:
            best, skin_uv = d, uvl[poly.loop_start].uv.copy()
    for lp in ear.data.uv_layers.active.data:
        lp.uv = skin_uv

    # elemental tendrils from the shoulder blades
    by = h.surface_y(0, spine3.z, False)
    roots = [Vector((s_ * 0.075, by + 0.035, spine3.z + 0.01)) for s_ in (1, -1)]
    root = Vector((0, by + 0.035, spine3.z))
    st = strands(h, roots, rng).object(h, "Strands", [strand_texture()], smooth=True)
    ripple_uv(st, root)

    # the staff, upright in the right hand
    m = grip_rest_matrix(h)
    b = Builder()
    for (vf, mi) in staff_meshes():
        b.mesh(vf, {"hand_r": 1.0}, mi, m)
    b.object(h, "Staff", ["hero_plate_black", "hero_gilt", "hero_gem_fire"])
    if globals().get("BAKE", True):
        gear = [o for o in h.parts if any(m and m.name in SURFACES for m in o.data.materials)]
        bake_gear(h, gear, "hero_aurelia_gear")
    return h



BUILDERS = {"aurelia": aurelia}

if globals().get("RUN", True):
    fresh_scene()
    built = {}
    for key in BUILD:
        hero = BUILDERS[key]()
        built[key] = hero
        print(key, "parts", len(hero.parts), "tris", hero.triangles())
        if REVIEW_DIR:
            r = REVIEW_TAG + key
            review(hero, os.path.join(REVIEW_DIR, r + "_rest.png"), [(0, -1, 0.05), (1, -0.6, 0.1), (0, 1, 0.1)],
                   (0, 0, 1.0), 1.25)
            review(hero, os.path.join(REVIEW_DIR, r + "_head.png"), [(0, -1, 0.05), (0.8, -1, 0.15), (1, 0.4, 0.1)],
                   (0, 0, 1.62), 0.3)
            pose(hero, "Idle_Loop", 0.3)
            review(hero, os.path.join(REVIEW_DIR, r + "_idle.png"), [(0, -1, 0.1), (1, -1, 0.3), (0, 1, 0.15)],
                   (0, 0, 1.05), 1.3)
            pose(hero, "Sword_Attack", 0.45)
            review(hero, os.path.join(REVIEW_DIR, r + "_attack.png"), [(0, -1, 0.1), (1, -0.5, 0.2)], (0, 0, 1.0), 1.4)
            hero.rig.animation_data.action = None
        if EXPORT:
            out = os.path.join(ROOT, "assets", "models", "characters", "hero_" + key + ".glb")
            export(hero, out, CLIPS)
            print("exported", out, os.path.getsize(out))
