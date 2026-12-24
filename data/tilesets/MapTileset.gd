extends Resource
class_name MapTileset
## One Figment style (e.g. Dungeon / Cellblock): ground and wall textures,
## the doodads GeneratedMap dresses rooms with, and the lighting/atmosphere.
## Styles of one family share a doodad kit (entities/environment/doodads/<family>/).
## See documents' Tileset Plan for the family -> style list.

const STYLE_DIR := "res://data/tilesets/styles/"
const GROUND_SHADER := preload("res://shaders/wc3_ground.gdshader")

@export var id: String = ""
@export var display_name: String = ""
@export var family: String = ""
## Map layout rules for this Figment type - see MapLayout ("rooms",
## "open_field", "canyon").
@export var layout: String = "rooms"
## Looping ambience played on this map (Ambience.LOOPS), "" for none.
@export var ambience_id: String = ""

## Layout shape for this style, so styles sharing a layout kind still play
## differently. Zero (or -1 for chances) keeps the layout kind's default.
@export_group("Layout")
@export var grid_size: int = 0
## Grid sizes (width x depth in cells), one rolled per map; empty keeps a
## grid_size square.
@export var grid_options: Array[Vector2i] = []
## Open fields: outlines, one rolled per map (MapGraph.SHAPES); empty is "rect".
@export var field_shapes: Array[String] = []
## Rooms, canyons, streets: share of rooms linked to an extra neighbour so
## routes loop (-1 = the layout's default).
@export var loop_chance: float = -1.0
## Rooms and canyons: share of rooms (basins) raised a ledge up (-1 = default).
@export var raised_room_chance: float = -1.0
@export var room_count: Vector2i = Vector2i.ZERO
## Lower = long winding chains, higher = bushy with dead ends.
@export var branch_stop_chance: float = -1.0
@export var cell_size: float = 0.0
## Rooms: per-axis footprint range, corridor width, wall height, pillar chance.
@export var room_size: Vector2 = Vector2.ZERO
@export var corridor_width: float = 0.0
@export var wall_height: float = 0.0
@export var pillar_chance: float = -1.0
## Rooms: rough rock outcrops along the walls (mines, caves).
@export var cave_walls: bool = false
## Open fields: mounds per cell and their size.
@export var mounds_per_cell: Vector2i = Vector2i(-1, -1)
@export var mound_scale: float = 1.0
## Open fields and canyons: broad walkable hills per cell (-1 = the
## layout's default) and their size.
@export var hills_per_cell: Vector2i = Vector2i(-1, -1)
@export var hill_scale: float = 1.0
## Canyons: pass width and cliff height multipliers.
@export var pass_width_scale: float = 1.0
@export var cliff_height_scale: float = 1.0
## Open fields: deep rivers (crossed at fords) and shallow streams (WaterBuilder).
@export var rivers: int = 0
@export var streams: int = 0

@export_group("Sea and marsh")
## Open fields: the whole field lies under shallow sea; hills stand out of it
## as islands (hills_per_cell, hill_scale) and every side opens onto deep water.
@export var flooded: bool = false
## Open fields: how many outer sides are a strip of shallow sea opening onto
## deep water (Beach, Shore), and how far the strip reaches in, in cells.
@export_range(0, 2) var sea_sides: int = 0
@export var sea_band: float = 0.55
## Movement in sea shallows; rivers, streams and pools use WaterBuilder.WADE_SLOW.
@export var sea_wade_slow: float = 0.88
## Open fields: shallow pools per cell and their radius (Bayou, tide pools).
@export var pools_per_cell: Vector2i = Vector2i.ZERO
@export var pool_radius: Vector2 = Vector2(3.0, 6.0)
## Rooms: share of ordinary rooms flooded ankle-deep (Underground Sea).
@export_range(0.0, 1.0) var flooded_room_chance: float = 0.0
## Open fields: a line of trees inside the boundary (always on for forests).
@export var tree_line: bool = false
## Open fields: the field is a mesa top whose edge drops `highland_drop`
## metres to a valley (Plateau), instead of being ringed by ridges.
@export var highland: bool = false
@export var highland_drop: float = 70.0
## Water colours for every river, pool and sea on the map (alpha 0 keeps the
## shader's own).
@export var shallow_water_color: Color = Color(0, 0, 0, 0)
@export var deep_water_color: Color = Color(0, 0, 0, 0)

## Streets (City): street width, the chance a junction is a wider plaza.
@export var street_width: float = 0.0
@export_range(0.0, 1.0) var plaza_chance: float = -1.0
## Width of the main street from the start to the Vault; 0 = the same as the rest.
@export var avenue_width: float = 0.0

@export_group("City")
## Facades lining every street edge (front = +X), and grander ones that
## plazas and the boss courtyard prefer.
@export var buildings: Array[PackedScene] = []
## Open fields stand each of theirs once, before the rest (shipwrecks).
@export var landmarks: Array[PackedScene] = []
## Fountains, statues and stalls in plazas; lamps along the streets.
@export var plaza_props: Array[PackedScene] = []
@export var street_lights: Array[PackedScene] = []
## Vehicles standing along the kerb (long axis = X).
@export var parked: Array[PackedScene] = []
## The building closing the boss courtyard, facing the way in.
@export var vault_landmark: PackedScene
## Towers standing in the empty blocks and round the map, out of reach.
@export var skyline: Array[PackedScene] = []
## An elevated railway over the avenue: a 10 m span along X, a platform over
## each crossing, and a railcar standing on the line. None without a span.
@export var viaduct_span: PackedScene
@export var viaduct_station: PackedScene
@export var viaduct_car: PackedScene
@export var building_scale: float = 1.0
## Trees in railed beds (long axis = X) along the avenue's kerbs, and in the middle
## of any square centre with `tree_spot` metadata (the height the tree stands at).
@export var tree_bed: PackedScene
@export var street_trees: Array[PackedScene] = []
## The Park: a promenade, side walks, railings and a street round an open field
## (ParkBuilder); its square_centres stand at the walks' ends.
@export var park_walks: bool = false
## What stands in the middle of a square, instead of a plaza prop.
@export var square_centres: Array[PackedScene] = []
## Strung over side streets between the houses (10 m along X, stretched to fit).
@export var street_span: PackedScene
## Facing of the climb on the way to the Vault (default bare plate).
@export var climb_face: BaseMaterial3D
## Trainyard: a track down every street, three down the avenue (StreetBuilder.LANES).
@export var rails: bool = false
## Wagons standing on the avenue's outer tracks (long axis = X); the first is the engine.
@export var wagons: Array[PackedScene] = []
## The end of a line (it comes from -X), a signal gantry over the avenue's tracks (which run along X).
@export var rail_buffer: PackedScene
@export var rail_gantry: PackedScene
## The boss courtyard's turntable (bridge along X), and the tracks from it to the
## roundhouse that is the vault_landmark (stalls towards -Z).
@export var turntable: PackedScene
@export var turntable_fan: PackedScene
## Steam vents (SteamVent) scattered along street edges.
@export var steam_vents: int = 0
## Harbor: one outer row is a quay, open to the sea on its far side.
@export var waterfront: bool = false
@export var quay_width: float = 18.0
## A length of quay wall (StreetBuilder.QUAY_FACE metres, water side = +Z).
@export var quay_face: PackedScene
## A portal crane astride its rails (jib toward +Z), some over every quay street.
@export var quay_crane: PackedScene
## Ships lying along the quay (long axis = X), tried in order from the biggest.
@export var moored: Array[PackedScene] = []
## A lighthouse out on the water.
@export var sea_landmark: PackedScene
## Open fields: line the edge with buildings instead of ridges (Park).
@export var building_boundary: bool = false

@export_group("Journey")
## Organic open fields and canyons (JourneyBuilder): what stands behind the
## boss, the posts marking the way there every route_step metres (on both sides
## with route_pair), the span strung between them at route_height, and what the
## player passes, first to last.
@export var boss_landmark: PackedScene
@export var route_post: PackedScene
@export var route_span: PackedScene
@export var route_height: float = 0.0
@export var route_step: float = 12.0
@export var route_pair: bool = false
@export var route_stops: Array[PackedScene] = []

@export_group("Interior")
## Built rooms (InteriorBuilder, RoomDresser): what fills the back wall of the
## boss's room, and scenes standing against a wall, taken in turn so neighbouring
## rooms differ. way_strip lies along the floor to the Vault, in caverns too.
@export var vault_piece: PackedScene
@export var room_sets: Array[PackedScene] = []
@export var way_strip: PackedScene

@export_group("Ground")
@export var floor_albedo: Texture2D
@export var floor_normal: Texture2D
@export var floor_orm: Texture2D
@export var floor_wide: bool = true          # 2048 sheet with 16 variants; false = 1024 transition sheet
## A baked floor kit sheet (tools/floor_kit): one seamless texture covering
## floor_sheet_metres, instead of a WC3 atlas. floor_wide is ignored then.
@export var floor_seamless: bool = false
@export var floor_sheet_metres: float = 8.0
## Broad light/dark drifts across the ground, hiding where a sheet repeats.
@export_range(0.0, 1.0) var ground_drift: float = 0.0
## Height map for a seamless floor sheet (1 = stone top), for parallax.
@export var floor_height: Texture2D
@export var patch_albedo: Texture2D          # optional second ground blended in as patches
@export var patch_normal: Texture2D
@export var patch_orm: Texture2D
@export var patch_wide: bool = true
## A baked kit patch sheet (seamless, patch_sheet_metres square); its edges
## follow the floor's height map.
@export var patch_seamless: bool = false
@export var patch_sheet_metres: float = 4.0
@export_range(0.0, 1.0) var patch_amount: float = 0.0
## Glow mask for the patch sheet (e.g. molten cracks), lit at patch_emission_energy.
@export var patch_emission: Texture2D
@export var patch_emission_color: Color = Color(1.0, 0.35, 0.06)
@export var patch_emission_energy: float = 0.0
@export var floor_tint: Color = Color.WHITE

## Streets: a carriageway laid down the middle of every street (seamless
## sheet), leaving the floor as pavement; none without a road_albedo.
@export var road_albedo: Texture2D
@export var road_normal: Texture2D
@export var road_orm: Texture2D
@export var road_sheet_metres: float = 2.0
@export var road_tint: Color = Color.WHITE

@export_group("Floor kit")
## Dressed-stone blocks along the foot of every wall and pillar, and a lip on
## raised floors (FloorKitBuilder). 0 height = none.
@export var skirting_height: float = 0.0
@export var trim_albedo: Texture2D
@export var trim_normal: Texture2D
@export var trim_orm: Texture2D
## Folder of baked floor decals (grime_N_albedo, crack_N_albedo/normal,
## rune_albedo/normal/emission); "" for none.
@export var decal_dir: String = ""
@export var decals_per_room: Vector2i = Vector2i(5, 9)
## Share of ordinary rooms with an engraved rune ring in the middle.
@export_range(0.0, 1.0) var rune_chance: float = 0.0
## How deep (metres) joints read through parallax on seamless sheets with a
## height map; 0 = flat.
@export var parallax_depth: float = 0.0
## Close-up grit normal over floors and walls, faded out past a few metres.
@export var detail_normal: Texture2D
@export_range(0.0, 1.0) var detail_strength: float = 0.0
## Stone corner piers in each room and a cornice course along the wall tops.
@export var wall_dressing: bool = false

@export_group("Walls")
@export var wall_albedo: Texture2D
@export var wall_normal: Texture2D
@export var wall_orm: Texture2D
@export var wall_wide: bool = true
## A baked masonry sheet (tools/floor_kit) covering wall_sheet_metres square.
@export var wall_seamless: bool = false
@export var wall_sheet_metres: float = 4.0
@export var wall_height_map: Texture2D
@export var wall_tint: Color = Color.WHITE
## Grime darkening toward each wall's base, top and ends (0 = none).
@export_range(0.0, 1.0) var wall_edge_darken: float = 0.0

@export_group("Pits")
## Clustered holes in the ground and wall shader (Pale family), and how far
## the ground sheets are pulled toward grey before tinting.
@export_range(0.0, 1.0) var floor_pit_amount: float = 0.0
@export_range(0.0, 1.0) var wall_pit_amount: float = 0.0
@export var pit_scale: float = 0.6
@export var pit_color: Color = Color(0.09, 0.06, 0.055)
@export_range(0.0, 1.0) var ground_desaturate: float = 0.0

@export_group("Doodads")
@export var archways: Array[PackedScene] = []  # one per doorway, fitted to its width
@export var wall_props: Array[PackedScene] = []
@export var floor_props: Array[PackedScene] = []
## Caverns: stand the wall props along the rock too (rooms always use them).
@export var line_cavern_walls: bool = false
@export var clusters: Array[PackedScene] = []  # rocks/plants in corners and along edges
@export var wall_lights: Array[PackedScene] = []
## Reeds and lilypads along rivers and streams.
@export var water_props: Array[PackedScene] = []
@export var wall_props_per_room: Vector2i = Vector2i(2, 4)
@export var floor_props_per_room: Vector2i = Vector2i(0, 2)
@export var clusters_per_room: Vector2i = Vector2i(2, 4)
@export var lights_per_room: int = 2
## Multiplies the open layouts' loose scatter per cell (a forest wants more).
@export var scatter_scale: float = 1.0
## Colours for the grove flora doodads (trees, grass, bushes...) on this map;
## null keeps their baked colours. See TreeTint.
@export var flora_palette: TreePalette

@export_group("Atmosphere")
@export var background_color: Color = Color(0.05, 0.05, 0.06)
@export var ambient_color: Color = Color(0.4, 0.4, 0.45)
@export var ambient_energy: float = 0.4
@export var sun_energy: float = 0.0           # 0 = no directional light (indoor)
@export var sun_color: Color = Color.WHITE
@export var fog_color: Color = Color(0.1, 0.1, 0.1)
@export var fog_density: float = 0.0
## Forward+ extras; -1 takes the family default from FAMILY_RENDER.
@export var ssao_intensity: float = -1.0
@export var glow_intensity: float = -1.0
## Linear brightness a pixel needs before it glows; sunlit outdoor ground runs
## well above 1, so outdoor families set this higher than lit-by-torch dungeons.
@export var glow_threshold: float = -1.0
@export var volumetric_density: float = -1.0
@export var exposure: float = -1.0
@export var light_color: Color = Color(1.0, 0.7, 0.4)  # wall lights
@export var light_energy: float = 2.0
@export var light_range: float = 8.0
@export var room_light_energy: float = 0.0    # soft fill light above each room centre
## Time of day the clock is held at (0..1, 0.5 noon); -1 runs the normal day.
@export var fixed_time: float = -1.0

static func load_style(style_id: String) -> MapTileset:
	if style_id.is_empty() or not ResourceLoader.exists(STYLE_DIR + style_id + ".tres"):
		return null
	var style := load(STYLE_DIR + style_id + ".tres") as MapTileset
	if OS.is_debug_build() and style and STYLE_INFO.has(style_id) and STYLE_INFO[style_id] != [style.display_name, style.family]:
		push_warning("MapTileset.STYLE_INFO is out of date for %s" % style_id)
	return style

static var _ids := PackedStringArray()

static func all_ids() -> PackedStringArray:
	if not _ids.is_empty():
		return _ids
	var ids := PackedStringArray()
	for f in DirAccess.get_files_at(STYLE_DIR):
		if f.ends_with(".tres"):
			ids.append(f.get_basename())
		elif f.ends_with(".tres.remap"):
			ids.append(f.trim_suffix(".remap").get_basename())
	ids.sort()
	_ids = ids
	return ids

## Families in display order (Figment Tree, progress grid).
const FAMILIES: Array[String] = ["dungeon", "deep", "desert", "wilds", "forest", "wetland", "snow", "coast", "city", "pale"]

## Name and family per style, so menus, tooltips and Figment drops don't
## load a whole style (every texture and building scene it references).
## load_style() warns in debug builds when a style drifts from this.
const STYLE_INFO := {
	"city_downtown": ["Downtown", "city"],
	"city_harbor": ["Harbor", "city"],
	"city_park": ["Park", "city"],
	"city_residence": ["Residence", "city"],
	"city_trainyard": ["Trainyard", "city"],
	"coast_beach": ["Beach", "coast"],
	"coast_ocean": ["Ocean", "coast"],
	"coast_shore": ["Shore", "coast"],
	"coast_tropical_island": ["Tropical Island", "coast"],
	"coast_volcanic_island": ["Volcanic Island", "coast"],
	"deep_caves": ["Caves", "deep"],
	"deep_underground_sea": ["Underground Sea", "deep"],
	"desert_badlands": ["Badlands", "desert"],
	"desert_dunes": ["Dunes", "desert"],
	"desert_mesa": ["Mesa", "desert"],
	"desert_plateau": ["Plateau", "desert"],
	"dungeon_cellblock": ["Cellblock", "dungeon"],
	"dungeon_foundry_pit": ["Foundry Pit", "dungeon"],
	"dungeon_mine": ["Mine", "deep"],
	"dungeon_undercroft": ["Undercroft", "dungeon"],
	"forest_aspen": ["Aspen Grove", "forest"],
	"forest_hills": ["Hills", "forest"],
	"forest_plains": ["Plains", "forest"],
	"forest_river_valley": ["River Valley", "forest"],
	"pale_bone_flats": ["Bone Flats", "pale"],
	"pale_hollow_reach": ["Hollow Reach", "pale"],
	"pale_unbuilt": ["The Unbuilt", "pale"],
	"snow_frostwood": ["Frostwood", "snow"],
	"snow_frozen_crypt": ["Frozen Crypt", "snow"],
	"snow_glacier_pass": ["Glacier Pass", "snow"],
	"snow_taiga": ["Taiga", "snow"],
	"snow_tundra": ["Tundra", "snow"],
	"wetland_bayou": ["Bayou", "wetland"],
	"wetland_jungle": ["Jungle", "wetland"],
	"wilds_savannah": ["Savannah", "wilds"],
	"wilds_scrubland": ["Scrubland", "wilds"],
}

## Styles missing from STYLE_INFO fall back to loading the resource once.
static var _info_cache: Dictionary = {}

static func _info(style_id: String) -> Array:
	if STYLE_INFO.has(style_id):
		return STYLE_INFO[style_id]
	if not _info_cache.has(style_id):
		var style := load_style(style_id)
		_info_cache[style_id] = [style.display_name, style.family] if style else ["", ""]
	return _info_cache[style_id]

static func display_name_of(style_id: String) -> String:
	return _info(style_id)[0]

static func family_of(style_id: String) -> String:
	return _info(style_id)[1]

## Families no new Figment rolls and no menu lists. Their styles still load,
## so a Figment of one that a player already owns still opens.
const OFF_FAMILIES: Array[String] = ["pale"]

static var _spawn_ids := PackedStringArray()

static func spawn_ids() -> PackedStringArray:
	if _spawn_ids.is_empty():
		for style_id in all_ids():
			if not family_of(style_id) in OFF_FAMILIES:
				_spawn_ids.append(style_id)
	return _spawn_ids

static func random_id() -> String:
	var ids := spawn_ids()
	return ids[randi() % ids.size()] if not ids.is_empty() else ""

func make_floor_material() -> ShaderMaterial:
	var mat := _ground_material(floor_albedo, floor_normal, floor_orm, floor_wide, floor_tint)
	if floor_seamless:
		_set_seamless(mat, floor_sheet_metres, floor_height)
	mat.set_shader_parameter("drift_amount", ground_drift)
	if patch_albedo and patch_amount > 0.0:
		mat.set_shader_parameter("albedo_b", patch_albedo)
		mat.set_shader_parameter("normal_b", patch_normal)
		mat.set_shader_parameter("orm_b", patch_orm)
		mat.set_shader_parameter("wide_b", patch_wide)
		mat.set_shader_parameter("b_amount", patch_amount)
		if patch_seamless:
			mat.set_shader_parameter("seamless_b", true)
			mat.set_shader_parameter("sheet_metres_b", patch_sheet_metres)
		if patch_emission and patch_emission_energy > 0.0:
			mat.set_shader_parameter("emission_b", patch_emission)
			mat.set_shader_parameter("emission_b_color", patch_emission_color)
			mat.set_shader_parameter("emission_b_energy", patch_emission_energy)
	_apply_pits(mat, floor_pit_amount)
	return mat

## The carriageway's material, or null for a style without one.
func make_road_material() -> ShaderMaterial:
	if road_albedo == null:
		return null
	var mat := _ground_material(road_albedo, road_normal, road_orm, false, road_tint)
	_set_seamless(mat, road_sheet_metres, null)
	mat.set_shader_parameter("drift_amount", ground_drift)
	return mat

func make_wall_material() -> ShaderMaterial:
	var mat := _ground_material(wall_albedo, wall_normal, wall_orm, wall_wide, wall_tint)
	mat.set_shader_parameter("wall_mode", true)
	mat.set_shader_parameter("edge_darken", wall_edge_darken)
	if wall_seamless:
		_set_seamless(mat, wall_sheet_metres, wall_height_map)
		mat.set_shader_parameter("drift_amount", ground_drift)
	_apply_pits(mat, wall_pit_amount)
	return mat

func _set_seamless(mat: ShaderMaterial, metres: float, height: Texture2D) -> void:
	mat.set_shader_parameter("seamless_a", true)
	mat.set_shader_parameter("sheet_metres", metres)
	if height:
		mat.set_shader_parameter("height_a", height)
		mat.set_shader_parameter("parallax_depth", parallax_depth)

func _apply_pits(mat: ShaderMaterial, amount: float) -> void:
	mat.set_shader_parameter("desaturate", ground_desaturate)
	if amount > 0.0:
		mat.set_shader_parameter("pit_amount", amount)
		mat.set_shader_parameter("pit_scale", pit_scale)
		mat.set_shader_parameter("pit_color", pit_color)

func _ground_material(albedo: Texture2D, normal: Texture2D, orm: Texture2D, wide: bool, tint: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GROUND_SHADER
	mat.set_shader_parameter("albedo_a", albedo)
	mat.set_shader_parameter("normal_a", normal)
	mat.set_shader_parameter("orm_a", orm)
	mat.set_shader_parameter("wide_a", wide)
	mat.set_shader_parameter("tint", tint)
	if detail_normal and detail_strength > 0.0:
		mat.set_shader_parameter("detail_normal", detail_normal)
		mat.set_shader_parameter("detail_strength", detail_strength)
	return mat

const FAMILY_RENDER := {
	"forest": {"ssao": 1.2, "glow": 0.35, "glow_threshold": 1.6, "volumetric": 0.008},
	"desert": {"ssao": 0.8, "glow": 0.3, "glow_threshold": 1.8, "volumetric": 0.005},
	"snow": {"ssao": 1.0, "glow": 0.35, "glow_threshold": 1.8, "volumetric": 0.01, "exposure": 1.06},
	"city": {"ssao": 1.6, "glow": 0.5, "glow_threshold": 1.4, "volumetric": 0.007},
	"dungeon": {"ssao": 1.8, "glow": 0.6, "glow_threshold": 1.0, "volumetric": 0.03},
	"pale": {"ssao": 1.2, "glow": 0.45, "glow_threshold": 1.4, "volumetric": 0.01},
	"coast": {"ssao": 0.9, "glow": 0.35, "glow_threshold": 1.8, "volumetric": 0.006},
	"wilds": {"ssao": 1.0, "glow": 0.3, "glow_threshold": 1.8, "volumetric": 0.006},
	"wetland": {"ssao": 1.3, "glow": 0.4, "glow_threshold": 1.5, "volumetric": 0.016},
	"deep": {"ssao": 1.8, "glow": 0.65, "glow_threshold": 1.0, "volumetric": 0.035},
}

## Families under a roof (no sun, no sky).
const INDOOR_FAMILIES := ["dungeon", "deep"]

func _render(key: String, override: float) -> float:
	if override >= 0.0:
		return override
	return float(FAMILY_RENDER.get(family, FAMILY_RENDER["forest"]).get(key, 1.0 if key == "exposure" else 0.0))

func make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = background_color
	var sky := SkyBuilder.for_style(family, fog_color, background_color)
	if sky:
		SkyBuilder.apply(env, sky)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	if fog_density > 0.0:
		env.fog_light_color = fog_color
		MapFog.apply(env, fog_density)
	env.tonemap_exposure = _render("exposure", exposure)
	var ssao := _render("ssao", ssao_intensity)
	if ssao > 0.0:
		env.ssao_enabled = true
		env.ssao_intensity = ssao
		env.ssao_radius = 1.2
		env.ssao_power = 1.5
		env.ssao_detail = 0.5
	var glow := _render("glow", glow_intensity)
	if glow > 0.0:
		env.glow_enabled = true
		env.glow_intensity = glow
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = _render("glow_threshold", glow_threshold)
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		for level in 7:
			env.set_glow_level(level, 1.0 if level in [1, 2, 3] else 0.0)
	var volumetric := _render("volumetric", volumetric_density)
	if volumetric > 0.0:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = volumetric
		env.volumetric_fog_albedo = fog_color.lerp(Color.WHITE, 0.5)
		var indoor := family in INDOOR_FAMILIES
		# Indoors it is lit by the lights only, so torches get halos instead of
		# the room greying out; outdoors a little ambient keeps a daylight haze
		# and the sun throws shafts through it. The sky stays clear of it.
		env.volumetric_fog_ambient_inject = 0.0 if indoor else 0.25
		env.volumetric_fog_anisotropy = 0.3 if indoor else 0.55
		env.volumetric_fog_length = 48.0 if indoor else 72.0
		env.volumetric_fog_sky_affect = 0.0
	return env
