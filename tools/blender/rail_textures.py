"""Tileable textures for the aqueduct railway (tools/blender/build_rail.py), beside the building ones. Original, code-painted.

Run headless:  blender -b --factory-startup --python tools/blender/rail_textures.py -- [name ...]
Writes assets/textures/building_kit/<name>_{albedo,normal,orm}.png and assets/materials/building/<name>.tres.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from prop_textures import *  # noqa: E402,F403


def ballast():
    """Broken stone, oily between the rails."""
    n = 26
    r = np.random.default_rng(601).random((n, n, 5))
    best, second = np.full((N, N), 9.0), np.full((N, N), 9.0)
    tone = np.zeros((N, N, 2))
    cx, cy = np.floor(X * n).astype(int), np.floor(Y * n).astype(int)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            ix, iy = cx + dx, cy + dy
            q = r[iy % n, ix % n]
            d = np.abs(X * n - ix - q[..., 0]) * (0.8 + 0.5 * q[..., 3]) + np.abs(Y * n - iy - q[..., 1]) * (0.8 + 0.5 * q[..., 4])
            near = d < best
            second = np.where(near, best, np.minimum(second, d))
            tone[near] = q[near][:, 2:4]
            best = np.where(near, d, best)
    gap = step(0.02, 0.28, second - best)
    f = fbm(6, 6, 611, 5)
    col = mix((0.25, 0.235, 0.22), (0.56, 0.53, 0.48), tone[..., 0]) * (0.75 + 0.5 * fbm(50, 50, 621, 2))[..., None]
    col = mix(col, (0.40, 0.26, 0.17), (tone[..., 1] > 0.8) * 0.5)
    col = col * (0.22 + 0.78 * gap)[..., None] * (0.7 + 0.45 * f)[..., None]
    return col, gap * 1.4 - best * 0.7 + tone[..., 0] * 0.5, 4.0, 0.4 + 0.6 * gap, 0.93, 0


def railhead():
    """Steel polished by wheels, brown at the edges of its wear."""
    s = fbm(3, 70, 631, 3)
    f = fbm(7, 7, 641, 4)
    col = np.stack([0.60 + 0.28 * s] * 3, -1) * np.array((1.0, 0.99, 0.97))
    stain = step(0.58, 0.8, f)
    col = mix(col, (0.38, 0.27, 0.2), stain * 0.6)
    return col, s * 0.25, 1.0, 1, 0.22 + 0.4 * stain, 0.95 - 0.5 * stain


def lined(size, inset, wide):
    """1 along a thin line drawn inset from the edges of size-square panels."""
    fx, fy = X % size, Y % size
    e = np.minimum(np.minimum(fx, size - fx), np.minimum(fy, size - fy))
    return e, (1 - step(wide * 0.6, wide, np.abs(e - inset)))


def coachwork():
    """Varnished oxblood carriage panels lined in gold, dusty and chipped."""
    e, line = lined(0.5, 0.045, 0.006)
    seam = step(0.002, 0.007, e)
    bead = step(0.007, 0.012, e) * (1 - step(0.016, 0.022, e))
    f = fbm(7, 7, 651, 5)
    fine = fbm(50, 50, 661, 2)
    col = mix((0.42, 0.075, 0.055), (0.60, 0.14, 0.095), f) * (0.85 + 0.25 * fine)[..., None]
    col = mix(col, (0.95, 0.72, 0.32), line * step(0.25, 0.45, fbm(12, 12, 671, 3)))
    chip = step(0.66, 0.72, fbm(16, 16, 681, 4) + 0.12 * (1 - step(0.0, 0.03, e)))
    col = mix(col, (0.24, 0.21, 0.19), chip * 0.7)
    dust = step(0.35, 0.8, fbm(4, 4, 691, 4))
    col = mix(col, (0.42, 0.34, 0.27), dust * 0.16)
    col = mix((0.05, 0.02, 0.02), col, seam)
    return soot(col, 695, 0.25), seam * 0.6 + bead * 0.5 - chip * 0.15, 2.2, 0.55 + 0.45 * seam, 0.34 + 0.3 * dust + 0.25 * chip, 0


def panel():
    """Polished wood panelling: raised fields in stiles and rails."""
    size = 0.25
    fx, fy = X % size, (Y * 0.5) % size
    e = np.minimum(np.minimum(fx, size - fx), np.minimum(fy, size - fy) * 2)
    rail = 1 - step(0.028, 0.034, e)
    bevel = step(0.034, 0.055, e)
    cell = np.random.default_rng(701).random((2, 4))[(Y * 2).astype(int) % 2, (X * 4).astype(int) % 4]
    grain = fbm(70, 3, 711, 3)
    lines = 0.5 + 0.5 * np.sin((X * 26 + fbm(8, 2, 721) * 8) * 6.283)
    g = grain * 0.6 + lines * 0.4
    col = mix((0.23, 0.115, 0.06), (0.44, 0.25, 0.135), g * 0.75 + cell * 0.25)
    groove = step(0.028, 0.032, e) * (1 - step(0.036, 0.042, e))
    col = col * (1 - 0.55 * groove)[..., None] * (1 - 0.12 * rail)[..., None]
    return col, bevel * 0.7 + rail * 0.8 + g * 0.05, 2.4, 1 - 0.45 * groove, 0.38 + 0.15 * g, 0


if __name__ == "__main__":
    todo = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in (ballast, railhead, coachwork, panel):
        if not todo or fn.__name__ in todo:
            paint(fn)
