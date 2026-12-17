extends Item
class_name Lens
## Socketed into a Slate's socket (Slate.lenses), never into gear, and
## freely removable. Its radius modifier changes the Slates within `radius`
## tiles of its host on the Fate Board (FateBoard.lens_effects_at()); its
## modifiers (LensModifierPool) count as the character's while the host Slate
## is placed.

const LENS_NAME := "Lens"
## Radius in tiles -> size word in the name.
const SIZE_NAMES := {2: "Small", 3: "Medium", 4: "Large"}

@export var radius: int = 2
## LensRoller.RADIUS_MODS id.
@export var radius_mod: String = ""
@export var radius_value: float = 0.0
## Damage type for tag-specific radius modifiers, -1 otherwise.
@export var radius_tag: int = -1
## Ability id an "ability_levels" Lens (Omnipotent) grants levels to.
@export var granted_ability: String = ""

## The radius modifier as card text: "Fire Slates in radius have 30% stronger modifiers".
func get_affix_limits() -> Vector2i:
	return Constants.AFFIX_LIMITS_LENS.get(rarity, Vector2i.ZERO)

func get_total_limit() -> int:
	var limits := get_affix_limits()
	return limits.x + limits.y

func radius_text() -> String:
	var def := radius_def()
	if def.is_empty():
		return ""
	if radius_mod == "star_gifts":
		return "Slates in radius gain " + FateStars.bonus_text(FateStars.gift_of(self), radius_tag)
	if radius_mod == "ability_levels":
		return "+%d to Level of %s" % [roundi(radius_value), TomeRoller.ability_name(granted_ability)]
	var tag_name: String = Constants.DAMAGE_TYPE_NAME.get(radius_tag, "")
	return String(def["text"]).replace("{tag}", tag_name).replace("{v}", str(roundi(radius_value)))

func radius_def() -> Dictionary:
	return LensRoller.RADIUS_MODS.get(radius_mod, LensRoller.UNIQUE_RADIUS_MODS.get(radius_mod, {}))

## The one Star this Lens fits (it never goes in a Slate), or -1 for any.
func star_only() -> int:
	return int(radius_def().get("star_only", -1))
