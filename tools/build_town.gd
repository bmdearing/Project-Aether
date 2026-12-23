extends SceneTree
## Lays out a town and bakes it to data/world/towns/<node id>.bin (TownGround):
## where each building stands, and ground levelled and paved for it.
##   Godot --headless --path . --script res://tools/build_town.gd [-- picture.png]
## Run it again after changing PLAN, a model's footprint, the town's node or the land's heights.
##
## A town is a round courtyard with streets running out of it. Each side of a street
## is filled in order from `left` and `right` (seen walking out), models by name
## without "tv_", numbers for gaps in metres; whatever would touch something
## already standing moves along until it fits. After its lists, a street carries on with
## buildings picked for how far out it is, and so do the cross streets.

## Footprints in metres round each model's middle, seen from the street: left, right, front, back.
## `side` rows have shared walls; `props` stand round the model at (right, out of the front), turn.
const WIDTH := {
	"row_01": 6.0, "row_02": 7.5, "row_03": 7.0, "row_04": 6.5, "row_05": 7.5, "row_06": 6.0, "row_07": 8.0, "row_08": 7.0, "row_09": 5.5,
	"row_10": 6.5, "row_11": 6.0, "row_12": 7.0, "row_13": 9.0, "row_14": 8.0, "row_15": 8.0,
	"shop_01": 7.0, "shop_02": 8.0, "shop_03": 6.5, "shop_04": 9.0, "shop_05": 7.0, "gunsmith": 8.0,
}
const DEPTH := {"row_12": 8.0, "row_13": 10.0}
const ROWS := ["row_01", "row_02", "row_03", "row_04", "row_05", "row_06", "row_07", "row_08", "row_09", "row_10", "row_11", "row_12", "row_13", "row_14", "row_15"]
const FOOT := {
	"smithy": [5.9, 5.9, 4.9, 4.9], "machine": [11.0, 8.4, 5.7, 5.7], "carpenter": [7.7, 6.4, 5.6, 5.5], "steamhouse": [6.2, 6.2, 5.3, 5.3],
	"cottage": [6.9, 4.2, 3.6, 3.6], "villa": [7.0, 8.5, 6.5, 4.8], "inn": [8.0, 8.0, 5.6, 5.4], "hall": [9.0, 9.0, 7.4, 6.4],
	"warehouse": [6.4, 6.4, 7.0, 7.2], "customs": [4.4, 4.4, 4.0, 4.4],
}
const PROPS := {
	"smithy": [["props/anvil_block", 3.6, 6.4, 20], ["props/ore_coal", -7.6, 2.0, 0], ["props/grindstone", -4.6, 6.2, -30]],
	"machine": [["props/gear_pile", 7.0, 7.4, 15], ["props/girder_stack", -5.0, 7.6, 0], ["props/engine_wreck", -9.0, 8.4, 40]],
	"carpenter": [["props/lumber_stack", 4.8, 7.8, 90], ["props/sawbuck", -5.6, 7.2, 10]],
	"steamhouse": [["props/valve_stand", 4.6, 6.9, 0], ["props/pipe_pile", -4.4, 7.4, 0], ["props/ore_coal", -8.4, 0.0, 0]],
	"gunsmith": [["props/crate_stack", -3.0, 6.0, 12]],
	"inn": [["props/hand_cart", -6.2, 7.6, 35], ["props/water_trough", -2.6, 7.2, 0]],
	"warehouse": [["props/crate_stack", 4.4, 8.6, 10], ["props/drums", -4.2, 8.6, 0]],
	"shop_02": [["props/crop_crates", 1.4, 5.9, 0]],
	"shop_05": [["props/grain_sacks", 1.2, 5.8, 0]],
	"row_10": [["props/drums", 2.4, 5.6, 20]],
	"cottage": [["props/firewood", 5.6, 0.5, 90]],
}
const YARD := 34.0          ## courtyard's front line, from the middle
const CARRIAGE := 3.6       ## half a street's carriageway, and half with its pavements
const PAVED := 6.0
const REACH := 26.0         ## the worked ground runs back into the land over this many metres
const CLOSE := 1.2          ## flat margin round a building

## `at`: metres from the node, x east, z south. A street's third value is its height, or 0 for the land's own.
const CELL := 32.0
const STEEPEST := 0.17      ## a street is cut or banked to stay under this

const PLAN := {
	"node": "settlement_018",
	"origin": Vector2(-700, -390), "size": Vector2i(1450, 890),
	"yard": [
		# [degrees clockwise from north, models side by side]
		[299.0, ["hall"]], [351.0, ["shop_01", "gunsmith"]], [41.5, ["shop_03", "shop_04"]], [93.0, ["inn"]],
		[144.0, ["row_14", "shop_02"]], [195.0, ["shop_05", "row_05"]], [247.0, ["row_02", "row_08"]],
	],
	"streets": [
		{"name": "north-west", "line": [Vector3(-20, -29, 0), Vector3(-43, -62, 0), Vector3(-64, -85, 0), Vector3(-105, -128, 0), Vector3(-140, -161, 0), Vector3(-185, -200, 0), Vector3(-223, -230, 0), Vector3(-270, -265, 0), Vector3(-308, -291, 0), Vector3(-368, -326, 0)],
			"left": ["row_04", "row_01", "row_07", "row_03", "row_15", 3, "carpenter", 3, "row_12", "row_11", "row_06"],
			"right": ["row_09", "row_05", "row_01", "shop_05", "row_08", "row_04", 4, "smithy", 3, "row_11", "row_12", 4, "cottage"]},
		{"name": "north", "line": [Vector3(8, -31, 0), Vector3(18, -68, 0), Vector3(39, -103, 0), Vector3(64, -130, 0), Vector3(89, -153, 0), Vector3(117, -175, 0), Vector3(158, -198, 0), Vector3(205, -213, 0), Vector3(253, -223, 0), Vector3(301, -228, 0), Vector3(385, -242, 0), Vector3(456, -262, 0)],
			"left": ["row_03", "row_06", "row_02", "row_13", "row_10", "row_01", 4, "villa", 4, "cottage"],
			"right": ["row_07", "row_04", "shop_01", "row_14", "row_09", "row_05", "row_11", "row_12", 3, "cottage"]},
		{"name": "east", "line": [Vector3(30, -12, 0), Vector3(66, -28, 0), Vector3(104, -44, 0), Vector3(150, -58, 0), Vector3(210, -70, 0), Vector3(270, -78, 0), Vector3(335, -76, 0), Vector3(415, -56, 0), Vector3(485, -20, 0), Vector3(550, 8, 0), Vector3(640, 10, 0)],
			"left": ["row_01", "row_08", "row_05", "row_06", "shop_04", "row_03", 3, "steamhouse", 3, "row_13", "row_09", "row_02"],
			"right": ["row_15", "row_10", "row_04", "row_12", "row_07", 4, "machine", 4, "row_11", "row_01", "row_11", 3, "cottage"]},
		{"name": "harbour", "line": [Vector3(27, 14, 0), Vector3(90, 46, 25.6), Vector3(160, 84, 19.8), Vector3(225, 118, 11.0), Vector3(276, 157, 2.2)],
			"left": ["row_08", "row_03", "shop_05", "row_02", "row_09", "row_10", 3, "smithy", 3, "row_07", "row_06", "row_12", 3, "warehouse", 9, "cottage", 3, "cottage", 8, "cottage", 6, "row_12", "row_11"],
			"right": ["row_06", "row_02", "row_13", "shop_03", "row_04", "row_01", "row_10", 3, "carpenter", 3, "shop_02", "row_11", "row_08", 2, "warehouse", 5, "cottage", 7, "cottage", 9, "cottage", 5, "row_11", "row_12"]},
		{"name": "south", "line": [Vector3(6, 34, 0), Vector3(14, 76, 0), Vector3(22, 130, 0), Vector3(26, 184, 0), Vector3(20, 240, 0), Vector3(14, 285, 0), Vector3(2, 330, 0), Vector3(-14, 385, 0), Vector3(-20, 445, 0)],
			"left": ["row_09", "row_07", "row_01", "row_12", "row_15", "row_02", 4, "villa", 4, "row_06", "row_04", 4, "cottage"],
			"right": ["row_05", "row_10", "row_03", "row_08", "row_11", "row_06", 4, "row_12", "row_13", "row_01", 4, "cottage"]},
		{"name": "south-west", "line": [Vector3(-23, 26, 0), Vector3(-44, 60, 0), Vector3(-55, 110, 0), Vector3(-62, 165, 0), Vector3(-64, 215, 0), Vector3(-70, 265, 0), Vector3(-76, 325, 0), Vector3(-82, 385, 0), Vector3(-84, 445, 0)],
			"left": ["row_02", "row_04", "row_12", "row_09", "row_14", "row_10", 4, "cottage", 5, "cottage"],
			"right": ["row_11", "row_06", "row_01", "row_07", 3, "smithy", 3, "row_03", "row_11", 5, "cottage"]},
		{"name": "west", "line": [Vector3(-34, -2, 28.6), Vector3(-66, -6, 32.0), Vector3(-92, -12, 36.0), Vector3(-128, -20, 42.5), Vector3(-158, -24, 46.5), Vector3(-194, -28, 43.0), Vector3(-232, -26, 0), Vector3(-300, -24, 0), Vector3(-380, -20, 0), Vector3(-460, -16, 0), Vector3(-540, -20, 0), Vector3(-610, -24, 0)],
			"left": ["row_12", "row_05", "row_11"], "right": ["row_07", "row_01", "row_10"]},
	],
	# Streets round the courtyard at `r` metres, from one of the seven to another, and
	# lanes running out halfway between two of them, from one distance to another.
	"rings": [
		["north-west", "north", 112.0], ["north", "east", 112.0], ["east", "harbour", 112.0], ["harbour", "south", 112.0], ["south", "south-west", 112.0],
		["north-west", "north", 202.0], ["north", "east", 202.0], ["east", "harbour", 202.0], ["harbour", "south", 202.0], ["south", "south-west", 190.0],
		["north", "east", 290.0], ["east", "harbour", 262.0], ["south", "south-west", 262.0], ["north-west", "north", 262.0],
	],
	"lanes": [
		["north-west", "north", 156.0], ["north", "east", 156.0], ["east", "harbour", 156.0], ["harbour", "south", 156.0],
		["north", "east", 246.0], ["east", "harbour", 232.0],
	],
	"spokes": [["north-west", "north", 112.0, 262.0], ["north", "east", 112.0, 290.0], ["east", "harbour", 112.0, 262.0], ["harbour", "south", 112.0, 202.0]],
	"more": [
		{"name": "ridge", "of": "villa", "line": [Vector3(-164, -112, 0), Vector3(-164, -66, 0), Vector3(-158, -24, 46.5), Vector3(-154, 40, 0), Vector3(-147, 100, 0), Vector3(-139, 150, 0)]},
		{"name": "lakeside", "of": "villa", "line": [Vector3(158, -198, 0), Vector3(172, -248, 0), Vector3(200, -286, 0), Vector3(290, -298, 0), Vector3(370, -304, 0), Vector3(440, -306, 0)]},
		{"name": "lake lane", "of": "villa", "line": [Vector3(290, -227, 0), Vector3(290, -298, 0)]},
		{"name": "lake lane", "of": "villa", "line": [Vector3(385, -242, 0), Vector3(372, -304, 0)]},
		{"name": "terrace", "line": [Vector3(250, -152, 0), Vector3(300, -160, 0), Vector3(360, -166, 0), Vector3(436, -172, 0)]},
		{"name": "terrace lane", "line": [Vector3(338, -164, 0), Vector3(350, -73, 0)]},
		],
	# Whole districts of crossing streets, their lines wandering `sway` metres. Rows are
	# [z, from x, to x], columns [x, from z, to z]; a third number of 1 makes a lane.
	"districts": [
		{"name": "West Plateau", "of": "house", "sway": 7.0,
			"rows": [[-190, -205, -600], [-108, -225, -610, 1], [62, -215, -600, 1], [138, -205, -590]],
			"cols": [[-235, -238, 150], [-312, -291, 330], [-388, -262, 330], [-464, -262, 300, 1], [-540, -240, 160], [-605, -225, 150, 1]]},
		{"name": "South Shore", "of": "cottage", "sway": 5.0,
			"rows": [[330, 40, -500], [384, 24, -500, 1], [438, -5, -480]],
			"cols": [[-150, 270, 440, 1], [-226, 265, 440], [-312, 330, 440, 1], [-388, 330, 440], [-464, 330, 440, 1]]},
		{"name": "Foundry Flats", "of": "mill", "sway": 4.0,
			"rows": [[78, 252, 660], [142, 505, 690, 1], [204, 515, 690], [258, 530, 690, 1]],
			"cols": [[338, -75, 88, 1], [414, -56, 88], [488, -20, 95, 1], [560, 8, 262], [622, 10, 262, 1], [682, 70, 258]]},
	],
	# The harbour: a level apron along the shore, `along` the quay with the sea on its left hand.
	"apron": {"from": Vector2(262, 196), "to": Vector2(320, 158), "wide": 13.0, "height": 1.9, "quays": 5, "sheds": [-27.0, 13.5, 27.0]},
}

var world: WorldData
var rng := RandomNumberGenerator.new()
var recent: Array = []
var node_at: Vector2
var plots: Array = []        ## {c: Vector2, half: Vector2, right: Vector2, h}
var plot_cells := {}         ## the same by CELL squares, as are the ways
var way_cells := {}
var ways: Array = []         ## {a, b: Vector2, ha, hb, half}
var pieces: Array = []       ## {model, at: Vector2 (from the node), turn, h (or NAN for the ground's)}

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 18
	world = WorldData.get_world()
	world.towns.clear()
	var n := WorldNodes.load_file().node_by_id(PLAN.node)
	node_at = Vector2(n.x, n.z) - world.size_m() * 0.5
	var streets: Array = PLAN.streets.map(func(s: Dictionary) -> Dictionary: return {"plan": s, "pts": _curve(s.line), "half": PAVED})
	for s: Dictionary in streets:
		_lay(s.pts, s.half)
		# The seven run on in from the front line to the middle.
		var first := Vector2(s.pts[0].x, s.pts[0].y)
		_add_way({"a": first, "b": first.normalized() * 24.0, "ha": s.pts[0].z, "hb": _smooth(Vector2.ZERO), "half": PAVED})
	streets.append_array(_cross_streets(streets))
	var middle := _smooth(Vector2.ZERO)
	_courtyard(middle)
	_harbour()
	for s in streets:
		if s.plan.has("end"):
			var p: Vector3 = s.pts[-1]
			var q: Vector3 = s.pts[-2]
			var out := Vector2(p.x - q.x, p.y - q.y).normalized()
			if not _put(s.plan.end, Vector2(p.x, p.y) + out * (PAVED + _foot(s.plan.end)[2]), -out, p.z):
				push_warning("no room at the end of the %s street" % s.plan.name)
	for s in streets:
		_side(s, -1.0)
		_side(s, 1.0)
	_furnish(streets)
	_gardens()
	for p: Dictionary in pieces:
		assert(ResourceLoader.exists("res://assets/models/doodads/%s.glb" % p.model), "no model " + str(p.model))
	var town := _bake(middle)
	var houses := pieces.filter(func(p: Dictionary) -> bool: return str(p.model).begins_with("buildings/"))
	print("%s: %d buildings, %d pieces in all, %.1f s: %s" % [n.name, houses.size(), pieces.size(), (Time.get_ticks_msec() - t0) / 1000.0, error_string(town.save())])
	for a in OS.get_cmdline_user_args():
		_picture(town, a)
	quit()

# ---------------------------------------------------------------- the land

func _add_way(w: Dictionary) -> void:
	ways.append(w)
	var lo := Vector2i(((w.a as Vector2).min(w.b) / CELL).floor())
	var hi := Vector2i(((w.a as Vector2).max(w.b) / CELL).floor())
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			way_cells.get_or_add(Vector2i(x, y), []).append(w)

## What the cells round a spot hold.
static func _near(cells: Dictionary, p: Vector2) -> Array:
	var out: Array = []
	var c := Vector2i((p / CELL).floor())
	for y in range(-1, 2):
		for x in range(-1, 2):
			out.append_array(cells.get(c + Vector2i(x, y), []))
	return out

## The land averaged over a few metres.
func _smooth(p: Vector2) -> float:
	var sum := 0.0
	for r: float in [0.0, 5.0, 10.0]:
		for k in 8:
			var q := node_at + p + Vector2.from_angle(TAU * k / 8.0) * r
			sum += world.ground_at(q.x, q.y)
	return sum / 24.0

## A street's points 4 m apart: x, z, height, eased along its length.
func _curve(line: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in line.size() - 1:
		var p: Array = [line[maxi(i - 1, 0)], line[i], line[i + 1], line[mini(i + 2, line.size() - 1)]]
		var flat: Array = p.map(func(v: Vector3) -> Vector2: return Vector2(v.x, v.y))
		var steps := maxi(1, roundi((flat[1] as Vector2).distance_to(flat[2]) / 4.0))
		for k in steps + (1 if i == line.size() - 2 else 0):
			var t := float(k) / steps
			var at: Vector2 = (flat[1] as Vector2).cubic_interpolate(flat[2], flat[0], flat[3], t)
			var own := _smooth(at)
			var a: float = p[1].z if p[1].z > 0.0 else own
			var b: float = p[2].z if p[2].z > 0.0 else own
			out.append(Vector3(at.x, at.y, lerpf(a, b, smoothstep(0.0, 1.0, t) * 0.4 + t * 0.6)))
	for turn in 6:
		var was := out.duplicate()
		for i in range(1, out.size() - 1):
			out[i].z = (was[i - 1].z + was[i].z * 2.0 + was[i + 1].z) * 0.25
	return out

## The rings, lanes and spokes: each meets the streets it joins at their own height.
func _cross_streets(main: Array) -> Array:
	var by_name := {}
	for s: Dictionary in main:
		by_name[s.plan.name] = s.pts
	var out: Array = []
	for list: String in ["rings", "lanes"]:
		for r: Array in PLAN[list]:
			var a := _at_radius(by_name[r[0]], r[2])
			var b := _at_radius(by_name[r[1]], r[2])
			var from := Vector2(a.x, a.y).angle()
			var turn := fposmod(Vector2(b.x, b.y).angle() - from, TAU)
			var line: Array = [a]
			for k in [1, 2, 3]:
				var p := Vector2.from_angle(from + turn * k / 4.0) * float(r[2])
				line.append(Vector3(p.x, p.y, 0.0))
			line.append(b)
			_add_street(out, "%s to %s, %d m" % r, line, PAVED if list == "rings" else 4.2)
	for r: Array in PLAN.spokes:
		var line: Array = []
		for d: float in [r[2], lerpf(r[2], r[3], 0.5), r[3]]:
			var a := _at_radius(by_name[r[0]], d)
			var b := _at_radius(by_name[r[1]], d)
			var from := Vector2(a.x, a.y).angle()
			var p := Vector2.from_angle(from + fposmod(Vector2(b.x, b.y).angle() - from, TAU) * 0.5) * d
			line.append(Vector3(p.x, p.y, 0.0))
		_add_street(out, "lane, %s to %s" % [r[0], r[1]], line, 4.2)
	for s: Dictionary in PLAN.more:
		_add_street(out, s.name, s.line, 4.2, s.get("of", "house"))
	for d: Dictionary in PLAN.districts:
		for r: Array in d.rows + d.cols:
			var across: bool = r in d.rows
			var line: Array = []
			var n := maxi(1, roundi(absf(r[2] - r[1]) / 38.0))
			for i in n + 1:
				var t := lerpf(r[1], r[2], float(i) / n)
				var off: float = r[0] + d.sway * sin(t / 71.0 + r[0] * 0.05)
				line.append(Vector3(t, off, 0.0) if across else Vector3(off, t, 0.0))
			_add_street(out, "%s, %s %d" % [d.name, "row" if across else "column", r[0]], line, 4.2 if r.size() > 3 else PAVED, d.of)
	return out

func _add_street(out: Array, title: String, line: Array, half: float, of := "house") -> void:
	var pts := _curve(line)
	_meet(pts)
	var steep := 0.0
	for i in range(1, pts.size()):
		steep = maxf(steep, _slope(pts, i))
	if steep > STEEPEST + 0.03:
		print("%s: steepest %.0f%%" % [title, steep * 100.0])
	_lay(pts, half)
	out.append({"plan": {"name": title, "of": of}, "pts": pts, "half": half})

func _lay(pts: Array[Vector3], half: float) -> void:
	for i in range(1, pts.size()):
		_add_way({"a": Vector2(pts[i - 1].x, pts[i - 1].y), "b": Vector2(pts[i].x, pts[i].y), "ha": pts[i - 1].z, "hb": pts[i].z, "half": half})

static func _slope(pts: Array[Vector3], i: int) -> float:
	return absf(pts[i].z - pts[i - 1].z) / Vector2(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y).length()

## Brings a street to the height of every street it crosses, easing the difference in
## along the way, then takes out what is too steep between them.
func _meet(pts: Array[Vector3]) -> void:
	var off := {}
	for i in pts.size():
		var p := Vector2(pts[i].x, pts[i].y)
		var best := 5.0
		for w: Dictionary in _near(way_cells, p):
			var c := Geometry2D.get_closest_point_to_segment(p, w.a, w.b)
			if p.distance_to(c) < best:
				best = p.distance_to(c)
				off[i] = lerpf(w.ha, w.hb, (w.a as Vector2).distance_to(c) / (w.a as Vector2).distance_to(w.b)) - pts[i].z
	if off.is_empty():
		return
	var held := off.keys()
	for i in pts.size():
		if off.has(i):
			continue
		var before: Array = held.filter(func(k: int) -> bool: return k < i)
		var after: Array = held.filter(func(k: int) -> bool: return k > i)
		if before.is_empty():
			pts[i].z += off[after[0]] * maxf(0.0, 1.0 - (after[0] - i) / 14.0)
		elif after.is_empty():
			pts[i].z += off[before[-1]] * maxf(0.0, 1.0 - (i - before[-1]) / 14.0)
		else:
			pts[i].z += lerpf(off[before[-1]], off[after[0]], float(i - before[-1]) / (after[0] - before[-1]))
	for i: int in held:
		pts[i].z += off[i]
	for turn in 400:
		var worst := 0.0
		for i in range(1, pts.size()):
			worst = maxf(worst, _slope(pts, i))
		if worst < STEEPEST:
			break
		for i in range(1, pts.size() - 1):
			if not off.has(i):
				pts[i].z = (pts[i - 1].z + pts[i].z * 2.0 + pts[i + 1].z) * 0.25

static func _at_radius(pts: Array[Vector3], r: float) -> Vector3:
	for i in range(1, pts.size()):
		var a := Vector2(pts[i - 1].x, pts[i - 1].y).length()
		var b := Vector2(pts[i].x, pts[i].y).length()
		if b >= r:
			return pts[i - 1].lerp(pts[i], clampf((r - a) / (b - a), 0.0, 1.0))
	return pts[-1]

# ---------------------------------------------------------------- placing

func _foot(model: String) -> Array:
	if WIDTH.has(model):
		var d: float = DEPTH.get(model, 9.0)
		return [WIDTH[model] * 0.5, WIDTH[model] * 0.5, d * 0.5, d * 0.5]
	return FOOT[model]

## Stands a model facing `face` if nothing is in the way.
func _put(model: String, at: Vector2, face: Vector2, h: float, force := false) -> bool:
	var f := _foot(model)
	var right := Vector2(face.y, -face.x)       # the model's +X, with its front along `face`
	var c: Vector2 = at + right * (f[1] - f[0]) * 0.5 + face * (f[2] - f[3]) * 0.5
	var plot := {"c": c, "half": Vector2(f[0] + f[1], f[2] + f[3]) * 0.5, "right": right, "h": h}
	if not force:
		for other: Dictionary in _near(plot_cells, c):
			if _touch(plot, other):
				return false
		for w: Dictionary in _near(way_cells, c):
			if _near_way(plot, w):
				return false
	plots.append(plot)
	plot_cells.get_or_add(Vector2i((c / CELL).floor()), []).append(plot)
	pieces.append({"model": "buildings/tv_" + model, "at": at, "turn": atan2(face.x, face.y), "h": h})
	for p: Array in PROPS.get(model, []):
		_loose(p[0], at + right * p[1] + face * p[2], atan2(face.x, face.y) + deg_to_rad(p[3]))
	return true

func _loose(model: String, at: Vector2, turn: float) -> void:
	pieces.append({"model": model, "at": at, "turn": turn, "h": NAN})

static func _corners(p: Dictionary, slack: float) -> PackedVector2Array:
	var r: Vector2 = p.right * (p.half.x - slack)
	var f: Vector2 = Vector2(-p.right.y, p.right.x) * (p.half.y - slack)
	return PackedVector2Array([p.c - r - f, p.c + r - f, p.c + r + f, p.c - r + f])

static func _touch(a: Dictionary, b: Dictionary) -> bool:
	if (a.c as Vector2).distance_to(b.c) > (a.half as Vector2).length() + (b.half as Vector2).length():
		return false
	return not Geometry2D.intersect_polygons(_corners(a, 0.03), _corners(b, 0.03)).is_empty()

static func _near_way(p: Dictionary, w: Dictionary) -> bool:
	if (p.c as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(p.c, w.a, w.b)) > (p.half as Vector2).length() + w.half:
		return false
	var poly := _corners(p, 0.0)
	for i in 4:
		var c: PackedVector2Array = Geometry2D.get_closest_points_between_segments(poly[i], poly[(i + 1) % 4], w.a, w.b)
		if c[0].distance_to(c[1]) < w.half - 0.45:
			return true
	return false

## Lines one side of a street: its own list first, then whatever suits that far out.
func _side(s: Dictionary, hand: float) -> void:
	var pts: Array[Vector3] = s.pts
	var length := [0.0]
	for i in range(1, pts.size()):
		length.append(length[-1] + Vector2(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y).length())
	var list: Array = s.plan.get("left" if hand < 0.0 else "right", []).duplicate()
	var at := 2.0
	while at < length[-1] - 4.0:
		if list.is_empty():
			var here := _along(pts, length, at)
			list = _pick(Vector2(here.x, here.y).length(), s.half == PAVED, s.plan.get("of", "house"))
		var item: Variant = list.pop_front()
		if not item is String:
			at += float(item)
			continue
		var f := _foot(item)
		# Walking out with the house on the right, its own right hand is ahead of it on the left side.
		var before: float = f[0] if hand < 0.0 else f[1]
		var wide: float = f[0] + f[1]
		while at + wide < length[-1] + 3.0:
			var p := _along(pts, length, at)
			var q := _along(pts, length, at + wide)
			var dir := Vector2(q.x - p.x, q.y - p.y).normalized()
			var out := Vector2(-dir.y, dir.x) * hand
			var foot: Vector2 = Vector2(p.x, p.y) + dir * before + out * (s.half + f[2])
			var h := (p.z + q.z) * 0.5
			if _buildable(foot, h) and _put(item, foot, -out, h):
				at += wide + 0.02
				break
			at += 0.5
		if at + wide >= length[-1] + 3.0:
			at += wide if wide > 9.0 else 99.0

## Dry land that needn't be cut or raised more than the foundations can hide.
func _buildable(p: Vector2, h: float) -> bool:
	for o: Vector2 in [Vector2(-5, -5), Vector2(5, -5), Vector2(5, 5), Vector2(-5, 5)]:
		var q := node_at + p + o
		var g := world.ground_at(q.x, q.y)
		if g < 1.0 or absf(g - h) > 8.0 or world.water_at(q.x, q.y) > g:
			return false
	return true

## The next few buildings, `r` metres from the middle: terraces and shops close in,
## workshops among them, more cottages with gardens further out. `of` is the district's bent.
func _pick(r: float, broad: bool, of: String) -> Array:
	var works := {"mill": 0.34, "house": 0.10, "cottage": 0.05, "villa": 0.0}
	var homes := {"mill": 0.0, "house": 0.12 * smoothstep(170.0, 400.0, r), "cottage": 0.5, "villa": 0.45}
	var roll := rng.randf()
	if roll < works[of] and r > 60.0:
		return [3, _fresh(["smithy", "machine", "carpenter", "steamhouse", "warehouse"]), 3]
	roll -= works[of]
	if roll < homes[of] and roll >= 0.0:
		return [4, "villa" if of == "villa" else "cottage", 4]
	if rng.randf() < 0.18 and broad:
		return [_fresh(["shop_01", "shop_02", "shop_03", "shop_04", "shop_05", "gunsmith"])]
	var out: Array = []
	for k in rng.randi_range(3, 6):
		out.append(_fresh(ROWS))
	out.append(rng.randf_range(0.0, 3.0) if rng.randf() < 0.4 else 0.0)
	return out

## One of `from` that isn't among the last few stood.
func _fresh(from: Array) -> String:
	var pool := from.filter(func(m: String) -> bool: return not recent.has(m))
	var m: String = pool[rng.randi() % pool.size()]
	recent.append(m)
	if recent.size() > (4 if from.size() > 6 else 2):
		recent.pop_front()
	return m

static func _along(pts: Array[Vector3], length: Array, at: float) -> Vector3:
	for i in range(1, pts.size()):
		if length[i] >= at or i == pts.size() - 1:
			return pts[i - 1].lerp(pts[i], clampf((at - length[i - 1]) / (length[i] - length[i - 1]), 0.0, 1.4))
	return pts[-1]

func _courtyard(h: float) -> void:
	for arc: Array in PLAN.yard:
		var out := Vector2.from_angle(deg_to_rad(arc[0] - 90.0))
		var right := Vector2(-out.y, out.x)      # a front facing the middle has its right hand this way, reversed
		var total := 0.0
		for m: String in arc[1]:
			total += _foot(m)[0] + _foot(m)[1]
		var x := -total * 0.5
		var line := YARD * (1.0 if total < 18.5 else 1.03)
		for m: String in arc[1]:
			var f := _foot(m)
			if not _put(m, right * (x + f[1]) + out * (line + f[2] - (1.4 if m == "hall" else 0.0)), -out, h):
				push_warning("no room on the courtyard for " + m)
			x += f[0] + f[1] + 0.02
		# Planters and a bench before each block.
		for k in [-1, 1]:
			_loose("town/tv_planter", out * (YARD - 2.6) + right * 5.4 * k, 0.0)
		_loose("town/tv_bench", out * (YARD - 5.6), atan2(-out.x, -out.y))
		_loose("town/tv_lamp", out * 27.0 + right * 6.5, atan2(out.x, out.y))
		_loose("town/tv_lamp", out * 27.0 - right * 6.5, atan2(out.x, out.y))
	pieces.append({"model": "buildings/tv_fountain", "at": Vector2.ZERO, "turn": 0.0, "h": h})
	# The market: stalls round the fountain, their counters outward, clear of the streets' lines.
	for deg: float in [351.0, 41.5, 144.0, 195.0, 247.0]:
		for k in [-1, 1]:
			var a := deg_to_rad(deg + k * 7.5 - 90.0)
			_loose("town/tv_stall", Vector2.from_angle(a) * 15.5, atan2(cos(a), sin(a)))

func _harbour() -> void:
	var ap: Dictionary = PLAN.apron
	var dir: Vector2 = ((ap.to as Vector2) - ap.from).normalized()
	var sea := Vector2(-dir.y, dir.x)
	if world.ground_at(node_at.x + ap.from.x + sea.x * 40.0, node_at.y + ap.from.y + sea.y * 40.0) > 0.0:
		sea = -sea
	ap = ap.duplicate()
	_add_way({"a": ap.from + dir * 6.0, "b": ap.to - dir * 6.0, "ha": ap.height, "hb": ap.height, "half": ap.wide, "all": true})
	var edge: float = ap.wide + 3.0
	var mid: Vector2 = (ap.from + ap.to) * 0.5
	var turn := atan2(sea.x, sea.y)
	for k in int(ap.quays):
		pieces.append({"model": "buildings/tv_quay", "at": mid + dir * 12.0 * (k - (ap.quays - 1) * 0.5) + sea * edge, "turn": turn, "h": ap.height + 0.04})
	pieces.append({"model": "buildings/tv_crane", "at": mid + dir * 9.0 + sea * (edge - 1.6), "turn": turn, "h": ap.height + 0.04})
	pieces.append({"model": "buildings/tv_customs", "at": ap.to + sea * 4.0 + dir * 1.0, "turn": atan2(-dir.x, -dir.y), "h": ap.height})
	# Warehouses along the landward side, left clear where the street comes in.
	for along: float in ap.sheds:
		if not _put("warehouse", mid + dir * along - sea * (ap.wide + _foot("warehouse")[2]), sea, ap.height):
			push_warning("no room for a warehouse on the quay")
	for p: Array in [["props/crate_stack", -14.0, 8.0, 10], ["props/crate_stack", -11.0, 9.2, 60], ["props/drums", -18.0, 9.0, 0], ["props/cable_reel", 2.0, 9.0, 30],
			["props/hand_cart", -4.0, 6.0, 70], ["props/girder_stack", 17.0, 8.5, 5], ["props/grain_sacks", -8.0, 8.0, 0], ["props/crate_stack", 12.0, -9.0, 15], ["props/crate_stack", 26.0, -8.0, -20], ["props/drums", -25.0, -8.0, 0], ["props/lumber_stack", 20.0, 2.0, 80],
			["props/drums", 24.0, 7.0, 40], ["props/ore_coal", -22.0, 3.0, 0], ["props/crate_stack", -20.0, 6.0, 35], ["props/pipe_pile", 9.0, 4.0, 10],
			["town/tv_lamp", -24.0, 11.0, 0], ["town/tv_lamp", -2.0, 11.0, 0], ["town/tv_lamp", 23.0, 11.0, 0], ["town/tv_lamp", -14.0, -11.6, 0], ["town/tv_lamp", 8.0, -11.6, 0]]:
		_loose(p[0], mid + dir * p[1] + sea * p[2], turn + deg_to_rad(p[3]))

## Lamps at the kerb by turns on either side, with a bench or planter here and there.
func _furnish(streets: Array) -> void:
	for s in streets:
		var gone := 0.0
		var k := 0
		for i in range(1, s.pts.size()):
			var a := Vector2(s.pts[i - 1].x, s.pts[i - 1].y)
			var b := Vector2(s.pts[i].x, s.pts[i].y)
			gone += a.distance_to(b)
			if gone < 17.0:
				continue
			gone = 0.0
			k += 1
			var dir := (b - a).normalized()
			var out := Vector2(-dir.y, dir.x) * (1.0 if k % 2 else -1.0)
			if _in_apron(b):
				continue
			if _on_other_way(b + out * s.half, s.pts):
				continue
			_loose("town/tv_lamp", b + out * (s.half - (1.95 if s.half == PAVED else 1.2)), atan2(dir.x, dir.y))
			if k % 3 == 0 and s.half == PAVED:
				_loose("town/tv_planter", b - out * (CARRIAGE + 0.75), 0.0)

## Whether a kerb point lies on a street other than its own.
func _on_other_way(p: Vector2, own: Array) -> bool:
	for w: Dictionary in _near(way_cells, p):
		if own.has(Vector3(w.a.x, w.a.y, w.ha)):
			continue
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, w.a, w.b)) < w.half:
			return true
	return false

func _in_apron(p: Vector2) -> bool:
	var ap: Dictionary = PLAN.apron
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, ap.from, ap.to)) < ap.wide + 1.0

# ---------------------------------------------------------------- the ground

## Trees, bushes and clutter in the yards behind the houses.
func _gardens() -> void:
	for j in range(-65, 84):
		for i in range(-117, 125):
			var p := Vector2(i + rng.randf(), j + rng.randf()) * 6.0
			if rng.randf() > 0.42 or p.length() < YARD + 3.0:
				continue
			var gap := 99.0
			for q: Dictionary in _near(plot_cells, p):
				var d: Vector2 = p - q.c
				var o := Vector2(absf(d.dot(q.right)), absf(d.dot(Vector2(-q.right.y, q.right.x)))) - (q.half as Vector2)
				gap = minf(gap, Vector2(maxf(o.x, 0.0), maxf(o.y, 0.0)).length())
			if gap < 2.0 or gap > 15.0:
				continue
			if _near(way_cells, p).any(func(w: Dictionary) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, w.a, w.b)) < w.half + 1.6):
				continue
			var g := world.ground_at(node_at.x + p.x, node_at.y + p.y)
			if g < 2.5:
				continue
			var roll := rng.randf()
			if roll < 0.5 and gap > 3.2:
				_loose("grove/broadleaf_" + "abc"[rng.randi() % 3], p, rng.randf() * TAU)
				pieces[-1].scale = rng.randf_range(1.0, 1.7)
			elif roll < 0.8:
				_loose("grove/bush_" + "ab"[rng.randi() % 2], p, rng.randf() * TAU)
				pieces[-1].scale = rng.randf_range(0.8, 1.4)
			elif gap < 6.0:
				_loose(_fresh(["props/firewood", "props/drums", "props/crate_stack", "props/crop_crates", "props/lumber_stack", "props/water_trough", "props/hand_cart"]), p, rng.randf() * TAU)

func _bake(middle: float) -> TownGround:
	var t := TownGround.new()
	t.id = PLAN.node
	t.size = PLAN.size
	t.origin = (node_at + PLAN.origin).floor()
	t.centre = node_at
	var n := t.size.x
	var rows := t.size.y
	var from := t.origin - node_at          # the first sample, from the node
	var shapes: Array = []
	for w: Dictionary in ways:
		shapes.append([Rect2(w.a, Vector2.ZERO).expand(w.b).grow(w.half + REACH), w, 0])
	for p: Dictionary in plots:
		shapes.append([Rect2(p.c, Vector2.ZERO).grow((p.half as Vector2).length() + CLOSE + REACH), p, 1])
	shapes.append([Rect2(Vector2.ZERO, Vector2.ZERO).grow(YARD + 2.0 + REACH), {}, 2])
	# Worked in bands of rows, one to a thread.
	var bands: Array = []
	bands.resize(24)
	var job := WorkerThreadPool.add_group_task(func(k: int) -> void: bands[k] = _band(shapes, middle, from, n, rows * k / 24, rows * (k + 1) / 24), 24)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for band: PackedFloat32Array in bands:
		t.ground.append_array(band)
	for p: Dictionary in pieces:
		var a: Vector2 = node_at + p.at
		var h: float = p.h
		if is_nan(h):
			h = t.level(a.x - t.origin.x, a.y - t.origin.y, world.ground_at(a.x, a.y))
		t.pieces.append({"model": p.model, "x": a.x, "y": h, "z": a.y, "turn": p.turn})
		if p.has("scale"):
			t.pieces[-1].scale = p.scale
	return t

## Rows `j0` to `j1` of the ground: TownGround's four numbers a sample.
func _band(shapes: Array, middle: float, from: Vector2, n: int, j0: int, j1: int) -> PackedFloat32Array:
	var sum := PackedFloat32Array()         # heights, weighted by nearness
	var tot := PackedFloat32Array()
	var near := PackedFloat32Array()        # metres to the nearest thing built
	var way := PackedFloat32Array()         # metres inside the carriageway, and inside the paving
	var pave := PackedFloat32Array()
	for a: PackedFloat32Array in [sum, tot, near, way, pave]:
		a.resize(n * (j1 - j0))
	near.fill(REACH)
	way.fill(-9.0)
	pave.fill(-9.0)
	for s: Array in shapes:
		var box: Rect2 = s[0]
		var d: Dictionary = s[1]
		for j in range(maxi(j0, floori(box.position.y - from.y)), mini(j1, ceili(box.end.y - from.y))):
			for i in range(maxi(0, floori(box.position.x - from.x)), mini(n, ceili(box.end.x - from.x))):
				var p := from + Vector2(i, j)
				var at := (j - j0) * n + i
				var off: float
				var h: float
				if s[2] == 0:
					var ab: Vector2 = d.b - d.a
					var f := clampf((p - d.a).dot(ab) / ab.length_squared(), 0.0, 1.0)
					var c := p.distance_to(d.a + ab * f)
					off = c - d.half
					h = lerpf(d.ha, d.hb, f)
					pave[at] = maxf(pave[at], -off)
					way[at] = maxf(way[at], d.half - 3.0 - c if d.has("all") else d.half - (PAVED - CARRIAGE if d.half == PAVED else 1.6) - c)
				elif s[2] == 1:
					var q: Vector2 = p - d.c
					var r: Vector2 = d.right
					var o: Vector2 = Vector2(absf(q.dot(r)), absf(q.dot(Vector2(-r.y, r.x)))) - d.half - Vector2.ONE * CLOSE
					off = Vector2(maxf(o.x, 0.0), maxf(o.y, 0.0)).length()
					h = d.h
				else:
					off = p.length() - YARD - 1.0
					h = middle
					pave[at] = maxf(pave[at], -off)
					way[at] = maxf(way[at], 7.0 - absf(p.length() - 19.5))
				off = maxf(off, 0.0)
				if off >= REACH:
					continue
				var k := 1.0 / (0.12 + off * off)
				sum[at] += h * k
				tot[at] += k
				near[at] = minf(near[at], off)
	var out := PackedFloat32Array()
	out.resize(n * (j1 - j0) * 4)
	for j in range(j0, j1):
		for i in n:
			var at := (j - j0) * n + i
			var land := world.ground_at(node_at.x + from.x + i, node_at.y + from.y + j)
			var k := 1.0 / 196.0
			out[at * 4] = (sum[at] + land * k) / (tot[at] + k)
			out[at * 4 + 1] = 1.0 - smoothstep(5.0, REACH - 1.0, near[at])
			out[at * 4 + 2] = way[at]
			out[at * 4 + 3] = pave[at]
	return out

## Plan view: ground by height, paving, plots and pieces.
func _picture(t: TownGround, path: String) -> void:
	var n := t.size.x
	var m := t.size.y
	var img := Image.create(n, m, false, Image.FORMAT_RGB8)
	for j in m:
		for i in n:
			var g := t.level(i, j, world.ground_at(t.origin.x + i, t.origin.y + j))
			var wet := world.water_at(t.origin.x + i, t.origin.y + j) > g
			var c := Color(0.1, 0.25, 0.5) if wet else Color(0.45, 0.5, 0.3).lerp(Color(0.7, 0.65, 0.5), g / 45.0)
			if not wet and fposmod(g, 2.0) < 0.2:
				c = c.darkened(0.3)
			if i < n - 1 and j < m - 1:
				if t.ground[(j * n + i) * 4 + 3] > 0.0:
					c = Color(0.75, 0.73, 0.7)
				if t.ground[(j * n + i) * 4 + 2] > 0.0:
					c = Color(0.5, 0.5, 0.52)
			img.set_pixel(i, j, c)
	var from := t.origin - node_at
	for p: Dictionary in plots:
		var poly := _corners(p, 0.0)
		for j in range(-14, 15):
			for i in range(-14, 15):
				var q := (p.c as Vector2) + Vector2(i, j)
				if Geometry2D.is_point_in_polygon(q, poly):
					var x := Vector2i((q - from).round())
					if x.x >= 0 and x.y >= 0 and x.x < n and x.y < m:
						img.set_pixelv(x, Color(0.55, 0.2, 0.15))
	for p: Dictionary in pieces:
		var x := Vector2i(((p.at as Vector2) - from).round())
		if x.x >= 0 and x.y >= 0 and x.x < n and x.y < m:
			img.set_pixelv(x, Color.YELLOW)
	img.save_png(path)
