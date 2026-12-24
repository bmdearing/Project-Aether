extends RefCounted
class_name Consumables
## Potions, weapon oils and elixirs. They stack in the inventory like currency
## (by id), drop from monsters and barrels, and sell at the Gear Shop.
##
## Potions: quick-drink keys (use_health_potion / use_mana_potion); restore a
## share of Life or Mana over a moment.
## Oils: right-click to coat your weapons. One at a time; adds flat damage of
## its type to attacks plus a chance to inflict its ailment. Its time only
## runs down while you are in combat.
## Elixirs: right-click to drink. An hour of play time each, one of each kind
## at once; small, niche bonuses.
##
## Active oil/elixirs live on GameState (consumable_oil, consumable_elixirs)
## and are saved; ConsumableEffects (on the Player) runs them.

const OIL_COMBAT_SECONDS := 120.0
const ELIXIR_SECONDS := 3600.0
## Oil damage: this share of a ring's "Adds X to Y to Attacks" range at your level.
const OIL_DAMAGE_SCALE := 1.3

## Drops: chance per kill (before the enemy's currency reward multiplier).
const POTION_DROP_CHANCE := 0.07
const OIL_DROP_CHANCE := 0.012
const ELIXIR_DROP_CHANCE := 0.004

const DEFS := {
	&"potion_health": {"kind": "potion", "name": "Healing Draught", "restore": "life", "amount": 0.35, "over": 2.5, "price": 4,
		"color": Color(0.86, 0.2, 0.18), "glyph": "heart"},
	&"potion_mana": {"kind": "potion", "name": "Aether Draught", "restore": "mana", "amount": 0.4, "over": 2.5, "price": 4,
		"color": Color(0.3, 0.5, 0.98), "glyph": "drop"},

	&"oil_searing": {"kind": "oil", "name": "Searing Oil", "type": Constants.DamageType.FIRE, "ailment": "ignite", "chance": 15.0, "price": 14,
		"color": Color(1.0, 0.45, 0.15), "glyph": "flame"},
	&"oil_rime": {"kind": "oil", "name": "Rime Oil", "type": Constants.DamageType.COLD, "ailment": "chill", "chance": 20.0, "price": 14,
		"color": Color(0.55, 0.85, 1.0), "glyph": "snowflake"},
	&"oil_galvanic": {"kind": "oil", "name": "Galvanic Oil", "type": Constants.DamageType.LIGHTNING, "ailment": "shock", "chance": 15.0, "price": 14,
		"color": Color(0.95, 0.9, 0.4), "glyph": "bolt"},
	&"oil_bloodletter": {"kind": "oil", "name": "Bloodletter's Oil", "type": Constants.DamageType.PIERCING, "ailment": "bleed", "chance": 20.0, "price": 14,
		"color": Color(0.7, 0.12, 0.14), "glyph": "slash"},
	&"oil_aether": {"kind": "oil", "name": "Aether Oil", "type": Constants.DamageType.AETHERIC, "ailment": "aetherburn", "chance": 10.0, "price": 18,
		"color": Color(0.62, 0.45, 0.98), "glyph": "spiral"},

	&"elixir_fortune": {"kind": "elixir", "name": "Elixir of Fortune", "bonus": {"item_rarity": 15.0}, "text": "15% increased Item Rarity", "price": 40,
		"color": Color(0.95, 0.78, 0.3), "glyph": "star"},
	&"elixir_insight": {"kind": "elixir", "name": "Elixir of Insight", "bonus": {"experience_gain": 8.0}, "text": "8% more Experience from kills", "price": 40,
		"color": Color(0.55, 0.9, 0.7), "glyph": "eye"},
	&"elixir_wayfarer": {"kind": "elixir", "name": "Wayfarer's Elixir", "bonus": {"move_speed": 5.0}, "text": "5% increased Movement Speed", "price": 40,
		"color": Color(0.75, 0.9, 1.0), "glyph": "swoosh"},
	&"elixir_wick": {"kind": "elixir", "name": "Elixir of the Long Wick", "bonus": {"lantern_burn": 40.0}, "text": "Your Hip Lantern burns 40% slower", "price": 30,
		"color": Color(1.0, 0.72, 0.38), "glyph": "crescent"},

	# Not an item: a night in a bed gives it (WorldRest), on the elixirs' clock.
	&"rested": {"kind": "rest", "name": "Rested", "bonus": {"experience_gain": 10.0}, "text": "10% more Experience from kills",
		"color": Color(0.7, 0.75, 1.0), "glyph": "crescent"},
}

static func is_consumable(id) -> bool:
	return id is StringName and DEFS.has(id)

static func def_of(id: StringName) -> Dictionary:
	return DEFS.get(id, {})

static func kind_of(id: StringName) -> String:
	return String(def_of(id).get("kind", ""))

static func name_of(id: StringName) -> String:
	return String(def_of(id).get("name", String(id)))

static func color_of(id: StringName) -> Color:
	return def_of(id).get("color", Color(0.8, 0.8, 0.8))

static func ids_of_kind(kind: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in DEFS:
		if DEFS[id]["kind"] == kind:
			out.append(id)
	return out

## Copper to buy one at the Gear Shop, scaled like Tomes with your level.
static func price(id: StringName) -> int:
	return maxi(1, roundi(float(def_of(id).get("price", 5)) * AreaLevel.gold_scale(GameState.player_level)))

static func sell_price(id: StringName) -> int:
	return maxi(1, price(id) / 4)

## An oil's flat damage at `level`: Vector2(low, high).
static func oil_damage(id: StringName, level: int) -> Vector2:
	var r := FlatDamage.range_at(int(def_of(id).get("type", Constants.DamageType.FIRE)), level, true)
	var lo := (float(r["lo_min"]) + float(r["lo_max"])) * 0.5 * OIL_DAMAGE_SCALE
	var hi := (float(r["hi_min"]) + float(r["hi_max"])) * 0.5 * OIL_DAMAGE_SCALE
	return Vector2(maxf(lo, 1.0), maxf(hi, lo + 1.0))

static func description_of(id: StringName) -> String:
	var d := def_of(id)
	match String(d.get("kind", "")):
		"potion":
			var what := "Life" if d["restore"] == "life" else "Mana"
			var key := GameSettings.key_name("use_health_potion" if d["restore"] == "life" else "use_mana_potion")
			return "Restores %d%% of your %s over %.1f seconds.\nPress %s to drink." % [roundi(float(d["amount"]) * 100.0), what, float(d["over"]), key]
		"oil":
			var dmg := oil_damage(id, GameState.player_level)
			var type_name := FlatDamage.type_name(int(d["type"]))
			return "Coats your weapons: Adds %d to %d %s Damage to Attacks, %d%% chance to inflict %s.\nLasts %d seconds of combat; the time only runs while you fight. A new oil replaces the old.\nRight-click to apply." % [
				roundi(dmg.x), roundi(dmg.y), type_name, roundi(float(d["chance"])), String(d["ailment"]).capitalize(), roundi(OIL_COMBAT_SECONDS)]
		"elixir":
			return "%s for an hour of play. Drinking another of the same kind starts the hour again.\nRight-click to drink." % String(d["text"])
	return ""

## The stat bonuses the active oil and elixirs give right now: stat key -> value.
static func active_bonus() -> Dictionary:
	var out := {}
	var oil: Dictionary = GameState.consumable_oil
	if not oil.is_empty() and float(oil.get("left", 0.0)) > 0.0 and DEFS.has(StringName(oil.get("id", ""))):
		var d := def_of(StringName(oil["id"]))
		var key := FlatDamage.global_key(int(d["type"]))
		out[key] = float(oil.get("lo", 0.0))
		out[key + "_high"] = float(oil.get("hi", 0.0))
		out["ailment_chance_%s" % d["ailment"]] = float(d["chance"])
	for id in GameState.consumable_elixirs:
		if float(GameState.consumable_elixirs[id]) <= 0.0 or not DEFS.has(StringName(id)):
			continue
		var bonus: Dictionary = def_of(StringName(id)).get("bonus", {})
		for k in bonus:
			out[k] = float(out.get(k, 0.0)) + float(bonus[k])
	return out

static func bonus(key: String) -> float:
	return float(active_bonus().get(key, 0.0))

## Rolls a consumable drop for a kill; &"" for none.
static func roll_drop(reward_mult: float = 1.0) -> StringName:
	var r := randf()
	if r < ELIXIR_DROP_CHANCE * reward_mult:
		return ids_of_kind("elixir").pick_random()
	if r < (ELIXIR_DROP_CHANCE + OIL_DROP_CHANCE) * reward_mult:
		return ids_of_kind("oil").pick_random()
	if r < (ELIXIR_DROP_CHANCE + OIL_DROP_CHANCE + POTION_DROP_CHANCE) * reward_mult:
		return &"potion_health" if randf() < 0.6 else &"potion_mana"
	return &""
