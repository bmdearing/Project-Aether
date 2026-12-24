extends Node3D
class_name MemoryNexus
## Builds the Hub as a Memory Nexus: dark marble platforms with gold inlay
## that dissolve into a glowing void at their edges. Each platform has its
## work: the Reality Engine stands in its broken ring to the north, traders
## under a colonnade to the west, the archive to the east, the workshop to
## the south-west, portals and the clock to the south. Remembered places
## drift round it on chains. Models: tools/blender/build_nexus.py.
## The walkable area is one signed-distance shape (CIRCLES + BRIDGES) shared
## by the collision and the floor shader, so what you see is what you stand on.

const MODELS := "res://assets/models/doodads/memory/"
const DOODADS := "res://assets/models/doodads/"

## x, z, radius, gold inlay (1/0).
const CIRCLES: Array[Vector4] = [
	Vector4(0, 0, 10.5, 1),      # centre
	Vector4(0, -17, 9.5, 1),     # north dais - Reality Engine
	Vector4(-17, -4, 7.5, 1),    # west - traders
	Vector4(17, -4, 7.5, 1),     # east - archive: stash, spells, Slates
	Vector4(0, 15.5, 6.0, 0),    # south landing - portals
	Vector4(-18, 14, 9.0, 1),    # south-west workshop - crafting stations
]
## Walkways between platforms: from xz, to xz.
const BRIDGES: Array[Vector4] = [
	Vector4(-7, -2.5, -12, -3.5),
	Vector4(7, -2.5, 12, -3.5),
	Vector4(0, 8, 0, 12),
	Vector4(-7.5, 5.8, -12, 9.3),
]
const BRIDGE_RADIUS := 2.8
## Collision sits a little inside the drawn edge, where the flakes begin.
const COLLISION_INSET := 0.4

const DAIS_CENTRE := Vector3(0, 0, -17)
## Stepped tiers: radius, top height.
const DAIS_TIERS: Array[Vector2] = [Vector2(8.6, 0.4), Vector2(7.2, 0.8), Vector2(5.8, 1.2)]

const GLOW := Color(0.18, 0.48, 1.0)
const WARM := Color(1.0, 0.74, 0.45)

var _floor_mat: ShaderMaterial
var _floaters: Array = []   # [node, base position, bob amplitude, speed, phase, spin]
var _time := 0.0

func _ready() -> void:
	_floor_mat = _make_floor_material(true)
	_build_environment()
	_build_floor()
	_build_dais()
	_build_crusts()
	_build_landmarks()
	_build_decor()
	_build_void()
	_build_lights()
	_build_workshop()
	_dress_interactables.call_deferred()

func _process(delta: float) -> void:
	_time += delta
	for f in _floaters:
		var node: Node3D = f[0]
		if not is_instance_valid(node):
			continue
		node.position = f[1] + Vector3(0, sin(_time * f[3] + f[4]) * f[2], 0)
		node.rotation.y += f[5] * delta
	for h in _hands:
		(h[0] as Node3D).rotation.z += TAU * h[1] * delta
	_update_crumbling(delta)

## ---- Environment -------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.009, 0.026)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.4, 0.62)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	# v5.10.3: softer than before (was additive, 0.55, threshold 1.1, wide level 5).
	env.glow_intensity = 0.32
	env.glow_strength = 0.95
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.45
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for level in 7:
		env.set_glow_level(level, [0.0, 0.0, 1.0, 0.8, 0.45, 0.0, 0.0][level])
	env.fog_enabled = true
	env.fog_light_color = Color(0.008, 0.016, 0.045)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	var world_env := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env == null:
		world_env = WorldEnvironment.new()
		add_child(world_env)
	world_env.environment = env

	var moon := get_parent().get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if moon == null:
		moon = DirectionalLight3D.new()
		add_child(moon)
	moon.light_color = Color(0.58, 0.68, 1.0)
	moon.light_energy = ShadowLight.directional(1.24)
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-58, 28, 0)
	moon.directional_shadow_max_distance = 70.0

## ---- Floor & collision -------------------------------------------------------

func _make_floor_material(with_erosion: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/nexus_floor.gdshader")
	var circles := PackedVector4Array()
	for c in CIRCLES:
		circles.append(c if with_erosion else Vector4(c.x, c.y, c.z, 0))
	mat.set_shader_parameter("circles", circles)
	mat.set_shader_parameter("circle_count", CIRCLES.size())
	mat.set_shader_parameter("capsules", PackedVector4Array(BRIDGES))
	mat.set_shader_parameter("capsule_count", BRIDGES.size())
	mat.set_shader_parameter("capsule_radius", BRIDGE_RADIUS)
	mat.set_shader_parameter("erosion", with_erosion)
	return mat

func _build_floor() -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(110, 110)
	mesh.subdivide_width = 1
	mesh.subdivide_depth = 1
	plane.mesh = mesh
	plane.material_override = _floor_mat
	plane.position = Vector3(0, 0, -3)
	add_child(plane)

	var body := StaticBody3D.new()
	add_child(body)
	for c in CIRCLES:
		var shape := CylinderShape3D.new()
		shape.radius = c.z - COLLISION_INSET
		shape.height = 1.0
		_add_shape(body, shape, Vector3(c.x, -0.5, c.y), 0.0)
	for b in BRIDGES:
		var a := Vector2(b.x, b.y)
		var e := Vector2(b.z, b.w)
		var box := BoxShape3D.new()
		box.size = Vector3((BRIDGE_RADIUS - COLLISION_INSET) * 2.0, 1.0, a.distance_to(e))
		var mid := (a + e) / 2.0
		_add_shape(body, box, Vector3(mid.x, -0.5, mid.y), atan2(e.x - a.x, e.y - a.y))

func _add_shape(body: StaticBody3D, shape: Shape3D, pos: Vector3, yaw: float) -> void:
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = pos
	col.rotation.y = yaw
	body.add_child(col)

## Visible stepped tiers over one smooth frustum collider, so the steps can
## be walked up like a ramp.
func _build_dais() -> void:
	var tier_mat := _make_floor_material(false)
	tier_mat.set_shader_parameter("tier_mode", true)
	for tier in DAIS_TIERS:
		var mat := tier_mat.duplicate() as ShaderMaterial
		mat.set_shader_parameter("top_y", tier.y)
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = tier.x
		cyl.bottom_radius = tier.x
		cyl.height = tier.y + 0.2
		cyl.radial_segments = 64
		mi.mesh = cyl
		mi.material_override = mat
		mi.position = DAIS_CENTRE + Vector3(0, tier.y / 2.0 - 0.1, 0)
		add_child(mi)

	var body := StaticBody3D.new()
	body.position = DAIS_CENTRE
	add_child(body)
	var bottom_r: float = DAIS_TIERS[0].x + 0.6
	var top_r: float = DAIS_TIERS[-1].x
	var top_h: float = DAIS_TIERS[-1].y
	var points := PackedVector3Array()
	for i in 32:
		var a := TAU * i / 32.0
		points.append(Vector3(cos(a) * bottom_r, 0.0, sin(a) * bottom_r))
		points.append(Vector3(cos(a) * top_r, top_h, sin(a) * top_r))
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	_add_shape(body, hull, Vector3.ZERO, 0.0)

## Rocky undersides hanging below each platform.
func _build_crusts() -> void:
	for c in CIRCLES:
		var depth: float = c.z * 1.1 + 3.0
		_add_crust(Vector3(c.x, -0.05, c.y), c.z + 0.6, depth)

func _add_crust(top_centre: Vector3, radius: float, depth: float) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/nexus_crust.gdshader")
	mat.set_shader_parameter("top_y", top_centre.y)
	mat.set_shader_parameter("depth", depth)
	var mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = radius
	cone.bottom_radius = radius * 0.12
	cone.height = depth
	cone.radial_segments = 40
	cone.rings = 6
	cone.cap_top = false
	mi.mesh = cone
	mi.material_override = mat
	mi.position = top_centre - Vector3(0, depth / 2.0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## ---- Props -------------------------------------------------------------------

## Puts one of the Nexus's own models down. Collision comes with the model;
## solid = false drops it, for what floats or lies out of reach.
func _prop(file: String, pos: Vector3, yaw: float = 0.0, size: float = 1.0, solid: bool = true, parent: Node3D = self) -> Node3D:
	var node := (load(MODELS + file + ".glb") as PackedScene).instantiate() as Node3D
	node.position = pos
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	if not solid:
		_unsolid(node)
	parent.add_child(node)
	return node

func _unsolid(node: Node3D) -> void:
	var body := node.get_node_or_null("Solid")
	if body:
		node.remove_child(body)
		body.free()

func _float(node: Node3D, bob: float, speed: float, spin: float) -> void:
	_floaters.append([node, node.position, bob, speed, randf() * TAU, spin])

## The engine's ring stands behind the Reality Engine: radius and height of
## its middle as in build_nexus.py, its torn-out pieces hanging in the gap.
const RING_RADIUS := 6.2
const RING_HEIGHT := 7.0
const RING_OFFSET := Vector3(0, 0, -2.8)
## Angle from +X, how far each has drifted out, tilt.
const RING_FRAGMENTS := [[58.0, 0.7, 0.35], [80.0, 1.9, -0.5], [103.0, 1.0, 0.3]]

func _build_engine() -> void:
	var base := DAIS_CENTRE + RING_OFFSET + Vector3(0, DAIS_TIERS[-1].y, 0)
	_prop("nx_engine", base)
	var heart := base + Vector3(0, RING_HEIGHT, 0)
	for f in RING_FRAGMENTS:
		var a := deg_to_rad(f[0])
		var piece := _prop("nx_fragment", heart + Vector3(cos(a), sin(a), 0) * (RING_RADIUS + f[1]), 0.0, 0.85, false)
		piece.rotation = Vector3(f[2], f[2] * 0.6, a - PI / 2.0)
		_float(piece, 0.16, 0.45, 0.0)
	var core := _prop("nx_core", heart, 0.0, 1.0, false)
	_float(core, 0.22, 0.5, 0.14)
	for g in [[2.7, Vector3(0.5, 0.0, 0.25), 0.22], [3.5, Vector3(-0.35, 0.0, -0.5), -0.16], [4.3, Vector3(0.12, 0.0, 0.8), 0.1]]:
		# The tilt sits on a pivot, so the ring turns in its own plane.
		var pivot := Node3D.new()
		pivot.position = heart
		pivot.rotation = g[1]
		add_child(pivot)
		var ring := _prop("nx_gimbal", Vector3.ZERO, 0.0, g[0], false, pivot)
		_float(ring, 0.0, 0.0, g[2])
	_omni(heart, Color(0.35, 0.75, 1.0), 3.0, 13.0)
	_rune_disc(DAIS_CENTRE + Vector3(0, DAIS_TIERS[-1].y + 0.02, 0), 10.5, -0.03, 1.4)

func _build_landmarks() -> void:
	_rune_disc(Vector3(0, 0.03, 0), 8.6, 0.035, 1.6)
	_rune_disc(Vector3(0, 0.035, 0), 3.4, -0.06, 1.2)
	_build_engine()
	# Both open toward the centre.
	_prop("nx_colonnade", Vector3(-17, 0, -4), PI / 2.0)
	_prop("nx_archive", Vector3(17, 0, -4), -PI / 2.0)
	for side in [-1.0, 1.0]:
		_rune_disc(Vector3(17.0 * side, 0.03, -4), 6.4, 0.04 * side, 1.3)
	for spot in ["HubPortalSpot", "TownPortalSpot"]:
		var at := get_parent().get_node_or_null(spot) as Node3D
		if at:
			_prop("nx_portal", at.position, at.rotation.y)
	_build_clock(Vector3(0, 0, 18.9))
	_gate(Vector3(-9.8, 0, -3.1), Vector3(-7, 0, -1), "TRADERS")
	_gate(Vector3(9.8, 0, -3.1), Vector3(7, 0, -1), "ARCHIVE")
	_gate(Vector3(-9.75, 0, 7.55), WORKSHOP_CENTRE, "WORKSHOP")
	_gate(Vector3(0, 0, 10.4), Vector3(0, 0, 1), "PORTALS")

## An archway across a bridge that leads along way, named on both sides.
func _gate(pos: Vector3, way: Vector3, title: String) -> void:
	var gate := _prop("nx_gate", pos, atan2(way.x, way.z))
	for side in [0.0, PI]:
		var label := Label3D.new()
		label.text = title
		label.font_size = 96
		label.pixel_size = 0.0036
		label.outline_size = 0
		label.modulate = Color(1.0, 0.8, 0.45)
		label.double_sided = false
		label.rotation.y = side
		label.position = Vector3(0, 3.28, 0.13).rotated(Vector3.UP, side)
		gate.add_child(label)

## The clock runs backward: hours in the Nexus are remembered ones.
var _hands: Array = []   # [node, turns per second]

func _build_clock(pos: Vector3) -> void:
	var clock := _prop("nx_clock", pos)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.03, 0.08)
	dark.roughness = 0.4
	for side in [0.0, PI]:
		var face := Node3D.new()
		face.position = Vector3(0, 5.2, 0)
		face.rotation.y = side
		clock.add_child(face)
		for h in [[0.66, 0.055, 1.0 / 60.0, 0.83], [0.44, 0.08, 1.0 / 720.0, 0.81]]:
			var hand := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(h[1], h[0], 0.015)
			hand.mesh = box
			hand.material_override = dark
			hand.position = Vector3(0, h[0] * 0.42, 0)
			var pivot := Node3D.new()
			pivot.position.z = h[3]
			pivot.rotation.z = 1.2 if h[0] > 0.5 else -0.9
			face.add_child(pivot)
			pivot.add_child(hand)
			_hands.append([pivot, h[2]])

## ---- Workshop ------------------------------------------------------------------

const WORKSHOP_CENTRE := Vector3(-18, 0, 14)
const WORKSHOP_RING := 5.3
## Kept open toward the bridge, degrees (OPEN in build_nexus.py: the
## shaftworks drop a belt to each station).
const WORKSHOP_GAP := 60.0
const WORKSHOP_STATIONS: Array[StringName] = [&"forge", &"smelter", &"refinery", &"tannery", &"loom",
	&"gem_bench", &"engineering_bench", &"laboratory", &"salvage_station", &"extractor"]

func _build_workshop() -> void:
	var yaw := atan2(-WORKSHOP_CENTRE.x, -WORKSHOP_CENTRE.z)
	_prop("nx_shaftworks", WORKSHOP_CENTRE, yaw)
	var step := (360.0 - WORKSHOP_GAP) / (WORKSHOP_STATIONS.size() - 1)
	for i in WORKSHOP_STATIONS.size():
		var station := CraftingStation.new()
		station.station_id = WORKSHOP_STATIONS[i]
		station.name = "Station_%s" % station.station_id
		# Turned like the belt above it, facing the middle.
		station.basis = Basis(Vector3.UP, yaw - deg_to_rad(180.0 + WORKSHOP_GAP / 2.0 + step * i))
		station.position = WORKSHOP_CENTRE - station.basis.z * WORKSHOP_RING
		add_child(station)
	_omni(WORKSHOP_CENTRE + Vector3(0, 3.5, 0), WARM, 0.9, 11.0)

## ---- Decor -------------------------------------------------------------------

func _build_decor() -> void:
	# Lamps round the centre platform, clear of the ways out, and by the clock.
	for a in [60.0, 120.0, 225.0, 315.0]:
		var dir := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		_prop("nx_lamp", dir * 8.6)
	for x in [-2.3, 2.3]:
		_prop("nx_lamp", Vector3(x, 0, 19.2))

	# Broken columns and small crystals where the edges crumble.
	for p in [Vector3(-12, 0, -13.2), Vector3(12, 0, -13.2), Vector3(9.6, 0, 6.4)]:
		_prop("nx_column", p, randf() * TAU)
	for p in [Vector3(-3.9, 0, 10.9), Vector3(-7.5, 0, -24.0), Vector3(7.5, 0, -24.5), Vector3(-25.4, 0, 9.0), Vector3(5.2, 0, 18.6), Vector3(-5.2, 0, 18.4)]:
		_prop("nx_crystal_small", p, randf() * TAU, randf_range(0.9, 1.4))

	# Memory grows out of the crumbling rims and hangs beneath.
	var rim := [Vector3(-11.9, -0.5, 2.6), Vector3(11.4, -0.5, 3.6), Vector3(-25.2, -0.6, -8.0), Vector3(25.6, -0.6, -4.0), Vector3(-3.0, -0.8, -27.4), Vector3(3.2, -0.4, 22.2)]
	for i in rim.size():
		var cr := _prop(["nx_crystal_a", "nx_crystal_b"][i % 2], rim[i], randf() * TAU, randf_range(1.0, 1.4))
		cr.rotation.x = randf_range(-0.25, 0.25)
		cr.rotation.z = randf_range(-0.25, 0.25)
		_omni(rim[i] + Vector3(0, 2.0, 0), Color(0.3, 0.75, 1.0), 1.1, 6.0)
	for c in CIRCLES:
		for k in 3:
			var a := randf() * TAU
			var r: float = c.z * randf_range(0.3, 0.75)
			var hang := _prop(["nx_crystal_a", "nx_crystal_b"][k % 2], Vector3(c.x + cos(a) * r, -randf_range(1.5, 4.0), c.y + sin(a) * r), randf() * TAU, randf_range(1.0, 1.8), false)
			hang.rotation.x = PI + randf_range(-0.3, 0.3)

## ---- Void --------------------------------------------------------------------

func _build_void() -> void:
	var sky := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 700.0
	sphere.height = 1400.0
	sky.mesh = sphere
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/nexus_nebula.gdshader")
	sky.material_override = sky_mat
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)

	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1400, 1400)
	sea.mesh = plane
	var sea_mat := ShaderMaterial.new()
	sea_mat.shader = load("res://shaders/nexus_void_sea.gdshader")
	sea.material_override = sea_mat
	sea.position = Vector3(0, -70, -3)
	add_child(sea)

	# Light shafts rising out of the void.
	var beams := [
		[Vector3(-46, -28, -38), Vector3(0.3, 0.6, 0.0), 5.0],
		[Vector3(50, -30, -14), Vector3(-0.28, -0.9, 0.0), 6.5],
		[Vector3(14, -36, 56), Vector3(0.25, 2.8, 0.0), 4.5],
	]
	for b in beams:
		_beam(b[0], b[1], b[2])

	_build_remembered()
	_motes()
	_edge_flakes()
	_build_crumbling()

## Places from the world, remembered: each on its torn piece of land (scale
## of nx_island, 10 m across at 1), chained to a mooring on the platforms.
## [models as [path, offset, yaw, scale]], where, yaw, land scale, mooring (or null).
const REMEMBERED := [
	{"what": [["buildings/ds_observatory", Vector3(0, -0.4, 1), 0.0, 1.0]], "at": Vector3(24, -5, -72), "yaw": -0.3, "land": 3.1, "moor": Vector3(6.6, 0, -23.0)},
	{"what": [["buildings/tv_lighthouse", Vector3.ZERO, 0.0, 1.0]], "at": Vector3(-54, -5, 6), "yaw": 1.2, "land": 1.7, "moor": Vector3(-23.6, 0, 0.0)},
	{"what": [["buildings/house_gothic", Vector3.ZERO, 0.0, 1.0]], "at": Vector3(-40, -7, -40), "yaw": 0.8, "land": 1.9, "moor": Vector3(-7.8, 0, -21.6)},
	{"what": [["buildings/pk_carousel", Vector3(0, 0.55, 0), 0.0, 1.0]], "at": Vector3(27, -6, 31), "yaw": 0.6, "land": 1.35, "moor": Vector3(8.6, 0, 7.6)},
	{"what": [["buildings/ds_windpump", Vector3(4.0, 0, 1.5), 0.4, 1.0], ["buildings/tv_cottage", Vector3(-1, 0, 0), 0.0, 1.0]], "at": Vector3(-36, -9, 46), "yaw": 2.5, "land": 2.0, "moor": Vector3(-22.6, 0, 20.4)},
	{"what": [["grove/greatwood_a", Vector3.ZERO, 0.0, 1.0]], "at": Vector3(96, -32, -52), "yaw": 0.0, "land": 3.6, "moor": null},
	# A train on a viaduct that begins and ends nowhere.
	{"what": [["rail/rail_span", Vector3(-8, 0, 0), 0.0, 1.0], ["rail/rail_span", Vector3(8, 0, 0), 0.0, 1.0], ["rail/rail_engine", Vector3(3, 0, 2.2), 0.0, 1.0]],
		"at": Vector3(56, -3, 4), "yaw": 1.25, "land": 0.0, "moor": Vector3(23.4, 0, -0.4)},
]

func _build_remembered() -> void:
	var haze := ShaderMaterial.new()
	haze.shader = load("res://shaders/nexus_remembered.gdshader")
	for place in REMEMBERED:
		var root := Node3D.new()
		root.position = place["at"]
		root.rotation.y = place["yaw"]
		add_child(root)
		for w in place["what"]:
			var node := (load(DOODADS + w[0] + ".glb") as PackedScene).instantiate() as Node3D
			_unsolid(node)
			node.position = w[1]
			node.rotation.y = w[2]
			node.scale = Vector3.ONE * w[3]
			root.add_child(node)
			if (w[0] as String).begins_with("grove/"):
				TreeTint.apply(node, load("res://data/tilesets/tree_palettes/ashen.tres"))
		if place["land"] > 0.0:
			_prop("nx_island", Vector3.ZERO, 0.0, place["land"], false, root)
		for m in root.find_children("*", "GeometryInstance3D", true, false):
			# Leaf cards would show the haze as whole squares.
			if not (place["what"][0][0] as String).begins_with("grove/"):
				(m as GeometryInstance3D).material_overlay = haze
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if place["moor"] != null:
			_moor(place["moor"], root.position + Vector3(0, -0.6, 0), maxf(place["land"] * 4.6, 6.0))

const CHAIN_LINK := 0.62

## A bollard at from, and its chain sagging out to to, stopping short by reach.
func _moor(from: Vector3, to: Vector3, reach: float) -> void:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	_prop("nx_mooring", from, atan2(flat.x, flat.z))
	var a := from + flat * 0.62 + Vector3(0, 0.75, 0)
	var b := to - flat * reach
	var length := a.distance_to(b)
	var sag := length * 0.09
	var count := int(length * 1.03 / CHAIN_LINK)
	var link := TorusMesh.new()
	link.inner_radius = 0.17
	link.outer_radius = 0.27
	link.rings = 10
	link.ring_segments = 5
	link.material = load("res://assets/materials/building/nxsteel.tres")
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = link
	multi.instance_count = count
	for i in count:
		var t := float(i) / count
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * sag, 0)
		var q := a.lerp(b, t + 0.01) - Vector3(0, sin((t + 0.01) * PI) * sag, 0)
		var along := (q - p).normalized()
		var side := along.cross(Vector3.UP).normalized()
		var up := side.cross(along)
		# Links stand and lie by turns, drawn out along the chain.
		var turned := Basis(side, up, -along) if i % 2 == 0 else Basis(up, -side, -along)
		multi.set_instance_transform(i, Transform3D(turned * Basis.from_scale(Vector3(0.8, 1.0, 1.5)), p))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = multi
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _beam(pos: Vector3, rot: Vector3, width: float) -> void:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, 90.0)
	mi.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/nexus_beam.gdshader")
	mat.set_shader_parameter("energy", randf_range(0.25, 0.45))
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Second quad crossed at 90 degrees so the shaft has volume from any side.
	var cross := mi.duplicate() as MeshInstance3D
	add_child(cross)
	cross.rotation = rot
	cross.rotate_object_local(Vector3.UP, PI / 2.0)

func _rune_disc(pos: Vector3, size: float, speed: float, energy: float) -> void:
	var mi := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(size, size)
	mi.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/nexus_runes.gdshader")
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("energy", energy)
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _glow_particle_material(base: Color) -> StandardMaterial3D:
	var tex := GlowTexture.radial(Vector2(0.25, 0.6))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = base
	mat.albedo_texture = tex
	mat.disable_receive_shadows = true
	return mat

## Faint motes rising through the whole void.
func _motes() -> void:
	var p := CPUParticles3D.new()
	p.amount = 900
	p.lifetime = 26.0
	p.preprocess = 26.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(80, 22, 80)
	p.position = Vector3(0, -32, -3)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.2
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.42
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.4, 0.75, 1.0, 0.0))
	ramp.set_color(1, Color(0.2, 0.45, 1.0, 0.0))
	ramp.add_point(0.2, Color(0.45, 0.8, 1.0, 1.0))
	ramp.add_point(0.8, Color(0.25, 0.5, 1.0, 0.8))
	p.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _glow_particle_material(Color(0.5, 0.75, 1.0) * 0.9)
	p.mesh = quad
	_add_as_gpu(p, AABB(Vector3(-85, -25, -85), Vector3(170, 80, 170)))

## Flakes peeling up off the dissolving edges.
func _edge_flakes() -> void:
	var points := PackedVector3Array()
	for c in CIRCLES:
		for i in 90:
			var a := TAU * i / 90.0
			var p2 := Vector2(c.x, c.y) + Vector2(cos(a), sin(a)) * (c.z + 0.8)
			if _sd(p2) > 0.4:
				points.append(Vector3(p2.x, 0.05, p2.y))
	var p := CPUParticles3D.new()
	p.amount = 300
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = points
	p.direction = Vector3.UP
	p.spread = 35.0
	p.gravity = Vector3(0, 0.12, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.angular_velocity_min = -40.0
	p.angular_velocity_max = 40.0
	p.scale_amount_min = 0.025
	p.scale_amount_max = 0.14
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.5, 0.85, 1.0, 1.0))
	ramp.set_color(1, Color(0.15, 0.35, 1.0, 0.0))
	p.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.material = _glow_particle_material(Color(0.5, 0.8, 1.0) * 1.4)
	p.mesh = quad
	add_child(p)

## Runs ambient particles on the GPU: on the CPU, the motes simulate every
## frame and run a 26 s preprocess as a hitch when the Hub loads.
func _add_as_gpu(cpu: CPUParticles3D, bounds: AABB) -> void:
	var gpu := GPUParticles3D.new()
	gpu.convert_from_particles(cpu)
	gpu.transform = cpu.transform
	gpu.visibility_aabb = bounds
	gpu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cpu.free()
	add_child(gpu)

func _sd(p: Vector2) -> float:
	var d := 1e5
	for c in CIRCLES:
		d = minf(d, p.distance_to(Vector2(c.x, c.y)) - c.z)
	for b in BRIDGES:
		var a := Vector2(b.x, b.y)
		var e := Vector2(b.z, b.w)
		var h := clampf((p - a).dot(e - a) / (e - a).length_squared(), 0.0, 1.0)
		d = minf(d, p.distance_to(a + (e - a) * h) - BRIDGE_RADIUS)
	return d

## ---- Lights ------------------------------------------------------------------

func _omni(pos: Vector3, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.4
	add_child(l)
	return l

func _build_lights() -> void:
	# No shadows: on the Compatibility renderer a shadowed omni light draws
	# additive effects in its range without alpha (the motes turned square).
	_omni(Vector3(0, 6.5, 0), WARM, 3.2, 17.0)
	_omni(DAIS_CENTRE + Vector3(0, 8, 2), WARM, 2.4, 16.0)
	_omni(Vector3(-17, 5.0, -4), WARM, 2.4, 12.0)
	_omni(Vector3(17, 5.0, -4), WARM, 2.4, 12.0)
	_omni(Vector3(0, 4, 15.5), WARM, 1.2, 9.0)
	_omni(Vector3(0, 0.8, 0), GLOW, 1.8, 6.0)
	_omni(Vector3(-17, 0.8, -4), GLOW, 1.6, 7.0)
	_omni(Vector3(17, 0.8, -4), GLOW, 1.6, 7.0)
	_omni(DAIS_CENTRE + Vector3(0, 2.2, 0), GLOW, 1.6, 8.0)
	# Cold uplight from the void onto the platforms' undersides.
	_omni(Vector3(0, -10, -3), Color(0.2, 0.45, 1.0), 3.0, 30.0)

## ---- Interactables -----------------------------------------------------------

## What each vendor stands at, over its scene's placeholder (hidden, its
## collision kept). [model, scene meshes to keep, prompt height, reach]
const DRESS := {
	"GearShop": ["nx_gear_shop", [], 2.3, 2.6],
	"CurrencyShop": ["nx_exchange", [], 3.0, 2.4],
	"UniqueCatalogue": ["nx_catalogue", [], 2.35, 2.0],
	"SpellTestShop": ["nx_reader", [], 2.55, 2.0],
	"StashChest": ["nx_stash", [], 1.75, 2.0],
	"Recombinator": ["nx_recombiner", ["SlabA", "SlabB"], 2.75, 1.8],
	"SlateSplitter": ["nx_splitter", ["SlabA", "SlabB"], 2.85, 1.8],
}

func _dress_interactables() -> void:
	for id: String in DRESS:
		var target := get_parent().get_node_or_null(id) as Node3D
		if target == null or target.is_queued_for_deletion():
			continue
		var how: Array = DRESS[id]
		for m in target.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).visible = String(m.name) in how[1]
		_prop(how[0], Vector3.ZERO, 0.0, 1.0, true, target)
		(target.get_node("PromptLabel") as Label3D).position = Vector3(0, how[2], 0.5)
		# Neighbours stand close: shorter reach keeps one prompt up at a time.
		var area := target.get_node("ProximityArea/CollisionShape3D") as CollisionShape3D
		var sphere := area.shape.duplicate() as SphereShape3D
		sphere.radius = how[3]
		area.shape = sphere
	var spell := get_parent().get_node_or_null("SpellTestShop") as Node3D
	if spell and not spell.is_queued_for_deletion():
		var tome := _prop("nx_tome", Vector3(0, 1.85, 0), 0.0, 1.0, false, spell)
		tome.rotation.x = 0.45
		_float(tome, 0.06, 1.4, 0.0)
	# The Reality Engine builds its own body and light (RealityEngineFx).

## ---- Crumbling edge ---------------------------------------------------------
## The flake band keeps fraying: every so often a shard on a platform's rim
## (dark marble, glowing border, as nexus_floor draws its fringe flakes)
## trembles, peels up and drifts slowly outward and upward, turning over,
## then dissolves into glow (nexus_shard.gdshader). Pooled, no collision.

const CRUMBLE_INTERVAL := Vector2(0.35, 1.0)
const CRUMBLE_POOL := 18
const CRUMBLE_SHAKE_SEC := 0.9
const CRUMBLE_DRIFT_SEC := Vector2(5.0, 8.0)
## Upward pull while drifting, like the edge flake particles' rise.
const CRUMBLE_LIFT := 0.07
## Where fading starts, as a share of the drift.
const CRUMBLE_FADE_FROM := 0.35
## Flake band distances (past the shape's edge) where shards start.
const CRUMBLE_BAND := Vector2(0.3, 4.0)
const CRUMBLE_VARIANTS := 8

enum CrumbleStage { IDLE, SHAKE, DRIFT }

var _crumble_spots: Array[Vector4] = []   # x, z, outward x, outward z
var _crumble_meshes: Array[ArrayMesh] = []
var _crumbles: Array[Dictionary] = []
var _crumble_bursts: Array[CPUParticles3D] = []
var _crumble_burst_index := 0
var _crumble_wait := 1.0

func _build_crumbling() -> void:
	var step := 0.5
	for xi in range(-80, 81):
		for zi in range(-80, 81):
			var p := Vector2(xi * step, zi * step - 3.0)
			var d := _sd(p)
			if d < CRUMBLE_BAND.x or d > CRUMBLE_BAND.y:
				continue
			# Nearer the edge is likelier: the outer band is mostly gone already.
			if randf() > 1.0 - (d - CRUMBLE_BAND.x) / (CRUMBLE_BAND.y - CRUMBLE_BAND.x) * 0.8:
				continue
			var out := Vector2(_sd(p + Vector2(0.05, 0)) - d, _sd(p + Vector2(0, 0.05)) - d).normalized()
			_crumble_spots.append(Vector4(p.x, p.y, out.x, out.y))
	if _crumble_spots.is_empty():
		return

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/nexus_shard.gdshader")
	mat.set_shader_parameter("glow_color", GLOW)
	for i in CRUMBLE_VARIANTS:
		_crumble_meshes.append(_shard_mesh(mat))

	for i in CRUMBLE_POOL:
		var mi := MeshInstance3D.new()
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_crumbles.append({"node": mi, "stage": CrumbleStage.IDLE, "t": 0.0, "life": 1.0, "origin": Vector3.ZERO,
			"vel": Vector3.ZERO, "axis": Vector3.UP, "spin": 0.0, "scale": 1.0})

	# The last glow as a shard comes apart.
	for i in 4:
		var burst := CPUParticles3D.new()
		burst.emitting = false
		burst.one_shot = true
		burst.explosiveness = 0.7
		burst.amount = 8
		burst.lifetime = 2.0
		burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		burst.emission_sphere_radius = 0.2
		burst.direction = Vector3.UP
		burst.spread = 60.0
		burst.gravity = Vector3(0, 0.12, 0)
		burst.initial_velocity_min = 0.1
		burst.initial_velocity_max = 0.4
		burst.scale_amount_min = 0.025
		burst.scale_amount_max = 0.06
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.5, 0.85, 1.0, 0.8))
		ramp.set_color(1, Color(0.15, 0.35, 1.0, 0.0))
		burst.color_ramp = ramp
		var quad := QuadMesh.new()
		quad.material = _glow_particle_material(Color(0.5, 0.8, 1.0) * 0.6)
		burst.mesh = quad
		burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(burst)
		_crumble_bursts.append(burst)

## A thin Voronoi-like shard: a jittered 5-7 sided polygon, extruded. UV.x
## is 0 at the centre and 1 on the rim and sides (the shader's border).
func _shard_mesh(mat: Material) -> ArrayMesh:
	var sides := randi_range(5, 7)
	var radius := randf_range(0.22, 0.5)
	var half := randf_range(0.02, 0.035)
	var rim: Array[Vector2] = []
	for i in sides:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / sides
		rim.append(Vector2(cos(a), sin(a)) * radius * randf_range(0.7, 1.15) * Vector2(1.0, randf_range(0.7, 1.0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		var a := rim[i]
		var b := rim[(i + 1) % sides]
		for y in [half, -half]:
			st.set_normal(Vector3(0, signf(y), 0))
			st.set_uv(Vector2(0, 0))
			st.add_vertex(Vector3(0, y, 0))
			st.set_uv(Vector2(1, 0))
			st.add_vertex(Vector3(a.x, y, a.y))
			st.add_vertex(Vector3(b.x, y, b.y))
		var n := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
		if n.dot(Vector3(a.x, 0, a.y)) < 0.0:
			n = -n
		st.set_normal(n)
		st.set_uv(Vector2(1, 0))
		for v in [Vector3(a.x, half, a.y), Vector3(b.x, half, b.y), Vector3(b.x, -half, b.y),
				Vector3(a.x, half, a.y), Vector3(b.x, -half, b.y), Vector3(a.x, -half, a.y)]:
			st.add_vertex(v)
	st.set_material(mat)
	return st.commit()

func _update_crumbling(delta: float) -> void:
	if _crumbles.is_empty():
		return
	_crumble_wait -= delta
	if _crumble_wait <= 0.0:
		_crumble_wait = randf_range(CRUMBLE_INTERVAL.x, CRUMBLE_INTERVAL.y)
		_start_crumble()
	for c in _crumbles:
		var stage: CrumbleStage = c.stage
		if stage == CrumbleStage.IDLE:
			continue
		var node: MeshInstance3D = c.node
		c.t += delta
		if stage == CrumbleStage.SHAKE:
			# Trembles and starts to lift at one side before it comes loose.
			var k: float = c.t / CRUMBLE_SHAKE_SEC
			var amp := 0.012 * k
			node.position = (c.origin as Vector3) + Vector3(randf_range(-amp, amp), k * 0.03, randf_range(-amp, amp))
			if c.t >= CRUMBLE_SHAKE_SEC:
				c.stage = CrumbleStage.DRIFT
				c.t = 0.0
		else:
			c.vel += Vector3(0, CRUMBLE_LIFT, 0) * delta
			node.position += (c.vel as Vector3) * delta
			node.rotate(c.axis, (c.spin as float) * delta)
			var life: float = c.t / (c.life as float)
			var fade := clampf((life - CRUMBLE_FADE_FROM) / (1.0 - CRUMBLE_FADE_FROM), 0.0, 1.0)
			node.set_instance_shader_parameter(&"fade", fade)
			node.scale = Vector3.ONE * (c.scale as float) * lerpf(1.0, 0.55, fade)
			if life >= 1.0:
				c.stage = CrumbleStage.IDLE
				node.visible = false
				_crumble_burst(node.position)

func _start_crumble() -> void:
	for c in _crumbles:
		if c.stage != CrumbleStage.IDLE:
			continue
		var spot: Vector4 = _crumble_spots.pick_random()
		var node: MeshInstance3D = c.node
		node.mesh = _crumble_meshes.pick_random()
		var s := randf_range(0.8, 1.3)
		c.scale = s
		node.scale = Vector3.ONE * s
		node.rotation = Vector3(0, randf() * TAU, 0)
		c.origin = Vector3(spot.x, 0.01 - node.mesh.get_aabb().end.y * s, spot.y)
		node.position = c.origin
		node.set_instance_shader_parameter(&"fade", 0.0)
		node.set_instance_shader_parameter(&"seed", randf())
		var out := Vector3(spot.z, 0, spot.w)
		c.vel = out * randf_range(0.12, 0.35) + Vector3(0, randf_range(0.1, 0.25), 0)
		c.axis = out.cross(Vector3.UP).normalized().rotated(Vector3.UP, randf_range(-0.8, 0.8))
		c.spin = randf_range(0.25, 0.9) * (1.0 if randf() < 0.75 else -1.0)
		c.life = randf_range(CRUMBLE_DRIFT_SEC.x, CRUMBLE_DRIFT_SEC.y)
		c.t = 0.0
		c.stage = CrumbleStage.SHAKE
		node.visible = true
		return

func _crumble_burst(at: Vector3) -> void:
	var burst := _crumble_bursts[_crumble_burst_index]
	_crumble_burst_index = (_crumble_burst_index + 1) % _crumble_bursts.size()
	burst.position = at
	burst.restart()
