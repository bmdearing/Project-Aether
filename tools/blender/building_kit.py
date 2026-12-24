"""Kit of parts for buildings: walls with openings, windows, doors, roofs, beams, pipes, stacks, rails, lamps.

Metres, Z up, the front faces -Y. Parts go into a Build, one mesh per material; UVs are planar in metres, so any
part can meet any other and the textures (building_textures.py) line up. finish() bakes ambient occlusion
into the vertex colours. In Godot tools/building_post_import.gd swaps the bld_* materials for the shared ones in
assets/materials/building/. Used by build_buildings.py.
"""
import bmesh
import bpy
import math
import random
from contextlib import contextmanager
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

TILE = 2.0          # metres one texture tile covers
TILES = {"rock": 5.0, "cutstone": 4.0, "quarried": 4.0}      # the ones that cover more
FIT = ("glass", "logend")   # one picture per face, whatever its size
FOOT = -3.0         # foundations go this deep, for sloping ground
UP = Vector((0, 0, 1))

IRON = (0.40, 0.41, 0.43)
STEEL = (0.50, 0.52, 0.54)
BRASS = (0.92, 0.62, 0.26)
COPPER = (0.80, 0.42, 0.25)
RED = (0.55, 0.16, 0.11)
WHITE = (1.0, 1.0, 1.0)


def grey(k):
    return (k, k, k)


class Build:
    def __init__(self, name, seed=1):
        self.name = name
        self.rnd = random.Random(seed)
        self.parts = {}
        self.stack = [Matrix()]
        self.lights = []

    @contextmanager
    def at(self, x=0.0, y=0.0, z=0.0, turn=0.0, tilt=0.0):
        """Local frame: turn about Z, then tilt about local X (degrees)."""
        m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Rotation(math.radians(tilt), 4, "X")
        self.stack.append(self.stack[-1] @ m)
        yield
        self.stack.pop()

    # ---- faces

    def face(self, mat, pts, tint=WHITE, along=None, smooth=False, uv=None, off=(0.0, 0.0)):
        """Polygon, counter-clockwise from outside. along: direction the texture's up axis follows."""
        pts = [Vector(p) for p in pts]
        n = Vector()
        for i, p in enumerate(pts):
            q = pts[(i + 1) % len(pts)]
            n += Vector(((p.y - q.y) * (p.z + q.z), (p.z - q.z) * (p.x + q.x), (p.x - q.x) * (p.y + q.y)))
        if n.length < 1e-9:
            return
        n.normalize()
        if uv is None:
            v = Vector(along) if along is not None else (Vector((0, 1, 0)) if abs(n.z) > 0.98 else UP)
            v = v - n * v.dot(n)
            v = v.normalized() if v.length > 1e-4 else n.orthogonal().normalized()
            u = v.cross(n)
            s = TILES.get(mat, TILE)
            uv = [(p.dot(u) / s + off[0], p.dot(v) / s + off[1]) for p in pts]
            if mat in FIT:
                a0, b0, a1, b1 = min(t[0] for t in uv), min(t[1] for t in uv), max(t[0] for t in uv), max(t[1] for t in uv)
                uv = [(0.05 + 0.9 * (x - a0) / max(a1 - a0, 1e-4), 0.05 + 0.9 * (y - b0) / max(b1 - b0, 1e-4)) for x, y in uv]
        cols = tint if isinstance(tint, list) else [tint] * len(pts)
        m = self.stack[-1]
        self.parts.setdefault(mat, []).append(([m @ p for p in pts], uv, cols, smooth))

    def tone(self, tint, spread=0.1):
        k = 1 + self.rnd.uniform(-spread, spread)
        return tuple(c * k for c in tint)

    def box(self, mat, lo, hi, tint=WHITE, along=None, skip="", spread=0.1):
        """Axis box; skip any of its sides: x X y Y z Z (small = low side)."""
        t = self.tone(tint, spread)
        off = (self.rnd.random(), self.rnd.random()) if mat in ("timber", "metal") else (0, 0)
        (x0, y0, z0), (x1, y1, z1) = lo, hi
        if along is None and mat == "timber":
            d = (x1 - x0, y1 - y0, z1 - z0)
            along = [(1, 0, 0), (0, 1, 0), (0, 0, 1)][d.index(max(d))]
        sides = {
            "x": [(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], "X": [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
            "y": [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], "Y": [(x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)],
            "z": [(x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0)], "Z": [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
        for k, p in sides.items():
            if k not in skip:
                self.face(mat, p, t, along, off=off)

    def beam(self, mat, a, b, w, h=None, tint=WHITE, spread=0.1):
        """Square bar from a to b."""
        a, b = Vector(a), Vector(b)
        h = h or w
        d = (b - a).normalized()
        s = d.cross(UP)
        s = s.normalized() if s.length > 0.05 else Vector((1, 0, 0))
        t = s.cross(d).normalized()
        s, t = s * w / 2, t * h / 2
        c = self.tone(tint, spread)
        off = (self.rnd.random(), self.rnd.random())
        r = [-s - t, s - t, s + t, -s + t]
        for i in range(4):
            j = (i + 1) % 4
            self.face(mat, [a + r[j], a + r[i], b + r[i], b + r[j]], c, d, off=off)
        self.face(mat, [a + q for q in r], c)
        self.face(mat, [b + q for q in r[::-1]], c)

    def girder(self, a, b, size, tint=IRON):
        """I-beam: web and two flanges."""
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        s = d.cross(UP)
        s = s.normalized() if s.length > 0.05 else Vector((1, 0, 0))
        t = s.cross(d).normalized() * size * 0.42
        self.beam("metal", a - t, b - t, size, size * 0.16, tint)
        self.beam("metal", a + t, b + t, size, size * 0.16, tint)
        self.beam("metal", a, b, size * 0.16, size * 0.7, tint)

    def tube(self, mat, pts, r, sides=8, tint=WHITE, cap=True, cap_mat=None):
        """Round pipe through points; r is one radius or one per point."""
        pts = [Vector(p) for p in pts]
        rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        rings, length, n = [], 0.0, None
        for i, p in enumerate(pts):
            d0 = (p - pts[i - 1]).normalized() if i else (pts[1] - p).normalized()
            d1 = (pts[i + 1] - p).normalized() if i < len(pts) - 1 else d0
            t = (d0 + d1).normalized()
            n = t.orthogonal() if n is None else n - t * n.dot(t)
            n.normalize()
            b = t.cross(n)
            k = 1 / max(0.5, t.dot(d0))
            if i:
                length += (p - pts[i - 1]).length
            rings.append(([p + (n * math.cos(a) + b * math.sin(a)) * rs[i] * k for a in (math.tau * j / sides for j in range(sides))], length))
        for (r0, l0), (r1, l1) in zip(rings, rings[1:]):
            wide = max(1, round(math.tau * max(rs) / TILE)) / sides
            for j in range(sides):
                q = (j + 1) % sides
                self.face(mat, [r0[j], r0[q], r1[q], r1[j]], tint, smooth=True,
                          uv=[(j * wide, l0 / TILE), ((j + 1) * wide, l0 / TILE), ((j + 1) * wide, l1 / TILE), (j * wide, l1 / TILE)])
        if cap:
            self.face(cap_mat or mat, rings[0][0][::-1], tint)
            self.face(cap_mat or mat, rings[-1][0], tint)

    def cyl(self, mat, x, y, z0, z1, r0, r1=None, sides=10, tint=WHITE, cap=True):
        self.tube(mat, [(x, y, z0), (x, y, z1)], [r0, r0 if r1 is None else r1], sides, tint, cap)

    def ring(self, mat, centre, axis, r, thick, sides=16, tint=WHITE):
        """Wheel rim: a square-section hoop round axis."""
        c, ax = Vector(centre), Vector(axis).normalized()
        u = ax.orthogonal().normalized()
        v = ax.cross(u)
        h = ax * thick / 2
        for i in range(sides):
            d0, d1 = (u * math.cos(a) + v * math.sin(a) for a in (math.tau * i / sides, math.tau * (i + 1) / sides))
            o0, o1, i0, i1 = c + d0 * r, c + d1 * r, c + d0 * (r - thick), c + d1 * (r - thick)
            self.face(mat, [o0 - h, o1 - h, o1 + h, o0 + h], tint)
            self.face(mat, [i1 - h, i0 - h, i0 + h, i1 + h], tint)
            self.face(mat, [o0 + h, o1 + h, i1 + h, i0 + h], tint)
            self.face(mat, [o1 - h, o0 - h, i0 - h, i1 - h], tint)

    # ---- walls

    def wall(self, mat, width, z0, z1, openings=(), reveal=0.22, foot=0.55, head=0.7):
        """Wall in the local XZ plane from x 0 to width, outside facing -Y. openings: (x0, x1, z0, z1) rects,
        cut with reveals. Darker at the foot and under the eaves."""
        xs = sorted({0.0, width, *(v for o in openings for v in o[:2])})
        zs = sorted({z0, z1, z0 + min(0.9, (z1 - z0) / 3), z1 - min(0.6, (z1 - z0) / 3), *(v for o in openings for v in o[2:])})

        def k(z):
            return grey(min(1.0, foot + (z - z0) * (1 - foot) / 0.9, head + (z1 - z) * (1 - head) / 0.6))
        for a, b in zip(xs, xs[1:]):
            for c, d in zip(zs, zs[1:]):
                if any(o[0] < (a + b) / 2 < o[1] and o[2] < (c + d) / 2 < o[3] for o in openings):
                    continue
                self.face(mat, [(a, 0, c), (b, 0, c), (b, 0, d), (a, 0, d)], [k(c), k(c), k(d), k(d)])
        r = reveal
        for a, b, c, d in openings:
            g = grey(0.55)
            self.face(mat, [(a, r, c), (a, r, d), (a, 0, d), (a, 0, c)], g)
            self.face(mat, [(b, r, d), (b, r, c), (b, 0, c), (b, 0, d)], g)
            self.face(mat, [(a, r, d), (b, r, d), (b, 0, d), (a, 0, d)], grey(0.4))
            self.face(mat, [(b, r, c), (a, r, c), (a, 0, c), (b, 0, c)], grey(0.75))

    def window(self, o, cols=2, rows=3, frame=IRON, sill="stone", lintel="stone", reveal=0.22, lit=1.0):
        """Fills a wall opening: glowing panes, glazing bars, sill and lintel."""
        a, b, c, d = o
        y = reveal - 0.06
        self.face("glass", [(a, y, c), (b, y, c), (b, y, d), (a, y, d)], grey(lit * self.rnd.uniform(0.75, 1.0)),
                  uv=[(0.02, 0.02), (0.98, 0.02), (0.98, 0.98), (0.02, 0.98)])
        f = 0.08
        for lo, hi in (((a, y - 0.09, c), (a + f, y, d)), ((b - f, y - 0.09, c), (b, y, d)), ((a + f, y - 0.09, d - f), (b - f, y, d)), ((a + f, y - 0.09, c), (b - f, y, c + f))):
            self.box("metal", lo, hi, frame, skip="Y")
        for i in range(1, cols):
            x = a + (b - a) * i / cols
            self.box("metal", (x - 0.025, y - 0.05, c + f), (x + 0.025, y, d - f), frame, skip="YzZ")
        for i in range(1, rows):
            z = c + (d - c) * i / rows
            self.box("metal", (a + f, y - 0.045, z - 0.025), (b - f, y, z + 0.025), frame, skip="YxX")
        if sill:
            self.box(sill, (a - 0.12, -0.14, c - 0.14), (b + 0.12, 0.05, c), grey(1.05), skip="Y")
        if lintel == "girder":
            self.box("metal", (a - 0.25, -0.05, d), (b + 0.25, 0.02, d + 0.24), IRON, skip="Y")
            self.box("metal", (a - 0.25, -0.12, d), (b + 0.25, -0.05, d + 0.04), IRON, skip="Y")
            self.box("metal", (a - 0.25, -0.12, d + 0.2), (b + 0.25, -0.05, d + 0.24), IRON, skip="Y")
        elif lintel:
            self.box(lintel, (a - 0.18, -0.06, d), (b + 0.18, 0.05, d + 0.26), grey(1.0), skip="Y")

    def door(self, o, reveal=0.22, tint=(0.85, 0.75, 0.7), leaves=1, transom=0.0):
        """Plank door with iron straps and a brass knob; transom: height of a lit strip above it."""
        a, b, c, d = o
        y = reveal - 0.06
        top = d - transom
        if transom:
            self.face("glass", [(a, y, top), (b, y, top), (b, y, d), (a, y, d)], uv=[(0, 0.3), (1, 0.3), (1, 0.7), (0, 0.7)])
            self.box("timber", (a, y - 0.1, top - 0.06), (b, y, top + 0.06), grey(0.9), skip="Y")
        w = (b - a) / leaves
        for i in range(leaves):
            x0, x1 = a + w * i, a + w * (i + 1)
            self.face("plank", [(x0, y, c), (x1, y, c), (x1, y, top), (x0, y, top)], tint)
            for z in (c + 0.3, c + (top - c) * 0.5, top - 0.35):
                self.box("metal", (x0 + 0.05, y - 0.03, z), (x1 - 0.05, y, z + 0.11), IRON, skip="Y")
            kx = x1 - 0.16 if i == 0 else x0 + 0.16
            self.box("metal", (kx - 0.04, y - 0.1, c + 0.98), (kx + 0.04, y, c + 1.16), BRASS, skip="Y")
        for lo, hi in (((a - 0.14, -0.06, c), (a + 0.04, y, d)), ((b - 0.04, -0.06, c), (b + 0.14, y, d)), ((a - 0.14, -0.08, d - 0.04), (b + 0.14, y, d + 0.16))):
            self.box("timber", lo, hi, grey(0.95), skip="Y")

    # ---- roofs

    def roof(self, mat, x0, x1, y0, y1, eave, ridge, over=0.45, thick=0.16, ends="timber"):
        """Gable roof with its ridge along X: two slopes, bargeboards, ridge cap, dark undersides."""
        my = (y0 + y1) / 2
        rise = (ridge - eave) / ((y1 - y0) / 2)
        a, b = x0 - over, x1 + over
        for s in (-1, 1):
            ye = (y0 if s < 0 else y1) + s * over
            ze = eave - rise * over
            top = [(a, ye, ze + thick), (b, ye, ze + thick), (b, my, ridge + thick), (a, my, ridge + thick)]
            low = [(a, ye, ze), (b, ye, ze), (b, my, ridge), (a, my, ridge)]
            up = Vector((0, my - ye, ridge - ze))
            self.face(mat, top if s < 0 else top[::-1], [grey(0.82)] * 2 + [WHITE] * 2 if s < 0 else [WHITE] * 2 + [grey(0.82)] * 2, up)
            self.face("plank", low[::-1] if s < 0 else low, grey(0.5), up)
            eav = [low[0], low[1], top[1], top[0]]
            self.face("metal", eav if s < 0 else eav[::-1], IRON)
            for x in (a, b):
                self.beam(ends, (x, ye, ze + 0.02), (x, my, ridge + 0.02), 0.1, 0.34, grey(0.9) if ends == "timber" else IRON)
        self.box("metal", (a - 0.03, my - 0.16, ridge + thick - 0.06), (b + 0.03, my + 0.16, ridge + thick + 0.07), IRON)

    def gable(self, mat, y0, y1, eave, ridge, x, side, hole=None):
        """Triangle under a roof end at x, facing side (+1/-1 X)."""
        my = (y0 + y1) / 2
        p = [(x, y0, eave), (x, y1, eave), (x, my, ridge)]
        self.face(mat, p if side > 0 else p[::-1], [grey(0.95), grey(0.95), grey(0.6)] if side > 0 else [grey(0.6), grey(0.95), grey(0.95)])

    def slope(self, mat, lo_edge, hi_edge, thick=0.08, under="plank", tint=WHITE):
        """One flat sheet: lo_edge and hi_edge are (left, right) point pairs seen from outside."""
        a, b = (Vector(p) for p in lo_edge)
        d, c = (Vector(p) for p in hi_edge)
        n = (b - a).cross(d - a).normalized() * thick
        self.face(mat, [a + n, b + n, c + n, d + n], tint, d - a)
        self.face(under, [d, c, b, a], grey(0.5), d - a)
        for p, q in ((a, b), (b, c), (c, d), (d, a)):
            self.face("metal", [p, q, q + n, p + n], IRON)

    # ---- fittings

    def light(self, kind, x, y, z, reach):
        """A light in the game: building_post_import.gd turns light_<kind>_<reach> empties into lamps."""
        self.lights.append((kind, self.stack[-1] @ Vector((x, y, z)), reach))

    def lamp(self, x, y, z, kind="glass", drop=0.35, size=0.17):
        """Hanging lantern; (x, y, z) is where it hangs from. kind: glass (amber) or aether (violet)."""
        s = size
        self.box("metal", (x - 0.02, y - 0.02, z - drop), (x + 0.02, y + 0.02, z), IRON, skip="zZ")
        z -= drop
        self.box("metal", (x - s * 0.55, y - s * 0.55, z), (x + s * 0.55, y + s * 0.55, z + 0.09), BRASS)
        self.box("metal", (x - s * 1.15, y - s * 1.15, z - 0.05), (x + s * 1.15, y + s * 1.15, z), BRASS)
        h = s * 2.1
        self.box(kind, (x - s * 0.8, y - s * 0.8, z - 0.05 - h), (x + s * 0.8, y + s * 0.8, z - 0.05), skip="zZ")
        for sx in (-1, 1):
            for sy in (-1, 1):
                cx, cy = x + sx * s * 0.85, y + sy * s * 0.85
                self.box("metal", (cx - 0.02, cy - 0.02, z - 0.05 - h), (cx + 0.02, cy + 0.02, z - 0.05), BRASS, skip="zZ")
        self.box("metal", (x - s, y - s, z - 0.1 - h), (x + s, y + s, z - 0.05 - h), BRASS)
        self.light("aether" if kind == "aether" else "amber", x, y, z - 0.3 - h, 8)

    def bracket_lamp(self, x, y, z, reach=0.55, kind="glass"):
        """Lamp on an iron arm out of a wall at y, facing -Y."""
        self.beam("metal", (x, y, z), (x, y - reach - 0.08, z), 0.05, 0.05, IRON)
        self.beam("metal", (x, y, z - 0.4), (x, y - reach * 0.7, z), 0.035, 0.035, IRON)
        self.lamp(x, y - reach, z, kind, 0.1)

    def gauge(self, x, y, z, r=0.17):
        """Round brass dial on a wall at y, facing -Y."""
        self.tube("metal", [(x, y, z), (x, y - 0.09, z)], r, 12, BRASS)
        self.tube("metal", [(x, y - 0.085, z), (x, y - 0.1, z)], r * 0.8, 12, (1.0, 0.95, 0.82))
        self.beam("metal", (x - r * 0.15, y - 0.105, z - r * 0.15), (x + r * 0.45, y - 0.105, z + r * 0.45), r * 0.12, 0.012, RED)

    def flanges(self, a, b, r, count, tint=BRASS):
        """Pipe joints: collars spaced along a straight run."""
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized() * 0.04
        for i in range(count):
            p = a.lerp(b, (i + 0.5) / count)
            self.tube("metal", [p - d, p + d], r * 1.4, 8, tint)

    def ladder(self, a, b, width=0.45, tint=IRON):
        """Two rails and rungs from a up to b, rungs along local X."""
        a, b = Vector(a), Vector(b)
        s = Vector((width / 2, 0, 0))
        self.beam("metal", a - s, b - s, 0.05, 0.05, tint)
        self.beam("metal", a + s, b + s, 0.05, 0.05, tint)
        n = int((b - a).length / 0.45)
        for i in range(1, n):
            p = a.lerp(b, i / n)
            self.box("metal", tuple(p - s - Vector((0, 0.015, 0.015))), tuple(p + s + Vector((0, 0.015, 0.015))), tint, skip="xX")

    def rail_guard(self, pts, h=1.05, tint=IRON):
        """Handrail through deck-level points."""
        for a, b in zip(pts, pts[1:]):
            a, b = Vector(a), Vector(b)
            for z in (h, h * 0.52):
                self.beam("metal", a + UP * z, b + UP * z, 0.045, 0.045, tint)
            n = max(1, round((b - a).length / 1.6))
            for i in range(n + 1):
                p = a.lerp(b, i / n)
                self.box("metal", (p.x - 0.03, p.y - 0.03, p.z), (p.x + 0.03, p.y + 0.03, p.z + h), tint, skip="zZ")

    # ---- output

    def finish(self, ao=0.5, reach=2.2):
        """Join each material's faces, bake occlusion into the vertex colours, return the root object."""
        verts, polys = [], []
        for faces in self.parts.values():
            for pts, *_ in faces:
                polys.append(tuple(range(len(verts), len(verts) + len(pts))))
                verts += pts
        tree = BVHTree.FromPolygons(verts, polys)
        rnd = random.Random(3)
        dirs = [Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized() for _ in range(40)]
        root = bpy.data.objects.new(self.name, None)
        bpy.context.scene.collection.objects.link(root)
        for mat, faces in self.parts.items():
            bm = bmesh.new()
            uvl = bm.loops.layers.uv.new("uv")
            cl = bm.loops.layers.color.new("paint")
            for pts, uv, cols, smooth in faces:
                f = bm.faces.new([bm.verts.new(p) for p in pts])
                f.smooth = smooth
                f.normal_update()
                mid = sum(pts, Vector()) / len(pts)
                for loop, p, t, c in zip(f.loops, pts, uv, cols):
                    k = 1.0
                    if mat not in ("glass", "aether", "memory"):
                        inward = mid - p
                        o = p + inward * min(0.3, 0.12 / max(inward.length, 0.01)) + f.normal * 0.02
                        hit = 0.0
                        for d in dirs:
                            d = d if d.dot(f.normal) > 0 else -d
                            _, _, _, dist = tree.ray_cast(o, d, reach)
                            if dist is not None:
                                hit += d.dot(f.normal) * (1 - dist / reach)
                        k = 1 - ao * min(1.0, 2 * hit / len(dirs))
                    loop[uvl].uv = t
                    loop[cl] = tuple(min(1.0, x * k) for x in c) + (1.0,)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
            me = bpy.data.meshes.new(self.name + "_" + mat)
            bm.to_mesh(me)
            bm.free()
            me.materials.append(material(mat))
            ob = bpy.data.objects.new(self.name + "_" + mat, me)
            bpy.context.scene.collection.objects.link(ob)
            ob.parent = root
        for i, (kind, p, r) in enumerate(self.lights):
            ob = bpy.data.objects.new("light_%s_%d_%d" % (kind, r, i), None)
            ob.location = p
            bpy.context.scene.collection.objects.link(ob)
            ob.parent = root
        return root


_mats = {}


def material(name):
    """Named slot for the glb (bld_<name>). The exporter only writes vertex colours a material reads."""
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new("bld_" + name)
    m.use_nodes = True
    at = m.node_tree.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "paint"
    m.node_tree.links.new(at.outputs["Color"], next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    _mats[name] = m
    return m
