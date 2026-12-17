extends RefCounted
class_name EnemyLoadout
## The gear an enemy carries (overhaul Phase E): items crafted from
## random styles and the materials available at its item level. Better
## enemies (quality steps) and Item Rarity lean toward higher-value
## materials and better Trophies, so the gear's rarity rises with both. A carried item is what
## the enemy drops.

## quality: Constants.ENEMY_GEAR_QUALITY steps; definition gives the Trophies.
static func generate(definition: EnemyDefinition, item_level: int, quality: int, second_chance: float, rarity_mult: float, rng: RandomNumberGenerator) -> Array[Item]:
	var result: Array[Item] = []
	var count := 1
	var extra := second_chance * maxf(rarity_mult, 1.0)
	while rng.randf() < extra:
		count += 1
		extra *= Constants.ENEMY_GEAR_EXTRA_DECAY
	for i in count:
		var item := build(random_style(item_level, rng), definition, item_level, lean_for(quality, rarity_mult), rarity_mult + Constants.ENEMY_GEAR_QUALITY_BIAS * quality, rng)
		if item:
			result.append(item)
	return result

static func random_style(level: int, rng: RandomNumberGenerator, fits: Callable = Callable()) -> StyleDef:
	var pool: Array[StyleDef] = []
	for id in StyleCatalog.IDS:
		var def := StyleCatalog.get_def(id)
		if def and def.min_level <= level and (not fits.is_valid() or fits.call(def)):
			pool.append(def)
	return pool[rng.randi() % pool.size()] if not pool.is_empty() else null

static func lean_for(quality: int, rarity_mult: float) -> float:
	return maxf(Constants.ENEMY_GEAR_QUALITY_BIAS * quality + Constants.ENEMY_GEAR_RARITY_BIAS * (rarity_mult - 1.0), 0.0)

## lean: tilt toward higher-value materials (lean_for()); trophy_rarity: the
## Item Rarity the Trophy grade rolls with.
static func build(style: StyleDef, definition: EnemyDefinition, level: int, lean: float, trophy_rarity: float, rng: RandomNumberGenerator) -> Item:
	if style == null:
		return null
	var plan := CraftPlan.make(style, level)
	var trophies: Array[StringName] = definition.trophies if definition else ([] as Array[StringName])
	for slot in style.material_slots():
		var allowed: Array = slot["allowed_categories"]
		var key := &""
		if allowed.has(&"trophy") and not trophies.is_empty() and rng.randf() < Constants.ENEMY_GEAR_TROPHY_CHANCE:
			key = MaterialCatalog.stack_key(trophies[rng.randi() % trophies.size()], Trophies.roll_grade(level, rng, trophy_rarity), Trophies.source_id(definition))
		else:
			key = pick_material(allowed, level, lean, rng, slot["role"], style)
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

static func material_level(def: MaterialDef) -> int:
	return floori(def.rarity_value * Constants.MATERIAL_LEVEL_PER_VALUE)

## A non-Trophy material of an allowed category carried at this level (the
## cheapest ones when none are), weighted toward higher values by lean.
## With a style, the role is checked through its slot (jewellery's band etc.).
static func pick_material(allowed: Array, level: int, lean: float, rng: RandomNumberGenerator, role: StringName = &"", style: StyleDef = null) -> StringName:
	var pool: Array[MaterialDef] = []
	var fallback: Array[MaterialDef] = []
	for def in MaterialCatalog.all():
		if def.is_trophy() or not allowed.has(def.category_key()) or (role != &"" and not (style.allows(role, def) if style else def.fits_part(role))):
			continue
		if material_level(def) <= level:
			pool.append(def)
		if fallback.is_empty() or def.rarity_value < fallback[0].rarity_value:
			fallback = [def]
		elif is_equal_approx(def.rarity_value, fallback[0].rarity_value):
			fallback.append(def)
	if pool.is_empty():
		pool = fallback
	if pool.is_empty():
		return &""
	var weights: Array[float] = []
	var total := 0.0
	for def in pool:
		var w := 1.0 + lean * Constants.ENEMY_GEAR_VALUE_LEAN * def.rarity_value / Constants.RARITY_SCORE_MAX
		weights.append(w)
		total += w
	var r := rng.randf() * total
	for i in pool.size():
		r -= weights[i]
		if r <= 0.0:
			return pool[i].id
	return pool[-1].id
