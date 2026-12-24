class_name Constellations
extends RefCounted
## Seven constellations hidden among the night sky's stars, one for each star
## shrine (WorldShrines). Their stars look like any others, only they never
## twinkle. Finding one at its shrine draws its lines in the sky for good, and
## the character can be attuned to one found constellation at a time.
##
## Where they hang is a clue: each one stands over its shrine as seen from
## Trevinstir ("from" in shrines.json), low for a far one, high for a near one.
##
## Saved in GameState.constellations_found and GameState.attuned_constellation.

const PATH := "res://data/world/shrines.json"
## What the sky shader holds (map_sky.gdshader).
const MAX_STARS := 8
const MAX_LINKS := 8
## Height in the sky, degrees: of a shrine next door, and of one half the world away.
const HEIGHT := Vector2(48.0, 24.0)
const FAR_OFF := 50000.0
## How strongly the lines show: found, and attuned.
const FOUND_GLOW := 0.35
const ATTUNED_GLOW := 1.0
## Bonuses StatText has no short line for.
const TEXT := {"increased_generic_damage": "+%d%% increased Damage", "ailment_effectiveness": "+%d%% increased Ailment Effect"}

## stars: degrees right and up of the middle, and brightness. links: pairs of
## stars. bonus: misc stat key -> value (StatSheet). Placeholder numbers.
const ALL := {
	"hound": {"name": "The Hound", "color": Color(1.0, 0.8, 0.5), "bonus": {"move_speed": 10.0, "dash_speed": 15.0},
		"stars": [Vector3(-9.5, 2.5, 0.8), Vector3(-6.5, 5, 1.2), Vector3(-2, 2.5, 0.9), Vector3(5, 2.5, 1.0), Vector3(10, 6.5, 0.7), Vector3(-5.5, -4.5, 0.8), Vector3(8.5, -4.5, 0.9)],
		"links": [[0, 1], [1, 2], [2, 3], [3, 4], [2, 5], [3, 6]]},
	"hammer": {"name": "The Hammer", "color": Color(1.0, 0.55, 0.4), "bonus": {"increased_generic_damage": 15.0},
		"stars": [Vector3(-6.5, 7, 1.0), Vector3(6, 7.5, 1.2), Vector3(-6, 2, 0.8), Vector3(6.5, 2.5, 0.9), Vector3(0, 2, 0.9), Vector3(0.6, -10, 1.1)],
		"links": [[4, 2], [2, 0], [0, 1], [1, 3], [3, 4], [4, 5]]},
	"eye": {"name": "The Open Eye", "color": Color(0.75, 1.0, 0.85), "bonus": {"crit_chance_increased": 25.0, "crit_damage_increased": 15.0},
		"stars": [Vector3(-10.5, 0, 0.9), Vector3(-4, 5, 0.8), Vector3(4, 5, 0.9), Vector3(10.5, 0.5, 1.0), Vector3(4, -4.5, 0.7), Vector3(-4, -5, 0.8), Vector3(0, 0, 1.4)],
		"links": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0]]},
	"serpent": {"name": "The Serpent", "color": Color(0.7, 1.0, 0.45), "bonus": {"ailment_effectiveness": 20.0, "dot_multiplier": 10.0},
		"stars": [Vector3(-10, -5, 0.7), Vector3(-5.5, -1.5, 0.9), Vector3(-7, 4, 0.8), Vector3(-1.5, 6.5, 1.0), Vector3(2.5, 2, 0.9), Vector3(1, -4, 0.8), Vector3(6, -6, 0.9), Vector3(10, -1, 1.3)],
		"links": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7]]},
	"spindle": {"name": "The Spindle", "color": Color(0.7, 0.75, 1.0), "bonus": {"cast_speed": 10.0, "mana_regen_increased": 30.0},
		"stars": [Vector3(-2, 10, 1.2), Vector3(-6, 1, 0.8), Vector3(2, 1, 0.9), Vector3(-2, -9, 1.0), Vector3(6, -5.5, 0.8), Vector3(9, 3, 0.9)],
		"links": [[0, 1], [0, 2], [1, 2], [1, 3], [2, 3], [3, 4], [4, 5]]},
	"tower": {"name": "The Tower", "color": Color(0.85, 0.9, 1.0), "bonus": {"life_increased": 8.0, "increased_armor": 15.0, "increased_evasion": 15.0, "increased_ward": 15.0},
		"stars": [Vector3(-4.5, -9.5, 0.9), Vector3(4.5, -9.5, 1.0), Vector3(-3, 3, 0.8), Vector3(3, 3, 0.8), Vector3(-5.5, 6, 0.9), Vector3(5.5, 6, 0.9), Vector3(0, 10.5, 1.3)],
		"links": [[0, 2], [1, 3], [2, 3], [2, 4], [3, 5], [4, 5], [4, 6], [5, 6]]},
	"lantern": {"name": "The Lantern", "color": Color(1.0, 0.92, 0.55), "bonus": {"item_rarity": 20.0},
		"stars": [Vector3(0, 10.5, 1.0), Vector3(-4, 5, 0.8), Vector3(4, 5, 0.9), Vector3(-5.5, -6, 0.9), Vector3(5.5, -6, 0.8), Vector3(0, -1, 1.5)],
		"links": [[0, 1], [0, 2], [1, 2], [1, 3], [2, 4], [3, 4]]},
}

## While one is being found: id -> how much of its lines is drawn, 0 to 1.
static var drawing := {}
static var _places := {}
static var _from := Vector2.ZERO
static var _width := 0.0

# ---------------------------------------------------------------- where they are

## The shrines: {"id" (a key of ALL), "x", "z", "turn"}, metres from the map's corner.
static func load_shrines() -> Array[Dictionary]:
	_places.clear()
	var out: Array[Dictionary] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	if parsed is Dictionary:
		var d := parsed as Dictionary
		_from = Vector2(d.from.x, d.from.z)
		_width = float(d.width)
		for s: Dictionary in d.shrines:
			if ALL.has(s.id):
				out.append(s)
				_places[s.id] = Vector2(s.x, s.z)
	return out

## Which way a constellation hangs. The sky doesn't turn.
static func direction(id: String) -> Vector3:
	if _places.is_empty():
		load_shrines()
	return direction_from(_from, _places.get(id, _from + Vector2(0, -1)), _width)

static func direction_from(from: Vector2, to: Vector2, width: float) -> Vector3:
	var d := to - from
	if width > 0.0:
		d.x = wrapf(d.x, -width * 0.5, width * 0.5)
	var up := deg_to_rad(lerpf(HEIGHT.x, HEIGHT.y, clampf(d.length() / FAR_OFF, 0.0, 1.0)))
	var flat := d.normalized() * cos(up)
	return Vector3(flat.x, sin(up), flat.y)

## A star of a constellation as a direction.
static func star_direction(middle: Vector3, star: Vector3) -> Vector3:
	var right := middle.cross(Vector3.UP).normalized()
	var up := right.cross(middle)
	return (middle + right * tan(deg_to_rad(star.x)) + up * tan(deg_to_rad(star.y))).normalized()

# ---------------------------------------------------------------- found and attuned

static func is_found(id: String) -> bool:
	return GameState.constellations_found.has(id)

static func find(id: String) -> void:
	if ALL.has(id) and not is_found(id):
		GameState.constellations_found.append(id)

static func attuned() -> String:
	return GameState.attuned_constellation if ALL.has(GameState.attuned_constellation) else ""

## Attunes the character to a found constellation, in place of any other.
static func attune(id: String) -> bool:
	if not is_found(id) or attuned() == id:
		return false
	GameState.attuned_constellation = id
	EventBus.constellation_attuned.emit(id)
	return true

## Misc stats of the attuned constellation (Player._apply_fate_board_bonuses()).
static func bonus() -> Dictionary:
	return ALL[attuned()].bonus if attuned() != "" else {}

static func bonus_lines(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in ALL[id].bonus:
		var value: float = ALL[id].bonus[key]
		out.append(TEXT[key] % value if TEXT.has(key) else StatText.describe(key, value))
	return out

# ---------------------------------------------------------------- in the sky

## Gives a map_sky material its hidden stars.
static func put_in(mat: ShaderMaterial) -> void:
	var middles := PackedVector4Array()
	var stars := PackedVector4Array()
	var from := PackedVector4Array()
	var to := PackedVector4Array()
	var colors := PackedVector4Array()
	for id: String in ALL:
		var info: Dictionary = ALL[id]
		var middle := direction(id)
		var dirs: Array[Vector3] = []
		var reach := 0.0
		for i in MAX_STARS:
			if i < info.stars.size():
				var s: Vector3 = info.stars[i]
				dirs.append(star_direction(middle, s))
				reach = maxf(reach, middle.angle_to(dirs[i]))
				stars.append(Vector4(dirs[i].x, dirs[i].y, dirs[i].z, s.z))
			else:
				stars.append(Vector4.ZERO)
		for i in MAX_LINKS:
			var on: bool = i < info.links.size()
			var a := dirs[info.links[i][0]] if on else Vector3.ZERO
			var b := dirs[info.links[i][1]] if on else Vector3.ZERO
			from.append(Vector4(a.x, a.y, a.z, 1.0 if on else 0.0))
			to.append(Vector4(b.x, b.y, b.z, float(i) / info.links.size()))
		middles.append(Vector4(middle.x, middle.y, middle.z, cos(reach + deg_to_rad(1.5))))
		var c: Color = (info.color as Color).srgb_to_linear()
		colors.append(Vector4(c.r, c.g, c.b, info.links.size()))
	mat.set_shader_parameter("con_middle", middles)
	mat.set_shader_parameter("con_star", stars)
	mat.set_shader_parameter("con_from", from)
	mat.set_shader_parameter("con_to", to)
	mat.set_shader_parameter("con_color", colors)
	mat.set_shader_parameter("con_count", ALL.size())
	light(mat)

## Lines of the found ones, brighter for the attuned one.
static func light(mat: ShaderMaterial) -> void:
	var lit := PackedVector2Array()
	for id: String in ALL:
		var drawn := float(drawing.get(id, 1.0 if is_found(id) else 0.0))
		lit.append(Vector2(drawn, ATTUNED_GLOW if attuned() == id or drawing.has(id) else FOUND_GLOW))
	mat.set_shader_parameter("con_lit", lit)
