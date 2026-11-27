extends Control
class_name EnemyHealthBar
## Compact plate over a creature: a thin dark bar with the red fill and
## "Life (percent)" written inside, the monster level in gold above its right
## end, the name in its rarity colour underneath, then Rare affixes and status
## icons. A cyan Ward line runs along the bar's top edge while it has Ward.
## Allies (UndeadAlly) use the same plate with a green fill.
## Each hit's lost slice turns white, holds, then fades and thins away
## (quick hits stack as separate chunks); the bar shatters (BarShatter)
## while the enemy can be riposted. Positioned every frame by PlayerHUD.

const WIDTH := 130.0
const HEIGHT := 11.0
const BAR_TOP := 12.0
const WARD_HEIGHT := 2.0
const CHUNK_HOLD := 0.14
const CHUNK_FADE := 0.4
const BG := Color(0.03, 0.03, 0.04, 0.78)
const FRAME := Color(0.32, 0.32, 0.36, 0.9)
const FILL := Color(0.72, 0.12, 0.1)
const ALLY_FILL := Color(0.22, 0.62, 0.24)
const LEVEL_COLOR := Color(0.92, 0.74, 0.3)

var fill_color := FILL
var _fraction: float = 1.0
var _current := 0.0
## Lost slices still showing: {"from", "to" (bar fractions), "age" (s)}.
var _chunks: Array[Dictionary] = []
var _ward_fraction: float = 0.0
var _has_ward: bool = false
var _level := 0
var _name_label: Label
var _affix_label: Label
var _icons: StatusIconRow
var _shatter: BarShatter

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, BAR_TOP + HEIGHT)
	size = custom_minimum_size
	_name_label = _label(AetherStyle.serif(), 13, BAR_TOP + HEIGHT)
	_affix_label = _label(AetherStyle.serif_italic(), 11, BAR_TOP + HEIGHT + 15.0)
	_affix_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	_affix_label.visible = false
	_shatter = BarShatter.new()
	_shatter.position = Vector2(0, BAR_TOP)
	_shatter.size = Vector2(WIDTH, HEIGHT)
	add_child(_shatter)
	_icons = StatusIconRow.new()
	_icons.icon_size = 13.0
	_icons.position = Vector2(0, BAR_TOP + HEIGHT + 17.0)
	_icons.size = Vector2(WIDTH, 16.0)
	add_child(_icons)

func _label(font: Font, font_size: int, top: float) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-40.0, top - 2.0)
	label.size = Vector2(WIDTH + 80.0, 16.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

## The statuses to show under the name.
func set_status_source(source: StatusEffectComponent) -> void:
	_icons.source = source

## The bar shatters while the enemy can be riposted.
func set_riposte_ready(can_riposte: bool) -> void:
	_shatter.set_broken(can_riposte)

func set_enemy_name(text: String) -> void:
	_name_label.text = text

func set_level(level: int) -> void:
	if level != _level:
		_level = level
		queue_redraw()

## Rare affixes ("Swift  ·  Searing") in small type under the name; the
## status icons step down to make room.
func set_affix_text(text: String) -> void:
	_affix_label.text = text
	_affix_label.visible = text != ""
	_icons.position.y = BAR_TOP + HEIGHT + (31.0 if text != "" else 17.0)

## Elite/Champion/Ascendant names show in blue/yellow/orange.
func set_name_color(color: Color) -> void:
	_name_label.add_theme_color_override("font_color", color)

func set_health(current: float, max_value: float) -> void:
	var new_fraction: float = clamp(current / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
	if new_fraction < _fraction:
		_chunks.append({"from": new_fraction, "to": _fraction, "age": 0.0})
	elif new_fraction > _fraction:
		# Healing covers any chunk under the new fill.
		_chunks = _chunks.filter(func(c: Dictionary) -> bool: return c["from"] >= new_fraction)
	if new_fraction != _fraction or roundf(current) != roundf(_current):
		queue_redraw()
	_fraction = new_fraction
	_current = current
	_shatter.fraction = _fraction

## Ward shows as a thin cyan line along the bar's top edge.
func set_ward(current: float, max_value: float) -> void:
	var has_ward := max_value > 0.0
	var fraction := clampf(current / max_value, 0.0, 1.0) if has_ward else 0.0
	if has_ward != _has_ward or not is_equal_approx(fraction, _ward_fraction):
		_has_ward = has_ward
		_ward_fraction = fraction
		queue_redraw()

func _process(delta: float) -> void:
	if _chunks.is_empty():
		return
	for c in _chunks:
		c["age"] += delta
	_chunks = _chunks.filter(func(c: Dictionary) -> bool: return c["age"] < CHUNK_HOLD + CHUNK_FADE)
	queue_redraw()

## 950, 12.4k, 3.1M.
static func short_number(value: float) -> String:
	var v := absf(value)
	if v >= 1.0e9:
		return "%.1fB" % (value / 1.0e9)
	if v >= 1.0e6:
		return "%.1fM" % (value / 1.0e6)
	if v >= 1.0e4:
		return "%.1fk" % (value / 1.0e3)
	return str(ceili(value))

func _draw() -> void:
	var bar := Rect2(0, BAR_TOP, WIDTH, HEIGHT)
	draw_rect(bar, BG)
	if _fraction > 0.0:
		draw_rect(Rect2(bar.position, Vector2(WIDTH * _fraction, HEIGHT)), fill_color)
		draw_rect(Rect2(bar.position, Vector2(WIDTH * _fraction, 1.0)), fill_color.lightened(0.3))
	var centre_y := BAR_TOP + HEIGHT / 2.0
	for c in _chunks:
		var k := clampf((float(c["age"]) - CHUNK_HOLD) / CHUNK_FADE, 0.0, 1.0)
		var h := HEIGHT * (1.0 - 0.75 * k)
		var x0: float = WIDTH * c["from"]
		# A white flash, then thinning and fading to nothing.
		draw_rect(Rect2(x0, centre_y - h / 2.0, WIDTH * c["to"] - x0, h), Color(1.0, 1.0, 1.0, 1.0 - k))
	if _has_ward and _ward_fraction > 0.0:
		draw_rect(Rect2(bar.position, Vector2(WIDTH * _ward_fraction, WARD_HEIGHT)), AetherStyle.AETHER)
	draw_rect(bar, FRAME, false, 1.0)
	var font := AetherStyle.numbers()
	var text := "%s (%s%%)" % [short_number(_current), String.num(_fraction * 100.0, 1)]
	_text_centred(font, text, Vector2(WIDTH / 2.0, BAR_TOP + HEIGHT - 2.0), 9, Color(0.95, 0.95, 0.95))
	if _level > 0:
		var level_text := str(_level)
		var w := font.get_string_size(level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, Vector2(WIDTH - w + 1.0, BAR_TOP - 2.0), level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0, 0, 0, 0.9))
		draw_string(font, Vector2(WIDTH - w, BAR_TOP - 3.0), level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, LEVEL_COLOR)

func _text_centred(font: Font, text: String, baseline_centre: Vector2, font_size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(baseline_centre.x - w / 2.0, baseline_centre.y)
	draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
