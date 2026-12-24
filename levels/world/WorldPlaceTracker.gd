class_name WorldPlaceTracker
extends Node
## Watches where the player is in the open world and shows a PlaceBanner on
## entering a painted region (WorldRegions) or a named node's grounds
## (WorldNodes). A region must hold for SETTLE seconds before it counts, and a
## place is left only past LEAVE x its radius, so borders don't flicker.
## Places seen before are kept in GameState.world_discovered.

const SETTLE := 1.0
const LEAVE := 1.4
## The same name won't show again within this many seconds.
const REPEAT_AFTER := 90.0
const TICK := 0.25
## Grounds radius in metres: settlements by size (+ per level), others by type.
const SETTLEMENT_RADIUS := {"camp": 160.0, "village": 260.0, "town": 450.0, "city": 700.0, "capital": 1000.0}
const TYPE_RADIUS := {"holding": 200.0, "outpost": 160.0, "landmark": 200.0}
const HUNTING_GROUND_RADIUS := 400.0

## Needs `world: WorldData` and `player_pixel() -> Vector2` (CampaignWorld).
var host: Node
var regions: WorldRegions
var countries: WorldRegions
var nodes: WorldNodes
var banner: PlaceBanner
var region := -1
var place := ""
var _pending := -1
var _pending_t := 0.0
var _tick := 0.0
var _last_shown := {}

func _init(world_host: Node, region_data: WorldRegions = null, node_data: WorldNodes = null, country_data: WorldRegions = null) -> void:
	host = world_host
	regions = region_data
	nodes = node_data
	countries = country_data

func _ready() -> void:
	var w: WorldData = host.get("world")
	if regions == null:
		regions = WorldRegions.load_file(w.width, w.height)
	if countries == null:
		countries = WorldRegions.load_countries(w.width, w.height)
	if nodes == null:
		nodes = WorldNodes.load_file()
	banner = PlaceBanner.new()
	banner.add_to_group(&"quest_banner")  # quest news queues here too
	add_child(banner)

func _exit_tree() -> void:
	GameState.safe_zone = ""

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	var dt := TICK - _tick
	_tick = TICK
	update_at(host.call("player_pixel"), dt)

## One check at map pixel `px`, `dt` seconds after the last.
func update_at(px: Vector2, dt: float) -> void:
	var idx := regions.index_at(px)
	if region < 0:
		region = idx  # arriving: show it straight away
		_announce_region(idx, px)
	elif idx == region:
		_pending = -1
	elif idx != _pending:
		_pending = idx
		_pending_t = 0.0
	else:
		_pending_t += dt
		if _pending_t >= SETTLE:
			region = idx
			_pending = -1
			_announce_region(idx, px)
	var near := _place_at(px)
	if near != "" and near != place and idx != region:
		region = idx  # a new place settles its region, so both share a banner
		_pending = -1
		_announce_region(idx, px)
	GameState.safe_zone = near if near != "" and str(nodes.node_by_id(near).get("type", "")) == "settlement" else ""
	if near != place:
		place = near
		if near != "":
			_announce_place(nodes.node_by_id(near))

## A region shows with its country under it; land with a country but no
## region shows the country itself.
func _announce_region(idx: int, px: Vector2) -> void:
	var r := regions.by_index(idx)
	var c := countries.region_at(px)
	var country := str(c.get("name", ""))
	if not r.is_empty() and str(r.name) != "":
		_show("region:" + str(r.id), str(r.name), country)
	elif country != "":
		_show("country:" + str(c.id), country, "")

func _announce_place(n: Dictionary) -> void:
	var sub := WorldNodes.kind_name(n)
	if n.owner != "":
		sub += "  ·  " + str(WorldNodes.OWNER_NAMES.get(n.owner, n.owner))
	_show("place:" + str(n.id), str(n.name), sub)

func _show(key: String, title: String, sub: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _last_shown.has(key) and now - float(_last_shown[key]) < REPEAT_AFTER:
		return
	_last_shown[key] = now
	var first := not GameState.world_discovered.has(key)
	if first:
		GameState.world_discovered.append(key)
	banner.announce(title, sub, first, PlaceBanner.Rank.REGION if key.begins_with("region:") or key.begins_with("country:") else PlaceBanner.Rank.PLACE)

## The named node whose grounds hold `px`; the current place keeps hold
## until LEAVE x its radius.
func _place_at(px: Vector2) -> String:
	var w: WorldData = host.get("world")
	var best := ""
	var best_d := INF
	for n in nodes.nodes:
		if str(n.name) == "":
			continue
		var d := (WorldNodes.pixel_of(n, w.mpp) - px)
		d.x -= roundf(d.x / w.width) * w.width
		var metres := d.length() * w.mpp
		var r := radius(n) * (LEAVE if n.id == place else 1.0)
		if metres <= r and metres / r < best_d:
			best_d = metres / r
			best = n.id
	return best

static func radius(n: Dictionary) -> float:
	if n.type == "settlement":
		return float(SETTLEMENT_RADIUS.get(n.size, 260.0)) + 20.0 * (int(n.level) - 1)
	if n.get("kind", "") == "hunting_ground":
		return HUNTING_GROUND_RADIUS
	return float(TYPE_RADIUS.get(n.type, 200.0))
