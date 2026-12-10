extends SceneTree
## Finds caves near the Campaign start, times building them and checks the mesh faces the air.

func _init() -> void:
	var world := WorldData.get_world()
	var start := world.from_pixel(Vector2(world.start_pixel))
	var c0 := Vector2i(floori(start.x / WorldStreamer.CELL), floori(start.z / WorldStreamer.CELL))
	var found := 0
	var t0 := Time.get_ticks_msec()
	var caves: Array = []
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			var cave := CaveSystem.plan_cell(world, c0 + Vector2i(dx, dy), WorldStreamer.CELL, null)
			if cave:
				caves.append(cave)
	print("planned %d caves in 289 cells, %d ms" % [caves.size(), Time.get_ticks_msec() - t0])
	for i in mini(1, caves.size()):
		var cave: CaveSystem = caves[i]
		t0 = Time.get_ticks_msec()
		cave.prepare()
		var ms := Time.get_ticks_msec() - t0
		# Normals should point into the air: the field drops along them.
		var arr: Array = cave._arrays
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var good := 0
		var n := 0
		for k in range(0, verts.size(), maxi(1, verts.size() / 200)):
			var near: Array = cave.prims
			var a := cave._sdf(verts[k] + normals[k] * 0.4, near)
			var b := cave._sdf(verts[k] - normals[k] * 0.4, near)
			n += 1
			if a < b:
				good += 1
		print("cave at %s: %d prims, %d tris, %d ms, normals into air %d/%d" % [cave.origin, cave.prims.size(), cave.triangle_count(), ms, good, n])
	print("PROBE_DONE")
	quit()
