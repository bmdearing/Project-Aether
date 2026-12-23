"""The four dragons: Drake, Young Dragon, Adult Dragon, Elder Wyrm. Original designs, code-built.

Run headless:  blender -b --factory-startup --python tools/blender/build_dragons.py -- [drake young_dragon adult_dragon elder_wyrm]
Writes assets/models/creatures/dragon_<name>.glb with rig and clips (clips_dragon.py). Its .import file needs
import_script/path = res://tools/building_post_import.gd, which swaps in the shared materials.

Each is a plan: stations (x, y, z, half width, height above, depth below) from the tail's tip to the skull,
joints for the legs and wings, a head and colours. Metres, facing -Y, left is +X, feet on z 0. Skins are tiled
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
            return "dragonbelly" if j in plates and us[i] > 1.2 else "dragonscale"

        def colour(i, j):
            if cos[j] < -0.74 and us[i] > 1.2:
                return P["belly"]
            return self.hide(ys[i], cos[j])
        self.loft(mat, rings, ws, colour, wrap=P.get("wrap", 3))
        # Belly plates take the texture straight across instead of round.
        lo, hi = min(plates), max(plates) + 1
        for q in self.faces:
            if q[1] == "dragonbelly":
                q[2][:] = [((uv[0] / P.get("wrap", 3) * n - lo) / (hi - lo), uv[1] * 0.55) for uv in q[2]]
        self.crest()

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
        skull = [(-0.16, 0.13, 0.10, 0.10), (0.0, 0.205, 0.17, 0.13), (0.14, 0.235, 0.20, 0.12), (0.30, 0.215, 0.205, 0.10), (0.42, 0.165, 0.165, 0.085),
                 (0.56, 0.130, 0.115, 0.075), (0.74, 0.118, 0.100, 0.070), (0.88, 0.112, 0.105, 0.070), (0.97, 0.085, 0.080, 0.055), (1.02, 0.040, 0.035, 0.030)]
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
        # Lower jaw, a shallow trough hinged under the cheek.
        jaw = [(0.02, 0.17, 0.05, 0.09), (0.18, 0.185, 0.03, 0.10), (0.36, 0.15, 0.015, 0.085), (0.56, 0.115, 0.01, 0.068), (0.76, 0.105, 0.012, 0.062), (0.90, 0.085, 0.015, 0.058), (0.97, 0.045, 0.01, 0.035)]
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
            c = self.hp(0.37, q * 0.208 * wd, 0.066 * ht)
            self.tube(P["eye"], [c - f * 0.062 * L * e, c - f * 0.030 * L * e, c + f * 0.03 * L * e, c + f * 0.062 * L * e], [0.006 * L, 0.044 * L * e, 0.044 * L * e, 0.006 * L], "Head", P.get("eye_tint", (1, 1, 1)), 8, 0.8)
            self.tube("bone", [c - f * 0.004 * L + Vector((q * 0.036 * L * e, 0, 0)) - u * 0.040 * L * e, c - f * 0.004 * L + Vector((q * 0.036 * L * e, 0, 0)) + u * 0.040 * L * e], [0.009 * L * e, 0.009 * L * e], "Head", (0.03, 0.02, 0.02), 4)
            brow = P["mask"]
            self.tube("dragonscale", [self.hp(0.10, q * 0.20 * wd, 0.15 * ht), self.hp(0.26, q * 0.205 * wd, 0.158 * ht), self.hp(0.40, q * 0.180 * wd, 0.135 * ht), self.hp(0.53, q * 0.115 * wd, 0.098 * ht)],
                      [0.03 * L, 0.052 * L, 0.044 * L, 0.012 * L], "Head", (tone(brow, 0.8), brow), 7)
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
        sag = W.get("sag", 0.06)

        def finger(i, t):
            """Point down finger i, bowed a little."""
            a, b = J["W"], J["F%d" % i]
            return a.lerp(b, t) + UP * (b - a).length * 0.07 * math.sin(math.pi * t)
        for i in range(1, 5):
            self.tube("dragonscale", [finger(i, t) for t in (0, 0.25, 0.5, 0.75, 1.0)], [r * 0.5, r * 0.36, r * 0.27, r * 0.18, r * 0.05], "wing_f%d" % i + s, (limb, tone(limb, 0.7)), 5)
            self.spike(finger(i, 0.99), J["F%d" % i] - J["W"], r * 1.1, r * 0.12, "wing_f%d" % i + s, n=4)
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
            p.use_smooth = m != "aether"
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

def frill(d):
    """The drake's neck fan: spines with skin between, either side of the skull."""
    L = d.P["head"]["length"]
    for q in (1, -1):
        root = [d.hp(0.02, q * 0.17, 0.12 - 0.085 * i) for i in range(5)]
        tips = [d.hp(-0.40 - 0.05 * math.sin(i * 1.1), q * (0.36 + 0.13 * math.sin(math.pi * (i + 0.6) / 5)), 0.48 - 0.205 * i) for i in range(5)]
        for a, b in zip(root, tips):
            d.tube("bone", [a, a.lerp(b, 0.5), b], [0.028 * L, 0.02 * L, 0.004], "Head", (tone(d.P["horn"], 0.6), d.P["horn"]), 5)
        for i in range(4):
            for side in (1, -1):
                pts = [root[i], root[i + 1], tips[i + 1].lerp(root[i + 1], 0.08), (tips[i] + tips[i + 1]) / 2 * 0.86 + (root[i] + root[i + 1]) / 2 * 0.14, tips[i].lerp(root[i], 0.08)]
                off = Vector((0, 0.004 * side, 0))
                ids = [d.v(p + off, "Head") for p in pts]
                cc = [d.P["skin"], d.P["skin"], d.P["skin_edge"], d.P["skin_edge"], d.P["skin_edge"]]
                uv = [(0, 0), (0.25, 0), (0.25, 0.5), (0.12, 0.45), (0, 0.5)]
                if side * q > 0:
                    ids, cc, uv = ids[::-1], cc[::-1], uv[::-1]
                d.f(ids, "dragonwing", uv, cc)


def embers(d):
    """Heat showing between the adult's throat and chest plates."""
    for u in (6.35, 6.7, 7.05, 7.4, 7.75, 8.1):
        s, dr = d.trunk(u)
        up = (UP - dr * UP.dot(dr)).normalized()
        side = dr.cross(up).normalized()
        w = d.trunk_w(u)
        for q in (1, -1):
            row = []
            for a in (2.02, 2.25, 2.48):
                row.append(Vector(s[:3]) + side * q * math.sin(a) * s[3] * 1.0 + up * math.cos(a) * s[5] * 1.0)
            c = Vector(s[:3])
            for p0, p1 in zip(row, row[1:]):
                n = ((p0 + p1) / 2 - c).normalized() * 0.018
                t = dr * 0.055 * (1 if p0 is row[0] else 0.6)
                ids = [p0 + n - t, p1 + n - t, p1 + n + t, p0 + n + t]
                nn = (ids[1] - ids[0]).cross(ids[2] - ids[0])
                if nn.dot(n) < 0:
                    ids = ids[::-1]
                d.f([d.v(p, w) for p in ids], "molten", [(0, 0), (0.2, 0), (0.2, 0.2), (0, 0.2)], [(1, 1, 1)] * 4)


def elder(d):
    """Beard, whiskers and antlers of Aether; old steel still in the hide."""
    P = d.P
    rnd = d.rnd
    for q in (1, -1):
        d.horn({"pts": [(0.90, 0.08, 0.02), (0.95, 0.40, 0.02), (0.62, 0.72, -0.18), (0.22, 0.95, -0.42)], "r": 0.022, "mat": "dragonwing", "col": P["skin_edge"], "steps": 9, "n": 5}, q)
        for t, x, z, l in ((0.10, 0.12, -0.16, 0.42), (0.24, 0.12, -0.17, 0.52), (0.40, 0.09, -0.165, 0.46), (0.56, 0.07, -0.155, 0.36), (0.72, 0.05, -0.15, 0.27)):
            d.horn({"pts": [(t, x, z), (t - 0.08, x * 1.35, z - l * 0.5), (t - 0.24, x * 1.1, z - l)], "r": 0.03, "mat": "dragonwing", "col": P["skin_edge"], "steps": 4, "n": 5, "bone": "jaw"}, q)
    # Broken harpoons.
    for u, a, l in ((6.4, 0.75, 1.9), (7.35, -0.6, 1.5), (5.2, -0.8, 1.3)):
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
        u = rnd.uniform(3.4, 11.6)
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
            pts.append(Vector(s2[:3]) + side * math.sin(aa) * s2[3] * 1.012 + up * math.cos(aa) * h * 1.012)
        d.tube("aether", pts, [0.008, 0.032, 0.028, 0.006], w, (1, 1, 1), 4)


def antler(t0, x0, k=1.0):
    """A branching antler as horn specs."""
    main = [(t0, x0, 0.15), (t0 - 0.22, x0 + 0.20 * k, 0.42 * k), (t0 - 0.52, x0 + 0.30 * k, 0.72 * k), (t0 - 0.62, x0 + 0.24 * k, 1.12 * k)]
    return [{"pts": main, "r": 0.062, "steps": 8},
            {"pts": [main[1], (t0 - 0.06, x0 + 0.34 * k, 0.62 * k), (t0 + 0.04, x0 + 0.36 * k, 0.86 * k)], "r": 0.036, "steps": 4},
            {"pts": [main[2], (t0 - 0.72, x0 + 0.46 * k, 0.86 * k), (t0 - 0.96, x0 + 0.52 * k, 0.98 * k)], "r": 0.036, "steps": 4},
            {"pts": [(t0 - 0.40, x0 + 0.27 * k, 0.60 * k), (t0 - 0.34, x0 + 0.40 * k, 0.86 * k), (t0 - 0.38, x0 + 0.44 * k, 1.06 * k)], "r": 0.028, "steps": 4, "mat": "aether", "col": (1, 1, 1), "n": 5}]


PLANS = {
    # Low, broad, wingless; all jaw and frill.
    "drake": {
        "seed": 11, "size": 1.0, "hip": 4, "wrap": 3, "rings": 34, "sides": 14,
        "body": [(0, 3.55, .20, .03, .03, .03), (0, 2.85, .27, .10, .11, .09), (0, 2.1, .45, .18, .19, .16), (0, 1.45, .66, .28, .29, .25), (0, .85, .84, .42, .36, .36), (0, .1, .86, .52, .36, .44),
                 (0, -.65, .93, .50, .42, .44), (0, -1.15, 1.02, .34, .34, .33), (0, -1.55, 1.13, .25, .26, .24), (0, -1.9, 1.20, .22, .22, .20)],
        "hind": {"joints": [(.34, .85, .86, .31), (.66, .48, .62, .19), (.66, .95, .30, .105), (.68, .74, .075, .095)], "toe": .25, "toes": 3, "spur": .16},
        "front": {"joints": [(.36, -.75, .92, .27), (.72, -.48, .62, .16), (.70, -.78, .27, .105), (.72, -.92, .075, .095)], "toe": .24, "toes": 3, "spur": .2},
        "head": {"length": 1.0, "pitch": 12, "wide": 1.22, "tall": .92, "snout": 1.25, "tooth": 1.15, "mask": .55,
                 "horns": [{"pts": [(.06, .17, .13), (-.16, .27, .22), (-.38, .30, .20)], "r": .05}, {"pts": [(.98, .07, .07), (1.02, .08, .16), (.96, .08, .23)], "r": .03, "steps": 4}],
                 "mid_horns": [{"pts": [(.84, 0, .09), (.86, 0, .22), (.78, 0, .32)], "r": .045, "steps": 5}]},
        "crest": [(.7, 7.3, 22, .17, "spike")], "band": (6.0, .55),
        "back": (.54, .37, .21), "flank": (.80, .60, .35), "stripe": (.17, .11, .08), "belly": (.80, .68, .48), "foot": (.40, .28, .19), "mask": (.34, .20, .12), "horn": (.82, .74, .60),
        "skin": (.62, .20, .10), "skin_edge": (.93, .52, .14), "fin": (.8, .4, .15), "mouth": (.45, .12, .11), "eye": "molten", "extra": frill},
    # Long-legged and slight, wings it has not grown into.
    "young_dragon": {
        "seed": 12, "size": 1.6, "hip": 5, "wrap": 3, "rings": 44, "sides": 14,
        "body": [(0, 5.1, .95, .03, .03, .03), (0, 4.2, .88, .08, .09, .08), (0, 3.2, 1.0, .13, .14, .12), (0, 2.3, 1.25, .19, .20, .18), (0, 1.5, 1.52, .28, .28, .26), (0, .85, 1.70, .37, .34, .35), (0, .15, 1.74, .37, .33, .39),
                 (0, -.60, 1.84, .43, .38, .52), (0, -1.12, 2.06, .31, .32, .38), (0, -1.55, 2.42, .22, .23, .24), (0, -1.86, 2.88, .175, .185, .18), (0, -2.22, 3.22, .155, .165, .155), (0, -2.62, 3.32, .145, .155, .14)],
        "hind": {"joints": [(.30, .85, 1.60, .35), (.52, .32, 1.16, .185), (.50, .98, .62, .095), (.52, .72, .085, .09)], "toe": .30, "toes": 3, "spur": .18},
        "front": {"joints": [(.32, -.68, 1.66, .28), (.52, -.36, 1.18, .14), (.50, -.70, .60, .085), (.52, -.88, .08, .08)], "toe": .27, "toes": 3, "spur": .16},
        "wing": {"joints": {"S": (.26, -.62, 2.14), "E": (1.35, -.15, 2.95), "W": (2.15, -.95, 3.40), "F1": (5.0, -.75, 3.35), "F2": (4.9, .95, 3.05), "F3": (3.95, 2.2, 2.75), "F4": (2.5, 2.7, 2.45), "H": (.22, .95, 1.95)}, "r": .095},
        "head": {"length": .86, "pitch": 14, "wide": .95, "tall": 1.0, "eye": 1.35, "tooth": .8, "mask": .5,
                 "horns": [{"pts": [(.05, .13, .15), (-.18, .19, .25), (-.42, .20, .27), (-.60, .17, .36)], "r": .048}, {"pts": [(.02, .20, 0), (-.14, .28, .0), (-.28, .31, .05)], "r": .026, "steps": 4},
                           {"pts": [(.06, .18, -.12), (-.08, .25, -.17), (-.2, .27, -.16)], "r": .022, "steps": 4}]},
        "crest": [(.5, 11.3, 32, .24, "fin")], "band": (5.0, .45),
        "back": (.14, .42, .42), "flank": (.32, .66, .57), "stripe": (.05, .15, .19), "belly": (.86, .82, .60), "foot": (.15, .30, .31), "mask": (.10, .30, .34), "horn": (.70, .66, .56),
        "skin": (.16, .42, .42), "skin_edge": (.72, .58, .26), "fin": (.80, .60, .22), "mouth": (.50, .20, .20), "eye": "molten"},
    # The classic, grown heavy: deep chest, a crown of horns, heat in its throat.
    "adult_dragon": {
        "seed": 13, "size": 3.0, "hip": 5, "wrap": 4, "rings": 52, "sides": 18,
        "body": [(0, 9.2, 1.0, .05, .05, .05), (0, 7.6, 1.0, .17, .18, .16), (0, 6.0, 1.28, .30, .32, .28), (0, 4.4, 1.80, .48, .50, .46), (0, 3.0, 2.42, .70, .68, .68), (0, 1.8, 2.85, .95, .86, .92), (0, .35, 2.92, 1.00, .84, 1.05),
                 (0, -1.25, 3.12, 1.16, 1.02, 1.36), (0, -2.35, 3.62, .86, .86, 1.0), (0, -3.10, 4.40, .60, .62, .64), (0, -3.60, 5.30, .47, .50, .49), (0, -4.25, 6.02, .41, .44, .41), (0, -5.05, 6.22, .38, .40, .36)],
        "hind": {"joints": [(.78, 1.8, 2.72, .92), (1.36, .65, 1.98, .50), (1.30, 2.10, 1.05, .26), (1.36, 1.55, .20, .25)], "toe": .78, "toes": 3, "spur": .5},
        "front": {"joints": [(.86, -1.40, 2.85, .78), (1.40, -.60, 1.98, .42), (1.34, -1.40, 1.0, .25), (1.40, -1.76, .18, .235)], "toe": .72, "toes": 4, "spur": .55},
        "wing": {"joints": {"S": (.72, -1.35, 3.95), "E": (3.0, -.15, 5.7), "W": (4.8, -2.0, 6.7), "F1": (11.4, -1.7, 6.6), "F2": (11.0, 2.0, 6.0), "F3": (9.0, 4.9, 5.4), "F4": (5.7, 5.9, 4.7), "H": (.62, 2.1, 3.45)}, "r": .23, "scallop": .2},
        "head": {"length": 1.95, "pitch": 16, "wide": 1.0, "tall": 1.0, "eye": .85, "tooth": 1.05, "mask": .6,
                 "horns": [{"pts": [(.06, .14, .16), (-.20, .24, .30), (-.52, .30, .33), (-.84, .26, .52)], "r": .070, "steps": 8}, {"pts": [(.02, .19, .07), (-.22, .33, .10), (-.46, .38, .16)], "r": .042},
                           {"pts": [(.03, .20, -.04), (-.16, .32, -.08), (-.34, .36, -.05)], "r": .034, "steps": 4}, {"pts": [(.08, .18, -.13), (-.06, .26, -.22), (-.20, .28, -.25)], "r": .028, "steps": 4},
                           {"pts": [(.30, .19, .16), (.20, .23, .25), (.08, .23, .30)], "r": .026, "steps": 4}],
                 "mid_horns": [{"pts": [(.90, 0, .10), (.90, 0, .18), (.83, 0, .25)], "r": .032, "steps": 4}, {"pts": [(.12, 0, -.19), (.04, 0, -.32), (-.08, 0, -.38)], "r": .03, "steps": 4, "bone": "jaw"}]},
        "crest": [(.6, 5.2, 16, .62, "spike"), (5.4, 11.7, 21, .72, "spike")], "band": (4.2, .5),
        "back": (.42, .10, .075), "flank": (.72, .20, .12), "stripe": (.17, .06, .055), "belly": (.88, .64, .40), "foot": (.26, .11, .09), "mask": (.30, .085, .07), "horn": (.56, .48, .40),
        "skin": (.78, .22, .11), "skin_edge": (.40, .10, .07), "fin": (.4, .1, .06), "mouth": (.42, .09, .07), "eye": "molten", "extra": embers},
    # No wings any more: thirty metres of it, grown into the world it slept under.
    "elder_wyrm": {
        "seed": 14, "size": 4.2, "hip": 6, "spines": 3, "wrap": 4, "rings": 72, "sides": 18,
        "body": [(-2.6, 17.0, .30, .07, .07, .07), (-1.3, 15.0, .42, .27, .28, .26), (1.0, 13.0, .62, .46, .47, .45), (2.1, 10.6, .84, .66, .68, .64), (1.3, 8.2, 1.08, .86, .88, .82), (.2, 6.1, 1.36, 1.02, 1.02, .98),
                 (0, 4.1, 1.66, 1.18, 1.12, 1.10), (0, 2.0, 1.84, 1.24, 1.16, 1.18), (0, -.1, 1.92, 1.24, 1.16, 1.20), (0, -2.1, 2.10, 1.30, 1.24, 1.32), (0, -3.6, 2.75, 1.10, 1.12, 1.18), (0, -4.6, 3.95, .88, .92, .92),
                 (0, -5.0, 5.35, .76, .80, .78), (0, -5.5, 6.65, .68, .72, .69), (0, -6.5, 7.45, .62, .66, .62), (0, -7.6, 7.6, .57, .60, .55)],
        "hind": {"joints": [(.95, 4.1, 1.70, .84), (1.95, 3.5, 1.45, .50), (1.95, 4.5, .74, .32), (2.05, 3.95, .20, .30)], "toe": .85, "toes": 4, "spur": .5},
        "front": {"joints": [(1.0, -2.0, 2.05, .88), (2.05, -1.5, 1.62, .52), (2.0, -2.35, .82, .32), (2.10, -2.75, .20, .30)], "toe": .88, "toes": 4, "spur": .6},
        "head": {"length": 2.9, "pitch": 14, "wide": .92, "tall": .95, "snout": .95, "eye": .8, "tooth": .85, "mask": .45,
                 "horns": antler(.10, .13) + [{"pts": [(.03, .20, -.02), (-.18, .33, -.05), (-.36, .36, .02)], "r": .034, "steps": 5}, {"pts": [(.30, .18, .15), (.14, .25, .27), (-.05, .27, .36)], "r": .028, "steps": 4}]},
        "crest": [(.8, 6.0, 15, .85, "spike"), (6.2, 10.2, 9, 1.5, "crystal"), (10.6, 14.6, 12, .95, "spike")], "band": (3.0, .4),
        "back": (.44, .50, .44), "flank": (.70, .73, .62), "stripe": (.15, .20, .17), "belly": (.72, .69, .58), "foot": (.40, .42, .36), "mask": (.60, .60, .52), "horn": (.66, .62, .52),
        "skin": (.35, .30, .42), "skin_edge": (.70, .68, .62), "fin": (.5, .5, .5), "mouth": (.28, .14, .30), "eye": "aether", "extra": elder},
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
