extends MaterialTile
class_name GemBenchSlot
## A Gem Bench slot: a velvet-lined tray with a gold bezel on the left that
## holds the chosen material.

## The main slot: larger, its rim glowing in the rarity colour.
var featured := false
var glow_color := GemBenchView.AMETHYST

const VELVET := Color(0.13, 0.07, 0.16)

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
	# Gold frame, then the velvet bed with a soft sheen across it.
	draw_rect(rect, Color(0.35, 0.27, 0.13))
	var bed := rect.grow(-3.0)
	draw_rect(bed, VELVET.lightened(0.06) if hover else VELVET)
	for k in 4:
		draw_rect(Rect2(bed.position + Vector2(0, k * 3), Vector2(bed.size.x, 3)), Color(1, 0.9, 1, 0.025 * (4 - k)))
	var border := GemBenchView.AMETHYST if selected else (AetherStyle.GOLD if hover else Color(0.62, 0.5, 0.26))
	draw_rect(rect.grow(-0.5), border, false, 2.0 if selected else 1.0)
	if featured:
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.003)
		draw_rect(rect.grow(-2.0), Color(glow_color, 0.45 + 0.4 * pulse), false, 2.0)
	# The bezel: a gold ring sunk into the velvet.
	var c := Vector2(38, size.y * 0.5)
	draw_circle(c + Vector2(0, 2), 25.0, Color(0, 0, 0, 0.35))
	draw_circle(c, 24.0, Color(0.55, 0.42, 0.18))
	draw_arc(c, 23.0, PI * 1.05, PI * 1.6, 10, Color(1.0, 0.88, 0.55), 2.0)
	draw_circle(c, 19.0, Color(0.04, 0.03, 0.05))
	if key != &"":
		draw_circle(c, 18.0, Color(MaterialCatalog.color_of(key), 0.18))
		IconArt.draw(self, key, Rect2(c - Vector2(15, 15), Vector2(30, 30)))
	else:
		AetherStyle.diamond(self, c, 6.0, Color(0, 0, 0, 0), AetherStyle.GOLD_DIM)
	var x := 72.0
	var tw := size.x - x - 8.0
	var y := 20.0
	if heading != "":
		AetherStyle.text(self, AetherStyle.serif(), Vector2(x, y), heading.to_upper(), 11, AetherStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT, tw)
		y += 18.0
	var font := AetherStyle.serif_text()
	var name := MaterialCatalog.name_of(key) if key != &"" else "Empty"
	AetherStyle.text(self, font, Vector2(x, y), _fit(font, name, 15, tw), 15, MaterialCatalog.color_of(key) if key != &"" else AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, tw)
	y += 17.0
	if detail != "":
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(x, y), detail, 13, detail_color, HORIZONTAL_ALIGNMENT_LEFT, tw)
	if dimmed:
		draw_rect(rect, Color(0, 0, 0, 0.5))
