"""Gear for facet_kit figures: armour plates, domes, cuffs and cloth panels that sit on a Figure.

Loaded automatically by facet_kit.py. Every piece goes through one pipeline, armour():
  surface (quads, outward hints, per-vertex UAL weights)
    -> raised trim: an inset band in the trim material plus a small step down into the plate
    -> thickness (solidify); the walls take the trim material
    -> skinned object on the figure's rig, facet shading, painted light.
Where the surface comes from decides what kind of gear it is:
  body_patch(): the body's own faces pushed out along their normals (cuirass, bracers,
               greaves, faulds). Same weights as the skin underneath, so it never drifts.
  dome():       an ellipsoid cap in a local frame (pauldron lames, knee/elbow cops, helmets,
               toe caps), weights given per latitude.
  cuff():       a body loop scaled out and flared into a cone (boot tops, gauntlet cuffs, collars).
  panel():      a hanging grid of quads (tabards, capes, loincloths), weights blend down the cloth.
The trick these share with the reference art: a plate reads as metal because of its rim, not
its surface. Thick raised borders in a second metal carry the silhouette at a distance.
"""
import bmesh
import bpy
import math
from mathutils import Vector


def _bone_names(fig):
    return [b.name for b in fig.body.arm.data.bones]


def shade_obj(obj, mode="facet", angle=35.0):
    me = obj.data
    me.polygons.foreach_set("use_smooth", [mode != "flat"] * len(me.polygons))
    if mode == "facet":
        me.set_sharp_from_angle(angle=math.radians(angle))
        attr = me.attributes.get("sharp_edge") or me.attributes.new("sharp_edge", "BOOLEAN", "EDGE")
        bm = bmesh.new()
        bm.from_mesh(me)
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.link_faces[0].material_index != e.link_faces[1].material_index:
                attr.data[e.index].value = True
        bm.free()
    me.update()


def paint_obj(obj, shading="facet", strength=1.0, seed=7, z_range=None, centre=0.85):
    """Painted-light 'wear' layer, as Figure.paint, for any object."""
    import random
    me = obj.data
    rnd = random.Random(seed)
    bm = bmesh.new()
    bm.from_mesh(me)
    cav = []
    for v in bm.verts:
        c, k = 0.0, 0
        for e in v.link_edges:
            d = e.other_vert(v).co - v.co
            if d.length > 1e-7:
                c += v.normal.dot(d.normalized())
                k += 1
        cav.append(max(0.0, c / k if k else 0.0))
    bm.free()
    z0, z1 = z_range or (0.0, 1.85)
    attr = me.color_attributes.get("wear")
    if attr:
        me.color_attributes.remove(attr)
    attr = me.color_attributes.new("wear", "FLOAT_COLOR", "CORNER")
    normals = me.corner_normals if shading != "flat" else None
    for p in me.polygons:
        jitter = rnd.uniform(-0.03, 0.03) * strength
        for li in p.loop_indices:
            vi = me.loops[li].vertex_index
            n = p.normal if normals is None else Vector(normals[li].vector)
            h = (me.vertices[vi].co.z - z0) / (z1 - z0)
            val = 0.80 + 0.13 * n.z + 0.05 * max(0.0, -n.y) - 0.3 * min(cav[vi] * 2.0, 0.5)
            val += 0.06 * (h - 0.5) + jitter
            val = max(0.4, min(1.0, centre + (val - 0.85) * strength))
            attr.data[li].color = (val, val, val, 1.0)
    me.color_attributes.active_color = attr


class Surface:
    """Raw gear surface: vertices with weights, faces with an outward hint each."""

    def __init__(self, wrap=False):
        self.co, self.w, self.faces, self.out, self.st = [], [], [], [], []
        self.fst = []         # per-face (s, t) per corner overriding the vertices' (hair clumps), or None
        self.wrap = wrap      # s is periodic (tubes, closed domes): faces across the seam get s+1
        self.poles = set()    # vertices where s is undefined (dome tips): they take their face's s

    def v(self, co, w, st=(0.0, 0.0)):
        self.co.append(Vector(co))
        self.w.append(dict(w))
        self.st.append(tuple(st))
        return len(self.co) - 1

    def f(self, idx, out, st=None):
        self.faces.append(list(idx))
        self.out.append(Vector(out))
        self.fst.append(None if st is None else [tuple(p) for p in st])


def body_normals(fig):
    infos = fig.face_infos()
    acc = [Vector() for _ in fig.m.co]
    for fi, f in zip(infos, fig.m.faces):
        for v in f:
            acc[v] += fi.n
    return [a.normalized() if a.length > 1e-9 else Vector((0, 0, 1)) for a in acc], infos


def body_patch(fig, pred, offset, scale_fn=None):
    """The body's faces matching pred(FaceInfo), pushed out by offset (m) along vertex normals.
    scale_fn(co, normal) -> extra offset lets a plate bulge (breastplate) or flare."""
    normals, infos = body_normals(fig)
    s = Surface()
    remap = {}
    region = None
    for fi, f in zip(infos, fig.m.faces):
        if not pred(fi):
            continue
        idx = []
        for v in f:
            if v not in remap:
                co, n = fig.m.co[v], normals[v]
                extra = scale_fn(co, n) if scale_fn else 0.0
                region = REGION_CHART[fi.tag.split("_")[0]]
                remap[v] = s.v(co + n * (offset + extra), fig.m.w[v], region_st(fig, region, co))
            idx.append(remap[v])
        s.f(idx, fi.n)
    s.wrap = region in ("arm", "leg")
    return s


def dome(centre, out, up, radii, lat_max, weights, n=10, rows=4, lat_min=None, az_range=None):
    """Ellipsoid cap around `out` (the pole direction). radii = (r_out, r_side, r_up) along the
    pole, up x out and up. lat_max(az) in degrees, measured from the pole: how far the cap
    reaches down that side. lat_min(az) given: a band (no pole), for overlapping lames.
    weights(f) -> dict, f = 0 at the top row, 1 at the rim. az_range=(a0, a1) degrees: open arc."""
    out, up = Vector(out).normalized(), Vector(up).normalized()
    side = up.cross(out).normalized()
    up = out.cross(side).normalized()
    closed = az_range is None
    s = Surface(wrap=closed)
    cols = n if closed else n + 1
    a0, a1 = az_range or (0.0, 360.0)

    def point(lat, az):
        lr, ar = math.radians(lat), math.radians(az)
        local = (out * radii[0] * math.cos(lr) + side * radii[1] * math.sin(lr) * math.cos(ar)
                 + up * radii[2] * math.sin(lr) * math.sin(ar))
        return Vector(centre) + local

    azs = [a0 + (a1 - a0) * c / (n if closed else n) for c in range(cols)]
    grid = []
    start = 0 if lat_min is None else 0
    for r in range(rows + 1):
        f = r / rows
        if lat_min is None and r == 0:
            continue
        row = []
        for az in azs:
            lo = 0.0 if lat_min is None else lat_min(az)
            lat = lo + (lat_max(az) - lo) * f
            row.append(s.v(point(lat, az), weights(f), ((az - a0) / (a1 - a0), 1.0 - f)))
        grid.append(row)
    if lat_min is None:
        pole = s.v(Vector(centre) + out * radii[0], weights(0.0), (0.5, 1.0))
        s.poles.add(pole)
        first = grid[0]
        for c in range(cols if closed else cols - 1):
            c2 = (c + 1) % cols
            s.f((pole, first[c], first[c2]), out)
    for a, b in zip(grid, grid[1:]):
        for c in range(cols if closed else cols - 1):
            c2 = (c + 1) % cols
            mid = (s.co[a[c]] + s.co[b[c2]]) / 2
            s.f((a[c], a[c2], b[c2], b[c]), mid - Vector(centre))
    return s


def cuff(fig, loop, offset, height, flare, weights=None, direction=None):
    """A cone band from a body loop: starts `offset` out from the loop, rises `height` (m) along
    `direction` (default +Z) and widens by `flare` (m) at the top."""
    m = fig.m
    idx = m.loops[loop]
    pts = [m.co[i] for i in idx]
    c = sum(pts, Vector()) / len(pts)
    d = Vector(direction or (0, 0, 1)).normalized()
    s = Surface(wrap=True)
    lo, hi = [], []
    n = len(idx)
    for k_, (i, p) in enumerate(zip(idx, pts)):
        r = p - c
        r -= d * r.dot(d)
        rn = r.normalized()
        w = weights or m.w[i]
        lo.append(s.v(p + rn * offset, w, (k_ / n, 0.0)))
        hi.append(s.v(p + rn * (offset + flare) + d * height, w, (k_ / n, 1.0)))
    for k in range(n):
        k2 = (k + 1) % n
        out = (s.co[lo[k]] + s.co[hi[k2]]) / 2 - c
        out -= d * out.dot(d)
        s.f((lo[k], lo[k2], hi[k2], hi[k]), out)
    return s


def panel(top_pts, length, cols_w, rows, weights, sag=None, point=0.0, out=(0, -1, 0), flare=0.0, curve=0.0,
          folds=0.0, wrap=0.0, hem=0.0):
    """Hanging cloth/plate: a grid below a row of top points. length (m) straight down;
    weights(f) with f = 0 at the top, 1 at the bottom; point: the centre of the hem drops by
    this much (tabard tip); flare widens the hem; curve pushes the lower rows out along `out`.
    folds: alternate columns step in/out along `out` (faceted pleats, growing toward the hem);
    wrap: the side columns bend back against `out` (cloth wrapping around the body);
    hem: alternate hem points drop by this much (ragged, uneven hem)."""
    s = Surface()
    out = Vector(out).normalized()
    ncol = len(top_pts)
    cx = sum((p for p in top_pts), Vector()) / ncol
    grid = []
    for r in range(rows + 1):
        f = r / rows
        row = []
        for k, p in enumerate(top_pts):
            t = k / (ncol - 1) * 2 - 1
            q = Vector(p)
            q.z -= length * f
            q += (q - cx).project(Vector((1, 0, 0))) * flare * f if flare else Vector()
            q.z -= point * f * (1 - abs(t))
            q += out * curve * f * f
            if folds and 0 < k < ncol - 1:
                q += out * folds * (1 if k % 2 else -1) * (0.25 + 0.75 * f)
            if wrap:
                q -= out * wrap * t * t * (0.4 + 0.6 * f)
            if hem and r == rows:
                q.z -= hem * (k % 2)
            row.append(s.v(q, weights(f, t), (k / (ncol - 1), 1.0 - f)))
        grid.append(row)
    for a, b in zip(grid, grid[1:]):
        for k in range(ncol - 1):
            s.f((a[k], a[k + 1], b[k + 1], b[k]), out)
    return s


def mirror(s, flip_x=True):
    """Mirror a surface to the other side (x -> -x, *_l <-> *_r weights)."""
    t = Surface(wrap=s.wrap)
    t.poles = set(s.poles)
    for co, w, st in zip(s.co, s.w, s.st):
        nw = {}
        for b, val in w.items():
            if b.endswith("_l"):
                b = b[:-2] + "_r"
            elif b.endswith("_r"):
                b = b[:-2] + "_l"
            nw[b] = val
        t.v(Vector((-co.x, co.y, co.z)), nw, st)
    for f, o in zip(s.faces, s.out):
        t.f(list(reversed(f)), Vector((-o.x, o.y, o.z)))
    return t


def _face_sts(surf, f, fi=None):
    """Per-corner (s, t) of a face (its own override if it has one), with the seam and pole fixes."""
    if fi is not None and surf.fst[fi] is not None:
        return list(surf.fst[fi])
    sts = [surf.st[i] for i in f]
    if surf.wrap:
        ss = [p[0] for i, p in zip(f, sts) if i not in surf.poles]
        if ss and max(ss) - min(ss) > 0.5:
            sts = [(p[0] + 1.0 if p[0] < 0.5 else p[0], p[1]) for p in sts]
    for k, i in enumerate(f):
        if i in surf.poles:
            others = [sts[j][0] for j in range(len(f)) if f[j] not in surf.poles]
            sts[k] = (sum(others) / len(others), sts[k][1])
    return sts


def armour(ch, fig, name, surf, mat, trim=None, rim=0.012, rim_h=0.005, thick=0.008, shading="facet",
           angle=35.0, inner=None, atlas=None, trim_px=5.0, back="dark"):
    """Turn a Surface into a skinned, trimmed, thick piece on the character `ch`.
    atlas given: no rim geometry; the piece gets a gear cell and its boundary is painted as trim.
    back="dark" maps the inside to the dark swatch (plate); "same" reuses the front's paint (cloth)."""
    cell_uv = None
    if atlas is not None:
        x0, y0, cw, chh = atlas.cell(name)
        all_st = [p for fi, f in enumerate(surf.faces) for p in _face_sts(surf, f, fi)]
        s0, s1 = min(p[0] for p in all_st), max(p[0] for p in all_st)
        t0, t1 = min(p[1] for p in all_st), max(p[1] for p in all_st)

        m = 2.0 / atlas.size  # inset: filtering at the very cell edge picks up the neighbouring chart
        x0, y0, cw, chh = x0 + m, y0 + m, cw - 2 * m, chh - 2 * m

        def cell_uv(p):
            return (x0 + cw * (p[0] - s0) / ((s1 - s0) or 1), y0 + chh * (p[1] - t0) / ((t1 - t0) or 1))
        # boundary edges (used by one face) become painted trim
        if trim:
            count = {}
            for fi, f in enumerate(surf.faces):
                for k in range(len(f)):
                    e = tuple(sorted((f[k], f[(k + 1) % len(f)])))
                    count.setdefault(e, []).append((fi, k))
            segs = []
            for e, uses in count.items():
                if len(uses) == 1:
                    fi, k = uses[0]
                    f = surf.faces[fi]
                    sts = _face_sts(surf, f, fi)
                    segs.append((cell_uv(sts[k]), cell_uv(sts[(k + 1) % len(f)])))
            atlas.boundaries.append(((x0, y0, cw, chh), segs, trim, trim_px))
        rim = 0.0
    groups = _bone_names(fig)
    gi = {g: i for i, g in enumerate(groups)}
    bm = bmesh.new()
    dl = bm.verts.layers.deform.verify()
    verts = []
    for co, w in zip(surf.co, surf.w):
        v = bm.verts.new(co)
        w = dict(sorted(((b, x) for b, x in w.items() if x > 1e-4), key=lambda kv: -kv[1])[:4])  # glTF: 4 influences
        tot = sum(w.values()) or 1.0
        for b, val in w.items():
            v[dl][gi[b]] = val / tot
        verts.append(v)
    uvl = bm.loops.layers.uv.verify() if cell_uv else None
    for fi, (f, o) in enumerate(zip(surf.faces, surf.out)):
        vs = [verts[i] for i in f]
        uvs = [cell_uv(p) for p in _face_sts(surf, f, fi)] if cell_uv else None
        n = (vs[1].co - vs[0].co).cross(vs[2].co - vs[0].co)
        if n.dot(o) < 0:
            vs.reverse()
            if uvs:
                uvs.reverse()
        try:
            face = bm.faces.new(vs)
            face.material_index = 0
            if uvs:
                for loop, uv in zip(face.loops, uvs):
                    loop[uvl].uv = uv
        except ValueError:
            pass
    bm.normal_update()
    TRIM, BASE, INNER = 1, 0, 2
    if trim and rim > 0:
        res = bmesh.ops.inset_region(bm, faces=list(bm.faces), thickness=rim, depth=0.0, use_even_offset=True,
                                     use_boundary=True)
        band = set(res["faces"])
        for f in band:
            f.material_index = TRIM
        plate = [f for f in bm.faces if f not in band]
        if plate and rim_h > 0:
            res2 = bmesh.ops.inset_region(bm, faces=plate, thickness=rim * 0.3, depth=-rim_h, use_even_offset=True,
                                          use_boundary=True)
            for f in res2["faces"]:
                f.material_index = TRIM
    if thick > 0:
        old = set(bm.verts)
        front = list(bm.faces)
        vert_uv = {}
        if uvl:
            for f in front:
                for loop in f.loops:
                    vert_uv.setdefault(loop.vert, tuple(loop[uvl].uv))
        bmesh.ops.solidify(bm, geom=front, thickness=thick)
        dark = (0.5 + 0.0625 * 0.5, 0.0625 * 0.5)
        for f in bm.faces:
            if f in front:
                continue
            new_v = [v for v in f.verts if v not in old]
            if len(new_v) < len(f.verts):
                f.material_index = TRIM if trim else BASE  # wall between front and back
                if uvl:  # walls sample the painted trim line of their front edge
                    for loop in f.loops:
                        v = loop.vert
                        if v not in old:
                            v = next((e.other_vert(v) for e in v.link_edges if e.other_vert(v) in old and e in f.edges), v)
                        loop[uvl].uv = vert_uv.get(v, dark)
            else:
                f.material_index = INNER if inner else BASE
                if uvl:
                    for loop in f.loops:
                        if back == "same":
                            src = min(old, key=lambda o: (o.co - loop.vert.co).length_squared)
                            loop[uvl].uv = vert_uv.get(src, dark)
                        else:
                            loop[uvl].uv = dark
    bmesh.ops.triangulate(bm, faces=list(bm.faces), quad_method="BEAUTY")
    # Blender 4 keeps vertex group names on the mesh: they must exist before bm.to_mesh,
    # or the deform weights written by bmesh are dropped.
    me = bpy.data.meshes.new(fig.name + "_" + name)
    obj = bpy.data.objects.new(fig.name + "_" + name, me)
    for g in groups:
        obj.vertex_groups.new(name=g)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(worn(mat))
    me.materials.append(worn(trim or mat))
    me.materials.append(worn(inner or mat))
    obj["palette"] = mat
    ch.col.objects.link(obj)
    ch._skin(obj)
    _drop_empty_groups(obj)
    shade_obj(obj, shading, angle)
    paint_obj(obj, shading)
    if atlas is not None:
        atlas.parts.append(obj)
    return obj


def _drop_empty_groups(obj):
    used = set()
    for v in obj.data.vertices:
        for g in v.groups:
            if g.weight > 0:
                used.add(g.group)
    # by name: removing a group renumbers the ones after it
    unused = [g.name for g in obj.vertex_groups if g.index not in used]
    for name in unused:
        obj.vertex_groups.remove(obj.vertex_groups[name])


# --- ready-made pieces ------------------------------------------------------

def pauldron(fig, s, size=1.0, lames=2, drop=1.0, n=12, rows=4):
    """Shoulder cap plus overlapping lames on side s (+1 left, -1 right). Returns Surfaces."""
    sfx = "_l" if s > 0 else "_r"
    sh = fig.bone("upperarm" + sfx)
    c = sh + Vector((s * 0.035, 0.0, 0.035)) * size
    out = Vector((s * 0.35, 0.0, 1.0))  # pole: up and a little outward
    up = Vector((0, -1, 0))             # 'up' of the frame = front, so az 90 = front
    radii = (0.095 * size, 0.135 * size, 0.125 * size)

    def lat_max(az):
        # az measured around the pole: 0 = outward (+side), 180 = toward the neck
        a = math.radians(az)
        outward = math.cos(a)
        return 78 + 22 * outward * drop

    def w(f):
        return {"clavicle" + sfx: 0.45 * (1 - f) + 0.1, "upperarm" + sfx: 0.45 + 0.45 * f}

    # side vector of the frame must point outward (+x*s): fix orientation
    surfs = [dome(c, out, up if s > 0 else -up, radii, lat_max, w, n=n, rows=rows)]
    for k in range(lames):
        grow = 1.04 + 0.05 * k
        lo = lambda az, k=k: lat_max(az) - 10 + 16 * k
        hi = lambda az, k=k: lat_max(az) + 8 + 16 * k
        surfs.append(dome(c - Vector((0, 0, 0.012 * (k + 1))), out, up if s > 0 else -up,
                          tuple(r * grow for r in radii), hi, lambda f: {"upperarm" + sfx: 0.8, "clavicle" + sfx: 0.2},
                          n=max(4, n // 2), rows=1, lat_min=lo, az_range=(-95, 95)))
    return surfs


def helmet(fig, size=1.0, face_open=True):
    """Bucket-ish helm on the head: a dome down to the brow at the front, to the nape behind."""
    L = fig.m.loops
    hc = sum((fig.m.co[i] for i in L["nose"]), Vector()) / len(L["nose"])
    top = max(fig.m.co[i].z for i in L["crown"]) + 0.03
    c = Vector((0, hc.y + 0.008, hc.z))
    r_up = (top - c.z) * 1.05 * size
    radii = (r_up, 0.118 * size, 0.128 * size)

    def lat_max(az):
        front = -math.sin(math.radians(az))  # frame up = -Y: az=90 faces front
        return 92 - 22 * max(0.0, front) + 18 * max(0.0, -front)

    return dome(c, (0, 0, 1), (0, -1, 0), radii, lat_max, lambda f: {"Head": 1.0}, n=14, rows=4)


def hood(fig, size=1.0, depth=1.0, peak=0.03):
    """Open-faced cloth hood: frames the face at the front, falls to the nape behind.
    depth scales how far it hangs at the sides and back; peak lifts and pulls back the crown."""
    L = fig.m.loops
    hc = sum((fig.m.co[i] for i in L["nose"]), Vector()) / len(L["nose"])
    top = max(fig.m.co[i].z for i in L["crown"]) + 0.035
    c = Vector((0, hc.y + 0.02, hc.z - 0.01))
    radii = ((top - c.z) * 1.08 * size, 0.135 * size, 0.15 * size)

    def lat_max(az):  # az=90 is the -Y up axis passed to dome: the face
        front = math.sin(math.radians(az))
        return 112 + (25 * max(0.0, -front)) * depth - 70 * max(0.0, front) ** 1.5

    s = dome(c, (0, 0, 1), (0, -1, 0), radii, lat_max,
             lambda f: {"Head": 1.0 - 0.55 * f * f, "neck_01": 0.55 * f * f}, n=12, rows=4)
    # crown peak: lift and pull back the top rows
    for i, co in enumerate(s.co):
        k = max(0.0, (co.z - c.z) / radii[0])
        co.z += peak * k ** 3
        co.y += peak * 0.8 * k ** 3
    return s


def hair_long(fig, length=2.2, fringe=58.0, sides=118.0, back=143.0, n=14, rows=5, lift=0.018):
    """Long hair as a fitted cap over the head that drapes straight down at the sides and back.
    The cap reaches `fringe` degrees from the crown at the front (the hairline), `sides` / `back`
    elsewhere; below the head's middle every row falls `length` times further, keeping the head's
    width, so it hangs like hair instead of tucking under. Use with armour(..., back="same")."""
    m = fig.m
    head = {v for f, t in zip(m.faces, m.ftag) if t == "head" for v in f}
    pts = [m.co[i] for i in head]
    H, chin = fig.head_H, fig.head_chin
    zc = chin + 0.5 * H
    top = max(p.z for p in pts) + lift
    upper = [p for p in pts if p.z > zc]
    y0, y1 = min(p.y for p in upper), max(p.y for p in upper)
    c = Vector((0.0, 0.5 * (y0 + y1), zc))
    # width over the ears too, or they poke through the sides
    wide = max(abs(p.x) for p in pts if p.z > chin + 0.3 * H)
    radii = (top - zc, wide + lift, 0.5 * (y1 - y0) + lift)

    def lat_max(az):  # az=90 is the -Y up axis passed to dome: the face
        front = math.sin(math.radians(az))
        return sides + (back - sides) * max(0.0, -front) - (sides - fringe) * max(0.0, front) ** 1.2

    s = dome(c, (0, 0, 1), (0, -1, 0), radii, lat_max,
             lambda f: {"Head": 1.0 - 0.6 * f * f, "neck_01": 0.4 * f * f, "spine_03": 0.2 * f * f}, n=n, rows=rows)
    for co in s.co:
        if co.z < c.z:
            d = Vector((co.x - c.x, co.y - c.y, 0.0))
            ang = math.atan2(d.y / radii[2], d.x / radii[1])
            eq = Vector((radii[1] * math.cos(ang), radii[2] * math.sin(ang), 0.0))
            if d.length < eq.length * 0.97:
                d = d.normalized() * eq.length * 0.97 if d.length > 1e-6 else eq * 0.97
            co.x, co.y = c.x + d.x, c.y + d.y
            co.z = c.z - (c.z - co.z) * length
    return s
