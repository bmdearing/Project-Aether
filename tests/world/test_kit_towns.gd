extends Node3D
## Every town tools/build_kit_towns.gd bakes: level floors, nothing overlapping, dry, and
## a clear spot to arrive on. Counters and residents: test_kit_town_trade. Headless.

func _ready() -> void:
	var world := WorldData.get_world()
	var kits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/town_kits.json"))
	var towns := WorldTowns.new(world)
	add_child(towns)
	var styles := {}
	for t in world.towns:
		if t.walks.is_empty():
			continue
		var here := Vector3(t.centre.x, 0, t.centre.y)
		var boxes: Array[PackedVector2Array] = []
		var worst := 0.0
		for p: Dictionary in t.pieces:
			if not str(p.model).begins_with("buildings/"):
				continue
			var f: Array = kits.foot[str(p.model).get_file()]
			var turn := Transform2D(-float(p.turn), Vector2(p.x, p.z) - t.centre)
			# A hand's breadth in: the eaves of a row's houses may meet.
			var box: PackedVector2Array = turn * PackedVector2Array([Vector2(-f[0] + 0.5, -f[3] + 0.3), Vector2(f[1] - 0.5, -f[3] + 0.3), Vector2(f[1] - 0.5, f[2] - 0.3), Vector2(-f[0] + 0.5, f[2] - 0.3)])
			for other in boxes:
				assert(Geometry2D.intersect_polygons(box, other).is_empty(), "%s: %s overlaps" % [t.id, p.model])
			boxes.append(box)
			for c in box:
				worst = maxf(worst, absf(world.ground_at(here.x + c.x, here.z + c.y) - p.y))
			assert(world.water_at(p.x, p.z) < p.y, "%s: %s stands in water" % [t.id, p.model])
		assert(worst < 0.35, "%s: a floor is %.2f m off" % [t.id, worst])
		towns.update(here, true)
		var clear := towns.clear_spot(here)
		var arrive := Vector2(clear.x - here.x, clear.z - here.z)
		assert(boxes.all(func(b: PackedVector2Array) -> bool: return not Geometry2D.is_point_in_polygon(arrive, b)))
		for p: Dictionary in t.pieces:
			assert(arrive.distance_to(Vector2(p.x, p.z) - t.centre) > 1.8, "%s: %s is where a warp lands" % [t.id, p.model])
		styles[str(kits.towns[t.id])] = true
		print("PASS %s: %d buildings, floors within %.2f m, %d errands" % [t.id, boxes.size(), worst, t.walks.size()])
		towns.update(here + Vector3(5000, 0, 0), true)
		await get_tree().process_frame
	assert(styles.size() == 7)
	print("PASS kit towns")
	get_tree().quit()
