"""Paints the leaf sheets the grove trees wear (assets/textures/leaves/<kind>.png).

  blender -b --factory-startup --python tools/blender/leaf_textures.py [-- kind ...]

A sheet holds clusters of leaves on transparent ground: 2 x 2 clusters, or two tall
fronds side by side. Every cluster grows from the bottom middle of its cell. Red and
green are the painted value; blue / red carries a random number per leaf (0.5 to 1),
which shaders/tree_recolor.gdshaderinc turns into a colour difference between leaves.
The small square in the middle of a sheet is solid, for the cores inside the crowns.
"""
import math
import os
import random
import struct
import sys
import zlib
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "textures", "leaves")
SIZE = 512
SS = 2                 # supersampling
CELL = 0.485           # share of the sheet a cell covers; the rest is a gutter


class Sheet:
    def __init__(self, w, h):
        self.w, self.h = w * SS, h * SS
        self.val = np.zeros((self.h, self.w), np.float32)
        self.hue = np.full((self.h, self.w), 0.5, np.float32)
        self.a = np.zeros((self.h, self.w), np.float32)

    def leaf(self, x, y, ang, length, width, shade, hue, profile, rib=0.16, fold=0.12):
        """One leaf from its stalk (x, y) along ang (0 = up). Units: cell widths, y up."""
        s = self.w
        px, py = x * s, self.h - y * s
        L, W = length * s, width * s
        r = L + 4
        x0, x1 = int(max(0, px - r)), int(min(self.w, px + r))
        y0, y1 = int(max(0, py - r)), int(min(self.h, py + r))
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        dx, dy = xx - px, yy - py
        ux, uy = math.sin(ang), -math.cos(ang)
        u = (dx * ux + dy * uy) / L
        v = (dx * -uy + dy * ux)
        half = W * 0.5 * profile(np.clip(u, 0, 1))
        inside = (u > 0) & (u < 1) & (np.abs(v) < half)
        # A soft dark halo first: the shadow this leaf throws on those under it.
        halo = (u > -0.05) & (u < 1.05) & (np.abs(v) < half + 0.012 * s)
        val, hu, al = self.val[y0:y1, x0:x1], self.hue[y0:y1, x0:x1], self.a[y0:y1, x0:x1]
        val[halo & ~inside] *= 0.58
        q = np.clip(np.abs(v) / np.maximum(half, 0.5), 0, 1)
        c = shade * (0.74 + 0.36 * u)                     # darker at the stalk
        c = c * (1 + np.where(v > 0, fold, -fold))        # one half catches the light
        c = c * (1 - 0.2 * q ** 4)                        # painted edge
        c = c * (1 + rib * np.exp(-(v / max(1.0, W * 0.06)) ** 2) * (1 - u))
        val[inside] = c[inside]
        hu[inside] = hue
        al[inside] = 1.0

    def twig(self, pts, width, shade=0.34):
        for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
            d = math.hypot(bx - ax, by - ay)
            self.leaf(ax, ay, math.atan2(bx - ax, by - ay), d * 1.08, width, shade, 0.35, lambda u: np.ones_like(u), 0, 0)

    def small(self):
        """Down to final size: value and hue averaged over the covered samples only."""
        def box(m):
            return m.reshape(self.h // SS, SS, self.w // SS, SS).mean((1, 3))
        a = box(self.a)
        k = np.maximum(a, 1e-4)
        return box(self.val * self.a) / k, box(self.hue * self.a) / k, a


def ovate(u):
    return np.maximum(np.sin(np.pi * np.clip(u, 0, 1) ** 0.72), 0) ** 0.85


def round_leaf(u):
    return np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1)) * (1 - 0.25 * u)


def lance(u):
    return np.sin(np.pi * np.clip(u, 0, 1) ** 0.6)


def curve(x, y, ang, length, bend, n):
    pts = [(x, y)]
    for i in range(n):
        a = ang + bend * (i + 0.5) / n
        x, y = x + math.sin(a) * length / n, y + math.cos(a) * length / n
        pts.append((x, y))
    return pts


def cluster(sh, rnd, twigs, leaf_len, leaf_w, profile, per_twig, droop=0.0, spread=1.15, splay=0.95):
    """Twigs fanning from the bottom middle, leaves in pairs along each, tips on top."""
    order = []
    for t in range(twigs):
        f = t / max(1, twigs - 1) * 2 - 1
        ang = f * spread + rnd.uniform(-0.1, 0.1)
        length = (0.74 - 0.27 * abs(f)) * rnd.uniform(0.88, 1.05)
        pts = curve(0.5 + 0.03 * f, 0.03, ang, length, -f * 0.35 + droop * f, per_twig)
        order.append((pts, ang))
    rnd.shuffle(order)
    for pts, _ in order:
        sh.twig(pts, 0.014)
    leaves = []
    for pts, _ in order:
        for i in range(1, len(pts)):
            (ax, ay), (bx, by) = pts[i - 1], pts[i]
            d = math.atan2(bx - ax, by - ay)
            along = i / (len(pts) - 1)
            sides = (-1, 1) if i < len(pts) - 1 else (-1, 0, 1)
            for s in sides:
                L = leaf_len * rnd.uniform(0.78, 1.15) * (0.85 + 0.25 * along)
                a = d + s * splay * rnd.uniform(0.7, 1.2) + droop * s
                leaves.append((along + rnd.uniform(-0.25, 0.25), bx, by, a, L))
    leaves.sort()
    for along, x, y, a, L in leaves:
        # Keep every tip inside the cell.
        for _ in range(6):
            tx, ty = x + math.sin(a) * L, y + math.cos(a) * L
            if 0.02 < tx < 0.98 and 0.01 < ty < 0.98:
                break
            L *= 0.82
        sh.leaf(x, y, a, L, L * leaf_w * rnd.uniform(0.88, 1.12), 0.5 + 0.24 * along + rnd.uniform(-0.15, 0.15), rnd.random(), profile)


def feathery(sh, rnd):
    """Acacia: many fine leaflets along thin stalks."""
    stalks = []
    for t in range(9):
        f = t / 8 * 2 - 1
        stalks.append(curve(0.5, 0.03, f * 1.25, (0.9 - 0.38 * abs(f)) * rnd.uniform(0.85, 1.0), -f * 0.5, 13))
    rnd.shuffle(stalks)
    for pts in stalks:
        sh.twig(pts, 0.01)
        hue, shade = rnd.random(), rnd.uniform(0.5, 0.74)
        for i in range(2, len(pts)):
            (ax, ay), (bx, by) = pts[i - 1], pts[i]
            d = math.atan2(bx - ax, by - ay)
            for s in (-1, 1):
                sh.leaf(bx, by, d + s * 1.05, 0.085 * rnd.uniform(0.85, 1.1), 0.036, shade + rnd.uniform(-0.05, 0.08),
                        min(1.0, max(0.0, hue + rnd.uniform(-0.2, 0.2))), round_leaf, 0.0)


def needles(sh, rnd):
    """Pine: a flat spray, side twigs shortening to the tip, all bristling."""
    twigs = [(curve(0.5, 0.0, 0.0, 0.92, 0.0, 12), 0.0)]
    for k in range(9):
        y = 0.06 + 0.085 * k
        for s in (-1, 1):
            L = (0.47 - 0.4 * (k / 9) ** 1.3) * rnd.uniform(0.85, 1.05)
            twigs.append((curve(0.5, y + rnd.uniform(-0.015, 0.015), s * 1.12, L, -s * 0.35, max(3, int(L * 24))), y))
    for pts, _ in reversed(twigs):
        sh.twig(pts, 0.013, 0.3)
        hue, shade = rnd.random(), rnd.uniform(0.48, 0.68)
        for i in range(1, len(pts)):
            (ax, ay), (bx, by) = pts[i - 1], pts[i]
            d = math.atan2(bx - ax, by - ay)
            f = i / (len(pts) - 1)
            for s in (-1, 1, -0.55, 0.55, 0):
                L = 0.082 * rnd.uniform(0.8, 1.15)
                sh.leaf(bx, by, d + s * 0.85, L, 0.018, shade + 0.14 * f + rnd.uniform(-0.07, 0.07),
                        min(1.0, max(0.0, hue + rnd.uniform(-0.15, 0.15))), lance, 0.0, 0.0)


def frond(sh, rnd):
    """Palm or fern leaf on a tall cell: leaflets in pairs off one rib, longest near the middle."""
    tall = sh.h / sh.w
    n = 34
    for i in range(n):
        t = (i + 0.5) / n
        y = 0.03 + t * (tall - 0.12)
        L = 0.5 * math.sin(math.pi * min(1.0, 0.12 + t * 0.86)) ** 0.6
        for s in (-1, 1):
            a = s * (1.2 - 0.75 * t) + rnd.uniform(-0.05, 0.05)
            sh.leaf(0.5, y, a, max(0.08, min(L * rnd.uniform(0.9, 1.04), 0.49 / max(0.3, abs(math.sin(a))))), 0.062,
                    0.52 + 0.14 * t + rnd.uniform(-0.07, 0.07), rnd.random(), lance, 0.12)
    sh.twig([(0.5, 0.0), (0.5, tall - 0.1)], 0.03, 0.74)


KINDS = {
    "broad": lambda s, r: cluster(s, r, 5, 0.225, 0.54, ovate, 4),
    "ashen": lambda s, r: cluster(s, r, 5, 0.31, 0.25, lance, 5, droop=0.25, splay=0.6),
    "bush": lambda s, r: cluster(s, r, 6, 0.165, 0.76, round_leaf, 5),
    "acacia": feathery,
    "pine": needles,
    "frond": frond,
}


def write_png(path, rgba):
    h, w, _ = rgba.shape
    raw = b"".join(b"\0" + rgba[y].tobytes() for y in range(h))
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) +
                chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def paint(kind):
    val = np.zeros((SIZE, SIZE), np.float32)
    hue = np.full((SIZE, SIZE), 0.5, np.float32)
    a = np.zeros((SIZE, SIZE), np.float32)
    c = int(SIZE * CELL)
    tall = kind == "frond"
    spots = [(0, 0), (SIZE - c, 0)] + ([] if tall else [(0, SIZE - c), (SIZE - c, SIZE - c)])
    for i, (x, y) in enumerate(spots):
        sh = Sheet(c, SIZE if tall else c)
        KINDS[kind](sh, random.Random("%s%d" % (kind, i)))
        v, hu, al = sh.small()
        h = al.shape[0]
        val[y:y + h, x:x + c], hue[y:y + h, x:x + c], a[y:y + h, x:x + c] = v, hu, al
    mean = float((val * a).sum() / a.sum())
    val *= 0.6 / mean                                      # the shader divides by 0.6
    val = np.where(a > 0.01, val, 0.6)
    hue = np.where(a > 0.01, hue, 0.5)
    m = SIZE // 2
    val[m - 6:m + 6, m - 6:m + 6], a[m - 6:m + 6, m - 6:m + 6], hue[m - 6:m + 6, m - 6:m + 6] = 0.6, 1.0, 0.5
    val = np.clip(val, 0.02, 1)
    out = np.stack([val, val, val * (0.5 + 0.5 * hue), a], -1)
    os.makedirs(OUT, exist_ok=True)
    write_png(os.path.join(OUT, kind + ".png"), (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))
    print(kind, "coverage %.2f" % float(a.mean()))


args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for k in args or KINDS:
    paint(k)
