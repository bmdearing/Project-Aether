extends Node
## Loot system: Magic Find conversion, how gear/Figment/enemy bonuses add up,
## weighted rarity, drop-roll counts, the new gear modifiers, Item Quantity
## and Rarity actually changing what a kill drops, the character sheet rows,
## the Rare drop beam, look-to-pick-up and the item card's Alt view.
## Run: Godot --headless --path . res://tests/loot/test_loot.tscn
## Exits 0 when every check passes. Never writes the save file.

const HUB := "res://levels/hub/Hub.tscn"
const LOOT_PICKUP := "res://entities/pickups/loot_pickup/LootPickup.tscn"
const TEST_COUNT := 11

var _checks := 0
var _failures := 0
var _finished := 0
var _hub: Node
var _player: Player

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	_hub = load(HUB).instantiate()
	add_child(_hub)
	await _frames(5)
	_player = get_tree().get_first_node_in_group("player") as Player

	_test_rarity_basics()
	_test_multipliers()
	_test_rarity_weights()
	_test_roll_counts()
	_test_gear_modifiers()
	_test_character_sheet()
	await _test_kill_drops()
	await _test_rare_beam()
	await _test_drops_on_floor()
	await _test_look_pickup()
	await _test_card_alt()
	GameState.active_map = null
	_check(_finished == TEST_COUNT, "every test function ran to the end (%d/%d)" % [_finished, TEST_COUNT])
	print("loot tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _test_rarity_basics() -> void:
	_check(is_equal_approx(Loot.rarity_percent({"item_rarity": 15.0, "magic_find": 10.0, "item_quantity": 4.0}), 15.0), "only Item Rarity counts; Magic Find and Item Quantity are gone")
	_check(is_equal_approx(Loot.tier_weight_scale(2.0, 1.0), 2.0) and is_equal_approx(Loot.tier_weight_scale(2.0, 0.0), 1.0), "+100% Rarity doubles the best tier's weight, leaves the worst")
	var white := Item.new()
	var blue := Item.new()
	blue.rarity = Constants.ItemRarity.UNCOMMON
	_check(not Loot.is_culled(white, Loot.COMMON_CULL_LEVEL - 1) and not Loot.is_culled(blue, 80), "only Common gear past the cull level is culled")
	_finished += 1

func _test_multipliers() -> void:
	var figment := FigmentItem.new()
	figment.loot_rarity_multiplier = 1.3
	GameState.active_map = figment
	var enemy_rarity := EnemyRarityComponent.new()
	enemy_rarity.rarity = Constants.EnemyRarity.ELITE
	enemy_rarity.affixes.append(load("res://data/enemies/affixes/pack_aggressive.tres") as EnemyAffix)
	var mods := Loot.multipliers(enemy_rarity, {"item_rarity": 20.0})
	# 30 Figment + 15 affix + 20 gear.
	_check(not mods.has("quantity"), "kills have no Item Quantity multiplier")
	_check(is_equal_approx(mods["rarity"], 1.65), "gear, Figment and enemy Item Rarity add up (%.2f)" % mods["rarity"])
	GameState.active_map = null
	mods = Loot.multipliers(null, {})
	_check(is_equal_approx(mods["rarity"], 1.0), "no bonuses outside a Figment = x1")
	enemy_rarity.free()
	_finished += 1

func _rarity_shares(multiplier: float, rolls: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var counts := {}
	for i in rolls:
		var r := Loot.roll_rarity(multiplier, rng)
		counts[r] = counts.get(r, 0) + 1
	var shares := {}
	for r in [Constants.ItemRarity.COMMON, Constants.ItemRarity.UNCOMMON, Constants.ItemRarity.RARE]:
		shares[r] = float(counts.get(r, 0)) / rolls
	return shares

func _test_rarity_weights() -> void:
	var base := _rarity_shares(1.0, 20000)
	var boosted := _rarity_shares(3.0, 20000)
	_check(absf(base[Constants.ItemRarity.RARE] - 0.06) < 0.01, "Rares drop without any Item Rarity (%.3f)" % base[Constants.ItemRarity.RARE])
	_check(absf(base[Constants.ItemRarity.UNCOMMON] - 0.22) < 0.015, "base Uncommon share (%.3f)" % base[Constants.ItemRarity.UNCOMMON])
	var w := Loot.rarity_weights(3.0)
	var w_total := 0.0
	for v in w.values():
		w_total += v
	_check(absf(boosted[Constants.ItemRarity.RARE] - w[Constants.ItemRarity.RARE] / w_total) < 0.01, "+200%% Item Rarity roughly doubles the Rare share (%.3f)" % boosted[Constants.ItemRarity.RARE])
	_check(boosted[Constants.ItemRarity.COMMON] < base[Constants.ItemRarity.COMMON] - 0.2, "Item Rarity makes Commons rarer")
	var bare := true
	for i in 400:
		var item := ItemRoller.roll(30)
		if item and item.rarity < Constants.ItemRarity.UNIQUE:
			bare = bare and item.rarity == Constants.ItemRarity.COMMON and item.affixes.all(func(a: ItemAffix): return a.is_implicit)
	_check(bare, "gear drops are Common bare bases (or Uniques) until materials land")
	_finished += 1

func _test_roll_counts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var total := 0
	for i in 10000:
		total += Loot.roll_count(2.3, rng)
	_check(absf(total / 10000.0 - 2.3) < 0.03, "fractional roll counts average out (%.3f)" % (total / 10000.0))
	_check(Loot.roll_count(3.0, rng) == 3, "a whole expected count is exact")
	var ascendant := EnemyRarityComponent.new()
	ascendant.rarity = Constants.EnemyRarity.ASCENDANT
	_check(is_equal_approx(Loot.base_drop_rolls(Constants.EnemyRank.NORMAL), 1.15), "a normal enemy averages 1.15 rolls")
	_check(is_equal_approx(Loot.base_drop_rolls(Constants.EnemyRank.BOSS), 5.0), "a boss gets five")
	_check(is_equal_approx(Loot.base_drop_rolls(Constants.EnemyRank.NORMAL, ascendant), 5.4), "an Ascendant gets extra rolls")
	ascendant.free()
	_finished += 1

func _test_gear_modifiers() -> void:
	var ring := Item.new()
	ring.equip_slot = Constants.EquipmentSlot.RING
	ring.display_name = "Finder's Band"
	var mf := ItemAffix.new()
	mf.stat_key = "item_rarity"
	mf.value = 20.0
	ring.affixes.append(mf)
	var equipment := GameState.player_equipment as EquipmentComponent
	var before := Loot.rarity_percent(Loot.player_bonuses())
	equipment.equip(ring, true)
	var after := Loot.rarity_percent(Loot.player_bonuses())
	_check(is_equal_approx(after - before, 20.0), "equipped Item Rarity counts for the player (%.1f)" % (after - before))
	equipment.unequip(Constants.EquipmentSlot.RING, equipment.rings.find(ring))
	_finished += 1

func _test_character_sheet() -> void:
	var lists: Array[VBoxContainer] = [VBoxContainer.new(), VBoxContainer.new(), VBoxContainer.new()]
	for l in lists:
		add_child(l)
	StatSummaryBuilder.refresh(lists[0], lists[1], lists[2], _player)
	var text := ""
	for child in lists[2].find_children("*", "Label", true, false):
		text += (child as Label).text + "\n"
	_check(text.contains("Item Rarity") and not text.contains("Item Quantity") and not text.contains("Magic Find"), "the character sheet lists Item Rarity only (Quantity is a Figment mod)")
	for l in lists:
		l.queue_free()
	_finished += 1

func _count_pickups(parent: Node) -> int:
	return parent.get_children().filter(func(n): return n is LootPickup and not n.is_queued_for_deletion()).size()

func _clear_pickups(parent: Node) -> void:
	for n in parent.get_children():
		if n is LootPickup:
			n.free()

func _test_kill_drops() -> void:
	var arena := Node3D.new()
	add_child(arena)
	arena.global_position = Vector3(500, 0, 500)
	_floor(arena, Vector3(500, -0.5, 500), Vector3(10, 1, 10))
	var enemy := EnemyRoster.create_unit("hollowed_shambler")
	arena.add_child(enemy)
	enemy.set_physics_process(false)
	await _frames(2)
	var figment := FigmentItem.new()
	GameState.active_map = figment
	var kills := 60
	seed(21)
	for i in kills:
		enemy._maybe_drop_loot()
	var plain := _count_pickups(arena)
	_check(plain > 0, "kills drop loot (%d)" % plain)
	var spread := false
	for n in arena.get_children():
		if n is LootPickup and n.global_position.distance_to(enemy.global_position) > 0.05:
			spread = true
	_check(spread, "several drops spread out around the kill")
	_clear_pickups(arena)
	enemy.queue_free()
	arena.queue_free()
	GameState.active_map = null
	await _frames(1)
	_finished += 1

func _test_rare_beam() -> void:
	var rare := Item.new()
	rare.rarity = Constants.ItemRarity.RARE
	var common := Item.new()
	var pickups: Array[LootPickup] = []
	for item in [rare, common]:
		var p: LootPickup = load(LOOT_PICKUP).instantiate()
		p.item = item
		add_child(p)
		p.global_position = Vector3(600, 0, 600)
		pickups.append(p)
	_check(pickups.all(func(p: LootPickup) -> bool: return p.get_node_or_null("Ground/Beam") != null), "every drop has a rarity beam")
	for p in pickups:
		p.queue_free()
	await _frames(1)
	_finished += 1

func _look_pickup(item: Item, offset: Vector3) -> LootPickup:
	var p: LootPickup = load(LOOT_PICKUP).instantiate()
	p.item = item
	_hub.add_child(p)
	var cam := _player.camera
	p.global_position = cam.global_position + cam.global_transform.basis * offset
	return p

func _test_look_pickup() -> void:
	var currency: LootPickup = load(LOOT_PICKUP).instantiate()
	currency.currency_id = Pinnacle.FRAGMENT_IDS[0]
	_check(currency.auto_pickup(), "currency and fragments are collected on touch")
	currency.free()
	for auto in [SkillTome.new(), FigmentItem.new()]:
		var p: LootPickup = load(LOOT_PICKUP).instantiate()
		p.item = auto
		_check(p.auto_pickup(), "%s is collected on touch" % auto.get_script().get_global_name())
		p.free()

	var sword := Weapon.new()
	sword.display_name = "Look Test Sword"
	sword.rarity = Constants.ItemRarity.RARE
	var ahead := _look_pickup(sword, Vector3(0, 0, -3))
	var aside := _look_pickup(Item.new(), Vector3(3, 0, 0))
	_check(not ahead.auto_pickup() and ahead.is_in_group(LootPickup.LOOK_GROUP), "gear waits to be picked up")
	_check(ahead.get_node_or_null("NameTag") != null and (ahead.get_node("NameTag") as Label3D).text == "Look Test Sword", "gear drops show their name")
	ahead._on_body_entered(_player)
	_check(not ahead.is_queued_for_deletion(), "walking over gear doesn't pick it up")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _frames(2)
	var picker := _player.loot_picker
	_check(picker.target == ahead, "the drop in the middle of the view is the target")
	_check((ahead.get_node("NameTag") as Label3D).modulate != ahead.rarity_color() and is_equal_approx(ahead.mesh.scale.x, 1.0), "only the target is highlighted, by name, not size")
	var look_card: LootLookCard = _hub.find_children("*", "LootLookCard", true, false)[0] if not _hub.find_children("*", "LootLookCard", true, false).is_empty() else null
	_check(look_card != null and look_card._card.visible and look_card._card._current_item == sword, "the HUD shows the looked-at item's card")
	_check(look_card != null and look_card._prompt.text.begins_with("E "), "the prompt names the Interact key")

	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(2)
	_check((not is_instance_valid(ahead) or ahead.is_queued_for_deletion()) and GameState.inventory.has_content(sword), "Interact picks up the target")
	await get_tree().physics_frame
	await _frames(1)
	_check(picker.target == null and not look_card._card.visible, "nothing targeted afterwards: the card hides")
	var release := InputEventAction.new()
	release.action = &"interact"
	Input.parse_input_event(release)

	var far := _look_pickup(Item.new(), Vector3(0, 0, -(LootPicker.REACH + 2.0)))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(picker.target == null, "drops beyond reach aren't targeted")
	GameState.remove_from_inventory(sword)
	for p in [aside, far]:
		p.queue_free()
	await _frames(1)
	_finished += 1

func _card_texts(card: ItemCard) -> String:
	var texts: Array[String] = []
	for child in card._content().find_children("*", "Label", true, false):
		if not child.is_queued_for_deletion():
			texts.append((child as Label).text)
	return "\n".join(texts)

func _test_card_alt() -> void:
	var ring := Item.new()
	ring.display_name = "Alt Test Ring"
	ring.equip_slot = Constants.EquipmentSlot.RING
	var own := ItemAffix.new()
	own.stat_key = "flat_strength"
	own.description = "+10 Strength"
	own.value = 10.0
	own.tier = 2
	ring.affixes.append(own)
	var card: ItemCard = load("res://ui/item_card/ItemCard.tscn").instantiate()
	add_child(card)
	card.display_item(ring)
	await _frames(1)
	_check(_card_texts(card).contains("+10 Strength"), "main card shows the modifier")
	var alt := InputEventKey.new()
	alt.keycode = KEY_ALT
	alt.pressed = true
	Input.parse_input_event(alt)
	await _frames(2)
	var alt_text := _card_texts(card)
	_check(card._showing_alt, "holding Alt switches the card to Alt view")
	_check(alt_text.contains("Item Level") and alt_text.contains("Strength"), "Alt view shows the item level and the modifiers")
	var up := InputEventKey.new()
	up.keycode = KEY_ALT
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)
	_check(not card._showing_alt and _card_texts(card).contains("Alt Test Ring"), "releasing Alt swaps back")
	card.queue_free()
	await _frames(1)
	_finished += 1

func _floor(parent: Node, centre: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	body.global_position = centre
	return body

## Drops land on floor next to the body, never over a ledge, and stay at the
## height they were put at (they used to bob around y = 0 wherever they fell).
func _test_drops_on_floor() -> void:
	var arena := Node3D.new()
	add_child(arena)
	_floor(arena, Vector3(700, -0.5, 700), Vector3(30, 1, 30))
	_floor(arena, Vector3(700, 20, 700), Vector3(4, 1, 4))
	var enemy := EnemyRoster.create_unit("hollowed_shambler")
	arena.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = Vector3(701.9, 20.5, 700)
	await get_tree().physics_frame
	await _frames(1)
	var on_platform := true
	for i in 40:
		var spot := enemy._drop_position()
		if spot.x > 702.0 or absf(spot.y - (20.5 + Enemy.DROP_HOVER)) > 0.05:
			on_platform = false
	_check(on_platform, "an enemy at a platform's edge drops onto the platform, not over the drop")
	enemy.global_position = Vector3(710, 3.0, 700)
	_check(absf(enemy._drop_position().y - Enemy.DROP_HOVER) < 0.05, "an enemy killed in the air drops onto the floor below")
	var pickup: LootPickup = load(LOOT_PICKUP).instantiate()
	pickup.item = Item.new()
	arena.add_child(pickup)
	pickup.global_position = Vector3(700, 20.85, 700)
	var gold: GoldPickup = load("res://entities/pickups/gold_pickup/GoldPickup.tscn").instantiate()
	gold.amount = 1
	arena.add_child(gold)
	gold.global_position = Vector3(699, 20.85, 700)
	await _frames(5)
	_check(is_equal_approx(pickup.global_position.y, 20.85) and is_equal_approx(gold.global_position.y, 20.85), "loot and gold stay at the height they were dropped at")
	enemy.queue_free()
	arena.queue_free()
	await _frames(1)
	_finished += 1
