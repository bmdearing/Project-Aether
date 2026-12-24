extends Node3D
class_name CraftingStation
## A hub crafting station: opens the WorkshopScreen for its station id. Its
## model is st_<station_id> (tools/blender/build_nexus.py), its working side
## toward +Z. MemoryNexus places them.

const MODELS := "res://assets/models/doodads/memory/st_%s.glb"

const PROXIMITY := 1.7
## Labels hang this far toward the player, clear of hoods and columns.
const LABEL_FORWARD := 0.6

@export var station_id: StringName = &"forge"

var _prompt: Label3D
var _player_in_range := false

func _ready() -> void:
	_build()

func _build() -> void:
	add_child((load(MODELS % station_id) as PackedScene).instantiate())
	var title := Label3D.new()
	title.text = StyleText.station_name(station_id)
	title.position = Vector3(0, 2.62, LABEL_FORWARD)
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.font_size = 36
	title.outline_size = 8
	title.modulate = Color(1.0, 0.86, 0.55)
	add_child(title)
	_build_sigils()
	_prompt = Label3D.new()
	_prompt.text = "Press E to use the %s" % StyleText.station_name(station_id)
	_prompt.position = Vector3(0, 2.32, LABEL_FORWARD)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 32
	_prompt.outline_size = 8
	_prompt.visible = false
	add_child(_prompt)
	var area := Area3D.new()
	area.monitorable = false
	var sphere := SphereShape3D.new()
	sphere.radius = PROXIMITY
	var area_shape := CollisionShape3D.new()
	area_shape.shape = sphere
	area_shape.position.y = 1.0
	area.add_child(area_shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

## The station's profession sigils over its name, drawn once into a
## SubViewport.
func _build_sigils() -> void:
	var keys := ProfessionSigil.keys_for_station(station_id)
	if keys.is_empty():
		return
	const PX := 128
	var viewport := SubViewport.new()
	viewport.size = Vector2i(PX * keys.size(), PX)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	for i in keys.size():
		var sigil := ProfessionSigil.new(keys[i], PX)
		sigil.position = Vector2(PX * i, 0)
		sigil.size = Vector2(PX, PX)
		viewport.add_child(sigil)
	var sprite := Sprite3D.new()
	sprite.texture = viewport.get_texture()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.pixel_size = 0.0042
	sprite.position = Vector3(0, 3.02, LABEL_FORWARD)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)

func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and event.is_action_pressed("interact") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		WorkshopScreen.open_for(get_tree(), station_id)

func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_player_in_range = true
		GameSettings.refresh_interact_prompt(_prompt)
		_prompt.visible = true

func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		_player_in_range = false
		_prompt.visible = false
