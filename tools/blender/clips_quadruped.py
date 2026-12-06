"""Original pose-to-pose combat clips for facet quadrupeds (keyframe_clips.Keyframer on the rest
pose). Readable at a distance: big head and body moves, a coiled anticipation before the bite, a
snap, a hold, an eased recovery. Everything stays in place (the game moves the body).

Axes (body faces -Y, left +X): x+ pitches a bone's tip down/forward-under (nose down; a leg's
foot back), y+ rolls toward the left side, z+ turns left. Jaw open is x+.

Exec with globals KC (keyframe_clips namespace), RIG, PREFIX (action name prefix) and SIZE
(metres scale, 1 = dire wolf). Call build_actions() for {clip name: action}.
"""
KC = globals()["KC"]
RIG = globals()["RIG"]
PREFIX = globals().get("PREFIX", "")
SIZE = globals().get("SIZE", 1.0)
merge, mix, scale, sym = KC["merge"], KC["mix"], KC["scale"], KC["sym"]

kf = KC["Keyframer"](RIG, None)


def loc(x, y, z):
    return (x * SIZE, y * SIZE, z * SIZE)


def legs(front=(0, 0, 0), hind=(0, 0, 0)):
    """Both front legs (upperarm, lowerarm, hand x) and both hind legs (thigh, calf, foot x)."""
    out = {}
    for s in ("_l", "_r"):
        for b, v in zip(("upperarm", "lowerarm", "hand"), front):
            out[b + s] = (v, 0, 0)
        for b, v in zip(("thigh", "calf", "foot"), hind):
            out[b + s] = (v, 0, 0)
    return out


# --- ready: weight forward, head low and level at the target, tail out ---
READY = merge(legs((-6, 10, -4), (-8, 12, -4)), {
    "root": {"rot": (0, 0, 0), "loc": loc(0, 0, -0.03)},
    "spine_01": (-3, 0, 0), "neck_01": (14, 0, 0), "Head": (-10, 0, 0), "jaw": (6, 0, 0),
    "tail_01": (-12, 0, 0), "tail_02": (6, 0, 0),
})
BREATH = {"spine_02": (-3, 0, 0), "neck_01": (-3, 0, 0), "Head": (2, 0, 0), "jaw": (4, 0, 0)}
kf.plant([(u + s, l + s, e + s, True) for s in ("_l", "_r")
          for u, l, e in (("upperarm", "lowerarm", "hand"), ("thigh", "calf", "foot"))], READY)
FRONT = ["hand_l", "hand_r"]

LOOK_L = {"neck_01": (0, 0, 10), "Head": (0, 4, 6), "tail_02": (0, 0, 12), "tail_03": (0, 0, 14)}
LOOK_R = {"neck_01": (0, 0, -10), "Head": (0, -4, -6), "tail_02": (0, 0, -12), "tail_03": (0, 0, -14)}

# --- bite: coil back on the haunches, head drawn back, then lunge with jaws wide and snap shut ---
BITE_COIL = merge(READY, legs((14, -10, 6), (-22, 30, -10)), {
    "root": {"rot": (-8, 0, 0), "loc": loc(0, 0.1, -0.1)},
    "spine_01": (-6, 0, 0), "spine_02": (-6, 0, 0), "neck_01": (-28, 0, 0), "Head": (14, 0, 0), "jaw": (16, 0, 0),
    "tail_01": (-14, 0, 0),
})
BITE_REACH = merge(READY, legs((-40, 26, -8), (26, -14, 0)), {
    "root": {"rot": (-6, 0, 0), "loc": loc(0, -0.42, -0.02)},
    "spine_01": (4, 0, 0), "spine_02": (6, 0, 0), "neck_01": (30, 0, 0), "Head": (-28, 0, 0), "jaw": (50, 0, 0),
    "tail_01": (10, 0, 0), "tail_02": (-6, 0, 0),
})
BITE_LUNGE = merge(BITE_REACH, {"_free": FRONT})
BITE_SNAP = merge(BITE_REACH, {"root": {"rot": (0, 0, 0), "loc": loc(0, -0.04, 0)},
                               "neck_01": (6, 0, 10), "Head": (4, 6, 12), "jaw": (-54, 0, 0),
                               "_plant": {"hand_l": loc(0, -0.26, 0), "hand_r": loc(0, -0.22, 0)}})
BITE_TEAR = merge(BITE_SNAP, {"neck_01": (0, 0, -22), "Head": (0, -10, -16), "root": {"rot": (0, 4, 0), "loc": (0, 0, 0)}})

# --- hit: head thrown up and aside, body knocked back, jaws open in a yelp, a paw lifted ---
HIT = merge(READY, legs((-10, 10, 0), (6, -6, 0)), {
    "root": {"rot": (-8, 8, 0), "loc": loc(0, 0.12, 0.03)},
    "spine_02": (-8, 0, 6), "neck_01": (-30, 0, 18), "Head": (-14, 14, 18), "jaw": (30, 0, 0),
    "upperarm_l": (-24, 0, 0), "lowerarm_l": (40, 0, 0),
    "tail_01": (20, 0, 0), "tail_02": (16, 0, 0), "_free": ["hand_l"],
})

# --- stagger: legs buckle, chest drops, head hangs and shakes ---
STAGGER_SAG = merge(READY, legs((-26, 64, -34), (-26, 44, -16)), {
    "root": {"rot": (6, -8, 0), "loc": loc(0, 0.04, -0.17)},
    "spine_02": (6, 0, 0), "neck_01": (30, 0, -10), "Head": (10, -10, -8), "jaw": (14, 0, 0),
    "tail_01": (30, 0, 0), "tail_02": (20, 0, 0),
})
STAGGER_SHAKE = merge(STAGGER_SAG, {"neck_01": (-6, 0, 22), "Head": (0, 20, 14), "root": {"rot": (0, 12, 0), "loc": (0, 0, 0)}})

# --- evade: a hop back, forelegs lifted, head ducked ---
EVADE_AIR = merge(READY, legs((-36, 44, -10), (-10, 20, -6)), {
    "root": {"rot": (-14, 0, 0), "loc": loc(0, 0.12, 0.12)},
    "neck_01": (10, 0, 0), "Head": (-6, 0, 0), "jaw": (10, 0, 0), "tail_01": (-20, 0, 0), "_free": True,
})
EVADE_LAND = merge(READY, legs((-10, 30, -14), (-28, 44, -16)), {
    "root": {"rot": (4, 0, 0), "loc": loc(0, 0.02, -0.1)},
    "neck_01": (18, 0, 0), "Head": (-12, 0, 0), "jaw": (16, 0, 0),
})

# --- parried: jaws knocked up and away, reared back on the hind legs ---
PARRIED = merge(READY, legs((-30, 50, -10), (-16, 24, -8)), {
    "root": {"rot": (-18, 0, 0), "loc": loc(0, 0.22, 0.06)},
    "spine_02": (-10, 0, 0), "neck_01": (-44, 0, -16), "Head": (-24, -12, -20), "jaw": (30, 0, 0),
    "tail_01": (24, 0, 0), "_free": FRONT,
})

# --- death: hit, front legs fold, rolls onto its side, settles ---
DEATH_FOLD = merge(STAGGER_SAG, {"root": {"rot": (8, -16, 0), "loc": loc(0, 0, -0.06)}, "neck_01": (14, 0, 0)})
DEATH_SIDE = merge(legs((-20, 30, -10), (-14, 26, -10)), {
    "root": {"rot": (0, -88, 0), "loc": loc(-0.04, 0, 0.17)},
    "neck_01": (10, 0, -18), "Head": (10, 0, -12), "jaw": (20, 0, 0),
    "upperarm_l": (-30, 0, 0), "thigh_l": (-18, 0, 0),
    "tail_01": (6, 0, -20), "tail_02": (0, 0, -16), "_free": True,
})
DEATH_SETTLE = merge(DEATH_SIDE, {"root": {"rot": (0, 6, 0), "loc": loc(0, 0, -0.01)}, "neck_01": (6, 0, -6)})


def build_actions():
    P = PREFIX
    return {
        "Idle_Loop": kf.clip("Idle_Loop", [
            (1, READY, "SINE"), (16, merge(READY, LOOK_L, scale(BREATH, 0.5)), "SINE"), (31, merge(READY, BREATH), "SINE"),
            (46, merge(READY, LOOK_R, scale(BREATH, 0.5)), "SINE"), (61, READY)], P + "Idle_Loop"),
        "Bite": kf.clip("Bite", [
            (1, READY, "SINE", "EASE_IN_OUT"), (8, BITE_COIL, "EXPO", "EASE_IN"), (11, BITE_LUNGE, "EXPO", "EASE_OUT"),
            (13, BITE_SNAP, "SINE"), (17, BITE_TEAR, "SINE", "EASE_IN_OUT"), (21, mix(BITE_TEAR, BITE_SNAP, 0.5), "SINE"),
            (32, READY)], P + "Bite"),
        "Hit": kf.clip("Hit", [
            (1, READY, "EXPO", "EASE_OUT"), (4, HIT, "SINE"), (8, mix(HIT, READY, 0.2), "SINE", "EASE_IN_OUT"), (18, READY)],
            P + "Hit"),
        "Stagger": kf.clip("Stagger", [
            (1, READY, "EXPO", "EASE_OUT"), (4, HIT, "SINE", "EASE_IN_OUT"), (12, STAGGER_SAG, "SINE", "EASE_IN_OUT"),
            (18, STAGGER_SHAKE, "SINE", "EASE_IN_OUT"), (24, STAGGER_SAG, "SINE", "EASE_IN_OUT"), (42, READY)], P + "Stagger"),
        "Evade": kf.clip("Evade", [
            (1, READY, "EXPO", "EASE_OUT"), (5, EVADE_AIR, "QUAD", "EASE_IN"), (9, EVADE_LAND, "SINE", "EASE_IN_OUT"),
            (20, READY)], P + "Evade"),
        "Parried": kf.clip("Parried", [
            (1, READY, "EXPO", "EASE_OUT"), (4, PARRIED, "SINE"), (12, mix(PARRIED, READY, 0.25), "SINE", "EASE_IN_OUT"),
            (30, READY)], P + "Parried"),
        "Death01": kf.clip("Death01", [
            (1, READY, "EXPO", "EASE_OUT"), (4, HIT, "SINE", "EASE_IN_OUT"), (12, DEATH_FOLD, "QUAD", "EASE_IN"),
            (20, DEATH_SIDE, "SINE", "EASE_OUT"), (25, DEATH_SETTLE, "SINE", "EASE_IN_OUT"), (34, DEATH_SIDE)], P + "Death01"),
    }
