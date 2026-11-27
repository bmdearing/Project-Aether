extends Node
## Prints each slot's craftable modifier pool: size, prefix/suffix split, the
## odds an unfocused Siphon add lands Tier 1 / Tier 1-2, and family sizes.
## Run: Godot --headless --path . res://tests/mod_pool/dump_mod_pool.tscn --quit-after 600

const SLOTS := {0: "Helmet", 1: "Body", 2: "Gloves", 3: "Boots", 6: "Shield", 9: "Amulet", 10: "Belt", 11: "Ring", 4: "Weapon"}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	for level in [83, 40]:
		print("=== item level %d ===" % level)
		for slot: int in SLOTS:
			var item := ItemRoller._pick_base_item(level, func(i: Item) -> bool: return i.equip_slot == slot and (slot == 4) == (i is Weapon) and not (i is Jewel))
			if item == null:
				print("%s: no base" % SLOTS[slot])
				continue
			item = item.duplicate(true) as Item
			item.item_level = level
			var defs := GearModifierPool.defs_for(item)
			var pre := 0
			var suf := 0
			var focus_only := 0
			var total := 0.0
			var t1 := 0.0
			var t12 := 0.0
			var fams := {}
			var heaviest := {}
			for d in defs:
				if CraftingResolver.FOCUS_ONLY_STAT_PREFIXES.any(func(p: String) -> bool: return d.stat_key.begins_with(p)):
					focus_only += 1
					continue
				if d.affix_type == ModifierDef.AffixType.PREFIX:
					pre += 1
				else:
					suf += 1
				var dw := 0.0
				var best := 99
				for t in d.tiers:
					best = mini(best, t.tier)
				for t in d.tiers:
					total += t.weight
					dw += t.weight
					if t.tier == best:
						t1 += t.weight
					if t.tier <= best + 1:
						t12 += t.weight
				heaviest[String(d.id)] = dw
				for tag in d.tags:
					fams[tag] = int(fams.get(tag, 0)) + 1
			print("%s (%s): %d unfocused lines (%dP/%dS), %d focus-only  add: best-tier %.1f%%, top-two %.1f%%, one given line %.1f%%" % [SLOTS[slot], item.display_name, pre + suf, pre, suf, focus_only, 100.0 * t1 / total, 100.0 * t12 / total, 100.0 / (pre + suf)])
			var fam_text := []
			for f in fams:
				fam_text.append("%s:%d" % [f, fams[f]])
			print("   families: ", ", ".join(fam_text))
			if level == 83:
				var ids := heaviest.keys()
				print("   lines: ", ", ".join(ids))
	_ascend_check()
	print("DUMP DONE")

## Ascend raises one chosen line a tier, paid from boss residue, and stops at the best tier.
func _ascend_check() -> void:
	var ring := ItemRoller._pick_base_item(83, func(i: Item) -> bool: return i.equip_slot == 11).duplicate(true) as Item
	ring.item_level = 83
	var resolver := CraftingResolver.new()
	GameState.residue[Residue.BOSS] = 1000
	var add := resolver.begin(ring, &"add", &"", {Residue.REGULAR[0]: 0}, 1)
	if add.error != CraftResult.CraftError.NONE:
		GameState.residue[Residue.REGULAR[0]] = 1000
		add = resolver.begin(ring, &"add", &"", resolver.auto_payment(ring, &"add"), 1)
	add.choose(0)
	var affix: ItemAffix = CraftTarget.wrap(ring).get_explicits()[0]
	var t := CraftTarget.wrap(ring)
	var best := resolver.best_tier_of(t, affix)
	print("ascend: %s at tier %d, best %d" % [affix.stat_key, affix.tier, best])
	var steps := 0
	while steps < 10:
		var pay := resolver.auto_payment(ring, &"ascend", &"", 1, )
		var session := resolver.begin(ring, &"ascend", &"", pay, 1, 0)
		if session.error != CraftResult.CraftError.NONE:
			print("ascend stops: error %d after %d steps, tier now %d, boss residue left %d" % [session.error, steps, CraftTarget.wrap(ring).get_explicits()[0].tier, Residue.amount(Residue.BOSS)])
			break
		session.choose(0)
		steps += 1
		var now: ItemAffix = CraftTarget.wrap(ring).get_explicits()[0]
		print("  step %d: tier %d  %s" % [steps, now.tier, now.description])
	get_tree().quit()
