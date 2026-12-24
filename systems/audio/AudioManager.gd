extends Node
## Autoload. Plays one-shot SFX through a small round-robin pool so rapid
## fire (full-auto, shotgun pellets) reuses players instead of piling up new
## ones. A null stream is a silent no-op, so empty SoundLibrary slots stay
## quiet. (No class_name: autoload singleton.)
##
## Also plays the sounds that hang off EventBus (blocks, loot, crafting),
## a click for every button, one looping ambience bed (play_ambience()) and
## the hurt distortion (play_hurt_distortion()).
##
## Buses (default_bus_layout.tres): Music, Effects, Ambience and Interface,
## each with its own volume slider. Any player still on Master when it enters
## the tree moves to Effects; music players set bus = Music themselves.
## While a menu or NPC screen is open the Music bus is dipped and muffled.

const SFX_POOL_SIZE := 16
const PITCH_VARIATION := 0.05
## The same stream won't start again within this window (a spell hitting a
## whole pack plays its hit once, not ten times stacked).
const REPEAT_GUARD_MSEC := 40
const UI_CLICK_DB := -10.0
const AMBIENCE_FADE_SEC := 1.5

const BUS_MUSIC := &"Music"
const BUS_EFFECTS := &"Effects"
const BUS_AMBIENCE := &"Ambience"
const BUS_INTERFACE := &"Interface"
## Buses with their own volume slider, in settings order: [bus, label].
const VOLUME_BUSES := [[BUS_MUSIC, "Music"], [BUS_EFFECTS, "Effects"], [BUS_AMBIENCE, "Ambience (rain, wind, thunder)"], [BUS_INTERFACE, "Interface"]]

var _sfx_pool: Array[AudioStreamPlayer3D] = []
var _pool_index: int = 0
var _gun_pool: Array[AudioStreamPlayer] = []
var _gun_index := 0
var _last_shot: Dictionary = {}
var _last_played: Dictionary = {}  # stream instance id -> msec
var _ambience: Array[AudioStreamPlayer] = []
var _ambience_id: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(8):
		var gun := AudioStreamPlayer.new()
		gun.bus = BUS_EFFECTS
		add_child(gun)
		_gun_pool.append(gun)
	for i in range(SFX_POOL_SIZE):
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 8.0
		player.bus = BUS_EFFECTS
		add_child(player)
		_sfx_pool.append(player)
	get_tree().node_added.connect(_on_node_added)
	EventBus.parry_successful.connect(func(player: Node, _attacker: Node): if player is Node3D: play_at(SoundLib.pick_random(SoundLib.library.parry), (player as Node3D).global_position, -2.0))
	EventBus.hit_blocked.connect(func(player: Node): if player is Node3D: play_at(SoundLib.pick_random(SoundLib.library.shield_block), (player as Node3D).global_position, -3.0))
	EventBus.loot_dropped.connect(_on_loot_dropped)
	EventBus.loot_picked_up.connect(func(_item): play_2d(SoundLib.library.item_pickup, -8.0))
	EventBus.craft_completed.connect(func(_item, _result): play_2d(SoundLib.library.craft_apply, -6.0, BUS_INTERFACE))
	EventBus.craft_failed.connect(func(_item, _error, _message): play_2d(SoundLib.library.dry_click, -6.0, BUS_INTERFACE))
	EventBus.ability_cast_failed.connect(_on_ability_cast_failed)
	_setup_hurt_fx()
	_setup_music_muffle()

## Monster Infrequents land louder, with a second chime, so they stand out.
func _on_loot_dropped(item: Item, at: Vector3) -> void:
	var mi := item != null and not item.perks.is_empty()
	play_at(SoundLib.pick_random(SoundLib.library.item_drop), at, -2.0 if mi else -8.0)
	if mi:
		play_at(SoundLib.library.craft_apply, at, -2.0)

## Warcraft III's Human "Not enough mana", at most once per NO_MANA_VOICE_GAP_MSEC.
const NOT_ENOUGH_MANA := preload("res://assets/sfx/ui/not_enough_mana.ogg")
const NO_MANA_VOICE_GAP_MSEC := 1500
var _no_mana_voice_at: int = -NO_MANA_VOICE_GAP_MSEC

func _on_ability_cast_failed(caster: Node, _ability: Ability, reason: String) -> void:
	if not caster is Player or reason != "Not enough Mana":
		return
	var now := Time.get_ticks_msec()
	if now - _no_mana_voice_at < NO_MANA_VOICE_GAP_MSEC:
		return
	_no_mana_voice_at = now
	var player := AudioStreamPlayer.new()  # not play_2d(): no pitch jitter on a voice
	add_child(player)
	player.stream = NOT_ENOUGH_MANA
	player.bus = BUS_INTERFACE
	player.volume_db = -2.0
	player.play()
	player.finished.connect(player.queue_free)

## Keep first-person gunfire centered and independent of pooled impact sounds.
func play_player_fire(ammo: Constants.AmmoType, origin: Vector3) -> void:
	var lib := SoundLib.library
	if lib == null:
		return
	var shots: Array[AudioStream]
	match ammo:
		Constants.AmmoType.PISTOL: shots = lib.pistol_fire
		Constants.AmmoType.REVOLVER: shots = lib.revolver_fire
		Constants.AmmoType.SHOTGUN: shots = lib.shotgun_fire
		Constants.AmmoType.RIFLE: shots = lib.rifle_fire
		Constants.AmmoType.AUTOMATIC: shots = lib.automatic_fire
		_:
			play_at(lib.get_fire_sound(ammo), origin)
			return
	if shots.is_empty():
		return
	var index := randi_range(0, shots.size() - 1)
	if shots.size() > 1 and index == _last_shot.get(ammo, -1):
		index = (index + randi_range(1, shots.size() - 1)) % shots.size()
	_last_shot[ammo] = index
	var gun := _gun_pool[_gun_index]
	_gun_index = (_gun_index + 1) % _gun_pool.size()
	gun.stream = shots[index]
	gun.pitch_scale = randf_range(0.98, 1.02)
	gun.volume_db = -3.0
	gun.play()

func _guarded(stream: AudioStream) -> bool:
	var now := Time.get_ticks_msec()
	var id := stream.get_instance_id()
	if now - int(_last_played.get(id, -REPEAT_GUARD_MSEC)) < REPEAT_GUARD_MSEC:
		return true
	_last_played[id] = now
	return false

func play_at(stream: AudioStream, position: Vector3, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if stream == null or _guarded(stream):
		return
	var player := _sfx_pool[_pool_index]
	_pool_index = (_pool_index + 1) % SFX_POOL_SIZE
	player.stream = stream
	player.global_position = position
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale + randf_range(-PITCH_VARIATION, PITCH_VARIATION)
	player.play()

func play_2d(stream: AudioStream, volume_db: float = 0.0, bus: StringName = BUS_EFFECTS) -> void:
	if stream == null or _guarded(stream):
		return
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.bus = bus
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-PITCH_VARIATION, PITCH_VARIATION)
	player.play()
	player.finished.connect(player.queue_free)

## Every button clicks; inventory and other item slots handle their own.
## Players still on Master move to Effects.
func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node is ItemSlotButton:
		(node as BaseButton).pressed.connect(func(): play_2d(SoundLib.library.ui_click, UI_CLICK_DB, BUS_INTERFACE))
	elif node is AudioStreamPlayer3D:
		if (node as AudioStreamPlayer3D).bus == &"Master":
			(node as AudioStreamPlayer3D).bus = BUS_EFFECTS
	elif node is AudioStreamPlayer:
		if (node as AudioStreamPlayer).bus == &"Master":
			(node as AudioStreamPlayer).bus = BUS_EFFECTS
	elif node is AudioStreamPlayer2D:
		if (node as AudioStreamPlayer2D).bus == &"Master":
			(node as AudioStreamPlayer2D).bus = BUS_EFFECTS

## Crossfades to a looping ambience: one Ambience.LOOPS id, or several
## layered with optional dB offsets ("river:-9,forest"). "" fades it out.
func play_ambience(spec: String, volume_db: float = 0.0) -> void:
	if spec == ambience_id():
		return
	_ambience_id = spec
	for old in _ambience:
		if old.has_meta("sparse_tween"):
			(old.get_meta("sparse_tween") as Tween).kill()
		var out := create_tween()
		out.tween_property(old, "volume_db", -60.0, AMBIENCE_FADE_SEC * 0.5)
		out.tween_callback(old.queue_free)
	_ambience.clear()
	for layer in spec.split(",", false):
		var parts := layer.strip_edges().split(":")
		var id := parts[0]
		var stream := Ambience.load_loop(id)
		if stream == null:
			push_error("AudioManager: ambience loop '%s' is missing or not imported" % id)
			continue
		var offset := float(parts[1]) if parts.size() > 1 else 0.0
		var player := AudioStreamPlayer.new()
		add_child(player)
		player.bus = BUS_AMBIENCE
		player.stream = stream
		player.volume_db = -60.0
		_ambience.append(player)
		var target_db := volume_db + Ambience.volume_db(id) + offset
		if Ambience.SPARSE.has(id):
			player.volume_db = -80.0
			player.play(randf() * stream.get_length())
			_run_sparse_layer(player, target_db)
		else:
			player.play()
			create_tween().tween_property(player, "volume_db", target_db, AMBIENCE_FADE_SEC)

## The loop keeps running silently and is faded up for a short window now and
## then, so it is heard Ambience.SPARSE_DUTY of the time.
func _run_sparse_layer(player: AudioStreamPlayer, target_db: float) -> void:
	var fade := Ambience.SPARSE_FADE_SEC
	# A random head start so layered maps don't all swell together.
	await get_tree().create_timer(randf_range(1.0, 12.0)).timeout
	while is_instance_valid(player) and _ambience.has(player):
		var on_sec := randf_range(Ambience.SPARSE_ON_SEC.x, Ambience.SPARSE_ON_SEC.y)
		var off_sec := on_sec * (1.0 - Ambience.SPARSE_DUTY) / Ambience.SPARSE_DUTY * randf_range(0.7, 1.3)
		var tw := player.create_tween()
		player.set_meta("sparse_tween", tw)
		tw.tween_property(player, "volume_db", target_db, fade)
		tw.tween_interval(maxf(on_sec - 2.0 * fade, 0.0))
		tw.tween_property(player, "volume_db", -80.0, fade)
		await tw.finished
		if not (is_instance_valid(player) and _ambience.has(player)):
			return
		await get_tree().create_timer(off_sec).timeout

func ambience_id() -> String:
	return _ambience_id if _ambience.any(func(p: AudioStreamPlayer): return is_instance_valid(p) and p.playing) else ""

## ---- Hurt distortion: a short crunchy, muffled dip on the Master bus when
## the player takes a crit or drops into low Life (EventBus.player_hurt_badly).
const HURT_SECONDS := 0.6
const HURT_ATTACK := 0.06
const HURT_DRIVE := 0.55
const HURT_CUTOFF_HZ := 1100.0
const OPEN_CUTOFF_HZ := 20000.0
var _hurt_distortion: AudioEffectDistortion
var _hurt_filter: AudioEffectLowPassFilter
var _hurt_tween: Tween

func _setup_hurt_fx() -> void:
	var bus := AudioServer.get_bus_index("Master")
	_hurt_distortion = AudioEffectDistortion.new()
	_hurt_distortion.mode = AudioEffectDistortion.MODE_OVERDRIVE
	_hurt_distortion.drive = 0.0
	_hurt_filter = AudioEffectLowPassFilter.new()
	_hurt_filter.cutoff_hz = OPEN_CUTOFF_HZ
	AudioServer.add_bus_effect(bus, _hurt_distortion)
	AudioServer.add_bus_effect(bus, _hurt_filter)
	_set_hurt_enabled(false)
	EventBus.player_hurt_badly.connect(func(_player: Node) -> void: play_hurt_distortion())

func _set_hurt_enabled(on: bool) -> void:
	var bus := AudioServer.get_bus_index("Master")
	for i in AudioServer.get_bus_effect_count(bus):
		var fx := AudioServer.get_bus_effect(bus, i)
		if fx == _hurt_distortion or fx == _hurt_filter:
			AudioServer.set_bus_effect_enabled(bus, i, on)

## In fast, out over the rest of HURT_SECONDS; a new one restarts it.
func play_hurt_distortion() -> void:
	if _hurt_distortion == null:
		return
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	_set_hurt_enabled(true)
	_hurt_tween = create_tween().set_parallel(true)
	_hurt_tween.tween_method(_set_hurt_amount, 0.0, 1.0, HURT_ATTACK)
	_hurt_tween.chain().tween_method(_set_hurt_amount, 1.0, 0.0, HURT_SECONDS - HURT_ATTACK).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_hurt_tween.chain().tween_callback(_set_hurt_enabled.bind(false))

func _set_hurt_amount(t: float) -> void:
	_hurt_distortion.drive = HURT_DRIVE * t
	_hurt_distortion.post_gain = -4.0 * t
	_hurt_filter.cutoff_hz = lerpf(OPEN_CUTOFF_HZ, HURT_CUTOFF_HZ, sqrt(t))

## ---- Music muffle: while a menu or NPC screen is up (AetherStyle.menu_open)
## the Music bus drops MUFFLE_DB and loses its highs, as if heard from the
## next room. Eases in and out over MUFFLE_FADE_SEC.
const MUFFLE_DB := -7.0
const MUFFLE_CUTOFF_HZ := 900.0
const MUFFLE_FADE_SEC := 0.35
const MUFFLE_POLL_SEC := 0.1
var _muffle_amp: AudioEffectAmplify
var _muffle_filter: AudioEffectLowPassFilter
var _muffle := 0.0
var _muffle_target := 0.0
var _muffle_poll := 0.0

func _setup_music_muffle() -> void:
	var bus := AudioServer.get_bus_index(BUS_MUSIC)
	if bus < 0:
		return
	_muffle_amp = AudioEffectAmplify.new()
	_muffle_filter = AudioEffectLowPassFilter.new()
	_muffle_filter.cutoff_hz = OPEN_CUTOFF_HZ
	AudioServer.add_bus_effect(bus, _muffle_amp)
	AudioServer.add_bus_effect(bus, _muffle_filter)
	_apply_muffle()

func _process(delta: float) -> void:
	if _muffle_amp == null:
		return
	_muffle_poll -= delta
	if _muffle_poll <= 0.0:
		_muffle_poll = MUFFLE_POLL_SEC
		_muffle_target = 1.0 if AetherStyle.menu_open(get_tree()) else 0.0
	if _muffle != _muffle_target:
		_muffle = move_toward(_muffle, _muffle_target, delta / MUFFLE_FADE_SEC)
		_apply_muffle()

func _apply_muffle() -> void:
	_muffle_amp.volume_db = MUFFLE_DB * _muffle
	# Exponential sweep so the filter closes evenly to the ear.
	_muffle_filter.cutoff_hz = OPEN_CUTOFF_HZ * pow(MUFFLE_CUTOFF_HZ / OPEN_CUTOFF_HZ, _muffle)
	var bus := AudioServer.get_bus_index(BUS_MUSIC)
	for i in AudioServer.get_bus_effect_count(bus):
		var fx := AudioServer.get_bus_effect(bus, i)
		if fx == _muffle_amp or fx == _muffle_filter:
			AudioServer.set_bus_effect_enabled(bus, i, _muffle > 0.0)

## Linear 0-1 volume for a bus; 0 mutes it.
func set_bus_volume(bus_name: StringName, linear: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(bus, linear <= 0.0)
