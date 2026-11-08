extends Resource
class_name FateBoard
## The Fate Board: effectively unlimited grid space, gated by Aether budget
## rather than tile limits. Tracks placed Slates and delegates chain math
## to ChainCalculator.

signal placement_failed(reason: String)

## Aether budget by level (capacity_for_level()); Player keeps
## aether_capacity in sync on boot and level-up.
const AETHER_BASE := 10
const AETHER_PER_LEVEL := 2

var aether_capacity: int = AETHER_BASE
var aether_used: int = 0

static func capacity_for_level(level: int) -> int:
	return AETHER_BASE + (level - 1) * AETHER_PER_LEVEL

## cell (Vector2i) -> PlacedSlate
var _occupied_cells: Dictionary = {}
## placement_id (String, unique per placed instance) -> PlacedSlateData
var placements: Dictionary = {}
## Never reused: split halves share a slate_id, so a count-based id could collide.
var _next_placement := 0

## The board is a circle of BOARD_RADIUS tiles in a GRID_SIZE square.
const GRID_SIZE := 75
const BOARD_RADIUS := 37
## The Centre Star: always treated as already "placed" for adjacency, so an
## empty board has a legal first placement to build outward from.
const ANCHOR_CELL := Vector2i(37, 37)
## Tiles from the Centre to the N/E/S/W Stars (FateStars).
const STAR_DISTANCE := 20
## Layout 1 was a 150-tile square centred on (75, 75); saves from it move by this.
const LAYOUT_VERSION := 2
const LEGACY_SHIFT := Vector2i(-38, -38)
const _ADJACENT_DIRS := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

## Star index (FateStars) -> the Lens set in it.
var star_lenses: Dictionary = {}

static func in_board(cell: Vector2i) -> bool:
	return Vector2(cell - ANCHOR_CELL).length() <= BOARD_RADIUS + 0.5

class PlacedSlateData:
	var placement_id: String
	var slate: Slate
	var origin: Vector2i
	var rotation_steps: int
	var flipped: bool
	var cells: Array[Vector2i]
	## Bound ability for Slates with requires_spell_designation; "" otherwise.
	var designated_ability_id: String = ""
	## Current cost (base + distance - Lens discounts), repriced on every board change.
	var aether_paid: int = 0

func can_place(slate: Slate, origin: Vector2i, rotation_steps: int, flipped: bool) -> bool:
	return _placement_failure_reason(slate, origin, rotation_steps, flipped) == ""

## check_rules is false when restoring a save: Slates placed before a rule
## existed stay, and the rules apply again to new placements.
func _placement_failure_reason(slate: Slate, origin: Vector2i, rotation_steps: int, flipped: bool, check_rules: bool = true) -> String:
	var cells := _world_cells(slate, origin, rotation_steps, flipped)
	var star_cells := FateStars.cells()
	for c in cells:
		if not in_board(c):
			return "off_board"
		if _occupied_cells.has(c):
			return "cell_occupied"
		if star_cells.has(c):
			return "anchor_cell"
	if check_rules and has_unique_copy(slate):
		return "unique_duplicate"
	if check_rules and used_with(slate, cells) > aether_capacity:
		return "insufficient_aether"
	# Restores skip this: saved order isn't placement order, so a Slate can
	# come back before the neighbour that connects it.
	if check_rules and not _touches_existing(cells):
		return "not_connected"
	if check_rules and not _tag_connected(slate, cells):
		return "tag_not_connected"
	return ""

## Only one copy of each Unique Slate can be placed (rolled copies share the name).
func has_unique_copy(slate: Slate) -> bool:
	if slate.rarity != Constants.SlateRarity.UNIQUE:
		return false
	for id in placements:
		var placed: Slate = (placements[id] as PlacedSlateData).slate
		if placed != slate and placed.rarity == Constants.SlateRarity.UNIQUE and placed.display_name == slate.display_name:
			return true
	return false

## True if any cell of the candidate placement is orthogonally adjacent
## to a reached Star or an already-occupied cell.
func _touches_existing(cells: Array[Vector2i]) -> bool:
	var roots := _reached_star_cells()
	for c in cells:
		for dir in _ADJACENT_DIRS:
			if _occupied_cells.has(c + dir) or roots.has(c + dir):
				return true
	return false

## ---- Stars ---------------------------------------------------------------

## Star indices a chain of Slates from the Centre touches (Centre included).
func reached_stars() -> Array[int]:
	var result: Array[int] = []
	var star_cells := FateStars.cells()
	var seen: Dictionary = _flood_from_centre("")["seen"]
	for i in star_cells.size():
		if seen.has(star_cells[i]):
			result.append(i)
	return result

func _reached_star_cells() -> Dictionary:
	var star_cells := FateStars.cells()
	var result := {}
	for i in reached_stars():
		result[star_cells[i]] = true
	return result

func is_star_reached(star: int) -> bool:
	return reached_stars().has(star)

## Stars with a Lens that a chain reaches: their sites are lit.
func lit_stars() -> Array[int]:
	var result: Array[int] = []
	for s in reached_stars():
		if star_lenses.has(s):
			result.append(s)
	return result

## Sites of every lit Star.
func lit_sites() -> Array[FateStars.Site]:
	var result: Array[FateStars.Site] = []
	for star in lit_stars():
		result.append_array(star_sites(star))
	return result

## The sites a Star's Lens lights, lit or not.
func star_sites(star: int) -> Array[FateStars.Site]:
	var lens: Lens = star_lenses.get(star)
	if lens == null:
		var none: Array[FateStars.Site] = []
		return none
	if lens.radius_mod == "star_gifts":
		return FateStars.gift_sites(self, star, lens)
	if lens.radius_mod == "ability_levels":
		var no_sites: Array[FateStars.Site] = []
		return no_sites
	return FateStars.sites_for(star, lens)

## Lit sites a placed Slate covers.
func claimed_sites() -> Array[FateStars.Site]:
	var result: Array[FateStars.Site] = []
	for s in lit_sites():
		if _occupied_cells.has(s.cell):
			result.append(s)
	return result

## Sets a Lens into a Star. Returns "" on success, otherwise why not.
## check_reached is false when restoring a save.
func set_star_lens(star: int, lens: Lens, check_reached: bool = true) -> String:
	if star < 0 or star >= FateStars.NAMES.size():
		return "no_star"
	if lens.star_only() >= 0 and lens.star_only() != star:
		return "wrong_star"
	if star_lenses.has(star):
		return "star_full"
	if check_reached and not is_star_reached(star):
		return "star_unreached"
	star_lenses[star] = lens
	EventBus.slate_lenses_changed.emit("star_%d" % star)
	GameState.sync_fate_board(self)
	return ""

## Takes a Star's Lens out; returns it (null if empty).
func take_star_lens(star: int) -> Lens:
	var lens: Lens = star_lenses.get(star)
	if lens == null:
		return null
	star_lenses.erase(star)
	EventBus.slate_lenses_changed.emit("star_%d" % star)
	GameState.sync_fate_board(self)
	return lens

## bypass_budget: used when restoring a save, so placements never drop
## because capacity is synced in a different order or a rule was added.
func place_slate(slate: Slate, origin: Vector2i, rotation_steps: int = 0, flipped: bool = false, designated_ability_id: String = "", bypass_budget: bool = false) -> String:
	var reason := _placement_failure_reason(slate, origin, rotation_steps, flipped, not bypass_budget)
	if reason != "":
		placement_failed.emit(reason)
		return ""

	var placement_id := "%s_%d" % [slate.slate_id, _next_placement]
	_next_placement += 1
	var cells := _world_cells(slate, origin, rotation_steps, flipped)

	var data := PlacedSlateData.new()
	data.placement_id = placement_id
	data.slate = slate
	data.origin = origin
	data.rotation_steps = rotation_steps
	data.flipped = flipped
	data.cells = cells
	data.designated_ability_id = designated_ability_id

	for c in cells:
		_occupied_cells[c] = placement_id
	placements[placement_id] = data
	_reprice_all()

	EventBus.slate_placed.emit(placement_id, origin)
	EventBus.aether_budget_changed.emit(aether_used, aether_capacity)
	GameState.sync_fate_board(self)
	return placement_id

func remove_slate(placement_id: String) -> void:
	if not placements.has(placement_id):
		return
	var data: PlacedSlateData = placements[placement_id]
	for c in data.cells:
		_occupied_cells.erase(c)
	placements.erase(placement_id)
	_reprice_all()

	EventBus.slate_removed.emit(placement_id, data.origin)
	EventBus.aether_budget_changed.emit(aether_used, aether_capacity)
	GameState.sync_fate_board(self)

## Sets a Lens into a placed Slate's free socket. Returns "" on success,
## otherwise why not. A hand-authored Slate is copied first so the shared
## resource isn't changed.
func socket_lens(placement_id: String, lens: Lens) -> String:
	var data: PlacedSlateData = placements.get(placement_id)
	if data == null:
		return "no_slate"
	if lens.star_only() >= 0:
		return "star_only"
	if data.slate.free_sockets() <= 0:
		return "no_free_socket" if data.slate.sockets > 0 else "no_sockets"
	if data.slate.resource_path != "":
		data.slate = data.slate.duplicate(true)
	data.slate.lenses.append(lens)
	_reprice_all()
	EventBus.aether_budget_changed.emit(aether_used, aether_capacity)
	EventBus.slate_lenses_changed.emit(placement_id)
	GameState.sync_fate_board(self)
	return ""

## Takes the last-set Lens out of a placed Slate. Returns why not ("" on
## success): "no_lens", or "insufficient_aether" when losing a cheap Lens
## would push the board over its Aether.
func unsocket_lens(placement_id: String) -> String:
	var data: PlacedSlateData = placements.get(placement_id)
	if data == null or data.slate.lenses.is_empty():
		return "no_lens"
	var lens: Lens = data.slate.lenses.pop_back()
	if _board_cost() > aether_capacity:
		data.slate.lenses.append(lens)
		_reprice_all()
		return "insufficient_aether"
	_reprice_all()
	EventBus.aether_budget_changed.emit(aether_used, aether_capacity)
	EventBus.slate_lenses_changed.emit(placement_id)
	GameState.sync_fate_board(self)
	return ""

## Re-charges every placed Slate at its current cost: a cheap Lens discounts
## its neighbours too, so any placement, removal or socketing can move them.
func _reprice_all() -> void:
	aether_used = _board_cost()

func _board_cost() -> int:
	var total := 0
	for id in placements:
		var data: PlacedSlateData = placements[id]
		data.aether_paid = placement_cost(data.slate, data.cells)
		total += data.aether_paid
	return total

## Aether the whole board would use with `slate` added at `cells` (its cheap
## Lenses discounting the Slates around it). Leaves the board as it was.
func used_with(slate: Slate, cells: Array[Vector2i]) -> int:
	var total := aether_used + placement_cost(slate, cells)
	var cheap := slate.lenses.filter(func(l: Lens) -> bool: return l.radius_mod == "cheap")
	if cheap.is_empty():
		return total
	var probe := PlacedSlateData.new()
	probe.placement_id = "_probe"
	probe.slate = slate
	probe.cells = cells
	placements[probe.placement_id] = probe
	for id in placements:
		var data: PlacedSlateData = placements[id]
		if id != probe.placement_id and cheap.any(func(l: Lens) -> bool: return _in_radius(data.cells, cells, l.radius)):
			total += placement_cost(data.slate, data.cells) - data.aether_paid
	placements.erase(probe.placement_id)
	return total

## True when taking this Slate off would cut another placed Slate off from
## the anchor. A Slate that was already cut off (an old save) doesn't count.
func removal_breaks_chain(placement_id: String) -> bool:
	var before := _connected_to_anchor("")
	var after := _connected_to_anchor(placement_id)
	for id in before:
		if id != placement_id and not after.has(id):
			return true
	return false

## Placement ids reachable from the anchor through edge-touching Slates
## (and the Stars they reach), ignoring `without`.
func _connected_to_anchor(without: String) -> Dictionary:
	return _flood_from_centre(without)["reached"]

## {"reached": placement ids, "seen": cells (Slates and reached Stars)}.
func _flood_from_centre(without: String) -> Dictionary:
	var star_cells := FateStars.cells()
	var reached := {}
	var seen := {ANCHOR_CELL: true}
	var stack: Array[Vector2i] = [ANCHOR_CELL]
	while not stack.is_empty():
		var cell: Vector2i = stack.pop_back()
		for dir in _ADJACENT_DIRS:
			var next: Vector2i = cell + dir
			if seen.has(next):
				continue
			# A Star passes the chain on once a Slate (not another Star) reaches it.
			if star_cells.has(next) and _occupied_cells.has(cell):
				seen[next] = true
				stack.append(next)
				continue
			if not _occupied_cells.has(next) or _occupied_cells[next] == without:
				continue
			seen[next] = true
			reached[_occupied_cells[next]] = true
			stack.append(next)
	return {"reached": reached, "seen": seen}

func get_occupied_cells() -> Dictionary:
	return _occupied_cells

func _world_cells(slate: Slate, origin: Vector2i, rotation_steps: int, flipped: bool) -> Array[Vector2i]:
	var local := slate.get_transformed_shape(rotation_steps, flipped)
	var world: Array[Vector2i] = []
	for c in local:
		world.append(c + origin)
	return world

## ---- Placement rules and Lenses ------------------------------------------

## Tiles from the anchor per +1 Aether: far-out Slates cost more.
const AETHER_RING_SIZE := 5

## Damage-type tags of a Slate (its tag, and the second one when Hybrid).
static func slate_tags(slate: Slate) -> Array[int]:
	var tags: Array[int] = [slate.tag]
	if slate.is_hybrid and not tags.has(slate.secondary_tag):
		tags.append(slate.secondary_tag)
	return tags

## A placed Slate's tags plus any a Lens in range bridges it to.
func placed_tags(data: PlacedSlateData) -> Array[int]:
	var tags := slate_tags(data.slate)
	for effect in lens_effects_at(data.cells):
		if effect["mod"] == "bridge_tag" and not tags.has(effect["tag"]):
			tags.append(effect["tag"])
	return tags

## Aether a Slate costs at `cells`: its own cost, +1 per AETHER_RING_SIZE
## tiles of distance from the anchor, -1 per "cheap" Lens covering it (its
## own Lenses included, placed or not); at least 1.
func placement_cost(slate: Slate, cells: Array[Vector2i]) -> int:
	var cost := slate.aether_cost + distance_cost(cells)
	for effect in lens_effects_at(cells):
		if effect["mod"] == "cheap" and (placements[effect["placement_id"]] as PlacedSlateData).slate != slate:
			cost -= int(effect["value"])
	cost -= slate.aether_cost - slate.lensed_aether_cost()
	return maxi(cost, 1)

## +1 per full AETHER_RING_SIZE rings between the Centre and the nearest of `cells`.
static func distance_cost(cells: Array[Vector2i]) -> int:
	var nearest := 1 << 30
	for c in cells:
		nearest = mini(nearest, maxi(absi(c.x - ANCHOR_CELL.x), absi(c.y - ANCHOR_CELL.y)))
	return nearest / AETHER_RING_SIZE

## A new Slate must touch the anchor, or a placed Slate it shares a tag with
## (Hybrids bridge two tags; Lenses can bridge or waive this).
func _tag_connected(slate: Slate, cells: Array[Vector2i]) -> bool:
	var tags := slate_tags(slate)
	for effect in lens_effects_at(cells):
		if effect["mod"] == "free_placement":
			return true
		if effect["mod"] == "bridge_tag" and not tags.has(effect["tag"]):
			tags.append(effect["tag"])
	var roots := _reached_star_cells()
	for c in cells:
		for dir in _ADJACENT_DIRS:
			var next: Vector2i = c + dir
			if roots.has(next):
				return true
			if not _occupied_cells.has(next):
				continue
			var neighbour: PlacedSlateData = placements[_occupied_cells[next]]
			if placed_tags(neighbour).any(func(t: int): return tags.has(t)):
				return true
	return false

## Radius modifiers of every Lens whose radius reaches any of `cells`:
## {"mod", "value", "tag", "placement_id"}. A cell is in radius when it's
## within `radius` tiles of any cell of the Lens's host Slate.
func lens_effects_at(cells: Array[Vector2i]) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	for id in placements:
		var host: PlacedSlateData = placements[id]
		for lens in host.slate.lenses:
			if _in_radius(cells, host.cells, lens.radius):
				effects.append({"mod": lens.radius_mod, "value": lens.radius_value, "tag": lens.radius_tag, "placement_id": id})
	return effects

static func _in_radius(cells: Array[Vector2i], host_cells: Array[Vector2i], radius: int) -> bool:
	for c in cells:
		for h in host_cells:
			if Vector2(c - h).length() <= radius + 0.01:
				return true
	return false

## Cells within a Lens's radius of its host (for drawing the radius).
static func radius_cells(host_cells: Array[Vector2i], radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var seen := {}
	for h in host_cells:
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				var c := h + Vector2i(dx, dy)
				if not seen.has(c) and Vector2(dx, dy).length() <= radius + 0.01:
					seen[c] = true
					result.append(c)
	return result
