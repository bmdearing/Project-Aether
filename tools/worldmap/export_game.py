"""Turns one generator run's fields.npz into the Campaign world's game data (data/world/).

    python export_game.py <seed folder with fields.npz and world_clean.png> [--out data/world] [--terrain-only]
        --terrain-only leaves map.png alone (for changes to heights and water)
    python export_game.py --paint-secrets [--out data/world]
        after tools/find_secret_islands.gd: paints the secret land in map.png over with sea

Rivers and lakes are cut into the ground by water.py. The 5 secret islands
(secret_islands_patch.npz) are put into the sea on the way.

Writes, all row-major, one value per map pixel, x east and y south:
    height.bin   ground height in metres (float16, deflate)
    water.bin    water surface in metres (float16, deflate); below ground where there is no water
    surface.bin  RGBA8 (deflate): ground layer index, snow 0-255, detail-noise strength 0-255, river 0-255
    map.png      the clean map picture, full size (one picture pixel per map pixel), for the in-game world map
    world.json   sizes, scale, layers and the starting spot
"""
import argparse, json, os, struct, zlib, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import water as rivers

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))

METRES_PER_PIXEL = 32.0
PEAK_METRES = 1500.0       # relief 1.0 (the 99.5th percentile of land) -> metres
SEA_FLOOR_METRES = 70.0    # deepest open ocean
SEAM_BAND = 64              # map pixels each side of the east-west edge blended to meet

# Ground layers the terrain shader knows, by generator biome key -> MapTileset style id.
# Order is the layer index in surface.bin.
LAYERS = [
    ("plains", "forest_plains"), ("hills", "forest_hills"), ("valley", "forest_river_valley"),
    ("aspen", "forest_aspen"), ("tundra", "snow_tundra"), ("taiga", "snow_taiga"),
    ("frostwood", "snow_frostwood"), ("glacier", "snow_glacier_pass"), ("scrub", "wilds_scrubland"),
    ("savannah", "wilds_savannah"), ("plateau", "desert_plateau"), ("dunes", "desert_dunes"),
    ("mesa", "desert_mesa"), ("badlands", "desert_badlands"), ("jungle", "wetland_jungle"),
    ("bayou", "wetland_bayou"), ("boneflats", "pale_bone_flats"), ("unbuilt", "pale_unbuilt"),
    ("beach", "coast_beach"), ("alpine", "snow_glacier_pass"), ("ice", "snow_glacier_pass"),
]
LAYER_OF = {k: i for i, (k, _) in enumerate(LAYERS)}


def write_map_picture(src, out):
    """The world map's picture at full size, meeting itself at the east-west edge like the ground does."""
    pic = read_png_rgb(src).astype(np.float64)
    for ch in range(3):
        pic[..., ch] = seam_blend(seam_blend(pic[..., ch], SEAM_BAND, 5), 12, 0)
    write_png(os.path.join(out, "map.png"), np.clip(pic, 0, 255).astype(np.uint8))


ISLAND_FADE = 24    # map pixels past an island's bbox over which its shelf blends into the sea floor


def add_secret_islands(h, surface):
    """Raises the 5 secret islands out of the sea: terrain, shelf and ground layers saved from the
    2026-12-10 seam stitch, which made them. Ground only goes up, so land already there stays.
    Returns the mask of their ponds."""
    H, W = h.shape
    ponds = np.zeros((H, W), bool)
    patch = np.load(os.path.join(HERE, "secret_islands_patch.npz"))
    k = 0
    while f"i{k}_origin" in patch:
        ox, oy, bw, bh = (int(v) for v in patch[f"i{k}_origin"])
        hs = patch[f"i{k}_h"].astype(np.float32)
        ws = patch[f"i{k}_w"].astype(np.float32)
        ph, pw_ = hs.shape
        ys = np.arange(oy, oy + ph)
        xs = np.arange(ox, ox + pw_)
        box = np.ix_(ys, xs % W)
        f = ISLAND_FADE
        dx = np.maximum(np.maximum(f - (xs - ox), (xs - ox) - (f + bw - 1)), 0)[None, :]
        dy = np.maximum(np.maximum(f - (ys - oy), (ys - oy) - (f + bh - 1)), 0)[:, None]
        t = np.clip(1.0 - np.hypot(dx, dy) / f, 0, 1)
        t = t * t * (3 - 2 * t)
        h[box] = np.maximum(h[box], h[box] + (hs - h[box]) * t)
        dry = (hs > 1.0) & (hs > np.maximum(ws, 0) + 0.5) & (t > 0.999)
        pond = (ws > hs + 0.5) & (ws > 0.5) & (t > 0.999)
        ponds[box] |= pond
        sb = surface[box]; sb[dry | pond] = patch[f"i{k}_s"][dry | pond]; surface[box] = sb
        k += 1
    print(f"added {k} secret islands, {int(ponds.sum())} pond pixels")
    return ponds


def painted_water(pic):
    """The World Map's test for sea in the picture (WorldMapView.painted_water_rgb)."""
    r, g, b = pic[..., 0], pic[..., 1], pic[..., 2]
    return (b > r + 51) & (b > g + 13)


SECRET_HALO = 48    # picture pixels around a secret island searched for its shallows and contour rings
SECRET_TINT = 3     # colour difference from the open sea around it that still counts as island art


def paint_secrets(out):
    """Covers secret land in map.png with the sea around it, ring by ring inward: every
    pixel of secret_mask.bin, and around each secret island the picture draws as land
    everything it draws for it (beach, shallows, contour rings), found as colour that differs from the open
    sea at the edge of a box SECRET_HALO pixels wider than the island."""
    pic = read_png_rgb(os.path.join(out, "map.png")).astype(np.float64)
    H, W, _ = pic.shape
    mask = np.frombuffer(zlib.decompress(open(os.path.join(out, "secret_mask.bin"), "rb").read()), np.uint8)
    mask = mask.reshape(H, W) > 0
    cover = mask & ~painted_water(pic)
    islands = json.load(open(os.path.join(out, "secret_islands.json")))["islands"]
    for isle in islands:
        x0, y0, bw, bh = (int(v) for v in isle["bbox"])
        ys = np.arange(max(y0 - SECRET_HALO, 0), min(y0 + bh + SECRET_HALO, H))
        xs = np.arange(x0 - SECRET_HALO, x0 + bw + SECRET_HALO) % W
        box = np.ix_(ys, xs)
        # only an island the picture actually draws has art to cover
        if (mask[box] & ~painted_water(pic[box])).sum() < 0.5 * mask[box].sum():
            continue
        region = pic[box]
        edge = np.concatenate([region[0], region[-1], region[:, 0], region[:, -1]])
        sea = np.median(edge, 0)
        art = np.abs(region - sea).max(-1) > SECRET_TINT
        for _ in range(4):  # reach past the faint outer edge of the glow
            art = art | np.roll(art, 1, 0) | np.roll(art, -1, 0) | np.roll(art, 1, 1) | np.roll(art, -1, 1)
        art[[0, -1], :] = False
        art[:, [0, -1]] = False
        cover[box] |= art
    total = int(cover.sum())
    # work in a band of rows around what needs covering, with wrap in x via np.roll
    rows = np.nonzero(cover.any(1))[0]
    if total == 0:
        print("nothing to paint")
        return
    y_lo, y_hi = max(rows.min() - 2, 0), min(rows.max() + 3, H)
    col = pic[y_lo:y_hi].copy()
    todo = cover[y_lo:y_hi].copy()
    known = ~todo & painted_water(col)
    while todo.any():
        acc = np.zeros_like(col)
        n = np.zeros(todo.shape)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy == 0 and dx == 0:
                    continue
                k = np.roll(np.roll(known, dy, 0), dx, 1)
                acc += np.roll(np.roll(col, dy, 0), dx, 1) * k[..., None]
                n += k
        fill = todo & (n > 0)
        if not fill.any():
            break
        col[fill] = acc[fill] / n[fill][:, None]
        known |= fill
        todo &= ~fill
    walled = int(todo.sum())
    if walled:
        col[todo] = col[known & painted_water(col)].mean(0)
    pic[y_lo:y_hi] = col
    write_png(os.path.join(out, "map.png"), np.clip(np.round(pic), 0, 255).astype(np.uint8))
    print(f"painted {total} secret pixels over with sea ({walled} walled in)")


def blur(a, r):
    """Box blur, wrapping east-west like the map does."""
    if r < 1:
        return a
    out = a.astype(np.float64)
    for _ in range(2):
        c = np.cumsum(np.pad(out, ((0, 0), (r + 1, r)), mode="wrap"), 1)
        out = (c[:, 2 * r + 1:] - c[:, :-2 * r - 1]) / (2 * r + 1)
        c = np.cumsum(np.pad(out, ((r + 1, r), (0, 0)), mode="edge"), 0)
        out = (c[2 * r + 1:] - c[:-2 * r - 1]) / (2 * r + 1)
    return out


def seam_blend(a, band, k):
    a = a.copy()
    d = a[:, 0] - a[:, -1]
    if k:
        d = np.convolve(np.pad(d, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), mode="same")[k:-k]
    for i in range(band):
        t = 1.0 - i / band
        t = t * t * (3 - 2 * t)
        a[:, i] -= d * t * 0.5
        a[:, -1 - i] += d * t * 0.5
    return a


def write_bin(path, arr):
    raw = np.ascontiguousarray(arr).tobytes()
    open(path, "wb").write(zlib.compress(raw, 9))
    return len(raw)


def write_png(path, arr):
    raw = b"".join(b"\x00" + arr[r].tobytes() for r in range(arr.shape[0]))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack(">IIBBBBB", arr.shape[1], arr.shape[0], 8, 2, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(raw, 6)))
        f.write(chunk(b"IEND", b""))


def read_png_rgb(path):
    data = open(path, "rb").read()
    pos, idat, w, h = 8, b"", 0, 0
    while pos < len(data):
        n = struct.unpack(">I", data[pos:pos + 4])[0]; t = data[pos + 4:pos + 8]; d = data[pos + 8:pos + 8 + n]
        if t == b"IHDR":
            w, h = struct.unpack(">II", d[:8])
        elif t == b"IDAT":
            idat += d
        pos += 12 + n
    raw = np.frombuffer(zlib.decompress(idat), np.uint8).reshape(h, w * 3 + 1)
    assert (raw[:, 0] == 0).all(), "expected unfiltered rows (the generator writes filter 0)"
    return raw[:, 1:].reshape(h, w, 3)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("seed_dir", nargs="?")
    ap.add_argument("--out", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--paint-secrets", action="store_true")
    ap.add_argument("--terrain-only", action="store_true")
    a = ap.parse_args()
    if a.paint_secrets:
        paint_secrets(a.out)
        return
    if not a.seed_dir:
        ap.error("seed_dir is needed unless --paint-secrets")
    f = np.load(os.path.join(a.seed_dir, "fields.npz"))
    relief, sea, depth = f["relief"].astype(np.float64), f["sea"], f["depth"].astype(np.float64)
    cls, keys = f["cls"], [str(k) for k in f["keys"]]
    lake, lake_level, river = f["lake"], f["lake_level"].astype(np.float64), f["river"].astype(np.float64)
    snow, beach, ice = f["snow"], f["beach"], f["ice"]
    H, W = relief.shape
    print(f"map {W}x{H} px -> {W * METRES_PER_PIXEL / 1000:.1f} x {H * METRES_PER_PIXEL / 1000:.1f} km")

    land = ~sea
    ground = np.where(land, np.maximum(relief, 0.0) * PEAK_METRES + 0.4, 0.0)
    # sea floor: shelves hug the coast, open ocean is deep; pack ice sits on water
    ground = np.where(sea, -(1.5 + depth * SEA_FLOOR_METRES), ground)

    # east and west meet: the generator's terrain doesn't wrap, so bend both sides
    # toward their average across a band (the coast moves with it)
    ground = seam_blend(ground, SEAM_BAND, 9)
    ground = seam_blend(ground, 12, 0)          # what the smoothed pass left, closed exactly
    sea = ground <= 0.0
    land = ~sea

    # rivers fade into lakes; the lake mask comes from a half-size grid: round its stair-step edges off
    river = np.where(land, river, 0.0)
    lk = (blur(lake.astype(float), 2) > 0.5) & land

    # ground layers
    layer = np.full((H, W), LAYER_OF["beach"], np.uint8)       # sea floor reads as sand
    for i, k in enumerate(keys):
        if k in LAYER_OF:
            layer[cls == i] = LAYER_OF[k]
    layer = np.where(land & (beach > 0.35) & (ground < 6.0), LAYER_OF["beach"], layer)
    snow8 = np.clip(np.maximum(snow, ice * sea) * 255, 0, 255).astype(np.uint8)
    # detail noise: none at sea and on beaches, more in the mountains; water.py clears it off rivers and lakes
    detail = np.clip(0.35 + ground / 1000.0, 0.0, 1.0) * np.clip(1.0 - blur(sea.astype(float), 2) * 2.5, 0, 1) * land
    detail = blur(detail, 1)
    surface = np.stack([layer, snow8, np.clip(detail * 255, 0, 255).astype(np.uint8), np.zeros((H, W), np.uint8)], -1)

    ground = ground.astype(np.float32)
    ponds = add_secret_islands(ground, surface)
    sea = ground <= 0.0
    ground, water, detail, share, _ = rivers.build(ground, sea, river, (lk | ponds) & ~sea, surface[..., 2] / 255.0)
    surface[..., 2] = np.clip(detail * 255, 0, 255)
    surface[..., 3] = np.clip(share * 255, 0, 255)
    print(f"ground {ground.min():.1f}..{ground.max():.1f} m")
    gy, gx = np.gradient(ground, METRES_PER_PIXEL)
    slope = np.degrees(np.arctan(np.hypot(gx, gy)))
    print("land slope pct (50/90/99): " + " / ".join(f"{np.percentile(slope[land], p):.1f}" for p in (50, 90, 99))
          + f"  over 40deg: {(slope[land] > 40).mean() * 100:.2f}%")

    # a starting spot: temperate plains near the middle of the largest stretch of plains
    pl = (layer == LAYER_OF["plains"]) | (layer == LAYER_OF["valley"])
    score = blur(pl.astype(float), 20) - (~land) * 9
    score[:, : W // 8] -= 9; score[:, -W // 8:] -= 9
    sj = int(np.argmax(score)); sy, sx = divmod(sj, W)

    os.makedirs(a.out, exist_ok=True)
    sizes = {
        "height": write_bin(os.path.join(a.out, "height.bin"), ground.astype("<f2")),
        "water": write_bin(os.path.join(a.out, "water.bin"), water.astype("<f2")),
        "surface": write_bin(os.path.join(a.out, "surface.bin"), surface.astype(np.uint8)),
    }
    pic_path = os.path.join(a.seed_dir, "world_game.png")
    if not a.terrain_only:
        write_map_picture(pic_path if os.path.exists(pic_path) else os.path.join(a.seed_dir, "world_clean.png"), a.out)
    meta = {
        "width": W, "height": H, "metres_per_pixel": METRES_PER_PIXEL,
        "bytes": sizes,
        "layers": [s for _, s in LAYERS],
        "layer_keys": [k for k, _ in LAYERS],
        "start_pixel": [sx, sy],
        "seed": json.load(open(os.path.join(a.seed_dir, "settings_used.json")))["seed"],
    }
    json.dump(meta, open(os.path.join(a.out, "world.json"), "w"), indent=1)
    total = sum(os.path.getsize(os.path.join(a.out, n)) for n in ("height.bin", "water.bin", "surface.bin"))
    print(f"start pixel {sx},{sy}; wrote {total / 1e6:.1f} MB to {a.out}")


if __name__ == "__main__":
    main()
