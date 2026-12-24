"""Park's own pieces (the City Figment style): the palm house, carousel, footbridge, steps, fountain, kiosk, beds and railings.

Run headless:  blender -b --factory-startup --python tools/blender/build_park.py -- [name ...]
Writes assets/models/doodads/buildings/pk_*.glb (fronts face -Y) and small pieces to town/pk_*.glb.
ParkBuilder.gd places them and knows BRIDGE and STEPS.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from build_residence import *  # noqa: E402,F403

BRIDGE = (9.0, 5.2, 1.0)        # length along X, width, rise
STEPS = (4.6, 5.0, 2.0)         # run toward -Y, width, rise
WHITEIRON = (0.86, 0.90, 0.86)
PALM = (0.05, 0.10, 0.05)


def bowl(b, mat, x, y, prof, sides=12, tint=PORTLAND):
    """Turned stone, [(radius, z)]: every band its own blocks, so rims and lips stay crisp."""
    for (ra, za), (rb, zb) in zip(prof, prof[1:]):
        for i in range(sides):
            a0, a1 = math.tau * i / sides, math.tau * (i + 1) / sides
            b.face(mat, [(x + ra * math.cos(a0), y + ra * math.sin(a0), za), (x + ra * math.cos(a1), y + ra * math.sin(a1), za),
                         (x + rb * math.cos(a1), y + rb * math.sin(a1), zb), (x + rb * math.cos(a0), y + rb * math.sin(a0), zb)], tint)


# ---------------------------------------------------------------- the palm house

def frond_shape(b, x, z, h, lean):
    """A palm's dark shape against the lit panes (y 0, drawn just outside them)."""
    b.face("leaf", [(x - 0.09, -0.03, z), (x + 0.09, -0.03, z), (x + lean + 0.05, -0.03, z + h), (x + lean - 0.05, -0.03, z + h)], PALM)
    for a in (-160, -135, -100, -70, -40, -15, 170, 10):
        r = math.radians(a + b.rnd.uniform(-8, 8))
        ln = h * b.rnd.uniform(0.32, 0.45)
        d, up = math.cos(r) * ln, abs(math.sin(r)) * ln * 0.45
        tx, tz = x + lean, z + h
        b.face("leaf", sorted_quad((tx, tz), (tx + d * 0.55, tz + up + ln * 0.12), (tx + d, tz + up * 0.4 - ln * 0.22), 0.13), PALM)


def sorted_quad(a, m, e, w):
    """Leaf a-m-e of half width w at its middle, wound to face -Y."""
    pts = [(a[0], a[1]), (m[0], m[1] - w), (e[0], e[1]), (m[0], m[1] + w)]
    area = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(pts, pts[1:] + pts[:1]))
    return [(x, -0.03, z) for x, z in (pts if area > 0 else pts[::-1])]


def glazed(b, w, z0, z1, n, rows, lit=0.8, shapes=0):
    """Glass wall from x 0 to w with white iron bars, y 0 the glass."""
    b.face("glass", [(0, 0, z0), (w, 0, z0), (w, 0, z1), (0, 0, z1)], grey(lit))
    for i in range(n + 1):
        x = w * i / n
        r = 0.06 if i % 2 == 0 else 0.03
        b.box("metal", (x - r, -0.12 if i % 2 == 0 else -0.07, z0), (x + r, 0, z1), WHITEIRON, skip="YzZ")
    for k in range(rows + 1):
        z = z0 + (z1 - z0) * k / rows
        b.box("metal", (0, -0.08, z - 0.035), (w, 0, z + 0.035), WHITEIRON, skip="YxX")
    for _ in range(shapes):
        h = (z1 - z0) * b.rnd.uniform(0.45, 0.75)
        frond_shape(b, b.rnd.uniform(0.9, w - 0.9), z0, h, b.rnd.uniform(-0.4, 0.4))


def vault(b, x0, x1, y0, y1, z, rise, n, ribs):
    """Barrel roof of glass along X on y0..y1, ribbed."""
    my, r = (y0 + y1) / 2, (y1 - y0) / 2
    arc = [(my - r * math.cos(math.pi * i / n), z + rise * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for (ya, za), (yb, zb) in zip(arc, arc[1:]):
        b.face("pane", [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)])
        b.beam("metal", (x0, ya, za), (x1, ya, za), 0.07, 0.07, WHITEIRON)
    for i in range(ribs + 1):
        x = x0 + (x1 - x0) * i / ribs
        for (ya, za), (yb, zb) in zip(arc, arc[1:]):
            b.beam("metal", (x, ya, za), (x, yb, zb), 0.1 if i % 2 == 0 else 0.05, 0.12, WHITEIRON)
    b.box("metal", (x0, my - 0.12, z + rise), (x1, my + 0.12, z + rise + 0.5), VERDIGRIS, skip="z")
    for i in range(round((x1 - x0) / 0.6)):
        x = x0 + 0.3 + i * 0.6
        b.cyl("metal", x, my, z + rise + 0.5, z + rise + 0.85, 0.07, 0.01, 4, BRASS, cap=False)


def pk_palmhouse():
    """Great glasshouse: a dome over the middle, two barrel-roofed wings, palms dark against the lit glass."""
    b = Build("pk_palmhouse", 501)
    for lo, hi in (((-13.0, -2.6), (13.0, 5.4)), ((-4.6, -4.6), (4.6, 5.4))):
        b.box("cutstone", (*lo, FOOT), (*hi, 0.9), PORTLAND, skip="z")
        b.box("cutstone", (lo[0] - 0.1, lo[1] - 0.1, 0.9), (hi[0] + 0.1, hi[1] + 0.1, 1.05), grey(0.95), skip="z")
    top = 5.2
    for s in (-1, 1):
        x0 = -12.8 if s < 0 else 4.4
        with b.at(x0, -2.4):
            glazed(b, 8.4, 1.05, top, 10, 3, 0.85, 3)
        with b.at(s * 12.8, -2.4 if s > 0 else 5.2, 0, 90 * s):
            glazed(b, 7.6, 1.05, top, 8, 3, 0.7, 1)
        b.box("metal", (min(x0, x0 + 8.4), -2.62, top), (max(x0, x0 + 8.4), -2.3, top + 0.35), VERDIGRIS)
        x1 = x0 + 8.4
        vault(b, x0, x1, -2.4, 5.2, top + 0.3, 3.6, 8, 8)
        arc = [(1.4 - 3.8 * math.cos(math.pi * i / 8), top + 0.3 + 3.6 * math.sin(math.pi * i / 8)) for i in range(9)]
        pts = [(s * 12.8, y, z) for y, z in arc]
        b.face("pane", pts if s < 0 else pts[::-1])
        for a in range(1, 8):
            b.beam("metal", (s * 12.82, 1.4, top + 0.3), (s * 12.82, *arc[a]), 0.05, 0.06, WHITEIRON)
        with b.at(0, 5.2, 0, 180):              # plain back
            b.box("brick", (-12.8 if s < 0 else 4.4, -0.05, 0.9), (-4.4 if s < 0 else 12.8, 0.05, top + 0.3), STOCK, skip="z")
    # The middle: eight-sided drum, two tiers, dome and lantern.
    r, cy = 4.9, 0.4
    c = [(r * math.cos(math.tau * (i + 0.5) / 8), cy + r * math.sin(math.tau * (i + 0.5) / 8)) for i in range(8)]
    h1, h2 = 7.4, 10.0
    for i in range(8):
        p, q = c[i], c[(i + 1) % 8]
        turn = math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))
        w = math.dist(p, q)
        back = 0.3 < (p[1] + q[1]) / 2 - cy
        with b.at(p[0], p[1], 0, turn):
            if i == 5:                          # the way in: doors under a fan light
                for x in (0.0, w - 0.75):
                    b.box("cutstone", (x, -0.3, FOOT), (x + 0.75, 0.1, 4.3), PORTLAND, skip="z")
                b.box("glass", (0.75, -0.02, 3.45), (w - 0.75, 0.05, 4.3), grey(0.9), skip="Y")
                for s in (0, 1):
                    x = 0.8 + s * (w - 1.6) / 2
                    x1 = x + (w - 1.6) / 2 - 0.04
                    b.box("timber", (x, -0.06, 0.9), (x1, 0.04, 3.4), (0.22, 0.42, 0.34))
                    b.box("glass", (x + 0.18, -0.09, 1.9), (x1 - 0.18, -0.05, 3.2), grey(0.9), skip="Y")
                b.box("cutstone", (-0.1, -0.5, 4.3), (w + 0.1, 0.1, 4.75), PORTLAND)
                clock(b, w / 2, -0.35, 5.6, 0.62)
                glazed(b, w, 4.75, h1, 4, 1, 0.8)
                steps(b, w / 2, -0.3, 0.9, 3.2, 5, "cutstone", grey(0.95), 0.18, 0.3)
                for x in (0.35, w - 0.35):
                    b.bracket_lamp(x, -0.3, 3.6, 0.5, "aether")
            else:
                glazed(b, w, 1.05, h1, 6, 4, 0.55 if back else 0.9, 0 if back else 1)
            b.box("metal", (-0.12, -0.2, h1), (w + 0.12, 0.1, h1 + 0.4), VERDIGRIS)
    prof = [(r, h1 + 0.4), (r * 0.82, h1 + 1.5)]
    dome = [(3.7, h2 - 0.9), (3.7, h2 + 0.6), (3.5, h2 + 2.0), (2.9, h2 + 3.3), (1.95, h2 + 4.4), (0.9, h2 + 5.0)]
    for ring in (prof, dome):
        for (ra, za), (rb, zb) in zip(ring, ring[1:]):
            for i in range(16):
                a0, a1 = math.tau * (i + 0.5) / 16, math.tau * (i + 1.5) / 16
                f = [(ra * math.cos(a0), cy + ra * math.sin(a0), za), (ra * math.cos(a1), cy + ra * math.sin(a1), za),
                     (rb * math.cos(a1), cy + rb * math.sin(a1), zb), (rb * math.cos(a0), cy + rb * math.sin(a0), zb)]
                b.face("pane", f)
                b.beam("metal", f[0], f[3], 0.09, 0.12, WHITEIRON)
                b.beam("metal", f[0], f[1], 0.06, 0.06, WHITEIRON)
    b.cyl("metal", 0, cy, h2 + 4.95, h2 + 5.2, 1.15, sides=12, tint=VERDIGRIS)
    b.cyl("aether", 0, cy, h2 + 5.2, h2 + 6.4, 0.6, sides=8)
    b.cyl("metal", 0, cy, h2 + 6.4, h2 + 7.5, 0.95, 0.05, 12, VERDIGRIS)
    b.cyl("metal", 0, cy, h2 + 7.4, h2 + 8.6, 0.07, 0.01, 6, BRASS)
    b.light("aether", 0, -5.6, 5.0, 14)
    b.light("amber", -8.6, -4.0, 3.2, 11)
    b.light("amber", 8.6, -4.0, 3.2, 11)
    # Beds along the plinth, urns at the steps, boiler flue at the back.
    for s in (-1, 1):
        p, q = sorted((s * 5.2, s * 12.6))
        hedge(b, p, -3.5, q, -2.95, 0.55, 0.0)
        for k in range(7):
            flowers(b, s * (5.6 + k * 1.1), -3.85, 0.0, 4, 0.3, 0.34)
        urn(b, s * 2.7, -5.3)
    stack(b, 9.0, 4.4, 5.0, 12.5, 0.38, IRON)
    return b


# ---------------------------------------------------------------- features

def urn(b, x, y, z=0.0):
    """Stone urn of flowers on a plinth, about 1.5 m."""
    b.box("cutstone", (x - 0.36, y - 0.36, z - 0.3), (x + 0.36, y + 0.36, z + 0.55), PORTLAND, skip="z")
    bowl(b, "cutstone", x, y, [(0.2, z + 0.55), (0.13, z + 0.68), (0.34, z + 0.88), (0.42, z + 1.08), (0.48, z + 1.1), (0.48, z + 1.18), (0.36, z + 1.18), (0.36, z + 1.1)], 10)
    b.cyl("soil", x, y, z + 1.0, z + 1.12, 0.37, sides=10, tint=grey(0.7))
    for k in range(3):
        a = math.tau * k / 3
        flowers(b, x + 0.16 * math.cos(a), y + 0.16 * math.sin(a), z + 1.1, 4, 0.2, 0.34)


def beast(b, tint):
    """A clockwork charger on its pole, facing +X, hung about z 1."""
    b.cyl("metal", 0, 0, 0.35, 3.3, 0.035, sides=6, tint=BRASS)
    b.tube("stucco", [(-0.55, 0, 1.12), (-0.42, 0, 1.17), (0, 0, 1.12), (0.4, 0, 1.2), (0.52, 0, 1.24)], [0.1, 0.23, 0.2, 0.23, 0.1], 8, tint)
    b.tube("stucco", [(0.42, 0, 1.24), (0.66, 0, 1.62), (0.74, 0, 1.74)], [0.17, 0.11, 0.1], 7, tint)
    b.tube("stucco", [(0.68, 0, 1.76), (0.98, 0, 1.58)], [0.11, 0.06], 7, tint)
    for x, dx in ((-0.42, -0.3), (0.4, 0.34)):
        for y in (-0.13, 0.13):
            k = dx * (1 if y > 0 else 0.55)
            b.tube("stucco", [(x, y, 1.1), (x + k, y, 0.82), (x + k * 0.8, y, 0.52)], [0.09, 0.055, 0.045], 6, tint)
    b.beam("metal", (0.46, 0, 1.44), (0.7, 0, 1.86), 0.03, 0.12, BRASS)
    b.tube("metal", [(-0.55, 0, 1.18), (-0.76, 0, 1.06), (-0.8, 0, 0.74)], [0.05, 0.05, 0.015], 5, BRASS)
    b.box("hide", (-0.2, -0.2, 1.28), (0.18, 0.2, 1.38), (0.55, 0.16, 0.13))


def pk_carousel():
    """Steam gallopers under a striped tilt, standing still."""
    b = Build("pk_carousel", 502)
    r = 4.0
    lathe(b, "timber", 0, 0, [(r + 0.15, -0.6), (r + 0.15, 0.32), (0.1, 0.33)], 16, (0.8, 0.62, 0.5))
    for i in range(16):                         # rounding boards, tilt, lamps
        a0, a1 = math.tau * i / 16, math.tau * (i + 1) / 16
        p, q = (r * math.cos(a0), r * math.sin(a0)), (r * math.cos(a1), r * math.sin(a1))
        t = (0.62, 0.13, 0.11) if i % 2 else (0.95, 0.90, 0.78)
        k = 1.06
        b.face("linen", [(p[0] * k, p[1] * k, 3.95), (q[0] * k, q[1] * k, 3.95), (q[0] * 0.13, q[1] * 0.13, 5.7), (p[0] * 0.13, p[1] * 0.13, 5.7)], t)
        b.face("linen", [(q[0] * k, q[1] * k, 3.95), (p[0] * k, p[1] * k, 3.95), (p[0] * 0.13, p[1] * 0.13, 5.6), (q[0] * 0.13, q[1] * 0.13, 5.6)], mul(t, 0.5))
        b.face("stucco", [(p[0] * k, p[1] * k, 3.35), (q[0] * k, q[1] * k, 3.35), (q[0] * k, q[1] * k, 4.0), (p[0] * k, p[1] * k, 4.0)], (0.10, 0.36, 0.34))
        b.face("stucco", [(q[0] * k, q[1] * k, 3.35), (p[0] * k, p[1] * k, 3.35), (p[0] * k, p[1] * k, 4.0), (q[0] * k, q[1] * k, 4.0)], (0.10, 0.20, 0.18))
        m = ((p[0] + q[0]) / 2 * 1.07, (p[1] + q[1]) / 2 * 1.07)
        b.cyl("glass", m[0], m[1], 3.5, 3.72, 0.08, sides=6)
        b.beam("metal", (p[0] * k, p[1] * k, 4.02), (q[0] * k, q[1] * k, 4.02), 0.09, 0.09, BRASS)
        b.beam("metal", (p[0] * k, p[1] * k, 3.34), (q[0] * k, q[1] * k, 3.34), 0.07, 0.07, BRASS)
    # Engine in the middle: mirrored drum, organ pipes, chimney.
    b.cyl("coachwork", 0, 0, 0.3, 3.5, 1.05, sides=10, tint=(0.45, 0.12, 0.12))
    for i in range(10):
        a = math.tau * (i + 0.5) / 10
        with b.at(1.02 * math.cos(a), 1.02 * math.sin(a), 0, math.degrees(a) + 90):
            b.box("metal", (-0.22, -0.04, 1.1), (0.22, 0, 2.7), BRASS if i % 2 else grey(0.9), skip="Y")
    for k in range(5):
        b.cyl("metal", -0.4 + 0.2 * k, -1.16, 0.6, 1.9 + 0.25 * (2 - abs(k - 2)), 0.08, sides=6, tint=BRASS)
    b.cyl("metal", 0, 0, 5.5, 6.3, 0.35, 0.28, 10, BRASS)
    b.cyl("metal", 0, 0, 6.3, 6.6, 0.45, 0.4, 10, IRON)
    paints = ((0.95, 0.92, 0.84), (0.16, 0.24, 0.44), (0.62, 0.16, 0.13), (0.84, 0.62, 0.26))
    for i in range(8):
        a = math.tau * i / 8
        up = 0.22 if i % 2 else 0.0
        with b.at(3.0 * math.cos(a), 3.0 * math.sin(a), up, math.degrees(a) + 90):
            beast(b, paints[i % 4])
    b.light("amber", 0, -4.6, 3.2, 10)
    b.light("amber", 0, 4.6, 3.2, 10)
    return b


def pk_bridge():
    """Iron arched footbridge, long axis X, over the stream; its deck is walked on."""
    b = Build("pk_bridge", 503)
    (ln, w, rise), n = BRIDGE, 12
    hx, hy = ln / 2, w / 2

    def z(x):
        return rise * (1 - (x / hx) ** 2) + 0.05
    xs = [-hx + ln * i / n for i in range(n + 1)]
    for x0, x1 in zip(xs, xs[1:]):
        z0, z1 = z(x0), z(x1)
        b.face("plank", [(x0, -hy, z0), (x1, -hy, z1), (x1, hy, z1), (x0, hy, z0)], (0.9, 0.78, 0.66), along=(0, 1, 0))
        b.face("plank", [(x0, hy, z0 - 0.12), (x1, hy, z1 - 0.12), (x1, -hy, z1 - 0.12), (x0, -hy, z0 - 0.12)], grey(0.45))
        for s in (-1, 1):
            y = s * hy
            b.beam("metal", (x0, y, z0 - 0.12), (x1, y, z1 - 0.12), 0.14, 0.34, VERDIGRIS)
            b.beam("metal", (x0, y, z0 + 1.05), (x1, y, z1 + 1.05), 0.08, 0.08, VERDIGRIS)
            b.beam("metal", (x0, y, z0 + 0.25), (x1, y, z1 + 0.25), 0.04, 0.04, VERDIGRIS)
            b.beam("metal", (x0, y, z0 + 0.25), (x1, y, z1 + 1.02), 0.03, 0.03, VERDIGRIS)
            b.beam("metal", (x0, y, z0 + 1.02), (x1, y, z1 + 0.25), 0.03, 0.03, VERDIGRIS)
            b.box("metal", (x0 - 0.03, y - 0.03, z0), (x0 + 0.03, y + 0.03, z0 + 1.05), VERDIGRIS, skip="zZ")
    for sx in (-1, 1):
        for s in (-1, 1):
            x, y = sx * (hx - 0.1), s * (hy + 0.05)
            b.box("cutstone", (x - 0.3, y - 0.3, FOOT), (x + 0.3, y + 0.3, 1.25), PORTLAND, skip="z")
            b.box("cutstone", (x - 0.37, y - 0.37, 1.25), (x + 0.37, y + 0.37, 1.42), PORTLAND)
            b.cyl("metal", x, y, 1.42, 1.75, 0.07, 0.05, 6, VERDIGRIS)
            b.cyl("glass", x, y, 1.75, 2.12, 0.15, 0.19, 8)
            b.cyl("metal", x, y, 2.12, 2.4, 0.27, 0.02, 8, VERDIGRIS)
        b.light("amber", sx * hx, 0, 2.2, 8)
    return b


def pk_steps():
    """A flight up a terrace: top edge at y 0 and z 0, coming down toward -Y; walls and urns at the sides."""
    b = Build("pk_steps", 504)
    run_, w, rise = STEPS
    n = 12
    for i in range(n):
        y0 = -run_ + run_ * i / n
        b.box("cutstone", (-w / 2, y0, -rise - 0.8), (w / 2, 0.6 if i == n - 1 else y0 + run_ / n + 0.02, -rise + rise * (i + 1) / n + 0.03), grey(0.98), skip="z")
    for s in (-1, 1):
        p, q = sorted((s * w / 2, s * (w / 2 + 0.5)))
        side = [(-run_ - 0.3, -rise - 0.8), (0.8, -rise - 0.8), (0.8, 0.45), (-run_ - 0.3, -rise + 0.45)]
        for x, flip in ((p, False), (q, True)):
            f = [(x, y, z) for y, z in side]
            b.face("cutstone", f if flip else f[::-1], PORTLAND)
        b.face("cutstone", [(p, -run_ - 0.3, -rise - 0.8), (q, -run_ - 0.3, -rise - 0.8), (q, -run_ - 0.3, -rise + 0.45), (p, -run_ - 0.3, -rise + 0.45)], PORTLAND)
        b.face("cutstone", [(q, 0.8, -rise - 0.8), (p, 0.8, -rise - 0.8), (p, 0.8, 0.45), (q, 0.8, 0.45)], PORTLAND)
        m = (p + q) / 2
        b.beam("cutstone", (m, -run_ - 0.35, -rise + 0.5), (m, 0.85, 0.5), 0.66, 0.14, grey(1.0))
        urn(b, s * (w / 2 + 0.25), -run_ - 0.72, -rise)
        urn(b, s * (w / 2 + 0.25), 1.2, 0.0)
    return b


def pk_fountain():
    """Two-tiered fountain with an Aether jet in a round basin."""
    b = Build("pk_fountain", 505)
    hoop(b, "cutstone", 2.9, -0.6, 0.62, 0.36, 16, PORTLAND)
    hoop(b, "cutstone", 2.9, 0.62, 0.74, 0.5, 16, grey(1.0))
    b.cyl("cutstone", 0, 0, -0.4, 0.12, 2.85, sides=16, tint=grey(0.6))
    b.cyl("water", 0, 0, 0.3, 0.46, 2.75, sides=16)
    bowl(b, "cutstone", 0, 0, [(0.75, 0.1), (0.6, 0.65), (0.3, 0.85), (0.3, 1.4), (0.55, 1.5), (1.35, 1.8), (1.5, 1.85), (1.5, 2.02), (1.32, 2.02), (1.32, 1.86)], 14)
    b.cyl("water", 0, 0, 1.86, 1.94, 1.34, sides=14)
    bowl(b, "metal", 0, 0, [(0.24, 1.86), (0.14, 2.1), (0.16, 2.55), (0.62, 2.8), (0.7, 2.84), (0.7, 2.94), (0.1, 2.88)], 12, VERDIGRIS)
    b.cyl("metal", 0, 0, 2.88, 3.1, 0.12, 0.09, 8, BRASS)
    b.tube("aether", [(0, 0, 3.05), (0, 0, 3.6), (0, 0, 4.0)], [0.05, 0.12, 0.01], 6)
    for i in range(8):                          # threads of water falling from the bowl
        a = math.tau * i / 8
        c, s = math.cos(a), math.sin(a)
        b.tube("water", [(c * 1.46, s * 1.46, 1.98), (c * 1.66, s * 1.66, 1.6), (c * 1.78, s * 1.78, 0.44)], [0.04, 0.05, 0.07], 5, cap=False)
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        with b.at(2.0 * math.cos(a), 2.0 * math.sin(a), 0.4, math.degrees(a)):
            b.tube("metal", [(0.1, 0, 0), (0.05, 0, 0.35), (-0.2, 0, 0.5)], [0.14, 0.1, 0.05], 7, VERDIGRIS)
    b.light("aether", 0, -1.9, 2.6, 9)
    return b


def pk_kiosk():
    """Tea pavilion: eight-sided, hatches open, urn and cups on the counter, striped blinds."""
    b = Build("pk_kiosk", 506)
    r = 2.1
    c = [(r * math.cos(math.tau * (i + 0.5) / 8), r * math.sin(math.tau * (i + 0.5) / 8)) for i in range(8)]
    b.cyl("cutstone", 0, 0, -0.6, 0.12, r + 0.3, sides=8, tint=PORTLAND)
    for i in range(8):
        p, q = c[i], c[(i + 1) % 8]
        w = math.dist(p, q)
        with b.at(p[0], p[1], 0, math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))):
            b.box("plank", (0, -0.06, 0.1), (w, 0.06, 1.05), (0.30, 0.50, 0.42), skip="xX")
            b.box("timber", (-0.05, -0.14, 0.0), (0.09, 0.06, 2.75), (0.85, 0.80, 0.68))
            if i in (0, 2, 4, 5, 6):
                b.box("timber", (0, -0.32, 1.05), (w, 0.12, 1.13), (1.0, 0.85, 0.65))
                b.face("glass", [(0, 0.3, 1.13), (w, 0.3, 1.13), (w, 0.3, 2.7), (0, 0.3, 2.7)], grey(0.6))
                for k in range(6):              # blind
                    t = (0.62, 0.13, 0.11) if k % 2 else (0.95, 0.90, 0.78)
                    u, v = w * k / 6, w * (k + 1) / 6
                    f = [(u, -0.85, 2.3), (v, -0.85, 2.3), (v, -0.05, 2.72), (u, -0.05, 2.72)]
                    b.face("linen", f, t)
                    b.face("linen", f[::-1], mul(t, 0.6))
            else:
                b.box("plank", (0, -0.05, 1.05), (w, 0.05, 2.75), (0.30, 0.50, 0.42), skip="xXzZ")
            if i == 5:
                lathe(b, "metal", w * 0.3, -0.1, [(0.12, 1.13), (0.17, 1.3), (0.15, 1.55), (0.05, 1.66)], 10, BRASS)
                for k in range(3):
                    b.cyl("stucco", w * 0.6 + k * 0.14, -0.18, 1.13, 1.22, 0.04, 0.05, 6, (0.96, 0.95, 0.92))
    b.cyl("timber", 0, 0, 2.7, 2.95, r + 0.15, sides=8, tint=(0.85, 0.80, 0.68))
    spire(b, "metal", 0, 0, r * 1.2, 2.95, 4.7, 8, (0.42, 0.72, 0.62), 1.2)
    b.cyl("metal", 0, 0, 4.6, 5.3, 0.1, 0.02, 6, BRASS)
    stack(b, 0.9, 0.6, 3.4, 4.9, 0.12, IRON)
    b.light("amber", 0, -2.7, 2.1, 8)
    return b


def pk_armillary():
    """Brass armillary sundial on a stepped plinth."""
    b = Build("pk_armillary", 507)
    for k, (s, z0, z1) in enumerate(((1.3, -0.5, 0.2), (1.0, 0.2, 0.4), (0.45, 0.4, 1.5), (0.55, 1.5, 1.66))):
        b.box("cutstone", (-s, -s, z0), (s, s, z1), PORTLAND, skip="z")
    b.cyl("metal", 0, 0, 1.66, 2.0, 0.16, 0.08, 8, BRASS)
    z = 3.0
    for ax, r in (((0, 0, 1), 1.0), ((0, 1, 0), 1.04), ((1, 0, 0), 1.0), ((0.4, 0, 0.92), 0.86)):
        b.ring("metal", (0, 0, z), ax, r, 0.08, 20, BRASS if r != 1.0 else COPPER)
    b.tube("metal", [(-0.55, 0, z - 0.95), (0.55, 0, z + 0.95)], 0.03, 6, IRON)
    b.cyl("aether", 0, 0, z - 0.16, z + 0.16, 0.16, sides=8)
    b.light("aether", 0, -1.2, 2.6, 7)
    return b


# ---------------------------------------------------------------- small pieces

def pk_bed():
    """Round flower bed in a low stone ring, a clipped cone in the middle."""
    b = Build("pk_bed", 512)
    hoop(b, "cutstone", 1.5, -0.3, 0.28, 0.2, 12, PORTLAND)
    b.cyl("soil", 0, 0, -0.1, 0.2, 1.42, sides=12, tint=grey(0.7))
    for k in range(3):
        b.cyl("leaf", 0, 0, 0.15 + k * 0.42, 0.6 + k * 0.42, 0.5 - k * 0.14, 0.38 - k * 0.12, 8, b.tone(HEDGE, 0.2))
    for k in range(13):
        a = math.tau * k / 13
        flowers(b, 1.02 * math.cos(a), 1.02 * math.sin(a), 0.2, 4, 0.24, 0.34)
    return b


def pk_railing(w=10.0, name="pk_railing"):
    """Park railing with a clipped hedge behind (+Y)."""
    b = Build(name, 513)
    h = w / 2
    b.box("cutstone", (-h, -0.18, -0.5), (h, 0.18, 0.3), PORTLAND, skip="z")
    for z in (0.55, 1.75):
        b.box("metal", (-h, -0.03, z - 0.03), (h, 0.03, z + 0.03), IRON, skip="xX")
    n = round(w / 0.25)
    for i in range(n):
        x = -h + 0.125 + i * 0.25
        b.box("metal", (x - 0.016, -0.016, 0.3), (x + 0.016, 0.016, 1.9), IRON, skip="zZ")
        b.cyl("metal", x, 0, 1.9, 2.06, 0.035, 0.0, 4, BRASS, cap=False)
    for x in ((-h + 0.05, 0.0, h - 0.05) if w > 4 else (0.0,)):
        b.box("metal", (x - 0.06, -0.06, 0.3), (x + 0.06, 0.06, 2.1), IRON, skip="z")
        b.cyl("metal", x, 0, 2.1, 2.32, 0.09, 0.02, 6, BRASS)
    hedge(b, -h, 0.25, h, 0.95, 1.15, -0.3)
    return b


def pk_railing_short():
    return pk_railing(2.0, "pk_railing_short")


def pk_gate():
    """Ten metres of park gate: tall iron leaves, shut, between lamp-topped piers under an arch."""
    b = Build("pk_gate", 508)
    for s in (-1, 1):
        for x, h, w in ((2.4, 4.0, 0.5), (4.65, 2.7, 0.35)):
            x *= s
            b.box("cutstone", (x - w, -w, FOOT), (x + w, w, h), PORTLAND, skip="z")
            b.box("cutstone", (x - w - 0.12, -w - 0.12, 0.0), (x + w + 0.12, w + 0.12, 0.45), grey(0.95), skip="z")
            b.box("cutstone", (x - w - 0.12, -w - 0.12, h), (x + w + 0.12, w + 0.12, h + 0.2), grey(1.0))
            if w > 0.4:
                b.cyl("metal", x, 0, h + 0.2, h + 0.55, 0.12, 0.08, 8, VERDIGRIS)
                b.cyl("glass", x, 0, h + 0.55, h + 1.2, 0.24, 0.32, 8)
                b.cyl("metal", x, 0, h + 1.2, h + 1.6, 0.42, 0.04, 8, VERDIGRIS)
        for a, c, z1 in ((0.03, 1.88, 3.2), (2.92, 4.28, 2.2)):
            n = round((c - a) / 0.21)
            for i in range(n + 1):
                x = s * (a + (c - a) * i / n)
                top = z1 - (0.7 * (abs(x) / 1.9) ** 2 if z1 > 3 else 0)
                b.box("metal", (x - 0.018, -0.018, 0.08), (x + 0.018, 0.018, top), IRON, skip="zZ")
                b.cyl("metal", x, 0, top, top + 0.18, 0.04, 0.0, 4, BRASS, cap=False)
            p, q = sorted((s * a, s * c))
            for z in (0.12, 1.15, 1.35, z1 - 0.85):
                b.box("metal", (p, -0.03, z - 0.03), (q, 0.03, z + 0.03), IRON)
        b.ring("metal", (s * 0.95, 0, 1.85), (0, 1, 0), 0.34, 0.035, 14, BRASS)
        b.light("amber", s * 2.4, 1.0, 4.4, 9)
    arc = [(-2.3 + 4.6 * i / 10, 4.1 + 1.1 * math.sin(math.pi * i / 10)) for i in range(11)]
    for (xa, za), (xb, zb) in zip(arc, arc[1:]):
        b.beam("metal", (xa, 0, za), (xb, 0, zb), 0.09, 0.12, VERDIGRIS)
        b.beam("metal", (xa, 0, za - 0.45), (xb, 0, zb - 0.45), 0.06, 0.08, VERDIGRIS)
        b.beam("metal", (xa, 0, za - 0.45), (xb, 0, zb), 0.035, 0.035, VERDIGRIS)
    gear_z = 5.35
    b.ring("metal", (0, 0, gear_z), (0, 1, 0), 0.42, 0.1, 14, BRASS)
    b.cyl("aether", 0, 0, gear_z - 0.2, gear_z + 0.2, 0.17, sides=8)
    return b


TOWN_PK = ("pk_bed", "pk_armillary")
PARK = {f.__name__: f for f in (pk_palmhouse, pk_carousel, pk_bridge, pk_steps, pk_fountain, pk_kiosk, pk_armillary, pk_bed, pk_railing, pk_railing_short, pk_gate)}

if __name__ == "__main__":
    export(PARK, lambda name: "town" if name in TOWN_PK else "buildings")
