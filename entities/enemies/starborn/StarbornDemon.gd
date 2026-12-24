class_name StarbornDemon
extends Starborn
## The big Starborn. Beside its claws it has two moves of its own, both marked
## on the ground from the moment they start and both aimed once, so stepping
## out of the mark dodges them:
##   Star Leap: springs at where the player stood and lands like a small meteor.
##   Nebula Breath: rears back, then pours a cone of starfield ahead of it.
## A stagger, stun or parry breaks off the breath, or the leap before it is
## off the ground.

## Placeholder numbers. Damage is a share of its claw damage.
const LEAP_RANGE := Vector2(6.0, 15.0)
const LEAP_COOLDOWN := 11.0
const LEAP_RADIUS := 3.2
const LEAP_DAMAGE := 1.5
const LEAP_HEIGHT := 4.5
const BREATH_RANGE := 7.0
const BREATH_COOLDOWN := 13.0
const BREATH_LENGTH := 8.5
const BREATH_HALF_DEG := 24.0
## Per tick; standing in all of it takes about 1.8 claw hits.
const BREATH_DAMAGE := 0.36
const BREATH_TICK := 0.3
## Between one move and the next, so they never chain.
const BETWEEN := 4.0
## Clip timing: tools/blender/build_starborn.py, demon_clips().
const LEAP_SECONDS := 1.9
const LEAP_UP := 14.0 / 56.0
const LEAP_DOWN := 38.0 / 56.0
const BREATH_SECONDS := 2.9
const BREATH_FROM := 30.0 / 86.0
const BREATH_TO := 76.0 / 86.0
const MOUTH := Vector3(0.0, 1.62, 0.42)

var _moving := false
var _leap_in := 3.0
var _breath_in := 5.0

func is_casting() -> bool:
	return _moving or super()

func is_planted() -> bool:
	return _moving or super()

func _physics_process(delta: float) -> void:
	super(delta)
	_leap_in -= delta
	_breath_in -= delta
	if _moving or not is_in_combat() or not health.is_alive() or not is_instance_valid(_player) or not _player.health.is_alive():
		return
	if dormant or is_instance_valid(move_target) or ally_target() != null or not is_on_floor() or _broken_off() or is_attack_locked():
		return
	var away := _flat(_player.global_position - global_position).length()
	if _breath_in <= 0.0 and away <= BREATH_RANGE and can_see_player():
		_breathe()
	elif _leap_in <= 0.0 and away >= LEAP_RANGE.x and away <= LEAP_RANGE.y and can_see_player() and _can_land(_player.global_position):
		_leap()

func _broken_off() -> bool:
	return not health.is_alive() or status_effects.is_stunned() or is_staggered() or is_reeling()

## Ground there, and not a ledge far above or below.
func _can_land(at: Vector3) -> bool:
	var y := _floor_below(at, 3.0)
	return not is_nan(y) and absf(y - global_position.y) < 5.0

func _finish() -> void:
	_moving = false
	_leap_in = maxf(_leap_in, BETWEEN)
	_breath_in = maxf(_breath_in, BETWEEN)

## ---- Star Leap ----------------------------------------------------------------

func _leap() -> void:
	_moving = true
	_leap_in = LEAP_COOLDOWN
	var target := _player.global_position
	target.y = _floor_below(target, 3.0)
	var anim_speed := get_attack_speed_multiplier()
	var seconds := LEAP_SECONDS / anim_speed
	# Everything is measured from this marker: it moves with the world's floating origin.
	var ground := Node3D.new()
	get_parent().add_child(ground)
	ground.global_position = target
	var from := global_position - target
	var mark := BossTelegraph.circle(get_parent(), target, LEAP_RADIUS, seconds * LEAP_DOWN, NEBULA)
	_lay_on_ground(mark, Vector3.FORWARD, LEAP_RADIUS, LEAP_RADIUS)
	_clip("Star_Leap", seconds)
	EventBus.enemy_attack_telegraphed.emit(self)
	var t := 0.0
	var up := false
	while t < seconds * LEAP_DOWN:
		await get_tree().physics_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if not health.is_alive() or (not up and _broken_off()):
			mark.queue_free()
			ground.queue_free()
			_finish()
			return
		t += get_physics_process_delta_time()
		var k := (t - seconds * LEAP_UP) / (seconds * (LEAP_DOWN - LEAP_UP))
		if k < 0.0:
			continue
		if not up:
			up = true
			show_attack_tell()
			_trail(seconds * (LEAP_DOWN - LEAP_UP))
			AudioManager.play_at(SoundLib.pick_random(SoundLib.library.boss_whoosh), global_position, 0.0, 0.8)
		k = minf(k, 1.0)
		# Hangs at the top and comes down hard.
		global_position = ground.global_position + from * (1.0 - k) + Vector3.UP * LEAP_HEIGHT * sin(PI * pow(k, 1.35))
		velocity = Vector3.ZERO
	_land(ground.global_position)
	ground.queue_free()
	await get_tree().create_timer(seconds * (1.0 - LEAP_DOWN) * 0.7, false).timeout
	if is_instance_valid(self):
		_finish()

## Starlight shed on the way over.
func _trail(seconds: float) -> void:
	var p := SpellFx.emitter(self, 90, 0.7)
	p.local_coords = false
	p.position = Vector3.UP * 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.6
	p.spread = 180.0
	p.initial_velocity_max = 0.8
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.3
	p.scale_amount_curve = SpellFx.curve(1.0, 0.1)
	p.color_ramp = SpellFx.ramp(Color(STARLIGHT.lightened(0.5), 1.0), Color(NEBULA, 0.8), 0.3)
	p.mesh = SpellFx.glow_quad()
	p.emitting = true
	SpellFx.stop_after(p, seconds, 0.8)

func _land(at: Vector3) -> void:
	var parent := get_parent()
	SpellFx.flash(parent, at + Vector3.UP * 0.6, STARLIGHT, 4.5, 0.25)
	SpellFx.light_pop(parent, at + Vector3.UP, NEBULA, 5.0, 8.0, 0.5)
	SpellFx.shockwave(parent, at + Vector3.UP * 0.05, LEAP_RADIUS, NEBULA, 0.3)
	SpellFx.shards(parent, at + Vector3.UP * 0.2, Color(0.24, 0.21, 0.2), 18, Vector2(4, 9), Vector2(0.08, 0.22), 0.9, 65.0, false)
	SpellFx.burst(parent, at + Vector3.UP * 0.3, STARLIGHT, 26, Vector2(3, 8), 0.6)
	SpellFx.ground_mark(parent, at, LEAP_RADIUS * 0.75, SpellFx.Mark.SCORCH, Color(0.03, 0.03, 0.05, 0.8), STARLIGHT, 6.0, 2.0)
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.boss_heavy_impact), at, 2.0, 0.85)
	if is_instance_valid(_player) and _player.health.is_alive() and GroundHit.in_circle(at, LEAP_RADIUS, _player.global_position):
		_hurt(LEAP_DAMAGE)

## ---- Nebula Breath --------------------------------------------------------------

func _breathe() -> void:
	_moving = true
	_breath_in = BREATH_COOLDOWN
	var seconds := BREATH_SECONDS / get_attack_speed_multiplier()
	var ahead := _flat(_player.global_position - global_position).normalized()
	if ahead == Vector3.ZERO:
		ahead = facing()
	var draw := seconds * BREATH_FROM
	var mark := BossTelegraph.cone(get_parent(), global_position, ahead, BREATH_LENGTH, BREATH_HALF_DEG, draw, NEBULA)
	_lay_on_ground(mark, ahead, BREATH_LENGTH, BREATH_LENGTH * tan(deg_to_rad(BREATH_HALF_DEG)))
	_clip("Nebula_Breath", seconds)
	EventBus.enemy_attack_telegraphed.emit(self)
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.boss_void_cast), global_position, 0.0, 0.7)
	var yaw := atan2(ahead.x, ahead.z) + model_forward_yaw_offset - global_rotation.y
	var fx: NebulaBreathFx = null
	var t := 0.0
	var tick := 0.0
	while t < seconds * BREATH_TO:
		await get_tree().physics_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if _broken_off():
			if fx == null:
				mark.queue_free()
			break
		var dt := get_physics_process_delta_time()
		t += dt
		if _model_root:
			_model_root.rotation.y = lerp_angle(_model_root.rotation.y, yaw, minf(dt * 12.0, 1.0))
		if t < draw:
			continue
		var from := _mouth(ahead)
		if fx == null:
			fx = NebulaBreathFx.pour(get_parent())
			show_attack_tell()
			AudioManager.play_at(SoundLib.pick_random(SoundLib.library.boss_void_burst), from, 2.0, 0.7)
		fx.point(from, _on_floor(ahead * BREATH_LENGTH * 0.4) + Vector3.UP * 0.3, _on_floor(ahead * BREATH_LENGTH) + Vector3.UP * 0.4)
		tick -= dt
		if tick <= 0.0:
			tick = BREATH_TICK
			SpellFx.light_pop(get_parent(), global_position + ahead * 3.0 + Vector3.UP, NEBULA, 3.0, 7.0, BREATH_TICK * 1.6)
			if _in_breath(from, ahead):
				_hurt(BREATH_DAMAGE)
	if is_instance_valid(fx):
		fx.stop()
	if not health.is_alive() or _broken_off():
		_finish()
		return
	await get_tree().create_timer(seconds * (1.0 - BREATH_TO), false).timeout
	if is_instance_valid(self):
		_finish()

func _mouth(ahead: Vector3) -> Vector3:
	var size := _model_root.scale.y if _model_root else 1.0
	return global_position + Vector3.UP * MOUTH.y * size * 0.85 + ahead * MOUTH.z * size

func _on_floor(by: Vector3) -> Vector3:
	var at := global_position + by
	var y := _floor_below(at + Vector3.UP * 1.5, 4.0)
	return at if is_nan(y) else Vector3(at.x, y, at.z)

## Inside the marked cone, unless something solid is in the way.
func _in_breath(from: Vector3, ahead: Vector3) -> bool:
	if not is_instance_valid(_player) or not _player.health.is_alive() or absf(_player.global_position.y - global_position.y) > 4.0:
		return false
	var to := _flat(_player.global_position - global_position)
	var along := to.dot(ahead)
	if along < 0.0 or along > BREATH_LENGTH + 0.3 or (to - ahead * along).length() > 0.4 + along * tan(deg_to_rad(BREATH_HALF_DEG)):
		return false
	var ray := PhysicsRayQueryParameters3D.create(from, _player.global_position + Vector3.UP, 1)
	ray.exclude = [get_rid(), _player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or not hit["collider"] is StaticBody3D

## ---- Shared -----------------------------------------------------------------------

func _hurt(share: float) -> void:
	_player.take_damage(roll_crit(get_ability_base_damage() * share), convert_attack_type(definition.damage_type), self, Player.HitKind.SPELL)

func _clip(clip: String, seconds: float) -> void:
	if _anim_controller == null or not _anim_controller.play_clip(clip, seconds):
		begin_attack_telegraph(seconds * 0.5, true)

## Tilts a ground marker to the slope under it, which would bury half of a flat one.
func _lay_on_ground(mark: BossTelegraph, ahead: Vector3, reach: float, half_width: float) -> void:
	var at := mark.global_position
	var side := ahead.cross(Vector3.UP).normalized()
	var front := _slope(at, ahead * reach)
	var across := _slope(at, side * half_width) - _slope(at, -side * half_width)
	var back := -(ahead * reach + Vector3.UP * front).normalized()
	var right := (side * half_width * 2.0 + Vector3.UP * across).normalized()
	var up := back.cross(right).normalized()
	mark.global_basis = Basis(up.cross(back).normalized(), up, back)
	mark.global_position = at + Vector3.UP * 0.08

func _slope(at: Vector3, by: Vector3) -> float:
	var y := _floor_below(at + by + Vector3.UP * 1.5, 4.0)
	return 0.0 if is_nan(y) else y - at.y
