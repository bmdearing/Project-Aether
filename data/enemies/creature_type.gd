extends RefCounted
class_name CreatureType
## What kind of creature a monster is, for "increased damage against X"
## modifiers (stat key damage_vs_<type>, percent). An EnemyDefinition can name
## its type outright; otherwise its faction decides.

const BEAST := "beast"
const AETHERIAL := "aetherial"
const UNDEAD := "undead"
const DEMON := "demon"
const HUMANOID := "humanoid"
const ALL: Array[String] = [BEAST, AETHERIAL, UNDEAD, DEMON, HUMANOID]
const NAMES := {BEAST: "Beasts", AETHERIAL: "Aetherials", UNDEAD: "Undead", DEMON: "Demons", HUMANOID: "Humanoids"}

const BY_FACTION := {
	"hollowed": UNDEAD,
	"karvis_legion": DEMON,
	"refined_aetherial": AETHERIAL,
	"veilborne": AETHERIAL,
	"directorate": HUMANOID,
	"synod": HUMANOID,
	"unchartered": HUMANOID,
	"freeholds": HUMANOID,
	"beasts": BEAST,
	"maw": AETHERIAL,
	"aether_touched": AETHERIAL,
	"orcs": HUMANOID,
}

static func of(definition: EnemyDefinition) -> String:
	if definition == null:
		return ""
	if definition.creature_type != "":
		return definition.creature_type
	return BY_FACTION.get(definition.faction, "")

static func stat_key(type: String) -> String:
	return "damage_vs_" + type

## The player's damage multiplier against this definition's creature type.
static func damage_multiplier(sheet: StatSheet, definition: EnemyDefinition) -> float:
	var type := of(definition)
	if sheet == null or type == "":
		return 1.0
	return 1.0 + sheet.get_misc_bonus(stat_key(type)) / 100.0
