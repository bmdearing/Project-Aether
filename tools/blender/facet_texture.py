"""WC3-style material painters for facet atlases (loaded by facet_kit after facet_paint).

Turn it on per character with Atlas(fig, look=dict(..., painter="wc3")). Atlas.paint then calls
paint_wc3() instead of the legacy chart light + noise pass. Each texel gets the rest-pose position
and smooth normal of the surface it maps to, so light is painted from the real form (top-front),
not guessed per chart. One painter per material family; numbers come from the WC3 study
(documents/WC3_Humanoid_Breakdown.md, measured on 13 classic units):

  family  palettes                           what is painted
  plate   steel iron blackened darksteel ... chrome: bright sky above, black horizon band, warm
                                             ground bounce below, hard white glints, dents
  gold    gilt brass                         the same chrome ramp in gold, purple-brown darks
  mail    mail                               ring rows lit from above, dark gaps
  leather leather* boot_leather hide*        saturated warm darks, creases with a lit ridge,
                                             stitching inside the edge, grain
  cloth   wool* linen rag gambeson ...       broad vertical folds, sharp creases, darker hem
  fur     fur*                               rows of rounded tufts lit on top, strands, dark gaps
  wood    wood                               long grain, dark grain lines, knots, pale end grain
  bone    bone ivory porcelain               growth bands with dark grooves
  skin    skin*                              soft form light, warm highlights, cool/red shadows
  glow    aether_* eye_glow gem_* ...        flat bright, no outline

Every family then gets the WC3 edge: a dark outline at the region border (material change or
UV island edge) and a thin bevel highlight just inside it. Shading shifts hue the way the
painted units do: shadows darker, more saturated and turned away from yellow; highlights warmer
and paler (measured: orc skin dark h93 -> mid h83 -> light h72; human skin h3 -> 21 -> 30).
"""
import math
import numpy as np

PAINTER_DEFAULT = "legacy"  # Atlas look "painter" when a builder does not set one

LIGHT = np.array((0.0, -0.5, 0.86), np.float32)
LIGHT /= np.linalg.norm(LIGHT)
HALF = LIGHT + np.array((0.0, -1.0, 0.0), np.float32)
HALF /= np.linalg.norm(HALF)

# chrome ramps: (stop, rgb). Measured on the footman's plate: L5 0.0, L50 0.31, L95 0.97; the
# darks are cold (violet), the mids warm (ground bounce), the lights near white.
STEEL_RAMP = ((0.0, (0.03, 0.03, 0.07)), (0.18, (0.16, 0.15, 0.2)), (0.38, (0.42, 0.37, 0.32)),
              (0.62, (0.66, 0.67, 0.71)), (0.82, (0.86, 0.87, 0.9)), (1.0, (0.99, 0.98, 0.96)))
GOLD_RAMP = ((0.0, (0.12, 0.06, 0.07)), (0.25, (0.38, 0.22, 0.08)), (0.5, (0.7, 0.5, 0.18)),
             (0.75, (0.92, 0.78, 0.38)), (1.0, (1.0, 0.97, 0.82)))
# per plate palette: (value scale, value offset, tint toward the palette colour)
PLATE = {"steel": (1.0, 0.0, 0.1), "iron": (0.82, 0.02, 0.2), "darksteel": (0.62, 0.0, 0.25),
         "gunmetal": (0.7, 0.0, 0.3), "tarnished": (0.75, 0.02, 0.45), "blackened": (0.42, 0.0, 0.2),
         "crimson_plate": (0.85, 0.0, 0.75)}


def family(pal):
    p = pal.lower()
    if p in PLATE:
        return "plate"
    if p in ("gilt", "brass", "gold"):
        return "gold"
    if p.startswith("mail"):
        return "mail"
    if p.startswith(("aether", "eye_glow", "gem_", "glow_", "veil_glow", "void_white", "ember", "accent", "maw_violet")):
        return "glow"
    if p.startswith("fur"):
        return "fur"
    if p.startswith("hair"):
        return "hair"
    if p.startswith("skin"):
        return "skin"
    if p == "wood":
        return "wood"
    if p in ("bone", "ivory", "porcelain"):
        return "bone"
    if "leather" in p or p.startswith("hide"):
        return "leather"
    return "cloth"


# --- colour helpers ------------------------------------------------------------------

def rgb_to_hsv(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    mx, mn = c.max(-1), c.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rr = m & (mx == r)
    gg = m & (mx == g) & ~rr
    bb = m & ~rr & ~gg
    h[rr] = ((g - b)[rr] / d[rr]) % 6
    h[gg] = (b - r)[gg] / d[gg] + 2
    h[bb] = (r - g)[bb] / d[bb] + 4
    h = h / 6.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return np.stack([h, s, mx], -1)


def hsv_to_rgb(c):
    h, s, v = c[..., 0] % 1.0, np.clip(c[..., 1], 0, 1), np.clip(c[..., 2], 0, 1)
    i = np.floor(h * 6).astype(int) % 6
    f = h * 6 - np.floor(h * 6)
    p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    out = np.choose(i[..., None], [np.stack(x, -1) for x in
                                    ((v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q))])
    return out


def _toward(h, target, k):
    """Turn hue h toward target hue by k (fraction of the shorter arc)."""
    d = ((target - h + 0.5) % 1.0) - 0.5
    return h + d * k


def tone(base, v, sat_dark=1.35, sat_light=0.65, warm=0.12, cool=0.10):
    """Painted shading of one base colour by value v (0 dark .. 1 lit, ~0.6 = the base itself).
    Darks: darker, more saturated, hue turned away from yellow. Lights: paler, hue toward yellow."""
    hsv = np.broadcast_to(rgb_to_hsv(np.asarray(base, np.float32)), v.shape + (3,)).copy()
    v = np.clip(v, 0, 1.3)
    lo = np.clip((0.6 - v) / 0.6, 0, 1)
    hi = np.clip((v - 0.6) / 0.4, 0, 1)
    yellow = 1.0 / 6.0
    h = hsv[..., 0]
    h = _toward(h, yellow, warm * 4 * hi) - np.sign(((yellow - h + 0.5) % 1.0) - 0.5) * cool * lo * 0.25
    s = hsv[..., 1] * (1 + (sat_dark - 1) * lo) * (1 - (1 - sat_light) * hi)
    val = hsv[..., 2] * (v / 0.6) * (1 - 0.15 * lo) + hi * hi * 0.35 * (1 - hsv[..., 2])
    return hsv_to_rgb(np.stack([h, s, val], -1))


def ramp(stops, x):
    xs = np.array([s for s, _ in stops], np.float32)
    cs = np.array([c for _, c in stops], np.float32)
    x = np.clip(x, 0, 1)
    return np.stack([np.interp(x, xs, cs[:, k]) for k in range(3)], -1)


def noise(S, cell, seed, stretch=(1.0, 1.0)):
    return _noise(S, S, cell, seed, stretch)  # noqa: F821 (facet_paint)


# --- texel fields ----------------------------------------------------------------------

class Fields:
    """Per texel: covered, position P, smooth normal N, region id, local (s, t) in its region and
    distance (px) to the region's edge. Region = one chart or gear cell x one material."""

    def __init__(self, atlas, mat_id):
        S = atlas.size
        self.S = S
        self.N = np.zeros((S, S, 3), np.float32)
        self.P = np.zeros((S, S, 3), np.float32)
        self.lit = np.full((S, S), -9.0, np.float32)
        self.cov = mat_id >= 0
        for obj in atlas.parts:
            me = obj.data
            mw = obj.matrix_world
            rot = mw.to_3x3()
            uvl = me.uv_layers.active
            vco = np.array([tuple(mw @ v.co) for v in me.vertices], np.float32)
            vno = np.array([tuple((rot @ v.normal).normalized()) for v in me.vertices], np.float32)
            for p in me.polygons:
                li = list(p.loop_indices)
                vi = [me.loops[j].vertex_index for j in li]
                for k in range(1, len(li) - 1):
                    corners = (0, k, k + 1)
                    tri = [tuple(uvl.data[li[c]].uv) for c in corners]
                    r = _tri_pixels(tri, S, S)  # noqa: F821 (facet_paint)
                    if r is None:
                        continue
                    ys, xs, bary = r
                    ids = [vi[c] for c in corners]
                    n = bary @ vno[ids]
                    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
                    pos = bary @ vco[ids]
                    lit = n @ LIGHT
                    # overlapping texels (mirrored charts, cloth backs): keep the outward, lit side
                    keep = lit > self.lit[ys, xs]
                    ys, xs = ys[keep], xs[keep]
                    self.N[ys, xs] = n[keep]
                    self.P[ys, xs] = pos[keep]
                    self.lit[ys, xs] = lit[keep]
        # regions: chart/cell rect x material
        from_rect = np.full((S, S), -1, np.int32)
        rects = list(CHARTS.items()) + list(atlas.cells.items())  # noqa: F821 (facet_paint)
        self.rects = []
        self.local = np.zeros((S, S, 2), np.float32)
        for k, (_name, (x, y, w, h)) in enumerate(rects):
            y0, y1, x0, x1 = int(y * S), int((y + h) * S), int(x * S), int((x + w) * S)
            from_rect[y0:y1, x0:x1] = k
            self.rects.append((y0, y1, x0, x1))
            yy, xx = np.mgrid[y0:y1, x0:x1]
            self.local[y0:y1, x0:x1, 0] = (xx - x0 + 0.5) / max(1, x1 - x0)
            self.local[y0:y1, x0:x1, 1] = (yy - y0 + 0.5) / max(1, y1 - y0)
        self.region = np.where(self.cov, from_rect * 4096 + mat_id, -1)
        self.dist = self._edge_distance(self.region, from_rect, 8)
        # which side of the region the nearest edge is on (+1 the edge is above), for the bevel
        self.edge_up = self._edge_side()

    @staticmethod
    def _edge_distance(region, rect, n):
        """Distance (px) to the nearest edge: a texel of another material or an empty texel in the
        same chart/cell. The chart's own border is not an edge (mirror seams, wraps)."""
        d = np.full(region.shape, float(n), np.float32)
        inside = region >= 0
        cur = inside.copy()
        for step in range(n):
            nxt = cur.copy()
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                nb = np.roll(np.roll(region, dy, 0), dx, 1)
                nb_cur = np.roll(np.roll(cur, dy, 0), dx, 1)
                other_rect = np.roll(np.roll(rect, dy, 0), dx, 1) != rect
                nxt &= ((nb == region) & nb_cur) | other_rect
            ring = cur & ~nxt
            d[ring] = step + 0.5
            cur = nxt
        d[~inside] = 0
        return d

    def _edge_side(self):
        d = self.dist
        up = np.roll(d, -1, 0) - np.roll(d, 1, 0)  # rows grow upward in Blender images
        return np.sign(up)


# --- painters: (base rgb, F, mask) -> rgb for the masked texels -----------------------

def _front(n):
    """WC3 paints a unit's back lit like its front: fold back-facing normals to the front."""
    n = n.copy()
    n[:, 1] = -np.abs(n[:, 1])
    return n


def _light(F, m, wrap=0.35):
    n = _front(F.N[m])
    lam = np.clip((n @ LIGHT + wrap) / (1 + wrap), 0, 1)
    spec = np.clip(n @ HALF, 0, 1)
    return n, lam, spec


def paint_plate(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m)
    ys, xs = np.nonzero(m)
    dent = NZ["broad"][ys, xs] - 0.5
    # environment reflection: facing up-front = sky (bright), turning away = the black horizon
    # band at the silhouette, facing down = warm ground bounce
    r = n @ LIGHT + 0.3 * dent
    v = np.interp(r, [-1.0, -0.45, -0.12, 0.0, 0.12, 0.38, 0.7, 1.0],
                     [0.34, 0.42, 0.26, 0.05, 0.3, 0.68, 0.86, 0.95])
    v = v + 0.55 * spec ** 24 + 0.06 * (NZ["grain"][ys, xs] - 0.5)
    scale, off, tint = PLATE.get(pal, (1.0, 0.0, 0.1))
    col = ramp(STEEL_RAMP, v * scale + off)
    bl = np.asarray(base, np.float32)
    col = col * (1 - tint) + col * (bl / max(bl.mean(), 1e-3)) * tint
    # scratches: thin bright marks
    sc = NZ["scratch"][ys, xs]
    col = np.where((sc > 0.975)[:, None], np.minimum(col * 1.3 + 0.06, 1), col)
    return col


def paint_gold(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m)
    ys, xs = np.nonzero(m)
    r = n @ LIGHT + 0.25 * (NZ["broad"][ys, xs] - 0.5)
    v = np.interp(r, [-1, -0.3, 0.0, 0.15, 0.5, 1.0], [0.35, 0.4, 0.12, 0.45, 0.8, 0.92]) + 0.4 * spec ** 20
    col = ramp(GOLD_RAMP, v)
    if pal == "brass":
        col = col * np.array((0.95, 0.9, 0.78), np.float32)
    return col


def paint_mail(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m)
    ys, xs = np.nonzero(m)
    p = 3.2  # ring pitch, px
    row = np.floor(ys / p)
    cx = (xs + 0.5 * (row % 2) * p) % p - p / 2
    cy = ys % p - p / 2
    rr = np.hypot(cx, cy * 1.25)
    ring = np.clip(1 - np.abs(rr - 1.1) / 0.7, 0, 1)
    top = np.clip(0.5 + cy / p, 0, 1)  # upper half of each ring catches the light
    v = 0.12 + ring * (0.35 + 0.55 * top) * (0.45 + 0.55 * lam) + 0.25 * spec ** 12 * ring
    return ramp(STEEL_RAMP, v * PLATE.get("iron")[0])


def paint_leather(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m)
    ys, xs = np.nonzero(m)
    v = 0.22 + 0.62 * lam + 0.08 * (NZ["broad"][ys, xs] - 0.5)
    # creases: thin dark valleys with a lit ridge just above (measured L5 0.05 .. L95 0.76)
    c = NZ["crease"]
    val = np.abs(c[ys, xs] - 0.5)
    above = np.abs(c[np.minimum(ys + 1, F.S - 1), xs] - 0.5)
    v = np.where(val < 0.022, v * 0.5, v)
    v = np.where((above < 0.022) & (val >= 0.022), v * 1.22 + 0.04, v)
    v = v + 0.07 * (NZ["grain"][ys, xs] - 0.5)
    # stitching: dashes 3-4 px inside the edge, dark with a lit pixel
    d = F.dist[ys, xs]
    dash = ((xs + ys) % 5) < 2.4
    v = np.where((d > 2.6) & (d < 3.6) & dash, v * 0.35, v)
    v = np.where((d >= 3.6) & (d < 4.4) & dash, v * 1.2, v)
    return tone(base, v, sat_dark=1.6, sat_light=0.6, warm=0.1, cool=0.05)


def paint_cloth(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m, wrap=0.5)
    ys, xs = np.nonzero(m)
    s = F.local[ys, xs, 0]
    warp = NZ["fold"][ys, xs]
    # fold spacing varies: phase runs faster or slower across the piece
    ph = 2 * math.pi * (s * 3.2 + 1.4 * warp + 0.5 * NZ["broad"][ys, xs])
    fold = 0.5 + 0.5 * np.sin(ph)
    v = (0.32 + 0.55 * lam) * (0.78 + 0.34 * fold)
    crease = np.exp(-((np.sin(ph) + 1.0) / 0.07) ** 2)  # sharp dark line in each valley
    v = v * (1 - 0.3 * crease)
    v = v + 0.05 * (NZ["grain"][ys, xs] - 0.5)
    if pal == "gambeson":  # quilted: stitched channels, each puffed and lit on its left side
        q = (xs / 8.0 + 0.15 * NZ["broad"][ys, xs]) % 1.0
        v = (0.32 + 0.55 * lam) * (0.7 + 0.45 * np.sin(math.pi * q))
        v = np.where(q < 0.1, v * 0.5, v)
    return tone(base, v, sat_dark=1.3, sat_light=0.75, warm=0.06)


def paint_fur(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m, wrap=0.6)
    ys, xs = np.nonzero(m)
    # overlapping locks hanging down: each a pointed flame shape, its top lit, its tip dark;
    # positions and sizes jitter so the rows don't read as bricks
    jx = (NZ["broad"][ys, xs] - 0.5) * 9.0
    jy = (NZ["knot"][ys, xs] - 0.5) * 5.0
    pw = 6.0 + 3.0 * NZ["fold"][ys, xs]
    ph = 7.5
    yy = ys + jy
    row = np.floor(yy / ph)
    u = (((xs + jx + 0.5 * (row % 2) * pw) % pw) / pw) * 2 - 1     # -1..1 across the lock
    w = (yy % ph) / ph                                              # 0 tip .. 1 root
    half = 0.15 + 0.85 * np.sqrt(np.clip(w, 0, 1))                  # pointed at the tip
    inside = np.abs(u) < half
    shape = np.clip(1 - np.abs(u) / np.maximum(half, 1e-3), 0, 1) ** 0.5
    strand = NZ["strand"][ys, xs]
    v = (0.15 + 0.9 * shape * (0.25 + 0.75 * w) * (0.65 + 0.5 * strand)) * (0.45 + 0.6 * lam)
    v = np.where(inside, v, 0.06 + 0.1 * strand)  # dark gaps between locks (measured L5 0.0)
    return tone(base, v, sat_dark=1.4, sat_light=0.55, warm=0.12)


def paint_wood(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m)
    ys, xs = np.nonzero(m)
    s = F.local[ys, xs, 0]
    g = NZ["grain_long"][ys, xs]
    lines = np.abs(((s * 9 + 1.3 * g) % 1.0) - 0.5) < 0.07
    v = (0.42 + 0.45 * lam) * (0.85 + 0.3 * g)
    v = np.where(lines, v * 0.55, v)
    knot = NZ["knot"][ys, xs] > 0.9
    v = np.where(knot, v * 0.5, v)
    d = F.dist[ys, xs]
    t = F.local[ys, xs, 1]
    end = (d < 3.5) & ((t < 0.08) | (t > 0.92))
    col = tone(base, v, sat_dark=1.3, sat_light=0.6)
    return np.where(end[:, None], np.array((0.92, 0.88, 0.66), np.float32) * (0.6 + 0.4 * lam[:, None]), col)


def paint_bone(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m)
    ys, xs = np.nonzero(m)
    t = F.local[ys, xs, 1]
    band = np.abs(((t * 7 + 0.3 * NZ["broad"][ys, xs]) % 1.0) - 0.5)
    v = (0.35 + 0.6 * lam) * (0.8 + 0.25 * band * 2) + 0.25 * spec ** 16
    v = np.where(band < 0.06, v * 0.45, v)
    return tone(base, v, sat_dark=1.3, sat_light=0.5)


def paint_skin(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m, wrap=0.45)
    ys, xs = np.nonzero(m)
    v = 0.18 + 0.78 * lam + 0.08 * (NZ["broad"][ys, xs] - 0.5) + 0.12 * spec ** 10
    return tone(base, v, sat_dark=1.25, sat_light=0.7, warm=0.15, cool=0.18)


def paint_glow(base, F, m, pal, NZ):
    n, lam, spec = _light(F, m, wrap=1.0)
    b = np.asarray(base, np.float32)
    return np.minimum(b[None, :] * (0.85 + 0.3 * lam[:, None]) + 0.1, 1.0)


PAINTERS = {"plate": paint_plate, "gold": paint_gold, "mail": paint_mail, "leather": paint_leather,
            "cloth": paint_cloth, "fur": paint_fur, "wood": paint_wood, "bone": paint_bone,
            "skin": paint_skin, "glow": paint_glow}
# outline strength per family (glow has none; skin and cloth softer)
OUTLINE = {"plate": 0.15, "gold": 0.2, "mail": 0.2, "leather": 0.25, "cloth": 0.35, "fur": 0.3, "wood": 0.25,
           "bone": 0.3, "skin": 0.55, "glow": 1.0, "hair": 0.4}
BEVEL = {"plate": 1.5, "gold": 1.45, "mail": 1.2, "leather": 1.25, "cloth": 1.1, "fur": 1.0, "wood": 1.2,
         "bone": 1.3, "skin": 1.0, "glow": 1.0, "hair": 1.0}


def paint_wc3(atlas, img, mat_id):
    """Paint every texel by its material family from the real surface (see module doc)."""
    S = atlas.size
    F = Fields(atlas, mat_id)
    NZ = {"broad": noise(S, 36, 11), "grain": noise(S, 2.5, 5), "scratch": noise(S, 1.4, 23, (0.25, 5.0)),
          "crease": noise(S, 7, 31, (4.0, 0.7)), "fold": noise(S, 22, 3, (1.0, 3.0)),
          "strand": noise(S, 1.6, 41, (0.5, 3.0)), "grain_long": noise(S, 6, 47, (0.6, 5.0)),
          "knot": noise(S, 5, 53)}
    fams = {}
    for i, pal in enumerate(atlas.mat_names):
        m = mat_id == i
        if not m.any():
            continue
        fam = family(pal)
        fams[i] = fam
        if fam == "hair":
            continue  # hair cells: atlas._paint_gear_light paints the strands on the flat colour
        base = _srgb(pal) if pal in MATERIALS else np.array((0.5, 0.5, 0.5), np.float32)  # noqa: F821
        img[m] = np.clip(PAINTERS[fam](base, F, m, pal, NZ), 0, 1)
    # hair strands: facet_hair's pass in _paint_gear_light, given only the hair texels
    if getattr(atlas, "hair_cells", None):
        hair_only = np.where(np.isin(mat_id, [i for i, f in fams.items() if f == "hair"]), mat_id, -1)
        atlas._paint_gear_light(img, hair_only)
    # WC3 edges: dark outline at the region border, bevel light just inside the upper edges
    fam_of = np.full(mat_id.shape, "", object)
    for i, f in fams.items():
        fam_of[mat_id == i] = f
    out_k = np.vectorize(lambda f: OUTLINE.get(f, 0.3))(fam_of)
    bev_k = np.vectorize(lambda f: BEVEL.get(f, 1.2))(fam_of)
    edge = F.cov & (F.dist <= 1.0)
    img[edge] *= out_k[edge][:, None]
    bev = F.cov & (F.dist > 1.0) & (F.dist <= 2.0) & (F.edge_up <= 0)
    img[bev] = np.minimum(img[bev] * bev_k[bev][:, None] + 0.04 * (bev_k[bev][:, None] - 1), 1.0)
    atlas.fields = F
