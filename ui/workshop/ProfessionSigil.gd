extends Control
class_name ProfessionSigil
## A profession's (or a profession-less station's) symbol on an iron
## medallion. Drawn in code at any size; CraftingStation renders it into a
## SubViewport for the hub.

const IRON := Color(0.11, 0.1, 0.09)
const RIM := Color(0.78, 0.6, 0.3)
const INK := Color(0.06, 0.05, 0.04)

## Symbol colour per key; professions first, then stations with none.
const COLORS := {
	&"armorsmith": Color(0.74, 0.8, 0.88),
	&"weaponsmith": Color(0.96, 0.56, 0.26),
	&"jewelsmith": Color(0.74, 0.52, 0.98),
	&"tanner": Color(0.78, 0.55, 0.34),
	&"tailor": Color(0.93, 0.87, 0.72),
	&"engineer": Color(0.88, 0.7, 0.32),
	&"tactician": Color(0.88, 0.34, 0.3),
	&"alchemist": Color(0.46, 0.88, 0.52),
	&"smelter": Color(0.98, 0.48, 0.2),
	&"refinery": Color(0.42, 0.82, 0.88),
	&"salvage_station": Color(0.74, 0.74, 0.72),
	&"extractor": Color(0.62, 0.52, 1.0),
}

## Profession shown at a station that has no styles or recipes of it yet.
const STATION_PROFESSION := {&"gem_bench": &"jewelsmith", &"engineering_bench": &"engineer", &"laboratory": &"alchemist"}

@export var key: StringName = &"armorsmith"

func _init(p_key: StringName = &"armorsmith", px: float = 40.0) -> void:
	key = p_key
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_sigil(self, key, Rect2(Vector2.ZERO, size))

static func color_of(id: StringName) -> Color:
	return COLORS.get(id, RIM)

## The symbols a station shows: its styles' and recipes' professions, or the
## station's own symbol when it has none.
static func keys_for_station(station: StringName) -> Array[StringName]:
	var keys: Array[StringName] = []
	for def in StyleCatalog.for_station(station):
		if not keys.has(def.profession):
			keys.append(def.profession)
	for id in ProcessingRecipes.for_station(station):
		var p: StringName = ProcessingRecipes.RECIPES[id].get("profession", &"")
		if p != &"" and not keys.has(p):
			keys.append(p)
	if keys.is_empty() and STATION_PROFESSION.has(station):
		keys.append(STATION_PROFESSION[station])
	if keys.is_empty() and COLORS.has(station):
		keys.append(station)
	return keys

static func draw_sigil(ci: CanvasItem, id: StringName, rect: Rect2) -> void:
	var r := minf(rect.size.x, rect.size.y) * 0.5
	var base := Transform2D(0.0, Vector2(r, r), 0.0, rect.get_center())
	ci.draw_set_transform_matrix(base)
	var c := color_of(id)
	ci.draw_circle(Vector2.ZERO, 1.0, IRON)
	ci.draw_circle(Vector2.ZERO, 0.86, IRON.lerp(c, 0.14))
	ci.draw_arc(Vector2.ZERO, 0.93, 0.0, TAU, 48, RIM, 0.07, true)
	ci.draw_arc(Vector2.ZERO, 0.85, 0.0, TAU, 48, RIM.darkened(0.45), 0.025, true)
	_symbol(ci, id, c, base)
	ci.draw_set_transform(Vector2.ZERO)

static func _shape(ci: CanvasItem, p: Array, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(0, p.size(), 2):
		pts.append(Vector2(p[i], p[i + 1]))
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	ci.draw_colored_polygon(pts, c)
	pts.append(pts[0])
	ci.draw_polyline(pts, INK, 0.045, true)

static func _line(ci: CanvasItem, p: Array, c: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in range(0, p.size(), 2):
		pts.append(Vector2(p[i], p[i + 1]))
	ci.draw_polyline(pts, c, w, true)

static func _disc(ci: CanvasItem, at: Vector2, radius: float, c: Color) -> void:
	ci.draw_circle(at, radius + 0.035, INK)
	ci.draw_circle(at, radius, c)

static func _symbol(ci: CanvasItem, id: StringName, c: Color, base: Transform2D) -> void:
	var dark := c.darkened(0.45)
	match id:
		&"armorsmith":
			_shape(ci, [-0.5, -0.55, -0.2, -0.47, 0.0, -0.3, 0.2, -0.47, 0.5, -0.55, 0.56, -0.18, 0.4, 0.08, 0.44, 0.48, 0.0, 0.62, -0.44, 0.48, -0.4, 0.08, -0.56, -0.18], c)
			_line(ci, [0.0, -0.26, 0.0, 0.58], dark, 0.05)
			_line(ci, [-0.4, 0.16, 0.0, 0.26, 0.4, 0.16], dark, 0.04)
		&"weaponsmith":
			for angle: float in [-PI * 0.25, PI * 0.25]:
				ci.draw_set_transform_matrix(base * Transform2D(angle, Vector2.ZERO))
				_sword(ci, c, dark)
			ci.draw_set_transform_matrix(base)
		&"jewelsmith":
			_shape(ci, [-0.3, -0.42, 0.3, -0.42, 0.56, -0.12, 0.0, 0.6, -0.56, -0.12], c)
			_line(ci, [-0.56, -0.12, 0.56, -0.12], dark, 0.04)
			_line(ci, [-0.14, -0.42, -0.26, -0.12, 0.0, 0.58, 0.26, -0.12, 0.14, -0.42], dark, 0.04)
			_line(ci, [-0.26, -0.12, 0.0, -0.42, 0.26, -0.12], dark, 0.03)
		&"tanner":
			_shape(ci, [0.0, -0.52, 0.2, -0.44, 0.48, -0.6, 0.4, -0.28, 0.34, 0.0, 0.42, 0.3, 0.52, 0.56, 0.2, 0.44, 0.0, 0.6, -0.2, 0.44, -0.52, 0.56, -0.42, 0.3, -0.34, 0.0, -0.4, -0.28, -0.48, -0.6, -0.2, -0.44], c)
			_line(ci, [0.0, -0.4, 0.0, 0.46], dark, 0.035)
		&"tailor":
			var thread := Color(0.86, 0.3, 0.3)
			var loop := PackedVector2Array()
			for i in 25:
				var t := i / 24.0
				loop.append(Vector2(0.32, -0.36).lerp(Vector2(-0.1, 0.5), t) + Vector2(sin(t * TAU * 1.2) * 0.3, -cos(t * TAU * 1.2) * 0.1))
			ci.draw_polyline(loop, INK, 0.15, true)
			ci.draw_polyline(loop, thread, 0.09, true)
			_shape(ci, [-0.54, 0.62, 0.57, -0.47, 0.54, -0.62, 0.43, -0.6], c)
			ci.draw_circle(Vector2(0.5, -0.54), 0.04, INK)
		&"engineer":
			var cog := []
			for i in 40:
				var a := i * TAU / 40.0
				var tooth := 0.62 if (i % 5) in [1, 2] else 0.48
				cog.append_array([cos(a) * tooth, sin(a) * tooth])
			_shape(ci, cog, c)
			_disc(ci, Vector2.ZERO, 0.2, IRON.lerp(c, 0.14))
			ci.draw_arc(Vector2.ZERO, 0.34, 0.0, TAU, 32, dark, 0.04, true)
		&"tactician":
			_shape(ci, [-0.38, 0.6, 0.38, 0.6, 0.38, 0.46, 0.24, 0.38, 0.2, -0.2, 0.34, -0.3, 0.34, -0.6, 0.2, -0.6, 0.2, -0.46, 0.07, -0.46, 0.07, -0.6, -0.07, -0.6, -0.07, -0.46, -0.2, -0.46, -0.2, -0.6, -0.34, -0.6, -0.34, -0.3, -0.2, -0.2, -0.24, 0.38, -0.38, 0.46], c)
			_line(ci, [-0.2, -0.2, 0.2, -0.2], dark, 0.04)
			_line(ci, [-0.26, 0.38, 0.26, 0.38], dark, 0.04)
		&"alchemist":
			_shape(ci, [-0.11, -0.56, 0.11, -0.56, 0.11, -0.14, -0.11, -0.14], c.lerp(Color.WHITE, 0.35))
			_disc(ci, Vector2(0.0, 0.2), 0.4, c)
			ci.draw_rect(Rect2(-0.18, -0.66, 0.36, 0.1), RIM)
			ci.draw_circle(Vector2(-0.12, 0.1), 0.07, c.lerp(Color.WHITE, 0.6))
			ci.draw_circle(Vector2(0.1, 0.28), 0.05, c.lerp(Color.WHITE, 0.6))
			ci.draw_circle(Vector2(0.02, -0.04), 0.04, c.lerp(Color.WHITE, 0.6))
		&"smelter":
			_shape(ci, [-0.5, 0.56, 0.5, 0.56, 0.36, 0.26, -0.36, 0.26], RIM)
			_shape(ci, [0.0, -0.6, 0.18, -0.3, 0.3, -0.06, 0.24, 0.14, 0.0, 0.2, -0.24, 0.14, -0.3, -0.06, -0.18, -0.24, -0.08, -0.1, -0.04, -0.34], c)
		&"refinery":
			_shape(ci, [0.0, -0.6, 0.2, -0.26, 0.36, 0.06, 0.36, 0.22, 0.26, 0.44, 0.0, 0.56, -0.26, 0.44, -0.36, 0.22, -0.36, 0.06, -0.2, -0.26], c)
			ci.draw_circle(Vector2(-0.12, 0.18), 0.08, c.lerp(Color.WHITE, 0.6))
		&"salvage_station":
			_shape(ci, [-0.5, -0.46, 0.06, -0.46, -0.04, -0.2, 0.08, -0.06, -0.06, 0.1, -0.5, 0.1], c)
			_shape(ci, [0.14, -0.4, 0.52, -0.4, 0.52, 0.16, 0.04, 0.16, 0.16, 0.0, 0.04, -0.18], c.darkened(0.15))
			_line(ci, [-0.04, 0.2, -0.04, 0.6], RIM, 0.09)
		&"extractor":
			_disc(ci, Vector2(-0.34, 0.0), 0.2, c)
			_disc(ci, Vector2(0.34, 0.0), 0.2, IRON.lerp(c, 0.3))
			_shape(ci, [-0.1, -0.08, 0.06, -0.08, 0.06, -0.2, 0.2, 0.0, 0.06, 0.2, 0.06, 0.08, -0.1, 0.08], RIM)
		_:
			_disc(ci, Vector2.ZERO, 0.3, c)

## One sword, drawn upright (the caller rotates the frame).
static func _sword(ci: CanvasItem, c: Color, dark: Color) -> void:
	_shape(ci, [0.0, -0.7, 0.12, -0.52, 0.12, 0.22, -0.12, 0.22, -0.12, -0.52], c)
	_line(ci, [0.0, -0.5, 0.0, 0.18], dark, 0.04)
	_shape(ci, [-0.28, 0.22, 0.28, 0.22, 0.28, 0.34, -0.28, 0.34], RIM)
	_shape(ci, [-0.06, 0.34, 0.06, 0.34, 0.06, 0.54, -0.06, 0.54], RIM.darkened(0.35))
	_disc(ci, Vector2(0.0, 0.6), 0.08, RIM)
