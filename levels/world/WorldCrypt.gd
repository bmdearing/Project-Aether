class_name WorldCrypt
extends Node3D
## The crypt under a ruin: stairs, one room, tombs and the chest (WorldRuins).
## A two-leaved slab lies flush over the stairs, among old paving and under the
## grass; only its carved diamonds tell it apart. Heaving it aside (E, up close)
## builds what is below and cuts the ground open.
##
## Models from tools/blender/build_crypts.py share one origin, the middle of the
## stair opening; you go down towards -Z. The world's ground is cut at the opening
## (hole()), but its walkable mesh drops away in cliffs there, so anyone inside
## stops touching it and stands on the crypt and on ground laid here instead.

## The slab is moving and the crypt stands.
signal opened

const DIR := "res://assets/models/doodads/sites/"
const ROCKS := "res://assets/models/doodads/rocks/"
## In the country's own stone (RockTint).
const STONES := ["stair_kerb", "stair_leaf"]
const GRIND := preload("res://assets/sfx/aurelia/quake_rumble.ogg")
## How near the middle of the slab you must stand, how far a leaf slides, and how long it takes.
const REACH := 2.0
const SLIDE := 1.62
const SLIDE_TIME := 1.7
const MODELS := ["crypt_stairs", "crypt_vault", "crypt_gallery", "crypt_tomb", "crypt_tomb_open"]
## The opening's half width and half length, and the kerb round it.
const OPEN := Vector2(1.2, 2.4)
const KERB := 0.6
const TOP := 0.0
const FLOOR := -5.4
const FOOT := 6.0
const STEP := 0.33
const ROOM := 6.6
## Half width, length, where the steps to the chest begin and how wide they are,
##  highest point of the vault, chest's place and height, tombs (x, z, turn).
const ROOMS := {
	"crypt_vault": {"half": 4.2, "long": 8.0, "steps": Vector2(-12.3, 3.8), "crown": -2.0, "chest": Vector2(0.0, -13.5), "step": 0.34,
		"tombs": [Vector3(-3.3, -10.3, 0.0), Vector3(3.3, -10.3, 0.0), Vector3(-3.3, -13.2, 0.0), Vector3(3.3, -9.3, 0.0), Vector3(-3.3, -8.7, 0.0)]},
	"crypt_gallery": {"half": 2.0, "long": 11.0, "steps": Vector2(-15.6, 3.2), "crown": -2.2, "chest": Vector2(0.0, -16.7), "step": 0.34, "tombs": []},
}
## Ground laid round the opening, metres past it.
const LAID := 3.0

var host: CampaignWorld
var room := ""
var _inside: Array[PhysicsBody3D] = []
var _hole := {}
var _scenes := {}
var _seed := 0
var _leaves: Array[Node3D] = []
var _prompt: Label3D
var _near := false
var is_open := false

## Whether the country suits a crypt whose opening is at `at` (world metres).
static func fits(world: WorldData, at: Vector2, turn: float, room_name: String) -> bool:
	var front := front_height(world, at, turn)
	for c: Vector2 in [Vector2(-1.8, -3.0), Vector2(1.8, -3.0), Vector2(-1.8, 0.0), Vector2(1.8, 0.0), Vector2(-1.8, 3.0), Vector2(1.8, 3.0), Vector2(0.0, 4.5)]:
		var p := at + WorldSetPieces.turned(c, turn)
		if absf(world.ground_at(p.x, p.y) - front) > 0.25:
			return false
	var r: Dictionary = ROOMS[room_name]
	for i in 6:
		for side: float in [-1.0, 0.0, 1.0]:
			var p := at + WorldSetPieces.turned(Vector2(side * (r.half + 0.8), -4.0 - (ROOM - 4.0 + r.long + 0.6) * i / 5.0), turn)
			if world.ground_at(p.x, p.y) < front + r.crown + 0.5:
				return false
	return true

static func front_height(world: WorldData, at: Vector2, turn: float) -> float:
	var p := at + WorldSetPieces.turned(Vector2(0.0, OPEN.y + KERB), turn)
	return world.ground_at(p.x, p.y)

static func path_of(model: String) -> String:
	return (ROCKS if model in STONES else DIR) + model + ".glb"

## Lays the slab. `scenes`: model name -> PackedScene; `style`: the ground's. Call
## once in the tree, placed and turned.
func lay(world_host: CampaignWorld, room_name: String, from: int, scenes: Dictionary, style: MapTileset) -> void:
	host = world_host
	room = room_name
	_seed = from
	_scenes = scenes
	for i in 3:
		var stone := (scenes["stair_leaf" if i < 2 else "stair_kerb"] as PackedScene).instantiate() as Node3D
		add_child(stone)
		stone.rotation.y = PI * (i % 2)
		RockTint.apply(stone, style)
		if i < 2:
			_leaves.append(stone)
	_prompt = Label3D.new()
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 40
	_prompt.outline_size = 8
	_prompt.position.y = 1.0
	_prompt.text = "Press E to heave the slab aside"
	_prompt.visible = false
	add_child(_prompt)

func _physics_process(_delta: float) -> void:
	if is_open or host == null or host.player == null:
		return
	var off := to_local(host.player.global_position)
	var near := Vector2(off.x, off.z).length() < REACH and absf(off.y) < 2.0
	if near != _near:
		_near = near
		if near:
			GameSettings.refresh_interact_prompt(_prompt)
		_prompt.visible = near

func _unhandled_input(event: InputEvent) -> void:
	if _near and not is_open and event.is_action_pressed("interact") and not AetherStyle.menu_open(get_tree()):
		get_viewport().set_input_as_handled()
		open()

## `quietly`: found open, as you left it.
func open(quietly := false) -> void:
	if is_open:
		return
	is_open = true
	_prompt.visible = false
	_build()
	for i in 2:
		var aside := Vector3((1.0 if i == 0 else -1.0) * SLIDE, 0.05, 0.0)
		if quietly:
			_leaves[i].position = aside
		else:
			var slide := create_tween()
			slide.tween_property(_leaves[i], "position:y", 0.05, 0.25)
			slide.tween_property(_leaves[i], "position:x", aside.x, SLIDE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if not quietly:
		AudioManager.play_at(GRIND, global_position, -4.0, 1.25)
		_dust()
	opened.emit()

func _dust() -> void:
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.explosiveness = 0.35
	dust.amount = 46
	dust.lifetime = 1.8
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(OPEN.x + 0.4, 0.05, OPEN.y)
	dust.direction = Vector3.UP
	dust.spread = 50.0
	dust.gravity = Vector3(0.0, -0.3, 0.0)
	dust.initial_velocity_min = 0.3
	dust.initial_velocity_max = 0.9
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.5
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.62, 0.57, 0.5, 0.0), Color(0.62, 0.57, 0.5, 0.3), Color(0.62, 0.57, 0.5, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	dust.color_ramp = fade
	var puff := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	mat.albedo_texture = soft
	puff.material = mat
	dust.mesh = puff
	add_child(dust)
	dust.emitting = true
	dust.finished.connect(dust.queue_free)

func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_put(_scenes["crypt_stairs"], Vector3.ZERO, 0.0)
	_put(_scenes[room], Vector3.ZERO, 0.0)
	for t: Vector3 in ROOMS[room].tombs.slice(0, 3 if rng.randf() < 0.5 else 4):
		if rng.randf() < 0.85:
			_put(_scenes["crypt_tomb_open" if rng.randf() < 0.35 else "crypt_tomb"], Vector3(t.x, FLOOR, t.y), t.z + (180.0 if t.x > 0.0 else 0.0))
	var world_at := Vector3(host.offset.x, 0.0, host.offset.y)
	_hole = {"a": to_global(Vector3(0.0, 0.0, OPEN.y - 1.1)) + world_at, "b": to_global(Vector3(0.0, 0.0, 1.1 - OPEN.y)) + world_at, "r": 1.8, "fa": -1000.0, "fb": -1000.0}
	_lay_ground()
	_lay_ramp(Vector3(0.0, TOP, OPEN.y - STEP), Vector3(0.0, FLOOR, -FOOT - STEP), OPEN.x * 2.0)
	var steps: Vector2 = ROOMS[room].steps
	_lay_ramp(Vector3(0.0, FLOOR + ROOMS[room].step, steps.x - 0.4), Vector3(0.0, FLOOR, steps.x + 0.35), steps.y - 0.7)
	_watch()

func _put(scene: PackedScene, at: Vector3, turn: float) -> void:
	var model := scene.instantiate() as Node3D
	add_child(model)
	model.position = at
	model.rotation.y = deg_to_rad(turn)
	for g: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func chest_spot() -> Vector3:
	var r: Dictionary = ROOMS[room]
	return Vector3(r.chest.x, FLOOR + r.step, r.chest.y)

## The country round the opening, for those who no longer touch the world's.
func _lay_ground() -> void:
	var faces := PackedVector3Array()
	var step := 0.6
	var nx := roundi((OPEN.x + LAID) / step)
	var nz := roundi((OPEN.y + LAID) / step)
	for i in range(-nx, nx):
		for j in range(-nz, nz):
			if absf(i + 0.5) * step < OPEN.x and absf(j + 0.5) * step < OPEN.y:
				continue
			var a := _on_ground(i * step, j * step)
			var b := _on_ground((i + 1) * step, j * step)
			var c := _on_ground((i + 1) * step, (j + 1) * step)
			var d := _on_ground(i * step, (j + 1) * step)
			faces.append_array([a, b, c, a, c, d])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	_solid(shape, Transform3D.IDENTITY)

func _on_ground(x: float, z: float) -> Vector3:
	var p := to_global(Vector3(x, 0.0, z))
	return Vector3(x, host.world.ground_at(p.x + host.offset.x, p.z + host.offset.y) - global_position.y, z)

## A ramp from a down to b along the edges of steps, which nobody can climb otherwise.
func _lay_ramp(a: Vector3, b: Vector3, wide: float) -> void:
	var along := (b - a).normalized()
	var right := along.cross(Vector3.UP).normalized()
	var up := right.cross(along).normalized()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, 0.3, a.distance_to(b))
	_solid(box, Transform3D(Basis(right, up, -along), (a + b) * 0.5 - up * 0.15))

func _solid(shape: Shape3D, at: Transform3D) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = at
	body.add_child(cs)
	add_child(body)

func _watch() -> void:
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 0xFFFFFFFF
	area.monitorable = false
	for part: AABB in _parts():
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part.size
		cs.shape = box
		cs.position = part.get_center()
		area.add_child(cs)
	add_child(area)
	area.body_entered.connect(_on_entered)
	area.body_exited.connect(_on_left)

## Stairs and room, in local metres.
func _parts() -> Array[AABB]:
	var r: Dictionary = ROOMS[room]
	return [AABB(Vector3(-OPEN.x - 0.2, FLOOR - 1.0, -ROOM), Vector3(OPEN.x * 2.0 + 0.4, 1.6 - FLOOR, ROOM + OPEN.y + 0.4)),
		AABB(Vector3(-r.half - 0.3, FLOOR - 1.0, -ROOM - r.long - 0.3), Vector3(r.half * 2.0 + 0.6, r.crown - FLOOR + 1.2, r.long + 0.4))]

func _on_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		(body as CharacterBody3D).add_collision_exception_with(host.collision)
		_inside.append(body)

func _on_left(body: Node3D) -> void:
	if body is CharacterBody3D and body in _inside:
		(body as CharacterBody3D).remove_collision_exception_with(host.collision)
		_inside.erase(body)

func _exit_tree() -> void:
	for body in _inside:
		if is_instance_valid(body) and is_instance_valid(host.collision):
			body.remove_collision_exception_with(host.collision)
	_inside.clear()

## Whether a point in the scene is under the ground in here (or on the stairs).
func contains(p: Vector3) -> bool:
	if not is_open:
		return false
	var q := to_local(p)
	return _parts().any(func(part: AABB) -> bool: return part.has_point(q))

## The ground cut away at the opening, as CaveSystem.hole() gives it (world metres).
func hole() -> Dictionary:
	return _hole.duplicate()
