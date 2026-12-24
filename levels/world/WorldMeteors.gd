class_name WorldMeteors
extends Node
## Falling stars in the Campaign world. On a rare night a Meteor strikes the
## open country near the player and Starborn climb out of it. Something that
## happens, not a place: nothing marks it on the map and nothing is saved.
## Leave the fight (LEAVE_RADIUS, a warp, quitting) and it is over.

## Chance a second outdoors at night, about one night in seven (a night lasts
## some seven minutes). Placeholder.
const CHANCE := 0.00035
const TICK := 1.0
## Metres from the player: near enough to be yours, never on top of you. The
## ground only collides about 40 m out for certain (WorldCollision).
const NEAR := Vector2(17.0, 25.0)
## Of the way the player looks, first tries.
const AHEAD_DEG := 40.0
const TRIES := 16
const LEAVE_RADIUS := 75.0
const CLEAR_RADIUS := 160.0
const ROAD_CLEAR := 9.0

var host: CampaignWorld
var enabled := true
var meteor: Meteor
var _tick := TICK

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	name = "Meteors"

func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or host.player == null:
		return
	_tick = TICK
	if is_instance_valid(meteor):
		var away := meteor.global_position.distance_to(host.player.global_position)
		if meteor.is_active() and away > LEAVE_RADIUS:
			meteor.withdraw()
		elif not meteor.is_active() and away > CLEAR_RADIUS:
			clear()
		return
	if enabled and may_fall() and randf() < CHANCE * TICK:
		call_down()

## Night, outdoors on foot, and not already in a fight.
func may_fall() -> bool:
	if not host.atmosphere.is_night() or host.rail.riding or not host.player.health.is_alive():
		return false
	if host.cave_at(host.player_world_position()) != null:
		return false
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Enemy).is_in_combat() and (e as Enemy).global_position.distance_to(host.player.global_position) < 45.0:
			return false
	return true

## A meteor now, if there is open ground for it nearby.
func call_down() -> Meteor:
	var spot := find_spot()
	if spot == Vector2.INF:
		return null
	clear()
	var m := Meteor.new()
	m.level = host.area_level_at(spot)
	m.ground = func(p: Vector3) -> float: return host.world.ground_at(p.x + host.offset.x, p.z + host.offset.y)
	# Comes in from beyond its crater, across the player's view.
	var out := Vector3(spot.x - host.offset.x, 0.0, spot.y - host.offset.y) - host.player.global_position
	out.y = 0.0
	m.from_way = out.normalized().rotated(Vector3.UP, randf_range(0.8, 1.15) * (1.0 if randf() < 0.5 else -1.0))
	m.position = Vector3(spot.x - host.offset.x, host.world.ground_at(spot.x, spot.y), spot.y - host.offset.y)
	# A direct child of the world, so the floating origin carries it along.
	host.add_child(m)
	meteor = m
	return m

## World metres, or INF when the player stands nowhere suitable.
func find_spot() -> Vector2:
	var me := host.player_world_position()
	var ahead := -host.player.global_basis.z
	for i in TRIES:
		var spread := deg_to_rad(AHEAD_DEG) if i < TRIES / 2.0 else PI
		var way := ahead.rotated(Vector3.UP, randf_range(-spread, spread))
		var p := Vector2(me.x, me.z) + Vector2(way.x, way.z).normalized() * randf_range(NEAR.x, NEAR.y)
		if _open(p):
			return p
	return Vector2.INF

## Dry, near level, off the road and away from towns, Holdings, quest areas and
## rifts, with nothing (a tree, a wall, a pier) standing where it lands.
func _open(p: Vector2) -> bool:
	if host.world.town_at(p.x, p.y) != null or host.flora.net.distance_at(p.x, p.y) < ROAD_CLEAR:
		return false
	if not WorldWilds.level_ground(host.world, p, 5.0, 2.2) or not host.wilds.is_wild(p):
		return false
	var shape := SphereShape3D.new()
	shape.radius = 3.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.transform.origin = Vector3(p.x - host.offset.x, host.world.ground_at(p.x, p.y) + 5.2, p.y - host.offset.y)
	return host.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

## Takes it down (a warp).
func clear() -> void:
	if is_instance_valid(meteor):
		meteor.withdraw()
		meteor.queue_free()
	meteor = null

## Dev mode: F8 calls one down, day or night.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if Dev.enabled and key and key.pressed and not key.echo and key.physical_keycode == KEY_F8:
		call_down()
