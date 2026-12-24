extends Node3D
## The counters and residents of the towns tools/build_kit_towns.gd bakes. Headless.
const Walkers := preload("res://levels/world/MarketWalkers.gd")

func _ready() -> void:
	var world := WorldData.get_world()
	var kits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/town_kits.json"))
	var towns := WorldTowns.new(world)
	add_child(towns)
	var done := 0
	for t in world.towns:
		if t.walks.is_empty():
			continue
		var here := Vector3(t.centre.x, 0, t.centre.y)
		var boxes: Array = []
		for p: Dictionary in t.pieces:
			if str(p.model).begins_with("buildings/"):
				var f: Array = kits.foot[str(p.model).get_file()]
				boxes.append(Transform2D(-float(p.turn), Vector2(p.x, p.z) - t.centre) * PackedVector2Array([Vector2(-f[0], -f[3]), Vector2(f[1], -f[3]), Vector2(f[1], f[2]), Vector2(-f[0], f[2])]))
		var clear := func(p: Vector2) -> bool: return boxes.all(func(b: PackedVector2Array) -> bool: return not Geometry2D.is_point_in_polygon(p, b))
		towns.update(here, true)
		var town: WorldTowns.Town = towns._towns[t.id]
		var shops := town.root.find_children("*", "GearShop", true, false)
		assert(shops.size() == t.pieces.filter(func(p: Dictionary) -> bool: return p.has("counter")).size() and shops.size() >= 2)
		for shop: GearShop in shops:
			assert(shop.market_id == StringName(t.id) and shop.trade != GearShop.Trade.GEAR)
			var at := town.root.to_local(shop.global_position)
			assert(clear.call(Vector2(at.x, at.z)), t.id + ": a counter is inside a building")
			assert(absf(world.ground_at(here.x + at.x, here.z + at.z) - at.y) < 0.1, t.id + ": a counter is off the ground")
		var crowd := town.walkers
		for frame in 1200:
			crowd._process(1.0 / 20.0)
			for r: Walkers.Resident in crowd.people:
				var p := r.body.position
				assert(absf(p.y - world.ground_at(here.x + p.x, here.z + p.z)) < 0.1)
				assert(clear.call(Vector2(p.x, p.z)), t.id + ": a resident walks into a building")
		assert(crowd.people.size() == t.walks.size())
		done += 1
		print("PASS %s: %d counters, %d residents" % [t.id, shops.size(), crowd.people.size()])
		towns.update(here + Vector3(5000, 0, 0), true)
		await get_tree().process_frame
	assert(done == 7)
	print("PASS kit town trade")
	get_tree().quit()
