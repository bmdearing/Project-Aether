"""Looks for water where none belongs in the exported world: reads data/world/ exactly as the game does
(smoothed ground plus detail noise, bilinear water) on a grid of STEP points per map pixel, and lists every
patch of water that is not joined to a river, a lake or the sea. Holdings' levelled ground is not included.
  python tools/worldmap/check_water.py [data folder]
"""
import json
import os
import sys
import zlib
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from water import _bspline, _roll

DETAIL = [(400.0, 18.0), (128.0, 6.0), (48.0, 3.0), (16.0, 1.0), (5.0, 0.25)]   # WorldData.DETAIL
STEP = 4


def load(folder):
    meta = json.load(open(os.path.join(folder, "world.json")))
    H, W = meta["height"], meta["width"]
    read = lambda f, t: np.frombuffer(zlib.decompress(open(os.path.join(folder, f), "rb").read()), t)
    return (read("height.bin", "<f2").reshape(H, W).astype(np.float32), read("water.bin", "<f2").reshape(H, W).astype(np.float32),
            read("surface.bin", "u1").reshape(H, W, 4))


def _hash(x, y):
    m = 0xFFFFFFFF
    h = (x * 374761393 + y * 668265263) & m
    h = ((h ^ (h >> 13)) * 1274126177) & m
    return (h ^ (h >> 16)) / 4294967295.0


def noise(x, z):
    n = np.zeros(len(x))
    for wave, tall in DETAIL:
        u, v = x / wave, z / wave
        i, j = np.floor(u).astype(np.int64), np.floor(v).astype(np.int64)
        f, g = u - i, v - j
        f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
        a = _hash(i, j) * (1 - f) + _hash(i + 1, j) * f
        b = _hash(i, j + 1) * (1 - f) + _hash(i + 1, j + 1) * f
        n += ((a * (1 - g) + b * g) * 2 - 1) * tall
    return n


def depths(h, w, surface):
    """Every wet point of STEP x STEP per pixel: y, x (in steps), depth, level."""
    det = surface[..., 2].astype(np.float32) / 255
    with ThreadPoolExecutor(STEP) as pool:
        out = [p for row in pool.map(lambda jy: _row(h, w, det, jy), range(STEP)) for p in row]
    return [np.concatenate(p) for p in zip(*out)]


def _row(h, w, det, jy):
    H, W = h.shape
    out = []
    ty = jy / STEP
    c = _bspline(np.array(ty)).astype(np.float32)
    P = sum(c[j] * _roll(h, 0, j - 1) for j in range(4))
    wy, dy = (a * (1 - ty) + _roll(a, 0, 1) * ty for a in (w, det))
    for jx in range(STEP):
        tx = jx / STEP
        a = _bspline(np.array(tx)).astype(np.float32)
        G = sum(a[k] * _roll(P, k - 1, 0) for k in range(4))
        Q = np.maximum(wy * (1 - tx) + _roll(wy, 1, 0) * tx, 0)
        A = dy * (1 - tx) + _roll(dy, 1, 0) * tx
        y, x = np.nonzero(Q > G - 28.25 * A)
        d, q, amp = (Q - G)[y, x].astype(float), Q[y, x], A[y, x]
        on = np.flatnonzero(amp > 0)
        d[on] -= noise((x[on] + tx + 0.5 - W / 2) * 32.0, (y[on] + ty + 0.5 - H / 2) * 32.0) * amp[on]
        k = d > 0.02
        out.append((y[k] * STEP + jy, x[k] * STEP + jx, d[k], q[k]))
    return out


def patches(y, x, shape):
    """Joined patches of the points (union by row runs): a patch number per point."""
    H, W = shape
    grid = np.zeros((H, W), bool)
    grid[y, x] = True
    edge = np.diff(np.concatenate([np.zeros((H, 1), bool), grid, np.zeros((H, 1), bool)], 1).astype(np.int8), axis=1)
    ry, a = np.nonzero(edge == 1)
    b = np.nonzero(edge == -1)[1]
    parent = list(range(len(a)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    rows = np.searchsorted(ry, np.arange(H + 1))
    al, bl = a.tolist(), b.tolist()
    for r in range(H):
        i, n = rows[r], rows[r + 1]
        if i < n and al[i] == 0 and bl[n - 1] == W:
            parent[root(n - 1)] = root(i)      # the map wraps east-west
        if r + 1 == H:
            break
        j, m = n, rows[r + 2]
        while i < n and j < m:
            if al[i] <= bl[j] and al[j] <= bl[i]:
                parent[root(i)] = root(j)
            if bl[i] < bl[j]:
                i += 1
            else:
                j += 1
    run = np.searchsorted(a + ry * (W + 1), x + y * (W + 1), "right") - 1
    return np.array([root(i) for i in range(len(a))])[run]


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    folder = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "..", "data", "world")
    h, w, surface = load(folder)
    H, W = h.shape
    y, x, d, q = depths(h, w, surface)
    n = np.unique(patches(y, x, (H * STEP, W * STEP)), return_inverse=True)[1]
    size = np.bincount(n)
    # rivers are marked in the surface map; sea and lakes are simply big
    py, px = np.minimum((y + STEP // 2) // STEP, H - 1), ((x + STEP // 2) // STEP) % W
    river = np.bincount(n, (surface[py, px, 3] > 0) & (q > 0.05)) / size
    bad = (river < 0.25) & (size < 40 * STEP * STEP)
    deep = np.zeros(len(size))
    np.maximum.at(deep, n, d)
    first = np.full(len(size), len(n))
    np.minimum.at(first, n, np.arange(len(n)))
    cell = (32.0 / STEP) ** 2
    print(f"stray patches: {bad.sum()}, {size[bad].sum() * cell / 1e4:.0f} ha, deeper than 0.3 m: {(bad & (deep > 0.3)).sum()}")
    worst = [i for i in np.argsort(-size * deep) if bad[i]][:25]
    print("worst (map pixel x, y, square metres, deepest):", [(int(px[first[i]]), int(py[first[i]]), int(size[i] * cell), round(float(deep[i]), 1)) for i in worst])
    return (bad & (deep > 0.3)).sum()


if __name__ == "__main__":
    main()
