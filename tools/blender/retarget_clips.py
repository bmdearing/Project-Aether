"""Retarget another rig's clips onto a UAL-skeleton character, in Blender.

Same idea as tools/mdx_pipeline/mdx_retarget.js: each mapped bone takes the source bone's
world-space rotation change from the source's reference pose (first frame of its idle) and
applies it to the target's reference pose (first frame of its idle), so the source idle plays
as the target's own idle. The pelvis also follows the source pelvis' movement, scaled by the hip
height ratio. Unmapped bones (twist, leaf, face) keep the target's reference pose.
Only the posed frames of the source are used, so a source with a degenerate bind pose (MDX
imports, every bone at the origin) works.

Usage (Blender, through the MCP): exec with globals SRC (armature object), SRC_SCENE, TGT (UAL
rig object), TGT_SCENE, CLIPS {new action name: source action name}, MAP (target bone -> source
bone; default JAINA_MAP), SRC_REF / TGT_REF (action names of the two idles), HIP (target / source height; needed for
MDX imports, whose pelvis sits near the origin), YAW (radians from source to target facing; 0 when
both face -Y, also needed for MDX imports).
Writes one action per clip on the target, named as the CLIPS keys.
"""
import bpy
from mathutils import Matrix, Quaternion, Vector

FINGERS = {"index": "ind_finger", "middle": "mid_finger", "ring": "rng_finger", "pinky": "pnk_finger", "thumb": "tmb"}

# UAL bone -> Reforged human rig bone (Jaina, Dreadlord Jaina and other Reforged humans)
JAINA_MAP = {
    "pelvis": "pelvis_bind_jnt", "spine_01": "spine_02_bind_jnt", "spine_02": "spine_03_bind_jnt",
    "spine_03": "bone_chest", "neck_01": "neck_bind_jnt", "Head": "bone_head",
}
for s, S in (("l", "L"), ("r", "R")):
    JAINA_MAP.update({
        "clavicle_" + s: S + "_shoulder_bind_jnt", "upperarm_" + s: S + "_upr_arm_bind_jnt",
        "lowerarm_" + s: S + "_lwr_arm_bind_jnt", "hand_" + s: "bone_hand_" + ("left" if s == "l" else "right"),
        "thigh_" + s: S + "_leg_01_bind_jnt", "calf_" + s: S + "_leg_02_bind_jnt",
        "foot_" + s: "bone_leg_" + ("left" if s == "l" else "right"), "ball_" + s: S + "_leg_04_bind_jnt",
    })
    for ual, rf in FINGERS.items():
        for k in (1, 2, 3):
            JAINA_MAP["%s_%02d_%s" % (ual, k, s)] = "%s_%s_%02d_bind_jnt" % (S, rf, k)


def _scene(sc):
    bpy.context.window.scene = sc


def _clean(m):
    loc, rot, _ = m.decompose()
    return loc, rot


def sample(arm, scene, action, frames, bones):
    """World (location, rotation) of the given pose bones at each frame."""
    _scene(scene)
    arm.animation_data_create()
    arm.animation_data.action = action
    out = []
    for f in frames:
        scene.frame_set(int(f), subframe=f - int(f))
        out.append({b: _clean(arm.matrix_world @ arm.pose.bones[b].matrix) for b in bones})
    return out


def frames_of(action, fps_step=1.0):
    f0, f1 = action.frame_range
    n = max(1, int(round((f1 - f0) / fps_step)))
    return [f0 + (f1 - f0) * i / n for i in range(n + 1)]


def facing(pose, left, right):
    """Yaw of the left-minus-right shoulder vector."""
    d = pose[left][0] - pose[right][0]
    return Vector((d.x, d.y)).angle_signed(Vector((1, 0)))


def retarget(src, src_scene, tgt, tgt_scene, clips, bone_map, src_ref, tgt_ref, hip=None, yaw=None):
    mapped = {t: s for t, s in bone_map.items() if t in tgt.data.bones and s in src.data.bones}
    src_bones = sorted(set(mapped.values()))
    sref = sample(src, src_scene, bpy.data.actions[src_ref], [bpy.data.actions[src_ref].frame_range[0]], src_bones)[0]
    _scene(tgt_scene)
    tgt.animation_data_create()
    tgt.animation_data.action = bpy.data.actions[tgt_ref]
    tgt_scene.frame_set(int(bpy.data.actions[tgt_ref].frame_range[0]))
    bones = [b for b in tgt.data.bones]  # parents before children
    order = []
    seen = set()

    def visit(b):
        if b.name in seen:
            return
        if b.parent:
            visit(b.parent)
        seen.add(b.name)
        order.append(b)
    for b in bones:
        visit(b)
    basis_ref = {b.name: tgt.pose.bones[b.name].matrix_basis.copy() for b in order}
    tref = {b.name: _clean(tgt.pose.bones[b.name].matrix) for b in order}  # rig is at the origin
    # source -> target change of basis: a yaw that lines up the shoulders
    if yaw is None:  # from bone positions; MDX imports need it passed in (their pose positions lack pivots)
        yaw = facing({k: tref[k] for k in ("clavicle_l", "clavicle_r")}, "clavicle_l", "clavicle_r") - \
            facing({"l": sref[mapped["clavicle_l"]], "r": sref[mapped["clavicle_r"]]}, "l", "r")
    C = Quaternion((0, 0, 1), yaw)
    if hip is None:  # MDX imports keep pivots out of the pose, so pass the height ratio for those
        hip = tref["pelvis"][0].z / max(sref[mapped["pelvis"]][0].z, 1e-4)
    made = []
    for name, sact in clips.items():
        act = bpy.data.actions[sact]
        frames = frames_of(act)
        samples = sample(src, src_scene, act, frames, src_bones)
        _scene(tgt_scene)
        new = bpy.data.actions.get(name)
        if new:
            bpy.data.actions.remove(new)
        new = bpy.data.actions.new(name)
        tgt.animation_data.action = new
        f0 = frames[0]
        for f, pose in zip(frames, samples):
            world = {}
            for b in order:
                n = b.name
                rel = (b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local
                parent = world[b.parent.name] if b.parent else Matrix.Identity(4)
                m = parent @ rel @ basis_ref[n]
                if n in mapped:
                    s = mapped[n]
                    d = pose[s][1] @ sref[s][1].inverted()
                    q = (C @ d @ C.inverted()) @ tref[n][1]
                    loc = m.to_translation()
                    if n == "pelvis":
                        loc = tref[n][0] + C @ (pose[s][0] - sref[s][0]) * hip
                    m = Matrix.Translation(loc) @ q.to_matrix().to_4x4()
                world[n] = m
                pb = tgt.pose.bones[n]
                pb.matrix_basis = (parent @ rel).inverted() @ m
                pb.keyframe_insert("rotation_quaternion", frame=f - f0 + 1, group=n)
                if n == "pelvis":
                    pb.keyframe_insert("location", frame=f - f0 + 1, group=n)
        made.append(name)
    tgt.animation_data.action = None
    return made


if globals().get("RUN", True):
    made = retarget(SRC, SRC_SCENE, TGT, TGT_SCENE, CLIPS, globals().get("MAP", JAINA_MAP),
                    globals().get("SRC_REF"), globals().get("TGT_REF"), globals().get("HIP"),
                    globals().get("YAW"))
    print("retargeted", made)
