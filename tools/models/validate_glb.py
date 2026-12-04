"""Checks exported .glb models against the Project Aether model spec.

Usage (stdlib only, run isolated):
    py -I tools/models/validate_glb.py <file-or-dir> [...] [--category NAME] [--json]

Category comes from --category, else from tools/models/budgets.json "paths"
(first prefix match on the path relative to the project root). Exit code 1
when any model fails a hard check.
"""
import json
import math
import os
import struct
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUDGETS = json.load(open(os.path.join(os.path.dirname(__file__), "budgets.json"), encoding="utf-8"))


def read_glb(path):
    data = open(path, "rb").read()
    magic, version, _ = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2:
        raise ValueError("not a glTF 2 binary")
    off, gltf, binary = 12, None, b""
    while off < len(data):
        length, kind = struct.unpack_from("<I4s", data, off)
        chunk = data[off + 8: off + 8 + length]
        if kind == b"JSON":
            gltf = json.loads(chunk)
        elif kind == b"BIN\x00":
            binary = chunk
        off += 8 + length
    return gltf, binary, len(data)


def mat_mul(a, b):
    return [sum(a[r + 4 * k] * b[k + 4 * c] for k in range(4)) for c in range(4) for r in range(4)]


def node_matrix(n):
    if "matrix" in n:
        return n["matrix"]
    tx, ty, tz = n.get("translation", (0, 0, 0))
    x, y, z, w = n.get("rotation", (0, 0, 0, 1))
    sx, sy, sz = n.get("scale", (1, 1, 1))
    r = [1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 0,
         2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 0,
         2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y), 0,
         0, 0, 0, 1]
    for i in range(3):
        r[i] *= sx
        r[4 + i] *= sy
        r[8 + i] *= sz
    r[12], r[13], r[14] = tx, ty, tz
    return r


def apply(m, p):
    return [m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12],
            m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13],
            m[2] * p[0] + m[6] * p[1] + m[10] * p[2] + m[14]]


def image_size(gltf, binary, img):
    """Width/height of an embedded PNG or JPEG image, or None."""
    if "bufferView" not in img:
        return None
    bv = gltf["bufferViews"][img["bufferView"]]
    raw = binary[bv.get("byteOffset", 0): bv.get("byteOffset", 0) + bv["byteLength"]]
    if raw[:8] == b"\x89PNG\r\n\x1a\n":
        return struct.unpack(">II", raw[16:24])
    if raw[:2] == b"\xff\xd8":
        i = 2
        while i < len(raw) - 9:
            if raw[i] != 0xFF:
                i += 1
                continue
            marker = raw[i + 1]
            if marker in (0xC0, 0xC1, 0xC2):
                h, w = struct.unpack(">HH", raw[i + 5: i + 9])
                return w, h
            i += 2 + struct.unpack(">H", raw[i + 2: i + 4])[0]
    return None


def analyse(path):
    gltf, binary, size = read_glb(path)
    nodes = gltf.get("nodes", [])
    meshes = gltf.get("meshes", [])
    acc = gltf.get("accessors", [])
    children = {c for n in nodes for c in n.get("children", [])}
    scene = gltf.get("scenes", [{}])[gltf.get("scene", 0)]
    roots = scene.get("nodes", [i for i in range(len(nodes)) if i not in children])
    joints = {j for s in gltf.get("skins", []) for j in s.get("joints", [])}

    tris, lo, hi, names, mesh_nodes = 0, [math.inf] * 3, [-math.inf] * 3, {}, 0
    stack = [(r, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]) for r in roots]
    while stack:
        i, parent = stack.pop()
        n = nodes[i]
        world = mat_mul(parent, node_matrix(n))
        name = n.get("name", "node%d" % i)
        if "." in name and name.rsplit(".", 1)[1].isdigit():
            name = name.rsplit(".", 1)[0]  # Blender duplicate suffix
        names[name] = [round(v, 4) for v in world[12:15]]
        if "mesh" in n:
            mesh_nodes += 1
            # Skinned meshes are posed by joints; bind pose is the node's own space.
            m = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1] if "skin" in n else world
            for prim in meshes[n["mesh"]]["primitives"]:
                pos = acc[prim["attributes"]["POSITION"]]
                count = acc[prim["indices"]]["count"] if "indices" in prim else pos["count"]
                if prim.get("mode", 4) == 4:
                    tris += count // 3
                mn, mx = pos.get("min"), pos.get("max")
                if mn and mx:
                    for corner in range(8):
                        p = apply(m, [(mx if corner >> k & 1 else mn)[k] for k in range(3)])
                        lo = [min(a, b) for a, b in zip(lo, p)]
                        hi = [max(a, b) for a, b in zip(hi, p)]
        for c in n.get("children", []):
            stack.append((c, world))

    images = [image_size(gltf, binary, img) for img in gltf.get("images", [])]
    return {
        "file": os.path.relpath(path, ROOT).replace("\\", "/"),
        "bytes": size,
        "triangles": tris,
        "mesh_nodes": mesh_nodes,
        "materials": len(gltf.get("materials", [])),
        "material_names": sorted(m.get("name", "") for m in gltf.get("materials", [])),
        "images": [list(s) if s else None for s in images],
        "bounds_min": [round(v, 4) for v in lo] if tris else None,
        "bounds_max": [round(v, 4) for v in hi] if tris else None,
        "size": [round(b - a, 4) for a, b in zip(lo, hi)] if tris else None,
        "skins": len(gltf.get("skins", [])),
        "joint_names": sorted(nodes[j].get("name", "") for j in joints),
        "animations": sorted(a.get("name", "") for a in gltf.get("animations", [])),
        "node_names": names,
    }


def category_for(rel):
    if rel in BUDGETS.get("files", {}):
        return BUDGETS["files"][rel]
    for prefix, cat in BUDGETS["paths"].items():
        if rel.startswith(prefix):
            return cat
    return None


def check(info, cat_name):
    """Returns (errors, warnings) for one analysed model."""
    errors, warnings = [], []
    cat = BUDGETS["categories"].get(cat_name)
    if cat is None:
        return errors, None
    t = info["triangles"]
    if t == 0:
        errors.append("no triangles")
    if t > cat["max_tris"]:
        errors.append("%d tris > budget %d" % (t, cat["max_tris"]))
    elif t > cat["max_tris"] * 0.85:
        warnings.append("%d tris is within 15%% of budget %d" % (t, cat["max_tris"]))
    if info["materials"] > cat.get("max_materials", 99):
        errors.append("%d materials > %d" % (info["materials"], cat["max_materials"]))
    for s in info["images"]:
        if s and max(s) > cat.get("max_texture", 1024):
            errors.append("texture %dx%d > %d" % (s[0], s[1], cat.get("max_texture", 1024)))
    size = info["size"]
    if size:
        lo_s, hi_s = cat.get("size_min", [0, 0, 0]), cat.get("size_max", [99, 99, 99])
        for axis, v, a, b in zip("xyz", size, lo_s, hi_s):
            if v < a or v > b:
                errors.append("size %s=%.3f outside [%.3f, %.3f] (wrong scale?)" % (axis, v, a, b))
        if "origin_within" in cat:
            # Origin must sit inside (or near) the model: catches the pack-model grip offset bug.
            pad = cat["origin_within"]
            if any(mn - pad > 0 or mx + pad < 0 for mn, mx in zip(info["bounds_min"], info["bounds_max"])):
                errors.append("origin is outside the model bounds (+%.2f m)" % pad)
        if cat.get("feet_at_origin"):
            if abs(info["bounds_min"][1]) > 0.06:
                errors.append("feet at y=%.3f, expected ~0" % info["bounds_min"][1])
    for name in cat.get("required_nodes", []):
        if name not in info["node_names"]:
            errors.append("missing node '%s'" % name)
    if cat.get("skeleton"):
        want = set(BUDGETS["skeletons"][cat["skeleton"]])
        missing = want - set(info["joint_names"])
        if missing:
            errors.append("skeleton '%s' missing %d bones, e.g. %s" % (cat["skeleton"], len(missing), sorted(missing)[:4]))
    for clip in cat.get("required_animations", []):
        if clip not in info["animations"]:
            errors.append("missing animation '%s'" % clip)
    if cat.get("no_animations") and info["animations"]:
        warnings.append("has %d animations (expected none)" % len(info["animations"]))
    for m in info["material_names"]:
        m = m[:-2] if m.endswith("_w") else m  # aether_kit worn variant
        if m not in BUDGETS["palette"] and not m.endswith("_atlas") and not m.startswith(tuple(BUDGETS.get("palette_prefixes", []))):
            warnings.append("material '%s' is not in the shared palette" % m)
    return errors, warnings


def main(argv):
    args, cat_override, as_json = [], None, False
    it = iter(argv)
    for a in it:
        if a == "--category":
            cat_override = next(it)
        elif a == "--json":
            as_json = True
        else:
            args.append(a)
    files = []
    for a in args or [os.path.join(ROOT, "assets", "models")]:
        if os.path.isdir(a):
            for d, _, fs in os.walk(a):
                files += [os.path.join(d, f) for f in fs if f.endswith(".glb")]
        else:
            files.append(a)
    failed, report = 0, []
    for f in sorted(files):
        info = analyse(os.path.abspath(f))
        cat = cat_override or category_for(info["file"])
        errors, warnings = check(info, cat)
        if warnings is None:  # no category: outside the spec (imported packs, map doodads)
            continue
        failed += bool(errors)
        report.append({"file": info["file"], "category": cat, "triangles": info["triangles"], "size": info["size"],
                       "materials": info["materials"], "kb": info["bytes"] // 1024, "animations": len(info["animations"]),
                       "errors": errors, "warnings": warnings})
    if as_json:
        print(json.dumps(report, indent=1))
    else:
        for r in report:
            status = "FAIL" if r["errors"] else ("warn" if r["warnings"] else "ok")
            print("%-4s %-55s %-12s %6d tris %5d KB size=%s" % (status, r["file"], r["category"], r["triangles"], r["kb"], r["size"]))
            for e in r["errors"]:
                print("       ERROR " + e)
            for w in r["warnings"]:
                print("       warn  " + w)
        print("%d checked, %d failed" % (len(report), failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
