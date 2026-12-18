extends RefCounted
class_name MaterialSource
## Where a craft draws materials from: the materials pouch, the inventory,
## then the stash tabs. Results go to the pouch first, then the inventory,
## then the stash.

var inventories: Array[SlotInventory] = []

static func player() -> MaterialSource:
	var source := MaterialSource.new()
	if GameState.pouch:
		source.inventories.append(GameState.pouch)
	if GameState.inventory:
		source.inventories.append(GameState.inventory)
	if GameState.stash:
		source.inventories.append_array(GameState.stash.tabs)
	return source

static func of(list: Array[SlotInventory]) -> MaterialSource:
	var source := MaterialSource.new()
	source.inventories = list
	return source

func count(key: StringName) -> int:
	var total := 0
	for inv in inventories:
		total += inv.count_of(key)
	return total

func remove(key: StringName, amount: int) -> bool:
	if amount <= 0:
		return true
	if count(key) < amount:
		return false
	for inv in inventories:
		var take := mini(amount, inv.count_of(key))
		if take > 0:
			inv.remove_currency(key, take)
			amount -= take
		if amount == 0:
			break
	return true

## Adds a stack; returns what didn't fit anywhere.
func add(key: StringName, amount: int) -> int:
	for inv in inventories:
		if amount <= 0:
			break
		if inv.accepts_content(key):
			amount = inv.add(key, amount)
	return amount

## Every material key held, filtered by pred(def) when given.
func material_keys(pred: Callable = Callable()) -> Array[StringName]:
	var result: Array[StringName] = []
	for inv in inventories:
		for e in inv.get_entries():
			if MaterialCatalog.is_material(e.content) and not result.has(e.content):
				if not pred.is_valid() or pred.call(MaterialCatalog.def_of(e.content)):
					result.append(e.content)
	return result
