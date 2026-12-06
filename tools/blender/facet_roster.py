"""Facet enemy roster: humanoid soldiers, guards and outlaws built on facet_kit.

Run in Blender through the MCP: set BUILD / EXPORT / REVIEW_DIR globals before exec.
Exports assets/models/characters/facet_<key>.glb. Weapons are atlas gear rigid to a hand.
"""
import math
import os
from mathutils import Matrix, Vector

ROOT = r"S:\projects\Project Aether"
fk = globals().get("fk") or {}
if "Figure" not in fk:
    exec(open(os.path.join(ROOT, "tools", "blender", "facet_kit.py"), encoding="utf-8").read(), fk)
kit = fk["kit"]
lathe, prism, box, blade = kit["lathe"], kit["prism"], kit["box"], kit["blade"]
Surface, dome, panel, armour, patch = fk["Surface"], fk["dome"], fk["panel"], fk["armour"], fk["body_patch"]
hm = {}
exec(open(os.path.join(ROOT, "tools", "blender", "facet_helmets.py"), encoding="utf-8").read(), hm)

BUILD = globals().get("BUILD", ["directorate_soldier", "freehold_guard", "bandit"])
fk_only = globals().get("LIBRARY", False)  # exec as a library: no builds
EXPORT = globals().get("EXPORT", False)
REVIEW_DIR = globals().get("REVIEW_DIR")
REVIEW_TAG = globals().get("REVIEW_TAG", "")
CLIPS = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sword_Idle", "Sword_Attack", "Punch_Jab", "Hit_Chest", "Death01"]

GRIP_R = Vector((-0.8, 0.07, 1.405))  # right fist centre, rest pose
# grip +Z (tip) -> world -Y; turned about the grip so the strike side (+X) leads the UAL
# Sword_Attack swing (measured: unturned, the edge trails the motion)
FORWARD = Matrix.Rotation(math.radians(90), 4, "X") @ Matrix.Rotation(math.pi, 4, "Z")


# --- props: closed meshes mapped into one gear cell ---------------------------------

def solid_surface(meshes, matrix, bone):
    """Closed (verts, faces, flags) meshes -> one Surface, rigid to bone, cylindrical st."""
    s = Surface(wrap=True)
    pts = []
    for verts, faces, _flags in meshes:
        base = len(s.co)
        loc = [matrix @ Vector(v) for v in verts]
        zs = [v[2] for v in verts]
        for v, w in zip(verts, loc):
            a = (math.atan2(v[1], v[0]) / (2 * math.pi)) % 1.0
            s.v(w, {bone: 1.0}, (a, v[2]))
            pts.append(w)
        c = sum(loc, Vector()) / len(loc)
        for f in faces:
            fc = sum((loc[i] for i in f), Vector()) / len(f)
            s.f([base + i for i in f], fc - c if (fc - c).length > 1e-6 else Vector((0, 0, 1)))
    # t: normalise height into 0..1 over the whole prop
    ts = [st[1] for st in s.st]
    t0, t1 = min(ts), max(ts)
    s.st = [(a, (t - t0) / ((t1 - t0) or 1)) for a, t in s.st]
    return s


def prop(ch, fig, atlas, name, parts, bone="hand_r", grip=None, extra=None):
    """parts: {palette: [mesh, ...]} in grip space. One armour piece (gear cell) per palette."""
    grip = GRIP_R if grip is None else grip
    m = Matrix.Translation(grip) @ FORWARD @ (extra or Matrix())
    for mat, meshes in parts.items():
        armour(ch, fig, name + "_" + mat, solid_surface(meshes, m, bone), mat, None, atlas=atlas, thick=0.0)


def arming_sword():
    return {"steel": [blade(0.07, 0.74, 0.026, 0.018, 0.006, 0.004, 0.82, "diamond", steps=3)],
            "iron": [box((0.2, 0.026, 0.02), (0, 0, 0.065)), lathe([(-0.08, 0.0), (-0.07, 0.02), (-0.055, 0.0)], 5, False)],
            "boot_leather": [lathe([(-0.055, 0.016), (0.055, 0.016)], 5, False)]}


def halberd():
    head = [prism([(0.016, 0.99), (0.07, 0.965), (0.14, 0.93), (0.17, 1.0), (0.17, 1.08), (0.15, 1.15), (0.07, 1.11),
                   (0.016, 1.11)], 0.012),
            prism([(-0.016, 1.02), (-0.06, 1.04), (-0.13, 1.03), (-0.06, 1.07), (-0.016, 1.09)], 0.014),
            lathe([(1.12, 0.018), (1.3, 0.0)], 4, False)]
    return {"steel": head, "wood": [lathe([(-0.45, 0.017), (1.13, 0.016)], 6, False)]}


def hand_axe(handle=0.42):
    return {"iron": [prism([(0.015, handle - 0.1), (0.07, handle - 0.12), (0.12, handle - 0.15), (0.13, handle - 0.05),
                            (0.12, handle + 0.03), (0.07, handle - 0.01), (0.015, handle + 0.0)], 0.014)],
            "wood": [lathe([(-0.1, 0.017), (handle + 0.02, 0.015)], 5, False)]}


def wheellock():
    """Long wheel-lock musket held like a pike-length gun (barrel toward -Y)."""
    return {"iron": [lathe([(0.05, 0.014), (0.95, 0.012)], 6, False), box((0.03, 0.05, 0.08), (0, 0, 0.04))],
            "wood": [prism([(-0.035, -0.35), (0.035, -0.32), (0.03, 0.02), (0.02, 0.8), (-0.02, 0.8), (-0.03, 0.02),
                            (-0.05, -0.36)], 0.04)]}


# --- paint fixes ----------------------------------------------------------------------

def heal_cells(atlas, names, px=7):
    """Domes map their tip onto the cell's top edge, where the painter draws the cell outline:
    dark shards on helm crowns. Copy the interior over the top and side borders (the rim, at
    the bottom, keeps its trim)."""
    import numpy as np
    S = atlas.size
    img = atlas.image_array
    for key in names:
        if key not in atlas.cells:
            continue
        x, y, w, h = atlas.cells[key]
        y0, y1, x0, x1 = int(y * S), int((y + h) * S), int(x * S), int((x + w) * S)
        img[y1 - px:y1, x0:x1] = img[y1 - px - 1:y1 - px, x0:x1]
        img[y0:y1, x0:x0 + px] = img[y0:y1, x0 + px:x0 + px + 1]
        img[y0:y1, x1 - px:x1] = img[y0:y1, x1 - px - 1:x1 - px]
    im = atlas.image
    im.pixels = np.concatenate([img, np.ones((S, S, 1), np.float32)], 2).ravel()
    im.pack()


DOMES = ["Sallet", "Kettle", "Coif", "Hood", "Pauldron0"]


# --- gear shapes -------------------------------------------------------------------

def _head_c(fig):
    L = fig.m.loops
    hc = sum((fig.m.co[i] for i in L["nose"]), Vector()) / len(L["nose"])
    top = max(fig.m.co[i].z for i in L["crown"])
    return hc, top


def coif(fig):
    """Mail hood, squashed at the crown so it stays under a hat or helm."""
    hc, top = _head_c(fig)
    s = fk["hood"](fig, size=1.04, depth=0.85, peak=0.0)
    base = hc.z + 0.04
    for co in s.co:
        if co.z > base:
            co.z = base + (co.z - base) * 0.72
            co.x *= 0.93
            co.y = hc.y + (co.y - hc.y) * 0.93
    return s


def back_cape(fig, width, length, drop=0.03, **kw):
    cz = fig.m.co[fig.trows["collar"][0][0]].z - drop
    by = max(fig.m.co[i].y for i in fig.trows["shoulder"][0]) + 0.03
    xs = [width * (k / 2 - 1) for k in range(5)]
    return panel([Vector((x, by, cz)) for x in xs], length, None, 4,
                 lambda f, t: {"spine_03": max(0.0, 1 - 1.6 * f), "spine_02": 0.4 * f, "pelvis": f,
                               "thigh_l": 0.25 * f * f, "thigh_r": 0.25 * f * f}, out=(0, 1, 0), **kw)


def tabard(fig, width=0.1, length=0.5, front=True, point=0.06):
    wz = fig.m.co[fig.trows["waist"][0][0]].z + 0.02
    ys = [fig.m.co[i].y for i in fig.trows["waist"][0]]
    y = (min(ys) - 0.05) if front else (max(ys) + 0.05)
    xs = (-width, -width / 3, width / 3, width)
    return panel([Vector((x, y, wz)) for x in xs], length, None, 3,
                 lambda f, t: {"pelvis": 1 - 0.6 * f, "thigh_l": 0.3 * f * (1 + t), "thigh_r": 0.3 * f * (1 - t)},
                 point=point, out=(0, -1 if front else 1, 0), curve=0.02)


def ring_patch(fig, rings, offset, tag="torso", scale=None):
    return patch(fig, lambda f: f.tag == tag and f.ring in rings, offset, scale)


def limb_patch(fig, part, ring, offset):
    return {sfx: patch(fig, lambda f, sfx=sfx: f.tag == part + sfx and f.ring == ring, offset) for sfx in ("_l", "_r")}


def chest_bulge(amount):
    return lambda co, n: amount * max(0.0, -n.y) * max(0.0, 1 - abs(co.z - 1.3) / 0.15)


# --- archetypes ----------------------------------------------------------------------

def directorate_soldier(extra=None, after=None, name="DirSoldier"):
    """State line infantry: slate wool coat, steel cuirass, closed visored helm, oxblood tabard, arming sword."""
    fig = fk["Figure"](name, dict(fk["HEROIC"], chest=1.12, shoulders=1.12, thigh=1.1, calf=1.1), detail=0,
                       head="male").build()
    fig.dress([
        ("blackened", lambda f: f.tag.startswith("foot") or f.tag.startswith("hand")),
        ("wool_slate", lambda f: f.tag.startswith("leg") or f.tag == "torso" or f.tag.startswith("arm")),
    ])
    atlas = fk["Atlas"](fig, 512, look=dict(hair="hair_dark", eyes=(0.35, 0.35, 0.4)))
    ch = fig.realise()
    atlas.body(ch)
    kw = dict(atlas=atlas, thick=0.008)
    armour(ch, fig, "Cuirass", ring_patch(fig, ("waist", "ribs", "bust", "armpit", "shoulder"), 0.03, scale=chest_bulge(0.02)),
           "steel", "brass", **kw)
    armour(ch, fig, "Coat", ring_patch(fig, ("hip", "pelvis"), 0.04), "wool_slate", "brass", **kw)
    for sfx, s in (("_l", 1), ("_r", -1)):
        for i, surf in enumerate(fk["pauldron"](fig, s, size=1.05, lames=1, n=8, rows=2)):
            armour(ch, fig, f"Pauldron{i}{sfx}", surf, "steel", "brass", **kw)
    for name, part, ring, mat in (("Vambrace", "arm", "wrist", "blackened"), ("Greave", "leg", "ankle", "blackened")):
        for sfx, surf in limb_patch(fig, part, ring, 0.02).items():
            armour(ch, fig, name + sfx, surf, mat, "brass", **kw)
    armour(ch, fig, "Skirt", panel(
        [Vector((0.15 * math.sin(a), 0.11 * -math.cos(a) + fig.mid_y, fig.m.co[fig.trows["hip"][0][0]].z + 0.02))
         for a in [math.radians(-150 + 30 * k) for k in range(11)]], 0.36, None, 2,
        lambda f, t: {"pelvis": 1 - 0.7 * f, "thigh_l": 0.35 * f * (1 + t), "thigh_r": 0.35 * f * (1 - t)},
        out=(0, -1, 0), flare=0.25, folds=0.012), "wool_slate", "brass", atlas=atlas, thick=0.005, back="same")
    armour(ch, fig, "Tabard", tabard(fig, 0.09, 0.52), "wool_oxblood", "brass", atlas=atlas, thick=0.005, back="same")
    hk = dict(atlas=atlas, thick=0.004, trim_px=3.0)
    armour(ch, fig, "Sallet", hm["helm"](fig, hm["SALLET"], Surface), "steel", "iron", **hk)
    armour(ch, fig, "Bevor", hm["helm"](fig, hm["BEVOR"], Surface, arc=(-115, 115), weights=lambda f: {
        "Head": 1 - 0.5 * f, "neck_01": 0.5 * f}), "steel", "iron", **hk)
    armour(ch, fig, "Slit", hm["slit"](fig, Surface), "blackened", None, atlas=atlas, thick=0.0)
    prop(ch, fig, atlas, "Sword", arming_sword())
    state = extra(ch, fig, atlas) if extra else None  # creatures grow things on before paint
    atlas.paint(ch)
    heal_cells(atlas, DOMES)
    if after:
        after(ch, fig, atlas, state)
    return ch, fig


def freehold_guard(colour="wool_ochre", trim="wool_blue", extra=None, after=None, name="FreeGuard"):
    """City watchman: gambeson, mail skirt, kettle hat, city-colour tabard, halberd."""
    fig = fk["Figure"](name, dict(fk["HEROIC"], chest=1.05, waist=1.05, shoulders=1.05), detail=0,
                       head="male").build()
    fig.dress([
        ("boot_leather", lambda f: f.tag.startswith("foot")),
        ("leather_tan", lambda f: f.tag.startswith("hand")),
        ("wool_grey", lambda f: f.tag.startswith("leg")),
        ("gambeson", lambda f: f.tag == "torso" or f.tag.startswith("arm")),
    ])
    atlas = fk["Atlas"](fig, 512, look=dict(hair="hair_brown", eyes=(0.35, 0.3, 0.2)))
    ch = fig.realise()
    atlas.body(ch)
    fk["add_hair"](ch, fig, atlas, None, beard="full", colour="hair_brown")  # first: it wants a 2x2 cell block
    kw = dict(atlas=atlas, thick=0.006)
    armour(ch, fig, "Coif", coif(fig), "mail", None, atlas=atlas, thick=0.006, back="same")
    armour(ch, fig, "Gambeson", ring_patch(fig, ("waist", "ribs", "bust", "armpit", "shoulder"), 0.025,
                                           scale=chest_bulge(0.012)), "gambeson", "leather_tan", **kw)
    armour(ch, fig, "Mail", ring_patch(fig, ("hip", "pelvis"), 0.035), "mail", "brass", **kw)
    armour(ch, fig, "Hauberk", panel(
        [Vector((0.15 * math.sin(a), 0.11 * -math.cos(a) + fig.mid_y, fig.m.co[fig.trows["hip"][0][0]].z + 0.0))
         for a in [math.radians(-160 + 32 * k) for k in range(11)]], 0.24, None, 2,
        lambda f, t: {"pelvis": 1 - 0.7 * f, "thigh_l": 0.35 * f * (1 + t), "thigh_r": 0.35 * f * (1 - t)},
        out=(0, -1, 0), flare=0.2, hem=0.02), "mail", None, atlas=atlas, thick=0.004, back="same")
    for sfx, surf in limb_patch(fig, "arm", "wrist", 0.016).items():
        armour(ch, fig, "Bracer" + sfx, surf, "leather_tan", "boot_leather", **kw)
    for sfx, surf in limb_patch(fig, "leg", "ankle", 0.02).items():
        armour(ch, fig, "Boot" + sfx, surf, "boot_leather", "leather_tan", **kw)
    armour(ch, fig, "Tabard", tabard(fig, 0.11, 0.55, point=0.0), colour, trim, atlas=atlas, thick=0.005, back="same")
    armour(ch, fig, "TabardBack", tabard(fig, 0.11, 0.55, front=False, point=0.0), colour, trim, atlas=atlas,
           thick=0.005, back="same")
    armour(ch, fig, "Kettle", hm["helm"](fig, hm["KETTLE"], Surface), "steel", "iron", atlas=atlas, thick=0.004,
           trim_px=3.0)
    prop(ch, fig, atlas, "Halberd", halberd(), extra=Matrix.Translation((0, 0, -0.1)))
    state = extra(ch, fig, atlas) if extra else None  # creatures grow things on before paint
    atlas.paint(ch)
    heal_cells(atlas, DOMES)
    if after:
        after(ch, fig, atlas, state)
    return ch, fig


def bandit(extra=None, after=None, name="Bandit"):
    """Unchartered road raider: ragged hood and face wrap, patched leathers, hand axe."""
    fig = fk["Figure"](name, dict(fk["HEROIC"], chest=1.0, shoulders=1.02, waist=0.92, upperarm=1.02, forearm=1.08,
                                      thigh=1.12, calf=1.1, neck=1.05), detail=0, head="male").build()
    fig.dress([
        ("rag", lambda f: f.tag.startswith("foot")),
        ("boot_leather", lambda f: f.tag.startswith("hand")),
        ("leather", lambda f: f.tag.startswith("leg")),
        ("linen_dirty", lambda f: f.tag == "torso" or f.tag.startswith("arm")),
    ])
    atlas = fk["Atlas"](fig, 512, look=dict(hair="hair_dark", eyes=(0.3, 0.25, 0.2), brow_weight=1.3))
    ch = fig.realise()
    atlas.body(ch)
    kw = dict(atlas=atlas, thick=0.006)
    armour(ch, fig, "Jerkin", ring_patch(fig, ("waist", "ribs", "bust", "armpit"), 0.022), "leather_tan", "boot_leather", **kw)
    armour(ch, fig, "Belt", ring_patch(fig, ("pelvis",), 0.034), "boot_leather", "iron", **kw)
    armour(ch, fig, "Loincloth", tabard(fig, 0.08, 0.4, point=0.04), "rag", None, atlas=atlas, thick=0.004, back="same")
    for sfx, surf in limb_patch(fig, "arm", "wrist", 0.016).items():
        armour(ch, fig, "Wrap" + sfx, surf, "rag", None, **kw)
    for sfx, surf in limb_patch(fig, "leg", "knee", 0.02).items():
        armour(ch, fig, "Kneepad" + sfx, surf, "leather_tan", "boot_leather", **kw)
    pd = fk["pauldron"](fig, 1, size=0.95, lames=0, n=8, rows=2)[0]
    armour(ch, fig, "Spaulder_l", pd, "leather_tan", "iron", **kw)
    armour(ch, fig, "Hood", fk["hood"](fig, depth=1.1), "rag", None, atlas=atlas, thick=0.006, back="same")
    hc, top = _head_c(fig)
    mask = panel([Vector((x, hc.y - 0.1 + 2.2 * x * x, hc.z + 0.02)) for x in (-0.085, -0.045, 0.0, 0.045, 0.085)], 0.12,
                 None, 2, lambda f, t: {"Head": 1.0 - 0.4 * f, "neck_01": 0.4 * f}, out=(0, -1, 0), curve=0.025, hem=0.02,
                 wrap=0.07)
    armour(ch, fig, "Mask", mask, "wool_oxblood", None, atlas=atlas, thick=0.004, back="same")
    prop(ch, fig, atlas, "Axe", hand_axe())
    state = extra(ch, fig, atlas) if extra else None  # creatures grow things on before paint
    atlas.paint(ch)
    heal_cells(atlas, DOMES)
    if after:
        after(ch, fig, atlas, state)
    return ch, fig


BUILDERS = {"directorate_soldier": directorate_soldier, "freehold_guard": freehold_guard, "bandit": bandit}
COMBAT_FAMILY = {"directorate_soldier": "armed", "freehold_guard": "armed", "bandit": "armed"}

def combat_clips(rig, key):
    """Pose-to-pose combat clips (keyframe_clips.humanoid_clips) for this build key, by family."""
    kc = {"ROOT": ROOT}
    exec(open(os.path.join(ROOT, "tools", "blender", "keyframe_clips.py"), encoding="utf-8").read(), kc)
    return kc["humanoid_clips"](rig, COMBAT_FAMILY[key]) if key in COMBAT_FAMILY else []


built = {}
for key in ([] if fk_only else BUILD):
    ch, fig = BUILDERS[key]()
    built[key] = ch
    ch.rig.location = (0, 0, 0)
    print(key, "parts", len(ch.parts), "tris", ch.triangles())
    if REVIEW_DIR:
        tag = REVIEW_TAG + key
        fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + "_head.png"),
                     views=((0, -1, 0.05), (0.8, -1, 0.2), (1, 0, 0.05), (0, 1, 0.1)), size=360,
                     focus=(Vector((0, -0.02, 1.62)), 0.26))
        fk["pose"](ch, "Sword_Idle", 0.3)
        fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + ".png"),
                     views=((0, -1, 0.1), (1, -1, 0.3), (1, 0, 0.05), (0, 1, 0.15)), size=420)
        ch.rig.animation_data.action = None
    if EXPORT:
        out = os.path.join(ROOT, "assets", "models", "characters", "facet_" + key + ".glb")
        ch.export(out, CLIPS + combat_clips(ch.rig, key))
        print("exported", out, os.path.getsize(out))
