"""Crypts under the ruins of the open world (levels/world/WorldRuins.gd). Original designs.

Run headless:  blender -b --factory-startup --python tools/blender/build_crypts.py -- [name ...]
Writes assets/models/doodads/sites/<name>.glb, with collision (building_post_import.gd). Built from
building_kit.py and prop_kit.py. All share one origin: the middle of the stair opening, z 0 the ground
at its front edge. You enter from -Y and go down towards +Y. WorldCrypt.gd repeats these measures.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from prop_kit import *  # noqa: E402,F403

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "doodads", "sites")
HALF, OPEN = 1.2, 2.4                 # the opening: half its width and length
TOP, FLOOR, STEPS, RUN = 0.0, -5.4, 28, 0.3
FOOT = -OPEN + STEPS * RUN            # where the stairs end
ROOM = FOOT + 0.6                     # and the room begins
RISE = (TOP - FLOOR) / STEPS
DOOR = -2.96
PALE, DARK, DUSK = (0.78, 0.76, 0.72), (0.55, 0.54, 0.53), (0.42, 0.41, 0.42)


def grid(b, mat, o, u, v, nu, nv, tint=PALE):
    """A flat panel in nu x nv pieces, facing u x v."""
    o, u, v = Vector(o), Vector(u), Vector(v)
    for i in range(nu):
        for j in range(nv):
            p = [o + u * (x / nu) + v * (y / nv) for x, y in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            b.face(mat, p, tint)


def block(b, lo, hi, tint=PALE, mat="cutstone"):
    b.box(mat, lo, hi, tint, spread=0.14)


def mark(b, x, y, z, r, w=0.07, mat="aether"):
    """The builders' upright diamond, on a wall that faces -Y."""
    c = [(x, y - 0.03, z + r), (x + r * 0.68, y - 0.03, z), (x, y - 0.03, z - r), (x - r * 0.68, y - 0.03, z)]
    for p, q in zip(c, c[1:] + c[:1]):
        b.beam(mat, p, q, w, 0.05)


def crypt_stairs():
    b = Build("crypt_stairs", 301)
    slope = (TOP - FLOOR) / (STEPS * RUN)

    def roof(y):
        return 0.02 if y <= OPEN + 1e-4 else -0.6 - (y - OPEN) * slope
    # the kerb round it is stair_kerb in build_ruins.py, in the country's own stone
    block(b, (-HALF, -OPEN - 0.1, -0.9), (HALF, -OPEN, 0.0), DARK)
    # shaft walls, in strips that follow the stairs
    for i in range(STEPS):
        y0, y1 = -OPEN + i * RUN, -OPEN + (i + 1) * RUN
        r0, r1 = roof(y0 + 1e-3), roof(y1)
        f0, f1 = TOP - i * RISE - 0.35, TOP - (i + 1) * RISE - 0.35
        for k in range(3):
            a0, a1, c0, c1 = (f + (r - f) * t / 3 for t in (k, k + 1) for f, r in ((f0, r0), (f1, r1)))
            tone = tuple(c * (1 if k else 0.85) for c in PALE)
            b.face("cutstone", [(-HALF, y0, a0), (-HALF, y1, a1), (-HALF, y1, c1), (-HALF, y0, c0)], tone)
            b.face("cutstone", [(HALF, y1, a1), (HALF, y0, a0), (HALF, y0, c0), (HALF, y1, c1)], tone)
        z = TOP - i * RISE
        b.box("stone", (-HALF, y0, z - 0.4), (HALF, y1 + 0.03, z), DARK, skip="xXzY", spread=0.16)
    # tunnel roof with ribs, and the lintel over it
    grid(b, "cutstone", (-HALF, OPEN, -0.6), (2 * HALF, 0, 0), (0, 0, 0.62), 2, 1)
    grid(b, "cutstone", (-HALF, FOOT, roof(FOOT)), (2 * HALF, 0, 0), (0, OPEN - FOOT, -0.6 - roof(FOOT)), 2, 5, DUSK)
    for y in (OPEN + 0.12, OPEN + 1.9):
        z = roof(y + 0.12)
        block(b, (-HALF, y - 0.12, z - 0.1), (HALF, y + 0.12, z + 0.2), DARK)
    # landing
    for s in (-1, 1):
        o = (s * HALF, FOOT if s < 0 else ROOM, FLOOR)
        grid(b, "cutstone", o, (0, -s * 0.6, 0), (0, 0, DOOR - FLOOR), 1, 3)
    grid(b, "flags", (-HALF, FOOT - 0.02, FLOOR), (2 * HALF, 0, 0), (0, 0.65, 0), 2, 1, DARK)
    grid(b, "cutstone", (-HALF, ROOM, DOOR), (2 * HALF, 0, 0), (0, -0.6, 0), 2, 1, DUSK)
    crystal(b, "aether", (-HALF, FOOT + 0.05, -3.9), (0.6, 0, 1), 0.06, 0.3)
    crystal(b, "aether", (-HALF, FOOT - 0.06, -3.95), (0.9, -0.4, 0.6), 0.04, 0.2)
    b.light("aether", -HALF + 0.4, FOOT, -3.9, 4)
    return b


def shell(b, half, end, spring, crown, sides=()):
    """Floor, four walls and a barrel vault. sides: holes in the side walls, along Y from the door."""
    long = end - ROOM
    n = round(long)
    grid(b, "flags", (-half, ROOM, FLOOR), (2 * half, 0, 0), (0, long, 0), round(half * 2), n, PALE)
    with b.at(half, ROOM, 0, 180):
        b.wall("cutstone", 2 * half, FLOOR, crown, [(half - HALF, half + HALF, FLOOR, DOOR)], reveal=0.02)
    with b.at(-half, end, 0):
        b.wall("cutstone", 2 * half, FLOOR, crown)
    with b.at(-half, ROOM, 0, 90):
        b.wall("cutstone", long, FLOOR, spring, sides, reveal=0.75)
    with b.at(half, end, 0, -90):
        b.wall("cutstone", long, FLOOR, spring, [(long - o[1], long - o[0], o[2], o[3]) for o in sides], reveal=0.75)
    arc = [(-math.cos(math.pi * i / 10) * half, spring + math.sin(math.pi * i / 10) * (crown - spring)) for i in range(11)]
    for (x0, z0), (x1, z1) in zip(arc, arc[1:]):
        for j in range(n):
            y0, y1 = ROOM + long * j / n, ROOM + long * (j + 1) / n
            b.face("cutstone", [(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)], DUSK, along=(0, 1, 0))
    return arc


def rib(b, arc, y, w=0.34, d=0.2):
    for (x0, z0), (x1, z1) in zip(arc, arc[1:]):
        b.beam("cutstone", (x0 * 0.985, y, z0 - 0.05), (x1 * 0.985, y, z1 - 0.05), w, d, PALE)


def dais(b, half, y0, y1, steps):
    for i in range(steps):
        block(b, (-half + i * 0.35, y0 + i * 0.35, FLOOR - 0.05), (half - i * 0.35, y1, FLOOR + 0.17 * (i + 1)), PALE, "flags")


def debris(b, spots):
    for x, y, n in spots:
        for _ in range(n):
            chunk(b, "cutstone", (x + b.rnd.gauss(0, 0.35), y + b.rnd.gauss(0, 0.35), FLOOR + 0.04), b.rnd.uniform(0.07, 0.24), PALE, 0.7)


def crypt_vault():
    """A square chapel on four pillars, a dais at the end."""
    b = Build("crypt_vault", 302)
    half, end = 4.2, ROOM + 8.0
    arc = shell(b, half, end, -3.3, -2.0)
    for y in (ROOM + 2.3, ROOM + 5.3):
        rib(b, arc, y)
        for s in (-1, 1):
            x = s * 1.95
            block(b, (x - 0.42, y - 0.42, FLOOR), (x + 0.42, y + 0.42, FLOOR + 0.3), DARK)
            b.cyl("cutstone", x, y, FLOOR + 0.28, -2.75, 0.3, 0.27, 8, PALE)
            block(b, (x - 0.4, y - 0.4, -2.78), (x + 0.4, y + 0.4, -2.2), PALE)
            block(b, (s * half - 0.2, y - 0.3, FLOOR), (s * half + 0.2, y + 0.3, -3.25), PALE)
    dais(b, 1.9, end - 2.3, end, 2)
    mark(b, 0, end, -3.6, 0.75)
    b.light("aether", 0, end - 0.8, -3.9, 5)
    for x, y in ((-3.9, ROOM + 0.35), (3.85, ROOM + 7.6)):
        for i in range(4):
            crystal(b, "aether", (x + b.rnd.uniform(-0.15, 0.15), y + b.rnd.uniform(-0.15, 0.15), FLOOR), (b.rnd.uniform(-0.4, 0.4), b.rnd.uniform(-0.4, 0.4), 1), 0.07, b.rnd.uniform(0.3, 0.65))
    b.light("aether", -3.3, ROOM + 0.8, -4.7, 4)
    debris(b, ((3.3, ROOM + 0.8, 9), (-3.2, ROOM + 7.2, 8), (0.9, ROOM + 4.0, 4)))
    return b


def crypt_gallery():
    """A long passage of burial shelves, three high."""
    b = Build("crypt_gallery", 303)
    half, end = 2.0, ROOM + 11.0
    beds = [(y, y + 1.9, z, z + 0.6) for y in (0.8, 3.5, 6.2) for z in (FLOOR + 0.3, FLOOR + 1.2)]
    arc = shell(b, half, end, -3.2, -2.2, beds)
    for s in (-1, 1):
        for y0, y1, z0, z1 in beds:
            x0, x1 = sorted((s * (half + 0.73), s * (half + 0.76)))
            block(b, (x0, ROOM + y0, z0), (x1, ROOM + y1, z1), DUSK)
            if b.rnd.random() < 0.7:                              # someone still lies there, wrapped
                x, z = s * (half + 0.4), z0 + 0.14
                c = b.tone((0.62, 0.56, 0.47), 0.1)
                b.tube("sack", [(x, ROOM + y0 + t, z + h) for t, h in ((0.12, 0.02), (0.22, 0.04), (0.38, 0.0), (0.6, 0.05), (1.0, 0.03), (1.6, -0.02), (1.78, 0.04))],
                       [0.05, 0.12, 0.09, 0.2, 0.18, 0.11, 0.06], 8, c)
    for y in (0.4, 3.1, 5.8, 8.5):
        rib(b, arc, ROOM + y, 0.4)
        for s in (-1, 1):
            block(b, (s * half - 0.14, ROOM + y - 0.2, FLOOR), (s * half + 0.14, ROOM + y + 0.2, -3.15), PALE)
    dais(b, 1.6, end - 2.0, end, 2)
    mark(b, 0, end, -3.55, 0.7)
    b.light("aether", 0, end - 0.8, -3.9, 5)
    for i in range(5):
        crystal(b, "aether", (-1.75 + b.rnd.uniform(-0.12, 0.12), ROOM + 5.8 + b.rnd.uniform(-0.5, -0.25), FLOOR), (b.rnd.uniform(0, 0.6), b.rnd.uniform(-0.4, 0.4), 1), 0.06, b.rnd.uniform(0.25, 0.55))
    b.light("aether", -1.2, ROOM + 5.3, -4.7, 4)
    debris(b, ((1.5, ROOM + 3.0, 6), (-1.4, ROOM + 8.4, 7), (1.4, ROOM + 9.0, 5)))
    return b


def _tomb(b):
    block(b, (-0.62, -1.2, -0.1), (0.62, 1.2, 0.16), DARK)
    block(b, (-0.5, -1.06, 0.16), (0.5, 1.06, 0.72), PALE)
    for y in (-0.98, 0.0, 0.98):
        for s in (-1, 1):
            block(b, (s * 0.5 - 0.05, y - 0.09, 0.16), (s * 0.5 + 0.05, y + 0.09, 0.72), DARK)


def _lid(b):
    pts = [(-0.58, 0.0), (0.58, 0.0), (0.58, 0.12), (0.34, 0.26), (-0.34, 0.26), (-0.58, 0.12)]
    t = b.tone(PALE, 0.08)
    for (x0, z0), (x1, z1) in zip(pts, pts[1:] + pts[:1]):
        b.face("cutstone", [(x0, 1.14, z0), (x0, -1.14, z0), (x1, -1.14, z1), (x1, 1.14, z1)][::-1], t)
    b.face("cutstone", [(x, -1.14, z) for x, z in pts], t)
    b.face("cutstone", [(x, 1.14, z) for x, z in reversed(pts)], t)
    for c, d in (((0, 0.62, 0.27), (0.17, 0.35, 0.27)), ((0.17, 0.35, 0.27), (0, 0.08, 0.27)), ((0, 0.08, 0.27), (-0.17, 0.35, 0.27)), ((-0.17, 0.35, 0.27), (0, 0.62, 0.27))):
        b.beam("cutstone", c, d, 0.05, 0.05, DUSK)


def crypt_tomb():
    """Stands on the floor of a room; its own origin."""
    b = Build("crypt_tomb", 304)
    _tomb(b)
    with b.at(0, 0, 0.72):
        _lid(b)
    return b


def crypt_tomb_open():
    b = Build("crypt_tomb_open", 305)
    _tomb(b)
    b.face("cutstone", [(-0.4, -0.96, 0.725), (0.4, -0.96, 0.725), (0.4, 0.96, 0.725), (-0.4, 0.96, 0.725)], (0.05, 0.05, 0.06))
    with b.at(0.62, 0.15, 0.55, 9):
        b.stack[-1] = b.stack[-1] @ Matrix.Rotation(math.radians(38), 4, "Y")
        _lid(b)
    return b


TARGETS = {f.__name__: f for f in (crypt_stairs, crypt_vault, crypt_gallery, crypt_tomb, crypt_tomb_open)}


def main():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or TARGETS:
        root = TARGETS[name]().finish(reach=1.4)
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(OUT, name + ".glb")), use_selection=True, use_active_scene=True,
                                  export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
        print("built", name, sum(len(p.vertices) - 2 for c in root.children if c.type == "MESH" for p in c.data.polygons))
        for c in list(root.children) + [root]:
            bpy.data.objects.remove(c, do_unlink=True)


if __name__ == "__main__":
    main()
