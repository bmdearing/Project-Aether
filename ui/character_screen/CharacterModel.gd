extends Node3D
## The created character as a 3D model: the one body used by the character
## creator, the Hero panel and the player in the world (PlayerBody).
## display() takes the saved profile (GameState.player_portrait) and the worn
## gear. Every variant is a mesh of avatar_base.glb on one skeleton; a look is
## which meshes show and how AvatarDye colours them.
##
## Armour comes in sets (tools/blender/build_worn_armour.py), one .glb each with
## meshes named <Slot>_<Piece>. To add one: build it, then list its bases in SETS.
## A set loads the first time one of its pieces is worn.

const Profile := preload("res://ui/character_screen/CharacterPortrait.gd")
const Arms := preload("res://entities/player/viewmodel/CharacterArms.gd")
const DYE := preload("res://ui/character_screen/AvatarDye.gdshader")
const BASE_MODEL := "res://assets/models/characters/avatar_base.glb"
const CLIPS := preload("res://assets/animations/player_body.res")

const OUTFITS := {"Ranger": "RangerVest", "Knight": "KnightPlate", "Sorceress": "SorceressSash"}
const STYLES := {"Sweep": "HairSweep", "Bob": "HairBob", "Crest": "HairCrest", "Hood": "Hood"}
const SET_FOLDER := "res://assets/models/equipment/worn/"
## Armour base -> set whose pieces it shows. Bases missing here use the older
## CHEST and HELMETS parts, or show nothing.
const SETS := {
	"helmet_line1": "plate", "helmet_line2": "guardian",
	"body_armour_line1": "plate", "body_armour_line2": "guardian",
	"gloves_line1": "plate", "boots_line1": "plate",
	"body_armour_line3": "leather", "body_armour_line4": "leather",
	"gloves_line2": "leather", "boots_line2": "leather", "boots_line4": "leather",
	"helmet_line4": "robe", "body_armour_line5": "robe", "gloves_line3": "robe", "boots_line3": "robe",
	"helmet_line5": "brigandine", "body_armour_line6": "brigandine",
	"gloves_line4": "brigandine", "boots_line5": "brigandine",
	"helmet_line6": "shroud", "body_armour_line7": "shroud", "gloves_line5": "shroud", "boots_line6": "shroud",
	"helmet_line7": "runic", "body_armour_line8": "runic", "gloves_line6": "runic", "boots_line7": "runic",
}
## Colour of the body's cloth under a set's chest, so gaps between plates stay
## dark. Other sets leave the sleeves in the character's cloth colour.
const UNDERSUIT := {"plate": Color(0.035, 0.035, 0.045), "guardian": Color(0.035, 0.035, 0.045),
	"brigandine": Color(0.13, 0.12, 0.13),
	"shroud": Color(0.075, 0.065, 0.095), "runic": Color(0.035, 0.035, 0.045)}
## Sets whose helmet leaves the face, and so a beard, showing.
const OPEN_FACED := ["leather", "robe", "brigandine"]
## Sets whose helmet leaves the hair showing too.
const SHOWS_HAIR := ["robe"]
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
const HELMETS := {"helmet_line3": "Hood"}

var rig: Node3D
var skeleton: Skeleton3D
var animator: AnimationPlayer
var parts := {}
var materials := {}
var chest_set := ""   # the set whose chest shows, if any
var _sets := {}   # set -> slot -> part names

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
		_dye(part, mesh)

func _dye(part: String, mesh: MeshInstance3D) -> void:
	var source := mesh.get_active_material(0) as BaseMaterial3D
	if not source or not source.albedo_texture:
		return
	var mat := ShaderMaterial.new()
	mat.shader = DYE
	mat.set_shader_parameter("atlas", source.albedo_texture)
	mat.set_shader_parameter("body", part == "Body")
	mat.set_shader_parameter("locks", part.begins_with("Hair"))
	materials[part] = mat
	mesh.material_override = mat

## Puts a set's meshes on this skeleton, hidden, as parts named <set>/<Slot>_<Piece>.
func _load_set(set_name: String) -> void:
	_sets[set_name] = {}
	var scene := (load(SET_FOLDER + set_name + ".glb") as PackedScene).instantiate()
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var slot := String(mesh.name).get_slice("_", 0)
		var part := set_name + "/" + String(mesh.name)
		mesh.owner = null
		mesh.get_parent().remove_child(mesh)
		skeleton.add_child(mesh)
		mesh.skeleton = NodePath("..")
		mesh.visible = false
		parts[part] = mesh
		_dye(part, mesh)
		_sets[set_name].get_or_add(slot, []).append(part)
	scene.free()

## Shows the set piece for one slot. False if this item has none.
func _wear(slot: String, piece: Armor) -> bool:
	var worn: String = SETS.get(piece.base_line_id, "") if piece else ""
	if worn != "" and not _sets.has(worn):
		_load_set(worn)
	for set_name: String in _sets:
		for part: String in _sets[set_name].get(slot, []):
			parts[part].visible = set_name == worn
	return worn != ""

func _ready() -> void:
	play("Idle", 0.0)

## Clips are player_body.res's: Idle, Walk, Jog_Fwd, Sprint, Crouch_Idle, Crouch_Fwd, Jump.
func play(clip: String, blend: float = 0.2) -> void:
	animator.play("body/" + clip, blend)

func display(raw: Dictionary, helmet: Armor = null, body: Armor = null, gloves: Armor = null,
		boots: Armor = null) -> void:
	var profile := Profile.normalize(raw)
	var chest: Array = CHEST.get(Arms.family(body), [OUTFITS[profile.Outfit], Color(1, 1, 1, 0)])
	var headgear: String = HELMETS.get(helmet.base_line_id, "") if helmet else ""
	if headgear == "":
		headgear = STYLES.get(profile.Style, "")
	var helmed := _wear("Helmet", helmet)
	var plated := _wear("Chest", body)
	chest_set = SETS[body.base_line_id] if plated else ""
	var gloved := _wear("Gloves", gloves)
	_wear("Boots", boots)
	for part in OUTFITS.values():
		parts[part].visible = part == chest[0] and not plated
	var bare_head: bool = not helmed or SETS[helmet.base_line_id] in SHOWS_HAIR
	var bare_chin: bool = not helmed or SETS[helmet.base_line_id] in OPEN_FACED
	for part in STYLES.values():
		parts[part].visible = part == headgear and bare_head
	parts.HairBeard.visible = profile.Detail == "Beard" and bare_chin
	parts.Belt.visible = not plated
	parts.Cuff_l.visible = not gloved
	parts.Cuff_r.visible = not gloved
	rig.scale.x = Profile.WIDTH[profile.Build]
	var colors := Arms.palette(profile, body, gloves)
	var sleeve: Color = colors.sleeve
	if plated:
		sleeve = UNDERSUIT.get(chest_set, Color(Profile.COLORS[profile.Mantle]))
	for part in materials:
		var mat: ShaderMaterial = materials[part]
		mat.set_shader_parameter("complexion", Color(Profile.COLORS[profile.Skin]))
		mat.set_shader_parameter("hair", Color(Profile.COLORS[profile.Hair]))
		mat.set_shader_parameter("iris", Color(Profile.COLORS[profile.Eyes]))
		mat.set_shader_parameter("cloth", sleeve if part == "Body" else Color(Profile.COLORS[profile.Mantle]))
	materials[chest[0]].set_shader_parameter("repaint", chest[1])
	for side in ["Cuff_l", "Cuff_r"]:
		materials[side].set_shader_parameter("repaint", Color(colors.cuff, 1.0 if gloves else 0.0))

## display() with everything `equipment` has on.
func display_worn(raw: Dictionary, equipment: EquipmentComponent) -> void:
	if equipment:
		display(raw, equipment.helmet, equipment.body_armour, equipment.gloves, equipment.boots)
	else:
		display(raw)
