extends StationSlot
class_name LabSlot
## A Laboratory slot: a labelled glass jar on a dark shelf, the material
## inside it.

func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 72)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var hover := is_hovered()
	draw_rect(rect, Color(0.08, 0.11, 0.09) if not hover else Color(0.1, 0.14, 0.11))
	draw_rect(Rect2(0, size.y - 6, size.x, 6), Color(0.2, 0.16, 0.11))
	var border := LaboratoryView.VERDIGRIS if selected else (AetherStyle.GOLD if hover else Color(0.3, 0.42, 0.34))
	draw_rect(rect.grow(-0.5), border, false, 2.0 if selected else 1.0)
	if featured:
		draw_rect(rect.grow(-3.0), Color(glow_color, 0.4 + 0.4 * pulse()), false, 2.0)
	# The jar: glass body, a tint of the material, a cork lid.
	var jar := Rect2(14, 12, 48, size.y - 20)
	var tint := MaterialCatalog.color_of(key) if key != &"" else Color(0, 0, 0, 0)
	draw_rect(jar, Color(0.75, 0.9, 0.85, 0.1))
	if key != &"":
		draw_rect(Rect2(jar.position.x + 2, jar.position.y + jar.size.y * 0.35, jar.size.x - 4, jar.size.y * 0.65 - 2), Color(tint, 0.22))
		IconArt.draw(self, key, Rect2(jar.get_center() - Vector2(14, 10), Vector2(28, 28)))
	else:
		AetherStyle.diamond(self, jar.get_center() + Vector2(0, 4), 6.0, Color(0, 0, 0, 0), AetherStyle.GOLD_DIM)
	draw_rect(jar, Color(0.85, 0.95, 0.9, 0.4), false, 1.5)
	draw_line(jar.position + Vector2(5, 5), jar.position + Vector2(5, jar.size.y - 8), Color(1, 1, 1, 0.3), 2.0)
	draw_rect(Rect2(jar.position.x + 6, jar.position.y - 6, jar.size.x - 12, 7), Color(0.55, 0.4, 0.24))
	draw_texts(72.0)
	if dimmed:
		draw_rect(rect, Color(0, 0, 0, 0.5))
