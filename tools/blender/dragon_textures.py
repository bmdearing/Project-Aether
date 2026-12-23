"""Tileable hides for the dragons (tools/blender/build_dragons.py), pale so the mesh colours them. Original, code-painted.

Run headless:  blender -b --factory-startup --python tools/blender/dragon_textures.py -- [name ...]
Up the tile (v) runs from the tail toward the head: scales point down it.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from prop_textures import *  # noqa: E402,F403


def dragonscale():
    """Overlapping keeled scales, each tip lying on the row below."""
    cols, rows, over = 8, 10, 0.75
    u, v = X * cols, Y * rows
    r = np.floor(v).astype(int)
    d = 1 - (v - r)                       # 0 at the row's head end
    rand = np.random.default_rng(801).random((rows, cols, 3))

    def lay(row):
        s = u + 0.5 * (row % 2)
        c = np.floor(s).astype(int) % cols
        return s - np.floor(s) - 0.5, rand[row % rows, c]
    dx0, own = lay(r)
    dx1, top = lay(r + 1)
    half = 0.5 * np.sqrt(np.clip(1 - (d / over) ** 2, 0, 1))
    on = np.abs(dx1) < half
    edge = np.where(on, 1.0, np.clip((np.abs(dx1) - half) / 0.10, 0, 1) * np.where(d < over + 0.12, 1, 1))
    rim = np.where(on, np.clip((half - np.abs(dx1)) / 0.09, 0, 1), 1.0)
    along = np.where(on, (1 + d) / (1 + over), d / (1 + over))
    dx = np.where(on, dx1, dx0)
    pick = np.where(on[..., None], top, own)
    keel = np.clip(1 - np.abs(dx) / 0.09, 0, 1) * step(0.15, 0.5, along)
    dome = np.sqrt(np.clip(1 - (dx * 1.75) ** 2, 0, 1))
    fine = fbm(60, 60, 811, 2)
    g = 0.60 + 0.19 * pick[..., 0] + 0.16 * along + 0.10 * keel + 0.12 * (fine - 0.5)
    col = np.stack([g * 1.02, g, g * 0.96], -1) * (0.28 + 0.72 * edge)[..., None]
    col = mix(col, (0.86, 0.83, 0.76), (1 - rim) * on * 0.45)
    return soot(col, 821, 0.18), (dome * 0.8 + along * 1.1 + keel * 0.5) * (0.35 + 0.65 * edge) + fine * 0.1, 2.6, 0.35 + 0.65 * edge, 0.62 + 0.18 * fine - 0.1 * keel, 0


def dragonbelly():
    """Broad belly plates, one below the other across the whole tile."""
    rows = 5
    v = Y * rows
    r = np.floor(v).astype(int) % rows
    f = v - np.floor(v)
    rand = np.random.default_rng(831).random((rows, 2))[r]
    wave = fbm(6, 6, 841, 3)
    lip = step(0.0, 0.12, f + (wave - 0.5) * 0.10)
    wrinkle = fbm(10, 60, 851, 3)
    g = 0.56 + 0.14 * rand[..., 0] + 0.18 * (1 - f) + 0.20 * (wrinkle - 0.5)
    col = np.stack([g * 1.04, g, g * 0.90], -1) * (0.35 + 0.65 * lip)[..., None]
    return soot(col, 861, 0.2), (1 - f) * 1.6 * lip + wrinkle * 0.4, 2.4, 0.4 + 0.6 * lip, 0.7, 0


def dragonwing():
    """Wing skin: veins branching out of a leathery membrane."""
    wide = fbm(4, 4, 871, 5)
    fine = fbm(40, 40, 881, 3)
    vein = np.clip(step(0.90, 0.985, 1 - np.abs(fbm(5, 3, 891, 4) * 2 - 1)) + 0.5 * step(0.92, 0.99, 1 - np.abs(fbm(13, 9, 901, 3) * 2 - 1)), 0, 1)
    g = 0.48 + 0.34 * wide + 0.12 * (fine - 0.5)
    col = np.stack([g * 1.03, g * 0.98, g * 0.95], -1) * (1 - 0.42 * vein)[..., None]
    return soot(col, 911, 0.2), vein * 0.9 + fine * 0.3 + wide * 0.5, 2.0, 1 - 0.25 * vein, 0.74, 0


if __name__ == "__main__":
    todo = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in (dragonscale, dragonbelly, dragonwing):
        if not todo or fn.__name__ in todo:
            paint(fn)
