extends Control
class_name ForgeAnvil
## The Forge's blueprint area: the style's item (StyleOutline) over a drawn
## anvil, its parts coloured by the picked materials, the main slot on the
## anvil's body and the other roles above. The Damascus recipe has no item,
## so its main slot sits on the face instead: a slot left of the main (folds
## above it), the fuel slot in a hearth bottom left, sockets on the right. Glows in the
## predicted rarity's colour; throws sparks (or cracks) after a strike.

## Taller with an item to show; the fold recipe keeps the short anvil.
const HEIGHT := 330.0
const OUTLINE_HEIGHT := 404.0

## The style's StyleOutline shape ({} = none), role and socket colours.
var outline := {}
## StyleOutline.lit_for: the pairing to light.
var lit := {}
var colors := {}
var socket_colors: Array[Color] = []
## The role of each top slot, in order.
var top_roles: Array[StringName] = []

var main: Control
var damascus: Control
var folds: Control
var fuel: Control
## Addition slots, stacked over the hearth.
var additions: Array[Control] = []
var top: Array[Control] = []
var sockets: Array[Control] = []
## Rarity colour of the plan, 0..1 heat (score fraction), fuel lit.
var heat_color := Color(0.9, 0.5, 0.2)
var heat := 0.0
var fuel_lit := false
## msec of the last strike (0 = none) and whether it held.
var strike_ms := 0
var strike_ok := true

## A soft round glow, drawn stretched for halos.
static var _glow: GradientTexture2D

static func glow_texture() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.35))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(0.5, 0.0)
		_glow.width = 128
		_glow.height = 128
	return _glow

## Sparks and cracks draw above the slots on this overlay.
var _fx := Control.new()

func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	set_process(true)

func _ready() -> void:
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.draw.connect(_draw_strike)
	add_child(_fx)
	_layout()

func _process(_delta: float) -> void:
	queue_redraw()
	_fx.queue_redraw()

func _halo(center: Vector2, radius: Vector2, color: Color) -> void:
	draw_texture_rect(glow_texture(), Rect2(center - radius, radius * 2.0), false, color)

func _height() -> float:
	return HEIGHT if outline.is_empty() else OUTLINE_HEIGHT

func _face_y() -> float:
	return _height() - 128.0

## The middle of the item being made, between the top slots and the anvil.
func _work_center() -> Vector2:
	if outline.is_empty():
		return main.position + main.size * 0.5
	return Vector2(size.x * 0.5 - 6.0, 178.0)

func _layout() -> void:
	custom_minimum_size.y = _height()
	var cx := size.x * 0.5
	if main:
		var main_y := _face_y() - main.size.y - 6.0 if outline.is_empty() else _height() - main.size.y - 4.0
		main.position = Vector2(cx - main.size.x * 0.5, main_y)
	if damascus:
		damascus.position = Vector2(0, _face_y() - damascus.size.y - 6.0)
	if folds:
		folds.position = Vector2(0, _face_y() - (damascus.size.y if damascus else 0.0) - folds.size.y - 10.0)
	if not top.is_empty():
		var gap := 10.0
		var w := minf(200.0, (size.x - gap * (top.size() - 1)) / top.size())
		var total := w * top.size() + gap * (top.size() - 1)
		for i in top.size():
			top[i].custom_minimum_size.x = w
			top[i].size = Vector2(w, top[i].size.y)
			top[i].position = Vector2(cx - total * 0.5 + i * (w + gap), 4.0)
	if fuel:
		fuel.position = Vector2(0, _height() - fuel.size.y - 26.0)
	for i in additions.size():
		additions[i].position = Vector2(0, 92.0 + i * (additions[i].size.y + 6.0))
	var start := _face_y() - 78.0
	for i in sockets.size():
		var s := sockets[i]
		var step := minf(s.size.y + 6.0, (_height() - start - s.size.y) / maxf(sockets.size() - 1, 1))
		s.position = Vector2(size.x - s.size.x, start + i * step)

func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var cx := size.x * 0.5
	var fy := _face_y()
	# Hearth glow behind the fuel slot.
	if fuel:
		var hc := fuel.position + Vector2(fuel.size.x * 0.5, fuel.size.y + 12.0)
		var flick := 0.8 + 0.2 * sin(t * 7.0) * sin(t * 3.1)
		_halo(hc, Vector2(190, 110), Color(1.0, 0.42, 0.1, (0.4 if fuel_lit else 0.1) * flick))
		draw_colored_polygon(_mound(hc + Vector2(0, 8), fuel.size.x * 0.52, 16.0), Color(0.045, 0.038, 0.034))
		# The coal bed: a heap of lumps, the lit ones breathing.
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		var half := fuel.size.x * 0.5
		for i in 34:
			var u := rng.randf_range(-1.0, 1.0)
			var lump := Vector2(hc.x + u * half, hc.y + 6.0 - (1.0 - u * u) * 10.0 * rng.randf())
			var r := rng.randf_range(3.0, 6.5)
			draw_circle(lump, r, Color(0.06, 0.05, 0.045))
			var glow := 0.35 + 0.65 * absf(sin(t * rng.randf_range(0.8, 2.0) + i))
			if fuel_lit and rng.randf() < 0.6:
				draw_circle(lump, r * 0.6, Color(1.0, 0.42 + 0.25 * glow, 0.1, 0.75 * glow))
			elif not fuel_lit:
				draw_circle(lump, r * 0.4, Color(0.6, 0.2, 0.06, 0.25 * glow))
	# Feed lines from the top roles down to the main slot.
	if main and outline.is_empty():
		var into := main.position + Vector2(main.size.x * 0.5, 0)
		for slot in top:
			var from := slot.position + Vector2(slot.size.x * 0.5, slot.size.y)
			_dashed(from, into, AetherStyle.GOLD_FAINT)
	# Heat on the work: layered glow behind the main slot.
	if main:
		var mc := _work_center()
		var flash := _strike_flash()
		var pulse := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.002)
		_halo(mc, main.size * 0.95, Color(heat_color, (0.22 + heat * 0.35) * pulse))
		_halo(mc + Vector2(0, main.size.y * 0.5), Vector2(260, 70), Color(ForgeView.EMBER, 0.18 * pulse))
		if flash > 0.0:
			_halo(mc + Vector2(0, main.size.y * 0.5), Vector2(200, 120) * (0.6 + 0.6 * flash), Color(1, 0.92, 0.75, 0.75 * flash))
	_draw_anvil(cx, fy)
	if not outline.is_empty():
		# The other roles feed the parts they make.
		for i in top.size():
			var from := top[i].position + Vector2(top[i].size.x * 0.5, top[i].size.y)
			_dashed(from, _work_center() + StyleOutline.anchor(outline, top_roles[i]), AetherStyle.GOLD_FAINT)
		StyleOutline.draw(self, outline, _work_center(), 1.0, colors, socket_colors, AetherStyle.GOLD)
		StyleOutline.draw_lit(self, outline, _work_center(), 1.0, lit, _work_center() + Vector2(-210, 74))

func _draw_anvil(cx: float, fy: float) -> void:
	var iron := Color(0.1, 0.095, 0.09)
	# The horn curves from its tip back under the face.
	var pts := PackedVector2Array([Vector2(cx - 330, fy + 8)])
	for i in range(1, 7):
		var u := i / 7.0
		pts.append(Vector2(cx - 330 + 80 * u, fy + 8 - 8 * sqrt(u)))
	pts.append_array(PackedVector2Array([
		Vector2(cx - 250, fy), Vector2(cx + 170, fy),
		Vector2(cx + 170, fy + 34), Vector2(cx + 120, fy + 40), Vector2(cx + 70, fy + 52),
		Vector2(cx + 60, fy + 92), Vector2(cx + 120, fy + 108), Vector2(cx + 130, fy + 124),
		Vector2(cx - 130, fy + 124), Vector2(cx - 120, fy + 108), Vector2(cx - 60, fy + 92),
		Vector2(cx - 70, fy + 52), Vector2(cx - 150, fy + 40)]))
	for i in range(0, 8):
		var u := i / 7.0
		pts.append(Vector2(cx - 150 - 180 * u, fy + 40 - 30 * u * u - 2.0 * u))
	# Shadow on the floor, then the body shaded dark toward the feet.
	for k in 4:
		draw_rect(Rect2(cx - 150 - k * 12, fy + 120 + k, 300 + k * 24, 6), Color(0, 0, 0, 0.12))
	var colors := PackedColorArray()
	for p in pts:
		var f := clampf((p.y - fy) / 124.0, 0.0, 1.0)
		colors.append(Color(0.24, 0.23, 0.22).lerp(iron, sqrt(f)).lerp(heat_color.darkened(0.6), 0.12 * (1.0 - f)))
	draw_polygon(pts, colors)
	# The face is a hardened steel plate: a lighter slab along the top.
	var slab := PackedVector2Array([Vector2(cx - 250, fy), Vector2(cx + 170, fy), Vector2(cx + 170, fy + 12), Vector2(cx - 236, fy + 12)])
	draw_polygon(slab, PackedColorArray([Color(0.36, 0.35, 0.33), Color(0.32, 0.31, 0.3), Color(0.17, 0.165, 0.16), Color(0.17, 0.165, 0.16)]))
	# Face highlight, a hot rim where the work sits, shading on the waist.
	draw_line(Vector2(cx - 248, fy + 1), Vector2(cx + 169, fy + 1), Color(0.55, 0.52, 0.48), 2.0)
	draw_line(Vector2(cx - 120, fy + 1), Vector2(cx + 120, fy + 1), Color(heat_color, 0.35 + heat * 0.4), 2.0)
	# A cold rim on the heel side and down the waist.
	draw_line(Vector2(cx + 170, fy + 1), Vector2(cx + 170, fy + 34), Color(0.5, 0.48, 0.45, 0.6), 1.5)
	draw_line(Vector2(cx + 70, fy + 52), Vector2(cx + 60, fy + 92), Color(0.4, 0.38, 0.35, 0.5), 1.5)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.3, 0.27, 0.24), 1.0)
	# Hardy hole and pritchel hole on the heel.
	draw_rect(Rect2(cx + 128, fy + 6, 12, 12), Color(0.02, 0.02, 0.02))
	draw_circle(Vector2(cx + 154, fy + 12), 4.0, Color(0.02, 0.02, 0.02))

func _strike_flash() -> float:
	if strike_ms == 0:
		return 0.0
	return clampf(1.0 - (Time.get_ticks_msec() - strike_ms) / 600.0, 0.0, 1.0)

## Sparks fly from the face after a strike; a failed one cracks the work.
func _draw_strike() -> void:
	if strike_ms == 0 or main == null:
		return
	var age := (Time.get_ticks_msec() - strike_ms) * 0.001
	if age > 1.6:
		return
	var work := Rect2(main.position, main.size)
	if not outline.is_empty():
		work = Rect2(_work_center() - Vector2(130, 45), Vector2(260, 90))
	var origin := Vector2(work.get_center().x, work.end.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = strike_ms
	for i in 40:
		var ang := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var speed := rng.randf_range(160.0, 420.0)
		var life := rng.randf_range(0.5, 1.2)
		if age > life:
			continue
		var v := Vector2(cos(ang), sin(ang)) * speed
		var p := origin + v * age + Vector2(0, 520.0) * age * age * 0.5
		var tail := origin + v * maxf(age - 0.035, 0.0) + Vector2(0, 520.0) * pow(maxf(age - 0.035, 0.0), 2.0) * 0.5
		var fade := 1.0 - age / life
		var c := Color(1.0, 0.75, 0.35, fade) if strike_ok else Color(1.0, 0.45, 0.3, fade)
		_fx.draw_line(tail, p, c, 2.0)
	if not strike_ok and age < 1.4:
		var r := work
		var a := clampf(1.4 - age, 0.0, 1.0)
		var crack := PackedVector2Array()
		for k in 9:
			crack.append(Vector2(r.position.x + r.size.x * (0.15 + k * 0.0875), r.position.y + r.size.y * (0.5 + (0.28 if k % 2 == 0 else -0.24) * (1.0 if k % 4 < 2 else 0.6))))
		_fx.draw_polyline(crack, Color(AetherStyle.DANGER, a), 3.0)
		_fx.draw_polyline(crack, Color(1, 0.85, 0.7, a), 1.0)

## A low heap: a flattened half-ellipse.
func _mound(base: Vector2, half_w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(base + Vector2(-cos(a) * half_w, -sin(a) * h))
	return pts

func _dashed(a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(a.distance_to(b) / 8.0)
	for i in range(0, n, 2):
		draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), c, 1.0)
