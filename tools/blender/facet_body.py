"""Reference body for facet_kit figures: Blender Studio's CC0 realistic male and female bodies
(data/bodies.npz, written by extract_base_heads.py with BODIES=True), blended and aligned to the UAL rig.

Figure(..., body=t) casts its torso and leg rings onto this instead of the UAL mannequin:
t = 0 the male body, 1 the female body, anything between a blend (the two share topology).
- Arms, hands and the feet are dropped (sculpt face sets label them; shoulder caps and the head stay); the UAL mannequin's
  own arms and feet are kept, so arm rings and boots still fit the T-pose rig.
- Heights are remapped piecewise onto the rig's landmarks (ankle, knee, crotch, shoulder top, chin),
  widths scale with the overall height ratio so a female body stays narrower.
- The legs stand in an A-stance; every height band of each leg is shifted onto the mannequin's own
  leg centre at that height, fading out over the hips.
Loaded by facet_kit.py (reference_bvh).
"""
import os
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

BODY_NPZ = os.path.join(r"S:\projects\Project Aether", "tools", "blender", "data", "bodies.npz")
ARM_SETS = {9, 10, 11, 12, 20, 21} | set(range(64, 104))
FOOT_SETS = {13, 14} | set(range(25, 64))
HEAD_SETS = {2, 3, 4, 5, 7, 8, 17, 22}
CALF_SETS, THIGH_SETS = {15, 16}, {23, 24}
ARM_BONES = ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")


def _faces(d):
    lt = d["lt"].astype(np.int64)
    return np.split(d["vi"].astype(np.int64), np.cumsum(lt)[:-1])


def _tris(faces):
    out = []
    for f in faces:
        for k in range(1, len(f) - 1):
            out.append((int(f[0]), int(f[k]), int(f[k + 1])))
    return out


def _bvh_ray_z(bvh, x, y, up=True, z0=0.0):
    hit = bvh.ray_cast(Vector((x, y, z0)), Vector((0, 0, 1 if up else -1)), 3.0)
    return hit[0].z if hit[0] else None


def _ual_parts(body):
    import bpy
    arm, ob = body.arm, None
    for c in arm.children:
        if c.type == "MESH":
            ob = c
            break
    me = ob.data
    co = np.array([v.co[:] for v in me.vertices])
    names = [g.name for g in ob.vertex_groups]
    dom = []
    for v in me.vertices:
        best, w = None, 0.0
        for g in v.groups:
            if g.weight > w:
                best, w = names[g.group], g.weight
        dom.append(best or "")
    me.calc_loop_triangles()
    tris = [tuple(t.vertices) for t in me.loop_triangles]
    return co, tris, dom


def _leg_centres(co, side, zs, band=0.02, xmin=0.02, mask=None):
    """Per height: centroid (x, y) of the points on one side (x * side > xmin) within band."""
    out = []
    for z in zs:
        m = (np.abs(co[:, 2] - z) < band) & (co[:, 0] * side > xmin)
        if mask is not None:
            m &= mask
        out.append(co[m, :2].mean(0) if m.sum() >= 3 else np.array([np.nan, np.nan]))
    return np.array(out)


def _cap_holes(co, tris):
    """Fan-fill every open boundary loop (arm and ankle holes) around its centroid, so rays from
    inside the torso hit a cap instead of escaping through the hole."""
    from collections import defaultdict
    count = defaultdict(int)
    for a, b, c in tris:
        for e in ((a, b), (b, c), (c, a)):
            count[e] += 1
    # a boundary edge has no twin; keep its winding so the cap faces outward
    nxt = {a: b for (a, b) in count if (b, a) not in count}
    co = list(map(tuple, co))
    tris = list(tris)
    seen = set()
    for start in list(nxt):
        if start in seen:
            continue
        loop, v = [], start
        while v not in seen and v in nxt:
            seen.add(v)
            loop.append(v)
            v = nxt[v]
        if len(loop) < 3 or v != start:
            continue
        c = np.mean([co[i] for i in loop], 0)
        ci = len(co)
        co.append(tuple(c))
        for a, b in zip(loop, loop[1:] + loop[:1]):
            tris.append((b, a, ci))
    return np.array(co), tris


def reference_bvh(body, t=1.0):
    """BVH of the blended CC0 body (arms/head/feet removed) aligned to the rig, plus the mannequin's
    arms and feet."""
    d = np.load(BODY_NPZ)
    co = d["male_co"].astype(np.float64) * (1 - t) + d["female_co"].astype(np.float64) * t
    faces = _faces(d)
    fs = d["face_set"].astype(int)
    tri_all = _tris(faces)
    bvh_src = BVHTree.FromPolygons([tuple(p) for p in co], tri_all)

    def set_verts(sets):
        return np.unique(np.concatenate([faces[i] for i in np.where(np.isin(fs, list(sets)))[0]]))

    # source landmarks
    foot_top = co[set_verts({13, 14}), 2].max()
    calf_top = co[set_verts(CALF_SETS), 2].max()
    thigh_bot = co[set_verts(THIGH_SETS), 2].min()
    torso = set_verts({1, 18, 19})
    crotch = _bvh_ray_z(bvh_src, 0.0, float(co[torso, 1].mean()))
    shoulder_x = 0.75 * co[set_verts({1}), 0].max()
    shoulder = _bvh_ray_z(bvh_src, shoulder_x, float(co[torso, 1].mean()), up=False, z0=2.5)
    neck = co[set_verts({1}), 2].max()
    head_sets = set_verts({17})
    chin = co[head_sets, 2].min() + 0.06  # the head face set reaches down the nape; the jaw sits higher
    src = [0.0, foot_top - 0.01, 0.5 * (calf_top + thigh_bot), crotch, shoulder, chin]
    # rig landmarks (UAL mannequin)
    mco, mtris, dom = _ual_parts(body)
    bvh_m = body.bvh
    ycen = body.bone("spine_02").y
    dst = [0.0, body.bone("foot_l").z, body.bone("calf_l").z,
           _bvh_ray_z(bvh_m, 0.0, body.bone("pelvis").y) or 0.84,
           _bvh_ray_z(bvh_m, 0.75 * 0.2, ycen, up=False, z0=2.5) or 1.5,
           body.bone("Head").z - 0.005]
    z = co[:, 2]
    slope = (dst[-1] - dst[-2]) / (src[-1] - src[-2])
    zn = np.where(z <= src[-1], np.interp(z, src, dst), dst[-1] + (z - src[-1]) * slope)
    s = dst[-1] / src[-1]
    out = co.copy()
    out[:, 0] *= s
    out[:, 1] *= s
    out[:, 2] = zn
    # centre the torso on the mannequin's torso, front to back
    band = (out[:, 2] > dst[3] + 0.1) & (out[:, 2] < dst[4] - 0.1) & (np.abs(out[:, 0]) < 0.12)
    mband = (mco[:, 2] > dst[3] + 0.1) & (mco[:, 2] < dst[4] - 0.1) & (np.abs(mco[:, 0]) < 0.12)
    out[:, 1] += mco[mband, 1].mean() - out[band, 1].mean()
    # legs onto the mannequin's leg centres
    # (hands hang beside the thighs in the A-pose: centroids from body vertices only)
    arm_src = np.zeros(len(out), bool)
    arm_src[set_verts(ARM_SETS)] = True
    body_v = ~arm_src
    zs = np.arange(dst[1], dst[3] + 0.12, 0.02)
    for side in (1, -1):
        # target: the leg bone line (the mannequin's sparse leg rows give noisy band centroids)
        sfx = "_l" if side > 0 else "_r"
        joints = [body.bone("foot" + sfx), body.bone("calf" + sfx), body.bone("thigh" + sfx)]
        jz = [j.z for j in joints]
        tgt = np.stack([np.interp(zs, jz, [j.x for j in joints]),
                        np.interp(zs, jz, [j.y for j in joints])], 1)
        cur = _leg_centres(out, side, zs, mask=body_v)
        ok0 = ~np.isnan(cur).any(1)
        for k in (0, 1):
            cur[ok0, k] = np.convolve(np.pad(cur[ok0, k], 3, mode="edge"), np.ones(7) / 7, mode="valid")
        off = tgt - cur
        ok = ~np.isnan(off).any(1)
        if ok.sum() < 2:
            continue
        sel = out[:, 0] * side > 0
        fade = np.clip((dst[3] + 0.12 - out[:, 2]) / 0.12, 0, 1)
        for k in (0, 1):
            o = np.interp(out[sel, 2], zs[ok], off[ok, k])
            out[sel, k] += o * fade[sel]
    # assemble: body faces minus arms and feet, plus the mannequin's arms and feet. The head and neck
    # stay so collar rings have something to hit; the shoulder caps inside the joint stay too.
    drop = np.isin(fs, list(ARM_SETS | FOOT_SETS))
    shx = abs(body.bone("upperarm_l").x)
    cap_v = (np.abs(out[:, 0]) < shx) & (out[:, 2] > body.bone("upperarm_l").z - 0.03)
    for i in np.where(drop & np.isin(fs, list(ARM_SETS)))[0]:
        if cap_v[faces[i]].all():
            drop[i] = False
    tris = _tris([f for f, dr in zip(faces, drop) if not dr])
    tris = [t_ for t_ in tris if min(out[i, 2] for i in t_) > dst[1] - 0.01]
    out, tris = _cap_holes(out, tris)
    n0 = len(out)
    arm_v = np.array([any(b in n for b in ARM_BONES) for n in dom])
    foot_v = mco[:, 2] < dst[1] + 0.005
    mt = [t_ for t_ in mtris if all(arm_v[i] for i in t_) or all(foot_v[i] for i in t_)]
    verts = [tuple(p) for p in out] + [tuple(p) for p in mco]
    tris = tris + [tuple(i + n0 for i in t_) for t_ in mt]
    return BVHTree.FromPolygons(verts, tris), (verts, tris)
