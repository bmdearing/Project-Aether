"""World map generator: plates -> uplift -> river erosion -> climate biomes -> landmarks -> labels.

Run through worldmap.py (it reads settings.toml). Direct use: python gen.py <settings.json> <outdir>
Writes world_clean.png, world_labeled.svg, labels.json, report.json and thumb.npy into outdir.
"""
import sys, os, zlib, struct, heapq, base64, json, html
import numpy as np

S = json.load(open(sys.argv[1], encoding="utf-8"))
OUTDIR = sys.argv[2]
SEED = int(S["seed"])
SCALE = float(S["size"])
W, H = int(2000 * SCALE), int(1000 * SCALE)
ASPECT = W / H
LAND_TARGET = float(S["land"])
MOUNT = float(S["mountains"])
UPL = float(S["uplands"])
LMN = {k: v for k, v in S["landmarks"].items() if v}
REPORT = {"seed": SEED, "errors": [], "warnings": []}


def check_finite(a, stage):
    if not np.isfinite(a).all():
        REPORT["errors"].append(f"non-finite values after {stage}")
        json.dump(REPORT, open(os.path.join(OUTDIR, "report.json"), "w"), indent=1)
        sys.exit(f"error: non-finite values after {stage}")


os.makedirs(OUTDIR, exist_ok=True)
rng = np.random.default_rng(SEED)
TABLES = [rng.random((256, 256)) for _ in range(24)]

yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
U = (xx + 0.5) / W
V = (yy + 0.5) / H
NX, NY = U * ASPECT, V          # isotropic: x 0..2, y 0..1


def px(r):
    return max(1, int(round(r * SCALE)))


def vnoise(x, y, t):
    xi = np.floor(x).astype(np.int64); yi = np.floor(y).astype(np.int64)
    fx = x - xi; fy = y - yi
    fx = fx * fx * fx * (fx * (fx * 6 - 15) + 10)
    fy = fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    x0 = xi & 255; y0 = yi & 255; x1 = (xi + 1) & 255; y1 = (yi + 1) & 255
    a = t[y0, x0]; b = t[y0, x1]; c = t[y1, x0]; d = t[y1, x1]
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


SEAM_BAND = 0.08   # share of the width, at the east edge, where noise fades into the west edge's


def fbm(x, y, ti, octaves=6, gain=0.5, lac=2.03, ridged=False):
    # wrap_noise: over the last SEAM_BAND of the width the noise fades into the
    # same noise one world-width to the west, so the east edge carries on into
    # the west edge; only on map grids running west to east (not angle or
    # along-a-line grids). It reshapes the whole world: stitch_wrap.py keeps an
    # unwrapped run's landmarks and takes only the edges from a wrapped one.
    out = _fbm(x, y, ti, octaves, gain, lac, ridged)
    x = np.asarray(x, dtype=np.float64)
    if not S.get("wrap_noise") or x.ndim != 2 or x.shape[1] < 16:
        return out
    span = x[:, -1] - x[:, 0]
    if span.min() <= 0 or span.std() > 0.05 * abs(span.mean()):
        return out
    y = np.broadcast_to(np.asarray(y, dtype=np.float64), x.shape)
    w = x.shape[1]
    period = float(np.median(span)) * w / (w - 1)
    c0 = int(w * (1 - SEAM_BAND))
    t = smoothstep(c0, w - 1, np.arange(c0, w, dtype=np.float64))[None, :]
    other = _fbm(x[:, c0:] - period, y[:, c0:], ti, octaves, gain, lac, ridged)
    mixed = out[:, c0:] * (1 - t) + other * t
    out = np.array(out, dtype=np.float64)
    out[:, c0:] = 0.5 + (mixed - 0.5) / np.sqrt((1 - t) ** 2 + t ** 2)   # keep the contrast
    return out


def _fbm(x, y, ti, octaves=6, gain=0.5, lac=2.03, ridged=False):
    amp, freq, total, norm = 1.0, 1.0, 0.0, 0.0
    for o in range(octaves):
        n = vnoise(x * freq + o * 17.3, y * freq - o * 9.1, TABLES[(ti + o) % 24])
        if ridged:
            n = 1.0 - np.abs(2 * n - 1); n = n * n
        total += n * amp; norm += amp
        amp *= gain; freq *= lac
    return total / norm


def z(a):
    return (a - a.mean()) / (a.std() + 1e-9)


def blur(a, r, passes=3):
    a = a.astype(np.float64)
    if r < 1:
        return a
    for _ in range(passes):
        for axis in (0, 1):
            pad = [(0, 0), (0, 0)]; pad[axis] = (r + 1, r)
            p = np.pad(a, pad, mode="wrap" if axis == 1 and S.get("wrap_noise") else "edge")
            c = np.cumsum(p, axis=axis)
            a = (c[2 * r + 1:, :] - c[:-2 * r - 1, :]) if axis == 0 else (c[:, 2 * r + 1:] - c[:, :-2 * r - 1])
            a = a / (2 * r + 1)
    return a


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


# ---------- coordinates (light warp only) -------------------------------
w1x = fbm(NX * 1.5 + 1.3, NY * 1.5 + 7.1, 0, 5) - 0.5
w1y = fbm(NX * 1.5 - 4.4, NY * 1.5 + 2.2, 5, 5) - 0.5
PX = NX + 0.12 * w1x
PY = NY + 0.12 * w1y
QX = NX + 0.05 * w1x
QY = NY + 0.05 * w1y
mid = fbm(QX * 11.0, QY * 11.0, 8, 7, gain=0.55)
fine = fbm(QX * 40.0, QY * 40.0, 16, 5, gain=0.55)

# ---------- evolution grid: uplift field --------------------------------
GW, GH = 600, 300
gyy, gxx = np.mgrid[0:GH, 0:GW].astype(np.float64)
GX = (gxx + 0.5) / GW * ASPECT
GY = (gyy + 0.5) / GH
g1x = fbm(GX * 1.5 + 1.3, GY * 1.5 + 7.1, 0, 5) - 0.5
g1y = fbm(GX * 1.5 - 4.4, GY * 1.5 + 2.2, 5, 5) - 0.5
GPX = GX + 0.12 * g1x
GPY = GY + 0.12 * g1y
g2x = fbm(GX * 5.0 + 3.3, GY * 5.0, 9, 4) - 0.5
g2y = fbm(GX * 5.0 - 8.1, GY * 5.0, 12, 4) - 0.5
BPX = GX + 0.26 * g1x + 0.07 * g2x
BPY = GY + 0.26 * g1y + 0.07 * g2y

NP = int(S["plates"])
sx = rng.uniform(0, ASPECT, NP)
sy = rng.uniform(0.05, 0.95, NP)
ang = rng.uniform(0, 2 * np.pi, NP)
spd = rng.uniform(0.3, 1.0, NP)
vx, vy = np.cos(ang) * spd, np.sin(ang) * spd
d1 = np.full((GH, GW), 9.0); d2 = np.full((GH, GW), 9.0)
p1 = np.zeros((GH, GW), np.int64); p2 = np.zeros((GH, GW), np.int64)
for i in range(NP):
    dx = np.abs(BPX - sx[i]); dx = np.minimum(dx, ASPECT - dx)
    d = np.hypot(dx, BPY - sy[i])
    closer = d < d1
    second = (~closer) & (d < d2)
    d2 = np.where(closer, d1, np.where(second, d, d2)); p2 = np.where(closer, p1, np.where(second, i, p2))
    d1 = np.where(closer, d, d1); p1 = np.where(closer, i, p1)
area = np.bincount(p1.ravel(), minlength=NP) / p1.size
# five continents: cores spread far apart, each grown plate by plate to an Earth-like share of the map
CONT_SIZES = [float(c) for c in S["continents"]]
adj = [set() for _ in range(NP)]
near_b = (d2 - d1) < 0.02
for a_, b_ in set(zip(p1[near_b].tolist(), p2[near_b].tolist())):
    if a_ != b_:
        adj[a_].add(b_); adj[b_].add(a_)
def wdist(i, j):
    dx = abs(sx[i] - sx[j]); dx = min(dx, ASPECT - dx)
    return np.hypot(dx, sy[i] - sy[j])
ok_plate = [(0.16 < sy[i] < 0.84) and (0.16 < sx[i] < ASPECT - 0.16) for i in range(NP)]
cand = [i for i in range(NP) if 0.25 < sy[i] < 0.75 and 0.25 < sx[i] < ASPECT - 0.25]
cores = [int(rng.choice(cand))]
while len(cores) < len(CONT_SIZES):
    cores.append(max((c for c in cand if c not in cores), key=lambda c: min(wdist(c, k) for k in cores)))
owner = -np.ones(NP, int)
for ci, core in enumerate(cores):
    owner[core] = ci
grown = [area[c] for c in cores]
for _ in range(NP):
    progressed = False
    for ci, core in enumerate(cores):
        if grown[ci] >= CONT_SIZES[ci]:
            continue
        mine = [p for p in range(NP) if owner[p] == ci]
        opts = set()
        for p in mine:
            opts |= adj[p]
        # keep an ocean between continents: never take a plate touching another continent
        opts = [o for o in opts if ok_plate[o] and owner[o] < 0 and all(owner[n] in (-1, ci) for n in adj[o])]
        if not opts:
            continue
        pick = min(opts, key=lambda o: wdist(o, core) + (0.15 if not (0.12 < sy[o] < 0.88) else 0))
        owner[pick] = ci; grown[ci] += area[pick]; progressed = True
    if not progressed:
        break
is_cont = owner >= 0
c1 = is_cont[p1]; c2 = is_cont[p2]
nxv = sx[p2] - sx[p1]
nxv = np.where(nxv > ASPECT / 2, nxv - ASPECT, np.where(nxv < -ASPECT / 2, nxv + ASPECT, nxv))
nyv = sy[p2] - sy[p1]
nl = np.hypot(nxv, nyv) + 1e-9
conv = ((vx[p1] - vx[p2]) * nxv + (vy[p1] - vy[p2]) * nyv) / nl
bd = d2 - d1
convp = np.clip(conv, 0, None); divp = np.clip(-conv, 0, None)


def gblur(a, r, passes=3):
    # horizontal wrap, vertical clamp
    a = a.astype(np.float64)
    for _ in range(passes):
        p = np.concatenate([a[:, -r - 1:], a, a[:, :r]], 1)
        c = np.cumsum(p, 1)
        a = (c[:, 2 * r + 1:] - c[:, :-2 * r - 1]) / (2 * r + 1)
        p = np.pad(a, ((r + 1, r), (0, 0)), mode="edge")
        c = np.cumsum(p, 0)
        a = (c[2 * r + 1:, :] - c[:-2 * r - 1, :]) / (2 * r + 1)
    return a


cont = gblur(c1.astype(float), 7)
# resample the continent mask through its own warp so coasts stop tracing plate polygons
cwx = (fbm(GX * 3.0, GY * 3.0, 31, 4) - 0.5) * 0.16 + (fbm(GX * 9.0, GY * 9.0, 32, 3) - 0.5) * 0.05
cwy = (fbm(GX * 3.0 + 5.1, GY * 3.0, 33, 4) - 0.5) * 0.16 + (fbm(GX * 9.0 + 2.7, GY * 9.0, 34, 3) - 0.5) * 0.05
fx = ((GX + cwx) / ASPECT * GW - 0.5) % GW; fy = np.clip((GY + cwy) * GH - 0.5, 0, GH - 1.001)
x0 = np.floor(fx).astype(int); y0 = np.floor(fy).astype(int); tx = fx - x0; ty = fy - y0
x1 = (x0 + 1) % GW; y1 = y0 + 1
cont = (cont[y0, x0] * (1 - tx) + cont[y0, x1] * tx) * (1 - ty) + (cont[y1, x0] * (1 - tx) + cont[y1, x1] * tx) * ty
lowf = fbm(GPX * 2.6, GPY * 2.6, 2, 6, gain=0.6)
up = cont * 1.0 + z(lowf) * 0.30 - 0.47
# coast band: peninsulas along ridged noise, gulfs and inland seas from mid noise
cband = np.exp(-((cont - 0.5) / 0.28) ** 2)
pen = 1 - np.abs(2 * fbm(GX * 5.0, GY * 5.0, 35, 4) - 1)
gulf = z(fbm(GX * 7.0, GY * 7.0, 36, 4))
up += cband * (smoothstep(0.72, 0.92, pen) * 0.32 + gulf * 0.10 - 0.04)
up -= 0.22 * smoothstep(0.80, 0.95, fbm(GX * 4.0, GY * 4.0, 37, 3)) * smoothstep(0.75, 0.95, cont)   # rare inland seas
belt = np.zeros((GH, GW))
belt += (c1 & c2) * convp * np.exp(-(bd / 0.07) ** 2) * 1.6            # collision ranges
belt += (c1 & ~c2) * convp * np.exp(-((bd - 0.035) / 0.042) ** 2) * 1.4  # cordillera on the continental edge
rift = (c1 & c2) * divp * np.exp(-(bd / 0.03) ** 2) * 0.45
belt = gblur(belt, 3, 2) * (0.35 + 1.1 * fbm(GPX * 5.0, GPY * 5.0, 15, 4)) * smoothstep(0.04, 0.14, GY) * smoothstep(0.96, 0.86, GY); rift = gblur(rift, 2, 2)
belt = belt * MOUNT
up = up + belt * 0.35 - rift
gspot = smoothstep(0.50, 0.66, fbm(GPX * 20.0, GPY * 20.0, 20, 4))
arc = (~c1 & ~c2) * (p1 > p2) * convp * np.exp(-((bd - 0.035) / 0.016) ** 2) * gspot
up = np.where(arc > 0.05, np.maximum(up, arc * 0.9 - 0.05), up)
# polar continent: lobes, embayments and a long peninsula, not an even band
pole_n = z(fbm(GX * 1.3, GY * 1.3, 7, 5, gain=0.6)) * 0.035 + z(fbm(GX * 5.0, GY * 5.0, 38, 4)) * 0.012
penc = rng.uniform(0.2, ASPECT - 0.2)
pdx = np.abs(GX - penc); pdx = np.minimum(pdx, ASPECT - pdx)
pole_n += 0.045 * np.exp(-(pdx / 0.03) ** 2)
trough = np.exp(-((GY - 0.80 + pole_n) / 0.045) ** 2)
up -= 1.2 * trough   # circumpolar ocean
up = np.where(trough > 0.55, np.minimum(up, -0.08), up)   # never bridged to the polar continent
up += (0.9 * smoothstep(0.87, 0.95, GY + pole_n) if S["polar_continent"] else -1.0 * smoothstep(0.84, 0.92, GY)) - 0.35 * smoothstep(0.12, 0.03, GY)

# hotspot chains
hot_rng = np.random.default_rng(SEED + 3)
ocean_cells = np.flatnonzero(((up < -0.15) & (GY > 0.15) & (GY < 0.85)).ravel())
hotspots = []
isl_list = []
for k in range(int(S["island_chains"])):
    if len(ocean_cells) == 0:
        break
    j = ocean_cells[hot_rng.integers(len(ocean_cells))]
    pl = p1.flat[j]
    dirx, diry = -vx[pl], -vy[pl]
    dn = np.hypot(dirx, diry) + 1e-9
    hu, hv = GX.flat[j], GY.flat[j]
    hotspots.append((hu, hv))
    n_isl = hot_rng.integers(5, 10)
    t = 0.0
    for m in range(n_isl):
        t += hot_rng.uniform(0.025, 0.07) if m else 0.0
        if m and hot_rng.random() < 0.3:
            continue
        cu = (hu + dirx / dn * t + hot_rng.uniform(-0.012, 0.012)) % ASPECT
        cv = hv + diry / dn * t + hot_rng.uniform(-0.012, 0.012)
        r = (0.016 * (1.0 - m / (n_isl + 3)) + 0.005) * hot_rng.uniform(0.6, 1.4)
        ddx = np.abs(GX - cu); ddx = np.minimum(ddx, ASPECT - ddx)
        dd = np.hypot(ddx, GY - cv)
        isl_list.append((cu, cv, r, 1.0 - m * 0.08))

# shift the base level so enough land stands above the sea to hit the land target after drowning
lo_, hi_ = -0.25, 0.25
for _ in range(30):
    mid_ = (lo_ + hi_) / 2
    if ((up + mid_) > 0).mean() < LAND_TARGET * 1.06:
        lo_ = mid_
    else:
        hi_ = mid_
up = up + (lo_ + hi_) / 2
ocean = up <= 0
old = smoothstep(0.58 - 0.08 * UPL, 0.82 - 0.08 * UPL, fbm(GPX * 3.5, GPY * 3.5, 23, 4))           # old worn uplands
polar_g = smoothstep(0.86, 0.92, GY)
rate = (0.16 + 0.6 * UPL * old + belt * 1.7 + np.clip(up - 0.6, 0, None) * 0.3) * (0.75 + 0.5 * fbm(GPX * 6.0, GPY * 6.0, 6, 4))
rate *= 1 - 0.7 * polar_g
rate *= 0.7 + 0.6 * fbm(GX * 30.0, GY * 30.0, 22, 3)      # fine variation so drainage wanders
rate[ocean] = 0

# ---------- landscape evolution (uplift + stream-power erosion) ---------
NG = GW * GH
rr_, cc_ = np.divmod(np.arange(NG), GW)
DIRS = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
NB = []
for dr, dc in DIRS:
    r2 = rr_ + dr; c2_ = (cc_ + dc) % GW
    valid = (r2 >= 0) & (r2 < GH)
    NB.append((np.where(valid, r2 * GW + c2_, 0), float(np.hypot(dr, dc)), valid))
NB_L = [[(j, d) for (j, d) in []] for _ in range(0)]
nb_lists = [[] for _ in range(NG)]
for idx, d, valid in NB:
    for i in np.flatnonzero(valid).tolist():
        nb_lists[i].append(int(idx[i]))
ocean_f = ocean.ravel()
seedmask = ocean_f | (rr_ == 0) | (rr_ == GH - 1)
seeds_i = np.flatnonzero(seedmask)


def flood(hf):
    filled = hf.copy()
    seen = seedmask.copy().tolist()
    fl = hf.tolist()
    heap = [(fl[i], i) for i in seeds_i.tolist()]
    heapq.heapify(heap)
    order = []
    while heap:
        zz, i = heapq.heappop(heap)
        order.append(i)
        for j in nb_lists[i]:
            if not seen[j]:
                seen[j] = True
                fz = fl[j]
                if fz < zz + 1e-6:
                    fz = zz + 1e-6
                fl[j] = fz
                heapq.heappush(heap, (fz, j))
    return np.array(fl), np.array(order)


grng = np.random.default_rng(SEED + 11)
hg = np.where(ocean_f, 0.0, grng.random(NG) * 0.02 + rate.ravel() * 0.05)
U0, KE, MEXP, KD = 0.006, 0.035, 0.5, 0.06
ITER = 150
rate_f = rate.ravel()
for it in range(ITER):
    hg = hg + rate_f * U0
    if it % 3 == 0:
        filled, order = flood(hg)
        best = np.arange(NG); bestS = np.zeros(NG); bestD = np.ones(NG)
        for idx, d, valid in NB:
            s = np.where(valid, (filled - filled[idx]) / d, -1.0)
            upd = s > bestS
            best = np.where(upd, idx, best); bestS = np.where(upd, s, bestS); bestD = np.where(upd, d, bestD)
        best[seedmask] = np.flatnonzero(seedmask)
        rec_l = best.tolist()
        A = [1.0] * NG
        for i in order[::-1].tolist():
            r = rec_l[i]
            if r != i:
                A[r] += A[i]
        Aarr = np.array(A)
        KA = (KE * Aarr ** MEXP / bestD).tolist()
        order_l = order.tolist()
    hl = hg.tolist()
    for i in order_l:
        r = rec_l[i]
        if r != i and hl[i] > hl[r]:
            f = KA[i]
            hl[i] = (hl[i] + f * hl[r]) / (1 + f)
    hg = np.array(hl)
    h2 = hg.reshape(GH, GW)
    lap = np.roll(h2, 1, 1) + np.roll(h2, -1, 1) + np.vstack([h2[:1], h2[:-1]]) + np.vstack([h2[1:], h2[-1:]]) - 4 * h2
    hg = (h2 + KD * lap).ravel()
    hg[ocean_f] = 0.0
    hg = np.maximum(hg, 0)
hgrid = hg.reshape(GH, GW)
garea = Aarr.reshape(GH, GW)

# ocean floor: shelves near land, deep basins away from it, ridges at spreading plates
landg = (~ocean).astype(float)
near = np.maximum(gblur(landg, 3) * 1.4, gblur(landg, 12) * 1.6)
oridge = (~c1 & ~c2) * divp * np.exp(-(bd / 0.05) ** 2)
odepth = np.clip(1.0 - near + z(lowf) * 0.12 - oridge * 0.4, 0.04, 1.0)
egrid = np.where(ocean, -odepth * 0.6, hgrid)


# ---------- upsample to the picture -------------------------------------
def bilinear(g, x, y):
    gh, gw = g.shape
    x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int)
    fx = x - x0; fy = y - y0
    x1 = (x0 + 1) % gw; x0 = x0 % gw
    y0c = np.clip(y0, 0, gh - 1); y1c = np.clip(y0 + 1, 0, gh - 1)
    a = g[y0c, x0]; b = g[y0c, x1]; c = g[y1c, x0]; d = g[y1c, x1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy

gxs = U * GW - 0.5; gys = V * GH - 0.5
# sample with a small fractal jitter so the coastline gets detail below grid size
jx = z(fbm(QX * 45, QY * 45, 12, 6, gain=0.6)) * 0.9
jy = z(fbm(QX * 45 + 7, QY * 45, 13, 6, gain=0.6)) * 0.9
efull = bilinear(egrid, gxs + jx, gys + jy)
relief = bilinear(gblur(np.abs(hgrid - gblur(hgrid, 2, 2)), 2, 1), gxs, gys)
hmax = np.percentile(hgrid[~ocean], 99)
crinkle = z(fbm(QX * 90, QY * 90, 18, 5, gain=0.62))
near_sl = np.exp(-(efull / (0.08 * hmax)) ** 2)
efull += (z(fine) * 0.5 + z(mid) * 0.3 + crinkle * 0.35) * (0.018 * hmax * near_sl)
efull += z(fine) * relief * 0.12 + z(mid) * 0.003 * hmax
# glacial fjords cut into high-latitude coasts
latf = np.abs(V - 0.5) * 2
near_sl2 = np.exp(-(efull / (0.18 * hmax)) ** 2) * (efull > -0.05 * hmax)
chan = fbm(QX * 32, QY * 32, 21, 4, ridged=True)
efull -= smoothstep(0.52, 0.75, latf) * near_sl2 * smoothstep(0.55, 0.9, chan) * 0.10 * hmax

# young volcanic islands go on after erosion
for cu, cv, r, hgt in isl_list:
    ddx = np.abs(QX - cu); ddx = np.minimum(ddx, ASPECT - ddx)
    dd = np.hypot(ddx, QY - cv) * np.clip(1 + 0.30 * z(mid) + 0.15 * z(fine), 0.4, None)
    efull = np.maximum(efull, (np.exp(-(dd / (r * 0.9)) ** 1.6) * 1.15 - 0.35) * hgt * hmax * 0.42 * (0.8 + 0.4 * fine))
# ---------- story landmarks -------------------------------------------
lm_rng = np.random.default_rng(SEED + 21)
LM = []          # (kind, name, u, v, label offset in map units)
keep_wet = np.zeros((H, W), bool)
lmn1 = z(fbm(NX * 14, NY * 14, 61, 4))
lmn2 = z(fbm(NX * 40, NY * 40, 62, 3))
def angnoise(th, seed_, f=2.0):
    return z(fbm(np.cos(th) * f + 5.0, np.sin(th) * f + 5.0, seed_, 3))
spire_f = np.zeros((H, W))
lm_used = []
deep_in = gblur(landg, 10)
coast_g = gblur(landg, 12)
midlat = (GY > 0.18) & (GY < 0.76)
land_hi = np.percentile(hgrid[~ocean], 60)
def lm_pick(mask, minsep=0.30):
    idx = np.flatnonzero(mask.ravel())
    for j in lm_rng.permutation(idx)[:6000]:
        u_, v_ = GX.flat[j], GY.flat[j]
        if all(min(abs(u_ - a), ASPECT - abs(u_ - a)) ** 2 + (v_ - b) ** 2 > minsep ** 2 for a, b in lm_used):
            lm_used.append((u_, v_)); return u_, v_
    return None
def wd(cu, cv):
    ddx = np.abs(NX - cu); ddx = np.minimum(ddx, ASPECT - ddx)
    return ddx, NY - cv, np.hypot(ddx, NY - cv)

# land components on the coarse grid (for straits between different landmasses)
comp = -np.ones((GH, GW), int); ncomp = 0
lg = landg > 0.5
for j0 in np.flatnonzero(lg.ravel()):
    if comp.flat[j0] >= 0:
        continue
    stack = [j0]; comp.flat[j0] = ncomp
    while stack:
        j = stack.pop(); r_, c_ = divmod(j, GW)
        for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            r2, c2_ = r_ + dr, (c_ + dc) % GW
            if 0 <= r2 < GH and lg[r2, c2_] and comp[r2, c2_] < 0:
                comp[r2, c2_] = ncomp; stack.append(r2 * GW + c2_)
    ncomp += 1
csize = np.bincount(comp[comp >= 0], minlength=ncomp)
big = csize > 0.01 * GW * GH
def straits(kmin, kmax, first=True, keep=big):
    out = []
    for k in range(kmin, kmax, 2):
        for ax in (0, 1):
            a_ = np.roll(comp, k, ax) if ax == 1 else np.pad(comp, ((k, 0), (0, 0)), constant_values=-1)[:GH]
            b_ = np.roll(comp, -k, ax) if ax == 1 else np.pad(comp, ((0, k), (0, 0)), constant_values=-1)[k:]
            ok = (~lg) & (a_ >= 0) & (b_ >= 0) & (a_ != b_) & midlat
            ok &= keep[np.maximum(a_, 0)] & keep[np.maximum(b_, 0)]
            for j in np.flatnonzero(ok.ravel()):
                out.append((k, ax, j))
        if out and first:
            return out
    return out

# land bridge between two landmasses
sts = straits(6, 22) if LMN.get("bridge") else []
if sts:
    k, ax, j = sts[lm_rng.integers(len(sts))]
    r_, c_ = divmod(j, GW)
    cu, cv = GX[r_, c_], GY[r_, c_]
    lm_used.append((cu, cv))
    half = (k + 3) / GH
    dx_, dy_, _ = wd(cu, cv)
    dx_ = np.where(np.abs(NX - cu) > ASPECT / 2, -dx_, np.sign(NX - cu) * dx_)
    along, perp = (dx_, dy_) if ax == 1 else (dy_, dx_)
    perp = perp + 0.010 * np.sin(along / half * 3.0 + lm_rng.uniform(0, 6)) + 0.004 * z(mid)
    wdt = 0.010 * (1 + 0.5 * np.abs(along) / half) * (0.6 + 0.8 * smoothstep(-1.2, 1.2, lmn1))
    ridge = np.exp(-(perp / wdt) ** 2) * smoothstep(half * 1.4, half * 0.8, np.abs(along))
    efull = np.maximum(efull, ridge * hmax * (0.10 + 0.08 * fine) - (1 - ridge) * hmax)
    LM.append(("bridge", LMN["bridge"], cu, cv, 0.0))

# the churn: a whirlpool in another strait
sts = straits(4, 30, first=False, keep=csize > 0.0015 * GW * GH) if LMN.get("churn") else []
if sts:
    for _ in range(40):
        k, ax, j = sts[lm_rng.integers(len(sts))]
        r_, c_ = divmod(j, GW)
        cu, cv = GX[r_, c_], GY[r_, c_]
        if all(min(abs(cu - a), ASPECT - abs(cu - a)) ** 2 + (cv - b) ** 2 > 0.25 ** 2 for a, b in lm_used):
            lm_used.append((cu, cv))
            LM.append(("churn", LMN["churn"], cu, cv, 0.03))
            break

# impact crater: rim, flat floor, central peak
p = lm_pick((deep_in > 0.97) & midlat & (hgrid < land_hi)) if LMN.get("crater") else None
if p:
    cu, cv = p; R = 0.034
    _, _, d = wd(cu, cv)
    dx_, dy_, _ = wd(cu, cv)
    th = np.arctan2(dy_, dx_)
    rr = np.hypot(dx_ / 1.12, dy_) / R * np.clip(1 + 0.10 * angnoise(th, 63) + 0.06 * lmn1 + 0.03 * lmn2, 0.5, None)
    bowl = smoothstep(1.0, 0.78, rr)
    brk = lm_rng.uniform(-np.pi, np.pi)
    rim_h = (0.35 + 0.65 * smoothstep(-1.0, 0.8, angnoise(th, 64, 3.0))) * (1 - 0.9 * np.exp(-(np.angle(np.exp(1j * (th - brk))) / 0.3) ** 2))
    rim = np.exp(-((rr - 1.0) / (0.12 + 0.05 * smoothstep(-1, 1, lmn1))) ** 2) * rim_h
    ejecta = np.exp(-((rr - 1.0) / 0.6) ** 2) * (rr > 1) * smoothstep(0.55, 0.75, fbm(np.arctan2(NY - cv, NX - cu) * 6, rr, 52, 2))
    efull = efull * (1 - 0.8 * bowl) + bowl * hmax * (0.025 + 0.015 * lmn2) + hmax * (0.30 * rim + 0.05 * ejecta + 0.16 * np.exp(-(rr / 0.14) ** 2) * (0.6 + 0.4 * smoothstep(-1, 1, lmn2)))
    LM.append(("crater", LMN["crater"], cu, cv, R + 0.025))

# lone giant peak on a lowland plain
p = lm_pick((deep_in > 0.92) & midlat & (hgrid < np.percentile(hgrid[~ocean], 35))) if LMN.get("spire") else None
if p:
    cu, cv = p; R = 0.03
    dx_, dy_, d = wd(cu, cv)
    spur = fbm(NX * 70, NY * 70, 53, 3, ridged=True)
    ax_ = lm_rng.uniform(0, np.pi)
    al_ = dx_ * np.cos(ax_) + dy_ * np.sin(ax_); pp_ = -dx_ * np.sin(ax_) + dy_ * np.cos(ax_)
    th = np.arctan2(dy_, dx_)
    spokes = 0.5 + 0.5 * np.cos(5 * th + 3 * angnoise(th, 65))
    deff = np.hypot(al_ / 1.4, pp_)
    deff = deff * np.clip(1 + 0.20 * lmn1 + 0.35 * (spur - 0.5) - 0.10 * spokes * smoothstep(0.3 * R, 1.0 * R, deff), 0.5, None)
    cone = np.exp(-(np.maximum(deff, 0) / R) ** 1.1)
    _, _, d2_ = wd(cu + np.cos(ax_) * R * 0.9, cv + np.sin(ax_) * R * 0.9)
    cone = np.maximum(cone, 0.6 * np.exp(-(d2_ / (R * 0.5)) ** 1.2 * np.clip(1 + 0.3 * lmn1, 0.3, None)))
    efull = efull + cone * hmax * 0.95 * (0.85 + 0.3 * spur)
    spire_f = cone
    LM.append(("spire", LMN["spire"], cu, cv, R + 0.02))

# rift chasm with a long rift lake
p = lm_pick((deep_in > 0.95) & midlat) if LMN.get("rift") else None
if p:
    cu, cv = p; ang_ = lm_rng.uniform(0, np.pi); L2 = 0.16
    dx_, dy_, _ = wd(cu, cv)
    dx_ = np.where(np.abs(NX - cu) > ASPECT / 2, -dx_, np.sign(NX - cu) * dx_)
    along = dx_ * np.cos(ang_) + dy_ * np.sin(ang_)
    bend = lm_rng.uniform(-1, 1) * 1.6
    perp = -dx_ * np.sin(ang_) + dy_ * np.cos(ang_) + bend * along ** 2 + 0.010 * z(fbm(along * 14 + 3, along * 0 + cv * 3, 54, 3)) + 0.003 * lmn1
    sfrac = np.clip(np.abs(along) / (L2 * (1 + 0.15 * lmn1)), 0, 1)
    alongn = z(fbm(along * 30 + 1, along * 0 + 2.0, 66, 3))
    wdt = (0.003 + 0.006 * (1 - sfrac) ** 0.5) * (0.55 + 0.9 * smoothstep(-1.2, 1.2, alongn))
    inside = smoothstep(1.0, 0.85, sfrac)
    chasm = np.exp(-(perp / wdt) ** 2) * inside
    shoulder = np.exp(-(perp / (wdt * 5)) ** 2) * inside
    efull = efull + shoulder * hmax * 0.12
    # lakes along the floor: each one swells and tapers to a point, like real rift lakes
    wet = smoothstep(-0.7, 0.4, z(fbm(along * 18 + 7, along * 0 + 4.0, 67, 3))) * inside
    lake_hw = wdt * 1.15 * np.sqrt(wet) * (0.85 + 0.3 * smoothstep(-1, 1, lmn1))
    lake_m = np.exp(-(perp * np.clip(1 + 0.18 * lmn2, 0.6, None) / np.maximum(lake_hw, 1e-6)) ** 2) * (wet > 0.01)
    efull = efull * (1 - chasm) + chasm * hmax * 0.02
    efull = efull * (1 - lake_m) + lake_m * (-0.05 * hmax)
    keep_wet |= lake_m > 0.5
    LM.append(("rift", LMN["rift"], cu, cv, 0.03))

# drowned caldera: a broken ring of islets far out at sea
p = lm_pick(ocean & (coast_g < 0.02) & midlat, minsep=0.2) if LMN.get("crown") else None
if p:
    cu, cv = p; R = 0.032
    _, _, d = wd(cu, cv)
    dq = d / R * np.clip(1 + 0.18 * lmn1, 0.5, None)
    efull = np.maximum(efull, -0.05 * hmax * smoothstep(1.4, 1.0, dq) * (1 + 0.2 * fine) - (1 - smoothstep(1.4, 1.0, dq)) * hmax)
    na = lm_rng.integers(10, 14); a0 = lm_rng.uniform(0, 2 * np.pi)
    for m_ in range(na):
        if lm_rng.random() < 0.25:
            continue
        aa = a0 + m_ / na * 2 * np.pi + lm_rng.uniform(-0.15, 0.15)
        rad_ = R * lm_rng.uniform(0.75, 1.25)
        iu = cu + np.cos(aa) * rad_; iv = cv + np.sin(aa) * rad_
        _, _, di = wd(iu, iv)
        ri = lm_rng.uniform(0.0025, 0.0105)
        efull = np.maximum(efull, (np.exp(-(di / ri) ** 1.6) * 1.2 - 0.3) * hmax * 0.22 * (0.8 + 0.4 * fine))
    LM.append(("crown", LMN["crown"], cu, cv, R + 0.022))

# inland sea with an island in it
p = lm_pick((gblur(landg, 16) > 0.93) & midlat, minsep=0.22) if LMN.get("inland_sea") else None
if p:
    cu, cv = p; R = 0.06
    dx_, dy_, _ = wd(cu, cv)
    rr = np.hypot(dx_ / 1.5, dy_) / R * np.clip(1 + 0.30 * z(fbm(NX * 6, NY * 6, 55, 4)) + 0.12 * lmn1 + 0.05 * lmn2, 0.45, None)
    basin = smoothstep(1.0, 0.7, rr)
    efull = efull * (1 - basin) + basin * (-0.06 * hmax)
    _, _, di = wd(cu + lm_rng.uniform(-0.02, 0.02), cv + lm_rng.uniform(-0.012, 0.012))
    isl_ = np.exp(-(di * np.clip(1 + 0.35 * lmn1, 0.3, None) / 0.012) ** 1.5) * 1.2 - 0.3
    efull = np.maximum(efull, isl_ * hmax * 0.18)
    keep_wet |= (basin > 0.6) & (isl_ < 0.05)
    LM.append(("inland_sea", LMN["inland_sea"], cu, cv, 0.0))
check_finite(efull, "landmarks")
# drown the coast a little so valleys become bays and inlets
landing = efull > 0
frac = landing.mean()
# short of the target: lower the sea and expose continental shelf as coastal plain
sea_lvl = np.quantile(efull, 1 - min(LAND_TARGET, frac * 0.99))
e = efull - max(sea_lvl, 0)
# polar ice sheets: smooth domes instead of jagged rock
_land = e > 0
_land = _land | ((latf > 0.78) & (blur(_land.astype(float), px(5), 2) > 0.45))   # ice sheets bridge pockets
ice_cap = np.where(V > 0.5, smoothstep(0.66, 0.74, latf), smoothstep(0.76, 0.86, latf)) * _land   # southern polar continent fully glaciated
dome = blur(np.maximum(e, 0), px(22), 2) * 0.55 + 0.12 * hmax * smoothstep(0.0, 0.6, blur(_land.astype(float), px(25), 2))
e = np.where(_land, np.maximum(e * (1 - ice_cap) + dome * ice_cap, 0.002), e)
sea = e <= 0
thin = sea & (blur(sea.astype(float), px(3), 2) < 0.45)
e = np.where(thin, 0.003, e)
e = np.where(keep_wet, np.minimum(e, -0.02 * hmax), e); sea = e <= 0
check_finite(e, "sea level and ice")
hotspots = [(hu, hv) for (hu, hv) in hotspots]

# ---------- hydrology helpers -----------------------------------------
def hydro(h2, sea2, rain2):
    hh, ww = h2.shape
    N = hh * ww
    flat = h2.ravel()
    filled = np.full(N, np.inf); seen = np.zeros(N, bool)
    down = np.full(N, -1, np.int64)
    s_f = sea2.ravel()
    border = np.zeros((hh, ww), bool); border[0] = border[-1] = True; border[:, 0] = border[:, -1] = True
    seeds = np.flatnonzero(s_f | border.ravel())
    filled[seeds] = flat[seeds]; seen[seeds] = True
    heap = list(zip(flat[seeds].tolist(), seeds.tolist()))
    heapq.heapify(heap)
    order = []
    nbr = ((-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1))
    flat_l = flat.tolist()
    seen_l = seen.tolist()
    while heap:
        zz, i = heapq.heappop(heap)
        order.append(i)
        r, c = divmod(i, ww)
        for dr, dc in nbr:
            rr, cc_ = r + dr, c + dc
            if 0 <= rr < hh and 0 <= cc_ < ww:
                j = rr * ww + cc_
                if not seen_l[j]:
                    seen_l[j] = True
                    fz = flat_l[j]
                    if fz < zz + 1e-7:
                        fz = zz + 1e-7
                    filled[j] = fz; down[j] = i
                    heapq.heappush(heap, (fz, j))
    acc = rain2.ravel().astype(np.float64).copy()
    order = np.array(order)
    down_l = down.tolist(); acc_l = acc.tolist(); s_l = s_f.tolist()
    for i in order[::-1].tolist():
        d = down_l[i]
        if d >= 0 and not s_l[i]:
            acc_l[d] += acc_l[i]
    acc = np.array(acc_l)
    return order, down, filled.reshape(hh, ww), acc.reshape(hh, ww)


def down_sample(a, f):
    hh, ww = a.shape[0] // f, a.shape[1] // f
    return a[:hh * f, :ww * f].reshape(hh, f, ww, f).mean((1, 3))


def up_sample(a, f):
    return np.repeat(np.repeat(a, f, 0), f, 1)


landf = (~sea).astype(float)
hn = np.where(sea, 0.0, e / np.percentile(e[~sea], 99.5))
hn = np.clip(hn, 0, 1.2) ** 1.25
rough = blur(np.abs(hn - blur(hn, px(6), 2)), px(8), 2)
rough = rough / (np.percentile(rough[~sea], 95) + 1e-9)

# ---------- final rivers ----------------------------------------------
DS = 2
hs = down_sample(hn, DS); ss = down_sample(sea.astype(float), DS) > 0.5
lat = np.abs(V - 0.5) * 2
belt = np.interp(lat, [0, 0.15, 0.30, 0.42, 0.58, 0.75, 1.0], [1.0, 0.8, 0.22, 0.5, 0.72, 0.5, 0.25])
coastal = blur(sea.astype(float), px(70), 2)
# rain shadow: prevailing winds (easterlies <30deg, westerlies 30-60, polar easterlies)
wind_from = np.where(lat < 0.33, 1, np.where(lat < 0.66, -1, 1))   # +1: upwind is east
umax = np.zeros_like(hn)
for k in range(1, 26):
    sh = px(5) * k
    east = np.roll(hn, -sh, axis=1); west = np.roll(hn, sh, axis=1)
    umax = np.maximum(umax, np.where(wind_from > 0, east, west) * np.exp(-k / 10))
shadow = np.clip(umax - hn, 0, None)
mnoise = fbm(PX * 2.5, PY * 2.5, 21, 5)
M = belt * 0.55 + 0.1 + (coastal - 0.35) * 0.7 - shadow * 1.6 + z(mnoise) * 0.16
M = np.clip(M, 0, 1.2)
rain_s = down_sample(np.clip(M, 0.05, None), DS)
order, down, filled, acc = hydro(hs, ss, rain_s)
lake = ((filled - hs) > 0.012) & ~ss
lake &= blur(lake.astype(float), 6, 1) < 0.5    # small/medium lakes only
acc_f = up_sample(acc, DS); lake_f = up_sample(lake, DS)
pad = lambda a: np.pad(a, ((0, H - a.shape[0]), (0, W - a.shape[1])), mode="edge")
acc_f = pad(acc_f); lake_f = pad(lake_f)
lake_f = (blur(lake_f.astype(float), 1, 2) > 0.5) & ~sea & (np.abs(V - 0.5) * 2 < 0.8)
RT = 120.0 * SCALE * SCALE
river = np.clip(np.log(np.maximum(acc_f, 1) / RT) / 3.0, 0, 1) * (acc_f > RT)
river = np.where(sea, 0, river) * smoothstep(0.80, 0.74, np.abs(V - 0.5) * 2)
river_soft = np.clip(blur(river, 1, 1) * 2.2, 0, 1)
near_river = blur(river > 0.35, px(14), 2)

# ---------- climate + biomes ------------------------------------------
T = 1.0 - lat * 1.15 - hn * 0.45 + (fbm(PX * 5, PY * 5, 22, 3) - 0.5) * 0.10
M2 = np.clip(M + near_river * 0.25, 0, 1.3)
# key: name, T0, M0, h0, (sT, sM, sh), family
BIOMES = [
    ("tundra", "Tundra", 0.06, 0.40, 0.05, (0.08, 0.5, 0.3), "snow"),
    ("taiga", "Taiga", 0.22, 0.60, 0.10, (0.07, 0.25, 0.3), "snow"),
    ("frostwood", "Frostwood", 0.14, 0.85, 0.30, (0.06, 0.20, 0.2), "snow"),
    ("glacier", "Glacier Pass", -0.02, 0.5, 0.75, (0.12, 0.8, 0.18), "snow"),
    ("aspen", "Aspen Grove", 0.36, 0.62, 0.28, (0.06, 0.2, 0.2), "forest"),
    ("hills", "Hills", 0.52, 0.55, 0.40, (0.12, 0.3, 0.15), "forest"),
    ("plains", "Plains", 0.55, 0.45, 0.06, (0.10, 0.18, 0.12), "forest"),
    ("valley", "River Valley", 0.55, 0.85, 0.06, (0.12, 0.22, 0.15), "forest"),
    ("scrub", "Scrubland", 0.52, 0.22, 0.15, (0.12, 0.12, 0.2), "wilds"),
    ("plateau", "Plateau", 0.62, 0.20, 0.42, (0.12, 0.15, 0.12), "desert"),
    ("savannah", "Savannah", 0.80, 0.45, 0.10, (0.10, 0.15, 0.2), "wilds"),
    ("jungle", "Jungle", 0.92, 0.95, 0.15, (0.10, 0.2, 0.3), "wetland"),
    ("bayou", "Bayou", 0.80, 0.95, 0.02, (0.12, 0.2, 0.05), "wetland"),
    ("dunes", "Dunes", 0.86, 0.02, 0.06, (0.12, 0.12, 0.12), "desert"),
    ("mesa", "Mesa", 0.78, 0.12, 0.30, (0.10, 0.12, 0.12), "desert"),
    ("badlands", "Badlands", 0.72, 0.15, 0.20, (0.10, 0.12, 0.15), "desert"),
    ("alpine", None, 0.25, 0.4, 0.78, (0.6, 0.9, 0.16), ""),
    ("ice", None, -0.20, 0.5, 0.2, (0.12, 0.9, 0.9), ""),
]
COL = {
    "tundra": (192, 196, 180), "taiga": (78, 104, 84), "frostwood": (140, 162, 158), "glacier": (214, 222, 232),
    "aspen": (178, 166, 88), "hills": (118, 146, 84), "plains": (156, 174, 100), "valley": (96, 142, 78),
    "scrub": (164, 156, 112), "plateau": (180, 144, 104), "savannah": (194, 178, 104), "jungle": (44, 96, 54),
    "bayou": (78, 98, 70), "dunes": (228, 200, 144), "mesa": (198, 120, 82), "badlands": (166, 112, 92),
    "alpine": (126, 118, 110), "ice": (234, 238, 244),
    "boneflats": (192, 186, 166), "unbuilt": (142, 136, 158),
}
scores = []
for key, name, t0, m0, h0_, (st, sm, sh), fam in BIOMES:
    sc = -((T - t0) / st) ** 2 - ((M2 - m0) / sm) ** 2 - ((hn - h0_) / sh) ** 2
    if key == "hills":
        sc += rough * 1.2
    if key == "plateau":
        sc -= rough * 1.5
    if key == "badlands":
        sc += rough * 1.0
    if key == "valley":
        sc += near_river * 2.0
    if key == "bayou":
        sc += (blur(sea.astype(float), px(10), 2) > 0.15) * 1.5 + near_river * 1.0
    scores.append(blur(sc, px(7), 2))
scores = np.stack(scores)
KEYS = [b[0] for b in BIOMES]
cls = np.argmax(scores, 0)
cls = np.where(sea, -1, cls)

# pale blight: the most remote interior of a mid-latitude landmass
remote = blur(landf, px(60), 2) * smoothstep(0.75, 0.55, lat) * smoothstep(0.15, 0.3, lat)
remote = np.where(sea, 0, remote)
pj = np.argmax(remote)
pyy, pxx = divmod(pj, W)
pd = np.hypot(NX - NX.flat[pj], NY - NY.flat[pj]) + z(fbm(PX * 9, PY * 9, 17, 5)) * 0.03
KEYS += ["boneflats", "unbuilt"]
cls = np.where((pd < 0.11) & ~sea, KEYS.index("boneflats"), cls)
cls = np.where((pd < 0.055) & ~sea, KEYS.index("unbuilt"), cls)

# make sure every tileset exists: grow missing ones where they fit best
best_sc = scores.max(0)
for i, (key, name, *_r) in enumerate(BIOMES):
    if name is None:
        continue
    if (cls == i).sum() >= 400 * SCALE * SCALE:
        continue
    fit = blur(np.where(sea | (cls >= len(BIOMES)), -60.0, np.maximum(scores[i] - best_sc, -60.0)), px(10), 2)
    fit = np.where(sea, -1e9, fit)
    j = np.argmax(fit)
    dd = np.hypot(NX - NX.flat[j], NY - NY.flat[j]) + z(fbm(PX * 4, PY * 4, 4, 4)) * 0.022 + z(fbm(PX * 14, PY * 14, 75, 3)) * 0.008
    cls = np.where((dd < 0.035) & ~sea & (cls < len(BIOMES)), i, cls)
    pass

onehot = {k: blur((cls == i).astype(float), px(3), 2) for i, k in enumerate(KEYS)}
def wk(k):
    return onehot[k]

# surface relief accents
ripple = (np.sin((PX * np.cos(0.6) + PY * np.sin(0.6)) * 900 + (mid - 0.5) * 30) * 0.5 + 0.5) ** 2
butte = smoothstep(0.55, 0.58, fbm(PX * 26.0, PY * 26.0, 13, 3))
hf_r = fbm(PX * 70.0, PY * 70.0, 12, 4, ridged=True)
gx_i = np.floor(PX * 60).astype(int); gy_i = np.floor(PY * 60).astype(int)
blocks = np.floor(TABLES[23][gy_i & 255, gx_i & 255] * 4)
hr = hn + wk("dunes") * ripple * 0.005 + wk("mesa") * butte * 0.04 + wk("badlands") * hf_r * 0.05 + wk("unbuilt") * blur(blocks, px(2), 1) * 0.006

# ---------- colour ----------------------------------------------------
wide = {k: blur((cls == i).astype(float), px(12), 2) for i, k in enumerate(KEYS)}
land_col = np.zeros((H, W, 3))
for k in KEYS:
    land_col += wide[k][..., None] * (np.array(COL[k]) / 255.0)
tot = sum(wide[k] for k in KEYS)[..., None]
land_col = np.where(tot > 0.01, land_col / np.maximum(tot, 1e-6), np.array(COL["plains"]) / 255.0)
hypso = np.stack([np.interp(hn, [0, 0.12, 0.3, 0.55, 0.8, 1.2], c) for c in ([116, 148, 160, 148, 176, 200], [146, 160, 150, 128, 172, 200], [92, 104, 110, 110, 172, 204])], -1) / 255.0
land_col = land_col * 0.6 + hypso * 0.4
land_col *= (0.94 + 0.12 * (fbm(PX * 14, PY * 14, 6, 4) - 0.5) * 2)[..., None]
cracks = (np.abs(fbm(PX * 45, PY * 45, 7, 2) - 0.5) < 0.012) * wk("boneflats")
dry = blur(wk("dunes") + wk("badlands") + wk("scrub"), px(20), 1) * (~sea) * (hn < 0.25)
for _, _, cu0, cv0 in [(0, 0, u_, v_) for (u_, v_) in lm_used]:
    dry = np.where(np.hypot(np.minimum(np.abs(NX - cu0), ASPECT - np.abs(NX - cu0)), NY - cv0) < 0.18, 0, dry)
salt = np.zeros((H, W))
if dry.max() > 0.3 and LMN.get("salt_flat"):
    sj = int(np.argmax(dry)); scx, scy = NX.flat[sj], NY.flat[sj]
    rr = np.hypot(np.minimum(np.abs(NX - scx), ASPECT - np.abs(NX - scx)) / 1.5, NY - scy) / 0.03 * np.clip(1 + 0.40 * lmn1 + 0.15 * lmn2, 0.45, None)
    salt = smoothstep(1.0, 0.75, rr) * (~sea)
    LM.append(("salt_flat", LMN["salt_flat"], scx, scy, 0.0))
scr = (np.abs(fbm(PX * 160, PY * 160, 56, 2) - 0.5) < 0.02)
land_col = land_col * (1 - salt[..., None]) + (np.array([238, 234, 222]) / 255.0 * (1 - 0.12 * scr[..., None])) * salt[..., None]
land_col *= (1 - 0.15 * cracks)[..., None]
# the blight reads as wrong ground: fractured, mottled, faintly violet
pale = np.clip(wk("unbuilt") + wk("boneflats") * 0.6, 0, 1)
fract = (np.abs(fbm(PX * 32, PY * 32, 76, 3) - 0.5) < 0.018) | (np.abs(fbm(PX * 80, PY * 80, 77, 2) - 0.5) < 0.01)
mottle = z(fbm(PX * 18, PY * 18, 78, 4))
land_col = land_col * (1 - (0.30 * fract + 0.07 * mottle) * pale)[..., None] + np.array([150, 136, 170]) / 255.0 * (0.12 * pale)[..., None]
# snow by temperature
snow_amt = np.clip(smoothstep(0.08, -0.06, T + (fbm(PX * 40, PY * 40, 9, 3) - 0.5) * 0.12), 0, 1)
snow_amt = np.maximum(snow_amt, wk("glacier") * 0.85)
snow_amt = np.maximum(snow_amt, wk("frostwood") * 0.45)
snow_amt = np.maximum(snow_amt, smoothstep(0.30, 0.65, spire_f) * (0.6 + 0.4 * (fbm(PX * 60, PY * 60, 58, 3) > 0.45)))
snow_amt = np.maximum(snow_amt, ice_cap * smoothstep(0.5, 0.9, ice_cap) * 0.95)   # ice sheets read white to the coast
snow = np.array([230, 235, 242]) / 255.0
land_col = land_col * (1 - snow_amt[..., None]) + snow * snow_amt[..., None]
# warm beaches
coastal_land = (~sea) & (blur(landf, px(3), 1) < 0.92)
beach = coastal_land * smoothstep(0.62, 0.40, lat)
land_col = land_col * (1 - 0.45 * beach[..., None]) + np.array([228, 210, 160]) / 255.0 * 0.45 * beach[..., None]

def ramp(x, stops):
    xs = np.array([s[0] for s in stops]); cs = np.array([s[1] for s in stops], float)
    return np.stack([np.interp(x, xs, cs[:, k]) for k in range(3)], -1) / 255.0

q = -np.quantile(e[sea], 0.15)
q = -np.quantile(e[sea], 0.55)
depth = np.clip(-e / q, 0, 1) ** 0.8 * 0.85 + np.clip(1 - blur(landf, px(6), 2) * 2.4, 0, 1) * 0.15
# depth follows distance from shore too: shelves hug coasts, open ocean reads deep
near1 = blur(landf, px(5), 2); near2 = blur(landf, px(22), 2); near3 = blur(landf, px(70), 2)
shelf_d = np.clip(1 - near1 * 3.0 - near2 * 1.3 - near3 * 0.6, 0, 1)
depth = np.clip(0.6 * shelf_d + 0.4 * blur(depth, px(6), 1), 0, 1)
depth = np.clip(depth * (1 + z(fbm(PX * 6, PY * 6, 71, 4)) * 0.05), 0, 1)
sea_col = ramp(depth, [(0.0, (120, 188, 196)), (0.07, (80, 158, 180)), (0.25, (46, 108, 154)), (0.6, (28, 68, 120)), (1.0, (16, 38, 80))])
warm_sea = smoothstep(0.45, 0.15, lat)[..., None] * (1 - depth[..., None])
sea_col = sea_col * (1 - 0.35 * warm_sea) + np.array([90, 200, 200]) / 255.0 * 0.35 * warm_sea
floes = fbm(PX * 50, PY * 50, 2, 4)
# pack ice edge wanders with currents and clings to polar coasts instead of a flat line
edge_n = z(fbm(PX * 1.5, PY * 1.5, 41, 4)) * 0.035 + z(fbm(PX * 6.0, PY * 6.0, 42, 3)) * 0.012
near_l = blur(landf, px(10), 2)
ilat = lat + edge_n + near_l * 0.06 * smoothstep(0.7, 0.85, lat)
# pack ice: solid near the pole, breaking into floes with open leads toward its edge
pack = smoothstep(0.85, 0.95, ilat)
cell = fbm(PX * 70, PY * 70, 72, 3) * 0.65 + floes * 0.35
leads = np.abs(fbm(PX * 40, PY * 40, 73, 3) - 0.5) < 0.012 + 0.02 * (1 - pack)
ice = smoothstep(1.0 - pack * 0.75, 1.02 - pack * 0.75, cell) * ~leads
ice = np.maximum(ice, smoothstep(0.94, 0.955, ilat + (floes - 0.5) * 0.02)).astype(float)
ice = np.maximum(ice, ((blur(landf, px(8), 2) > 0.55) & (lat > 0.8)).astype(float))   # polar pockets freeze over
ice_tone = (np.array([226, 234, 242]) / 255.0) * (0.93 + 0.07 * floes[..., None])
sea_col = sea_col * (1 - ice[..., None]) + ice_tone * ice[..., None]

# ---------- hillshade + compose ---------------------------------------
Z = 110.0 * SCALE
# ice sheets get flow streaks so they read as ice, not blur
flow = fbm(PX * 10, PY * 40, 74, 4)
crev = fbm(PX * 45, PY * 45, 79, 3, ridged=True)
hr = hr + ice_cap * ((flow - 0.5) * 0.03 + crev * 0.006)
hr_s = hr * 0.75 + blur(hr, 1, 1) * 0.25
reliefmap = np.where(sea, -blur(depth, px(3), 1) * 0.06 + ice * 0.006 * floes, hr_s)
# frozen pockets inside the polar ice sit level with the ice around them instead of reading as pits
lw = blur(landf, px(8), 2)
hfill = blur(np.where(sea, 0, hr_s), px(8), 2) / np.maximum(lw, 1e-3)
icy = sea & (ice > 0.5) & (lat > 0.8)
wfill = smoothstep(0.05, 0.45, lw) * icy
reliefmap = reliefmap * (1 - wfill) + hfill * wfill
reliefmap = np.where(lat > 0.82, blur(reliefmap, px(2), 1), reliefmap)
sea_col = np.where(icy[..., None], sea_col * (1 - wfill[..., None]) + np.array([228, 236, 244]) / 255.0 * wfill[..., None], sea_col)
gy, gx = np.gradient(reliefmap * Z)
nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1)
def lambert(az_d, alt_d):
    az, alt = np.radians(az_d), np.radians(alt_d)
    lx, ly, lz = np.cos(alt) * np.cos(az), -np.cos(alt) * np.sin(az), np.sin(alt)
    return np.clip((-gx * nz * lx - gy * nz * ly + nz * lz) / lz, 0, 1.6)
# main light from the northwest plus two soft fill lights: less grain, more form
shade = lambert(315, 42) * 0.62 + lambert(270, 55) * 0.22 + lambert(0, 55) * 0.16
shade = shade * 0.8 + blur(shade, 1, 1) * 0.2
ao = np.clip((blur(hr, px(5), 2) - hr) * 7.0, -0.25, 0.35) * (~sea)   # valleys darker, crests lighter

img = np.where(sea[..., None], sea_col * (0.82 + 0.18 * shade[..., None]) * (1 - wfill[..., None]) + sea_col * (0.32 + 0.74 * shade[..., None]) * wfill[..., None],
               land_col * ((0.32 + 0.74 * shade - 0.12 * snow_amt * (1 - np.clip(shade, 0, 1))) * (1 - 0.55 * ao))[..., None])
img = np.where(lake_f[..., None], np.array([70, 128, 168]) / 255.0 * (0.9 + 0.1 * shade[..., None]), img)
pools = (fbm(PX * 120, PY * 120, 15, 3) > 0.66) & (wk("bayou") > 0.6) & ~sea
img = np.where(pools[..., None], np.array([70, 96, 84]) / 255.0, img)
# active hotspot volcano crater
volc = None
cands = []
for hu, hv in hotspots:
    land_near = np.where(sea, 9, np.hypot(NX - hu, NY - hv))
    vj = int(np.argmin(land_near))
    cands.append((land_near.flat[vj], vj))
if cands:
    dmin_, vj = min(cands)
    if dmin_ < 0.05:
        volc = divmod(vj, W)
        cd = np.hypot(NX - NX.flat[vj], NY - NY.flat[vj])
        img = np.where(((cd < 0.0035) & ~sea)[..., None], np.array([235, 110, 40]) / 255.0, img)
        dark = np.exp(-(cd / 0.015) ** 2) * (~sea)
        img = img * (1 - 0.45 * dark[..., None]) + np.array([60, 52, 50]) / 255.0 * 0.45 * dark[..., None]
for kind_, _, cu0, cv0, _o in LM:
    if kind_ != "churn":
        continue
    dx0 = NX - cu0; dx0 = np.where(dx0 > ASPECT / 2, dx0 - ASPECT, np.where(dx0 < -ASPECT / 2, dx0 + ASPECT, dx0))
    rr = np.hypot(dx0, NY - cv0) / 0.022
    th = np.arctan2(NY - cv0, dx0)
    arms = 0.5 + 0.5 * np.sin(3 * th + 9 * np.log(rr + 0.05))
    foam = smoothstep(0.75, 0.95, arms) * smoothstep(1.0, 0.3, rr) * sea
    core = np.exp(-(rr / 0.18) ** 2) * sea
    img = img * (1 - 0.55 * foam[..., None]) + np.array([200, 222, 232]) / 255.0 * 0.55 * foam[..., None]
    img = img * (1 - 0.6 * core[..., None]) + np.array([8, 20, 40]) / 255.0 * 0.6 * core[..., None]
trunk = blur((river > 0.55).astype(float), px(1.6), 1) * 1.6 + blur((river > 0.8).astype(float), px(2.4), 1) * 1.4
rv = (np.clip(river_soft + trunk, 0, 1) * 0.9 * (1 - snow_amt * 0.5))[..., None]
img = img * (1 - rv) + np.array([52, 108, 152]) / 255.0 * rv
coast = (blur(landf, 1, 1) > 0.05) & sea & (ice < 0.4) & (lat < 0.8)
img[coast] = img[coast] * 0.55 + np.array([40, 60, 70]) / 255.0 * 0.45
m = blur(landf, px(10), 2)
for lvl, strength in [(0.30, 0.14), (0.14, 0.09), (0.06, 0.05)]:
    band = (np.abs(m - lvl) < 0.006) & sea & (ice < 0.5) & (lat < 0.8)
    img[band] = img[band] * (1 - strength) + strength
# the game's world map: no graticule, vignette or frame, so its edges are the real terrain
game_img = None
if S.get("export_fields"):
    _l = img.mean(-1, keepdims=True)
    game_img = np.where(sea[..., None], img, np.clip(_l + (img - _l) * 1.12, 0, 1))
for gxl in np.linspace(0, W, 13)[1:-1]:
    img[:, int(gxl)] = img[:, int(gxl)] * 0.92 + 0.08 * 0.9
for gyl in np.linspace(0, H, 7)[1:-1]:
    img[int(gyl), :] = img[int(gyl), :] * 0.92 + 0.08 * 0.9
img[H // 2, :] = img[H // 2, :] * 0.8 + 0.2 * 0.95
lum = img.mean(-1, keepdims=True)
img = np.where(sea[..., None], img, np.clip(lum + (img - lum) * 1.12, 0, 1))
vig = 1 - 0.16 * (((U - 0.5) * 1.6) ** 2 + ((V - 0.5) * 1.6) ** 2)
img *= vig[..., None]
F = px(14)
frame = np.array([58, 50, 40]) / 255.0
img[:F] = frame; img[-F:] = frame; img[:, :F] = frame; img[:, -F:] = frame
img[F:F + 2, F:-F] = 0.85; img[-F - 2:-F, F:-F] = 0.85; img[F:-F, F:F + 2] = 0.85; img[F:-F, -F - 2:-F] = 0.85


def write_png(path, arr):
    px8 = (np.clip(arr, 0, 1) ** (1 / 1.05) * 255 + 0.5).astype(np.uint8)
    raw = b"".join(b"\x00" + px8[r].tobytes() for r in range(arr.shape[0]))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack(">IIBBBBB", arr.shape[1], arr.shape[0], 8, 2, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(raw, 6)))
        f.write(chunk(b"IEND", b""))

np.save(os.path.join(OUTDIR, 'thumb.npy'), (np.clip(img, 0, 1)[::2, ::2] * 255).astype(np.uint8))
png_path = os.path.join(OUTDIR, "world_clean.png")
write_png(png_path, img)

# raw fields for the game world (export_game.py turns them into game data)
if game_img is not None:
    write_png(os.path.join(OUTDIR, "world_game.png"), game_img)
if S.get("export_fields"):
    lake_lvl = pad(up_sample(np.where(lake, filled, -1.0), DS))
    np.savez_compressed(os.path.join(OUTDIR, "fields.npz"),
        relief=hr.astype(np.float32), sea=sea, depth=depth.astype(np.float32), cls=cls.astype(np.int16),
        keys=np.array(KEYS), lake=lake_f, lake_level=lake_lvl.astype(np.float32), river=river.astype(np.float32),
        snow=snow_amt.astype(np.float32), ice=ice.astype(np.float32), beach=beach.astype(np.float32),
        temp=T.astype(np.float32))

# ---------- labels: pick spots, then move anything that collides ----------
NAMES = {b[0]: (b[1], b[6]) for b in BIOMES}
NAMES["boneflats"] = ("Bone Flats", "pale"); NAMES["unbuilt"] = ("The Unbuilt", "pale")
edge_ok = (U > 0.06) & (U < 0.94) & (V > 0.05) & (V < 0.95)
missing = []
labels = []   # dicts: kind, name, x, y (text anchor point), anchor, fam, mx/my for marker labels

for kind_, name_, cu0, cv0, off in LM:
    labels.append(dict(kind="landmark", name=name_, x=cu0 / ASPECT * W, y=(cv0 + off) * H + 6 * SCALE, anchor="middle", fam=kind_,
                       home=(cu0 / ASPECT * W, cv0 * H)))
for i, k in enumerate(KEYS):
    name, fam = NAMES[k]
    if name is None:
        continue
    sel = (cls == i)
    if sel.sum() < 150 * SCALE * SCALE:
        missing.append(name); continue
    inner = blur(sel.astype(float), px(14), 2) * sel
    pick = inner * edge_ok if (inner * edge_ok).max() > 0 else inner
    ly_, lx_ = np.unravel_index(np.argmax(pick), pick.shape)
    labels.append(dict(kind="region", name=name, x=float(lx_), y=float(ly_) + 6 * SCALE, anchor="middle", fam=fam, home=(float(lx_), float(ly_))))
coast_land = coastal_land
def best(mask_, score):
    s_ = np.where(mask_ & edge_ok, score, -1e9)
    j = int(np.argmax(s_))
    return (float(j % W), float(j // W)) if s_.flat[j] > -1e8 else None
isle = smoothstep(0.30, 0.10, blur(landf, px(45), 2)) * (~sea)
coast_pts = [("Beach", best(coast_land & (lat < 0.35), blur(beach.astype(float), px(20), 1) - lat)),
             ("Shore", best(coast_land & (lat > 0.4) & (lat < 0.7), rough - np.abs(lat - 0.55))),
             ("Tropical Island", best((isle > 0.5) & (lat < 0.35), blur(isle, px(30), 1))),
             ("Volcanic Island", (float(volc[1]), float(volc[0])) if volc else None)]
for name, pt in coast_pts:
    if pt is None:
        missing.append(name); continue
    labels.append(dict(kind="coast", name=name, x=pt[0] + 9 * SCALE, y=pt[1] + 5 * SCALE, anchor="start", fam="", mx=pt[0], my=pt[1], home=pt))
oj = np.argmax(np.where(sea & (lat < 0.6) & edge_ok & (U > 0.15) & (U < 0.85), -blur(landf, px(80), 1), -9))
labels.append(dict(kind="ocean", name="Ocean", x=float(oj % W), y=float(oj // W), anchor="middle", fam="", home=(float(oj % W), float(oj // W))))

LBL = S["labels"]
labels = [l for l in labels if (l["kind"] == "landmark" and LBL["landmarks"]) or (l["kind"] != "landmark" and LBL["tilesets"])]

FONT = {"region": (17, 2.5, 0.68), "landmark": (15, 1.0, 0.60), "coast": (14, 0.0, 0.52), "ocean": (30, 12.0, 0.70)}
def lbox(l, x, y, anchor):
    fsz, ls, cw = FONT[l["kind"]]
    txt = l["name"].upper() if l["kind"] in ("region", "ocean") else l["name"]
    w_ = len(txt) * (fsz * cw + ls) * SCALE
    x0 = x - w_ / 2 if anchor == "middle" else (x if anchor == "start" else x - w_)
    return (x0 - 3 * SCALE, y - fsz * 0.85 * SCALE, x0 + w_ + 3 * SCALE, y + fsz * 0.3 * SCALE)
def hit(a, b):
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]
FR = px(14) + 4 * SCALE
def inside(b):
    return b[0] > FR and b[2] < W - FR and b[1] > FR and b[3] < H - FR
def candidates(l):
    x, y = l["x"], l["y"]
    if l["kind"] == "coast":
        mx, my = l["mx"], l["my"]
        yield mx + 9 * SCALE, my + 5 * SCALE, "start"
        yield mx - 9 * SCALE, my + 5 * SCALE, "end"
        yield mx, my - 10 * SCALE, "middle"
        yield mx, my + 20 * SCALE, "middle"
        for k in (1, 2):
            for dy in (-1, 1):
                yield mx + 9 * SCALE, my + 5 * SCALE + dy * k * 16 * SCALE, "start"
                yield mx - 9 * SCALE, my + 5 * SCALE + dy * k * 16 * SCALE, "end"
        return
    reach = 3 if l["kind"] != "ocean" else 8
    steps = [(0, 0)] + [(dx, dy) for r in range(1, reach + 1) for dx, dy in
                        ((0, -r), (0, r), (-r, 0), (r, 0), (-r, -r), (r, -r), (-r, r), (r, r))]
    for dx, dy in steps:
        yield x + dx * 45 * SCALE, y + dy * 24 * SCALE, l["anchor"]

placed = []                                # boxes already on the map
for l in labels:                           # markers are fixed obstacles
    if l["kind"] == "coast":
        placed.append((l["mx"] - 6 * SCALE, l["my"] - 6 * SCALE, l["mx"] + 6 * SCALE, l["my"] + 6 * SCALE))
order = sorted(labels, key=lambda l: {"coast": 0, "landmark": 1, "region": 2, "ocean": 3}[l["kind"]])
unresolved = []
for l in order:
    for x, y, anc in candidates(l):
        b = lbox(l, x, y, anc)
        if inside(b) and not any(hit(b, p) for p in placed):
            l["x"], l["y"], l["anchor"] = x, y, anc
            break
    else:
        x, y = l["x"], l["y"]
        b = lbox(l, x, y, l["anchor"])
        dxs = max(0, FR - b[0]) - max(0, b[2] - (W - FR)); dys = max(0, FR - b[1]) - max(0, b[3] - (H - FR))
        l["x"], l["y"] = x + dxs, y + dys
        unresolved.append(l["name"])
    placed.append(lbox(l, l["x"], l["y"], l["anchor"]))

land_pct = 100 * (~sea).mean()
placed_lm = {k for k, *_ in LM}
REPORT.update(land=round(land_pct, 1), land_target=round(100 * LAND_TARGET, 1),
              landmarks=[n for _, n, *_ in LM], missing_tilesets=missing)
if abs(land_pct - 100 * LAND_TARGET) > 3:
    REPORT["warnings"].append(f"land {land_pct:.1f}% is off the {100 * LAND_TARGET:.0f}% target "
                              "(continents too small to reach it: raise the continents sizes, or lower land)")
if missing:
    REPORT["warnings"].append("tilesets with no room on this map: " + ", ".join(missing))
lm_missing = [n for k, n in LMN.items() if k not in placed_lm]
if lm_missing:
    REPORT["warnings"].append("landmarks with no suitable spot: " + ", ".join(lm_missing))
if unresolved:
    REPORT["warnings"].append("labels still crowded: " + ", ".join(unresolved))
json.dump([{k: v for k, v in l.items() if k != "home"} for l in labels], open(os.path.join(OUTDIR, "labels.json"), "w"), indent=1)

# ---------- SVG -------------------------------------------------------
b64 = base64.b64encode(open(png_path, "rb").read()).decode()
fs = lambda v: f"{v * SCALE:.1f}"
o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">',
     f'<image href="data:image/png;base64,{b64}" width="{W}" height="{H}"/>',
     '<style>text{font-family:Georgia,"Palatino Linotype",serif;paint-order:stroke;stroke-linejoin:round}'
     f'.r{{font-size:{fs(17)}px;letter-spacing:{fs(2.5)}px;fill:#2a2216;stroke:rgba(250,244,228,.8);stroke-width:{fs(4)}px;font-weight:bold;text-transform:uppercase}}'
     '.rs{fill:#25313e;stroke:rgba(245,250,255,.85)}'
     '.rp{fill:#4a3d5c;stroke:rgba(248,244,255,.85)}'
     f'.c{{font-size:{fs(14)}px;font-style:italic;fill:#123048;stroke:rgba(225,240,250,.8);stroke-width:{fs(3.5)}px}}'
     f'.lm{{font-size:{fs(15)}px;font-style:italic;font-weight:bold;letter-spacing:{fs(1)}px;fill:#5a1e14;stroke:rgba(250,240,225,.85);stroke-width:{fs(4)}px}}'
     f'.o{{font-size:{fs(30)}px;font-style:italic;letter-spacing:{fs(12)}px;fill:rgba(210,228,245,.75)}}</style>']
for l in labels:
    name = html.escape(l["name"]); x, y, anc = l["x"], l["y"], l["anchor"]
    if l["kind"] == "region":
        cls_ = "r" + (" rs" if l["fam"] == "snow" else " rp" if l["fam"] == "pale" else "")
        o.append(f'<text class="{cls_}" x="{x:.0f}" y="{y:.0f}" text-anchor="{anc}">{name}</text>')
    elif l["kind"] == "landmark":
        o.append(f'<text class="lm" x="{x:.0f}" y="{y:.0f}" text-anchor="{anc}">{name}</text>')
    elif l["kind"] == "ocean":
        o.append(f'<text class="o" x="{x:.0f}" y="{y:.0f}" text-anchor="{anc}">{name.upper()}</text>')
    else:
        o.append(f'<circle cx="{l["mx"]:.0f}" cy="{l["my"]:.0f}" r="{fs(4)}" fill="none" stroke="#123048" stroke-width="{fs(2)}"/>')
        o.append(f'<text class="c" x="{x:.0f}" y="{y:.0f}" text-anchor="{anc}">{name}</text>')
o.append('</svg>')
open(os.path.join(OUTDIR, "world_labeled.svg"), "w", encoding="utf-8").write("\n".join(o))
json.dump(REPORT, open(os.path.join(OUTDIR, "report.json"), "w"), indent=1)
