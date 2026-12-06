"""Low-poly (WC3-budget) versions of hero characters, baked from the full hero build.

The hero build (hero_characters.py, 30k+ tris) is only the bake source. The low model is:
- the base body re-imported and decimated, with the face kept denser than the rest;
- silhouette parts (hair, plates, panels, staff) decimated copies of the hero parts;
- fitted gear (cuirass, greaves, gloves, belt...) not as geometry at all: it is baked onto the body.
Everything shares one UV atlas (face islands enlarged) and one texture: colour, AO and a painted
top-down light are baked from the hero parts, then halved to the final size. Glow ribbons stay a
separate mesh with their own additive material.

Run in Blender after hero_characters.py has built the hero in the same scene, with the hero module
namespace as HK: exec this file with globals LOW (a spec dict), EXPORT and REVIEW_DIR set.
Exports assets/models/characters/low_<key>.glb (budget category facet_boss / facet_character).
"""
import math
import os
import random

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HK = bpy.app.driver_namespace["HK"]
ROOT = HK["ROOT"]


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def _only_selected(obs, active=None):
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in obs:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = active or obs[0]


def decimate(ob, ratio, group=None):
    m = ob.modifiers.new("LowDec", "DECIMATE")
    m.ratio = ratio
    m.use_symmetry = True
    m.symmetry_axis = "X"
    if group:
        m.vertex_group = group  # weight 1 = decimate freely, lower = keep more
    _only_selected([ob])
    bpy.ops.object.modifier_apply(modifier="LowDec")
    return ob


def copy_part(name, new, ratio=None):
    src = bpy.data.objects[name]
    o = src.copy()
    o.data = src.data.copy()
    o.name = new
    bpy.context.scene.collection.objects.link(o)
    o.hide_set(False)
    o.hide_render = False
    return decimate(o, ratio) if ratio else o


def hair_shell(name, new, centre, body, around=16, rows=10, top=88, bottom=-62, radius=0.4, smooth=3, lift=0.003):
    """WC3-style hair: one smooth shell over the outside of a card-built hairstyle. Rays cast
    inward from a sphere round the head find the outermost hair; directions that miss (the face,
    below the tips) leave holes. The strand detail comes back in the bake."""
    src = bpy.data.objects[name]
    dg = bpy.context.evaluated_depsgraph_get()
    bvh = BVHTree.FromObject(src, dg)
    inv = src.matrix_world.inverted()
    bo = bpy.data.objects[body]
    body_bvh = BVHTree.FromObject(bo, dg)
    binv = bo.matrix_world.inverted()
    c = Vector(centre)
    grid = []
    for r in range(rows + 1):
        el = math.radians(top + (bottom - top) * r / rows)
        row = []
        for a in range(around):
            az = 2 * math.pi * a / around
            d = Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))  # a=0 faces +Y (back)
            o = c + d * radius
            hit = bvh.ray_cast(inv @ o, (inv.to_3x3() @ -d).normalized())
            skin = body_bvh.ray_cast(binv @ o, (binv.to_3x3() @ -d).normalized())
            if hit[0] and skin[0]:
                # hair only counts if the ray reaches it before the skin (not back hair seen through the face)
                if (bo.matrix_world @ skin[0] - o).length < (src.matrix_world @ hit[0] - o).length - 0.002:
                    hit = (None,)
            row.append((src.matrix_world @ hit[0] - c).length + lift if hit[0] else None)
        grid.append(row)
    # smooth the radius over neighbours that hit, so layered cards don't make it lumpy
    for _ in range(smooth):
        nxt = []
        for r, row in enumerate(grid):
            out = []
            for a, v in enumerate(row):
                if v is None:
                    out.append(None)
                    continue
                nb = [grid[rr][(a + da) % around] for rr, da in ((r, 1), (r, -1), (r - 1, 0), (r + 1, 0)) if 0 <= rr <= rows]
                nb = [x for x in nb if x is not None]
                out.append(0.5 * v + 0.5 * sum(nb) / len(nb) if nb else v)
            nxt.append(out)
        grid = nxt
    bm = bmesh.new()
    verts = {}
    for r, row in enumerate(grid):
        el = math.radians(top + (bottom - top) * r / rows)
        for a, v in enumerate(row):
            if v is not None:
                az = 2 * math.pi * a / around
                d = Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))
                verts[r, a] = bm.verts.new(c + d * v)
    cap = bm.verts.new(c + Vector((0, 0, sum(x for x in grid[0] if x) / max(1, sum(1 for x in grid[0] if x)))))
    for a in range(around):
        b = (a + 1) % around
        if (0, a) in verts and (0, b) in verts:
            bm.faces.new((cap, verts[0, b], verts[0, a]))
        for r in range(rows):
            q = [(r, a), (r + 1, a), (r + 1, b), (r, b)]
            if all(k in verts for k in q):
                bm.faces.new([verts[k] for k in q])
    bm.normal_update()
    for f in bm.faces:
        if f.normal.dot(f.calc_center_median() - c) < 0:
            f.normal_flip()
    bmesh.ops.transform(bm, matrix=inv, verts=bm.verts[:])  # into the source object's space
    me = bpy.data.meshes.new(new)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(new, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = src.parent
    ob.matrix_parent_inverse = src.matrix_parent_inverse
    ob.matrix_basis = src.matrix_basis
    for p in me.polygons:
        p.use_smooth = True
    # weights from the nearest source vertex
    kd = __import__("mathutils").kdtree.KDTree(len(src.data.vertices))
    for v in src.data.vertices:
        kd.insert(v.co, v.index)
    kd.balance()
    names = {g.index: g.name for g in src.vertex_groups}
    for v in me.vertices:
        _, i, _ = kd.find(v.co)
        for g in src.data.vertices[i].groups:
            n = names[g.group]
            vg = ob.vertex_groups.get(n) or ob.vertex_groups.new(name=n)
            vg.add([v.index], g.weight, "REPLACE")
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = src.parent
    return ob


def low_body(rig, base, ratio, face_keep):
    """Fresh base body on the hero's rig, decimated; front-of-head faces keep more triangles."""
    objs = HK["import_gltf"](os.path.join(HK["DATA"], base + "_FullBody.gltf"))
    meshes = [o for o in objs if o.type == "MESH"]
    body = max(meshes, key=lambda o: len(o.data.vertices))
    eyes = next((o for o in meshes if o.name.startswith("Eyes")), None)
    keep = [body] + ([eyes] if eyes else [])
    for o in objs:
        if o not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
    for o in keep:
        mw = o.matrix_world.copy()
        o.parent = rig
        o.matrix_world = mw
        for m in list(o.modifiers):
            o.modifiers.remove(m)
    body.name = "Lo_Body"
    head = body.vertex_groups["Head"].index
    vg = body.vertex_groups.new(name="lo_dec")
    for v in body.data.vertices:
        w = sum(g.weight for g in v.groups if g.group == head)
        front = (body.matrix_world @ v.co).y < 0
        vg.add([v.index], face_keep if (w > 0.5 and front) else 1.0, "REPLACE")
    back = spine_back(rig, body)
    decimate(body, ratio, "lo_dec")
    body.vertex_groups.remove(body.vertex_groups["lo_dec"])
    if eyes:
        eyes.name = "Lo_Eyes"
        decimate(eyes, 0.06)
    return [body] + ([eyes] if eyes else []), back


def spine_back(rig, body):
    """Back surface y at spine_03 height, from the undecimated base (for the strand roots)."""
    spine3 = rig.matrix_world @ rig.data.bones["spine_03"].head_local
    bvh = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())
    hit = bvh.ray_cast(Vector((0, 1.0, spine3.z)), Vector((0, -1, 0)))
    return hit[0].y, spine3


def join(obs, name, mat):
    """One mesh; the face attribute lo_part keeps each face's source part index (for the bake)."""
    for i, o in enumerate(obs):
        a = o.data.attributes.new("lo_part", "INT", "FACE")
        a.data.foreach_set("value", [i] * len(o.data.polygons))
        o.data.materials.clear()
        while o.data.uv_layers:
            o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name="UVMap")
    _only_selected(obs)
    bpy.ops.object.join()
    ob = obs[0]
    ob.name = name
    used = {ob.vertex_groups[g.group].name for v in ob.data.vertices for g in v.groups if g.weight > 0}
    for n in [g.name for g in ob.vertex_groups if g.name not in used]:
        ob.vertex_groups.remove(ob.vertex_groups[n])
    ob.data.materials.append(mat)
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = ob.parent
    return ob


def _uv_islands(bm, uv):
    key = {}
    for f in bm.faces:
        for lp in f.loops:
            key.setdefault((lp.vert.index, tuple(round(c, 6) for c in lp[uv].uv)), []).append(f.index)
    parent = list(range(len(bm.faces)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    # faces sharing an edge with matching UVs on both ends are one island
    for e in bm.edges:
        fs = e.link_faces
        for a in range(len(fs) - 1):
            fa, fb = fs[a], fs[a + 1]
            same = all(
                ([lp[uv].uv for lp in fa.loops if lp.vert == v][0] - [lp[uv].uv for lp in fb.loops if lp.vert == v][0]).length < 1e-6
                for v in e.verts)
            if same:
                parent[find(fa.index)] = find(fb.index)
    out = {}
    for f in bm.faces:
        out.setdefault(find(f.index), []).append(f)
    return list(out.values())


def unwrap(ob, face_scale, head_parts=(0,)):
    """Smart-project everything, then re-project the head WC3-style: the face as one front-planar
    island (enlarged by face_scale) and the back of the head as one back-planar island."""
    _only_selected([ob])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004, area_weight=0.0)
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    me, mw = ob.data, ob.matrix_world
    rot = mw.to_3x3().normalized()
    head = ob.vertex_groups["Head"].index
    part = [0] * len(me.polygons)
    me.attributes["lo_part"].data.foreach_get("value", part)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    uv = bm.loops.layers.uv.active
    dl = bm.verts.layers.deform.active

    def uv_area(f):
        pts = [lp[uv].uv for lp in f.loops]
        return abs(sum(pts[i].x * pts[i - 1].y - pts[i - 1].x * pts[i].y for i in range(len(pts)))) / 2
    rest = [f for f in bm.faces if part[f.index] not in head_parts]
    density = math.sqrt(sum(map(uv_area, rest)) / max(sum(f.calc_area() for f in rest), 1e-9))
    front, back = [], []
    for f in bm.faces:
        if part[f.index] in head_parts and all(v[dl].get(head, 0.0) > 0.5 for v in f.verts):
            ny = (rot @ f.normal).y
            if ny < -0.3:
                front.append(f)
            elif ny > 0.3:
                back.append(f)
    for faces, sx, k in ((front, 1.0, face_scale), (back, -1.0, 1.0)):
        for f in faces:
            for lp in f.loops:
                co = mw @ lp.vert.co
                lp[uv].uv = Vector((sx * co.x, co.z)) * density * k + Vector((5.0 if sx > 0 else 7.0, 0))
    bm.to_mesh(me)
    bm.free()
    ts = bpy.context.scene.tool_settings
    sync = ts.use_uv_select_sync
    ts.use_uv_select_sync = True  # pack every face, not only the UVs smart_project left selected
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=False, margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    ts.use_uv_select_sync = sync
    us = [d.uv for d in me.uv_layers.active.data]
    assert all(-1e-3 <= c <= 1.001 for u in us for c in u), "UVs left outside 0..1 after packing"
    return len(front), len(back)


# --- bake: every channel through an emission swap, world space -----------------------------------

def _emit_copy(mat, channel):
    """A copy of a source material whose surface emits one channel: colour (albedo incl. metal),
    ao, or the world normal mapped to 0..1."""
    m = mat.copy()
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output)
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    p = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if channel == "color":
        src = None
        if p:
            lk = p.inputs["Base Color"].links
            if lk:
                src = lk[0].from_socket
            else:
                em.inputs["Color"].default_value = p.inputs["Base Color"].default_value
        if src is not None:
            nt.links.new(src, em.inputs["Color"])
    elif channel == "mask":
        em.inputs["Color"].default_value = (1, 1, 1, 1)
    elif channel == "ao":
        ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
        ao.samples = 16
        ao.inputs["Distance"].default_value = 0.25
        nt.links.new(ao.outputs["AO"], em.inputs["Color"])
    elif channel == "glow":
        # emission colour x strength / 8, so the brightest source glow (strength ~6) stays under 1
        if p and p.inputs["Emission Strength"].default_value > 0:
            c = p.inputs["Emission Color"].default_value
            k = p.inputs["Emission Strength"].default_value / 8.0
            em.inputs["Color"].default_value = (c[0] * k, c[1] * k, c[2] * k, 1)
        else:
            em.inputs["Color"].default_value = (0, 0, 0, 1)
    elif channel == "pos":
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        nt.links.new(geo.outputs["Position"], em.inputs["Color"])
    else:
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        mad = nt.nodes.new("ShaderNodeVectorMath")
        mad.operation = "MULTIPLY_ADD"
        mad.inputs[1].default_value = (0.5, 0.5, 0.5)
        mad.inputs[2].default_value = (0.5, 0.5, 0.5)
        nt.links.new(geo.outputs["Normal"], mad.inputs[0])
        nt.links.new(mad.outputs[0], em.inputs["Color"])
    return m


def _plain_material(name, rgba):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = rgba
    return m


def _subset(low, keep_parts):
    """A temporary copy of the low mesh holding only the faces of the given parts."""
    ob = low.copy()
    ob.data = low.data.copy()
    ob.name = "LowBakeSubset"
    bpy.context.scene.collection.objects.link(ob)
    part = [0] * len(ob.data.polygons)
    ob.data.attributes["lo_part"].data.foreach_get("value", part)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if part[f.index] not in keep_parts], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    for attr in ("visible_diffuse", "visible_glossy", "visible_transmission", "visible_shadow", "visible_volume_scatter"):
        setattr(ob, attr, False)  # the low mesh must not shadow the sources' AO
    return ob


def dilate(rgb, mask, steps=10):
    """Grow covered texels into empty ones (average of covered neighbours), so seams don't bleed black."""
    rgb, mask = rgb.copy(), mask.copy()
    for _ in range(steps):
        acc = np.zeros_like(rgb)
        cnt = np.zeros(mask.shape, np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            m = np.roll(np.roll(mask, dy, 0), dx, 1)
            acc += np.roll(np.roll(rgb, dy, 0), dx, 1) * m[..., None]
            cnt += m
        grow = (~mask) & (cnt > 0)
        rgb[grow] = acc[grow] / cnt[grow][:, None]
        mask = mask | grow
    return rgb, mask


def bake_low(low, groups, size, samples=16):
    """groups: (part indices, source object names, cage extrusion). Each group of low faces bakes
    only from its own sources, so a panel never picks up the body behind it."""
    sc = bpy.context.scene
    prev_engine = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    mat = low.data.materials[0]
    mat.use_nodes = True
    nt = mat.node_tree
    tex = nt.nodes.get("LowBakeTarget") or nt.nodes.new("ShaderNodeTexImage")
    tex.name = "LowBakeTarget"
    nt.nodes.active = tex
    rays = ("visible_diffuse", "visible_glossy", "visible_transmission", "visible_shadow", "visible_volume_scatter")
    for o in bpy.data.objects:
        if o.name.startswith("Lo_"):
            for attr in rays:
                setattr(o, attr, False)  # low meshes must not shadow the sources' AO
    maps = {c: np.zeros((size, size, 3), np.float32) for c in ("color", "ao", "normal", "pos", "glow")}
    cover = np.zeros((size, size), bool)
    partmap = np.full((size, size), -1, np.int32)
    for parts, names, extrusion in groups:
        sources = [bpy.data.objects[n] for n in names]
        sub = _subset(low, parts)
        for o in sources:
            o.hide_render = False  # hidden sources bake as nothing
        saved = {o.name: [s.material for s in o.material_slots] for o in sources}
        got = None
        for channel in ("mask",) + tuple(maps):
            img = bpy.data.images.new("lowbake_" + channel, size, size, alpha=True, float_buffer=True)
            img.colorspace_settings.name = "Non-Color"
            tex.image = img
            swaps = {}
            for o in sources:
                for s in o.material_slots:
                    base = s.material or _plain_material("lowbake_none", (0.5, 0.5, 0.5, 1))
                    if base.name not in swaps:
                        swaps[base.name] = _emit_copy(base, channel)
                    s.material = swaps[base.name]
                if not o.material_slots:
                    o.data.materials.append(_emit_copy(_plain_material("lowbake_none", (0.5, 0.5, 0.5, 1)), channel))
            _only_selected(sources + [sub], sub)
            bpy.ops.object.bake(type="EMIT", use_selected_to_active=True, cage_extrusion=extrusion,
                                max_ray_distance=extrusion * 2.5, margin=0)
            px = np.array(img.pixels[:], dtype=np.float32).reshape(size, size, 4)
            if channel == "mask":
                got = px[..., 0] > 0.5  # a bake rewrites the whole image, unbaked texels black
                cover |= got
                partmap[got] = parts[0]
            else:
                maps[channel][got] = px[..., :3][got]
            for o in sources:
                for i, s in enumerate(o.material_slots):
                    if i < len(saved[o.name]):
                        s.material = saved[o.name][i]
                while len(o.data.materials) > len(saved[o.name]):
                    o.data.materials.pop()
            for m in swaps.values():
                bpy.data.materials.remove(m)
            bpy.data.images.remove(img)
        bpy.data.objects.remove(sub, do_unlink=True)
    for c in maps:
        maps[c] = dilate(maps[c], cover)[0]
    maps["part"] = partmap
    sc.render.engine = prev_engine
    bpy.app.driver_namespace["LOW_MAPS"] = maps  # for inspecting a bake
    print("bake coverage", round(float(cover.mean()), 3))
    return maps


def srgb_to_lin(c):
    return np.array([x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c], np.float32)


def paint_tabard(maps, t, rng_seed=5):
    """A WoW-style tabard painted onto the body: a cloth band down the chest and back from the
    neckline to the belt, a gilt border, and an emblem on the chest and back. Painted in 3D
    (baked world position and normal), into the albedo, so the light and AO still apply."""
    pos, n = maps["pos"], maps["normal"] * 2 - 1
    body = maps["part"] == 0
    x, z = pos[..., 0], pos[..., 2]
    f = np.clip((t["top"] - z) / (t["top"] - t["bottom"]), 0, 1)
    half = t["half_top"] + (t["half_bottom"] - t["half_top"]) * f
    inside = (z > t["bottom"]) & (z < t["top"]) & (np.abs(x) < half)
    for side, ny in (("front", n[..., 1] < -0.15), ("back", n[..., 1] > 0.15)):
        m = body & inside & ny
        edge = np.minimum(half - np.abs(x), t["top"] - z)
        cloth = srgb_to_lin(t["cloth"])
        rng = np.random.default_rng(rng_seed)
        weave = 0.95 + 0.04 * rng.standard_normal(z.shape)
        col = cloth[None, None, :] * weave[..., None]
        trim = edge < t["border"]
        col[trim] = srgb_to_lin(t["trim"])
        col[(edge >= t["border"]) & (edge < t["border"] + 0.004)] *= 0.35  # painted outline inside the trim
        # emblem: a ring with an eight-pointed star, in the trim colour
        ez = t["emblem_z"][side]
        dx, dz = x, z - ez
        r = np.hypot(dx, dz)
        a = np.arctan2(dz, dx)
        R = t["emblem_r"]
        ring = (r > R * 0.82) & (r < R)
        star = r < R * (0.32 + 0.38 * np.abs(np.cos(4 * a)) ** 6)
        col[ring | star] = srgb_to_lin(t["trim"])
        col[(r >= R) & (r < R + 0.004)] *= 0.4
        maps["color"][m] = col[m]


def compose(maps, light=(0.15, -0.55, 0.82), ao_pow=1.4):
    """Painted light, WC3 style: albedo x (ambient + top-front key) x AO, a little warm sheen."""
    col = maps["color"]
    n = maps["normal"] * 2 - 1
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    L = np.array(light) / np.linalg.norm(light)
    lam = np.clip(n @ L, 0, 1)
    ao = np.clip(maps["ao"][..., 0], 0, 1) ** ao_pow
    shade = (0.42 + 0.78 * lam) * (0.45 + 0.55 * ao)
    sheen = 0.1 * lam ** 10 * ao
    lin = col * shade[..., None] + sheen[..., None]
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.clip(lin, 0, None) ** (1 / 2.4) - 0.055).clip(0, 1)


def _png(arr, name, size, colorspace="sRGB"):
    """Halve to size, write through a PNG (packing a GENERATED image regenerates it blank), pack."""
    import tempfile
    f = arr.shape[0] // size
    small = arr.reshape(size, f, size, f, 3).mean(axis=(1, 3))
    tmp = bpy.data.images.new(name + "_tmp", size, size)
    px = np.concatenate([small, np.ones((size, size, 1))], axis=-1)
    tmp.pixels.foreach_set(px.astype(np.float32).ravel())
    path = os.path.join(tempfile.gettempdir(), name + ".png")
    tmp.filepath_raw = path
    tmp.file_format = "PNG"
    tmp.save()
    bpy.data.images.remove(tmp)
    old = bpy.data.images.get(name)
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.load(path)
    img.name = name
    img.colorspace_settings.name = colorspace
    img.pack()
    return img


def finish_material(low, rgb, name, size, glow=None):
    img = _png(rgb, name, size)
    mat = low.data.materials[0]
    nt = mat.node_tree
    for n in [n for n in nt.nodes if n.type == "TEX_IMAGE"]:
        nt.nodes.remove(n)
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.9
    p.inputs["Metallic"].default_value = 0.0
    p.inputs["Specular IOR Level"].default_value = 0.2
    if glow is not None and glow.max() > 0.01:
        g = np.clip(glow * 8.0 / 4.0, 0, 1)  # back to colour x strength, stored at strength 4
        g = np.where(g <= 0.0031308, g * 12.92, 1.055 * g ** (1 / 2.4) - 0.055)
        gimg = _png(g, name.replace("_atlas", "_glow"), size)
        gt = nt.nodes.new("ShaderNodeTexImage")
        gt.image = gimg
        nt.links.new(gt.outputs["Color"], p.inputs["Emission Color"])
        p.inputs["Emission Strength"].default_value = 4.0
    else:
        p.inputs["Emission Strength"].default_value = 0.0
    return img


class Low:
    """Stands in for a Hero for export(): the rig plus the low parts."""

    def __init__(self, rig, parts):
        self.rig, self.parts = rig, parts

    def triangles(self):
        return sum(tris(o) for o in self.parts)


def build(spec):
    rig = bpy.data.objects[spec["rig"]]
    rig.animation_data_create()
    rig.animation_data.action = None
    rig.data.pose_position = "REST"  # sources and low must match while baking
    bpy.context.scene.frame_set(0)
    for o in [o for o in bpy.data.objects if o.name.startswith("Lo_")]:
        bpy.data.objects.remove(o, do_unlink=True)
    parts, (by, spine3) = low_body(rig, spec["base"], spec["body_ratio"], spec["face_keep"])
    names = [o.name for o in parts]
    for src, ratio in spec["parts"]:
        new = "Lo_" + src.replace(spec["rig"] + "_", "")
        if isinstance(ratio, dict):
            parts.append(hair_shell(src, new, **ratio))
        else:
            parts.append(copy_part(src, new, ratio))
        names.append(src)
    mat = bpy.data.materials.get(spec["material"]) or bpy.data.materials.new(spec["material"])
    low = join(parts, "Lo_" + spec["rig"], mat)
    n_face = unwrap(low, spec["face_scale"])
    out = [low]
    if spec.get("strands"):
        roots = [Vector((s * 0.075, by + 0.035, spine3.z + 0.01)) for s in (1, -1)]
        root = Vector((0, by + 0.035, spine3.z))
        hh = HK["Hero"].__new__(HK["Hero"])
        hh.rig, hh.parts, hh.name = rig, [], "Lo"
        st = HK["strands"](hh, roots, random.Random(spec["strands"]), segs=spec.get("strand_segs", 12))
        st = st.object(hh, "Lo_Strands", [bpy.data.materials["hero_strands"]], smooth=True)
        HK["ripple_uv"](st, root)
        out.append(st)
    index = {n: i for i, n in enumerate(names)}
    groups = [([index[p] for p in parts_], srcs, ext) for parts_, srcs, ext in spec["bake"]]
    maps = bake_low(low, groups, spec["size"] * 2)
    if spec.get("tabard"):
        paint_tabard(maps, spec["tabard"])
    img = finish_material(low, compose(maps), spec["material"] + "_atlas", spec["size"], maps["glow"])
    rig.data.pose_position = "POSE"
    for o in bpy.context.view_layer.objects:
        if o.parent == rig:
            o.hide_set(o not in out)
            o.hide_render = o not in out
    lo = Low(rig, out)
    print("low", spec["rig"], "tris", lo.triangles(), {o.name: tris(o) for o in out}, "head faces front/back", n_face, img.name)
    return lo


SPECS = {
    "aurelia": dict(
        rig="Aurelia", base="Superhero_Female", body_ratio=0.115, face_keep=0.92, face_scale=2.6, size=512,
        material="hero_aurelia_lo", strands=7, strand_segs=10,
        # heights in metres on the Superhero_Female base (belt 0.90-0.96, neck joint 1.485)
        tabard=dict(top=1.435, bottom=0.965, half_top=0.075, half_bottom=0.088, border=0.011,
                    cloth=(0.45, 0.04, 0.055), trim=(0.85, 0.64, 0.3), emblem_r=0.05,
                    emblem_z={"front": 1.17, "back": 1.24}),
        parts=[("Aurelia_Hair", dict(centre=(0, 0.03, 1.62), body="Aurelia_Body")), ("PlatesCrimson", 0.2), ("Staff", 0.5), ("Tabard", None), ("Flaps", None),
               ("CollarBlades", None), ("Ears", None)],
        # (low parts, the hero parts they bake from, cage extrusion)
        bake=[(["Lo_Body", "Lo_Eyes"], ["Aurelia_Body", "Aurelia_Eyes", "Aurelia_Eyebrows", "Aurelia_Hair", "Cuirass",
                                        "Belt", "Leggings", "Greaves", "Vambrace_l", "Vambrace_r", "Gloves"], 0.04),
              (["Aurelia_Hair"], ["Aurelia_Hair"], 0.03), (["PlatesCrimson"], ["PlatesCrimson"], 0.02),
              (["Staff"], ["Staff"], 0.02), (["Tabard"], ["Tabard"], 0.01), (["Flaps"], ["Flaps"], 0.01),
              (["CollarBlades"], ["CollarBlades"], 0.01), (["Ears"], ["Ears"], 0.01)],
    ),
}

if globals().get("RUN", True):
    key = globals().get("LOW", "aurelia")
    low = build(SPECS[key])
    bpy.app.driver_namespace["LOW_BUILT"] = low
    if globals().get("EXPORT", False):
        path = os.path.join(ROOT, "assets", "models", "characters", "low_" + key + ".glb")
        HK["export"](low, path, HK["CLIPS"])
        print("exported", path, os.path.getsize(path))
