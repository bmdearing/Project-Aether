"""Texture stage for facet_kit figures: one painted atlas per character, WC3 style.

Loaded automatically by facet_kit.py. Usage:
    atlas = Atlas(fig, size=512, look=dict(skin="skin", hair="hair_dark", eyes=(0.25, 0.45, 0.7)))
    ch = fig.realise()
    atlas.body(ch)                          # UVs for the body (mirrored region charts)
    armour(ch, fig, "Cuirass", surf, "steel", trim="gilt", atlas=atlas)   # gear gets a cell
    atlas.paint(ch)                         # paints, writes the PNG, one material for every part

What WC3 does and this copies (see SKILL.md "Facet humanoids"):
- One texture for the whole unit. Left and right share texels (mirrored charts): the head chart
  holds half a face, the arm chart one arm, which doubles resolution where it matters.
- The face gets a big chart and is painted: eyes, brows, lips, nostrils, hairline, beard.
  Geometry only gives the brow shelf, nose wedge and jaw.
- Trim, rivets and outlines are paint. A gear piece's boundary edges are drawn as a gold band
  with a highlight, a dark outline and rivets, so plates need no rim geometry.
- Light is painted per chart (top-lit, front-lit), and the vertex-colour layer keeps only soft
  occlusion, so the two don't double up.
Chart layout (UV space, origin bottom-left):
    head 0.0-0.5 x 0.5-1.0 | torso 0.5-1.0 x 0.5-1.0
    arm 0.0-0.25 x 0-0.5   | leg 0.25-0.5 x 0-0.5 | gear cells 0.5-1.0 x 0.0625-0.5
    dark swatch (insides of plates) in the gear strip at 0.5-1.0 x 0-0.0625
"""
import math
import os
import bmesh
import bpy
import numpy as np
from mathutils import Vector

CHARTS = {
    "head": (0.0, 0.5, 0.5, 0.5),
    "torso": (0.5, 0.5, 0.5, 0.5),
    "arm": (0.0, 0.0, 0.25, 0.5),
    "leg": (0.25, 0.0, 0.25, 0.5),
    "gear": (0.5, 0.0625, 0.5, 0.4375),
    "dark": (0.5, 0.0, 0.5, 0.0625),
}
REGION_CHART = {"head": "head", "neck": "head", "torso": "torso", "arm": "arm", "hand": "arm",
                "leg": "leg", "foot": "leg"}
SEAM_PAD = 1.0 / 7.0  # wrapping charts leave room for the faces that cross the seam
HEAD_S_POW = 0.6      # head chart: more texels toward the face
HEAD_INSET = 1.5 / 256  # head chart: keep the back seam and the top off the chart edge (filtering)


def head_inset(s, t):
    return HEAD_INSET + s * (1 - 2 * HEAD_INSET), HEAD_INSET + t * (1 - 2 * HEAD_INSET)


def _srgb(name):
    return np.array(MATERIALS[name][0], dtype=np.float32)


def _noise(h, w, cell, seed, stretch=(1.0, 1.0)):
    """Smooth value noise in [0,1], cell = feature size in px; stretch elongates (sx, sy)."""
    rng = np.random.default_rng(seed)
    gy = int(h / (cell * stretch[1])) + 2
    gx = int(w / (cell * stretch[0])) + 2
    g = rng.random((gy, gx)).astype(np.float32)
    ys = np.linspace(0, gy - 1.001, h)
    xs = np.linspace(0, gx - 1.001, w)
    y0, x0 = ys.astype(int), xs.astype(int)
    fy, fx = (ys - y0)[:, None], (xs - x0)[None, :]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a = g[y0][:, x0]
    b = g[y0][:, x0 + 1]
    c = g[y0 + 1][:, x0]
    d = g[y0 + 1][:, x0 + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def _tri_pixels(tri, W, H):
    """Pixels (ys, xs) inside a UV triangle plus barycentrics (n,3)."""
    p = np.array([[u * W - 0.5, v * H - 0.5] for u, v in tri], dtype=np.float64)
    x0, y0 = np.floor(p.min(0)).astype(int)
    x1, y1 = np.ceil(p.max(0)).astype(int)
    x0, y0 = max(x0, 0), max(y0, 0)
    x1, y1 = min(x1, W - 1), min(y1, H - 1)
    if x1 < x0 or y1 < y0:
        return None
    ys, xs = np.mgrid[y0:y1 + 1, x0:x1 + 1]
    xs, ys = xs.ravel(), ys.ravel()
    (ax, ay), (bx, by), (cx, cy) = p
    det = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
    if abs(det) < 1e-12:
        return None
    l1 = ((by - cy) * (xs - cx) + (cx - bx) * (ys - cy)) / det
    l2 = ((cy - ay) * (xs - cx) + (ax - cx) * (ys - cy)) / det
    l3 = 1 - l1 - l2
    eps = -0.02
    inside = (l1 >= eps) & (l2 >= eps) & (l3 >= eps)
    return ys[inside], xs[inside], np.stack([l1[inside], l2[inside], l3[inside]], 1)


def _line(img, a, b, color, width, W, H, alpha=1.0):
    """Thick anti-aliased segment between UV points a and b."""
    ax, ay = a[0] * W, a[1] * H
    bx, by = b[0] * W, b[1] * H
    x0, x1 = int(min(ax, bx) - width - 1), int(max(ax, bx) + width + 2)
    y0, y1 = int(min(ay, by) - width - 1), int(max(ay, by) + width + 2)
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W), min(y1, H)
    if x1 <= x0 or y1 <= y0:
        return
    ys, xs = np.mgrid[y0:y1, x0:x1] + 0.5
    dx, dy = bx - ax, by - ay
    L2 = dx * dx + dy * dy or 1e-9
    t = np.clip(((xs - ax) * dx + (ys - ay) * dy) / L2, 0, 1)
    d = np.hypot(xs - (ax + t * dx), ys - (ay + t * dy))
    k = np.clip(width / 2 + 0.5 - d, 0, 1)[..., None] * alpha
    img[y0:y1, x0:x1] = img[y0:y1, x0:x1] * (1 - k) + np.asarray(color, np.float32) * k


def region_st(fig, region, co):
    """Chart coordinates (s, t) in [0,1] for a body-space point in a region chart."""
    x, y, z = co
    if region == "head":
        H, chin, yc = fig.head_H, fig.head_chin, fig.head_yc
        th = math.atan2(abs(x), -(y - yc))
        s = (th / math.pi) ** HEAD_S_POW
        zb, zt = chin - 0.2 * H, chin + H
        return s, (z - zb) / (zt - zb)
    if region == "torso":
        yc = fig.bone("spine_02").y
        th = math.atan2(abs(x), -(y - yc))
        z0 = fig.m.co[fig.trows["hip"][0][0]].z - 0.03
        z1 = fig.m.co[fig.trows["collar"][0][0]].z + 0.03
        return th / math.pi, (z - z0) / (z1 - z0)
    if region == "arm":
        sh = fig.bone("upperarm_l")
        phi = math.atan2(y - sh.y, z - sh.z)  # 0 on top, +-pi underneath (the seam)
        return (phi + math.pi) / (2 * math.pi), (abs(x) - 0.14) / (1.03 - 0.14)
    if region == "leg":
        hip = fig.bone("thigh_l")
        phi = math.atan2(-(y - 0.01), abs(x) - hip.x)  # 0 outward, +-pi inner side (seam)
        return (phi + math.pi) / (2 * math.pi), z / 0.97
    raise KeyError(region)


class Atlas:
    def __init__(self, fig, size=512, look=None):
        self.fig = fig
        self.size = size
        self.look = dict(skin="skin", hair="hair_dark", hair_style="short", beard=False,
                         eyes=(0.28, 0.42, 0.62), lips=(0.62, 0.36, 0.33), brow_weight=1.0)
        self.look.update(getattr(fig, "head_look", None) or {})
        self.look.update(look or {})
        self.cells = {}
        self.boundaries = []  # (cell rect, [(uv_a, uv_b), ...], trim palette name)
        self.hair_cells = set()  # gear cells painted as hair locks (facet_hair)
        self.parts = []

    # --- body UVs ------------------------------------------------------------
    def _region_st(self, region, co):
        return region_st(self.fig, region, co)

    def _unused(self, region, co):
        fig = self.fig
        x, y, z = co
        if region == "head":
            H, chin, yc = fig.head_H, fig.head_chin, fig.head_yc
            th = math.atan2(abs(x), -(y - yc))
            s = (th / math.pi) ** HEAD_S_POW
            zb, zt = chin - 0.2 * H, chin + H
            return s, (z - zb) / (zt - zb)
        if region == "torso":
            yc = fig.bone("spine_02").y
            th = math.atan2(abs(x), -(y - yc))
            z0 = fig.m.co[fig.trows["hip"][0][0]].z - 0.03
            z1 = fig.m.co[fig.trows["collar"][0][0]].z + 0.03
            return th / math.pi, (z - z0) / (z1 - z0)
        if region == "arm":
            sh = fig.bone("upperarm_l")
            phi = math.atan2(y - sh.y, z - sh.z)  # 0 on top, +-pi underneath (the seam)
            return (phi + math.pi) / (2 * math.pi), (abs(x) - 0.14) / (1.03 - 0.14)
        if region == "leg":
            hip = fig.bone("thigh_l")
            phi = math.atan2(-(y - 0.01), abs(x) - hip.x)  # 0 outward, +-pi inner side (seam)
            return (phi + math.pi) / (2 * math.pi), z / 0.97
        raise KeyError(region)

    def chart_uv(self, chart, s, t):
        x, y, w, h = CHARTS[chart]
        if chart in ("arm", "leg"):
            s = s / (1 + SEAM_PAD)
        if chart == "head":
            s, t = head_inset(min(max(s, 0.0), 1.0), min(max(t, 0.0), 1.0))
        return x + w * min(max(s, 0.0), 1.0), y + h * min(max(t, 0.0), 1.0)

    def body(self, ch):
        fig = self.fig
        obj = fig.obj
        me = obj.data
        uvl = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
        for pi, p in enumerate(me.polygons):
            tag = fig.tri_tag[pi]
            region = REGION_CHART[tag.split("_")[0]]
            sts = [self._region_st(region, me.vertices[me.loops[li].vertex_index].co) for li in p.loop_indices]
            if region in ("arm", "leg"):
                ss = [st[0] for st in sts]
                if max(ss) - min(ss) > 0.5:
                    sts = [(s_ + 1.0 if s_ < 0.5 else s_, t_) for s_, t_ in sts]
            if region == "head":
                # apex and other on-axis vertices: take the face's other corners' s
                for k, li in enumerate(p.loop_indices):
                    co = me.vertices[me.loops[li].vertex_index].co
                    if abs(co.x) < 1e-4 and abs(co.y - fig.head_yc) < 0.01:
                        others = [sts[j][0] for j in range(len(sts)) if j != k]
                        sts[k] = (sum(others) / len(others), sts[k][1])
            for li, (s_, t_) in zip(p.loop_indices, sts):
                uvl.data[li].uv = self.chart_uv(region, s_, t_)
        self.parts.append(obj)

    # --- gear cells ------------------------------------------------------------
    def cell(self, name, span=(1, 1)):
        """The gear cell of a piece: the first free slot (row-major) of a 4x4 grid; span=(cols, rows)
        reserves a bigger block (hair wants the texels). The first call for a name decides its size."""
        key = name[:-2] if name[-2:] in ("_l", "_r") else name
        if key not in self.cells:
            cols, rows = getattr(self, "gear_grid", (4, 4))
            gx, gy, gw, gh = CHARTS["gear"]
            cw, chh = gw / cols, gh / rows
            used = self.__dict__.setdefault("_cell_used", set())
            sc, sr = span
            free = [(c, r) for r in range(rows - sr + 1) for c in range(cols - sc + 1)
                    if not any((c + i, r + j) in used for i in range(sc) for j in range(sr))]
            if not free:
                raise ValueError(f"gear atlas full ({cols * rows} cells)")
            c, r = free[0]
            used.update((c + i, r + j) for i in range(sc) for j in range(sr))
            pad = 0.004
            self.cells[key] = (gx + c * cw + pad, gy + r * chh + pad, sc * cw - 2 * pad, sr * chh - 2 * pad)
        return self.cells[key]

    # --- painting --------------------------------------------------------------
    def paint(self, ch, path=None):
        W = H = self.size
        img = np.full((H, W, 3), 0.5, np.float32)
        mat_id = np.full((H, W), -1, np.int32)
        names = []
        chart_mask = {}
        for obj in self.parts:
            me = obj.data
            uvl = me.uv_layers.active
            for p in me.polygons:
                mname = me.materials[p.material_index].name
                pal = mname[:-2] if mname.endswith("_w") else mname
                if pal not in names:
                    names.append(pal)
                col = _srgb(pal) if pal in MATERIALS else np.array((0.5, 0.5, 0.5), np.float32)
                li = list(p.loop_indices)
                for k in range(1, len(li) - 1):
                    tri = [tuple(uvl.data[j].uv) for j in (li[0], li[k], li[k + 1])]
                    r = _tri_pixels(tri, W, H)
                    if r is None:
                        continue
                    ys, xs, _ = r
                    img[ys, xs] = col
                    mat_id[ys, xs] = names.index(pal)
        self.mat_names = names
        if self.look.get("painter", PAINTER_DEFAULT) == "wc3":
            paint_wc3(self, img, mat_id)  # facet_texture.py: per-material painters from the real surface
        else:
            self._paint_light(img)
            self._paint_materials(img, mat_id)
            self._paint_outlines(img, mat_id)
            self._paint_gear_light(img, mat_id)
        if getattr(self.fig, "head_spec", None) is not None:
            self._paint_head_bake(img)
        else:
            self._paint_face(img)
        self._paint_trim(img)
        self._dilate(img, mat_id >= 0, 4)
        x, y, w, h = CHARTS["dark"]
        img[int(y * H):int((y + h) * H), int(x * W):int((x + w) * W)] = (0.08, 0.07, 0.07)
        img = np.clip(img, 0, 1)
        self.image_array = img
        name = self.fig.name + "_atlas"
        im = bpy.data.images.get(name)
        if im:
            bpy.data.images.remove(im)
        im = bpy.data.images.new(name, W, H, alpha=False)
        rgba = np.concatenate([img, np.ones((H, W, 1), np.float32)], 2)
        im.pixels = rgba.ravel()
        if path:
            im.filepath_raw, im.file_format = path, "PNG"
            im.save()
        # glTF names the embedded image after its file; pack and drop the path so it uses `name`
        im.pack()
        im.filepath_raw = ""
        self.image = im
        self._apply_material(ch, im)
        return im

    @staticmethod
    def _dilate(img, filled, n):
        """Edge padding: grow painted texels into empty ones so filtering at chart edges and
        mip levels never reaches unrelated colours."""
        filled = filled.copy()
        for _ in range(n):
            acc = np.zeros_like(img)
            cnt = np.zeros(filled.shape, np.float32)
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                sh_f = np.roll(np.roll(filled, dy, 0), dx, 1)
                sh_i = np.roll(np.roll(img, dy, 0), dx, 1)
                acc += sh_i * sh_f[..., None]
                cnt += sh_f
            grow = (~filled) & (cnt > 0)
            img[grow] = acc[grow] / cnt[grow][:, None]
            filled |= grow

    def _chart_px(self, chart):
        x, y, w, h = CHARTS[chart]
        S = self.size
        return int(y * S), int((y + h) * S), int(x * S), int((x + w) * S)

    def _paint_light(self, img):
        """Painted light per chart, from what each chart coordinate means on the body."""
        for chart in ("head", "torso", "arm", "leg"):
            y0, y1, x0, x1 = self._chart_px(chart)
            h, w = y1 - y0, x1 - x0
            t = np.linspace(0, 1, h)[:, None]
            s = np.linspace(0, 1, w)[None, :]
            if chart == "head":
                th = s ** (1 / HEAD_S_POW) * math.pi
                L = 0.86 + 0.10 * np.cos(th) + 0.10 * t
            elif chart == "torso":
                th = s * math.pi
                L = 0.80 + 0.12 * np.cos(th) + 0.18 * t
            elif chart == "arm":
                phi = s * (1 + SEAM_PAD) * 2 * math.pi - math.pi
                L = 0.80 + 0.20 * np.cos(phi) + 0.0 * t
            else:
                phi = s * (1 + SEAM_PAD) * 2 * math.pi - math.pi
                L = 0.78 + 0.12 * np.sin(phi) + 0.16 * t
            img[y0:y1, x0:x1] *= L[..., None] if L.ndim == 2 else L

    def _paint_materials(self, img, mat_id):
        """Per material family surface detail: cloth folds, leather grain, metal sheen, hair strands."""
        S = self.size
        fold = _noise(S, S, 10, 3, stretch=(0.6, 4.0))
        grain = _noise(S, S, 3, 5)
        broad = _noise(S, S, 40, 11)
        for i, pal in enumerate(self.mat_names):
            m = mat_id == i
            if not m.any():
                continue
            fam = wear_family(pal)
            if pal.startswith("hair"):
                continue  # hair strands are painted per hair cell (_paint_gear_light)
            elif fam == "cloth":
                k = 0.84 + 0.26 * fold
            elif fam == "leather":
                k = 0.86 + 0.18 * grain + 0.08 * broad
            elif fam == "metal":
                k = 0.82 + 0.3 * broad + 0.08 * grain
            else:
                k = 0.95 + 0.08 * broad
            img[m] *= k[m][:, None]

    def _paint_gear_light(self, img, mat_id):
        """Metal in WC3 is painted high-contrast: dark bottom, bright band near the top, white top."""
        S = self.size
        metal = np.isin(mat_id, [i for i, p in enumerate(self.mat_names) if wear_family(p) == "metal"])
        for (x, y, w, h) in self.cells.values():
            y0, y1, x0, x1 = int(y * S), int((y + h) * S), int(x * S), int((x + w) * S)
            t = np.linspace(0, 1, y1 - y0)[:, None]
            L = 0.55 + 0.55 * t + 0.35 * np.exp(-((t - 0.72) / 0.08) ** 2)
            L = np.repeat(L, x1 - x0, 1)
            m = metal[y0:y1, x0:x1]
            reg = img[y0:y1, x0:x1]
            reg[m] = reg[m] * L[m][:, None]
        # hair, painted as on WC3 heroes (the Sorceress' swatch): a mid tone covered in short
        # strokes, dark and light, flowing root to tip and gathering toward the tip, the grooves
        # between clumps a little darker, a sheen high on the head. s across one clump (grooves at
        # 0 and 1), t from the crown (0) to the tips (1).
        for key in sorted(self.hair_cells):
            x, y, w, h = self.cells[key]
            y0, y1, x0, x1 = int(y * S), int((y + h) * S), int(x * S), int((x + w) * S)
            t = np.linspace(0, 1, y1 - y0)[:, None]
            s = np.linspace(0, 1, x1 - x0)[None, :]
            spine = 1 - np.abs(2 * s - 1)
            L = (0.66 + 0.3 * spine ** 0.6) * (0.95 + 0.12 * np.sqrt(t) - 0.3 * t ** 3)
            L = L + 0.22 * np.exp(-((t - 0.18) / 0.08) ** 2) * spine  # sheen
            stroke = np.zeros((y1 - y0, x1 - x0))
            rng = np.random.default_rng(17)
            for _k in range(260):
                xs = rng.uniform(0.04, 0.96)
                ta = rng.uniform(-0.1, 0.95)
                tb = ta + rng.uniform(0.08, 0.3)
                wd = rng.uniform(0.01, 0.025)
                xt = 0.5 + (xs - 0.5) * (1 - 0.35 * t)
                taper = np.clip(np.sin(np.pi * (t - ta) / (tb - ta)), 0, 1)  # pointed both ends
                prof = np.clip(1 - np.abs(s - xt) / (wd * taper + 1e-6), 0, 1) * ((t > ta) & (t < tb))
                val = rng.uniform(0.25, 0.5) if rng.random() < 0.55 else -rng.uniform(0.2, 0.4)
                stroke = np.where(prof > 0.2, val * prof, stroke)  # later strokes paint over
            lit = np.clip(stroke, 0, None)
            L = L * (1 + stroke)
            reg = img[y0:y1, x0:x1]
            grey = reg.mean(2, keepdims=True)
            reg[:] = (grey + (reg - grey) * (1 + 1.2 * lit)[..., None]) * L[..., None]  # light strokes richer

    def _paint_outlines(self, img, mat_id):
        """Dark line where two materials meet, light line just inside the upper one (painted bevel)."""
        S = self.size
        chart = np.full((S, S), -1, np.int32)
        for k, (x, y, w, h) in enumerate(list(CHARTS.values()) + list(self.cells.values())):
            chart[int(y * S):int((y + h) * S), int(x * S):int((x + w) * S)] = k
        edge = np.zeros((S, S), bool)
        for dy, dx in ((0, 1), (1, 0)):
            a = mat_id
            b = np.roll(np.roll(mat_id, dy, 0), dx, 1)
            same_chart = chart == np.roll(np.roll(chart, dy, 0), dx, 1)
            e = (a != b) & (a >= 0) & (b >= 0) & same_chart
            if dx:
                e[:, 0] = False
            if dy:
                e[0, :] = False
            edge |= e
        grown = edge | np.roll(edge, 1, 0) | np.roll(edge, 1, 1)
        img[grown] *= 0.45
        hi = np.roll(grown, -2, 0) & ~grown & (mat_id >= 0)
        img[hi] = np.minimum(img[hi] * 1.25, 1.0)

    # Face ----------------------------------------------------------------------
    def _head_px(self, ang_deg, h):
        """Head chart pixel (x, y) for a face landmark at angle (deg from front) and height
        (fraction of H above the chin): the same coordinates the geometry's features use."""
        fig = self.fig
        H = fig.head_H
        s = (min(abs(ang_deg), 180) / 180.0) ** HEAD_S_POW
        z = fig.head_chin + h * H
        zb, zt = fig.head_chin - 0.2 * H, fig.head_chin + H
        u, v = self.chart_uv("head", s, (z - zb) / (zt - zb))
        return u * self.size, v * self.size

    def _blob(self, img, cx, cy, rx, ry, color, alpha=1.0, shape="ellipse", mul=False, soft=1.0):
        S = self.size
        x0, x1 = int(cx - rx - 2), int(cx + rx + 3)
        y0, y1 = int(cy - ry - 2), int(cy + ry + 3)
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, S), min(y1, S)
        ys, xs = np.mgrid[y0:y1, x0:x1] + 0.5
        dx, dy = (xs - cx) / max(rx, 0.5), (ys - cy) / max(ry, 0.5)
        if shape == "almond":
            lim = 1 - dx * dx
            d = np.where(lim > 0, np.abs(dy) / np.maximum(lim, 1e-3), 9)
        else:
            d = np.sqrt(dx * dx + dy * dy)
        k = np.clip((1 - d) * max(rx, ry) / soft, 0, 1)[..., None] * alpha
        c = np.asarray(color, np.float32)
        reg = img[y0:y1, x0:x1]
        img[y0:y1, x0:x1] = reg * (1 - k + k * c) if mul else reg * (1 - k) + c * k

    def _paint_face(self, img):
        fig, L, S = self.fig, self.look, self.size
        hp = self._head_px
        px_per_deg = (hp(30, 0.5)[0] - hp(20, 0.5)[0]) / 10
        px_per_h = (hp(20, 0.6)[1] - hp(20, 0.5)[1]) * 10  # pixels per unit h (one head height)
        hair = _srgb(L["hair"]) if L["hair"] in MATERIALS else np.array(L["hair"], np.float32)
        y0, y1, x0, x1 = self._chart_px("head")
        # hair: above a hairline that drops toward the nape
        if L["hair_style"] != "bald":
            ys, xs = np.mgrid[y0:y1, x0:x1]
            s = (xs - x0) / (x1 - x0)
            ang = s ** (1 / HEAD_S_POW) * 180
            zb, zt = fig.head_chin - 0.2 * fig.head_H, fig.head_chin + fig.head_H
            hh = ((ys - y0) / (y1 - y0) * (zt - zb) + zb - fig.head_chin) / fig.head_H
            line = np.interp(ang, [0, 40, 70, 88, 100, 130, 180], [0.74, 0.73, 0.62, 0.46, 0.52, 0.22, 0.12])
            if L["hair_style"] == "long":
                line = np.interp(ang, [0, 30, 50, 80, 180], [0.76, 0.74, 0.5, -0.2, -0.2])
            ragged = _noise(y1 - y0, x1 - x0, 3.0, 23, stretch=(0.6, 1.0)) - 0.5
            edge = hh - (line + 0.02 * ragged)
            streak = _noise(y1 - y0, x1 - x0, 2.0, 21, stretch=(0.3, 6.0))
            k = (0.65 + 0.6 * streak)[..., None]
            a = np.clip(edge / 0.012 + 0.5, 0, 1)[..., None]  # soft hairline
            reg = img[y0:y1, x0:x1]
            reg[:] = reg * (1 - a) + hair * k * a
            # thinner hair just under the line: a shadow band, as painted on WC3 faces
            band = np.clip(1 - np.abs(edge + 0.02) / 0.02, 0, 1)[..., None] * 0.25
            reg[:] = reg * (1 - band) + hair * band
            if L["beard"]:
                # soft-edged: top edge from the sideburn down to the moustache, lips left clear
                top = 0.265 - 0.02 * (ang / 30) ** 2 + 0.17 * np.clip((ang - 40) / 45, 0, 1)
                bot = -0.03 + 0.1 * (ang / 80) ** 2
                mouth = np.sqrt(((hh - 0.185) / 0.03) ** 2 + (ang / 17) ** 2)
                a = (np.clip((top - hh) / 0.02, 0, 1) * np.clip((hh - bot) / 0.03, 0, 1)
                     * np.clip((mouth - 1) / 0.25, 0, 1) * np.clip((92 - ang) / 8, 0, 1))
                a = (a * (0.75 + 0.25 * streak))[..., None]
                beard = np.minimum(hair * 1.25 + 0.03, 1.0) * k
                reg[:] = reg * (1 - a) + beard * a
        brow_c = hair * 0.7
        W = S

        def stroke(points, color, width, alpha=1.0):
            pts = [hp(a_, h_) for a_, h_ in points]
            pts = [(x / W, y / W) for x, y in pts]
            for p0, p1 in zip(pts, pts[1:]):
                _line(img, p0, p1, color, width, W, W, alpha)

        def shade(a, h, ra, rh, mul, alpha, soft=6):
            self._blob(img, *hp(a, h), ra * px_per_deg, rh * px_per_h, mul, alpha, mul=True, soft=soft)

        # Planes first (rows: mouth .19, nose tip .285, eyes .45, brow .56), then features.
        shade(22, 0.505, 24, 0.045, (0.7, 0.58, 0.55), 0.65, soft=8)   # shadow under the brow shelf
        shade(0, 0.38, 4, 0.08, (1.15, 1.12, 1.08), 0.35, soft=6)      # lit nose ridge
        shade(13, 0.37, 5, 0.08, (0.78, 0.68, 0.65), 0.5, soft=5)      # nose side
        shade(6, 0.25, 6, 0.022, (0.78, 0.66, 0.63), 0.3, soft=4)      # under the nose
        shade(46, 0.33, 12, 0.045, (1.12, 1.05, 1.0), 0.45, soft=7)    # cheekbone light
        shade(60, 0.2, 20, 0.08, (0.88, 0.8, 0.78), 0.4, soft=14)     # cheek hollow
        shade(40, 0.02, 45, 0.06, (0.7, 0.6, 0.58), 0.6, soft=10)      # under the jaw
        shade(0, 0.115, 10, 0.025, (0.82, 0.72, 0.7), 0.4, soft=4)     # under the lower lip
        shade(0, 0.65, 30, 0.08, (1.08, 1.06, 1.04), 0.35, soft=10)    # forehead light
        # eye
        ex, ey = hp(28, 0.45)
        erx, ery = 10.5 * px_per_deg, 0.026 * px_per_h
        self._blob(img, ex, ey, erx, ery, (0.86, 0.83, 0.77), 1.0, shape="almond")
        self._blob(img, ex - 0.08 * erx, ey, ery * 0.95, ery * 0.95, L["eyes"], 1.0)
        self._blob(img, ex - 0.08 * erx, ey, ery * 0.45, ery * 0.45, (0.04, 0.03, 0.03), 1.0)
        self._blob(img, ex - 0.08 * erx - 1.2, ey + 1.2, 1.0, 1.0, (1, 1, 1), 0.9)
        lid = [(28 + 10.5 * k, 0.45 + 0.026 * (1 - k * k) * 1.1 + 0.004 * k) for k in np.linspace(-1, 1, 9)]
        stroke(lid, (0.1, 0.06, 0.05), 2.2)
        stroke([(28 + 9 * k, 0.45 + 0.05 * (1 - k * k) * 0.9) for k in np.linspace(-0.8, 0.9, 7)], (0.5, 0.36, 0.33), 1.0, 0.6)  # crease
        stroke([(28 + 9.5 * k, 0.45 - 0.026 * (1 - k * k)) for k in np.linspace(-0.9, 0.9, 7)], (0.48, 0.32, 0.29), 1.0, 0.6)
        # brow: a tapering stroke along the brow shelf, thick at the inner end
        bw = L["brow_weight"]
        for k in range(14):
            f0, f1 = k / 14, (k + 1) / 14
            a0, a1 = 8 + 38 * f0, 8 + 38 * f1
            h0 = 0.535 + 0.02 * math.sin(f0 * math.pi * 0.8) - 0.012 * f0
            h1 = 0.535 + 0.02 * math.sin(f1 * math.pi * 0.8) - 0.012 * f1
            stroke([(a0, h0), (a1, h1)], brow_c, (5.0 - 2.8 * f0) * bw * px_per_h / 200)
        # nostrils and the nose tip edge
        for side_a in (6.5,):
            self._blob(img, *hp(side_a, 0.268), 1.4 * px_per_deg, 0.006 * px_per_h, (0.32, 0.17, 0.15), 0.65, soft=1.5)
        stroke([(13, 0.3), (15, 0.33)], (0.45, 0.28, 0.25), 1.2, 0.5)
        # mouth: upper lip darker than the lower, the line between with down-turned corners
        lips = np.array(L["lips"], np.float32)
        self._blob(img, *hp(0, 0.2), 16 * px_per_deg, 0.017 * px_per_h, lips * 0.8, 0.85, soft=2)
        self._blob(img, *hp(0, 0.168), 13 * px_per_deg, 0.02 * px_per_h, lips, 0.75, soft=2)
        stroke([(0, 0.188), (7, 0.188), (13, 0.186), (17, 0.18)], (0.18, 0.07, 0.06), 2.0)
        stroke([(0, 0.158), (6, 0.16)], (1.0, 0.85, 0.8), 1.2, 0.35)   # lower lip highlight
        # ear (column 100, between the eye and nose rows): rim, bowl and a shadow behind
        shade(108, 0.37, 5, 0.09, (0.8, 0.68, 0.66), 0.35, soft=6)
        ear = [(96 + 7 * math.sin(t), 0.37 + 0.085 * math.cos(t)) for t in np.linspace(-0.2, math.pi * 1.05, 10)]
        stroke(ear, (0.42, 0.27, 0.24), 2.2, 0.8)
        shade(97, 0.37, 3.5, 0.05, (0.75, 0.6, 0.58), 0.6, soft=3)

    def _paint_head_bake(self, img):
        """Baked base head: repaint the source head with this look, bake it onto the body's head and
        neck faces (UVs = head chart coordinates) and paste the result over the head chart."""
        fig = self.fig
        fh = head_module()
        spec = fig.head_spec
        L = self.look
        spec.look.update(dict(skin=tuple(_srgb(L["skin"])) if isinstance(L["skin"], str) else L["skin"],
                              hair=tuple(_srgb(L["hair"])) if isinstance(L["hair"], str) else L["hair"],
                              eyes=L["eyes"], lips=L["lips"], brow_weight=L["brow_weight"],
                              hair_style=L["hair_style"], beard=L["beard"]))
        fh["paint_base"](spec, fig.head_high)
        src = fig.obj.data
        polys = [p for p in src.polygons if fig.tri_tag[p.index] in ("head", "neck")]
        me = bpy.data.meshes.new("HeadBakeLow")
        me.from_pydata([tuple(v.co) for v in src.vertices], [], [tuple(p.vertices) for p in polys])
        uvl = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            sts = [region_st(fig, "head", me.vertices[me.loops[li].vertex_index].co) for li in p.loop_indices]
            for k, li in enumerate(p.loop_indices):
                co = me.vertices[me.loops[li].vertex_index].co
                if abs(co.x) < 1e-4 and abs(co.y - fig.head_yc) < 0.01:
                    others = [sts[j][0] for j in range(len(sts)) if j != k]
                    sts[k] = (sum(others) / len(others), sts[k][1])
            for li, (s_, t_) in zip(p.loop_indices, sts):
                uvl.data[li].uv = head_inset(min(max(s_, 0.0), 1.0), min(max(t_, 0.0), 1.0))
        low = bpy.data.objects.new("HeadBakeLow", me)
        low.matrix_world = fig.obj.matrix_world
        bpy.context.scene.collection.objects.link(low)
        y0, y1, x0, x1 = self._chart_px("head")
        try:
            chart = fh["bake_chart"](spec, fig.head_high, low, size=2 * (y1 - y0), out_px=y1 - y0)
        finally:
            bpy.data.objects.remove(low, do_unlink=True)
            bpy.data.meshes.remove(me)
            for ob in fig.head_high:
                ob.hide_render = True
        img[y0:y1, x0:x1] = chart

    # Trim ----------------------------------------------------------------------
    def _paint_trim(self, img):
        S = self.size
        for rect, segs, trim, width in self.boundaries:
            col = _srgb(trim)
            for a, b in segs:
                _line(img, a, b, col * 0.35, width + 3, S, S)
            for a, b in segs:
                _line(img, a, b, col, width, S, S)
            for a, b in segs:
                _line(img, a, b, np.minimum(col * 1.45, 1.0), max(width * 0.3, 1.0), S, S, alpha=0.8)
            # rivets every ~14 px along the band
            for a, b in segs:
                L = math.hypot((b[0] - a[0]) * S, (b[1] - a[1]) * S)
                n = int(L // 14)
                for k in range(n):
                    t = (k + 0.5) / max(n, 1)
                    cx = (a[0] + (b[0] - a[0]) * t) * S
                    cy = (a[1] + (b[1] - a[1]) * t) * S
                    self._blob(img, cx, cy, 1.8, 1.8, col * 0.4, 0.9)
                    self._blob(img, cx - 0.4, cy + 0.4, 1.0, 1.0, np.minimum(col * 1.6, 1), 0.9)

    def _apply_material(self, ch, im):
        mat = bpy.data.materials.get(self.fig.name + "_atlas_w") or bpy.data.materials.new(self.fig.name + "_atlas_w")
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = im
        tex.interpolation = "Linear"
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "wear"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(tex.outputs["Color"], mix.inputs[6])
        nt.links.new(vc.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs[0], out.inputs[0])
        bsdf.inputs["Roughness"].default_value = 0.75
        for obj in self.parts:
            me = obj.data
            me.materials.clear()
            me.materials.append(mat)
            paint_obj(obj, "facet", strength=0.35, centre=0.97)
        self.material = mat


def gear_uvs(atlas, name, surf):
    """Map a Surface's own (s, t) per vertex into the piece's gear cell. Returns per-vertex UVs."""
    x, y, w, h = atlas.cell(name)
    st = surf.st
    ss = [p[0] for p in st]
    ts = [p[1] for p in st]
    s0, s1, t0, t1 = min(ss), max(ss), min(ts), max(ts)
    ds, dt = (s1 - s0) or 1.0, (t1 - t0) or 1.0
    return [(x + w * (s_ - s0) / ds, y + h * (t_ - t0) / dt) for s_, t_ in st], (x, y, w, h)
