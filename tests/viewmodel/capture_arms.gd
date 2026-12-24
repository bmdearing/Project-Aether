extends Node
## The first-person arms in every armour set, one column per set, one row per
## weapon, then a row from an outside camera.
## Run windowed: Godot --path . res://tests/viewmodel/capture_arms.tscn --resolution 1280x720 -- <out.png> [weapon,weapon] [strike]

const SETS := [["", 0, 0], ["plate", 1, 1], ["guardian", 2, 1], ["scout", 3, 2], ["leather", 4, 2], ["robe", 5, 3], ["brigandine", 6, 4],
	["shroud", 7, 5], ["runic", 8, 6]]
const TWO_HANDED := ["Greatsword", "Halberd", "Bow", "Staff", "Battle Rifle"]
const THUMB := Vector2i(560, 315)
const COLUMNS := 3

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var types: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(["Longsword"])
	var strike := args.size() > 2   # a third argument films a swing 0.2 s in
	GameState.reset_to_defaults()
	GameState.player_portrait = {"Outfit": "Ranger", "Skin": "Honey", "Hair": "Copper", "Mantle": "Wine", "Eyes": "Jade"}
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.42, 0.45, 0.5)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	add_child(sun)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	add_child(floor_body)
	var player := (load("res://entities/player/Player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	var eye := Camera3D.new()
	eye.near = 0.01
	eye.fov = 50.0
	add_child(eye)
	var rows := ceili(SETS.size() / float(COLUMNS))
	for type in types:
		var weapon := Weapon.new()
		weapon.weapon_type = type
		weapon.is_two_handed = type in TWO_HANDED
		weapon.is_ranged = type in ["Bow", "Battle Rifle", "Service Pistol"]
		weapon.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
		player.equipment.primary_weapon = weapon
		for outside in [false, true]:
			var sheet := Image.create(THUMB.x * COLUMNS, THUMB.y * rows, false, Image.FORMAT_RGB8)
			for i in SETS.size():
				player.equipment.body_armour = _piece("body_armour", SETS[i][1])
				player.equipment.gloves = _piece("gloves", SETS[i][2])
				player.equipment.equipment_changed.emit()
				await get_tree().create_timer(0.9 if i == 0 or strike else 0.25).timeout
				if strike:
					player.melee_attack.try_light_jab()
					await get_tree().create_timer(0.2).timeout
				if outside:
					var centre: Vector3 = player.arm_rig._main.global_position
					eye.look_at_from_position(centre + player.camera.global_basis * Vector3(-0.2, 0.36, 0.02), centre + player.camera.global_basis * Vector3(0.06, 0, 0.1))
					eye.current = true
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				var part := Vector2(img.get_size()) * (0.6 if not outside else 1.0)
				img = img.get_region(Rect2i(Vector2i(Vector2(img.get_size()) - part), Vector2i(part)))
				img.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_LANCZOS)
				@warning_ignore("integer_division")
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, THUMB), Vector2i(i % COLUMNS, i / COLUMNS) * THUMB)
			player.camera.current = true
			sheet.save_png(args[0].replace(".png", "_%s%s.png" % [type.replace(" ", ""), "_out" if outside else ""]))
	get_tree().quit()

func _piece(slot: String, line: int) -> Armor:
	return load("res://data/armor/instances/%s_line%d.tres" % [slot, line]) if line > 0 else null
