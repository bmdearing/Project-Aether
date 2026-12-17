extends Control
class_name StationBackdrop
## A soft painted backdrop behind a station screen: a tinted glow, a dim
## vignette, a large faint silhouette of the station's equipment and a slow
## drift of motes (embers, steam, bubbles, sparkles, dust). Drawn in code.

enum Drift { RISE, FALL, FLOAT, TWINKLE, BUBBLE }

## Station -> look: tint, glow centre (0-1 of the frame), motes.
const LOOKS := {
	&"forge": {"tint": Color(1.0, 0.5, 0.18), "glow": Vector2(0.78, 0.95), "drift": Drift.RISE, "count": 46},
	&"smelter": {"tint": Color(1.0, 0.42, 0.14), "glow": Vector2(0.75, 0.9), "drift": Drift.RISE, "count": 40},
	&"refinery": {"tint": Color(0.42, 0.82, 0.88), "glow": Vector2(0.72, 0.85), "drift": Drift.FLOAT, "count": 18},
	&"tannery": {"tint": Color(0.82, 0.58, 0.34), "glow": Vector2(0.7, 0.7), "drift": Drift.FALL, "count": 30},
	&"loom": {"tint": Color(0.95, 0.88, 0.7), "glow": Vector2(0.72, 0.65), "drift": Drift.FLOAT, "count": 26},
	&"gem_bench": {"tint": Color(0.72, 0.52, 1.0), "glow": Vector2(0.75, 0.8), "drift": Drift.TWINKLE, "count": 34},
	&"engineering_bench": {"tint": Color(0.9, 0.72, 0.34), "glow": Vector2(0.76, 0.75), "drift": Drift.FALL, "count": 20},
	&"laboratory": {"tint": Color(0.46, 0.9, 0.54), "glow": Vector2(0.74, 0.85), "drift": Drift.BUBBLE, "count": 28},
	&"salvage_station": {"tint": Color(0.78, 0.78, 0.74), "glow": Vector2(0.72, 0.9), "drift": Drift.FALL, "count": 30},
	&"extractor": {"tint": Color(0.62, 0.52, 1.0), "glow": Vector2(0.74, 0.6), "drift": Drift.FLOAT, "count": 30},
}

## Silhouette strength, one knob for every motif.
const ALPHA_SCALE := 1.35

## A painted shader scene replaces the drawn motif when one exists.
const SHADER_PATH := "res://ui/workshop/backdrops/%s.gdshader"

var station: StringName = &"forge"
var _painted: ColorRect
var _time := 0.0
var _motes: Array[Vector4] = []  # x, y (0-1), phase, size
var _rng := RandomNumberGenerator.new()
var _glow: GradientTexture2D
var _shade: GradientTexture2D

func _init(p_station: StringName = &"forge") -> void:
	station = p_station
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_rng.seed = hash(station)
	var look := _look()
	for i in int(look.count):
		_motes.append(Vector4(_rng.randf(), _rng.randf(), _rng.randf() * TAU, _rng.randf_range(0.6, 1.4)))
	_glow = _radial(Color(look.tint, 0.32), Color(look.tint, 0.0))
	var path := SHADER_PATH % station
	if ResourceLoader.exists(path):
		var mat := ShaderMaterial.new()
		mat.shader = load(path) as Shader
		_painted = ColorRect.new()
		_painted.material = mat
		_painted.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_painted.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_painted)
		_painted.resized.connect(func() -> void: mat.set_shader_parameter("rect_size", _painted.size))
		set_process(false)
	_shade = _radial(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55))

func _look() -> Dictionary:
	return LOOKS.get(station, LOOKS[&"forge"])

static func _radial(inner: Color, outer: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, inner)
	gradient.set_color(1, outer)
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var drift: Drift = _look().drift
	for i in _motes.size():
		var m := _motes[i]
		match drift:
			Drift.RISE:
				m.y -= delta * 0.05 * m.w
				m.x += sin(_time * 0.8 + m.z) * delta * 0.008
			Drift.BUBBLE:
				m.y -= delta * 0.035 * m.w
				m.x += sin(_time * 2.0 + m.z) * delta * 0.006
			Drift.FALL:
				m.y += delta * 0.012 * m.w
				m.x += sin(_time * 0.4 + m.z) * delta * 0.004
			Drift.FLOAT:
				m.y -= delta * 0.008 * m.w
				m.x += cos(_time * 0.3 + m.z) * delta * 0.006
			Drift.TWINKLE:
				pass
		if m.y < -0.02 or m.y > 1.02:
			m.y = 1.02 if m.y < 0.0 else -0.02
			m.x = _rng.randf()
		_motes[i] = m
	queue_redraw()

func _draw() -> void:
	if _painted:
		return
	var look := _look()
	var tint: Color = look.tint
	var full := Rect2(Vector2.ZERO, size)
	var g: Vector2 = look.glow
	var glow_size := Vector2(size.y * 1.6, size.y * 1.3)
	draw_texture_rect(_glow, Rect2(Vector2(g.x * size.x, g.y * size.y) - glow_size * 0.5, glow_size), false)
	_motif(tint)
	_draw_motes(look, tint)
	draw_texture_rect(_shade, full.grow(size.x * 0.12), false)

# --- silhouettes --------------------------------------------------------------

## The motif box: the lower right of the frame, square-ish.
func _box() -> Rect2:
	var side := size.y * 0.78
	return Rect2(Vector2(size.x - side * 1.12, size.y - side * 0.98), Vector2(side, side))

func _p(a: Array) -> PackedVector2Array:
	var box := _box()
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(box.position + Vector2(a[i], a[i + 1]) * box.size)
	return out

func _fill(a: Array, tint: Color, alpha: float = 0.075) -> void:
	alpha *= ALPHA_SCALE
	var pts := _p(a)
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	draw_colored_polygon(pts, Color(tint, alpha))
	pts.append(pts[0])
	draw_polyline(pts, Color(tint, alpha * 2.2), 2.0, true)

func _stroke(a: Array, tint: Color, width: float, alpha: float = 0.12) -> void:
	alpha *= ALPHA_SCALE
	draw_polyline(_p(a), Color(tint, alpha), width, true)

func _ring(at: Vector2, radius: float, tint: Color, width: float, alpha: float = 0.12) -> void:
	var box := _box()
	draw_arc(box.position + at * box.size, radius * box.size.x, 0.0, TAU, 48, Color(tint, alpha), width, true)

func _dot(at: Vector2, radius: float, tint: Color, alpha: float = 0.075) -> void:
	var box := _box()
	draw_circle(box.position + at * box.size, radius * box.size.x, Color(tint, alpha))

func _motif(tint: Color) -> void:
	match station:
		&"forge":
			# Anvil on its block, a hammer resting against it.
			_fill([0.08, 0.42, 0.78, 0.42, 0.92, 0.36, 0.98, 0.42, 0.86, 0.5, 0.66, 0.54, 0.6, 0.66, 0.72, 0.72, 0.26, 0.72, 0.36, 0.66, 0.32, 0.54, 0.16, 0.5], tint, 0.09)
			_fill([0.3, 0.72, 0.68, 0.72, 0.74, 1.0, 0.24, 1.0], tint, 0.06)
			_fill([0.02, 0.18, 0.2, 0.18, 0.2, 0.3, 0.02, 0.3], tint, 0.08)
			_stroke([0.11, 0.3, 0.2, 0.7], tint, 7.0, 0.1)
		&"smelter":
			# A domed furnace with a glowing mouth and a chimney.
			_fill([0.12, 1.0, 0.12, 0.5, 0.2, 0.32, 0.36, 0.2, 0.5, 0.17, 0.64, 0.2, 0.8, 0.32, 0.88, 0.5, 0.88, 1.0], tint, 0.08)
			_fill([0.42, 0.0, 0.58, 0.0, 0.58, 0.2, 0.42, 0.2], tint, 0.06)
			var mouth := _p([0.34, 0.9, 0.34, 0.66, 0.5, 0.56, 0.66, 0.66, 0.66, 0.9])
			draw_colored_polygon(mouth, Color(tint, 0.16 + 0.05 * sin(_time * 2.2)))
		&"refinery":
			# A still: pot, swan neck, coil and a drip.
			_dot(Vector2(0.3, 0.72), 0.2, tint)
			_fill([0.22, 0.52, 0.38, 0.52, 0.34, 0.4, 0.26, 0.4], tint)
			_stroke([0.3, 0.4, 0.34, 0.22, 0.6, 0.18, 0.74, 0.34], tint, 6.0)
			for i in 4:
				var y := 0.42 + i * 0.09
				_stroke([0.66, y, 0.84, y + 0.04, 0.66, y + 0.08], tint, 5.0)
			_fill([0.62, 0.8, 0.9, 0.8, 0.88, 1.0, 0.64, 1.0], tint, 0.06)
			var drip := fmod(_time * 0.6, 1.0)
			_dot(Vector2(0.76, 0.76 + drip * 0.04), 0.012, tint, 0.3 * (1.0 - drip))
		&"tannery":
			# Two hides stretched on a frame.
			_stroke([0.04, 1.0, 0.04, 0.12, 0.96, 0.12, 0.96, 1.0], tint, 8.0, 0.1)
			for x in [0.27, 0.73]:
				var hx: float = x
				_fill([hx, 0.2, hx + 0.08, 0.24, hx + 0.18, 0.18, hx + 0.16, 0.36, hx + 0.13, 0.52, hx + 0.17, 0.68, hx + 0.2, 0.82, hx + 0.08, 0.76, hx, 0.84, hx - 0.08, 0.76, hx - 0.2, 0.82, hx - 0.17, 0.68, hx - 0.13, 0.52, hx - 0.16, 0.36, hx - 0.18, 0.18, hx - 0.08, 0.24], tint, 0.08)
		&"loom":
			# A loom frame, its warp threads and a half-woven cloth.
			_stroke([0.08, 1.0, 0.08, 0.1, 0.92, 0.1, 0.92, 1.0], tint, 8.0, 0.1)
			_stroke([0.08, 0.2, 0.92, 0.2], tint, 6.0, 0.1)
			for i in 15:
				var x := 0.14 + i * 0.052
				_stroke([x, 0.2, x, 0.78], tint, 1.5, 0.12)
			_fill([0.12, 0.55, 0.88, 0.55, 0.88, 0.78, 0.12, 0.78], tint, 0.07)
			var shuttle := 0.18 + (sin(_time * 0.7) * 0.5 + 0.5) * 0.62
			_fill([shuttle - 0.06, 0.5, shuttle + 0.06, 0.5, shuttle + 0.04, 0.54, shuttle - 0.04, 0.54], tint, 0.16)
		&"gem_bench":
			# A cluster of crystals.
			for c in [[0.5, 0.06, 0.12], [0.3, 0.26, 0.1], [0.72, 0.24, 0.1], [0.16, 0.48, 0.07], [0.86, 0.5, 0.07]]:
				var cx: float = c[0]
				var top: float = c[1]
				var w: float = c[2]
				_fill([cx, top, cx + w, top + w * 1.2, cx + w * 0.8, 1.0, cx - w * 0.8, 1.0, cx - w, top + w * 1.2], tint, 0.08)
				_stroke([cx, top, cx, 1.0], tint, 1.5, 0.1)
		&"engineering_bench":
			# Three meshing cogs that turn slowly.
			_cog(Vector2(0.4, 0.58), 0.3, 12, _time * 0.25, tint)
			_cog(Vector2(0.8, 0.3), 0.18, 8, -_time * 0.42 + 0.2, tint)
			_cog(Vector2(0.84, 0.82), 0.14, 6, -_time * 0.54, tint)
		&"laboratory":
			# Flasks on a shelf.
			_stroke([0.0, 0.98, 1.0, 0.98], tint, 6.0, 0.1)
			_dot(Vector2(0.28, 0.76), 0.2, tint)
			_fill([0.23, 0.56, 0.33, 0.56, 0.33, 0.24, 0.23, 0.24], tint)
			_fill([0.56, 0.96, 0.84, 0.96, 0.74, 0.62, 0.74, 0.4, 0.66, 0.4, 0.66, 0.62], tint)
			_fill([0.88, 0.96, 0.98, 0.96, 0.98, 0.5, 0.88, 0.5], tint, 0.06)
		&"salvage_station":
			# A heap of broken plate and a blade.
			_fill([0.0, 1.0, 0.1, 0.74, 0.3, 0.6, 0.5, 0.66, 0.66, 0.54, 0.86, 0.66, 1.0, 0.82, 1.0, 1.0], tint, 0.08)
			_fill([0.22, 0.6, 0.38, 0.42, 0.48, 0.52, 0.34, 0.68], tint, 0.08)
			_stroke([0.56, 0.62, 0.82, 0.16], tint, 9.0, 0.1)
			_stroke([0.52, 0.5, 0.68, 0.6], tint, 6.0, 0.1)
		&"extractor":
			# Two rings with a thread of light passing between them.
			_ring(Vector2(0.24, 0.6), 0.18, tint, 6.0)
			_ring(Vector2(0.76, 0.6), 0.18, tint, 6.0)
			var t := fmod(_time * 0.35, 1.0)
			var arc := PackedVector2Array()
			for i in 21:
				var u := i / 20.0
				arc.append(Vector2(0.24 + u * 0.52, 0.6 - sin(u * PI) * 0.3))
			var pts: Array = []
			for v in arc:
				pts.append_array([v.x, v.y])
			_stroke(pts, tint, 2.0, 0.1)
			var at := arc[int(t * 20.0)]
			_dot(at, 0.025, tint, 0.35)

func _cog(centre: Vector2, radius: float, teeth: int, angle: float, tint: Color) -> void:
	var pts: Array = []
	var steps := teeth * 4
	for i in steps:
		var a := angle + i * TAU / steps
		var r := radius if (i % 4) in [1, 2] else radius * 0.8
		pts.append_array([centre.x + cos(a) * r, centre.y + sin(a) * r])
	_fill(pts, tint, 0.075)
	_ring(centre, radius * 0.32, tint, 3.0, 0.14)

# --- motes --------------------------------------------------------------------

func _draw_motes(look: Dictionary, tint: Color) -> void:
	var drift: Drift = look.drift
	for m in _motes:
		var at := Vector2(m.x * size.x, m.y * size.y)
		match drift:
			Drift.RISE:
				var heat := clampf(m.y, 0.0, 1.0)
				var c := tint.lerp(Color(1, 0.9, 0.6), 0.4)
				draw_circle(at, 1.8 * m.w, Color(c, 0.75 * heat))
				draw_circle(at, 5.0 * m.w, Color(c, 0.08 * heat))
			Drift.BUBBLE:
				draw_arc(at, 3.5 * m.w, 0.0, TAU, 16, Color(tint, 0.28 * m.y), 1.2, true)
			Drift.FALL:
				draw_circle(at, 1.3 * m.w, Color(tint, 0.22))
			Drift.FLOAT:
				draw_circle(at, 22.0 * m.w, Color(tint, 0.025))
				draw_circle(at, 1.4 * m.w, Color(tint, 0.25))
			Drift.TWINKLE:
				var pulse := maxf(0.0, sin(_time * 1.3 + m.z * 3.0))
				var arm := 6.0 * m.w * pulse
				var c := Color(tint.lerp(Color.WHITE, 0.4), 0.5 * pulse)
				draw_line(at - Vector2(arm, 0), at + Vector2(arm, 0), c, 1.2, true)
				draw_line(at - Vector2(0, arm), at + Vector2(0, arm), c, 1.2, true)
