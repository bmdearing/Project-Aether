"""Loose props: rusted scrap for the industrial city, and what stands about on Holdings. Original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_props.py -- [name ...]
Writes assets/models/doodads/props/<name>.glb (the foundry goes to buildings/). Built from building_kit.py and
prop_kit.py, textures from building_textures.py and prop_textures.py. The front faces -Y, z 0 is the ground.
TARGETS at the bottom lists every prop.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from prop_kit import *  # noqa: E402,F403
from build_buildings import barrel, cart, crate, rail_track  # noqa: E402

DOODADS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "doodads")


# ---------------------------------------------------------------- industrial scrap

def bit_plate(b):
    sheet(b, b.rnd.uniform(0.7, 1.5), b.rnd.uniform(0.5, 1.0), tint=rusty(b), nx=3, ny=2, bend=0.2)


def bit_tin(b):
    sheet(b, b.rnd.uniform(0.9, 1.6), b.rnd.uniform(0.6, 0.9), "corrugated", tint=rusty(b), nx=3, ny=2, bend=0.25)


def bit_pipe(b):
    k = b.rnd.uniform(0.5, 1.1)
    pipe(b, (-k, 0, 0.05), (k, 0, 0.1), b.rnd.uniform(0.06, 0.13), rusty(b), sides=8, flange=b.rnd.random() < 0.6)


def bit_beam(b):
    k = b.rnd.uniform(0.6, 1.2)
    t, s = rusty(b), b.rnd.uniform(0.14, 0.2)
    for z, w, h in ((-s * 0.42, s, s * 0.16), (s * 0.42, s, s * 0.16), (0, s * 0.16, s * 0.7)):
        b.beam("rust", (-k, 0, z), (k, 0, z), w, h, t)


def bit_gear(b):
    gear(b, b.rnd.uniform(0.25, 0.5), 0.1, b.rnd.choice((8, 10, 12)), 4, tint=rusty(b))


def bit_rod(b):
    k = b.rnd.uniform(0.5, 1.0)
    b.tube("rust", [(-k, 0, 0), (0, b.rnd.uniform(-0.2, 0.2), b.rnd.uniform(0, 0.25)), (k, 0, 0)], 0.025, 5, rusty(b))


def heap(b, m, plates, tins, pipes, beams, gears, rods, small):
    m.skin(b, "rust", (0.5, 0.45, 0.42), 6, 16, 0.25)
    lie(b, m, bit_beam, beams, 0.75, -0.05, 20)
    lie(b, m, bit_plate, plates, 1.0, -0.05, 14)
    lie(b, m, bit_tin, tins, 0.85, -0.05, 25)
    lie(b, m, bit_pipe, pipes, 0.85, -0.05, 25)
    lie(b, m, bit_gear, gears, 0.85, -0.05, 35)
    lie(b, m, bit_rod, rods, 0.8, -0.05, 40)
    for _ in range(small):
        p, _n = m.spot(b.rnd, 1.15)
        chunk(b, "rust", p, b.rnd.uniform(0.06, 0.14), rusty(b), 0.5)


def scrap_heap_large():
    b = Build("scrap_heap_large", 21)
    heap(b, Mound(2.3, 1.9, 1.7, 2, 0.3), 24, 9, 9, 7, 4, 8, 30)
    # A flywheel and a boiler end sunk into it, to read from far off.
    with frame(b, Matrix.Translation((-0.9, -0.7, 1.15)) @ Matrix.Rotation(math.radians(62), 4, "X") @ Matrix.Rotation(0.4, 4, "Y")):
        gear(b, 0.95, 0.16, 20, 6, tint=RUST[0])
    with frame(b, Matrix.Translation((1.1, 0.2, 1.0)) @ Matrix.Rotation(math.radians(58), 4, "Y")):
        pipe(b, (0, 0, -0.8), (0, 0, 1.0), 0.48, RUST[2], "rustplate", 14, 0.07)
    b.beam("rust", (0.2, 0.7, 0.8), (-0.35, 1.1, 2.7), 0.18, 0.05, RUST[1])
    b.beam("rust", (0.3, 0.7, 0.8), (-0.25, 1.1, 2.7), 0.05, 0.18, RUST[1])
    return b


def scrap_heap_small():
    b = Build("scrap_heap_small", 22)
    heap(b, Mound(1.4, 1.15, 0.75, 5, 0.45), 6, 2, 5, 2, 2, 5, 16)
    return b


def scrap_sheets():
    """Old plate and tin leaned on a broken frame."""
    b = Build("scrap_sheets", 23)
    for x in (-1.3, 1.3):
        b.girder((x, 0.45, -0.2), (x, 0.35, 1.9), 0.13, RUSTED)
        b.beam("rust", (x, 0.45, 1.3), (x, 1.2, -0.1), 0.08, 0.08, RUST[1])
    b.beam("rust", (-1.5, 0.36, 1.75), (1.55, 0.36, 1.62), 0.1, 0.1, RUST[0])
    for i, (x, w, h, mat, roll) in enumerate(((-0.75, 1.3, 2.1, "corrugated", 4), (0.5, 1.5, 1.8, "rustplate", -5), (1.15, 0.9, 2.0, "corrugated", 9), (-0.2, 1.1, 1.3, "rustplate", 12), (-1.35, 0.8, 1.2, "rustplate", -14), (0.95, 1.0, 0.95, "corrugated", -8))):
        lean = 66 - i * 2.5
        d = h / 2
        y = 0.18 - 0.11 * i
        with frame(b, Matrix.Translation((x, y - d * math.cos(math.radians(lean)), d * math.sin(math.radians(lean)) - 0.03)) @ Matrix.Rotation(math.radians(lean), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Z")):
            sheet(b, w, h, mat, 0.07, rusty(b), 4, 4, 0.05)
    for x, y in ((-1.0, -1.35), (0.9, -1.4)):
        with frame(b, aim((x, y, 0.04), (0, 0, 1), b.rnd.uniform(0, 360), 3)):
            sheet(b, 1.0, 0.7, tint=rusty(b), nx=3, ny=2, bend=0.08)
    return b


def pipe_pile():
    """Pipes stacked between stakes."""
    b = Build("pipe_pile", 24)
    r, long = 0.24, 3.6
    for s in (-1.1, 1.1):
        b.box("timber", (s - 0.1, -1.35, -0.2), (s + 0.1, 1.35, 0.12), skip="z")
        for e in (-1, 1):
            b.beam("rust", (s, e * 1.24, -0.2), (s, e * 1.3, 1.0), 0.09, 0.09, RUST[1])
    for k, n in enumerate((4, 3, 2)):
        for i in range(n):
            y = (i - (n - 1) / 2) * r * 2.4
            j = b.rnd.uniform(-0.25, 0.25)
            z = 0.12 + r * 1.28 + k * r * 2.1
            pipe(b, (-long / 2 + j, y, z), (long / 2 + j, y, z), r * b.rnd.uniform(0.94, 1.0), rusty(b), sides=11)
    return b


def pipe_spill():
    """Rusted pipes dumped in a tangle, big and small."""
    b = Build("pipe_spill", 25)
    r = b.rnd
    for i in range(6):
        a = r.uniform(-28, 28) + (90 if i == 5 else 0)
        rad = r.uniform(0.17, 0.27)
        k = r.uniform(1.0, 1.7)
        with b.at(r.uniform(-0.5, 0.5), -1.25 + i * 0.5, rad * 1.25, a):
            pipe(b, (-k, 0, 0), (k, 0, 0), rad, rusty(b), sides=11)
    for i in range(6):
        a, rad, k = r.uniform(0, 180), r.uniform(0.11, 0.2), r.uniform(0.8, 1.5)
        with b.at(r.uniform(-0.5, 0.5), r.uniform(-0.7, 0.8), 0.56 + 0.06 * i, a):
            t = r.uniform(-0.22, 0.22)
            pipe(b, (-k, 0, -t), (k, 0, t), rad, rusty(b), sides=9)
    # Elbows and a loose collar.
    for x, y, a in ((-1.55, -1.3, 20), (1.6, 0.9, 200)):
        with b.at(x, y, 0.2, a):
            b.tube("rust", [(0, 0, 0), (0.35, 0, 0), (0.52, 0.07, 0), (0.6, 0.25, 0), (0.6, 0.55, 0)], 0.16, 9, rusty(b), cap=False)
            pipe(b, (0.02, 0, 0), (-0.12, 0, 0), 0.17, RUST[1], sides=9, flange=False)
            pipe(b, (0.6, 0.53, 0), (0.6, 0.68, 0), 0.17, RUST[1], sides=9, flange=False)
    with frame(b, aim((1.45, -1.35, 0.06), (0, 0, 1), 0, 6)):
        b.ring("rust", (0, 0, 0), (0, 0, 1), 0.36, 0.1, 14, RUST[2])
    return b


def girder_stack():
    b = Build("girder_stack", 26)
    for s in (-1.3, 1.3):
        b.box("timber", (s - 0.12, -0.9, -0.2), (s + 0.12, 0.9, 0.14), skip="z")
    def ibeam(y, z, x0, x1, t, skew=0.0):
        s = 0.3
        for dz, w, h in ((0.02, s, 0.045), (s - 0.02, s, 0.045), (s / 2, 0.045, s * 0.9)):
            b.beam("rust", (x0, y - skew, z + dz), (x1, y + skew, z + dz), w, h, t)
    for k, n in enumerate((4, 3, 2)):
        for i in range(n):
            j = b.rnd.uniform(-0.25, 0.25)
            ibeam((i - (n - 1) / 2) * 0.4, 0.16 + k * 0.33, -2.1 + j, 2.1 + j, rusty(b), b.rnd.uniform(-0.03, 0.03) * (k + 1))
    ibeam(-1.25, 0.0, -1.7, 1.5, RUST[2], 0.22)
    return b


def gear_pile():
    """Cogs off a scrapped engine."""
    b = Build("gear_pile", 27)
    for x, y, z, r, th, n, tilt, spin in ((0, 0.1, 0.12, 0.95, 0.2, 20, 0, 0), (0.75, -0.55, 0.2, 0.6, 0.18, 14, 9, 40), (-0.6, -0.45, 0.33, 0.55, 0.16, 12, 11, 100), (0.1, 0.3, 0.42, 0.5, 0.15, 12, 7, 200)):
        with frame(b, aim((x, y, z), (0, 0, 1), spin, tilt)):
            gear(b, r, th, n, 5, tint=rusty(b))
    with frame(b, Matrix.Translation((-0.35, 0.95, 0.78)) @ Matrix.Rotation(math.radians(72), 4, "X")):
        gear(b, 0.82, 0.17, 18, 6, tint=RUST[0])
    b.tube("rust", [(0.9, -1.0, 0.1), (-0.5, -1.15, 0.1)], 0.09, 8, RUST[1])
    with frame(b, Matrix.Translation((0.35, -1.06, 0.1)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(0.1, 4, "X")):
        gear(b, 0.24, 0.14, 9, 4, tint=RUST[2])
    for i in range(9):
        a = b.rnd.uniform(0, 6.28)
        chunk(b, "rust", (math.cos(a) * 1.25, math.sin(a) * 1.1, 0.03), b.rnd.uniform(0.05, 0.1), rusty(b), 0.5)
    return b


def drums():
    b = Build("drums", 28)
    cols = (WHITE, (1.0, 0.75, 0.6), (0.7, 0.85, 1.0), (0.8, 0.8, 0.75))
    for i, (x, y) in enumerate(((-0.4, 0.3), (0.27, 0.42), (-0.08, -0.32), (0.62, -0.2))):
        drum(b, x, y, 0, cols[i % 4])
    drum(b, 0.0, 0.18, 0.92, cols[1])
    drum(b, -1.05, -0.45, 0, cols[2], lying=35)
    # What leaked out.
    b.face("metal", [(-1.1 + math.cos(a) * 0.62 * k, -1.0 + math.sin(a) * 0.42 * k, 0.012) for a, k in ((math.tau * i / 14, 1 + 0.25 * noise.noise(Vector((i * 0.9, 0, 0)))) for i in range(14))], (0.05, 0.045, 0.05))
    return b


def boiler_wreck():
    """A burst boiler on its side."""
    b = Build("boiler_wreck", 29)
    r, sides = 0.95, 18
    b.beam("timber", (-1.0, -0.9, 0.06), (-1.0, 0.9, 0.06), 0.22, 0.2)
    b.beam("timber", (0.9, -0.9, 0.06), (0.9, 0.9, 0.06), 0.22, 0.2)
    cz = r + 0.12
    xs = [-1.9, -1.1, -0.3, 0.5, 1.3, 1.9]
    hole = {(2, 3), (2, 4), (2, 5), (3, 3), (3, 4), (1, 4)}

    def p(i, j, k=1.0):
        a = math.tau * j / sides
        return Vector((xs[i], -math.cos(a) * r * k, cz + math.sin(a) * r * k))
    for i in range(len(xs) - 1):
        for j in range(sides):
            q = [p(i, j), p(i, j + 1), p(i + 1, j + 1), p(i + 1, j)]
            uv = [(x.x / TILE, jj / sides * 3) for x, jj in zip(q, (j, j + 1, j + 1, j))]
            if (i, j) in hole:
                # Torn plate peels outward.
                mid = sum(q, Vector()) / 4
                out = (mid - Vector((mid.x, 0, cz))).normalized()
                for e in range(4):
                    s, t = q[e], q[(e + 1) % 4]
                    if b.rnd.random() < 0.6:
                        tip = (s + t) / 2 + (mid - (s + t) / 2) * 0.35 + out * b.rnd.uniform(0.15, 0.4)
                        b.face("rust", [s, t, tip], RUST[2])
                        b.face("rust", [t, s, tip], RUST[1])
                continue
            b.face("rustplate", q[::-1], grey(0.95), uv=uv[::-1], smooth=True)
            b.face("rust", [p(i, j, 0.97), p(i, j + 1, 0.97), p(i + 1, j + 1, 0.97), p(i + 1, j, 0.97)], grey(0.22), smooth=True)
    for x in (-1.9, -1.1, 0.5, 1.3):
        b.tube("rust", [(x - 0.04, 0, cz), (x + 0.04, 0, cz)], r * 1.035, sides, RUST[1], cap=False)
    # Domed end and a fire door end.
    b.tube("rustplate", [(-1.9, 0, cz), (-2.15, 0, cz), (-2.28, 0, cz)], [r, r * 0.72, r * 0.2], sides, grey(0.9))
    b.tube("rust", [(1.88, 0, cz), (1.93, 0, cz)], r, sides, RUST[0])
    b.tube("rust", [(1.93, 0, cz - 0.1), (1.99, 0, cz - 0.1)], 0.42, 14, RUST[1])
    b.tube("metal", [(1.99, 0, cz - 0.1), (2.0, 0, cz - 0.1)], 0.3, 12, grey(0.08))
    for i in range(10):
        a = math.tau * i / 10
        b.tube("rust", [(1.93, math.cos(a) * 0.72, cz + math.sin(a) * 0.72), (1.97, math.cos(a) * 0.72, cz + math.sin(a) * 0.72)], 0.045, 6, RUST[1])
    # Fire tubes showing through the hole, a snapped flue and a loose sheet.
    for y, z in ((-0.3, 0.1), (0.05, 0.0), (-0.1, 0.35), (0.35, 0.2), (0.2, -0.3)):
        b.tube("rust", [(-1.8, y, cz + z), (1.8, y, cz + z)], 0.08, 7, RUST[3])
    pipe(b, (-1.35, 0.1, cz + 0.85), (-1.45, 0.2, cz + 1.5), 0.2, RUST[2], sides=10)
    b.tube("metal", [(1.0, 0, cz + 0.9), (1.0, 0, cz + 1.1), (1.0, 0, cz + 1.2)], [0.2, 0.18, 0.05], 10, COPPER)
    with frame(b, aim((0.2, -1.55, 0.05), (0, 0, 1), 20, 4)):
        sheet(b, 1.1, 0.8, tint=RUST[0], bend=0.2)
    for i in range(10):
        chunk(b, "rust", (b.rnd.uniform(-1.2, 1.4), b.rnd.uniform(-1.8, -1.1), 0.03), b.rnd.uniform(0.05, 0.11), rusty(b), 0.5)
    return b


def engine_wreck():
    """A dead steam engine: flywheel, cylinder, crank, on a cracked bed."""
    b = Build("engine_wreck", 30)
    b.box("stone", (-1.9, -0.75, -0.4), (1.9, 0.75, 0.3), grey(0.8), skip="z")
    for y in (-0.42, 0.42):
        b.girder((-1.8, y, 0.42), (1.8, y, 0.42), 0.22, RUSTED)
    b.tube("rustplate", [(-1.6, 0, 0.95), (-0.45, 0, 0.95)], 0.38, 14, grey(0.95))
    for x in (-1.62, -0.5):
        b.tube("rust", [(x, 0, 0.95), (x + 0.1, 0, 0.95)], 0.45, 14, RUST[2])
    b.box("rust", (-1.4, -0.26, 1.28), (-0.65, 0.26, 1.58), RUST[0])
    b.box("rust", (-1.35, -0.34, 0.5), (-0.7, 0.34, 0.75), RUST[1])
    b.tube("metal", [(-0.4, 0, 0.95), (0.25, 0, 0.95)], 0.05, 8, STEEL)
    b.beam("rust", (0.2, 0, 0.95), (1.05, -0.02, 1.32), 0.08, 0.14, RUST[0])
    b.tube("rust", [(1.05, -0.12, 1.32), (1.05, 0.1, 1.32)], 0.1, 8, RUST[1])
    for y in (-0.42, 0.42):
        b.beam("rust", (0.75, y, 0.5), (1.05, y, 1.1), 0.12, 0.14, RUST[1])
        b.beam("rust", (1.4, y, 0.5), (1.1, y, 1.1), 0.12, 0.14, RUST[1])
        b.tube("rust", [(1.08, y - 0.09, 1.1), (1.08, y + 0.09, 1.1)], 0.16, 10, RUST[2])
    b.tube("metal", [(1.08, -0.55, 1.1), (1.08, 0.95, 1.1)], 0.07, 8, IRON)
    # Flywheel hanging off its shaft.
    with frame(b, Matrix.Translation((1.08, 0.88, 1.06)) @ Matrix.Rotation(math.radians(84), 4, "X")):
        b.ring("rust", (0, 0, 0), (0, 0, 1), 1.12, 0.17, 24, RUST[0])
        b.tube("rust", [(0, 0, -0.14), (0, 0, 0.14)], 0.2, 10, RUST[1])
        for i in range(6):
            if i == 2:
                continue
            a = math.tau * i / 6 + 0.2
            d = Vector((math.cos(a), math.sin(a), 0))
            b.beam("rust", d * 0.15, d * 1.0, 0.11, 0.08, RUST[1])
    b.tube("metal", [(-1.05, 0, 1.55), (-1.05, 0, 1.95), (-1.15, 0, 2.1), (-1.5, 0.05, 2.15)], 0.075, 8, COPPER)
    valve(b, -1.05, -0.36, 1.43, 0.17)
    b.gauge(-0.85, -0.27, 1.43, 0.1)
    m = Mound(0.9, 0.6, 0.25, 9)
    with b.at(-0.9, -1.15):
        lie(b, m, bit_gear, 2, 0.6, -0.04, 10)
        lie(b, m, bit_pipe, 2, 0.6, -0.04, 10)
        for i in range(8):
            chunk(b, "rust", m.spot(b.rnd, 1)[0], b.rnd.uniform(0.05, 0.1), rusty(b), 0.5)
    return b


def scrap_bin():
    """Steel skip, heaped."""
    b = Build("scrap_bin", 31)
    lo, hi, z0, z1 = (1.0, 0.65), (1.45, 0.85), 0.16, 1.15
    cs = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for i in range(4):
        p, q = cs[i], cs[(i + 1) % 4]
        o = [(p[0] * lo[0], p[1] * lo[1], z0), (q[0] * lo[0], q[1] * lo[1], z0), (q[0] * hi[0], q[1] * hi[1], z1), (p[0] * hi[0], p[1] * hi[1], z1)]
        b.face("rustplate", o)
        b.face("rust", o[::-1], [grey(0.3), grey(0.3), grey(0.1), grey(0.1)])
        b.beam("rust", o[3], o[2], 0.1, 0.1, RUST[1])
        for t in (0.0, 0.33, 0.67):
            a = Vector(o[0]).lerp(Vector(o[1]), t)
            c = Vector(o[3]).lerp(Vector(o[2]), t)
            b.beam("rust", a, c, 0.07, 0.07, RUST[1])
    b.face("rust", [(x * lo[0], y * lo[1], z0) for x, y in cs][::-1], grey(0.5))
    for y in (-0.45, 0.45):
        b.box("rust", (-1.0, y - 0.07, -0.05), (1.0, y + 0.07, z0), RUST[1])
    m = Mound(1.35, 0.78, 0.55, 4, 0.3, 2.0)
    with b.at(0, 0, 0.98):
        m.skin(b, "rust", (0.45, 0.4, 0.38), 4, 12, 0.25)
        for f, n in ((bit_plate, 4), (bit_pipe, 5), (bit_gear, 3), (bit_beam, 2), (bit_rod, 5)):
            lie(b, m, f, n, 0.55, -0.05, 22)
    return b


def storage_tank():
    """Riveted upright tank on legs, half eaten by rust."""
    b = Build("storage_tank", 32)
    r, z0, z1 = 1.15, 1.0, 4.1
    b.tube("rustplate", [(0, 0, z0), (0, 0, z1)], r, 18, cap=False)
    b.tube("rustplate", [(0, 0, z1), (0, 0, z1 + 0.3), (0, 0, z1 + 0.42)], [r, r * 0.6, 0.12], 18)
    b.tube("rustplate", [(0, 0, z0 - 0.42), (0, 0, z0 - 0.25), (0, 0, z0)], [0.18, r * 0.7, r], 18, grey(0.7))
    for z in (z0, 2.5, z1 - 0.08):
        b.tube("rust", [(0, 0, z), (0, 0, z + 0.09)], r * 1.03, 18, RUST[1])
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box("stone", (sx * 0.85 - 0.2, sy * 0.85 - 0.2, -0.4), (sx * 0.85 + 0.2, sy * 0.85 + 0.2, 0.12), skip="z")
            b.beam("rust", (sx * 0.85, sy * 0.85, 0.1), (sx * 0.8, sy * 0.8, 1.7), 0.14, 0.14, RUST[1])
        b.beam("rust", (sx * 0.85, -0.85, 0.25), (sx * 0.82, 0.85, 0.95), 0.06, 0.06, RUST[0])
        b.beam("rust", (-0.85, sx * 0.85, 0.25), (0.85, sx * 0.82, 0.95), 0.06, 0.06, RUST[0])
    b.ladder((0, -r - 0.18, 0.0), (0, -r - 0.18, z1 + 0.1), 0.42, RUSTED)
    b.tube("rust", [(0, 0, z0 - 0.4), (0, 0, 0.35), (0.12, 0, 0.22), (1.6, 0, 0.22)], 0.1, 8, RUST[2])
    b.flanges((0.4, 0, 0.22), (1.6, 0, 0.22), 0.1, 2, RUST[1])
    valve(b, 0.75, -0.3, 0.5, 0.2, facing=(0, -0.4, 1))
    b.tube("metal", [(0.6, 0.3, z1 + 0.25), (0.6, 0.3, z1 + 0.75), (0.75, 0.3, z1 + 0.85), (0.95, 0.3, z1 + 0.8)], 0.08, 8, COPPER)
    b.gauge(0.62, -r * 0.86, 2.0, 0.15)
    return b


def pipe_run():
    """Four metres of pipework on low stands; copies chain end to end along X."""
    b = Build("pipe_run", 33)
    for x in (-1.3, 1.3):
        b.box("stone", (x - 0.2, -0.6, -0.4), (x + 0.2, 0.6, 0.1), skip="z")
        for y in (-0.5, 0.5):
            b.beam("rust", (x, y, 0.1), (x, y, 1.15), 0.1, 0.1, RUST[1])
        for z in (0.35, 0.92):
            b.box("rust", (x - 0.05, -0.55, z), (x + 0.05, 0.55, z + 0.09), RUST[1])
    b.tube("rustplate", [(-2, -0.18, 0.72), (2, -0.18, 0.72)], 0.28, 12, cap=True)
    for x in (-1.9, 0.0, 1.9):
        b.tube("rust", [(x - 0.05, -0.18, 0.72), (x + 0.05, -0.18, 0.72)], 0.36, 12, RUST[2])
    b.tube("rust", [(-2, 0.3, 1.16), (2, 0.3, 1.16)], 0.13, 9, RUST[0])
    b.tube("metal", [(-2, 0.06, 1.11), (-0.5, 0.06, 1.11), (-0.35, 0.06, 1.2), (-0.35, 0.06, 1.42), (0.35, 0.06, 1.42), (0.35, 0.06, 1.2), (0.5, 0.06, 1.11), (2, 0.06, 1.11)], 0.07, 7, COPPER)
    valve(b, 0.62, -0.18, 1.3, 0.26, facing=(0, 0, 1))
    b.tube("rust", [(0.62, -0.18, 0.95), (0.62, -0.18, 1.1)], 0.13, 9, RUST[1])
    b.gauge(-0.7, -0.44, 0.85, 0.15)
    return b


def valve_stand():
    """Standpipes with hand wheels and a gauge."""
    b = Build("valve_stand", 34)
    b.box("stone", (-0.8, -0.4, -0.4), (0.8, 0.45, 0.14), skip="z")
    b.tube("rust", [(-0.5, 0, 0.1), (-0.5, 0, 1.55), (-0.38, 0, 1.75), (-0.2, 0, 1.82), (0.2, 0, 1.82), (0.38, 0, 1.75), (0.5, 0, 1.55), (0.5, 0, 0.1)], 0.15, 10, RUST[0])
    for x, z in ((-0.5, 0.25), (0.5, 0.25), (-0.5, 1.3), (0.5, 1.3)):
        b.tube("rust", [(x, 0, z), (x, 0, z + 0.09)], 0.22, 10, RUST[1])
    b.tube("rust", [(-0.5, 0, 0.75), (0.5, 0, 0.75)], 0.1, 8, RUST[2])
    valve(b, -0.5, -0.4, 1.0, 0.26)
    valve(b, 0.5, -0.34, 0.75, 0.2, BRASS)
    b.gauge(0.0, -0.1, 1.86, 0.19)
    return b


def cable_reel():
    b = Build("cable_reel", 35)
    r = 0.8
    for y in (-0.5, 0.42):
        b.tube("plank", [(0, y, r), (0, y + 0.08, r)], r, 18, (0.95, 0.9, 0.85))
        for a in (0.4, 0.4 + math.pi / 2):
            d = Vector((math.cos(a), 0, math.sin(a))) * r * 0.92
            f = y - 0.02 if y < 0 else y + 0.1
            b.beam("timber", Vector((0, f, r)) - d, Vector((0, f, r)) + d, 0.05, 0.14)
        b.tube("metal", [(0, y - 0.05, r), (0, y + 0.13, r)], 0.13, 8, IRON)
    for i in range(9):
        y = -0.38 + i * 0.094
        k = 0.55 + 0.035 * (i % 2)
        b.tube("metal", [(0, y - 0.047, r), (0, y, r), (0, y + 0.047, r)], [k - 0.05, k, k - 0.05], 18, (0.36, 0.2, 0.13), cap=False)
    b.tube("metal", [(0.5, 0.2, 0.75), (0.68, 0.18, 0.4), (0.85, 0.05, 0.07), (1.2, -0.25, 0.045), (1.45, -0.1, 0.045)], 0.045, 6, (0.36, 0.2, 0.13))
    for s in (-1, 1):
        b.beam("timber", (s * 0.42, -0.6, 0.04), (s * 0.42, 0.6, 0.04), 0.14, 0.14)
    return b


def tin_fence():
    """Three metres of patched tin fencing; copies chain along X."""
    b = Build("tin_fence", 36)
    for x in (-1.45, 0.0, 1.45):
        b.beam("timber", (x, 0.1, -0.5), (x + b.rnd.uniform(-0.05, 0.05), 0.1, 2.25), 0.14)
    for z in (0.5, 1.75):
        b.beam("timber", (-1.5, 0.02, z), (1.5, 0.02, z), 0.07, 0.12)
    x = -1.5
    for i, w in enumerate((0.85, 0.75, 0.8, 0.7)):
        h = b.rnd.uniform(1.9, 2.35)
        with frame(b, Matrix.Translation((x + w / 2, -0.06 - 0.03 * (i % 2), h / 2 - 0.05)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(b.rnd.uniform(-0.04, 0.04), 4, "Z")):
            sheet(b, w, h, "corrugated" if i != 1 else "rustplate", 0.04, rusty(b), 2, 4, 0.03)
        x += w - 0.03
    with frame(b, Matrix.Translation((0.75, -0.13, 0.75)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(0.2, 4, "Z")):
        sheet(b, 0.8, 0.6, "rustplate", 0.03, RUST[2], 2, 2, 0.05)
    return b


# ---------------------------------------------------------------- Mine and Quarry

# rock tint, bright bits: material, tint, share
ORES = {
    "coal": ((0.17, 0.17, 0.19), "ore", (0.09, 0.09, 0.10), 0.5),
    "iron": ((0.72, 0.42, 0.32), "rust", (0.9, 0.75, 0.7), 0.35),
    "copper": ((0.52, 0.50, 0.44), "metal", (0.95, 0.48, 0.26), 0.3),
    "silver": ((0.44, 0.46, 0.50), "metal", (0.95, 0.96, 1.0), 0.28),
    "gold": ((0.50, 0.44, 0.38), "metal", (1.0, 0.74, 0.24), 0.25),
    "sulfur": ((0.92, 0.80, 0.24), "ore", (1.0, 0.94, 0.34), 0.5),
    "salt": ((0.92, 0.90, 0.90), "ore", (1.0, 0.98, 0.96), 0.5),
    "gems": ((0.36, 0.33, 0.38), "aether", WHITE, 0.0),
}


def ore_lumps(b, m, kind, n, lo=0.1, hi=0.26):
    rock, shine, tint, share = ORES[kind]
    for i in range(n):
        a, d = i * 2.39996 + b.rnd.uniform(-0.3, 0.3), 1.12 * math.sqrt((i + b.rnd.random()) / n)
        p, _n = m.at(math.cos(a) * d * m.rx, math.sin(a) * d * m.ry)
        s = b.rnd.uniform(lo, hi)
        lucky = b.rnd.random() < share
        chunk(b, shine if lucky else "ore", p + UP * s * 0.15, s * (0.8 if lucky and shine != "ore" else 1.0), tint if lucky else rock)
    if kind == "gems":
        for i in range(n // 10):
            p, nm = m.spot(b.rnd, 0.8)
            for k in range(4):
                d = nm + Vector((b.rnd.uniform(-0.7, 0.7), b.rnd.uniform(-0.7, 0.7), 0.2))
                crystal(b, "aether", p, d, b.rnd.uniform(0.035, 0.065), b.rnd.uniform(0.2, 0.42))


def ore_pile(kind, seed):
    def make():
        b = Build("ore_" + kind, seed)
        m = Mound(1.55, 1.35, 1.15, seed, 0.3, 1.25)
        m.skin(b, "ore", tuple(c * 0.75 for c in ORES[kind][0]), 6, 16, 0.2)
        ore_lumps(b, m, kind, 130)
        return b
    return make


def ore_bin():
    """Timber bin with a chute, full of ore."""
    b = Build("ore_bin", 51)
    w, d, h = 1.5, 1.1, 1.5
    for sx in (-1, 0, 1):
        for sy in (-1, 1):
            b.beam("timber", (sx * w, sy * d, -0.4), (sx * w, sy * d, h + 0.15), 0.2)
    for i in range(5):
        z = 0.1 + i * 0.28
        for sy in (-1, 1):
            if sy < 0 and i < 2:
                b.box("plank", (-w, -d - 0.05, z), (-0.45, -d + 0.05, z + 0.25), along=(1, 0, 0), spread=0.2)
                b.box("plank", (0.45, -d - 0.05, z), (w, -d + 0.05, z + 0.25), along=(1, 0, 0), spread=0.2)
                continue
            b.box("plank", (-w, sy * d - 0.05, z), (w, sy * d + 0.05, z + 0.25), along=(1, 0, 0), spread=0.2)
        for sx in (-1, 1):
            b.box("plank", (sx * w - 0.05, -d, z), (sx * w + 0.05, d, z + 0.25), along=(0, 1, 0), spread=0.2)
    for sy in (-1, 1):
        b.box("metal", (-w - 0.12, sy * d - 0.13, h - 0.18), (w + 0.12, sy * d + 0.13, h - 0.08), IRON)
    b.face("metal", [(-0.45, -d - 0.9, 0.12), (0.45, -d - 0.9, 0.12), (0.45, -d, 0.6), (-0.45, -d, 0.6)], IRON)
    for s in (-1, 1):
        q = [(s * 0.45, -d - 0.9, 0.05), (s * 0.45, -d, 0.0), (s * 0.45, -d, 0.75), (s * 0.45, -d - 0.9, 0.3)]
        b.face("metal", q if s > 0 else q[::-1], IRON)
        b.face("metal", q[::-1] if s > 0 else q, IRON)
    m = Mound(1.22, 0.86, 0.6, 3, 0.2, 2.2)
    with b.at(0, 0, h - 0.4):
        m.skin(b, "ore", (0.5, 0.3, 0.24), 5, 14, 0.2)
        for i in range(48):
            x, y = b.rnd.uniform(-1.3, 1.3), b.rnd.uniform(-0.92, 0.92)
            chunk(b, "ore", m.at(x, y)[0] + UP * 0.05, b.rnd.uniform(0.1, 0.22), ORES["iron"][0])
    for i in range(16):
        chunk(b, "ore", (b.rnd.uniform(-0.6, 0.6), -d - b.rnd.uniform(0.35, 1.5), 0.08 if i > 5 else 0.35), b.rnd.uniform(0.07, 0.16), ORES["iron"][0])
    return b


def ore_cart():
    """A cart on a length of rail."""
    b = Build("ore_cart", 52)
    rail_track(b, 0, -1.6, 1.6)
    cart(b, 0, 0, False)
    with b.at(0, 0, 1.24):
        b.face("ore", [(-0.59, -0.88, 0), (0.59, -0.88, 0), (0.59, 0.88, 0), (-0.59, 0.88, 0)], (0.4, 0.24, 0.19))
        ore_lumps(b, Mound(0.46, 0.72, 0.24, 2, 0.15, 2.4), "iron", 60, 0.1, 0.18)
    return b


def ingots(b, x, y, z, turn, tint, layers=3, across=4, size=1.0):
    """Bars cross-stacked; each bar tapers toward its top."""
    l, w, h = 0.52 * size, 0.125 * size, 0.09 * size
    with b.at(x, y, z, turn):
        for k in range(layers):
            with b.at(turn=90 * (k % 2)):
                for i in range(across):
                    c = (i - (across - 1) / 2) * l / across * 1.0
                    t = b.tone(tint, 0.12)
                    z0, z1 = k * h * 1.04, k * h * 1.04 + h
                    lo = [(-l / 2, c - w / 2), (l / 2, c - w / 2), (l / 2, c + w / 2), (-l / 2, c + w / 2)]
                    hi = [(px * 0.93, c + (py - c) * 0.72) for px, py in lo]
                    for e in range(4):
                        f = (e + 1) % 4
                        b.face("metal", [(*lo[e], z0), (*lo[f], z0), (*hi[f], z1), (*hi[e], z1)], t)
                    b.face("metal", [(*q, z1) for q in hi], t)


def pallet(b, w=1.3, d=1.1):
    for y in (-0.42, 0, 0.42):
        b.box("timber", (-w / 2, y * d - 0.05, 0), (w / 2, y * d + 0.05, 0.1), skip="z")
    for i in range(6):
        x = (i - 2.5) * w / 6
        b.box("plank", (x - w / 14, -d / 2, 0.1), (x + w / 14, d / 2, 0.135), along=(0, 1, 0), spread=0.2)


def ingot_stack():
    b = Build("ingot_stack", 53)
    pallet(b, 1.7, 1.3)
    ingots(b, -0.5, 0.28, 0.135, 4, STEEL, 6)
    ingots(b, 0.12, 0.3, 0.135, -3, COPPER, 5)
    ingots(b, 0.62, -0.05, 0.135, 88, (1.0, 0.74, 0.24), 3)
    ingots(b, -0.45, -0.33, 0.135, -6, IRON, 4)
    ingots(b, 0.12, -0.34, 0.135, 10, BRASS, 2)
    return b


def cut_stone():
    """Dressed blocks on skids, tongs still on the top one."""
    b = Build("cut_stone", 54)
    for y in (-0.6, 0.6):
        b.box("timber", (-1.5, y - 0.09, -0.2), (1.5, y + 0.09, 0.13), skip="z")
    for x, y, z, w, d, h, a in ((-0.78, 0, 0.13, 1.3, 1.5, 0.75, 1), (0.72, 0.05, 0.13, 1.4, 1.4, 0.75, -2), (-0.35, 0.0, 0.88, 1.5, 1.2, 0.65, 3), (1.0, 0.05, 0.88, 0.8, 1.1, 0.5, -6)):
        with b.at(x, y, z, a):
            b.box("cutstone", (-w / 2, -d / 2, 0), (w / 2, d / 2, h), spread=0.12)
    for i in range(12):
        chunk(b, "cutstone", (b.rnd.uniform(-1.6, 1.6), b.rnd.choice((-1, 1)) * b.rnd.uniform(0.85, 1.25), 0.03), b.rnd.uniform(0.05, 0.14))
    top = Vector((-0.35, 0, 1.95))
    for s in (-1, 1):
        b.tube("metal", [top + UP * 0.25, top + Vector((s * 0.35, 0, 0.1)), (-0.35 + s * 0.84, 0, 1.62), (-0.35 + s * 0.74, 0, 1.38)], 0.035, 6, IRON)
    b.ring("metal", top + UP * 0.35, (0, 1, 0), 0.12, 0.035, 10, IRON)
    return b


# ---------------------------------------------------------------- the Foundry's yard

def crucible():
    """Ladle of molten metal on a tipping stand."""
    b = Build("crucible", 61)
    for s in (-1, 1):
        b.box("metal", (s * 0.82 - 0.07, -0.5, 0), (s * 0.82 + 0.07, 0.5, 0.1), IRON)
        b.beam("metal", (s * 0.82, -0.4, 0.08), (s * 0.82, 0, 1.0), 0.1, 0.1, IRON)
        b.beam("metal", (s * 0.82, 0.4, 0.08), (s * 0.82, 0, 1.0), 0.1, 0.1, IRON)
        b.tube("metal", [(s * 0.55, 0, 1.0), (s * 0.95, 0, 1.0)], 0.08, 8, STEEL)
    b.tube("rust", [(0, 0, 0.36), (0, 0, 0.45), (0, 0, 1.32)], [0.36, 0.45, 0.6], 16, (0.7, 0.62, 0.6), cap=False)
    b.tube("rust", [(0, 0, 0.35), (0, 0, 0.36)], 0.36, 16, grey(0.5))
    b.ring("metal", (0, 0, 1.3), (0, 0, 1), 0.65, 0.12, 16, IRON)
    b.ring("metal", (0, 0, 0.95), (0, 0, 1), 0.6, 0.08, 16, IRON)
    b.face("molten", [(math.cos(a) * 0.54, math.sin(a) * 0.54, 1.27) for a in (math.tau * i / 16 for i in range(16))], uv=[(0.5 + 0.3 * math.cos(math.tau * i / 16), 0.5 + 0.3 * math.sin(math.tau * i / 16)) for i in range(16)])
    b.face("metal", [(-0.14, -0.56, 1.36), (0.14, -0.56, 1.36), (0.09, -0.82, 1.3), (-0.09, -0.82, 1.3)][::-1], IRON)
    b.face("metal", [(-0.14, -0.6, 1.1), (0.14, -0.6, 1.1), (0.09, -0.82, 1.3), (-0.09, -0.82, 1.3)], IRON)
    valve(b, 1.12, 0, 1.0, 0.3, RED, (1, 0, 0))
    b.light("amber", 0, 0, 1.7, 5)
    return b


def casting_moulds():
    """Sand bed with bars cooling in it."""
    b = Build("casting_moulds", 62)
    w, d = 1.5, 0.95
    for s in (-1, 1):
        b.box("timber", (-w - 0.1, s * d - 0.08, -0.15), (w + 0.1, s * d + 0.08, 0.34), skip="z")
        b.box("timber", (s * w - 0.08, -d, -0.15), (s * w + 0.08, d, 0.34), skip="z")
    b.face("soil", [(-w, -d, 0.26), (w, -d, 0.26), (w, d, 0.26), (-w, d, 0.26)], (1.0, 0.85, 0.7))
    for i in range(6):
        x = -1.2 + i * 0.48
        for y in (-0.45, 0.45):
            hot = i < 3
            b.box("rust", (x - 0.17, y - 0.36, 0.2), (x + 0.17, y + 0.36, 0.31), IRON, skip="z")
            b.face("molten" if hot else "metal", [(x - 0.12, y - 0.31, 0.315), (x + 0.12, y - 0.31, 0.315), (x + 0.12, y + 0.31, 0.315), (x - 0.12, y + 0.31, 0.315)], WHITE if hot else grey(0.35))
    b.box("molten", (-1.4, -0.035, 0.2), (0.0, 0.035, 0.275), skip="zxX")
    b.box("rust", (0.0, -0.035, 0.2), (1.4, 0.035, 0.275), grey(0.4), skip="zxX")
    b.light("amber", -0.8, 0, 0.8, 4)
    return b


def anvil_block():
    """Anvil on a stump, hammer and tongs beside it."""
    b = Build("anvil_block", 63)
    b.tube("bark", [(0, 0, -0.2), (0, 0, 0.02), (0, 0, 0.55)], [0.42, 0.38, 0.34], 12, cap_mat="logend")
    b.ring("metal", (0, 0, 0.42), (0, 0, 1), 0.37, 0.04, 14, IRON)
    t = (0.3, 0.31, 0.33)
    b.box("metal", (-0.24, -0.16, 0.55), (0.24, 0.16, 0.63), t)
    b.box("metal", (-0.13, -0.09, 0.63), (0.13, 0.09, 0.78), t, skip="zZ")
    b.box("metal", (-0.3, -0.12, 0.78), (0.28, 0.12, 0.94), STEEL)
    b.tube("metal", [(0.28, 0, 0.87), (0.45, 0, 0.885), (0.66, 0, 0.92)], [0.095, 0.07, 0.012], 8, STEEL)
    b.beam("timber", (-0.2, 0.02, 0.975), (0.2, -0.1, 0.965), 0.035, 0.035)
    b.box("metal", (-0.3, -0.03, 0.935), (-0.16, 0.08, 1.02), IRON)
    for s in (-1, 1):
        b.beam("metal", (0.5 + s * 0.02, -0.42, 0.0), (0.33 - s * 0.03, -0.26, 0.62), 0.025, 0.025, IRON)
    return b


def foundry():
    """Blast furnace feeding an open-sided casting house, with hot-blast stoves, a charging hoist and a stack."""
    b = Build("foundry", 64)
    x0, x1, y0, y1, eave, ridge = -8.0, 3.0, -4.6, 4.6, 5.4, 7.9
    b.box("stone", (x0 - 0.4, y0 - 0.4, FOOT), (x1 + 0.2, y1 + 0.4, 0.3), grey(0.95), skip="z")
    b.box("stone", (x1 - 0.2, -3.4, FOOT), (11.0, 5.2, 0.3), grey(0.88), skip="z")
    b.box("stone", (-4.6, y0 - 0.95, FOOT), (-0.6, y0 - 0.35, 0.12), skip="z")
    # Casting house: steel frame, back and end walls in brick, tin roof with a raised vent.
    bays = [x0, x0 + 3.67, x0 + 7.33, x1]
    for x in bays:
        for y in (y0, y1):
            b.girder((x, y, 0.3), (x, y, eave), 0.34, RED)
        b.beam("metal", (x, y0, eave), (x, y1, eave), 0.16, 0.24, RED)
        for s in (-1, 1):
            b.beam("metal", (x, s * y1 * 0.98, eave), (x, 0, ridge - 0.1), 0.14, 0.2, RED)
            b.beam("metal", (x, s * y1, eave - 1.2), (x, s * (y1 - 1.2), eave - 0.05), 0.09, 0.09, IRON)
        b.beam("metal", (x, 0, eave), (x, 0, ridge - 0.1), 0.09, 0.09, IRON)
    for y in (y0, y1):
        b.girder((x0, y, eave - 0.26), (x1, y, eave - 0.26), 0.28, RED)
    ws = [(1.0, 2.8, 1.9, 4.0), (4.6, 6.4, 1.9, 4.0), (8.2, 10.0, 1.9, 4.0)]
    with b.at(x1, y1, turn=180):
        b.wall("brick", x1 - x0, 0.3, eave - 0.3, ws)
        for o in ws:
            b.window(o, 3, 4, lintel="girder")
    with b.at(x1, y1 - 0.45):
        b.face("brick", [(0, 0, 0.3), (x0 - x1, 0, 0.3), (x0 - x1, 0, eave - 0.3), (0, 0, eave - 0.3)][::-1], grey(0.62))
    side = [(3.2, 6.0, 0.3, 3.7)]
    with b.at(x0, y1, turn=-90):
        b.wall("brick", y1 - y0, 0.3, eave - 0.3, side)
        b.box("metal", (3.0, -0.08, 3.7), (6.2, 0.1, 4.0), IRON)
    with b.at(x0 + 0.24, y0, turn=90):
        # Inner face of the end wall, round the gate.
        for a, c, z in ((0, 3.2, 0.3), (6.0, 9.2, 0.3), (3.2, 6.0, 3.7)):
            b.face("brick", [(a, 0, z), (c, 0, z), (c, 0, eave - 0.3), (a, 0, eave - 0.3)], grey(0.6))
    b.gable("corrugated", y0, y1, eave, ridge, x0, -1)
    b.gable("corrugated", y0, y1, eave, ridge, x1, 1)
    b.roof("corrugated", x0, x1, y0, y1, eave, ridge, 0.5, 0.1, ends="metal")
    vx0, vx1 = x0 + 1.6, x1 - 1.6
    for s in (-1, 1):
        with b.at(vx0 if s < 0 else vx1, s * 0.85, turn=0 if s < 0 else 180):
            b.wall("plank", vx1 - vx0, ridge - 0.6, ridge + 0.75, foot=0.5)
            for i in range(11):
                xx = 0.3 + i * (vx1 - vx0 - 0.6) / 10
                b.box("metal", (xx - 0.04, -0.05, ridge - 0.3), (xx + 0.04, 0, ridge + 0.7), IRON, skip="Y")
    for x, s in ((vx0, -1), (vx1, 1)):
        q = [(x, -0.85, ridge - 0.6), (x, 0.85, ridge - 0.6), (x, 0.85, ridge + 0.75), (x, 0, ridge + 1.15), (x, -0.85, ridge + 0.75)]
        b.face("plank", q if s > 0 else q[::-1], grey(0.8))
    b.roof("corrugated", vx0, vx1, -0.85, 0.85, ridge + 0.75, ridge + 1.15, 0.3, 0.07, ends="metal")
    # Blast furnace: brick base, banded steel shell, bell top with a gas main.
    fx, fy = 5.4, 0.0
    b.cyl("stone", fx, fy, 0.3, 0.9, 2.45, sides=16)
    b.tube("brick", [(fx, fy, 0.9), (fx, fy, 3.4)], [2.2, 2.0], 16, grey(0.9), cap=False)
    b.tube("plate", [(fx, fy, 3.4), (fx, fy, 4.4), (fx, fy, 9.2)], [2.35, 2.35, 1.5], 16, cap=False)
    b.tube("metal", [(fx, fy, 3.3), (fx, fy, 3.42)], 2.42, 16, IRON)
    for z, r in ((1.6, 2.2), (2.5, 2.13), (4.4, 2.42), (6.0, 2.13), (7.6, 1.84), (9.1, 1.6)):
        b.tube("metal", [(fx, fy, z), (fx, fy, z + 0.14)], r, 16, IRON)
    b.tube("metal", [(fx, fy, 9.2), (fx, fy, 9.9), (fx, fy, 10.9), (fx, fy, 11.0)], [1.5, 1.0, 1.35, 1.3], 14, COPPER)
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        cx, cy = fx + math.cos(a) * 2.75, fy + math.sin(a) * 2.75
        if cx < 3.6:
            continue
        b.box("metal", (cx - 0.12, cy - 0.12, 0.3), (cx + 0.12, cy + 0.12, 3.9), RED, skip="zZ")
    # Bustle pipe with its tuyeres.
    n, br = 20, 2.75
    ring = [(fx + math.cos(math.tau * i / n) * br, fy + math.sin(math.tau * i / n) * br, 2.95) for i in range(n)]
    b.tube("metal", ring + ring[:1], 0.24, 8, COPPER, cap=False)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        c = Vector((fx, fy, 0))
        b.tube("metal", [c + d * br + UP * 2.8, c + d * 2.7 + UP * 2.0, c + d * 2.05 + UP * 1.5], 0.1, 7, BRASS)
    # Tap hole, runner and pig bed.
    b.box("stone", (2.75, -0.85, 0.3), (3.5, -0.4, 1.7), grey(0.8))
    b.box("stone", (2.75, 0.4, 0.3), (3.5, 0.85, 1.7), grey(0.8))
    b.box("stone", (2.75, -0.85, 1.7), (3.5, 0.85, 2.1), grey(0.8))
    b.face("molten", [(3.1, 0.4, 0.55), (3.1, -0.4, 0.55), (3.1, -0.4, 1.7), (3.1, 0.4, 1.7)])
    b.face("molten", [(2.0, -0.2, 0.45), (3.15, -0.25, 0.72), (3.15, 0.25, 0.72), (2.0, 0.2, 0.45)])
    b.face("molten", [(-5.6, -0.16, 0.42), (2.0, -0.2, 0.45), (2.0, 0.2, 0.45), (-5.6, 0.16, 0.42)])
    for s in (-1, 1):
        b.box("stone", (-5.9, s * 0.32 - 0.13, 0.3), (2.75, s * 0.32 + 0.13, 0.55), grey(0.6), skip="z")
    for i in range(6):
        x = -5.1 + i * 1.05
        for s in (-1, 1):
            hot = i > 1
            b.box("rust", (x - 0.34, s * 1.65 - 1.05, 0.3), (x + 0.34, s * 1.65 + 1.05, 0.5), (0.5, 0.45, 0.45), skip="z")
            for k in (-0.17, 0.17):
                q = [(x + k - 0.1, s * 1.65 - 0.95), (x + k + 0.1, s * 1.65 - 0.95), (x + k + 0.1, s * 1.65 + 0.95), (x + k - 0.1, s * 1.65 + 0.95)]
                b.face("molten" if hot else "metal", [(*p, 0.51) for p in q], WHITE if hot else IRON)
    # Travelling crane with a ladle.
    for y in (y0 + 0.45, y1 - 0.75):
        b.girder((x0 + 0.3, y, 4.5), (x1 - 0.2, y, 4.5), 0.26, IRON)
    for x in (-0.9, -0.2):
        b.girder((x, y0 + 0.45, 4.78), (x, y1 - 0.75, 4.78), 0.28, BRASS)
    b.box("metal", (-1.15, -2.9, 4.92), (0.05, -1.9, 5.25), IRON)
    b.beam("metal", (-0.55, -2.4, 4.92), (-0.55, -2.4, 3.3), 0.06, 0.06, IRON)
    b.beam("metal", (-1.25, -2.4, 3.3), (0.15, -2.4, 3.3), 0.1, 0.14, IRON)
    for s in (-1, 1):
        b.beam("metal", (-0.55 + s * 0.66, -2.4, 3.3), (-0.55 + s * 0.66, -2.4, 2.3), 0.05, 0.05, IRON)
    b.tube("rust", [(-0.55, -2.4, 1.6), (-0.55, -2.4, 1.7), (-0.55, -2.4, 2.6)], [0.38, 0.45, 0.62], 14, (0.7, 0.62, 0.6), cap=False)
    b.tube("rust", [(-0.55, -2.4, 1.59), (-0.55, -2.4, 1.6)], 0.38, 14, grey(0.4))
    b.ring("metal", (-0.55, -2.4, 2.58), (0, 0, 1), 0.66, 0.1, 14, IRON)
    b.tube("molten", [(-0.55, -2.4, 2.4), (-0.55, -2.4, 2.52)], 0.57, 14)
    # Hot-blast stoves and the main that joins them to the furnace.
    for y in (-1.7, 1.2):
        sx = 9.4
        b.tube("plate", [(sx, y, 0.3), (sx, y, 6.8)], 1.05, 14, cap=False)
        b.tube("metal", [(sx, y, 6.8), (sx, y, 7.35), (sx, y, 7.65)], [1.05, 0.72, 0.12], 14, COPPER)
        for z in (0.5, 2.6, 4.7, 6.7):
            b.tube("metal", [(sx, y, z), (sx, y, z + 0.12)], 1.1, 14, IRON)
        b.tube("metal", [(sx - 0.95, y, 2.95), (8.0, y, 2.95), (7.9, y * 0.6, 2.95), (fx + br * 0.94, y * 0.55, 2.95)], 0.2, 8, COPPER)
        valve(b, 8.15, y, 3.45, 0.3, facing=(0, 0, 1))
        b.gauge(sx, y - 1.05, 1.7, 0.2)
    b.tube("metal", [(fx + 0.6, fy, 10.2), (fx + 1.4, fy, 10.9), (fx + 2.3, fy, 10.9), (9.0, fy - 0.25, 9.8), (9.4, fy - 0.25, 8.6), (9.4, fy - 0.25, 1.0)], 0.32, 10, IRON)
    # Smokestack behind.
    b.box("brick", (6.9, 3.5, 0.3), (8.9, 5.1, 2.6), grey(0.9))
    b.tube("brick", [(7.9, 4.3, 2.6), (7.9, 4.3, 13.0)], [0.85, 0.6], 14, grey(0.85), cap=False)
    b.tube("stone", [(7.9, 4.3, 13.0), (7.9, 4.3, 13.15), (7.9, 4.3, 13.5)], [0.66, 0.82, 0.78], 14)
    b.tube("metal", [(7.9, 4.3, 13.5), (7.9, 4.3, 13.51)], 0.55, 12, grey(0.04))
    for z in (5.0, 8.0, 11.0):
        b.tube("metal", [(7.9, 4.3, z), (7.9, 4.3, z + 0.12)], 0.86 - (z - 2.6) * 0.024, 14, IRON)
    # Charging hoist: an inclined track up the front, with its skip.
    lo, hi = Vector((5.4, -10.2, 0.2)), Vector((5.4, -1.5, 11.3))
    d = (hi - lo).normalized()
    for s in (-0.55, 0.55):
        b.girder(lo + Vector((s, 0, 0)), hi + Vector((s, 0, 0)), 0.26, RED)
    for i in range(13):
        p = lo.lerp(hi, (i + 0.5) / 13)
        b.beam("metal", p - Vector((0.55, 0, 0)), p + Vector((0.55, 0, 0)), 0.09, 0.09, IRON)
    for t in (0.36, 0.68):
        p = lo.lerp(hi, t)
        for s in (-1, 1):
            b.beam("metal", p + Vector((s * 0.55, 0, -0.1)), (5.4 + s * 1.1, p.y + 0.5, FOOT if t < 0.5 else 0.2), 0.16, 0.16, IRON)
        feet = [Vector((5.4 + s * 1.1, p.y + 0.5, FOOT if t < 0.5 else 0.2)) for s in (-1, 1)]
        tops = [p + Vector((s * 0.55, 0, -0.1)) for s in (-1, 1)]
        lows = [q.lerp(f, (q.z - 0.7) / (q.z - f.z)) for q, f in zip(tops, feet)]
        ups = [q.lerp(f, 0.12) for q, f in zip(tops, feet)]
        b.beam("metal", lows[0], ups[1], 0.07, 0.07, IRON)
        b.beam("metal", lows[1], ups[0], 0.07, 0.07, IRON)
    p = lo.lerp(hi, 0.5) + UP * 0.25
    with frame(b, Matrix.Translation(p) @ Matrix.Rotation(math.atan2(d.z, d.y), 4, "X")):
        b.box("plate", (-0.5, -0.8, 0.1), (0.5, 0.8, 0.95), skip="Z")
        b.box("ore", (-0.46, -0.76, 0.7), (0.46, 0.76, 1.0), ORES["iron"][0])
        for y in (-0.55, 0.55):
            b.tube("metal", [(-0.6, y, 0.12), (0.6, y, 0.12)], 0.17, 8, IRON)
    b.ring("metal", hi + Vector((0, 0.1, 0.5)), (1, 0, 0), 0.5, 0.1, 14, RED)
    for s in (-1, 1):
        b.beam("metal", hi + Vector((s * 0.4, -0.3, -0.1)), hi + Vector((s * 0.12, 0.1, 0.5)), 0.09, 0.09, IRON)
    b.beam("metal", hi + Vector((0, -0.4, 0.55)), p + d * 0.8 + UP * 0.4, 0.03, 0.03, IRON)
    b.tube("metal", [(fx, 0, 11.0), (fx, 0, 11.05)], 1.2, 14, grey(0.08))
    # Lamps, and the glow of the tap.
    b.bracket_lamp(x0 + 0.4, y0 - 0.15, 4.6, 0.5)
    b.bracket_lamp(x1 - 0.1, y0 - 0.15, 4.6, 0.5)
    b.light("amber", 1.4, 0, 1.6, 9)
    b.light("amber", -3.0, 0, 1.5, 8)
    return b


# ---------------------------------------------------------------- Lumber Camp

def log(b, y, z, length, r, x=0.0, turn=0.0):
    with b.at(x, y, z, turn):
        k = b.rnd.uniform(0.86, 1.0)
        b.tube("bark", [(-length / 2, 0, 0), (0, b.rnd.uniform(-0.03, 0.03), 0), (length / 2, 0, 0)], [r, r * (1 + k) / 2, r * k], 10, b.tone(WHITE, 0.18), cap_mat="logend")


def logs(name, seed, rows, r, length):
    def make():
        b = Build(name, seed)
        w = rows[0] * r * 2.05
        for s in (-1, 1):
            x = s * length * 0.3
            b.box("timber", (x - 0.12, -w / 2 - 0.45, -0.3), (x + 0.12, w / 2 + 0.45, 0.14))
            for e in (-1, 1):
                b.beam("timber", (x, e * (w / 2 + 0.15), -0.4), (x, e * (w / 2 + 0.3), r * 2.8), 0.14)
        for k, n in enumerate(rows):
            for i in range(n):
                log(b, (i - (n - 1) / 2) * r * 2.05, 0.14 + r + k * r * 1.76, length + b.rnd.uniform(-0.45, 0.35), r * b.rnd.uniform(0.9, 1.0), b.rnd.uniform(-0.2, 0.2))
        for i in range(8):
            with b.at(b.rnd.uniform(-length / 2, length / 2), b.rnd.choice((-1, 1)) * (w / 2 + b.rnd.uniform(0.4, 0.8)), 0.02, b.rnd.uniform(0, 180), 6):
                b.box("bark", (-0.2, -0.06, -0.02), (0.2, 0.06, 0.02))
        return b
    return make


def lumber_stack():
    b = Build("lumber_stack", 73)
    for s in (-1.2, 0, 1.2):
        b.box("timber", (s - 0.09, -0.75, -0.2), (s + 0.09, 0.75, 0.14), skip="z")
    for k in range(6):
        z = 0.14 + k * 0.17
        y = -0.7
        for w in (0.26, 0.3, 0.24, 0.32, 0.26):
            j = b.rnd.uniform(-0.12, 0.12)
            if k == 5 and y > 0.2:
                break
            b.box("lumber", (-1.8 + j, y, z), (1.8 + j, y + w - 0.015, z + 0.11), along=(1, 0, 0), spread=0.18)
            y += w
        for s in (-1.2, 0, 1.2):
            b.box("timber", (s - 0.03, -0.7, z + 0.11), (s + 0.03, 0.68 if k < 4 else 0.1, z + 0.17), skip="zZ")
    with frame(b, Matrix.Translation((0.3, -0.98, 0.5)) @ Matrix.Rotation(math.radians(68), 4, "X")):
        b.box("lumber", (-1.3, -0.52, 0), (-1.02, 0.6, 0.05), along=(0, 1, 0))
        b.box("lumber", (-0.9, -0.52, 0), (-0.66, 0.7, 0.05), along=(0, 1, 0))
    return b


def firewood():
    """Split logs racked under a lean-to roof."""
    b = Build("firewood", 74)
    w, d = 1.35, 0.42
    for x in (-w - 0.1, w + 0.1):
        b.beam("timber", (x, -d, -0.3), (x, -d, 1.75), 0.13)
        b.beam("timber", (x, d, -0.3), (x, d, 1.45), 0.13)
        b.beam("timber", (x, -d, 0.55), (x, d, 0.55), 0.08)
    for y in (-0.25, 0.25):
        b.beam("timber", (-w - 0.1, y, 0.1), (w + 0.1, y, 0.1), 0.1)
    b.slope("plank", ((w + 0.35, d + 0.35, 1.44), (-w - 0.35, d + 0.35, 1.44)), ((w + 0.35, -d - 0.35, 1.86), (-w - 0.35, -d - 0.35, 1.86)), 0.05)
    z = 0.15
    for k in range(7):
        x = -w + 0.1 + (0.09 if k % 2 else 0)
        while x < w - 0.05:
            r = b.rnd.uniform(0.085, 0.11)
            a = b.rnd.uniform(0, 360)
            y0, y1 = -0.4 + b.rnd.uniform(-0.05, 0.05), 0.4
            # A wedge split from a round: bark behind, pale cleft faces.
            pts = [Vector((0, 0, 0))] + [Vector((math.cos(q), 0, math.sin(q))) * r * 1.75 for q in (0, 0.55, 1.1)]
            mid = sum(pts, Vector()) / 4
            rot = Matrix.Rotation(math.radians(a), 4, "Y")
            q = [rot @ (p - mid) + Vector((x, 0, z + r)) for p in pts]
            f = [Vector((p.x, y0, p.z)) for p in q]
            g = [Vector((p.x, y1, p.z)) for p in q]
            t = b.tone(WHITE, 0.15)
            b.face("lumber", f, t, (0, 0, 1))
            b.face("lumber", g[::-1], t, (0, 0, 1))
            for i in range(4):
                j = (i + 1) % 4
                b.face("bark" if i in (1, 2) else "lumber", [g[i], g[j], f[j], f[i]], t, (0, 1, 0))
            x += r * 1.95
        z += 0.172
    return b


def chopping_block():
    b = Build("chopping_block", 75)
    b.tube("bark", [(0, 0, -0.3), (0, 0, 0.05), (0, 0, 0.5)], [0.46, 0.4, 0.36], 12, cap_mat="logend")
    b.beam("timber", (0.02, -0.05, 0.56), (0.62, 0.1, 1.05), 0.04, 0.055)
    with frame(b, Matrix.Translation((0.05, -0.04, 0.53)) @ Matrix.Rotation(math.radians(-38), 4, "Y")):
        for s in (-1, 1):
            q = [(-0.0, s * 0.03, -0.05), (0.12, s * 0.03, -0.05), (0.15, 0, -0.2), (-0.03, 0, -0.2)]
            b.face("metal", q if s < 0 else q[::-1], STEEL)
        b.box("metal", (0.0, -0.03, -0.05), (0.12, 0.03, 0.06), IRON)
    for i in range(9):
        a, d = b.rnd.uniform(0, 6.28), b.rnd.uniform(0.6, 1.05)
        with b.at(math.cos(a) * d, math.sin(a) * d, 0.08, b.rnd.uniform(0, 360), b.rnd.uniform(-8, 8)):
            h = b.rnd.uniform(0.09, 0.13)
            q = [(-0.12, -0.08), (0.12, -0.08), (0, 0.13)]
            b.face("lumber", [(-0.24, y, z) for y, z in q[::-1]], along=(0, 0, 1))
            b.face("lumber", [(0.24, y, z) for y, z in q], along=(0, 0, 1))
            for i in range(3):
                e, f = q[i], q[(i + 1) % 3]
                b.face("bark" if i == 0 else "lumber", [(-0.24, *e), (-0.24, *f), (0.24, *f), (0.24, *e)], along=(1, 0, 0))
    return b


def sawbuck():
    """A log held in cross-frames, half sawn."""
    b = Build("sawbuck", 76)
    for x in (-0.55, 0.55):
        for s in (-1, 1):
            b.beam("timber", (x + s * 0.05, -s * 0.45, -0.05), (x + s * 0.05, s * 0.4, 1.1), 0.09, 0.09)
    b.beam("timber", (-0.6, 0, 0.42), (0.6, 0, 0.42), 0.07)
    log(b, 0, 0.88, 2.1, 0.19)
    with frame(b, Matrix.Translation((0.85, 0, 1.1)) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Rotation(math.radians(8), 4, "Y")):
        b.box("metal", (-0.65, -0.004, -0.1), (0.65, 0.004, 0.06), STEEL)
        for i in range(16):
            x = -0.62 + i * 0.08
            b.face("metal", [(x, -0.004, -0.1), (x + 0.04, -0.004, -0.16), (x + 0.08, -0.004, -0.1)], STEEL)
            b.face("metal", [(x + 0.08, 0.004, -0.1), (x + 0.04, 0.004, -0.16), (x, 0.004, -0.1)], STEEL)
        for s in (-1, 1):
            b.beam("timber", (s * 0.66, 0, -0.08), (s * 0.7, 0, 0.26), 0.04)
    m = Mound(0.5, 0.4, 0.12, 2)
    with b.at(0.85, 0.05):
        m.skin(b, "lumber", (1.0, 0.95, 0.8), 3, 10, 0.1)
    return b


# ---------------------------------------------------------------- Farm and Greenhouse

def bale(b, p, turn, tint=WHITE):
    with b.at(*p, turn):
        l, w, h = 0.55, 0.3, 0.42
        c = 0.05
        b.box("hay", (-l, -w, 0), (l, w, h), tint, along=(0, 0, 1), skip="xXZ", spread=0.12)
        b.box("hay", (-l, -w, 0), (l, w, h), tint, along=(0, 1, 0), skip="yYz", spread=0.12)
        for x in (-0.24, 0.24):
            b.box("timber", (x - 0.012, -w - 0.012, -0.01), (x + 0.012, w + 0.012, h + 0.012), (0.9, 0.8, 0.6))
        for i in range(10):
            a = Vector((b.rnd.uniform(-l, l), b.rnd.choice((-w, w)), b.rnd.uniform(0.02, h)))
            d = Vector((b.rnd.uniform(-1, 1), 0.7 * (1 if a.y > 0 else -1), b.rnd.uniform(-0.6, 0.8))).normalized() * 0.13
            s = Vector((0.012, 0, 0.012))
            b.face("hay", [a - s, a + s, a + d], (1.0, 0.95, 0.8))
            b.face("hay", [a + s, a - s, a + d], (1.0, 0.95, 0.8))


def hay_bales():
    b = Build("hay_bales", 81)
    for p, a in (((-0.6, 0.35, 0), 2), ((0.55, 0.38, 0), -4), ((-0.02, -0.3, 0), 3), ((-0.1, 0.32, 0.42), 88), ((0.55, 0.3, 0.42), 94), ((0.2, 0.32, 0.84), 8), ((1.35, -0.45, 0), 60)):
        bale(b, p, a)
    m = Mound(1.0, 0.45, 0.13, 6)
    with b.at(-0.5, -0.8):
        m.skin(b, "hay", grey(0.9), 3, 12)
    return b


def haystack():
    b = Build("haystack", 82)
    prof = [(0.0, 1.25), (0.35, 1.45), (0.9, 1.4), (1.45, 1.05), (1.9, 0.6), (2.2, 0.22), (2.3, 0.05)]
    sides = 16
    rows = [[Vector((math.cos(a) * r * k, math.sin(a) * r * k, z - 0.05)) for a, k in ((math.tau * j / sides, 1 + 0.13 * noise.noise(Vector((math.cos(math.tau * j / sides) * 2, math.sin(math.tau * j / sides) * 2, z * 1.4)))) for j in range(sides))] for z, r in prof]
    for r0, r1 in zip(rows, rows[1:]):
        for j in range(sides):
            q = (j + 1) % sides
            b.face("hay", [r0[j], r0[q], r1[q], r1[j]], b.tone(WHITE, 0.08), (r0[q] - r0[j]) + UP * 1.2)
    b.tube("timber", [(0, 0, 2.1), (0.03, 0, 2.85)], 0.045, 6)
    for i in range(90):
        a, t = b.rnd.uniform(0, math.tau), b.rnd.uniform(0, 5.6)
        k = int(t)
        z, r = (prof[k][n] + (prof[k + 1][n] - prof[k][n]) * (t - k) for n in (0, 1))
        p = Vector((math.cos(a) * r * 0.98, math.sin(a) * r * 0.98, z - 0.05))
        d = Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, b.rnd.uniform(-0.28, -0.1)))
        s = Vector((-math.sin(a), math.cos(a), 0)) * 0.03
        b.face("hay", [p - s, p + s, p + d], b.tone(WHITE, 0.15))
        b.face("hay", [p + s, p - s, p + d], b.tone(grey(0.7), 0.15))
    # Pitchfork.
    b.tube("timber", [(1.0, -1.5, 0.0), (0.7, -1.0, 1.55)], 0.022, 6)
    for s in (-1, 0, 1):
        b.beam("metal", (0.7 + s * 0.07, -1.0, 1.55), (0.62 + s * 0.08, -0.88, 1.92), 0.014, 0.014, STEEL)
    b.beam("metal", (0.61, -1.0, 1.55), (0.79, -1.0, 1.55), 0.02, 0.02, STEEL)
    return b


def grain_sacks():
    b = Build("grain_sacks", 83)
    for i, (x, y, z, a) in enumerate(((-0.5, 0.2, 0, 4), (0.42, 0.22, 0, -8), (-0.45, -0.38, 0, 10), (0.45, -0.32, 0, -3), (0.0, 0.15, 0.32, 95), (-0.45, -0.05, 0.32, 80), (0.5, 0.0, 0.33, 12))):
        bag(b, (x, y, z), a, 1.0)
    bag(b, (1.2, -0.1, 0), 20, 1.0, True)
    bag(b, (-1.2, -0.25, 0), 60, 0.95, True, (1.0, 0.92, 0.8))
    m = Mound(0.35, 0.3, 0.12, 2)
    with b.at(0.95, -0.7):
        m.skin(b, "hay", (1.0, 0.85, 0.5), 3, 10)
    return b


def veg(b, kind, x, y, z):
    r = b.rnd
    if kind == "orange" or kind == "lemon":
        c = (1.0, 0.5, 0.12) if kind == "orange" else (1.0, 0.86, 0.22)
        k = r.uniform(0.055, 0.07)
        b.tube("leaf", [(x, y, z - k), (x, y, z - k * 0.6), (x, y, z), (x, y, z + k * 0.6), (x, y, z + k)], [k * 0.2, k * 0.8, k, k * 0.8, k * 0.2], 7, b.tone(c, 0.1), cap=False)
    elif kind == "corn":
        with b.at(x, y, z, r.uniform(-15, 15) + r.choice((0, 180))):
            b.tube("hay", [(-0.13, 0, 0), (-0.05, 0, 0), (0.08, 0, 0), (0.16, 0, 0)], [0.02, 0.042, 0.038, 0.012], 7, (1.0, 0.9, 0.45))
            for a in (0.5, 2.6, 4.4):
                d = Vector((0, math.cos(a), math.sin(a)))
                b.face("leaf", [Vector((-0.17, 0, 0)), Vector((-0.02, 0, 0)) + d * 0.075, Vector((0.05, 0, 0)) + d * 0.055], (0.5, 0.62, 0.25))


def crop_crates():
    b = Build("crop_crates", 84)
    def tray(x, y, z, a, kind):
        with b.at(x, y, z, a):
            w, d, h = 0.42, 0.3, 0.26
            for i in range(2):
                q = 0.02 + i * 0.12
                for s in (-1, 1):
                    b.box("plank", (-w, s * d - 0.012, q), (w, s * d + 0.012, q + 0.1), along=(1, 0, 0), spread=0.2)
                    b.box("plank", (s * w - 0.012, -d, q), (s * w + 0.012, d, q + 0.1), along=(0, 1, 0), spread=0.2)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    b.box("timber", (sx * w - 0.03, sy * d - 0.03, 0), (sx * w + 0.03, sy * d + 0.03, h + 0.02))
            b.box("plank", (-w, -d, 0.0), (w, d, 0.02), along=(1, 0, 0), skip="z")
            b.face("soil", [(-w, -d, 0.17), (w, -d, 0.17), (w, d, 0.17), (-w, d, 0.17)], (0.6, 0.5, 0.35))
            nx, ny = (3, 5) if kind == "corn" else (6, 4)
            for i in range(nx):
                for j in range(ny):
                    veg(b, kind, (i - (nx - 1) / 2) * 2 * w / nx * 0.95, (j - (ny - 1) / 2) * 2 * d / ny * 0.95, 0.2 + b.rnd.uniform(0, 0.05))
    tray(-0.5, 0.1, 0, 3, "orange")
    tray(0.48, 0.12, 0, -4, "corn")
    tray(-0.05, 0.12, 0.3, 5, "lemon")
    tray(0.15, -0.68, 0, 12, "corn")
    bag(b, (-0.75, -0.6, 0), 30, 0.8, True)
    return b


def water_trough():
    b = Build("water_trough", 85)
    w, d = 1.1, 0.36
    for s in (-1, 1):
        b.box("plank", (-w, s * d - 0.04, 0.12), (w, s * d + 0.04, 0.62), along=(1, 0, 0))
        b.box("plank", (s * w - 0.04, -d, 0.12), (s * w + 0.04, d, 0.62), along=(0, 1, 0))
        b.box("timber", (s * 0.75 - 0.08, -d - 0.1, 0), (s * 0.75 + 0.08, d + 0.1, 0.13), skip="z")
        for e in (-1, 1):
            b.box("metal", (s * 0.75 - 0.03, e * d - 0.055, 0.1), (s * 0.75 + 0.03, e * d + 0.055, 0.64), IRON)
    b.face("metal", [(-w, -d, 0.52), (w, -d, 0.52), (w, d, 0.52), (-w, d, 0.52)], (0.16, 0.24, 0.28))
    # Hand pump.
    x = 1.45
    b.tube("metal", [(x, 0, -0.1), (x, 0, 1.15)], 0.09, 8, IRON)
    b.tube("metal", [(x, 0, 1.15), (x, 0, 1.32)], [0.12, 0.05], 8, IRON)
    b.tube("metal", [(x, 0, 0.9), (x - 0.35, 0, 0.92), (x - 0.42, 0, 0.8)], 0.05, 7, IRON)
    b.beam("metal", (x, 0, 1.25), (x + 0.5, 0, 0.85), 0.035, 0.05, BRASS)
    b.box("stone", (x - 0.25, -0.25, -0.3), (x + 0.25, 0.25, 0.06), skip="z")
    return b


def hand_cart():
    """Two-wheeled cart with sacks and a bale."""
    b = Build("hand_cart", 86)
    z = 0.72
    b.box("plank", (-1.0, -0.6, z), (1.0, 0.6, z + 0.06), along=(1, 0, 0))
    for y in (-0.62, 0.62):
        b.beam("timber", (-1.05, y * 0.8, z - 0.05), (2.0, y * 0.72, z - 0.05), 0.08, 0.1)
        b.box("plank", (-1.0, y - 0.02, z + 0.14), (1.0, y + 0.02, z + 0.42), along=(1, 0, 0))
        for x in (-0.9, 0, 0.9):
            b.box("timber", (x - 0.04, y - 0.04, z), (x + 0.04, y + 0.04, z + 0.48), skip="z")
        s = 1 if y > 0 else -1
        c = Vector((-0.1, y + s * 0.16, 0.58))
        b.ring("timber", c, (0, 1, 0), 0.58, 0.075, 18)
        b.ring("metal", c, (0, 1, 0), 0.6, 0.03, 18, IRON)
        b.tube("timber", [c - Vector((0, 0.09, 0)), c + Vector((0, 0.09, 0))], 0.1, 8)
        for i in range(8):
            a = math.tau * i / 8
            d = Vector((math.cos(a), 0, math.sin(a)))
            b.beam("timber", c + d * 0.08, c + d * 0.53, 0.04, 0.04)
    b.tube("metal", [(-0.1, -0.8, 0.58), (-0.1, 0.8, 0.58)], 0.035, 6, IRON)
    b.box("plank", (-1.03, -0.6, z + 0.08), (-0.99, 0.6, z + 0.42), along=(0, 1, 0))
    b.beam("timber", (1.98, -0.46, z - 0.05), (1.98, 0.46, z - 0.05), 0.05)
    b.beam("timber", (1.2, 0, z), (1.35, 0, 0.0), 0.06)
    bale(b, (-0.45, 0, z + 0.06), 90)
    bag(b, (0.35, -0.25, z + 0.06), 5)
    bag(b, (0.4, 0.27, z + 0.06), -7)
    bag(b, (0.38, 0.0, z + 0.36), 85)
    return b


HERBS = {"green": (0.36, 0.60, 0.26), "sage": (0.50, 0.66, 0.52), "red": (0.62, 0.12, 0.14)}


def herb_bed():
    """Raised planter: three rows of herbs, one of them Bloody Heart red."""
    b = Build("herb_bed", 91)
    w, d, h = 1.5, 0.65, 0.5
    for s in (-1, 1):
        b.box("plank", (-w, s * d - 0.04, -0.2), (w, s * d + 0.04, h), along=(1, 0, 0), skip="z")
        b.box("plank", (s * w - 0.04, -d, -0.2), (s * w + 0.04, d, h), along=(0, 1, 0), skip="z")
        for e in (-1, 1):
            b.box("timber", (s * w - 0.07, e * d - 0.07, -0.2), (s * w + 0.07, e * d + 0.07, h + 0.08), skip="z")
        b.box("metal", (-w - 0.05, s * d - 0.06, h - 0.02), (w + 0.05, s * d + 0.06, h + 0.02), COPPER)
    b.face("soil", [(-w, -d, h - 0.08), (w, -d, h - 0.08), (w, d, h - 0.08), (-w, d, h - 0.08)])
    for i in range(7):
        x = -1.26 + i * 0.42
        tuft(b, x, -0.4, h - 0.08, 8, 0.28, HERBS["sage"], lean=0.8)
        tuft(b, x + 0.08, 0.0, h - 0.08, 9, 0.42, HERBS["green"], lean=0.6)
        tuft(b, x, 0.42, h - 0.08, 6, 0.4, (0.30, 0.42, 0.24), lean=0.7)
        b.tube("leaf", [(x, 0.42, h - 0.1), (x + 0.02, 0.42, h + 0.42)], 0.012, 5, (0.35, 0.2, 0.2))
        for k in range(6):
            a = math.tau * k / 6
            q = Vector((x + 0.02, 0.42, h + 0.4))
            e = q + Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, 0.07))
            s = Vector((-math.sin(a), math.cos(a), 0)) * 0.05
            m = q.lerp(e, 0.55) + UP * 0.03
            b.face("leaf", [q, m - s, e, m + s], b.tone((0.9, 0.12, 0.16), 0.15))
    b.tube("metal", [(-w, 0.22, h + 0.02), (w, 0.22, h + 0.02)], 0.03, 6, COPPER)
    return b


def potting_bench():
    b = Build("potting_bench", 92)
    b.box("plank", (-1.1, -0.38, 0.86), (1.1, 0.38, 0.92), along=(1, 0, 0))
    b.box("plank", (-1.0, -0.3, 0.25), (1.0, 0.32, 0.29), along=(1, 0, 0))
    b.box("plank", (-1.1, 0.34, 0.92), (1.1, 0.38, 1.35), along=(1, 0, 0))
    b.box("plank", (-1.1, 0.14, 1.35), (1.1, 0.4, 1.39), along=(1, 0, 0))
    for x in (-1.0, 1.0):
        for y in (-0.32, 0.32):
            b.box("timber", (x - 0.05, y - 0.05, -0.05), (x + 0.05, y + 0.05, 0.86), skip="zZ")
    clay = (1.0, 0.62, 0.45)
    def pot(x, y, z, s, plant=None):
        t = b.tone(clay, 0.15)
        b.tube("hide", [(x, y, z), (x, y, z + 0.2 * s)], [0.085 * s, 0.12 * s], 10, t, cap=False)
        b.tube("hide", [(x, y, z + 0.2 * s), (x, y, z + 0.25 * s)], 0.135 * s, 10, t)
        b.tube("soil", [(x, y, z + 0.25 * s), (x, y, z + 0.255 * s)], 0.115 * s, 10)
        if plant:
            tuft(b, x, y, z + 0.25 * s, 8, 0.32 * s, HERBS[plant], r=0.05, lean=0.7)
    pot(-0.85, 0.0, 0.92, 1.0, "green")
    pot(-0.5, 0.08, 0.92, 1.2, "red")
    pot(0.85, 0.05, 0.92, 1.0, "sage")
    pot(-0.7, 0.26, 1.39, 0.7, "sage")
    pot(-0.2, 0.26, 1.39, 0.75, "green")
    for i in range(4):
        pot(0.3 + i * 0.22, 0.27, 1.39, 0.6)
    for x in (-0.7, -0.3, 0.05):
        pot(x, 0.0, 0.29, 1.3)
    bag(b, (0.6, 0.0, 0.29), 10, 0.62)
    m = Mound(0.26, 0.2, 0.12, 3)
    with b.at(0.2, -0.05, 0.92):
        m.skin(b, "soil", WHITE, 3, 10)
    b.beam("metal", (0.42, -0.2, 0.96), (0.6, -0.25, 0.94), 0.05, 0.012, STEEL)
    b.beam("timber", (0.6, -0.25, 0.945), (0.72, -0.28, 0.945), 0.03)
    return b


# ---------------------------------------------------------------- Hunting Lodge

def hide_rack():
    """A hide laced into a frame to dry."""
    b = Build("hide_rack", 95)
    lean = Matrix.Rotation(math.radians(-10), 4, "X")
    with frame(b, lean):
        for x in (-0.95, 0.95):
            b.tube("timber", [(x, 0, -0.1), (x * 0.98, 0, 2.15)], 0.05, 7)
        for z in (0.3, 1.95):
            b.tube("timber", [(-1.12, -0.03, z), (1.12, -0.03, z)], 0.045, 7)
        out = [(0, 1.78), (0.16, 1.62), (0.55, 1.74), (0.72, 1.62), (0.52, 1.38), (0.5, 1.0), (0.66, 0.66), (0.6, 0.5), (0.3, 0.68), (0.08, 0.52), (0.0, 0.42)]
        out = out + [(-x, z) for x, z in out[-2:0:-1]]
        c = Vector((0, 0.02, 1.15))
        n = len(out)
        pt = [Vector((x, 0.0 + 0.02 * noise.noise(Vector((x * 3, z * 3, 0))), z)) for x, z in out]
        for i in range(n):
            p, q = pt[i], pt[(i + 1) % n]
            mp, mq = p.lerp(c, 0.5), q.lerp(c, 0.5)
            b.face("hide", [q, p, mp, mq], [grey(0.75), grey(0.75), WHITE, WHITE], (0, 0, 1))
            b.face("hide", [mq, mp, c], WHITE, (0, 0, 1))
        for p in pt[::2]:
            d = Vector((p.x, 0, p.z - 1.15))
            if abs(d.x) * 0.85 > abs(d.z):
                e = Vector((0.95 * (1 if d.x > 0 else -1), 0, p.z + 0.08))
            else:
                e = Vector((p.x * 1.15, -0.03, 1.95 if d.z > 0 else 0.3))
            b.beam("sack", p, e, 0.014, 0.014, (1.0, 0.95, 0.8))
    for x in (-0.93, 0.93):
        b.tube("timber", [(x, 0.36, 1.9), (x, 1.0, -0.1)], 0.04, 6)
    return b


def pelt_pile():
    """Tanned hides folded over a bench, a scraping knife on top."""
    b = Build("pelt_pile", 96)
    pallet(b, 1.5, 1.1)
    z = 0.14
    for i in range(7):
        w, d, h = b.rnd.uniform(1.0, 1.3), b.rnd.uniform(0.75, 0.95), b.rnd.uniform(0.07, 0.11)
        t = b.tone(b.rnd.choice(((1.0, 0.95, 0.9), (0.6, 0.5, 0.45), (0.9, 0.75, 0.6), (0.4, 0.36, 0.36))), 0.1)
        with b.at(b.rnd.uniform(-0.05, 0.05), b.rnd.uniform(-0.05, 0.05), z, b.rnd.uniform(-9, 9)):
            n = 10
            ring = []
            for k in range(4 * n // 2):
                a = math.tau * k / (2 * n)
                x, y = max(-1, min(1, math.cos(a) * 1.3)), max(-1, min(1, math.sin(a) * 1.3))
                j = 1 + 0.12 * noise.noise(Vector((k * 0.8, i * 3.0, 0)))
                ring.append(Vector((x * w / 2 * j, y * d / 2 * j, 0)))
            droop = [Vector((p.x * 1.03, p.y * 1.03, h * 0.35)) for p in ring]
            top = [Vector((p.x * 0.93, p.y * 0.93, h + 0.012 * noise.noise(p * 4))) for p in ring]
            m = len(ring)
            for k in range(m):
                q = (k + 1) % m
                b.face("hide", [ring[k], ring[q], droop[q], droop[k]], tuple(c * 0.6 for c in t), smooth=True)
                b.face("hide", [droop[k], droop[q], top[q], top[k]], t, smooth=True)
            b.face("hide", top, t)
        z += h
    b.beam("metal", (-0.2, -0.05, z + 0.02), (0.12, 0.05, z + 0.02), 0.05, 0.012, STEEL)
    b.beam("timber", (0.12, 0.05, z + 0.025), (0.26, 0.095, z + 0.025), 0.035)
    return b


def meat_rack():
    """Drying poles hung with strips of meat over a banked fire."""
    b = Build("meat_rack", 97)
    for x in (-1.0, 1.0):
        for s in (-1, 1):
            b.tube("timber", [(x, s * 0.6, -0.1), (x, -s * 0.09, 1.85)], 0.04, 6)
    for y, z in ((0, 1.68), (-0.3, 1.0), (0.3, 1.0)):
        b.tube("timber", [(-1.2, y, z), (1.2, y, z)], 0.03, 6)
        for i in range(9):
            x = -0.85 + i * 0.21 + b.rnd.uniform(-0.03, 0.03)
            h, w = b.rnd.uniform(0.3, 0.5), b.rnd.uniform(0.045, 0.07)
            t = b.tone((0.75, 0.32, 0.26), 0.25)
            b.tube("hide", [(x, y, z + 0.035), (x, y, z - h * 0.5), (x + b.rnd.uniform(-0.03, 0.03), y, z - h)], [w * 0.6, w, w * 0.35], 5, t)
    for i in range(9):
        a = math.tau * i / 9
        chunk(b, "rock", (math.cos(a) * 0.42, math.sin(a) * 0.36, 0.05), 0.12)
    m = Mound(0.36, 0.3, 0.1, 2)
    m.skin(b, "soil", grey(0.6), 3, 9)
    for i in range(14):
        chunk(b, "molten" if i % 3 == 0 else "ore", m.spot(b.rnd, 0.8)[0], 0.045, ORES["coal"][0])
    for a in (20, 80, 140):
        with b.at(0, 0, 0.12, a):
            b.tube("bark", [(-0.3, 0, 0), (0.3, 0, 0.05)], 0.05, 6, grey(0.35))
    b.light("amber", 0, 0, 0.4, 4)
    return b


# ---------------------------------------------------------------- any yard

def tool_rack():
    """Picks, shovels and an axe on a board."""
    b = Build("tool_rack", 98)
    for x in (-0.9, 0.9):
        b.beam("timber", (x, 0.1, -0.2), (x, 0.1, 1.75), 0.11)
        b.beam("timber", (x, 0.1, 1.0), (x, 0.65, -0.05), 0.08)
    for z in (0.45, 1.4):
        b.box("plank", (-1.0, 0.0, z), (1.0, 0.05, z + 0.2), along=(1, 0, 0))
    def haft(x, z0, z1):
        b.tube("timber", [(x, -0.07, z0), (x, -0.07, z1)], 0.02, 6, (1.0, 0.9, 0.75))
    for x in (-0.72, -0.36):            # picks
        haft(x, 0.25, 1.6)
        b.tube("metal", [(x - 0.3, -0.07, 1.47), (x - 0.13, -0.07, 1.57), (x + 0.13, -0.07, 1.57), (x + 0.3, -0.07, 1.47)], [0.008, 0.03, 0.03, 0.008], 6, STEEL)
    for x in (0.02, 0.36):              # shovels, blade up
        haft(x, 0.15, 1.35)
        q = [(x - 0.1, -0.08, 1.3), (x + 0.1, -0.08, 1.3), (x + 0.11, -0.1, 1.55), (x, -0.11, 1.68), (x - 0.11, -0.1, 1.55)]
        b.face("metal", q, IRON)
        b.face("metal", q[::-1], IRON)
    haft(0.7, 0.45, 1.6)                # axe
    b.box("metal", (0.67, -0.1, 1.42), (0.76, -0.04, 1.58), IRON)
    for s in (-1, 1):
        q = [(0.76, -0.07 + s * 0.03, 1.43), (0.93, -0.07, 1.38), (0.93, -0.07, 1.62), (0.76, -0.07 + s * 0.03, 1.57)]
        b.face("metal", q if s < 0 else q[::-1], STEEL)
    b.lamp(-0.9, -0.12, 1.75, "glass", 0.1, 0.1)
    return b


def grindstone():
    b = Build("grindstone", 99)
    for x in (-0.28, 0.28):
        for s in (-1, 1):
            b.beam("timber", (x, s * 0.5, -0.05), (x, s * 0.06, 0.85), 0.09)
        b.box("timber", (x - 0.05, -0.12, 0.8), (x + 0.05, 0.12, 0.92))
    for s in (-1, 1):
        b.beam("timber", (-0.28, s * 0.38, 0.2), (0.28, s * 0.38, 0.2), 0.07)
    b.tube("cutstone", [(-0.09, 0, 0.88), (0.09, 0, 0.88)], 0.44, 20, grey(0.8))
    b.tube("metal", [(-0.4, 0, 0.88), (0.48, 0, 0.88)], 0.03, 6, IRON)
    b.beam("metal", (0.46, 0, 0.88), (0.46, 0.14, 0.68), 0.03, 0.04, IRON)
    b.tube("timber", [(0.46, 0.14, 0.68), (0.62, 0.14, 0.68)], 0.025, 6)
    b.box("metal", (-0.17, -0.42, 0.32), (0.17, 0.42, 0.52), IRON, skip="Z")
    b.box("metal", (-0.15, -0.4, 0.46), (0.15, 0.4, 0.47), (0.14, 0.2, 0.22))
    return b


def crate_stack():
    b = Build("crate_stack", 100)
    crate(b, -0.5, 0.2, 0.45, 4)
    crate(b, 0.52, 0.25, 0.4, -9)
    crate(b, -0.35, 0.22, 0.35, 16, 0.93)
    crate(b, 0.1, -0.68, 0.3, 28)
    barrel(b, 0.95, -0.5)
    barrel(b, -0.75, -0.65, (0.9, 0.8, 0.65))
    return b


GILT = (0.95, 0.64, 0.3)
COIN = (1.7, 1.2, 0.45)


def _strap(b, x, w, rx, rz, steps=7):
    """A gilt band over the vaulted lid, hinge line at y 0."""
    arc = [(math.pi * i / steps) for i in range(steps + 1)]
    pts = [(rx - math.cos(a) * rx * 1.03, math.sin(a) * rz * 1.06) for a in arc]
    for (y0, z0), (y1, z1) in zip(pts[:-1], pts[1:]):
        b.beam("metal", (x, -y0, z0), (x, -y1, z1), w, 0.03, GILT)


def ruin_chest():
    """The chest in a ruin (RuinChest.gd): open box, its lid is ruin_chest_lid."""
    b = Build("ruin_chest", 210)
    w, d, h, t = 0.62, 0.37, 0.5, 0.05
    dark = (0.62, 0.45, 0.36)
    b.box("plank", (-w, -d, 0.05), (w, -d + t, h), dark, along=(1, 0, 0))
    b.box("plank", (-w, d - t, 0.05), (w, d, h), dark, along=(1, 0, 0))
    b.box("plank", (-w, -d + t, 0.05), (-w + t, d - t, h), dark, along=(0, 1, 0))
    b.box("plank", (w - t, -d + t, 0.05), (w, d - t, h), dark, along=(0, 1, 0))
    b.box("plank", (-w, -d, 0.03), (w, d, 0.09), dark)
    b.box("metal", (-w + t, -d + t, 0.09), (w - t, d - t, 0.3), COIN)
    for _ in range(34):
        chunk(b, "metal", (b.rnd.uniform(-0.5, 0.5), b.rnd.uniform(-0.27, 0.27), b.rnd.uniform(0.29, 0.37)), b.rnd.uniform(0.03, 0.07), COIN, 0.4)
    e = 0.02
    for z in (0.03, h - 0.07):
        b.box("metal", (-w - e, -d - e, z), (w + e, -d, z + 0.08), GILT)
        b.box("metal", (-w - e, d, z), (w + e, d + e, z + 0.08), GILT)
        b.box("metal", (-w - e, -d, z), (-w, d, z + 0.08), GILT)
        b.box("metal", (w, -d, z), (w + e, d, z + 0.08), GILT)
    for x in (-0.34, 0.34):
        b.box("metal", (x - 0.05, -d - e, 0.1), (x + 0.05, -d, h - 0.06), GILT)
    for x in (-w, w):
        for y in (-d, d):
            b.box("metal", (x - 0.05, y - 0.05, 0.0), (x + 0.05, y + 0.05, h - 0.02), GILT)
            b.box("metal", (x - 0.07, y - 0.07, 0.0), (x + 0.07, y + 0.07, 0.07), GILT)
    b.box("metal", (-0.11, -d - 0.035, 0.2), (0.11, -d, 0.42), GILT)
    b.box("metal", (-0.02, -d - 0.045, 0.25), (0.02, -d - 0.03, 0.33), IRON)
    for s in (-1, 1):
        b.ring("metal", (s * (w + 0.05), 0.0, 0.28), (1, 0, 0), 0.09, 0.016, 10, IRON)
    return b


def ruin_chest_lid():
    """Its origin is the hinge; the front of the lid is at y -0.74."""
    b = Build("ruin_chest_lid", 211)
    w, d, rz, steps = 0.62, 0.37, 0.27, 7
    dark = (0.62, 0.45, 0.36)
    pts = [(-(d - math.cos(math.pi * i / steps) * d), math.sin(math.pi * i / steps) * rz) for i in range(steps + 1)]
    for (y0, z0), (y1, z1) in zip(pts[:-1], pts[1:]):
        b.face("plank", [(-w, y0, z0), (-w, y1, z1), (w, y1, z1), (w, y0, z0)], dark, along=(1, 0, 0))
    b.face("plank", [(w, y, z) for y, z in reversed(pts)], dark, along=(0, 1, 0))
    b.face("plank", [(-w, y, z) for y, z in pts], dark, along=(0, 1, 0))
    b.face("plank", [(-w, -2 * d, 0.012), (-w, 0, 0.012), (w, 0, 0.012), (w, -2 * d, 0.012)], (0.3, 0.2, 0.16), along=(1, 0, 0))
    for x in (-w + 0.03, -0.34, 0.34, w - 0.03):
        _strap(b, x, 0.1 if abs(x) < 0.5 else 0.08, d, rz)
    b.box("metal", (-w - 0.02, -2 * d - 0.02, 0.0), (w + 0.02, -2 * d + 0.02, 0.06), GILT)
    b.box("metal", (-w - 0.02, -0.02, 0.0), (w + 0.02, 0.02, 0.06), GILT)
    b.box("metal", (-0.07, -2 * d - 0.05, -0.1), (0.07, -2 * d - 0.015, 0.09), GILT)
    crystal(b, "aether", (0.0, -2 * d - 0.03, 0.06), (0, -1, 0.2), 0.05, 0.1)
    return b


def cold_camp():
    """A campfire dead for days: ringed stones, burnt-through logs, drifted snow."""
    b = Build("cold_camp", 212)
    n = 11
    for i in range(n):
        a = math.tau * (i + b.rnd.uniform(-0.15, 0.15)) / n
        s = b.rnd.uniform(0.15, 0.22)
        chunk(b, "quarried", (math.cos(a) * 0.72, math.sin(a) * 0.72, s * 0.35), s, (0.62, 0.6, 0.6), 0.75)
    Mound(0.72, 0.72, 0.09, 31, 0.3).skin(b, "soil", (0.55, 0.54, 0.56), 3, 11)
    char = (0.2, 0.18, 0.18)
    for turn, l, r in ((0.4, 0.62, 0.075), (1.5, 0.52, 0.065), (2.6, 0.6, 0.07), (3.9, 0.5, 0.06), (5.1, 0.58, 0.07)):
        c, s = math.cos(turn), math.sin(turn)
        b.tube("bark", [(c * l * 1.15, s * l * 1.15, 0.1), (c * l * 0.6, s * l * 0.6, 0.17), (c * 0.07, s * 0.07, 0.27)], [r, r * 0.95, r * 0.45], 7, char)
    # Two poles of the pot hanger still stand; the third has fallen.
    for x in (-0.95, 0.95):
        b.tube("bark", [(x, 0, -0.2), (x * 0.97, 0.02, 0.62)], 0.035, 6, (0.75, 0.7, 0.66))
        for k in (-1, 1):
            b.tube("bark", [(x * 0.97, 0.02, 0.6), (x * 0.97 + 0.02, 0.02 + k * 0.09, 0.76)], [0.026, 0.016], 5, (0.75, 0.7, 0.66))
    b.tube("bark", [(-0.95, 0.03, 0.66), (0.35, 0.5, 0.12)], [0.028, 0.024], 6, (0.75, 0.7, 0.66))
    for x, y, r, h in ((-0.62, 0.55, 0.42, 0.2), (0.66, -0.5, 0.36, 0.15), (0.1, 0.8, 0.34, 0.14)):
        with frame(b, Matrix.Translation((x, y, -0.01))):
            Mound(r, r * 0.8, h, x * 5, 0.2, 1.8).skin(b, "snow", WHITE, 3, 10, 0.03, True)
    return b


RUINS = [ruin_chest, ruin_chest_lid]
INDUSTRIAL = [scrap_heap_large, scrap_heap_small, scrap_sheets, pipe_pile, pipe_spill, girder_stack, gear_pile, drums, boiler_wreck,
              engine_wreck, scrap_bin, storage_tank, pipe_run, valve_stand, cable_reel, tin_fence]
HOLDINGS = [ore_bin, ore_cart, ingot_stack, cut_stone, crucible, casting_moulds, anvil_block, lumber_stack, firewood, chopping_block,
            sawbuck, hay_bales, haystack, grain_sacks, crop_crates, water_trough, hand_cart, herb_bed, potting_bench, hide_rack,
            pelt_pile, meat_rack, tool_rack, grindstone, crate_stack, foundry]
TARGETS = {f.__name__: f for f in INDUSTRIAL + HOLDINGS + RUINS + [cold_camp]}
TARGETS |= {"ore_" + k: ore_pile(k, 40 + i) for i, k in enumerate(ORES)}
TARGETS |= {"log_pile": logs("log_pile", 71, (5, 4, 3), 0.3, 4.2), "log_pile_small": logs("log_pile_small", 72, (3, 2, 1), 0.21, 2.6)}


def main():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or TARGETS:
        root = TARGETS[name]().finish(reach=2.2 if name == "foundry" else 0.8)
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
        folder = os.path.join(DOODADS, "buildings" if name == "foundry" else "props")
        os.makedirs(folder, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(folder, name + ".glb")), use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
        tris = {c.name[len(name) + 1:]: sum(len(p.vertices) - 2 for p in c.data.polygons) for c in root.children if c.type == "MESH"}
        print("built", name, sum(tris.values()), tris)
        for c in list(root.children) + [root]:
            bpy.data.objects.remove(c, do_unlink=True)


if __name__ == "__main__":
    main()
