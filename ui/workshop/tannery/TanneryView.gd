extends BenchView
class_name TanneryView
## The Tannery's armour side: the piece laid out on a cutting table
## (TanneryBench), leather-tag slots (TannerySlot) and a Stitch button.

const TAN := Color(0.86, 0.6, 0.34)

const WORDS := {
	"Styles": "Cuts",
	"%s blueprint": "On the table: %s",
	"Result": "Off the table",
	"Failure chance": "Chance to tear",
	"Craft": "Stitch",
}

func _word(text: String) -> String:
	return WORDS.get(text, text)

func _accent() -> Color:
	return TAN

func _new_scene() -> BenchScene:
	return TanneryBench.new()

func _new_slot_tile() -> MaterialTile:
	return TannerySlot.new()

func _picker_height() -> float:
	return 190.0

func _dress_style_button(button: Button) -> void:
	_dress_list(button, Color(0.17, 0.11, 0.07, 0.95), Color(0.45, 0.3, 0.18), 3)

func _dress_craft_button(button: Button) -> void:
	_dress_go(button, "✂", 3)
