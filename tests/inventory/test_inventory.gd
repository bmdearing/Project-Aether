extends Node
## Headless checks for the slot inventory, the Stash and the materials pouch.
## Run: Godot --headless --path . res://tests/inventory/test_inventory.tscn
## Exits 0 when every check passes.

var _checks := 0
var _failures := 0
## Bumped as the last line of each test function, so a script error that
## aborts one midway shows up as a failure.
var _finished := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	_test_slots()
	_test_unlimited()
	_test_stacks()
	_test_special_tabs()
	_test_stash_crafting()
	_test_save_round_trip()
	_test_bags()
	_check(_finished == 7, "every test function ran to the end (%d/7)" % _finished)
	print("inventory tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _weapon(type: String) -> Weapon:
	var w := Weapon.new()
	w.weapon_type = type
	w.display_name = type
	return w

func _test_slots() -> void:
	var inv := SlotInventory.new()
	_check(inv.width == Constants.INVENTORY_SIZE.x and inv.height == Constants.INVENTORY_SIZE.y, "default size from Constants")
	var sword := _weapon("Greatsword")
	_check(inv.place(sword, Vector2i(0, 0)) == 0, "place a greatsword")
	_check(inv.entry_at(Vector2i(0, 0)).content == sword and inv.entry_at(Vector2i(1, 0)) == null and inv.entry_at(Vector2i(0, 1)) == null, "every item takes one slot")
	var ring := Item.new()
	ring.equip_slot = Constants.EquipmentSlot.RING
	_check(inv.place(ring, Vector2i(0, 0)) == 1, "a taken slot is refused")
	_check(not inv.can_place(ring, Vector2i(inv.width, 0)) and not inv.can_place(ring, Vector2i(-1, 0)), "out of bounds refused")
	_check(inv.add(ring) == 0 and inv.entry_at(Vector2i(1, 0)).content == ring, "pickup fills the first free slot")
	var entry := inv.entry_at(Vector2i(1, 0))
	_check(not inv.move(entry, Vector2i(0, 0)), "moving onto another item refused")
	_check(inv.move(entry, Vector2i(5, 3)) and entry.position == Vector2i(5, 3), "move to a free slot")
	_check(inv.remove_content(sword) and not inv.has_content(sword), "remove (drop) an item")
	_check(inv.free_slots() == inv.width * inv.height - 1, "free_slots counts empty slots")
	var full := SlotInventory.new(2, 1)
	_check(full.add(_weapon("A")) == 0 and full.add(_weapon("B")) == 0, "two items fill a 2x1")
	_check(full.add(_weapon("C")) == 1 and full.find_space() == SlotInventory.NO_SPACE, "a full inventory refuses pickup")
	_finished += 1

func _test_unlimited() -> void:
	var general := Stash.new_tab()
	_check(not general.unlimited and general.width == Constants.STASH_TAB_SIZE.x, "general stash tabs have a fixed size")
	var tab := Stash.new_tab(SlotInventory.Accepts.MATERIAL)
	_check(tab.unlimited, "the Materials tab is unlimited")
	var ids: Array[StringName] = [&"iron", &"bone", &"copper"]
	for i in 120:
		tab.add(ids[i % 3], 90)
	_check(tab.count_of(&"iron") == 3600 and tab.height > Constants.STASH_TAB_SIZE.y, "it grows rows past its starting size")
	var stash := Stash.create_default()
	var mats := stash.get_tab(SlotInventory.Accepts.MATERIAL)
	var high := MaterialCatalog.stack_key(&"teeth", 3, &"wolf")
	var low := MaterialCatalog.stack_key(&"teeth", 1, &"wolf")
	for key in [&"iron", high, &"bone", low, &"copper"]:
		mats.add(key, 5)
	var order := mats.get_entries()
	order.sort_custom(func(a, b) -> bool: return a.position.y * 100 + a.position.x < b.position.y * 100 + b.position.x)
	_check(order.map(func(e): return e.content) == [&"bone", &"copper", &"iron", low, high], "Materials tab sorts by name, then grade")
	_finished += 1

func _test_stacks() -> void:
	var inv := SlotInventory.new()
	_check(inv.add(&"tempering", 150) == 0, "pickup 150 orbs")
	var stacks := inv.get_entries().filter(func(e): return e.content == &"tempering")
	_check(stacks.size() == 2 and stacks.any(func(e): return e.count == 100) and stacks.any(func(e): return e.count == 50), "stack caps at 100 and overflows into a new slot")
	_check(inv.add(&"tempering", 60) == 0 and inv.count_of(&"tempering") == 210 and inv.get_entries().size() == 3, "pickup tops up existing stacks first")
	inv.add(&"shard_of_tharsis", 5)
	var stone: SlotInventory.Entry = inv.get_entries().filter(func(e): return e.content == &"shard_of_tharsis")[0]
	var temper: SlotInventory.Entry = inv.get_entries().filter(func(e): return e.content == &"tempering")[0]
	_check(not inv.move(stone, temper.position), "moving onto a different stack refused")
	_check(inv.remove_currency(&"tempering", 10) and inv.count_of(&"tempering") == 200, "remove_currency takes from stacks")
	_check(not inv.remove_currency(&"tempering", 201), "remove_currency refuses more than owned")
	var tiny := SlotInventory.new(2, 1)
	_check(tiny.add(&"maw_fragment_ash", 250) == 50 and tiny.count_of(&"maw_fragment_ash") == 200, "pickup leftover when full")
	_finished += 1

func _test_special_tabs() -> void:
	var stash := Stash.create_default()
	_check(stash.tabs.size() == Constants.STASH_TAB_COUNT + 4, "stash has general + 4 special tabs")
	_check(stash.get_tab(SlotInventory.Accepts.MATERIAL).unlimited and not stash.tabs[0].unlimited, "only the Currency and Materials tabs are unlimited")
	var currency := stash.get_tab(SlotInventory.Accepts.CURRENCY)
	var slates := stash.get_tab(SlotInventory.Accepts.SLATE)
	_check(currency.add(&"maw_fragment_hollow", 3) == 0, "currency tab accepts currency")
	_check(currency.add(_weapon("Dagger")) == 1 and currency.add(Slate.new()) == 1, "currency tab refuses gear and slates")
	_check(slates.add(Slate.new()) == 0 and slates.add(&"tempering") == 1, "slate tab takes slates only")
	var general: SlotInventory = stash.tabs[0]
	_check(general.add(_weapon("Dagger")) == 0 and general.add(&"tempering") == 0 and general.add(Slate.new()) == 0, "general tab accepts anything")
	var carried := SlotInventory.new()
	carried.add(_weapon("Mace"))
	var entry := carried.get_entries()[0]
	_check(not carried.transfer(entry, currency, Vector2i(6, 6)) and carried.has_content(entry.content), "gear can't move to the currency tab")
	_check(carried.transfer(entry, general, Vector2i(6, 6)) and general.has_content(entry.content), "transfer to a general tab")
	_finished += 1

func _test_stash_crafting() -> void:
	var stash := Stash.create_default()
	var item := _weapon("Saber")
	stash.tabs[1].add(item)
	var r := CraftingSystem.temper(item)
	_check(r["success"] and item.quality >= 2 and stash.tabs[1].has_content(item), "tempering works on a stash item")
	_finished += 1

func _test_save_round_trip() -> void:
	var inv := SlotInventory.new()
	var sword := _weapon("Greatsword")
	sword.quality = 7
	inv.place(sword, Vector2i(3, 1))
	inv.add(&"tempering", 130)
	var slate := Slate.new()
	slate.display_name = "Test Slate"
	inv.place(slate, Vector2i(9, 3))
	var copy := SlotInventory.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(copy.get_entries().size() == 4 and copy.count_of(&"tempering") == 130, "round trip keeps entries and counts")
	var copied_sword = copy.entry_at(Vector2i(3, 1)).content
	_check(copied_sword is Weapon and copied_sword.quality == 7, "round trip keeps gear position and state")
	_check(copy.entry_at(Vector2i(9, 3)).content is Slate, "round trip keeps slates")
	var stash := Stash.create_default()
	stash.get_tab(SlotInventory.Accepts.CURRENCY).add(&"maw_fragment_storm", 7)
	var stash_copy := Stash.from_dict(JSON.parse_string(JSON.stringify(stash.to_dict())))
	_check(stash_copy.tabs.size() == stash.tabs.size() and stash_copy.get_tab(SlotInventory.Accepts.CURRENCY).count_of(&"maw_fragment_storm") == 7, "stash round trip keeps tab types and contents")
	var old := SlotInventory.new(12, 12, SlotInventory.Accepts.ANY, true)
	for i in 100:
		old.add(_weapon("Old%d" % i))
	var old_stash := {"tabs": [old.to_dict()]}
	var fitted: SlotInventory = Stash.from_dict(old_stash).tabs[0]
	_check(not fitted.unlimited and fitted.get_entries().size() == 100, "an old growing tab becomes fixed and keeps everything")
	var pouch := GameState.new_pouch(0)
	_check(pouch.add(&"iron", 700) == 100 and pouch.add(&"tempering") == 1, "Basic pouch: 6 stacks of materials, nothing else")
	var saved_grade := GameState.pouch_grade
	var saved_pouch := GameState.pouch
	GameState.pouch_grade = 0
	GameState.pouch = GameState.new_pouch(0)
	GameState.pouch.add(&"iron", 50)
	var bench := SlotInventory.new()
	bench.add(&"rugged_leather", 4)
	bench.add(&"linen", 2)
	var made := ProcessingRecipes.process(&"pouch_1", CraftingProgress.new(), MaterialSource.of([bench]))
	_check(made["ok"] and GameState.pouch_size() == 8 and GameState.pouch.count_of(&"iron") == 50 and bench.count_of(&"rugged_leather") == 0, "tanning a Grand pouch swaps it in, materials kept")
	_check(ProcessingRecipes.error(&"pouch_3", CraftingProgress.new(), MaterialSource.of([bench])) != "", "a pouch two grades up is refused")
	GameState.pouch_grade = saved_grade
	GameState.pouch = saved_pouch
	_finished += 1

func _test_bags() -> void:
	var saved_inv := GameState.inventory
	var saved_bags := GameState.bags
	var saved_pouch := GameState.pouch
	GameState.bags = GameState.empty_bags()
	GameState.inventory = GameState.new_inventory()
	_check(GameState.inventory.slot_count() == Constants.BACKPACK_SIZE, "a new character carries only the Backpack")
	var bag := InventoryBag.make(2)
	GameState.add_to_inventory(bag)
	_check(GameState.equip_bag(bag) == "" and GameState.inventory.slot_count() == Constants.BACKPACK_SIZE + 12 and not GameState.inventory.has_content(bag), "a Rare bag adds 12 slots")
	_check(GameState.inventory.section_start_row(1) == 2, "the bag starts on its own row")
	for i in 25:
		GameState.inventory.add(_weapon("W%d" % i))
	_check(GameState.unequip_bag(0) != "", "a bag holding items can't be taken out")
	var round := SlotInventory.from_dict(JSON.parse_string(JSON.stringify(GameState.inventory.to_dict())))
	_check(round.sections == GameState.inventory.sections and round.get_entries().size() == 25, "sections survive a save")
	GameState.inventory.add(&"tempering", 30)
	GameState.inventory.add(&"tempering", 30)
	GameState.inventory.compact()
	var firsts := GameState.inventory.get_entries().filter(func(e) -> bool: return e.position == Vector2i(0, 0))
	_check(GameState.inventory.count_of(&"tempering") == 60 and firsts.size() == 1 and firsts[0].content is Weapon, "Compact packs gear to the front and keeps stacks")
	_check(GameState.inventory.get_entries().all(func(e) -> bool: return GameState.inventory.is_usable(e.position)), "Compact keeps everything in usable slots")
	GameState.pouch = GameState.new_pouch(1)
	GameState.pouch.add(&"iron", 40)
	var mats := GameState.stash.get_tab(SlotInventory.Accepts.MATERIAL)
	var had := mats.count_of(&"iron")
	var zone := GameState.safe_zone
	GameState.safe_zone = ""
	if not GameState.in_safe_zone():
		_check(MaterialsPouch.deposit_all() != "" and GameState.pouch.count_of(&"iron") == 40, "no deposit outside a safe zone")
	GameState.safe_zone = "test_town"
	MaterialsPouch.deposit_all()
	_check(GameState.pouch.count_of(&"iron") == 0 and mats.count_of(&"iron") == had + 40, "deposit in a safe zone sends the pouch to Material Storage")
	mats.remove_currency(&"iron", 40)
	GameState.safe_zone = zone
	GameState.inventory = saved_inv
	GameState.bags = saved_bags
	GameState.pouch = saved_pouch
	_finished += 1
