extends Area3D
class_name Portal
## Walk-in portal. In a map it leads to the Hub (GeneratedMap saves the map
## first); in the Hub it leads back into the saved map. TOWN and NEXUS are the
## standing pair between the Hub and Trevinstir's courtyard. Built in code.

signal taken

enum Destination { HUB, MAP, TOWN, NEXUS }

const RADIUS := 1.1
const HEIGHT := 2.4
## Ignores the player briefly after appearing, so one spawned on top of
## them doesn't fire instantly. Once armed it checks for the player every
## physics frame, not only on entry: body_entered never fires for a player
## who walked in during the delay, so those portals used to do nothing
## until you stepped out and back in.
const ARM_DELAY := 0.6
const COLOR_TO_HUB := Color(0.35, 0.65, 1.0)
const COLOR_TO_MAP := Color(1.0, 0.55, 0.25)
const COLOR_TO_TOWN := Color(0.45, 0.9, 0.55)
const LABELS := {Destination.HUB: "Portal to Hub", Destination.MAP: "Portal to Map",
	Destination.TOWN: "Trevinstir", Destination.NEXUS: "The Memory Nexus"}
const COLORS := {Destination.HUB: COLOR_TO_HUB, Destination.MAP: COLOR_TO_MAP,
	Destination.TOWN: COLOR_TO_TOWN, Destination.NEXUS: COLOR_TO_HUB}
## You step out of a standing portal this far in front of it (its +Z side).
const STEP_OUT := 3.0
const RIM_SHADER := preload("res://shaders/portal_rim.gdshader")
const SURFACE_SHADER := preload("res://shaders/portal_surface.gdshader")

@export var destination: Destination = Destination.HUB

var _armed := false
var _used := false

func _ready() -> void:
	monitoring = true
	add_to_group("portal")
	monitorable = false
	var color: Color = COLORS[destination]

	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = HEIGHT
	shape.shape = cylinder
	shape.position.y = HEIGHT / 2.0
	add_child(shape)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = RADIUS * 0.8
	torus.outer_radius = RADIUS
	ring.mesh = torus
	ring.rotation_degrees.x = 90.0
	ring.position.y = HEIGHT / 2.0
	ring.scale = Vector3(1.0, 1.0, HEIGHT / (RADIUS * 2.0))
	var rim := ShaderMaterial.new()
	rim.shader = RIM_SHADER
	rim.set_shader_parameter("color", color)
	ring.material_override = rim
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	# The swirling face inside the ring.
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(RADIUS * 0.8 * 2.0, HEIGHT * 0.8)
	face.mesh = quad
	var swirl := ShaderMaterial.new()
	swirl.shader = SURFACE_SHADER
	swirl.set_shader_parameter("color", color)
	face.material_override = swirl
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.position.y = HEIGHT / 2.0
	add_child(face)

	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 4.0
	light.position.y = HEIGHT / 2.0
	light.distance_fade_enabled = true
	add_child(light)

	var label := Label3D.new()
	label.text = LABELS[destination]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 42
	label.outline_size = 8
	label.position.y = HEIGHT + 0.4
	add_child(label)

	get_tree().create_timer(ARM_DELAY).timeout.connect(func(): _armed = true)

func _physics_process(_delta: float) -> void:
	if not _armed or _used:
		return
	for body in get_overlapping_bodies():
		if body is Player:
			take()
			return

## Leaves through this portal. Callable directly (tests, menu shortcuts).
func take() -> void:
	if _used:
		return
	_used = true
	taken.emit()
	if destination == Destination.MAP:
		GameState.returning_through_portal = true
		SaveManager.save_game()
		get_tree().paused = false
		LoadingScreen.change_scene(GameState.MAP_SCENE)
	elif destination == Destination.TOWN or destination == Destination.NEXUS:
		SaveManager.save_game()
		GameState.through_town_portal = true
		get_tree().paused = false
		LoadingScreen.change_scene(GameState.WORLD_SCENE if destination == Destination.TOWN else GameState.HUB_SCENE)
