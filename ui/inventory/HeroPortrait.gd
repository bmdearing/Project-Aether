extends SubViewportContainer
class_name HeroPortrait
## The figure in the middle of the Hero panel (GW2 style): a 3D model in its
## own world, lit from the front, turning slowly. Drag to turn it.
## The player has no body model yet, so MODEL stands in.

const MODEL := "res://assets/models/characters/facet_knight.glb"
const TURN_SPEED := 0.25
const FRAME_HEIGHT := 2.05

var _viewport: SubViewport
var _pivot: Node3D
var _dragging := false

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0, 1.05, 4.6)
	camera.look_at_from_position(camera.position, Vector3(0, 0.98, 0))
	_viewport.add_child(camera)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 25, 0)
	key.light_energy = 1.3
	_viewport.add_child(key)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.55, 0.48)
	env.environment.ambient_light_energy = 0.7
	_viewport.add_child(env)

func _ready() -> void:
	var scene := load(MODEL) as PackedScene
	if scene == null:
		return
	var model := scene.instantiate() as Node3D
	_pivot.add_child(model)
	_fit(model)
	var anim := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		for name in anim.get_animation_list():
			if String(name).to_lower().contains("idle"):
				anim.play(name)
				break

## Scales the model to FRAME_HEIGHT tall, feet at the origin.
func _fit(model: Node3D) -> void:
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var m := mesh as MeshInstance3D
		var b := m.global_transform * m.get_aabb() if m.is_inside_tree() else m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.size.y <= 0.0:
		return
	var s := FRAME_HEIGHT / box.size.y
	model.scale = Vector3.ONE * s
	model.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)

func _process(delta: float) -> void:
	if is_visible_in_tree() and not _dragging:
		_pivot.rotation.y += TURN_SPEED * delta

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_pivot.rotation.y += event.relative.x * 0.01
		accept_event()

## The dim niche drawn behind the figure; place it under the portrait.
class Niche extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.03, 0.032, 0.035, 0.9))
		var c := Vector2(r.size.x * 0.5, r.size.y * 0.42)
		for i in 10:
			var t := float(i) / 9.0
			draw_circle(c, r.size.x * 0.48 * (1.0 - t * 0.85), Color(Color(0.08, 0.085, 0.09).lerp(Color(0.42, 0.28, 0.1), t), 0.35))
		TerminalStyle.stepped(self, r, 10.0, Color(TerminalStyle.STEEL_EDGE, 0.8), 1.0)
		draw_line(Vector2(r.size.x * 0.2, r.size.y * 0.93), Vector2(r.size.x * 0.8, r.size.y * 0.93), Color(TerminalStyle.AMBER, 0.35), 2.0)
