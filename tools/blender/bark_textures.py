"""Paints the bark sheets the grove trees wear (assets/textures/bark/<kind>_paint.png, _normal.png).

  blender -b --factory-startup --python tools/blender/bark_textures.py [-- kind ...]

Bark is laid down like shingles: ridges and plates painted one over another, each with its
own tone, a lit left edge and a shadow on what lies under it. Sheets tile both ways, with the
grain running down. Paint: red = painted value (mean 0.5), green = height, blue = a random
number per ridge that shaders/tree_recolor.gdshaderinc turns into a colour difference.
Kinds: furrowed (broadleaf), gnarled (ashen, acacia, giants), plated (pine), palm, weathered
(dead wood). build_trees.py wraps them round trunks and branches with real UVs.
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from png_out import write_png

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "textures", "bark")
S = 1024


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(m, sx, sy):
    """Gaussian blur that wraps round the sheet."""
    fx, fy = np.fft.rfftfreq(S)[None, :], np.fft.fftfreq(S)[:, None]
    k = np.exp(-2 * np.pi ** 2 * ((fx * sx) ** 2 + (fy * sy) ** 2))
    return np.fft.irfft2(np.fft.rfft2(m) * k, s=(S, S)).astype(np.float32)


def grain(rng, sx, sy):
    """Tiling noise, sx by sy pixels, roughly 0 to 1."""
    n = blur(rng.standard_normal((S, S)), sx, sy)
    return np.clip(0.5 + n / n.std() * 0.22, 0, 1)


class Bark:
    def __init__(self, seed, base=0.16):
        self.rng = np.random.default_rng(seed)
        self.h = np.zeros((S, S), np.float32)
        self.v = np.full((S, S), base, np.float32)
        self.hue = np.full((S, S), 0.5, np.float32)
        self.rag = grain(self.rng, 9, 17) - 0.5       # ragged edges
        self.fine = grain(self.rng, 1.3, 26)          # fibres down the grain
        self.chip = grain(self.rng, 7, 12)

    def plate(self, cx, cy, length, width, z, tone, hue, wave=0.0, square=2.0, rag=0.5, dome=2.5, tilt=0.0, thick=0.35, flakes=0.0):
        """One ridge or plate, sizes in sheets. square: how blunt its ends are. tilt: lifts
        the top end (+) so the next row tucks under it."""
        rng = self.rng
        L, W = length * S / 2, width * S / 2
        m = int(L + 14)
        n = int(W * 1.5 + abs(wave) * S + 16)
        yy = np.arange(-m, m + 1)
        xx = np.arange(-n, n + 1)
        iy, ix = (int(cy * S) + yy) % S, (int(cx * S) + xx) % S
        at = np.ix_(iy, ix)
        t = (yy / L)[:, None]
        ph, ph2 = rng.uniform(0, 6.28, 2)
        mid = wave * S * (np.sin(t * 2.2 + ph) - np.sin(ph) + 0.35 * np.sin(t * 5.3 + ph2))
        half = W * np.clip(1 - np.abs(t) ** square, 0, 1) ** 0.6 * (1 + 0.13 * np.sin(t * 7 + ph2))
        half = half * np.clip(1 + rag * self.rag[at] * 1.6, 0.6, 1.4)
        off = xx[None, :] - mid
        d = np.abs(off) / np.maximum(half, 0.5)
        inside = (d < 1) & (np.abs(t) < 1)
        body = (1 - np.clip(d, 0, 1) ** dome) * (1 - np.clip(np.abs(t), 0, 1) ** 8)
        step = np.floor(self.chip[at] * 5) / 5 * flakes
        h = z + thick * (body ** 0.6) - tilt * t + step * 0.25
        old = self.h[at]
        put = inside & (h > old)
        # The shadow it throws right and down on what is already there.
        sh = (np.abs(off - 7) / np.maximum(half + 5, 0.5) < 1) & (np.abs(t - 7 / L) < 1.02) & ~put & (old < z + thick)
        v = self.v[at]
        v = np.where(sh, v * 0.78, v)
        side = np.clip(off / np.maximum(half, 1), -1, 1)
        edge = np.maximum(half, 0) - np.abs(off)          # pixels in from the edge
        rim = smooth(1, 4, edge) * (1 - smooth(6, 15, edge)) * smooth(8, 22, half)
        lit = tone * (1 - 0.2 * side) * (1 - 0.13 * t)
        lit = lit * (1 + rim * np.where(side < 0, 0.38, -0.25)) * (1 - 0.4 * (1 - smooth(0, 3, edge)))
        lit = lit * (1 + (step - flakes * 0.4) * 0.5)
        self.v[at] = np.where(put, lit, v)
        self.h[at] = np.where(put, h, old)
        self.hue[at] = np.where(put, hue, self.hue[at])

    def crack(self, cx, cy, length, width, wave=0.01, depth=0.35):
        """A dark split down the grain."""
        L, W = length * S / 2, max(1.5, width * S / 2)
        m, n = int(L) + 1, int(W * 3 + wave * S * 2 + 4)
        yy, xx = np.arange(-m, m + 1), np.arange(-n, n + 1)
        at = np.ix_((int(cy * S) + yy) % S, (int(cx * S) + xx) % S)
        t = (yy / L)[:, None]
        ph = self.rng.uniform(0, 6.28)
        off = xx[None, :] - wave * S * np.sin(t * 2.5 + ph)
        half = W * np.clip(1 - t * t, 0.001, 1)
        k = 1 - smooth(0.5, 1.2, np.abs(off) / half)
        lip = np.exp(-((off - half * 1.7) / (W * 0.6 + 1)) ** 2) * (np.abs(t) < 0.9)
        self.v[at] *= (1 - 0.75 * k) * (1 + 0.22 * lip)
        self.h[at] -= depth * k

    def rows(self, cols, rows, jitter=0.3):
        """Staggered places over the sheet, in random order."""
        rng = self.rng
        spots = [((c + (0.5 if r % 2 else 0) + rng.uniform(-jitter, jitter)) / cols, (r + rng.uniform(-jitter, jitter)) / rows)
                 for r in range(rows) for c in range(cols)]
        rng.shuffle(spots)
        return spots


def furrowed(b):
    r = b.rng
    for layer, (z, tone) in enumerate(((0.0, 0.42), (0.28, 0.62))):
        for x, y in b.rows(9 + layer, 4):
            b.plate(x, y, r.uniform(0.42, 0.74), r.uniform(0.085, 0.125) * (1.1 if layer == 0 else 0.9), z + r.uniform(0, 0.16),
                    tone * r.uniform(0.82, 1.18), r.random(), wave=r.uniform(-0.03, 0.03), square=2.0, rag=0.75, thick=0.4)
    for x, y in b.rows(9, 5, 0.5):
        b.crack(x, y, r.uniform(0.05, 0.16), 0.005, 0.006, 0.12)


def gnarled(b):
    r = b.rng
    for layer, (z, tone, n) in enumerate(((0.0, 0.4, 6), (0.25, 0.58, 6), (0.5, 0.68, 4))):
        for x, y in b.rows(n, 2 if layer < 2 else 3, 0.4):
            b.plate(x, y, r.uniform(0.75, 1.0) if layer < 2 else r.uniform(0.35, 0.6), r.uniform(0.13, 0.18) if layer < 2 else r.uniform(0.045, 0.08),
                    z + r.uniform(0, 0.18), tone * r.uniform(0.84, 1.16), r.random(), wave=r.uniform(0.03, 0.06) * r.choice((-1, 1)),
                    square=2.2, rag=0.3, thick=0.5, dome=2.0)
    for x, y in b.rows(10, 4, 0.5):
        b.crack(x, y, r.uniform(0.08, 0.26), 0.006, 0.014, 0.12)


def plated(b):
    r = b.rng
    for layer, (z, tone) in enumerate(((0.0, 0.44), (0.3, 0.64))):
        for x, y in b.rows(6, 7):
            b.plate(x, y, r.uniform(0.18, 0.3), r.uniform(0.15, 0.21), z + r.uniform(0, 0.2), tone * r.uniform(0.8, 1.2), r.random(),
                    wave=r.uniform(-0.008, 0.008), square=4.0, rag=0.6, dome=6.0, thick=0.3, flakes=0.5)


def palm(b):
    r = b.rng
    rows = 8
    for k in range(rows):
        for c in range(5):
            b.plate((c + (0.5 if k % 2 else 0) + r.uniform(-0.06, 0.06)) / 5, (k + r.uniform(-0.08, 0.08)) / rows, 0.21, r.uniform(0.21, 0.25),
                    0.3 + r.uniform(0, 0.03), 0.56 * r.uniform(0.86, 1.14), r.random(), square=3.0, rag=0.35, dome=3.5, tilt=0.3, thick=0.25)
    for x, y in b.rows(13, 8, 0.5):
        b.crack(x, y, r.uniform(0.05, 0.12), 0.004, 0.003, 0.1)


def weathered(b):
    r = b.rng
    warp = (blur(r.standard_normal((S, S)), 40, 130))
    warp = warp / warp.std() * 16
    lines = grain(r, 5, 190)
    thin = grain(r, 1.6, 120)
    xs = (np.arange(S)[None, :] + warp).astype(int) % S
    ys = np.arange(S)[:, None]
    lines, thin = lines[ys, xs], thin[ys, xs]
    b.h = (lines * 0.5 + thin * 0.14).astype(np.float32)
    b.v = (0.36 + 0.34 * lines + 0.16 * thin).astype(np.float32)
    b.hue = np.clip(grain(r, 34, 150), 0, 1).astype(np.float32)
    for x, y in b.rows(5, 3, 0.45):
        b.crack(x, y, r.uniform(0.25, 0.6), r.uniform(0.008, 0.018), 0.012, 0.5)
    for x, y in b.rows(9, 5, 0.5):
        b.crack(x, y, r.uniform(0.08, 0.2), 0.005, 0.006, 0.2)


# kind: (painter, seed, bump: sheet heights in pixels)
KINDS = {"furrowed": (furrowed, 3, 26.0), "gnarled": (gnarled, 8, 30.0), "plated": (plated, 5, 22.0), "palm": (palm, 12, 24.0),
         "weathered": (weathered, 21, 14.0)}


def paint(kind):
    fn, seed, bump = KINDS[kind]
    b = Bark(seed)
    fn(b)
    # Fibres, then hollows dark and proud edges light, as a brush would pick them out.
    h = b.h + (b.fine - 0.5) * 0.05
    cav = h - blur(h, 9, 14)
    v = b.v * (0.86 + 0.28 * b.fine) * (1 + np.clip(cav * 0.9, -0.5, 0.3))
    v = v * (0.9 + 0.2 * grain(b.rng, 60, 90))
    v = np.clip(v * 0.5 / v.mean(), 0, 1)
    hn = blur(h, 0.9, 1.2)
    lo, hi = np.percentile(hn, 1), np.percentile(hn, 99)
    height = np.clip((hn - lo) / (hi - lo), 0, 1)
    gx = (np.roll(hn, -1, 1) - np.roll(hn, 1, 1)) * 0.5 * bump
    gy = (np.roll(hn, -1, 0) - np.roll(hn, 1, 0)) * 0.5 * bump
    gx, gy = np.clip(gx, -1.6, 1.6), np.clip(gy, -1.6, 1.6)
    k = 1 / np.sqrt(gx * gx + gy * gy + 1)
    # Green up, as Godot reads normal maps.
    nrm = np.stack([-gx * k, gy * k, k], -1) * 0.5 + 0.5
    os.makedirs(OUT, exist_ok=True)
    write_png(os.path.join(OUT, kind + "_paint.png"), np.stack([v, height, blur(b.hue, 1.5, 1.5)], -1))
    write_png(os.path.join(OUT, kind + "_normal.png"), nrm)
    print(kind, "value %.2f to %.2f" % (np.percentile(v, 2), np.percentile(v, 98)))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for k in args or KINDS:
        paint(k)
