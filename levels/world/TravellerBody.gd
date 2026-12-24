extends Node3D
## Visual identity belongs to the saved agent, independent of population RNG.
const Model := preload("res://ui/character_screen/CharacterModel.gd")
const Profile := preload("res://ui/character_screen/CharacterPortrait.gd")
# Outfit, mantle palette, chest line, boot line. Visual roles only.
const LOOKS := {
	"wanderer": ["Ranger", ["Moss", "Wine", "Slate"], 0, 4],
	"courier": ["Ranger", ["Petrol", "Moss"], 3, 2],
	"pilgrim": ["Sorceress", ["Wine", "Plum"], 5, 3],
	"guard": ["Knight", ["Slate", "Wine"], 6, 5],
	"merchant": ["Sorceress", ["Petrol", "Plum", "Wine"], 0, 2],
	"scout": ["Ranger", ["Slate", "Moss"], 4, 4],
}
var model := Model.new()
var look: Dictionary
var _clip := ""

static func appearance(id: int, kind := "traveller") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("traveller-v1/%d" % id)
	var role: String = kind if LOOKS.has(kind) else LOOKS.keys()[rng.randi_range(0, LOOKS.size() - 1)]
	var spec: Array = LOOKS[role]
	var profile := Profile.roll(rng)
	profile.Outfit = spec[0]
	profile.Mantle = spec[1][rng.randi_range(0, spec[1].size() - 1)]
	profile.Skin = Profile.OPTIONS.Skin[rng.randi_range(0, 4)]
	profile.Hair = Profile.OPTIONS.Hair[rng.randi_range(0, 4)]
	profile.Detail = "Beard" if rng.randf() < 0.28 else "None"
	if profile.Style == "Shaved":
		profile.Style = "Bob" if role == "merchant" else "Sweep"
	if role == "scout":
		profile.Style = "Hood"
	return {"role": role, "profile": profile, "height": rng.randf_range(0.93, 1.07), "phase": rng.randf()}

static func piece(slot: String, line: int) -> Armor:
	if line == 0:
		return null
	var item := Armor.new()
	item.base_line_id = slot + "_line" + str(line)
	return item

func _init(id: int, kind := "traveller") -> void:
	name = "Agent%d" % id
	look = appearance(id, kind)
	model.rotation.y = PI
	model.scale = Vector3.ONE * float(look.height)
	add_child(model)
	var spec: Array = LOOKS[look.role]
	var helm := piece("helmet", 5 if look.role == "guard" else 0)
	model.display(look.profile, helm, piece("body_armour", spec[2]), null, piece("boots", spec[3]))

	# Desaturate bright armour with a partial dye, retaining seams and metalwork.
	var tint := Color(Profile.COLORS[look.profile.Mantle])
	for part: String in model.materials:
		var mat: ShaderMaterial = model.materials[part]
		if part.contains("/Chest_"):
			mat.set_shader_parameter("repaint", Color(tint.darkened(0.25), 0.46))
		elif part == "Body":
			mat.set_shader_parameter("iris", Color(Profile.COLORS[look.profile.Eyes]).darkened(0.45))

func gait(moving: bool, speed: float) -> void:
	var clip := "Walk" if moving else "Idle"
	if clip == _clip:
		return
	model.play(clip, 0.0 if _clip.is_empty() else 0.24)
	model.animator.speed_scale = speed / (1.35 * float(look.height)) if moving else 0.92 + 0.16 * float(look.phase)
	if _clip.is_empty():
		model.animator.seek(model.animator.current_animation_length * float(look.phase), true)
	_clip = clip
