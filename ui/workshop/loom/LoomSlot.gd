extends MaterialTile
class_name LoomSlot
## A Loom blueprint slot: a cloth swatch with a stitched hem and a wooden
## spool on the left, wound with the chosen material's thread.

## The main slot: larger, its hem glowing in the rarity colour.
var featured := false
var glow_color := LoomView.INDIGO
## What sits left of the text: a thread spool, a bead setting (sockets) or
## just the icon (fuel).
enum Mark { SPOOL, BEAD, PLAIN }
var mark := Mark.SPOOL

func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 72)

func _ready() -> void:
	set_process(featured)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var hover := get_global_rect().has_point(get_global_mouse_position())
	draw_rect(rect, Color(0.1, 0.088, 0.07, 0.95) if not hover else Color(0.15, 0.13, 0.1, 0.97))
	# Faint twill across the swatch.
	for x in range(-int(size.y), int(size.x), 6):
		draw_line(Vector2(x, size.y), Vector2(x + size.y, 0), Color(1, 0.95, 0.85, 0.025), 1.0)
	var border := LoomView.INDIGO if selected else (AetherStyle.GOLD if hover else Color(0.42, 0.36, 0.27))
	draw_rect(rect.grow(-0.5), border, false, 2.0 if selected else 1.0)
	if featured:
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.003)
		draw_rect(rect.grow(-1.5), Color(glow_color, 0.45 + 0.4 * pulse), false, 2.0)
	_stitches(rect.grow(-5.0), Color(glow_color, 0.8) if featured else Color(0.6, 0.52, 0.38, 0.55))
	match mark:
		Mark.SPOOL:
			_spool(Rect2(12, (size.y - 48.0) * 0.5, 30, 48))
			if key != &"":
				IconArt.draw(self, key, Rect2(Vector2(46, size.y * 0.5 - 15), Vector2(30, 30)))
		Mark.BEAD:
			var c := Vector2(40, size.y * 0.5)
			draw_arc(c, 22.0, 0.0, TAU, 32, AetherStyle.BRONZE.darkened(0.2), 4.0)
			draw_arc(c, 24.0, PI * 1.1, PI * 1.6, 8, AetherStyle.GOLD_BRIGHT.darkened(0.2), 1.5)
			draw_circle(c, 19.0, Color(0.03, 0.028, 0.025))
			if key != &"":
				IconArt.draw(self, key, Rect2(c - Vector2(16, 16), Vector2(32, 32)))
		Mark.PLAIN:
			if key != &"":
				IconArt.draw(self, key, Rect2(Vector2(22, size.y * 0.5 - 18), Vector2(36, 36)))
			else:
				AetherStyle.diamond(self, Vector2(40, size.y * 0.5), 7.0, Color(0, 0, 0, 0), AetherStyle.GOLD_DIM)
	var x := 82.0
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

## A running stitch just inside the hem.
func _stitches(r: Rect2, c: Color) -> void:
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[i + 1]
		var n := int(a.distance_to(b) / 7.0)
		for k in range(0, n, 2):
			draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), c, 1.0)

## A spool: wooden flanges with thread wound between, empty when unpicked.
func _spool(r: Rect2) -> void:
	var wood := Color(0.42, 0.3, 0.18)
	var core := Rect2(r.position.x + 8, r.position.y + 5, r.size.x - 16, r.size.y - 10)
	draw_rect(core, wood.darkened(0.35))
	if key != &"":
		var tint: Color = MaterialCatalog.color_of(key)
		var wound := Rect2(r.position.x + 2, r.position.y + 6, r.size.x - 4, r.size.y - 12)
		draw_rect(wound, tint.darkened(0.25))
		for k in range(0, int(wound.size.y), 3):
			var y := wound.position.y + k + 1
			draw_line(Vector2(wound.position.x, y), Vector2(wound.end.x, y + 1.5), tint.lightened(0.2 if k % 6 == 0 else 0.0), 1.0)
		draw_line(Vector2(wound.position.x + 3, wound.position.y), Vector2(wound.position.x + 3, wound.end.y), Color(1, 1, 1, 0.18), 2.0)
	for y in [r.position.y, r.end.y - 5]:
		draw_rect(Rect2(r.position.x - 2, y, r.size.x + 4, 5), wood)
		draw_line(Vector2(r.position.x - 2, y), Vector2(r.end.x + 2, y), wood.lightened(0.3), 1.0)
