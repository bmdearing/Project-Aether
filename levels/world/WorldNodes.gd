class_name WorldNodes
extends RefCounted
## Connections nodes and the links between them, from data/world/nodes.json.
## The user places every node by hand with the World Map's node editor
## (NodeEditorPanel, Dev mode).
##
## A node is a Dictionary:
##   id, name, type (TYPES), x, z (metres from the map's north-west corner),
##   level, owner (OWNERS), region, notes, flags (FLAGS),
##   size (settlements, SIZES), kind (holdings, HOLDING_KINDS),
##   sites (holdings: [{flag: SITE_FLAGS, yields: [material ids]}]),
##   family (Hunting Grounds: an enemy faction id).
## A landmark is only a place: it can be linked through and flagged as having
## quests, but has no level, owner, workers or structures.
## A link is {a, b, sea}. Links are undirected and drawn by hand.
## Positions are metres, not map pixels, so a change of map resolution
## leaves them in place.

const PATH := "res://data/world/nodes.json"
const VERSION := 1

const TYPES: Array[String] = ["settlement", "holding", "outpost", "landmark"]
const TYPE_NAMES := {"settlement": "Settlement", "holding": "Holding", "outpost": "Outpost", "landmark": "Landmark"}
## Settlement tiers, smallest first.
const SIZES: Array[String] = ["camp", "village", "town", "city", "capital"]
const SIZE_NAMES := {"camp": "Camp", "village": "Village", "town": "Town", "city": "City", "capital": "Capital"}
## Holding kinds: the symbol and colour on the map, and the site a new one starts with.
const HOLDING_KINDS: Array[String] = ["hunting_ground", "quarry", "mine", "lumber_camp", "farm", "greenhouse", "hunting_lodge"]
const KIND_NAMES := {"hunting_ground": "Hunting Ground", "quarry": "Quarry", "mine": "Mine", "lumber_camp": "Lumber Camp",
	"farm": "Farm", "greenhouse": "Greenhouse", "hunting_lodge": "Hunting Lodge"}
const KIND_COLORS := {"hunting_ground": Color("#8c2a22"), "quarry": Color("#c8c5bc"), "mine": Color("#55585e"),
	"lumber_camp": Color("#b78a58"), "farm": Color("#ddc165"), "greenhouse": Color("#96d070"), "hunting_lodge": Color("#62402a")}
## Holding kinds with buildings, and their models (WorldHoldings.DIR).
const KIND_MODELS := {"mine": "mine", "quarry": "quarry", "lumber_camp": "lumber"}
## The site each kind works. Hunting Grounds have no sites: their parts come from fighting there.
const KIND_SITE := {"quarry": "stone", "mine": "ore", "lumber_camp": "timber", "farm": "fibre",
	"greenhouse": "herb", "hunting_lodge": "hide"}
## A Holding's resource sites, by material group.
const SITE_FLAGS: Array[String] = ["stone", "ore", "timber", "fibre", "herb", "hide"]
const SITE_NAMES := {"stone": "Quarry", "ore": "Mine", "timber": "Lumber camp", "fibre": "Farm", "herb": "Greenhouse", "hide": "Hunting lodge"}
const FLAGS: Array[String] = ["port", "waypoint", "hidden", "caravan_stop"]
const FLAG_NAMES := {"port": "Port", "waypoint": "Waypoint", "hidden": "Hidden", "caravan_stop": "Caravan stop", "quest": "Quest"}
## Flags only a landmark can have.
const LANDMARK_FLAGS: Array[String] = ["quest"]
## Node owners. The Pale Caravanserai roam and never own nodes.
const OWNERS: Array[String] = ["", "freeholds", "directorate", "synod", "karvis_legion", "new_dawn", "unchartered"]
const OWNER_NAMES := {"": "Unowned", "freeholds": "The Freeholds", "directorate": "Sovereign Directorate",
	"synod": "Aetheric Synod", "karvis_legion": "Karvis Legion", "new_dawn": "New Dawn", "unchartered": "Unchartered (bandits)"}
## Territory colours on the World Map's Factions view.
const OWNER_COLORS := {"freeholds": Color("#5fae4e"), "directorate": Color("#4a78c8"), "synod": Color("#9a62d6"),
	"karvis_legion": Color("#c8403a"), "new_dawn": Color("#e0a030"), "unchartered": Color("#8a6a48")}
const MAX_LEVEL := 10

var nodes: Array[Dictionary] = []
var links: Array[Dictionary] = []
var dirty := false
var _undo: Array[String] = []

static func has_buildings(n: Dictionary) -> bool:
	return n.type == "holding" and KIND_MODELS.has(n.kind)

static func load_file(path := PATH) -> WorldNodes:
	var w := WorldNodes.new()
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			w._from_dict(parsed)
		else:
			push_warning("WorldNodes: %s didn't parse" % path)
	return w

func save(path := PATH) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(_to_dict(), "\t", false) + "\n")
	f.close()
	dirty = false
	return OK

func _to_dict() -> Dictionary:
	var ns: Array = []
	for n in nodes:
		ns.append(_clean(n))
	return {"version": VERSION, "nodes": ns, "links": links.duplicate(true)}

## Drops fields that don't apply to the node's type, so the file stays readable.
static func _clean(n: Dictionary) -> Dictionary:
	var out := n.duplicate(true)
	if out.type != "settlement":
		out.erase("size")
	if out.type != "holding":
		out.erase("kind")
	if out.type != "holding" or out.kind == "hunting_ground":
		out.erase("sites")
	if out.type != "holding" or out.kind != "hunting_ground":
		out.erase("family")
	if out.type == "landmark":
		out.erase("level")
		out.erase("owner")
	return out

func _from_dict(d: Dictionary) -> void:
	nodes.clear()
	links.clear()
	for raw in d.get("nodes", []):
		if raw is Dictionary:
			nodes.append(_fill(raw))
	for raw in d.get("links", []):
		if raw is Dictionary and find(str(raw.get("a", ""))) >= 0 and find(str(raw.get("b", ""))) >= 0:
			links.append({"a": str(raw.a), "b": str(raw.b), "sea": bool(raw.get("sea", false))})

## Every field present, with defaults. Older files had Hunting Grounds as their
## own type, Holdings without a kind, and Aether well sites.
static func _fill(raw: Dictionary) -> Dictionary:
	var n := {
		"id": str(raw.get("id", "")), "name": str(raw.get("name", "")),
		"type": str(raw.get("type", "settlement")),
		"x": float(raw.get("x", 0.0)), "z": float(raw.get("z", 0.0)),
		"level": int(raw.get("level", 1)), "owner": str(raw.get("owner", "")),
		"region": str(raw.get("region", "")), "notes": str(raw.get("notes", "")),
		"flags": [], "size": str(raw.get("size", "village")), "kind": str(raw.get("kind", "")), "sites": [],
		"family": str(raw.get("family", "")),
	}
	for f in raw.get("flags", []):
		n.flags.append(str(f))
	for s in raw.get("sites", []):
		if s is Dictionary:
			var ys: Array = []
			for y in s.get("yields", []):
				ys.append(str(y))
			n.sites.append({"flag": str(s.get("flag", "ore")), "yields": ys})
	if n.type == "hunting_ground":
		n.type = "holding"
		n.kind = "hunting_ground"
	n.sites = n.sites.filter(func(s: Dictionary) -> bool: return SITE_FLAGS.has(s.flag))
	if not SIZES.has(n.size):
		n.size = "village"
	if n.type == "holding" and not HOLDING_KINDS.has(n.kind):
		n.kind = kind_of_site(str(n.sites[0].flag)) if not n.sites.is_empty() else "lumber_camp"
	return n

## Changes a node's type and clears what the new type can't have.
static func set_type(n: Dictionary, type: String) -> void:
	n.type = type
	if type == "holding" and not HOLDING_KINDS.has(n.kind):
		set_kind(n, "lumber_camp")
	if type == "landmark":
		n.level = 1
		n.owner = ""
	else:
		for f in LANDMARK_FLAGS:
			n.flags.erase(f)

## The flags a node of this type can have.
static func flags_for(type: String) -> Array[String]:
	return FLAGS + LANDMARK_FLAGS if type == "landmark" else FLAGS

## The holding kind that works a site flag.
static func kind_of_site(flag: String) -> String:
	for k in KIND_SITE:
		if KIND_SITE[k] == flag:
			return k
	return "lumber_camp"

static func site_color(flag: String) -> Color:
	return KIND_COLORS.get(kind_of_site(flag), Color.WHITE)

## Settlement tier or holding kind, for labels: "Village", "Mine", "Outpost".
static func kind_name(n: Dictionary) -> String:
	match str(n.type):
		"settlement":
			return SIZE_NAMES.get(n.size, "Settlement")
		"holding":
			return KIND_NAMES.get(n.kind, "Holding")
	return TYPE_NAMES.get(n.type, "")

# --- Queries ---------------------------------------------------------------

func find(id: String) -> int:
	for i in nodes.size():
		if nodes[i].id == id:
			return i
	return -1

func node_by_id(id: String) -> Dictionary:
	var i := find(id)
	return nodes[i] if i >= 0 else {}

func link_index(a: String, b: String) -> int:
	for i in links.size():
		var l := links[i]
		if (l.a == a and l.b == b) or (l.a == b and l.b == a):
			return i
	return -1

func links_of(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l in links:
		if l.a == id or l.b == id:
			out.append(l)
	return out

static func pixel_of(n: Dictionary, mpp: float) -> Vector2:
	return Vector2(n.x, n.z) / mpp

# --- Edits (each one undoable) ---------------------------------------------

## Saves the current state for undo. Call before changing anything.
func checkpoint() -> void:
	_undo.append(JSON.stringify(_to_dict()))
	if _undo.size() > 200:
		_undo.pop_front()
	dirty = true

func undo() -> bool:
	if _undo.is_empty():
		return false
	var parsed: Variant = JSON.parse_string(_undo.pop_back())
	if parsed is Dictionary:
		_from_dict(parsed)
	dirty = true
	return true

## `variant` is the settlement tier or holding kind.
func add_node(type: String, pixel: Vector2, mpp: float, variant := "") -> Dictionary:
	checkpoint()
	var n := _fill({"id": _new_id(type), "type": type, "x": snappedf(pixel.x * mpp, 1.0), "z": snappedf(pixel.y * mpp, 1.0)})
	if type == "settlement" and SIZES.has(variant):
		n.size = variant
	if type == "holding":
		set_kind(n, variant if HOLDING_KINDS.has(variant) else "lumber_camp")
	nodes.append(n)
	return n

func _new_id(type: String) -> String:
	var k := 1
	while find("%s_%03d" % [type, k]) >= 0:
		k += 1
	return "%s_%03d" % [type, k]

func move_node(id: String, pixel: Vector2, mpp: float) -> void:
	var i := find(id)
	if i >= 0:
		nodes[i].x = snappedf(pixel.x * mpp, 1.0)
		nodes[i].z = snappedf(pixel.y * mpp, 1.0)
		dirty = true

func remove_node(id: String) -> void:
	var i := find(id)
	if i < 0:
		return
	checkpoint()
	nodes.remove_at(i)
	for j in range(links.size() - 1, -1, -1):
		if links[j].a == id or links[j].b == id:
			links.remove_at(j)

## Links a and b, or unlinks them if they're linked. Returns true if now linked.
func toggle_link(a: String, b: String, sea: bool) -> bool:
	if a == b:
		return false
	checkpoint()
	var i := link_index(a, b)
	if i >= 0:
		links.remove_at(i)
		return false
	links.append({"a": a, "b": b, "sea": sea})
	return true

## Renames an id and every link that uses it. False if taken or empty.
func rename_id(old_id: String, new_id: String) -> bool:
	new_id = new_id.strip_edges()
	if new_id == "" or (new_id != old_id and find(new_id) >= 0):
		return false
	var i := find(old_id)
	if i < 0:
		return false
	checkpoint()
	nodes[i].id = new_id
	for l in links:
		if l.a == old_id:
			l.a = new_id
		if l.b == old_id:
			l.b = new_id
	return true

## Changes a holding's kind. Its first site follows the kind when it was the
## old kind's own site (or there were none); a Hunting Ground has no sites.
static func set_kind(n: Dictionary, kind: String) -> void:
	var old_site := str(KIND_SITE.get(n.kind, ""))
	n.kind = kind
	if kind == "hunting_ground":
		n.sites.clear()
		return
	var site := str(KIND_SITE[kind])
	if n.sites.is_empty():
		n.sites.append({"flag": site, "yields": []})
	elif n.sites[0].flag == old_site:
		n.sites[0].flag = site
