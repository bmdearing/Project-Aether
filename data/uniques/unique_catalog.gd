extends RefCounted
class_name UniqueCatalog
## Every Unique and Mythic item. Each sits on one fixed `base_item` of
## `base_type` (an Item.get_item_type() key), so its level requirement and
## defence type never change; world drops below that base's item level
## skip it. It has a fixed name, flavour and modifier list. A modifier is
## [stat_key, min, max, text]: ordinary stat keys feed the usual stat totals,
## `unique_*` keys are mechanics read by UniqueEffects. Values roll between
## min and max; text takes the rolled value through "%d" (unsigned: the
## text carries the sign, e.g. "%d%% reduced Attack Speed" for -25).
##
## 2026-12-18: every unique but the Band of Wishes was retired until unique
## power grades are rethought. The `unique_*` mechanics in UniqueEffects and
## the Time Stop / Elemental Aether conduit stances stay in the code for the
## redesign; nothing uses them until a new entry does.
##
## corrupted_only entries never drop and nothing makes them for now (the
## Transcendent corruption result was retired). "any" fits every gear slot.
## "boss": a Pinnacle.BOSSES id; the unique only drops from that boss, at
## "boss_chance" per kill, never as a world drop. Without it, a unique is a
## world drop.

const DEFS := [
	{
		"id": "band_of_wishes", "name": "Band of Wishes", "rarity": Constants.ItemRarity.MYTHIC,
		"base_type": "ring", "base_item": "res://data/items/instances/iron_ring.tres", "weight": 100.0, "no_implicits": true,
		"flavor": "Every wish it grants, you already owned.",
		"mods": [
			["unique_reflect_ring", 1.0, 1.0, "Reflects the modifiers of your other Ring"],
		],
	},
]

static func get_def(id: String) -> Dictionary:
	for def in DEFS:
		if def["id"] == id:
			return def
	return {}

## Unique Slates: SlateRoller.roll() swaps one in for UNIQUE_SLATE_CHANCE of
## Slate drops (times Item Rarity, at most UNIQUE_SLATE_CHANCE_CAP). Modifiers
## are [stat_key, min, max, text] like gear uniques and reach the character
## through the Fate Board.
const UNIQUE_SLATE_CHANCE := 0.015
const UNIQUE_SLATE_CHANCE_CAP := 0.1
const SLATE_DEFS := [
	{
		"id": "brimming_edge", "name": "The Brimming Edge", "tag": Constants.DamageType.KINETIC, "weight": 100.0,
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
		"flavor": "A full mind makes a heavy blade.",
		"mods": [["mana_as_weapon_damage", 4.0, 6.0, "Gain %d%% of your maximum Mana as added Weapon Damage"]],
	},
	{
		"id": "wellspring_codex", "name": "The Wellspring Codex", "tag": Constants.DamageType.AETHERIC, "weight": 100.0,
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
		"flavor": "Every page drinks from the same well.",
		"mods": [["mana_as_spell_damage", 4.0, 6.0, "Gain %d%% of your maximum Mana as added Spell Damage"]],
	},
	{
		"id": "mindward_seal", "name": "The Mindward Seal", "tag": Constants.DamageType.AETHERIC, "weight": 100.0,
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
		"flavor": "Let the blow land on thought instead of flesh.",
		"mods": [["damage_from_mana", 40.0, 40.0, "%d%% of Damage is taken from Mana before Life"]],
	},
]
