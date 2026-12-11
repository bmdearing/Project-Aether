class_name WorldNodes
extends RefCounted
## Connections nodes and the links between them, from data/world/nodes.json.
## The user places every node by hand with the World Map's node editor
## (NodeEditorPanel, Dev mode).
##
## A node is a Dictionary:
##   id, name, type (TYPES), x, z (metres from the map's north-west corner),
##   level, owner (OWNERS), region, notes, flags (FLAGS),
##   size (settlements, SIZES), sites (holdings: [{flag: SITE_FLAGS, yields: [material ids]}]),
##   family (hunting grounds: an enemy faction id).
## A link is {a, b, sea}. Links are undirected and drawn by hand.
## Positions are metres, not map pixels, so a change of map resolution
## leaves them in place.

const PATH := "res://data/world/nodes.json"
const VERSION := 1

const TYPES: Array[String] = ["settlement", "holding", "outpost", "hunting_ground"]
const TYPE_NAMES := {"settlement": "Settlement", "holding": "Holding", "outpost": "Outpost", "hunting_ground": "Hunting Ground"}
const SIZES: Array[String] = ["city", "town", "village"]
## A Holding's resource sites, by material group.
const SITE_FLAGS: Array[String] = ["ore", "stone", "timber", "fibre", "herb", "hide", "aether"]
const SITE_NAMES := {"ore": "Mine", "stone": "Quarry", "timber": "Lumber camp", "fibre": "Farm",
	"herb": "Herb garden", "hide": "Hunting lodge", "aether": "Aether well"}
const FLAGS: Array[String] = ["port", "waypoint", "hidden", "caravan_stop"]
const FLAG_NAMES := {"port": "Port", "waypoint": "Waypoint", "hidden": "Hidden", "caravan_stop": "Caravan stop"}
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
		out.erase("sites")
	if out.type != "hunting_ground":
		out.erase("family")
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

## Every field present, with defaults.
static func _fill(raw: Dictionary) -> Dictionary:
	var n := {
		"id": str(raw.get("id", "")), "name": str(raw.get("name", "")),
		"type": str(raw.get("type", "settlement")),
		"x": float(raw.get("x", 0.0)), "z": float(raw.get("z", 0.0)),
		"level": int(raw.get("level", 1)), "owner": str(raw.get("owner", "")),
		"region": str(raw.get("region", "")), "notes": str(raw.get("notes", "")),
		"flags": [], "size": str(raw.get("size", "village")), "sites": [],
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
	return n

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

func add_node(type: String, pixel: Vector2, mpp: float) -> Dictionary:
	checkpoint()
	var n := _fill({"id": _new_id(type), "type": type, "x": snappedf(pixel.x * mpp, 1.0), "z": snappedf(pixel.y * mpp, 1.0)})
	if type == "holding":
		n.sites.append({"flag": "timber", "yields": []})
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
