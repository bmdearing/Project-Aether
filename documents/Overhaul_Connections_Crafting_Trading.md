# Overhaul Draft: Connections, Materials, Crafting, Inner World Trading

Status: **draft for review** (2026-12-10). Nothing here is built. The user's
scope is the input. Everything marked **[proposal]** is Claude's suggested
answer to one of the open gaps, and stays unconfirmed until the user rules on it.
`DEVELOPMENT.md` is the source of truth for what exists today.
`Mod_Overhaul_Proposal.md` is superseded for modifiers by Part 4 below.

Each proposal has an ID (C1, M3...), so rulings can be given in short form,
for example "C4 yes, C5 change to...".

---

## 0. One conflict to settle first

The scope says the game is "Hub plus Figments, with no overworld", and
`DEVELOPMENT.md` agrees ("no campaign yet"). However, the last three commits
(558b0b3, b92757f, 2edad99) built a walkable, warpable campaign world from
world-map seed 3 in `levels/world/`. It has a clipmap, cell streaming, caves,
`WorldSim` travellers and the hip lantern, and `DEVELOPMENT.md` doesn't
document any of it.

Connections needs somewhere to put cities, nodes and routes. There are two
options:

- **(a)** The open world is the future home of Connections. Nodes sit on the
  seed 3 map, raids happen where the player can walk to them, and `WorldSim`
  travellers become caravans and bandits.
- **(b)** The open world is shelved for now. Connections runs on an abstract
  node map screen (like the Fate Board), and raids you defend in person open
  as instanced maps, the same way Figments do.

**Ruled (2026-12-10): (a), on the World Map screen.** Connections lives on
the campaign world. Nodes, workers, routes and buildings are managed from
the **World Map screen** (M), which is being rebuilt as a tilted, interactive
3D map in the style of Black Desert's node map. See Part 9.

---

## 1. Connections

### 1.1 Points

**Name: Accord.** **Ruled (2026-12-11):** the name stays. You invest Accord into a city or
person to form a connection.

- **Fixed portion:** talking to named NPCs for the first time and finishing
  quests grants Accord once per source. This is the "set number".
- **Farmed portion:** faction kill quests ("Writs") posted on city boards.
  A Writ gives Accord experience, not Accord directly.
- **Soft cap.** **Ruled (2026-12-11):** the soft cap is **200 Accord**, and past it each
  rank costs **x1.42** the experience of the one before. Ranks work like
  levels, and each rank grants 1 Accord. Quest Accord is outside the curve,
  so story progress always counts.
  - **Open, my reading:** I've read x1.42 as applying only past the cap,
    because x1.42 from rank 1 would make rank 200 unreachable. The growth
    below 200 still needs a number.
  - **[proposal C2b]** Below the cap, experience grows linearly: rank n costs
    100 + 25n.
- **[proposal C3] How farming is limited:** a board holds 3 Writs per faction.
  Finishing a Figment map refreshes 1 Writ. This limit counts play, not real
  time, so nothing depends on the wall clock.
- **Invested, not spent:** withdrawing from a node refunds 100% of its Accord
  after a short wind-down (1 map completion). Accord frozen by a bandit
  stronghold can't be withdrawn.

### 1.2 What Accord buys

| Investment | Gives |
|---|---|
| Node (city, mine, grove, quarry, farm, camp) | Access and a link in the network. A node must connect to an owned node, like Black Desert's chain. |
| Worker | Gathers at a node and gathers more with experience. Needs housing. |
| Building slot in a city | Workshop, housing, storage yard, laboratory, smelter, guard post |
| Access | City vendors, NPC experts, faction crafting stations |

Connected cities give back a trickle of materials, trade goods for Inner
World Trading, and use of their crafting stations.

### 1.3 Buildings

| Building | Purpose | Upgrades **[proposal C4]** |
|---|---|---|
| Workshop (per profession) | Lowers craft failure for that profession, raises salvage returns | 3 tiers |
| Worker housing | Worker slots, and the recovery spot for injured workers | Slots |
| Storage yard | Materials only. The hub stash stays for items. | Capacity, then a material sorter, then a transfer dock (routes deliver straight here) |
| Laboratory | Consumables (see 1.4) | Recipe tiers |
| **Smelter / Refinery** (new) | Raw to refined materials and alloys | Batch size, alloy recipes |
| **Guard post** (new) | Hires guards and sets their posting | Guard capacity |

**[proposal C5]** Add the smelter and the guard post. Without them there's
no home for refining and nowhere to spend on guards.

### 1.4 Laboratory output

**Ruled (2026-12-11):**

- **Potions:** healing and mana.
- **Oils:** duration-based. The timer only counts down while you're in
  combat.
- **Elixirs:** hour-long buffs for the character. They're niche.

Salves and reagents from my proposal weren't kept. Reagents were the
proposed Alchemist discount on failure (4.3), so that reduction is
dropped.

### 1.5 Routes **[proposal C7]**

- **Transfer route:** moves your own materials between your nodes, storage
  yards and the hub. This is logistics. A route has a travel time measured in
  map completions and an uptime, and raids interrupt it. Without a transfer
  route, materials stay where they were gathered.
- **Trade route:** ships trade goods between two connected cities for Gold,
  faction reputation and rare materials. Trade routes are what feeds Inner
  World Trading (Part 6). Longer and riskier routes pay more.

### 1.6 Bandits and raids

**Ruled (2026-12-11):** the numbers below get tested in play, not settled on paper. The structure
stands as proposed, except for lost workers (C10).

**[proposal C8] Simulation:** raids are rolled in the background once per
"cycle" (one cycle = one map completion or 20 minutes played, whichever
comes first; never offline). When the player is within reach, which on the
open world means the same region, a raid turns into a real encounter instead
of a roll.

**[proposal C9] What a raid can cost:**

| Outcome | Light raid | Heavy raid (stronghold-backed) |
|---|---|---|
| Cargo on a route | 10-25% | 30-60% |
| Route uptime | Down 1 cycle | Down 2-4 cycles |
| Workers | Injured, out 2 cycles at housing | Injured, or **captured** |

**Lost workers.** **Ruled (2026-12-11):** raids have a **small chance to kill a worker**.
A killed worker's Accord is refunded.

**[proposal C10, rest]** Capture stays as proposed: a captured worker is held
at the stronghold and freed, with their experience kept, when it falls. You
can also ransom one for coin.

**[proposal C11] Guards:** hired with Accord through the guard post and
posted on a route or a node. Each guard cuts raid chance and raid severity,
with diminishing returns, so guards alone never reach 0%. Guards **do** slow
escalation: an undefended raid adds full Heat and a guarded one adds half.

**[proposal C12] Escalation:**

- Each bandit band has a Heat value from 0 to 100. Undefended raids raise it,
  and defended or repelled raids lower it.
- At 100, the band builds a **stronghold** on a node next to its area and
  becomes a named faction. Its name and look come from the Unchartered
  template.
- A stronghold takes over that node and freezes the Accord invested in it,
  and its raids move up to Heavy.
- **Fighting back:** a stronghold band targets your most valuable lightly
  guarded node, then routes that pass through its area. It never touches the
  hub stash.
- **Destroying a stronghold** is an assault map: a Figment-style instance with
  a bandit warlord boss. It frees the nodes and the Accord, releases captured
  workers, and **removes that band for good**. A new band can still rise later
  from new Heat, with a new name.

**[proposal C13] Defending in person:** the player gets the cargo saved,
bandit gear drops (bandits carry gear like any enemy, see Part 5), Accord
experience, and a large Heat drop for that band.

### 1.7 Opting out **[proposal C14]**

**Superseded in part (user, 2026-12-22):** the top end of each material line comes
only from Holdings. See `Holdings_Design.md`.

Connections is optional. Nothing that adds raw power is exclusive to it:

- Every material can also be found while playing, through drops, gathering
  and salvage, just at lower rates.
- What Connections adds is volume, convenience and safety: steady material
  income, lower failure chances and better salvage.
- The **only** exclusives are top-tier workshop failure reduction, the
  laboratory's highest recipe tier, and Inner World Trading itself.

---

## 2. Factions and reputation

### 2.1 Roles **[proposal F1]**

These are first-pass identities so that pacts can be drawn. Correct
anything that's wrong.

| Faction | Proposed role | Profession home |
|---|---|---|
| The Sovereign Directorate | The established state: law, taxes, order. Never allies with bandits. | Armorsmith |
| Pale Caravanserai | Trade league that runs the caravan roads. Inner World Trading's anchor. | Tanner, Tailor |
| The Aetheric Synod | Aether scholars and clergy, the golem makers | Jewelsmith, Alchemist |
| Karvis Legion | Professional army and mercenaries. Rents guards. | Warmaster, Weaponsmith |
| The Freeholds | Independent towns and their city watches. They hold most of the nodes. | (mixed) |
| The New Dawn | Industrial reformers, the "cusp of industry" | Engineer |
| Bandit factions | Unchartered template, isolated (no pacts, no puppets) | none |

**Ruled (2026-12-11):**

- **Veilborne Choir doesn't appear in the game.** Removed 2026-12-11.
- **Aetherials are the branching faction.** **Open, my reading:** new
  factions (other than bandits) branch off from the Aetherials. Confirm, or
  tell me if it means the Aetherials split into sub-factions.
- **The Aetherials and the Maw stay secretive.** No reputation, no cities,
  no open lore. Their cosmology may become an expansion later. The baseline
  world comes first.
- **[proposal F2, Hollowed]** Hollowed stay creatures with no reputation.
  They still drop materials, and some kill Writs target them.

### 2.2 Ties **[proposal F3]**

**Ruled (2026-12-11):**

- **The Directorate is hostile to the Karvis Legion.**
- **The New Dawn has a pact with the Caravanserai.**
- **No puppets yet.** You may add a faction or two later as puppets.
- **Taking nodes:** you can attack a hostile faction to take control of its
  nodes.

**[proposal F3, rest]**

- **Other pacts:** the Directorate with the Synod, and the Caravanserai with
  the Freeholds.
- **Spread:** a pact partner gets 40% of any reputation gain. A puppet master
  gets 50% of its puppet's gains, and a puppet gets 25% of its master's.
  Losses spread the same way.
- **Hostility:** a hostile pair has no spread. Helping one costs nothing with
  the other, beyond the rival rule.
- **Rival rule:** the only negative rule is that killing a faction's units
  costs reputation with that faction and its pact partner. There's no
  diplomacy layer beyond this.

### 2.3 Reputation scale **[proposal F4]**

| Tier | Range | Unlocks |
|---|---|---|
| Hated | -10000 to -20000 (floor) | Everything Hostile does, plus it sends **elite troops or assassins** to ambush you in the world outside cities, and in Figments. These are extremely strong units. |
| Hostile | -3000 to -10000 | Its units attack you, its cities shut you out, its nodes can't be bought |
| Wary | 0 to -3000 | Higher prices, no NPC experts **[proposal]** |
| Neutral | 0 to 3000 | Basic vendor, node purchase |
| Trusted | 3000 to 9000 | Building slots, NPC experts (tier 1), guard hiring (Legion) |
| Honoured | 9000 to 20000 | Faction workshop stations, tier 2 experts, trade route bonus |
| Exalted | 20000 and up | Faction recipes and bases, tier 3 experts |

**Ruled (2026-12-11):**

- **Hostile and Hated:** a faction that hates you throws harder challenges
  at you.
- **No drift:** reputation never drifts back toward Neutral.

**[proposal F5, rest]** The only way back is **Amends** Writs, which appear
only while you're Wary or worse and give double reputation.

Neutral and above are still proposed.

**[proposal F6] When new factions appear:** mostly bandit bands rising from
Heat. Another source is a Freehold town that splits off when the player
pushes its reputation to Exalted while it's Hostile with the Directorate.
That one is optional and can come later.

---

## 3. Materials and professions

### 3.1 Professions **[proposal P1]**

| Profession | Makes | Main materials |
|---|---|---|
| Armorsmith | Plate and mail armour, shields | Metals, gems for sockets |
| Weaponsmith | Melee weapons, bows | Metals, wood |
| Jewelsmith | Rings, amulets, jewels, gem cutting | Silver, Mithril, gems |
| Tanner | Leather armour, belts, gloves, boots, quivers | **Hides and monster parts** (new group) |
| Tailor | Robes, hoods, cloth armour, pouches | **Fibres** (new group) |
| Engineer | Guns, crossbows, throwables, mechanisms | Metals, coke, sulfur, wood |
| Warmaster | Guards' kit, fortifications, war banners (map-long aura consumables), Slates | Mixed, Accord-adjacent |
| Alchemist | Laboratory consumables, reagents, salt and sulfur refining | Herbs, minerals, Aether materials |

**Ruled (2026-12-11):** the professions table above is accepted so far. The player can
learn and **master all 8**, but each profession already at Master makes the
next one harder to reach. NPC experts cover the rest.

**[proposal P2b]** Each Master you already hold multiplies the experience
needed for the next profession's Master rank by x1.6.

### 3.2 Material groups **[proposal M1]**

**Ruled (2026-12-10): the 21 materials are not the final list.** Many more
are coming. Materials are therefore data, not code: one definition file per
material (group, tier, rarity, traits, sources, refines into), so adding one
never needs a code change. The tables below are examples of the shape.

The listed 21 plus four missing groups:

- **Wood:** Ash, Yew, Ironwood, Heartwood (Aether-touched)
- **Hides and monster parts:** Hide, Thick Hide, Scaled Hide, plus named parts
  from creature families (Ghoul Sinew, Golem Core, Drake Scale...)
- **Fibres:** Flax, Wool, Silk, Aethersilk
- **Aether materials:** Crystallized Aether (already in the game for spell
  levels), Aether Shard, Voidglass

### 3.3 Raw vs. refined **[proposal M2]**

| Raw | Refined |
|---|---|
| Copper Ore, Tin Ore, Iron Ore, Silver Ore, Mithril Ore | Ingots |
| Coal | Coal Coke |
| Rough gems | Cut gems (Jewelsmith) |
| Hides | Leather (Tanner) |
| Fibres | Cloth (Tailor) |
| Logs | Planks or staves |

**Alloys** (smelter):

| Alloy | Recipe |
|---|---|
| Bronze | 3 Copper + 1 Tin |
| Steel | 2 Iron + 1 Coal Coke |
| Soranite | 2 Steel + 1 Silver + 1 Crystallized Aether |

Soranite is the Aether-forged high-tier metal. **Mithril** is mined, not an
alloy, and it's the rarest raw metal. Sulfur and salt are reagents in
alloying and alchemy.

### 3.4 Tiers and rarity **[proposal M3]**

Each material has a **tier**, which sets the item level band it can make,
and a **rarity**:

| Tier | Metals | Rarity |
|---|---|---|
| 1 | Copper, Tin, Bronze | Common |
| 2 | Iron, Silver | Common / Uncommon |
| 3 | Steel | Uncommon |
| 4 | Mithril | Rare |
| 5 | Soranite | Epic |

Gems run Jasper (Common) < Tourmaline < Emerald / Sapphire / Ruby (Rare) <
Diamond (Epic).

**Ruled (2026-12-11):** materials have **no quality roll** (see 4.5).

### 3.5 Material traits: the depth **[proposal M4]**

**Open (2026-12-11):** what traits are, and how they show on a crafted item,
still needs designing together. The ideas below are a starting point only.

Material choice is the main source of depth, so every material carries
**traits** that change the result, not just a tier:

- A **base stat profile:** Bronze is heavier and slower, with high Composure
  damage. Steel is balanced. Mithril is light and fast. Silver deals bonus
  damage to Hollowed and Aether creatures.
- An **affinity** that adds weight to some affix families when a prefix or
  suffix rolls. For example, Ruby leans Fire, Copper leans Lightning and
  Sulfur leans Explosive.
- **Pairings:** some combinations unlock a third trait, for example Silver
  with Sapphire. These pairings are what's worth discovering.

### 3.6 Sources **[proposal M5]**

| Source | What it gives |
|---|---|
| Nodes with workers | Bulk raw materials |
| Gathering in the world | Small amounts, rarer finds |
| Enemy drops | Monster parts, plus materials from their carried gear when salvaged |
| Salvage | A chance per material used (see 4.6) |
| Inner World Trading | Rare imports between cities |

---

## 4. Crafting and items

### 4.1 Removed

Siphon, residue, energy pools, `CraftingResolver` craft families, line
limits and the Gear Shop dev MIs. See the audit in Part 7.

### 4.2 A craft

1. Pick a **base** (a recipe known to the profession) and a **material in
   each slot**, for example 2 metal, 1 grip and 1 optional gem.
2. **Rarity** = the slot-weighted average of the material rarities, rounded
   down, plus a small chance to round up from expertise.
3. **Quality** isn't set at crafting. It still comes from the Tempering orb,
   applied afterwards, and it's a **"more" multiplier on base damage and base
   defences**.
4. The **affixes** roll: **1 prefix + 1 suffix**, with the pools weighted by
   material affinities.
5. A **failure roll** is made, shown up front as a percentage.

**[proposal I1] Rarity multiplies modifier values:**

| Rarity | Modifier multiplier |
|---|---|
| Common | x1.00 |
| Uncommon | x1.15 |
| Rare | x1.30 |
| Epic | x1.50 |
| Legendary | x1.75 |

Uniques and Mythics stay outside this table.

### 4.3 Failure **[proposal I2]**

| Rarity | Base failure | On failure |
|---|---|---|
| Common | 0% | n/a |
| Uncommon | 5% | Lose 25% of materials |
| Rare | 15% | Lose 60% of materials |
| Epic | 30% | Lose all materials. On a re-craft, the item too. |
| Legendary | 45% | Lose all materials. On a re-craft, the item too. |

- **Risk reduction:** a workshop tier gives up to -12, an NPC expert up to
  -10, and player expertise up to -15 (Master).
- Reductions add up but can't go below **20% of the base**, so Legendary
  crafting is never free.

### 4.4 Changing affixes **[proposal I3]**

- Re-rolling or choosing the prefix or suffix costs materials of the item's
  tier and goes up per change. This uses the existing capped escalating
  formula, cost x min(1.12^n, 10). A per-item limit was rejected earlier and
  isn't coming back.
- **See other outcomes:** a change shows **N outcomes and you pick one**.
  N is 1 base, +1 from a tier 3 workshop and +1 from Master expertise.
  The code for this exists as `CraftSession` foresight (currently dev-only),
  and it gets reused.
- Corruption can use the same preview, through a rare consumable that
  reveals 2 corruption outcomes before you commit.

### 4.5 After an item is finished

- **Corruption:** unchanged (`CorruptionSystem`, Shard of Tharsis).
- **Tempering:** **Ruled (2026-12-11):** kept. Quality still comes from the Tempering orb,
  not from materials.
- **Kept:** Band of Wishes (`unique_reflect_ring`, "the Mirror ring") and
  the Slate Recombinator.

### 4.6 Salvage **[proposal I5]**

**Ruled (2026-12-11):** each material in the item's recipe gets its own return roll, and
the chance depends on that material's rarity. The higher the rarity, the
lower the chance.

**[proposal I5]**

| Material rarity | Base return chance |
|---|---|
| Common | 60% |
| Uncommon | 45% |
| Rare | 30% |
| Epic | 18% |
| Legendary | 10% |

A workshop adds up to +15 points and expertise up to +10, and a return can
never go above 85%.
- Dropped gear salvages into materials based on its rarity and item level.
- Salvaging a Monster Infrequent loses its perk.

### 4.7 Modifiers redesign (replaces `Mod_Overhaul_Proposal.md`)

**Prefixes are conditional numbers. They ask you to play a certain way.**
Perks own behaviour, and prefixes stay as numbers with a condition.
**[proposal I6]** Starter set:

- More damage while above 90% Life ("Poised")
- Increased damage for 3s after an evade
- Increased damage against Burning, Chilled or Bleeding enemies (one each)
- Increased damage with the first shot after a reload
- Increased damage while no enemy is within 5 m (ranged)
- Increased damage while 3+ enemies are within 5 m (melee)
- Increased spell damage while channelling
- Increased damage to enemies with broken Composure
- Increased attack speed while moving, less while standing still
- Increased damage per Chain Bonus tier

**[proposal I7] Suffixes stay unconditional:** defences, resistances, Life,
Mana, speed and utility. A build is the pairing of one condition (the
prefix) with the base the materials gave it (the suffix).

The values are rescaled once rarity multipliers are fixed (see Part 8).

### 4.8 Slates

Unchanged as a system. They drop with **2-4 mods**. Higher rarity means
better rolls and a stronger bias toward complementary pairs, using a pair
table the same way 3.5 does.

---

## 5. Monsters and infrequents

**[proposal E1] Carried gear:**

- Every enemy carries 1-2 items generated from the bases available at its
  item level, with material rarity weighted by level. A higher-level enemy
  carries better gear.
- The carried items are what can drop: Normal 8% per item, Elite 25%,
  Champion and Ascendant 60%, boss 100% on one item.
- **Visible gear** (the enemy wields its actual weapon) is a later step.

**[proposal E2] Infrequent drop rates.** Today they're 0.4-0.6% from Normals.
The proposed rates:

| Enemy | Infrequent chance |
|---|---|
| Normal | 0.10% |
| Elite | 0.4% |
| Champion | 1.5% |
| Ascendant | 3% |
| Boss | 5% |

Map Rarity and Quantity still apply.

**Ripping out a perk:**

- It's done at the Recombinator and destroys the source item.
- A 1- or 2-perk item moves as one package.
- If the target can't hold that many perks (2 at most), nothing happens and
  nothing is lost.

**[proposal E3] Recombinator:** it becomes **infrequents-only**. You combine
two Infrequents of the same slot for a chance (60%, placeholder) to keep both
perks on one item. On a miss, one perk is kept, chosen at random.

---

## 6. Coin and Inner World Trading

### 6.0 Coin

**Ruled (2026-12-11):** the game adds **Copper** and **Silver** coins under Gold.

- 100 Copper = 1 Silver, and 100 Silver = 1 Gold.
- **[proposal]** Coin is one stored value (in Copper) shown as
  Gold / Silver / Copper, and change is made automatically. Existing Gold
  amounts become Gold, so today's x1 Gold prices get rescaled later.

### 6.1 Trading **[proposal T1]**

This is a first sketch, since trading hasn't been discussed yet.

- An **NPC economy** between the world's cities. It isn't a player market.
- Each city **produces** some trade goods (from its nodes) and **demands**
  others.
- The price of a good in a city depends on distance from where it's made,
  that city's demand, and recent sales. Selling a lot drops the price, and
  it recovers each cycle.
- **Trade routes** (1.5) carry goods on their own. You can also carry them
  yourself on the open world, at higher risk (raids, a weight limit) for a
  better price.
- **Pale Caravanserai** reputation lowers trade tax. The other factions'
  reputation opens their cities' demand lists.
- **Payouts:** Gold, materials you can't get locally (imported gems,
  Mithril), faction reputation and Accord experience.

---

## 7. Keep / rework / remove audit (existing code)

| System (from `DEVELOPMENT.md`) | Verdict | Notes |
|---|---|---|
| Residue (`Residue.gd`, `GameState.residue`, 13 files) | **Remove** | Save migration refunds residue as starter materials |
| The Siphon (`SiphonScreen`, `CraftingResolver`, 18 files) | **Remove** | Its outcome-session plumbing moves to the new crafting screen |
| `CraftSession` / foresight | **Rework** | Becomes "see other outcomes" (4.4) |
| Line limits, `gear_line_scale` x1.4 | **Remove** | Replaced by 1 prefix + 1 suffix and the rarity multiplier |
| `GearModifierPool`, `ItemRoller.AFFIX_POOL` | **Rework** | Conditional prefixes and suffix split, material affinity weights |
| Shard of Tharsis, `CorruptionSystem` | **Keep** | |
| Monster Infrequents, `PerkCatalog` | **Keep** | Add perk ripping, rescale drops (E2) |
| `GearRecombinator` | **Rework** | Infrequents-only (E3) |
| `SlateRecombinator`, Slate Splitter | **Keep** | |
| `SlateRoller` | **Rework** | 2-4 mods, pairing bias |
| Item drops (`ItemRoller`) | **Rework** | Gear comes from what enemies carry, rarity from materials |
| Uniques, Band of Wishes | **Keep** | |
| Jewels and sockets | **Keep** | Jewelsmith makes them, and gems are a material too |
| Gear Shop dev MIs | **Remove** | |
| Veilborne Choir (14 files: definitions, `Constants` packs, the Ascendant `veilborne_cantor`, perk sources such as Faerie Dragon's Phase Shift) | **Removed** (2026-12-11) | Packs and Ascendants are re-pointed to other units; perks sourced from Veilborne enemies get new sources |
| Tempering | **Keep** (ruled) | Still the source of quality |
| `GameState.gold` | **Reworked** (2026-12-11) | Copper / Silver / Gold coin (6.0); prices still in whole Gold |
| Stash, inventory grid | **Keep** | The storage yard is a separate store, for materials only |
| `Constants.ENEMY_PACKS_*` faction ids | **Rework** | Map to the new faction list (F1/F2) |
| Campaign world (`levels/world/`) | **Keep** (C0) | Home of Connections. Needs a DEVELOPMENT.md section. |
| `WorldMapScreen` (flat 2D map, click to warp) | **Rework** | Becomes the 3D node map (Part 9). Warping stays. |

---

## 8. Suggested build order

1. **Rulings** on this draft.
   - **Done 2026-12-11:** the Veilborne Choir is removed, and Copper/Silver/Gold coin is in.
2. **Materials data:** definitions, traits, tiers, refining and alloy recipes,
   and a material store. A debug screen grants materials.
3. **New crafting core:** recipes, material slots, rarity and quality,
   1 prefix + 1 suffix, failure, salvage. The Siphon and residue are removed
   in the same step, with save migration, so the game is never without
   crafting.
4. **Modifier redesign:** conditional prefixes and value rescale.
5. **Loot rework:** carried enemy gear, Infrequent rates, perk ripping,
   infrequents-only Recombinator, Slates 2-4.
6. **Professions and expertise**, and NPC experts.
7. **3D World Map screen** (Part 9), first as a viewer, then with node
   interaction.
8. **Connections v1:** Accord, nodes, workers, buildings, transfer routes,
   all on the World Map.
9. **Factions and reputation**, Writs.
10. **Bandits:** raids, guards, Heat, strongholds, assault maps.
11. **Trade routes and Inner World Trading.**

Each step leaves the game playable and is committed on its own.

---

## 9. World Map screen (3D, interactive)

The user's reference is Black Desert's node map, from three screenshots.
What they show:

- **3D terrain** seen from a tilted, orbiting camera, with real relief,
  forests, rivers and sea. It zooms out to a whole-world overview and in to a
  single region.
- **Node icons** on the terrain by type (city, village, gathering node,
  trade post, guard camp, monster zone, danger), each with a level badge
  ([1], [2], [3]) and a name.
- **Connection lines** between nodes. Owned links glow, and unowned ones are
  faint.
- **Range rings** around the selected city.
- A **search and filter panel** (node, crafted item, purpose, owner), a
  **layer toggle**, and the **Contribution counter** (Accord here,
  for example 254 / 350).
- Icons on the horizon stay readable, so the map works as a navigator, not
  just a picture.

**What the project already has:**

- `data/world/height.bin`, `surface.bin`, `water.bin` and `map.png` at
  4000 x 2000 (32 m per pixel).
- `WorldMapScreen` is a flat 2D panel today. It zooms, pans and warps on
  click.

**[proposal W1] How to build it:**

- A `SubViewport` holding its own small 3D scene. The terrain is one mesh
  built from the height data, downsampled to about 500 x 250 vertices, with
  exaggerated vertical scale so the relief reads from above. `map.png` is
  its colour.
- Water is a flat plane using a simpler version of the world water shader.
- Forests are **instanced tree billboards** placed from `surface.bin`
  forest layers, so the map has the "living" look of the screenshots.
- **Camera:** right-drag orbits, wheel zooms (tilt flattens toward top-down
  as you zoom out), left-drag pans, and a double-click flies to a node.
- **Nodes** are 3D-anchored icons drawn as screen-space controls, so they
  stay crisp and clickable at any zoom. Icons are culled and labels hidden by
  zoom level.
- **Links** are ribbon meshes that follow the terrain.
- **Panels:** clicking a node opens its panel (invest Accord, workers,
  buildings, routes, owner faction, raid state). The left panel holds search
  and filters plus the Accord total, and the right one holds layers.
- The player marker and warp-on-click stay.

**[proposal W2] Node data:** nodes are data files with an id, a type, world
coordinates, links, a level (the Accord cost), an owner faction and node
yields. That way the user can place cities and nodes as the world gets named.

**Ruled (2026-12-10): the user designs all node placements.** No generated
or placeholder node set. Node work is on hold until the user brings their
placements.

### 9.1 Node design (2026-12-11)

Building waits until the map upscale is finished. Placements are still the
user's own.

**Ruled (2026-12-11): no workers at Hunting Grounds.** Monster parts come only
from going there and fighting. Workers never produce them.

**Ruled (2026-12-11): Hunting Grounds as below** (map reveal and spawn
weighting), confirmed by the user.

**Proposed (user's idea): the Pale Caravanserai roam.** They don't own nodes.
Caravans move along links between settlements and outposts once per cycle
and camp at a node alongside its owner. Detailed rules are still proposals:

- A camp gives that node a caravan market: trade goods, lower trade tax with
  good Caravanserai standing, rare imports. Trade posts are dropped.
- Faction relations steer where they go. They visit New Dawn nodes more,
  because of the pact, and avoid factions hostile to them. An optional
  `caravan_stop` flag marks favourite stops.
- Caravans on links are raid targets, and defending one counts as defending
  in person (C13). Nearby, they can be real WorldSim travellers.

**[proposal N1] Four node types:**

| Type | Purpose |
|---|---|
| Settlement | Hub with a size (city, town or village). Building slots, vendors, NPC experts, worker housing, storage yard, trade supply and demand. Holdings report to a settlement. |
| Holding | Worker gathering node with one or more resource sites, each flagged by the material group it produces (below). Each site's `yields` list names the exact materials. |
| Outpost | Yields nothing. It continues the chain through empty country and lowers raid chance on nearby links and nodes. |
| Hunting Ground | Placed over a monster family's area. See below. |

**Ruled (2026-12-16): node types.** Settlements come in tiers: Camp,
Village, Town, City, Capital. Holdings come in kinds, each with a map colour:
Hunting Ground (dark red), Quarry (light grey), Mine (dark grey), Lumber Camp
(light brown), Farm (straw yellow), Greenhouse (light green), Hunting Lodge
(dark brown). Hunting Grounds are now a kind of Holding. The Aether well is
removed. Outposts are unchanged.

**Ruled (2026-12-21): Landmark.** A new node type that is purely a place. It
may have quests, or serve as a link in a Connections chain.

**[proposal N2] Holding flags.** Each flag is a material group, so new
materials slot in as data:

| Flag | Shown as | Produces |
|---|---|---|
| `ore` | Mine | Ores, coal, rough gems |
| `stone` | Quarry | Stone, salt, sulfur |
| `timber` | Lumber camp | Logs |
| `fibre` | Farm | Flax, wool, silk |
| `herb` | Herb garden | Alchemy herbs |
| `hide` | Hunting lodge | Animal hides (worker-gathered) |
| `aether` | Aether well | Aether materials (rare or hidden) |

**Hunting Grounds:**

- A ground names a monster family and has a radius. The region sets the
  general spawn mix and Area Level, and the ground weights that mix heavily
  toward its family, so the map shows what really spawns there.
- Investing raises monster-part and material drops in its radius, makes
  city Writs target that family with bonus Accord experience, and links the
  chain like an outpost.
- Map reveal: an undiscovered ground shows "?" and its danger level.
  Walking in reveals the family, Area Level and icon. Each monster type killed
  there is listed with its parts, as a small bestiary, and the search panel
  can answer "where does this part drop?".
- Aetherial and Maw grounds stay "?" until fought, or stay hidden.
- Later idea: deep investment raises champion or named-hunt chance.

**[proposal N3] Flags and layers instead of types:** `port` (settlement), `waypoint` (replaces free warping),
`hidden` (secret islands), bandit stronghold as a node state, danger as map
markers, and bandit areas on their own layer.

**[proposal N4] Regions and factions:**

- Regions are painted once as their own mask layer and named by the user.
  They set Area Level, sky and weather, spawn pools, bandit bands and the raid
  "same region" check (C8).
- Faction territory isn't painted. It comes from each node's `owner`
  (coloured areas around nodes, cut at coastlines), so borders move when
  nodes are taken. Each region has a home faction that is the default owner
  and decides which patrols spawn there.

**[proposal N5] Authoring:** a Dev-mode editor on the World Map. Click to
place a node, drag to link, edit fields in a side panel, and paint regions in
another mode. Nodes save to `data/world/nodes.json`, with positions in map
pixels and links drawn by hand.

**Ruled (2026-12-11):** the name Holding is final. A node must be reached on
foot before you can invest in it. After that you can manage it from the
World Map anywhere.

**Ruled (2026-12-11): level is size, and gathering needs a built structure.**

- **Settlement:** its level is how many structures (buildings) you can buy
  there.
- **Holding:** a Holding can offer several resource sites, for example
  timber, a quarry spot and a mine. Its level is how many of them you can
  work at once. You build a structure on a site before it gathers anything,
  and you choose which site to work first.

**[proposal N7] Details:**

- Holding sites are authored per node: a list of sites, each with a flag and
  yields. The flags table (N2) now applies to sites, not whole Holdings.
- Investing Accord gives access to the node and adds it to the chain. A
  structure costs coin and materials (a lumber camp costs stone, a mine
  costs timber and iron), so the first one bootstraps the next. Raising a
  level costs Accord.
- Each structure takes workers, and its size sets how many.
- Switching sites: tearing a structure down refunds part of its materials,
  which frees the slot for another site.
- Built structures appear in the open world at the node (camp, quarry cut,
  mine head), so the land shows what you own.
**Ruled (2026-12-11):** an Outpost's level widens its raid coverage. A Hunting
Ground's levels give extra parts or extra spawns, and it can lure specific
monster types (both the user's ideas).

**[proposal N8] Hunting Ground structures.** These use the same rule as
Settlements and Holdings: each level is one structure slot.

- **Trapper's hut:** more monster parts from kills in the radius.
- **Beater's camp:** more spawns, at a higher density.
- **Lure pit:** pick one monster type from the ground's bestiary (one
  you've already killed there), and it spawns much more often. Lures burn
  bait made from that family's parts, so hunting pays for more hunting.
  At higher levels a lure can draw champions.

**Ruled (2026-12-11): sea routes and sea ports are definitely in.**

**[proposal N6] Sea:**

- `port` is a flag on a settlement. Sea links run port to port across water,
  and they're drawn by hand like land links.
- Sea routes carry more per trip and travel faster over long distances, but
  you can only reach them through a port, so where ports sit shapes the
  network.
- Sea raids come from pirate bands. They are the sea version of bandit bands,
  with their own Heat and an island stronghold. Defending in person means
  being on the route by ship, so it stays a background roll until ships
  exist.
- Islands, including the Mirror Sea island and the secret islands, link to
  the network only by sea.
- Caravanserai caravans stay on land at first. Ships for them are a later
  option.

**[proposal N9] Capturing monsters (accepted in principle, 2026-12-11).** The
user flagged this as possible scope creep, so it belongs to a later phase,
not the first Connections build.

- Bring a monster below a Life threshold, then use a capture tool on it
  (nets, chains or cages, made by the Engineer or Tanner, stronger for
  bigger monsters). Bosses, named monsters and champions can't be caught,
  and neither can Aetherials or the Maw.
- The cage travels home as cargo on a transfer route, where raids can hit
  it, or the player escorts it.
- Releasing it at an owned Hunting Ground adds it there as a transplanted
  type. It spawns there and can be lured, starting at low density, and each
  further capture raises the density up to a cap.
- Capturing never creates nodes. A monster in the wrong biome thins out
  unless it's restocked. Pens never produce parts, because the no-worker-parts
  ruling still applies.
- **Open (user thinking):** a stocked population sometimes breaks out and
  raids the nearest Holding.

**Ruled (2026-12-11, user): some nodes are locked behind a clearing quest.**
A nearby settlement gives you the quest. Then you go in and clear what holds
the node: monsters, the Directorate, or an enemy faction. Until it's cleared
you can't invest in it, even after reaching it on foot.

- **Confirmed (2026-12-11):** "(Or the Directorate or enemy faction)" means
  who occupies the node. The quest always comes from a settlement.

**[proposal N10] Locked nodes:**

- **Authored, not rolled.** A node's data gets an optional `lock`: who holds
  it (a monster family, or a faction id) and which settlement gives the
  quest. Which nodes are locked is part of your placements.
- **On the map:** a locked node shows a padlock over its icon. Hovering names
  the settlement to ask, once you've reached that settlement. Before then it
  reads "Held. Someone nearby may know more."
- **The quest:** talking to the settlement's quest NPC grants it. It's a
  normal quest, so it pays quest Accord once (fixed portion, 1.1) plus
  reputation with the settlement's faction.
- **The clear:** the occupation is a camp inside the node's radius at the
  region's Area Level, with a leader (a Rare or champion, or a faction
  captain). Clearing means killing the leader and the camp around it. Before
  the quest is taken, the camp is there and can be fought, but clearing it
  doesn't unlock the node: the quest gives you the claim.
- **Monster-held:** the camp is a nest or lair. On a Hunting Ground, the
  leader is an alpha of the ground's family. Killing it unlocks the ground,
  and the family keeps spawning there as normal.
- **Faction-held:** the camp is that faction's soldiers. The rival rule (F3)
  applies, so clearing it costs reputation with that faction and its pact
  partner. Taking a Directorate-held node therefore costs Directorate and
  Synod standing.
- **Locked vs. owned:** a locked node isn't part of anyone's network. It's
  occupied, so it's different from taking a hostile faction's owned node
  (F3 "taking nodes"), which goes through that faction's own defences.
- **Stays cleared:** once unlocked, a node never re-locks. Raids and bandit
  strongholds can still hit it afterwards, as for any node.
- **Quest givers:** the quest settlement should be the nearest one by link,
  so the quests pull you through the network in order.
