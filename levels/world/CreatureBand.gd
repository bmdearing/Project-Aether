class_name CreatureBand
extends RefCounted
## A group of foes that holds a piece of the open world: a wolf pack's range,
## a bandit camp, the guards of a quest area. Each member has a post it
## belongs to. Undisturbed they live there by the band's `way`; a player who
## comes close is fought by the ordinary enemy AI, and one chased too far from
## home turns back and recovers.
##
## Ground only collides near the player (WorldCollision), so members further
## out than SOLID are walked along the ground by hand, physics off.

signal died(post: int)
signal emptied

enum Way {
	ROAM,    ## the pack travels together from place to place
	GRAZE,   ## each wanders on its own, long rests between
	CAMP,    ## they keep to their posts; the first one walks the bounds
	STILL,   ## nobody moves until disturbed
	TREK,    ## as ROAM, brisker, with short rests: a pack on its way somewhere
}
const WAY_PACE := {Way.ROAM: 0.4, Way.GRAZE: 0.3, Way.CAMP: 0.35, Way.STILL: 0.35, Way.TREK: 0.85}
const WAY_REST := {Way.ROAM: Vector2(4.0, 14.0), Way.GRAZE: Vector2(6.0, 22.0), Way.CAMP: Vector2(3.0, 9.0), Way.STILL: Vector2(5.0, 9.0), Way.TREK: Vector2(2.0, 6.0)}
## Physics and AI run this near the player; a member already fighting keeps them further out.
const SOLID := 42.0
const SOLID_FIGHT := 70.0
## Metres past its range a member gives up the chase, and its pace home.
const LEASH := 45.0
const HOME_PACE := 1.25
const TICK := 0.2

class Member:
	var post: int
	var foe: Enemy
	var home: Vector2          ## world metres
	var goal: Vector2
	var rest := 0.0
	var returning := false
	var marker: Node3D
	var legged := 0.0          ## seconds spent on this leg, to give up on a blocked one

var host: CampaignWorld
var centre: Vector2            ## world metres
var radius := 30.0
var way := Way.ROAM
var level := 1
## {"unit": roster id, "at": offset from the centre in metres, "rarity": Constants.EnemyRarity (optional), "yaw" (optional)}
var posts: Array[Dictionary] = []
var members: Array[Member] = []
var _waiting: Array[int] = []
var _tick := 0.0
var _angle := randf() * TAU

func _init(world_host: CampaignWorld, at: Vector2, range_m: float, how: Way, foe_level: int, list: Array[Dictionary], dead: Array = []) -> void:
	host = world_host
	centre = at
	radius = range_m
	way = how
	level = maxi(foe_level, 1)
	posts = list
	var gone := {}
	for d: Variant in dead:
		gone[int(d)] = true
	for i in posts.size():
		if not gone.has(i):
			_waiting.append(i)
			ResourceLoader.load_threaded_request(_path(i))
	EventBus.enemy_died.connect(_on_enemy_died)

func _path(post: int) -> String:
	return EnemyRoster.DEFINITION_DIR + str(posts[post].unit) + ".tres"

func size() -> int:
	return members.size() + _waiting.size()

func living() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for m in members:
		out.append(m.foe)
	return out

func fighting() -> bool:
	return members.any(func(m: Member) -> bool: return m.returning or m.foe.is_in_combat())

## The whole band leaves for new ground. False while it is still arriving or fighting.
func move_to(p: Vector2) -> bool:
	if not _waiting.is_empty() or fighting():
		return false
	var by := _delta(centre, p)
	centre = p
	for m in members:
		m.home += by
		m.goal = _beside(p, m.home - centre)
		m.rest = 0.0
		m.legged = 0.0
	return true

# ---------------------------------------------------------------- places

func _delta(a: Vector2, b: Vector2) -> Vector2:
	var w := host.world.size_m().x
	return Vector2(wrapf(b.x - a.x, -w * 0.5, w * 0.5), b.y - a.y)

func _local(p: Vector2) -> Vector3:
	var w := host.world.size_m().x
	return Vector3(wrapf(p.x - host.offset.x, -w * 0.5, w * 0.5), host.world.ground_at(p.x, p.y), p.y - host.offset.y)

func _abs(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x + host.offset.x, n.global_position.z + host.offset.y)

func _dry(p: Vector2) -> bool:
	return host.world.water_at(p.x, p.y) - host.world.ground_at(p.x, p.y) < 0.15

# ---------------------------------------------------------------- life

## Every physics frame, with the player's place in world metres.
func update(delta: float, player: Vector2) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick += TICK
		_tick = maxf(_tick, 0.0)
		_bring_one()
		for m in members:
			_think(m, player)
	for m in members:
		if not m.foe.is_physics_processing():
			_walk(m, delta, player)
		else:
			var g := host.world.ground_at(m.foe.global_position.x + host.offset.x, m.foe.global_position.z + host.offset.y)
			if m.foe.global_position.y < g - 1.0:
				m.foe.global_position.y = g + 0.1
				m.foe.velocity.y = 0.0

## One a tick, once its files have loaded in the background.
func _bring_one() -> void:
	if _waiting.is_empty():
		return
	var path := _path(_waiting[0])
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var post: int = _waiting.pop_front()
	var info := posts[post]
	var foe := EnemyRoster.create_unit(str(info.unit))
	var rarity: int = info.get("rarity", Constants.EnemyRarity.NORMAL)
	if rarity == Constants.EnemyRarity.NORMAL:
		EnemyRarityComponent.attach_normal(foe)
	else:
		EnemyRarityComponent.attach(foe, rarity as Constants.EnemyRarity, EnemyRarityComponent.roll_affixes(rarity as Constants.EnemyRarity), [foe])
	foe.level_override = level
	var m := Member.new()
	m.post = post
	m.foe = foe
	m.home = centre + (info.at as Vector2)
	m.goal = m.home
	m.rest = randf_range(0.0, WAY_REST[way].y * 0.5)
	m.marker = Node3D.new()
	host.add_child(m.marker)
	host.add_child(foe)
	foe.global_position = _local(m.home) + Vector3.UP * 0.05
	foe.set_physics_process(false)
	if foe._model_root:
		foe._model_root.rotation.y = float(info.get("yaw", randf() * TAU))
	members.append(m)
	var pack: Array = living()
	for other in members:
		other.foe.pack = pack

func _think(m: Member, player: Vector2) -> void:
	var foe := m.foe
	var at := _abs(foe)
	var away := _delta(player, at).length()
	var fighting := foe.is_in_combat() and not m.returning
	if fighting and _delta(centre, at).length() > radius + LEASH:
		m.returning = true
		fighting = false
	if m.returning:
		foe.health.heal(foe.health.max_health * TICK * 0.25)
		m.goal = m.home
		if _delta(at, m.home).length() < 5.0:
			m.returning = false
			m.rest = 2.0
	elif not fighting:
		if away < foe._detection_range() and foe.is_physics_processing():
			fighting = true
		else:
			_choose(m, at)
	var solid := away < SOLID or (foe.is_in_combat() and away < SOLID_FIGHT)
	if solid != foe.is_physics_processing():
		foe.velocity = Vector3.ZERO
		foe.set_physics_process(solid)
	if fighting:
		foe.wander_pace = 0.0
		if foe.move_target == m.marker:
			foe.move_target = null
	else:
		foe.wander_pace = HOME_PACE if m.returning else WAY_PACE[way]
		foe.move_target = m.marker if m.rest <= 0.0 or m.returning else null
		foe.dormant = foe.move_target == null
		m.marker.global_position = _local(m.goal)
	if fighting:
		foe.dormant = false

## Where a calm member goes next.
func _choose(m: Member, at: Vector2) -> void:
	if m.rest > 0.0:
		m.rest -= TICK
		return
	m.legged += TICK
	if _delta(at, m.goal).length() > m.foe.stop_distance + 0.6 and m.legged < 60.0:
		return
	m.legged = 0.0
	var rests: Vector2 = WAY_REST[way]
	m.rest = randf_range(rests.x, rests.y)
	var leader := m == members[0]
	match way:
		Way.ROAM, Way.TREK:
			if leader:
				var next := _spot(radius)
				for other in members:
					other.goal = _beside(next, other.home - centre)
					other.rest = m.rest + randf_range(0.0, 1.5)
					other.legged = 0.0
		Way.GRAZE:
			m.goal = _spot(radius)
		Way.CAMP:
			if leader and members.size() > 2:
				_angle += 0.9
				var round_it := centre + Vector2.from_angle(_angle) * radius
				m.goal = round_it if _dry(round_it) else m.home
				m.rest *= 0.4
			else:
				m.goal = m.home
		Way.STILL:
			m.goal = m.home

func _spot(within: float) -> Vector2:
	for attempt in 6:
		var p := centre + Vector2.from_angle(randf() * TAU) * within * sqrt(randf())
		if _dry(p):
			return p
	return centre

func _beside(p: Vector2, by: Vector2) -> Vector2:
	var q := p + by.limit_length(9.0)
	return q if _dry(q) else p

## Out past the collision patch: straight over the ground, no physics.
func _walk(m: Member, delta: float, player: Vector2) -> void:
	var foe := m.foe
	var at := _abs(foe)
	var chasing := foe.is_in_combat() and not m.returning
	var d := _delta(at, player if chasing else m.goal)
	var pace := foe.move_speed * (1.0 if chasing else (HOME_PACE if m.returning else float(WAY_PACE[way])))
	if not chasing and not m.returning and (m.rest > 0.0 or d.length() < foe.stop_distance):
		pace = 0.0
	if pace > 0.0 and d.length() > 0.3:
		at += d.limit_length(pace * delta)
		if foe._model_root:
			foe._model_root.rotation.y = lerp_angle(foe._model_root.rotation.y, atan2(d.x, d.y) + foe.model_forward_yaw_offset, minf(1.0, delta * 4.0))
	foe.global_position = _local(at)
	if foe._anim_controller:
		foe._anim_controller.set_speed(pace)

func _on_enemy_died(foe: Node) -> void:
	for m in members:
		if m.foe == foe:
			foe.set_physics_process(true)
			members.erase(m)
			m.marker.queue_free()
			died.emit(m.post)
			if size() == 0:
				emptied.emit()
			return

## Takes everyone still standing out of the world.
func withdraw() -> void:
	if EventBus.enemy_died.is_connected(_on_enemy_died):
		EventBus.enemy_died.disconnect(_on_enemy_died)
	for m in members:
		m.marker.queue_free()
		m.foe.queue_free()
	members.clear()
	_waiting.clear()
