extends StationSlot
class_name EngineeringSlot
## An Engineering Bench slot: a riveted brass plate with a round porthole
## for the material.

func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 72)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var hover := is_hovered()
	var brass := Color(0.5, 0.38, 0.2)
	draw_rect(rect, brass.darkened(0.35))
	draw_rect(rect.grow(-2.0), Color(0.16, 0.12, 0.08) if not hover else Color(0.2, 0.15, 0.1))
	draw_rect(Rect2(2, 2, size.x - 4, 3), Color(brass.lightened(0.3), 0.5))
	var border := EngineeringView.BRASS if selected else (AetherStyle.GOLD if hover else brass)
	draw_rect(rect.grow(-0.5), border, false, 2.0 if selected else 1.0)
	if featured:
		draw_rect(rect.grow(-3.0), Color(glow_color, 0.4 + 0.4 * pulse()), false, 2.0)
	for p in [Vector2(6, 6), Vector2(size.x - 6, 6), Vector2(6, size.y - 6), Vector2(size.x - 6, size.y - 6)]:
		draw_circle(p, 2.2, brass.lightened(0.25))
	# The porthole: a brass ring with a dark glass face.
	var c := Vector2(38, size.y * 0.5)
	draw_circle(c, 24.0, brass)
	draw_arc(c, 23.0, PI * 1.05, PI * 1.6, 10, brass.lightened(0.5), 2.0)
	for k in 8:
		draw_circle(c + Vector2.from_angle(TAU * k / 8.0) * 21.0, 1.3, brass.darkened(0.4))
	draw_circle(c, 18.0, Color(0.05, 0.06, 0.07))
	if key != &"":
		draw_circle(c, 17.0, Color(MaterialCatalog.color_of(key), 0.16))
		IconArt.draw(self, key, Rect2(c - Vector2(15, 15), Vector2(30, 30)))
	else:
		AetherStyle.diamond(self, c, 6.0, Color(0, 0, 0, 0), AetherStyle.GOLD_DIM)
	draw_arc(c, 16.0, PI * 1.1, PI * 1.45, 8, Color(1, 1, 1, 0.25), 2.0)
	draw_texts(72.0)
	if dimmed:
		draw_rect(rect, Color(0, 0, 0, 0.5))
