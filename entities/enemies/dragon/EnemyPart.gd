extends AnimatableBody3D
class_name EnemyPart
## A piece of a big enemy that shots can hit: a neck, a head, a tail. The
## enemy's own capsule stays its body for walking, so a part only stands on
## LAYER, which player projectiles look at (Projectile) and nothing bumps into.

const LAYER := 21

var enemy: Enemy
var radius := 0.5
var _skeleton: Skeleton3D
var _from := -1
var _to := -1
var _length := 1.0

## A capsule from one bone to another.
static func between(owner_enemy: Enemy, skeleton: Skeleton3D, from: String, to: String, thick: float) -> EnemyPart:
	var a := skeleton.find_bone(from)
	var b := skeleton.find_bone(to)
	if a < 0 or b < 0:
		return null
	var p := EnemyPart.new()
	p.name = "Part_" + from
	p.enemy = owner_enemy
	p.radius = thick
	p._skeleton = skeleton
	p._from = a
	p._to = b
	p.sync_to_physics = false
	p.collision_layer = 1 << (LAYER - 1)
	p.collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = thick
	p._length = (skeleton.global_transform.basis * (skeleton.get_bone_global_rest(b).origin - skeleton.get_bone_global_rest(a).origin)).length()
	capsule.height = p._length + thick * 2.0
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	p.add_child(shape)
	owner_enemy.add_child(p)
	p.follow()
	return p

func ends() -> Array[Vector3]:
	var t := _skeleton.global_transform
	return [t * _skeleton.get_bone_global_pose(_from).origin, t * _skeleton.get_bone_global_pose(_to).origin]

func follow() -> void:
	var e := ends()
	var up := e[1] - e[0]
	up = up.normalized() if up.length() > 0.01 else Vector3.UP
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	global_transform = Transform3D(Basis(side, up, side.cross(up)), (e[0] + e[1]) * 0.5)

## The nearest point of the part's middle line.
func nearest(point: Vector3) -> Vector3:
	var e := ends()
	return Geometry3D.get_closest_point_to_segment(point, e[0], e[1])
