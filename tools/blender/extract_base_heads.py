"""Extract base heads from Blender Studio's CC0 "Human Base Meshes" bundle into tools/blender/data/heads/.

Run in Blender (exec with BUNDLE set to the bundle's .blend). Each head is saved as an .npz with the
skin (multires evaluated LEVEL steps below full, cut below the neck, centred on x = 0), its eye
shells, and landmarks measured on the centre-line profile (see measure()). facet_head.base_head()
loads these; the bundle itself is not needed after extraction.
Bundle: https://www.blender.org/download/demo/asset-bundles/human-base-meshes/ (CC0).
"""
import os
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

BUNDLE = globals().get("BUNDLE")
OUT = os.path.join(r"S:\projects\Project Aether\tools\blender", "data", "heads")
# key: (collection, skin object, eye objects, multires levels below the top)
SOURCES = {
    "neutral": ("Head (Sculpting) - Realistic", "GEO-head_sculpting_realistic",
                ("GEO-head_sculpting_realistic.sclera.L", "GEO-head_sculpting_realistic.sclera.R"), 0),
    "male": ("Body Male - Realistic", "GEO-body_male_realistic",
             ("GEO-body_male_realistic.eye.L", "GEO-body_male_realistic.eye.R"), 2),
    "female": ("Body Female - Realistic", "GEO-body_female_realistic",
               ("GEO-body_female_realistic.eye.L", "GEO-body_female_realistic.eye.R"), 2),
}


def _arrays(me):
    co = np.zeros(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co)
    vi = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", vi)
    lt = np.zeros(len(me.polygons), np.int32); me.polygons.foreach_get("loop_total", lt)
    return co.reshape(-1, 3), vi, lt.astype(np.int8)


def _local_extrema(zs, ys, start, step, kind):
    """Walk the profile from index start in direction step; return the first local min/max of y."""
    i = start + step
    while 0 < i < len(ys) - 1:
        a, b, c = ys[i - 1], ys[i], ys[i + 1]
        if kind == "max" and b >= a and b >= c:
            return i
        if kind == "min" and b <= a and b <= c:
            return i
        i += step
    return i


def measure(skin_me, eye_centre):
    """Landmark heights (z) and the head axis from the centre-line profile. Front is -Y."""
    bm = bmesh.new(); bm.from_mesh(skin_me)
    bvh = BVHTree.FromBMesh(bm)
    co = np.array([v.co[:] for v in bm.verts]); bm.free()
    crown = float(co[:, 2].max())
    ez = eye_centre.z
    zs = np.arange(ez - 0.16, crown, 0.001)
    ys = []
    for z in zs:
        h = bvh.ray_cast(Vector((0, -0.5, z)), Vector((0, 1, 0)))
        ys.append(h[0].y if h[0] else 0.0)
    ys = np.array(ys)
    # smooth 3 mm so lip lines are found, not mesh noise
    ys = np.convolve(np.pad(ys, 1, mode="edge"), np.ones(3) / 3, mode="valid")
    band = (zs > ez - 0.08) & (zs < ez - 0.01)
    tip = int(np.argmin(np.where(band, ys, 9)))
    subnasal = _local_extrema(zs, ys, tip, -1, "max")
    upper = _local_extrema(zs, ys, subnasal, -1, "min")
    mouth = _local_extrema(zs, ys, upper, -1, "max")
    lower = _local_extrema(zs, ys, mouth, -1, "min")
    crease = _local_extrema(zs, ys, lower, -1, "max")
    chin = _local_extrema(zs, ys, crease, -1, "min")
    i = chin
    while i > 0 and ys[i] < ys[chin] + 0.03:
        i -= 1
    under = i
    band = (zs > ez + 0.005) & (zs < ez + 0.05)
    brow = int(np.argmin(np.where(band, ys, 9)))
    back = bvh.ray_cast(Vector((0, 0.5, ez)), Vector((0, -1, 0)))[0].y
    front = bvh.ray_cast(Vector((0, -0.5, ez)), Vector((0, 1, 0)))[0].y
    yc = 0.5 * (front + back)
    L = dict(under=zs[under], chin=zs[chin], lower=zs[lower], mouth=zs[mouth], upper=zs[upper],
             subnasal=zs[subnasal], tip=zs[tip], eye=ez, brow=zs[brow], crown=crown, yc=yc,
             eye_x=abs(eye_centre.x), eye_y=eye_centre.y)
    return {k: float(v) for k, v in L.items()}


def extract(key):
    col_name, skin_name, eye_names, down = SOURCES[key]
    with bpy.data.libraries.load(BUNDLE, link=False) as (src, dst):
        dst.collections = [col_name]
    col = dst.collections[0]
    bpy.context.scene.collection.children.link(col)
    try:
        skin = bpy.data.objects[skin_name] if skin_name in col.all_objects else \
            next(o for o in col.all_objects if o.name.startswith(skin_name) and o.type == "MESH" and ".eye" not in o.name
                 and ".sclera" not in o.name and ".iris" not in o.name)
        for m in skin.modifiers:
            if m.type == "MULTIRES":
                m.levels = max(0, m.total_levels - down)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        eyes = [next(o for o in col.all_objects if o.name.startswith(n)) for n in eye_names]
        ecs = [sum((e.matrix_world @ Vector(b) for b in e.bound_box), Vector()) / 8 for e in eyes]
        xc = 0.5 * (ecs[0].x + ecs[1].x)
        shift = Matrix.Translation((-xc, 0, 0))
        me = bpy.data.meshes.new_from_object(skin.evaluated_get(dg))
        me.transform(shift @ skin.matrix_world)
        ec = shift @ ecs[0]
        bm = bmesh.new(); bm.from_mesh(me)
        cut = ec.z - 0.2
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if min(v.co.z for v in f.verts) < cut], context="FACES")
        bm.to_mesh(me); bm.free()
        L = measure(me, ec)
        arrs = {}
        arrs["skin_co"], arrs["skin_vi"], arrs["skin_lt"] = _arrays(me)
        bpy.data.meshes.remove(me)
        for side, e in zip("LR", eyes):
            em = bpy.data.meshes.new_from_object(e.evaluated_get(dg))
            em.transform(shift @ e.matrix_world)
            arrs["eye%s_co" % side], arrs["eye%s_vi" % side], arrs["eye%s_lt" % side] = _arrays(em)
            bpy.data.meshes.remove(em)
        for k, v in L.items():
            arrs["L_" + k] = np.float64(v)
        os.makedirs(OUT, exist_ok=True)
        np.savez_compressed(os.path.join(OUT, key + ".npz"), **arrs)
        print(key, len(arrs["skin_co"]), "verts", {k: round(v, 4) for k, v in L.items()})
    finally:
        for o in list(col.all_objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.collections.remove(col)


if BUNDLE:
    for k in globals().get("KEYS", list(SOURCES)):
        extract(k)


def extract_bodies():
    """Realistic male and female bodies (shared topology) at the multires base level, with their sculpt
    face sets (region labels: torso, arms, hands, legs, feet...), to data/bodies.npz."""
    names = {"male": ("Body Male - Realistic", "GEO-body_male_realistic"),
             "female": ("Body Female - Realistic", "GEO-body_female_realistic")}
    arrs = {}
    for key, (col_name, obj_name) in names.items():
        with bpy.data.libraries.load(BUNDLE, link=False) as (src, dst):
            dst.objects = [obj_name]
        ob = dst.objects[0]
        me = ob.data
        co, vi, lt = _arrays(me)
        arrs[key + "_co"] = co
        if "vi" not in arrs:
            fs = np.zeros(len(me.polygons), np.int32)
            me.attributes[".sculpt_face_set"].data.foreach_get("value", fs)
            arrs["vi"], arrs["lt"], arrs["face_set"] = vi, lt, fs.astype(np.int16)
        else:
            # same faces over the same vertices (each face may start its loop at a different corner)
            a = [sorted(s) for s in np.split(vi, np.cumsum(lt)[:-1])]
            b = [sorted(s) for s in np.split(arrs["vi"], np.cumsum(arrs["lt"])[:-1])]
            assert a == b, "bodies must share topology"
        bpy.data.objects.remove(ob, do_unlink=True)
    out = os.path.join(os.path.dirname(OUT), "bodies.npz")
    np.savez_compressed(out, **arrs)
    print("bodies", len(arrs["male_co"]), "verts", os.path.getsize(out), "bytes")


if BUNDLE and globals().get("BODIES"):
    extract_bodies()
