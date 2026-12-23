extends Control
class_name BenchScene
## The drawn blueprint area of a bench station (Gem Bench, Engineering
## Bench, Laboratory): the station's object in the picked materials with the
## slot tiles placed around it. The main slot sits at the bottom centre,
## other roles in a row on top (gold threads lead from them to focus()),
## extras (Damascus, fuel) left, sockets right. Subclasses draw the scene
## and the after-craft effect, which plays from set_ms.

const HEIGHT := 340.0

var main: Control
var top: Array[Control] = []
var extra: Array[Control] = []
var sockets: Array[Control] = []
## Role -> picked material colour (alpha 0 when empty); socket gem colours.
var colors := {}
var socket_colors: Array[Color] = []
## The style being made, for scenes that draw its own shape.
var style: StyleDef
## The armour piece being made (CraftPlan.piece).
var piece := -1
## StyleOutline.lit_for: the pairing to light.
var lit := {}
## Rarity colour and 0..1 shine (score fraction).
var shine_color := Color.WHITE
var shine := 0.0
## msec of the last craft (0 = none) and whether it held.
var set_ms := 0
var set_ok := true
## Shown instead of the object when the station has nothing to make.
var empty_text := ""

## After-craft effects draw above the slots on this overlay.
var _fx := Control.new()

func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)

func _ready() -> void:
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.draw.connect(_draw_set)
	add_child(_fx)
	_layout()

func _process(_delta: float) -> void:
	queue_redraw()
	_fx.queue_redraw()

func color_of(role: StringName) -> Color:
	return colors.get(role, Color(0, 0, 0, 0))

## The picked colour of a role, or the fallback when it's empty.
func color_or(role: StringName, fallback: Color) -> Color:
	var c := color_of(role)
	return c if c.a > 0.0 else fallback

## Seconds since the last craft (99 when there was none).
func set_age() -> float:
	return (Time.get_ticks_msec() - set_ms) * 0.001 if set_ms != 0 else 99.0

## Where the threads from the top slots lead.
func focus() -> Vector2:
	return Vector2(size.x * 0.5, HEIGHT * 0.45)

func _layout() -> void:
	var cx := size.x * 0.5
	if main:
		main.position = Vector2(cx - main.size.x * 0.5, HEIGHT - main.size.y - 4.0)
	if not top.is_empty():
		var gap := 10.0
		var w := minf(200.0, (size.x - gap * (top.size() - 1)) / top.size())
		var total := w * top.size() + gap * (top.size() - 1)
		for i in top.size():
			top[i].custom_minimum_size.x = w
			top[i].size = Vector2(w, top[i].size.y)
			top[i].position = Vector2(cx - total * 0.5 + i * (w + gap), 4.0)
	for i in extra.size():
		extra[i].position = Vector2(0, 92.0 + i * (extra[i].size.y + 6.0))
	for i in sockets.size():
		var s := sockets[i]
		var step := minf(s.size.y + 6.0, (HEIGHT - 92.0 - s.size.y) / maxf(sockets.size() - 1, 1))
		s.position = Vector2(size.x - s.size.x, 92.0 + i * step)

func _draw() -> void:
	_draw_backdrop()
	if empty_text != "":
		var font := AetherStyle.serif_text()
		var w := font.get_string_size(empty_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		AetherStyle.text(self, font, Vector2(size.x * 0.5 - w * 0.5, HEIGHT * 0.4), empty_text, 16, AetherStyle.TEXT_DIM)
		return
	for slot in top:
		var from := slot.position + Vector2(slot.size.x * 0.5, slot.size.y)
		dashed(from, focus() + (from - focus()).normalized() * 30.0, AetherStyle.GOLD_FAINT)
	_draw_scene()

## Drawn behind everything, also when the station is empty.
func _draw_backdrop() -> void:
	pass

## The station's object in the picked materials.
func _draw_scene() -> void:
	pass

## The after-craft effect, on the overlay (draw with _fx.draw_*).
func _draw_set() -> void:
	pass

func dashed(a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(a.distance_to(b) / 8.0)
	for i in range(0, n, 2):
		draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), c, 1.0)
