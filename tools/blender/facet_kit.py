"""Facet engine: WC3-style low-poly humanoids on the UAL skeleton (spec: .claude/skills/aether-models/SKILL.md).

Load it in Blender:
    fk = {}
    exec(open(r"S:\\projects\\Project Aether\\tools\\blender\\facet_kit.py", encoding="utf-8").read(), fk)
    fig = fk["Figure"]("Footman", fk["HEROIC"])
    fig.build()
    fig.dress([("boot_leather", lambda f: f.tag.startswith("foot")), ...])
    ch = fig.realise(shading="facet")      # aether_kit Character: rig + skinned mesh
    print(fig.report(ch))                  # tris, manifold, weights, joint deformation

How a body is made (the box-modeller's method, written down):
- Everything is rings (cross-sections) bridged with quads. The torso is 12 around, limbs 8,
  thumbs 4. Ring vertices are fitted to the UAL mannequin by ray casts from the bone axis,
  so proportions come from the animation rig, and styles scale them.
- Limbs grow out of torso patches: the arm's root ring IS a 2x2 patch boundary of the torso,
  the legs' root rings are the two halves of the hip ring plus a shared crotch vertex. No
  ngons, no seams, one closed manifold.
- Hinges (elbow, knee) get three loops: pre, mid and post. On the inner side of the bend
  the pre/post loops crowd in to the mid loop so the fold is small; on the outer side they
  spread and the mid loop bulges (elbow point, kneecap) so the joint keeps its volume.
  The inner side is found from the animations, not assumed.
- Weights are written per ring (one bone, or a 50/50 blend on a joint loop), never
  transferred from a dense mesh, so every vertex has a known reason for its weights.
- Quads are triangulated on whichever diagonal makes the fold convex (bulges outward):
  that's what makes a 600-tri figure read as muscle instead of crumpled paper.
- Shading: 'flat' (every face its own plane), 'facet' (smooth within a form, hard between
  forms and materials) or 'smooth'. A painted-light colour layer (top lit, cavities dark,
  per-face tone) stands in for WC3's hand-painted lighting.
"""
import bpy
import bmesh
import math
import os
import random
from mathutils import Matrix, Vector

PROJECT_ROOT = r"S:\projects\Project Aether"
_kit = {}
exec(open(os.path.join(PROJECT_ROOT, "tools", "blender", "aether_kit.py"), encoding="utf-8").read(), _kit)
for _n in ("worn", "Body", "Character", "ual_reference", "clip", "review", "fresh_collection", "MATERIALS",
           "apply_modifiers", "wear_family"):
    globals()[_n] = _kit[_n]
kit = _kit

TORSO_N = 12
# detail=0 keeps only these loops: WC3 budgets (~600 tris body, one loop per joint).
LOW_LOOPS = {"deltoid", "elbow", "wrist", "thigh", "knee", "ankle", "palm", "knuckles", "fingertips"}
# Low-detail head (WC3 budget): rows sit on the landmarks, and the face is an explicit table of
# per-vertex offsets rather than the smooth feature field, which blurs away on so few vertices.
LOW_HEAD_COLS = [0, 14, 30, 52, 80, 100, 125, 155, 180]
LOW_HEAD = (("neck", -0.17), ("under_chin", 0.0), ("chin", 0.075), ("mouth", 0.19), ("nose", 0.285),
            ("eyes", 0.45), ("brow", 0.56), ("forehead", 0.70), ("crown", 0.88))
LOW_HEAD_ROWS = {name for name, _h in LOW_HEAD}
# (slider, row, column angle, offset as a fraction of H, + = out)
LOW_FACE = (
    ("nose", "nose", 0, 0.145), ("nose", "nose", 14, 0.05), ("nose", "eyes", 0, 0.075),
    ("nose", "mouth", 0, -0.01),
    ("lips", "mouth", 0, 0.035), ("lips", "mouth", 14, 0.02),
    ("brow", "brow", 0, 0.025), ("brow", "brow", 14, 0.04), ("brow", "brow", 30, 0.04), ("brow", "brow", 52, 0.01),
    ("brow", "eyes", 14, -0.015), ("brow", "eyes", 30, -0.03), ("brow", "eyes", 52, -0.012),
    ("cheekbones", "nose", 30, 0.025), ("cheekbones", "nose", 52, 0.035), ("cheekbones", "eyes", 52, 0.012),
    ("cheekbones", "mouth", 52, -0.01),
    ("chin", "chin", 0, 0.06), ("chin", "chin", 14, 0.04), ("chin", "under_chin", 0, 0.015),
    ("jaw", "chin", 30, 0.02), ("jaw", "chin", 52, 0.04), ("jaw", "chin", 80, 0.05), ("jaw", "mouth", 80, 0.03),
    ("jaw", "under_chin", 30, 0.02), ("jaw", "under_chin", 52, 0.03), ("jaw", "under_chin", 80, 0.03),
    ("head", "crown", 0, 0.04), ("head", "crown", 14, 0.04), ("head", "crown", 30, 0.04), ("head", "crown", 52, 0.04),
    ("head", "crown", 80, 0.04), ("head", "crown", 100, 0.04), ("head", "crown", 125, 0.04), ("head", "crown", 155, 0.04),
    ("head", "crown", 180, 0.04),
    ("brow", "forehead", 80, -0.012),
    ("ears", "eyes", 100, 0.075), ("ears", "nose", 100, 0.06), ("ears", "mouth", 100, 0.01),
)
# Torso ring directions, i=0 front centre (-Y), increasing toward the figure's left (+X).
TORSO_DIRS = [Vector((math.sin(i * math.pi / 6), -math.cos(i * math.pi / 6), 0.0)) for i in range(TORSO_N)]
# Head rings: 16 around, crowded toward the face. Columns: 0 nose ridge, 1/15 nose wings,
# 2/14 eyes, 3/13 outer eye + cheekbone, 4/12 jaw corner / temple, then the skull.
HEAD_ANGLES = [0, 14, 32, 52, 80, 112, 145, 165, 180, 195, 215, 248, 280, 308, 328, 346]
HEAD_DIRS = [Vector((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0.0)) for a in HEAD_ANGLES]

# Proportion styles: multipliers on the mannequin fit. WC3 heroes exaggerate shoulders, hands,
# feet and forearms, and slim the waist, so the silhouette reads from the RTS-ish camera distance.
# Body sliders (character creator / NPC variety). 1.0 = the UAL mannequin; useful range ~0.8-1.3.
NEUTRAL = dict(chest=1.0, waist=1.0, hips=1.0, shoulders=1.0, upperarm=1.0, forearm=1.0, hand=1.0,
               thigh=1.0, calf=1.0, foot=1.0, head=1.0, neck=1.0,
               jaw=1.0, chin=1.0, nose=1.0, brow=1.0, cheekbones=1.0, lips=1.0, ears=1.0)
HEROIC = dict(chest=1.12, waist=0.95, hips=1.04, shoulders=1.18, upperarm=1.12, forearm=1.18, hand=1.3,
              thigh=1.15, calf=1.15, foot=1.12, head=1.08, neck=1.2)


_HEAD_MOD = {}
_BODY_MOD = {}


def body_module():
    """facet_body.py, loaded once."""
    if not _BODY_MOD:
        exec(open(os.path.join(PROJECT_ROOT, "tools", "blender", "facet_body.py"), encoding="utf-8").read(), _BODY_MOD)
    return _BODY_MOD




def head_module():
    """facet_head.py, loaded once."""
    if not _HEAD_MOD:
        exec(open(os.path.join(PROJECT_ROOT, "tools", "blender", "facet_head.py"), encoding="utf-8").read(), _HEAD_MOD)
    return _HEAD_MOD


def _lerp(a, b, t):
    return a + (b - a) * t


def _norm_w(w, keep=4):
    items = sorted(((k, v) for k, v in w.items() if v > 1e-4), key=lambda kv: -kv[1])[:keep]
    s = sum(v for _, v in items) or 1.0
    return {k: v / s for k, v in items}


def _blend(a, b, t):
    """Weight dicts a*(1-t) + b*t."""
    out = {}
    for k, v in a.items():
        out[k] = out.get(k, 0.0) + v * (1 - t)
    for k, v in b.items():
        out[k] = out.get(k, 0.0) + v * t
    return out


class FaceInfo:
    """What a material rule sees: tag (region like 'arm_l', 'head'), ring (station name below the
    face), c (centre, body space), n (normal), side (+1 left, -1 right, 0 centre)."""
    __slots__ = ("tag", "ring", "c", "n", "side", "index")

    def __init__(self, tag, ring, c, n, side, index):
        self.tag, self.ring, self.c, self.n, self.side, self.index = tag, ring, c, n, side, index


class FMesh:
    """Polygon soup with per-vertex weights, per-face region tags and an interior 'core' point per
    face (used to orient faces and pick convex diagonals)."""

    def __init__(self):
        self.co, self.w = [], []
        self.faces, self.ftag, self.fring, self.fcore = [], [], [], []
        self.loops = {}

    def vert(self, co, w):
        self.co.append(Vector(co))
        self.w.append(_norm_w(w))
        return len(self.co) - 1

    def face(self, idx, tag, ring, core):
        """core None: the face is already wound outward (counter-clockwise seen from outside)."""
        self.faces.append(list(idx))
        self.ftag.append(tag)
        self.fring.append(ring)
        self.fcore.append(None if core is None else Vector(core))

    def bridge(self, a, b, tag, ring, core_a, core_b):
        n = len(a)
        assert n == len(b), (tag, ring, n, len(b))
        for k in range(n):
            k2 = (k + 1) % n
            self.face((a[k], a[k2], b[k2], b[k]), tag, ring, (core_a + core_b) / 2)

    def zipper(self, a, b, tag, ring, core_a, core_b, axis=None):
        """Bridge two closed rings of different vertex counts with triangles, walking both by
        angle around the axis. Both rings must start at the same angle and run the same way."""
        axis = Vector(axis or (0, 0, 1))

        def angs(r, c):
            out = []
            for i in r:
                d = self.co[i] - c
                out.append(math.atan2(d.x, -d.y) % (2 * math.pi))
            return out

        ta, tb = angs(a, core_a), angs(b, core_b)
        ta[0] = tb[0] = 0.0
        ta.append(2 * math.pi)
        tb.append(2 * math.pi)
        i = j = 0
        na, nb = len(a), len(b)
        core = (core_a + core_b) / 2
        while i < na or j < nb:
            if j >= nb or (i < na and ta[i + 1] <= tb[j + 1]):
                self.face((a[i % na], a[(i + 1) % na], b[j % nb]), tag, ring, core)
                i += 1
            else:
                self.face((a[i % na], b[(j + 1) % nb], b[j % nb]), tag, ring, core)
                j += 1

    def cap(self, ring, tag, name, core, apex=None):
        if apex is None:
            self.face(ring, tag, name, core)
            return None
        n = len(ring)
        for k in range(n):
            self.face((ring[k], ring[(k + 1) % n], apex), tag, name, core)
        return apex

    def remove(self, pred):
        keep = [i for i, f in enumerate(self.faces) if not pred(f)]
        for attr in ("faces", "ftag", "fring", "fcore"):
            setattr(self, attr, [getattr(self, attr)[i] for i in keep])


class Figure:
    """One WC3-style humanoid: build() makes the body, dress() assigns materials,
    realise() turns it into a skinned aether_kit Character."""

    def __init__(self, name, style=None, detail=1, head=None, head_look=None, body=None):
        """body: None fits the UAL mannequin; a number t fits the CC0 reference body, 0 male .. 1 female.
        head: a facet_head HEAD_PRESETS key ('male', 'female_heroic'...) for a baked base head;
        None keeps the procedural grid head. head_look: look keys the head geometry needs at build
        time (beard, hair_style); the Atlas look adds the colours."""
        self.name = name
        self.style = dict(NEUTRAL, **(style or {}))
        self.detail = detail
        self.head_preset = head
        self.head_look = dict(head_look or {})
        self.body = Body()
        self.body_t = body
        if body is not None:
            # torso and legs fit the CC0 reference body (0 male .. 1 female), not the UAL mannequin
            self.body.bvh, self.body_ref = body_module()["reference_bvh"](self.body, float(body))
        self.m = FMesh()
        self.mats = None
        self.edits = []

    # --- measuring -------------------------------------------------------
    def bone(self, b, tail=False):
        return self.body.bone(b, tail)

    def cast(self, origin, d, default, far=0.6):
        hit = self.body.bvh.ray_cast(Vector(origin), Vector(d).normalized(), far)
        return hit[3] if hit[0] else default

    @staticmethod
    def basis(ax):
        ax = Vector(ax).normalized()
        u = Vector((1, 0, 0)) if abs(ax.x) < 0.9 else Vector((0, 1, 0))
        u = (u - ax * u.dot(ax)).normalized()
        return u, ax.cross(u)

    def centre_of(self, c, ax, n=16, iters=3, far=0.35):
        """Centroid of the mannequin's cross-section through c across ax. UAL bones run off-centre
        (the calf bone hugs the shin), so rings are fitted from this, not from the bone."""
        c = Vector(c)
        u, v = self.basis(ax)
        for _ in range(iters):
            pts = []
            for k in range(n):
                a = 2 * math.pi * k / n
                d = u * math.cos(a) + v * math.sin(a)
                hit = self.body.bvh.ray_cast(c, d, far)
                if hit[0]:
                    pts.append(hit[0])
            if len(pts) < n * 0.75:
                break
            c = sum(pts, Vector()) / len(pts)
        return c

    @staticmethod
    def hinge_w(parent, child, role, inner, outer):
        """Hinge loop weights per vertex. Mid loop: the outer point (elbow, kneecap) stays mostly
        with the parent so it keeps a sharp point; the inner crease is an even blend.
        Pre/post loops lean a little across the joint on the inner side to soften the fold."""
        if role == "mid":
            t = 0.5 - 0.17 * outer
        elif role == "pre":
            t = 0.12 * inner
        else:
            t = 1.0 - 0.12 * inner
        return {parent: 1 - t, child: t}

    def surface_z(self, x, y, down=True):
        o = Vector((x, y, 2.5 if down else -0.5))
        hit = self.body.bvh.ray_cast(o, Vector((0, 0, -1 if down else 1)), 3.0)
        return hit[0].z if hit[0] else None

    def bend_dir(self, child, clips=("Sword_Attack", "Punch_Jab", "Walk_Loop", "Jog_Fwd_Loop", "Spell_Simple_Shoot")):
        """Rest-space unit vector toward the inside of the hinge at `child`'s head, averaged over
        sampled animation frames (the side the child bone swings toward)."""
        arm = self.body.arm
        ad = arm.animation_data or arm.animation_data_create()
        old_act, old_frame = ad.action, bpy.context.scene.frame_current
        rest_c = arm.data.bones[child]
        par = rest_c.parent
        axis = (rest_c.tail_local - rest_c.head_local).normalized()
        acc = Vector()
        for name in clips:
            act = bpy.data.actions.get(name + "_Armature") or bpy.data.actions.get(name)
            if not act:
                continue
            ad.action = act
            f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
            for f in range(f0, f1 + 1, max(1, (f1 - f0) // 12)):
                bpy.context.scene.frame_set(f)
                pp, pc = arm.pose.bones[par.name], arm.pose.bones[child]
                tail_in_parent = pp.matrix.inverted() @ pc.tail
                rest_tail = par.matrix_local @ tail_in_parent
                d = rest_tail - rest_c.tail_local
                d -= axis * d.dot(axis)
                acc += d
        ad.action = old_act
        bpy.context.scene.frame_set(old_frame)
        if acc.length < 1e-6:
            return None
        return acc.normalized()

    def spine_w(self, z):
        """Torso weights at height z: linear blend between consecutive spine bones' mid-heights."""
        chain = ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"]
        mids = [((self.bone(b).z + self.bone(b, True).z) / 2, b) for b in chain]
        if z <= mids[0][0]:
            return {mids[0][1]: 1.0}
        for (z0, b0), (z1, b1) in zip(mids, mids[1:]):
            if z <= z1:
                t = (z - z0) / (z1 - z0)
                return {b0: 1 - t, b1: t}
        return {mids[-1][1]: 1.0}

    # --- building ----------------------------------------------------------
    def build(self):
        self.mid_y = self.bone("spine_02").y
        self.crotch = self.surface_z(0.0, self.bone("pelvis").y, down=False) or 0.84
        self._torso()
        for s in (1, -1):
            self._arm(s)
            self._leg(s)
        self._head()
        for fn in self.edits:
            fn(self)
        return self

    def torso_ring(self, z, scale, depth=1.0, name="", hull=False):
        """hull=True casts inward from outside: around the hips a ray from the centre stops in
        the crease between the legs and gives a ring a third of the real width."""
        st = self.style
        c = Vector((0.0, self.body.centre(z).y, z))
        pts = []
        for d in TORSO_DIRS:
            if hull:
                hit = self.body.bvh.ray_cast(c + d * 0.6, -d, 0.6)
                r = 0.6 - hit[3] if hit[0] else 0.12
            else:
                r = self.cast(c, d, 0.12)
            if abs(d.x) > 0.3:
                r = min(r, 0.2 / abs(d.x))  # arms in T-pose: stop at the torso side
            side = abs(d.x)
            sc = _lerp(scale * depth, scale, side)
            pts.append(c + d * r * sc)
        return c, pts

    def _torso(self):
        m, st = self.m, self.style
        arm_z = self.bone("upperarm_l").z
        rows = [  # name, z, scale key(s), front/back depth factor
            ("hip", self.crotch + 0.06, st["hips"], 1.0),
            ("pelvis", self.crotch + 0.15, st["hips"] * 0.97, 1.0),
            ("waist", self.crotch + 0.25, st["waist"], 1.0),
            ("ribs", arm_z - 0.21, (st["waist"] + st["chest"]) / 2, 1.0),
            ("bust", arm_z - 0.15, st["chest"], 1.0),
            ("armpit", arm_z - 0.085, st["chest"], 1.04),
            ("shoulder", arm_z, st["chest"], 1.0),
            ("collar", arm_z + 0.055, st["chest"] * 0.96, 0.95),
        ]
        if self.body_t is None:
            rows = [r for r in rows if r[0] != "bust"]  # the mannequin has no bust to follow
        self.trows = {}
        prev = None
        for name, z, sc, dep in rows:
            c, pts = self.torso_ring(z, sc, dep, name, hull=name in ("hip", "pelvis"))
            if name in ("bust", "armpit") and self.body_t is not None:
                # bridge the cleavage/sternum dip: at 12 sides it reads as a V notch
                r0, r1 = (pts[0] - c).length, 0.5 * ((pts[1] - c).length + (pts[11] - c).length)
                if r0 < 0.92 * r1:
                    pts[0] = c + (pts[0] - c).normalized() * 0.92 * r1
            if name == "shoulder" and self.body_t is not None:
                # the reference stands in an A-pose; a T-pose lifts the chest up toward the arm, so the
                # front of the shoulder row keeps most of the armpit row's depth
                Ap, cAp = self.trows["armpit"]
                for i, d in enumerate(TORSO_DIRS):
                    if d.y < -0.1:
                        ra = (m.co[Ap[i]] - cAp).length * 0.85
                        if (pts[i] - c).length < ra:
                            pts[i] = c + (pts[i] - c).normalized() * ra
            if name in ("shoulder", "collar"):
                # widen across the shoulders: the side vertices follow the clavicles out
                for i, d in enumerate(TORSO_DIRS):
                    pts[i] = pts[i] + Vector((d.x * 0.03 * (st["shoulders"] - 1) * 4, 0, 0)) * abs(d.x)
            idx = [m.vert(p, self.spine_w(p.z)) for p in pts]
            self.trows[name] = (idx, c)
            if prev:
                m.bridge(prev[0], idx, "torso", prev[2], prev[1], c)
            prev = (idx, c, name)
        self.torso_core = {n: c for n, (i, c) in self.trows.items()}

    # Arm --------------------------------------------------------------------
    def _arm(self, s):
        m, st = self.m, self.style
        sfx = "_l" if s > 0 else "_r"
        A, cA = self.trows["armpit"]
        B, cB = self.trows["shoulder"]
        C, cC = self.trows["collar"]
        i2, i3, i4 = (2, 3, 4) if s > 0 else (10, 9, 8)
        patch = [A[i2], A[i3], A[i4], B[i4], C[i4], C[i3], C[i2], B[i2]]
        # drop the 4 torso quads inside the patch
        inner = {B[i3]}
        m.remove(lambda f: any(v in inner for v in f))
        sh = self.bone("upperarm" + sfx)
        el = self.bone("lowerarm" + sfx)
        wr = self.bone("hand" + sfx)
        ax_up = (el - sh).normalized()
        ax_lo = (wr - el).normalized()
        # (y, z) directions matching the patch order, in the arm's frame
        dirs = [Vector((0, -1, -1)), Vector((0, 0, -1)), Vector((0, 1, -1)), Vector((0, 1, 0)),
                Vector((0, 1, 1)), Vector((0, 0, 1)), Vector((0, -1, 1)), Vector((0, -1, 0))]
        dirs = [d.normalized() for d in dirs]
        # root ring: the arm's cross-section a little inside the shoulder, written into the patch
        root_c = sh + Vector((s * -0.02, 0, 0.0))
        rc = self.centre_of(sh + ax_up * 0.07, ax_up)
        rr = [self.cast(rc, d, 0.06) for d in dirs]
        root_c = Vector((root_c.x, rc.y, rc.z))
        for k, d in enumerate(dirs):
            r = rr[k] * st["upperarm"] * 1.12
            p = root_c + d * r
            if d.z < -0.1:
                p.x -= s * 0.035  # armpit sits inside the shoulder
                p.z -= 0.01
            if d.z > 0.1:
                p.z += 0.025 * st["shoulders"]  # deltoid cap rises over the joint
            p.x += s * 0.03 * (st["shoulders"] - 1) * 4
            if d.y < -0.1:
                # front of the root halfway to the chest's front plane, or the patch folds into a shelf
                i1 = 1 if s > 0 else 11
                ny = m.co[{0: A, 7: B, 6: C}[k][i1]].y
                if ny < p.y:
                    p.y = 0.5 * (p.y + ny)
            m.co[patch[k]] = p
            w = {"clavicle" + sfx: 0.45, "spine_03": 0.2, "upperarm" + sfx: 0.35}
            if d.z < -0.1:
                w = {"spine_03": 0.45, "upperarm" + sfx: 0.45, "clavicle" + sfx: 0.1}
            m.w[patch[k]] = _norm_w(w)
        bend = self.bend_dir("lowerarm" + sfx) or Vector((0, -1, 0))
        L_up = (el - sh).length
        L_lo = (wr - el).length
        gap = 0.045
        stations = [
            ("deltoid", sh + ax_up * L_up * 0.28, ax_up, {"upperarm" + sfx: 0.85, "clavicle" + sfx: 0.15}, st["upperarm"] * 1.12, None),
            ("bicep", sh + ax_up * L_up * 0.62, ax_up, {"upperarm" + sfx: 1.0}, st["upperarm"] * 1.06, None),
            ("elbow_pre", el, ax_up, {"upperarm" + sfx: 1.0}, st["upperarm"], ("pre", gap)),
            ("elbow", el, (ax_up + ax_lo).normalized(), {"upperarm" + sfx: 0.5, "lowerarm" + sfx: 0.5}, (st["upperarm"] + st["forearm"]) / 2, ("mid", gap)),
            ("elbow_post", el, ax_lo, {"lowerarm" + sfx: 1.0}, st["forearm"], ("post", gap)),
            ("forearm", el + ax_lo * L_lo * 0.32, ax_lo, {"lowerarm" + sfx: 1.0}, st["forearm"] * 1.08, None),
            ("wrist", wr - ax_lo * 0.012, ax_lo, {"lowerarm" + sfx: 0.5, "hand" + sfx: 0.5}, st["forearm"] * 0.95, None),
        ]
        prev, prev_c = patch, sh
        if self.detail == 0:
            stations = [st_ for st_ in stations if st_[0] in LOW_LOOPS]
        for name, c, ax, w, sc, joint in stations:
            idx = []
            c = self.centre_of(c, ax)
            for k, d in enumerate(dirs):
                r = self.cast(c, d, 0.04) * sc
                p = c + d * r
                if joint:
                    role, g = joint
                    inner = max(0.0, d.dot(bend))
                    outer = max(0.0, -d.dot(bend))
                    if role == "pre":
                        p = p - ax * g * (1 - 0.75 * inner)
                    elif role == "post":
                        p = p + ax * g * (1 - 0.75 * inner)
                    else:
                        p = c + d * r * (1 - 0.18 * inner + 0.12 * outer)
                    idx.append(m.vert(p, self.hinge_w("upperarm" + sfx, "lowerarm" + sfx, role, inner, outer)))
                    continue
                idx.append(m.vert(p, w))
            m.loops[name + sfx] = idx
            m.bridge(prev, idx, "arm" + sfx, name, prev_c, c)
            prev, prev_c = idx, c
        self._hand(s, prev, prev_c, dirs)

    def _hand(self, s, wrist, wrist_c, dirs):
        m, st = self.m, self.style
        sfx = "_l" if s > 0 else "_r"
        h = st["hand"]
        x0 = self.bone("hand" + sfx)
        mid = self.bone("middle_01" + sfx)
        tip = self.bone("middle_04_leaf" + sfx, True)
        ax = (tip - x0).normalized()

        def finger_w(d, joint):
            y = (mid + d * 0.04).y
            names = ("index", "middle", "ring", "pinky")
            ys = [self.bone(n + "_01" + sfx).y for n in names]
            best = min(range(4), key=lambda i: abs(ys[i] - y))
            return {names[best] + joint[0] + sfx: joint[1], names[best] + joint[2] + sfx: 1 - joint[1]}

        def ring(c, wy, wz, w, name, zoff=0.0):
            idx = []
            for k, d in enumerate(dirs):
                e = Vector((0, d.y * wy, d.z * wz))
                if abs(d.y) > 0.1 and abs(d.z) > 0.1:
                    e *= 0.92  # chamfered corners: a flat-backed hand, not a tube
                p = c + e + Vector((0, 0, zoff))
                idx.append(m.vert(p, w(d) if callable(w) else w))
            return idx

        palm_c = x0 + ax * 0.07
        knuck_c = mid + ax * 0.005
        fing_c = mid + ax * 0.065
        tip_c = mid + ax * 0.12
        rows = [
            ("palm", palm_c, 0.05 * h, 0.024 * h, {"hand" + sfx: 1.0}),
            ("knuckles", knuck_c, 0.052 * h, 0.019 * h, {"hand" + sfx: 1.0}),
            ("fingers", fing_c, 0.047 * h, 0.016 * h, lambda d: finger_w(d, ("_01", 0.5, "_02"))),
            ("fingertips", tip_c - Vector((0, 0, 0.004)), 0.038 * h, 0.012 * h, lambda d: finger_w(d, ("_02", 0.4, "_03"))),
        ]
        prev, prev_c = wrist, wrist_c
        if self.detail == 0:
            rows = [r_ for r_ in rows if r_[0] in LOW_LOOPS]
        for name, c, wy, wz, w in rows:
            idx = ring(c, wy, wz, w, name)
            m.bridge(prev, idx, "hand" + sfx, name, prev_c, c)
            m.loops[name + sfx] = idx
            prev, prev_c = idx, c
        cap = m.vert(tip_c + ax * 0.012 * h - Vector((0, 0, 0.006)), {"middle_03" + sfx: 1.0})
        m.cap(prev, "hand" + sfx, "fingertips", prev_c, cap)
        # thumb: replace the palm's front-lower quad (wrist->palm, dirs 7->0) with a 4-sided thumb
        a, b = wrist[7], wrist[0]
        pal = m.loops["palm" + sfx]
        c_, d_ = pal[0], pal[7]
        quad = {a, b, c_, d_}
        m.remove(lambda f: len(f) == 4 and set(f) == quad)
        base = [a, b, c_, d_]
        base_c = sum((m.co[i] for i in base), Vector()) / 4
        t2, t3, t4 = self.bone("thumb_02" + sfx), self.bone("thumb_03" + sfx), self.bone("thumb_04_leaf" + sfx, True)
        tax = (t4 - t2).normalized()
        # thumb ring vertices keep the base quad's layout, shrunk around the thumb axis
        mids = []
        for name, c, r, w in (("thumb", t3, 0.6, {"thumb_02" + sfx: 0.5, "thumb_03" + sfx: 0.5}),):
            idx = []
            for i in base:
                off = m.co[i] - base_c
                off -= tax * off.dot(tax)
                idx.append(m.vert(c + off * r * h * 0.9, w))
            m.bridge(base, idx, "hand" + sfx, "thumb", base_c, c)
            mids = idx
        apex = m.vert(t4 - tax * 0.008, {"thumb_03" + sfx: 1.0})
        m.cap(mids, "hand" + sfx, "thumb", t3, apex)

    # Leg --------------------------------------------------------------------
    def _leg(self, s):
        m, st = self.m, self.style
        sfx = "_l" if s > 0 else "_r"
        H, cH = self.trows["hip"]
        if not hasattr(self, "crotch_v"):
            cz = self.crotch - 0.01
            self.crotch_v = m.vert((0.0, cH.y, cz), {"pelvis": 0.6, "thigh_l": 0.2, "thigh_r": 0.2})
        order = list(range(0, 7)) if s > 0 else [0, 11, 10, 9, 8, 7, 6]
        root = [H[i] for i in order] + [self.crotch_v]
        for i in order:
            if i not in (0, 6):
                m.w[H[i]] = _norm_w({"pelvis": 0.55, "thigh" + sfx: 0.45})
        for i in (0, 6):
            m.w[H[i]] = _norm_w({"pelvis": 0.8, "thigh_l": 0.1, "thigh_r": 0.1})
        # the torso's bottom cap is the two leg roots: nothing to remove (the hip ring was open)
        hip = self.bone("thigh" + sfx)
        knee = self.bone("calf" + sfx)
        ank = self.bone("foot" + sfx)
        ax_up = (knee - hip).normalized()
        ax_lo = (ank - knee).normalized()
        root_c = sum((m.co[i] for i in root), Vector()) / len(root)
        root_dirs = [(m.co[i] - root_c) for i in root]
        bend = self.bend_dir("calf" + sfx) or Vector((0, 1, 0))
        L_up, L_lo = (knee - hip).length, (ank - knee).length
        gap = 0.05
        stations = [
            ("thigh_top", hip + ax_up * L_up * 0.25, ax_up, {"thigh" + sfx: 0.9, "pelvis": 0.1}, st["thigh"], None, 0.35),
            ("thigh", hip + ax_up * L_up * 0.6, ax_up, {"thigh" + sfx: 1.0}, st["thigh"], None, 0.75),
            ("knee_pre", knee, ax_up, {"thigh" + sfx: 1.0}, st["thigh"] * 0.98, ("pre", gap), 1.0),
            ("knee", knee, (ax_up + ax_lo).normalized(), {"thigh" + sfx: 0.5, "calf" + sfx: 0.5}, (st["thigh"] + st["calf"]) / 2, ("mid", gap), 1.0),
            ("knee_post", knee, ax_lo, {"calf" + sfx: 1.0}, st["calf"], ("post", gap), 1.0),
            ("calf", knee + ax_lo * L_lo * 0.3, ax_lo, {"calf" + sfx: 1.0}, st["calf"] * 1.05, None, 1.0),
            ("shin", knee + ax_lo * L_lo * 0.68, ax_lo, {"calf" + sfx: 1.0}, st["calf"], None, 1.0),
            ("ankle", ank + Vector((0, 0, 0.012)), ax_lo, {"calf" + sfx: 0.5, "foot" + sfx: 0.5}, st["foot"], None, 1.0),
        ]
        prev, prev_c = root, root_c
        dirs = None
        if self.detail == 0:
            stations = [st_ for st_ in stations if st_[0] in LOW_LOOPS]
        for name, c, ax, w, sc, joint, relax in stations:
            dirs = self._relax_dirs(root_dirs, ax, relax, s)
            idx = []
            c = self.centre_of(c, ax)
            for k, d in enumerate(dirs):
                r = self.cast(c, d, 0.05) * sc
                p = c + d * r
                if joint:
                    role, g = joint
                    inner = max(0.0, d.dot(bend))
                    outer = max(0.0, -d.dot(bend))
                    if role == "pre":
                        p = p - ax * g * (1 - 0.75 * inner)
                    elif role == "post":
                        p = p + ax * g * (1 - 0.75 * inner)
                    else:
                        p = c + d * r * (1 - 0.15 * inner + 0.12 * outer)
                    idx.append(m.vert(p, self.hinge_w("thigh" + sfx, "calf" + sfx, role, inner, outer)))
                    continue
                idx.append(m.vert(p, w))
            m.loops[name + sfx] = idx
            m.bridge(prev, idx, "leg" + sfx, name, prev_c, c)
            prev, prev_c = idx, c
        self._foot(s, prev, prev_c, dirs)

    def _relax_dirs(self, root_dirs, ax, relax, s):
        """Root-ring directions projected across the limb axis, eased toward even spacing."""
        u = Vector((1, 0, 0)) if abs(ax.x) < 0.9 else Vector((0, 1, 0))
        u = (u - ax * u.dot(ax)).normalized()
        v = ax.cross(u)
        n = len(root_dirs)
        angs = []
        for d in root_dirs:
            p = d - ax * d.dot(ax)
            angs.append(math.atan2(p.dot(v), p.dot(u)))
        sign = 1 if sum(((angs[(k + 1) % n] - angs[k] + math.pi) % (2 * math.pi)) - math.pi for k in range(n)) > 0 else -1
        step = sign * 2 * math.pi / n
        base = math.atan2(sum(math.sin(a - k * step) for k, a in enumerate(angs)),
                          sum(math.cos(a - k * step) for k, a in enumerate(angs)))
        out = []
        for k, a in enumerate(angs):
            target = base + k * step
            diff = (target - a + math.pi) % (2 * math.pi) - math.pi
            b = a + diff * relax
            out.append((u * math.cos(b) + v * math.sin(b)).normalized())
        return out

    def _foot(self, s, ankle, ankle_c, dirs):
        m, st = self.m, self.style
        sfx = "_l" if s > 0 else "_r"
        f = st["foot"]
        foot_b, ball = self.bone("foot" + sfx), self.bone("ball" + sfx)
        toe = self.bone("ball_leaf" + sfx, True)
        centre = Vector((foot_b.x, (foot_b.y + toe.y) / 2 + 0.02, 0.0))
        heel_y, toe_y = foot_b.y + 0.06, toe.y + 0.02
        half_len = (heel_y - toe_y) / 2 * f
        half_w = 0.052 * f
        cy = (heel_y + toe_y) / 2

        fc = self.centre_of(Vector((foot_b.x, cy, 0.025)), Vector((0, 0, 1)))
        fc.z = 0.025
        cy = fc.y
        half_len = 0.0
        for dy in (-1, 1):
            half_len = max(half_len, self.cast(fc, Vector((0, dy, 0)), 0.15))

        def outline(d):
            d2 = Vector((d.x, d.y, 0))
            if d2.length < 1e-6:
                d2 = Vector((0, -1, 0))
            d2.normalize()
            r = self.cast(fc, d2, 0.06)
            # boot: a little wider at the sides, toe squared off
            r *= _lerp(1.08, 1.0, abs(d2.y)) * f
            return Vector((fc.x + d2.x * r, fc.y + d2.y * r, 0))

        def fw(p):
            t = max(0.0, min(1.0, (ball.y + 0.03 - p.y) / 0.06))
            return {"foot" + sfx: 1 - t, "ball" + sfx: t}

        top, sole = [], []
        for d in dirs:
            p = outline(d)
            toe_t = max(0.0, min(1.0, (cy - p.y) / half_len))
            pz = _lerp(0.085, 0.04, toe_t ** 1.5)
            q = Vector((foot_b.x + (p.x - foot_b.x) * 0.92, p.y, pz))
            top.append(m.vert(q, fw(q)))
            sole.append(m.vert(Vector((p.x, p.y, 0.0)), fw(p)))
        core = Vector((foot_b.x, cy, 0.04))
        m.bridge(ankle, top, "foot" + sfx, "instep", ankle_c, core)
        m.bridge(top, sole, "foot" + sfx, "sole_edge", core, core)
        m.cap(sole, "foot" + sfx, "sole", core + Vector((0, 0, 0.05)))
        m.loops["foot_top" + sfx] = top

    # Head -------------------------------------------------------------------
    # Built on its own grid, not fitted (the mannequin head is a featureless egg).
    # H = chin to crown. A base skull profile (front / side / back radius per height, as
    # fractions of H) is sculpted by a field of features, each a smooth bump in
    # (angle round the head, height) space with its own slider. Columns crowd toward the face.
    HEAD_COLS = [0, 9, 19, 30, 43, 58, 78, 104, 136, 162, 180]
    HEAD_PROFILE = (  # h, front, side, back
        (-0.17, 0.22, 0.25, 0.25),
        (0.00, 0.24, 0.27, 0.26),
        (0.06, 0.33, 0.30, 0.28),
        (0.13, 0.38, 0.33, 0.32),
        (0.20, 0.40, 0.35, 0.36),
        (0.27, 0.41, 0.36, 0.39),
        (0.33, 0.41, 0.37, 0.41),
        (0.40, 0.40, 0.375, 0.43),
        (0.47, 0.40, 0.38, 0.44),
        (0.55, 0.40, 0.38, 0.445),
        (0.605, 0.39, 0.378, 0.445),
        (0.69, 0.37, 0.367, 0.44),
        (0.78, 0.33, 0.34, 0.40),
        (0.90, 0.24, 0.26, 0.30),
    )
    # name: (slider, amplitude (fraction of H, + = out), angle deg, angle width, height, height width)
    FACE_FEATURES = (
        ("nose_ridge", "nose", 0.085, 0, 6, 0.42, 0.07),
        ("nose_tip", "nose", 0.15, 0, 7, 0.32, 0.035),
        ("nostrils", "nose", 0.045, 12, 6, 0.29, 0.03),
        ("under_nose", "nose", -0.03, 0, 12, 0.26, 0.02),
        ("sockets", "brow", -0.065, 27, 13, 0.465, 0.05),
        ("brow_ridge", "brow", 0.05, 22, 22, 0.56, 0.035),
        ("glabella", "brow", 0.02, 0, 8, 0.53, 0.03),
        ("cheekbones", "cheekbones", 0.04, 48, 14, 0.38, 0.05),
        ("cheek_hollow", "cheekbones", -0.025, 45, 14, 0.22, 0.05),
        ("upper_lip", "lips", 0.025, 0, 18, 0.21, 0.025),
        ("mouth_line", "lips", -0.02, 0, 22, 0.185, 0.012),
        ("lower_lip", "lips", 0.018, 0, 15, 0.155, 0.02),
        ("chin", "chin", 0.08, 0, 16, 0.065, 0.04),
        ("jaw_angle", "jaw", 0.035, 76, 14, 0.12, 0.06),
        ("ears", "ears", 0.14, 98, 8, 0.43, 0.075),
        ("temples", "brow", -0.02, 72, 10, 0.6, 0.06),
    )

    def head_radius(self, a_deg, h):
        rows = self.HEAD_PROFILE
        h = max(rows[0][0], min(rows[-1][0], h))
        for r0, r1 in zip(rows, rows[1:]):
            if h <= r1[0]:
                t = (h - r0[0]) / (r1[0] - r0[0])
                fr, sr, br = (_lerp(r0[i], r1[i], t) for i in (1, 2, 3))
                break
        a = math.radians(a_deg)
        lon = fr if math.cos(a) > 0 else br
        return 1.0 / math.sqrt((math.cos(a) / lon) ** 2 + (math.sin(a) / sr) ** 2)

    def face_field(self, a_deg, h):
        st = self.style
        out = 0.0
        a_abs = abs(a_deg)
        for name, slider, amp, a0, wa, h0, wh in self.FACE_FEATURES:
            da = (a_abs - a0) / wa
            dh = (h - h0) / wh
            out += amp * st.get(slider, 1.0) * math.exp(-(da * da + dh * dh))
        return out

    def _head(self):
        if self.head_preset:
            return self._head_base()
        m, st = self.m, self.style
        C, cC = self.trows["collar"]
        head_b = self.bone("Head")
        H = 0.225 * st["head"]
        chin = head_b.z - 0.005
        yc = head_b.y - 0.006
        self.head_H, self.head_chin, self.head_yc = H, chin, yc
        hc = LOW_HEAD_COLS if self.detail == 0 else self.HEAD_COLS
        cols = hc + [-a for a in reversed(hc[1:-1])]
        cols = [a % 360 for a in cols]
        cols.sort()
        names = ["neck", "under_chin", "chin", "jaw", "mouth", "nose_base", "nose", "cheek", "eyes",
                 "brow", "brow_top", "forehead", "crown_low", "crown"]
        prev, prev_c, prev_name = C, cC, "collar"
        low = self.detail == 0
        rows = LOW_HEAD if low else [(name, r[0]) for name, r in zip(names, self.HEAD_PROFILE)]
        table = {}
        if low:
            for slider, row, col, amt in LOW_FACE:
                table[(row, col)] = table.get((row, col), 0.0) + amt * st.get(slider, 1.0)
        for name, h in rows:
            z = chin + h * H
            neck = name == "neck"
            c = Vector((0.0, yc + (0.035 if neck else 0.0), z))
            idx = []
            for a in cols:
                a_s = a if a <= 180 else a - 360
                r = self.head_radius(a_s, h)
                if name in ("chin", "jaw", "mouth"):
                    r *= _lerp(1.0, st["jaw"], abs(math.sin(math.radians(a_s))))
                if low:
                    r += table.get((name, abs(round(a_s))), 0.0)
                elif not neck:
                    r += self.face_field(a_s, h)
                d = Vector((math.sin(math.radians(a_s)), -math.cos(math.radians(a_s)), 0.0))
                p = c + d * r * H * (st["neck"] if neck else 1.0)
                w = {"neck_01": 1.0} if neck else ({"neck_01": 0.3, "Head": 0.7} if name == "under_chin" else {"Head": 1.0})
                idx.append(m.vert(p, w))
            m.loops[name] = idx
            tag = "neck" if neck else "head"
            if len(prev) == len(idx):
                m.bridge(prev, idx, tag, prev_name, prev_c, c)
            else:
                m.zipper(prev, idx, tag, prev_name, prev_c, c)
            prev, prev_c, prev_name = idx, c, name
        apex = m.vert(Vector((0, yc + 0.02 * H, chin + H)), {"Head": 1.0})
        m.cap(prev, "head", "crown", prev_c, apex)
        self.head_cols = cols

    def _head_base(self):
        """Baked base head (facet_head): a CC0 base head shaped by the preset and the face sliders,
        the hand-placed ~340-tri layout cast onto it, stitched to the collar ring. The source head
        is kept (self.head_high) for the Atlas to bake the face chart from."""
        fh = head_module()
        m, st = self.m, self.style
        C, cC = self.trows["collar"]
        head_b = self.bone("Head")
        H = 0.225 * st["head"]
        chin = head_b.z - 0.005
        yc = head_b.y - 0.006
        self.head_H, self.head_chin, self.head_yc = H, chin, yc
        kind, sliders = fh["HEAD_PRESETS"][self.head_preset]
        keys = ("nose", "brow", "cheekbones", "lips", "chin", "jaw", "ears", "neck")
        spec = fh["HeadSpec"](H, chin, yc, style={k: st.get(k, 1.0) * sliders.get(k, 1.0) for k in keys},
                              look=self.head_look)
        high = fh["base_head"](spec, kind, name=self.name + "_HeadSrc")
        for ob in high:
            ob.hide_render = True
        self.head_spec, self.head_high = spec, high
        verts, tris = fh["low_head_geometry"](spec, high)
        hs = [(v[2] - chin) / H for v in verts]
        idx = []
        for v, h in zip(verts, hs):
            t = min(max((h + 0.17) / 0.22, 0.0), 1.0)  # neck_01 at the neck base, Head from just under the chin
            idx.append(m.vert(Vector(v), {"neck_01": 1 - t, "Head": t}))
        for f in tris:
            hc = sum(hs[i] for i in f) / 3
            m.face([idx[i] for i in f], "head" if hc >= 0.0 else "neck", "head", None)
        # open boundary at the neck: walk it from the front centre toward +X, like the collar ring
        count = {}
        for f in tris:
            for k in range(3):
                e = tuple(sorted((f[k], f[(k + 1) % 3])))
                count[e] = count.get(e, 0) + 1
        bverts = sorted({i for e, n in count.items() if n == 1 for i in e})
        nc = sum((Vector(verts[i]) for i in bverts), Vector()) / len(bverts)
        ang = {i: math.atan2(verts[i][0], -(verts[i][1] - nc.y)) % (2 * math.pi) for i in bverts}
        ring = sorted(bverts, key=lambda i: (ang[i] if ang[i] < 2 * math.pi - 1e-4 else 0.0))
        ring = [idx[i] for i in ring]
        m.zipper(C, ring, "neck", "collar", cC, nc)
        m.loops["neck"] = ring
        # gear fits helmets and hoods to these: a nose-height ring (unused ghost vertices) and the crown
        m.loops["nose"] = [m.vert(Vector((0, yc, chin)) + Vector((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0))
                                  * self.head_radius(a, 0.285) * H + Vector((0, 0, 0.285 * H)), {"Head": 1.0})
                           for a in range(0, 360, 30)]
        m.loops["crown"] = [idx[i] for i, h in enumerate(hs) if h > 0.88]
        self.head_cols = []

    # --- materials -----------------------------------------------------------
    def dress(self, rules, default="skin"):
        """rules: [(palette name, predicate(FaceInfo))...], first match wins."""
        self.rules, self.default_mat = rules, default
        return self

    def face_infos(self):
        out = []
        for i, f in enumerate(self.m.faces):
            pts = [self.m.co[v] for v in f]
            c = sum(pts, Vector()) / len(pts)
            n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
            n = n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))
            if self.m.fcore[i] is not None and n.dot(c - self.m.fcore[i]) < 0:
                n = -n
            side = 1 if c.x > 0.02 else (-1 if c.x < -0.02 else 0)
            out.append(FaceInfo(self.m.ftag[i], self.m.fring[i], c, n, side, i))
        return out

    # --- triangulation + Blender mesh ----------------------------------------
    def triangles(self):
        """Faces split into triangles with outward winding and convex diagonals."""
        m = self.m
        tris, owner = [], []
        for fi, f in enumerate(m.faces):
            core = m.fcore[fi]
            pts = [m.co[v] for v in f]
            cen = sum(pts, Vector()) / len(pts)

            def oriented(t):
                if core is None:
                    return t
                a, b, c = (m.co[v] for v in t)
                n = (b - a).cross(c - a)
                return t if n.dot(cen - core) >= 0 else (t[0], t[2], t[1])

            if len(f) == 3:
                cand = [[tuple(f)]]
            elif len(f) == 4:
                a, b, c, d = f
                opts = [[(a, b, c), (a, c, d)], [(b, c, d), (b, d, a)]]
                scored = []
                for (t1, t2), (other, diag) in zip(opts, ((d, (a, c)), (a, (b, d)))):
                    p0, p1, p2 = (m.co[v] for v in t1)
                    n = (p1 - p0).cross(p2 - p0)
                    if n.dot(cen - core) < 0:
                        n = -n
                    convex = (m.co[other] - p0).dot(n) <= 1e-9
                    length = (m.co[diag[0]] - m.co[diag[1]]).length
                    scored.append((0 if convex else 1, length, [t1, t2]))
                scored.sort(key=lambda s: (s[0], s[1]))
                cand = [scored[0][2]]
            else:
                # ngon cap (sole): fan from the vertex nearest the centroid's projection
                n = len(f)
                cand = [[(f[0], f[k], f[k + 1]) for k in range(1, n - 1)]]
            for t in cand[0]:
                tris.append(oriented(t))
                owner.append(fi)
        return tris, owner

    def realise(self, shading="facet", angle=38.0, paint=True, character=None):
        """Make the skinned Blender object (on a fresh UAL rig unless one is given)."""
        m = self.m
        rules = getattr(self, "rules", [])
        default = getattr(self, "default_mat", "skin")
        infos = self.face_infos()
        fmat = []
        for fi in infos:
            fmat.append(next((mat for mat, pred in rules if pred(fi)), default))
        tris, owner = self.triangles()
        self.tri_tag = [m.ftag[o] for o in owner]
        self.tri_mat = [fmat[o] for o in owner]
        self.tri_ring = [m.fring[o] for o in owner]
        # drop vertices no face uses (the torso vertex inside each arm patch)
        used = sorted({v for t in tris for v in t})
        remap = {o: i for i, o in enumerate(used)}
        tris = [tuple(remap[v] for v in t) for t in tris]
        weights = [m.w[o] for o in used]
        self.rings = {k: [remap[v] for v in idx] for k, idx in m.loops.items() if all(v in remap for v in idx)}
        names = sorted(set(fmat))
        me = bpy.data.meshes.new(self.name + "_Body")
        me.from_pydata([tuple(m.co[o]) for o in used], [], tris)
        for nm in names:
            me.materials.append(worn(nm))
        me.polygons.foreach_set("material_index", [names.index(fmat[o]) for o in owner])
        me.update()
        ch = character or Character(self.name)
        obj = bpy.data.objects.new(self.name + "_Body", me)
        obj["palette"] = default
        ch.col.objects.link(obj)
        for vi, w in enumerate(weights):
            for b, val in w.items():
                vg = obj.vertex_groups.get(b) or obj.vertex_groups.new(name=b)
                vg.add([vi], val, "REPLACE")
        ch._skin(obj)
        self.obj = obj
        self.shade(shading, angle)
        if paint:
            self.paint()
        return ch

    def shade(self, mode="facet", angle=38.0):
        me = self.obj.data
        flat = mode == "flat"
        me.polygons.foreach_set("use_smooth", [not flat] * len(me.polygons))
        if mode == "facet":
            me.set_sharp_from_angle(angle=math.radians(angle))
            # material boundaries are always hard: cloth meeting skin is a form change
            bm = bmesh.new()
            bm.from_mesh(me)
            sharp = [False] * len(me.edges)
            soft = [False] * len(me.edges)  # the head is smooth-shaded: its planes come from the paint
            tags = getattr(self, "tri_tag", None)
            for e in bm.edges:
                if len(e.link_faces) != 2:
                    continue
                f0, f1 = e.link_faces
                if f0.material_index != f1.material_index:
                    sharp[e.index] = True
                elif tags and tags[f0.index] in ("head", "neck") and tags[f1.index] in ("head", "neck"):
                    soft[e.index] = True
            bm.free()
            attr = me.attributes.get("sharp_edge") or me.attributes.new("sharp_edge", "BOOLEAN", "EDGE")
            for i, (s, so) in enumerate(zip(sharp, soft)):
                if s:
                    attr.data[i].value = True
                elif so:
                    attr.data[i].value = False
        elif mode == "smooth":
            a = me.attributes.get("sharp_edge")
            if a:
                me.attributes.remove(a)
        me.update()
        self.shading = mode

    def paint(self, strength=1.0, seed=7):
        """Painted-light layer 'wear' (face-corner colour): top-lit, front-lit, cavities dark,
        feet darker than the head, a small per-face tone shift so facets read as planes."""
        me = self.obj.data
        rnd = random.Random(seed)
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.verts.ensure_lookup_table()
        cav = []
        for v in bm.verts:
            c, k = 0.0, 0
            for e in v.link_edges:
                d = e.other_vert(v).co - v.co
                if d.length > 1e-7:
                    c += v.normal.dot(d.normalized())
                    k += 1
            cav.append(max(0.0, c / k if k else 0.0))
        bm.free()
        zs = [v.co.z for v in me.vertices]
        z0, z1 = min(zs), max(zs)
        attr = me.color_attributes.get("wear")
        if attr:
            me.color_attributes.remove(attr)
        attr = me.color_attributes.new("wear", "FLOAT_COLOR", "CORNER")
        normals = me.corner_normals if self.shading != "flat" else None
        for p in me.polygons:
            jitter = rnd.uniform(-0.03, 0.03) * strength
            for li in p.loop_indices:
                vi = me.loops[li].vertex_index
                n = p.normal if normals is None else Vector(normals[li].vector)
                h = (me.vertices[vi].co.z - z0) / (z1 - z0)
                val = 0.80 + 0.13 * n.z + 0.05 * max(0.0, -n.y) - 0.5 * min(cav[vi] * 2.0, 0.5) * 0.6
                val += 0.06 * (h - 0.5) + jitter
                val = _lerp(0.85, val, strength)
                val = max(0.4, min(1.0, val))
                attr.data[li].color = (val, val, val, 1.0)
        me.color_attributes.active_color = attr
        return self.obj

    # --- checks ----------------------------------------------------------------
    JOINTS = ("elbow_l", "elbow_r", "knee_l", "knee_r", "wrist_l", "wrist_r", "ankle_l", "ankle_r",
              "deltoid_l", "deltoid_r", "thigh_top_l", "thigh_top_r", "neck")

    def report(self, ch, poses=(("Sword_Attack", 0.45), ("Punch_Jab", 0.5), ("Jog_Fwd_Loop", 0.25),
                                ("Jog_Fwd_Loop", 0.75), ("Spell_Simple_Shoot", 0.5), ("Roll", 0.4))):
        """Topology, weights and how much each joint ring's cross-section area survives posing
        (1.0 = keeps its area; below 0.6 is a collapse, the 'candy wrapper')."""
        me = self.obj.data
        lines = []
        bm = bmesh.new()
        bm.from_mesh(me)
        nonman = sum(1 for e in bm.edges if not e.is_manifold)
        bm.free()
        infl = [len(v.groups) for v in me.vertices]
        unw = sum(1 for v in me.vertices if sum(g.weight for g in v.groups) < 0.99)
        lines.append(f"tris {len(me.polygons)}  verts {len(me.vertices)}  materials {len(me.materials)}  "
                     f"non-manifold edges {nonman}  max influences {max(infl)}  unnormalised {unw}")

        def area(cos, idx):
            pts = [cos[i] for i in idx]
            n = Vector()
            for a, b in zip(pts, pts[1:] + pts[:1]):
                n += a.cross(b)
            return n.length / 2

        rest = [v.co.copy() for v in me.vertices]
        rig = ch.rig
        ad = rig.animation_data or rig.animation_data_create()
        old = ad.action
        worst = {}
        for name, t in poses:
            act = bpy.data.actions.get(name + "_Armature") or bpy.data.actions.get(name)
            if not act:
                continue
            ad.action = act
            f0, f1 = act.frame_range
            bpy.context.scene.frame_set(int(f0 + (f1 - f0) * t))
            dg = bpy.context.evaluated_depsgraph_get()
            ev = self.obj.evaluated_get(dg)
            cos = [v.co.copy() for v in ev.data.vertices]
            for j in self.JOINTS:
                idx = self.rings.get(j)
                if not idx:
                    continue
                r = area(cos, idx) / max(area(rest, idx), 1e-9)
                if j not in worst or r < worst[j][0]:
                    worst[j] = (r, name)
        ad.action = old
        if old is None:
            for pb in rig.pose.bones:
                pb.matrix_basis = Matrix()
        bpy.context.scene.frame_set(1)
        for j, (r, name) in sorted(worst.items(), key=lambda kv: kv[1][0]):
            flag = "  << collapse" if r < 0.6 else ""
            lines.append(f"  {j:12s} min area {r:4.2f} ({name}){flag}")
        return "\n".join(lines)


def pose(ch, clip_name, t):
    """Put a Character's rig on a clip at fraction t (0..1) for review renders."""
    rig = ch.rig
    ad = rig.animation_data or rig.animation_data_create()
    act = bpy.data.actions.get(clip_name + "_Armature") or bpy.data.actions[clip_name]
    ad.action = act
    f0, f1 = act.frame_range
    bpy.context.scene.frame_set(int(f0 + (f1 - f0) * t))
    return ch


# Gear builders (armour plates, domes, cuffs, cloth panels) live in facet_gear.py, hair in facet_hair.py.
for _f in ("facet_paint.py", "facet_texture.py", "facet_gear.py", "facet_hair.py"):
    exec(compile(open(os.path.join(PROJECT_ROOT, "tools", "blender", _f), encoding="utf-8").read(), _f, "exec"), globals())
