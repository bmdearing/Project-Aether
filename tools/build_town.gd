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
	"warehouse": [6.4, 6.4, 7.0, 7.2], "customs": [4.4, 4.4, 4.0, 4.4], "shed": [12.3, 12.3, 6.4, 6.4],
	"rust_boiler": [6.5, 7.5, 4.0, 3.2], "rust_stack": [4.5, 4.5, 3.6, 3.6], "rust_hull": [7.7, 7.9, 3.4, 3.4], "rust_car": [6.2, 6.3, 4.6, 1.9],
	"rust_breaker": [13.0, 13.0, 7.6, 7.4], "rust_heap": [10.2, 10.2, 8.4, 8.4], "rust_heap_b": [9.4, 9.4, 5.2, 5.2], "foundry": [9.0, 11.3, 10.6, 5.6],
}
const PROPS := {
	# What the trade there needs, square to the wall it stands against: fuel and stock
	# behind, work in hand by the door. Pavements stay clear.
	"smithy": [["props/ore_coal", -2.6, -6.8, 0], ["props/ingot_stack", 3.8, 5.7, 0]],
	"machine": [["props/girder_stack", -5.0, -7.2, 0], ["props/gear_pile", 1.5, -7.2, 0], ["props/crate_stack", 6.6, 6.7, 0]],
	"carpenter": [["props/lumber_stack", -4.4, -6.7, 0], ["props/lumber_stack", 0.0, -6.7, 0], ["props/sawbuck", 4.0, -6.9, 0]],
	"steamhouse": [["props/ore_coal", -3.4, -7.2, 0], ["props/ore_coal", 0.6, -7.2, 0], ["props/pipe_pile", 4.8, -7.0, 0]],
	"gunsmith": [["props/crate_stack", -2.4, -5.7, 0]],
	"inn": [["props/water_trough", -5.6, 6.4, 0], ["props/hand_cart", 5.4, -6.5, 0]],
	"warehouse": [["props/crate_stack", 4.6, 8.1, 0], ["props/crate_stack", -4.6, 8.1, 0]],
	"shed": [["props/grain_sacks", -6.0, 7.2, 0], ["props/crate_stack", 0.0, 7.2, 0], ["props/crate_stack", 6.0, 7.2, 0]],
	"shop_02": [["props/crop_crates", 1.6, 5.4, 0]],
	"shop_05": [["props/grain_sacks", 1.4, 5.4, 0]],
	"cottage": [["props/firewood", -1.4, -4.2, 180]],
	# The breakers sort what they strip and stack it by kind at home.
	"rust_boiler": [["props/pipe_pile", -3.4, -4.6, 0]],
	"rust_stack": [["props/scrap_sheets", -1.4, -4.6, 180], ["props/scrap_bin", 3.2, 4.4, 0]],
	"rust_hull": [["props/girder_stack", -2.6, -4.7, 0], ["props/drums", 3.4, -4.5, 0]],
	"rust_car": [["props/gear_pile", -3.4, -3.2, 0], ["props/scrap_bin", 1.6, -2.9, 0]],
	"foundry": [["props/ore_iron", 8.4, -8.0, 0], ["props/ore_coal", 3.8, -8.0, 0], ["props/ingot_stack", -5.4, 6.2, 0], ["props/ingot_stack", -3.0, 6.2, 0]],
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
	"origin": Vector2(-960, -390), "size": Vector2i(1820, 890),
	# Laid out with the rest, then left out: West Plateau's two outermost columns. Cutting them
	# here instead of from the lists below keeps every other house in the city where it was.
	"left_out": Rect2(-700, -390, 215, 600),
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
		{"name": "harbour", "line": [Vector3(27, 14, 0), Vector3(90, 46, 25.6), Vector3(160, 84, 19.8), Vector3(225, 118, 11.0), Vector3(274, 160, 1.9)],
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
		{"name": "West Plateau", "of": "house", "kind": "brick", "sway": 7.0,
			"rows": [[-190, -205, -600], [-108, -225, -610, 1], [62, -215, -600, 1], [138, -205, -590]],
			"cols": [[-235, -238, 150], [-312, -291, 330], [-388, -262, 330], [-464, -262, 300, 1], [-540, -240, 160], [-605, -225, 150, 1]]},
		{"name": "South Shore", "of": "cottage", "kind": "cobble", "sway": 5.0,
			"rows": [[330, 40, -500], [384, 24, -500, 1], [438, -5, -480]],
			"cols": [[-150, 270, 440, 1], [-226, 265, 440], [-312, 330, 440, 1], [-388, 330, 440], [-464, 330, 440, 1]]},
		{"name": "Foundry Flats", "of": "mill", "kind": "mill", "sway": 4.0,
			"rows": [[78, 252, 660], [142, 505, 690, 1], [204, 515, 690], [258, 530, 690, 1]],
			"cols": [[338, -75, 88, 1], [414, -56, 88], [488, -20, 95, 1], [560, 8, 262], [622, 10, 262, 1], [682, 70, 258]]},
	],
	# The farms past West Plateau, fading into scrub. Fields are [crop, middle, half its size (whole
	# 6 m squares), fenced]; yards are paved with nothing and hold what `stand` lists for them.
	"farms": {
		"land": Rect2(-768, -200, 290, 535),     # green ground, its edge wandering
		"tracks": [
			[Vector3(-478, -17, 0), Vector3(-540, -19, 0), Vector3(-600, -16, 0), Vector3(-660, -18, 0), Vector3(-730, -16, 0), Vector3(-800, -28, 0), Vector3(-850, -50, 0)],
			[Vector3(-478, -108, 0), Vector3(-540, -110, 0), Vector3(-600, -107, 0), Vector3(-650, -108, 0), Vector3(-660, -96, 0), Vector3(-660, -60, 0), Vector3(-660, -18, 0)],
			[Vector3(-478, 62, 0), Vector3(-540, 60, 0), Vector3(-600, 63, 0), Vector3(-660, 61, 0), Vector3(-730, 64, 0)],
			[Vector3(-660, -18, 0), Vector3(-658, 20, 0), Vector3(-660, 61, 0)],
			[Vector3(-660, 61, 0), Vector3(-658, 120, 0), Vector3(-661, 180, 0), Vector3(-658, 240, 0), Vector3(-650, 288, 0), Vector3(-620, 308, 0), Vector3(-560, 320, 0), Vector3(-497, 330, 0)],
		],
		"fields": [
			["wheat", Vector2(-601, -63), Vector2(45, 30), false], ["orchard", Vector2(-601, -146), Vector2(45, 30), true],
			["maize", Vector2(-709, -63), Vector2(39, 30), false], ["sunflower", Vector2(-601, 22), Vector2(45, 24), false],
			["cabbage", Vector2(-601, 104), Vector2(45, 24), false], ["pasture", Vector2(-601, 176), Vector2(45, 30), true],
			["wheat", Vector2(-706, 104), Vector2(36, 30), false], ["pasture", Vector2(-706, 190), Vector2(36, 42), true],
			["maize", Vector2(-624, 254), Vector2(24, 24), false],
		],
		# [model, spot, degrees clockwise its front looks from north, half its plot (none: it stands on the land)]
		"stand": [
			# The upper farm.
			["buildings/house_desert", Vector2(-690, 1), 0, Vector2(6.5, 6)], ["buildings/fm_barn", Vector2(-722, 28), 90, Vector2(7.5, 6.5)],
			["buildings/ds_windpump", Vector2(-680, 36), 0, Vector2(3, 3)], ["buildings/fm_shed", Vector2(-703, 44), 0, Vector2(2.2, 2)],
			["props/water_trough", Vector2(-687, 35), 0], ["props/haystack", Vector2(-721, 42), 0], ["props/haystack", Vector2(-726, 45), 60],
			["props/hay_bales", Vector2(-713, 33), 90], ["props/hand_cart", Vector2(-709, 22), 90], ["props/firewood", Vector2(-691, 8.6), 180],
			["props/grain_sacks", Vector2(-713.5, 17.5), 90], ["props/crop_crates", Vector2(-684, -5.2), 0],
			# The lower farm.
			["buildings/house_desert_b", Vector2(-575, 243), 180, Vector2(7, 6)], ["buildings/fm_barn", Vector2(-554, 268), 270, Vector2(7.5, 6.5)],
			["buildings/ds_windpump", Vector2(-590, 272), 0, Vector2(3, 3)], ["props/water_trough", Vector2(-583, 272), 0],
			["props/haystack", Vector2(-553, 283), 20], ["props/hand_cart", Vector2(-567, 274), 270], ["props/hay_bales", Vector2(-563, 262), 270],
			["props/crop_crates", Vector2(-570, 249.4), 180], ["props/firewood", Vector2(-574, 235.6), 0],
			# Feed and water in the pastures.
			["props/water_trough", Vector2(-640, 170), 90], ["props/haystack", Vector2(-600, 182), 0], ["props/water_trough", Vector2(-676, 180), 90], ["props/hay_bales", Vector2(-706, 196), 30],
			# Baled where it was cut, on the way out of the wheat.
			["props/hay_bales", Vector2(-653, -70), 90], ["props/hand_cart", Vector2(-653, -52), 90],
			# Wind pumps feed the field pipes; oil pumps work the dry ground past the last field.
			["buildings/ds_windpump", Vector2(-652, 134), 0, Vector2(3, 3)], ["buildings/ds_windpump", Vector2(-756, -28), 0, Vector2(3, 3)],
			["town/ds_pumpjack", Vector2(-792, -8), 40, Vector2(4, 2.5)], ["town/ds_pumpjack", Vector2(-815, -62), 130, Vector2(4, 2.5)], ["town/ds_pumpjack", Vector2(-790, -112), 80, Vector2(4, 2.5)],
			["town/ds_pumpjack", Vector2(-774, 128), 10, Vector2(4, 2.5)],
		],
		# Pipe laid from one spot to another.
		"pipes": [[Vector2(-649, 131), Vector2(-553, 131)], [Vector2(-753, -30), Vector2(-669, -30)]],
		# The last cottages: [spot, degrees its front looks]. Each has a shed, beds and a kitchen garden behind.
		"cottages": [
			[Vector2(-504, -100), 0], [Vector2(-523, -118), 180], [Vector2(-541, -100), 0], [Vector2(-505, -9), 0], [Vector2(-524, -28), 180], [Vector2(-541, -9), 0],
			[Vector2(-505, 71), 0], [Vector2(-523, 52), 180], [Vector2(-541, 70), 0],
		],
	},
	# The Rustyard, the breakers' quarter past Foundry Flats, down to the beach where old ships
	# are cut up. `yard` is one wide paved floor with the great heap, the crane and the shed on it.
	"rustyard": {
		"yard": {"a": Vector2(722, 112), "b": Vector2(722, 162), "half": 21.0, "h": 9.6},
		"streets": [
			{"name": "Rustyard, the loop", "wide": true, "line": [Vector3(682, 204, 0), Vector3(712, 203, 0), Vector3(742, 198, 0), Vector3(757, 172, 0), Vector3(758, 130, 0), Vector3(748, 92, 0), Vector3(716, 78, 0), Vector3(682, 76, 0)]},
			{"name": "Rustyard, Breakers' Road", "wide": true, "line": [Vector3(742, 198, 0), Vector3(746, 236, 0), Vector3(752, 280, 0), Vector3(766, 326, 0), Vector3(782, 372, 0), Vector3(790, 420, 0), Vector3(788, 466, 0)]},
			{"name": "Rustyard, the slip", "bare": true, "line": [Vector3(752, 280, 0), Vector3(728, 288, 0), Vector3(704, 296, 4.6)]},
			{"name": "Rustyard, the back lane", "line": [Vector3(690, 258, 0), Vector3(716, 256, 0), Vector3(749, 258, 0)]},
		],
		"no_trees": Rect2(696, 64, 170, 440),
	},
	# The docks, all level at `height` over the sea. `quay` runs along the shore; `moles` are
	# solid ground built out into the bay, faced with stone, `half` wide, with `sheds` down
	# their middles; `piers` are timber, `long` lengths of 12 m from `at` along `dir`.
	"docks": {
		"height": 1.9,
		"quay": {"half": 14.0, "line": [Vector2(170, 246), Vector2(226, 214), Vector2(268, 190), Vector2(322, 158), Vector2(404, 140), Vector2(446, 182), Vector2(486, 206), Vector2(508, 238)]},
		"moles": [
			{"half": 11.0, "line": [Vector2(226, 214), Vector2(258, 300), Vector2(312, 376), Vector2(392, 418)], "light": true},
			{"half": 16.0, "line": [Vector2(330, 160), Vector2(372, 312)], "sheds": 4},
			{"half": 16.0, "line": [Vector2(430, 170), Vector2(462, 342)], "sheds": 4},
		],
		"piers": [
			{"at": Vector2(190, 251), "dir": Vector2(0.30, 0.95), "long": 6}, {"at": Vector2(290, 194), "dir": Vector2(0.30, 0.95), "long": 7},
			{"at": Vector2(385, 160), "dir": Vector2(0.23, 0.97), "long": 8}, {"at": Vector2(484, 222), "dir": Vector2(0.12, 0.99), "long": 9},
		],
		# [model, middle, the way its bow points, degrees clockwise from north]
		"ships": [
			["steamer", Vector2(326, 238), 164], ["steamer", Vector2(386, 268), 344], ["steamer", Vector2(427, 268), 349], ["steamer", Vector2(481, 300), 169],
			["steamer", Vector2(283, 304), 325], ["steamer", Vector2(560, 440), 250], ["steamer", Vector2(420, 520), 280],
			["barge", Vector2(292, 226), 162], ["barge", Vector2(311, 264), 342], ["barge", Vector2(388, 200), 166], ["barge", Vector2(400, 232), 346], ["barge", Vector2(488, 262), 173], ["barge", Vector2(500, 300), 353],
			["barge", Vector2(205, 276), 162], ["barge", Vector2(340, 440), 60], ["barge", Vector2(470, 400), 200],
		],
	},
}

var world: WorldData
var rng := RandomNumberGenerator.new()
var recent: Array = []
var kept: Array[Vector3] = []     ## x, z, radius where no tree grows
var stock: Array = []        ## each building's props, stood once every plot is known
var node_at: Vector2
var plots: Array = []        ## {c: Vector2, half: Vector2, right: Vector2, h}
var plot_cells := {}         ## the same by CELL squares, as are the ways
var way_cells := {}
var kind := "street"         ## paving of the ways being laid, one of TownGround.KINDS
var ways: Array = []         ## {a, b: Vector2, ha, hb, half}
var fields: Array = []       ## {c, half: Vector2}: ploughed squares
var pieces: Array = []       ## {model, at: Vector2 (from the node), turn, h (or NAN for the ground's)}

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 18
	world = WorldData.get_world()
	world.towns.clear()
	var n := WorldNodes.load_file().node_by_id(PLAN.node)
	node_at = Vector2(n.x, n.z) - world.size_m() * 0.5
	var streets: Array = PLAN.streets.map(func(s: Dictionary) -> Dictionary: return {"plan": s, "pts": _curve(s.line), "half": PAVED})
	kind = "dock"
	_dock_ground()
	kind = "street"
	for s: Dictionary in streets:
		_lay(s.pts, s.half)
		# The seven run on in from the front line to the middle.
		var first := Vector2(s.pts[0].x, s.pts[0].y)
		_add_way({"a": first, "b": first.normalized() * 24.0, "ha": s.pts[0].z, "hb": _smooth(Vector2.ZERO), "half": PAVED})
	streets.append_array(_cross_streets(streets))
	_rustyard(streets)
	var middle := _smooth(Vector2.ZERO)
	_courtyard(middle)
	_docks()
	for s in streets:
		if s.plan.has("end"):
			var p: Vector3 = s.pts[-1]
			var q: Vector3 = s.pts[-2]
			var out := Vector2(p.x - q.x, p.y - q.y).normalized()
			if not _put(s.plan.end, Vector2(p.x, p.y) + out * (PAVED + _foot(s.plan.end)[2]), -out, p.z):
				push_warning("no room at the end of the %s street" % s.plan.name)
	for s in streets:
		if s.plan.get("bare", false):
			continue
		_side(s, -1.0)
		_side(s, 1.0)
	_furnish(streets)
	_stock_up()
	_gardens()
	_leave_out(PLAN.left_out)
	_farms(PLAN.farms)
	for p: Dictionary in pieces:
		assert(ResourceLoader.exists("res://assets/models/doodads/%s.glb" % p.model), "no model " + str(p.model))
	var town := _bake(middle)
	var houses := pieces.filter(func(p: Dictionary) -> bool: return str(p.model).begins_with("buildings/"))
	print("%s: %d buildings, %d pieces in all, %.1f s: %s" % [n.name, houses.size(), pieces.size(), (Time.get_ticks_msec() - t0) / 1000.0, error_string(town.save())])
	for a in OS.get_cmdline_user_args():
		_picture(town, a)
	quit()

# ---------------------------------------------------------------- the farms

## A square of farmland: metres inside its edge.
static func _in_field(p: Vector2, f: Dictionary) -> float:
	var o: Vector2 = (f.half as Vector2) - (p - f.c).abs()
	return minf(o.x, o.y)

func _farms(plan: Dictionary) -> void:
	rng.seed = 41
	kind = "track"
	for line: Array in plan.tracks:
		var pts := _curve(line)
		_meet(pts)
		_lay(pts, 2.4)
	for e: Array in plan.stand:
		var turn := PI - deg_to_rad(e[2])
		if e.size() > 3:
			_plot(e[0], e[1], turn, e[3])
		else:
			_loose(e[0], e[1], turn)
	for c: Array in plan.cottages:
		_smallholding(c[0], Vector2(0, -1).rotated(deg_to_rad(c[1])))
	for f: Array in plan.fields:
		_field(f[0], f[1], f[2], f[3])
	for p: Array in plan.pipes:
		_chain("town/fm_pipe", p[0], p[1], -1)
	_scrub()

## A building or machine on ground levelled for it.
func _plot(model: String, at: Vector2, turn: float, half: Vector2) -> void:
	var h := _beside(at)
	var plot := {"c": at, "half": half, "right": Vector2(cos(turn), -sin(turn)), "h": h}
	plots.append(plot)
	plot_cells.get_or_add(Vector2i((at / CELL).floor()), []).append(plot)
	pieces.append({"model": model, "at": at, "turn": turn, "h": h})

func _smallholding(at: Vector2, face: Vector2) -> void:
	var right := Vector2(face.y, -face.x)
	var turn := atan2(face.x, face.y)
	if not _put("cottage", at, face, _beside(at)):
		push_warning("no room for the cottage at %s" % at)
		return
	_plot("buildings/fm_shed", at - face * 9.5 + right * 4.6, turn, Vector2(2.0, 1.6))
	for x: float in [-4.6, -0.8]:
		_loose("props/herb_bed", at - face * 7.4 + right * x, turn)
	_loose("props/firewood", at - face * 4.2 - right * 1.4, turn + PI)
	_field("cabbage" if rng.randf() < 0.5 else "maize", (at - face * 15.0).round(), Vector2(6, 3), false)
	for k in 3:
		var p := at - face * rng.randf_range(4.0, 17.0) + right * (8.8 if k % 2 else -8.8)
		if _clear(p, 2.5):
			_loose("grove/broadleaf_" + "abc"[rng.randi() % 3] if k < 2 else "grove/bush_a", p, rng.randf() * TAU)
			pieces[-1].scale = rng.randf_range(0.8, 1.2)

func _field(crop: String, c: Vector2, half: Vector2, fenced: bool) -> void:
	if crop == "orchard":
		var n := Vector2i((half * 2.0 / 9.0).floor())
		for j in n.y:
			for i in n.x:
				_loose("grove/broadleaf_" + "abc"[rng.randi() % 3], c + (Vector2(i, j) - Vector2(n - Vector2i.ONE) * 0.5) * 9.0, rng.randf() * TAU)
				pieces[-1].scale = rng.randf_range(0.55, 0.7)
	if crop != "pasture" and crop != "orchard":     # those two are grass (_farmland)
		_sow(crop, c, half)
	if fenced:
		var o := half + Vector2.ONE * 3.0
		var ring := [c - o, c + Vector2(o.x, -o.y), c + o, c + Vector2(-o.x, o.y)]
		for k in 4:
			_chain("town/fm_fence", ring[k], ring[(k + 1) % 4], 2 if k % 2 == 0 else -1)

func _sow(crop: String, c: Vector2, half: Vector2) -> void:
	fields.append({"c": c, "half": half + Vector2.ONE * 0.6})
	var n := Vector2i((half / 3.0).round())
	for j in n.y:
		for i in n.x:
			var at := c - half + Vector2(i * 6 + 3, j * 6 + 3)
			if _near(plot_cells, at).any(func(q: Dictionary) -> bool: return _gap(at, q) < 3.0):
				continue
			_loose("farm/crop_" + crop, at, PI if crop == "sunflower" else PI * (rng.randi() % 2))     # sunflowers all face the road
			pieces[-1].lean = true

## How far a spot is watered farmland, 0-1: the ground and grass shaders read it (town_farm).
static func _farmland(p: Vector2) -> float:
	var land: Rect2 = PLAN.farms.land
	var o := land.size * 0.5 - (p - land.get_center()).abs()
	return smoothstep(0.0, 22.0, minf(o.x, o.y) + 11.0 * sin(p.y / 23.0) + 8.0 * sin(p.x / 17.0 + p.y / 41.0))

## Six metre lengths of fence or pipe from `a` to `b`, leaving out number `gate`.
func _chain(model: String, a: Vector2, b: Vector2, gate: int) -> void:
	var dir := (b - a).normalized()
	for k in roundi(a.distance_to(b) / 6.0):
		if k != gate:
			_loose(model, a + dir * (k * 6.0 + 3.0), atan2(-dir.y, dir.x))
			pieces[-1].lean = true

## Nothing built, laid or sown within `gap` metres.
func _clear(p: Vector2, gap: float) -> bool:
	return not (_near(plot_cells, p).any(func(q: Dictionary) -> bool: return _gap(p, q) < gap)
			or _near(way_cells, p).any(func(w: Dictionary) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, w.a, w.b)) < w.half + gap)
			or fields.any(func(f: Dictionary) -> bool: return _in_field(p, f) > -gap))

## Thorn, tussock and the odd acacia: thick by the last fields, thinning to the desert's own.
func _scrub() -> void:
	var keep: Array = PLAN.farms.fields.map(func(f: Array) -> Dictionary: return {"c": f[1], "half": f[2] + Vector2.ONE * 4.0})
	for j in range(-22, 40):
		for i in range(-96, -48):
			var p := Vector2(i + rng.randf(), j + rng.randf()) * 10.0
			var out := maxf(-745.0 - p.x, maxf(-180.0 - p.y, p.y - 300.0))
			if rng.randf() > 0.34 * (1.0 - smoothstep(40.0, 200.0, out)) + 0.05:
				continue
			if not _clear(p, 3.0) or keep.any(func(f: Dictionary) -> bool: return _in_field(p, f) > 0.0):
				continue
			var g := world.ground_at(node_at.x + p.x, node_at.y + p.y)
			if g < 1.5 or WorldRoadNet.get_net(world).distance_at(node_at.x + p.x, node_at.y + p.y) < 6.0:
				continue
			_loose(["grove/thorns_a", "grove/thorns_b", "grove/tussock_a", "grove/tussock_b", "grove/tussock_a", "grove/bush_small", "grove/bush_small", "grove/acacia_a"][rng.randi() % 8], p, rng.randf() * TAU)
			pieces[-1].scale = rng.randf_range(0.7, 1.15)

## Takes away the streets, houses and all that stands with them inside `area`.
func _leave_out(area: Rect2) -> void:
	ways = ways.filter(func(w: Dictionary) -> bool: return not (area.has_point(w.a) or area.has_point(w.b)))
	var gone := {}
	for e: Array in stock:
		if area.has_point(e[0].c):
			gone[e[2]] = e[0]
	plots = plots.filter(func(p: Dictionary) -> bool: return not area.has_point(p.c))
	var left := ways
	ways = []
	way_cells.clear()
	plot_cells.clear()
	for w: Dictionary in left:
		kind = TownGround.KINDS[w.kind]
		_add_way(w)
	for p: Dictionary in plots:
		plot_cells.get_or_add(Vector2i((p.c / CELL).floor()), []).append(p)
	pieces = pieces.filter(func(p: Dictionary) -> bool:
		if gone.has(p.at):
			return false
		if str(p.model).begins_with("buildings/"):
			return true
		if area.has_point(p.at):
			return false
		# A gone house's stock goes with it, unless a house that stays is nearer.
		var near := func(q: Dictionary) -> float: return _gap(p.at, q)
		var to_gone: float = gone.values().map(near).min() if not gone.is_empty() else INF
		return to_gone > 4.0 or not str(p.model).begins_with("props/") or plots.map(near).min() < to_gone)

# ---------------------------------------------------------------- the land

func _add_way(w: Dictionary) -> void:
	w.kind = TownGround.KINDS.find(kind)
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

## The land's height, drawn towards a way running close by, so a house doesn't stand on a mound over it.
func _beside(p: Vector2) -> float:
	var h := _smooth(p)
	var best := 22.0
	var level := h
	for w: Dictionary in ways:
		var c := Geometry2D.get_closest_point_to_segment(p, w.a, w.b)
		if c.distance_to(p) < best:
			best = c.distance_to(p)
			level = lerpf(w.ha, w.hb, c.distance_to(w.a) / maxf((w.a as Vector2).distance_to(w.b), 0.01)) + 0.1
	return lerpf(h, level, 1.0 - smoothstep(10.0, 22.0, best))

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
		kind = "centre" if list == "rings" else "cobble"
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
		kind = "brick"
		_add_street(out, s.name, s.line, 4.2, s.get("of", "house"))
	for d: Dictionary in PLAN.districts:
		kind = d.kind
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
			var d := p.distance_to(c) - maxf(0.0, w.half - 7.0)
			if d < best:
				best = d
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
	pieces.append({"model": "buildings/" + ("" if model == "foundry" else "tv_") + model, "at": at, "turn": atan2(face.x, face.y), "h": h})
	stock.append([plot, model, at, face, right])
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
		if g < 1.0 or absf(g - h) > (14.0 if h == PLAN.docks.height else 8.0) or world.water_at(q.x, q.y) > g:
			return false
	return true

## The next few buildings, `r` metres from the middle: terraces and shops close in,
## workshops among them, more cottages with gardens further out. `of` is the district's bent.
func _pick(r: float, broad: bool, of: String) -> Array:
	if of == "rust":
		return [_fresh(["rust_boiler", "rust_stack", "rust_hull", "rust_car", "rust_heap_b"]), rng.randf_range(1.5, 4.0)]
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
	if pool.is_empty():
		pool = from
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

## The breakers' quarter: its floor and streets, then the big pieces, then its walls. Homes
## and heaps line the streets like any other's.
func _rustyard(streets: Array) -> void:
	kind = "rustyard"
	var r: Dictionary = PLAN.rustyard
	var y: Dictionary = r.yard
	_add_way({"a": y.a, "b": y.b, "ha": y.h, "hb": y.h, "half": y.half, "all": true})
	var from := streets.size()
	for s: Dictionary in r.streets:
		_add_street(streets, s.name, s.line, PAVED if s.has("wide") else 4.2, "rust")
		streets[-1].plan.bare = s.has("bare")
	var north := Vector2(0, -1)
	var south := Vector2(0, 1)
	# On the floor: the shed at its head, the crane between the great heap and the shed's mouth.
	_put("rust_breaker", Vector2(721, 102), south, y.h, true)
	_put("rust_heap", Vector2(712, 151), north, y.h, true)
	pieces.append({"model": "buildings/tv_rust_magnet", "at": Vector2(733, 143), "turn": atan2(-1.0, 0.1), "h": y.h})
	# What has been broken and sorted waits in rows, a kind to a row.
	for row: Array in [["props/pipe_pile", 168.0, 4.8], ["props/girder_stack", 173.0, 5.2], ["props/scrap_bin", 178.0, 3.6]]:
		for k in 4:
			pieces.append({"model": row[0], "at": Vector2(724.0 + (k - 1.0) * float(row[2]), row[1]), "turn": 0.0, "h": y.h})
	for z: float in [118.0, 136.0, 162.0, 180.0]:
		for x: float in [703.0, 741.0]:
			pieces.append({"model": "town/tv_lamp", "at": Vector2(x, z), "turn": 0.0, "h": y.h})
	# Wrecks queue at the shed's door.
	pieces.append({"model": "props/engine_wreck", "at": Vector2(728, 118), "turn": 0.2, "h": y.h})
	pieces.append({"model": "props/boiler_wreck", "at": Vector2(735, 121), "turn": 1.4, "h": y.h})
	# The gate, across the road in from the Flats.
	var pts: Array[Vector3] = streets[from].pts
	for i in range(1, pts.size()):
		if pts[i].x > 703.0:
			var dir := Vector2(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y).normalized()
			var at := Vector2(pts[i].x, pts[i].y)
			pieces.append({"model": "buildings/tv_rust_gate", "at": at, "turn": atan2(-dir.x, -dir.y), "h": pts[i].z})
			# Walls run off from both its towers along the Flats' back fences.
			for hand: float in [-1.0, 1.0]:
				for k in (4 if hand < 0.0 else 7):
					var q := at + Vector2(0, hand * (12.4 + 5.95 * k))
					_wall(q, Vector2(-1, 0))
			break
	for k in 9:
		_wall(Vector2(700.0, 100.0 + 5.95 * k), Vector2(-1, 0))
	# The beach: a steamer half cut up at the foot of the slip, the hull's cut end to the land.
	pieces.append({"model": "buildings/tv_rust_wreck", "at": Vector2(686, 322), "turn": deg_to_rad(52.0), "h": -0.2})
	pieces.append({"model": "buildings/tv_crane", "at": Vector2(701, 303), "turn": atan2(-0.6, 0.8), "h": NAN})
	_put("rust_heap_b", Vector2(727, 304), Vector2(-0.3, -1).normalized(), 5.4)
	kind = "street"

func _wall(at: Vector2, face: Vector2) -> void:
	for w: Dictionary in _near(way_cells, at):
		if not w.has("all") and at.distance_to(Geometry2D.get_closest_point_to_segment(at, w.a, w.b)) < w.half + 1.0:
			return
	pieces.append({"model": "town/tv_rust_wall", "at": at, "turn": atan2(face.x, face.y), "h": NAN})
	kept.append(Vector3(at.x, at.y, 3.5))

## The quays and moles as paved ground, laid before any street so that streets meet them.
func _dock_ground() -> void:
	var d: Dictionary = PLAN.docks
	for m: Dictionary in [d.quay] + d.moles:
		for i in range(1, m.line.size()):
			_add_way({"a": m.line[i - 1], "b": m.line[i], "ha": d.height, "hb": d.height, "half": m.half, "flat": true})
			if i < m.line.size() - 1:
				_add_way({"a": m.line[i], "b": m.line[i] + Vector2(0.1, 0.0), "ha": d.height, "hb": d.height, "half": m.half, "all": true})

## Stone faces, cranes, sheds, piers, ships and cargo.
func _docks() -> void:
	var d: Dictionary = PLAN.docks
	var top: float = d.height + 0.04
	_faces(d.quay, top, false)
	for m: Dictionary in d.moles:
		_faces(m, top, true)
	# Along the quay: warehouses on the land side, cranes and cargo on the water side.
	for i in range(1, d.quay.line.size()):
		var a: Vector2 = d.quay.line[i - 1]
		var b: Vector2 = d.quay.line[i]
		var dir := (b - a).normalized()
		var sea := Vector2(-dir.y, dir.x)
		var at := 8.0
		while at < a.distance_to(b) - 6.0:
			var model := _fresh(["warehouse", "warehouse", "shed", "machine", "warehouse", "steamhouse"])
			var f := _foot(model)
			if at + f[0] + f[1] > a.distance_to(b) + 4.0:
				model = "warehouse"
				f = _foot(model)
			if _put(model, a + dir * (at + f[1]) - sea * (d.quay.half + 0.6 + f[2]), sea, d.height):
				at += f[0] + f[1] + 1.5
			else:
				at += 2.0
		_cranes(a, b, sea, d.quay.half, 30.0)
	_put("customs", d.quay.line[2] + (d.quay.line[2] as Vector2).direction_to(d.quay.line[3]) * 26.0 + Vector2(1.0, 1.6), Vector2(-0.5, -0.86), d.height, true)
	for m: Dictionary in d.moles:
		for i in range(1, m.line.size()):
			var a: Vector2 = m.line[i - 1]
			var b: Vector2 = m.line[i]
			var dir := (b - a).normalized()
			var side := Vector2(-dir.y, dir.x)
			for k in int(m.get("sheds", 0)):
				_put("shed", a + dir * (36.0 + k * 31.0), side if k % 2 else -side, d.height, true)
			for hand: float in [-1.0, 1.0]:
				if m.has("sheds"):
					_cranes(a + dir * 16.0, b, side * hand, m.half, 44.0)
		if m.has("light"):
			var e: Vector2 = m.line[-1]
			var back := e.direction_to(m.line[-2])
			pieces.append({"model": "buildings/tv_lighthouse", "at": e + back * 9.0, "turn": atan2(back.x, back.y), "h": top})
	for p: Dictionary in d.piers:
		var dir: Vector2 = (p.dir as Vector2).normalized()
		var side := Vector2(-dir.y, dir.x)
		for k in int(p.long):
			pieces.append({"model": "buildings/tv_pier", "at": p.at + dir * (6.0 + 12.0 * k), "turn": atan2(dir.x, dir.y), "h": top})
			if k % 2:
				pieces.append({"model": "town/tv_lamp", "at": p.at + dir * (1.0 + 12.0 * k) + side * 2.0, "turn": atan2(dir.x, dir.y), "h": top})
			if k == int(p.long) - 1:
				# Goods waiting at the head of the pier for the next barge.
				for x in 2:
					pieces.append({"model": "props/crate_stack", "at": p.at + dir * (7.0 + 12.0 * k + 2.1 * x) - side * 1.2, "turn": atan2(side.x, side.y), "h": top})
			var hand := 1.0 if rng.randf() < 0.5 else -1.0
			if k < 3:
				pieces.append({"model": "town/tv_boat", "at": p.at + dir * (4.0 + 12.0 * k) + side * hand * 4.2, "turn": atan2(side.x, side.y) + rng.randf_range(-0.2, 0.2), "h": 0.0})
	for s: Array in d.ships:
		# A hull lies along its model's +X, which is a quarter turn from its front.
		pieces.append({"model": "buildings/tv_" + s[0], "at": s[1], "turn": PI - deg_to_rad(s[2]) - PI * 0.5, "h": 0.0})

## Quay walls down the water sides of a dock, and across the end of a mole.
func _faces(m: Dictionary, top: float, mole: bool) -> void:
	var line: Array = m.line
	var walls: Array = []      # [middle, outward]
	for hand: float in ([-1.0, 1.0] if mole else [1.0]):
		for i in range(1, line.size()):
			var dir: Vector2 = (line[i] as Vector2 - line[i - 1]).normalized()
			var out := Vector2(-dir.y, dir.x) * hand
			var length: float = (line[i] as Vector2).distance_to(line[i - 1])
			var n := ceili(length / 12.0)
			for k in n:
				walls.append([line[i - 1] + dir * (length - (n - k - 0.5) * 12.0) + out * (m.half - 2.7), out])
			if i < line.size() - 1:
				var next: Vector2 = (line[i + 1] as Vector2 - line[i]).normalized()
				if dir.cross(next) * hand < 0.0:
					var mid := (out + Vector2(-next.y, next.x) * hand).normalized()
					walls.append([line[i] + mid * (m.half - 2.9), mid])
	if mole:
		var dir: Vector2 = (line[-1] as Vector2 - line[-2]).normalized()
		var side := Vector2(-dir.y, dir.x)
		var n := ceili(m.half * 2.0 / 12.0)
		for k in n:
			walls.append([line[-1] - dir * 2.7 + side * (k - (n - 1) * 0.5) * (m.half * 2.0 / n), dir])
	var j := 0
	for w: Array in walls:
		var face: Vector2 = w[0] + w[1] * 5.5
		var land := world.ground_at(node_at.x + face.x, node_at.y + face.y)
		# Not where the shore comes right up, nor where another dock starts.
		if land > d_top() - 0.4 or _dock_depth(face) > 1.0:
			continue
		j += 1
		pieces.append({"model": "buildings/tv_quay", "at": w[0], "turn": atan2(w[1].x, w[1].y), "h": top + 0.004 * (j % 3)})
		if j % 3 == 0:
			pieces.append({"model": "town/tv_lamp", "at": w[0] + w[1] * 2.6, "turn": atan2(w[1].x, w[1].y), "h": top})

func d_top() -> float:
	return PLAN.docks.height

## Metres a spot lies inside the quay or a mole; negative off them.
func _dock_depth(p: Vector2) -> float:
	var best := -99.0
	for w: Dictionary in ways:
		if w.has("flat"):
			best = maxf(best, -_flat_off(p, w))
	return best

## Metres outside a street piece with square ends.
static func _flat_off(p: Vector2, w: Dictionary) -> float:
	var ab: Vector2 = w.b - w.a
	var dir := ab.normalized()
	var t: float = (p - w.a).dot(dir)
	return maxf(absf((p - w.a).cross(dir)) - w.half, maxf(-t, t - ab.length()))

const CARGO := ["props/crate_stack", "props/grain_sacks", "props/drums", "props/lumber_stack", "props/cable_reel"]
## Half a pace between them along the quay.
const CARGO_WIDE := {"props/crate_stack": 1.3, "props/grain_sacks": 1.55, "props/drums": 1.4, "props/lumber_stack": 2.1, "props/cable_reel": 1.3}

func _cranes(a: Vector2, b: Vector2, out: Vector2, half: float, every: float) -> void:
	var dir := (b - a).normalized()
	var length := a.distance_to(b)
	var n := floori(length / every)
	for k in n:
		var at := a + dir * length * (k + 0.5) / n + out * (half - 4.6)
		if _dock_depth(at + out * 9.0) > 0.0 or world.ground_at(node_at.x + at.x + out.x * 9.0, node_at.y + at.y + out.y * 9.0) > 0.0:
			continue
		var big := rng.randf() < 0.6
		pieces.append({"model": "buildings/tv_gantry" if big else "buildings/tv_crane", "at": at + (Vector2.ZERO if big else out * 1.5), "turn": atan2(out.x, out.y), "h": d_top() + 0.05})
		# What it has just landed or is about to load: one kind of cargo in a square block beside it.
		var kind: String = _fresh(CARGO)
		for x in 2:
			for y in 2:
				var c: Vector2 = at + dir * (8.6 + 2.0 * CARGO_WIDE[kind] * x) - out * (0.2 + 2.3 * y)
				pieces.append({"model": kind, "at": c, "turn": atan2(out.x, out.y), "h": d_top() + 0.04})
		pieces.append({"model": "props/hand_cart", "at": at - dir * 7.2 - out * 1.0, "turn": atan2(dir.x, dir.y), "h": d_top() + 0.04})

## Lamps at the kerb by turns on either side.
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
			if _dock_depth(b) > -1.0:
				continue
			if _on_other_way(b + out * s.half, s.pts):
				continue
			_loose("town/tv_lamp", b + out * (s.half - (1.95 if s.half == PAVED else 1.2)), atan2(dir.x, dir.y))

## Whether a kerb point lies on a street other than its own.
func _on_other_way(p: Vector2, own: Array) -> bool:
	for w: Dictionary in _near(way_cells, p):
		if own.has(Vector3(w.a.x, w.a.y, w.ha)):
			continue
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, w.a, w.b)) < w.half:
			return true
	return false

# ---------------------------------------------------------------- the ground

## Stands each trade's stock against its walls, and firewood behind some of the houses,
## wherever nothing else is in the way.
func _stock_up() -> void:
	for e: Array in stock:
		var plot: Dictionary = e[0]
		var face: Vector2 = e[3]
		var list: Array = PROPS.get(e[1], [])
		if WIDTH.has(e[1]) and rng.randf() < 0.22:
			list = list + [["props/firewood", 0.0, -(plot.half.y + 0.95), 180]]
		for p: Array in list:
			var q: Vector2 = e[2] + e[4] * p[1] + face * p[2]
			if _near(plot_cells, q).any(func(o: Dictionary) -> bool: return o != plot and _gap(q, o) < 1.6):
				continue
			if p[2] < 0.0 and _near(way_cells, q).any(func(w: Dictionary) -> bool: return q.distance_to(Geometry2D.get_closest_point_to_segment(q, w.a, w.b)) < w.half + 1.6):
				continue
			_loose(p[0], q, atan2(face.x, face.y) + deg_to_rad(p[3]))
			kept.append(Vector3(q.x, q.y, 3.0))

## Metres from a plot's edge.
static func _gap(p: Vector2, q: Dictionary) -> float:
	var d: Vector2 = p - q.c
	var o: Vector2 = Vector2(absf(d.dot(q.right)), absf(d.dot(Vector2(-q.right.y, q.right.x)))) - (q.half as Vector2)
	return Vector2(maxf(o.x, 0.0), maxf(o.y, 0.0)).length()

## Trees and bushes in the yards behind the houses.
func _gardens() -> void:
	for j in range(-65, 84):
		for i in range(-117, 125):
			var p := Vector2(i + rng.randf(), j + rng.randf()) * 6.0
			if rng.randf() > 0.42 or p.length() < YARD + 3.0 or PLAN.rustyard.no_trees.has_point(p):
				continue
			var gap := 99.0
			for q: Dictionary in _near(plot_cells, p):
				gap = minf(gap, _gap(p, q))
			if gap < 2.0 or gap > 15.0 or kept.any(func(k: Vector3) -> bool: return p.distance_to(Vector2(k.x, k.y)) < k.z):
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
	for f: Dictionary in fields:
		shapes.append([Rect2(f.c - f.half, f.half * 2.0).grow(4.0), f, 3])
	# Worked in bands of rows, one to a thread.
	var bands: Array = []
	bands.resize(24)
	var job := WorkerThreadPool.add_group_task(func(k: int) -> void: bands[k] = _band(shapes, middle, from, n, rows * k / 24, rows * (k + 1) / 24), 24)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for band: Array in bands:
		t.ground.append_array(band[0])
		t.style.append_array(band[1])
	for p: Dictionary in pieces:
		var a: Vector2 = node_at + p.at
		var h: float = p.h
		if is_nan(h):
			h = t.level(a.x - t.origin.x, a.y - t.origin.y, world.ground_at(a.x, a.y))
		t.pieces.append({"model": p.model, "x": a.x, "y": h, "z": a.y, "turn": p.turn})
		if p.has("scale"):
			t.pieces[-1].scale = p.scale
		if p.has("lean"):
			var q := a - t.origin
			var hs: Array = [Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(0, -2.5), Vector2(0, 2.5)].map(func(o: Vector2) -> float: return t.level(q.x + o.x, q.y + o.y, world.ground_at(a.x + o.x, a.y + o.y)))
			t.pieces[-1].up = Vector3(hs[0] - hs[1], 5.0, hs[2] - hs[3]).normalized()
	return t

## Rows `j0` to `j1` of the ground: TownGround's four numbers a sample, and its paving.
func _band(shapes: Array, middle: float, from: Vector2, n: int, j0: int, j1: int) -> Array:
	var sum := PackedFloat32Array()         # heights, weighted by nearness
	var tot := PackedFloat32Array()
	var near := PackedFloat32Array()        # metres to the nearest thing built
	var way := PackedFloat32Array()         # metres inside the carriageway, and inside the paving
	var pave := PackedFloat32Array()
	for a: PackedFloat32Array in [sum, tot, near, way, pave]:
		a.resize(n * (j1 - j0))
	# Where ways cross the broader one's paving wins; off them all, the nearest's.
	var style := PackedByteArray()
	var rank := PackedFloat32Array()
	style.resize(n * (j1 - j0))
	rank.resize(n * (j1 - j0))
	rank.fill(-99.0)
	var sown := PackedByteArray()
	sown.resize(n * (j1 - j0))
	var built := PackedByteArray()          # under a house, where no grass grows
	built.resize(n * (j1 - j0))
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
				if s[2] == 3:
					off = -_in_field(p, d)
					pave[at] = maxf(pave[at], -off)
					if off < 1.0 and rank[at] < 5.0:
						rank[at] = 5.0
						style[at] = TownGround.KINDS.find("field")
					if off < 3.0:
						sown[at] = 1
					continue
				if s[2] == 0:
					var ab: Vector2 = d.b - d.a
					var f := clampf((p - d.a).dot(ab) / ab.length_squared(), 0.0, 1.0)
					var c := p.distance_to(d.a + ab * f)
					off = _flat_off(p, d) if d.has("flat") else c - d.half
					h = lerpf(d.ha, d.hb, f)
					var weight: float = -off if off > 0.5 else 10.0 + d.half + (1.0 if d.kind == 0 else 0.0)
					if weight > rank[at]:
						rank[at] = weight
						style[at] = d.kind
					pave[at] = maxf(pave[at], -off)
					if d.kind == TownGround.KINDS.find("track"):
						way[at] = maxf(way[at], -9.0)
					else:
						way[at] = maxf(way[at], -off if d.has("all") or d.has("flat") else d.half - (PAVED - CARRIAGE if d.half == PAVED else 1.6) - c)
				elif s[2] == 1:
					var q: Vector2 = p - d.c
					var r: Vector2 = d.right
					var o: Vector2 = Vector2(absf(q.dot(r)), absf(q.dot(Vector2(-r.y, r.x)))) - d.half - Vector2.ONE * CLOSE
					off = Vector2(maxf(o.x, 0.0), maxf(o.y, 0.0)).length()
					h = d.h
					if off < 0.4:
						built[at] = 1
				else:
					off = p.length() - YARD - 1.0
					h = middle
					if off < 0.5:
						rank[at] = 99.0
						style[at] = 1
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
			# Docks stand sheer out of the sea: the bed is left as it was right up to them.
			if land < 0.4 and near[at] > 0.0:
				near[at] = REACH
			out[at * 4] = (sum[at] + land * k) / (tot[at] + k)
			out[at * 4 + 1] = 1.0 - smoothstep(5.0, REACH - 1.0, near[at])
			# Ploughed land keeps its own lie; it is only marked as worked.
			if sown[at]:
				out[at * 4] = lerpf(land, out[at * 4], out[at * 4 + 1])
				out[at * 4 + 1] = 1.0
			out[at * 4 + 2] = way[at]
			if way[at] <= -9.0 and pave[at] < 0.0 and not built[at]:
				out[at * 4 + 2] = lerpf(-9.0, -20.0, _farmland(from + Vector2(i, j)))
			out[at * 4 + 3] = pave[at]
	return [out, style]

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
					c = Color(0.35, 0.5, 0.15) if t.style[j * n + i] == 7 else Color(0.75, 0.73, 0.7)
				if t.ground[(j * n + i) * 4 + 2] > 0.0:
					c = [Color(0.5, 0.5, 0.52), Color(0.72, 0.68, 0.6), Color(0.65, 0.3, 0.2), Color(0.45, 0.5, 0.5), Color(0.2, 0.22, 0.28), Color(0.4, 0.42, 0.45), Color(0.45, 0.25, 0.12), Color(0.35, 0.5, 0.15), Color(0.7, 0.6, 0.4)][t.style[j * n + i]]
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
