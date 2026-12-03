extends RefCounted
class_name Covenants
## Groundwork for Covenants: orders met through the campaign that lend power.
## Each takes its own token as offerings; offerings build reputation, and
## reputation breakpoints unlock the order's vendor recipes (gear typed to
## it). Each order also teaches 2-4 Ascendancies of 6-10 keystones; the
## player may hold KEYSTONE_LIMIT keystones, one per trial cleared.
##
## Names, tokens, keystones and recipes are placeholders until the design
## settles; nothing here is wired to stats or a vendor yet. State lives in
## GameState.covenants: {id: {"rep", "ascendancy", "keystones", "trials"}}.

const KEYSTONE_LIMIT := 4
## Reputation needed for each rank; rank n unlocks the recipes tagged n.
const BREAKPOINTS: Array[int] = [100, 300, 700, 1500]
const RANK_NAMES: Array[String] = ["Stranger", "Initiate", "Sworn", "Exalted", "Paragon"]

## Trial n (1-4) is made of these parts; one keystone point each.
const TRIALS := {
	1: {"name": "Trial of Footing", "parts": ["jump_puzzle"], "difficulty": 0.3},
	2: {"name": "Trial of the Gauntlet", "parts": ["gauntlet", "boss"], "difficulty": 0.4},
	3: {"name": "Trial of Ascent", "parts": ["jump_puzzle", "boss"], "difficulty": 0.6},
	4: {"name": "Trial of the Covenant", "parts": ["jump_puzzle_hard", "gauntlet", "boss"], "difficulty": 0.85},
}

## id -> name, token (turn-in item id), reputation per token, recipes by
## rank, and Ascendancies (id -> name + keystones [id, name, text]).
const ORDERS := {
	"ember_vigil": {
		"name": "The Ember Vigil",
		"token": "vigil_cinder",
		"rep_per_token": 10,
		"recipes": {1: ["vigil_blade"], 2: ["vigil_mail"], 3: ["vigil_signet"], 4: ["vigil_relic"]},
		"ascendancies": {
			"pyrewarden": {"name": "Pyrewarden", "keystones": [
				["kindled_guard", "Kindled Guard", "Blocking a hit ignites the attacker."],
				["ash_mantle", "Ash Mantle", "Ignited enemies deal less damage to you."],
				["last_ember", "Last Ember", "Once per map, a killing blow leaves you at 1 Life and burning."],
				["hearth_ward", "Hearth Ward", "Standing still builds Ward."],
				["cinder_step", "Cinder Step", "Dashing leaves burning ground."],
				["vigil_flame", "Vigil Flame", "Fire damage also counts as Aetheric for modifiers."],
			]},
			"flamecaller": {"name": "Flamecaller", "keystones": [
				["pyre_chain", "Pyre Chain", "Ignites spread to one nearby enemy on death."],
				["white_heat", "White Heat", "Critical strikes with fire spells always ignite."],
				["fuel", "Fuel", "Each ignited enemy nearby grants cast speed."],
				["smother", "Smother", "Your ignites deal damage faster but last half as long."],
				["beacon", "Beacon", "Your fire spells light the area and reveal hidden things."],
				["immolate", "Immolate", "Spend Life instead of Mana on fire spells."],
			]},
		},
	},
	"tide_concord": {
		"name": "The Tide Concord",
		"token": "concord_pearl",
		"rep_per_token": 10,
		"recipes": {1: ["concord_bow"], 2: ["concord_hood"], 3: ["concord_band"], 4: ["concord_relic"]},
		"ascendancies": {
			"undertow": {"name": "Undertow", "keystones": [
				["drag", "Drag", "Hits pull light enemies toward you."],
				["riptide", "Riptide", "Chilled enemies take more damage from behind."],
				["still_water", "Still Water", "Evading a hit grants a brief Ward."],
				["deep_breath", "Deep Breath", "Ledge climbs and jumps restore Mana."],
				["brine", "Brine", "Your bleeds also chill."],
				["tidal_mark", "Tidal Mark", "Marked enemies are slowed while you move away."],
			]},
			"stormglass": {"name": "Stormglass", "keystones": [
				["refraction", "Refraction", "Projectiles split once on their first hit."],
				["glass_eye", "Glass Eye", "Accuracy also adds to critical strike chance."],
				["squall", "Squall", "Every fifth attack releases a lightning bolt."],
				["calm_eye", "Calm Eye", "While no enemy is close, you deal more damage."],
				["shatterpoint", "Shatterpoint", "Frozen enemies shatter on a critical strike."],
				["undertow_shot", "Undertow Shot", "Arrows return toward you after their range."],
			]},
		},
	},
	"veiled_choir": {
		"name": "The Veiled Choir",
		"token": "choir_bell",
		"rep_per_token": 10,
		"recipes": {1: ["choir_staff"], 2: ["choir_robe"], 3: ["choir_amulet"], 4: ["choir_relic"]},
		"ascendancies": {
			"dirgesinger": {"name": "Dirgesinger", "keystones": [
				["requiem", "Requiem", "Corpses near you raise as brief echoes."],
				["hush", "Hush", "Curses you apply cannot be resisted."],
				["mourning", "Mourning", "Allies' deaths grant you damage for a while."],
				["grave_note", "Grave Note", "Your minions explode on death."],
				["long_silence", "Long Silence", "Damage over time lasts longer, ticks slower."],
				["choir_of_bones", "Choir of Bones", "One more minion; minions have less Life."],
			]},
			"cantor": {"name": "Cantor", "keystones": [
				["resonance", "Resonance", "Casting the same spell twice in a row empowers it."],
				["overtone", "Overtone", "Area of effect also increases damage."],
				["discord", "Discord", "Enemies hit by two spell types take more damage."],
				["harmony", "Harmony", "Mana spent fills a Ward."],
				["crescendo", "Crescendo", "Cast speed rises while you keep casting."],
				["veil", "Veil", "Leaving combat makes you briefly unseen."],
			]},
		},
	},
}

static func state(id: String) -> Dictionary:
	if not GameState.covenants.has(id):
		GameState.covenants[id] = {"rep": 0, "ascendancy": "", "keystones": [], "trials": []}
	return GameState.covenants[id]

static func reputation(id: String) -> int:
	return int(state(id)["rep"])

## 0 = no rank yet; BREAKPOINTS.size() = top rank.
static func rank(id: String) -> int:
	var rep := reputation(id)
	var r := 0
	for b in BREAKPOINTS:
		if rep >= b:
			r += 1
	return r

## Offers `count` tokens; returns the rank reached.
static func turn_in(id: String, count: int) -> int:
	var s := state(id)
	s["rep"] = int(s["rep"]) + count * int(ORDERS[id]["rep_per_token"])
	return rank(id)

## Recipe ids unlocked so far.
static func recipes(id: String) -> Array[String]:
	var out: Array[String] = []
	var r := rank(id)
	var table: Dictionary = ORDERS[id]["recipes"]
	for n: int in table:
		if n <= r:
			for recipe: String in table[n]:
				out.append(recipe)
	return out

static func complete_trial(id: String, trial: int) -> void:
	var trials: Array = state(id)["trials"]
	for t in trials:  # a loaded save holds them as floats
		if int(t) == trial:
			return
	trials.append(trial)

## Keystone points: one per trial cleared, up to KEYSTONE_LIMIT.
static func keystone_points(id: String) -> int:
	return mini((state(id)["trials"] as Array).size(), KEYSTONE_LIMIT)

static func choose_ascendancy(id: String, ascendancy: String) -> bool:
	if not (ORDERS[id]["ascendancies"] as Dictionary).has(ascendancy):
		return false
	var s := state(id)
	if s["ascendancy"] != "" and s["ascendancy"] != ascendancy:
		s["keystones"] = []  # switching refunds the keystones
	s["ascendancy"] = ascendancy
	return true

## Takes a keystone of the chosen Ascendancy if a point is free.
static func take_keystone(id: String, keystone: String) -> bool:
	var s := state(id)
	if s["ascendancy"] == "":
		return false
	var keys: Array = s["keystones"]
	if keys.has(keystone) or keys.size() >= keystone_points(id):
		return false
	var known := false
	for k: Array in ORDERS[id]["ascendancies"][s["ascendancy"]]["keystones"]:
		known = known or k[0] == keystone
	if not known:
		return false
	keys.append(keystone)
	return true
