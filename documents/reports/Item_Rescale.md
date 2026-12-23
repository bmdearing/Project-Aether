# Item Rescale: material tier drives power

**Superseded 2026-12-23:** item level and tier now share power. See `documents/Item_Level_Design.md`.

2026-12-18. You picked material tier as what decides how big an item's lines are. Item level still only picks the base. This replaces the flat +10% per tier from `Item_Rescale_Proposal.md`.

## What changed

**1. Per-tier growth now depends on the kind of stat.** This is set in `tools/crafting/material_parts.py`, which regenerated all 90 materials.

| Stat class | Per tier | Divine vs Basic | Lines |
|---|---|---|---|
| Flat | x1.30 | 6.3x | Life, Mana, Armour, Evasion, Ward, Resilience, Life Regen |
| Attributes | x1.15 | 2.7x | Strength, Agility, Intellect |
| Percentages | x1.08 | 1.7x | damage, crit, speed, increased Life/Mana, Item Rarity, ailment chance |
| Capped | x1.0 | 1x | resistances, Move Speed |

Rarity (1–3x, from the same materials) still applies on top. So in practice:
- Flat lines grow about 7x from Area Level 10 to 80, and about 11x to 90.
- Percentage lines grow about 2.5x to 80, and about 3.7x to 90.

**2. Weapon damage templates are up 1.5x.**
- Metal: 12 → 18%
- Alloy: 15 → 22%
- Wood: 10 → 15% weapon damage and 10 → 15% spell damage
- Fabric: 8 → 12% spell damage

**3. Elemental resistance lines on exotic hides and cloth go from 8 to 10**, with no tier growth.

**4. Part shares are higher**, so the small parts matter:
- Main: 0.8 → 1.0
- Secondary: 0.4 → 0.6
- Liner and trim: 0.2 → 0.4
- Fuel is unchanged.
- Rings and amulets are unchanged; they have their own shares.

**5. Gems and jewellery:**
- Gem enhancement share: 0.2 → 0.5.
- The jewellery band multiplier goes from 1.5 + 0.15 per tier to **1.2 + 0.05 per tier**. Before this change, the band's tier doubled up with the material's own tier growth.

## What an on-level kit gives now

These come from `tests/balance/probe_crafted_kit`. Each slot takes the first allowed material at the monster-loot tier for that Area Level. There's no fuel and no gems.

| Area Level | Plate | Blade | Robe |
|---|---|---|---|
| 10 | 39 Armour, 12 Life, 4 Str | 19% damage, 5% crit | 31 Ward, 12 Life |
| 30 | 83 Armour, 27 Life, 7 Str | 28% damage, 7% crit | 68 Ward, 27 Life |
| 50 | 129 Armour, 42 Life, 10 Str | 36% damage, 10% crit | 101 Ward, 40 Life |
| 70–80 | 169 Armour, 88 Life, 11% Life, 23% Rarity | 47% damage, 16% crit | 237 Ward, 95 Life, 21% Esoteric res |
| 90 | 431 Armour, 139 Life, 22 Str, 15% Life, 24% Esoteric res | 69% damage, 41% crit, 22 Str | 342 Ward, 137 Life |

For comparison, the old top tier at about item level 80 was +80–100 Life (body armour 115–143), about 50% weapon damage per line, and +20–25 attributes. An on-level kit now roughly matches one old top-tier line per line. A Divine craft goes past it.

## Things the probe showed

- **Area Levels 70–80 have no on-level metal.** Mithril is the best metal at tier 5, so plate and blade mains stay on Mithril until Abyssium at tier 6. Arcana is the material ladder's gap, not a scaling problem. One Arcana metal would fix it.
- **The tier steps are lumpy:** Area Level 30 and 40 both land on tier 2. That's because `LOOT_TIER_PER_LEVEL` is 0.9 and the bands are 12–13 points wide.
- **Not measured yet:** real hit share and kill time with this gear. The probe only prints item lines. The next check is to build a character from a probe kit and run `probe_save_hits` or `mob_arena`.

## Your calls (all numbers are mine)

- The four growth rates, the 1.5x weapon damage templates and the new shares.
- Resistances stay on exotic materials and gems only. I didn't spread them to every armour part.
- Existing crafted items keep their old lines. Only new crafts use the new numbers.

## Tests

- **Styles:** 111/0. Hand-worked shares were updated, and the ruby setting check now reads the material's own value.
- **Materials:** passed.
- **Drops:** 51/0.
- **Rarity:** 35/0.
