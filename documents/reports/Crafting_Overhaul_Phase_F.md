# Crafting Overhaul — Phase F report (Figment crafting)

Commit **4198b46** on master (pushed). This covers brief Phase F.

## What's in

- **Dust of Dreams** (`dust_of_dreams`, a new crafting consumable).
  - Rerolls every mod on a Tier Figment, like a chaos orb. The new set is rolled the same way a fresh drop of that Tier would be: the Tier's mod count (plus the Figment Tree's extra mod) and mods from the pools open at that Tier.
  - The Tier stays. Pack Size, Item Rarity and difficulty all follow the new mods.
  - Rarity plays no part. The Figment's colour is still worked out from its mods afterwards, as before.
  - Use it like Tempering or the Stone: pick it up and click a Figment, in the inventory or from the stash's Currency tab.
  - Refused on gear, on Depth (levelling) Figments and on Hellscapes.
- **Hellscapes.** The Stone of Vharos on a Tier Figment always makes a Hellscape; there's no 50/50 roll.
  - Monster Life ×1.5 and damage ×1.5.
  - Monster movement, attack and cast speed ×1.2.
  - +100% Item Rarity on every kill in the map (`HELLSCAPE_RARITY_BONUS`). For scale, a Figment's own mods add up to roughly +40% at most.
  - The Figment is corrupted and renamed "Hellscape …", and its card shows the multipliers. Dust, empowering and a second Stone are all refused afterwards.
  - It saves with the item (`is_hellscape`).
  - The multipliers stack on top of the map's own mods and any Watcher deal, through `FigmentItem.monster_life_mult()`, `monster_damage_mult()` and `monster_speed_mult()`.
- **Where Dust comes from:** it drops like the other crafting items (weight 12 of 112, about 11% of crafting-item drops), and the Currency Shop sells it. *Corrected after Phase F: the drop roll assumed the weights summed to 100, so Dust couldn't drop until the fix in the Phase G commit.*

## Placeholders set (Constants)

| Constant | Value |
|---|---|
| `HELLSCAPE_LIFE_MULT` | 1.5 (brief) |
| `HELLSCAPE_DAMAGE_MULT` | 1.5 (brief) |
| `HELLSCAPE_SPEED_MULT` | 1.2 (brief), on movement, attack and cast speed |
| `HELLSCAPE_RARITY_BONUS` | +100% Item Rarity |
| `CRAFTING_CONSUMABLE_WEIGHTS` | `dust_of_dreams` 12 (of 112 total) |

## Judgment calls (please rule)

1. **"No rarity."** I read this as: Dust ignores rarity. It works on any Tier Figment, and the result isn't graded. Figments still show Uncommon or Rare colours worked out from their mods, which is how it already worked. If you meant Figments should have no rarity at all (one neutral colour), that's a small follow-up.
2. **Depth (levelling) Figments take neither Dust nor the Stone.** They hold 0–1 mods and drive the levelling path, so rerolling them or making a Hellscape of one didn't seem intended.
3. **Dust's drop source** (corrected after Phase F): Dust drops from enemies as a crafting item, through `Constants.roll_currency_drop()`. I first reported that nothing drops it; that was wrong. A roll bug kept it from ever coming up, and that's fixed in the Phase G commit.
4. **The Stone on a Figment is a sure thing.** The brief says it "makes a Hellscape", so there's no No Change outcome as there is on gear.
5. **Speed ×1.2** covers movement, attack and cast speed. It doesn't touch projectile speed or telegraph minimums.
6. **Hellscape rarity is +100% Item Rarity,** added to the player's own Item Rarity, the same way Figment mods add theirs. The brief says "much higher".

## Conflicts found

- **No Phase F behaviour conflict.**
- **From Phase E, noticed now: two extraction paths.** The older Orb of Extraction (the `extraction` consumable) still moves an infrequent's first perk into an Infrequent Orb, which can then give that perk to another item. The Phase E Extractor station now does a whole-package move. Both work, and they don't interfere, but it's two ways to do one job, and the Orb path is the "Vestige" route that step-0 default 7 left alone. Do you want the Orb of Extraction retired in favour of the station?

## Files

**Created**

- `tests/crafting/test_figment_craft.gd`, `.tscn` and `.uid`

**Modified**

- `autoloads/Constants.gd`: the `HELLSCAPE_*` constants; `dust_of_dreams` in the consumable ids and weights
- `data/figments/figment_item.gd`: `is_hellscape`, `monster_*_mult()`, the rarity bonus in `recompute_rewards`
- `data/items/item_serializer.gd`: saves `is_hellscape`
- `entities/enemies/base/Enemy.gd`: life, damage and speed read the Figment's multipliers
- `systems/crafting/CraftingSystem.gd`: `dust_figment` and `make_hellscape`; empowering is refused on a Hellscape
- `ui/inventory/InventoryScreen.gd`, `ui/stash/StashScreen.gd`: Dust and the Stone can target Figments
- `ui/item_card/ItemCard.gd`: the Hellscape line
- `ui/stash/CurrencyTabView.gd`: Dust in the crafting row
- `ui/icons/IconArt.gd`: the Dust icon
- `data/crafting/currency_text.tres`: the Dust name and description, and the Stone's Figment text
- `DEVELOPMENT.md`

**Removed:** nothing.

## Tests

- **New `test_figment_craft`: 18 checks, 0 failures.**
  - **Dust:** 20 uses on a Tier 12 Figment changed the mods every time. It keeps the Tier, stays within the Tier's mod count, only rolls mods open at that Tier, and recomputes the rewards. It's refused on a Depth Figment, on gear and on a Hellscape.
  - **Hellscape:**
    - the Stone makes one: corrupted, +100% Item Rarity on the Figment, Life and damage ×1.5;
    - with it as the active map, an enemy moves and casts 1.2× faster and deals 1.5× damage;
    - the kill-time Item Rarity rises by exactly the bonus, and over 2,000 paired rolls the Hellscape's drops land on a higher rarity more often;
    - it's refused for Dust, a second Stone and empowering;
    - Depth Figments can't become one;
    - it survives a save.
- **Existing suites, all passing:** test_v472 (Figments), test_currency_shop, test_items, test_inventory, test_v1206, test_v460, test_loot, test_enemy_rarity.
- **Not checked on screen:** using Dust or the Stone on a Figment in the game, and the Hellscape card line.
