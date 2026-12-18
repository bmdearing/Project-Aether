extends Control
class_name PotionBelt
## Two potion slots beside the Life orb: Healing and Aether Draughts, with
## how many you carry, the key that drinks one, and a sweep while one is
## flowing in. A refused drink ("Still drinking") flashes above the slots.

const SLOT := 46.0
const GAP := 6.0
const POTIONS := [[&"potion_health", "life", "use_health_potion"], [&"potion_mana", "mana", "use_mana_potion"]]

var player: Player
var _font: Font
var _notice := ""
var _notice_left := 0.0

static func belt_size() -> Vector2:
	return Vector2(SLOT * 2.0 + GAP, SLOT + 34.0)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = AetherStyle.numbers()
	if player and player.consumables:
		player.consumables.notice.connect(func(text: String) -> void:
			_notice = text
			_notice_left = 1.6)

func _process(delta: float) -> void:
	_notice_left = maxf(_notice_left - delta, 0.0)
	queue_redraw()

func _draw() -> void:
	var top := size.y - SLOT
	for i in POTIONS.size():
		var id: StringName = POTIONS[i][0]
		var rect := Rect2(i * (SLOT + GAP), top, SLOT, SLOT)
		draw_style_box(AetherStyle.slot_box(AetherStyle.GOLD_DIM), rect)
		var count := GameState.inventory.count_of(id) if GameState.inventory else 0
		var icon_rect := rect.grow(-5.0)
		if count <= 0:
			IconArt.draw(self, id, icon_rect)
			draw_rect(rect.grow(-2.0), Color(0, 0, 0, 0.55))
		else:
			IconArt.draw(self, id, icon_rect)
		var flowing := player.consumables.flowing_left(POTIONS[i][1]) if player and player.consumables else 0.0
		if flowing > 0.0:
			var share := clampf(flowing / float(Consumables.def_of(id)["over"]), 0.0, 1.0)
			draw_rect(Rect2(rect.position + Vector2(0, rect.size.y * (1.0 - share)), Vector2(rect.size.x, rect.size.y * share)), Color(Consumables.color_of(id), 0.25))
		var n := str(count)
		var at := rect.position + Vector2(rect.size.x - 4.0 - n.length() * 8.0, rect.size.y - 4.0)
		draw_string_outline(_font, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.95))
		draw_string(_font, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.95, 0.82) if count > 0 else Color(0.9, 0.4, 0.35))
		var key := GameSettings.key_name(POTIONS[i][2])
		var kat := rect.position + Vector2(4.0, 14.0)
		draw_string_outline(_font, kat, key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.95))
		draw_string(_font, kat, key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AetherStyle.GOLD)
	if _notice_left > 0.0:
		var alpha := clampf(_notice_left / 0.4, 0.0, 1.0)
		var at := Vector2(0.0, top - 10.0)
		draw_string_outline(_font, at, _notice, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, 4, Color(0, 0, 0, 0.9 * alpha))
		draw_string(_font, at, _notice, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.95, 0.55, 0.45, alpha))
