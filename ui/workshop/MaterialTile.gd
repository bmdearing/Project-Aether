extends Control
class_name MaterialTile
## One material square in the crafting screen: a style slot on the blueprint
## (heading = the role) or a choice in the material picker. Hover shows the
## material's card; click emits `chosen`.

signal chosen

const SIZE := Vector2(236, 70)

var key: StringName = &""
var heading: String = ""
var heading_color: Color = AetherStyle.GOLD
## Second line: counts ("7 / 12"), share, or "Optional".
var detail: String = ""
var detail_color: Color = AetherStyle.TEXT_DIM
var selected := false
var dimmed := false
var hint: String = ""

func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = " "

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT:
		queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var hover := get_global_rect().has_point(get_global_mouse_position())
	var tint: Color = MaterialCatalog.color_of(key) if key != &"" else AetherStyle.GOLD_DIM
	var bg := AetherStyle.GLASS.lerp(Color(0.16, 0.13, 0.1, 0.95), 0.5 if hover else 0.0)
	draw_rect(rect, bg)
	var border := AetherStyle.GOLD_BRIGHT if selected else (AetherStyle.GOLD if hover else AetherStyle.GOLD_DIM)
	draw_rect(rect.grow(-0.5), border, false, 2.0 if selected else 1.0)
	if selected:
		AetherStyle.corners(self, rect.grow(-2.0), 4.0)
	var icon := Rect2(6, 8, 52, 52)
	if key != &"":
		IconArt.draw(self, key, icon)
	else:
		AetherStyle.diamond(self, icon.get_center(), 9.0, Color(0, 0, 0, 0), AetherStyle.GOLD_DIM)
	var font := AetherStyle.serif_text()
	var x := 64.0
	var w := size.x - x - 4.0
	var y := 18.0
	if heading != "":
		AetherStyle.text(self, AetherStyle.serif(), Vector2(x, y), heading.to_upper(), 11, heading_color, HORIZONTAL_ALIGNMENT_LEFT, w)
		y += 17.0
	var name := MaterialCatalog.name_of(key) if key != &"" else "Empty"
	AetherStyle.text(self, font, Vector2(x, y), _fit(font, name, 14, w), 14, AetherStyle.readable(tint) if key != &"" else AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, w)
	y += 17.0
	if detail != "":
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(x, y), detail, 13, detail_color, HORIZONTAL_ALIGNMENT_LEFT, w)
	if dimmed:
		draw_rect(rect, Color(0, 0, 0, 0.5))

func _fit(font: Font, s: String, px: int, w: float) -> String:
	if AetherStyle.text_width(font, s, px) <= w:
		return s
	while s.length() > 3 and AetherStyle.text_width(font, s + "…", px) > w:
		s = s.substr(0, s.length() - 1)
	return s + "…"

func _make_custom_tooltip(_for_text: String) -> Object:
	if key == &"":
		return null
	var card: ItemCard = ItemSlotButton.new_item_card()
	card.display_currency(key, MaterialSource.player().count(key), hint)
	return card
