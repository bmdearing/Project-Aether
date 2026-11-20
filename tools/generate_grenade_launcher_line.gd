extends SceneTree
## Generates the Grenade Launcher base line (data/weapons/instances/
## gen_grenade_launcher_*.tres) from the Crossbow's Physical Damage line
## (crossbow_line1): same item levels, requirements, sockets and base damage
## (Weapon.RANGED_DAMAGE_SCALE sets the launcher's own scale), Explosive
## damage and an increased Explosive damage implicit.
## Run: godot --headless --path . --script res://tools/generate_grenade_launcher_line.gd

const DIR := "res://data/weapons/instances/"
const EXPLOSIVE := 2  # Constants.DamageType.EXPLOSIVE
const NAMES := {
	"crude_crossbow": "Crude Launcher", "light_crossbow": "Light Launcher", "war_crossbow": "War Launcher",
	"battle_crossbow": "Battle Launcher", "heavy_crossbow": "Heavy Launcher", "warlords_crossbow": "Warlord's Launcher",
	"titans_crossbow": "Titan's Launcher", "colossus_crossbow": "Colossus Launcher", "devastators_crossbow": "Devastator's Launcher",
}

func _init() -> void:
	var made := 0
	for file in DirAccess.get_files_at(DIR):
		if not file.begins_with("gen_crossbow_") or not file.ends_with(".tres"):
			continue
		var source := load(DIR + file) as Weapon
		if source == null or source.base_line_id != "crossbow_line1":
			continue
		var key := file.trim_prefix("gen_crossbow_").trim_suffix(".tres")
		var launcher := source.duplicate(true) as Weapon
		launcher.weapon_type = "Grenade Launcher"
		launcher.display_name = NAMES.get(key, source.display_name.replace("Crossbow", "Launcher"))
		launcher.item_id = "gen_grenade_launcher_" + launcher.display_name.to_snake_case().replace("'", "")
		launcher.base_line_id = "grenade_launcher_line1"
		launcher.native_damage_type = EXPLOSIVE
		launcher.flavor_text = "Explosive Rounds"
		for affix in launcher.affixes:
			if affix.is_implicit and affix.stat_key == "increased_physical_damage":
				affix.stat_key = "increased_explosive_damage"
				affix.display_name = "Explosive Damage"
				affix.description = "+%d%% increased Explosive damage" % roundi(affix.value)
		ResourceSaver.save(launcher, DIR + launcher.item_id + ".tres")
		made += 1
	print("generated %d grenade launcher bases" % made)
	quit()
