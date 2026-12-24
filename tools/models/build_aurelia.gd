extends SceneTree
## Bake with Godot --headless --path . --script tools/models/build_aurelia.gd
## Pinnacle-specific geometry. The wing shader consumes UV2 for travel and phase.
## The hero mesh is skinned. Rigid accessories follow bone attachments.
const INK := Color("191b27")
const RED := Color("811c2c")
const WINE := Color("68172a")
const RUBY := Color("ec3242")
const BONE := Color("e1d7bc")
const GOLD := Color("d3ad6f")
const BRASS := Color("906341")
const EYE := Color("7dffed")
var rig := Node3D.new()
var parts := {}
var surfaces := {}
var library := AnimationLibrary.new()
var paint := StandardMaterial3D.new()
var light := StandardMaterial3D.new()

func joint(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var part := Node3D.new()
	part.name = label
	parent.add_child(part)
	part.owner = rig
	part.position = at
	parts[label] = part
	surfaces.clear()
	return part

# Sections are [height, half width, half depth, optional x and z offsets].
func loft(color: Color, rows: Array, sides := 12, origin := Vector3.ZERO, tilt := 0.0) -> void:
	var glow := color == EYE
	if not surfaces.has(glow):
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_material(light if glow else paint)
		surfaces[glow] = builder
	var st: SurfaceTool = surfaces[glow]
	var prev := PackedVector3Array()
	for row in rows:
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * i / sides
			var v := Vector3(sin(a)*row[1], row[0], cos(a)*row[2])
			if row.size() > 3:
				v.x += row[3]
			if row.size() > 4:
				v.z += row[4]
			ring.append(origin + v.rotated(Vector3.BACK, tilt))
		if prev.size():
			for i in sides:
				var j := (i+1)%sides
				if sides<12:
					tri(st, color, prev[i], ring[i], ring[j])
					tri(st, color, prev[i], ring[j], prev[j])
					continue
				# Smooth around a ring, preserving the hard bevel between rows.
				var ni := (ring[i]-prev[i]).cross(ring[(i+1)%sides]-ring[(i+sides-1)%sides]).normalized()
				var nj := (ring[j]-prev[j]).cross(ring[(j+1)%sides]-ring[i]).normalized()
				if ni.is_zero_approx() or nj.is_zero_approx():
					tri(st,color,prev[i],ring[i],ring[j])
					tri(st,color,prev[i],ring[j],prev[j])
					continue
				st.set_color(color)
				for v in [prev[i],ring[i],ring[j],prev[i],ring[j],prev[j]]:
					st.set_normal(-ni if v==prev[i] or v==ring[i] else -nj)
					st.add_vertex(v)
		prev = ring

func tri(st: SurfaceTool, color: Color, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (c-a).cross(b-a).normalized()
	if n.is_zero_approx():
		return
	st.set_normal(n)
	st.set_color(color)
	for v in [a,b,c]:
		st.add_vertex(v)

func gem(color: Color, at: Vector3, w: float, h: float, d: float, tilt := 0.0) -> void:
	loft(color, [[-h,0,0],[0,w,d],[h,0,0]], 6, at, tilt)

# Size the shell separately so proportions never scale child joints or the wings.
func finish(part: Node3D, width := 1.0, depth := 1.0) -> void:
	var mesh := ArrayMesh.new()
	for st in surfaces.values():
		st.index()
		st.commit(mesh)
	var skin := MeshInstance3D.new()
	skin.name = "Shell"
	skin.mesh = mesh
	skin.scale = Vector3(width,1.0,depth)
	part.add_child(skin)
	skin.owner = rig

# Convex cross sections along an arbitrary axis, with tapered ends.
func rod(c: Color, a: Vector3, b: Vector3, r: float, tip: float, sides := 12) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.BACK if absf(axis.z)<.95 else Vector3.UP).normalized()
	var v := axis.cross(u)
	if not surfaces.has(false):
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_material(paint)
		surfaces[false] = builder
	var st: SurfaceTool = surfaces[false]
	for i in sides:
		var t := TAU*i/sides
		var q := t+TAU/sides
		var n := u*cos(t)+v*sin(t)
		var m := u*cos(q)+v*sin(q)
		tri(st,c,a+n*r,b+n*tip,b+m*tip)
		tri(st,c,a+n*r,b+m*tip,a+m*r)
		tri(st,c,a,a+n*r,a+m*r)
		tri(st,c,b,b+m*tip,b+n*tip)

var skeleton: Skeleton3D
var joints := {}


# All accessories are authored in the same metre space as the rest mesh.
func socket(bone: String) -> Node3D:
	var mount := BoneAttachment3D.new()
	mount.name = bone + "_mount"
	skeleton.add_child(mount)
	mount.owner = rig
	mount.bone_name = bone
	var frame := Node3D.new()
	mount.add_child(frame)
	frame.name = "Frame"
	frame.owner = rig
	frame.basis = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).basis.inverse()
	return frame

# A fitted gorget, layered shoulder shells and a separate tabard avoid
# stretching the metal trim with the skin at the armpits and groin.
func vestments(chest: Node3D) -> void:
	var collar := joint(chest,"Gorget",Vector3(0,.133,-.014))
	loft(WINE,[[-.036,0,0],[-.024,.158,.115],[.013,.128,.098],[.056,.084,.078],[.083,.078,.075],[.083,0,0]],36)
	for y in [.052,.079]:
		loft(GOLD,[[y-.003,.087,.08],[y,.089,.081],[y+.003,.087,.079]],36)
	for s in [-1,1]:
		var prev := Vector3(0,-.112,.188)
		for i in range(1,19):
			var t := i/18.0
			var next := Vector3(s*(.048*t+.106*t*t),-.112+.151*t,.188-.128*pow(t,1.6))
			rod(GOLD,prev,next,.005,.005,8)
			prev = next
	gem(GOLD,Vector3(0,-.105,.189),.025,.05,.009)
	gem(RUBY,Vector3(0,-.105,.197),.015,.032,.007)
	for s in [-1,1]:
		var previous := Vector3(0,-.12,.186)
		for i in range(1,19):
			var t := i/18.0
			var point := Vector3(.032*s*sin(t*PI),-.12-.22*t,.186-.067*t)
			rod(BRASS,previous,point,.004,.004,8)
			previous = point
	finish(collar)
	for s in [-1,1]:
		# The fitted greaves follow individual toes. A rigid sabaton encloses them.
		var knee := socket("calf_r" if s<0 else "calf_l")
		var guard := joint(knee,"Knee%d"%s,Vector3(0,0,.006))
		loft(WINE,[[-.087,.069,.081],[-.043,.084,.092],[.018,.088,.101],[.061,.08,.095]],28)
		loft(BRASS,[[.05,.084,.099],[.059,.085,.099],[.064,.083,.097]],28)
		gem(BRASS,Vector3(0,.003,.087),.06,.101,.028)
		gem(WINE,Vector3(0,.003,.096),.05,.085,.026)
		gem(GOLD,Vector3(0,.003,.121),.011,.047,.004)
		finish(guard)
		var foot := socket("foot_r" if s<0 else "foot_l")
		var shoe := joint(foot,"Sabaton%d"%s,Vector3(s*.009,0,.084))
		loft(INK,[[-.104,0,0],[-.103,.063,.166],[-.085,.065,.167],[-.054,.061,.151],[-.038,0,0]],28)
		loft(WINE,[[-.086,.065,.166],[-.065,.066,.166],[-.046,.064,.156],
			[-.022,.058,.112,0,-.025],[.025,.052,.073,0,-.074],[.054,0,0,0,-.079]],28)
		loft(BRASS,[[-.09,.066,.169],[-.085,.067,.17],[-.081,.066,.168]],28)
		finish(shoe,1.09,1.025)
		var forearm := socket("lowerarm_r" if s<0 else "lowerarm_l")
		var cuff := joint(forearm,"Cuff%d"%s,Vector3(.233*s,0,.006))
		cuff.rotation.z = -s*PI*.5
		loft(BRASS,[[-.038,.054,.053],[-.014,.051,.05],[.023,.047,.046],[.025,0,0]],24)
		loft(GOLD,[[.008,.051,.049],[.014,.052,.05],[.019,.05,.048]],24)
		finish(cuff)
		var cap := joint(chest,"Pauldron%d"%s,Vector3(s*.18,.129,-.033))
		for j in 2:
			var center := Vector3(.032*j*s,-.03*j,0)
			var angle: float = -s*(.25+.33*j)
			loft(BRASS,[[-.028,0,0],[-.026,.108,.122],[-.016,.111,.126],[.011,.098,.109],[.057,0,0]],32,center,angle)
			loft(GOLD,[[-.021,.111,.125],[-.017,.113,.127],[-.01,.112,.126]],32,center,angle)
			loft(RED,[[-.012,.112,.126],[.003,.11,.124],[.024,.102,.117],[.043,.084,.1],[.056,.056,.068],[.061,0,0]],32,center,angle)
			for k in range(-3,4):
				var a := k*.34
				gem(GOLD,center+Vector3(.111*sin(a),-.003,.125*cos(a)).rotated(Vector3.BACK,angle),.004,.005,.005)
		finish(cap)
	var belt := joint(socket("pelvis"),"Sash",Vector3(0,.032,.012))
	loft(INK,[[-.103,0,0],[-.079,.221,.161],[-.018,.204,.157],[.049,.19,.144],[.055,0,0]],36)
	for row in [[-.074,.224,.166],[.041,.194,.148]]:
		loft(BRASS,[[row[0]-.006,row[1],row[2]],[row[0],row[1]+.002,row[2]+.002],[row[0]+.006,row[1],row[2]]],36)
	for i in range(-5,6):
		var a := i*.255
		gem(GOLD,Vector3(.214*sin(a),-.031,.163*cos(a)),.006,.006,.006)
	gem(GOLD,Vector3(0,-.026,.172),.049,.062,.019)
	gem(WINE,Vector3(0,-.026,.184),.036,.047,.014)
	gem(RUBY,Vector3(0,-.026,.195),.017,.025,.008)
	finish(belt,1.06,1.29)
	var sash := joint(belt,"Tabard",Vector3(0,-.06,.196))
	for layer in [0,1,-1]:
		var k := 1.0-absi(layer)*.105
		loft(GOLD if layer==0 else RED,[
			[-.712+.019*absi(layer),0,0,0,.112],[-.609,.09*k,.016,0,.107],
			[-.412,.086*k,.019,0,.085],[-.207,.081*k,.021,0,.049],
			[-.063,.091*k,.02,0,.019],[0,.084*k,.015]],16,Vector3(0,0,layer*.004))
	for i in 3:
		var y := -.18-i*.156
		var z := .077+i*.024
		for s in [-1,1]:
			gem(BRASS,Vector3(s*.023,y,z),.006,.057,.006,-.45*s)
			gem(GOLD,Vector3(s*.023,y-.088,z+.015),.004,.05,.005,.45*s)
		gem(GOLD,Vector3(0,y-.042,z+.012),.011,.024,.006)
	finish(sash)
	for side in [-1,1]:
		var train := joint(belt,"Train%d"%side,Vector3(.086*side,-.072,-.128))
		for j in [0,1,-1]:
			var trim := .012*absi(j)
			loft(BRASS if j==0 else WINE,[
				[-.817+.029*absi(j),0,0,.117*side,-.283],
				[-.718,.137-trim,.021,.065*side,-.249],
				[-.374,.124-trim,.028,.033*side,-.179],
				[-.137,.109-trim,.031,.015*side,-.109],
				[0,.087-trim,.027]],12,Vector3(0,0,-.008*j))
		finish(train)


# Retain the fitted shell's original weights. Shader vertices have already
# been skinned, so record the garment pattern before the skeleton moves.
func fit_boots(mesh: MeshInstance3D) -> void:
	var arrays := mesh.mesh.surface_get_arrays(0)
	var pattern := PackedVector2Array()
	for point in arrays[Mesh.ARRAY_VERTEX]:
		pattern.append(Vector2(point.x,point.y))
	arrays[Mesh.ARRAY_TEX_UV2] = pattern
	var fitted := ArrayMesh.new()
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if arrays[Mesh.ARRAY_BONES].size() == pattern.size()*8 else 0
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	var leather := ShaderMaterial.new()
	leather.shader = load("res://shaders/aurelia_boots.gdshader")
	fitted.surface_set_material(0,leather)
	mesh.mesh = fitted

func build() -> void:
	var source := (load("res://assets/models/characters/hero_aurelia.glb") as PackedScene).instantiate()
	skeleton = source.find_children("*","Skeleton3D")[0]
	skeleton.get_parent().remove_child(skeleton)
	source.free()
	rig.add_child(skeleton)
	skeleton.owner = rig
	skeleton.reset_bone_poses()
	for mesh in skeleton.get_children():
		if mesh.name in ["Flaps","CollarBlades","Strands","Staff","Ears","Tabard","PlatesCrimson","Belt"]:
			mesh.free()
			continue
		mesh.owner = rig
		var mat: StandardMaterial3D = mesh.mesh.surface_get_material(0).duplicate()
		match mesh.name:
			"Leggings":
				fit_boots(mesh)
			"Aurelia_Hair":
				var hair := ShaderMaterial.new()
				hair.shader = load("res://shaders/aurelia_silver.gdshader")
				hair.set_shader_parameter("strands",mat.albedo_texture)
				mesh.material_override = hair
			"Aurelia_Body":
				mat.albedo_color = Color(1.55,1.23,1.04)
				mesh.material_override = mat
			"Aurelia_Eyes":
				mat.albedo_color = Color("93baba")
				mat.emission = Color("77dee2")
				mat.emission_energy_multiplier = .38
				mesh.material_override = mat
			"Cuirass","Greaves","Vambrace_l","Vambrace_r":
				mat.albedo_color = Color(4.8,1.04,1.24)
				mesh.material_override = mat
	var neck := socket("Head")
	var tiara := joint(neck,"Tiara",Vector3(0,.139,.01))
	for s in [-1,1]:
		var p := Vector3(0,-.009,.087)
		for i in range(1,17):
			var a := 1.8*i/16.0
			var q := Vector3(s*.102*sin(a),.017*sin(a*1.8),.098*cos(a)-.011)
			rod(GOLD,p,q,.004,.004,10)
			rod(BRASS,p-Vector3.UP*.006,q-Vector3.UP*.006,.002,.002,8)
			p = q
		gem(GOLD,Vector3(s*.018,0,.088),.004,.018,.004,-s*1.08)
	gem(GOLD,Vector3(0,-.006,.091),.013,.022,.006)
	gem(RUBY,Vector3(0,-.006,.096),.009,.016,.005)
	finish(tiara)
	var chest := socket("spine_03")
	vestments(chest)
	for s in [-1,1]:
		mantle(chest,s)
	var hand := socket("hand_r")
	var grip := joint(hand,"Grip",Vector3(-.053,-.025,.008))
	grip.basis = Basis(Vector3.FORWARD,Vector3.LEFT,Vector3.UP).inverse()

	var staff := joint(grip,"Sceptre",Vector3.ZERO)
	loft(INK,[[-.946,0,0],[-.813,.017,.017],[.56,.022,.022],[.684,.032,.032],[.711,0,0]],10)
	for y in [-.822,-.12,.118,.543,.621]:
		loft(GOLD,[[y-.029,.017,.017],[y,.031,.031],[y+.013,.024,.024]],10)
	for side in [-1,1]:
		loft(BRASS,[[.565,0,0],[.694,.032,.039,.057*side],[.827,.02,.024,.119*side],
			[.924,.014,.018,.093*side],[1.058,0,0,.144*side]],7)
		loft(BONE,[[.68,0,0,.056*side],[.79,.023,.023,.107*side],[.875,0,0,.18*side]],6)
	gem(GOLD,Vector3(0,.829,0),.057,.156,.042)
	gem(EYE,Vector3(0,.838,.026),.035,.112,.036)
	gem(EYE,Vector3(0,1.013,0),.013,.027,.014)
	finish(staff)

# Each strand samples a separate band of a hand-shaped glow gradient.
func ribbon_material() -> ShaderMaterial:
	var texture := Image.create(128,64,false,Image.FORMAT_RGBA8)
	var colors := [Color("25bbff"),Color("9c55ff"),Color("ff5411"),Color("36ec94")]
	for y in 64:
		var hue: Color = colors[y/16]
		for x in 128:
			var d := absf(x/63.5-1.0)
			var core := exp(-d*d*180.0)
			var col := hue.lerp(Color.WHITE,core*.79)
			col.a = minf(1.0,core+.52*exp(-d*d*22.0)+.25*pow(1.0-d,2))
			texture.set_pixel(x,y,col)
	texture.generate_mipmaps()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/elemental_strands.gdshader")
	material.set_shader_parameter("albedo_tex",ImageTexture.create_from_image(texture))
	material.set_shader_parameter("waves",7.5)
	material.set_shader_parameter("speed",2.1)
	material.set_shader_parameter("emission_energy",2.65)
	return material

var rays: ShaderMaterial
func mantle(chest: Node3D,s: int) -> void:
	var wing := joint(chest,"Plume%d"%s,Vector3(.12*s,.096,-.153))
	if rays==null:
		rays = ribbon_material()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(rays)
	for i in 24:
		var f := i/23.0
		var phase := i*2.399+s*.21
		var span := .87+.39*sin(f*PI)+.127*sin(phase)
		var a := Vector3.ZERO
		var b := Vector3(s*(.22+.23*f),.69-f*.92,-.33)
		var c := Vector3(s*span,.59-f*1.43+.17*sin(phase),-.26-.32*f)
		var end := Vector3(s*(span+.33-.93*f),.96-f*2.11+.12*cos(phase),-.65-.24*sin(phase))
		var prev := Vector3.ZERO
		var edge := Vector3.ZERO
		for j in 73:
			var t := j/72.0
			var point := a.bezier_interpolate(b,c,end,t)
			point += Vector3(s*.064*sin(t*8+phase),.09*cos(phase+t*9),.15*sin(t*5+phase))*sin(t*PI)
			var normal := (point-prev).cross(Vector3.BACK).normalized()
			if normal.dot(edge)<0.0:
				normal = -normal
			var radius := (.084 if i%3!=0 else .172)*pow(maxf(sin(PI*t),0.0),.52)*(1.36-.79*t)
			var turn := normal.distance_to(edge.normalized())
			# Tight bends need a narrower ribbon to avoid folded triangles.
			var width := normal*minf(radius,point.distance_to(prev)/maxf(.001,turn))
			if j>0:
				for v in [0,1,2,2,1,3]:
					var side: int = v%2
					st.set_uv(Vector2(side,(floorf(i/6.0)+.5)/4.0))
					st.set_uv2(Vector2(t if v>1 else (j-1)/72.0,fposmod(phase,TAU)/TAU))
					st.add_vertex((point if v>1 else prev)+(width if v>1 else edge)*(side*2-1))
			prev = point
			edge = width
	surfaces[true] = st
	finish(wing)
	wing.get_node("Shell").extra_cull_margin = .35
	wing.get_node("Shell").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF



# Lift is measured from arms down. Staff orientation is independent of the
# gripping arm so that the blade can stay level through a sweeping arc.
# Pose = rise, pitch, twist, staff arm, free arm, spread, staff pitch, fan.
const REST := [0,0,-9,15,27,23,5,0]
const MOVES := {
	"ice_spears":[[.06,-12,-25,68,65,5,-20,-24],[.14,6,0,76,107,74,20,30]],
	"fire_wall":[[-.07,15,43,9,69,6,-34,-13],[.04,12,-21,70,92,23,62,22]],
	"entangling_roots":[[.11,-11,0,119,123,34,7,26],[-.11,32,5,17,32,13,44,-23]],
	"searing_thrust":[[-.06,-7,-56,5,55,14,75,-20],[-.08,21,12,68,7,3,69,17]],
	"staff_sweep":[[-.06,6,-72,44,34,26,84,-18],[0,5,0,70,15,9,85,16]],
	"fire_golems":[[-.1,26,0,27,22,26,32,-24],[.09,-12,0,128,129,45,13,29]],
	"amaterasu":[[.13,-19,0,147,147,14,6,37],[-.065,22,0,57,69,70,54,-17]],
	"Hit_Snap":[[0,-18,14,28,22,29,-12,-11],[-.03,-6,8,14,13,16,-9,2]],
	"Stagger_Buckle":[[-.04,-14,-26,11,13,30,-21,8],[-.16,36,12,11,4,6,24,-27]],
	"Death01":[[.085,-29,6,67,65,61,-12,26],[-.34,51,-15,0,0,15,44,-51]]
}

func pose(clip: String, t: float) -> float:
	var wave := sin(TAU*t)
	var p := REST.duplicate()
	if clip == "Walk":
		p = [.048*wave,13,6*wave,18,21,26,21,-17+5*wave]
	elif clip == "Ready_Idle":
		p = [.026*wave,2*wave,3*wave-9,15+3*wave,27+5*wave,23+4*wave,5,6*wave]
	elif clip in ["earth_wheel","lightning_bolt"]:
		if clip == "earth_wheel":
			p = [.08+.04*wave,-4,26*wave,70,94,71,13,17+9*wave]
		else:
			p = [.07+.04*wave,-13,15,136+8*wave,46,24,9,21+8*wave]
	else:
		var frames := [REST,MOVES[clip][0],MOVES[clip][1],REST]
		var times := [0.0,.49,.68,1.0]
		if clip in ["amaterasu","fire_golems"]:
			times[1] = .72
			times[2] = .96
			frames[3] = frames[2]
		if clip == "staff_sweep":
			frames.insert(3,[-.045,12,76,50,21,14,81,24])
			times.insert(3,.81)
		if clip == "Hit_Snap" or clip == "Stagger_Buckle":
			times[1] = .18
		if clip == "Death01":
			frames[3] = [-.79,84,-9,0,0,24,6,-64]
			times[1] = .28
		var k := 0
		while t > times[k+1]:
			k += 1
		var f := smoothstep(times[k],times[k+1],t)
		if clip == "staff_sweep" and k in [1,2]:
			f = inverse_lerp(times[k],times[k+1],t)
		for i in p.size():
			p[i] = lerpf(frames[k][i],frames[k+1][i],f)
	# Convert local anatomical rotations from model axes to the glTF bind axes.
	var fall := 89.0*smoothstep(.32,1.0,t) if clip=="Death01" else 0.0
	joints.clear()
	for side in [-1,1]:
		parts["Train%d"%side].rotation_degrees = Vector3(6+4*sin(TAU*t+side)+(12 if clip=="Walk" else 0),0,side*3)
	parts.Tabard.rotation_degrees = Vector3(-6+2*wave,0,3*wave-p[2]*.09)
	joints.pelvis = Basis.from_euler(Vector3(fall,p[2]*.24,0)*PI/180.0)
	var spine := Basis.from_euler(Vector3(p[1]-fall,p[2]*.76,0)*PI/180.0)
	for bone in ["spine_01","spine_02","spine_03"]:
		joints[bone] = Basis.IDENTITY.slerp(spine,1.0/3)
	joints.neck_01 = Basis.from_euler(Vector3(-p[1]*.25,-p[2]*.34,0)*PI/180.0)
	joints.Head = Basis.from_euler(Vector3(-p[1]*.21,-p[2]*.27,0)*PI/180.0)
	for s in [-1,1]:
		var side := "_r" if s<0 else "_l"
		joints["thigh"+side] = Basis.from_euler(Vector3(-s*(9+4*wave)-p[1]*.19-4,0,s*3)*PI/180.0)
		joints["calf"+side] = Basis(Vector3.RIGHT,deg_to_rad(12+6*s+3*wave))
		joints["foot"+side] = Basis(Vector3.RIGHT,deg_to_rad(17+5*wave))
		var lift: float = p[3] if s<0 else p[4]
		var spread := deg_to_rad(s*p[5])
		if s<0:
			spread -= deg_to_rad(18.0*(1.0-smoothstep(18.0,59.0,lift)))
		var shoulder := Basis(Vector3.UP,spread)*Basis(Vector3.RIGHT,deg_to_rad(-lift))*Basis(Vector3.BACK,spread*.55*cos(deg_to_rad(lift)))
		var forearm := shoulder*Basis(Vector3.RIGHT,deg_to_rad(-clampf(52-lift*.52,5,50)))
		var down := Basis(Vector3.BACK,-s*PI/2)
		var raised := smoothstep(54,145,lift)
		parts["Pauldron%d"%s].rotation_degrees.z = s*smoothstep(28,122,lift)*63
		var clavicle := Basis(Vector3.BACK,s*.28*raised)
		joints["clavicle"+side] = clavicle
		joints["upperarm"+side] = clavicle.inverse()*shoulder*down
		joints["lowerarm"+side] = (shoulder*down).inverse()*forearm*down
		if s<0:
			var grip := Basis(Vector3.RIGHT,deg_to_rad(p[6]))*Basis(Vector3.BACK,.19)*Basis(Vector3.FORWARD,Vector3.LEFT,Vector3.UP)
			joints.hand_r = (forearm*down).inverse()*grip
		else:
			joints.hand_l = Basis(Vector3.RIGHT,-1.16+wave*.13)
		for finger in ["index","middle","ring","pinky"]:
			for i in range(1,4):
				joints["%s_0%d%s"%[finger,i,side]] = Basis(Vector3.BACK,-s*(1.07 if s<0 else .17+.08*wave))
		parts["Plume%d"%s].rotation_degrees = Vector3(-p[1]*.4,0,s*p[7]*.48)
	return p[0]

func add_track(anim: Animation, kind: Animation.TrackType, path: String) -> int:
	var index := anim.add_track(kind)
	anim.track_set_path(index,NodePath(path))
	return index

func bake(clip: String, duration: float, loop := false) -> void:
	var anim := Animation.new()
	anim.length = duration
	if loop:
		anim.loop_mode = Animation.LOOP_LINEAR
	pose(clip,0)
	var indices := {}
	for bone in joints:
		var id := skeleton.find_bone(bone)
		assert(id>=0,bone)
		indices[id] = add_track(anim,Animation.TYPE_ROTATION_3D,"Skeleton3D:"+bone)
	var height := add_track(anim,Animation.TYPE_POSITION_3D,"Skeleton3D:pelvis")
	var base := skeleton.get_bone_rest(skeleton.find_bone("pelvis")).origin
	var accessories := {}
	for label in ["Plume-1","Plume1","Pauldron-1","Pauldron1","Tabard","Train-1","Train1"]:
		var accessory: Node3D = parts[label]
		accessories[accessory] = add_track(anim,Animation.TYPE_ROTATION_3D,str(rig.get_path_to(accessory)))
	for i in 101:
		var t := i*.01
		var rise := pose(clip,t)
		for id in indices:
			var parent := skeleton.get_bone_global_rest(skeleton.get_bone_parent(id)).basis
			var rest := skeleton.get_bone_global_rest(id).basis
			var rot: Basis = parent.inverse()*joints[skeleton.get_bone_name(id)]*rest
			anim.rotation_track_insert_key(indices[id],t*duration,rot.orthonormalized().get_rotation_quaternion())
		for accessory in accessories:
			anim.rotation_track_insert_key(accessories[accessory],t*duration,accessory.quaternion)
		anim.position_track_insert_key(height,t*duration,base+skeleton.get_bone_global_rest(0).basis.inverse()*Vector3.UP*rise)
	library.add_animation(clip,anim)


func _initialize() -> void:
	rig.name = "Regalia"
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.metallic = .3
	paint.roughness = .56
	light.vertex_color_use_as_albedo = true
	light.vertex_color_is_srgb = true
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	build()
	root.add_child(rig)
	var player := AnimationPlayer.new()
	rig.add_child(player)
	player.name = "AnimationPlayer"
	player.owner = rig
	player.add_animation_library("",library)
	bake("Ready_Idle",3.6,true)
	bake("Walk",1.2,true)
	bake("earth_wheel",1.6,true)
	bake("lightning_bolt",1.1,true)
	for clip in MOVES:
		bake(clip,{"Death01":1.75,"Hit_Snap":.38,"Stagger_Buckle":.85}.get(clip,1.25))
	pose("Ready_Idle",0)
	var packed := PackedScene.new()
	var err := packed.pack(rig)
	if err == OK:
		err = ResourceSaver.save(packed,"res://entities/enemies/models/AureliaRegalia.scn",ResourceSaver.FLAG_COMPRESS)
	quit(err)
