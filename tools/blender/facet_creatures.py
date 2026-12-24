"""Facet creatures: Hollowed, Aetherials and other non-standard bodies on facet_kit.

Run in Blender through the MCP: set BUILD / EXPORT / REVIEW_DIR globals before exec.
Lore looks (user, 2026-12-05): Hollowed are half-unmade (chunks erased into white Mantle
static), Aetherials are crystal-and-light beings tinted blue/purple.
"""
import math
import os
import random
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = r"S:\projects\Project Aether"
fk = globals().get("fk") or {}
if "Figure" not in fk:
    exec(open(os.path.join(ROOT, "tools", "blender", "facet_kit.py"), encoding="utf-8").read(), fk)
kit = fk["kit"]
Surface, armour, panel, patch = fk["Surface"], fk["armour"], fk["panel"], fk["body_patch"]

BUILD = globals().get("BUILD", ["hollowed_unmade", "aetherial_shardling"])
EXPORT = globals().get("EXPORT", False)
REVIEW_DIR = globals().get("REVIEW_DIR")
REVIEW_TAG = globals().get("REVIEW_TAG", "")
CLIPS = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sword_Idle", "Sword_Attack", "Punch_Jab", "Punch_Cross", "Spell_Simple_Shoot", "Hit_Chest",
         "Death01"]

# emission strength per palette name (others don't glow)
GLOW = {"void_white": 0.9, "aether_core": 1.0, "aether_violet": 0.35, "aether_blue": 0.35, "eye_glow": 1.0,
        "aether_green": 0.4, "veil_glow": 0.9, "maw_violet": 0.8, "maw_void": 0.12}
CRYSTALS = ("aether_green", "aether_violet", "aether_blue")


# --- glow: an emission texture masked to the glowing parts ------------------------------

def glow_faces(atlas):
    """Before atlas.paint: (obj, poly index, strength) for every face with a glowing palette."""
    out = []
    for obj in atlas.parts:
        me = obj.data
        for p in me.polygons:
            name = me.materials[p.material_index].name
            pal = name[:-2] if name.endswith("_w") else name
            if pal in GLOW:
                out.append((obj, p.index, GLOW[pal]))
    return out


def add_glow(atlas, faces, static=False, extra=None):
    """After atlas.paint: emission image = atlas colour x mask, wired into the material."""
    S = atlas.size
    mask = np.zeros((S, S), np.float32)
    for obj, pi, k in faces:
        me = obj.data
        uvl = me.uv_layers.active
        li = list(me.polygons[pi].loop_indices)
        for j in range(1, len(li) - 1):
            tri = [tuple(uvl.data[x].uv) for x in (li[0], li[j], li[j + 1])]
            r = fk["_tri_pixels"](tri, S, S)
            if r is not None:
                ys, xs, _ = r
                mask[ys, xs] = np.maximum(mask[ys, xs], k)
    if extra is not None:
        mask = np.maximum(mask, extra)
    for _ in range(2):  # pad so filtering doesn't cut the glow edge
        mask = np.maximum(mask, np.maximum(np.roll(mask, 1, 0), np.roll(mask, 1, 1)))
    img = atlas.image_array.copy()
    if static:  # Mantle static: grain, broken scanlines and dark drop-outs in the void
        rng = np.random.default_rng(5)
        n = rng.random((S, S)).astype(np.float32)
        rows = rng.random((S, 1)).astype(np.float32)
        band = 0.8 + 0.35 * (np.sin(np.arange(S)[:, None] * 1.7) > 0.6) + 0.25 * (rows > 0.85)
        drop = (rng.random((S, S)) > 0.985).astype(np.float32)
        k = (0.62 + 0.38 * n) * band * (1 - 0.7 * drop)
        void = (mask >= 0.85)[..., None]
        img = np.where(void, np.clip(img * k[..., None], 0, 1), img)
        atlas.image_array = img
        _push(atlas)
    em = np.clip(img * mask[..., None], 0, 1)
    name = atlas.fig.name + "_glow"
    im = bpy.data.images.get(name)
    if im:
        bpy.data.images.remove(im)
    im = bpy.data.images.new(name, S, S, alpha=False)
    im.pixels = np.concatenate([em, np.ones((S, S, 1), np.float32)], 2).ravel()
    im.pack()
    im.filepath_raw = ""
    nt = atlas.material.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = im
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.0
    return im


def _push(atlas):
    S = atlas.size
    im = atlas.image
    im.pixels = np.concatenate([atlas.image_array, np.ones((S, S, 1), np.float32)], 2).ravel()
    im.pack()


def shade_cells(atlas, names, top=0.55, bottom=-0.35, bands=3):
    """Crystal light for gear cells: bright top, dark base, faceted bands."""
    S = atlas.size
    img = atlas.image_array
    for key in names:
        if key not in atlas.cells:
            continue
        x, y, w, h = atlas.cells[key]
        y0, y1, x0, x1 = int(y * S), int((y + h) * S), int(x * S), int((x + w) * S)
        t = np.linspace(0, 1, y1 - y0)[:, None]
        s = np.linspace(0, 1, x1 - x0)[None, :]
        facet = np.floor(s * bands * 2) % 2  # alternate faces around
        L = 1 + bottom + (top - bottom) * t + 0.12 * facet
        img[y0:y1, x0:x1] = np.clip(img[y0:y1, x0:x1] * L[..., None] + 0.25 * np.clip(t - 0.8, 0, 1)[..., None], 0, 1)
    _push(atlas)


# --- shards: rigid crystals between two points ----------------------------------------

def crystal(a, b, r, sides=5, waist=(0.3, 0.7), twist=0.0, flat=1.0):
    """Elongated crystal from a to b: point, two rings, point. Returns (verts, faces) in world space."""
    a, b = Vector(a), Vector(b)
    d = (b - a)
    axis = d.normalized()
    side = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))).normalized()
    up = side.cross(axis)
    verts = [a]
    for f in waist:
        c = a + d * f
        for k in range(sides):
            ang = 2 * math.pi * k / sides + twist
            verts.append(c + side * math.cos(ang) * r + up * math.sin(ang) * r * flat)
    verts.append(b)
    faces = []
    n = sides
    for k in range(n):
        k2 = (k + 1) % n
        faces.append((0, 1 + k2, 1 + k))
        faces.append((1 + k, 1 + k2, 1 + n + k2, 1 + n + k))
        faces.append((1 + n + k, 1 + n + k2, 1 + 2 * n))
    return verts, faces


def shard_surface(items):
    """items: [(verts, faces, bone)] -> one Surface; st from height along each item and angle."""
    s = Surface(wrap=True)
    for verts, faces, bone in items:
        base = len(s.co)
        c = sum(verts, Vector()) / len(verts)
        zs = [v.z for v in verts]
        z0, z1 = min(zs), max(zs)
        for v in verts:
            a = (math.atan2(v.y - c.y, v.x - c.x) / (2 * math.pi)) % 1.0
            w = bone if isinstance(bone, dict) else {bone: 1.0}
            s.v(v, w, (a, (v.z - z0) / ((z1 - z0) or 1)))
        for f in faces:
            fc = sum((verts[i] for i in f), Vector()) / len(f)
            s.f([base + i for i in f], fc - c)
    return s


def blob(c, radii, rng, n=6, rows=4, jag=0.25):
    """Jagged lumpy ellipsoid (closed): the void mass where flesh was."""
    c = Vector(c)
    verts = [c + Vector((0, 0, radii[2] * rng.uniform(1 - jag, 1)))]
    for r in range(1, rows):
        lat = math.pi * r / rows
        for k in range(n):
            az = 2 * math.pi * (k + 0.5 * (r % 2)) / n
            j = rng.uniform(1 - jag, 1 + jag * 0.5)
            verts.append(c + Vector((math.sin(lat) * math.cos(az) * radii[0] * j, math.sin(lat) * math.sin(az) * radii[1] * j,
                                     math.cos(lat) * radii[2] * j)))
    verts.append(c - Vector((0, 0, radii[2] * rng.uniform(1 - jag, 1))))
    faces, last = [], len(verts) - 1
    for k in range(n):
        faces.append((0, 1 + (k + 1) % n, 1 + k))
        faces.append((last - n + k, last - n + (k + 1) % n, last))
    for r in range(rows - 2):
        a, b = 1 + r * n, 1 + (r + 1) * n
        for k in range(n):
            k2 = (k + 1) % n
            if r % 2 == 0:
                faces += [(a + k, a + k2, b + k), (a + k2, b + k2, b + k)]
            else:
                faces += [(a + k, b + k2, b + k), (a + k, a + k2, b + k2)]
    return verts, faces


def vnoise3(p, seed=0):
    """Vectorised 3D value noise, p (n, 3) -> (n,) in 0..1."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)

    def h(x, y, z):
        v = (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (seed * 2654435761)
        v = (v ^ (v >> 13)) * 1274126177
        return ((v ^ (v >> 16)) & 0xFFFF) / 65535.0

    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = ((f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2]))
                out = out + w * h(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz)
    return out


def body_pixels(atlas, obj, polys):
    """(ys, xs, rest positions) for every texel the given polygons cover."""
    me = obj.data
    uvl = me.uv_layers.active
    co = np.array([v.co[:] for v in me.vertices])
    Y, X, P = [], [], []
    for pi in polys:
        li = list(me.polygons[pi].loop_indices)
        for j in range(1, len(li) - 1):
            ls = (li[0], li[j], li[j + 1])
            r = fk["_tri_pixels"]([tuple(uvl.data[x].uv) for x in ls], atlas.size, atlas.size)
            if r is None:
                continue
            ys, xs, bary = r
            vs = co[[me.loops[x].vertex_index for x in ls]]
            Y.append(ys)
            X.append(xs)
            P.append(bary @ vs)
    return np.concatenate(Y), np.concatenate(X), np.concatenate(P)


def static_uvs(atlas, obj, palette, cell="Static"):
    """Move the faces of one palette off the body charts into their own gear cell (planar map)."""
    me = obj.data
    uvl = me.uv_layers.active
    polys = [p for p in me.polygons if me.materials[p.material_index].name.startswith(palette)]
    if not polys:
        return
    x, y, w, h = atlas.cell(cell)
    pts = [me.vertices[me.loops[li].vertex_index].co for p in polys for li in p.loop_indices]
    u = [c.x + 0.6 * c.y for c in pts]
    v = [c.z for c in pts]
    u0, u1, v0, v1 = min(u), max(u), min(v), max(v)
    for p in polys:
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uvl.data[li].uv = (x + w * (0.05 + 0.9 * (c.x + 0.6 * c.y - u0) / ((u1 - u0) or 1)),
                               y + h * (0.05 + 0.9 * (c.z - v0) / ((v1 - v0) or 1)))


def paint_cracked(atlas, obj, polys, scale=11.0, dark=(0.3, 0.29, 0.34), glow=0.0):
    """Pallid mottling and a web of veins/cracks over the polys' texels (mirror-safe: uses |x|).
    Returns an emission mask for the cracks (glow > 0) or None."""
    ys, xs, P = body_pixels(atlas, obj, polys)
    P = P.copy()
    P[:, 0] = np.abs(P[:, 0])
    mott = vnoise3(P * 6.0, 1)
    ridge = 1 - np.abs(2 * vnoise3(P * scale, 2) - 1)
    ridge2 = 1 - np.abs(2 * vnoise3(P * scale * 2.3, 3) - 1)
    crack = np.clip(np.maximum(ridge ** 24, 0.6 * ridge2 ** 30), 0, 1)
    img = atlas.image_array
    c = img[ys, xs] * (0.86 + 0.22 * mott)[:, None]
    c = c * (1 - crack[:, None]) + np.array(dark, np.float32) * crack[:, None]
    img[ys, xs] = c
    mask = None
    if glow:
        mask = np.zeros((atlas.size, atlas.size), np.float32)
        hot = (ridge ** 60) * glow
        img[ys, xs] = img[ys, xs] * (1 - hot[:, None]) + np.array((0.95, 0.95, 1.0)) * hot[:, None]
        mask[ys, xs] = hot
    _push(atlas)
    return mask


# --- Hollowed: half-unmade -----------------------------------------------------------

ERASE = (  # (centre, radius): body cut away here, ringed with Mantle static
    (Vector((-0.6, 0.07, 1.41)), 0.07),   # right forearm: a band of static, the arm kept
    (Vector((0.13, -0.05, 1.18)), 0.085), # left ribs
    (Vector((-0.05, 0.02, 1.8)), 0.075),  # crown of the skull
    (Vector((0.1, -0.08, 0.62)), 0.06),   # left thigh
)


def _bone_scale(obj, rig, bone, k, axis_k=None):
    """Scale the vertices a bone owns (weight > 0.5) about its head."""
    gi = obj.vertex_groups[bone].index
    h = rig.data.bones[bone].head_local
    for v in obj.data.vertices:
        w = next((g.weight for g in v.groups if g.group == gi), 0.0)
        if w > 0.5:
            off = v.co - h
            v.co = h + Vector((off.x * k, off.y * k, off.z * (axis_k or k)))
    obj.data.update()


def hollowed_unmade():
    fig = fk["Figure"]("Unmade", dict(fk["NEUTRAL"], chest=0.86, waist=0.78, hips=0.92, shoulders=0.98, upperarm=0.78,
                                      forearm=0.82, hand=1.25, thigh=0.82, calf=0.8, foot=1.05, neck=0.85,
                                      cheekbones=1.3, jaw=0.85), detail=0, head="male").build()
    m = fig.m

    def centre(f):
        return sum((m.co[i] for i in f), Vector()) / len(f)

    def void(fi):
        return any((fi.c - c).length < r * 1.3 for c, r in ERASE)

    fig.dress([
        ("void_white", void),
        ("rag", lambda f: f.tag.startswith("leg") and f.c.z > 0.45),
        ("linen_dirty", lambda f: f.tag == "torso" and f.c.z < 1.45 or f.tag.startswith("arm") and abs(f.c.x) < 0.4),
    ], default="skin_hollowed")
    atlas = fk["Atlas"](fig, 512, look=dict(skin="skin_hollowed", hair="skin_hollowed", eyes=(0.92, 0.92, 0.95),
                                            brow_weight=0.3, lips=(0.45, 0.44, 0.44)))
    ch = fig.realise()
    _bone_scale(fig.obj, ch.rig, "hand_l", 1.45)  # one hand grown wrong
    atlas.body(ch)
    static_uvs(atlas, fig.obj, "void_white")  # the wounds are one-sided: off the mirrored charts
    kw = dict(atlas=atlas, thick=0.005, back="same")
    hz = m.co[fig.trows["hip"][0][0]].z
    hem = panel([Vector((0.16 * math.sin(a), 0.12 * -math.cos(a) + fig.mid_y, hz + 0.05)) for a in
                 [math.radians(-160 + 32 * k) for k in range(11)]], 0.3, None, 2,
                lambda f, t: {"pelvis": 1 - 0.7 * f, "thigh_l": 0.35 * f * (1 + t), "thigh_r": 0.35 * f * (1 - t)},
                out=(0, -1, 0), flare=0.15, hem=0.07, folds=0.01)
    armour(ch, fig, "Shirt", hem, "linen_dirty", None, **kw)
    gf = glow_faces(atlas)
    me = fig.obj.data
    names = [me.materials[p.material_index].name for p in me.polygons]
    skin = [i for i, n in enumerate(names) if n.startswith("skin")]
    cloth = [i for i, n in enumerate(names) if not n.startswith(("skin", "void"))]
    atlas.paint(ch)
    cracks = paint_cracked(atlas, fig.obj, skin, scale=26.0, glow=0.7)
    paint_cracked(atlas, fig.obj, cloth, scale=6.0, dark=(0.22, 0.2, 0.18))  # tears and grime
    add_glow(atlas, gf, static=True, extra=cracks)
    return ch, fig


def static_spots(atlas, spots, rim=0.3):
    """Erase gear in flush patches: texels within a ragged radius of a spot turn to white void
    (add_glow(static=True) grains it), ringed by a scorched rim. Gear only: the body charts are
    mirrored, so body wounds stay void faces (static_uvs). spots: [(centre, radius)] in rest space.
    Returns the emission mask."""
    S = atlas.size
    mask = np.zeros((S, S), np.float32)
    img = atlas.image_array
    for obj in atlas.parts:
        if obj is atlas.fig.obj or not len(obj.data.polygons):
            continue
        ys, xs, P = body_pixels(atlas, obj, range(len(obj.data.polygons)))
        ragged = 0.65 + 0.7 * vnoise3(P * 14.0, 7)
        d = np.full(len(P), 9.0)
        for c, r in spots:
            d = np.minimum(d, np.linalg.norm(P - np.array(c[:]), axis=1) / (r * ragged))
        void, ring = d < 1.0, (d >= 1.0) & (d < 1.0 + rim)
        img[ys[ring], xs[ring]] *= (0.25 + 0.75 * (d[ring] - 1.0) / rim)[:, None]
        img[ys[void], xs[void]] = (0.95, 0.95, 1.0)
        mask[ys[void], xs[void]] = 0.9
    _push(atlas)
    return mask


def _bone_stretch(obj, rig, bone, k):
    """Stretch the vertices a bone owns along the bone, from its head (wrong-length parts)."""
    gi = obj.vertex_groups[bone].index
    b = rig.data.bones[bone]
    h, ax = b.head_local, (b.tail_local - b.head_local).normalized()
    for v in obj.data.vertices:
        w = next((g.weight for g in v.groups if g.group == gi), 0.0)
        if w > 0.5:
            off = v.co - h
            along = off.dot(ax)
            v.co = h + off + ax * along * (k - 1) * min(1.0, (w - 0.5) * 2)
    obj.data.update()


def hollowed_remnant():
    """A Directorate soldier the Pale half unmade: the armour is erased in patches, white static
    where steel and cloth were; it still holds the line."""
    spots = [(Vector((0.1, -0.16, 1.3)), 0.12),    # left breast of the cuirass
             (Vector((-0.11, -0.04, 1.78)), 0.09), # right side of the sallet
             (Vector((0.02, -0.17, 0.84)), 0.1),   # tabard hem
             (Vector((-0.06, 0.15, 1.15)), 0.1)]   # back of the cuirass

    def extra(ch, fig, atlas):
        c = ros["hm"]["head_frame"](fig)  # white light in the visor slit
        fy = front_y(fig, c.z - 0.04, c.z + 0.06, 0.05) - 0.045
        eyes = []
        for s_ in (1, -1):
            v, f = crystal(Vector((s_ * 0.05, fy, c.z + 0.035)), Vector((s_ * 0.02, fy - 0.002, c.z + 0.035)), 0.007, sides=4)
            eyes.append((v, f, "Head"))
        armour(ch, fig, "Eyes", shard_surface(eyes), "void_white", None, atlas=atlas, thick=0.0)
        return glow_faces(atlas)

    def after(ch, fig, atlas, gf):
        add_glow(atlas, gf, static=True, extra=static_spots(atlas, spots))
    return ros["directorate_soldier"](extra, after, name="Remnant")


LURCH_ERASE = (
    (Vector((0.0, -0.08, 1.6)), 0.06),    # the jaw: no mouth
    (Vector((-0.12, 0.1, 1.38)), 0.08),   # right shoulder blade
    (Vector((0.13, -0.04, 1.2)), 0.05),   # left ribs
)


def hollowed_lurcher():
    """Wrong proportions: starved thin, a shrunken head, hands drawn out into long white-tipped claws."""
    fig = fk["Figure"]("Lurcher", dict(fk["NEUTRAL"], chest=0.78, waist=0.66, hips=0.84, shoulders=1.04, upperarm=0.66,
                                       forearm=0.7, hand=1.1, thigh=0.72, calf=0.68, foot=1.15, neck=0.7,
                                       cheekbones=1.4, jaw=0.75, head=0.86), detail=0, head="male").build()

    def void(fi):
        return any((fi.c - c).length < r * 1.3 for c, r in LURCH_ERASE)

    fig.dress([("void_white", void), ("rag", lambda f: f.tag.startswith("leg") and f.c.z > 0.7)],
              default="skin_hollowed")
    atlas = fk["Atlas"](fig, 512, look=dict(skin="skin_hollowed", hair="skin_hollowed", eyes=(0.95, 0.95, 1.0),
                                            brow_weight=0.2, lips=(0.4, 0.4, 0.42)))
    ch = fig.realise()
    for sfx in ("_l", "_r"):  # forearms drawn out (the hands slide down with them), then the fingers
        lo = ch.rig.data.bones["lowerarm" + sfx]
        shift = (lo.tail_local - lo.head_local) * 0.4
        _bone_stretch(fig.obj, ch.rig, "lowerarm" + sfx, 1.4)
        gi = fig.obj.vertex_groups["hand" + sfx].index
        for v in fig.obj.data.vertices:
            if next((g.weight for g in v.groups if g.group == gi), 0.0) > 0.5:
                v.co += shift
        _bone_stretch(fig.obj, ch.rig, "hand" + sfx, 2.1)
    fig.obj.data.update()
    atlas.body(ch)
    static_uvs(atlas, fig.obj, "void_white")
    hz = fig.m.co[fig.trows["hip"][0][0]].z
    loin = panel([Vector((0.14 * math.sin(a), 0.1 * -math.cos(a) + fig.mid_y, hz + 0.02)) for a in
                  [math.radians(-150 + 30 * k) for k in range(11)]], 0.24, None, 2,
                 lambda f, t: {"pelvis": 1 - 0.7 * f, "thigh_l": 0.35 * f * (1 + t), "thigh_r": 0.35 * f * (1 - t)},
                 out=(0, -1, 0), flare=0.1, hem=0.08, folds=0.012)
    armour(ch, fig, "Loin", loin, "rag", None, atlas=atlas, thick=0.005, back="same")
    claws = []
    for sfx, s_ in (("_l", 1), ("_r", -1)):  # white nails at the end of the drawn-out fingers
        h = fig.bone("hand" + sfx)
        for k, dy in enumerate((-0.03, -0.01, 0.01, 0.03)):
            base = h + Vector((s_ * (0.27 + 0.4 * 0.27), dy, -0.012))
            v, f = crystal(base, base + Vector((s_ * 0.13, dy * 0.4, -0.04)), 0.012, sides=3)
            claws.append((v, f, "hand" + sfx))
    armour(ch, fig, "Claws", shard_surface(claws), "bone", None, atlas=atlas, thick=0.0)
    gf = glow_faces(atlas)
    me = fig.obj.data
    names = [me.materials[p.material_index].name for p in me.polygons]
    skin = [i for i, n in enumerate(names) if n.startswith("skin")]
    atlas.paint(ch)
    cracks = paint_cracked(atlas, fig.obj, skin, scale=20.0, dark=(0.26, 0.25, 0.3), glow=0.8)
    add_glow(atlas, gf, static=True, extra=cracks)
    return ch, fig


def hollowed_hush():
    """A robed Hollowed whose face is gone to static, and whose hands are static too: it throws
    the Mantle's white noise from them."""
    fig = fk["Figure"]("Hush", dict(fk["NEUTRAL"], chest=0.9, waist=0.85, shoulders=0.95, upperarm=0.85, forearm=0.85,
                                    hand=1.15, neck=0.85), detail=0, head="male").build()
    hy = fig.bone("Head").y

    def face(f):
        return f.tag in ("head", "neck") and f.c.y < hy - 0.035 and f.c.z > fig.bone("Head").z - 0.02

    fig.dress([("void_white", lambda f: face(f) or f.tag.startswith("hand")),
               ("linen_dirty", lambda f: f.tag != "head" and f.tag != "neck")],
              default="skin_hollowed")
    atlas = fk["Atlas"](fig, 512, look=dict(skin="skin_hollowed", hair="skin_hollowed", eyes=(0.95, 0.95, 1.0)))
    ch = fig.realise()
    atlas.body(ch)
    static_uvs(atlas, fig.obj, "void_white")
    kw = dict(atlas=atlas, thick=0.005, back="same")
    armour(ch, fig, "Robe", _robe(fig, top_z=1.5, r_top=0.17, r_bot=0.3, hem=0.08), "rag", None, **kw)
    armour(ch, fig, "Hood", fk["hood"](fig, depth=1.15), "rag", None, **kw)
    gf = glow_faces(atlas)
    me = fig.obj.data
    cloth = [i for i, p in enumerate(me.polygons) if me.materials[p.material_index].name.startswith("linen")]
    atlas.paint(ch)
    paint_cracked(atlas, fig.obj, cloth, scale=6.0, dark=(0.22, 0.2, 0.18))
    for o in atlas.parts:
        if o.name.startswith(("Robe", "Hood")) or "Robe" in o.name or "Hood" in o.name:
            paint_cracked(atlas, o, range(len(o.data.polygons)), scale=5.0, dark=(0.2, 0.18, 0.16))
    spots = static_spots(atlas, [(Vector((0.1, -0.2, 0.75)), 0.07), (Vector((-0.12, 0.2, 1.0)), 0.08),
                                 (Vector((0.06, 0.05, 1.87)), 0.05)])
    add_glow(atlas, gf, static=True, extra=spots)
    return ch, fig


# --- Aetherial: crystal and light ---------------------------------------------------

def aetherial_shardling():
    """Floating crystal body: a shard per bone with gaps between, a glowing core, a halo."""
    fig = fk["Figure"]("Shardling", dict(fk["NEUTRAL"]), detail=0).build()
    ch = fk["Character"]("Shardling")
    atlas = fk["Atlas"](fig, 512, look=dict(eyes=(0.8, 0.8, 1.0)))
    B = fig.bone
    tail = lambda b: fig.bone(b, tail=True)

    def seg(b, r, a=0.12, z=0.88, sides=5, flat=1.0, to=None):
        h, t = B(b), (B(to) if to else tail(b))
        d = t - h
        return crystal(h + d * a, h + d * z, r, sides=sides, flat=flat) + (b,)

    limbs, plates, core, head = [], [], [], []
    for sfx, s in (("_l", 1), ("_r", -1)):
        limbs += [seg("upperarm" + sfx, 0.05), seg("lowerarm" + sfx, 0.042, flat=0.8),
                  seg("thigh" + sfx, 0.07), seg("calf" + sfx, 0.055, z=1.25)]
        hand = B("hand" + sfx)
        for k, dz in enumerate((-0.03, 0.0, 0.03)):
            tip = hand + Vector((s * 0.2, -0.02 + 0.02 * k, dz))
            v, f = crystal(hand + Vector((s * 0.03, 0, dz)), tip, 0.016, sides=4)
            limbs.append((v, f, "hand" + sfx))
        # shoulder spikes
        sh = B("upperarm" + sfx)
        for k, (dx, dz, ln) in enumerate(((0.02, 0.06, 0.2), (0.07, 0.03, 0.14), (-0.03, 0.05, 0.12))):
            base = sh + Vector((s * dx, 0.0, dz))
            tip = base + Vector((s * 0.35, 0.05 * (k - 1), 1.0)).normalized() * ln
            v, f = crystal(base, tip, 0.035, sides=4)
            plates.append((v, f, {"clavicle" + sfx: 0.6, "upperarm" + sfx: 0.4}))
    # torso: ribs of crystal around a hollow chest, the core inside
    ch_c = (B("spine_02") + B("spine_03")) / 2
    for k in range(7):
        ang = math.radians(-150 + 50 * k)
        dirv = Vector((math.sin(ang), -math.cos(ang), 0))
        a = ch_c + dirv * 0.13 + Vector((0, 0, -0.16))
        b = ch_c + dirv * 0.16 + Vector((0, 0, 0.17 - 0.04 * abs(math.cos(ang))))
        v, f = crystal(a, b, 0.04, sides=4, flat=0.6)
        plates.append((v, f, {"spine_02": 0.5, "spine_03": 0.5}))
    v, f = crystal(B("pelvis") + Vector((0, 0, 0.12)), B("pelvis") + Vector((0, 0, -0.14)), 0.12, sides=6)
    plates.append((v, f, "pelvis"))
    v, f = crystal(ch_c + Vector((0, 0, -0.09)), ch_c + Vector((0, 0, 0.11)), 0.075, sides=6, waist=(0.4, 0.6))
    core.append((v, f, "spine_03"))
    # head: a tall crystal with a band of light where the eyes would be
    hb = B("Head")
    v, f = crystal(hb + Vector((0, 0.0, -0.02)), hb + Vector((0, 0.01, 0.36)), 0.085, sides=6, waist=(0.25, 0.55))
    head.append((v, f, "Head"))
    eye = []
    v, f = crystal(hb + Vector((-0.07, -0.075, 0.1)), hb + Vector((0.07, -0.075, 0.1)), 0.015, sides=4, flat=0.5)
    eye.append((v, f, "Head"))
    # halo: shards floating in a ring behind the head
    halo = []
    hc = hb + Vector((0, 0.16, 0.16))
    for k in range(9):
        ang = 2 * math.pi * k / 9
        p = hc + Vector((math.cos(ang) * 0.24, 0, math.sin(ang) * 0.24))
        q = hc + Vector((math.cos(ang) * 0.33, 0, math.sin(ang) * 0.33))
        v, f = crystal(p, q, 0.018, sides=3)
        halo.append((v, f, {"Head": 0.5, "spine_03": 0.5}))
    kw = dict(atlas=atlas, thick=0.0)
    armour(ch, fig, "Limbs", shard_surface(limbs), "aether_blue", None, **kw)
    armour(ch, fig, "Plates", shard_surface(plates), "aether_violet", None, **kw)
    armour(ch, fig, "Head", shard_surface(head), "aether_violet", None, **kw)
    armour(ch, fig, "Halo", shard_surface(halo), "aether_blue", None, **kw)
    armour(ch, fig, "Core", shard_surface(core), "aether_core", None, **kw)
    armour(ch, fig, "Eyes", shard_surface(eye), "eye_glow", None, **kw)
    gf = glow_faces(atlas)
    atlas.paint(ch)
    shade_cells(atlas, ["Limbs", "Plates", "Head", "Halo"])
    add_glow(atlas, gf)
    return ch, fig


# --- quadrupeds -----------------------------------------------------------------------

ros = {"fk": fk, "LIBRARY": True}
exec(open(os.path.join(ROOT, "tools", "blender", "facet_roster.py"), encoding="utf-8").read(), ros)
qd = {}
exec(open(os.path.join(ROOT, "tools", "blender", "facet_quadruped.py"), encoding="utf-8").read(), qd)
Quad = qd["Quad"]

WOLF = dict(
    fur="fur_grey", belly="fur_belly", saddle="fur_dark",
    spine=[(0, 1.0, 0.44), (0, 0.86, 0.58), (0, 0.7, 0.71), (0, 0.52, 0.8), (0, 0.42, 0.81), (0, 0.12, 0.8),
           (0, -0.18, 0.84), (0, -0.42, 0.9), (0, -0.6, 1.0), (0, -0.85, 0.93)],
    jaw=((0, -0.64, 0.92), (0, -0.82, 0.875)),
    stations=[(0.0, 0.03, 0.03, 0.03), (0.8, 0.075, 0.08, 0.07), (1.8, 0.085, 0.09, 0.08), (3.0, 0.07, 0.075, 0.065),
              (3.6, 0.14, 0.14, 0.14), (4.3, 0.165, 0.16, 0.18), (5.2, 0.145, 0.15, 0.15), (6.0, 0.18, 0.18, 0.24),
              (6.7, 0.2, 0.2, 0.27), (7.2, 0.2, 0.24, 0.25), (7.6, 0.17, 0.2, 0.2), (8.0, 0.13, 0.135, 0.125),
              (8.3, 0.11, 0.11, 0.1), (8.55, 0.07, 0.075, 0.065), (8.85, 0.05, 0.05, 0.045), (9.0, 0.03, 0.035, 0.03)],
    hind=dict(joints=[(0.1, 0.38, 0.9), (0.12, 0.38, 0.76), (0.13, 0.26, 0.48), (0.12, 0.45, 0.2), (0.11, 0.42, 0.045)],
              radii=[0.1, (0.1, 0.13), 0.07, 0.045, 0.045], toe=0.08),
    front=dict(joints=[(0.11, -0.4, 0.92), (0.12, -0.4, 0.74), (0.12, -0.34, 0.46), (0.11, -0.37, 0.14),
                       (0.11, -0.39, 0.045)], radii=[0.09, (0.09, 0.11), 0.06, 0.04, 0.045], toe=0.08),
)

BOAR = dict(
    fur="hide_boar", belly="fur_brown", saddle="fur_dark",
    spine=[(0, 0.68, 0.48), (0, 0.62, 0.55), (0, 0.56, 0.6), (0, 0.48, 0.64), (0, 0.4, 0.64), (0, 0.1, 0.68),
           (0, -0.2, 0.74), (0, -0.42, 0.8), (0, -0.56, 0.72), (0, -0.86, 0.5)],
    jaw=((0, -0.6, 0.58), (0, -0.8, 0.46)),
    stations=[(0.0, 0.01, 0.01, 0.01), (1.0, 0.02, 0.02, 0.02), (2.0, 0.025, 0.025, 0.025), (3.0, 0.03, 0.03, 0.03),
              (3.5, 0.15, 0.16, 0.16), (4.3, 0.19, 0.19, 0.22), (5.2, 0.2, 0.2, 0.25), (6.0, 0.22, 0.24, 0.27),
              (6.8, 0.23, 0.3, 0.27), (7.3, 0.2, 0.26, 0.24), (7.8, 0.16, 0.2, 0.17), (8.2, 0.12, 0.15, 0.14),
              (8.6, 0.085, 0.1, 0.09), (8.95, 0.07, 0.07, 0.06), (9.0, 0.072, 0.072, 0.062)],
    hind=dict(joints=[(0.11, 0.36, 0.7), (0.13, 0.36, 0.58), (0.14, 0.27, 0.36), (0.12, 0.4, 0.15), (0.12, 0.38, 0.04)],
              radii=[0.1, (0.09, 0.12), 0.06, 0.04, 0.04], toe=0.05),
    front=dict(joints=[(0.12, -0.36, 0.72), (0.14, -0.36, 0.56), (0.14, -0.32, 0.32), (0.13, -0.35, 0.12),
                       (0.13, -0.36, 0.04)], radii=[0.11, (0.1, 0.12), 0.06, 0.04, 0.042], toe=0.05),
    anim=dict(swing=0.35),
)


def _ears(q, pts, mat, length=0.11, r=0.035, back=0.4):
    items = []
    for s in (1, -1):
        base = Vector((pts[0] * s, pts[1], pts[2]))
        tip = base + Vector((0.25 * s, back * 0.25, 1.0)).normalized() * length
        v, f = crystal(base, tip, r, sides=3, flat=0.45, waist=(0.15, 0.5))
        items.append((v, f, "Head"))
    q.part("Ears", items, mat)


def _eyes(q, pos, mat, r=0.014):
    items = []
    for s in (1, -1):
        c = Vector((pos[0] * s, pos[1], pos[2]))
        v, f = crystal(c + Vector((0, 0.018, 0.004)), c + Vector((0, -0.022, -0.003)), r, sides=4, flat=0.55)
        items.append((v, f, "Head"))
    q.part("Eyes", items, mat)


def _jaw(q, r=0.04, mat=None, flat=0.55):
    a, b = (Vector(p) for p in q.P["jaw"])
    v, f = crystal(a, b, r, sides=4, flat=flat, waist=(0.15, 0.75))
    q.part("Jaw", [(v, f, "jaw")], mat or q.P["fur"])


def _crest(q, u0, u1, n, height, mat, lean=0.5, r=0.025, dz=0.0, side=0.0):
    """Spikes of fur (or bone) along the top of the trunk from joint u0 to u1."""
    items = []
    for k in range(n):
        u = u0 + (u1 - u0) * k / max(1, n - 1)
        c, tan = q.trunk_point(u)
        st = min(q.P["stations"], key=lambda s_: abs(s_[0] - u))
        top = c + Vector((0, 0, st[2] * 0.85 + dz))
        for sx in ((0.0,) if not side else (side, -side)):
            base = top + Vector((sx, 0, -abs(sx) * 0.6))
            tip = base + (Vector((sx * 3, 0, 1.0)).normalized() + tan.normalized() * -lean).normalized() * height * (
                0.7 + 0.3 * math.sin(math.pi * k / max(1, n - 1)))
            v, f = crystal(base, tip, r, sides=3, flat=0.5, waist=(0.1, 0.4))
            items.append((v, f, q.trunk_w(u)))
    return items


def _paired_blades(q, name, mat, segments, bone="Head"):
    items = []
    for sign in (-1, 1):
        for a, b, radius in segments:
            start, end = (Vector((x * sign, y, z)) for x, y, z in (a, b))
            v, f = crystal(start, end, radius, sides=5, waist=(0.12, 0.56))
            items.append((v, f, bone))
    q.part(name, items, mat)


def crownthorn_stag():
    p = dict(WOLF, fur="fur_brown", saddle="hide_boar", glow={"eye_amber": 0.8})
    p["spine"] = BOAR["spine"][:4] + WOLF["spine"][4:7] + [
        (0, -0.39, 1.02), (0, -0.51, 1.31), (0, -0.76, 1.17)]
    p["stations"] = [(u, w * (0.32 if u <= 3 else 0.9), h, d)
                     for u, w, h, d in WOLF["stations"]]
    p["jaw"] = ((0, -0.54, 1.23), (0, -0.735, 1.126))
    q = Quad("CrownthornStag", p, fk).build()
    _jaw(q, 0.035)
    _eyes(q, (0.082, -0.596, 1.30), "eye_amber", 0.019)
    _paired_blades(q, "Ears", "fur_brown", [
        ((0.06, -0.48, 1.34), (0.26, -0.38, 1.44), 0.043)])
    _paired_blades(q, "Crown", "bone", [
        ((0.046, -0.53, 1.38), (0.19, -0.48, 1.59), 0.039),
        ((0.13, -0.5, 1.52), (0.43, -0.37, 1.68), 0.032),
        ((0.35, -0.405, 1.63), (0.54, -0.29, 1.88), 0.022),
        ((0.365, -0.40, 1.64), (0.335, -0.39, 1.94), 0.021),
        ((0.23, -0.46, 1.57), (0.185, -0.49, 1.83), 0.023),
        ((0.118, -0.51, 1.48), (0.16, -0.72, 1.67), 0.022)])
    _paired_blades(q, "Beard", "fur_belly", [
        ((0.035, -0.54, 1.21), (0.02, -0.55, 0.93), 0.048)])
    q.paint()
    return q.clips()


def maw_reaver():
    p = dict(BOAR, fur="fur_dark", belly="maw_void", saddle="maw_void",
             glow={"maw_violet": 1.0})
    p["stations"] = [(u, w * (1.28 if 5 < u < 8 else 1), h, d)
                     for u, w, h, d in BOAR["stations"]]
    q = Quad("MawReaver", p, fk).build()
    _jaw(q, 0.085, "maw_violet")
    _paired_blades(q, "Mandibles", "bone", [
        ((0.035, -0.68, 0.55), (0.27, -0.94, 0.46), 0.063),
        ((0.21, -0.87, 0.48), (0.24, -1.04, 0.74), 0.044),
        ((0.235, -1.01, 0.68), (0.12, -1.02, 0.84), 0.028)], "jaw")
    _paired_blades(q, "Fangs", "bone", [
        ((0.06, -0.82 + i * 0.043, 0.54 + i * 0.035),
         (0.085, -0.845 + i * 0.043, 0.4 + i * 0.045), 0.019) for i in range(4)])
    _paired_blades(q, "Eyes", "maw_violet", [
        ((0.043, -0.72 + i * 0.047, 0.675 + i * 0.043),
         (0.135, -0.66 + i * 0.047, 0.714 + i * 0.043), 0.024) for i in range(3)])
    q.part("Carapace", _crest(q, 5.1, 7.2, 5, 0.37, "bone", lean=0.9,
                               side=0.16, dz=-0.045, r=0.092), "bone")
    q.part("Rift", _crest(q, 4.8, 7.5, 8, 0.16, "maw_violet", r=0.05), "maw_violet")
    q.paint()
    return q.clips()


def beast_wolf():
    """Dire wolf: grey, dark saddle, pale belly, spiky ruff and back crest."""
    q = Quad("DireWolf", WOLF, fk).build()
    _jaw(q, 0.04)
    _ears(q, (0.065, -0.6, 1.08), "fur_dark", length=0.12, r=0.04)
    _eyes(q, (0.06, -0.7, 1.0), "eye_amber")
    q.part("Crest", _crest(q, 4.6, 7.7, 9, 0.1, "fur_dark", lean=0.8, r=0.03) + _crest(q, 7.2, 8.0, 4, 0.1, "fur_grey", lean=0.6,
                                                                                 side=0.1, dz=-0.08, r=0.035), "fur_dark")
    q.P["glow"] = {"eye_amber": 0.5}
    q.paint()
    q.clips()
    return q


def beast_boar():
    """Bristleback boar: heavy shoulders, low head, tusks, a bristle ridge."""
    q = Quad("Boar", BOAR, fk).build()
    _jaw(q, 0.05)
    _ears(q, (0.07, -0.5, 0.82), "hide_boar", length=0.09, r=0.04, back=1.2)
    _eyes(q, (0.075, -0.64, 0.72), "fur_dark", r=0.012)
    items = []
    for s in (1, -1):
        base = Vector((0.055 * s, -0.78, 0.5))
        v, f = crystal(base, base + Vector((0.06 * s, -0.04, 0.15)), 0.018, sides=4, waist=(0.15, 0.4))
        items.append((v, f, "jaw"))
    q.part("Tusks", items, "bone")
    q.part("Bristles", _crest(q, 4.0, 8.2, 12, 0.12, "fur_dark", lean=0.9, r=0.03), "fur_dark")
    q.paint()
    q.clips()
    return q


def beast_mawhound():
    """Maw-touched hound: the Maw fed on it and left a mouth. Its back is split open into a
    toothed void, debris hangs weightless over it, its legs have grown wrong."""
    P = dict(WOLF, fur="fur_dark", belly="fur_grey")
    P["stations"] = [s if not (5.0 <= s[0] <= 7.2) else (s[0], s[1], s[2], s[3], 0.0, "maw_void", s[2] * 1.15)
                     for s in WOLF["stations"]]
    P["hind"] = dict(WOLF["hind"], joints=[(x, y, z * (1.12 if i > 0 else 1)) for i, (x, y, z) in
                                           enumerate(WOLF["hind"]["joints"])])
    P["glow"] = {"maw_violet": 0.9, "maw_void": 0.15, "eye_glow": 1.0}
    q = Quad("MawHound", P, fk).build()
    _jaw(q, 0.04)
    _ears(q, (0.065, -0.6, 1.08), "fur_dark", length=0.07)
    _eyes(q, (0.06, -0.7, 1.0), "maw_violet", r=0.018)
    # bone teeth lining the split down the back, curling inward like a mouth
    teeth = []
    rng = random.Random(9)
    for k in range(9):
        u = 5.0 + 2.2 * k / 8
        c, tan = q.trunk_point(u)
        st = min(P["stations"], key=lambda s_: abs(s_[0] - u))
        for sx in (1, -1):
            base = c + Vector((sx * st[1] * 0.55, 0, st[2] * 0.62))
            tip = base + Vector((-sx * 0.35, rng.uniform(-0.1, 0.1), 1.0)).normalized() * rng.uniform(0.09, 0.15)
            v, f = crystal(base, tip, 0.022, sides=3, waist=(0.1, 0.35))
            teeth.append((v, f, q.trunk_w(u)))
    q.part("Teeth", teeth, "bone")
    # the gullet: a violet glow deep in the split
    c0, _t = q.trunk_point(5.2)
    c1, _t = q.trunk_point(7.0)
    v, f = crystal(c0 + Vector((0, 0, -0.03)), c1 + Vector((0, 0, -0.03)), 0.05, sides=5, flat=0.5)
    q.part("Gullet", [(v, f, {"spine_01": 0.5, "spine_02": 0.5})], "maw_violet")
    # weightless debris drifting above the wound
    rocks = []
    for k in range(6):
        u = 5.0 + 2.2 * rng.random()
        c, _t = q.trunk_point(u)
        p = c + Vector((rng.uniform(-0.18, 0.18), rng.uniform(-0.05, 0.05), rng.uniform(0.32, 0.6)))
        v, f = blob(p, (0.035, 0.03, 0.03), rng, n=5, rows=3, jag=0.3)
        rocks.append((v, f, q.trunk_w(u)))
    q.part("Debris", rocks, "fur_dark")
    q.paint()
    q.clips()
    return q


def review_quad(q, tag):
    q.pose("Walk_Loop", 0.3)
    fk["review"]([q.rig], os.path.join(REVIEW_DIR, tag + ".png"),
                 views=((0, -1, 0.15), (1, -0.8, 0.3), (1, 0, 0.05), (0, 1, 0.2)), size=420)
    q.pose("Bite", 0.4)
    fk["review"]([q.rig], os.path.join(REVIEW_DIR, tag + "_bite.png"), views=((1, -0.6, 0.15), (-0.6, -1, 0.3)), size=420)
    q.rig.animation_data.action = None


# --- taken over: Aetherial growths ------------------------------------------------------

def growth(base, normal, rng, count=4, size=0.16, spread=0.55, r=0.03):
    """A cluster of crystals bursting out of a surface: [(palette, verts, faces)]."""
    n = Vector(normal).normalized()
    out = []
    for k in range(count):
        d = (n + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * spread).normalized()
        ln = size * rng.uniform(0.45, 1.0) * (1.25 if k == 0 else 1.0)
        b = Vector(base) + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * r * 0.6
        v, f = crystal(b - d * 0.02, b + d * ln, r * rng.uniform(0.7, 1.2) * (1.3 if k == 0 else 1.0), sides=5,
                       waist=(0.12, 0.6), twist=rng.uniform(0, 1))
        out.append((CRYSTALS[(k + rng.randrange(3)) % 3], v, f))
    return out


def grow_parts(add, sites, seed=11, r=0.03):
    """sites: [(base, normal, weights, count, size)] -> add(name, items, palette) per crystal colour."""
    rng = random.Random(seed)
    by = {}
    for base, normal, w, count, size in sites:
        for pal, v, f in growth(base, normal, rng, count, size, r=r):
            by.setdefault(pal, []).append((v, f, w))
    for pal, items in by.items():
        add("Growth_" + pal.split("_")[1], items, pal)


def aether_touched_bandit():
    """A raider the Aether is taking over: crystal clusters erupting from shoulder, back, arm, skull."""
    def extra(ch, fig, atlas):
        B = fig.bone
        sites = [(B("upperarm_r") + Vector((-0.02, 0.0, 0.07)), (-0.4, 0.1, 1.0), {"clavicle_r": 0.5, "upperarm_r": 0.5}, 7, 0.34),
                 (B("spine_03") + Vector((0.05, 0.12, 0.02)), (0.3, 1.0, 0.5), "spine_03", 6, 0.3),
                 (B("spine_01") + Vector((-0.08, 0.1, 0.0)), (-0.5, 1.0, 0.1), "spine_01", 4, 0.2),
                 ((B("lowerarm_l") + B("hand_l")) / 2 + Vector((0, 0.0, 0.04)), (0.1, 0.2, 1.0), "lowerarm_l", 4, 0.18),
                 (B("Head") + Vector((0.07, 0.0, 0.12)), (0.7, 0.2, 0.6), "Head", 4, 0.17)]
        grow_parts(lambda n, it, pal: armour(ch, fig, n, shard_surface(it), pal, None, atlas=atlas, thick=0.0), sites, r=0.045)
        return glow_faces(atlas)

    def after(ch, fig, atlas, gf):
        shade_cells(atlas, ["Growth_" + p.split("_")[1] for p in CRYSTALS])
        add_glow(atlas, gf)
    return ros["bandit"](extra, after, name="AetherBandit")


def beast_crystalwolf():
    """Wolf the Aether has taken: crystal growths along the spine, shoulder, one foreleg, the brow."""
    P = dict(WOLF, fur="fur_grey", belly="fur_belly", saddle="fur_dark")
    P["glow"] = {"aether_green": 0.45, "aether_violet": 0.4, "aether_blue": 0.4, "eye_glow": 1.0}
    q = Quad("CrystalWolf", P, fk).build()
    _jaw(q, 0.04)
    _ears(q, (0.065, -0.6, 1.08), "fur_dark", length=0.12, r=0.04)
    _eyes(q, (0.06, -0.7, 1.0), "eye_glow")
    sites = []
    for u, dx, n, cnt, sz in ((7.1, 0.06, (0.4, 0.2, 1.0), 5, 0.24), (6.2, -0.05, (-0.3, 0.3, 1.0), 4, 0.2),
                              (5.2, 0.04, (0.2, 0.3, 1.0), 3, 0.15), (4.3, -0.06, (-0.4, 0.4, 1.0), 4, 0.18)):
        c, _t = q.trunk_point(u)
        st = min(P["stations"], key=lambda s_: abs(s_[0] - u))
        sites.append((c + Vector((dx, 0, st[2] * 0.8)), n, q.trunk_w(u), cnt, sz))
    sh = Vector(WOLF["front"]["joints"][2])
    sites.append((sh + Vector((0.05, 0.0, 0.05)), (1.0, 0.1, 0.3), {"upperarm_l": 0.5, "lowerarm_l": 0.5}, 3, 0.12))
    sites.append((Vector((-0.04, -0.68, 1.06)), (-0.4, -0.2, 1.0), "Head", 2, 0.09))
    grow_parts(lambda n, it, pal: q.part(n, it, pal), sites, seed=5)
    q.paint()
    q.clips()
    return q


# --- pure cosmic forms (UAL rig, no body: rigid pieces that float) -------------------------

def maw_gape():
    """A pure Maw-being: a mouth with no face. A ring of teeth round a void that drinks light,
    an obsidian husk, debris caught in its wrong gravity, tendrils for arms, nothing below."""
    fig = fk["Figure"]("MawGape", dict(fk["NEUTRAL"]), detail=0).build()
    ch = fk["Character"]("MawGape")
    atlas = fk["Atlas"](fig, 512)
    B, T = fig.bone, (lambda b: fig.bone(b, tail=True))
    rng = random.Random(21)
    C = Vector((0, -0.09, 1.42))
    teeth, rim, husk, debris, tend = [], [], [], [], []
    for k in range(16):
        a = 2 * math.pi * k / 16
        d = Vector((math.cos(a), 0, math.sin(a)))
        w = {"Head": 0.6, "spine_03": 0.4} if d.z > 0.2 else "spine_03"
        p = C + d * 0.27
        v, f = crystal(p, p - d * rng.uniform(0.1, 0.16) + Vector((0, -0.04, 0)), 0.03, sides=4, waist=(0.15, 0.45))
        teeth.append((v, f, w))
        v, f = crystal(C + d * 0.24 + Vector((0, 0.02, 0)), C + d * 0.36 + Vector((0, 0.06, 0)), 0.06, sides=4, flat=0.6)
        rim.append((v, f, w))
    v, f = crystal(C + Vector((0, 0.02, 0)), C + Vector((0, 0.16, 0)), 0.25, sides=10, waist=(0.2, 0.5))
    void = [(v, f, "spine_03")]
    v, f = crystal(C + Vector((0, -0.04, 0)), C + Vector((0, 0.01, 0)), 0.08, sides=6)
    core = [(v, f, "spine_03")]
    for b0, b1, r in (("spine_01", "spine_02", 0.13), ("pelvis", "spine_01", 0.11)):
        for k in range(5):
            a = math.radians(-160 + 80 * k)
            dv = Vector((math.sin(a), math.cos(a) * 0.6 + 0.3, 0))
            v, f = crystal(B(b0) + dv * r, B(b1) + dv * r * 1.25 + Vector((0, 0, 0.05)), 0.05, sides=4, flat=0.6)
            husk.append((v, f, b0))
    for k in range(4):  # hanging shards instead of legs
        x = (-0.12, -0.04, 0.05, 0.12)[k]
        v, f = crystal(B("pelvis") + Vector((x, 0.02, 0.02)), Vector((x * 1.3, 0.05, rng.uniform(0.25, 0.5))), 0.045,
                       sides=4, waist=(0.15, 0.4))
        husk.append((v, f, {"pelvis": 0.6, "thigh_l" if x > 0 else "thigh_r": 0.4}))
    for k in range(11):
        a = 2 * math.pi * k / 11 + rng.uniform(-0.2, 0.2)
        p = C + Vector((math.cos(a) * rng.uniform(0.45, 0.6), rng.uniform(0.05, 0.2), math.sin(a) * rng.uniform(0.45, 0.6)))
        v, f = blob(p, (0.04, 0.035, 0.035), rng, n=5, rows=3, jag=0.35)
        debris.append((v, f, {"spine_03": 0.6, "Head": 0.4}))
    for sfx in ("_l", "_r"):
        for b in ("upperarm", "lowerarm"):
            v, f = crystal(B(b + sfx), T(b + sfx), 0.045 if b == "upperarm" else 0.035, sides=4, waist=(0.15, 0.7))
            tend.append((v, f, b + sfx))
        s = 1 if sfx == "_l" else -1
        for kk, dz in enumerate((-0.03, 0.0, 0.03)):
            h = B("hand" + sfx)
            v, f = crystal(h, h + Vector((s * 0.3, -0.03 + 0.03 * kk, dz - 0.02)), 0.018, sides=3)
            tend.append((v, f, "hand" + sfx))
    kw = dict(atlas=atlas, thick=0.0)
    for name, items, pal in (("Teeth", teeth, "bone"), ("Rim", rim, "obsidian"), ("Void", void, "maw_void"),
                             ("Core", core, "maw_violet"), ("Husk", husk, "obsidian"), ("Debris", debris, "obsidian"),
                             ("Tendrils", tend, "obsidian")):
        armour(ch, fig, name, shard_surface(items), pal, None, **kw)
    gf = glow_faces(atlas)
    atlas.paint(ch)
    shade_cells(atlas, ["Rim", "Husk", "Debris", "Tendrils"], top=0.9, bottom=-0.2)
    add_glow(atlas, gf)
    return ch, fig


def _robe(fig, top_z=1.45, bot_z=0.12, r_top=0.16, r_bot=0.34, n=12, rows=5, hem=0.06):
    s = Surface(wrap=True)
    y0 = fig.mid_y
    grid = []
    for r in range(rows + 1):
        f = r / rows
        z = top_z + (bot_z - top_z) * f
        rad = r_top + (r_bot - r_top) * f ** 1.3
        row = []
        for k in range(n):
            a = 2 * math.pi * k / n
            x, y = math.sin(a) * rad, -math.cos(a) * rad * 0.85 + y0
            zz = z - (hem * (k % 2) if r == rows else 0.0)
            side = "thigh_l" if x > 0 else "thigh_r"
            w = {"spine_03": max(0.0, 1 - 2.5 * f), "spine_01": max(0.0, 1 - abs(f - 0.35) * 3), "pelvis": max(0.0, 1 - abs(f - 0.6) * 3),
                 side: max(0.0, (f - 0.55) * 1.6)}
            w = {b_: v_ for b_, v_ in w.items() if v_ > 0} or {"pelvis": 1.0}
            row.append(s.v(Vector((x, y, zz)), w, (k / n, 1 - f)))
        grid.append(row)
    for a_, b_ in zip(grid, grid[1:]):
        for k in range(n):
            k2 = (k + 1) % n
            mid = (s.co[a_[k]] + s.co[b_[k2]]) / 2
            s.f((a_[k], a_[k2], b_[k2], b_[k]), mid - Vector((0, y0, mid.z)))
    return s


def _mask(c, facing, w, rx=0.07, rz=0.09, depth=0.03):
    """Blank porcelain face: a shallow lens facing `facing`."""
    d = Vector(facing).normalized()
    v, f = crystal(Vector(c) + d * depth * 0.2, Vector(c) - d * depth, 1.0, sides=8, waist=(0.4, 0.6))
    # crystal() made a disc of radius 1 around the axis: squash it to a face oval
    side = d.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(d).normalized()
    out = []
    for p in v:
        q = p - Vector(c)
        a, b, z = q.dot(side), q.dot(up), q.dot(d)
        out.append(Vector(c) + side * a * rx + up * b * rz + d * z)
    return out, f, w


def veilborne_chorister():
    """A pure Veilborne: an empty choir robe that feeds on memory at the moment of death. A blank
    mask in the hood, the masks of those it has eaten singing in a ring behind it."""
    fig = fk["Figure"]("Chorister", dict(fk["NEUTRAL"]), detail=0).build()
    ch = fk["Character"]("Chorister")
    atlas = fk["Atlas"](fig, 512)
    B, T = fig.bone, (lambda b: fig.bone(b, tail=True))
    kw = dict(atlas=atlas, thick=0.005, back="same")
    armour(ch, fig, "Robe", _robe(fig), "veil_cloth", "veil_glow", **kw)
    armour(ch, fig, "Hood", fk["hood"](fig, size=1.1, depth=1.25, peak=0.07), "veil_cloth", "veil_glow", **kw)
    hb = B("Head")
    masks, eyes, sleeves, fingers = [], [], [], []
    v, f, w = _mask(hb + Vector((0, -0.09, 0.1)), (0, -1, 0), "Head")
    masks.append((v, f, w))
    for s_ in (1, -1):
        v, f = crystal(hb + Vector((s_ * 0.045, -0.118, 0.12)), hb + Vector((s_ * 0.02, -0.12, 0.115)), 0.008, sides=4)
        eyes.append((v, f, "Head"))
    hc = hb + Vector((0, 0.2, 0.12))
    for k in range(7):  # the choir of eaten faces
        a = math.radians(-75 + 25 * k)
        p = hc + Vector((math.sin(a) * 0.36, abs(math.sin(a)) * -0.05, math.cos(a) * 0.36))
        facing = Vector((math.sin(a) * 0.4, -1, math.cos(a) * 0.3))
        v, f, w = _mask(p, facing, {"Head": 0.4, "spine_03": 0.6}, rx=0.05, rz=0.065)
        masks.append((v, f, w))
    for sfx in ("_l", "_r"):
        s_ = 1 if sfx == "_l" else -1
        for b, r0 in (("upperarm", 0.07), ("lowerarm", 0.09)):
            v, f = crystal(B(b + sfx) - (T(b + sfx) - B(b + sfx)) * 0.05, T(b + sfx), r0, sides=6, waist=(0.2, 0.9))
            sleeves.append((v, f, b + sfx))
        h = B("hand" + sfx)
        for kk, dz in enumerate((-0.025, 0.0, 0.025)):
            v, f = crystal(h, h + Vector((s_ * 0.22, -0.02 + 0.02 * kk, dz - 0.03)), 0.012, sides=3)
            fingers.append((v, f, "hand" + sfx))
    armour(ch, fig, "Sleeves", shard_surface(sleeves), "veil_cloth", None, atlas=atlas, thick=0.0)
    armour(ch, fig, "Masks", shard_surface(masks), "porcelain", None, atlas=atlas, thick=0.0)
    armour(ch, fig, "Fingers", shard_surface(fingers), "porcelain", None, atlas=atlas, thick=0.0)
    armour(ch, fig, "Eyes", shard_surface(eyes), "veil_glow", None, atlas=atlas, thick=0.0)
    # dark inside the hood so the mask floats in shadow
    v, f = crystal(hb + Vector((0, -0.02, 0.1)), hb + Vector((0, 0.06, 0.1)), 0.1, sides=8)
    armour(ch, fig, "Shadow", shard_surface([(v, f, "Head")]), "maw_void", None, atlas=atlas, thick=0.0)
    gf = glow_faces(atlas)
    atlas.paint(ch)
    add_glow(atlas, gf)
    return ch, fig


# --- touched humanoids ------------------------------------------------------------------

def front_y(fig, z0, z1, half=0.04):
    """The body's front surface (min y) along the midline between heights z0..z1."""
    pts = [p.y for p in fig.m.co if abs(p.x) < half and z0 <= p.z <= z1]
    return min(pts) if pts else front_y(fig, z0 - 0.04, z1 + 0.04, half * 2)


def drop_part(ch, atlas, key):
    """Remove a dressed piece and free its gear cell (touched variants trade gear for growths)."""
    gone = [o for o in ch.parts if o.name.split(".")[0].endswith(key)]
    for o in gone:
        ch.parts.remove(o)
        if o in atlas.parts:
            atlas.parts.remove(o)
        bpy.data.objects.remove(o)
    x0, y0, cw, chh = atlas.cells.pop(key)
    gx, gy, gw, gh = fk["CHARTS"]["gear"]
    c, r = round((x0 - gx) / (gw / 4)), round((y0 - gy) / (gh / 4))
    atlas._cell_used.discard((c, r))


def maw_touched_soldier():
    """A Directorate soldier the Maw fed on: its chest opened into a toothed mouth, debris drifting up."""
    def extra(ch, fig, atlas):
        rng = random.Random(4)
        z = fig.m.co[fig.trows["armpit"][0][0]].z - 0.06
        C = Vector((0.0, front_y(fig, z - 0.05, z + 0.05) - 0.045, z))
        teeth, debris = [], []
        for k in range(10):
            a = 2 * math.pi * k / 10
            d = Vector((math.cos(a) * 0.8, 0, math.sin(a)))
            p = C + d * 0.12
            v, f = crystal(p, p - d * 0.08 + Vector((0, -0.04, 0)), 0.022, sides=3)
            teeth.append((v, f, "spine_03"))
        v, f = crystal(C + Vector((0, -0.005, 0)), C + Vector((0, 0.06, 0)), 0.125, sides=8)
        void = [(v, f, "spine_03")]
        for k in range(6):
            p = C + Vector((rng.uniform(-0.25, 0.25), rng.uniform(-0.1, 0.1), rng.uniform(0.25, 0.55)))
            v, f = blob(p, (0.03, 0.025, 0.025), rng, n=5, rows=3, jag=0.35)
            debris.append((v, f, {"spine_03": 0.7, "Head": 0.3}))
        for name, items, pal in (("MawTeeth", teeth, "bone"), ("MawVoid", void, "maw_violet"), ("Slit_r", debris, "blackened")):
            armour(ch, fig, name, shard_surface(items), pal, None, atlas=atlas, thick=0.0)
        return glow_faces(atlas)
    return ros["directorate_soldier"](extra, lambda ch, fig, atlas, gf: add_glow(atlas, gf), name="MawSoldier")


def veil_touched_guard(colour="wool_ochre"):
    """A watchman the Choir has started to take: a porcelain mask grown over his face, veil
    ribbons trailing from the hat, light where his eyes were."""
    def extra(ch, fig, atlas):
        drop_part(ch, atlas, "TabardBack")  # the veil ribbons hang where the back panel was
        hb = fig.bone("Head")
        c = ros["hm"]["head_frame"](fig)  # nose ring: the kettle band sits ~0.065 above it
        fy = front_y(fig, c.z - 0.06, c.z + 0.04, 0.05) - 0.01
        v, f, w = _mask(Vector((0, fy, c.z - 0.02)), (0, -1, 0), "Head", rx=0.075, rz=0.06, depth=0.03)
        eyes = []
        for s_ in (1, -1):
            v2, f2 = crystal(Vector((s_ * 0.045, fy - 0.004, c.z + 0.012)), Vector((s_ * 0.02, fy - 0.006, c.z + 0.008)), 0.009, sides=4)
            eyes.append((v2, f2, "Head"))
        armour(ch, fig, "Mask", shard_surface([(v, f, w)]), "porcelain", None, atlas=atlas, thick=0.0)
        armour(ch, fig, "VeilEyes", shard_surface(eyes), "veil_glow", None, atlas=atlas, thick=0.0)
        rib = []
        for k, x in enumerate((-0.15, -0.05, 0.06, 0.16)):
            pts = [Vector((x, 0.16 + 0.02 * k, hb.z + 0.08)), Vector((x * 1.1, 0.2, hb.z - 0.35 - 0.06 * k))]
            v3, f3 = crystal(pts[0], pts[1], 0.05, sides=4, flat=0.15, waist=(0.1, 0.8))
            rib.append((v3, f3, {"Head": 0.5, "spine_03": 0.5}))
        armour(ch, fig, "Tabard_r", shard_surface(rib), colour, None, atlas=atlas, thick=0.0)  # shares the tabard cell
        return glow_faces(atlas)
    return ros["freehold_guard"](colour, extra=extra, after=lambda ch, fig, atlas, gf: add_glow(atlas, gf), name="VeilGuard")


QUADS = {"beast_wolf": beast_wolf, "beast_boar": beast_boar, "maw_hound": beast_mawhound,
         "crystal_wolf": beast_crystalwolf, "crownthorn_stag": crownthorn_stag, "maw_reaver": maw_reaver}
BUILDERS = {"hollowed_unmade": hollowed_unmade, "hollowed_remnant": hollowed_remnant, "hollowed_lurcher": hollowed_lurcher,
            "hollowed_hush": hollowed_hush, "aetherial_shardling": aetherial_shardling,
            "aether_bandit": aether_touched_bandit, "maw_gape": maw_gape, "veilborne_chorister": veilborne_chorister,
            "maw_soldier": maw_touched_soldier, "veil_guard": veil_touched_guard}


COMBAT_FAMILY = {"hollowed_unmade": "brawler", "hollowed_remnant": "armed", "hollowed_lurcher": "brawler",
                 "hollowed_hush": "caster", "aetherial_shardling": "brawler", "aether_bandit": "armed",
                 "maw_gape": "caster", "veilborne_chorister": "caster", "maw_soldier": "armed", "veil_guard": "armed"}

def combat_clips(rig, key):
    """Pose-to-pose combat clips (keyframe_clips.humanoid_clips) for this build key, by family."""
    kc = {"ROOT": ROOT}
    exec(open(os.path.join(ROOT, "tools", "blender", "keyframe_clips.py"), encoding="utf-8").read(), kc)
    return kc["humanoid_clips"](rig, COMBAT_FAMILY[key]) if key in COMBAT_FAMILY else []


def review(ch, tag, clip="Idle_Loop", t=0.3, head_z=1.62):
    fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + "_head.png"),
                 views=((0, -1, 0.05), (0.8, -1, 0.2), (0, 1, 0.1)), size=360, focus=(Vector((0, -0.02, head_z)), 0.3))
    fk["pose"](ch, clip, t)
    fk["review"]([ch.rig], os.path.join(REVIEW_DIR, tag + ".png"),
                 views=((0, -1, 0.1), (1, -1, 0.3), (1, 0, 0.05), (0, 1, 0.15)), size=420)
    ch.rig.animation_data.action = None


built = {}
for key in BUILD:
    if key in QUADS:
        q = QUADS[key]()
        built[key] = q
        print(key, "tris", q.triangles())
        if REVIEW_DIR:
            review_quad(q, REVIEW_TAG + key)
        if EXPORT:
            out = os.path.join(ROOT, "assets", "models", "creatures", "facet_" + key + ".glb")
            q.export(out)
            print("exported", out, os.path.getsize(out))
        continue
    if key not in BUILDERS:
        continue
    ch, fig = BUILDERS[key]()
    built[key] = ch
    ch.rig.location = (0, 0, 0)
    print(key, "parts", len(ch.parts), "tris", ch.triangles())
    if REVIEW_DIR:
        review(ch, REVIEW_TAG + key, "Idle_Loop" if key in ("hollowed_unmade", "hollowed_lurcher", "hollowed_hush", "maw_gape", "veilborne_chorister") else "Sword_Idle")
    if EXPORT:
        out = os.path.join(ROOT, "assets", "models", "characters", "facet_" + key + ".glb")
        ch.export(out, CLIPS + combat_clips(ch.rig, key))
        print("exported", out, os.path.getsize(out))
