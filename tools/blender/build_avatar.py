"""Run with Blender in background mode. One UAL body, independently selectable layers."""
from pathlib import Path

root = Path(__file__).resolve().parents[2]
kit = {}
exec((root / "tools/blender/facet_kit.py").read_text(encoding="utf8"), kit)
shape = dict(chest=1.04, shoulders=1.05, waist=0.97, forearm=1.04,
             hand=1.08, foot=1.04, head=1.04, calf=1.03)
fig = kit["Figure"]("Avatar", shape, detail=1, head="neutral",
                    head_look={"hair_style": "bald"}).build()
fig.dress([
    ("boot_leather", lambda f: f.tag.startswith("foot")),
    ("leather_tan", lambda f: f.tag.startswith("hand")),
    ("leather", lambda f: f.tag.startswith("leg")),
    ("wool_green", lambda f: f.tag == "torso" or f.tag.startswith("arm")),
])
atlas = kit["Atlas"](fig, 512, look=dict(hair_style="bald", hair="hair_brown"))
ch = fig.realise()
atlas.body(ch)


def layer(name, surface, material, edge="gilt", thickness=0.006):
    kit["armour"](ch, fig, name, surface, material, edge, atlas=atlas,
                  thick=thickness, back="same")


def torso(rings, offset):
    return kit["body_patch"](fig, lambda f: f.tag == "torso" and f.ring in rings, offset)


for name, style in [("Sweep", "swept"), ("Bob", "bob"), ("Crest", "mohawk"), ("Beard", None)]:
    builder = kit["HairBuilder"](fig, 3)
    if style:
        kit["HAIR_STYLES"][style](builder)
    else:
        kit["beard_full"](builder, length=0.06)
    key = "Hair" + name
    atlas.cell(key, span=(2, 2) if style in ("swept", "bob") else (1, 1))
    atlas.hair_cells.add(key)
    kit["armour"](ch, fig, key, builder.s, "hair_brown", None, atlas=atlas, thick=0, angle=70)

layer("Hood", kit["hood"](fig, depth=1.0), "wool_green", "leather_tan")
layer("Belt", torso(("pelvis",), 0.036), "boot_leather")
for side in ("_l", "_r"):
    cuff = kit["body_patch"](fig, lambda f: f.tag == "arm" + side and f.ring == "wrist", 0.016)
    layer("Cuff" + side, cuff, "boot_leather")
layer("RangerVest", torso(("waist", "ribs", "bust"), 0.016), "leather_tan", "boot_leather")
layer("KnightPlate", torso(("waist", "ribs", "bust", "armpit", "shoulder"), 0.026), "steel")
layer("SorceressSash", torso(("hip",), 0.028), "wool_green")
atlas.paint(ch)
ch.export(str(root / "assets/models/characters/avatar_base.glb"),
          ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sword_Attack", "Hit_Chest", "Death01"])
print("Avatar triangles including all variants", ch.triangles())
