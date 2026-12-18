# Rarity card effects, 100+ level hooks, no stat requirements, nameplate level colours (2026-12-18)

## Rarity card effects
- New `shaders/item_card_rarity.gdshader`, drawn over the item card's name-block wash for **Celestial** and **Divine** crafted gear and **Mythic** items (`ItemCard._set_rarity_fx()`).
- Motes are born at the top border, drift down slowly across the gradient, and fade out before the wash ends. The top edge glows faintly, so they seem to come out of it.
  - Celestial: cold white star points that twinkle on a four-point cross.
  - Divine: warm golden embers under faint light shafts that drift sideways.
  - Mythic: rose petals that turn and sway as they fall, with a slow diagonal sheen.
- Checked in a windowed capture of all three cards.

## Area Levels and Pinnacles past 100
Nothing goes above 100 yet. These are the hooks:
- `FigmentItem.AREA_LEVEL_MOD` (`"area_level"`): any Figment mod with this id adds its value to the Area Level (`FigmentItem.area_level_bonus()`). No mod in the pools rolls it yet.
- `Pinnacle.area_level`: the level of the current Pinnacle fight (default 90). A `BOSSES` entry may set `"level"`, and `Pinnacle.enter(tree, id, level_bonus)` adds to it for empowered versions. The arena resets it on exit.
- `AreaLevel.MAX_AREA_LEVEL` = 200: a safety ceiling. The monster Life, damage, XP and Gold curves keep compounding past 100.
- `AreaLevel.ITEM_LEVEL_CAP` = 100 with `AreaLevel.drop_level()`: drops from enemies and chests roll at item level 100 at most, so harder content doesn't outscale gear before its rewards are designed. Raise it when that happens.
- Coin per drop point stays flat past level 100 (the table ends at 100).

## Stat requirements removed
- `ItemRequirements` now gives only a character level (from item level). There are no Strength, Agility or Intellect gates, on the card, in the equip check or in the wiki.
- The old `Item.*_requirement` export fields are kept only so stored `.tres` files and saves still load.

## Nameplate level colours
- The level number on enemy plates (`EnemyHealthBar.level_color()`) is green when the enemy is 3+ levels below you, orange at 3+ above, red at 6+ above, and the usual gold otherwise. The name keeps its colour.
- The colour updates whenever the plate redraws, so a level-up mid-fight shows on the next redraw.

## Tests
- `tests/gear/test_gear_stats`: 82 checks, 0 failures (the requirements test now checks for a level requirement only).
- `tests/v475`: 39 checks, 0 failures (Pinnacles still Area Level 90).
- PauseMenu shows a parse error from another session's in-progress `MenuTabStrip.gd` work, not from this change.
