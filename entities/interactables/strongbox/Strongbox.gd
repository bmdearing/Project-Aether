extends TreasureChest
class_name Strongbox
## League content: an iron-bound strongbox that replaces Figment treasure
## chests. Pressing E breaks its seal: smoke pours out across the floor and
## it summons packs of the area's monsters out of the smoke, a wave at a
## time. Once every guardian is dead it springs open and spills its loot,
## which leans toward its kind (gear, currency, jewels, gems, Figments).
## Walking away doesn't reset it; guardians that leave the smoke still count.

enum Kind { ARMOURER, ARCANIST, JEWELLER, GEMCUTTER, CARTOGRAPHER, ORNATE }

## name, band colour, drop rolls (x TreasureChest.BASE_ROLLS), extra Item
## Rarity, guardian waves, and the loot mix as weights per category.
const KINDS := {
	Kind.ARMOURER: {"name": "Armourer's Strongbox", "color": Color(0.75, 0.75, 0.8), "rolls": 1.4, "rarity": 0.3, "waves": 2,
		"mix": {"gear": 8.0, "currency": 2.0}},
	Kind.ARCANIST: {"name": "Arcanist's Strongbox", "color": Color(0.45, 0.6, 1.0), "rolls": 1.6, "rarity": 0.0, "waves": 2,
		"mix": {"currency": 8.0, "gear": 1.5}},
	Kind.JEWELLER: {"name": "Jeweller's Strongbox", "color": Color(0.35, 0.85, 0.75), "rolls": 1.1, "rarity": 0.4, "waves": 2,
		"mix": {"jewel": 5.0, "gem": 2.0, "currency": 1.5}},
	Kind.GEMCUTTER: {"name": "Gemcutter's Strongbox", "color": Color(0.9, 0.3, 0.45), "rolls": 1.2, "rarity": 0.0, "waves": 2,
		"mix": {"gem": 8.0, "currency": 1.0}},
	Kind.CARTOGRAPHER: {"name": "Cartographer's Strongbox", "color": Color(0.85, 0.7, 0.35), "rolls": 1.0, "rarity": 0.0, "waves": 2,
		"mix": {"figment": 5.0, "currency": 2.0, "slate": 1.0}},
	Kind.ORNATE: {"name": "Ornate Strongbox", "color": Color(1.0, 0.82, 0.35), "rolls": 2.2, "rarity": 1.0, "waves": 3,
		"mix": {"gear": 4.0, "currency": 3.0, "jewel": 1.0, "gem": 1.0, "slate": 0.6, "figment": 0.5}},
}
## Roll weights for which kind a map places (Ornate is the rare one).
const KIND_WEIGHTS := {Kind.ARMOURER: 24.0, Kind.ARCANIST: 22.0, Kind.JEWELLER: 14.0, Kind.GEMCUTTER: 14.0, Kind.CARTOGRAPHER: 14.0, Kind.ORNATE: 6.0}

## Packs per wave, the gap between waves, and how far from the box they rise.
const PACKS_PER_WAVE := Vector2i(1, 2)
const WAVE_GAP := 3.5
const SUMMON_RADIUS := Vector2(3.5, 6.0)
## Directions tried for a clear spot, the gap kept around the pack ring, and
## the most a spot may sit above or below the box.
const SUMMON_TRIES := 16
const SUMMON_CLEARANCE := 0.6
const SUMMON_MAX_STEP := 1.5
## The smoke's reach across the floor, and how long it lingers once loot spills.
const SMOKE_RADIUS := 6.5
const SMOKE_LINGER := 4.0
## Guardians that never die (fell off, stuck) stop holding the box shut after this.
const SEAL_TIMEOUT := 90.0
const IRON := Color(0.22, 0.22, 0.24)
const DARK_WOOD := Color(0.2, 0.13, 0.08)

var kind: int = Kind.ARMOURER
## Extra on top of the kind's rolls and Item Rarity (a secret room's hoard).
var scale_bonus := 1.0
var extra_rarity := 0.0
var map: GeneratedMap
var _unsealed := false
var _waves_left := 0
var _wave_timer := 0.0
var _seal_timer := 0.0
var _guardians: Array[Enemy] = []
var _smoke: CPUParticles3D

static func roll_kind() -> int:
	var total := 0.0
	for k: int in KIND_WEIGHTS:
		total += float(KIND_WEIGHTS[k])
	var pick := randf() * total
	for k: int in KIND_WEIGHTS:
		pick -= float(KIND_WEIGHTS[k])
		if pick < 0.0:
			return k
	return Kind.ARMOURER

func _ready() -> void:
	var data: Dictionary = KINDS[kind]
	roll_scale = float(data["rolls"]) * scale_bonus
	rarity_bonus = float(data["rarity"]) + extra_rarity
	super._ready()
	add_to_group("strongbox")
	_prompt.text = "Press E to break the seal of the %s" % data["name"]

func _glow_color() -> Color:
	return KINDS[kind]["color"]

## An iron-bound box: dark planks, iron bands and corner caps, a padlock
## and a band of the kind's colour around the lid.
func _build_body(body: StaticBody3D) -> void:
	var colour: Color = KINDS[kind]["color"]
	body.add_child(_box(Vector3(SIZE.x, SIZE.y * 0.62, SIZE.z), Vector3(0, SIZE.y * 0.31, 0), DARK_WOOD))
	for x in [-0.36, 0.0, 0.36]:
		body.add_child(_box(Vector3(0.07, SIZE.y * 0.64, SIZE.z + 0.03), Vector3(x * SIZE.x, SIZE.y * 0.32, 0), IRON))
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			body.add_child(_box(Vector3(0.12, SIZE.y * 0.66, 0.12), Vector3(cx * (SIZE.x / 2.0 - 0.04), SIZE.y * 0.33, cz * (SIZE.z / 2.0 - 0.04)), IRON.lightened(0.1)))
	body.add_child(_box(Vector3(SIZE.x + 0.05, 0.06, SIZE.z + 0.05), Vector3(0, SIZE.y * 0.6, 0), colour.darkened(0.2)))
	_lid = Node3D.new()
	_lid.position = Vector3(0, SIZE.y * 0.62, -SIZE.z / 2.0)
	body.add_child(_lid)
	_lid.add_child(_box(Vector3(SIZE.x, SIZE.y * 0.38, SIZE.z), Vector3(0, SIZE.y * 0.19, SIZE.z / 2.0), DARK_WOOD.lightened(0.06)))
	for x in [-0.36, 0.0, 0.36]:
		_lid.add_child(_box(Vector3(0.07, SIZE.y * 0.4, SIZE.z + 0.03), Vector3(x * SIZE.x, SIZE.y * 0.19, SIZE.z / 2.0), IRON))
	var lock := _box(Vector3(0.18, 0.2, 0.08), Vector3(0, -0.02, SIZE.z + 0.04), colour)
	_lid.add_child(lock)

func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and not _opened and not _unsealed and event.is_action_pressed("interact") and not AetherStyle.menu_open(get_tree()):
		get_viewport().set_input_as_handled()
		unseal()

## Breaks the seal: smoke, then the guardian waves. Loot waits for them.
func unseal() -> void:
	if _unsealed or _opened:
		return
	_unsealed = true
	_prompt.visible = false
	_glow.light_energy = 2.4
	_start_smoke()
	_waves_left = int(KINDS[kind]["waves"])
	_wave_timer = 0.6
	SpellFx.flash(get_parent(), global_position + Vector3.UP * 0.6, KINDS[kind]["color"], 1.6, 0.3)
	set_process(true)

func _process(delta: float) -> void:
	if not _unsealed or _opened:
		return
	_seal_timer += delta
	if _waves_left > 0:
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			_summon_wave()
			_waves_left -= 1
			_wave_timer = WAVE_GAP
		return
	_guardians = _guardians.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.health.is_alive())
	if _guardians.is_empty() or _seal_timer >= SEAL_TIMEOUT:
		_spring_open()

func _summon_wave() -> void:
	if map == null:
		map = _find_map()
	if map == null:
		return
	for i in randi_range(PACKS_PER_WAVE.x, PACKS_PER_WAVE.y):
		var at := _summon_spot()
		var first := map._next_spawn_index
		map._spawn_pack(EnemyRoster.roll_pack(map._pack_table()), at)
		for node in get_tree().get_nodes_in_group("enemy"):
			var e := node as Enemy
			if e and e.has_meta(&"spawn_index") and int(e.get_meta(&"spawn_index")) >= first:
				_guardians.append(e)
				e.mark_in_combat()
				SpellFx.burst(get_parent(), e.global_position + Vector3.UP * 0.5, Color(0.25, 0.25, 0.28), 16, Vector2(1.0, 2.5), 0.8, Vector2(0.4, 0.8), 180.0, 0.5)

## Where a guardian pack rises: a random direction with a clear line from the
## box and room for the whole pack ring (walls, rocks and props in the way
## are skipped). Falls back to a line-of-sight-only spot, then the box itself.
func _summon_spot() -> Vector3:
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	for child in find_children("*", "CollisionObject3D", true, false):
		exclude.append((child as CollisionObject3D).get_rid())
	var player := get_tree().get_first_node_in_group("player") as CollisionObject3D
	if player:
		exclude.append(player.get_rid())
	var origin := global_position + Vector3.UP * 1.0
	var room := GeneratedMap.PACK_RING_RADIUS + SUMMON_CLEARANCE
	var sphere := SphereShape3D.new()
	sphere.radius = room
	var shape_query := PhysicsShapeQueryParameters3D.new()
	shape_query.shape = sphere
	shape_query.collision_mask = 1
	shape_query.exclude = exclude
	var sight_only := Vector3.INF
	var start := randf() * TAU
	for i in SUMMON_TRIES:
		var angle := start + TAU * i / SUMMON_TRIES
		var dist := randf_range(SUMMON_RADIUS.x, SUMMON_RADIUS.y) if i * 2 < SUMMON_TRIES else SUMMON_RADIUS.x
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var ray := PhysicsRayQueryParameters3D.create(origin, origin + dir * (dist + room), 1)
		ray.exclude = exclude
		if not space.intersect_ray(ray).is_empty():
			continue
		var at := global_position + dir * dist
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 4.0, 1)
		down.exclude = exclude
		var floor_hit := space.intersect_ray(down)
		if floor_hit.is_empty() or absf(floor_hit["position"].y - global_position.y) > SUMMON_MAX_STEP:
			continue
		at.y = floor_hit["position"].y
		if sight_only == Vector3.INF:
			sight_only = at
		shape_query.transform = Transform3D(Basis(), at + Vector3.UP * (room + 0.35))
		if space.intersect_shape(shape_query, 1).is_empty():
			return at
	return sight_only if sight_only != Vector3.INF else global_position

func _find_map() -> GeneratedMap:
	var node := get_parent()
	while node and not node is GeneratedMap:
		node = node.get_parent()
	return node as GeneratedMap

func _spring_open() -> void:
	set_process(false)
	open()
	if is_instance_valid(_smoke):
		SpellFx.stop_after(_smoke, SMOKE_LINGER, 3.0)

## Low smoke rolling out over the floor around the box.
func _start_smoke() -> void:
	_smoke = SpellFx.emitter(self, 90, 3.2)
	_smoke.position = Vector3.UP * 0.25
	var quad := QuadMesh.new()
	var mat := SpellFx.glow_material(Color(0.16, 0.16, 0.18, 0.55), false)
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	_smoke.mesh = quad
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 0.6
	_smoke.direction = Vector3(1, 0.05, 0)
	_smoke.spread = 180.0
	_smoke.flatness = 0.92
	_smoke.initial_velocity_min = SMOKE_RADIUS * 0.45
	_smoke.initial_velocity_max = SMOKE_RADIUS * 0.7
	_smoke.damping_min = 1.6
	_smoke.damping_max = 2.4
	_smoke.scale_amount_min = 1.6
	_smoke.scale_amount_max = 2.8
	_smoke.scale_amount_curve = SpellFx.curve(0.5, 1.6)
	_smoke.color_ramp = SpellFx.ramp(Color(0.2, 0.2, 0.22, 0.0), Color(0.2, 0.2, 0.22, 0.6), 0.2)
	_smoke.emitting = true

## Loot leaning toward this box's kind.
func _roll_drop(rarity_mult: float) -> void:
	var mix: Dictionary = KINDS[kind]["mix"]
	var total := 0.0
	for k: String in mix:
		total += float(mix[k])
	var pick := randf() * total
	var category := "gear"
	for k: String in mix:
		pick -= float(mix[k])
		if pick < 0.0:
			category = k
			break
	var item_level := _tier()
	var pickup: LootPickup = LOOT_PICKUP_SCENE.instantiate()
	match category:
		"currency":
			pickup.currency_id = Constants.roll_currency_drop(item_level)
		"jewel":
			pickup.item = JewelRoller.roll(item_level, rarity_mult)
		"gem":
			pickup.item = Gem.roll(item_level)
		"slate":
			pickup.slate = SlateRoller.roll(item_level, rarity_mult)
		"figment":
			pickup.item = FigmentRoller.roll_for_drop(item_level)
		_:
			pickup.item = ItemRoller.roll(item_level, rarity_mult)
			if pickup.item and Loot.is_culled(pickup.item, item_level):
				pickup.item = null
	if pickup.currency_id == &"" and pickup.item == null and pickup.slate == null:
		pickup.free()
		return
	_place(pickup)

## A restored map: an opened box stays open and quiet.
func set_opened() -> void:
	_unsealed = true
	super.set_opened()
