extends Node
## Gun building at the Engineering Bench (GunParts).
## Run: Godot --headless --path . res://tests/crafting/test_guns.tscn
## Exits 0 when every check passes.

const GUNS: Array[StringName] = [&"firearm", &"revolver", &"machine_pistol", &"smg", &"machine_gun", &"loaded_shotgun", &"pump_shotgun", &"lever_rifle", &"bolt_rifle", &"battle_rifle", &"crossbow"]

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
	_test_every_gun()
	_test_makers()
	_test_parts_and_perks()
	_test_enemy_guns()
	_test_screen()
	print("gun tests: %d checks, %d failures" % [_checks, _failures])
	print("GUN_TESTS_DONE")
	get_tree().quit(1 if _failures > 0 else 0)

## Fills every slot with the first fitting material (sight included).
func _plan(id: StringName, maker: StringName, level := 20) -> CraftPlan:
	var style := StyleCatalog.get_def(id)
	var plan := CraftPlan.make(style, level)
	plan.maker = maker
	for slot in style.material_slots():
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var key := EnemyLoadout.pick_material(slot["allowed_categories"], level, 0.0, rng, slot["role"], style)
		_check(key != &"", "%s: a material fits the %s" % [id, slot["role"]])
		plan.picks[slot["role"]] = key
	return plan

func _build(plan: CraftPlan, seed := 1) -> Weapon:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return CraftResolver.build_item(plan, rng) as Weapon

func _test_every_gun() -> void:
	for id in GUNS:
		var style := StyleCatalog.get_def(id)
		_check(style != null and GunParts.is_gun(style) and style.station == &"engineering_bench" and style.profession == &"engineer", "%s is an Engineering Bench gun style" % id)
		if style == null:
			continue
		var plan := _plan(id, &"ironvale")
		var w := _build(plan)
		_check(w != null and w.is_ranged and w.gun_maker == &"ironvale" and w.display_name.begins_with("Ironvale "), "%s builds an Ironvale gun (%s)" % [id, w.display_name if w else "null"])
		if w == null:
			continue
		_check(w.magazine_size >= 1 and w.base_damage_max > 0.0, "%s keeps a magazine and damage" % id)
		var back := ItemSerializer.from_dict(JSON.parse_string(JSON.stringify(ItemSerializer.to_dict(w)))) as Weapon
		_check(back != null and back.gun_maker == w.gun_maker and back.gun_perks == w.gun_perks and back.magazine_size == w.magazine_size and is_equal_approx(back.reload_time, w.reload_time), "%s survives a save round trip" % id)
		plan.maker = &""
		_check(CraftResolver.error(plan, _knows_all(), MaterialSource.new()) == "Pick a gunmaker.", "%s needs a gunmaker" % id)

func _knows_all() -> CraftingProgress:
	var p := CraftingProgress.new()
	for id in StyleCatalog.IDS:
		p.learn(id)
	return p

func _test_makers() -> void:
	var heavy := _build(_plan(&"smg", &"ironvale"))
	var service := _build(_plan(&"smg", &"freehold"))
	_check(heavy.base_damage_max > service.base_damage_max, "Ironvale hits harder than Freehold (%s vs %s)" % [heavy.base_damage_max, service.base_damage_max])
	_check(service.magazine_size > heavy.magazine_size, "Freehold carries a bigger magazine (%d vs %d)" % [service.magazine_size, heavy.magazine_size])
	var precise := _build(_plan(&"smg", &"kestrel"))
	_check(precise.pellet_spread_degrees < service.pellet_spread_degrees, "Kestrel tightens spread")
	_check(precise.affixes.any(func(a: ItemAffix) -> bool: return a.stat_key == "local_flat_crit_chance"), "Kestrel adds crit chance")
	var fast := _build(_plan(&"smg", &"hollowmere"))
	_check(fast.fire_rate > service.fire_rate, "Hollowmere fires faster")
	for id in GunParts.MAKER_ORDER:
		_check(GunParts.maker_text(id) != "" and not GunParts.maker_text(id).contains("stat_key"), "%s has card text: %s" % [id, GunParts.maker_text(id)])

func _test_parts_and_perks() -> void:
	var plan := _plan(&"battle_rifle", &"freehold")
	var with_stock := GunParts.part_handling(plan)
	_check(float(with_stock.get(&"spread", 0.0)) < 0.0, "a stock and barrel cut spread (%s)" % [with_stock])
	_check(CraftResolver.parts(plan).any(func(p: Dictionary) -> bool: return p["role"] == &"body" and not (p["benefits"] as Array).is_empty()), "the body reads its material's main benefits")
	for part in GunParts.PERKS:
		for id in GunParts.PERKS[part]:
			_check(GunParts.perk_text(id) != "" and not GunParts.perk_text(id).contains("stat_key") and not GunParts.perk_text(id).contains(" 15.0"), "perk %s reads well: %s" % [id, GunParts.perk_text(id)])
	var none := 0
	for i in 40:
		none += GunParts.roll_perks(plan, _rng(i)).size()
	var values := {}
	for def in MaterialCatalog.all():
		values[def] = def.rarity_value
		def.rarity_value = 95.0
	var rolled := 0
	var most := 0
	for i in 40:
		var n := GunParts.roll_perks(plan, _rng(i)).size()
		rolled += n
		most = maxi(most, n)
	for def in values:
		def.rarity_value = values[def]
	_check(rolled > none and most <= GunParts.MAX_PERKS, "better crafts roll more perks, capped (%d vs %d, most %d)" % [rolled, none, most])

func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func _test_enemy_guns() -> void:
	var style := StyleCatalog.get_def(&"firearm")
	var item := EnemyLoadout.build(EnemyLoadout.kit_style(style, "bolt_action_rifle_line1"), null, 20, 0.0, 1.0, _rng(3)) as Weapon
	_check(item != null and GunParts.MAKERS.has(item.gun_maker), "enemy guns get a gunmaker (%s)" % (item.display_name if item else "null"))

func _count(root: Node, pred: Callable) -> int:
	var n := 1 if pred.call(root) else 0
	for c in root.get_children():
		n += _count(c, pred)
	return n

func _test_screen() -> void:
	GameState.crafting = CraftingProgress.new()
	for id in GUNS:
		GameState.crafting.learn(id)
	var screen := WorkshopScreen.new()
	add_child(screen)
	screen.open(&"engineering_bench")
	var view := screen.craft_view
	_check(view != null and view.plan != null and GunParts.is_gun(view.plan.style), "the Engineering Bench opens on a gun schematic")
	if view == null or view.plan == null:
		return
	view.select_style(StyleCatalog.get_def(&"lever_rifle"))
	var plan := _plan(&"lever_rifle", &"kestrel")
	view.plan.picks = plan.picks
	view.plan.maker = &"kestrel"
	view.rebuild()
	_check(_count(view, func(n: Node) -> bool: return n is Button and (n as Button).text == "Kestrel" and (n as Button).button_pressed) == 1, "the gunmaker picker shows the chosen maker")
	_check(_count(view, func(n: Node) -> bool: return n is ItemCard) == 1, "the bench previews the gun")
	_check(_count(view, func(n: Node) -> bool: return n is EngineeringRig) == 1, "the bench draws the gun rig")
	screen.queue_free()
