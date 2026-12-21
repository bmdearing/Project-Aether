extends Node3D
class_name EarthBall
## Earth's Answer: a packed ball of rock fragments thrown along the view. It
## dips a little as it flies, breaks on the first enemy or wall it meets and
## calls on_hit(enemy) for an enemy. Built in code; size grows with the stage.

var speed := 26.0
var lifetime := 2.5
## Radius of the ball, metres.
var size := 0.2
var source: Node
var on_hit: Callable

const GRAVITY := 3.0
const ROCK := Color(0.45, 0.36, 0.27)
const DUST := Color(0.62, 0.52, 0.4)
const BLAST := Color(1.0, 0.55, 0.2)

var _velocity := Vector3.ZERO
var _age := 0.0
var _spin := Vector3.ZERO
var _rocks: Node3D

static var _material: StandardMaterial3D

static func rock_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_color = ROCK
		_material.roughness = 1.0
	return _material

## A cluster of `count` faceted rock fragments within a sphere of `radius`.
static func rock_cluster(count: int, radius: float, seed_value: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	for i in count:
		var rock := MeshInstance3D.new()
		rock.mesh = RockMesh.mesh(rng.randi() % RockMesh.TYPE_COUNT, rng.randi() % RockMesh.VARIANTS)
		rock.material_override = rock_material()
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		# The first few make the core; the rest cling further out.
		rock.position = dir * radius * (rng.randf_range(0.0, 0.35) if i < 3 else rng.randf_range(0.45, 0.85))
		rock.scale = Vector3.ONE * radius * rng.randf_range(0.3, 0.5)
		rock.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		root.add_child(rock)
	return root

func _ready() -> void:
	_velocity = -global_transform.basis.z * speed
	_spin = Vector3(randf_range(4, 8), randf_range(-3, 3), randf_range(-2, 2))
	_rocks = rock_cluster(10, size, randi())
	add_child(_rocks)
	var trail := SpellFx.emitter(self, 24, 0.5)
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = size * 0.6
	trail.direction = Vector3.UP
	trail.spread = 180.0
	trail.initial_velocity_min = 0.1
	trail.initial_velocity_max = 0.5
	trail.gravity = Vector3(0, -1.5, 0)
	trail.scale_amount_min = size * 0.4
	trail.scale_amount_max = size * 0.8
	trail.scale_amount_curve = SpellFx.curve(0.6, 1.0)
	trail.color_ramp = SpellFx.ramp(Color(DUST, 0.0), Color(DUST, 0.45), 0.2)
	trail.mesh = SpellFx.glow_quad(false)
	trail.emitting = true

## Ray-checked steps, as PiercingBolt: enemies along the step are struck,
## walls and floors break the ball.
func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	_velocity.y -= GRAVITY * delta
	var step := _velocity * delta
	var space := get_world_3d().direct_space_state
	var from := global_position
	var exclude: Array[RID] = []
	if is_instance_valid(source) and source is CollisionObject3D:
		exclude.append((source as CollisionObject3D).get_rid())
	for i in 8:
		var query := PhysicsRayQueryParameters3D.create(from, from + step, 1)
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var collider: Object = hit["collider"]
		if collider is Enemy:
			if (collider as Enemy).health.is_alive():
				if on_hit.is_valid():
					on_hit.call(collider)
				_break(hit["position"])
				return
		elif collider is StaticBody3D:
			_break(hit["position"])
			return
		exclude.append(hit["rid"])
	global_position = from + step
	_rocks.rotation += _spin * delta

func _break(at: Vector3) -> void:
	var scene := get_tree().current_scene
	if scene:
		var big := clampf(size / 0.4, 0.4, 1.0)
		SpellFx.burst(scene, at, DUST, int(14 + 16 * big), Vector2(2.0, 5.0), 0.45, Vector2(0.06, 0.16) * (0.6 + big), 120.0, -9.0)
		SpellFx.shards(scene, at, ROCK, 10 + int(10 * big), Vector2(3, 7), Vector2(0.05, 0.14) * (0.6 + big), 0.8, 120.0, false)
		SpellFx.flash(scene, at, Color(BLAST, 0.8), 0.8 + big, 0.15)
		SpellFx.light_pop(scene, at, BLAST, 2.0 + 2.0 * big, 3.0 + 2.0 * big, 0.2)
		SpellFx.ground_mark(scene, at, 0.8 + big, SpellFx.Mark.CRACKS, Color(0.12, 0.1, 0.08, 0.7), BLAST, 2.5, 0.5)
	queue_free()
