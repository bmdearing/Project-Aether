"""The four dragons: Drake, Young Dragon, Adult Dragon, Elder Wyrm. Original designs, code-built.

Run headless:  blender -b --factory-startup --python tools/blender/build_dragons.py -- [drake young_dragon adult_dragon elder_wyrm]
Writes assets/models/creatures/dragon_<name>.glb with rig and clips (clips_dragon.py). Its .import file needs
import_script/path = res://tools/building_post_import.gd, which swaps in the shared materials.

Each is a plan: stations (x, y, z, half width, height above, depth below) from the tail's tip to the skull,
joints for the legs and wings, a head and colours. All four are one breed at four ages, grown() from one plan:
raised plates over the hide, a horned wedge of a head, and a heart burning in the open breast. Metres, facing -Y, left is +X, feet on z 0. Skins are tiled
textures (dragon_textures.py) coloured by the mesh, so one set serves every size.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import bpy  # noqa: E402
from mathutils import Quaternion, Vector  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "models", "creatures")
TAU = math.tau
UP = Vector((0, 0, 1))


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def tone(c, k):
    return tuple(max(0.0, min(1.0, v * k)) for v in c[:3])


def blend(a, b, t):
    return tuple(lerp(x, y, t) for x, y in zip(a, b))


def spline(rows, u):
    """Catmull-Rom through rows of numbers at u = 0..len-1."""
    n = len(rows)
    k = min(int(u), n - 2)
    f = u - k
    p = [rows[max(0, min(n - 1, k + i))] for i in (-1, 0, 1, 2)]
    return [0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3) for a, b, c, d in zip(*p)]


class Dragon:
    def __init__(self, name, plan):
        self.name, self.P = name, plan
        self.rnd = random.Random(plan["seed"])
        self.co, self.w, self.faces = [], [], []     # faces: (indices, material, uvs, colours)
        self.flat = set()                            # faces that keep their edges
        self.st = [list(map(float, s)) for s in plan["body"]]
        self.hip = plan["hip"]
        self.spines = plan.get("spines", 2)          # spine bones after the pelvis
        self.chain = self._chain()

    # ------------------------------------------------------------ skeleton

    def _chain(self):
        """Trunk bones from the tail's tip on, one per gap between stations."""
        n, h = len(self.st), self.hip
        out = ["tail_%02d" % (h - i) for i in range(h)] + ["pelvis"] + ["spine_%02d" % (i + 1) for i in range(self.spines)]
        return out + ["neck_%02d" % (i + 1) for i in range(n - 1 - len(out))]

    def at(self, i):
        return Vector(self.st[i][:3])

    def bones(self):
        P, h = self.P, self.hip
        b = [("root", Vector((0, 0, 0)), Vector((0, 0, 0.3 * P["size"])), None)]
        prev = "root"
        for i in range(h, len(self.st) - 1):
            b.append((self.chain[i], self.at(i), self.at(i + 1), prev))
            prev = self.chain[i]
        self.last_spine = "spine_%02d" % self.spines
        q, fwd, L = self.head_frame()
        b.append(("Head", q, q + fwd * L, prev))
        jaw = self.hp(0.10, 0, -0.10)
        b.append(("jaw", jaw, self.hp(0.92, 0, -0.16), "Head"))
        prev = "pelvis"
        for i in range(h, 0, -1):
            b.append((self.chain[i - 1], self.at(i), self.at(i - 1), prev))
            prev = self.chain[i - 1]
        for s, q in (("_l", 1), ("_r", -1)):
            for kind, names, parent in (("hind", ("thigh", "calf", "foot"), "pelvis"), ("front", ("upperarm", "lowerarm", "hand"), self.last_spine)):
                pts = [Vector((p[0] * q, p[1], p[2])) for p in P[kind]["joints"]]
                prev = parent
                for nm, a, c in zip(names, pts, pts[1:]):
                    b.append((nm + s, a, c, prev))
                    prev = nm + s
            if "wing" in P:
                W = {k: Vector((v[0] * q, v[1], v[2])) for k, v in P["wing"]["joints"].items()}
                b.append(("wing_arm" + s, W["S"], W["E"], self.last_spine))
                b.append(("wing_fore" + s, W["E"], W["W"], "wing_arm" + s))
                for i in range(1, 5):
                    b.append(("wing_f%d" % i + s, W["W"], W["F%d" % i], "wing_fore" + s))
        return b

    def make_rig(self):
        arm = bpy.data.armatures.new(self.name + "_Armature")
        rig = bpy.data.objects.new(self.name + "_Rig", arm)
        bpy.context.scene.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        rig.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        made = {}
        for nm, h, t, parent in self.bones():
            eb = arm.edit_bones.new(nm)
            eb.head, eb.tail = h, t
            eb.align_roll(Vector((0, -1, 0)) if abs((t - h).normalized().z) > 0.7 else UP)
            if parent:
                eb.parent = made[parent]
            made[nm] = eb
        bpy.ops.object.mode_set(mode="OBJECT")
        self.rig = rig

    # ------------------------------------------------------------ raw mesh

    def v(self, p, w):
        self.co.append(Vector(p))
        self.w.append(w if isinstance(w, dict) else {w: 1.0})
        return len(self.co) - 1

    def f(self, idx, mat, uvs, cols):
        self.faces.append((list(idx), mat, list(uvs), list(cols)))

    def loft(self, mat, rings, weights, colour, wrap=2, tile=None, cap=(True, True), closed_mat=None):
        """Skins rings of points (counter-clockwise looking along the loft) together. colour(i, j) tints a
        corner; the texture goes round `wrap` times and keeps its proportions along."""
        n = len(rings[0])
        ids = [[self.v(p, w) for p in r] for r, w in zip(rings, weights)]
        cen = [sum(r, Vector()) / n for r in rings]
        girth = [max(1e-3, sum((r[j] - r[j - 1]).length for j in range(n))) for r in rings]
        vv = [0.0]
        for i in range(1, len(rings)):
            vv.append(vv[-1] + (cen[i] - cen[i - 1]).length * wrap * 2 / (girth[i] + girth[i - 1]))
        for i in range(len(rings) - 1):
            for j in range(n):
                k = (j + 1) % n
                m = mat(i, j) if callable(mat) else mat
                self.f([ids[i][j], ids[i][k], ids[i + 1][k], ids[i + 1][j]], m,
                       [(j / n * wrap, vv[i]), ((j + 1) / n * wrap, vv[i]), ((j + 1) / n * wrap, vv[i + 1]), (j / n * wrap, vv[i + 1])],
                       [colour(i, j), colour(i, k), colour(i + 1, k), colour(i + 1, j)])
        for on, i, flip in ((cap[0], 0, True), (cap[1], len(rings) - 1, False)):
            if on:
                m = mat(min(i, len(rings) - 2), 0) if callable(mat) else mat
                c = self.v(cen[i], weights[i])
                for j in range(n):
                    k = (j + 1) % n
                    q = [ids[i][j], ids[i][k], c]
                    if flip:
                        q = [q[1], q[0], q[2]]
                    self.f(q, m, [(0, 0), (0.2, 0), (0.1, 0.1)], [colour(i, j)] * 3)
        return ids

    def ring(self, c, d, w, top, bot, n, peak=0.0, side=None):
        """Ring round c facing along d: half width w, heights over and under. j = 0 is the top. Counter-clockwise."""
        d = d.normalized()
        s = side or d.cross(UP)
        if s.length < 1e-3:
            s = Vector((1, 0, 0))
        s = s.normalized()
        u = s.cross(d).normalized()
        out = []
        for j in range(n):
            a = TAU * j / n
            x, z = math.sin(a), math.cos(a)
            h = top if z > 0 else bot
            pt = c + s * (x * w) + u * (z * h * (1 + (peak * max(0.0, z) ** 8)))
            out.append(pt)
        return out

    def tube(self, mat, pts, rads, w, col, n=6, flat=1.0, tip=None, wrap=1):
        """Round tube; col is one colour or (root, tip)."""
        pts = [Vector(p) for p in pts]
        rings = []
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            rings.append(self.ring(p, d, rads[i] * flat, rads[i], rads[i], n))
        cols = [blend(col[0], col[1], i / (len(pts) - 1)) for i in range(len(pts))] if isinstance(col[0], (tuple, list)) else [col] * len(pts)
        ws = w if isinstance(w, list) else [w] * len(pts)
        self.loft(mat, rings, ws, lambda i, j: cols[i], wrap=wrap)

    def spike(self, p, d, length, r, w, col=None, bend=None, flat=1.0, n=5, mat="bone"):
        p, d = Vector(p), Vector(d).normalized()
        b = Vector(bend or (0, 0, 0)) * length
        col = col or self.P["horn"]
        self.tube(mat, [p - d * r * 0.8, p + d * length * 0.35 + b * 0.12, p + d * length * 0.7 + b * 0.5, p + d * length + b], [r, r * 0.8, r * 0.45, 0.004 * self.P["size"]],
                  w, (tone(col, 0.55), col), n, flat)

    # ------------------------------------------------------------ trunk

    def trunk(self, u):
        """Station values and the way it runs at u."""
        s = spline(self.st, u)
        a, b = spline(self.st, max(0.0, u - 0.06)), spline(self.st, min(len(self.st) - 1.0, u + 0.06))
        return s, (Vector(b[:3]) - Vector(a[:3])).normalized()

    def trunk_w(self, u):
        k = min(int(u), len(self.chain) - 1)
        f = u - k
        reach = 0.42
        if f < reach and k > 0:
            a = 0.5 * (1 - smooth(f / reach))
            return {self.chain[k]: 1 - a, self.chain[k - 1]: a}
        if f > 1 - reach and k < len(self.chain) - 1:
            a = 0.5 * smooth((f - 1 + reach) / reach)
            return {self.chain[k]: 1 - a, self.chain[k + 1]: a}
        return {self.chain[k]: 1.0}

    def hide(self, y, up):
        """Skin colour at a height round the body (up: 1 spine .. -1 belly), banded along it."""
        P = self.P
        band = 0.5 + 0.5 * math.sin(y * P["band"][0] / P["size"] + 1.7 * math.sin(y * 0.9 / P["size"]) + up * 1.3)
        c = blend(P["flank"], P["back"], smooth((up + 0.25) / 1.05))
        c = blend(c, P["stripe"], P["band"][1] * band * smooth((up + 0.1) / 0.6))
        return tone(c, 1.0 if up > -0.35 else 0.75)

    def body(self):
        P, n = self.P, self.P.get("sides", 16)
        top_u = len(self.st) - 1
        steps = P.get("rings", 40)
        us = [top_u * i / steps for i in range(steps + 1)]
        rings, ws, ys = [], [], []
        for u in us:
            s, d = self.trunk(u)
            rings.append(self.ring(Vector(s[:3]), d, s[3], s[4], s[5], n, 0.10))
            ws.append(self.trunk_w(u))
            ys.append(s[1])
        cos = [math.cos(TAU * j / n) for j in range(n)]
        plates = {j for j in range(n) if math.cos(TAU * (j + 0.5) / n) < -0.72}

        def mat(i, j):
            if self.in_heart((us[i] + us[min(i + 1, steps)]) / 2, TAU * (j + 0.5) / n):
                return P.get("glow", "molten")
            return "dragonbelly" if j in plates and us[i] > 1.2 else "dragonscale"

        def colour(i, j):
            if cos[j] < -0.74 and us[i] > 1.2:
                return P["belly"]
            return self.hide(ys[i], cos[j])
        self.loft(mat, rings, ws, colour, wrap=P.get("wrap", 3))
        for q in self.faces:
            if q[1] == P.get("glow", "molten"):
                q[3][:] = [(1, 1, 1)] * len(q[3])
        # Belly plates take the texture straight across instead of round.
        lo, hi = min(plates), max(plates) + 1
        for q in self.faces:
            if q[1] == "dragonbelly":
                q[2][:] = [((uv[0] / P.get("wrap", 3) * n - lo) / (hi - lo), uv[1] * 0.55) for uv in q[2]]
        self.crest()
        self.plates()
        self.heart()

    # ------------------------------------------------------------ plates

    def skin(self, u, a):
        """Point on the trunk at u, turned a from the spine, and the way out of it."""
        s, d = self.trunk(u)
        side = d.cross(UP).normalized()
        up = side.cross(d).normalized()
        h = s[4] if math.cos(a) > 0 else s[5]
        n = (side * (math.sin(a) / max(s[3], 1e-3)) + up * (math.cos(a) / max(h, 1e-3))).normalized()
        return Vector(s[:3]) + side * math.sin(a) * s[3] + up * math.cos(a) * h, n, d

    def plate(self, p, n, back, width, length, lift, w, c):
        """One raised kite of horn: sunk at the front, its keel and tip standing off the hide."""
        back = (back - n * back.dot(n)).normalized()
        t = back.cross(n).normalized() * width * 0.5
        chip = t * self.rnd.uniform(-0.35, 0.35)
        pts = [p - back * length * 0.45 - n * lift * 0.2, p - t + back * length * 0.05 - n * lift * 0.1, p + t + back * length * 0.05 - n * lift * 0.1, p + n * lift * 0.75,
               p - t * 0.55 + back * length * 0.40 + n * lift * 0.7, p + chip + back * length * 0.55 + n * lift, p + t * 0.55 + back * length * 0.40 + n * lift * 0.7]
        ids = [self.v(q, w) for q in pts]
        dark, mid, pale = tone(c, 0.40), c, blend(tone(c, 1.1), self.P["edge"], 0.42)
        cols = [dark, dark, dark, mid, blend(mid, pale, 0.6), pale, blend(mid, pale, 0.6)]
        o = self.rnd.random()
        uv = [(o, 0.10), (o - 0.05, 0.05), (o + 0.05, 0.05), (o, 0.05), (o - 0.03, 0.02), (o, 0.0), (o + 0.03, 0.02)]
        for tri, out in (((0, 1, 3), 1), ((0, 3, 2), 1), ((3, 1, 4), 1), ((3, 4, 5), 1), ((3, 5, 6), 1), ((3, 6, 2), 1), ((1, 2, 5), -1)):
            a, b, e = (pts[k] for k in tri)
            if (b - a).cross(e - a).dot(n) * out < 0:
                tri = tri[::-1]
            self.flat.add(len(self.faces))
            self.f([ids[k] for k in tri], "dragonscale", [uv[k] for k in tri], [cols[k] if out > 0 else dark for k in tri])

    def plates(self):
        """Rows of plates over back and flanks, tail to skull, each lapping the row behind it."""
        P = self.P
        nc, amax = P.get("plate_cols", 9), 2.12
        u, row, end = 0.45, 0, len(self.st) - 1.05
        while u < end:
            s, d = self.trunk(u)
            r = (s[3] + (s[4] + s[5]) / 2) / 2
            wide = 2 * amax * r / nc
            k = nc + row % 2
            for c in range(k):
                a = (c - (k - 1) / 2) * 2 * amax / nc
                if abs(a) > amax + 0.05 or self.in_heart(u, a % TAU, 1.35):
                    continue
                p, n, _ = self.skin(u, a)
                m = (1.2 - 0.4 * abs(a) / amax) * self.rnd.uniform(0.86, 1.14)
                self.plate(p, n, -d, wide * 1.10 * m, wide * 1.42 * m, wide * 0.27 * m, self.trunk_w(u), self.hide(s[1] + self.rnd.uniform(-0.1, 0.1), math.cos(a)))
            speed = (self.trunk(min(end, u + 0.05))[0][1] - self.trunk(u - 0.05)[0][1], self.trunk(min(end, u + 0.05))[0][2] - self.trunk(u - 0.05)[0][2])
            u += wide * 0.88 / max(0.05, math.hypot(*speed) / 0.1)
            row += 1

    # ------------------------------------------------------------ heart

    def in_heart(self, u, a, grow=1.0):
        """Whether a spot on the trunk lies in the open breast."""
        uh, ru, ra = self.P["heart"]
        return ((u - uh) / (ru * grow)) ** 2 + (((a - math.pi + math.pi) % TAU - math.pi) / (ra * grow)) ** 2 < 1

    def heart(self):
        """The hollow's rim of horn, dark ribs across it, the heart itself, and heat cracking up the throat."""
        P = self.P
        uh, ru, ra = P["heart"]
        k = P["size"] / 3.0
        glow, c = P.get("glow", "molten"), P["back"]
        for i in range(18):
            t = TAU * i / 18
            u, a = uh + ru * 1.12 * math.cos(t), math.pi + ra * 1.12 * math.sin(t)
            p, n, d = self.skin(u, a)
            q = self.skin(uh, math.pi)[0]
            self.plate(p, n, q - p, 0.42 * k, 0.62 * k * self.rnd.uniform(0.8, 1.2), 0.17 * k, self.trunk_w(u), tone(c, 0.8))
        for q in (1, -1):
            for i in range(4):
                u = uh + ru * (-0.62 + 0.42 * i)
                pts = [self.skin(u + 0.05 * j, math.pi + q * ra * f)[0] + self.skin(u, math.pi + q * ra * f)[1] * 0.05 * k for j, f in enumerate((1.15, 0.75, 0.4, 0.14))]
                self.tube("dragonscale", pts, [0.12 * k, 0.095 * k, 0.065 * k, 0.012 * k], self.trunk_w(u), (tone(c, 0.7), tone(c, 0.25)), 6)
        p, n, d = self.skin(uh - 0.05 * ru, math.pi)
        self.tube(glow, [p - d * 0.42 * k, p - d * 0.26 * k + n * 0.05 * k, p + n * 0.09 * k, p + d * 0.3 * k + n * 0.05 * k, p + d * 0.5 * k], [0.03 * k, 0.22 * k, 0.30 * k, 0.21 * k, 0.03 * k], self.trunk_w(uh), (1, 1, 1), 9)
        # Cracks: each wanders off its own way and thins out.
        for q, a0, a1, du in ((1, 0.12, 0.34, 2.2), (-1, 0.10, 0.16, 1.5), (-1, 0.42, 0.62, 1.1), (1, 0.55, 0.95, 1.2), (1, 0.8, 1.35, 0.3), (-1, 0.75, 1.3, 0.5), (1, 0.7, 1.25, -0.8), (-1, 0.7, 1.2, -1.0)):
            m = 8
            pts, ws = [], []
            for i in range(m + 1):
                f = i / m
                u = uh + (ru * 0.8 * (1 if du > 0 else -1) if abs(du) > 0.6 else 0) + du * f
                x, nn, _ = self.skin(u, math.pi + q * lerp(a0, a1, f) + self.rnd.uniform(-0.10, 0.10) * (0 < i))
                pts.append(x + nn * 0.004 * k)
                ws.append(self.trunk_w(u))
            seen = len(self.faces)
            self.tube(glow, pts, [k * lerp(0.050, 0.006, f / m) * self.rnd.uniform(0.7, 1.3) for f in range(m + 1)], ws, (1, 1, 1), 4)
            for face in self.faces[seen:]:
                face[2][:] = [P.get("eye_uv", (0.5, 0.5))] * len(face[2])      # one hot colour, no crust

    def crest(self):
        """Fins or spikes down the back: (from u, to u, count, height, kind)."""
        P = self.P
        for a, b, count, h, kind in P["crest"]:
            for i in range(count):
                t = i / max(1, count - 1)
                u = lerp(a, b, t)
                s, d = self.trunk(u)
                up = (UP - d * UP.dot(d)).normalized()
                p = Vector(s[:3]) + up * s[4] * 1.04
                k = h * (0.45 + 0.75 * math.sin(math.pi * (0.12 + 0.76 * t))) * (0.9 + 0.2 * self.rnd.random())
                w = self.trunk_w(u)
                if kind == "spike":
                    self.spike(p, up * 0.8 - d * 0.75, k, k * 0.17, w, bend=(-d * 0.25), flat=0.55)
                elif kind == "crystal":
                    for m in range(3):
                        side = d.cross(up)
                        dr = up + side * self.rnd.uniform(-0.6, 0.6) - d * self.rnd.uniform(0.1, 0.7)
                        l = k * (1.0 if m == 0 else self.rnd.uniform(0.35, 0.7))
                        q = p + side * self.rnd.uniform(-0.5, 0.5) * s[3] * (m > 0) - up * 0.1 * s[4]
                        dr = dr.normalized()
                        self.tube("aether", [q - dr * l * 0.1, q + dr * l * 0.72, q + dr * l], [l * 0.10, l * 0.13, 0.004], w, (1, 1, 1), 5)
                else:       # fin: a thin blade leaning back
                    side = d.cross(up).normalized() * k * 0.05
                    base, ln = p - up * k * 0.15, k * 0.62
                    pts = [base + d * ln * 0.5, base - d * ln * 0.55, p + up * k - d * k * 0.75, p + up * k * 0.62 - d * k * 0.1]
                    c0, c1 = tone(P["stripe"], 0.8), P["fin"]
                    for sgn in (1, -1):
                        ids = [self.v(q + side * sgn * (0.0 if i == 2 else 1.0), w) for i, q in enumerate(pts)]
                        ids = ids if sgn < 0 else ids[::-1]
                        cc = [c0, c0, c1, c1] if sgn < 0 else [c1, c1, c0, c0]
                        self.f(ids, "dragonwing", [(0, 0), (0.3, 0), (0.3, 0.5), (0, 0.5)], cc)

    # ------------------------------------------------------------ legs

    def leg(self, kind, q):
        P, L = self.P, self.P[kind]
        sfx = "_l" if q > 0 else "_r"
        names = [b + sfx for b in (("thigh", "calf", "foot") if kind == "hind" else ("upperarm", "lowerarm", "hand"))]
        J = [[p[0] * q, p[1], p[2], p[3]] for p in L["joints"]]
        # A bulge of muscle below the hip and calf.
        crown = [J[0][0] * 0.62, J[0][1], J[0][2] + J[0][3] * 0.75, J[0][3] * 0.35]
        rows = [crown, J[0], [lerp(J[0][i], J[1][i], 0.5) for i in range(3)] + [max(J[1][3], lerp(J[0][3], J[1][3], 0.42))], J[1],
                [lerp(J[1][i], J[2][i], 0.4) for i in range(3)] + [lerp(J[1][3], J[2][3], 0.25)], J[2], J[3]]
        spot = [0.0, 0.0, 0.5, 1.0, 1.4, 2.0, 3.0]
        rings, ws, zs = [], [], []
        steps = 18
        for i in range(steps + 1):
            u = 6.0 * i / steps
            c = spline(rows, u)
            a, b = spline(rows, max(0, u - 0.1)), spline(rows, min(6, u + 0.1))
            d = Vector(b[:3]) - Vector(a[:3])
            deep = 1.0 + 0.38 * max(0.0, 1 - max(0.0, u - 1) / 2.2)
            rings.append(self.ring(Vector(c[:3]), d, c[3] * (0.80 if u < 3 else 0.92), c[3] * deep, c[3] * deep, 10, side=Vector((-1, 0, 0)) - d.normalized() * Vector((-1, 0, 0)).dot(d.normalized())))
            k = min(int(u), 5)
            t = lerp(spot[k], spot[k + 1], u - k)
            b0 = min(int(t), 2)
            g = t - b0
            w = {names[b0]: 1.0}
            if g < 0.3 and b0 > 0:
                e = 0.5 * (1 - smooth(g / 0.3))
                w = {names[b0]: 1 - e, names[b0 - 1]: e}
            elif g > 0.7 and b0 < 2:
                e = 0.5 * smooth((g - 0.7) / 0.3)
                w = {names[b0]: 1 - e, names[b0 + 1]: e}
            ws.append(w)
            zs.append(c)
        hip_z = J[0][2]

        def colour(i, j):
            c = self.hide(zs[i][1], 0.42 * (zs[i][2] / hip_z) - 0.05)
            x = (rings[i][j].x - zs[i][0]) * q
            return tone(blend(c, P["foot"], smooth((i / steps - 0.62) / 0.36)), 1.0 if x > -0.02 else 0.82)
        self.loft("dragonscale", rings, ws, colour, wrap=2)
        # Plates down the outside.
        for i in range(1, int(steps * 0.92)):
            c = zs[i]
            d = (Vector(zs[i + 1][:3]) - Vector(zs[i - 1][:3])).normalized()
            ox = Vector((q, 0, 0))
            ox = (ox - d * ox.dot(d)).normalized()
            oy = d.cross(ox)
            u = 6.0 * i / steps
            deep = 1.0 + 0.38 * max(0.0, 1 - max(0.0, u - 1) / 2.2)
            for b in ((-1.45, -0.75, 0.0, 0.75, 1.45) if i % 2 else (-1.1, -0.38, 0.38, 1.1)):
                p = Vector(c[:3]) + ox * math.cos(b) * c[3] * (0.80 if u < 3 else 0.92) + oy * math.sin(b) * c[3] * deep
                n = (ox * math.cos(b) + oy * math.sin(b) / deep).normalized()
                m = self.rnd.uniform(0.85, 1.15)
                self.plate(p, n, d, c[3] * 0.80 * m, max(c[3] * 0.72, 0.085 * P["size"]) * m, c[3] * 0.13 * m, ws[i], tone(colour(i, 0), 1.05))
        # Toes, each with a claw; one points back.
        ball, r = Vector(J[3][:3]), J[3][3]
        foot = names[2]
        n, tl = L.get("toes", 3), L["toe"]
        for i in range(n):
            a = lerp(-0.55, 0.55, i / (n - 1)) if n > 1 else 0.0
            d = Vector((math.sin(a) * 1.0, -math.cos(a), 0))
            r1 = r * 0.62
            tip = ball + d * tl
            pts = [ball - d * r * 0.2, ball + d * tl * 0.45 + UP * r * 0.55, Vector((tip.x, tip.y, r1 * 0.62))]
            pts[0].z = r * 0.9
            self.tube("dragonscale", pts, [r * 0.8, r1, r1 * 0.72], foot, (P["foot"], tone(P["foot"], 0.8)), 7)
            self.spike(pts[2] + d * r1 * 0.35, d + UP * 0.10, tl * 0.62, r1 * 0.55, foot, bend=(0, 0, -0.32 * (pts[2].z / max(0.01, tl * 0.62)) - 0.1), n=6)
        if L.get("thumb"):
            d = Vector((-0.86 * q, -0.45, 0)).normalized()
            pts = [ball - d * r * 0.2 + UP * r * 0.6, ball + d * tl * 0.5 + UP * r * 0.55, ball + d * tl * 0.85 + UP * r * 0.25 - Vector((0, tl * 0.15, 0))]
            self.tube("dragonscale", pts, [r * 0.7, r * 0.55, r * 0.42], foot, (P["foot"], tone(P["foot"], 0.8)), 7)
            self.spike(pts[2], d * 0.6 + Vector((0, -0.8, 0)), tl * 0.55, r * 0.32, foot, bend=(0, 0, -0.25), n=6)
        back = Vector((0, 1, 0))
        self.spike(ball + back * r * 0.8 + UP * r * 0.25, back + UP * 0.1, tl * 0.5, r * 0.36, foot, bend=(0, 0, -0.35))
        # A spur at the elbow or hock.
        if L.get("spur"):
            j = Vector(J[1 if kind == "front" else 2][:3])
            self.spike(j + back * J[2][3] * 0.6, back + UP * 0.5, L["spur"], L["spur"] * 0.2, names[1 if kind == "front" else 2])

    # ------------------------------------------------------------ head

    def head_frame(self):
        end = self.at(len(self.st) - 1)
        p = math.radians(self.P["head"]["pitch"])
        return end, Vector((0, -math.cos(p), -math.sin(p))), self.P["head"]["length"]

    def hp(self, t, x, z):
        """Head point: t along the skull (0 back, 1 nose), x and z in head lengths."""
        c, f, L = self.head_frame()
        t = t if t < 0.39 else 0.39 + (t - 0.39) * self.P["head"].get("muzzle", 0.74)
        u = Vector((1, 0, 0)).cross(f) * -1.0
        if u.z < 0:
            u = -u
        return c + f * (t * L) + Vector((x * L, 0, 0)) + u * (z * L)

    def head(self):
        P, H = self.P, self.P["head"]
        L = H["length"]
        wd, ht = H.get("wide", 1.0), H.get("tall", 1.0)
        n = 14
        #        t     half w  top    bottom  squareness
        skull = [(-0.20, 0.15, 0.13, 0.13), (-0.02, 0.225, 0.205, 0.17), (0.12, 0.262, 0.250, 0.16), (0.26, 0.245, 0.240, 0.13), (0.39, 0.185, 0.190, 0.10), (0.54, 0.142, 0.150, 0.085),
                 (0.70, 0.118, 0.130, 0.075), (0.84, 0.100, 0.112, 0.072), (0.95, 0.074, 0.078, 0.080), (1.03, 0.030, 0.020, 0.095)]
        snout = H.get("snout", 1.0)
        rings, rows = [], []
        for t, w, top, bot in skull:
            k = wd * (snout if t > 0.5 else 1.0)
            r = []
            for j in range(n):
                a = TAU * j / n
                x, z = -math.sin(a), math.cos(a)
                sx = math.copysign(abs(x) ** 0.72, x)
                sz = math.copysign(abs(z) ** (0.85 if z > 0 else 0.6), z)
                r.append(self.hp(t, sx * w * k * (1.0 if z > -0.2 else 0.86), sz * (top * ht if z > 0 else bot)))
            rings.append(r)
            rows.append(t)
        cos = [math.cos(TAU * j / n) for j in range(n)]
        gum = P["mouth"]

        def mat(i, j):
            return "dragonwing" if math.cos(TAU * (j + 0.5) / n) < -0.72 and rows[i] > 0.1 else "dragonscale"

        def colour(i, j):
            if cos[j] < -0.75 and rows[i] > 0.1:
                return gum
            c = self.hide(self.head_frame()[0].y - rows[i] * L, cos[j] * 0.7 + 0.3)
            return blend(c, P["mask"], H.get("mask", 0.5) * smooth((rows[i] - 0.25) / 0.5))
        self.loft(mat, rings, ["Head"] * len(rings), colour, wrap=3)
        # Small plates over crown, cheeks and muzzle.
        f0 = self.head_frame()[1]
        for i in range(11):
            t = -0.10 + i * 0.088
            lo = max(k for k in range(len(skull)) if skull[k][0] <= t)
            a, b = skull[lo], skull[lo + 1]
            g = (t - a[0]) / (b[0] - a[0])
            w1, h1 = lerp(a[1], b[1], g) * wd * (snout if t > 0.5 else 1.0), lerp(a[2], b[2], g) * ht
            m = 7 if t < 0.35 else 5
            for j in range(m + i % 2):
                an = (j - (m - 1 + i % 2) / 2) * 2.7 / m
                if abs(an) > 1.5 or (0.24 < t < 0.44 and 0.75 < abs(an) < 1.35):
                    continue
                p = self.hp(t, math.copysign(abs(math.sin(an)) ** 0.72, an) * w1, math.cos(an) ** 0.85 * h1)
                n = (p - self.hp(t, 0, 0)).normalized()
                z = L * (0.115 if t < 0.4 else 0.082) * self.rnd.uniform(0.85, 1.15)
                self.plate(p, n, -f0, z, z * 1.45, z * 0.36, "Head", blend(self.hide(self.head_frame()[0].y - t * L, math.cos(an)), P["mask"], H.get("mask", 0.5)))
        # Lower jaw, a shallow trough hinged under the cheek.
        jaw = [(0.02, 0.18, 0.05, 0.13), (0.18, 0.195, 0.03, 0.14), (0.36, 0.155, 0.015, 0.105), (0.56, 0.115, 0.01, 0.068), (0.76, 0.105, 0.012, 0.062), (0.90, 0.085, 0.015, 0.058), (0.97, 0.045, 0.01, 0.035)]
        rings = []
        for t, w, top, bot in jaw:
            k = wd * (snout if t > 0.5 else 1.0)
            r = []
            for j in range(10):
                a = TAU * j / 10
                x, z = -math.sin(a), math.cos(a)
                r.append(self.hp(t, math.copysign(abs(x) ** 0.7, x) * w * k, -0.105 + (z * top if z > 0 else z * bot)))
            rings.append(r)
        jc = [math.cos(TAU * j / 10) for j in range(10)]
        self.loft(lambda i, j: "dragonwing" if math.cos(TAU * (j + 0.5) / 10) > 0.6 else ("dragonbelly" if math.cos(TAU * (j + 0.5) / 10) < -0.7 else "dragonscale"), rings, ["jaw"] * len(rings),
                  lambda i, j: gum if jc[j] > 0.7 else (P["belly"] if jc[j] < -0.7 else blend(self.hide(0, 0.1), P["mask"], 0.4)), wrap=2)
        self.tube("dragonwing", [self.hp(0.15, 0, -0.085), self.hp(0.45, 0, -0.07), self.hp(0.72, 0, -0.075), self.hp(0.84, 0, -0.085)], [0.05 * L, 0.05 * L, 0.035 * L, 0.008 * L], "jaw", tone(gum, 1.5), 6, 1.6)
        # The beak's hook, and spikes along the jaw.
        self.spike(self.hp(1.0, 0, -0.045), self.hp(1, 0, -1) - self.hp(1, 0, 0), 0.10 * L, 0.036 * L, "Head", bend=-0.35 * self.head_frame()[1], n=6)
        for q in (1, -1):
            for t, x, z, l in ((0.02, 0.205, -0.03, 0.26), (0.10, 0.225, -0.10, 0.22), (0.0, 0.19, 0.08, 0.22)):
                self.spike(self.hp(t, q * x * wd, z), Vector((q * 0.75, 0, 0)) - self.head_frame()[1] * 0.9, l * L, 0.034 * L, "Head", bend=-0.25 * self.head_frame()[1])
            for i in range(4):
                self.spike(self.hp(0.12 + 0.14 * i, q * (0.165 - 0.022 * i) * wd, -0.205 + 0.012 * i), Vector((q * 0.35, 0, -0.7)) - self.head_frame()[1] * 0.7, (0.13 - 0.018 * i) * L, 0.024 * L, "jaw")
        # Teeth.
        tooth = H.get("tooth", 1.0) * L
        f = self.head_frame()[1]
        u = (self.hp(0, 0, 1) - self.hp(0, 0, 0)).normalized()
        for q in (1, -1):
            for i, (t, big) in enumerate(((0.95, 0.075), (0.88, 0.11), (0.79, 0.06), (0.71, 0.05), (0.62, 0.075), (0.53, 0.05), (0.45, 0.045), (0.38, 0.035))):
                w = wd * snout * (0.066 if t > 0.92 else 0.100 if t > 0.5 else 0.125)
                self.spike(self.hp(t, q * w, -0.055), -u - f * 0.12, big * tooth, big * tooth * 0.24, "Head", (0.93, 0.88, 0.74), n=4)
            for t, big in ((0.92, 0.095), (0.835, 0.055), (0.75, 0.045), (0.665, 0.055), (0.575, 0.045), (0.49, 0.04)):
                w = wd * snout * (0.058 if t > 0.9 else 0.088 if t > 0.5 else 0.11)
                self.spike(self.hp(t, q * w, -0.105), u + Vector((q * 0.18, 0, 0)), big * tooth, big * tooth * 0.24, "jaw", (0.9, 0.85, 0.72), n=4)
            # Eye under a heavy brow.
            e = H.get("eye", 1.0)
            c = self.hp(0.375, q * 0.192 * wd, 0.062 * ht)
            seen = len(self.faces)
            self.tube(P["eye"], [c - f * 0.062 * L * e, c - f * 0.030 * L * e, c + f * 0.03 * L * e, c + f * 0.062 * L * e], [0.006 * L, 0.034 * L * e, 0.034 * L * e, 0.006 * L], "Head", P.get("eye_tint", (1, 1, 1)), 8, 0.8)
            for face in self.faces[seen:]:
                face[2][:] = [P.get("eye_uv", (0.5, 0.5))] * len(face[2])
            self.tube("bone", [c - f * 0.004 * L + Vector((q * 0.028 * L * e, 0, 0)) - u * 0.030 * L * e, c - f * 0.004 * L + Vector((q * 0.028 * L * e, 0, 0)) + u * 0.030 * L * e], [0.007 * L * e, 0.009 * L * e], "Head", (0.03, 0.02, 0.02), 4)
            brow = P["mask"]
            self.tube("dragonscale", [self.hp(0.08, q * 0.235 * wd, 0.17 * ht), self.hp(0.26, q * 0.232 * wd, 0.150 * ht), self.hp(0.41, q * 0.200 * wd, 0.112 * ht), self.hp(0.56, q * 0.125 * wd, 0.090 * ht)],
                      [0.03 * L, 0.062 * L, 0.050 * L, 0.014 * L], "Head", (tone(brow, 0.8), brow), 7)
            # Nostril on a small rise.
            nn = self.hp(0.90, q * 0.062 * wd * snout, 0.090)
            self.tube("dragonscale", [nn - f * 0.09 * L, nn, nn + f * 0.045 * L], [0.01 * L, 0.034 * L, 0.024 * L], "Head", tone(brow, 0.9), 7)
            self.tube("dragonwing", [nn + f * 0.030 * L + Vector((q * 0.012 * L, 0, 0)), nn + f * 0.052 * L + Vector((q * 0.015 * L, 0, 0))], [0.017 * L, 0.015 * L], "Head", (0.03, 0.02, 0.02), 6)
            # Cheek.
            self.tube("dragonscale", [self.hp(-0.02, q * 0.18 * wd, -0.02), self.hp(0.12, q * 0.225 * wd, -0.035), self.hp(0.27, q * 0.185 * wd, -0.03)], [0.05 * L, 0.075 * L, 0.02 * L], "Head", (self.hide(0, 0.2), brow), 7)
            for h in H["horns"]:
                self.horn(h, q)
        for h in H.get("mid_horns", ()):
            self.horn(h, 0)

    def horn(self, h, q):
        """h: pts in head space, root radius, bone, material."""
        L = self.P["head"]["length"]
        pts = [self.hp(t, (x * q if q else 0.0), z) for t, x, z in h["pts"]]
        rows = [list(p) for p in pts]
        n = h.get("steps", 6)
        line = [Vector(spline(rows, (len(rows) - 1) * i / n)) for i in range(n + 1)]
        r = h["r"] * L
        mat = h.get("mat", "bone")
        c = h.get("col", self.P["horn"])
        self.tube(mat, line, [max(0.004, r * (1 - (i / n) ** 1.25)) for i in range(n + 1)], h.get("bone", "Head"), (tone(c, 0.5), c) if mat == "bone" else c, h.get("n", 7), wrap=1)

    # ------------------------------------------------------------ wings

    def wing(self, q):
        P, W = self.P, self.P["wing"]
        s = "_l" if q > 0 else "_r"
        J = {k: Vector((v[0] * q, v[1], v[2])) for k, v in W["joints"].items()}
        r = W["r"]
        arm, fore = "wing_arm" + s, "wing_fore" + s
        limb = tone(P["back"], 0.95)
        self.tube("dragonscale", [J["S"], J["S"].lerp(J["E"], 0.45), J["E"]], [r * 1.75, r * 1.25, r * 0.9], [{self.last_spine: 0.5, arm: 0.5}, arm, {arm: 0.5, fore: 0.5}], limb, 9, wrap=2)
        self.tube("dragonscale", [J["E"], J["E"].lerp(J["W"], 0.35), J["W"]], [r * 0.95, r * 1.0, r * 0.62], [{arm: 0.5, fore: 0.5}, fore, fore], limb, 9, wrap=2)
        self.spike(J["W"], (0.25 * q, -0.75, 0.65), r * 3.6, r * 0.5, fore, bend=(0, -0.1, -0.35))
        self.spike(J["E"], (0.1 * q, 0.9, 0.5), r * 1.9, r * 0.4, fore)
        for a, b, r0, r1, bone in ((J["S"], J["E"], 1.7, 0.95, arm), (J["E"], J["W"], 1.0, 0.65, fore)):
            d = (b - a).normalized()
            n0 = (UP - d * UP.dot(d)).normalized()
            m = int((b - a).length / (r * 1.1))
            for i in range(m):
                g = (i + 0.5) / m
                rr = r * lerp(r0, r1, g)
                for h in (-0.8, 0.0, 0.8):
                    n = n0 * math.cos(h) + d.cross(n0) * math.sin(h)
                    self.plate(a.lerp(b, g) + n * rr, n, d, rr * 0.95, r * 1.7, rr * 0.22, bone, limb)
        sag = W.get("sag", 0.06)

        def finger(i, t):
            """Point down finger i, bowed a little."""
            a, b = J["W"], J["F%d" % i]
            return a.lerp(b, t) + UP * (b - a).length * 0.07 * math.sin(math.pi * t)
        for i in range(1, 5):
            self.tube("dragonscale", [finger(i, t) for t in (0, 0.25, 0.5, 0.75, 1.0)], [r * 0.5, r * 0.36, r * 0.27, r * 0.18, r * 0.05], "wing_f%d" % i + s, (limb, tone(limb, 0.7)), 5)
            self.spike(finger(i, 0.99), J["F%d" % i] - J["W"], r * 2.0, r * 0.15, "wing_f%d" % i + s, bend=(0, 0.1, -0.25), n=4)
        rows, cols = 8, 6
        inner, outer = P["skin"], P["skin_edge"]
        tears = W.get("tears", 0.0)

        def sheet(point, weight, u0):
            """Grid of membrane, both faces."""
            for side in (1, -1):
                ids, uv, cc = [], [], []
                for a in range(rows + 1):
                    t = a / rows
                    for b in range(cols + 1):
                        k = b / cols
                        p = point(k, t)
                        ids.append(self.v(p + UP * 0.006 * P["size"] * side, weight(k, t)))
                        uv.append((u0 + k * 0.5, t * 1.6))
                        cc.append(tone(blend(inner, outer, smooth(t * 1.1 - 0.1)), (1.0 if side > 0 else 0.8) * (0.86 + 0.14 * math.sin(k * math.pi))))
                for a in range(rows):
                    for b in range(cols):
                        g = [a * (cols + 1) + b, a * (cols + 1) + b + 1, (a + 1) * (cols + 1) + b + 1, (a + 1) * (cols + 1) + b]
                        if (side * q) < 0:
                            g = g[::-1]
                        self.f([ids[x] for x in g], "dragonwing", [uv[x] for x in g], [cc[x] for x in g])

        def edge(k, i):
            """Scalloped trailing edge between two bones, ragged on the old."""
            return 1.0 - W.get("scallop", 0.16) * math.sin(math.pi * k) ** 0.8 - tears * abs(math.sin(k * 17 + i * 5.1)) * math.sin(math.pi * k)
        for i in range(1, 4):
            A, B = "wing_f%d" % i + s, "wing_f%d" % (i + 1) + s

            def point(k, t, i=i):
                t *= edge(k, i)
                p = finger(i, t).lerp(finger(i + 1, t), k)
                return p - UP * (J["F%d" % i] - J["W"]).length * sag * math.sin(math.pi * k) * t
            sheet(point, lambda k, t, A=A, B=B: {A: 1 - k, B: k} if 0 < k < 1 else {(A if k == 0 else B): 1.0}, i * 0.5)
        # Between the last finger, the arm and the flank.
        H = Vector((J["H"].x, J["H"].y, J["H"].z))

        def start(k):
            return J["W"].lerp(J["E"], k / 0.5) if k < 0.5 else J["E"].lerp(J["S"], (k - 0.5) / 0.5)

        def point(k, t):
            t *= edge(k, 7)
            e = J["F4"].lerp(H, k)
            a = start(k)
            p = a.lerp(e, t)
            if k == 0:
                p = finger(4, t)
            return p - UP * (J["F4"] - J["W"]).length * sag * 1.2 * math.sin(math.pi * k) * math.sin(math.pi * t * 0.8)

        def weight(k, t):
            near = {fore: 1.0} if k < 0.42 else ({arm: 1.0} if k > 0.58 else {fore: 0.5, arm: 0.5})
            far = {"wing_f4" + s: 1 - smooth(k), "pelvis": smooth(k) * 0.6, self.chain[self.hip + 1]: smooth(k) * 0.4}
            out = {}
            if k == 0:
                return {"wing_f4" + s: 1.0}
            for d, m in ((near, 1 - smooth(t)), (far, smooth(t))):
                for b, x in d.items():
                    out[b] = out.get(b, 0) + x * m
            return {b: x for b, x in out.items() if x > 0.01}
        sheet(point, weight, 2.0)

    # ------------------------------------------------------------ whole

    def build(self):
        self.make_rig()
        self.body()
        for q in (1, -1):
            self.leg("hind", q)
            self.leg("front", q)
            if "wing" in self.P:
                self.wing(q)
        self.head()
        if self.P.get("extra"):
            self.P["extra"](self)
        names = sorted({f[1] for f in self.faces})
        me = bpy.data.meshes.new(self.name)
        me.from_pydata(self.co, [], [f[0] for f in self.faces])
        for m in names:
            me.materials.append(bpy.data.materials.get("bld_" + m) or bpy.data.materials.new("bld_" + m))
        me.uv_layers.new(name="UVMap")
        me.color_attributes.new("paint", "BYTE_COLOR", "CORNER")
        uv, col = me.uv_layers["UVMap"], me.color_attributes["paint"]
        for p, (idx, m, uvs, cols) in zip(me.polygons, self.faces):
            p.material_index = names.index(m)
            p.use_smooth = m != "aether" and p.index not in self.flat
            for li, t, c in zip(p.loop_indices, uvs, cols):
                uv.data[li].uv = t
                col.data[li].color_srgb = (*[min(1.0, x) for x in c], 1.0)
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        groups = {b.name: ob.vertex_groups.new(name=b.name) for b in self.rig.data.bones}
        for i, w in enumerate(self.w):
            tot = sum(w.values())
            for b, x in w.items():
                groups[b].add([i], x / tot, "REPLACE")
        ob.parent = self.rig
        ob.modifiers.new("Armature", "ARMATURE").object = self.rig
        self.obj = ob
        print("built", self.name, "tris", sum(len(f[0]) - 2 for f in self.faces), "bones", len(self.rig.data.bones), "materials", names)
        return self

    def clips(self):
        ns = {}
        exec(open(os.path.join(HERE, "keyframe_clips.py"), encoding="utf-8").read(), ns)
        cl = {"KC": ns, "D": self}
        exec(open(os.path.join(HERE, "clips_dragon.py"), encoding="utf-8").read(), cl)
        self.actions = cl["build_actions"]()

    def export(self):
        rig = self.rig
        ad = rig.animation_data or rig.animation_data_create()
        for name, act in self.actions.items():
            tr = ad.nla_tracks.new()
            tr.name = name
            tr.strips.new(name, int(act.frame_range[0]), act).name = name
        ad.action = None
        for o in bpy.context.view_layer.objects:
            o.select_set(o in (rig, self.obj))
        bpy.context.view_layer.objects.active = rig
        path = os.path.abspath(os.path.join(OUT, "dragon_" + self.name + ".glb"))
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, use_active_scene=True, export_yup=True, export_apply=True, export_vertex_color="ACTIVE",
                                  export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=True, export_def_bones=False)
        print("exported", path, os.path.getsize(path) // 1024, "KB")


# ---------------------------------------------------------------- the four

def elder(d):
    """Aether in its seams, and old steel still in the hide."""
    P = d.P
    rnd = d.rnd
    # Broken harpoons.
    for u, a, l in ((7.2, 0.95, 2.4), (8.3, -0.9, 1.9), (5.4, -0.8, 1.7)):
        s, dr = d.trunk(u)
        up = (UP - dr * UP.dot(dr)).normalized()
        side = dr.cross(up).normalized()
        n = up * math.cos(a) + side * math.sin(a)
        p = Vector(s[:3]) + side * math.sin(a) * s[3] + up * math.cos(a) * s[4]
        w = d.trunk_w(u)
        n = (n - dr * 0.35).normalized()
        d.tube("metal", [p - n * 0.2, p + n * l * 0.4, p + n * l], [0.05, 0.05, 0.05], w, (0.50, 0.34, 0.24), 6)
        d.tube("metal", [p + n * l * 0.9, p + n * (l * 0.9 + 0.12)], [0.11, 0.11], w, (0.72, 0.52, 0.27), 8)
    # Aether running in the seams of the flank.
    for i in range(26):
        u = rnd.uniform(4.0, 11.6)
        s, dr = d.trunk(u)
        up = (UP - dr * UP.dot(dr)).normalized()
        side = dr.cross(up).normalized() * rnd.choice((1, -1))
        a = rnd.uniform(0.7, 1.75)
        w = d.trunk_w(u)
        pts = []
        for k in range(4):
            aa, uu = a + 0.16 * k, u - 0.07 * k + rnd.uniform(-0.03, 0.03)
            s2, _ = d.trunk(uu)
            h = s2[4] if math.cos(aa) > 0 else s2[5]
            pts.append(Vector(s2[:3]) + side * math.sin(aa) * s2[3] * 1.04 + up * math.cos(aa) * h * 1.04)
        d.tube("aether", pts, [0.008, 0.032, 0.028, 0.006], w, (1, 1, 1), 4)


def antler(t0, x0, k=1.0):
    """A branching antler as horn specs."""
    main = [(t0, x0, 0.15), (t0 - 0.22, x0 + 0.20 * k, 0.42 * k), (t0 - 0.52, x0 + 0.30 * k, 0.72 * k), (t0 - 0.62, x0 + 0.24 * k, 1.12 * k)]
    return [{"pts": main, "r": 0.062, "steps": 8},
            {"pts": [main[1], (t0 - 0.06, x0 + 0.34 * k, 0.62 * k), (t0 + 0.04, x0 + 0.36 * k, 0.86 * k)], "r": 0.036, "steps": 4},
            {"pts": [main[2], (t0 - 0.72, x0 + 0.46 * k, 0.86 * k), (t0 - 0.96, x0 + 0.52 * k, 0.98 * k)], "r": 0.036, "steps": 4},
            {"pts": [(t0 - 0.40, x0 + 0.27 * k, 0.60 * k), (t0 - 0.34, x0 + 0.40 * k, 0.86 * k), (t0 - 0.38, x0 + 0.44 * k, 1.06 * k)], "r": 0.028, "steps": 4, "mat": "aether", "col": (1, 1, 1), "n": 5}]


BREED = {
    "hip": 6, "spines": 2,
    "body": [(0, 12.6, .55, .05, .06, .05), (0, 10.8, .62, .17, .19, .16), (0, 8.8, .92, .31, .34, .29), (0, 6.8, 1.45, .47, .50, .44), (0, 4.9, 2.05, .66, .66, .60), (0, 3.2, 2.62, .86, .80, .80), (0, 1.8, 2.95, .95, .86, .92),
             (0, .3, 3.20, .92, .86, 1.0), (0, -1.15, 3.80, 1.14, 1.10, 1.35), (0, -2.25, 4.75, 1.02, .98, 1.12), (0, -2.95, 5.85, .78, .78, .82), (0, -3.35, 6.95, .63, .66, .65), (0, -3.90, 7.85, .54, .56, .53), (0, -4.80, 8.35, .46, .50, .45)],
    "hind": {"joints": [(.86, 1.9, 2.85, 1.05), (1.62, .60, 2.0, .56), (1.52, 2.15, 1.08, .37), (1.62, 1.55, .22, .34)], "toe": .86, "toes": 3, "spur": .5},
    "front": {"joints": [(1.02, -1.55, 3.90, .88), (1.98, -.70, 2.45, .60), (1.76, -1.95, 1.12, .39), (1.84, -2.45, .22, .35)], "toe": .92, "toes": 3, "spur": .6, "thumb": True},
    "wing": {"S": (.80, -1.0, 4.75), "E": (3.3, .35, 6.9), "W": (5.3, -1.7, 8.2), "F1": (13.2, -1.2, 7.9), "F2": (12.7, 3.0, 7.0), "F3": (10.2, 6.2, 6.0), "F4": (6.3, 7.2, 5.0), "H": (.62, 2.3, 3.55)},
    "heart": (8.75, .62, .62),
}


def grown(k, neck=1.0, tail=1.0, bulk=1.0, legs=1.0, wing=1.0, **more):
    """The breed's plan at another age: k scales the whole, the rest its parts."""
    drop = BREED["body"][BREED["hip"]][2] * (legs - 1)
    c, h = Vector(BREED["body"][9][:3]), Vector(BREED["body"][BREED["hip"]][:3])
    body = []
    for i, st in enumerate(BREED["body"]):
        p = Vector(st[:3])
        if i > 9:
            p = c + (p - c) * neck
        elif i < BREED["hip"]:
            p.y = h.y + (p.y - h.y) * tail
        thick = lerp(bulk, 1.0, 0.5 if i > 10 else 0.0)
        body.append((0, p.y * k, (p.z + drop * min(1.0, i / BREED["hip"])) * k, *[v * k * thick for v in st[3:]]))
    out = {"size": 3.0 * k, "hip": BREED["hip"], "spines": BREED["spines"], "body": body, "heart": BREED["heart"], "sides": 18, "rings": 60, "wrap": 4}
    for part in ("hind", "front"):
        L = dict(BREED[part])
        L["joints"] = [(x * k * lerp(1, bulk, .5), y * k, (z + drop * f) * k, r * k * bulk) for (x, y, z, r), f in zip(L["joints"], (1, .7, .35, 0))]
        L["toe"], L["spur"] = L["toe"] * k, L["spur"] * k
        out[part] = L
    S = Vector(BREED["wing"]["S"])
    J = {}
    for n, p in BREED["wing"].items():
        v = Vector(p)
        if n not in ("S", "H"):
            v = S + (v - S) * wing
        J[n] = tuple(((v + Vector((0, 0, drop))) * k))
    out["wing"] = {"joints": J, "r": .25 * k, "scallop": .26, **more.pop("wings", {})}
    out.update(more)
    return out


def horns(*sets):
    return [{"pts": p, "r": r, "steps": n} for p, r, n in sets]


GREAT = [(.12, .13, .20), (-.08, .19, .42), (-.36, .27, .58), (-.72, .27, .74), (-1.02, .18, 1.02)]
SECOND = [(.04, .20, .12), (-.20, .33, .20), (-.46, .38, .32), (-.62, .35, .46)]
BROWS = [(.30, .19, .17), (.20, .24, .27), (.06, .25, .33)]

PLANS = {
    # The common kind: squat, thick-necked, short in the wing, bronze under old mud.
    "drake": grown(.44, neck=.80, tail=.88, bulk=1.12, legs=.94, wing=.80, seed=11, plate_cols=8,
        head={"length": 1.02, "pitch": 24, "wide": 1.14, "tall": .96, "tooth": 1.15, "eye": 1.1, "mask": .35,
              "horns": horns(([(.10, .14, .18), (-.12, .22, .32), (-.38, .27, .38), (-.58, .24, .52)], .075, 7), (SECOND[:3], .042, 5), (BROWS, .028, 4))},
        crest=[(.6, 8.6, 18, .22, "spike"), (9.0, 12.6, 9, .20, "spike")], band=(4.2, .55),
        back=(.33, .22, .13), flank=(.58, .40, .23), stripe=(.14, .09, .06), belly=(.66, .50, .32), foot=(.24, .16, .11), mask=(.30, .19, .11), horn=(.74, .66, .50), edge=(.93, .80, .56),
        skin=(.72, .32, .18), skin_edge=(.44, .22, .13), mouth=(.42, .10, .08), eye="molten"),
    # Rangy and quick, all neck and wing, still in its green.
    "young_dragon": grown(.62, neck=1.10, tail=1.0, bulk=.86, legs=1.06, wing=1.02, seed=12, plate_cols=9,
        head={"length": 1.18, "pitch": 26, "wide": .94, "tall": .96, "tooth": 1.0, "eye": 1.1, "mask": .4,
              "horns": horns(([(.12, .13, .19), (-.10, .18, .36), (-.38, .22, .48), (-.70, .20, .62)], .060, 7), (SECOND[:3], .034, 5), (BROWS[:2], .024, 3))},
        crest=[(.6, 8.8, 22, .30, "spike"), (9.2, 12.7, 12, .28, "spike")], band=(4.6, .5),
        back=(.13, .25, .22), flank=(.27, .42, .33), stripe=(.05, .10, .10), belly=(.62, .58, .40), foot=(.11, .17, .16), mask=(.10, .20, .18), horn=(.60, .56, .46), edge=(.72, .82, .62),
        skin=(.56, .48, .26), skin_edge=(.24, .32, .25), mouth=(.45, .14, .12), eye="molten"),
    # The one in the stories: red, reared up, its heart lighting the ground before it.
    "adult_dragon": grown(1.0, seed=13, plate_cols=10,
        head={"length": 2.05, "pitch": 26, "wide": 1.0, "tall": 1.0, "tooth": 1.05, "eye": .9, "mask": .45, "horns": horns((GREAT, .078, 10), (SECOND, .045, 6), (BROWS, .028, 4))},
        crest=[(.5, 8.8, 26, .62, "spike"), (9.1, 12.8, 14, .58, "spike")], band=(4.2, .45),
        back=(.28, .065, .045), flank=(.55, .15, .085), stripe=(.12, .04, .035), belly=(.60, .30, .17), foot=(.17, .06, .05), mask=(.24, .06, .045), horn=(.60, .50, .36), edge=(.95, .55, .32),
        skin=(.70, .19, .11), skin_edge=(.36, .10, .075), mouth=(.42, .09, .07), eye="molten"),
    # Kin of the red one, one of each left: rain blue, dusk purple, and old gold.
    "blue_dragon": grown(.94, neck=1.08, tail=1.06, bulk=.94, legs=1.03, wing=1.06, seed=15, plate_cols=10,
        head={"length": 1.92, "pitch": 26, "wide": .95, "tall": .98, "tooth": 1.0, "eye": .95, "mask": .45,
              "horns": horns(([(.12, .13, .20), (-.14, .22, .34), (-.46, .30, .40), (-.84, .30, .40), (-1.14, .22, .52)], .070, 9), (SECOND, .042, 6), (BROWS, .026, 4))},
        crest=[(.5, 8.8, 26, .66, "spike"), (9.1, 12.8, 14, .62, "spike")], band=(4.4, .45),
        back=(.06, .12, .22), flank=(.15, .28, .44), stripe=(.03, .05, .10), belly=(.52, .55, .54), foot=(.06, .09, .15), mask=(.06, .11, .20), horn=(.62, .62, .58), edge=(.62, .80, .92),
        skin=(.30, .44, .58), skin_edge=(.14, .22, .34), mouth=(.40, .12, .14), eye="molten"),
    "purple_dragon": grown(.98, neck=.94, tail=1.10, bulk=1.08, legs=.97, wing=.94, seed=16, plate_cols=10, wings={"tears": .12, "scallop": .30},
        head={"length": 2.0, "pitch": 24, "wide": 1.08, "tall": 1.0, "tooth": 1.15, "eye": .9, "mask": .4,
              "horns": horns(([(.12, .14, .20), (.02, .28, .36), (-.18, .40, .56), (-.44, .40, .80)], .082, 9), (SECOND, .050, 6), (BROWS, .030, 4))},
        crest=[(.5, 8.8, 20, .74, "spike"), (9.1, 12.8, 11, .66, "spike")], band=(3.8, .5),
        back=(.17, .08, .20), flank=(.36, .18, .40), stripe=(.08, .04, .10), belly=(.52, .38, .42), foot=(.12, .06, .14), mask=(.16, .07, .18), horn=(.48, .42, .40), edge=(.80, .60, .84),
        skin=(.52, .20, .40), skin_edge=(.26, .10, .24), mouth=(.42, .10, .16), eye="molten"),
    "gold_dragon": grown(1.24, neck=1.10, tail=1.14, bulk=1.04, wing=1.04, seed=17, plate_cols=10,
        head={"length": 2.6, "pitch": 26, "wide": 1.04, "tall": 1.02, "tooth": 1.0, "eye": .85, "mask": .4,
              "horns": horns((GREAT, .088, 10), ([(.06, .20, .10), (-.22, .36, .22), (-.56, .44, .30), (-.88, .42, .44)], .058, 7), (BROWS, .030, 4))},
        crest=[(.5, 8.8, 24, .80, "spike"), (9.1, 12.8, 13, .74, "spike")], band=(3.4, .45),
        back=(.36, .24, .08), flank=(.66, .47, .17), stripe=(.18, .11, .05), belly=(.72, .60, .38), foot=(.24, .16, .08), mask=(.32, .20, .07), horn=(.78, .72, .60), edge=(1.0, .88, .52),
        skin=(.74, .44, .18), skin_edge=(.44, .25, .10), mouth=(.42, .12, .08), eye="molten"),
    # Older than the roads: black, torn in the wing, and its heart has gone over to Aether.
    "elder_wyrm": grown(1.42, neck=1.16, tail=1.22, bulk=1.02, wing=.96, seed=14, plate_cols=11, wings={"tears": .30, "scallop": .30}, glow="aether",
        head={"length": 3.05, "pitch": 26, "wide": 1.0, "tall": 1.02, "tooth": .95, "eye": .85, "mask": .4,
              "horns": antler(.12, .13) + horns((SECOND, .048, 6), (BROWS, .030, 4), ([(.0, .20, .0), (-.22, .36, -.02), (-.50, .42, .06), (-.72, .38, .20)], .040, 6))},
        crest=[(.5, 6.6, 20, .95, "spike"), (6.8, 9.2, 8, 1.35, "crystal"), (9.5, 12.8, 13, .85, "spike")], band=(3.0, .4),
        back=(.10, .095, .12), flank=(.23, .21, .25), stripe=(.04, .04, .06), belly=(.34, .31, .34), foot=(.09, .085, .10), mask=(.17, .16, .19), horn=(.52, .48, .44), edge=(.72, .68, .74),
        skin=(.36, .24, .42), skin_edge=(.18, .16, .22), mouth=(.28, .14, .30), eye="aether", extra=elder),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in [a for a in args if a in PLANS] or PLANS:
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
        d = Dragon(name, PLANS[name]).build()
        d.clips()
        d.export()


main()
