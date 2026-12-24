extends Node3D
## The created character as a 3D model: the one body used by the character
## creator, the Hero panel and the player in the world (PlayerBody).
## display() takes the saved profile (GameState.player_portrait) and the worn
## gear. Every variant is a mesh of avatar_base.glb on one skeleton; a look is
## which meshes show and how AvatarDye colours them.
##
## To add an armour model: skin a mesh named Avatar_<Part> to the rig in
## tools/blender/build_avatar.py, then name <Part> in CHEST or HELMETS.

const Profile := preload("res://ui/character_screen/CharacterPortrait.gd")
const Arms := preload("res://entities/player/viewmodel/CharacterArms.gd")
const DYE := preload("res://ui/character_screen/AvatarDye.gdshader")
const BASE_MODEL := "res://assets/models/characters/avatar_base.glb"
const CLIPS := preload("res://assets/animations/player_body.res")

const OUTFITS := {"Ranger": "RangerVest", "Knight": "KnightPlate", "Sorceress": "SorceressSash"}
const STYLES := {"Sweep": "HairSweep", "Bob": "HairBob", "Crest": "HairCrest", "Hood": "Hood"}
## Chest piece for each body armour family (CharacterArms.family) and its
## repaint: alpha is how far the paint moves to that colour.
const CHEST := {
	1: ["KnightPlate", Color(1, 1, 1, 0)],              # Armour
	2: ["RangerVest", Color(1, 1, 1, 0)],               # Evasion
	3: ["RangerVest", Color(0.42, 0.44, 0.47, 0.75)],   # Armour + Evasion
	4: ["SorceressSash", Color(1, 1, 1, 0)],            # Ward
	5: ["KnightPlate", Color(0.36, 0.5, 0.78, 0.6)],    # Armour + Ward
	6: ["SorceressSash", Color(0.2, 0.16, 0.26, 0.8)],  # Evasion + Ward
}
## Helmet base -> part worn over the head. Bases missing here show no helmet yet.
const HELMETS := {"helmet_line3": "Hood", "helmet_line6": "Hood"}

var rig: Node3D
var skeleton: Skeleton3D
var animator: AnimationPlayer
var parts := {}
var materials := {}

func _init() -> void:
	name = "CharacterModel"
	rig = (load(BASE_MODEL) as PackedScene).instantiate()
	add_child(rig)
	skeleton = rig.find_children("*", "Skeleton3D", true, false)[0]
	animator = rig.find_children("*", "AnimationPlayer", true, false)[0]
	animator.add_animation_library("body", CLIPS)
	for mesh: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		var part := String(mesh.name).trim_prefix("Avatar_")
		parts[part] = mesh
		var source := mesh.get_active_material(0) as BaseMaterial3D
		if not source or not source.albedo_texture:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = DYE
		mat.set_shader_parameter("atlas", source.albedo_texture)
		mat.set_shader_parameter("body", part == "Body")
		mat.set_shader_parameter("locks", part.begins_with("Hair"))
		materials[part] = mat
		mesh.material_override = mat

func _ready() -> void:
	play("Idle", 0.0)

## Clips are player_body.res's: Idle, Walk, Jog_Fwd, Sprint, Crouch_Idle, Crouch_Fwd, Jump.
func play(clip: String, blend: float = 0.2) -> void:
	animator.play("body/" + clip, blend)

func display(raw: Dictionary, helmet: Armor = null, body: Armor = null, gloves: Armor = null) -> void:
	var profile := Profile.normalize(raw)
	var chest: Array = CHEST.get(Arms.family(body), [OUTFITS[profile.Outfit], Color(1, 1, 1, 0)])
	var headgear: String = HELMETS.get(helmet.base_line_id, "") if helmet else ""
	if headgear == "":
		headgear = STYLES.get(profile.Style, "")
	for part in OUTFITS.values():
		parts[part].visible = part == chest[0]
	for part in STYLES.values():
		parts[part].visible = part == headgear
	parts.HairBeard.visible = profile.Detail == "Beard"
	rig.scale.x = Profile.WIDTH[profile.Build]
	var colors := Arms.palette(profile, body, gloves)
	for part in materials:
		var mat: ShaderMaterial = materials[part]
		mat.set_shader_parameter("complexion", Color(Profile.COLORS[profile.Skin]))
		mat.set_shader_parameter("hair", Color(Profile.COLORS[profile.Hair]))
		mat.set_shader_parameter("iris", Color(Profile.COLORS[profile.Eyes]))
		mat.set_shader_parameter("cloth", colors.sleeve if part == "Body" else Color(Profile.COLORS[profile.Mantle]))
	materials[chest[0]].set_shader_parameter("repaint", chest[1])
	for side in ["Cuff_l", "Cuff_r"]:
		materials[side].set_shader_parameter("repaint", Color(colors.cuff, 1.0 if gloves else 0.0))

## display() with everything `equipment` has on.
func display_worn(raw: Dictionary, equipment: EquipmentComponent) -> void:
	if equipment:
		display(raw, equipment.helmet, equipment.body_armour, equipment.gloves)
	else:
		display(raw)
