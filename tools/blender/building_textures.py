"""Tileable textures shared by every building (tools/blender/building_kit.py). Original, code-painted.

Run headless:  blender -b --factory-startup --python tools/blender/building_textures.py -- [name ...]
Writes assets/textures/building_kit/<name>_{albedo,normal,orm}.png, 512 px. Every tile covers TILE metres of
wall (building_kit.py). orm = ambient occlusion, roughness, metal.
"""
import bpy
import numpy as np
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "textures", "building_kit")
N = 512
Y, X = np.mgrid[0:N, 0:N] / N          # row 0 is the bottom of the tile


def smooth(t):
    return t * t * (3 - 2 * t)


def noise(gx, gy, seed):
    """Periodic value noise, 0..1."""
    r = np.random.default_rng(seed).random((gy, gx))
    x, y = X * gx, Y * gy
    x0, y0 = x.astype(int), y.astype(int)
    fx, fy = smooth(x - x0), smooth(y - y0)
    x1, y1 = (x0 + 1) % gx, (y0 + 1) % gy
    x0, y0 = x0 % gx, y0 % gy
    a = r[y0, x0] * (1 - fx) + r[y0, x1] * fx
    b = r[y1, x0] * (1 - fx) + r[y1, x1] * fx
    return a * (1 - fy) + b * fy


def fbm(gx, gy, seed, octaves=4):
    out, amp, tot = 0, 1.0, 0
    for o in range(octaves):
        out = out + noise(gx << o, gy << o, seed + o) * amp
        tot += amp
        amp *= 0.55
    return out / tot


def step(a, b, x):
    return smooth(np.clip((x - a) / (b - a), 0, 1))


def mix(a, b, t):
    t = np.asarray(t)[..., None]
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


def cells(cols, rows, seed, stagger=0.5):
    """Brick-bond grid: random value per cell and distance to its edges, in tile units."""
    r = np.floor(Y * rows).astype(int)
    x = X * cols + (r % 2) * stagger
    c = np.floor(x).astype(int) % cols
    rand = np.random.default_rng(seed).random((rows, cols, 4))
    fx, fy = x - np.floor(x), Y * rows - r
    ex = np.minimum(fx, 1 - fx) / cols
    ey = np.minimum(fy, 1 - fy) / rows
    return rand[r, c], ex, ey, fx, fy


def soot(col, seed, k=0.4):
    """Uneven grime, heavier in streaks."""
    g = step(0.45, 0.8, fbm(5, 2, seed)) * 0.6 + step(0.5, 0.85, fbm(14, 2, seed + 9)) * 0.4
    return col * (1 - k * g[..., None])


def brick():
    v, ex, ey, _, _ = cells(8, 24, 1)
    wob = (fbm(24, 24, 2) - 0.5) * 0.006
    m = step(0.003, 0.009, np.minimum(ex, ey) + wob)
    col = mix((0.40, 0.19, 0.13), (0.55, 0.30, 0.20), v[..., 0])
    col = mix(col, (0.24, 0.15, 0.14), (v[..., 1] > 0.82) * 0.75)
    col = mix(col, (0.62, 0.42, 0.29), (v[..., 2] > 0.9) * 0.5)
    fine = fbm(48, 48, 5)
    col = col * (0.72 + 0.5 * fine)[..., None]
    col = mix(np.array((0.37, 0.34, 0.30)) * (0.75 + 0.4 * fine)[..., None], col, m)
    h = m * (0.75 + 0.25 * v[..., 3]) + fine * 0.22
    return soot(col, 6), h, 3.0, 0.62 + 0.38 * m, 0.93 - 0.08 * m, 0


def stone():
    v, ex, ey, _, _ = cells(3, 6, 11)
    e = np.minimum(ex, ey) + (fbm(12, 12, 12) - 0.5) * 0.012
    m = step(0.004, 0.02, e)
    f = fbm(10, 10, 13, 5)
    col = mix((0.36, 0.35, 0.34), (0.50, 0.47, 0.42), v[..., 0]) * (0.62 + 0.7 * f)[..., None]
    col = mix((0.17, 0.16, 0.15), col, m)
    return soot(col, 15, 0.35), m * 1.0 + f * 0.6, 4.0, 0.55 + 0.45 * m, 0.92, 0


def boards(n, seed, tone_a, tone_b, gap):
    u = X * n
    c = np.floor(u).astype(int) % n
    r = np.random.default_rng(seed).random((n, 3))
    fx = u - np.floor(u)
    e = np.minimum(fx, 1 - fx)
    m = step(gap * 0.4, gap, e)
    shift = (r[c, 1] * N).astype(int)
    grain = fbm(64, 3, seed + 1, 3)
    warp = grain[(np.arange(N)[:, None] + shift) % N, np.arange(N)[None, :]]
    lines = 0.5 + 0.5 * np.sin((fx * 5 + warp * 5.0 + r[c, 2] * 6) * 6.283)
    g = warp * 0.6 + lines * 0.4
    col = mix(tone_a, tone_b, r[c, 0]) * (0.55 + 0.75 * g)[..., None]
    col = mix(np.array(tone_a) * 0.25, col, m)
    return col, m, g, r[c, 0]


def plank():
    col, m, g, t = boards(8, 21, (0.27, 0.185, 0.125), (0.40, 0.29, 0.20), 0.07)
    nails = np.zeros((N, N))
    for row in (0.08, 0.58):
        for off in (0.3, 0.7):
            d = np.hypot((X * 8 % 1 - off) / 8, Y - row)
            nails = np.maximum(nails, 1 - step(0.003, 0.0055, d))
    col = mix(col, (0.10, 0.09, 0.09), nails * 0.85)
    return soot(col, 25, 0.4), m * (0.8 + 0.2 * t) + g * 0.2 + nails * 0.1, 3.0, 0.5 + 0.5 * m, 0.88, 0


def timber():
    """Beams: grain runs up the tile."""
    g = fbm(40, 2, 31, 4)
    lines = 0.5 + 0.5 * np.sin((X * 14 + fbm(6, 2, 33) * 7) * 6.283)
    crack = step(0.70, 0.78, fbm(36, 2, 35, 2))
    k = g * 0.7 + lines * 0.3
    col = mix((0.14, 0.095, 0.07), (0.31, 0.215, 0.145), k)
    col = mix(col, (0.06, 0.045, 0.04), crack * 0.8)
    return col, k * 0.5 - crack * 0.6, 2.6, 1 - 0.4 * crack, 0.85, 0


def rivets(pitch_n, inset, panels, r=0.0075):
    """Rivet bumps just inside the edges of a panels x panels grid."""
    out = np.zeros((N, N))
    size = 1 / panels
    fx, fy = X % size, Y % size
    p = size / pitch_n
    for a, b in ((fx, fy), (fy, fx)):
        along = (b % p) - p / 2
        for edge in (inset, size - inset):
            d = np.hypot(a - edge, along)
            out = np.maximum(out, np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1)))
    return out


def plate():
    """Riveted painted steel, 1 m panels, paint worn off at the edges and rust below the rivets."""
    size = 0.5
    fx, fy = X % size, Y % size
    e = np.minimum(np.minimum(fx, size - fx), np.minimum(fy, size - fy))
    seam = step(0.0015, 0.004, e)
    riv = rivets(8, 0.022, 2)
    r = np.random.default_rng(41).random((2, 2))
    tone = r[(Y * 2).astype(int) % 2, (X * 2).astype(int) % 2]
    f = fbm(8, 8, 42, 5)
    fine = fbm(60, 60, 47, 2)
    paint = mix((0.225, 0.265, 0.25), (0.29, 0.325, 0.30), tone) * (0.75 + 0.5 * f)[..., None]
    wear = step(0.56, 0.66, f + 0.20 * (1 - step(0.0, 0.05, e)) + (fine - 0.5) * 0.12)
    col = mix(paint, (0.40, 0.385, 0.36), wear * 0.55)
    streak = step(0.52, 0.8, fbm(34, 2, 44, 3)) * step(0.3, 0.7, noise(4, 4, 45))
    rust = np.clip(streak * 0.55 + (1 - step(0.0, 0.025, e)) * step(0.42, 0.6, noise(9, 9, 46)) * 0.8, 0, 1)
    col = mix(col, np.array((0.34, 0.165, 0.08)) * (0.6 + 0.8 * fine)[..., None], rust)
    col = mix((0.05, 0.05, 0.05), col, seam) * (1 + 0.25 * riv)[..., None]
    h = seam * 0.8 + riv * 1.0 + f * 0.12
    return soot(col, 48, 0.35), h, 2.6, 0.55 + 0.45 * seam, 0.55 + 0.3 * rust + 0.1 * f, 0.55 * (1 - rust)


def slate():
    v, ex, ey, fx, fy = cells(9, 12, 51)
    ragged = (v[..., 1] - 0.5) * 0.14 + (noise(60, 24, 52) - 0.5) * 0.1
    edge = step(0.0, 0.12, fy + ragged - 0.05)
    side = step(0.002, 0.006, ex)
    f = fbm(20, 40, 53, 3)
    col = mix((0.15, 0.165, 0.19), (0.27, 0.27, 0.285), v[..., 0])
    col = mix(col, (0.29, 0.22, 0.19), (v[..., 2] > 0.86) * 0.6) * (0.65 + 0.6 * f)[..., None]
    col = col * (0.35 + 0.65 * edge * side)[..., None] * (1.12 - 0.3 * fy)[..., None]
    h = (1 - fy) * 0.9 * edge * side + f * 0.15 + v[..., 3] * 0.15
    return col, h, 3.5, 0.45 + 0.55 * edge * side, 0.72 + 0.15 * f, 0


def corrugated():
    w = 0.5 + 0.5 * np.cos(X * 16 * 6.283)
    f = fbm(8, 8, 61, 5)
    lap = step(0.0, 0.012, Y % 0.5)
    zinc = mix((0.30, 0.31, 0.315), (0.43, 0.43, 0.42), f)
    rust = step(0.47, 0.66, fbm(10, 3, 62, 5) + 0.12 * (1 - w))
    col = mix(zinc, mix((0.24, 0.11, 0.055), (0.43, 0.22, 0.11), fbm(40, 40, 63, 2)), rust * 0.85)
    col = col * (0.55 + 0.45 * w)[..., None] * (0.5 + 0.5 * lap)[..., None]
    return col, w * 2.2 + lap * 0.4, 3.0, 0.6 + 0.4 * w, 0.5 + 0.4 * rust, 0.6 * (1 - rust)


def metal():
    """Plain worn metal, tinted by the mesh: girders, pipes, brass."""
    f = fbm(6, 6, 71, 6)
    s = fbm(3, 50, 72, 3)
    g = 0.62 + 0.42 * f + 0.14 * (s - 0.5)
    dark = step(0.55, 0.75, fbm(9, 9, 73, 4))
    col = mix(np.stack([g, g, g], -1), np.array((0.40, 0.30, 0.24)), dark * 0.6)
    return col, f * 0.35, 1.5, 1 - 0.2 * dark, 0.38 + 0.4 * dark + 0.12 * s, 0.85 * (1 - 0.7 * dark)


def rock():
    f = fbm(4, 4, 81, 7)
    ridge = 1 - np.abs(fbm(5, 7, 85, 6) * 2 - 1)
    crack = step(0.86, 1.0, ridge) * step(0.45, 0.7, noise(5, 5, 88))
    strata = 0.5 + 0.5 * np.sin((Y * 7 + f * 2.2) * 6.283)
    col = mix((0.25, 0.235, 0.22), (0.47, 0.435, 0.39), f * 0.75 + strata * 0.25)
    col = col * (1 - 0.35 * crack)[..., None]
    return col, f * 2.2 + strata * 0.3 - crack * 0.5, 4.0, 1 - 0.5 * crack, 0.95, 0


def glass():
    """Lit panes: bright low in the room, dark at the head, uneven old glass."""
    f = fbm(3, 3, 91, 4)
    k = np.clip(1.0 - 0.75 * Y + 0.5 * (f - 0.5), 0.05, 1)
    drape = np.minimum(X, 1 - X) + 0.03 * np.sin(Y * 9) - 0.10 * Y        # curtains drawn to the sides
    folds = 0.5 + 0.5 * np.sin(X * 95)
    k = k * (1 - (1 - step(0.10, 0.13, drape)) * (0.55 + 0.25 * folds))
    col = mix((0.30, 0.10, 0.02), (1.0, 0.66, 0.27), k)
    return col, f * 0.5, 1.0, 1, 0.2, 0


def cutstone():
    """Dressed pale stone laid in courses: half-metre blocks a metre long, each its own tone, thin joints."""
    v, ex, ey, _, _ = cells(4, 8, 107)
    wob = (fbm(28, 28, 108, 2) - 0.5) * 0.003
    d = np.minimum(ex, ey) + wob
    block = step(0.0015, 0.0055, d)          # 0 in the joints
    worn = step(0.004, 0.02, d)              # rounded edges
    f = fbm(5, 5, 101, 6)
    fine = fbm(50, 50, 103, 2)
    pits = step(0.70, 0.82, fbm(36, 36, 109, 2))
    col = mix((0.55, 0.515, 0.45), (0.73, 0.69, 0.61), v[..., 0] * 0.55 + f * 0.45) * (0.86 + 0.28 * fine)[..., None]
    col = col * (1 - 0.18 * pits - 0.10 * (1 - worn))[..., None]
    col = mix((0.27, 0.25, 0.22), col, block)
    return soot(col, 106, 0.25), block * 0.9 + worn * 0.4 + f * 0.7 + v[..., 1] * 0.15 - pits * 0.3, 3.0, 0.6 + 0.4 * block, 0.92, 0


def quarried():
    """Quarried pale stone: beds, saw scars and rows of drill grooves."""
    f = fbm(5, 5, 101, 6)
    bed = fbm(2, 14, 102, 3)
    fine = fbm(50, 50, 103, 2)
    col = mix((0.52, 0.485, 0.42), (0.74, 0.70, 0.62), f * 0.5 + bed * 0.5) * (0.85 + 0.3 * fine)[..., None]
    row = (Y * 4).astype(int) % 4
    lane = (X * 40) % 1
    on = np.random.default_rng(104).random((4, 40))[row, (X * 40).astype(int) % 40] > 0.72
    groove = on * (1 - step(0.10, 0.2, np.abs(lane - 0.5))) * step(0.04, 0.1, (Y * 4) % 1) * (1 - step(0.4, 0.5, (Y * 4) % 1))
    joint = 1 - step(0.0, 0.012, np.minimum(Y * 4 % 1, 1 - Y * 4 % 1) / 4 + (noise(20, 4, 105) - 0.5) * 0.008)
    col = col * (1 - 0.2 * groove - 0.4 * joint)[..., None]
    return soot(col, 106, 0.25), f * 1.2 + bed * 0.5 - groove * 0.5 - joint * 0.7, 3.2, 1 - 0.3 * joint, 0.93, 0


def bark():
    """Felled logs: furrows run up the tile."""
    f = fbm(14, 3, 111, 5)
    ridge = 1 - np.abs(f * 2 - 1)
    furrow = step(0.72, 0.98, ridge)
    col = mix((0.21, 0.155, 0.115), (0.38, 0.30, 0.225), fbm(30, 6, 115, 3)) * (1 - 0.6 * furrow)[..., None]
    return col, -furrow * 1.6 + fbm(40, 8, 116, 2) * 0.5, 3.5, 1 - 0.5 * furrow, 0.95, 0


def logend():
    """The sawn end of one log: rings, checks and a bark edge."""
    x, y = X - 0.5, Y - 0.5
    r = np.hypot(x, y) * 2.15
    a = np.arctan2(y, x)
    w = r + 0.05 * (noise(4, 4, 121) - 0.5)
    rings = 0.5 + 0.5 * np.sin(w * 75)
    col = mix((0.52, 0.36, 0.21), (0.72, 0.55, 0.35), rings * 0.5 + 0.5 * step(0.2, 0.8, r))
    check = (1 - step(0.0, 0.05, np.abs(np.sin(a * 2.5 + 0.7)) * r)) * step(0.05, 0.3, r) * (1 - step(0.5, 0.8, r))
    col = mix(col, (0.16, 0.10, 0.07), np.clip(check * 0.8 + step(0.90, 0.95, r), 0, 1))
    return col * (0.85 + 0.3 * fbm(20, 20, 123, 2))[..., None], rings * 0.25 - check, 2.0, 1, 0.85, 0


def lumber():
    """Fresh-sawn boards, seen from the side of a stack."""
    col, m, g, t = boards(8, 131, (0.55, 0.40, 0.25), (0.72, 0.56, 0.37), 0.05)
    return col, m * (0.8 + 0.2 * t) + g * 0.15, 2.6, 0.5 + 0.5 * m, 0.85, 0


def save(name, arr):
    a = np.ones((N, N, 4), dtype=np.float32)
    a[..., :3] = np.clip(arr, 0, 1)
    img = bpy.data.images.new(name, N, N, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(a.ravel())
    img.filepath_raw = os.path.abspath(os.path.join(OUT, name + ".png"))
    img.file_format = "PNG"
    img.save()


def full(v):
    return np.broadcast_to(np.asarray(v, dtype=float), (N, N))


def main():
    os.makedirs(OUT, exist_ok=True)
    todo = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in (brick, stone, plank, timber, plate, slate, corrugated, metal, rock, glass, cutstone, quarried, bark, logend, lumber):
        if todo and fn.__name__ not in todo:
            continue
        col, h, strength, ao, rough, met = fn()
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
        dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
        n = np.stack([-dx, -dy, np.ones_like(dx)], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        save(fn.__name__ + "_albedo", col)
        save(fn.__name__ + "_normal", n * 0.5 + 0.5)
        save(fn.__name__ + "_orm", np.stack([full(ao), full(rough), full(met)], -1))
        print("painted", fn.__name__)


if __name__ == "__main__":
    main()
