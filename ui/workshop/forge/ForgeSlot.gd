extends MaterialTile
class_name ForgeSlot
## A Forge blueprint slot: a riveted iron plate with an ingot mould on the
## left; a chosen material sits in the mould as a cast ingot.

## The main slot: larger, its border glowing in the heat colour.
var hot := false
var hot_color := ForgeView.EMBER

func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 72)

func _ready() -> void:
	set_process(hot)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var hover := get_global_rect().has_point(get_global_mouse_position())
	draw_rect(rect, Color(0.085, 0.078, 0.07, 0.95) if not hover else Color(0.13, 0.11, 0.09, 0.97))
	# Bevel: lit top edge, shadowed bottom.
	draw_line(Vector2(1, 1), Vector2(size.x - 1, 1), Color(1, 0.9, 0.75, 0.12), 1.0)
	draw_line(Vector2(1, size.y - 1), Vector2(size.x - 1, size.y - 1), Color(0, 0, 0, 0.6), 1.0)
	var border := ForgeView.EMBER if selected else (AetherStyle.GOLD if hover else AetherStyle.BRONZE_DARK.lightened(0.25))
	draw_rect(rect.grow(-0.5), border, false, 2.0 if selected else 1.0)
	if hot:
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.004)
		draw_rect(rect.grow(-1.5), Color(hot_color, 0.5 + 0.4 * pulse), false, 2.0)
		draw_rect(Rect2(2, size.y - 6, size.x - 4, 4), Color(hot_color, 0.35 * pulse))
	for c in [Vector2(5, 5), Vector2(size.x - 5, 5), Vector2(5, size.y - 5), Vector2(size.x - 5, size.y - 5)]:
		draw_circle(c, 2.0, AetherStyle.BRONZE.darkened(0.35))
		draw_circle(c - Vector2(0.6, 0.6), 0.8, AetherStyle.GOLD_BRIGHT.darkened(0.3))
	# The mould: a trapezoid well, narrow at the top.
	var w := Rect2(10, (size.y - 44.0) * 0.5, 60, 44)
	var mould := PackedVector2Array([w.position + Vector2(7, 0), Vector2(w.end.x - 7, w.position.y), w.end, Vector2(w.position.x, w.end.y)])
	draw_colored_polygon(mould, Color(0.02, 0.018, 0.016))
	if key != &"":
		var tint: Color = MaterialCatalog.color_of(key)
		var ingot := PackedVector2Array([mould[0] + Vector2(2, 3), mould[1] + Vector2(-2, 3), mould[2] + Vector2(-3, -2), mould[3] + Vector2(3, -2)])
		draw_colored_polygon(ingot, tint.darkened(0.45))
		draw_line(ingot[0], ingot[1], tint.lightened(0.35), 2.0)
		IconArt.draw(self, key, Rect2(w.get_center() - Vector2(18, 18), Vector2(36, 36)))
	else:
		AetherStyle.diamond(self, w.get_center(), 7.0, Color(0, 0, 0, 0), AetherStyle.GOLD_DIM)
	draw_polyline(PackedVector2Array([mould[0], mould[1], mould[2], mould[3], mould[0]]), AetherStyle.BRONZE_DARK.lightened(0.2), 1.0)
	var x := 78.0
	var tw := size.x - x - 8.0
	var y := 18.0
	if heading != "":
		AetherStyle.text(self, AetherStyle.serif(), Vector2(x, y), heading.to_upper(), 11, AetherStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT, tw)
		y += 18.0
	var font := AetherStyle.serif_text()
	var name := MaterialCatalog.name_of(key) if key != &"" else "Empty"
	AetherStyle.text(self, font, Vector2(x, y), _fit(font, name, 15, tw), 15, AetherStyle.readable(MaterialCatalog.color_of(key)) if key != &"" else AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, tw)
	y += 17.0
	if detail != "":
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(x, y), detail, 13, detail_color, HORIZONTAL_ALIGNMENT_LEFT, tw)
	if dimmed:
		draw_rect(rect, Color(0, 0, 0, 0.5))
