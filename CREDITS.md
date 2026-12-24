# Credits

> **Placeholder assets.** Project Aether's code and design are original work by
> [bmdearing](https://github.com/bmdearing). Every art and audio asset listed below belongs to its respective
> creator and is used as a **temporary placeholder** during development. None of
> it is owned by this project, and all of it will be replaced with original or
> properly licensed assets as soon as possible. If you are a creator listed here
> and would like your work removed sooner, please open an issue.

## Engine

- [Godot Engine](https://godotengine.org) 4.7.1 (MIT License)

## 3D models: weapons

- **Low Poly Weapon Pack** by Kickin It Studios (`assets/models/pack1/`): melee weapons, crossbow and arrows in the first-person view.
- Guns, bows, shields, gauntlets, wands, foci and hands are built from primitives in code (`WeaponModelLibrary.gd`) and are original to this project.

## 3D models: characters and enemies

Warcraft III custom models from [Hive Workshop](https://www.hiveworkshop.com), credited to the submitters below:

| Model | Submitted by | Source |
|---|---|---|
| Arator the Redeemer | vindorei | [hiveworkshop.com/threads/372436](https://www.hiveworkshop.com/threads/arator-the-redeemer.372436/) |
| Arcane Golem (Blood Elf / High Elf / Kirin Tor) | vindorei | [hiveworkshop.com/threads/340186](https://www.hiveworkshop.com/threads/arcane-golem.340186/) |
| Progenitor (Lord of the Elements) | vindorei, Missing Shadowsong | [hiveworkshop.com/threads/373053](https://www.hiveworkshop.com/threads/progenitor-sponsored-by-missing-shadowsong.373053/) |
| Xal'atath | vindorei, Missing Shadowsong | [hiveworkshop.com/threads/351734](https://www.hiveworkshop.com/threads/xalatath-sponsored-by-missing-shadowsong.351734) |
| Mindbender / Mindflayer | Mr Ogre man | [hiveworkshop.com/threads/334709](https://www.hiveworkshop.com/threads/mindbender-mindflayer.334709/) |
| Priestess of the Damned (Reforged) | Superfrycook | [hiveworkshop.com/threads/329422](https://www.hiveworkshop.com/threads/priestess-of-the-damned-reforged.329422/) |
| Candace Icemoon | Superfrycook | [hiveworkshop.com/threads/370617](https://www.hiveworkshop.com/threads/candace-icemoon.370617/) |
| Better Bandits | Fugrim | [hiveworkshop.com/threads/339808](https://www.hiveworkshop.com/threads/better-bandits.339808/) |
| Omniknight Godhammer | sadirexi | [hiveworkshop.com/threads/374959](https://www.hiveworkshop.com/threads/omniknight-godhammer.374959/) |
| Nathrezim - Dreadknight | Raddazong | [hiveworkshop.com/threads/333116](https://www.hiveworkshop.com/threads/nathrezim-dreadknight.333116/) |
| Teron Gorefiend (Death Knight Hero) | drew1011 | [hiveworkshop.com/threads/371374](https://www.hiveworkshop.com/threads/teron-gorefiend-death-knight-hero.371374/) |
| Zombie Footman | dehme | [hiveworkshop.com/threads/328353](https://www.hiveworkshop.com/threads/zombie-footman.328353/) |
| Anubithas / Anubis (Ataras) | Mr Ogre man, vindorei | [hiveworkshop.com/threads/336393](https://www.hiveworkshop.com/threads/anubithas-anubis.336393/) |
| Dread Jaina (Aurelia) | Retera | [hiveworkshop.com/threads/336386](https://www.hiveworkshop.com/threads/dread-jaina.336386/) |
| Fire Golem (Aurelia's golems) | Vulfar | [hiveworkshop.com/threads/326231](https://www.hiveworkshop.com/threads/fire-golem.326231/) |

The facet characters' heads (`assets/models/characters/facet_*.glb`) are baked from the **Human Base Meshes** bundle by [Blender Studio](https://www.blender.org/download/demo/asset-bundles/human-base-meshes/) and the Blender community (CC0 1.0). Extracted heads: `tools/blender/data/heads/`; the male and female bodies that armour is fitted to: `tools/blender/data/bodies.npz`.

## 3D models: environment

| Model | Submitted by | Source |
|---|---|---|
| Trees (Looping animation) | Shadow44 | [hiveworkshop.com/threads/352772](https://www.hiveworkshop.com/threads/trees-looping-animation.352772/) |
| Bushes Part 2 | Shadow44 | [hiveworkshop.com/threads/358136](https://www.hiveworkshop.com/threads/bushes-part-2.358136/) |

Ground textures in `assets/models/doodads/` and the shared textures some of the models above rely on are **Warcraft III: Reforged** game assets. Warcraft and Warcraft III are trademarks of Blizzard Entertainment, Inc. They are used here only as placeholders and will be replaced.

## Animation

- **Universal Animation Library** by [Quaternius](https://quaternius.com) (CC0 1.0)
- **Universal Base Characters** by [Quaternius](https://quaternius.com) (CC0 1.0): the body, head and hair under `hero_*` characters such as Aurelia

## 2D art

- **Dark Fantasy Asset Pack V2.0** and **Dark Fantasy Asset Pack 2 (weapons and shields)**: item icons
- **Gear sets 1-3**: item icons

## Fonts

All three are under the SIL Open Font License 1.1; the licence texts are in `assets/fonts/`.

- **Rajdhani** by Indian Type Foundry (`Rajdhani-SemiBold.ttf`): all UI text
- **Cinzel** by Natanael Gama (`Cinzel-Variable.ttf`) and **EB Garamond** by Georg Duffner and Octavio Pardo (`EBGaramond-*.ttf`): bundled, unused since the 2026-12-21 restyle

## Music

- `assets/music/lament.mp3` (main menu)
- `assets/music/hub/hub.mp3` (Hub)
- `assets/music/boss/herald.mp3`, `ataras.mp3`, `aurelia.mp3` (Pinnacle bosses; supplied by the developer)

## Sound effects

From the Sonniss #GameAudioGDC Bundle 2024, royalty-free (no attribution
required; credited anyway). The files in `assets/sfx/` are trimmed, re-levelled
and in places re-pitched cuts of the original recordings by:

- **BluezoneCorp**: Tiny Gears - Small Mechanism (UI ticks)
- **Bolt**: Backyard Rain & Thunder (menu rain, thunder)
- **CB Sounddesign**: Activation 2 (UI click)
- **David Dumais**: Explosion SFX Pack (explosions)
- **Dramatic Cat**: SVD Dragunov (rifle, shotgun, reloads)
- **InMotionAudio**: Sinister Textures 1, The Forest, Wood (dungeon ambience, forest, wood impacts)
- **Justsoundeffects**: Gore Mini Pack, Melee Weapons, Steampunk Gadgets (hits, blocks, deaths, loot drops, steam)
- **Pole Position Production**: Dan Wesson .445 SuperMag, The Warfare 2 Library, Wind In Trees (revolver, pistol, automatic fire, wind)
- **Stefano Cremona**: Rivers, Streams, Creeks (river)

The footsteps and wading sounds (`assets/sfx/footsteps/`) are layered by `tools/sfx_pipeline/build_footsteps.js` from recordings in the same bundle, by BluezoneCorp (stone), InMotionAudio (corn, wood, water), Justsoundeffects (water), Mechanical Wave (boot thud), Pole Position Production (metal), Sonic Bat (rock, twigs, wood), TheWorkRoom Audio Post (wet neoprene, for mud) and Wavemotion (skis on snow, for snow and sand).

The railway sounds (`assets/sfx/rail/`) are cut by `tools/sfx_pipeline/build_rail.js` from recordings in the same bundle by InMotionAudio (train interior), Jake Fielding (doors, brakes) and Pole Position Production (steam whistle).

### CC0 boss sounds

Cut from CC0 (public domain) packs on [OpenGameArt](https://opengameart.org), credited anyway; `tools/sfx_pipeline/fetch_cc0.js` lists the files:

- **JaggedStone**: [Magic Spell SFX](https://opengameart.org/content/magic-spell-sfx) (spell casts)
- **qubodup**: [3 Dark Magic Spells](https://opengameart.org/content/3-dark-magic-spells), [Energy Drain](https://opengameart.org/content/energy-drain), [Sand Spell](https://opengameart.org/content/sand-spell), [Earth Element Magic Spell](https://opengameart.org/content/earth-element-magic-spell), [Ghost Monster Voice](https://opengameart.org/content/ghost-monster-voice-moaning-growling), [Wind, hit, time morph](https://opengameart.org/content/wind-hit-time-morph) (void casts, beam, sand, moans, whooshes)
- **Bart**: [Ice spells](https://opengameart.org/content/ice-spells); **artisticdude**: [Freeze Spell](https://opengameart.org/content/freeze-spell-0); **IgnasD**: [Ice breaking/shattering](https://opengameart.org/content/ice-breakingshattering), [Portal sound](https://opengameart.org/content/portal-sound)
- **Ogrebane**: [Teleport Spell](https://opengameart.org/content/teleport-spell); **Farma**: [Ufo Beam](https://opengameart.org/content/ufo-beam) (void beam loop); **fvcalderan**: [Gravity Inverter](https://opengameart.org/content/gravity-inverter)
- **FaxCorp**: [Electricity Game Sound Pack](https://opengameart.org/content/electricity-game-sound-pack); **Kenney**: [Sci-Fi Sounds](https://opengameart.org/content/sci-fi-sounds) (heavy impacts)
- **rubberduck**: [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), [80 CC0 creature SFX #2](https://opengameart.org/content/80-cc0-creture-sfx-2) (fire spells, roars); **trazzz123**: [CC0 Deep Monster Roar](https://opengameart.org/content/cc0-deep-monster-roar)

### Warcraft III sounds

`assets/sfx/ui/not_enough_mana.ogg` is the Human "Not enough mana" warning from **Warcraft III** (Blizzard Entertainment), a placeholder that will be replaced.

`assets/sfx/aurelia/` and `assets/sfx/wc3/` hold spell, combat, unit and interface sounds from **Warcraft III: Reforged** (Blizzard Entertainment), as do the forest and eerie_tunnel loops in `assets/sfx/ambience/` and the demon rune textures in `assets/textures/aurelia_arena/`. They're pulled from a local install by `tools/mdx_pipeline/wc3_sounds.js` and `wc3_library.js` (`aurelia_sounds.json` and `wc3_library.json` list each file's source). Placeholders, to be replaced.

## Tools

- [war3-model](https://github.com/4eb0da/war3-model) by 4eb0da, used by the MDX-to-glTF converter in `tools/mdx_pipeline/`
- [gl-matrix](https://glmatrix.net)
