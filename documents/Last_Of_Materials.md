# Top-tier materials: the last of them

2026-12-23. Ruled and built, except for what "Not built yet" lists.

**Ruled** is something you decided. **Default** is my pick, used unless you change it. All numbers are provisional.

- **Ruled:** dragons are extremely rare, beasts of legend.
- **Ruled:** dragonhide is among the best materials, limited and nearly gone.
- **Ruled:** every top-tier material should feel like that.
- **Ruled:** they truly run out, for each character.
- **Ruled:** this covers both Celestial and Divine.
- **Ruled:** failed crafts never destroy them.

## Not built yet

- **Starlite, Godseye and Bloody Heart** can't be collected until Holdings can be worked.
- **Lairs** aren't foreshadowed in the world, and the dragons have placeholder names.
- **Drakeshide** still needs a new name.
- **Dragon fights** use the ordinary attack; breath, tail and wing are only animations.

Where each source stands is in `data/world/last_sources.json`, one line each.

## Already done

- Drakes no longer live in the wilds. The only dragons in the world are the four at the Dragon Roosts, and each stays dead once killed.

## What was wrong

- **Any bandit can wear dragonhide.** From Area Level 70, five of the seven hides turn up on ordinary enemies.
- **Celestial materials are more common than Arcana.** At Area Level 90 on a normal enemy they are 2.3% of the materials in gear, against 1.6%.
- **Nothing ever runs out.** The Holdings draft makes top materials forever, just slowly.
- **Adamantium is effectively unlimited.** It is Divine, but all four ingredients drop.
- **Dragons themselves drop no hide.**

## The idea

A top-tier material isn't a drop chance. It's a **place or a creature with a name, holding a fixed amount, and then it's gone**. You read how much is left before you spend any.

> **Last Seam of Starlite.** Khruuth Mine. 52 of 80 left.

This covers the 19 Celestial and Divine materials. Arcana and below keep dropping as they do now.

| Material | Tier | Where the last of it is (default) |
|---|---|---|
| Gold, Black Dragonhide | Divine | One dragon each |
| Red, Blue, Green, Orange, Purple Dragonhide | Celestial | One dragon each |
| Krakenskin | Celestial | A crashed airship that carried it (there is no kraken yet) |
| Starlite, Godseye | Divine | One mine each, the last seam |
| Abyssium, Amphyere | Celestial | A Forbidden Dig each (built there because Holdings can't be worked yet) |
| Entwood | Celestial | One dead grove, no saplings |
| Bloody Heart | Celestial | One greenhouse bed that no longer seeds |
| Temporal Silk | Divine | Bolts left in one ruin; nobody can weave it now |
| Voided Silk, Aetherweave | Celestial | Old bolts, in vaults and wrecks |
| Darksteel | Celestial | Smelted from Abyssium, so it shares that seam |
| Adamantium | Divine | Smelted from Orichalcum, so Orichalcum is limited too: 80, at a Forbidden Dig |

Sites are yours to place. The Holdings draft already suggests some.

## Rules that make it work

1. **No enemy drops or wears them.** Seeing Abyssium on a foe should mean a named foe.
2. **Crafting never destroys them.** A Divine craft fails up to 75% of the time and loses everything today. With a fixed supply that would be cruel. **Default:** a failure costs the other materials, and the top-tier ones come back.
3. **Breaking down an item returns all of its top-tier material.** Today at most 70% comes back. Your supply is then something you *reshape*, so trying a build is never a mistake.
4. **Always show what's left**, on the material's card and on the World Map.
5. **They can't be bought.** Selling one asks you to confirm.

## How much there is

A level 100 Divine sword blade takes 39 units. **Default:** 80 units of each Divine material and 100 of each Celestial, or about two Divine main parts or three Celestial ones.

You can't make everything from Starlite, so you choose what deserves it. A full top-tier set has to mix materials.

## Seven dragons

One dragon for each hide, each with a name, a lair and one death. Names are yours.

| Hide | Built on |
|---|---|
| Black | Elder Wyrm |
| Gold | Elder Wyrm, recoloured, no Aether growth |
| Red | Adult Dragon |
| Blue, Purple | Adult Dragon, recoloured |
| Green | Young Dragon |
| Orange | Drake |

- There are now seven roosts, one for each.
- The rest of the world should talk about them long before you meet one: burnt villages, harpoon wrecks, a bounty nobody has collected.
- **Drakeshide** is an Epic leather that drops from ordinary enemies. It needs a new name now that drakes are legends.

## What changes in the Holdings draft

- The seven top-end materials no longer flow forever. A worked seam runs down to zero, then the Holding goes back to its ordinary materials.
- H2 (pace) matters less, because the total is fixed.
- H4 is answered: dragonhide comes from dragons. The Hunting Lodge needs a different reason to exist, such as rare ordinary leathers.
