"""Joins a map's east and west edges while keeping its landmarks.

    python stitch_wrap.py <seed folder> <same seed rendered with wrap_noise=true> <out folder>

The wrapped render runs on across the east-west seam, but wrapping shifts features
all over the map. This keeps the first map everywhere except a strip at each edge,
where it switches to the wrapped one. The switch follows a cut found per strip
(top to bottom, dynamic programming, as in image quilting) through the places
where the two maps already agree, so coasts don't double up. Fields and picture
are cut along the same line; export_game.py then runs on the out folder.
"""
import json
import os
import shutil
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from export_game import read_png_rgb, write_png  # noqa: E402

BAND = 0.12     # share of the width each strip may reach into
KEEP = 0.02     # share at each strip's outer edge that must come from the wrapped map
FEATHER = 3     # pixels the cut is softened over


def cut_path(cost):
    """Cheapest top-to-bottom path through `cost` (rows x cols), moving at most one column a row."""
    h, w = cost.shape
    acc = cost.copy()
    back = np.zeros((h, w), np.int8)
    for y in range(1, h):
        prev = acc[y - 1]
        left = np.concatenate([[np.inf], prev[:-1]])
        right = np.concatenate([prev[1:], [np.inf]])
        choice = np.stack([left, prev, right])
        k = np.argmin(choice, 0)
        acc[y] += choice[k, np.arange(w)]
        back[y] = k - 1
    path = np.zeros(h, np.int64)
    path[-1] = int(np.argmin(acc[-1]))
    for y in range(h - 1, 0, -1):
        path[y - 1] = path[y] + back[y, path[y]]
    return path


def soften(m, r):
    """Box blur, r pixels, both axes (edge padded)."""
    for axis in (0, 1):
        pad = [(0, 0), (0, 0)]
        pad[axis] = (r + 1, r)
        p = np.pad(m, pad, mode="edge")
        c = np.cumsum(p, axis=axis)
        m = (np.take(c, range(2 * r + 1, c.shape[axis]), axis=axis) - np.take(c, range(0, c.shape[axis] - 2 * r - 1), axis=axis)) / (2 * r + 1)
    return m


def main():
    src, wrapped, out = sys.argv[1:4]
    A = dict(np.load(os.path.join(src, "fields.npz")))
    B = dict(np.load(os.path.join(wrapped, "fields.npz")))
    H, W = A["relief"].shape
    assert B["relief"].shape == (H, W), "renders differ in size"
    assert list(A["keys"]) == list(B["keys"]), "biome keys differ"

    # Where the two maps disagree: height, land vs sea, lakes, biome.
    def ground(F):
        return np.where(F["sea"], -F["depth"] * 0.5, np.maximum(F["relief"], 0.0))
    cost = np.abs(ground(A) - ground(B)) * 4.0
    cost += 3.0 * (A["sea"] != B["sea"]) + 1.5 * (A["lake"] != B["lake"]) + 0.5 * (A["cls"] != B["cls"])
    cost += 0.05 * np.abs(A["river"] - B["river"])
    cost += 0.02     # a little for length, so the cut doesn't wander for nothing

    band = int(W * BAND)
    keep = int(W * KEEP)
    take_b = np.zeros((H, W), np.float64)
    # East strip: the cut sits in [W - band, W - keep); east of it comes from B.
    e0 = W - band
    pe = cut_path(cost[:, e0:W - keep]) + e0
    # West strip: the cut sits in [keep, band); west of it comes from B.
    pw = cut_path(cost[:, keep:band]) + keep
    cols = np.arange(W)[None, :]
    take_b[(cols >= pe[:, None])] = 1.0
    take_b[(cols < pw[:, None])] = 1.0
    t = soften(take_b, FEATHER)

    print(f"cut cost east {cost[np.arange(H), pe].mean():.3f}  west {cost[np.arange(H), pw].mean():.3f}"
          f"  (strip average {cost[:, e0:].mean():.3f})")
    print(f"east cut at columns {pe.min()}-{pe.max()}, west {pw.min()}-{pw.max()} of {W}")

    O = {}
    pick = t > 0.5
    for k, a in A.items():
        if k == "keys":
            O[k] = a
        elif a.dtype == bool or np.issubdtype(a.dtype, np.integer):
            O[k] = np.where(pick, B[k], a)
        else:
            O[k] = (a * (1 - t) + B[k] * t).astype(a.dtype)
    # lake surface heights belong with the lake they came from
    O["lake_level"] = np.where(pick, B["lake_level"], A["lake_level"]).astype(A["lake_level"].dtype)

    os.makedirs(out, exist_ok=True)
    np.savez_compressed(os.path.join(out, "fields.npz"), **O)
    pa = read_png_rgb(os.path.join(src, "world_game.png")).astype(np.float64)
    pb = read_png_rgb(os.path.join(wrapped, "world_game.png")).astype(np.float64)
    if pa.shape[:2] != (H, W):   # picture at another scale: scale the blend to it
        ys = (np.arange(pa.shape[0]) * H // pa.shape[0])
        xs = (np.arange(pa.shape[1]) * W // pa.shape[1])
        tp = t[ys][:, xs]
    else:
        tp = t
    pic = pa * (1 - tp[..., None]) + pb * tp[..., None]
    write_png(os.path.join(out, "world_game.png"), np.ascontiguousarray(np.clip(pic, 0, 255).astype(np.uint8)))
    for name in ("labels.json", "settings_used.json", "report.json"):
        if os.path.exists(os.path.join(src, name)):
            shutil.copy(os.path.join(src, name), os.path.join(out, name))
    sea = O["sea"]
    print(f"sea agreement across the seam: {(sea[:, 0] == sea[:, -1]).mean():.4f}"
          f"  (south half {(sea[H // 2:, 0] == sea[H // 2:, -1]).mean():.4f})")
    print(f"unchanged from {os.path.basename(os.path.normpath(src))}: {(t == 0).mean() * 100:.1f}% of the map")
    json.dump({"source": src, "wrapped": wrapped, "band": BAND}, open(os.path.join(out, "stitch.json"), "w"))


if __name__ == "__main__":
    main()
