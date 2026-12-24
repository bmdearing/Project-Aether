extends Node
## Five save slots (user://save_slot<N>.json). The last-used slot loads at
## boot straight into GameState; the main menu picks or starts another.
## Saved on scene transitions and quit, not on a timer.
## Not saved: current Health/Ward/Mana, player position, active_map.
## The stash is shared by every slot, in its own file (stash_path()).
## Saves and the stash carry SAVE_VERSION; anything older is refused (never
## migrated) and can only be deleted to start fresh.

const SLOT_COUNT := 5
## 3: the crafting overhaul (materials, slot inventory) wiped every save.
const SAVE_VERSION := 3
## 2: prices and drops in Copper (1 old Gold = 10 Copper); older saves are scaled down on load.
const COIN_SCALE := 2

## The slot being played, 1..SLOT_COUNT.
var slot: int = 1

## Tests point this elsewhere so they never touch real saves.
var slot_prefix := "user://save_slot"

func slot_path(n: int, suffix: String = "") -> String:
	return "%s%d.json%s" % [slot_prefix, n, suffix]

func _path(suffix: String = "") -> String:
	return slot_path(slot, suffix)

func stash_path(suffix: String = "") -> String:
	return slot_prefix + "_stash.json" + suffix

func _ready() -> void:
	if _launched_from_tests():
		slot_prefix = "user://test_run_slot"
	slot = _last_slot()
	load_game()
	GameSettings.load_and_apply()

## Test and capture scenes (res://tests/...) start from a reset GameState that
## can still be game_started, so any save they reach would overwrite a real
## slot with defaults. They get their own files instead.
func _launched_from_tests() -> bool:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("res://tests/"):
			return true
	return false

func has_save() -> bool:
	return slot_has_save(slot)

## A loadable save (an outdated one doesn't count).
func slot_has_save(n: int) -> bool:
	return not _slot_data(n).is_empty() and not slot_is_outdated(n)

func has_any_save() -> bool:
	for n in range(1, SLOT_COUNT + 1):
		if slot_has_save(n):
			return true
	return false

## A save file from before SAVE_VERSION: refused, never loaded.
func slot_is_outdated(n: int) -> bool:
	var d := _slot_data(n)
	return not d.is_empty() and int(d.get("save_version", 0)) < SAVE_VERSION

func stash_is_outdated() -> bool:
	var d := _read_save(stash_path())
	if d.is_empty():
		d = _read_save(stash_path(".bak"))
	return not d.is_empty() and int(d.get("save_version", 0)) < SAVE_VERSION

func has_outdated_saves() -> bool:
	if stash_is_outdated():
		return true
	for n in range(1, SLOT_COUNT + 1):
		if slot_is_outdated(n):
			return true
	return false

## Start fresh: deletes every outdated slot and an outdated stash.
func delete_outdated_saves() -> void:
	for n in range(1, SLOT_COUNT + 1):
		if slot_is_outdated(n):
			delete_save(n)
	if stash_is_outdated():
		for path in [stash_path(), stash_path(".bak"), stash_path(".tmp")]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
		GameState.stash = Stash.create_default()

func _slot_data(n: int) -> Dictionary:
	var d := _read_save(slot_path(n))
	return d if not d.is_empty() else _read_save(slot_path(n, ".bak"))

## Switches to a slot and loads it (an empty slot leaves fresh defaults).
func select_slot(n: int) -> void:
	slot = clampi(n, 1, SLOT_COUNT)
	var cfg := ConfigFile.new()
	cfg.set_value("saves", "last_slot", slot)
	cfg.save(slot_prefix + "_meta.cfg")
	GameState.reset_to_defaults()
	GameState.game_started = false
	load_game()

## What the slot picker shows: {} for an empty slot, {"outdated": true} for
## a refused one.
func slot_summary(n: int) -> Dictionary:
	var d := _slot_data(n)
	if d.is_empty():
		return {}
	if slot_is_outdated(n):
		return {"outdated": true}
	var completions: Variant = d.get("figment_completions", {})
	var best_tier := 0
	if completions is Dictionary:
		for k in completions:
			best_tier = maxi(best_tier, int(String(k).get_slice(":", 1)))
	return {
		"name": str(d.get("player_name", "")),
		"level": int(d.get("player_level", 1)),
		"mode": int(d.get("game_mode", GameState.GameMode.FRAGMENTED_REALITY)),
		"depth": int(d.get("depth_cleared", 0)),
		"best_tier": best_tier,
		"saved_at": int(d.get("saved_at", 0)),
	}

func _last_slot() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(slot_prefix + "_meta.cfg") != OK:
		return 1
	return clampi(int(cfg.get_value("saves", "last_slot", 1)), 1, SLOT_COUNT)

## Closing the window (or Alt+F4) saves like the Quit button.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func save_game() -> void:
	if not GameState.game_started:
		return
	var data := {
		"save_version": SAVE_VERSION,
		"game_started": GameState.game_started,
		"saved_at": int(Time.get_unix_time_from_system()),
		"mouse_sensitivity": GameState.mouse_sensitivity,
		"master_volume": GameState.master_volume,
		"equipment_refs": GameState.equipment_refs,
		"weapon_set_refs": GameState.weapon_set_refs,
		"active_weapon_set": GameState.active_weapon_set,
		"ability_loadout_paths": GameState.ability_loadout_paths,
		"ability_levels": GameState.ability_levels,
		"skill_webs": GameState.skill_webs,
		"player_level": GameState.player_level,
		"player_xp": GameState.player_xp,
		"coin": GameState.coin,
		"coin_scale": COIN_SCALE,
		"play_time": GameState.play_time,
		"shop_stock": GameState.shop_stock.to_dict() if GameState.shop_stock else {},
		"shop_stock_level": GameState.shop_stock_level,
		"shop_stock_time": GameState.shop_stock_time,
		"shield_on_rmb": GameState.shield_on_rmb,
		"stance_page": GameState.stance_page,
		"owned_ability_ids": GameState.owned_ability_ids,
		"fate_board_placements": GameState.fate_board_placements,
		"fate_board_layout": GameState.fate_board_layout,
		"fate_board_star_lenses": GameState.fate_board_star_lenses,
		"inventory": GameState.inventory.to_dict(),
		"pouch": GameState.pouch.to_dict(),
		"pouch_grade": GameState.pouch_grade,
		"node_ledger": GameState.node_ledger,
		"bags": GameState.bags,
		"portal_map_state": GameState.portal_map_state,
		"portals_opened": GameState.portals_opened,
		"player_name": GameState.player_name,
		"player_portrait": GameState.player_portrait,
		"game_mode": GameState.game_mode,
		"deaths": GameState.deaths,
		"kills": GameState.kills,
		"crafting": GameState.crafting.to_dict(),
		"markets": GameState.markets,
		"pinnacle_clears": GameState.pinnacle_clears,
		"figment_completions": GameState.figment_completions,
		"figment_tree_nodes": GameState.figment_tree_unlocked_nodes,
		"depth_cleared": GameState.depth_cleared,
		"covenants": GameState.covenants,
		"bounties": GameState.bounties,
		"last_place": GameState.last_place,
		"world_spot": GameState.world_spot,
		"world_day": GameState.world_day,
		"world_discovered": GameState.world_discovered,
		"world_sim": GameState.world_sim,
		"world_rifts": GameState.world_rifts,
		"world_wilds": GameState.world_wilds,
		"world_ruins": GameState.world_ruins,
		"world_sites": GameState.world_sites,
		"constellations_found": GameState.constellations_found,
		"attuned_constellation": GameState.attuned_constellation,
		"quest_items": GameState.quest_items,
		"lantern": {"oil": GameState.lantern_oil, "flasks": GameState.lantern_flasks, "lit": GameState.lantern_lit},
		"consumables": {"oil": GameState.consumable_oil, "elixirs": GameState.consumable_elixirs},
	}
	_write_atomic(JSON.stringify(data), _path())
	var stash := GameState.stash.to_dict()
	stash["save_version"] = SAVE_VERSION
	_write_atomic(JSON.stringify(stash), stash_path())

## Writes to a temp file, then swaps it in; the previous save becomes the
## backup, so a crash mid-save never leaves only a truncated file.
func _write_atomic(text: String, path: String) -> void:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: failed to open %s for writing (error %d)" % [path + ".tmp", FileAccess.get_open_error()])
		return
	var ok := file.store_string(text)
	file.close()
	if not ok:
		push_warning("SaveManager: failed to write %s" % (path + ".tmp"))
		return
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	var err := DirAccess.rename_absolute(path + ".tmp", path)
	if err != OK:
		push_warning("SaveManager: failed to move %s into place (error %d)" % [path + ".tmp", err])

func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveManager: %s is missing or corrupt" % path)
		return {}
	return parsed

func load_game() -> void:
	load_shared_stash()
	if slot_is_outdated(slot):
		return
	var parsed := _slot_data(slot)
	if parsed.is_empty():
		return

	GameState.game_started = parsed.get("game_started", GameState.game_started)
	GameState.mouse_sensitivity = parsed.get("mouse_sensitivity", GameState.mouse_sensitivity)
	GameState.master_volume = parsed.get("master_volume", GameState.master_volume)
	GameState.equipment_refs = _to_ref_array(parsed.get("equipment_refs"), GameState.equipment_refs)
	var weapon_sets_raw = parsed.get("weapon_set_refs")
	if typeof(weapon_sets_raw) == TYPE_ARRAY and weapon_sets_raw.size() == 2:
		GameState.weapon_set_refs = [
			_to_ref_array(weapon_sets_raw[0], GameState.weapon_set_refs[0]),
			_to_ref_array(weapon_sets_raw[1], GameState.weapon_set_refs[1]),
		]
	GameState.active_weapon_set = int(parsed.get("active_weapon_set", GameState.active_weapon_set))
	GameState.ability_loadout_paths = _to_string_array(parsed.get("ability_loadout_paths"), GameState.ability_loadout_paths)
	var levels = parsed.get("ability_levels", {})
	GameState.ability_levels = levels if typeof(levels) == TYPE_DICTIONARY else {}
	GameState.player_level = int(parsed.get("player_level", GameState.player_level))
	GameState.player_xp = float(parsed.get("player_xp", GameState.player_xp))
	GameState.coin = int(parsed.get("coin", 0))
	# Saves from before the coin rescale held 1000x the money for the same play.
	if int(parsed.get("coin_scale", 1)) < COIN_SCALE:
		GameState.coin = floori(GameState.coin / 1000.0)
	GameState.play_time = float(parsed.get("play_time", 0.0))
	var shop_raw: Variant = parsed.get("shop_stock", {})
	GameState.shop_stock = SlotInventory.from_dict(shop_raw) if shop_raw is Dictionary and not shop_raw.is_empty() else null
	GameState.shop_stock_level = int(parsed.get("shop_stock_level", 0))
	GameState.shop_stock_time = float(parsed.get("shop_stock_time", 0.0))
	GameState.shield_on_rmb = bool(parsed.get("shield_on_rmb", true))
	GameState.stance_page = clampi(int(parsed.get("stance_page", 0)), 0, 1)
	var ids = parsed.get("owned_ability_ids", [])
	if typeof(ids) == TYPE_ARRAY:
		var typed_ids: Array[String] = []
		for id in ids:
			typed_ids.append(str(id))
		GameState.owned_ability_ids = typed_ids

	var inventory_raw = parsed.get("inventory")
	if typeof(inventory_raw) == TYPE_DICTIONARY:
		GameState.inventory = SlotInventory.from_dict(inventory_raw)
	_load_bags(parsed)
	_load_pouch(parsed)
	_fit_inventory()
	var portal_raw = parsed.get("portal_map_state")
	GameState.portal_map_state = portal_raw if typeof(portal_raw) == TYPE_DICTIONARY else {}
	GameState.portals_opened = int(parsed.get("portals_opened", 0))
	GameState.player_name = str(parsed.get("player_name", ""))
	var portrait: Variant = parsed.get("player_portrait", {})
	GameState.player_portrait = {}
	if portrait is Dictionary and not portrait.is_empty():
		GameState.player_portrait = preload("res://ui/character_screen/CharacterPortrait.gd").normalize(portrait)
	var webs: Variant = parsed.get("skill_webs", {})
	GameState.skill_webs = webs if webs is Dictionary else {}
	GameState.game_mode = int(parsed.get("game_mode", GameState.GameMode.FRAGMENTED_REALITY)) as GameState.GameMode
	GameState.deaths = int(parsed.get("deaths", 0))
	GameState.kills = int(parsed.get("kills", 0))
	var markets_raw: Variant = parsed.get("markets", {})
	GameState.markets = markets_raw if markets_raw is Dictionary else {}
	var crafting: Variant = parsed.get("crafting", {})
	GameState.crafting = CraftingProgress.from_dict(crafting if crafting is Dictionary else {})
	GameState.pinnacle_clears = {}
	var clears: Variant = parsed.get("pinnacle_clears", {})
	if clears is Dictionary:
		for boss_id in clears:
			GameState.pinnacle_clears[str(boss_id)] = int(clears[boss_id])
	GameState.depth_cleared = int(parsed.get("depth_cleared", 0))
	GameState.covenants = parsed.get("covenants", {})
	GameState.bounties = parsed.get("bounties", [])
	GameState.last_place = str(parsed.get("last_place", ""))
	var spot: Variant = parsed.get("world_spot", {})
	GameState.world_spot = spot if spot is Dictionary else {}
	GameState.world_day = maxi(int(parsed.get("world_day", 1)), 1)
	var seen: Variant = parsed.get("world_discovered", [])
	GameState.world_discovered = seen if seen is Array else []
	var people: Variant = parsed.get("world_sim", {})
	GameState.world_sim = people if people is Dictionary else {}
	var rifts: Variant = parsed.get("world_rifts", {})
	GameState.world_rifts = rifts if rifts is Dictionary else {}
	var wilds: Variant = parsed.get("world_wilds", {})
	GameState.world_wilds = wilds if wilds is Dictionary else {}
	var ruins: Variant = parsed.get("world_ruins", {})
	GameState.world_ruins = ruins if ruins is Dictionary else {}
	var sites: Variant = parsed.get("world_sites", {})
	GameState.world_sites = sites if sites is Dictionary else {}
	var constellations: Variant = parsed.get("constellations_found", [])
	GameState.constellations_found = constellations if constellations is Array else []
	GameState.attuned_constellation = str(parsed.get("attuned_constellation", ""))
	var quest_items: Variant = parsed.get("quest_items", {})
	GameState.quest_items = quest_items if quest_items is Dictionary else {}
	var lantern: Variant = parsed.get("lantern")
	if lantern is Dictionary:
		GameState.lantern_oil = float(lantern.get("oil", 1200.0))
		GameState.lantern_flasks = int(lantern.get("flasks", 3))
		GameState.lantern_lit = bool(lantern.get("lit", false))
	var consumables: Variant = parsed.get("consumables")
	if consumables is Dictionary:
		var oil: Variant = consumables.get("oil")
		GameState.consumable_oil = (oil as Dictionary).duplicate() if oil is Dictionary else {}
		var elixirs: Variant = consumables.get("elixirs")
		GameState.consumable_elixirs = (elixirs as Dictionary).duplicate() if elixirs is Dictionary else {}
	else:
		GameState.consumable_oil = {}
		GameState.consumable_elixirs = {}
	GameState.figment_completions = {}
	var completions: Variant = parsed.get("figment_completions", {})
	if completions is Dictionary:
		for k in completions:
			GameState.figment_completions[str(k)] = int(completions[k])
	var tree_nodes: Array[String] = []
	var tree_raw: Variant = parsed.get("figment_tree_nodes", [])
	if tree_raw is Array:
		for id in tree_raw:
			var nid := str(id)
			if FigmentTree.get_node_by_id(nid) and not tree_nodes.has(nid):
				tree_nodes.append(nid)
	GameState.figment_tree_unlocked_nodes = tree_nodes

	var placements_raw = parsed.get("fate_board_placements", [])
	if typeof(placements_raw) == TYPE_ARRAY:
		var placements := []
		for entry in placements_raw:
			if typeof(entry) == TYPE_DICTIONARY:
				placements.append(entry)
		GameState.fate_board_placements = placements
	GameState.fate_board_layout = int(parsed.get("fate_board_layout", 1))
	var star_lenses_raw: Variant = parsed.get("fate_board_star_lenses", {})
	GameState.fate_board_star_lenses = star_lenses_raw if star_lenses_raw is Dictionary else {}

## Deletes a slot's save (the current slot by default).
func delete_save(n: int = -1) -> void:
	var target := slot if n < 0 else n
	for path in [slot_path(target), slot_path(target, ".bak"), slot_path(target, ".tmp")]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

func _to_string_array(value, fallback: Array[String]) -> Array[String]:
	if typeof(value) != TYPE_ARRAY:
		return fallback
	var result: Array[String] = []
	for v in value:
		result.append(str(v))
	return result

## Entries stay whatever type they parsed as (String or Dictionary) rather
## than being coerced with str() - a rolled item's Dictionary data would
## be mangled otherwise. Any other type is dropped.
func _to_ref_array(value, fallback: Array) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return fallback
	var result: Array = []
	for v in value:
		if typeof(v) == TYPE_STRING or typeof(v) == TYPE_DICTIONARY:
			result.append(v)
	return result

## Puts the shared stash into GameState (an empty default when none is saved,
## or when the saved one is outdated).
func load_shared_stash() -> void:
	var d := _read_save(stash_path())
	if d.is_empty():
		d = _read_save(stash_path(".bak"))
	var usable := not d.is_empty() and int(d.get("save_version", 0)) >= SAVE_VERSION
	GameState.stash = Stash.from_dict(d) if usable else Stash.create_default()

func _load_pouch(parsed: Dictionary) -> void:
	GameState.pouch_grade = clampi(int(parsed.get("pouch_grade", 0)), 0, GameState.max_pouch_grade())
	var ledger = parsed.get("node_ledger", {})
	GameState.node_ledger = ledger if ledger is Dictionary else {}
	GameState.pouch = GameState.new_pouch(GameState.pouch_grade)
	var raw: Variant = parsed.get("pouch")
	if raw is Dictionary:
		var saved := SlotInventory.from_dict(raw)
		for e in saved.get_entries():
			var left := GameState.pouch.place(e.content, e.position, e.count)
			if left > 0:
				GameState.inventory.add(e.content, left)

func _load_bags(parsed: Dictionary) -> void:
	GameState.bags = GameState.empty_bags()
	var raw: Variant = parsed.get("bags", [])
	if raw is Array:
		for i in mini(raw.size(), Constants.BAG_SLOTS):
			GameState.bags[i] = clampi(int(raw[i]), -1, Constants.BAG_SIZES.size() - 1)

## Lays the loaded inventory out as Backpack + bag sections. Older saves (a
## plain 14x5 or 10x4 board) repack into them; whatever no longer fits goes
## to the pouch, then the stash, so nothing is lost.
func _fit_inventory() -> void:
	var inv := GameState.inventory
	inv.accepts = SlotInventory.Accepts.ANY
	inv.unlimited = false
	inv.capacity = -1
	if inv.width != Constants.INVENTORY_SIZE.x:
		inv.refit(Constants.INVENTORY_SIZE.x, maxi(inv.height, 1) * 2)
	var leftovers := inv.set_sections(GameState.bag_sections())
	for pair in leftovers:
		var left := GameState.pouch.add(pair[0], pair[1]) if GameState.pouch.accepts_content(pair[0]) else int(pair[1])
		for tab in GameState.stash.tabs:
			if left > 0 and tab.accepts_content(pair[0]):
				left = tab.add(pair[0], left)
		if left > 0:
			var tab: SlotInventory = GameState.stash.tabs[0]
			while left > 0:
				tab.height += 1
				left = tab.add(pair[0], left)
