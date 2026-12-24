extends Node
## Look check and cost of the open world's grass (WorldGrass), one spot per ground
## layer, away from roads. Windowed; saves to the folder after "--", and more
## arguments pick ground layers by name ("plains"). Prints GPU time with and
## without the grass, unless "untimed" is among them.

const EYE := 1.7
const LAYERS := ["plains", "hills", "valley", "aspen", "tundra", "taiga", "scrub", "savannah", "mesa", "jungle", "bayou", "beach"]

var _out := "user://"
var _w: CampaignWorld

func _ready() -> void:
	call_deferred("_run")

func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(_out.path_join(file))

## Average GPU and CPU milliseconds of the main view.
func _cost() -> Vector2:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await _settle(8)
	var sum := Vector2.ZERO
	for i in 40:
		await get_tree().process_frame
		sum += Vector2(RenderingServer.viewport_get_measured_render_time_gpu(rid), RenderingServer.viewport_get_measured_render_time_cpu(rid))
	return sum / 40.0

## The open, gentle, snow-free spot of a ground layer nearest the start.
func _spot(layer: int) -> Vector2:
	var data := _w.world
	var start := Vector2(data.start_pixel)
	var best := INF
	var out := Vector2.INF
	for y in range(20, data.height - 20, 6):
		for x in range(20, data.width - 20, 6):
			var d := Vector2(x, y).distance_to(start)
			if d >= best or roundi(data.surface.get_pixel(x, y).r * 255.0) != layer or data.surface.get_pixel(x, y).g > 0.15:
				continue
			var same := true
			for o: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
				same = same and roundi(data.surface.get_pixel(x + o.x, y + o.y).r * 255.0) == layer
			var p := data.from_pixel(Vector2(x + 0.5, y + 0.5))
			var g := data.ground_at(p.x, p.z)
			if not same or g < 2.0 or data.water_at(p.x, p.z) > g - 0.5 or _w.flora.net.distance_at(p.x, p.z) < 12.0:
				continue
			if absf(data.ground_at(p.x + 20.0, p.z) - g) + absf(data.ground_at(p.x, p.z + 20.0) - g) > 9.0:
				continue
			best = d
			out = Vector2(p.x, p.z)
	return out

## The dry spot by a river nearest the start.
func _bank() -> Vector2:
	var data := _w.world
	var at := Vector2(data.start_pixel)
	for ring in range(1, 200):
		for i in ring * 8:
			var p := data.from_pixel(at + Vector2.from_angle(TAU * i / (ring * 8.0)) * ring)
			var level := data.water_at(p.x, p.z)
			if level < 1.0 or absf(data.ground_at(p.x, p.z) - level + 0.3) > 0.4:
				continue
			return Vector2(p.x, p.z)
	return Vector2.INF

## name -> [spot, way to look]: where grass has to stop.
func _places() -> Dictionary:
	var net := _w.flora.net
	var start := _w.world.from_pixel(Vector2(_w.world.start_pixel))
	var road: Vector4 = net.segments[0]
	for s in net.segments:
		if Vector2(s.x - start.x, s.y - start.z).length() < Vector2(road.x - start.x, road.y - start.z).length() and _w.world.town_at(s.x, s.y) == null:
			road = s
	var out := {"road": [Vector2(road.x, road.y), Vector2(road.z, road.w)], "bank": [_bank(), Vector2(1, 0)]}
	if not _w.world.towns.is_empty():
		var town: TownGround = _w.world.town_of(WorldTowns.PORTAL_TOWN)
		for m in range(0, 600, 4):
			var p := town.centre + Vector2(m, 0)
			if town.paved(p.x - town.origin.x, p.y - town.origin.y) < -8.5:
				out["town"] = [p, Vector2(-1, 0)]
				break
	var site: Vector2 = _w.holdings.sites[0].at
	out["yard"] = [site + Vector2(44, 0), Vector2(-1, 0)]
	var sites := WorldQuestSites.load_sites()
	var camp := Vector2(float(sites[0].x), float(sites[0].z)) - _w.world.size_m() * 0.5
	out["camp"] = [camp + Vector2(20, 0), Vector2(-1, 0)]
	return out

func _look(at: Vector2, yaw: float, pitch: float, lift: float) -> void:
	await _w.warp_to_pixel(_w.world.to_pixel(Vector3(at.x, 0.0, at.y)))
	var now := _w.player_world_position()
	_w.player.set_physics_process(false)
	_w.player.velocity = Vector3.ZERO
	_w.player.global_position += Vector3(at.x - now.x, 0.0, at.y - now.z)
	_w.player.global_position.y = _w.world.ground_at(at.x, at.y) + lift
	_w.player.rotation.y = yaw
	_w.player.head.rotation.x = pitch
	await get_tree().create_timer(1.2).timeout

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	var pick := args.slice(1)
	var timed := not "untimed" in pick   # two runs at once would skew the times
	pick.erase("untimed")
	GameState.game_started = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_w = get_parent() as CampaignWorld
	_w.atmosphere.time_of_day = 0.4
	_w.atmosphere.weather = 0
	for layer: CanvasLayer in _w.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	await _settle(20)
	var keys: Array = JSON.parse_string(FileAccess.get_file_as_string(WorldData.DIR + "world.json"))["layer_keys"]
	for key: String in LAYERS:
		if not pick.is_empty() and not key in pick:
			continue
		var at := _spot(keys.find(key))
		if at == Vector2.INF:
			print(key, ": no spot")
			continue
		await _look(at, 0.6, -0.12, 0.1)
		var grass: Node3D = _w.get(&"grass")
		var line := "%s:" % key
		if grass and timed:
			grass.visible = false
			line += " without %s ms," % (await _cost())
			grass.visible = true
		if timed:
			line += " with %s ms (GPU, CPU), %.2f M tris" % [await _cost(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]
			print(line)
		await _shot("g_%s.png" % key)
		_w.player.head.rotation.x = -0.75
		await _settle(10)
		await _shot("g_%s_down.png" % key)
	var places := _places()
	for key: String in places:
		if not pick.is_empty() and not key in pick:
			continue
		var way: Vector2 = places[key][1]
		await _look(places[key][0], atan2(-way.x, -way.y), -0.25, 1.0)
		await _shot("p_%s.png" % key)
		if key == "road":
			# The very frame a tile is crossed, before anything can catch up.
			var step := way.normalized() * 24.0
			var p := _w.player.global_position + Vector3(step.x, 0.0, step.y)
			p.y = _w.world.ground_at(p.x + _w.offset.x, p.z + _w.offset.y) + 1.0
			_w.player.global_position = p
			_w.clipmap.follow(p)
			_w.grass.follow(p)
			await _shot("p_cross_0.png")
			await _settle(10)
			await _shot("p_cross_1.png")
	get_tree().quit()
