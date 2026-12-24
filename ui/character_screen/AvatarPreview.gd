extends VBoxContainer
## Self-contained stage shared by New Game and the equipment screen.
const Profile := preload("res://ui/character_screen/CharacterPortrait.gd")
const CharacterModel := preload("res://ui/character_screen/CharacterModel.gd")

var viewport := SubViewport.new()
var camera := Camera3D.new()
var pivot := Node3D.new()
var character: CharacterModel
var weapon: Node3D
var _profile := {}
var _equipment: EquipmentComponent
var _weapon_path := ""
var _dragging := false
var _zoom := 0.0
var _arms: ViewmodelArms

func _ready() -> void:
	custom_minimum_size = Vector2(400, 536)
	process_mode = PROCESS_MODE_ALWAYS
	var window := SubViewportContainer.new()
	window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	window.stretch = true
	window.mouse_default_cursor_shape = Control.CURSOR_DRAG
	window.gui_input.connect(_input_stage)
	add_child(window)
	viewport.own_world_3d = true
	viewport.size = Vector2i(400, 490)
	window.add_child(viewport)
	viewport.add_child(pivot)
	viewport.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("111922")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("bccbe0")
	camera.environment.ambient_light_energy = 0.52
	_light(Vector3(-32,-34,0), Color("ffe1be"), 1.25)
	_light(Vector3(-18,145,0), Color("8cdfff"), 2.1)
	var fill := DirectionalLight3D.new()
	fill.light_cull_mask = 1 << (ViewmodelMaterials.LAYER - 1)
	fill.rotation_degrees = Vector3(-65, 0, 0)
	fill.light_energy = 1.6
	viewport.add_child(fill)
	_disc(0.74, -0.057, 0.09, Color("343945"))
	_disc(0.73, -0.022, 0.014, Color("e1b360"))
	_disc(0.69, -0.009, 0.016, Color("202630"))
	var controls := HBoxContainer.new()
	add_child(controls)
	_button(controls, "Turn left", _turn.bind(-PI / 6.0))
	_button(controls, "Full", _focus.bind(0.0))
	_button(controls, "Face", _focus.bind(1.0))
	_button(controls, "Arms", _inspect_arms)
	_button(controls, "Reset", reset_view)
	_button(controls, "Turn right", _turn.bind(PI / 6.0))
	visibility_changed.connect(_sync_visibility)
	reset_view()
	_sync_visibility()

func _button(row: HBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	row.add_child(button)

func _light(angles: Vector3, tint: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = tint
	lamp.light_energy = energy
	viewport.add_child(lamp)

func _disc(radius: float, y: float, height: float, color: Color) -> void:
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = height
	base.mesh = disc
	base.position.y = y
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	base.material_override = mat
	viewport.add_child(base)

func _sync_visibility() -> void:
	_dragging = false
	var active := is_visible_in_tree()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	pivot.process_mode = PROCESS_MODE_ALWAYS if active else PROCESS_MODE_DISABLED
	if active and not _profile.is_empty():
		_refresh()

func display(raw: Dictionary, equipment: EquipmentComponent = null) -> void:
	_profile = Profile.normalize(raw)
	_equipment = equipment
	if is_node_ready() and is_visible_in_tree():
		_refresh()

func _refresh() -> void:
	if not character:
		character = CharacterModel.new()
		pivot.add_child(character)
	character.display_worn(_profile, _equipment)
	if _arms:
		_inspect_arms()

func _inspect_arms() -> void:
	if _arms:
		_arms.free()
	_arms = ViewmodelArms.new()
	_arms.preview_profile = _profile
	camera.add_child(_arms)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 80.0
	camera.cull_mask = 1 << (ViewmodelMaterials.LAYER - 1)
	camera.environment.ambient_light_energy = 1.15
	if _equipment:
		_arms.set_appearance(_profile, _equipment.body_armour, _equipment.gloves)
	ViewmodelMaterials.new().apply(_arms)
	for side in ["r", "l"]:
		var sign_x := 1.0 if side == "r" else -1.0
		var hand := Transform3D(Basis(Vector3.UP, sign_x * 0.25), Vector3(sign_x * 0.13, 0.03, -0.48))
		_arms.solve(side, hand, Vector3(sign_x * 0.19, -0.26, 0), Vector3(sign_x * 0.45, -1, 0.2), &"grip", &"relaxed", 1.0)

## A separate display stand keeps each weapon clear of the unarmed idle pose.
func show_weapon(path: String) -> void:
	if path == _weapon_path:
		return
	_weapon_path = path
	if weapon:
		weapon.free()
	if path.is_empty():
		return
	weapon = load(path).instantiate()
	viewport.add_child(weapon)
	weapon.position = Vector3(0.57, 0.95, 0.1)
	weapon.rotation_degrees.y = 75.0 if "bow" in path else 22.0
	if "sword" in path:
		weapon.rotation_degrees.z = 180.0
		weapon.position.y = 1.08 if "great" in path else 0.72

func reset_view() -> void:
	pivot.rotation.y = -0.18
	_focus(0.0)

func _turn(angle: float) -> void:
	if _arms:
		_focus(0.0)
	pivot.rotation.y += angle

func _focus(amount: float) -> void:
	if _arms:
		_arms.free()
	camera.cull_mask = 1
	camera.environment.ambient_light_energy = 0.52
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_zoom = clampf(amount, 0.0, 1.0)
	camera.size = lerpf(2.24, 0.53, _zoom)
	camera.position = Vector3(0, lerpf(1.29, 1.68, _zoom), 3.5)
	camera.rotation_degrees.x = lerpf(-6.0, -0.5, _zoom)

func _input_stage(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_focus(_zoom + 0.1)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_focus(_zoom - 0.1)
	elif event is InputEventMouseMotion and _dragging:
		_turn(event.relative.x * 0.012)
