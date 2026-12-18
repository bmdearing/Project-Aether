# Item Rescale Proposal

2026-12-18. You said modifiers feel weak. I checked how crafted gear gets its numbers and compared them with the old gear mod tables, because the monster curves were fitted to saves that wore the old gear.

## Why they're weak

Since Phase A, a crafted item's lines come only from its materials:

`line = material template × part share × material tier × rarity`

- **Part share:** 0.8 main, 0.4 secondary, 0.2 liner, 0.2 trim.
- **Material tier:** +10% per tier, so Divine is 1.7x Basic.
- **Rarity:** 1x to 3x. The curve has exponent 1.6, so a mid score gives only about 1.5x.
- **Item level adds nothing to the lines.** It only picks the base, so it only moves base Armour and weapon damage.

From the weakest craft to the best, a line can only grow about **5x** (1.7 × 3). A typical on-level craft (Rare-ish materials) sits around **1.9x** its Basic value.

The monsters grow a lot faster. Between Area Level 10 and 80, monster Life grows about **300x** and monster damage about **25x**.

## Old vs new, per line, at about item level 80

| Line | Old top tier | New, typical craft | New, Divine |
|---|---|---|---|
| Life (liner) | +80–100 (body 115–143) | about +11 | about +31 (plus 19% Life from the Epic+ extra line) |
| Armour (metal main) | +75–85, plus 28–34% increased (local) | about +46 | about +122 |
| Weapon damage (main) | 46–50% per elemental line, plus flat added damage | about 18% | about 49% |
| Resistance | 28–34% each, and several could roll | none (exotic materials only) | 15% |
| Attribute (trim) | +20–25 | about +4 | about +13 |

The old items also carried up to 6 of these lines. A crafted item has 4–8 lines, but most of them come from the small parts.

**What this means in play:**
- **Life:** the 2026-11-06 fit aimed for whites to hit for about 11% of Life. Those saves had roughly 400–500 Life from gear. Typical new gear gives about 30–60. I estimate endgame hits now take a much larger share of Life, possibly double. I haven't measured this; a probe on a crafted kit would confirm it.
- **Damage:** time to kill leans entirely on the weapon base, the Fate Board and skills now.

**Not a problem:**
- **Armour:** the player formula divides the hit by the monster's damage scale, so the Armour you need doesn't climb with level.
- **Evasion:** it uses fixed divisors, so it doesn't need to climb either.

For both, the line only has to be a sensible size. Life, damage, attributes and resistances are what fell behind.

## Recommended model

`line = template × part share × level curve(stat class, item level) × material quality × rarity`

1. **Level curve: item level sets how big a line is.**
   - Craft level is already capped at your character level, so this is naturally gated.
   - Each stat class gets its own curve, fitted to the old ilvl tier tables. The monster curves were tuned against those tables, so they're the best reference we have.
   - **Flat lines** (Life, Mana, Ward, Armour, Evasion, attributes): grow about 8–10x from level 1 to 80, like old T7 to T1.
   - **Percentage lines** (increased damage, crit, speed): grow about 3x.
   - **Resistances and Move Speed:** no growth, because caps bound them. Instead, raise the base so an on-level line is about 20%.
2. **Material quality: the tier becomes a ±25% band around what's normal for that level.**
   - Below-level materials give about 0.8x. On-level materials give 1.0x. Above-level materials give up to about 1.25x.
   - So "better material = better item" still holds, but a Basic ingot at level 80 doesn't make a level 10 item.
   - This needs a "normal tier per level" table. Monster loot already picks its tier from Area Level, so I'd reuse that.
3. **Rarity: keep 1x to 3x.**
   - Optionally flatten the exponent from 1.6 to about 1.2, so a mid craft gives about 1.8x rather than 1.5x.
4. **Part shares: lift the small parts** to about 1.0 / 0.6 / 0.4 / 0.4.
   - At 0.2, the liner and trim are near-noise: Salt's Life line is +5 on a Basic craft.

**Target:** an on-level Epic craft (rarity about 2x) roughly matches one old top-tier line per line. A Divine at level 80 lands about 1.5x above the old top tier. That's justified because the item has fewer lines and gear has no other mod source.

## Decisions for you

1. **What drives power:** item level (recommended), material tier alone (steepen tiers to about 1.35x each, so Divine is about 8x Basic), or both equally?
2. **Target strength:** should an on-level *Epic* craft match the old top tier (my pick), or should a typical *Rare* craft?
3. **Resistances:** keep them exotic-material-only, or give every armour part a small chance to carry one?
4. **Existing crafted items:** recompute them on load from the stored `craft_parts`, or leave them as they are? There are no saves to migrate past the Phase A wipe, so this only affects your own test characters.

## Once you pick

- Put the curves in one place: `Constants.ITEM_LEVEL_CURVES` per stat class, read in `CraftResolver._part`.
- Add a probe that crafts a typical kit every 10 levels and prints its Life, hit share and kill time against `AreaLevel` monsters. That gives us a number to tune against, not just a feel.
- Rerun `material_parts.py` with the new shares.
