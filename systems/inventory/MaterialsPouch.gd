extends RefCounted
class_name MaterialsPouch
## Names, prices and the Gear Shop offer for the materials pouch. The pouch
## itself is GameState.pouch; its grade follows the crafted rarity ladder
## (Basic 6 slots up to Divine 40). Bigger pouches are bought at the Gear
## Shop or tanned at the Tannery (ProcessingRecipes, "pouch" recipes).

static func name_of(grade: int) -> String:
	return "%s Materials Pouch" % RarityText.crafted_name(grade)

static func color_of(grade: int) -> Color:
	return Constants.CRAFTED_RARITY_COLOR.get(grade, Color.WHITE)

static func slots_of(grade: int) -> int:
	return Constants.POUCH_SIZES[clampi(grade, 0, Constants.POUCH_SIZES.size() - 1)]

static func price_of(grade: int) -> int:
	return Constants.POUCH_PRICES[clampi(grade, 0, Constants.POUCH_PRICES.size() - 1)]

## The next grade up, or -1 when the Divine pouch is carried.
static func next_grade() -> int:
	return GameState.pouch_grade + 1 if GameState.pouch_grade < GameState.max_pouch_grade() else -1

## The pouch header: "Grand Materials Pouch (5/8)".
static func title() -> String:
	var pouch := GameState.pouch
	return "%s (%d/%d)" % [name_of(GameState.pouch_grade), pouch.get_entries().size(), pouch.slot_count()]

## The Gear Shop's button for the next pouch; {} once the Divine is carried.
static func shop_action(after: Callable) -> Dictionary:
	var grade := next_grade()
	if grade < 0:
		return {}
	return {"label": "Buy %s (%d slots)" % [name_of(grade), slots_of(grade)], "cost": price_of(grade), "on_action": func() -> void:
		GameState.upgrade_pouch(grade)
		if after.is_valid():
			after.call()}

## ---- Depositing ----------------------------------------------------------------

## Sends every crafting material carried (pouch and bags) to the stash's
## Materials storage. Only in a safe zone (GameState.in_safe_zone). Returns a
## status line.
static func deposit_all() -> String:
	if not GameState.in_safe_zone():
		return "Materials can only be deposited at the Hub or in a settlement."
	var storage := GameState.stash.get_tab(SlotInventory.Accepts.MATERIAL)
	if storage == null:
		return "No Materials storage."
	var moved := 0
	for inv in [GameState.pouch, GameState.inventory]:
		for entry in inv.get_entries():
			if MaterialCatalog.is_material(entry.content):
				moved += entry.count
				storage.add(entry.content, entry.count)
				inv.remove(entry)
	return "Deposited %d material%s." % [moved, "" if moved == 1 else "s"] if moved > 0 else "No materials to deposit."
