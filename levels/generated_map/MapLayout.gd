extends RefCounted
class_name MapLayout
## Layout rules for one Figment type, picked by its MapTileset.layout:
##   ROOMS      - Dungeon: rooms of varied size joined by walled corridors,
##                pillared halls, the boss in a large flat arena.
##   OPEN_FIELD - Dunes: one open field, no interior walls, dune mounds,
##                packs scattered over it, terraces stepping up toward the
##                boss on a raised crest.
##   CANYON     - Badlands: open basins joined by narrowed passes between
##                jagged cliffs, some basins raised a ledge up, rock spires
##                for cover, the boss on a mesa.
##   STREETS    - City: junctions and plazas joined by streets, every edge
##                lined with buildings (StreetBuilder), a raised causeway
##                across one street on the way, the boss in a courtyard.
## Each style then reshapes its kind through MapTileset's Layout fields (room
## sizes, how winding the graph is, corridor width, pillars, mounds, cliffs),
## so two styles of one kind don't play the same.
## Every layout still produces a MapGraph (cells + connections) so the Map
## screen, spawning and portals work the same way.

## CAVERN - Caves, Underground Sea, Mine: rounded chambers on winding tunnels
##           (OrganicField), craggy rock walls up to a rough ceiling.
enum Kind { ROOMS, OPEN_FIELD, CANYON, STREETS, CAVERN }

var kind: Kind = Kind.ROOMS
var cell_size: float = GeneratedMap.CELL_SIZE
var grid_size: int = 5
## Grid width and depth in cells; (grid_size, grid_size) unless the style
## rolls one of its grid_options.
var dims: Vector2i = Vector2i.ZERO
## Open fields: the outline (MapGraph.SHAPES).
var shape: String = "rect"
## Rooms, canyons and streets: share of rooms given an extra link to a
## neighbour, so some routes loop back.
var loop_chance: float = 0.15
## Open fields and canyons get an OrganicField outline instead of following
## the cell grid (all but the Park's building boundary).
var organic := false
## Organic open fields with no rivers, streams or sea grow a winding graph
## over part of the grid instead of using every cell.
var carve := false
## The field lies in the sea (MapTileset.flooded) and keeps its rolled shape.
var flooded := false
var room_count: Vector2i = Vector2i(7, 10)
var branch_stop_chance: float = 0.35
## Enemy packs per non-start cell (min, max).
var packs_per_cell: Vector2i = Vector2i(1, 1)
## Loose doodads scattered per cell (open layouts only; rooms use RoomDresser).
var scatter_per_cell: Vector2i = Vector2i(0, 0)

## Rooms only.
var room_size: Vector2 = GeneratedMap.ROOM_SIZE
var boss_room_size: float = GeneratedMap.BOSS_ROOM_SIZE
var corridor_width: float = GeneratedMap.CORRIDOR_WIDTH
var wall_height: float = GeneratedMap.WALL_HEIGHT
var pillar_chance: float = GeneratedMap.PILLAR_CHANCE
var cave_walls: bool = false
## Share of ordinary rooms (canyon basins) raised onto a plinth (GeneratedMap.RAISED_FLOOR).
var raised_room_chance: float = 0.3
## Open fields and canyons.
var mounds_per_cell: Vector2i = TerrainBuilder.MOUNDS_PER_CELL
var mound_scale: float = 1.0
var hills_per_cell: Vector2i = Vector2i(0, 0)
var hill_scale: float = 1.0
var pass_width_scale: float = 1.0
var cliff_height_scale: float = 1.0
var rivers: int = 0
var streams: int = 0
## Streets only.
var street_width: float = 10.0
var plaza_chance: float = 0.2

## Space kept for the corridor between the biggest room and the boss room.
const MIN_CORRIDOR := 4.0

const KIND_BY_NAME := {"rooms": Kind.ROOMS, "open_field": Kind.OPEN_FIELD, "canyon": Kind.CANYON, "streets": Kind.STREETS, "cavern": Kind.CAVERN}

static func for_tileset(tileset: MapTileset) -> MapLayout:
	var layout_name := tileset.layout if tileset else "rooms"
	var l := create(KIND_BY_NAME.get(layout_name, Kind.ROOMS))
	if tileset:
		l._apply_style(tileset)
	return l

func _apply_style(t: MapTileset) -> void:
	if t.scatter_scale != 1.0:
		scatter_per_cell = Vector2i(roundi(scatter_per_cell.x * t.scatter_scale), roundi(scatter_per_cell.y * t.scatter_scale))
	if t.grid_size > 0:
		grid_size = t.grid_size
	if not t.grid_options.is_empty():
		dims = t.grid_options.pick_random()
	if not t.field_shapes.is_empty():
		shape = t.field_shapes.pick_random()
	if t.loop_chance >= 0.0:
		loop_chance = t.loop_chance
	if t.raised_room_chance >= 0.0:
		raised_room_chance = t.raised_room_chance
	organic = kind == Kind.CANYON or kind == Kind.CAVERN or (kind == Kind.OPEN_FIELD and not t.building_boundary)
	carve = organic and kind == Kind.OPEN_FIELD and t.rivers + t.streams == 0 and t.sea_sides == 0 and not t.flooded
	flooded = t.flooded
	if t.room_count.x > 0:
		room_count = t.room_count
	if t.branch_stop_chance >= 0.0:
		branch_stop_chance = t.branch_stop_chance
	if t.cell_size > 0.0:
		cell_size = t.cell_size
	if t.room_size.x > 0.0:
		room_size = t.room_size
	if t.corridor_width > 0.0:
		corridor_width = t.corridor_width
	if t.wall_height > 0.0:
		wall_height = t.wall_height
	if t.pillar_chance >= 0.0:
		pillar_chance = t.pillar_chance
	cave_walls = t.cave_walls
	if t.mounds_per_cell.x >= 0:
		mounds_per_cell = t.mounds_per_cell
	mound_scale = t.mound_scale
	if t.hills_per_cell.x >= 0:
		hills_per_cell = t.hills_per_cell
	hill_scale = t.hill_scale
	pass_width_scale = t.pass_width_scale
	cliff_height_scale = t.cliff_height_scale
	rivers = t.rivers
	streams = t.streams
	if t.street_width > 0.0:
		street_width = t.street_width
	if t.plaza_chance >= 0.0:
		plaza_chance = t.plaza_chance
	_vary()
	if kind == Kind.ROOMS:
		# The boss room outgrows the style's biggest room; cells stay wide
		# enough for a corridor between the two.
		boss_room_size = clampf(room_size.y + 5.0, 20.0, 32.0)
		cell_size = maxf(cell_size, (boss_room_size + room_size.y) / 2.0 + MIN_CORRIDOR)

static func create(layout_kind: Kind) -> MapLayout:
	var l := MapLayout.new()
	l.kind = layout_kind
	match layout_kind:
		Kind.OPEN_FIELD:
			l.cell_size = 28.0
			l.grid_size = 4
			l.packs_per_cell = Vector2i(1, 2)
			l.scatter_per_cell = Vector2i(4, 7)
			l.hills_per_cell = Vector2i(0, 2)
		Kind.CAVERN:
			l.cell_size = 30.0
			l.grid_size = 5
			l.room_count = Vector2i(8, 11)
			l.raised_room_chance = 0.25
			l.branch_stop_chance = 0.3
			l.loop_chance = 0.2
			l.packs_per_cell = Vector2i(1, 2)
			l.scatter_per_cell = Vector2i(2, 4)
			l.organic = true
		Kind.CANYON:
			l.cell_size = 26.0
			l.grid_size = 5
			l.room_count = Vector2i(6, 8)
			l.raised_room_chance = 0.35
			l.branch_stop_chance = 0.5
			l.loop_chance = 0.2
			l.packs_per_cell = Vector2i(1, 2)
			l.scatter_per_cell = Vector2i(3, 5)
			l.hills_per_cell = Vector2i(0, 1)
		Kind.STREETS:
			l.cell_size = 30.0
			l.grid_size = 5
			l.room_count = Vector2i(9, 13)
			l.branch_stop_chance = 0.3
			l.loop_chance = 0.2
			l.packs_per_cell = Vector2i(1, 2)
	return l

func grid_dims() -> Vector2i:
	return dims if dims.x > 0 and dims.y > 0 else Vector2i(grid_size, grid_size)

func generate_graph() -> MapGraph:
	if kind == Kind.OPEN_FIELD and carve:
		var cells := grid_dims().x * grid_dims().y
		return MapGraph.generate(-1, grid_dims(), Vector2i(roundi(cells * 0.68), roundi(cells * 0.85)), 0.3, 0.35, true)
	if kind == Kind.OPEN_FIELD:
		# Rivers, streams and shores need full rows and columns.
		return MapGraph.generate_field(grid_dims(), shape if not organic or flooded else "rect")
	# Bigger grids get a few more rooms so the walk still spreads over them.
	var d := grid_dims()
	var extra := maxi(0, d.x * d.y - 25) / 5
	return MapGraph.generate(-1, d, room_count + Vector2i(extra, extra), branch_stop_chance, loop_chance)

## Per-map spread on the style's knobs (seeded with the map), so two maps of
## one style differ in how looped, branchy, hilly and cluttered they are.
## Sizes that geometry depends on (cells, rooms, walls) stay as authored.
const VARY := 0.3

func _vary() -> void:
	if randf() < 0.5 and dims != Vector2i.ZERO:
		dims = Vector2i(dims.y, dims.x)
	loop_chance = clampf(loop_chance * _spread(), 0.0, 0.6)
	branch_stop_chance = clampf(branch_stop_chance * _spread(), 0.1, 0.7)
	raised_room_chance = clampf(raised_room_chance * _spread(), 0.0, 0.7)
	plaza_chance = clampf(plaza_chance * _spread(), 0.0, 0.6)
	pass_width_scale = clampf(pass_width_scale * lerpf(0.88, 1.12, randf()), 0.7, 1.6)
	mound_scale *= lerpf(0.85, 1.15, randf())
	hill_scale *= lerpf(0.85, 1.2, randf())
	if mounds_per_cell.y > 0:
		mounds_per_cell = Vector2i(maxi(0, mounds_per_cell.x + randi_range(-1, 1)), maxi(1, mounds_per_cell.y + randi_range(-1, 1)))
	if hills_per_cell.y > 0:
		hills_per_cell = Vector2i(maxi(0, hills_per_cell.x + randi_range(-1, 0)), maxi(1, hills_per_cell.y + randi_range(-1, 1)))
	if scatter_per_cell.y > 0:
		var k := _spread()
		scatter_per_cell = Vector2i(roundi(scatter_per_cell.x * k), maxi(1, roundi(scatter_per_cell.y * k)))
	if room_count.y > room_count.x:
		var shift := randi_range(-1, 1)
		room_count = Vector2i(maxi(4, room_count.x + shift), maxi(5, room_count.y + shift))

static func _spread() -> float:
	return lerpf(1.0 - VARY, 1.0 + VARY, randf())
