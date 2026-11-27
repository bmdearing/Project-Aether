extends Node3D
class_name BossTelegraph
## A ground warning for an enemy area attack: a disc, strip or cone drawn by
## aoe_marker.gdshader. A wave front sweeps out from the origin and reaches
## the outline exactly as `duration` runs out (when the hit lands), filling
## the area behind it; then a short flash and the marker frees itself, or it
## stays as a pulsing hazard marker when `persist` is set (BossBrain frees it).

const FLOOR_LIFT := 0.04
const SHADER := preload("res://shaders/aoe_marker.gdshader")
const FLASH_SECONDS := 0.16
enum Shape { CIRCLE, STRIP, CONE }

var color := Color(1.0, 0.25, 0.15)
var duration := 1.0
var persist := false
var _mesh: MeshInstance3D
var _material: ShaderMaterial
var _elapsed := 0.0
var _opacity := 1.0

## A disc of `radius` metres.
static func circle(parent: Node, at: Vector3, radius: float, time: float, tint: Color) -> BossTelegraph:
	var t := BossTelegraph.new()
	t.color = tint
	t.duration = time
	parent.add_child(t)
	t.global_position = at + Vector3(0, FLOOR_LIFT, 0)
	t._build(Shape.CIRCLE, Vector2(radius * 2.0, radius * 2.0), Vector3.ZERO, radius, radius)
	return t

## A `width` x `length` strip from `from` along `direction`; the wave runs
## from `from` to the far end.
static func line(parent: Node, from: Vector3, direction: Vector3, length: float, width: float, time: float, tint: Color) -> BossTelegraph:
	var t := BossTelegraph.new()
	t.color = tint
	t.duration = time
	parent.add_child(t)
	var flat := Vector3(direction.x, 0, direction.z).normalized()
	t.global_position = from + Vector3(0, FLOOR_LIFT, 0)
	if flat.length() > 0.01:
		t.look_at(t.global_position + flat, Vector3.UP)
	t._build(Shape.STRIP, Vector2(width, length), Vector3(0, 0, -length * 0.5), length, width * 0.5)
	return t

## A cone `length` metres long and `half_deg` either side of `direction`,
## its point at `from`; the wave runs outward from the point.
static func cone(parent: Node, from: Vector3, direction: Vector3, length: float, half_deg: float, time: float, tint: Color) -> BossTelegraph:
	var t := BossTelegraph.new()
	t.color = tint
	t.duration = time
	parent.add_child(t)
	var flat := Vector3(direction.x, 0, direction.z).normalized()
	t.global_position = from + Vector3(0, FLOOR_LIFT, 0)
	if flat.length() > 0.01:
		t.look_at(t.global_position + flat, Vector3.UP)
	var half := deg_to_rad(half_deg)
	var wide := length * (sin(half) if half < PI * 0.5 else 1.0)
	var back := 0.0 if half <= PI * 0.5 else length
	t._build(Shape.CONE, Vector2(wide * 2.0, length + back), Vector3(0, 0, -(length - back) * 0.5), length, half)
	return t

func _build(shape: Shape, size: Vector2, offset: Vector3, size_a: float, size_b: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.center_offset = offset
	# Enough vertices that a big disc still sits on the ground's general height.
	plane.subdivide_width = 0
	plane.subdivide_depth = 0
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("tint", color)
	_material.set_shader_parameter("shape", int(shape))
	_material.set_shader_parameter("size_a", maxf(size_a, 0.01))
	_material.set_shader_parameter("size_b", maxf(size_b, 0.01))
	_mesh = MeshInstance3D.new()
	_mesh.mesh = plane
	_mesh.material_override = _material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)

## Fades the whole marker to `factor` of its usual strength.
func dim(factor: float) -> void:
	_opacity *= factor
	if _material:
		_material.set_shader_parameter("opacity", _opacity)

func _process(delta: float) -> void:
	_elapsed += delta
	var f := clampf(_elapsed / maxf(duration, 0.01), 0.0, 1.0)
	_material.set_shader_parameter("progress", f)
	if f < 1.0:
		return
	var after := _elapsed - duration
	if persist:
		_material.set_shader_parameter("hold", clampf(after / FLASH_SECONDS, 0.0, 1.0))
		_material.set_shader_parameter("flash", maxf(1.0 - after / FLASH_SECONDS, 0.0))
		return
	_material.set_shader_parameter("flash", maxf(1.0 - after / FLASH_SECONDS, 0.0))
	if after >= FLASH_SECONDS:
		queue_free()
