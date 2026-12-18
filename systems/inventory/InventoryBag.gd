extends Item
class_name InventoryBag
## A bag for a bag slot (GameState.bags): its slots join the inventory as a
## section of their own. Sizes follow the crafted rarity ladder
## (Constants.BAG_SIZES). Basic to Epic are bought at the Gear Shop; Arcana
## and up are made at the Tannery (ProcessingRecipes "bag" recipes).

@export var grade: int = 0

func _init() -> void:
	item_type = &"bag"
	is_craftable = false

static func make(p_grade: int) -> InventoryBag:
	var bag := InventoryBag.new()
	bag.grade = clampi(p_grade, 0, Constants.BAG_SIZES.size() - 1)
	bag.item_id = "bag_%d" % bag.grade
	bag.display_name = name_of(bag.grade)
	bag.flavor_text = "Right-click to put it in a free bag slot (or swap it for a smaller bag). Adds %d inventory slots." % slots_of(bag.grade)
	return bag

static func name_of(p_grade: int) -> String:
	return "%s Bag" % RarityText.crafted_name(p_grade)

static func slots_of(p_grade: int) -> int:
	return Constants.BAG_SIZES[clampi(p_grade, 0, Constants.BAG_SIZES.size() - 1)]

func slots() -> int:
	return slots_of(grade)

func display_color() -> Color:
	return Constants.CRAFTED_RARITY_COLOR.get(grade, Color.WHITE)
