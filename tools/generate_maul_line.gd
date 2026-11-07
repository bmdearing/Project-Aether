extends SceneTree
## Generates the Maul (two-handed mace) base line (data/weapons/instances/gen_maul_*.tres)
## from the Claymore line's tiers: same item levels, requirements and sockets,
## ~10% more damage per hit for the slower swing (same as the Greataxe line).
## Run: godot --headless --path . --script res://tools/generate_maul_line.gd

const DIR := "res://data/weapons/instances/"
const DAMAGE_SCALE := 1.1
const NAMES := {
	"crude_claymore": "Crude Maul", "heavy_claymore": "Heavy Maul", "battle_claymore": "Battle Maul",
	"war_claymore": "War Maul", "breaker_claymore": "Breaker Maul", "crushing_claymore": "Crushing Maul",
	"sunder_claymore": "Sundering Maul", "ruin_claymore": "Ruin Maul", "colossus_claymore": "Colossus Maul",
	"titans_claymore": "Titan's Maul", "warlords_claymore": "Warlord's Maul", "devastators_claymore": "Devastator's Maul",
	"annihilator": "Pulverizer", "obliterator": "Worldbreaker", "cataclysm": "Cataclysm Maul",
}

func _init() -> void:
	var made := 0
	for file in DirAccess.get_files_at(DIR):
		if not file.begins_with("gen_claymore_") or not file.ends_with(".tres"):
			continue
		var key := file.trim_prefix("gen_claymore_").trim_suffix(".tres")
		var source := load(DIR + file) as Weapon
		var maul := source.duplicate(true) as Weapon
		maul.weapon_type = "Maul"
		maul.display_name = NAMES.get(key, source.display_name.replace("Claymore", "Maul"))
		var id := maul.display_name.to_snake_case().replace("'", "")
		maul.item_id = "gen_maul_" + id
		maul.base_line_id = source.base_line_id.replace("claymore", "maul")
		maul.base_damage_min = roundf(source.base_damage_min * DAMAGE_SCALE)
		maul.base_damage_max = roundf(source.base_damage_max * DAMAGE_SCALE)
		maul.flavor_text = "Heavy Crush"
		ResourceSaver.save(maul, DIR + maul.item_id + ".tres")
		made += 1
	print("generated %d maul bases" % made)
	quit()
