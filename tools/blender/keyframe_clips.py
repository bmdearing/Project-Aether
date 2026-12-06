"""Pose-to-pose clip authoring for any rig (UAL humanoids, facet quadrupeds).

A clip is a short list of key poses with timing and easing, keyframed at those frames only and
interpolated by Blender's easing curves (exported with force sampling). Poses are deltas on top
of a base pose (a frame of an existing action, or the rest pose), written as world-axis Euler
angles in degrees, applied parent-first in true armature space: a delta on the upper arm swings
it about the world axis wherever the torso has turned it.

Axes for a character facing -Y (UAL heroes, facet quads), left side +X:
    x+  pitch forward (head/arm tip goes forward and down)    y+  lean/roll to her left
    z+  turn to her left (seen from above, counter-clockwise)
Location deltas are world metres ("loc"), used on root/pelvis.

Usage (exec this file into a namespace dict `kc`):
    kf = kc["Keyframer"](rig, base_action, base_frame)
    act = kf.clip("Ready_Idle_Loop", [
        (1,  POSE_A, "SINE", "EASE_IN_OUT"),   # segment from this key to the next uses SINE in/out
        (16, POSE_B, "BACK", "EASE_OUT"),      # overshoot into the next pose
        (30, POSE_A)], action_name="Ready_Idle_Loop_Armature")
A pose is {bone: (x, y, z)} or {bone: {"rot": (x, y, z), "loc": (x, y, z), "aim": (x, y, z)}}: "aim"
first turns the bone (shortest arc) to point along that world direction, then "rot" applies.
Aims blend through mix/scale by weight, so holds and eases between aimed poses stay smooth.

Planted feet: kf.plant([(upper, lower, end, use_tail), ...], ref_pose) pins each leg's contact
(the end bone's head, or its tail for a digitigrade foot) where ref_pose puts it, and a two-bone
IK bends upper/lower to reach it (bend plane and end-bone angle as authored). A pose may carry
"_free": True or [end bones] to lift legs off (hops, rears, deaths) and "_plant": {end: (x, y, z)}
to move a contact (a step forward).
"""
import math
import os

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector


# Key frames in clips are counted at this rate whatever the scene's fps (Blender scenes default to
# 24; the exporter turns frames into seconds at the scene rate).
FPS = 30


def rot(x=0.0, y=0.0, z=0.0):
    """World-axis delta, degrees, applied X then Y then Z."""
    return Euler((math.radians(x), math.radians(y), math.radians(z)), "XYZ").to_quaternion()


def _entry(v):
    if isinstance(v, dict):
        return tuple(v.get("rot", (0, 0, 0))), tuple(v.get("loc", (0, 0, 0)))
    return tuple(v), (0.0, 0.0, 0.0)


def _aim(v):
    """(weighted direction sum, weight) of an entry's aim, or None. A written {"aim": d} weighs 1."""
    if not isinstance(v, dict) or "aim" not in v:
        return None
    a = Vector(v["aim"])
    if "aw" not in v:
        return a.normalized(), 1.0
    return a, v["aw"]


def _put(out, b, r, l, aim):
    e = {"rot": r, "loc": l}
    if aim is not None:
        e["aim"], e["aw"] = tuple(aim[0]), aim[1]
    out[b] = e


def _meta(out, p):
    """Fold a pose's "_free"/"_plant" keys into out."""
    f = p.get("_free")
    if f is True or out.get("_free") is True:
        out["_free"] = True if (f is True or out.get("_free") is True) else out.get("_free")
    elif f:
        out["_free"] = sorted(set(out.get("_free", ())) | set(f))
    for b, v in p.get("_plant", {}).items():
        pl = out.setdefault("_plant", {})
        pl[b] = tuple(a + c for a, c in zip(pl.get(b, (0, 0, 0)), v))


def merge(*poses):
    """Sum poses bone by bone (rotation angles and locations add)."""
    out = {}
    for p in poses:
        _meta(out, p)
        for b, v in p.items():
            if b.startswith("_"):
                continue
            r, l = _entry(v)
            r0, l0 = _entry(out.get(b, (0, 0, 0)))
            if isinstance(v, dict) and "aim" in v and "aw" not in v:
                r0 = (0, 0, 0)  # a written aim replaces the bone's earlier rotation
            a0, a1 = _aim(out.get(b)), _aim(v)
            aim = a1 if a0 is None else a0 if a1 is None else (a0[0] + a1[0], a0[1] + a1[1])
            _put(out, b, tuple(a + c for a, c in zip(r0, r)), tuple(a + c for a, c in zip(l0, l)), aim)
    return out


def scale(pose, k):
    out = {}
    _meta(out, {"_free": pose.get("_free")} if pose.get("_free") else {})
    if pose.get("_plant"):
        out["_plant"] = {b: tuple(a * k for a in v) for b, v in pose["_plant"].items()}
    for b, v in pose.items():
        if b.startswith("_"):
            continue
        r, l = _entry(v)
        a = _aim(v)
        _put(out, b, tuple(x * k for x in r), tuple(x * k for x in l), None if a is None else (a[0] * k, a[1] * k))
    return out


def mix(a, b, t):
    return merge(scale(a, 1 - t), scale(b, t))


def _side(b):
    return b[:-2] + "_r" if b.endswith("_l") else b[:-2] + "_l" if b.endswith("_r") else b


def mirror(pose):
    """Left/right mirror across the YZ plane."""
    out = {}
    f = pose.get("_free")
    if f:
        out["_free"] = True if f is True else [_side(b) for b in f]
    if pose.get("_plant"):
        out["_plant"] = {_side(b): (-v[0], v[1], v[2]) for b, v in pose["_plant"].items()}
    for b, v in pose.items():
        if b.startswith("_"):
            continue
        r, l = _entry(v)
        nb = _side(b)
        a = _aim(v)
        _put(out, nb, (r[0], -r[1], -r[2]), (-l[0], l[1], l[2]),
             None if a is None else (Vector((-a[0].x, a[0].y, a[0].z)), a[1]))
    return out


def sym(pose):
    """Copy every _l entry to its _r twin, mirrored (and keep the rest)."""
    out = dict(pose)
    for b, v in mirror({b: v for b, v in pose.items() if b.endswith("_l")}).items():
        out[b] = v
    return out


class Keyframer:
    def __init__(self, rig, base_action=None, base_frame=1):
        self.rig = rig
        self.order = sorted(rig.data.bones, key=lambda b: len(b.parent_recursive))
        self.rest_rel = {}
        for b in self.order:
            self.rest_rel[b.name] = (b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local.copy()
        self.children = {b.name: [c.name for c in b.children] for b in self.order}
        self.base = self._sample(base_action, base_frame)
        self.chains, self.contact = [], {}

    def plant(self, chains, ref_pose=None):
        self.chains = []
        world = self._world(ref_pose or {})
        for up, lo, end, tail in chains:
            self.chains.append((up, lo, end, tail))
            self.contact[end] = self._tip(world, end, tail)

    def _tip(self, world, end, tail):
        w = world[end]
        return (w @ Vector((0, self.rig.data.bones[end].length, 0))) if tail else w.translation.copy()

    def _sample(self, action, frame):
        rig = self.rig
        ad = rig.animation_data or rig.animation_data_create()
        keep = ad.action
        ad.action = action
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            if action is None:
                pb.matrix_basis = Matrix.Identity(4)
        bpy.context.view_layer.update()
        if action is not None:
            bpy.context.scene.frame_set(int(frame))
        base = {pb.name: pb.matrix_basis.copy() for pb in rig.pose.bones}
        ad.action = keep
        return base

    def _world(self, pose):
        world = {}
        for b in self.order:
            n = b.name
            pw = world[b.parent.name] if b.parent else Matrix.Identity(4)
            w = pw @ self.rest_rel[n] @ self.base[n]
            if n in pose:
                r, l = _entry(pose[n])
                q = rot(*r)
                loc, wq, _s = w.decompose()
                a = _aim(pose[n])
                if a is not None and a[1] > 1e-6 and a[0].length > 1e-6:
                    cur = (wq @ Vector((0, 1, 0))).normalized()
                    q = q @ Quaternion().slerp(cur.rotation_difference(a[0].normalized()), min(1.0, a[1]))
                w = Matrix.LocRotScale(loc + Vector(l), (q @ wq).normalized(), None)
            world[n] = w
        return world

    def _move(self, world, bone, m):
        """Apply world transform m to bone and everything below it."""
        stack = [bone]
        while stack:
            n = stack.pop()
            world[n] = m @ world[n]
            stack.extend(self.children[n])

    def _ik(self, world, up, lo, end, tail, target):
        end_old = world[end].copy()
        below = {}
        stack = list(self.children[end])
        while stack:
            n = stack.pop()
            below[n] = world[n].copy()
            stack.extend(self.children[n])
        a, k0, e0 = world[up].translation.copy(), world[lo].translation.copy(), world[end].translation.copy()
        t = target - (self._tip(world, end, tail) - e0)
        l1, l2 = (k0 - a).length, (e0 - k0).length
        d = t - a
        dist = min(max(d.length, abs(l1 - l2) + 1e-4), l1 + l2 - 1e-4)
        n = (k0 - a).cross(e0 - a)
        if n.length < 1e-6:
            n = Vector((1, 0, 0))
        n.normalize()
        dirt = d.normalized()
        ang = math.acos(max(-1.0, min(1.0, (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist))))
        cands = [a + (Quaternion(n, s * ang) @ dirt) * l1 for s in (1, -1)]
        knee = min(cands, key=lambda c: (c - k0).length)
        r1 = (k0 - a).normalized().rotation_difference((knee - a).normalized()).to_matrix().to_4x4()
        self._move(world, up, Matrix.Translation(a) @ r1 @ Matrix.Translation(-a))
        e1 = world[end].translation
        goal = a + dirt * dist
        r2 = (e1 - knee).normalized().rotation_difference((goal - knee).normalized()).to_matrix().to_4x4()
        self._move(world, lo, Matrix.Translation(knee) @ r2 @ Matrix.Translation(-knee))
        # the end bone keeps its authored angle; whatever hangs off it follows
        loc = world[end].translation.copy()
        _l, q, _s = end_old.decompose()
        world[end] = Matrix.LocRotScale(loc, q, None)
        for c in [b.name for b in self.order if b.name in below]:
            p = self.rig.data.bones[c].parent.name
            old_p = end_old if p == end else below[p]
            world[c] = world[p] @ (old_p.inverted() @ below[c])
        return world

    def solve(self, pose):
        """Local matrix_basis per bone for a delta pose on top of the base."""
        world = self._world(pose)
        free = pose.get("_free", ())
        if free is not True:
            offs = pose.get("_plant", {})
            for up, lo, end, tail in self.chains:
                if end in free:
                    continue
                self._ik(world, up, lo, end, tail, self.contact[end] + Vector(offs.get(end, (0, 0, 0))))
        basis = {}
        for b in self.order:
            n = b.name
            pw = world[b.parent.name] if b.parent else Matrix.Identity(4)
            basis[n] = (pw @ self.rest_rel[n]).inverted() @ world[n]
        return basis

    def clip(self, name, keys, action_name=None, loc_bones=("root", "pelvis")):
        rig = self.rig
        ad = rig.animation_data or rig.animation_data_create()
        act_name = action_name or name
        old = bpy.data.actions.get(act_name)
        if old:
            bpy.data.actions.remove(old)
        act = bpy.data.actions.new(act_name)
        ad.action = act
        prev = {}
        modes = {}
        sr = bpy.context.scene.render
        fk = sr.fps / sr.fps_base / FPS  # key frames are written at FPS; the scene may run at another rate
        for k in keys:
            frame, pose = 1 + (k[0] - 1) * fk, k[1]
            modes[round(frame, 2)] = (k[2] if len(k) > 2 else "CUBIC", k[3] if len(k) > 3 else "EASE_IN_OUT")
            basis = self.solve(pose)
            for pb in rig.pose.bones:
                m = basis[pb.name]
                loc, q, _s = m.decompose()
                if pb.name in prev and prev[pb.name].dot(q) < 0:
                    q = -q
                prev[pb.name] = q
                pb.rotation_mode = "QUATERNION"
                pb.rotation_quaternion = q
                pb.keyframe_insert("rotation_quaternion", frame=frame, group=pb.name)
                if pb.name in loc_bones:
                    pb.location = loc
                    pb.keyframe_insert("location", frame=frame, group=pb.name)
        for fc in act.fcurves:
            for kp in fc.keyframe_points:
                ip, ease = modes.get(round(kp.co.x, 2), ("CUBIC", "EASE_IN_OUT"))
                kp.interpolation = ip
                if ip not in ("CONSTANT", "LINEAR", "BEZIER"):
                    kp.easing = ease
                if ip == "BACK":
                    kp.back = 1.4
        act.use_fake_user = True
        act.frame_range = (1 + (keys[0][0] - 1) * fk, 1 + (keys[-1][0] - 1) * fk)
        ad.action = None
        return act


def humanoid_clips(rig, family):
    """Author clips_humanoid.py's clips for one family onto rig (UAL bones); returns their clip
    names for the exporter's list. Run right before that rig's export: the actions are named
    like UAL clips, so the next rig's build overwrites them."""
    ns = {"KC": globals(), "RIG": rig, "FAMILY": family}
    here = os.path.join(globals().get("ROOT", r"S:\projects\Project Aether"), "tools", "blender")
    exec(open(os.path.join(here, "clips_humanoid.py"), encoding="utf-8").read(), ns)
    return list(ns["build_actions"]())
