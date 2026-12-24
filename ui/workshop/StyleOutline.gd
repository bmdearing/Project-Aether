extends RefCounted
class_name StyleOutline
## The item a style makes, as flat shapes: one or more polygons per material
## slot. A part with a picked material is filled in its colour; an empty one
## is a dashed outline. Shapes are drawn around (0, 0), about 360 x 180.
## Weapons lie flat with the tip or head to the left, guns point right.

## {"parts": [[role, polygon], ...] in draw order, "sockets": gem centres,
## "lines": [[role, polyline], ...] and "dots": [[role, centre, radius], ...]
## detail (seams, fins, rivets, vents) shown on filled parts}.
static var _cache := {}

## Styles without a shape of their own use their category's.
const CATEGORY_SHAPE := {
	&"blades": &"blade", &"hafted": &"hafted", &"bows": &"bow", &"staves": &"caster",
	&"fist_weapons": &"fist", &"body_armour": &"plate", &"shields": &"tower_shield", &"jewellery": &"ring",
	&"sidearms": &"firearm", &"rifles": &"battle_rifle", &"shotguns": &"pump_shotgun",
	&"automatics": &"smg", &"crossbows": &"crossbow",
}

## Armour families' smaller pieces: a metal main draws the hard shape, cloth
## or leather the soft one.
const PIECE_SHAPE := {
	Constants.EquipmentSlot.HELMET: [&"helm", &"hood"],
	Constants.EquipmentSlot.GLOVES: [&"gauntlets", &"gloves"],
	Constants.EquipmentSlot.BOOTS: [&"sabatons", &"boots"],
}

## The style's shape, or {} when neither it nor its category has one.
## piece: the armour piece being made (CraftPlan.piece).
static func shape_for(style: StyleDef, piece: int = -1) -> Dictionary:
	if style == null:
		return {}
	if PIECE_SHAPE.has(piece):
		var hard := (style.get_slot(&"main").get("allowed_categories", []) as Array).has(&"metal")
		return shape_of(PIECE_SHAPE[piece][0 if hard else 1])
	var shape := shape_of(style.id)
	return shape if not shape.is_empty() else shape_of(CATEGORY_SHAPE.get(style.category, &""))

static func shape_of(id: StringName) -> Dictionary:
	if not _cache.has(id):
		_cache[id] = _build(id)
	return _cache[id]

## What to light on the drawing: the plan's pairing, its parts and sockets.
## {} without a found pairing.
static func lit_for(plan: CraftPlan) -> Dictionary:
	var id := Pairings.active(plan) if plan and plan.style else &""
	if id == &"" or not GameState.crafting.pairing_found(id):
		return {}
	var held := Pairings.slots_by_material(plan)
	var slots: Array = []
	for m: StringName in Pairings.PAIRS[id]["materials"]:
		slots.append_array(held[m])
	return {"slots": slots, "label": Pairings.name_of(id)}

## Rings the parts and sockets of a pairing over a drawn shape, with its name
## at label_at.
static func draw_lit(ci: CanvasItem, shape: Dictionary, at: Vector2, scale: float, lit: Dictionary, label_at: Vector2) -> void:
	if lit.is_empty():
		return
	var xf := Transform2D(0.0, Vector2(scale, scale), 0.0, at)
	var pulse := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.004)
	for part: Array in shape.get("parts", []):
		if (lit["slots"] as Array).has(part[0]):
			var pts: PackedVector2Array = xf * (part[1] as PackedVector2Array)
			pts.append(pts[0])
			ci.draw_polyline(pts, Color(Pairings.COLOR, 0.25 * pulse), 7.0, true)
			ci.draw_polyline(pts, Color(Pairings.COLOR, pulse), 2.0, true)
	var spots: Array = shape.get("sockets", [])
	for i in spots.size():
		if (lit["slots"] as Array).has(StringName("gem%d" % i)):
			ci.draw_arc(xf * (spots[i] as Vector2), 11.0, 0.0, TAU, 24, Color(Pairings.COLOR, pulse), 2.5, true)
	var text: String = lit["label"]
	var width := AetherStyle.text_width(AetherStyle.serif(), text, 16)
	AetherStyle.text(ci, AetherStyle.serif(), label_at - Vector2(width * 0.5, 0), text, 16, Pairings.COLOR)

## Draws the shape. colors: role -> material colour (alpha 0 = empty);
## line: the outline colour of empty parts.
static func draw(ci: CanvasItem, shape: Dictionary, at: Vector2, scale: float, colors: Dictionary, socket_colors: Array[Color], line: Color) -> void:
	var xf := Transform2D(0.0, Vector2(scale, scale), 0.0, at)
	for part: Array in shape.get("parts", []):
		draw_part(ci, xf * (part[1] as PackedVector2Array), colors.get(part[0], Color(0, 0, 0, 0)), line)
	for detail: Array in shape.get("lines", []):
		var c: Color = colors.get(detail[0], Color(0, 0, 0, 0))
		if c.a > 0.0:
			ci.draw_polyline(xf * (detail[1] as PackedVector2Array), Color(c.darkened(0.45), 0.8), 1.5)
	for dot: Array in shape.get("dots", []):
		var c: Color = colors.get(dot[0], Color(0, 0, 0, 0))
		if c.a > 0.0:
			var p := xf * (dot[1] as Vector2)
			ci.draw_circle(p, float(dot[2]) * scale, c.darkened(0.6))
			ci.draw_arc(p, float(dot[2]) * scale, PI * 0.1, PI * 0.9, 8, c.lightened(0.3), 1.0)
	var spots: Array = shape.get("sockets", [])
	for i in mini(socket_colors.size(), spots.size()):
		draw_socket(ci, xf * (spots[i] as Vector2), socket_colors[i], line)

static func draw_part(ci: CanvasItem, pts: PackedVector2Array, col: Color, line: Color) -> void:
	if col.a <= 0.0:
		ci.draw_colored_polygon(pts, Color(line, 0.1))
		for i in pts.size():
			ci.draw_dashed_line(pts[i], pts[(i + 1) % pts.size()], Color(line, 0.8), 1.5, 5.0)
		return
	# Lit from above: each point shaded by its height in the part.
	var top := pts[0].y
	var bottom := pts[0].y
	for p in pts:
		top = minf(top, p.y)
		bottom = maxf(bottom, p.y)
	var shades := PackedColorArray()
	for p in pts:
		shades.append(col.lightened(0.18).lerp(col.darkened(0.3), (p.y - top) / maxf(bottom - top, 1.0)))
	ci.draw_polygon(pts, shades)
	var rim := pts.duplicate()
	rim.append(pts[0])
	# A light rim, so near-black materials still read on the dark screens.
	ci.draw_polyline(rim, col.lightened(0.38), 1.5, true)

static func draw_socket(ci: CanvasItem, p: Vector2, gem: Color, line: Color) -> void:
	ci.draw_circle(p, 7.0, Color(0.05, 0.05, 0.06, 0.9))
	if gem.a > 0.0:
		ci.draw_circle(p, 5.5, gem)
		ci.draw_circle(p + Vector2(-1.6, -1.6), 1.6, Color(1, 1, 1, 0.75))
	ci.draw_arc(p, 7.0, 0.0, TAU, 20, Color(line, 0.9), 1.5, true)

## The middle of a role's first part: where its slot's thread leads.
static func anchor(shape: Dictionary, role: StringName) -> Vector2:
	for part: Array in shape.get("parts", []):
		if part[0] == role:
			var sum := Vector2.ZERO
			for p in part[1]:
				sum += p
			return sum / (part[1] as PackedVector2Array).size()
	return Vector2.ZERO

## The rightmost point of a gun's barrel.
static func muzzle(shape: Dictionary) -> Vector2:
	var best := Vector2(-INF, 0)
	for part: Array in shape.get("parts", []):
		if part[0] == &"barrel":
			for p: Vector2 in part[1]:
				if p.x > best.x:
					best = p
	return best if best.x > -INF else Vector2.ZERO

## ---- Shape builders ---------------------------------------------------------

## A part from x, y, x, y, ...
static func _p(role: StringName, xy: Array) -> Array:
	var pts := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		pts.append(Vector2(xy[i], xy[i + 1]))
	return [role, pts]

## The part and its mirror across x = 0.
static func _pair(role: StringName, xy: Array) -> Array:
	var flipped := []
	for i in range(0, xy.size(), 2):
		flipped.append(-xy[i])
		flipped.append(xy[i + 1])
	return [_p(role, xy), _p(role, flipped)]

static func _box(role: StringName, x0: float, y0: float, x1: float, y1: float) -> Array:
	return _p(role, [x0, y0, x1, y0, x1, y1, x0, y1])

static func _disc(role: StringName, x: float, y: float, r: float) -> Array:
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(Vector2(x, y) + Vector2.from_angle(TAU * i / 16.0) * r)
	return [role, pts]

## A band of the given width along a path of x, y, ...
static func _strip(role: StringName, xy: Array, width: float) -> Array:
	var path: PackedVector2Array = _p(role, xy)[1]
	var near := PackedVector2Array()
	var far := PackedVector2Array()
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		near.append(path[i] + along.orthogonal() * width * 0.5)
		far.append(path[i] - along.orthogonal() * width * 0.5)
	far.reverse()
	near.append_array(far)
	return [role, near]

## Points of the arc of a drawn bow between two x positions.
static func _bow_path(x0: float, x1: float) -> Array:
	var xy := []
	for i in 13:
		var x := lerpf(x0, x1, i / 12.0)
		var u := absf(x) / 175.0
		xy.append(x)
		xy.append(-46.0 + 78.0 * u * u - 14.0 * pow(u, 6.0))
	return xy

static func _build(id: StringName) -> Dictionary:
	match id:
		&"blade":
			return {"parts": [
				_p(&"main", [-180, 0, -150, -14, 42, -17, 42, 17, -150, 14]),
				_box(&"secondary", 54, -9, 120, 9),
				_p(&"trim", [42, -40, 52, -42, 56, -12, 56, 12, 52, 42, 42, 40]),
				_disc(&"trim", 131, 0, 14)],
				"lines": [_p(&"main", [-140, 0, 40, 0]), _p(&"secondary", [72, -9, 78, 9]), _p(&"secondary", [88, -9, 94, 9]), _p(&"secondary", [104, -9, 110, 9])],
				"sockets": [Vector2(131, 0), Vector2(48, 0), Vector2(20, 0)]}
		&"claymore", &"crushing_claymore", &"sundering_claymore", &"headsmans_claymore":
			return {"parts": [
				_p(&"main", [-200, 0, -168, -14, 14, -19, 14, 19, -168, 14]),
				_box(&"secondary", 28, -8, 140, 8),
				_p(&"trim", [14, -12, -6, -60, 6, -64, 30, -14, 30, 14, 6, 64, -6, 60, 14, 12]),
				_disc(&"trim", 152, 0, 15)],
				"lines": [_p(&"main", [-150, 0, 12, 0]), _p(&"secondary", [84, -8, 84, 8])],
				"sockets": [Vector2(152, 0), Vector2(22, 0), Vector2(-10, 0)]}
		&"zweihander", &"wardens_zweihander":
			return {"parts": [
				_p(&"main", [-205, 0, -182, -13, -46, -15, -40, -30, -30, -12, 16, -11, 16, 11, -30, 12, -40, 30, -46, 15, -182, 13]),
				_box(&"secondary", 30, -8, 158, 8),
				_p(&"trim", [16, -66, 26, -70, 34, -14, 34, 14, 26, 70, 16, 66]),
				_disc(&"trim", 169, 0, 14)],
				"lines": [_p(&"main", [-165, 0, -50, 0]), _p(&"secondary", [70, -8, 70, 8]), _p(&"secondary", [116, -8, 116, 8])],
				"sockets": [Vector2(169, 0), Vector2(25, 0), Vector2(-8, 0)]}
		&"flamberge":
			return {"parts": [
				_p(&"main", [-206, 0, -190, -9, -176, -14.3, -162, -9.7, -148, -15.1, -134, -10.4, -120, -15.8, -106, -11.1, -92, -16.4, -78, -11.8, -64, -17.1, -50, -12.5, -36, -17.9, -22, -13.2, -8, -18.6, 6, -13.9, 14, -17, 14, 17, 6, 13.9, -8, 18.6, -22, 13.2, -36, 17.9, -50, 12.5, -64, 17.1, -78, 11.8, -92, 16.4, -106, 11.1, -120, 15.8, -134, 10.4, -148, 15.1, -162, 9.7, -176, 14.3, -190, 9]),
				_box(&"secondary", 28, -8, 142, 8),
				_p(&"trim", [14, -56, 24, -60, 32, -14, 32, 14, 24, 60, 14, 56]),
				_disc(&"trim", 154, 0, 15)],
				"lines": [_p(&"main", [-160, 0, 12, 0]), _p(&"secondary", [84, -8, 84, 8])],
				"sockets": [Vector2(154, 0), Vector2(23, 0), Vector2(-8, 0)]}
		&"whirling_greatsword":
			return {"parts": [
				_p(&"main", [-205, 0, -172, -20, 8, -24, 8, 24, -172, 20]),
				_box(&"secondary", 24, -9, 142, 9),
				_p(&"trim", [8, -58, 20, -62, 28, -14, 28, 14, 20, 62, 8, 58]),
				_disc(&"trim", 154, 0, 16)],
				"lines": [_p(&"main", [-160, -5, 6, -6]), _p(&"main", [-160, 5, 6, 6]), _p(&"secondary", [84, -9, 84, 9])],
				"sockets": [Vector2(154, 0), Vector2(17, 0), Vector2(-14, 0)]}
		&"hafted":
			return {"parts": [
				_box(&"secondary", -76, -8, 150, 8),
				_p(&"main", [-180, -10, -162, -20, -152, -48, -120, -54, -98, -24, -84, -15, -84, 15, -98, 24, -120, 54, -152, 48, -162, 20, -180, 10]),
				_box(&"trim", -84, -17, -70, 17),
				_box(&"trim", 74, -11, 82, 11),
				_disc(&"trim", 157, 0, 14)],
				"lines": [_p(&"main", [-168, -8, -90, -8]), _p(&"main", [-168, 8, -90, 8]), _p(&"secondary", [98, -8, 104, 8]), _p(&"secondary", [118, -8, 124, 8])],
				"sockets": [Vector2(-128, 0), Vector2(157, 0), Vector2(-77, 0)]}
		&"bow":
			return {"parts": [
				_strip(&"trim", [-170, 20, 170, 20], 3.0),
				_strip(&"main", _bow_path(-172, -24), 13.0),
				_strip(&"main", _bow_path(24, 172), 13.0),
				_strip(&"secondary", _bow_path(-26, 26), 20.0),
				_disc(&"trim", -173, 17, 8), _disc(&"trim", 173, 17, 8)],
				"sockets": [Vector2(0, -46), Vector2(-60, -37), Vector2(60, -37)]}
		&"caster":
			return {"parts": [
				_p(&"main", [-100, -8, 172, -6, 172, 6, -100, 8]),
				_p(&"secondary", [-184, 0, -152, -22, -112, 0, -152, 22]),
				_p(&"trim", [-94, -11, -106, -34, -142, -48, -122, -24, -106, 0, -122, 24, -142, 48, -106, 34, -94, 11]),
				_box(&"trim", 40, -10, 52, 10), _box(&"trim", 164, -9, 180, 9)],
				"lines": [_p(&"secondary", [-184, 0, -112, 0]), _p(&"secondary", [-152, -22, -152, 22])],
				"sockets": [Vector2(-98, 0), Vector2(46, 0), Vector2(0, 0)]}
		&"fist":
			return {"parts": [
				_p(&"secondary", [18, -36, 128, -48, 142, -42, 142, 42, 128, 48, 18, 36]),
				_p(&"main", [-104, -32, -86, -46, 24, -42, 24, 42, -72, 46, -98, 36, -106, 10]),
				_box(&"trim", -122, -34, -98, -18), _box(&"trim", -124, -14, -100, 2),
				_box(&"trim", -124, 6, -100, 22), _box(&"trim", -118, 26, -92, 40),
				_box(&"trim", -44, -62, 106, -48)],
				"lines": [_p(&"main", [-98, -16, -40, -16]), _p(&"main", [-100, 4, -40, 4]), _p(&"main", [-98, 24, -40, 24]), _p(&"secondary", [60, -40, 60, 40]), _p(&"secondary", [104, -45, 104, 45])],
				"sockets": [Vector2(-8, 0), Vector2(82, 0), Vector2(122, 0)]}
		&"plate":
			var parts := [
				_p(&"liner", [-30, -84, 30, -84, 30, -60, 10, -48, -10, -48, -30, -60]),
				_p(&"main", [-28, -64, -10, -52, 10, -52, 28, -64, 50, -62, 46, -30, 58, -8, 48, 38, 0, 48, -48, 38, -58, -8, -46, -30, -50, -62])]
			parts.append_array(_pair(&"secondary", [46, -66, 74, -72, 98, -52, 104, -20, 82, -12, 58, -24, 46, -44]))
			parts.append_array(_pair(&"secondary", [3, 60, 48, 50, 56, 78, 8, 90]))
			parts.append(_p(&"trim", [-48, 38, 0, 48, 48, 38, 48, 50, 0, 60, -48, 50]))
			return {"parts": parts,
				"lines": [_p(&"main", [0, -52, 0, 48]), _p(&"main", [-46, 4, 0, 16, 46, 4]), _p(&"secondary", [58, -46, 98, -40]), _p(&"secondary", [-58, -46, -98, -40])],
				"sockets": [Vector2(0, -26), Vector2(0, 54), Vector2(78, -46), Vector2(-78, -46)]}
		&"gambeson":
			var parts := _pair(&"liner", [44, -70, 72, -62, 108, 8, 82, 22, 42, -26])
			parts.append(_p(&"secondary", [-48, -74, -18, -78, 0, -60, 18, -78, 48, -74, 46, -10, 58, 88, -58, 88, -46, -10]))
			for row in 3:
				for x in [-42.0, -13.0, 16.0]:
					parts.append(_box(&"main", x, -48.0 + row * 24.0, x + 26.0, -27.0 + row * 24.0))
			parts.append(_p(&"trim", [-48, 26, 48, 26, 50, 38, -50, 38]))
			parts.append_array(_pair(&"trim", [82, 22, 108, 8, 112, 16, 86, 31]))
			return {"parts": parts,
				"lines": [_p(&"secondary", [0, 38, 0, 88])],
				"sockets": [Vector2(-18, 32), Vector2(18, 32), Vector2(0, -53)]}
		&"tower_shield":
			var parts := [_p(&"liner", [-72, -86, 72, -86, 78, -76, 78, 78, 0, 94, -78, 78, -78, -76])]
			parts.append(_p(&"main", [-64, -76, 64, -76, 68, 70, 0, 84, -68, 70]))
			parts.append(_p(&"secondary", [-68, -14, 68, -14, 68, 14, -68, 14]))
			parts.append(_p(&"secondary", [-10, -76, 10, -76, 10, 82, 0, 84, -10, 82]))
			parts.append(_disc(&"trim", 0, 0, 24))
			parts.append_array(_pair(&"trim", [48, -76, 64, -76, 65, -52, 48, -60]))
			parts.append_array(_pair(&"trim", [48, 58, 67, 50, 68, 70, 48, 74]))
			return {"parts": parts,
				"lines": [_p(&"main", [14, -44, 60, -44]), _p(&"main", [-14, -44, -60, -44]), _p(&"main", [14, 42, 62, 42]), _p(&"main", [-14, 42, -62, 42])],
				"dots": _dots(&"secondary", 32, 60, 0, 3, 2.6) + _dots(&"secondary", -60, -32, 0, 3, 2.6),
				"sockets": [Vector2(0, 0), Vector2(0, -52), Vector2(0, 54)]}
		&"kite_shield":
			var parts := [_p(&"liner", [-66, -70, -34, -86, 0, -90, 34, -86, 66, -70, 62, -10, 36, 50, 0, 96, -36, 50, -62, -10])]
			parts.append(_p(&"main", [-56, -64, -30, -76, 0, -80, 30, -76, 56, -64, 52, -10, 30, 44, 0, 82, -30, 44, -52, -10]))
			parts.append(_p(&"secondary", [-54, -34, 0, -2, 54, -34, 53, -12, 0, 22, -53, -12]))
			parts.append(_p(&"trim", [-5, -80, 5, -80, 6, 74, 0, 82, -6, 74]))
			parts.append(_disc(&"trim", 0, 8, 17))
			return {"parts": parts,
				"lines": [_p(&"main", [18, 26, 18, 54]), _p(&"main", [-18, 26, -18, 54]), _p(&"main", [22, -68, 44, -58]), _p(&"main", [-22, -68, -44, -58])],
				"dots": _dots(&"secondary", 30, 44, -16, 2, 2.4) + _dots(&"secondary", -44, -30, -16, 2, 2.4),
				"sockets": [Vector2(0, 8), Vector2(0, -52), Vector2(0, 50)]}
		&"sigil_barrier":
			var parts := [_p(&"liner", [-46, -88, 46, -88, 82, -48, 82, 48, 46, 88, -46, 88, -82, 48, -82, -48])]
			parts.append(_p(&"main", [-40, -78, 40, -78, 72, -42, 72, 42, 40, 78, -40, 78, -72, 42, -72, -42]))
			parts.append(_p(&"secondary", [0, -58, 50, 0, 0, 58, -50, 0]))
			parts.append(_p(&"trim", [0, -30, 26, 0, 0, 30, -26, 0]))
			parts.append_array(_pair(&"trim", [50, -8, 78, -8, 78, 8, 50, 8]))
			return {"parts": parts,
				"lines": [_p(&"main", [30, -70, 62, -36]), _p(&"main", [-30, -70, -62, -36]), _p(&"main", [30, 70, 62, 36]), _p(&"main", [-30, 70, -62, 36]), _p(&"secondary", [0, -52, 0, -34]), _p(&"secondary", [0, 34, 0, 52])],
				"dots": _dots(&"main", -24, 24, -68, 3, 2.4) + _dots(&"main", -24, 24, 68, 3, 2.4),
				"sockets": [Vector2(0, 0), Vector2(64, 0), Vector2(-64, 0)]}
		&"buckler":
			return {"parts": [
				_disc(&"liner", 0, 0, 86), _disc(&"trim", 0, 0, 80), _disc(&"main", 0, 0, 68),
				_box(&"secondary", -68, -8, 68, 8), _box(&"secondary", -8, -68, 8, 68), _disc(&"secondary", 0, 0, 28), _disc(&"trim", 0, 0, 13)],
				"lines": [_p(&"main", [18, -52, 44, -36, 54, -18]), _p(&"main", [-18, -52, -44, -36, -54, -18]), _p(&"main", [18, 52, 44, 36, 54, 18]), _p(&"main", [-18, 52, -44, 36, -54, 18])],
				"dots": _dots(&"secondary", 40, 60, 0, 2, 2.6) + _dots(&"secondary", -60, -40, 0, 2, 2.6),
				"sockets": [Vector2(0, 0), Vector2(0, -50), Vector2(0, 50)]}
		&"mystic_buckler":
			return {"parts": [
				_disc(&"liner", 0, 0, 86), _disc(&"secondary", 0, 0, 80), _disc(&"main", 0, 0, 62),
				_p(&"trim", [0, -62, 12, -12, 62, 0, 12, 12, 0, 62, -12, 12, -62, 0, -12, -12]), _disc(&"secondary", 0, 0, 16)],
				"lines": [_p(&"main", [24, -42, 42, -24]), _p(&"main", [-24, -42, -42, -24]), _p(&"main", [24, 42, 42, 24]), _p(&"main", [-24, 42, -42, 24])],
				"dots": _dots(&"secondary", -20, 20, -68, 3, 2.4) + _dots(&"secondary", -20, 20, 68, 3, 2.4),
				"sockets": [Vector2(0, 0), Vector2(0, -38), Vector2(0, 38)]}
		&"rune_shield":
			var parts := [_p(&"liner", [0, -94, 52, -74, 66, -20, 54, 40, 0, 94, -54, 40, -66, -20, -52, -74])]
			parts.append(_p(&"secondary", [0, -86, 46, -68, 59, -20, 48, 36, 0, 84, -48, 36, -59, -20, -46, -68]))
			parts.append(_p(&"main", [0, -70, 34, -56, 45, -18, 37, 28, 0, 64, -37, 28, -45, -18, -34, -56]))
			parts.append(_strip(&"trim", [0, -48, 24, -14, 0, 20, -24, -14, 0, -48], 7))
			parts.append(_box(&"trim", -3.5, 18, 3.5, 48))
			return {"parts": parts,
				"lines": [_p(&"main", [30, -42, 36, -14, 30, 20]), _p(&"main", [-30, -42, -36, -14, -30, 20])],
				"dots": [[&"secondary", Vector2(0, -78), 2.6], [&"secondary", Vector2(52, -20), 2.6], [&"secondary", Vector2(-52, -20), 2.6], [&"secondary", Vector2(0, 74), 2.6]],
				"sockets": [Vector2(0, -14), Vector2(0, -56), Vector2(0, 52)]}
		&"leathers":
			var parts := [_p(&"liner", [-22, -84, 22, -84, 14, -54, 0, -44, -14, -54])]
			parts.append_array(_pair(&"main", [4, -44, 18, -58, 26, -80, 48, -74, 56, -44, 48, -8, 56, 44, 4, 52]))
			parts.append_array(_pair(&"secondary", [46, -78, 74, -70, 86, -44, 62, -34, 54, -46]))
			parts.append_array(_pair(&"secondary", [6, 64, 58, 56, 68, 86, 36, 92, 8, 86]))
			parts.append(_p(&"trim", [-56, 44, 0, 52, 56, 44, 58, 56, 0, 64, -58, 56]))
			return {"parts": parts,
				"lines": [_p(&"main", [10, -36, 10, 46]), _p(&"main", [-10, -36, -10, 46]), _p(&"main", [-10, -24, 10, -14]), _p(&"main", [-10, -4, 10, 6]), _p(&"main", [-10, 16, 10, 26])],
				"sockets": [Vector2(0, 54), Vector2(30, -40), Vector2(-30, -40)]}
		&"nightweave":
			var parts := [_p(&"liner", [-26, -84, 26, -84, 20, -58, 0, -46, -20, -58])]
			parts.append(_p(&"main", [-34, -78, -18, -60, 0, -46, 18, -60, 34, -78, 48, -70, 42, -14, 60, 88, 22, 70, 0, 90, -22, 70, -60, 88, -42, -14, -48, -70]))
			parts.append_array(_pair(&"main", [48, -70, 68, -60, 96, 10, 74, 22, 42, -20]))
			parts.append(_p(&"secondary", [-36, -64, -22, -68, 40, 4, 42, 22]))
			parts.append(_p(&"trim", [-41, 8, 41, 8, 43, 22, -43, 22]))
			parts.append_array(_pair(&"trim", [74, 22, 96, 10, 102, 24, 80, 36]))
			return {"parts": parts,
				"lines": [_p(&"main", [22, 28, 26, 66]), _p(&"main", [-22, 28, -26, 66])],
				"sockets": [Vector2(0, 15), Vector2(-22, -44), Vector2(22, -30)]}
		&"helm":
			var parts := [_p(&"liner", [-40, 44, 40, 44, 52, 74, -52, 74])]
			parts.append(_p(&"main", [-58, 40, -62, -10, -46, -52, -18, -74, 18, -74, 46, -52, 62, -10, 58, 40, 26, 58, -26, 58]))
			parts.append(_p(&"secondary", [-52, -14, 0, -22, 52, -14, 46, 34, 20, 52, 0, 56, -20, 52, -46, 34]))
			parts.append(_p(&"trim", [-7, -84, 7, -84, 9, -22, -9, -22]))
			parts.append(_p(&"trim", [-60, -18, 0, -28, 60, -18, 60, -8, 0, -18, -60, -8]))
			return {"parts": parts,
				"lines": [_p(&"secondary", [-40, 4, -8, 8]), _p(&"secondary", [40, 4, 8, 8]), _p(&"secondary", [0, -14, 0, 52])],
				"dots": _dots(&"secondary", -28, -10, 26, 3, 2.4) + _dots(&"secondary", 10, 28, 26, 3, 2.4),
				"sockets": [Vector2(0, -50), Vector2(-46, -12), Vector2(46, -12)]}
		&"hood":
			var parts := [_p(&"main", [-6, -86, 26, -76, 54, -40, 60, 14, 78, 64, 40, 82, 0, 74, -40, 82, -78, 64, -60, 14, -50, -44, -28, -72])]
			parts.append(_p(&"liner", [0, -50, 28, -32, 38, 6, 28, 44, 0, 58, -28, 44, -38, 6, -28, -32]))
			parts.append(_p(&"secondary", [-34, 18, 0, 10, 34, 18, 28, 46, 0, 60, -28, 46]))
			parts.append_array(_pair(&"trim", [0, -60, 34, -38, 46, 6, 34, 50, 28, 44, 38, 6, 28, -32, 0, -50]))
			return {"parts": parts,
				"lines": [_p(&"main", [54, 20, 66, 62]), _p(&"main", [-54, 20, -66, 62]), _p(&"secondary", [-28, 30, 0, 24, 28, 30])],
				"sockets": [Vector2(0, -55), Vector2(-36, 34), Vector2(36, 34)]}
		&"gauntlets":
			var parts := _pair(&"liner", [34, 62, 96, 62, 100, 78, 30, 78])
			parts.append_array(_pair(&"main", [40, -8, 90, -8, 100, 64, 30, 64]))
			parts.append_array(_pair(&"secondary", [38, -46, 86, -46, 92, -8, 38, -8]))
			for i in 4:
				parts.append_array(_pair(&"secondary", [38 + i * 12.5, -82 + absf(i - 1.5) * 6.0, 48 + i * 12.5, -82 + absf(i - 1.5) * 6.0, 48 + i * 12.5, -48, 38 + i * 12.5, -48]))
			parts.append_array(_pair(&"secondary", [38, -38, 24, -52, 16, -44, 22, -20, 38, -8]))
			parts.append_array(_pair(&"trim", [36, -14, 94, -14, 96, -2, 36, -2]))
			return {"parts": parts,
				"lines": [_p(&"main", [36, 20, 94, 20]), _p(&"main", [-36, 20, -94, 20]), _p(&"main", [34, 42, 97, 42]), _p(&"main", [-34, 42, -97, 42])],
				"sockets": [Vector2(65, 31), Vector2(-65, 31), Vector2(65, -28)]}
		&"gloves":
			var parts := _pair(&"liner", [36, 58, 90, 58, 94, 76, 32, 76])
			parts.append_array(_pair(&"main", [40, -44, 84, -44, 88, 0, 90, 60, 36, 60, 38, 0]))
			for i in 4:
				parts.append_array(_pair(&"main", [40 + i * 11.5, -78 + absf(i - 1.5) * 7.0, 49 + i * 11.5, -78 + absf(i - 1.5) * 7.0, 49 + i * 11.5, -44, 40 + i * 11.5, -44]))
			parts.append_array(_pair(&"main", [40, -34, 26, -48, 18, -40, 24, -14, 39, -2]))
			parts.append_array(_pair(&"secondary", [46, -36, 78, -36, 80, -8, 46, -8]))
			parts.append_array(_pair(&"trim", [37, 10, 89, 10, 89, 22, 37, 22]))
			return {"parts": parts,
				"lines": [_p(&"main", [50, 28, 50, 56]), _p(&"main", [-50, 28, -50, 56]), _p(&"main", [76, 28, 76, 56]), _p(&"main", [-76, 28, -76, 56])],
				"sockets": [Vector2(62, -22), Vector2(-62, -22), Vector2(63, 16)]}
		&"sabatons":
			var parts := _pair(&"liner", [30, -84, 72, -84, 70, -70, 32, -70])
			parts.append_array(_pair(&"main", [28, -72, 74, -72, 70, 22, 32, 22]))
			parts.append_array(_pair(&"secondary", [30, 22, 72, 22, 110, 48, 128, 74, 28, 74]))
			parts.append_array(_pair(&"trim", [26, -44, 50, -56, 76, -44, 72, -20, 50, -12, 30, -20]))
			parts.append_array(_pair(&"trim", [26, 74, 130, 74, 130, 84, 26, 84]))
			return {"parts": parts,
				"lines": [_p(&"main", [51, -8, 51, 20]), _p(&"main", [-51, -8, -51, 20]), _p(&"secondary", [70, 28, 60, 72]), _p(&"secondary", [-70, 28, -60, 72]), _p(&"secondary", [92, 42, 84, 72]), _p(&"secondary", [-92, 42, -84, 72])],
				"sockets": [Vector2(51, -34), Vector2(-51, -34), Vector2(51, 48)]}
		&"boots":
			var parts := _pair(&"liner", [28, -84, 76, -84, 74, -66, 30, -66])
			parts.append_array(_pair(&"main", [30, -68, 74, -68, 68, 16, 100, 44, 118, 56, 120, 72, 28, 72, 32, 16]))
			parts.append_array(_pair(&"secondary", [28, -68, 76, -68, 76, -46, 52, -38, 28, -46]))
			parts.append_array(_pair(&"trim", [30, 4, 70, 4, 72, 16, 30, 16]))
			parts.append_array(_pair(&"trim", [26, 72, 122, 72, 122, 82, 26, 82]))
			return {"parts": parts,
				"lines": [_p(&"main", [51, -32, 51, 0]), _p(&"main", [-51, -32, -51, 0]), _p(&"main", [84, 36, 76, 68]), _p(&"main", [-84, 36, -76, 68])],
				"sockets": [Vector2(51, 10), Vector2(-51, 10), Vector2(52, -54)]}
		&"cloth_robe":
			var parts := [_p(&"liner", [-20, -84, 20, -84, 16, -44, 0, -30, -16, -44])]
			parts.append_array(_pair(&"main", [32, -76, 54, -66, 110, 16, 76, 38, 36, -20]))
			parts.append(_p(&"main", [-36, -78, -18, -80, 0, -36, 18, -80, 36, -78, 40, -20, 36, 6, 72, 88, -72, 88, -36, 6, -40, -20]))
			parts.append_array(_pair(&"secondary", [18, -80, 32, -78, 20, -30, 22, 80, 4, 80, 4, -28]))
			parts.append(_p(&"trim", [-37, 0, 37, 0, 39, 13, -39, 13]))
			parts.append_array(_pair(&"trim", [76, 38, 110, 16, 115, 25, 80, 48]))
			parts.append(_box(&"trim", -72, 80, 72, 90))
			return {"parts": parts,
				"lines": [_p(&"main", [40, 16, 56, 80]), _p(&"main", [-40, 16, -56, 80])],
				"sockets": [Vector2(-14, 6), Vector2(14, 6), Vector2(0, -52)]}
	return _build_gun(id)

## Dots of one radius along a row, for rivets and jacket vents.
static func _dots(role: StringName, x0: float, x1: float, y: float, n: int, r: float) -> Array:
	var result := []
	for i in n:
		result.append([role, Vector2(lerpf(x0, x1, i / maxf(n - 1.0, 1.0)), y), r])
	return result

## Upright cooling fins between two x positions, as detail lines.
static func _fins(role: StringName, x0: float, x1: float, y0: float, y1: float, n: int) -> Array:
	var result := []
	for i in n:
		var x := lerpf(x0, x1, i / maxf(n - 1.0, 1.0))
		result.append(_p(role, [x, y0, x, y1]))
	return result

## A brass telescope: a tube with flared ends on two rings.
static func _telescope(x: float, y: float) -> Array:
	return [
		_p(&"sight", [x - 58, y - 9, x - 40, y - 5, x + 34, y - 5, x + 50, y - 11, x + 62, y - 11, x + 62, y + 11, x + 50, y + 11, x + 34, y + 5, x - 40, y + 5, x - 58, y + 9]),
		_box(&"sight", x - 30, y + 5, x - 22, y + 16), _box(&"sight", x + 16, y + 5, x + 24, y + 16)]

## Dieselpunk guns: riveted receivers, vented or finned barrels, drum, pan
## and stick magazines, brass sights, wooden furniture.
static func _build_gun(id: StringName) -> Dictionary:
	# A straight-wristed wooden rifle butt with a drop at the heel.
	var butt := [-78, -20, -78, 12, -108, 18, -178, 46, -186, 42, -188, -4, -180, -8, -108, -12]
	match id:
		&"firearm":
			# Broomhandle: box magazine ahead of the trigger, slim stepped barrel.
			return {"parts": [
				_strip(&"body", [-34, 10, -30, 30, -4, 30, 0, 10], 5.0),
				_p(&"grip", [-76, 8, -42, 8, -44, 30, -54, 70, -64, 80, -86, 76, -92, 66, -78, 34]),
				_box(&"barrel", 58, -24, 150, -12), _box(&"barrel", 146, -27, 158, -9),
				_p(&"body", [-90, -30, 48, -30, 62, -24, 62, -8, 40, 0, 40, 40, 2, 40, 2, 10, -78, 10, -90, -6]),
				_disc(&"body", -96, -34, 9),
				_p(&"sight", [-50, -30, -44, -42, -24, -36, -20, -30]), _p(&"sight", [140, -26, 146, -38, 152, -38, 152, -26])],
				"lines": [_p(&"body", [-74, -20, 20, -20, 20, -4, -74, -4, -74, -20]), _p(&"body", [6, 26, 36, 26])] + _fins(&"grip", -70, -56, 24, 66, 3),
				"dots": _dots(&"body", -82, 34, -25, 5, 2.0) + [[&"body", Vector2(-96, -34), 3.5]]}
		&"revolver":
			# A heavy hand cannon: vented rib, fluted cylinder, bird's-head grip.
			return {"parts": [
				_strip(&"body", [-30, 12, -26, 34, 6, 34, 14, 10], 5.0),
				_p(&"grip", [-72, 6, -30, 12, -36, 34, -46, 58, -62, 74, -86, 74, -98, 60, -92, 42, -80, 26]),
				_p(&"barrel", [42, -26, 160, -24, 160, -8, 42, -4]), _box(&"barrel", 42, -36, 168, -27), _box(&"barrel", 158, -27, 170, -5),
				_strip(&"barrel", [44, 3, 126, 3], 8.0),
				_p(&"body", [-72, -38, 44, -38, 44, 10, -24, 16, -72, 12, -86, -8]),
				_p(&"body", [-84, -8, -70, -30, -84, -48, -98, -42, -90, -26]),
				_p(&"body", [-26, -34, 26, -34, 32, -24, 32, 4, 26, 13, -26, 13, -32, 4, -32, -24]),
				_p(&"sight", [148, -36, 158, -48, 166, -48, 166, -36]), _box(&"sight", -62, -46, -46, -38)],
				"lines": [_p(&"body", [-22, -20, 22, -20]), _p(&"body", [-22, -10, 26, -10]), _p(&"body", [-22, 0, 22, 0])],
				"dots": _dots(&"barrel", 58, 146, -31.5, 6, 2.6) + [[&"grip", Vector2(-68, 44), 5.0], [&"body", Vector2(-54, -4), 3.0]]}
		&"machine_pistol":
			# Tube receiver, stubby vented jacket, long stick magazine.
			return {"parts": [
				_strip(&"body", [-36, 8, -32, 28, -6, 28, -2, 8], 5.0),
				_p(&"grip", [-76, 8, -44, 8, -48, 34, -56, 72, -90, 68, -80, 34]),
				_p(&"body", [12, 6, 36, 6, 36, 84, 12, 84]),
				_box(&"barrel", 54, -30, 116, -4), _box(&"barrel", 116, -24, 136, -10),
				_box(&"body", -98, -30, 58, 0), _box(&"body", -110, -26, -98, -4), _box(&"body", -78, 0, 44, 10),
				_strip(&"body", [-30, -28, -34, -46], 7.0),
				_box(&"sight", -70, -40, -58, -30), _p(&"sight", [100, -30, 104, -42, 112, -42, 112, -30])],
				"lines": [_p(&"body", [-50, -20, 34, -20])] + [_p(&"body", [12, 24, 36, 24]), _p(&"body", [12, 74, 36, 74])],
				"dots": _dots(&"barrel", 66, 106, -23, 4, 3.0) + _dots(&"barrel", 66, 106, -11, 4, 3.0) + _dots(&"body", -88, 48, -5, 6, 1.8)}
		&"smg":
			# Trench broom: drum magazine, finned barrel, muzzle compensator, foregrip.
			return {"parts": [
				_p(&"stock", butt),
				_strip(&"body", [-32, 12, -28, 32, -4, 32, 0, 10], 5.0),
				_p(&"grip", [-70, 12, -40, 12, -46, 36, -52, 68, -82, 66, -76, 36]),
				_p(&"grip", [84, -6, 110, -6, 108, 18, 112, 52, 88, 54, 86, 20]),
				_box(&"barrel", 62, -26, 156, -6), _p(&"barrel", [156, -30, 184, -30, 190, -20, 190, -4, 156, -4]),
				_disc(&"body", 32, 34, 34),
				_p(&"body", [-80, -32, 64, -32, 64, 6, 50, 14, -80, 14]),
				_strip(&"body", [0, -32, 0, -44], 8.0),
				_box(&"sight", -62, -43, -46, -32), _p(&"sight", [162, -30, 168, -42, 176, -42, 176, -30])],
				"lines": _fins(&"barrel", 72, 148, -26, -6, 11) + [_p(&"body", [-66, -20, 50, -20])],
				"dots": _dots(&"body", -72, 56, 6, 6, 2.0) + [[&"body", Vector2(32, 38), 7.0]]}
		&"battle_rifle":
			# A heavy automatic rifle: riveted receiver, box magazine, vented
			# wooden-era lines, a finned muzzle brake and a brass telescope.
			return {"parts": [
				_p(&"stock", butt),
				_strip(&"body", [-32, 14, -28, 34, -4, 34, 0, 12], 5.0),
				_p(&"grip", [-68, 14, -40, 14, -46, 38, -54, 68, -82, 64, -74, 38]),
				_p(&"body", [14, 14, 50, 14, 50, 52, 14, 52]),
				_box(&"barrel", 128, -20, 174, -9), _box(&"barrel", 172, -26, 194, -3),
				_box(&"barrel", 66, -28, 130, 0), _strip(&"barrel", [68, 7, 142, 7], 8.0),
				_p(&"body", [-80, -30, 68, -30, 68, 14, -80, 14])] + _telescope(-6, -46),
				"lines": _fins(&"barrel", 178, 188, -26, -3, 3) + [_p(&"body", [-24, -20, 32, -20, 32, -6, -24, -6, -24, -20]), _p(&"body", [14, 30, 50, 30])],
				"dots": _dots(&"body", -72, 60, 7, 7, 2.0) + _dots(&"barrel", 76, 120, -14, 4, 3.6)}
		&"bolt_rifle":
			# A long marksman's rifle: full wooden stock, turned bolt, brass telescope.
			return {"parts": [
				_box(&"barrel", 28, -21, 184, -12), _box(&"barrel", 182, -25, 196, -8),
				_strip(&"body", [-50, 14, -48, 32, -24, 32, -20, 12], 5.0),
				_p(&"grip", [-104, 6, -64, 12, -78, 34, -90, 46, -112, 40]),
				_p(&"stock", [-188, -6, -182, 42, -106, 16, -60, 16, 116, 4, 122, -4, 116, -10, -72, -10, -104, -14]),
				_box(&"body", -76, -26, 32, -9),
				_p(&"body", [-20, 10, 16, 8, 14, 24, -18, 26]),
				_strip(&"body", [-58, -18, -48, -2, -46, 8], 5.0), _disc(&"body", -45, 11, 6),
				_strip(&"body", [64, -23, 64, 8], 6.0), _strip(&"body", [106, -23, 106, 6], 6.0)] + _telescope(-18, -42),
				"lines": [_p(&"body", [-42, -18, 24, -18]), _p(&"stock", [-174, -4, -170, 34])],
				"dots": [[&"stock", Vector2(-146, 12), 4.0]] + _dots(&"body", -68, 24, -13, 4, 1.8)}
		&"lever_rifle":
			# Brass-framed repeater: big loop lever, octagonal barrel, tube magazine.
			return {"parts": [
				_p(&"stock", [-62, -22, -62, 10, -104, 18, -180, 46, -188, 40, -190, 0, -104, -14]),
				_strip(&"body", [-22, 10, -22, 32, -42, 42, -80, 40, -92, 28, -80, 20, -56, 14], 6.0),
				_box(&"barrel", 32, -28, 190, -15), _box(&"barrel", 32, -13, 170, -3),
				_p(&"grip", [40, -16, 118, -16, 114, 8, 40, 10]),
				_p(&"body", [-66, -30, 36, -30, 36, 10, -66, 13]),
				_p(&"body", [-66, -28, -58, -30, -70, -46, -82, -42]),
				_strip(&"body", [146, -28, 146, -1], 7.0),
				_p(&"sight", [-36, -30, -30, -44, -20, -44, -14, -30]), _p(&"sight", [168, -28, 174, -40, 182, -40, 182, -28])],
				"lines": [_p(&"body", [-30, -20, 16, -20, 16, -6, -30, -6, -30, -20]), _p(&"barrel", [122, -21, 186, -21])] + _fins(&"grip", 56, 100, -8, 4, 5),
				"dots": _dots(&"body", -56, 28, 5, 4, 2.2)}
		&"pump_shotgun":
			# Trench gun: vented heat shield over the barrel, ribbed wooden slide.
			return {"parts": [
				_p(&"stock", [-62, -20, -62, 12, -84, 34, -98, 32, -102, 20, -178, 46, -186, 42, -188, 0, -102, -12]),
				_strip(&"body", [-42, 10, -38, 30, -12, 30, -6, 8], 5.0),
				_box(&"barrel", 38, -24, 192, -14), _box(&"barrel", 42, -35, 162, -24), _box(&"barrel", 38, -12, 168, -2),
				_box(&"barrel", 160, -28, 174, 2),
				_p(&"grip", [66, -14, 140, -14, 144, -8, 140, 12, 70, 12, 64, -2]),
				_p(&"body", [-64, -32, 42, -32, 42, 6, 30, 12, -64, 13]),
				_box(&"sight", 178, -33, 187, -24)],
				"lines": _fins(&"grip", 76, 132, -13, 11, 8) + [_p(&"body", [-16, -22, 26, -22, 26, -9, -16, -9, -16, -22])],
				"dots": _dots(&"barrel", 54, 150, -29.5, 9, 2.8) + _dots(&"body", -56, -28, -24, 3, 2.0)}
		&"loaded_shotgun":
			# Side-hammer double barrel with banded barrels and sideplates.
			return {"parts": [
				_p(&"stock", [-50, -18, -50, 12, -96, 20, -176, 48, -184, 44, -188, 4, -96, -10]),
				_strip(&"body", [-36, 12, -32, 34, -4, 34, 2, 10], 5.0),
				_box(&"barrel", 24, -36, 182, -18), _box(&"barrel", 24, -16, 182, 2),
				_p(&"grip", [30, 2, 110, 2, 102, 16, 30, 18]),
				_p(&"body", [-52, -30, -30, -38, 28, -38, 28, 14, -52, 14]),
				_p(&"body", [-40, -32, -26, -36, -34, -54, -48, -52]),
				_strip(&"body", [128, -38, 128, 4], 8.0), _strip(&"body", [172, -38, 172, 4], 6.0),
				_disc(&"sight", 176, -42, 5)],
				"lines": [_p(&"body", [-40, -22, 6, -26, 16, -12, 6, 4, -40, 6, -40, -22])] + _fins(&"grip", 46, 90, 5, 14, 5),
				"dots": [[&"body", Vector2(18, -4), 5.0], [&"body", Vector2(-32, -14), 2.2], [&"body", Vector2(-32, -2), 2.2]]}
		&"machine_gun":
			# Pan magazine on top, a fat finned cooling jacket, a bipod.
			return {"parts": [
				_p(&"stock", [-92, -22, -92, 12, -118, 16, -178, 38, -188, 34, -188, -12, -178, -16, -118, -16]),
				_strip(&"barrel", [128, 0, 106, 76], 6.0), _strip(&"barrel", [132, 0, 156, 76], 6.0),
				_strip(&"body", [-46, 14, -42, 34, -18, 34, -14, 12], 5.0),
				_p(&"grip", [-82, 14, -54, 14, -58, 38, -66, 70, -94, 66, -88, 38]),
				_p(&"barrel", [38, -30, 150, -30, 158, -24, 158, 0, 150, 6, 38, 6]), _p(&"barrel", [158, -18, 184, -22, 194, -26, 194, 2, 184, -2, 158, -6]),
				_p(&"body", [-94, -30, 42, -30, 42, 14, -94, 14]),
				_p(&"body", [-58, -48, -50, -54, 38, -54, 46, -48, 46, -38, 38, -32, -50, -32, -58, -38]),
				_strip(&"body", [-78, -8, -78, 2, -70, 2], 6.0),
				_box(&"sight", -86, -46, -72, -30), _p(&"sight", [138, -30, 142, -44, 150, -44, 150, -28])],
				"lines": _fins(&"barrel", 50, 148, -29, 5, 13) + _fins(&"body", -44, 32, -52, -34, 9),
				"dots": _dots(&"body", -60, 34, 7, 6, 2.2) + _dots(&"body", -60, 34, -23, 6, 2.2)}
		&"crossbow":
			# Leaf-spring steel prod, cable and pulleys, a geared crank on the side.
			return {"parts": [
				_p(&"stock", [-76, -14, -76, 12, -104, 18, -176, 42, -186, 38, -188, -4, -104, -10]),
				_strip(&"body", [-36, 10, -32, 30, -8, 30, -2, 8], 5.0),
				_p(&"grip", [-74, 10, -44, 10, -50, 34, -58, 64, -88, 60, -80, 34]),
				_strip(&"barrel", [90, -70, 12, -12, 90, 60], 2.5),
				_strip(&"barrel", [90, -72, 118, -50, 134, -24, 138, -5, 134, 14, 118, 40, 90, 62], 9.0),
				_strip(&"barrel", [116, -36, 126, -20, 129, -5, 126, 10, 116, 26], 7.0),
				_disc(&"barrel", 90, -70, 8), _disc(&"barrel", 90, 60, 8),
				_p(&"body", [-78, -16, 142, -14, 152, -20, 160, -20, 160, 10, 152, 10, 142, 4, -78, 14]),
				_disc(&"body", 30, 6, 17), _strip(&"body", [30, 6, 44, 34, 58, 34], 5.0),
				_p(&"sight", [-46, -16, -42, -38, -34, -38, -30, -24, -8, -24, -6, -16])],
				"lines": [_p(&"body", [8, -10, 134, -9])],
				"dots": [[&"body", Vector2(30, 6), 5.0]] + _dots(&"body", -66, -4, 0, 4, 2.0) + [[&"barrel", Vector2(90, -70), 2.5], [&"barrel", Vector2(90, 60), 2.5]]}
	return {}
