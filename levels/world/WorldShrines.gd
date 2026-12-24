class_name WorldShrines
extends Node
## Star shrines in the Campaign world: seven, one for each constellation
## (Constellations), standing at the spots in data/world/shrines.json. They are
## unguarded, off the roads, and on no map until you have been there. Each faces
## so that from its slab you look through the ring toward its constellation.
## tools/place_shrines.tscn picks the spots.

const LOAD_RADIUS := 640.0
const UNLOAD_RADIUS := 720.0
## You have been there once this near.
const ARRIVE_RADIUS := 30.0
const TICK := 0.4
## No trees this close (metres).
const CLEARING := 17.0
const PIECES := [{"model": "sites/star_shrine", "at": Vector2.ZERO}]

var host: CampaignWorld
var sites: Array[Dictionary] = []
var _up := {}            ## id -> StarShrine
var _tick := 0.0

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	name = "Shrines"
	sites = Constellations.load_shrines()

static func is_known(id: String) -> bool:
	return GameState.world_discovered.has("shrine:" + id)

func shrine(id: String) -> StarShrine:
	return _up.get(id)

## Middle of a shrine, world metres.
func place(s: Dictionary) -> Vector2:
	return Vector2(float(s.x), float(s.z)) - host.world.size_m() * 0.5

func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or host.player == null:
		return
	_tick = TICK
	var here := host.player_world_position()
	var w := host.world.size_m().x
	for s in sites:
		var id := str(s.id)
		var d := place(s) - Vector2(here.x, here.z)
		d.x = wrapf(d.x, -w * 0.5, w * 0.5)
		var away := d.length()
		if away < LOAD_RADIUS and not _up.has(id):
			_raise(s)
		elif away > UNLOAD_RADIUS and _up.has(id):
			_remove(id)
		if away < ARRIVE_RADIUS and not is_known(id) and host.places:
			host.places._show("shrine:" + id, "Star Shrine", "")

func _raise(s: Dictionary) -> void:
	var id := str(s.id)
	var at := place(s)
	host.set_pieces.stand("shrine:" + id, at, float(s.turn), PIECES)
	var node := StarShrine.make(id, host)
	# A direct child of the world, so the floating origin carries it along.
	host.add_child(node)
	var w := host.world.size_m().x
	node.global_position = Vector3(wrapf(at.x - host.offset.x, -w * 0.5, w * 0.5), host.world.ground_at(at.x, at.y), at.y - host.offset.y)
	node.rotation.y = deg_to_rad(float(s.turn))
	_up[id] = node

func _remove(id: String) -> void:
	(_up[id] as StarShrine).queue_free()
	_up.erase(id)
	host.set_pieces.drop("shrine:" + id)

## Takes every shrine down (a warp).
func clear() -> void:
	for id: String in _up.keys():
		_remove(id)
