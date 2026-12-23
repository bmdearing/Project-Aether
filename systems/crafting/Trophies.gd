extends RefCounted
class_name Trophies
## Trophy drops: an enemy definition lists the Trophy types it can drop; each
## drop rolls a grade, nudged upward by monster level.

const DEFINITION_DIR := "res://data/enemies/definitions/%s.tres"

## rarity_mult: Item Rarity (Loot.multipliers()), lifting every grade a little.
static func roll_grade(level: int, rng: RandomNumberGenerator = null, rarity_mult: float = 1.0) -> int:
	var weights: Array[float] = []
	var total := 0.0
	var lift := (1.0 + Constants.TROPHY_LEVEL_BIAS * maxi(level, 0)) * maxf(1.0 + Constants.TROPHY_RARITY_BIAS * (rarity_mult - 1.0), 0.1)
	lift = minf(lift, Constants.TROPHY_LIFT_MAX)
	for grade in Constants.TROPHY_GRADE_WEIGHTS.size():
		var w: float = Constants.TROPHY_GRADE_WEIGHTS[grade] * pow(lift, grade)
		weights.append(w)
		total += w
	var r := (rng.randf() if rng else randf()) * total
	for grade in weights.size():
		r -= weights[grade]
		if r <= 0.0:
			return grade
	return weights.size() - 1

## A Trophy stack key for this enemy, or &"" when it has none.
static func roll_for(definition: EnemyDefinition, level: int, rng: RandomNumberGenerator = null, rarity_mult: float = 1.0) -> StringName:
	if definition == null or definition.trophies.is_empty():
		return &""
	var pick := (rng.randi() if rng else randi()) % definition.trophies.size()
	return MaterialCatalog.stack_key(definition.trophies[pick], roll_grade(level, rng, rarity_mult), source_id(definition))

static func source_id(definition: EnemyDefinition) -> StringName:
	return StringName(definition.resource_path.get_file().get_basename())

static func source_name(source: StringName) -> String:
	var path := DEFINITION_DIR % source
	if ResourceLoader.exists(path):
		var def := load(path) as EnemyDefinition
		if def and def.display_name != "":
			return def.display_name
	return String(source).capitalize()
