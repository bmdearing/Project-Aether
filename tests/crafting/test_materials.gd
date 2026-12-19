extends Node
## Materials (overhaul Phase C): the catalog, Trophy drops and grades, the
## damage range profiles, affinity blending and where materials are stored.
## Run: Godot --headless --path . res://tests/crafting/test_materials.tscn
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
	_test_catalog()
	_test_trophies()
	_test_damage_ranges()
	_test_affinity()
	_test_storage()
	print("material tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _test_catalog() -> void:
	var defs := MaterialCatalog.all()
	_check(MaterialCatalog.IDS.size() == 130 and defs.size() == 130, "all 130 materials load (%d)" % defs.size())
	var expected := {MaterialDef.Category.METAL: 11, MaterialDef.Category.ALLOY: 4, MaterialDef.Category.MINERAL: 3, MaterialDef.Category.FUEL: 11,
		MaterialDef.Category.STONE: 4, MaterialDef.Category.GEM: 15, MaterialDef.Category.HERB: 10, MaterialDef.Category.CROP: 6,
		MaterialDef.Category.WOOD: 10, MaterialDef.Category.LEATHER: 23, MaterialDef.Category.FABRIC: 20, MaterialDef.Category.TROPHY: 13}
	for cat in expected:
		_check(MaterialCatalog.of_category(cat).size() == expected[cat], "%s count is %d (%d)" % [MaterialDef.CATEGORY_KEYS[cat], expected[cat], MaterialCatalog.of_category(cat).size()])
	var named := true
	var ids_match := true
	for def in defs:
		named = named and MaterialText.name_of(def.id) != String(def.id)
		ids_match = ids_match and def.resource_path.get_file().get_basename() == String(def.id)
	_check(named, "every material has a name")
	_check(ids_match, "every file name matches its id")
	var aff := {&"ruby": &"fire", &"onyx": &"entropic", &"orichalcum": &"item_rarity", &"scales": &"armour", &"teeth": &"speed", &"claws": &"speed", &"diamond": &"attributes", &"godseye": &"attributes", &"emerald": &"", &"blood": &"", &"granite": &""}
	for id in aff:
		_check(MaterialCatalog.get_def(id).affinity == aff[id], "%s steers %s" % [id, aff[id]])
	_check(MaterialCatalog.get_def(&"orichalcum").is_catalyst, "Orichalcum is a catalyst")
	_check(MaterialCatalog.get_def(&"coal").fuel_compatible == [&"metal"] and MaterialCatalog.get_def(&"refined_naphtha").fuel_compatible == [&"alloy"] and MaterialCatalog.get_def(&"rime_tar").fuel_compatible == [&"magical"], "fuel compatibility defaults")
	var key := MaterialCatalog.stack_key(&"teeth", 3, &"orc_grunt")
	_check(MaterialCatalog.id_of(key) == &"teeth" and MaterialCatalog.grade_of(key) == 3 and MaterialCatalog.source_of(key) == &"orc_grunt", "Trophy key round trip (%s)" % key)
	_check(MaterialCatalog.is_material(key) and MaterialCatalog.is_material(&"iron") and not MaterialCatalog.is_material(&"tempering"), "material keys are told apart from currency")
	_check(is_equal_approx(MaterialCatalog.value_of(key), Constants.TROPHY_GRADE_VALUE[3]), "a Trophy's rarity value comes from its grade")
	_check(CurrencyText.name_of(&"iron") == "Iron" and CurrencyText.name_of(key) == "Heroic Teeth", "names read through CurrencyText (%s)" % CurrencyText.name_of(key))
	_check(CurrencyText.description_of(key).contains("Orc Grunt"), "a Trophy names its source")

func _test_trophies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var grunt := load("res://data/enemies/definitions/orc_grunt.tres") as EnemyDefinition
	var golem := load("res://data/enemies/definitions/synod_aether_golem.tres") as EnemyDefinition
	var listed := true
	for i in 200:
		listed = listed and grunt.trophies.has(MaterialCatalog.id_of(Trophies.roll_for(grunt, 40, rng)))
		listed = listed and MaterialCatalog.id_of(Trophies.roll_for(golem, 40, rng)) == &"core"
	_check(listed, "Trophies drop only from their enemy's list")
	var bare := EnemyDefinition.new()
	_check(Trophies.roll_for(bare, 40, rng) == &"", "an enemy with no Trophies drops none")
	var every := true
	for path in DirAccess.get_files_at("res://data/enemies/definitions"):
		if path.ends_with(".tres"):
			var def := load("res://data/enemies/definitions/" + path) as EnemyDefinition
			for t in def.trophies:
				every = every and MaterialCatalog.get_def(t) != null and MaterialCatalog.get_def(t).is_trophy()
	_check(every, "every listed Trophy is a Trophy material")
	var low := _mean_grade(1, 5000)
	var high := _mean_grade(90, 5000)
	_check(high > low + 0.1, "grade rises with monster level (%.2f -> %.2f)" % [low, high])
	_check(high < low * 2.5, "the level lift is slight (%.2f -> %.2f)" % [low, high])

func _mean_grade(level: int, n: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var total := 0
	for i in n:
		total += Trophies.roll_grade(level, rng)
	return float(total) / n

func _test_damage_ranges() -> void:
	var by_spread: Array = []
	for t in Constants.DAMAGE_RANGE_PROFILES:
		var p: Dictionary = Constants.DAMAGE_RANGE_PROFILES[t]
		var b := DamageRangeProfile.bounds(t, 100.0)
		var avg: float = 100.0 * p["avg_mult"] * (1.0 + p["spread"] * p["floor_bias"])
		_check(is_equal_approx(DamageRangeProfile.average(t, 100.0), avg), "type %d average %.1f" % [t, avg])
		_check(is_equal_approx(b.y - b.x, 200.0 * p["avg_mult"] * p["spread"]), "type %d spread" % t)
		_check(b.x > 0.0 and b.x <= b.y, "type %d range is positive" % t)
		by_spread.append([p["spread"], DamageRangeProfile.average(t, 100.0)])
	_check(Constants.DAMAGE_RANGE_PROFILES.size() == 9, "every damage type has a profile")
	by_spread.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var falling := true
	for i in range(1, by_spread.size()):
		falling = falling and by_spread[i][1] <= by_spread[i - 1][1]
	_check(falling, "a wider spread has a lower average")

func _test_affinity() -> void:
	var blend := MaterialAffinity.blend([
		{"share": 0.8, "materials": [&"iron", &"iron"]},
		{"share": 0.4, "materials": [&"ruby"]},
		{"share": 0.2, "materials": [MaterialCatalog.stack_key(&"scales", 2, &"darkness_dragon")]},
	])
	_check(blend.has(&"fire") and blend.has(&"armour") and not blend.has(&"kinetic"), "blend collects the families present")
	_check(float(blend[&"fire"]) > float(blend[&"armour"]), "a bigger share steers harder")
	var sum := 0.0
	for k in blend:
		sum += float(blend[k])
	_check(is_equal_approx(sum, 1.0), "blend weights sum to 1")
	_check(MaterialAffinity.blend([{"share": 1.0, "materials": [&"iron"]}]).is_empty(), "unassigned materials don't steer")

func _test_storage() -> void:
	var stash := Stash.create_default()
	var tab := stash.get_tab(SlotInventory.Accepts.MATERIAL)
	_check(tab != null and tab.unlimited, "the stash has an unlimited Materials tab")
	_check(stash.affinities.get("materials") == stash.tabs.find(tab), "materials point at the Materials tab")
	_check(Stash.categories_of(&"iron") == ["materials"] and Stash.categories_of(&"tempering") == ["currency"], "materials and currency sort apart")
	_check(not stash.get_tab(SlotInventory.Accepts.CURRENCY).accepts_content(&"iron") and tab.accepts_content(&"iron") and not tab.accepts_content(&"tempering"), "each tab takes only its own kind")
	var key := MaterialCatalog.stack_key(&"hide", 1, &"dire_wolf")
	tab.add(&"iron", 150)
	tab.add(key, 3)
	tab.add(MaterialCatalog.stack_key(&"hide", 2, &"dire_wolf"), 1)
	_check(tab.count_of(&"iron") == 150 and tab.count_of(key) == 3 and tab.get_entries().size() == 4, "materials stack; different Trophy grades don't")
	var copy := Stash.from_dict(stash.to_dict())
	_check(copy.get_tab(SlotInventory.Accepts.MATERIAL).count_of(key) == 3, "materials survive a save round trip")
