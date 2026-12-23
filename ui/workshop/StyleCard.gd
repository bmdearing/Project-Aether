extends Button
class_name StyleCard
## A style on the staged crafting screen's first page: its drawing, name and
## what it makes. A card without a style shows its own text (Fold Damascus).

const SIZE := Vector2(248, 129)
## Stand-in materials for the drawing.
const SAMPLE := {&"main": &"steel", &"secondary": &"hardened_leather", &"liner": &"linen", &"trim": &"copper"}

var shape := {}
var caption := ""
var title := ""
var detail := ""

func _init() -> void:
	custom_minimum_size = SIZE
	toggle_mode = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _draw() -> void:
	var colors := {}
	for role: StringName in SAMPLE:
		colors[role] = MaterialCatalog.color_of(SAMPLE[role])
	var middle := Vector2(size.x * 0.5, 55.0)
	if shape.is_empty():
		# Two metals folded together.
		for i in 6:
			var tint: Color = MaterialCatalog.color_of(&"steel" if i % 2 == 0 else &"copper")
			draw_rect(Rect2(middle + Vector2(-56, -30 + i * 10), Vector2(112, 9)), tint.darkened(0.15))
	else:
		StyleOutline.draw(self, shape, middle, 0.4, colors, [] as Array[Color], AetherStyle.GOLD)
	var width := size.x - 24.0
	AetherStyle.text(self, AetherStyle.serif(), Vector2(12, 19), caption.to_upper(), 11, AetherStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT, width)
	AetherStyle.text(self, AetherStyle.serif_text(), Vector2(12, 104), title, 17, AetherStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, width)
	AetherStyle.text(self, AetherStyle.serif_text(), Vector2(12, 121), detail, 13, AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, width)
