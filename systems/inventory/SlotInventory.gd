extends Resource
class_name SlotInventory
## Slot inventory: a width x height board of equal slots, one item per slot.
## Currency and materials are stored by id (StringName) and stack to
## Constants.MAX_STACK per slot. An unlimited inventory (the Hub stash tabs)
## adds rows whenever it runs out of room.

## POUCH: crafting materials only (no monster loot), for the materials pouch.
enum Accepts { ANY, CURRENCY, SLATE, FIGMENT, MATERIAL, POUCH }

class Entry:
	## Item, Slate, or StringName for a stack.
	var content
	var count: int = 1
	var position: Vector2i
	var size: Vector2i = Vector2i.ONE

	func is_currency() -> bool:
		return content is StringName

	func get_rect() -> Rect2i:
		return Rect2i(position, size)

const NO_SPACE := Vector2i(-1, -1)

@export var width: int
@export var height: int
@export var accepts: Accepts = Accepts.ANY
@export var unlimited: bool = false
## Usable slots, counted row by row from the top-left; -1 = every slot. The
## pouch is POUCH_WIDTH wide with its last row partly locked.
@export var capacity: int = -1
## Bag sections (the carried inventory): slot counts, each starting on a new
## row and shutting the rest of its last row. Empty = no sections; a 0 (an
## empty bag slot) takes no rows but keeps its index.
var sections: Array[int] = []
## Optional (a, b) -> bool on stack contents: when set, the board re-lays
## itself in that order (merging stacks) after every change.
var sorter: Callable
var entries: Array[Entry] = []

func _init(p_width: int = Constants.INVENTORY_SIZE.x, p_height: int = Constants.INVENTORY_SIZE.y, p_accepts: Accepts = Accepts.ANY, p_unlimited: bool = false) -> void:
	width = p_width
	height = p_height
	accepts = p_accepts
	unlimited = p_unlimited

static func as_currency_if_consumable(content):
	if content is Item and Constants.CRAFTING_CONSUMABLE_IDS.has(String(content.item_id)):
		return StringName(content.item_id)
	return content

func accepts_content(content) -> bool:
	match accepts:
		Accepts.CURRENCY:
			return content is StringName and not MaterialCatalog.is_material(content) and not MonsterLoot.is_loot(content)
		Accepts.MATERIAL:
			return MaterialCatalog.is_material(content) or MonsterLoot.is_loot(content)
		Accepts.POUCH:
			return MaterialCatalog.is_material(content)
		Accepts.SLATE:
			return content is Slate
		Accepts.FIGMENT:
			return content is FigmentItem
	return content is StringName or content is Item or content is Slate

func can_place(content, pos: Vector2i, ignore: Entry = null) -> bool:
	return accepts_content(content) and _is_free(pos, ignore)

## First free slot, scanning rows from the top-left. An unlimited inventory
## grows a row instead of reporting no space.
func find_space(_size: Vector2i = Vector2i.ONE) -> Vector2i:
	for y in height:
		for x in width:
			if _is_free(Vector2i(x, y)):
				return Vector2i(x, y)
	if unlimited:
		height += 1
		return Vector2i(0, height - 1)
	return NO_SPACE

func slot_count() -> int:
	if not sections.is_empty():
		var total := 0
		for n in sections:
			total += n
		return total
	return width * height if capacity < 0 else mini(capacity, width * height)

## Whether a cell exists and isn't shut (past capacity or a section's end).
func is_usable(pos: Vector2i) -> bool:
	if pos.x < 0 or pos.y < 0 or pos.x >= width or pos.y >= height:
		return false
	if not sections.is_empty():
		var at := section_at(pos.y)
		return at.x >= 0 and at.y * width + pos.x < sections[at.x]
	return capacity < 0 or pos.y * width + pos.x < capacity

## ---- Sections ---------------------------------------------------------------

func rows_for(slots: int) -> int:
	return ceili(float(slots) / width)

## (section index, row inside it) for a board row; (-1, -1) past the end.
func section_at(row: int) -> Vector2i:
	var start := 0
	for i in sections.size():
		var rows := rows_for(sections[i])
		if row < start + rows:
			return Vector2i(i, row - start)
		start += rows
	return Vector2i(-1, -1)

func section_start_row(index: int) -> int:
	var start := 0
	for i in mini(index, sections.size()):
		start += rows_for(sections[i])
	return start

func section_entries(index: int) -> Array[Entry]:
	var result: Array[Entry] = []
	for e in entries:
		if section_at(e.position.y).x == index:
			result.append(e)
	return result

## Re-lays the board for new section sizes. Each entry keeps its place in
## its own section while that still has the slot; the rest move to free
## slots. Returns what found no room as [[content, count], ...].
func set_sections(sizes: Array[int]) -> Array:
	var placed: Array = []
	for e in entries:
		var at := section_at(e.position.y)
		placed.append([e, at.x, at.y * width + e.position.x])
	sections = sizes.duplicate()
	height = section_start_row(sections.size())
	entries.clear()
	var homeless: Array[Entry] = []
	for p in placed:
		var e: Entry = p[0]
		var index: int = p[1]
		var local: int = p[2]
		if index >= 0 and index < sections.size() and local < sections[index]:
			e.position = Vector2i(local % width, section_start_row(index) + floori(float(local) / width))
			entries.append(e)
		else:
			homeless.append(e)
	var leftovers: Array = []
	for e in homeless:
		var left := add(e.content, e.count)
		if left > 0:
			leftovers.append([e.content, left])
	return leftovers

func free_slots() -> int:
	return slot_count() - entries.size()

## Drops content at pos. A stack dropped on a matching stack merges into it;
## overflow goes to new slots. Returns how many couldn't be stored.
func place(content, pos: Vector2i, count: int = 1) -> int:
	content = as_currency_if_consumable(content)
	if not accepts_content(content):
		return count
	# A sorted board picks its own slot.
	if sorter.is_valid():
		return add(content, count)
	if unlimited and pos.y >= height:
		height = pos.y + 1
	if not content is StringName:
		if not _is_free(pos):
			return count
		_new_entry(content, pos, 1)
		return count - 1
	var target := entry_at(pos)
	if target != null:
		if not _same(target.content, content):
			return count
		count = _fill(target, count)
	elif _is_free(pos):
		var amount := mini(count, Constants.MAX_STACK)
		_new_entry(content, pos, amount)
		count -= amount
	else:
		return count
	return _add_new_stacks(content, count)

## Picks content up into the first free slot. Stacks top up existing stacks
## before opening new slots. Returns how many didn't fit.
func add(content, count: int = 1) -> int:
	content = as_currency_if_consumable(content)
	if not accepts_content(content):
		return count
	if not content is StringName:
		var pos := find_space()
		return count if pos == NO_SPACE else place(content, pos)
	for e in _sorted_entries():
		if count == 0:
			break
		if _same(e.content, content):
			count = _fill(e, count)
	count = _add_new_stacks(content, count)
	resort()
	return count

func remove(entry: Entry) -> void:
	entries.erase(entry)
	resort()

func remove_content(content) -> bool:
	for e in entries:
		if not e.is_currency() and _same(e.content, content):
			entries.erase(e)
			return true
	return false

## Moves an entry to another slot. A stack moved onto a matching stack merges
## into it.
func move(entry: Entry, pos: Vector2i) -> bool:
	if not entries.has(entry):
		return false
	if entry.is_currency():
		var target := entry_at(pos)
		if target != null and target != entry:
			if not _same(target.content, entry.content) or target.count >= Constants.MAX_STACK:
				return false
			entry.count = _fill(target, entry.count)
			if entry.count == 0:
				remove(entry)
			return true
	if sorter.is_valid():
		return false
	if unlimited and pos.y >= height and pos.x >= 0 and pos.x < width:
		height = pos.y + 1
	if not _is_free(pos, entry):
		return false
	entry.position = pos
	return true

## Moves an entry into another inventory at pos. Returns false if nothing moved.
func transfer(entry: Entry, to: SlotInventory, pos: Vector2i) -> bool:
	if to == self:
		return move(entry, pos)
	if not entries.has(entry):
		return false
	var leftover := to.place(entry.content, pos, entry.count)
	if leftover == entry.count:
		return false
	entry.count = leftover
	if entry.count == 0:
		remove(entry)
	return true

func entry_at(cell: Vector2i) -> Entry:
	for e in entries:
		if e.position == cell:
			return e
	return null

func has_content(content) -> bool:
	return entries.any(func(e: Entry): return _same(e.content, content))

func get_entries() -> Array[Entry]:
	return entries.duplicate()

func count_of(id: StringName) -> int:
	var total := 0
	for e in entries:
		if e.is_currency() and e.content == id:
			total += e.count
	return total

func remove_currency(id: StringName, amount: int = 1) -> bool:
	if count_of(id) < amount:
		return false
	var stacks := entries.filter(func(e: Entry): return e.is_currency() and e.content == id)
	stacks.sort_custom(func(a: Entry, b: Entry): return a.count < b.count)
	for e: Entry in stacks:
		var taken := mini(amount, e.count)
		e.count -= taken
		amount -= taken
		if e.count == 0:
			entries.erase(e)
		if amount == 0:
			break
	resort()
	return true

## ---- Save data ---------------------------------------------------------

func to_dict() -> Dictionary:
	var data := []
	for e in entries:
		var d := {"x": e.position.x, "y": e.position.y, "count": e.count}
		if e.is_currency():
			d["currency"] = String(e.content)
		elif e.content is Slate:
			d["slate"] = SlateSerializer.to_dict(e.content)
		else:
			d["item"] = ItemSerializer.to_dict(e.content)
		data.append(d)
	return {"width": width, "height": height, "accepts": accepts, "unlimited": unlimited, "capacity": capacity, "sections": sections, "entries": data}

## Enlarges the board (never shrinks it); entries keep their slots.
func grow_to(size: Vector2i) -> void:
	width = maxi(width, size.x)
	height = maxi(height, size.y)

static func from_dict(d: Dictionary) -> SlotInventory:
	var inv := SlotInventory.new(int(d.get("width", Constants.INVENTORY_SIZE.x)), int(d.get("height", Constants.INVENTORY_SIZE.y)),
			int(d.get("accepts", Accepts.ANY)), bool(d.get("unlimited", false)))
	inv.capacity = int(d.get("capacity", -1))
	for n in d.get("sections", []):
		inv.sections.append(int(n))
	for e in d.get("entries", []):
		var content
		if e.has("currency"):
			content = StringName(e["currency"])
		elif e.has("slate"):
			content = SlateSerializer.from_dict(e["slate"])
		else:
			content = ItemSerializer.from_dict(e.get("item", {}))
		if content != null:
			inv.place(content, Vector2i(int(e.get("x", 0)), int(e.get("y", 0))), int(e.get("count", 1)))
	return inv

## Changes the board's size. Entries keep their slot where it still exists,
## the rest move to free slots; returns what found no room as
## [[content, count], ...].
func refit(new_width: int, new_height: int, new_capacity: int = capacity) -> Array:
	var old := entries.duplicate()
	entries.clear()
	width = new_width
	height = new_height
	capacity = new_capacity
	var homeless: Array[Entry] = []
	for e: Entry in old:
		if _is_free(e.position):
			entries.append(e)
		else:
			homeless.append(e)
	var leftovers: Array = []
	for e in homeless:
		var left := add(e.content, e.count)
		if left > 0:
			leftovers.append([e.content, left])
	resort()
	return leftovers

## Compact (GW2's sort button): merges stacks, then packs everything into the
## first usable slots, gear first (weapons, armour, jewellery, by rarity then
## name), then Slates and other items, then stacks by name.
func compact() -> void:
	var totals := {}
	var keys: Array = []
	var things: Array[Entry] = []
	for e in entries:
		if e.is_currency():
			if not totals.has(e.content):
				totals[e.content] = 0
				keys.append(e.content)
			totals[e.content] += e.count
		else:
			things.append(e)
	things.sort_custom(func(a: Entry, b: Entry) -> bool: return _compact_key(a.content) < _compact_key(b.content))
	keys.sort_custom(func(a, b) -> bool: return CurrencyText.name_of(a) < CurrencyText.name_of(b))
	var pool := entries.filter(func(e: Entry) -> bool: return e.is_currency())
	entries.clear()
	var cells: Array[Vector2i] = []
	for y in height:
		for x in width:
			if is_usable(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	var next := 0
	for e in things:
		e.position = cells[next] if next < cells.size() else Vector2i(0, height)
		entries.append(e)
		next += 1
	for key in keys:
		var left: int = totals[key]
		while left > 0:
			var e: Entry = pool.pop_front() if not pool.is_empty() else Entry.new()
			e.content = key
			e.count = mini(left, Constants.MAX_STACK)
			e.position = cells[next] if next < cells.size() else Vector2i(0, height)
			left -= e.count
			entries.append(e)
			next += 1

static func _compact_key(content) -> String:
	if content is Slate:
		return "4 %s" % content.display_name
	var item := content as Item
	if item == null:
		return "9"
	var group := 5
	if item is Weapon:
		group = 0
	elif item.is_equipment():
		group = 2 if item.equip_slot in [Constants.EquipmentSlot.RING, Constants.EquipmentSlot.AMULET, Constants.EquipmentSlot.BELT] else 1
	elif item is InventoryBag:
		group = 3
	return "%d %d %s" % [group, 9 - clampi(int(item.get("rarity")), 0, 9), item.display_name]

## Re-lays a sorted board: stacks of the same content merge, then fill the
## slots row by row in sorter order. Entry objects are reused so the UI
## keeps its blocks.
func resort() -> void:
	if not sorter.is_valid():
		return
	var totals := {}
	var order: Array = []
	var others: Array[Entry] = []
	for e in entries:
		if e.is_currency():
			if not totals.has(e.content):
				totals[e.content] = 0
				order.append(e.content)
			totals[e.content] += e.count
		else:
			others.append(e)
	order.sort_custom(sorter)
	var pool := entries.filter(func(e: Entry) -> bool: return e.is_currency())
	entries.clear()
	var slot := 0
	for key in order:
		var left: int = totals[key]
		while left > 0:
			var e: Entry = pool.pop_front() if not pool.is_empty() else Entry.new()
			e.content = key
			e.count = mini(left, Constants.MAX_STACK)
			e.position = Vector2i(slot % width, floori(float(slot) / width))
			left -= e.count
			entries.append(e)
			slot += 1
	for e in others:
		e.position = Vector2i(slot % width, floori(float(slot) / width))
		entries.append(e)
		slot += 1
	if unlimited:
		height = maxi(Constants.STASH_TAB_SIZE.y, ceili(float(slot) / width) + 1)

## ---- Internals ---------------------------------------------------------

func _is_free(pos: Vector2i, ignore: Entry = null) -> bool:
	if not is_usable(pos):
		return false
	for e in entries:
		if e != ignore and e.position == pos:
			return false
	return true

func _new_entry(content, pos: Vector2i, count: int) -> Entry:
	var e := Entry.new()
	e.content = content
	e.count = count
	e.position = pos
	entries.append(e)
	return e

## Tops up a stack; returns what's left over.
func _fill(stack: Entry, count: int) -> int:
	var moved := mini(count, Constants.MAX_STACK - stack.count)
	stack.count += moved
	return count - moved

func _add_new_stacks(content, count: int) -> int:
	while count > 0:
		var pos := find_space()
		if pos == NO_SPACE:
			break
		var amount := mini(count, Constants.MAX_STACK)
		_new_entry(content, pos, amount)
		count -= amount
	return count

func _sorted_entries() -> Array[Entry]:
	var sorted := entries.duplicate()
	sorted.sort_custom(func(a: Entry, b: Entry): return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	return sorted

static func _same(a, b) -> bool:
	return typeof(a) == typeof(b) and a == b
