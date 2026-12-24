class_name WorldRoamers
extends Node
## Wandering packs in the open country, so there is always something to fight.
## Where WorldWilds has fixed ranges that stay dead once cleared, these come
## without end: they appear out of sight round the player, of the kinds that
## live on that ground (WorldWilds.TABLE), and one pack at a time comes near.
## Nothing about them is saved. Built towns, Holdings, rifts, quest areas and
## stations are left alone; so are you while you stand in one.
## Creatures are the Area Level of the region, never the player's.

const MAX_PACKS := 4
const ROAD_PACKS := 3
const BACKCOUNTRY := Vector2(2.0, 4.0)
const OFFROAD_UNSEEN := Vector2(46.0, 60.0)
## No new pack while this many foes, dens included, live near the player.
const MAX_FOES := 16
## Seconds to the next pack while there is room for one.
const EVERY := Vector2(4.0, 8.0)
## Metres from the player a pack appears: outside the view, and inside it.
const UNSEEN := Vector2(75.0, 110.0)
const SEEN := Vector2(135.0, 170.0)
const GONE := 230.0
const RANGE := 10.0
## Every so often the nearest pack picks new ground this far from the player.
const COME_EVERY := 8.0
const COME_TO := Vector2(6.0, 14.0)
## Up to this Area Level packs are at their smallest and have no champion.
const EASY_LEVEL := 1
const STATION_GAP := 90.0
## Loot left this far behind is taken away.
const LOOT_GONE := 300.0
const TICK := 0.5

var host: CampaignWorld
var wilds: WorldWilds
var enabled := true
var packs: Array[CreatureBand] = []
var camp := preload("res://levels/world/EncounterDirector.gd").new()
var director := preload("res://levels/world/EncounterDirector.gd").new()
var _next := 2.0
var _come := 0.0
var _tick := 0.0
var _places: Array[Vector3] = []       ## x, z, radius kept clear (world metres)

func _init(world_host: CampaignWorld, world_wilds: WorldWilds) -> void:
	host = world_host
	wilds = world_wilds
	name = "Roamers"
	camp.delay = 6.0

func _ready() -> void:
	var half := host.world.size_m() * 0.5
	for n in WorldNodes.load_file().nodes:
		# A settlement that isn't built yet is still open country (see open_country).
		if n.type != "settlement" and n.get("kind", "") != "hunting_ground":
			_places.append(Vector3(n.x - half.x, n.z - half.y, WorldPlaceTracker.radius(n)))
	for s in WorldRifts.load_sites():
		_places.append(Vector3(float(s.x) - half.x, float(s.z) - half.y, WorldWilds.PLACE_GAP))
	for s in Constellations.load_shrines():
		_places.append(Vector3(float(s.x) - half.x, float(s.z) - half.y, WorldWilds.PLACE_GAP))
	for s in WorldQuestSites.load_sites():
		_places.append(Vector3(float(s.x) - half.x, float(s.z) - half.y, WorldQuestSites.LOAD_RADIUS))
	for s in host.rail.stops:
		_places.append(Vector3(s.at.x, s.at.z, STATION_GAP))

## Whether a spot is open country.
func open_country(p: Vector2) -> bool:
	for k in _places:
		if wilds._delta(p, Vector2(k.x, k.y)).length() < k.z:
			return false
	for i in 9:
		var q := p + (Vector2.from_angle(TAU * i / 8.0) * 40.0 if i < 8 else Vector2.ZERO)
		if host.world.town_at(q.x, q.y) != null:
			return false
	return true

func foes() -> int:
	var n := wilds.living_near() + director.population() + camp.population()
	for b in packs:
		n += b.size()
	return n

func _physics_process(delta: float) -> void:
	if host.player == null:
		return
	if not enabled or not wilds.enabled:
		clear()
		return
	var abs_p := host.player_world_position()
	var here := Vector2(abs_p.x, abs_p.z)
	camp.advance(delta, here, self)
	director.advance(delta, here, self)
	for b in packs:
		b.update(delta, here)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	for b: CreatureBand in packs.duplicate():
		if b.size() == 0 or _nearest(b, here) > GONE:
			b.withdraw()
			packs.erase(b)
	_sweep_loot()
	if host.underground_at(abs_p) or not open_country(here):
		return
	var offroad := not WorldWilds.near_road(host.flora.net, here)
	if offroad:
		camp.try_camp(self, here, TICK)
	director.try_site(self, here, TICK)
	_come -= TICK
	if _come <= 0.0:
		_come = 3.0 if offroad else COME_EVERY
		_call_one(here)
	_next -= TICK
	if _next <= 0.0 and packs.size() < (MAX_PACKS if offroad else ROAD_PACKS) and foes() < MAX_FOES:
		var interval := BACKCOUNTRY if offroad else EVERY
		_next = randf_range(interval.x, interval.y) if _arrive(here, offroad) else 1.0

func _nearest(b: CreatureBand, here: Vector2) -> float:
	var best := wilds._delta(here, b.centre).length()
	for foe in b.living():
		best = minf(best, foe.global_position.distance_to(host.player.global_position))
	return best

## The nearest pack wanders over, unless one is here or fighting already.
func _call_one(here: Vector2) -> void:
	var best: CreatureBand = null
	var best_d := INF
	for b in packs:
		if b.fighting():
			return
		var d := INF
		for member in b.members:
			d = minf(d, member.foe.global_position.distance_to(host.player.global_position))
		if d < best_d:
			best_d = d
			best = b
	if best == null:
		_come = TICK
		return
	if director.busy() or camp.busy():
		return
	for attempt in 8:
		var p := here + Vector2.from_angle(randf() * TAU) * randf_range(COME_TO.x, COME_TO.y)
		if open_country(p) and WorldWilds.level_ground(host.world, p, 6.0, 5.0):
			if not best.move_to(p):
				_come = TICK
			return

## A new pack somewhere out of sight. False if no spot was found this time.
func _arrive(here: Vector2, offroad := false) -> bool:
	var camera := host.player.camera
	var unseen := OFFROAD_UNSEEN if offroad else UNSEEN
	var velocity := Vector2(host.player.velocity.x, host.player.velocity.z)
	for attempt in 10:
		var way := Vector2.from_angle(randf() * TAU)
		if offroad and velocity.length() > 2.0 and attempt < 6:
			way = velocity.normalized().rotated(randf_range(-0.42, 0.42))
		var p := here + way * randf_range(unseen.x, unseen.y)
		if camera.is_position_in_frustum(host.player.global_position + Vector3(p.x - here.x, host.world.ground_at(p.x, p.y) + 1.0 - host.player.global_position.y, p.y - here.y)):
			p = here + way * randf_range(SEEN.x, SEEN.y)
		if not open_country(p) or not WorldWilds.level_ground(host.world, p, 6.0, 4.0):
			continue
		var row := wilds.row_at(p)
		if row.is_empty():
			continue
		var level := host.area_level_at(p)
		var info := {"group": WorldWilds._pick(row, randf()), "seed": randi()}
		if level <= EASY_LEVEL:
			info["easy"] = true
		var posts := WorldWilds.posts_of(info)
		var room := MAX_FOES - foes()
		if room < 2:
			return false
		posts.resize(mini(room, posts.size()))
		packs.append(CreatureBand.new(host, p, RANGE, CreatureBand.Way.TREK, level, posts))
		return true
	return false

## Drops lie where they fell until you are well away.
func _sweep_loot() -> void:
	for child in host.get_children():
		if (child is LootPickup or child is GoldPickup) and (child as Node3D).global_position.distance_to(host.player.global_position) > LOOT_GONE:
			child.queue_free()

## Takes everyone away (a warp).
func clear() -> void:
	for b in packs:
		b.withdraw()
	packs.clear()
	camp.clear(host)
	camp.delay = 6.0
	director.clear(host)
	_next = 2.0
	_come = 0.0
