extends Node
## Uniques and Mythics: every catalog entry builds on a real base, the rarity
## roll falls back when a pool is empty, uniques save, the Band of Wishes
## reflects the other ring, and the item card.
## Run: Godot --headless --path . res://tests/uniques/test_uniques.tscn
## Exits 0 when every check passes. Never writes the save file.

const HUB := "res://levels/hub/Hub.tscn"
const ITEM_CARD := "res://ui/item_card/ItemCard.tscn"
const TEST_COUNT := 5

var _checks := 0
var _failures := 0
var _finished := 0
var _hub: Node
var _player: Player
var _equipment: EquipmentComponent
var _fx: UniqueEffects

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	_hub = load(HUB).instantiate()
	add_child(_hub)
	await _frames(5)
	_player = get_tree().get_first_node_in_group("player") as Player
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	_equipment = _player.equipment
	_fx = _player.unique_effects

	_test_catalog()
	_test_drops()
	_test_saving()
	_test_band_of_wishes()
	_test_card()
	_check(_finished == TEST_COUNT, "every test function ran to the end (%d/%d)" % [_finished, TEST_COUNT])
	print("unique tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _unique(id: String, level: int = 80) -> Item:
	return UniqueRoller.build(UniqueCatalog.get_def(id), level)

func _test_catalog() -> void:
	var ids := {}
	for def in UniqueCatalog.DEFS:
		_check(not ids.has(def["id"]), "%s: unique id" % def["id"])
		ids[def["id"]] = true
		if def.get("corrupted_only", false):
			continue
		var item := UniqueRoller.build(def, 80)
		_check(item != null, "%s builds on a real base" % def["id"])
		if item == null:
			continue
		_check(String(item.get_item_type()) == def["base_type"], "%s sits on a %s (got %s)" % [def["id"], def["base_type"], item.get_item_type()])
		_check(item.display_name == def["name"] and item.rarity == def["rarity"] and item.unique_id == def["id"] and item.flavor_text != "", "%s has its name, rarity and flavour" % def["id"])
		var explicit := item.affixes.filter(func(a: ItemAffix): return not a.is_implicit)
		_check(explicit.size() == def["mods"].size(), "%s has every fixed modifier" % def["id"])
		var texts_ok := explicit.all(func(a: ItemAffix): return a.description.find("%d") == -1)
		var values_ok := explicit.all(func(a: ItemAffix): return a.value >= a.value_min - 0.5 and a.value <= a.value_max + 0.5)
		_check(texts_ok and not explicit.any(func(a): return a.description.contains("--") or a.description.contains("+-")), "%s: modifier text is filled in" % def["id"])
		_check(values_ok, "%s: values roll inside their ranges" % def["id"])
	_check(UniqueRoller.base_for("claymore", 1).item_level <= UniqueRoller.base_for("claymore", 90).item_level, "higher drops sit on better bases")
	_finished += 1

func _test_drops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var seen := {}
	for i in 40000:
		seen[Loot.roll_rarity(1.0, rng)] = true
	_check(seen.has(Constants.ItemRarity.UNIQUE) and seen.has(Constants.ItemRarity.MYTHIC), "the rarity roll can land Unique and Mythic")
	var unique := UniqueRoller.roll(Constants.ItemRarity.UNIQUE, 60)
	var pool := UniqueRoller.droppable(Constants.ItemRarity.UNIQUE)
	_check((unique == null) == pool.is_empty(), "a Unique roll is null (Rare fallback) exactly when the Unique pool is empty")
	var mythic := UniqueRoller.roll(Constants.ItemRarity.MYTHIC, 60)
	_check(mythic != null and mythic.rarity == Constants.ItemRarity.MYTHIC, "a Mythic drop is a Mythic (%s)" % (mythic.unique_id if mythic else "none"))
	_check(pool.all(func(d): return not d.get("corrupted_only", false)), "corrupted-only uniques never drop")
	_finished += 1

func _test_saving() -> void:
	var band := _unique("band_of_wishes")
	var copy := ItemSerializer.from_dict(JSON.parse_string(JSON.stringify(ItemSerializer.to_dict(band))))
	_check(copy.unique_id == "band_of_wishes" and copy.rarity == Constants.ItemRarity.MYTHIC and copy.display_name == band.display_name, "a unique survives a save")
	_check(copy.affixes.size() == band.affixes.size() and copy.flavor_text == band.flavor_text, "its modifiers and flavour survive too")
	var stash := Stash.create_default()
	var retired := band.duplicate(true) as Item
	retired.unique_id = "retired_unique"
	var data := stash.to_dict()
	data["uniques"] = {"retired_unique": ItemSerializer.to_dict(retired)}
	var loaded := Stash.from_dict(data)
	var in_tabs := loaded.tabs.any(func(t): return t.get_entries().any(func(e): return e.content is Item and (e.content as Item).unique_id == "retired_unique"))
	_check(not loaded.uniques.has("retired_unique") and in_tabs, "a retired unique in an old save's Unique tab moves to an ordinary tab")
	_finished += 1

func _card_text(node: Node) -> String:
	var out := ""
	for child in node.find_children("*", "", true, false):
		if child is Label:
			out += child.text + "\n"
		elif child is RichTextLabel:
			out += child.get_parsed_text() + "\n"
	return out

func _test_card() -> void:
	var card: ItemCard = load(ITEM_CARD).instantiate()
	add_child(card)
	card.display_item(_unique("band_of_wishes"))
	var text := _card_text(card)
	_check(text.contains("Mythic") and text.contains("Band of Wishes") and text.contains("Every wish"), "a Mythic's card shows the badge, name and flavour")
	card.queue_free()
	_finished += 1

func _ring(stat_key: String, value: float) -> Item:
	var ring := Item.new()
	ring.equip_slot = Constants.EquipmentSlot.RING
	ring.display_name = "Test Ring"
	var a := ItemAffix.new()
	a.stat_key = stat_key
	a.value = value
	a.description = "+%d %s" % [value, stat_key]
	ring.affixes.append(a)
	return ring

func _test_band_of_wishes() -> void:
	var old_rings := _equipment.rings.duplicate()
	_equipment.unequip(Constants.EquipmentSlot.RING, 0)
	_equipment.unequip(Constants.EquipmentSlot.RING, 1)
	var band := _unique("band_of_wishes")
	_check(band.rarity == Constants.ItemRarity.MYTHIC and band.affixes.size() == 1, "the Band of Wishes is a Mythic ring with only its reflection")
	var strength := func() -> float: return _equipment.compute_stat_bonuses().get(Constants.Stat.STRENGTH, 0.0)
	_equipment.equip(band, true)
	_check(is_equal_approx(strength.call(), 0.0), "alone, the Band reflects nothing")
	var other := _ring("flat_strength", 10.0)
	_equipment.equip(other, true)
	_check(is_equal_approx(strength.call(), 20.0), "the Band copies the other ring (%.0f)" % strength.call())
	var card: ItemCard = load(ITEM_CARD).instantiate()
	add_child(card)
	card.display_item(band)
	_check(_card_text(card).contains("Reflecting Test Ring"), "the Band's card lists what it reflects")
	card.queue_free()
	_equipment.unequip(Constants.EquipmentSlot.RING, _equipment.rings.find(other))
	_check(band.reflect_source == null and is_equal_approx(strength.call(), 0.0), "taking the other ring off stops the reflection")
	var fire := _ring(UniqueEffects.MORE_FIRE_DAMAGE, 25.0)
	_equipment.equip(fire, true)
	_check(is_equal_approx(_fx.value(UniqueEffects.MORE_FIRE_DAMAGE), 50.0), "it reflects unique mechanics too")
	_equipment.unequip(Constants.EquipmentSlot.RING, _equipment.rings.find(fire))
	var band2 := _unique("band_of_wishes")
	_equipment.equip(band2, true)
	_check(band.reflect_source == null and band2.reflect_source == null, "two Bands reflect nothing")
	_equipment.unequip(Constants.EquipmentSlot.RING, 0)
	_equipment.unequip(Constants.EquipmentSlot.RING, 1)
	_check(band.get_effective_affixes().size() == 1, "an unequipped Band keeps only its own modifier")
	for r in old_rings:
		if r:
			_equipment.equip(r, true)
	_finished += 1
