extends Control
class_name EnemyHealthBar
## Plate over a creature. Unhurt it shows just its name (in its rarity
## colour) and Rare affixes; once hurt, a thin dark bar with the red fill and
## "Life (percent)" written inside, the monster level in gold above its
## right end, and status icons. NameplateOptions can show the bar on unhurt
## enemies, keep the name under it, hide parts, and scale the plate. The
## frame is drawn only at the corners (AetherStyle.corner_frame).
## A cyan Ward line runs along the bar's top edge while it has Ward.
## Allies (UndeadAlly) use the same plate with a green fill.
## Each hit's lost slice turns white, holds, then fades and thins away
## (quick hits stack as separate chunks); the bar shatters (BarShatter)
## while the enemy can be riposted. Positioned every frame by PlayerHUD.
## Text uses the heavier serif cut and outlines: the regular cut's thin
## strokes and 1px shadows broke up into grain at this size.

const WIDTH := 136.0
const HEIGHT := 13.0
const BAR_TOP := 14.0
const WARD_HEIGHT := 2.0
const CHUNK_HOLD := 0.14
const CHUNK_FADE := 0.4
const BG := Color(0.02, 0.02, 0.03, 0.72)
const FRAME := Color(0.78, 0.76, 0.72, 0.85)
const FILL := Color(0.7, 0.11, 0.09)
const ALLY_FILL := Color(0.2, 0.58, 0.24)
const LEVEL_COLOR := Color(0.95, 0.78, 0.36)
## Level number by gap to the player: 3+ below green, 3+ above orange, 6+ above red.
const LEVEL_LOW_COLOR := Color(0.4, 0.85, 0.35)
const LEVEL_HIGH_COLOR := Color(1.0, 0.55, 0.15)
const LEVEL_DANGER_COLOR := Color(0.95, 0.2, 0.15)

static func level_color(level: int, player_level: int) -> Color:
	var gap := level - player_level
	if gap >= 6:
		return LEVEL_DANGER_COLOR
	if gap >= 3:
		return LEVEL_HIGH_COLOR
	if gap <= -3:
		return LEVEL_LOW_COLOR
	return LEVEL_COLOR
const VALUE_SIZE := 11
const LEVEL_SIZE := 12
const NAME_SIZE := 15
const AFFIX_SIZE := 13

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
var _show_bar := true
var _layout_key: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, BAR_TOP + HEIGHT)
	size = custom_minimum_size
	_name_label = _label(AetherStyle.serif_text(), NAME_SIZE, BAR_TOP + HEIGHT + 1.0)
	_affix_label = _label(AetherStyle.serif_italic(), AFFIX_SIZE, BAR_TOP + HEIGHT + 18.0)
	_affix_label.add_theme_color_override("font_color", AetherStyle.TEXT)
	_affix_label.visible = false
	_shatter = BarShatter.new()
	_shatter.position = Vector2(0, BAR_TOP)
	_shatter.size = Vector2(WIDTH, HEIGHT)
	add_child(_shatter)
	_icons = StatusIconRow.new()
	_icons.icon_size = 14.0
	_icons.position = Vector2(0, BAR_TOP + HEIGHT + 20.0)
	_icons.size = Vector2(WIDTH, 16.0)
	add_child(_icons)

func _label(font: Font, font_size: int, top: float) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-60.0, top)
	label.size = Vector2(WIDTH + 120.0, font_size + 4.0)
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

## Rare affixes ("Swift  ·  Searing") in small type under the name.
func set_affix_text(text: String) -> void:
	_affix_label.text = text
	_update_layout()

## What shows depends on whether it's hurt and on NameplateOptions; runs
## every frame through set_health(), so option changes apply at once.
func _update_layout() -> void:
	var hurt := _fraction < 0.999
	var show_bar := hurt or NameplateOptions.flag("bar_when_unhurt")
	var show_name := not hurt or NameplateOptions.flag("name_when_hurt")
	var show_affixes := show_name and _affix_label.text != "" and NameplateOptions.flag("show_affixes")
	var show_icons := show_bar and NameplateOptions.flag("show_status_icons")
	var s := float(NameplateOptions.get_value("scale"))
	var key := [show_bar, show_name, show_affixes, show_icons, s, NameplateOptions.flag("show_level"), NameplateOptions.flag("show_life_text")]
	if key == _layout_key:
		return
	_layout_key = key
	_show_bar = show_bar
	_name_label.visible = show_name
	_affix_label.visible = show_affixes
	_icons.visible = show_icons
	_shatter.visible = show_bar
	# Name-only plates sit where the bar would, their bottom on the anchor.
	var name_h := NAME_SIZE + 2.0 if show_name else 0.0
	var affix_h := 17.0 if show_affixes else 0.0
	var top := BAR_TOP + HEIGHT + 1.0 if show_bar else BAR_TOP + HEIGHT - name_h - affix_h
	_name_label.position.y = top
	_affix_label.position.y = top + name_h
	_icons.position.y = top + name_h + affix_h + 2.0
	scale = Vector2(s, s)
	queue_redraw()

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
	_update_layout()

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

## "10 (14.1%)".
static func life_text(current: float, fraction: float) -> String:
	return "%s (%s%%)" % [short_number(current), String.num(fraction * 100.0, 1)]

func _draw() -> void:
	if not _show_bar:
		return
	var bar := Rect2(0, BAR_TOP, WIDTH, HEIGHT)
	draw_rect(bar, BG)
	if _fraction > 0.0:
		var fill := Rect2(bar.position, Vector2(roundf(WIDTH * _fraction), HEIGHT))
		draw_rect(fill, fill_color)
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, HEIGHT * 0.45)), Color(1, 1, 1, 0.07))
	var centre_y := BAR_TOP + HEIGHT / 2.0
	for c in _chunks:
		var k := clampf((float(c["age"]) - CHUNK_HOLD) / CHUNK_FADE, 0.0, 1.0)
		var h := HEIGHT * (1.0 - 0.75 * k)
		var x0: float = WIDTH * c["from"]
		# A white flash, then thinning and fading to nothing.
		draw_rect(Rect2(x0, centre_y - h / 2.0, WIDTH * c["to"] - x0, h), Color(1.0, 1.0, 1.0, 0.85 * (1.0 - k)))
	if _has_ward and _ward_fraction > 0.0:
		draw_rect(Rect2(bar.position, Vector2(WIDTH * _ward_fraction, WARD_HEIGHT)), AetherStyle.WARD)
	AetherStyle.corner_frame(self, bar, FRAME, 0.2, 1.0)
	var font := AetherStyle.numbers()
	if NameplateOptions.flag("show_life_text"):
		var text := life_text(_current, _fraction)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_SIZE).x
		var baseline := BAR_TOP + (HEIGHT + font.get_ascent(VALUE_SIZE) - font.get_descent(VALUE_SIZE)) / 2.0
		AetherStyle.text_outlined(self, font, Vector2((WIDTH - w) / 2.0, baseline), text, VALUE_SIZE, Color(0.97, 0.96, 0.94), 2, Color(0, 0, 0, 0.7))
	if _level > 0 and NameplateOptions.flag("show_level"):
		var level_text := str(_level)
		var lw := font.get_string_size(level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, LEVEL_SIZE).x
		AetherStyle.text_outlined(self, font, Vector2(WIDTH - lw, BAR_TOP - 3.0), level_text, LEVEL_SIZE, level_color(_level, GameState.player_level), 3)
