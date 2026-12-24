class_name QuestItems
## Quest items: things a character finds once and uses at one place. They are
## not inventory items, so they can't be dropped, sold or lost. State is saved
## in GameState.quest_items: id -> {"state", "spot"}; no entry = not in the
## world yet. Every change emits EventBus.quest_item_changed.

const LYING := "lying"
const CARRIED := "carried"
const USED := "used"

## The Reality Engine's missing part (Campaign only: Fragmented Reality levels
## through the Engine, so there it always works).
const ESCAPEMENT := &"escapement"
const ESCAPEMENT_LEVEL := 65

const ALL := {
	ESCAPEMENT: {
		"name": "The Escapement",
		"text": "A gold escape wheel with a splinter of memory for a hub. It belongs in the floor lens of the Reality Engine, in the Memory Nexus.",
		"model": "res://assets/models/doodads/memory/nx_escapement.glb",
		# Where in the Nexus it can lie; one is picked per character. Behind the
		# Engine, the clock, the traders, the archive and the workshop.
		"spots": [Vector2(-1.8, -21.7), Vector2(-4.7, 17.4), Vector2(1.6, 20.2), Vector2(-21.4, -0.6),
			Vector2(20.4, 0.2), Vector2(20.4, -8.0), Vector2(-23.9, 17.6), Vector2(-13.4, 19.8)],
	},
}

static func state_of(id: StringName) -> String:
	return str((GameState.quest_items.get(String(id), {}) as Dictionary).get("state", ""))

static func spot_of(id: StringName) -> Vector2:
	var spots: Array = ALL[id]["spots"]
	return spots[posmod(int((GameState.quest_items.get(String(id), {}) as Dictionary).get("spot", 0)), spots.size())]

static func set_state(id: StringName, state: String) -> void:
	var entry: Dictionary = GameState.quest_items.get_or_add(String(id), {})
	entry["state"] = state
	EventBus.quest_item_changed.emit(id)

## Lays the item on the floor at one of its spots, picked at random.
static func drop(id: StringName) -> void:
	GameState.quest_items[String(id)] = {"spot": randi() % (ALL[id]["spots"] as Array).size()}
	set_state(id, LYING)

static func carried() -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in ALL:
		if state_of(id) == CARRIED:
			result.append(id)
	return result

static func engine_works() -> bool:
	return GameState.game_mode != GameState.GameMode.CAMPAIGN or state_of(ESCAPEMENT) == USED

## Puts what the character has earned into the world. True when something fell.
static func check_level() -> bool:
	if engine_works() or state_of(ESCAPEMENT) != "" or GameState.player_level < ESCAPEMENT_LEVEL:
		return false
	drop(ESCAPEMENT)
	return true

## Levelling up: the part falls in the Nexus, and you hear of it wherever you are.
static func on_level_up(_level: int) -> void:
	if check_level():
		announce("Something Has Fallen", "Far away, in the Memory Nexus", 5.0)

## A centred banner in the current scene, after `wait` seconds.
static func announce(title: String, subtitle: String, wait := 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if wait > 0.0:
		await tree.create_timer(wait).timeout
	var banner := tree.get_first_node_in_group(&"quest_banner") as PlaceBanner
	if banner == null:
		if tree.current_scene == null:
			return
		banner = PlaceBanner.new()
		banner.add_to_group(&"quest_banner")
		tree.current_scene.add_child(banner)
	banner.announce(title, subtitle, true)
