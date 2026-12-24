extends SceneTree
## Writes data/world/town_kits.json, what a town builder needs to know about each
## regional style: its models by role, their footprints, and which settlement is
## built in which style. Run after building models or changing TOWNS:
##   Godot --headless --path . --script res://tools/measure_town_kits.gd
##
## Footprints are metres from the model's middle seen from the street: left, right,
## front, back, eaves and steps included (as FOOT in build_town.gd).

const DIR := "res://assets/models/doodads/"
const OUT := "res://data/world/town_kits.json"
const ROLES := ["shop", "inn", "forge", "hall", "store", "well", "lamp"]
## Styles whose home_1 and shop have blank sides, and the width of their walls.
const ROWS := {"clay": [6.5, 7.5], "gothic": [6.0, 7.5], "desert": [6.5, 7.5], "hellenic": [6.5, 7.5]}
## The brick style is Trevinstir's; its terraces and their widths are in build_town.gd.
const VICTORIAN := {"shop": "tv_shop_01", "inn": "tv_inn", "forge": "tv_smithy", "hall": "tv_hall", "store": "tv_warehouse", "well": "tv_fountain", "lamp": "tv_lamp"}
## Settlement numbers by style, chosen by country, land and name.
const TOWNS := {
	"victorian": [10, 15, 16, 18, 23, 33, 35, 43, 44, 45, 46, 47, 49, 64, 65, 68],
	"clay": [1, 2, 12, 17, 24, 32, 34, 51, 54, 55, 56, 60, 66, 67],
	"gothic": [19, 25, 31, 48, 69, 70, 71, 72],
	"norse": [13, 20, 22, 26, 58, 75, 77, 78, 79],
	"desert": [11, 14, 21, 27, 39, 40, 41, 42, 52, 57, 61, 63, 73, 74],
	"stepped": [4, 8, 9, 28, 76],
	"island": [3, 5, 6, 7],
	"hellenic": [29, 30, 36, 37, 38, 50, 53, 59, 62],
}
## Left without a town: The Wildlands lie past the Spine, kept for a quest.
const NONE := ["settlement_080"]

func _init() -> void:
	var styles := {}
	var foot := {}
	var towns := {}
	for style: String in TOWNS:
		var kit := {"homes": ["house_" + style, "house_%s_b" % style, "house_%s_c" % style]}
		if style == "victorian":
			kit.homes.append_array(["tv_cottage", "tv_villa"])
			kit.merge(VICTORIAN)
		else:
			kit.homes.append_array([style + "_home_1", style + "_home_2"])
			for role: String in ROLES:
				kit[role] = "%s_%s" % [style, role]
			if style in ROWS:
				kit["row_width"] = {style + "_home_1": ROWS[style][0], style + "_shop": ROWS[style][1]}
		styles[style] = kit
		for model: String in kit.homes + ROLES.map(func(r: String) -> String: return kit[r]):
			var path := DIR + ("town/" if model.ends_with("_lamp") else "buildings/") + model + ".glb"
			foot[model] = _foot(path)
		for n: int in TOWNS[style]:
			var id := "settlement_%03d" % n
			assert(id not in towns, id)
			towns[id] = style
	for node: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/world/nodes.json")).nodes:
		if node.type == "settlement" and node.id not in towns and node.id not in NONE:
			push_error("%s (%s) has no style" % [node.id, node.name])
	FileAccess.open(OUT, FileAccess.WRITE).store_string(JSON.stringify({"styles": styles, "foot": foot, "towns": towns}, "\t") + "\n")
	print("town kits: ", styles.size(), " styles, ", foot.size(), " footprints, ", towns.size(), " towns")
	quit()

func _foot(path: String) -> Array:
	var scene := (load(path) as PackedScene).instantiate()
	var box := AABB()
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var b := m.transform * m.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	if not path.ends_with("_lamp.glb") and scene.find_children("*", "CollisionShape3D", true, false).is_empty():
		push_error(path + " has no collision")
	scene.free()
	return [-box.position.x, box.end.x, box.end.z, -box.position.z].map(func(v: float) -> float: return snappedf(v, 0.1))
