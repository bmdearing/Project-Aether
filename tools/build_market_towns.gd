extends SceneTree
## Bake the two inland squares. Angles run clockwise from east, with gaps
## for the incoming roads. Coordinates are metres relative to the map node.
const PLANS := {
	"settlement_047": {
		"roads": [-5, 86, 228],
		"lots": {25:"inn", 57:"cottage", 115:"smithy", 148:"shop_01", 182:"carpenter", 264:"cottage", 297:"shop_03", 327:"row_06"},
		"stalls": {148:"crop_crates", 297:"grain_sacks"}
	},
	"settlement_068": {
		"roads": [4, 36, 46, 76],
		"lots": {106:"inn", 132:"shop_01", 151:"shop_02", 172:"smithy", 198:"row_04", 220:"row_09", 246:"hall", 273:"shop_03", 293:"shop_05", 314:"row_12", 335:"gunsmith"},
		"stalls": {132:"crop_crates", 172:"ingot_stack", 273:"grain_sacks", 314:"crate_stack"}
	}
}

func _init() -> void:
	var world := WorldData.get_world()
	world.towns.clear()
	var nodes := WorldNodes.load_file()
	for id: String in PLANS:
		var n := nodes.node_by_id(id)
		var t := TownGround.new()
		t.id = id
		t.centre = Vector2(n.x, n.z) - world.size_m() * 0.5
		var h := world.ground_at(t.centre.x, t.centre.y)
		var plan: Dictionary = PLANS[id]
		t.size = Vector2i(225, 225)
		t.origin = t.centre - Vector2(112, 112)
		for z in range(-112, 113):
			for x in range(-112, 113):
				var p := Vector2(x, z)
				var r := p.length()
				var lane := -9.0
				for angle: int in plan.roads:
					var axis := Vector2.from_angle(deg_to_rad(angle))
					if p.dot(axis) > 10.0:
						lane = maxf(lane, 3.5 - absf(p.cross(axis)))
				var edge := maxf(30.0 - r, minf(lane + 1.6, 55.0 - r))
				t.ground.append_array(PackedFloat32Array([h, 1.0 - smoothstep(48.0, 110.0, r), lane, edge]))
				t.style.append(1 if r < 12 else (3 if id == "settlement_047" else 2))
		var place := func(model: String, p: Vector2, face: Vector2) -> void:
			assert(ResourceLoader.exists("res://assets/models/doodads/" + model + ".glb"), model)
			t.pieces.append({"model":model, "x":t.centre.x+p.x, "z":t.centre.y+p.y, "y":h, "turn":atan2(face.x, face.y)})
		place.call("buildings/tv_fountain", Vector2.ZERO, Vector2.DOWN)
		for angle: int in plan.lots:
			var out := Vector2.from_angle(deg_to_rad(angle))
			var side := out.orthogonal()
			var building: String = plan.lots[angle]
			place.call("buildings/tv_" + building, out * 36, -out)
			place.call("town/tv_lamp", out * 27 + side * 3.6, -out)
			if plan.stalls.has(angle):
				place.call("town/tv_stall", out * 15.5, out)
				place.call("props/" + plan.stalls[angle], out * 13, out)
			elif building == "inn":
				place.call("props/water_trough", out * 28 - side * 5, -out)
			elif building == "smithy":
				place.call("props/ingot_stack", out * 29 - side * 3, -out)
			else:
				place.call("town/tv_bench", out * 27, -out)
				place.call("town/tv_planter", out * 27 - side * 3, -out)
		var result := t.save()
		print(n.name, " pieces ", t.pieces.size(), " save ", result)
		if result != OK:
			quit(1)
			return
	quit()

