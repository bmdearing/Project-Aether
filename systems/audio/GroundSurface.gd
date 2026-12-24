class_name GroundSurface
## What the ground is made of at a spot, as a surface name (SURFACES) that picks
## the footstep sound (Footsteps). In order:
##   water you are standing in;
##   what the thing underfoot says it is: a "surface" meta or a "surface_<name>"
##   group on the body or anything above it, or its model's file name;
##   the Campaign world's roads, paving, snow and ground layer;
##   a generated map's floor and patch sheets (STYLES);
##   stone.

const SURFACES: Array[StringName] = [&"stone", &"gravel", &"dirt", &"grass", &"leaves", &"sand", &"snow", &"ice", &"mud", &"wood", &"metal", &"water"]

## Per map style: [floor sheet, patch sheet]. A new style needs a row.
const STYLES := {
	"city_downtown": [&"stone", &"gravel"],
	"city_harbor": [&"stone", &"mud"],
	"city_park": [&"grass", &"dirt"],
	"city_residence": [&"stone", &"dirt"],
	"city_trainyard": [&"dirt", &"gravel"],
	"coast_beach": [&"sand", &"grass"],
	"coast_ocean": [&"sand", &"gravel"],
	"coast_shore": [&"sand", &"gravel"],
	"coast_tropical_island": [&"sand", &"grass"],
	"coast_volcanic_island": [&"gravel", &"stone"],
	"deep_caves": [&"dirt", &"gravel"],
	"deep_underground_sea": [&"sand", &"gravel"],
	"desert_badlands": [&"dirt", &"gravel"],
	"desert_dunes": [&"sand", &"sand"],
	"desert_mesa": [&"sand", &"stone"],
	"desert_plateau": [&"grass", &"dirt"],
	"dungeon_cellblock": [&"stone", &"gravel"],
	"dungeon_foundry_pit": [&"stone", &"stone"],
	"dungeon_mine": [&"dirt", &"gravel"],
	"dungeon_undercroft": [&"stone", &"stone"],
	"forest_aspen": [&"leaves", &"dirt"],
	"forest_hills": [&"grass", &"dirt"],
	"forest_plains": [&"grass", &"dirt"],
	"forest_river_valley": [&"grass", &"dirt"],
	"pale_bone_flats": [&"stone", &"sand"],
	"pale_hollow_reach": [&"sand", &"gravel"],
	"pale_unbuilt": [&"stone", &"sand"],
	"snow_frostwood": [&"snow", &"dirt"],
	"snow_frozen_crypt": [&"stone", &"snow"],
	"snow_glacier_pass": [&"snow", &"ice"],
	"snow_taiga": [&"snow", &"dirt"],
	"snow_tundra": [&"snow", &"dirt"],
	"wetland_bayou": [&"mud", &"grass"],
	"wetland_jungle": [&"grass", &"mud"],
	"wilds_savannah": [&"grass", &"dirt"],
	"wilds_scrubland": [&"dirt", &"dirt"],
}

## Words in a model's file name that give away what you're standing on.
const MODEL_WORDS := {
	&"wood": ["pier", "barge", "crate", "barrel", "lumber", "timber", "plank", "wood", "wagon", "boat", "bench", "table", "stump"],
	&"metal": ["gantry", "crane", "steamer", "rail_", "rails", "train", "boiler", "pipe", "girder", "scrap", "tank"],
}

## Steeper than this (floor normal y) the ground is the rock under it.
const ROCK_NORMAL_Y := 0.72
## surface.bin's snow channel, where the ground shader has mostly turned white.
const SNOW_FROM := 0.45
const PATCH_SIZE := 9.0         ## wc3_ground.gdshader's b_patch_size
const HASH_K := Vector2(123.34, 456.21)
const PROBE_UP := 0.4
const PROBE_DOWN := 0.9

## The surface under a standing body, its feet at global_position.
static func under(body: CharacterBody3D) -> StringName:
	var at := body.global_position
	if in_water(at):
		return &"water"
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * PROBE_UP, at + Vector3.DOWN * PROBE_DOWN, body.collision_mask, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	var normal: Vector3 = hit["normal"] if not hit.is_empty() else Vector3.UP
	var collider: Node = hit["collider"] as Node if not hit.is_empty() else null
	var named := of_node(collider)
	if named != &"":
		return named
	var tree := body.get_tree()
	var world := tree.get_first_node_in_group(&"campaign_world") as CampaignWorld
	if world and world.world:
		# Anything but the land itself (caves, houses, rocks) is stone unless it said otherwise.
		if collider and collider != world.collision or normal.y < ROCK_NORMAL_Y:
			return &"stone"
		return of_land(world.world, at + Vector3(world.offset.x, 0.0, world.offset.y))
	var map := tree.get_first_node_in_group(&"generated_map") as GeneratedMap
	if map and map.tileset:
		if normal.y < ROCK_NORMAL_Y or collider and (collider.is_in_group(LedgeClimb.NO_CLIMB) or _is_doodad(collider, map)):
			return &"stone"
		return of_floor(map.tileset, at)
	return &"stone"

static func in_water(at: Vector3) -> bool:
	if is_instance_valid(WaterBuilder.open_world):
		return not is_nan(WaterBuilder.open_world.call(&"surface_at", at))
	var water := WaterBuilder.current
	return water != null and is_instance_valid(water._map) and not is_nan(water.surface_at(at))

## What a node or anything it belongs to says it's made of, or "".
static func of_node(node: Node) -> StringName:
	while node:
		if node.has_meta(&"surface"):
			return node.get_meta(&"surface")
		for s in SURFACES:
			if node.is_in_group("surface_" + s):
				return s
		if not node.scene_file_path.is_empty():
			var file := node.scene_file_path.get_file().to_lower()
			for s: StringName in MODEL_WORDS:
				for word: String in MODEL_WORDS[s]:
					if file.contains(word):
						return s
		node = node.get_parent()
	return &""

## The Campaign world's land at a world position in metres.
static func of_land(world: WorldData, p: Vector3) -> StringName:
	var town := world.town_at(p.x, p.z)
	if town:
		var w := world.width * world.mpp
		var at := Vector2(wrapf(p.x - town.origin.x, -w * 0.5, w * 0.5), p.z - town.origin.y)
		if town.paved(at.x, at.y) > 0.0:
			# The Rustyard is trodden clinker between walks of iron plate.
			if town.kind(at.x, at.y) == "rustyard":
				return &"gravel" if town.on_carriageway(at.x, at.y) else &"metal"
			if town.kind(at.x, at.y) in ["field", "track"]:
				return &"dirt"
			return &"stone"
	if WorldRoadNet.get_net(world).distance_at(p.x, p.z) < WorldRoadNet.HALF_WIDTH:
		return &"dirt"
	var px := world.to_pixel(p)
	if world.surface.get_pixel(posmod(int(px.x), world.width), clampi(int(px.y), 0, world.height - 1)).g > SNOW_FROM:
		return &"snow"
	return STYLES.get(world.style_at(p), [&"dirt"])[0]

## A generated map's floor: the patch sheet where the ground shader draws it.
static func of_floor(style: MapTileset, at: Vector3) -> StringName:
	var pair: Array = STYLES.get(style.id, [&"stone", &"stone"])
	if style.patch_albedo == null or style.patch_amount <= 0.0:
		return pair[0]
	return pair[1] if _value_noise(Vector2(at.x, at.z) / PATCH_SIZE) > 1.0 - style.patch_amount else pair[0]

## Part of a placed model rather than the map's own floors and hills.
static func _is_doodad(node: Node, map: Node) -> bool:
	while node and node != map:
		if not node.scene_file_path.is_empty():
			return true
		node = node.get_parent()
	return false

## wc3_ground.gdshader's value_noise() and hash(). Keep in step. The hash is
## mostly rounding, so this copies the graphics card's: 32-bit throughout (Vector2),
## with the cell and the corner's offset multiplied apart, as the compiler does.
static func _value_noise(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	i *= HASH_K
	return lerpf(lerpf(_hash(i), _hash(i + Vector2(HASH_K.x, 0.0)), f.x), lerpf(_hash(i + Vector2(0.0, HASH_K.y)), _hash(i + HASH_K), f.x), f.y)

## `q` is the cell corner already times HASH_K.
static func _hash(q: Vector2) -> float:
	q -= q.floor()
	var d := q.dot(q + Vector2(45.32, 45.32))
	q += Vector2(d, d)
	return fposmod(q.x * q.y, 1.0)
