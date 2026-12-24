# WC3 asset replacement list

The plan for replacing the Warcraft III and Hive Workshop assets. The full list, model by model with what uses each one, is [WC3_Asset_Audit.md](WC3_Asset_Audit.md), which a script regenerates.

## Status, 2026-12-24

| | Still used by the game | In the project but used by nothing |
|---|---|---|
| Enemies, bosses, item models | 34 | 18 |
| Map doodads | 13 | 328 |
| Ground textures | 0 | 209 |
| Sounds | about 114, plus 2 ambience loops and 1 warning voice | not separated |
| Aurelia's arena rune textures | 8 | 0 |

- **Done:** every rock, spire, stalagmite and stone arch (65 models) is now one of our 27 (`build_rocks.py`). Logs, stumps, bones, craters, geysers and ground cracks followed the same day (19 models, `build_trees.py`, `build_bones.py`, `build_rocks.py`). Coral, shells, seaweed and wrecks too (15 models, `build_coast.py`, `build_wrecks.py`), and ruins, columns, obelisks and graves (25 models, `build_ruins.py`). Trees, bushes and plants were done on 2026-12-05.
- **Dungeon furniture** (19 models) followed: `build_dungeon.py`.
- **Enemies are not a one-for-one job.** The user designs new monsters around a purpose in the world, so section 1 records what each old model is and is not a to-do list. The Directorate soldiers and the Veilborne no longer use WC3 models (part of that is another session's work, not committed yet).
- **City props** go style by style with the city redesign: Downtown and Harbor are done, the others follow.
- **Map props are all done** (mushrooms 2026-12-24, `build_fungi.py`) and the old ones deleted, the Memory Nexus's too (rebuilt 2026-12-24, `build_nexus.py`). Next: enemies, bosses and items, each designed with the user.
- **Unused files** can be deleted once the user agrees. Textures are shared between folders, so check references first.

The sections below are from 2026-12-06 and their counts are out of date.

Legend: **Facet** = facet_kit humanoid/creature engine. **Kit** = aether_kit prop/doodad pipeline. **Gen** = a procedural generator with seeds (like RockMesh) instead of one-off meshes. **IP** = a recognisable Blizzard character or another franchise's character; replace these first before a wider release.

---

## 1. Enemies and bosses (46)

### Unchartered (bandits / raiders), 10
| Enemy | Current WC3 model | New model |
|---|---|---|
| Brigand | Better Bandits `brigand` | Facet bandit, sword + buckler variant |
| Cutthroat | Better Bandits `banditrouge_dualwield` | Facet bandit, hooded, twin daggers |
| Enforcer | Better Bandits `Enforcer` | Facet bandit heavy, brigandine, maul |
| Javelineer | Better Bandits `banditspearthrower` | Facet bandit, javelin quiver |
| Chieftain | Better Bandits `BanditLord` | Facet bandit leader, fur mantle, trophies |
| Turncloak | `hoodeddualwieldlionheartcaptain` | Facet deserter: defaced Directorate plate, hood |
| Sea Dog | `Oldseadog` | Facet sailor: coat, cutlass, peg/hook |
| Grunt | Blizzard `grunt` | Facet orc grunt (reuse `facet_orc_grunt`, bandit gear) |
| Peon | Blizzard `peon` | Facet orc runt (reuse `facet_orc_runt`) |
| Berserker | Blizzard `headhunter` | Facet troll-like berserker (new lanky rig) or orc dual-axe |

### Directorate (soldiers), 7
| Enemy | Current | New model |
|---|---|---|
| Legionary | `EliteSoldier` | Facet Directorate soldier, sword + tower shield |
| Pikeman | `EliteSpearSoldier` | Facet Directorate soldier, pike |
| Duelist | `EliteDualWieldSoldier` | Facet Directorate soldier, light plate, twin blades |
| Rifleman | Blizzard `rifleman` | Facet Directorate soldier, long rifle + bandolier |
| Captain | `VeteranCaptain` | Facet officer, cape, plumed helm |
| Justicar | `HeroPaladinCaptainHammer` | Facet heavy plate, warhammer |
| Adjudicator | `heropaladin` (Omniknight) | Facet heavy plate, robed tabard, censer/hammer |

### Synod (mages / constructs), 8
| Enemy | Current | New model |
|---|---|---|
| Arcanist | `DraeneiMage` | Facet mage, robes, staff |
| Frost Adept | `WinterMage2.0` (+ EvilJaina clips retargeted) | Facet frost mage, fur-lined robes |
| Exarch | `ExarchCandace` | Facet high mage, tall collar, floating crystals |
| Vindicator | `Arator_Midnights` (**IP**: Arator) | Facet paladin-mage, gilded plate |
| Gilded Sentinel | `Mightytutatis` | Construct: gold-plated guardian statue |
| Warden Golem | `dalarangolem` | Construct: stone/arcane golem, purple runes |
| Aether Golem | `hegolem` | Same golem rig, blue crystal variant |
| Ember Golem | `bloodgolem` | Same golem rig, red/ember variant |

One golem rig + three material variants covers all three golems.

### Hollowed (undead), 4
| Enemy | Current | New model |
|---|---|---|
| Shambler | `Zombie footman` | Facet Hollowed, half-unmade footman (fits Remnant style) |
| Ghoul | Blizzard `ghoul` | Facet Hollowed quadruped-ish crawler, long claws |
| Crypt Fiend | Blizzard `cryptfiend` | New insectoid rig: Hollowed spider-thing |
| Abomination | Blizzard `abomination` | Large Facet Hollowed: stitched bulk, hook |

Ghoul is also the Undead Ally / Shade body, so it needs a minion-tinted variant.

### Legion (demons), 5
| Enemy | Current | New model |
|---|---|---|
| Infernal | Blizzard `infernal` | Construct: molten rock golem (shares golem rig) |
| Doom Guard | Blizzard `doomguard` | Large winged demon rig |
| Dreadknight | `Dreadknight` (Nathrezim) | Winged demon knight (shares Doom Guard rig, armoured) |
| Dread Matron | `DreadLordJaina` (**IP**: Jaina) | Female winged demon caster |
| Threshold Knight | `Teron_Gorefiend` (**IP**: Teron) | Facet death knight, spectral horse optional |

### Veilborne, 5
| Enemy | Current | New model |
|---|---|---|
| Cantor | `POTDV2` (Priestess of the Damned) | Facet veiled priestess |
| Heretic | `satyrheretic` | Goat-legged rig (digitigrade), horns |
| Mindbender | `mindbender` | Tentacle-faced caster, new head on Facet body |
| Faerie Dragon | Blizzard `faeriedragon` | Small flying dragon rig, butterfly wings |
| Destroyer | Blizzard `obsidianstatue` (two forms) | Statue rig with transform: obsidian golem -> winged form |

### Bosses / pinnacles, 7
| Boss | Current | New model |
|---|---|---|
| Ataras | `Anubis` | Jackal-headed god (Facet body + new head, staff) |
| Aurelia's Fire Golem | `Fire_Golem` | Golem rig, fire variant |
| Lord of the Elements | `Progenitor1` | Elemental titan, four-element body parts |
| Xalatath, the Void Herald | `xalatath` (**IP**: WoW) | Rename + new void herald model |
| Nyxareth, the Lightless | `darknessdragon` | Large dragon rig (shares Faerie Dragon skeleton, scaled) |
| The Sealed King | `Shio_Bleach_Yhwach` (**IP**: Bleach) | New king model (already flagged placeholder) |
| The Sealed King, awakened | `Yhwach_Almighty` (**IP**: Bleach) | Transformed form of the above |

### Unused WC3 models (delete, don't replace)
- `ChimaerusModel.tscn`, `ChromatusModel.tscn`: no definition loads them.
- `AureliaModel.tscn` (EvilJaina): Aurelia uses `FacetAureliaModel`; EvilJaina stays only while the Frost Adept retargets its clips.
- `LootHelmet/LootGloves/LootBoots.tscn` (WC3 inventory items): no script loads them; the kit Plate/Brigandine/Padded drops replaced them.

### New rigs this needs
Most of the 46 fit the Facet humanoid. The rest need **7 new skeletons**: golem (6 users), large winged demon (2), dragon (2), insectoid crypt fiend, digitigrade satyr, transforming statue, elemental titan.

---

## 2. Doodads (209 placed, ~75 new models/kits)

### Rocks, arches and spires: DONE 2026-12-24 (except Coralarch0 and the ice)
One rock generator with per-biome material and shape presets replaces:
- Rocks: Ashenrock (4), Felwoodrock (3), BarrensRocks (6), RuinsRock (4), Undergoundrock (4), Dungeonrock (3), OutlandRock (4), OutlandMagmarock (3), NorthRocks (2), IceSnowrock (2), IceRock2, Rubblerock (2), Stone (2)
- Arches: Arockarch, Brockarch, Crockarch, Grockarch, Nrockarch, OutlandRockarch, Coralarch0
- Spires/pillars: BarrensSpires (4), BarrensSpiressmall (2), RuinsSpires (2), OutlandSpires (2), Rockpillar (2), Dungeon/Underground stalagmites (6)
- Ice: Glacier0, Iceblock (2), NorthIceclaw (2)

### City (53): Kit
- Buildings (13): Citybuildinglarge0, Citybuildingrow0-2, Citybuildingsmall00-02, Morecitybuilding0/1/8/9/10, Grainwarehouse. Best done as a modular building kit (walls, roofs, timber frames) rather than 13 meshes.
- Landmarks (8): Cathedral, Cityclocktower, Citymaintower, Magetower, Arcaneobservatory, Tavern, Goblinshipyard, CityFountain
- Statues/monuments (4): CityStatue, Knightstatuea, Statuekingterenas (**IP**: Terenas), CityOblisk
- Market (4): Marketstalllarge, Marketstallsmall, Marketitemproduce, Merchant
- Street furniture (7): Citystonebench, Citywoodbench, Lanternpost, Crystallamp, Flowerbedstraight, Pottedplant, BannerLong
- Cargo (10): Barrelsunit, Crates0/1, Cratesunit, Emptycrates0-2, Haycart, Wheelbarrel, Minecart
- Harbour/industrial (7): Pier, Piertrashed, SewerPipeLargeCurve01, SewerPipeLargeStraight01, WoodDebris01/02, WoodDebrisBarrels01

### Dungeon (27): Kit
- Furniture: Bench, Chair, Table, Tablenchair, Bookshelf, Bookshelfwall
- Torture: Ironmaiden, Torturetable, Chain0, Chainpost
- Lighting: Brazier0, Torchhuman0
- Structure: Dungeonarchway1, Supportbeam, Sewerwallpipes0/1, Dungeonobilisk
- Clutter: Junkpile0/1, Treasurepile0, Minecart (share city Minecart)
- Features: CaveFierycrator (share volcanic craters)
- Rocks/stalagmites: Gen (above)

### Ruins and coast (33): Kit + Gen
- Architecture: Ruinsarchwaybroken00, Sruinarch, Ruinsobelisk0, Ruinspillar0/3, Statue0, Statuebroken0, CliffrubbleSingle0
- DONE 2026-12-24, sea life: Coral0/2/4/6/8 (one coral Gen), Seaweed00/02/04, RuinsShells0/3/6
- DONE 2026-12-24, wrecks: Battleshipdestroyed, Rowboatdestroyed, Floatingplank0
- Clutter: Ruinstrash0, Firepot

### Snow (23): Kit
- Icecrown set: IcecrownStonearch, Icecrownobelisk0, Icecrownpillar0, Icetorch
- Northrend set: Northrendbrokencolumn0, Northrendgrave, Northrendobilisk, Northrendrubble0, Northrendtombstone0
- Bones: NorthBones0/5 (share desert BarrensBones)
- Camp: Firepittrashed

### Volcanic (19)
- Craters/geysers: Crator0/4, UndergroundFierycrator, Geyser0/2 (one crater Gen with lava/steam option)
- OutlandPlant0, Skull0 (giant skull)

### Deep / caves (16)
- Outlandmushroomtree0/3/6, Shroomsblue (one mushroom Gen; Grove flora style)
- Gcracks0/2 (ground crack decals, could become GroundFx)
- Undergroundobilisk

### Desert / wilds (22)
- Ruinedarch0, Ruinedchunk0/1, Ruinedwall (share ruins kit)
- BarrensBones0/4, Barrensfissure0

### Forest / bayou (16)
- Logs/stumps: Ashenhollowstump, Ashenlogangled, Ashenlogstraight, Felwoodhollowstump, Felwoodlogstraight (one log Gen; fits Grove flora)
- Ashenbrokencolumn0, Rubblestonewall0 (share ruins kit)

### Shared obelisk set
City, Dungeon, Ruins, Snow, Deep all place their own obelisk (5 models). One obelisk kit with per-biome trim replaces all five.

---

## 3. Other WC3 content (not models, for completeness)
- **Ground textures:** 210 WC3 `.dds` ground atlases in `assets/models/doodads/*/ground/`. The floor_kit bakers are already replacing these gradually.
- **Sounds:** 164 files in `assets/sfx/wc3/` plus `assets/sfx/boss/`. The user already dislikes several; prefer Sonniss/CC0/generated.
- **Spell FX:** the MdxEffect pipeline exists but nothing in the game loads it, so there is nothing to replace.

## Suggested order
1. **IP models:** Sealed King (both forms), Xalatath, Dread Matron, Threshold Knight, Vindicator, Terenas statue.
2. **Rock Gen:** removes ~60 doodads at once.
3. **Golem rig:** covers 6 enemies.
4. **Facet re-gears:** 10 Unchartered + 7 Directorate + Synod mages, all on existing Facet rigs.
5. **City modular building kit:** the largest group of doodads.
6. The remaining rigs (winged demon, dragon, insectoid, satyr, statue, titan) and the smaller doodad kits.
