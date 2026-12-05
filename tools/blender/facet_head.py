"""Baked low-poly heads (WoW-style: a painted-looking face on ~350 tris), for facet_kit figures.

Main path (Figure(..., head="male_heroic") uses it):
1. base_head(): a CC0 artist head (data/heads/*.npz, see extract_base_heads.py) fitted to the rig by its
   landmarks, shaped by the face sliders, given hair/beard thickness and painted as vertex colours
   (skin, lips, brows, scalp hair, beard, irises). HEAD_PRESETS names the baselines.
2. low_head_geometry(): the hand-placed LOW_POINTS layout (angle, height in the procedural head's
   terms, remapped per head) ray-cast onto it, mirrored.
3. bake_head() + compose(): Cycles bakes colour, object-space normals and AO from the source head onto
   the low head; compose() turns them into painted light (top-front light, AO in creases).
The procedural head (HeadSpec.make_mesh / sculpt_head / low_head_hand) is the earlier prototype; its
feature heights and colour layout are still the coordinate system everything is written in.
Needs: bpy, numpy. Geometry in metres, front -Y, up +Z.
"""
import math
import bpy
import bmesh
import numpy as np
from mathutils import Vector

# h, front, side, back radius (fractions of H) of the skull without features
PROFILE = np.array((
    (-0.30, 0.215, 0.235, 0.24),
    (-0.17, 0.22, 0.25, 0.25),
    (0.00, 0.24, 0.27, 0.26),
    (0.06, 0.33, 0.30, 0.28),
    (0.13, 0.38, 0.33, 0.32),
    (0.20, 0.40, 0.35, 0.36),
    (0.27, 0.41, 0.36, 0.39),
    (0.33, 0.41, 0.37, 0.41),
    (0.40, 0.40, 0.375, 0.43),
    (0.47, 0.40, 0.38, 0.44),
    (0.55, 0.40, 0.38, 0.445),
    (0.605, 0.39, 0.378, 0.445),
    (0.69, 0.37, 0.367, 0.44),
    (0.78, 0.33, 0.34, 0.40),
    (0.90, 0.24, 0.26, 0.30),
))
EYE_A, EYE_H = 28.0, 0.47          # eye centre: degrees from the front, height
EYE_R = 0.053                      # eyeball radius (fraction of H)
HAIRLINE = ([0, 40, 70, 88, 100, 130, 180], [0.74, 0.73, 0.62, 0.46, 0.52, 0.22, 0.12])


def _smooth_interp(x, xs, ys):
    """Catmull-Rom through (xs, ys): no kinks between profile rows (linear interp shows as bands)."""
    x = np.clip(x, xs[0], xs[-1])
    i = np.clip(np.searchsorted(xs, x) - 1, 0, len(xs) - 2)
    x0, x1 = xs[i], xs[i + 1]
    t = (x - x0) / (x1 - x0)
    y0, y1 = ys[i], ys[i + 1]
    ym = ys[np.maximum(i - 1, 0)]
    yp = ys[np.minimum(i + 2, len(ys) - 1)]
    xm = xs[np.maximum(i - 1, 0)]
    xp = xs[np.minimum(i + 2, len(xs) - 1)]
    m0 = (y1 - ym) / np.maximum(x1 - xm, 1e-6) * (x1 - x0)
    m1 = (yp - y0) / np.maximum(xp - x0, 1e-6) * (x1 - x0)
    t2, t3 = t * t, t * t * t
    return (2 * t3 - 3 * t2 + 1) * y0 + (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * y1 + (t3 - t2) * m1


def _srgb_to_lin(c):
    c = np.asarray(c, np.float64)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def g(da, wa, dh, wh, p=2.0):
    return np.exp(-(np.abs(da / wa) ** p + np.abs(dh / wh) ** p))


class HeadSpec:
    """Where the head sits and how it is shaped. style: slider dict (1.0 = neutral)."""

    def __init__(self, H, chin, yc, style=None, look=None):
        self.H, self.chin, self.yc = H, chin, yc
        self.st = dict(nose=1.0, brow=1.0, cheekbones=1.0, lips=1.0, chin=1.0, jaw=1.0, ears=1.0, neck=1.0)
        self.st.update(style or {})
        self.look = dict(skin=(0.72, 0.55, 0.45), hair=(0.3, 0.19, 0.11), eyes=(0.3, 0.45, 0.62),
                         lips=(0.62, 0.36, 0.33), brow_weight=1.0, hair_style="short", beard=False)
        self.look.update(look or {})

    @classmethod
    def from_figure(cls, fig, **kw):
        H = 0.225 * fig.style["head"]
        chin = fig.bone("Head").z - 0.005
        yc = fig.bone("Head").y - 0.006
        return cls(H, chin, yc, style={k: fig.style.get(k, 1.0) for k in
                                       ("nose", "brow", "cheekbones", "lips", "chin", "jaw", "ears", "neck")}, **kw)

    # --- shape -------------------------------------------------------------------------
    def base_radius(self, A, Hh):
        """Skull radius (fraction of H) at angle A (deg, signed) and height Hh."""
        hh = np.clip(Hh, PROFILE[0, 0], PROFILE[-1, 0])
        fr = _smooth_interp(hh, PROFILE[:, 0], PROFILE[:, 1])
        sr = _smooth_interp(hh, PROFILE[:, 0], PROFILE[:, 2])
        br = _smooth_interp(hh, PROFILE[:, 0], PROFILE[:, 3])
        a = np.radians(A)
        lon = np.where(np.cos(a) > 0, fr, br)
        r = 1.0 / np.sqrt((np.cos(a) / lon) ** 2 + (np.sin(a) / sr) ** 2)
        # crown: round the top over to the pole at h = 1
        top = Hh > 0.9
        r = np.where(top, r * np.sqrt(np.clip(1 - ((Hh - 0.9) / 0.1) ** 2, 0, 1)), r)
        neck = Hh < 0.0
        return np.where(neck, r * self.st["neck"] ** np.clip(-Hh / 0.1, 0, 1), r)

    def features(self, A, Hh):
        """Facial relief (fraction of H, + out) as numpy arrays."""
        st = self.st
        a = np.abs(A)
        h = Hh
        out = np.zeros_like(h)
        # nose: a wedge from the root (h .555) to the tip (.335), steep underside to .28
        u = np.clip((0.555 - h) / 0.22, 0, 1)
        P = np.where(h >= 0.335, 0.022 + 0.095 * u ** 1.4, 0.117 * np.clip((h - 0.28) / 0.055, 0, 1) ** 0.7)
        P = np.where((h > 0.575) | (h < 0.28), 0.0, P)
        w = np.where(h >= 0.335, 5.5 + 7.5 * u, 13.0)
        nose = P * np.clip(1 - (a / w) ** 2, 0, 1) ** 0.8
        nose += 0.045 * g(a - 12, 4.5, h - 0.305, 0.03)                  # nostril wings
        nose -= 0.012 * g(a - 5.5, 2.5, h - 0.288, 0.008)                 # nostrils
        out += nose * st["nose"]
        brow = -0.055 * g(a - EYE_A + 1, 13, h - EYE_H, 0.055)            # sockets
        brow += 0.04 * g(a - 22, 24, h - 0.555, 0.03)                     # brow ridge
        brow += 0.015 * g(a, 7, h - 0.53, 0.03)                           # glabella
        brow -= 0.02 * g(a - 72, 10, h - 0.6, 0.06)                       # temples
        out += brow * st["brow"]
        cheek = 0.035 * g(a - 46, 15, h - 0.39, 0.05) - 0.02 * g(a - 50, 14, h - 0.22, 0.05)
        out += cheek * st["cheekbones"]
        # nasolabial groove: from the nostril wing down past the mouth corner
        p0, p1 = np.array([13.0, 0.31]), np.array([21.0, 0.17])
        q = np.stack([a / 10, h / 0.1], -1)
        s0, s1 = p0 / [10, 0.1], p1 / [10, 0.1]
        d = s1 - s0
        t = np.clip(((q - s0) @ d) / (d @ d), 0, 1)
        dist = np.linalg.norm(q - (s0 + t[..., None] * d), axis=-1)
        out -= 0.012 * np.exp(-(dist / 0.35) ** 2)
        lips = 0.028 * g(a, 17, h - 0.215, 0.025) - 0.008 * g(a, 2.2, h - 0.24, 0.025)   # upper lip, philtrum
        lips -= 0.025 * g(a, 19, h - 0.19, 0.006) - 0.0 * a                              # mouth line
        lips -= 0.01 * g(a - 19, 3, h - 0.19, 0.015)                                      # corners
        lips += 0.025 * g(a, 15, h - 0.163, 0.018)                                        # lower lip
        lips -= 0.012 * g(a, 14, h - 0.13, 0.012)                                         # under-lip crease
        out += lips * st["lips"]
        out += 0.075 * g(a, 17, h - 0.075, 0.05) * st["chin"]
        out += 0.025 * g(a, 22, h - 0.18, 0.08) * st["lips"]                     # mouth barrel
        out += 0.035 * g(a - 76, 14, h - 0.11, 0.06) * st["jaw"]
        # ear: a raised disc with a cupped bowl inside the rim
        ea, eh = (a - 96) / 7.5, (h - 0.43) / 0.12
        rr = np.sqrt(ea ** 2 + eh ** 2)
        ear = 0.085 * np.clip((1 - rr) / 0.12, 0, 1) - 0.03 * np.clip((0.7 - rr) / 0.15, 0, 1)
        ear -= 0.02 * np.clip((0.25 - np.hypot(ea + 0.15, eh + 0.1)) / 0.1, 0, 1)        # ear canal
        out += ear * st["ears"]
        return out

    def beard_mask(self, A, Hh):
        """0..1 beard cover: jaw and chin up to the cheeks, moustache above the lip, mouth kept clear."""
        if not self.look.get("beard"):
            return np.zeros_like(Hh)
        a, h = np.abs(A), Hh
        top = 0.265 - 0.02 * (a / 30) ** 2 + 0.17 * np.clip((a - 40) / 45, 0, 1)
        bot = -0.08 + 0.1 * (a / 80) ** 2
        mouth = (((h - 0.188) / 0.04) ** 2 + (a / 22) ** 4) ** 0.5  # boxy: no beard wedge in the corners
        return (np.clip((top - h) / 0.02, 0, 1) * np.clip((h - bot) / 0.03, 0, 1)
                * np.clip((mouth - 1) / 0.35, 0, 1) * np.clip((92 - a) / 8, 0, 1))

    def hair_mask(self, A, Hh):
        if self.look["hair_style"] == "bald":
            return np.zeros_like(Hh)
        line = np.interp(np.abs(A), *HAIRLINE)
        return np.clip((Hh - line) / 0.03 + 0.5, 0, 1)

    def eye_centre(self, side):
        H = self.H
        a = math.radians(EYE_A) * side
        r = float(self.base_radius(np.array([EYE_A]), np.array([EYE_H]))[0])
        d = Vector((math.sin(a), -math.cos(a), 0))
        return Vector((0, self.yc, self.chin + EYE_H * H)) + d * (r - 0.012) * H

    def eye_hit(self, A, Hh):
        """Distance from the axis to the outer surface of the eyeball along each ray (fraction of H), NaN on a miss."""
        H = self.H
        res = np.full(A.shape, np.nan)
        for side in (1, -1):
            c = self.eye_centre(side)
            a = np.radians(A)
            dx, dy = np.sin(a), -np.cos(a)
            ox, oy = 0.0, self.yc
            z = self.chin + Hh * H
            px, py, pz = c.x - ox, c.y - oy, c.z - z
            tc = dx * px + dy * py
            perp2 = px ** 2 + py ** 2 + pz ** 2 - tc ** 2
            disc = (EYE_R * H) ** 2 - perp2
            hit = disc > 0
            t = tc + np.sqrt(np.where(hit, disc, 0))
            res = np.where(hit & (np.sign(A) == side) | hit & (A == 0), t / H, res)
        return res

    def eye_opening(self, A, Hh):
        """0..1: inside the almond eye opening (soft edge)."""
        da, dh = (np.abs(A) - EYE_A) / 10.5, Hh - EYE_H - 0.004 * (np.abs(A) - EYE_A) / 10
        lim = np.clip(1 - da ** 2, 0, None)
        half = np.where(dh > 0, 0.026, 0.017) * lim
        return np.clip((half - np.abs(dh)) / 0.004, 0, 1)

    def radius(self, A, Hh, open_eyes=True):
        r = self.base_radius(A, Hh) + np.where(Hh > -0.02, self.features(A, Hh), 0.0)
        r += 0.022 * self.hair_mask(A, Hh) * np.clip((Hh - 0.3) / 0.2, 0, 1)
        hit = self.eye_hit(A, Hh)
        has = ~np.isnan(hit)
        hit = np.where(has, hit, 0)
        opening = self.eye_opening(A, Hh)
        lid_zone = np.clip(1 - np.abs(np.where(has, 1, 0) - 0) * 0, 0, 1)
        # skin never cuts into the eyeball: lids wrap it with some thickness
        wrap = np.where(has, np.maximum(r, hit + 0.008), r)
        r = np.where(has, wrap * (1 - opening) + (hit - 0.012) * opening if open_eyes else wrap, r)
        return r

    # --- colour ------------------------------------------------------------------------
    def colours(self, A, Hh, rng):
        L = self.look
        skin = _srgb_to_lin(L["skin"])
        hair = _srgb_to_lin(L["hair"])
        col = np.broadcast_to(skin, A.shape + (3,)).copy()
        a, h = np.abs(A), Hh
        # skin variation: warmer cheeks, nose and ears, cooler jaw
        warm = 0.5 * g(a - 40, 14, h - 0.3, 0.06) + 0.4 * g(a, 6, h - 0.33, 0.05) + 0.4 * g(a - 96, 8, h - 0.43, 0.1)
        col *= 1 + warm[..., None] * np.array([0.08, -0.03, -0.04])
        # lips
        lips = _srgb_to_lin(L["lips"])
        up = np.clip(1 - ((a / 16) ** 2 + ((h - 0.207) / 0.018) ** 2), 0, 1)
        lo = np.clip(1 - ((a / 14) ** 2 + ((h - 0.168) / 0.02) ** 2), 0, 1)
        m = np.clip(np.maximum(up, lo) * 3, 0, 1)[..., None]
        col = col * (1 - m) + lips * m
        # brows: tapered strands along the brow ridge
        bw = L["brow_weight"]
        f = np.clip((a - 8) / 38, 0, 1)
        bh = 0.545 + 0.02 * np.sin(f * math.pi * 0.8) - 0.012 * f
        thick = (0.016 - 0.009 * f) * bw
        brow = np.clip((thick - np.abs(h - bh)) / 0.004, 0, 1) * ((a > 7) & (a < 47))
        strands = 0.75 + 0.25 * rng
        b = (brow * strands)[..., None]
        col = col * (1 - b) + hair * 0.7 * b
        # scalp hair
        hm = self.hair_mask(A, Hh)
        hk = (0.7 + 0.5 * rng)[..., None]
        col = col * (1 - hm[..., None]) + hair * hk * hm[..., None]
        if L["beard"]:
            bm = self.beard_mask(A, Hh)
            col = col * (1 - bm[..., None]) + hair * hk * bm[..., None]
        return col

    # --- meshes ------------------------------------------------------------------------
    def grid(self, rows, cols, h0=-0.3, open_eyes=True):
        hs = np.linspace(h0, 1.0, rows)
        As = np.linspace(-180, 180, cols, endpoint=False)
        Aa, Hg = np.meshgrid(As, hs)
        R = self.radius(Aa, Hg, open_eyes)
        a = np.radians(Aa)
        H = self.H
        X = np.sin(a) * R * H
        Y = self.yc - np.cos(a) * R * H
        Z = self.chin + Hg * H
        return Aa, Hg, np.stack([X, Y, Z], -1)

    def make_mesh(self, name, rows, cols, open_eyes=True, colour=False, h0=-0.3):
        A, Hh, P = self.grid(rows, cols, h0, open_eyes)
        verts = P.reshape(-1, 3)
        idx = np.arange(rows * cols).reshape(rows, cols)
        a_ = idx[:-1, :]
        b_ = np.roll(idx, -1, 1)[:-1, :]
        c_ = np.roll(idx, -1, 1)[1:, :]
        d_ = idx[1:, :]
        quads = np.stack([a_, b_, c_, d_], -1).reshape(-1, 4)
        # top: collapse the last row into the pole; it already sits on the axis (radius 0)
        me = bpy.data.meshes.new(name)
        me.vertices.add(len(verts))
        me.vertices.foreach_set("co", verts.astype(np.float32).ravel())
        me.loops.add(len(quads) * 4)
        me.loops.foreach_set("vertex_index", quads.astype(np.int32).ravel())
        me.polygons.add(len(quads))
        me.polygons.foreach_set("loop_start", np.arange(0, len(quads) * 4, 4, dtype=np.int32))
        me.polygons.foreach_set("loop_total", np.full(len(quads), 4, np.int32))
        me.update(calc_edges=True)
        me.validate()
        if colour:
            rng = _strand_noise(rows, cols)
            col = self.colours(A, Hh, rng).reshape(-1, 3)
            attr = me.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
            rgba = np.concatenate([col, np.ones((len(col), 1))], 1).astype(np.float32)
            attr.data.foreach_set("color", rgba.ravel())
        ob = bpy.data.objects.new(name, me)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        bm.to_mesh(me)
        bm.free()
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        return ob

    def eyeballs(self, name, n=48):
        """Two eyeball spheres with sclera / iris / pupil vertex colours."""
        L = self.look
        objs = []
        for side in (1, -1):
            c = self.eye_centre(side)
            me = bpy.data.meshes.new(name + str(side))
            bm = bmesh.new()
            bmesh.ops.create_uvsphere(bm, u_segments=n, v_segments=n // 2, radius=EYE_R * self.H)
            bm.to_mesh(me)
            bm.free()
            look_dir = Vector((0.12 * side, -1, 0.0)).normalized()
            cols = []
            for v in me.vertices:
                d = v.co.normalized().dot(look_dir)
                if d > 0.955:
                    rgb = (0.02, 0.015, 0.015)
                elif d > 0.86:
                    k = (d - 0.86) / 0.095
                    rgb = tuple(e * (0.55 + 0.45 * k) for e in _srgb_to_lin(L["eyes"]))
                elif d > 0.845:
                    rgb = (0.05, 0.05, 0.06)
                else:
                    rgb = tuple(_srgb_to_lin((0.86, 0.83, 0.78)))
                cols.extend((*rgb, 1.0))
            attr = me.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
            attr.data.foreach_set("color", cols)
            me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
            ob = bpy.data.objects.new(name + ("_l" if side > 0 else "_r"), me)
            ob.location = c
            objs.append(ob)
        return objs


def _strand_noise(rows, cols, seed=3):
    """Hair-strand noise on the grid: stretched along the rows."""
    r = np.random.default_rng(seed)
    base = r.random((rows // 6 + 2, cols + 1))
    ys = np.linspace(0, base.shape[0] - 1.001, rows)
    y0 = ys.astype(int)
    fy = (ys - y0)[:, None]
    n = base[y0][:, :cols] * (1 - fy) + base[y0 + 1][:, :cols] * fy
    return n


def _link(ob, col_name="FACET_HEAD"):
    col = bpy.data.collections.get(col_name) or bpy.data.collections.new(col_name)
    if col.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(col)
    for c in list(ob.users_collection):
        c.objects.unlink(ob)
    col.objects.link(ob)
    return ob


def _clear(prefix):
    for ob in list(bpy.data.objects):
        if ob.name.startswith(prefix):
            bpy.data.objects.remove(ob, do_unlink=True)


def sculpt_head(spec, name="Sculpt", rows=320, cols=400):
    """High-detail head (open eyes, painted) plus eyeballs. Returns [skin, eye_l, eye_r]."""
    _clear(name)
    skin = _link(spec.make_mesh(name, rows, cols, open_eyes=True, colour=True))
    eyes = [_link(e) for e in spec.eyeballs(name + "_eye")]
    return [skin] + eyes


def head_st(spec, co, s_pow=0.6):
    """Mirrored chart coords for a head point: s = 0 at the face centre line, 1 at the back."""
    x, y, z = co
    th = math.atan2(abs(x), -(y - spec.yc))
    s = (th / math.pi) ** s_pow
    zb, zt = spec.chin - 0.3 * spec.H, spec.chin + spec.H
    return s, (z - zb) / (zt - zb)


def uv_head(spec, ob, rect=(0, 0, 1, 1), s_pow=0.6):
    """Write mirrored UVs into rect (x, y, w, h) of the texture."""
    me = ob.data
    uvl = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    x0, y0, w, h = rect
    for p in me.polygons:
        sts = [head_st(spec, me.vertices[me.loops[li].vertex_index].co, s_pow) for li in p.loop_indices]
        # the pole: take the other corners' s
        for k, li in enumerate(p.loop_indices):
            co = me.vertices[me.loops[li].vertex_index].co
            if abs(co.x) < 1e-5 and abs(co.y - spec.yc) < 1e-4:
                others = [sts[j][0] for j in range(len(sts)) if j != k]
                sts[k] = (sum(others) / len(others), sts[k][1])
        for li, (s, t) in zip(p.loop_indices, sts):
            uvl.data[li].uv = (x0 + w * min(max(s, 0), 1), y0 + h * min(max(t, 0), 1))


def _emit_vcol_material(name):
    mt = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mt.use_nodes = True
    nt = mt.node_tree
    nt.nodes.clear()
    a = nt.nodes.new("ShaderNodeVertexColor"); a.layer_name = "paint"
    e = nt.nodes.new("ShaderNodeEmission")
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(a.outputs["Color"], e.inputs["Color"])
    nt.links.new(e.outputs[0], o.inputs["Surface"])
    return mt


def bake_head(spec, high, low, size=512, extrusion=None, max_ray=None):
    """Bake colour, object normals and AO from the sculpt objects onto `low` (already UV'd).
    Returns dict of float arrays (size, size, 3) top row first."""
    scene = bpy.context.scene
    prev_engine = scene.render.engine
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 16
    try:
        scene.cycles.device = "GPU"
    except Exception:
        pass
    vm = _emit_vcol_material("SculptPaint")
    for ob in high:
        ob.data.materials.clear()
        ob.data.materials.append(vm)
    out = {}
    img = bpy.data.images.get("head_bake") or bpy.data.images.new("head_bake", size, size, alpha=False, float_buffer=True)
    if img.size[0] != size:
        img.scale(size, size)
    lm = bpy.data.materials.get("LowBake") or bpy.data.materials.new("LowBake")
    lm.use_nodes = True
    nt = lm.node_tree
    nt.nodes.clear()
    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = img
    nt.nodes.active = tn
    low.data.materials.clear()
    low.data.materials.append(lm)
    for ob in bpy.context.view_layer.objects:
        ob.select_set(False)
    for ob in high:
        ob.hide_render = False
        ob.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    ext = extrusion if extrusion is not None else 0.012
    ray = max_ray if max_ray is not None else 0.03
    bk = scene.render.bake
    bk.use_selected_to_active = True
    bk.cage_extrusion = ext
    bk.max_ray_distance = ray
    bk.margin = 16
    # nothing else in the scene may occlude the bake (other characters stand at the origin too)
    keep = set(high) | {low}
    hidden = {ob: ob.hide_render for ob in scene.objects if ob not in keep}
    for ob in hidden:
        ob.hide_render = True
    # the low head must not occlude the sculpt's AO rays
    vis = {k: getattr(low, k) for k in ("visible_diffuse", "visible_glossy", "visible_shadow", "visible_transmission",
                                        "visible_volume_scatter")}
    for k in vis:
        setattr(low, k, False)
    if scene.world is None:
        scene.world = bpy.data.worlds.new("World")
    prev_dist = scene.world.light_settings.distance
    scene.world.light_settings.distance = 0.06
    for kind in ("EMIT", "NORMAL", "AO"):
        img.generated_color = (0, 0, 0, 1)
        img.pixels = np.zeros(size * size * 4, np.float32)
        kwargs = dict(type=kind, use_selected_to_active=True, cage_extrusion=ext, max_ray_distance=ray, margin=16)
        if kind == "NORMAL":
            kwargs.update(normal_space="OBJECT")
        bpy.ops.object.bake(**kwargs)
        px = np.array(img.pixels[:], np.float32).reshape(size, size, 4)[::-1, :, :3]
        out[kind] = px.copy()
    for k, v in vis.items():
        setattr(low, k, v)
    for ob, h in hidden.items():
        ob.hide_render = h
    scene.world.light_settings.distance = prev_dist
    scene.render.engine = prev_engine
    return out


def _fill_unbaked(baked, iters=24):
    """Grow baked texels into unbaked ones (all maps zero there), so seams and the crown never sample black."""
    empty = (baked["EMIT"].sum(-1) <= 1e-6) & (baked["NORMAL"].sum(-1) <= 1e-6)
    out = {k: v.copy() for k, v in baked.items()}
    for _ in range(iters):
        if not empty.any():
            break
        acc = {k: np.zeros_like(v) for k, v in out.items()}
        cnt = np.zeros(empty.shape, np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            src = ~np.roll(np.roll(empty, dy, 0), dx, 1)
            # no wrap-around: the top rows (crown hair) must not bleed into the bottom (neck)
            if dy == 1:
                src[0] = False
            elif dy == -1:
                src[-1] = False
            if dx == 1:
                src[:, 0] = False
            elif dx == -1:
                src[:, -1] = False
            cnt += src
            for k in out:
                acc[k] += np.roll(np.roll(out[k], dy, 0), dx, 1) * src[..., None]
        grow = empty & (cnt > 0)
        for k in out:
            out[k][grow] = acc[k][grow] / cnt[grow][:, None]
        empty &= ~grow
    return out


def compose(spec, baked, light=(0.0, -0.6, 0.8), ao_pow=1.8, contrast=1.0):
    """Painted-light texture (sRGB, top row first) from the baked maps: WoW-style high-contrast
    painted light. Light is symmetric (x = 0) because the two halves share texels."""
    baked = _fill_unbaked(baked)
    col = baked["EMIT"]
    n = baked["NORMAL"] * 2 - 1
    n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    L = np.array(light) / np.linalg.norm(light)
    lam = np.clip(n @ L, 0, 1)
    ao = np.clip(baked["AO"][..., 0], 0, 1) ** ao_pow
    shade = 0.32 + 0.85 * lam ** (1.0 * contrast)
    shade *= 0.5 + 0.5 * ao
    spec_ = 0.16 * lam ** 12 * ao
    lin = col * shade[..., None] + spec_[..., None] * np.array([1.0, 0.92, 0.85])
    srgb = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.clip(lin, 0, None) ** (1 / 2.4) - 0.055)
    return np.clip(srgb, 0, 1)


# Hand-placed low-poly head vertices (angle deg from the front, height h), one half; mirrored.
# Dense where the face has form (eye ring, nose, mouth, jaw), sparse over the skull, like WoW heads.
LOW_POINTS = (
    # centre line (a=0) chin to pole
    (0, -0.25), (0, -0.1), (0, 0.0), (0, 0.07), (0, 0.13), (0, 0.163), (0, 0.19), (0, 0.215), (0, 0.255),
    (0, 0.285), (0, 0.32), (0, 0.4), (0, 0.5), (0, 0.555), (0, 0.65), (0, 0.78), (0, 0.9),
    # nose sides and wings
    (6, 0.285), (6, 0.33), (6, 0.45), (12, 0.3), (11, 0.38), (11, 0.5),
    # eye ring and centre
    (17, 0.47), (22, 0.497), (28, 0.502), (34, 0.497), (39, 0.47), (34, 0.443), (28, 0.437), (22, 0.443), (28, 0.47),
    # brow
    (14, 0.56), (26, 0.578), (38, 0.565), (49, 0.53),
    # cheek
    (40, 0.39), (52, 0.4), (28, 0.34), (44, 0.28), (56, 0.2), (34, 0.22), (20, 0.27),
    # mouth
    (8, 0.215), (8, 0.163), (14, 0.19), (19, 0.19), (12, 0.13), (12, 0.205), (12, 0.175), (26, 0.165), (26, 0.235),
    # chin and jaw
    (12, 0.07), (25, 0.06), (42, 0.07), (60, 0.09), (76, 0.11), (86, 0.2), (68, 0.0), (35, 0.0), (15, 0.0),
    # forehead, temple
    (20, 0.68), (45, 0.66), (68, 0.6), (30, 0.8), (62, 0.79), (65, 0.5), (80, 0.4),
    # ear
    (88, 0.32), (96, 0.305), (103, 0.36), (104, 0.45), (100, 0.54), (92, 0.555), (88, 0.43), (97, 0.43),
    # back of the skull
    (115, 0.25), (120, 0.48), (115, 0.68), (140, 0.1), (145, 0.36), (140, 0.62), (150, 0.82), (180, 0.0),
    (180, 0.3), (180, 0.6), (180, 0.82), (110, 0.05), (95, 0.12),
    # crown
    (30, 0.93), (90, 0.91), (150, 0.92), (60, 0.97), (120, 0.97),
    # neck
    (40, -0.25), (90, -0.25), (140, -0.25), (180, -0.25), (45, -0.1), (90, -0.08), (135, -0.1), (180, -0.1),
)
POLE_H = 1.0


def low_head_hand(spec, name="LowHead", points=LOW_POINTS, sx=0.007):
    """Low head from the hand-placed points: Delaunay in (angle, height) per half, mirrored,
    each vertex placed on the closed-eye sculpt."""
    from mathutils import geometry
    _clear(name)
    pts = list(points) + [(a, POLE_H) for a in (0, 45, 90, 135, 180)]
    co2 = [Vector((a * sx, h)) for a, h in pts]
    res = geometry.delaunay_2d_cdt(co2, [], [], 0, 1e-6)
    vout, fout = res[0], res[2]
    A = np.array([v.x / sx for v in vout])
    Hh = np.array([v.y for v in vout])
    R = spec.radius(A, Hh, open_eyes=False)
    R = np.where(Hh >= POLE_H - 1e-6, 0.0, R)
    a = np.radians(A)
    P = np.stack([np.sin(a) * R * spec.H, spec.yc - np.cos(a) * R * spec.H, spec.chin + Hh * spec.H], -1)
    verts = [tuple(p) for p in P]
    n = len(verts)
    faces = [tuple(f) for f in fout]
    # mirror: x -> -x, reversed winding; centre-line verts are merged afterwards
    verts += [(-x, y, z) for x, y, z in verts]
    faces += [tuple(i + n for i in reversed(f)) for f in fout]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-7)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    return _link(bpy.data.objects.new(name, me))


# --- base heads: Blender Studio's CC0 "Human Base Meshes" ------------------------------------
# data/heads/<kind>.npz (written by extract_base_heads.py) hold each head's skin, eye shells and
# landmarks. Our layout (LOW_POINTS, colours(), the slider fields) is written in the procedural
# head's feature heights and angles ("mine"); per head these are remapped onto its landmarks.
import os
HEADS_DIR = os.path.join(r"S:\projects\Project Aether", "tools", "blender", "data", "heads")
# procedural feature heights: under-chin, chin, lower lip, mouth, upper lip, nose base, nose tip, eye, brow
H_MINE = [-0.6, -0.25, 0.0, 0.075, 0.163, 0.19, 0.215, 0.285, 0.335, 0.47, 0.555, 1.0]
A_MINE = [0.0, 28.0, 60.0, 180.0]
# Baseline heads: (source head, shape sliders). Sliders multiply the character's own.
HEAD_PRESETS = {
    "neutral": ("neutral", {}),
    "male": ("male", {}),
    "female": ("female", {}),
    "male_heroic": ("male", dict(brow=1.6, jaw=1.8, chin=1.6, cheekbones=1.3, nose=1.15, neck=1.15)),
    "female_heroic": ("female", dict(cheekbones=1.4, jaw=0.8, chin=1.15, lips=1.3, brow=0.85, nose=0.9)),
}


def _remap_a(A, src, dst):
    return np.sign(A) * np.interp(np.abs(A), src, dst)


def load_base(kind):
    d = np.load(os.path.join(HEADS_DIR, kind + ".npz"))
    L = {k[2:]: float(d[k]) for k in d.files if k.startswith("L_")}
    return d, L


def _head_maps(L):
    """(H_BASE, A_BASE) for a head's landmarks, as fractions of its under-chin-to-crown height."""
    span = L["crown"] - L["under"]
    h = lambda z: (z - L["under"]) / span
    eye, brow = h(L["eye"]), h(L["brow"])
    hb = [-0.45, -0.15, 0.0, h(L["chin"]), h(L["lower"]), h(L["mouth"]), h(L["upper"]), h(L["subnasal"]),
          h(L["tip"]), eye, eye + 0.8 * (brow - eye), 1.0]
    eye_a = math.degrees(math.atan2(L["eye_x"], -(L["eye_y"] - L["yc"])))
    return hb, [0.0, eye_a, 58.0, 180.0]


def _npz_mesh(name, data, key, xf):
    co = xf(data[key + "_co"].astype(np.float64))
    vi, lt = data[key + "_vi"], data[key + "_lt"].astype(np.int32)
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(co))
    me.vertices.foreach_set("co", co.astype(np.float32).ravel())
    me.loops.add(len(vi))
    me.loops.foreach_set("vertex_index", vi)
    me.polygons.add(len(lt))
    me.polygons.foreach_set("loop_start", (np.cumsum(lt) - lt).astype(np.int32))
    me.polygons.foreach_set("loop_total", lt)
    me.update(calc_edges=True)
    me.validate()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    return bpy.data.objects.new(name, me)


def _mine_coords(spec, co):
    """Procedural-layout (angle, h) of fitted points on the base head."""
    A = np.degrees(np.arctan2(co[:, 0], -(co[:, 1] - spec.yc)))
    Hh = (co[:, 2] - spec.chin) / spec.H
    return _remap_a(A, spec.a_base, A_MINE), np.interp(Hh, spec.h_base, H_MINE)


def _shape_offsets(spec, Am, Hm):
    """Radial offset (fraction of H, + out) from the face sliders, in procedural-layout coordinates."""
    st = spec.st
    a, h = np.abs(Am), Hm
    out = np.zeros_like(h)
    out += (st["nose"] - 1) * 0.05 * g(a, 9, h - 0.34, 0.08)
    out += (st["brow"] - 1) * 0.05 * g(a - 24, 22, h - 0.56, 0.04)
    out += (st["brow"] - 1) * 0.015 * g(a, 8, h - 0.52, 0.04)
    out += (st["cheekbones"] - 1) * 0.035 * g(a - 48, 15, h - 0.39, 0.05)
    out += (st["lips"] - 1) * 0.025 * g(a, 16, h - 0.19, 0.035)
    out += (st["chin"] - 1) * 0.06 * g(a, 20, h - 0.07, 0.06)
    out += (st["jaw"] - 1) * 0.08 * g(a - 68, 26, h - 0.1, 0.09) * (h > -0.05)
    out += (st["ears"] - 1) * 0.08 * g(a - 96, 9, h - 0.43, 0.12)
    return out


def _cover(spec, Am, Hm, hair=0.022, beard=0.03):
    """Hair and beard thickness (fraction of H). The beard thins to nothing around the mouth, or the
    lips sit in a pit with jagged edges."""
    mouth = np.sqrt(((Hm - 0.188) / 0.036) ** 2 + (Am / 19) ** 2)
    return (hair * spec.hair_mask(Am, Hm) * np.clip((Hm - 0.3) / 0.2, 0, 1)
            + beard * spec.beard_mask(Am, Hm) * np.clip((mouth - 1.6) / 1.2, 0, 1))


def base_head(spec, kind="neutral", name="Sculpt", subdiv=1):
    """A base head fitted to spec (under-chin height, H, axis), shaped by spec's sliders and painted
    with spec.colours(). Sets spec.h_base / spec.a_base. Returns [skin, eye_l, eye_r]."""
    _clear(name)
    data, L = load_base(kind)
    spec.base_kind = kind
    spec.h_base, spec.a_base = _head_maps(L)
    s = spec.H / (L["crown"] - L["under"])

    def xf(c):
        return np.stack([c[:, 0] * s, (c[:, 1] - L["yc"]) * s + spec.yc, (c[:, 2] - L["under"]) * s + spec.chin], -1)
    skin = _link(_npz_mesh(name, data, "skin", xf))
    if subdiv:
        m = skin.modifiers.new("sub", "SUBSURF")
        m.levels = m.render_levels = subdiv
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(skin.evaluated_get(dg))
        skin.modifiers.clear()
        old = skin.data
        skin.data = me
        bpy.data.meshes.remove(old)
    me = skin.data
    co = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    Am, Hm = _mine_coords(spec, co)
    # shape sliders: radial push around the head axis; the neck scales as a whole
    dr = _shape_offsets(spec, Am, Hm) * spec.H
    rad = co[:, :2] - np.array([0.0, spec.yc])
    rl = np.linalg.norm(rad, axis=1, keepdims=True)
    unit = rad / np.maximum(rl, 1e-9)
    neck = spec.st["neck"] ** np.clip(-Hm / 0.15, 0, 1)
    co[:, :2] = np.array([0.0, spec.yc]) + unit * (rl * neck[:, None] + dr[:, None])
    me.vertices.foreach_set("co", co.ravel())
    me.update()
    # hair and beard as thickness along the normals (the base heads are bald and shaven), so the
    # low head cast onto it and the bake agree
    nrm = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("normal", nrm)
    co += nrm.reshape(-1, 3) * (_cover(spec, Am, Hm) * spec.H)[:, None]
    me.vertices.foreach_set("co", co.ravel())
    me.update()
    eye_objs = []
    for side in "LR":
        ob = _link(_npz_mesh(name + "_eye" + side, data, "eye" + side, xf))
        c = np.zeros(len(ob.data.vertices) * 3); ob.data.vertices.foreach_get("co", c); c = c.reshape(-1, 3)
        cen = c.mean(0)
        a_, h_ = _mine_coords(spec, cen[None, :])
        push = _shape_offsets(spec, a_, h_)[0] * spec.H
        d = np.array([cen[0], cen[1] - spec.yc]); d /= np.linalg.norm(d)
        c[:, :2] += d * push
        ob.data.vertices.foreach_set("co", c.ravel()); ob.data.update()
        eye_objs.append(ob)
    objs = [skin] + eye_objs
    paint_base(spec, objs)
    return objs


def paint_base(spec, objs):
    """(Re)paint a base head's "paint" colours from spec.look: skin, lips, brows, hair, beard, irises."""
    skin, eye_objs = objs[0], objs[1:]
    me = skin.data
    co = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    Am, Hm = _mine_coords(spec, co)
    r = np.random.default_rng(3).random((80, 1441))
    fa, fh = (Am + 180) * 4, np.clip(Hm + 0.6, 0, 1.6) / 1.6 * 78
    i, j = fh.astype(int), fa.astype(int)
    t = fh - i
    rng = r[i, j] * (1 - t) + r[i + 1, j] * t
    col = spec.colours(Am, Hm, rng)
    attr = me.color_attributes.get("paint") or me.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
    attr.data.foreach_set("color", np.concatenate([col, np.ones((len(col), 1))], 1).astype(np.float32).ravel())
    eye = _srgb_to_lin(spec.look["eyes"])
    for ob in eye_objs:
        # the eye shell is the visible surface: iris and pupil painted by angle from the eye's forward axis
        c = np.zeros(len(ob.data.vertices) * 3); ob.data.vertices.foreach_get("co", c); c = c.reshape(-1, 3)
        cen = c.mean(0)
        dd = (c - cen) / np.linalg.norm(c - cen, axis=1, keepdims=True)
        k = dd @ np.array([0.0, -1.0, 0.0])
        col = np.broadcast_to(_srgb_to_lin((0.84, 0.8, 0.75)), c.shape).copy()
        ring = np.clip((k - 0.84) / 0.12, 0, 1)[:, None]
        col = np.where(k[:, None] > 0.84, eye * (0.45 + 0.55 * ring), col)
        col = np.where(k[:, None] > 0.955, 0.02, col)
        col = np.where((k[:, None] > 0.82) & (k[:, None] <= 0.84), 0.05, col)
        a = ob.data.color_attributes.get("paint") or ob.data.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.concatenate([col, np.ones((len(col), 1))], 1).astype(np.float32).ravel())


def low_head_geometry(spec, high, points=LOW_POINTS, sx=0.007):
    """The LOW_POINTS layout on a base head: each point remapped to the head's landmarks and
    ray-cast onto it (skin + eyes) from outside. Below mid-face rays are horizontal (the neck casts
    outward from inside, or the shoulder flare catches the ray); above, they fan up from the head
    centre so the crown is sampled square on. Returns (verts, tris) mirrored and merged."""
    from mathutils import geometry
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new()
    dg = bpy.context.evaluated_depsgraph_get()
    for ob in high:
        tmp = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        tmp.transform(ob.matrix_world)
        bm.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
    bvh = BVHTree.FromBMesh(bm)
    bm.free()
    pts = list(points) + [(a, POLE_H) for a in (0, 45, 90, 135, 180)]
    res = geometry.delaunay_2d_cdt([Vector((a * sx, h)) for a, h in pts], [], [], 0, 1e-6)
    vout, fout = res[0], res[2]
    Am = np.array([v.x / sx for v in vout])
    Hm = np.array([v.y for v in vout])
    A, Hh = np.interp(Am, A_MINE, spec.a_base), np.interp(Hm, H_MINE, spec.h_base)
    H, verts = spec.H, []
    for a, h, am, hm_ in zip(np.radians(A), Hh, Am, Hm):
        if h <= 0.5:
            c = Vector((0, spec.yc, spec.chin + h * H))
            d = Vector((math.sin(a), -math.cos(a), 0))
            if 0.12 < hm_ < 0.25 and 6 < am < 30:
                # mouth corners: take the outermost surface nearby, or the vertex sinks into the deep
                # corner of the lips and the dent shades as a dark fang
                best = 0.0
                for da in (-0.05, 0.0, 0.05):
                    for dz in (-0.012, 0.0, 0.012):
                        dd = Vector((math.sin(a + da), -math.cos(a + da), 0))
                        o = c + Vector((0, 0, dz * H))
                        hh = bvh.ray_cast(o + dd * 2 * H, -dd, 4 * H)
                        if hh[0] is not None:
                            best = max(best, (hh[0] - o).length)
                if best > 0:
                    verts.append(tuple(c + d * best))
                    continue
        else:
            phi = (h - 0.5) / 0.5 * math.pi / 2
            c = Vector((0, spec.yc, spec.chin + 0.5 * H))
            d = Vector((math.sin(a) * math.cos(phi), -math.cos(a) * math.cos(phi), math.sin(phi)))
        hit = bvh.ray_cast(c, d, 2 * H) if h < 0.0 else bvh.ray_cast(c + d * 2 * H, -d, 4 * H)
        p = hit[0] if hit[0] is not None else c
        if am < 1e-6 or am > 180 - 1e-6:
            p.x = 0.0
        verts.append(tuple(p))
    n = len(verts)
    faces = [tuple(f) for f in fout]
    verts += [(-x, y, z) for x, y, z in verts]
    faces += [tuple(i + n for i in reversed(f)) for f in fout]
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in verts]
    for f in faces:
        try:
            bm.faces.new([vs[i] for i in f])
        except ValueError:
            pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-7)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.verts.index_update()
    out_v = [tuple(v.co) for v in bm.verts]
    out_f = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return out_v, out_f


def low_head_base(spec, high, name="LowHead", **kw):
    """low_head_geometry() as a standalone object (prototyping)."""
    _clear(name)
    v, f = low_head_geometry(spec, high, **kw)
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    return _link(bpy.data.objects.new(name, me))


def bake_chart(spec, high, low, size=512, out_px=256):
    """Bake + compose onto `low` (UVs already in [0,1] chart space); returns the sRGB chart image
    (out_px square, bottom row first, as Blender pixel order) area-averaged down from size."""
    baked = bake_head(spec, high, low, size=size, extrusion=0.015, max_ray=0.04)
    tex = compose(spec, baked)[::-1]
    k = size // out_px
    return tex.reshape(out_px, k, out_px, k, 3).mean((1, 3))
