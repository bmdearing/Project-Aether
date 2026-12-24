class_name WorldTowns
extends Node3D
## Stands the towns in the world: every building and street piece of a TownGround.
## Near the player a piece is its whole model, with the collision and lamps
## building_post_import.gd gave it. Further off, houses and trees are only drawn:
## one MultiMesh for each part of each model, so a town on the horizon is a few
## hundred nodes and nothing solid. Street pieces stand only where they can be
## seen. Models load in the background; past DROP_DIST the town and its models go.
## The ground under them is the terrain's work (WorldData, WorldClipmap).

const Walkers := preload("res://levels/world/MarketWalkers.gd")
const DIR := "res://assets/models/doodads/"
const LOAD_DIST := 2200.0
const DROP_DIST := 2600.0
## Whole models stand and go again a CELL at a time, this near and this far off.
const CELL := 64.0
const HOUSES_NEAR := Vector2(200.0, 250.0)
const STREET_NEAR := Vector2(270.0, 320.0)
## Lamps burn this near (they have faded out by 120 m: building_post_import.gd).
const LAMPS_LIT := 130.0
const TICK := 0.2
## Microseconds a frame spent standing pieces, or taking them down.
const BUDGET := 1500
## A warp waits for everything this near.
const NOW_DIST := 160.0
## Metres past which a piece isn't drawn.
const HOUSES_SEEN := 2400.0
const TREES_SEEN := 900.0
const STREET_SEEN := 260.0
const CROPS_SEEN := 350.0
const PALETTE := "res://data/tilesets/tree_palettes/savanna.tres"
const COURTYARD := 12.0
## The portal to the Memory Nexus: its town, and its spot from the courtyard's
## centre, before the inn where the market leaves a gap. It faces the fountain.
const PORTAL_TOWN := "settlement_018"
const PORTAL_AT := Vector2(17.5, 0.9)
const PORTAL_TURN := -PI * 0.5
## Nearer than this a warp or a saved spot is moved out in front of it.
const PORTAL_CLEAR := 2.5
const GONE := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

## The houses and trees, or the street pieces, of one CELL.
class Block:
	extends RefCounted
	var middle: Vector2
	var street := false
	var ids := PackedInt32Array()
	var next := 0             ## ids before this one stand
	var models: Array[Node3D] = []    ## what stands, one for each id (null if its model failed)
	var lamps: Array[Light3D] = []
	var lit := false
	var away := INF

## Every piece of one model in a town, drawn from afar.
class Far:
	extends RefCounted
	var path: String
	var ids := PackedInt32Array()
	var built := false
	var sheets: Array[MultiMesh] = []
	var parts: Array[Transform3D] = []

class Town:
	extends RefCounted
	var ground: TownGround
	var walkers: Walkers
	var root: Node3D
	var blocks: Array[Block] = []
	var queue: Array[Block] = []      ## blocks still to stand, nearest last
	var drops: Array[Block] = []      ## blocks to take down
	var far_left: Array[Far] = []     ## still to build
	var far_of := {}                  ## piece -> [Far, its place in it]
	var up := {}                      ## pieces standing whole

var world: WorldData
var offset := Vector2i.ZERO
var _towns := {}      ## town id -> Town
var _asked := {}      ## model path -> true while loading, then PackedScene, or null if it failed
var _timer := 0.0
var _dark := false    ## the lamps are out while the origin moves

func _init(data: WorldData) -> void:
	world = data
	name = "Towns"

func update(abs_p: Vector3, now := false) -> void:
	var here := Vector2(abs_p.x, abs_p.z)
	_timer -= get_physics_process_delta_time()
	var tick := _timer <= 0.0 or now
	if tick:
		_timer = TICK
	for ground in world.towns:
		var t: Town = _towns.get(ground.id)
		if tick:
			var d := _delta(here, ground.centre).length()
			if t and d > DROP_DIST:
				t.root.queue_free()
				_towns.erase(ground.id)
				_forget()
				continue
			if t == null and d < LOAD_DIST:
				t = _begin(ground)
			if t:
				_choose(t, here)
				if d < 80.0 and not t.walkers and Walkers.errands(ground) > 0:
					t.walkers = Walkers.new(ground)
					t.root.add_child(t.walkers)
				elif d > 105.0 and t.walkers:
					t.walkers.queue_free()
					t.walkers = null
		if t:
			_stand(t, now)

## Everything in reach stands.
func built(id: String) -> bool:
	var t: Town = _towns.get(id)
	return t != null and t.queue.is_empty() and t.far_left.is_empty()

## How many pieces stand whole, solid and lit.
func standing(id: String) -> int:
	var t: Town = _towns.get(id)
	return t.up.size() if t else 0

static func _path(p: Dictionary) -> String:
	return DIR + str(p.model) + ".glb"

func _begin(ground: TownGround) -> Town:
	var t := Town.new()
	t.ground = ground
	t.root = Node3D.new()
	t.root.name = ground.id
	t.root.set_meta("origin", Vector3(ground.centre.x, 0.0, ground.centre.y))
	t.root.position = _local(t.root.get_meta("origin"))
	add_child(t.root)
	_towns[ground.id] = t
	if ground.id == PORTAL_TOWN:
		var portal := Portal.new()
		portal.destination = Portal.Destination.NEXUS
		var at := ground.centre + PORTAL_AT
		portal.position = Vector3(PORTAL_AT.x, world.ground_at(at.x, at.y), PORTAL_AT.y)
		portal.rotation.y = PORTAL_TURN
		t.root.add_child(portal)
	var blocks := {}
	var fars := {}
	for i in ground.pieces.size():
		var p: Dictionary = ground.pieces[i]
		if str(p.model).begins_with("farm/"):     # crops are only ever drawn, never stood whole
			_add_far(t, fars, p, i)
			continue
		var street := not str(p.model).begins_with("buildings/") and not str(p.model).begins_with("grove/")
		var at := Vector2(p.x, p.z)
		var cell := (at / CELL).floor()
		var key := [cell, street]
		if not blocks.has(key):
			var b := Block.new()
			b.middle = (cell + Vector2(0.5, 0.5)) * CELL
			b.street = street
			blocks[key] = b
			t.blocks.append(b)
		(blocks[key] as Block).ids.append(i)
		if street:
			continue
		_add_far(t, fars, p, i)
	return t

func _add_far(t: Town, fars: Dictionary, p: Dictionary, i: int) -> void:
	if not fars.has(p.model):
		var f := Far.new()
		f.path = _path(p)
		fars[p.model] = f
		t.far_left.append(f)
		_ask(f.path)
	var into: Far = fars[p.model]
	t.far_of[i] = [into, into.ids.size()]
	into.ids.append(i)

## Which blocks should stand from here, and which should go.
func _choose(t: Town, here: Vector2) -> void:
	t.queue.clear()
	t.drops.clear()
	for b in t.blocks:
		var d := (_delta(here, b.middle).abs() - Vector2.ONE * CELL * 0.5).max(Vector2.ZERO)
		b.away = d.length()
		_light(b, b.away < LAMPS_LIT)
		var reach := STREET_NEAR if b.street else HOUSES_NEAR
		if b.away > reach.y:
			if b.next > 0:
				t.drops.append(b)
		elif b.next < b.ids.size() and b.away < reach.x:
			t.queue.append(b)
	t.queue.sort_custom(func(a: Block, b: Block) -> bool: return a.away > b.away)

func _light(b: Block, on: bool) -> void:
	if b.lit != on:
		b.lit = on
		for lamp in b.lamps:
			lamp.visible = on

## Takes down the last piece of a block still standing.
func _drop(t: Town, b: Block) -> void:
	b.next -= 1
	var model: Node3D = b.models.pop_back()
	if model:
		_show_far(t, b.ids[b.next], true)
		t.up.erase(b.ids[b.next])
		while not b.lamps.is_empty() and model.is_ancestor_of(b.lamps[-1]):
			b.lamps.pop_back()
		model.queue_free()

func _stand(t: Town, now: bool) -> void:
	var until := Time.get_ticks_usec() + BUDGET
	while not t.drops.is_empty() and (now or Time.get_ticks_usec() < until):
		_drop(t, t.drops[-1])
		if t.drops[-1].next == 0:
			t.drops.pop_back()
	# Blocks waiting for a model let the ones behind them go first.
	for q in range(t.queue.size() - 1, -1, -1):
		var b := t.queue[q]
		if now and b.away > NOW_DIST:
			break
		while b.next < b.ids.size():
			if not now and Time.get_ticks_usec() > until:
				return
			var id := b.ids[b.next]
			var path := _path(t.ground.pieces[id])
			_ask(path)
			var scene := _scene(path, now)
			if scene == null and _asked[path] != null:
				break
			b.next += 1
			b.models.append(_place(t, b, id, scene) if scene else null)
		if b.next == b.ids.size():
			t.queue.remove_at(q)
	if now:
		return
	for q in range(t.far_left.size() - 1, -1, -1):
		if Time.get_ticks_usec() > until:
			return
		var f := t.far_left[q]
		var scene := _scene(f.path, false)
		if scene == null and _asked[f.path] != null:
			continue
		if scene:
			_build_far(t, f, scene)
		t.far_left.remove_at(q)

## How far before a building's front its counter stands.
const COUNTER_OUT := 0.9
# Only the courtyard copies of these buildings have trading counters.
const STORES := {
	"buildings/tv_shop_01": GearShop.Trade.GENERAL,
	"buildings/tv_inn": GearShop.Trade.INN,
	"buildings/tv_shop_03": GearShop.Trade.APOTHECARY,
}

func _place(t: Town, b: Block, id: int, scene: PackedScene) -> Node3D:
	var p: Dictionary = t.ground.pieces[id]
	var model := scene.instantiate() as Node3D
	model.transform = _spot(t, p)
	if str(p.model).begins_with("grove/"):
		_grow(model)
	for lamp: Light3D in model.find_children("*", "Light3D", true, false):
		lamp.visible = b.lit
		b.lamps.append(lamp)
	if p.model in STORES and Vector2(model.position.x, model.position.z).length() < 43.0:
		var shop := preload("res://entities/interactables/gear_shop/GearShop.tscn").instantiate() as GearShop
		shop.trade = STORES[p.model]
		shop.market_id = StringName(t.ground.id)
		shop.position.z = 7.1 if shop.trade == GearShop.Trade.INN else 6.0
		model.add_child(shop)
	if p.has("counter"):
		var shop := preload("res://entities/interactables/gear_shop/GearShop.tscn").instantiate() as GearShop
		shop.trade = p.counter.trade
		shop.market_id = StringName(t.ground.id)
		shop.position.z = p.counter.front + COUNTER_OUT
		model.add_child(shop)
	t.root.add_child(model)
	if b.street:
		for m: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
			m.visibility_range_end = STREET_SEEN
	t.up[id] = true
	_show_far(t, id, false)
	return model

## A piece from the middle of its town.
func _spot(t: Town, p: Dictionary) -> Transform3D:
	var size := float(p.scale) if str(p.model).begins_with("grove/") else 1.0
	# Fences and crops lean with the hill.
	var lean := Basis(Quaternion(Vector3.UP, p.up)) if p.has("up") else Basis.IDENTITY
	return Transform3D((lean * Basis(Vector3.UP, p.turn)).scaled(Vector3.ONE * size), Vector3(p.x - t.ground.centre.x, p.y, p.z - t.ground.centre.y))

## Dresses a garden tree in the towns' palette and makes its trunk solid.
func _grow(model: Node3D) -> void:
	TreeTint.apply(model, load(PALETTE) as TreePalette)
	if ["bush", "thorns", "tussock"].any(func(s: String) -> bool: return model.scene_file_path.contains(s)):
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.4
	trunk.height = 4.0
	shape.shape = trunk
	shape.position.y = 2.0
	body.add_child(shape)
	model.add_child(body)

# ---------------------------------------------------------------- from afar

func _build_far(t: Town, f: Far, scene: PackedScene) -> void:
	var tree := f.path.contains("/grove/")
	var model := scene.instantiate() as Node3D
	if tree:
		TreeTint.apply(model, load(PALETTE) as TreePalette)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var at := part.transform
		var above := part.get_parent()
		while above != model and above is Node3D:
			at = (above as Node3D).transform * at
			above = above.get_parent()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part.mesh
		mm.instance_count = f.ids.size()
		# Fixed bounds, or every house that comes or goes would have them worked out again.
		var bounds := AABB()
		for k in f.ids.size():
			var box := _spot(t, t.ground.pieces[f.ids[k]]) * at * part.mesh.get_aabb()
			bounds = box if k == 0 else bounds.merge(box)
		mm.custom_aabb = bounds
		f.sheets.append(mm)
		f.parts.append(at)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = part.get_surface_override_material(0)
		# Past the sun's shadows anyway.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Measured from the middle of them all.
		mi.visibility_range_end = (TREES_SEEN if tree else CROPS_SEEN if f.path.contains("/farm/") else HOUSES_SEEN) + Vector2(bounds.size.x, bounds.size.z).length() * 0.5
		t.root.add_child(mi)
	model.free()
	f.built = true
	for id in f.ids:
		_show_far(t, id, not t.up.has(id))

func _show_far(t: Town, id: int, on: bool) -> void:
	if not t.far_of.has(id):
		return
	var f: Far = t.far_of[id][0]
	if not f.built:
		return
	var at := _spot(t, t.ground.pieces[id])
	for k in f.sheets.size():
		f.sheets[k].set_instance_transform(t.far_of[id][1], at * f.parts[k] if on else Transform3D(GONE, at.origin))

# ---------------------------------------------------------------- models

func _ask(path: String) -> void:
	if _asked.has(path):
		return
	if DisplayServer.get_name() == "headless":
		_asked[path] = load(path) as PackedScene     # Godot's dummy renderer crashes on meshes made by several threads
	else:
		_asked[path] = true if ResourceLoader.load_threaded_request(path) == OK else null

func _scene(path: String, now: bool) -> PackedScene:
	if _asked[path] == null or _asked[path] is PackedScene:
		return _asked[path]
	if not now and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return null
	_asked[path] = ResourceLoader.load_threaded_get(path)
	return _asked[path]

## No town in reach: lets go of the loaded models.
func _forget() -> void:
	if _towns.is_empty():
		for path: String in _asked.keys():
			if _asked[path] is PackedScene:
				_asked.erase(path)

## World metres in front of the portal to the Nexus (y is left 0).
func portal_exit() -> Vector3:
	for town in world.towns:
		if town.id == PORTAL_TOWN:
			var at := town.centre + PORTAL_AT + Vector2(sin(PORTAL_TURN), cos(PORTAL_TURN)) * Portal.STEP_OUT
			return Vector3(at.x, 0.0, at.y)
	return Vector3.ZERO

## `p`, or the courtyard if `p` is on the fountain or among a town's houses, or
## in front of the portal if `p` is in it.
func clear_spot(p: Vector3) -> Vector3:
	var town := world.town_at(p.x, p.z)
	if town == null:
		return p
	var off := _delta(town.centre, Vector2(p.x, p.z))
	if town.id == PORTAL_TOWN and off.distance_to(PORTAL_AT) < PORTAL_CLEAR:
		var out := portal_exit()
		return Vector3(out.x, p.y, out.z)
	var inside := _delta(town.origin, Vector2(p.x, p.z))
	if off.length() > COURTYARD and town.paved(inside.x, inside.y) > 0.3:
		return p
	return Vector3(town.centre.x + town.arrive.x, p.y, town.centre.y + town.arrive.y)

func set_offset(o: Vector2i) -> void:
	offset = o
	for t: Town in _towns.values():
		var to := _local(t.root.get_meta("origin"))
		if to == t.root.position:
			continue
		# Moving lit lamps matches each one to every wall it passes, a fifth of a
		# second for a whole town. They burn again in _process, before the frame shows.
		for b in t.blocks:
			_light(b, false)
		_dark = true
		t.root.position = to

func _process(_delta_t: float) -> void:
	if _dark:
		_dark = false
		for t: Town in _towns.values():
			for b in t.blocks:
				_light(b, b.away < LAMPS_LIT)

func _delta(a: Vector2, b: Vector2) -> Vector2:
	var w := world.size_m().x
	return Vector2(wrapf(b.x - a.x, -w * 0.5, w * 0.5), b.y - a.y)

func _local(abs_p: Vector3) -> Vector3:
	var w := world.size_m().x
	return Vector3(wrapf(abs_p.x - offset.x, -w * 0.5, w * 0.5), abs_p.y, abs_p.z - offset.y)
