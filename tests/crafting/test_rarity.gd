extends Node
## Crafted rarity (overhaul Phase B): the score, the tier bands and the
## multiplier curve, plus how a tier shows on an item.
## Run: Godot --headless --path . res://tests/crafting/test_rarity.tscn
## Exits 0 when every check passes.

var _checks := 0
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	_test_score()
	_test_bands()
	_test_multiplier()
	_test_item()
	print("rarity tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

## Plate-like: two main ingots at 40 and 50 (share 0.8), secondary 30 (0.4),
## liner 10 (0.2), trim 60 (0.2) = (36 + 12 + 2 + 12) / 1.6 = 38.75.
func _test_score() -> void:
	var slots: Array = [
		{"share": 0.8, "values": [40.0, 50.0], "category": &"metal"},
		{"share": 0.4, "values": [30.0], "category": &"leather"},
		{"share": 0.2, "values": [10.0], "category": &"fabric"},
		{"share": 0.2, "values": [60.0], "category": &"metal"},
	]
	_check(is_equal_approx(RarityScore.score(slots), 38.75), "hand-worked score is 38.75 (%.3f)" % RarityScore.score(slots))
	var with_extras := slots.duplicate()
	with_extras.append({"share": 0.6, "values": [100.0, 100.0], "category": &"gem"})
	with_extras.append({"share": 0.4, "values": [95.0], "category": &"fuel"})
	_check(is_equal_approx(RarityScore.score(with_extras), 38.75), "gems and fuel don't move the score")
	_check(RarityScore.score([]) == 0.0 and RarityScore.score([{"share": 1.0, "values": [], "category": &"metal"}]) == 0.0, "no filled slots score 0")

func _test_bands() -> void:
	var bands := Constants.RARITY_BANDS
	_check(bands.size() == Constants.CraftedRarity.size(), "a band per crafted tier")
	for i in bands.size():
		_check(RarityScore.tier_for(bands[i]) == i, "score %.1f is tier %d" % [bands[i], i])
		if i > 0:
			_check(RarityScore.tier_for(bands[i] - 0.01) == i - 1, "just under %.1f is tier %d" % [bands[i], i - 1])
	_check(RarityScore.tier_for(Constants.RARITY_SCORE_MAX) == Constants.CraftedRarity.DIVINE, "the top score is Divine")
	_check(RarityScore.tier_for(38.75) == Constants.CraftedRarity.HEROIC, "the hand-worked item is Heroic")

func _test_multiplier() -> void:
	var curve := Constants.RARITY_MULT_CURVE
	_check(is_equal_approx(RarityScore.multiplier(0.0), float(curve["min"])) and is_equal_approx(RarityScore.multiplier(Constants.RARITY_SCORE_MAX), float(curve["max"])), "the curve runs min to max")
	var rising := true
	var biggest_step := 0.0
	var last := RarityScore.multiplier(0.0)
	var s := 0.5
	while s <= Constants.RARITY_SCORE_MAX:
		var m := RarityScore.multiplier(s)
		rising = rising and m > last
		biggest_step = maxf(biggest_step, m - last)
		last = m
		s += 0.5
	_check(rising, "every score step raises the multiplier")
	_check(biggest_step < 0.05, "no jumps at band edges (largest 0.5-step %.4f)" % biggest_step)
	var edge := Constants.RARITY_BANDS[4]
	_check(RarityScore.multiplier(edge) - RarityScore.multiplier(edge - 0.01) < 0.001, "crossing into Epic is not a step")

func _test_item() -> void:
	var helm := Armor.new()
	helm.equip_slot = Constants.EquipmentSlot.HELMET
	RarityScore.apply(helm, 80.0)
	_check(helm.crafted_rarity == Constants.CraftedRarity.CELESTIAL and is_equal_approx(helm.rarity_score, 80.0), "apply sets the tier and score")
	_check(helm.display_color() == Constants.CRAFTED_RARITY_COLOR[Constants.CraftedRarity.CELESTIAL], "gear shows its crafted colour")
	var copy := ItemSerializer.from_dict(ItemSerializer.to_dict(helm))
	_check(copy.crafted_rarity == Constants.CraftedRarity.CELESTIAL and is_equal_approx(copy.rarity_score, 80.0), "tier and score survive a save")
	var unique := Armor.new()
	unique.equip_slot = Constants.EquipmentSlot.HELMET
	unique.rarity = Constants.ItemRarity.UNIQUE
	unique.crafted_rarity = Constants.CraftedRarity.DIVINE
	_check(not unique.uses_crafted_rarity() and unique.display_color() == Constants.ITEM_RARITY_COLOR[Constants.ItemRarity.UNIQUE], "Uniques stay off the crafted ladder")
	_check(not LensRoller.roll(20).uses_crafted_rarity(), "Lenses keep their own rarity")
	var top: Array[int] = [Constants.CraftedRarity.EPIC, Constants.CraftedRarity.ARCANA, Constants.CraftedRarity.CELESTIAL, Constants.CraftedRarity.DIVINE]
	var closest := 9.0
	for a in top:
		for b in top:
			if a < b:
				var ca: Color = Constants.CRAFTED_RARITY_COLOR[a]
				var cb: Color = Constants.CRAFTED_RARITY_COLOR[b]
				closest = minf(closest, Vector3(ca.r - cb.r, ca.g - cb.g, ca.b - cb.b).length())
	_check(closest > 0.35, "the top four colours are far apart (closest %.2f)" % closest)
	var beams: Array = top.map(func(t): return int(Constants.CRAFTED_RARITY_BEAM[t]))
	_check(beams[0] <= beams[1] and beams[1] <= beams[2] and beams[2] <= beams[3] and beams[3] == LootBeam.MYTHIC, "beams grow up the ladder, Divine gets the biggest (%s)" % [beams])
	var pickup: LootPickup = load("res://entities/pickups/loot_pickup/LootPickup.tscn").instantiate()
	pickup.item = helm
	_check(pickup.beam_tier() == int(Constants.CRAFTED_RARITY_BEAM[Constants.CraftedRarity.CELESTIAL]), "a Celestial drop gets its beam")
	pickup.free()
	var card: ItemCard = load("res://ui/item_card/ItemCard.tscn").instantiate()
	add_child(card)
	card.display_item(helm)
	_check(card._frame_lines == Constants.CRAFTED_RARITY_FRAME[Constants.CraftedRarity.CELESTIAL].y, "the card draws the tier's frame")
	var labels := card.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	_check(labels.any(func(t): return String(t).contains(AetherStyle.spaced("CELESTIAL"))), "the card badge names the tier")
	card.queue_free()
