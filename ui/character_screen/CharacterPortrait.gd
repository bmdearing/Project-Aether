extends Control
## The save stores option names, so reordering choices doesn't change existing faces.
const OPTIONS := {
	"Outfit": ["Ranger", "Knight", "Sorceress"],
	"Build": ["Regular", "Lean", "Broad"],
	"Face": ["Angular", "Soft", "Square"],
	"Skin": ["Honey", "Porcelain", "Ochre", "Umber", "Ebony", "Ash"],
	"Style": ["Sweep", "Bob", "Crest", "Shaved", "Hood"],
	"Hair": ["Ink", "Copper", "Silver", "Wheat", "Chestnut", "Indigo"],
	"Eyes": ["Aether", "Amber", "Jade", "Ice", "Violet"],
	"Detail": ["None", "Scar", "Goggles", "Beard", "Veil"],
	"Mantle": ["Petrol", "Wine", "Moss", "Slate", "Plum"],
}
const COLORS := {
	"Honey":"ce8961", "Porcelain":"edbd9d", "Ochre":"ad6540", "Umber":"854832", "Ebony":"58312b", "Ash":"938890",
	"Ink":"272432", "Copper":"a74325", "Silver":"cacada", "Wheat":"d99a52", "Chestnut":"593026", "Indigo":"454578",
	"Aether":"4bf7fd", "Amber":"ffb743", "Jade":"71ec99", "Ice":"b9dbff", "Violet":"d5a1ff",
	"Petrol":"226370", "Wine":"8d3543", "Moss":"54704d", "Slate":"425378", "Plum":"68456c",
}

const WIDTH := {"Lean": 0.91, "Regular": 1.0, "Broad": 1.12}
static func normalize(raw: Variant) -> Dictionary:
	var result := {}
	for key in OPTIONS:
		var choice: Variant = raw.get(key) if raw is Dictionary else null
		result[key] = choice if choice is String and choice in OPTIONS[key] else OPTIONS[key][0]
	return result

static func roll(rng: RandomNumberGenerator) -> Dictionary:
	var result := {}
	for key in OPTIONS:
		var choices: Array = OPTIONS[key]
		result[key] = choices[rng.randi_range(0, choices.size() - 1)]
	return result

var profile := normalize({})

func display(data: Dictionary) -> void:
	profile = normalize(data)
	queue_redraw()

func _draw() -> void:
	paint(self, size * 0.5, minf(size.x, size.y) * 0.5, profile)

static func _poly(canvas: Control, color: Color, points: Array) -> void:
	var vertices := PackedVector2Array()
	for i in range(0, points.size(), 2):
		vertices.append(Vector2(points[i], points[i+1]))
	canvas.draw_colored_polygon(vertices, color)

## Both the editor and equipment badge use the same 200-unit canvas.
static func paint(c: Control, center: Vector2, radius: float, data: Dictionary) -> void:
	var p := normalize(data)
	var skin := Color(COLORS[p.Skin])
	var hair := Color(COLORS[p.Hair])
	var eye := Color(COLORS[p.Eyes])
	var cloth := Color(COLORS[p.Mantle])
	var brass := Color("dbab63")
	var ink := Color("161722")
	var jaw: int = {"Soft":30, "Angular":24, "Square":36}[p.Face]
	var chin := 19 if p.Face == "Square" else 10
	c.draw_set_transform(center, 0, Vector2.ONE * radius / 100.0)
	c.draw_rect(Rect2(-100,-100,200,200), Color("101923"))
	for i in 10:
		c.draw_circle(Vector2(0,-9), 85-i*6, cloth.darkened(0.68-i*0.05))
	for r in [78,84]:
		c.draw_arc(Vector2(0,-9), r, 0, TAU, 96, brass, 1.4, true)
	for i in 32:
		var v := Vector2.RIGHT.rotated(i*TAU/32)
		c.draw_line(Vector2(0,-9)+v*78, Vector2(0,-9)+v*84, brass, 1.5)
	if p.Style == "Bob":
		_poly(c,hair.darkened(0.45),[-54,41,-49,-46,45,-46,56,41])
	if p.Style == "Hood":
		_poly(c,cloth,[-74,63,-58,-47,-32,-78,0,-91,42,-70,61,-34,75,66])
		_poly(c,ink,[-60,56,-48,-37,0,-72,46,-39,60,56])
	_poly(c,skin.darkened(0.36),[-22,14,22,14,26,66,0,85,-26,66])
	_poly(c,skin,[-41,-29,-29,-54,0,-64,33,-49,41,-26,36,9,jaw,26,chin,41,-chin,41,-jaw,26,-37,8])
	_poly(c,skin.darkened(0.19),[0,-64,33,-49,41,-26,36,9,jaw,26,chin,41,0,41,0,9,7,6,0,-12])
	_poly(c,skin.darkened(0.42),[-7,6,7,6,0,10])
	_poly(c,ink,[-12,21,11,20,3,24,-5,24])
	for s in [-1,1]:
		_poly(c,ink,[s*7,-15,s*30,-20,s*33,-16,s*9,-10])
		_poly(c,ink,[s*8,-5,s*30,-10,s*24,0,s*13,0])
		c.draw_circle(Vector2(s*19,-5),4,eye)
		_poly(c,cloth,[0,100,s*100,100,s*95,69,s*53,44,s*57,21,s*27,37,0,78])
		_poly(c,cloth.darkened(0.5),[0,100,s*54,43,s*57,21,0,78])
		c.draw_line(Vector2(0,81),Vector2(s*56,25),brass,2,true)
		c.draw_circle(Vector2(s*64,68),5,brass)
		c.draw_circle(Vector2(s*64,68),3,ink)
	match p.Style:
		"Sweep":
			_poly(c,hair,[-43,1,-54,-39,-39,-66,-47,-75,7,-72,40,-83,32,-69,56,-48,38,-5,24,-44,-22,-21,-13,-37,-36,-21])
			_poly(c,hair.lightened(0.21),[-46,-41,-35,-62,24,-68,-21,-54])
		"Bob":
			_poly(c,hair,[-52,39,-50,-48,-28,-69,5,-76,36,-64,50,-44,52,37,36,14,31,-31,12,-31,8,-46,5,-30,-32,-30,-36,14])
			_poly(c,hair.lightened(0.2),[-45,-42,-29,-62,3,-69,-24,-54])
		"Crest":
			_poly(c,hair,[-19,-39,-27,-75,-9,-67,9,-94,16,-70,32,-72,19,-40,0,-27])
			_poly(c,hair.lightened(0.25),[-10,-47,7,-84,0,-45])
		"Hood":
			_poly(c,cloth,[-55,-29,-26,-76,0,-88,37,-69,55,-25,0,-48])
			for s in [-1,1]:
				c.draw_line(Vector2(0,-48),Vector2(s*54,-26),brass,3,true)
		"Shaved":
			_poly(c,hair.lerp(skin,0.5),[-41,-29,-29,-54,0,-64,33,-49,41,-26,26,-40,-26,-41])
	match p.Detail:
		"Scar":
			c.draw_line(Vector2(29,-28),Vector2(11,15),Color("f9c5a0"),2,true)
		"Goggles":
			c.draw_line(Vector2(-38,-6),Vector2(38,-6),ink,7)
			for s in [-1,1]:
				var pos := Vector2(s*20,-6)
				c.draw_circle(pos,15,brass)
				c.draw_circle(pos,12,ink)
				c.draw_circle(pos,9,eye.darkened(0.45))
				c.draw_circle(pos+Vector2(-3,-3),3,eye)
		"Beard":
			_poly(c,hair,[-37,2,-17,19,0,12,17,19,36,2,30,32,0,52,-30,32])
			_poly(c,ink,[-11,23,11,23,0,27])
		"Veil":
			_poly(c,cloth.darkened(0.35),[-37,3,0,-2,37,3,29,31,0,50,-29,31])
			_poly(c,cloth,[-37,3,0,-2,37,3,0,14])
	_poly(c,brass,[0,66,12,81,0,96,-12,81])
	_poly(c,eye,[0,73,6,81,0,89,-6,81])
	c.draw_rect(Rect2(-99,-99,198,198),brass,false,2)
	c.draw_set_transform(Vector2.ZERO)
