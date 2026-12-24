extends Control
class_name CharacterHeader
## Top of the Equipment page (Dispatch Terminal): a stepped steel portrait
## badge with the level plate under it, the name in brass capitals, the level,
## and a segmented XP gauge. Older characters keep the hooded figure.

const PORTRAIT_R := 46.0
const HEIGHT := 118.0
const FALLBACK_NAME := "Nameless Wanderer"

var character_name := FALLBACK_NAME
var level := 1
var xp := 0.0
var xp_next := 1.0

func _ready() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func refresh(player: Player) -> void:
	character_name = GameState.player_name if GameState.player_name != "" else FALLBACK_NAME
	if player and player.experience:
		level = player.experience.level
		xp = player.experience.xp
		xp_next = maxf(player.experience.xp_to_next_level(), 1.0)
	queue_redraw()

func _draw() -> void:
	var c := Vector2(PORTRAIT_R + 6.0, PORTRAIT_R + 6.0)
	if GameState.player_portrait.is_empty():
		_draw_portrait(c)
	else:
		preload("res://ui/character_screen/CharacterPortrait.gd").paint(self, c, PORTRAIT_R, GameState.player_portrait)
	# Level badge on the medallion's lower rim.
	var badge := Rect2(c + Vector2(-17, PORTRAIT_R - 8.0), Vector2(34, 20))
	draw_rect(badge, TerminalStyle.STEEL_DEEP)
	draw_rect(badge, TerminalStyle.AMBER_DIM, false, 1.0)
	AetherStyle.text(self, TerminalStyle.font(), badge.position + Vector2(0, 16), str(level), 16, TerminalStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, badge.size.x)

	var x := c.x + PORTRAIT_R + 22.0
	var width := size.x - x - 6.0
	var f := TerminalStyle.font()
	AetherStyle.text(self, f, Vector2(x, 36), AetherStyle.spaced(character_name), 24, TerminalStyle.BRASS, HORIZONTAL_ALIGNMENT_LEFT, width)
	AetherStyle.text(self, f, Vector2(x, 60), "LEVEL %d" % level, 16, TerminalStyle.TEXT_DIM)
	var bar := Rect2(x + 2.0, 72.0, width - 4.0, 10.0)
	draw_rect(bar.grow(2.0), TerminalStyle.STEEL_DEEP)
	TerminalStyle.gauge(self, bar, clampf(xp / xp_next, 0.0, 1.0), TerminalStyle.AMBER, 40)
	AetherStyle.text(self, f, Vector2(x + 2.0, 102), "%s / %s XP" % [_short(xp), _short(xp_next)], 15, TerminalStyle.TEXT_DIM)
	AetherStyle.text(self, f, Vector2(x, 102), "%d%%" % int(clampf(xp / xp_next, 0.0, 1.0) * 100.0), 15, TerminalStyle.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, width - 2.0)

## A stepped steel badge with a cloaked, hooded figure under a lamp.
func _draw_portrait(c: Vector2) -> void:
	var r := PORTRAIT_R
	var plate := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	draw_rect(plate, TerminalStyle.STEEL_DEEP)
	for i in 12:
		var t := float(i) / 11.0
		draw_circle(c + Vector2(0, -r * 0.2), r * (1.0 - t * 0.92), Color(Color(0.07, 0.075, 0.08).lerp(Color(0.4, 0.27, 0.1), t), 0.5))
	# Shoulders and cloak.
	var cloak := PackedVector2Array([
		c + Vector2(-r * 0.86, r * 0.95), c + Vector2(-r * 0.62, r * 0.38), c + Vector2(-r * 0.3, r * 0.16),
		c + Vector2(0, r * 0.3), c + Vector2(r * 0.3, r * 0.16), c + Vector2(r * 0.62, r * 0.38), c + Vector2(r * 0.86, r * 0.95),
	])
	draw_colored_polygon(_clip_circle(cloak, c, r - 1.0), Color(0.09, 0.09, 0.095))
	# Hood: a pointed arch around the face.
	var hood := PackedVector2Array([
		c + Vector2(-r * 0.36, r * 0.28), c + Vector2(-r * 0.42, -r * 0.08), c + Vector2(-r * 0.3, -r * 0.42),
		c + Vector2(0, -r * 0.62), c + Vector2(r * 0.3, -r * 0.42), c + Vector2(r * 0.42, -r * 0.08), c + Vector2(r * 0.36, r * 0.28),
	])
	draw_colored_polygon(hood, Color(0.14, 0.135, 0.13))
	# The face in shadow, with two faint Aether-lit eyes.
	var face := PackedVector2Array([
		c + Vector2(-r * 0.2, r * 0.18), c + Vector2(-r * 0.24, -r * 0.12), c + Vector2(0, -r * 0.34),
		c + Vector2(r * 0.24, -r * 0.12), c + Vector2(r * 0.2, r * 0.18), c + Vector2(0, r * 0.26),
	])
	draw_colored_polygon(face, Color(0.02, 0.015, 0.01))
	for side in [-1.0, 1.0]:
		draw_circle(c + Vector2(side * r * 0.1, -r * 0.06), 1.8, TerminalStyle.AMBER)
	# Lamp light down the hood's left edge.
	draw_polyline(PackedVector2Array([hood[1], hood[2], hood[3]]), Color(TerminalStyle.AMBER, 0.5), 1.5, true)
	# Stepped steel frame, brass brackets at the corners.
	TerminalStyle.stepped(self, plate, 10.0, TerminalStyle.STEEL_EDGE, 2.0)
	for corner: Vector2 in [plate.position, Vector2(plate.end.x, plate.position.y)]:
		TerminalStyle.bracket(self, corner, Vector2(signf(c.x - corner.x), 1.0))

## Keeps the cloak inside the medallion: points past the rim are pulled in.
static func _clip_circle(points: PackedVector2Array, c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(c + (p - c).limit_length(r))
	return out

static func _short(value: float) -> String:
	if value >= 1.0e6:
		return "%.1fM" % (value / 1.0e6)
	if value >= 1.0e4:
		return "%.0fk" % (value / 1.0e3)
	return "%.0f" % value
