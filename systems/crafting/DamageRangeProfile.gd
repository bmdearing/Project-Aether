extends RefCounted
class_name DamageRangeProfile
## Damage range shape per damage type (Constants.DAMAGE_RANGE_PROFILES).

static func profile(damage_type: int) -> Dictionary:
	return Constants.DAMAGE_RANGE_PROFILES.get(damage_type, {"avg_mult": 1.0, "spread": 0.0, "floor_bias": 0.0})

## Min and max damage for a base average of `base`.
static func bounds(damage_type: int, base: float) -> Vector2:
	var p := profile(damage_type)
	var avg: float = base * float(p["avg_mult"])
	var spread: float = p["spread"]
	var bias: float = p["floor_bias"]
	return Vector2(avg * (1.0 - spread * (1.0 - bias)), avg * (1.0 + spread * (1.0 + bias)))

static func average(damage_type: int, base: float) -> float:
	var b := bounds(damage_type, base)
	return (b.x + b.y) * 0.5
