"""Armour the player wears, one .glb per set, fitted to the creator's body (avatar_figure.py).

    blender -b --factory-startup --python tools/blender/build_worn_armour.py -- plate [--review <folder>]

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


class ArmourSet:
    def __init__(self, name, size=512, grid=(8, 8)):
        self.name = name
        self.fig = shared["figure"](kit, name)
        self.fig.dress([("boot_leather", lambda f: f.tag.startswith("foot")),
                        ("leather_tan", lambda f: f.tag.startswith("hand")),
                        ("leather", lambda f: f.tag.startswith("leg")),
                        ("blackened", lambda f: f.tag == "torso" or f.tag.startswith("arm"))])
        self.ch = self.fig.realise()
        self.atlas = kit["Atlas"](self.fig, size, look=dict(painter="wc3"))
        self.atlas.gear_grid = grid
        self.atlas._paint_head_bake = self.atlas._paint_face = lambda img: None
        self.deco = []     # (cell key, points in (s, t), palette or rgb, width px)
        self.steps = []    # (cell key, t): the upper lame's shadow on the one below it
        self.wraps = []    # cells whose left and right borders are a seam, not an edge
        self.tops = {}     # cell key -> t above which the cell repeats the row below (dome tips)
        self.dots = []     # (cell key, (s, t), radius px, rgb)
        trim = self.atlas._paint_trim
        self.atlas._paint_trim = lambda img: (self._decorate(img), trim(img))

    # --- painted detail -----------------------------------------------------------
    def _decorate(self, img):
        S = self.atlas.size
        for key, (x, y, w, h) in self.atlas.cells.items():
            x0, x1, y0, y1 = int(x * S), int((x + w) * S) + 1, int(y * S), int((y + h) * S) + 1
            if key in self.wraps:
                img[y0:y1, x0:x0 + 5] = img[y0:y1, x0 + 5:x0 + 6]
                img[y0:y1, x1 - 5:x1] = img[y0:y1, x1 - 6:x1 - 5]
            if key in self.tops:
                top = int(y0 + (y1 - y0) * self.tops[key])
                img[top:y1, x0:x1] = img[top - 1:top, x0:x1]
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
        self.line(piece, [(s, t - 0.018) for s, t in pts], (0.93, 0.92, 0.9), width * 0.7)
        self.line(piece, pts, width=width)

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

    def review(self, folder):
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
            kit["pose"](self.ch, action, t)
            kit["review"](rig, os.path.join(folder, f"{self.name}_{tag}.png"), size=560, focus=focus)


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


SETS = {"plate": plate}
if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(SETS)
    folder = args[args.index("--review") + 1] if "--review" in args else None
    for name in [a for a in args if a in SETS]:
        built = SETS[name]()
        if folder:
            built.review(folder)
        else:
            built.export(ROOT / f"assets/models/equipment/worn/{name}.glb")
