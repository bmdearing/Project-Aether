# Crafting Overhaul — Phase A report (removal and wipe)

Commit `16c5840` on master, 2026-12-16.

## Removed

- **Rev3 crafting:** the Siphon (station, screen, `CraftingResolver` and its helpers), residue pools and the residue bar shader, foresight, and Vestige/killed-boss tracking.
- **Gear modifier rolling:**
  - `ItemRoller.AFFIX_POOL` and `GearModifierPool`
  - the weapon affix library: `data/affixes/weapons/`, 106 files
  - the affix half of `ItemRoller`
- **Jewels and gems:** the items, `JewelRoller`, the gem grid in the stash Currency tab, `SocketOverlay`, and the gem and jewel badges on cards.
- **Item Quantity and Magic Find:**
  - Figments, enemy affixes and the Watcher's deals now pay Item Rarity instead.
  - Item Rarity itself stays.
- **Old storage systems:**
  - the tetris grid and `FootprintTable`
  - the F6 debug inventory and stash
  - `data/inventory/` and `data/consumables/`
  - `AmmoInventory` (ammo was already unlimited)
- **All save migration code:** legacy paths, stat renames, refunds, merges and the old-item converters.
- **Tests:**
  - deleted `tests/jewels/`, `tests/mod_pool/` and `test_siphon`
  - deleted the balance probes `probe_pinnacle` and `probe_archetypes`, which were built on the modifier pools

## Added or changed

- **New code:**
  - `systems/inventory/SlotInventory.gd` (renamed from GridInventory): one item per slot. `unlimited` tabs grow a row at a time.
  - `systems/crafting/ModRoller.gd`: shared modifier rolling for Lenses and Slates.
  - `systems/crafting/LensModifierPool.gd`: the old jewel pool, kept for Lenses only.
  - `data/items/stat_text.gd` (`StatText`): stat wording that used to live in the gear modifier pool.
- **Saves:**
  - `SaveManager.SAVE_VERSION` is 3. Old slots show "Old save (can't be loaded)".
  - The main menu offers **Start Fresh**, which deletes the old saves and old stash. Nothing is deleted without that click.
- **Stone of Vharos:**
  - The Shard of Tharsis is renamed in text only; its id is still `shard_of_tharsis`.
  - Results are No Change 50% or Resocket 50%.
  - Corrupted items can only be Tempered.
- **Gear drops:** every drop is a Common bare base with no modifiers. Uniques, Mythics and Monster Infrequents are unchanged.
- **Wiki:**
  - The Modifiers page lists only Lenses and Slates.
  - The Corruption page shows the two Stone results.
- **Bug fix:** a 10-day-old parse error in `LordOfTheElements.gd` (a wrong `begin_attack_telegraph` signature) is fixed.
- **Docs:** DEVELOPMENT.md and README updated.

## Tests

- **Parse check:** every `.gd` in the project parses (a temporary runner, since deleted).
- **Boot:** the main menu boots headless, and the real save files were not touched.
- **Figment:** a generated map loads and runs (`test_enemy_rarity`).
- **Saves:** `test_v476` passes 29/0. It now checks that an old save is refused, isn't loaded, is labelled in the slot list, and is deleted only by Start Fresh.
- **Inventory and stash:** pickup, move, equip and drop all pass:
  - `test_inventory` 38/0
  - `test_inventory_game` 34/0
- **Other suites pass:**
  - test_shard, test_items, test_gear_stats, test_loot, test_uniques, test_lens
  - test_1203, test_v1206, test_v460, test_perks, test_v472, test_minions
  - test_v451, test_1120, test_currency_shop, test_dual_wield, test_ranged_stances, test_skill_web
- **Failing, and already failing before this work:**
  - `test_wiki`: the Monsters page lists 10 Ascendant spells; the test expects 13.
  - `test_verticality`: the desert_dunes secret outcrop is missing, and the player doesn't mantle the step in desert_badlands or city_downtown.

## Defaults and placeholders

- Inventory is 14×5 slots. Stash tabs start at 12×12 and grow without limit.
- Ranged reserve ammo is 9999.
- Stone of Vharos odds are 50/50.
- Lens drop chance is 2.5%.
- Watcher deals:
  - Avarice: +40% Item Rarity
  - Tithe: −25% Item Rarity
  - Mercy: −30% Item Rarity
- The Gemcutter strongbox gives currency only.
- The Debt of Vharos has 65–95% Item Rarity.

## Conflicts and leftovers

- **Uniques that are effectively dead:**
  - Corrupted-only uniques can't be obtained. The wiki says "Nothing, for now".
  - Blade of Runes' jewel effect does nothing.
- **Corruption** is much weaker with only two results.
- **Figments:**
  - Figment crafting is gone until Phase F.
  - Figment modifiers pay only Pack Size and Item Rarity.
- **Vestige boss perks** can't be obtained.
