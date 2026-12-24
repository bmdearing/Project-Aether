"""Street paving for the towns, one sheet per kind, stacked into arrays the terrain shader picks from. Original, code-painted.

Run headless:  blender -b --factory-startup --python tools/blender/paving_textures.py [-- preview.png]
Writes assets/textures/paving/paving_{albedo,normal,orm}.png, each SHEETS stacked top to bottom (imported as Texture2DArray).
world_terrain.gdshader and TownGround.gd know the sheets by their place in SHEETS.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from house_textures import *  # noqa: E402,F403

PAVING = os.path.abspath(os.path.join(HERE, "..", "..", "assets", "textures", "paving"))


def picture(path, arr):
    a = np.ones(arr.shape[:2] + (4,), dtype=np.float32)
    a[..., :3] = np.clip(arr, 0, 1)
    img = bpy.data.images.new("sheet", arr.shape[1], arr.shape[0], alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(a.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()


def stones(n, seed, jitter=0.8):
    """Irregular stones, n by n: random values per stone and how far each spot is inside its own, in tile units."""
    rnd = np.random.default_rng(seed).random((n, n, 6))
    cx, cy = np.floor(X * n).astype(int), np.floor(Y * n).astype(int)
    near, second = np.full((N, N), 9.0), np.full((N, N), 9.0)
    who = np.zeros((N, N, 4))
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            i, j = cx + dx, cy + dy
            r = rnd[j % n, i % n]
            d = np.hypot((i + 0.5 + (r[..., 0] - 0.5) * jitter) / n - X, (j + 0.5 + (r[..., 1] - 0.5) * jitter) / n - Y)
            closer = d < near
            second = np.where(closer, near, np.minimum(second, d))
            who[closer] = r[closer][:, 2:]
            near = np.where(closer, d, near)
    return who, (second - near) * 0.5, near * n


def setts():
    """Granite setts in courses, close laid."""
    v, ex, ey, _, _ = cells(10, 15, 2001)
    e = np.minimum(ex, ey) + (fbm(18, 18, 2011) - 0.5) * 0.007
    dome = step(0.002, 0.012, e)
    f, fine = fbm(12, 12, 2021, 5), fbm(60, 60, 2031, 2)
    c = mix((0.27, 0.27, 0.28), (0.45, 0.425, 0.395), v[..., 0])
    c = mix(c, (0.38, 0.27, 0.225), (v[..., 1] > 0.88) * 0.6) * (0.65 + 0.42 * f + 0.22 * fine)[..., None]
    c = mix(np.array((0.15, 0.135, 0.115)) * (0.7 + 0.5 * fine)[..., None], c, dome)
    return soot(c, 2041, 0.22), dome * (0.9 + 0.35 * v[..., 2]) + fine * 0.14, 3.6, 0.45 + 0.55 * dome, 0.86 - 0.1 * dome, 0


def dull(c, k):
    """Takes k of the colour out."""
    return mix(c, np.repeat(c.mean(-1, keepdims=True), 3, -1), k)


def fan():
    """Small setts laid in overlapping fans."""
    n, rings = 2, 7                      # fans across the tile, courses of setts in one
    u, w = X * n, Y * n * 2
    best = np.zeros((N, N, 4))
    e = np.zeros((N, N))
    done = np.zeros((N, N), bool)
    rnd = np.random.default_rng(1001).random((n * 2, n, 16, 48, 4))
    base_row = np.floor(w).astype(int)
    for k in range(-1, 3):               # the lowest fan reaching a spot lies on top
        row = base_row + k
        shift = (row % 2) * 0.5
        col = np.round(u - shift).astype(int)
        dx, dy = u - shift - col, (w - row) * 0.5
        r = np.hypot(dx, dy)
        on = (r <= 0.5) & ~done
        ring = np.minimum((r / 0.5 * rings).astype(int), rings - 1)
        count = np.maximum(1, np.round(np.pi * 2 * (ring + 0.5))).astype(int)
        t = (np.arctan2(dy, dx) / np.pi * 0.5 + 0.5) * count
        slot = np.clip(np.floor(t).astype(int), 0, count - 1)
        f, g = r / 0.5 * rings - ring, t - slot
        size = 0.5 / rings / n
        edge = np.minimum(np.minimum(f, 1 - f), np.minimum(g, 1 - g)) * size
        best[on] = rnd[row % (n * 2), col % n, ring, slot % 48][on]
        e[on] = edge[on]
        done |= on
    dome = step(0.0015, 0.0065, e + (fbm(20, 20, 1011) - 0.5) * 0.003)
    f, fine = fbm(9, 9, 1021, 5), fbm(60, 60, 1031, 2)
    c = mix((0.40, 0.375, 0.34), (0.60, 0.555, 0.48), best[..., 0])
    c = mix(c, (0.30, 0.29, 0.30), (best[..., 1] > 0.8) * 0.7) * (0.68 + 0.4 * f + 0.2 * fine)[..., None]
    c = mix(np.array((0.17, 0.15, 0.12)) * (0.7 + 0.5 * fine)[..., None], c, dome)
    return soot(c, 1041, 0.2), dome * (0.9 + 0.3 * best[..., 2]) + fine * 0.12, 3.4, 0.4 + 0.6 * dome, 0.84, 0


def herring():
    """Red paving brick in herringbone."""
    n = 20
    x, y = X * n, Y * n
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    k = (i - j) % 4
    fx, fy = x - i, y - j
    flat = k < 2
    along = np.where(k == 0, fx, np.where(k == 1, fx + 1, np.where(k == 3, fy, fy + 1)))
    across = np.where(flat, fy, fx)
    bi, bj = np.where(k == 1, i - 1, i) % n, np.where(k == 2, j - 1, j) % n
    v = np.random.default_rng(1101).random((n, n, 4))[bj, bi]
    e = np.minimum(np.minimum(along, 2 - along), np.minimum(across, 1 - across)) / n + (fbm(26, 26, 1111) - 0.5) * 0.004
    top = step(0.002, 0.007, e)
    f, fine = fbm(8, 8, 1121, 5), fbm(56, 56, 1131, 2)
    c = mix((0.40, 0.165, 0.105), (0.60, 0.29, 0.175), v[..., 0])
    c = mix(c, (0.27, 0.14, 0.125), (v[..., 1] > 0.82) * 0.75)
    c = mix(c, (0.66, 0.43, 0.27), (v[..., 2] > 0.92) * 0.6) * (0.68 + 0.4 * f + 0.2 * fine)[..., None]
    c = mix(np.array((0.20, 0.17, 0.13)) * (0.7 + 0.5 * fine)[..., None], c, top)
    return soot(c, 1141, 0.22), top * (0.85 + 0.25 * v[..., 3]) + fine * 0.14, 2.8, 0.45 + 0.55 * top, 0.9, 0


def cobble():
    """Round river stones, every colour the beach had."""
    v, e, _ = stones(15, 1201, 0.7)
    dome = np.sqrt(np.clip((e - 0.001) / 0.026, 0, 1))
    f, fine = fbm(10, 10, 1221, 5), fbm(60, 60, 1231, 2)
    c = mix((0.27, 0.275, 0.29), (0.55, 0.52, 0.46), v[..., 0])
    c = mix(c, (0.44, 0.31, 0.23), (v[..., 1] > 0.78) * 0.75)
    c = mix(c, (0.27, 0.32, 0.31), (v[..., 2] > 0.80) * 0.7)
    c = c * ((0.62 + 0.3 * f + 0.2 * fine) * (0.55 + 0.5 * dome))[..., None]
    c = mix(np.array((0.20, 0.175, 0.135)) * (0.6 + 0.6 * fine)[..., None], c, step(0.08, 0.3, dome))
    return c, dome * (1.4 + 0.5 * v[..., 3]) + fine * 0.08, 4.2, 0.35 + 0.65 * dome, 0.82 - 0.1 * dome, 0


def blocks():
    """Blue-black slag blocks, each pressed with a cross of grooves, oiled by the mills."""
    v, ex, ey, fx, fy = cells(8, 16, 1301)
    e = np.minimum(ex, ey)
    top = step(0.0015, 0.006, e)
    groove = np.minimum(np.abs(fx - 0.5) / 8, np.abs(fy - 0.5) / 16)
    press = step(0.0012, 0.0045, groove)
    f, fine = fbm(8, 8, 1321, 5), fbm(60, 60, 1331, 2)
    c = mix((0.125, 0.14, 0.165), (0.235, 0.25, 0.275), v[..., 0])
    c = mix(c, (0.25, 0.20, 0.185), (v[..., 1] > 0.86) * 0.7) * (0.65 + 0.45 * f + 0.25 * fine)[..., None]
    c = c * (0.55 + 0.45 * press)[..., None]
    c = mix(np.array((0.07, 0.062, 0.055)) * (0.7 + 0.5 * fine)[..., None], c, top)
    oil = step(0.60, 0.74, fbm(4, 4, 1341, 4))
    return c * (1 - 0.4 * oil)[..., None], top * (0.7 + 0.3 * press + 0.12 * v[..., 2]) + fine * 0.08, 3.2, 0.4 + 0.6 * top * press, 0.66 - 0.28 * oil, 0


def slabs():
    """Great granite deck stones, picked over, tied with iron cramps that have bled rust."""
    v, ex, ey, fx, fy = cells(2, 5, 1401)
    e = np.minimum(ex, ey) + (fbm(22, 22, 1411) - 0.5) * 0.003
    top = step(0.0008, 0.0045, e)
    margin = step(0.012, 0.018, np.minimum(ex, ey))
    f, fine = fbm(7, 7, 1421, 5), fbm(80, 80, 1431, 2)
    pick = step(0.55, 0.8, noise(90, 90, 1435)) * margin
    c = mix((0.30, 0.31, 0.32), (0.44, 0.435, 0.42), v[..., 0]) * (0.7 + 0.35 * f + 0.25 * fine)[..., None] * (1 - 0.18 * pick)[..., None]
    cramp = (np.minimum(fx, 1 - fx) / 2 < 0.022) & (np.abs(fy - 0.5) / 5 < 0.007)
    bleed = np.exp(-((np.minimum(fx, 1 - fx) / 2 / 0.05) ** 2 + ((fy - 0.5) / 5 / 0.028) ** 2)) * (0.4 + 0.8 * f)
    c = mix(c, (0.36, 0.20, 0.11), np.clip(bleed, 0, 1) * 0.6)
    c = mix(np.array((0.12, 0.11, 0.095)) * (0.7 + 0.5 * fine)[..., None], c, top)
    c = mix(c, (0.20, 0.13, 0.10), cramp * 0.9)
    return soot(c, 1441, 0.35), top * (0.8 + 0.15 * v[..., 2]) - pick * 0.12 + fine * 0.12, 2.6, 0.5 + 0.5 * top, 0.88, 0


def clinker():
    """Trodden furnace clinker and rust, with plate, washers and offcuts pressed into it."""
    f, fine = fbm(6, 6, 1501, 6), fbm(60, 60, 1511, 2)
    v, e, _ = stones(34, 1521, 0.95)
    lump = step(0.001, 0.007, e) * (v[..., 0] > 0.42)
    c = mix((0.105, 0.09, 0.08), (0.25, 0.17, 0.125), f) * (0.7 + 0.6 * fine)[..., None]
    c = mix(c, (0.40, 0.21, 0.11), step(0.5, 0.72, fbm(5, 5, 1531, 5)) * 0.65)
    c = mix(c, mix((0.13, 0.125, 0.13), (0.36, 0.27, 0.21), v[..., 1]), lump * 0.75)
    h, met = f * 1.2 + lump * (0.3 + 0.4 * v[..., 2]) + fine * 0.2, np.zeros((N, N))
    rnd = np.random.default_rng(1541)
    for i in range(30):
        px, py, a = rnd.random(3) * (1, 1, 6.283)
        dx, dy = (X - px + 0.5) % 1 - 0.5, (Y - py + 0.5) % 1 - 0.5
        s, t = dx * np.cos(a) + dy * np.sin(a), dy * np.cos(a) - dx * np.sin(a)
        if i < 7:                        # plate
            w, d = rnd.uniform(0.05, 0.12), rnd.uniform(0.03, 0.08)
            on = step(-0.004, 0.0, np.minimum(w - np.abs(s), d - np.abs(t)) + (fine - 0.5) * 0.01)
        elif i < 16:                     # bar
            on = step(-0.002, 0.001, np.minimum(rnd.uniform(0.05, 0.13) - np.abs(s), 0.006 - np.abs(t)))
        else:                            # washer or cog
            r, q = np.hypot(s, t), rnd.uniform(0.012, 0.03)
            q = q * (1 + (0.12 * np.sign(np.sin(np.arctan2(t, s) * 10)) if i % 2 else 0))
            on = step(-0.0015, 0.0, np.minimum(q - r, r - q * 0.45))
        buried = on * step(0.36, 0.46, fbm(9, 9, 1551 + i, 3))
        c = mix(c, np.array(rnd.choice([(0.42, 0.22, 0.13), (0.31, 0.24, 0.21), (0.27, 0.28, 0.29)])) * (0.6 + 0.8 * fine)[..., None], buried * 0.9)
        h, met = h + buried * 0.55, np.maximum(met, buried * 0.5)
    return dull(c, 0.3), h, 3.0, 0.6 + 0.4 * f, 0.92 - 0.35 * met, met


def cut():
    """Broad pale limestone laid square, for the best pavements."""
    v, ex, ey, fx, fy = cells(3, 4, 1601)
    top = step(0.0006, 0.004, np.minimum(ex, ey))
    f, fine = fbm(5, 5, 1621, 5), fbm(70, 70, 1631, 2)
    c = mix((0.53, 0.50, 0.435), (0.68, 0.635, 0.54), v[..., 0]) * (0.76 + 0.3 * f + 0.12 * fine)[..., None]
    vein = step(0.93, 1.0, 1 - np.abs(fbm(4, 4, 1641, 5) * 2 - 1))
    c = mix(mix(c, (0.42, 0.37, 0.30), vein * 0.4), (0.24, 0.215, 0.18), 1 - top)
    return soot(c, 1651, 0.22), top + f * 0.15 + fine * 0.06, 2.0, 0.55 + 0.45 * top, 0.78, 0


def paviour():
    """Buff paving brick, pairs laid turn and turn about."""
    n = 6
    x, y = X * n, Y * n
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - i, y - j
    turn = (i + j) % 2 == 0
    a, b = np.where(turn, fx, fy), np.where(turn, fy, fx) * 2
    half = np.floor(b).astype(int)
    v = np.random.default_rng(1701).random((n, n, 2, 4))[j % n, i % n, np.clip(half, 0, 1)]
    e = np.minimum(np.minimum(a, 1 - a), np.minimum(b - half, 1 - b + half) / 2) / n
    top = step(0.0015, 0.006, e + (fbm(24, 24, 1711) - 0.5) * 0.003)
    f, fine = fbm(7, 7, 1721, 5), fbm(56, 56, 1731, 2)
    c = mix((0.48, 0.375, 0.235), (0.66, 0.54, 0.36), v[..., 0])
    c = mix(c, (0.50, 0.29, 0.19), (v[..., 1] > 0.85) * 0.6) * (0.7 + 0.35 * f + 0.2 * fine)[..., None]
    c = mix(np.array((0.21, 0.18, 0.14)) * (0.7 + 0.5 * fine)[..., None], c, top)
    return soot(c, 1741, 0.25), top * (0.85 + 0.2 * v[..., 2]) + fine * 0.12, 2.6, 0.5 + 0.5 * top, 0.9, 0


def crazy():
    """Broken flagstone fitted together like a puzzle, moss in the joints."""
    v, e, _ = stones(7, 1801, 0.95)
    top = step(0.0035, 0.010, e + (fbm(20, 20, 1811) - 0.5) * 0.006)
    f, fine = fbm(7, 7, 1821, 5), fbm(70, 70, 1831, 2)
    c = mix((0.36, 0.37, 0.37), (0.56, 0.50, 0.41), v[..., 0])
    c = mix(c, (0.44, 0.35, 0.30), (v[..., 1] > 0.75) * 0.6) * (0.7 + 0.38 * f + 0.2 * fine)[..., None]
    joint = mix((0.18, 0.155, 0.12), (0.19, 0.225, 0.11), step(0.42, 0.62, fbm(6, 6, 1841, 4)))
    return mix(joint * (0.7 + 0.5 * fine)[..., None], c, top), top * (0.8 + 0.3 * v[..., 2]) + f * 0.3 + fine * 0.12, 2.8, 0.5 + 0.5 * top, 0.9, 0


def tread():
    """Chequered steel plate, bolted down, rusting from its seams."""
    n = 18
    x, y = X * n, Y * n
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    a, b = x - i - 0.5, y - j - 0.5
    s = np.where((i + j) % 2 == 0, 1, -1)
    lug = step(0.0, 0.10, 0.42 - np.hypot((a + s * b) * 0.72, (a - s * b) * 2.5))
    px, py = X * 2 % 1, Y * 3 % 1
    ex, ey = np.minimum(px, 1 - px) / 2, np.minimum(py, 1 - py) / 3
    seam = step(0.0006, 0.0035, np.minimum(ex, ey))
    bolt = step(0.0, 0.003, 0.010 - np.hypot(ex - 0.020, ey - 0.020))
    clear = step(0.026, 0.032, np.minimum(ex, ey))
    lug = lug * clear
    col, f, fine = rust_colour(1901)
    sound = step(0.42, 0.56, fbm(5, 5, 1911, 5) + 0.2 * step(0.0, 0.08, np.minimum(ex, ey)) - 0.12)
    c = mix(col, np.array((0.235, 0.24, 0.25)) * (0.7 + 0.5 * f)[..., None], sound * 0.85)
    c = c * (0.85 + 0.35 * np.maximum(lug, bolt))[..., None]
    c = mix((0.045, 0.035, 0.03), c, seam)
    return dull(c, 0.35), seam * 0.6 + lug * 0.55 + bolt * 0.9 + fine * 0.12, 2.8, 0.5 + 0.5 * seam, 0.82 - 0.3 * sound, 0.55 * sound


def furrows():
    """Ploughed field: four ridges across the sheet, crumbling clods, a little straw turned in. The ridges
    run along X with their tops half a metre off the whole metre, where build_farm.py stands its rows."""
    f, fine = fbm(8, 8, 2101, 6), fbm(64, 64, 2111, 2)
    v, e, _ = stones(38, 2121, 0.95)
    clod = step(0.001, 0.008, e) * (v[..., 0] > 0.35)
    ridge = 0.5 - 0.5 * np.cos((Y * 4 + (fbm(5, 5, 2131, 3) - 0.5) * 0.16) * 2 * np.pi)
    c = mix((0.17, 0.105, 0.065), (0.36, 0.235, 0.145), np.clip(ridge * 0.75 + (f - 0.5) * 0.7, 0, 1))
    c = c * (0.72 + 0.32 * clod * v[..., 1] + 0.4 * fine)[..., None]
    straw = step(0.72, 0.80, noise(30, 90, 2141)) * step(0.55, 0.7, fbm(7, 7, 2151, 3))
    c = mix(c, (0.62, 0.48, 0.27), straw * 0.55)
    return c, ridge * 2.6 + clod * (0.3 + 0.4 * v[..., 2]) + fine * 0.2, 3.0, 0.55 + 0.45 * ridge, 0.96, 0


def track():
    """Cart track: earth packed hard and pale, gravel pressed into it."""
    f, fine = fbm(5, 5, 2201, 6), fbm(60, 60, 2211, 2)
    v, e, _ = stones(76, 2221, 0.95)
    pebble = step(0.001, 0.004, e) * (v[..., 0] > 0.80)
    c = mix((0.34, 0.245, 0.165), (0.56, 0.43, 0.30), f) * (0.78 + 0.4 * fine)[..., None]
    c = mix(c, mix((0.40, 0.37, 0.33), (0.62, 0.56, 0.48), v[..., 1]), pebble * 0.6)
    return c, f * 1.3 + pebble * (0.15 + 0.2 * v[..., 2]) + fine * 0.2, 2.6, 0.7 + 0.3 * f, 0.95, 0


SHEETS = (setts, fan, herring, cobble, blocks, slabs, clinker, flags, cut, paviour, crazy, tread, furrows, track)

if __name__ == "__main__":
    os.makedirs(PAVING, exist_ok=True)
    albedo, normal, orm = [], [], []
    for fn in SHEETS:
        col, h, strength, ao, rough, met = fn()
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
        dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
        n = np.stack([-dx, -dy, np.ones_like(dx)], -1)
        albedo.append(np.clip(col, 0, 1))
        normal.append(n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5)
        orm.append(np.stack([full(ao), full(rough), full(met)], -1))
    # Row 0 is the bottom of a picture, and the first sheet goes at the top.
    for name, sheets in (("albedo", albedo), ("normal", normal), ("orm", orm)):
        picture(os.path.join(PAVING, "paving_%s.png" % name), np.concatenate(sheets[::-1], 0))
    print("paved", len(SHEETS), [fn.__name__ for fn in SHEETS])
    if "--" in sys.argv:
        picture(sys.argv[-1], np.concatenate([np.concatenate(albedo[i:i + 4], 1) for i in (10, 8, 4, 0)], 0))
