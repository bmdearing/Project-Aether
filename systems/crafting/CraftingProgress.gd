extends RefCounted
class_name CraftingProgress
## A character's crafting state: known styles and their grades, expertise XP per profession,
## station upgrades (a station id for its Master's upgrade, or
## StyleCatalog.CONDENSER) and the craft counter that seeds every roll.

var known_styles: Array[StringName] = []
## Style -> grade above Field (1 Guild, 2 Master's); repeat recipes raise it.
var style_grades: Dictionary = {}
var expertise_xp: Dictionary = {}
var upgrades: Array[StringName] = []
var nonce: int = 0

func knows(style: StringName) -> bool:
	return known_styles.has(style)

func learn(style: StringName) -> bool:
	if style == &"" or knows(style) or StyleCatalog.get_def(style) == null:
		return false
	known_styles.append(style)
	return true

func grade(style: StringName) -> int:
	return int(style_grades.get(style, 0))

## Raises a known style one grade. False at its top grade.
func raise_grade(style: StringName) -> bool:
	var def := StyleCatalog.get_def(style)
	if not knows(style) or def == null or grade(style) >= def.max_grade():
		return false
	style_grades[style] = grade(style) + 1
	return true

func has_upgrade(id: StringName) -> bool:
	return upgrades.has(id)

func add_upgrade(id: StringName) -> void:
	if not upgrades.has(id):
		upgrades.append(id)

static func xp_for_level(level: int) -> float:
	return Constants.EXPERTISE_XP_BASE * pow(float(level), Constants.EXPERTISE_XP_EXPONENT)

func expertise(profession: StringName) -> int:
	var xp := float(expertise_xp.get(profession, 0.0))
	var level := 0
	while level < Constants.EXPERTISE_MAX_LEVEL and xp >= xp_for_level(level + 1):
		level += 1
	return level

func add_xp(profession: StringName, amount: float) -> void:
	if profession != &"":
		expertise_xp[profession] = float(expertise_xp.get(profession, 0.0)) + amount

func to_dict() -> Dictionary:
	return {
		"styles": known_styles.map(func(s: StringName) -> String: return String(s)),
		"grades": style_grades.duplicate(),
		"xp": expertise_xp.duplicate(),
		"upgrades": upgrades.map(func(s: StringName) -> String: return String(s)),
		"nonce": nonce,
	}

static func from_dict(d: Dictionary) -> CraftingProgress:
	var p := CraftingProgress.new()
	for s in d.get("styles", []):
		p.known_styles.append(StringName(s))
	var grades: Variant = d.get("grades", {})
	if grades is Dictionary:
		for k in grades:
			p.style_grades[StringName(k)] = int(grades[k])
	var xp: Variant = d.get("xp", {})
	if xp is Dictionary:
		for k in xp:
			p.expertise_xp[StringName(k)] = float(xp[k])
	for s in d.get("upgrades", []):
		p.upgrades.append(StringName(s))
	p.nonce = int(d.get("nonce", 0))
	return p
