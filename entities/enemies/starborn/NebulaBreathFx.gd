class_name NebulaBreathFx
extends DragonBreathFx
## The Starborn Demon's breath: a dragon's stream (point(), stop()) made of
## cloud with stars in it, and no smoke.

const NEBULA_SHADER := preload("res://shaders/nebula_breath.gdshader")

static func pour(parent: Node) -> NebulaBreathFx:
	var fx := NebulaBreathFx.new()
	fx._size = 0.8
	parent.add_child(fx)
	fx._build(Starborn.NEBULA)
	return fx

func _build(glow: Color) -> void:
	_jet = _billows(_cloud(0.0), 80, JET_SEC, Vector2(1.3, 2.2), 0.18, 9.0)
	_roll = _billows(_cloud(0.3), 60, 0.95, Vector2(2.4, 3.8), 0.5, 20.0)
	_sparks = SpellFx.emitter(self, 70, 0.9)
	_sparks.emitting = false
	_sparks.spread = 18.0
	_sparks.scale_amount_min = 0.03
	_sparks.scale_amount_max = 0.11
	_sparks.gravity = Vector3.UP * 0.6
	_sparks.color_ramp = SpellFx.ramp(Color.WHITE, Color(Starborn.STARLIGHT.lerp(glow, 0.2), 0.9), 0.4)
	_sparks.mesh = SpellFx.glow_quad()

static func _cloud(older: float) -> QuadMesh:
	var mat := ShaderMaterial.new()
	mat.shader = NEBULA_SHADER
	mat.set_shader_parameter("older", older)
	var quad := QuadMesh.new()
	quad.material = mat
	return quad
