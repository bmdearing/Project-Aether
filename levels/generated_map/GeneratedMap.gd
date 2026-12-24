extends Node3D
class_name GeneratedMap
## Builds a Map from MapGraph's room-connection graph. Generation runs off
## the global RNG seeded with map_seed, so the same seed rebuilds the same
## layout and enemy spawns - that's how a map left through a portal comes
## back (capture_state()/_apply_restore()). Geometry stays simple BoxMesh/PlaneMesh
## pieces; the Figment's MapTileset style supplies their materials, the
## atmosphere, and the doodads RoomDresser places in each room.
##
## Player/enemies are spawned in code (positions depend on the generated
## layout, unknown until _ready()); the UI suite is static-equivalent,
## instantiated after the Player so its player-group lookups succeed.

## Dungeon (ROOMS) layout: rooms of varied rectangular size, centred in
## their grid cells and joined by walled corridors from doorway to doorway.
## Every floor is flat - the Vault used to have a jump gap that trapped bosses.
const CELL_SIZE := 30.0
## Per-axis footprint range of an ordinary room; the start room is smaller,
## the Vault (boss room) larger.
const ROOM_SIZE := Vector2(15.0, 23.0)
const START_ROOM_SIZE := 14.0
const BOSS_ROOM_SIZE := 27.0
const WALL_HEIGHT := 5.0
const WALL_THICKNESS := 0.6
const DOORWAY_WIDTH := 4.0
const CORRIDOR_WIDTH := 4.0
## Rooms at least this big on both axes may get four pillars.
const PILLAR_ROOM_MIN := 18.0
const PILLAR_CHANCE := 0.6
const PILLAR_SIZE := 1.4
## Second enemy pack in rooms with at least this much floor area.
const BIG_ROOM_AREA := 380.0
## Boss room: the altar (where the completion portal opens) sits this far
## in from the wall opposite the entrance.
const ALTAR_INSET := 4.5
const ALTAR_RADIUS := 2.4
## Indoor rooms and corridors are roofed. Visual only: a collider would bake
## into the navmesh as a roof island and catch downward floor rays.
const CEILING_THICKNESS := 0.5
const CEILING_LAYER := 3

## Fallback colours, used only when no MapTileset style loads.
const ROOM_FLOOR_COLORS := [
	Color(0.16, 0.14, 0.12),
	Color(0.14, 0.16, 0.15),
	Color(0.15, 0.14, 0.17),
	Color(0.17, 0.15, 0.13),
]
const VAULT_FLOOR_COLOR := Color(0.32, 0.24, 0.06)
const WALL_COLOR := Color(0.22, 0.2, 0.19)

const MapAtmosphere := preload("res://levels/generated_map/MapAtmosphere.gd")
const PLAYER_SCENE := preload("res://entities/player/Player.tscn")
## "One Vault per Map" guarantees exactly one Figment boss per Map, on the
## boss room (see FigmentBoss.gd).
const FIGMENT_BOSS_SCENE := preload("res://entities/enemies/figment_boss/FigmentBoss.tscn")

## Added after _spawn_player() - Godot readies children before parents,
## so these would find no Player in their own _ready() otherwise.
const UI_SCENES: Array[PackedScene] = [
	preload("res://ui/debug/DebugOverlay.tscn"),
	preload("res://ui/fate_board_editor/FateBoardEditor.tscn"),
	preload("res://ui/inventory/InventoryScreen.tscn"),
	preload("res://ui/abilities/AbilitiesScreen.tscn"),
	preload("res://ui/character_screen/CharacterScreen.tscn"),
	preload("res://ui/map_screen/MapScreen.tscn"),
	preload("res://ui/figment_tree/FigmentTreeScreen.tscn"),
	preload("res://ui/damage_meter/DamageMeterScreen.tscn"),
	preload("res://ui/ability_bar/AbilityBar.tscn"),
	preload("res://ui/player_hud/PlayerHUD.tscn"),
	preload("res://ui/death_screen/DeathScreen.tscn"),
	preload("res://ui/pause_menu/PauseMenu.tscn"),
]

var graph: MapGraph
var layout: MapLayout
## Metres between cell centres - CELL_SIZE for rooms, wider for open layouts.
var cell_size: float = CELL_SIZE
## Walls built inside the playable area (room walls); 0 for open layouts.
var interior_wall_count := 0
var _boss: Enemy
var _terrain: TerrainBuilder
## City (STREETS) geometry, spawn points and counts.
var streets: StreetBuilder
var journey: JourneyBuilder
var interior: InteriorBuilder
## Populated as rooms are spawned - used by tests to sanity-check spawn
## positions against actual room bounds without duplicating the layout
## math in the test script.
var last_player_spawn: Vector3

## v4.7 HUD mob counter: every enemy this map spawned (instance id -> true)
## until it dies, plus the total ever spawned.
var _living_enemies: Dictionary = {}
var _enemies_total: int = 0

var tileset: MapTileset
var _floor_mat: Material
var _wall_mat: Material
var _dresser: RoomDresser
## Skirting, raised-floor lips and floor decals (styles with a floor kit), or null.
var _floor_kit: FloorKitBuilder

var map_seed: int
var tileset_id: String = ""
## Enemies are identified across a portal trip by spawn order.
var _next_spawn_index := 0
var _dead_spawn_indices: Array[int] = []
var _portal: Portal
## Rooms layout: cell -> Vector2 half-extents (x, z) of that room.
var room_half: Dictionary = {}
## Rooms and canyon layouts: cell -> floor height of a raised room or basin;
## open fields: of a terrace (absent = 0). Rooms also keep
## cell -> wall height of a room taller than the style's.
var room_floor: Dictionary = {}
var room_wall_height: Dictionary = {}
## The Figment's secret room, or null when none fit.
var secret: SecretRoomBuilder
## Where the portal home opens when the Figment's boss dies.
var boss_portal_point: Vector3
## Where it actually opened: moved off the boss's body and loot (saved, so a
## portal return finds it in the same place).
var completion_portal_point: Vector3
var _completion_portal: Portal
var _portal_player_position: Vector3
var _portal_player_yaw: float
## Set when the boss's completion portal was the one taken, so the trip back
## lands beside it instead of at the map start.
var _left_by_completion_portal := false

func _ready() -> void:
	add_to_group("generated_map")
	# Standalone (F6) launch: no MainMenu/save ran, so GameState is still defaults.
	GameState.initialize_standalone()
	var restore: Dictionary = GameState.portal_map_state if GameState.returning_through_portal else {}
	GameState.returning_through_portal = false
	if restore.is_empty():
		GameState.portal_map_state = {}
		GameState.portals_opened = 0
	elif restore.get("figment", {}) is Dictionary and not restore.get("figment", {}).is_empty():
		GameState.active_map = ItemSerializer.from_dict(restore["figment"]) as FigmentItem

	map_seed = int(restore.get("seed", randi()))
	seed(map_seed)
	_apply_tileset(_pick_tileset(restore.get("tileset_id", "")))
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.figment_completed.connect(_on_figment_completed)
	layout = MapLayout.for_tileset(tileset)
	cell_size = layout.cell_size
	graph = layout.generate_graph()
	_build_layout()
	_spawn_player()
	_spawn_enemies()
	_spawn_league_encounters()
	_spawn_chests()
	_spawn_barrels()
	_bake_navigation()
	randomize()
	if not restore.is_empty():
		_apply_restore(restore)
	if restore.is_empty():
		DamageMeter.start_map(MapTileset.display_name_of(tileset_id))
	_spawn_ui()
	_emit_enemy_count()  # HUD is up now (added by _spawn_ui())
	if not restore.is_empty():
		EventBus.portal_returned.emit()

## The active Figment's rolled style; a random one for Figments rolled
## before styles existed, or a standalone launch.
func _build_layout() -> void:
	match layout.kind:
		MapLayout.Kind.ROOMS:
			if InteriorBuilder.wanted(tileset) and _dresser:
				interior = InteriorBuilder.new(self)
			_roll_room_sizes()
			_roll_room_floors()
			if interior:
				room_wall_height[graph.vault_cell] = interior.vault_height(layout.wall_height)
			_plan_stairs()
			secret = SecretRoomBuilder.plan_in_rooms(self)
			_plan_league_sites(_league_candidates_rooms())
			_plan_flooded_rooms()
			for cell in graph.rooms:
				_build_room(graph.rooms[cell])
			_build_corridors()
			if interior:
				interior.lay_way()
			if _floor_kit:
				_floor_kit.finish()
			if water:
				water.build([], null)
		MapLayout.Kind.OPEN_FIELD:
			if layout.rivers + layout.streams > 0 or tileset.flooded or tileset.sea_sides > 0 or tileset.pools_per_cell.y > 0:
				water = WaterBuilder.new(self)
				water.plan(graph, cell_size, layout.rivers, layout.streams)
				water.plan_sea(graph, cell_size, tileset.flooded, tileset.sea_sides, tileset.sea_band, tileset.sea_wade_slow)
			_roll_field_terraces()
			if tileset.park_walks:
				park = ParkBuilder.new(self)
				park.plan()
			_plan_organic(false)
			if water:
				water.plan_pools(graph, cell_size, tileset.pools_per_cell, tileset.pool_radius, func(c: Vector2i) -> float: return 0.0 if organic else float(room_floor.get(c, 0.0)), _pool_fits)
			_plan_outcrop()
			_plan_league_sites(_league_candidates_open())
			if park:
				park.plan_walks()
			_terrain = TerrainBuilder.new(self, _floor_mat, _wall_mat)
			_terrain.build_open_field(graph, cell_size)
			if park:
				streets = StreetBuilder.new(self, tileset, _dresser, _wall_mat)
				park.build()
			if water:
				water.build(tileset.water_props, _dresser)
				if atmosphere and atmosphere.air:
					atmosphere.air.light_pools(water.spots())
			if tileset.family == "forest" or tileset.tree_line:
				_terrain.build_tree_line(_dresser, tileset, graph, cell_size)
			if journey:
				journey.build()
			_terrain.scatter_doodads(_dresser, tileset, graph, cell_size, layout.scatter_per_cell, _cell_to_world(graph.start_cell))
			if secret:
				secret.build_outcrop()
			var dune_crest := _cell_to_world(graph.vault_cell) + Vector3(0, 0.05, 0) if park or _has_boss_landmark() else _terrain.build_dais(_cell_to_world(graph.vault_cell), 1.6, _floor_mat)
			boss_portal_point = dune_crest
			_spawn_vault_boss(dune_crest)
		MapLayout.Kind.STREETS:
			streets = StreetBuilder.new(self, tileset, _dresser, _wall_mat)
			streets.build(graph, cell_size)
			for site in streets.league_squares:
				league_sites.append(site)
			if streets.secret_cell in graph.rooms:
				secret = SecretRoomBuilder.plan_outcrop(self, _cell_to_world(streets.secret_cell), false)
				secret.build_outcrop()
			var court := _cell_to_world(graph.vault_cell)
			boss_portal_point = court
			_spawn_vault_boss(court)
		MapLayout.Kind.CANYON:
			_terrain = TerrainBuilder.new(self, _floor_mat, _wall_mat)
			_roll_room_floors()
			_plan_organic(true)
			_plan_outcrop()
			_plan_league_sites(_league_candidates_open())
			_terrain.build_canyon(graph, cell_size)
			if journey:
				journey.build()
			_terrain.scatter_doodads(_dresser, tileset, graph, cell_size, layout.scatter_per_cell, _cell_to_world(graph.start_cell))
			if secret:
				secret.build_outcrop()
			var mesa := _cell_to_world(graph.vault_cell) + Vector3(0, 0.05, 0) if _has_boss_landmark() else _terrain.build_dais(_cell_to_world(graph.vault_cell), 2.0, _wall_mat)
			boss_portal_point = mesa
			_spawn_vault_boss(mesa)
		MapLayout.Kind.CAVERN:
			_terrain = TerrainBuilder.new(self, _floor_mat, _wall_mat)
			_roll_room_floors()
			_plan_organic(true, true)
			_plan_cavern_pools()
			_plan_outcrop()
			_plan_league_sites(_league_candidates_open())
			_terrain.build_cavern(graph, cell_size)
			if water:
				water.build(tileset.water_props, _dresser)
			_build_cavern_lights()
			# The Vault: an altar on the far side of its chamber from the way in.
			var vault := _cell_to_world(graph.vault_cell)
			var way_in: Vector2i = graph.rooms[graph.vault_cell].connections[0]
			var back := vault - _cell_to_world(way_in)
			back.y = 0.0
			back = back.normalized() if back.length() > 0.1 else Vector3.FORWARD
			var altar := vault + back * 5.0
			if not in_field(altar, OrganicField.VAULT_MIN_R * 0.25):
				altar = vault
			if journey:
				journey.build()
			if _has_boss_landmark():
				altar = vault
				back = Vector3.ZERO
			else:
				_add_altar(altar)
			boss_portal_point = altar
			_terrain.scatter_doodads(_dresser, tileset, graph, cell_size, layout.scatter_per_cell, _cell_to_world(graph.start_cell))
			if secret:
				secret.build_outcrop()
			_spawn_vault_boss(vault - back * 2.0 + Vector3(0, 0.05, 0))

## ---- Navigation ----------------------------------------------------------
## The walkable surface, baked from the map's static colliders (floors,
## walls, terrain, doodad trunks) on a worker thread while the loading screen
## is up. Enemies path on it (Enemy._nav_direction()).
const NAV_CELL := 0.3
const NAV_AGENT_RADIUS := 0.5
const NAV_AGENT_HEIGHT := 1.8
const NAV_MAX_CLIMB := 0.6
const NAV_MAX_SLOPE := 50.0

var nav_region: NavigationRegion3D
var _region_added_frame := 0
var _bake_relay: RefCounted
signal navigation_ready

func _bake_navigation() -> void:
	var map := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, NAV_CELL)
	NavigationServer3D.map_set_cell_height(map, NAV_CELL)
	var navmesh := NavigationMesh.new()
	navmesh.cell_size = NAV_CELL
	navmesh.cell_height = NAV_CELL
	navmesh.agent_radius = NAV_AGENT_RADIUS
	navmesh.agent_height = NAV_AGENT_HEIGHT
	navmesh.agent_max_climb = NAV_MAX_CLIMB
	navmesh.agent_max_slope = NAV_MAX_SLOPE
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 0xFFFFFFFF & ~(1 << (CEILING_LAYER - 1))
	nav_region = NavigationRegion3D.new()
	nav_region.name = "Navigation"
	add_child(nav_region)
	_region_added_frame = Engine.get_physics_frames()
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(navmesh, source, self)
	# Held here: a Callable doesn't keep its RefCounted object alive.
	_bake_relay = _BakeRelay.new(self, navmesh)
	NavigationServer3D.bake_from_source_geometry_data_async(navmesh, source, _bake_relay.done)

## Carries the bake result back without holding the map: a map freed
## mid-bake (leaving it quickly, tests) must not get the callback.
class _BakeRelay extends RefCounted:
	var _map: WeakRef
	var _navmesh: NavigationMesh
	func _init(map: Node, navmesh: NavigationMesh) -> void:
		_map = weakref(map)
		_navmesh = navmesh
	func done() -> void:
		var map: Object = _map.get_ref()
		if map:
			map.call_deferred("_on_navigation_baked", _navmesh)

func _on_navigation_baked(navmesh: NavigationMesh) -> void:
	if not is_instance_valid(nav_region):
		return
	# A navmesh assigned in the region's first frame or two never got built
	# by the NavigationServer (the region stayed empty, so enemies had no
	# paths); a bake that finishes that quickly waits a couple of frames.
	while Engine.get_physics_frames() - _region_added_frame < 3:
		await get_tree().physics_frame
	if not is_instance_valid(nav_region):
		return
	nav_region.navigation_mesh = navmesh
	navigation_ready.emit()

func _spawn_vault_boss(pos: Vector3) -> void:
	_boss = FIGMENT_BOSS_SCENE.instantiate()
	_boss.profile_id = FigmentBoss.pick_profile_id()  # seeded, so a portal return rebuilds the same boss
	_spawn_enemy(_boss, pos)

func get_living_enemy_count() -> int:
	return _living_enemies.size()

func get_total_enemy_count() -> int:
	return _enemies_total

func has_boss() -> bool:
	return is_instance_valid(_boss)

func _pick_tileset(saved_id: String = "") -> MapTileset:
	tileset_id = saved_id
	if tileset_id == "":
		tileset_id = GameState.active_map.tileset_id if GameState.active_map else ""
	var style := MapTileset.load_style(tileset_id)
	if style == null:
		tileset_id = MapTileset.random_id()
		style = MapTileset.load_style(tileset_id)
	# Completion (FigmentProgress) is recorded against the style actually built.
	if GameState.active_map and GameState.active_map.tileset_id != tileset_id:
		GameState.active_map.tileset_id = tileset_id
	return style

## ---- Portals -----------------------------------------------------------

## Opens (or moves) the portal to the Hub in front of the player.
func open_portal() -> bool:
	if Constants.MAX_PORTALS >= 0 and GameState.portals_opened >= Constants.MAX_PORTALS:
		return false
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return false
	if is_instance_valid(_portal):
		_portal.queue_free()
	_portal_player_position = player.global_position
	_portal_player_yaw = player.rotation.y
	var pos := _ground_point(_clear_portal_spot(player), player.global_position.y)
	_portal = _add_portal(pos)
	GameState.portals_opened += 1
	EventBus.portal_opened.emit(pos)
	return true


## PORTAL_DISTANCE ahead of the player, or, when a wall or prop is in the
## way, the first of the other three directions with room (the roomiest one
## if none has). A portal used to land inside the wall you faced.
func _clear_portal_spot(player: Player) -> Vector3:
	var forward := -player.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length() > 0.01 else Vector3.FORWARD
	var space := get_world_3d().direct_space_state
	var origin := player.global_position + Vector3.UP * 1.0
	var need := PORTAL_DISTANCE + Portal.RADIUS
	var best_dir := forward
	var best_room := -1.0
	for turn in [0.0, PI / 2.0, -PI / 2.0, PI]:
		var dir := forward.rotated(Vector3.UP, turn)
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * need, 1)
		query.exclude = [player.get_rid()]
		var hit := space.intersect_ray(query)
		var room := need if hit.is_empty() else origin.distance_to(hit["position"])
		if room >= need:
			return player.global_position + dir * PORTAL_DISTANCE
		if room > best_room:
			best_room = room
			best_dir = dir
	return player.global_position + best_dir * maxf(best_room - Portal.RADIUS - 0.2, 0.0)
const PORTAL_DISTANCE := 2.5
const GROUND_PROBE_UP := 2.0
const GROUND_PROBE_DOWN := 6.0

## Floor height under pos (probing from above it, so a raised floor is found
## too); fallback_y when there's no floor there, e.g. at a ledge.
func _ground_point(pos: Vector3, fallback_y: float) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * GROUND_PROBE_UP, pos + Vector3.DOWN * GROUND_PROBE_DOWN, 1)
	query.collision_mask = 1
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	pos.y = hit["position"].y if hit else fallback_y
	return pos

func _add_portal(pos: Vector3) -> Portal:
	var portal := Portal.new()
	portal.destination = Portal.Destination.HUB
	portal.taken.connect(leave_through_portal.bind(portal))
	add_child(portal)
	portal.global_position = pos
	return portal


## The boss's death completes the Figment and opens a portal home: the boss
## room's altar, or the top of the dais in open layouts, unless the boss fell
## near it, then a clear spot well away from the body and its loot.
## It doesn't count toward the portal limit.
func _on_figment_completed(_figment: FigmentItem) -> void:
	var spot := boss_portal_point
	if is_instance_valid(_boss):
		spot = _portal_spot_away_from(_boss.global_position)
	_open_completion_portal.call_deferred(spot)

func _open_completion_portal(spot: Vector3) -> void:
	if is_instance_valid(_completion_portal):
		return
	completion_portal_point = spot
	_completion_portal = _add_portal(spot)

## How far the completion portal opens from where the boss fell.
const PORTAL_CLEAR_OF_BOSS := 7.5
## A candidate floor more than this above/below the death spot (a pit, a
## ledge) is skipped; the foot of a dais is fine.
const PORTAL_MAX_DROP := 3.0

## The altar when it's already clear of `death`; otherwise PORTAL_CLEAR_OF_BOSS
## out from the body, trying the altar's side first, then the player's side,
## then around, skipping walls and drops. The roomiest heading if none fits.
func _portal_spot_away_from(death: Vector3) -> Vector3:
	if _flat(boss_portal_point - death).length() >= PORTAL_CLEAR_OF_BOSS:
		return boss_portal_point
	var preferred := _flat(boss_portal_point - death)
	if preferred.length() < 0.5:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		preferred = _flat(player.global_position - death) if player else Vector3.ZERO
	preferred = preferred.normalized() if preferred.length() > 0.01 else Vector3.FORWARD
	var space := get_world_3d().direct_space_state
	var origin := death + Vector3.UP * 1.0
	var need := PORTAL_CLEAR_OF_BOSS + Portal.RADIUS
	var best := boss_portal_point
	var best_room := -1.0
	for step in [0, 1, -1, 2, -2, 3, -3, 4]:
		var dir := preferred.rotated(Vector3.UP, step * PI / 4.0)
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * need, 1)
		var exclude: Array[RID] = []
		if is_instance_valid(_boss):
			exclude.append(_boss.get_rid())
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		var room := need if hit.is_empty() else origin.distance_to(hit["position"])
		var reach := minf(room - Portal.RADIUS - 0.2, PORTAL_CLEAR_OF_BOSS)
		if reach <= best_room:
			continue
		var spot := _ground_point(death + dir * reach, INF)
		if spot.y == INF or absf(spot.y - death.y) > PORTAL_MAX_DROP:
			continue
		if room >= need:
			return spot
		best_room = reach
		best = spot
	return best

static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
## Saves this map's state and goes to the Hub.
func leave_through_portal(portal: Portal = null) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if portal != null and portal == _completion_portal and player:
		_left_by_completion_portal = true
		_portal_player_position = _beside_portal(portal, player)
		_portal_player_yaw = player.rotation.y
	GameState.portal_map_state = capture_state()
	SaveManager.save_game()
	get_tree().paused = false
	LoadingScreen.change_scene(GameState.HUB_SCENE)

## A step outside the portal on the side the player walked in from, so the
## restored player isn't standing in it and sent straight back.
func _beside_portal(portal: Portal, player: Player) -> Vector3:
	var away := player.global_position - portal.global_position
	away.y = 0.0
	if away.length() < 0.05:
		away = player.global_transform.basis.z
		away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	var spot := portal.global_position + away * (Portal.RADIUS + 1.5)
	return _ground_point(spot, portal.global_position.y)

## JSON-safe snapshot: the seed rebuilds the layout and spawns; on top of
## that go the defeated enemies, the loot on the ground, and the portal.
func capture_state() -> Dictionary:
	var loot := []
	for child in get_children():
		if child.is_queued_for_deletion():
			continue
		if child is LootPickup:
			var pos: Vector3 = child.position
			if child.currency_id != &"":
				loot.append({"currency": String(child.currency_id), "count": child.currency_count, "pos": _vec_to_array(pos)})
			elif child.slate:
				loot.append({"slate": SlateSerializer.to_dict(child.slate), "pos": _vec_to_array(pos)})
			elif child.item:
				var ref = child.item.resource_path if child.item.resource_path != "" else ItemSerializer.to_dict(child.item)
				loot.append({"item": ref, "pos": _vec_to_array(pos)})
		elif child is GoldPickup:
			var pos: Vector3 = child.position
			loot.append({"gold": child.amount, "pos": _vec_to_array(pos)})
	var player_pos: Vector3 = _portal_player_position if is_instance_valid(_portal) or _left_by_completion_portal else last_player_spawn
	return {
		"seed": map_seed,
		"tileset_id": tileset_id,
		"figment": ItemSerializer.to_dict(GameState.active_map) if GameState.active_map else {},
		"dead": _dead_spawn_indices.duplicate(),
		"loot": loot,
		"portal": _vec_to_array(_portal.global_position) if is_instance_valid(_portal) else [],
		"via_completion": _left_by_completion_portal,
		"completion_portal": _vec_to_array(completion_portal_point) if is_instance_valid(_completion_portal) else [],
		"player": _vec_to_array(player_pos),
		"player_yaw": _portal_player_yaw,
		"chests_opened": _opened_chest_indices(),
		"barrels_broken": _broken_barrel_indices(),
		"time_of_day": atmosphere.time_of_day if atmosphere else 0.0,
		"secret": secret.capture() if secret else {},
		"league": _capture_league(),
	}

func _apply_restore(state: Dictionary) -> void:
	# First: a challenge the secret room brings back is culled with the other dead.
	if secret:
		secret.restore(state.get("secret", {}))
	_restore_league(state.get("league", []))
	var dead := {}
	for i in state.get("dead", []):
		dead[int(i)] = true
	for child in get_children():
		if child is Enemy and dead.has(int(child.get_meta(&"spawn_index", -1))):
			_living_enemies.erase(child.get_instance_id())
			_dead_spawn_indices.append(int(child.get_meta(&"spawn_index")))
			remove_child(child)
			child.queue_free()

	for entry in state.get("loot", []):
		var pos := _array_to_vec(entry.get("pos", []))
		if entry.has("gold"):
			var gold: GoldPickup = GOLD_PICKUP_SCENE.instantiate()
			gold.amount = int(entry["gold"])  # saved in Copper
			gold.position = pos
			add_child(gold)
			continue
		var pickup: LootPickup = LootPickup.create()
		if entry.has("currency"):
			pickup.currency_id = StringName(entry["currency"])
			pickup.currency_count = int(entry.get("count", 1))
		elif entry.has("slate"):
			pickup.slate = SlateSerializer.from_dict(entry["slate"])
		else:
			var ref = entry.get("item")
			pickup.item = (load(ref) as Item).duplicate(true) if ref is String else ItemSerializer.from_dict(ref)
		pickup.position = pos
		add_child(pickup)

	if atmosphere and state.has("time_of_day"):
		atmosphere.time_of_day = float(state["time_of_day"])
	var player := get_tree().get_first_node_in_group("player") as Player
	for i in state.get("chests_opened", []):
		if int(i) >= 0 and int(i) < _chests.size():
			_chests[int(i)].set_opened()
	for i in state.get("barrels_broken", []):
		if int(i) >= 0 and int(i) < _barrels.size() and is_instance_valid(_barrels[int(i)]):
			_barrels[int(i)].set_broken()
	var portal_saved: Array = state.get("portal", [])
	var portal_pos := _array_to_vec(portal_saved)
	var completion_saved: Array = state.get("completion_portal", [])
	var completion_spot := _array_to_vec(completion_saved) if completion_saved.size() == 3 else boss_portal_point
	var came_from := completion_spot if state.get("via_completion", false) else portal_pos
	if player:
		player.global_position = _array_to_vec(state.get("player", []))
		player.rotation.y = facing_away(came_from, player.global_position, float(state.get("player_yaw", 0.0)))
	_portal_player_position = _array_to_vec(state.get("player", []))
	_portal_player_yaw = float(state.get("player_yaw", 0.0))
	if portal_saved.size() == 3:
		_portal = _add_portal(portal_pos)
	if _boss != null and (not is_instance_valid(_boss) or _boss.is_queued_for_deletion() or not _boss.is_inside_tree()):
		_open_completion_portal(completion_spot)

const GOLD_PICKUP_SCENE := preload("res://entities/pickups/gold_pickup/GoldPickup.tscn")

## Yaw that faces from `from` towards `at` and beyond (player forward is -Z);
## `fallback` when the two are on top of each other.
static func facing_away(from: Vector3, at: Vector3, fallback: float) -> float:
	var away := Vector2(at.x - from.x, at.z - from.z)
	if away.length() < 0.05:
		return fallback
	return atan2(-away.x, -away.y)

static func _vec_to_array(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

static func _array_to_vec(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a.size() == 3 else Vector3.ZERO

func _exit_tree() -> void:
	AudioManager.play_ambience("")
	if WaterBuilder.current == water:
		WaterBuilder.current = null

## Rivers and streams (open layouts), or null.
var water: WaterBuilder
## Outdoor maps: the day/night clock and the weather, or null.
var atmosphere: MapAtmosphere

func _apply_tileset(style: MapTileset) -> void:
	tileset = style
	if style == null:
		return
	_floor_mat = style.make_floor_material()
	_wall_mat = style.make_wall_material()
	$WorldEnvironment.environment = style.make_environment()
	var sun: DirectionalLight3D = $DirectionalLight3D
	sun.visible = style.sun_energy > 0.0
	sun.light_energy = ShadowLight.directional(style.sun_energy)
	sun.light_color = style.sun_color
	if style.sun_energy > 0.0:
		atmosphere = MapAtmosphere.new()
		atmosphere.name = "Atmosphere"
		atmosphere.setup(style, $WorldEnvironment.environment, sun, map_seed)
		atmosphere.base_ambience = style.ambience_id
		add_child(atmosphere)
	else:
		AudioManager.play_ambience(style.ambience_id)
	_dresser = RoomDresser.new(style, self, WALL_THICKNESS, DOORWAY_WIDTH)
	if FloorKitBuilder.wanted(style):
		_floor_kit = FloorKitBuilder.new(style, self, map_seed)

func _on_enemy_died(enemy: Node) -> void:
	if enemy.has_meta(&"spawn_index"):
		_dead_spawn_indices.append(int(enemy.get_meta(&"spawn_index")))
	if _living_enemies.erase(enemy.get_instance_id()):
		_emit_enemy_count()

func _emit_enemy_count() -> void:
	EventBus.enemy_count_changed.emit(_living_enemies.size(), _enemies_total)

## Each connection becomes a walled corridor between the two rooms' doorways.
## Each pair is built once via a canonical key, not twice from both sides.
func _build_corridors() -> void:
	var built := {}
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		for neighbor in room.connections:
			var key := _pair_key(cell, neighbor)
			if built.has(key):
				continue
			built[key] = true
			_build_corridor(cell, neighbor)

func _pair_key(a: Vector2i, b: Vector2i) -> String:
	var lo := a if (a.x < b.x or (a.x == b.x and a.y < b.y)) else b
	var hi := b if lo == a else a
	return "%s|%s" % [lo, hi]

func _build_corridor(a: Vector2i, b: Vector2i) -> void:
	var d := Vector3(b.x - a.x, 0, b.y - a.y)
	var half_a: Vector2 = room_half[a]
	var half_b: Vector2 = room_half[b]
	var reach_a: float = half_a.x if d.x != 0.0 else half_a.y
	var reach_b: float = half_b.x if d.x != 0.0 else half_b.y
	var floor_a: float = room_floor.get(a, 0.0)
	var floor_b: float = room_floor.get(b, 0.0)
	# The corridor runs on the lower floor; the higher room is a ledge above it.
	var low := minf(floor_a, floor_b)
	var top := maxf(floor_a, floor_b) + layout.wall_height
	var from := _cell_to_world(a) + d * reach_a
	var to := _cell_to_world(b) - d * reach_b
	from.y = low
	to.y = low
	var length := from.distance_to(to)
	var mid := (from + to) / 2.0
	var along_x := d.x != 0.0
	# The floor runs a little into both rooms so there's no seam at the doorway.
	_build_floor(mid, length + 0.6 if along_x else layout.corridor_width, layout.corridor_width if along_x else length + 0.6, 0.0, _random_floor_color())
	if is_indoor():
		var span := layout.corridor_width + WALL_THICKNESS * 2.0
		# Runs between the rooms' outer wall faces; the room ceilings cover the rest.
		var run := maxf(length - WALL_THICKNESS * 2.0, 0.1)
		_build_ceiling(mid, run if along_x else span, span if along_x else run, top - low)
	var side := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	for s in [-1.0, 1.0]:
		_add_wall_segment(mid + side * s * (layout.corridor_width + WALL_THICKNESS) / 2.0, length, along_x, top)
	if _floor_kit:
		for s: float in [-1.0, 1.0]:
			var off := side * s * layout.corridor_width / 2.0
			_floor_kit.add_run(from + d * WALL_THICKNESS + off, to - d * WALL_THICKNESS + off, -side * s)
			_floor_kit.add_cornice(from + d * WALL_THICKNESS + off, to - d * WALL_THICKNESS + off, -side * s, top)
		_floor_kit.dress_corridor(from, to)
	# A doorway taller or shorter than the corridor gets a lintel over the
	# difference, so neither side looks into the void above the other's ceiling.
	for end in [[a, d, reach_a], [b, -d, reach_b]]:
		var cell: Vector2i = end[0]
		var room_top: float = room_floor.get(cell, 0.0) + _wall_height_of(cell)
		if absf(room_top - top) > 0.01:
			var face := _cell_to_world(cell) + (end[1] as Vector3) * (float(end[2]) + WALL_THICKNESS / 2.0)
			var lintel_len := maxf(DOORWAY_WIDTH, layout.corridor_width) + WALL_THICKNESS * 2.0
			_add_wall_segment(face, lintel_len, not along_x, absf(room_top - top), minf(room_top, top))
	if floor_a != floor_b:
		var high := a if floor_a > floor_b else b
		var out := d if high == a else -d
		var reach_high := reach_a if high == a else reach_b
		var centre := _cell_to_world(high)
		var step := centre + out * (reach_high + WALL_THICKNESS)
		var foot := Vector3(step.x, low, step.z)
		if _floor_kit:
			var lip := Vector3(step.x, centre.y, step.z)
			_floor_kit.add_lip(lip - side * layout.corridor_width / 2.0, lip + side * layout.corridor_width / 2.0, out)
		var room_for_stairs := length - WALL_THICKNESS * 2.0 + STAIR_SPILL
		if not (_stairs.has(_pair_key(a, b)) and _build_stairs(foot, out, absf(floor_a - floor_b), room_for_stairs)):
			_add_climb_link(foot + out * 1.0, centre + out * (reach_high - 1.0))
	if tileset and tileset.room_light_energy > 0.0 and length > 6.0:
		var light := OmniLight3D.new()
		light.light_color = tileset.light_color
		light.light_energy = tileset.room_light_energy * 0.8
		light.omni_range = maxf(length * 0.7, 5.0)
		light.position = mid + Vector3(0, layout.wall_height - 1.0, 0)
		_fade_with_distance(light)
		add_child(light)

func _spawn_ui() -> void:
	for scene in UI_SCENES:
		add_child(scene.instantiate())

## A raised room's centre is on its raised floor.
func _cell_to_world(cell: Vector2i) -> Vector3:
	var off: Vector2 = cell_offset.get(cell, Vector2.ZERO)
	return Vector3(cell.x * cell_size + off.x, room_floor.get(cell, 0.0), cell.y * cell_size + off.y)

## Organic layouts keep pools on the low ground (plateaus aren't built yet,
## so this reads their fields), well inside the walkable shape.
func _pool_fits(p: Vector2, r: float) -> bool:
	if organic == null:
		return true
	if not organic.inside(p, r + 2.0):
		return false
	for i in 9:
		var q := p if i == 8 else p + Vector2.from_angle(TAU * i / 8.0) * (r + 1.5)
		if organic.tier_sdf(q, TERRACE_STEP, room_floor) < 0.0:
			return false
	return true

## Inside the walkable ground (always, on grid-built layouts).
func in_field(pos: Vector3, margin: float = 0.0) -> bool:
	return organic == null or organic.inside(Vector2(pos.x, pos.z), margin)

## Organic layouts: one climb link per connection that steps up a tier, where
## the line between the two sites meets the higher plateau's edge, or a few
## metres to the side when that spot is out of bounds or in a river.
func _link_organic_tiers() -> void:
	var cells := graph.rooms.keys()
	cells.sort()
	for cell in cells:
		for n in graph.rooms[cell].connections:
			var fa := float(room_floor.get(cell, 0.0))
			var fb := float(room_floor.get(n, 0.0))
			if fa >= fb - 0.01:
				continue  # linked from the lower end
			var a: Vector2 = organic.sites[cell]
			var b: Vector2 = organic.sites[n]
			var dir := (b - a).normalized()
			var side := Vector2(-dir.y, dir.x)
			for off in [0.0, 3.0, -3.0, 6.0, -6.0, 9.0, -9.0]:
				var a2: Vector2 = a + side * off
				var b2: Vector2 = b + side * off
				if _tier_at(a2) >= fb - 0.01 or _tier_at(b2) < fb - 0.01:
					continue
				var lo := 0.0
				var hi := 1.0
				for i in 18:
					var m := (lo + hi) / 2.0
					if _tier_at(a2.lerp(b2, m)) >= fb - 0.01:
						hi = m
					else:
						lo = m
				var edge := a2.lerp(b2, (lo + hi) / 2.0)
				# Step off square to the plateau's edge (it can cross the line
				# at a slant), so both ends sit clear of the wall.
				var out := _plateau_outward(edge, fb, -dir)
				var low := edge + out * 1.5
				var high := edge - out * 1.5
				if _tier_at(high) < fb - 0.01 or absf(_tier_at(low) - fa) > 0.01:
					continue
				if not organic.inside(low, 1.5) or not organic.inside(high, 1.5):
					continue
				# Clear of the plateau's actual collision, not just its outline.
				if _in_plateau_solid(low, fa, 0.9):
					continue
				if water and _river_bank_between(Vector3(low.x, 0.0, low.y)):
					continue
				_add_climb_link(Vector3(low.x, fa, low.y), Vector3(high.x, fb, high.y))
				break

## Organic layouts: distance from p to the nearest site-to-site corridor line
## (INF on grid-built layouts). Solid clutter keeps off these lines.
func corridor_clearance(p: Vector2) -> float:
	if organic == null:
		return INF
	var best := INF
	for c in organic.corridors:
		best = minf(best, OrganicField._segment_distance(p, organic.sites[c[0]], organic.sites[c[1]]))
	return best

## Outward normal of the nearest plateau edge at height `top` near p
## (`fallback` when none is close).
func _plateau_outward(p: Vector2, top: float, fallback: Vector2) -> Vector2:
	var best := 3.0
	var out := fallback
	for t in terraces:
		if not t.has("poly") or absf(float(t["top"]) - top) > 0.01:
			continue
		var poly: PackedVector2Array = t["poly"]
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var d := OrganicField._segment_distance(p, a, b)
			if d < best:
				best = d
				var along := (b - a).normalized()
				out = Vector2(-along.y, along.x)
	return out

## Within `margin` of a collision piece of any plateau higher than `ground`.
func _in_plateau_solid(p: Vector2, ground: float, margin: float) -> bool:
	for t in terraces:
		if not t.has("pieces") or float(t["top"]) <= ground + 0.01 or not (t["rect"] as Rect2).grow(margin).has_point(p):
			continue
		for piece in t["pieces"]:
			if Geometry2D.is_point_in_polygon(p, piece) or OrganicField.distance_to_loop(p, piece) < margin:
				return true
	return false

## Caverns: flooded chambers (flooded_room_chance) hold a broad shallow pool
## on their floor; raised chambers stay dry.
func _plan_cavern_pools() -> void:
	if tileset == null or tileset.flooded_room_chance <= 0.0:
		return
	var cells := graph.rooms.keys()
	cells.sort()
	for cell in cells:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault or room_floor.has(cell) or randf() >= tileset.flooded_room_chance:
			continue
		if water == null:
			water = WaterBuilder.new(self)
		var c: Vector2 = organic.sites[cell]
		var r := float(organic.site_r[cell]) * randf_range(0.55, 0.75)
		water.pools.append({"centre": c, "radius": r, "surface": WaterBuilder.SHEET_Y})

## Caverns: a soft fill light over every chamber and torches (the style's
## wall lights) on the rock nearby.
func _build_cavern_lights() -> void:
	if tileset == null:
		return
	var ceiling: float = _terrain.cavern_ceiling if _terrain else 10.0
	for cell in graph.rooms:
		var c := _cell_to_world(cell)
		var r: float = organic.site_r[cell]
		if tileset.room_light_energy > 0.0:
			var fill := OmniLight3D.new()
			fill.light_color = tileset.light_color
			fill.light_energy = tileset.room_light_energy
			fill.omni_range = r * 1.9
			fill.position = c + Vector3(0, minf(ceiling - 2.0, 6.5), 0)
			_fade_with_distance(fill)
			add_child(fill)
		if tileset.wall_lights.is_empty() or _dresser == null:
			continue
		var placed := 0
		for attempt in 10:
			if placed >= tileset.lights_per_room:
				break
			var dir := Vector2.from_angle(randf() * TAU)
			var p := Vector2(c.x, c.z)
			# Walk out to the chamber's wall.
			var reach := 0.0
			while reach < r * 1.8 and organic.inside(p + dir * (reach + 1.0), 1.4):
				reach += 1.0
			var at := p + dir * reach
			if reach < 3.0 or absf(_tier_at(at) - c.y) > 0.01 or in_league_site(Vector3(at.x, 0, at.y), 1.0):
				continue
			# Backed onto the rock, facing into the chamber (+X faces in, as in RoomDresser).
			var node := _dresser.place_at(Vector3(at.x, c.y, at.y), tileset.wall_lights.pick_random(), atan2(dir.y, -dir.x), RoomDresser.LIGHT_PROP_SCALE)
			if node == null:
				continue
			var light := FlickerLight.new()
			light.light_color = tileset.light_color
			light.light_energy = tileset.light_energy
			light.omni_range = tileset.light_range
			light.position = RoomDresser.light_spot(node, 2.2)
			node.add_child(light)
			placed += 1

func _tier_at(p: Vector2) -> float:
	return terrace_top(Vector3(p.x, 0.0, p.y), false, false)

## Organic layouts: the walkable shape (OrganicField), or null on grid-built ones.
var organic: OrganicField
## cell -> Vector2 offset of its site from the cell centre (organic layouts).
var cell_offset: Dictionary = {}

## Sets up the OrganicField once the graph, water and terrace heights are
## known: sites move off their cell centres and plateaus stop short of water.
func _plan_organic(canyon: bool, cave: bool = false) -> void:
	if not layout.organic:
		return
	organic = OrganicField.new(graph, cell_size, canyon, cave)
	organic.clip_tiers = tileset != null and (tileset.highland or tileset.flooded)
	if water:
		organic.sea_sides = water.sea_sides
		organic.sea_band = tileset.sea_band if tileset else 0.4
		if not water.channels.is_empty():
			organic.tier_cut = func(p: Vector2) -> float:
				var best := INF
				for c in water.channels:
					best = minf(best, water._distance_to_channel(c, Vector3(p.x, 0.0, p.y)) - float(c["half"]) - 2.5)
				return best
	cell_offset = organic.offsets()
	if JourneyBuilder.wanted(tileset) and _dresser:
		journey = JourneyBuilder.new(self)
		journey.plan()

## The boss stands before its landmark on level ground instead of a dais.
func _has_boss_landmark() -> bool:
	return journey != null and journey.back != Vector2i.ZERO

func _wall_height_of(cell: Vector2i) -> float:
	return room_wall_height.get(cell, layout.wall_height)

## Open layouts: the secret outcrop stands in a cell away from the
## start (and dry), whose packs and chest go elsewhere.
func _plan_outcrop() -> void:
	var cells := _outcrop_cells(7.0)
	if cells.is_empty() and layout.kind == MapLayout.Kind.OPEN_FIELD:  # a narrower way round it (canyons have none)
		cells = _outcrop_cells(3.0)
	if organic:
		var dead_ends := cells.filter(func(c: Vector2i): return graph.rooms[c].connections.size() == 1)
		if not dead_ends.is_empty():
			cells = dead_ends
	if cells.is_empty():
		return
	cells.sort()
	secret = SecretRoomBuilder.plan_outcrop(self, _cell_to_world(cells[randi() % cells.size()]), true)
	# Dunes hide a cave under a mesa instead.
	if layout.kind == MapLayout.Kind.OPEN_FIELD and tileset and tileset.family == "desert":
		secret.access = SecretRoomBuilder.Access.SINKHOLE
	# Elsewhere, half hide in a cave in a rock hill.
	elif randf() < 0.5:
		secret.access = SecretRoomBuilder.Access.CAVE

## Cells an outcrop fits in, leaving way_round metres past it where the way runs through.
func _outcrop_cells(way_round: float) -> Array:
	var cells: Array = []
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault or room.distance_from_start < 2 or room_floor.has(cell):
			continue
		if water and water.is_wet(_cell_to_world(cell), SecretRoomBuilder.OUTCROP_CLEARANCE):
			continue
		if park and cell in park.route:
			continue
		# Organic layouts: room around it, so the rock never plugs the way
		# through; dead ends first.
		# (a dead end needs less room than a cell the way passes through).
		if organic and not in_field(_cell_to_world(cell), SecretRoomBuilder.OUTCROP_HALF + 3.0 if room.connections.size() == 1 else SecretRoomBuilder.OUTCROP_CLEARANCE + way_round):
			continue
		cells.append(cell)
	return cells

## ---- Boundary --------------------------------------------------------------

## Every cell edge with no field cell beyond it: {"cell", "dir" (Vector2i
## out of the field), "mid" (its middle on the ground), "out", "along"
## (Vector3), "sea" (opens onto deep water)}.
func boundary_edges() -> Array[Dictionary]:
	if not _edges.is_empty():
		return _edges
	var cells := graph.rooms.keys()
	cells.sort()
	for cell in cells:
		for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if graph.rooms.has(cell + dir):
				continue
			var out := Vector3(dir.x, 0, dir.y)
			_edges.append({
				"cell": cell, "dir": dir,
				"mid": Vector3(cell.x * cell_size, 0.0, cell.y * cell_size) + out * cell_size / 2.0,
				"out": out, "along": Vector3(absi(dir.y), 0, absi(dir.x)),
				"sea": water != null and water.is_sea_edge(cell, dir, graph),
			})
	return _edges
var _edges: Array[Dictionary] = []

## ---- League sites ----------------------------------------------------------
## Open ground set aside in every Figment for random content (Aether Rifts,
## later league mechanics and events): no doodads, hills, mounds, pillars, chests,
## pools or secret there. Packs still stand in them; content rolled from
## MapEncounters.LEAGUE_TABLE takes a site over. {"cell", "centre", "radius"}.
const LEAGUE_SITES := Vector2i(1, 2)
const LEAGUE_SITE_RADIUS := 7.0
var league_sites: Array[Dictionary] = []
## The encounter built on each site (same order), or null.
var league_nodes: Array[Node3D] = []

func in_league_site(pos: Vector3, margin: float = 0.0) -> bool:
	return league_site_clearance(pos) < margin

## Distance from pos to the edge of the nearest league site (negative inside).
## Flooded maps report none: their islands rise under the sites.
func league_site_clearance(pos: Vector3) -> float:
	return INF if water and water.flooded else measured_site_clearance(pos)

## The same on every map, flooded or not.
func measured_site_clearance(pos: Vector3) -> float:
	var best := INF
	for site in league_sites:
		var c: Vector3 = site["centre"]
		best = minf(best, Vector2(pos.x - c.x, pos.z - c.z).length() - float(site["radius"]))
	return best

## Cells that may hold a site: [cell, radius, weight], bigger rooms heavier.
func _league_candidates_rooms() -> Array:
	var out := []
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault or (secret and secret.host_cell == cell):
			continue
		var half: Vector2 = room_half[cell]
		if minf(half.x, half.y) < 6.0:
			continue
		out.append([cell, minf(LEAGUE_SITE_RADIUS, minf(half.x, half.y) - 2.0), half.x * half.y])
	return out

func _league_candidates_open() -> Array:
	var out := []
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault or room.distance_from_start < 1:
			continue
		var c := _cell_to_world(cell)
		if (secret and secret.blocks(c)) or (park and cell == park.fountain_cell):
			continue
		if water and water.is_wet(c, LEAGUE_SITE_RADIUS):
			continue
		var radius := LEAGUE_SITE_RADIUS
		if organic:
			radius = minf(radius, -organic.field_sdf(Vector2(c.x, c.z)) - 0.5)
			if radius < 4.5:
				continue
		out.append([cell, radius, 1.0])
	return out

## Rolls LEAGUE_SITES of the candidates, weighted, never two side by side,
## and keeps them clear of props.
func _plan_league_sites(candidates: Array) -> void:
	candidates.sort_custom(func(a, b): return a[0] < b[0])
	var want := randi_range(LEAGUE_SITES.x, LEAGUE_SITES.y)
	while league_sites.size() < want and not candidates.is_empty():
		var total := 0.0
		for c in candidates:
			total += float(c[2])
		var r := randf() * total
		var pick: Array = candidates[candidates.size() - 1]
		for c in candidates:
			r -= float(c[2])
			if r <= 0.0:
				pick = c
				break
		var cell: Vector2i = pick[0]
		var radius: float = pick[1]
		var centre := _cell_to_world(cell)
		league_sites.append({"cell": cell, "centre": centre, "radius": radius})
		if _dresser:
			_dresser.reserve(Rect2(Vector2(centre.x, centre.z) - Vector2.ONE * radius, Vector2.ONE * radius * 2.0))
		candidates = candidates.filter(func(c): return absi((c[0] as Vector2i).x - cell.x) + absi((c[0] as Vector2i).y - cell.y) > 1)

func _is_league_cell(cell: Vector2i) -> bool:
	for site in league_sites:
		if site["cell"] == cell:
			return true
	return false

## Content for each site from MapEncounters.LEAGUE_TABLE, which can leave it
## empty. The node gets setup_site(map, site) if it has one.
func _spawn_league_encounters() -> void:
	for site in league_sites:
		var node: Node3D = null
		if not MapEncounters.LEAGUE_TABLE.is_empty():
			node = MapEncounters.create(MapEncounters.roll(MapEncounters.LEAGUE_TABLE), self)
		if node:
			add_child(node)
			node.global_position = site["centre"]
			if node.has_method("setup_site"):
				node.setup_site(self, site)
		league_nodes.append(node)

func _capture_league() -> Array:
	var out := []
	for node in league_nodes:
		out.append(node.capture_state() if is_instance_valid(node) and node.has_method("capture_state") else {})
	return out

func _restore_league(states: Array) -> void:
	for i in mini(states.size(), league_nodes.size()):
		var node := league_nodes[i]
		if is_instance_valid(node) and node.has_method("restore_state") and states[i] is Dictionary:
			node.restore_state(states[i])

## ---- Flooded rooms (rooms layouts) -----------------------------------------
var _flooded_rooms: Dictionary = {}

func _plan_flooded_rooms() -> void:
	if tileset == null or tileset.flooded_room_chance <= 0.0:
		return
	var cells := graph.rooms.keys()
	cells.sort()
	for cell in cells:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault or _is_league_cell(cell) or (secret and secret.host_cell == cell):
			continue
		if randf() < tileset.flooded_room_chance:
			_flooded_rooms[cell] = true
	if not _flooded_rooms.is_empty():
		water = WaterBuilder.new(self)

## Weed and coral on a flooded room's floor.
func _dress_flooded_room(origin: Vector3, half: Vector2) -> void:
	var pool := tileset.water_props.filter(func(s: PackedScene): return s != null and not s.resource_path.to_lower().contains("lily"))
	if pool.is_empty() or _dresser == null:
		return
	for i in randi_range(2, 4):
		for attempt in 6:
			var spot := origin + Vector3(randf_range(-half.x + 1.5, half.x - 1.5), 0, randf_range(-half.y + 1.5, half.y - 1.5))
			if _dresser.place_loose(spot, pool.pick_random()):
				break

## ---- Raised rooms ---------------------------------------------------------
## Rooms and canyon layouts put some rooms (basins) on a plinth RAISED_FLOOR
## up: too high to jump onto, so the corridor or pass ends at a ledge to
## mantle (LedgeClimb). At least one on the way from the start to the Vault
## is raised. Enemies cross the step on a NavigationLink3D (Enemy._climb_link()).
const RAISED_FLOOR := 3.0

func _roll_room_floors() -> void:
	room_floor = {}
	room_wall_height = {}
	var path := _path_to_vault()
	var raised_on_path := false
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault:
			continue
		if randf() < layout.raised_room_chance:
			room_floor[cell] = RAISED_FLOOR
			raised_on_path = raised_on_path or cell in path
	if not raised_on_path and path.size() > 2 and layout.raised_room_chance > 0.0:
		room_floor[path[path.size() / 2]] = RAISED_FLOOR

## ---- Staircases (rooms layouts) -------------------------------------------
## Some steps up to a raised room get a stone staircase down the corridor
## instead of a bare ledge. The first climb on the way to the Vault always
## stays a ledge, so reaching the Vault still takes a mantle. A short
## corridor's flight runs on into the lower room (within the doorway space
## the dresser keeps clear).
const STAIR_CHANCE := 0.5
const STAIR_STEPS := 10
const STAIR_RUN := 0.42
const STAIR_SPILL := 2.8
## Steps are drawn; characters walk a hidden ramp along their nosings.
const STAIR_RAMP_OVERRUN := 0.5
var _stairs: Dictionary = {}

func _plan_stairs() -> void:
	_stairs = {}
	var path := _path_to_vault()
	var ledge_key := ""
	for i in path.size() - 1:
		if float(room_floor.get(path[i + 1], 0.0)) > float(room_floor.get(path[i], 0.0)):
			ledge_key = _pair_key(path[i], path[i + 1])
			break
	for cell in graph.rooms:
		for n in graph.rooms[cell].connections:
			var key := _pair_key(cell, n)
			if key == ledge_key or _stairs.has(key) or is_equal_approx(float(room_floor.get(cell, 0.0)), float(room_floor.get(n, 0.0))):
				continue
			if randf() < STAIR_CHANCE:
				_stairs[key] = true

## A flight from `foot` (the base of the raised room's face) out along
## `out`, rising `rise`. False, building nothing, when it won't fit.
func _build_stairs(foot: Vector3, out: Vector3, rise: float, room: float) -> bool:
	var run := STAIR_STEPS * STAIR_RUN
	if run > room:
		return false
	var width := minf(layout.corridor_width, DOORWAY_WIDTH)
	var side := Vector3(absf(out.z), 0, absf(out.x))
	var step_rise := rise / STAIR_STEPS
	var body := StaticBody3D.new()
	body.name = "Stairs"
	body.add_to_group(&"stairs")
	body.set_meta(&"out", out)
	body.set_meta(&"rise", rise)
	body.set_meta(&"steps", STAIR_STEPS)
	body.set_meta(&"run", STAIR_RUN)
	add_child(body)
	body.global_position = foot
	for i in STAIR_STEPS:
		var top := (i + 1) * step_rise
		var near := (STAIR_STEPS - 1 - i) * STAIR_RUN
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = side * width + Vector3.UP * top + out.abs() * (STAIR_RUN + 0.02)
		mesh.mesh = box
		mesh.material_override = _wall_mat if _wall_mat else _plain_material(WALL_COLOR)
		mesh.position = out * (near + STAIR_RUN / 2.0) + Vector3.UP * (top / 2.0 - 0.01)
		body.add_child(mesh)
	var far := out * (run + STAIR_RAMP_OVERRUN)
	var half_w := side * width / 2.0
	var wedge := ConvexPolygonShape3D.new()
	wedge.points = PackedVector3Array([
		far - half_w, far + half_w,
		-half_w, half_w,
		-half_w + Vector3.UP * rise, half_w + Vector3.UP * rise,
	])
	var collision := CollisionShape3D.new()
	collision.shape = wedge
	body.add_child(collision)
	return true

## Cells from the start to the Vault, both included.
func _path_to_vault() -> Array[Vector2i]:
	var came_from := {graph.start_cell: graph.start_cell}
	var queue: Array[Vector2i] = [graph.start_cell]
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		if current == graph.vault_cell:
			break
		for n in graph.rooms[current].connections:
			if not came_from.has(n):
				came_from[n] = current
				queue.append(n)
	var path: Array[Vector2i] = []
	if not came_from.has(graph.vault_cell):
		return path
	var c := graph.vault_cell
	while c != graph.start_cell:
		path.push_front(c)
		c = came_from[c]
	path.push_front(graph.start_cell)
	return path

## The solid block under a raised room's floor, out to its walls' outer
## faces, so a doorway onto it shows a climbable step.
func _build_plinth(origin: Vector3, half: Vector2) -> void:
	var size := Vector3(half.x * 2.0 + WALL_THICKNESS * 2.0, origin.y, half.y * 2.0 + WALL_THICKNESS * 2.0)
	var body := StaticBody3D.new()
	body.position = Vector3(origin.x, origin.y / 2.0 - 0.02, origin.z)
	add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _wall_mat if _wall_mat else _plain_material(WALL_COLOR)
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

## Enemies' way up and down a step: from the floor in front of it to just
## past its edge. Links sit on their own navigation layer, which bosses
## leave out of their paths (Enemy.nav_layers()), so a boss never climbs or
## drops off its level.
const CLIMB_LINK_LAYER := 2

func _add_climb_link(low_point: Vector3, high_point: Vector3) -> void:
	var link := NavigationLink3D.new()
	link.bidirectional = true
	link.navigation_layers = 1 << (CLIMB_LINK_LAYER - 1)
	add_child(link)
	link.global_position = Vector3.ZERO
	link.start_position = low_point
	link.end_position = high_point

## ---- Terraces (open layouts) ----------------------------------------------
## Solid blocks whose tops stand above the ground: raised canyon basins,
## field terraces, street causeways. {"rect": Rect2 (XZ), "top": float}.
var terraces: Array[Dictionary] = []
## Hills (TerrainBuilder.build_hills): {"centre": Vector2, "ground", "footprint",
## "height", "r" (the sphere's radius)}.
var hills: Array[Dictionary] = []
## The Park's walks and everything along them, or null.
var park: ParkBuilder
## Grassy banks on open-field terrace sides (EmbankmentBuilder), or null.
var embankments: EmbankmentBuilder

## The ground height at pos: the highest terrace top (0 off every terrace),
## raised by any hill there unless with_hills is false. For dropping props,
## chests and packs onto the right level.
func terrace_top(pos: Vector3, with_hills: bool = true, with_banks: bool = true) -> float:
	var top := 0.0
	var p := Vector2(pos.x, pos.z)
	for t in terraces:
		if (t["rect"] as Rect2).has_point(p) and (not t.has("poly") or Geometry2D.is_point_in_polygon(p, t["poly"])):
			top = maxf(top, float(t["top"]))
	if with_banks and embankments:
		top = maxf(top, embankments.height_at(Vector2(pos.x, pos.z)))
	if with_hills:
		for h in hills:
			var d := Vector2(pos.x, pos.z).distance_to(h["centre"])
			var footprint: float = h["footprint"]
			if d < footprint:
				var r: float = h["r"]
				top = maxf(top, float(h["ground"]) + float(h["height"]) - (r - sqrt(r * r - d * d)))
	return top

## A climbable block from below the ground up to `top`, its top paved with
## the floor material.
func _build_terrace(rect: Rect2, top: float) -> void:
	terraces.append({"rect": rect, "top": top})
	var centre := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var size := Vector3(rect.size.x, top + 0.5, rect.size.y)
	var body := StaticBody3D.new()
	body.position = centre + Vector3(0, top / 2.0 - 0.25 - 0.02, 0)
	add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _wall_mat if _wall_mat else _plain_material(WALL_COLOR)
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	_build_floor(centre + Vector3(0, top, 0), rect.size.x, rect.size.y, 0.0, ROOM_FLOOR_COLORS[0])

## Open fields climb in terraces toward the Vault: cells TERRACE_TIERS
## steps from the far end stand TERRACE_STEP higher per step, so every way
## to the Vault crosses a ledge to mantle. The Vault's tier is one flat level.
const TERRACE_STEP := 2.0
const TERRACE_TIERS := 2

func _roll_field_terraces() -> void:
	room_floor = {}
	var far: int = graph.rooms[graph.vault_cell].distance_from_start
	var first := maxi(2, far - TERRACE_TIERS)
	for cell in graph.rooms:
		var tier := clampi(graph.rooms[cell].distance_from_start - first + 1, 0, TERRACE_TIERS)
		if tier > 0:
			room_floor[cell] = tier * TERRACE_STEP

## A terrace cell's block: the whole cell, less the sides a river or stream
## runs along (those leave a ravine for the water).
func terrace_rect(cell: Vector2i) -> Rect2:
	var h := cell_size / 2.0
	var lo := Vector2(cell.x * cell_size - h, cell.y * cell_size - h)
	var hi := lo + Vector2.ONE * cell_size
	if water:
		for c in water.channels:
			var clear := cell_size * WaterBuilder.MEANDER + float(c["half"]) + 1.2
			# A channel on boundary i runs between rows (or columns) i and i + 1.
			var axis := 0 if c["axis"] == "x" else 1
			var index: int = c["index"]
			if index == cell[axis]:
				hi[axis] -= clear
			elif index + 1 == cell[axis]:
				lo[axis] += clear
	return Rect2(lo, hi - lo)

## Links up every dry terrace face between neighbouring cells, at a random
## point along the shared side.
func _link_terraces() -> void:
	for cell in graph.rooms:
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n: Vector2i = cell + d
			if not graph.rooms.has(n):
				continue
			var fa: float = room_floor.get(cell, 0.0)
			var fb: float = room_floor.get(n, 0.0)
			_link_out_of_ravine(cell, n, Vector3(d.x, 0, d.y))
			if is_equal_approx(fa, fb):
				continue
			var high: Vector2i = cell if fa > fb else n
			var out := Vector3(d.x, 0, d.y) * (1.0 if high == cell else -1.0)
			var face := _cell_to_world(high) + out * cell_size / 2.0
			var rect := terrace_rect(high)
			if not rect.grow(0.05).has_point(Vector2(face.x, face.z)):
				continue  # water runs along this side
			var along := Vector3(absf(out.z), 0, absf(out.x))
			# Ridges and their fins close off the face's ends where the field's
			# edge is beside it; a link there stays in the open middle.
			var lo_shift := -0.3 * cell_size
			var hi_shift := 0.3 * cell_size
			var side := Vector2i(roundi(along.x), roundi(along.z))
			var open_half := cell_size / 2.0 - TerrainBuilder.RIDGE_FIN_REACH - 1.5
			if not (graph.rooms.has(cell + side) and graph.rooms.has(n + side)):
				hi_shift = minf(hi_shift, open_half)
			if not (graph.rooms.has(cell - side) and graph.rooms.has(n - side)):
				lo_shift = maxf(lo_shift, -open_half)
			var bank_run := 0.0
			var bank: Dictionary = embankments.face_for(rect, Vector2(out.x, out.z)) if embankments else {}
			if not bank.is_empty():
				# Banked sides: a walkable stretch needs no link; otherwise it goes at the cliffiest spot.
				var spot: Array = embankments.link_spot(bank)
				if spot.is_empty():
					continue
				var centre_along := face.x if int(bank["axis"]) == 0 else face.z
				var at: float = clampf(spot[0], centre_along + lo_shift, centre_along + hi_shift)
				face = Vector3(at, 0, face.z) if int(bank["axis"]) == 0 else Vector3(face.x, 0, at)
				bank_run = spot[1]
			else:
				var shifted := face + along * randf_range(lo_shift, hi_shift)
				var top := shifted - out * 1.1
				if rect.grow(-1.0).has_point(Vector2(top.x, top.z)) and not (water and water.is_wet(shifted + out * 1.1, 1.0)):
					face = shifted
			var low := Vector3(face.x, minf(fa, fb), face.z) + out * (1.1 + bank_run)
			if water and water.is_wet(low, 1.0):
				continue
			_add_climb_link(low, Vector3(face.x, maxf(fa, fb), face.z) - out * 1.1)

## A stream or river between two cells cuts both terraces back to a ravine at
## ground level. The face-to-face links skip that side, so each raised side
## gets its own link down into the ravine (beside the water, at a ford on a
## river), or a terrace ringed by water would have no way up.
func _link_out_of_ravine(a: Vector2i, b: Vector2i, a_to_b: Vector3) -> void:
	if water == null:
		return
	for side in [[a, a_to_b], [b, -a_to_b]]:
		var cell: Vector2i = side[0]
		var out: Vector3 = side[1]
		var top: float = room_floor.get(cell, 0.0)
		if top <= 0.0:
			continue
		var rect := terrace_rect(cell)
		var centre := _cell_to_world(cell)
		var edge := Vector3(centre.x, 0.0, centre.z) + out * cell_size / 2.0
		if rect.grow(0.05).has_point(Vector2(edge.x, edge.z)):
			continue  # no water on this side
		var along := Vector3(absf(out.z), 0, absf(out.x))
		var reach := (rect.end.x - centre.x) if out.x > 0.0 else (centre.x - rect.position.x) if out.x < 0.0 \
				else (rect.end.y - centre.z) if out.z > 0.0 else (centre.z - rect.position.y)
		for attempt in 8:
			var shift := randf_range(-0.25, 0.25) * cell_size
			var face := Vector3(centre.x, 0.0, centre.z) + out * reach + along * shift
			var low := face + out * 1.1
			if water.is_wet(low, 0.0) and not water.wading_at(low):
				continue
			if _river_bank_between(low):
				continue
			_add_climb_link(low, face - out * 1.1 + Vector3.UP * top)
			break

## On a deep river away from its fords (behind its bank walls).
func _river_bank_between(p: Vector3) -> bool:
	for c in water.channels:
		if c["deep"] and water._distance_to_channel(c, p) <= float(c["half"]) + 0.6 and not water._at_ford(c, water._along(c, p)):
			return true
	return false

## Footprints are rolled up front so corridors know where each room's walls are.
func _roll_room_sizes() -> void:
	room_half = {}
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		var size := Vector2(randf_range(layout.room_size.x, layout.room_size.y), randf_range(layout.room_size.x, layout.room_size.y))
		if room.is_start:
			size = Vector2.ONE * minf(START_ROOM_SIZE, layout.room_size.y)
		elif room.is_vault:
			size = Vector2.ONE * layout.boss_room_size
		room_half[cell] = size / 2.0

func _build_room(room: MapGraph.RoomData) -> void:
	var origin := _cell_to_world(room.cell)
	var half: Vector2 = room_half[room.cell]
	_build_floor(origin, half.x * 2.0, half.y * 2.0, 0.0, VAULT_FLOOR_COLOR if room.is_vault else _random_floor_color())
	if origin.y > 0.0:
		_build_plinth(origin, half)
	var wall_h := _wall_height_of(room.cell)

	if is_indoor():
		_build_ceiling(origin, half.x * 2.0 + WALL_THICKNESS * 2.0, half.y * 2.0 + WALL_THICKNESS * 2.0, wall_h)

	var open_sides: Array = []
	for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var neighbor: Vector2i = room.cell + dir
		var connected: bool = room.connections.has(neighbor)
		var opening := Vector3.ZERO
		if secret and secret.host_cell == room.cell and secret.host_dir == dir:
			opening = secret.opening
		_build_wall_side(origin, half, dir, connected, wall_h, opening)
		if _floor_kit:
			_skirt_room_side(origin, half, dir, DOORWAY_WIDTH if connected else (opening.x if opening.y < 0.1 else 0.0), DOORWAY_WIDTH if connected else 0.0, origin.y + wall_h)
		if connected:
			open_sides.append(dir)
	if secret and secret.host_cell == room.cell:
		secret.build(origin, half)
	if _floor_kit:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_floor_kit.add_pier(origin + Vector3(corner.x * half.x, 0, corner.y * half.y), -corner, origin.y + wall_h)

	if room.is_vault:
		_build_boss_room(origin, half, open_sides)
	elif minf(half.x, half.y) * 2.0 >= minf(PILLAR_ROOM_MIN, layout.room_size.y - 1.0) and randf() < layout.pillar_chance and not (secret and secret.host_cell == room.cell) and not _is_league_cell(room.cell):
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_add_pillar(origin + Vector3(corner.x * half.x * 0.5, 0, corner.y * half.y * 0.5))
	if layout.cave_walls and not room.is_vault:
		_add_outcrops(origin, half, open_sides)
	if _flooded_rooms.has(room.cell):
		water.add_room_sheet(Rect2(Vector2(origin.x, origin.z) - half, half * 2.0), origin.y, WaterBuilder.WADE_SLOW + 0.1)
	if _dresser:
		_dresser.dress(origin, half, open_sides, room.is_vault)
	if _flooded_rooms.has(room.cell):
		_dress_flooded_room(origin, half)
	if _floor_kit and not _flooded_rooms.has(room.cell):
		_floor_kit.dress_room(origin, half, room.is_vault)
	if tileset and tileset.room_light_energy > 0.0:
		var fill := OmniLight3D.new()
		fill.light_color = tileset.light_color
		fill.light_energy = tileset.room_light_energy
		fill.omni_range = maxf(half.x, half.y) * 1.7
		fill.position = origin + Vector3(0, minf(wall_h, layout.wall_height + 2.0) - 0.6, 0)
		_fade_with_distance(fill)
		add_child(fill)

## Far room lights fade out instead of taking one of the renderer's light
## slots (Compatibility drops lights past its limit, and which ones changes
## as the camera turns, so they popped in and out).
const LIGHT_FADE_BEGIN := 55.0
const LIGHT_FADE_LENGTH := 15.0

func _fade_with_distance(light: Light3D) -> void:
	light.distance_fade_enabled = true
	light.distance_fade_begin = LIGHT_FADE_BEGIN
	light.distance_fade_length = LIGHT_FADE_LENGTH

func _random_floor_color() -> Color:
	return ROOM_FLOOR_COLORS[randi() % ROOM_FLOOR_COLORS.size()]

## The boss room: one flat floor (nothing to fall into or get stuck on), four
## pillars for cover, and an altar opposite the entrance where the portal
## home opens once the boss dies. The boss waits between the centre and the altar.
func _build_boss_room(origin: Vector3, half: Vector2, open_sides: Array) -> void:
	var entrance: Vector2i = open_sides[0] if not open_sides.is_empty() else Vector2i.DOWN
	var back := -Vector3(entrance.x, 0, entrance.y)
	var back_reach: float = half.x if entrance.x != 0 else half.y
	var filled := interior != null and interior.place_vault_piece(origin, back, back_reach)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if not filled or corner.dot(Vector2(back.x, back.z)) < 0.0:
			_add_pillar(origin + Vector3(corner.x * (half.x - 5.5), 0, corner.y * (half.y - 5.5)), _wall_height_of(graph.vault_cell))
	if filled:
		boss_portal_point = origin
		_spawn_vault_boss(origin + Vector3(0, 0.05, 0))
		return
	var altar := origin + back * (back_reach - ALTAR_INSET)
	_add_altar(altar)
	boss_portal_point = altar
	_spawn_vault_boss(origin + back * 3.0 + Vector3(0, 0.05, 0))

## Cave rooms: rough rock shoulders jutting from the walls, clear of doorways,
## so a mine room isn't a clean box.
const OUTCROPS_PER_ROOM := Vector2i(4, 7)
const OUTCROP_WIDTH := Vector2(1.6, 3.4)
const OUTCROP_DEPTH := Vector2(0.8, 2.0)

func _add_outcrops(origin: Vector3, half: Vector2, open_sides: Array) -> void:
	for i in randi_range(OUTCROPS_PER_ROOM.x, OUTCROPS_PER_ROOM.y):
		var dir: Vector2i = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].pick_random()
		var along_len: float = half.x if dir.y != 0 else half.y
		var t := randf_range(-along_len + 1.5, along_len - 1.5)
		if dir in open_sides and absf(t) < layout.corridor_width / 2.0 + 2.0:
			continue
		var width := randf_range(OUTCROP_WIDTH.x, OUTCROP_WIDTH.y)
		var depth := randf_range(OUTCROP_DEPTH.x, OUTCROP_DEPTH.y)
		var height := layout.wall_height * randf_range(0.55, 1.0)
		var wall_dist: float = half.y if dir.y != 0 else half.x
		var along := Vector3(1, 0, 0) if dir.y != 0 else Vector3(0, 0, 1)
		var pos := origin + Vector3(dir.x, 0, dir.y) * (wall_dist - depth / 2.0 + 0.2) + along * t
		var size := Vector3(width, height, depth) if dir.y != 0 else Vector3(depth, height, width)
		var body := StaticBody3D.new()
		body.position = pos + Vector3(0, height / 2.0, 0)
		body.rotation.y = randf_range(-0.25, 0.25)
		add_child(body)
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		mesh.mesh = box
		mesh.material_override = _wall_mat if _wall_mat else _plain_material(WALL_COLOR)
		body.add_child(mesh)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		if _dresser:
			var r := maxf(size.x, size.z) / 2.0 + 0.3
			_dresser.reserve(Rect2(Vector2(pos.x, pos.z) - Vector2.ONE * r, Vector2.ONE * r * 2.0))

## A full-height square column with collision; reserved so props avoid it.
func _add_pillar(pos: Vector3, height: float = layout.wall_height) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, height / 2.0, 0)
	add_child(body)
	var size := Vector3(PILLAR_SIZE, height, PILLAR_SIZE)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _wall_mat if _wall_mat else _plain_material(WALL_COLOR)
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	if _dresser:
		_dresser.reserve(Rect2(Vector2(pos.x, pos.z) - Vector2.ONE * PILLAR_SIZE, Vector2.ONE * PILLAR_SIZE * 2.0))
	if _floor_kit:
		_floor_kit.add_pillar_base(pos, PILLAR_SIZE / 2.0)

## A glowing rune circle flush with the floor - no collision, so nothing can
## catch on it.
func _add_altar(pos: Vector3) -> void:
	var color: Color = tileset.light_color if tileset else Color(0.6, 0.8, 1.0)
	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = ALTAR_RADIUS
	disc.bottom_radius = ALTAR_RADIUS
	disc.height = 0.04
	ring.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.8
	ring.material_override = mat
	ring.position = pos + Vector3(0, 0.03, 0)
	add_child(ring)
	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.light_energy = 1.2
	glow.omni_range = 6.0
	glow.position = pos + Vector3(0, 1.5, 0)
	add_child(glow)
	if _dresser:
		_dresser.reserve(Rect2(Vector2(pos.x, pos.z) - Vector2.ONE * (ALTAR_RADIUS + 1.0), Vector2.ONE * (ALTAR_RADIUS + 1.0) * 2.0))

func _plain_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat

func _build_floor(center: Vector3, size_x: float, size_z: float, height: float, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = center + Vector3(0, height, 0)
	add_child(body)

	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size_x, size_z)
	mesh_instance.mesh = plane
	if _floor_mat:
		mesh_instance.material_override = _floor_mat
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		mesh_instance.material_override = mat
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size_x, 1.0, size_z)
	collision.position = Vector3(0, -0.5, 0)
	collision.shape = shape
	body.add_child(collision)

## Rooms layouts with no sun (dungeons, crypts) are underground.
func is_indoor() -> bool:
	return layout != null and (layout.kind == MapLayout.Kind.ROOMS or layout.kind == MapLayout.Kind.CAVERN) and (tileset == null or tileset.sun_energy <= 0.0)

func _build_ceiling(center: Vector3, size_x: float, size_z: float, height: float = -1.0) -> void:
	if height < 0.0:
		height = layout.wall_height
	var mesh := MeshInstance3D.new()
	mesh.name = "Ceiling"
	mesh.add_to_group("ceiling")
	var box := BoxMesh.new()
	box.size = Vector3(size_x, CEILING_THICKNESS, size_z)
	mesh.mesh = box
	mesh.material_override = _wall_mat if _wall_mat else _plain_material(WALL_COLOR)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = center + Vector3(0, height + CEILING_THICKNESS / 2.0, 0)
	add_child(mesh)
	# Solid for the player only, on its own layer so the navmesh bake skips it
	# (its top would bake as walkable roof) and probes on layer 1 ignore it.
	var body := StaticBody3D.new()
	body.collision_layer = 1 << (CEILING_LAYER - 1)
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	collision.shape = shape
	body.add_child(collision)
	mesh.add_child(body)

## Walls run from the ground to wall_height above the room's floor (a raised
## room's walls cover its plinth). `opening` (width, bottom, top above the
## floor) cuts a hole in the middle of a closed side: a secret room's way in.
func _build_wall_side(origin: Vector3, half: Vector2, dir: Vector2i, connected: bool, wall_h: float = -1.0, opening: Vector3 = Vector3.ZERO) -> void:
	if wall_h < 0.0:
		wall_h = layout.wall_height
	var horizontal := dir == Vector2i.UP or dir == Vector2i.DOWN  # spans X, faces +/-Z
	var side_offset := Vector3(dir.x * (half.x + WALL_THICKNESS / 2.0), 0, dir.y * (half.y + WALL_THICKNESS / 2.0))
	var base := Vector3(origin.x, 0.0, origin.z) + side_offset
	var top := origin.y + wall_h
	# Walls sit just outside the floor and overlap at the corners.
	var length: float = (half.x if horizontal else half.y) * 2.0 + WALL_THICKNESS * 2.0
	var gap := DOORWAY_WIDTH if connected else opening.x
	if gap <= 0.0:
		_add_wall_segment(base, length, horizontal, top)
		return
	var segment_length := (length - gap) / 2.0
	var along := Vector3(1, 0, 0) if horizontal else Vector3(0, 0, 1)
	var reach := gap / 2.0 + segment_length / 2.0
	_add_wall_segment(base - along * reach, segment_length, horizontal, top)
	_add_wall_segment(base + along * reach, segment_length, horizontal, top)
	if not connected:
		var bottom := origin.y + opening.y
		if bottom > 0.0:
			_add_wall_segment(base, gap + 0.02, horizontal, bottom, 0.0, true)
		_add_wall_segment(base, gap + 0.02, horizontal, top - origin.y - opening.z, origin.y + opening.z)

## A wall box `height` tall standing on `base_y`. Only the sill under a secret
## room's hole (in a raised host) is `climbable`; rooms are otherwise closed boxes.
func _add_wall_segment(center: Vector3, length: float, horizontal: bool, height: float = -1.0, base_y: float = 0.0, climbable: bool = false) -> void:
	if height < 0.0:
		height = layout.wall_height
	if height <= 0.01:
		return
	interior_wall_count += 1
	var body := StaticBody3D.new()
	body.position = Vector3(center.x, base_y + height / 2.0, center.z)
	if not climbable:
		LedgeClimb.forbid(body)
	add_child(body)

	var size := Vector3(length, height, WALL_THICKNESS) if horizontal else Vector3(WALL_THICKNESS, height, length)

	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	if _wall_mat:
		mesh_instance.material_override = _wall_mat
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = WALL_COLOR
		mesh_instance.material_override = mat
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

func _spawn_player() -> void:
	var player: Player = PLAYER_SCENE.instantiate()
	add_child(player)
	var spawn := _cell_to_world(graph.start_cell) + Vector3(0, 1.0, 0)
	player.global_position = spawn
	player.rotation.y = _spawn_yaw()
	last_player_spawn = spawn

## Faces the start room's way out that leads toward the Vault, not a wall.
func _spawn_yaw() -> float:
	var start: MapGraph.RoomData = graph.rooms.get(graph.start_cell)
	if start == null or start.connections.is_empty():
		return 0.0
	var best: Vector2i = start.connections[0]
	for c in start.connections:
		if Vector2(c - graph.vault_cell).length() < Vector2(best - graph.vault_cell).length():
			best = c
	var dir := _cell_to_world(best) - _cell_to_world(graph.start_cell)
	return atan2(-dir.x, -dir.z)

## Packs stand in a ring this far from their own center.
const PACK_RING_RADIUS := 1.8
const PACK_CENTER_JITTER := 2.5

const SECRET_HOST_PACK_SHIFT := 4.0

## Every layout fills to the same mob count: pack spots are gathered per
## layout (rooms, open cells, streets), shuffled, and packs go onto them
## round after round until MAP_MOB_TARGET mobs stand (Pack Size mods add on
## top). The start room and the Vault (its boss only) get none.
const MAP_MOB_TARGET := 55
## At most this many rounds over the spots, so a map with very few spots
## doesn't pile everything into one room.
const MAP_SPOT_ROUNDS := 4

func _spawn_enemies() -> void:
	var spots := _pack_spots()
	spots.shuffle()
	var spawned := 0
	var round_index := 0
	while not spots.is_empty() and spawned < MAP_MOB_TARGET and round_index < MAP_SPOT_ROUNDS:
		for spot: Array in spots:
			if spawned >= MAP_MOB_TARGET:
				break
			var home: Vector3 = spot[0]
			var at := home
			if round_index > 0:
				# Later rounds stand off from the spot, inside its own room or cell.
				var reach: Vector2 = spot[1]
				at += Vector3(randf_range(-reach.x, reach.x), 0, randf_range(-reach.y, reach.y))
				if organic and (absf(_tier_at(Vector2(at.x, at.z)) - home.y) > 0.01 or not in_field(at, PACK_RING_RADIUS + 1.0)):
					at = home
			spawned += _spawn_pack(EnemyRoster.roll_pack(_pack_table()), at)
		round_index += 1

## [position, Vector2 reach for later rounds] for each first-round pack.
func _pack_spots() -> Array:
	var spots: Array = []
	if layout.kind == MapLayout.Kind.STREETS:
		for p in streets.spawn_points:
			if secret and secret.blocks(p):
				continue
			spots.append([p, Vector2(2.5, 2.5)])
		return spots
	if layout.kind != MapLayout.Kind.ROOMS:
		return _pack_spots_open()
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault:
			continue
		var half: Vector2 = room_half[cell]
		var packs := 2 if half.x * half.y * 4.0 >= BIG_ROOM_AREA else 1
		var reach := Vector2(maxf(half.x - PACK_RING_RADIUS - 1.5, 0.5), maxf(half.y - PACK_RING_RADIUS - 1.5, 0.5)) * 0.6
		for i in packs:
			# A second pack stands off to one side of the room, not on the first.
			var side := Vector3(half.x * 0.35, 0, 0) if half.x >= half.y else Vector3(0, 0, half.y * 0.35)
			var base := _cell_to_world(cell) + (side * (1.0 if i == 0 else -1.0) if packs > 1 else Vector3.ZERO)
			# Clear of the secret room's way in.
			if secret and secret.host_cell == cell:
				base -= Vector3(secret.host_dir.x, 0, secret.host_dir.y) * SECRET_HOST_PACK_SHIFT
			var center := base + Vector3(randf_range(-PACK_CENTER_JITTER, PACK_CENTER_JITTER), 0, randf_range(-PACK_CENTER_JITTER, PACK_CENTER_JITTER))
			spots.append([center, reach])
	return spots

## Strongboxes (league content, replacing treasure chests): CHEST_COUNT of them in random rooms other than the start
## and the Vault, in a free corner (rooms) or off-centre (open layouts).
## Seeded with the map, so a portal return rebuilds the same ones.
const CHEST_COUNT := Vector2i(2, 3)
const CHEST_CLEARANCE := 1.2
var _chests: Array[TreasureChest] = []

func _spawn_chests() -> void:
	var cells: Array[Vector2i] = []
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if not room.is_start and not room.is_vault and not (secret and secret.blocks(_cell_to_world(cell))):
			cells.append(cell)
	cells.sort()
	# Streets: dead ends first (alleys are where chests hide).
	if layout.kind == MapLayout.Kind.STREETS:
		var dead_ends := cells.filter(func(c: Vector2i): return (graph.rooms[c] as MapGraph.RoomData).connections.size() == 1 and not _is_league_cell(c))
		if dead_ends.size() >= CHEST_COUNT.x:
			cells.assign(dead_ends)
	var count := mini(randi_range(CHEST_COUNT.x, CHEST_COUNT.y) + _extra_chests(), cells.size())
	var placed := 0
	while placed < count and not cells.is_empty():
		var cell: Vector2i = cells.pop_at(randi() % cells.size())
		var spot := _chest_spot(cell)
		if not spot.is_finite():
			continue
		placed += 1
		var chest := Strongbox.new()
		chest.kind = Strongbox.roll_kind()
		chest.rotation.y = randf() * TAU
		add_child(chest)
		chest.global_position = spot
		_chests.append(chest)
	_ground_chests.call_deferred()

func _chest_spot(cell: Vector2i) -> Vector3:
	var origin := _cell_to_world(cell)
	var half: Vector2 = room_half.get(cell, Vector2.ONE * cell_size * 0.4)
	# Streets: a dead end's back wall, the alley's far end.
	var room: MapGraph.RoomData = graph.rooms.get(cell)
	if layout.kind == MapLayout.Kind.STREETS and room and room.connections.size() == 1 and not _is_league_cell(cell):
		var back := Vector2(cell - room.connections[0]).normalized()
		return origin + Vector3(back.x, 0, back.y) * maxf(half.x - CHEST_CLEARANCE - 0.5, 0.0)
	var corners: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
	corners.shuffle()
	var insets: Array[float] = [0.35, 0.55, 0.75]
	if layout.kind == MapLayout.Kind.ROOMS:
		insets = [0.75, 0.85]
	for inset in insets:
		for corner in corners:
			var pos := origin + Vector3(corner.x * half.x * inset, 0, corner.y * half.y * inset)
			if not terraces.is_empty() or not hills.is_empty():
				pos.y = terrace_top(pos)
			var rect := Rect2(Vector2(pos.x, pos.z) - Vector2.ONE * CHEST_CLEARANCE, Vector2.ONE * CHEST_CLEARANCE * 2.0)
			if in_league_site(pos, CHEST_CLEARANCE):
				continue
			if organic and (not in_field(pos, CHEST_CLEARANCE + 0.5) or absf(_tier_at(Vector2(pos.x, pos.z)) - origin.y) > 0.01):
				continue
			if _dresser == null or not _dresser._overlaps(rect):
				if _dresser:
					_dresser.reserve(rect)
				return pos
	# Nowhere free in this cell: the caller tries another.
	return Vector3.INF

## Sits each chest on the floor once the level's colliders are in the physics world.
func _ground_chests() -> void:
	await get_tree().physics_frame
	for chest in _chests:
		if is_instance_valid(chest):
			chest.settle()

## Loot barrels (LootBarrel): BARREL_GROUPS clusters of 1-3 in random rooms
## other than the start and the Vault, in free corners like the chests. Seeded
## with the map; broken ones are remembered for a portal return.
const BARREL_GROUPS := Vector2i(3, 6)
var _barrels: Array[LootBarrel] = []

func _spawn_barrels() -> void:
	var cells: Array[Vector2i] = []
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if not room.is_start and not room.is_vault and not (secret and secret.blocks(_cell_to_world(cell))):
			cells.append(cell)
	cells.sort()
	var groups := mini(randi_range(BARREL_GROUPS.x, BARREL_GROUPS.y), cells.size())
	for g in groups:
		var cell: Vector2i = cells.pick_random()
		var spot := _chest_spot(cell)
		if not spot.is_finite():
			continue
		var count := randi_range(1, 3)
		var turn := randf() * TAU
		for i in count:
			var barrel := LootBarrel.new()
			barrel.rotation.y = randf() * TAU
			add_child(barrel)
			var offset := Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, turn + i * 2.2) * LootBarrel.RADIUS * 2.15
			barrel.global_position = spot + offset
			_barrels.append(barrel)
	_ground_barrels.call_deferred()

func _ground_barrels() -> void:
	await get_tree().physics_frame
	for barrel in _barrels:
		if is_instance_valid(barrel):
			barrel.settle()

func _broken_barrel_indices() -> Array:
	var out := []
	for i in _barrels.size():
		if not is_instance_valid(_barrels[i]) or _barrels[i].is_broken:
			out.append(i)
	return out

func _opened_chest_indices() -> Array:
	var opened := []
	for i in _chests.size():
		if is_instance_valid(_chests[i]) and _chests[i].is_opened():
			opened.append(i)
	return opened

## Open layouts: packs_per_cell packs near each cell's centre; the Vault
## holds only its boss.
const OPEN_PACK_SPREAD := 0.2

func _pack_spots_open() -> Array:
	var spots: Array = []
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault:
			continue
		var center := _cell_to_world(cell)
		if secret and secret.blocks(center):
			continue
		# Terraces have no room to spare: later rounds reuse the spot itself.
		var terrace := layout.kind == MapLayout.Kind.OPEN_FIELD and room_floor.has(cell)
		var reach := Vector2.ZERO if terrace else Vector2.ONE * cell_size * OPEN_PACK_SPREAD
		for i in randi_range(layout.packs_per_cell.x, layout.packs_per_cell.y):
			var offset := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * cell_size * OPEN_PACK_SPREAD
			var at := center + offset
			if organic:
				# Packs stay on their site's level and inside the ground.
				if absf(_tier_at(Vector2(at.x, at.z)) - center.y) > 0.01 or not in_field(at, PACK_RING_RADIUS + 1.0):
					at = center
			elif layout.kind == MapLayout.Kind.OPEN_FIELD and room_floor.has(cell):
				# Packs stay up on a terrace cut back from a river.
				var r := terrace_rect(cell).grow(-PACK_RING_RADIUS - 1.0)
				at.x = clampf(at.x, r.position.x, r.end.x)
				at.z = clampf(at.z, r.position.y, r.end.y)
			if park:
				at = park.clear_of_features(at, PACK_RING_RADIUS + 1.5)
				reach = Vector2.ONE * 2.0
			spots.append([at, reach])
	return spots

## ENEMY_PACKS_NORMAL with each pack's weight scaled by the Figment Tree's
## faction weight for its first unit's faction.
func _pack_table() -> Array:
	if not _weighted_packs.is_empty():
		return _weighted_packs
	for pack in Constants.ENEMY_PACKS_NORMAL:
		var first: Variant = pack["units"][0][0]
		var unit_id: String = first[0] if first is Array else first
		var definition := EnemyRoster.load_definition(unit_id)
		var faction := definition.faction if definition else ""
		var weighted: Dictionary = pack.duplicate()
		weighted["weight"] = float(pack["weight"]) * (1.0 + FigmentTree.effect("faction_weight:" + faction) / 100.0)
		_weighted_packs.append(weighted)
	return _weighted_packs
var _weighted_packs: Array = []

## Pack Size (the Figment's mods plus the tree): each pack gains that share
## of its size in extra members, copies of its non-leading units.
func _grow_pack(unit_ids: Array[String]) -> Array[String]:
	var pack_size := (GameState.active_map.pack_size_multiplier - 1.0 if GameState.active_map else 0.0) + FigmentTree.effect("pack_size") / 100.0
	if pack_size <= 0.0 or unit_ids.is_empty():
		return unit_ids
	var grown := unit_ids.duplicate()
	for i in Loot.roll_count(unit_ids.size() * pack_size):
		grown.append(unit_ids.pick_random())
	return grown

## The Figment Tree's extra_chest: whole 100%s add a chest, the rest is a chance.
func _extra_chests() -> int:
	return Loot.roll_count(FigmentTree.effect("extra_chest") / 100.0)

## Rarity is rolled per pack (EnemyRarityComponent): an Elite pack shares one
## pack affix; a Champion leads an otherwise Normal pack; an Ascendant pack
## is one of Constants.ASCENDANT_UNITS with up to ASCENDANT_ESCORTS escorts.
func _spawn_pack(unit_ids: Array[String], center: Vector3, forced_rarity: int = -1) -> int:
	var rarity: Constants.EnemyRarity = EnemyRarityComponent.roll_pack_rarity() if forced_rarity < 0 else forced_rarity as Constants.EnemyRarity
	unit_ids = _grow_pack(unit_ids)
	if rarity == Constants.EnemyRarity.ASCENDANT:
		var leader_id: String = Constants.ASCENDANT_UNITS.pick_random()
		var escorts := unit_ids.slice(0, mini(unit_ids.size(), randi_range(0, Constants.ASCENDANT_ESCORTS)))
		unit_ids = [leader_id] as Array[String]
		unit_ids.append_array(escorts)
	var shared: Array[EnemyAffix] = []
	if rarity == Constants.EnemyRarity.ELITE:
		shared = EnemyRarityComponent.roll_affixes(rarity)
	var leader := 0 if rarity == Constants.EnemyRarity.ASCENDANT else randi() % unit_ids.size()
	var members: Array = []
	var start_angle := randf() * TAU
	for i in unit_ids.size():
		var offset := Vector3.ZERO
		if unit_ids.size() > 1:
			var angle := start_angle + TAU * i / unit_ids.size()
			offset = Vector3(cos(angle), 0, sin(angle)) * PACK_RING_RADIUS
		var enemy := EnemyRoster.create_unit(unit_ids[i])
		var member_rarity := Constants.EnemyRarity.NORMAL
		var rolled: Array[EnemyAffix] = []
		if rarity == Constants.EnemyRarity.ELITE:
			member_rarity = rarity
			rolled = shared
		elif rarity != Constants.EnemyRarity.NORMAL and i == leader:
			member_rarity = rarity
			rolled = EnemyRarityComponent.roll_affixes(rarity)
		EnemyRarityComponent.attach(enemy, member_rarity, rolled, members)
		members.append(enemy)
		enemy.pack = members
		_spawn_enemy(enemy, center + offset)
		# Archon: a twin with the same affixes (each has half the Life, 65% damage).
		if member_rarity == Constants.EnemyRarity.ASCENDANT and rolled.any(func(x: EnemyAffix): return x.mechanic == EnemyRarityComponent.MECHANIC_ARCHON):
			var twin := EnemyRoster.create_unit(unit_ids[i])
			EnemyRarityComponent.attach(twin, member_rarity, rolled.duplicate(), members)
			members.append(twin)
			twin.pack = members
			_spawn_enemy(twin, center + offset + Vector3(PACK_RING_RADIUS, 0, 0))
	return members.size()

## Anything spawned without a rarity (the boss, summons) is Normal, so it can
## still receive Champion auras.
func _spawn_enemy(enemy: Enemy, pos: Vector3) -> void:
	if enemy.get_node_or_null("EnemyRarityComponent") == null:
		EnemyRarityComponent.attach_normal(enemy)
	enemy.set_meta(&"spawn_index", _next_spawn_index)
	_next_spawn_index += 1
	if water:
		var cell := Vector3(roundf(pos.x / cell_size) * cell_size, pos.y, roundf(pos.z / cell_size) * cell_size)
		pos = water.dry_point(pos, cell)
	if not terraces.is_empty() or not hills.is_empty():
		pos.y = maxf(pos.y, terrace_top(pos))
	add_child(enemy)
	enemy.global_position = pos
	_living_enemies[enemy.get_instance_id()] = true
	_enemies_total += 1

## Skirting along one side of a room's floor, broken by a `gap` wide opening
## in the middle (a doorway, a secret room's hole), and a cornice under the
## wall top at `top_y` broken by `top_gap`.
func _skirt_room_side(origin: Vector3, half: Vector2, dir: Vector2i, gap: float, top_gap: float, top_y: float) -> void:
	var horizontal := dir == Vector2i.UP or dir == Vector2i.DOWN
	var edge := Vector3(origin.x + dir.x * half.x, origin.y, origin.z + dir.y * half.y)
	var along := Vector3(1, 0, 0) if horizontal else Vector3(0, 0, 1)
	var reach: float = half.x if horizontal else half.y
	var inward := -Vector3(dir.x, 0, dir.y)
	for part: Vector2 in _wall_parts(reach, gap):
		_floor_kit.add_run(edge + along * part.x, edge + along * part.y, inward)
	for part: Vector2 in _wall_parts(reach, top_gap):
		_floor_kit.add_cornice(edge + along * part.x, edge + along * part.y, inward, top_y)

## The stretches (from, to along the wall) either side of a centred `gap`.
func _wall_parts(reach: float, gap: float) -> Array[Vector2]:
	if gap <= 0.0:
		return [Vector2(-reach, reach)]
	return [Vector2(-reach, -gap / 2.0), Vector2(gap / 2.0, reach)]
