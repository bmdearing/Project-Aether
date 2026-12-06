"""Original pose-to-pose combat clips for UAL-rigged characters (keyframe_clips.Keyframer).

WC3-style readability: a turned ready stance, anticipation before every action, a fast snap
into a strong key pose, a short overshoot, a hold, then an eased recovery. Everything stays in
place (the game moves the body); feet are planted by IK. Poses are deltas on a base clip's
first frame (axes: see keyframe_clips.py). On a down-hanging arm y+ swings its tip to -X (the
right side), so a side raise is y+ on the right arm and y- on the left.

Families (FAMILY global) differ in base clip, ready stance and attack; the reactions are shared:
    staff    Aurelia: staff in hand_r. Ready_Idle_Loop, Cast_Staff, Attack_Staff
    armed    one-hand weapon in hand_r (Sword_Idle base). Ready_Idle_Loop, Slash_1H
    brawler  unarmed, claws/fists. Ready_Idle_Loop, Claw_Swipe
    caster   empty-handed spellcaster. Ready_Idle_Loop, Cast_Palm
    twohand, dual, bow   orcs: their own baked idles and attacks; reactions only, arms damped
Every family gets Hit_Snap, Stagger_Buckle, Evade_Duck and Parried.

Exec with globals RIG (armature object), KC (keyframe_clips namespace), FAMILY and optional
SUFFIX (appended to action names, "_Armature" so the exporters find them like UAL clips) and
BASE_ACTION (the base clip's action, when it isn't named like a UAL clip).
Call build_actions() for {clip name: action}; the poses are module globals for previews.
"""
import bpy

KC = globals()["KC"]
RIG = globals()["RIG"]
FAMILY = globals().get("FAMILY", "staff")
SUFFIX = globals().get("SUFFIX", "_Armature")
merge, mix, scale, sym = KC["merge"], KC["mix"], KC["scale"], KC["sym"]

BASES = {"staff": "Idle_Loop", "armed": "Sword_Idle", "brawler": "Idle_Loop", "caster": "Idle_Loop",
         "twohand": "TwoHand_Idle_Loop", "dual": "Sword_Idle", "bow": "Bow_Idle_Loop"}
_base = BASES[FAMILY]
kf = KC["Keyframer"](RIG, globals().get("BASE_ACTION") or bpy.data.actions.get(_base + "_Armature")
                     or bpy.data.actions[_base], 1)
# a two-handed grip or a drawn bow can't take the reactions' full arm throws
ARM_K = {"twohand": 0.3, "bow": 0.3, "dual": 0.7}.get(FAMILY, 1.0)

LEGS_SOFT = sym({"thigh_l": (-14, 7, -10), "calf_l": (28, 0, 0), "foot_l": (-14, -7, 10)})
LUNGE = {"thigh_l": (-22, 0, 0), "calf_l": (26, 0, 0), "foot_l": (-4, 0, 0),
         "thigh_r": (16, 0, 0), "calf_r": (-10, 0, 0), "foot_r": (-6, 0, 0)}
BREATH = {"spine_02": (-2, 0, 0), "spine_03": (-2, 0, 0), "upperarm_l": (-3, -2, 0), "upperarm_r": (-2, 2, 0),
          "pelvis": {"rot": (0, 0, 0), "loc": (0, 0, 0.008)}}

# --- ready stances (every other pose is READY plus a delta; merge sums the angles) ---
if FAMILY == "staff":
    # left shoulder leads, staff hand back, knees soft, head on the target
    READY = merge(LEGS_SOFT, {
        "pelvis": {"rot": (0, 0, 28), "loc": (0, 0, -0.05)},
        "spine_01": (4, 0, 4), "spine_02": (4, 0, 0), "spine_03": (3, 0, -4),
        "neck_01": (0, 0, -12), "Head": (-4, 0, -14),
        "upperarm_l": (-38, -10, 0), "lowerarm_l": (-40, 0, 10),
        "upperarm_r": (-18, 6, 0), "lowerarm_r": (-38, 0, 0), "hand_r": (45, 0, 0),
    })
elif FAMILY == "armed":
    # the sword guard, turned a little more, off hand up as a guard
    READY = merge(scale(LEGS_SOFT, 0.5), {
        "pelvis": {"rot": (0, 0, 16), "loc": (0, 0, -0.03)}, "spine_02": (4, 0, 0),
        "neck_01": (0, 0, -8), "Head": (-4, 0, -8), "upperarm_l": (-20, -6, 0), "lowerarm_l": (-30, 0, 0),
    })
elif FAMILY == "brawler":
    # hunched forward, deep knees, both claws out at the target, eyes up
    READY = merge(scale(LEGS_SOFT, 1.5), {
        "pelvis": {"rot": (6, 0, 0), "loc": (0, 0, -0.1)},
        "spine_01": (8, 0, 0), "spine_02": (10, 0, 0), "spine_03": (6, 0, 0), "neck_01": (-10, 0, 0), "Head": (-16, 0, 0),
        "upperarm_l": (-45, -22, 0), "lowerarm_l": (-45, 0, 0), "hand_l": (-20, 0, 0),
        "upperarm_r": (-45, 22, 0), "lowerarm_r": (-45, 0, 0), "hand_r": (-20, 0, 0),
    })
elif FAMILY == "caster":
    # turned, hands raised before the chest, gathering
    READY = merge(LEGS_SOFT, {
        "pelvis": {"rot": (0, 0, 16), "loc": (0, 0, -0.04)}, "spine_02": (3, 0, 0),
        "neck_01": (0, 0, -8), "Head": (-4, 0, -8),
        "upperarm_l": (-38, -14, 0), "lowerarm_l": (-70, 0, -25), "hand_l": (-20, 0, 0),
        "upperarm_r": (-38, 14, 0), "lowerarm_r": (-70, 0, 25), "hand_r": (-20, 0, 0),
    })
else:
    READY = {}
kf.plant([("thigh" + s, "calf" + s, "foot" + s, False) for s in ("_l", "_r")], READY)

ARMS = ("clavicle", "upperarm", "lowerarm", "hand")


def react(delta):
    """READY plus a reaction delta, its arm throws damped by ARM_K."""
    if ARM_K == 1.0:
        return merge(READY, delta)
    d = {b: (scale({b: v}, ARM_K)[b] if b.split("_")[0] in ARMS else v) for b, v in delta.items()}
    return merge(READY, d)


# --- staff (Aurelia): coil and drive the staff at the target / overhead chop ---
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

# --- armed: weapon cocked high over the right shoulder, then a diagonal cut down across the body ---
SLASH_WIND = merge(READY, {
    "pelvis": {"rot": (0, 0, 22), "loc": (0, 0.05, 0.02)},
    "spine_01": (-6, 0, 6), "spine_02": (-8, 0, 6), "neck_01": (-4, 0, -10), "Head": (-4, 0, -8),
    "upperarm_r": {"aim": (-0.55, 0.15, 0.82)}, "lowerarm_r": {"aim": (0.15, 0.55, 0.82)},
    "upperarm_l": (-30, -10, 0), "lowerarm_l": (-20, 0, 0),
})
SLASH_HIT = merge(READY, LUNGE, {
    "pelvis": {"rot": (0, 0, -42), "loc": (0, -0.14, -0.07)},
    "spine_01": (10, 0, -8), "spine_02": (14, 0, -10), "spine_03": (6, 0, -6), "neck_01": (-8, 0, 20), "Head": (-8, 0, 18),
    "upperarm_r": {"aim": (0.3, -0.75, -0.55)}, "lowerarm_r": {"aim": (0.35, -0.8, -0.45)},
    "upperarm_l": (45, 20, 0), "lowerarm_l": (-10, 0, 0),
})
SLASH_OVER = merge(SLASH_HIT, {"spine_02": (4, 0, -4), "upperarm_r": (8, 0, 8), "lowerarm_r": (10, 0, 0)})

# --- brawler: both claws flung up and back, then a raking lunge down ---
CLAW_WIND = merge(READY, {
    "pelvis": {"rot": (-8, 0, 0), "loc": (0, 0.06, 0.04)},
    "spine_01": (-10, 0, 0), "spine_02": (-12, 0, 0), "spine_03": (-6, 0, 0), "neck_01": (6, 0, 0), "Head": (4, 0, 0),
    "upperarm_l": (-110, -20, 0), "lowerarm_l": (40, 0, 0), "upperarm_r": (-110, 20, 0), "lowerarm_r": (40, 0, 0),
})
CLAW_HIT = merge(READY, LUNGE, {
    "pelvis": {"rot": (10, 0, 0), "loc": (0, -0.2, -0.08)},
    "spine_01": (10, 0, 0), "spine_02": (14, 0, 0), "spine_03": (8, 0, 0), "neck_01": (-12, 0, 0), "Head": (-10, 0, 0),
    "upperarm_l": {"aim": (0.3, -0.6, -0.75)}, "lowerarm_l": {"aim": (0.1, -0.45, -0.9)}, "hand_l": (20, 0, 0),
    "upperarm_r": {"aim": (-0.3, -0.6, -0.75)}, "lowerarm_r": {"aim": (-0.1, -0.45, -0.9)}, "hand_r": (20, 0, 0),
})
CLAW_OVER = merge(CLAW_HIT, {"spine_02": (5, 0, 0), "upperarm_l": (8, 0, 0), "upperarm_r": (8, 0, 0)})

# --- caster: hands gathered high, then both palms thrust at the target ---
PALM_WIND = merge(READY, {
    "pelvis": {"rot": (-4, 0, 10), "loc": (0, 0.04, 0.03)},
    "spine_01": (-8, 0, 0), "spine_02": (-10, 0, 0), "spine_03": (-6, 0, 0), "neck_01": (-6, 0, 0), "Head": (-8, 0, 0),
    "upperarm_l": (-100, -10, 0), "lowerarm_l": (40, 0, 20), "upperarm_r": (-100, 10, 0), "lowerarm_r": (40, 0, -20),
})
PALM_HIT = merge(READY, LUNGE, {
    "pelvis": {"rot": (4, 0, -24), "loc": (0, -0.12, -0.05)},
    "spine_01": (6, 0, -6), "spine_02": (10, 0, -6), "spine_03": (4, 0, 0), "neck_01": (-6, 0, 12), "Head": (-6, 0, 10),
    "upperarm_l": {"aim": (0.2, -0.97, 0.1)}, "lowerarm_l": {"aim": (0.05, -1, 0.12)}, "hand_l": (-60, 0, 0),
    "upperarm_r": {"aim": (-0.2, -0.97, 0.1)}, "lowerarm_r": {"aim": (-0.05, -1, 0.12)}, "hand_r": (-60, 0, 0),
})
PALM_OVER = merge(PALM_HIT, {"spine_02": (4, 0, 0), "upperarm_l": (-6, 0, 0), "upperarm_r": (-6, 0, 0)})

# --- shared reactions ---
# hit: snapped back from the chest, head whipped, arms thrown forward and wide
HIT = react({
    "pelvis": {"rot": (-12, 0, 10), "loc": (0, 0.13, 0.02)},
    "spine_01": (-16, 0, 0), "spine_02": (-18, 8, 0), "spine_03": (-10, 0, 0), "neck_01": (-12, 0, 6), "Head": (-25, 14, 0),
    "upperarm_l": (-35, -35, 0), "lowerarm_l": (30, 0, 0), "upperarm_r": (-30, 30, 0), "lowerarm_r": (30, 0, 0),
    "thigh_l": (10, 0, 0), "calf_l": (-10, 0, 0), "thigh_r": (14, 0, 0),
})
# stagger: knocked off balance, buckles forward over the gut, catches itself
STAGGER_HIT = merge(HIT, {"pelvis": {"rot": (0, 0, -6), "loc": (0, 0.04, 0.0)}, "Head": (-8, 0, 0)})
STAGGER_SAG = react({
    "pelvis": {"rot": (8, 0, -6), "loc": (0, 0.06, -0.2)},
    "spine_01": (16, 0, 0), "spine_02": (18, -6, 0), "spine_03": (10, 0, 0), "neck_01": (10, 0, 0), "Head": (14, -6, 0),
    "upperarm_l": (-10, 10, 0), "lowerarm_l": (-50, 0, 0), "upperarm_r": (-4, -10, 0), "lowerarm_r": (-10, 0, 0),
    "thigh_l": (-40, 0, 0), "calf_l": (70, 0, 0), "foot_l": (-30, 0, 0),
    "thigh_r": (-30, 0, 0), "calf_r": (60, 0, 0), "foot_r": (-30, 0, 0),
})
# evade: a fast duck and lean back out of the blow (side-neutral; the game sways the body)
EVADE = react({
    "pelvis": {"rot": (-6, 0, 10), "loc": (0, 0.1, -0.16)},
    "spine_01": (-12, 0, 0), "spine_02": (-14, 0, 0), "spine_03": (-8, 0, 0), "neck_01": (10, 0, 0), "Head": (14, 0, 0),
    "upperarm_l": (-50, -30, 0), "lowerarm_l": (-60, 0, 0), "upperarm_r": (-30, 20, 0), "lowerarm_r": (-50, 0, 0),
    "thigh_l": (-34, 0, 0), "calf_l": (56, 0, 0), "foot_l": (-22, 0, 0),
    "thigh_r": (-34, 0, 0), "calf_r": (56, 0, 0), "foot_r": (-22, 0, 0),
})
# parried: weapon knocked up and back, body thrown open and off balance
PARRIED = react({
    "pelvis": {"rot": (-6, 0, 18), "loc": (0, 0.14, 0.02)},
    "spine_01": (-14, 0, 8), "spine_02": (-16, 0, 8), "spine_03": (-10, 0, 0), "neck_01": (-10, 0, -4), "Head": (-16, 0, 0),
    "upperarm_r": (-120, 40, 0), "lowerarm_r": (-10, 0, 0), "hand_r": (40, 0, 0),
    "upperarm_l": (40, -40, 0), "lowerarm_l": (20, 0, 0),
    "thigh_l": (10, 0, 0), "calf_l": (6, 0, 0), "foot_l": (10, 0, 0),
    "thigh_r": (14, 0, 0),
})

S = SUFFIX


def _strike(name, wind, hit, over, wind_f=10, hit_f=15, end=36):
    """Anticipation, snap, overshoot, hold, recovery; the blow lands on hit_f."""
    return kf.clip(name, [
        (1, READY, "SINE", "EASE_IN_OUT"), (wind_f, wind, "EXPO", "EASE_IN"), (hit_f, hit, "BACK", "EASE_OUT"),
        (hit_f + 3, over, "SINE"), (hit_f + 9, mix(over, hit, 0.6), "SINE", "EASE_IN_OUT"), (end, READY)], name + S)


def build_actions():
    acts = {}
    if FAMILY not in ("twohand", "dual", "bow"):
        acts["Ready_Idle_Loop"] = kf.clip("Ready_Idle_Loop", [
            (1, READY, "SINE"), (31, merge(READY, BREATH), "SINE"), (61, READY)], "Ready_Idle_Loop" + S)
    if FAMILY == "staff":
        acts["Cast_Staff"] = kf.clip("Cast_Staff", [
            (1, READY, "SINE", "EASE_IN_OUT"), (11, CAST_COIL, "EXPO", "EASE_OUT"), (17, CAST_RELEASE, "BACK", "EASE_OUT"),
            (20, CAST_OVER, "SINE"), (28, mix(CAST_OVER, CAST_RELEASE, 0.5), "SINE", "EASE_IN_OUT"), (42, READY)],
            "Cast_Staff" + S)
        acts["Attack_Staff"] = _strike("Attack_Staff", SWING_UP, SWING_HIT, SWING_OVER)
    elif FAMILY == "armed":
        acts["Slash_1H"] = _strike("Slash_1H", SLASH_WIND, SLASH_HIT, SLASH_OVER, 9, 13, 32)
    elif FAMILY == "brawler":
        acts["Claw_Swipe"] = _strike("Claw_Swipe", CLAW_WIND, CLAW_HIT, CLAW_OVER, 10, 14, 34)
    elif FAMILY == "caster":
        acts["Cast_Palm"] = _strike("Cast_Palm", PALM_WIND, PALM_HIT, PALM_OVER, 12, 17, 40)
    acts["Hit_Snap"] = kf.clip("Hit_Snap", [
        (1, READY, "EXPO", "EASE_OUT"), (4, HIT, "SINE"), (8, mix(HIT, READY, 0.15), "SINE", "EASE_IN_OUT"), (19, READY)],
        "Hit_Snap" + S)
    acts["Stagger_Buckle"] = kf.clip("Stagger_Buckle", [
        (1, READY, "EXPO", "EASE_OUT"), (4, STAGGER_HIT, "SINE", "EASE_IN_OUT"), (12, STAGGER_SAG, "SINE"),
        (24, mix(STAGGER_SAG, READY, 0.2), "SINE", "EASE_IN_OUT"), (40, READY)], "Stagger_Buckle" + S)
    acts["Evade_Duck"] = kf.clip("Evade_Duck", [
        (1, READY, "EXPO", "EASE_OUT"), (5, EVADE, "SINE"), (9, mix(EVADE, READY, 0.1), "SINE", "EASE_IN_OUT"),
        (18, READY)], "Evade_Duck" + S)
    acts["Parried"] = kf.clip("Parried", [
        (1, READY, "EXPO", "EASE_OUT"), (4, PARRIED, "SINE"), (12, mix(PARRIED, READY, 0.2), "SINE", "EASE_IN_OUT"),
        (30, READY)], "Parried" + S)
    return acts
