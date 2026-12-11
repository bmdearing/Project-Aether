extends Node
## Five save slots (user://save_slot<N>.json). The last-used slot loads at
## boot straight into GameState; the main menu picks or starts another.
## Saved on scene transitions and quit, not on a timer.
## Not saved: current Health/Ward/Mana, player position, active_map.
## The stash is shared by every slot, in its own file (stash_path()).

const SLOT_COUNT := 5

## The single save from before slots; moved into slot 1 on first boot.
const LEGACY_PATH := "user://savegame.json"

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
## 2: loot moved from owned_loot/owned_slates into the footprint grid.
const INVENTORY_VERSION := 2

func _ready() -> void:
	if _launched_from_tests():
		slot_prefix = "user://test_run_slot"
	_migrate_legacy_save()
	_migrate_shared_stash()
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

func slot_has_save(n: int) -> bool:
	return FileAccess.file_exists(slot_path(n)) or FileAccess.file_exists(slot_path(n, ".bak"))

func has_any_save() -> bool:
	for n in range(1, SLOT_COUNT + 1):
		if slot_has_save(n):
			return true
	return false

## Switches to a slot and loads it (an empty slot leaves fresh defaults).
func select_slot(n: int) -> void:
	slot = clampi(n, 1, SLOT_COUNT)
	var cfg := ConfigFile.new()
	cfg.set_value("saves", "last_slot", slot)
	cfg.save(slot_prefix + "_meta.cfg")
	GameState.reset_to_defaults()
	GameState.game_started = false
	load_game()

## What the slot picker shows: {} for an empty slot.
func slot_summary(n: int) -> Dictionary:
	var d := _read_save(slot_path(n))
	if d.is_empty():
		d = _read_save(slot_path(n, ".bak"))
	if d.is_empty():
		return {}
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

func _migrate_legacy_save() -> void:
	if not FileAccess.file_exists(LEGACY_PATH) or slot_has_save(1):
		return
	DirAccess.rename_absolute(LEGACY_PATH, slot_path(1))
	if FileAccess.file_exists(LEGACY_PATH + ".bak"):
		DirAccess.rename_absolute(LEGACY_PATH + ".bak", slot_path(1, ".bak"))

func save_game() -> void:
	if not GameState.game_started:
		return
	var data := {
		"game_started": GameState.game_started,
		"saved_at": int(Time.get_unix_time_from_system()),
		"mouse_sensitivity": GameState.mouse_sensitivity,
		"master_volume": GameState.master_volume,
		"fullscreen": GameState.fullscreen,
		"equipment_refs": GameState.equipment_refs,
		"weapon_set_refs": GameState.weapon_set_refs,
		"active_weapon_set": GameState.active_weapon_set,
		"ability_loadout_paths": GameState.ability_loadout_paths,
		"ability_levels": GameState.ability_levels,
		"skill_webs": GameState.skill_webs,
		"player_level": GameState.player_level,
		"player_xp": GameState.player_xp,
		"coin": GameState.coin,
		"residue": GameState.residue,
		"killed_bosses": GameState.killed_bosses,
		"foresight_outcomes": GameState.foresight_outcomes,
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
		"inventory_version": INVENTORY_VERSION,
		"grid_inventory": GameState.inventory.to_dict(),
		"portal_map_state": GameState.portal_map_state,
		"portals_opened": GameState.portals_opened,
		"player_name": GameState.player_name,
		"game_mode": GameState.game_mode,
		"deaths": GameState.deaths,
		"kills": GameState.kills,
		"pinnacle_clears": GameState.pinnacle_clears,
		"figment_completions": GameState.figment_completions,
		"figment_tree_nodes": GameState.figment_tree_unlocked_nodes,
		"depth_cleared": GameState.depth_cleared,
		"covenants": GameState.covenants,
		"bounties": GameState.bounties,
		"world_spot": GameState.world_spot,
		"world_discovered": GameState.world_discovered,
		"world_sim": GameState.world_sim,
		"lantern": {"oil": GameState.lantern_oil, "flasks": GameState.lantern_flasks, "lit": GameState.lantern_lit},
	}
	_write_atomic(JSON.stringify(data), _path())
	_write_atomic(JSON.stringify(GameState.stash.to_dict()), stash_path())

## A spell folded into another (Meteor into Comet v4.67, SkillTome.MERGED):
## a save that had it gets the new one in its place, at the old one's level
## if that was higher. The old web is dropped.
func _migrate_merged(old_id: String, new_id: String) -> void:
	var old_path := "res://data/abilities/instances/%s.tres" % old_id
	var new_path := "res://data/abilities/instances/%s.tres" % new_id
	for i in GameState.ability_loadout_paths.size():
		if GameState.ability_loadout_paths[i] == old_path:
			GameState.ability_loadout_paths[i] = "" if GameState.ability_loadout_paths.has(new_path) else new_path
	if GameState.owned_ability_ids.has(old_id):
		GameState.owned_ability_ids.erase(old_id)
		if not GameState.owned_ability_ids.has(new_id):
			GameState.owned_ability_ids.append(new_id)
	if GameState.ability_levels.has(old_id):
		GameState.ability_levels[new_id] = maxi(int(GameState.ability_levels.get(new_id, 1)), int(GameState.ability_levels[old_id]))
		GameState.ability_levels.erase(old_id)
	GameState.skill_webs.erase(old_id)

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
	GridInventory.legacy_currency_found = {}
	load_shared_stash()
	var parsed := _read_save(_path())
	if parsed.is_empty():
		parsed = _read_save(_path(".bak"))
	if parsed.is_empty():
		return

	GameState.game_started = parsed.get("game_started", GameState.game_started)
	GameState.mouse_sensitivity = parsed.get("mouse_sensitivity", GameState.mouse_sensitivity)
	GameState.master_volume = parsed.get("master_volume", GameState.master_volume)
	GameState.fullscreen = parsed.get("fullscreen", GameState.fullscreen)
	GameState.equipment_refs = _to_ref_array(parsed.get("equipment_refs"), GameState.equipment_refs)
	var weapon_sets_raw = parsed.get("weapon_set_refs")
	if typeof(weapon_sets_raw) == TYPE_ARRAY and weapon_sets_raw.size() == 2:
		GameState.weapon_set_refs = [
			_to_ref_array(weapon_sets_raw[0], GameState.weapon_set_refs[0]),
			_to_ref_array(weapon_sets_raw[1], GameState.weapon_set_refs[1]),
		]
	GameState.active_weapon_set = int(parsed.get("active_weapon_set", GameState.active_weapon_set))
	GameState.ability_loadout_paths = _to_string_array(parsed.get("ability_loadout_paths"), GameState.ability_loadout_paths)
	var levels = parsed.get("ability_levels", null)
	if typeof(levels) == TYPE_DICTIONARY:
		GameState.ability_levels = levels
	else:
		# Pre-level saves stored ranks 0-5; rank N becomes level N + 1.
		var ranks = parsed.get("ability_ranks", {})
		GameState.ability_levels = {}
		if typeof(ranks) == TYPE_DICTIONARY:
			for id in ranks:
				GameState.ability_levels[id] = int(ranks[id]) + 1
	GameState.player_level = int(parsed.get("player_level", GameState.player_level))
	GameState.player_xp = float(parsed.get("player_xp", GameState.player_xp))
	# Older saves kept whole Gold only.
	GameState.coin = int(parsed["coin"]) if parsed.has("coin") else Coin.of(int(parsed.get("gold", 0)))
	GameState.residue = {}
	var residue_raw: Variant = parsed.get("residue", {})
	if residue_raw is Dictionary:
		for pool in residue_raw:
			GameState.residue[StringName(pool)] = int(residue_raw[pool])
	GameState.killed_bosses = _to_string_array(parsed.get("killed_bosses", []), [] as Array[String])
	GameState.foresight_outcomes = int(parsed.get("foresight_outcomes", 0))
	GameState.play_time = float(parsed.get("play_time", 0.0))
	var shop_raw: Variant = parsed.get("shop_stock", {})
	GameState.shop_stock = GridInventory.from_dict(shop_raw) if shop_raw is Dictionary and not shop_raw.is_empty() else null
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

	var grid_raw = parsed.get("grid_inventory")
	if typeof(grid_raw) == TYPE_DICTIONARY:
		GameState.inventory = GridInventory.from_dict(grid_raw)
		# Saves from before the inventory grew (v4.23: 12x6 -> 14x7).
		GameState.inventory.grow_to(Constants.INVENTORY_SIZE)
	var portal_raw = parsed.get("portal_map_state")
	GameState.portal_map_state = portal_raw if typeof(portal_raw) == TYPE_DICTIONARY else {}
	GameState.portals_opened = int(parsed.get("portals_opened", 0))
	GameState.player_name = str(parsed.get("player_name", ""))
	var webs: Variant = parsed.get("skill_webs", {})
	GameState.skill_webs = webs if webs is Dictionary else {}
	_migrate_merged("meteor", "comet")
	for old_id: String in SkillTome.MERGED:
		_migrate_merged(old_id, SkillTome.MERGED[old_id])
	GameState.game_mode = int(parsed.get("game_mode", GameState.GameMode.FRAGMENTED_REALITY)) as GameState.GameMode
	GameState.deaths = int(parsed.get("deaths", 0))
	GameState.kills = int(parsed.get("kills", 0))
	GameState.pinnacle_clears = {}
	var clears: Variant = parsed.get("pinnacle_clears", {})
	if clears is Dictionary:
		for boss_id in clears:
			GameState.pinnacle_clears[str(boss_id)] = int(clears[boss_id])
	GameState.depth_cleared = int(parsed.get("depth_cleared", 0))
	GameState.covenants = parsed.get("covenants", {})
	GameState.bounties = parsed.get("bounties", [])
	var spot: Variant = parsed.get("world_spot", {})
	GameState.world_spot = spot if spot is Dictionary else {}
	var seen: Variant = parsed.get("world_discovered", [])
	GameState.world_discovered = seen if seen is Array else []
	var people: Variant = parsed.get("world_sim", {})
	GameState.world_sim = people if people is Dictionary else {}
	var lantern: Variant = parsed.get("lantern")
	if lantern is Dictionary:
		GameState.lantern_oil = float(lantern.get("oil", 1200.0))
		GameState.lantern_flasks = int(lantern.get("flasks", 3))
		GameState.lantern_lit = bool(lantern.get("lit", false))
	GameState.figment_completions = {}
	var completions: Variant = parsed.get("figment_completions", {})
	if completions is Dictionary:
		for k in completions:
			GameState.figment_completions[str(k)] = int(completions[k])
	var tree_nodes: Array[String] = []
	var tree_raw: Variant = parsed.get("figment_tree_nodes", [])
	if tree_raw is Array:
		for id in tree_raw:
			# The Veilborne fork became the Directorate fork; keep its allocations.
			var nid := str(id).replace("veilborne_", "directorate_")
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

	if int(parsed.get("inventory_version", 1)) < INVENTORY_VERSION:
		_migrate_legacy_inventory(parsed)
	_refund_legacy_currency()

## Crafting Rev 3: every removed Orb, Brand, Edict or Stone found in the
## inventory or stash refunds LEGACY_CURRENCY_REFUND to each regular pool.
func _refund_legacy_currency() -> void:
	var total := 0
	for id in GridInventory.legacy_currency_found:
		total += int(GridInventory.legacy_currency_found[id])
	GridInventory.legacy_currency_found = {}
	if total <= 0:
		return
	for pool in Residue.REGULAR:
		Residue.add(pool, total * Constants.LEGACY_CURRENCY_REFUND)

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

## Moves a pre-grid save's owned_loot/owned_slates into the grid (overflow
## goes to the stash). Equipped items used to sit in owned_loot as well;
## they're matched against the equipment refs and skipped. Placed Slates
## were saved as owned_slates indices and now carry their full data.
func _migrate_legacy_inventory(parsed: Dictionary) -> void:
	var equipped_keys := []
	var refs: Array = GameState.equipment_refs.duplicate()
	for set_refs in GameState.weapon_set_refs:
		refs.append_array(set_refs)
	for ref in refs:
		if ref is Dictionary:
			equipped_keys.append(_legacy_key(ref))
	for entry in parsed.get("owned_loot", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var key := _legacy_key(entry)
		if equipped_keys.has(key):
			equipped_keys.erase(key)
			continue
		if ItemSerializer.is_legacy_brand(entry):
			GridInventory._note_legacy(String(entry.get("item_id", "")), 1)
			continue
		var item := ItemSerializer.from_dict(entry)
		if item:
			_store_migrated(item)

	var slates: Array[Slate] = []
	for entry in parsed.get("owned_slates", []):
		if typeof(entry) == TYPE_DICTIONARY:
			slates.append(SlateSerializer.from_dict(entry))
	var placed := {}
	for placement in GameState.fate_board_placements:
		var ref = placement.get("slate_ref")
		if ref is float or ref is int:
			var idx := int(ref)
			if idx >= 0 and idx < slates.size():
				placement["slate_ref"] = SlateSerializer.to_dict(slates[idx])
				placed[idx] = true
	for i in slates.size():
		if not placed.has(i):
			_store_migrated(slates[i])

## Item data with the fields a load may fill in randomly removed, so a
## loot entry and its equipment ref compare equal.
func _legacy_key(d: Dictionary) -> Dictionary:
	var key := ItemSerializer.to_dict(ItemSerializer.from_dict(d))
	key.erase("tolerance")
	key.erase("tolerance_max")
	return key

func _store_migrated(content) -> void:
	if GameState.inventory.add(content) == 0:
		return
	for tab in GameState.stash.tabs:
		if tab.add(content) == 0:
			return
	push_warning("SaveManager: no room to migrate %s" % (content if content is StringName else content.display_name))

## Puts the shared stash into GameState (an empty default when none is saved).
func load_shared_stash() -> void:
	var d := _read_save(stash_path())
	if d.is_empty():
		d = _read_save(stash_path(".bak"))
	GameState.stash = Stash.from_dict(d) if not d.is_empty() else Stash.create_default()

## Stashes used to live in each slot's save. The first boot with a shared
## stash pools every slot's stash into it; an item with nowhere to go gets a
## new tab rather than being lost.
func _migrate_shared_stash() -> void:
	if FileAccess.file_exists(stash_path()) or FileAccess.file_exists(stash_path(".bak")):
		return
	var merged: Stash = null
	for n in range(1, SLOT_COUNT + 1):
		var d := _read_save(slot_path(n))
		if d.is_empty():
			d = _read_save(slot_path(n, ".bak"))
		var raw: Variant = d.get("stash")
		if not raw is Dictionary:
			continue
		var stash := Stash.from_dict(raw)
		if merged == null:
			merged = stash
		else:
			_merge_stash(merged, stash)
	if merged:
		_write_atomic(JSON.stringify(merged.to_dict()), stash_path())

func _merge_stash(into: Stash, from: Stash) -> void:
	for id in from.uniques:
		if not into.uniques.has(id):
			into.uniques[id] = from.uniques[id]
		else:
			_merge_content(into, from.uniques[id], 1, 0)
	for i in from.tabs.size():
		for entry in from.tabs[i].get_entries():
			_merge_content(into, entry.content, entry.count, i)

func _merge_content(into: Stash, content, count: int, preferred_tab: int) -> void:
	if preferred_tab < into.tabs.size():
		count = into.tabs[preferred_tab].add(content, count)
	for tab in into.tabs:
		if count <= 0:
			return
		count = tab.add(content, count)
	while count > 0:
		var tab := GridInventory.new(Constants.STASH_TAB_SIZE.x, Constants.STASH_TAB_SIZE.y)
		into.tabs.append(tab)
		var left := tab.add(content, count)
		if left == count:
			push_warning("SaveManager: could not merge %s into the shared stash" % str(content))
			return
		count = left
