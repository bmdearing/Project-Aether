class_name WorldFlora
extends Node3D
## Trees, giant greatwoods, undergrowth and boulders of the Campaign world,
## grown from the ground layer under each point (TABLE) and coloured with that
## style's flora palette. Placement comes from a hash of the grid cell, so the
## same tree always stands in the same place.
##
## Two chunk rings follow the player: TREES out to the far view (full models
## near, a few dozen triangles past NEAR_END, nothing past FAR_END, where the
## ground shader's forest tint takes over) and UNDER close by. A chunk is
## planned on a worker thread and becomes one MultiMesh per model. Each model
## stands only in chunks near enough to draw it (_dress): a forest a kilometre
## off is far models alone. Trunks and boulders near you are solid.

const GROVE := "res://assets/models/doodads/grove/"
const NEAR_END := 250.0
const FAR_END := 1800.0
## Share of every drawing distance here, by Settings > Graphics > View Distance.
const VIEW := {GraphicsOptions.Level.LOW: 0.45, GraphicsOptions.Level.MEDIUM: 0.7, GraphicsOptions.Level.HIGH: 1.0}
const TREES := {"chunk": 128.0, "radius": 1800.0}
const UNDER := {"chunk": 64.0, "radius": 150.0}
const TREE_STEP := 16.0
const GIANT_STEP := 32.0
const ROCK_STEP := 32.0
const UNDER_STEP := 4.0
const POOL_STEP := 40.0
const MAX_TASKS := 6
## Milliseconds a frame spent turning planned chunks into nodes.
const BUILD_MS := 1.5
## No trees this close (metres) to a node, by its type.
const CLEARING := {"settlement": 90.0, "holding": 44.0, "outpost": 40.0, "landmark": 20.0}

## Near models: file, far model, trunk radius at scale 1 (0 = walk through),
## smallest and largest scale.
const MODELS := {
	"greatwood_a": ["greatwood_far", 3.0, 0.85, 1.2], "greatwood_b": ["greatwood_far", 2.7, 0.85, 1.25],
	"broadleaf_a": ["broadleaf_far", 0.45, 2.0, 3.2], "broadleaf_b": ["broadleaf_far", 0.4, 2.2, 3.4],
	"broadleaf_c": ["broadleaf_far", 0.5, 2.0, 3.0],
	"pine_a": ["pine_far", 0.27, 2.4, 3.9], "pine_b": ["pine_far", 0.33, 2.2, 3.6], "pine_small": ["pine_far", 0.14, 1.6, 3.0],
	"acacia_a": ["acacia_far", 0.3, 1.7, 2.4], "acacia_b": ["acacia_far", 0.3, 1.6, 2.3],
	"palm_a": ["palm_far", 0.3, 1.6, 2.3], "palm_b": ["palm_far", 0.32, 1.5, 2.2], "palm_short": ["palm_far", 0.28, 1.6, 2.4],
	"dead_tree_a": ["", 0.35, 1.4, 2.2], "dead_tree_b": ["", 0.3, 1.4, 2.2], "cactus_a": ["", 0.35, 1.3, 2.2],
	"thorns_a": ["", 0.0, 1.0, 1.5],
	"bush_a": ["", 0.0, 0.9, 1.5], "bush_b": ["", 0.0, 0.9, 1.6], "bush_small": ["", 0.0, 0.9, 1.5],
	"grass_short": ["", 0.0, 0.9, 1.4], "grass_medium": ["", 0.0, 0.8, 1.2], "grass_tall": ["", 0.0, 0.8, 1.1],
	"flowers_a": ["", 0.0, 0.8, 1.2], "flowers_b": ["", 0.0, 0.8, 1.1], "fern_a": ["", 0.0, 1.0, 1.7], "fern_b": ["", 0.0, 1.0, 1.6],
	"mushrooms_violet": ["", 0.0, 0.8, 1.4], "mushrooms_brown": ["", 0.0, 0.8, 1.4],
	# Swamps and bogs (build_bog.py)
	"cypress_a": ["cypress_far", 0.85, 1.5, 2.3], "cypress_b": ["cypress_far", 0.75, 1.4, 2.2],
	"willow_a": ["willow_far", 0.5, 1.2, 1.8], "stilt_tree_a": ["broadleaf_far", 0.7, 1.3, 1.9], "stilt_tree_b": ["broadleaf_far", 0.6, 1.2, 1.8],
	"snag_a": ["", 0.4, 1.1, 1.8], "snag_b": ["", 0.27, 1.1, 1.8],
	"cypress_knees_a": ["", 0.0, 0.9, 1.6], "cypress_knees_b": ["", 0.0, 0.9, 1.7],
	"bog_log_a": ["", 0.4, 1.0, 1.7], "bog_log_b": ["", 0.3, 1.0, 1.8], "bog_stump": ["", 0.6, 1.0, 1.9],
	"tussock_a": ["", 0.0, 0.8, 1.3], "tussock_b": ["", 0.0, 0.9, 1.5], "bog_cotton": ["", 0.0, 1.0, 1.6], "pitcher_plants": ["", 0.0, 1.0, 1.7],
	"bog_arum": ["", 0.0, 0.9, 1.6], "moss_hummock": ["", 0.0, 0.8, 1.8], "bog_reeds": ["", 0.0, 0.8, 1.2], "bog_cattails": ["", 0.0, 0.8, 1.2],
	"lilypads_a": ["", 0.0, 1.0, 1.8], "lilypads_b": ["", 0.0, 1.0, 1.8],
	# Beaches (build_coast.py, build_wrecks.py)
	"driftwood": ["", 0.32, 0.8, 1.5], "flotsam": ["", 0.0, 0.8, 1.2], "kelp_heap": ["", 0.0, 0.7, 1.3],
	"shell_scatter": ["", 0.0, 0.7, 1.1], "shell_conch": ["", 0.0, 0.35, 0.8], "bladder_wrack": ["", 0.0, 0.7, 1.2],
}
## Models kept outside the grove folder.
const ELSEWHERE := {"driftwood": "sites/", "flotsam": "props/", "kelp_heap": "coast/", "shell_scatter": "coast/", "shell_conch": "coast/", "bladder_wrack": "coast/"}
## Pools: file -> [half its water's length and width, smallest and largest scale].
const POOLS := {"bog_pool_a": [4.0, 4.0, 0.8, 1.5], "bog_pool_b": [6.7, 4.6, 0.8, 1.35], "bog_pool_small": [2.2, 2.2, 0.8, 1.5]}
## A pool's water stands this far over its origin (build_bog.py), its bank this far out from the water.
const POOL_WATER := 0.1
const POOL_BANK := 1.7
## What grows round a pool: on the water, at its edge, on the bank.
const POOL_FLOATS := ["lilypads_a", "lilypads_b", "lilypads_b"]
const POOL_EDGE := ["bog_cattails", "bog_reeds", "bog_cattails", "bog_reeds", "cypress_knees_a", "cypress_knees_b", "tussock_a"]
const POOL_BANKS := ["moss_hummock", "pitcher_plants", "bog_cotton", "tussock_b", "bog_arum", "bog_cotton", "pitcher_plants"]
## Solid things lower than a trunk: [height, half length along x], at scale 1.
const LOW := {"bog_log_a": [0.95, 2.1], "bog_log_b": [0.7, 1.3], "bog_stump": [1.2, 0.0], "driftwood": [0.65, 1.7]}
const BOG_WOOD := ["bog_log_a", "bog_log_b", "bog_stump"]
## Models that throw a shadow up close besides the trees.
const UNDER_SHADOW := ["bush_a", "bush_b", "bush_small", "thorns_a", "cypress_knees_a", "bog_log_a", "bog_log_b", "bog_stump", "bog_arum", "driftwood", "shell_conch"]

const BROAD := ["broadleaf_a", "broadleaf_b", "broadleaf_c"]
const PINES := ["pine_a", "pine_b", "pine_a", "pine_b", "pine_small"]
const PALMS := ["palm_a", "palm_b", "palm_short"]
const MEADOW := ["bush_small", "bush_small", "bush_a", "fern_a"]
const WOODS := ["fern_a", "fern_b", "bush_a", "bush_b", "bush_small", "fern_a"]
## Per ground style. giants, trees, under, rocks, pools, wood (logs and stumps): chance per grid cell. The grass
## between them is WorldGrass's.
const TABLE := {
	"forest_plains": {"trees": 0.14, "tree": BROAD, "giants": 0.015, "under": 0.07, "plant": MEADOW, "rocks": 0.05},
	"forest_hills": {"trees": 0.4, "tree": BROAD, "giants": 0.1, "under": 0.24, "plant": WOODS, "rocks": 0.12},
	"forest_river_valley": {"trees": 0.12, "tree": BROAD, "giants": 0.8, "under": 0.32,
		"plant": ["fern_a", "fern_b", "fern_a", "fern_b", "bush_a", "mushrooms_violet", "bush_small"], "rocks": 0.08},
	"forest_aspen": {"trees": 0.5, "tree": BROAD, "under": 0.22, "plant": WOODS, "rocks": 0.08},
	"snow_tundra": {"trees": 0.05, "tree": PINES, "under": 0.015, "plant": ["thorns_a"], "rocks": 0.12},
	"snow_taiga": {"trees": 0.6, "tree": PINES, "under": 0.11, "plant": ["fern_b", "bush_small", "mushrooms_brown"], "rocks": 0.12},
	"snow_frostwood": {"trees": 0.5, "tree": PINES, "under": 0.03, "plant": ["bush_small"], "rocks": 0.12},
	"wilds_scrubland": {"trees": 0.08, "tree": ["dead_tree_a", "dead_tree_b", "acacia_a"], "under": 0.08, "plant": ["thorns_a", "bush_small"], "rocks": 0.12},
	"wilds_savannah": {"trees": 0.08, "tree": ["acacia_a", "acacia_b"], "under": 0.03, "plant": ["bush_small", "thorns_a"], "rocks": 0.06},
	"desert_plateau": {"trees": 0.02, "tree": ["acacia_a", "cactus_a"], "under": 0.015, "plant": ["thorns_a"], "rocks": 0.15},
	"desert_mesa": {"trees": 0.02, "tree": ["dead_tree_b", "cactus_a"], "under": 0.015, "plant": ["thorns_a"], "rocks": 0.18},
	"desert_badlands": {"trees": 0.02, "tree": ["dead_tree_a", "cactus_a"], "under": 0.015, "plant": ["thorns_a"], "rocks": 0.2},
	"wetland_jungle": {"trees": 0.5, "tree": ["broadleaf_b", "broadleaf_c", "palm_a", "palm_b", "palm_short"], "giants": 0.3, "under": 0.36, "plant": ["fern_a", "fern_b", "bush_a", "bush_b"], "rocks": 0.05},
	"wetland_bayou": {"trees": 0.5, "tree": ["cypress_a", "cypress_b", "cypress_a", "cypress_b", "willow_a", "stilt_tree_a", "stilt_tree_b", "snag_a", "snag_b"], "giants": 0.06,
		"under": 0.3, "plant": ["tussock_a", "tussock_b", "tussock_b", "moss_hummock", "bog_arum", "bog_cotton", "pitcher_plants", "fern_a", "bush_b", "mushrooms_brown", "cypress_knees_b"],
		"rocks": 0.02, "pools": 0.6, "wood": 0.2},
	"coast_beach": {"trees": 0.05, "tree": PALMS, "under": 0.05,
		"plant": ["kelp_heap", "shell_scatter", "shell_scatter", "bladder_wrack", "shell_conch", "flotsam", "bush_small"], "rocks": 0.06, "wood": 0.05, "logs": ["driftwood"]},
}
const GIANTS := ["greatwood_a", "greatwood_b"]
const ROCKS := [RockMesh.Type.BOULDER, RockMesh.Type.BLOCK, RockMesh.Type.CRAGGY, RockMesh.Type.WEATHERED, RockMesh.Type.WEDGE, RockMesh.Type.STACK]
## The palette giants and the rest wear where a style names none.
const PALETTE_FALLBACK := "res://data/tilesets/tree_palettes/summer.tres"
## Styles that wear another palette out here, in full sun under open sky.
const PALETTES := {"forest_river_valley": "res://data/tilesets/tree_palettes/greatwood.tres"}

class Chunk:
	extends RefCounted
	var key: Vector2i
	var origin := Vector3.ZERO   ## world metres, its middle
	var task := -1
	var planned := false
	## [model, style] -> PackedFloat32Array (MultiMesh buffer with custom data)
	var groups := {}
	## [offset, radius, height if it is a low thing] of every solid trunk, boulder and log
	var solids: Array = []
	## Bog pools: x, z, reach of the bank (world metres)
	var pools: Array[Vector3] = []
	## The groups standing now: same keys -> MultiMeshInstance3D
	var parts := {}
	## The player changed chunk since the parts were last checked.
	var stale := false
	var node: Node3D
	var body: StaticBody3D

class Ring:
	extends RefCounted
	var size: float
	var radius: float
	var plan: Callable
	var chunks := {}
	var centre := Vector2i(1 << 30, 1 << 30)
	var queue: Array[Vector2i] = []

## Trees keep this far from the aqueduct railway.
const RAIL_GAP := 17.0

var world: WorldData
var net: WorldRoadNet
var offset := Vector2i.ZERO
var _rings: Array[Ring] = []
var view := 1.0   ## the share in use (VIEW)
var _clearings: Array[Vector3] = []   ## x, z, radius
var wilds: WorldWilds                 ## keeps its dens clear of trees
var ruins: WorldRuins                 ## and its ruins
var _palettes := {}
var _meshes := {}
var _shapes := {}
var _rock_mat: Material

func _init(data: WorldData, road_net: WorldRoadNet, nodes: WorldNodes) -> void:
	view = VIEW[GraphicsOptions.level("view_distance")]
	world = data
	net = road_net
	name = "Flora"
	for n in nodes.nodes:
		_clearings.append(Vector3(n.x - world.size_m().x * 0.5, n.z - world.size_m().y * 0.5, CLEARING.get(n.type, 30.0)))
	for s in WorldRifts.load_sites():
		_clearings.append(Vector3(float(s.x) - world.size_m().x * 0.5, float(s.z) - world.size_m().y * 0.5, WorldRifts.CLEARING))
	for s in Constellations.load_shrines():
		_clearings.append(Vector3(float(s.x) - world.size_m().x * 0.5, float(s.z) - world.size_m().y * 0.5, WorldShrines.CLEARING))
	for s in WorldQuestSites.load_sites():
		_clearings.append(Vector3(float(s.x) - world.size_m().x * 0.5, float(s.z) - world.size_m().y * 0.5, QuestSiteKinds.KINDS[s.kind].clear))
	for style_id in world.layer_styles:
		var style := MapTileset.load_style(style_id)
		if PALETTES.has(style_id):
			_palettes[style_id] = load(PALETTES[style_id])
		else:
			_palettes[style_id] = style.flora_palette if style and style.flora_palette else load(PALETTE_FALLBACK)
	for spec: Array in [[TREES, _plan_trees], [UNDER, _plan_under]]:
		var r := Ring.new()
		r.size = spec[0].chunk
		r.radius = spec[0].radius * view
		r.plan = spec[1]
		_rings.append(r)

## Average leaf colour and tree cover (alpha) per ground layer, for the ground
## shader's far forest tint.
func forest_tints(count: int) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in count:
		var t := Vector4.ZERO
		if i < world.layer_styles.size():
			var row: Dictionary = TABLE.get(world.layer_styles[i], {})
			var cover := clampf(row.get("trees", 0.0) * 1.3 + row.get("giants", 0.0) * 1.2, 0.0, 0.92)
			var pal: TreePalette = _palettes[world.layer_styles[i]]
			var c := pal.foliage_shadow.lerp(pal.foliage_mid, 0.75).srgb_to_linear()
			t = Vector4(c.r, c.g, c.b, cover)
		out.append(t)
	return out

# ---------------------------------------------------------------- streaming

func update(abs_p: Vector3) -> void:
	for ring in _rings:
		var c := Vector2i(floori(abs_p.x / ring.size), floori(abs_p.z / ring.size))
		if c != ring.centre:
			ring.centre = c
			_refresh(ring)
		_pump(ring)
	_update_solids(abs_p)

## Draws everything out to another share of the distances, from what stands now.
func set_view(share: float) -> void:
	if is_equal_approx(share, view):
		return
	view = share
	for i in _rings.size():
		var ring := _rings[i]
		ring.radius = [TREES, UNDER][i].radius * view
		ring.centre = Vector2i(1 << 30, 1 << 30)   # refreshed by the next update()
		for chunk: Chunk in ring.chunks.values():
			if chunk.node == null:
				continue
			var near := chunk.parts.values()
			for mi in chunk.node.get_children():
				if mi is GeometryInstance3D and mi not in near:
					mi.visibility_range_begin = NEAR_END * view
					mi.visibility_range_end = FAR_END * view
			for key: Array in chunk.parts:
				(chunk.parts[key] as GeometryInstance3D).visibility_range_end = _seen(ring, key[0])

func _wrap(ring: Ring, c: Vector2i) -> Vector2i:
	var n := roundi(world.size_m().x / ring.size)
	return Vector2i(posmod(c.x + n / 2, n) - n / 2, c.y)

func _refresh(ring: Ring) -> void:
	var r := ceili(ring.radius / ring.size)
	var wanted: Array = []
	ring.queue.clear()
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var d := Vector2(dx, dy).length()
			if d * ring.size <= ring.radius + ring.size:
				var c := _wrap(ring, ring.centre + Vector2i(dx, dy))
				if not ring.chunks.has(c):
					wanted.append([d, c])
	wanted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for w: Array in wanted:
		ring.queue.append(w[1])
	for c: Vector2i in ring.chunks.keys():
		var d := Vector2(_wrap(ring, c - ring.centre)).length()
		if d * ring.size > ring.radius + ring.size * 2.5:
			_drop(ring, c)
		else:
			(ring.chunks[c] as Chunk).stale = true

func _pump(ring: Ring) -> void:
	var running := 0
	var start := Time.get_ticks_usec()
	for chunk: Chunk in ring.chunks.values():
		if chunk.task < 0:
			if chunk.stale and Time.get_ticks_usec() - start < BUILD_MS * 1000.0:
				_dress(ring, chunk)
			continue
		if WorkerThreadPool.is_task_completed(chunk.task):
			if Time.get_ticks_usec() - start < BUILD_MS * 1000.0:
				WorkerThreadPool.wait_for_task_completion(chunk.task)
				chunk.task = -1
				_build(ring, chunk)
		else:
			running += 1
	while running < MAX_TASKS and not ring.queue.is_empty():
		_start(ring, ring.queue.pop_front())
		running += 1

func _start(ring: Ring, c: Vector2i) -> Chunk:
	var chunk := Chunk.new()
	chunk.key = c
	chunk.origin = Vector3((c.x + 0.5) * ring.size, 0.0, (c.y + 0.5) * ring.size)
	ring.chunks[c] = chunk
	chunk.task = WorkerThreadPool.add_task(ring.plan.bind(chunk))
	return chunk

func _drop(ring: Ring, c: Vector2i) -> void:
	var chunk: Chunk = ring.chunks[c]
	if chunk.task >= 0:
		WorkerThreadPool.wait_for_task_completion(chunk.task)
	if chunk.node:
		chunk.node.queue_free()
	ring.chunks.erase(c)

## Everything within `reach` metres of `abs_p` before returning (start, warp).
func load_now(abs_p: Vector3, reach := 200.0) -> void:
	update(abs_p)
	for ring in _rings:
		var near := ring.queue.filter(func(c: Vector2i) -> bool: return Vector2(_wrap(ring, c - ring.centre)).length() * ring.size < reach)
		for c: Vector2i in near:
			ring.queue.erase(c)
			_start(ring, c)
		for chunk: Chunk in ring.chunks.values():
			if chunk.task < 0:
				if chunk.stale:
					_dress(ring, chunk)
			elif Vector2(_wrap(ring, chunk.key - ring.centre)).length() * ring.size < reach:
				WorkerThreadPool.wait_for_task_completion(chunk.task)
				chunk.task = -1
				_build(ring, chunk)
	_update_solids(abs_p)

## New roads: everything grows again around them.
func reset(road_net: WorldRoadNet) -> void:
	for ring in _rings:
		for c: Vector2i in ring.chunks.keys():
			_drop(ring, c)
		ring.centre = Vector2i(1 << 30, 1 << 30)
	net = road_net

func set_offset(o: Vector2i) -> void:
	offset = o
	for ring in _rings:
		for chunk: Chunk in ring.chunks.values():
			if chunk.node:
				chunk.node.position = _local(chunk.origin)

func _local(abs_p: Vector3) -> Vector3:
	var w := world.size_m().x
	return Vector3(wrapf(abs_p.x - offset.x, -w * 0.5, w * 0.5), abs_p.y, abs_p.z - offset.y)

func _exit_tree() -> void:
	for ring in _rings:
		for chunk: Chunk in ring.chunks.values():
			if chunk.task >= 0:
				WorkerThreadPool.wait_for_task_completion(chunk.task)
				chunk.task = -1

# ---------------------------------------------------------------- planning (worker threads)

## 0-1 from a grid cell; `salt` picks an independent roll.
static func _roll(ix: int, iz: int, salt: int) -> float:
	return WorldData.hash2(ix * 7 + salt * 7919, iz * 13 - salt * 104729)

func _layer_at(x: float, z: float) -> Color:
	return world.surface.get_pixel(posmod(int(x / world.mpp + world.width * 0.5), world.width),
		clampi(int(z / world.mpp + world.height * 0.5), 0, world.height - 1))

func _style_of(s: Color) -> String:
	var layer := roundi(s.r * 255.0)
	return world.layer_styles[layer] if layer < world.layer_styles.size() else ""

## Ground height where something can stand, or NAN: dry, not too steep, off the
## road, and clear of settlements and cave entrances.
func _spot(x: float, z: float, max_slope: float, road_gap: float, keep: Array[Vector3]) -> float:
	if net.distance_at(x, z) < WorldRoadNet.HALF_WIDTH + road_gap:
		return NAN
	for k in keep:
		if Vector2(x - k.x, z - k.y).length_squared() < k.z * k.z:
			return NAN
	if world.town_at(x, z):
		return NAN
	var g := world.ground_at(x, z)
	if g < 0.8 or world.water_at(x, z) > g - 0.4:
		return NAN
	var slope := Vector2(world.ground_at(x + 3.0, z) - g, world.ground_at(x, z + 3.0) - g).length() / 3.0
	return g if slope <= max_slope else NAN

func _keep_clear(chunk: Chunk, half: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var w := world.size_m().x
	var all := _clearings
	if wilds:
		all = _clearings + wilds.clearings(Vector2(chunk.origin.x, chunk.origin.z), half + 14.0)
	if ruins:
		all = all + ruins.clearings(Vector2(chunk.origin.x, chunk.origin.z), half + 14.0)
	for c in all:
		var dx := wrapf(c.x - chunk.origin.x, -w * 0.5, w * 0.5)
		if absf(dx) < half + c.z and absf(c.y - chunk.origin.z) < half + c.z:
			out.append(Vector3(chunk.origin.x + dx, c.y, c.z))
	for j in WorldRailNet.get_net().joints_near(chunk.origin.x, chunk.origin.z, half + RAIL_GAP):
		out.append(Vector3(chunk.origin.x + wrapf(j.x - chunk.origin.x, -w * 0.5, w * 0.5), j.y, RAIL_GAP))
	# Cave entrances stay open to view.
	var door := CaveSystem.entrance(world, Vector2i((chunk.origin / WorldStreamer.CELL).floor().x, (chunk.origin / WorldStreamer.CELL).floor().z), WorldStreamer.CELL)
	if not door.is_empty():
		out.append(Vector3(door.at.x, door.at.z, 14.0))
	return out

## The bog pools of a square: [x, z, y, model, scale, yaw, tone]. Both rings ask, so
## it depends on the ground alone.
func _pools_in(chunk: Chunk, half: float) -> Array:
	var out: Array = []
	var keep: Array[Vector3] = []
	var kept := false
	for iz in range(floori((chunk.origin.z - half) / POOL_STEP), floori((chunk.origin.z + half) / POOL_STEP) + 1):
		for ix in range(floori((chunk.origin.x - half) / POOL_STEP), floori((chunk.origin.x + half) / POOL_STEP) + 1):
			var x := (ix + lerpf(0.25, 0.75, _roll(ix, iz, 71))) * POOL_STEP
			var z := (iz + lerpf(0.25, 0.75, _roll(ix, iz, 72))) * POOL_STEP
			var row: Dictionary = TABLE.get(_style_of(_layer_at(x, z)), {})
			if _roll(ix, iz, 73) >= row.get("pools", 0.0):
				continue
			if not kept:
				keep = _keep_clear(chunk, half + 30.0)
				kept = true
			var model: String = POOLS.keys()[int(_roll(ix, iz, 74) * POOLS.size()) % POOLS.size()]
			var info: Array = POOLS[model]
			var k := lerpf(info[2], info[3], _roll(ix, iz, 75))
			var tone := _roll(ix, iz, 76)
			var yaw := tone * 63.0
			var top := _spot(x, z, 0.12, 6.0 + info[0] * k, keep)
			if is_nan(top):
				continue
			# Its bank hides a fall of the ground of up to this much.
			var low := top
			for i in 8:
				var a := TAU * i / 8.0
				var at := _turned(Vector2(cos(a) * (info[0] + POOL_BANK), sin(a) * (info[1] + POOL_BANK)) * k, yaw)
				var g := world.ground_at(x + at.x, z + at.y)
				top = maxf(top, g)
				low = minf(low, g)
			if top - low < 0.5 * k:
				out.append([x, z, top - 0.04, model, k, yaw, tone])
	return out

## A spot of a model standing at `yaw`, as _put() turns it.
static func _turned(p: Vector2, yaw: float) -> Vector2:
	return Vector2(p.x * cos(yaw) + p.y * sin(yaw), -p.x * sin(yaw) + p.y * cos(yaw))

## The pool whose water or bank covers a spot (0 = its middle, 1 = where the water ends), or INF.
static func _in_pool(pools: Array, x: float, z: float, beyond := 0.0) -> float:
	for p: Array in pools:
		var info: Array = POOLS[p[3]]
		var k: float = p[4]
		var d := _turned(Vector2(x - p[0], z - p[1]), -p[5]) / k
		var f := (d / (Vector2(info[0], info[1]) + Vector2.ONE * beyond / k)).length()
		if f < 1.0:
			return f
	return INF

## Pools within `reach` of a spot: x, z, radius that grows no grass.
func pools_near(at: Vector2, reach: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ring := _rings[0]
	var here := Vector2i((at / ring.size).floor())
	var r := ceili(reach / ring.size)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var chunk: Chunk = ring.chunks.get(_wrap(ring, here + Vector2i(dx, dy)))
			if chunk and chunk.task < 0:
				out.append_array(chunk.pools)
	return out

func _put(chunk: Chunk, model: String, style: String, x: float, y: float, z: float, scale_by: float, yaw: float, tone: float) -> void:
	var key := [model, style]
	if not chunk.groups.has(key):
		chunk.groups[key] = PackedFloat32Array()
	var c := cos(yaw) * scale_by
	var s := sin(yaw) * scale_by
	var buf: PackedFloat32Array = chunk.groups[key]
	# Rows of the 3x4 transform, then custom data: tone, and 1 = "use it".
	buf.append_array([c, 0.0, s, x - chunk.origin.x, 0.0, scale_by, 0.0, y, -s, 0.0, c, z - chunk.origin.z, tone, 1.0, 0.0, 0.0])
	chunk.groups[key] = buf

func _plan_trees(chunk: Chunk) -> void:
	var size: float = TREES.chunk
	var x0 := chunk.origin.x - size * 0.5
	var z0 := chunk.origin.z - size * 0.5
	var keep := _keep_clear(chunk, size * 0.5 + 16.0)
	var giants: Array[Vector2] = []
	var pools := _pools_in(chunk, size * 0.5 + 12.0)
	for p: Array in pools:
		if absf(p[0] - chunk.origin.x) <= size * 0.5 and absf(p[1] - chunk.origin.z) <= size * 0.5:
			_put(chunk, p[3], _style_of(_layer_at(p[0], p[1])), p[0], p[2], p[1], p[4], p[5], p[6])
			# Grass clearings are round: one for a round pool, three along a long one.
			var info: Array = POOLS[p[3]]
			for f: float in ([0.0] if info[0] == info[1] else [-0.45, 0.0, 0.45]):
				var at := _turned(Vector2(f * info[0] * p[4], 0.0), p[5])
				chunk.pools.append(Vector3(p[0] + at.x, p[1] + at.y, (info[1] + 0.35) * p[4]))
	for spec: Array in [["giants", GIANT_STEP, 11], ["trees", TREE_STEP, 23], ["rocks", ROCK_STEP, 37], ["wood", TREE_STEP, 83]]:
		var what: String = spec[0]
		var step: float = spec[1]
		var salt: int = spec[2]
		var n := roundi(size / step)
		for j in n:
			for i in n:
				var ix := roundi(x0 / step) + i
				var iz := roundi(z0 / step) + j
				var x := (ix + _roll(ix, iz, salt)) * step
				var z := (iz + _roll(ix, iz, salt + 1)) * step
				var surf := _layer_at(x, z)
				var style := _style_of(surf)
				var row: Dictionary = TABLE.get(style, {})
				var chance: float = row.get(what, 0.0)
				# Woods thin out and thicken over a few hundred metres; deep snow and heights bare them.
				if what != "rocks":
					chance *= smoothstep(0.75, 0.4, surf.g)
					if what == "trees" or chance < 0.5:
						chance *= 0.35 + 1.3 * WorldData.value_noise(x / 170.0 + 31.0, z / 170.0)
				if _roll(ix, iz, salt + 2) >= chance:
					continue
				# Trees stand at the edge of a pool, never in the middle of it.
				if not pools.is_empty() and _in_pool(pools, x, z, 3.0 if what in ["giants", "wood"] else -1.0) < INF:
					continue
				var pick := _roll(ix, iz, salt + 3)
				var size_roll := _roll(ix, iz, salt + 4)
				var tone := _roll(ix, iz, salt + 5)
				var yaw := tone * 63.0
				if what == "rocks":
					var y := _spot(x, z, 1.2, 2.5, keep)
					if is_nan(y):
						continue
					var k := lerpf(0.8, 3.4, size_roll * size_roll)
					_put(chunk, "rock_%d" % int(pick * 6.0), style, x, y - 0.25 * k, z, k, yaw, tone)
					if k > 1.0:
						chunk.solids.append([Vector3(x - chunk.origin.x, y, z - chunk.origin.z), k * 0.8])
					continue
				var list: Array = GIANTS if what == "giants" else (row.get("logs", BOG_WOOD) if what == "wood" else row.tree)
				var model: String = list[int(pick * list.size()) % list.size()]
				var info: Array = MODELS[model]
				var scale_by := lerpf(info[2], info[3], size_roll)
				var y := _spot(x, z, 0.42 if what == "giants" else 0.8, 13.0 if what == "giants" else 3.5, keep)
				if is_nan(y):
					continue
				if what == "giants":
					giants.append(Vector2(x, z))
				elif giants.any(func(g: Vector2) -> bool: return g.distance_squared_to(Vector2(x, z)) < 144.0):
					continue
				_put(chunk, model, style, x, y - 0.12 * scale_by, z, scale_by, yaw, tone)
				if LOW.has(model):
					var low: Array = LOW[model]
					for f: float in ([0.0] if low[1] == 0.0 else [-1.0, -0.5, 0.0, 0.5, 1.0]):
						var at := _turned(Vector2(f * low[1] * scale_by, 0.0), yaw)
						chunk.solids.append([Vector3(x + at.x - chunk.origin.x, y, z + at.y - chunk.origin.z), info[1] * scale_by, low[0] * scale_by])
					continue
				chunk.solids.append([Vector3(x - chunk.origin.x, y, z - chunk.origin.z), info[1] * scale_by])
	chunk.planned = true

func _plan_under(chunk: Chunk) -> void:
	var size: float = UNDER.chunk
	var pools := _pools_in(chunk, size * 0.5 + 14.0)
	for p: Array in pools:
		_plan_pool_side(chunk, p, size * 0.5)
	var keep := _keep_clear(chunk, size * 0.5)
	# Undergrowth comes right up to the houses.
	for i in keep.size():
		keep[i].z = minf(keep[i].z, 14.0)
	# Holding yards are kept free of undergrowth too.
	var w := world.size_m().x
	for pad in world.pads:
		var dx := wrapf(pad.x - chunk.origin.x, -w * 0.5, w * 0.5)
		if absf(dx) < size * 0.5 + pad.z and absf(pad.y - chunk.origin.z) < size * 0.5 + pad.z:
			keep.append(Vector3(chunk.origin.x + dx, pad.y, pad.z))
	var n := roundi(size / UNDER_STEP)
	var ix0 := roundi((chunk.origin.x - size * 0.5) / UNDER_STEP)
	var iz0 := roundi((chunk.origin.z - size * 0.5) / UNDER_STEP)
	for j in n:
		for i in n:
			var ix := ix0 + i
			var iz := iz0 + j
			var x := (ix + _roll(ix, iz, 51)) * UNDER_STEP
			var z := (iz + _roll(ix, iz, 52)) * UNDER_STEP
			var surf := _layer_at(x, z)
			var style := _style_of(surf)
			var row: Dictionary = TABLE.get(style, {})
			var chance: float = row.get("under", 0.0) * smoothstep(0.5, 0.2, surf.g) * (0.2 + 1.6 * WorldData.value_noise(x / 23.0, z / 23.0 + 9.0))
			if _roll(ix, iz, 53) >= chance:
				continue
			var y := _spot(x, z, 0.9, 0.8, keep)
			if is_nan(y) or (not pools.is_empty() and _in_pool(pools, x, z, POOL_BANK) < INF):
				continue
			var list: Array = row.plant
			var model: String = list[int(_roll(ix, iz, 54) * list.size()) % list.size()]
			var info: Array = MODELS[model]
			var tone := _roll(ix, iz, 55)
			_put(chunk, model, style, x, y - 0.05, z, lerpf(info[2], info[3], _roll(ix, iz, 56)), tone * 63.0, tone)
	chunk.planned = true

## Lilypads on a pool, reeds and knees at its edge, moss and bog flowers on its bank:
## the ones that fall in this chunk.
func _plan_pool_side(chunk: Chunk, p: Array, half: float) -> void:
	var info: Array = POOLS[p[3]]
	var k: float = p[4]
	var ix := roundi(p[0] * 3.0)
	var iz := roundi(p[1] * 3.0)
	var style := _style_of(_layer_at(p[0], p[1]))
	var wide := sqrt(info[0] * info[1]) * k
	for ring: Array in [[POOL_FLOATS, 0.2, 0.75, wide * 1.1, 101], [POOL_EDGE, 0.86, 1.0, wide * 2.6, 211], [POOL_BANKS, 1.16, 1.45, wide * 2.4, 307]]:
		for i in int(ring[3]):
			var salt: int = ring[4] + i * 5
			# Bunched to one side, so part of the bank stays open.
			var a := tone_angle(p[6], _roll(ix, iz, salt))
			var f := lerpf(ring[1], ring[2], _roll(ix, iz, salt + 1))
			var at := _turned(Vector2(cos(a) * info[0], sin(a) * info[1]) * k * f, p[5])
			var x: float = p[0] + at.x
			var z: float = p[1] + at.y
			if absf(x - chunk.origin.x) > half or absf(z - chunk.origin.z) > half:
				continue
			var list: Array = ring[0]
			var model: String = list[int(_roll(ix, iz, salt + 2) * list.size()) % list.size()]
			var tone := _roll(ix, iz, salt + 3)
			var y: float = p[2] + POOL_WATER * k
			if f < 0.8:
				y += 0.005
			elif f <= 1.0:
				y -= 0.2
			else:
				y = maxf(world.ground_at(x, z), p[2] + 0.02)
			var m: Array = MODELS[model]
			_put(chunk, model, style, x, y, z, lerpf(m[2], m[3], _roll(ix, iz, salt + 4)), tone * 63.0, tone)

static func tone_angle(lean: float, roll: float) -> float:
	return lean * TAU + (roll + 0.13 * sin(roll * TAU * 3.0)) * TAU * 0.8

# ---------------------------------------------------------------- building (main thread)

func _build(ring: Ring, chunk: Chunk) -> void:
	chunk.node = Node3D.new()
	chunk.node.position = _local(chunk.origin)
	# Far copies of the same trees share one MultiMesh per far model.
	var far := {}
	for key: Array in chunk.groups:
		var info: Array = MODELS.get(key[0], ["", 0.0, 1.0, 1.0])
		if info[0] != "":
			var fk := [info[0], key[1]]
			var all: PackedFloat32Array = far.get(fk, PackedFloat32Array())
			all.append_array(chunk.groups[key])
			far[fk] = all
	for key: Array in far:
		var mi := _multi(_mesh_for(key[0], key[1]), far[key])
		mi.visibility_range_begin = NEAR_END * view
		mi.visibility_range_end = FAR_END * view
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.node.add_child(mi)
	_dress(ring, chunk)
	add_child(chunk.node)

## How far off a model is drawn.
func _seen(ring: Ring, model: String) -> float:
	if ring.size == UNDER.chunk:
		return 150.0 * view
	if model.begins_with("rock_") or POOLS.has(model):
		return 700.0 * view
	return (NEAR_END if MODELS[model][0] != "" else 600.0) * view

## Stands the models near enough to draw and takes the others down. The margin
## covers where in its chunk the player, and the middle of the trees, can be.
func _dress(ring: Ring, chunk: Chunk) -> void:
	chunk.stale = false
	var away := Vector2(_wrap(ring, chunk.key - ring.centre)).length() * ring.size
	for key: Array in chunk.groups:
		var model: String = key[0]
		var end := _seen(ring, model)
		if chunk.parts.has(key):
			if away > end + ring.size * 2.5:
				(chunk.parts[key] as Node).queue_free()
				chunk.parts.erase(key)
		elif away < end + ring.size * 1.5:
			var mi := _multi(_mesh_for(model, key[1]), chunk.groups[key])
			mi.visibility_range_end = end
			if ring.size == UNDER.chunk and not UNDER_SHADOW.has(model):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk.node.add_child(mi)
			chunk.parts[key] = mi

static func _multi(mesh: Mesh, buf: PackedFloat32Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = buf.size() / 16
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	return mi

## A model as one mesh, its materials recoloured with the style's palette.
func _mesh_for(model: String, style: String) -> Mesh:
	var pal: TreePalette = _palettes[style]
	var key := "%s:%d" % [model, 0 if model.begins_with("rock_") else pal.get_instance_id()]
	if _meshes.has(key):
		return _meshes[key]
	var out := ArrayMesh.new()
	if model.begins_with("rock_"):
		var src := RockMesh.mesh(ROCKS[int(model.trim_prefix("rock_"))], 0)
		for s in src.get_surface_count():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(s))
			out.surface_set_material(s, _rock_material())
	else:
		var scene: Node = (load((GROVE.get_base_dir().get_base_dir() + "/" + ELSEWHERE[model] if ELSEWHERE.has(model) else GROVE) + model + ".glb") as PackedScene).instantiate()
		for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s)
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
				var tinted := TreeTint.material_for(pal, mat.resource_name if mat else "")
				out.surface_set_material(out.get_surface_count() - 1, tinted if tinted else mat)
		scene.free()
	_meshes[key] = out
	return out

func _rock_material() -> Material:
	if _rock_mat == null:
		var rock := MapTileset.load_style(WorldGround.ROCK_STYLE)
		var m := StandardMaterial3D.new()
		m.albedo_texture = rock.wall_albedo
		m.albedo_color = Color(0.62, 0.6, 0.58)
		m.normal_enabled = rock.wall_normal != null
		m.normal_texture = rock.wall_normal
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.22
		m.roughness = 0.92
		_rock_mat = m
	return _rock_mat

# ---------------------------------------------------------------- solid trunks

## Bodies for the chunks around the player only.
func _update_solids(abs_p: Vector3) -> void:
	var ring := _rings[0]
	var here := Vector2i(floori(abs_p.x / ring.size), floori(abs_p.z / ring.size))
	for chunk: Chunk in ring.chunks.values():
		if chunk.node == null:
			continue
		var d := _wrap(ring, chunk.key - here)
		var near := maxi(absi(d.x), absi(d.y)) <= 1
		if near and chunk.body == null and not chunk.solids.is_empty():
			chunk.body = StaticBody3D.new()
			for s: Array in chunk.solids:
				var r := maxf(snappedf(s[1], 0.25), 0.25)
				var tall: float = snappedf(s[2], 0.2) if s.size() > 2 else 10.0
				var up := tall * 0.5 - 0.2 if s.size() > 2 else minf(4.0, r)
				PhysicsServer3D.body_add_shape(chunk.body.get_rid(), _cylinder(r, tall).get_rid(), Transform3D(Basis(), (s[0] as Vector3) + Vector3.UP * up))
			chunk.node.add_child(chunk.body)
		elif not near and chunk.body:
			chunk.body.queue_free()
			chunk.body = null

func _cylinder(r: float, tall: float) -> CylinderShape3D:
	var key := Vector2(r, tall)
	if not _shapes.has(key):
		var c := CylinderShape3D.new()
		c.radius = r
		c.height = tall
		_shapes[key] = c
	return _shapes[key]
