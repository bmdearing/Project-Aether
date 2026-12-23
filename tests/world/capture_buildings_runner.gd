extends Node
## Look check for building models in the walkable world. Run with F6 to walk
## round them: the house and the three Mine grades stand side by side.
## With a folder after "--" it saves screenshots there and quits; more
## arguments pick shots by the start of their names.

const DIR := "res://assets/models/doodads/buildings/"
const PLACES := {
	"house": {"type": "settlement", "sets": [["house_a"]], "gap": 0.0, "radius": 9.0},
	"mine": {"type": "holding", "kind": "mine", "sets": [["mine_1"], ["mine_1", "mine_2"], ["mine_1", "mine_2", "mine_3"]], "gap": 48.0, "radius": 22.0},
}
## name, place, set, camera and target relative to the model (x right, y up, z out of its front), hour (0..1)
const SHOTS := [
	["house_front", "house", 0, Vector3(-7.5, 2.6, 15.0), Vector3(0.4, 4.6, 0.0), 0.4],
	["house_side", "house", 0, Vector3(15.0, 5.5, 11.5), Vector3(0.5, 4.8, 0.0), 0.4],
	["house_street", "house", 0, Vector3(-1.0, 1.7, 8.6), Vector3(-2.6, 2.6, 3.0), 0.4],
	["house_dusk", "house", 0, Vector3(-9.5, 2.0, 13.0), Vector3(0.4, 4.6, 0.0), 0.738],
	["mine_grade1", "mine", 0, Vector3(6.0, 8.0, 29.0), Vector3(-5.0, 2.0, 1.0), 0.4],
	["mine_adit", "mine", 0, Vector3(-5.2, 1.8, 9.5), Vector3(-8.2, 2.1, 0.0), 0.4],
	["mine_grade2", "mine", 1, Vector3(-11.0, 7.0, 36.0), Vector3(1.0, 7.0, 0.0), 0.4],
	["mine_grade3", "mine", 2, Vector3(-9.0, 10.0, 45.0), Vector3(6.5, 8.0, 0.0), 0.4],
	["mine_silo", "mine", 2, Vector3(39.0, 9.0, 16.0), Vector3(11.0, 6.5, -5.0), 0.4],
	["mine_yard", "mine", 2, Vector3(-3.0, 1.8, 21.0), Vector3(6.0, 6.5, 0.0), 0.4],
	["mine_dusk", "mine", 2, Vector3(-15.0, 5.0, 38.0), Vector3(6.0, 8.0, 0.0), 0.738],
]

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
		await _go(_built["mine"][1], Vector3(-6.0, 0.0, 34.0), Vector3.ZERO)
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
			await _go(node, Vector3(0.0, 0.0, 34.0), Vector3.ZERO)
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

## Stands the player at `from` (model space), facing `to`.
func _go(node: Node3D, from: Vector3, to: Vector3) -> void:
	var at: Vector3 = node.get_meta("at")
	var p: Vector3 = at + node.basis * from
	await _w.warp_to_pixel(_w.world.to_pixel(p))
	var d: Vector3 = at + node.basis * to - p
	_w.player.rotation.y = atan2(-d.x, -d.z)
	_process(0.0)

## Finds the flattest dry site among the place's nodes and builds its sets there in a row.
func _build(place: String) -> void:
	var info: Dictionary = PLACES[place]
	var sets: Array = info.sets
	var best := INF
	var centre := Vector2.ZERO
	var yaw := 0.0
	for n in WorldNodes.load_file().nodes:
		if n.type != info.type or (info.has("kind") and n.get("kind", "") != info.kind):
			continue
		var site := Vector2(n.x, n.z) - _w.world.size_m() * 0.5
		for k in 8:
			var turn := TAU * k / 8.0
			var worst := 0.0
			for i in sets.size():
				var c: Vector2 = site + Vector2(cos(turn), -sin(turn)) * info.gap * (i - (sets.size() - 1) * 0.5)
				worst = maxf(worst, _slope(c, info.radius))
			if worst < best:
				best = worst
				centre = site
				yaw = turn
				info = info.duplicate()
				info["name"] = n.name
	print("%s at %s, ground varies %.1f m" % [place, info.get("name", "?"), best])
	var nodes: Array[Node3D] = []
	for i in sets.size():
		var c: Vector2 = centre + Vector2(cos(yaw), -sin(yaw)) * info.gap * (i - (sets.size() - 1) * 0.5)
		var root := Node3D.new()
		root.rotation.y = yaw
		root.set_meta("at", Vector3(c.x, _height(c, info.radius), c.y))
		for file: String in sets[i]:
			var model := (load(DIR + file + ".glb") as PackedScene).instantiate() as Node3D
			root.add_child(model)
			for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				mi.create_trimesh_collision()
		_w.add_child(root)
		nodes.append(root)
		_w.flora._clearings.append(Vector3(c.x, c.y, info.radius + 8.0))
	_built[place] = nodes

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
