# Monster Scaling Rebalance

2026-12-17, overnight. I checked every regular monster (54, not bosses or boss adds) against an on-level player at every Area Level, both on paper and in real fights, and fixed what I found. The level curves themselves are unchanged: `HEALTH_GROWTH` 1.085, `DAMAGE_GROWTH` 1.047 and the Tier ramp.

## What changed

### 1. Monster Armour now scales with Area Level (the main fix)

Monster Evasion already grew with level, but **Armour stayed flat**. A unit's Armour therefore meant very different things at different levels:
- A Warden Golem's 400 Armour stopped about half of a level-1 hit.
- Past about level 30 it stopped almost nothing, and every armoured unit played like an unarmoured one.

Armour now grows at the same rate as monster Life (`DamageCalculator.enemy_armour_at_level`). That's the rate an on-level player's hits are fitted to, so each unit stops the same share of an on-level hit at every level:
- **Most armoured units:** about 15-35%.
- **Golems:** about 40-47%.

The cost is that armoured units are now tougher from the mid-levels up than they were. Your 2026-11-06 fit used the Brigand, which has no Armour, so that fit still holds.

### 2. Melee units that never swung

Ten melee units chased to their stop distance (2.3 m by default) but only swing inside their attack range (2.0-2.2 m). They parked about 2.21 m away and **never attacked a player who stood still**. In real play they only hit you when you stepped in.

The ten units:
- **Orcs:** Blade Dancer, Runt
- **Unchartered:** Bandit
- **Aether-touched:** Bandit
- **Aetherial:** Shardling
- **Directorate:** Soldier
- **Maw:** Touched Soldier
- **Hollowed:** Shambler
- **Bosses:** Aurelia and the element orb also had the overlap, but bosses aren't changed.

The fix: a melee unit's stop distance is now capped at 0.85x its attack range (`Enemy.MELEE_STOP_SHARE`). Bosses are excluded.

### 3. Nine units brought inside their archetype's budget

Each regular unit is measured against a plain unit of its archetype (light, standard, heavy or elite) with no defences, using two numbers:
- **Effective Life:** Life plus Ward, with Armour, Evasion and any front guard counted at half weight. Each only stops part of a mixed build's damage.
- **Damage per second:** its hit over its real attack cycle (wind-up 0.75 s + strike 0.15 s + cooldown; ranged units 0.5 s wind-up + cooldown).

The budget rules:
- Each number may be at most **1.6x** the plain unit's.
- Their product ("power") must sit between **0.85x and 1.9x**.
- The Unchartered Peon is fodder and may sit below the floor.

| Unit | Life x | Damage x | Why |
|---|---|---|---|
| Directorate Duelist | 1.0 | 2.6 → **1.2** | A light unit whose hit beat a heavy's, every 0.9 s: power 4.0x |
| Legion Doom Guard | 1.3 → **0.9** | 2.3 → **1.75** | Power 3.6x, the toughest heavy and the hardest hitter at once |
| Unchartered Cutthroat | 0.9 | 1.4 → **1.2** | Damage per second 1.9x |
| Hollowed Abomination | 1.5 → **1.25** | 1.1 | Effective Life 1.9x |
| Legion Infernal | 1.4 → **1.3** | 1.25 | Effective Life 1.7x |
| Synod Aether Golem | 1.1 → **1.0** | 1.15 | Effective Life 1.8x, now that Armour scales |
| Synod Ember Golem | 1.2 → **1.1** | 1.1 | Effective Life 1.7x |
| Synod Warden Golem | 1.35 → **1.0** | 0.9 | Effective Life 2.2x (46% Armour plus 25% Ward) |
| Synod Gilded Sentinel | 1.3 → **0.85** | 1.15 | Effective Life 2.3x with its 60% front guard counted |

Every other regular unit was already inside the budget.

## Tests

### `tests/balance/test_mob_scaling` (2,556 checks, all pass)

- **Budget:** every regular unit is inside its budget.
- **Flat with level:** each unit's hits to kill against an on-level player stay within 10% from Area Level 1 to 89, and its Armour share and evade chance stay flat.
- **Curves:** Life and damage grow every level, the early damage softening works, and the Tier 21 ramp is applied.
- **Live stats:** every unit is spawned for real in Depths 1, 12 and 23 and Tiers 1 and 21. Its level, Life, Armour, Evasion and hit must match the curves.

### `tests/balance/probe_mob_scaling`

Prints every unit's numbers and the multipliers that would bring it inside the budget. Rerun it after adding or changing a monster.

## The mob arena (`tests/balance/mob_arena`)

The arena runs real fights. For each unit and level:
- **Pressure:** the unit's own AI chases and attacks a player standing in the Hub for 12 s after its first hit. The player's pool is effectively endless, so the player never dies.
- **Kill:** the player answers with the reference hit, the one a plain standard unit takes 4 of, every second.

It flags units that never hit the player, take over 15 s to land a first hit, deal DPS outside 0.3-2x the model, or die outside 0.5-2x the paper kill time. It writes `documents/reports/mob_arena/arena_<time>.md`.

```
Godot --headless --path . res://tests/balance/mob_arena.tscn --quit-after 900000000 -- levels=1,31,61,89 mobs=id,id repeats=1 speed=2
```

All arguments are optional; the defaults are every unit at Area Levels 1, 31, 61 and 89 (89 runs as Tier 21). The full run takes about an hour.

### Tonight's results (216 fights, plus reruns after fixes)

| Area Level | First hit | Real DPS over model | Kill time over paper |
|---|---|---|---|
| 1 | within 2.9 s | median 1.03, range 0.83-1.28 | median 1.03 |
| 31 | within 2.9 s | median 1.04, range 0.82-1.24 | median 1.04 |
| 61 | within 2.9 s | median 1.03, range 0.84-1.39 | median 1.04 |
| 89 (Tier 21) | within 2.9 s | median 1.05, range 0.91-1.28 | median 1.03 |

**Every unit engages and lands its hits, and both its damage and its time to kill track the model at every level, so the game scales properly.**

The real DPS sits a little above the model because enemy crits and lunges add damage. The highest units (Adjudicator 1.39, Justicar 1.28) have extra abilities on top of their basic attack.

At Tier 21, heavies and elites take a long time to kill against the reference player, because Tier 21 multiplies Life by 7.4. The rerun gave each unit twice its paper time:
- **Heavies:** 71-137 s.
- **Most elites:** 173-315 s.
- **Gilded Sentinel:** 785 s from the front, against 527 s on paper.

Every one died within 1-4% of its paper time, except the Sentinel. Those times use the reference player's damage, which doesn't grow with Tier. Real Tier 21 builds are expected to bring much more.

### Harness bugs fixed during the run

None of these were game bugs:
- **Time scale counted twice.** Godot's physics delta is already scaled, so the harness's clock ran at half speed.
- **Clock skipped steps under load.** Awaiting physics frames skipped steps when the machine was busy, so the clock now ticks in `_physics_process`.
- **Test player one-shot.** The fresh test player's 40 Life died to one hit from about Area Level 20.
- **Test player's level dropped.** Kills levelled the test player's Experience up from level 1, which dragged `GameState.player_level` down and gave the next unit the far-over-level damage bonus.

## Judgment calls to check

- **Armour scaling:** armoured units are tougher from the mid-levels up than before. If golems feel too tanky, lower their `armor_value` instead.
- **Budget numbers:** the caps (1.6x Life, 1.6x DPS, power 0.85-1.9) and the half weight on Armour, Evasion and front guards are my choice.
- **Duelist and Cutthroat:** these were glass cannons. They still hit hard and fast, just no longer out-hitting heavies.
- **Gilded Sentinel:** fought from the front, it still takes about 100 s to kill against the reference player (about 40% of a plain elite's Life, but 60% of every hit blocked). Flanking it is the answer. If that's too long, lower its `front_guard`.
- **Not covered:**
  - **Rarities:** the arena only fights Normal rarity units. Elite, Champion and Ascendant rarity aren't covered yet.
  - **Bosses:** bosses and boss adds are left out; their fights are tuned separately.

## For tonight's testing

`mob_arena` is ready to run unattended. Sensible next passes:
- **Repeats:** `repeats=3` to average out crits and evades.
- **More levels:** the in-between levels, `levels=10,19,40,52,70,79`.
- **Rarities:** adding Elite, Champion and Ascendant support to the arena, so packs get the same check.
