"""Tileable textures for loose props (tools/blender/build_props.py), beside the building ones. Original, code-painted.

Run headless:  blender -b --factory-startup --python tools/blender/prop_textures.py -- [name ...]
Writes assets/textures/building_kit/<name>_{albedo,normal,orm}.png and assets/materials/building/<name>.tres.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from building_textures import *  # noqa: E402,F403

MATS = os.path.join(HERE, "..", "..", "assets", "materials", "building")


def rust_colour(seed):
    """Patchy corrosion: dark scale, brown body, orange bloom."""
    f = fbm(5, 5, seed, 6)
    fine = fbm(40, 40, seed + 10, 3)
    col = mix((0.17, 0.095, 0.065), (0.38, 0.19, 0.10), step(0.3, 0.7, f))
    col = mix(col, (0.60, 0.31, 0.13), step(0.52, 0.72, fbm(9, 9, seed + 20, 5)) * 0.75)
    return col * (0.65 + 0.7 * fine)[..., None], f, fine


def rust():
    """Metal rusted through, with a few patches still sound. Tinted by the mesh."""
    col, f, fine = rust_colour(201)
    sound = step(0.60, 0.70, fbm(6, 6, 231, 5) + (fine - 0.5) * 0.1)
    col = mix(col, np.array((0.36, 0.36, 0.36)) * (0.7 + 0.5 * f)[..., None], sound * 0.8)
    pits = step(0.62, 0.8, fbm(34, 34, 241, 2))
    return col * (1 - 0.35 * pits)[..., None], f * 0.5 + fine * 0.5 - pits * 0.5 - sound * 0.15, 2.4, 1 - 0.35 * pits, 0.92 - 0.35 * sound, 0.7 * sound


def rustplate():
    """Riveted plate, the paint nearly gone."""
    size = 0.5
    fx, fy = X % size, Y % size
    e = np.minimum(np.minimum(fx, size - fx), np.minimum(fy, size - fy))
    seam = step(0.0015, 0.005, e)
    riv = rivets(7, 0.024, 2, 0.009)
    col, f, fine = rust_colour(251)
    paint = step(0.53, 0.60, fbm(7, 7, 261, 5) + 0.25 * step(0.02, 0.2, e) - 0.17 + (fine - 0.5) * 0.12)
    col = mix(col, np.array((0.27, 0.31, 0.28)) * (0.65 + 0.6 * fbm(8, 8, 271))[..., None], paint * 0.9)
    streak = step(0.5, 0.8, fbm(30, 2, 281, 3)) * paint
    col = mix(col, (0.33, 0.165, 0.085), streak * 0.6)
    col = mix((0.05, 0.035, 0.03), col, seam) * (1 + 0.2 * riv)[..., None]
    return soot(col, 291, 0.3), seam * 0.8 + riv + paint * 0.18 + fine * 0.25, 2.6, 0.5 + 0.5 * seam, 0.88 - 0.25 * paint, 0.15 * paint


def ore():
    """Broken rock with bright grains; pale, so the mesh tints it to its mineral."""
    f = fbm(7, 7, 301, 6)
    ridge = 1 - np.abs(fbm(6, 8, 311, 5) * 2 - 1)
    vein = step(0.90, 0.98, ridge) * step(0.4, 0.6, noise(6, 6, 321))
    grain = step(0.70, 0.78, fbm(60, 60, 331, 2)) * step(0.45, 0.6, noise(9, 9, 341))
    shine = np.clip(vein + grain, 0, 1)
    col = np.stack([0.42 + 0.42 * f] * 3, -1) * (0.75 + 0.5 * fbm(40, 40, 351, 2))[..., None]
    col = mix(col, (1.0, 0.98, 0.92), shine * 0.85)
    return col, f * 1.6 + shine * 0.25, 3.6, 0.6 + 0.4 * f, 0.92 - 0.55 * shine, 0.7 * shine


def molten():
    """Liquid metal under a broken skin of slag."""
    f = fbm(4, 4, 361, 5)
    crack = 1 - np.abs(fbm(5, 5, 371, 4) * 2 - 1)
    heat = np.clip(step(0.72, 0.97, crack) + step(0.55, 0.75, f) * 0.8, 0, 1)
    col = mix(mix((0.10, 0.02, 0.01), (0.95, 0.25, 0.03), step(0.0, 0.5, heat)), (1.0, 0.80, 0.35), step(0.5, 1.0, heat))
    return col, -heat, 1.5, 1, 0.7, 0


def sack():
    """Burlap."""
    w = 0.5 + 0.5 * np.sin(X * 64 * 6.283) * np.sin(Y * 64 * 6.283)
    f = fbm(5, 5, 381, 5)
    slub = step(0.6, 0.85, fbm(4, 70, 391, 2)) + step(0.6, 0.85, fbm(70, 4, 392, 2))
    col = mix((0.38, 0.29, 0.19), (0.60, 0.48, 0.33), f) * (0.84 + 0.2 * w)[..., None] * (1 + 0.12 * slub)[..., None]
    return soot(col, 395, 0.2), w * 0.5 + slub * 0.3 + f * 0.8, 1.6, 0.7 + 0.3 * w, 0.96, 0


def hay():
    """Cut straw, lying mostly across the tile."""
    out, h = np.zeros((N, N, 3)), np.zeros((N, N))
    for i, tilt in enumerate((-2, 1, 2, -1, 3)):
        v = (Y * 46 + X * tilt + noise(4, 4, 401 + i) * 1.5 + i * 0.37)
        row = np.floor(v).astype(int) % 46
        r = np.random.default_rng(411 + i).random((46, 3))
        u = (X + r[row, 0]) % 1
        on = (np.abs(v - np.floor(v) - 0.5) < 0.36) & ((u * 3) % 1 < 0.35 + 0.5 * r[row, 1])
        lit = 1 - np.abs(v - np.floor(v) - 0.5) * 1.6
        col = mix((0.47, 0.34, 0.13), (0.82, 0.67, 0.34), r[row, 2]) * (0.55 + 0.5 * lit)[..., None] * (0.55 + 0.11 * i)
        out[on] = col[on]
        h[on] = (i * 0.25 + lit * 0.4)[on]
    out[h == 0] = (0.17, 0.11, 0.045)
    return out, h, 2.6, 0.5 + 0.35 * np.clip(h, 0, 1.4), 0.95, 0


def hide():
    """Scraped, tanned skin."""
    f = fbm(4, 4, 421, 6)
    fine = fbm(50, 50, 431, 2)
    crease = step(0.86, 1.0, 1 - np.abs(fbm(6, 6, 441, 4) * 2 - 1))
    col = mix((0.33, 0.20, 0.125), (0.60, 0.42, 0.28), f) * (0.8 + 0.4 * fine)[..., None] * (1 - 0.25 * crease)[..., None]
    return col, f + fine * 0.3 - crease * 0.4, 2.0, 1, 0.8, 0


def soil():
    """Dark turned earth."""
    f = fbm(12, 12, 451, 5)
    clod = step(0.35, 0.65, fbm(26, 26, 461, 3))
    col = mix((0.10, 0.07, 0.05), (0.28, 0.20, 0.14), f * 0.5 + clod * 0.5)
    return col, f + clod, 3.5, 0.55 + 0.45 * clod, 0.97, 0


def leaf():
    """Foliage: ribs up the tile, pale so the mesh colours it."""
    f = fbm(8, 8, 471, 4)
    rib = 1 - step(0.0, 0.12, np.abs((X * 16) % 1 - 0.5))
    col = np.stack([0.55 + 0.4 * f] * 3, -1) * (1 + 0.15 * rib)[..., None]
    return col, f * 0.5 + rib * 0.4, 1.8, 1, 0.75, 0


TRES = """[gd_resource type="StandardMaterial3D" load_steps=4 format=3]

[ext_resource type="Texture2D" path="res://assets/textures/building_kit/{0}_albedo.png" id="1"]
[ext_resource type="Texture2D" path="res://assets/textures/building_kit/{0}_normal.png" id="2"]
[ext_resource type="Texture2D" path="res://assets/textures/building_kit/{0}_orm.png" id="3"]

[resource]
resource_name = "bld_{0}"
vertex_color_use_as_albedo = true
albedo_texture = ExtResource("1")
metallic = 1.0
metallic_texture = ExtResource("3")
metallic_texture_channel = 2
roughness_texture = ExtResource("3")
roughness_texture_channel = 1
normal_enabled = true
normal_texture = ExtResource("2")
ao_enabled = true
ao_texture = ExtResource("3")
ao_texture_channel = 0
"""
GLOW = """emission_enabled = true
emission = Color(1, 1, 1, 1)
emission_energy_multiplier = 1.8
emission_operator = 1
emission_texture = ExtResource("1")
"""
TWO_SIDED = "cull_mode = 2\n"

def paint(fn):
    """Writes one texture set and its material."""
    name = fn.__name__
    col, h, strength, ao, rough, met = fn()
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.stack([-dx, -dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    save(name + "_albedo", col)
    save(name + "_normal", n * 0.5 + 0.5)
    save(name + "_orm", np.stack([full(ao), full(rough), full(met)], -1))
    with open(os.path.join(MATS, name + ".tres"), "w", newline="\n") as f:
        f.write(TRES.format(name) + (GLOW if name == "molten" else "") + (TWO_SIDED if name in ("leaf", "hide") else ""))
    print("painted", name)


if __name__ == "__main__":
    todo = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in (rust, rustplate, ore, molten, sack, hay, hide, soil, leaf):
        if not todo or fn.__name__ in todo:
            paint(fn)
