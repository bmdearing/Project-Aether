extends RefCounted
## Which armour base shows which model set, shared by the whole-body model
## (CharacterModel) and the first-person arms (ArmGear). A set is one .glb from
## tools/blender/build_worn_armour.py with meshes named <Slot>_<Piece>.

const FOLDER := "res://assets/models/equipment/worn/"
## Bases missing here use CharacterModel's older CHEST and HELMETS parts, or show nothing.
const SETS := {
	"helmet_line1": "plate", "helmet_line2": "guardian",
	"body_armour_line1": "plate", "body_armour_line2": "guardian",
	"gloves_line1": "plate", "boots_line1": "plate",
	"body_armour_line3": "scout", "body_armour_line4": "leather",
	"gloves_line2": "leather", "boots_line2": "scout", "boots_line4": "leather",
	"helmet_line4": "robe", "body_armour_line5": "robe", "gloves_line3": "robe", "boots_line3": "robe",
	"helmet_line5": "brigandine", "body_armour_line6": "brigandine",
	"gloves_line4": "brigandine", "boots_line5": "brigandine",
	"helmet_line6": "shroud", "body_armour_line7": "shroud", "gloves_line5": "shroud", "boots_line6": "shroud",
	"helmet_line7": "runic", "body_armour_line8": "runic", "gloves_line6": "runic", "boots_line7": "runic",
}
## Colour of the body's cloth under a set's chest, so gaps between plates stay
## dark. Other sets leave the sleeves in the character's cloth colour.
const UNDERSUIT := {"plate": Color(0.035, 0.035, 0.045), "guardian": Color(0.035, 0.035, 0.045),
	"brigandine": Color(0.13, 0.12, 0.13),
	"shroud": Color(0.075, 0.065, 0.095), "runic": Color(0.035, 0.035, 0.045)}
## Sets whose chest covers the whole arm. The first-person sleeve under them is
## slimmer, so it stays inside the plates when the elbow folds.
const FULL_SLEEVES := ["plate", "guardian", "runic", "robe"]
## Colour of the first-person hands in a set's gloves.
const PALMS := {"plate": Color("3a3032"), "leather": Color("49301f"), "robe": Color("cdb48c"),
	"brigandine": Color("5e4028"), "shroud": Color("2a2326"), "runic": Color("30262a")}

static func of(piece: Armor) -> String:
	return SETS.get(piece.base_line_id, "") if piece else ""
