# Crafting Overhaul — Phase G report (Presentation and docs)

Commits on master (pushed):

- **68c0def:** Dust of Dreams drop fix
- **3b8a519:** Phase G

This finishes phase 1 of the brief, A through G.

## What's in

### Dust of Dreams drops

- Your call: Dust drops as an item currency.
- **It already had a weight, but couldn't drop.** `Constants.roll_currency_drop()` rolled against a fixed 100, and the four weights now add up to 112, so Dust (the last entry) could never come up.
- The roll now uses the real total. Crafting-item drops split as follows:

  | Item | Share of crafting-item drops |
  |---|---|
  | Tempering | 71% |
  | Stone | 12% |
  | Dust | 11% |
  | Orb of Extraction | 6% |

- My Phase F report wrongly said nothing drops it. I've corrected that report.

### The crafting screen (`CraftView`)

Gear stations (Forge, Loom and the other craft benches) open a 1440×860 iron frame with three columns:

1. **Styles**
   - Your known styles at this station, each with the base it makes.
   - An item-level stepper, from the style's minimum level up to yours.
   - The profession's expertise bar.
2. **Blueprint**
   - One tile per slot (Main, Secondary, Liner, Trim), plus Damascus, Fuel and a tile per gem socket.
   - Each tile shows the material, its icon and "have / need", with the count in red when you're short.
   - Damascus adds a Folds stepper.
   - Clicking a tile opens a **picker** below it: every fitting material in your inventory and stash, highest value first. Materials you don't have enough of are greyed out, and optional slots get a "Leave empty" tile.
   - Picking a required material jumps to the next empty slot.
3. **Result**
   - A **rarity bar**: the eight tiers' bands in their colours, a marker at your score, and how far it is to the next tier.
   - The benefit multiplier.
   - A **live card of the exact item** the seeded roll will make.
   - The failure chance (it shifts from gold to red as it rises).
   - "On failure you lose …" with exact counts.
   - Any error, and Craft.

Processing, Salvage and the Extractor keep their compact lists in the smaller frame.

### Cards

- **Materials:** the category and stack size in the subtitle, then:
  - Trophies: their grade and which monster they came from;
  - rarity value, lean, affinity, damage type and fuel targets;
  - a "Benefits by role" section. Every role's benefits are still empty placeholders, so it says "None set yet (placeholder data)".
- **Crafted items:** a line with the style and rarity score, and "Made from 8 Steel, 1 Hardened Leather, …". The crafted tier badge and the weapon damage range were already on the card.

### Wiki

- Four new tabs, all read live from the catalogs:
  - **Materials:** every material by category, with value, lean, affinity, damage type, fuel targets and catalyst.
  - **Styles:** each style's base, station, profession, slots, shares and ingot rule.
  - **Trophies:** grade values and drop odds, and which monsters drop each Trophy type.
  - **Stations:** descriptions, styles, processing recipes, the Master's upgrade and the Condenser.
- The tab row now wraps onto a second line, since 13 tabs don't fit on one.

### Docs

- `DEVELOPMENT.md` has a crafting-screen bullet.
- `PATCH_NOTES.md` has a 2026-12-17 entry for the whole overhaul. It opens with "Saves and items are wiped", then summarises phases A–G and the drop fix.

### UI capture

`tests/ui_capture/capture_ui.gd` has three new modes:

- `workshop`: the Forge mid-plan, with the material picker open;
- `workshop_card`: a crafted item card next to a material card and a Trophy card;
- `workshop_hub`: the workshop platform from above.

I took all three and checked them. The screenshots are attached separately.

## What the captures showed (and what I fixed)

- First capture: the picker tiles were too narrow, so "Have 50 · value 44" got cut off. I widened the tiles to 236 px, three per row.
- The material card repeated itself (category and affinity appeared in both the description and the value rows). Material cards now use only the structured rows.
- **What looks right now:** the three columns, the slot tiles with counts, the picker, hover cards, the rarity bar, the live preview with "Made from", the failure readout, and all ten hub stations in their ring with labels.
- **Still placeholder in look:** the stations are dark boxes with glowing tops and small floating labels. They work, but they aren't art.

## Judgment calls (please rule)

1. **The preview shows the real result.** The card on the right is the exact item a successful craft will make, because rolls are seeded from the plan. That makes "try plans until the preview looks good" free, which was already true of the Phase D seeding.
2. **Item level stops at your character level.** The brief doesn't say whether you can craft above your level.
3. **Every non-Trophy craft comes out Basic right now.** All 112 non-Trophy materials still have the flat placeholder value 6 from Phase C, so only Trophies move the rarity bar. This is the biggest thing that makes the screen feel flat in play. It needs your material value ladder; I didn't invent one, per Phase C's "don't invent an order".
4. **"Benefits by role" is empty everywhere** (placeholder data), so crafted items only carry their base stats. The full benefit list is out of scope in the brief.
5. **The style list shows the base names it makes,** for example "Plate → Padded Coat" at level 1. The base names come from existing base data, and some read oddly against the style name (Plate making a Padded Coat at low level).

## Conflicts found

- None in Phase G.
- **On hold, as you asked:** the Orb of Extraction still overlaps the Extractor. I'll come back to it at the end.

## Files

**Created**

- `ui/workshop/CraftView.gd`, `MaterialTile.gd`, `RarityBar.gd`
- `ui/wiki/CraftingWiki.gd`
- a `.uid` file for each

**Modified**

- `autoloads/Constants.gd`: the currency drop roll uses the real weight total (68c0def)
- `ui/workshop/WorkshopScreen.gd`: gear stations use CraftView in the big frame; the old form is removed
- `ui/item_card/ItemCard.gd`: material lines and crafted lines
- `ui/wiki/Wiki.gd`: four crafting tabs; the tab row wraps
- `tests/crafting/test_styles.gd`: drives the new screen; wiki and card checks
- `tests/ui_capture/capture_ui.gd`: the workshop modes
- `DEVELOPMENT.md`, `PATCH_NOTES.md`
- `documents/reports/Crafting_Overhaul_Phase_F.md`: the Dust drop correction

**Removed:** the old OptionButton craft form inside WorkshopScreen.

## Tests

- **test_styles: 75 checks, 0 failures.** I added 6 checks:
  - the Forge opens on a known style;
  - picking slots through the view previews the item and its rarity bar;
  - crafting through the view makes a Plate;
  - all four crafting wiki pages list entries;
  - a Trophy card shows its value, source and affinity;
  - a crafted item's card lists "Made from".
- **Passing:** test_drops, test_figment_craft, test_materials, test_items, test_inventory, test_currency_shop, test_lens.
- **test_wiki:** 68 checks, 1 failure. It's the Ascendant spell count on the Monsters page, which was already failing before the overhaul and is unrelated.
- **Hit along the way:**
  - A Python edit saved WorkshopScreen with a non-UTF-8 "·", so Godot refused to load the script and the test sat idle until I stopped it. I fixed the encoding and checked every changed file.
  - The test helper first missed the card's value rows, because they're drawn rows rather than Labels. The fix is in the test helper.
