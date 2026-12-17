extends RefCounted
class_name MaterialAffinity
## Affinity steering: each material pushes its family; a broad lean pushes a
## lean key ("lean_physical" etc.) more weakly. A recipe blends them by slot
## share, the way RarityScore averages values.

const LEAN_KEYS: Array[StringName] = [&"lean_physical", &"lean_elemental", &"lean_esoteric", &"lean_defence", &"lean_utility"]

## slots: Array of {share: float, materials: Array[StringName stack keys]}.
## Returns family -> weight, normalised to sum 1 (empty when nothing steers).
static func blend(slots: Array) -> Dictionary:
	var totals := {}
	for slot: Dictionary in slots:
		var keys: Array = slot.get("materials", [])
		if keys.is_empty():
			continue
		var per_unit: float = float(slot.get("share", 0.0)) / keys.size()
		for key in keys:
			var def := MaterialCatalog.def_of(key)
			if def == null:
				continue
			if def.affinity != &"":
				totals[def.affinity] = float(totals.get(def.affinity, 0.0)) + per_unit * Constants.AFFINITY_STRONG
			if def.broad_lean != MaterialDef.BroadLean.NONE:
				var lean := LEAN_KEYS[def.broad_lean]
				totals[lean] = float(totals.get(lean, 0.0)) + per_unit * Constants.AFFINITY_BROAD
	var sum := 0.0
	for k in totals:
		sum += float(totals[k])
	if sum > 0.0:
		for k in totals:
			totals[k] = float(totals[k]) / sum
	return totals
