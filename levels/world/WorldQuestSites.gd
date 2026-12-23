class_name WorldQuestSites
extends Node
## Quest areas: places in the open world made for something to happen at. The
## list is data/world/quest_sites.json ({id, kind, name, x, z, turn}, metres
## from the map's corner); Ctrl+Alt+click in the World Map's editor adds or
## removes one (WorldMapSiteLayer). A site's kind (QuestSiteKinds) says what
## stands there, who guards it and where its named spots are.
##
## For quests:
##   spot(id, "giver")            world metres of a named spot; spots(id) lists them
##   arrived / cleared            signals: the player came, the last guard fell
##   is_known(id), is_cleared(id)
##   set_quiet(id, true)          keeps the guards away until a quest wants them
##   refill(id)                   puts the guards back
##   sites_of("bandit_camp")      every site of a kind
## A site may name its own "unit" (which dragon holds a roost). Sites with one
## of the last materials (LastOf) get a LastSource at their goal.
## Once cleared a site stays clear. State is GameState.world_sites, id ->
## {"seen", "dead": [posts], "cleared", "quiet", "taken"}.
## Guards are the Area Level of their region, or the site's own "level" if it
## names one; one of the last materials is never held by less than LAST_OF_LEVEL.

signal arrived(id: String)
signal cleared(id: String)

const PATH := "res://data/world/quest_sites.json"
const LOAD_RADIUS := 420.0
const UNLOAD_RADIUS := 500.0
const GUARD_RADIUS := 200.0
const TICK := 0.4
## Placeholder.
const LAST_OF_LEVEL := 60

var host: CampaignWorld
var pieces: WorldSetPieces
var sites: Array[Dictionary] = []
var _up := {}            ## id -> true, its pieces stand
var _bands := {}
var _last := {}          ## id -> LastSource
var _tick := 0.0
var _inside := ""

func _init(world_host: CampaignWorld, set_pieces: WorldSetPieces) -> void:
	host = world_host
	pieces = set_pieces
	name = "QuestSites"
	sites = load_sites()

static func load_sites() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(PATH):
		return out
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		for s: Variant in (parsed as Dictionary).get("sites", []):
			if s is Dictionary and (s as Dictionary).has_all(["id", "kind", "x", "z"]) and QuestSiteKinds.KINDS.has(s.kind):
				out.append(s)
	return out

static func save_sites(list: Array[Dictionary]) -> Error:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify({"version": 1, "sites": list}, "\t", false) + "\n")
	f.close()
	return OK

## A new site in `list`, at metres from the map's corner.
static func add_site(list: Array[Dictionary], kind: String, at: Vector2, turn := 0.0) -> Dictionary:
	var top := 0
	for s in list:
		top = maxi(top, str(s.id).trim_prefix("site_").to_int())
	var site := {"id": "site_%03d" % (top + 1), "kind": kind, "name": "", "x": roundf(at.x), "z": roundf(at.y), "turn": roundf(turn)}
	list.append(site)
	return site

static func title(s: Dictionary) -> String:
	return str(s.name) if str(s.get("name", "")) != "" else str(QuestSiteKinds.KINDS[s.kind].title)

# ---------------------------------------------------------------- for quests

func site(id: String) -> Dictionary:
	for s in sites:
		if s.id == id:
			return s
	return {}

func sites_of(kind: String) -> Array[Dictionary]:
	return sites.filter(func(s: Dictionary) -> bool: return s.kind == kind)

## Middle of a site, world metres.
func place(s: Dictionary) -> Vector2:
	return Vector2(float(s.x), float(s.z)) - host.world.size_m() * 0.5

## Area Level of a site.
func level_of(s: Dictionary) -> int:
	if s.has("level"):
		return maxi(int(s.level), 1)
	var level := host.area_level_at(place(s))
	return level if LastOf.at_site(str(s.id)).is_empty() else maxi(level, LAST_OF_LEVEL)

func spots(id: String) -> Array:
	return (QuestSiteKinds.KINDS[site(id).kind].spots as Dictionary).keys()

## A named spot on the ground, world metres. Every kind has "arrive", "giver", "goal" and "boss".
func spot(id: String, which: String) -> Vector3:
	var s := site(id)
	var p := place(s) + WorldSetPieces.turned(QuestSiteKinds.KINDS[s.kind].spots[which], float(s.get("turn", 0.0)))
	return Vector3(p.x, host.world.ground_at(p.x, p.y), p.y)

static func is_known(id: String) -> bool:
	return bool(GameState.world_sites.get(id, {}).get("seen", false))

static func is_cleared(id: String) -> bool:
	return bool(GameState.world_sites.get(id, {}).get("cleared", false))

func set_quiet(id: String, on: bool) -> void:
	_state(id)["quiet"] = on
	if on:
		_dismiss(id)

func refill(id: String) -> void:
	var st := _state(id)
	st["dead"] = []
	st["cleared"] = false
	_dismiss(id)

func guards(id: String) -> CreatureBand:
	return _bands.get(id)

func _state(id: String) -> Dictionary:
	if not GameState.world_sites.has(id):
		GameState.world_sites[id] = {"seen": false, "dead": [], "cleared": false}
	return GameState.world_sites[id]

# ---------------------------------------------------------------- round the player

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
	var w := host.world.size_m().x
	var listed := {}
	var inside := ""
	for s in sites:
		var id := str(s.id)
		listed[id] = true
		var d := place(s) - here
		d.x = wrapf(d.x, -w * 0.5, w * 0.5)
		var away := d.length()
		var kind: Dictionary = QuestSiteKinds.KINDS[s.kind]
		if away < LOAD_RADIUS and not _up.has(id):
			_up[id] = true
			pieces.stand(id, place(s), float(s.get("turn", 0.0)), kind.pieces)
			_stand_last(id)
		elif away > UNLOAD_RADIUS and _up.has(id):
			_take_down(id)
		if away < GUARD_RADIUS and not _bands.has(id) and not is_cleared(id) and not GameState.world_sites.get(id, {}).get("quiet", false):
			_post_guards(s, kind)
		elif away > GUARD_RADIUS + 60.0 and _bands.has(id):
			_dismiss(id)
		if away < float(kind.radius) * (1.3 if id == _inside else 1.0):
			inside = id
	for id: String in _up.keys():
		if not listed.has(id):
			_take_down(id)     # the editor took it away
	if inside != _inside:
		_inside = inside
		if inside != "":
			_arrive(inside)

func _stand_last(id: String) -> void:
	var info := LastOf.at_site(id)
	if info.is_empty():
		return
	var node := LastSource.make(info)
	host.add_child(node)
	var at := spot(id, str(info.get("spot", "goal")))
	var w := host.world.size_m().x
	node.global_position = Vector3(wrapf(at.x - host.offset.x, -w * 0.5, w * 0.5), at.y, at.z - host.offset.y)
	_last[id] = node

func last_source(id: String) -> LastSource:
	return _last.get(id)

func _arrive(id: String) -> void:
	_state(id)["seen"] = true
	if host.places:
		host.places._show("site:" + id, title(site(id)), str(QuestSiteKinds.KINDS[site(id).kind].title) if str(site(id).get("name", "")) != "" else "")
	arrived.emit(id)

func _post_guards(s: Dictionary, kind: Dictionary) -> void:
	var id := str(s.id)
	var st: Dictionary = GameState.world_sites.get(id, {})
	var posts: Array[Dictionary] = []
	for f: Dictionary in kind.foes:
		var post := f.duplicate()
		if s.has("unit") and kind.foes.size() == 1:
			post["unit"] = str(s.unit)
		post["at"] = WorldSetPieces.turned(f.at, float(s.get("turn", 0.0)))
		posts.append(post)
	var b := CreatureBand.new(host, place(s), kind.range, kind.way, level_of(s), posts, st.get("dead", []))
	b.died.connect(_on_died.bind(id))
	b.emptied.connect(_on_emptied.bind(id))
	_bands[id] = b

func _on_died(post: int, id: String) -> void:
	var st := _state(id)
	(st.dead as Array).append(post)

func _on_emptied(id: String) -> void:
	_state(id)["cleared"] = true
	_bands.erase(id)
	if _last.has(id):
		(_last[id] as LastSource).refresh()
	cleared.emit(id)

func _dismiss(id: String) -> void:
	if _bands.has(id):
		(_bands[id] as CreatureBand).withdraw()
		_bands.erase(id)

func _take_down(id: String) -> void:
	_dismiss(id)
	_up.erase(id)
	pieces.drop(id)
	if _last.has(id):
		(_last[id] as LastSource).queue_free()
		_last.erase(id)

## Takes everything down (a warp).
func clear() -> void:
	for id: String in _up.keys():
		_take_down(id)
	_inside = ""
