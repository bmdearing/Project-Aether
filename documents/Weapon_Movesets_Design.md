# Weapons: types, movesets and recipes

2026-12-23. **Greatswords are built** (see the end); everything else is a draft. **Ruled** is something you decided. **Default** is my pick, used unless you change it. All numbers are provisional.

- **Ruled:** lines and base types collapse into one type each. Styles and recipes are what change a weapon.
- **Ruled:** Greatsword has the Claymore, Zweihander and Flamberge, each with its own moveset.
- **Ruled:** a Claymore recipe usually keeps the Guard moveset. Some recipes give it a different one.
- **Ruled:** you make the weapon from the recipe and the parts you have.
- **Ruled:** caster weapons keep their concepts: the spell library, or interesting boosted casting.

## How a weapon is put together

| Layer | Example | What it decides |
|---|---|---|
| **Type** | Greatsword | Hands, what the weapon can roll, which movesets it can use |
| **Weapon** | Claymore | The shape you hold, damage, speed, reach, and its home moveset |
| **Recipe** | Crushing Claymore | The moveset (usually the home one), one trait, and the parts it takes |
| **Parts** | Iron, oak, leather | The stats, as now |

**Example.** You find the recipe *Headsman's Claymore*. It is a Claymore in your hands, but it swings with the Zweihander's Cleave and hits Staggered enemies harder. You forge it from Tungsten and get a Rare Tungsten Headsman's Claymore.

### Recipes

1. **The old lines become recipes.** Today four different greatsword lines are all called Claymore and differ only by a hidden bonus. That bonus becomes the recipe's trait, so nothing is lost and you can see it.
2. **Default: a recipe can only use a moveset from its own type.** A Claymore can Cleave but can't fence like a Rapier. The grip matches, so a swapped recipe needs few or no new animations. With three greatsword movesets and three swords, that is nine combinations from three sets of animations.
3. **Default: about one recipe in five swaps the moveset.** Those are rarer finds.
4. **Default: the item card names the moveset** and lists its moves, since the shape alone no longer tells you.
5. **Default: weapons you loot come from the same recipes.** You can loot a Headsman's Claymore and try Cleave before you own the recipe.
6. **Default: a recipe drop picks the weapon type first, then the recipe,** so six swords don't crowd out the one whip. Finding a repeat raises its grade, as with armour, and stays rare.
7. **Boss recipes** (pinned on 2026-12-22) fit here: a moveset or trait found nowhere else.

### Greatsword recipes, as the pattern for the rest

| Recipe | Weapon | Moveset | Trait |
|---|---|---|---|
| Claymore | Claymore | Guard | None, the common one |
| Crushing Claymore | Claymore | Guard | More Stagger (old line 2) |
| Sundering Claymore | Claymore | Guard | Armour penetration (old line 3) |
| **Headsman's Claymore** | Claymore | **Cleave** | Executioner (old line 4) |
| Zweihander | Zweihander | Cleave | None |
| **Warden's Zweihander** | Zweihander | **Guard** | Blocking costs less Composure |
| Flamberge | Flamberge | Halfsword | Bleed |
| **Malice** | Its own | **Twirl** | None (already in the game) |

## Melee movesets

Every moveset has the same frame, which is already built: tap LMB for the light chain, hold LMB for the heavy chain, hold RMB for a stance that **blocks** or **readies a parry** and has its own chain.

Names in the Weapon column are the shapes. The sword and greatsword pairings are ruled; what each moveset does is my default, except Guard on the Claymore, which you have been animating.

### Greatsword

| Weapon | Moveset | Light | Heavy | RMB stance | Best at |
|---|---|---|---|---|---|
| Claymore | **Guard** | Right cut, left cut, overhead | Wide sweep, slam | Block: pommel smack, diagonal cut, cleaving sweep | Holding ground, breaking one tough enemy |
| Zweihander | **Cleave** | Two long flat cuts that never stop moving, then a falling cut | Full-width sweep, then a second one back the other way | Block, costly: shoulder shove, rising cut, huge flat sweep | Crowds. Slowest and widest |
| Flamberge | **Halfsword** | Cut, cut, short thrust | Two-handed thrust, then a blow with the hilt | Parry, left hand on the blade: short thrust, hook with the guard, driven stab | Armoured elites, tight rooms |

### Sword (one hand)

| Weapon | Moveset | Light | Heavy | RMB stance | Best at |
|---|---|---|---|---|---|
| Shortsword | **Guard** | Cut, cut, thrust | Overhead, rising cut | Block: hilt punch, cut, thrust | Learning the game, no weak side |
| Gladius | **Low** | Stab, stab, cut at the legs, which slows | Upward gut stab, low sweep | Block: step-in stab, leg cut, upward stab | Behind a shield, close up |
| Saber | **Rapid** | Four quick cuts that flow both ways | Running cut, crossing double cut | Parry: fast flurry that speeds up as it lands | Staying on the move |
| Katana | **Iaijutsu** | Two clean cuts, then a long one | Two-handed overhead, step-through cut | Parry, sword sheathed: draw cut that grows while you wait, return cut, resheath | One perfect strike |
| Rapier | **Thrust** | Thrust, thrust, flick cut | Long lunge, double thrust | Parry: lunge of up to 4 m, thrust, thrust | Reach, weak spots |
| Estoc | **Readied Parry** | Thrust, cut, thrust | Two-handed thrust, pommel | Parry, the widest in the game: the strike after a parry hits far harder and pierces Armour | Duels and bosses |

- **A shield replaces the RMB stance**, as now. A sword and shield gets the shield's block and keeps the sword's light and heavy chains.
- **Hidden Strike lives on** as the Katana's draw cut. **Riposte bonuses** become a trait on Rapier, Estoc and Saber recipes.
- **The Cutlass becomes a Saber recipe** (Corsair's Saber, with Bleed). You already moved its Water Slices to uniques.

### Everything else

| Type | Weapon | Moveset | How it plays |
|---|---|---|---|
| **Dagger** | Stiletto | **Vitals** | Few, precise stabs. Parry stance, then a stab under the arm. Best from behind |
| | Gut Hook | **Frenzy** | Reverse grip. Long flurry that builds Bleed. Parry stance into a ripping combo |
| **Mace** | Flanged Mace | **Batter** | Swings that stagger. Block stance: shove, then a three-step overhead |
| | War Pick | **Hook** | Pierces Armour. Parry stance: hook them close, then punch the spike in |
| **Greataxe** | Greataxe | **Fell** | High guard and a three-step overhead that splits a wide line in front (ruled 2026-12-20). Block stance on the haft |
| **Maul** | Maul | **Quake** | Slowest. Slams that hit in a ring around the impact. Block stance |
| **Spear** | Spear | **Reach** | Thrusts from outside their range. Block stance: butt strike, long thrust |
| | Volt Lance | **Discharge** | Lunge that sets off a charge when it sticks (ruled 2026-12-20). Parry stance |
| **Halberd** | Halberd | **Reap** | Wide sweeps, hook, downward chop. Block stance that staggers anything charging in |
| **Whip** | Whip | **Crack** | Long-range rising crack that knocks back (ruled 2026-12-20). Parry stance |
| **Fist** | Pressure Fist | **Boxer** | Jab, cross, hook, uppercut. Parry stance: slip, then counter |

**That takes 17 melee types down to 10** (Greatsword, Sword, Dagger, Mace, Greataxe, Maul, Spear, Halberd, Whip, Fist), with 19 weapons and movesets, plus Twirl.

- **Dual wielding stays as it is** for now. It has its own stances and would need its own pass.
- **Remaining ability stances** (Fortify, Phalanx, Stealth and so on) go to uniques or traits as each type gets its moveset, following your earlier ruling.

## Caster weapons

A caster weapon has a **casting style** where a melee weapon has a moveset. Same rule: each weapon has a home one, and some recipes swap it.

| Type | Weapon | Home casting style | Swaps from today's second lines |
|---|---|---|---|
| **Staff** | Staff | **Unleash:** spells cast in stance fire three copies | Battlemage: RMB is a long staff strike |
| **Wand** | Wand | **Spell Library:** hold RMB for four more spells. LMB fires bolts | Unleash with two copies |
| **Spell Gauntlet** | Spell Gauntlet | **Mana Stars:** RMB and LMB to throw them | Battlemage: punches that send a star after them |
| **Athame** | Athame | **Spell Library**, Esoteric only | Pale Focus: Esoteric spells hit harder in stance |
| **Book** (off hand) | Tome | **Spell Library** | Elemental page |
| | Grimoire | **Dark Knowledge:** page spells apply their effects twice | Esoteric page |
| **Charm** (off hand) | Talisman | **Stance Buff:** spells hit harder in stance | Casting restores Ward |
| | Fetish | **Status Amplifier:** page spells' effects last longer | Pallid page |
| **Rod** (off hand) | Rod | **Passive**, boosts your main hand | Esoteric |

### New casting styles to choose from

These are ideas for swap recipes. Pick any, or none.

| Name | On | How it plays |
|---|---|---|
| **Overchannel** | Staff | Keep holding the key past the cast time and the spell grows, up to twice the damage, draining Mana. Get hit and you lose it |
| **Loaded Blade** | Athame | In stance, a spell goes into the blade instead of firing. Your next stab sets it off inside the target |
| **Echo** | Wand | Every fourth spell repeats for free. You plan which one lands fourth |
| **Weave** | Spell Gauntlet | Each cast of a different element from the last hits harder. Repeating an element resets it |
| **Bookmark** | Tome | Mark one page spell. It casts instantly, once every 12 seconds |
| **Contagion** | Fetish | When a cursed enemy dies, its effects jump to the nearest one |

My favourites are **Loaded Blade** and **Overchannel**: both change what your hands do, not only the numbers.

## Ranged weapons

You didn't mention these, so here is only how they would fit.

- **Default: guns keep their schematics, parts and gunmakers.** They already work this way. Their two or three lines each (Service, Marksman's, Suppressor) become schematic traits.
- **Default: Bow is one type** with the Shortbow and Longbow. Each keeps its aim stance, and a recipe can swap in the other (Kiting Shot, Rain of Arrows).
- Crossbows and thrown weapons don't change.

## What it touches

- **The shape has to come from the weapon, not the moveset.** Right now the game picks the model from the moveset, so a Claymore with Cleave would turn into a Zweihander. This is the first fix.
- **Swords become one type.** Rapier, Saber and Katana are separate types today, each with its own damage and speed. Those numbers move to the weapon, so a Rapier still feels like one.
- **Halfsword on a Claymore** needs its own hand position, because only the Flamberge has a bound section of blade to hold.
- **Gear you own** keeps its numbers and becomes the nearest recipe.
- **Animations are the real cost.** Each moveset is about eight moves. Only the Claymore's Guard has its own so far. The others can play on the shared swings until theirs are made.

## Build order

1. **Greatsword, all the way through:** shape and moveset split apart, the recipes above, the item card, looted weapons using recipes. Cleave and Halfsword run on shared swings until your animations are in.
2. **Swords:** merge into one type, six movesets.
3. **Casters:** today's styles as recipes, then the new ones you pick. No melee animations needed, so this can go ahead of step 2 if animating takes a while.
4. **The other melee types,** one at a time.
5. **Bows and gun traits.**

## Greatswords, built 2026-12-23

- All eight recipes can be found, forged and looted. Together they are as common as one other style. Claymore 22%, Zweihander and Flamberge 16% each, Crushing and Sundering 13% each, Headsman's and Warden's 7% each, Malice 6%.
- **Plain recipes** keep the +11% Physical damage the first greatsword line had. The others swap it for their trait.
- **Sundering** gives Armour penetration. The old line boosted Armour Shred, which a greatsword never applied.
- **Zweihander:** 12% more damage per hit, 12% slower, 0.4 m more reach. **Flamberge:** 7% less damage, 8% faster. Damage per second is about even.
- **Cleave** blocks at 35% more Composure than Guard. **Halfsword** parries, and its stance thrusts ignore Armour.
- **The separate Claymore type is gone.** Ones you own become Greatswords with 16% more base damage, which makes up for the slightly slower swing.
- **Cleave and Halfsword use shared swings** until their own animations are made. The left hand doesn't hold the blade yet.

## Your call

1. **Can a recipe borrow a moveset from any weapon of its type?** Default yes. The other way is a fixed short list per weapon, which is easier to balance but gives fewer surprises. Cheap to change later.
2. **Do all one-handed swords become one type?** Default yes. It means a Katana recipe could carry the Rapier's Thrust. **This one is costly to undo**, since saved gear and modifiers follow the type.
3. **Which new casting styles do you want?** Default: Loaded Blade and Overchannel first.
