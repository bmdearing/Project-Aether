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

const ICONS: Array[Texture2D] = [
	preload("res://assets/icons/coins/gold.png"),
	preload("res://assets/icons/coins/silver.png"),
	preload("res://assets/icons/coins/copper.png"),
]

## [amount, icon index] for each denomination `format` would show.
static func _pieces(copper: int) -> Array:
	var parts := split(copper)
	var out := []
	for i in 3:
		if parts[i] > 0 or (i == 2 and out.is_empty()):
			out.append([_thousands(parts[i]) if i == 0 else str(parts[i]), i])
	return out

static func _icon_size(size_px: int) -> float:
	return roundf(size_px * 1.15)

## Width of `draw` for this amount.
static func width(font: Font, copper: int, size_px: int) -> float:
	var w := 0.0
	var pieces := _pieces(copper)
	for p in pieces:
		w += font.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + 2.0 + _icon_size(size_px)
	return w + (pieces.size() - 1) * roundf(size_px * 0.5)

## Draws "12 (gold) 4 (silver) 50 (copper)" with the coin icons, text baseline
## at `pos.y`. `align` places it within `box_width` starting at `pos.x`.
static func draw(ci: CanvasItem, font: Font, pos: Vector2, copper: int, size_px: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, box_width := 0.0) -> void:
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		x += box_width - width(font, copper, size_px)
	elif align == HORIZONTAL_ALIGNMENT_CENTER:
		x += (box_width - width(font, copper, size_px)) * 0.5
	var icon := _icon_size(size_px)
	var top := pos.y - size_px * 0.36 - icon * 0.5
	for p in _pieces(copper):
		AetherStyle.text(ci, font, Vector2(x, pos.y), p[0], size_px, color)
		x += font.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + 2.0
		ci.draw_texture_rect(ICONS[p[1]], Rect2(roundf(x), roundf(top), icon, icon), false)
		x += icon + roundf(size_px * 0.5)
