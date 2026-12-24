"""Armour the player wears, one .glb per set, fitted to the creator's body (avatar_figure.py).

    blender -b --factory-startup --python tools/blender/build_worn_armour.py -- plate leather robe brigandine runic shroud guardian scout [--review <folder> [--shots front,head]]

Meshes are named <Slot>_<Piece>: Helmet, Chest, Gloves, Boots. CharacterModel shows the slots
that are worn. Without --review it writes assets/models/equipment/worn/<set>.glb.
Plates are lofted tubes around the body's own cross-sections (`tube`), each rigid to one bone.
Cloth is wool_green, which AvatarDye recolours with the character's own cloth colour.
"""
import math
import os
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
kit = {}
exec((ROOT / "tools/blender/facet_kit.py").read_text(encoding="utf8"), kit)
shared = {}
exec((ROOT / "tools/blender/avatar_figure.py").read_text(encoding="utf8"), shared)
Surface = kit["Surface"]
# The whole texture is gear cells: the body has its own atlas.
kit["CHARTS"].update({c: (0.0, 0.0, 0.001, 0.001) for c in ("head", "torso", "arm", "leg")})
kit["CHARTS"].update(gear=(0.0, 0.0625, 1.0, 0.9375), dark=(0.5, 0.0, 0.5, 0.0625))
# Worn steel, not chrome: below white, and lit as if tilted up, or upright plates paint as the
# dark horizon band.
kit["PLATE"]["steel"] = (0.8, 0.0, 0.14)
_light = kit["_light"]


def _lifted_light(F, m, **kw):
    n, lam, spec = _light(F, m, **kw)
    n = n + np.array((0.0, 0.0, 0.32), np.float32)
    return n / np.linalg.norm(n, axis=1, keepdims=True), lam, spec


kit["_light"] = _lifted_light
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


RUNES = [[[(-1, -1), (-1, 1), (1, 0.3), (-1, -0.2)]], [[(0, -1), (0, 1)], [(-1, 0.2), (0, 1), (1, 0.2)]],
         [[(-1, -1), (-1, 1), (1, -1), (1, 1)]], [[(-1, 1), (1, 0), (-1, -1)], [(-0.2, 0.6), (-0.2, -0.6)]],
         [[(0, 1), (1, 0), (0, -1), (-1, 0), (0, 1)], [(0, 0.35), (0, -0.35)]], [[(-1, -1), (1, 1)], [(-1, 1), (1, -1)], [(0, 1), (0, -1)]]]


class ArmourSet:
    def __init__(self, name, size=512, grid=(8, 8), sleeves="blackened"):
        self.name = name
        self.fig = shared["figure"](kit, name)
        self.fig.dress([("boot_leather", lambda f: f.tag.startswith("foot")),
                        ("leather_tan", lambda f: f.tag.startswith("hand")),
                        ("leather", lambda f: f.tag.startswith("leg")),
                        (sleeves, lambda f: f.tag == "torso" or f.tag.startswith("arm"))])
        self.ch = self.fig.realise()
        self.atlas = kit["Atlas"](self.fig, size, look=dict(painter="wc3"))
        self.atlas.gear_grid = grid
        self.atlas._paint_head_bake = self.atlas._paint_face = lambda img: None
        self.deco = []     # (cell key, points in (s, t), palette or rgb, width px)
        self.steps = []    # (cell key, t): the upper lame's shadow on the one below it
        self.wraps = []    # cells whose left and right borders are a seam, not an edge
        self.tops = {}     # cell key -> t above which the cell repeats the row below (dome tips)
        self.lip = (0.93, 0.92, 0.9)     # the lit edge of an engraved line
        self.woven = set() # like wraps, for a pattern (mail) that must not smear at the seam
        self.plain = set() # cells whose tip (above `tops`) is one flat tone instead of a repeated row
        self.dots = []     # (cell key, (s, t), radius px, rgb)
        trim = self.atlas._paint_trim
        self.atlas._paint_trim = lambda img: (self._decorate(img), trim(img))

    # --- painted detail -----------------------------------------------------------
    def _decorate(self, img):
        S = self.atlas.size
        for key, (x, y, w, h) in self.atlas.cells.items():
            x0, x1, y0, y1 = int(x * S), int((x + w) * S) + 1, int(y * S), int((y + h) * S) + 1
            if key in self.woven:
                img[y0:y1, x0:x0 + 6] = img[y0:y1, x0 + 6:x0 + 12][:, ::-1]
                img[y0:y1, x1 - 6:x1] = img[y0:y1, x1 - 12:x1 - 6][:, ::-1]
            elif key in self.wraps:
                img[y0:y1, x0:x0 + 5] = img[y0:y1, x0 + 5:x0 + 6]
                img[y0:y1, x1 - 5:x1] = img[y0:y1, x1 - 6:x1 - 5]
            if key in self.tops:
                top = int(y0 + (y1 - y0) * self.tops[key])
                row = img[top - 1:top, x0:x1]
                img[top:y1, x0:x1] = row.mean(axis=1, keepdims=True) if key in self.plain else row
        for key, t in self.steps:
            x, y, w, h = self.atlas.cells[key]
            x0, x1, edge = int(x * S), int((x + w) * S), int((y + h * t) * S)
            for k in range(8):
                img[edge - k, x0:x1] *= 0.45 + 0.07 * k
        for key, pts, colour, width in self.deco:
            x, y, w, h = self.atlas.cells[key]
            col = kit["_srgb"](colour) if isinstance(colour, str) else colour
            uv = [(x + s * w, y + t * h) for s, t in pts]
            for a, b in zip(uv, uv[1:]):
                kit["_line"](img, a, b, tuple(col), width, S, S)
        for key, (s, t), r, col in self.dots:
            x, y, w, h = self.atlas.cells[key]
            self.atlas._blob(img, (x + s * w) * S, (y + t * h) * S, r, r, col, 1.0)

    def line(self, piece, pts, colour=(0.05, 0.045, 0.06), width=1.6):
        self.deco.append((piece, pts, colour, width))

    def groove(self, piece, pts, width=1.6):
        """An engraved line: dark, with a lit lip under it."""
        self.line(piece, [(s, t - 0.018) for s, t in pts], self.lip, width * 0.7)
        self.line(piece, pts, width=width)

    def rune(self, piece, which, s, t, w, h, colour):
        """One glowing rune, w x h in cell units, centred on (s, t): a dim halo under bright strokes."""
        for halo in (True, False):
            for stroke in RUNES[which % len(RUNES)]:
                pts = [(s + x * w / 2, t + y * h / 2) for x, y in stroke]
                self.line(piece, pts, tuple(c * 0.4 for c in colour) if halo else colour, 4.2 if halo else 1.8)

    def seam(self, piece, pts, width=1.5):
        """A sewn seam in leather: a dark line with a lit fold beside it."""
        self.line(piece, [(s + 0.012, t - 0.01) for s, t in pts], (0.5, 0.33, 0.2), width * 0.8)
        self.line(piece, pts, (0.05, 0.03, 0.025), width)

    def rivets(self, piece, pts, r=1.7, colour=(0.95, 0.8, 0.42)):
        for s, t in pts:
            self.dots.append((piece, (s, t), r + 0.9, (0.06, 0.05, 0.06)))
            self.dots.append((piece, (s, t), r, colour))

    # --- geometry -----------------------------------------------------------------
    def limb(self, side, axis, names):
        """Cross-sections of a limb: a function pos -> (centre, half extents) from the body's loops.
        axis "x" (arms): e0 = up, e1 = back. axis "z" (legs): e0 = front, e1 = outward."""
        sfx = "_l" if side > 0 else "_r"
        rows = []
        for n in names:
            p = [self.fig.m.co[i] for i in self.fig.m.loops[n + sfx]]
            lo = [min(v[i] for v in p) for i in range(3)]
            hi = [max(v[i] for v in p) for i in range(3)]
            c = [(a + b) / 2 for a, b in zip(lo, hi)]
            h = [(b - a) / 2 for a, b in zip(lo, hi)]
            rows.append((abs(c[0]), c, h) if axis == "x" else (c[2], c, h))
        rows.sort(key=lambda r: r[0])

        def at(pos):
            for a, b in zip(rows, rows[1:]):
                if pos <= b[0] or b is rows[-1]:
                    k = (pos - a[0]) / (b[0] - a[0])
                    if a is not rows[0]:
                        k = max(k, 0.0)
                    k = min(max(k, -0.6), 1.4)
                    c = Vector([u + (v - u) * k for u, v in zip(a[1], b[1])])
                    h = [u + (v - u) * k for u, v in zip(a[2], b[2])]
                    if axis == "x":
                        c.x = side * pos
                        return c, h[2], h[2], h[1]
                    c.z = pos
                    return c, h[1], h[1], h[0]
        return at

    def tube(self, name, at, rows, weights, axes, mat="steel", trim="brass", n=12, arc=None, mirror=False,
             thick=0.0, power=2.2, span=(1, 1), cap=False, keel=0.0, trim_px=2.4, lift=None):
        """Loft a plate. rows: (pos, offset) or (pos, offset, "step") where a step row starts a new
        overlapping lame (a dark line is painted there). at(pos) -> centre, front, back, side
        half extents. axes = (e0, e1); arc = (a0, a1) degrees from e0 toward e1 for an open plate.
        mirror: paint one half and reflect it. lift(angle, pos) moves a vertex along the axis."""
        e0, e1 = axes
        e2 = X if abs(e0.x) + abs(e1.x) < 1e-6 else Z
        if arc is None:
            self.wraps.append(self.key(name))
        if cap:
            self.tops[self.key(name)] = 0.94
        s = Surface(wrap=arc is None and not mirror)
        a0, a1 = arc or (-180.0, 180.0)
        cols = n if arc is None else n + 1
        grid, dist, last = [], 0.0, None
        ts = []
        for row in rows:
            c, rf, rb, rs = at(row[0])
            here = c + e0 * (rf + row[1])
            dist += (here - last).length if last is not None else 0.0
            last = here
            ts.append(dist)
        for (pos, off, *flag), d in zip(rows, ts):
            c, rf, rb, rs = at(pos)
            t = 1.0 - d / (dist or 1.0)
            if flag:
                self.line(self.key(name), [(0.0, t), (1.0, t)], width=1.8)
                self.steps.append((self.key(name), t))
            ring = []
            for k in range(cols):
                deg = a0 + (a1 - a0) * k / n
                a = math.radians(deg)
                ca, sa = math.cos(a), math.sin(a)
                u = math.copysign(abs(ca) ** (2 / power), ca) * ((rf if ca > 0 else rb) + off)
                v = math.copysign(abs(sa) ** (2 / power), sa) * (rs + off)
                if keel and ca > 0.96:
                    u += keel
                co = c + e0 * u + e1 * v
                if lift:
                    co += e2 * lift(deg, pos)
                st = abs(deg) / 180.0 if mirror else (k / n)
                ring.append(s.v(co, weights(pos) if callable(weights) else weights, (st, t)))
            grid.append((c, ring))
        for (ca_, a), (cb_, b) in zip(grid, grid[1:]):
            for k in range(cols if arc is None else cols - 1):
                k2 = (k + 1) % cols
                q = (a[k], a[k2], b[k2], b[k])
                mid = sum((s.co[i] for i in q), Vector()) / 4
                out = mid - (ca_ + cb_) / 2
                out -= e2 * out.dot(e2)
                s.f(q, out)
        if cap:
            c, ring = grid[0]
            top = s.v(sum((s.co[i] for i in ring), Vector()) / len(ring) + e2 * cap,
                      weights(rows[0][0]) if callable(weights) else weights, (0.5, 1.0))
            s.poles.add(top)
            for k in range(cols):
                s.f((top, ring[k], ring[(k + 1) % cols]), e2)
        return self.piece(name, s, mat, trim, thick, span, trim_px)

    def skin(self, *tags):
        """What rays hit in `wrapped`: the body's faces with these tags."""
        faces = [f for f, t in zip(self.fig.m.faces, self.fig.m.ftag) if t in tags]
        return BVHTree.FromPolygons(self.fig.m.co, faces), faces

    def wrapped(self, name, skin, rows, offsets, mat, trim=None, closed=False, mirror=False, span=(1, 1),
                trim_px=2.0, weights=None):
        """A piece laid on the body: rows of (point outside, point inside), each ray stopping at the
        skin and stepping back by its row's offset. Weights come from the face it hits."""
        tree, faces = skin
        s = Surface(wrap=closed and not mirror)
        if s.wrap:
            self.wraps.append(self.key(name))
        grid, n = [], len(rows[0])
        for r, (row, off) in enumerate(zip(rows, offsets)):
            line = []
            for k, (a, b) in enumerate(row):
                ray = (b - a).normalized()
                hit, _, face, _ = tree.ray_cast(a, ray)
                if hit is None:
                    hit, _, face, _ = tree.find_nearest(b)
                w = {}
                for v in faces[face]:
                    near = 1.0 / (0.01 + (self.fig.m.co[v] - hit).length)
                    for bone, x in self.fig.m.w[v].items():
                        w[bone] = w.get(bone, 0.0) + x * near
                u = k / (n if closed else n - 1)
                line.append(s.v(hit - ray * off, weights or w, (1 - abs(2 * u - 1) if mirror else u, 1 - r / (len(rows) - 1))))
            grid.append(line)
        for a, b in zip(grid, grid[1:]):
            for k in range(n if closed else n - 1):
                k2 = (k + 1) % n
                out = sum((rows[0][j][0] - rows[0][j][1] for j in (k, k2)), Vector())
                s.f((a[k], a[k2], b[k2], b[k]), out)
        return self.piece(name, s, mat, trim, span=span, trim_px=trim_px)

    def bodice(self, name, mat, trim, span=(3, 3), trim_px=2.6):
        """A coat body from hips to neck that follows the figure, so it bends with it. Painted as one
        half and mirrored: s runs from the front (0) to the back (1). Returns height -> t."""
        coat = kit["body_patch"](self.fig, lambda f: (f.tag == "torso" and f.c.z > 0.97) or (f.tag == "neck" and f.ring == "collar"), 0.015,
                                 lambda co, n: 0.008 if co.z < 1.2 else 0.005)
        # The shoulder tops are near flat: they unroll inward, toward the neck.
        rise = lambda co: co.z + (max(0.0, 0.2 - math.hypot(co.x, co.y - 0.04)) * 0.9 if co.z > 1.42 else 0.0)
        low, high = min(map(rise, coat.co)), max(map(rise, coat.co))
        coat.st = [(abs(math.atan2(co.x, -(co.y - 0.02))) / math.pi, rise(co)) for co in coat.co]
        coat.wrap = False
        self.piece(name, coat, mat, trim, span=span, trim_px=trim_px)
        return lambda z: (z - low) / (high - low)

    def skirt(self, name, hips, a0, a1, zs, slant=0.0, n=5, mat="leather", trim="leather_tan", span=(2, 2), trim_px=2.8, fold=0.007):
        """A hanging panel from angle a0 to a1 round the hips (0 = front, 90 = left). It follows the
        thigh under it, and the calf below the knee. slant drops one corner of the hem."""
        s, grid = Surface(), []
        for r, z in enumerate(zs):
            row = []
            for k in range(n + 1):
                deg = a0 + (a1 - a0) * k / n
                f = r / (len(zs) - 1)
                y = z - slant * f * (k / n if slant > 0 else k / n - 1)
                c, rf, rb, rs = hips(y)
                ca, sa = math.cos(math.radians(deg)), math.sin(math.radians(deg))
                out = fold * f * (1 if k % 2 else -1)
                co = c - Y * (math.copysign(abs(ca) ** 0.85, ca) * ((rf if ca > 0 else rb) + out)) + X * (math.copysign(abs(sa) ** 0.85, sa) * (rs + out))
                leg = 0.82 * min(max((1.0 - y) / 0.2, 0.0), 1.0)
                low = 0.6 * min(max((0.55 - y) / 0.25, 0.0), 1.0)
                left = min(max(0.5 + co.x / 0.09, 0.0), 1.0)
                w = {"pelvis": 1 - leg}
                for sfx, half in (("_l", left), ("_r", 1 - left)):
                    w["thigh" + sfx], w["calf" + sfx] = leg * half * (1 - low), leg * half * low
                row.append(s.v(co, w, (k / n, 1 - f)))
            grid.append((c, row))
        for (ca, a), (_, b) in zip(grid, grid[1:]):
            for k in range(n):
                q = (a[k], a[k + 1], b[k + 1], b[k])
                out = sum((s.co[i] for i in q), Vector()) / 4 - ca
                s.f(q, Vector((out.x, out.y, 0)))
        return self.piece(name, s, mat, trim, span=span, trim_px=trim_px)

    def block(self, name, centre, out, up, size, weights, mat, trim=None, taper=0.85, sides=4, span=(1, 1)):
        """A pouch, buckle or lens: a low prism standing on the body. size = (half width, half height,
        depth). The front fills the middle of the cell and the walls run round it."""
        out, up = Vector(out).normalized(), Vector(up)
        up = (up - out * up.dot(out)).normalized()
        across = up.cross(out)
        s = Surface()
        rings = []
        for depth, k, spread in ((0.0, 1.0, 0.5), (size[2], taper, 0.36)):
            ring = []
            for i in range(sides):
                a = math.tau * (i + 0.5) / sides
                c, d = math.cos(a), math.sin(a)
                if sides == 4:
                    c, d = math.copysign(1, c), math.copysign(1, d)
                ring.append(s.v(Vector(centre) + out * depth + across * c * size[0] * k + up * d * size[1] * k,
                                weights, (0.5 + c * spread, 0.5 + d * spread)))
            rings.append(ring)
        s.f(rings[1], out)
        for i in range(sides):
            j = (i + 1) % sides
            q = (rings[0][i], rings[0][j], rings[1][j], rings[1][i])
            s.f(q, sum((s.co[x] for x in q), Vector()) / 4 - Vector(centre) - out * size[2] / 2)
        return self.piece(name, s, mat, trim, span=span, trim_px=1.6)

    @staticmethod
    def key(name):
        return name[:-2] if name[-2:] in ("_l", "_r") else name

    def piece(self, name, surface, mat="steel", trim="brass", thick=0.0, span=(1, 1), trim_px=2.4, back="dark"):
        self.atlas.cell(name, span=span)
        return kit["armour"](self.ch, self.fig, name, surface, mat, trim, atlas=self.atlas, thick=thick,
                             trim_px=trim_px, back=back)

    def profile(self, table):
        """at() for the trunk and head from rows (z, half width, front y, back y)."""
        table = sorted(table)

        def at(z):
            for a, b in zip(table, table[1:]):
                if z <= b[0] or b is table[-1]:
                    k = min(max((z - a[0]) / (b[0] - a[0]), 0.0), 1.0)
                    hw, f, bk = [u + (v - u) * k for u, v in zip(a[1:], b[1:])]
                    mid = (f + bk) / 2
                    return Vector((0, mid, z)), mid - f, bk - mid, hw
        return at

    # --- output -------------------------------------------------------------------
    def finish(self):
        self.atlas.paint(self.ch)
        for ob in self.atlas.parts:   # the texture carries all the shading
            ob.name = ob.data.name = ob.name[len(self.name) + 1:]
            for name in [a.name for a in ob.data.color_attributes]:
                ob.data.color_attributes.remove(ob.data.color_attributes[name])
        tris = sum(len(p.vertices) - 2 for ob in self.atlas.parts for p in ob.data.polygons)
        print("ARMOUR", self.name, "pieces", len(self.atlas.parts), "tris", tris)

    def export(self, path):
        for ob in bpy.context.view_layer.objects:
            ob.select_set(False)
        rig = self.ch.rig
        rig.animation_data_clear()
        for bone in rig.pose.bones:
            bone.matrix_basis.identity()
        for ob in [rig] + self.atlas.parts:
            ob.hide_set(False)
            ob.select_set(True)
        bpy.context.view_layer.objects.active = rig
        os.makedirs(os.path.dirname(path), exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, use_active_scene=True,
                                  export_yup=True, export_apply=True, export_animations=False, export_def_bones=False)
        print("EXPORTED", path)

    def review(self, folder, only=()):
        os.makedirs(folder, exist_ok=True)
        im = self.atlas.image.copy()
        im.filepath_raw, im.file_format = os.path.join(folder, self.name + "_atlas.png"), "PNG"
        im.save()
        # The material multiplies by vertex light, which finish() removed: read the texture alone.
        nt = self.atlas.material.node_tree
        tex = next(n for n in nt.nodes if n.type == "TEX_IMAGE")
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        rig = [self.ch.rig]
        shots = [("front", "Idle_Loop", 0.0, None), ("run", "Jog_Fwd_Loop", 0.25, None),
                 ("swing", "Sword_Attack", 0.45, None), ("head", "Idle_Loop", 0.0, (Vector((0, 0, 1.5)), 0.36))]
        for tag, action, t, focus in shots:
            if only and tag not in only:
                continue
            kit["pose"](self.ch, action, t)
            own = os.path.join(folder, f"{self.name}_{tag}")   # its own folder, so shots can render side by side
            os.makedirs(own, exist_ok=True)
            kit["review"](rig, os.path.join(own, f"{self.name}_{tag}.png"), size=560, focus=focus)


def plate():
    """Greathelm, Warplate, Gauntlets, Sabatons: full harness under a crusader's great helm."""
    A = ArmourSet("Plate")
    trunk = (-Y, X)
    # ---- Helmet: a great helm. Flat crown, slight taper, brass cross with the sights in its arms.
    helm = A.profile([(1.838, 0.078, -0.098, 0.085), (1.822, 0.095, -0.120, 0.103), (1.745, 0.112, -0.144, 0.122),
                      (1.655, 0.115, -0.155, 0.126), (1.570, 0.112, -0.150, 0.124), (1.512, 0.104, -0.128, 0.116)])
    A.tube("Helmet_Great", helm, [(1.838, 0), (1.822, 0), (1.745, 0), (1.743, 0.004), (1.655, 0.004), (1.570, 0.002), (1.512, 0)],
           {"Head": 1.0}, trunk, n=16, mirror=True, cap=0.006, keel=0.012, span=(3, 3), power=2.5,
           lift=lambda a, z: -0.022 * max(0.0, math.cos(math.radians(a))) ** 3 if z < 1.52 else 0.0)

    def hz(z):   # height -> t on the helm's cell
        rows = [1.838, 1.822, 1.745, 1.655, 1.570, 1.512]
        return A.helm_t(z, rows)
    A.helm_t = lambda z, rows: max(0.0, min(1.0, (z - 1.512) / (1.838 - 1.512) * 0.93))
    eye, dark = hz(1.672), (0.015, 0.013, 0.02)
    A.line("Helmet_Great", [(0.0, eye), (0.47, eye)], "brass", 13)
    A.line("Helmet_Great", [(0.0, hz(1.812)), (0.0, 0.0)], "brass", 15)
    A.line("Helmet_Great", [(0.0, hz(1.812)), (0.0, 0.0)], (1.0, 0.88, 0.55), 2)
    A.line("Helmet_Great", [(0.0, eye + 0.036), (0.47, eye + 0.036)], (1.0, 0.88, 0.55), 1.2)
    A.line("Helmet_Great", [(0.075, eye), (0.36, eye)], dark, 5.5)
    for row in range(4):
        for col in range(4):
            A.dots.append(("Helmet_Great", (0.12 + 0.055 * col + 0.02 * (row % 2), hz(1.632 - 0.021 * row)), 2.1, dark))
    A.rivets("Helmet_Great", [(0.08 + 0.115 * k, hz(1.757)) for k in range(8)])
    A.groove("Helmet_Great", [(0.0, hz(1.742)), (1.0, hz(1.742))], 2.0)
    A.groove("Helmet_Great", [(0.62, hz(1.742)), (0.62, 0.0)], 1.6)
    A.rivets("Helmet_Great", [(0.66, hz(1.54 + 0.035 * k)) for k in range(5)], 1.5)

    # ---- Mail between the cuirass and the shoulders. Elsewhere the game darkens the body's cloth.
    body = kit["body_patch"]
    yoke = body(A.fig, lambda f: (f.tag == "torso" and f.ring in ("armpit", "shoulder")) or (f.tag == "neck" and f.ring == "collar"), 0.007)
    yoke.st = [((co.x + 0.2) / 0.4, (co.z - 1.35) / 0.2) for co in yoke.co]
    yoke.wrap = False
    A.piece("Chest_MailYoke", yoke, "mail", None)

    # ---- Chest: breastplate with a medial ridge, gorget, fauld and tassets, cuisses.
    chest = A.profile([(1.085, 0.140, -0.142, 0.118), (1.130, 0.137, -0.150, 0.114), (1.220, 0.153, -0.172, 0.150),
                       (1.300, 0.170, -0.184, 0.186), (1.380, 0.183, -0.176, 0.194), (1.440, 0.172, -0.150, 0.190),
                       (1.490, 0.138, -0.112, 0.172), (1.522, 0.106, -0.078, 0.140)])
    spine = lambda z: {"spine_03": 1.0} if z > 1.35 else {"spine_02": 0.55, "spine_03": 0.45} if z > 1.25 else {"spine_02": 0.7, "spine_03": 0.3} if z > 1.12 else {"spine_01": 0.6, "spine_02": 0.4}
    A.tube("Chest_Cuirass", chest, [(1.522, 0), (1.490, 0), (1.440, 0), (1.380, 0), (1.300, 0), (1.220, 0), (1.130, 0), (1.085, 0.006)],
           spine, trunk, n=16, mirror=True, keel=0.012, span=(3, 3), power=2.35)
    # Two raised sweeps from the ridge to the armpit, and the line where breast meets back.
    A.groove("Chest_Cuirass", [(0.0, 0.42), (0.16, 0.5), (0.3, 0.63), (0.42, 0.8)], 2.2)
    A.groove("Chest_Cuirass", [(0.0, 0.3), (0.18, 0.37), (0.34, 0.5), (0.45, 0.68)], 2.2)
    A.groove("Chest_Cuirass", [(0.5, 0.0), (0.5, 0.86)], 2.4)
    A.rivets("Chest_Cuirass", [(0.545, 0.12 + 0.13 * k) for k in range(5)])
    A.groove("Chest_Cuirass", [(0.62, 0.1), (0.72, 0.4), (0.74, 0.8)], 1.8)
    A.line("Chest_Cuirass", [(0.0, 0.1), (0.0, 0.92)], (1.0, 0.98, 0.95), 2.2)

    collar = A.profile([(1.468, 0.158, -0.142, 0.182), (1.500, 0.122, -0.108, 0.158), (1.530, 0.100, -0.080, 0.122), (1.562, 0.092, -0.074, 0.106)])
    A.tube("Chest_Gorget", collar, [(1.562, 0.004), (1.530, 0.004), (1.528, 0.012, "step"), (1.500, 0.012), (1.468, 0.012)],
           lambda z: {"neck_01": 0.55, "spine_03": 0.45} if z > 1.529 else {"spine_03": 1.0}, trunk, n=14, mirror=True, span=(2, 1), power=2.2)

    hips = A.profile([(0.900, 0.196, -0.146, 0.146), (1.000, 0.178, -0.140, 0.138), (1.100, 0.143, -0.146, 0.122)])
    A.tube("Chest_Fauld", hips, [(1.100, 0.004), (1.045, 0.010), (1.043, 0.001, "step"), (0.992, 0.010), (0.990, 0.001, "step"),
                                 (0.940, 0.012), (0.938, 0.002, "step"), (0.892, 0.014)],
           lambda z: {"pelvis": 0.75, "spine_01": 0.25} if z > 1.04 else {"pelvis": 1.0}, trunk, n=14, mirror=True, span=(2, 2), power=2.3)
    A.rivets("Chest_Fauld", [(s, t) for t in (0.14, 0.38, 0.64) for s in (0.2, 0.5, 0.8)])

    cloth = lambda front: kit["panel"]([Vector((x, (-0.158 if front else 0.158), 0.925)) for x in (-0.062, -0.031, 0.0, 0.031, 0.062)], 0.40, None, 4,
                                       lambda f, t: {"pelvis": 1 - 0.72 * f, "thigh_l": 0.36 * f * (1 + t), "thigh_r": 0.36 * f * (1 - t)},
                                       out=(0, -1 if front else 1, 0), curve=0.03, flare=0.25, point=0.05, folds=0.006)
    A.piece("Chest_Tabard", cloth(True), "wool_green", "brass", span=(1, 2), back="same")
    A.piece("Chest_TabardBack", cloth(False), "wool_green", "brass", span=(1, 2), back="same")

    for side, sfx in ((1, "_l"), (-1, "_r")):
        out = X * side
        leg = A.limb(side, "z", ["thigh_top", "thigh", "knee_pre", "knee", "knee_post", "calf", "shin", "ankle"])
        arm = A.limb(side, "x", ["deltoid", "bicep", "elbow_pre", "elbow", "elbow_post", "forearm", "wrist"])
        hand = A.limb(side, "x", ["wrist", "palm", "knuckles", "fingers", "fingertips"])
        down, across = (-Y, out), (Z, Y)
        thigh, calf, upper, lower, foot = ("thigh" + sfx, "calf" + sfx, "upperarm" + sfx, "lowerarm" + sfx, "foot" + sfx)

        A.tube("Chest_Tasset" + sfx, leg, [(0.930, 0.040), (0.868, 0.044), (0.866, 0.037, "step"), (0.806, 0.044), (0.804, 0.037, "step"), (0.735, 0.044)],
               {thigh: 0.72, "pelvis": 0.28}, down, n=6, arc=(-22, 112), span=(1, 2), power=2.6,
               lift=lambda a, z: -0.030 * max(0.0, 1 - abs(a - 40) / 65) if z < 0.74 else 0.0)
        A.rivets("Chest_Tasset", [(s, t) for t in (0.4, 0.72) for s in (0.12, 0.88)])
        A.tube("Chest_Cuisse" + sfx, leg, [(0.815, 0.012), (0.700, 0.018), (0.580, 0.013)], {thigh: 1.0}, down, n=10, span=(1, 2), keel=0.008)
        A.groove("Chest_Cuisse", [(0.3, 0.0), (0.36, 1.0)])
        A.groove("Chest_Cuisse", [(0.7, 0.0), (0.64, 1.0)])

        # Shoulder: a big cop, a standing guard on it, and lames down the arm.
        cop = kit["dome"](Vector((side * 0.205, 0.062, 1.445)), Vector((side * 0.42, 0, 1)), (-Y if side > 0 else Y), (0.122, 0.142, 0.128),
                          lambda az: 88 + 14 * math.cos(math.radians(az)), lambda f: {"clavicle" + sfx: 0.5 - 0.25 * f, upper: 0.5 + 0.25 * f}, n=12, rows=4)
        A.wraps.append("Chest_Pauldron")
        A.tops["Chest_Pauldron"] = 0.74
        A.piece("Chest_Pauldron" + sfx, cop, thick=0.005, span=(2, 2))
        A.tube("Chest_Rerebrace" + sfx, arm, [(0.255, 0.046), (0.300, 0.050), (0.302, 0.036, "step"), (0.345, 0.040), (0.347, 0.024, "step"), (0.408, 0.020)],
               {upper: 1.0}, across, n=10, span=(1, 1), keel=0.005)
        A.tube("Chest_Couter" + sfx, arm, [(0.398, 0.014), (0.430, 0.026), (0.466, 0.034), (0.500, 0.026), (0.535, 0.014)],
               lambda p: {upper: 0.5, lower: 0.5} if 0.43 <= p <= 0.5 else ({upper: 0.8, lower: 0.2} if p < 0.43 else {upper: 0.2, lower: 0.8}),
               across, n=10, span=(1, 1))

        # ---- Gloves: bell-cuffed gauntlets with lames over the fingers.
        A.tube("Gloves_Cuff" + sfx, arm, [(0.545, 0.040), (0.552, 0.041), (0.640, 0.022), (0.705, 0.013), (0.740, 0.014)],
               {lower: 1.0}, across, n=12, thick=0.004, span=(2, 1), keel=0.006)
        A.groove("Gloves_Cuff", [(0.0, 0.62), (0.25, 0.5), (0.5, 0.3), (0.75, 0.5), (1.0, 0.62)], 2.0)
        A.tube("Gloves_Hand" + sfx, hand, [(0.728, 0.017), (0.770, 0.013), (0.772, 0.008, "step"), (0.830, 0.013), (0.866, 0.016)],
               {"hand" + sfx: 1.0}, across, n=8, arc=(-108, 108), span=(1, 1), power=2.6)
        A.rivets("Gloves_Hand", [(0.18 + 0.21 * k, 0.1) for k in range(4)], 2.4)
        A.tube("Gloves_Fingers" + sfx, hand, [(0.862, 0.010), (0.898, 0.012), (0.900, 0.006, "step"), (0.930, 0.009), (0.932, 0.004, "step"), (0.985, 0.006)],
               lambda p: {"middle_01" + sfx: 0.5, "ring_01" + sfx: 0.5} if p < 0.899 else ({"middle_02" + sfx: 0.5, "ring_02" + sfx: 0.5} if p < 0.931 else {"middle_03" + sfx: 0.5, "ring_03" + sfx: 0.5}),
               across, n=6, arc=(-95, 95), span=(1, 1), power=2.8, trim=None)

        # ---- Boots: knee cop, greaves, and pointed sabatons.
        A.tube("Boots_Poleyn" + sfx, leg, [(0.602, 0.018), (0.566, 0.028), (0.531, 0.036), (0.497, 0.028), (0.462, 0.018)],
               lambda z: {thigh: 0.5, calf: 0.5} if 0.49 <= z <= 0.57 else ({thigh: 0.8, calf: 0.2} if z > 0.57 else {thigh: 0.15, calf: 0.85}),
               down, n=10, span=(2, 1), keel=0.014)
        A.groove("Boots_Poleyn", [(0.0, 0.5), (0.4, 0.5)], 1.6)
        A.groove("Boots_Poleyn", [(0.6, 0.5), (1.0, 0.5)], 1.6)
        A.tube("Boots_Greave" + sfx, leg, [(0.500, 0.012), (0.410, 0.016), (0.245, 0.016), (0.130, 0.018), (0.098, 0.026)],
               {calf: 1.0}, down, n=10, span=(1, 2), keel=0.010)
        A.groove("Boots_Greave", [(0.25, 0.0), (0.25, 1.0)])
        A.groove("Boots_Greave", [(0.75, 0.0), (0.75, 1.0)])
        A.rivets("Boots_Greave", [(0.29, t) for t in (0.2, 0.5, 0.8)])

        shoe = kit["body_patch"](A.fig, lambda f, sfx=sfx: f.tag == "foot" + sfx and f.ring != "sole", 0.013)
        for i, co in enumerate(shoe.co):
            co.z = max(co.z, 0.002)
            toe = max(0.0, (-0.09 - co.y) / 0.12)
            co.y -= 0.030 * toe * max(0.0, 1 - abs(co.x - side * 0.098) / 0.05)
            u = (co.x - side * 0.098) * side
            low = max(0.0, 0.055 - co.z)     # unroll the sides so they get texels of their own
            shoe.st[i] = (0.5 + (u + math.copysign(low, u)) / 0.22, (0.12 - co.y) / 0.36)
        shoe.wrap = False
        A.piece("Boots_Sabaton" + sfx, shoe, "steel", "brass", span=(1, 2))
        for k in range(6):
            A.groove("Boots_Sabaton", [(0.0, 0.28 + 0.105 * k), (0.5, 0.33 + 0.105 * k), (1.0, 0.28 + 0.105 * k)], 1.8)
    A.finish()
    return A


def hang_cloak(A, name, mat, trim=None, length=1.03, top=0.190, flare=0.115, tear=lambda k: 0.0):
    """A cloak from the shoulders behind; it only sways with the legs near its hem."""
    cols, falls = 11, 8
    cloak, grid = Surface(), []
    for r_ in range(falls + 1):
        f, row = r_ / falls, []
        for k in range(cols):
            u = k / (cols - 1) * 2 - 1
            wide = top + flare * f
            z = 1.485 - 0.028 * u * u - length * f - (tear(k) if r_ == falls else 0.0)
            back = 0.205 + 0.020 * math.sin(min(f * 3, 1.0) * math.pi / 2) + 0.075 * f - (0.115 - 0.02 * f) * u * u + 0.016 * f * (1 if k % 2 else -1)
            low = max(0.0, (f - 0.45) / 0.55)
            chest = max(0.0, 1 - f / 0.45)
            w = {"spine_03": chest, "pelvis": (1 - chest) * (1 - 0.45 * low), "thigh_l": (1 - chest) * 0.225 * low * (1 + u), "thigh_r": (1 - chest) * 0.225 * low * (1 - u)}
            row.append(cloak.v((u * wide, back, z), w, (k / (cols - 1), 1 - f)))
        grid.append(row)
    for a, b in zip(grid, grid[1:]):
        for k in range(cols - 1):
            cloak.f((a[k], a[k + 1], b[k + 1], b[k]), Y)
    A.piece(name, cloak, mat, trim, span=(3, 3))


def guardian():
    """Guardian's Helm and Guardian's Plate: a sallet and bevor, and a fluted harness with standing neck guards and
    a cape. Worn with the plate set's Gauntlets and Sabatons, so it keeps that steel."""
    A = ArmourSet("Guardian")
    fig, trunk = A.fig, (-Y, X)
    cloth, dark, bright = "wool_green", (0.015, 0.013, 0.02), (1.0, 0.88, 0.55)
    front = lambda a: max(0.0, math.cos(math.radians(a)))
    behind = lambda a: max(0.0, -math.cos(math.radians(a)))

    # ---- Helmet: the sallet sweeps back to a tail over the neck; the bevor closes the face below it.
    bevor = A.profile([(1.665, 0.098, -0.132, 0.090), (1.600, 0.101, -0.143, 0.098), (1.545, 0.099, -0.138, 0.100), (1.505, 0.096, -0.120, 0.104)])
    A.tube("Helmet_Bevor", bevor, [(1.665, 0), (1.600, 0), (1.545, 0), (1.505, 0.004)], {"Head": 1.0}, trunk, n=14, mirror=True, keel=0.016, span=(2, 1), power=2.2)
    A.groove("Helmet_Bevor", [(0.0, 0.62), (0.3, 0.72), (1.0, 0.72)], 2.0)
    for k in range(4):
        A.line("Helmet_Bevor", [(0.09 + 0.05 * k, 0.40), (0.11 + 0.05 * k, 0.56)], dark, 2.6)
    skull = A.profile([(1.850, 0.040, -0.052, 0.060), (1.832, 0.080, -0.104, 0.104), (1.780, 0.111, -0.143, 0.132), (1.710, 0.121, -0.158, 0.142),
                       (1.655, 0.125, -0.164, 0.158), (1.610, 0.132, -0.168, 0.196)])
    A.tube("Helmet_Sallet", skull, [(1.850, 0), (1.832, 0), (1.780, 0), (1.710, 0), (1.655, 0), (1.610, 0.002)], {"Head": 1.0}, trunk, n=16, mirror=True,
           cap=0.008, keel=0.012, span=(3, 3), power=2.2,
           lift=lambda a, z: 0.026 * front(a) - 0.052 * behind(a) ** 2 if z < 1.63 else 0.0)
    hz = lambda z: (z - 1.610) / (1.850 - 1.610) * 0.93
    A.line("Helmet_Sallet", [(0.0, hz(1.683)), (0.24, hz(1.678)), (0.33, hz(1.670))], "brass", 12)
    A.line("Helmet_Sallet", [(0.025, hz(1.683)), (0.24, hz(1.678)), (0.31, hz(1.671))], dark, 6)
    A.line("Helmet_Sallet", [(0.0, hz(1.70)), (0.0, 0.93)], "brass", 8)
    A.line("Helmet_Sallet", [(1.0, 0.0), (1.0, 0.93)], "brass", 8)
    A.groove("Helmet_Sallet", [(0.38, 0.0), (0.42, hz(1.70)), (1.0, hz(1.70))], 2.0)
    for k in range(3):
        A.groove("Helmet_Sallet", [(0.56 + 0.13 * k, hz(1.69)), (0.60 + 0.13 * k, 0.05)], 1.6)
    A.rivets("Helmet_Sallet", [(0.46, hz(1.64 + 0.02 * k)) for k in range(3)], 1.8)
    # A twisted wreath of the character's cloth round the brow.
    A.tube("Helmet_Torse", skull, [(1.792, 0.006), (1.780, 0.018), (1.760, 0.020), (1.746, 0.006)], {"Head": 1.0}, trunk, mat=cloth, trim=None, n=14, mirror=True,
           span=(2, 1), power=2.2)
    for k in range(8):
        A.line("Helmet_Torse", [(0.02 + 0.125 * k, 0.0), (0.11 + 0.125 * k, 1.0)], dark, 3.2)
        A.line("Helmet_Torse", [(0.05 + 0.125 * k, 0.0), (0.14 + 0.125 * k, 1.0)], "linen", 2.4)

    # ---- Chest: fluted breastplate under a pointed plackart, gorget, fauld.
    yoke = kit["body_patch"](fig, lambda f: (f.tag == "torso" and f.ring in ("armpit", "shoulder")) or (f.tag == "neck" and f.ring == "collar"), 0.007)
    yoke.st = [((co.x + 0.2) / 0.4, (co.z - 1.35) / 0.2) for co in yoke.co]
    yoke.wrap = False
    A.piece("Chest_MailYoke", yoke, "mail", None)
    chest = A.profile([(1.085, 0.136, -0.138, 0.118), (1.130, 0.134, -0.146, 0.114), (1.220, 0.153, -0.176, 0.150),
                       (1.300, 0.174, -0.196, 0.186), (1.380, 0.187, -0.188, 0.194), (1.440, 0.174, -0.156, 0.190),
                       (1.490, 0.138, -0.112, 0.172), (1.522, 0.106, -0.078, 0.140)])
    spine = lambda z: {"spine_03": 1.0} if z > 1.35 else {"spine_02": 0.55, "spine_03": 0.45} if z > 1.25 else {"spine_02": 0.7, "spine_03": 0.3} if z > 1.12 else {"spine_01": 0.6, "spine_02": 0.4}
    A.tube("Chest_Cuirass", chest, [(1.522, 0), (1.490, 0), (1.440, 0), (1.380, 0), (1.300, 0), (1.220, 0), (1.130, 0), (1.085, 0.006)],
           spine, trunk, n=16, mirror=True, keel=0.008, span=(3, 3), power=2.35)
    for k in range(5):       # flutes fanning up from the waist, front and back
        A.groove("Chest_Cuirass", [(0.03 + 0.03 * k, 0.40), (0.05 + 0.085 * k, 0.80 - 0.03 * k)], 2.0)
        A.groove("Chest_Cuirass", [(0.97 - 0.04 * k, 0.10), (0.96 - 0.07 * k, 0.78)], 1.8)
    A.groove("Chest_Cuirass", [(0.5, 0.0), (0.5, 0.86)], 2.4)
    A.line("Chest_Cuirass", [(0.0, 0.86), (0.2, 0.84), (0.42, 0.78)], "brass", 4)
    A.tube("Chest_Plackart", chest, [(1.262, 0.017), (1.200, 0.016), (1.130, 0.013), (1.088, 0.014)], spine, trunk, n=12, arc=(-86, 86), keel=0.008,
           span=(2, 1), power=2.35, lift=lambda a, z: 0.085 * max(0.0, 1 - abs(a) / 62) if z > 1.25 else 0.0)
    for s in (0.14, 0.26, 0.38, 0.62, 0.74, 0.86):
        A.groove("Chest_Plackart", [(0.5 + (s - 0.5) * 0.45, 0.04), (s, 0.86)], 1.8)
    collar = A.profile([(1.468, 0.158, -0.142, 0.182), (1.500, 0.122, -0.108, 0.158), (1.530, 0.100, -0.080, 0.122), (1.562, 0.092, -0.074, 0.106)])
    A.tube("Chest_Gorget", collar, [(1.562, 0.004), (1.530, 0.004), (1.528, 0.012, "step"), (1.500, 0.012), (1.468, 0.012)],
           lambda z: {"neck_01": 0.55, "spine_03": 0.45} if z > 1.529 else {"spine_03": 1.0}, trunk, n=14, mirror=True, span=(2, 1), power=2.2)
    hips = A.profile([(0.880, 0.202, -0.152, 0.152), (1.000, 0.178, -0.140, 0.138), (1.100, 0.140, -0.144, 0.122)])
    A.tube("Chest_Fauld", hips, [(1.100, 0.004), (1.035, 0.012), (1.033, 0.002, "step"), (0.965, 0.014), (0.963, 0.004, "step"), (0.892, 0.018)],
           lambda z: {"pelvis": 0.75, "spine_01": 0.25} if z > 1.04 else {"pelvis": 1.0}, trunk, n=14, mirror=True, span=(2, 2), power=2.3,
           lift=lambda a, z: -0.022 * front(a) ** 4 if z < 0.9 else 0.0)
    A.rivets("Chest_Fauld", [(s, t) for t in (0.18, 0.52) for s in (0.12, 0.4, 0.68, 0.92)])
    mail = kit["panel"]([Vector((x, -0.150, 0.925)) for x in (-0.07, -0.035, 0.0, 0.035, 0.07)], 0.19, None, 2,
                        lambda f, t: {"pelvis": 1 - 0.5 * f, "thigh_l": 0.25 * f * (1 + t), "thigh_r": 0.25 * f * (1 - t)},
                        out=(0, -1, 0), curve=0.03, flare=0.15, point=0.03, folds=0.004)
    A.piece("Chest_Tabard", mail, "mail", "brass", span=(1, 1), back="same")
    hang_cloak(A, "Chest_Cape", cloth, "gilt", length=0.92, top=0.165, flare=0.105)

    for side, sfx in ((1, "_l"), (-1, "_r")):
        out = X * side
        leg = A.limb(side, "z", ["thigh_top", "thigh", "knee_pre", "knee", "knee_post", "calf", "shin", "ankle"])
        arm = A.limb(side, "x", ["deltoid", "bicep", "elbow_pre", "elbow", "elbow_post", "forearm", "wrist"])
        down, across = (-Y, out), (Z, Y)
        thigh, upper, lower = "thigh" + sfx, "upperarm" + sfx, "lowerarm" + sfx
        A.tube("Chest_Tasset" + sfx, leg, [(0.930, 0.042), (0.850, 0.047), (0.760, 0.046), (0.690, 0.044)],
               {thigh: 0.72, "pelvis": 0.28}, down, n=6, arc=(-22, 112), span=(1, 2), power=2.6,
               lift=lambda a, z: -0.075 * max(0.0, 1 - abs(a - 45) / 67) if z < 0.70 else 0.0)
        for s in (0.24, 0.5, 0.76):
            A.groove("Chest_Tasset", [(s, 0.96), (0.5 + (s - 0.5) * 0.5, 0.12)], 2.0)
        A.tube("Chest_Cuisse" + sfx, leg, [(0.815, 0.012), (0.700, 0.018), (0.580, 0.013)], {thigh: 1.0}, down, n=10, span=(1, 2), keel=0.008)
        A.groove("Chest_Cuisse", [(0.3, 0.0), (0.36, 1.0)])
        A.groove("Chest_Cuisse", [(0.7, 0.0), (0.64, 1.0)])

        # Shoulder: three lames stacked outwards, a round guard at the armpit, a standing guard by the neck.
        hold = lambda f, sfx=sfx, upper=upper: {"clavicle" + sfx: 0.5 - 0.25 * f, upper: 0.5 + 0.25 * f}
        for name, grow, reach in (("Chest_LameLow", 0.0, 104), ("Chest_LameMid", 0.011, 80), ("Chest_LameTop", 0.022, 56)):
            cop = kit["dome"](Vector((side * 0.205, 0.062, 1.442)), Vector((side * 0.62, 0, 1)), (-Y if side > 0 else Y),
                              (0.114 + grow * 1.3, 0.134 + grow, 0.122 + grow), lambda az, reach=reach: reach + 8 * math.cos(math.radians(az)), hold, n=12, rows=2)
            A.wraps.append(name)
            A.tops[name] = 0.48
            A.plain.add(name)
            A.piece(name + sfx, cop, "steel", "brass", span=(2, 1))
        pole = Vector((side * 0.62, 0, 1)).normalized()
        A.block("Chest_Boss" + sfx, Vector((side * 0.205, 0.062, 1.442)) + pole * 0.142, pole, Y, (0.036, 0.036, 0.012), hold(0.3), "brass", None, taper=0.7, sides=8)
        guard, rows = Surface(), []
        for r_ in range(3):
            row = []
            for k in range(7):
                g = math.radians(-66 + 22 * k)
                f = r_ / 2
                row.append(guard.v((side * (0.158 + 0.022 * math.cos(g) + 0.016 * f), 0.045 + 0.125 * math.sin(g), 1.500 + 0.100 * f * math.cos(g) ** 0.7),
                                   {"clavicle" + sfx: 0.7, "spine_03": 0.3}, (k / 6, f)))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for k in range(6):
                guard.f((a[k], a[k + 1], b[k + 1], b[k]), out)
        A.piece("Chest_Haute" + sfx, guard, "steel", "brass", thick=0.004, span=(1, 1), back="same")
        A.block("Chest_Besagew" + sfx, (side * 0.156, -0.131, 1.392), (side * 0.35, -1, 0.1), Z, (0.044, 0.044, 0.014), {"spine_03": 0.6, "clavicle" + sfx: 0.4},
                "steel", "brass", taper=0.8, sides=8)
        A.dots.append(("Chest_Besagew", (0.5, 0.5), 7.0, (0.86, 0.62, 0.24)))
        A.tube("Chest_Rerebrace" + sfx, arm, [(0.290, 0.028), (0.345, 0.032), (0.347, 0.018, "step"), (0.408, 0.018)], {upper: 1.0}, across, n=10)
        A.tube("Chest_Couter" + sfx, arm, [(0.398, 0.014), (0.430, 0.028), (0.466, 0.042), (0.500, 0.028), (0.535, 0.014)],
               lambda p: {upper: 0.5, lower: 0.5} if 0.43 <= p <= 0.5 else ({upper: 0.8, lower: 0.2} if p < 0.43 else {upper: 0.2, lower: 0.8}), across, n=10)
    A.finish()
    return A


def supple(A):
    """Only the sharpest creases of the leather painter's cracked pattern."""
    hide = kit["PAINTERS"]["leather"]
    kit["PAINTERS"]["leather"] = lambda base, F, m, pal, NZ: hide(base, F, m, pal, dict(NZ, crease=0.5 + (NZ["crease"] - 0.5) * 5))


def flying_cap(A):
    """Leather flying cap: to the brow and nape, flaps over the ears, a strap under the chin, goggles up."""
    tan = "leather_tan"
    skull = A.skin("head")
    centre = Vector((0, -0.012, 1.672))

    def ray(az, lat):    # az from the face, round by the left ear
        a, b = math.radians(az), math.radians(lat)
        d = Vector((math.sin(a) * math.sin(b), -math.cos(a) * math.sin(b), math.cos(b)))
        return centre + d * 0.4, centre

    def rim(az):         # brow, ear flap, nape
        a = abs((az + 180) % 360 - 180)
        for (a0, l0), (a1, l1) in zip(CAP, CAP[1:]):
            if a <= a1:
                return l0 + (l1 - l0) * (a - a0) / (a1 - a0)
    CAP = [(0, 60), (40, 66), (62, 88), (75, 116), (105, 119), (130, 110), (180, 112)]
    turn = [360 * k / 16 for k in range(16)]
    A.wrapped("Helmet_Cap", skull, [[ray(az, 4 + (rim(az) - 4) * f) for az in turn] for f in (0, 0.22, 0.42, 0.62, 0.81, 1.0)],
              (0.019, 0.019, 0.018, 0.017, 0.016, 0.015), "leather", tan, closed=True, mirror=True, span=(3, 2), trim_px=2.6)
    for s in (0.0, 0.32, 0.66, 1.0):
        A.seam("Helmet_Cap", [(s, 0.0), (s, 1.0)], 1.8)
    A.rivets("Helmet_Cap", [(0.5, 0.14)], 3.2)
    under = [math.radians(a) for a in (-104, -75, -45, -15, 15, 45, 75, 104)]
    jaw = Vector((0, -0.045, 1.625))
    A.wrapped("Helmet_ChinStrap", skull, [[(jaw + Vector((math.sin(a) * 0.3, dy, -math.cos(a) * 0.3)), jaw + Y * dy) for a in under]
                                          for dy in (-0.011, 0.011)], (0.005, 0.005), "boot_leather", weights={"Head": 1.0})
    band = lambda az, dz: (Vector((math.sin(math.radians(az)) * 0.4, -0.012 - math.cos(math.radians(az)) * 0.4, 1.742 + dz)),
                           Vector((0, -0.012, 1.742 + dz)))
    A.wrapped("Helmet_Strap", skull, [[band(az, dz) for az in turn] for dz in (0.012, -0.012)], (0.024, 0.024), "boot_leather", None,
              closed=True, weights={"Head": 1.0})
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.block("Helmet_Goggle" + sfx, (side * 0.034, -0.112, 1.744), (side * 0.22, -1, 0.35), Z, (0.030, 0.027, 0.026),
                {"Head": 1.0}, "brass", None, taper=0.86, sides=10)
    A.dots += [("Helmet_Goggle", (0.5, 0.5), 19.0, (0.10, 0.06, 0.03)), ("Helmet_Goggle", (0.5, 0.5), 17.0, (0.035, 0.045, 0.05))]
    A.line("Helmet_Goggle", [(0.32, 0.44), (0.52, 0.68)], (0.30, 0.36, 0.36), 5)     # light across smoked glass
    A.line("Helmet_Goggle", [(0.44, 0.40), (0.62, 0.62)], (0.17, 0.21, 0.22), 2.5)
    return band, turn, skull


def leather():
    """Ranger's Coat, Scout's Gloves and Strider's Boots, plus a bare flying cap for later: a plastron-front
    leather coat with split tails, a scarf, and a leather flying cap with goggles pushed up."""
    A = ArmourSet("Leather", sleeves="wool_green")
    fig, trunk = A.fig, (-Y, X)
    tan, dark, glint = "leather_tan", (0.05, 0.03, 0.025), (0.95, 0.8, 0.42)

    supple(A)
    flying_cap(A)

    # ---- Chest: the coat body follows the figure, so it bends with it.
    h = A.bodice("Chest_Coat", "leather", tan)
    front = [(0.16, h(1.06)), (0.13, h(1.16)), (0.2, h(1.32)), (0.28, h(1.46))]     # the plastron's edge
    A.line("Chest_Coat", front, dark, 5.0)
    A.line("Chest_Coat", front, tan, 2.6)
    A.rivets("Chest_Coat", [(0.085 + 0.015 * k, h(1.10 + 0.075 * k)) for k in range(5)], 2.3)
    A.seam("Chest_Coat", [(0.5, 0.0), (0.5, h(1.38))], 1.8)
    A.seam("Chest_Coat", [(0.36, 0.0), (0.33, h(1.18)), (0.42, h(1.36))], 1.6)
    A.seam("Chest_Coat", [(0.70, 0.0), (0.74, h(1.2)), (0.66, h(1.42))], 1.6)
    A.seam("Chest_Coat", [(1.0, 0.0), (1.0, 1.0)], 1.8)

    # Tails: two in front, two behind, split over the legs so they swing with them.
    hips = A.profile([(0.60, 0.262, -0.205, 0.235), (0.72, 0.240, -0.186, 0.205), (0.84, 0.222, -0.168, 0.180),
                      (0.93, 0.206, -0.154, 0.158), (1.00, 0.186, -0.144, 0.146), (1.07, 0.165, -0.140, 0.136)])

    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.skirt("Chest_TailFront" + sfx, hips, side * 7, side * 86, (1.065, 0.99, 0.90, 0.81, 0.73), 0.07)
        A.skirt("Chest_TailBack" + sfx, hips, side * 94, side * 177, (1.065, 0.98, 0.87, 0.75, 0.63), -0.05)
    A.seam("Chest_TailFront", [(0.5, 0.0), (0.55, 1.0)], 1.6)
    A.seam("Chest_TailBack", [(0.5, 0.0), (0.45, 1.0)], 1.6)
    A.rivets("Chest_TailFront", [(0.13, t) for t in (0.62, 0.78)], 2.2)

    belt = A.profile([(1.02, 0.186, -0.144, 0.146), (1.11, 0.162, -0.140, 0.134)])
    A.tube("Chest_Belt", belt, [(1.093, 0.014), (1.070, 0.020), (1.042, 0.016)], {"pelvis": 0.6, "spine_01": 0.4}, trunk,
           mat="boot_leather", trim=None, n=14, mirror=True, span=(2, 1), power=2.3)
    A.dots += [("Chest_Belt", (0.2 + 0.09 * k, 0.5), 1.6, (0.02, 0.015, 0.01)) for k in range(5)]
    hold = {"pelvis": 0.7, "spine_01": 0.3}
    A.block("Chest_Buckle", (0, -0.158, 1.068), -Y, Z, (0.036, 0.031, 0.012), hold, "brass", None, taper=0.9)
    A.dots += [("Chest_Buckle", (0.5, 0.5), 8.0, (0.05, 0.03, 0.025))]
    A.line("Chest_Buckle", [(0.5, 0.5), (0.8, 0.5)], glint, 2.5)
    for n, (x, y, out, size) in enumerate([(0.165, -0.065, (1, -0.75, 0), (0.040, 0.042, 0.036)), (-0.165, -0.065, (-1, -0.75, 0), (0.040, 0.042, 0.036)),
                                           (-0.150, 0.110, (-0.8, 1, 0), (0.055, 0.052, 0.045))]):
        A.block("Chest_Pouch%d" % n, (x, y, 1.030), out, Z, size, hold, tan, None)
        A.line("Chest_Pouch%d" % n, [(0.12, 0.52), (0.5, 0.40), (0.88, 0.52)], dark, 2.2)
        A.rivets("Chest_Pouch%d" % n, [(0.5, 0.43)], 2.0)

    # Baldric from the right shoulder to the left hip: rays in the strap's own slanted plane.
    trunk_skin = A.skin("torso", "neck")
    mid, along = Vector((0.015, 0.035, 1.25)), Vector((-0.135, 0, 0.215)).normalized()
    normal = along.cross(Y)
    ring = [math.radians(360 * k / 20) for k in range(20)]
    spoke = lambda a, w: (mid + normal * w + (along * math.cos(a) - Y * math.sin(a)) * 0.6, mid + normal * w)
    A.wrapped("Chest_Baldric", trunk_skin, [[spoke(a, w) for a in ring] for w in (0.021, -0.021)], (0.040, 0.040), "boot_leather", tan,
              closed=True, span=(3, 1), trim_px=1.4)
    A.dots += [("Chest_Baldric", (0.03 + k / 15, 0.5), 1.8, glint) for k in range(15)]

    # Scarf: the character's own cloth colour.
    neck = A.profile([(1.480, 0.108, -0.070, 0.125), (1.530, 0.082, -0.042, 0.098), (1.580, 0.078, -0.052, 0.086)])
    A.tube("Chest_Scarf", neck, [(1.574, 0.006), (1.566, 0.022), (1.540, 0.034), (1.538, 0.026, "step"), (1.508, 0.036), (1.484, 0.020)],
           lambda z: {"neck_01": 0.6, "spine_03": 0.4} if z > 1.55 else {"neck_01": 0.2, "spine_03": 0.8}, trunk,
           mat="wool_green", trim=None, n=12, span=(2, 1), power=2.1, lift=lambda a, z: -0.022 * max(0.0, math.cos(math.radians(a))) if z < 1.55 else 0.0)

    for side, sfx in ((1, "_l"), (-1, "_r")):
        out = X * side
        leg = A.limb(side, "z", ["thigh_top", "thigh", "knee_pre", "knee", "knee_post", "calf", "shin", "ankle"])
        arm = A.limb(side, "x", ["deltoid", "bicep", "elbow_pre", "elbow", "elbow_post", "forearm", "wrist"])
        down, across = (-Y, out), (Z, Y)
        thigh, calf, upper, lower, foot = ("thigh" + sfx, "calf" + sfx, "upperarm" + sfx, "lowerarm" + sfx, "foot" + sfx)
        cap = kit["dome"](Vector((side * 0.212, 0.062, 1.440)), Vector((side * 0.55, 0, 1)), (-Y if side > 0 else Y), (0.112, 0.130, 0.124),
                          lambda az: 86 + 10 * math.cos(math.radians(az)), lambda f: {"clavicle" + sfx: 0.6 - 0.3 * f, upper: 0.4 + 0.3 * f}, n=10, rows=3)
        A.tops["Chest_Shoulder"] = 0.7
        A.plain.add("Chest_Shoulder")
        A.piece("Chest_Shoulder" + sfx, cap, "leather", tan, span=(2, 1), trim_px=2.4)
        if side > 0:     # the leading arm gets two more lames
            A.tube("Chest_Lames" + sfx, arm, [(0.268, 0.034), (0.322, 0.038), (0.324, 0.024, "step"), (0.378, 0.028)], {upper: 1.0}, across,
                   mat="leather", trim=tan, n=10, span=(2, 1))
            A.rivets("Chest_Lames", [(s, 0.25) for s in (0.3, 0.7)])

        # ---- Gloves: laced bracers over thin gloves.
        A.tube("Gloves_Bracer" + sfx, arm, [(0.545, 0.018), (0.560, 0.015), (0.650, 0.013), (0.725, 0.010), (0.752, 0.015)], {lower: 1.0}, across,
               mat=tan, trim="boot_leather", n=10, span=(2, 2))
        for t in (0.24, 0.5, 0.78):
            A.line("Gloves_Bracer", [(0.0, t), (1.0, t)], dark, 7)
            A.line("Gloves_Bracer", [(0.0, t), (1.0, t)], "boot_leather", 4.5)
        A.rivets("Gloves_Bracer", [(s, t) for t in (0.24, 0.5, 0.78) for s in (0.36, 0.64)], 2.6)
        glove = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "hand" + sfx, 0.004)
        glove.st = [(0.5 + (co.y - 0.06) / 0.13 * (0.48 if co.z > 1.44 else 0.48), (abs(co.x) - 0.72) / 0.27) for co in glove.co]
        glove.wrap = False
        A.piece("Gloves_Hand" + sfx, glove, "boot_leather", None, span=(1, 1))
        for s in (0.25, 0.42, 0.58, 0.75):
            A.seam("Gloves_Hand", [(s, 0.52), (s, 0.3)], 1.2)

        # ---- Boots: turned-down tops, straps, and a strapped knee pad.
        A.tube("Boots_Shaft" + sfx, leg, [(0.470, 0.014), (0.390, 0.012), (0.245, 0.014), (0.150, 0.015), (0.098, 0.022)], {calf: 1.0}, down,
               mat="boot_leather", trim=None, n=10, span=(1, 2))
        for t in (0.12, 0.34, 0.56):
            A.line("Boots_Shaft", [(0.0, t), (1.0, t)], dark, 6)
            A.line("Boots_Shaft", [(0.0, t), (1.0, t)], tan, 3.4)
        A.rivets("Boots_Shaft", [(0.62, t) for t in (0.12, 0.34, 0.56)], 2.6)
        A.tube("Boots_Top" + sfx, leg, [(0.482, 0.014), (0.476, 0.026), (0.425, 0.030), (0.385, 0.032)], {calf: 1.0}, down,
               mat=tan, trim="boot_leather", n=10, span=(2, 1), lift=lambda a, z: -0.022 * max(0.0, math.cos(math.radians(a - 90))) if z < 0.4 else 0.0)
        A.tube("Boots_Knee" + sfx, leg, [(0.590, 0.012), (0.560, 0.024), (0.520, 0.028), (0.488, 0.018)], lambda z: {thigh: 0.5, calf: 0.5}, down,
               mat="leather", trim=tan, n=6, arc=(-78, 78), span=(1, 1))
        shoe = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "foot" + sfx, 0.012)
        for i, co in enumerate(shoe.co):
            co.z = max(co.z, 0.0)
            u = (co.x - side * 0.098) * side
            low = max(0.0, 0.055 - co.z)
            shoe.st[i] = (0.5 + (u + math.copysign(low, u)) / 0.24, (0.12 - co.y) / 0.36)
        shoe.wrap = False
        A.piece("Boots_Foot" + sfx, shoe, "boot_leather", None, span=(1, 2))
        for t in (0.34, 0.52):
            A.line("Boots_Foot", [(0.0, t), (1.0, t)], dark, 6)
            A.line("Boots_Foot", [(0.0, t), (1.0, t)], tan, 3.4)
        A.rivets("Boots_Foot", [(0.72, t) for t in (0.34, 0.52)], 2.4)
    A.finish()
    return A


def scout():
    """Scout's Vest and Scout's Boots: a short laced vest over a shirt in the character's cloth, with a bandolier and
    a bedroll, and ankle boots with wound leg wraps. Worn with the leather set's gloves."""
    kit["MATERIALS"]["leather_moss"] = ((0.200, 0.185, 0.105), 0.8, 0.0)
    kit["MATERIALS"]["wool_khaki"] = ((0.330, 0.285, 0.195), 0.95, 0.0)
    A = ArmourSet("Scout", sleeves="wool_green")
    supple(A)
    fig, trunk = A.fig, (-Y, X)
    moss, tan, strap, cloth, khaki = "leather_moss", "leather_tan", "boot_leather", "wool_green", "wool_khaki"
    dark, glint = (0.04, 0.032, 0.025), (0.95, 0.8, 0.42)

    # ---- Chest: the vest, laced up the front, with a yoke of tan hide.
    h = A.bodice("Chest_Coat", moss, tan)
    A.line("Chest_Coat", [(0.0, h(1.00)), (0.0, h(1.44))], dark, 13)
    for k in range(7):
        z = 1.09 + 0.048 * k
        A.line("Chest_Coat", [(0.0, h(z)), (0.055, h(z + 0.026))], tan, 2.8)
        A.line("Chest_Coat", [(0.0, h(z + 0.026)), (0.055, h(z))], tan, 2.8)
        A.rivets("Chest_Coat", [(0.062, h(z + 0.013))], 1.9)
    A.seam("Chest_Coat", [(0.075, h(1.00)), (0.075, h(1.44))], 1.6)
    A.seam("Chest_Coat", [(0.075, h(1.36)), (0.5, h(1.33)), (1.0, h(1.36))], 2.0)
    A.seam("Chest_Coat", [(0.5, 0.0), (0.5, h(1.33))], 1.8)
    A.seam("Chest_Coat", [(0.28, 0.0), (0.24, h(1.34))], 1.6)
    A.seam("Chest_Coat", [(0.76, 0.0), (0.76, h(1.34))], 1.6)
    hips = A.profile([(0.72, 0.236, -0.182, 0.200), (0.84, 0.216, -0.164, 0.176), (0.93, 0.204, -0.152, 0.156), (1.00, 0.185, -0.143, 0.145),
                      (1.07, 0.164, -0.139, 0.135)])
    outer = lambda z: (lambda c, rf, rb, rs: (c, rf + 0.012, rb + 0.012, rs + 0.012))(*hips(z))
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.skirt("Chest_SkirtFront" + sfx, hips, side * 5, side * 92, (1.065, 0.97, 0.90, 0.850), -0.02, n=5, mat=cloth, trim=None, fold=0.003)
        A.skirt("Chest_TailFront" + sfx, outer, side * 9, side * 88, (1.065, 1.00, 0.935), 0.03, n=4, mat=moss, trim=tan, span=(2, 1))
        A.skirt("Chest_TailBack" + sfx, outer, side * 94, side * 176, (1.065, 1.00, 0.920), -0.03, n=4, mat=moss, trim=tan, span=(2, 1))
    A.skirt("Chest_SkirtBack", hips, 90, 270, (1.065, 0.96, 0.88, 0.830), n=8, mat=cloth, trim=None, span=(3, 2), fold=0.003)

    belt = A.profile([(1.02, 0.188, -0.146, 0.148), (1.11, 0.164, -0.142, 0.136)])
    hold = {"pelvis": 0.7, "spine_01": 0.3}
    A.tube("Chest_Belt", belt, [(1.090, 0.014), (1.070, 0.022), (1.046, 0.020)], {"pelvis": 0.6, "spine_01": 0.4}, trunk, mat=strap, trim=None, n=14,
           mirror=True, span=(2, 1), power=2.3)
    A.rivets("Chest_Belt", [(0.12 + 0.1 * k, 0.5) for k in range(9)], 1.5)
    A.block("Chest_Buckle", (0, -0.160, 1.068), -Y, Z, (0.030, 0.030, 0.012), hold, "brass", None, taper=0.9)
    A.dots.append(("Chest_Buckle", (0.5, 0.5), 8.0, (0.05, 0.03, 0.025)))
    A.block("Chest_Pouch0", (0.160, -0.078, 1.035), (1, -0.75, 0), Z, (0.046, 0.050, 0.036), hold, tan, None)
    A.line("Chest_Pouch0", [(0.12, 0.52), (0.5, 0.40), (0.88, 0.52)], dark, 2.2)
    A.rivets("Chest_Pouch0", [(0.5, 0.43)], 2.0)
    # A knife in its sheath behind the right hip.
    A.block("Chest_Sheath", (-0.205, 0.010, 0.955), (-1, -0.1, 0.1), Z, (0.030, 0.150, 0.020), {"pelvis": 0.5, "thigh_r": 0.5}, strap, tan)
    A.block("Chest_Hilt", (-0.196, 0.010, 1.070), (-1, -0.1, 0.1), Z, (0.020, 0.075, 0.020), {"pelvis": 0.5, "thigh_r": 0.5}, tan, None)
    A.line("Chest_Hilt", [(0.0, 0.08), (1.0, 0.08)], "brass", 10)
    # The bedroll, strapped across the small of the back.
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.block("Chest_Bedroll" + sfx, (0, 0.205, 1.050), X * side, Z, (0.052, 0.052, 0.185), hold, khaki, None, taper=1.0, sides=8, span=(1, 1))
        A.block("Chest_RollStrap" + sfx, (side * 0.085, 0.205, 1.050), X * side, Z, (0.058, 0.058, 0.026), hold, strap, None, taper=1.0, sides=8)

    # Bandolier over the left shoulder, brass rounds in its loops.
    trunk_skin = A.skin("torso", "neck")
    mid, along = Vector((-0.015, 0.035, 1.25)), Vector((0.116, 0, 0.220)).normalized()
    normal = along.cross(Y)
    ring = [math.radians(360 * k / 20) for k in range(20)]
    spoke = lambda a, w: (mid + normal * w + (along * math.cos(a) - Y * math.sin(a)) * 0.6, mid + normal * w)
    A.wrapped("Chest_Baldric", trunk_skin, [[spoke(a, w) for a in ring] for w in (0.027, -0.027)], (0.040, 0.040), strap, tan, closed=True, span=(3, 1),
              trim_px=1.4)
    for k in range(26):
        A.line("Chest_Baldric", [((k + 0.5) / 26, 0.20), ((k + 0.5) / 26, 0.80)], dark, 5.0)
        A.line("Chest_Baldric", [((k + 0.5) / 26, 0.22), ((k + 0.5) / 26, 0.78)], "brass", 3.2)
    A.line("Chest_Baldric", [(0.0, 0.42), (1.0, 0.42)], tan, 3.6)

    # A kerchief, its point hanging on the chest.
    neck = A.profile([(1.455, 0.128, -0.104, 0.140), (1.490, 0.104, -0.074, 0.122), (1.530, 0.082, -0.042, 0.098), (1.580, 0.078, -0.052, 0.086)])
    A.tube("Chest_Kerchief", neck, [(1.566, 0.006), (1.556, 0.020), (1.530, 0.026), (1.500, 0.026), (1.476, 0.024)],
           lambda z: {"neck_01": 0.55, "spine_03": 0.45} if z > 1.55 else {"neck_01": 0.15, "spine_03": 0.85}, trunk, mat=cloth, trim=None, n=12, span=(2, 1),
           power=2.1, lift=lambda a, z: -0.085 * max(0.0, 1 - abs(a) / 60) if z < 1.48 else 0.0)

    for side, sfx in ((1, "_l"), (-1, "_r")):
        out = X * side
        leg = A.limb(side, "z", ["thigh_top", "thigh", "knee_pre", "knee", "knee_post", "calf", "shin", "ankle"])
        down, calf, upper = (-Y, out), "calf" + sfx, "upperarm" + sfx
        if side < 0:      # one shoulder pad, on the sword arm
            pad = kit["dome"](Vector((side * 0.212, 0.062, 1.436)), Vector((side * 0.62, 0, 1)), Y, (0.114, 0.128, 0.122),
                              lambda az: 84, lambda f: {"clavicle" + sfx: 0.6 - 0.3 * f, upper: 0.4 + 0.3 * f}, n=10, rows=3)
            A.tops["Chest_Shoulder"] = 0.64
            A.plain.add("Chest_Shoulder")
            A.piece("Chest_Shoulder" + sfx, pad, moss, tan, span=(2, 1))
            A.rivets("Chest_Shoulder", [(0.1 * k + 0.05, 0.2) for k in range(10)], 1.8)

        # ---- Boots: a laced ankle boot, and cloth wound up to the knee.
        A.tube("Boots_Wrap" + sfx, leg, [(0.472, 0.010), (0.462, 0.017), (0.395, 0.018), (0.393, 0.011, "step"), (0.305, 0.017), (0.303, 0.010, "step"),
                                         (0.215, 0.016), (0.150, 0.012)], {calf: 1.0}, down, mat=khaki, trim=None, n=10, span=(2, 2))
        for k in range(8):       # each turn climbs as it goes round
            A.line("Boots_Wrap", [(0.0, 0.02 + 0.125 * k), (0.5, 0.08 + 0.125 * k), (1.0, 0.02 + 0.125 * k)], dark, 2.6)
            A.line("Boots_Wrap", [(0.0, 0.045 + 0.125 * k), (0.5, 0.105 + 0.125 * k), (1.0, 0.045 + 0.125 * k)], (0.62, 0.55, 0.40), 1.6)
        A.tube("Boots_Tie" + sfx, leg, [(0.474, 0.018), (0.448, 0.022)], {calf: 1.0}, down, mat=strap, trim=None, n=10)
        A.tube("Boots_Shaft" + sfx, leg, [(0.205, 0.016), (0.196, 0.024), (0.150, 0.020), (0.098, 0.022)], {calf: 1.0}, down, mat="leather", trim=strap, n=10,
               span=(2, 1))
        for k in range(3):
            A.line("Boots_Shaft", [(0.44, 0.10 + 0.24 * k), (0.56, 0.28 + 0.24 * k)], dark, 2.4)
            A.line("Boots_Shaft", [(0.56, 0.10 + 0.24 * k), (0.44, 0.28 + 0.24 * k)], dark, 2.4)
        shoe = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "foot" + sfx, 0.011)
        for i, co in enumerate(shoe.co):
            co.z = max(co.z, 0.0)
            u = (co.x - side * 0.098) * side
            low = max(0.0, 0.055 - co.z)
            shoe.st[i] = (0.5 + (u + math.copysign(low, u)) / 0.24, (0.12 - co.y) / 0.36)
        shoe.wrap = False
        A.piece("Boots_Foot" + sfx, shoe, "leather", None, span=(1, 2))
        A.line("Boots_Foot", [(0.0, 0.70), (0.5, 0.62), (1.0, 0.70)], dark, 3)      # toe cap
        for k in range(3):
            A.line("Boots_Foot", [(0.40, 0.34 + 0.08 * k), (0.60, 0.39 + 0.08 * k)], dark, 2.2)
            A.line("Boots_Foot", [(0.60, 0.34 + 0.08 * k), (0.40, 0.39 + 0.08 * k)], dark, 2.2)
    A.finish()
    return A


def robe():
    """Circlet, Robe, Hand Wraps, Slippers: a mage's robe in the character's cloth, a dark mantle, a pale
    stole, and an Aether crystal held in a brass clasp."""
    kit["MATERIALS"]["wool_ink"] = ((0.115, 0.12, 0.165), 0.95, 0.0)
    A = ArmourSet("Robe", sleeves="wool_green")
    fig, trunk = A.fig, (-Y, X)
    cloth, mantle, dark = "wool_green", "wool_ink", (0.03, 0.03, 0.045)

    # ---- Helmet: a circlet low on the brow. The hair stays, and falls over its sides.
    brow = A.profile([(1.700, 0.081, -0.113, 0.094), (1.765, 0.079, -0.107, 0.092)])
    A.tube("Helmet_Circlet", brow, [(1.744, 0.0), (1.732, 0.004), (1.720, 0.0)], {"Head": 1.0}, trunk, mat="gilt", trim=None, n=16,
           mirror=True, span=(2, 1), power=2.1, lift=lambda a, z: 0.030 * max(0.0, 1 - abs(a) / 40) if z > 1.74 else 0.0)
    A.line("Helmet_Circlet", [(0.0, 0.5), (1.0, 0.5)], (0.3, 0.17, 0.05), 1.6)
    A.block("Helmet_Gem", (0, -0.114, 1.742), (0, -1, 0.1), Z, (0.013, 0.019, 0.012), {"Head": 1.0}, "aether_crystal", None, taper=0.5, sides=6)

    # ---- Chest: the robe's body follows the figure.
    gown = kit["body_patch"](fig, lambda f: f.tag == "torso" and f.c.z > 0.97, 0.016, lambda co, n: 0.008 if co.z < 1.2 else 0.0)
    gown.st = [(abs(math.atan2(co.x, -(co.y - 0.02))) / math.pi, (co.z - 0.97) / 0.56) for co in gown.co]
    gown.wrap = False
    A.piece("Chest_Robe", gown, cloth, None, span=(3, 2))
    top = max(co.z for co in gown.co)
    h = lambda z: (z - min(co.z for co in gown.co)) / (top - min(co.z for co in gown.co))
    stole = [(0.10, h(1.06)), (0.12, h(1.2)), (0.17, h(1.34)), (0.24, h(1.46))]      # down both sides of the chest
    A.line("Chest_Robe", stole, dark, 21)
    A.line("Chest_Robe", stole, "gilt", 19)
    A.line("Chest_Robe", stole, (0.80, 0.75, 0.62), 14)
    for k in range(4):
        s, z = 0.105 + 0.012 * k, h(1.10 + 0.06 * k)
        A.line("Chest_Robe", [(s - 0.022, z), (s, z + 0.045), (s + 0.022, z), (s, z - 0.045), (s - 0.022, z)], (0.13, 0.36, 0.47), 1.6)

    hips = A.profile([(0.20, 0.285, -0.235, 0.290), (0.45, 0.262, -0.212, 0.250), (0.72, 0.236, -0.186, 0.205), (0.84, 0.220, -0.168, 0.180),
                      (0.93, 0.206, -0.154, 0.158), (1.00, 0.186, -0.144, 0.146), (1.07, 0.165, -0.140, 0.136)])
    fall = (1.065, 0.97, 0.84, 0.68, 0.50, 0.33)
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.skirt("Chest_SkirtFront" + sfx, hips, side * 9, side * 92, fall, -0.05, n=6, mat=cloth, trim="gilt", span=(2, 3), fold=0.010)
    A.skirt("Chest_SkirtBack", hips, 88, 272, fall[:-1] + (0.28,), n=10, mat=cloth, trim="gilt", span=(3, 3), fold=0.010)
    split = lambda f, t: {"pelvis": 1 - 0.72 * f, "thigh_l": 0.36 * f * (1 + t), "thigh_r": 0.36 * f * (1 - t)}
    hang = kit["panel"]([Vector((x, -0.166, 1.05)) for x in (-0.05, -0.025, 0.0, 0.025, 0.05)], 0.56, None, 5, split,
                        out=(0, -1, 0), curve=0.045, flare=0.35, point=0.05, folds=0.004)
    A.piece("Chest_Stole", hang, "linen", "gilt", span=(1, 3))
    for t in (0.16, 0.34, 0.52, 0.70):
        A.line("Chest_Stole", [(0.3, t), (0.5, t + 0.07), (0.7, t), (0.5, t - 0.07), (0.3, t)], (0.13, 0.36, 0.47), 2.0)
        A.dots.append(("Chest_Stole", (0.5, t), 2.2, (0.13, 0.36, 0.47)))

    waist = A.profile([(1.02, 0.186, -0.150, 0.146), (1.12, 0.160, -0.146, 0.134)])
    hold = {"pelvis": 0.6, "spine_01": 0.4}
    A.tube("Chest_Sash", waist, [(1.118, 0.014), (1.098, 0.022), (1.050, 0.022), (1.030, 0.016)], hold, trunk, mat=mantle, trim="gilt", n=14,
           mirror=True, span=(2, 1), power=2.3, trim_px=2.0)
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.block("Chest_Vial" + sfx, (side * 0.150, -0.105, 1.040), (side, -1, 0), Z, (0.014, 0.034, 0.026), hold, "aether_crystal", None, sides=6)
    A.line("Chest_Vial", [(0.2, 0.84), (0.8, 0.84)], "brass", 12)
    A.line("Chest_Vial", [(0.2, 0.16), (0.8, 0.16)], "brass", 9)

    # Mantle: yoke, shoulder capes and a standing collar, closed by the clasp.
    yoke = kit["body_patch"](fig, lambda f: (f.tag == "torso" and f.ring in ("armpit", "shoulder")) or (f.tag == "neck" and f.ring == "collar"), 0.023)
    yoke.st = [((co.x + 0.24) / 0.48, (co.z - 1.35) / 0.2) for co in yoke.co]
    yoke.wrap = False
    A.piece("Chest_Mantle", yoke, mantle, None, span=(2, 1))
    collar = A.profile([(1.500, 0.112, -0.072, 0.130), (1.530, 0.090, -0.052, 0.104), (1.600, 0.092, -0.066, 0.108)])
    A.tube("Chest_Collar", collar, [(1.612, 0.040), (1.565, 0.022), (1.520, 0.016), (1.488, 0.030)],
           lambda z: {"neck_01": 0.45, "spine_03": 0.55} if z > 1.54 else {"spine_03": 1.0}, trunk, mat=mantle, trim="gilt", n=12, arc=(34, 326),
           span=(2, 1), power=2.1, trim_px=3.0, lift=lambda a, z: -0.035 * max(0.0, math.cos(math.radians(a))) if z > 1.6 else 0.0)
    pin = {"spine_03": 1.0}
    A.block("Chest_Clasp", (0, -0.148, 1.425), (0, -1, 0.25), Z, (0.042, 0.042, 0.016), pin, "brass", None, taper=0.82, sides=10)
    A.dots += [("Chest_Clasp", (0.5, 0.5), 15.0, (0.10, 0.06, 0.03))]
    A.dots += [("Chest_Clasp", (0.5 + 0.41 * math.cos(math.tau * k / 6), 0.5 + 0.41 * math.sin(math.tau * k / 6)), 1.6, dark) for k in range(6)]
    A.block("Chest_Crystal", (0, -0.163, 1.429), (0, -1, 0.25), Z, (0.021, 0.027, 0.016), pin, "aether_crystal", None, taper=0.45, sides=6)
    for gem in ("Helmet_Gem", "Chest_Crystal"):
        A.line(gem, [(0.32, 0.42), (0.52, 0.7)], (0.95, 1.0, 1.0), 4)

    for side, sfx in ((1, "_l"), (-1, "_r")):
        out = X * side
        leg = A.limb(side, "z", ["thigh_top", "thigh", "knee_pre", "knee", "knee_post", "calf", "shin", "ankle"])
        arm = A.limb(side, "x", ["deltoid", "bicep", "elbow_pre", "elbow", "elbow_post", "forearm", "wrist"])
        down, across = (-Y, out), (Z, Y)
        calf, upper, lower = "calf" + sfx, "upperarm" + sfx, "lowerarm" + sfx
        cape = kit["dome"](Vector((side * 0.205, 0.062, 1.438)), Vector((side * 0.55, 0, 1)), (-Y if side > 0 else Y), (0.124, 0.152, 0.152),
                           lambda az: 92 + 12 * math.cos(math.radians(az)), lambda f: {"clavicle" + sfx: 0.6 - 0.35 * f, upper: 0.4 + 0.35 * f}, n=12, rows=3)
        A.tops["Chest_Cape"] = 0.7
        A.plain.add("Chest_Cape")
        A.piece("Chest_Cape" + sfx, cape, mantle, "gilt", span=(2, 1), trim_px=2.8)
        A.tube("Chest_Sleeve" + sfx, arm, [(0.262, 0.018), (0.380, 0.018), (0.440, 0.022), (0.500, 0.026), (0.580, 0.036), (0.690, 0.066)],
               lambda p: {upper: 1.0} if p < 0.4 else {upper: 0.6, lower: 0.4} if p < 0.46 else {upper: 0.2, lower: 0.8} if p < 0.55 else {lower: 1.0},
               across, mat=cloth, trim="gilt", n=10, span=(2, 2), trim_px=3.2)

        # ---- Gloves: linen wound from the forearm over the palm, fingers bare.
        A.tube("Gloves_Wrap" + sfx, arm, [(0.560, 0.005), (0.640, 0.006), (0.735, 0.007)], {lower: 1.0}, across, mat="linen", trim=None, n=8, span=(1, 1))
        palm = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "hand" + sfx and abs(f.c.x) < 0.868, 0.005)
        palm.st = [(0.5 + (co.y - 0.06) / 0.13 * 0.48, (abs(co.x) - 0.72) / 0.16) for co in palm.co]
        palm.wrap = False
        A.piece("Gloves_Palm" + sfx, palm, "linen", None, span=(1, 1))
        for k in range(5):
            A.line("Gloves_Wrap", [(0.0, 0.02 + 0.2 * k), (1.0, 0.2 + 0.2 * k)], (0.24, 0.19, 0.14), 1.8)
            A.line("Gloves_Palm", [(0.0, 0.02 + 0.2 * k), (1.0, 0.2 + 0.2 * k)], (0.24, 0.19, 0.14), 1.8)

        # ---- Boots: soft pointed shoes and wound shins.
        A.tube("Boots_Wrap" + sfx, leg, [(0.440, 0.007), (0.400, 0.008), (0.245, 0.009), (0.115, 0.010)], {calf: 1.0}, down, mat="linen", trim=None,
               n=8, span=(1, 2))
        for k in range(9):
            A.line("Boots_Wrap", [(0.0, -0.06 + 0.12 * k), (1.0, 0.06 + 0.12 * k)], (0.24, 0.19, 0.14), 1.8)
        shoe = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "foot" + sfx, 0.009)
        for i, co in enumerate(shoe.co):
            co.z = max(co.z, 0.0)
            toe = max(0.0, (-0.10 - co.y) / 0.11)
            co.y -= 0.025 * toe
            co.z += 0.022 * toe ** 2
            u = (co.x - side * 0.098) * side
            low = max(0.0, 0.055 - co.z)
            shoe.st[i] = (0.5 + (u + math.copysign(low, u)) / 0.24, (0.12 - co.y) / 0.36)
        shoe.wrap = False
        A.piece("Boots_Slipper" + sfx, shoe, mantle, "gilt", span=(1, 2))
        A.line("Boots_Slipper", [(0.5, 0.95), (0.5, 0.5)], "gilt", 2.2)
        A.line("Boots_Slipper", [(0.1, 0.38), (0.5, 0.52), (0.9, 0.38)], "gilt", 2.6)
    A.finish()
    return A


def brigandine():
    """Ranger's Cap, Brigandine, Mitts, Greaves: small plates riveted inside a cloth vest, over mail, with
    splinted leather on the limbs and steel bands on the flying cap."""
    kit["PLATE"]["steel"] = (0.5, 0.0, 0.12)     # munition steel, duller than the plate set's
    A = ArmourSet("Brigandine")
    fig, trunk = A.fig, (-Y, X)
    cloth, tan, dark, brass = "wool_green", "leather_tan", (0.05, 0.03, 0.025), (0.95, 0.8, 0.42)
    supple(A)

    # ---- Helmet: the flying cap under a steel brow band and a comb over the crown.
    band, turn, skull = flying_cap(A)
    A.wrapped("Helmet_Brow", skull, [[band(az, dz) for az in turn] for dz in (0.034, 0.012)], (0.024, 0.027), "steel", "brass", closed=True,
              weights={"Head": 1.0}, span=(2, 1), trim_px=1.4)
    A.rivets("Helmet_Brow", [((k + 0.5) / 12, 0.5) for k in range(12)], 1.5)
    over = [math.radians(a) for a in (-62, -44, -26, -8, 10, 30, 50, 72)]
    crown = Vector((0, -0.012, 1.672))
    for name, flat in (("Helmet_Comb", False), ("Helmet_Bar", True)):
        rows = []
        for w in (-0.017, 0.017):
            step = Y * w if flat else X * w
            rows.append([(crown + step + (X if flat else Y) * math.sin(a) * 0.4 + Z * math.cos(a) * 0.4, crown + step) for a in over])
        A.wrapped(name, skull, rows, (0.025, 0.025), "steel", "brass", weights={"Head": 1.0}, span=(1, 1), trim_px=1.4)

    # ---- Chest: cloth over plates. Each seam is a plate's edge, each cluster of rivets holds it.
    h = A.bodice("Chest_Brigandine", cloth, tan)
    rows = [1.03 + 0.062 * k for k in range(7)]
    for k, z in enumerate(rows):
        A.line("Chest_Brigandine", [(0.0, h(z) - 0.03), (1.0, h(z) - 0.03)], (0.03, 0.04, 0.03), 1.6)
        A.rivets("Chest_Brigandine", [(0.13 + 0.115 * i + (0.0575 if k % 2 else 0.0) + d, h(z)) for i in range(8) for d in (-0.018, 0.018)
                                      if 0.13 + 0.115 * i + 0.06 < 0.99], 1.25)
    A.line("Chest_Brigandine", [(0.05, 0.0), (0.05, h(1.47))], dark, 11)       # leather down the front opening
    A.line("Chest_Brigandine", [(0.05, 0.0), (0.05, h(1.47))], tan, 8.5)
    for z in (1.10, 1.20, 1.30, 1.40):
        A.line("Chest_Brigandine", [(0.0, h(z)), (0.10, h(z))], dark, 8)
        A.line("Chest_Brigandine", [(0.0, h(z)), (0.10, h(z))], "boot_leather", 5.5)
        A.rivets("Chest_Brigandine", [(0.085, h(z))], 2.6)

    neck = A.profile([(1.468, 0.158, -0.142, 0.182), (1.500, 0.118, -0.100, 0.150), (1.535, 0.092, -0.064, 0.112), (1.572, 0.088, -0.062, 0.100)])
    A.tube("Chest_MailCollar", neck, [(1.572, 0.004), (1.535, 0.006), (1.500, 0.012), (1.462, 0.014)],
           lambda z: {"neck_01": 0.5, "spine_03": 0.5} if z > 1.52 else {"spine_03": 1.0}, trunk, mat="mail", trim=None, n=14, mirror=True, span=(2, 1), power=2.2)

    A.woven |= {"Chest_MailCollar", "Chest_MailSleeve"}
    hips = A.profile([(0.66, 0.238, -0.184, 0.200), (0.76, 0.226, -0.172, 0.186), (0.84, 0.214, -0.162, 0.172),
                      (0.93, 0.200, -0.150, 0.154), (1.00, 0.182, -0.142, 0.144), (1.07, 0.163, -0.139, 0.135)])
    wide = lambda z: (lambda c, f, b, s: (c, f + 0.014, b + 0.014, s + 0.014))(*hips(z))
    A.skirt("Chest_MailFront", hips, -88, 88, (0.98, 0.90, 0.80, 0.70), n=10, mat="mail", trim=None, span=(2, 1), fold=0.003)
    A.skirt("Chest_MailBack", hips, 88, 272, (0.98, 0.90, 0.80, 0.70), n=10, mat="mail", trim=None, span=(2, 1), fold=0.003)
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.skirt("Chest_FauldFront" + sfx, wide, side * 5, side * 84, (1.065, 0.98, 0.89, 0.80), 0.0, n=4, mat=cloth, trim=tan, span=(2, 2), fold=0.0)
        A.skirt("Chest_FauldBack" + sfx, wide, side * 92, side * 176, (1.065, 0.98, 0.89, 0.80), 0.0, n=4, mat=cloth, trim=tan, span=(2, 2), fold=0.0)
    for name in ("Chest_FauldFront", "Chest_FauldBack"):
        for k in range(3):
            A.line(name, [(0.0, 0.10 + 0.27 * k), (1.0, 0.10 + 0.27 * k)], (0.03, 0.04, 0.03), 1.6)
            A.rivets(name, [(0.12 + 0.19 * i + d, 0.20 + 0.27 * k) for i in range(5) for d in (-0.022, 0.022)], 1.35)

    belt = A.profile([(1.02, 0.186, -0.146, 0.146), (1.11, 0.162, -0.142, 0.134)])
    hold = {"pelvis": 0.6, "spine_01": 0.4}
    A.tube("Chest_Belt", belt, [(1.093, 0.016), (1.070, 0.022), (1.042, 0.020)], hold, trunk, mat="boot_leather", trim=None, n=14, mirror=True,
           span=(2, 1), power=2.3)
    A.rivets("Chest_Belt", [(0.18 + 0.1 * k, 0.5) for k in range(9)], 1.7)
    A.block("Chest_Buckle", (0, -0.162, 1.068), -Y, Z, (0.034, 0.030, 0.012), hold, "steel", None, taper=0.88)
    A.dots.append(("Chest_Buckle", (0.5, 0.5), 9.0, dark))
    A.line("Chest_Buckle", [(0.5, 0.5), (0.82, 0.5)], (0.85, 0.87, 0.9), 2.5)
    A.block("Chest_Pouch", (0.168, 0.075, 1.025), (1, 0.5, 0), Z, (0.048, 0.046, 0.042), hold, tan, None)
    A.line("Chest_Pouch", [(0.12, 0.52), (0.5, 0.40), (0.88, 0.52)], dark, 2.2)
    A.rivets("Chest_Pouch", [(0.5, 0.43)], 2.0)

    def splints(piece, places, t0, t1, width):
        """Steel strips riveted lengthwise to leather."""
        for s in places:
            A.line(piece, [(s, t0), (s, t1)], dark, width + 3)
            A.line(piece, [(s, t0), (s, t1)], (0.36, 0.38, 0.43), width)
            A.line(piece, [(s - 0.012, t0 + 0.01), (s - 0.012, t1 - 0.01)], (0.68, 0.70, 0.75), width * 0.35)
            A.rivets(piece, [(s, t0 + 0.05), (s, t1 - 0.05)], 1.6, brass)

    for side, sfx in ((1, "_l"), (-1, "_r")):
        out = X * side
        leg = A.limb(side, "z", ["thigh_top", "thigh", "knee_pre", "knee", "knee_post", "calf", "shin", "ankle"])
        arm = A.limb(side, "x", ["deltoid", "bicep", "elbow_pre", "elbow", "elbow_post", "forearm", "wrist"])
        hand = A.limb(side, "x", ["wrist", "palm", "knuckles", "fingers", "fingertips"])
        down, across = (-Y, out), (Z, Y)
        thigh, calf, upper, lower = "thigh" + sfx, "calf" + sfx, "upperarm" + sfx, "lowerarm" + sfx
        A.tube("Chest_MailSleeve" + sfx, arm, [(0.255, 0.020), (0.330, 0.020), (0.412, 0.026)], {upper: 1.0}, across, mat="mail", trim=None, n=10,
               span=(2, 1))
        cop = kit["dome"](Vector((side * 0.210, 0.062, 1.440)), Vector((side * 0.52, 0, 1)), (-Y if side > 0 else Y), (0.114, 0.132, 0.124),
                          lambda az: 82 + 10 * math.cos(math.radians(az)), lambda f: {"clavicle" + sfx: 0.6 - 0.3 * f, upper: 0.4 + 0.3 * f}, n=12, rows=3)
        A.wraps.append("Chest_Spaulder")
        A.tops["Chest_Spaulder"] = 0.7
        A.plain.add("Chest_Spaulder")
        A.piece("Chest_Spaulder" + sfx, cop, "steel", "brass", span=(2, 1), trim_px=2.2)

        # ---- Gloves: splinted bracers and leather mitts with a riveted back.
        A.tube("Gloves_Bracer" + sfx, arm, [(0.540, 0.022), (0.560, 0.018), (0.650, 0.015), (0.730, 0.013), (0.750, 0.017)], {lower: 1.0}, across,
               mat="leather", trim=tan, n=10, span=(2, 2))
        mitt = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "hand" + sfx, 0.006)
        mitt.st = [(0.5 + (co.y - 0.06) / 0.13 * 0.48, (abs(co.x) - 0.72) / 0.27) for co in mitt.co]
        mitt.wrap = False
        A.piece("Gloves_Mitt" + sfx, mitt, "leather", None, span=(1, 1))
        A.tube("Gloves_Back" + sfx, hand, [(0.742, 0.014), (0.800, 0.012), (0.866, 0.014)], {"hand" + sfx: 1.0}, across, mat="steel", trim="brass", n=6,
               arc=(-88, 88), span=(1, 1), power=2.6, trim_px=1.8)
        A.rivets("Gloves_Back", [(s, 0.25) for s in (0.25, 0.5, 0.75)], 1.8)

        # ---- Boots: knee cops, splinted greaves, plain leather shoes with a strap.
        A.tube("Boots_Knee" + sfx, leg, [(0.590, 0.016), (0.560, 0.027), (0.530, 0.033), (0.500, 0.027), (0.470, 0.018)],
               lambda z: {thigh: 0.5, calf: 0.5} if 0.49 <= z <= 0.57 else ({thigh: 0.8, calf: 0.2} if z > 0.57 else {thigh: 0.15, calf: 0.85}),
               down, mat="steel", trim="brass", n=10, span=(2, 1), keel=0.010, trim_px=2.0)
        A.tube("Boots_Greave" + sfx, leg, [(0.490, 0.013), (0.400, 0.014), (0.245, 0.016), (0.140, 0.017), (0.100, 0.024)], {calf: 1.0}, down,
               mat="leather", trim=tan, n=10, span=(2, 2))
        shoe = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "foot" + sfx, 0.012)
        for i, co in enumerate(shoe.co):
            co.z = max(co.z, 0.0)
            u = (co.x - side * 0.098) * side
            low = max(0.0, 0.055 - co.z)
            shoe.st[i] = (0.5 + (u + math.copysign(low, u)) / 0.24, (0.12 - co.y) / 0.36)
        shoe.wrap = False
        A.piece("Boots_Shoe" + sfx, shoe, "boot_leather", None, span=(1, 2))
    ring = [k / 8 for k in range(8)]
    splints("Gloves_Bracer", [s + 1 / 16 for s in ring], 0.16, 0.88, 6)
    splints("Boots_Greave", [0.0625 + s for s in ring], 0.12, 0.88, 7)
    for piece, t in (("Gloves_Bracer", 0.52), ("Boots_Greave", 0.36), ("Boots_Greave", 0.68), ("Boots_Shoe", 0.42)):
        A.line(piece, [(0.0, t), (1.0, t)], dark, 7)
        A.line(piece, [(0.0, t), (1.0, t)], tan, 4.5)
    A.finish()
    return A


def runic():
    """Runic Helm, Runic Plate, Vambraces, Runic Sabatons: dark plate cut with lit runes over a robe's skirts,
    a barbute, and an Aether core in the breastplate."""
    kit["PLATE"]["steel"] = (0.46, 0.0, 0.12)
    chrome = kit["PAINTERS"]["plate"]
    kit["PAINTERS"]["plate"] = lambda *a: chrome(*a) * np.array((0.74, 0.90, 1.16), np.float32)     # blued steel
    A = ArmourSet("Runic")
    A.lip = (0.42, 0.50, 0.60)
    fig, trunk = A.fig, (-Y, X)
    lit, dark, cloth = (0.30, 0.85, 1.0), (0.012, 0.014, 0.022), "wool_green"

    # ---- Helmet: a barbute. One T-shaped opening, long cheeks, a low comb.
    helm = A.profile([(1.832, 0.050, -0.066, 0.058), (1.812, 0.080, -0.102, 0.090), (1.765, 0.102, -0.131, 0.114), (1.690, 0.110, -0.143, 0.122),
                      (1.600, 0.107, -0.140, 0.118), (1.520, 0.100, -0.122, 0.116)])
    heights = [1.832, 1.812, 1.765, 1.690, 1.600, 1.520]
    A.tube("Helmet_Barbute", helm, [(z, 0) for z in heights], {"Head": 1.0}, trunk, n=16, mirror=True, cap=0.012, keel=0.012, span=(3, 3), power=2.3,
           lift=lambda a, z: (-0.030 * max(0.0, math.cos(math.radians(a))) ** 2 if z < 1.53 else 0.0))
    hz = lambda z: (z - 1.520) / (1.832 - 1.520) * 0.90
    eye = hz(1.672)
    for colour, slit, nose in (("brass", 17, 25), (dark, 11, 18)):
        A.line("Helmet_Barbute", [(0.05, eye), (0.27, eye + 0.012)], colour, slit)
        A.line("Helmet_Barbute", [(0.0, eye), (0.0, 0.0)], colour, nose)
    A.line("Helmet_Barbute", [(0.0, eye), (0.27, eye)], dark, 9)
    A.line("Helmet_Barbute", [(0.13, eye + 0.004), (0.18, eye + 0.008)], lit, 2.6)      # a glint of eyes
    A.line("Helmet_Barbute", [(0.0, hz(1.742)), (1.0, hz(1.742))], "brass", 3)
    for k in range(6):
        A.rune("Helmet_Barbute", k, 0.10 + 0.155 * k, hz(1.768), 0.05, 0.085, lit)
    A.groove("Helmet_Barbute", [(0.46, hz(1.735)), (0.42, 0.0)], 1.8)
    A.rivets("Helmet_Barbute", [(0.52, hz(1.55 + 0.05 * k)) for k in range(4)], 1.6)

    # ---- Chest: breastplate round a crystal core, gorget, short fauld over cloth skirts.
    yoke = kit["body_patch"](fig, lambda f: (f.tag == "torso" and f.ring in ("armpit", "shoulder")) or (f.tag == "neck" and f.ring == "collar"), 0.007)
    yoke.st = [((co.x + 0.2) / 0.4, (co.z - 1.35) / 0.2) for co in yoke.co]
    yoke.wrap = False
    A.piece("Chest_MailYoke", yoke, "mail", None)
    chest = A.profile([(1.085, 0.140, -0.142, 0.118), (1.130, 0.137, -0.150, 0.114), (1.220, 0.153, -0.174, 0.150),
                       (1.300, 0.172, -0.190, 0.186), (1.380, 0.186, -0.184, 0.194), (1.440, 0.174, -0.156, 0.190),
                       (1.490, 0.138, -0.112, 0.172), (1.522, 0.106, -0.078, 0.140)])
    spine = lambda z: {"spine_03": 1.0} if z > 1.35 else {"spine_02": 0.55, "spine_03": 0.45} if z > 1.25 else {"spine_02": 0.7, "spine_03": 0.3} if z > 1.12 else {"spine_01": 0.6, "spine_02": 0.4}
    A.tube("Chest_RunePlate", chest, [(1.522, 0), (1.490, 0), (1.440, 0), (1.380, 0), (1.300, 0), (1.220, 0), (1.130, 0), (1.085, 0.006)],
           spine, trunk, n=16, mirror=True, keel=0.008, span=(3, 3), power=2.35)
    plate_ = "Chest_RunePlate"
    A.groove(plate_, [(0.0, 0.36), (0.14, 0.44), (0.24, 0.62), (0.44, 0.78)], 2.4)
    A.groove(plate_, [(0.0, 0.18), (0.20, 0.27), (0.46, 0.34)], 2.4)
    A.groove(plate_, [(0.5, 0.0), (0.5, 0.86)], 2.4)
    for colour, width in (((0.10, 0.30, 0.38), 5.5), (lit, 2.2)):      # channels running from the core
        A.line(plate_, [(0.07, 0.62), (0.20, 0.72), (0.34, 0.72)], colour, width)
        A.line(plate_, [(0.05, 0.48), (0.05, 0.10)], colour, width)
        A.line(plate_, [(1.0, 0.18), (1.0, 0.78)], colour, width)
    for k, (s, t_) in enumerate([(0.13, 0.29), (0.23, 0.36), (0.34, 0.44), (0.62, 0.62), (0.75, 0.66), (0.88, 0.62), (0.88, 0.40), (0.75, 0.36), (0.62, 0.30)]):
        A.rune(plate_, k, s, t_, 0.055, 0.085, lit)
    pin = {"spine_03": 1.0}
    A.block("Chest_CoreRim", (0, -0.192, 1.352), (0, -1, 0.08), Z, (0.050, 0.050, 0.018), pin, "brass", None, taper=0.84, sides=10)
    A.dots.append(("Chest_CoreRim", (0.5, 0.5), 17.0, dark))
    A.block("Chest_Core", (0, -0.206, 1.354), (0, -1, 0.08), Z, (0.029, 0.033, 0.018), pin, "aether_crystal", None, taper=0.5, sides=6)
    A.line("Chest_Core", [(0.32, 0.42), (0.52, 0.7)], (0.95, 1.0, 1.0), 4)

    collar = A.profile([(1.468, 0.160, -0.144, 0.184), (1.500, 0.124, -0.110, 0.160), (1.530, 0.102, -0.084, 0.124), (1.572, 0.100, -0.082, 0.114)])
    A.tube("Chest_Gorget", collar, [(1.572, 0.010), (1.530, 0.004), (1.528, 0.012, "step"), (1.500, 0.012), (1.468, 0.012)],
           lambda z: {"neck_01": 0.55, "spine_03": 0.45} if z > 1.529 else pin, trunk, n=14, mirror=True, span=(2, 1), power=2.2)

    hips = A.profile([(0.35, 0.268, -0.222, 0.262), (0.60, 0.245, -0.198, 0.225), (0.84, 0.216, -0.166, 0.176),
                      (0.93, 0.202, -0.152, 0.156), (1.00, 0.184, -0.143, 0.145), (1.07, 0.164, -0.140, 0.136)])
    A.tube("Chest_Fauld", A.profile([(0.920, 0.196, -0.146, 0.146), (1.000, 0.180, -0.142, 0.140), (1.100, 0.143, -0.146, 0.122)]),
           [(1.100, 0.004), (1.045, 0.012), (1.043, 0.003, "step"), (0.985, 0.014), (0.983, 0.005, "step"), (0.920, 0.018)],
           lambda z: {"pelvis": 0.75, "spine_01": 0.25} if z > 1.04 else {"pelvis": 1.0}, trunk, n=14, mirror=True, span=(2, 2), power=2.3,
           lift=lambda a, z: -0.035 * max(0.0, 1 - abs(a) / 45) if z < 0.93 else 0.0)
    for k in range(6):
        A.rune("Chest_Fauld", k + 2, 0.08 + 0.168 * k, 0.17, 0.055, 0.15, lit)
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.skirt("Chest_SkirtFront" + sfx, hips, side * 4, side * 90, (0.99, 0.88, 0.76, 0.62, 0.50), -0.05, n=5, mat=cloth, trim="gilt", span=(2, 2), fold=0.009)
    A.skirt("Chest_SkirtBack", hips, 88, 272, (0.99, 0.88, 0.76, 0.60, 0.44), n=8, mat=cloth, trim="gilt", span=(3, 2), fold=0.009)

    for side, sfx in ((1, "_l"), (-1, "_r")):
        out = X * side
        leg = A.limb(side, "z", ["thigh_top", "thigh", "knee_pre", "knee", "knee_post", "calf", "shin", "ankle"])
        arm = A.limb(side, "x", ["deltoid", "bicep", "elbow_pre", "elbow", "elbow_post", "forearm", "wrist"])
        hand = A.limb(side, "x", ["wrist", "palm", "knuckles", "fingers", "fingertips"])
        down, across = (-Y, out), (Z, Y)
        thigh, calf, upper, lower = "thigh" + sfx, "calf" + sfx, "upperarm" + sfx, "lowerarm" + sfx
        hold = lambda f, sfx=sfx, upper=upper: {"clavicle" + sfx: 0.5 - 0.25 * f, upper: 0.5 + 0.25 * f}
        # Two stacked shoulder plates, the upper one with a rune on its face.
        for name, grow, reach in (("Chest_PauldronLow", 0.0, 96), ("Chest_Pauldron", 0.016, 66)):
            cop = kit["dome"](Vector((side * 0.205, 0.062, 1.445)), Vector((side * 0.55, 0, 1)), (-Y if side > 0 else Y),
                              (0.122 + grow * 1.4, 0.140 + grow, 0.128 + grow), lambda az, reach=reach: reach + 10 * math.cos(math.radians(az)), hold, n=12, rows=3)
            A.wraps.append(name)
            A.tops[name] = 0.64
            A.plain.add(name)
            A.piece(name + sfx, cop, "steel", "brass", thick=0.005 if grow else 0.0, span=(2, 1))
        for k in range(5):
            A.rune("Chest_PauldronLow", k, 0.1 + 0.2 * k, 0.24, 0.05, 0.22, lit)
        sigil = Vector((side * 0.70, -0.10, 0.70)).normalized()
        A.block("Chest_Sigil" + sfx, Vector((side * 0.205, 0.062, 1.445)) + sigil * 0.140, sigil, Z, (0.021, 0.029, 0.014), hold(0.3), "aether_crystal", None, taper=0.5, sides=6)
        A.tube("Chest_Rerebrace" + sfx, arm, [(0.290, 0.026), (0.350, 0.030), (0.352, 0.018, "step"), (0.408, 0.018)], {upper: 1.0}, across, n=10)
        A.tube("Chest_Couter" + sfx, arm, [(0.398, 0.014), (0.430, 0.026), (0.466, 0.036), (0.500, 0.026), (0.535, 0.014)],
               lambda p: {upper: 0.5, lower: 0.5} if 0.43 <= p <= 0.5 else ({upper: 0.8, lower: 0.2} if p < 0.43 else {upper: 0.2, lower: 0.8}), across, n=10)

        # ---- Gloves: a closed vambrace with a line of runes, plated backs, dark leather fingers.
        A.tube("Gloves_Vambrace" + sfx, arm, [(0.540, 0.030), (0.556, 0.026), (0.645, 0.020), (0.725, 0.014), (0.745, 0.020)], {lower: 1.0}, across, n=10,
               span=(2, 2), keel=0.008)
        for s in (0.38, 0.62):
            A.groove("Gloves_Vambrace", [(s, 0.0), (s, 1.0)], 2.0)
        for k in range(4):
            A.rune("Gloves_Vambrace", k + 1, 0.5, 0.17 + 0.22 * k, 0.09, 0.14, lit)
        glove = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "hand" + sfx, 0.004)
        glove.st = [(0.5 + (co.y - 0.06) / 0.13 * 0.48, (abs(co.x) - 0.72) / 0.27) for co in glove.co]
        glove.wrap = False
        A.piece("Gloves_Hand" + sfx, glove, "boot_leather", None)
        A.tube("Gloves_Back" + sfx, hand, [(0.738, 0.015), (0.800, 0.012), (0.802, 0.008, "step"), (0.868, 0.014)], {"hand" + sfx: 1.0}, across, n=6,
               arc=(-92, 92), power=2.6, trim_px=1.8)

        # ---- Boots: knee cop, runed greave, pointed sabaton.
        A.tube("Boots_Poleyn" + sfx, leg, [(0.602, 0.018), (0.566, 0.029), (0.531, 0.038), (0.497, 0.029), (0.462, 0.018)],
               lambda z: {thigh: 0.5, calf: 0.5} if 0.49 <= z <= 0.57 else ({thigh: 0.8, calf: 0.2} if z > 0.57 else {thigh: 0.15, calf: 0.85}),
               down, n=10, span=(2, 1), keel=0.016)
        A.tube("Boots_Greave" + sfx, leg, [(0.500, 0.014), (0.410, 0.018), (0.245, 0.018), (0.130, 0.020), (0.098, 0.028)], {calf: 1.0}, down, n=10,
               span=(2, 2), keel=0.012)
        for s in (0.36, 0.64):
            A.groove("Boots_Greave", [(s, 0.0), (s, 1.0)], 2.0)
        for k in range(4):
            A.rune("Boots_Greave", k + 3, 0.5, 0.18 + 0.21 * k, 0.09, 0.13, lit)
        shoe = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "foot" + sfx and f.ring != "sole", 0.013)
        for i, co in enumerate(shoe.co):
            co.z = max(co.z, 0.002)
            co.y -= 0.022 * max(0.0, (-0.09 - co.y) / 0.12) * max(0.0, 1 - abs(co.x - side * 0.098) / 0.05)
            u = (co.x - side * 0.098) * side
            low = max(0.0, 0.055 - co.z)
            shoe.st[i] = (0.5 + (u + math.copysign(low, u)) / 0.22, (0.12 - co.y) / 0.36)
        shoe.wrap = False
        A.piece("Boots_Sabaton" + sfx, shoe, "steel", "brass", span=(1, 2))
        for k in range(5):
            A.groove("Boots_Sabaton", [(0.0, 0.28 + 0.12 * k), (0.5, 0.34 + 0.12 * k), (1.0, 0.28 + 0.12 * k)], 1.8)
    A.finish()
    return A


def shroud():
    """Cowl, Shroud, Shadow Grips, Shadow Striders: a deep hood and face wrap, a ragged cloak over bound leather,
    violet Aether at the belt and wrists."""
    kit["MATERIALS"]["wool_dusk"] = ((0.125, 0.105, 0.165), 0.95, 0.0)
    kit["MATERIALS"]["leather_night"] = ((0.105, 0.085, 0.095), 0.8, 0.0)
    A = ArmourSet("Shroud")
    supple(A)
    fig, trunk = A.fig, (-Y, X)
    cloth, dusk, night, strap = "wool_green", "wool_dusk", "leather_night", "boot_leather"
    dark, silver = (0.02, 0.018, 0.03), (0.66, 0.67, 0.74)
    tear = lambda k: 0.030 * (k % 2) + 0.016 * (k % 3)

    # ---- Helmet: the hood hangs past the brow, a wrap in the character's cloth covers nose and mouth.
    hood = kit["hood"](fig, depth=1.0, size=1.04, peak=0.035)
    for co in hood.co:
        co.y -= 0.018 * max(0.0, min(1.0, (-0.02 - co.y) / 0.08))
    A.piece("Helmet_Hood", hood, dusk, "tarnished", span=(3, 2), trim_px=2.2)
    skull = A.skin("head")
    face = lambda az, z: (Vector((math.sin(math.radians(az)) * 0.4, -0.012 - math.cos(math.radians(az)) * 0.4, z)), Vector((0, -0.012, z)))
    turn = (-100, -72, -48, -28, -11, 0, 11, 28, 48, 72, 100)
    A.wrapped("Helmet_Mask", skull, [[face(az, z + 0.012 * math.cos(math.radians(az))) for az in turn] for z in (1.640, 1.622, 1.600, 1.578)],
              (0.015, 0.021, 0.017, 0.012), cloth, None, weights={"Head": 1.0}, span=(2, 1))

    # ---- Chest: a dark tunic crossed with straps, a cape and long torn cloak over it.
    h = A.bodice("Chest_Tunic", night, None)
    for a, b in (((0.0, h(1.36)), (0.40, h(1.12))), ((0.0, h(1.24)), (0.40, h(1.02))), ((0.0, h(1.12)), (0.34, h(1.32)))):
        A.line("Chest_Tunic", [a, b], dark, 9)
        A.line("Chest_Tunic", [a, b], strap, 6.5)
        A.rivets("Chest_Tunic", [(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f) for f in (0.3, 0.6, 0.9)], 1.5, silver)
    A.seam("Chest_Tunic", [(0.5, 0.0), (0.5, h(1.38))])
    A.seam("Chest_Tunic", [(0.75, 0.0), (0.70, h(1.40))])

    hips = A.profile([(0.40, 0.270, -0.215, 0.255), (0.60, 0.246, -0.196, 0.222), (0.72, 0.232, -0.182, 0.200), (0.84, 0.216, -0.166, 0.176),
                      (0.93, 0.202, -0.152, 0.156), (1.00, 0.184, -0.143, 0.145), (1.07, 0.164, -0.140, 0.136)])
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.skirt("Chest_RagFront" + sfx, hips, side * 16, side * 72, (1.065, 0.96, 0.84, 0.72), 0.16, n=5, mat=night, trim=None, span=(2, 2), fold=0.009)
        A.skirt("Chest_RagSide" + sfx, hips, side * 74, side * 128, (1.065, 0.94, 0.80, 0.66), -0.14, n=5, mat=night, trim=None, span=(2, 2), fold=0.009)
    split = lambda f, t: {"pelvis": 1 - 0.72 * f, "thigh_l": 0.36 * f * (1 + t), "thigh_r": 0.36 * f * (1 - t)}
    sash = kit["panel"]([Vector((x, -0.158, 1.05)) for x in (-0.046, -0.023, 0.0, 0.023, 0.046)], 0.46, None, 4, split,
                        out=(0, -1, 0), curve=0.035, flare=0.25, point=0.04, folds=0.006, hem=0.035)
    A.piece("Chest_SashTail", sash, cloth, None, span=(1, 2))
    waist = A.profile([(1.02, 0.186, -0.146, 0.146), (1.12, 0.160, -0.142, 0.134)])
    hold = {"pelvis": 0.6, "spine_01": 0.4}
    A.tube("Chest_Sash", waist, [(1.118, 0.012), (1.090, 0.019), (1.050, 0.020), (1.030, 0.012)], hold, trunk, mat=cloth, trim=None, n=14, mirror=True,
           span=(2, 1), power=2.3)
    A.tube("Chest_Belt", waist, [(1.082, 0.024), (1.058, 0.025)], hold, trunk, mat=strap, trim=None, n=14, mirror=True, span=(2, 1), power=2.3,
           lift=lambda a, z: -0.020 * math.sin(math.radians(a)))
    A.rivets("Chest_Belt", [(0.08 + 0.1 * k, 0.5) for k in range(10)], 1.6, silver)
    for side, sfx in ((1, "_l"), (-1, "_r")):
        A.block("Chest_Vial" + sfx, (side * 0.146, -0.108, 1.040), (side, -1, 0), Z, (0.013, 0.032, 0.024), hold, "aether_violet", None, sides=6)
    A.line("Chest_Vial", [(0.2, 0.84), (0.8, 0.84)], "tarnished", 12)
    A.line("Chest_Vial", [(0.2, 0.16), (0.8, 0.16)], "tarnished", 9)

    neck = A.profile([(1.470, 0.150, -0.118, 0.176), (1.500, 0.116, -0.086, 0.146), (1.535, 0.088, -0.056, 0.108), (1.580, 0.082, -0.056, 0.092)])
    A.tube("Chest_Wrap", neck, [(1.576, 0.004), (1.562, 0.020), (1.536, 0.028), (1.534, 0.020, "step"), (1.504, 0.030), (1.462, 0.030)],
           lambda z: {"neck_01": 0.55, "spine_03": 0.45} if z > 1.55 else {"neck_01": 0.15, "spine_03": 0.85}, trunk, mat=dusk, trim=None, n=14, span=(2, 1),
           power=2.1, lift=lambda a, z: -0.050 * max(0.0, math.cos(math.radians(a))) ** 2 if z < 1.47 else 0.0)

    yoke = kit["body_patch"](fig, lambda f: (f.tag == "torso" and f.ring in ("armpit", "shoulder")) or (f.tag == "neck" and f.ring == "collar"), 0.024)
    yoke.st = [((co.x + 0.24) / 0.48, (co.z - 1.35) / 0.2) for co in yoke.co]
    yoke.wrap = False
    A.piece("Chest_Yoke", yoke, dusk, None, span=(2, 1))

    hang_cloak(A, "Chest_Cloak", dusk, tear=tear)
    for k in range(5):     # frayed threads above the hem
        A.line("Chest_Cloak", [(0.12 + 0.19 * k, 0.03), (0.14 + 0.18 * k, 0.16 + 0.03 * (k % 3))], dark, 1.6)

    for side, sfx in ((1, "_l"), (-1, "_r")):
        out = X * side
        leg = A.limb(side, "z", ["thigh_top", "thigh", "knee_pre", "knee", "knee_post", "calf", "shin", "ankle"])
        arm = A.limb(side, "x", ["deltoid", "bicep", "elbow_pre", "elbow", "elbow_post", "forearm", "wrist"])
        down, across = (-Y, out), (Z, Y)
        thigh, calf, upper, lower = "thigh" + sfx, "calf" + sfx, "upperarm" + sfx, "lowerarm" + sfx
        cape = kit["dome"](Vector((side * 0.200, 0.066, 1.438)), Vector((side * 0.48, 0, 1)), (-Y if side > 0 else Y), (0.118, 0.150, 0.150),
                           lambda az: 98 + 10 * math.sin(math.radians(az * 5)), lambda f: {"clavicle" + sfx: 0.65 - 0.35 * f, upper: 0.35 + 0.35 * f}, n=12, rows=3)
        A.tops["Chest_Cape"] = 0.64
        A.plain.add("Chest_Cape")
        A.piece("Chest_Cape" + sfx, cape, dusk, None, span=(2, 1))
        A.tube("Chest_Legging" + sfx, leg, [(0.830, 0.009), (0.700, 0.011), (0.580, 0.013), (0.531, 0.014), (0.470, 0.010)],
               lambda z: {thigh: 1.0} if z > 0.6 else {thigh: 0.5, calf: 0.5} if z > 0.5 else {calf: 1.0}, down, mat=dusk, trim=None, n=10, span=(1, 1))

        # ---- Gloves: long bound grips, a violet stone at the wrist.
        A.tube("Gloves_Bracer" + sfx, arm, [(0.520, 0.012), (0.545, 0.013), (0.650, 0.011), (0.745, 0.010)], {lower: 1.0}, across, mat=night, trim=strap, n=10,
               span=(2, 1), trim_px=2.0)
        glove = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "hand" + sfx, 0.005)
        glove.st = [(0.5 + (co.y - 0.06) / 0.13 * 0.48, (abs(co.x) - 0.72) / 0.27) for co in glove.co]
        glove.wrap = False
        A.piece("Gloves_Grip" + sfx, glove, night, None)
        c, up_, _, _ = arm(0.700)
        A.block("Gloves_Stone" + sfx, c + Z * (up_ + 0.010), Z, out, (0.017, 0.026, 0.011), {lower: 1.0}, "aether_violet", None, taper=0.5, sides=6)

        # ---- Boots: soft bound boots to the knee.
        A.tube("Boots_Shaft" + sfx, leg, [(0.500, 0.013), (0.480, 0.017), (0.390, 0.012), (0.245, 0.012), (0.098, 0.018)], {calf: 1.0}, down, mat=night, trim=None,
               n=10, span=(1, 2), lift=lambda a, z: 0.028 * max(0.0, math.cos(math.radians(a))) if z > 0.49 else 0.0)
        shoe = kit["body_patch"](fig, lambda f, sfx=sfx: f.tag == "foot" + sfx, 0.010)
        for i, co in enumerate(shoe.co):
            co.z = max(co.z, 0.0)
            u = (co.x - side * 0.098) * side
            low = max(0.0, 0.055 - co.z)
            shoe.st[i] = (0.5 + (u + math.copysign(low, u)) / 0.24, (0.12 - co.y) / 0.36)
        shoe.wrap = False
        A.piece("Boots_Foot" + sfx, shoe, night, None, span=(1, 2))
    for piece, n, width in (("Gloves_Bracer", 4, 3.6), ("Boots_Shaft", 6, 4.2)):
        for k in range(n):       # bindings that cross over each other
            t0, t1 = (k + 0.1) / n, (k + 0.8) / n
            for pts in ([(0.0, t0), (0.5, t1), (1.0, t0)], [(0.0, t1), (0.5, t0), (1.0, t1)]):
                A.line(piece, pts, dark, width + 2)
                A.line(piece, pts, strap, width)
        A.rivets(piece, [(0.5, (k + 0.45) / n) for k in range(n)], 1.5, silver)
    for t_ in (0.40, 0.55):
        A.line("Boots_Foot", [(0.0, t_), (1.0, t_)], dark, 6)
        A.line("Boots_Foot", [(0.0, t_), (1.0, t_)], strap, 4)
    A.finish()
    return A


SETS = {"plate": plate, "leather": leather, "robe": robe, "brigandine": brigandine, "runic": runic, "shroud": shroud, "guardian": guardian, "scout": scout}
if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(SETS)
    folder = args[args.index("--review") + 1] if "--review" in args else None
    only = args[args.index("--shots") + 1].split(",") if "--shots" in args else ()
    for name in [a for a in args if a in SETS]:
        built = SETS[name]()
        if folder:
            built.review(folder, only)
        else:
            built.export(ROOT / f"assets/models/equipment/worn/{name}.glb")
