extends RefCounted
class_name ModRange
## Tierless modifier values. Every rolled modifier has one continuous range,
## from its lowest value anywhere to the best its item's level allows, and
## its value can land anywhere in that range: no gaps, no tier labels. Item
## level decides how high a line can go.
##
## The old tier ladder still exists underneath as bands: rolling, Item Rarity
## and crafts (Ascend) pick a band by weight, then spread() maps the value onto
## the band's stretch of the continuous range. Band k runs from band k+1's top
## to its own top, so the bands tile the range end to end. ItemAffix.tier keeps
## the band for crafting; cards show the item-level range and how high in it
## the roll landed instead.

## Roll shape: a position in a range is u^SKEW (u uniform), so low and middle
## rolls are common and the top is rare. Item Rarity flattens and then tilts it.
const SKEW := 1.35

## A position in [0, 1] for a roll at this Item Rarity (1.0 = none).
static func skewed(rarity: float = 1.0, rng: RandomNumberGenerator = null) -> float:
	var u := rng.randf() if rng else randf()
	var exponent := SKEW / (1.0 + maxf(rarity - 1.0, 0.0) * 0.6)
	return pow(u, exponent)

## The bands of a rolled modifier, best (1) first, or [] without tier data.
static func bands(affix: ItemAffix, slot: int = -1) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if affix.tier <= 0 or affix.is_implicit or FlatDamage.is_flat_key(affix.stat_key):
		return out
	var count := ItemRoller.tier_count_for(affix)
	for k in range(1, count + 1):
		var r := ItemRoller.tier_range_for(affix, k, slot)
		if r.x < 0.0:
			return [] as Array[Vector2]
		out.append(r)
	return out

## Band k's stretch of the continuous range (gapless: from the next band's top).
static func segment(b: Array[Vector2], k: int) -> Vector2:
	var hi := b[k - 1].y
	var lo := b[k].y if k < b.size() else b[k - 1].x
	return Vector2(minf(lo, hi), hi)

## Maps a band-rolled value onto its band's continuous stretch and sets the
## range shown on the card: the lowest value anywhere up to the best the
## item's level allows. level <= 0 keeps the cap at the modifier's own band.
## Leaves the modifier alone when its band can't be found or doesn't hold
## its value (jewels and Lenses scale their own tables).
static func spread(affix: ItemAffix, level: int, slot: int = -1) -> void:
	var b := bands(affix, slot)
	if b.is_empty():
		return
	var k := clampi(affix.tier, 1, b.size())
	var band := b[k - 1]
	var slack := maxf(absf(band.y) * 0.02, 0.51)
	if affix.value < band.x - slack or affix.value > band.y + slack:
		return
	var p := inverse_lerp(band.x, band.y, affix.value) if band.y > band.x else 1.0
	var seg := segment(b, k)
	var value := lerpf(seg.x, seg.y, clampf(p, 0.0, 1.0))
	affix.value = roundf(value) if ItemRoller.has_levelled_tiers(affix.stat_key) else value
	affix.value_min = b[b.size() - 1].x
	var best := k if level <= 0 else mini(_best_band(affix, level, b.size()), k)
	affix.value_max = maxf(b[best - 1].y, affix.value)
	_describe(affix)

## Best band an item of `level` can roll for this modifier.
static func _best_band(affix: ItemAffix, level: int, count: int) -> int:
	for k in range(1, count + 1):
		if ItemRoller.tier_level_of(affix, k) <= level:
			return k
	return count

## Rewrites the line's text from its template, without a tier.
static func _describe(affix: ItemAffix) -> void:
	var template := CraftingResolver._template_for(affix)
	if template != "":
		affix.description = ItemRoller.describe_value(template, affix.stat_key, affix.value)

## How high in its range a roll sits, 0-100 (cards show it in place of a tier).
static func roll_percent(affix: ItemAffix) -> int:
	if affix.value_high > 0.0:
		var lo := inverse_lerp(affix.value_min, affix.value_max, affix.value) if affix.value_max > affix.value_min else 1.0
		var hi := inverse_lerp(affix.value_high_min, affix.value_high_max, affix.value_high) if affix.value_high_max > affix.value_high_min else 1.0
		return roundi(clampf((lo + hi) * 0.5, 0.0, 1.0) * 100.0)
	if affix.value_max <= affix.value_min:
		return -1
	return roundi(clampf(inverse_lerp(affix.value_min, affix.value_max, affix.value), 0.0, 1.0) * 100.0)

## Rerolls a modifier's value without changing its band (the Settle craft):
## within its band's stretch, or its shown range when it has no bands. Flat
## damage rerolls both ends.
static func settle(affix: ItemAffix, rng: RandomNumberGenerator, slot: int = -1) -> void:
	if affix.value_high > 0.0:
		affix.value = roundf(rng.randf_range(affix.value_min, affix.value_max))
		affix.value_high = maxf(roundf(rng.randf_range(affix.value_high_min, affix.value_high_max)), affix.value + 1.0)
		return
	var b := bands(affix, slot)
	var r := Vector2(affix.value_min, affix.value_max)
	if not b.is_empty():
		r = segment(b, clampi(affix.tier, 1, b.size()))
	affix.value = rng.randf_range(r.x, r.y)
	if ItemRoller.has_levelled_tiers(affix.stat_key):
		affix.value = roundf(affix.value)
