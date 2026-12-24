extends RefCounted
## Both combat rigs use the first-person skeleton's named inverse binds.
## Fit the avatar's T-pose to those joints once, keeping the articulated
## first-person hands because the portrait has a single mitten finger loop.
const AVATAR := preload("res://assets/models/characters/avatar_base.glb")
const Profile := preload("res://ui/character_screen/CharacterPortrait.gd")
const Sets := preload("res://entities/player/viewmodel/ArmourSets.gd")
const DYE := preload("res://entities/player/viewmodel/ArmDye.gdshader")
const CUFF := {"Ranger": Color("784632"), "Knight": Color("c2c9d7"), "Sorceress": Color("edbe64")}
enum Part { SLEEVE, CUFFS, HANDS }
static var meshes := {}
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uv := PackedVector2Array()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var indices := PackedInt32Array()

## `geared` leaves the avatar's own cuffs off, for gloves that ArmGear shows.
## `covered` slims the sleeve to a lining under armour (ArmourSets.FULL_SLEEVES).
func build(hands: Mesh, skin: Skin, build_name: String, plate: bool, geared := false, covered := false) -> ArrayMesh:
	var key := build_name + ("_geared" if geared else "_plate" if plate else "") + ("_covered" if covered else "")
	if meshes.has(key):
		return meshes[key]
	var avatar := AVATAR.instantiate()
	var binds := {}
	for i in skin.get_bind_count():
		binds[skin.get_bind_name(i)] = i
	var width: float = Profile.WIDTH[build_name]
	var sleeve := width * (0.72 if covered else 1.0)
	_append(avatar.find_child("Avatar_Body", true, false), Part.SLEEVE, binds, sleeve)
	for side in ["r", "l"]:
		if not geared:
			_append(avatar.find_child("Avatar_Cuff_" + side, true, false), Part.CUFFS, binds, width * (1.09 if plate else 1.0))
		_wrist(side, binds, width)
		_joint(side, binds, 0.463012, -0.073, 0.059 * sleeve, Color.GREEN)
		_joint(side, binds, 0.706487, -0.0654, 0.031 * width, Color.BLUE)
	var detail := MeshInstance3D.new()
	detail.mesh = hands
	detail.skin = skin
	_append(detail, Part.HANDS, binds, width)
	detail.free()
	avatar.free()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	meshes[key] = mesh
	return mesh

# A flexible lining bridges the rigid avatar cuff and the narrower wrist
# through the deep bend when the support hand returns to the grip.
func _wrist(side: String, binds: Dictionary, width: float) -> void:
	const SEGMENTS := 16
	var sign_x := 1.0 if side == "l" else -1.0
	var start := vertices.size()
	for ring in 5:
		var x: float = [0.640, 0.681, 0.705, 0.715, 0.731][ring]
		var radius: float = [0.030 * width, 0.037 * width, 0.032, 0.029, 0.020][ring]
		var blend: float = [0.0, 0.0, 0.0, 0.95, 1.0][ring]
		for j in SEGMENTS:
			var angle := TAU * j / SEGMENTS
			var normal := Vector3(0, cos(angle), sign_x * sin(angle))
			vertices.append(Vector3(sign_x * x, 1.4555, -0.0654) + normal * radius)
			normals.append(normal)
			colors.append(Color.BLUE)
			uv.append(Vector2(0.70, 0.0))
			bones.append_array([binds["lowerarm_" + side], binds["hand_" + side], 0, 0])
			weights.append_array([1.0 - blend, blend, 0.0, 0.0])
			if ring > 0:
				var a := start + (ring - 1) * SEGMENTS + j
				var b := start + (ring - 1) * SEGMENTS + (j + 1) % SEGMENTS
				indices.append_array([a, a + SEGMENTS, b, b, a + SEGMENTS, b + SEGMENTS])

# Rounded fabric under the two moving edges. A single rigid weight keeps
# the cross section intact even when sleeve and forearm roll in opposition.
func _joint(side: String, binds: Dictionary, x: float, z: float, radius: float, mask: Color) -> void:
	const N := 16
	var sign_x := 1.0 if side == "l" else -1.0
	var center := Vector3(sign_x * x, 1.4555, z)
	var start := vertices.size()
	for row in 9:
		var angle := PI * (row / 8.0 - 0.5)
		for j in N:
			var t := TAU * j / N
			var n := Vector3(sin(angle), cos(angle) * cos(t), cos(angle) * sin(t))
			vertices.append(center + radius * n)
			normals.append(n)
			colors.append(mask)
			uv.append(Vector2(x, 0.0))
			bones.append_array([binds["lowerarm_" + side], 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
			if row > 0:
				var a := start + (row - 1) * N + j
				var b := start + (row - 1) * N + (j + 1) % N
				indices.append_array([a, a + N, b, b, a + N, b + N])

## A point on the avatar's T-pose arm, moved to the first-person skeleton's:
## shoulder, elbow and wrist line up without scaling grip distances. `cuff` is
## how much it draws back from the wrist with the forearm's gear.
static func fit(v: Vector3, width: float, cuff := 0.0) -> Vector3:
	var d := absf(v.x)
	var t := (d - 0.4663) / (0.2744 if d < 0.4663 else 0.2726)
	var x := 0.463012 + t * (0.251 if t < 0 else 0.243475)
	return Vector3(signf(v.x) * (x - cuff * 0.015 * smoothstep(0.56, 0.69, x)), 1.4555 + (v.y - 1.440801) * width,
		-0.073 + absf(t) * 0.0076 + (v.z + 0.0701 - absf(t) * 0.0047) * width)

func _append(source: MeshInstance3D, part: Part, binds: Dictionary, width: float) -> void:
	var a := source.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var mapped := {}
	for i in range(0, ids.size(), 3):
		var center := (pos[ids[i]] + pos[ids[i+1]] + pos[ids[i+2]]) / 3.0
		var x := absf(center.x)
		# Cut between deltoid and torso, and at the last wrist loop.
		if part == Part.SLEEVE and (center.y < 1.3 or x < 0.24 or x > 0.727):
			continue
		if part == Part.HANDS and x < 0.69:
			continue
		var upper := part == Part.SLEEVE and x < 0.4663
		for k in 3:
			var j := ids[i+k]
			var id := j + (pos.size() if upper else 0)
			if mapped.has(id):
				indices.append(mapped[id])
				continue
			mapped[id] = vertices.size()
			indices.append(vertices.size())
			var v := pos[j]
			if part != Part.HANDS:
				var d := absf(v.x)
				var t := (d - 0.4663) / (0.2744 if d < 0.4663 else 0.2726)
				v = fit(v, width, 1.0 if part == Part.CUFFS else 0.0)
				if part == Part.SLEEVE:
					v.x = signf(v.x) * minf(absf(v.x), 0.655)
					# Sink both sleeve ends into the rounded elbow instead of
					# exposing the hard edge of a cut triangle during flexion.
					var seam := smoothstep(0.0, 0.038, absf(absf(v.x) - 0.463012))
					var mid := Vector2(1.4555, -0.073 + absf(t) * 0.0076)
					var radial := Vector2(v.y, v.z) - mid
					var taper := smoothstep(0.5, 0.69, absf(v.x))
					var radius := lerpf(0.052, 0.031, taper) * width
					var fitted := mid + radial.normalized() * lerpf(0.045 * width, maxf(radius, radial.length() * (1.0 - taper * 0.20)), seam)
					v.y = fitted.x
					v.z = fitted.y
			vertices.append(v)
			normals.append(a[Mesh.ARRAY_NORMAL][j])
			colors.append([Color.GREEN, Color.BLUE, Color.RED][part])
			uv.append(Vector2(absf(v.x), v.y))
			if part != Part.HANDS:
				var joint := ("upperarm_" if upper else "lowerarm_") + ("l" if v.x > 0 else "r")
				bones.append_array([binds[joint], 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
				continue
			for b in 4:
				var slot := j * 4 + b
				var bone := source.skin.get_bind_name(a[Mesh.ARRAY_BONES][slot])
				bones.append(binds[bone])
				weights.append(a[Mesh.ARRAY_WEIGHTS][slot])

# Keep rolled gear visually tied to its base, even when an affix adds a defense.
const FAMILIES := {
	"gloves_line1": 1, "gloves_line2": 2, "gloves_line3": 4,
	"gloves_line4": 3, "gloves_line5": 6, "gloves_line6": 5,
	"body_armour_line1": 1, "body_armour_line2": 1, "body_armour_line3": 2,
	"body_armour_line4": 2, "body_armour_line5": 4, "body_armour_line6": 3,
	"body_armour_line7": 6, "body_armour_line8": 5,
}

static func family(piece: Armor) -> int:
	if not piece:
		return 0
	if FAMILIES.has(piece.base_line_id):
		return FAMILIES[piece.base_line_id]
	return int(piece.armor_value > 0) + 2 * int(piece.evasion_value > 0) + 4 * int(piece.ward_value > 0)

## Palm, cuff and sleeve colours for a profile and what it wears, shared by the
## first-person arms and the whole-body model (CharacterModel).
static func palette(profile: Dictionary, body: Armor, gloves: Armor) -> Dictionary:
	var hand := family(gloves)
	var coat := family(body)
	var leather := Color("74452e")
	var steel := Color("92a5b3")
	var cloth := Color(Profile.COLORS[profile.Mantle])
	var shades := [Color(Profile.COLORS[profile.Skin]), Color("454146"), leather, Color("493127"),
		Color("d5bb90"), Color("353447"), Color("302938"), Color("414247")]
	var trims := [CUFF[profile.Outfit], steel, Color("955839"), Color("947859"),
		Color("bba785"), Color("bd9052"), Color("49394f"), steel]
	var sleeve := cloth if coat == 0 else cloth.lerp(trims[coat], 0.68)
	if body and body.base_line_id == "body_armour_line2":
		sleeve = sleeve.darkened(0.32)
	elif body and body.base_line_id == "body_armour_line4":
		sleeve = cloth.lerp(leather, 0.22)
	return {"palm": shades[hand], "cuff": trims[hand], "sleeve": sleeve}

static func dress(mi: MeshInstance3D, profile: Dictionary, body: Armor, gloves: Armor) -> void:
	var mat := mi.material_override as ShaderMaterial
	if not mat or mat.shader != DYE:
		mat = ShaderMaterial.new()
		mat.shader = DYE
		mi.material_override = mat
	var look := palette(profile, body, gloves)
	var hand := family(gloves)
	var coat := family(body)
	mat.set_shader_parameter("skin", look.palm)
	mat.set_shader_parameter("cuff", look.cuff)
	mat.set_shader_parameter("sleeve", look.sleeve)
	mat.set_shader_parameter("metal", 0.65 if hand & 1 or (hand == 0 and profile.Outfit != "Ranger") else 0.0)
	mat.set_shader_parameter("glove", hand)
	mat.set_shader_parameter("coat", coat)
	# Under a set's own pieces (ArmGear) the arm is only the lining.
	var chest_set := Sets.of(body)
	if chest_set != "":
		mat.set_shader_parameter("sleeve", Sets.UNDERSUIT.get(chest_set, Color(Profile.COLORS[profile.Mantle])))
		mat.set_shader_parameter("coat", 0)
	var glove_set := Sets.of(gloves)
	if glove_set != "":
		var palm: Color = Sets.PALMS[glove_set]
		mat.set_shader_parameter("skin", palm)
		mat.set_shader_parameter("cuff", palm.lightened(0.08))
		mat.set_shader_parameter("metal", 0.0)
		mat.set_shader_parameter("glove", hand & 4 if glove_set == "robe" else 2)
