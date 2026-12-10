class_name CampaignWorld
extends Node3D
## The Campaign's open world, built from the world map (data/world/): ground and
## water drawn by WorldClipmap, walkable ground from WorldCollision around the
## player, and the world map on M for warping. No towns, foes or props yet.
##
## Floating origin: the scene stays near (0, 0, 0) and `offset` (whole metres,
## a multiple of SHIFT_STEP) says where that is in the world, so precision
## holds 60 km out. East and west wrap around by moving `offset`.

const PLAYER_SCENE := preload("res://entities/player/Player.tscn")
const PAUSE_MENU := preload("res://ui/pause_menu/PauseMenu.tscn")
const MapAtmosphere := preload("res://levels/generated_map/MapAtmosphere.gd")
const UI_SCENES: Array[PackedScene] = [
	preload("res://ui/debug/DebugOverlay.tscn"),
	preload("res://ui/fate_board_editor/FateBoardEditor.tscn"),
	preload("res://ui/inventory/InventoryScreen.tscn"),
	preload("res://ui/debug/inventory_debug/InventoryDebugScreen.tscn"),
	preload("res://ui/abilities/AbilitiesScreen.tscn"),
	preload("res://ui/character_screen/CharacterScreen.tscn"),
	preload("res://ui/damage_meter/DamageMeterScreen.tscn"),
	preload("res://ui/ability_bar/AbilityBar.tscn"),
	preload("res://ui/player_hud/PlayerHUD.tscn"),
	preload("res://ui/death_screen/DeathScreen.tscn"),
]

## The look (sky, light, weather) of the whole world for now.
const STYLE := "forest_plains"
## Water deeper than this stops you: you wade, you don't swim.
const WADE_DEPTH := 1.3
## The floating origin moves once you are this far from it, in steps of SHIFT_STEP.
const SHIFT_AT := 1024.0
const SHIFT_STEP := 1024
const FOG_DENSITY := 0.00028
const CAMERA_FAR := 30000.0

var world: WorldData
var clipmap: WorldClipmap
var collision: WorldCollision
var player: Player
var atmosphere: MapAtmosphere
var offset := Vector2i.ZERO
var _last_safe := Vector3.ZERO
var _spot_timer := 0.0
var _fade: ColorRect

func _ready() -> void:
	add_to_group("campaign_world")
	GameState.initialize_standalone()
	world = WorldData.get_world()
	if world == null:
		push_error("CampaignWorld: no world data in res://data/world/")
		return
	_apply_style()
	var ground := WorldGround.build(world)
	clipmap = WorldClipmap.new()
	clipmap.name = "Clipmap"
	add_child(clipmap)
	clipmap.setup(world, ground["albedo"], ground["normal"], ground["params"])
	collision = WorldCollision.new(world)
	add_child(collision)

	var spot := _start_spot()
	_set_offset(_shift_for(spot))
	var local := spot - _offset3()
	local.y = world.ground_at(spot.x, spot.z) + 0.2
	collision.build_now(local)
	clipmap.follow(local)
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.global_position = local
	player.rotation.y = float(GameState.world_spot.get("yaw", 0.0))
	player.camera.far = CAMERA_FAR
	_last_safe = local
	_spawn_ui()

func _apply_style() -> void:
	var style := MapTileset.load_style(STYLE)
	var env_node: WorldEnvironment = $WorldEnvironment
	env_node.environment = style.make_environment()
	var sun: DirectionalLight3D = $DirectionalLight3D
	sun.light_energy = ShadowLight.directional(style.sun_energy)
	sun.light_color = style.sun_color
	sun.directional_shadow_max_distance = 220.0
	atmosphere = MapAtmosphere.new()
	atmosphere.name = "Atmosphere"
	atmosphere.fog_density_override = FOG_DENSITY
	atmosphere.setup(style, env_node.environment, sun, randi())
	atmosphere.base_ambience = style.ambience_id
	add_child(atmosphere)

func _spawn_ui() -> void:
	for scene in UI_SCENES:
		add_child(scene.instantiate())
	add_child(WorldMapScreen.new(self))
	var pause := PAUSE_MENU.instantiate()
	pause.show_return_to_hub = false
	add_child(pause)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 50
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(_fade)
	add_child(fade_layer)

## Saved spot, or the world's start.
func _start_spot() -> Vector3:
	var s := GameState.world_spot
	if s.has("x") and s.has("z"):
		return Vector3(float(s["x"]), 0.0, float(s["z"]))
	return _walkable_near(world.from_pixel(Vector2(world.start_pixel) + Vector2(0.5, 0.5)))

func _offset3() -> Vector3:
	return Vector3(offset.x, 0.0, offset.y)

func _shift_for(abs_pos: Vector3) -> Vector2i:
	return Vector2i(roundi(abs_pos.x / SHIFT_STEP) * SHIFT_STEP, roundi(abs_pos.z / SHIFT_STEP) * SHIFT_STEP)

func _set_offset(o: Vector2i) -> void:
	offset = o
	collision.offset = o
	clipmap.set_offset(Vector2(o))

## Where the player is in world metres.
func player_world_position() -> Vector3:
	return player.position + _offset3() if player else Vector3.ZERO

func player_pixel() -> Vector2:
	var p := world.to_pixel(player_world_position())
	return Vector2(fposmod(p.x, world.width), p.y)

func player_yaw() -> float:
	return player.rotation.y if player else 0.0

func _physics_process(delta: float) -> void:
	if player == null or world == null:
		return
	var p := player.global_position
	var abs_p := p + _offset3()
	# Deep water: back to the last place you could stand.
	var ground := world.ground_at(abs_p.x, abs_p.z)
	if world.water_at(abs_p.x, abs_p.z) - ground > WADE_DEPTH:
		player.global_position = Vector3(_last_safe.x, maxf(p.y, _last_safe.y), _last_safe.z)
		player.velocity.x = 0.0
		player.velocity.z = 0.0
	else:
		_last_safe = p
	# Never under the ground (a fast fall through a patch seam).
	if p.y < ground - 2.0:
		player.global_position.y = ground + 0.5
		player.velocity.y = 0.0
	collision.follow(player.global_position)
	if absf(p.x) > SHIFT_AT or absf(p.z) > SHIFT_AT:
		_recentre()
	_spot_timer -= delta
	if _spot_timer <= 0.0:
		_spot_timer = 1.0
		_store_spot()

## Moves the floating origin under the player (and wraps east-west).
func _recentre() -> void:
	var abs_p := player_world_position()
	var shift := _shift_for(abs_p) - offset
	var world_w := roundi(world.size_m().x)
	var new_offset := offset + shift
	# Past the east or west edge: the same place one world-width over.
	if absf(new_offset.x) > world_w * 0.5:
		new_offset.x -= signi(new_offset.x) * world_w
	var moved := Vector3(shift.x, 0.0, shift.y)
	for child in get_children():
		if child is Node3D and child != clipmap and child != collision and not child is DirectionalLight3D and child != atmosphere:
			(child as Node3D).global_position -= moved
	_last_safe -= moved
	collision.shift(shift, new_offset)
	_set_offset(new_offset)
	clipmap.follow(player.global_position)

func _store_spot() -> void:
	var a := player_world_position()
	GameState.world_spot = {"x": world.wrap_x(a.x), "y": a.y, "z": a.z, "yaw": player.rotation.y}

func _exit_tree() -> void:
	if player and world:
		_store_spot()
	AudioManager.play_ambience("")

## Nearest point to `abs_pos` you can stand on (not deep water), searching outward.
func _walkable_near(abs_pos: Vector3) -> Vector3:
	for ring in range(0, 400):
		var r := ring * world.mpp
		var steps := maxi(1, ring * 8)
		for i in steps:
			var a := TAU * i / steps
			var q := abs_pos + Vector3(cos(a), 0.0, sin(a)) * r
			if q.z < -world.size_m().y * 0.48 or q.z > world.size_m().y * 0.48:
				continue
			var g := world.ground_at(q.x, q.z)
			if world.water_at(q.x, q.z) - g <= 0.3 and g > 0.5:
				return q
	return abs_pos

## Warps to the map pixel `px` (or the nearest dry ground to it) behind a short fade.
func warp_to_pixel(px: Vector2) -> void:
	var target := _walkable_near(world.from_pixel(px))
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.25)
	await tw.finished
	_set_offset(_shift_for(target))
	var local := target - _offset3()
	local.y = world.ground_at(target.x, target.z) + 0.3
	collision.build_now(local)
	clipmap.follow(local)
	player.global_position = local
	player.velocity = Vector3.ZERO
	_last_safe = local
	_store_spot()
	SaveManager.save_game()
	var back := create_tween()
	back.tween_interval(0.2)
	back.tween_property(_fade, "color:a", 0.0, 0.4)
