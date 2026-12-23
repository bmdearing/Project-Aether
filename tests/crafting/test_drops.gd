extends Node
## Drops, enemy gear, infrequents, Slates (overhaul Phase E).
## Run: Godot --headless --path . res://tests/crafting/test_drops.tscn
## Section names after -- run only those (e.g. -- loadout slates), to split the
## suite over parallel processes. Exits 0 when every check passes.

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
	var sections := {
		"loadout": _test_loadout, "drop_matches": _test_drop_matches, "item_rarity": _test_item_rarity,
		"infrequents": _test_infrequents, "extractor": _test_extractor, "slates": _test_slates, "lenses": _test_lenses,
		"monster_loot": _test_monster_loot, "scarcity": _test_scarcity, "sources": _test_sources, "last_of": _test_last_of, "town_market": _test_town_market,
		"low_level_1": _test_low_level_materials.bind(0), "low_level_2": _test_low_level_materials.bind(1),
		"low_level_3": _test_low_level_materials.bind(2),
	}
	var only := OS.get_cmdline_user_args()
	for section in only:
		_check(sections.has(section), "section '%s' exists" % section)
	for section in sections:
		if only.is_empty() or only.has(section):
			var start := Time.get_ticks_msec()
			(sections[section] as Callable).call()
			print("section %s: %d ms" % [section, Time.get_ticks_msec() - start])
	print("drop tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _rng(s: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	return rng

func _grunt() -> EnemyDefinition:
	return load("res://data/enemies/definitions/orc_grunt.tres") as EnemyDefinition

func _test_loadout() -> void:
	_check(MonsterArmoury.validate().is_empty(), "monster kits are sound: %s" % [MonsterArmoury.validate()])
	var rng := _rng(1)
	var sizes := {}
	var axes := 0
	for i in 200:
		var gear := EnemyLoadout.generate(_grunt(), 40, 0, 1.0, 2.0, rng)
		sizes[gear.size()] = true
		for item in gear:
			if item.crafted_style == &"" or item.craft_materials.is_empty():
				_check(false, "carried gear is crafted from a style and materials")
				return
			if item is Weapon and item.base_line_id.begins_with("greataxe"):
				axes += 1
	_check(axes >= 200, "an Orc Grunt always wields its greataxe")
	_check(sizes.has(2) and sizes.has(3), "kit pieces, and spares with Item Rarity (no cap)")
	_check(EnemyLoadout.generate(load("res://data/enemies/definitions/dire_wolf.tres"), 40, 2, 1.0, 3.0, rng).is_empty(), "an enemy with no kit uses and carries no gear")
	# Every kit builds at low, mid and high level, its required pieces always.
	for key in MonsterArmoury.KITS:
		var def := load("res://data/enemies/definitions/%s.tres" % key) as EnemyDefinition
		var required: int = MonsterArmoury.KITS[key].filter(func(p: Dictionary) -> bool: return float(p["chance"]) >= 1.0).size()
		for lvl in [1, 40, 85]:
			var built := EnemyLoadout.generate(def, lvl, 0, 0.0, 1.0, rng).size()
			if built < required:
				_check(false, "%s at level %d builds its %d required pieces (got %d)" % [key, lvl, required, built])
	# Smaller pieces carry a share of the material lines.
	var helm := EnemyLoadout.build_piece({"base": "helmet_line2", "style": &"plate"}, _grunt(), 40, 0.0, 1.0, _rng(5))
	var body := EnemyLoadout.build_piece({"base": "body_armour_line2", "style": &"plate"}, _grunt(), 40, 0.0, 1.0, _rng(5))
	_check(helm != null and helm.equip_slot == Constants.EquipmentSlot.HELMET, "a kit helmet is a helmet made with the plate style")
	if helm and body:
		_check(_piece_scaled(helm, CraftResolver.PIECE_SHARE[Constants.EquipmentSlot.HELMET]), "a helmet takes its piece share of the material lines")
		_check(_piece_scaled(body, 1.0), "a body armour keeps its full material lines")
	# Faction materials: orc mains stay on the orc palette apart from strays.
	var own := 0
	var mains := 0
	var ids: Array = MonsterArmoury.FACTION_MATERIALS["orcs"]["ids"]
	for i in 100:
		for item in EnemyLoadout.generate(_grunt(), 60, 0, 0.0, 1.0, rng):
			for key in item.craft_materials:
				var def := MaterialCatalog.def_of(key)
				if def and (def.category_key() == &"metal" or def.category_key() == &"alloy"):
					mains += 1
					own += 1 if ids.has(MaterialCatalog.id_of(key)) else 0
	_check(mains > 0 and own > mains * 0.75, "orc gear keeps to orc materials (%d of %d)" % [own, mains])
	# A level-1 enemy only uses materials carried at level 1 (or the cheapest).
	var cheap := EnemyLoadout.pick_material([&"metal"], 1, 0.0, rng)
	_check(EnemyLoadout.material_level(MaterialCatalog.get_def(cheap)) <= 1 or MaterialCatalog.get_def(cheap).rarity_value <= 10.0, "low level picks low-level metal")
	_check(_avg_score(0, 1.0, 2) < _avg_score(4, 1.0, 2), "better enemies carry higher-value materials")

## Every part carries the piece factor (none at 1.0) and every line is its base
## times its factors.
func _piece_scaled(item: Item, share: float) -> bool:
	for part: Dictionary in item.craft_parts:
		var scale := 1.0
		var has_piece := false
		for f in part["factors"]:
			scale *= float(f[1])
			has_piece = has_piece or f[0] == "piece"
		if has_piece != not is_equal_approx(share, 1.0):
			return false
		for b: Dictionary in part["benefits"]:
			if not is_equal_approx(float(b["value"]), float(b["base"]) * scale * float(b["level"])):
				return false
	return true

func _avg_score(quality: int, rarity: float, s: int) -> float:
	var rng := _rng(s)
	var total := 0.0
	var n := 0
	for i in 300:
		for item in EnemyLoadout.generate(_grunt(), 60, quality, 0.0, rarity, rng):
			total += item.rarity_score
			n += 1
	return total / maxf(n, 1.0)

func _enemy() -> Enemy:
	var e := Enemy.new()
	e.definition = _grunt()
	e.level = 40
	return e

func _test_drop_matches() -> void:
	var e := _enemy()
	var carried := e.carried_gear().duplicate()
	_check(not carried.is_empty(), "an enemy carries gear")
	var seen := 0
	for i in 20:
		var item := e._gear_drop(1.0)
		if item == null:
			break
		if item.unique_id != "":
			continue
		_check(carried.has(item), "a gear drop is one of the carried items")
		seen += 1
	_check(seen == carried.size(), "every carried item drops once, then nothing")
	_check(e.carried_gear().is_empty(), "dropped gear leaves the loadout")
	e.free()

func _test_item_rarity() -> void:
	var low := _avg_score(0, 1.0, 3)
	var high := _avg_score(0, 3.0, 3)
	_check(high > low, "Item Rarity raises carried gear rarity (%.1f -> %.1f)" % [low, high])
	var g_low := 0.0
	var g_high := 0.0
	var rng_a := _rng(4)
	var rng_b := _rng(4)
	for i in 3000:
		g_low += Trophies.roll_grade(40, rng_a, 1.0)
		g_high += Trophies.roll_grade(40, rng_b, 3.0)
	_check(g_high > g_low, "Item Rarity raises Trophy grades (%.2f -> %.2f)" % [g_low / 3000.0, g_high / 3000.0])

func _test_infrequents() -> void:
	var def := load("res://data/enemies/definitions/unchartered_brigand.tres") as EnemyDefinition
	if def == null or PerkCatalog.perks_from(MonsterInfrequent.source_of(def)).is_empty():
		for path in DirAccess.get_files_at("res://data/enemies/definitions/"):
			var d := load("res://data/enemies/definitions/" + path.trim_suffix(".remap")) as EnemyDefinition
			if d and not PerkCatalog.perks_from(MonsterInfrequent.source_of(d)).is_empty():
				def = d
				break
	var mi: Item = null
	for i in 20:
		mi = MonsterInfrequent.roll(def, 50)
		if mi:
			break
	_check(mi != null and MonsterInfrequent.is_mi(mi), "an infrequent carries a perk")
	if mi:
		_check(mi.crafted_style != &"" or mi.craft_materials.is_empty(), "an infrequent is enemy-style gear when a style fits")
	var bare := MonsterInfrequent.drop_chance(def, Constants.EnemyRarity.NORMAL, 1.0)
	_check(is_equal_approx(bare, MonsterInfrequent.DROP_CHANCE.get(def.archetype_category, 0.006) * Constants.MI_RARITY_SCALE), "infrequent rates are scaled by MI_RARITY_SCALE")
	# The Recombinator takes infrequents only.
	var a := MonsterInfrequent.roll_perk(&"opening_strike", 60)
	var plain := a.duplicate(true) as Item
	plain.perks = {}
	_check(GearRecombinator.error(a, plain) != "", "the Recombinator refuses a non-infrequent")

func _gear(perks: Dictionary) -> Item:
	var item := EnemyLoadout.build(StyleCatalog.get_def(&"plate"), null, 50, 0.0, 1.0, _rng(9))
	item.perks = perks.duplicate()
	return item

func _any_perk_for(item: Item, skip: Array) -> StringName:
	for id in PerkCatalog.PERKS:
		if not skip.has(id) and not PerkCatalog.is_boss(id) and PerkCatalog.fits(id, item):
			return id
	return &""

func _test_extractor() -> void:
	var target := _gear({})
	var p1 := _any_perk_for(target, [])
	var p2 := _any_perk_for(target, [p1])
	var p3 := _any_perk_for(target, [p1, p2])
	_check(p1 != &"" and p2 != &"" and p3 != &"", "three body-armour perks exist")
	# One perk moves; the source is emptied.
	var source := _gear({String(p1): 5.0})
	_check(Extractor.extract(source, target), "a 1-perk extraction succeeds")
	_check(target.perks.has(String(p1)) and source.perks.is_empty(), "the perk moves and leaves the source")
	# Two perks move as one package.
	var two := _gear({String(p2): 3.0, String(p3): 4.0})
	var empty := _gear({})
	_check(Extractor.extract(two, empty) and empty.perks.size() == 2, "a 2-perk package moves whole")
	# Overflow: refused before anything changes.
	var full := _gear({String(p1): 1.0, String(p2): 1.0})
	var src := _gear({String(p3): 2.0})
	_check(Extractor.error(src, full) != "", "an overflow is refused")
	_check(not Extractor.extract(src, full), "a refused extraction does nothing")
	_check(src.perks.size() == 1 and full.perks.size() == 2, "a refusal consumes nothing")
	# Screen path: the source item leaves the inventory.
	_clear_inventory()
	var inv_src := _gear({String(p1): 2.0})
	var inv_tgt := _gear({})
	GameState.inventory.add(inv_src)
	GameState.inventory.add(inv_tgt)
	GameState.coin = 1000
	var screen := WorkshopScreen.open_for(get_tree(), &"extractor")
	screen._extract_source = inv_src
	screen._extract_target = inv_tgt
	screen._extract()
	_check(not GameState.inventory.has_content(inv_src) and inv_tgt.perks.has(String(p1)), "the Extractor destroys the source item")
	_check(GameState.coin == 1000 - Constants.EXTRACT_COST, "extraction costs Gold")
	screen.close()
	_clear_inventory()

func _clear_inventory() -> void:
	for e in GameState.inventory.get_entries().duplicate():
		GameState.inventory.remove(e)

func _slate_batch(rarity: int, s: int) -> Dictionary:
	var rng := _rng(s)
	var pair_hits := 0
	var tiers := 0.0
	var lines := 0
	var counts := {}
	for i in 400:
		var slate := Slate.new()
		slate.tag = SlateRoller.REAL_DAMAGE_TYPES[i % SlateRoller.REAL_DAMAGE_TYPES.size()]
		SlateRoller.roll_rarity_modifiers(slate, rarity, rng)
		var ex := CraftTarget.wrap(slate).get_explicits()
		counts[ex.size()] = counts.get(ex.size(), 0) + 1
		if ex.size() >= 2 and ModRoller.pairs_with_any(ex[1].def, ex.slice(0, 1)):
			pair_hits += 1
		for a in ex:
			tiers += a.tier
			lines += 1
	return {"pair": pair_hits / 400.0, "tier": tiers / maxf(lines, 1.0), "counts": counts}

func _test_slates() -> void:
	var c := _slate_batch(Constants.ItemRarity.COMMON, 5)
	var u := _slate_batch(Constants.ItemRarity.UNCOMMON, 5)
	var r := _slate_batch(Constants.ItemRarity.RARE, 5)
	_check(c["counts"].keys() == [2], "Common Slates roll 2 modifiers %s" % c["counts"])
	_check(u["counts"].keys() == [3], "Uncommon Slates roll 3 modifiers %s" % u["counts"])
	_check(r["counts"].keys() == [4], "Rare Slates roll 4 modifiers %s" % r["counts"])
	_check(r["pair"] > c["pair"], "higher rarity pairs more (%.2f -> %.2f)" % [c["pair"], r["pair"]])
	_check(r["tier"] < c["tier"], "higher rarity rolls better tiers (%.2f -> %.2f)" % [c["tier"], r["tier"]])
	# A dropped Slate has 2-4 modifiers.
	for i in 50:
		var slate := SlateRoller.roll(1, 1.0)
		if slate and slate.rarity < Constants.SlateRarity.UNIQUE:
			var n := CraftTarget.wrap(slate).get_explicits().size()
			if n < 2 or n > 4:
				_check(false, "dropped Slates roll 2-4 modifiers (got %d)" % n)
				return
	_check(true, "dropped Slates roll 2-4 modifiers")

func _test_lenses() -> void:
	var rng := _rng(6)
	for rarity in [Constants.ItemRarity.COMMON, Constants.ItemRarity.UNCOMMON, Constants.ItemRarity.RARE]:
		var lens := Lens.new()
		lens.item_level = 80
		lens.rarity = rarity
		LensRoller.add_random_modifiers(lens, LensRoller.mod_count(lens), rng)
		_check(lens.affixes.size() == Constants.RARITY_MOD_COUNT[rarity], "Lens rarity %d rolls %d modifiers (got %d)" % [rarity, Constants.RARITY_MOD_COUNT[rarity], lens.affixes.size()])

## Monster loot: faction tables, tiers by level, yields, selling and stash rules.
func _test_monster_loot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var bandit := load("res://data/enemies/definitions/unchartered_bandit.tres") as EnemyDefinition
	var k := MonsterLoot.roll_for(bandit, 40, 1.0, rng)
	_check(MonsterLoot.is_loot(k) and MonsterLoot.ids_for("unchartered").has(MonsterLoot.id_of(k)), "a bandit drops Unchartered loot (%s)" % k)
	_check(MonsterLoot.ids_for("nobody") == [&"tarnished_trinket"], "an unknown faction gets the generic trinket")
	var low := 0.0
	var high := 0.0
	for i in 200:
		low += MonsterLoot.roll_tier(5, 1.0, rng)
		high += MonsterLoot.roll_tier(95, 1.0, rng)
	_check(low / 200.0 < 0.6 and high / 200.0 > 2.5, "loot tier follows Area Level (%.1f at 5, %.1f at 95)" % [low / 200.0, high / 200.0])
	var kept := 0
	for i in 2000:
		if MonsterLoot.scarcity_step(Constants.CraftedRarity.DIVINE, 1.0, rng) == Constants.CraftedRarity.DIVINE:
			kept += 1
	_check(kept > 15 and kept < 70, "Divine loot keeps its tier about 2%% of the time (%d/2000)" % kept)
	var ok := true
	for id in MonsterLoot.DEFS:
		for t in 8:
			var key := MonsterLoot.key(id, t)
			var y := MonsterLoot.yields(key)
			if y.is_empty() or MonsterLoot.sell_price(key) <= 0:
				ok = false
			for mat in y:
				if MaterialCatalog.tier_of(mat) > maxi(t, 1):
					ok = false
	_check(ok, "every loot yields materials near its tier and sells")
	var key := MonsterLoot.key(&"notched_blade", 2)
	var got := MonsterLoot.salvage(key, 20, CraftingProgress.new(), rng)
	var units := 0
	for v in got.values():
		units += int(v)
	_check(units > 0 and units < 40, "salvaging 20 Notched Blades returns some of their 40 units (%d)" % units)
	var mats := SlotInventory.new(4, 4, SlotInventory.Accepts.MATERIAL)
	var cur := SlotInventory.new(4, 4, SlotInventory.Accepts.CURRENCY)
	_check(mats.accepts_content(key) and not cur.accepts_content(key), "loot goes in the Materials tab, not Currency")

## Town demand: selling pushes the price down, play time brings it back,
## and a low town has little appetite for high-tier goods.
## The rarer a material tier, the scarcer: in gear picks and Trophy grades at
## every tier, in monster loot from Epic up (lower tiers fade out by level).
func _test_scarcity() -> void:
	var rng := _rng(77)
	for i in range(1, Constants.MATERIAL_TIER_WEIGHT.size()):
		_check(Constants.MATERIAL_TIER_WEIGHT[i] < Constants.MATERIAL_TIER_WEIGHT[i - 1], "gear weight falls at tier %d" % i)
	var picks := {}
	for i in 1500:
		var t := MaterialCatalog.tier_of(EnemyLoadout.pick_material([&"leather"], 100, 0.0, rng))
		picks[t] = int(picks.get(t, 0)) + 1
	_check(int(picks.get(Constants.CraftedRarity.CELESTIAL, 0)) < int(picks.get(Constants.CraftedRarity.ARCANA, 0)), "many Celestial leathers don't make the tier common (%s)" % picks)
	for faction in ["karvis_legion", "refined_aetherial"]:
		var rare := 0
		for i in 600:
			if MaterialCatalog.tier_of(EnemyLoadout.pick_material([&"metal", &"alloy"], 100, 0.0, rng, &"", null, MonsterArmoury.FACTION_MATERIALS[faction])) >= Constants.CraftedRarity.EPIC:
				rare += 1
		_check(rare < 150, "%s metal is rarely Epic or better (%d/600)" % [faction, rare])
	for rarity in [1.0, 2.0, 6.0]:
		var loot: Array[int] = []
		loot.resize(8)
		var grades := loot.duplicate()
		for i in 12000:
			loot[MonsterLoot.roll_tier(100, rarity, rng)] += 1
			grades[Trophies.roll_grade(100, rng, rarity)] += 1
		_check(loot[7] < loot[6] and loot[6] < loot[5], "level 100 loot at x%.0f Rarity: Divine < Celestial < Arcana (%s)" % [rarity, loot])
		_check(grades[7] < grades[6] and grades[6] < grades[5] and grades[5] < grades[4], "level 100 Trophies at x%.0f Rarity: rarer grades are scarcer (%s)" % [rarity, grades])

## Every material has a source: monster loot, salvaged enemy gear, a recipe
## (processed_only), a Holding (holding_only) or a last source (limited). Those never drop.
func _test_sources() -> void:
	var from_loot := {}
	for id in MonsterLoot.DEFS:
		for t in 8:
			for mat in MonsterLoot.yields(MonsterLoot.key(id, t)):
				from_loot[mat] = true
	for id in [&"fuel_can", &"coal_sack", &"foraged_bundle"]:
		for t in 8:
			var y := MonsterLoot.yields(MonsterLoot.key(id, t))
			var mats := y.keys()
			for i in range(1, mats.size()):
				_check(MaterialCatalog.value_of(mats[i]) > MaterialCatalog.value_of(mats[i - 1]) and int(y[mats[i]]) < int(y[mats[i - 1]]), "%s tier %d gives fewer of the rarer (%s)" % [id, t, y])
	var styles := {}
	for key in MonsterArmoury.KITS:
		for piece: Dictionary in MonsterArmoury.KITS[key]:
			var base: Variant = piece["base"][0] if piece["base"] is Array else piece["base"]
			var style := MonsterArmoury.style_for(piece, MonsterArmoury.lines_for(String(base))[0])
			styles[style.id] = style
	var missing: Array[StringName] = []
	for def in MaterialCatalog.all():
		if def.is_trophy():
			continue
		if def.limited:
			_check(not from_loot.has(def.id) and LastOf.line(def) != "" and (def.processed_only or not LastOf.of_material(def.id).is_empty()), "%s has a last source and never drops" % def.id)
			continue
		if def.holding_only != &"":
			_check(WorldNodes.HOLDING_KINDS.has(String(def.holding_only)) and not from_loot.has(def.id), "%s comes only from a real Holding kind" % def.id)
			continue
		if def.processed_only:
			var made := ProcessingRecipes.RECIPES.values().any(func(r: Dictionary) -> bool: return not (r["output"] as Array).is_empty() and r["output"][0] == def.id)
			_check(made and not from_loot.has(def.id), "%s comes only from a recipe" % def.id)
			continue
		var found := from_loot.has(def.id)
		for id in styles:
			for slot in (styles[id] as StyleDef).material_slots():
				found = found or (styles[id] as StyleDef).allows(slot["role"], def)
		if not found:
			missing.append(def.id)
	_check(missing.is_empty(), "every material has a source (missing %s)" % [missing])
	var rng := _rng(91)
	for i in 1500:
		var id := EnemyLoadout.pick_material([&"metal", &"alloy", &"wood", &"leather", &"fabric", &"gem"], 100, 5.0, rng)
		if not MaterialCatalog.get_def(id).drops():
			_check(false, "enemy gear never uses %s" % id)
			break
	for line in [&"metal", &"alloy", &"wood", &"herb", &"leather", &"fabric", &"gem"]:
		var defs := MaterialCatalog.all().filter(func(d: MaterialDef) -> bool: return d.category_key() == line)
		defs.sort_custom(func(a: MaterialDef, b: MaterialDef) -> bool: return a.rarity_value > b.rarity_value)
		_check(not (defs[0] as MaterialDef).drops(), "the top %s doesn't drop" % line)
	for id in ProcessingRecipes.RECIPES:
		for input in ProcessingRecipes.RECIPES[id]["inputs"]:
			var def := MaterialCatalog.get_def(input[0]) if not String(input[0]).begins_with("@") else null
			_check(def == null or def.holding_only == &"", "recipe %s needs no Holding-only material" % id)

## The last materials: every Celestial and Divine one, a real place each, and
## neither a failed craft nor salvage loses any.
func _test_last_of() -> void:
	for def in MaterialCatalog.all():
		if not def.is_trophy() and MaterialCatalog.tier_of(def.id) >= Constants.CraftedRarity.CELESTIAL:
			_check(def.limited, "%s is limited" % def.id)
	var sites := WorldQuestSites.load_sites()
	var used := {}
	for s in LastOf.sources():
		_check(MaterialCatalog.get_def(StringName(str(s.material))).limited, "%s is a limited material" % s.material)
		if s.has("node"):
			_check(not WorldNodes.load_file().node_by_id(str(s.node)).is_empty(), "%s stands at a real Holding" % s.name)
			continue
		var here := sites.filter(func(q: Dictionary) -> bool: return q.id == s.site)
		_check(here.size() == 1 and not used.has(s.site) and QuestSiteKinds.KINDS[here[0].kind].spots.has(s.get("spot", "goal")), "%s has a quest area to itself" % s.name)
		_check(ResourceLoader.exists(WorldSetPieces.DIR + str(s.model) + ".glb"), "%s has a model" % s.name)
		used[s.site] = true
	for s in sites:
		if s.kind == "roost":
			_check(ResourceLoader.exists(EnemyRoster.DEFINITION_DIR + str(s.unit) + ".tres") and LastOf.at_site(s.id).get("from_kill", false), "roost %s has its dragon and hide" % s.id)
	var item := Armor.new()
	item.crafted_style = &"plate"
	var billet := Damascus.key(&"abyssium", &"iron", 1)
	item.craft_materials = {&"abyssium": 32, &"iron": 200, billet: 9}
	var back := Salvage.salvage(item, CraftingProgress.new(), _rng(4))
	_check(back.get(&"abyssium") == 32 and back.get(billet) == 9 and int(back.get(&"iron", 0)) < 200, "salvage returns all of the last materials (%s)" % back)
	var plan := CraftPlan.make(StyleCatalog.get_def(&"plate"), 90, {&"main": &"abyssium", &"secondary": &"copper", &"liner": &"linen", &"trim": &"granite"})
	var lost := CraftResolver.failure_loss(plan)
	_check(not lost.has(&"abyssium") and lost.has(&"copper"), "a failed craft spares them (%s)" % lost)
	var herbs := MaterialSource.of([SlotInventory.new(6, 6)] as Array[SlotInventory])
	for k: StringName in [&"bloody_heart", &"hide", &"salt"]:
		herbs.add(k, 5)
	_check(ProcessingRecipes.pick_inputs(&"rugged_leather", herbs).size() == 2 and ProcessingRecipes.pick_inputs(&"fine_leather", herbs).is_empty(), "\"any herb\" never takes one")
	GameState.reset_to_defaults()
	var seam := LastOf.of_material(&"abyssium")
	var got := LastOf.take(seam)
	_check(got > 0 and LastOf.left(seam) == int(seam.amount) - got, "taking %d leaves %d" % [got, LastOf.left(seam)])
	GameState.world_sites = JSON.parse_string(JSON.stringify(GameState.world_sites))
	LastOf.take(seam)
	_check(LastOf.left(seam) == 0 and LastOf.take(seam) == 0, "then it is gone for good, after a save too")
	GameState.reset_to_defaults()

func _test_town_market() -> void:
	GameState.markets = {}
	GameState.play_time = 1000.0
	var town := TownMarket.make(&"test_town", 60)
	var steel := &"steel"
	var fresh := town.unit_price(steel)
	_check(fresh == TownMarket.base_price(steel), "a fresh market pays the base price (%d)" % fresh)
	var batch := town.sell(steel, 25)
	_check(batch < fresh * 25 and batch > fresh * 25 / 2, "selling 25 pays less than 25 at full price (%d)" % batch)
	_check(absi(town.unit_price(steel) - roundi(fresh / 2.0)) <= 1, "after 25 the next unit pays half (%d)" % town.unit_price(steel))
	GameState.play_time += Constants.MARKET_RECOVERY_SECONDS * 3.0
	_check(town.demand_percent(steel) >= 95, "demand recovers with play time (%d%%)" % town.demand_percent(steel))
	var poor := TownMarket.make(&"poor_town", 5)
	var divine := &"starlite"
	var five := poor.quote(divine, 5)
	_check(five < TownMarket.base_price(divine) * 2, "five Divine units in a level 5 town pay under two at base (%d vs %d each)" % [five, TownMarket.base_price(divine)])
	var plenty := TownMarket.make(&"plenty_town", 60, [&"alloy"])
	_check(plenty.unit_price(steel) < fresh, "a town with plenty of alloys pays less for Steel")
	GameState.markets = {}

## A level-5 enemy (bosses and Ascendants carry item level +2) never carries
## a material above its level, so Starlite (level 74) can't show up; level-5
## monster loot never salvages above its tier either. Every third enemy with a
## kit, from the part-th, so the three parts cover them all.
func _test_low_level_materials(part: int) -> void:
	var rng := _rng(55 + part)
	var kits := 0
	var worst := 0
	var worst_id := &""
	var dir := "res://data/enemies/definitions/"
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".tres"):
			continue
		var def := load(dir + file) as EnemyDefinition
		if def == null or not MonsterArmoury.has_kit(def):
			continue
		kits += 1
		if kits % 3 != part:
			continue
		for i in 20:
			for item in EnemyLoadout.generate(def, 7, 4, 1.0, 3.0, rng):
				for key in item.craft_materials:
					var mat := MaterialCatalog.def_of(key)
					if mat and not mat.is_trophy() and EnemyLoadout.material_level(mat) > worst:
						worst = EnemyLoadout.material_level(mat)
						worst_id = mat.id
	_check(worst <= 7, "item level 7 gear tops out at level-7 materials (got %s, level %d)" % [worst_id, worst])
	var top_tier := 0
	for i in 2000:
		top_tier = maxi(top_tier, MonsterLoot.tier_of(MonsterLoot.roll_for(_grunt(), 5, 3.0, rng)))
	_check(top_tier < MaterialCatalog.tier_of(&"starlite"), "level-5 monster loot stays far below Starlite's tier (top %d)" % top_tier)
