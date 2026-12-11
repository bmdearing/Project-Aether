extends Node
## Windowed look check of the World Map editor's Regions mode: paints and
## fills regions in memory (never saved to data/world), checks undo and the
## save/load round trip through user://, saves a screenshot to the folder
## given after "--", then quits.

var _out := "user://"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	call_deferred("_run")

func _shot(file: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("saved ", file)

func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])

func _run() -> void:
	GameState.game_started = false
	Dev.enabled = true
	for i in 90:
		await get_tree().process_frame
	var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	screen.open()
	var v := screen.view()
	var rl: WorldMapRegionLayer = screen._regions
	var data := WorldRegions.load_file(v.world.width, v.world.height, "user://none.json", "user://none.bin")
	var lands := WorldRegions.load_file(v.world.width, v.world.height, "user://none_c.json", "user://none_c.bin")
	lands.kind = "country"
	screen._region_data = data
	screen._country_data = lands
	rl.data = data
	screen._panel.regions = data
	screen._panel.countries = lands
	screen._nodes.data = WorldNodes.new()
	screen._panel.data = screen._nodes.data
	screen.set_editing(true)
	screen.set_region_mode(true)
	var centre := Vector2(1850, 640)
	var a := data.add_region()
	a.name = "Test March"
	var b := data.add_region()
	b.name = "Test Reach"
	_check(a.index == 1 and b.index == 2 and b.id == "region_002", "new regions take free indices")
	data.checkpoint()
	data.paint(centre, 60.0, a.index)
	data.paint(centre + Vector2(110, 10), 50.0, b.index)
	_check(data.index_at(centre) == 1 and data.index_at(centre + Vector2(110, 10)) == 2, "painted cells read back")
	_check(data.index_at(centre + Vector2(0, 200)) == 0, "unpainted cell is empty")
	var t0 := Time.get_ticks_msec()
	var wet := v.wet_cells(WorldRegions.CELL, data.w, data.h)
	var c := data.add_region()
	c.name = "Test Sea"
	var sea_px := Vector2(-1, -1)
	for y in range(100, 1900, 50):
		for x in range(0, 4000, 50):
			if v.painted_water(Vector2(x, y)) and not v.secret_at(Vector2(x, y)):
				sea_px = Vector2(x, y)
				break
		if sea_px.x >= 0:
			break
	data.checkpoint()
	var filled := data.fill(sea_px, c.index, wet)
	print("fill %d cells in %d ms (incl. wet mask)" % [filled, Time.get_ticks_msec() - t0])
	_check(filled > 1000 and data.index_at(centre) == 1, "sea fill stops at land and other regions")
	_check(data.undo() and data.index_at(sea_px) == 0, "undo clears the fill")
	data.checkpoint()
	var land_stroke := data.paint(sea_px, 300.0, c.index, wet, 0)
	_check(land_stroke and data.index_at(sea_px) == 0, "land brush skips water")
	data.undo()
	data.fill(sea_px, c.index, wet)
	var cen := data.centres()
	_check(cen.has(1) and (cen[1] as Vector2).distance_to(centre) < 6.0, "region centre found")
	var tj := "user://test_regions.json"
	var tb := "user://test_regions.bin"
	_check(data.save(tj, tb) == OK, "save to user://")
	var back := WorldRegions.load_file(v.world.width, v.world.height, tj, tb)
	_check(back.regions.size() == 3 and back.by_index(2).name == "Test Reach" and back.index_at(centre) == 1, "load round trip")
	_check((back.by_index(1).color as Color).is_equal_approx(a.color), "colour survives")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tj))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tb))
	rl.brush = 2
	rl.sync(true)
	screen._panel.refresh()
	v.look_at_pixel(centre + Vector2(50, 0), 700.0)
	await _shot("region_editor_1.png")
	v.look_at_pixel(centre, 2600.0)
	await _shot("region_editor_2_far.png")
	# Countries paint the same way into their own set.
	screen.set_mode("countries")
	_check(rl.data == lands and rl.brush == 0 and screen._panel.mode() == "countries", "countries tab paints the country set")
	var land := lands.add_region()
	land.name = "Test Kingdom"
	_check(land.id == "country_001", "country ids")
	lands.paint(centre, 300.0, land.index, wet, 0)
	_check(lands.index_at(centre) == land.index and data.index_at(centre) == 1, "country paint leaves regions alone")
	rl.brush = land.index
	rl.sync(true)
	screen._panel.refresh()
	v.look_at_pixel(centre, 2600.0)
	await _shot("country_editor.png")
	screen.set_mode("regions")
	_check(rl.data == data and screen._panel.mode() == "regions", "back to regions")
	lands.dirty = false
	# Faction territory from node owners.
	var nd := screen._nodes.data
	var mpp := v.world.mpp
	var city := nd.add_node("settlement", centre, mpp)
	city.size = "city"
	city.level = 4
	city.owner = "freeholds"
	var post := nd.add_node("outpost", centre + Vector2(260, 20), mpp)
	post.level = 6
	post.owner = "karvis_legion"
	var hold := nd.add_node("holding", centre + Vector2(140, -40), mpp)
	hold.owner = "directorate"
	screen.set_mode("factions")
	for i in 30:
		await get_tree().process_frame
	var fc := rl.faction_counts
	var fi := WorldNodes.OWNERS.find("freeholds")
	var ki := WorldNodes.OWNERS.find("karvis_legion")
	_check(fc.size() == WorldNodes.OWNERS.size() and fc[fi] > fc[ki] and fc[ki] > 0, "territory: city holds more than the outpost")
	_check(fc[WorldNodes.OWNERS.find("directorate")] > 0, "holding inside the city's reach keeps its core")
	var t1 := Time.get_ticks_msec()
	var cells := FactionTerritory.compute(nd, ceili(v.world.width / 8.0), ceili(v.world.height / 8.0), mpp, PackedByteArray())
	print("territory compute %d ms" % (Time.get_ticks_msec() - t1))
	_check(cells[int(centre.y / 8) * ceili(v.world.width / 8.0) + int(centre.x / 8)] == fi, "city's own cell is its faction's")
	city.owner = "synod"
	for i in 30:
		await get_tree().process_frame
	_check(rl.faction_counts[WorldNodes.OWNERS.find("synod")] > 0 and rl.faction_counts[fi] == 0, "owner change updates territory")
	city.owner = "freeholds"
	for i in 20:
		await get_tree().process_frame
	v.look_at_pixel(centre + Vector2(120, 0), 1300.0)
	await _shot("faction_view.png")
	data.dirty = false
	screen._nodes.data.dirty = false
	get_tree().quit()
