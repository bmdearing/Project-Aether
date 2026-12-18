extends StaticBody3D
class_name LootBarrel
## A wooden barrel standing about a map. One blow breaks it: a melee swing
## that reaches it (PlayerMeleeAttack._strike_breakables()), one of your
## shots or a blast (Projectile). It bursts into staves and may hold a little
## Copper, a potion, an oil or (rarely) an elixir. Some are empty.
##
## GeneratedMap scatters them (_spawn_barrels()) and remembers which were
## broken for a portal return.

signal broken

const HEIGHT := 0.95
const RADIUS := 0.34
const WOOD := Color(0.46, 0.31, 0.18)
const WOOD_DARK := Color(0.32, 0.21, 0.12)
const IRON := Color(0.22, 0.21, 0.2)
const STAVE_LIFETIME := 2.5

## What a barrel holds, rolled in order; the first hit wins. Copper rolls on
## its own beside these.
const EMPTY_CHANCE := 0.3
const COIN_CHANCE := 0.45
const POTION_CHANCE := 0.4
const OIL_CHANCE := 0.08
const ELIXIR_CHANCE := 0.02

var is_broken := false

func _ready() -> void:
	add_to_group("loot_barrel")
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = RADIUS * 0.9
	cyl.bottom_radius = RADIUS * 0.9
	cyl.height = HEIGHT
	cyl.radial_segments = 12
	body.mesh = _bulged(cyl)
	body.material_override = _mat(WOOD)
	body.position.y = HEIGHT * 0.5
	add_child(body)
	for y in [0.14, 0.5, 0.86]:
		var band := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		var r := RADIUS * (1.02 if y == 0.5 else 0.96)
		ring.top_radius = r
		ring.bottom_radius = r
		ring.height = 0.045
		ring.radial_segments = 12
		band.mesh = ring
		band.material_override = _mat(IRON)
		band.position.y = HEIGHT * y
		add_child(band)
	var lid := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS * 0.84
	disc.bottom_radius = RADIUS * 0.84
	disc.height = 0.02
	disc.radial_segments = 12
	lid.mesh = disc
	lid.material_override = _mat(WOOD_DARK)
	lid.position.y = HEIGHT - 0.005
	add_child(lid)
	var shape := CollisionShape3D.new()
	var col := CylinderShape3D.new()
	col.radius = RADIUS
	col.height = HEIGHT
	shape.shape = col
	shape.position.y = HEIGHT * 0.5
	add_child(shape)

## A barrel is fattest at the middle band: the cylinder's middle ring of
## vertices pushed out.
func _bulged(cyl: CylinderMesh) -> Mesh:
	var arrays := cyl.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v := verts[i]
		var t := 1.0 - absf(v.y) / (HEIGHT * 0.5)
		var push := 1.0 + 0.12 * clampf(t, 0.0, 1.0)
		verts[i] = Vector3(v.x * push, v.y, v.z * push)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m

## Drops the barrel onto whatever is below it.
func settle(from_height := 3.0) -> void:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * from_height, global_position + Vector3.DOWN * 6.0, 1)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		global_position.y = hit["position"].y

## A blow from the player: it breaks and spills what it held.
func strike() -> void:
	if is_broken:
		return
	_burst(true)

## Already broken (a portal return): gone without a drop.
func set_broken() -> void:
	if not is_broken:
		_burst(false)

func _burst(spill: bool) -> void:
	is_broken = true
	broken.emit()
	if spill:
		_scatter_staves()
		if SoundLib.library:
			AudioManager.play_at(SoundLib.pick_random(SoundLib.library.impact_wood), global_position, 2.0, randf_range(0.8, 0.95))
		_spill()
	queue_free()

func _spill() -> void:
	var parent := get_parent()
	if parent == null:
		return
	if randf() < EMPTY_CHANCE:
		return
	if randf() < COIN_CHANCE:
		var gold: GoldPickup = Enemy.GOLD_PICKUP_SCENE.instantiate()
		gold.amount = maxi(1, roundi(randf_range(2.0, 6.0) * AreaLevel.gold_scale(GameState.player_level)))
		parent.add_child(gold)
		gold.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 0.4, randf_range(-0.3, 0.3))
	var id := _roll_contents()
	if id != &"":
		var pickup: LootPickup = Enemy.LOOT_PICKUP_SCENE.instantiate()
		pickup.currency_id = id
		pickup.currency_count = 1
		parent.add_child(pickup)
		pickup.global_position = global_position + Vector3(0, 0.4, 0)

static func _roll_contents() -> StringName:
	var r := randf()
	if r < ELIXIR_CHANCE:
		return Consumables.ids_of_kind("elixir").pick_random()
	if r < ELIXIR_CHANCE + OIL_CHANCE:
		return Consumables.ids_of_kind("oil").pick_random()
	if r < ELIXIR_CHANCE + OIL_CHANCE + POTION_CHANCE:
		return &"potion_health" if randf() < 0.6 else &"potion_mana"
	return &""

## Staves and the lid fly apart, tumble and fade; no collision, no shadow.
func _scatter_staves() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var mat := _mat(WOOD)
	for i in 8:
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, randf_range(0.45, 0.8), 0.035)
		piece.mesh = box
		piece.material_override = mat
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(piece)
		var a := TAU * i / 8.0 + randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0.0, sin(a))
		piece.global_position = global_position + out * RADIUS + Vector3.UP * HEIGHT * 0.5
		piece.rotation = Vector3(randf_range(-0.3, 0.3), -a, 0.0)
		var land := piece.global_position + out * randf_range(0.5, 1.3)
		land.y = global_position.y + 0.04
		var tw := piece.create_tween()
		tw.set_parallel(true)
		tw.tween_property(piece, "global_position:x", land.x, 0.45)
		tw.tween_property(piece, "global_position:z", land.z, 0.45)
		tw.tween_property(piece, "global_position:y", land.y, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(piece, "rotation:x", randf_range(1.2, 1.57) * (1.0 if randf() < 0.5 else -1.0), 0.45)
		tw.chain().tween_interval(STAVE_LIFETIME)
		tw.chain().tween_property(piece, "transparency", 1.0, 0.6)
		tw.chain().tween_callback(piece.queue_free)
