extends "res://tests/balance/probe_kit_combat.gd"
## What a Fate Board multiplies a matched crafted kit by, in damage and in
## Life + Ward. Lines that need a condition (against Ignited, at range,
## penetration...) aren't counted.
## sim <build>: boards filled greedily within the level's Aether from random
##   Slates of the build's damage type: "typical" (100 drops, in the order they
##   fell), "picked" (300 drops, best per Aether, best of 40 Lenses) and "ideal"
##   (2000 drops at Item Rarity x2, best of 300 Lenses, a Lens in the Centre
##   Star). "+unique" adds that build's Mana-to-damage Unique Slate to "picked".
##   A number after the build adds that much Aether (the Aetheric Conduit amulet gives 42).
## save <slot> <level>: takes the board in user://probe_board_slot<slot>.json
##   apart, dropping one kind of line at a time.
## Run: Godot --headless --path . res://tests/balance/probe_fate_boards.tscn --quit-after 90000 -- sim greatsword|bow|fire

const SIM_LEVELS := [10, 30, 50, 70, 89]
const SEEDS := 3
const SETUPS := {
	"greatsword": {"kit": [&"plate", &"whirling_greatsword"], "unique": "brimming_edge"},
	"bow": {"kit": [&"leathers", &"bow"], "unique": "brimming_edge"},
	"fire": {"kit": [&"cloth_robe", &"caster"], "unique": "wellspring_codex"},
}
const GROUPS := {
	"crit": ["crit"], "attack/cast speed": ["attack_speed", "fire_rate", "cast_speed"], "Mana as damage": ["mana_as_"],
	"% damage": ["increased_generic_", "increased_physical_", "increased_elemental_", "increased_esoteric_", "increased_attack_", "increased_spell_",
		"increased_kinetic_", "increased_piercing_", "increased_explosive_", "increased_fire_", "increased_cold_", "increased_lightning_"],
	"Life": ["flat_life", "life_increased", "max_life"],
}

var _weapon: Weapon
var _spell: Ability
## Critical Strike Chance and multiplier at the last _power().
var _crit: Vector2
## Damage at the last _power() if increased Critical Damage added to the multiplier instead of multiplying it.
var _added_crit: float
var _extra_aether := 0

func _tag() -> int:
	return _spell.damage_type if _spell else _weapon.get_damage_type()

func _run() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	_extra_aether = int(args[2]) if args[0] == "sim" and args.size() > 2 else 0
	SaveManager.slot_prefix = "user://probe_board_slot"
	GameState.reset_to_defaults()
	if args[0] == "save":
		SaveManager.slot = int(args[1])
		SaveManager.load_game()
	GameState.game_started = false
	await _enter_hub()
	if args[0] == "save":
		_take_apart(int(args[2]))
	else:
		_simulate(args[1])
	print("PROBE DONE")
	get_tree().quit()

func _dress(build: String, level: int) -> void:
	_weapon = _wear(level, _kit(SETUPS[build]["kit"], level, RarityScore.tier_for(level * Constants.LOOT_TIER_PER_LEVEL), null))
	_spell = null
	if build == "fire":
		_spell = (load("res://data/abilities/instances/inferno.tres") as Ability).duplicate()
		_spell.level = clampi(level / 5, 1, 20)

## (damage, Life + Ward) with these board bonuses.
func _power(bonus: Dictionary) -> Vector2:
	var sheet := _player.stat_sheet
	sheet.set_slate_bonus(bonus.get("stats", {}))
	sheet.set_chain_bonus_by_tag(bonus.get("chain", {}))
	sheet.mastery_by_tag = bonus.get("mastery", {})
	sheet.slate_misc_bonus = bonus.get("misc", {})
	_player.equipment.board_misc_bonus = sheet.slate_misc_bonus
	_player._apply_derived_stats()
	var dps := _spell.predict_damage(sheet) * (1.0 + sheet.cast_speed_bonus / 100.0) if _spell else _weapon_dps(_weapon)
	_crit = Vector2(_spell.get_crit_chance(sheet) if _spell else DamageCalculator.get_crit_chance(_weapon.get_local_crit_chance(), sheet.finesse_crit_bonus), sheet.get_crit_damage_multiplier())
	var added := 1.5 + sheet.get_crit_multiplier_bonus() + 1.5 * sheet.get_crit_damage_bonus()
	_added_crit = dps * (1.0 + _crit.x * (added - 1.0)) / (1.0 + _crit.x * (_crit.y - 1.0))
	return Vector2(dps, _player.health.max_health + _player.ward.max_ward)

func _bonus_of(board: FateBoard) -> Dictionary:
	var chains := ChainCalculator.compute_chains(board)
	var stars := FateStars.totals(board)
	return {"stats": FateStars.merge(ChainCalculator.slate_stat_bonuses(board, chains), stars["stats"]), "chain": ChainCalculator.bonus_by_tag(chains),
		"mastery": FateStars.merge(ChainCalculator.mastery_by_tag(chains), stars["mastery"]), "misc": FateStars.merge(ChainCalculator.slate_misc_bonuses(board), stars["misc"])}

func _without(bonus: Dictionary, words: Array) -> Dictionary:
	var result := bonus.duplicate(true)
	for key: String in (bonus["misc"] as Dictionary):
		if words.any(func(w: String) -> bool: return key.contains(w)):
			(result["misc"] as Dictionary).erase(key)
	return result

func _parts(bonus: Dictionary, bare: Vector2) -> String:
	var full := _power(bonus)
	var crit := _crit
	var cells: PackedStringArray = []
	for part in ["stats", "chain", "mastery"]:
		var less := bonus.duplicate(true)
		less[part] = {}
		cells.append("%s x%.2f" % [part, full.x / _power(less).x])
	for group: String in GROUPS:
		var p := _power(_without(bonus, GROUPS[group]))
		cells.append("%s x%.2f" % [group, full.y / p.y if group == "Life" else full.x / p.x])
	return "damage x%.2f  Life+Ward x%.2f  | worth: %s, crit %.0f%% x%.1f" % [full.x / bare.x, full.y / bare.y, ", ".join(cells), crit.x * 100.0, crit.y]

## ---- A saved board -------------------------------------------------------

func _take_apart(level: int) -> void:
	var board := _player.fate_board
	print("%s: %d Slates, Aether %d used of %d" % [GameState.player_name, board.placements.size(), board.aether_used, FateBoard.capacity_for_level(GameState.player_level)])
	var bonus := _bonus_of(board)
	for build: String in SETUPS:
		_dress(build, level)
		var bare := _power({})
		var bare_added := _added_crit
		_power(bonus)
		print("%-6s added crit x%.2f  %s" % [build, _added_crit / bare_added, _parts(bonus, bare)])

## ---- Simulated boards ----------------------------------------------------

func _simulate(build: String) -> void:
	var setup: Dictionary = SETUPS[build]
	_dress(build, 10)
	var tag := _tag()
	for kind: String in ["typical", "picked", "+unique", "ideal"]:
		var pools := []
		for s in SEEDS:
			seed(1000 + s)
			pools.append(_pool(kind, tag))
		for level: int in SIM_LEVELS:
			_dress(build, level)
			var bare := _power({})
			var bare_added := _added_crit
			var added := 0.0
			var damage: Array[float] = []
			var life := 0.0
			var slates := 0
			var last := {}
			for s in SEEDS:
				var board := _fill(kind, pools[s], level, setup)
				last = _bonus_of(board)
				var p := _power(last)
				damage.append(p.x / bare.x)
				added += _added_crit / bare_added / SEEDS
				life += p.y / bare.y / SEEDS
				slates += board.placements.size()
			damage.sort()
			var mean := (damage[0] + damage[1] + damage[2]) / 3.0
			print("%-5s %-8s L%-3d damage x%5.2f (%.2f-%.2f)  Life+Ward x%.2f  %2d Slates  kill %.1f -> %.1f s  added crit x%.2f | %s" % [build, kind, level, mean, damage[0], damage[-1], life, slates / SEEDS, _rate(level, bare.x).y, _rate(level, bare.x * mean).y, added, _parts(last, bare).get_slice("worth: ", 1)])

func _pool(kind: String, tag: int) -> Dictionary:
	var rarity := 2.0 if kind == "ideal" else 1.0
	var slates: Array[Slate] = []
	for i in {"typical": 100, "ideal": 2000}.get(kind, 300):
		var slate := SlateRoller.roll(1, rarity)
		if slate and slate.rarity != Constants.SlateRarity.UNIQUE and FateBoard.slate_tags(slate).has(tag):
			slates.append(slate)
	var lenses: Array[Lens] = []
	for i in {"typical": 0, "ideal": 300}.get(kind, 40):
		lenses.append(LensRoller.roll(60, rarity))
	return {"slates": slates, "lenses": lenses}

func _fill(kind: String, pool: Dictionary, level: int, setup: Dictionary) -> FateBoard:
	var order: Array = pool["slates"].duplicate()
	var board := FateBoard.new()
	# Picked boards are scored twice: against a bare kit, then against the first board.
	for draft in (1 if kind == "typical" else 2):
		var base := _bonus_of(board) if draft > 0 else {"stats": {}, "chain": {}, "mastery": {}, "misc": {}}
		if kind != "typical":
			order = _ranked(order, base, func(s: Slate) -> Dictionary: return _alone(s, _tag()), func(s: Slate) -> float: return s.aether_cost)
		var lenses := _ranked(pool["lenses"], base, _lens_alone, func(_l: Lens) -> float: return 1.0)
		board = FateBoard.new()
		board.aether_capacity = FateBoard.capacity_for_level(level) + _extra_aether
		if kind == "ideal" and not lenses.is_empty():
			board.set_star_lens(0, lenses.pop_front())
		if kind == "+unique":
			for def in UniqueCatalog.SLATE_DEFS:
				if def["id"] == setup["unique"]:
					_place(board, UniqueRoller.build_slate(def))
		for slate: Slate in order:
			if board.aether_used + slate.aether_cost > board.aether_capacity:
				continue
			slate.lenses.clear()
			if _place(board, slate):
				while slate.lenses.size() < slate.sockets and not lenses.is_empty():
					slate.lenses.append(lenses.pop_front())
	return board

## Best first, by how much one more piece adds to log damage + log Life, per cost.
func _ranked(pieces: Array, base: Dictionary, alone: Callable, cost: Callable) -> Array:
	var from := _power(base)
	var scored := []
	for piece in pieces:
		var add: Dictionary = alone.call(piece)
		var both := {}
		for part: String in base:
			both[part] = FateStars.merge(base[part], add.get(part, {}))
		var p := _power(both)
		scored.append([(log(p.x / from.x) + log(p.y / from.y)) / cost.call(piece), piece])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return scored.map(func(s: Array) -> Variant: return s[1])

func _alone(slate: Slate, tag: int) -> Dictionary:
	var result := {"stats": {}, "misc": {}, "chain": {tag: slate.get_size() * 0.005}, "mastery": {tag: slate.get_size() * Constants.MASTERY_PER_TILE}}
	for m in slate.modifiers:
		FateStars._add_bonus(result["stats"], result["misc"], result["mastery"], StatKeys.canonical(m.stat_key), m.value, -1)
	for a in slate.explicits:
		FateStars._add_bonus(result["stats"], result["misc"], result["mastery"], a.key(), a.value, -1)
	return result

func _lens_alone(lens: Lens) -> Dictionary:
	var result := {"stats": {}, "misc": {}, "mastery": {}, "chain": {}}
	for a in lens.affixes:
		FateStars._add_bonus(result["stats"], result["misc"], result["mastery"], a.key(), a.value, -1)
	return result

## Puts a Slate at the free spot nearest the Centre that the board allows.
func _place(board: FateBoard, slate: Slate) -> bool:
	var taken := board.get_occupied_cells()
	var edge := {}
	for c: Vector2i in taken.keys() + [FateBoard.ANCHOR_CELL]:
		for dir in FateBoard._ADJACENT_DIRS:
			var n: Vector2i = c + dir
			if not taken.has(n) and n != FateBoard.ANCHOR_CELL:
				edge[n] = Vector2(n - FateBoard.ANCHOR_CELL).length()
	var spots := edge.keys()
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return edge[a] < edge[b])
	for spot: Vector2i in spots.slice(0, 40):
		for turn in 4:
			var shape := board._world_cells(slate, Vector2i.ZERO, turn, false)
			for cell in shape:
				if shape.any(func(o: Vector2i) -> bool: return taken.has(o + spot - cell) or o + spot - cell == FateBoard.ANCHOR_CELL):
					continue
				if board.place_slate(slate, spot - cell, turn) != "":
					return true
	return false
