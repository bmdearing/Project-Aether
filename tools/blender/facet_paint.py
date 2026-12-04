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
HEAD_S_POW = 0.7      # head chart: more texels toward the face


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
        self.look.update(look or {})
        self.cells = {}
        self.boundaries = []  # (cell rect, [(uv_a, uv_b), ...], trim palette name)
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
    def cell(self, name):
        key = name[:-2] if name[-2:] in ("_l", "_r") else name
        if key not in self.cells:
            n = len(self.cells)
            cols, rows = 4, 4
            gx, gy, gw, gh = CHARTS["gear"]
            cw, chh = gw / cols, gh / rows
            c, r = n % cols, n // cols
            if r >= rows:
                raise ValueError("gear atlas full (16 cells)")
            pad = 0.004
            self.cells[key] = (gx + c * cw + pad, gy + r * chh + pad, cw - 2 * pad, chh - 2 * pad)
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
        self._paint_light(img)
        self._paint_materials(img, mat_id)
        self._paint_outlines(img, mat_id)
        self._paint_gear_light(img, mat_id)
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
        streak = _noise(S, S, 2.5, 9, stretch=(0.35, 6.0))
        broad = _noise(S, S, 40, 11)
        for i, pal in enumerate(self.mat_names):
            m = mat_id == i
            if not m.any():
                continue
            fam = wear_family(pal)
            if pal.startswith("hair"):
                k = 0.7 + 0.55 * streak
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
            m = hh > line + 0.012 * np.sin(xs * 0.9)
            streak = _noise(y1 - y0, x1 - x0, 2.0, 21, stretch=(0.3, 6.0))
            k = (0.65 + 0.6 * streak)[..., None]
            img[y0:y1, x0:x1][m] = (hair * k)[m]
            if L["beard"]:
                mouth = ((hh - 0.183) / 0.032) ** 2 + (ang / 19) ** 2 < 1
                bm = (hh < 0.30 - 0.12 * (ang / 80) ** 2) & (ang < 80) & ~mouth & (hh > -0.03 + 0.1 * (ang / 80) ** 2)
                img[y0:y1, x0:x1][bm] = (hair * k)[bm]
        brow_c = hair * 0.7
        W = S

        def stroke(points, color, width, alpha=1.0):
            pts = [hp(a_, h_) for a_, h_ in points]
            pts = [(x / W, y / W) for x, y in pts]
            for p0, p1 in zip(pts, pts[1:]):
                _line(img, p0, p1, color, width, W, W, alpha)

        # socket shadow, then the eye
        ex, ey = hp(27, 0.462)
        erx, ery = 10.0 * px_per_deg, 0.024 * px_per_h
        self._blob(img, ex, ey, erx * 1.35, ery * 1.9, (0.88, 0.8, 0.76), 0.3, mul=True, soft=5)
        self._blob(img, ex, ey, erx, ery, (0.88, 0.85, 0.78), 1.0, shape="almond")
        self._blob(img, ex - 0.1 * erx, ey, ery * 0.9, ery * 0.9, L["eyes"], 1.0)
        self._blob(img, ex - 0.1 * erx, ey, ery * 0.4, ery * 0.4, (0.04, 0.03, 0.03), 1.0)
        self._blob(img, ex - 0.1 * erx - 1.2, ey + 1.2, 0.9, 0.9, (1, 1, 1), 0.9)
        lid = [(27 + 10 * k, 0.462 + 0.024 * (1 - k * k) * 1.05) for k in np.linspace(-1, 1, 9)]
        stroke(lid, (0.12, 0.07, 0.06), 1.8)
        stroke([(27 + 9 * k, 0.462 - 0.024 * (1 - k * k) * 0.95) for k in np.linspace(-0.9, 0.9, 7)], (0.45, 0.3, 0.27), 1.0, 0.7)
        # brow: a tapering stroke on the brow shelf
        bw = L["brow_weight"]
        for k in range(14):
            f0, f1 = k / 14, (k + 1) / 14
            a0, a1 = 9 + 36 * f0, 9 + 36 * f1
            h0 = 0.552 + 0.014 * math.sin(f0 * math.pi) - 0.012 * f0
            h1 = 0.552 + 0.014 * math.sin(f1 * math.pi) - 0.012 * f1
            stroke([(a0, h0), (a1, h1)], brow_c, (4.2 - 2.4 * f0) * bw * px_per_h / 200)
        # nose: side shading and a nostril
        self._blob(img, *hp(11, 0.37), 4 * px_per_deg, 0.08 * px_per_h, (0.84, 0.76, 0.73), 0.45, mul=True, soft=4)
        stroke([(5, 0.29), (9, 0.282), (12, 0.29)], (0.3, 0.15, 0.12), 2.0, 0.85)
        # mouth: lips and the line between them
        lips = np.array(L["lips"], np.float32)
        self._blob(img, *hp(0, 0.199), 15 * px_per_deg, 0.016 * px_per_h, lips * 0.85, 0.85)
        self._blob(img, *hp(0, 0.168), 13 * px_per_deg, 0.019 * px_per_h, lips, 0.8)
        stroke([(0, 0.186), (8, 0.185), (15, 0.19)], (0.2, 0.08, 0.07), 1.8)
        # cheek warmth and jaw shadow
        self._blob(img, *hp(42, 0.33), 12 * px_per_deg, 0.05 * px_per_h, (1.0, 0.86, 0.83), 0.4, mul=True, soft=6)
        self._blob(img, *hp(60, 0.12), 22 * px_per_deg, 0.06 * px_per_h, (0.85, 0.77, 0.74), 0.5, mul=True, soft=6)
        # ear: a soft darker rim
        self._blob(img, *hp(98, 0.44), 6 * px_per_deg, 0.06 * px_per_h, (0.82, 0.7, 0.66), 0.45, mul=True, soft=4)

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
