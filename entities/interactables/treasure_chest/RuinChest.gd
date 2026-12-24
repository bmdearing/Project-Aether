class_name RuinChest
extends TreasureChest
## The gilded chest in a ruin of the open world (WorldRuins): as rich as a
## Figment's secret hoard, with no seal and no guardians. Never on the minimap.

const MODEL := preload("res://assets/models/doodads/props/ruin_chest.glb")
const LID := preload("res://assets/models/doodads/props/ruin_chest_lid.glb")
## Where the lid hangs: height, and how far back (build_props.py).
const HINGE := Vector3(0.0, 0.52, -0.37)

func _ready() -> void:
	roll_scale = MapEncounters.HOARD_ROLL_SCALE
	rarity_bonus = MapEncounters.HOARD_RARITY_BONUS
	super._ready()
	remove_from_group("treasure_chest")
	_glow.light_energy = 0.7

func _build_body(body: StaticBody3D) -> void:
	body.add_child(MODEL.instantiate())
	_lid = Node3D.new()
	_lid.position = HINGE
	body.add_child(_lid)
	_lid.add_child(LID.instantiate())
