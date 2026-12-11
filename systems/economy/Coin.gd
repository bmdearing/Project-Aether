class_name Coin
extends RefCounted
## Coinage: Copper, Silver and Gold, 100 Copper to a Silver and 100 Silver to a
## Gold. Money is stored as one Copper total (GameState.coin) and change is
## made automatically. GameState.gold reads and writes whole Gold on top of it,
## so prices set in Gold keep working.

const COPPER_PER_SILVER := 100
const SILVER_PER_GOLD := 100
const COPPER_PER_GOLD := COPPER_PER_SILVER * SILVER_PER_GOLD

const GOLD_COLOR := Color(0.95, 0.78, 0.32)
const SILVER_COLOR := Color(0.8, 0.83, 0.88)
const COPPER_COLOR := Color(0.85, 0.52, 0.32)

static func of(gold: int, silver: int = 0, copper: int = 0) -> int:
	return gold * COPPER_PER_GOLD + silver * COPPER_PER_SILVER + copper

## [gold, silver, copper] of a Copper total.
static func split(copper: int) -> Array[int]:
	var c := maxi(copper, 0)
	var g := floori(c / float(COPPER_PER_GOLD))
	c -= g * COPPER_PER_GOLD
	var s := floori(c / float(COPPER_PER_SILVER))
	return [g, s, c - s * COPPER_PER_SILVER]

## "12g 4s 50c", leaving out empty denominations ("0c" for nothing).
static func format(copper: int) -> String:
	var parts := split(copper)
	var out: PackedStringArray = []
	if parts[0] > 0:
		out.append("%sg" % _thousands(parts[0]))
	if parts[1] > 0:
		out.append("%ds" % parts[1])
	if parts[2] > 0 or out.is_empty():
		out.append("%dc" % parts[2])
	return " ".join(out)

static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
