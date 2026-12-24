extends Node3D
const Walkers := preload("res://levels/world/MarketWalkers.gd")

func _ready() -> void:
	var world := WorldData.get_world()
	var towns := WorldTowns.new(world)
	add_child(towns)
	for t in world.towns:
		if not t.id in Walkers.ROUTES:
			continue
		var here := Vector3(t.centre.x, 0, t.centre.y)
		towns.update(here, true)
		var square: WorldTowns.Town = towns._towns[t.id]
		var crowd := square.walkers
		assert(crowd != null)
		var shops := square.root.find_children("*", "GearShop", true, false)
		print(t.id, " shops ", shops.size())
		assert(shops.size() >= 3)
		var paused := {}
		var walked := {}
		var start := Time.get_ticks_usec()
		for frame in 1800:
			crowd._process(1.0 / 30)
			if frame == 90:
				start = Time.get_ticks_usec()
			for r in crowd.people:
				var p := r.body.position
				assert(Vector2(p.x, p.z).length() >= 19.4)
				assert(absf(p.y - world.ground_at(here.x+p.x, here.z+p.z)) < 0.1)
				if r.wait > 0:
					paused[r] = true
				elif paused.has(r):
					walked[r] = true
		assert(walked.size() == Walkers.ROUTES[t.id].size())
		print("PASS ", t.id, " walkers ", walked.size(), " us/step including checks ", (Time.get_ticks_usec()-start)/1709.0)
		towns.update(here + Vector3(120,0,0), true)
		assert(square.walkers == null)
		await get_tree().process_frame
	get_tree().quit()
