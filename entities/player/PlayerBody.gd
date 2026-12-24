extends Node3D
## The player's own body in the world, child of the Player: the character
## made in the creator (CharacterModel), walking under the camera.
## The first-person arms and weapon stay a separate viewmodel, so you see only
## the body below the chest. The whole body, head and arms included, still
## casts your shadow.

const CharacterModel := preload("res://ui/character_screen/CharacterModel.gd")
## Render layer of the shadow caster. The hip lantern skips it: its light sits
## inside the body and would throw a huge shadow around you.
const SHADOW_LAYER := 17
## Bones whose triangles you see when looking down.
const SEEN_BONES: Array[StringName] = [&"pelvis", &"spine_01", &"spine_02", &"thigh_l", &"thigh_r",
	&"calf_l", &"calf_r", &"foot_l", &"foot_r", &"ball_l", &"ball_r", &"ball_leaf_l", &"ball_leaf_r"]
const SEEN_PARTS := ["Body", "Belt", "SorceressSash"]
## Pieces of armour sets you see when looking down; their boots always are.
const SEEN_PIECES := ["Chest_Cuirass", "Chest_Fauld", "Chest_Tabard", "Chest_TabardBack", "Chest_Tasset_l", "Chest_Tasset_r",
	"Chest_Cuisse_l", "Chest_Cuisse_r", "Chest_Coat", "Chest_Belt", "Chest_Buckle", "Chest_Pouch0", "Chest_Pouch1", "Chest_Pouch2",
	"Chest_TailFront_l", "Chest_TailFront_r", "Chest_TailBack_l", "Chest_TailBack_r", "Chest_Robe", "Chest_SkirtFront_l",
	"Chest_SkirtFront_r", "Chest_SkirtBack", "Chest_Stole", "Chest_Sash", "Chest_Vial_l", "Chest_Vial_r",
	"Chest_Brigandine", "Chest_Pouch", "Chest_MailFront", "Chest_MailBack", "Chest_FauldFront_l", "Chest_FauldFront_r",
	"Chest_FauldBack_l", "Chest_FauldBack_r", "Chest_RunePlate", "Chest_Tunic", "Chest_SashTail", "Chest_RagFront_l",
	"Chest_RagFront_r", "Chest_RagSide_l", "Chest_RagSide_r", "Chest_Legging_l", "Chest_Legging_r"]
## The body stands this far behind the camera, further when crouched.
const BACK := 0.24
const CROUCH_BACK := 0.42
const MOVING := 0.4
const JOG_SPEED := 3.6
const SPRINT_SPEED := 7.5
const AIR_DELAY := 0.12
## The hips turn up to this far toward a sideways step.
const MAX_TURN := deg_to_rad(65.0)
const TURN_RATE := 10.0
## Share of each clip at which the left foot lands (tools/models/build_player_clips).
const LANDING := {"Walk": 0.0, "Jog_Fwd": 0.95, "Sprint": 0.85, "Crouch_Fwd": 0.97}

## How uneven the cut's rim may be, in metres.
const CUT_DEPTH := 0.1
## Parts that reach up past the waist, cut off there.
const TRIMMED := ["Body", "Chest_Cuirass", "Chest_Coat", "Chest_Robe", "Chest_Brigandine", "Chest_RunePlate", "Chest_Tunic"]

static var _trimmed := {}   # [mesh, capped] -> its cut-off copy

var model := CharacterModel.new()
var clip := ""
var _player: Player
var _seen := {}      # part -> its visible copy, null when you never see it
var _turn := 0.0
var _air := 0.0
var _stride := 0.0

func _init(player: Player) -> void:
	name = "PlayerBody"
	_player = player
	process_physics_priority = 2   # after Footsteps has counted this frame's stride

func _ready() -> void:
	add_child(model)
	model.rotation.y = PI   # the rig faces +Z
	position.z = BACK
	refresh()

## Leaves a new part of the model as shadow only, plus a visible copy if you see it.
func _adopt(part: String) -> void:
	var source: MeshInstance3D = model.parts[part]
	source.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	source.layers = 1 << (SHADOW_LAYER - 1)
	_seen[part] = null
	var piece := part.get_slice("/", 1) if "/" in part else part
	if part not in SEEN_PARTS and piece not in SEEN_PIECES and not piece.begins_with("Boots_"):
		return
	var seen := MeshInstance3D.new()
	seen.mesh = _trim(source) if piece in TRIMMED else source.mesh
	seen.skin = source.skin
	seen.material_override = source.material_override
	seen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	seen.layers = 1 << (ViewmodelMaterials.LAYER - 1)   # not on the minimap
	source.get_parent().add_child(seen)
	seen.skeleton = seen.get_path_to(model.skeleton)
	_seen[part] = seen

## Call when the gear or the saved look changes.
func refresh() -> void:
	model.display_worn(GameState.player_portrait, _player.equipment)
	for part: String in model.parts:
		if not _seen.has(part):
			_adopt(part)
		if _seen[part]:
			_seen[part].visible = model.parts[part].visible
	# Under a set's chest that piece closes the waist, and the body stops at the hips.
	_seen.Body.mesh = _trim(model.parts.Body, model.chest_set == "")

func _physics_process(delta: float) -> void:
	var flat := _player.global_basis.inverse() * _player.velocity
	flat.y = 0.0
	var speed := 0.0 if _player.riding or _player.ledge_climb.busy() else flat.length()
	_air = 0.0 if _player.is_on_floor() or _player.riding else _air + delta
	var crouched := _player._is_crouching or _player._is_sliding
	var next := _pick_clip(speed, crouched)
	if next != clip:
		clip = next
		model.play(clip)
	# Backpedalling plays the step in reverse, with the hips turned the other way.
	var heading := atan2(-flat.x, -flat.z) if speed > MOVING else 0.0
	var backward := absf(heading) > PI * 0.5 + 0.1
	if backward:
		heading = wrapf(heading + PI, -PI, PI)
	_turn = lerp_angle(_turn, clampf(heading, -MAX_TURN, MAX_TURN), minf(TURN_RATE * delta, 1.0))
	rotation.y = _turn
	position.z = move_toward(position.z, CROUCH_BACK if crouched else BACK, delta)
	_keep_stride(delta, -1.0 if backward else 1.0)

func _pick_clip(speed: float, crouched: bool) -> String:
	if _air > AIR_DELAY or _player.ledge_climb.busy():
		return "Jump"
	if crouched:
		return "Crouch_Fwd" if speed > MOVING and not _player._is_sliding else "Crouch_Idle"
	if speed <= MOVING:
		return "Idle"
	if speed < JOG_SPEED:
		return "Walk"
	return "Jog_Fwd" if speed < SPRINT_SPEED else "Sprint"

## Runs the step clips off the footstep clock, so a foot lands on each sound.
func _keep_stride(delta: float, direction: float) -> void:
	if not LANDING.has(clip):
		model.animator.speed_scale = 1.0
		return
	# Two footfalls to a cycle; whole numbers are the left foot landing.
	var stride := (_player.footsteps.stride_phase + PI * 0.5) / (TAU * 2.0)
	var rate := (stride - _stride) / delta
	_stride = stride
	var length := model.animator.current_animation_length
	var target := fposmod(stride * direction + LANDING[clip], 1.0)
	var error := wrapf(target - model.animator.current_animation_position / length, -0.5, 0.5)
	model.animator.speed_scale = clampf((rate * direction + error * 6.0) * length, -3.0, 3.0)

## A mesh without the chest, head and arms, which would fill the view.
static func _trim(source: MeshInstance3D, capped := true) -> ArrayMesh:
	var key := [source.mesh, capped]
	if _trimmed.has(key):
		return _trimmed[key]
	var arrays := source.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / count
	var keep := PackedByteArray()
	keep.resize(count)
	for v in count:
		var heaviest := v * per
		for i in per:
			if weights[v * per + i] > weights[heaviest]:
				heaviest = v * per + i
		var bone := String(source.skin.get_bind_name(bones[heaviest]))
		keep[v] = int(bone in SEEN_BONES and (capped or not bone.begins_with("spine")))
	var kept := PackedInt32Array()
	var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, all.size(), 3):
		if keep[all[i]] and keep[all[i + 1]] and keep[all[i + 2]]:
			kept.append_array([all[i], all[i + 1], all[i + 2]])
	if capped:
		var cap := _waist_cap(arrays[Mesh.ARRAY_VERTEX], kept)
		_flatten_cap(arrays, cap, count, _plain_uv(source, arrays[Mesh.ARRAY_TEX_UV], cap))
		for i in cap.size():
			kept.append(count + i)
	arrays[Mesh.ARRAY_INDEX] = kept
	var cut := ArrayMesh.new()
	cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	_trimmed[key] = cut
	return cut

## Gives the cap corners of its own, all on one spot of the texture. Sharing the
## rim's would smear rivets and engraving across it.
static func _flatten_cap(arrays: Array, cap: PackedInt32Array, count: int, uv: Vector2) -> void:
	for slot in arrays.size():
		if slot == Mesh.ARRAY_INDEX or arrays[slot] == null:
			continue
		var data: Variant = arrays[slot]
		var per: int = data.size() / count
		for v in cap:
			data.append_array(data.slice(v * per, (v + 1) * per))
		arrays[slot] = data
	for i in cap.size():
		arrays[Mesh.ARRAY_TEX_UV][count + i] = uv
		var side: Vector3 = arrays[Mesh.ARRAY_NORMAL][count + i]
		arrays[Mesh.ARRAY_NORMAL][count + i] = (side + Vector3.UP).normalized()   # shades like a shallow dome

## The spot on the rim whose paint is of middling brightness: bare material, not a line or a highlight.
static func _plain_uv(source: MeshInstance3D, uvs: PackedVector2Array, rim: PackedInt32Array) -> Vector2:
	if rim.is_empty():
		return Vector2.ZERO
	var spots: Array[Vector2] = []
	for v in rim:
		if uvs[v] not in spots:
			spots.append(uvs[v])
	var mat := source.mesh.surface_get_material(0) as BaseMaterial3D
	if mat and mat.albedo_texture:
		var image := mat.albedo_texture.get_image()
		if image.is_compressed():
			image.decompress()
		var size := Vector2(image.get_size())
		var bright := func(uv: Vector2) -> float:
			return image.get_pixelv(Vector2i((uv * size).clamp(Vector2.ZERO, size - Vector2.ONE))).get_luminance()
		spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return bright.call(a) < bright.call(b))
	return spots[spots.size() / 2]

## Triangles closing the cut at the waist, so you can't see down into the body.
## Edges further down are the armour's own hem, which stays open.
## Vertices are matched by position, since texture seams double some of them.
static func _waist_cap(points: PackedVector3Array, triangles: PackedInt32Array) -> PackedInt32Array:
	var uses := {}
	for i in triangles.size():
		var a := triangles[i]
		var b := triangles[i - 2] if i % 3 == 2 else triangles[i + 1]
		var ends := [points[a].snappedf(0.0001), points[b].snappedf(0.0001)]
		ends.sort()
		if uses.has(ends):
			uses[ends] = []
		else:
			uses[ends] = [a, b]
	var top := -INF
	for edge: Array in uses.values():
		if not edge.is_empty():
			top = maxf(top, points[edge[0]].y)
	var cap := PackedInt32Array()
	var apex := -1
	for edge: Array in uses.values():
		if edge.is_empty() or points[edge[0]].y < top - CUT_DEPTH:
			continue
		if apex < 0:
			apex = edge[0]
		cap.append_array([apex, edge[0], edge[1]])
	return cap
