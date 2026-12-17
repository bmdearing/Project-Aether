extends RefCounted
class_name ModRange
## Roll shape and roll position for modifier values.

## A position in a range is u^SKEW (u uniform), so low and middle rolls are
## common and the top is rare. Item Rarity flattens and then tilts it.
const SKEW := 1.35

## A position in [0, 1] for a roll at this Item Rarity (1.0 = none).
static func skewed(rarity: float = 1.0, rng: RandomNumberGenerator = null) -> float:
	var u := rng.randf() if rng else randf()
	var exponent := SKEW / (1.0 + maxf(rarity - 1.0, 0.0) * 0.6)
	return pow(u, exponent)

## How high in its range a roll sits, 0-100 (cards show it in place of a tier).
static func roll_percent(affix: ItemAffix) -> int:
	if affix.value_high > 0.0:
		var lo := inverse_lerp(affix.value_min, affix.value_max, affix.value) if affix.value_max > affix.value_min else 1.0
		var hi := inverse_lerp(affix.value_high_min, affix.value_high_max, affix.value_high) if affix.value_high_max > affix.value_high_min else 1.0
		return roundi(clampf((lo + hi) * 0.5, 0.0, 1.0) * 100.0)
	if affix.value_max <= affix.value_min:
		return -1
	return roundi(clampf(inverse_lerp(affix.value_min, affix.value_max, affix.value), 0.0, 1.0) * 100.0)
