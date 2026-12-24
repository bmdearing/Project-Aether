class_name WorldMapTip
extends PanelContainer
## The card at the top of the World Map: that clicking travels there, until you
## have done it once, and which region suits your level.

var world: CampaignWorld
var _how: VBoxContainer
var _where: Label

func _init(world_node: CampaignWorld) -> void:
	world = world_node
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", TerminalStyle.box(Color(TerminalStyle.VEIL, 0.88), TerminalStyle.BRASS_DIM, 1, 1, 14.0))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_how = VBoxContainer.new()
	_how.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_how)
	var title := _line(_how, 24, AetherStyle.GOLD_BRIGHT)
	title.text = "Click any land on the map to travel there"
	var more := _line(_how, 17, TerminalStyle.TEXT)
	more.text = "It is free and instant, so go and see the world: towns, ruins, dragons, whatever catches your eye."
	_where = _line(box, 17, TerminalStyle.AMBER)

func _line(parent: Control, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func refresh() -> void:
	_how.visible = not GameState.world_discovered.has(WorldGuide.TRAVELLED)
	var r := world.guide.region_for(GameState.player_level)
	_where.visible = not r.is_empty()
	if _where.visible:
		_where.text = "Best for level %d:  %s  (Area Level %d)   ·   V shows every region's level" % [GameState.player_level, r.name, WorldRegions.level_of(r)]
	reset_size()
