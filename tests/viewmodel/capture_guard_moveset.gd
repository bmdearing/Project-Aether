extends Node
## Films the default greatsword's whole moveset: guard, the guard chain, the
## light chain, the heavy chain. Prints which frames each move covers.
## Run with --write-movie <file.avi> --fixed-fps 60 --resolution 960x540.
var player: Player
var count := 0
var last: MeleeMove

func _ready() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	var arena := preload("res://tests/combat/GuardedPractice.tscn").instantiate()
	add_child(arena)
	arena.get_node("Instructions").hide()
	player = arena.get_node("Player")
	player.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.camera.fov = 80
	run()

func _physics_process(_delta: float) -> void:
	count += 1

func wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame

func note(what: String) -> void:
	print("MOVE ", count, " ", what)

func chain(what: String, hits: int, press: Callable) -> void:
	press.call()
	last = null
	var done := 0
	while true:
		await get_tree().physics_frame
		var move := player.melee_attack.current_move()
		if move == null:
			break
		if move != last:
			last = move
			done += 1
			note(what + " " + move.move_name)
		if done < hits:
			press.call()
	note("rest")

## Films one part (guard, light) when named after "--", so parts can run in
## parallel. Prints a measurement line per frame with "probe".
func run() -> void:
	var args := OS.get_cmdline_user_args()
	get_viewport().scaling_3d_scale = 0.6 if args.has("quick") else 1.0
	await wait(12)
	if not args.has("light"):
		player.weapon_stance._enter_stance()
		await wait(24)
		await chain("guard", 3, player.melee_attack.try_stance_attack)
		await wait(20)
		if args.has("single"):
			await chain("single", 1, player.melee_attack.try_stance_attack)
			await wait(20)
			await chain("diagonal only", 1, player.melee_attack.try_stance_attack)
			await wait(20)
		player.weapon_stance._exit_stance()
		await wait(20)
	if not args.has("guard"):
		await chain("light", 3, player.melee_attack.try_light)
		await wait(20)
	get_tree().quit()

func _process(_delta: float) -> void:
	if player and OS.get_cmdline_user_args().has("probe"):
		_measure.call_deferred()

var _last := {}
func _measure() -> void:
	var view := player.arm_rig._guarded
	var sk := view.skeleton
	var sword := sk.get_bone_global_pose(sk.find_bone("sword_pivot"))
	var tip := sword * Vector3(0, view.blade_length, 0)
	var line := "%d ph %.2f hilt %s tip %s" % [count, player.melee_attack.light_phase(), _screen(sword.origin), _screen(tip)]
	for side in ["r", "l"]:
		var hand := sk.get_bone_global_pose(sk.find_bone("hand_" + side))
		var fore := sk.get_bone_global_pose(sk.find_bone("lowerarm_" + side))
		line += " %s wrist %d" % [side, rad_to_deg(hand.basis.y.angle_to(fore.basis.y))]
		if _last.has(side):
			line += " step %.0fmm" % ((fore.origin - _last[side] as Vector3).length() * 1000.0)
		_last[side] = fore.origin
	if _last.has("q"):
		line += " turn %d" % rad_to_deg(sword.basis.get_rotation_quaternion().angle_to(_last.q))
	_last.q = sword.basis.get_rotation_quaternion()
	print(line)

func _screen(p: Vector3) -> String:
	if p.z > -0.05:
		return "behind"
	return "(%.2f %.2f)" % [p.x / (-p.z * 1.492), p.y / (-p.z * 0.839)]
