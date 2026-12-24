class_name HipLantern
extends Node3D
## An oil lantern tied at your hip. Toggle it with toggle_lantern (N). It
## burns oil while lit (GameState.lantern_oil, seconds of light) and goes out
## when the oil runs dry; lighting it again with an empty lantern pours in a
## flask of oil (GameState.lantern_flasks) if you carry one. It swings as you
## move and its light dips and gutters when the oil is low.
## A gauge above the weapon plate shows the oil and flasks while it burns.

## Seconds of light in a full lantern.
const FULL := 1200.0
const START_FLASKS := 3
## Below this share the flame gutters.
const LOW := 0.1
const ENERGY := 2.4
const RANGE := 15.0
const HIP := Vector3(0.24, 0.92, -0.08)

var player: CharacterBody3D
var light: OmniLight3D
var _flame: StandardMaterial3D
var _pivot: Node3D
var _swing := Vector2.ZERO          ## pendulum angle (forward, side)
var _swing_v := Vector2.ZERO
var _last_vel := Vector3.ZERO
var _flicker := 0.0
var _gauge: _Gauge
## Height the gauge takes above the weapon plate while it shows (0 when
## hidden), so PlayerHUD can lift the ammo counter clear of it.
static var gauge_space := 0.0

func _init(p: CharacterBody3D) -> void:
	player = p
	name = "HipLantern"

func _ready() -> void:
	position = HIP
	_pivot = Node3D.new()
	add_child(_pivot)
	_build_mesh()
	light = OmniLight3D.new()
	light.position = Vector3(0.0, -0.16, 0.0)
	light.omni_range = RANGE
	light.omni_attenuation = 1.3
	light.light_color = Color(1.0, 0.74, 0.45)
	light.shadow_enabled = true
	light.shadow_bias = 0.08
	light.shadow_caster_mask &= ~(1 << (Player.PlayerBody.SHADOW_LAYER - 1))
	_pivot.add_child(light)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_gauge = _Gauge.new()
	_gauge.lantern = self
	layer.add_child(_gauge)
	_apply_lit()

## A small iron-framed lantern hanging from a cord, glass glowing with the flame.
func _build_mesh() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.14, 0.12)
	iron.metallic = 0.6
	iron.roughness = 0.55
	_flame = StandardMaterial3D.new()
	_flame.albedo_color = Color(1.0, 0.8, 0.5, 0.8)
	_flame.emission_enabled = true
	_flame.emission = Color(1.0, 0.62, 0.28)
	_flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var cord := _box(Vector3(0.008, 0.07, 0.008), Vector3(0.0, -0.035, 0.0), iron)
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := _box(Vector3(0.09, 0.025, 0.09), Vector3(0.0, -0.08, 0.0), iron)
	var glass := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.035
	cyl.bottom_radius = 0.04
	cyl.height = 0.11
	cyl.radial_segments = 8
	glass.mesh = cyl
	glass.position = Vector3(0.0, -0.15, 0.0)
	glass.material_override = _flame
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(glass)
	var base := _box(Vector3(0.095, 0.025, 0.095), Vector3(0.0, -0.215, 0.0), iron)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		_box(Vector3(0.01, 0.12, 0.01), Vector3(cos(a) * 0.045, -0.15, sin(a) * 0.045), iron)
	for mi in [cord, top, base]:
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(mi)
	return mi

## "14:32" of light left in the lantern.
static func time_left_text() -> String:
	var t := int(ceilf(GameState.lantern_oil))
	return "%d:%02d" % [floori(t / 60.0), t % 60]

func is_lit() -> bool:
	return GameState.lantern_lit

func oil_share() -> float:
	return clampf(GameState.lantern_oil / FULL, 0.0, 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_lantern") and not get_tree().paused:
		toggle()
		get_viewport().set_input_as_handled()

func toggle() -> void:
	if GameState.lantern_lit:
		GameState.lantern_lit = false
		_gauge.say("Lantern out")
	elif GameState.lantern_oil > 0.5:
		GameState.lantern_lit = true
	elif refill():
		GameState.lantern_lit = true
	else:
		_gauge.say("No lantern oil")
	_apply_lit()

## Pours a flask into the lantern. False if you have none or it is full.
func refill() -> bool:
	if GameState.lantern_flasks <= 0 or GameState.lantern_oil >= FULL - 1.0:
		return false
	GameState.lantern_flasks -= 1
	GameState.lantern_oil = FULL
	_gauge.say("Lantern refilled")
	return true

func _apply_lit() -> void:
	light.visible = GameState.lantern_lit
	_flame.emission_energy_multiplier = 3.0 if GameState.lantern_lit else 0.0
	_flame.albedo_color.a = 0.85 if GameState.lantern_lit else 0.35
	_gauge.queue_redraw()

func _process(delta: float) -> void:
	_swing_step(delta)
	if not GameState.lantern_lit:
		return
	# Elixir of the Long Wick slows the burn.
	GameState.lantern_oil = maxf(GameState.lantern_oil - delta * maxf(1.0 - Consumables.bonus("lantern_burn") / 100.0, 0.1), 0.0)
	if GameState.lantern_oil <= 0.0:
		GameState.lantern_lit = false
		_gauge.say("The lantern has burned dry")
		_apply_lit()
		return
	# A living flame: a slow waver, and guttering when the oil is nearly gone.
	_flicker += delta
	var share := oil_share()
	var waver := 0.92 + 0.05 * sin(_flicker * 7.3) + 0.03 * sin(_flicker * 17.1)
	var low := 1.0
	if share < LOW:
		var t := share / LOW
		low = lerpf(0.35, 1.0, t) * (1.0 - (1.0 - t) * 0.5 * absf(sin(_flicker * 23.0) * sin(_flicker * 5.0)))
	light.light_energy = ShadowLight.omni(ENERGY * waver * low)
	light.omni_range = RANGE * lerpf(0.75, 1.0, minf(low, 1.0))
	_flame.emission_energy_multiplier = 3.0 * waver * low

## A pendulum pushed by how you speed up, turn and stop.
func _swing_step(delta: float) -> void:
	if delta <= 0.0:
		return
	var vel := player.velocity
	var acc := (vel - _last_vel) / delta
	_last_vel = vel
	var local_acc := player.global_transform.basis.inverse() * acc
	var push := Vector2(local_acc.z, -local_acc.x) * 0.012
	_swing_v += (push - _swing * 38.0 - _swing_v * 3.2) * delta
	_swing += _swing_v * delta
	# Walking bob keeps it gently moving.
	var speed := Vector2(vel.x, vel.z).length()
	_swing.y += sin(Time.get_ticks_msec() * 0.009) * speed * 0.0006
	_swing = _swing.clamp(Vector2(-0.7, -0.7), Vector2(0.7, 0.7))
	_pivot.rotation = Vector3(_swing.x, 0.0, _swing.y)


## Oil gauge: an iron plate just above the weapon plate (bottom right) with
## the lantern, its oil and time left, and your flasks. Shows only while the
## lantern burns, or for a moment to carry a message ("Lantern out").
class _Gauge extends Control:
	const HEIGHT := 42.0
	## Gap between this plate and the weapon plate below it.
	const GAP := 10.0
	var lantern: HipLantern
	var _msg := ""
	var _msg_time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(PlayerHUD.WEAPON_PLATE_SIZE.x, HEIGHT)
		visible = false

	func say(text: String) -> void:
		_msg = text
		_msg_time = 3.0
		queue_redraw()

	func _process(delta: float) -> void:
		if _msg_time > 0.0:
			_msg_time -= delta
		var showing := lantern.is_lit() or _msg_time > 0.0
		HipLantern.gauge_space = size.y + GAP if showing else 0.0
		visible = showing and not AetherStyle.menu_open(get_tree())
		if not visible:
			return
		var vp := get_viewport_rect().size
		position = Vector2(vp.x - PlayerHUD.WEAPON_PLATE_MARGIN - size.x,
			vp.y - PlayerHUD.WEAPON_PLATE_BOTTOM - PlayerHUD.WEAPON_PLATE_SIZE.y - GAP - size.y)
		queue_redraw()

	func _draw() -> void:
		var share := lantern.oil_share()
		var lit := lantern.is_lit()
		AetherStyle.plate(self, Rect2(Vector2.ZERO, size))
		if lit:
			draw_circle(Vector2(26, size.y / 2.0), 15.0, Color(1.0, 0.6, 0.25, 0.12))
		IconArt.draw(self, &"lantern", Rect2(6, 1, 40, 40))
		var serif := AetherStyle.serif()
		var numbers := AetherStyle.numbers()
		var bar_x := 50.0
		var bar_w := size.x - bar_x - 52.0
		AetherStyle.text(self, serif, Vector2(bar_x - 2, 19), "Lantern" if lit else "Unlit", 13, AetherStyle.TEXT_DIM)
		AetherStyle.text(self, numbers, Vector2(bar_x, 19), HipLantern.time_left_text(), 13,
			AetherStyle.DANGER if share < HipLantern.LOW else AetherStyle.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, bar_w)
		var fill := Color(0.95, 0.6, 0.25) if share >= HipLantern.LOW else AetherStyle.DANGER
		AetherStyle.bar(self, Rect2(bar_x, 26, bar_w, 6), share, fill)
		# Flasks: a little oil flask and how many you carry.
		var fx := size.x - 34.0
		var fc := Vector2(fx, size.y / 2.0 + 1.0)
		draw_rect(Rect2(fc + Vector2(-2, -10), Vector2(4, 4)), AetherStyle.BRONZE)
		draw_circle(fc + Vector2(0, 1), 6.0, AetherStyle.BRONZE_DARK)
		draw_circle(fc + Vector2(0, 2), 4.5, Color(0.95, 0.6, 0.25, 0.9) if GameState.lantern_flasks > 0 else AetherStyle.IRON)
		draw_arc(fc + Vector2(0, 1), 6.0, 0, TAU, 16, AetherStyle.GOLD_DIM, 1.0, true)
		AetherStyle.text(self, numbers, Vector2(fx + 9, fc.y + 6), str(GameState.lantern_flasks), 16,
			AetherStyle.TEXT if GameState.lantern_flasks > 0 else AetherStyle.DANGER)
		if _msg_time > 0.0:
			var a := clampf(_msg_time, 0.0, 1.0)
			var w := AetherStyle.text_width(serif, _msg, 15)
			AetherStyle.text_outlined(self, serif, Vector2(size.x - w - 4.0, -8.0), _msg, 15, Color(AetherStyle.TEXT, a), 3, Color(0, 0, 0, 0.85 * a))
