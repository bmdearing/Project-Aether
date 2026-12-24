extends Node
## Windowed look check of a town: saves views of Trevinstir to the folder after "--"
## and prints draw calls, triangles and frame time for each.
##   ... tests/world/capture_town.tscn -- <folder> [name part to keep] [hour 0-1]

## name, metres from the courtyard's centre (x, z), metres over the ground, what to look at, and its height over its ground.
const VIEWS := [
	["01_arrive", Vector2(0, 19), 1.7, Vector2(-9, -30), 7.0],
	["02_courtyard", Vector2(21, 24), 6.0, Vector2(-14, -16), 4.0],
	["03_hall", Vector2(6, 5), 1.7, Vector2(-32, -18), 12.0],
	["04_above", Vector2(130, 150), 110.0, Vector2(0, -10), 0.0],
	["05_whole", Vector2(420, 330), 260.0, Vector2(40, 0), 0.0],
	["06_nw_street", Vector2(-30, -42), 1.7, Vector2(-64, -85), 3.0],
	["07_north_street", Vector2(12, -45), 1.7, Vector2(39, -103), 3.0],
	["08_east_street", Vector2(66, -28), 1.7, Vector2(150, -58), 3.0],
	["09_harbour_street", Vector2(90, 46), 1.7, Vector2(225, 118), 2.0],
	["10_south_street", Vector2(14, 76), 1.7, Vector2(26, 184), 3.0],
	["11_west_hill", Vector2(-50, -4), 1.7, Vector2(-158, -24), 4.0],
	["12_harbour", Vector2(232, 218), 1.7, Vector2(330, 165), 3.0],
	["13_harbour_sea", Vector2(470, 470), 26.0, Vector2(330, 200), 4.0],
	["13b_mole", Vector2(262, 304), 1.7, Vector2(340, 250), 5.0],
	["13c_wharf", Vector2(360, 226), 1.7, Vector2(392, 320), 6.0],
	["13d_pier", Vector2(303, 235), 3.7, Vector2(380, 270), 5.0],
	["13e_docks_above", Vector2(250, 420), 90.0, Vector2(380, 230), 0.0],
	["13f_lighthouse", Vector2(330, 384), 1.7, Vector2(392, 416), 10.0],
	["13h_cranes", Vector2(300, 176), 5.0, Vector2(345, 158), 1.0],
	["13i_warehouses", Vector2(262, 200), 3.0, Vector2(300, 150), 3.0],
	["30_rust_gate", Vector2(676, 206), 1.7, Vector2(712, 203), 5.5],
	["31_rust_floor", Vector2(738, 176), 1.7, Vector2(716, 130), 5.0],
	["32_rust_shed", Vector2(730, 126), 1.7, Vector2(714, 100), 4.0],
	["33_rust_loop", Vector2(757, 172), 1.7, Vector2(757, 110), 3.0],
	["34_rust_road", Vector2(756, 300), 1.7, Vector2(785, 390), 2.0],
	["35_rust_beach", Vector2(708, 298), 1.7, Vector2(684, 324), 3.0],
	["36_rust_above", Vector2(672, 300), 60.0, Vector2(735, 160), 0.0],
	["37_rust_sea", Vector2(660, 318), 2.5, Vector2(688, 322), 3.0],
	["38_rust_heap", Vector2(742, 160), 1.7, Vector2(714, 146), 5.0],
	["39_rust_crane", Vector2(716, 124), 1.7, Vector2(733, 143), 7.0],
	["40_pave_centre", Vector2(0, 26), 1.7, Vector2(6, 12), 0.0],
	["41_pave_ring", Vector2(82, -76), 1.7, Vector2(66, -92), 0.0],
	["42_pave_brick", Vector2(-386, -150), 1.7, Vector2(-388, -120), 0.0],
	["43_pave_cobble", Vector2(-300, 384), 1.7, Vector2(-280, 384), 0.0],
	["44_pave_mill", Vector2(488, 60), 1.7, Vector2(488, 80), 0.0],
	["45_pave_dock", Vector2(300, 170), 1.7, Vector2(330, 156), 0.0],
	["46_pave_street", Vector2(20, 130), 1.7, Vector2(24, 150), 0.0],
	["47_pave_join", Vector2(-300, -24), 1.7, Vector2(-314, -12), 0.0],
	["13g_east_quay", Vector2(452, 190), 1.7, Vector2(480, 330), 5.0],
	["14_ring", Vector2(178, 92), 1.7, Vector2(200, 20), 3.0],
	["15_ridge", Vector2(-140, 0), 14.0, Vector2(10, 0), 2.0],
	["16_back_yards", Vector2(60, 85), 9.0, Vector2(20, 100), 1.0],
	["17_fountain", Vector2(9, 11), 1.8, Vector2(0, 0), 2.5],
	["19_west_street", Vector2(-300, -24), 1.7, Vector2(-460, -16), 3.0],
	["19b_west_edge", Vector2(-640, 90), 45.0, Vector2(-440, -20), 0.0],
	["19c_west_end", Vector2(-440, -17), 1.7, Vector2(-490, -17), 1.0],
	["50_farm_above", Vector2(-500, 230), 110.0, Vector2(-660, 40), 0.0],
	["51_farm_track", Vector2(-548, -18), 1.7, Vector2(-660, -17), 2.0],
	["52_farm_yard", Vector2(-674, 20), 1.7, Vector2(-716, 30), 3.0],
	["53_farm_gardens", Vector2(-532, -18), 1.7, Vector2(-505, -100), 2.0],
	["54_farm_south", Vector2(-655, 90), 1.7, Vector2(-615, 250), 1.0],
	["55_farm_cabbage", Vector2(-600, 74), 1.7, Vector2(-590, 104), 0.3],
	["56_farm_scrub", Vector2(-742, -17), 1.7, Vector2(-830, -50), 1.0],
	["57_farm_home", Vector2(-800, -28), 1.7, Vector2(-600, -17), 6.0],
	["58_farm_from_street", Vector2(-450, -17), 1.7, Vector2(-560, -17), 2.0],
	["20_south_shore", Vector2(-226, 352), 1.7, Vector2(-226, 440), 3.0],
	["21_foundry", Vector2(560, 90), 1.7, Vector2(560, 200), 3.0],
	["22_lakeside", Vector2(230, -292), 1.7, Vector2(330, -300), 3.0],
	["23_all_east", Vector2(1000, 500), 420.0, Vector2(0, 0), 0.0],
	["24_all_west", Vector2(-1000, 500), 420.0, Vector2(0, 60), 0.0],
	["25_from_road", Vector2(-420, -350), 1.7, Vector2(-250, -200), 3.0],
	["18_far", Vector2(700, -150), 30.0, Vector2(100, 0), 10.0],
]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	w.atmosphere.time_of_day = float(args[2]) if args.size() > 2 else 0.4
	w.atmosphere.weather = 0
	for i in 5:
		await get_tree().process_frame
	var town: TownGround = w.world.town_of(WorldTowns.PORTAL_TOWN)
	await w.warp_to_pixel(w.world.to_pixel(Vector3(town.centre.x, 0.0, town.centre.y)))
	print("arrived ", w.player_world_position() - Vector3(town.centre.x, 0.0, town.centre.y))
	w.player.set_physics_process(false)
	var t0 := Time.get_ticks_msec()
	while not w.towns.built(town.id) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	print("built in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for h in w.find_children("*", "CanvasLayer", true, false) + w.find_children("*", "Control", true, false):
		if not h.get_viewport() is SubViewport:     # the grass is drawn from one
			h.visible = false
	for vm in w.player.find_children("*", "VisualInstance3D", true, false):
		if not vm is Light3D:
			(vm as Node3D).visible = false
	for v: Array in VIEWS:
		if args.size() > 1 and not str(v[0]).contains(args[1]):
			continue
		var from := _at(w, town, v[1], v[2])
		var to := _at(w, town, v[3], v[4])
		var here := w.player_world_position()
		w.player.global_position += from - here - Vector3(0, w.player.head.position.y, 0)
		var d := to - from
		w.player.rotation.y = atan2(-d.x, -d.z)
		w.player.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
		for i in 40:
			await get_tree().process_frame
		var t := Time.get_ticks_usec()
		for i in 30:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t) / 30000.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0].path_join(v[0] + ".png"))
		print("%s: %.1f ms, %d draws, %.2f M tris" % [v[0], ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	get_tree().quit()

func _at(w: CampaignWorld, town: TownGround, p: Vector2, up: float) -> Vector3:
	var x := town.centre.x + p.x
	var z := town.centre.y + p.y
	return Vector3(x, maxf(w.world.ground_at(x, z), 0.0) + up, z)
