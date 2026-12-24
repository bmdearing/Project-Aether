class_name WorldCritters
extends Node
## Harmless animals in the open country, only there to fill it (Critter): a few
## small groups at a time round the player, of the kinds that live on that
## ground. They come out of sight, are taken away once left behind, and nothing
## about them is saved. Towns, Holdings, quest areas and the regions WorldWilds
## keeps empty have none.

const MAX_GROUPS := 6
const MAX_CRITTERS := 22
const EVERY := Vector2(1.5, 4.0)
## Metres from the player a group appears: outside the view, and inside it.
const UNSEEN := Vector2(28.0, 60.0)
const SEEN := Vector2(65.0, 95.0)
const GONE := 125.0
## The rest of a group, and others this near, bolt with the first.
const STARTLE := 16.0
const TICK := 0.4

## how many, and by day, by night or both.
const GROUPS := {
	"deer": {"n": Vector2i(2, 4), "with": "stag", "when": "any", "spread": 7.0},
	"hare": {"n": Vector2i(1, 3), "when": "any", "spread": 4.0},
	"fox": {"n": Vector2i(1, 1), "when": "any", "spread": 0.0},
	"crow": {"n": Vector2i(3, 6), "when": "day", "spread": 3.0},
	"frog": {"n": Vector2i(2, 5), "when": "any", "spread": 2.5, "shore": true},
	"lizard": {"n": Vector2i(1, 3), "when": "day", "spread": 3.0},
	"crab": {"n": Vector2i(3, 6), "when": "any", "spread": 4.0},
}
## Ground style -> kind -> weight. Placeholder weights. The Pale has none.
const TABLE := {
	"forest_plains": {"deer": 3.0, "hare": 4.0, "crow": 3.0, "fox": 1.0, "frog": 2.0},
	"forest_hills": {"deer": 3.0, "hare": 3.0, "crow": 2.0, "fox": 1.5, "frog": 1.0},
	"forest_river_valley": {"deer": 3.0, "hare": 2.0, "crow": 2.0, "fox": 1.0, "frog": 4.0},
	"forest_aspen": {"deer": 4.0, "hare": 3.0, "crow": 2.0, "fox": 2.0},
	"snow_tundra": {"hare": 3.0, "crow": 2.0, "fox": 1.0},
	"snow_taiga": {"deer": 2.0, "hare": 3.0, "crow": 2.0, "fox": 1.5},
	"snow_frostwood": {"deer": 1.0, "hare": 3.0, "crow": 2.0, "fox": 1.0},
	"snow_glacier_pass": {"hare": 1.0},
	"wilds_scrubland": {"hare": 2.0, "crow": 3.0, "lizard": 3.0, "fox": 1.0},
	"wilds_savannah": {"deer": 3.0, "hare": 2.0, "crow": 2.0, "lizard": 2.0},
	"desert_plateau": {"lizard": 4.0, "crow": 2.0},
	"desert_dunes": {"lizard": 1.0},
	"desert_mesa": {"lizard": 4.0, "crow": 2.0},
	"desert_badlands": {"lizard": 3.0, "crow": 3.0},
	"wetland_jungle": {"frog": 4.0, "lizard": 2.0},
	"wetland_bayou": {"frog": 5.0, "crow": 2.0},
	"coast_beach": {"crab": 5.0, "crow": 1.0},
}
## Winter coats.
const SNOW_TINT := {"hare": Color(2.6, 2.9, 3.4), "fox": Color(1.9, 3.6, 7.0)}

class Group:
	var kind: String
	var members: Array[Critter] = []

var host: CampaignWorld
var enabled := true
var groups: Array[Group] = []
var _next := 1.0
var _tick := 0.0

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	name = "Critters"

func _ready() -> void:
	EventBus.ability_cast.connect(func(caster: Node, _ability: Ability) -> void:
		if caster is Player:
			startle((caster as Player).global_position, STARTLE))

func count() -> int:
	var n := 0
	for g in groups:
		n += g.members.size()
	return n

func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or host.player == null:
		return
	_tick = TICK
	if not enabled:
		clear()
		return
	var me := host.player.global_position
	for g: Group in groups.duplicate():
		for c in g.members.duplicate():
			if not is_instance_valid(c) or not c.is_alive():
				g.members.erase(c)
			elif c.global_position.distance_to(me) > GONE:
				g.members.erase(c)
				c.queue_free()
		if g.members.is_empty():
			groups.erase(g)
	_next -= TICK
	if _next > 0.0 or groups.size() >= MAX_GROUPS or count() >= MAX_CRITTERS or host.rail.riding:
		return
	_next = randf_range(EVERY.x, EVERY.y)
	if not host.underground_at(host.player_world_position()):
		_arrive()

## A new group somewhere out of sight, if the ground there has any.
func _arrive() -> void:
	var me := host.player_world_position()
	var camera := host.player.camera
	for attempt in 6:
		var way := Vector2.from_angle(randf() * TAU)
		var p := Vector2(me.x, me.z) + way * randf_range(UNSEEN.x, UNSEEN.y)
		if camera.is_position_in_frustum(_local(p) + Vector3.UP * 0.5):
			p = Vector2(me.x, me.z) + way * randf_range(SEEN.x, SEEN.y)
		var kind := pick(p)
		if kind != "" and settle(kind, p):
			return

## The kind that would come at a spot (world metres), or "" for none.
func pick(p: Vector2) -> String:
	var style := host.world.style_at(Vector3(p.x, 0.0, p.y))
	var row: Dictionary = {}
	for kind: String in TABLE.get(style, {}):
		if GROUPS[kind].when == "any" or not host.atmosphere.is_night():
			row[kind] = TABLE[style][kind]
	if row.is_empty() or not host.roamers.open_country(p) or host.wilds._region(p) in WorldWilds.EMPTY_REGIONS + [WorldWilds.MAW_REGION]:
		return ""
	return WorldWilds._pick(row, randf())

## Stands a group round a spot. False when the ground does not suit it.
func settle(kind: String, p: Vector2) -> Group:
	var info: Dictionary = GROUPS[kind]
	if info.has("shore"):
		p = _shore(p)
	if p == Vector2.INF or not WorldWilds.level_ground(host.world, p, 1.5, 2.0):
		return null
	var g := Group.new()
	g.kind = kind
	var n := randi_range(info.n.x, info.n.y)
	for i in n:
		var q := p + Vector2.from_angle(randf() * TAU) * float(info.spread) * sqrt(randf())
		if i > 0 and not _dry_at(q):
			continue
		var c := Critter.new()
		c.species = str(info["with"]) if i == 0 and info.has("with") and randf() < 0.5 else kind
		c.name = c.species.capitalize()
		c.ground = _ground
		c.dry = func(at: Vector3) -> bool: return _dry_at(Vector2(at.x + host.offset.x, at.z + host.offset.y))
		if host.world.style_at(Vector3(q.x, 0.0, q.y)).begins_with("snow_"):
			c.tint = SNOW_TINT.get(kind, Color.WHITE)
		c.position = _local(q)
		c.alarmed.connect(_on_alarmed.bind(g))
		# A direct child of the world, so the floating origin carries it along.
		host.add_child(c)
		g.members.append(c)
	groups.append(g)
	return g

func _on_alarmed(who: Critter, from: Vector3, g: Group) -> void:
	for c in g.members:
		if is_instance_valid(c) and c != who:
			c.alarm(from, false)

## Everything within `reach` of a noise bolts from it.
func startle(from: Vector3, reach: float) -> void:
	for g in groups:
		for c in g.members:
			if is_instance_valid(c) and c.is_alive() and c.global_position.distance_to(from) < reach:
				c.alarm(from)

func _local(p: Vector2) -> Vector3:
	var w := host.world.size_m().x
	return Vector3(wrapf(p.x - host.offset.x, -w * 0.5, w * 0.5), host.world.ground_at(p.x, p.y), p.y - host.offset.y)

func _ground(at: Vector3) -> float:
	return host.world.ground_at(at.x + host.offset.x, at.z + host.offset.y)

func _dry_at(p: Vector2) -> bool:
	return host.world.water_at(p.x, p.y) - host.world.ground_at(p.x, p.y) < 0.02

## Dry ground beside water within a few steps of a spot, or INF.
func _shore(p: Vector2) -> Vector2:
	if not _dry_at(p):
		return Vector2.INF
	for r: float in [6.0, 14.0, 24.0]:
		for i in 8:
			var way := Vector2.from_angle(TAU * i / 8.0)
			if not _dry_at(p + way * r):
				# Back from the water until dry, and a stride more.
				for back in int(r):
					if _dry_at(p + way * (r - back)):
						return p + way * (r - back - 1.5)
	return Vector2.INF

## Takes them all away (a warp).
func clear() -> void:
	for g in groups:
		for c in g.members:
			if is_instance_valid(c):
				c.queue_free()
	groups.clear()
