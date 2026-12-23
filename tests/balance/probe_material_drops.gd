extends Node
## Where materials come from and how scarce each tier is, per Area Level:
## what enemies' crafted gear is made of, what tier monster loot rolls, and
## what both break down into. Every enemy definition counts the same; normal
## enemies, no Item Rarity (and a "best" row: Ascendant quality, +100% Rarity).
## Run: Godot --headless --path . res://tests/balance/probe_material_drops.tscn --quit-after 2000 -- <level> <level>...

const DIR := "res://data/enemies/definitions/"
const ITEMS_PER_LEVEL := 1000
const LOOT_PER_LEVEL := 20000
const TIERS := 8

func _ready() -> void:
	var levels: Array[int] = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			levels.append(int(a))
	if levels.is_empty():
		levels = [10, 30, 50, 70, 90]
	var defs: Array[EnemyDefinition] = []
	for f in DirAccess.get_files_at(DIR):
		if f.trim_suffix(".remap").ends_with(".tres"):
			defs.append(load(DIR + f.trim_suffix(".remap")) as EnemyDefinition)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1222
	_static_loot()
	for level in levels:
		_gear(defs, level, 0, 0.25, 1.0, "normal", rng)
		_gear(defs, level, 3, 1.0, 2.0, "best", rng)
		_loot(defs, level, 1.0, "normal", rng)
		_loot(defs, level, 2.0, "best", rng)
	print("PROBE DONE")
	get_tree().quit()

func _row(label: String, tiers: Array) -> void:
	var total := 0.0
	for t in tiers:
		total += t
	var cells: PackedStringArray = []
	for t in tiers:
		cells.append("%5.1f%%" % (100.0 * t / maxf(total, 1.0)))
	print("%-34s %s" % [label, " ".join(cells)])

func _zero() -> Array:
	var a := []
	a.resize(TIERS)
	a.fill(0.0)
	return a

func _gear(defs: Array[EnemyDefinition], level: int, quality: int, second: float, rarity: float, label: String, rng: RandomNumberGenerator) -> void:
	var units := _zero()
	var items := _zero()
	var ids := {}
	var n := 0
	var kits := defs.filter(func(d: EnemyDefinition) -> bool: return MonsterArmoury.has_kit(d))
	while n < ITEMS_PER_LEVEL:
		for item in EnemyLoadout.generate(kits[rng.randi() % kits.size()], level, quality, second, rarity, rng):
			n += 1
			items[item.crafted_rarity] += 1
			for key in item.craft_materials:
				var def := MaterialCatalog.def_of(key)
				if def == null or def.is_trophy():
					continue
				units[MaterialCatalog.tier_of(key)] += int(item.craft_materials[key])
				ids[def.id] = int(ids.get(def.id, 0)) + int(item.craft_materials[key])
	_row("AL%d %s gear items" % [level, label], items)
	_row("AL%d %s gear material units" % [level, label], units)
	print("IDS %s" % ",".join(ids.keys()))

func _loot(defs: Array[EnemyDefinition], level: int, rarity: float, label: String, rng: RandomNumberGenerator) -> void:
	var tiers := _zero()
	for i in LOOT_PER_LEVEL:
		tiers[MonsterLoot.tier_of(MonsterLoot.roll_for(defs[rng.randi() % defs.size()], level, rarity, rng))] += 1
	_row("AL%d %s monster loot" % [level, label], tiers)

## Every material any monster loot can ever break down into.
func _static_loot() -> void:
	var ids := {}
	for id in MonsterLoot.DEFS:
		for t in TIERS:
			for m in MonsterLoot.yields(MonsterLoot.key(id, t)):
				ids[m] = true
	print("LOOTIDS %s" % ",".join(ids.keys()))
