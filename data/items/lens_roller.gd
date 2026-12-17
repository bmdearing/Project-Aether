extends RefCounted
class_name LensRoller
## Rolls a Lens drop: a radius (Small 2 / Medium 3 / Large 4 tiles), one
## radius modifier, and modifiers from LensModifierPool by the same rarity
## rules as Slates (count, value luck, pairing: SlateRoller.roll_rarity_modifiers).

## id -> {"text": card text ({tag}, {v}), "min"/"max": value range, "tagged": rolls a tag}
const RADIUS_MODS := {
	"amplify_tag": {"text": "{tag} Slates in radius have {v}% stronger modifiers", "min": 20.0, "max": 40.0, "tagged": true},
	"amplify_attributes": {"text": "Attribute lines of Slates in radius are {v}% stronger", "min": 20.0, "max": 40.0, "tagged": false},
	"bridge_tag": {"text": "Slates in radius also count as {tag} for chains and connections", "min": 0.0, "max": 0.0, "tagged": true},
	"free_placement": {"text": "Slates in radius can be placed without a matching connection", "min": 0.0, "max": 0.0, "tagged": false},
	"cheap": {"text": "Slates in radius cost 1 less Aether (minimum 1)", "min": 1.0, "max": 1.0, "tagged": false},
}
## Radius modifiers only unique Lenses carry, never rolled. "star_only": the
## one Star (FateStars index) the Lens fits; it can't go in a Slate. Its
## radius counts from that Star (FateStars.gift_sites()).
const UNIQUE_RADIUS_MODS := {
	"star_gifts": {"text": "Slates in radius gain one of (rolled): +10 Life, +10 Mana, 10% increased damage of one type, or 2% increased Defences", "min": 0.0, "max": 0.0, "tagged": false, "star_only": 1},
	"ability_levels": {"text": "+(1-3) to Level of one ability (rolled from every ability in the game)", "min": 1.0, "max": 3.0, "tagged": false, "star_only": 0},
}
## Chance an Aurelia kill drops Omnipotent (Aurelia._on_died()).
const OMNIPOTENT_CHANCE := 0.05
## Radius -> weight.
const RADIUS_WEIGHTS := {2: 50, 3: 35, 4: 15}

static func roll(item_level: int = 1, loot_rarity_multiplier: float = 1.0, rng: RandomNumberGenerator = null) -> Lens:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var lens := Lens.new()
	lens.item_id = "lens_rolled_%d" % rng.randi()
	lens.item_level = maxi(item_level, 1)
	lens.radius = _roll_radius(rng)
	var ids := RADIUS_MODS.keys()
	lens.radius_mod = ids[rng.randi() % ids.size()]
	var def: Dictionary = RADIUS_MODS[lens.radius_mod]
	lens.radius_value = roundf(rng.randf_range(def["min"], def["max"]))
	if def["tagged"]:
		lens.radius_tag = SlateRoller.REAL_DAMAGE_TYPES[rng.randi() % SlateRoller.REAL_DAMAGE_TYPES.size()]
	lens.display_name = "%s %s" % [Lens.SIZE_NAMES.get(lens.radius, ""), Lens.LENS_NAME]
	lens.rarity = mini(Loot.roll_rarity(loot_rarity_multiplier, rng), Constants.ItemRarity.RARE)
	add_random_modifiers(lens, mod_count(lens), rng, loot_rarity_multiplier)
	return lens

## Omnipotent: Centre Star only, +1-3 levels to one rolled ability. Drops
## corrupted so the Lenscrafter can't recut it.
static func make_omnipotent(item_level: int = 1) -> Lens:
	var lens := Lens.new()
	lens.item_id = "lens_omnipotent_%d" % randi()
	lens.unique_id = "omnipotent"
	lens.display_name = "Omnipotent"
	lens.rarity = Constants.ItemRarity.UNIQUE
	lens.item_level = maxi(item_level, 1)
	lens.radius = 0
	lens.radius_mod = "ability_levels"
	var def: Dictionary = UNIQUE_RADIUS_MODS["ability_levels"]
	lens.radius_value = randi_range(int(def["min"]), int(def["max"]))
	var ids := TomeRoller.ability_ids()
	lens.granted_ability = ids.pick_random() if not ids.is_empty() else ""
	lens.is_craftable = false
	lens.is_corrupted = true
	lens.flavor_text = "At the centre of everything, one thing above all."
	return lens

static func mod_count(lens: Lens) -> int:
	return Constants.RARITY_MOD_COUNT.get(mini(lens.rarity, Constants.ItemRarity.RARE), 0)

static func add_random_modifiers(lens: Lens, count: int, rng: RandomNumberGenerator, rarity: float = 1.0) -> void:
	var tier := mini(lens.rarity, Constants.ItemRarity.RARE)
	ModRoller.add_random(lens.affixes, LensModifierPool.defs_for(lens), count, lens.get_affix_limits(), rng,
		Constants.RARITY_VALUE_LUCK.get(tier, 1.0) * rarity, Constants.SLATE_PAIRING.get(tier, 1.0))

static func _roll_radius(rng: RandomNumberGenerator) -> int:
	var total := 0
	for w in RADIUS_WEIGHTS.values():
		total += w
	var pick := rng.randi() % total
	for r in RADIUS_WEIGHTS:
		pick -= RADIUS_WEIGHTS[r]
		if pick < 0:
			return r
	return 2
