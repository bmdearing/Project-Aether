class_name PlaceBanner
extends CanvasLayer
## Big centred title shown on entering a region or place: the name, a gold rule
## that grows from the middle, and a small line under it. A first visit is
## larger and stays longer. Banners asked for together, or while one is up, share
## the next one: the highest rank is the title, the rest are lines under it.

const TITLE_COLOR := Color(0.95, 0.92, 0.85)
const FIRST := {"size": 62, "fade_in": 1.1, "hold": 3.6, "fade_out": 1.6}
const AGAIN := {"size": 46, "fade_in": 0.6, "hold": 2.0, "fade_out": 1.0}

## What wins the title when banners are grouped.
enum Rank { REGION, PLACE, NEWS }
## Wait before showing, so banners asked for together arrive as one.
const GATHER := 0.3
const MAX_GROUP := 4
## Extra hold per grouped line, to leave time to read it.
const LINE_HOLD := 0.6

var _root: Control
var _title: Label
var _rule: Control
var _sub: Label
var _others: Label
var _queue: Array[Dictionary] = []
var _tween: Tween
var _grow := 0.0
var showing := false

func _ready() -> void:
	layer = 5  # under menus (AetherStyle.SCREEN_LAYER)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.anchor_left = 0.0
	box.anchor_right = 1.0
	box.anchor_top = 0.24
	box.anchor_bottom = 0.24
	box.add_theme_constant_override("separation", 2)
	_root.add_child(box)
	var spaced := FontVariation.new()
	spaced.base_font = AetherStyle.title()
	spaced.spacing_glyph = 3
	_title = _label(spaced, TITLE_COLOR)
	box.add_child(_title)
	_rule = Control.new()
	_rule.custom_minimum_size = Vector2(0, 6)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule.draw.connect(_draw_rule)
	box.add_child(_rule)
	_sub = _label(AetherStyle.serif_italic(), AetherStyle.GOLD)
	_sub.add_theme_font_size_override("font_size", 24)
	_sub.add_theme_constant_override("shadow_outline_size", 4)
	_sub.add_theme_constant_override("shadow_offset_y", 1)
	box.add_child(_sub)
	_others = _label(AetherStyle.serif_italic(), TITLE_COLOR)
	_others.add_theme_font_size_override("font_size", 22)
	_others.add_theme_constant_override("shadow_outline_size", 4)
	_others.add_theme_constant_override("shadow_offset_y", 1)
	box.add_child(_others)

func _label(font: Font, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 10)
	return l

## Queues a banner. `first` = never seen before: bigger and slower.
func announce(title: String, subtitle := "", first := false, rank := Rank.NEWS) -> void:
	_queue.append({"title": title, "sub": subtitle, "first": first, "rank": rank})
	if _queue.size() > MAX_GROUP:
		_queue.pop_front()
	if not showing:
		showing = true
		_tween = create_tween()
		_tween.tween_interval(GATHER)
		_tween.tween_callback(_next)

## Empties the queue into one banner: the highest rank leads (the newest of
## equals), and the others become lines under it.
func _take_group() -> Dictionary:
	var lead: Dictionary = _queue[0]
	for b in _queue:
		if b.rank >= lead.rank:
			lead = b
	var lines := PackedStringArray()
	var first := false
	for b in _queue:
		first = first or b.first
		if not is_same(b, lead):
			lines.append(b.title if b.sub == "" else "%s  ·  %s" % [b.title, b.sub])
	_queue.clear()
	return {"title": lead.title, "sub": lead.sub, "first": first, "lines": lines}

func _next() -> void:
	if _queue.is_empty():
		showing = false
		return
	showing = true
	var b: Dictionary = _take_group()
	var s: Dictionary = FIRST if b.first else AGAIN
	_title.text = b.title
	_title.add_theme_font_size_override("font_size", int(s.size))
	_sub.text = b.sub
	_sub.visible = b.sub != ""
	_others.text = "\n".join(b.lines)
	_others.visible = not b.lines.is_empty()
	_grow = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 1.0, s.fade_in)
	_tween.parallel().tween_method(_set_grow, 0.0, 1.0, s.fade_in + 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_interval(s.hold - 0.6 + LINE_HOLD * b.lines.size())
	_tween.tween_property(_root, "modulate:a", 0.0, s.fade_out)
	_tween.tween_interval(0.4)
	_tween.tween_callback(_next)

func _set_grow(v: float) -> void:
	_grow = v
	_rule.queue_redraw()

func _draw_rule() -> void:
	var w := _rule.size.x
	var half := minf(w * 0.32, 520.0) * _grow
	var y := _rule.size.y * 0.5
	var c := w * 0.5
	var clear := Color(AetherStyle.GOLD, 0.0)
	_rule.draw_polyline_colors(PackedVector2Array([Vector2(c - half, y), Vector2(c, y), Vector2(c + half, y)]),
		PackedColorArray([clear, AetherStyle.GOLD_BRIGHT, clear]), 2.0, true)
