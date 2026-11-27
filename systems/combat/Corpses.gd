extends RefCounted
class_name Corpses
## Enemy corpses left lying after their death clip, for corpse spells
## (Corpse Explosion, Dredge, Reanimate, Restless Dead). A corpse lasts LINGER_SECONDS; past MAX_CORPSES the oldest
## goes first. Each is the dead Enemy itself, out of the "enemy" group and
## without collision (Enemy._play_death_then_free()).

const MAX_CORPSES := 30
const LINGER_SECONDS := 20.0

static var _list: Array[Enemy] = []

## Bosses and enemies without a body to leave don't lie as corpses.
static func accepts(enemy: Enemy) -> bool:
	return is_instance_valid(enemy) and enemy.is_inside_tree()

static func register(enemy: Enemy) -> void:
	_prune()
	_list.append(enemy)
	while _list.size() > MAX_CORPSES:
		var oldest: Enemy = _list.pop_front()
		if is_instance_valid(oldest):
			oldest.release_corpse()
	# By id: a lambda holding the body itself errors once it has been freed.
	var id := enemy.get_instance_id()
	enemy.get_tree().create_timer(LINGER_SECONDS, false).timeout.connect(func() -> void:
		var body := instance_from_id(id) as Enemy
		if is_instance_valid(body) and _list.has(body):
			body.release_corpse())

static func forget(enemy: Enemy) -> void:
	_list.erase(enemy)

static func all() -> Array[Enemy]:
	_prune()
	return _list.duplicate()

## Corpses within radius of point, nearest first.
static func near(point: Vector3, radius: float) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for corpse in all():
		if corpse.global_position.distance_to(point) <= radius:
			found.append(corpse)
	found.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(point) < b.global_position.distance_squared_to(point))
	return found

static func _prune() -> void:
	_list.assign(_list.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.is_inside_tree() and not e.is_queued_for_deletion()))
