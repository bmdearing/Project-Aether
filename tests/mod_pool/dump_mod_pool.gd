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
			var total := 0.0
			var t1 := 0.0
			var t12 := 0.0
			var fams := {}
			var heaviest := {}
			for d in defs:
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
			print("%s (%s): %d lines (%dP/%dS)  add: best-tier %.1f%%, top-two %.1f%%, one given line %.1f%%" % [SLOTS[slot], item.display_name, defs.size(), pre, suf, 100.0 * t1 / total, 100.0 * t12 / total, 100.0 / defs.size()])
			var fam_text := []
			for f in fams:
				fam_text.append("%s:%d" % [f, fams[f]])
			print("   families: ", ", ".join(fam_text))
			if level == 83:
				var ids := heaviest.keys()
				print("   lines: ", ", ".join(ids))
	print("DUMP DONE")
	get_tree().quit()
