class_name CampaignWorld
extends Node3D
## The Campaign's open world, built from the world map (data/world/): ground and
## water drawn by WorldClipmap, walkable ground from WorldCollision around the
## player, and the world map on M for warping. Roads are worn into the ground
## (WorldRoadNet), WorldBridges carries them over water and WorldFlora grows
## the forests and WorldGrass the grass round the player. WorldHoldings stands
## the Holdings' buildings on their yards and WorldRifts Aether Rifts at their own spots. WorldWilds fills the country with
## creatures and WorldRoamers sends packs wandering through it, WorldQuestSites stands the quest areas and WorldTowns the towns
## built so far, WorldRuins unmarked ruins with a crypt and a chest under each,
## and WorldRail the aqueduct railway between cities. On a rare
## night WorldMeteors brings down a star, and WorldCritters keeps harmless
## animals about.
##
## Floating origin: the scene stays near (0, 0, 0) and `offset` (whole metres,
## a multiple of SHIFT_STEP) says where that is in the world, so precision
## holds 60 km out. East and west wrap around by moving `offset`.

const PLAYER_SCENE := preload("res://entities/player/Player.tscn")
const PAUSE_MENU := preload("res://ui/pause_menu/PauseMenu.tscn")
const MapAtmosphere := preload("res://levels/generated_map/MapAtmosphere.gd")
const WAKES := preload("res://levels/generated_map/WaterWakes.gd")
const GRASS := preload("res://levels/world/WorldGrass.gd")
const UI_SCENES: Array[PackedScene] = [
	preload("res://ui/debug/DebugOverlay.tscn"),
	preload("res://ui/fate_board_editor/FateBoardEditor.tscn"),
	preload("res://ui/inventory/InventoryScreen.tscn"),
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
## How much wading slows you, by depth: from ankle deep to WADE_DEPTH.
const WADE_SLOW := Vector2(0.92, 0.6)
## The floating origin moves once you are this far from it, in steps of SHIFT_STEP.
const SHIFT_AT := 1024.0
const SHIFT_STEP := 1024
const FOG_DENSITY := 0.00028
## Mid-morning.
const START_TIME := 0.33
const CAMERA_FAR := 30000.0

## Caves and dungeons are separate zones (user, 2026-12-22): their entrances
## (CaveSystem.entrance) stand in the world and walking in will load the zone.
## Nothing underground streams here; only the cave walk probe turns this on.
static var streamed_caves := false

var world: WorldData
var clipmap: WorldClipmap
var collision: WorldCollision
var player: Player
var atmosphere: MapAtmosphere
var streamer: WorldStreamer
var flora: WorldFlora
## Mist and marsh lights over the bogs.
var swamp_air := SwampAir.new()
var grass: GRASS
var bridges: WorldBridges
var holdings: WorldHoldings
var towns: WorldTowns
var rail: WorldRail
var sim: WorldSim
var lantern: HipLantern
var places: WorldPlaceTracker
var guide: WorldGuide
var rifts: WorldRifts
var set_pieces: WorldSetPieces
var wilds: WorldWilds
var ruins: WorldRuins
var meteors: WorldMeteors
var rest: WorldRest
var roamers: WorldRoamers
var critters: WorldCritters
var quest_sites: WorldQuestSites
var shrines: WorldShrines
var _underground := 0.0
var _caves: Array = []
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
	grass = GRASS.new()
	clipmap.riders.append(grass.field_material)
	add_child(clipmap)
	clipmap.setup(world, ground["albedo"], ground["normal"], ground["params"])
	var net := WorldRoadNet.get_net(world)
	clipmap.set_roads(net)
	var nodes := WorldNodes.load_file()
	flora = WorldFlora.new(world, net, nodes)
	_apply_view_distance()
	EventBus.settings_changed.connect(_apply_view_distance)
	set_pieces = WorldSetPieces.new(self)
	wilds = WorldWilds.new(self, set_pieces)
	quest_sites = WorldQuestSites.new(self, set_pieces)
	flora.wilds = wilds
	ruins = WorldRuins.new(self)
	flora.ruins = ruins
	add_child(flora)
	grass.setup(world, flora, ground)
	add_child(grass)
	swamp_air.setup_world(world, flora, grass)
	add_child(swamp_air)
	atmosphere.air = swamp_air
	bridges = WorldBridges.new(world, net)
	add_child(bridges)
	holdings = WorldHoldings.new(world, net, nodes)
	add_child(holdings)
	towns = WorldTowns.new(world)
	add_child(towns)
	rail = WorldRail.new(self)
	add_child(rail)
	collision = WorldCollision.new(world)
	add_child(collision)
	streamer = WorldStreamer.new(world)
	if streamed_caves:
		streamer.providers.append(CaveProvider.new(_cave_material(ground)))
	streamer.piece_loaded.connect(_on_piece.bind(true))
	streamer.piece_unloaded.connect(_on_piece.bind(false))
	add_child(streamer)
	sim = WorldSim.new(world)
	if not sim.load_state(GameState.world_sim):
		sim.populate(0x5EED)
	add_child(sim)

	var spot := _start_spot()
	_set_offset(_shift_for(spot))
	var local := spot - _offset3()
	local.y = world.ground_at(spot.x, spot.z) + 0.2
	collision.build_now(local)
	clipmap.follow(local)
	_load_around(spot)
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.global_position = local
	player.rotation.y = float(GameState.world_spot.get("yaw", 0.0))
	player.camera.far = CAMERA_FAR
	lantern = HipLantern.new(player)
	player.add_child(lantern)
	_last_safe = local
	WaterBuilder.open_world = self
	var wakes: Node3D = WAKES.new()
	wakes.name = "WaterWakes"
	wakes.set(&"water", self)
	add_child(wakes)
	_spawn_ui()

## Trees, bridges and buildings around a spot, before it shows.
func _load_around(abs_p: Vector3) -> void:
	flora.load_now(abs_p)
	grass.follow(abs_p - _offset3())
	bridges.update(abs_p, 0.0, true)
	holdings.update(abs_p, 0.0, true)
	towns.update(abs_p, true)
	rail.update(abs_p, true)

## Roads laid again in the map editor.
func apply_road_net(net: WorldRoadNet) -> void:
	clipmap.set_roads(net)
	bridges.reset(net)
	holdings.reset(net, WorldNodes.load_file())
	flora.reset(net)
	grass.refresh()

func _cave_material(ground: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/world_cave.gdshader")
	mat.set_shader_parameter("ground_albedo", ground["albedo"])
	mat.set_shader_parameter("rock_layer", ground["rock_layer"])
	return mat

func _on_piece(piece: RefCounted, loaded: bool) -> void:
	if not piece is CaveSystem:
		return
	if loaded:
		_caves.append(piece)
	else:
		_caves.erase(piece)
	cut_ground()

## Cuts the ground open at cave mouths and crypt stairs.
func cut_ground() -> void:
	collision.set_holes(_holes())
	_refresh_holes()

func _holes() -> Array:
	return _caves.map(func(cave: CaveSystem) -> Dictionary: return cave.hole()) + (ruins.holes() if ruins else [])

## The same for the ground shader, in local coordinates.
func _refresh_holes() -> void:
	var w := world.size_m().x
	var local: Array = []
	for h: Dictionary in _holes():
		var a: Vector3 = h["a"]
		var b: Vector3 = h["b"]
		var la := Vector3(wrapf(a.x - offset.x, -w * 0.5, w * 0.5), a.y, a.z - offset.y)
		h["a"] = la
		h["b"] = la + (b - a)
		local.append(h)
	clipmap.set_holes(local, player.global_position if player else Vector3.ZERO)

## The cave you are in, if any.
func cave_at(abs_p: Vector3) -> CaveSystem:
	for cave: CaveSystem in _caves:
		if cave.contains(abs_p):
			return cave
	return null

## Under the ground, in a cave or a crypt.
func underground_at(abs_p: Vector3) -> bool:
	return cave_at(abs_p) != null or (ruins != null and ruins.in_crypt(abs_p - _offset3()))

## Past the last trees the ground takes their colour, so both move together.
func _apply_view_distance() -> void:
	flora.set_view(WorldFlora.VIEW[GraphicsOptions.level("view_distance")])
	clipmap.set_forest(flora.forest_tints(WorldGround.MAX_LAYERS), WorldFlora.FAR_END * flora.view)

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
	# The clock carries on from the save; a new world starts on a clear morning.
	atmosphere.time_of_day = float(GameState.world_spot.get("time", START_TIME))
	atmosphere.weather = MapAtmosphere.Weather.CLEAR
	add_child(atmosphere)
	_open_world_render(env_node.environment, sun)

## The dungeon styles are tuned for a few dozen metres; the world sees for kilometres.
func _open_world_render(env: Environment, sun: DirectionalLight3D) -> void:
	# Ambient from the sky shades slopes by which way they face, not one flat colour.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Water picks up the shore, hills and sky around it.
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.5
	env.ssao_radius = 2.5
	# AgX keeps the gradient across sunlit slopes that Filmic flattens into one bright green.
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.9
	env.volumetric_fog_enabled = false
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true

func _spawn_ui() -> void:
	for scene in UI_SCENES:
		add_child(scene.instantiate())
	add_child(WorldMapScreen.new(self))
	places = WorldPlaceTracker.new(self)
	add_child(places)
	guide = WorldGuide.new(self)
	add_child(guide)
	_update_area_level()
	rifts = WorldRifts.new(self)
	add_child(rifts)
	add_child(set_pieces)
	add_child(quest_sites)
	shrines = WorldShrines.new(self)
	add_child(shrines)
	add_child(wilds)
	add_child(ruins)
	meteors = WorldMeteors.new(self)
	add_child(meteors)
	rest = WorldRest.new(self)
	add_child(rest)
	roamers = WorldRoamers.new(self, wilds)
	add_child(roamers)
	critters = WorldCritters.new(self)
	add_child(critters)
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

## In front of Trevinstir's portal if you came through it, else the saved spot,
## or the world's start.
func _start_spot() -> Vector3:
	if GameState.through_town_portal:
		GameState.through_town_portal = false
		GameState.world_spot["yaw"] = WorldTowns.PORTAL_TURN + PI
		return towns.portal_exit()
	var s := GameState.world_spot
	if s.has("x") and s.has("z"):
		var p := rail.clear_spot(towns.clear_spot(Vector3(float(s["x"]), 0.0, float(s["z"]))))
		# Saved up on the railway or a bridge, over deep water.
		return p if world.water_at(p.x, p.z) - world.ground_at(p.x, p.z) < WADE_DEPTH else _walkable_near(p)
	# A new character: Trevinstir's courtyard (user, 2026-12-24).
	return towns.clear_spot(_walkable_near(world.from_pixel(Vector2(world.start_pixel) + Vector2(0.5, 0.5))))

func _offset3() -> Vector3:
	return Vector3(offset.x, 0.0, offset.y)

func _shift_for(abs_pos: Vector3) -> Vector2i:
	return Vector2i(roundi(abs_pos.x / SHIFT_STEP) * SHIFT_STEP, roundi(abs_pos.z / SHIFT_STEP) * SHIFT_STEP)

func _set_offset(o: Vector2i) -> void:
	offset = o
	collision.offset = o
	clipmap.set_offset(Vector2(o))
	streamer.set_offset(o)
	sim.set_offset(o)
	flora.set_offset(o)
	grass.set_offset(o)
	bridges.set_offset(o)
	holdings.set_offset(o)
	towns.set_offset(o)
	rail.set_offset(o)
	_refresh_holes()

## Area Level at a spot (world metres): its painted region's (WorldRegions).
func area_level_at(p: Vector2) -> int:
	return places.regions.level_at(world.to_pixel(Vector3(p.x, 0.0, p.y)))

func _update_area_level() -> void:
	var a := player_world_position()
	AreaLevel.world_level = area_level_at(Vector2(a.x, a.z))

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
	# Deep water: back to the last place you could stand. Over it (on a bridge) you are fine.
	var ground := world.ground_at(abs_p.x, abs_p.z)
	var in_crypt := ruins != null and ruins.in_crypt(p)
	var in_cave := in_crypt or cave_at(abs_p) != null
	if in_cave:
		_last_safe = p
	elif world.water_at(abs_p.x, abs_p.z) - ground > WADE_DEPTH and p.y > world.water_at(abs_p.x, abs_p.z) - 0.9:
		if player.is_on_floor():
			_last_safe = p
	elif world.water_at(abs_p.x, abs_p.z) - ground > WADE_DEPTH:
		player.global_position = Vector3(_last_safe.x, maxf(p.y, _last_safe.y), _last_safe.z)
		player.velocity.x = 0.0
		player.velocity.z = 0.0
	else:
		_last_safe = p
	# Never under the ground (a fast fall through a patch seam).
	if p.y < ground - 2.0 and not in_cave:
		player.global_position.y = ground + 0.5
		player.velocity.y = 0.0
	collision.follow(player.global_position)
	if not streamer.providers.is_empty():
		streamer.update(abs_p)
	flora.update(abs_p)
	grass.follow(player.global_position)
	swamp_air.follow(abs_p, offset, delta)
	bridges.update(abs_p, delta)
	holdings.update(abs_p, delta)
	towns.update(abs_p)
	rail.update(abs_p)
	sim.update(abs_p, delta)
	# Underground the daylight fades: bring a lit lantern.
	var depth := ground - p.y if in_cave else 0.0
	_underground = move_toward(_underground, smoothstep(1.2, 4.6, depth) * 0.93 if in_crypt else smoothstep(1.5, 9.0, depth), delta * 0.6)
	atmosphere.cave_dim = _underground
	if absf(p.x) > SHIFT_AT or absf(p.z) > SHIFT_AT:
		_recentre()
	_spot_timer -= delta
	if _spot_timer <= 0.0:
		_spot_timer = 1.0
		_store_spot()
		_update_area_level()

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
	_shift_loose(moved)
	_last_safe -= moved
	collision.shift(shift, new_offset)
	_set_offset(new_offset)
	clipmap.follow(player.global_position)

## Moves everything that stands loose in the scene (the player, rifts, foes, loot).
func _shift_loose(moved: Vector3) -> void:
	for child in get_children():
		if child is Node3D and child != clipmap and child != collision and child != streamer and child != sim and child != flora and child != grass and child != swamp_air and child != bridges and child != holdings and child != towns and child != rail and not child is DirectionalLight3D and child != atmosphere:
			(child as Node3D).global_position -= moved

## Height of the water over a local point, or NAN out of it (WaterWakes).
func surface_at(pos: Vector3) -> float:
	var y := world.water_at(pos.x + offset.x, pos.z + offset.y)
	return y if pos.y < y - 0.08 else NAN

## Movement multiplier at a local point (WaterBuilder.wading_factor).
func slow_at(pos: Vector3) -> float:
	var y := surface_at(pos)
	return 1.0 if is_nan(y) else lerpf(WADE_SLOW.x, WADE_SLOW.y, clampf((y - pos.y) / WADE_DEPTH, 0.0, 1.0))

func _store_spot() -> void:
	var a := player_world_position()
	if rail and rail.riding:
		a = rail.boarded_at()
	GameState.world_spot = {"x": world.wrap_x(a.x), "y": a.y, "z": a.z, "yaw": player.rotation.y,
		"time": atmosphere.time_of_day if atmosphere else START_TIME}
	if sim:
		GameState.world_sim = sim.save_state()

func _exit_tree() -> void:
	AreaLevel.world_level = 0
	if WaterBuilder.open_world == self:
		WaterBuilder.open_world = null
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
	var target := rail.clear_spot(towns.clear_spot(holdings.clear_spot(_walkable_near(world.from_pixel(px)))))
	await fade(1.0, 0.25)
	target.y = world.ground_at(target.x, target.z) + 0.3
	stand_at(target)
	SaveManager.save_game()
	await get_tree().create_timer(0.2).timeout
	fade(0.0, 0.4)

## Darkens (1) or clears (0) the view.
func fade(to: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", to, seconds)
	await tw.finished

## Puts the player at a point in world metres, far or near, with everything
## round it built.
func stand_at(target: Vector3) -> void:
	rifts.clear()
	wilds.clear()
	ruins.clear()
	meteors.clear()
	roamers.clear()
	critters.clear()
	quest_sites.clear()
	shrines.clear()
	var new_offset := _shift_for(target)
	# Loot left lying stays where it fell.
	_shift_loose(Vector3(new_offset.x - offset.x, 0.0, new_offset.y - offset.y))
	_set_offset(new_offset)
	var local := target - _offset3()
	collision.build_now(local)
	clipmap.follow(local)
	_load_around(target)
	player.global_position = local
	player.velocity = Vector3.ZERO
	_last_safe = local
	_store_spot()
	_update_area_level()
