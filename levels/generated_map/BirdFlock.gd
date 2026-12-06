extends Node3D
## Small flocks of birds crossing the sky now and then over an outdoor
## Figment: flat billboard silhouettes flapping through three frames, flying
## past the camera in a loose V a little above head height. In the birdsong
## families a flyby sometimes brings a call with it; MapAtmosphere keeps them
## to daylight and light weather.

## family -> calls: whether flocks there call (songbirds; coast gulls and
## city pigeons stay quiet, the calls are forest birds).
const FAMILIES := {
	"forest": {"calls": true},
	"wilds": {"calls": true},
	"wetland": {"calls": true},
	"coast": {"calls": false},
	"city": {"calls": false},
}
## Seconds between flybys, and before the first one.
const INTERVAL := Vector2(35.0, 90.0)
const FIRST := Vector2(10.0, 30.0)
const FLOCK_SIZE := Vector2i(2, 7)
## Chance a flyby in a calling family plays a call as it passes.
const CALL_CHANCE := 0.55
const CALLS := ["bird_call_01", "bird_call_02", "bird_call_03", "bird_call_04", "bird_call_05", "bird_call_06"]
const CALL_DIR := "res://assets/sfx/world/"
## Path: starts this far from the camera, passes within PASS_OFFSET of it
## at PASS_HEIGHT above it, flies at SPEED.
const START_DISTANCE := 55.0
const PASS_OFFSET := Vector2(4.0, 22.0)
const PASS_HEIGHT := Vector2(6.0, 13.0)
const SPEED := Vector2(9.0, 13.0)
const WINGSPAN := 1.1
const FLAP_HZ := 9.0
const FRAME_SIZE := Vector2i(48, 24)
## Sheet frames for one wingbeat: down, level, up, level.
const FLAP_FRAMES := [0, 1, 2, 1]
## Render layer shared with the weather, which the minimap's camera leaves out.
const LAYER := 20

## Daytime only; MapAtmosphere turns this off at night and in heavy weather.
var active: bool = true

var _calls: bool = false
var _next_in: float = 0.0
var _rng := RandomNumberGenerator.new()
var _sheet_tex: ImageTexture
var _tint := Color(0.1, 0.1, 0.12)
## Live flocks: {"root": Node3D, "velocity": Vector3, "birds": [{sprite, phase, glide}], "age", "life", "call_at"}
var _flocks: Array[Dictionary] = []

func setup(family: String, map_seed: int) -> bool:
	if not FAMILIES.has(family):
		return false
	_calls = bool(FAMILIES[family]["calls"])
	_rng.seed = map_seed ^ 0xb1_4d5
	_next_in = _rng.randf_range(FIRST.x, FIRST.y)
	return true

func _ready() -> void:
	_sheet_tex = _sheet()

## Silhouette tint: near-black by day, a touch lighter in haze so distant
## birds don't punch holes in bright fog.
func set_tint(color: Color) -> void:
	_tint = color
	for flock in _flocks:
		for bird: Dictionary in flock["birds"]:
			(bird["sprite"] as Sprite3D).modulate = color

func _process(delta: float) -> void:
	if active:
		_next_in -= delta
		if _next_in <= 0.0:
			_next_in = _rng.randf_range(INTERVAL.x, INTERVAL.y)
			spawn_flock()
	for i in range(_flocks.size() - 1, -1, -1):
		var flock: Dictionary = _flocks[i]
		flock["age"] = float(flock["age"]) + delta
		var age: float = flock["age"]
		var root: Node3D = flock["root"]
		root.position += (flock["velocity"] as Vector3) * delta
		for bird: Dictionary in flock["birds"]:
			_animate(bird, age)
		if flock["call_at"] >= 0.0 and age >= float(flock["call_at"]):
			flock["call_at"] = -1.0
			_call(root.global_position)
		if age >= float(flock["life"]):
			root.queue_free()
			_flocks.remove_at(i)

## Sends one flock across the camera's sky now.
func spawn_flock() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var heading := Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)
	var side := heading.cross(Vector3.UP).normalized() * _rng.randf_range(PASS_OFFSET.x, PASS_OFFSET.y) * (1.0 if _rng.randf() < 0.5 else -1.0)
	var pass_point := cam.global_position + side + Vector3.UP * _rng.randf_range(PASS_HEIGHT.x, PASS_HEIGHT.y)
	var speed := _rng.randf_range(SPEED.x, SPEED.y)
	var root := Node3D.new()
	root.name = "Flock"
	add_child(root)
	root.global_position = pass_point - heading * START_DISTANCE
	root.basis = Basis.looking_at(heading, Vector3.UP)
	var birds: Array[Dictionary] = []
	var count := _rng.randi_range(FLOCK_SIZE.x, FLOCK_SIZE.y)
	for n in count:
		# A loose V: each bird a step back and out from the leader, alternating sides.
		var rank := int((n + 1) / 2.0)
		var x := float(rank) * _rng.randf_range(0.9, 1.6) * (1.0 if n % 2 == 1 else -1.0)
		var offset := Vector3(x, _rng.randf_range(-0.5, 0.5), float(rank) * _rng.randf_range(1.0, 1.8))
		var sprite := Sprite3D.new()
		sprite.texture = _sheet_tex
		sprite.hframes = 3
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded = false
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.modulate = _tint
		sprite.pixel_size = WINGSPAN * _rng.randf_range(0.85, 1.15) / float(FRAME_SIZE.x)
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.layers = 1 << (LAYER - 1)
		sprite.position = offset
		root.add_child(sprite)
		birds.append({"sprite": sprite, "base": offset, "phase": _rng.randf() * TAU,
			"rate": FLAP_HZ * _rng.randf_range(0.85, 1.15), "glide_at": _rng.randf_range(0.5, 3.0)})
	var life := START_DISTANCE * 2.0 / speed
	var call_at := START_DISTANCE / speed * _rng.randf_range(0.75, 1.0) if _calls and _rng.randf() < CALL_CHANCE else -1.0
	_flocks.append({"root": root, "velocity": heading * speed, "birds": birds, "age": 0.0, "life": life, "call_at": call_at})

## Flaps through the frames (down, level, up, level), now and then holding
## the wings level for a glide; each bird bobs a little on its own.
func _animate(bird: Dictionary, age: float) -> void:
	var sprite: Sprite3D = bird["sprite"]
	var cycle := fmod(age + float(bird["glide_at"]), 4.0)
	var phase: float = float(bird["phase"]) + age * float(bird["rate"]) * TAU
	if cycle < 1.1:
		sprite.frame = 1
	else:
		var step := posmod(int(phase / (TAU / 4.0)), 4)
		sprite.frame = int(FLAP_FRAMES[step])
	var base: Vector3 = bird["base"]
	sprite.position = base + Vector3(0.0, sin(age * 1.3 + float(bird["phase"])) * 0.25, 0.0)

func _call(at: Vector3) -> void:
	var path: String = CALL_DIR + str(CALLS[_rng.randi() % CALLS.size()]) + ".ogg"
	if ResourceLoader.exists(path):
		AudioManager.play_at(load(path) as AudioStream, at, 4.0, _rng.randf_range(0.92, 1.08))

## Three frames side by side: wings down, level, up. A small body with
## two tapered wings, drawn once per map.
static func _sheet() -> ImageTexture:
	var w := FRAME_SIZE.x
	var h := FRAME_SIZE.y
	var img := Image.create(w * 3, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Wing tip height relative to the body for each frame (+ is up on screen).
	var tips := [-6.0, 1.5, 8.0]
	var bends := [-1.0, 2.5, 4.0]
	for f in 3:
		var ox := f * w
		var cx := float(w) * 0.5
		var cy := float(h) * 0.5
		# Body: a short oval.
		_disc(img, ox, Vector2(cx, cy), Vector2(3.6, 3.0))
		_disc(img, ox, Vector2(cx, cy - 2.8), Vector2(2.2, 2.2))
		for s: float in [-1.0, 1.0]:
			# Each wing: shoulder -> elbow -> tip, thick at the shoulder.
			var shoulder := Vector2(cx + s * 2.0, cy)
			var elbow := Vector2(cx + s * 10.0, cy - float(bends[f]))
			var tip := Vector2(cx + s * 22.0, cy - float(tips[f]))
			_stroke(img, ox, shoulder, elbow, 5.0, 4.0)
			_stroke(img, ox, elbow, tip, 4.0, 1.6)
	return ImageTexture.create_from_image(img)

static func _disc(img: Image, ox: int, c: Vector2, r: Vector2) -> void:
	for y in range(int(c.y - r.y) - 1, int(c.y + r.y) + 2):
		for x in range(int(c.x - r.x) - 1, int(c.x + r.x) + 2):
			var d := Vector2((float(x) + 0.5 - c.x) / r.x, (float(y) + 0.5 - c.y) / r.y)
			if d.length() <= 1.0:
				_put(img, ox + x, y)

static func _stroke(img: Image, ox: int, a: Vector2, b: Vector2, ra: float, rb: float) -> void:
	var steps := int(a.distance_to(b) * 3.0) + 1
	for i in steps + 1:
		var t := float(i) / float(steps)
		var p := a.lerp(b, t)
		var r := lerpf(ra, rb, t)
		_disc(img, ox, p, Vector2(r, r) * 0.5 + Vector2(0.5, 0.5))

static func _put(img: Image, x: int, y: int) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, Color.WHITE)
