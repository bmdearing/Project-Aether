"""Tileable textures for the regional houses (tools/blender/build_houses.py). Original, code-painted.

Run headless:  blender -b --factory-startup --python tools/blender/house_textures.py -- [name ...]
Writes assets/textures/building_kit/<name>_{albedo,normal,orm}.png and assets/materials/building/<name>.tres.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from prop_textures import *  # noqa: E402,F403


def stucco():
    """Hand-trowelled plaster, near white so the mesh colours it; cracks and a few bare patches."""
    f = fbm(5, 5, 501, 5)
    fine = fbm(50, 50, 511, 2)
    trowel = fbm(4, 14, 521, 4)
    crack = step(0.955, 1.0, 1 - np.abs(fbm(5, 5, 531, 5) * 2 - 1)) * step(0.5, 0.7, noise(4, 4, 541))
    bare = step(0.69, 0.73, fbm(6, 6, 551, 5) + (fine - 0.5) * 0.08)
    g = 0.72 + 0.22 * f + 0.10 * (trowel - 0.5) + 0.06 * (fine - 0.5)
    col = np.stack([g, g * 0.985, g * 0.95], -1)
    col = mix(col, np.array((0.50, 0.40, 0.31)) * (0.7 + 0.6 * fine)[..., None], bare * 0.8)
    col = col * (1 - 0.5 * crack)[..., None]
    return soot(col, 561, 0.22), trowel * 0.9 + fine * 0.25 - bare * 0.35 - crack * 0.4, 2.2, 1 - 0.4 * crack, 0.93, 0


def claytile():
    """Barrel tiles: half-round clay in columns, laid in overlapping courses up the slope."""
    cols, rows = 8, 6
    u, v = X * cols, Y * rows
    c, r = np.floor(u).astype(int) % cols, np.floor(v).astype(int) % rows
    rand = np.random.default_rng(601).random((rows, cols, 4))[r, c]
    fx, fy = u - np.floor(u), v - np.floor(v)
    d = np.abs(fx - 0.5) * 2
    barrel = np.sqrt(np.clip(1 - (d / 0.80) ** 2, 0, 1))
    lip = step(0.0, 0.10, fy + (rand[..., 0] - 0.5) * 0.10)
    f = fbm(16, 16, 611, 4)
    col = mix((0.50, 0.20, 0.115), (0.70, 0.34, 0.19), rand[..., 1])
    col = mix(col, (0.36, 0.16, 0.11), (rand[..., 2] > 0.80) * 0.7)
    col = mix(col, (0.76, 0.50, 0.32), (rand[..., 3] > 0.88) * 0.6) * (0.65 + 0.65 * f)[..., None]
    lichen = step(0.64, 0.74, fbm(9, 9, 621, 4))
    col = mix(col, (0.42, 0.40, 0.28), lichen * 0.45)
    shade = (0.30 + 0.70 * barrel) * (0.45 + 0.55 * lip) * (1.08 - 0.22 * fy)
    return col * shade[..., None], barrel * 2.6 + (1 - fy) * 0.9 * lip + f * 0.15, 3.2, 0.35 + 0.65 * barrel * lip, 0.86, 0


def shingle():
    """Split wood shingles, tarred and silvered."""
    v, ex, ey, fx, fy = cells(12, 9, 631)
    ragged = (v[..., 1] - 0.5) * 0.22
    edge = step(0.0, 0.10, fy + ragged - 0.06)
    side = step(0.0015, 0.005, ex)
    grain = fbm(70, 5, 641, 3)
    col = mix((0.15, 0.115, 0.095), (0.33, 0.265, 0.21), v[..., 0] * 0.6 + grain * 0.4)
    col = mix(col, (0.34, 0.33, 0.31), (v[..., 2] > 0.75) * 0.5) * (0.6 + 0.75 * grain)[..., None]
    moss = step(0.62, 0.74, fbm(7, 7, 651, 5))
    col = mix(col, (0.20, 0.24, 0.12), moss * 0.55)
    col = col * (0.3 + 0.7 * edge * side)[..., None] * (1.12 - 0.3 * fy)[..., None]
    return col, (1 - fy) * edge * side + grain * 0.3 + v[..., 3] * 0.2, 3.4, 0.4 + 0.6 * edge * side, 0.93, 0


def thatch():
    """Bundled palm and reed, combed down the slope in thick courses."""
    rows = 4
    fy = Y * rows % 1
    ragged = (noise(90, rows, 661) - 0.5) * 0.35 + (noise(30, rows, 662) - 0.5) * 0.2
    edge = step(0.0, 0.16, fy + ragged - 0.12)
    s = fbm(90, 4, 671, 3)
    wide = fbm(20, 3, 681, 3)
    col = mix((0.30, 0.215, 0.12), (0.68, 0.54, 0.33), s * 0.7 + wide * 0.3) * (0.7 + 0.5 * s)[..., None]
    col = col * (0.32 + 0.68 * edge)[..., None] * (1.1 - 0.28 * fy)[..., None]
    return soot(col, 691, 0.3), (1 - fy) * edge * 1.3 + s * 0.9, 3.4, 0.4 + 0.6 * edge, 0.97, 0


def bone():
    """Weathered bone, grain up the tile."""
    f = fbm(8, 8, 701, 5)
    g = fbm(50, 4, 711, 3)
    pit = step(0.66, 0.8, fbm(30, 30, 721, 2))
    col = mix((0.52, 0.46, 0.36), (0.86, 0.80, 0.68), f * 0.6 + g * 0.4) * (1 - 0.35 * pit)[..., None]
    return soot(col, 731, 0.35), g * 0.5 + f * 0.6 - pit * 0.5, 2.2, 1 - 0.4 * pit, 0.8, 0


def setts():
    """Granite setts in courses, worn round, grit and damp between them. For streets, seen from above."""
    v, ex, ey, _, _ = cells(9, 13, 801)
    e = np.minimum(ex, ey) + (fbm(14, 14, 811) - 0.5) * 0.012
    dome = step(0.002, 0.030, e)
    f = fbm(12, 12, 821, 5)
    fine = fbm(60, 60, 831, 2)
    col = mix((0.23, 0.225, 0.23), (0.42, 0.395, 0.365), v[..., 0])
    col = mix(col, (0.36, 0.25, 0.20), (v[..., 1] > 0.86) * 0.6) * (0.6 + 0.5 * f + 0.25 * fine)[..., None]
    col = mix(np.array((0.13, 0.115, 0.095)) * (0.7 + 0.5 * fine)[..., None], col, step(0.15, 0.6, dome))
    return soot(col, 841, 0.25), dome * (0.9 + 0.35 * v[..., 2]) + fine * 0.15, 4.0, 0.4 + 0.6 * dome, 0.86 - 0.12 * dome, 0


def flags():
    """Riven paving flags, big and flat, narrow joints with dirt in them. For pavements, seen from above."""
    v, ex, ey, _, _ = cells(5, 7, 901)
    e = np.minimum(ex, ey) + (fbm(18, 18, 911) - 0.5) * 0.006
    flat = step(0.001, 0.009, e)
    f = fbm(7, 7, 921, 5)
    fine = fbm(70, 70, 931, 2)
    col = mix((0.37, 0.355, 0.33), (0.52, 0.49, 0.44), v[..., 0]) * (0.72 + 0.35 * f + 0.2 * fine)[..., None]
    col = mix(np.array((0.16, 0.145, 0.12)) * (0.7 + 0.5 * fine)[..., None], col, flat)
    return soot(col, 941, 0.3), flat * (0.8 + 0.25 * v[..., 2]) + f * 0.35 + fine * 0.12, 2.6, 0.5 + 0.5 * flat, 0.9 - 0.06 * flat, 0


if __name__ == "__main__":
    todo = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in (stucco, claytile, shingle, thatch, bone, setts, flags):
        if not todo or fn.__name__ in todo:
            paint(fn)
