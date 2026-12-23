extends Node
## Styles, crafting, failure and salvage (overhaul Phase D).
## Run: Godot --headless --path . res://tests/crafting/test_styles.tscn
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
	_set_values(6.0)
	_test_counts_and_fuel()
	_test_stats()
	_test_damascus()
	_test_failure()
	_test_loss()
	_test_masters()
	_test_salvage()
	_test_processing()
	_test_recipes_and_saves()
	_test_weapon()
	_test_jewellery()
	_test_grades()
	_test_armour_families()
	_test_shields()
	_test_screen()
	print("style tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _set_values(v: float) -> void:
	for def in MaterialCatalog.all():
		if not def.is_trophy():
			def.rarity_value = v

func _plate(level: int) -> CraftPlan:
	return CraftPlan.make(StyleCatalog.get_def(&"plate"), level, {&"main": &"iron", &"secondary": &"copper", &"liner": &"linen", &"trim": &"granite"})

func _rich_source() -> MaterialSource:
	var inv := SlotInventory.new(10, 10, SlotInventory.Accepts.ANY, true)
	for id in [&"iron", &"copper", &"linen", &"granite", &"coal", &"silver", &"ruby", &"crude_oil", &"coal_coke", &"salt", &"kilaxes", &"palladium"]:
		inv.add(id, 2000)
	inv.add(MaterialCatalog.stack_key(&"hide", 2, &"dire_wolf"), 50)
	var list: Array[SlotInventory] = [inv]
	return MaterialSource.of(list)

func _progress() -> CraftingProgress:
	var p := CraftingProgress.new()
	for id in StyleCatalog.IDS:
		p.learn(id)
	return p

func _test_counts_and_fuel() -> void:
	var plan := _plate(50)
	_check(int(CraftResolver.needed(plan)[&"iron"]) == 7, "Plate at level 50 asks for 7 main ingots (%s)" % CraftResolver.needed(plan))
	_check(int(CraftResolver.needed(_plate(1))[&"iron"]) == 2, "Plate at level 1 asks for 2")
	plan.fuel = &"coal"
	var main_share := 0.0
	var liner_share := 0.0
	for layer in CraftResolver.layers(plan):
		if layer["role"] == &"main":
			main_share = layer["share"]
		if layer["role"] == &"liner":
			liner_share = layer["share"]
	_check(is_equal_approx(main_share, 1.4), "Coal raises the main share to 1.4 (%.2f)" % main_share)
	_check(is_equal_approx(liner_share, 0.4), "Coal leaves the fabric liner at 0.4")
	_check(int(CraftResolver.needed(plan)[&"coal"]) == 1, "one fuel")
	# A fuel's own lines go on weapons only; a Trophy trim gives its weapon line.
	var blade := CraftPlan.make(StyleCatalog.get_def(&"blade"), 20, {&"main": &"iron", &"trim": MaterialCatalog.stack_key(&"horn", 2, &"dire_wolf")})
	blade.fuel = &"rime_tar"
	var blade_stats := CraftResolver.stats(blade)
	_check(blade_stats.has("phys_as_cold") and blade_stats.has("convert_phys_to_cold"), "Rime Tar gives a blade its conversion lines (%s)" % blade_stats)
	_check(blade_stats.has("riposte_crit_chance"), "a Horn trim gives a blade Riposte crit chance")
	plan.fuel = &"rime_tar"
	_check(not CraftResolver.stats(plan).has("phys_as_cold"), "fuel lines skip armour")

## Item level and tier both count: a high-level Grand line beats a low-level
## Rare one, and at one level the better tier wins.
func _test_level_split() -> void:
	var armour := func(metal: StringName, level: int) -> float:
		var def := MaterialCatalog.get_def(metal)
		return float(def.benefits_for(&"secondary")[0]["value"]) * RarityScore.multiplier(def.rarity_value) * CraftResolver.level_multiplier("flat_armor", level)
	var old := [MaterialCatalog.get_def(&"soranite").rarity_value, MaterialCatalog.get_def(&"palladium").rarity_value]
	MaterialCatalog.get_def(&"soranite").rarity_value = 18.5
	MaterialCatalog.get_def(&"palladium").rarity_value = 31.5
	_check(armour.call(&"soranite", 100) > armour.call(&"palladium", 30), "a level 100 Grand line beats a level 30 Rare one")
	_check(armour.call(&"soranite", 60) < armour.call(&"palladium", 60), "at one level Rare beats Grand")
	MaterialCatalog.get_def(&"soranite").rarity_value = old[0]
	MaterialCatalog.get_def(&"palladium").rarity_value = old[1]
	for def in MaterialCatalog.all():
		for role in def.role_benefits:
			for b: Dictionary in def.role_benefits[role]:
				if String(b["stat_key"]).begins_with("flat_") or String(b["stat_key"]).begins_with("local_increased_"):
					_check(Constants.LEVEL_STAT_CLASS.has(b["stat_key"]), "%s has a level class" % b["stat_key"])

## Iron main 100 Armour, copper secondary 50 Armour, linen liner 30 Life;
## every value 50 -> score 50, rarity 1 + 0.73 x 0.5^1.6; item level 10 gives
## flat lines 1 + 3.2 x 9/99.
## Armour = (100 x 1.0 + 50 x 0.6) x mult = 130 x mult; Life = 30 x 0.4 x mult.
func _test_stats() -> void:
	_set_values(50.0)
	MaterialCatalog.get_def(&"iron").role_benefits = {&"all": [{"stat_key": "flat_armor", "value": 100.0}]}
	MaterialCatalog.get_def(&"copper").role_benefits = {&"secondary": [{"stat_key": "flat_armor", "value": 50.0}], &"main": [{"stat_key": "flat_armor", "value": 999.0}]}
	MaterialCatalog.get_def(&"linen").role_benefits = {&"liner": [{"stat_key": "flat_life", "value": 30.0}]}
	var granite_benefits := MaterialCatalog.get_def(&"granite").role_benefits
	MaterialCatalog.get_def(&"granite").role_benefits = {&"trim": []}
	var plan := _plate(10)
	var mult := 1.0 + 0.73 * pow(0.5, 1.6)
	_check(is_equal_approx(RarityScore.multiplier(CraftResolver.score(plan)), mult), "score 50 gives the hand-worked multiplier")
	mult *= 1.0 + 3.2 * 9.0 / 99.0
	_test_level_split()
	var stats := CraftResolver.stats(plan)
	_check(is_equal_approx(float(stats.get("flat_armor", 0.0)), 130.0 * mult), "Armour matches the hand-worked %.2f (%s)" % [130.0 * mult, stats])
	_check(is_equal_approx(float(stats.get("flat_life", 0.0)), 12.0 * mult), "Life matches the hand-worked %.2f" % (12.0 * mult))
	var item := CraftResolver.build_item(plan)
	_check(item != null and item.base_line_id == "body_armour_line1" and item.crafted_style == &"plate", "Plate makes its base line")
	_check(item.crafted_rarity == Constants.CraftedRarity.EPIC, "score 50 makes an Epic item")
	var line := item.affixes.filter(func(a: ItemAffix) -> bool: return a.stat_key == "flat_armor")
	_check(line.size() == 1 and is_equal_approx(line[0].value, 130.0 * mult), "the stats become item lines")
	MaterialCatalog.get_def(&"granite").role_benefits = granite_benefits
	# Part rules: a material only goes in its parts; "on" lines follow the item kind.
	var plate := StyleCatalog.get_def(&"plate")
	var blade := StyleCatalog.get_def(&"blade")
	_check(plate.allows(&"secondary", MaterialCatalog.get_def(&"steel")) and not plate.allows(&"trim", MaterialCatalog.get_def(&"steel")), "an alloy goes in main and secondary, not trim")
	_check(plate.allows(&"trim", MaterialCatalog.get_def(&"salt")) and not plate.allows(&"secondary", MaterialCatalog.get_def(&"salt")), "salt only goes in trim")
	_check(plate.allows(&"secondary", MaterialCatalog.get_def(&"granite")) and plate.allows(&"trim", MaterialCatalog.get_def(&"granite")), "stone goes in any part")
	var tin := MaterialCatalog.get_def(&"tin")
	var saved := tin.role_benefits
	tin.role_benefits = {&"main": [{"stat_key": "flat_armor", "value": 10.0, "on": "armour"}, {"stat_key": "local_increased_weapon_damage", "value": 10.0, "on": "weapon"}]}
	var on_blade := CraftResolver.stats(CraftPlan.make(blade, 10, {&"main": &"tin", &"secondary": &"granite", &"trim": &"granite"}))
	_check(on_blade.has("local_increased_weapon_damage") and not on_blade.has("flat_armor"), "a weapon takes only the weapon lines")
	tin.role_benefits = saved
	_check(int(item.craft_materials.get(&"iron", 0)) == 5 and not item.craft_materials.has(&"coal"), "the item records its materials")
	var gem_plan := _plate(10)
	gem_plan.gems = [&"ruby"]
	_check(is_equal_approx(CraftResolver.score(gem_plan), CraftResolver.score(plan)), "gems don't move the score")
	_check(CraftResolver.affinity(gem_plan).has(&"fire"), "a gem steers")
	_set_values(6.0)

func _test_damascus() -> void:
	MaterialCatalog.get_def(&"iron").broad_lean = MaterialDef.BroadLean.PHYSICAL
	MaterialCatalog.get_def(&"silver").broad_lean = MaterialDef.BroadLean.ESOTERIC
	MaterialCatalog.get_def(&"silver").role_benefits = {&"all": [{"stat_key": "flat_ward", "value": 40.0}]}
	# The fold recipe: one of each metal plus a fuel per fold per pair.
	var source := _rich_source()
	var fold := Damascus.Fold.new()
	fold.first = &"silver"
	fold.second = &"iron"
	fold.folds = 3
	fold.pairs = 4
	_check(Damascus.error(fold, _progress(), source) == "Folding needs fuel.", "folding needs fuel")
	fold.fuel = &"coal"
	var need := Damascus.needed(fold)
	_check(int(need[&"iron"]) == 4 and int(need[&"silver"]) == 4 and int(need[&"coal"]) == 12, "a pair takes one of each metal and a fuel per fold (%s)" % need)
	var coal_before := source.count(&"coal")
	var done := Damascus.fold(fold, _progress(), source)
	var key := Damascus.key(&"iron", &"silver", 3)
	_check(done.get("ok", false) and source.count(key) == 8, "four pairs make eight billets")
	_check(source.count(&"coal") == coal_before - 12, "folding burns the fuel")
	_check(Damascus.output(fold) == key and MaterialCatalog.is_material(key) and MaterialCatalog.id_of(key) == Damascus.ID, "iron+silver and silver+iron stack as one billet")
	_check(MaterialCatalog.def_of(key) != null and MaterialCatalog.name_of(key).contains("Damascus"), "a billet has a def and a name (%s)" % MaterialCatalog.name_of(key))
	var same := Damascus.Fold.new()
	same.first = &"iron"
	same.second = &"iron"
	same.fuel = &"coal"
	_check(Damascus.error(same, _progress(), source) != "", "one metal can't be folded with itself")
	var again := Damascus.Fold.new()
	again.first = key
	again.second = &"iron"
	again.fuel = &"coal"
	_check(Damascus.error(again, _progress(), source) != "", "a billet can't be folded again")
	# The billet in a style's main slot: both metals as layers.
	var plan := _plate(50)
	var plain_stats := CraftResolver.stats(plan)
	var one_fold := Damascus.key(&"iron", &"silver", 0)
	plan.picks[&"main"] = one_fold
	var aff := CraftResolver.affinity(plan)
	_check(aff.has(&"lean_physical") and aff.has(&"lean_esoteric"), "a Damascus main keeps both leans (%s)" % aff)
	_check(int(CraftResolver.needed(plan)[one_fold]) == 7, "the main takes billets like ingots")
	var mains := CraftResolver.layers(plan).filter(func(l: Dictionary) -> bool: return l["role"] == &"main")
	_check(mains.size() == 2 and is_equal_approx(float(mains[0]["share"]), 1.0 * Constants.DAMASCUS_LAYER_SHARE), "each layer keeps 0.6 of the share")
	_check(plain_stats.has("flat_armor"), "sanity: plain iron gives armour")
	var stats0 := CraftResolver.stats(plan)
	_set_values(15.0)
	var fail0 := CraftResolver.failure_chance(plan, _progress())
	plan.picks[&"main"] = key
	var fail3 := CraftResolver.failure_chance(plan, _progress())
	_set_values(6.0)
	var stats3 := CraftResolver.stats(plan)
	_check(float(stats3["flat_ward"]) > float(stats0["flat_ward"]) and float(stats3["flat_armor"]) > float(stats0["flat_armor"]), "folds raise the ceiling")
	_check(fail3 > fail0, "folds raise the failure chance (%.3f -> %.3f)" % [fail0, fail3])
	plan.fuel = &"coal"
	_check(int(CraftResolver.needed(plan)[&"coal"]) == 1, "the item craft takes one fuel whatever the folds")
	_check(CraftResolver.error(plan, _progress(), source) == "", "a plate with a billet main crafts (%s)" % CraftResolver.error(plan, _progress(), source))
	var bad := _plate(50)
	bad.picks[&"secondary"] = key
	_check(CraftResolver.error(bad, _progress(), source) != "", "a billet only goes in the main slot")

func _test_failure() -> void:
	var progress := _progress()
	var expected := [0.0, 0.05, 0.1, 0.2, 0.3, 0.45, 0.6, 0.75]
	var values := [6.0, 18.0, 30.0, 44.0, 56.0, 68.0, 80.0, 93.0]
	progress.add_xp(&"armorsmith", 1e9)
	progress.add_upgrade(&"forge")
	for t in 8:
		_set_values(values[t])
		var plan := _plate(10)
		_check(CraftResolver.tier(plan) == t, "value %.0f gives tier %d" % [values[t], t])
		var want: float = expected[t] * Constants.EXPERTISE_MAX_FAILURE_MULT * Constants.MASTER_FAILURE_MULT
		_check(is_equal_approx(CraftResolver.failure_chance(plan, progress), want), "tier %d failure %.4f at max expertise with Master's" % [t, want])
	_set_values(30.0)
	var novice := _progress()
	var plan := _plate(10)
	var want_novice := 0.1 + 1 * Constants.EXPERTISE_SOFT_GATE
	_check(is_equal_approx(CraftResolver.failure_chance(plan, novice), want_novice), "Rare at expertise 0: 10%% + one level short = %.2f" % want_novice)
	var failures := 0
	var n := 4000
	var chance := CraftResolver.failure_chance(plan, novice)
	for i in n:
		if CraftResolver.rng_for(plan, novice).randf() < chance:
			failures += 1
		novice.nonce += 1
	var rate := float(failures) / n
	_check(absf(rate - novice_rate(plan, novice)) < 0.04, "seeded batch fails at about the rate (%.3f)" % rate)
	var a := CraftingProgress.new()
	a.learn(&"plate")
	var b := CraftingProgress.new()
	b.learn(&"plate")
	_check(CraftResolver.craft(plan, a, _rich_source())["failed"] == CraftResolver.craft(plan, b, _rich_source())["failed"], "the same plan and counter roll the same")
	_set_values(6.0)

func novice_rate(plan: CraftPlan, p: CraftingProgress) -> float:
	return CraftResolver.failure_chance(plan, p)

func _test_loss() -> void:
	_set_values(30.0)
	var plan := _plate(50)
	var lost := CraftResolver.failure_loss(plan)
	_check(int(lost[&"iron"]) == 4 and int(lost[&"linen"]) == 1, "a Rare failure loses half, rounded up (%s)" % lost)
	_set_values(44.0)
	lost = CraftResolver.failure_loss(plan)
	_check(int(lost[&"iron"]) == 9, "a Heroic failure loses everything (7 ingots x1.25, rounded up)")
	var progress := _progress()
	var source := _rich_source()
	var before := source.count(&"iron")
	var result := {}
	for i in 200:
		result = CraftResolver.craft(plan, progress, source)
		if result["failed"]:
			break
	_check(result.get("failed", false) and before - source.count(&"iron") >= 7, "a failed Heroic craft takes the whole stack")
	plan.input_item = Item.new()
	_check(CraftResolver.craft(plan, progress, source)["consumed_item"] == plan.input_item, "an input item is reported destroyed")
	_set_values(6.0)

func _test_masters() -> void:
	_set_values(80.0)
	var progress := _progress()
	var plan := _plate(10)
	_check(CraftResolver.error(plan, progress, _rich_source()).contains("Master"), "Celestial is refused without the Master's upgrade")
	_set_values(93.0)
	_check(CraftResolver.error(plan, progress, _rich_source()).contains("Master"), "Divine is refused without the Master's upgrade")
	progress.add_upgrade(&"forge")
	_check(CraftResolver.error(plan, progress, _rich_source()) == "", "with the upgrade it's allowed")
	_set_values(70.0)
	_check(CraftResolver.error(plan, _progress(), _rich_source()) == "", "Arcana needs no upgrade")
	_set_values(6.0)
	# Master's materials and styles need the workbench.
	var dark := CraftPlan.make(StyleCatalog.get_def(&"plate"), 10, {&"main": &"darksteel", &"secondary": &"copper", &"liner": &"linen", &"trim": &"granite"})
	var src := _rich_source()
	src.add(&"darksteel", 50)
	_check(CraftResolver.error(dark, _progress(), src).contains("Master's material"), "a Master's material needs the workbench")
	var with_bench := _progress()
	with_bench.add_upgrade(&"forge")
	_check(CraftResolver.error(dark, with_bench, src) == "", "the workbench allows it")
	_check(ProcessingRecipes.needs_master(&"pristine_leather") and not ProcessingRecipes.needs_master(&"darksteel"), "smelting Darksteel needs no workbench (the Smelter has none)")
	var plans := MasterPlans.roll()
	var plans_copy := ItemSerializer.from_dict(ItemSerializer.to_dict(plans))
	_check(plans_copy is MasterPlans and (plans_copy as MasterPlans).station == plans.station and StyleCatalog.has_master(plans.station) and not plans.is_equipment(), "Master's Plans roll and survive a save")

func _test_salvage() -> void:
	var item := Armor.new()
	item.crafted_style = &"plate"
	item.craft_materials = {&"iron": 1000}
	var progress := _progress()
	_check(is_equal_approx(Salvage.chance(item, progress), Constants.SALVAGE_CHANCE + Constants.SALVAGE_STATION_BONUS), "base salvage chance")
	progress.add_xp(&"armorsmith", 1e9)
	_check(Salvage.chance(item, progress) <= Constants.SALVAGE_CAP, "salvage stays at or under the cap")
	var back := Salvage.salvage(item, progress)
	_check(int(back.get(&"iron", 0)) <= 1000 * Constants.SALVAGE_CAP + 50 and int(back.get(&"iron", 0)) > 0, "returns about the capped share (%d)" % int(back.get(&"iron", 0)))

func _test_processing() -> void:
	var progress := _progress()
	var source := _rich_source()
	var r := ProcessingRecipes.process(&"steel", progress, source, 3)
	_check(r["ok"] and source.count(&"steel") == 3 and source.count(&"iron") == 1997, "Smelter: Iron + Coal Coke make Steel")
	r = ProcessingRecipes.process(&"refined_naphtha", progress, source)
	_check(r["ok"] and source.count(&"rime_tar") == 0, "no Rime Tar without the Condenser")
	progress.add_upgrade(StyleCatalog.CONDENSER)
	ProcessingRecipes.process(&"refined_naphtha", progress, source)
	_check(source.count(&"rime_tar") == 1 and source.count(&"refined_naphtha") == 2, "the Condenser catches Rime Tar")
	r = ProcessingRecipes.process(&"fine_leather", progress, source)
	_check(r["ok"] and source.count(&"fine_leather") == 1 and source.count(&"kilaxes") == 1999, "Tannery: Hide + Salt + an Herb make Fine Leather")
	_check(ProcessingRecipes.process(&"pristine_leather", progress, source)["error"].contains("Master"), "Pristine needs the Tannery's Master's upgrade")
	_check(not ProcessingRecipes.process(&"bronze", progress, source)["ok"], "missing Tin refuses Bronze")

func _test_recipes_and_saves() -> void:
	var progress := CraftingProgress.new()
	var recipe := StyleCatalog.roll_recipe(10)
	_check(recipe != null and StyleCatalog.get_def(recipe.style_id) != null and not recipe.is_equipment(), "a StyleRecipe rolls")
	_check(progress.learn(recipe.style_id) and not progress.learn(recipe.style_id), "learning a style once")
	var copy := ItemSerializer.from_dict(ItemSerializer.to_dict(recipe))
	_check(copy is StyleRecipe and copy.style_id == recipe.style_id, "a StyleRecipe survives a save")
	progress.add_xp(&"tailor", 450.0)
	progress.add_upgrade(&"loom")
	var p2 := CraftingProgress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	_check(p2.knows(recipe.style_id) and p2.expertise(&"tailor") == progress.expertise(&"tailor") and p2.has_upgrade(&"loom"), "crafting progress survives a save")
	var item := CraftResolver.build_item(_plate(20))
	_check(item.display_name == "Basic Iron Warplate", "a craft is named by tier, material and kind (%s)" % item.display_name)
	var item_copy := ItemSerializer.from_dict(ItemSerializer.to_dict(item))
	_check(item_copy.crafted_style == &"plate" and int(item_copy.craft_materials.get(&"iron", 0)) == 4, "crafted fields survive a save")

func _test_weapon() -> void:
	var plan := CraftPlan.make(StyleCatalog.get_def(&"blade"), 20, {&"main": &"iron", &"secondary": &"copper", &"trim": &"granite"})
	var weapon := CraftResolver.build_item(plan) as Weapon
	var base := ItemRoller.base_for_line("shortsword_line1", 20) as Weapon
	var b := DamageRangeProfile.bounds(base.native_damage_type, (base.base_damage_min + base.base_damage_max) * 0.5)
	_check(weapon != null and is_equal_approx(weapon.base_damage_min, b.x) and is_equal_approx(weapon.base_damage_max, b.y), "a crafted weapon takes its damage type's range")
	_check(CraftResolver.socket_count(plan.style, 20) == 2, "sockets follow the base's rules")

func _count(node: Node, pred: Callable) -> int:
	var n := 1 if pred.call(node) else 0
	for child in node.get_children():
		n += _count(child, pred)
	return n

func _test_screen() -> void:
	GameState.crafting = CraftingProgress.new()
	var screen := WorkshopScreen.new()
	add_child(screen)
	for id in StyleCatalog.STATIONS:
		screen.open(id)
	screen.open(&"forge")
	screen._dev_fill()
	_check(GameState.crafting.knows(&"plate"), "the dev button teaches styles")
	var view := screen.craft_view
	_check(view != null and view.plan != null, "the forge opens the craft view on a known style")
	view.select_style(StyleCatalog.get_def(&"plate"))
	_check(view.stage == CraftView.Stage.PATTERN and _count(view, func(n: Node) -> bool: return n is MaterialTile) == 0, "the forge opens on its patterns, with no slots shown")
	view.go_to(CraftView.Stage.MATERIALS)
	_check(_count(view, func(n: Node) -> bool: return n is ForgeSlot) == 4, "the materials stage shows only the pattern's slots")
	view.plan.level = 5
	for role in [&"main", &"secondary", &"liner", &"trim"]:
		view.active_slot = role
		view._pick({&"main": &"iron", &"secondary": &"copper", &"liner": &"linen", &"trim": &"granite"}[role])
	_check(_count(view, func(n: Node) -> bool: return n is RarityBar) == 1 and _count(view, func(n: Node) -> bool: return n is ItemCard) == 1, "the forge previews the item and its rarity")
	var groups := CraftView.group_styles(view.known_styles())
	_check(groups.keys().has(&"body_armour") and (groups[&"body_armour"] as Array).size() == 3 and groups.keys().find(&"body_armour") == 0, "the forge groups its styles by category, Armour first (%s)" % [groups.keys()])
	_check(view.is_expanded(&"body_armour") and not view.is_expanded(&"blades"), "only the selected style's category starts open")
	var before := GameState.inventory.get_entries().size()
	view.craft()
	_check(screen._status.text.begins_with("Made") and GameState.inventory.get_entries().any(func(e: SlotInventory.Entry) -> bool: return e.content is Item and (e.content as Item).crafted_style == &"plate"), "crafting at the forge makes a Plate (%s)" % screen._status.text)
	view.go_to(CraftView.Stage.FINISHING)
	_check(view.active_slot == &"fuel" and _count(view, func(n: Node) -> bool: return n is ForgeSlot and (n as ForgeSlot).heading == "Main") == 0, "finishing starts on the fuel, without the material slots")
	screen.open(&"forge")
	view = screen.craft_view
	_check(view.stage == CraftView.Stage.MATERIALS and view.plan.picks.get(&"main", &"") == &"iron", "the forge reopens on the last plan's materials")
	view.select_fold()
	for pick in [&"iron", &"silver", &"coal"]:
		view._pick(pick)
	view.do_fold()
	var billet := Damascus.key(&"iron", &"silver", 1)
	_check(MaterialSource.player().count(billet) == Constants.DAMASCUS_BILLETS_PER_PAIR, "folding at the forge makes billets (%s)" % screen._status.text)
	view.select_style(StyleCatalog.get_def(&"plate"))
	view.active_slot = &"main"
	_check(_count(view, func(n: Node) -> bool: return n is MaterialTile and (n as MaterialTile).key == billet) > 0, "the billet is offered for the main slot")
	screen.open(&"tannery")
	screen.set_making(true)
	_check(screen.craft_view is TanneryView and screen.craft_view.plan.style.id == &"leathers", "the Tannery's armour side opens on Leathers")
	_test_addition_slots(screen.craft_view)
	screen.craft_view.select_piece(Constants.EquipmentSlot.BOOTS)
	_check(screen.craft_view.plan.line() == "boots_line2", "picking Boots makes boots")
	screen.close()
	_check(not get_tree().paused and before >= 0, "closing unpauses")
	# Wiki pages and cards (Phase G).
	for page in CraftingWiki.Page.values():
		var wiki := CraftingWiki.new(page)
		add_child(wiki)
		_check(wiki.rows > 0, "the crafting wiki page %d lists entries" % page)
		wiki.queue_free()
	var card: ItemCard = ItemSlotButton.new_item_card()
	add_child(card)
	card.display_currency(MaterialCatalog.stack_key(&"teeth", 4, &"orc_grunt"), 3)
	var text := _texts(card)
	_check(text.contains("Rarity value") and text.contains("Taken from") and text.contains("Affinity"), "a Trophy card shows its value, source and affinity")
	GameState.crafting = CraftingProgress.new()
	for want in ["learn this style", "raise this style to Guild", "raise this style to Master's", "nothing more"]:
		card.display_item(StyleRecipe.make(&"plate"))
		_check(_texts(card).contains(want), "a Plate recipe's card says: %s" % want)
		if not GameState.crafting.learn(&"plate"):
			GameState.crafting.raise_grade(&"plate")
	var plate := CraftResolver.build_item(_plate(20))
	card.display_item(plate)
	_check(not _texts(card).contains("rarity score"), "the main card leaves the parts to Alt")
	card._render_alt_info()
	var alt := _texts(card)
	var iron_part: Dictionary = plate.craft_parts.filter(func(p: Dictionary) -> bool: return p["key"] == &"iron")[0]
	_check(alt.contains("rarity score") and alt.contains("Iron") and alt.contains("×%.2f from rarity" % RarityScore.multiplier(plate.rarity_score)), "Alt lists the parts and the rarity multiplier")
	_check(alt.contains("×%.2f part ×%.2f rarity ×%.2f level = " % [float(iron_part["factors"][0][1]), float(iron_part["factors"][1][1]), float(iron_part["benefits"][0]["level"])]), "each part line shows its multipliers and result")
	var totals := CraftResolver.sum_parts(plate.craft_parts)
	var lines_match := true
	for affix: ItemAffix in plate.affixes:
		if not affix.is_implicit and not is_equal_approx(affix.value, float(totals.get(affix.stat_key, -1.0))):
			lines_match = false
	_check(lines_match, "the parts add up to the item's lines")
	var copy := ItemSerializer.from_dict(JSON.parse_string(JSON.stringify(ItemSerializer.to_dict(plate))))
	var copy_totals := CraftResolver.sum_parts(copy.craft_parts)
	var same := copy.craft_parts.size() == plate.craft_parts.size() and copy_totals.size() == totals.size()
	for k in totals:
		same = same and absf(float(copy_totals.get(k, 0.0)) - float(totals[k])) < 0.01
	_check(same and copy.craft_parts[0]["key"] is StringName, "the parts survive a JSON save")
	card.queue_free()

func _texts(node: Node) -> String:
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	elif node.get("label") is String:
		out += "%s %s\n" % [node.get("label"), node.get("value")]
	for child in node.get_children():
		out += _texts(child)
	return out

## Rings and amulets: the band multiplies the setting; a bare band gives its
## own small benefit; the setting and the enhancement are optional.
func _test_jewellery() -> void:
	var ring := StyleCatalog.get_def(&"ring")
	var amulet := StyleCatalog.get_def(&"amulet")
	var source := _rich_source()
	var progress := _progress()
	var mult := RarityScore.multiplier(CraftResolver.score(CraftPlan.make(ring, 20, {&"band": &"palladium", &"setting": &"ruby"})))
	var set_plan := CraftPlan.make(ring, 20, {&"band": &"palladium", &"setting": &"ruby"})
	var fire := float(CraftResolver.stats(set_plan).get("fire_resistance", 0.0))
	var want := float(MaterialCatalog.def_of(&"ruby").benefits_for(&"enhancement")[0]["value"]) * Constants.JEWEL_SETTING_SHARE * CraftResolver.band_multiplier(&"palladium") * mult * (1.0 + 0.7 * 19.0 / 99.0)
	_check(is_equal_approx(fire, want), "the band multiplies the setting (%.1f, want %.1f)" % [fire, want])
	_check(not CraftResolver.stats(set_plan).has("flat_strength"), "a set band gives nothing of its own")
	var bare := CraftResolver.stats(CraftPlan.make(ring, 20, {&"band": &"palladium"}))
	_check(float(bare.get("flat_strength", 0.0)) > 0.0 and not bare.has("fire_resistance"), "a bare band gives its own small benefit")
	_check(CraftResolver.error(CraftPlan.make(ring, 20, {&"band": &"palladium"}), progress, source) == "", "the setting is optional")
	_check(not ring.allows(&"band", MaterialCatalog.def_of(&"ruby")) and ring.allows(&"setting", MaterialCatalog.def_of(&"ruby")) and ring.allows(&"setting", MaterialCatalog.def_of(&"salt")), "gems and minerals set, metals band")
	var band_def := MaterialCatalog.def_of(&"palladium")
	var old := band_def.rarity_value
	band_def.rarity_value = 60.0
	_check(CraftResolver.band_multiplier(&"palladium") > Constants.JEWEL_BAND_MULT_BASE, "a rarer band multiplies more")
	band_def.rarity_value = old
	var gem_plan := CraftPlan.make(ring, 20, {&"band": &"palladium", &"setting": &"salt"})
	var gems: Array[StringName] = [&"ruby"]
	gem_plan.gems = gems
	_check(float(CraftResolver.stats(gem_plan).get("fire_resistance", 0.0)) > 0.0 and CraftResolver.error(gem_plan, progress, source) == "", "an enhancement gem adds its own benefit")
	_check(CraftResolver.error(CraftPlan.make(amulet, 20, {&"band": &"palladium", &"setting": &"ruby"}), progress, source) != "", "an amulet needs a chain")
	var am := CraftPlan.make(amulet, 20, {&"band": &"palladium", &"setting": &"ruby", &"chain": &"silver"})
	var made := CraftResolver.build_item(am)
	_check(made != null and made.equip_slot == Constants.EquipmentSlot.AMULET and not CraftResolver.stats(am).is_empty() and CraftResolver.stats(am).size() > CraftResolver.stats(set_plan).size(), "an amulet is made, its chain adds a benefit")
	var copy := ItemSerializer.from_dict(ItemSerializer.to_dict(CraftResolver.build_item(set_plan)))
	_check(copy != null and copy.equip_slot == Constants.EquipmentSlot.RING and copy.crafted_style == &"ring", "a crafted ring survives a save")

## Repeat recipes raise a style's grade; the grade, item level and workbench
## limit how many additions a craft takes.
func _test_grades() -> void:
	var p := CraftingProgress.new()
	_check(not p.raise_grade(&"plate"), "an unknown style has no grade to raise")
	p.learn(&"plate")
	p.learn(&"blade")
	_check(p.grade(&"plate") == 0 and p.raise_grade(&"plate") and p.raise_grade(&"plate") and not p.raise_grade(&"plate"), "Plate rises to Guild, then Master's, then stops")
	_check(not p.raise_grade(&"blade"), "a style without additions stays at Field")
	var saved := CraftingProgress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	_check(saved.grade(&"plate") == 2 and saved.knows(&"blade"), "grades survive a save")
	_check(CraftingProgress.from_dict({"styles": ["plate"]}).grade(&"plate") == 0, "an old save's styles are Field grade")
	var source := _rich_source()
	var plan := _plate(24)
	_check(CraftResolver.working_grade(plan, p) == 0, "no additions under item level 25")
	plan.level = 60
	_check(CraftResolver.working_grade(plan, p) == 1, "Master's grade works as Guild without the workbench")
	p.add_upgrade(&"forge")
	_check(CraftResolver.working_grade(plan, p) == 2, "Master's grade takes two additions")
	plan.level = 49
	_check(CraftResolver.working_grade(plan, p) == 1, "one addition under item level 50")
	plan.level = 60
	var score := CraftResolver.score(plan)
	var failure := CraftResolver.failure_chance(plan, p)
	var liner := float(CraftResolver.parts(plan)[2]["factors"][0][1])
	plan.picks[&"plating"] = &"iron"
	plan.picks[&"engraving"] = &"granite"
	plan.fuel = &"coal"
	_check(is_equal_approx(CraftResolver.failure_chance(plan, p), failure + 0.06), "two additions add 6 points of failure")
	for part in CraftResolver.parts(plan):
		if part["role"] == &"plating":
			_check(is_equal_approx(part["factors"][0][1], 0.2) and part["benefits"].size() == MaterialCatalog.get_def(&"iron").benefits_for(&"main").filter(func(b: Dictionary) -> bool: return b.get("on", "armour") == "armour").size(), "plating reads the metal's main lines at 0.2, with no fuel bonus")
	plan.fuel = &""
	_check(is_equal_approx(CraftResolver.score(plan), score) and is_equal_approx(liner, 0.4), "additions leave the rarity score alone")
	_check(CraftResolver.error(plan, p, source) == "", "a two-addition Plate can be crafted (%s)" % CraftResolver.error(plan, p, source))
	_check(int(CraftResolver.needed(plan)[&"iron"]) == int(CraftResolver.needed(_plate(60))[&"iron"]) + 1, "an addition costs its material")
	plan.level = 49
	_check(CraftResolver.error(plan, p, source).contains("1 addition"), "one addition too many is refused")
	plan.level = 60
	plan.picks[&"plating"] = &"linen"
	_check(CraftResolver.error(plan, p, source).contains("plating"), "plating refuses cloth")
	_check(not plan.style.allows(&"plating", MaterialCatalog.get_def(&"damascus")), "Damascus stays out of plating")
	for id in StyleCatalog.IDS:
		var style := StyleCatalog.get_def(id)
		for slot in style.addition_slots():
			var fits := MaterialCatalog.all().filter(func(d: MaterialDef) -> bool: return style.allows(slot["role"], d))
			_check(not fits.is_empty(), "%s: something fits %s" % [id, slot["role"]])

## The station shows addition slots, and one over the limit swaps the other out.
func _test_addition_slots(view: CraftView) -> void:
	var level := GameState.player_level
	GameState.player_level = 60
	view.select_style(StyleCatalog.get_def(&"leathers"))
	var headed := func(text: String) -> int: return _count(view, func(n: Node) -> bool: return n is MaterialTile and (n as MaterialTile).heading == text)
	_check(headed.call("Padding") == 1 and headed.call("Engraving") == 1, "a Guild Leathers shows both addition slots")
	view.active_slot = &"padding"
	view._pick(&"linen")
	view.active_slot = &"engraving"
	view._pick(&"granite")
	_check(view.plan.picks.get(&"engraving", &"") == &"granite" and not view.plan.picks.has(&"padding"), "without the workbench a second addition replaces the first")
	view._set_level(20)
	_check(CraftResolver.additions_used(view.plan) == 0 and headed.call("Padding") == 0, "dropping under item level 25 clears the additions")
	GameState.player_level = level
	view.select_style(StyleCatalog.get_def(&"leathers"))

## Every armour family makes all four pieces; smaller ones cost fewer main
## units and carry a share of the material lines.
func _test_armour_families() -> void:
	var slots := [Constants.EquipmentSlot.HELMET, Constants.EquipmentSlot.BODY_ARMOUR, Constants.EquipmentSlot.GLOVES, Constants.EquipmentSlot.BOOTS]
	var mains := {&"plate": &"iron", &"gambeson": &"iron", &"runeplate": &"iron", &"leathers": &"rugged_leather", &"nightweave": &"linen", &"cloth_robe": &"linen"}
	var seconds := {&"runeplate": &"linen"}
	for id: StringName in mains:
		var style := StyleCatalog.get_def(id)
		var body_plan := CraftPlan.make(style, 50, {&"main": mains[id], &"secondary": seconds.get(id, &"rugged_leather"), &"liner": &"linen", &"trim": &"granite"})
		var units := int(CraftResolver.slot_count(body_plan, style.get_slot(&"main")))
		for piece: int in slots:
			body_plan.piece = piece
			var item := CraftResolver.build_item(body_plan)
			_check(item != null and item.equip_slot == piece and item.crafted_style == id, "%s makes piece %d" % [id, piece])
			if item == null:
				continue
			var share := float(CraftResolver.PIECE_SHARE.get(piece, 1.0))
			_check(CraftResolver.slot_count(body_plan, style.get_slot(&"main")) == ceili(units * share - 0.001), "%s piece %d takes its share of the main units" % [id, piece])
			var totals := CraftResolver.stats(body_plan)
			for affix: ItemAffix in item.affixes:
				if affix.affix_id.begins_with("material_"):
					_check(is_equal_approx(affix.value, float(totals[affix.stat_key]) * share), "%s piece %d carries its share of %s" % [id, piece, affix.stat_key])

## One shield style per armour family's defences, at the off-hand's share.
func _test_shields() -> void:
	var mains := {&"tower_shield": &"iron", &"kite_shield": &"iron", &"sigil_barrier": &"iron", &"buckler": &"rugged_leather", &"mystic_buckler": &"linen", &"rune_shield": &"linen"}
	var seconds := {&"sigil_barrier": &"linen"}
	var share := float(CraftResolver.PIECE_SHARE[Constants.EquipmentSlot.OFFHAND])
	for id: StringName in mains:
		var style := StyleCatalog.get_def(id)
		var plan := CraftPlan.make(style, 50, {&"main": mains[id], &"secondary": seconds.get(id, &"rugged_leather"), &"liner": &"linen", &"trim": &"granite"})
		var item := CraftResolver.build_item(plan)
		_check(item is Shield and item.crafted_style == id, "%s makes a shield" % id)
		_check(StyleText.get_instance().styles.has(String(id)) and not StyleOutline.shape_of(id).is_empty(), "%s has a name and a drawing" % id)
		var units := StyleDef.count_for(style.get_slot(&"main"), 50) * float(Constants.CRAFT_TIER_UNIT_MULT[CraftResolver.tier(plan)])
		_check(CraftResolver.slot_count(plan, style.get_slot(&"main")) == ceili(units * share - 0.001), "%s takes the off-hand share of the main units" % id)
		if item == null:
			continue
		var totals := CraftResolver.stats(plan)
		_check(not totals.is_empty(), "%s takes stats from its materials" % id)
		for affix: ItemAffix in item.affixes:
			if affix.affix_id.begins_with("material_"):
				_check(is_equal_approx(affix.value, float(totals[affix.stat_key]) * share), "%s carries the off-hand share of %s" % [id, affix.stat_key])
		var copy := ItemSerializer.from_dict(ItemSerializer.to_dict(item))
		_check(copy is Shield and copy.crafted_style == id, "%s survives a save" % id)
