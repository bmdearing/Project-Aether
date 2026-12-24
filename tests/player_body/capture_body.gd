extends Node
## Looks at the player's own body in the Hub, saving PNGs to a folder.
## Run windowed: Godot --path . res://tests/player_body/capture_body.tscn --resolution 960x540 -- <folder>
## Shots: looking down while idle, walking, strafing and crouched, the shadow,
## a view from outside, and the Hero panel's figure in the armour sets.

const LOOK := {"Outfit": "Ranger", "Skin": "Honey", "Hair": "Copper", "Mantle": "Wine", "Eyes": "Jade"}
var _out := "user://"

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0] + "/"
	GameState.reset_to_defaults()
	GameState.player_portrait = LOOK
	get_tree().root.add_child(load("res://levels/hub/Hub.tscn").instantiate())
	await get_tree().create_timer(1.5).timeout
	var player := get_tree().get_first_node_in_group("player") as Player
	var start := player.global_transform
	for shot in [["idle", -89.0, "", 0.6], ["idle_60", -60.0, "", 0.2], ["idle_35", -35.0, "", 0.2], ["walk", -65.0, "move_forward", 0.5],
			["strafe", -65.0, "move_right", 0.5], ["crouch", -65.0, "crouch", 0.8], ["crouch_down", -89.0, "crouch", 0.8]]:
		player.head.rotation.x = 0.0
		player.camera.rotation.x = 0.0
		_pitch(player, shot[1])
		if shot[2] != "":
			Input.action_press(shot[2])
		await get_tree().create_timer(shot[3]).timeout
		await _snap(shot[0])
		print(shot[0], " clip ", player.body.clip)
		if shot[2] != "":
			Input.action_release(shot[2])
		await get_tree().create_timer(0.4).timeout
	# The armour sets: legs from above, then from outside with the full body drawn.
	for worn in [["plate", 1, 1], ["guardian", 2, 2], ["scout", 3, 3], ["leather", 4, 5], ["robe", 5, 4], ["brigandine", 6, 5], ["shroud", 7, 6], ["runic", 8, 7]]:
		player.global_transform = start     # the walks would otherwise add up and leave the island
		player.velocity = Vector3.ZERO
		_put_on(player, worn[1], worn[2])
		player._on_equipment_changed()
		for shot in [["_60", -60.0], ["_down", -89.0]]:
			_pitch(player, shot[1])
			await _snap(worn[0] + shot[0])
		Input.action_press("move_forward")
		await get_tree().create_timer(0.5).timeout
		await _snap(worn[0] + "_walk")
		Input.action_release("move_forward")
		await get_tree().create_timer(0.4).timeout
	# Outside view, with the full body drawn.
	var eye := Camera3D.new()
	get_tree().root.add_child(eye)
	eye.look_at_from_position(player.global_position + player.global_basis * Vector3(1.6, 1.5, -2.6), player.global_position + Vector3.UP * 0.9)
	eye.current = true
	await _snap("shadow_only")
	for part in player.body.model.parts:
		player.body.model.parts[part].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	await _snap("outside")
	for i in 8:
		var portrait := HeroPortrait.new()
		portrait.set_process(false)
		portrait.position = Vector2(5 + i * 239, 20)
		portrait.size = Vector2(236, 500)
		var layer := CanvasLayer.new()
		layer.layer = 90
		layer.add_child(portrait)
		add_child(layer)
		portrait.set_process(false)
		_put_on(player, [1, 2, 3, 4, 5, 6, 7, 8][i], [1, 2, 3, 5, 4, 5, 6, 7][i])
		GameState.player_portrait = LOOK.merged({"Style": "Bob", "Detail": "Beard", "Mantle": "Petrol"}, true) if i == 5 else LOOK
		portrait.refresh(player.equipment)
	await get_tree().create_timer(0.5).timeout
	await _snap("hero")
	get_tree().quit()

func _put_on(player: Player, body: int, helmet: int) -> void:
	var path := "res://data/armor/instances/%s_line%d.tres"
	player.equipment.body_armour = load(path % ["body_armour", body])
	player.equipment.helmet = load(path % ["helmet", helmet])
	var worn: Array = {2: [1, 1], 3: [2, 2], 4: [2, 4], 5: [3, 3], 6: [4, 5], 7: [5, 6], 8: [6, 7]}.get(body, [helmet, helmet])
	player.equipment.gloves = load(path % ["gloves", worn[0]])
	player.equipment.boots = load(path % ["boots", worn[1]])

func _pitch(player: Player, degrees: float) -> void:
	player.head.rotation.x = deg_to_rad(degrees)

func _snap(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + shot + ".png")
