extends Node
## Look check for building models in the walkable world. Run with F6 to walk
## round them: Page Up and Page Down go from one to the next. Every grade of a
## Holding stands on its own node, placed by the world as in the game.
## With a folder after "--" it saves screenshots there and quits; more
## arguments pick shots by the start of their names.

const DIR := "res://assets/models/doodads/buildings/"
const PLACES := {
	"house": {"type": "settlement", "sets": [["house_a"]], "radius": 9.0},
	"victorian": {"type": "settlement", "near": "Kettlewick", "sets": [["house_victorian"]], "radius": 9.0},
	"clay": {"type": "settlement", "near": "Seravento", "sets": [["house_clay"]], "radius": 9.0},
	"gothic": {"type": "settlement", "near": "Vyskaren", "sets": [["house_gothic"]], "radius": 9.0},
	"norse": {"type": "settlement", "near": "Ulfsten", "sets": [["house_norse"]], "radius": 9.0},
	"desert": {"type": "settlement", "near": "Imar", "sets": [["house_desert"]], "radius": 9.0},
	"stepped": {"type": "settlement", "near": "Tezca", "sets": [["house_stepped"]], "radius": 9.0},
	"island": {"type": "settlement", "near": "Ao", "sets": [["house_island"]], "radius": 9.0},
	"hellenic": {"type": "settlement", "near": "Athos", "sets": [["house_hellenic"]], "radius": 9.0},
	"mine": {"type": "holding", "kind": "mine", "sets": [["mine_1"], ["mine_1", "mine_2"], ["mine_1", "mine_2", "mine_3"]], "radius": 28.0},
	"quarry": {"type": "holding", "kind": "quarry", "sets": [["quarry_1"], ["quarry_1", "quarry_2"], ["quarry_1", "quarry_2", "quarry_3"]], "radius": 28.0},
	"lumber": {"type": "holding", "kind": "lumber_camp", "sets": [["lumber_1"], ["lumber_1", "lumber_2"], ["lumber_1", "lumber_2", "lumber_3"]], "radius": 28.0},
}
## name, place, set, camera and target relative to the model (x right, y up, z out of its front), hour (0..1)
const SHOTS := [
	["house_front", "house", 0, Vector3(-7.5, 2.6, 15.0), Vector3(0.4, 4.6, 0.0), 0.4],
	["house_side", "house", 0, Vector3(15.0, 5.5, 11.5), Vector3(0.5, 4.8, 0.0), 0.4],
	["house_street", "house", 0, Vector3(-1.0, 1.7, 8.6), Vector3(-2.6, 2.6, 3.0), 0.4],
	["house_dusk", "house", 0, Vector3(-9.5, 2.0, 13.0), Vector3(0.4, 4.6, 0.0), 0.738],
	["victorian_front", "victorian", 0, Vector3(-9.0, 2.6, 19.0), Vector3(0.4, 5, 0.0), 0.4],
	["victorian_side", "victorian", 0, Vector3(17.0, 7.0, 13.0), Vector3(0.5, 5, 0.0), 0.4],
	["victorian_dusk", "victorian", 0, Vector3(6.0, 1.9, 19.0), Vector3(0.0, 5, 0.0), 0.738],
	["clay_front", "clay", 0, Vector3(-9.0, 2.6, 19.0), Vector3(0.4, 5, 0.0), 0.4],
	["clay_side", "clay", 0, Vector3(17.0, 7.0, 13.0), Vector3(0.5, 5, 0.0), 0.4],
	["clay_dusk", "clay", 0, Vector3(6.0, 1.9, 19.0), Vector3(0.0, 5, 0.0), 0.738],
	["gothic_front", "gothic", 0, Vector3(-9.0, 2.6, 23.0), Vector3(0.4, 8.5, 0.0), 0.4],
	["gothic_side", "gothic", 0, Vector3(17.0, 7.0, 13.0), Vector3(0.5, 8.5, 0.0), 0.4],
	["gothic_dusk", "gothic", 0, Vector3(6.0, 1.9, 23.0), Vector3(0.0, 8.5, 0.0), 0.738],
	["norse_front", "norse", 0, Vector3(-9.0, 2.6, 19.0), Vector3(0.4, 5.5, 0.0), 0.4],
	["norse_side", "norse", 0, Vector3(17.0, 7.0, 13.0), Vector3(0.5, 5.5, 0.0), 0.4],
	["norse_dusk", "norse", 0, Vector3(6.0, 1.9, 19.0), Vector3(0.0, 5.5, 0.0), 0.738],
	["desert_front", "desert", 0, Vector3(-9.0, 2.6, 19.0), Vector3(0.4, 5, 0.0), 0.4],
	["desert_side", "desert", 0, Vector3(17.0, 7.0, 13.0), Vector3(0.5, 5, 0.0), 0.4],
	["desert_dusk", "desert", 0, Vector3(6.0, 1.9, 19.0), Vector3(0.0, 5, 0.0), 0.738],
	["stepped_front", "stepped", 0, Vector3(-9.0, 2.6, 19.0), Vector3(0.4, 5, 0.0), 0.4],
	["stepped_side", "stepped", 0, Vector3(17.0, 7.0, 13.0), Vector3(0.5, 5, 0.0), 0.4],
	["stepped_dusk", "stepped", 0, Vector3(6.0, 1.9, 19.0), Vector3(0.0, 5, 0.0), 0.738],
	["island_front", "island", 0, Vector3(-9.0, 2.6, 19.0), Vector3(0.4, 5, 0.0), 0.4],
	["island_side", "island", 0, Vector3(17.0, 7.0, 13.0), Vector3(0.5, 5, 0.0), 0.4],
	["island_dusk", "island", 0, Vector3(6.0, 1.9, 19.0), Vector3(0.0, 5, 0.0), 0.738],
	["hellenic_front", "hellenic", 0, Vector3(-9.0, 2.6, 19.0), Vector3(0.4, 5, 0.0), 0.4],
	["hellenic_side", "hellenic", 0, Vector3(17.0, 7.0, 13.0), Vector3(0.5, 5, 0.0), 0.4],
	["hellenic_dusk", "hellenic", 0, Vector3(6.0, 1.9, 19.0), Vector3(0.0, 5, 0.0), 0.738],
	["mine_grade1", "mine", 0, Vector3(6.0, 8.0, 29.0), Vector3(-5.0, 2.0, 1.0), 0.4],
	["mine_adit", "mine", 0, Vector3(-5.2, 1.8, 9.5), Vector3(-8.2, 2.1, 0.0), 0.4],
	["mine_grade2", "mine", 1, Vector3(-11.0, 7.0, 36.0), Vector3(1.0, 7.0, 0.0), 0.4],
	["mine_grade3", "mine", 2, Vector3(-9.0, 10.0, 45.0), Vector3(6.5, 8.0, 0.0), 0.4],
	["mine_silo", "mine", 2, Vector3(39.0, 9.0, 16.0), Vector3(11.0, 6.5, -5.0), 0.4],
	["mine_yard", "mine", 2, Vector3(-3.0, 1.8, 21.0), Vector3(6.0, 6.5, 0.0), 0.4],
	["quarry_grade1", "quarry", 0, Vector3(-9.0, 7.5, 30.0), Vector3(0.0, 3.5, 0.0), 0.4],
	["quarry_pit", "quarry", 0, Vector3(5.5, 1.8, 9.0), Vector3(-3.0, 4.0, -6.0), 0.4],
	["quarry_grade2", "quarry", 1, Vector3(-5.0, 8.0, 33.0), Vector3(4.0, 4.5, 0.0), 0.4],
	["quarry_saw", "quarry", 1, Vector3(3.0, 2.2, 24.0), Vector3(12.0, 3.2, 13.0), 0.4],
	["quarry_grade3", "quarry", 2, Vector3(3.0, 11.0, 38.0), Vector3(-2.0, 4.0, 0.0), 0.4],
	["quarry_crusher", "quarry", 2, Vector3(-7.0, 2.4, 14.5), Vector3(-16.0, 4.0, 7.5), 0.4],
	["quarry_dusk", "quarry", 2, Vector3(-3.0, 6.0, 36.0), Vector3(1.0, 5.0, 0.0), 0.738],
	["lumber_grade1", "lumber", 0, Vector3(0.0, 9.0, 36.0), Vector3(-3.0, 1.5, 6.0), 0.4],
	["lumber_cabin", "lumber", 0, Vector3(-6.0, 2.0, 25.0), Vector3(-13.5, 2.0, 14.0), 0.4],
	["lumber_grade2", "lumber", 1, Vector3(-3.0, 8.0, 32.0), Vector3(3.0, 4.0, 0.0), 0.4],
	["lumber_mill", "lumber", 1, Vector3(4.0, 1.9, 9.0), Vector3(6.0, 2.4, -2.0), 0.4],
	["lumber_grade3", "lumber", 2, Vector3(-6.0, 12.0, 38.0), Vector3(3.0, 5.0, 0.0), 0.4],
	["lumber_burner", "lumber", 2, Vector3(9.0, 2.2, 24.0), Vector3(17.5, 5.5, 6.0), 0.4],
	["lumber_kiln", "lumber", 2, Vector3(-10.0, 4.0, -9.5), Vector3(-2.0, 2.2, -16.0), 0.4],
	["lumber_dusk", "lumber", 2, Vector3(-7.0, 7.0, 36.0), Vector3(5.0, 6.0, 0.0), 0.738],
	["mine_dusk", "mine", 2, Vector3(-15.0, 5.0, 38.0), Vector3(6.0, 8.0, 0.0), 0.738],
]

const WALK_FROM := Vector3(0.0, 0.0, 28.0)

var _at := 0
var _built := {}      ## place -> Array of Node3D, each with its world position in meta "at"
@onready var _w := get_parent() as CampaignWorld

func _ready() -> void:
	call_deferred("_run")

func _process(_delta: float) -> void:
	for place in _built:
		for node: Node3D in _built[place]:
			node.position = (node.get_meta("at") as Vector3) - Vector3(_w.offset.x, 0.0, _w.offset.y)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.game_started = false
	_w.atmosphere.weather = 0
	for place in PLACES:
		_build(place)
	_w.flora.reset(_w.flora.net)
	if args.is_empty():
		_step(0)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 20000.0
	add_child(cam)
	var here := ""
	for shot: Array in SHOTS:
		if args.size() > 1 and not Array(args.slice(1)).any(func(a: String) -> bool: return (shot[0] as String).begins_with(a)):
			continue
		var node: Node3D = _built[shot[1]][shot[2]]
		var spot := "%s%d" % [shot[1], shot[2]]
		_w.atmosphere.time_of_day = shot[5]
		if spot != here:
			await _go(node, WALK_FROM, Vector3.ZERO)
			_w.player.visible = false
			_w.player.set_physics_process(false)
			here = spot
		cam.current = true
		cam.global_position = node.global_transform * (shot[3] as Vector3)
		var ground := _w.world.ground_at(cam.position.x + _w.offset.x, cam.position.z + _w.offset.y)
		cam.position.y = maxf(cam.position.y, ground + 1.6)
		cam.look_at(node.global_transform * (shot[4] as Vector3))
		await get_tree().create_timer(1.6).timeout
		for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(layer as CanvasLayer).offset.x = 1e5
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0].path_join(shot[0] + ".png"))
		print("saved %s, %d draw calls" % [shot[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		_step(1 if key.keycode == KEY_PAGEDOWN else -1)

func _step(by: int) -> void:
	var all: Array[Node3D] = []
	for place in PLACES:
		all.append_array(_built[place])
	_at = posmod(_at + by, all.size())
	await _go(all[_at], WALK_FROM, Vector3.ZERO)

## Stands the player at `from` (model space), facing `to`.
func _go(node: Node3D, from: Vector3, to: Vector3) -> void:
	var at: Vector3 = node.get_meta("at")
	var p: Vector3 = at + node.basis * from
	await _w.warp_to_pixel(_w.world.to_pixel(p))
	var d: Vector3 = at + node.basis * to - p
	_w.player.rotation.y = atan2(-d.x, -d.z)
	_process(0.0)

## One node per set: Holdings from the node that needed most levelling to the
## one that needed least, the house on the flattest settlement.
func _build(place: String) -> void:
	var info: Dictionary = PLACES[place]
	var sets: Array = info.sets
	var sites: Array = []
	for n in WorldNodes.load_file().nodes:
		if info.has("near") and n.name != info.near:
			continue
		if n.type != info.type or (info.has("kind") and n.get("kind", "") != info.kind):
			continue
		var c := Vector2(n.x, n.z) - _w.world.size_m() * 0.5
		if info.has("near"):
			c = _flattest(c, info.radius)
		var slope := _slope(c, info.radius)
		if slope < INF:
			sites.append([_raw_slope(c, info.radius), c, n.name, n.id])
	sites.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var nodes: Array[Node3D] = []
	for i in sets.size():
		var site: Array = sites[-1] if sets.size() == 1 else sites[roundi(i * (sites.size() - 1.0) / (sets.size() - 1.0))]
		var c: Vector2 = site[1]
		if info.type == "holding":
			var stands: Dictionary = _w.holdings.sites.filter(func(h: Dictionary) -> bool: return h.id == site[3])[0]
			NodeLedger.set_grade(site[3], i + 1)
			var spot := Node3D.new()
			spot.rotation.y = atan2(stands.dir.x, stands.dir.y)
			spot.set_meta("at", Vector3(c.x, _w.world.ground_at(c.x, c.y), c.y))
			_w.add_child(spot)
			nodes.append(spot)
			continue
		print("%s %d at %s, ground varied %.1f m, now %.2f m" % [place, i + 1, site[2], site[0], _slope(c, info.radius)])
		var root := Node3D.new()
		root.set_meta("at", Vector3(c.x, _height(c, info.radius), c.y))
		for file: String in sets[i]:
			var model := (load(DIR + file + ".glb") as PackedScene).instantiate() as Node3D
			root.add_child(model)
		_w.add_child(root)
		nodes.append(root)
		_w.flora._clearings.append(Vector3(c.x, c.y, info.radius + 4.0))
	_built[place] = nodes

## The flattest dry spot within 400 m of `c`.
func _flattest(c: Vector2, r: float) -> Vector2:
	var best := c
	var best_s := INF
	for ring in range(0, 401, 25):
		for a in 16:
			var p := c + Vector2.from_angle(TAU * a / 16.0) * ring
			var s := _slope(p, r)
			if s < best_s:
				best_s = s
				best = p
	return best

func _raw_slope(c: Vector2, r: float) -> float:
	var low := INF
	var high := -INF
	for a in 16:
		var p := c + Vector2.from_angle(TAU * a / 16.0) * r
		var g := _w.world.raw_ground_at(p.x, p.y)
		low = minf(low, g)
		high = maxf(high, g)
	return high - low

func _samples(c: Vector2, r: float) -> Array[float]:
	var out: Array[float] = []
	for a in 8:
		for f: float in [0.5, 1.0]:
			var p := c + Vector2.from_angle(TAU * a / 8.0) * r * f
			var g := _w.world.ground_at(p.x, p.y)
			out.append(g if g > _w.world.water_at(p.x, p.y) + 0.3 else 1e6)
	return out

func _slope(c: Vector2, r: float) -> float:
	var s := _samples(c, r)
	return INF if s.max() > 1e5 else s.max() - s.min()

## A little under the middle height: foundations hide the low side.
func _height(c: Vector2, r: float) -> float:
	var s := _samples(c, r)
	s.sort()
	return s[int(s.size() * 0.6)]
