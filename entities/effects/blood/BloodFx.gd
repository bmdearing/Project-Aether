class_name BloodFx
## Hit feedback: glossy drops thrown off along the blow, a fine spray, splats
## that land on the floor (and on a wall behind the target) a moment later,
## a pool that spreads under a kill, and wet gore sounds on heavy blows.
## Golems, orbs and other constructs throw sparks and grit instead
## (Enemy.bleeds()). Splats are GroundFx-textured decals; without decals
## (Compatibility) only the flying blood plays.

const BLOOD := Color(0.3, 0.01, 0.02)
const SPRAY := Color(0.32, 0.015, 0.025)
const GRIT := Color(0.45, 0.4, 0.35)
const SPARK := Color(1.0, 0.8, 0.45)
const POOL_SECONDS := 30.0
const SPLAT_SECONDS := 22.0
## Dried blood is darker and browner than fresh.
const DRIED := Color(0.55, 0.42, 0.4)
const MAX_SPLATS := 140
## World geometry (layer 1).
const WORLD_MASK := 1
## The exit spray: cone (degrees), upward tip, and the gravity its drops fall under.
const SPRAY_CONE := 16.0
const EXIT_LIFT := 0.15
const GRAVITY := 14.0
## Floor splats and pools land a short beat after the hit (seconds).
## One beat per blow: every splat of a hit lands within SPLAT_JITTER of it.
const SPLAT_DELAY := Vector2(0.07, 0.16)
const SPLAT_JITTER := 0.025
## Each landing point is a tight cluster of small splats, not one big one.
const CLUSTER_COUNT := Vector2i(3, 5)
const CLUSTER_RADIUS := 0.22
const CLUSTER_SIZE := Vector2(0.18, 0.42)
## Under the wound: a few small round pools laid over each other.
const POOL_COUNT := Vector2i(2, 4)
const POOL_SPREAD := 0.16
const POOL_SIZE := Vector2(0.2, 0.42)
## From the pools, one streak stretched along the blow (length, width / length).
const STREAK_LENGTH := Vector2(0.8, 1.3)
const STREAK_WIDTH := 0.42
const POOL_DELAY := 0.15

static var _gore: Array[AudioStream] = []
static var _flesh: Array[AudioStream] = []
static var _bone: Array[AudioStream] = []
static var _splats: Array = []
static var _drop_mesh: SphereMesh

static func _sounds(prefix: String, count: int) -> Array[AudioStream]:
	var found: Array[AudioStream] = []
	for i in range(1, count + 1):
		var path := "res://assets/sfx/combat/%s_%02d.ogg" % [prefix, i]
		if ResourceLoader.exists(path):
			found.append(load(path))
	return found

## Loads the gore sounds once; SpellWarmup calls it so the first hit doesn't.
static func warm_sounds() -> void:
	if _flesh.is_empty():
		_flesh = _sounds("melee_flesh_hit", 5)
		_gore = _sounds("gore_splat", 5)
		_bone = _sounds("bone_break", 6)

static func _play(arr: Array[AudioStream], at: Vector3, volume_db: float) -> void:
	if not arr.is_empty():
		AudioManager.play_at(arr.pick_random(), at, volume_db)

## A landed blow. `dir`: the way it travelled. weight 1 is a normal hit;
## crits, kills and heavy weapons go higher. `point`: where it met the body
## (projectile impact, Enemy.body_hit_point() for melee); without one the
## blood comes from the chest.
static func hit(target: Enemy, dir: Vector3, weight: float = 1.0, killed: bool = false, point: Vector3 = Vector3.INF) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var parent := target.get_parent()
	var at := point if point.is_finite() else target.global_position + Vector3.UP * target.body_height * 0.6 - dir * 0.25
	if not target.bleeds():
		SpellFx.burst(parent, at, SPARK, int(10 * weight), Vector2(3, 7), 0.25, Vector2(0.03, 0.07), 60.0, -12.0).direction = dir
		SpellFx.shards(parent, at, GRIT, int(6 * weight), Vector2(2, 5), Vector2(0.04, 0.1), 0.6, 60.0, false).direction = dir + Vector3.UP * 0.5
		return
	warm_sounds()
	var speed := _exit_speed(weight)
	# Out of the far side along the blow, in a tight cone.
	_spray(parent, at, dir, int(12 * weight), speed, SPRAY_CONE, EXIT_LIFT)
	# Heavy blows also throw a few thick gouts, slower and lower than the spray.
	if weight >= 1.2 or killed:
		_gouts(parent, at, dir, weight)
	_mist(parent, at, dir, weight)
	if weight >= 1.4 or killed:
		# A short spurt back out of the wound toward the attacker.
		_spray(parent, at, -dir.normalized() + Vector3.UP * 0.6, int(4 * weight), Vector2(1.0, 2.2), 25.0, 0.0)
		_play(_gore, at, -2.0)
	else:
		_play(_flesh, at, -6.0)
	if not GroundFx.supported:
		return
	_floor_splats(target, at, dir, weight, speed)
	if weight >= 1.0 and randf() < 0.35 + weight * 0.2:
		_wall_splat(target, at, dir, weight)
	if killed or weight >= 2.0:
		var spot := _floor(target, target.global_position)
		if spot.size() > 0:
			var size := randf_range(1.6, 2.2) * clampf(weight, 1.0, 1.8)
			var pos: Vector3 = spot[0]
			var normal: Vector3 = spot[1]
			target.get_tree().create_timer(POOL_DELAY, false).timeout.connect(func() -> void:
				if is_instance_valid(parent):
					_splat(parent, pos, normal, dir, size, randi_range(0, 1), POOL_SECONDS))

## A small animal's death (Critter): a little blood, no splats.
static func small(parent: Node, at: Vector3, dir: Vector3, weight: float) -> void:
	warm_sounds()
	_spray(parent, at, dir, int(10 * weight), _exit_speed(weight), SPRAY_CONE, EXIT_LIFT)
	_mist(parent, at, dir, weight)
	_play(_flesh, at, -10.0)

## A visceral riposte: the body bursts, bones crack, a wide pool.
static func visceral(target: Enemy, dir: Vector3) -> void:
	hit(target, dir, 2.5, true)
	if not is_instance_valid(target) or not target.is_inside_tree() or not target.bleeds():
		return
	var at := target.global_position + Vector3.UP * target.body_height * 0.6
	_spray(target.get_parent(), at, Vector3.UP, 40, Vector2(3, 7), 160.0, 0.0)
	_play(_bone, at, 0.0)
	if GroundFx.supported:
		var beat := randf_range(SPLAT_DELAY.x, SPLAT_DELAY.y)
		for k in 3:
			var around := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			_floor_splats(target, at, around, 1.5, _exit_speed(1.5), beat)

# --- flying blood ---------------------------------------------------------

static func _exit_speed(weight: float) -> Vector2:
	return Vector2(2.0, 4.5) * clampf(weight, 0.8, 1.5)

## Glossy drops stretched along their flight, thrown along `dir` tipped up
## by `lift`, within `spread` degrees.
static func _spray(parent: Node, at: Vector3, dir: Vector3, amount: int, speed: Vector2, spread: float, lift: float) -> void:
	var p := SpellFx.emitter(parent, maxi(amount, 2), 0.75)
	p.global_position = at
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = (dir.normalized() + Vector3.UP * lift).normalized()
	p.spread = spread
	p.gravity = Vector3(0, -GRAVITY, 0)
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.scale_amount_min = 0.018
	p.scale_amount_max = 0.042
	p.scale_amount_curve = SpellFx.curve(1.0, 0.5)
	p.particle_flag_align_y = true
	p.mesh = _drop()
	p.emitting = true
	SpellFx.free_after(p, 1.0)

static func _drop() -> SphereMesh:
	if _drop_mesh == null:
		_drop_mesh = SphereMesh.new()
		_drop_mesh.radius = 0.5
		_drop_mesh.height = 2.6
		_drop_mesh.radial_segments = 8
		_drop_mesh.rings = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = BLOOD
		mat.roughness = 0.08
		mat.metallic_specular = 0.9
		mat.clearcoat_enabled = true
		mat.clearcoat = 1.0
		mat.clearcoat_roughness = 0.05
		mat.emission_enabled = true
		mat.emission = Color(0.12, 0.0, 0.005)
		_drop_mesh.material = mat
	return _drop_mesh

## A fine spray of droplets off the wound (not one big soft blob).
static func _mist(parent: Node, at: Vector3, dir: Vector3, weight: float) -> void:
	var p := SpellFx.emitter(parent, int(22 * weight), 0.45)
	p.global_position = at
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = (dir.normalized() + Vector3.UP * 0.2).normalized()
	p.spread = 30.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.5
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.07
	p.scale_amount_curve = SpellFx.curve(1.0, 0.4)
	p.color_ramp = SpellFx.ramp(Color(SPRAY, 0.95), Color(SPRAY, 0.85), 0.3)
	p.mesh = SpellFx.glow_quad(false)
	p.emitting = true
	SpellFx.free_after(p, 0.7)

# --- splats ---------------------------------------------------------------

## Splats where the exit spray comes down: small round pools and a streak
## along the blow just past the wound, and small clusters at the drops'
## landing points, all on one beat after the hit (`beat` < 0 rolls one).
static func _floor_splats(target: Enemy, at: Vector3, dir: Vector3, weight: float, speed: Vector2, beat: float = -1.0) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.01:
		flat = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	flat = flat.normalized()
	var under := _floor(target, at)
	if under.size() == 0:
		return
	var drop_height := maxf(at.y - (under[0] as Vector3).y, 0.1)
	var parent := target.get_parent()
	var tree := target.get_tree()
	if beat < 0.0:
		beat = randf_range(SPLAT_DELAY.x, SPLAT_DELAY.y)
	var scale := clampf(weight, 0.8, 1.4)
	_pools_and_streak(target, at + flat * randf_range(0.1, 0.25), flat, scale, beat)
	var count := clampi(int(weight * 1.2), 1, 3)
	for k in count:
		var heading := flat.rotated(Vector3.UP, deg_to_rad(randf_range(-SPRAY_CONE, SPRAY_CONE) * 0.5))
		var aim := (heading + Vector3.UP * EXIT_LIFT).normalized()
		var v := randf_range(speed.x, speed.y)
		var vy := v * aim.y
		var t := (vy + sqrt(vy * vy + 2.0 * GRAVITY * drop_height)) / GRAVITY
		var where := at + heading * v * Vector3(aim.x, 0.0, aim.z).length() * t
		var members := randi_range(CLUSTER_COUNT.x, CLUSTER_COUNT.y)
		for m in members:
			# Scattered round the landing point, stretched a little along the blow.
			var offset := flat * randf_range(-1.0, 1.4) * CLUSTER_RADIUS + flat.cross(Vector3.UP) * randf_range(-0.6, 0.6) * CLUSTER_RADIUS
			var spot := _floor(target, where + offset * scale)
			if spot.size() == 0:
				continue
			var size := randf_range(CLUSTER_SIZE.x, CLUSTER_SIZE.y) * scale * (1.4 if m == 0 else 1.0)
			var pos: Vector3 = spot[0]
			var normal: Vector3 = spot[1]
			tree.create_timer(beat + randf() * SPLAT_JITTER, false).timeout.connect(func() -> void:
				if is_instance_valid(parent):
					_splat(parent, pos, normal, flat, size, randi_range(2, 3), SPLAT_SECONDS))

## Small round pools overlapping at `centre`, then one long streak running
## out of them along `flat` (the way the blow travelled).
static func _pools_and_streak(target: Enemy, centre: Vector3, flat: Vector3, scale: float, beat: float) -> void:
	var parent := target.get_parent()
	var tree := target.get_tree()
	var side := flat.cross(Vector3.UP)
	for m in randi_range(POOL_COUNT.x, POOL_COUNT.y):
		var spot := _floor(target, centre + (flat * randf_range(-1.0, 1.0) + side * randf_range(-1.0, 1.0)) * POOL_SPREAD * scale)
		if spot.size() == 0:
			continue
		var size := randf_range(POOL_SIZE.x, POOL_SIZE.y) * scale
		var pos: Vector3 = spot[0]
		var normal: Vector3 = spot[1]
		tree.create_timer(beat + randf() * SPLAT_JITTER, false).timeout.connect(func() -> void:
			if is_instance_valid(parent):
				_splat(parent, pos, normal, flat.rotated(Vector3.UP, randf() * TAU), size, randi_range(0, 1), SPLAT_SECONDS))
	# The streak texture starts a third of the way in, so its centre sits
	# ahead of the pools by about that much.
	var length := randf_range(STREAK_LENGTH.x, STREAK_LENGTH.y) * scale
	var heading := flat.rotated(Vector3.UP, deg_to_rad(randf_range(-6.0, 6.0)))
	var streak := _floor(target, centre + heading * length * 0.18)
	if streak.size() == 0:
		return
	var at: Vector3 = streak[0]
	var up: Vector3 = streak[1]
	tree.create_timer(beat + SPLAT_JITTER, false).timeout.connect(func() -> void:
		if is_instance_valid(parent):
			_splat(parent, at, up, heading, length, randi_range(2, 3), SPLAT_SECONDS, length * STREAK_WIDTH, 0.0))

## Spatter on a wall close behind the target.
static func _wall_splat(target: Enemy, at: Vector3, dir: Vector3, weight: float) -> void:
	var space := target.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(at, at + dir.normalized() * 2.4, WORLD_MASK, [target.get_rid()])
	var hit_info := space.intersect_ray(query)
	if hit_info.is_empty() or hit_info.collider is CharacterBody3D:
		return
	var normal: Vector3 = hit_info.normal
	if absf(normal.y) > 0.6:
		return
	var parent := target.get_parent()
	var pos: Vector3 = hit_info.position
	var size := randf_range(0.7, 1.2) * clampf(weight, 1.0, 1.6)
	var dist := at.distance_to(pos)
	target.get_tree().create_timer(dist / 9.0, false).timeout.connect(func() -> void:
		if is_instance_valid(parent):
			_splat(parent, pos, normal, dir, size, randi_range(2, 3), SPLAT_SECONDS))

## [position, normal] of the floor under `where`, or [] when there is none
## near enough (a pit, a ledge).
static func _floor(target: Enemy, where: Vector3) -> Array:
	var space := target.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(where + Vector3.UP * 0.6, where + Vector3.DOWN * 3.0, WORLD_MASK, [target.get_rid()])
	var hit_info := space.intersect_ray(query)
	if hit_info.is_empty() or hit_info.collider is CharacterBody3D:
		return []
	return [hit_info.position, hit_info.normal]

## A blood decal on the surface at `pos` facing `normal`, its spatter
## streaking along `dir` (`width` across it, `size` when unset). It appears
## at full size at once (reads as blood slapping down in fast fights) and
## darkens as it dries.
static func _splat(parent: Node, pos: Vector3, normal: Vector3, dir: Vector3, size: float, variant: int, lasts: float, width: float = -1.0, twist: float = 0.25) -> void:
	var d := Decal.new()
	d.texture_albedo = GroundFx.texture("blood_%d_albedo" % variant)
	d.texture_normal = GroundFx.texture("blood_%d_normal" % variant)
	d.texture_orm = GroundFx.texture("blood_%d_orm" % variant)
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.normal_fade = 0.3
	d.distance_fade_enabled = true
	d.distance_fade_begin = 35.0
	d.distance_fade_length = 8.0
	var y := normal.normalized()
	var x := dir - y * dir.dot(y)
	if x.length_squared() < 0.001:
		x = y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD)
	x = x.normalized().rotated(y, randf_range(-twist, twist))
	var z := x.cross(y)
	parent.add_child(d)
	d.global_transform = Transform3D(Basis(x, y, z), pos)
	d.size = Vector3(size, 0.5, width if width > 0.0 else size)
	var tween := d.create_tween()
	tween.tween_property(d, "modulate", DRIED, lasts * 0.6)
	tween.tween_property(d, "modulate:a", 0.0, lasts * 0.4)
	tween.tween_callback(d.queue_free)
	_splats.append(d)
	while _splats.size() > MAX_SPLATS:
		var oldest: Variant = _splats.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()

## A few big, slow drops that arc out and fall short of the fine spray.
static func _gouts(parent: Node, at: Vector3, dir: Vector3, weight: float) -> void:
	var p := SpellFx.emitter(parent, clampi(int(3 * weight), 2, 7), 0.9)
	p.global_position = at
	p.one_shot = true
	p.explosiveness = 0.8
	p.direction = (dir.normalized() + Vector3.UP * 0.35).normalized()
	p.spread = SPRAY_CONE * 1.6
	p.gravity = Vector3(0, -GRAVITY, 0)
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.09
	p.scale_amount_curve = SpellFx.curve(1.0, 0.7)
	p.particle_flag_align_y = true
	p.mesh = _drop()
	p.emitting = true
	SpellFx.free_after(p, 1.2)

## Bleeding: a drop runs off the wound and lands under the enemy as a small
## spot (AilmentVisuals, every DRIP_GAP while the Bleed lasts).
const DRIP_GAP := Vector2(0.3, 0.65)
const DRIP_SIZE := Vector2(0.1, 0.2)
static func drip(target: Enemy) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree() or not target.bleeds():
		return
	var parent := target.get_parent()
	var r := target.body_radius * 0.6
	var at := target.global_position + Vector3(randf_range(-r, r), target.body_height * randf_range(0.35, 0.75), randf_range(-r, r))
	_spray(parent, at, Vector3.DOWN, 2, Vector2(0.1, 0.4), 12.0, 0.0)
	if not GroundFx.supported:
		return
	var spot := _floor(target, at)
	if spot.size() == 0:
		return
	var pos: Vector3 = spot[0]
	var normal: Vector3 = spot[1]
	var fall := sqrt(2.0 * maxf(at.y - pos.y, 0.05) / GRAVITY)
	target.get_tree().create_timer(fall, false).timeout.connect(func() -> void:
		if is_instance_valid(parent):
			_splat(parent, pos, normal, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), randf_range(DRIP_SIZE.x, DRIP_SIZE.y), randi_range(0, 1), SPLAT_SECONDS * 0.6))
