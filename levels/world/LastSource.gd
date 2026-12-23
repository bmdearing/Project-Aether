class_name LastSource
extends Node3D
## What is left of a top-tier material (LastOf) standing at a quest area: a
## seam, a stack of old cloth, a dead dragon's hide. Once the guards are gone
## E takes what your bags hold; it is gone for good when the last unit is.

const REACH := 3.2

var source: Dictionary
var _near := false
var _model: Node3D
var _prompt: Label3D
var _light: OmniLight3D

static func make(info: Dictionary) -> LastSource:
	var s := LastSource.new()
	s.source = info
	return s

func _ready() -> void:
	add_to_group("last_source")
	var def := MaterialCatalog.get_def(StringName(str(source.material)))
	_model = (load(WorldSetPieces.DIR + str(source.model) + ".glb") as PackedScene).instantiate()
	_model.scale = Vector3.ONE * float(source.get("size", 1.0))
	add_child(_model)
	_light = OmniLight3D.new()
	_light.light_color = def.icon_color.lightened(0.3)
	_light.light_energy = 1.6
	_light.omni_range = 5.0
	_light.position.y = 1.6
	add_child(_light)
	_prompt = Label3D.new()
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 40
	_prompt.outline_size = 8
	_prompt.position.y = 2.3
	_prompt.visible = false
	add_child(_prompt)
	var area := Area3D.new()
	area.monitorable = false
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = REACH
	shape.shape = ball
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(func(b: Node3D) -> void: _set_near(b, true))
	area.body_exited.connect(func(b: Node3D) -> void: _set_near(b, false))
	refresh()

func _set_near(body: Node3D, near: bool) -> void:
	if body is Player:
		_near = near
		refresh()

func open() -> bool:
	return WorldQuestSites.is_cleared(str(source.site))

func refresh() -> void:
	var left := LastOf.left(source)
	var shown := left > 0 and (open() or not bool(source.get("from_kill", false)))
	_model.visible = shown
	_light.visible = shown
	_prompt.visible = _near and shown
	var what := MaterialText.name_of(StringName(str(source.material)))
	_prompt.text = "Press E to take %s\nThe last %d of %d" % [what, left, int(source.amount)] if open() else "%s, the last %d\nIts guards still stand" % [what, left]
	if open():
		GameSettings.refresh_interact_prompt(_prompt)

func _unhandled_input(event: InputEvent) -> void:
	if _near and _prompt.visible and open() and event.is_action_pressed("interact") and not AetherStyle.menu_open(get_tree()):
		get_viewport().set_input_as_handled()
		take()

func take() -> int:
	if not open():
		return 0
	var got := LastOf.take(source)
	refresh()
	if got == 0 and LastOf.left(source) > 0:
		_prompt.text = "No room in your bags"
	return got
