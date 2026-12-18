extends RefCounted
class_name Damascus
## Damascus billets: two different metals folded together at the Forge. A
## billet is a material stacked under "damascus~<folds>~<metal>~<metal>"
## (metals sorted, so iron+silver and silver+iron stack together). In a
## style's main slot it counts as both metals, each at DAMASCUS_LAYER_SHARE
## of the slot; every fold raises the main's benefits and the craft's
## chance to fail.

const ID := &"damascus"
const SEP := "~"

## One fold recipe: a unit of each metal and `folds` fuel per pair, times
## `pairs`; each pair makes BILLETS_PER_PAIR billets.
class Fold:
	var first: StringName = &""
	var second: StringName = &""
	var folds: int = 1
	var fuel: StringName = &""
	var pairs: int = 1

## ---- Stack keys ----------------------------------------------------------

static func key(a: StringName, b: StringName, folds: int) -> StringName:
	var metals := [String(MaterialCatalog.id_of(a)), String(MaterialCatalog.id_of(b))]
	metals.sort()
	return StringName(SEP.join([String(ID), str(folds), metals[0], metals[1]]))

static func is_billet(k) -> bool:
	return (k is StringName or k is String) and String(k).begins_with(String(ID) + SEP)

static func _parts(k) -> PackedStringArray:
	var p := String(k).split(SEP)
	return p if p.size() == 4 else PackedStringArray()

static func folds_of(k) -> int:
	var p := _parts(k)
	return int(p[1]) if is_billet(k) and not p.is_empty() else 0

static func metals_of(k) -> Array[StringName]:
	var result: Array[StringName] = []
	var p := _parts(k)
	if is_billet(k) and not p.is_empty():
		result.append(StringName(p[2]))
		result.append(StringName(p[3]))
	return result

## Benefits multiplier of a billet's main layers.
static func ceiling(k) -> float:
	return 1.0 + Constants.DAMASCUS_FOLD_CEILING * folds_of(k)

## ---- The fold recipe ----------------------------------------------------

## Metals and alloys fold; a billet can't be folded again.
static func foldable(def: MaterialDef) -> bool:
	return def != null and def.id != ID and (def.category == MaterialDef.Category.METAL or def.category == MaterialDef.Category.ALLOY)

static func is_fuel(def: MaterialDef) -> bool:
	return def != null and def.category == MaterialDef.Category.FUEL

static func output(fold: Fold) -> StringName:
	return key(fold.first, fold.second, fold.folds)

static func made(fold: Fold) -> int:
	return Constants.DAMASCUS_BILLETS_PER_PAIR * fold.pairs

## Stack key -> units the fold consumes.
static func needed(fold: Fold) -> Dictionary:
	var result := {}
	for k in [fold.first, fold.second]:
		if k != &"":
			result[k] = int(result.get(k, 0)) + fold.pairs
	if fold.fuel != &"":
		result[fold.fuel] = int(result.get(fold.fuel, 0)) + fold.folds * Constants.DAMASCUS_FOLD_FUEL * fold.pairs
	return result

## The most pairs the source can pay for (0 when short or incomplete).
static func max_pairs(fold: Fold, source: MaterialSource) -> int:
	if fold.first == &"" or fold.second == &"" or fold.fuel == &"":
		return 0
	var best := mini(source.count(fold.first), source.count(fold.second))
	return mini(best, source.count(fold.fuel) / maxi(fold.folds * Constants.DAMASCUS_FOLD_FUEL, 1))

## Why the fold can't be done, or "".
static func error(fold: Fold, progress: CraftingProgress, source: MaterialSource) -> String:
	if fold.first == &"" or fold.second == &"":
		return "Pick two metals to fold."
	if MaterialCatalog.id_of(fold.first) == MaterialCatalog.id_of(fold.second):
		return "Damascus needs two different metals."
	for k in [fold.first, fold.second]:
		if not foldable(MaterialCatalog.def_of(k)):
			return "%s can't be folded." % MaterialCatalog.name_of(k)
		if MaterialCatalog.is_master(k) and not progress.has_upgrade(&"forge"):
			return "%s is a Master's material: needs the Forge's Master's workbench." % MaterialCatalog.name_of(k)
	if fold.fuel == &"":
		return "Folding needs fuel."
	if not is_fuel(MaterialCatalog.def_of(fold.fuel)):
		return "%s isn't a fuel." % MaterialCatalog.name_of(fold.fuel)
	if fold.folds < 1 or fold.folds > Constants.DAMASCUS_MAX_FOLDS:
		return "Between 1 and %d folds." % Constants.DAMASCUS_MAX_FOLDS
	if fold.pairs < 1:
		return "Fold at least one pair."
	var need := needed(fold)
	for k in need:
		if source.count(k) < int(need[k]):
			return "Need %d %s (have %d)." % [need[k], MaterialCatalog.name_of(k), source.count(k)]
	return ""

## Consumes the inputs and adds the billets. Folding never fails.
## Returns {ok, error, made: {key: n}, lost: {key: n}}.
static func fold(f: Fold, progress: CraftingProgress, source: MaterialSource) -> Dictionary:
	var why := error(f, progress, source)
	if why != "":
		return {"ok": false, "error": why}
	var need := needed(f)
	for k in need:
		source.remove(k, need[k])
	var out := output(f)
	source.add(out, made(f))
	return {"ok": true, "made": {out: made(f)}, "lost": need}
