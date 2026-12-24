"""Facet humanoid archetypes (WC3-style low poly, one 512 atlas each), built on facet_kit.

Run in Blender through the MCP: set BUILD / EXPORT (and optionally REVIEW_DIR) as globals
before exec, or edit the defaults below. Each builder returns the Character; EXPORT writes
assets/models/characters/facet_<key>.glb with the clips in CLIPS.
"""
import os
from mathutils import Vector

ROOT = r"S:\projects\Project Aether"
fk = {}
exec(open(os.path.join(ROOT, "tools", "blender", "facet_kit.py"), encoding="utf-8").read(), fk)

BUILD = globals().get("BUILD", ["knight", "ranger"])
EXPORT = globals().get("EXPORT", False)
REVIEW_DIR = globals().get("REVIEW_DIR")
REVIEW_TAG = globals().get("REVIEW_TAG", "")
CLIPS = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sword_Attack", "Hit_Chest", "Death01"]


def _back_cape(fig, width, length, drop=0.03, **kw):
    """Panel hanging from behind the shoulders, weighted down the spine into the thighs."""
    cz = fig.m.co[fig.trows["collar"][0][0]].z - drop
    by = max(fig.m.co[i].y for i in fig.trows["shoulder"][0]) + 0.03
    xs = [width * (k / 2 - 1) for k in range(5)]
    return fk["panel"]([Vector((x, by, cz)) for x in xs], length, None, 4,
                       lambda f, t: {"spine_03": max(0.0, 1 - 1.6 * f), "spine_02": 0.4 * f, "pelvis": f,
                                     "thigh_l": 0.25 * f * f, "thigh_r": 0.25 * f * f},
                       out=(0, 1, 0), **kw)


def knight():
    fig = fk["Figure"]("Knight", dict(fk["HEROIC"], chest=1.2, shoulders=1.25, thigh=1.2, calf=1.2), detail=0,
                       head="male_heroic", head_look=dict(beard=True)).build()
    fig.dress([
        ("iron", lambda f: f.tag.startswith("foot") or f.tag.startswith("hand")),
        ("wool_blue", lambda f: f.tag.startswith("leg") or f.tag == "torso" or f.tag.startswith("arm")),
    ])
    atlas = fk["Atlas"](fig, 512, look=dict(hair="hair_dark", beard=True, eyes=(0.3, 0.45, 0.65)))
    ch = fig.realise()
    atlas.body(ch)
    A, patch = fk["armour"], fk["body_patch"]
    kw = dict(atlas=atlas, thick=0.008)
    A(ch, fig, "Cuirass", patch(fig, lambda f: f.tag == "torso" and f.ring in ("waist", "ribs", "bust", "armpit", "shoulder"),
      0.03, lambda co, n: 0.02 * max(0.0, -n.y) * max(0.0, 1 - abs(co.z - 1.3) / 0.15)), "steel", "gilt", **kw)
    A(ch, fig, "Faulds", patch(fig, lambda f: f.tag == "torso" and f.ring in ("hip", "pelvis"), 0.04), "steel", "gilt", **kw)
    for s in (1, -1):
        sfx = "_l" if s > 0 else "_r"
        for i, surf in enumerate(fk["pauldron"](fig, s, size=1.25, lames=1, n=8, rows=2)):
            A(ch, fig, f"Pauldron{i}{sfx}", surf, "steel", "gilt", **kw)
        A(ch, fig, "Vambrace" + sfx, patch(fig, lambda f, sfx=sfx: f.tag == "arm" + sfx and f.ring == "wrist", 0.02),
          "steel", "gilt", **kw)
        A(ch, fig, "Greave" + sfx, patch(fig, lambda f, sfx=sfx: f.tag == "leg" + sfx and f.ring == "ankle", 0.022),
          "steel", "gilt", **kw)
    wz = fig.m.co[fig.trows["waist"][0][0]].z
    fy = min(fig.m.co[i].y for i in fig.trows["waist"][0]) - 0.05
    tab = fk["panel"]([Vector((x, fy, wz)) for x in (-0.1, -0.033, 0.033, 0.1)], 0.5, None, 3,
                      lambda f, t: {"pelvis": 1 - 0.6 * f, "thigh_l": 0.3 * f * (1 + t), "thigh_r": 0.3 * f * (1 - t)},
                      point=0.08, out=(0, -1, 0), curve=0.02)
    A(ch, fig, "Tabard", tab, "wool_blue", "gilt", atlas=atlas, thick=0.005, back="same")
    A(ch, fig, "Cape", _back_cape(fig, 0.19, 1.25, flare=0.35, curve=0.14, folds=0.022, wrap=0.05, hem=0.03),
      "wool_blue", "gilt", atlas=atlas, thick=0.005, back="same")
    atlas.paint(ch)
    return ch, fig


def ranger():
    fig = fk["Figure"]("Ranger", dict(fk["HEROIC"], chest=1.02, shoulders=1.06, waist=0.92, hips=1.0, upperarm=1.0,
                                      forearm=1.06, hand=1.15, thigh=1.06, calf=1.08, head=1.05, neck=1.1),
                       detail=0, head="male").build()
    fig.dress([
        ("boot_leather", lambda f: f.tag.startswith("foot")),
        ("leather_tan", lambda f: f.tag.startswith("hand")),
        ("leather", lambda f: f.tag.startswith("leg")),
        ("wool_green", lambda f: f.tag == "torso" or f.tag.startswith("arm")),
    ])
    atlas = fk["Atlas"](fig, 512, look=dict(hair="hair_brown", beard=False, eyes=(0.35, 0.5, 0.3), brow_weight=0.8))
    ch = fig.realise()
    atlas.body(ch)
    A, patch = fk["armour"], fk["body_patch"]
    kw = dict(atlas=atlas, thick=0.006)
    A(ch, fig, "Jerkin", patch(fig, lambda f: f.tag == "torso" and f.ring in ("waist", "ribs", "bust", "armpit", "shoulder"),
      0.022, lambda co, n: 0.01 * max(0.0, -n.y) * max(0.0, 1 - abs(co.z - 1.3) / 0.15)), "leather_tan", "boot_leather", **kw)
    A(ch, fig, "Skirt", patch(fig, lambda f: f.tag == "torso" and f.ring == "hip", 0.03), "leather_tan", "boot_leather", **kw)
    A(ch, fig, "Belt", patch(fig, lambda f: f.tag == "torso" and f.ring == "pelvis", 0.034), "boot_leather", "iron", **kw)
    for s in ("_l", "_r"):
        A(ch, fig, "Bracer" + s, patch(fig, lambda f, s=s: f.tag == "arm" + s and f.ring == "wrist", 0.016),
          "boot_leather", "leather_tan", **kw)
        A(ch, fig, "Boot" + s, patch(fig, lambda f, s=s: f.tag == "leg" + s and f.ring == "ankle", 0.02),
          "boot_leather", "leather_tan", **kw)
    A(ch, fig, "Hood", fk["hood"](fig, depth=1.0), "wool_green", "leather_tan", atlas=atlas, thick=0.006, back="same")
    A(ch, fig, "Cloak", _back_cape(fig, 0.17, 1.05, drop=0.0, flare=0.3, curve=0.12, folds=0.028, wrap=0.07, hem=0.05),
      "wool_green", "leather_tan", atlas=atlas, thick=0.005, back="same")
    atlas.paint(ch)
    return ch, fig


def sorceress():
    fig = fk["Figure"]("Sorceress", dict(fk["HEROIC"], chest=0.95, shoulders=0.95, waist=0.85, hips=1.08, upperarm=0.9,
                                         forearm=0.95, hand=1.05, thigh=1.05, calf=1.0, foot=0.95, head=1.0, neck=0.95),
                       detail=0, head="female_heroic").build()
    fig.dress([
        ("boot_leather", lambda f: f.tag.startswith("foot")),
        ("linen", lambda f: f.tag.startswith("leg")),
        ("wool_crimson", lambda f: f.tag == "torso" or f.tag.startswith("arm")),
    ])
    atlas = fk["Atlas"](fig, 512, look=dict(hair="hair_auburn", eyes=(0.3, 0.5, 0.35), brow_weight=0.6,
                                            lips=(0.7, 0.36, 0.36)))
    ch = fig.realise()
    atlas.body(ch)
    A, patch = fk["armour"], fk["body_patch"]
    kw = dict(atlas=atlas, thick=0.006)
    A(ch, fig, "Skirt", patch(fig, lambda f: f.tag == "torso" and f.ring == "hip", 0.03), "wool_crimson", "gilt", **kw)
    A(ch, fig, "Sash", patch(fig, lambda f: f.tag == "torso" and f.ring == "pelvis", 0.034), "leather_tan", "gilt", **kw)
    for s in ("_l", "_r"):
        A(ch, fig, "Cuff" + s, patch(fig, lambda f, s=s: f.tag == "arm" + s and f.ring == "wrist", 0.016),
          "wool_crimson", "gilt", **kw)
    A(ch, fig, "Hair", fk["hair_long"](fig), "hair_auburn", None, atlas=atlas, thick=0.004, back="same")
    atlas.paint(ch)
    return ch, fig


BUILDERS = {"knight": knight, "ranger": ranger, "sorceress": sorceress}
built = {}
for key in BUILD:
    ch, fig = BUILDERS[key]()
    built[key] = ch
    ch.rig.location = (0, 0, 0)
    print(key, "parts", len(ch.parts), "tris", ch.triangles(), "body tris", len(fig.obj.data.polygons))
    if REVIEW_DIR:
        tag = REVIEW_TAG + key
        fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + "_body.png"),
                     views=((0, -1, 0.1), (1, -1, 0.3), (1, 0, 0.05), (0, 1, 0.15)), size=480)
        fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + "_head.png"),
                     views=((0, -1, 0.05), (0.8, -1, 0.2), (1, 0, 0.0)), size=420, focus=(Vector((0, -0.02, 1.64)), 0.2))
    if EXPORT:
        out = os.path.join(ROOT, "assets", "models", "characters", "facet_" + key + ".glb")
        ch.export(out, CLIPS)
        print("exported", out, os.path.getsize(out))
