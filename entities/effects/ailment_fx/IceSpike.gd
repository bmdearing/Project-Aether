extends Node3D
class_name IceSpike
## The ice that locks a Frozen enemy: a ring of crystal spikes thrust up from
## the ground round its legs. thaw() cracks it apart when the Freeze ends;
## shatter() blows the upper spikes off when the enemy dies frozen (no
## damage), leaving the stumps to melt away.

const GROW_SECONDS := 0.14
const ICE := Color(0.62, 0.84, 1.0)
const CORE := Color(0.9, 0.97, 1.0)
const SPIKE_COUNT := Vector2i(7, 10)
const STUMP_SHARE := 0.35
const MELT_SECONDS := 1.6

static var _material: ShaderMaterial
static var _mesh: ArrayMesh

var _spikes: Array[MeshInstance3D] = []

static func spawn(parent: Node, at: Vector3, body_radius: float, body_height: float) -> IceSpike:
	var spike := IceSpike.new()
	parent.add_child(spike)
	spike.global_position = at
	spike._build(body_radius, body_height)
	return spike

## A six-sided crystal: wide base, long point, along +Y.
static func _crystal() -> ArrayMesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	var shoulder := 0.62
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var b0 := Vector3(cos(a0), 0.0, sin(a0))
		var b1 := Vector3(cos(a1), 0.0, sin(a1))
		var s0 := b0 * 0.8 + Vector3.UP * shoulder
		var s1 := b1 * 0.8 + Vector3.UP * shoulder
		var tip := Vector3.UP
		for tri: Array in [[b0, s0, b1], [b1, s0, s1], [s0, tip, s1]]:
			var p0: Vector3 = tri[0]
			var p1: Vector3 = tri[1]
			var p2: Vector3 = tri[2]
			var n := (p1 - p0).cross(p2 - p0).normalized()
			for v: Vector3 in tri:
				st.set_normal(-n)
				st.add_vertex(v)
	_mesh = st.commit()
	return _mesh

static func _ice_material() -> ShaderMaterial:
	if _material == null:
		_material = SpellFx.energy_material(ICE, 0.9, 0.55)
	return _material

func _build(body_radius: float, body_height: float) -> void:
	var count := randi_range(SPIKE_COUNT.x, SPIKE_COUNT.y)
	var reach := clampf(body_radius, 0.3, 1.2)
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = _crystal()
		mi.material_override = _ice_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var a := TAU * i / count + randf_range(-0.25, 0.25)
		var r := reach * randf_range(0.35, 1.0)
		mi.position = Vector3(cos(a) * r, -0.05, sin(a) * r)
		var tall := body_height * randf_range(0.28, 0.62)
		var thick := randf_range(0.09, 0.2) * clampf(body_height / 1.9, 0.6, 2.0)
		# Leaning out from the body, as if burst up around it.
		var lean := Basis(Vector3(-sin(a), 0, cos(a)), randf_range(0.12, 0.45))
		var size := Vector3(thick, tall, thick)
		mi.transform.basis = lean * Basis.from_scale(Vector3(size.x, 0.01, size.z))
		mi.set_meta(&"size", size)
		mi.set_meta(&"lean", lean)
		var tween := mi.create_tween()
		tween.tween_method(func(f: float) -> void:
			if is_instance_valid(mi):
				mi.transform.basis = lean * Basis.from_scale(Vector3(size.x, size.y * f, size.z)), 0.01, 1.0, GROW_SECONDS * randf_range(0.7, 1.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spikes.append(mi)
	SpellFx.burst(get_parent(), global_position + Vector3.UP * 0.2, CORE, 16, Vector2(1.5, 3.0), 0.4, Vector2(0.04, 0.09), 80.0, -6.0)

## The Freeze ends: the ice cracks and falls away.
func thaw() -> void:
	if not is_inside_tree():
		return
	SpellFx.shards(get_parent(), global_position + Vector3.UP * 0.4, ICE, 12, Vector2(1.0, 2.5), Vector2(0.04, 0.1), 0.6, 70.0)
	_melt(MELT_SECONDS * 0.4, 0.0)

## Dying frozen: the tops burst off in shards (no damage), the stumps melt.
func shatter() -> void:
	if not is_inside_tree():
		return
	var at := global_position + Vector3.UP * 0.6
	SpellFx.shards(get_parent(), at, ICE.lightened(0.2), 34, Vector2(3.0, 7.0), Vector2(0.05, 0.16), 0.9, 120.0)
	SpellFx.burst(get_parent(), at, CORE, 24, Vector2(2.0, 5.0), 0.35, Vector2(0.05, 0.12), 180.0, -8.0)
	SpellFx.flash(get_parent(), at, Color(0.8, 0.92, 1.0, 0.8), 1.6, 0.18)
	_melt(MELT_SECONDS, STUMP_SHARE)

## Cuts every spike to `keep` of its height, then sinks them over `seconds`.
func _melt(seconds: float, keep: float) -> void:
	for mi in _spikes:
		if not is_instance_valid(mi):
			continue
		var size: Vector3 = mi.get_meta(&"size")
		var lean: Basis = mi.get_meta(&"lean")
		mi.transform.basis = lean * Basis.from_scale(Vector3(size.x, maxf(size.y * keep, 0.01), size.z))
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 0.6, maxf(seconds, 0.05)).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
	_spikes.clear()
