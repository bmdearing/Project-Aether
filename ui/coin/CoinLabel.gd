class_name CoinLabel
extends Control
## A money amount with coin icons ("Your coin: 12 (g) 4 (s)"), sized like a
## one-line Label. Call set_amount; `prefix` is plain text in front.

@export var font_size := 16
@export var color := AetherStyle.GOLD
@export var align := HORIZONTAL_ALIGNMENT_LEFT
var font: Font = null
var prefix := ""
var copper := 0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_amount(p_prefix: String, p_copper: int) -> void:
	prefix = p_prefix
	copper = p_copper
	update_minimum_size()
	queue_redraw()

func _font() -> Font:
	return font if font else get_theme_default_font()

func _prefix_width() -> float:
	return 0.0 if prefix == "" else _font().get_string_size(prefix + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

func _get_minimum_size() -> Vector2:
	var f := _font()
	return Vector2(_prefix_width() + Coin.width(f, copper, font_size), maxf(f.get_height(font_size), font_size * 1.15) + 2.0)

func _draw() -> void:
	var f := _font()
	var total := _prefix_width() + Coin.width(f, copper, font_size)
	var x := 0.0
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		x = size.x - total
	elif align == HORIZONTAL_ALIGNMENT_CENTER:
		x = (size.x - total) * 0.5
	var baseline := (size.y - f.get_height(font_size)) * 0.5 + f.get_ascent(font_size)
	if prefix != "":
		AetherStyle.text(self, f, Vector2(x, baseline), prefix, font_size, color)
	Coin.draw(self, f, Vector2(x + _prefix_width(), baseline), copper, font_size, color)
