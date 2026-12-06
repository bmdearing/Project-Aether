"""Original pose-to-pose combat clips for UAL-rigged characters (keyframe_clips.Keyframer).

WC3-style readability: a turned ready stance, anticipation before every action, a fast snap
into a strong key pose, a short overshoot, a hold, then an eased recovery. Everything stays in
place (the game moves the body). Poses are deltas on the UAL Idle_Loop's first frame, so the
arms start hanging, right hand holding the weapon (axes: see keyframe_clips.py). Note y on a
down-hanging arm: y+ swings its tip to -X (the right side), so a side raise is y+ on the right
arm and y- on the left.

Exec with globals RIG (armature object), KC (keyframe_clips namespace) and optional SUFFIX
(appended to action names, "_Armature" so hero_characters.export finds them like UAL clips).
Call build_actions() for {clip name: action}; the poses are module globals for previews.
"""
import bpy

KC = globals()["KC"]
RIG = globals()["RIG"]
SUFFIX = globals().get("SUFFIX", "_Armature")
merge, mix, scale, sym = KC["merge"], KC["mix"], KC["scale"], KC["sym"]

kf = KC["Keyframer"](RIG, bpy.data.actions["Idle_Loop_Armature"], 1)

# Every pose below except READY is READY plus a delta (merge sums the angles).
# --- the ready stance: left shoulder leads, staff hand back, knees soft, head on the target ---
LEGS_SOFT = sym({"thigh_l": (-14, 7, -10), "calf_l": (28, 0, 0), "foot_l": (-14, -7, 10)})
READY = merge(LEGS_SOFT, {
    "pelvis": {"rot": (0, 0, 28), "loc": (0, 0, -0.05)},
    "spine_01": (4, 0, 4), "spine_02": (4, 0, 0), "spine_03": (3, 0, -4),
    "neck_01": (0, 0, -12), "Head": (-4, 0, -14),
    "upperarm_l": (-38, -10, 0), "lowerarm_l": (-40, 0, 10),
    "upperarm_r": (-18, 6, 0), "lowerarm_r": (-38, 0, 0), "hand_r": (45, 0, 0),
})
kf.plant([("thigh" + s, "calf" + s, "foot" + s, False) for s in ("_l", "_r")], READY)
BREATH = {"spine_02": (-2, 0, 0), "spine_03": (-2, 0, 0), "upperarm_l": (-3, -2, 0), "upperarm_r": (-2, 2, 0),
          "pelvis": {"rot": (0, 0, 0), "loc": (0, 0, 0.008)}}
LUNGE = {"thigh_l": (-22, 0, 0), "calf_l": (26, 0, 0), "foot_l": (-4, 0, 0),
         "thigh_r": (16, 0, 0), "calf_r": (-10, 0, 0), "foot_r": (-6, 0, 0)}

# --- cast: coil back with the staff raised, then drive it at the target, free palm thrust out ---
CAST_COIL = merge(READY, {
    "pelvis": {"rot": (0, 0, 15), "loc": (0, 0.04, 0.02)},
    "spine_01": (-6, 0, 4), "spine_02": (-8, 0, 4), "neck_01": (-4, 0, -8), "Head": (-6, 0, -6),
    "upperarm_r": (-30, 80, 0), "lowerarm_r": (-60, 0, 0), "hand_r": (0, 0, 0),
    "upperarm_l": (20, 10, 0), "lowerarm_l": (-60, 0, -30),
})
CAST_RELEASE = merge(READY, LUNGE, {
    "pelvis": {"rot": (0, 0, -40), "loc": (0, -0.12, -0.04)},
    "spine_01": (6, 0, -6), "spine_02": (8, 0, -6), "spine_03": (4, 0, -6), "neck_01": (-4, 0, 25), "Head": (-4, 0, 25),
    "upperarm_r": (-107, 0, 0), "lowerarm_r": (28, 0, 0), "hand_r": (45, 0, 0),
    "upperarm_l": (-42, 0, 0), "lowerarm_l": (40, 0, 0), "hand_l": (-50, 0, 0),
})
CAST_OVER = merge(CAST_RELEASE, {"spine_02": (4, 0, -2), "upperarm_r": (-6, 0, 0), "upperarm_l": (-6, -4, 0)})

# --- attack: staff overhead and back, then a full-body downward chop ---
SWING_UP = merge(READY, {
    "pelvis": {"rot": (0, 0, 20), "loc": (0, 0.04, 0.02)},
    "spine_01": (-8, 0, 4), "spine_02": (-8, 0, 4), "neck_01": (-4, 0, -8), "Head": (-6, 0, -6),
    "upperarm_r": (-152, 20, 0), "lowerarm_r": (30, 0, 0), "hand_r": (45, 0, 0),
    "upperarm_l": (-30, 10, 0),
})
SWING_HIT = merge(READY, LUNGE, scale(LUNGE, 0.5), {
    "pelvis": {"rot": (0, 0, -45), "loc": (0, -0.15, -0.08)},
    "spine_01": (12, 0, -8), "spine_02": (14, 0, -8), "spine_03": (6, 0, -6), "neck_01": (-8, 0, 22), "Head": (-8, 0, 22),
    "upperarm_r": (-32, -10, 0), "lowerarm_r": (28, 0, 0), "hand_r": (20, 0, 0),
    "upperarm_l": (60, 20, 0), "lowerarm_l": (-20, 0, 0),
})
SWING_OVER = merge(SWING_HIT, {"spine_02": (5, 0, 0), "upperarm_r": (8, 0, 0), "hand_r": (-10, 0, 0)})

# --- hit: snapped back from the chest, head whipped, arms thrown forward and wide ---
HIT = merge(READY, {
    "pelvis": {"rot": (-12, 0, 10), "loc": (0, 0.13, 0.02)},
    "spine_01": (-16, 0, 0), "spine_02": (-18, 8, 0), "spine_03": (-10, 0, 0), "neck_01": (-12, 0, 6), "Head": (-25, 14, 0),
    "upperarm_l": (-35, -35, 0), "lowerarm_l": (30, 0, 0), "upperarm_r": (-30, 30, 0), "lowerarm_r": (30, 0, 0),
    "thigh_l": (10, 0, 0), "calf_l": (-10, 0, 0), "thigh_r": (14, 0, 0),
})

# --- stagger: knocked off balance, buckles forward over the gut, catches herself ---
STAGGER_HIT = merge(HIT, {"pelvis": {"rot": (0, 0, -6), "loc": (0, 0.04, 0.0)}, "Head": (-8, 0, 0)})
STAGGER_SAG = merge(READY, {
    "pelvis": {"rot": (8, 0, -6), "loc": (0, 0.06, -0.2)},
    "spine_01": (16, 0, 0), "spine_02": (18, -6, 0), "spine_03": (10, 0, 0), "neck_01": (10, 0, 0), "Head": (14, -6, 0),
    "upperarm_l": (-10, 10, 0), "lowerarm_l": (-50, 0, 0), "upperarm_r": (-4, -10, 0), "lowerarm_r": (-10, 0, 0),
    "thigh_l": (-40, 0, 0), "calf_l": (70, 0, 0), "foot_l": (-30, 0, 0),
    "thigh_r": (-30, 0, 0), "calf_r": (60, 0, 0), "foot_r": (-30, 0, 0),
})

# --- evade: a fast duck and lean back out of the blow (side-neutral; the game sways the body) ---
EVADE = merge(READY, {
    "pelvis": {"rot": (-6, 0, 10), "loc": (0, 0.1, -0.16)},
    "spine_01": (-12, 0, 0), "spine_02": (-14, 0, 0), "spine_03": (-8, 0, 0), "neck_01": (10, 0, 0), "Head": (14, 0, 0),
    "upperarm_l": (-50, -30, 0), "lowerarm_l": (-60, 0, 0), "upperarm_r": (-30, 20, 0), "lowerarm_r": (-50, 0, 0),
    "thigh_l": (-34, 0, 0), "calf_l": (56, 0, 0), "foot_l": (-22, 0, 0),
    "thigh_r": (-34, 0, 0), "calf_r": (56, 0, 0), "foot_r": (-22, 0, 0),
})

# --- parried: weapon knocked up and back, body thrown open and off balance ---
PARRIED = merge(READY, {
    "pelvis": {"rot": (-6, 0, 18), "loc": (0, 0.14, 0.02)},
    "spine_01": (-14, 0, 8), "spine_02": (-16, 0, 8), "spine_03": (-10, 0, 0), "neck_01": (-10, 0, -4), "Head": (-16, 0, 0),
    "upperarm_r": (-120, 40, 0), "lowerarm_r": (-10, 0, 0), "hand_r": (40, 0, 0),
    "upperarm_l": (40, -40, 0), "lowerarm_l": (20, 0, 0),
    "thigh_l": (10, 0, 0), "calf_l": (6, 0, 0), "foot_l": (10, 0, 0),
    "thigh_r": (14, 0, 0),
})

S = SUFFIX


def build_actions():
    return {
        "Ready_Idle_Loop": kf.clip("Ready_Idle_Loop", [
            (1, READY, "SINE"), (31, merge(READY, BREATH), "SINE"), (61, READY)], "Ready_Idle_Loop" + S),
        "Cast_Staff": kf.clip("Cast_Staff", [
            (1, READY, "SINE", "EASE_IN_OUT"), (11, CAST_COIL, "EXPO", "EASE_OUT"), (17, CAST_RELEASE, "BACK", "EASE_OUT"),
            (20, CAST_OVER, "SINE"), (28, mix(CAST_OVER, CAST_RELEASE, 0.5), "SINE", "EASE_IN_OUT"), (42, READY)],
            "Cast_Staff" + S),
        "Attack_Staff": kf.clip("Attack_Staff", [
            (1, READY, "SINE", "EASE_IN_OUT"), (10, SWING_UP, "EXPO", "EASE_IN"), (15, SWING_HIT, "BACK", "EASE_OUT"),
            (18, SWING_OVER, "SINE"), (24, mix(SWING_OVER, SWING_HIT, 0.6), "SINE", "EASE_IN_OUT"), (36, READY)],
            "Attack_Staff" + S),
        "Hit_Snap": kf.clip("Hit_Snap", [
            (1, READY, "EXPO", "EASE_OUT"), (4, HIT, "SINE"), (8, mix(HIT, READY, 0.15), "SINE", "EASE_IN_OUT"), (19, READY)],
            "Hit_Snap" + S),
        "Stagger_Buckle": kf.clip("Stagger_Buckle", [
            (1, READY, "EXPO", "EASE_OUT"), (4, STAGGER_HIT, "SINE", "EASE_IN_OUT"), (12, STAGGER_SAG, "SINE"),
            (24, mix(STAGGER_SAG, READY, 0.2), "SINE", "EASE_IN_OUT"), (40, READY)], "Stagger_Buckle" + S),
        "Evade_Duck": kf.clip("Evade_Duck", [
            (1, READY, "EXPO", "EASE_OUT"), (5, EVADE, "SINE"), (9, mix(EVADE, READY, 0.1), "SINE", "EASE_IN_OUT"),
            (18, READY)], "Evade_Duck" + S),
        "Parried": kf.clip("Parried", [
            (1, READY, "EXPO", "EASE_OUT"), (4, PARRIED, "SINE"), (12, mix(PARRIED, READY, 0.2), "SINE", "EASE_IN_OUT"),
            (30, READY)], "Parried" + S),
    }
