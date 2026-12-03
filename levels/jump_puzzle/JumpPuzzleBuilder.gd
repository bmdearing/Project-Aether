extends RefCounted
class_name JumpPuzzleBuilder
## Groundwork for jumping puzzles (Covenant trials, secrets): a chain of
## platforms from a start to a goal, every hop sized from JumpReach so it can
## be made. Difficulty 0-1 shrinks the platforms, widens the gaps toward the
## limit, raises the climb and allows sprint-only hops. Pieces are plain
## StaticBody3D boxes; callers dress them. Returns the goal position.

const RUN_SPEED := 6.0      # Player.move_speed
const SPRINT_SPEED := 9.0   # Player.sprint_speed
const PLATFORM_SIZE := Vector2(3.2, 1.3)  # easy, hard (square side)
const PLATFORM_THICKNESS := 0.5
## Share of the computed max gap a hop may use: easy, hard.
const GAP_USE := Vector2(0.35, 0.8)
## Height change per hop: easy, hard (upward share of the apex).
const RISE_USE := Vector2(0.2, 0.7)

var platforms: Array[StaticBody3D] = []
var hops: Array[Dictionary] = []  # {"gap", "rise", "limit"} per hop, for tests

## Lays `count` hops from `start` heading along `heading` (radians), turning
## a little each hop. `material` is optional.
func build(parent: Node3D, start: Vector3, heading: float, count: int, difficulty: float, rng: RandomNumberGenerator, material: Material = null) -> Vector3:
	var d := clampf(difficulty, 0.0, 1.0)
	var pos := start
	var size := lerpf(PLATFORM_SIZE.x, PLATFORM_SIZE.y, d)
	_platform(parent, pos, size * 1.4, material)
	for i in count:
		var going_up := rng.randf() < 0.6
		var rise := JumpReach.apex() * lerpf(RISE_USE.x, RISE_USE.y, d) * rng.randf_range(0.5, 1.0)
		if not going_up:
			rise = -rise * 0.8
		var speed := SPRINT_SPEED if d > 0.6 and rng.randf() < d - 0.4 else RUN_SPEED
		var limit := JumpReach.max_gap(rise, speed)
		var gap := limit * lerpf(GAP_USE.x, GAP_USE.y, d) * rng.randf_range(0.8, 1.0)
		heading += rng.randf_range(-0.6, 0.6)
		var next_size := size * rng.randf_range(0.8, 1.2)
		var step := gap + (size + next_size) / 2.0
		pos += Vector3(cos(heading), 0.0, sin(heading)) * step + Vector3.UP * rise
		hops.append({"gap": gap, "rise": rise, "limit": limit, "speed": speed})
		size = next_size
		_platform(parent, pos, size, material)
	return pos + Vector3.UP * PLATFORM_THICKNESS / 2.0

func _platform(parent: Node3D, top_centre: Vector3, side: float, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = top_centre - Vector3.UP * PLATFORM_THICKNESS / 2.0
	parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(side, PLATFORM_THICKNESS, side)
	mesh.mesh = box
	if material:
		mesh.material_override = material
	body.add_child(mesh)
	var shape := BoxShape3D.new()
	shape.size = box.size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	platforms.append(body)
