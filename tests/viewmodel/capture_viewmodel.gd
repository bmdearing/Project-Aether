extends Node
## Renders a contact sheet of the first-person viewmodel: one row per weapon
## type, columns sampled across an attack. Needs a real window (not --headless).
## Run: Godot --path . res://tests/viewmodel/capture_viewmodel.tscn -- <out.png> [Type,Type,...] [idle|wall|jab|thrust|charged|fire|walk|cast|handcast:<element>]

const DEFAULT_TYPES := ["Greatsword", "Dagger", "Rapier", "Spear", "Mace", "Bow", "Service Pistol", "Staff", "Wand", "Pressure Fist"]
var SAMPLE_TIMES := [0.0, 0.12, 0.25, 0.4, 0.6, 0.85]
var THUMB := Vector2i(384, 216)

var _player: Player

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://viewmodel.png"
	var types: Array = Array(args[1].split(",")) if args.size() > 1 else DEFAULT_TYPES
	var mode: String = args[2] if args.size() > 2 else "thrust"
	if mode == "idle" or mode == "wall":
		SAMPLE_TIMES = [0.0]
	elif mode == "inspect":
		# idle pose seen by a camera orbiting the hands: front, right, left, above, below
		SAMPLE_TIMES = [0.0, 0.0, 0.0, 0.0, 0.0]
	# A 7th arg sets the sample times (seconds, comma-separated).
	if args.size() > 6 and args[6] != "":
		SAMPLE_TIMES = Array(args[6].split(",")).map(func(s: String) -> float: return float(s))
	if args.size() > 3:
		THUMB = Vector2i(int(args[3]), int(args[3]) * 9 / 16)
	GameState.reset_to_defaults()
	_build_arena()
	if mode == "wall":
		_add_wall()
	_player = load("res://entities/player/Player.tscn").instantiate()
	add_child(_player)
	_player.global_position = Vector3.ZERO
	# A 5th arg renders at another world FOV (the viewmodel keeps its own).
	if args.size() > 4 and args[4] != "":
		GameState.field_of_view = float(args[4])
		(_player.get_node("Head/Camera3D") as Camera3D).fov = GameState.field_of_view
	# A 6th arg "cel" turns cel shading on.
	if args.size() > 5 and args[5] == "cel":
		GameState.cel_shading = true
		EventBus.settings_changed.emit()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _frames(10)
	var grid_cols := 4 if mode == "idle" or mode == "wall" else 1
	var sheet := Image.create(THUMB.x * SAMPLE_TIMES.size() * grid_cols, THUMB.y * ceili(types.size() / float(grid_cols)), false, Image.FORMAT_RGB8)
	for row in types.size():
		var weapon := Weapon.new()
		# "Type|Offhand:FIRE" gives both items that damage type.
		var parts: PackedStringArray = String(types[row]).get_slice(":", 0).split("|")
		var element: int = Constants.DamageType.get(String(types[row]).get_slice(":", 1), -1) if String(types[row]).contains(":") else -1
		# Type@style: a weapon crafted from that style (its moveset).
		# Type#Model: the weapon type holding another manifest model.
		weapon.weapon_type = parts[0].get_slice("@", 0).get_slice("#", 0)
		if parts[0].contains("#"):
			weapon.set_meta(&"held_model", parts[0].get_slice("#", 1).get_slice("@", 0))
		if parts[0].contains("@"):
			weapon.crafted_style = StringName(parts[0].get_slice("@", 1))
		weapon.base_damage_min = 1.0
		weapon.base_damage_max = 1.0
		weapon.is_ranged = ["Bow", "Longbow", "Shortbow", "Crossbow", "Service Pistol", "Revolver", "Machine Pistol", "Submachine Gun", "Battle Rifle", "Bolt Action Rifle", "Lever Action Rifle", "Machine Gun", "Pump Action Shotgun", "Loaded Shotgun"].has(weapon.weapon_type)
		weapon.is_two_handed = ["Greatsword", "Claymore", "Halberd", "Spear", "Staff", "War Pick", "Shock Lance", "Longbow", "Bow", "Crossbow", "Battle Rifle", "Bolt Action Rifle", "Lever Action Rifle", "Machine Gun", "Pump Action Shotgun", "Loaded Shotgun", "Submachine Gun"].has(weapon.weapon_type)
		weapon.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
		_player.equipment.primary_weapon = weapon
		_player.equipment.offhand = _make_offhand(parts[1]) if parts.size() > 1 else null
		weapon.infused_damage_type = element
		if _player.equipment.offhand is Weapon:
			(_player.equipment.offhand as Weapon).infused_damage_type = element
		_player.equipment.equipment_changed.emit()
		await _seconds(1.2)
		var start := Time.get_ticks_msec()
		_trigger(mode, weapon)
		for col in SAMPLE_TIMES.size():
			var target_ms := start + int(SAMPLE_TIMES[col] * 1000.0 * _time_scale(weapon))
			while Time.get_ticks_msec() < target_ms:
				await get_tree().process_frame
			if mode == "inspect":
				_aim_inspect(col)
				await _frames(2)
			elif args.size() > 7 and args[7] != "":
				# An 8th arg views any mode from one of the inspect cameras (0-4).
				_aim_inspect(int(args[7]))
				await _frames(1)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, THUMB), Vector2i((col + row % grid_cols) * THUMB.x, (row / grid_cols) * THUMB.y))
		_release(mode)
		if _inspect_cam:
			_inspect_cam.current = false
			(_player.get_node("Head/Camera3D") as Camera3D).current = true
		await _seconds(1.5)
	sheet.save_png(out_path)
	print("saved ", out_path)
	get_tree().quit()

var _inspect_cam: Camera3D

## Directions (player camera space) from the hands toward the inspect camera.
const INSPECT_DIRS := [Vector3(0.1, 0.15, -1), Vector3(1, 0.2, -0.2), Vector3(-1, 0.2, -0.2), Vector3(0.1, 1, -0.15), Vector3(0.2, -1, -0.5)]

func _aim_inspect(col: int) -> void:
	if _inspect_cam == null:
		_inspect_cam = Camera3D.new()
		_inspect_cam.near = 0.01
		_inspect_cam.fov = 50.0
		add_child(_inspect_cam)
	var rig := _player.arm_rig
	var cam := _player.get_node("Head/Camera3D") as Camera3D
	var centre: Vector3 = rig._main.global_position
	if rig._off.visible and rig._off.global_position.distance_to(centre) < 0.6:
		centre = (centre + rig._off.global_position) * 0.5
	var dir: Vector3 = (cam.global_basis * (INSPECT_DIRS[col] as Vector3)).normalized()
	_inspect_cam.global_position = centre + dir * 0.42
	var up := cam.global_basis.y if absf(dir.dot(cam.global_basis.y)) < 0.9 else -cam.global_basis.z
	_inspect_cam.look_at(centre, up)
	_inspect_cam.current = true

func _time_scale(weapon: Weapon) -> float:
	return 2.0 if ["Greatsword", "Claymore"].has(weapon.weapon_type) else 1.0

func _trigger(mode: String, weapon: Weapon) -> void:
	match mode:
		"guard", "block":
			GameState.shield_on_rmb = mode == "block"
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			Input.action_press("stance")
		"idle", "wall":
			pass
		"jab":
			_player.melee_attack.try_light_jab()
		_ when mode.begins_with("swing:"):
			# swing:<light|heavy|stance>[:n] - step n of that moveset chain.
			var melee := _player.melee_attack
			var chain := mode.get_slice(":", 1)
			var step := int(mode.get_slice(":", 2)) if mode.get_slice_count(":") > 2 else 0
			var key: int = {"light": PlayerMeleeAttack.Chain.LIGHT, "heavy": PlayerMeleeAttack.Chain.HEAVY, "stance": PlayerMeleeAttack.Chain.STANCE}.get(chain, PlayerMeleeAttack.Chain.LIGHT)
			if key == PlayerMeleeAttack.Chain.STANCE:
				_player.weapon_stance._enter_stance()
			melee._combo_idle = 0.0
			melee._next[key] = step
			melee._try_chain(key)
		"charged":
			_player.weapon_stance._enter_stance()
			_player.melee_attack.try_charged_thrust()
		"reload":
			weapon.reload_time = 1.0
			EventBus.reload_started.emit(weapon)
		"fire":
			_player.ranged_attack._fire(weapon)
		"walk":
			Input.action_press("move_forward")
		"cast":
			EventBus.ability_cast.emit(_player, null)
		_ when mode.begins_with("handcast"):
			# handcast:<DamageType name> - a spell cast from bare hands, 1 s windup
			var spell := Ability.new()
			spell.ability_id = "capture_spell"
			spell.damage_type = Constants.DamageType.get(mode.get_slice(":", 1).to_upper(), Constants.DamageType.FIRE)
			_player.arm_rig._begin_hand_cast(spell, 1.0)
		"parry":
			_player.parry_handler.start_parry_window()
		"stun":
			_player.status_effects.apply_effect("guard_break")
		_ when mode.begins_with("react:"):
			# react:<hit|hit_heavy|dodge|glance|dash>, the cause off to the right
			var kind := StringName(mode.get_slice(":", 1))
			var src := Node3D.new()
			add_child(src)
			src.global_position = _player.camera.global_position + _player.camera.global_basis * Vector3(2.0, 0.0, -2.0)
			if kind == &"dash":
				_player.arm_rig._on_dashed(_player.camera.global_basis.x)
			elif kind == &"glance":
				_player.arm_rig._reactions.play(&"glance", 1.0, 1.0)
			else:
				_player.arm_rig._react(kind, src, 1.0, Vector3.ZERO)
		_:
			if weapon.is_ranged:
				_player.ranged_attack._fire(weapon)
			else:
				_player.melee_attack.try_standard_thrust()

func _release(mode: String) -> void:
	if mode == "guard" or mode == "block":
		Input.action_release("stance")
	if mode == "walk":
		Input.action_release("move_forward")
	if mode == "charged":
		_player.weapon_stance._exit_stance()

func _build_arena() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.55, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mesh.mesh = bm
	mesh.position.y = -0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.33, 0.3)
	mesh.material_override = mat
	body.add_child(mesh)
	add_child(body)
	var pillar := MeshInstance3D.new()
	pillar.mesh = BoxMesh.new()
	pillar.mesh.size = Vector3(1, 3, 1)
	pillar.position = Vector3(1.5, 1.5, -6)
	add_child(pillar)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _make_offhand(kind: String) -> Item:
	if ["Rod", "Tome", "Grimoire", "Fetish", "Talisman"].has(kind):
		var focus := Weapon.new()
		focus.weapon_type = kind
		focus.is_offhand = true
		return focus
	var shield := Shield.new()
	shield.base_line_id = kind + "_line1"
	return shield

## "wall" mode: a wall just ahead of the eye, to check the weapon pull-back.
func _add_wall() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 4, 0.2)
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.42, 0.36)
	mesh.material_override = mat
	body.add_child(mesh)
	body.position = Vector3(0, 2, -0.55)
	add_child(body)
