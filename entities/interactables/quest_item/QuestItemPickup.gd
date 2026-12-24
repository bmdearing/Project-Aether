class_name QuestItemPickup
extends Node3D
## A quest item lying where it fell, ticking softly and glowing until you pick
## it up (E). Stands at QuestItems.spot_of(id) and drops onto the floor there.

const REACH := 1.9
const TICK_EVERY := 1.0
const TICK := preload("res://assets/sfx/ui/tick.ogg")
const COLOR := Color(0.45, 0.8, 1.0)

var id: StringName
var _near := false
var _taken := false
var _tick := 0.0
var _model: Node3D
var _light: OmniLight3D
var _prompt: Label3D

static func make(item: StringName) -> QuestItemPickup:
	var p := QuestItemPickup.new()
	p.id = item
	var spot := QuestItems.spot_of(item)
	p.position = Vector3(spot.x, 0.0, spot.y)
	return p

func _ready() -> void:
	add_to_group("quest_item_pickup")
	_model = (load(QuestItems.ALL[id]["model"]) as PackedScene).instantiate() as Node3D
	var body := _model.get_node_or_null("Solid")
	if body:
		_model.remove_child(body)
		body.free()
	# Leaning on its rim, as it landed.
	_model.position.y = 0.17
	_model.rotation = Vector3(0.36, 0.8, 0.0)
	add_child(_model)
	_light = OmniLight3D.new()
	_light.light_color = COLOR
	_light.omni_range = 3.2
	_light.position.y = 0.7
	_light.shadow_enabled = false
	add_child(_light)
	var motes := SpellFx.emitter(self, 10, 2.6)
	motes.mesh = SpellFx.glow_quad()
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.4
	motes.direction = Vector3.UP
	motes.spread = 20.0
	motes.initial_velocity_min = 0.2
	motes.initial_velocity_max = 0.5
	motes.scale_amount_min = 0.025
	motes.scale_amount_max = 0.06
	motes.color_ramp = SpellFx.ramp(Color(0.5, 0.85, 1.0, 0.0), Color(0.65, 0.8, 1.0, 1.0), 0.25)
	_prompt = Label3D.new()
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 42
	_prompt.outline_size = 8
	_prompt.position.y = 1.15
	_prompt.text = "Press E to Pick Up %s" % QuestItems.ALL[id]["name"]
	_prompt.visible = false
	add_child(_prompt)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var from := global_position + Vector3.UP * 1.6
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.0, 1))
	if hit:
		global_position.y = (hit.position as Vector3).y

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or _taken:
		return
	var near := player.global_position.distance_to(global_position) < REACH
	if near and not _near:
		GameSettings.refresh_interact_prompt(_prompt)
	_near = near
	_prompt.visible = near
	_tick += delta
	if _tick >= TICK_EVERY:
		_tick = fmod(_tick, TICK_EVERY)
		_model.rotation.y += TAU / 60.0
		AudioManager.play_at(TICK, global_position, -6.0)
	_light.light_energy = 0.9 + 0.7 * exp(-_tick * 5.0)

## Ahead of _unhandled_input, so it wins over a shop or chest beside it.
func _input(event: InputEvent) -> void:
	if _near and event.is_action_pressed("interact") and not AetherStyle.menu_open(get_tree()):
		get_viewport().set_input_as_handled()
		take()

func take() -> void:
	if _taken:
		return
	_taken = true
	AudioManager.play_2d(SoundLib.library.item_pickup)
	QuestItems.set_state(id, QuestItems.CARRIED)
	SaveManager.save_game()
	QuestItems.announce(QuestItems.ALL[id]["name"], "It fits something in the Nexus")
	queue_free()
