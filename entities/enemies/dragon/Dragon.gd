extends Enemy
class_name Dragon
## The seven dragons (their definitions' unit_scene). One fight, told apart by
## element, size and the extra attacks in KINDS:
##   The heart burning in its breast is the weak spot, from the front only.
##   It flares while the dragon roars or draws a breath, and hurting it enough
##   before the breath is spent chokes it: the dragon goes down, heart bare.
##   Breath: drawn in, then poured along the ground wherever the head points,
##   swept to one side and back. Standing under the neck is safe.
##   Tail: at a player behind it. Low, so it can be jumped.
##   Buffet: two beats of the wings that throw a close player back.
##   Pounce and spat bolts answer a player who keeps their distance.
## It bites only what is in front of it, and plants its feet to attack.

const DragonPose := preload("res://entities/enemies/dragon/DragonPose.gd")
const FIRE := Constants.DamageType.FIRE
const LIGHTNING := Constants.DamageType.LIGHTNING
const AETHERIC := Constants.DamageType.AETHERIC
const ENTROPIC := Constants.DamageType.ENTROPIC
const KINETIC := Constants.DamageType.KINETIC

## By definition file. "glow": the breath's colour, when it isn't the element's.
## "extra" names EXTRAS; "pools": the breath leaves the ground burning from phase 2.
const KINDS := {
	"drake": {"element": FIRE, "phases": [0.5], "extra": []},
	"young_dragon": {"element": FIRE, "phases": [0.5], "extra": []},
	"adult_dragon": {"element": FIRE, "phases": [0.5], "extra": ["eruption"], "pools": true},
	"blue_dragon": {"element": LIGHTNING, "phases": [0.5], "extra": ["strikes"]},
	"purple_dragon": {"element": ENTROPIC, "phases": [0.5], "extra": ["dusk"], "pools": true},
	"gold_dragon": {"element": FIRE, "phases": [0.66, 0.33], "extra": ["stomp", "eruption"], "pools": true},
	"elder_wyrm": {"element": AETHERIC, "phases": [0.66, 0.33], "extra": ["stomp", "rays"], "pools": true, "glow": Color(0.62, 0.34, 1.0)},
}
const EXTRAS := {
	"strikes": {"display_name": "Stormfall", "kind": BossAbility.Kind.BLAST, "cooldown": 11.0, "telegraph": 1.1, "radius": 3.0, "count": 5, "damage_mult": 1.3, "max_range": 30.0},
	"dusk": {"display_name": "Dusk", "kind": BossAbility.Kind.HAZARD, "cooldown": 9.0, "telegraph": 1.3, "radius": 4.0, "duration": 9.0, "damage_mult": 1.3, "max_range": 30.0},
	"stomp": {"display_name": "Stomp", "kind": BossAbility.Kind.SHOCKWAVE, "cooldown": 13.0, "telegraph": 1.2, "radius": 24.0, "count": 2, "speed": 12.0, "damage_mult": 1.3, "max_range": 24.0},
	"eruption": {"display_name": "Eruption", "kind": BossAbility.Kind.BLAST, "cooldown": 14.0, "telegraph": 1.4, "radius": 3.4, "count": 4, "damage_mult": 1.5, "max_range": 30.0, "min_phase": 2},
	"rays": {"display_name": "Veinfire", "kind": BossAbility.Kind.RAYS, "cooldown": 16.0, "telegraph": 1.3, "radius": 1.0, "reach": 26.0, "count": 6, "waves": 2, "damage_mult": 1.6, "max_range": 26.0, "min_phase": 2},
}

## A heart hit always crits and deals this much more; the second while it flares.
const HEART_DAMAGE := 1.5
const HEART_FLARED := 2.0
## Share of max Life to deal to the heart during one breath to choke it, and how long it is down.
const CHOKE_SHARE := 0.06
const DOWN_SEC := 4.5
## The height most measures here are given for (the red dragon's).
const FULL_HEIGHT := 5.6

const BITE_HALF_DEG := 55.0
## Clip moments, as shares of its length.
const POUR_FROM := 0.28
const POUR_TO := 0.80
const TAIL_HIT := 0.42
const GUSTS := [0.42, 0.79]
const BREATH_SWEEP_DEG := 42.0
const STREAM_HALF_DEG := 11.0
const STREAM_TICK := 0.3
const STREAM_TICK_SHARE := 0.4
const POOL_SEC := 6.0
const TAIL_HALF_DEG := 105.0
const GUST_PUSH := 7.0
const POUNCE_CROUCH := 0.55
const POUNCE_FLIGHT := 0.9
const POUNCE_HEIGHT := 5.0
const ROAR_SEC := 2.6

## [from bone, to bone, radius at full size]
const PARTS := [["Head", "jaw", 0.75], ["neck_03", "Head", 0.6], ["neck_01", "neck_03", 0.85], ["spine_01", "spine_02", 1.3], ["tail_01", "tail_03", 0.7], ["tail_03", "tail_06", 0.45],
	["upperarm_l", "hand_l", 0.5], ["upperarm_r", "hand_r", 0.5], ["thigh_l", "foot_l", 0.55], ["thigh_r", "foot_r", 0.55]]

var kind: Dictionary = KINDS["drake"]
var parts: Array[EnemyPart] = []
## 0 at rest to 1 with the heart wide open.
var flare := 0.0

var _size := 1.0
var _heart: Node3D
var _heart_light: OmniLight3D
var _heart_energy := 1.0
var _heart_glow: MeshInstance3D
var _heart_struck := false
var _flaring := false
var _breathing := false
var _choke := 0.0
var _greeted := false
var _skeleton: Skeleton3D
var _head := -1
var _jaw := -1
var _lead := Vector3.ZERO
var _flank := 0.0
var _pose: DragonPose
var _head_forward := Vector3.FORWARD

func _ready() -> void:
	rank = Constants.EnemyRank.BOSS
	super._ready()
	if definition:
		kind = KINDS.get(definition.resource_path.get_file().get_basename(), kind)
	_size = body_height / FULL_HEIGHT
	_find_body()
	if _skeleton:
		_pose = DragonPose.new()
		_skeleton.add_child(_pose)
		_pose.setup(glow())
		health.died.connect(func(): _pose.active = false)
	var brain := BossBrain.new()
	brain.name = "BossBrain"
	for fields: Dictionary in abilities():
		brain.abilities.append(BossAbility.make(fields))
	for fields: Dictionary in range_answers():
		brain.range_answers.append(BossAbility.make(fields))
	brain.phase_thresholds.assign(kind.phases)
	brain.phase_openers = {2: "breath", 3: "breath"}
	brain.range_answer_distance = maxf(breath_length() * 0.8, 13.0)
	brain.global_gap = 1.8
	add_child(brain)

func _find_body() -> void:
	if _model_root == null:
		return
	var found := _model_root.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	_skeleton = found[0]
	_head = _skeleton.find_bone("Head")
	_jaw = _skeleton.find_bone("jaw")
	if _head >= 0:
		var ahead := _skeleton.global_basis.inverse() * facing()
		_head_forward = (_skeleton.get_bone_global_rest(_head).basis.inverse() * ahead).normalized()
	for p: Array in PARTS:
		var part := EnemyPart.between(self, _skeleton, p[0], p[1], float(p[2]) * _size)
		if part:
			parts.append(part)
	_heart_light = _model_root.find_child("Glow", true, false) as OmniLight3D
	if _heart_light:
		_heart = _heart_light
		_heart_energy = _heart_light.light_energy
		_heart_glow = MeshInstance3D.new()
		_heart_glow.mesh = QuadMesh.new()
		_heart_glow.material_override = SpellFx.glow_material(_heart_light.light_color, true, BaseMaterial3D.BILLBOARD_ENABLED)
		_heart_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_heart_glow.visible = false
		_heart.add_child(_heart_glow)

func abilities() -> Array:
	var h := _size
	var list := [
		{"id": "breath", "display_name": "Breath", "kind": BossAbility.Kind.CUSTOM, "cooldown": 14.0, "damage_mult": 1.5, "damage_type": kind.element, "max_range": breath_length(), "weight": 1.6,
			"description": "It draws in, heart blazing, then pours it out along the ground, side to side. Hurt the heart enough and it chokes."},
		{"id": "tail", "display_name": "Tail Sweep", "kind": BossAbility.Kind.CUSTOM, "cooldown": 5.0, "damage_mult": 1.4, "damage_type": KINETIC, "max_range": tail_reach(), "weight": 3.0,
			"description": "The tail cracks round behind it. Jump it."},
		{"id": "buffet", "display_name": "Buffet", "kind": BossAbility.Kind.CUSTOM, "cooldown": 12.0, "damage_mult": 0.7, "damage_type": KINETIC, "max_range": body_radius + 3.0 + h * 2.0, "radius": body_radius + 4.0 + h * 2.0,
			"description": "Two beats of its wings throw back anyone close."},
		{"id": "pounce", "display_name": "Pounce", "kind": BossAbility.Kind.CUSTOM, "cooldown": 13.0, "damage_mult": 1.8, "damage_type": KINETIC, "min_range": definition.attack_range + 3.0 if definition else 8.0, "max_range": 28.0, "radius": body_radius + 2.4,
			"description": "It leaps and comes down on you."},
	]
	for id: String in kind.extra:
		var extra: Dictionary = (EXTRAS[id] as Dictionary).duplicate()
		extra["id"] = id
		extra["damage_type"] = kind.element
		list.append(extra)
	return list

func range_answers() -> Array:
	return [
		{"id": "spit", "display_name": "Spat Bolts", "kind": BossAbility.Kind.VOLLEY, "telegraph": 0.9, "count": 3, "spread_degrees": 16.0, "damage_mult": 1.2, "damage_type": kind.element},
		{"id": "pounce_answer", "display_name": "Pounce", "kind": BossAbility.Kind.CUSTOM, "damage_mult": 1.8, "damage_type": KINETIC, "radius": body_radius + 2.4},
	]

func glow() -> Color:
	return kind.get("glow", BossFx.glow_of(kind.element))

func breath_length() -> float:
	return 8.0 + body_height * 2.2

func tail_reach() -> float:
	return 3.0 + _size * 9.0

func _physics_process(delta: float) -> void:
	var tracking := is_instance_valid(_player) and not is_instance_valid(move_target) and is_in_combat() and health.is_alive()
	var drift := _flat(_player.velocity).limit_length(12.0) if tracking else Vector3.ZERO
	_lead = _lead.lerp(drift, 1.0 - exp(-5.0 * delta))
	var before := facing()
	super._physics_process(delta)
	if _pose:
		var aim := 0.0
		var turn := 0.0
		if tracking and not is_planted():
			aim = facing().signed_angle_to(_flat(_player.global_position - global_position), Vector3.UP)
			turn = before.signed_angle_to(facing(), Vector3.UP) / delta
		_pose.steer(aim, turn, delta, flare, health.is_alive() and not is_planted())
	for p in parts:
		p.follow()
	if boss_brain and health.is_alive():
		# Called home by its CreatureBand: it stops fighting.
		boss_brain.set_physics_process(not is_instance_valid(move_target))
		if boss_brain.engaged and not _greeted and not boss_brain.casting:
			_greet()

## Lead across a strafe, then straighten for the bite. Keep navigation,
## obstacle recovery and gap checks in Enemy, including on maps without a mesh.
func _approach_point(goal: Vector3, dist: float, heading_for_target: bool) -> Vector3:
	if heading_for_target or not can_see_player():
		return goal
	var forward := _flat(goal - global_position).normalized()
	var side := forward.cross(Vector3.UP)
	var lateral := _lead.dot(side)
	if is_zero_approx(_flank):
		_flank = 1.0 if get_instance_id() % 2 == 0 else -1.0
	if absf(lateral) > 2.0:
		_flank = signf(lateral)
	var room := maxf(dist - stop_distance, 0.0)
	var time := minf(room / maxf(move_speed, 1.0), 0.85)
	var arc := _flank * minf(3.5 * _size, room * 0.55)
	var offset := lerpf(arc, lateral * time, smoothstep(0.5, 4.0, absf(lateral)))
	return goal + side * clampf(offset, -room, room)

func _nav_direction(goal: Vector3, fallback: Vector3) -> Vector3:
	if not is_instance_valid(move_target) and not _gap_jumping:
		var toward := _flat(goal - global_position)
		if toward.length_squared() > 0.01:
			fallback = toward.normalized()
	return super._nav_direction(goal, fallback)

func _process(delta: float) -> void:
	flare = move_toward(flare, 1.0 if _flaring and health.is_alive() else 0.0, delta * 2.5)
	if _heart_light:
		_heart_light.light_energy = _heart_energy * (1.0 + flare * 2.5) * (1.0 if health.is_alive() else 0.0)
	if _heart_glow:
		_heart_glow.visible = flare > 0.02
		var beat := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.018)
		(_heart_glow.mesh as QuadMesh).size = Vector2.ONE * heart_radius() * 4.5 * flare * beat

## ---- The body ---------------------------------------------------------------

func facing() -> Vector3:
	var yaw := (_model_root.rotation.y if _model_root else 0.0) - model_forward_yaw_offset + global_rotation.y
	return Vector3(sin(yaw), 0.0, cos(yaw))

## Degrees between where it faces and a point, round its middle.
func angle_to(point: Vector3) -> float:
	var to := _flat(point - global_position)
	return rad_to_deg(facing().angle_to(to.normalized())) if to.length() > 0.05 else 0.0

func is_planted() -> bool:
	return is_attack_locked() or status_effects.is_stunned()

func swing_reaches(point: Vector3) -> bool:
	return angle_to(point) <= BITE_HALF_DEG

func begin_attack_telegraph(windup_sec: float, heavy := false) -> void:
	super.begin_attack_telegraph(windup_sec, heavy or randf() < 0.5)

func distance_to_body(point: Vector3) -> float:
	var best := super.distance_to_body(point)
	for p in parts:
		best = minf(best, point.distance_to(p.nearest(point)) - p.radius)
	return maxf(best, 0.0)

## The nearest piece of it a blade can come down on.
func melee_mark(eye: Vector3) -> Dictionary:
	var best := {"point": global_position + Vector3.UP, "radius": body_radius}
	var gap := Vector2(eye.x - global_position.x, eye.z - global_position.z).length() - body_radius
	for p in parts:
		var at := p.nearest(eye)
		if at.y - p.radius > eye.y + 0.9:
			continue  # overhead, out of a blade's reach
		var d := Vector2(eye.x - at.x, eye.z - at.z).length() - p.radius
		if d < gap:
			gap = d
			best = {"point": Vector3(at.x, clampf(eye.y - 0.4, at.y - p.radius, at.y + p.radius), at.z), "radius": p.radius}
	return best

func head_direction() -> Vector3:
	if _skeleton == null or _head < 0:
		return facing()
	return (_skeleton.global_basis * (_skeleton.get_bone_global_pose(_head).basis * _head_forward)).normalized()

func mouth() -> Vector3:
	if _skeleton == null or _head < 0:
		return global_position + Vector3.UP * body_height + facing() * body_radius
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_jaw if _jaw >= 0 else _head).origin + head_direction() * 0.7 * _size

func get_cast_origin() -> Vector3:
	return mouth()

func get_critical_spot() -> Dictionary:
	var spot := super.get_critical_spot()
	if float(spot["radius"]) > 0.0:
		spot["radius"] = maxf(spot["radius"], 0.75 * _size)
	return spot

## ---- The heart --------------------------------------------------------------

func heart_position() -> Vector3:
	return _heart.global_position if _heart else global_position + Vector3.UP * body_height * 0.7

func heart_radius() -> float:
	return maxf(0.85 * _size, 0.45)

## Shots from behind pass through hide, not the open breast.
func _heart_faces(origin: Vector3) -> bool:
	return _heart != null and health.is_alive() and _flat(origin - heart_position()).normalized().dot(facing()) > 0.1

func heart_aimed(origin: Vector3, direction: Vector3) -> bool:
	if not _heart_faces(origin):
		return false
	var to := heart_position() - origin
	var dir := direction.normalized()
	var along := to.dot(dir)
	return along >= 0.0 and (to - dir * along).length() <= heart_radius()

func heart_at(point: Vector3) -> bool:
	return is_instance_valid(_player) and _heart_faces(_player.global_position) and point.distance_to(heart_position()) <= heart_radius() + 0.4 * _size

func is_critical_spot_point(point: Vector3, margin: float = 0.1) -> bool:
	return heart_at(point) or super.is_critical_spot_point(point, margin)

func is_critical_spot_aimed(origin: Vector3, direction: Vector3) -> bool:
	return heart_aimed(origin, direction) or super.is_critical_spot_aimed(origin, direction)

func body_hit_point(origin: Vector3, direction: Vector3) -> Vector3:
	return heart_position() if heart_aimed(origin, direction) else super.body_hit_point(origin, direction)

func weak_spot_multiplier(point: Vector3, origin: Vector3, direction: Vector3) -> float:
	_heart_struck = heart_at(point) or (direction != Vector3.ZERO and heart_aimed(origin, direction))
	if not _heart_struck:
		return 1.0
	return HEART_FLARED if _flaring else HEART_DAMAGE

func take_damage(amount: float, damage_type: Constants.DamageType, is_spell: bool = false, can_evade: bool = false, is_dot: bool = false, ignore_armor: bool = false) -> bool:
	var struck := _heart_struck
	_heart_struck = false
	var before := health.current_health
	var landed := super.take_damage(amount, damage_type, is_spell, can_evade, is_dot, ignore_armor)
	if struck and landed:
		SpellFx.burst(get_parent(), heart_position(), _heart_light.light_color, 14, Vector2(3, 7), 0.4, Vector2(0.08, 0.2) * maxf(_size, 0.6), 70.0)
		if _breathing:
			_choke += before - health.current_health
	return landed

func _choked() -> bool:
	return _choke >= health.max_health * CHOKE_SHARE

func _go_down() -> void:
	BossFx.barrier_break(get_parent(), heart_position(), kind.element)
	BossFx.sound(roar_sound(), global_position, 2.0, 1.25)
	status_effects.apply_timed_effect("stun", DOWN_SEC)
	_clip("Stagger", DOWN_SEC)
	_flaring = true
	await _wait(DOWN_SEC)
	if is_instance_valid(self):
		_flaring = false

## ---- Attacks ----------------------------------------------------------------

func can_use_ability(a: BossAbility) -> bool:
	if not is_instance_valid(_player):
		return false
	match a.id:
		"tail":
			return angle_to(_player.global_position) > 180.0 - TAIL_HALF_DEG
		"breath", "pounce":
			return angle_to(_player.global_position) < BREATH_SWEEP_DEG
	return true

func cast_custom(a: BossAbility) -> void:
	match a.id:
		"breath":
			await _breath(a)
		"tail":
			await _tail(a)
		"buffet":
			await _buffet(a)
		"pounce", "pounce_answer":
			await _pounce(a)
		_:
			await get_tree().process_frame

func _greet() -> void:
	_greeted = true
	boss_brain.casting = true
	_flaring = true
	_clip("Roar", ROAR_SEC)
	await _wait(ROAR_SEC * 0.3)
	if _alive():
		BossFx.phase_roar(self, kind.element, roar_sound())
	await _wait(ROAR_SEC * 0.7)
	if is_instance_valid(self) and boss_brain:
		boss_brain.casting = false
		_flaring = false

func run_phase_transition(_phase: int, _seconds: float) -> void:
	_flaring = true
	_clip("Roar", ROAR_SEC)
	await _wait(ROAR_SEC)
	if is_instance_valid(self):
		_flaring = false

func _breath(a: BossAbility) -> void:
	var seconds := maxf(_clip_length("Breath") * 1.12, 3.6)
	var draw := seconds * POUR_FROM
	var element: int = kind.element
	var ahead := facing()
	var ground := _anchor(global_position + ahead * body_radius)
	_clip("Breath", seconds)
	_breathing = true
	_flaring = true
	_choke = 0.0
	BossTelegraph.cone(get_parent(), ground.global_position, ahead, breath_length() - body_radius, BREATH_SWEEP_DEG, draw, glow())
	var t := 0.0
	var tick := 0.0
	var pools := 0
	var fx: DragonBreathFx = null
	while t < seconds * POUR_TO and _alive() and not _choked():
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		if t < draw or not _alive():
			continue
		if fx == null:
			fx = DragonBreathFx.start(self, element, glow(), _size)
			BossFx.sound(BossFx.cast_sound(element), mouth(), 3.0, 0.7)
		var from := mouth()
		var flat := _flat(head_direction()).normalized()
		var floor_y := ground.global_position.y
		var reach := breath_length() - body_radius
		var mark := Vector3(from.x, floor_y, from.z) + flat * reach * 0.45
		fx.point(from, mark, Vector3(from.x, floor_y + 0.3, from.z) + flat * reach)
		tick -= dt
		if tick <= 0.0:
			tick = STREAM_TICK
			SpellFx.light_pop(get_parent(), mark + Vector3.UP, glow(), 4.0, 7.0, STREAM_TICK * 1.6)
			if _in_stream(from, flat, reach):
				boss_brain._damage_player(a, STREAM_TICK_SHARE)
		var poured := (t - draw) / (seconds * (POUR_TO - POUR_FROM))
		if kind.get("pools", false) and boss_brain.phase >= 2 and pools < 3 and poured > 0.2 + 0.3 * pools:
			pools += 1
			var pool := a.copy()
			pool.radius = 2.2 + _size
			pool.damage_mult = 1.0
			boss_brain.leave_hazard(mark, pool, POOL_SEC)
	if is_instance_valid(fx):
		fx.stop()
	_breathing = false
	_flaring = false
	if is_instance_valid(ground):
		ground.queue_free()
	if not _alive():
		return
	if _choked():
		_go_down()
		return
	await _wait(seconds * (1.0 - POUR_TO))

## In the stream from the mouth outward, unless something solid is in the way.
func _in_stream(from: Vector3, flat: Vector3, reach: float) -> bool:
	if not is_instance_valid(_player) or not _player.health.is_alive():
		return false
	var to := _flat(_player.global_position - from)
	var along := to.dot(flat)
	if along < 0.0 or along > reach or absf(_player.global_position.y - global_position.y) > 6.0:
		return false
	if (to - flat * along).length() > 0.7 + along * tan(deg_to_rad(STREAM_HALF_DEG)):
		return false
	var query := PhysicsRayQueryParameters3D.create(from, _player.global_position + Vector3.UP, 1)
	query.exclude = [get_rid(), _player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or not hit["collider"] is StaticBody3D

func _tail(a: BossAbility) -> void:
	var seconds := _clip_length("TailSwipe") * 1.25
	var back := -facing()
	_clip("TailSwipe", seconds)
	BossTelegraph.cone(get_parent(), global_position, back, tail_reach(), TAIL_HALF_DEG, seconds * TAIL_HIT, _warn(KINETIC))
	await _wait(seconds * TAIL_HIT)
	if not _alive():
		return
	BossFx.sound(SoundLib.pick_random(SoundLib.library.boss_whoosh), global_position, 2.0, 0.6)
	SpellFx.sweep(get_parent(), global_position, back, tail_reach(), TAIL_HALF_DEG, Color(0.75, 0.68, 0.55), 0.3, 1.0, 0.8)
	if is_instance_valid(_player) and _player.health.is_alive() and _player.is_on_floor():
		var to := _flat(_player.global_position - global_position)
		if to.length() <= tail_reach() + 0.4 and angle_to(_player.global_position) >= 180.0 - TAIL_HALF_DEG and GroundHit.in_column(global_position, _player.global_position):
			boss_brain._damage_player(a)
			_player.apply_impulse(to.normalized() * 8.0)
	await _wait(seconds * (1.0 - TAIL_HIT))

func _buffet(a: BossAbility) -> void:
	var seconds := _clip_length("Buffet") * 1.15
	_clip("Buffet", seconds)
	BossTelegraph.circle(get_parent(), global_position, a.radius, seconds * GUSTS[0], _warn(KINETIC))
	var t := 0.0
	for at: float in GUSTS:
		await _wait(seconds * at - t)
		t = seconds * at
		if not _alive():
			return
		SpellFx.shockwave(get_parent(), global_position + Vector3.UP * 0.1, a.radius, Color(0.8, 0.76, 0.66), 0.4)
		SmokePuff.spawn(get_parent(), global_position, 1.5 * maxf(_size, 0.6), Color(0.6, 0.55, 0.45, 0.6))
		BossFx.sound(SoundLib.pick_random(SoundLib.library.boss_whoosh), global_position, 3.0, 0.5)
		if is_instance_valid(_player) and GroundHit.in_circle(global_position, a.radius, _player.global_position):
			boss_brain._damage_player(a)
			_player.apply_impulse(_flat(_player.global_position - global_position).normalized() * sqrt(2.0 * Player.IMPULSE_FRICTION * GUST_PUSH))
	await _wait(seconds - t)

## Lands with its breast over where the player stood.
func _pounce(a: BossAbility) -> void:
	if not is_instance_valid(_player):
		await get_tree().process_frame
		return
	var to := _flat(_player.global_position - global_position)
	var spot := _player.global_position - to.normalized() * minf(body_radius + 1.0, to.length())
	# Predict only before showing the warning. A dodge after that always works.
	var predicted := spot + (_lead * 0.55).limit_length(a.radius)
	var ground: Variant = boss_brain._floor_at(predicted)
	if ground == null or absf(ground.y - spot.y) > 2.0:
		ground = boss_brain._floor_at(spot)
	var mark := _anchor(ground if ground != null else spot)
	var start_y := global_position.y
	_clip("Buffet", (POUNCE_CROUCH + POUNCE_FLIGHT) * 1.15)
	BossTelegraph.circle(get_parent(), mark.global_position, a.radius, POUNCE_CROUCH + POUNCE_FLIGHT, _warn(KINETIC))
	var windup := get_tree().create_timer(POUNCE_CROUCH, false)
	while windup.time_left > 0.0 and _alive():
		if _pose:
			_pose.crouch(1.0 - windup.time_left / POUNCE_CROUCH)
		await get_tree().physics_frame
	var t := 0.0
	while t < POUNCE_FLIGHT and _alive() and is_instance_valid(mark):
		await get_tree().physics_frame
		if not _alive():
			break
		var dt := get_physics_process_delta_time()
		var step := _flat(mark.global_position - global_position) * minf(dt / maxf(POUNCE_FLIGHT - t, dt), 1.0)
		t += dt
		var k := minf(t / POUNCE_FLIGHT, 1.0)
		if _pose:
			_pose.fly(k)
		global_position += step
		global_position.y = lerpf(start_y, mark.global_position.y, k) + sin(k * PI) * POUNCE_HEIGHT
		velocity = Vector3.ZERO
	if _alive():
		if _pose:
			_pose.land()
		boss_brain._hit_circle(mark.global_position, a.radius, a)
		BossFx.impact(get_parent(), mark.global_position, a.radius, KINETIC)
		SmokePuff.spawn(get_parent(), mark.global_position, 2.0 * maxf(_size, 0.6), Color(0.5, 0.45, 0.38, 0.8))
	mark.queue_free()
	await _wait(0.5)

## ---- Helpers ----------------------------------------------------------------

## A spot on the ground that moves along when the world's origin shifts.
func _anchor(at: Vector3) -> Node3D:
	var n := Node3D.new()
	get_parent().add_child(n)
	n.global_position = at
	tree_exiting.connect(n.queue_free)
	return n

func _warn(type: int) -> Color:
	return Constants.DAMAGE_TYPE_COLOR.get(type, Color(1.0, 0.25, 0.15))

func _clip(clip: String, seconds: float) -> bool:
	return _anim_controller != null and _anim_controller.play_clip(clip, seconds)

func _clip_length(clip: String) -> float:
	if _anim_controller and _anim_controller._player and _anim_controller._player.has_animation(clip):
		return _anim_controller._player.get_animation(clip).length
	return 2.0

func _alive() -> bool:
	return is_instance_valid(self) and is_inside_tree() and health.is_alive()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(maxf(seconds, 0.01), false).timeout
