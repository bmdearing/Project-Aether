extends Node3D
## F6 sandbox. Use the real player, equipment, input actions and combat clock.
@onready var player: Player = $Player

func _ready() -> void:
	var weapon := load("res://data/weapons/instances/crude_greatsword.tres").duplicate() as Weapon
	player.equipment.offhand = null
	player.equipment.equip(weapon, true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
