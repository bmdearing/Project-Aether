class_name SwampAir
extends Node3D
## The air of swamps: mist lying on the ground (ground_mist.gdshader) and marsh lights over
## the pools at night (marsh_light.gdshader). MapAtmosphere drives it from its clock and
## weather (light()). A Figment gets one if its style is in LOOKS; the open world has one
## that follows the player and shows on the same styles' ground (setup_world, follow).

## Ground style -> how much mist lies there and how deep it is (metres).
const LOOKS := {
	"wetland_bayou": {"mist": 1.0, "height": 0.85},
	"wetland_jungle": {"mist": 0.45, "height": 0.6},
}
## Mist at noon, at night, and at dawn and dusk; rain adds to it.
const BY_DAY := 0.4
const BY_NIGHT := 0.75
const BY_DUSK := 1.15
const RAIN_ADDS := 0.35
const NOISE_METRES := 96.0
const MAX_LIGHTS := 60
## MapAtmosphere.WEATHER_LAYER: the minimap leaves it out.
const WEATHER_LAYER := 20
## Open world: pools this near have lights, looked up this often.
const LIGHTS_REACH := 100.0
const LOOK_EVERY := 0.5
const FADE_SECONDS := 4.0

static var _noise: NoiseTexture2D

var mist := MeshInstance3D.new()
var lights := MultiMeshInstance3D.new()
var _mist_mat := ShaderMaterial.new()
var _light_mat := ShaderMaterial.new()
var _look := 1.0          ## the style's own share
var _hour := 0.0          ## what the clock and weather ask for
var _dark := 0.0
var _here := 1.0          ## open world: fades in and out with the ground round you
var _want := 1.0
var _look_in := 0.0
var _flora: WorldFlora
var _world: WorldData
var _anchor := Vector3.ZERO

func _init() -> void:
	name = "SwampAir"
	_mist_mat.shader = preload("res://shaders/ground_mist.gdshader")
	_mist_mat.set_shader_parameter("noise", _noise_sheet())
	# Over water (-2), under rain, spells and everything else see-through.
	_mist_mat.render_priority = -1
	var sheet := QuadMesh.new()
	sheet.material = _mist_mat
	mist.mesh = sheet
	_light_mat.shader = preload("res://shaders/marsh_light.gdshader")
	var quad := QuadMesh.new()
	quad.material = _light_mat
	lights.multimesh = MultiMesh.new()
	lights.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	lights.multimesh.use_custom_data = true
	lights.multimesh.mesh = quad
	for part: GeometryInstance3D in [mist, lights]:
		part.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.layers = 1 << (WEATHER_LAYER - 1)   # not on the minimap
		part.visible = false
		add_child(part)

static func _noise_sheet() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.02
		n.fractal_octaves = 3
		_noise = NoiseTexture2D.new()
		_noise.width = 256
		_noise.height = 256
		_noise.seamless = true
		_noise.generate_mipmaps = true
		_noise.noise = n
	return _noise

## The air of a Figment style, or null where it has none.
static func for_style(style_id: String) -> SwampAir:
	if not LOOKS.has(style_id):
		return null
	var air := SwampAir.new()
	air._look = LOOKS[style_id].mist
	air._mist_mat.set_shader_parameter("height", LOOKS[style_id].height)
	return air

func setup_world(world: WorldData, flora: WorldFlora, grass: Node3D) -> void:
	_world = world
	_flora = flora
	_here = 0.0
	_want = 0.0
	var shares := PackedFloat32Array()
	for i in WorldGround.MAX_LAYERS:
		var id: String = world.layer_styles[i] if i < world.layer_styles.size() else ""
		shares.append(LOOKS[id].mist if LOOKS.has(id) else 0.0)
	_mist_mat.set_shader_parameter("layer_mist", shares)
	_mist_mat.set_shader_parameter("height", 0.85)
	_mist_mat.set_shader_parameter("has_field", true)
	grass.call(&"lend_field", _mist_mat)

## The clock and weather (MapAtmosphere._apply). `sky`: the horizon's colour.
func light(day: float, dusk: float, rain: float, cave: float, to_sun: Vector3, sun: Color, sky: Color) -> void:
	_hour = (lerpf(lerpf(BY_NIGHT, BY_DAY, day), BY_DUSK, dusk) + RAIN_ADDS * rain) * (1.0 - cave)
	_dark = (1.0 - smoothstep(0.05, 0.6, day)) * (1.0 - 0.6 * rain) * (1.0 - cave)
	var grey := sky.lerp(Color(0.72, 0.76, 0.74) * maxf(sky.get_luminance() * 1.5, 0.1), 0.55).srgb_to_linear()
	_mist_mat.set_shader_parameter("mist_color", Vector3(grey.r, grey.g, grey.b))
	var s := sun.srgb_to_linear() * 0.3
	_mist_mat.set_shader_parameter("sun_color", Vector3(s.r, s.g, s.b))
	_mist_mat.set_shader_parameter("to_sun", to_sun)
	_mist_mat.set_shader_parameter("beams", 0.85 * (1.0 - rain))
	_show()

func _show() -> void:
	var amount := _look * _hour * _here
	mist.visible = amount > 0.01
	_mist_mat.set_shader_parameter("amount", amount)
	lights.visible = _dark * _here > 0.01 and lights.multimesh.instance_count > 0
	_light_mat.set_shader_parameter("amount", _dark * _here)

const LIGHTS_EACH := 3

## A few marsh lights round each of these spots (in this node's space, at the water).
func light_pools(spots: Array[Vector3]) -> void:
	var mm := lights.multimesh
	mm.instance_count = mini(spots.size() * LIGHTS_EACH, MAX_LIGHTS)
	for i in mm.instance_count:
		var spot := spots[i / LIGHTS_EACH]
		# Its own number comes from where it is, so it stays itself as the list changes.
		var own := fposmod(sin((spot.x + _anchor.x) * 0.129898 + (spot.z + _anchor.z) * 0.78233 + (i % LIGHTS_EACH) * 1.7) * 4375.5, 1.0)
		var out := Vector3(cos(own * 40.0), 0.0, sin(own * 40.0)) * (1.0 + 2.5 * own)
		mm.set_instance_transform(i, Transform3D(Basis(), spot + out + Vector3.UP * (0.8 + 0.6 * own)))
		mm.set_instance_custom_data(i, Color(own, 0.0, 0.0, 0.0))
	_show()

## Open world, every frame. `offset`: the floating origin.
func follow(abs_p: Vector3, offset: Vector2i, delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_want = 0.0
		for i in 9:
			var at := abs_p + (Vector3.ZERO if i == 0 else Vector3(cos(i * TAU / 8.0), 0.0, sin(i * TAU / 8.0)) * 60.0)
			if LOOKS.has(_world.style_at(at)):
				_want = 1.0
				break
		if _want > 0.0:
			_light_near(abs_p)
	_here = move_toward(_here, _want, delta / FADE_SECONDS)
	_mist_mat.set_shader_parameter("noise_offset", Vector2(fposmod(offset.x, NOISE_METRES), fposmod(offset.y, NOISE_METRES)))
	lights.position = _flora._local(_anchor)
	_show()

func _light_near(abs_p: Vector3) -> void:
	var spots: Array[Vector3] = []
	var near := _flora.pools_near(Vector2(abs_p.x, abs_p.z), LIGHTS_REACH)
	near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return Vector2(a.x - abs_p.x, a.y - abs_p.z).length_squared() < Vector2(b.x - abs_p.x, b.y - abs_p.z).length_squared())
	_anchor = Vector3(roundf(abs_p.x), 0.0, roundf(abs_p.z))
	for p in near:
		spots.append(Vector3(p.x, _world.ground_at(p.x, p.y), p.y) - _anchor)
	light_pools(spots)
