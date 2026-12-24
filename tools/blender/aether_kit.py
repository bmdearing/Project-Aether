"""Shared kit for Project Aether models (spec: .claude/skills/aether-models/SKILL.md).

Load it from another build script:
    kit = {}
    exec(open(r"S:\\projects\\Project Aether\\tools\\blender\\aether_kit.py", encoding="utf-8").read(), kit)

What it adds on top of build_melee_weapons.py's geometry helpers (lathe, loft,
tube, box, prism, at, sphere, cyl, blade, rect_sweep, ellipse, gem, Part, Kit):
- worn materials ("<palette name>_w"): base colour times a baked vertex-colour
  wear layer (cavity dirt, edge highlights, low-frequency grime). The glTF
  COLOR_0 it exports is used as albedo by Godot's importer.
- finish(): bevel + weighted normals + wear bake on a built mesh object.
- the UAL body: every character and wearable is fitted to the Universal
  Animation Library mannequin and skinned to its 65-bone skeleton, so enemies
  play the UAL clips and armour fits any UAL body.
"""
import bpy
import bmesh
import math
import os
import random
from mathutils import Matrix, Vector, noise

PROJECT_ROOT = r"S:\projects\Project Aether"
UAL_GLB = os.path.join(PROJECT_ROOT, "assets", "animations", "Universal Animation Library[Standard]", "Unreal-Godot", "UAL1_Standard.glb")
UAL_COLLECTION = "UAL_Ref"

_src = open(os.path.join(PROJECT_ROOT, "tools", "blender", "build_melee_weapons.py"), encoding="utf-8").read()
lib = {}
exec(compile(_src.replace("\nmain()\n", "\n"), "build_melee_weapons.py", "exec"), lib)
for _n in ("MATERIALS", "Part", "Kit", "lathe", "loft", "tube", "box", "prism", "at", "sphere", "cyl", "blade",
           "rect_sweep", "ellipse", "gem", "marker", "wrap_profile", "material", "IDENTITY"):
    if _n in lib:
        globals()[_n] = lib[_n]

# Extra palette entries for characters and armour (sRGB colour, roughness, metallic).
MATERIALS.update({
    "skin": ((0.72, 0.55, 0.45), 0.6, 0.0),
    "skin_hollowed": ((0.55, 0.56, 0.52), 0.7, 0.0),
    "iron": ((0.42, 0.43, 0.45), 0.5, 0.8),
    "blackened": ((0.15, 0.15, 0.16), 0.55, 0.75),
    "gilt": ((0.82, 0.64, 0.3), 0.3, 0.9),
    "linen": ((0.78, 0.74, 0.64), 0.9, 0.0),
    "rag": ((0.36, 0.33, 0.29), 0.95, 0.0),
    "wool_blue": ((0.12, 0.17, 0.3), 0.9, 0.0),
    "wool_grey": ((0.3, 0.3, 0.31), 0.9, 0.0),
    "gambeson": ((0.6, 0.53, 0.41), 0.9, 0.0),
    "boot_leather": ((0.17, 0.11, 0.07), 0.7, 0.0),
    "hair_dark": ((0.12, 0.09, 0.07), 0.8, 0.0),
    "hair_brown": ((0.3, 0.19, 0.11), 0.8, 0.0),
    "wool_green": ((0.17, 0.25, 0.14), 0.9, 0.0),
    "leather_tan": ((0.45, 0.3, 0.17), 0.7, 0.0),
    "wool_crimson": ((0.36, 0.08, 0.09), 0.9, 0.0),
    "hair_auburn": ((0.42, 0.17, 0.08), 0.8, 0.0),
    "hair_blond": ((0.62, 0.46, 0.24), 0.8, 0.0),
    "hair_grey": ((0.42, 0.4, 0.38), 0.8, 0.0),
    "aether_crystal": ((0.35, 0.75, 0.85), 0.2, 0.0),
    "eye_glow": ((0.5, 0.9, 1.0), 0.4, 0.0),
    # facet roster
    "wool_slate": ((0.2, 0.22, 0.25), 0.9, 0.0),
    "wool_oxblood": ((0.3, 0.07, 0.06), 0.9, 0.0),
    "wool_ochre": ((0.62, 0.45, 0.14), 0.9, 0.0),
    "linen_dirty": ((0.55, 0.5, 0.4), 0.95, 0.0),
    "void_white": ((0.93, 0.94, 0.97), 0.9, 0.0),
    "aether_blue": ((0.3, 0.45, 0.95), 0.2, 0.0),
    "aether_violet": ((0.5, 0.32, 0.88), 0.2, 0.0),
    "aether_core": ((0.85, 0.82, 1.0), 0.2, 0.0),
    "fur_grey": ((0.58, 0.56, 0.52), 0.95, 0.0),
    "fur_dark": ((0.16, 0.15, 0.14), 0.95, 0.0),
    "fur_belly": ((0.78, 0.74, 0.66), 0.95, 0.0),
    "fur_brown": ((0.33, 0.22, 0.14), 0.95, 0.0),
    "hide_boar": ((0.3, 0.24, 0.2), 0.9, 0.0),
    "eye_amber": ((0.85, 0.6, 0.15), 0.3, 0.0),
    "maw_void": ((0.05, 0.03, 0.08), 0.6, 0.0),
    "maw_violet": ((0.55, 0.25, 0.85), 0.3, 0.0),
    "aether_green": ((0.3, 0.85, 0.6), 0.2, 0.0),
    "obsidian": ((0.09, 0.08, 0.11), 0.3, 0.0),
    "veil_cloth": ((0.17, 0.2, 0.28), 0.9, 0.0),
    "veil_glow": ((0.62, 0.82, 0.95), 0.3, 0.0),
    "porcelain": ((0.88, 0.86, 0.82), 0.35, 0.0),
    # Aurelia
    "skin_azure": ((0.36, 0.55, 0.85), 0.55, 0.0),
    "crimson_silk": ((0.62, 0.06, 0.07), 0.6, 0.0),
    "crimson_plate": ((0.55, 0.07, 0.06), 0.35, 0.7),
    "cloth_black": ((0.07, 0.06, 0.09), 0.8, 0.0),
    "ember": ((1.0, 0.5, 0.14), 0.4, 0.0),
    "frost_ice": ((0.72, 0.9, 1.0), 0.15, 0.0),
    # chainmail (facet_texture paints rings)
    "mail": ((0.5, 0.51, 0.54), 0.5, 0.8),
    "glow_amber": ((1.0, 0.72, 0.32), 0.3, 0.0),
})
GLOWING = ("aether_crystal", "eye_glow")

# Edge/cavity response per material family: (edge brighten, cavity darken, grime).
WEAR = {"metal": (0.25, 0.55, 0.22), "cloth": (0.06, 0.45, 0.3), "leather": (0.14, 0.45, 0.26),
        "organic": (0.05, 0.35, 0.2), "glow": (0.0, 0.0, 0.0)}
METALS = {"steel", "darksteel", "brass", "gunmetal", "tarnished", "iron", "blackened", "gilt", "crimson_plate", "mail"}
LEATHERS = {"leather", "worn_leather", "boot_leather", "leather_tan"}
ORGANIC = {"wood", "bone", "skin", "skin_hollowed", "hair_dark", "hair_brown", "hair_auburn", "hair_blond", "hair_grey", "skin_azure"}


def _linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def wear_family(name):
    if name in GLOWING or name.startswith(("gem_", "glow_")) or name == "accent":
        return "glow"
    if name in METALS:
        return "metal"
    if name in LEATHERS:
        return "leather"
    if name in ORGANIC:
        return "organic"
    return "cloth"


def worn(name):
    """Palette material whose base colour is multiplied by the 'wear' colour attribute."""
    key = name + "_w"
    mat = bpy.data.materials.get(key)
    if mat:
        return mat
    color, rough, metal = MATERIALS[name]
    mat = bpy.data.materials.new(key)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    # Wear values average ~0.85, so lift the base to keep the palette's mean colour.
    lifted = [min(1.0, _linear(c) / 0.85) for c in color]
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "wear"
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    mix.inputs[6].default_value = (*lifted, 1.0)
    nt.links.new(attr.outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if wear_family(name) == "glow":
        (bsdf.inputs.get("Emission Color") or bsdf.inputs["Emission"]).default_value = (*[_linear(c) for c in color], 1.0)
        bsdf.inputs["Emission Strength"].default_value = 3.0
    mat.diffuse_color = (*[_linear(c) for c in color], 1.0)
    return mat


def mesh_object(name, geo, mat, collection, parent=None):
    verts, faces, smooth = geo
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.polygons.foreach_set("use_smooth", smooth)
    me.validate()
    me.update()
    me.materials.append(worn(mat))
    obj = bpy.data.objects.new(name, me)
    collection.objects.link(obj)
    if parent:
        obj.parent = parent
    obj["palette"] = mat
    return obj


class Geo:
    """Collects (verts, faces, smooth) pieces into one mesh; normals face outward."""

    def __init__(self):
        self.p = Part("tmp", "steel")

    def add(self, geo, matrix=None):
        self.p.add(*geo, matrix)
        return self

    def out(self):
        return self.p.verts, self.p.faces, self.p.smooth


def apply_modifiers(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    keep = [m for m in obj.modifiers if m.type == "ARMATURE"]
    for m in keep:
        m.show_viewport = False
    dg.update()
    new = bpy.data.meshes.new_from_object(obj.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    old = obj.data
    obj.data = new
    for m in [m for m in obj.modifiers if m.type != "ARMATURE"]:
        obj.modifiers.remove(m)
    for m in keep:
        m.show_viewport = True
    if old.users == 0:
        bpy.data.meshes.remove(old)
    return obj


def finish(obj, bevel=0.0, angle=40.0, seed=None, weighted=True):
    """Bevel hard edges, weight normals toward big faces, bake the wear layer."""
    if bevel > 0:
        b = obj.modifiers.new("Bevel", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, 1, "ANGLE", math.radians(angle)
        b.harden_normals = False
    if weighted:
        w = obj.modifiers.new("Weighted", "WEIGHTED_NORMAL")
        w.keep_sharp, w.weight = True, 50
    if bevel > 0 or weighted:
        apply_modifiers(obj)
    bake_wear(obj, seed)
    return obj


def bake_wear(obj, seed=None):
    """Per-vertex wear colour: convex edges lighter, creases darker, plus soft grime."""
    me = obj.data
    fam = wear_family(obj.get("palette", me.materials[0].name[:-2] if me.materials else "steel"))
    edge_k, cav_k, grime_k = WEAR[fam]
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    rnd = random.Random(seed if seed is not None else hash(obj.name) & 0xFFFF)
    off = Vector((rnd.uniform(0, 50), rnd.uniform(0, 50), rnd.uniform(0, 50)))
    zs = [v.co.z for v in bm.verts] or [0.0]
    z0, z1 = min(zs), max(zs)
    values = []
    for v in bm.verts:
        n = v.normal
        curv, count = 0.0, 0
        for e in v.link_edges:
            d = e.other_vert(v).co - v.co
            if d.length > 1e-7:
                curv += n.dot(d.normalized())
                count += 1
        curv = curv / count if count else 0.0  # >0 concave (crease), <0 convex (edge)
        convex = max(0.0, -curv) * 2.2
        concave = max(0.0, curv) * 2.2
        grime = noise.noise((v.co + off) * 9.0) * 0.5 + noise.noise((v.co + off) * 31.0) * 0.25
        low = 1.0 - (v.co.z - z0) / (z1 - z0) if z1 > z0 else 0.0
        val = 0.85 + edge_k * min(convex, 1.0) - cav_k * min(concave, 1.0) - grime_k * (grime + 0.35 * low)
        values.append(max(0.35, min(1.0, val)))
    bm.free()
    attr = me.color_attributes.get("wear") or me.color_attributes.new("wear", "FLOAT_COLOR", "POINT")
    for i, val in enumerate(values):
        attr.data[i].color = (val, val, val, 1.0)
    me.color_attributes.active_color = attr
    return obj


def fresh_collection(name):
    col = bpy.data.collections.get(name)
    if col:
        for obj in list(col.all_objects):
            data = obj.data
            bpy.data.objects.remove(obj, do_unlink=True)
            if isinstance(data, bpy.types.Mesh) and data.users == 0:
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Armature) and data.users == 0:
                bpy.data.armatures.remove(data)
    else:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    return col


# --- UAL body -------------------------------------------------------------

def ual_reference():
    """(armature, mannequin) from UAL1_Standard.glb, imported once into a hidden collection."""
    col = bpy.data.collections.get(UAL_COLLECTION)
    if col and any(o.type == "ARMATURE" for o in col.objects):
        arm = next(o for o in col.objects if o.type == "ARMATURE")
        body = next(o for o in col.objects if o.type == "MESH" and o.parent == arm)
        return arm, body
    col = col or bpy.data.collections.new(UAL_COLLECTION)
    if col.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(col)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=UAL_GLB)
    for o in [o for o in bpy.data.objects if o not in before]:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        col.objects.link(o)
    return ual_reference()


class Body:
    """Measurements of the UAL mannequin (rest pose, metres, feet z=0, facing -Y)."""

    def __init__(self):
        from mathutils.bvhtree import BVHTree
        arm, body = ual_reference()
        self.arm = arm
        me = body.data
        self.co = [v.co.copy() for v in me.vertices]
        me.calc_loop_triangles()
        self.bvh = BVHTree.FromPolygons(self.co, [tuple(t.vertices) for t in me.loop_triangles])

    def bone(self, name, tail=False):
        b = self.arm.data.bones[name]
        return (b.tail_local if tail else b.head_local).copy()

    def centre(self, z):
        """Body axis at height z: torso centre above the hips, midway between the legs below."""
        if z >= 0.95:
            return Vector((0.0, self.bone("spine_02").y if z > 1.1 else self.bone("pelvis").y, z))
        return Vector((0.0, (self.bone("thigh_l").y + self.bone("calf_l").y) * 0.5, z))

    def ring(self, z, n=32, grow=0.0, xlim=0.22, centre=None, smooth=1, hull=None):
        """Closed loop of n points hugging the body's outline at height z.
        Torso heights cast from the axis outward (arms are ignored past xlim);
        below the hips (or hull=True) cast inward from outside, wrapping both legs."""
        c = Vector(centre) if centre is not None else self.centre(z)
        hull = z < 0.95 if hull is None else hull
        radii = []
        for k in range(n):
            a = (k + 0.5) / n * 2 * math.pi
            d = Vector((math.cos(a), math.sin(a), 0.0))
            r = 0.0
            if hull:
                hit = self.bvh.ray_cast(c + d * 1.0, -d, 1.0)
                r = 1.0 - hit[3] if hit[0] else 0.05
            else:
                hit = self.bvh.ray_cast(c, d, 0.6)
                r = hit[3] if hit[0] else 0.1
            if abs(c.x + d.x * r) > xlim:
                r = abs((xlim - abs(c.x)) / d.x) if abs(d.x) > 1e-4 else r
            radii.append(r)
        for _ in range(smooth):
            radii = [max(r, (radii[k - 1] + r * 2 + radii[(k + 1) % n]) / 4) for k, r in enumerate(radii)]
        out = []
        for k, r in enumerate(radii):
            a = (k + 0.5) / n * 2 * math.pi
            out.append(Vector((c.x + (r + grow) * math.cos(a), c.y + (r + grow) * math.sin(a), z)))
        return out

    def rings(self, zs, n=32, grow=0.0, **kw):
        return [self.ring(z, n, grow, **kw) for z in zs]


def open_loft(rings, smooth=True, closed=True):
    """Skin loops of equal size into an open tube (no caps). rings: list of point lists, bottom to top."""
    verts, faces = [], []
    n = len(rings[0])
    for r in rings:
        verts += [tuple(p) for p in r]
    for i in range(len(rings) - 1):
        for k in range(n if closed else n - 1):
            k2 = (k + 1) % n
            a, b = i * n + k, i * n + k2
            faces.append((a, b, b + n, a + n))
    return verts, faces, [smooth] * len(faces)


def solid(obj, thickness, offset=1.0):
    sol = obj.modifiers.new("Solidify", "SOLIDIFY")
    sol.thickness, sol.offset, sol.use_even_offset = thickness, offset, True
    return apply_modifiers(obj)


def clip(name):
    """UAL action by its Godot clip name ('Idle_Loop' -> action 'Idle_Loop_Armature')."""
    return bpy.data.actions.get(name + "_Armature") or bpy.data.actions[name]


class Character:
    """A new UAL-skinned character: its own copy of the UAL armature plus fitted parts.

    Body space: metres, feet on z=0, facing -Y, left side +X, T-pose rest.
    """

    def __init__(self, name, offset=(0.0, 0.0, 0.0)):
        self.name = name
        self.col = fresh_collection("CHR_" + name)
        ref_arm, ref_body = ual_reference()
        self.ref_body = ref_body
        self.rig = ref_arm.copy()
        self.rig.data = ref_arm.data.copy()
        self.rig.name = name + "_Rig"
        self.rig.animation_data_clear()
        self.col.objects.link(self.rig)
        self.offset = Vector(offset)
        self.parts = []
        me = ref_body.data
        self.names = {g.index: g.name for g in ref_body.vertex_groups}
        self.verts = me.vertices

    # Body measurements --------------------------------------------------
    def bone_head(self, b):
        return self.rig.data.bones[b].head_local.copy()

    def bone_tail(self, b):
        return self.rig.data.bones[b].tail_local.copy()

    def section(self, z, band=0.012, side=None):
        """Torso/leg extents at height z: (max |x|, front y, back y, centre x). side=+1/-1 limits to one half."""
        pts = [v.co for v in self.verts if abs(v.co.z - z) < band and (side is None or v.co.x * side > 0.02)
               and abs(v.co.x) < 0.3]
        xs = [p.x for p in pts]
        return max(abs(x) for x in xs), min(p.y for p in pts), max(p.y for p in pts), (min(xs) + max(xs)) * 0.5

    def weights(self, bones):
        wanted = set(bones)
        out = [0.0] * len(self.verts)
        for v in self.verts:
            for g in v.groups:
                if self.names[g.group] in wanted:
                    out[v.index] += g.weight
        return out

    # Parts ----------------------------------------------------------------
    def _skin(self, obj):
        mod = obj.modifiers.new("Armature", "ARMATURE")
        mod.object = self.rig
        obj.parent = self.rig
        self.parts.append(obj)
        return obj

    def body(self, mat="skin", keep=None, shrink=0.0, scale_fn=None):
        """A copy of the mannequin skin, optionally trimmed (keep(co)) and reshaped."""
        src = self.ref_body
        me = src.data.copy()
        me.name = self.name + "_Body"
        if keep or shrink or scale_fn:
            bm = bmesh.new()
            bm.from_mesh(me)
            if keep:
                bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep(v.co)], context="VERTS")
            for v in bm.verts:
                if scale_fn:
                    v.co = scale_fn(v.co.copy(), v.normal.copy())
                elif shrink:
                    v.co -= v.normal * shrink
            bm.to_mesh(me)
            bm.free()
        me.materials.clear()
        me.materials.append(worn(mat))
        obj = bpy.data.objects.new(self.name + "_Body", me)
        obj["palette"] = mat
        self.col.objects.link(obj)
        return self._skin(obj)

    def garment(self, name, bones, mat, offset, thickness, thresh=0.5, keep=lambda co: True, shape=None, decimate=1.0):
        """Shell cut from the mannequin where the bones' summed weight >= thresh, pushed out by offset.
        shape(co, normal) -> new co lets a garment flare or bulk up."""
        me = self.ref_body.data
        w = self.weights(bones)
        sel = [w[i] >= thresh and keep(me.vertices[i].co) for i in range(len(me.vertices))]
        faces = [p for p in me.polygons if all(sel[i] for i in p.vertices)]
        used = sorted({i for p in faces for i in p.vertices})
        remap = {old: new for new, old in enumerate(used)}
        coords = []
        for i in used:
            v = me.vertices[i]
            co = v.co + v.normal * offset
            coords.append(tuple(shape(co, v.normal) if shape else co))
        mesh = bpy.data.meshes.new(self.name + "_" + name)
        mesh.from_pydata(coords, [], [tuple(remap[i] for i in p.vertices) for p in faces])
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.update()
        mesh.materials.append(worn(mat))
        obj = bpy.data.objects.new(self.name + "_" + name, mesh)
        obj["palette"] = mat
        self.col.objects.link(obj)
        for new_i, old_i in enumerate(used):
            for g in me.vertices[old_i].groups:
                gname = self.names[g.group]
                vg = obj.vertex_groups.get(gname) or obj.vertex_groups.new(name=gname)
                vg.add([new_i], g.weight, "REPLACE")
        if decimate < 1.0:
            dec = obj.modifiers.new("Decimate", "DECIMATE")
            dec.ratio = decimate
        if thickness:
            sol = obj.modifiers.new("Solidify", "SOLIDIFY")
            sol.thickness, sol.offset = thickness, 1.0
        return self._skin(obj)

    def adopt(self, obj, bone=None):
        """Take a finished body-space mesh object into this character.
        bone=None: skin it with the nearest mannequin weights (cloth, cuirasses);
        bone='Head' etc.: rigid, follows that one bone (helmets, weapons, crystals)."""
        for c in list(obj.users_collection):
            c.objects.unlink(obj)
        self.col.objects.link(obj)
        obj.name = self.name + "_" + obj.name.split("_", 1)[-1] if not obj.name.startswith(self.name) else obj.name
        if bone:
            vg = obj.vertex_groups.new(name=bone)
            vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        else:
            self.transfer_weights(obj)
        return self._skin(obj)

    def transfer_weights(self, obj):
        src = self.ref_body
        for g in src.vertex_groups:
            if g.name not in obj.vertex_groups:
                obj.vertex_groups.new(name=g.name)
        dt = obj.modifiers.new("Weights", "DATA_TRANSFER")
        dt.object = src
        dt.use_vert_data = True
        dt.data_types_verts = {"VGROUP_WEIGHTS"}
        dt.vert_mapping = "POLYINTERP_NEAREST"
        dt.layers_vgroup_select_src = "ALL"
        dt.layers_vgroup_select_dst = "NAME"
        apply_modifiers(obj)
        return obj

    def finish_all(self):
        """Apply pending modifiers (decimate, solidify) and bake wear on parts that don't have it yet."""
        for obj in self.parts:
            if "wear" not in obj.data.color_attributes:
                apply_modifiers(obj)
                bake_wear(obj)

    def triangles(self):
        dg = bpy.context.evaluated_depsgraph_get()
        return sum(len(p.vertices) - 2 for o in self.parts for p in o.evaluated_get(dg).data.polygons)

    def export(self, path, clips):
        """clips: Godot clip names; '_Loop' suffix makes Godot loop it and strip the suffix."""
        self.rig.animation_data_create()
        ad = self.rig.animation_data
        for t in list(ad.nla_tracks):
            ad.nla_tracks.remove(t)
        for c in clips:
            act = clip(c)
            track = ad.nla_tracks.new()
            track.name = c
            track.strips.new(c, int(act.frame_range[0]), act)
        ad.action = None
        loc = self.rig.location.copy()
        self.rig.location = (0, 0, 0)
        for ob in bpy.context.view_layer.objects:
            ob.select_set(False)
        for c in self.rig.users_collection:  # a hidden collection makes the objects unselectable
            c.hide_viewport = False
        for ob in [self.rig] + list(self.rig.children_recursive):
            ob.hide_set(False)
            ob.select_set(True)
        bpy.context.view_layer.objects.active = self.rig
        os.makedirs(os.path.dirname(path), exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, use_active_scene=True, export_yup=True,
                                  export_apply=True, export_vertex_color="ACTIVE", export_animations=True,
                                  export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                                  export_optimize_animation_size=True, export_def_bones=False)
        self.rig.location = loc
        for t in list(ad.nla_tracks):
            t.mute = True
        ad.action = clip("Idle_Loop")
        return path


# --- review renders --------------------------------------------------------

REVIEW = "REVIEW_Stage"


def _stage(with_ref):
    col = bpy.data.collections.get(REVIEW)
    if col is None:
        col = bpy.data.collections.new(REVIEW)
        bpy.context.scene.collection.children.link(col)
        for name, energy, rot, size in (("Key", 4.0, (50, 0, -40), 2.5), ("Fill", 1.2, (60, 0, 130), 6.0), ("Rim", 3.0, (110, 0, 200), 2.0)):
            light = bpy.data.lights.new("REV_" + name, "SUN")
            light.energy, light.angle = energy, math.radians(size)
            ob = bpy.data.objects.new("REV_" + name, light)
            ob.rotation_euler = [math.radians(a) for a in rot]
            col.objects.link(ob)
        cam = bpy.data.objects.new("REV_Camera", bpy.data.cameras.new("REV_Camera"))
        col.objects.link(cam)
        ref = mesh_object("REV_Ref180", lathe([(0.0, 0.0), (0.05, 0.1), (0.25, 0.15), (1.55, 0.15), (1.75, 0.1), (1.8, 0.0)], 16), "wool_grey", col)
        ref.location = (-0.0, 0.0, 0.0)
    ref = bpy.data.objects["REV_Ref180"]
    ref.hide_render = not with_ref
    return col


def review(objects, path, views=((0, -1, 0.15), (1, -0.8, 0.35), (1, 0, 0.1), (0, 1, 0.2)), size=420, ref_offset=None, focus=None):
    """Render each view of the objects (and their children) with EEVEE and tile into one PNG.
    ref_offset: place a 1.8 m reference capsule there (scale check). focus: (centre, radius) override."""
    import numpy as np
    bpy.context.view_layer.update()  # matrix_world is stale right after a build moves roots
    col = _stage(ref_offset is not None)
    scene = bpy.context.scene
    cam = bpy.data.objects["REV_Camera"]
    ref = bpy.data.objects["REV_Ref180"]
    if ref_offset is not None:
        ref.location = ref_offset
    allobs = set()
    for o in objects:
        allobs.add(o)
        allobs.update(o.children_recursive)
    meshes = [o for o in allobs if o.type == "MESH"] + ([ref] if ref_offset is not None else [])
    hidden = []
    for o in scene.objects:
        if o not in allobs and o.name not in col.objects and not o.hide_render:
            o.hide_render = True
            hidden.append(o)
    if focus:
        centre, radius = Vector(focus[0]), focus[1]
    else:
        pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        centre, radius = (lo + hi) / 2, (hi - lo).length / 2
    old = (scene.camera, scene.render.engine, scene.render.resolution_x, scene.render.resolution_y, scene.render.filepath, scene.render.film_transparent)
    scene.camera = cam
    try:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.film_transparent = False
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    old_bg = tuple(bg.inputs["Color"].default_value), bg.inputs["Strength"].default_value
    bg.inputs["Color"].default_value = (0.18, 0.19, 0.21, 1.0)
    bg.inputs["Strength"].default_value = 0.6
    cam.data.lens = 50
    dist = radius / math.tan(cam.data.angle / 2) * 1.05
    tiles = []
    tmp = os.path.join(os.path.dirname(path), "_review_tile.png")
    for v in views:
        d = Vector(v).normalized()
        cam.location = centre + d * dist
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        cam.data.clip_end = dist * 4
        scene.render.filepath = tmp
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(tmp, check_existing=False)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(size, size, 4)
        tiles.append(px)
        bpy.data.images.remove(img)
    os.remove(tmp)
    sheet = np.concatenate(tiles, axis=1)
    out = bpy.data.images.new("review_sheet", sheet.shape[1], sheet.shape[0], alpha=True)
    out.pixels = sheet.ravel()
    out.filepath_raw, out.file_format = path, "PNG"
    out.save()
    bpy.data.images.remove(out)
    scene.camera, scene.render.engine, scene.render.resolution_x, scene.render.resolution_y, scene.render.filepath, scene.render.film_transparent = old
    bg.inputs["Color"].default_value, bg.inputs["Strength"].default_value = old_bg
    for o in hidden:
        o.hide_render = False
    return path


def export_static(root, path):
    """Export an empty-rooted static model (weapons, ground-drop armour)."""
    for ob in bpy.context.view_layer.objects:
        ob.select_set(False)
    root.select_set(True)
    for c in root.children_recursive:
        c.hide_set(False)
        c.select_set(True)
    bpy.context.view_layer.objects.active = root
    loc = root.location.copy()
    root.location = (0, 0, 0)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, use_active_scene=True, export_yup=True,
                              export_apply=True, export_vertex_color="ACTIVE", export_animations=False)
    root.location = loc
    return path
