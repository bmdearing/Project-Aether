extends RefCounted
class_name EnemyLoadout
## The gear an enemy uses: the pieces of its MonsterArmoury kit, each crafted
## from item parts (its style's material slots) in its faction's materials at
## its item level. Better enemies (quality steps) and Item Rarity wear more of
## the optional pieces, lean toward higher-value materials and better
## Trophies, and sometimes carry spares from the kit. What it uses is what it
## drops; an enemy with no kit uses and drops no gear.

## quality: Constants.ENEMY_GEAR_QUALITY steps; definition gives the kit,
## faction materials and Trophies. second_chance (by enemy rarity) scales
## the spare chance. The result is in drop order (weighted by slot).
static func generate(definition: EnemyDefinition, item_level: int, quality: int, second_chance: float, rarity_mult: float, rng: RandomNumberGenerator) -> Array[Item]:
	var result: Array[Item] = []
	var kit := MonsterArmoury.kit_for(definition)
	if kit.is_empty():
		return result
	var lean := lean_for(quality, rarity_mult)
	var trophy_rarity := rarity_mult + Constants.ENEMY_GEAR_QUALITY_BIAS * quality
	var lift := 1.0 + MonsterArmoury.OPTIONAL_LIFT * (quality + maxf(rarity_mult - 1.0, 0.0))
	for piece: Dictionary in kit:
		var chance := float(piece.get("chance", 1.0))
		if chance < 1.0 and rng.randf() >= chance * lift:
			continue
		var item := build_piece(piece, definition, item_level, lean, trophy_rarity, rng)
		if item:
			result.append(item)
	var spare := second_chance * MonsterArmoury.SPARE_SCALE * maxf(rarity_mult, 1.0)
	while rng.randf() < spare:
		var item := build_piece(kit[rng.randi() % kit.size()], definition, item_level, lean, trophy_rarity, rng)
		if item:
			result.append(item)
		spare *= Constants.ENEMY_GEAR_EXTRA_DECAY
	return drop_order(result, rng)

## One kit piece as a crafted item: a base line of its type that this level
## has unlocked, its style's material slots filled from the faction palette.
## Null when the piece's data is unusable (MonsterArmoury.validate says why).
static func build_piece(piece: Dictionary, definition: EnemyDefinition, level: int, lean: float, trophy_rarity: float, rng: RandomNumberGenerator) -> Item:
	var bases: Array = piece["base"] if piece["base"] is Array else [piece["base"]]
	if bases.is_empty():
		return null
	var kind := String(bases[rng.randi() % bases.size()])
	var style: StyleDef
	if ItemRoller.RECIPE_BASE.has(StringName(kind)):
		style = StyleCatalog.roll_weapon(StringName(kind), level, rng)
	else:
		var line := pick_line(MonsterArmoury.lines_for(kind), level, rng)
		if line == "":
			return null
		style = kit_style(MonsterArmoury.style_for(piece, line), line)
	var item := build(style, definition, level, lean, trophy_rarity, rng, MonsterArmoury.palette_for(definition))
	if item == null:
		return null
	if float(piece.get("weight", -1.0)) > 0.0:
		item.set_meta(&"drop_weight", float(piece["weight"]))
	return item

## A line this level has reached (random among them), else the earliest.
static func pick_line(lines: Array[String], level: int, rng: RandomNumberGenerator) -> String:
	var open: Array[String] = []
	var earliest := ""
	var earliest_level := 1 << 30
	for line in lines:
		var base := ItemRoller.base_for_line(line, level)
		if base == null:
			continue
		if base.item_level <= level:
			open.append(line)
		elif base.item_level < earliest_level:
			earliest_level = base.item_level
			earliest = line
	return open[rng.randi() % open.size()] if not open.is_empty() else earliest

static var _kit_styles: Dictionary = {}

## The style with its base swapped for the kit's line (same id and slots), so
## the crafted item is a helmet or greataxe but follows the style's parts.
static func kit_style(style: StyleDef, line: String) -> StyleDef:
	if style == null or style.item_kind == line:
		return style
	var key := "%s|%s" % [style.id, line]
	if not _kit_styles.has(key):
		var copy := style.duplicate() as StyleDef
		copy.item_kind = line
		_kit_styles[key] = copy
	return _kit_styles[key]

## Items in a weighted random order (MonsterArmoury.drop_weight), so taking
## from the front drops the weapon most often.
static func drop_order(items: Array[Item], rng: RandomNumberGenerator) -> Array[Item]:
	var left := items.duplicate()
	var result: Array[Item] = []
	while not left.is_empty():
		var total := 0.0
		for item: Item in left:
			total += MonsterArmoury.drop_weight(item)
		var r := rng.randf() * total
		var pick := left.size() - 1
		for i in left.size():
			r -= MonsterArmoury.drop_weight(left[i])
			if r <= 0.0:
				pick = i
				break
		result.append(left[pick])
		left.remove_at(pick)
	return result

## A kit piece that passes fits (Monster Infrequents), or null.
static func build_fitting_piece(definition: EnemyDefinition, level: int, rarity_mult: float, rng: RandomNumberGenerator, fits: Callable) -> Item:
	var kit := MonsterArmoury.kit_for(definition).duplicate()
	kit.shuffle()
	for piece: Dictionary in kit:
		var bases: Array = piece["base"] if piece["base"] is Array else [piece["base"]]
		var line := pick_line(MonsterArmoury.lines_for(String(bases[0])), level, rng)
		if line == "" or not fits.call(ItemRoller.base_for_line(line, level)):
			continue
		var recipes := ItemRoller.RECIPE_BASE.has(StringName(String(bases[0])))
		var made := {"base": bases[0]} if recipes else {"base": line, "style": MonsterArmoury.style_for(piece, line).id}
		var item := build_piece(made, definition, level, lean_for(0, rarity_mult), rarity_mult, rng)
		if item:
			return item
	return null

static func random_style(level: int, rng: RandomNumberGenerator, fits: Callable = Callable()) -> StyleDef:
	var pool: Array[StyleDef] = []
	for id in StyleCatalog.IDS:
		var def := StyleCatalog.get_def(id)
		if def and def.min_level <= level and (not fits.is_valid() or fits.call(def)):
			pool.append(def)
	if pool.is_empty():
		return null
	# A weapon type's recipes count as one style between them.
	var pick := pool[rng.randi() % pool.size()]
	while pick.weapon_group != &"" and rng.randf() >= pick.recipe_weight:
		pick = pool[rng.randi() % pool.size()]
	return pick

static func lean_for(quality: int, rarity_mult: float) -> float:
	return maxf(Constants.ENEMY_GEAR_QUALITY_BIAS * quality + Constants.ENEMY_GEAR_RARITY_BIAS * (rarity_mult - 1.0), 0.0)

## lean: tilt toward higher-value materials (lean_for()); trophy_rarity: the
## Item Rarity the Trophy grade rolls with; palette: MonsterArmoury.palette_for().
static func build(style: StyleDef, definition: EnemyDefinition, level: int, lean: float, trophy_rarity: float, rng: RandomNumberGenerator, palette: Dictionary = {}) -> Item:
	if style == null:
		return null
	var plan := CraftPlan.make(style, level)
	if GunParts.is_gun(style):
		plan.maker = GunParts.random_maker(rng)
	var trophies: Array[StringName] = definition.trophies if definition else ([] as Array[StringName])
	for slot in style.material_slots():
		var allowed: Array = slot["allowed_categories"]
		var key := &""
		if allowed.has(&"trophy") and not trophies.is_empty() and rng.randf() < Constants.ENEMY_GEAR_TROPHY_CHANCE:
			key = MaterialCatalog.stack_key(trophies[rng.randi() % trophies.size()], Trophies.roll_grade(level, rng, trophy_rarity), Trophies.source_id(definition))
		else:
			key = pick_material(allowed, level, lean, rng, slot["role"], style, palette)
		if key == &"":
			if bool(slot.get("optional", false)):
				continue
			return null
		plan.picks[slot["role"]] = key
	var gems: Array[StringName] = []
	for i in CraftResolver.socket_count(style, level):
		if rng.randf() < Constants.ENEMY_GEAR_GEM_CHANCE:
			gems.append(pick_material([&"gem"], level, lean, rng, CraftResolver.ENHANCEMENT))
	plan.gems = gems
	return CraftResolver.build_item(plan, rng)

## A palette whose cheapest fit is a rarer tier than the open pool's is kept
## only as often as that tier is weighted, so no faction wears Epic by default.
static func _keeps_palette(own: Array, pool: Array[MaterialDef], rng: RandomNumberGenerator) -> bool:
	var share := _lowest_tier_weight(own) / _lowest_tier_weight(pool)
	return share >= 1.0 or rng.randf() < share

static func _lowest_tier_weight(defs: Array) -> float:
	var lowest: float = Constants.RARITY_SCORE_MAX
	for def: MaterialDef in defs:
		lowest = minf(lowest, def.rarity_value)
	return Constants.MATERIAL_TIER_WEIGHT[RarityScore.tier_for(lowest)]

static func material_level(def: MaterialDef) -> int:
	return floori(def.rarity_value * Constants.MATERIAL_LEVEL_PER_VALUE)

## A non-Trophy material of an allowed category carried at this level (the
## cheapest ones when none are). Rarer tiers are scarcer (MATERIAL_TIER_WEIGHT);
## lean tilts back toward higher values.
## With a style, the role is checked through its slot (jewellery's band etc.).
## A palette {ids, stray} keeps to its ids where one fits, except at the stray
## chance, or when all it has there is rare (_keeps_palette): the open pool then.
static func pick_material(allowed: Array, level: int, lean: float, rng: RandomNumberGenerator, role: StringName = &"", style: StyleDef = null, palette: Dictionary = {}) -> StringName:
	var pool: Array[MaterialDef] = []
	var fallback: Array[MaterialDef] = []
	for def in MaterialCatalog.all():
		if def.is_trophy() or not def.drops() or not allowed.has(def.category_key()) or (role != &"" and not (style.allows(role, def) if style else def.fits_part(role))):
			continue
		if material_level(def) <= level:
			pool.append(def)
		if fallback.is_empty() or def.rarity_value < fallback[0].rarity_value:
			fallback = [def]
		elif is_equal_approx(def.rarity_value, fallback[0].rarity_value):
			fallback.append(def)
	if pool.is_empty():
		pool = fallback
	var ids: Array = palette.get("ids", [])
	if not ids.is_empty() and rng.randf() >= float(palette.get("stray", 0.0)):
		var own := pool.filter(func(d: MaterialDef) -> bool: return ids.has(d.id))
		if not own.is_empty() and _keeps_palette(own, pool, rng):
			pool.assign(own)
	if pool.is_empty():
		return &""
	var in_tier := {}
	for def in pool:
		var t := RarityScore.tier_for(def.rarity_value)
		in_tier[t] = int(in_tier.get(t, 0)) + 1
	var weights: Array[float] = []
	var total := 0.0
	for def in pool:
		var t := RarityScore.tier_for(def.rarity_value)
		var w: float = Constants.MATERIAL_TIER_WEIGHT[t] / int(in_tier[t])
		w *= 1.0 + lean * Constants.ENEMY_GEAR_VALUE_LEAN * def.rarity_value / Constants.RARITY_SCORE_MAX
		weights.append(w)
		total += w
	var r := rng.randf() * total
	for i in pool.size():
		r -= weights[i]
		if r <= 0.0:
			return pool[i].id
	return pool[-1].id
