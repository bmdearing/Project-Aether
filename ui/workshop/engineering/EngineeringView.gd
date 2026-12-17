extends BenchView
class_name EngineeringView
## The Engineering Bench's own crafting layout: a clockwork device on a
## drafting table (EngineeringRig) drawn in the picked materials, riveted
## brass slots (EngineeringSlot), the rarity as a pressure gauge
## (EngineeringGauge), and Assemble, which spins the gears up with steam, or
## jams them on a failure.

const BRASS := Color(0.9, 0.72, 0.34)

const WORDS := {
	"Styles": "Schematics",
	"%s blueprint": "On the drafting table: %s",
	"Result": "Assembled",
	"Failure chance": "Chance to jam",
	"Craft": "Assemble",
}

func _word(text: String) -> String:
	return WORDS.get(text, text)

func _accent() -> Color:
	return BRASS

func _new_scene() -> BenchScene:
	return EngineeringRig.new()

func _new_slot_tile() -> MaterialTile:
	return EngineeringSlot.new()

func _new_score_bar() -> RarityBar:
	return EngineeringGauge.new()

func _picker_height() -> float:
	return 190.0

func _dress_style_button(button: Button) -> void:
	_dress_list(button, Color(0.12, 0.1, 0.07, 0.94), Color(0.5, 0.38, 0.2), 2)

func _dress_craft_button(button: Button) -> void:
	_dress_go(button, "⚙", 2)
