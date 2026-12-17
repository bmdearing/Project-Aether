extends BenchView
class_name LaboratoryView
## The Laboratory's own crafting layout: a flask over a burner
## (LabApparatus) drawn in the picked materials, glass-jar slots (LabSlot),
## the rarity as a rack of test tubes (LabTubes), and Brew, which flashes
## the liquid with rising vapour, or boils it over on a failure.

const VERDIGRIS := Color(0.46, 0.9, 0.54)

const WORDS := {
	"Styles": "Formulae",
	"%s blueprint": "On the burner: %s",
	"Result": "Decanted",
	"Failure chance": "Chance to spoil",
	"Craft": "Brew",
}

func _word(text: String) -> String:
	return WORDS.get(text, text)

func _accent() -> Color:
	return VERDIGRIS

func _new_scene() -> BenchScene:
	return LabApparatus.new()

func _new_slot_tile() -> MaterialTile:
	return LabSlot.new()

func _new_score_bar() -> RarityBar:
	return LabTubes.new()

func _picker_height() -> float:
	return 190.0

func _dress_style_button(button: Button) -> void:
	_dress_list(button, Color(0.07, 0.1, 0.08, 0.94), Color(0.3, 0.42, 0.34), 10)

func _dress_craft_button(button: Button) -> void:
	_dress_go(button, "⚗", 10)
