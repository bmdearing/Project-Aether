"""Rivers and lakes of the Campaign world, cut into the exported ground (export_game.py calls build()).

The generator only gives a blocky river mask and a rough lake mask. Here:
1. The mask is traced into channels: a tree of smooth lines from every spring down to the sea.
2. Every point gets a water level that never rises downstream, close to the banks beside it. Lakes
   take one level each, the lowest their channels and shores allow.
3. The ground is shaped to hold that water: a bed below the level, banks above it, and hillsides
   eased where the channel cuts into them.
4. The game smooths heights with a B-spline (WorldData.base_at), which fills narrow beds back in.
   So the smoothed ground is measured along every channel and shore, and corrected until it holds.

Units: map pixels across, metres up. Pixel (x, y) has its centre at x, y here.
"""
import heapq
import numpy as np

HALF_WIDTH = (0.62, 1.7)   # channel half width in map pixels: smallest stream, widest trunk
DEPTH = (0.75, 1.2)        # water depth mid-channel: you wade rivers, so below CampaignWorld.WADE_DEPTH
CUT_SHARE = 0.7            # how far a bump across a river is cut (the rest: the water stands higher before it)
MIN_CHANNEL = 5            # shorter side branches are dropped
MEANDER = 0.55             # how far a channel strays from the mask's middle
FALL = (2.0, 14.0)         # metres a stream drops per map pixel at most: into a join, elsewhere
BANK_REACH = 2.6           # past the water's edge, banks stay above the water this far
EASE_REACH = 6             # past the edge, hillsides are eased down to the channel within this
LAKE_BED = (0.9, 1.7, 9.0) # depth of the first pixel, added per pixel inward, deepest
EDGE = 0.9                 # past the water's edge by more than this, nothing is wet
DETAIL_TOP = 28.5          # the most the detail noise moves the ground (sum of WorldData.DETAIL)
LOW_DIP = 20.0             # the detail noise dips this much at full strength (WorldData.DETAIL)


def _roll(a, dx, dy):
    """a at (x + dx, y + dy), wrapping east-west."""
    out = np.roll(a, -dx, 1) if dx else a
    if dy > 0:
        out = np.concatenate([out[dy:], np.repeat(out[-1:], dy, 0)])
    elif dy < 0:
        out = np.concatenate([np.repeat(out[:1], -dy, 0), out[:dy]])
    return out


def _grow(mask, r=1):
    out = mask.copy()
    for _ in range(r):
        o = out.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                o |= _roll(out, dx, dy)
        out = o
    return out


def _bspline(t):
    return np.stack([(1 - t) ** 3, 3 * t ** 3 - 6 * t * t + 4, -3 * t ** 3 + 3 * t * t + 3 * t + 1, t ** 3], -1) / 6


class Samples:
    """Points on the smoothed ground: reads it, and pushes the height map to move it.
    linear: the same for the water map, which the game reads bilinearly."""
    def __init__(self, x, y, shape, linear=False):
        H, W = shape
        ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
        if linear:
            none = np.zeros(len(x))
            wx = np.stack([none, 1 - (x - ix), x - ix, none], -1)
            wy = np.stack([none, 1 - (y - iy), y - iy, none], -1)
        else:
            wx, wy = _bspline(x - ix), _bspline(y - iy)
        k = np.arange(-1, 3)
        xs = (ix[:, None] + k) % W
        ys = np.clip(iy[:, None] + k, 0, H - 1)
        at = (ys[:, :, None] * W + xs[:, None, :]).reshape(len(x), 16)
        # only the pixels these points touch, numbered 0..n: a push need not walk the whole map
        self.px, at = np.unique(at, return_inverse=True)
        self.at = at.reshape(len(x), 16)
        self.w = (wy[:, :, None] * wx[:, None, :]).reshape(len(x), 16)

    def read(self, h):
        return (h.ravel()[self.px][self.at] * self.w).sum(1)

    def push(self, h, by, free=None):
        """Moves the ground at each point by about `by` metres (0 = leave it)."""
        on = np.abs(by) > 1e-4
        if not on.any():
            return
        at, w = self.at[on], self.w[on]
        share = w / (w * w).sum(1, keepdims=True) * by[on][:, None]
        total = np.bincount(at.ravel(), (share * w).ravel(), len(self.px))
        weight = np.bincount(at.ravel(), w.ravel(), len(self.px))
        step = total / np.maximum(weight, 1e-6)
        if free is not None:
            step *= free.ravel()[self.px]
        h.reshape(-1)[self.px] += step


def _bilinear(a, x, y):
    H, W = a.shape
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    tx, ty = x - ix, y - iy
    y0, y1 = np.clip(iy, 0, H - 1), np.clip(iy + 1, 0, H - 1)
    return ((a[y0, ix % W] * (1 - tx) + a[y0, (ix + 1) % W] * tx) * (1 - ty)
            + (a[y1, ix % W] * (1 - tx) + a[y1, (ix + 1) % W] * tx) * ty)


def _components(mask):
    H, W = mask.shape
    label = np.zeros(mask.shape, np.int32)
    out = []
    for y, x in zip(*np.nonzero(mask)):
        if label[y, x]:
            continue
        out.append([])
        label[y, x] = len(out)
        todo = [(y, x)]
        while todo:
            cy, cx = todo.pop()
            out[-1].append((cy, cx))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, (cx + dx) % W
                    if 0 <= ny < H and mask[ny, nx] and not label[ny, nx]:
                        label[ny, nx] = len(out)
                        todo.append((ny, nx))
    return label, out


NEAR = [(dy, dx, float(np.hypot(dx, dy))) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy]


def _route(mask, river, sea, ground):
    """Every mask pixel's next pixel downstream, and its distance from the outlet."""
    H, W = mask.shape
    dist, down, heap = {}, {}, []
    rv = river
    ys, xs = np.nonzero(mask & _grow(sea))
    for y, x in zip(ys.tolist(), xs.tolist()):
        best = min(((d, (y + dy, (x + dx) % W)) for dy, dx, d in NEAR
                    if 0 <= y + dy < H and sea[y + dy, (x + dx) % W]), default=None)
        if best:
            dist[(y, x)] = 0.0
            down[(y, x)] = best[1]
            heapq.heappush(heap, (0.0, y, x))
    # water that never reaches the sea ends at its lowest spot
    rest = sorted(zip(ground[mask].tolist(), *(a.tolist() for a in np.nonzero(mask))))
    at = 0
    while True:
        while heap:
            c, y, x = heapq.heappop(heap)
            if c > dist[(y, x)]:
                continue
            for dy, dx, d in NEAR:
                ny, nx = y + dy, (x + dx) % W
                if not (0 <= ny < H) or not mask[ny, nx]:
                    continue
                # upstream the river gets smaller and the land higher
                nc = c + d * (1.0 + 4.0 * max(0.0, float(rv[ny, nx] - rv[y, x])) + 0.05 * max(0.0, float(ground[y, x] - ground[ny, nx])))
                if nc < dist.get((ny, nx), 1e18):
                    dist[(ny, nx)] = nc
                    down[(ny, nx)] = (y, x)
                    heapq.heappush(heap, (nc, ny, nx))
        while at < len(rest) and rest[at][1:] in dist:
            at += 1
        if at == len(rest):
            return dist, down
        spot = rest[at][1:]
        dist[spot] = 0.0
        down[spot] = None
        heapq.heappush(heap, (0.0, *spot))


def _channels(dist, down, shape):
    """The tree cut into channels, longest first: lists of pixels from the spring to where it joins."""
    H, W = shape
    covered = np.zeros(shape, bool)
    owner = {}
    out = []
    for spot in sorted(dist, key=lambda s: -dist[s]):
        if covered[spot]:
            continue
        run, p = [spot], down[spot]
        while p is not None and p not in owner and p in down:
            run.append(p)
            p = down[p]
        if p is not None:
            run.append(p)      # the pixel it joins, or the sea's first
        if len(run) < MIN_CHANNEL:
            continue
        for q in run[:-1]:
            owner[q] = len(out)
            for dy in range(-2, 3):
                for dx in range(-2, 3):
                    if 0 <= q[0] + dy < H:
                        covered[q[0] + dy, (q[1] + dx) % W] = True
        out.append(run)
    return out


def _wander(n, seed):
    """Slow noise along a channel, -1..1."""
    rng = np.random.default_rng(seed)
    knots = rng.uniform(-1, 1, n // 5 + 4)
    t = np.arange(n) / 5.0
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    return knots[i] * (1 - f) + knots[i + 1] * f


def build(ground, sea, river, lakes, detail):
    """ground (metres), sea and lakes (masks), river (0-1), detail (noise strength 0-1).
    Returns ground, water, detail and the river share 0-1 with the water cut in."""
    H, W = ground.shape
    raw = ground.astype(np.float64)
    h = raw.copy()
    lakes = lakes & ~sea
    label, comps = _components(lakes)
    mask = ((river > 0) & ~sea) | lakes
    dist, down = _route(mask, river, sea, raw)
    runs = _channels(dist, down, (H, W))

    # ---- one table of points: smoothed place, size, and the next point downstream
    first, px, py, size, nxt, lake_of, chain = {}, [], [], [], [], [], []
    for c, run in enumerate(runs):
        n = len(run)
        y = np.array([q[0] for q in run], float)
        x = np.array([q[1] for q in run], float)
        x[1:] = x[0] + np.cumsum((np.diff(x) + W / 2) % W - W / 2)
        ends_in = first.get(run[-1])
        # stray sideways, less in the hills and near both ends
        tx, ty = np.gradient(x), np.gradient(y)
        ln = np.maximum(np.hypot(tx, ty), 1e-6)
        hold = np.clip(np.minimum(np.arange(n), n - 1 - np.arange(n)) / 4.0, 0, 1)
        off = _wander(n, 1000 + c) * MEANDER * hold
        x, y = x - ty / ln * off, y + tx / ln * off
        if ends_in is not None:
            x[-1] += ((px[ends_in] - x[-1]) + W / 2) % W - W / 2
            y[-1] = py[ends_in]
        for _ in range(4):
            x[1:-1] = (x[:-2] + 2 * x[1:-1] + x[2:]) / 4
            y[1:-1] = (y[:-2] + 2 * y[1:-1] + y[2:]) / 4
        r = np.array([max(river[min(max(q[0] + j, 0), H - 1), (q[1] + i) % W] for j in (-1, 0, 1) for i in (-1, 0, 1)) for q in run])
        r = np.maximum.accumulate(r)
        if ends_in is None:
            count, tail = n, -1
        else:
            count, tail = n - 1, ends_in
        base = len(px)
        chain.append((base, base + count))
        for i in range(count):
            first[run[i]] = base + i
            px.append(x[i]); py.append(y[i]); size.append(r[i])
            nxt.append(base + i + 1 if i + 1 < count else tail)
            lake_of.append(label[run[i]])
    px, py, size = np.array(px), np.array(py), np.array(size)
    nxt, lake_of = np.array(nxt), np.array(lake_of)
    n = len(px)

    # ---- levels
    spots = [(0, 0), (.9, 0), (-.9, 0), (0, .9), (0, -.9)]
    bank = np.min([_bilinear(raw, px + a, py + b) for a, b in spots], 0) - 0.5
    ring_of = []
    lake_level = np.zeros(len(comps) + 1)
    for k, comp in enumerate(comps, 1):
        ring = {(y + dy, (x + dx) % W) for y, x in comp for dy, dx, _ in NEAR if 0 <= y + dy < H and label[y + dy, (x + dx) % W] != k}
        ring_of.append(ring)
        lake_level[k] = max(np.percentile([raw[q] for q in ring], 20) - 0.4, 0.3)
    bank = np.where(lake_of > 0, lake_level[lake_of], bank)
    at_sea = _bilinear(sea.astype(float), px, py) > 0.5
    bank = np.where(at_sea, 0.0, np.maximum(bank, 0.02))
    # points downstream first: a channel's points run spring to mouth, and it joins an earlier channel
    order = np.concatenate([np.arange(b - 1, a - 1, -1) for a, b in chain])
    low = bank.copy()
    for i in order[::-1]:
        if nxt[i] >= 0:
            low[nxt[i]] = min(low[nxt[i]], low[i])
    high = bank.copy()
    for i in order:
        if nxt[i] >= 0:
            high[i] = max(high[i], high[nxt[i]])
    level = CUT_SHARE * low + (1 - CUT_SHARE) * np.minimum(high, low + 12.0)
    for i in order:
        if nxt[i] >= 0:
            level[i] = max(level[i], level[nxt[i]])
    for k in range(1, len(comps) + 1):
        on = lake_of == k
        if on.any():
            lake_level[k] = level[on].min()
    lake_level = np.floor(lake_level * 4) / 4 + 0.0     # survives the 16-bit maps without a slope
    level = np.where(lake_of > 0, lake_level[lake_of], level)
    for i in order:
        if nxt[i] >= 0 and lake_of[i] == 0:
            level[i] = max(level[i], level[nxt[i]])
    # A side stream cuts down to meet the river it joins, and none falls steeper than FALL.
    for a, b in chain:
        joins = nxt[b - 1] >= 0
        for i in range(b - 1, a - 1, -1):
            if nxt[i] >= 0 and lake_of[i] == 0:
                level[i] = min(level[i], level[nxt[i]] + (FALL[0] if joins and b - i <= 4 else FALL[1]))
    level[at_sea] = 0.0

    # ---- fine points along the channels
    S = 5
    j = np.where(nxt >= 0, nxt, np.arange(n))
    t = (np.arange(S) / S)[None, :]
    jx = px[:, None] + ((px[j] - px + W / 2) % W - W / 2)[:, None] * t
    jy = py[:, None] + (py[j] - py)[:, None] * t
    lv = level[:, None] * (1 - t) + level[j][:, None] * t
    sz = size[:, None] * (1 - t) + size[j][:, None] * t
    dirx, diry = ((px[j] - px + W / 2) % W - W / 2), (py[j] - py)
    ln = np.maximum(np.hypot(dirx, diry), 1e-6)
    dirx, diry = np.repeat(dirx / ln, S), np.repeat(diry / ln, S)
    dry = np.repeat(~at_sea & (lake_of == 0), S)
    fx, fy, fl, fs = jx.ravel(), jy.ravel(), lv.ravel(), sz.ravel()
    half = HALF_WIDTH[0] + (HALF_WIDTH[1] - HALF_WIDTH[0]) * fs ** 1.2
    deep = DEPTH[0] + (DEPTH[1] - DEPTH[0]) * fs

    # ---- distance past the water's edge, and whose water it is
    R = int(np.ceil(HALF_WIDTH[1])) + EASE_REACH
    past = np.full((H, W), 99.0)
    whose = np.zeros((H, W), np.int32)
    for i in np.flatnonzero(np.repeat(lake_of == 0, S)):
        cx, cy = int(round(fx[i])), int(round(fy[i]))
        ys = np.arange(max(cy - R, 0), min(cy + R + 1, H))
        xs = np.arange(cx - R, cx + R + 1)
        d = np.hypot(xs[None, :] - fx[i], ys[:, None] - fy[i]) - half[i]
        if xs[0] < 0 or xs[-1] >= W:
            box = np.ix_(ys, xs % W)
            old = past[box]
            w = d < old
            past[box] = np.where(w, d, old)
            whose[box] = np.where(w, i, whose[box])
        else:
            box = (slice(ys[0], ys[-1] + 1), slice(xs[0], xs[-1] + 1))
            w = d < past[box]
            past[box][w] = d[w]
            whose[box][w] = i
    near = past < EASE_REACH
    lvl = np.where(near, fl[whose], -1e4)

    # ---- lakes: pixels in from the shore (negative), out from it (positive)
    lake_past = np.full((H, W), 99.0)
    lake_lvl = np.full((H, W), -1e4)
    own = label.copy()
    lake_lvl = np.where(label > 0, lake_level[label], lake_lvl)
    lake_past[label > 0] = 0
    grown = label > 0
    for k in range(1, EASE_REACH):
        more = grown.copy()
        for dy, dx, _ in NEAR:
            src = _roll(own, dx, dy)
            take = (own == 0) & (src > 0)
            own = np.where(take, src, own)
            more |= take
        fresh = more & ~grown
        lake_past[fresh] = k - 0.5
        lake_lvl[fresh] = lake_level[own[fresh]]
        grown = more
    inner = label > 0
    k = 0
    while inner.any():
        lake_past[inner] = -(k + 0.5)
        shore = _grow(~inner)
        inner = inner & ~shore
        k += 1

    # ---- the target ground
    ease = lambda p: 0.5 + 14.0 * p + 10.0 * p * p
    land = ~sea
    in_lake = label > 0
    ceil = np.minimum(np.where(near & (past > 0), lvl + ease(np.maximum(past, 0)), 1e9),
                      np.where((lake_past > 0) & (lake_past < EASE_REACH), lake_lvl + ease(np.maximum(lake_past, 0)), 1e9))
    h = np.where(land, np.minimum(h, ceil), h)
    channel = near & (past <= 0) & land & ~in_lake
    floor = np.full((H, W), -1e9)
    floor = np.where(near & (past > 0) & (past < BANK_REACH) & ~in_lake, lvl + 0.35 + 0.5 * past, floor)
    lf = (lake_past > 0) & (lake_past < BANK_REACH) & ~(near & (past < 1.4))
    floor = np.where(lf, np.maximum(floor, lake_lvl + 0.35 + 0.5 * lake_past), floor)
    h = np.where(land, np.maximum(h, floor), h)
    hw = half[whose]
    bed = lvl - deep[whose] * (1 - np.clip((past + hw) / hw, 0, 1) ** 2)
    h = np.where(channel, bed, h)
    lake_bed = lake_lvl - np.minimum(LAKE_BED[0] + LAKE_BED[1] * (-lake_past - 0.5), LAKE_BED[2])
    h = np.where(in_lake, lake_bed, h)

    # ---- hold the smoothed ground to it
    side = lambda s, a: (fx - diry * s * (half + a), fy + dirx * s * (half + a))
    mid = Samples(fx[dry], fy[dry], (H, W))
    half_mid = dry & (np.arange(len(fx)) % 2 == 0)       # every other point is plenty to push with
    pull = Samples(fx[half_mid], fy[half_mid], (H, W))
    # a bank point that lies in another channel, a lake or the sea is no bank
    banks = []
    for s in (-1, 1):
        for a in (0.55, 1.1):
            bx, by = side(s, a)
            p = _bilinear(past, bx, by)
            ok = half_mid & (p > a * 0.6) & (_bilinear(sea.astype(float), bx, by) < 0.01) & (_bilinear(in_lake.astype(float), bx, by) < 0.01)
            banks.append((Samples(bx[ok], by[ok], (H, W)), fl[ok] + 0.15 + 0.2 * a))
    ly, lx = np.nonzero(in_lake)
    lake_mid = Samples(lx.astype(float), ly.astype(float), (H, W))
    lake_top = lake_lvl[ly, lx] - 0.45
    sy, sx = np.nonzero((lake_past > 0.6) & (lake_past < BANK_REACH) & ~(near & (past < 1.6)) & land)
    shore = Samples(sx.astype(float), sy.astype(float), (H, W))
    shore_low = lake_lvl[sy, sx] + 0.3
    free = land.astype(float)
    for turn in range(100):
        for pts, need in banks:
            pts.push(h, np.maximum(need - pts.read(h), 0) * 0.8, free)
        shore.push(h, np.maximum(shore_low - shore.read(h), 0) * 0.8, free)
        lake_mid.push(h, np.minimum(lake_top - lake_mid.read(h), 0) * 0.8, free)
        g = pull.read(h)
        want = fl[half_mid] - deep[half_mid]
        # deep enough everywhere, but never past wading depth
        pull.push(h, np.where(g > want + 0.1, want + 0.1 - g, np.where(g < want - 0.05, want - 0.05 - g, 0)) * 0.9, free)

    # ---- detail noise: none in and beside water, and never enough to dip low land under the sea
    lowest = np.min([_roll(h, dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)], 0)
    wet_past = np.minimum(np.where(near, past, 99.0), lake_past)
    s = np.clip((wet_past - BANK_REACH - 0.8) / 4.0, 0, 1)
    detail = detail * s * s * (3 - 2 * s)
    detail = np.minimum(detail, np.clip((lowest - 0.6) / LOW_DIP, 0, 1))

    # ---- the water map
    # Beside a channel or lake its level, so the surface meets the bank along its contours; past the
    # banks below the lowest ground around, detail noise and all, so it never shows in a hollow.
    flat = np.where(near & (past < BANK_REACH), lvl, -1e4)
    flat = np.where((lake_past < BANK_REACH) & ~(near & (past < 1.0) & ~in_lake), lake_lvl, flat)
    around = lambda a, f: f([_roll(a, dx, dy) for dx in (-2, -1, 0, 1, 2) for dy in (-2, -1, 0, 1, 2)], 0)
    water = np.where(flat > -1e3, flat, around(h, np.min) - 2.0 - DETAIL_TOP * around(detail, np.max))
    # Steep streams: bend the map until it runs through every channel's own level.
    line = Samples(fx[half_mid], fy[half_mid], (H, W), linear=True)
    loose = (flat > -1e3) & ~in_lake & ~sea
    for turn in range(30):
        line.push(water, (fl[half_mid] - line.read(water)) * 0.7, loose.astype(float))
    # Land near the coast: just under sea level, or an ice cliff would carry the sea up its face.
    coast = sea
    for k in range(1, 4):
        more = _grow(coast)
        water = np.where(more & ~coast & (flat < -1e3), -6.0 * k, water)
        coast = more
    water = np.where(sea, 0.0, water)
    # Ground beside one stream can fall below the level of another above it, or of a lake: there the
    # water is let down, and where its pixels also carry the channel, the bank is raised instead.
    carries = np.zeros((H, W), bool)
    carries.ravel()[line.px] = True
    spare = ~carries & ~in_lake & ~sea & (lake_past > 1.0)
    firm = (land & ~in_lake & (past > 0.4)).astype(float)
    band = np.minimum(np.where(near, past, 99.0), lake_past)
    gy, gx = np.nonzero((band > -0.6) & (band < BANK_REACH + 3.0))
    sub = np.arange(4) / 4.0
    ox, oy = np.meshgrid(sub, sub)
    bx, by = (gx[:, None] + ox.ravel()).ravel(), np.minimum((gy[:, None] + oy.ravel()).ravel(), H - 1.01)
    ok = (_bilinear(band, bx, by) > EDGE) & (_bilinear(sea.astype(float), bx, by) < 0.01)
    bx, by = bx[ok], by[ok]
    for again in range(4):
        # the ground is read in slices: there are a few million points
        ground_at = np.concatenate([Samples(bx[k:k + 400000], by[k:k + 400000], (H, W)).read(h) for k in range(0, len(bx), 400000)])
        some = np.maximum(_bilinear(water, bx, by), 0.0) > ground_at - 0.6
        if not some.any():
            break
        ga, wa = Samples(bx[some], by[some], (H, W)), Samples(bx[some], by[some], (H, W), linear=True)
        for turn in range(25):
            over = np.maximum(wa.read(water), 0.0) - ga.read(h) + 0.25
            wa.push(water, -np.maximum(over, 0) * 1.0, spare.astype(float))
            if turn % 2:
                over = np.maximum(wa.read(water), 0.0) - ga.read(h) + 0.25
                ga.push(h, np.maximum(over, 0) * 0.8, firm)
                g = pull.read(h)
                pull.push(h, np.where(g > want + 0.1, want + 0.1 - g, 0) * 0.9, free)
        left = (np.maximum(wa.read(water), 0.0) - ga.read(h) > 0.02).sum()
    print(f"water beside its channel, points left of {len(bx)}: {left}")

    share = np.where(near & land & ~in_lake, np.clip(0.35 + size[whose // S], 0, 1) * np.clip(1 - past / 0.9, 0, 1), 0.0)

    g = mid.read(h)
    d = fl[dry] - g
    lakes_d = lake_lvl[ly, lx] - lake_mid.read(h)
    print(f"water: {len(runs)} channels ({n * 32 / 1000:.0f} km), {len(comps)} lakes; depth mid-channel "
          + "/".join(f"{np.percentile(d, p):.2f}" for p in (0, 1, 50, 99, 100)) + f" m, too shallow {(d < 0.3).mean() * 100:.2f}%"
          + f"; lakes too shallow {(lakes_d < 0.2).mean() * 100:.2f}%"
          + "; banks under water " + "/".join(f"{(pts.read(h) < need - 0.1).mean() * 100:.1f}%" for pts, need in banks))
    cut = raw - h
    print(f"ground cut over 5 m on {(cut > 5).sum()} px, over 20 m on {(cut > 20).sum()}; raised over 5 m on {(cut < -5).sum()}")
    return h, water, detail, share, {"x": fx, "y": fy, "level": fl, "dry": dry, "half": half, "whose": whose}
