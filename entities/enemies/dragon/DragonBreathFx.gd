extends Node3D
class_name DragonBreathFx
## The look of a dragon's breath: billows poured from the mouth to the
## ground, a bank of them rolling on from there, and sparks. Lightning also
## throws arcs down the stream. Aim it every frame with point(); stop() lets
## what is in the air burn out, then frees it.

const SHADER := preload("res://shaders/dragon_breath.gdshader")
const ARC_GAP := 0.13
const JET_SEC := 0.6

var _size := 1.0
var _element := 0
var _jet: CPUParticles3D
var _roll: CPUParticles3D
var _sparks: CPUParticles3D
var _glow := Color.WHITE
var _arc := 0.0
var _age := 0.0
var _path: Array[Vector3] = []

static func start(parent: Node, element: int, glow: Color, size: float) -> DragonBreathFx:
	var fx := DragonBreathFx.new()
	fx._size = maxf(size, 0.6)
	fx._element = element
	fx._glow = glow
	parent.add_child(fx)
	fx.top_level = true
	fx.global_transform = Transform3D.IDENTITY
	fx._build(glow)
	return fx

func _build(glow: Color) -> void:
	_jet = _billows(_quad(glow, 0.0), 110, JET_SEC, Vector2(1.5, 2.3), 0.22, 5.0)
	_roll = _billows(_quad(glow, 0.32), 80, 0.95, Vector2(2.2, 3.6), 0.5, 17.0)
	_sparks = SpellFx.emitter(self, 60, 0.8)
	_sparks.emitting = false
	_sparks.spread = 14.0
	_sparks.scale_amount_min = 0.05 * _size
	_sparks.scale_amount_max = 0.16 * _size
	_sparks.gravity = Vector3.UP * 3.0
	_sparks.color_ramp = SpellFx.ramp(Color(glow.lightened(0.6), 1.0), Color(glow, 0.9), 0.4)
	_sparks.mesh = SpellFx.glow_quad()

static func _quad(glow: Color, older: float) -> QuadMesh:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("older", older)
	mat.set_shader_parameter("mid", glow)
	mat.set_shader_parameter("hot", glow.lerp(Color(1.0, 0.95, 0.8), 0.62))
	mat.set_shader_parameter("cool", Color.from_hsv(fposmod(glow.h - 0.03, 1.0), minf(glow.s * 1.2, 1.0), 0.34))
	var quad := QuadMesh.new()
	quad.material = mat
	return quad

func _billows(quad: Mesh, amount: int, life: float, scales: Vector2, from: float, spread: float) -> CPUParticles3D:
	var p := SpellFx.emitter(self, amount, life)
	p.emitting = false
	p.mesh = quad
	p.spread = spread
	p.scale_amount_min = scales.x * _size
	p.scale_amount_max = scales.y * _size
	p.scale_amount_curve = SpellFx.curve(from, 1.0)
	return p

## From the mouth to where it strikes the ground, then on to the far end.
func point(mouth: Vector3, strike: Vector3, end: Vector3) -> void:
	_path = [mouth, strike, end]
	_pour(_jet, mouth, strike, 1.15, 1.35)
	_pour(_roll, mouth.lerp(strike, 0.9) + Vector3.UP * 0.5 * _size, end + Vector3.UP * 0.7 * _size, 0.75, 1.15)
	_pour(_sparks, mouth, strike.lerp(end, 0.3), 1.0, 1.7)
	_jet.emitting = true
	_sparks.emitting = true
	_roll.emitting = _age > JET_SEC * 0.7

static func _pour(p: CPUParticles3D, from: Vector3, to: Vector3, slow: float, fast: float) -> void:
	var way := to - from
	p.global_position = from
	p.direction = way.normalized()
	p.initial_velocity_min = way.length() / p.lifetime * slow
	p.initial_velocity_max = way.length() / p.lifetime * fast

func stop() -> void:
	_path.clear()
	for p: CPUParticles3D in [_jet, _roll, _sparks]:
		p.emitting = false
	SpellFx.free_after(self, 1.1)

func _process(delta: float) -> void:
	_age += delta
	if _element != Constants.DamageType.LIGHTNING or _path.is_empty():
		return
	_arc -= delta
	if _arc <= 0.0:
		_arc = ARC_GAP
		var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 2.0 * _size
		LightningArc.spawn(get_parent().get_parent(), _path[0], _path[1].lerp(_path[2], randf()) + side, _glow, 1.6, true, 0)
