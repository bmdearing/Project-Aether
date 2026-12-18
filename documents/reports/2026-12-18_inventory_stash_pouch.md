# Inventory, stash and materials pouch (2026-12-18, ce60fbd)

## What changed
- **Inventory**: 14x5 (70) -> 10x4 (40).
- **Stash**: general, Slate and Figment tabs are fixed at 12x8 (96), no longer growing. Currency and Materials stay unlimited.
- **Materials tab** sorts itself: name, then grade, by default. A "Sort by" picker above the tab also offers Grade and Category. Dragging inside it does nothing, because the tab always re-sorts.
- **Materials pouch**: holds crafting materials only. Pickups and craft results go there first, then the inventory. Crafts draw from it. It's shown under the inventory in the inventory, stash and vendor screens. Right-click a material to move it between the pouch and the inventory. Q drops from it. Dump to Stash empties it too.

| Grade | Slots | Gear Shop | Tannery recipe |
|---|---|---|---|
| Basic | 6 | starter | - |
| Grand | 8 | 60c | 4 Rugged Leather + 2 any Fabric |
| Rare | 12 | 150c | 8 Rugged Leather + 4 Fabric |
| Heroic | 16 | 350c | 6 Fine Leather + 6 Fabric |
| Epic | 20 | 750c | 12 Fine Leather + 10 Fabric |
| Arcana | 26 | 1,500c | 8 Pristine Leather + 12 Fabric + 2 any Gem |
| Celestial | 32 | 3,000c | 12 Pristine + 16 Fabric + 4 Gem |
| Divine | 40 | 6,000c | 16 Pristine + 20 Fabric + 6 Gem |

You can only go up one grade at a time, and the materials carry over. The pouch is 10 slots wide; slots past its size in the last row are shaded and shut.

## Old saves
An oversized inventory shrinks on load. Whatever doesn't fit goes to the pouch, then the stash. Grown stash tabs shrink to 12x8 and keep extra rows only if their items wouldn't fit. Nothing is deleted.

## Judgment calls (unconfirmed)
- The sizes: inventory 10x4 and stash tabs 12x8.
- Pouch prices and recipe costs.
- Arcana and up need Pristine Leather, which needs the Master's Tannery. Buying is the way around that.
- Monster loot (faction junk) stays out of the pouch, so it doesn't crowd out crafting materials.
- The pouch is an upgrade, not an item, so there's nothing to equip or lose.
- There's no way to buy more stash tabs yet.

## Checks
- `test_inventory`: 41/41.
- `test_inventory_game`: 34/34.
- `test_materials`: 77/77.
- I checked screenshots of the inventory, the stash Materials tab, the Gear Shop and the Tannery.
