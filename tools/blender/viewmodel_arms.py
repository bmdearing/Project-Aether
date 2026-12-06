"""First-person arms: both arms of the Quaternius Superhero_Male base (CC0), cut at mid upper arm,
in a padded sleeve and leather bracers, plus finger poses for every way the player holds things.

Run in Blender through the MCP: set BUILD_ARMS / EXPORT / REVIEW_DIR globals before exec.
Exports assets/models/viewmodel/fp_arms.glb with one pose clip per hand shape (pose_<name>, a
single frame of finger rotations; the game reads the keys and drives the arms itself with IK).
Also writes fp_arms.json: the grip and palm frames of each hand in skeleton space (glTF axes).
"""
import json
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

ROOT = r"S:\projects\Project Aether"
HC = {"RUN": False, "__name__": "hero_characters"}
exec(open(os.path.join(ROOT, "tools", "blender", "hero_characters.py")).read(), HC)
HC["SCENE"] = "VM_Arms"

EXPORT = globals().get("EXPORT", False)
REVIEW_DIR = globals().get("REVIEW_DIR")
REVIEW_TAG = globals().get("REVIEW_TAG", "")
OUT = os.path.join(ROOT, "assets", "models", "viewmodel", "fp_arms.glb")

HC["MATS"].update({
    "hero_wool_slate": ((0.16, 0.18, 0.24), 0.9, 0.0, 0),
    "hero_leather_tan": ((0.30, 0.19, 0.11), 0.6, 0.0, 0),
    "hero_leather_dark": ((0.12, 0.075, 0.05), 0.55, 0.0, 0),
})
HC["SURFACES"].update({
    "hero_wool_slate": ("cloth", (0.16, 0.18, 0.24), 0.92, 0.0, 0.12, 0.16),
    "hero_leather_tan": ("leather", (0.30, 0.19, 0.11), 0.6, 0.0, 0.25, 0.3),
    "hero_leather_dark": ("leather", (0.12, 0.075, 0.05), 0.55, 0.0, 0.2, 0.25),
})

# Arm bands along |x| in the T-pose (shoulder joint 0.21, elbow 0.46, wrist 0.71).
CUT = 0.235         # mesh ends at the shoulder joint, always outside the view in game
SLEEVE_END = 0.60   # under the bracer
BRACER = (0.53, 0.685)
SKIN_FROM = 0.665   # skin hidden under sleeve and bracer is dropped

ARM_BONES = ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")

# Finger poses: per finger (spread deg, curl deg at joints 1, 2, 3); thumb: the direction each of
# its three bones points, body space (right hand, palm down, fingers along -x; the left hand
# mirrors x). None keeps the rest direction.
POSES = {
    "relaxed": {"index": (2, 12, 18, 10), "middle": (0, 16, 22, 12), "ring": (-2, 20, 26, 14),
                "pinky": (-5, 24, 30, 16), "thumb": (None, (-0.75, -0.25, -0.62), (-0.7, -0.1, -0.7))},
    "grip": {"index": (4, 62, 78, 40), "middle": (0, 70, 80, 42), "ring": (-3, 76, 80, 42),
             "pinky": (-8, 80, 80, 40), "thumb": ((-0.75, -0.2, -0.63), (-0.55, 0.6, -0.58), (-0.2, 0.95, -0.25))},
    "fist": {"index": (3, 88, 100, 60), "middle": (0, 92, 100, 60), "ring": (-3, 95, 100, 60),
             "pinky": (-7, 98, 100, 55), "thumb": ((-0.8, -0.2, -0.56), (-0.6, 0.65, -0.45), (-0.15, 0.98, -0.1))},
    "trigger": {"index": (6, 30, 35, 15), "middle": (0, 70, 80, 42), "ring": (-3, 76, 80, 42),
                "pinky": (-8, 80, 80, 40), "thumb": ((-0.75, -0.2, -0.63), (-0.6, 0.5, -0.62), (-0.3, 0.9, -0.3))},
    "cast": {"index": (12, 8, 14, 10), "middle": (2, 10, 16, 12), "ring": (-8, 14, 20, 14),
             "pinky": (-18, 18, 26, 16), "thumb": ((-0.8, -0.5, -0.33), (-0.85, -0.45, -0.25), (-0.9, -0.4, -0.15))},
    "hook": {"index": (3, 25, 85, 50), "middle": (0, 25, 85, 50), "ring": (-3, 50, 80, 40),
             "pinky": (-7, 60, 80, 40), "thumb": ((-0.8, -0.1, -0.6), (-0.6, 0.55, -0.58), (-0.3, 0.9, -0.3))},
    # support hand under a fore-end: fingers half closed up one side, thumb along the other
    "cradle": {"index": (4, 38, 42, 22), "middle": (0, 42, 46, 24), "ring": (-3, 48, 48, 24),
               "pinky": (-8, 54, 50, 24), "thumb": ((-0.6, -0.6, -0.5), (-0.35, -0.85, -0.4), (-0.2, -0.95, -0.25))},
}

# The handle the "grip" pose closes around, right hand, body space (T-pose). Its axis runs from
# the pinky side to the thumb side, tipped 15 degrees away from the wrist (ulnar grip).
GRIP_CENTRE = Vector((-0.785, 0.062, 1.418))
GRIP_AXIS = Vector((-0.26, -1.0, 0.0)).normalized()
GRIP_RADIUS = 0.017


def mirror_axis(a, side):
    return a if side == "r" else Vector((a.x, -a.y, -a.z))


def cut_band(ob, lo, hi):
    """Keep faces of ob whose centre has lo < |x| < hi, cut clean at both ends on both sides."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for s in (1, -1):
        for x in (lo, hi):
            if x is None:
                continue
            geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
            bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=Vector((s * x, 0, 0)),
                                   plane_no=Vector((1, 0, 0)))
    mw = ob.matrix_world
    kill = []
    for f in bm.faces:
        ax = abs((mw @ f.calc_center_median()).x)
        if ax < lo or (hi is not None and ax > hi):
            kill.append(f)
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.dissolve_degenerate(bm, dist=0.001, edges=bm.edges[:])
    bm.to_mesh(ob.data)
    bm.free()


def arm_w(w):
    return HC["wsum"](w, *ARM_BONES)


def build():
    h = HC["Hero"]("FPArms", "Superhero_Male")
    h.bvh()
    for o in list(h.parts):
        if o is not h.body:
            h.parts.remove(o)
            bpy.data.objects.remove(o, do_unlink=True)
    sleeve = HC["shell"](h, "FPArms_Sleeve", lambda c, w: CUT - 0.03 < abs(c.x) < SLEEVE_END + 0.03 and arm_w(w) > 0.5,
                         0.011, "hero_wool_slate", simplify=2)
    cut_band(sleeve, CUT, SLEEVE_END)
    bracer = HC["shell"](h, "FPArms_Bracer", lambda c, w: BRACER[0] - 0.03 < abs(c.x) < BRACER[1] + 0.03 and arm_w(w) > 0.5,
                         0.019, "hero_leather_tan", simplify=3)
    cut_band(bracer, *BRACER)
    add_trim(bracer, "hero_leather_dark")
    cut_band(h.body, SKIN_FROM, None)
    # keep only the arms: the hands' fingertips are the far end
    return h


def add_trim(ob, mat):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.normal_update()
    HC["trim_band"](bm, bm.verts.layers.deform.active, 0.012, 0.004)
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.materials.append(HC["material"](mat))


# --- finger poses --------------------------------------------------------------------------------

def _rest_axes(rig, bone):
    b = rig.data.bones[bone]
    m = rig.matrix_world.to_3x3() @ b.matrix_local.to_3x3()
    return m


def pose_quats(rig, name):
    """Local rotations for every finger bone of both hands in pose `name`."""
    spec = POSES[name]
    out = {}
    palm = Vector((0, 0, -1))
    for side in ("r", "l"):
        for finger in ("index", "middle", "ring", "pinky"):
            spread, *curls = spec[finger]
            for j in range(3):
                bone = "%s_%02d_%s" % (finger, j + 1, side)
                b = rig.data.bones[bone]
                rest = _rest_axes(rig, bone)
                d = (rest @ Vector((0, 1, 0))).normalized()
                curl_axis = d.cross(palm).normalized()
                q = Quaternion(rest.inverted() @ curl_axis, math.radians(curls[j]))
                if j == 0 and spread:
                    sp = palm if side == "r" else -palm
                    q = Quaternion(rest.inverted() @ sp, math.radians(spread)) @ q
                out[bone] = q
    return out


def aim_thumbs(rig, name):
    """Turn each thumb bone so it points along the pose's direction (mirrored for the left)."""
    to_arm = rig.matrix_world.to_3x3().inverted()
    for side in ("r", "l"):
        for j, d in enumerate(POSES[name]["thumb"]):
            if d is None:
                continue
            d = Vector(d).normalized()
            if side == "l":
                d.x = -d.x
            pb = rig.pose.bones["thumb_%02d_%s" % (j + 1, side)]
            cur = pb.matrix.to_3x3() @ Vector((0, 1, 0))
            rot = cur.rotation_difference(to_arm @ d).to_matrix().to_4x4()
            head = pb.matrix.translation.copy()
            m = rot @ pb.matrix
            m.translation = head
            pb.matrix = m
            bpy.context.view_layer.update()


def apply_pose(rig, name):
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
    for bone, q in pose_quats(rig, name).items():
        rig.pose.bones[bone].rotation_quaternion = q
    bpy.context.view_layer.update()
    aim_thumbs(rig, name)


def make_actions(rig):
    acts = []
    for name in POSES:
        act = bpy.data.actions.get("pose_" + name)
        if act:
            bpy.data.actions.remove(act)
        act = bpy.data.actions.new("pose_" + name)
        rig.animation_data_create()
        rig.animation_data.action = act
        apply_pose(rig, name)
        for pb in rig.pose.bones:
            if not pb.name.startswith(("thumb", "index", "middle", "ring", "pinky")):
                continue
            pb.keyframe_insert("rotation_quaternion", frame=1)
        acts.append(act)
    rig.animation_data.action = None
    return acts


# --- frames for the game ---------------------------------------------------------------------------

def to_gltf(v):
    return [v.x, v.z, -v.y]


def frames(rig):
    """Grip and palm frames per hand in skeleton space, glTF axes (x, z, -y). Grip: origin at the
    handle centre, y along the handle toward the thumb, z toward the wrist (WeaponModelLibrary's
    grip space). Palm: origin just off the palm, z out of the palm, y toward the fingertips."""
    out = {}
    inv = rig.matrix_world.inverted()
    for side in ("r", "l"):
        s = 1 if side == "r" else -1
        c = GRIP_CENTRE.copy()
        a = GRIP_AXIS.copy()
        if side == "l":
            c.x, a.x = -c.x, -a.x
        wrist = Vector((-0.706 * s, 0.065, 1.456))
        z = (wrist - c)
        z = (z - a * z.dot(a)).normalized()
        x = a.cross(z)
        palm_c = Vector((-0.78 * s, 0.062, 1.405))
        out[side] = {
            "grip": {"origin": to_gltf(inv @ c), "x": to_gltf(inv.to_3x3() @ x), "y": to_gltf(inv.to_3x3() @ a),
                     "z": to_gltf(inv.to_3x3() @ z)},
            "palm": {"origin": to_gltf(inv @ palm_c), "x": to_gltf(inv.to_3x3() @ Vector((0, s, 0))),
                     "y": to_gltf(inv.to_3x3() @ Vector((-s, 0, 0))), "z": to_gltf(inv.to_3x3() @ Vector((0, 0, -1)))},
        }
    return out


def handle_guide():
    me = bpy.data.meshes.new("FP_Handle")
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=GRIP_RADIUS, radius2=GRIP_RADIUS, depth=0.16)
    bm.to_mesh(me)
    bm.free()
    ob = HC["new_object"]("FP_Handle", me)
    ob.matrix_world = Matrix.Translation(GRIP_CENTRE) @ GRIP_AXIS.to_track_quat("Z", "X").to_matrix().to_4x4()
    m = bpy.data.materials.get("FP_HandleMat") or bpy.data.materials.new("FP_HandleMat")
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.5, 0.05, 0.05, 1)
    me.materials.append(m)
    return ob




# --- low-poly version: decimated, one painted atlas (tools/blender/lowpoly_bake.py) --------------

LOW_RATIOS = {"Body": 0.36, "Sleeve": 0.3, "Bracer": 0.4}


def build_low(h, size=1024):
    """Decimated copies of the hero arms, one atlas with colour, AO and a painted light baked in
    from the hero parts (WC3 style, no normal map). Returns a stand-in for h for export()."""
    bpy.app.driver_namespace["HK"] = HC
    LB = {"RUN": False, "__name__": "lowpoly_bake"}
    exec(open(os.path.join(ROOT, "tools", "blender", "lowpoly_bake.py")).read(), LB)
    rig = h.rig
    rig.data.pose_position = "REST"
    for o in [o for o in bpy.data.objects if o.name.startswith("Lo_")]:
        bpy.data.objects.remove(o, do_unlink=True)
    srcs = [h.body] + [o for o in h.parts if o is not h.body]
    low_parts = []
    for o in srcs:
        key = o.name.split("_")[-1]
        c = LB["copy_part"](o.name, "Lo_" + key)
        for m in list(c.modifiers):
            c.modifiers.remove(m)
        low_parts.append(LB["decimate"](c, LOW_RATIOS.get(key, 0.4)))
    mat = bpy.data.materials.get("fp_arms_lo") or bpy.data.materials.new("fp_arms_lo")
    mat.use_nodes = True
    low = LB["join"](low_parts, "Lo_FPArms", mat)
    LB["_only_selected"]([low])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004, area_weight=0.0)
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin=0.005)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth()
    groups = [([i], [o.name], 0.015) for i, o in enumerate(srcs)]
    maps = LB["bake_low"](low, groups, size * 2)
    paint_lacing(maps, part=len(srcs) - 1, lin=LB["srgb_to_lin"])
    LB["finish_material"](low, LB["compose"](maps, light=LOW_LIGHT), "fp_arms_lo_atlas", size)
    rig.data.pose_position = "POSE"
    for o in srcs:
        o.hide_set(True)
        o.hide_render = True
    lo = LB["Low"](rig, [low])
    print("low arms tris", lo.triangles())
    return lo


def paint_lacing(maps, part, lin):
    """Criss-cross lacing down the inside of each bracer (palm side), painted into the albedo."""
    import numpy as np
    pos, n = maps["pos"], maps["normal"] * 2 - 1
    m = (maps["part"] == part) & (n[..., 2] < -0.35)
    along = np.abs(pos[..., 0]) - BRACER[0]
    across = pos[..., 1] - LACE_Y
    inside = m & (along > 0.022) & (along < BRACER[1] - BRACER[0] - 0.022)
    col = maps["color"]
    seam = inside & (np.abs(across) < 0.0035)
    col[seam] *= 0.3
    wave = np.abs(((along / 0.022) % 1.0) * 2 - 1) * 2 - 1  # -1..1 zigzag
    for sgn in (1, -1):
        lace = inside & (np.abs(across - sgn * wave * 0.011) < 0.0022) & (np.abs(across) < 0.012)
        col[lace] = lin((0.62, 0.5, 0.33))
    for k in range(1, 8):  # eyelets either side of the seam
        x = 0.022 * k
        for sgn in (1, -1):
            hole = inside & (np.hypot(along - x, across - sgn * 0.011) < 0.0026)
            col[hole] = lin((0.08, 0.06, 0.05))


LACE_Y = 0.064  # the forearm's centre line in y (T-pose)

# T-pose, palms down: mostly onto the backs of the hands and the tops of the forearms
LOW_LIGHT = (0.1, -0.35, 0.93)


def export(h, path):
    rig = h.rig
    acts = make_actions(rig)
    ad = rig.animation_data
    for t in list(ad.nla_tracks):
        ad.nla_tracks.remove(t)
    for act in acts:
        tr = ad.nla_tracks.new()
        tr.name = act.name
        tr.strips.new(act.name, 1, act)
    ad.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
    for ob in bpy.context.view_layer.objects:
        ob.select_set(False)
    for ob in [rig] + h.parts:
        ob.hide_set(False)
        ob.select_set(True)
    bpy.context.view_layer.objects.active = rig
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, use_active_scene=True,
                              export_yup=True, export_apply=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                              export_def_bones=False, export_image_format="AUTO")
    data = {"source": "tools/blender/viewmodel_arms.py", "poses": list(POSES), "hands": frames(rig),
            "armature_matrix": [list(r) for r in rig.matrix_world]}
    with open(os.path.splitext(path)[0] + ".json", "w") as f:
        json.dump(data, f, indent=1)
    for t in list(ad.nla_tracks):
        t.mute = True
    return path


if globals().get("RUN", True):
    HC["fresh_scene"]()
    hero = build()
    print("parts", [o.name for o in hero.parts], "tris", hero.triangles())
    hero = build_low(hero)
    if REVIEW_DIR:
        apply_pose(hero.rig, "grip")
        HC["review"](hero, os.path.join(REVIEW_DIR, REVIEW_TAG + "fp_arms.png"),
                     [(0, -1, 0.2), (0, 0, 1), (0, 0, -1), (-1, -0.3, 0.3)], (-0.6, 0.06, 1.44), 0.33, size=(1600, 500))
    if EXPORT:
        print("exported", export(hero, OUT))
