class_name WorldRuins
extends Node
## Ruins of the lost builders in the open country. A slab in each hides the stairs
## to a crypt (WorldCrypt) with a good chest (RuinChest). They are on no map, get no
## banner and nobody speaks of them.
##
## Nothing is stored for them: the world is cut into CELL-metre cells, and a
## cell's position and ground say whether a ruin stands there, where, and what
## it looks like. A LAYOUTS function lays each one out from its own seed.
## Settlements, roads, dens, the railway and cave mouths are left alone.
## An opened chest stays open: GameState.world_ruins, id -> true.

const CELL := 1000.0
## Share of cases where a cell gets one, before the ground has its say. Placeholder.
const SHARE := 0.55
const LOAD_RADIUS := 420.0
const UNLOAD_RADIUS := 500.0
## The slab over the crypt is laid only this near.
const CRYPT_RADIUS := 110.0
const CRYPT_UNLOAD := 140.0
const TICK := 0.5
## Metres round the middle without trees, and without grass round the stairs.
const CLEARING := 13.0
const STAIR_CLEARING := 3.4
## Ground this level, this far out.
const LEVEL := Vector2(12.0, 1.9)
const DEN_GAP := 35.0
const PLACE_GAP := 45.0
const LAYOUTS := ["avenue", "court", "hall", "graves", "gate", "obelisks"]
const R := "rocks/"

var host: CampaignWorld
var _up := {}         ## id -> the ruin's info, its stones standing
var _open := {}       ## id -> [WorldCrypt, RuinChest (null while the slab lies)]
var _scenes := {}     ## crypt model -> PackedScene, while any ruin stands
var _asked := false
var _tick := 0.0
var _known := {}      ## cell -> ruin, filled from any thread
var _lock := Mutex.new()

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	name = "Ruins"

# ---------------------------------------------------------------- which stands where

static func _roll(c: Vector2i, salt: int) -> float:
	return WorldData.hash2(c.x * 23 + salt * 4783, c.y * 31 - salt * 70117)

func cell_of(p: Vector2) -> Vector2i:
	var n := roundi(host.world.size_m().x / CELL)
	return Vector2i(posmod(floori(p.x / CELL) + n / 2, n) - n / 2, floori(p.y / CELL))

## The ruin in a cell: {id, kind, at (world metres), turn, seed, stairs (world
## metres), stairs_turn, room}, or {}. Safe on worker threads (WorldFlora asks).
func ruin_in(c: Vector2i) -> Dictionary:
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
	if _roll(c, 1) > SHARE:
		return {}
	for attempt in 6:
		var p := (Vector2(c) + Vector2(0.1, 0.1) + 0.8 * Vector2(_roll(c, 10 + attempt), _roll(c, 30 + attempt))) * CELL
		if absf(p.y) > host.world.size_m().y * 0.47 or not _suits(p):
			continue
		var info := {"id": "ruin_%d_%d" % [c.x, c.y], "kind": LAYOUTS[mini(int(_roll(c, 5) * LAYOUTS.size()), LAYOUTS.size() - 1)],
			"at": p, "seed": int(_roll(c, 7) * 1e6), "room": "crypt_vault" if _roll(c, 8) < 0.55 else "crypt_gallery"}
		var plan := layout(info)
		# Turned until the crypt lies under a rise, not out in the open air.
		for i in 8:
			var turn := _roll(c, 6) * 360.0 + i * 45.0
			info["turn"] = turn
			info["stairs"] = p + WorldSetPieces.turned(plan.stairs, turn)
			info["stairs_turn"] = turn + float(plan.stairs_turn)
			if WorldCrypt.fits(host.world, info.stairs, info.stairs_turn, info.room):
				return info
	return {}

func _suits(p: Vector2) -> bool:
	if not WorldWilds.level_ground(host.world, p, LEVEL.x, LEVEL.y) or not host.wilds.is_wild(p) or host.wilds.is_empty_region(p):
		return false
	if WorldWilds.near_road(host.flora.net, p) or not WorldRailNet.get_net().joints_near(p.x, p.y, PLACE_GAP).is_empty():
		return false
	for den in host.wilds.clearings(p, DEN_GAP):
		if _delta(p, Vector2(den.x, den.y)).length() < DEN_GAP + den.z:
			return false
	for dy in [-PLACE_GAP, 0.0, PLACE_GAP]:
		for dx in [-PLACE_GAP, 0.0, PLACE_GAP]:
			var door := CaveSystem.entrance(host.world, Vector2i(floori((p.x + dx) / WorldStreamer.CELL), floori((p.y + dy) / WorldStreamer.CELL)), WorldStreamer.CELL)
			if not door.is_empty() and _delta(p, Vector2(door.at.x, door.at.z)).length() < PLACE_GAP:
				return false
	return true

func _delta(a: Vector2, b: Vector2) -> Vector2:
	var w := host.world.size_m().x
	return Vector2(wrapf(b.x - a.x, -w * 0.5, w * 0.5), b.y - a.y)

## Ruins whose cells touch the square `reach` round a spot.
func near(p: Vector2, reach: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	var steps := maxi(ceili(2.0 * reach / CELL), 1)
	for y in steps + 1:
		for x in steps + 1:
			var c := cell_of(p + (Vector2(x, y) / steps * 2.0 - Vector2.ONE) * reach)
			if not seen.has(c):
				seen[c] = true
				var info := ruin_in(c)
				if not info.is_empty():
					out.append(info)
	return out

## Ground WorldFlora keeps clear: x, z, radius.
func clearings(p: Vector2, reach: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for info in near(p, reach + CLEARING):
		out.append(Vector3(info.at.x, info.at.y, CLEARING))
	return out

## Grass grows through a ruin and over its slab, but not over open stairs (WorldGrass).
func bare_spots(p: Vector2, reach: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for id: String in _open:
		var info: Dictionary = _up[id]
		if (_open[id][0] as WorldCrypt).is_open and _delta(p, info.stairs).length() < reach + CLEARING:
			out.append(Vector3(info.stairs.x, info.stairs.y, STAIR_CLEARING))
	return out

static func is_looted(id: String) -> bool:
	return GameState.world_ruins.has(id)

# ---------------------------------------------------------------- how they are laid out

## {"pieces": WorldSetPieces pieces, "stairs": Vector2, "stairs_turn": degrees}.
## Offsets are metres, x right, y out of the front. The same every time.
static func layout(info: Dictionary) -> Dictionary:
	var plan := Plan.new(int(info.seed))
	match str(info.kind):
		"avenue": plan.avenue()
		"court": plan.court()
		"hall": plan.hall()
		"graves": plan.graves()
		"gate": plan.gate()
		_: plan.obelisks()
	plan.litter()
	return {"pieces": plan.pieces, "stairs": plan.stairs, "stairs_turn": plan.stairs_turn}

class Plan:
	const COLUMNS := {"column_a": 3.0, "column_b": 3.0, "column_c": 2.0, "column_fallen": 1.0, "": 1.0}
	## Metres from its middle a piece fills, for the litter to keep off.
	const FILLS := {"column_fallen": 2.2, "statue_a": 1.9, "statue_b": 2.4, "obelisk_a": 1.4, "obelisk_b": 1.8, "ruin_wall_a": 1.6, "ruin_wall_b": 1.8, "grave": 1.5}

	var rng := RandomNumberGenerator.new()
	var pieces: Array[Dictionary] = []
	var stairs := Vector2.ZERO
	var stairs_turn := 0.0
	var _taken: Array[Vector3] = []

	func _init(from: int) -> void:
		rng.seed = from

	## `turn` 0 faces a piece's front out of the front of the ruin.
	func put(model: String, at: Vector2, turn := 0.0, size := 1.0) -> void:
		if model == "":
			return
		# The models face +X.
		pieces.append({"model": R + model, "at": at, "turn": turn - 90.0, "size": size})
		_taken.append(Vector3(at.x, at.y, float(FILLS.get(model, 1.1)) * size))

	## An arch across the way through; its feet stand either side.
	func arch(model: String, at: Vector2, size: float, turn := 0.0) -> void:
		put(model, at, turn, size)
		_taken.pop_back()
		for side in [-1.0, 1.0]:
			var foot := at + WorldSetPieces.turned(Vector2(side * 5.2 * size, 0.0), turn)
			_taken.append(Vector3(foot.x, foot.y, 1.3 * size))
		_taken.append(Vector3(at.x, at.y, 1.5))

	## Stairs down, entered from their front. They need 4 by 6 metres.
	func dig(at: Vector2, turn := 0.0) -> void:
		stairs = at
		stairs_turn = turn
		for y: float in [-1.5, 1.0, 3.4]:
			var p := at + WorldSetPieces.turned(Vector2(0.0, y), turn)
			_taken.append(Vector3(p.x, p.y, 2.2))

	func column() -> String:
		return WorldWilds._pick(COLUMNS, rng.randf())

	func one(of: Array) -> String:
		return of[rng.randi_range(0, of.size() - 1)]

	func sway(by: float) -> float:
		return rng.randf_range(-by, by)

	## Two rows of columns from a gate to what they led to.
	func avenue() -> void:
		var rows := rng.randi_range(3, 5)
		var step := 4.0
		var back := -step * (rows - 1) * 0.5
		for i in rows:
			for side in [-1.0, 1.0]:
				put(column(), Vector2(side * 3.7, back + i * step), rng.randi_range(0, 3) * 90.0 + sway(4.0))
		if rng.randf() < 0.75:
			arch(one(["ruin_arch_a", "ruin_arch_b", "ruin_arch_lintel"]), Vector2(0.0, -back + 3.4), 0.66)
		put(one(["statue_b", "statue_a", "obelisk_b"]), Vector2(0.0, back - 3.0))
		dig(Vector2(0.0, back + 2.6))

	## A ring of columns round the stairs, and a warden over them.
	func court() -> void:
		var count := rng.randi_range(6, 9)
		var r := rng.randf_range(7.8, 9.0)
		var start := rng.randf() * TAU
		for i in count:
			var a := start + TAU * i / count
			put(column(), Vector2.from_angle(a) * r, 90.0 - rad_to_deg(a) + sway(5.0))
		put(one(["obelisk_a", "statue_a", "statue_b"]), Vector2(0.0, -4.4))
		dig(Vector2(0.0, 1.0))

	## Four walls, most of them, and a way in.
	func hall() -> void:
		var wide := rng.randi_range(3, 4)
		var deep := 3
		var seg := 3.1
		var half := Vector2(wide, deep) * seg * 0.5
		for i in wide:
			_wall(Vector2((i - (wide - 1) * 0.5) * seg, -half.y), 0.0, 0.15)
		for i in deep:
			var y := (i - 1) * seg
			_wall(Vector2(-half.x, y), 90.0, 0.25)
			_wall(Vector2(half.x, y), -90.0, 0.25)
		arch(one(["ruin_arch_b", "ruin_arch_lintel", "ruin_arch_a"]), Vector2(0.0, half.y), minf(half.x * 2.0 / 12.2, 0.8))
		for side in [-1.0, 1.0]:
			put(one(["column_b", "column_c", "column_c", ""]), Vector2(side * (half.x - 1.4), -0.4), rng.randi_range(0, 3) * 90.0)
		dig(Vector2(0.0, -0.7))

	func _wall(at: Vector2, turn: float, lost: float) -> void:
		if rng.randf() >= lost:
			put(one(["ruin_wall_a", "ruin_wall_b", "ruin_wall_b"]), at, turn + sway(2.0))

	## Rows of graves before a warden.
	func graves() -> void:
		put("statue_a" if rng.randf() < 0.7 else "statue_b", Vector2(0.0, -6.2))
		for y: float in [-1.6, 2.4, 6.4]:
			for i in 4:
				if rng.randf() < 0.78:
					put(one(["grave", "grave", "tombstone"]), Vector2((i - 1.5) * 2.8 + (2.1 if i > 1 else -2.1) + sway(0.2), y + sway(0.3)), sway(7.0))
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.7:
				put(one(["ruin_wall_a", "ruin_wall_b"]), Vector2(side * 9.4, rng.randf_range(-4.0, 4.0)), -side * 90.0)
		dig(Vector2(0.0, -0.8))

	## A gate with its wall gone, but for the ends.
	func gate() -> void:
		var size := rng.randf_range(0.7, 0.85)
		arch(one(["ruin_arch_lintel", "ruin_arch_a", "ruin_arch_b"]), Vector2.ZERO, size)
		for side in [-1.0, 1.0]:
			put(one(["ruin_wall_a", "ruin_wall_b"]), Vector2(side * (6.2 * size + 1.7), 0.0), sway(3.0))
			put(one(["obelisk_b", "column_b", "column_a", "column_fallen"]), Vector2(side * rng.randf_range(4.5, 6.0), rng.randf_range(4.5, 7.0)), rng.randf() * 360.0)
		dig(Vector2(0.0, -4.8))

	## Obelisks at the corners; one or two still burn.
	func obelisks() -> void:
		var r := rng.randf_range(4.6, 6.2)
		var lit := rng.randi_range(0, 3)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			put("obelisk_a" if i == lit or rng.randf() < 0.2 else one(["obelisk_b", "obelisk_b", "column_c"]), Vector2.from_angle(a) * r * 1.3, 90.0 - rad_to_deg(a))
		put("column_fallen", Vector2(sway(2.0), -r - 1.8), 90.0 + sway(25.0))
		dig(Vector2.ZERO)

	## Old floor, so the slab is not the only flat stone, then fallen blocks wherever there is room.
	func litter() -> void:
		var floors := rng.randi_range(3, 5)
		for attempt in 60:
			if floors == 0:
				break
			var at := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 10.0)
			if _taken.all(func(t: Vector3) -> bool: return at.distance_to(Vector2(t.x, t.y)) > t.z + 1.5):
				put("ruin_paving", at, rng.randi_range(0, 3) * 90.0 + sway(3.0), rng.randf_range(0.85, 1.05))
				_taken[-1] = Vector3(at.x, at.y, 0.9)
				floors -= 1
		var left := rng.randi_range(4, 8)
		for attempt in 40:
			if left == 0:
				return
			var at := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 11.0)
			if _taken.all(func(t: Vector3) -> bool: return at.distance_to(Vector2(t.x, t.y)) > t.z + 1.2):
				put(one(["rubble_a", "rubble_b", "rubble_b", "rubble_b", "column_c"]), at, rng.randf() * 360.0, rng.randf_range(0.75, 1.1))
				left -= 1

# ---------------------------------------------------------------- round the player

## The crypt and chest of a ruin you are near, or null.
func crypt(id: String) -> WorldCrypt:
	return _open[id][0] if _open.has(id) else null

func chest(id: String) -> RuinChest:
	return _open[id][1] if _open.has(id) else null

## Whether a point in the scene is on the stairs or in a crypt.
func in_crypt(p: Vector3) -> bool:
	return _open.values().any(func(o: Array) -> bool: return (o[0] as WorldCrypt).contains(p))

## The ground cut open for the stairs, like CaveSystem.hole().
func holes() -> Array:
	return _open.values().filter(func(o: Array) -> bool: return (o[0] as WorldCrypt).is_open).map(func(o: Array) -> Dictionary: return (o[0] as WorldCrypt).hole())

func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or host.player == null:
		return
	_tick = TICK
	var abs_p := host.player_world_position()
	var here := Vector2(abs_p.x, abs_p.z)
	var wanted := {}
	for info in near(here, UNLOAD_RADIUS):
		if _delta(here, info.at).length() < (UNLOAD_RADIUS if _up.has(info.id) else LOAD_RADIUS):
			wanted[info.id] = info
	for id: String in _up.keys():
		if not wanted.has(id):
			_remove(id)
	for id: String in wanted:
		var info: Dictionary = wanted[id]
		if not _up.has(id):
			_up[id] = info
			host.set_pieces.stand(id, info.at, info.turn, layout(info).pieces)
			_ask()
		var d := _delta(here, info.at).length()
		if _open.has(id) and d > CRYPT_UNLOAD:
			_close(id)
		elif not _open.has(id) and d < CRYPT_RADIUS and _loaded():
			_dig(info)
			return     # one a tick

func _ask() -> void:
	if not _asked:
		_asked = true
		for model: String in WorldCrypt.MODELS + WorldCrypt.STONES:
			ResourceLoader.load_threaded_request(WorldCrypt.path_of(model))

func _loaded() -> bool:
	for model: String in WorldCrypt.MODELS + WorldCrypt.STONES:
		if not _scenes.has(model):
			var path := WorldCrypt.path_of(model)
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_scenes[model] = ResourceLoader.load_threaded_get(path)
	return true

func _dig(info: Dictionary) -> void:
	var id := str(info.id)
	var at: Vector2 = info.stairs
	var w := host.world.size_m().x
	var under := WorldCrypt.new()
	host.add_child(under)
	under.global_position = Vector3(wrapf(at.x - host.offset.x, -w * 0.5, w * 0.5), WorldCrypt.front_height(host.world, at, info.stairs_turn), at.y - host.offset.y)
	under.rotation.y = deg_to_rad(float(info.stairs_turn))
	under.lay(host, info.room, info.seed, _scenes, MapTileset.load_style(host.world.style_at(Vector3(info.at.x, 0.0, info.at.y))))
	_open[id] = [under, null]
	under.opened.connect(_on_slab_moved.bind(id))
	if is_looted(id):
		under.open(true)

func _on_slab_moved(id: String) -> void:
	var under := crypt(id)
	var box := RuinChest.new()
	# A direct child of the world, so the floating origin carries it and its loot along.
	host.add_child(box)
	box.global_position = under.to_global(under.chest_spot())
	box.rotation.y = under.rotation.y
	if is_looted(id):
		box.set_opened()
	box.opened_chest.connect(_on_opened.bind(id))
	_open[id][1] = box
	host.cut_ground()
	host.grass.refresh()

func _close(id: String) -> void:
	for node: Node3D in _open[id]:
		if node:
			node.queue_free()
	_open.erase(id)
	host.cut_ground()

func _on_opened(id: String) -> void:
	GameState.world_ruins[id] = true
	SaveManager.save_game()

func _remove(id: String) -> void:
	if _open.has(id):
		_close(id)
	_up.erase(id)
	host.set_pieces.drop(id)
	if _up.is_empty():
		RockTint.release()
		if _asked and _loaded():
			_scenes.clear()
			_asked = false

## Takes every ruin down (a warp).
func clear() -> void:
	for id: String in _up.keys():
		_remove(id)
