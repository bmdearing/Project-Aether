extends BenchView
class_name GemBenchView
## The Gem Bench's own crafting layout: a ring held upright in a jeweller's
## clamp (GemBenchMount) drawn in the picked materials (main = the band,
## secondary = the stone, trim = an inlay), velvet-tray slots (GemBenchSlot),
## the rarity as a row of cut gems (GemBenchGems), and a Set button that
## closes the claws with a sparkle, or fractures the stone on a failure.

const AMETHYST := Color(0.72, 0.52, 1.0)

const WORDS := {
	"Styles": "Designs",
	"%s blueprint": "On the bench: %s",
	"Result": "Finished piece",
	"Failure chance": "Chance to fracture",
	"Craft": "Set",
}

func _word(text: String) -> String:
	return WORDS.get(text, text)

func _new_slot_tile() -> MaterialTile:
	return GemBenchSlot.new()

func _new_score_bar() -> RarityBar:
	return GemBenchGems.new()

func _picker_height() -> float:
	return 190.0

func _accent() -> Color:
	return AMETHYST

func _new_scene() -> BenchScene:
	return GemBenchMount.new()

func _dress_style_button(button: Button) -> void:
	_dress_list(button, Color(0.1, 0.07, 0.13, 0.94), AetherStyle.BRONZE_DARK.lightened(0.3))

func _dress_craft_button(button: Button) -> void:
	_dress_go(button, "◆")
