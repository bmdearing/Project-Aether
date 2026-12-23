class_name WorldRifts
extends Node
## Aether Rifts in the Campaign world. A rift is something that happens at a
## spot, not a place: the spots are their own list (data/world/rifts.json),
## apart from the Connections nodes and landmarks. Alt+click in the World
## Map's editor adds or removes one (WorldMapRiftLayer).
##
## A rift stands at its spot once the player is within LOAD_RADIUS and goes
## again past UNLOAD_RADIUS. It is fought once: closed, it stays closed. Leave
## a fight (LEAVE_RADIUS, a warp, death, quitting) and it shuts, keeping its
## kills; the rest come out next time.
##
## Progress is GameState.world_rifts: id -> {"killed", "closed", "level"},
## first written when the rift opens. The world has no area levels yet, so a
## rift takes the player's level as it first opens and keeps it.
## Quests listen to rift_opened / rift_closed or ask is_closed().

signal rift_opened(id: String)
signal rift_closed(id: String)

const PATH := "res://data/world/rifts.json"
const LOAD_RADIUS := 220.0
const UNLOAD_RADIUS := 280.0
## Ground only collides about 40 m out from the player for certain (WorldCollision).
const LEAVE_RADIUS := 60.0
const MAX_LEVEL := AreaLevel.ENDGAME_BASE
const TICK := 0.25
## No trees this close (metres) to a rift.
const CLEARING := 16.0

var host: CampaignWorld
## {"id", "x", "z"}: metres from the map's north-west corner, as in nodes.json.
var sites: Array[Dictionary] = []
var _rifts: Dictionary = {}   ## id -> AetherRift
var _tick := 0.0

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	name = "Rifts"
	sites = load_sites()

static func load_sites() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(PATH):
		return out
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		for s: Variant in (parsed as Dictionary).get("rifts", []):
			if s is Dictionary and (s as Dictionary).has_all(["id", "x", "z"]):
				out.append(s)
	return out

static func save_sites(list: Array[Dictionary]) -> Error:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify({"version": 1, "rifts": list}, "\t", false) + "\n")
	f.close()
	return OK

## A new spot in `list`, at metres from the map's corner.
static func add_site(list: Array[Dictionary], at: Vector2) -> Dictionary:
	var top := 0
	for s in list:
		top = maxi(top, str(s.id).trim_prefix("rift_").to_int())
	var site := {"id": "rift_%03d" % (top + 1), "x": roundf(at.x), "z": roundf(at.y)}
	list.append(site)
	return site

## Nobody has opened it yet: the map shows it as "?".
static func is_unknown(id: String) -> bool:
	return not GameState.world_rifts.has(id)

static func is_closed(id: String) -> bool:
	return bool(GameState.world_rifts.get(id, {}).get("closed", false))

func rift(id: String) -> AetherRift:
	return _rifts.get(id)

func _physics_process(delta: float) -> void:
	for r: AetherRift in _rifts.values():
		_keep_on_ground(r)
	_tick -= delta
	if _tick > 0.0 or host.player == null:
		return
	_tick = TICK
	var at := host.player_world_position()
	var here := {}
	for s in sites:
		var id := str(s.id)
		here[id] = true
		var away := _delta(at, s).length()
		var r: AetherRift = _rifts.get(id)
		if r == null:
			if away < LOAD_RADIUS:
				_raise(s)
		elif away > UNLOAD_RADIUS:
			_remove(id)
		elif away > LEAVE_RADIUS and r.stage == AetherRift.Stage.POURING:
			_remove(id)  # stands there shut again next tick
		elif r.stage == AetherRift.Stage.POURING:
			_store(id)
	for id: String in _rifts.keys():
		if not here.has(id):
			_remove(id)  # the editor took it away

## From `at` (world metres) to the spot, the shorter way round east-west.
func _delta(at: Vector3, s: Dictionary) -> Vector2:
	var size := host.world.size_m()
	return Vector2(wrapf(float(s.x) - size.x * 0.5 - at.x, -size.x * 0.5, size.x * 0.5), float(s.z) - size.y * 0.5 - at.z)

func _raise(s: Dictionary) -> void:
	var id := str(s.id)
	var at := host.player_world_position()
	var d := _delta(at, s)
	var saved: Dictionary = GameState.world_rifts.get(id, {})
	var r := AetherRift.new()
	r.beacon = true
	r.level = int(saved.get("level", 0))
	# A direct child of the world, so the floating origin carries it along.
	host.add_child(r)
	r.global_position = host.player.global_position + Vector3(d.x, 0.0, d.y)
	r.global_position.y = host.world.ground_at(at.x + d.x, at.z + d.y)
	r.restore_state({"stage": AetherRift.Stage.CLOSED if is_closed(id) else AetherRift.Stage.DORMANT, "killed": int(saved.get("killed", 0))})
	r.opened.connect(_on_opened.bind(id))
	r.closed.connect(_on_closed.bind(id))
	_rifts[id] = r

func _on_opened(id: String) -> void:
	var r: AetherRift = _rifts[id]
	if r.level <= 0:
		r.level = clampi(GameState.player_level, 1, MAX_LEVEL)
	_store(id)
	rift_opened.emit(id)

func _on_closed(id: String) -> void:
	_store(id)
	rift_closed.emit(id)
	SaveManager.save_game()

func _store(id: String) -> void:
	var r: AetherRift = _rifts[id]
	if r.level > 0:
		GameState.world_rifts[id] = {"killed": r.killed, "closed": r.stage == AetherRift.Stage.CLOSED, "level": r.level}

func _remove(id: String) -> void:
	var r: AetherRift = _rifts[id]
	if r.stage == AetherRift.Stage.POURING:
		_store(id)
	_rifts.erase(id)
	r.withdraw()
	r.queue_free()

## Takes every rift down (a warp).
func clear() -> void:
	for id: String in _rifts.keys():
		_remove(id)

## An Aetherial that strays off the collision patch would fall for ever.
func _keep_on_ground(r: AetherRift) -> void:
	for e: Enemy in r.living():
		var a := e.global_position + Vector3(host.offset.x, 0.0, host.offset.y)
		var g := host.world.ground_at(a.x, a.z)
		if a.y < g - 1.0:
			e.global_position.y = g + 0.1
			e.velocity.y = 0.0

func _exit_tree() -> void:
	for id: String in _rifts:
		if is_instance_valid(_rifts[id]) and _rifts[id].stage == AetherRift.Stage.POURING:
			_store(id)
