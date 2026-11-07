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
const MAX_SPLATS := 60
## World geometry (layer 1).
const WORLD_MASK := 1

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

static func _play(arr: Array[AudioStream], at: Vector3, volume_db: float) -> void:
	if not arr.is_empty():
		AudioManager.play_at(arr.pick_random(), at, volume_db)

## A landed blow. `dir`: the way it travelled. weight 1 is a normal hit;
## crits, kills and heavy weapons go higher.
static func hit(target: Enemy, dir: Vector3, weight: float = 1.0, killed: bool = false) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var parent := target.get_parent()
	var at := target.global_position + Vector3.UP * target.body_height * 0.6 - dir * 0.25
	if not target.bleeds():
		SpellFx.burst(parent, at, SPARK, int(10 * weight), Vector2(3, 7), 0.25, Vector2(0.03, 0.07), 60.0, -12.0).direction = dir
		SpellFx.shards(parent, at, GRIT, int(6 * weight), Vector2(2, 5), Vector2(0.04, 0.1), 0.6, 60.0, false).direction = dir + Vector3.UP * 0.5
		return
	if _flesh.is_empty():
		_flesh = _sounds("melee_flesh_hit", 5)
		_gore = _sounds("gore_splat", 5)
		_bone = _sounds("bone_break", 6)
	_spray(parent, at, dir, int(14 * weight), weight)
	_mist(parent, at, dir, weight)
	if weight >= 1.4 or killed:
		_spray(parent, at, -dir + Vector3.UP * 0.3, int(6 * weight), weight * 0.7)
		_play(_gore, at, -2.0)
	else:
		_play(_flesh, at, -6.0)
	if not GroundFx.supported:
		return
	_floor_splats(target, at, dir, weight)
	if weight >= 1.0 and randf() < 0.35 + weight * 0.2:
		_wall_splat(target, at, dir, weight)
	if killed or weight >= 2.0:
		var spot := _floor(target, target.global_position)
		if spot.size() > 0:
			var size := randf_range(1.6, 2.2) * clampf(weight, 1.0, 1.8)
			_splat(parent, spot[0], spot[1], dir, size, randi_range(0, 1), POOL_SECONDS, 1.8, 0.35)

## A visceral riposte: the body bursts, bones crack, a wide pool.
static func visceral(target: Enemy, dir: Vector3) -> void:
	hit(target, dir, 2.5, true)
	if not is_instance_valid(target) or not target.is_inside_tree() or not target.bleeds():
		return
	var at := target.global_position + Vector3.UP * target.body_height * 0.6
	_spray(target.get_parent(), at, Vector3.UP, 40, 2.5, 160.0)
	_play(_bone, at, 0.0)
	if GroundFx.supported:
		for k in 3:
			var around := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			_floor_splats(target, at, around, 1.5)

# --- flying blood ---------------------------------------------------------

## Glossy drops stretched along their flight.
static func _spray(parent: Node, at: Vector3, dir: Vector3, amount: int, weight: float, spread: float = 35.0) -> void:
	var p := SpellFx.emitter(parent, maxi(amount, 2), 0.75)
	p.global_position = at
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = (dir.normalized() + Vector3.UP * 0.35).normalized()
	p.spread = spread
	p.gravity = Vector3(0, -14.0, 0)
	var speed := Vector2(3, 7) * clampf(weight, 0.8, 1.6)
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
	p.spread = 55.0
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

## Drops landing on the floor beyond the target, a beat after the hit.
static func _floor_splats(target: Enemy, at: Vector3, dir: Vector3, weight: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.01:
		flat = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	flat = flat.normalized()
	var count := clampi(1 + int(weight * 1.5), 1, 4)
	var parent := target.get_parent()
	var tree := target.get_tree()
	for k in count:
		var side := flat.cross(Vector3.UP) * randf_range(-0.4, 0.4)
		var where := at + flat * randf_range(0.4, 1.7) * clampf(weight, 0.8, 1.6) + side
		var spot := _floor(target, where)
		if spot.size() == 0:
			continue
		var size := randf_range(0.5, 1.0) * clampf(weight, 0.8, 1.5)
		var pos: Vector3 = spot[0]
		var normal: Vector3 = spot[1]
		tree.create_timer(randf_range(0.18, 0.4), false).timeout.connect(func() -> void:
			if is_instance_valid(parent):
				_splat(parent, pos, normal, flat, size, randi_range(2, 3), SPLAT_SECONDS, 0.12, 0.85))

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
			_splat(parent, pos, normal, dir, size, randi_range(2, 3), SPLAT_SECONDS, 0.08, 0.9))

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
## streaking along `dir`. It spreads out over `grow` seconds and darkens as
## it dries.
static func _splat(parent: Node, pos: Vector3, normal: Vector3, dir: Vector3, size: float, variant: int, lasts: float, grow: float, start: float) -> void:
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
	x = x.normalized().rotated(y, randf_range(-0.25, 0.25))
	var z := x.cross(y)
	parent.add_child(d)
	d.global_transform = Transform3D(Basis(x, y, z), pos)
	var full := Vector3(size, 0.5, size)
	d.size = full * Vector3(start, 1.0, start)
	var tween := d.create_tween()
	tween.tween_property(d, "size", full, grow).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(d, "modulate", DRIED, lasts * 0.6).set_delay(grow)
	tween.tween_property(d, "modulate:a", 0.0, lasts * 0.4 - grow)
	tween.tween_callback(d.queue_free)
	_splats.append(d)
	while _splats.size() > MAX_SPLATS:
		var oldest: Variant = _splats.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
