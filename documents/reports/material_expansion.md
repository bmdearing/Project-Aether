# Material expansion: bringing back the orphaned stats

Drafted 2026-12-19. **Steps 1-4 were built the same day; step 5 (herbs) is still open.** Every number is a placeholder.

## What was built, and where it differs from the draft below

- **Trophies:** built as in the table, with these changes:
  - Wingspan's weapon line is `ward_percent_on_kill` 3. `local_additional_arrows` is a whole-number count, and once the share is applied (0.25-0.6) it rounds down to 0 arrows.
  - Hair's `ward_percent_on_ailment` is 2, not 4, because ailments are applied often.
  - Organ's weapon line is `mana_on_ailment` 6; its armour line is `hybrid_defense_life` 25.
  - Core's `ward_delay_reduction` is 0.5, because that stat is in seconds, not %.
- **Gems:** the lines are sight-only. Melee trim slots don't accept gems, and jewellery settings read `enhancement` first, so a gem's `trim` list only shows up in a gun sight. A sight's share is just 0.15, so the bases are higher: 40-50 for % lines, 15-20 for flat ones.
  - Per-element "increased ailment damage" for chill, shock, electrocute and pallid turned out to do nothing. Only bleed, ignite and aetherburn deal damage. Those keys stay retired, and the gems got working stats instead: ward on chill/pallid, mana on ignite/electrocute, shock duration, aetherburn damage and duration.
  - Jasper is unchanged.
  - The lines live in the generator (`GEM_TRIM` in `tools/crafting/material_parts.py`), so values got the usual growth by tier.
- **Fuels:** `CraftResolver._fuel_part` applies a fuel's `fuel` list at the fuel slot share x rarity, on weapons only. The six existing fuels got the table's lines, with "gain as extra" at 6, not 4.
- **New fuels:** all five were added. Like other base materials, they come from the generic fuel salvage pool by tier. Faction-specific sources ("Aetherials drop Aether Distillate") aren't wired.
- **Tests:** test_styles has new checks: fuel lines apply on weapons and skip armour, and a Trophy trim gives its line. test_materials expects 130 materials and 11 fuels. test_materials, test_styles, test_guns and test_drops pass.

## Starting point

- 130 materials grant only about 25 distinct stats, mostly flat Armour/Evasion/Ward and local weapon lines.
- About 100 stats still work in combat code, but nothing grants them any more (conversion, ailment strength, sustain, damage taken, and others).
- **29 existing materials carry no benefits at all**:
  - all 13 Trophies (blood, bone, brain, claws, core, hair, hide, horn, ichor, organ, scales, teeth, wingspan)
  - all 10 herbs
  - all 6 fuels

  Trophies already fit in every style's secondary/trim slot and every gun's grip slot.

So most of the gap can be closed **without new materials**. Give the empty ones the orphaned stats first, then add a few new materials only where gaps remain.

Values below are base values, like iron's main `local_increased_weapon_damage 18`. On an item each one is multiplied by its slot share (secondary 0.6, trim 0.4) and the rarity multiplier (1.0-3.0). A Trophy's rarity comes from its grade, so high-grade Trophies give the big rolls.

## Step 1: Trophies (no new materials)

Each Trophy gets one weapon line and one armour line, picked to match the affinity it already has. Roles are secondary, trim and grip, all with the same list.

| Trophy (affinity) | On weapons | On armour |
|---|---|---|
| Blood (-) | `life_on_hit` 8 | `life_regen_increased` 20 |
| Bone (minion) | `minion_attack_speed` 20 | `minion_duration` 25 |
| Brain (spell) | `esoteric_penetration` 8 | `curse_effect` 20 |
| Claws (speed) | `added_attack_damage` 6 | `reduced_physical_ailment_effect` 20 |
| Core (ward) | `ward_on_hit` 5 | `ward_delay_reduction` 15 |
| Hair (-) | `ward_percent_on_ailment` 4 | `evasion_to_spells` 10 |
| Hide (-) | `riposte_counter_damage` 20 | `reduced_physical_taken` 4 |
| Horn (riposte) | `riposte_crit_chance` 20 | `ward_on_parry` 15 |
| Ichor (ailment) | `control_ailment_effect` 15 | `ailment_threshold_increased` 20 |
| Organ (life) | `mana_on_ailment` 4 | `hybrid_defense_life` 10 |
| Scales (armour) | `elemental_penetration` 6 | `reduced_elemental_taken` 4 |
| Teeth (speed) | `ward_drain_on_hit` 3 | `retaliate_on_block` 15 |
| Wingspan (evasion) | `local_additional_arrows` 1 (bows/crossbows only) | `reduced_esoteric_taken` 4 |

This brings back about 26 stats. It also gives Trophies a real job: right now they only raise rarity.

## Step 2: Gems (no new materials)

The 15 gems only have an `enhancement` (jewellery) list. Their elemental affinities are the natural home for the per-element ailment lines. Give each typed gem a `sight` list, so guns pick up elemental identity from their sight, and a `trim` list for melee and casters:

| Gem (affinity) | Sight / trim line |
|---|---|
| Ruby (fire) | `increased_ailment_duration_ignite` 20 |
| Sapphire (cold) | `chill_effect` 15, `increased_ailment_damage_chill` 20 |
| Topaz (lightning) | `shock_effect` 15, `increased_ailment_duration_shock` 20 |
| Amphyere (aetheric) | `mana_on_ignite` 3 (as "on Aetherburn": see open calls) |
| Onyx (entropic) | `increased_ailment_duration_unraveling` 20, `unraveled_damage_reduction` 8 |
| Opal (pale) | `increased_ailment_damage_pallid` 20, `pallid_damage_taken` 8 |
| Zircon (explosive) | `increased_ailment_damage_electrocute` 20, `mana_on_electrocute` 3 |
| Bloodstone (piercing) | `increased_ailment_damage_shock` 20 |
| Jasper (kinetic) | `freeze_threshold_reduction` 10 |

The generic gems (diamond, godseye, emerald, iolite, moss agate, tourmaline) stay jewellery-only.

## Step 3: Fuels carry conversion (small code change)

Every style already has a fuel slot, and conversion fits "what you burn it in". But fuel benefits aren't applied today: the fuel share only boosts compatible materials, and fuel slots are skipped for rarity. This step needs `CraftResolver` to apply a fuel's own `fuel` role list, weapons only.

| Fuel | Weapon line |
|---|---|
| Coal | `gain_as_extra_kinetic` 4 |
| Coal coke | `phys_as_fire` 10 |
| Fluxed coal | `convert_phys_to_fire` 20 |
| Crude oil | `gain_as_extra_explosive` 5 |
| Refined naphtha | `phys_as_lightning` 10, `gain_as_extra_fire` 4 |
| Rime tar | `phys_as_cold` 10, `convert_phys_to_cold` 20 |

## Step 4: New materials, only for what is left

Five new materials, all fuels, all fitting the dieselpunk tone:

| New material | Rarity value | Weapon line | Source idea |
|---|---|---|---|
| Voltaic slurry | 30 | `convert_phys_to_lightning` 20, `gain_as_extra_lightning` 4 | Clockwork/construct drops, Steampunk City |
| Aether distillate | 50 | `convert_elemental_to_aetheric` 20, `gain_as_extra_aetheric` 4 | Aetherial drops |
| Grave pitch | 50 | `convert_elemental_to_entropic` 20, `gain_as_extra_entropic` 4 | Hollowed / undead areas |
| Pallid ether | 50 | `convert_elemental_to_pale` 20, `gain_as_extra_pale` 4 | Pale family maps |
| Frost cordite | 40 | `gain_as_extra_cold` 4, `gain_as_extra_piercing` 4, `phys_as_elemental` 8 | Snow/dungeon maps |

That covers every conversion and gain-as-extra key.

## Step 5: Herbs become elixir ingredients (later)

No style slot accepts herbs, and the shop sells consumables directly, so herbs have no use at all. They suit temporary defence, which `consumable_misc_bonus` already supports. This needs a brewing recipe, so it fits the Material Economy phase better than now.

| Herb | Elixir effect |
|---|---|
| Thornsorrel | `unaffected_bleed` |
| Dewbloom | `unaffected_ignite` |
| Kilaxes | `unaffected_chill` |
| Cucorel | `unaffected_shock` |
| Baveolote | `unaffected_electrocute` |
| Bitter lovage | `ailment_ignore_chance` 15 |
| Arcane sage | `damage_from_mana` 10 |
| Bloody heart | `stamina` 20 |
| Muddy rue / sour grass | `reduced_physical_ailment_effect` / `reduced_elemental_ailment_effect` 15 |

## Stays retired

- `skill_level_*`: too strong for a craft input. Better on Lenses or Master's-grade drops.
- `amulet_increased_*`: an old pool split that the generic `increased_<defence>` already covers.
- `stealth_effect`: wait for the sight-and-sound awareness system.
- `additional_curses`, `local_additional_spell_projectiles`: build-warping. Better as a Unique/Mythic redesign hook.
- `reduced_projectile_speed`, `armor_to_elemental`: unclear whether they're player-facing at all. Check before reviving.

## Open calls

1. Fuel benefits (step 3) are a small code change. OK to apply a fuel's own list to weapons?
2. Trophy lines on all three roles, or only trim, so Trophies don't crowd out leather and wood in secondary?
3. Aetheric has no "mana on Aetherburn" key. Add one, or give amphyere something else?
4. Herbs as elixir ingredients now, or with Material Economy?

Count: about 70 stats come back. Five materials are new; the rest of the work uses the 29 materials that do nothing today.
