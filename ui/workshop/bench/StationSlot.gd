extends MaterialTile
class_name StationSlot
## A bench station's material slot. The main one is featured: its rim pulses
## in the predicted rarity colour, so it redraws every frame.

var featured := false
var glow_color := Color.WHITE

func _ready() -> void:
	set_process(featured)

func _process(_delta: float) -> void:
	queue_redraw()

func pulse() -> float:
	return 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.003)

func is_hovered() -> bool:
	return get_global_rect().has_point(get_global_mouse_position())

## Heading, name and count to the right of the slot's icon, from x.
func draw_texts(x: float, name_color := Color(0, 0, 0, 0)) -> void:
	var tw := size.x - x - 8.0
	var y := 20.0
	if heading != "":
		AetherStyle.text(self, AetherStyle.serif(), Vector2(x, y), heading.to_upper(), 11, AetherStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT, tw)
		y += 18.0
	var font := AetherStyle.serif_text()
	var label := MaterialCatalog.name_of(key) if key != &"" else "Empty"
	var col := name_color if name_color.a > 0.0 else (AetherStyle.readable(MaterialCatalog.color_of(key)) if key != &"" else AetherStyle.TEXT_DIM)
	AetherStyle.text(self, font, Vector2(x, y), _fit(font, label, 15, tw), 15, col, HORIZONTAL_ALIGNMENT_LEFT, tw)
	y += 17.0
	if detail != "":
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(x, y), detail, 13, detail_color, HORIZONTAL_ALIGNMENT_LEFT, tw)
