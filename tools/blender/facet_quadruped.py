"""Facet quadrupeds: WC3-style four-legged beasts with their own rig, painted atlas and
procedural clips. Loaded by facet_creatures.py (needs fk = the facet_kit namespace).

    q = Quad("Wolf", WOLF).build()          # rig + faceted body, one 512 atlas
    q.part("Ears", meshes, "fur_dark")      # extra rigid/skinned pieces before paint()
    q.paint(); q.clips(); q.export(path)

Body space: metres, facing -Y, left +X, feet on z=0. The trunk is one loft from the tail tip
to the nose through joint points J (u = 0..len(J)-1 in joint units); legs are lofts down
their joints, sunk into the trunk at the top, as WC3 beasts are built (parts intersect).
Weights are written per ring, blended across joints.
"""
import math
import os
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Quaternion, Vector

TRUNK_BONES = ["tail_03", "tail_02", "tail_01", "pelvis", "pelvis", "spine_01", "spine_02", "neck_01", "Head"]
LEG_BONES = {"hind": ("thigh", "calf", "foot"), "front": ("upperarm", "lowerarm", "hand")}
FPS = 30


def _v(p):
    return Vector(p)


class Part:
    """Raw piece: vertices with weights and st, faces with an outward hint."""

    def __init__(self, name, mat, chart):
        self.name, self.mat, self.chart = name, mat, chart
        self.co, self.w, self.st, self.faces, self.fmat = [], [], [], [], []

    def v(self, co, w, st):
        self.co.append(Vector(co))
        self.w.append(dict(w))
        self.st.append(tuple(st))
        return len(self.co) - 1

    def f(self, idx, out, mat=None):
        a, b, c = (self.co[i] for i in idx[:3])
        if (b - a).cross(c - a).dot(Vector(out)) < 0:
            idx = list(reversed(idx))
        self.faces.append(list(idx))
        self.fmat.append(mat or self.mat)


def ring_frame(tangent):
    t = tangent.normalized()
    up = Vector((0, 0, 1))
    up = (up - t * up.dot(t))
    if up.length < 1e-4:
        up = Vector((0, -1, 0)) - t * t.dot(Vector((0, -1, 0)))
    up.normalize()
    side = t.cross(up).normalized()
    return side, up


class Quad:
    def __init__(self, name, plan, fk):
        self.name, self.P, self.fk = name, plan, fk
        self.parts = []
        self.size = 512

    # --- skeleton -------------------------------------------------------------------
    def joints(self):
        P = self.P
        return [_v(p) for p in P["spine"]]

    def bone_list(self):
        J = self.joints()
        P = self.P
        b = [("root", Vector((0, 0, 0)), Vector((0, 0, 0.25)), None),
             ("pelvis", J[4], J[5], "root"), ("spine_01", J[5], J[6], "pelvis"), ("spine_02", J[6], J[7], "spine_01"),
             ("neck_01", J[7], J[8], "spine_02"), ("Head", J[8], J[9], "neck_01"),
             ("jaw", _v(P["jaw"][0]), _v(P["jaw"][1]), "Head"),
             ("tail_01", J[3], J[2], "pelvis"), ("tail_02", J[2], J[1], "tail_01"), ("tail_03", J[1], J[0], "tail_02")]
        for kind, parent in (("hind", "pelvis"), ("front", "spine_02")):
            joints = P[kind]["joints"]
            for sfx, s in (("_l", 1), ("_r", -1)):
                pts = [Vector((p[0] * s, p[1], p[2])) for p in joints[1:]]
                prev = parent
                for bn, a, c in zip(LEG_BONES[kind], pts, pts[1:]):
                    b.append((bn + sfx, a, c, prev))
                    prev = bn + sfx
        return b

    def make_rig(self):
        col = self.fk["fresh_collection"]("CHR_" + self.name)
        self.col = col
        arm = bpy.data.armatures.new(self.name + "_Armature")
        rig = bpy.data.objects.new(self.name + "_Rig", arm)
        col.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        for o in bpy.context.view_layer.objects:
            o.select_set(False)
        rig.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        ebs = {}
        for name, h, t, parent in self.bone_list():
            eb = arm.edit_bones.new(name)
            eb.head, eb.tail = h, t
            d = (t - h).normalized()
            eb.align_roll(Vector((0, -1, 0)) if abs(d.z) > 0.7 else Vector((0, 0, 1)))
            if parent:
                eb.parent = ebs[parent]
            ebs[name] = eb
        bpy.ops.object.mode_set(mode="OBJECT")
        self.rig = rig
        return rig

    # --- trunk weights ------------------------------------------------------------------
    def trunk_point(self, u):
        J = self.joints()
        k = min(int(u), len(J) - 2)
        f = u - k
        return J[k].lerp(J[k + 1], f), (J[k + 1] - J[k])

    def trunk_w(self, u):
        k = min(int(u), len(TRUNK_BONES) - 1)
        f = u - k
        w = {TRUNK_BONES[k]: 1.0}
        if f < 0.35 and k > 0:
            a = 0.5 * (0.35 - f) / 0.35
            w = {TRUNK_BONES[k]: 1 - a}
            w[TRUNK_BONES[k - 1]] = w.get(TRUNK_BONES[k - 1], 0) + a
        elif f > 0.65 and k < len(TRUNK_BONES) - 1:
            a = 0.5 * (f - 0.65) / 0.35
            w = {TRUNK_BONES[k]: 1 - a}
            w[TRUNK_BONES[k + 1]] = w.get(TRUNK_BONES[k + 1], 0) + a
        return w

    # --- body ---------------------------------------------------------------------------
    def trunk(self, n=8):
        """Loft through the stations: (u, rx, rtop, rbot[, dz, mat, groove]). With a groove the
        top vertex sinks by that much (a trench down the back) and only the trench takes mat."""
        P = self.P
        part = Part("Trunk", P["fur"], "trunk")
        st_list = P["stations"]
        rings, cs = [], []
        lens = [0.0]
        pts = [self.trunk_point(s[0])[0] + Vector((0, 0, s[4] if len(s) > 4 else 0)) for s in st_list]
        for a, b in zip(pts, pts[1:]):
            lens.append(lens[-1] + (b - a).length)
        for i, s in enumerate(st_list):
            u, rx, rt, rb = s[:4]
            c = pts[i]
            tan = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
            side, up = ring_frame(tan)
            w = self.trunk_w(u)
            t = lens[i] / lens[-1]
            ring = []
            for k in range(n):
                a = 2 * math.pi * k / n
                ca, sa = math.cos(a), math.sin(a)
                p = c + side * sa * rx + up * ca * (rt if ca >= 0 else rb)
                if k == 0 and len(s) > 6 and s[6]:
                    p = c + up * (rt - s[6])
                ring.append(part.v(p, w, (min(a, 2 * math.pi - a) / math.pi, t)))
            rings.append(ring)
            cs.append(c)
        mats = [s[5] if len(s) > 5 else None for s in st_list]
        grooved = [len(s) > 6 and bool(s[6]) for s in st_list]
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]
            for k in range(n):
                k2 = (k + 1) % n
                c = (cs[i] + cs[i + 1]) / 2
                fc = (part.co[a[k]] + part.co[b[k2]]) / 2
                m = mats[i]
                if grooved[i] and grooved[min(i + 1, len(rings) - 1)] and k not in (0, n - 1):
                    m = None
                part.f([a[k], a[k2], b[k2], b[k]], fc - c, m)
        for idx, end in ((0, -1), (len(rings) - 1, 1)):
            r = rings[idx]
            c = cs[idx]
            tip = c + (cs[idx] - cs[idx - end]).normalized() * 0.02
            ap = part.v(tip, part.w[r[0]], (0.5, 0.0 if end < 0 else 1.0))
            for k in range(n):
                part.f([r[k], r[(k + 1) % n], ap], tip - c)
        self.parts.append(part)
        return part

    def legs(self, n=6):
        P = self.P
        for kind, parent in (("hind", "pelvis"), ("front", "spine_02")):
            L = P[kind]
            joints, radii = L["joints"], L["radii"]
            bones = LEG_BONES[kind]
            for sfx, s in (("_l", 1), ("_r", -1)):
                part = Part(kind.capitalize() + sfx, L.get("mat", P["fur"]), "legs")
                pts = [Vector((p[0] * s, p[1], p[2])) for p in joints]
                ws = [{parent: 1.0}, {bones[0] + sfx: 1.0},
                      {bones[0] + sfx: 0.5, bones[1] + sfx: 0.5}, {bones[1] + sfx: 0.5, bones[2] + sfx: 0.5},
                      {bones[2] + sfx: 1.0}]
                lens = [0.0]
                for a, b in zip(pts, pts[1:]):
                    lens.append(lens[-1] + (a - b).length)
                rings = []
                for i, (p, r) in enumerate(zip(pts, radii)):
                    tan = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
                    side, up = ring_frame(tan)
                    ring = []
                    rx, ry = (r, r) if not isinstance(r, tuple) else r
                    for k in range(n):
                        a = 2 * math.pi * k / n
                        q = p + side * math.sin(a) * rx * s + up * math.cos(a) * ry
                        ring.append(part.v(q, ws[min(i, 4)], (min(a, 2 * math.pi - a) / math.pi, lens[i] / lens[-1])))
                    rings.append((ring, p))
                for (a, ca), (b, cb) in zip(rings, rings[1:]):
                    for k in range(n):
                        k2 = (k + 1) % n
                        fc = (part.co[a[k]] + part.co[b[k2]]) / 2
                        part.f([a[k], a[k2], b[k2], b[k]], fc - (ca + cb) / 2)
                # paw: flattened toe block forward off the last ring
                last, pc = rings[-1]
                toe = pc + Vector((0, -L.get("toe", 0.07), -pc.z + 0.012))
                ap = part.v(toe, ws[4], (0.5, 1.0))
                for k in range(n):
                    part.f([last[k], last[(k + 1) % n], ap], (part.co[last[k]] + toe) / 2 - pc + Vector((0, -0.02, 0)))
                top, tc = rings[0]
                cap = part.v(tc + Vector((0, 0, 0.03)), ws[0], (0.5, 0.0))
                for k in range(n):
                    part.f([top[k], top[(k + 1) % n], cap], Vector((0, 0, 1)))
                self.parts.append(part)

    def part(self, name, items, mat, chart="cell"):
        """items: [(verts, faces, weights)] closed meshes -> one cell-mapped part."""
        part = Part(name, mat, chart)
        for verts, faces, w in items:
            base = len(part.co)
            c = sum((Vector(v) for v in verts), Vector()) / len(verts)
            zs = [v[2] for v in verts]
            z0, z1 = min(zs), max(zs)
            for v in verts:
                v = Vector(v)
                a = (math.atan2(v.y - c.y, v.x - c.x) / (2 * math.pi)) % 1.0
                part.v(v, w if isinstance(w, dict) else {w: 1.0}, (abs(a - 0.5) * 2, (v.z - z0) / ((z1 - z0) or 1)))
            for f in faces:
                fc = sum((part.co[base + i] for i in f), Vector()) / len(f)
                part.f([base + i for i in f], fc - c)
        self.parts.append(part)
        return part

    def build(self):
        self.make_rig()
        self.trunk()
        self.legs()
        return self

    # --- texture ------------------------------------------------------------------------
    def _uv_rect(self, part):
        if part.chart == "trunk":
            return (0.0, 0.5, 1.0, 0.5)
        if part.chart == "legs":
            return (0.0, 0.0, 0.5, 0.5)
        cells = self.__dict__.setdefault("_cells", {})
        if part.name not in cells:
            i = len(cells)
            if i >= 16:
                raise ValueError("quad atlas: 16 cells")
            c, r = i % 4, i // 4
            cells[part.name] = (0.5 + c * 0.125 + 0.004, r * 0.125 + 0.004, 0.117, 0.117)
        return cells[part.name]

    def paint(self, light=0.2):
        """One mesh, one 512 atlas: vertex colour by palette, countershading and painted light,
        fur streaks per pixel."""
        fk = self.fk
        MAT = fk["MATERIALS"]
        S = self.size
        img = np.full((S, S, 3), 0.5, np.float32)
        filled = np.zeros((S, S), bool)
        glow = np.zeros((S, S), np.float32)
        streak = fk["_noise"](S, S, 3, 7, stretch=(0.5, 5.0))
        grain = fk["_noise"](S, S, 2, 9)
        broad = fk["_noise"](S, S, 30, 4)
        P = self.P
        belly = np.array(fk["_srgb"](P["belly"]), np.float32) if P.get("belly") else None
        saddle = np.array(fk["_srgb"](P["saddle"]), np.float32) if P.get("saddle") else None
        verts, faces, uvs, fws, fmats = [], [], [], [], []
        for part in self.parts:
            base = len(verts)
            verts += [(c, w) for c, w in zip(part.co, part.w)]
            x, y, w, h = self._uv_rect(part)
            ss = [p[0] for p in part.st]
            ts = [p[1] for p in part.st]
            s0, s1, t0, t1 = min(ss), max(ss), min(ts), max(ts)
            for f, m in zip(part.faces, part.fmat):
                faces.append([base + i for i in f])
                uvs.append([(x + w * (0.02 + 0.96 * (part.st[i][0] - s0) / ((s1 - s0) or 1)),
                             y + h * (0.02 + 0.96 * (part.st[i][1] - t0) / ((t1 - t0) or 1))) for i in f])
                fmats.append(m)
        # smooth vertex normals per part for painted light
        nrm = [Vector() for _ in verts]
        for f in faces:
            a, b, c = (verts[i][0] for i in f[:3])
            n = (b - a).cross(c - a)
            for i in f:
                nrm[i] += n
        nrm = [n.normalized() if n.length > 1e-9 else Vector((0, 0, 1)) for n in nrm]
        glow_k = P.get("glow", {})
        for f, uv, m in zip(faces, uvs, fmats):
            base = np.array(fk["_srgb"](m), np.float32)
            cols = []
            for i in f:
                n = nrm[i]
                c = base.copy()
                if belly is not None and m == P["fur"]:
                    k = np.clip((-n.z - 0.1) * 1.6, 0, 1)
                    c = c * (1 - k) + belly * k
                if saddle is not None and m == P["fur"]:
                    k = np.clip((n.z - 0.25) * 2.2, 0, 1)  # dark saddle down the back
                    c = c * (1 - k) + saddle * k
                L = 0.95 + light * n.z + 0.06 * max(0.0, -n.y)
                cols.append(c * L)
            for j in range(1, len(f) - 1):
                tri = [uv[0], uv[j], uv[j + 1]]
                r = fk["_tri_pixels"](tri, S, S)
                if r is None:
                    continue
                ys, xs, bary = r
                col = bary @ np.array([cols[0], cols[j], cols[j + 1]])
                img[ys, xs] = col
                filled[ys, xs] = True
                if m in glow_k:
                    glow[ys, xs] = glow_k[m]
        fam = fk["wear_family"]
        k = 0.8 + 0.3 * streak + 0.1 * grain - 0.08 * broad
        img *= k[..., None]
        # edge padding
        for _ in range(4):
            acc = np.zeros_like(img)
            cnt = np.zeros(filled.shape, np.float32)
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                sf = np.roll(np.roll(filled, dy, 0), dx, 1)
                acc += np.roll(np.roll(img, dy, 0), dx, 1) * sf[..., None]
                cnt += sf
            grow = (~filled) & (cnt > 0)
            img[grow] = acc[grow] / cnt[grow][:, None]
            filled = filled | grow
        self.image_array = np.clip(img, 0, 1)
        self.glow_mask = glow
        self._mesh(verts, faces, uvs)
        self._material()
        return self

    def _mesh(self, verts, faces, uvs):
        me = bpy.data.meshes.new(self.name + "_Body")
        me.from_pydata([tuple(c) for c, _w in verts], [], [tuple(f) for f in faces])
        me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for p, uv in zip(me.polygons, uvs):
            for li, q in zip(p.loop_indices, uv):
                uvl.data[li].uv = q
        obj = bpy.data.objects.new(self.name + "_Body", me)
        self.col.objects.link(obj)
        for vi, (_c, w) in enumerate(verts):
            tot = sum(w.values()) or 1
            for b, val in sorted(w.items(), key=lambda kv: -kv[1])[:4]:
                vg = obj.vertex_groups.get(b) or obj.vertex_groups.new(name=b)
                vg.add([vi], val / tot, "REPLACE")
        mod = obj.modifiers.new("Armature", "ARMATURE")
        mod.object = self.rig
        obj.parent = self.rig
        wear = me.color_attributes.new("wear", "FLOAT_COLOR", "POINT")
        for i, v in enumerate(me.vertices):
            n = v.normal
            a = 0.78 + 0.22 * max(0.0, min(1.0, n.z + 0.6))
            wear.data[i].color = (a, a, a, 1.0)
        me.color_attributes.active_color = wear
        self.fk["shade_obj"](obj, "facet", 40.0)
        self.obj = obj

    def _material(self):
        S = self.size
        name = self.name + "_atlas"
        for nm, arr in ((name, self.image_array), (self.name + "_glow", self.image_array * self.glow_mask[..., None])):
            im = bpy.data.images.get(nm)
            if im:
                bpy.data.images.remove(im)
            im = bpy.data.images.new(nm, S, S, alpha=False)
            im.pixels = np.concatenate([np.clip(arr, 0, 1), np.ones((S, S, 1), np.float32)], 2).ravel()
            im.pack()
            im.filepath_raw = ""
        mat = bpy.data.materials.get(name + "_w") or bpy.data.materials.new(name + "_w")
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images[name]
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "wear"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(tex.outputs["Color"], mix.inputs[6])
        nt.links.new(vc.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs[0], out.inputs[0])
        bsdf.inputs["Roughness"].default_value = 0.8
        if self.glow_mask.any():
            g = nt.nodes.new("ShaderNodeTexImage")
            g.image = bpy.data.images[self.name + "_glow"]
            nt.links.new(g.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.0
        self.obj.data.materials.append(mat)
        self.material = mat

    # --- animation ----------------------------------------------------------------------
    def _axis(self, bone, world_axis):
        m = self.rig.data.bones[bone].matrix_local.to_3x3().inverted()
        return (m @ Vector(world_axis)).normalized()

    def _key(self, act_bones, bone, frame, pitch=0.0, yaw=0.0, roll=0.0, loc=None):
        pb = self.rig.pose.bones[bone]
        pb.rotation_mode = "QUATERNION"
        q = (Quaternion(self._axis(bone, (0, 0, 1)), yaw) @ Quaternion(self._axis(bone, (1, 0, 0)), pitch)
             @ Quaternion(self._axis(bone, (0, 1, 0)), roll))
        pb.rotation_quaternion = q
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        if loc is not None:
            m = self.rig.data.bones[bone].matrix_local.to_3x3().inverted()
            pb.location = m @ Vector(loc)
            pb.keyframe_insert("location", frame=frame)
        act_bones.add(bone)

    def _action(self, name, frames, fn):
        rig = self.rig
        rig.animation_data_create()
        act = bpy.data.actions.get(self.name + "_" + name)
        if act:
            bpy.data.actions.remove(act)
        act = bpy.data.actions.new(self.name + "_" + name)
        rig.animation_data.action = act
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)
        used = set()
        for fr in range(frames + 1):
            fn(fr / frames, fr + 1, used)
        act.use_fake_user = True
        act.frame_range = (1, frames + 1)
        rig.animation_data.action = None
        return act

    def _gait(self, t, fr, used, phases, swing, lift, bob, sway=0.0, spine=0.0):
        tau = 2 * math.pi
        for kind in ("hind", "front"):
            a, b, c = LEG_BONES[kind]
            for sfx in ("_l", "_r"):
                ph = t + phases[kind + sfx]
                s = math.sin(tau * ph)
                up = max(0.0, math.cos(tau * ph))  # foot in the air while it swings forward
                self._key(used, a + sfx, fr, pitch=-swing * s)
                if kind == "front":
                    self._key(used, b + sfx, fr, pitch=lift * up)
                    self._key(used, c + sfx, fr, pitch=-0.6 * lift * up)
                else:
                    self._key(used, b + sfx, fr, pitch=-lift * up)
                    self._key(used, c + sfx, fr, pitch=0.8 * lift * up)
        self._key(used, "root", fr, loc=(0, 0, bob * math.cos(2 * tau * t)))
        self._key(used, "pelvis", fr, roll=sway * math.sin(tau * t))
        self._key(used, "spine_01", fr, pitch=spine * math.sin(tau * t))
        self._key(used, "neck_01", fr, pitch=0.05 * math.cos(2 * tau * t) - spine * 0.5 * math.sin(tau * t))
        for i, tb in enumerate(("tail_01", "tail_02", "tail_03")):
            self._key(used, tb, fr, yaw=0.15 * math.sin(tau * (t - 0.15 * i)))

    def clips(self):
        tau = 2 * math.pi
        walk = {"hind_l": 0.0, "front_l": 0.25, "hind_r": 0.5, "front_r": 0.75}
        run = {"hind_l": 0.0, "hind_r": 0.08, "front_l": 0.5, "front_r": 0.58}
        A = self.P.get("anim", {})
        sw = A.get("swing", 0.45)

        def idle(t, fr, used):
            self._key(used, "root", fr, loc=(0, 0, 0.006 * math.sin(tau * t)))
            self._key(used, "spine_02", fr, pitch=0.02 * math.sin(tau * t))
            self._key(used, "neck_01", fr, pitch=0.04 * math.sin(tau * t + 1), yaw=0.08 * math.sin(tau * t * 0.5 + 2))
            self._key(used, "jaw", fr, pitch=0.0)
            for i, tb in enumerate(("tail_01", "tail_02", "tail_03")):
                self._key(used, tb, fr, yaw=0.1 * math.sin(tau * (t - 0.2 * i)))

        def bite(t, fr, used):
            lunge = math.sin(math.pi * min(1.0, t / 0.6)) if t < 0.6 else 0.0
            snap = max(0.0, 1 - abs(t - 0.35) / 0.25)
            self._key(used, "root", fr, loc=(0, -0.22 * lunge, -0.05 * lunge))
            self._key(used, "spine_02", fr, pitch=0.12 * lunge)
            self._key(used, "neck_01", fr, pitch=0.5 * lunge)
            self._key(used, "Head", fr, pitch=-0.25 * lunge)
            self._key(used, "jaw", fr, pitch=0.7 * max(0.0, lunge - snap))
            for sfx in ("_l", "_r"):
                self._key(used, "upperarm" + sfx, fr, pitch=-0.3 * lunge)
                self._key(used, "thigh" + sfx, fr, pitch=0.2 * lunge)

        def hit(t, fr, used):
            k = math.sin(math.pi * t)
            self._key(used, "root", fr, loc=(0, 0.06 * k, 0))
            self._key(used, "neck_01", fr, pitch=0.35 * k, yaw=0.15 * k)
            self._key(used, "spine_02", fr, pitch=0.1 * k)

        def death(t, fr, used):
            k = min(1.0, t / 0.7)
            k = k * k * (3 - 2 * k)
            self._key(used, "root", fr, roll=-1.45 * k, loc=(0, 0, -0.04 * k))
            self._key(used, "neck_01", fr, pitch=0.4 * k)
            self._key(used, "jaw", fr, pitch=-0.3 * k)
            for kind in ("hind", "front"):
                a, b, c = LEG_BONES[kind]
                for sfx in ("_l", "_r"):
                    self._key(used, a + sfx, fr, pitch=(-0.3 if kind == "front" else 0.3) * k)

        self.actions = {
            "Idle_Loop": self._action("Idle_Loop", 60, idle),
            "Walk_Loop": self._action("Walk_Loop", 32, lambda t, fr, u: self._gait(t, fr, u, walk, sw, 0.6, 0.012, 0.04)),
            "Run_Loop": self._action("Run_Loop", 18, lambda t, fr, u: self._gait(t, fr, u, run, sw * 1.5, 0.9, 0.04, 0.0, 0.18)),
            "Bite": self._action("Bite", 18, bite),
            "Hit": self._action("Hit", 12, hit),
            "Death01": self._action("Death01", 30, death),
        }
        return self

    def pose(self, clip, t):
        act = self.actions[clip]
        self.rig.animation_data_create()
        self.rig.animation_data.action = act
        f0, f1 = act.frame_range
        bpy.context.scene.frame_set(int(f0 + (f1 - f0) * t))

    def triangles(self):
        return sum(len(p.vertices) - 2 for p in self.obj.data.polygons)

    def export(self, path):
        rig = self.rig
        ad = rig.animation_data or rig.animation_data_create()
        for t in list(ad.nla_tracks):
            ad.nla_tracks.remove(t)
        for name, act in self.actions.items():
            tr = ad.nla_tracks.new()
            tr.name = name
            st = tr.strips.new(name, int(act.frame_range[0]), act)
            st.name = name
        ad.action = None
        for ob in bpy.context.view_layer.objects:
            ob.select_set(False)
        for ob in (rig, self.obj):
            ob.hide_set(False)
            ob.select_set(True)
        bpy.context.view_layer.objects.active = rig
        os.makedirs(os.path.dirname(path), exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                                  export_apply=True, export_vertex_color="ACTIVE", export_animations=True,
                                  export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                                  export_optimize_animation_size=True, export_def_bones=False)
        for t in list(ad.nla_tracks):
            t.mute = True
        return path
