"""Facet bosses: named fights built on facet_kit (one 512 atlas, WC3-style low poly).

Run in Blender through the MCP: set BUILD / EXPORT / REVIEW_DIR globals before exec.
Exports assets/models/characters/facet_<key>.glb.
"""
import math
import os
import random
from mathutils import Matrix, Vector

ROOT = r"S:\projects\Project Aether"
fk = globals().get("fk") or {}
if "Figure" not in fk:
    exec(open(os.path.join(ROOT, "tools", "blender", "facet_kit.py"), encoding="utf-8").read(), fk)
cr = {"fk": fk, "BUILD": []}
exec(open(os.path.join(ROOT, "tools", "blender", "facet_creatures.py"), encoding="utf-8").read(), cr)
ros = cr["ros"]
kit = fk["kit"]
lathe, prism = kit["lathe"], kit["prism"]
Surface, armour, panel, patch = fk["Surface"], fk["armour"], fk["panel"], fk["body_patch"]
crystal, shard_surface = cr["crystal"], cr["shard_surface"]

BUILD = globals().get("BUILD", ["aurelia"])
EXPORT = globals().get("EXPORT", False)
REVIEW_DIR = globals().get("REVIEW_DIR")
REVIEW_TAG = globals().get("REVIEW_TAG", "")
CLIPS = ["Idle_Loop", "Walk_Loop", "Spell_Simple_Enter", "Spell_Simple_Idle_Loop", "Spell_Simple_Shoot", "Sword_Attack",
         "Hit_Chest", "Death01"]

STAFF_DIR = Vector((0.672, -0.647, 0.361)).normalized()  # rest-pose dir that Idle_Loop turns to (-0.25, -0.2, 1)
# her four elements, top strand to bottom: frost, storm, fire, earth (Entangling Roots)
ELEMENTS = ("frost_ice", "aether_violet", "ember", "aether_green")
cr["GLOW"].update({"ember": 0.9, "frost_ice": 0.8, "aether_violet": 0.8, "aether_green": 0.7, "gem_fire": 0.8})


def _ring_z(fig, name):
    return fig.m.co[fig.trows[name][0][0]].z


def _back_y(fig):
    return max(fig.m.co[i].y for i in fig.trows["shoulder"][0])


def strands(fig, rng, segs=6):
    """Wings of elemental power: on each side a fan of tapering ribbons from between the shoulder
    blades, rising outward and sagging at the ends, uneven, the elements mixed, each tip forked into
    two wisps. Returns {palette: Surface}."""
    root = Vector((0, _back_y(fig) + 0.05, _ring_z(fig, "shoulder") - 0.06))
    surfs = {e: Surface() for e in ELEMENTS}
    for side in (1, -1):
        mix = list(ELEMENTS) * 2
        rng.shuffle(mix)
        for i, el_name in enumerate(mix):
            s = surfs[el_name]
            elev = 84 - i * 13.5 + rng.uniform(-6, 6)
            L = (1.0 + 0.38 * math.sin(math.pi * min(1.0, (i + 0.5) / 6.5))) * rng.uniform(0.85, 1.12)
            e = math.radians(elev)
            d0 = Vector((side * math.cos(e), 0.45 + rng.uniform(-0.12, 0.12), math.sin(e)))
            sag = (0.34 + 0.12 * (1 - elev / 84)) * rng.uniform(0.8, 1.2)
            phase = rng.uniform(0, math.pi * 2)
            path = []
            for k in range(segs + 1):
                t = k / segs
                p = root + Vector((side * 0.03, 0, 0)) + d0 * L * t + Vector((0, 0.12 * t, -sag * L * t * t))
                p += Vector((0, 0, 0.035 * math.sin(phase + t * 5.0) * t))  # a slow ripple along it
                path.append(p)
            w0 = 0.04 * rng.uniform(0.75, 1.15)
            ids = []
            for k, p in enumerate(path[:-1]):
                t = k / segs
                tan = (path[k + 1] - path[max(k - 1, 0)]).normalized()
                wv = tan.cross(Vector((0, 1, 0))).normalized()
                w = w0 * (1 - t) ** 0.7 + 0.006
                ids.append((s.v(p + wv * w, {"spine_03": 1.0}, (0.0, t)), s.v(p - wv * w, {"spine_03": 1.0}, (1.0, t)),
                            wv, tan))
            for (a0, a1, _, _), (b0, b1, _, _) in zip(ids, ids[1:]):
                s.f((a0, b0, b1, a1) if side > 0 else (a1, b1, b0, a0), Vector((0, 1, 0)))
            # forked tip: two wisps of unequal length either side of a notch
            a0, a1, wv, tan = ids[-1]
            end, seg = path[-1], (path[-1] - path[-2]).length
            tl = s.v(end + wv * 0.035 + tan * seg * rng.uniform(0.2, 0.6), {"spine_03": 1.0}, (0.0, 1.0))
            tr = s.v(end - wv * 0.03 - tan * seg * rng.uniform(0.0, 0.3), {"spine_03": 1.0}, (1.0, 1.0))
            notch = s.v((s.co[a0] + s.co[a1]) / 2 + tan * seg * 0.35, {"spine_03": 1.0}, (0.5, 1.0 - 1.0 / segs * 0.6))
            for f in ((a0, notch, a1), (a0, tl, notch), (notch, tr, a1)):
                s.f(f if side > 0 else tuple(reversed(f)), Vector((0, 1, 0)))
    return surfs


def strand_ripple_uv(obj, root, seed=0):
    """UV2 for the strand ripple shader: x = 0 at the root to 1 at the tip, y = a phase per strand
    (each mesh island, both faces of a two-sided ribbon sharing it)."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    seen, isl = set(), {}
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, comp = [v], []
        seen.add(v.index)
        while stack:
            x = stack.pop()
            comp.append(x)
            for e in x.link_edges:
                o = e.other_vert(x)
                if o.index not in seen:
                    seen.add(o.index)
                    stack.append(o)
        far = max(comp, key=lambda q: (q.co - root).length)
        key = (round(far.co.x, 2), round(far.co.z, 2))
        ph = (math.sin(key[0] * 127.1 + key[1] * 311.7 + seed) * 43758.5453) % 1.0
        d0 = min((q.co - root).length for q in comp)
        d1 = max((q.co - root).length for q in comp)
        for q in comp:
            isl[q.index] = (((q.co - root).length - d0) / ((d1 - d0) or 1.0), ph)
    bm.free()
    me = obj.data
    active = me.uv_layers.active
    uv2 = me.uv_layers.get("Ripple") or me.uv_layers.new(name="Ripple")
    me.uv_layers.active = active
    for loop in me.loops:
        uv2.data[loop.index].uv = isl[loop.vertex_index]


def glow_core(atlas, names):
    """Strand cells (s across the ribbon, t along it): a white-hot core down the middle, colour at
    the edges, fading toward the tip."""
    import numpy as np
    S = atlas.size
    img = atlas.image_array
    for key in names:
        x, y, w, h = atlas.cells[key]
        y0, y1, x0, x1 = int(y * S), int((y + h) * S), int(x * S), int((x + w) * S)
        s = np.linspace(0, 1, x1 - x0)[None, :]
        t = np.linspace(0, 1, y1 - y0)[:, None]
        core = np.exp(-((s - 0.5) / 0.16) ** 2) * (0.35 + 0.65 * t)
        base = img[y0:y1, x0:x1].mean(axis=(0, 1))
        col = base[None, None, :] * (0.75 + 0.25 * t)[..., None]
        img[y0:y1, x0:x1] = np.clip(col * (1 - core[..., None]) + core[..., None], 0, 1)
    cr["_push"](atlas)


def collar_wings(fig):
    """Two tall flared blades rising from the collar beside the hood."""
    cz = _ring_z(fig, "collar")
    by = _back_y(fig) - 0.04
    top = max(fig.m.co[i].z for i in fig.m.loops["crown"]) + 0.16
    s = Surface()
    rows = 4
    for side in (1, -1):
        b0 = Vector((side * 0.08, by, cz + 0.01))
        b1 = Vector((side * 0.19, by + 0.03, cz - 0.03))
        tip = Vector((side * 0.3, by + 0.06, top))
        grid = []
        for r in range(rows + 1):
            f = r / rows
            bulge = Vector((side * 0.07 * math.sin(math.pi * f), 0, 0))
            inner = b0.lerp(tip, f ** 1.2) + bulge * 0.4
            outer = b1.lerp(tip, f) + bulge
            w = {"spine_03": 0.75, "neck_01": 0.25}
            grid.append((s.v(inner, w, (0.0, f)), s.v(outer, w, (1.0, f))))
        for (a0, a1), (b0_, b1_) in zip(grid, grid[1:]):
            s.f((a0, a1, b1_, b0_) if side > 0 else (a1, a0, b0_, b1_), Vector((side * 0.4, -1, 0)))
    return s


def ears(fig):
    """Long swept-back pointed ears through the hood's sides."""
    c = ros["hm"]["head_frame"](fig)
    items = []
    for side in (1, -1):
        base = c + Vector((side * 0.06, 0.04, 0.0))
        tip = base + Vector((side * 0.17, 0.07, 0.07))
        v, f = crystal(base, tip, 0.026, sides=4, waist=(0.2, 0.45), flat=0.3)
        items.append((v, f, "Head"))
    return shard_surface(items)


def staff():
    """Two-metre staff in grip space (+Z tip): black shaft, four gilt claws gripping a fire crystal."""
    claws = []
    for k in range(4):
        a = math.pi / 2 * k + math.pi / 4
        v, f, fl = prism([(0.012, 0.9), (0.06, 0.95), (0.115, 1.03), (0.13, 1.14), (0.09, 1.22), (0.1, 1.13),
                          (0.075, 1.04), (0.035, 0.98), (0.0, 0.95)], 0.012)
        ca, sa = math.cos(a), math.sin(a)
        claws.append(([(x * ca - y * sa, x * sa + y * ca, z) for x, y, z in v], f, fl))
    return {
        "blackened": [lathe([(-0.85, 0.0), (-0.83, 0.019), (0.88, 0.017), (0.9, 0.0)], 6, False)],
        "gilt": [lathe([(0.84, 0.0), (0.85, 0.026), (0.93, 0.03), (0.95, 0.0)], 6, False),
                 lathe([(-0.9, 0.0), (-0.84, 0.024), (-0.78, 0.0)], 6, False)] + claws,
        "gem_fire": [lathe([(0.98, 0.0), (1.08, 0.055), (1.22, 0.0)], 4, False)],
    }


def aurelia():
    rng = random.Random(7)
    fig = fk["Figure"]("Aurelia", dict(fk["HEROIC"], chest=0.95, shoulders=0.98, waist=0.8, hips=1.06, upperarm=0.9,
                                       forearm=0.94, hand=1.05, thigh=1.04, calf=1.0, foot=0.95, head=1.0, neck=1.0),
                       detail=0, head="female_heroic").build()
    fig.dress([
        ("blackened", lambda f: f.tag.startswith(("foot", "hand", "leg", "arm")) or f.tag == "torso"),
    ], default="skin_azure")
    atlas = fk["Atlas"](fig, 512, look=dict(skin="skin_azure", hair="hair_dark", eyes=(0.45, 1.0, 0.45), brow_weight=0.9,
                                            lips=(0.45, 0.05, 0.12)))
    ch = fig.realise()
    atlas.body(ch)
    kw = dict(atlas=atlas, thick=0.007)
    armour(ch, fig, "Cuirass", patch(fig, lambda f: f.tag == "torso" and f.ring in
                                     ("pelvis", "hip", "waist", "ribs", "bust", "armpit", "shoulder"), 0.02,
                                     lambda co, n: 0.012 * max(0.0, -n.y) * max(0.0, 1 - abs(co.z - 1.3) / 0.12)),
           "blackened", "gilt", **kw)
    for s_ in (1, -1):
        sfx = "_l" if s_ > 0 else "_r"
        for i, surf in enumerate(fk["pauldron"](fig, s_, size=1.25, lames=0, n=8, rows=2)):
            armour(ch, fig, f"Pauldron{i}{sfx}", surf, "crimson_plate", "gilt", **kw)
        armour(ch, fig, "Vambrace" + sfx, patch(fig, lambda f, sfx=sfx: f.tag == "arm" + sfx and f.ring == "wrist", 0.02),
               "blackened", "gilt", **kw)
        armour(ch, fig, "Greave" + sfx, patch(fig, lambda f, sfx=sfx: f.tag == "leg" + sfx and f.ring in ("knee", "ankle"),
               0.022), "blackened", "gilt", **kw)
    hz = _ring_z(fig, "hip")
    fy = min(fig.m.co[i].y for i in fig.trows["hip"][0]) - 0.03
    tab = panel([Vector((x, fy, hz + 0.03)) for x in (-0.11, -0.037, 0.037, 0.11)], 0.58, None, 3,
                lambda f, t: {"pelvis": 1 - 0.6 * f, "thigh_l": 0.3 * f * (1 + t), "thigh_r": 0.3 * f * (1 - t)},
                point=0.12, out=(0, -1, 0), curve=0.02)
    armour(ch, fig, "Tabard", tab, "crimson_silk", "gilt", atlas=atlas, thick=0.005, back="same")
    ry = max(fig.m.co[i].y for i in fig.trows["hip"][0]) + 0.03
    flaps = panel([Vector((x, ry, hz + 0.03)) for x in (-0.17, -0.085, 0.0, 0.085, 0.17)], 0.8, None, 4,
                  lambda f, t: {"pelvis": 1 - 0.6 * f, "thigh_l": 0.3 * f * (1 + t), "thigh_r": 0.3 * f * (1 - t)},
                  out=(0, 1, 0), flare=0.5, curve=0.08, folds=0.02, wrap=0.06, hem=0.12)
    armour(ch, fig, "Flaps", flaps, "crimson_silk", "gilt", atlas=atlas, thick=0.005, back="same")
    armour(ch, fig, "Hood", fk["hood"](fig, size=1.06, depth=1.15, peak=0.07), "cloth_black", "gilt",
           atlas=atlas, thick=0.006, back="same")
    armour(ch, fig, "Wings", collar_wings(fig), "crimson_plate", "gilt", **kw)
    armour(ch, fig, "Ears", ears(fig), "skin_azure", None, atlas=atlas, thick=0.0)
    strand_objs = [armour(ch, fig, "Strand_" + el_name, surf, el_name, None, atlas=atlas, thick=0.0, back="same")
                   for el_name, surf in strands(fig, rng).items()]
    # held upright: grip +Z along STAFF_DIR (rest pose) stands the staff up in Idle_Loop, leaning out and forward
    m = Matrix.Translation(ros["GRIP_R"]) @ Vector((0, 0, 1)).rotation_difference(STAFF_DIR).to_matrix().to_4x4()
    for mat, meshes in staff().items():
        armour(ch, fig, "Staff_" + mat, ros["solid_surface"](meshes, m, "hand_r"), mat, None, atlas=atlas, thick=0.0)
    gf = cr["glow_faces"](atlas)
    atlas.paint(ch)
    cr["shade_cells"](atlas, ["Staff_gem_fire"], top=0.9, bottom=-0.2)
    glow_core(atlas, ["Strand_" + e for e in ELEMENTS])
    root = Vector((0, _back_y(fig) + 0.05, _ring_z(fig, "shoulder") - 0.06))
    for o in strand_objs:
        strand_ripple_uv(o, root)
    cr["add_glow"](atlas, gf)
    return ch, fig


BUILDERS = {"aurelia": aurelia}


def review(ch, tag, clip="Idle_Loop", t=0.3, head_z=1.66):
    fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + "_head.png"),
                 views=((0, -1, 0.05), (0.8, -1, 0.2), (0, 1, 0.1)), size=360, focus=(Vector((0, -0.02, head_z)), 0.32))
    fk["pose"](ch, clip, t)
    fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + ".png"),
                 views=((0, -1, 0.1), (1, -1, 0.3), (1, 0, 0.05), (0, 1, 0.15)), size=420)
    ch.rig.animation_data.action = None


built = {}
for key in BUILD:
    ch, fig = BUILDERS[key]()
    built[key] = ch
    ch.rig.location = (0, 0, 0)
    print(key, "parts", len(ch.parts), "tris", ch.triangles())
    if REVIEW_DIR:
        review(ch, REVIEW_TAG + key)
    if EXPORT:
        out = os.path.join(ROOT, "assets", "models", "characters", "facet_" + key + ".glb")
        ch.export(out, CLIPS)
        print("exported", out, os.path.getsize(out))
