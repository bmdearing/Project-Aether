"""Original pose-to-pose clips for the dragons (keyframe_clips.Keyframer on the rest pose). Everything stays in place.

Exec with globals KC (keyframe_clips namespace) and D (build_dragons.Dragon). Axes (faces -Y, left +X): x+ pitches a
forward bone's tip down and lifts the tail, y+ rolls to the left side, z+ turns left. Neck, spine and tail poses are given for the
whole chain and shared over its bones. Winged ones keep their wings folded unless a pose opens them.
"""
import math

KC, D = globals()["KC"], globals()["D"]
merge, mix, scale, sym = KC["merge"], KC["mix"], KC["scale"], KC["sym"]
kf = KC["Keyframer"](D.rig, None)
NAMES = [b.name for b in D.rig.data.bones]
NECK = sorted(b for b in NAMES if b.startswith("neck_"))
SPINE = sorted(b for b in NAMES if b.startswith("spine_"))
TAIL = sorted(b for b in NAMES if b.startswith("tail_"))
WINGS = "wing_arm_l" in NAMES
LEGS = {"hand_l": ("upperarm_l", "lowerarm_l"), "hand_r": ("upperarm_r", "lowerarm_r"), "foot_l": ("thigh_l", "calf_l"), "foot_r": ("thigh_r", "calf_r")}
S = D.st[D.hip][2]                                   # hip height, the measure for moves
WYRM = False                                         # a wingless crawler; none of the four is now
LOW_DOWN = 1.0                                       # less than 1 for a low head with little room to dip
_belly = min(s[2] - s[5] for s in D.st[D.hip:D.hip + len(SPINE) + 2])
kf.plant([(u, l, e, True) for e, (u, l) in LEGS.items()], {})


def m(x, y, z):
    return (x * S, y * S, z * S)


def run(bones, r, grow=0.0):
    """Shares a bend over a chain; grow > 0 puts more of it at the far end."""
    ks = [1 + grow * i for i in range(len(bones))]
    t = sum(ks)
    return {b: tuple(v * k / t for v in r) for b, k in zip(bones, ks)}


def neck(x, y=0, z=0):
    return run(NECK, (x * (LOW_DOWN if x > 0 else 1.0), y, z))


def tail(x, y=0, z=0):
    return run(TAIL, (x, y, z), 0.3)


def spine(x, y=0, z=0):
    return run(SPINE, (x, y, z))


def body(x=0, y=0, z=0, at=(0, 0, 0)):
    return {"root": {"rot": (x, y, z), "loc": m(*at)}}


def head(x=0, y=0, z=0, jaw=0):
    return {"Head": (x * (0.5 + 0.5 * LOW_DOWN) if x < 0 else x, y, z), "jaw": (jaw, 0, 0)}


def step(**feet):
    """Moves planted feet, in hip heights."""
    return {"_plant": {k: m(*v) for k, v in feet.items()}}


def wing(arm, fore, fan, spread=0.10):
    """Left wing by the way its bones point, mirrored. fan: the last finger; the rest spread from it."""
    if not WINGS:
        return {}
    p = {"wing_arm_l": {"aim": arm}, "wing_fore_l": {"aim": fore}}
    for i in range(4):
        k = (3 - i) * spread
        p["wing_f%d_l" % (i + 1)] = {"aim": (fan[0] + k * 0.8, fan[1] - k * 0.25, fan[2] + k)}
    return sym(p)


FOLD = wing((0.42, 0.72, 0.62), (0.20, -0.92, 0.36), (0.10, 0.96, -0.30), 0.09)
HALF = wing((0.62, 0.45, 0.78), (0.42, -0.55, 0.80), (0.42, 0.88, 0.12), 0.32)
OPEN = {}                                            # the rest pose itself
HIGH = wing((0.62, 0.20, 0.80), (0.45, -0.35, 0.92), (0.42, 0.62, 0.78), 0.40) if WINGS else {}
LOW = wing((0.86, 0.10, 0.05), (0.86, -0.42, -0.12), (0.62, 0.78, -0.42), 0.30) if WINGS else {}

READY = merge(FOLD, neck(6), head(-4, 0, 0, 4), tail(-6), body(at=(0, 0, -0.03)))
BREATH = merge(spine(-2), neck(-4), head(3, 0, 0, 3), body(at=(0, 0, 0.012)), scale(tail(4), 1))
LOOK = merge(neck(-4, 0, 26), head(0, 6, 14), tail(2, 0, -26))
LOOK_R = merge(neck(2, 0, -22), head(2, -6, -14), tail(-2, 0, 26))
ROAR_JAW = 46


def gait(name, frames, reach, lift, order, bob, sway, low=0.0, extra=None):
    """Feet walk through a cycle by IK: planted feet slide back with the ground, lifted ones swing through.
    order: each foot's phase; reach: half a stride in hip heights."""
    keys = []
    n = 12
    duty = 0.62 if name == "Walk_Loop" else 0.46
    for k in range(n + 1):
        t = k / n
        feet = {}
        for f, ph in order.items():
            c = (t + ph) % 1.0
            if c < duty:
                feet[f] = (0, KC_lerp(-reach, reach, c / duty), 0)
            else:
                u = (c - duty) / (1 - duty)
                feet[f] = (0, KC_lerp(reach, -reach, u - math.sin(2 * math.pi * u) / (2 * math.pi) * 0.6), lift * math.sin(math.pi * u))
        a = math.tau * t
        s, c2 = math.sin(a), math.cos(2 * a)
        p = merge(READY, step(**feet), body(x=low * 0, y=2.0 * s * bob, z=1.5 * s * sway, at=(0, 0, -0.05 - low + 0.022 * bob * c2)),
                  spine(1.5 * c2 * bob, 0, -5 * s * sway), neck(-3 * c2 * bob, 0, 6 * s * sway), head(2 * c2 * bob, 0, -3 * s * sway), tail(3 * c2, 0, 30 * math.sin(a - 0.9) * sway), extra or {})
        keys.append((1 + frames * t, p, "LINEAR"))
    return kf.clip(name, keys)


def KC_lerp(a, b, t):
    return a + (b - a) * t


WALK = {"hand_l": 0.0, "foot_r": 0.27, "hand_r": 0.5, "foot_l": 0.77}
RUN = {"hand_l": 0.0, "foot_r": 0.08, "hand_r": 0.5, "foot_l": 0.58}

# --- bite: neck drawn back into an S, then the whole neck thrown out ---
BITE_COIL = merge(READY, body(-3, at=(0, 0.16, -0.07)), spine(-5), neck(-44), head(34, 0, 0, 14), tail(-10))
BITE_OUT = merge(READY, body(4, at=(0, -0.24, -0.08)), spine(12), neck(66), head(-66, 0, 0, 44), tail(14))
BITE_SHUT = merge(BITE_OUT, head(12, 10, 6, -46), neck(6, 0, 8))
BITE_TEAR = merge(BITE_SHUT, neck(-10, 0, -22), head(-6, -18, -12))

# --- claw: weight back, left foot lifted wide, raked across ---
CLAW_UP = merge(READY, body(-7, 7, -10, (0.05, 0.10, -0.02)), spine(-6, 0, -8), neck(-10, 0, 18), head(6, 0, 0, 18), {"_plant": {"hand_l": m(0.42, -0.10, 0.72)}}, tail(-6, 0, 14))
CLAW_DOWN = merge(READY, body(6, -5, 12, (-0.04, -0.12, -0.10)), spine(6, 0, 10), neck(10, 0, -6), head(-4, 0, 0, 26), {"_plant": {"hand_l": m(-0.46, -0.62, 0.04)}}, tail(8, 0, -20))

# --- tail: a turn of the hips cracks it across the front ---
TAIL_WIND = merge(READY, body(0, 0, 14, (0, 0, -0.07)), spine(0, 0, 16), neck(0, 0, 34), head(0, 0, 12, 10), tail(6, 0, 70))
TAIL_LASH = merge(READY, body(0, -5, -26, (0, 0, -0.10)), spine(0, 0, -18), neck(8, 0, -30), head(0, 0, -14, 20), tail(4, 0, -150))

# --- breath: a deep draw with the head high, then the stream, swept side to side ---
DRAW = merge(READY, body(-6, at=(0, 0.10, 0.02)), spine(-12), neck(-40), head(30, 0, 0, 10), tail(-12), {})
POUR = merge(READY, body(3, at=(0, -0.05, -0.06)), spine(6), neck(34), head(-36, 0, 0, ROAR_JAW), tail(8))
POUR_L, POUR_R = merge(POUR, neck(4, 0, 30), head(0, 0, 8)), merge(POUR, neck(4, 0, -30), head(0, 0, -8))

ROAR_UP = merge(READY, body(-5, at=(0, 0.04, 0.02)), spine(-10), neck(-26), head(-14, 0, 0, ROAR_JAW), tail(-22))
HIT = merge(READY, body(-4, 6, 0, (0, 0.09, 0.0)), spine(-6, 0, 5), neck(-22, 0, 20), head(-10, 12, 16, 26), tail(18, 0, -12))
SAG = merge(READY, body(5, -5, 0, (0, 0.02, -0.26)), spine(6), neck(40, 0, -12), head(14, -10, -6, 14), tail(-14))
SHAKE = merge(SAG, neck(-10, 0, 26), head(0, 16, 12))
HOP = merge(READY, body(-9, at=(0, 0.14, 0.12)), neck(-8), head(4, 0, 0, 10), tail(20), {"_plant": {f: m(0, 0.16, 0.14) for f in LEGS}})
LAND = merge(READY, body(3, at=(0, 0.02, -0.16)), neck(14), head(-8, 0, 0, 16))
PARRIED = merge(READY, body(-10, at=(0, 0.14, 0.02)), spine(-10), neck(-50, 0, -20), head(-20, -12, -16, 32), tail(20))

# --- death: a last rear, then it folds from the front and rolls out ---
REAR = merge(READY, body(-10, at=(0, 0.08, 0.05)), spine(-14), neck(-34, 0, 14), head(-16, 0, 10, 40), tail(-16))
FOLDING = merge(READY, body(9, -6, 0, (0, -0.05, -0.8 * _belly / S)), spine(8), neck(44, 0, -16), head(4, -8, 0, 20), tail(10))
DOWN_LEGS = sym({"upperarm_l": (-46, 0, 0), "lowerarm_l": (64, 0, 0), "hand_l": (40, 0, 0), "thigh_l": (-24, 0, 0), "calf_l": (30, 0, 0), "foot_l": (34, 0, 0)})
_fall = _belly - 0.05 * S                            # what puts the belly on the ground
DOWN = merge(READY, {"root": {"rot": (0, -14, 0), "loc": (0, 0, -_fall)}}, spine(6), neck(58 if not WYRM else 52, 0, -26), head(-30, -14, -14, 22), tail(2, 0, 40), DOWN_LEGS, {"_free": True})
STILL_ = merge(DOWN, head(4, 0, -4, -6), neck(3), {"root": {"rot": (0, -3, 0), "loc": (0, 0, -0.02 * S)}})


def opened(pose, w):
    """The pose with its wings elsewhere than folded."""
    if not WINGS:
        return pose
    out = {b: v for b, v in pose.items() if not b.startswith("wing_")}
    return merge(out, w)


def build_actions():
    E, B = "EASE_IN_OUT", "SINE"
    slow = {"drake": 1.05, "young_dragon": 1.2, "adult_dragon": 1.5, "blue_dragon": 1.5, "purple_dragon": 1.5, "gold_dragon": 1.5}.get(D.name, 1.7)

    def t(f):
        return 1 + (f - 1) * slow
    a = {
        "Idle_Loop": kf.clip("Idle_Loop", [(t(1), READY, B), (t(20), merge(READY, scale(LOOK, 0.55), BREATH), B), (t(40), merge(READY, scale(LOOK, 0.5)), B), (t(60), merge(READY, BREATH), B),
                                           (t(80), merge(READY, scale(LOOK_R, 0.6)), B), (t(100), READY)]),
        "Walk_Loop": gait("Walk_Loop", 34 * slow, 0.42 if LOW_DOWN < 1 or WYRM else 0.30, 0.17, WALK, 1.0, 1.0 if not WYRM else 1.7),
        "Run_Loop": gait("Run_Loop", 20 * slow, 0.60 if LOW_DOWN < 1 or WYRM else 0.46, 0.24, RUN, 1.8, 0.8, 0.05, merge(neck(14), head(-10, 0, 0, 10))),
        "Bite": kf.clip("Bite", [(t(1), READY, B, E), (t(11), BITE_COIL, "EXPO", "EASE_IN"), (t(15), BITE_OUT, "EXPO", "EASE_OUT"), (t(17), BITE_SHUT, B), (t(22), BITE_TEAR, B, E), (t(38), READY)]),
        "Claw": kf.clip("Claw", [(t(1), READY, B, E), (t(13), CLAW_UP, "EXPO", "EASE_IN"), (t(18), CLAW_DOWN, B, "EASE_OUT"), (t(24), CLAW_DOWN, B, E), (t(40), READY)]),
        "TailSwipe": kf.clip("TailSwipe", [(t(1), READY, B, E), (t(14), TAIL_WIND, "QUAD", "EASE_IN"), (t(22), TAIL_LASH, B, "EASE_OUT"), (t(28), scale(TAIL_LASH, 1.0), B, E), (t(48), READY)]),
        "Breath": kf.clip("Breath", [(t(1), READY, B, E), (t(20), opened(DRAW, HALF), "EXPO", "EASE_IN"), (t(25), opened(POUR, HALF), B, E), (t(38), opened(POUR_L, HALF), B, E), (t(58), opened(POUR_R, HALF), B, E),
                                     (t(70), opened(POUR, HALF), B, E), (t(88), READY)]),
        "Roar": kf.clip("Roar", [(t(1), READY, B, E), (t(12), merge(READY, neck(16), head(6), body(at=(0, 0, -0.09))), "QUAD", E), (t(22), opened(ROAR_UP, OPEN), B, E), (t(30), merge(opened(ROAR_UP, HIGH), head(0, 8, 6)), B, E),
                                 (t(40), merge(opened(ROAR_UP, OPEN), head(0, -8, -6)), B, E), (t(48), opened(ROAR_UP, OPEN), B, E), (t(66), READY)]),
        "Hit": kf.clip("Hit", [(t(1), READY, "EXPO", "EASE_OUT"), (t(5), HIT, B), (t(9), mix(HIT, READY, 0.25), B, E), (t(20), READY)]),
        "Stagger": kf.clip("Stagger", [(t(1), READY, "EXPO", "EASE_OUT"), (t(5), HIT, B, E), (t(14), opened(SAG, HALF), B, E), (t(22), opened(SHAKE, HALF), B, E), (t(30), opened(SAG, HALF), B, E), (t(50), READY)]),
        "Evade": kf.clip("Evade", [(t(1), READY, "EXPO", "EASE_OUT"), (t(6), HOP, "QUAD", "EASE_IN"), (t(11), LAND, B, E), (t(24), READY)]),
        "Parried": kf.clip("Parried", [(t(1), READY, "EXPO", "EASE_OUT"), (t(5), PARRIED, B), (t(14), mix(PARRIED, READY, 0.3), B, E), (t(32), READY)]),
        "Death01": kf.clip("Death01", [(t(1), READY, "EXPO", "EASE_OUT"), (t(8), opened(REAR, HALF), B, E), (t(20), opened(FOLDING, HALF), "QUAD", "EASE_IN"), (t(32), opened(DOWN, LOW), B, "EASE_OUT"), (t(42), opened(STILL_, LOW))]),
    }
    if WINGS:
        a["Buffet"] = kf.clip("Buffet", [(t(1), READY, B, E), (t(12), opened(merge(READY, body(-8, at=(0, 0.08, 0.05)), neck(-14)), HIGH), "EXPO", "EASE_IN"), (t(18), opened(merge(READY, body(5, at=(0, -0.05, -0.08)), neck(10), head(0, 0, 0, 20)), LOW), B, E),
                                         (t(28), opened(merge(READY, body(-6, at=(0, 0.06, 0.04)), neck(-10)), HIGH), "EXPO", "EASE_IN"), (t(34), opened(merge(READY, body(5, at=(0, -0.05, -0.08)), neck(10), head(0, 0, 0, 20)), LOW), B, E), (t(52), READY)])
    return a
