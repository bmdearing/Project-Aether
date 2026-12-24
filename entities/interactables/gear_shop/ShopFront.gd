extends Node3D
## Local +Z faces the square. The GearShop scene supplies the solid counter.
const BRASS := Color("c69146")
const IRON := Color("212328")
const WOOD := Color("653e29")
const CREAM := Color("ffdf96")

func build(title: String, trade: int) -> void:
	var cloth: Color = [IRON, Color("34557a"), Color("913927"), Color("176454")][trade]
	for side in [-1, 1]:
		_part(Vector3(side * 1.26, 1.47, 0), Vector3(.09, 2.94, .09), IRON)
		for y in [.16, 2.1, 2.65]:
			_part(Vector3(side * 1.26, y, 0), Vector3(.14, .11, .14), BRASS)
		_part(Vector3(side * 1.26, 2.38, .12), Vector3(.14, .32, .14), CREAM, true)
	_part(Vector3(0, 2.55, 0), Vector3(2.54, .51, .12), BRASS)
	_part(Vector3(0, 2.55, .07), Vector3(2.47, .44, .04), IRON)
	var sign := Label3D.new()
	sign.text = title.to_upper()
	sign.position = Vector3(0, 2.55, .1)
	sign.font_size = 72
	sign.pixel_size = .0031
	sign.modulate = CREAM
	sign.visibility_range_end = 65
	add_child(sign)
	for i in range(-4, 5):
		var fabric := cloth if i % 2 == 0 else cloth.lightened(.18)
		_part(Vector3(i * .32, 3, 0), Vector3(.32, .07, 1.85), fabric).rotation.x = .19
		_part(Vector3(i * .32, 2.76, .90), Vector3(.32, .17, .05), fabric)
	_part(Vector3(0, 1.1, 0), Vector3(1.94, .09, .96), WOOD)
	_part(Vector3(0, .63, .42), Vector3(1.53, .81, .05), cloth)
	for y in [.22, 1.02]:
		_part(Vector3(0, y, .46), Vector3(1.63, .04, .04), BRASS)
	if trade == 1:
		for i in range(3):
			var c := Vector3(-.56 + .21 * (i % 2), 1.26 + .23 * i, 0)
			_part(c, Vector3(.52, .23, .36), WOOD.lightened(.09 * i))
			for x in [-.16, .16]:
				_part(c + Vector3(x, 0, 0), Vector3(.04, .24, .37), BRASS)
	elif trade == 2:
		for x in [-.56, .56]:
			_part(Vector3(x, 1.46, 0), Vector3(.47, .64, .47), WOOD, false, true)
			for y in [1.21, 1.68]:
				_part(Vector3(x, y, 0), Vector3(.49, .06, .49), IRON, false, true)
			_part(Vector3(x, 1.41, .25), Vector3(.07, .13, .07), BRASS)
	else:
		for i in range(7):
			var x := (i - 3) * .22
			var h := .21 + .07 * (i % 3)
			_part(Vector3(x, 1.145 + h / 2, 0), Vector3(.15, h, .15), [Color("41dcb0"), Color("dd593a"), Color("548aff")][i % 3], true, true)
			_part(Vector3(x, 1.21 + h, 0), Vector3(.07, .14, .07), BRASS, false, true)

func _part(at: Vector3, size: Vector3, tint: Color, glow := false, round_body := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	if round_body:
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 12
		cylinder.top_radius = size.x / 2
		cylinder.bottom_radius = size.x / 2
		cylinder.height = size.y
		part.mesh = cylinder
	else:
		var box := BoxMesh.new()
		box.size = size
		part.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = .65 if tint in [IRON, BRASS] else 0
	mat.emission_enabled = glow
	mat.emission = tint
	part.material_override = mat
	part.position = at
	part.visibility_range_end = 65
	add_child(part)
	return part
