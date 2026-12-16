class_name LanternSlot
extends Button
## Paper doll slot for the hip lantern. Every character carries one for now,
## so the slot always shows it; hovering shows its card (oil, flasks, key).
## Glows warm while the lantern is lit.

const ACCENT := Color(0.95, 0.65, 0.3)

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Hip Lantern"  # non-empty to trigger the tooltip; the card replaces it
	AetherStyle.style_slot_button(self, Color(ACCENT, 0.7))

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if GameState.lantern_lit:
		draw_circle(r.get_center(), minf(r.size.x, r.size.y) * 0.45, Color(1.0, 0.6, 0.25, 0.14))
	# The art fills under half its square's width, so draw it in a square
	# wider than the slot for it to fill the slot.
	var side := minf(r.size.x * 1.9, r.size.y * 0.95)
	IconArt.draw(self, &"lantern", Rect2(r.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)))

func _make_custom_tooltip(_for_text: String) -> Object:
	var card: ItemCard = ItemSlotButton.new_item_card()
	card.display_lantern()
	return card
