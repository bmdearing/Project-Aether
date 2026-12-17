# Crafting Overhaul — Phase B report (rarity)

2026-12-16, commit `3474434` on master.

## What was built

- **The ladder:** a new enum, `Constants.CraftedRarity`. It runs BASIC, GRAND, RARE, HEROIC, EPIC, ARCANA, CELESTIAL, DIVINE.
  - Gear below Unique carries `Item.crafted_rarity` and `Item.rarity_score`. Both are saved.
  - Uniques and Mythics stay on the old `ItemRarity` enum, off this ladder.
- **The score (`RarityScore`):**
  - `score(slots)` is Σ(share × slot value) / Σ(share) over the filled slots.
  - A slot's value is the average of its units, such as several main ingots.
  - Slots in the `gem` or `fuel` category are skipped.
- **Tier and multiplier (`RarityScore`):**
  - `tier_for(score)` reads the tier from `RARITY_BANDS`.
  - `multiplier(score)` is a smooth power curve with no steps at band edges.
  - `apply(item, score)` sets the item's tier and score.
- **Presentation:**
  - Each tier has a colour, used on the card, the drop beam, the inventory slot and the weapon plate.
  - Each tier has a beam size and a card frame.
  - The card badge names the tier (e.g. "CELESTIAL") instead of "ITEM".
- **Where it applies:** `Item.uses_crafted_rarity()` is true for equipment below Unique. Lenses, Infrequent Orbs and Figments keep their own rarity, and Monster Infrequents stay green.

## Files

- **Created:**
  - `systems/crafting/RarityScore.gd`
  - `data/items/rarity_text.gd` and `.tres` (tier names)
  - `tests/crafting/test_rarity.gd` and `.tscn`
  - `documents/reports/Crafting_Overhaul_Phase_A.md` and this file
- **Modified:**
  - `autoloads/Constants.gd`: the enum, colours, beams, frames, bands and curve
  - `data/items/item.gd`: the two fields, `uses_crafted_rarity()`, and `display_color()`
  - `data/items/item_serializer.gd`: saves the tier and score
  - `entities/pickups/loot_pickup/LootPickup.gd`: beam size by tier
  - `ui/item_card/ItemCard.gd`: tier badge and frame lines
  - `DEVELOPMENT.md`
- **Removed:** nothing.

## Tests

- **`test_rarity` (new): 35 checks, 0 failures.** It checks:
  - the hand-worked score: main 40/50 at 0.8, secondary 30 at 0.4, liner 10 at 0.2, trim 60 at 0.2, giving 62 / 1.6 = 38.75
  - that gem and fuel slots don't change the score
  - every band edge, and the value just under it
  - that the multiplier rises at every 0.5 score step, with no step larger than 0.05 and no jump at the Epic edge
  - that the tier and score survive a save
  - that Uniques and Lenses stay off the ladder
  - that the top four colours are far apart
  - that beams grow up the ladder, and that the card's frame and badge match the tier
- **Existing suites, all passing:**
  - test_items 18/0
  - test_loot 42/0
  - test_inventory_game 34/0
  - test_uniques 190/0
  - test_perks 19/0
- **Not checked by eye:** how the frames and beams look in game. That's Phase G's UI capture. I can grab a screenshot sooner if you want.

## Placeholders (all in `Constants`)

| Tier | Score from | Colour | Beam | Card border / inner lines |
|---|---|---|---|---|
| Basic | 0 | parchment white | thin | 2 / 1 |
| Grand | 12 | steel blue | thin | 2 / 1 |
| Rare | 25 | yellow | thin | 2 / 1 |
| Heroic | 38 | crimson | small | 3 / 1 |
| Epic | 50 | violet | small | 3 / 2 |
| Arcana | 62 | teal | medium | 3 / 2 |
| Celestial | 74 | ice white | medium | 4 / 3 |
| Divine | 87 | radiant gold | large | 4 / 4 |

- The score runs 0–100 (`RARITY_SCORE_MAX`). Material `rarity_value`s should use the same scale in Phase C.
- The multiplier is `1.0 + 2.0 × (score/100)^1.6`. That gives 1.0 at Basic, about 1.66 at the Epic edge (score 50) and 3.0 at a perfect 100.
- Beam sizes reuse the three existing LootBeam sizes (small, medium, large), so Heroic and Epic share one size, and so do Arcana and Celestial. Colour still tells them apart.

## Defaults and conflicts

- **`ItemRarity` stays as it is.**
  - It still has COMMON, UNCOMMON and RARE. Lenses use them; so do Monster Infrequents (Uncommon/Rare) and the unique drop roll.
  - On gear they no longer show; gear shows its crafted tier.
  - When Lenses move to the Slate rarity system (Phase E) and infrequents get their rarity from materials, the leftover values can go.
- **Nothing sets a tier yet.** Materials arrive in Phase C, so every gear drop is Basic for now.
- **Unique colour:** the Heroic colour is crimson rather than orange, so it isn't confused with Unique orange.
- **Monster Infrequent green** still overrides the tier colour. A Grand infrequent looks like any other infrequent until Phase E decides how they show.
- **Open questions:** none came up in this phase.
