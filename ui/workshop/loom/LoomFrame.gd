extends Control
class_name LoomFrame
## The Loom's blueprint area: a drawn loom whose cloth previews the picks
## (main = body of the cloth, secondary = weft stripes, trim = selvedges,
## liner = the hem). The main slot sits on the cloth, the other roles hang
## above as spools threading down to the warp beam, fuel heats a dye pot
## bottom left, sockets run down the right. A weave throws the shuttle; a
## failure snaps warp threads.

const HEIGHT := 340.0
## Side slots (fuel, sockets) are narrower so the loom fits between them.
const SIDE_W := 172.0
const BEAM_Y := 100.0
const FELL_Y := 160.0

var main: Control
var fuel: Control
var top: Array[Control] = []
## The role of each top slot, in order.
var top_roles: Array[StringName] = []
var extra: Array[Control] = []
var sockets: Array[Control] = []
## Role -> picked material colour (alpha 0 when empty).
var colors := {}
## Rarity colour of the plan and 0..1 sheen (score fraction); fuel lit.
var sheen_color := LoomView.INDIGO
var sheen := 0.0
var fuel_lit := false
## msec of the last weave (0 = none) and whether it held.
var weave_ms := 0
var weave_ok := true
## Half the cloth width, fitted to the space between the side slots.
var _half := 200.0

## The shuttle and snapped threads draw above the slots on this overlay.
var _fx := Control.new()

func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)

func _ready() -> void:
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.draw.connect(_draw_weave)
	add_child(_fx)
	_layout()

func _process(_delta: float) -> void:
	queue_redraw()
	_fx.queue_redraw()

func _cloth_bottom() -> float:
	return HEIGHT - 46.0

func _color(role: StringName) -> Color:
	return colors.get(role, Color(0, 0, 0, 0))

func _layout() -> void:
	var cx := size.x * 0.5
	_half = clampf(cx - SIDE_W - 46.0, 140.0, 220.0)
	for side in extra + sockets + ([fuel] if fuel else []):
		side.custom_minimum_size.x = SIDE_W
		side.size = Vector2(SIDE_W, side.size.y)
	if main:
		main.position = Vector2(cx - main.size.x * 0.5, FELL_Y + 34.0)
	if not top.is_empty():
		var gap := 10.0
		var w := minf(200.0, (size.x - gap * (top.size() - 1)) / top.size())
		var total := w * top.size() + gap * (top.size() - 1)
		for i in top.size():
			top[i].custom_minimum_size.x = w
			top[i].size = Vector2(w, top[i].size.y)
			top[i].position = Vector2(cx - total * 0.5 + i * (w + gap), 4.0)
	if fuel:
		fuel.position = Vector2(0, HEIGHT - fuel.size.y - 34.0)
	for i in extra.size():
		extra[i].position = Vector2(0, BEAM_Y + i * (extra[i].size.y + 6.0))
	var start := BEAM_Y - 8.0
	for i in sockets.size():
		var s := sockets[i]
		var step := minf(s.size.y + 6.0, (HEIGHT - start - s.size.y) / maxf(sockets.size() - 1, 1))
		s.position = Vector2(size.x - s.size.x, start + i * step)

func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var cx := size.x * 0.5
	var left := cx - _half
	var right := cx + _half
	var bottom := _cloth_bottom()
	var wood := Color(0.36, 0.25, 0.15)
	if fuel:
		_draw_dye_pot(t)
	# Threads from the hanging spools down to the warp beam.
	for i in top.size():
		var slot := top[i]
		var c := _color(top_roles[i] if i < top_roles.size() else &"")
		var from := slot.position + Vector2(slot.size.x * 0.5, slot.size.y)
		var to := Vector2(lerpf(left + 40, right - 40, (i + 0.5) / top.size()), BEAM_Y)
		var thread := c if c.a > 0.0 else AetherStyle.GOLD_FAINT
		draw_line(from, to, Color(thread, 0.8 if c.a > 0.0 else 0.5), 1.5)
	# Frame posts and the floor shadow.
	for x in [left - 26.0, right + 12.0]:
		draw_rect(Rect2(x, BEAM_Y - 10, 14, HEIGHT - BEAM_Y + 4), wood.darkened(0.25))
		draw_line(Vector2(x + 2, BEAM_Y - 10), Vector2(x + 2, HEIGHT - 6), wood.lightened(0.15), 1.0)
	draw_rect(Rect2(left - 40, HEIGHT - 8, _half * 2 + 80, 5), Color(0, 0, 0, 0.25))
	# Bare warp from the beam down to the fell.
	var warp := Color(0.78, 0.72, 0.6, 0.55)
	for x in range(int(left), int(right) + 1, 6):
		draw_line(Vector2(x, BEAM_Y + 12), Vector2(x, FELL_Y), warp, 1.0)
	# Heddles: the shed opens around the middle of the warp.
	draw_line(Vector2(left - 12, BEAM_Y + 30), Vector2(right + 12, BEAM_Y + 30), wood.darkened(0.1), 3.0)
	_draw_cloth(left, right, bottom, t)
	# Beater (reed) resting at the fell; flashes when a pick is beaten in.
	var beat := _beat()
	var reed_y := FELL_Y - 8.0 + 4.0 * beat
	draw_rect(Rect2(left - 14, reed_y - 6, _half * 2 + 28, 7), wood)
	draw_line(Vector2(left - 14, reed_y - 6), Vector2(right + 14, reed_y - 6), wood.lightened(0.35), 1.0)
	if beat > 0.0:
		draw_line(Vector2(left, FELL_Y + 1), Vector2(right, FELL_Y + 1), Color(sheen_color.lightened(0.4), beat), 3.0)
	# Beams: the warp beam on top, the cloth beam under the cloth.
	_beam(Rect2(left - 34, BEAM_Y, _half * 2 + 68, 14), wood)
	_beam(Rect2(left - 34, bottom, _half * 2 + 68, 18), wood)

## The woven part: plain weave in the main colour, weft stripes of the
## secondary, trim selvedges, a liner hem, and a rarity sheen that drifts.
func _draw_cloth(left: float, right: float, bottom: float, t: float) -> void:
	var base := _color(&"main")
	var body := base if base.a > 0.0 else Color(0.5, 0.46, 0.38, 0.35)
	var stripe := _color(&"secondary")
	var trim := _color(&"trim")
	var liner := _color(&"liner")
	# Plain weave: 4px cells, warp-over cells darker than weft-over ones.
	var row := 0
	for y in range(int(FELL_Y) + 2, int(bottom), 4):
		var c := body
		var r := row % 18
		if stripe.a > 0.0 and (r == 4 or r == 5 or r == 6 or r == 13):
			c = stripe
		draw_rect(Rect2(left, y, right - left, 4), c)
		draw_line(Vector2(left, y + 0.5), Vector2(right, y + 0.5), Color(c.lightened(0.25), c.a * 0.5), 1.0)
		var dark := Color(c.darkened(0.16), c.a)
		for x in range(int(left) + (4 if row % 2 == 1 else 0), int(right) - 3, 8):
			draw_rect(Rect2(x, y, 4, 4), dark)
		row += 1
	if trim.a > 0.0:
		for x in [left, right - 7]:
			draw_rect(Rect2(x, FELL_Y + 2, 7, bottom - FELL_Y - 2), trim.darkened(0.15))
			draw_line(Vector2(x + 3.5, FELL_Y + 2), Vector2(x + 3.5, bottom), trim.lightened(0.3), 1.0)
	if liner.a > 0.0:
		draw_rect(Rect2(left, bottom - 9, right - left, 9), liner.darkened(0.1))
		draw_line(Vector2(left, bottom - 9), Vector2(right, bottom - 9), liner.lightened(0.35), 1.0)
	# Sheen: a soft diagonal band of the rarity colour crossing the cloth.
	var sweep := fmod(t * 0.18, 1.6) - 0.3
	var sx := lerpf(left, right, sweep)
	var a := 0.06 + 0.16 * sheen
	for k in 5:
		var w := 22.0 - k * 4.0
		var poly := PackedVector2Array([Vector2(sx - w, FELL_Y + 2), Vector2(sx + w, FELL_Y + 2), Vector2(sx + w - 50, bottom), Vector2(sx - w - 50, bottom)])
		if sx - w - 50 > left and sx + w < right:
			draw_colored_polygon(poly, Color(sheen_color, a * 0.35))
	if main:
		var mc := main.position + main.size * 0.5
		var pulse := 0.85 + 0.15 * sin(t * 2.0)
		draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(mc - main.size * 0.95, main.size * 1.9), false, Color(sheen_color, (0.2 + sheen * 0.35) * pulse))

## The fuel heats a dye pot; lit, it steams and glows, the dye in the main colour.
func _draw_dye_pot(t: float) -> void:
	var c := Vector2(fuel.position.x + fuel.size.x * 0.5, HEIGHT - 14.0)
	if fuel_lit:
		var flick := 0.8 + 0.2 * sin(t * 6.0) * sin(t * 2.7)
		draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c - Vector2(150, 60), Vector2(300, 120)), false, Color(1.0, 0.5, 0.15, 0.45 * flick))
		for i in 5:
			var ph := fmod(t * 0.35 + i * 0.2, 1.0)
			var p := c + Vector2(-40 + i * 20 + sin(t * 1.3 + i) * 8.0, -12 - ph * 70.0)
			draw_circle(p, 5.0 + ph * 10.0, Color(0.9, 0.88, 0.85, 0.22 * (1.0 - ph)))
	var pot := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pot.append(c + Vector2(-cos(a) * 62.0, sin(a) * 18.0 - 6.0))
	draw_colored_polygon(pot, Color(0.07, 0.065, 0.06))
	var dye := _color(&"main")
	draw_rect(Rect2(c.x - 62, c.y - 9, 124, 4), dye.darkened(0.3) if dye.a > 0.0 else Color(0.15, 0.13, 0.1))
	draw_line(Vector2(c.x - 64, c.y - 9), Vector2(c.x + 64, c.y - 9), Color(0.3, 0.28, 0.25), 2.0)

func _beam(r: Rect2, wood: Color) -> void:
	draw_rect(r, wood)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.35)), wood.lightened(0.18))
	draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), wood.darkened(0.4))
	for x in [r.position.x + 4, r.end.x - 10]:
		draw_rect(Rect2(x, r.position.y - 2, 6, r.size.y + 4), Color(0.22, 0.2, 0.18))

func _age() -> float:
	return (Time.get_ticks_msec() - weave_ms) * 0.001 if weave_ms != 0 else 99.0

## 0..1 for the beater swing just after the shuttle lands.
func _beat() -> float:
	var age := _age() - 0.45
	return clampf(1.0 - absf(age - 0.12) / 0.3, 0.0, 1.0) if age >= 0.0 else 0.0

## The shuttle crosses the shed trailing weft; a failure snaps warp threads.
func _draw_weave() -> void:
	var age := _age()
	if age > 1.8:
		return
	var cx := size.x * 0.5
	var left := cx - _half - 40.0
	var right := cx + _half + 40.0
	var y := FELL_Y - 22.0
	if age < 0.6:
		var u := clampf(age / 0.45, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		var sx := lerpf(left, right, u)
		var weft := _color(&"main")
		_fx.draw_line(Vector2(left, y), Vector2(sx, y), weft.lightened(0.2) if weft.a > 0.0 else Color(0.85, 0.8, 0.7), 2.0)
		var boat := PackedVector2Array([Vector2(sx - 28, y), Vector2(sx - 14, y - 6), Vector2(sx + 14, y - 6), Vector2(sx + 28, y), Vector2(sx + 14, y + 6), Vector2(sx - 14, y + 6)])
		_fx.draw_colored_polygon(boat, Color(0.5, 0.36, 0.2))
		_fx.draw_rect(Rect2(sx - 8, y - 3, 16, 6), Color(0.15, 0.1, 0.06))
		_fx.draw_polyline(boat + PackedVector2Array([boat[0]]), Color(0.75, 0.6, 0.4), 1.0)
		_fx.draw_circle(Vector2(sx + 27, y), 2.0, Color(0.8, 0.8, 0.85))
		_fx.draw_circle(Vector2(sx - 27, y), 2.0, Color(0.8, 0.8, 0.85))
	if not weave_ok and age > 0.3 and age < 1.8:
		var a := clampf((1.8 - age) / 0.6, 0.0, 1.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = weave_ms
		var curl := clampf((age - 0.3) / 0.4, 0.0, 1.0)
		for i in 6:
			var x := cx + rng.randf_range(-_half + 20, _half - 20)
			var snap := rng.randf_range(BEAM_Y + 40, FELL_Y - 10)
			# The cut: a gap with both ends curling away from it.
			_fx.draw_line(Vector2(x, snap - 12), Vector2(x, snap + 12), Color(0.05, 0.04, 0.035, a), 3.0)
			var up := PackedVector2Array([Vector2(x, snap - 12), Vector2(x + 6 * curl, snap - 18 - 6 * curl), Vector2(x + 2 * curl, snap - 26 - 8 * curl)])
			var down := PackedVector2Array([Vector2(x, snap + 12), Vector2(x - 6 * curl, snap + 18 + 6 * curl), Vector2(x - 2 * curl, snap + 24 + 8 * curl)])
			_fx.draw_polyline(up, Color(AetherStyle.DANGER, a), 2.0)
			_fx.draw_polyline(down, Color(AetherStyle.DANGER, a), 2.0)
