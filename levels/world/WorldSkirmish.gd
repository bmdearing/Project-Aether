extends RefCounted
## Two pairs fight over a site until one side wins or the player intervenes.
## The band owns streaming and movement. Only these four posts can duel.
const MATCHES := {
	"bandits": ["Seized supplies", "unchartered_bandit", "directorate_legionary"],
	"orcs": ["Broken blockade", "orc_grunt", "directorate_legionary"],
	"hollowed": ["Overrun patrol", "hollowed_lurcher", "directorate_legionary"],
	"wolves": ["Hunters at bay", "dire_wolf", "unchartered_bandit"],
}
const WINDUP := 0.52
var active := true
var _timer := 0.0
var _swings := {}
var _next := {}

static func formation(group: String) -> Array[Dictionary]:
	var posts: Array[Dictionary] = []
	for i in 4:
		var side := 1 if i < 2 else 2
		posts.append({"unit": MATCHES[group][side], "at": Vector2(-5 if side == 1 else 5, -2 if i % 2 else 2)})
	return posts

func advance(b: CreatureBand, delta: float, distance: float) -> void:
	if not active:
		return
	_timer -= delta
	if _timer > 0:
		return
	_timer = 0.1
	if b.fighting() or b.size() < 4 and _next.is_empty():
		finish(b)
		return
	if b.members.size() < b.size():
		return
	for m in b.members:
		if m.foe.global_position.distance_to(b.host.player.global_position) <= m.foe._detection_range():
			finish(b)
			return
	# Let the player get within sight before the first exchange.
	if distance > 95 and _next.is_empty():
		return
	for m: CreatureBand.Member in b.members.duplicate():
		if not b.members.has(m):
			continue
		var rival: CreatureBand.Member
		var gap := INF
		for other in b.members:
			if (other.post < 2) == (m.post < 2):
				continue
			var d := m.foe.global_position.distance_to(other.foe.global_position)
			if d < gap:
				gap = d
				rival = other
		if rival == null:
			finish(b)
			return
		m.rest = 0
		m.goal = b._abs(rival.foe)
		m.marker.global_position = rival.foe.global_position
		m.foe.move_target = m.marker
		m.foe.wander_pace = 0.85
		m.foe.dormant = false
		var reach := maxf(2.6, m.foe.stop_distance + 0.55)
		_next[m.post] = float(_next.get(m.post, randf_range(0.1, 0.75))) - 0.1
		if _next[m.post] > 0:
			continue
		if _swings.has(m.post):
			var target: int = _swings[m.post]
			_swings.erase(m.post)
			_next[m.post] = randf_range(0.75, 1.35)
			if target == rival.post and gap <= reach:
				strike(b, rival)
		elif gap <= reach:
			_swings[m.post] = rival.post
			m.foe.begin_attack_telegraph(WINDUP)
			_next[m.post] = WINDUP

func strike(b: CreatureBand, victim: CreatureBand.Member) -> void:
	var foe := victim.foe
	var damage := foe.health.max_health * randf_range(0.13, 0.22)
	if damage < foe.health.current_health:
		foe.health.current_health -= damage
		if foe._anim_controller:
			foe._anim_controller.play_hit_react()
		return
	# Ambient casualties leave a usable body without firing player kill events.
	b.members.erase(victim)
	victim.marker.queue_free()
	foe.move_target = null
	foe.pack = []
	foe.remove_from_group("enemy")
	foe.health.current_health = 0
	foe._lie_as_corpse()
	var survivors := b.living()
	for member in b.members:
		member.foe.pack = survivors

func finish(b: CreatureBand) -> void:
	active = false
	b.way = CreatureBand.Way.CAMP
	for m in b.members:
		m.goal = m.home
		m.rest = 0
		if m.foe.move_target == m.marker:
			m.foe.move_target = null
			m.foe.wander_pace = 0
