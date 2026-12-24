class_name WorldWilds
extends Node
## What lives in the open country: packs, herds, camps and worse, each holding
## a range of its own. Nothing is stored for them: the world is cut into
## CELL-metre cells and a cell's ground, region and position say whether
## something lives there, what, and where. Settlements, Holdings, rifts, quest
## areas and roads are left alone.
##
## A range near the player gets its den (WorldSetPieces) and its creatures
## (CreatureBand). Kills are remembered in GameState.world_wilds, id ->
## {"dead": [posts], "at"}; RETURN_AFTER seconds of world time after
## the last kill something has moved back in.
## Creatures are the Area Level of the region they live in, never the player's.

const CELL := 400.0
## Share of cells where something lives, before the ground has its say.
const SHARE := 0.6
const HUNTING_SHARE := 0.95
const HUNTING_REACH := 1800.0
const LOAD_RADIUS := 190.0
const UNLOAD_RADIUS := 250.0
const RETURN_AFTER := 2700.0
const TICK := 0.5
const ROAD_GAP := 55.0
## Metres kept clear round other places, past their own grounds.
const PLACE_GAP := 120.0
const MAX_BANDS := 4
## Easy first fights outside the town a new character starts in: [group, metres
## past its edge, compass-like angle in degrees (0 east, 90 south)]. Each moves
## round the town until it finds level ground off the roads.
const STARTERS := [["boars", 60.0, 200.0], ["wolves", 110.0, -40.0], ["boars", 90.0, 270.0]]
## Kept empty for a quest (the user's ruling).
const EMPTY_REGIONS := ["region_014"]
const MAW_REGION := "region_012"

## units: [roster id, fewest, most]. den: pieces as WorldSetPieces takes them.
## clear: metres round the middle without trees. Placeholder counts.
const GROUPS := {
	"wolves": {"units": [["dire_wolf", 3, 5]], "way": CreatureBand.Way.ROAM, "range": 70.0, "clear": 9.0,
		"den": [{"model": "sites/beast_den", "at": Vector2(0, -4)}, {"model": "sites/bone_heap", "at": Vector2(5, 5), "turn": 40}]},
	"boars": {"units": [["bristleback_boar", 2, 4]], "way": CreatureBand.Way.GRAZE, "range": 45.0, "clear": 0.0, "den": []},
	"bandits": {"units": [["unchartered_bandit", 3, 5]], "way": CreatureBand.Way.CAMP, "range": 16.0, "clear": 11.0,
		"den": [{"model": "sites/campfire", "at": Vector2(0, 0)}, {"model": "sites/tent", "at": Vector2(-4.6, -4.2), "turn": 40}, {"model": "sites/tent", "at": Vector2(4.8, -3.8), "turn": -45},
			{"model": "props/crate_stack", "at": Vector2(0.4, -6.2), "turn": 15}]},
	"orcs": {"units": [["orc_grunt", 1, 2], ["orc_runt", 2, 3], ["orc_archer", 1, 1]], "way": CreatureBand.Way.CAMP, "range": 20.0, "clear": 13.0,
		"den": [{"model": "sites/campfire", "at": Vector2(0, 0)}, {"model": "sites/tent", "at": Vector2(-6, -4), "turn": 55, "size": 1.25}, {"model": "sites/palisade", "at": Vector2(-3, -9.5), "turn": 10},
			{"model": "sites/palisade", "at": Vector2(2.2, -9.8), "turn": -6}, {"model": "sites/bone_heap", "at": Vector2(6, -3)}, {"model": "props/hide_rack", "at": Vector2(6.5, 2.5), "turn": -70}]},
	"shardlings": {"units": [["aetherial_shardling", 4, 6], ["crystal_wolf", 0, 2]], "way": CreatureBand.Way.GRAZE, "range": 28.0, "clear": 8.0,
		"den": [{"model": "sites/standing_stone", "at": Vector2(0, 0), "turn": 20}]},
	"hollowed": {"units": [["hollowed_remnant", 1, 2], ["hollowed_lurcher", 2, 4]], "way": CreatureBand.Way.STILL, "range": 18.0, "clear": 10.0,
		"den": [{"model": "sites/ruin_wall", "at": Vector2(0, -5), "turn": 8}, {"model": "sites/ruin_wall", "at": Vector2(-7, 1), "turn": 95}]},
	"maw": {"units": [["maw_hound", 3, 5], ["maw_gape", 0, 1]], "way": CreatureBand.Way.ROAM, "range": 55.0, "clear": 9.0,
		"den": [{"model": "sites/ribcage", "at": Vector2(0, 0), "turn": 25}, {"model": "sites/bone_heap", "at": Vector2(-5, 3), "turn": 80}]},
}
## Ground style -> group -> weight. Styles left out are empty country.
## No dragons: they are legends, met only at their own named places.
const TABLE := {
	"forest_plains": {"wolves": 3.0, "boars": 4.0, "bandits": 3.0, "shardlings": 1.0},
	"forest_hills": {"wolves": 4.0, "boars": 3.0, "bandits": 2.0, "hollowed": 1.0},
	"forest_river_valley": {"wolves": 2.0, "boars": 3.0, "shardlings": 4.0},
	"forest_aspen": {"wolves": 4.0, "boars": 4.0, "shardlings": 1.0},
	"snow_tundra": {"wolves": 5.0, "hollowed": 2.0},
	"snow_taiga": {"wolves": 5.0, "boars": 2.0, "bandits": 1.0},
	"snow_frostwood": {"wolves": 4.0, "hollowed": 3.0, "shardlings": 1.0},
	"snow_glacier_pass": {"wolves": 2.0},
	"wilds_scrubland": {"orcs": 4.0, "boars": 3.0, "bandits": 2.0, "wolves": 1.0},
	"wilds_savannah": {"orcs": 4.0, "boars": 4.0, "wolves": 2.0},
	"desert_plateau": {"orcs": 3.0, "bandits": 3.0, "hollowed": 1.0},
	"desert_dunes": {"hollowed": 2.0, "bandits": 1.0},
	"desert_mesa": {"orcs": 3.0, "hollowed": 1.0},
	"desert_badlands": {"orcs": 3.0, "maw": 1.0},
	"wetland_jungle": {"boars": 3.0, "shardlings": 3.0, "hollowed": 1.0},
	"wetland_bayou": {"hollowed": 4.0, "boars": 2.0, "shardlings": 1.0},
	"pale_bone_flats": {"hollowed": 4.0},
	"pale_unbuilt": {"hollowed": 4.0},
}

var host: CampaignWorld
var pieces: WorldSetPieces
## Off while a test or a quest wants the country empty.
var enabled := true
var _bands := {}               ## id -> CreatureBand
var _tick := 0.0
var _places: Array[Vector3] = []       ## x, z, radius kept clear (world metres)
var _hunting: Array[Vector2] = []
var _starters: Array[Dictionary] = []
var _regions: WorldRegions
var _known := {}               ## cell -> range, filled from any thread
var _lock := Mutex.new()

func _init(world_host: CampaignWorld, set_pieces: WorldSetPieces) -> void:
	host = world_host
	pieces = set_pieces
	name = "Wilds"
	var half := host.world.size_m() * 0.5
	_regions = WorldRegions.load_file(host.world.width, host.world.height)
	for n in WorldNodes.load_file().nodes:
		var at := Vector2(n.x, n.z) - half
		if n.get("kind", "") == "hunting_ground":
			_hunting.append(at)
		else:
			_places.append(Vector3(at.x, at.y, WorldPlaceTracker.radius(n) + PLACE_GAP))
	for s in WorldRifts.load_sites():
		_places.append(Vector3(float(s.x) - half.x, float(s.z) - half.y, PLACE_GAP))
	for s in Constellations.load_shrines():
		_places.append(Vector3(float(s.x) - half.x, float(s.z) - half.y, PLACE_GAP))
	for s in WorldQuestSites.load_sites():
		_places.append(Vector3(float(s.x) - half.x, float(s.z) - half.y, WorldQuestSites.LOAD_RADIUS))
	_place_starters()

func _place_starters() -> void:
	var start := host.world.from_pixel(Vector2(host.world.start_pixel) + Vector2(0.5, 0.5))
	for i in STARTERS.size():
		var s: Array = STARTERS[i]
		for k in 24:
			# 0, 10, -10, 20, -20 ... degrees off the angle asked for
			var off := (k + 1) / 2 * (10.0 if k % 2 == 1 else -10.0)
			var way := Vector2.from_angle(deg_to_rad(float(s[2]) + off))
			var p := Vector2(start.x, start.z)
			while host.world.town_at(p.x, p.y) != null:
				p += way * 20.0
			p += way * float(s[1])
			if host.world.town_at(p.x, p.y) == null and not near_road(host.flora.net, p) and level_ground(host.world, p, 9.0, 3.5):
				_starters.append({"id": "start_%d" % i, "group": s[0], "at": p, "turn": 0.0, "seed": i + 1, "easy": true})
				break

# ---------------------------------------------------------------- who lives where

static func _roll(c: Vector2i, salt: int) -> float:
	return WorldData.hash2(c.x * 11 + salt * 6421, c.y * 17 - salt * 90533)

func cell_of(p: Vector2) -> Vector2i:
	var n := roundi(host.world.size_m().x / CELL)
	return Vector2i(posmod(floori(p.x / CELL) + n / 2, n) - n / 2, floori(p.y / CELL))

## The range in a cell: {id, group, at (world metres), turn, seed}, or {}.
## Safe on worker threads (WorldFlora asks, to keep dens clear of trees).
func range_in(c: Vector2i) -> Dictionary:
	_lock.lock()
	var known: Variant = _known.get(c)
	_lock.unlock()
	if known != null:
		return known
	var found := _find(c)
	_lock.lock()
	_known[c] = found
	_lock.unlock()
	return found

func _find(c: Vector2i) -> Dictionary:
	var world := host.world
	var middle := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
	var hunted := _hunted(middle)
	if _roll(c, 1) > (HUNTING_SHARE if hunted else SHARE):
		return {}
	for attempt in 5:
		var p := (Vector2(c) + Vector2(0.18, 0.18) + 0.64 * Vector2(_roll(c, 10 + attempt), _roll(c, 30 + attempt))) * CELL
		if absf(p.y) > world.size_m().y * 0.47 or not _suits(p):
			continue
		if _region(p) in EMPTY_REGIONS:
			return {}
		var row := row_at(p, hunted)
		if row.is_empty():
			continue
		return {"id": "range_%d_%d" % [c.x, c.y], "group": _pick(row, _roll(c, 5)), "at": p, "turn": _roll(c, 6) * 360.0, "seed": int(_roll(c, 7) * 1e6)}
	return {}

func _region(p: Vector2) -> String:
	return str(_regions.region_at(host.world.to_pixel(Vector3(p.x, 0.0, p.y))).get("id", ""))

func _hunted(p: Vector2) -> bool:
	return _hunting.any(func(h: Vector2) -> bool: return _delta(p, h).length() < HUNTING_REACH)

## Group -> weight for what lives on the ground at a spot; empty where nothing does.
func row_at(p: Vector2, hunted := _hunted(p)) -> Dictionary:
	var region := _region(p)
	var row: Dictionary = TABLE.get(host.world.style_at(Vector3(p.x, 0.0, p.y)), {})
	if row.is_empty() or region in EMPTY_REGIONS:
		return {}
	if region == MAW_REGION:
		return {"maw": 5.0, "hollowed": 2.0}
	return {"wolves": 3.0, "boars": 3.0} if hunted else row

func _suits(p: Vector2) -> bool:
	for k in _places:
		if _delta(p, Vector2(k.x, k.y)).length() < k.z:
			return false
	if near_road(host.flora.net, p):
		return false
	return level_ground(host.world, p, 9.0, 3.5)

## Away from every settlement, Holding, rift and quest area.
func is_wild(p: Vector2) -> bool:
	return _places.all(func(k: Vector3) -> bool: return _delta(p, Vector2(k.x, k.y)).length() >= k.z)

## In a region kept empty for a quest.
func is_empty_region(p: Vector2) -> bool:
	return _region(p) in EMPTY_REGIONS

## Whether a road passes within about 60 m.
static func near_road(net: WorldRoadNet, p: Vector2) -> bool:
	for i in 7:
		var q := p + (Vector2.from_angle(TAU * i / 6.0) * ROAD_GAP * 0.6 if i < 6 else Vector2.ZERO)
		if net.distance_at(q.x, q.y) < 30.0:
			return true
	return false

## Dry, and no more than `rise` metres from lowest to highest within `r`.
static func level_ground(world: WorldData, p: Vector2, r: float, rise: float) -> bool:
	var low := INF
	var high := -INF
	for i in 9:
		var q := p + (Vector2.from_angle(TAU * i / 8.0) * r if i < 8 else Vector2.ZERO)
		var g := world.ground_at(q.x, q.y)
		if g < 1.0 or world.water_at(q.x, q.y) > g - 0.3:
			return false
		low = minf(low, g)
		high = maxf(high, g)
	return high - low <= rise

static func _pick(row: Dictionary, roll: float) -> String:
	var total := 0.0
	for k: String in row:
		total += float(row[k])
	var r := roll * total
	for k: String in row:
		r -= float(row[k])
		if r < 0.0:
			return k
	return row.keys()[-1]

## Its creatures, the same every time: a post each round the middle. An easy
## range has the fewest its group comes in, and no champion.
static func posts_of(info: Dictionary) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = info.seed
	var group: Dictionary = GROUPS[info.group]
	var out: Array[Dictionary] = []
	for u: Array in group.units:
		for i in rng.randi_range(u[1], u[1] if info.has("easy") else u[2]):
			out.append({"unit": u[0]})
	var turn := rng.randf() * TAU
	for i in out.size():
		out[i]["at"] = Vector2.from_angle(turn + TAU * i / out.size()) * rng.randf_range(3.2, 5.5)
	if rng.randf() < 0.22 and not info.has("easy"):
		out[0]["rarity"] = Constants.EnemyRarity.CHAMPION
	return out

## Clear ground for WorldFlora: x, z, radius of dens within `reach` of a spot.
func clearings(p: Vector2, reach: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var near: Array[Dictionary] = []
	for s in _starters:
		var d := _delta(p, s.at)
		if maxf(absf(d.x), absf(d.y)) < reach + float(GROUPS[s.group].clear):
			near.append(s)
	var seen := {}
	var steps := ceili(2.0 * reach / CELL)
	for y in steps + 1:
		for x in steps + 1:
			var c := cell_of(p + (Vector2(x, y) / steps * 2.0 - Vector2.ONE) * reach)
			if not seen.has(c):
				seen[c] = true
				near.append(range_in(c))
	for info in near:
		if not info.is_empty() and float(GROUPS[info.group].clear) > 0.0:
			out.append(Vector3(info.at.x, info.at.y, GROUPS[info.group].clear))
	return out

func _delta(a: Vector2, b: Vector2) -> Vector2:
	var w := host.world.size_m().x
	return Vector2(wrapf(b.x - a.x, -w * 0.5, w * 0.5), b.y - a.y)

# ---------------------------------------------------------------- round the player

## Creatures in the ranges standing now.
func living_near() -> int:
	var n := 0
	for b: CreatureBand in _bands.values():
		n += b.size()
	return n

func band(id: String) -> CreatureBand:
	return _bands.get(id)

func _physics_process(delta: float) -> void:
	if host.player == null:
		return
	var abs_p := host.player_world_position()
	var here := Vector2(abs_p.x, abs_p.z)
	for b: CreatureBand in _bands.values():
		b.update(delta, here)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	var wanted := {}
	if enabled:
		var c := cell_of(here)
		var near := _starters.duplicate()
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				near.append(range_in(cell_of((Vector2(c) + Vector2(dx + 0.5, dy + 0.5)) * CELL)))
		for info: Dictionary in near:
			if not info.is_empty() and _delta(here, info.at).length() < (UNLOAD_RADIUS if _bands.has(info.id) else LOAD_RADIUS):
				wanted[info.id] = info
	for id: String in _bands.keys():
		if not wanted.has(id):
			_remove(id)
	for id: String in wanted:
		if not _bands.has(id) and _bands.size() < MAX_BANDS:
			_settle(wanted[id])

func _settle(info: Dictionary) -> void:
	var group: Dictionary = GROUPS[info.group]
	var saved: Dictionary = GameState.world_wilds.get(info.id, {})
	if not saved.is_empty() and host.sim.clock - float(saved.get("at", 0.0)) > RETURN_AFTER:
		GameState.world_wilds.erase(info.id)
		saved = {}
	var b := CreatureBand.new(host, info.at, group.range, group.way, host.area_level_at(info.at), posts_of(info), saved.get("dead", []))
	b.died.connect(_on_died.bind(info.id))
	_bands[info.id] = b
	pieces.stand(info.id, info.at, info.turn, group.den)

func _on_died(post: int, id: String) -> void:
	var saved: Dictionary = GameState.world_wilds.get(id, {"dead": []})
	(saved.dead as Array).append(post)
	saved["at"] = host.sim.clock
	GameState.world_wilds[id] = saved

func _remove(id: String) -> void:
	(_bands[id] as CreatureBand).withdraw()
	_bands.erase(id)
	pieces.drop(id)

## Takes everything down (a warp).
func clear() -> void:
	for id: String in _bands.keys():
		_remove(id)
