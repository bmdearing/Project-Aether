extends Jewel
class_name Gem
## A socketable gem. Unlike a Jewel it rolls nothing: its kind and grade fix
## its bonus, and that bonus depends on what it's set in - gear (weapons,
## armour, shields) or jewellery (rings, amulets, belts). Five grades, from
## Cracked to Perfect; the middle grade is just the gem's name. Gems are
## currency: nothing can craft, corrupt, siphon or recombine them.

enum Kind { SAPPHIRE, RUBY, EMERALD, OPAL, TOPAZ, DIAMOND, IOLITE, TOURMALINE, JASPER, ONYX, AGATE, LAPIS }

const GRADE_COUNT := 5
const GRADE_NAMES: Array[String] = ["Cracked", "Flawed", "", "Flawless", "Perfect"]
## Area Level each grade starts dropping at.
const GRADE_LEVELS: Array[int] = [1, 18, 36, 56, 74]

@export var kind: int = Kind.SAPPHIRE
@export var grade: int = 1

## Per kind: name, colour, and the gear / jewellery bonus. A bonus is
## [stat_key, card text, values by grade]; a damage-type gem's jewellery bonus
## is flat added damage instead ("flat": its damage type, FlatDamage profile).
const TYPE_PERCENT: Array[float] = [6.0, 10.0, 14.0, 19.0, 25.0]
const DATA := {
	Kind.SAPPHIRE: {"name": "Sapphire", "color": Color(0.25, 0.45, 1.0), "type": Constants.DamageType.COLD},
	Kind.RUBY: {"name": "Ruby", "color": Color(0.95, 0.15, 0.2), "type": Constants.DamageType.FIRE},
	Kind.TOPAZ: {"name": "Topaz", "color": Color(1.0, 0.82, 0.2), "type": Constants.DamageType.LIGHTNING},
	Kind.OPAL: {"name": "Opal", "color": Color(0.92, 0.9, 0.86), "type": Constants.DamageType.PALE},
	Kind.DIAMOND: {"name": "Diamond", "color": Color(0.85, 0.97, 1.0), "type": Constants.DamageType.PIERCING},
	Kind.IOLITE: {"name": "Iolite", "color": Color(0.5, 0.3, 0.85), "type": Constants.DamageType.ENTROPIC},
	Kind.TOURMALINE: {"name": "Tourmaline", "color": Color(0.2, 0.75, 0.95), "type": Constants.DamageType.AETHERIC},
	Kind.JASPER: {"name": "Jasper", "color": Color(0.8, 0.35, 0.15), "type": Constants.DamageType.EXPLOSIVE},
	Kind.ONYX: {"name": "Onyx", "color": Color(0.3, 0.3, 0.33), "type": Constants.DamageType.KINETIC},
	Kind.EMERALD: {"name": "Emerald", "color": Color(0.15, 0.8, 0.35),
		"gear": ["crit_chance_increased", "+%d%% increased Critical Strike Chance", [8.0, 13.0, 18.0, 24.0, 32.0]],
		"jewellery": ["crit_damage_increased", "+%d%% increased Critical Strike Damage", [6.0, 10.0, 14.0, 19.0, 25.0]]},
	Kind.AGATE: {"name": "Agate", "color": Color(0.85, 0.55, 0.4),
		"gear": ["attack_speed", "+%d%% increased Attack Speed", [3.0, 4.0, 6.0, 8.0, 10.0]],
		"jewellery": ["cast_speed", "+%d%% increased Cast Speed", [3.0, 4.0, 6.0, 8.0, 10.0]]},
	Kind.LAPIS: {"name": "Lapis", "color": Color(0.12, 0.25, 0.7),
		"gear": ["dot_multiplier", "+%d%% to Damage over Time Multiplier", [3.0, 5.0, 7.0, 10.0, 13.0]],
		"jewellery": ["ailment_tick_rate", "Damaging Ailments deal damage %d%% faster", [3.0, 5.0, 7.0, 9.0, 12.0]]},
}
## A gem's flat damage is this share of a ring's added damage at its grade's level.
const FLAT_SHARE := 0.6

static func make(p_kind: int, p_grade: int) -> Gem:
	var gem := Gem.new()
	gem.kind = p_kind
	gem.grade = clampi(p_grade, 1, GRADE_COUNT)
	gem.rarity = Constants.ItemRarity.UNCOMMON
	gem.is_craftable = false
	gem.item_level = GRADE_LEVELS[gem.grade - 1]
	gem.item_id = "gem_%s_%d_%d" % [String(DATA[p_kind]["name"]).to_lower(), gem.grade, randi()]
	gem.display_name = gem.gem_name()
	return gem

## "Cracked Ruby", "Ruby", "Perfect Ruby".
func gem_name() -> String:
	var prefix := GRADE_NAMES[clampi(grade, 1, GRADE_COUNT) - 1]
	var base: String = DATA[kind]["name"]
	return base if prefix == "" else "%s %s" % [prefix, base]

func socket_color() -> Color:
	return DATA[kind]["color"]

## Gems are currency: shown in their own colour, not a rarity colour.
func display_color() -> Color:
	return socket_color()

func get_total_limit() -> int:
	return 0

## The bonus this gem gives set in `host` (gear or jewellery).
func affixes_for(host: Item) -> Array[ItemAffix]:
	return [bonus(host != null and host.is_jewellery())]

func bonus(in_jewellery: bool) -> ItemAffix:
	var entry: Dictionary = DATA[kind]
	var g := clampi(grade, 1, GRADE_COUNT) - 1
	var affix := ItemAffix.new()
	affix.affix_id = "gem_%d_%s" % [kind, "jewellery" if in_jewellery else "gear"]
	affix.is_prefix = true
	if entry.has("type"):
		var type: int = entry["type"]
		if in_jewellery:
			var r := FlatDamage.range_at(type, GRADE_LEVELS[g] + 8, false)
			affix.stat_key = FlatDamage.global_key(type)
			affix.value = maxf(roundf(r["lo_max"] * FLAT_SHARE), 1.0)
			affix.value_high = maxf(roundf(r["hi_max"] * FLAT_SHARE), affix.value + 1.0)
			affix.damage_type = type
			affix.description = FlatDamage.text(type, affix.value, affix.value_high, false)
		else:
			affix.stat_key = StatKeys.type_damage_key(type)
			affix.value = TYPE_PERCENT[g]
			affix.description = "+%d%% increased %s Damage" % [roundi(affix.value), Constants.DAMAGE_TYPE_NAME[type]]
		return affix
	var line: Array = entry["jewellery" if in_jewellery else "gear"]
	affix.stat_key = line[0]
	affix.value = (line[2] as Array)[g]
	affix.description = String(line[1]) % roundi(affix.value)
	return affix

## Rolls a gem for a drop at `area_level`: any kind, the best grade the level
## allows weighted down so lower grades stay common.
static func roll(area_level: int) -> Gem:
	var allowed := 1
	for i in GRADE_COUNT:
		if area_level >= GRADE_LEVELS[i]:
			allowed = i + 1
	var weights: Array[float] = []
	var total := 0.0
	for i in allowed:
		# The newest grade is rarest; older ones fade as the level climbs past them.
		var w := 1.0 if i == allowed - 1 else 2.0 / float(allowed - i)
		weights.append(w)
		total += w
	var pick := randf() * total
	var grade_pick := allowed
	for i in allowed:
		pick -= weights[i]
		if pick < 0.0:
			grade_pick = i + 1
			break
	return make(randi() % Kind.size(), grade_pick)
