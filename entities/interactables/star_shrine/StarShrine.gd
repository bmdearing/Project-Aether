class_name StarShrine
extends Node3D
## What happens at a star shrine (WorldShrines stands it; the stone is the
## set piece sites/star_shrine). At night its constellation's stars hang in the
## ring, without their lines. Look at the same stars in the sky for LOOK_TIME
## and the lines draw themselves, there and in the ring: the constellation is
## found. After that E at the slab attunes you to it, by day too. By day an
## unfound shrine sleeps, and E waits for night.

signal found

const REACH := 3.4
const LOOK_REACH := 9.0
## How near the constellation's middle you must look, and for how long.
const LOOK_ANGLE := deg_to_rad(9.0)
const LOOK_TIME := 1.3
const DRAW_TIME := 3.0
## The hour E waits for.
const NIGHTFALL := 0.84
## Middle of the model's ring, and metres for a degree of sky.
const RING := Vector3(0.0, 3.0, -0.9)
const SCALE := 0.155
const BEAM := Vector2(1.6, 90.0)
## The beam leads you here and fades as you come this near, clear of the stars.
const BEAM_FADE := Vector2(14.0, 45.0)
const STARLIGHT := Color(0.82, 0.88, 1.0)

var id := ""
var host: CampaignWorld
var _near := false
var _looked := 0.0
var _drawing := false
var _waiting := false
var _shine := 0.0
var _stars: Node3D
var _lines: Array[MeshInstance3D] = []
var _star_mat: StandardMaterial3D
var _line_mat: StandardMaterial3D
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _light: OmniLight3D
var _prompt: Label3D

static func make(constellation: String, world_host: CampaignWorld) -> StarShrine:
	var s := StarShrine.new()
	s.id = constellation
	s.host = world_host
	return s

func _ready() -> void:
	add_to_group("star_shrine")
	_star_mat = _glow()
	_line_mat = _glow()
	_stars = Node3D.new()
	_stars.position = RING
	add_child(_stars)
	var info := _info()
	for s: Vector3 in info.stars:
		var ball := SphereMesh.new()
		ball.radius = 0.05 + 0.035 * s.z
		ball.height = ball.radius * 2.0
		ball.radial_segments = 12
		ball.rings = 6
		_piece(ball, _star_mat).position = _at(s)
	for l: Array in info.links:
		var bar := BoxMesh.new()
		bar.size = Vector3(0.018, 0.018, 1.0)
		var m := _piece(bar, _line_mat)
		var a := _at(info.stars[l[0]])
		var b := _at(info.stars[l[1]])
		m.set_meta("ends", [a, b])
		_lines.append(m)
	_beam = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = BEAM
	_beam.mesh = quad
	_beam_mat = SpellFx.glow_material(Color(STARLIGHT, 0.0), true, BaseMaterial3D.BILLBOARD_DISABLED)
	_beam_mat.vertex_color_use_as_albedo = false
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.disable_fog = true
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position = Vector3(0.0, BEAM.y * 0.4, RING.z)
	add_child(_beam)
	_light = OmniLight3D.new()
	_light.omni_range = 9.0
	_light.position = RING
	add_child(_light)
	_prompt = Label3D.new()
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 36
	_prompt.pixel_size = 0.0028
	_prompt.outline_size = 8
	_prompt.position = Vector3(0.0, 1.55, 0.3)
	_prompt.visible = false
	add_child(_prompt)
	_draw_lines(1.0 if is_found() else 0.0)

func _glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	return m

func _piece(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.add_child(m)
	return m

func _info() -> Dictionary:
	return Constellations.ALL[id]

static func _at(star: Vector3) -> Vector3:
	return Vector3(star.x, star.y, 0.0) * SCALE

func is_found() -> bool:
	return Constellations.is_found(id)

## The lines up to `share` of the way, in the order the sky draws them.
func _draw_lines(share: float) -> void:
	for i in _lines.size():
		var grown := clampf(share * _lines.size() - i, 0.0, 1.0)
		var m := _lines[i]
		m.visible = grown > 0.01
		if m.visible:
			var a: Vector3 = m.get_meta("ends")[0]
			var b: Vector3 = a.lerp(m.get_meta("ends")[1], grown)
			m.transform = Transform3D(Basis.looking_at(b - a, Vector3.BACK).scaled_local(Vector3(1.0, 1.0, a.distance_to(b))), (a + b) * 0.5)

func _process(delta: float) -> void:
	var player := host.player
	if player == null:
		return
	var night := host.atmosphere.is_night()
	var away := player.global_position - global_position
	_near = Vector2(away.x, away.z).length() < REACH and absf(away.y) < 3.0
	if not is_found() and not _drawing:
		var looking := night and away.length() < LOOK_REACH and _looks_at_it(player)
		_looked = move_toward(_looked, LOOK_TIME if looking else 0.0, delta)
		if _looked >= LOOK_TIME:
			discover()
	_shine = move_toward(_shine, 1.0 if night or is_found() else 0.0, delta * 0.5)
	_refresh(night, away.length())
	if _beam.visible:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var to := cam.global_position - _beam.global_position
			_beam.global_rotation = Vector3(0.0, atan2(to.x, to.z), 0.0)

func _looks_at_it(player: Player) -> bool:
	return (-player.camera.global_basis.z).angle_to(Constellations.direction(id)) < LOOK_ANGLE

func _refresh(night: bool, away: float) -> void:
	var tint: Color = STARLIGHT.lerp(_info().color, 1.0 if is_found() else _looked / LOOK_TIME)
	var attuned := Constellations.attuned() == id
	var strength := (1.0 + 1.6 * _looked / LOOK_TIME) if not is_found() else (2.2 if attuned else 1.3)
	_star_mat.albedo_color = Color(tint * strength, _shine)
	_line_mat.albedo_color = Color(tint * strength * 0.8, 0.75 * _shine)
	_stars.visible = _shine > 0.01
	_light.light_color = tint
	_light.light_energy = _shine * strength * 0.8
	_light.visible = _stars.visible
	var beam := smoothstep(BEAM_FADE.x, BEAM_FADE.y, away) * _shine if night else 0.0
	_beam_mat.albedo_color = Color(tint, 0.3 * beam)
	_beam.visible = beam > 0.01
	_prompt.visible = _near and not _drawing and not _waiting
	if _prompt.visible:
		_prompt.text = prompt_text(night)

func prompt_text(night: bool) -> String:
	var key := GameSettings.key_name("interact")
	if not is_found():
		return "These stars hold still.\nFind them in the sky." if night else "The shrine sleeps by day.\nPress %s to wait for night" % key
	var text := "%s\n%s\n" % [_info().name, "\n".join(Constellations.bonus_lines(id))]
	if Constellations.attuned() == id:
		return text + "You are attuned"
	var old := Constellations.attuned()
	return text + "Press %s to attune" % key + ("" if old == "" else ", leaving %s" % str(Constellations.ALL[old].name).replace("The ", "the "))

## The constellation is found: its lines draw themselves in the sky and the ring.
func discover() -> void:
	if is_found() or _drawing:
		return
	_drawing = true
	AudioManager.play_2d(SoundLib.library.level_up, -8.0)
	var tw := create_tween()
	tw.tween_method(_set_drawn, 0.0, 1.0, DRAW_TIME)
	await tw.finished
	_finish_discovery()

func _set_drawn(share: float) -> void:
	Constellations.drawing[id] = share
	_draw_lines(share)
	host.atmosphere.refresh_constellations()

func _finish_discovery() -> void:
	Constellations.drawing.erase(id)
	Constellations.find(id)
	_drawing = false
	_draw_lines(1.0)
	host.atmosphere.refresh_constellations()
	if host.places:
		host.places.banner.announce(_info().name, "Constellation found", true)
	found.emit()
	SaveManager.save_game()

## Leaving halfway doesn't leave half a drawing in the sky.
func _exit_tree() -> void:
	Constellations.drawing.erase(id)

func _unhandled_input(event: InputEvent) -> void:
	if _near and _prompt.visible and event.is_action_pressed("interact") and not AetherStyle.menu_open(get_tree()):
		get_viewport().set_input_as_handled()
		use()

func use() -> void:
	if is_found():
		if Constellations.attune(id):
			AudioManager.play_2d(SoundLib.library.brand_use, -4.0)
			host.atmosphere.refresh_constellations()
			SaveManager.save_game()
	elif not host.atmosphere.is_night() and not _waiting:
		_waiting = true
		await host.fade(1.0, 0.8)
		host.atmosphere.time_of_day = NIGHTFALL
		await host.fade(0.0, 1.2)
		_waiting = false
