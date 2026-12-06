"""Clockwork Tripod: a Victorian brass-and-iron walker on three lattice legs with a cannon turret.

Run in Blender (MCP or Scripting tab). Set EXPORT / REVIEW_DIR before exec.
Hard-surface pieces from aether_kit (worn palette materials), each bound rigidly to one bone of
its own rig, joined into one skinned mesh. Clips are keyed in code; the legs are posed by a
two-bone IK so the feet stay planted while the hull bobs, recoils and collapses.

Body space: metres, Z up, front -Y, left +X, feet on z=0.
Legs: one at the back (+Y), two at the front quarters, so the cannon points between them.
"""
import bpy
import math
import os
from mathutils import Matrix, Quaternion, Vector

PROJECT_ROOT = r"S:\projects\Project Aether"
EXPORT = globals().get("EXPORT", False)
REVIEW_DIR = globals().get("REVIEW_DIR", None)
OUT = os.path.join(PROJECT_ROOT, "assets", "models", "constructs", "clockwork_tripod.glb")
NAME = "Tripod"
FPS = 30

kit = {}
exec(open(os.path.join(PROJECT_ROOT, "tools", "blender", "aether_kit.py"), encoding="utf-8").read(), kit)
lathe, tube, box, prism, at, sphere, cyl = (kit[n] for n in ("lathe", "tube", "box", "prism", "at", "sphere", "cyl"))
Geo, mesh_object, finish, fresh_collection = (kit[n] for n in ("Geo", "mesh_object", "finish", "fresh_collection"))

# --- layout -------------------------------------------------------------------------------
HULL_Z = 1.55
LEG_ANGLES = {0: 90.0, 1: -30.0, 2: -150.0}  # back, front-left, front-right
HIP_R, HIP_Z = 0.47, 1.5
KNEE_R, KNEE_Z = 0.9, 2.02
FOOT_R = 1.15
TURRET_Z = 1.9
PIVOT = Vector((0.0, -0.16, 2.03))  # cannon trunnion
GEAR_ANGLES = {"l": 30.0, "r": 150.0}


def radial(deg):
    a = math.radians(deg)
    return Vector((math.cos(a), math.sin(a), 0.0)), Vector((-math.sin(a), math.cos(a), 0.0))


def hip(i):
    d, _t = radial(LEG_ANGLES[i])
    return d * HIP_R + Vector((0, 0, HIP_Z))


def knee(i):
    d, _t = radial(LEG_ANGLES[i])
    return d * KNEE_R + Vector((0, 0, KNEE_Z))


def foot(i):
    d, _t = radial(LEG_ANGLES[i])
    return d * FOOT_R + Vector((0, 0, 0.06))


def gear_centre(side):
    d, _t = radial(GEAR_ANGLES[side])
    return d * 0.45 + Vector((0, 0, 1.68))


def pinion_centre(side):
    d, t = radial(GEAR_ANGLES[side])
    s = 1.0 if side == "l" else -1.0
    return gear_centre(side) + t * 0.15 * s + Vector((0, 0, 0.15))


KEY_AXIS = Vector((0.0, 0.55, 0.83)).normalized()
KEY_BASE = Vector((0.0, 0.2, 1.84))


def bone_list():
    b = [("root", Vector((0, 0, 0)), Vector((0, 0, 0.3)), None),
         ("hull", Vector((0, 0, 1.4)), Vector((0, 0, 1.8)), "root"),
         ("turret", Vector((0, 0, TURRET_Z)), Vector((0, 0, 2.25)), "hull"),
         ("barrel", PIVOT, PIVOT + Vector((0, -0.4, 0)), "turret"),
         ("key", KEY_BASE, KEY_BASE + KEY_AXIS * 0.2, "hull")]
    for side in ("l", "r"):
        d, _t = radial(GEAR_ANGLES[side])
        b.append(("gear_" + side, gear_centre(side), gear_centre(side) + d * 0.1, "hull"))
        b.append(("pinion_" + side, pinion_centre(side), pinion_centre(side) + d * 0.1, "hull"))
    for i in LEG_ANGLES:
        b.append(("thigh_%d" % i, hip(i), knee(i), "hull"))
        b.append(("shin_%d" % i, knee(i), foot(i), "thigh_%d" % i))
    return b


# --- geometry helpers ---------------------------------------------------------------------
class Build:
    """Pieces bucketed by (bone, material, bevel); each bucket becomes one finished object."""

    def __init__(self):
        self.buckets = {}

    def add(self, bone, mat, geo, matrix=None, bevel=0.002):
        key = (bone, mat, bevel)
        g = self.buckets.setdefault(key, Geo())
        g.add(geo, matrix)


def toward(v):
    """Rotation taking +Z onto v (4x4)."""
    return Vector((0, 0, 1)).rotation_difference(Vector(v).normalized()).to_matrix().to_4x4()


def place(origin, axis, spin=0.0):
    return Matrix.Translation(origin) @ toward(axis) @ Matrix.Rotation(spin, 4, "Z")


def gear(r_out, teeth, depth, th, r_in):
    """Toothed ring in XY, thickness along Z, centred on the origin."""
    n = teeth * 4
    outer = []
    for k in range(teeth):
        for j, (f, rr) in enumerate(((0.0, r_out - depth), (0.18, r_out), (0.5, r_out), (0.68, r_out - depth))):
            a = 2 * math.pi * (k + f) / teeth
            outer.append((math.cos(a) * rr, math.sin(a) * rr))
    inner = [(math.cos(2 * math.pi * k / n) * r_in, math.sin(2 * math.pi * k / n) * r_in) for k in range(n)]
    h = th * 0.5
    verts = [(x, y, h) for x, y in outer] + [(x, y, -h) for x, y in outer] + [(x, y, h) for x, y in inner] + [(x, y, -h) for x, y in inner]
    OT, OB, IT, IB = 0, n, 2 * n, 3 * n
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append((OT + i, OT + j, IT + j, IT + i))
        faces.append((OB + i, IB + i, IB + j, OB + j))
        faces.append((OB + i, OB + j, OT + j, OT + i))
        faces.append((IB + i, IT + i, IT + j, IB + j))
    return verts, faces, [False] * len(faces)


def full_gear(b, bone, mat, centre, axis, r, teeth, th, spokes, hub_mat="darksteel"):
    m = place(centre, axis)
    b.add(bone, mat, gear(r, teeth, r * 0.12, th, r * 0.72), m, bevel=0.0)
    for k in range(spokes):
        a = 2 * math.pi * k / spokes
        b.add(bone, mat, box((r * 0.68, r * 0.12, th * 0.7), (r * 0.38, 0, 0)), m @ Matrix.Rotation(a, 4, "Z"))
    b.add(bone, hub_mat, cyl(r * 0.2, r * 0.16, th * 2.2, 8, False), m)


def ring_of(b, bone, mat, n, centre_z, radius, size, start=0.0, z_axis=None):
    for k in range(n):
        a = start + 2 * math.pi * k / n
        b.add(bone, mat, sphere(size, 5, 2), at(math.cos(a) * radius, math.sin(a) * radius, centre_z), bevel=0.0)


def lattice(b, bone, mat, a, c, side, w0, w1, rail_r, struts, seg=6):
    """Two rails from a to c (spread along `side`, width w0 -> w1) with zigzag struts."""
    rails = []
    for s in (-0.5, 0.5):
        p0, p1 = a + side * w0 * s, c + side * w1 * s
        b.add(bone, mat, tube([p0, p1], rail_r, seg), bevel=0.0)
        rails.append((p0, p1))
    for k in range(struts):
        f0, f1 = k / struts, (k + 1) / struts
        lo = rails[k % 2][0].lerp(rails[k % 2][1], f0)
        hi = rails[(k + 1) % 2][0].lerp(rails[(k + 1) % 2][1], f1)
        b.add(bone, mat, tube([lo, hi], rail_r * 0.65, 4), bevel=0.0)


def truss3(b, bone, mat, a, c, r0, r1, rail_r, struts, spin=0.0):
    """Triangular three-rail truss from a to c tapering r0 -> r1."""
    axis = (c - a).normalized()
    m = toward(axis).to_3x3()
    rails = []
    for k in range(3):
        ang = spin + 2 * math.pi * k / 3
        off = m @ Vector((math.cos(ang), math.sin(ang), 0))
        p0, p1 = a + off * r0, c + off * r1
        b.add(bone, mat, tube([p0, p1], rail_r, 5), bevel=0.0)
        rails.append((p0, p1))
    for k in range(struts):
        f0, f1 = k / struts, (k + 1) / struts
        lo = rails[k % 3][0].lerp(rails[k % 3][1], f0)
        hi = rails[(k + 1) % 3][0].lerp(rails[(k + 1) % 3][1], f1)
        b.add(bone, mat, tube([lo, hi], rail_r * 0.6, 4), bevel=0.0)


def along(a, c, profile, seg=10):
    """Lathe profile [(t, r)] with t in metres from a toward c."""
    axis = (c - a).normalized()
    return lathe(profile, seg), Matrix.Translation(a) @ toward(axis)


# --- the model ----------------------------------------------------------------------------
def build_geometry():
    b = Build()
    # Hull: an iron bowl, a riveted brass belt and a brass dome; gilt pendant below.
    b.add("hull", "iron", lathe([(1.13, 0.06), (1.2, 0.2), (1.29, 0.32), (1.38, 0.41), (1.48, 0.455)], 16))
    b.add("hull", "brass", lathe([(1.47, 0.445), (1.485, 0.478), (1.615, 0.478), (1.63, 0.445)], 16))
    b.add("hull", "tarnished", lathe([(1.62, 0.44), (1.7, 0.42), (1.78, 0.37), (1.85, 0.29), (1.9, 0.21), (1.905, 0.0)], 16))
    b.add("hull", "gilt", lathe([(0.98, 0.0), (1.0, 0.03), (1.04, 0.045), (1.08, 0.03), (1.11, 0.05), (1.14, 0.07)], 10))
    ring_of(b, "hull", "darksteel", 24, 1.55, 0.482, 0.012)
    ring_of(b, "hull", "darksteel", 16, 1.44, 0.437, 0.01, start=0.2)
    # Dome ribs: brass straps down the dome between the legs.
    for deg in (30.0, 150.0, -90.0, 90.0, -30.0, -150.0):
        d, _t = radial(deg)
        pts = [d * 0.445 + Vector((0, 0, 1.63)), d * 0.425 + Vector((0, 0, 1.71)), d * 0.375 + Vector((0, 0, 1.79)),
               d * 0.3 + Vector((0, 0, 1.86)), d * 0.22 + Vector((0, 0, 1.91))]
        b.add("hull", "gilt", tube(pts, 0.012, 4, smooth=False), bevel=0.0)
    # Clock dial on the front of the dome, tilted up.
    dial = Matrix.Translation((0, -0.405, 1.735)) @ Matrix.Rotation(math.radians(55), 4, "X")
    b.add("hull", "porcelain", cyl(0.13, 0.13, 0.02, 20, False), dial)
    b.add("hull", "brass", lathe([(-0.012, 0.13), (-0.01, 0.152), (0.012, 0.155), (0.02, 0.142), (0.02, 0.128), (-0.012, 0.128)], 20), dial)
    for k in range(12):
        a = 2 * math.pi * k / 12
        big = k % 3 == 0
        b.add("hull", "blackened", box((0.012 if big else 0.007, 0.03 if big else 0.018, 0.006),
                                       (0, 0.1 if big else 0.106, 0.011)), dial @ Matrix.Rotation(a, 4, "Z"), bevel=0.0)
    b.add("hull", "blackened", box((0.012, 0.075, 0.005), (0, 0.033, 0.016)), dial @ Matrix.Rotation(math.radians(-60), 4, "Z"), bevel=0.0)
    b.add("hull", "blackened", box((0.008, 0.105, 0.005), (0, 0.048, 0.02)), dial @ Matrix.Rotation(math.radians(160), 4, "Z"), bevel=0.0)
    b.add("hull", "gilt", cyl(0.016, 0.016, 0.02, 8), dial @ Matrix.Translation((0, 0, 0.018)))
    # Exposed gear trains on the flanks: a big wheel driving a pinion, on bearing plates.
    for side in ("l", "r"):
        d, t = radial(GEAR_ANGLES[side])
        c, p = gear_centre(side), pinion_centre(side)
        b.add("hull", "darksteel", cyl(0.05, 0.05, 0.2, 10), place(c - d * 0.1, d))
        b.add("hull", "darksteel", cyl(0.028, 0.028, 0.3, 8), place(p - d * 0.15, d))
        full_gear(b, "gear_" + side, "brass", c, d, 0.17, 18, 0.024, 5)
        full_gear(b, "pinion_" + side, "steel", p, d, 0.085, 9, 0.022, 3, hub_mat="brass")
    # Wind-up key in the back of the dome.
    b.add("hull", "gilt", lathe([(0.0, 0.055), (0.03, 0.05), (0.04, 0.035)], 12), Matrix.Translation(KEY_BASE - KEY_AXIS * 0.02) @ toward(KEY_AXIS))
    km = Matrix.Translation(KEY_BASE) @ toward(KEY_AXIS)
    b.add("key", "brass", lathe([(0.0, 0.018), (0.16, 0.016), (0.17, 0.026), (0.19, 0.026), (0.2, 0.018)], 8), km)
    for s in (-1, 1):
        loop = [Vector((s * (0.065 + 0.055 * math.cos(a)), 0.0, 0.27 + 0.055 * math.sin(a))) for a in
                [2 * math.pi * k / 12 for k in range(13)]]
        b.add("key", "brass", tube(loop, 0.014, 6), km, bevel=0.0)
    b.add("key", "brass", box((0.05, 0.03, 0.08), (0, 0, 0.23)), km)
    # Hip mounts: iron collars with brass ball joints.
    for i in LEG_ANGLES:
        d, t = radial(LEG_ANGLES[i])
        h = hip(i)
        b.add("hull", "iron", cyl(0.075, 0.065, 0.12, 10), place(h - d * 0.03, d))
        b.add("thigh_%d" % i, "brass", sphere(0.085, 12, 6), Matrix.Translation(h))
    # Turret: iron drum with brass bands, onion dome and a gilt spike.
    b.add("turret", "gilt", lathe([(1.885, 0.215), (1.9, 0.245), (1.925, 0.235), (1.935, 0.205)], 16))
    b.add("turret", "iron", lathe([(1.925, 0.205), (2.1, 0.2), (2.13, 0.175)], 16))
    for z in (1.97, 2.07):
        b.add("turret", "brass", lathe([(z - 0.012, 0.2), (z - 0.008, 0.212), (z + 0.008, 0.212), (z + 0.012, 0.2)], 16))
    b.add("turret", "brass", lathe([(2.12, 0.185), (2.17, 0.18), (2.23, 0.15), (2.28, 0.1), (2.31, 0.05), (2.325, 0.0)], 16))
    b.add("turret", "gilt", lathe([(2.3, 0.04), (2.33, 0.03), (2.35, 0.042), (2.37, 0.025), (2.52, 0.0)], 10))
    ring_of(b, "turret", "darksteel", 16, 2.02, 0.204, 0.01)
    # Trunnion cheeks either side of the cannon.
    cheek = [(0.02, 1.93), (-0.13, 1.93), (-0.25, 1.98), (-0.28, 2.05), (-0.23, 2.12), (-0.1, 2.14), (0.02, 2.12)]
    for s in (-1, 1):
        b.add("turret", "darksteel", prism(cheek, 0.03), at(x=s * 0.105, rz=90))
        b.add("turret", "gilt", cyl(0.032, 0.032, 0.035, 10), Matrix.Translation(PIVOT + Vector((s * 0.125, 0, 0))) @ toward((1, 0, 0)))
    # Spyglass sight on the left of the drum, lens glowing amber.
    sp0, sp1 = Vector((0.19, 0.08, 2.13)), Vector((0.19, -0.3, 2.13))
    g, m = along(sp0, sp1, [(0.0, 0.0), (0.0, 0.026), (0.14, 0.026), (0.15, 0.032), (0.26, 0.032), (0.27, 0.038), (0.38, 0.038), (0.38, 0.0)], 10)
    b.add("turret", "brass", g, m)
    b.add("turret", "glow_amber", cyl(0.03, 0.03, 0.01, 10), Matrix.Translation(sp1 + Vector((0, -0.002, 0))) @ toward((0, -1, 0)))
    b.add("turret", "darksteel", box((0.06, 0.05, 0.04), (0.165, -0.05, 2.1)))
    # Cannon: gunmetal tube with brass reinforce rings and a flared muzzle.
    cm = Matrix.Translation(PIVOT + Vector((0, 0.08, 0))) @ toward((0, -1, 0))
    b.add("barrel", "gunmetal", lathe([(-0.06, 0.0), (-0.055, 0.035), (-0.035, 0.05), (-0.02, 0.03), (0.0, 0.078), (0.16, 0.074),
                                        (0.18, 0.06), (0.78, 0.045), (0.86, 0.05), (0.9, 0.066), (0.93, 0.072), (0.93, 0.034), (0.88, 0.032)], 12), cm)
    for z, r in ((0.17, 0.068), (0.45, 0.06), (0.74, 0.053)):
        b.add("barrel", "brass", lathe([(z - 0.02, r - 0.01), (z - 0.015, r), (z + 0.015, r), (z + 0.02, r - 0.01)], 12), cm)
    b.add("barrel", "brass", cyl(0.03, 0.03, 0.2, 10), Matrix.Translation(PIVOT) @ toward((1, 0, 0)))
    # Legs.
    for i in LEG_ANGLES:
        d, t = radial(LEG_ANGLES[i])
        h, k, f = hip(i), knee(i), foot(i)
        th = "thigh_%d" % i
        sh = "shin_%d" % i
        lattice(b, th, "iron", h, k, t, 0.13, 0.11, 0.022, 5)
        g, m = along(h, k, [(0.06, 0.0), (0.06, 0.045), (0.2, 0.04), (0.2, 0.0)], 10)
        b.add(th, "brass", g, m)
        # Knee: a gear disc in the leg plane with a capped axle.
        full_gear(b, th, "brass", k, t, 0.1, 12, 0.03, 4)
        b.add(th, "darksteel", cyl(0.035, 0.035, 0.16, 10), place(k, t))
        b.add(th, "gilt", sphere(0.04, 8, 4), Matrix.Translation(k + t * 0.085))
        b.add(th, "gilt", sphere(0.04, 8, 4), Matrix.Translation(k - t * 0.085))
        # Shin: a tapering three-rail truss, a brass collar, then a darksteel spike and claw foot.
        p = k.lerp(f, 0.72)
        truss3(b, sh, "iron", k + (f - k).normalized() * 0.07, p, 0.08, 0.04, 0.016, 8, spin=math.radians(LEG_ANGLES[i]))
        g, m = along(k, f, [(0.04, 0.0), (0.04, 0.06), (0.09, 0.055), (0.09, 0.0)], 10)
        b.add(sh, "darksteel", g, m)
        L = (f - k).length
        g, m = along(k, f, [(L * 0.7, 0.0), (L * 0.7, 0.052), (L * 0.74, 0.052), (L * 0.76, 0.042), (L * 0.97, 0.028), (L, 0.0)], 10)
        b.add(sh, "darksteel", g, m)
        g, m = along(k, f, [(L * 0.69, 0.0), (L * 0.69, 0.058), (L * 0.715, 0.058), (L * 0.715, 0.0)], 10)
        b.add(sh, "brass", g, m)
        # Foot pad on the ground and three claws.
        b.add(sh, "darksteel", lathe([(-0.06, 0.0), (-0.06, 0.07), (-0.035, 0.085), (0.0, 0.05), (0.05, 0.03)], 10), Matrix.Translation(f))
        for c in range(3):
            a = math.radians(LEG_ANGLES[i]) + math.radians(-50 + 50 * c)
            dd = Vector((math.cos(a), math.sin(a), 0))
            pts = [f + dd * 0.04 + Vector((0, 0, -0.02)), f + dd * 0.12 + Vector((0, 0, -0.03)), f + dd * 0.19 + Vector((0, 0, -0.055))]
            b.add(sh, "blackened", tube(pts, [0.022, 0.016, 0.004], 5, smooth=False), bevel=0.0)
    return b


def make_rig(col):
    arm = bpy.data.armatures.new(NAME + "_Armature")
    rig = bpy.data.objects.new(NAME + "_Rig", arm)
    col.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    ebs = {}
    for name, h, t, parent in bone_list():
        eb = arm.edit_bones.new(name)
        eb.head, eb.tail = h, t
        dv = (t - h).normalized()
        eb.align_roll(Vector((0, -1, 0)) if abs(dv.z) > 0.7 else Vector((0, 0, 1)))
        if parent:
            eb.parent = ebs[parent]
        ebs[name] = eb
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def build_mesh(col, rig, b):
    objs = []
    for (bone, mat, bevel), g in b.buckets.items():
        o = mesh_object("%s_%s_%s" % (NAME, bone, mat), g.out(), mat, col)
        finish(o, bevel=bevel)
        vg = o.vertex_groups.new(name=bone)
        vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
        objs.append(o)
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    body = objs[0]
    body.name = body.data.name = NAME + "_Body"
    body.parent = rig
    mod = body.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    return body


# --- animation ----------------------------------------------------------------------------
class Animator:
    def __init__(self, rig):
        self.rig = rig
        self.rest = {b.name: b.matrix_local.copy() for b in rig.data.bones}
        self.parent = {b.name: (b.parent.name if b.parent else None) for b in rig.data.bones}
        self.order = []
        todo = [b for b in rig.data.bones if b.parent is None]
        while todo:
            bn = todo.pop(0)
            self.order.append(bn.name)
            todo += list(bn.children)
        self.L1 = {i: (knee(i) - hip(i)).length for i in LEG_ANGLES}
        self.L2 = {i: (foot(i) - knee(i)).length for i in LEG_ANGLES}

    def fk(self, P, name, rot=None, loc=None):
        """Pose `name` from its parent's pose plus a local rotation/translation (bone space)."""
        par = self.parent[name]
        base = (P[par] @ self.rest[par].inverted() @ self.rest[name]) if par else self.rest[name].copy()
        delta = Matrix.Identity(4)
        if loc is not None:
            delta = Matrix.Translation(loc)
        if rot is not None:
            delta = delta @ rot.to_matrix().to_4x4()
        P[name] = base @ delta
        return P[name]

    def axis(self, name, world_axis):
        return (self.rest[name].to_3x3().inverted() @ Vector(world_axis)).normalized()

    def spin(self, name, angle):
        return Quaternion((0, 1, 0), angle)

    def leg_ik(self, P, i, target):
        """Two-bone IK: knee bends up and outward; writes thigh and shin poses."""
        th, sh = "thigh_%d" % i, "shin_%d" % i
        base_th = P["hull"] @ self.rest["hull"].inverted() @ self.rest[th]
        H = base_th.translation
        d, _t = radial(LEG_ANGLES[i])
        hull_rot = P["hull"].to_3x3() @ self.rest["hull"].to_3x3().inverted()
        pole = hull_rot @ (Vector((0, 0, 1)) + d * 0.5)
        L1, L2 = self.L1[i], self.L2[i]
        to = target - H
        D = min(to.length, L1 + L2 - 1e-4)
        u = to.normalized()
        a = (L1 * L1 + D * D - L2 * L2) / (2 * L1 * D)
        a = max(-1.0, min(1.0, a))
        pv = (pole - u * pole.dot(u)).normalized()
        K = H + u * (L1 * a) + pv * (L1 * math.sqrt(1 - a * a))
        rest_dir = base_th.to_3x3() @ Vector((0, 1, 0))
        q1 = rest_dir.rotation_difference(K - H)
        rot1 = q1.to_matrix() @ base_th.to_3x3()
        P[th] = Matrix.Translation(H) @ rot1.to_4x4()
        base_sh = P[th] @ self.rest[th].inverted() @ self.rest[sh]
        sdir = base_sh.to_3x3() @ Vector((0, 1, 0))
        q2 = sdir.rotation_difference(H + to.normalized() * D - K)
        P[sh] = Matrix.Translation(K) @ (q2.to_matrix() @ base_sh.to_3x3()).to_4x4()

    def key_pose(self, P, frame):
        for name in self.order:
            if name not in P:
                par = self.parent[name]
                P[name] = (P[par] @ self.rest[par].inverted() @ self.rest[name]) if par else self.rest[name].copy()
        for name in self.order:
            par = self.parent[name]
            if par:
                local = (self.rest[par].inverted() @ self.rest[name]).inverted() @ P[par].inverted() @ P[name]
            else:
                local = self.rest[name].inverted() @ P[name]
            pb = self.rig.pose.bones[name]
            pb.rotation_mode = "QUATERNION"
            loc, rot, _s = local.decompose()
            pb.location = loc
            pb.rotation_quaternion = rot
            pb.keyframe_insert("location", frame=frame)
            pb.keyframe_insert("rotation_quaternion", frame=frame)

    def action(self, name, frames, fn):
        rig = self.rig
        rig.animation_data_create()
        act = bpy.data.actions.get(NAME + "_" + name)
        if act:
            bpy.data.actions.remove(act)
        act = bpy.data.actions.new(NAME + "_" + name)
        rig.animation_data.action = act
        for fr in range(frames + 1):
            P = {}
            fn(fr / frames, P)
            self.key_pose(P, fr + 1)
        act.use_fake_user = True
        act.frame_range = (1, frames + 1)
        rig.animation_data.action = None
        return act

    # pose building blocks -----------------------------------------------------------
    def body(self, P, z=0.0, pitch=0.0, roll=0.0, turret_yaw=0.0, barrel_pitch=0.0, recoil=0.0, gears=0.0, key=0.0):
        self.fk(P, "root")
        q = Quaternion(self.axis("hull", (1, 0, 0)), pitch) @ Quaternion(self.axis("hull", (0, -1, 0)), roll)
        self.fk(P, "hull", rot=q, loc=self.axis("hull", (0, 0, 1)) * z * 1.0 if z else None)
        self.fk(P, "turret", rot=Quaternion((0, 1, 0), turret_yaw))
        self.fk(P, "barrel", rot=Quaternion(self.axis("barrel", (1, 0, 0)), barrel_pitch), loc=Vector((0, -recoil, 0)))
        for side in ("l", "r"):
            s = 1.0 if side == "l" else -1.0
            self.fk(P, "gear_" + side, rot=Quaternion((0, 1, 0), s * gears))
            self.fk(P, "pinion_" + side, rot=Quaternion((0, 1, 0), -s * gears * 2.0))
        self.fk(P, "key", rot=Quaternion((0, 1, 0), key))

    def feet(self, P, offsets=None):
        for i in LEG_ANGLES:
            tgt = foot(i) + (offsets[i] if offsets else Vector())
            self.leg_ik(P, i, tgt)


def make_clips(anim):
    tau = 2 * math.pi

    def gait(stride, lift, bob, sway):
        def fn(t, P):
            offs = {}
            low = []
            for i in LEG_ANGLES:
                p = (t + i / 3.0) % 1.0
                s = 2.0 / 3.0
                if p < s:
                    u = p / s
                    offs[i] = Vector((0, -stride * 0.5 + stride * u, 0))
                else:
                    u = (p - s) / (1 - s)
                    e = u * u * (3 - 2 * u)
                    offs[i] = Vector((0, stride * 0.5 - stride * e, lift * math.sin(math.pi * u)))
                    low.append((i, math.sin(math.pi * u)))
            pitch = roll = 0.0
            for i, k in low:
                d, _t = radial(LEG_ANGLES[i])
                pitch += -d.y * sway * k
                roll += d.x * sway * k
            anim.body(P, z=-bob * (0.5 + 0.5 * math.cos(3 * tau * t)), pitch=pitch, roll=roll,
                      gears=tau * t, key=tau * t)
            anim.feet(P, offs)
        return fn

    def idle(t, P):
        anim.body(P, z=0.012 * math.sin(tau * t), turret_yaw=0.16 * math.sin(tau * t), barrel_pitch=0.04 * math.sin(2 * tau * t),
                  gears=tau * t, key=tau * t)
        anim.feet(P)

    def shoot(t, P):
        fire = 0.4
        if t < fire:
            k = t / fire
            settle, kick = k * k * (3 - 2 * k), 0.0
        else:
            k = (t - fire) / (1 - fire)
            settle = 1.0 - k
            kick = math.exp(-6.0 * k) * (1 - math.exp(-60.0 * k)) if k > 0 else 0.0
        anim.body(P, z=-0.05 * settle, pitch=0.05 * settle - 0.12 * kick, barrel_pitch=0.06 * settle + 0.22 * kick,
                  recoil=0.16 * kick, gears=tau * t, key=tau * t)
        anim.feet(P)

    def hit(t, P):
        k = math.sin(math.pi * t) * math.exp(-1.5 * t)
        anim.body(P, z=-0.04 * k, pitch=-0.12 * k, roll=0.08 * k, turret_yaw=0.2 * k, barrel_pitch=0.15 * k)
        anim.feet(P)

    def death(t, P):
        k = min(1.0, t / 0.75)
        k = k * k * (3 - 2 * k)
        offs = {}
        for i in LEG_ANGLES:
            d, _t = radial(LEG_ANGLES[i])
            out = 0.75 if i == 1 else 0.45
            offs[i] = d * out * k
        anim.body(P, z=-1.05 * k, pitch=0.18 * k, roll=0.3 * k, turret_yaw=0.5 * k, barrel_pitch=-0.4 * k)
        anim.feet(P, offs)

    return {
        "Idle_Loop": anim.action("Idle_Loop", 60, idle),
        "Walk_Loop": anim.action("Walk_Loop", 27, gait(1.0, 0.22, 0.03, 0.04)),
        "Run_Loop": anim.action("Run_Loop", 18, gait(1.3, 0.3, 0.05, 0.06)),
        "Shoot": anim.action("Shoot", 21, shoot),
        "Hit": anim.action("Hit", 12, hit),
        "Death01": anim.action("Death01", 36, death),
    }


def pose(rig, act, t):
    rig.animation_data_create()
    rig.animation_data.action = act
    f0, f1 = act.frame_range
    bpy.context.scene.frame_set(int(round(f0 + (f1 - f0) * t)))


def export(rig, body, actions, path):
    ad = rig.animation_data or rig.animation_data_create()
    for t in list(ad.nla_tracks):
        ad.nla_tracks.remove(t)
    for name, act in actions.items():
        tr = ad.nla_tracks.new()
        tr.name = name
        st = tr.strips.new(name, int(act.frame_range[0]), act)
        st.name = name
    ad.action = None
    for ob in bpy.context.view_layer.objects:
        ob.select_set(False)
    for ob in (rig, body):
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


def main():
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    col = fresh_collection("CHR_" + NAME)
    rig = make_rig(col)
    body = build_mesh(col, rig, build_geometry())
    anim = Animator(rig)
    actions = make_clips(anim)
    tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
    print("tris", tris, "materials", [m.name for m in body.data.materials])
    result = {"rig": rig, "body": body, "actions": actions, "tris": tris}
    if EXPORT:
        print("exported", export(rig, body, actions, OUT))
    return result


TRIPOD = main()
