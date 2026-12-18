# Consumables, barrels, drag-equip, controls, visceral gate (2026-12-18)

## Built
- **Potions**: Healing Draught (35% Life) and Aether Draught (40% Mana), 2.5 s flow, Q / Z. One of each flowing at a time; refused at full. HUD slots left of the Life orb with count, key and a flow sweep.
- **Oils** (right-click): Searing (Fire, 15% Ignite), Rime (Cold, 20% Chill), Galvanic (Lightning, 15% Shock), Bloodletter's (Piercing, 20% Bleed), Aether (Aetheric, 10% Aetherburn). Flat damage to attacks = 1.3x a ring's "Adds X to Y" at your level. 120 s, counting only in combat. One oil at a time.
- **Elixirs** (right-click), 1 hour of play each: Fortune +15% Item Rarity, Insight +8% XP, Wayfarer +5% Move Speed, Long Wick lantern burns 40% slower.
- **Sources**: per kill 7% potion, 1.2% oil, 0.4% elixir; bosses always drop one of each potion. Gear Shop: 20 of each potion, two random oils (x3), one elixir (x2). Prices in Copper, scaled with level: potions 4c, oils 14-18c, elixirs 30-40c base; sell for 1/4.
- **Barrels**: 3-6 clusters of 1-3 per generated map. One swing/shot/blast breaks one: 30% empty; otherwise 45% Copper, 40% potion, 8% oil, 2% elixir. Broken barrels stay broken on portal return.
- **Drag-and-drop equip**: grid -> doll slot (rings to the slot you drop on, one-handers onto Offhand dual-wield), doll -> grid cell, doll -> matching grid item swaps.
- **Controls tab** grouped: Movement, Combat, Spells, Consumables, World, Screens, Inventory, Fate Board.
- **Riposte/Backstab**: need the target within 1.5 m past its body and the crosshair on it (6 deg + body width). A broken enemy clipped by a wide swing now takes a normal hit. Backstab works with any attack into a rank-and-file back (was charged only). Red diamond on the crosshair when one is lined up.

## Fixed in passing
- Portal return multiplied ground gold piles by 10 (left over from the Copper rescale).

## Judgment calls to confirm
- Q / Z for potions (Q also drops items in the inventory, Z marks Trash there; menus block gameplay keys).
- All numbers above.
- Backstab on any attack from behind instead of charged only.
- Spells/AoE don't break barrels (only shots, blasts and swings). Barrels are procedural placeholders.
- No potion charges/flask system: potions are plain stacks.

## Tests
- `tests/consumables/test_consumables.tscn` (new, 16 checks), `tests/combat/test_visceral.tscn` (20, 3 new), `tests/portal`, `tests/inventory` x2: all pass.
