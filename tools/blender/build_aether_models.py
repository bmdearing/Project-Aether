"""Project Aether models built with aether_kit (spec: .claude/skills/aether-models/SKILL.md).

Run in Blender (MCP or Scripting tab). BUILD picks targets; EXPORT writes .glb files
and manifests. Every export should be followed by tools/models/validate_glb.py.
"""
import bpy
import json
import math
import os
from mathutils import Matrix, Vector

PROJECT_ROOT = r"S:\projects\Project Aether"
BUILD = None  # None = every key in TARGETS, or a list of keys
EXPORT = True

kit = {}
exec(open(os.path.join(PROJECT_ROOT, "tools", "blender", "aether_kit.py"), encoding="utf-8").read(), kit)
lathe, loft, tube, box, prism, at, sphere, cyl = (kit[n] for n in ("lathe", "loft", "tube", "box", "prism", "at", "sphere", "cyl"))
Geo, mesh_object, finish, bake_wear, solid = (kit[n] for n in ("Geo", "mesh_object", "finish", "bake_wear", "solid"))
open_loft, Body, Character, fresh_collection, export_static = (kit[n] for n in ("open_loft", "Body", "Character", "fresh_collection", "export_static"))
wrap_profile, rect_sweep, ellipse = kit["wrap_profile"], kit["rect_sweep"], kit["ellipse"]

WEAPONS = os.path.join(PROJECT_ROOT, "assets", "models", "weapons")
EQUIPMENT = os.path.join(PROJECT_ROOT, "assets", "models", "equipment")
ENEMIES = os.path.join(PROJECT_ROOT, "assets", "models", "enemies", "aether")


def write_manifest(path, entries):
    manifest = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
    manifest.update(entries)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(manifest.items())), f, indent=2)


def godot(v):
    return [round(v[0], 4) + 0.0, round(v[2], 4) + 0.0, round(-v[1], 4) + 0.0]


def static_root(name, col, location=(0, 0, 0)):
    root = bpy.data.objects.new(name, None)
    root.empty_display_type, root.empty_display_size = "ARROWS", 0.05
    col.objects.link(root)
    root.location = location
    return root


def piece(root, name, mat, geo, bevel=0.0, solidify=0.0, smooth_open=False):
    """One mesh child of a static root: optional shell thickness, bevel, then wear."""
    obj = mesh_object(name, geo, mat, root.users_collection[0], root)
    if smooth_open:
        outward(obj)
    if solidify:
        solid(obj, solidify)
    finish(obj, bevel=bevel)
    return obj


def outward(obj):
    """Flip an open shell's faces so normals point away from its vertical axis."""
    me = obj.data
    c = sum((v.co for v in me.vertices), Vector()) / len(me.vertices)
    score = sum(p.normal.dot((p.center - Vector((c.x, c.y, p.center.z))).normalized()) for p in me.polygons)
    if score < 0:
        for p in me.polygons:
            p.flip()
    me.update()


def mark(root, name, pos):
    e = bpy.data.objects.new(name, None)
    e.empty_display_type, e.empty_display_size = "SPHERE", 0.015
    e.location = pos
    root.users_collection[0].objects.link(e)
    e.parent = root
    return e


# --- Maul (two-handed mace) ---------------------------------------------------
# Grip space: +Z tip, origin = centre of the upper (main) hand, -Y = face.

def build_maul(root):
    haft = Geo().add(lathe([(-0.4, 0.0185), (-0.1, 0.0195), (0.35, 0.0185), (0.63, 0.017)], 8, False))
    piece(root, "Maul_Haft", "wood", haft.out(), bevel=0.0015)
    for name, z0, z1 in (("Maul_Grip", -0.075, 0.075), ("Maul_OffGrip", -0.33, -0.17)):
        piece(root, name, "leather", Geo().add(lathe(wrap_profile(z0, z1, 0.0215, 0.0016, int((z1 - z0) / 0.015)), 10)).out())
    butt = Geo().add(lathe([(-0.47, 0.0), (-0.465, 0.012), (-0.45, 0.026), (-0.43, 0.027), (-0.41, 0.021), (-0.395, 0.021)], 8, False))
    piece(root, "Maul_Butt", "darksteel", butt.out(), bevel=0.0015)

    fittings = Geo()
    for z in (0.09, 0.105, -0.155, -0.345):
        fittings.add(lathe([(z, 0.0225), (z + 0.01, 0.0225)], 10, False))
    fittings.add(lathe([(0.56, 0.021), (0.575, 0.03), (0.6, 0.03), (0.615, 0.026)], 10, False))
    piece(root, "Maul_Fittings", "brass", fittings.out(), bevel=0.001)

    langets = Geo()
    rivets = Geo()
    for k in range(4):
        rot = Matrix.Rotation(math.radians(45 + k * 90), 4, "Z")
        langets.add(box((0.011, 0.005, 0.36), (0.0, 0.0, 0.0)), rot @ Matrix.Translation((0.0, -0.0185, 0.43)))
        for z in (0.29, 0.4, 0.51):
            rivets.add(sphere(0.0035, 6, 3), rot @ Matrix.Translation((0.0, -0.022, z)))
    piece(root, "Maul_Langets", "darksteel", langets.out(), bevel=0.001)
    piece(root, "Maul_Rivets", "brass", rivets.out())

    core = Geo().add(lathe([(0.6, 0.032), (0.63, 0.046), (0.7, 0.052), (0.78, 0.052), (0.84, 0.044), (0.87, 0.03)], 16))
    piece(root, "Maul_Core", "darksteel", core.out(), bevel=0.0)

    flanges = Geo()
    # Gothic flange: a hooked lower wing, a notch, and a tapering upper blade.
    outline = [(0.03, 0.6), (0.05, 0.605), (0.1, 0.645), (0.118, 0.69), (0.104, 0.705), (0.084, 0.72), (0.098, 0.75),
               (0.104, 0.79), (0.088, 0.835), (0.052, 0.872), (0.03, 0.876)]
    for k in range(6):
        flanges.add(prism(outline, 0.016), Matrix.Rotation(math.radians(30 + k * 60), 4, "Z"))
    piece(root, "Maul_Flanges", "steel", flanges.out(), bevel=0.003, )

    crown = Geo().add(lathe([(0.865, 0.034), (0.89, 0.038), (0.905, 0.03), (0.95, 0.0)], 8, False))
    piece(root, "Maul_Crown", "steel", crown.out(), bevel=0.002)

    # Aether channel: glows with the weapon's damage-type colour in game (material "accent").
    channel = Geo().add(lathe([(0.735, 0.0535), (0.755, 0.0535)], 16, False))
    channel.add(lathe([(0.575 + 0.0005, 0.0305), (0.585, 0.0305)], 10, False))
    piece(root, "Maul_Channel", "accent", channel.out())
    mark(root, "offhand_grip", (0.0, 0.0, -0.25))


# --- body armour, fitted to the UAL mannequin ---------------------------------
# Authored in body space; ground drops shift the waist (z = WAIST) to the origin.

WAIST = 0.98


def shoulder_xlim(z, xlim=0.215):
    """Torso half-width limit: full chest width up to the armpits, narrowing over the shoulders to the neck."""
    return xlim if z <= 1.36 else max(0.08, min(xlim, 0.17) - (z - 1.36) * 0.6)


def torso_shell(body, zs, grow, n=36, xlim=0.215, ridge=0.0, flat_back=0.0):
    rings = []
    for z, g in zip(zs, grow if isinstance(grow, (list, tuple)) else [grow] * len(zs)):
        ring = body.ring(z, n, g, xlim=shoulder_xlim(z, xlim), smooth=3)
        if ridge or flat_back:
            cy = sum(p.y for p in ring) / n
            for p in ring:
                front = max(0.0, -(p.y - cy)) / 0.12
                p.y -= ridge * max(0.0, 1 - abs(p.x) / 0.07) * min(front, 1.0)
        rings.append(ring)
    return rings


def build_cuirass(root, body):
    """Plate cuirass: breast and back plates, fauld lames, gorget rim, brass rivets."""
    zs = [0.98, 1.03, 1.1, 1.18, 1.26, 1.33, 1.39, 1.44, 1.48, 1.51]
    grow = [0.03, 0.03, 0.032, 0.036, 0.04, 0.04, 0.038, 0.034, 0.03, 0.026]
    rings = torso_shell(body, zs, grow, ridge=0.014)
    piece(root, "Cuirass_Plate", "steel", open_loft(rings), bevel=0.0, solidify=0.004, smooth_open=True)
    rim = Geo()
    for ring, r in ((rings[0], 0.006), (rings[-1], 0.007)):
        rim.add(tube(ring + [ring[0]], r, 6))
    piece(root, "Cuirass_Rims", "darksteel", rim.out())
    lames = Geo()
    for i in range(3):
        z = 0.97 - i * 0.045
        lo = body.ring(z - 0.03, 36, 0.034 + i * 0.008, xlim=0.3, smooth=4, hull=True)
        hi = body.ring(z + 0.012, 36, 0.03 + i * 0.008, xlim=0.3, smooth=4, hull=True)
        lames.add(open_loft([lo, hi]))
    lame_obj = piece(root, "Cuirass_Fauld", "steel", lames.out(), solidify=0.003, smooth_open=True)
    straps, rivets = Geo(), Geo()
    for ring in (rings[0], rings[-1]):
        for k in range(0, 36, 3):
            p = ring[k]
            c = Vector((0, sum(q.y for q in ring) / 36, p.z))
            d = (p - c).normalized()
            rivets.add(sphere(0.0045, 6, 3), Matrix.Translation(p + d * 0.004))
    gorget = open_loft([body.ring(1.5, 24, 0.035, xlim=0.13, smooth=3), body.ring(1.56, 24, 0.022, xlim=0.08, smooth=3)])
    piece(root, "Cuirass_Gorget", "steel", gorget, solidify=0.004, smooth_open=True)
    piece(root, "Cuirass_Rivets", "brass", rivets.out())


def build_pauldrons(root, body, mat="steel", trim="brass"):
    """Dome over each shoulder (axis tilted out and up) with two lames stepping down the arm."""
    plates, edges = Geo(), Geo()
    for side in (-1, 1):
        sh = body.bone("upperarm_l" if side > 0 else "upperarm_r")
        tilt = Matrix.Rotation(math.radians(side * 62), 4, "Y")
        base = Matrix.Translation(sh + Vector((side * 0.035, 0.0, 0.035))) @ tilt @ Matrix.Diagonal((1.0, 1.2, 1.0, 1.0))
        plates.add(lathe([(0.0, 0.1), (0.035, 0.09), (0.06, 0.06), (0.075, 0.0)], 20), base)
        edges.add(lathe([(-0.003, 0.101), (0.006, 0.101)], 20, False), base)
        for i in range(2):
            m = base @ Matrix.Translation((0, 0, -0.025 * (i + 1))) @ Matrix.Rotation(math.radians(side * 0), 4, "Y")
            plates.add(lathe([(-0.008, 0.106 + i * 0.006), (0.014, 0.1 + i * 0.006)], 20), m)
            edges.add(lathe([(-0.011, 0.107 + i * 0.006), (-0.006, 0.107 + i * 0.006)], 20, False), m)
    piece(root, "Pauldrons_Plates", mat, plates.out(), bevel=0.0)
    piece(root, "Pauldrons_Trim", trim, edges.out())


def build_brigandine(root, body):
    """Cloth-faced brigandine: wool over plates (rivet grid), short skirt, belt."""
    zs = [0.98, 1.05, 1.13, 1.21, 1.29, 1.36, 1.42, 1.46]
    grow = [0.024, 0.024, 0.027, 0.03, 0.032, 0.03, 0.026, 0.02]
    rings = torso_shell(body, zs, grow, ridge=0.006)
    piece(root, "Brigandine_Body", "wool_blue", open_loft(rings), solidify=0.007, smooth_open=True)
    skirt = [body.ring(z, 36, g, xlim=0.3) for z, g in ((0.78, 0.075), (0.86, 0.05), (0.93, 0.035), (1.0, 0.026))]
    piece(root, "Brigandine_Skirt", "wool_blue", open_loft(skirt), solidify=0.006, smooth_open=True)
    rivets = Geo()
    for ring_i in range(1, len(rings) - 1):
        ring = rings[ring_i]
        cy = sum(p.y for p in ring) / len(ring)
        for k, p in enumerate(ring):
            if (k + ring_i) % 2:
                continue
            d = (p - Vector((0, cy, p.z))).normalized()
            rivets.add(sphere(0.005, 6, 3), Matrix.Translation(p + d * 0.0075))
    piece(root, "Brigandine_Rivets", "brass", rivets.out())
    belt = Geo().add(open_loft([body.ring(0.965, 36, 0.035, xlim=0.3), body.ring(1.005, 36, 0.033, xlim=0.3)]))
    piece(root, "Brigandine_Belt", "leather", belt.out(), solidify=0.004, smooth_open=True)
    buckle = Geo().add(box((0.05, 0.01, 0.045), (0.0, body.ring(0.985, 36, 0.045)[27].y, 0.985)))
    piece(root, "Brigandine_Buckle", "brass", buckle.out(), bevel=0.002)


def build_gambeson(root, body, colour="gambeson", length=0.62, collar=True, top=1.5):
    """Quilted padded coat: vertical quilting channels, standing collar, skirt to mid-thigh.
    top < 1.5 keeps only the part below that height (worn under a cuirass, which would clip it)."""
    n = 48
    zs = [z for z in (length, 0.7, 0.8, 0.9, 0.98, 1.06, 1.14, 1.22, 1.3, 1.37, 1.43, 1.47, 1.5) if z <= top]
    grow_at = lambda z: 0.024 + max(0.0, 0.98 - z) * 0.2
    xl = lambda z: 0.3 if z < 0.98 else shoulder_xlim(z)
    rings = []
    for z in zs:
        ring = body.ring(z, n, grow_at(z), xlim=xl(z), smooth=4, hull=z < 1.12)
        c = body.centre(z)
        for k, p in enumerate(ring):
            d = (p - c).normalized()
            p += d * 0.0045 * (0.5 + 0.5 * math.cos(k * 2 * math.pi / 4))  # one quilting channel per 4 columns
        rings.append(ring)
    piece(root, "Gambeson_Body", colour, open_loft(rings), solidify=0.008, smooth_open=True)
    stitches = Geo()
    for z in zs[1:-2:2]:
        ring = body.ring(z, n, grow_at(z) + 0.009, xlim=xl(z), smooth=4, hull=z < 1.12)
        stitches.add(tube(ring + [ring[0]], 0.0022, 4))
    piece(root, "Gambeson_Stitching", "linen", stitches.out())
    if collar:
        ring0 = body.ring(1.5, 24, 0.03, xlim=0.12, smooth=3)
        ring1 = body.ring(1.56, 24, 0.02, xlim=0.085, smooth=3)
        piece(root, "Gambeson_Collar", colour, open_loft([ring0, ring1]), solidify=0.01, smooth_open=True)
    toggles = Geo()
    front = body.ring(1.2, n, 0.04, xlim=0.215)
    fy = min(p.y for p in front)
    for z in [z for z in (1.0, 1.1, 1.2, 1.3, 1.4) if z < top - 0.1]:
        toggles.add(cyl(0.006, 0.006, 0.03, 6), at(0.0, fy - 0.004 + (0.01 if z > 1.35 else 0.0), z, ry=90))
    if toggles.out()[0]:
        piece(root, "Gambeson_Toggles", "bone", toggles.out())


def drop(builder, key, base, body):
    """Ground-drop export of a fitted armour piece: waist moved to the origin."""
    col = fresh_collection("ARM_" + key)
    root = static_root("Body_" + key, col)
    builder(root, body)
    for c in root.children:
        c.matrix_parent_inverse = Matrix.Translation((0, 0, -WAIST))
    if EXPORT:
        export_static(root, os.path.join(EQUIPMENT, "body_%s.glb" % key))
        write_manifest(os.path.join(EQUIPMENT, "equipment_manifest.json"),
                       {"body_" + key: {"file": "res://assets/models/equipment/body_%s.glb" % key, "family": "body_armour", "base": base}})
    root.location = (2.0 + 0.8 * ARMOUR_KEYS.index(key), 3.0, 0.0)
    return root


def target_maul():
    col = fresh_collection("WPN_Maul")
    root = static_root("Maul", col, (0, -1.5, 0))
    build_maul(root)
    if EXPORT:
        export_static(root, os.path.join(WEAPONS, "maul.glb"))
        entry = {"file": "res://assets/models/weapons/maul.glb", "family": "heavy", "weapon_type": "Maul", "hide_hand": False}
        entry["offhand_grip"] = godot(root.children[-1].location) if root.children[-1].type == "EMPTY" else None
        write_manifest(os.path.join(WEAPONS, "weapons_manifest.json"), {"maul": entry})
    return root


# --- characters on the UAL skeleton -------------------------------------------

HEAD_C = Vector((0.0, -0.003, 1.69))  # mannequin head centre; head spans x +-0.087, y -0.118..0.112, z 1.551..1.829
GRIP_R = Vector((-0.8, 0.07, 1.405))  # centre of the right fist in rest pose (T-pose, palm down)

UAL_CLIPS_MELEE = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sword_Idle", "Sword_Attack", "Punch_Jab", "Punch_Cross",
                   "Hit_Chest", "Hit_Head", "Death01"]


def adopt_root(ch, root, bone=None):
    """Move a static builder's pieces (body space, root at the origin) into a character."""
    for c in list(root.children):
        mw = c.matrix_world.copy()
        c.parent = None
        c.matrix_world = mw
        bpy.ops.object.select_all(action="DESELECT")
        c.select_set(True)
        bpy.context.view_layer.objects.active = c
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        ch.adopt(c, bone)
    bpy.data.objects.remove(root)


def temp_root(name):
    col = fresh_collection("TMP_" + name)
    return static_root(name, col)


def build_sallet(root):
    """Closed sallet with visor slit and bevor, sized over the mannequin head."""
    c = HEAD_C
    shell = Geo().add(lathe([(-0.13, 0.135), (-0.09, 0.14), (-0.02, 0.138), (0.05, 0.125), (0.1, 0.095), (0.135, 0.05), (0.15, 0.0)], 24),
                      Matrix.Translation(c + Vector((0, 0.01, 0.015))) @ Matrix.Diagonal((0.86, 1.0, 1.0, 1.0)))
    piece(root, "Sallet", "steel", shell.out(), solidify=0.0, bevel=0.0)
    tail = Geo().add(lathe([(0.0, 0.14), (0.03, 0.145)], 24, False), Matrix.Translation(c + Vector((0, 0.03, -0.12))) @ Matrix.Rotation(math.radians(-12), 4, "X") @ Matrix.Diagonal((0.9, 1.1, 1.0, 1.0)))
    piece(root, "SalletTail", "steel", tail.out(), solidify=0.003)
    slit = Geo().add(box((0.17, 0.02, 0.014), (0, c.y - 0.128, c.z + 0.005)))
    piece(root, "SalletSlit", "blackened", slit.out())
    ridge = Geo().add(tube([c + Vector((0, -0.13, 0.04)), c + Vector((0, -0.09, 0.12)), c + Vector((0, 0.0, 0.165)), c + Vector((0, 0.1, 0.12))], 0.008, 6))
    piece(root, "SalletRidge", "steel", ridge.out())
    bevor = Geo().add(lathe([(-0.2, 0.09), (-0.1, 0.115), (-0.03, 0.12), (0.0, 0.115)], 20),
                      Matrix.Translation(c + Vector((0, -0.03, 0.0))) @ Matrix.Diagonal((0.95, 0.9, 1.0, 1.0)))
    piece(root, "Bevor", "steel", bevor.out())
    rivets = Geo()
    for k in range(-5, 6):
        a = math.radians(k * 14)
        rivets.add(sphere(0.006, 6, 3), Matrix.Translation(c + Vector((math.sin(a) * 0.12, 0.01 - math.cos(a) * 0.14, -0.06))))
    piece(root, "SalletRivets", "brass", rivets.out())


def build_arming_sword(root, grip=GRIP_R):
    """Arming sword in the right fist: blade toward -Y (forward) in rest pose."""
    m = Matrix.Translation(grip) @ Matrix.Rotation(math.radians(90), 4, "X")  # local +Z -> world -Y
    blade = Geo().add(kit["blade"](0.07, 0.72, 0.024, 0.017, 0.004, 0.003, 0.8, "hex"), m)
    piece(root, "Sword_Blade", "steel", blade.out(), bevel=0.0)
    guard = Geo().add(box((0.2, 0.022, 0.016), (0, 0, 0.065)), m)
    guard.add(sphere(0.012, 8, 4), m @ Matrix.Translation((0.1, 0, 0.065)))
    guard.add(sphere(0.012, 8, 4), m @ Matrix.Translation((-0.1, 0, 0.065)))
    guard.add(lathe([(-0.075, 0.0), (-0.07, 0.016), (-0.055, 0.022), (-0.045, 0.014)], 10), m)
    piece(root, "Sword_Hilt", "darksteel", guard.out(), bevel=0.002)
    piece(root, "Sword_Grip", "leather", Geo().add(lathe(wrap_profile(-0.045, 0.058, 0.0145, 0.0012, 7), 8), m).out())


def target_trooper():
    """Directorate Soldier (heavy melee): gambeson under a plate cuirass, closed sallet, blue tabard, arming sword."""
    body = Body()
    ch = Character("DirectorateTrooper", offset=(-2.0, 0.0, 0.0))
    ch.garment("Hose", ["thigh_l", "thigh_r", "calf_l", "calf_r", "pelvis"], "wool_grey", 0.008, 0.004, 0.3, lambda co: co.z < 1.0)
    ch.garment("Boots", ["calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r"], "boot_leather", 0.014, 0.005, 0.2, lambda co: co.z < 0.4)
    ch.garment("Sleeves", ["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "clavicle_l", "clavicle_r"], "gambeson", 0.018, 0.006, 0.3,
               lambda co: abs(co.x) < 0.72 and co.z > 1.3)
    hands = [b.name for b in ch.rig.data.bones if b.name.startswith(("hand_", "index", "middle", "ring", "pinky", "thumb"))]
    ch.garment("Gloves", hands + ["lowerarm_l", "lowerarm_r"], "leather", 0.008, 0.004, 0.25, lambda co: abs(co.x) > 0.66, decimate=0.25)
    r = temp_root("trooper_coat")
    build_gambeson(r, body, colour="gambeson", length=0.6, collar=False, top=1.06)
    adopt_root(ch, r)
    r = temp_root("trooper_cuirass")
    build_cuirass(r, body)
    build_pauldrons(r, body, "steel", "brass")
    adopt_root(ch, r)
    r = temp_root("trooper_tabard")
    front = body.ring(1.3, 36, 0.048)
    fy, by = min(p.y for p in front), max(p.y for p in front)
    for name, y, s in (("TabardFront", fy - 0.004, 1), ("TabardBack", by + 0.004, -1)):
        geo = Geo().add(prism([(-0.1, 1.08), (0.1, 1.08), (0.11, 0.7), (0.0, 0.64), (-0.11, 0.7)], 0.006), Matrix.Translation((0, y, 0)))
        piece(r, name, "wool_blue", geo.out())
    trim = Geo().add(prism([(-0.1, 1.08), (-0.075, 1.08), (-0.085, 0.69), (-0.11, 0.7)], 0.008), Matrix.Translation((0, fy - 0.005, 0)))
    trim.add(prism([(0.075, 1.08), (0.1, 1.08), (0.11, 0.7), (0.085, 0.69)], 0.008), Matrix.Translation((0, fy - 0.005, 0)))
    piece(r, "TabardTrim", "gilt", trim.out())
    adopt_root(ch, r)
    r = temp_root("trooper_head")
    build_sallet(r)
    adopt_root(ch, r, "Head")
    r = temp_root("trooper_sword")
    build_arming_sword(r)
    adopt_root(ch, r, "hand_r")
    ch.finish_all()
    ch.rig.location = ch.offset
    print("trooper tris", ch.triangles())
    if EXPORT:
        ch.export(os.path.join(ENEMIES, "directorate_trooper.glb"), UAL_CLIPS_MELEE)
    return ch


UAL_CLIPS_SHAMBLER = ["Idle_Loop", "Walk_Loop", "Walk_Formal_Loop", "Punch_Jab", "Punch_Cross", "Hit_Chest", "Hit_Head", "Death01"]

# Emaciation: how far each bone's flesh is pulled toward the bone axis (1 = untouched).
GAUNT = {"spine": 0.8, "pelvis": 0.85, "clavicle": 0.8, "upperarm": 0.62, "lowerarm": 0.68, "thigh": 0.66, "calf": 0.7, "neck": 0.72}


def emaciate(obj, rig):
    me = obj.data
    names = {g.index: g.name for g in obj.vertex_groups}
    bones = rig.data.bones
    for v in me.vertices:
        if not v.groups:
            continue
        g = max(v.groups, key=lambda x: x.weight)
        name = names[g.group]
        f = next((k_f for k, k_f in GAUNT.items() if name.startswith(k)), 1.0)
        if f == 1.0:
            continue
        b = bones[name]
        a, d = b.head_local, b.tail_local - b.head_local
        t = max(0.0, min(1.0, (v.co - a).dot(d) / d.length_squared))
        axis = a + d * t
        v.co = axis + (v.co - axis) * (f + (1 - f) * (1 - g.weight))
    me.update()


def crystal(geo, base, direction, length, r):
    """Six-sided Aether crystal growing from base along direction."""
    d = Vector(direction).normalized()
    m = Matrix.Translation(base) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    geo.add(lathe([(-0.02, r * 0.5), (0.0, r), (length * 0.75, r * 0.85), (length, 0.0)], 6, False), m)


def target_shambler():
    """Hollowed Shambler: emaciated grey body, tattered hooded robe, Aether crystals breaking through, glowing eyes."""
    body = Body()
    ch = Character("HollowedShambler", offset=(-4.0, 0.0, 0.0))
    skin = ch.body("skin_hollowed", keep=lambda co: not (0.62 < co.z < 1.46 and abs(co.x) < 0.17))
    emaciate(skin, ch.rig)

    r = temp_root("shambler_robe")
    n = 40
    zs = [0.42, 0.55, 0.7, 0.85, 0.98, 1.1, 1.22, 1.33, 1.42, 1.49]
    rings = []
    for z in zs:
        ring = body.ring(z, n, 0.02 + max(0.0, 0.98 - z) * 0.16, xlim=shoulder_xlim(z, 0.2), smooth=4, hull=z < 1.12)
        rings.append(ring)
    for k, p in enumerate(rings[0]):  # torn hem: ragged drops and notches
        p.z += 0.07 * math.sin(k * 2.3) + 0.05 * math.sin(k * 5.1 + 1.0) + (0.09 if k % 7 == 3 else 0.0)
    for k, p in enumerate(rings[1]):
        p.z += 0.03 * math.sin(k * 2.3)
    piece(r, "Robe", "rag", open_loft(rings), solidify=0.006, smooth_open=True)
    hood_c = HEAD_C + Vector((0.0, 0.015, 0.0))
    cowl = [body.ring(z, 32, g, xlim=xl, smooth=3, hull=False) for z, g, xl in ((1.47, 0.03, 0.17), (1.53, 0.04, 0.12), (1.58, 0.045, 0.11))]
    hood = []
    for z, g, back, peak in ((1.58, 0.045, 0.0, 0.0), (1.66, 0.045, 0.01, 0.02), (1.74, 0.045, 0.02, 0.035), (1.81, 0.04, 0.04, 0.045), (1.86, 0.025, 0.07, 0.04)):
        ring = body.ring(z, 32, g, centre=(0.0, hood_c.y, z), smooth=3, hull=True)
        # The front edge overhangs the face so it sits in shadow.
        hood.append([p + Vector((0, back - (peak if p.y < hood_c.y - 0.05 else 0.0), 0)) for p in ring])
    face = lambda k: abs(((k + 0.5) / 32 * 360) - 270) < 46  # front opening around -Y
    hood_open = [[p for k, p in enumerate(ring) if not face(k)] for ring in hood]
    piece(r, "Cowl", "rag", open_loft(cowl), solidify=0.006, smooth_open=True)
    piece(r, "Hood", "rag", open_loft(hood_open, closed=False), solidify=0.007)
    adopt_root(ch, r)
    ch.garment("Sleeves", ["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "clavicle_l", "clavicle_r"], "rag", 0.018, 0.005, 0.3,
               lambda co: abs(co.x) < 0.42 + 0.06 * math.sin(co.z * 90 + co.y * 70) and co.z > 1.3)

    r = temp_root("shambler_wraps")
    wraps = Geo()
    for side in (-1, 1):
        for i, x in enumerate((0.55, 0.6, 0.64)):
            c = Vector((side * x, 0.068, 1.441))
            wraps.add(lathe([(-0.012, 0.036 - i * 0.003), (0.012, 0.035 - i * 0.003)], 10), Matrix.Translation(c) @ Matrix.Rotation(math.radians(90 + i * 8), 4, "Y"))
    piece(r, "Wraps", "linen", wraps.out())
    adopt_root(ch, r)

    for bone, cluster in (
        ("spine_03", [((0.03, 0.1, 1.36), (0.2, 1.0, 0.6), 0.26, 0.04), ((-0.05, 0.1, 1.31), (-0.4, 1.0, 0.3), 0.2, 0.034),
                      ((0.0, 0.09, 1.25), (0.1, 1.0, -0.1), 0.15, 0.028), ((0.08, 0.09, 1.29), (0.7, 1.0, 0.2), 0.13, 0.024),
                      ((-0.02, 0.1, 1.42), (-0.1, 0.8, 1.0), 0.17, 0.03), ((0.05, 0.08, 1.2), (0.5, 1.0, -0.4), 0.09, 0.02)]),
        ("clavicle_r", [((-0.15, 0.03, 1.5), (-0.5, 0.3, 1.0), 0.2, 0.032), ((-0.18, -0.01, 1.48), (-0.9, -0.2, 0.6), 0.13, 0.024),
                        ((-0.12, 0.05, 1.52), (-0.1, 0.6, 1.0), 0.1, 0.02)]),
        ("lowerarm_l", [((0.58, 0.04, 1.47), (0.2, 0.3, 1.0), 0.07, 0.014)]),
        ("Head", [((0.08, 0.04, 1.79), (0.7, 0.2, 0.8), 0.13, 0.022), ((0.05, 0.08, 1.83), (0.3, 0.5, 1.0), 0.09, 0.016)]),
    ):
        r = temp_root("shambler_crystals_" + bone)
        geo = Geo()
        for base, d, length, rad in cluster:
            crystal(geo, Vector(base), d, length, rad)
        piece(r, "Crystals", "aether_crystal", geo.out())
        adopt_root(ch, r, bone)
    r = temp_root("shambler_eyes")
    eyes = Geo()
    for x in (-0.034, 0.034):
        eyes.add(sphere(0.011, 8, 4), Matrix.Translation((x, -0.108, 1.705)) @ Matrix.Diagonal((1.3, 0.6, 0.8, 1.0)))
    piece(r, "Eyes", "eye_glow", eyes.out())
    brow = Geo().add(sphere(0.05, 12, 6), Matrix.Translation((0.0, -0.092, 1.735)) @ Matrix.Diagonal((1.6, 0.45, 0.32, 1.0)))
    for x in (-0.036, 0.036):  # dark sockets the eyes sit in
        brow.add(sphere(0.02, 8, 4), Matrix.Translation((x, -0.1, 1.705)) @ Matrix.Diagonal((1.2, 0.5, 0.9, 1.0)))
    piece(r, "Brow", "cloth_dark", brow.out())
    wrap = [body.ring(z, 28, 0.008, centre=(0.0, HEAD_C.y, z), hull=True, smooth=2) for z in (1.58, 1.62, 1.665)]
    for k, p in enumerate(wrap[-1]):
        p.z += 0.012 * math.sin(k * 1.7)
    piece(r, "FaceWrap", "linen", open_loft(wrap), solidify=0.004, smooth_open=True)
    adopt_root(ch, r, "Head")
    ch.finish_all()
    ch.rig.location = ch.offset
    print("shambler tris", ch.triangles())
    if EXPORT:
        ch.export(os.path.join(ENEMIES, "hollowed_shambler.glb"), UAL_CLIPS_SHAMBLER)
    return ch


ARMOUR_KEYS = ["plate", "brigandine", "padded"]


def target_armour():
    body = Body()
    drop(lambda r, b: (build_cuirass(r, b), build_pauldrons(r, b)), "plate", "body_armour_line1", body)
    drop(build_brigandine, "brigandine", "body_armour_line6", body)
    drop(build_gambeson, "padded", "padded_coat", body)


TARGETS = {"maul": target_maul, "armour": target_armour, "trooper": target_trooper, "shambler": target_shambler}


def main():
    for key in BUILD or list(TARGETS):
        TARGETS[key]()
    print("built:", ", ".join(BUILD or list(TARGETS)))


main()
