"""Facet orcs: runt, grunt (two-handed axe), blade dancer (dual blades) and archer (bow).

Run in Blender through the MCP: set BUILD / EXPORT / REVIEW_DIR globals before exec.
Exports assets/models/characters/facet_orc_<key>.glb. One orc body (green hide, tusks, pointed
ears, heavy brow and jaw) dressed per role. The two-handed, off-hand and bow clips are baked here
from UAL clips plus IK (see bake_clips): UAL has none of its own.
"""
import math
import os
import bpy
from mathutils import Matrix, Vector, Quaternion

ROOT = r"S:\projects\Project Aether"
fk = globals().get("fk") or {}
if "Figure" not in fk:
    exec(open(os.path.join(ROOT, "tools", "blender", "facet_kit.py"), encoding="utf-8").read(), fk)
cr = {"fk": fk, "BUILD": []}
exec(open(os.path.join(ROOT, "tools", "blender", "facet_creatures.py"), encoding="utf-8").read(), cr)
ros = cr["ros"]
kit = fk["kit"]
lathe, prism, box, blade = kit["lathe"], kit["prism"], kit["box"], kit["blade"]
Surface, panel, armour, patch = fk["Surface"], fk["panel"], fk["armour"], fk["body_patch"]
crystal, shard_surface, front_y = cr["crystal"], cr["shard_surface"], cr["front_y"]
ring_patch, limb_patch, tabard, prop = ros["ring_patch"], ros["limb_patch"], ros["tabard"], ros["prop"]

BUILD = globals().get("BUILD", ["runt", "grunt", "blade", "archer"])
EXPORT = globals().get("EXPORT", False)
REVIEW_DIR = globals().get("REVIEW_DIR")
REVIEW_TAG = globals().get("REVIEW_TAG", "")
PAINTER = globals().get("PAINTER", "wc3")  # facet_texture painters; "legacy" for the old pass

kit["MATERIALS"].update({
    "skin_orc": ((0.26, 0.43, 0.32), 0.65, 0.0),
    "skin_orc_pale": ((0.50, 0.54, 0.29), 0.65, 0.0),
    "hide_orc": ((0.32, 0.25, 0.17), 0.85, 0.0),
    "wool_rust": ((0.62, 0.16, 0.065), 0.9, 0.0),
})
kit["ORGANIC"].update({"skin_orc", "skin_orc_pale", "hide_orc"})

GRIP_R = ros["GRIP_R"]
GRIP_L = Vector((-GRIP_R.x, GRIP_R.y, GRIP_R.z))
# left hand: the right hand's turn mirrored, so the edge leads the mirrored swing
FORWARD_L = Matrix.Rotation(math.radians(90), 4, "X")

# body sliders x the male_heroic head preset (brow 1.6, jaw 1.8 ...): a heavy brow ridge, broad
# flat nose, wide jaw; the tusks and ears are separate pieces
ORC = dict(fk["HEROIC"], chest=1.25, waist=1.12, hips=1.05, shoulders=1.32, upperarm=1.32, forearm=1.38, hand=1.45,
           thigh=1.2, calf=1.18, foot=1.2, head=1.02, neck=1.5, brow=2.8, jaw=2.45, chin=0.8, nose=2.4,
           cheekbones=1.35, lips=1.5)
EYES = (0.85, 0.5, 0.12)
LIPS = (0.24, 0.27, 0.18)


def orc_figure(name, sliders=None, skin="skin_orc", dress=()):
    fig = fk["Figure"](name, dict(ORC, **(sliders or {})), detail=0, head="male_heroic").build()
    fig.dress(list(dress), default=skin)
    atlas = fk["Atlas"](fig, 512, look=dict(skin=skin, hair=skin, hair_style="bald", eyes=EYES, brow_weight=1.6, lips=LIPS,
                                                painter=PAINTER))
    ch = fig.realise()
    atlas.body(ch)
    return fig, atlas, ch


def tusks_and_ears(ch, fig, atlas, skin, tusk=1.0):
    """Lower tusks jutting up past the lip, and short swept-back pointed ears."""
    c = ros["hm"]["head_frame"](fig)
    fy = front_y(fig, c.z - 0.04, c.z - 0.02, 0.04)
    items = []
    for s in (1, -1):
        base = Vector((s * 0.03, fy + 0.012, c.z - 0.035))
        tip = base + Vector((s * 0.019, -0.024, 0.057 * tusk))
        v, f = crystal(base, tip, 0.013, sides=6, waist=(0.15, 0.5))
        items.append((v, f, "Head"))
    armour(ch, fig, "Tusks", shard_surface(items), "bone", None, atlas=atlas, thick=0.0)
    items = []
    for s in (1, -1):
        base = c + Vector((s * 0.068, 0.045, 0.0))
        tip = base + Vector((s * 0.097, 0.075, 0.072))
        v, f = crystal(base, tip, 0.024, sides=4, waist=(0.2, 0.45), flat=0.3)
        items.append((v, f, "Head"))
    armour(ch, fig, "Ears", shard_surface(items), skin, None, atlas=atlas, thick=0.0)


def loincloth(fig, atlas, ch, mat, front=0.1, back=0.12, length=0.42):
    armour(ch, fig, "Loin", tabard(fig, front, length, point=0.05), mat, None, atlas=atlas, thick=0.004, back="same")
    armour(ch, fig, "LoinBack", tabard(fig, back, length + 0.05, front=False, point=0.03), mat, None, atlas=atlas,
           thick=0.004, back="same")


def strap(fig, side, width=0.05, off=0.028):
    """Diagonal chest strap from shoulder `side` (+1 left) to the opposite hip, front and back."""
    def pred(f):
        if f.tag != "torso":
            return False
        u = (f.c.z - 0.95) / 0.5  # 0 at the hip, 1 at the shoulder
        x = side * (-0.17 + 0.34 * u)
        return 0.0 <= u <= 1.05 and abs(f.c.x - x) < width + 0.03
    return patch(fig, pred, off)


def finish(ch, fig, atlas):
    atlas.paint(ch)
    ros["heal_cells"](atlas, ros["DOMES"] + ["Helm"])
    return ch, fig


# --- weapons (grip space: +Z tip, origin at the fist) -----------------------------------

def cleaver():
    """Crude one-handed chopping blade: a slab of iron, notched back, wrapped grip."""
    return {"iron": [prism([(-0.02, 0.06), (0.03, 0.06), (0.075, 0.1), (0.085, 0.52), (0.05, 0.6), (-0.02, 0.56),
                            (-0.03, 0.4), (-0.015, 0.36), (-0.03, 0.3), (-0.02, 0.06)], 0.009)],
            "rag": [lathe([(-0.1, 0.019), (0.07, 0.019)], 5, False)]}


def great_axe():
    """Two-handed war axe: long haft, broad crescent bit, back spike, rag-wrapped grips."""
    h = 0.62
    bit = prism([(0.02, h - 0.08), (0.08, h - 0.12), (0.2, h - 0.2), (0.27, h - 0.08), (0.29, h + 0.06), (0.26, h + 0.2),
                 (0.16, h + 0.17), (0.07, h + 0.1), (0.02, h + 0.08)], 0.016)
    spike = prism([(-0.02, h - 0.04), (-0.14, h + 0.0), (-0.02, h + 0.06)], 0.014)
    return {"iron": [bit, spike, lathe([(h + 0.1, 0.022), (h + 0.22, 0.0)], 4, False)],
            "wood": [lathe([(-0.3, 0.022), (h + 0.1, 0.02)], 6, False)],
            "rag": [lathe([(-0.12, 0.026), (0.08, 0.026)], 6, False), lathe([(-0.42, 0.026), (-0.26, 0.026)], 6, False)]}


def curved_blade():
    """Short curved chopping sword (one per hand)."""
    pts = [(0.0, 0.07), (0.035, 0.07)]
    for k in range(1, 7):
        z = 0.07 + 0.09 * k
        pts.append((0.035 + 0.012 * k + 0.004 * k * k, z))
    pts += [(0.2, 0.68), (0.13, 0.66)]
    for k in range(6, 0, -1):
        z = 0.07 + 0.09 * k
        pts.append((-0.0 + 0.004 * k * k, z - 0.02))
    return {"steel": [prism(pts, 0.006)],
            "iron": [box((0.13, 0.03, 0.02), (0.0, 0.0, 0.06))],
            "hide_orc": [lathe([(-0.06, 0.017), (0.05, 0.017)], 5, False)]}


def bow():
    """Recurve bow, built in world terms at the left fist: limbs along Z, belly toward the body."""
    limbs, string = [], []
    for s in (1, -1):
        pts = []
        for k in range(8):
            t = k / 7
            z = s * (0.05 + 0.62 * t)
            x = -0.2 * t * t + (0.06 * max(0.0, t - 0.82) / 0.18 if t > 0.82 else 0.0)
            pts.append(Vector((x, 0.0, z)))
        for a, b in zip(pts, pts[1:]):
            limbs.append(crystal(a, b, 0.018 * (1.0 - 0.5 * (abs(a.z) / 0.7)), sides=4, waist=(0.0, 1.0), flat=0.55))
        string.append(pts[-1])
    grip = crystal(Vector((0, 0, -0.07)), Vector((0, 0, 0.07)), 0.024, sides=5, waist=(0.0, 1.0))
    st = crystal(string[0], string[1], 0.003, sides=3, waist=(0.0, 1.0))
    return {"wood": limbs, "hide_orc": [grip], "linen": [st]}


def held(ch, fig, atlas, name, parts, side="r", turn=None):
    if side == "r":
        prop(ch, fig, atlas, name, parts, extra=turn)
    else:
        prop(ch, fig, atlas, name, parts, bone="hand_l", grip=GRIP_L, extra=turn)


def prop_l(ch, fig, atlas, name, parts):
    m = Matrix.Translation(GRIP_L) @ FORWARD_L
    for mat, meshes in parts.items():
        # "_l" suffix: shares the right-hand copy's gear cell
        armour(ch, fig, name + "_" + mat + "_l", ros["solid_surface"](meshes, m, "hand_l"), mat, None, atlas=atlas,
               thick=0.0)


def bow_prop(ch, fig, atlas):
    m = Matrix.Translation(GRIP_L + Vector((0.0, 0.0, 0.0)))
    for mat, items in bow().items():
        s = shard_surface([(v, f, "hand_l") for v, f in [([m @ p for p in v_], f_) for v_, f_ in items]])
        armour(ch, fig, "Bow_" + mat, s, mat, None, atlas=atlas, thick=0.0)


def quiver(fig):
    """Leather tube slung across the back, arrow fletchings out of the top over the right shoulder."""
    by = max(fig.m.co[i].y for i in fig.trows["ribs"][0]) + 0.06
    a, b = Vector((0.12, by, 0.98)), Vector((-0.1, by + 0.02, 1.5))
    tube = crystal(a, b, 0.05, sides=6, waist=(0.02, 0.98))
    w = {"spine_03": 0.6, "spine_02": 0.4}
    arrows = []
    for k in range(4):
        o = Vector(((k - 1.5) * 0.018, (k % 2) * 0.015, 0))
        top = b + (b - a).normalized() * (0.14 + 0.02 * (k % 2)) + o
        arrows.append((*crystal(b + o, top, 0.016, sides=3, waist=(0.4, 0.6), flat=0.25), w))
    return shard_surface([(*tube, w)]), shard_surface(arrows)


# --- archetypes --------------------------------------------------------------------------

def orc_runt():
    """Weak orc: wiry and stooped, rag loincloth and arm wraps, a crude cleaver."""
    sl = dict(chest=1.0, waist=0.9, shoulders=1.08, upperarm=1.0, forearm=1.12, hand=1.35, thigh=0.95, calf=0.98,
              neck=1.2, head=1.1)
    fig, atlas, ch = orc_figure("OrcRunt", sl, "skin_orc_pale", [
        ("rag", lambda f: f.tag.startswith("foot")),
    ])
    tusks_and_ears(ch, fig, atlas, "skin_orc_pale", tusk=0.7)
    kw = dict(atlas=atlas, thick=0.005)
    loincloth(fig, atlas, ch, "rag", 0.09, 0.1, 0.34)
    armour(ch, fig, "Belt", ring_patch(fig, ("pelvis",), 0.03), "hide_orc", None, **kw)
    for sfx, surf in limb_patch(fig, "arm", "wrist", 0.014).items():
        armour(ch, fig, "Wrap" + sfx, surf, "rag", None, **kw)
    armour(ch, fig, "Strap", strap(fig, -1, 0.035), "hide_orc", None, **kw)
    armour(ch, fig, "Scarf", ring_patch(fig, ("shoulder",), 0.024), "wool_rust", None, **kw)
    armour(ch, fig, "Scrap_r", fk["pauldron"](fig, -1, size=0.87, lames=0, n=7, rows=2)[0],
           "hide_orc", "iron", **kw)
    held(ch, fig, atlas, "Cleaver", cleaver())
    return finish(ch, fig, atlas)


def orc_grunt():
    """Grunt: huge, fur mantle, one iron pauldron and studded kilt, a two-handed war axe."""
    fig, atlas, ch = orc_figure("OrcGrunt", dict(chest=1.32, shoulders=1.4, upperarm=1.42, forearm=1.45, neck=1.6), "skin_orc", [
        ("hide_orc", lambda f: f.tag.startswith("foot")),
        ("hide_orc", lambda f: f.tag.startswith("leg") and f.c.z > 0.5),
    ])
    tusks_and_ears(ch, fig, atlas, "skin_orc", tusk=1.25)
    kw = dict(atlas=atlas, thick=0.007)
    armour(ch, fig, "Mantle", ring_patch(fig, ("shoulder", "armpit"), 0.05, scale=lambda co, n: 0.03 * max(0.0, n.z)),
           "fur_brown", None, **kw)
    armour(ch, fig, "Belt", ring_patch(fig, ("pelvis", "hip"), 0.04), "hide_orc", "iron", **kw)
    hz = fig.m.co[fig.trows["hip"][0][0]].z
    armour(ch, fig, "Kilt", panel(
        [Vector((0.17 * math.sin(a), 0.13 * -math.cos(a) + fig.mid_y, hz + 0.0)) for a in
         [math.radians(-160 + 32 * k) for k in range(11)]], 0.3, None, 2,
        lambda f, t: {"pelvis": 1 - 0.7 * f, "thigh_l": 0.35 * f * (1 + t), "thigh_r": 0.35 * f * (1 - t)},
        out=(0, -1, 0), flare=0.25, folds=0.015, hem=0.03), "wool_rust", "iron", atlas=atlas, thick=0.005, back="same")
    for i, surf in enumerate(fk["pauldron"](fig, 1, size=1.46, lames=2, n=8, rows=2)):
        armour(ch, fig, f"Pauldron{i}_l", surf, "blackened", "brass", **kw)
    for sfx, surf in limb_patch(fig, "arm", "wrist", 0.02).items():
        armour(ch, fig, "Bracer" + sfx, surf, "hide_orc", "iron", **kw)
    for sfx, surf in limb_patch(fig, "leg", "ankle", 0.02).items():
        armour(ch, fig, "Wrap" + sfx, surf, "rag", None, **kw)
    armour(ch, fig, "BellyPlate", ring_patch(fig, ("waist", "ribs"), 0.035), "blackened", "brass", **kw)
    held(ch, fig, atlas, "Axe", great_axe(), turn=Matrix.Translation((0, 0, -0.18)))
    return finish(ch, fig, atlas)


def orc_blade():
    """Blade dancer: lean and quick, bare-chested with crossed straps, rust sash, a curved blade in each hand."""
    sl = dict(chest=1.12, waist=0.95, shoulders=1.22, upperarm=1.2, forearm=1.26, hand=1.35, thigh=1.1, calf=1.1, neck=1.3)
    fig, atlas, ch = orc_figure("OrcBlade", sl, "skin_orc", [
        ("hide_orc", lambda f: f.tag.startswith("foot")),
        ("leather", lambda f: f.tag.startswith("leg") and f.c.z > 0.45),
    ])
    tusks_and_ears(ch, fig, atlas, "skin_orc", tusk=0.9)
    kw = dict(atlas=atlas, thick=0.005)
    armour(ch, fig, "Strap_l", strap(fig, 1, 0.03), "hide_orc", None, **kw)
    armour(ch, fig, "Strap_r", strap(fig, -1, 0.03, off=0.032), "hide_orc", None, **kw)
    armour(ch, fig, "Sash", ring_patch(fig, ("pelvis",), 0.032), "wool_rust", None, **kw)
    armour(ch, fig, "SashTail", tabard(fig, 0.083, 0.56, point=0.13), "wool_rust", None, atlas=atlas, thick=0.004, back="same")
    for sfx, surf in limb_patch(fig, "arm", "wrist", 0.014).items():
        armour(ch, fig, "Bracer" + sfx, surf, "leather", "iron", **kw)
    for sfx, surf in limb_patch(fig, "leg", "ankle", 0.016).items():
        armour(ch, fig, "Wrap" + sfx, surf, "rag", None, **kw)
    fk["add_hair"](ch, fig, atlas, "ponytail", colour="hair_dark")
    for side, suffix in ((1, "_l"), (-1, "_r")):
        guard = fk["pauldron"](fig, side, size=0.98, lames=0, n=8, rows=2)[0]
        armour(ch, fig, "Guard" + suffix, guard, "blackened", "brass", **kw)
    held(ch, fig, atlas, "Blade", curved_blade())
    prop_l(ch, fig, atlas, "Blade", curved_blade())
    return finish(ch, fig, atlas)


def orc_archer():
    """Archer: hide hood and jerkin, quiver on the back, a recurve bow in the left hand."""
    sl = dict(chest=1.15, shoulders=1.25, upperarm=1.25, forearm=1.3, neck=1.35)
    fig, atlas, ch = orc_figure("OrcArcher", sl, "skin_orc", [
        ("hide_orc", lambda f: f.tag.startswith("foot")),
        ("leather", lambda f: f.tag.startswith("leg") and f.c.z > 0.45),
    ])
    tusks_and_ears(ch, fig, atlas, "skin_orc", tusk=0.9)
    kw = dict(atlas=atlas, thick=0.006)
    armour(ch, fig, "Jerkin", ring_patch(fig, ("waist", "ribs", "bust", "armpit"), 0.022), "hide_orc", "leather", **kw)
    armour(ch, fig, "Belt", ring_patch(fig, ("pelvis",), 0.032), "leather", "iron", **kw)
    loincloth(fig, atlas, ch, "wool_rust", 0.09, 0.11, 0.38)
    armour(ch, fig, "Bracer_l", limb_patch(fig, "arm", "wrist", 0.016)["_l"], "leather", "iron", **kw)
    armour(ch, fig, "Hood", fk["hood"](fig, size=1.11, depth=1.1, peak=0.084), "wool_rust", None, atlas=atlas, thick=0.006,
           back="same")
    armour(ch, fig, "Capelet", ring_patch(fig, ("shoulder", "armpit"), 0.046), "fur_brown", "leather", **kw)
    armour(ch, fig, "BowStrap", strap(fig, 1, 0.036, off=0.038), "blackened", None, **kw)
    tube, arrows = quiver(fig)
    armour(ch, fig, "Quiver", tube, "leather", "iron", atlas=atlas, thick=0.0)
    armour(ch, fig, "Arrows", arrows, "linen", None, atlas=atlas, thick=0.0)
    bow_prop(ch, fig, atlas)
    return finish(ch, fig, atlas)


BUILDERS = {"runt": orc_runt, "grunt": orc_grunt, "blade": orc_blade, "archer": orc_archer}


# --- clips ---------------------------------------------------------------------------------
# Baked onto each orc rig from UAL clips (by bone name, so they play on any UAL rig):
#   TwoHand_*: the UAL clip with the left hand IK'd onto the haft above the right fist.
#   Sword_Attack_L / Sword_Idle_L: the right-handed clip mirrored onto the left side.
#   Dual_Attack: right swing then the mirrored left swing.
#   Bow_Shoot / Bow_Idle_Loop: side-on stance, bow arm out, right hand draws to the jaw and looses.

STD = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Hit_Chest", "Death01"]
CLIPS = {
    "runt": STD + ["Sword_Idle", "Sword_Attack", "Punch_Jab"],
    "grunt": STD + ["TwoHand_Idle_Loop", "TwoHand_Attack", "TwoHand_Walk_Loop", "TwoHand_Jog_Loop"],
    "blade": STD + ["Sword_Idle", "Sword_Attack", "Sword_Attack_L", "Dual_Attack"],
    "archer": STD + ["Bow_Idle_Loop", "Bow_Shoot"],
}


def _mirror_name(n):
    if n.endswith("_l"):
        return n[:-2] + "_r"
    if n.endswith("_r"):
        return n[:-2] + "_l"
    return n


def _sample(rig, act, frames):
    """{frame: {bone: matrix_basis}} for act sampled on rig."""
    ad = rig.animation_data or rig.animation_data_create()
    ad.action = act
    out = {}
    for fr in frames:
        bpy.context.scene.frame_set(fr)
        out[fr] = {pb.name: pb.matrix_basis.copy() for pb in rig.pose.bones}
    return out


def _sample_visual(rig, frames, before=None):
    """Evaluated (constraint-applied) pose per frame, as matrix_basis."""
    out = {}
    for fr in frames:
        bpy.context.scene.frame_set(fr)
        if before:
            before(fr)
        bpy.context.view_layer.update()
        pose = {}
        for pb in rig.pose.bones:
            pose[pb.name] = rig.convert_space(pose_bone=pb, matrix=pb.matrix, from_space="POSE", to_space="LOCAL")
        out[fr] = pose
    return out


def _write(name, poses, start=1):
    act = bpy.data.actions.get(name)
    if act:
        bpy.data.actions.remove(act)
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    curves = {}
    for i, fr in enumerate(sorted(poses)):
        for bone, m in poses[fr].items():
            loc, rot, scl = m.decompose()
            for path, vals in (("location", loc), ("rotation_quaternion", rot), ("scale", scl)):
                for k, v in enumerate(vals):
                    key = (bone, path, k)
                    fc = curves.get(key)
                    if fc is None:
                        fc = act.fcurves.new(f'pose.bones["{bone}"].{path}', index=k, action_group=bone)
                        curves[key] = fc
                    fc.keyframe_points.insert(start + i, v, options={"FAST"})
    return act


def _mirror_pose(pose):
    """X-mirror a {bone: basis} pose (UAL bones are symmetric: loc (-x, y, z), quat (w, x, -y, -z))."""
    out = {}
    for bone, m in pose.items():
        loc, rot, scl = m.decompose()
        loc = Vector((-loc.x, loc.y, loc.z))
        rot = Quaternion((rot.w, rot.x, -rot.y, -rot.z))
        out[_mirror_name(bone)] = Matrix.LocRotScale(loc, rot, scl)
    return out


def _frames(act):
    f0, f1 = act.frame_range
    return list(range(int(f0), int(f1) + 1))


def _ik(rig, bone, target, pole=None, chain=2, rotation=False):
    pb = rig.pose.bones[bone]
    c = pb.constraints.new("IK")
    c.name = "ORC_IK"
    c.target = target
    c.chain_count = chain
    c.use_rotation = rotation
    if pole is not None:
        c.pole_target = pole
        c.pole_angle = math.radians(-90)
    return c


def _clear_ik(rig):
    for pb in rig.pose.bones:
        for c in list(pb.constraints):
            if c.name.startswith("ORC_"):
                pb.constraints.remove(c)


def _empty(name, parent=None, bone=None, loc=(0, 0, 0)):
    ob = bpy.data.objects.get(name)
    if ob:
        bpy.data.objects.remove(ob)
    ob = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(ob)
    if parent is not None:
        ob.parent = parent
        if bone:
            ob.parent_type = "BONE"
            ob.parent_bone = bone
    ob.location = loc
    return ob


def bake_two_hand(rig, src, name, haft=0.3):
    """src clip with the left hand IK'd to the haft `haft` m above the right fist (grip +Z)."""
    # hand_r's tail sits at the fist end; the grip axis in hand_r space comes from the rest pose
    pb = rig.pose.bones["hand_r"]
    rest = rig.data.bones["hand_r"].matrix_local
    axis_world = (Matrix.Translation(GRIP_R) @ ros["FORWARD"] @ Matrix.Translation((0, 0, -0.18 + haft))).translation
    tail_parent = rest.inverted() @ axis_world  # in hand_r's rest frame (bone parent space = head)
    tgt = _empty("ORC_HaftTarget", rig, "hand_r")
    # BONE parenting is relative to the bone tail: shift by the bone length
    tgt.location = tail_parent - Vector((0, rig.data.bones["hand_r"].length, 0))
    pole = _empty("ORC_PoleL", rig, "spine_03", (0.6, 0.0, -0.5))
    _ik(rig, "lowerarm_l", tgt, pole, chain=2)
    act = fk["kit"]["clip"](src)
    rig.animation_data.action = act
    poses = _sample_visual(rig, _frames(act))
    _clear_ik(rig)
    for o in (tgt, pole):
        bpy.data.objects.remove(o)
    rig.animation_data.action = None
    return _write(name, poses)


def bake_mirror(rig, src, name):
    act = fk["kit"]["clip"](src)
    poses = _sample(rig, act, _frames(act))
    rig.animation_data.action = None
    return _write(name, {f: _mirror_pose(p) for f, p in poses.items()})


def bake_dual(rig, name):
    act = fk["kit"]["clip"]("Sword_Attack")
    fr = _frames(act)
    poses = _sample(rig, act, fr)
    rig.animation_data.action = None
    seq = {}
    for i, f in enumerate(fr):
        seq[i] = poses[f]
    for i, f in enumerate(fr[int(len(fr) * 0.15):]):  # the second swing starts from the first's follow-through
        seq[len(fr) + i] = _mirror_pose(poses[f])
    return _write(name, seq)


def bake_bow(rig, name, loop=False):
    """Bow stance from Idle_Loop: body turned left-side-on, bow arm out front at shoulder height,
    draw hand from the string to the jaw, hold, loose (hand flicks back), return."""
    base = fk["kit"]["clip"]("Idle_Loop")
    n = 60 if loop else 36
    src_frames = _frames(base)
    sh_l = rig.pose.bones["upperarm_l"].head
    jaw = rig.pose.bones["Head"].head + Vector((-0.02, -0.08, 0.02))
    bow_hand = Vector((0.08, -0.62, sh_l.z - 0.02))  # straight out ahead (the torso turn swings it left of centre)
    tl = _empty("ORC_BowHand", rig, None)
    tr = _empty("ORC_DrawHand", rig, None)
    pl = _empty("ORC_PoleL", rig, None, (0.6, 0.3, 0.6))
    pr = _empty("ORC_PoleR", rig, None, (-0.7, 0.3, 0.9))
    _ik(rig, "lowerarm_l", tl, pl, chain=2)
    _ik(rig, "lowerarm_r", tr, pr, chain=2)
    turn = math.radians(38)

    def at(fr):
        t = fr / (n - 1)
        if loop:
            draw = 0.0
            out = 0.55 + 0.03 * math.sin(2 * math.pi * t)
        else:
            # 0-.15 raise, .15-.45 draw, .45-.62 hold, .62-.68 loose, .68-1 recover
            out = min(1.0, t / 0.15) if t < 0.85 else max(0.55, 1 - (t - 0.85) / 0.15 * 0.45)
            draw = 0.0 if t < 0.15 else min(1.0, (t - 0.15) / 0.3) if t < 0.62 else max(0.0, 1 - (t - 0.62) / 0.06) * 1.0
        bh = sh_l.lerp(bow_hand, 0.35 + 0.65 * out) if out < 1 else bow_hand
        tl.location = bh
        string = bh + Vector((-0.12, 0.16, 0.0))
        tr.location = string.lerp(jaw, draw) + (Vector((-0.05, 0.08, 0.02)) if (not loop and 0.62 <= t < 0.75) else Vector())
        for b, k in (("spine_01", 0.3), ("spine_02", 0.35), ("spine_03", 0.35)):
            pb = rig.pose.bones[b]
            pb.rotation_mode = "QUATERNION"
        return out

    poses = {}
    for i in range(n):
        f = src_frames[i % len(src_frames)]
        bpy.context.scene.frame_set(f)
        rig.animation_data.action = base
        bpy.context.scene.frame_set(f)
        out = at(i)
        # torso turn layered on the idle pose: the left shoulder leads toward the target
        for b, k in (("spine_01", 0.3), ("spine_02", 0.35), ("spine_03", 0.35)):
            pb = rig.pose.bones[b]
            ax = rig.data.bones[b].matrix_local.to_3x3().inverted() @ Vector((0, 0, 1))
            pb.rotation_quaternion = pb.rotation_quaternion @ Quaternion(ax, -turn * k * max(0.5, out))
        rig.pose.bones["Head"].rotation_quaternion = rig.pose.bones["Head"].rotation_quaternion @ Quaternion(
            rig.data.bones["Head"].matrix_local.to_3x3().inverted() @ Vector((0, 0, 1)), turn * 0.9 * max(0.5, out))
        bpy.context.view_layer.update()
        poses[i] = {pb.name: rig.convert_space(pose_bone=pb, matrix=pb.matrix, from_space="POSE", to_space="LOCAL")
                    for pb in rig.pose.bones}
    rig.animation_data.action = None
    _clear_ik(rig)
    for o in (tl, tr, pl, pr):
        bpy.data.objects.remove(o)
    return _write(name, poses)


def bake_clips(ch, key):
    rig = ch.rig
    rig.animation_data_create()
    if key == "grunt":
        bake_two_hand(rig, "Sword_Idle", "TwoHand_Idle_Loop")
        bake_two_hand(rig, "Sword_Attack", "TwoHand_Attack")
        bake_two_hand(rig, "Walk_Loop", "TwoHand_Walk_Loop")
        bake_two_hand(rig, "Jog_Fwd_Loop", "TwoHand_Jog_Loop")
    elif key == "blade":
        bake_mirror(rig, "Sword_Attack", "Sword_Attack_L")
        bake_dual(rig, "Dual_Attack")
    elif key == "archer":
        bake_bow(rig, "Bow_Idle_Loop", loop=True)
        bake_bow(rig, "Bow_Shoot")
    for pb in rig.pose.bones:  # baking leaves the last frame's pose on the bones
        pb.matrix_basis = Matrix()


COMBAT_FAMILY = {"runt": "armed", "grunt": "twohand", "blade": "dual", "archer": "bow"}

def combat_clips(rig, key):
    """Pose-to-pose combat clips (keyframe_clips.humanoid_clips) for this build key, by family."""
    kc = {"ROOT": ROOT}
    exec(open(os.path.join(ROOT, "tools", "blender", "keyframe_clips.py"), encoding="utf-8").read(), kc)
    return kc["humanoid_clips"](rig, COMBAT_FAMILY[key]) if key in COMBAT_FAMILY else []


REVIEW_POSE = {"runt": ("Sword_Idle", 0.3), "grunt": ("TwoHand_Attack", 0.45), "blade": ("Dual_Attack", 0.3),
               "archer": ("Bow_Shoot", 0.55)}

built = {}
for key in BUILD:
    ch, fig = BUILDERS[key]()
    built[key] = ch
    ch.rig.location = (0, 0, 0)
    print(key, "parts", len(ch.parts), "tris", ch.triangles())
    bake_clips(ch, key)
    if REVIEW_DIR:
        tag = REVIEW_TAG + "orc_" + key
        fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + "_head.png"),
                     views=((0, -1, 0.05), (0.8, -1, 0.2), (1, 0, 0.05)), size=360,
                     focus=(Vector((0, -0.02, 1.64)), 0.3))
        clip_name, t = REVIEW_POSE[key]
        fk["pose"](ch, clip_name, t)
        fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + ".png"),
                     views=((0, -1, 0.1), (1, -1, 0.3), (1, 0, 0.05), (0, 1, 0.15)), size=420)
        ch.rig.animation_data.action = None
    if EXPORT:
        out = os.path.join(ROOT, "assets", "models", "characters", "facet_orc_" + key + ".glb")
        ch.export(out, CLIPS[key] + combat_clips(ch.rig, key))
        print("exported", out, os.path.getsize(out))
