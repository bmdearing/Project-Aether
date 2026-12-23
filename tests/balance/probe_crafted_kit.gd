extends Node
## Prints what an on-level crafted kit gives every 10 Area Levels: each slot
## takes the first allowed material at the loot tier for that level (the
## closest lower tier when none; Master's included), no fuel or gems. A Grand
## and a Divine kit at the same level follow, to compare tier with level.
## Run: Godot --headless --path . res://tests/balance/probe_crafted_kit.tscn --quit-after 2000

const STYLES: Array[StringName] = [&"plate", &"gambeson", &"cloth_robe", &"blade", &"caster", &"ring"]

func _ready() -> void:
	for level in [10, 20, 30, 40, 50, 60, 70, 80, 90, 100]:
		var tier := RarityScore.tier_for(level * Constants.LOOT_TIER_PER_LEVEL)
		_kit(level, tier, "on level")
		_kit(level, 1, "Grand")
		_kit(level, 7, "Divine")
	print("PROBE DONE")
	get_tree().quit()

func _kit(level: int, tier: int, label: String) -> void:
	print("== Area Level %d %s (tier %d)" % [level, label, tier])
	for id in STYLES:
		var style := StyleCatalog.get_def(id)
		if style == null:
			continue
		var picks := {}
		for slot in style.material_slots():
			var key := _pick(style, slot, tier)
			if key != &"":
				picks[slot["role"]] = key
		var plan := CraftPlan.make(style, level, picks)
		var stats := CraftResolver.stats(plan)
		var keys := stats.keys()
		keys.sort()
		var parts: PackedStringArray = []
		for k in keys:
			parts.append("%s %.1f" % [k, stats[k]])
		print("  %-10s x%.2f %s | %s" % [id, RarityScore.multiplier(CraftResolver.score(plan)), picks.values(), ", ".join(parts)])

func _pick(style: StyleDef, slot: Dictionary, tier: int) -> StringName:
	var role: StringName = slot["role"]
	if slot.get("optional", false):
		return &""
	for t in range(tier, -1, -1):
		for cat in slot["allowed_categories"]:
			for def in MaterialCatalog.all():
				if def.category_key() != cat or MaterialCatalog.tier_of(def.id) != t:
					continue
				if style.allows(role, def) and not def.benefits_for(style.benefit_role(role, def)).is_empty():
					return def.id
	return &""
