extends Resource
class_name Item
## Shared base for equippable gear (Section 13 Equipment Slots, Section 18
## Item Rarity & Affixes). Used directly for Amulet/Belt/Ring - Section 25
## calls accessories "single tier items... implicit is the item identity",
## no extra mechanical fields needed beyond what's here. Armor/Shield/Weapon
## extend this for their category-specific stats.
##
## Gear has no rolled modifiers: a base carries its implicits, and Uniques,
## Mythics and corruption add their own lines.

@export var item_id: String
@export var display_name: String
@export var rarity: Constants.ItemRarity = Constants.ItemRarity.COMMON
## Gear below Unique: its tier on the crafted ladder and the materials'
## rarity score behind it (RarityScore).
@export var crafted_rarity: Constants.CraftedRarity = Constants.CraftedRarity.BASIC
@export var rarity_score: float = 0.0
## Crafted gear: the style it was made from, and its materials (stack key ->
## units, fuel left out) for Salvage.
@export var crafted_style: StringName = &""
@export var craft_materials: Dictionary = {}
## Crafted gear: what each part gave (CraftResolver.parts), for the Alt card.
@export var craft_parts: Array = []
@export var equip_slot: Constants.EquipmentSlot
## Socket count and its cap (Constants.MAX_SOCKETS_BY_CATEGORY). Nothing goes
## in a socket yet: they become gem enhancement slots with crafting.
@export var max_sockets: int = 0
@export var sockets: int = 0
## 0 to Constants.QUALITY_CAP, raised by the Orb of Tempering. On a weapon
## each point is 1% more weapon damage (Weapon.get_quality_multiplier()).
@export var quality: int = 0
## Extra room above Constants.QUALITY_CAP (the Tempered Limit corruption).
@export var quality_cap_bonus: int = 0

func get_quality_cap() -> int:
	return Constants.QUALITY_CAP + quality_cap_bonus
## Overrides the derived type key (see get_item_type()).
@export var item_type: StringName = &""
@export var affixes: Array[ItemAffix] = []
@export var flavor_text: String = ""
## Set on Uniques and Mythics: their UniqueCatalog id.
@export var unique_id: String = ""
## Monster Infrequent perks: PerkCatalog id -> rolled value, at most
## MonsterInfrequent.MAX_PERKS. Separate from affixes.
@export var perks: Dictionary = {}

## Card, beam and grid colour: green for a Monster Infrequent, else the rarity's.
func display_color() -> Color:
	if not perks.is_empty():
		return Constants.MONSTER_INFREQUENT_COLOR
	if uses_crafted_rarity():
		return Constants.CRAFTED_RARITY_COLOR.get(crafted_rarity, Color.WHITE)
	return Constants.ITEM_RARITY_COLOR.get(rarity, Color.WHITE)

## Gear below Unique shows its crafted tier instead of ItemRarity.
func uses_crafted_rarity() -> bool:
	return rarity < Constants.ItemRarity.UNIQUE and is_equipment()

## Stone of Vharos. is_corrupted records that a Stone was used; is_craftable
## goes false with it and blocks a second corruption.
@export var is_corrupted: bool = false
@export var is_craftable: bool = true

## Trash: sold automatically when the Gear Shop opens. Favored: can't be
## sold and is left off the shop's sell list. Toggled by hovering it in a
## grid and pressing mark_trash / mark_favored.
enum Mark { NONE, TRASH, FAVORED }
@export var mark: Mark = Mark.NONE

## Section 25's real per-tier data (user request 2026-08-30: build the
## actual tiered base-type system, not just one representative item per
## type). item_level is the tier's authored "Level" column - the
## character/area level at which this exact base becomes the best
## available. base_line_id groups every tier of one doc "Line" (e.g.
## "rapier_line1") so ItemRoller can pick the single highest-item_level
## tier within a line that's still <= the roll's target level, instead of
## treating all ~750 generated tiers as independent candidates. Empty
## string (every hand-authored pre-existing base item) means "not part of
## a tiered line" - always its own standalone candidate, gated only by
## its own item_level (which defaults to 1, i.e. always available).
@export var item_level: int = 1
@export var base_line_id: String = ""
## A rolled item's base tier level, which sets its requirements; item_level
## is then the level it dropped at. 0 = same as item_level (bases, old saves).
@export var base_level: int = 0

func requirement_level() -> int:
	return base_level if base_level > 0 else item_level

## Equip gate (user request 2026-08-30, invented - no doc-sourced
## requirement system exists). item_level doubles as the level
## requirement (the same field ItemRoller's drop-tier selection already
## reads) rather than a separate field - one number, one meaning.
## stat_requirement is -1 for "none" (every pre-Section-25 hand-authored
## item, and every generated throwable - no single governing stat to
## require). See EquipmentComponent._requirement_block_reason().
##
## STILL the real, ENFORCED equip gate - unchanged by the 4 fields below.
@export var stat_requirement: Constants.Stat = -1
@export var stat_requirement_value: float = 0.0

## Patch v3.8d, DISPLAY ONLY for now (explicitly not wired into
## EquipmentComponent._requirement_block_reason() this pass - "enforcement
## is a separate pass" per the brief). A second, more lenient level gate
## plus up to two simultaneous stat gates (item_level/stat_requirement
## above can only express ONE stat) - tools/repair_item_requirements.gd
## populates these from item_level via the brief's own tier tables.
## level_requirement intentionally reads LOWER than item_level for every
## bracket except the last (item_level 91 -> level_requirement 92, per the
## brief's own table) - the two numbers are independent and will keep
## disagreeing with whatever EquipmentComponent actually enforces until a
## future pass repoints enforcement at these fields (flagged to the user).
@export var level_requirement: int = 1
@export var strength_requirement: int = 0
@export var agility_requirement: int = 0
@export var intellect_requirement: int = 0

func get_all_affixes() -> Array[ItemAffix]:
	return affixes

## This item's own modifiers for `key`, summed.
func own_affix_total(key: String) -> float:
	var total := 0.0
	for affix in affixes:
		if affix.key() == key:
			total += affix.value
	return total

## A defence ("armor", "evasion", "ward") with this item's own flat and
## increased modifiers applied - the value its card shows.
func get_local_defence(defence: String) -> float:
	var base: Variant = get(defence + "_value")
	var hybrid := {}
	for affix in affixes:
		if affix.key() == "hybrid_defense_life":
			EquipmentComponent._add_hybrid_defense(hybrid, self, affix.value)
	var flat: float = own_affix_total("flat_" + defence) + float(hybrid.get("flat_" + defence, 0.0))
	# Quality (Tempering): 1% more base defence per point.
	var quality_base := (float(base) if base != null else 0.0) * (1.0 + quality / 100.0)
	return (quality_base + flat) * (1.0 + own_affix_total("increased_" + defence) / 100.0)

## The item's own modifiers, and for the Band of Wishes the other ring's too:
## what the stat totals read.
func get_effective_affixes() -> Array[ItemAffix]:
	if reflect_source == null:
		return affixes
	var all: Array[ItemAffix] = affixes.duplicate()
	all.append_array(reflect_source.affixes)
	return all

## "unique_fixed_sockets" pins the socket count (Blade of Runes).
const FIXED_SOCKETS_KEY := "unique_fixed_sockets"

## Sockets this item always has, or 0 when they can change.
func fixed_sockets() -> int:
	return int(own_affix_total(FIXED_SOCKETS_KEY))

## Band of Wishes: copies the other equipped ring (set by EquipmentComponent).
const REFLECT_RING_KEY := "unique_reflect_ring"
var reflect_source: Item

func reflects_other_ring() -> bool:
	return affixes.any(func(a: ItemAffix): return a.stat_key == REFLECT_RING_KEY)

## Whether this is jewellery (rings, amulets, belts).
func is_jewellery() -> bool:
	return equip_slot in [Constants.EquipmentSlot.RING, Constants.EquipmentSlot.AMULET, Constants.EquipmentSlot.BELT]

## Lenses, Figments, Skill Tomes and crafting currency are Items too, but
## never equipped - their equip_slot is left at the default (HELMET), so
## nothing may read it as a real slot.
func is_equipment() -> bool:
	if self is Lens or self is FigmentItem or self is SkillTome or self is StyleRecipe or self is MasterPlans or self is InventoryBag:
		return false
	return not Constants.CRAFTING_CONSUMABLE_IDS.has(item_id)

## Quivers and pouches (v5.12): offhand items for ranged weapons that sit
## beside even a two-handed one. A quiver fits a bow or crossbow, a pouch any
## gun; neither fits anything else.
func is_ranged_offhand() -> bool:
	return item_type == &"quiver" or item_type == &"pouch"

func fits_weapon(weapon: Weapon) -> bool:
	if weapon == null or not weapon.is_ranged or weapon.is_throwing():
		return false
	var archery := weapon.ammo_type == Constants.AmmoType.ARROW or weapon.ammo_type == Constants.AmmoType.CROSSBOW_BOLT
	return archery if item_type == &"quiver" else not archery

## snake_case type key used by modifier item_types and icon art: weapon_type for weapons, the base line for
## shields, the slot for gear, and a category for non-equipment.
func get_item_type() -> StringName:
	if item_type != &"":
		return item_type
	if self is Lens:
		return &"lens"
	if self is FigmentItem:
		return &"figment"
	if self is SkillTome:
		return &"skill_tome"
	if not is_equipment():
		return &"currency"
	if self is Weapon:
		return StringName(String(get("weapon_type")).to_lower().replace(" ", "_"))
	if self is Shield and base_line_id != "":
		var regex := RegEx.create_from_string("_line\\d+$")
		return StringName(regex.sub(base_line_id, ""))
	match equip_slot:
		Constants.EquipmentSlot.HELMET: return &"helmet"
		Constants.EquipmentSlot.BODY_ARMOUR: return &"body_armour"
		Constants.EquipmentSlot.GLOVES: return &"gloves"
		Constants.EquipmentSlot.BOOTS: return &"boots"
		Constants.EquipmentSlot.AMULET: return &"amulet"
		Constants.EquipmentSlot.BELT: return &"belt"
		Constants.EquipmentSlot.RING: return &"ring"
		Constants.EquipmentSlot.OFFHAND: return &"shield"
	return &""
