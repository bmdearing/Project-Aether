# Patch Notes

Chronological log of what changed and why — bugs found, root causes,
judgment calls made without stopping to ask. `DEVELOPMENT.md` describes the
project as it stands today; this file is the history of how it got
there. Most recent first.

---

## 2026-12-24 — Release 0.20: loot pickups and the version label

- **Found by the tests:** a smashed barrel could fail to drop its elixir, oil or potion, with a script error.
  Same cause as the chests earlier today: a preloaded pickup scene caught in a script cycle is empty.
- **Fixed** for barrels, enemies and meteors, which now use `LootPickup.create()` too.
- **Coins** had the same fault: a chest could open and drop nothing, and going back through a portal could lose the
  loot on the ground and the way out. They now come from `GoldPickup.create()`.
- The title screen shows v0.20.0 instead of v4.23.

---

## 2026-12-24 — Area banners grouped

- Area banners that would have followed one another now share one. Travelling to Trevinstir shows its
  name once, with the Wytchlands on a line below.

---

## 2026-12-24 — Work from ChatGPT, reviewed and added

Made in the project folder but never committed. Each part is its own commit.

- **Aurelia:** a new model in red regalia with streaming wings, her own cast poses, and a glide: she closes
  in and circles you between casts (move speed 2.6 to 5.6, size 1.4 to 1.6).
- **Directorate:** all eight soldiers share one look, masked and in dark plate, officers in red. The four orcs
  have new faces and colours.
- **Dragons** lead a strafing player, crouch before a pounce and land with weight. They aim the pounce before the
  warning shows, so a dodge after it still works.
- **Title screen:** two soldiers in a lamplit tent by the lake while things watch from the pines.
- **Spells and guns:** cast sounds for 15 spells, new gun sounds played centred, smoother lightning.
- **Greatswords:** the Zweihander gets its own Montante moveset; Halfsword gets its own clips, one hand on the blade.
- **Two creatures, not spawned anywhere yet:** the Crownthorn Stag and the Maw Reaver.
- **Checked:** Aurelia, dragon, drops, moveset, viewmodel, audio and material tests pass. Not played by hand.

---

## 2026-12-24 — Start in Trevinstir, the Nexus at level 20

- **Start:** new Campaign characters begin in Trevinstir's courtyard. The Wytchlands round it are now
  Area Level 1, the Meager Realms 5 and the Halan Vale 9; other regions are unchanged. The easy first
  fights stand just outside the city.
- **Travel tip:** the World Map says that clicking any land travels there. It also names the region that
  suits your level, and a banner tells you when that changes.
- **Reality Engine:** its missing part falls at level 20 instead of 65. Its Figments climb from Area Level
  19 to 67, then open Tier 1. A character who is already past 20 starts nearer their own level.
- Campaign characters no longer find Tier 1 Figments in the open world before the last Depth is cleared.
- **On the road** (found uncommitted, reviewed and added): sites and camps along the way, fights
  between other groups, more packs off the roads, dressed travellers, and errands, a general store, an inn
  and an apothecary in the towns' squares.

---

## 2026-12-24 — The Escapement, the first quest item

- In the Campaign the Reality Engine now stands frozen and dark, with an empty socket in its floor lens.
- At level 65 its missing part falls somewhere in the Memory Nexus and waits there, ticking, until found.
  Fitting it in the lens starts the Engine for good. Characters in Fragmented Reality are not affected.
- New `QuestItems` for this and later quest items; carried ones are named in the inventory.
- The working Engine now has the part turning in its lens.

---

## 2026-12-24 — Frozen Crypt rebuilt

- A seam of frozen Aether light runs along the floor from the entrance to the boss's room, where a king
  stands dead on his feet behind split ice, a guard on either side.
- Rooms get three new wall scenes in turn: a row of frozen guards, two coffins under a shelf of grave
  goods, and a frozen seep with a chest caught in it.
- The boss waits in the middle of its room and there is no altar, as in the Dungeon maps.
- **Checked:** map sweep (6 maps) and `test_journeys` pass. Not played by hand.

---

## 2026-12-24 — Snow maps rebuilt

- **Frostwood:** hanging lanterns lead past a loaded sled, a smokehouse and a loggers' pitch to a log
  hunting lodge behind the boss.
- **Taiga:** wayside shrines lead past a sleigh, an alarm bell and a burial ground to a stave church.
- **Tundra:** burning drums lead past an expedition's tents, radio mast and ice drill to a giant
  mammoth being cut from the ice.
- **Glacier Pass:** a guide rope leads past ice cutters, a bronze hand and great wheels to a bronze
  colossus waist-deep in the glacier, its core still alight.
- **Boss:** fights before the landmark on level ground, as on the other rebuilt maps.
- **Test:** `test_journeys` accepts two spans instead of three; a league site on a short way through
  Glacier Pass leaves room for no more.
- **Checked:** map sweep (5 maps of each style), landmark and climbing tests pass. Not played by hand.

---

## 2026-12-24 — The great crystal is the Reality Engine

- **Asked for:** the device should work from the new crystal on the raised floor.
- The small old device is gone. The ring and its crystal now are the Reality Engine: the crystal shines down onto a lens in the floor, and you choose Figments from there.
- Step up to the lens and it wakes: gimbals spin faster, the beam brightens, the ring's torn pieces draw in. Opening the menu makes it flare. Everything the device could do works as before.

---

## 2026-12-24 — Dungeon and Deep maps rebuilt

- **Boss rooms:** each has one big thing at its back. Cellblock a vault door torn off from inside,
  Foundry Pit a blast furnace, Undercroft an archive engine, Caves a split geode, Underground Sea
  a wrecked submarine, Mine a tunnel borer.
- **The way there:** a lit drain, a runnel of molten iron, a carpet, lamp stakes, way-lamps, a rail track.
- **Rooms:** 18 new wall scenes (cells, a surgery, a steam hammer, specimen cabinets, a pump engine and more),
  three per map, taken in turn. Fewer loose props against the walls.
- **Changed:** on these maps the boss waits in the middle of its room and there is no altar.
  Cellblock rooms are a little larger (13.5 to 17 m, was 12 to 15) so a scene fits beside a pack.
- **Judgment calls:** all themes; the molten runnel does no damage.
- **Checked:** map sweep and journey tests pass on the six maps, and the journey test on the 17 outdoor ones. Not played by hand.

---

## 2026-12-24 — Memory Nexus rebuilt without Warcraft III assets

- **Asked for:** redesign the Memory Nexus, lose the Warcraft III assets, keep its colours.
- **New:** 37 own models. The Reality Engine stands inside a broken ring; traders work under a colonnade; the stash and Slate benches sit in a curved archive; all ten crafting stations have a real model instead of a black box; portals get frames and a clock that runs backward. Archways name each platform.
- **The void:** places from the world (lighthouse, gothic house, observatory, carousel, a train and more) drift on islands chained to the platforms.
- **Colours:** first tries with the town's stone and iron textures didn't match, so the Nexus has its own marble, gold, blued steel and blue glass, set to the old floor's tones.
- **Moved:** shops, stash and benches stand in two arcs, closer together, so each prompt reaches a little less far. The portal back stands beside the clock.
- **Judgment calls:** the Lenscrafter is now a clockwork artisan; the choice of remembered places.
- **Fixed on the way:** hard edges in the nebula (its noise broke on the Forward+ renderer, so the cloud pattern has changed), and motes that were drawn far larger than set.
- **Deleted:** the last Warcraft III map props (17 used models, 1 unused) and their marble. They stay in the git history.
- **Checked:** hub, portal, town portal and Lens tests pass; a player-sized body can walk to every shop, station and portal.

---

## 2026-12-24 — Coast maps rebuilt

- **Beach:** red flags mark a cleared lane past washed-up mines, a diving bell and a salvage camp
  to a stranded submarine behind the boss.
- **Shore:** a hand rope on storm-lamp posts leads past a signal mast and a lifeboat shed to a lighthouse.
- **Ocean:** channel beacons lead past a downed flying boat and a divers' raft to a sea fort on legs.
- **Tropical Island:** torches and flags lead past canoes, carved posts and stilt huts to a longhouse.
- **Volcanic Island:** a ropeway of ore buckets leads past capped vents to a sulphur works.
- **Islands have real coastlines:** the three flooded maps no longer end in straight edges. The
  ground slopes away under water that darkens with depth, and rock stacks stand in the shallows.
- **Boss:** fights before the landmark on level ground, as in the Desert.
- **Checked:** map sweep (5-6 maps of each Coast style), landmark, climbing and v4.73 tests pass.
  The new pieces cost under 0.5 ms a frame at the boss. Not played by hand.

---

## 2026-12-24 — Farmland west of Trevinstir

- **Asked for:** "Farmland, west first", to fill the eerie empty ground outside the town.
- Walk out of the west streets and you now pass the last cottages with their kitchen gardens, then fields of wheat, maize, sunflowers and cabbages along cart tracks, an orchard, fenced pastures and two farmsteads. Past the last field it thins into dry scrub with a few oil pumps.
- The ground there is dry grassland instead of cracked desert, with real grass between the fields.
- **Judgment calls:** wind pumps and pipes explain the green in a desert. Crops are scenery: you walk through them and can't harvest them.
- **Not done yet:** the other sides of the city, farm workers, animals and carts.
- **Fixed on the way:** the town photo tool was hiding the grass in every picture it took.

---

## 2026-12-24 — First-person arms match your armour

- **Asked for:** "Match the arms".
- The arms you see while playing now wear the same armour as your character. Gloves bring their own bracer, hand plate and glove colour; body armour brings its elbow plates, mail or wide robe sleeve. They change as soon as you equip a piece.
- **Judgment calls:** first-person hands keep their moving fingers, so gauntlet finger plates show only on the full character. Hand plates are a little smaller here than on the character, to sit on the slimmer hand. Weapons that cover the hand still hide the glove.
- With no armour on, the arms look as before.

---

## 2026-12-24 — Unused Warcraft III models deleted

- **Asked for:** delete the unused Warcraft III models.
- **Deleted:** 325 models with their textures and scenes, 948 MB: every old map prop, plus the
  Destroyer and Faerie Dragon units. All of it stays in the git history.
- **Not deleted, and why:** the audit had said 359. It missed 17 models the Memory Nexus still uses
  (their paths are put together in code), and it read another session's unfinished enemy swaps as
  done. Both are now accounted for in `tools/models/wc3_audit.py`. The downloaded enemy packs
  and item pack were left whole, as they hold more than the models.
- **Checked:** no file points at a missing path; all 1,200 scenes and resources load; all 36 map
  styles, the hub, the open world and loot pass.

---

## 2026-12-24 — Forest, Wetland and Wilds maps rebuilt

- **Asked for:** the rest of the Figment maps brought up to the City standard, for 0.2.
- **How they work:** as in Desert, the boss fights before a landmark you can see from far off, and
  the way there is marked and passes places that belong to it.
- **Plains:** fences with lanterns lead past wheat, a traction engine and a well to a windmill farm.
- **Hills:** cairns lead past a shepherd's hut, a beacon and a dolmen to a king's barrow, sealed with Aether.
- **Aspen Grove:** a log flume runs overhead past loggers' shelters and steam winches to the sawmill it feeds.
- **River Valley:** a power line leads past a fisher's hut, a barge and a pump house to a dam.
- **Bayou:** violet lanterns mark the dry way past eel racks, stilt huts and a moonshiner's still to a paddle steamer run aground.
- **Jungle:** carved totems lead past a lost expedition's camp, a sunken stone head and an altar to a stepped temple.
- **Savannah:** hunt flags lead past a hide, a broken cage wagon and a skinning ground to the hunters' land-train.
- **Scrubland:** an old battlefield. Barbed wire leads past a dugout, gun pits and a burnt armoured car to a fallen war walker.
- **Trees** no longer grow between the boss and its landmark (Desert too).
- **Judgment calls:** all eight themes are mine. Ground, trees and weather are unchanged.
- **Checked:** map sweep (579 checks) and landmark test (372 checks) pass. Not played by hand.

---

## 2026-12-24 — Desert maps rebuilt

- **Asked for:** Snow, Desert and Coast Figments brought up to Downtown's standard. Desert came
  first because another session was still replacing Snow's ice.
- **Dunes:** an airship lies broken in the sand behind the boss. A tail fin, an engine, burst
  freight and a survivors' camp lead to it.
- **Badlands:** an overground aether pipeline follows the way to a 25 m drilling rig, past the
  crew's hut, pumps and tanks.
- **Mesa:** pairs of way-stones lead past digs and a shrine to a temple cut into the cliff.
- **Plateau:** a telegraph line leads past wind pumps, surveyors and a weather station to an observatory.
- **Boss:** fights before the landmark on level ground. The raised dais is gone from these maps
  unless the landmark finds no room (1 map in 40).
- **Fixed:** some Dunes maps had no secret; they now accept a slightly tighter spot. Canyons can't,
  the outcrop would block the way.
- **Checked:** map sweep (Desert 24 maps, one of every other style), new landmark test and the
  climbing test all pass. Not played by hand.

---

## 2026-12-24 — Scout's Vest and Scout's Boots have their own look

- **Asked for:** the leather pair, as the next armour variation.
- **Scout's Vest:** a short moss-green vest laced up the front over a shirt in your cloth colour, with a bandolier of brass rounds, one shoulder pad, a belt pouch, a sheathed knife and a bedroll across the back.
- **Scout's Boots:** laced ankle boots with cloth wound up to the knee.
- **Judgment calls:** the long coat and the tall turned-down boots stay with the Ranger's Coat and Strider's Boots, whose names they fit. Both looks share the Scout's Gloves. The knife and rounds are only decoration.

---

## 2026-12-24 — Own mushrooms, sea lamp and ember lily

- **Asked for:** "Do the mushrooms." The last fire pot and plant from Warcraft III went with them,
  so no map prop comes from it any more; enemies, items and sounds still do.
- **Caves:** three giant mushrooms (teal parasol, blue twin bells, violet dish on a stepped stalk),
  a man-high clump and a knee-high patch. Gills glow and slowly swell; the giants light the ground.
  Every Caves map now has at least one of each giant.
- **Underground Sea:** the fire pot became a green old lamp like a diver's helmet, in the map's sea light.
- **Volcanic Island:** the ember lily, dark leaves veined with ember and a bud lit from inside.
- **Checked:** the map tests of the three styles pass (108 checks).

---

## 2026-12-24 — Guardian's plate has its own look

- **Asked for:** armour variations, plate first.
- **Guardian's Helm:** a sallet that sweeps back over the neck, with a steel bevor closing the face and a twisted wreath in your cloth colour. The Greathelm keeps the great helm.
- **Guardian's Plate:** a fluted breastplate with a pointed lower plate, standing guards by the neck, stacked shoulder plates, round discs at the armpits, long pointed thigh plates and a cape in your colour. Warplate keeps the plain breastplate and tabard.
- **Looking down:** the top of your chest no longer shows smeared rivets and lines, or stray triangles at the belt. This applies to every set.
- **Shoulders:** faint dark ticks are gone from the Runic and Shroud shoulder pieces.
- **Judgment calls:** both plate looks share the Gauntlets and Sabatons, since there is only one of each, so the steel matches.

---

## 2026-12-24 — Pale maps switched off

- **Asked for:** no more Pale maps for now.
- **Done:** Bone Flats, Hollow Reach and The Unbuilt no longer drop or get picked at random, and are gone from the completion grid. The Figment Tree lost its Pale branch.
- **Saves:** a Pale Figment you already own still opens, points earned from Pale clears stay, and points spent on the Pale branch come back.
- **To bring them back:** empty `MapTileset.OFF_FAMILIES` and restore the branch in `FigmentTree._build()`.

---

## 2026-12-24 — Trevinstir trimmed in the west

- **Asked for:** cut West Plateau's outer edge, as the city could feel too big.
- **Changed:** its two outermost north-south streets are gone, with 247 houses. The city is about 10% narrower (2,910 buildings) and West Street now ends about 485 m from the courtyard instead of 610 m. No other building moved.
- **How:** `left_out` in the town plan removes an area after the whole city is laid out. Deleting the streets from the plan instead would have reshuffled houses all over the city.
- **Checked:** old and new bakes compared piece by piece; no road met the old edge; town portal, shops, world and railway tests pass.

---

## 2026-12-24 — Own ice replaces the Warcraft III winter props

- **Asked for:** "Do the ice props."
- **New:** three clusters of ice claws, three broken ice blocks, two glacier towers, a dead
  campfire, and for the Frozen Crypt an iron lamp holding lit shards of ice.
- **The ice** has its own look: deep blue inside, clearer where it is thin, fractures that shift
  under the surface as you walk past, frost on the edges and the map's own snow on top.
- **Glacier towers now appear.** The old glacier was listed in Glacier Pass as a wall prop, which
  that map never places. Glacier Pass and Tundra each get both towers, once per map.
- **Checked:** the map tests of all five changed winter styles pass (211 checks).
- **Judgment call:** the old brazier with skulls became a plain iron lamp.

---

## 2026-12-24 — Shroud and Runic armour on your character

- **Asked for:** the last two armour sets, both at once.
- **Shroud** (Evasion + Ward): a deep hood and a face wrap, a long torn cloak, a cape over strapped dark leather, bound grips and boots, and violet Aether vials at the belt. The wrap and sash take your cloth colour.
- **Runic** (Armour + Ward): blued plate cut with glowing runes, a closed helm with a T-shaped opening, an Aether core in the breastplate, and cloth skirts in your colour.
- **Glow:** runes and Aether crystals now give off their own light on every set, so the robe's crystals glow too.
- **Judgment calls:** the Cowl has its own hood now, so only the Scout's Hood still uses the one from character creation. The Runic Helm hides hair and beard.

---

## 2026-12-24 — Park rebuilt

- **Asked for:** the Park, the last City map to redo.
- **Built:** a Victorian public park inside railings, with a street of houses all round it. A paved promenade lined with trees, lamps and benches curves from the gates, over the stream on an iron footbridge, round a fountain and up a flight of steps to a great palm house, where the boss waits. Side walks lead to a carousel, a bandstand, a tea kiosk, a brass armillary and flower beds. No Warcraft III models are left in it.
- **Judgment calls:** the way to the boss is now a walk up steps instead of a ledge climb, and the boss stands on a flat paved court instead of a mound. The gates stay shut. Being above a stream (a bridge, a jump) no longer slows you as if wading, on every map.
- **Found while testing:** the first bridge was narrower than the promenade and the steps ended in a 14 cm lip; both caught by walking a player-sized body along it.
- **Checked:** the promenade walked end to end on 5 parks, three lines each; 9 Park maps and one map of every other style build and path correctly; frame cost about the same as Downtown.

---

## 2026-12-24 — Holes in cave walls

- **Asked for:** fix the pillar in the Mine you could see through.
- **Cause:** every cave style had them. Each rock triangle guessed which way to face from one
  point of the wall, and at sharp corners guessed wrong, so it was invisible from the cave. Thin
  rock was also carved so deep that its two sides crossed.
- **Fixed:** the faces keep the wall's own order, and pillars, thin walls and sharp corners are
  carved no deeper than the rock allows, so they look a little smoother.
- **Checked:** sight rays at the walls of the Mine, Caves and Underground Sea: 155 saw through on
  12 maps before; 1 of about 650,000 on 48 maps now. 105 map checks pass. Costs about
  0.15 s when a cave map is built.

---

## 2026-12-24 — Brigandine on your character

- **Asked for:** the Brigandine as the fourth armour set.
- **Built:** a cloth vest in your colour with rows of rivets holding the plates inside, over a mail shirt and collar; steel shoulders; bracers and greaves of steel strips on leather; mitts with a steel back plate; steel knees. The flying cap with goggles gains steel bands.
- **Judgment calls:** the banded cap now shows for the Ranger's Cap, since that is an Armour + Evasion helmet; the plain leather cap is kept in the leather set for a later variation. The steel is duller than the plate set's.

---

## 2026-12-24 — Robes on your character

- **Asked for:** the Ward robes as the third armour set.
- **Built:** a long split robe with wide sleeves in your cloth colour, a dark mantle with a standing collar, a pale stole with diamond marks, and an Aether crystal in a brass clasp; a gold circlet with a crystal; linen hand wraps with bare fingers; slippers with wrapped shins.
- **Judgment calls:** the circlet leaves hair and beard showing. The robe ends at the shin and is split at the front and sides so running and lunging don't tear it. The Shroud, Runic Plate and other mixed Ward pieces wait for their own sets.
- **Correction:** the Ranger's Cap, which got the flying cap with the leather set, is an Armour + Evasion helmet, not pure Evasion.

---

## 2026-12-24 — Our own furniture in the dungeons

- **Asked for:** the props of the Dungeon tileset.
- **Built:** 21 models (`build_dungeon.py`) in place of the 19 Warcraft III ones, plus nine of our
  yard and foundry pieces. *Undercroft:* a wall of books with a ladder, bookcase, reading tables,
  chairs, a chained book, violet crystal lamps. *Cellblock:* an iron coffin worked by steam,
  shackle post, hanging cage, bunks, bench, restraint table, chains, refuse, caged lamps.
  *Foundry Pit:* pipes, a pressure drum, crucible, ingots, tools, scrap, coal braziers. *Mine:*
  timber sets, a pump, lumber, ore carts and heaps, crates, lanterns. The brazier also stands in
  the Caves and in the Darkness Dragon's light wells.
- **Fixed on the way:** wide props against a wall could run through the corner of a room. The Mine's
  wall props never appeared, because caverns ignored them; they now line the rock there.
- **Checked:** 144 map checks over the four dungeons and the Caves, 26 checks of the Darkness
  Dragon fight, and pictures of the props standing in the maps.
- **Judgment calls:** the torture props left the Foundry Pit for a working foundry's gear. The
  Undercroft's braziers became crystal lamps; its light keeps its cool white.
- **Seen, not touched:** a cave pillar in the Mine can have a hole you see the far wall through.

---

## 2026-12-24 — Leather armour on your character

- **Asked for:** the Evasion leathers as the second armour set.
- **Built:** a split-tailed leather coat with shoulder pieces, two extra plates on the left arm, belt with pouches, shoulder strap and scarf; strapped bracers and gloves; turned-down boots with knee pads; a flying cap with goggles pushed up. The scarf and sleeves take your cloth colour.
- **Judgment calls:** Scout's Vest and Ranger's Coat share one model for now, as do Scout's and Strider's Boots; variations will split them. The Scout's Hood keeps the cloth hood from character creation. The cap leaves the face and beard showing.
- **Also fixed:** looking straight down in a set's chest piece no longer shows the shirt's cloth at the waist.

---

## 2026-12-24 — Waiting, sleeping and a day counter

- **Asked for:** a sleep and a wait mechanic, for timed encounters. User ruling: sleeping
  restocks shops.
- **Built:** press U in a quiet spot of the open world to wait until dawn, noon, dusk or
  midnight. A bed (2 Silver) does the same and restores Life and Mana, gives Rested (10% more
  Experience for 20 minutes), restocks the Gear Shop and resets what towns pay. The world now
  counts days, saved with the character.
- **Decided:** a bed costs more than the Gear Shop's Reroll Stock (150 Copper), so sleeping is
  not the cheap reroll (user). Waiting gives nothing but the hour, and skipped hours never roll a meteor.
- **Checked:** new `test_rest` (14 checks), the shop, consumables, meteor and world tests,
  and pictures of the screens.
- **Judgment calls:** the U key, the bed's price, Rested's size and length, and that sleeping
  resets town demand as well as stock.
- **Left:** the inn's "Take a Bed" button sits in the town shops' code, which is not committed
  yet; Holdings have no beds until they can be owned.

## 2026-12-24 — Hidden crypts under unmarked ruins

- **Asked for:** random ruin arrangements in the open world, unmarked, with a good chest that is
  not a strongbox; then a crypt downstairs for the chest; then to hide them better.
- **Built:** about 1,170 ruins across the world in six layouts (avenue, court, hall, graves,
  gate, obelisks), each varied and in the local stone. A two-leaved slab lies flush with the
  ground under the grass or snow, among look-alike paving; only its carved diamonds tell it
  apart, and the prompt shows within 2 m. E heaves it aside. Stairs lead to one of two rooms, a
  pillared chapel or a gallery of burial shelves, with a gilded chest at the end.
- **The chest:** as rich as a Figment's secret hoard (three times the rolls, better rarity), at the
  region's Area Level, no guardians, opened once per character. Not on the map or minimap.
- **Checked:** walked down to the chest and back out in all six layouts; the opened chest survives
  leaving and saving; no measurable difference in frame time walking up to a ruin (opening one
  costs a single 20-40 ms frame). World, creature, critter and shrine tests pass.
- **Judgment calls:** the crypt is one small room dug into the open world, not a separate zone as
  ruled for caves and dungeons; it is only built when the slab is moved. Numbers are placeholders.

## 2026-12-24 — Ruins, columns and obelisks

- **Asked for:** our own ruins, columns and obelisks in place of the Warcraft III ones.
- **Built:** 17 models in one style of masonry: four columns, two obelisks, three doorway
  arches, two wall pieces, a statue of a veiled warden and its broken twin, a grave, a
  tombstone and two rubble heaps. They take each map's own stone colour, like the rocks.
  They replace 25 old models on 19 map styles and in Aurelia's and the Sand arena. Beach,
  Tropical Island and Glacier Pass use our natural rock arches instead.
- **Changed:** rocks and ruins in dungeons no longer show the wall's brick pattern on their
  stone.
- **Found:** open-field maps never place doorway arches or wall props, so the ruins listed as
  such for the forests, Dunes, Tundra and Jungle do not appear there. The old ones never did.
- **Checked:** the map sweep on 19 styles (two seeds each) passes except one Plains map whose
  Vault the path does not reach; it fails the same with the old props and with none. Pictures
  from the Undercroft, Cellblock, Frozen Crypt, Jungle and Underground Sea.
- **Judgment calls:** all ruins come from one lost people, whose mark is a diamond on a straight
  channel; only the obelisks still glow violet with Aether. The names and the idea are
  placeholders.

## 2026-12-24 — Coral, shells, seaweed and shipwrecks

- **Asked for:** the Warcraft III coast props replaced (the ruins are another session's).
- **Built:** 19 models: six corals, a coral arch, eelgrass, bladder wrack, a kelp heap, three
  shells, a rusted iron bow, a wooden hull's ribs, a rowboat, spilled cargo, driftwood and
  flotsam. They replace 15 old models on Beach, Ocean, Shore, Tropical Island, Volcanic Island
  and the Underground Sea. Open-world beaches also get driftwood, kelp, shells and flotsam.
- **Decided:** the two big wrecks are `landmarks`, placed once per map before the loose props,
  because the ordinary scatter almost never found room for them.
- **Checked:** the map sweep on all six styles (two seeds each), the world test, model budgets,
  and pictures of the props on Ocean, Shore and Tropical Island and on one open-world beach.
  No pictures of Beach, Volcanic Island or the Underground Sea.
- **Judgment calls:** the cold Shore no longer has coral (kelp instead); how much washes up on
  open-world beaches; the coral arch can be walked through.

## 2026-12-24 — Swamp air, and the bog set in the bayou Figment

- **Asked for:** use the swamp and bog set in Figments too, and experiment with
  environment shaders.
- **Built:** the bayou Figment map grows cypresses, willows, stilt trees, snags, logs, knees,
  tussocks and bog plants in place of its broadleaf trees and its last two Warcraft III props.
  `SwampAir`: drifting ground mist with sunbeams, and marsh lights over the water at night,
  in the bayou and jungle, both as Figments and in the open world. Moss and pool shaders are
  now set at import, so every scene that uses the models has them.
- **Decided:** a full-screen pass instead of the engine's volumetric fog, which is off in the
  open world. Mist stays off the first metres round the player, so close fights read clearly.
- **Checked:** pictures at dawn, noon, in rain and at night in both places; the map sweep on
  bayou and jungle (two seeds each) and the world test. The air costs about 0.3 to 1 ms a frame in
  the Figment and 1.1 to 1.3 ms in the open world at 1280x720. Not tried on the OpenGL fallback;
  no jungle pictures taken.
- **Judgment calls:** how thick the mist is by the hour, how many marsh lights there are and
  that they are only for show, and the jungle's thinner share.

## 2026-12-24 — Logs, stumps, bones and craters

- **Asked for:** the next group of Warcraft III props replaced.
- **Built:** 19 models: four fallen logs and two stumps, five skeletons and skulls, three lava craters, two hot-spring geysers, a fissure and two cracks glowing with Aether. In place on 19 map styles; the lava, spring water and Aether move.
- **Judgment calls:** the cracks and fissure are low enough to walk over; bones keep their own ivory colour and take half the usual snow, or they vanish in it.

## 2026-12-24 — Residence rebuilt

- **Asked for:** Residence next, after approving Trainyard.
- **Built:** 18 models: the crescent behind the boss, six townhouses, mansion block, school, bell tower, garden square, bandstand, tree bed, washing lines, letterbox, pram, bicycle, dustbins. The Victorian houses and some Trevinstir rows and villa stand among them. No Warcraft III props are left on the map.
- **Layout:** the way to the boss is a boulevard of trees; side streets are narrow, with washing overhead; every map keeps a garden square or bandstand.
- **Fixed:** props that found no room stayed at the map's middle for a frame, and enemies' paths could be worked out around them (all maps). Corner houses no longer cut into each other's bay windows (all city maps with an avenue).
- **Judgment calls:** one city's architecture only, so the regional houses (desert, norse and so on) stay out; doors are shut; the crescent's garden can't be entered; maps are larger and streets wider than before.

## 2026-12-24 — Trainyard rebuilt

- **Asked for:** Trainyard next, after approving Harbor.
- **Built:** 19 models (roundhouse, turntable and its tracks, engine, four wagons, signal gantry, goods shed, engine works, signal box, yardmaster's office, coaling tower, water tower, buffers, points levers, semaphore, wheelsets). No Warcraft III props are left on the map.
- **Layout:** the way to the boss is a main line three tracks wide with wagons standing as cover on the outer two; side streets keep one track. Tracks curve round corners instead of crossing square.
- **Fixed while building:** the hidden outcrop could land on a main line crossing, as those are as wide as a square.
- **Judgment calls:** wagons can't be climbed or moved, no train runs, streets are wider and maps a little larger than before.

## 2026-12-24 — Harbor rebuilt

- **Asked for:** revisit the rest of the maps, after approving Downtown. Harbor is the second City map done.
- **Built:** 15 models (an ironclad on its slip, four bonded stores, a net loft, a cannery, a gasometer, a powerhouse, the quay wall, five kinds of quayside clutter) beside Trevinstir's ships, crane and lighthouse. No Warcraft III props are left on the map.
- **Layout:** one long quay, open to the sea from end to end. Before, the sea lay level with the cobbles, showed only at crossings, and was missing altogether when the start and the boss held the outer rows.
- **Judgment calls:** the start may be on the quay; you can't fall in or board the ships; the quay adds a few squares to some maps, so slightly more enemies there.

## 2026-12-24 — Swamps and bogs

- **Asked for:** assets for swamps and bogs.
- **Built:** 25 models (cypress, willow and stilt-rooted trees, drowned snags, logs, a stump, cypress knees, eight bog plants, three peat pools), a water shader with duckweed and a peat moss shader; the bayou in the open world grows them instead of broadleaf trees.
- **Decided:** pools carry their own bank and water, because under 1% of the bayou is under water on the map.
- **Judgment calls:** how thick the trees and pools stand, fewer giant greatwoods there (0.2 to 0.06), pools are scenery (no splashing or slowing), the bayou Figment map and the jungle are unchanged.

## 2026-12-24 — Plate armour on your character

- **Asked for:** a full plate set first, then the other armour types one at a time, then variations.
- **Built:** a great helm with a brass cross, cuirass with gorget, pauldrons and arm plates, fauld, tassets, thigh plates and tabard, gauntlets, knee cops, greaves and sabatons. Each piece appears when you equip the matching slot: on the Hero figure, in your shadow, and on your legs and waist when you look down.
- **Judgment calls:** Greathelm and Guardian's Helm share one model for now, as do Warplate and Guardian's Plate; variations will split them. The chest piece also covers upper arms and thighs. A helmet hides hair and beard. The Armour + Ward "Runic" pieces and the Brigandine wait for their own sets.
- **Unchanged:** the first-person arms, which already turned steel with plate gloves and body armour.

---

## 2026-12-24 — Continue wakes you where you logged off

- **Reported:** logged off in the Memory Nexus, woke in Trevinstir.
- **Cause:** Continue picked the scene from the game mode (Campaign = the world, Fragmented Reality = the Nexus), not from where you were. The portal pair made the other place reachable.
- **Fixed:** the save records the last place reached, in both modes, and is written on arrival. Quitting inside a map or arena resumes where you entered it from. Older saves have no record and use the old rule once.
- **Closing the window** (or Alt+F4) now saves; before, only the menu buttons did.
- **Also found:** chests, Strongboxes, the Watcher, Aether Rifts and maps re-entered by portal held an empty pickup scene (a preload caught in a script cycle), so their items never appeared, and a re-entered map lost its ground loot and its portal. Pickups now come from `LootPickup.create()`.
- **Unchanged:** respawning after death still goes by game mode.

---

## 2026-12-24 — Critters in the open world

- **Asked for:** some critters with no rewards when killed, just to fill the world.
- **Built:** deer, stag, hare, fox, crow, frog, lizard and crab, modelled and painted in code, with walking, bounding and flying done in one shader; `Critter` and `WorldCritters`.
- **Decided:** they are not enemies, so perks, quests, XP, loot and spells that seek a target ignore them; swings, shots, blasts and area spells still kill them.
- **Judgment calls:** which animals live on which ground, how many (at most about 22 near you), how close you can get, frogs, lizards and crabs drawn 1.6-1.8 times life size so they show in the grass, no animal sounds yet, open world only.

## 2026-12-24 — Falling stars and the Starborn

- **Asked for:** a rare chance at night for a meteor to strike near the player and spawn special mobs, with a new Starborn Demon made for it; then a nebula breath attack.
- **Built:** `WorldMeteors` and `Meteor` in the Campaign world; the Starborn Demon (claw rake, Star Leap, Nebula Breath) and Starborn Imp (starlight bolts), with their own models, shaders and clips. F8 calls one down in Dev mode.
- **Decided:** the meteor's path levels out and dives at the end. In a straight line to a crater beside you it comes end-on, and its tail can't be seen.
- **Judgment calls:** about one night in seven; three imps, a demon and a Champion demon; open world only, not Figments; all damage and Life numbers; loot is two currency drops, an Aether cluster and up to two items at better rarity; no gear kit, so the Starborn drop no gear of their own; leaving the fight ends it.

## 2026-12-24 — Wandering packs in the open world

- **Asked for:** randomly spawning mobs in the wilds, to grind for experience and loot.
- **Why the old ones weren't enough:** a creature range stays dead for 45 minutes and there is at most one per 400 m.
- **Built:** `WorldRoamers`. Up to three packs roam near you, one at a time comes your way, and a killed one is replaced within seconds. The ranges and their dens stay as they were.
- **Measured** standing still for 150 s, killing whatever came within 20 m: 11 kills at the start (Area Level 1), 21 outside Trevinstir (Area Level 9).
- **Judgment calls:** all rates and distances; no packs in built towns or by Holdings, rifts, stations and quest areas; smallest packs and no champions at Area Level 1.
- **Changed:** loot left 300 m behind is removed, since kills no longer run out.

---

## 2026-12-24 — Your created character in the game

- **Asked for:** the character creator's model as the model in game, and armour showing on it eventually.
- **Built:** one shared character model for the creator, the Hero panel (it showed a stand-in knight) and the world. Look down to see your legs; your body casts a shadow and walks, runs, crouches and jumps in time with the step sounds.
- **Armour, first version:** body armour changes the chest piece by type, gloves colour the cuffs, two hoods show. The rest needs models.
- **Judgment calls:** worn body armour replaces the creator's Outfit; legs keep the pace of the step sounds, so feet slide a little at full speed; the shadow holds no weapon.

---

## 2026-12-24 — Secret constellations and star shrines

- **Asked for:** secret constellations in the stars, seven shrines for them, and a bonus for attuning to one.
- **Built:** the Hound, Hammer, Open Eye, Serpent, Spindle, Tower and Lantern, each with a shrine in the open world. Find its stars in the night sky from the shrine to draw its lines, then attune.
- **Judgment calls:** the names, shapes, spots and every bonus. One attunement at a time, free to change at any found shrine. Each constellation hangs over its shrine as seen from Trevinstir; nothing in the game says so.

---

## 2026-12-23 — Gun models

- **Asked for:** the guns next.
- **Built:** all ten guns after their bench drawings, each with a gauge in the damage type's colour. Hammers and rear sights stay clear of the aimed view.
- **Decided:** one model per gun type; gunmakers and parts stay a crafting matter.
- **Changed:** the Submachine Gun is held by a wooden fore-end, not its magazine. The Machine Gun feeds from a pan on top instead of a box at the side.
- **Judgment call:** every design. Bolts, slides and magazines don't move yet, as before.
- **Fixed:** the weapon exporter no longer rewrites `0.0` as `0` in the manifest.

---

## 2026-12-23 — Caster weapon models

- **Asked for:** the caster weapons next, in the same look as the swords.
- **Built:** Staff, Wand, Spell Gauntlets, Rod, Tome, Grimoire, Talisman and Fetish. Stones are cut gems that light up in the damage type's colour.
- **Changed:** the Talisman stands up on a short grip; the old one hung under the hand, out of view. The book covers' emblems now face the player.
- **Judgment call:** every design. The Spell Gauntlet's bracer still shows past its cuff for a moment at full reach.

---

## 2026-12-23 — Greatsword recipes

- **Asked for:** one greatsword type, with recipes choosing the sword and its moveset.
- **Built:** eight recipes (Claymore, Crushing, Sundering, Headsman's, Zweihander, Warden's, Flamberge, Malice), found, forged and looted. Two new movesets, Cleave and Halfsword. The item card shows the moveset, its moves and the real stance.
- **Changed:** the Claymore weapon type is now part of Greatsword; owned ones convert on load with 16% more base damage.
- **Judgment calls:** every number. Sundering gives Armour penetration, because a greatsword never applied the Armour Shred its old line boosted. Cleave and Halfsword use shared swings until they have their own animations.

---

## 2026-12-23 — Backstabs take their own press

- **Asked for:** backstabs as deliberate as the new ripostes.
- **Now:** tap attack close behind a rank-and-file enemy to backstab; hold for a normal heavy. Swings already under way, queued or charged no longer turn into one.
- **Judgment call:** a backstab deals a riposte's damage (2.1x), whatever weapon attack came before. It used to scale with the swing (about 0.8x to 2.2x).
- The wiki's Parry and Riposte entry now describes the new rules.

---

## 2026-12-23 — Ripostes work like Souls

- **Asked for:** a parry that cancels the enemy's action for 1.5 seconds as the opening, then you move up and riposte. No attacking and riposting at once, no forced ripostes.
- **Cause:** any swing that landed on a Composure-broken enemy turned into a riposte, for 4 seconds, while the enemy could keep acting. One parry opened nothing.
- **Now:** one parry makes an enemy reel for 1.5 s, attack cancelled, knocked back a step. Tap attack up close to riposte; hold for a normal heavy. An ordinary hit uses the opening up. Swings already under way or queued stay swings.
- **Animation:** models with a parried or stagger clip play it over the whole opening; the older ones rock back on their heels and sway.
- The health bar's shatter and the red crosshair diamond follow the opening.
- **Judgment calls:** bosses and unstoppable enemies need their Composure broken first (parries drain it); a break now also stops the enemy for the 1.5 s. Parrying Ataras's thrust opens him for his 2 s stagger. Parried projectiles don't open the shooter. A riposte's damage no longer depends on which swing it came from. Backstabs are unchanged.
- **Tests:** `test_visceral` covers the opening, swings under way, heavy attacks and bosses. It used to hang: its first test left the player dashing.

---

## 2026-12-23 — Portals between Trevinstir and the Memory Nexus

- **Asked for:** a way to the Memory Nexus from Trevinstir, and back.
- **Built:** a standing portal in Trevinstir's courtyard, before the inn, and one on the Nexus's south landing. You step out in front of the other end, facing away from it. A save or warp on top of the portal lands beside it.
- **Judgment calls:** free, open from the start, and open to Fragmented Reality characters too. Continue and death still take each character to its own home: the world for Campaign, the Nexus for Fragmented Reality.

---

## 2026-12-23 — Resting poses: Greataxe, Maul, Halberd

- **Asked for:** fix the resting poses that hid the new models.
- **Changed:** all three rest upright at the right with the head in view and the flat turned to the camera (`WEAPON_RESTS` in PlayerArmRig). Swings keep their old path; the Halberd's thrust turns the wrist a little differently.
- **Tests:** the Maul joins the viewmodel motion test.

---

## 2026-12-23 — Greataxe, Maul, Spear, Volt Lance, Halberd

- **Asked for:** these five, one moveset each (Fell, Quake, Reach, Discharge, Reap from the movesets draft).
- **Built:** `tools/blender/build_twohand.py`, 2.3-4.4k triangles each with baked maps. All five replace the old models in game. Movesets themselves are not built.
- **Judgment calls:** all five designs. The Greataxe is now a single bearded blade with a back spike (was double-bitted), and the Maul a flat-faced hammer (was flanged).

---

## 2026-12-23 — Cutlass, Dagger, Athame, Mace, War Pick

- **Asked for:** the sword look is approved, keep going. Took the rest of the one-handed melee types.
- **Built:** `tools/blender/build_onehand.py`, 1.7-3.3k triangles each with baked maps. All five replace the old models in game.
- **Greatswords:** re-exported with the bevel fix, so brass and iron edges are no longer steel.
- **Judgment calls:** all five designs, and doing these types before the two-handers. The War Pick's beak stays on the strike side, as before.

---

## 2026-12-23 — Six one-handed swords

- **Asked for:** Shortsword (guard), Gladius (low), Saber (rapid), Katana (iaijutsu strike), Rapier (thrust), Estoc (readied parry).
- **Built:** `tools/blender/build_swords.py`, 2.1-4.0k triangles each with baked maps. Shortsword, Saber, Katana and Rapier replace the old flat models in game. Gladius and Estoc wait for their movesets.
- **Estoc guard (user's reference):** a long plain cross of round bars whose ends turn sideways, one toward each flat, with ball tips. It replaced a pronged guard.
- **Fixed in the shared builder:** bevelled edges took the blade's steel instead of their own metal.
- **Judgment calls:** lengths, colours, the blued Saber. `low`, `rapid`, `iaijutsu`, `thrust` and `readied_parry` as moveset ids on the Shortsword type.

---

## 2026-12-23 — Greatswords named by moveset

- **Asked for:** rename the starter "Crude Greatsword" and boil the names down to the movesets: Flamberge halfsword, Zweihander cleave, Claymore guard, Malice dancer's.
- **Renamed:** the starter is now the **Claymore**, on the new game screen too. The Whirling Greatsword style is now **Malice**, and what it crafts is named Malice.
- **Judgment call:** the twirl moveset (pirouettes, Halo cut) is taken as the dancer's. Ids are unchanged, so saves load; swords already owned keep their old name.
- **Looted greatswords:** Greatsword, Crushing Greatsword, Duelist's Greatsword and Charging Blade are all named Claymore too (user), as all four use the guard moveset. Their stats and implicits still differ, and the separate Claymore weapon type keeps its own name.
- **Not changed:** Flamberge and Zweihander still wait for their movesets.

---

## 2026-12-23 — More creatures in the open world

- **Asked for:** more mobs; nothing lived within 600 m of the start.
- **Built:** `WorldWilds.CELL` 640 to 400 m. Within 3 km of Pathis there are 100 groups instead of 44, and a straight 3 km walk has about 4 spawn instead of 2. New `STARTERS`: 2 boars at 230 m and 3 wolves at 280 m from the start, never a champion.
- **Checked:** `test_world_wilds` passes. Median frame time past the starters is 12.6 ms with creatures on or off.
- **Judgment calls:** the starters stand inside Pathis's 450 m grounds, which is fine while no town is built there. Kills remembered in old saves are ignored, because the ranges moved.

---

## 2026-12-23 — The aqueduct railway

- **Asked for:** "acqueducts" that are actually trains, as fast travel, with models for trains, tracks and stations plus textures. Then, on seeing the arcade: less busy, more tall bridge.
- **Built:** three lines, 160 km, 22 stations. Engine, saloon carriage, track, viaduct and station models, four new materials, sounds, a departures board and the lines on the World Map.
- **How it works:** buy a ticket at a station's window, ride in the carriage, press E to skip to the last stretch. Fares are 2 Copper a km. Other trains run on the second track.
- **The bridge:** stacked tiers of arches became one row of 32 m arches on slim piers.
- **Lowered:** at 175 m the tallest stretch looked odd (user). The line may now climb 10% instead of 6%, up to 15% at a hillside, and `lay_rail` searches again round ground that leaves it on piers over 45 m. The tallest is now 87 m, and about 100 of 9,971 spans are over 60 m, all in the hills of the East Line.
- **Left out:** Durgkath and Gorrakh sit about 1,100 m up, too steep for a line; Galehkar and Wytch had no clean approach. The Spine stays empty.
- **Judgment calls:** the stops, the names East, West and North Line, every station open from the start, the fares, violet Aether feeding the trains, and three lines that don't meet. Clicking the World Map still warps for free.

---

## 2026-12-23 — Three greatswords: Zweihander, Claymore, Flamberge

- **Asked for:** a greatsword model per moveset: Zweihander for cleave, Claymore for guard, Flamberge for halfsword.
- **Built:** `tools/blender/build_greatswords.py`, 3.7-4.7k triangles each with baked colour, normal and roughness/metal maps.
- **In game:** the ordinary Greatsword and the Claymore type both hold the new Claymore. The other two wait for their movesets.
- **Judgment calls:** blade lengths, the blued Flamberge with a red bound ricasso, copper on the Claymore, brass on the others. Metalness is kept near 0.6 because full metal went black away from the light.

## 2026-12-23 — Downtown rebuilt (first of the Figment tileset redesigns)

- **Asked for:** a redesign of the Figment tilesets, starting with City. Downtown is the pilot; the other four City styles wait for a verdict.
- **New layout:** a 17 m avenue from the start to the Vault under an elevated railway, 9 m side streets (all were 13 m), plazas only off the avenue. The Aether Exchange closes the boss courtyard and towers stand behind the roofs.
- **New models:** 17 (`build_downtown.py`): five offices, theatre, store, Exchange, tower, railway span, station and tram, two cars, kiosk, clock, advertising pillar. All WC3 props are gone from this style.
- **Cost:** faster than before at 1600x900 in rain: 13.6 to 10.7 ms and 10.4 to 8.3 ms on two seeds.
- **Fixed in a test:** `test_verticality` tapped jump for two frames, which the short-hop rule cuts too low to reach a 3 m ledge. It now holds the button.
- **Known, older than this:** in Residence seed 11 a tavern covers a pack spot; Dunes rolls no secret outcrop in `test_verticality`.
- **Judgment calls:** street widths, 8-11 cells, 40 m between crossings, and the whole look.

---

## 2026-12-23 — Trevinstir: the Rustyard and paving by district

- **Asked for:** different textures for the tiling, and a new district called the Rustyard. "Tiling" was read as the street paving.
- **Paving:** each quarter now has its own street and pavement: fan-laid setts and pale cut stone round the courtyard and on the ring streets, granite setts and flags on the seven streets, red herringbone brick on the West Plateau, river cobbles on the South Shore and in the alleys, blue-black slag blocks in Foundry Flats, big cramped slabs on the docks. Worn and damp patches break up the repeats.
- **The Rustyard:** past Foundry Flats, through a gate with its name on it. Homes made from a boiler, an upturned barge, a railway carriage and stacked hull plate; a breaking shed with a press; a magnet crane over a scrap mountain; sorted pipe and girder rows; and half a steamer being cut up on the beach. The ground is trodden clinker with iron walkways.
- **Footsteps:** the Rustyard sounds of gravel, and of metal on its walkways.
- **Judgment calls:** which paving goes where, the Rustyard's place by the shore, and everything in it.

---

## 2026-12-23 — Trees with real leaves

- **Asked for:** leaves that aren't so blocky and one-dimensional in colour.
- **Cause:** crowns were solid faceted lumps, and the palette turned brightness into one ramp of a single hue.
- **New:** crowns are layered cards of hand-shaped painted leaves with ragged edges and gaps, each kind its own: ovate for broadleaf, long and pointed for the ashen trees and giants, feathery for acacia, round for bushes, needle sprays for pines, leaflets for palms and ferns. They flutter as well as sway.
- **Colour:** every palette gained a warm and a cool leaf colour. They mix leaf by leaf, branch by branch and tree by tree, warm in the sun and cool in the shade.
- **Where:** the open world (near and far trees), generated maps, towns and the main menu.
- **Cost:** 1-4 ms more GPU time in forests at 1440p on an RTX 2070 Super, most under the violet giants.
- **Judgment calls:** the warm and cool colours of all 13 palettes, and leaf sizes.

---

## 2026-12-23 — Footsteps by surface

- **Asked for:** footsteps that sound like the ground you're on. Also reported: the water sounds are too loud and don't sound like wading.
- **New:** twelve surfaces (stone, gravel, dirt, grass, leaves, sand, snow, ice, mud, wood, metal, water), six sounds each, one a stride in time with the camera bob. Sprinting is louder, crouching much quieter, sliding and dashing silent, and landings thump.
- **Ground:** generated maps follow the floor and the patches drawn on it; the open world follows paving, roads, snow and the region's ground, with bridges and piers their own material.
- **Water, cause:** the player's own steps played as 3D sounds at their feet, where the distance curve adds about 13 dB, so -7 dB came out at the +3 dB ceiling. The sounds were also synthesised, with audible rising pips. Both are gone: the new ones come from recorded water and play about 16 dB quieter.
- **Judgment calls:** which style is which surface (`GroundSurface.STYLES`), every volume (`Footsteps.gd`), and enemies still walking silently except in water.

---

## 2026-12-23 — Trevinstir's docks, ordered props and the fountain

- **Asked for:** much larger docks that reach out into the water; props not just thrown to the sides; the fountain looked like it flowed up.
- **Docks:** a quay along the shore, two wharves with four sheds each, a long mole ending in a lighthouse, four timber piers, gantry and steam cranes, and 16 steamers, barges and boats. You can walk on all of the quays and piers.
- **Props:** random street clutter, planters and yard junk are gone. Trades keep their stock against their own walls (coal and bar iron at the smithy, timber behind the carpenter, crates at warehouse doors), some houses have firewood at the back, and each crane has one block of a single cargo and a cart.
- **Fixed:** the fountain's falling water scrolled up its sheets; it now runs down.
- **Fixed:** `_fresh()` in the town baker emptied small pools and stopped the docks half built.
- **Judgment calls:** the dock layout, where ships moor, and the ship colours.

---

## 2026-12-23 — Trevinstir, the first city

- **Asked for:** Trevinstir as the first town, with varied houses, workshops, a courtyard with a big fountain and seven streets leading out of it; then larger, as one of the few level 4 cities.
- **New:** 39 building and street models, setts and flagstone paving, and a baked city about 1.3 km across. Its World Map node is now level 4.
- **Judgment calls:** the street plan, the district names (West Plateau, South Shore, Foundry Flats, used only in the plan), shut doors, and no people yet.

---

## 2026-12-23 — Grass across the open world

- **Asked for:** grass, and different grass types, so the flora feels fuller.
- **New:** 17 grasses in a dense field round the player, mixed per ground style: meadow, timothy, daisies and clover on the plains, sedge and violet moonblade under the greatwoods, tall gold and red grass on the savannah, tussocks in the snow, marram on beaches, rushes along rivers and lakes. It sways in gusts and parts as you walk.
- **Kept clear:** roads, paving, Holding yards, camps and dens, steep rock, deep snow and the tide line.
- **Replaced:** the scattered grass and flower tuft models in `WorldFlora`. Bushes, ferns and thorns stay.
- **Cost:** about 2 to 3 ms of GPU time at 1440p on an RTX 2070 Super. The first version cost 26 ms because every blade vertex worked out the ground itself; a small map drawn once per tile now does it.
- **Judgment calls:** which grass grows where, heights (savannah about 1 m, most others knee high or less), and no shadows from grass.

---

## 2026-12-23 — Area Levels in the open world

- **Asked for:** creatures in the world should not scale to the player; the area sets their level. A toggle shows area levels on the World Map.
- **Changed:** each region has one Area Level, from 1 in the Meager Realms to 66 in God's Eye. Creatures, rifts, quest area guards and their drops use it. Levels kept in older saves are ignored.
- **World Map:** the Area levels button (V) tints regions by level and labels them; pointing at land also gives its level. The map editor's Regions mode sets them.
- **Start:** a new Campaign character now starts at Pathis in the Meager Realms, not in Melagarba. Saved characters stay where they are.
- **Judgment calls:** Pathis as the exact spot, which region has which level, and at least level 60 for every dragon and any place holding a last material.

---

## 2026-12-23 — Stray pools removed from the open world

- **Reported:** water that looked wrong, humped at its far edge and covered in foam (by the bridges south of Vyskaren).
- **Cause:** dry land keeps a water level hidden under it, only 2 m down, while the fine ground noise dips up to 28 m. The level showed in hollows as tilted pools: 10,670 patches, about 3,600 ha. Beside steep streams the upper stream's level also showed on the slope below it.
- **Fixed:** the hidden level now stays below the deepest dip, noise starts further from the banks, and water beside a channel is let down or its bank raised. 49 small patches remain: real ponds, sea coves and a few specks.
- **Roads:** baked again. 74 bridges instead of 245; the rest crossed stray pools.
- **New:** `tools/worldmap/check_water.py` finds water that belongs to no river, lake or sea. The first check had skipped the noise.

---

## 2026-12-23 — Aetheric Conduit removed

- **Asked for:** the Aetheric Conduit amulet should not exist.
- **Removed:** its base, unlock level and ground-drop entry. It gave a flat +42 Aether from level 10, which roughly doubled a careful Fate Board's damage up to level 50. The only other source of extra Aether is the Fate Board's own Star sites.
- **Saves:** no current character had one. Copies in old backup saves still load and keep their Aether.

---

## 2026-12-23 — Our own doodads: industrial scrap and Holdings props

- **Asked for:** our own doodads for an industrial city (rusted scrap, piles of pipes), then for Holdings (ore piles, a foundry, log piles and whatever else fits).
- **Industrial (16):** scrap heaps, leaning sheets, scrap bin, pipe pile and spill, girders, gears, drums, burst boiler, dead steam engine, storage tank, pipe run, valve stand, cable reel, tin fence.
- **Holdings (35):** ore piles in eight kinds, ore bin and cart, ingots, cut stone, crucible, casting moulds, anvil, log piles, lumber, firewood, chopping block, sawbuck, hay, sacks, crop crates, trough, hand cart, herb bed, potting bench, hide rack, pelts, meat rack, tool rack, grindstone, crates.
- **Foundry:** a blast furnace feeding an open casting house, with hot-blast stoves, a charging hoist and a smokestack.
- **In the game:** the Trainyard's street props are now all ours; the Harbor mixes some in with the old ones.
- **Judgment calls** (unconfirmed): the look; the Foundry has one grade, and no Holding in the design uses it yet; nothing places the Holdings props.

---

## 2026-12-23 — Holdings stand in the world

- **Asked for:** place the buildings in the game.
- **Built:** all 33 Mines, Quarries and Lumber Camps have their buildings, solid and lit, facing the road. Roads end at the front or go round the yard. Warping to one puts you outside its front. Wanderers keep out of the yards.
- **Judgment call:** every site stands at grade 1, a small working one, until Holdings can be claimed and built on. In Dev mode Page Up/Down changes the grade where you stand (saved).
- **Fixed:** the ground past the world's east-west seam was drawn from the wrong place, so trees floated by Vistori Quarry (`%` on negative numbers in the shader). Road junctions no longer lose pieces: each map pixel now indexes two roads. The Drekhal Mine road is under 45 degrees; Vistori Quarry's worst spot is right at 45.

## 2026-12-23 — Level ground, the Quarry and the Lumber Camp

- **Asked for:** the building look was approved ("Yes, keep going"): level the ground, then the next two Holdings.
- **Level ground:** all 65 Holdings with buildings stand on a flat 60 m yard that eases into the land, free of trees and undergrowth. The steepest site used to vary by over 60 m.
- **Quarry:** 1 stepped stone face, derrick and mason's shelter; 2 travelling gantry crane and steam saw house; 3 stone crusher, conveyor, rock drill and floodlights.
- **Lumber Camp:** 1 log piles, hoist, sawing shed and cabin; 2 steam sawmill with a log ramp; 3 sawdust burner, drying kiln, jib crane and floodlights.
- **Fixed on the way:** gaps between the quarry's benches; its stone read as planks until the drill grooves were thinned.
- **Known:** the road up to Drekhal Mine is now steeper than 45 degrees in one spot. Roads run through the middle of a yard, which placement has to solve. No building is placed in the game yet.

## 2026-12-23 — Aether Rifts in the Campaign world

- **Asked for:** keep the rifts on Figment league sites and also use them in the overworld for the Campaign.
- **Built:** six rifts in the walkable world, each fought once, with quest hooks and a "?" on the World Map until opened. Alt+click in the map editor adds or removes one.
- **Changed on the way:** the first version flagged landmarks as rifts. The user said landmarks have a different intent, so rifts have their own list and marker, and landmarks are untouched.
- **Judgment calls:** a rift takes the player's level when it first opens, and stays closed for good once beaten. The six spots are a starter set.
- **Also:** loot left on the ground now stays where it fell when you warp.

## 2026-12-23 — The Forge crafts in three stages

- **Asked for:** a friend found the crafting screen showed everything at once and suggested tabs or stages (user agreed to stages, Forge first).
- **Pattern:** a grid of drawn pattern cards, with the armour piece, item level and expertise beside it. Clicking the chosen card again, or Choose materials, moves on.
- **Materials:** the drawing with only the pattern's own slots, a picker about twice as tall, and the result.
- **Finishing:** fuel, additions and sockets, all optional; Strike works without opening it.
- The stages can be opened in any order. The Forge reopens on Materials with the last pattern and picks, until the game closes.
- What a failure costs moved to a tooltip on the chance to crack, and the rarity multiplier to one on the rarity bar.
- **Fixed:** dark material names were nearly invisible at every station; the Forge's rarity bar was cut off at its right edge.
- The other stations keep the old layout until the Forge has been played.

---

## 2026-12-22 — First building models

- **Asked for:** models for Holdings and houses, starting with one house and the Mine.
- **Built:** a kit of building parts, ten painted textures, a two-storey house, and the Mine in three grades that add up (timbered adit; lifting tower and engine house; smokestack, conveyor and silo).
- **Known gap:** the world's ground isn't flattened under them, so on slopes the Mine's rails and stage stand clear of the ground.
- **Judgment calls** (unconfirmed): the look itself; doors stay shut, no interiors.

---

## 2026-12-22 — Aether Rifts

- **Asked for:** a rift that Aetherials pour out of. `AetherRift` hangs on a league site as a thin glowing line, tears open when the player comes near, sends out 18 Aetherials with a Champion last, then collapses and drops loot.
- **Look:** new `aether_rift` shader (jagged tear with a starfield and crystal at different depths behind it, cracks in the air around it), crystals breaking out of the ground, motes. It slowly turns to face the player.
- **Judgment calls** (unconfirmed): it uses the open league sites, 30% per site; 18 Aetherials, 9 at once; the mix of 6 Shardlings to 3 Wolves to 1 Raider; the loot; it opens by itself instead of on a key press; sounds are existing boss sounds.

---

## 2026-12-22 — Named material pairings

- **Asked for:** eight named pairings in place of reforging, learned by hints and then discovery (user). Two materials in one crafted item, in any slots, sockets and fuel included, give it one extra effect.
- **Weapons:** Moonwound (Silver + Bloodstone), Thunderhead (Copper + Topaz), Brimstone (Iron + Sulfur), Cold Quench (Steel + Frost Cordite), Nightfall (Darksteel + Black Dragonhide). **Shield:** Rootbound (Oak + Moss Agate). **Armour:** Burial Shroud (Salt + Linen), Stormsail (Canvas + Stormhide).
- **Learning:** a material's card hints at its partner. Holding both at any time, or picking up gear that has the pairing, reveals it for that character. The wiki's Materials page lists the ones found.
- **At the stations:** the picker marks a partner that would complete a found pairing, the paired parts light up on the drawing with the name, and the preview shows the numbers. If the materials make two, buttons choose one.
- **Nightfall can't be made yet:** Black Dragonhide is Holding-only.
- **Judgment calls** (unconfirmed): all numbers; strength grows with item level only, and helmets, gloves and boots carry their piece share; two items with the same pairing don't stack (the strongest counts); an enemy missing Ward isn't unhurt for Nightfall; a Damascus billet counts as both its metals; enemy-made gear can carry pairings.

---

## 2026-12-22 — The top end of each material line no longer drops

- **Holding-only** (user: the top end of each line is too rare for monsters): Starlite, Godseye, Entwood, Bloody Heart, Gold and Black Dragonhide, Temporal Silk. They can't be obtained until Holdings produce.
- **Adamantium** is only made at the Smelter (`MaterialDef.processed_only`).
- **Judgment calls** (unconfirmed): "top end" means a line's best tier when that is Celestial or Divine; which Holding makes each; Orichalcum still drops because Adamantium needs it.

---

## 2026-12-22 — Sources for fuels and herbs, Holding-only crops

- **Seven new monster loot items** give the 11 fuels, Sour Grass, Bitter Lovage and Cucorel, which nothing dropped before: Dented Fuel Can, Sooty Coal Sack, Cracked Power Cell, Weeping Vial, Grave Lamp, Pallid Flask and Foraged Bundle. One that holds several gives fewer of the rarer ones.
- **Crops are Holding-only** (user: some may need to be exclusive to Holdings): `MaterialDef.holding_only`, shown on cards and in the wiki. They can't be obtained until Holdings produce.
- **Judgment calls** (unconfirmed): which materials are Holding-only, the items' names, prices, factions and amounts.

---

## 2026-12-22 — Craftable shields

- **Asked for:** the missing armour styles. Helmets, gloves and boots came with the armour families below; this adds the shields. Six recipes, one per family's defences: Tower Shield (Armour), Kite Shield (Armour/Evasion) and Sigil Barrier (Armour/Ward) at the Forge, Buckler (Evasion) at the Tannery, Mystic Buckler (Evasion/Ward) and Rune Shield (Ward) at the Loom. Each has its own drawing.
- **Enemies** with kite shields and bucklers now make them with these styles, so the Synod Vindicator's buckler is leather instead of metal.
- **Judgment calls** (unconfirmed): shields take 60% of the material stats and main units (the share enemy shields already used); each recipe drops at 0.35 of a normal style's weight, so six shields don't crowd out the rest.

---

## 2026-12-22 — Style grades and armour additions

- **Asked for:** step 2 of the armour style plan. Learning an armour recipe you already know raises that style's grade: Field, then Guild, then Master's. The recipe's card says what learning it will do.
- **Additions:** small optional slots. Guild grade allows one from item level 25; Master's allows two from item level 50, and needs the station's Master's workbench. Plating (metal), padding (fabric) and engraving (stone, mineral or Trophy).
- **What each family offers:** Plate and Runeplate take plating and engraving; Brigandine takes plating and padding; Leathers, Nightweave and Robe take padding and engraving.
- **Judgment calls** (unconfirmed): additions work at a 0.2 share, add 3 points of failure each, leave the rarity score alone and get no fuel bonus. Styles without additions (weapons, guns, jewellery) stay at Field. Grades are kept per style, so one upgrade covers all four pieces.

---

## 2026-12-22 — Armour families: six styles, four pieces each

- **Asked for:** step 1 of the armour style plan. Plate, Brigandine (was Gambeson), Runeplate, Leathers, Nightweave and Robe each make a helmet, body armour, gloves or boots from one recipe, with piece buttons above the blueprint and a drawing per piece. Before this, only body armour could be crafted.
- **The Tannery makes armour:** "Tan hides" and "Make armour" switch between its two sides. Leathers trains Tanner.
- **Enemies wear the new families:** Evasion gear is now leather instead of studded metal, Armour/Ward gear has fabric in its secondary slot, and Evasion/Ward gear has leather there.
- **Judgment calls** (unconfirmed): helmets take 50% and gloves and boots 40% of the material stats and main units (the share enemy gear already used); other slots still cost their full amount; saved recipes for Gambeson and Cloth Robe carry over as Brigandine and Robe.

---

## 2026-12-22 — Rarer materials are scarcer, material review

- **Scarcity** (user: scarcer the rarer it is): enemy gear picked evenly from every material its level allowed, so at AL90 it used more Divine than Epic, and AL100 loot with +100% Item Rarity was 47% Divine. Gear picks now weigh tiers by `MATERIAL_TIER_WEIGHT`, `LOOT_TIER_KEEP` is lower for Heroic and up, and Item Rarity's lift on loot and Trophy grades is capped so the order never flips.
- **Review:** `documents/reports/Material_Review.md` lists materials with no source (all fuels and crops, 3 herbs), tier gaps, exact copies and 13 suggested additions. None are added yet.
- **Gear generation is over twice as fast** (Directorate Captain 38 ms to 16 ms on death): `ItemRoller.base_for_line` uses a per-line index and `MaterialCatalog.all()` is cached.
- **Judgment calls** (unconfirmed): every new weight and cap. High-level enemies drop noticeably less Epic-or-better gear.
- **Tests:** test_drops takes section names after `--` so it can run in parallel, and has a scarcity section.

---

## 2026-12-22 — Forests, roads and bridges in the open world

- **Trees and plants** grow by ground type across the world, much bigger than before. River valley forests get a giant violet canopy you walk under, about 40 m tall (asked for: like Ashenvale in classic Warcraft 3).
- **Roads** from the World Map are worn into the ground, and **bridges** carry them over water: arched stone over rivers, timber over the sea. The stone ones were raised after the first look (user).
- **World Map:** bigger trees, giant canopies, and a bridge at each crossing.
- **Caves and dungeons will be separate zones** (user): the caves that streamed into the world are off. The entrances, the loading and the marker for them are not built yet.
- **Judgment calls:** violet giants only in river valley forests; tree sizes and density.

---

## 2026-12-22 — Crafting stations draw the item being made

- **Asked for:** an outline of the style in the middle of the crafting screen, with parts coloured in as materials are added, on every station it suits. The Forge, Loom, Engineering Bench and Gem Bench now draw the chosen style's own item: dashed outlines for empty slots, the material's colour once picked, gems in the sockets.
- **Guns are dieselpunk** (user): each of the 11 schematics has its own drawing, e.g. a broomhandle pistol, a drum-fed trench SMG, a pan-fed machine gun with a finned jacket, and a geared-crank crossbow. They replace one generic gun shape.
- The main slot moved under the item at the Forge and Loom. The Damascus recipe keeps its old layout, and the Laboratory keeps its flask (it has no styles yet).
- **Judgment call:** which part each slot colours, e.g. a sword's Secondary is the grip and its Trim the guard and pommel; plate's Secondary is the pauldrons and tassets.

---

## 2026-12-22 — Spell base damage pass

- **Asked for:** check spell base damage is still in line. Every damaging spell was cast at dummies at level 20 and compared with weapon DPS (280-376 melee, 222-325 ranged, no gear). Full table: `documents/reports/Spell_Damage_Pass.md`.
- **Thunder Javelin** 25-38 -> 17-25 base (per level 6.7-10.1 -> 4.5-6.7): about 730 -> 470-540 DPS. The steeper level growth had pushed it past its old 492 target.
- **Blizzard** 9-14 -> 6-9 base (per level 2.4-3.7 -> 1.6-2.4): three storms on a lone enemy did about 700 DPS for 42% of your casting time, now 470. Its pack damage drops by the same third.
- Every other spell was in range and is unchanged.
- `tests/balance/probe_spell_dps` now casts the spells instead of dividing one hit by the cast time, so ticking, channelled and multi-bolt spells read correctly.

---

## 2026-12-21 — Landmark nodes in the Map editor

- **New node type, Landmark** (user: purely landmarks that may have quests or are designed for connections). Place it from the Map editor's list like any other node, or switch an existing node's Type. It has a name, region, notes, flags and links, but no level, owner, workers or structures, so it holds no faction territory. Switching a node to Landmark clears its owner and level (Ctrl+Z restores them).
- **Judgment calls** (unconfirmed): the symbol is a verdigris shield with a standing stone; a landmark-only **Quest** flag adds a gold pip on the map but starts nothing, as there is no quest system to hook to yet; named landmarks show a place banner within 200 m.

---

## 2026-12-21 — Every UI in the dieselpunk Dispatch Terminal look

- **One look everywhere** (user: transfer every UI into the dieselpunk style). The Tab pages already used the Dispatch Terminal; the HUD, shops, stash, crafting stations, item cards, pause menu, wiki, banners and loading screen still drew gilded iron. Rather than touch ~100 screens, the shared `AetherStyle` now carries the Terminal values: brass and amber for the old golds, blackened steel for the iron, Rajdhani for every font (titles, body and cards; flavour text is a slanted Rajdhani), square steel buttons, and panels drawn as steel plates in the stepped frame with brass brackets and rivets. Titles are brass capitals; section headings are the Terminal chevron headings; key badges are amber on steel.
- **HUD:** the Life/Mana collars are riveted steel gauge bezels with an amber index mark, rivets replace the diamonds along the console, the skill keys and stance page sit on small steel plates, and the level sits in a stepped steel plate.
- **Judgment calls** (unconfirmed): the Wiki keeps its paper-and-ink pages (now in the steel frame; paper suits dossiers); layouts are unchanged (restyle, not re-layout); the Life/Mana globes stay globes inside gauge bezels; semantic colours (implicits, chests, crits, rarity) are unchanged. Cinzel and EB Garamond stay bundled but unused.

---

## 2026-12-21 — Vermintide-style melee: chains and RMB stances

- **Attacks buffer; a dash cancels them** (user, after playing: the pommel smack had no follow-up). A second click during a swing's windup or strike was dropped, since only the recovery took the next press. Presses now buffer at any point in a chain swing, and the next attack starts 40% into the recovery. Per the user, a dash drops the swing at any point and no swing starts mid-dash: dodging is the safe way out, never a way to drag a hitbox along. Pommel smack reworked (user: it read as a shove): the blade tips back over the shoulder so the pommel leads, the hilt snaps forward into the crosshair at face height (accelerating, strike 40% shorter, small rebound), and a hit lands with double the hit pause and camera jolt (`MeleeMove.impact`). Second pass from the user's Kingdom Come 2 clip (the blade still pointed forward, so the pommel never led): hands come up by the right cheek, the blade points up and back past the right side of the head, and the hands drive forward above eye level, pommel first. Third pass (user): the blade goes over the LEFT shoulder instead, flowing out of the guard. Fourth pass (user: "be more expressive"): the hands cock back by the left cheek with the blade hidden behind the shoulder, then shoot out; strike 0.4x (from 0.6x), windup 0.8x, so the whole move still follows attack speed. Fifth pass (user: the hands were not on the greatsword): the blade's facing put the wrists out to the right, so the solver rolled both hands nearly 90 degrees around the grip and the left hand's fingers stuck out off the handle. The facing now points the wrists down toward the elbows, so both hands wrap the grip; the drawn-back hands also sit a little higher. Sixth pass: rebuilt with the new swing solver as a hammer from above (user's pick). The solver showed why the earlier versions failed: a two-handed pommel-forward jab in front of the face needs 80-120 degree wrists and points the handle along the line of sight, so the grips overlap on screen (the "hands not on the hilt" look). Now the hands cock high by the left side with the blade hidden behind the shoulder, then drop pommel first to just above eye level; both wrists stay under 55 degrees and both hands wrap the grip. Seventh pass (user: the hammer was nothing like the KCD pommel smash; the key is that the left hand lets go and the right hand alone smashes the pommel into the face): matched frame by frame to the clip at 5.4-6.4 s. The right arm whips the sword out to the right as the left hand lets go, then hooks back in level at head height, elbow out, pommel first into the face with the blade trailing right, presses in with the blade tipping up, and the left hand takes the grip again late in the recovery. Eighth pass (user: the sword faced the player and the right hand's motion made no sense): lined up 12 frames against the clip. The windup lifted the sword past the face and cocked it with the blade pointing back at the player; in KCD the arm drops the sword low to the right, out of view. Now the left hand lets go at once, the sword drops low right, the arm hooks in level from the right edge with the elbow low and out (forearm from the bottom-right corner), and the press holds longer. Ninth pass (user: the sword's orientation never changed and the slam looked wrong; the earlier sheet sampled blurred and held frames): read every native frame around contact. In KCD the wrist locks and the whole fist punches in, the blade lying back along the outside of the forearm with its flat to the camera and the crossguard upright. Our blade pointed forward, edge on, and turned during the strike. The swing solver can now pin a key's blade direction and flat (`tip`, `face`) to what a frame shows; the smack now enters pommel first from the right edge and punches in with the sword's angle held. Our blade climbs about 10 degrees more than KCD's at contact: flatter needs a wrist bent past what the arm rig allows. Tenth pass (user, with photos of a fist holding a pencil): the blade sits square to the forearm, out of the top of the fist, so the pommel sticks out of the bottom and leads the hit. The forearm now rises from below with the fist on top, the blade runs up, right and back, and the pommel juts out of the lower left of the fist into the face. Eleventh pass (placeholder, from a second KCD clip): an upward shove. The fist drops low on the right, then drives the pommel up and in to eye level; the strike is slower (0.12 s) so the drive shows.
- **Directional melee is gone** (user: melee should feel like Vermintide 2 / Darktide, keeping stances and movesets). Tap LMB plays the weapon's light chain, hold LMB its heavy chain, each in order and looping; a light after a heavy picks up mid-chain. Removed: `AttackDirection`, the crosshair chevron, slowed look during windups, direction-change flow stacks.
- **RMB holds a stance with its own chain** (user ruling): Greatsword/Claymore **High Guard** blocks hits from the front on Composure and chains block, pommel smack, rising slash (bottom left to top right), finishing slam; Shortsword/Saber/Cutlass **Readied Parry** parries the next hit from the front (Dark Messiah style) and chains riposte thrust, cut, overhead. A parry makes the next swing a harder follow-up. Without a shield, a weapon blocks only if its stance is a block stance. These five weapons lose their old RMB stances (Execute, Guard, Parry Ready, Water Slices); every other weapon keeps its old stance until its own is built.
- **Judgment calls** (unconfirmed): heavy fires as the 0.3 s hold is reached (no release-to-swing yet); weapon block costs 1.5x a shield's Composure; readied parry 10 Composure per catch plus the hold drain; follow-up x1.4 within 1.2 s; the heavy chain motion x1.5.
- **Halberd fix found by the new chain test:** its swings started from rest asked for 90-116° wrist bends (the old test never started one from rest). Halberd/staff clips now shift forward onto the blade line, and their heavy is the pole's own downward drive instead of the sword overhead.
- `test_viewmodel_motion` now plays every chain twice round, attacks queued into recovery as in play (204 checks). `test_stances` drops the cases for the replaced stances; its dagger flurry check had relied on the Water Slices test connecting the damage log.

## 2026-12-21 — Wrists that bend like wrists

- **Greatsword (and every melee weapon) swings smooth again** (user: "jerky and doesn't work at all anymore"). Measured frame to frame, three things popped: the clip player flipped the blade's facing up to 145° in one frame when blending between keys with a big roll (now blends whole orientations); the morning's wrist fix baked the hand's roll into the weapon so it spun on its own axis, and its elbow swing and twist handling flipped the forearm up to 175° (removed; the forearm's twist share now has no flip point); and the backhand side-cut and pirouette windups asked for impossible wrists (re-authored). New regression test `test_viewmodel_motion` fails on any wrist past 63° or any pop, across every moveset swing.
- **Hands no longer twist and fold during swings** (user: the sword stab showed a hard bent, twisted wrist). A probe over every swing clip on nine weapons found the wrist bending 75-134° off the forearm (rest poses: 30-55°) and twisting up to 179°, so the skin wrung like a wrapper. Three fixes in the arm solver: the handle now sits **diagonally in the palm** (like a real sword grip, so a stab can point along the arm); the **elbow swings out** to take up forearm twist, as a real upper arm turns; and a **wrist limit** turns the weapon about the fist when a clip still asks for more than 55° of bend. (An elbow swing and twist roll from the first version were removed the same day: they caused pops.) Every clip now stays within 55°.
- **Grip at rest restored** (user: the hand was not quite holding the mace). The diagonal grip made the hand turn so the handle seemed to vanish behind the fingers. It now only slides in while a melee swing plays and eases back to the straight wrapped grip at rest.
- **Rising cut windup re-authored:** the blade swings out round the right side and down instead of forward, so a two-hander's second hand no longer fills the bottom of the screen.

---

## 2026-12-20 — Melee movesets: swing in the direction you move the mouse

Step 2 of the melee overhaul (`documents/Melee_Moveset_Overhaul.md`, B1).

- **Directional swings.** Move the mouse as you attack to pick the swing: up for an overhead, down for a rising cut, left or right for a cut from that side, keep it still for a thrust. Blunt weapons swing instead of thrusting; spears drive downward on up; fists hook and uppercut.
- **Each direction plays differently.** Thrusts reach furthest in a narrow line and go through one enemy. Overheads are narrow but break Composure 30% faster. Rising cuts pop light enemies up. Side cuts are wide, catch an extra enemy and carry them the way the blade moved, but bounce off a wall on the side they start from.
- **Reading it.** A chevron by the crosshair shows the direction your next swing will take, and brightens once a swing commits. Looking around slows to half speed while you wind up, so choosing a direction doesn't throw your aim off.
- **Guards.** RMB stances now come from the weapon's moveset (no change in play yet). With a melee weapon, R swaps between your two guards (X still works).
- **Halo cut and steel smears (twirl moveset).** Studied the Milady reference video (`documents/reports/FPS_Melee_Reference_02.md`). The Whirling Greatsword's still swing is now a **Halo cut**: the blade swings out left, over the top of your view and round, then comes down in a diagonal. Halo cuts and pirouettes leave a faint steel smear through the cut.
- **Flow.** Chain swings in new directions and each one comes faster: the windup skips straight to the shortest, the end of the last swing's follow-through is cut, and every change of direction adds a stack (8% faster, 5% harder, up to 3). Repeating a direction or pausing drops them.
- **Movesets are named, and the crafting style picks one.** A style can now give its weapon a whole different moveset (it keeps its guards). The first is the **twirl** moveset, on the new **Whirling Greatsword** style: keep the mouse still for a Halo cut, swing left or right for a **Pirouette**: the blade goes round you twice and hits everything around you. Your view never turns. Its flow goes up to 5.
- Fixed: each move's own damage multiplier was never applied.
- **Side cuts lead with the edge.** Cuts from the right are a forehand cocked out to the right; cuts from the left are a true backhand with the palm rolled down (they used to be a mirrored forehand that came through with the flat). The blade lies flat across the view through the cut. Two-handers (greatsword, greataxe, maul) swing across the middle of the view instead of the bottom corner.
- Placeholder clips: every row uses the existing swing animations, plus a new rising cut. Proper animations per weapon come in step 3.
- Judgment calls: the direction window (0.12 s before the click, 0.08 s after), the 14 px threshold and all the per-direction numbers are first guesses. Charged, stance, off-hand and dual-wield attacks don't use directions yet.

---

## 2026-12-20 — Viewmodel FOV: the held weapon keeps its size, never clips into walls

Step 1 of the animation/moveset overhaul (`documents/Melee_Moveset_Overhaul.md`, B1).

- **Fixed viewmodel FOV.** Your arms and weapon now always draw at 80°, the FOV their poses were framed for. Raising the Field of View setting widens the world but no longer shrinks and pushes away the weapon, and dash or visceral FOV kicks and scope zooms no longer stretch it. At the default 80 nothing looks different.
- **No wall clipping.** The viewmodel draws in front of the world, and standing close to a wall (under 0.85 m) lowers and tucks the weapon out of the way. Not while swinging or aiming.
- **Shots and FX leave from the weapon you see.** Muzzle and weapon-tip positions are mapped to the on-screen weapon, so at a wide FOV bullets and tip effects don't start off to the side.
- Cel shading, the casting-hand glows and the muzzle flash all follow the viewmodel FOV. The minimap and World Map cameras no longer see the first-person arms.
- Judgment call: 80° is kept as the viewmodel FOV so the current framing is unchanged. A tighter FOV (bigger, closer weapons, like the reference footage) can be tried once the new animations land.

---

## 2026-12-18 — Playtester feedback: volume sliders, music muffle, fraying Hub edge

- **Volume sliders.** A new Audio tab in Settings has Master, Music, Effects, Ambience (rain, wind, thunder) and Interface sliders. Every sound now goes through one of these buses. The menu's thunder was already its own sound files; it now sits on Ambience, so you can turn it down without touching the music.
- **Muffled music behind menus.** While a menu or NPC screen is open, anywhere, the music dips and loses its highs, as if heard from the next room, then comes back when you close it.
- **Fraying Hub edge.** The flake band past the Hub's platforms now keeps coming apart: shards tremble, peel up, drift off into the void and burn away into glowing specks, in the same style as the floor's edge.
- **Backstab** was already in: any melee attack into a regular enemy's back, close and on the crosshair, becomes a visceral. Unchanged.

---

## 2026-12-18 — Inventory page: Hero panel left, bag right, a window in the middle (user)

- The Inventory page shows the Hero panel on the left (without the gear list, since the bag shows your gear) and the bag down the right edge. A small gap between them uses a lighter veil so the game behind stays in view.
- Inventory slots are 15% bigger (62 px), the pouch (51 px) and bag slots (60 px) to match.
- The Equipment page is unchanged: the Hero panel alone, centred.

---

## 2026-12-18 — Every Tab page in the Dispatch Terminal look (user)

- Abilities, Fate Board, Map, World Map, Figment Tree and Damage now use the terminal steel plates, brass titles, chevron headings and key badges. The Fate Board side panel, Figment Tree info column and Damage table sit on steel plates; the Figment Tree no longer runs under the tab band.
- The Equipment header is a stepped steel portrait badge with a level plate, the name in spaced brass capitals and a segmented amber XP gauge.
- Item slots, spell icons and grid cells keep their rarity and element colours on purpose.

---

## 2026-12-18 — Tab menu as Dispatch Terminal pages, combat lock (user)

- **One menu, full-screen pages.** Equipment and Inventory are separate pages now, no longer two panels side by side. The tab strip has three groups: Character (Equipment, Inventory, Abilities, Fate Board), World (Map, Story, Figment Tree) and Records (Achievements, Damage). The open group's pages are spelled out beside it.
- **Keys.** Tab opens Equipment, the default page, and closes the menu. Q and E step through every page (rebindable as Previous / Next Menu Page). A page keeps the key when it needs it: Q over a hovered item still drops it, and Q/R still flip and rotate a selected Slate on the Fate Board. Before, Tab cycled the screens.
- **Story and Achievements** pages exist as empty shells for now.
- **Combat lock.** The menu still pauses in a fight. If enemies were on you when it opened, equipping, crafting, Lenses, styles, plans, Figments, bags and potions from the menu are locked, and a red "IN COMBAT // GEAR LOCKED" banner shows. Sorting and reading stay free.
- **Dispatch Terminal look** (`TerminalStyle`): blackened-steel plates with stepped art-deco corners, brass brackets and rivets, amber readouts, Rajdhani capitals, a darker veil, and a band with a brass notch for the tab strip. Bigger inventory cells (54 px) now that the inventory has the page to itself.
- Judgment calls (unconfirmed): the page grouping and order; Tab closing instead of cycling; the lock is decided when the menu opens; drinking with the potion hotkeys in play stays allowed. The other pages were moved over in the next entry.

---

## 2026-12-18 — Bags, Material Storage, deposit in safe zones, Hero panel (user)

- **Bags (GW2 style).** The inventory is a 20-slot Backpack plus 4 bag slots. Bags are items, one size per crafted rarity grade (6 / 8 / 12 / 16 / 20 / 26 / 32 / 40). The Gear Shop sells Basic to Epic (20c to 900c); the Tannery makes Arcana and up. Right-click a bag or drop it on a slot to put it on; click an empty bag's slot to take it out. Each bag starts on its own row of the grid.
- **Compact** packs the inventory: stacks merge, gear goes first, then other items, then stacks. **Search** fades whatever doesn't match.
- **Deposit Materials** (inventory and stash) sends every crafting material in the pouch and bags to the stash's Materials storage. It works only at the Hub or on a settlement's grounds in the campaign world.
- **Material Storage.** The stash's Materials tab is a GW2-style storage: slots grouped under category headers, one per material, sorted by Name or Grade. Click to take a stack; Shift+click takes everything.
- **Hero panel.** The character screen has a searchable, filtered Equipment list on the left (C view), armour slots beside a turning 3D figure (drag to turn), weapons on its right, trinkets under it, and the stats in one column on the right. The figure is `facet_knight.glb` until the player has a body model.
- **Old saves**: a 10x4 inventory becomes the 20-slot Backpack, and whatever doesn't fit goes to the pouch, then the stash.
- Judgment calls (unconfirmed): bag prices, Tannery bag recipes, Compact order, the safe-zone rule (Hub + settlement grounds), and the stand-in figure. The window style is provisional: the user wants a menu style for a fast FPS set in a dieselpunk world worked out first.
- Tests: `test_inventory` 50/50 (new bag/Compact/deposit checks), `test_inventory_game` 34/34.

---

## 2026-12-18 — Character screen and bag combined (user)

- **One screen.** The paper doll now sits in the middle of the character panel. Offense and Record are on its left, Defense on its right, Misc under the doll, and the header (portrait, level, XP) with Basic/Advanced runs across the top. Advanced keeps the doll on screen and shows the details list where the stat columns were.
- **Smaller bag.** The inventory grid and materials pouch are a compact panel to the right (44 px cells, down from 52; pouch 36 px), with the status line and key hints under them.
- **B and C**: B (Inventory tab) shows the character panel and the bag; C (Character tab) shows the character panel alone, centred. Each key closes its own view, and Tab switches between them. Before, the sheet and the doll/grid were separate halves that could show apart or together.
- Judgment calls (unconfirmed): cell sizes, Record moved under Offense, Misc under the doll, C hides the bag rather than opening a separate sheet.
- Tests: `test_stat_details`, `test_inventory_game`, `test_lens` and `test_v460` pass unchanged.

---

## 2026-12-18 — Smaller inventory and stash, materials pouch (user)

- **Inventory** 14x5 -> 10x4. **Stash tabs** (general, Slate, Figment) no longer grow: a fixed 12x8 each. The Currency and Materials tabs stay unlimited.
- **Materials tab sorts itself**: by name, then grade, by default. A Sort by picker also offers Grade and Category.
- **Materials pouch**: a carried bag for crafting materials only. Pickups and craft results fill it before the inventory, and crafts draw from it. Sizes follow the crafted rarity grades: Basic 6 (the starter), Grand 8, Rare 12, Heroic 16, Epic 20, Arcana 26, Celestial 32, Divine 40.
- **Getting a bigger pouch**: the Gear Shop sells the next grade up (60c Grand rising to 6,000c Divine), or tan it at the Tannery from leather and fabric, with gems from Arcana up. One grade at a time; the materials carry over.
- **Old saves**: an oversized inventory shrinks, and what doesn't fit moves to the pouch, then the stash. Grown stash tabs shrink to 12x8 and keep extra rows only when their items wouldn't fit, so nothing is lost.
- Judgment calls (unconfirmed): inventory 10x4, stash tabs 12x8, pouch prices, Tannery recipe costs, monster loot stays out of the pouch, Pristine Leather (Master's Tannery) for Arcana and up.
- Tests: `test_inventory` updated for fixed tabs; new checks for the sorted Materials tab, old-tab migration, pouch contents and a Tannery pouch upgrade.

---

## 2026-12-18 — Uniques retired except the Band of Wishes (user)

- **Every Unique and Mythic but the Band of Wishes is gone** from `UniqueCatalog.DEFS` (18 items, including Arkanus, Sands of Time and Blade of Runes) while unique power grades and their purpose are rethought.
- A Unique rarity roll now has nothing to pick, so it falls back to the enemy's carried item / a Rare as it already did for empty pools. The Mythic pool holds only the Band. The Pinnacle-exclusive drops (Arkanus from Aurelia, Sands of Time from Ataras) are gone with them.
- The mechanics stay in the code, unused: the `unique_*` keys in `UniqueEffects`, the Arkanus spell bar and Time Stop conduit stances. A new unique can reuse them.
- Unique Slates and Unique Lenses are unchanged.
- Old items of a retired unique keep working. One stored in the stash's Unique tab moves to an ordinary tab on load, since its slot no longer exists.
- Tests: `test_uniques` now covers the catalog, drop fallback, saving, the retired-unique stash move and the Band; tests for the retired items' mechanics were removed with them.

---

## 2026-12-18 — Spell levels: flat damage per level, better over-cap rate (user)

- **Flat damage per level**: spells no longer compound damage per level (5% rising to 15%). Each spell has its own flat damage per level (`damage_per_level_min/max` in its `.tres`), added at the same rate every level. Level 1 and level 20 damage are unchanged; mid levels hit harder than before (level 10: x3.40 of level 1, was x1.87).
- **Over level 20**: the 3% more damage per level is gone. Each level past 20 now adds more than one level's worth of flat damage, with diminishing returns: x1.4, x1.67, x1.86, x2.0 ... toward x3. The cooldown, Area, Duration, Projectile Speed and Limit bonuses stay.
- **This is a big over-cap nerf**: before, levels past 20 kept compounding at 15% plus 3% more, so +5 levels was x2.31 damage. Now +5 is x1.40 and +10 is x1.91.
- Skills' 3% motion value per level follows the same steps, so they also lose the flat 3% more over the cap and get the rising rate instead.
- Tooltips: the over-cap block shows how much the next level adds; the Alt view shows damage per level and what the next level adds.

---

## 2026-12-17 — Crafting overhaul, phase 1 (user brief). **Saves and items are wiped.**

**This update wipes every save and item.** Old characters, stashes and gear don't load into the new systems, and nothing migrates them. Start a new character.

Built in seven phases; each has a report in `documents/reports/Crafting_Overhaul_Phase_A.md` to `_G.md` with its files, tests, placeholders and judgment calls.

- **A, removals**: gear no longer rolls modifiers. Crafting Orbs, Gem items and the old crafting bench are gone. Slates, Lenses and Figments keep their own mod systems. The Stone of Vharos only does No Change or Resocket.
- **B, rarity ladder**: crafted gear has eight tiers, Basic to Divine, set by a rarity score from its materials. Uniques and Mythics are unchanged.
- **C, materials**: 125 materials (metals, alloys, minerals, fuels, stones, gems, herbs, crops, wood, leathers, fabrics) and 13 Trophy types that drop from monsters with a grade and their source. A Materials tab in the stash. Non-Trophy materials all share a placeholder rarity value for now.
- **D, styles and stations**: nine placeholder styles (Plate, Gambeson, Cloth Robe, one weapon per family), learned from Style recipes that drop. A workshop platform south-west of the hub with ten stations: Smelter, Refinery, Forge, Tannery, Loom, Gem Bench, Engineering Bench, Laboratory, Salvage and the Extractor. Damascus, folds, fuel, failure (with loss), professions and expertise, Master's upgrades, processing recipes, salvage.
- **E, drops**: enemies carry 1-2 crafted items and drop those; Item Rarity leans their materials and Trophies upward. Monster Infrequents are the enemy's own gear with a perk, at half the old rates. The Extractor moves a whole perk package onto another item. The Recombinator takes infrequents only. Slates and Lenses roll 2/3/4 mods by rarity, with better values and pairing at higher rarity.
- **F, Figments**: Dust of Dreams rerolls a Figment's mods (and drops like the other crafting items). The Stone of Vharos turns a Figment into a Hellscape: tougher, faster monsters and +100% Item Rarity.
- **G, presentation**: the real crafting screen (styles, a slot blueprint with a material picker, a live item preview, rarity bar, failure chance and loss), material and crafted-item cards, and wiki tabs for Materials, Styles, Trophies and Stations.
- **Fix**: crafting items rolled their drop against a fixed 100 instead of their real weight total, so a weight past 100 (Dust of Dreams) could never drop.

---

## 2026-12-06 — Fewer birds in the forest ambience, flocks overhead (user)

- **Forest ambience**: the `forest` loop (WC3 Ashenvale day, used by 7 styles) had birdsong all the way through. Everything above 1 kHz is now 18 dB down (+5 dB overall), so the birds are faint and far off. River and lake loops had no birds. `wc3_library.json` has a new `ambience_filter` so a re-extract keeps the cut.
- **Bird flocks** (`BirdFlock`, under `MapAtmosphere`): every 35-90 s by day, a flock of 2-7 flat 2D silhouettes flies over in a loose V, 6-13 m up. They flap through three frames and sometimes glide. Families: forest, wilds, wetland, coast, city. No birds at night, in storms, snow or sandstorms. In forest, wilds and wetland, 55% of flybys play a call at the flock: six calls cut from a Sonniss forest recording (`world/bird_call_*`, `process_sfx.js`). Coast and city flocks are silent. All numbers are my calls.
- `capture_map` has a `birds` view, which sends a flock over and turns the camera to it.


## 2026-12-06 — Nameplates, Infrequent Orbs, gems in the Currency tab, base unlocks (user)

- **Nameplates**: an unhurt enemy shows only its name (and Rare affixes); once hurt it shows its health bar instead. A new **Nameplates** tab in Options covers: the bar on unhurt enemies, the name kept under the bar, level, life numbers, affixes, status icons, ally plates, plates on every nearby enemy, plate size, and a reset (`NameplateOptions`, saved in settings.cfg).
- **Weapon card**: a weapon's own "Adds X to Y <Type> Damage" now shows in its damage lines. Same type as the weapon: added to the main line. Otherwise: its own coloured line, with local increases applied.
- **Orb of Extraction** (`extraction`, new physical currency, 7% of chest/secret currency drops): takes a Monster Infrequent's perk (its first, if fused) off the item and into an **Infrequent Orb** (`PerkOrb`, keeps the rolled value). Right-click the orb, then click another item for the same slot that the perk can roll on. Limits: two perks per item, one boss perk, no Uniques or corrupted items. The item that lost its perk keeps its modifiers.
- **Currency tab**: the Crafting Bench is gone (an item left on it moves into a stash tab on load). Gems are stored there in a 12×5 grid, one column per kind and one row per grade; click to take one, Shift-click to take as many as fit. Gems count as currency for tab affinities.
- **Base types unlock by Area Level** (`BaseUnlocks`): before this, every line dropped from level 1. Now each weapon or offhand type has an unlock level from 1 to 36, and each later line of a type comes 6 levels after the one before. Armour: basic Armour, Evasion and Ward lines from 1, the second pure lines at 12, then hybrids at 18 (A/E), 24 (E/W) and 30 (A/W). Rings, amulets and belts: 1 to 30. The Base Type wiki shows "Found in Area Level XX+" for each base. All levels are my calls.
- **Plateau**: the invisible walls at the mesa's lip are gone, so you can jump the gaps or fall to your death (KillBox; knocked-off enemies die too and drop their loot). The distant mesas are now solid. This was the only generated map with walls over a void. The other walls stand behind ridges, cliffs, cavern rock or harbour quays, and boss arenas keep their rim walls.


## 2026-12-06 — Aurelia's own model (user)

- **New model**: Aurelia no longer uses the Dread Jaina WC3 model. `facet_aurelia.glb` is built with the facet engine by `tools/blender/facet_bosses.py` (2,526 tris, one 512 px atlas). Look direction from the user: a dark-elven sorceress. She has blue skin, a black hood, tall red collar blades, black plate with gilt trim, red pauldrons, a red tabard and back flaps, armoured boots, and a black staff whose gilt claws hold a fire crystal.
- **Elemental strands**: instead of spider legs, she has two Tyrael-style fans of glowing ribbons on her back, mixed frost, storm, fire and earth. They ripple and never flap:
  - The `elemental_strands` shader runs a slow wave from each strand's root to its tip.
  - The phase is different per strand, read from a baked second UV set.
  - `StrandRipple.gd` on `FacetAureliaModel` puts the shader on every "*Strand*" mesh.
- **Clips**: Sword_Attack for her staff melee, Spell_Simple_Shoot for her spells (`facet_aurelia` animation set).
- **Size**: `body_height_override` is 1.85 and `body_radius_override` is 0.35, because the strands would otherwise widen her capsule. A `facet_boss` budget category allows her 2.6 m wingspan.
- The old Dread Jaina files stay on disk, unreferenced.

---

## 2026-12-03 — Gems, tierless mods, typed flat damage, corruption overhaul, Strongboxes, caves, jagged rocks, fog (user)

**Fixes**
- **Sockets**: one size everywhere. Radius 10 px, shrinking only on very small cells (minimum 6), instead of scaling with the item (`SocketOverlay`). Socketed gems draw in their own colour.
- **Puncture**: the spike is now parented to the weapon tip (`PlayerArmRig.weapon_tip_node()`) and lies along the blade, instead of leaving from near the crosshair. Not visually checked: the capture harness only holds a greatsword.
- **Evade**: when an enemy's EVADED animation plays (a sidestep and lean), its attacks wait 0.25 s (`Enemy.EVADE_ATTACK_DELAY`; melee and ranged attacks check `is_evading()`).
- **Nameplates**: only Ascendants, Pinnacle bosses and Figment bosses always show one. Every other enemy shows a plate only when it's in combat with you, hovered, or within about 7° of where you're looking (`PlayerHUD.PLATE_LOOK_DEG`).

**Gems** (`Gem`, a Jewel): 12 kinds × 5 grades: Cracked, Flawed, plain name, Flawless, Perfect.
- Each gem gives a different bonus in gear than in jewellery (ring, amulet, belt).
- Damage gems (Sapphire Cold, Ruby Fire, Opal Pale, Topaz Lightning, Diamond Piercing, Iolite Entropic, Tourmaline Aetheric, Jasper Explosive, Onyx Kinetic):
  - In gear: 6/10/14/19/25% increased damage of their type.
  - In jewellery: flat damage of their type added to attacks, at 60% of a ring's flat roll for that grade's level.
- Emerald: crit chance in gear, crit damage in jewellery.
- Agate: attack speed in gear, cast speed in jewellery.
- Lapis: damage-over-time multiplier in gear, ailment tick rate in jewellery.
- Drops: 1.5% from monsters, plus Gemcutter's and Jeweller's Strongboxes.

**Tierless modifiers** (`ModRange`)
- There are no tier labels any more. Each modifier has one continuous range, from its lowest value anywhere up to the best its item level allows, and the value can land anywhere in it.
- The old tiers survive as hidden bands. Rolling, Item Rarity, Ascend and Settle still use them, mapped onto gapless stretches of the range.
- Alt view shows how high in the range a roll landed (%).
- Old saves are re-spread once on load (`mod_range` save flag).

**Typed flat damage** (`FlatDamage`): weapons and rings can roll "Adds X to Y <Type> Damage" for every damage type.
- Each type has its own shape:
  - Lightning is wild: 1–1 to 5–9 at level 1, up to 118–150 at the top (×1.6 on two-handers).
  - Cold is tight; Explosive is chunky; Entropic is wide.
- Ring lines are 45% of weapon lines and add to attacks.
- Each hit is split by the typed damage's share of the average hit, and each part is mitigated as its own type.

**Corruption overhaul**: 25% each:
- **No Change**.
- **Shuffle**: rerolls the modifiers. A Unique or Mythic becomes a Rare.
- **Overflow**: adds one explicit modifier past the 4-line cap.
- **Resocket**: rerolls the socket count. Up to 6 on two-handed items and up to 4 on everything else except jewellery, which keeps its own cap.
- Uniques can be corrupted now.

**Strongboxes** (league): replace every map chest.
- Six kinds, each leaning toward its own loot: Armourer (gear), Arcanist (currency), Jeweller (jewels and gems), Gemcutter (gems), Cartographer (Figments), Ornate (rare; everything, more Item Rarity, 3 waves).
- Pressing E breaks the seal. Smoke rolls over the floor, and 2–3 waves of 1–2 area packs rise from it. The box opens when they're dead, or after 90 s.
- The secret-room hoard is an Ornate box.

**Caves and secrets**
- Outcrop secrets on non-desert maps are now caves half the time: an open mouth into a rock hill, with a cracked wall at the back hiding an alcove with the encounter (`SecretRoomBuilder.build_cave`).
- Secret rooms are larger: the chamber is 9×9 (height 3.8), outcrops and mesas are wider.

**Rocks** (`RockMesh`): boulder heaps and ridges are faceted rocks instead of smooth domes.
- They're spheres carved by random planes, roughened with noise and flat-shaded.
- 10 types × 3 variants: boulder, block, slab, spire, shard, craggy, ledge, weathered, wedge, stack.
- Low, wide footprints skip the flat-topped types, and island heaps are taller, so no more giant flat discs.
- Collision is unchanged (sphere caps).

**Look**
- Rock wall sheets tile larger: forest 6 → 10 m, desert 6 → 9 m.
- Dungeon walls darken with grime toward their base, top and ends (`wall_edge_darken`): Undercroft 0.55, Foundry 0.5, Cellblock 0.45, Frozen Crypt 0.35.
- **Volumetric fog on every map family.**
  - Outdoors: a light haze (0.005–0.016) with some ambient light and the sun throwing shafts through it; it doesn't cover the sky.
  - Indoors: denser (dungeon 0.03, deep 0.035), lit by torches only.
  - Weather thickens it by up to ×2 and tints it.
- **Ambient motes** drift around the camera on every map: pollen (forest, wilds), dust (desert, dungeon), flakes (snow), soot (city), ash (pale), spray (coast), glowing spores (wetland, deep).

**Map variety** (`MapLayout._vary`): each map now nudges its style's knobs, seeded with the map so a restored map rebuilds the same:
- loops, branching, raised rooms and plazas ±30%;
- mound, hill and pass sizes;
- scatter and room counts;
- 50% chance to swap the grid's width and depth.

Cell, room and wall sizes stay as authored. A deeper pass waits on the user's notes on which maps feel off.

**Groundwork** (hooks, not yet used in play)
- **Creature types** (`CreatureType`): beast, aetherial, undead, demon, humanoid.
  - Set by faction: hollowed → undead, Karvis Legion → demon, refined aetherial and Veilborne → aetherial, the rest → humanoid. Synod golems are overridden to aetherial.
  - `damage_vs_<type>` (% increased) applies in `Enemy.take_damage`. No items roll it yet.
- **Movement**:
  - Letting go of jump while rising halves the rise, for short hops.
  - Holding jump through the top of the arc eases gravity to 0.55 for a moment.
  - Coyote time, jump buffering and air control were already in.
- **Jump puzzles**:
  - `JumpReach` works out the reachable gap from the player's own physics (2.5 m apex, about 1 s of air on a level hop).
  - `JumpPuzzleBuilder` lays platform chains with every gap inside reach. Difficulty shrinks the platforms, widens the gaps (35% → 80% of reach), raises the climb and allows sprint-only hops.
- **Bounties** (`BountyBoard`):
  - Offering an item posts a hunt against one creature type: 15–80 kills, with reward Item Rarity 0.2–3.5 by the offered item's rarity. At most 3 at a time.
  - Kills are counted. There's no UI or payout yet.
- **Covenants** (`Covenants`, `GameState.covenants`, saved):
  - Three placeholder orders: Ember Vigil, Tide Concord, Veiled Choir. Each has its own turn-in token (10 rep each).
  - Rank breakpoints at 100/300/700/1500 rep unlock vendor recipe ids.
  - Each order has 2 Ascendancies of 6 keystones. You pick one Ascendancy and hold 4 keystones, one per trial cleared; switching Ascendancy refunds your keystones.
  - Trials 1–4:
    - 1: jump puzzle
    - 2: gauntlet and boss
    - 3: jump puzzle and boss
    - 4: hard jump puzzle, gauntlet and boss
  - Names, keystones and recipes are placeholders. None are wired to stats or a vendor.

**Tests**
- New `tests/v1203/test_1203`: 160 checks, 0 failures.
- Map sweep: 1511 checks, 0 failures.
- `test_siphon` 57/0, `test_jewels` 48/0.
- `test_shard`: dropped its old Blessed-tier implicit check. 6/0.

## 2026-11-27 — Crafting tightening, Ascend, neater plates, three boss frames (user)

- **Focus-only lines**: the 15 damage conversion and Gain as Extra lines no longer appear in unfocused Siphon crafts (`CraftingResolver.FOCUS_ONLY_STAT_PREFIXES`). A family-focused craft can still roll them, and drops still roll them. Unfocused pools are now: amulet 59 lines (was 74), gloves 41 (was 54), ring 36 (was 51).
- **Prefix/suffix by hand** (`GearModifierPool.AFFIX_SIDES`): each rolling line's side is listed explicitly instead of guessed from words in its stat name. Prefixes are raw power: damage, flat defences, Life, Mana, conversion, penetration, skill levels and ailment defence. Suffixes are attributes, resistances, speed, crit chance, sustain and utility. Splits at item level 83: helmet 19P/19S, body 22/16, gloves 17/24, boots 15/13, shield 23/18, amulet 35/24, belt 11/15, ring 17/19 (ring was 37/14, body 26/12). Items already rolled keep their sides.
- **Offence and defence families**: a damage-type focus (Fire, Cold...) now offers only lines that deal or scale that damage. Resistances, damage taken, ailment defence and attributes lose their damage-type tags and keep their own families: Resistance, Resilience, Attributes (`GearModifierPool.is_defensive()`). For example, Fire focus on a ring no longer offers Fire Resistance.
- **Ascend** (new Siphon craft): raises the modifier you pick by one tier, up to the best tier the item's level allows. The value keeps its place in the new range. It's paid in **boss residue**: 20 base, rising with the item's craft count like every craft. Tier 6 to Tier 1 on a fresh ring cost 146 boss residue in a test.
- **Mob plates**: the name now uses the heavier serif cut (the regular cut's thin strokes broke up into grain at small sizes). All text uses outlines instead of 1px shadows and is snapped to whole pixels. The frame is drawn only at the corners: each edge's stroke runs a fifth of the width in from both ends (`AetherStyle.corner_frame()`).
- **Three boss frames** (`BossHealthBar.Style`), each with a small tag above the name:
  - **Ascendant**: narrow, with ember-orange corner brackets.
  - **Figment boss**: gold corner brackets, diamond end caps and a crest under the bar.
  - **Pinnacle**: widest and tallest, with a full double gold frame, curled corner flourishes and blade wings with pulsing gems. A light runs along the frame, a slow sheen crosses the fill, and the "PINNACLE" tag sits between ornamental rules.
  - All three show Life and percent inside the bar and the level in gold above its right end; the running damage total moved to the top left.
  - Pinnacle bosses are found by scene (`Pinnacle.is_boss()`).
- `test_siphon`'s unaffordable-craft check used gloves whose only open slot was a suffix. Cold Resistance is no longer in the Cold family, so the check now uses a fresh item.

## 2026-11-27 — Five save slots (user)

- `SaveManager.SLOT_COUNT` 3 -> 5. Existing saves keep their slots; Slots 4 and 5 start empty.

## 2026-11-27 — Mob plates, corpse spells, undead allies (user)

- **Mob plates** (`EnemyHealthBar`): a thin dark bar with the Life and percent written inside ("10 (14.1%)"), the monster level in gold above its right end, and the name in its rarity colour underneath (Rare affixes and status icons below that). Ward is a cyan line along the bar's top. Plates now show over **every** creature in view within 30m (`PlayerHUD.ENEMY_BAR_RANGE`), not only hovered or in-combat ones. Line-of-sight checks are cached for 150ms. Bosses and lone Ascendants still use the big bar once engaged.
- **Corpse Explosion** (new Explosive spell, replaces Corpse Burst via `SkillTome.MERGED`). Explodes the corpse at your crosshair: the spell's hit plus 10% of the dead enemy's max Life (was 6% Fire), in 3.5m. Web: Chain Reaction, Fat of the Dead (+3%/point), **Mass Detonation** (+1 nearby corpse per point, up to 3 total).
- **Vendetta** (new curse): an enemy that dies cursed explodes for 10% of its max Life x curse strength as Explosive damage in 3.5m. Cursed neighbours it kills go off too. Standard curse web (Hex Potency, Lingering Hex, Hex Aura, Contagious Hex).
- **Dredge** (new, ground-targeted): drags 5 corpses up around the target. They're kinds that live in the area (any non-boss monster alive or dead here; Hollowed ghouls/shamblers where nothing lives). Monster level is 4 x spell level, **capped at the Area Level** (player level outside a Figment). Web: Mass Grave (+1 corpse/point), Old Bones (+3 levels/point). Dredged bodies never join the fight and give no rewards (`Enemy.spawn_as_corpse`, `level_override`).
- **Reanimate** (new minion spell): raises the corpse at your crosshair as a faithful ally of its kind and level. Not Ascendants (bosses leave no corpse). 2 at a time (+1/point Legion), oldest replaced. Ranged kinds stay ranged.
- **Restless Dead** (new minion spell): raises any corpse as a zombie: 1.6x Life, 0.6x damage and 0.75x speed of a reanimated ally. 4 at a time (+1/point Horde).
- **Undead allies** (`UndeadAlly`): wear the monster's own model and clips with a green tint (rot-green for zombies), hunt enemies within 24m of you, and follow you between areas until killed (`GameState.undead_allies`, not saved to disk). Life and hits both scale with monster Life growth, so an ally kills a same-level monster of its kind in about 6 hits; Minion damage, Minion attack speed and +3% per spell level apply. Green plates show their Life.
- **Enemies fight allies** (`Enemy._pick_ally_target()`): a rank-and-file enemy turns on the nearest ally that's closer to it than you are. Melee swings and ranged shots resolve against the ally. Bosses ignore allies.
- `Corpses.register()` held the corpse in its expiry lambda, which errored once the body was freed early; it holds the instance id now.
- New test `tests/undead/test_corpse_spells` (21 checks). `tests/mod_pool/dump_mod_pool` prints each slot's craftable pool, tier odds and family sizes.

## 2026-11-27 — Item Rarity unification, chaff culling, jewel and Tome drops (user)

- **Item Quantity only comes from Figment mods** (`Loot.multipliers()`). Gear, the Figment Tree and enemy affixes give Item Rarity instead. The gear `item_quantity` line is `no_roll` and can't be crafted. Items that already have it, and old Magic Find, count as Item Rarity: 1 Quantity = 3% Rarity, 1 Magic Find = 2%. Belts can roll Item Rarity now.
- **Figment Tree**: Wandering Memory gives +8% Item Rarity (was +3% Quantity), and each family notable gives +15% Rarity in that family (was +6% Quantity). The new key is `family_rarity:<family>`.
- **Enemy affixes**: `item_quantity_bonus` is 0 on every affix. To keep drop counts about the same, `Loot.RARITY_EXTRA_ROLLS` goes up: Elite 0.65, Champion 1.9, Ascendant 4.25 (were 0.5 / 1.5 / 3.0).
- **Item Rarity raises modifier tiers** (`Loot.tier_weight_scale()`). Each tier's roll weight is scaled by 1 + (Rarity - 1) x closeness, where closeness is 1 for the best tier allowed and 0 for the worst. At +100% Rarity the best tier is twice as likely. This covers gear, weapon library and jewel/Lens modifiers. Crafting and vendor stock roll at x1.
- **Item Rarity adds quality** (`Loot.roll_quality()`). 15% x Rarity of dropped weapons, armour and shields (75% at most) roll 1 to 5 x Rarity quality, capped at 20. The rest up to the cap is left for crafting.
- **Chaff culling**: from Area Level 20, only 35% of Common gear drops land (`Loot.is_culled()`, on enemies and chests). The untiered starter bases (Worn/Crude/Battered...) stop dropping past item level 12 (`ItemRoller.STARTER_DROP_MAX_LEVEL`). Tarnished Ring (+4 Agility) no longer rolls.
- **Jewels never drop Common**: every jewel is Uncommon with 1 modifier, and has a 50% x Rarity chance of a second one. A Common jewel had no modifiers and did nothing. Drop chance is 2% per roll from enemies (was 4%) and 3% from chests (was 6%).
- **Skill Tomes** drop at 3% per roll (was 8%). The **Gear Shop now sells Tomes** for 3 basic skills you don't own (`GearShop.TOME_ABILITY_IDS`: Spark, Cinder Lance, Thunder Javelin, Frost Nova, Nova, Puncture, Rake, Manasaber, Booming Blade, Blink, Battle Cry, Frost Armor, Mage Armor). Each costs 60 Gold x `AreaLevel.gold_scale(player level)`, and buying one learns the skill. Auras, curses, minions, channels and limit skills only come from drops.
- The Unique Wiki's Magic Find slider is now an Item Rarity % slider. The character sheet shows Item Rarity only.

## 2026-11-27 — Ailment Threshold, ailment visuals, corpses, Rake, Mage Armor, Frost Nova, AoE markers (user)

A feedback batch from the user.
- **Ailment Threshold** (`StatusEffectComponent.ailment_threshold()`). Non-damaging ailments (Chill, Freeze, Shock, Electrocute, Unraveling, Pallid, Scorch) now need hits that could cause them to build up enough damage against the target's threshold. Then a successful chance roll lands the ailment and spends the build-up. Each ailment builds up on its own. Build-up holds for 3s after the last hit, then drains at 50%/s. Damaging ailments (Bleed, Ignite, Aetherburn) skip the threshold, as do zero-damage applications (field ticks, stance riders). Enemy threshold: 25% of max Life, x1.3 Elite, x1.6 Champion, x2 Ascendant, x2.5 bosses. Each Chill needs a third of the threshold, so a Freeze (three Chills) costs one full threshold. Player threshold: 50% of max Life plus gear; enemy hits build up against it in `apply_effect()`.
- **New player mods**: +Ailment Threshold (flat and increased), % reduced effect of Physical / Elemental / Esoteric Ailments on you (scales strength, DoT damage and stun length), and Unaffected by Ignite / Chill and Freeze / Shock / Electrocute / Bleed. They roll on armour, shields and jewellery. % chance to ignore Ailments already existed.
- `apply_effect("freeze")` did nothing before (no case for it), so Frost Nova's old **Deep Freeze** twist never froze anything. Freeze can now be applied directly.
- **Ice Pulse is now Frost Nova** (id `ice_pulse` kept for saves). It applies Freeze then Chill at 75%, its hits count 3x toward the Freeze threshold (`Ability.ailment_buildup_weight`), and it costs 14 Mana (was 8).
- **Static Discharge folded into Nova** (`SkillTome.MERGED`). Nova arcs into every enemy it hits and on to the next, and can Shock or Electrocute. Its web gained Capacitor, Grounded and Chain Lightning. Saves, loadouts and tomes with Static Discharge get Nova (`SaveManager._migrate_merged()`, `ItemSerializer`).
- **Rake** (new Skill, Kinetic, slashing weapons). It slashes a 120° arc and tears out each enemy's Bleed, which then deals 120% of that Bleed's whole damage at once, ignoring Armour. Web: Open Wounds (an unbleeding enemy is left Bleeding), Spatter (40% of the burst to enemies within 3m), Deep Rake (+15% per point).
- **Mage Armor** (new Aetheric toggle). While it's on, a share of each hit you take is paid from Mana at 1 Mana per damage. Damage over time isn't covered, and nothing drains while you aren't hit. The share is 15% at level 1 to 35% at level 20 (cap 50%). Web: Attunement (8% less Mana per damage per point), Deep Weave (+3% share per point), Mana Bulwark (+10% while above half Mana).
- **Death Shroud / Pale Pyre**: two nodes behind Pale Pyre. Kindling gives +15% more pyre damage to enemies per point (3). Pyre Fuel adds +10% of max Life and Ward to the enemy burn per point (3); your own burn is unchanged.
- **Corpses** (`Corpses`): enemies with a death clip now lie as corpses for 20s (30 at most, oldest first) instead of fading 1.5s after it. Bosses still fade. **Corpse Burst** (new Fire spell) explodes the corpse nearest your crosshair for its hit plus 6% of the dead enemy's max Life, in 3.5m. Web: Chain Reaction, Fat of the Dead.
- **Ailment visuals** (`AilmentVisuals`, `ailment_overlay.gdshader`): Ignite smoulders with glowing cracks and embers. Shock crawls with lightning veins and stray arcs. Electrocute is brighter, arcs constantly and shakes the body. Chill frosts the body and Freeze thrusts an **IceSpike** up from the ground around it, which cracks away on thaw. Bleeding enemies drip and leave small spots under them.
- **Corpse looks by killing blow** (`Enemy.last_damage_type`): Fire chars the body with dying embers, Lightning leaves it twitching with arcs, and Cold freezes it as a frosted statue partway into its death clip. An enemy killed while Frozen shatters the top of its ice spike (no damage).
- **AoE markers** (`BossTelegraph`, `aoe_marker.gdshader`): one shader marker for circles, strips and cones. A bright wave front sweeps out from the origin and reaches the outline exactly when the hit lands, filling the area behind it, then flashes. Strips now sweep from their start. Persistent hazards pulse. The API is unchanged except `dim()`.
- **Mob density**: every layout now fills to the same count (`GeneratedMap.MAP_MOB_TARGET` 55, before Pack Size mods). Pack spots are gathered per layout and packs go round them until the count is met, up to 4 rounds. Open maps had up to ~100 and indoor maps 10-30.
- **Tooltips**: item, spell and Slate cards were drawn at 74% opacity; now 90%.
- **Blood**: heavy hits and kills also throw a few thick, slow gouts, and Bleeding enemies drip.
- **Spell effects pass**: Nova gets forked ground bolts, a crackling ring and a scorched mark. Frost Nova gets a ring of ice spikes that bursts up as the wave reaches it. Blizzard gets a turning cloud deck, wind-swirled snow, ground spindrift and heavier icicle impacts. Thunder Javelin crackles along its path, arcs into each enemy it pierces and scorches where it lands. Spark pops on hit and fizzles out. Death Shroud raises pale motes inside its radius, brighter under Pale Pyre.
- Scripted boss ailments still always land (`StatusEffectComponent.apply_forced()`, which skips the threshold; Unaffected and ignore chance still apply): the Lord of the Elements' unparried Cold Strike now Freezes directly instead of stacking three Chills, and Aurelia's element reactions use it too. Other boss and enemy ailments on the player build up against the player's threshold.
- New test: `tests/ailments/test_ailment_threshold.tscn`. Spell-test dummies (1,000,000 Life) set `StatusEffectComponent.threshold_scale = 0`.
- **Ailment look fix (user: shock "a bit much", Ignite "looks awful")**: the overlay noise used each model's local units, which for imported models are far from metres, so Shock and Ignite became a fine glitter over the whole body. The noise is now measured in metres from the model's origin. Shock no longer paints the body: it shows only a faint flickering rim, and the look comes from short arcs crawling over the body surface with spark crackles (2-3 at a time and faster for Electrocute; now and then one leaps to the ground). Ignite is a soft flickering orange smoulder at the edges, strongest low down, plus small flame licks and embers. The crack pattern is kept only for burnt corpses. The Freeze ice is dimmer (it bloomed to white). Look check: `tests/ui_capture/capture_ailments.tscn -- <out> shock,electrocute,ignite,freeze <times>`.
- **Base Mana regeneration is 5% of maximum Mana per second** (user, `Player.BASE_MANA_REGEN_PERCENT`), replacing a flat 5/s plus 0.5%. The old flat part was about 15% per second at level 1 (34 Mana), which outran every aura and toggle drain, so they cost nothing until around level 15-20 (found 2026-11-05, now fixed). At level 1 base regen is about 1.7/s. Gear regen adds on top as before. `test_pale_curses` passes again. The skill web test called the old `_migrate_meteor()` and now calls `_migrate_merged()`.


## 2026-11-20 — Strongest ailment holds, blood pools, Grenade Launcher, hurt distortion (user)

A feedback batch from the user.
- **Only the strongest damaging ailment takes hold** (`StatusEffectComponent._takes_hold()`). Before, every new Bleed replaced the running one, so a small hit could overwrite a big crit Bleed. Now a weaker one does nothing (it doesn't refresh the duration either), and one at least as strong replaces it. Ignite and Aetherburn follow the same rule. An Enhanced application only stretches the duration when it actually took hold.
- **DoTs and crits** (user asked; no code change): a DoT never crits per tick. It's a share of the hit that applied it, so it's crit-sized when that hit crit. Puncture works the same way: its stab is a weapon hit with the weapon's crit, and its Bleed (Hemorrhage, or gear) comes from that hit. The "half and half" was the old overwrite rule: a crit Bleed got replaced by the next non-crit one.
- **Monsters crit 5% of the time by default** (`Enemy.BASE_CRIT_CHANCE`). The Figment crit mod adds its chance on top, and it's still the only thing that raises monster crit damage (x1.5 base).
- **Intellect no longer scales Ward.** Ward is the gear's Ward times % increased Ward. The text on the character sheet, glossary and Defence wiki changed with it.
- **Dev mode crafts for free** (`Residue.is_free()`): Siphon crafts still show their cost but don't need or spend Residue, and Tempering, the Shard and Empower Figment aren't used up. Headless runs always pay, so the cost tests still mean something with Dev mode on.
- **Blood**: each hit now lays 2-4 small round pools over each other under the wound and one long streak running out of them the way the blow went (`BloodFx._pools_and_streak()`, the round `blood_0/1` and the streaked `blood_2/3` textures, stretched). The landing clusters stay the same size. The splat cap went from 100 to 140.
- **Sockets** are drawn on the item itself, Diablo II style (user: "be more pronounced... gemming up our gear"): big recessed holes with a bronze rim, laid out over the item's body (a column on narrow items; 2x2, 2-1-2 or 2x3 on wide ones), and a socketed jewel shows as a cut gem in its rarity's colour (`SocketOverlay.layout()`). Always Show Item Sockets is now on by default. New setting: **Hide Item Sockets** (never shown, even on hover).
- **Siphon** (user picked "repeat and keep the target" from the crafting ideas): the family picker used to drop back to Unfocused after every craft and every new item; now it keeps its pick whenever the new list has it. R crafts again with the same craft, family and payment, and 1-N pick a Foresight outcome (the buttons show the keys). The item in the box when you close goes back in when you reopen, if you still carry it.
- **Hurt distortion** (`AudioManager.play_hurt_distortion()`): a 0.6s overdrive and low-pass dip on the Master bus when an enemy crit lands on you or a hit drops you below 35% Life. Crits are rolled before a hit travels, so `Enemy.roll_crit()` announces each crit amount (`EventBus.enemy_crit_rolled`) and `Player.take_damage()` matches the hit that arrives with it.
- **Aurelia's Staff Sweep** could not be dodged. It aimed at wherever you stood when it landed, not where she faced at the start of the telegraph, and it reached 0.4 m past the telegraph. Its circle telegraph also didn't show that only the front 140 degrees gets hit. Now it aims as the telegraph starts, the telegraph is a cone of that shape, the hit stops at its edge, and the reach is 4.2 m (was 5). One dash back from melee range gets you out.
- **Grenade Launcher** (new crossbow type, `gen_grenade_launcher_*`, made by `tools/generate_grenade_launcher_line.gd` from Crossbow line 1): same levels, requirements and sockets as the crossbows, Explosive damage, +12% increased Explosive damage implicit. It fires a round that lobs on an arc (28 m/s, 9 m/s² drop, tipped up 4°) and bursts on impact over 3.2 m (increased Area of Effect widens it). Damage scale is 2.6 (the Crossbow is 3.285), the cycle is 2.5s, base crit is 5%. It uses bolt ammo rules, so quivers fit it. The model is the crossbow with an iron tube on its tray (placeholder); it has its own icon.
- New test: `tests/v1120/test_1120.tscn`.

## 2026-11-08 — Caverns, a high Plateau, sandier coasts (user)

The user asked whether Caves and Underground Sea should be craggier ("Mines could also be part of the Caves family"), said Plateau should be "up high, opposite of the walls", and that Beach and Shore need sandier ground and a better shoreline.
- **Cavern layout** (`MapLayout.Kind.CAVERN`, `TerrainBuilder.build_cavern()`): Caves, Underground Sea and Mine are rounded chambers on narrow winding tunnels (`OrganicField.CAVE_SHAPE`). The walls are full-height rock faces built from the outline, with vertices pushed into the rock by 3D noise so they read as broken stone. There's a lumpy rock ceiling (10.5 m+, bulging down) with stalactites, on render layer 19 (`CAVE_CEILING_LAYER`) so the minimap and Map screen leave it out. Raised chambers are rock shelves with climb links. Rocks and stalagmites line the wall feet. Each chamber gets a fill light and torches on the rock (the style's wall lights), flooded chambers (Underground Sea) a broad shallow pool, and the Vault an altar opposite its way in.
- **Mine** joins the Deep family. The style id stays `dungeon_mine`, so saved Figments and clears still count.
- **Plateau** is now a highland open field (`MapTileset.highland`): the ground is a mesa top whose edge drops 70 m to a hazy valley with other mesas standing on it. It has no ridges, just invisible walls at the lip and a broken rim of rocks; terraces stop at the lip. Before, it was a canyon with walls rising around you.
- **Beach and Shore**: sand ground (the Barrens desert sheet, paled with `ground_desaturate`; Shore keeps rock patches). Each sea side is one continuous strip of shallows whose shoreline wanders in and out about 6 m (noise). It fades in toward the shore with a band of broken, moving foam (`river_water.gdshader` `foam`). Wading follows the same wavy line.
- Caves were lit brighter. Capture harness: `edge` (the field's lip, `CAPTURE_EYE`/`CAPTURE_TILT`) and `shore` views, `CAPTURE_NOFOG=1`.
- Saved for later (user): **Atoll** and **Sound** styles.

## 2026-11-08 — Organic open fields and canyons (user)

The user clarified the 2026-11-07 ask: open maps "feel like squares and generate similarly... like chunks in Minecraft", where PoE maps have unique shapes. Everything was still built on the 28 m cell grid: square borders, ridge lines along cell edges, box terraces, straight canyon walls. The grid L/T/plus outlines from yesterday were still made of squares.
- **`OrganicField`** (`levels/generated_map/OrganicField.gd`): the MapGraph still places packs, the start and the Vault, but each cell's site is jittered off its centre. The ground is the union of a rounded clearing per site and a corridor per connection, with a noisy edge (a signed distance field). The grid's edge is trimmed in big slow bays but never cuts a site's core or a corridor's middle. Marching-squares contours give the outline.
- **Open fields** (all but flooded maps and the Park): ridges, edge walls and the tree line follow the outline. Small enclosed gaps become a rock heap, or a rock outcrop extruded from the gap's own shape when it sits on a ledge. Deep blocked ground is filled with heaps. Open fields with no rivers, streams or sea now use a winding carved graph over 68-85% of the grid (start at an edge, loops) instead of every cell. River and shore maps keep every cell (channels need full rows) and get their shape from the outline and gaps.
- **Terraces** are organic plateau polygons (contours of the raised sites) extruded with a floor-textured top and rock sides, with convex-piece collision. `terrace_top()` reads polygons. One climb link per connection that steps up, where the line between the sites meets the plateau edge (or beside it). Ridges that would straddle a ledge are skipped. Embankments are rectangular-field only, so organic maps don't use them.
- **Canyons**: rounded basins and narrower winding passes, cliff blocks along the outline, rock spires for small gaps, and a flat mesa cap over the rock between basins (visual only), instead of a grid of blocks.
- The boss dais turns so its ramps land on the Vault's own ground. Packs, chests, pools, hills, mounds, scatter and league sites stay inside the ground and on one level.
- Unchanged: dungeons (rooms), streets, flooded island maps and the Park.
- Found while testing: a rock wall now runs halfway between neighbouring sites that aren't connected. Without it, close clearings merged into a shortcut the graph doesn't have (it bypassed Badlands' required climb). Plateaus are wider than their clearing (no walk-around ring) but stay out of lower neighbours' cores and the Vault's dais area. The secret rock goes to dead ends, or only very roomy through-cells. Ridges sit mostly past the edge (about 2 m into the field, not 7). Hills stay off plateaus: a hill's sphere collider bulged out past the plateau edge at ground level and swallowed the navmesh there.

## 2026-11-08 — Fewer WC3 sounds: block, evade, map ambience (user)

The user found some WC3 sounds out of place, including the evade and block sounds.
- **Blocked** (an enemy's front guard and the player's shield block) now uses the Sonniss "Metal Shield Block Hits" cuts already in `assets/sfx/combat/` instead of the WC3 clangs, at -3 dB.
- **Evaded** played a WC3 boss whoosh pitched up 1.5x. It now plays a soft air swish (`SoundLibrary.evade_swish`, three variants generated from filtered noise with ffmpeg, so no license).
- **Map ambience**: the two stylised WC3 day beds (Sunken Ruins wetlands, Barrens day) are gone. Tropical Island, Plateau, Scrubland, Savannah, Bayou and Jungle now layer the existing forest, river and wind beds. The plain WC3 water loops (waves, cave drip, lake) stay, rebuilt into 60 s beds (two offset, slightly detuned layers) so the few-second source loop doesn't repeat audibly. Any of them can go if they still sound off.

## 2026-11-07 — 14 new map styles, map shape variety, league sites (user)

The user asked for new tilesets (Beach, Shore, Ocean, Volcanic Island, Tropical Island, Plateau, Mesa, Underground Sea, Caves, Scrubland, Savannah, Taiga, Bayou, Jungle; Badlands and Tundra already existed). They also wanted the existing maps made less samey ("the same square layouts"), with space set aside for league content to spawn later.
- **Map shape per run**: styles roll a grid size per map (`grid_options`, e.g. 7x3, 6x4, 8x4; long grids start at a short end). Open fields also roll an outline (`field_shapes`: rect, L, T, plus, ring, zigzag, blob). Cells outside the outline are a crag of high ground, or open sea on flooded maps. Rooms, canyons and streets get loop links between neighbouring rooms. Loops never bypass a step of the start-to-Vault route, so the v5.2 rule that the Vault needs a climb still holds. All 21 non-Park existing styles got grid options, and the open fields also got outlines.
- **League sites**: every map keeps 1-2 open sites (up to 7 m radius, at a room, cell or plaza centre, never next to each other) clear of props, hills, mounds, pillars, chests, pools and the secret. `MapEncounters.LEAGUE_TABLE` is empty. A mechanic added there gets built on each site with `setup_site(map, site)` and saved across a portal trip. Packs still spawn in sites until something claims them.
- **Water**: whole-field shallow sea with hill islands (`flooded`), sea strips along 1-2 outer sides opening onto deep ocean (`sea_sides`), shallow pools (`pools_per_cell`) and ankle-deep flooded rooms (`flooded_room_chance`). You wade wherever your feet are below the surface. Per-style water colours. Still water ripples in world space, with an integer hash (the float hash tears under Forward+).
- **New families**: Coast, Wilds, Wetland and Deep, each with Figment Tree forks (Salt and Spray, Open Country, Mire Memory, Echoing Dark), sky, render preset and weather odds. Plateau and Mesa join Desert; Taiga joins Snow. That's 36 styles in total, so the tree has 108 points.
- **Assets**: six new WC3 doodad kits (`ruins`, `volcanic`, `wilds`, `bayou`, `deep`, `taiga`; about 355 MB before export). 53 duplicate textures were dropped against existing ones (`texture_links.json`), along with unused ground sheets. Five ambience loops were pulled from the WC3 install and loudness-matched (waves, wetlands, cave drip, lake, savanna).
- **Fixes found on the way**: dense scatter could wall a cell off (a 3.2 m lane is now kept between joined cell centres). Terrace climb links could land under boundary ridges/fins at a face's end, including the embankment "cliffiest spot" at the field edge (River Valley); they now stay in the open middle. Embankments only build on rectangular fields, because inner-edge ridges buried them on rings. A stream or river between two raised cells cuts both terraces back to a ravine, and no link led out of it. This bug predates this batch: a terrace ringed by water had no way up for enemies. Each raised side now gets a link down into the ravine (at a ford on a river). Chest spots could fall back to the world origin (a typed-array ternary raised an error mid-function); chests now skip a cell that has no free corner.
- **Tests**: `tests/maps/test_map_sweep.tscn` (every style x 3 seeds: start-to-Vault path, reachability, league sites clear, water present). v451 and v472 were updated for 36 styles. v520, v473, v479, navigation and portal pass.
- **Judgment calls, unconfirmed**: Ocean is reef flats with small islands, deep trenches and fords, not open water. Bayou uses Felwood (sickly green). Taiga uses snowy Lordaeron trees, because WC3's Northrend pines render bare. Volcanic lava is texture and props only, with no damage. Underground Sea floods about 55% of rooms. Numbers (fog, density, wade slow 0.88-0.9 in the sea, site count and radius, loop chances) are all mine. The ambience loops are WC3 sounds; the user has found old WC3 sounds cartoony.

## 2026-11-07 — Faster Figment bosses (user)

- Figment bosses felt slow. They walked at 1.3-1.8 m/s against 3.5-5 m/s for regular monsters. Base speeds now run 2.6-3.2 m/s (`FigmentBoss.PROFILES`): melee bosses get about double, and the two ranged ones (Cold, Aetheric) go to 2.6. Map movement-speed mods still stack on top.

## 2026-11-07 — Frost Adept runs Aurelia's animations (user)

The user found the Frost Adept's model didn't work right, and asked whether Aurelia's animations could drive it instead of removing the mob.
- The two models share no skeleton: the Winter Mage uses the classic WC3 rig, and Aurelia (Evil Jaina) uses the Reforged HD rig. The new `tools/mdx_pipeline/mdx_retarget.js` bakes Aurelia's clips onto the Winter Mage rig at conversion time. Each mapped body bone takes Aurelia's world-space rotation away from her idle, applied on the Winter Mage's own idle. Root and chest follow her movement, scaled x1.63 by hip height. Hair, cape and effect bones keep the Winter Mage's own idle.
- The Frost Adept's .glb gains seven clips (Aurelia Stand, Stand Ready, Walk, Attack, Spell, Channel, Death), and its animation set now uses them. The Winter Mage's own clips are still in the file.
- The staff keeps the Winter Mage's grip, so in Aurelia's Spell it points forward at the target instead of upright. Not yet looked at in a live fight.

## 2026-11-07 — Gain as Extra damage (user)

- New hook: **Gain X% of Damage as Extra <Type> Damage** for all nine damage types (Kinetic, Piercing, Explosive, Fire, Cold, Lightning, Aetheric, Entropic, Pale) (`gain_as_extra_*`, `StatSheet.get_extra_damage_gain()`). It's worked out from the hit after conversion and added on top as extra parts, each mitigated as its own type in `Enemy.take_damage()`. Hits only, not DoT ticks, same as conversion.
- It can't count itself (user): a part never gains extra of its own type (Fire doesn't gain extra Fire), and the extra damage is never a source for more extra, so several Gain mods don't stack off each other.
- Rolls on gloves, amulets and rings at 7-10% (Tier 1), with the matching type's brand tag. Numbers unconfirmed.
- **Seven conditional MI perks** use the same hook (`PerkEffects.extra_damage_gain()`, read before the hit lands, so the same can't-count-itself rules apply). Names, slots and numbers are my calls:
  - Infernal's Cinders (Boots, Legion Infernal): 20-30% as Extra Fire against Ignited enemies.
  - Frost Adept's Rime (Helmet, Synod Frost Adept): 20-30% as Extra Cold against Chilled enemies.
  - Justicar's Sentence (Ring, Directorate Justicar): spell hits gain 15-25% as Extra Pale.
  - Dread Matron's Blight (Belt, Dread Matron): 20-30% as Extra Entropic against enemies below half Life.
  - Pikeman's First Thrust (Body Armour, Directorate Pikeman): 30-45% as Extra Piercing against enemies at full Life.
  - Sea Dog's Broadside (ranged weapon, Unchartered Sea Dog): ranged weapon hits within 6 m gain 25-40% as Extra Explosive.
  - Destroyer's Overflow (Ring, Veilborne Destroyer): above 80% Mana, gain 15-25% as Extra Aetheric.
- These seven enemies had no MI drop before. The perks also go to slots that had few perks before (Boots, Helmet, Belt, Body Armour, Ring), and Justicar's Sentence and Destroyer's Overflow are spell-friendly.

## 2026-11-07 — Permafrost ground, Aurelia ground, embers (user)

- **Permafrost** is its own ground kind (`GroundFx.Kind.PERMAFROST`, `SpellFx.Mark.PERMAFROST`). It's a thick, glossy, dark-blue ice sheet split into plates by white fractures, with trapped bubbles, a raised rim of frozen chunks, heavy cold fog and falling flurries. Chilled stays a light frost dusting. The user's distinction: chilled ground slows, permafrost slows *and* damages.
- **The Permafrost twist (Ice Pulse) now deals damage**: 25% of the pulse's hit per second as Cold (`PERMAFROST_DPS`, the same rate as Ember Trail), on top of the slow. It only slowed before. The tooltip says so.
- **Aurelia's fire pots** are burning ground (embers, light, glowing cracks) under their ring of flames, instead of the flat fire-pool plane. It stays hot until the pots clear, then fades in 0.4 s. The plane remains only for Compatibility.
- **Earth Wheel**: each quake splits 6 glowing fissure patches open across the danger zone, which close again before the next quake.
- **Burning ground**: the flame-tongue sprites ("weird bloom orbs", user) are gone. Instead, many embers swirl up off the coals, cooling from white-gold to dull red, a few fat embers drift low, and a puff of embers goes up when the fire lands. The char has more glowing ember spots.
- Fix: `GroundFx.expire()` on a long-lived patch made it vanish instantly instead of fading; it now fades over the given time.
- Capture harness: `capture_aurelia.tscn` has a `pots` mode and keeps the player alive in `wheel`. `capture_ground_fx` kind index 6 is Permafrost.

## 2026-11-07 — Model pipeline, Maul, new chestpieces and two enemy models (user)

The user wanted a pipeline that makes models that work well for the game, starting with a two-handed mace, a Directorate trooper, the Hollowed Shambler and a few chestpieces.
- **Pipeline** (`.claude/skills/aether-models/SKILL.md`): `tools/blender/aether_kit.py` adds baked wear (a vertex-colour layer: lighter edges, darker creases, soft grime; `_w` materials), bevels and weighted normals, body measurement by ray cast on the UAL mannequin, UAL-skinned characters and EEVEE review sheets. Models live in `tools/blender/build_aether_models.py`. `tools/models/validate_glb.py` + `budgets.json` hard-check size, triangle and material budgets, grip markers, skeleton and clips. `tests/models/check_models.tscn` checks the Godot import, and `tools/model_post_import.gd` sets "vertex colour as albedo", which Godot's glTF importer drops.
- **Maul** (two-handed mace; new weapon type, 15 bases from the Claymore tiers at +10% damage, all with the +16% Stagger Effect implicit). It uses the heavy swing family and the Greataxe's motion value and swing time. Placeholder stances: the Mace's Overhead Slam (bigger and slower: 0.8 s charge, 2.8 m radius, 1.8-3.1x) and Fortify (50% reduction). Six-flanged head with an Aether channel that glows in the damage colour.
- **Chestpieces** (ground drops): Plate (cuirass, fauld, gorget, pauldrons), Brigandine (riveted wool, skirt, belt) and Padded Coat (quilted gambeson) are rebuilt on the shared body at about 4.5-5k triangles each.
- **Enemy models reverted** (user): code-built Directorate Trooper and Hollowed Shambler models were tried and judged well below the WC3 models the user picked and likes. The Shambler keeps its WC3 model; the Directorate Soldier stays modelless. The build targets remain in `build_aether_models.py`, but their .glb files were removed. Mobs stay on the WC3 path (or AI-generated meshes once a generator is enabled in the Blender MCP); this pipeline is for doodads, campaign props, weapons and armour.

## 2026-11-07 — Ground effects + blood rework (user)

The user disliked the "faded red splotch" and asked for blood, burning, shocked, chilled, decayed and pallid ground to look much better, as design spaces for future skills.
- **`GroundFx`** (`entities/effects/ground_fx/`): six kinds (BURNING, SHOCKED, CHILLED, DECAYED, PALLID, FISSURE). Each is a lit `Decal` that projects onto slopes and rubble, using albedo, normal and ORM textures, plus an emission decal tinted by the accent colour. The glow cools and flickers: embers breathe; shocked ground spikes with sparks, and every 0.4-1 s a short live arc snaps somewhere on the patch (user: sparse, anywhere). Each kind has ambient particles (flame tongues and embers, cold mist and glints, spores, pale wisps, a dust puff). Burning and shocked patches add a shadowless light, at most 6 at once. At most 40 patches exist; past that the oldest fades. New skills call `GroundFx.spawn(parent, at, radius, kind)`.
- **Textures** are baked by `tools/ground_fx/bake_ground_fx.gd` into `assets/textures/ground_fx/`: char with glowing cracks, carbonised crackled crust with a jagged shock ring (user: "crackling and carbon ground with a shock around it"; no centre lightning), frost crust, rot with pustules, a bleached salt crust and earth fissures.
- **`SpellFx.ground_mark`** now goes through GroundFx, so every existing spell and boss mark gets the new look. The old flat plane remains only for the Compatibility renderer, which has no decals. New marks: `Mark.SHOCK` (lightning callers moved off CRACKS, which is now split earth) and `Mark.PALLID` (Pale Decay leaves drained ground instead of rot). Ground hazards (Scorched Earth, Ember Trail, Permafrost) now keep glowing for 85% of their life, not 1.5 s, so the glow matches the damage. Flame Wall's strip has no ambient particles, since it has its own flames.
- **Blood**: comes from where the blow met the body (user: "detect hit sense on the models"). Projectiles and hitscan pass their impact point; melee uses `Enemy.body_hit_point()`, which is the head if the aim ray crosses it, otherwise the nearest point of the body capsule to the camera ray. The exit spray is a tight 16° cone along the blow, with a short spurt back toward the attacker on heavy hits. Drops are glossy, stretched along their flight and smaller; the big soft mist blob became a fine spray. Floor splats land where those drops come down (a drip just past the wound, plus ballistic landing points), 0.07-0.16 s after the hit, and sometimes on a wall behind it. Kills leave a pool under the body. Splats and pools appear at full size after that short beat, with no spreading (user: reads well in fast combat). Splats darken as they dry, last 22 s (pools 30 s), and are capped at 60.
- Look check: `tests/ui_capture/capture_ground_fx.tscn -- <out_prefix> <ground|blood> <times> [style] [kind_index]`.

## 2026-11-07 — Accuracy vs enemy Evasion; blue Unique mods (user)

- **Accuracy Rating** (user: "if enemies get evasion, accuracy should be introduced"). An enemy evades a weapon attack with Evasion / (Evasion + Accuracy), at most 60% (`DamageCalculator.enemy_evade_chance()`); spells still can't be evaded. Player Accuracy = (600 + 36 per level + 2 per Agility + flat) x (1 + % increased) (`StatSheet.get_accuracy()`).
- **Enemy Evasion now scales with Area Level**: definition value x (1 + 6% per level). Before, it was flat on a 3800 divisor, so even the Duelist evaded ~4% and Accuracy would have had nothing to counter. Growth matches base Accuracy's, so an unspecced player at a matched level sees the same odds throughout: low-Evasion units (40) ~6%, average (80) ~12%, Duelist (160) ~21%. This is more evading than before. Numbers are judgment calls.
- **Mods** (user: flat and % on Slates, jewels, gear): "+X to Accuracy Rating" (Tier 6 25-35 at level 1 to Tier 1 300-350 at 83) and "+X% increased Accuracy Rating" (Tier 1 28-34%) on helmets, gloves, amulets, rings, quivers/pouches and melee/ranged weapons (never Conduits); both suffixes. Jewels roll both from the jewel pool; any Slate can roll +80-120 / +10-16%.
- **Character sheet**: Accuracy Rating row under offence; its tooltip shows evade chances against low, average and Duelist Evasion at your level. Agility's text lists +2 Accuracy.
- **Unique and Mythic modifiers are blue** like other items (were orange), on item cards and in the Unique wiki.

## 2026-11-07 — Damage multiplier audit: every "increased" is additive (user)

The user asked why a level 44 weapon still kills AL77 mobs, then for a full check of the damage multipliers. Several stats said "increased" but multiplied the hit on their own, so balancing had been done against inflated numbers. The rule (Master v3 Damage Formula) is that increases share one additive pool and "more" multipliers stack. These broke it:

- **Strength** multiplied the weapon base separately (`Weapon._base_hit`). It is now part of the attack's increased pool, as the character sheet already said. Zeo (L79, 355 Strength) drops from ~89k to ~34k per Rapier hit (x0.38); an AL77 T9 standard white goes from <1 hit to ~2.2.
- **Intellect** did the same for spells (`Ability._base_hit`). It now sits in the spell's increased pool.
- **Increased Riposte damage**, **increased Minion damage** (Spider, Wraith) and Frost Armor's **increased Retaliation damage** multiplied the finished hit. They now fold into that hit's pool (`StatSheet.fold_increased()`: (1 + pool + extra) / (1 + pool)). Block retaliation is unchanged: its base is the monster's hit, which has no pool.
- **Conditional increases** (vs Ailments, while moving, at range, vs Staggered, after melee, Armament to Battle's per-Ailment) dealt an extra hit of amount x %. The extra is now sized as if the % had been in the hit's pool.
- **Increased Ailment damage** (Ignite, Bleed, Aetherburn, Forbidden Flame) multiplied a DoT built from the finished hit. It now joins that hit's pool; DoT Multiplier stays the "more", as Patch v4.0 says. Both fixes use the pool of the player's latest rolled hit of that damage type (`StatSheet.note_hit_increased()`), or the attack pool before any roll.
- **Increased Area damage** never reached Area weapon Skills. It now folds into their pool (`Ability.skill_more()`).
- **Intellect's Ward text** said +1% per point; the code gives +0.5% (`WARD_PER_INTELLECT`). The text is fixed and the number kept.

Checked and left as designed: Chain Bonus (increased), Mastery, Uniques, perks, skill web, twists, overcap, Inner Power, Tempered Edge, counter and combo finisher (more); local increased Weapon Damage and quality scale the base (the usual local-mod rule); crit damage is (150% + Crit Multiplier) x (1 + increased Crit Damage), as the Master doc says; damage-taken effects on enemies (Shock and the like) stay separate.
- **Headshots (user ruling):** a head hit always crits and that is its only bonus. The x1.10 `Enemy.critical_spot_multiplier` on top of the crit is gone (melee and projectiles).

## 2026-11-07 — Sockets, Fate Board panel, minimap loot, enemy feel (user)

- **Socket caps** (user): one-handers, off-hands, shields, helmets, gloves and body armour 2 (were 3-4); two-handed weapons 4 (were 6). Boots, belts, amulets 2 and rings 1 unchanged. Old items keep what they have.
- **Fewer sockets on drops** (user): each socket past zero rolls 30% and the first miss stops (`Constants.SOCKET_ROLL_CHANCE`), so ~70% of drops have none, ~7% two. The Siphon socket craft still rolls evenly. Number is a judgment call.
- **Corruption's extra socket** (user) now lifts the limit to 4 (6 on two-handers, 2 on rings) instead of +1 (`Constants.corrupted_socket_cap()`); the socket craft then fills it.
- **Fate Board side panel**: 14 px text (was 18), and the help/status/chain/Star text sits in its own scroll area so it can't squeeze the Slate/Lens list, which keeps ~60% of the height.
- **Minimap**: Unique and Mythic drops (gear and Slates) show as a diamond in their rarity colour, pinned to the map's edge when out of range.
- **Melee step-in** (user: sliding looked wrong): the wind-up creeps in at 30% move speed (was full) and the last-moment lunge is 1 m (was 3 m).
- **Animation speed caps**: enemy swings stretch to at most 1.5x (was 2x) and walk/run cycles to 1.7x (was 2.5x). A probe of every unit's base rates found Doom Guard (2.1x) and Cutthroat (1.9x) over; hasted, rare and map-modded units hit the old caps. Very fast swings now land their hit slightly before the hit frame; Doom Guard's feet slide a little.
- **Enemy evade/block feedback** (user): "EVADED" and "BLOCKED" (the Gilded front guard, was "GUARDED") float over the enemy instead of under the crosshair, with a whoosh / shield-block sound at it, at most once per 0.25 s per enemy. The sounds are the existing WC3 pulls.

## 2026-11-06 — MI perk rework, shaped projectiles, Fork, fused MIs (user)

- **Four perks kept pace with monsters badly.** Threshold Landing, Ember Stride, Abomination's Stench and Dreadknight's Rebuke read maximum Life or Armour, which grow far slower than monster Life (1.085/level). They now scale off the **strongest recent hit** (`PerkEffects.recent_hit()`: the biggest direct hit, halving every 5 s, never below the latest hit). Landing has a 1 s cooldown so hopping can't spam it.
- **Perk damage was counted as a hit.** Stench ticks, landings and Rebukes fed other perks (a Stench tick could fire Ataras's Falling Sun or advance Aurelia's Earth Wheel). They're dealt through `_perk_damage()` now, which doesn't.
- **Four damage perks became mechanics:** Soldier's Last Round explodes (100-150% within 3.5 m, once per magazine); Rifleman's Long Shot has a 30-50% chance to Pin for 1.5 s (rank-and-file only, once per 4 s per enemy); Chieftain's Roar Stuns rank-and-file within 6-10 m for 2 s; Berserker's Fury roars a 5 m knockback and 20-35% more damage for 6 s on dropping below half Life (once per 20 s). All numbers are judgment calls.
- **Old saves:** `PerkCatalog.OLD_RANGES` moves rolls from the old ranges to the same spot in the new range on load.
- **Shaped projectiles** (user: "actual projectiles instead of just balls"). `ProjectileLook` builds bullets with a hot streak, arrows and bolts (shaft, steel head, damage-tinted fletching), enemy javelins, tumbling axes, web globs and magic bolts, with shared meshes/materials and no shadows. Enemies pick by definition (`ENEMY_KINDS`, else magic); Sand Globe and Pinnacle bosses keep their own dressing (`Enemy.projectile_look()` returns NONE). Hitscan tracers are a fading line plus a racing streak. Look check: `tests/ui_capture/capture_projectiles.tscn`.
- **Arcanist's Fork** (user idea; Ring, Synod Arcanist): gun, bow and crossbow hits split into 2 shots 25° either side for 50-70% of the hit. Splits pass through the struck enemy and never split again; thrown weapons (Ricochet's job) and cosmetic shots don't fork.
- **Fused MIs** (two perks). The Recombinator names them after both sources without the faction ("Cutthroat-Adjudicator's Aegis Gauntlets"); the card adds a FUSED badge and a "Fused perks" heading with each perk's source; every item icon shows one green pip per perk; a fused result pops, flashes green and chimes. No new colour: green already means MI and the user ruled MIs aren't a rarity.

## 2026-11-06 — Gilded Sentinel: elite, Ascendant, new abilities (user)

- **Elite now** (was heavy): x1.3 Life and x1.15 damage on the elite curve (364 Life / 41 a hit at level 1), 10% Ward, elite rewards. Its pack weight drops 0.4 -> 0.3 since every Sentinel is now an elite-class unit.
- **Gilded front (new mechanic):** hits taken while the player stands within 65° of its facing deal 60% less ("GUARDED" callout); DoTs and a stunned Sentinel aren't guarded (`EnemyDefinition.front_guard`, `Enemy.is_guarding_front()`). It turns slowly (`turn_speed` 1.8 vs the usual 8) and plants its feet mid-swing and mid-cast, so you get round it then.
- **Vault Seal** (every Sentinel): a stamp that sends a jumpable ring of force out to 10 m (`AscendantSpells.INNATE`, attached for non-Ascendants).
- **Ascendant leader** (`ASCENDANT_UNITS`), with a four-spell book: Vault Seal (two rings), Sealing Glyphs (four Aetherburn mines round you), Keeper's Reach (pull + slam, its answer to kiting), Gilded Bulwark (a 10%-Life shield: break it and it is stunned with its front open; let it hold and it bursts in 8 m). As an Ascendant it has ~1.3x the Life of the other three leaders.

## 2026-11-06 — Mob balancing: tactics by faction, per-unit Life/damage (user)

- **Only military factions use pack tactics.** Directorate, Karvis Legion and Synod surround, fan out, take cover and hold fire past allies; Hollowed, Unchartered and Veilborne just rush in (and fire through allies). `EnemyTactics.TACTICAL_FACTIONS`, overridable per unit with `EnemyDefinition.tactics`: the Turncloak (a Directorate deserter) keeps the drill, the Legion Infernal (a walking rock) and the Gilded Sentinel (an independent vault guardian) don't.
- **Per-unit Life/damage multipliers** on top of the archetype curve (`EnemyDefinition.health_multiplier` / `damage_multiplier`, read in `Enemy._level_scaled_*`). Figment bosses that borrow a definition are unaffected.
  - Directorate Duelist x2.6 damage (26 a hit at level 1 every 0.9 s; a standard mob does 18 every 1.6 s). Legion Doom Guard x2.3 damage (~52 a hit, above an elite's 36) and x1.3 Life.
  - Tougher: Abomination x1.5, Infernal x1.4, Gilded Sentinel x1.4, Warden Golem x1.35, Grunt x1.3, Legionary x1.25 Life. Harder-hitting: Cutthroat x1.4, Justicar x1.3, Dreadknight/Turncloak/Infernal x1.25.
  - Weaker: Peon x0.75/x0.7, Shambler x0.8 damage, Faerie Dragon x0.75 Life, casters (Arcanist, Frost Adept, Dread Matron) x0.8-0.85 Life. Full list in the definitions.
- Dread Matron's faction was `"legion"`; now `"karvis_legion"` like the rest of the Legion.

## 2026-11-06 — Snow and Pale ramps (user report)

"Snow and Pale areas had broken ramps." A headless test walked the player up every bank (the slopes up to raised terraces) on Forest, Dunes, Tundra, Frostwood and Bone Flats; about 1 in 8 Snow/Pale banks stopped the player, mostly because loose props (rocks, columns, bones, tombstones with box collision) and mounds stood on the bank or on the terrace edge where it arrives. Snow and Pale scatter far more solid props and bigger mounds than Forest, so they were hit hardest. Staircases (Frozen Crypt, dungeons) all climbed fine; canyons and streets have no ramps, only ledges.
- Props keep 1.5 m clear of every bank (`RoomDresser._on_bank()`), which also keeps the top edge clear.
- Mounds shrink, or are skipped, rather than overlap a bank (`TerrainBuilder._touches_bank()`).
- A bank that would stop within 0.75 m of the terrace top (a run capped at 9 m, or a shrunk bank) now reaches the top, lengthening its run to stay walkable, so it doesn't end in a lip you walk into (`EmbankmentBuilder._close_lip()`).
- Same seeds, failed bank walks: Tundra 8 -> 5 of 54, Frostwood 5 -> 2 of 40, Bone Flats 5 -> 1 of 46 (Forest 2 of 56 before and after). What's left is a few seams where a bank sinks into a cliff beside a walkable stretch.


## 2026-11-06 — Pack tactics: surround, shooter fans, cover (user)

- **Melee packs surround you.** Engaged melee units within 10 m get evenly spaced slots round the player (`EnemyTactics`), kept in their current order so nobody crosses through the pack, and walk round to them on a curve instead of piling in from one side. Inside stop range they still sidestep to their slot (between swings, since an attack locks movement). A lone melee unit keeps the old small random offset.
- **Shooters fan out** across ~5 m of arc each at their own range (whole fan capped at ~240°).
- **Shooters hide behind tanks.** A heavy/elite melee ally (or a wide body, or 1.6x the shooter's Life) nearer the player screens a shooter: it stands behind it, just far enough off its line for the shot to clear its body; a second shooter behind the same screen takes the other side.
- **No shots into allies.** Enemy bolts stop on any enemy they touch, so a shooter now holds fire while an ally stands in its line (`Enemy.shot_blocker()` / `has_clear_shot()`) and sidesteps out instead. Bosses ignore this and fire as before.
- Bosses, immovable and stationary units, and units walking to a `move_target` stay out of formations.
- Test: `tests/combat/test_pack_tactics.tscn`.

## 2026-11-06 — Feedback batch: Fate Board, crosshair, combat callouts (user)

- **Chain lines** read "Kinetic chain: 25 tiles, Chain Bonus +7.5%, Mastery +5.4% more Damage" (`ChainCalculator.chain_line()`).
- **Renames:** inventory "Behaviors" tab is now "Stances"; the Spells screen/tab is "Abilities (K)". XP under the bar has thousands commas. Offhand Conduits (Talisman, Tome, ...) and every Shield show "Offhand" as their type line.
- **EVADED / BLOCKED** in grey under the crosshair when an enemy evades your hit or you block one (`HitMarker.show_callout()`).
- **Halberd Sweep** also fires on letting go of RMB (held at least 0.2 s), not only on LMB in stance.
- **Veilborne Mindbender** never landed a shot: its wide body (0.6 m) overlapped its own bolt on the first frame, which hit it and vanished. Projectiles now ignore their shooter, and enemy bolts spawn just outside the body.
- **Low maps hit softer:** monster damage x0.45 at Area Level 1, easing to the full curve by AL25 (`AreaLevel.LOW_DAMAGE_FLOOR/UNTIL`). Ascendant packs only roll from AL20 (`ASCENDANT_MIN_LEVEL`); below it the Watcher's challenge is a Champion pack.
- **Starter weapon "corrupted":** saved weapons stored as a resource path were equipped as the shared cached resource, so crafting/corrupting one carried into every later new character that session. They're now equipped as a copy (and then saved as their own data).
- **Fate Board:** Centre view button; right-click a placed Slate takes its last Lens out (refused if the Aether would go over), right-click again takes the Slate off; sockets and Lenses show as rings/gems on placed Slates; the +1 Aether rings show at all times (brighter while holding a Slate); the cost under the cursor and on placed Slates' cards shows the breakdown (base, +distance, -Lenses); placed Slates' non-attribute lines show their value with Lens "stronger modifiers" applied (stats already used it, the card didn't); only one copy of a Unique Slate can be placed (`FateBoard.has_unique_copy()`).
- **Item cards:** equipped items carry an EQUIPPED badge. The ground-loot card re-compares after a weapon swap or gear change.
- **Abilities screen:** filters for kind (Spells / Skills / Auras), type (tag or damage type) and level (levelled / not). Library cards end with "LMB Open its page / RMB Choose its slot". Skills show "Requires: <weapons>" in the stat block (no longer in the blue text) and a SKILL badge.
- **Hub:** the Stash moved to the east platform's far side, ~8 m from the Recombinator.
- **Sights:** the Battle Rifle's model has a scope, so it now scopes like the Bolt Action Rifle (milder zoom, FOV 38). The Machine Gun aims 8 cm lower so its sight post, not the receiver, sits on the crosshair (`PlayerArmRig.AIM_SIGHT_DROP`). Other guns checked on a contact sheet and already line up.
- **Shields:** taller bases sit further down and left (rest and raised) so they stay below/left of the crosshair (`PlayerArmRig.SHIELD_SIZE_SHIFT`, all 8 bases checked).
- **Crosshair:** with a gun or bow out, the ticks spread to the ellipse shots can land in (from the same spread `_fire()` uses, aimed or not, dual wield and extra arrows included); no ellipse when shots always land on the dot. A ring around it fills while reloading (per-shell reloads fill with the magazine).

Not done: "some ramps aren't working" needs a location.


## 2026-11-06 — Focused Siphon crafts cost more (user)

- Add, recast, bleed and settle cost x2 when a family is picked (`Constants.CRAFT_FOCUS_COST_MULT`), on top of the item's craft-count multiplier and any foresight. Unfocused crafts and crafts with no family (absolve, anchor, sockets, retype, restore type, Vestige) are unchanged. The Siphon's cost line shows "focused x2". Every craft still fits inside a full pool.

## 2026-11-06 — Random Anchor, Siphon payment fills to the cost (user)

- **Anchor is random again** (user): it locks one of the item's non-anchored modifiers at random. The picker is gone, and the preview gives each modifier the same chance.
- **The payment boxes fill to the full cost.** A SpinBox starts with a maximum of 100 and the screen set each value before raising the maximum, so any cost over 100 was clamped (474 showed as 99). Maximums are set first now.

## 2026-11-06 — Siphon families reviewed: every modifier has one (user report)

The user found many modifiers unreachable when crafting Slates with a family picked. An audit of every gear, jewel, Lens and Slate line found two causes:
- **Library lines were tagged by their internal name, not their stat.** "generic_deadly" (Critical Strike damage) or "generic_of_strength" (Strength) matched nothing. Tags now come from the real stat (`StatKeys.canonical()`).
- **Many lines had no family at all.** Six new families, all payable from any pool: **Attributes** (Strength, Agility, Intellect), **Area** (area damage and radius), **Ailment** (control ailments, ailment duration, curses, debuffs), **Block** (block chance, Retaliation), **Skill** (cooldown recovery, skill duration and levels, Aether capacity), **Loot** (Item Rarity and Quantity). Fire rate, extra arrows, stagger, riposte and stealth lines count as Attack; Physical-taken-as-Elemental counts as Armour; minion lines as Minion.
- **Slates:** their lines carried only their Slate's own tag, so on a Fire Slate only Fire crafts worked. Now the shared lines carry their families (Life, Critical, Attack, Speed, Mana, Ailment...) and work on any Slate. Each Slate's damage lines still need its own type, and typed families still have to match the Slate.
- After the change, no gear or jewel line is left without a family.

## 2026-11-06 — Stagger rebalance (user report)

Zeo staggered enemies on every hit. Every enemy's Stance pool is a flat 100, and ordinary hits drained raw damage x0.2, so a 4,000 Kinetic hit drained ~800: eight full pools. That also meant bosses broke to any hit over ~500.
- A hit now drains Stance by its share of the enemy's Life: 120 Stance per 100% of Life dealt (`StanceComponent.ATTACK_STANCE_PER_LIFE`), times the damage category weight (Physical 1, Elemental 0.6, Esoteric 0.35). This is the same at every Area Level.
- Physical hits alone break Stance at about 83% of Life dealt, so Parries (flat Stance damage, unchanged) stay the main way to break it, as the design intends. Increased Stagger effect still multiplies the drain.
- Unchanged: combo finishers and charged attacks still stagger rank-and-file enemies outright.

## 2026-11-06 — Monster scaling, jewels cap at Uncommon, Weapon Damage family (user report)

- **Monsters scale much faster** (user: hitting 2-6k at level 50, whites die in one hit). Fitted to the user's own saves: a level 53 character averages 1,648 per hit with 2,020 Life, against white standards with 421 Life hitting for 108 at Area Level 53. Health growth 1.037 -> 1.085 per level and damage 1.035 -> 1.047 (level 1 unchanged): a white standard now takes about 3 average hits at levels 29 and 53, and its hit is about 11% of Life. AL53 white: ~4,400 Life, ~196 hit. AL89: ~86k Life, ~1,000 hit. The top end isn't checked against a level 80+ weapon build yet.
- **Jewels top out at Uncommon** (one prefix, one suffix); the Siphon won't raise one to Rare. 1% of jewel drops (scaled by Item Rarity) is a **Grand Jewel**: Rare, two prefixes and two suffixes, and it can't be crafted.
- **Weapon Damage lines count as Attack**, so an Attack-focused Siphon craft can add them. Before, they had no family tag and only appeared unfocused, which is why a Parrying Foil couldn't get one with a family picked.

## 2026-11-06 — Vestiges grant boss perks (user call)

The user asked whether a Vestige could turn an item into a Monster Infrequent with a boss perk, then said "design it". Vestige crafts used to add a boss modifier, but no Vestige modifier pools were ever registered, so in play the craft always said "Kill that boss first".
- **Vestige (Siphon, Boss residue):** pick a Pinnacle boss you've killed. The item gains that boss's perk, rolled in its range, and becomes an MI (Uncommon at least). Its lines aren't touched. It works on any non-unique, non-corrupted gear, at most one boss perk per item and two perks in all. Foresight shows several rolls. New errors: "This item already carries a boss perk", "This item already has two perks".
- **Boss perks never drop.** `PerkCatalog` marks them `boss: true` with an empty slot list (any gear). `perks_from()` skips them, so a Pinnacle kill's MI roll can't produce one. The Recombinator still carries them like any perk.
- **The five perks (`PerkEffects`):**
  - The Sealed King's Verdict: your hits kill enemies left below 8-12% Life (deferred one frame, after the hit resolves). Pinnacle and Figment bosses are immune; Ascendants are not.
  - Ataras's Falling Sun: every 8 s, the next hit drops a sun dealing 150-250% of the hit as Fire within 4 m of the target.
  - Aurelia's Earth Wheel: every 5th weapon hit, a ring of stone (5 m) knocks enemies back for 100-160% of the hit as Kinetic.
  - The Lord's Convergence: Fire, Cold and Lightning hits also apply the other two elements' ailments at 25-40% strength.
  - The Herald's Maw: a kill (once per 4 s) drags enemies within 8 m toward the corpse and deals 15-25% of the slain enemy's max Life as Entropic.
- Ailment ticks don't trigger any of them (`StatusEffectComponent.emitting_dot`).
- The Siphon's boss picker lists each boss with its perk name. The MI wiki lists boss perks with "From: a Vestige of <boss> at the Siphon".
- **Judgment calls to check:** every name and number above; Vestige still costs 20 Boss residue (two Pinnacle kills); any slot, rather than a slot per boss.

**Tests brought up to date:** v451 jewel caps (52 / 19.5 / 26%) and the wiki's Weapon Damage Tier 1 (315%) after the x1.3 / x1.4 rescale; test_loot checks the brighter name, not a bigger model. test_stances runs at level 20 (Life 184) so 50-damage hits aren't capped by a level-1 Life bar; v414 drops the Dev-only SpellTestShop; v460 counts 7 Tab screens (Damage); v479 accepts the brighter nights.

**Found, not changed:** with Mana at 22 + 4 per level, toggle spells drain 7% of max Mana per second (1.8/s at level 1), but base Mana regen is 5/s, so toggles are free early on. `test_pale_curses` fails on this.

## 2026-11-06 — Pre-0.9 fixes (user reports)

- **Secret hoard chest in the wall:** the gilded chest settled with a ray cast from 3 m up, which in a low secret chamber started above the roof and landed the chest on top of it. It now casts from 0.8 m (`TreasureChest.settle(from_height)`; map chests keep 3 m).
- **Ground item names** no longer grow when you look at one. The name brightens instead.
- **Sockets craft and jewels:** jewels can't come out, but the craft said "Take jewels out first" and refused any item with one in. It now rerolls around them: the roll never goes below the number of socketed jewels, and an item whose sockets are all filled can't take it. The Recombinator's message says jewelled items can't be recombined.
- **"That payment doesn't match the cost":** the Siphon let you craft while the per-pool payment didn't add up to the cost. The button now stays off, with "Split exactly N residue across the pools (now M)" under it.
- **Siphon costs doubled** (user): Add 40, Recast 60, Bleed 30, Absolve 20, Settle 50, Anchor 240, Sockets 80, Retype 120, Restore Type 40, Vestige 20. Growth and the 10x cap are unchanged; the worst Anchor with full Foresight (4200) still fits in a pool.
- **Night and rain visibility:** night ambient is 80% of day (was 58%) and moonlight 0.85 (was 0.63). Rain, snow and sand particles are unshaded, so they glared against the dark: they now dim to 40% at midnight. Rain streaks fade out within 2.5-6 m of the camera (was 1.5-4), and the drifting mist sheets are about half as opaque.

## 2026-11-05 — Crafting Rev 3: residue, the Siphon, Monster Infrequents (user design)

Built from the user's Rev 3 brief and the perk addendum drafted with them. The goal: loot was the weakest part of the game.

**Residue & the Siphon**
- Kills fill residue pools by the enemy's damage category (Physical, Elemental, Esoteric); bosses also fill a Boss pool. Totals show under the inventory grid.
- The Siphon (Hub, west platform) replaces Orbs: add, recast, bleed, absolve, settle, anchor (you pick the modifier), sockets, retype, restore type, Vestige. Pick a family to focus a craft; typed families pay from their pool, generic and unfocused crafts from any pool.
- Each craft on an item costs 1.12x the last, capped at 10x. No craft ever becomes impossible. Foresight (see 1-4 outcomes, +25% each) works in the engine, dev toggle only.
- Removed: every Orb except Tempering, Brands, Edicts, Infusion and Shrivening Stones, Aether Tolerance. Old saves refund 5 residue to each regular pool per removed item.
- Tempering now also works on armour and shields: 1% more base defences per quality point.

**Monster Infrequents and perks**
- 20 placeholder perks, each dropped only by one enemy, on green Uncommon/Rare items with a bigger beam and louder drop. Crafting never touches a perk.
- The Recombinator's new Gear tab puts a second perk on an item: base + donor of the same type, both used up, each perk survives at 65%, 1-2 kept.
- Wiki: a Monster Infrequents page lists every perk, its range, slots and source.

**Fewer, stronger lines**
- Items hold 2 prefixes / 2 suffixes (Rares drop with 3-4); jewels 1 + 1. Lenses keep 2/2. Gear line ranges x1.4, jewel lines x1.3. Old items keep their extra lines.

**Judgment calls to check**
- Perks I swapped where a mechanic didn't exist: Shambler's perk heals on kill (no player minion system for "risen" enemies), Cutthroat's is more damage (not a forced crit), Sand Globe chills (no Blind).
- Lord of the Elements' residue uses its definition's single damage type.
- Conduit spells don't use weapon quality; only weapon hits do.
- Testing paths need Dev mode (Ctrl+Shift+D on the title screen): Gear Shop MIs at 1 Gold, the Currency Exchange's +500 residue.

## 2026-11-05 — Ring implicits (user design)

Ring implicits are now mostly resistances, with a few damage rings.
- **Bastion Ring** (new): 10-14% increased Defences, a new global stat (`increased_defences`) that raises Armour, Evasion and Ward together, like the amulet lines. It replaces the Iron, Swift and Ward rings, which gave too much.
- **Steel / Prism / Occult Ring** (new): 15-25% increased Physical / Elemental / Esoteric damage. Kept under the 24-30% T1 explicit damage roll on purpose (user).
- Iron, Swift and Ward rings no longer drop (`ItemRoller.EXCLUDED_BASE_IDS`). Their files stay so old saves load and the Iron Ring unique base keeps working.
- Ember, Frost, Volt and Void (single resistances), Vital, Resonant and Tarnished are unchanged.

## 2026-11-05 — Stuck on a bank (user report)

The player got wedged on a Bone Flats bank. Where a bank tapered into a cliff it got steeper than the 45-degree floor limit, leaving a V between steep slope and rock. With no floor under you there, you couldn't jump.
- Banks never steepen now. They average 12-27 degrees (steepest point ~37), and toward a cliff they sink in height instead, like scree at the cliff's foot.
- Where a full bank won't fit (water, the field edge, another level), a smaller one with the same slope takes its place instead of a hard cut.
- A pass caps how fast a bank's height changes along a side (30 degrees).
- What's left over 45 degrees is 1-4% of bank triangles, small and only just over.
- **Player:** pressed against a slope too steep to stand on (but not a sheer wall), you can still jump, pushed away from it (`Player._steep_slope_normal`). No crease can hold you.

## 2026-11-05 — Shield view, reload, terrain banks, damage meter, Reap, Life/Mana

User batch (2026-11-05).
- **Lowered shield:** shields rest lower and further left (`PlayerArmRig.SHIELD_REST`), mostly below the view. Raising the shield and parrying are unchanged. A focus keeps the old rest.
- **Reload indicator:** RELOADING and the active-reload bar moved from the bottom-right ammo box to a small group 34 px under the crosshair. The bar is 96x5 (was 160x10).
- **Ground items:** looking at a drop no longer scales its model up. Its name still brightens.
- **Reap / Withering Scythe:** the hits already turned Entropic, but the sweep stayed cyan and the spell card still read Aetheric. The sweep now takes the converted type's colour (`_reap_tint`), the cast hands glow in it, and spell cards show web conversions (`PlayerAbilityCast.web_variant` in `ItemCard._render_ability`). This applies to every converting node, not just Reap.
- **Life and Mana (user numbers):** Life is 32 base + 8 per level, Mana 22 base + 4 per level (`Player.BASE_LIFE` etc.). Strength's +4 Life per point, Intellect's Mana and gear stack on top. This replaces the scene's flat 150 Life / 100 Mana.
- **Terrain banks (`EmbankmentBuilder`):** open-field terrace sides were sheer 2-4 m boxes. Each side now gets a grassy bank whose steepness comes from a smooth noise field: 12-40 degrees over most of a side, tapering to a sheer rock cliff where the noise peaks. Corners are rounded fans. Banks avoid water, the field edge and other terraces. `terrace_top()` includes them, so props, chests and packs stand on the slope. Climb links now go to the cliffiest stretch of a side. A side with a walkable stretch gets no link. **Judgment call:** this undoes v5.2's "every way to the Vault crosses a ledge to mantle". Gentle banks are walkable. Banks use the floor material in wall mode (side projection), so steep grass doesn't smear.
- **Damage meter (`DamageMeter` autoload):**
  - Every damage event against an enemy is credited to a source and an enemy type. The source is the spell, the weapon, an ailment (Ignite, Bleed...), a minion ("Wraith (minion)") or an effect (Riposte, Earthquake, Shatter). Emit sites set `DamageMeter.label` just before `EventBus.damage_dealt`.
  - The meter resets when a new map loads (not on a portal return).
  - **Damage tab (J, rebindable; a Tab-menu screen):** a header with Top Hit (and its source), Burst (most damage in 3 s), Total and DPS. Below it, a table per source: Total, biggest Hit, biggest Crit, Burst, Avg, Hits and Crit %. Then each enemy type with the four sources it took the most from.
  - Ailment ticks count toward Total and Burst but not Hit or Crit.
  - Overkill isn't shown: hits are reported after they land.
  - **HUD recap (`DamageRecap`):** under the minimap, it shows live DPS (last 3 s), the map total and the top three sources with their share.

## 2026-11-05 — Item card readability

User request: tighter, smaller, more legible item cards, clear prefix/suffix/tier, and a fix for Arkanus (a 6-jewel Mythic whose card ran off the screen).
- **Text:** mod lines are 16px (were 18) in a heavier weight of the card serif (`AetherStyle.serif_text()`, wght 560), with tighter line spacing, smaller title, stat rows and dividers. The background is more transparent (0.74 alpha, was 0.95), and the text has a drop shadow so it holds up over bright scenes.
- **Socketed jewels:** the main card lists the item's own modifiers first. Jewel stats the item already rolls still add into its lines. Stats only the jewels give move to a smaller "Socketed" section, which uses two columns once there are 6 or more and widens the card (`WIDE_CARD_WIDTH`).
- **Alt:** keeps the name plate, with the item level in the subtitle. Each modifier is a row with a Prefix/Suffix (or Implicit) tag on the left, its roll and range in the middle and its tier (T5) on the right. Whole-number rolls show whole-number ranges ("+12(10-13)", not "(10.2-12.8)"). Cards with many jewel modifiers widen here too, so the rows don't wrap.

## 2026-10-29 — 55 new ability web nodes

The user said "Build them all" for `documents/Ability_Node_Proposals.md`. Every ability now has one or two new twists in its web; the web describes each. That doc lists where a built node differs from its pitch, and why.
- **Fire:** Comet *Scorched Earth* and *Gravity Well*; Cinder Lance *Kindling* and *Ember Trail*; Inferno *Backdraft* and *Heat Shimmer*; Flame Jets *Afterburn* and *Pressure Valve*; Flame Wall *Firebreak* and *Searing Gate*; Winter's Eye *Watchful Eye*; Enchantment *Tempered Edge* and *Kindle on Crit*.
- **Cold:** Ice Pulse *Permafrost*; Blizzard *Eye of the Storm* and *Hailstones*; Frost Armor *Cold Snap*; Shatter *Lingering Frost*.
- **Lightning:** Spark *Conductor* and *Ball Lightning*; Thunder Javelin *Lightning Rod*; Thunder Sweep *Static Field*; Static Discharge *Capacitor*; Stormcall *Ground Strike*; Thunderstorm *Eye of the Cloud* and *Downpour*; Booming Blade *Resonant Edge* and *Thunderclap*.
- **Esoteric:** Black Hole *Spaghettify* and *White Hole*; Entropic Decay *Rot Spreads*; Linger *Haunting*; Pale Thread *Tether*; Reap *Death's Tithe*; Wraith *Possession*; Death Shroud *Cold Comfort*; Triangulation and Dark Arts *Absorption*; Invocation of Arach *Venom*; Inner Power *Overflow*; Innervate *Wellspring* and *Surge*; Aether Rebuke *Echo of Will*.
- **Physical and utility:** Puncture *Hemorrhage* and *Riposte Point*; Tornado *Debris*; Caltrops *Barbed Wire*; Battle Cry, Intimidating Shout and Seismic Cry *War Drums*; Blink *Afterimage*; Purge *Cleansing Fire*; Charged Reflexes *Hair Trigger*; Nova *Implosion*; the four curses *Contagious Hex*.
- **New pieces:**
  - `GroundHazard`: a timed patch of ground that ticks a callback on whoever stands in it. Scorched Earth, Ember Trail and Permafrost use it.
  - `PiercingBolt` gained growth per enemy pierced and drops along its path.
  - `SparkCrawler` gained a bonus against Shocked enemies, a hit radius and an on-hit callback.
  - Player hooks for the damage taken in Blizzard, Heat Shimmer's Evasion and Absorption's resisted damage.
  - `StatSheet.enchant_more` and `spell_cost_reduction`.
- **Numbers are mine:** every twist's value (the constants at the end of `PlayerAbilityCast.gd`).
- **Testing:** `tests/spells` now casts every spell with all its twists on, then kills the dummies, and pokes the twists that need a block, a hit taken or a reload. This only catches script errors and checks a handful of effects; most twists haven't been seen in play.

## 2026-10-29 — Conversion, Innervate, Dunes sinkhole, dash and targeting

User batch (2026-10-29).
- **New models:** the Katana, Throwing Knife, Throwing Axe, Javelin and Grenade models from `build_melee_weapons.py` are imported and used. Held and thrown, they replace the pack stand-ins. **Holding (user report):** the Saber, Cutlass, Katana and Throwing Axe were held with the edge facing sideways. The blade and thrown rest poses now point the edge forward, and the axe throw leads with its edge throughout (`PlayerArmRig.RESTS`, `THROWS`).
- **Damage conversion mods:** gloves, amulets and rings can roll "X% of Physical Damage converted to Fire/Cold/Lightning" or "X% of Elemental Damage converted to Aetheric/Entropic/Pale", 26-32% at Tier 1. Conversion takes one step along Physical -> Elemental -> Esoteric. Damage that has already converted doesn't convert again, and a total over 100% scales down. Each part of the hit is mitigated as its own type (Armour or that Resistance), and the largest part labels the hit (`StatSheet.get_damage_conversion()`, `Enemy._mitigate_part()`). Converted damage keeps the source type's increased-damage scaling; only mitigation changes.
- **Enchantment** no longer adds a separate flat Fire hit. While on, it converts 10% of your Physical damage to Fire, +0.5% per level, up to 20%. Frost/Storm Enchant send half of that to Cold or Lightning.
- **Monster Life** +10% at Area Level 1, rising to +20% at 90 (`AreaLevel.health_scale()`).
- **Sanctum of the Mage:** increased Ward cut 60%, from 120-220% to 48-88%.
- **Drain buffs cost 75% more:** the toggle drain goes from 4% to 7% of maximum Mana per second, Thunderstorm drains 70% of its cost per round (was 40%), and Charged Reflexes drains 26% per shot (was 15%). **Booming Blade:** each trigger drains 60% of its cost (was 30%), and the trigger cooldown goes from 0.45 s to 0.6 s.
- **Uniques keep their base's implicit:** this already worked for any base that had one. Arkanus moved from the Grand Staff (no implicit) to the Transcendent Staff (+12% Physical Damage Reach), at the same level. The Unique wiki now shows each unique's base and implicit. The armour uniques sit on bases with no implicit; only the level 91 armour bases have one.
- **Dunes secret, the sinkhole mesa:** on Dunes, the hidden outcrop is replaced by a sandstone mesa. Climb its two step boulders, cross the flat top and drop through a sinkhole into a cave with the encounter. A cracked wall in the mesa's side breaks open for the way out, or for a way in if you spot it from outside (`SecretRoomBuilder.build_sinkhole()`).
- **Dash:** 22 m/s at full speed for 60% of a 0.16 s burst, then eases out (still about 3 m). It also kicks the FOV by 9 degrees and plays a whoosh, so it reads as a dash.
- **Ability targeting:** a hit from the crosshair ray wins outright. Otherwise the target is whichever enemy's body, feet to head and padded 0.3 m, passes closest to the crosshair inside a 15-degree cone (was 10 degrees, measured to the body's centre). Nearer enemies win close calls, and a clear line to either the chest or the head is enough (`PlayerAbilityCast._crosshair_enemy()`).
- **Innervate** (new, Aetheric): switch on for 30% increased Mana Regeneration at level 1, up to 189% at level 20. It drains 0.1% of maximum Mana per second, well under what it gives.
- **Shatter** is now targeted: it breaks the ailments of the enemy at your crosshair. The new **Fault Lines** twist (ring 2) also breaks them on every enemy within its radius of the target.
- **New ability nodes:** proposals, one or two per ability, are in `documents/Ability_Node_Proposals.md` for picking. Only Fault Lines is built.
- **Cast hands:** each hand now shows small specks in the spell's element. Fire embers rise, Cold flakes drift down, Lightning crackles, Aetheric motes swirl inward, Entropic motes sink, Pale wisps hang and Physical grit scatters (`PlayerArmRig._style_specks()`).
- **Thunderstorm** puts a dark storm cloud over you, as wide as its radius. Its bolts come down from the cloud, and indoors it sits below the ceiling (`StormCloud`).
- **Puncture** plays a straight thrust instead of the weapon's slash. Its spike now leaves from the weapon's actual point rather than a fixed spot by the hand.
- **Judgment calls:** Innervate's drain, which would cancel its own gain at 7%; the Enchantment percentages; the conversion mod slots and values; the Booming Blade numbers; the mesa only on Dunes, not Badlands (a canyon layout).

## 2026-10-27 — Katana Stance B: Flowing Cuts

The user picked this from three pitches.
- **Flowing Cuts:** with the stance held, each left-click cut that lands adds a Flow stack, up to 5. Each stack makes the next cut 8% faster and gives it 6% more damage. At 5 stacks the next cut is a cross-cut through a 150-degree arc, hitting up to 8 enemies for 1.8x, and Flow resets. A cut that misses, or 1.5 s without cutting, drops Flow. These cuts don't shove enemies, so a hit never knocks the target out of reach. The stance has no cooldown. Flow shows on the buff row with its stack count (`StanceAttack._flowing_cut()`).
- With a Worn Katana the cuts climbed from about 28 to 54 damage, and the cross-cut hit for 104.

## 2026-10-27 — Skills deal weapon damage; Manasaber is now Aether Rebuke

User rulings: Skills scale off the weapon, not spell damage. Reap stays a Spell. Manasaber is renamed Aether Rebuke and becomes a Skill.
- **Skill damage** is the main-hand weapon's hit, with every attack modifier and the weapon's crit, converted to the Skill's damage type. It hits at the weapon type's own swing motion value x the Skill's `skill_motion_value`, +3% per Skill level past 1, then the web's and level-cap "more" damage. Spell damage modifiers no longer apply (`Ability._roll_skill()`). The card's damage line shows the weapon-based numbers.
- **Puncture:** 1.2x a normal swing of your weapon as Piercing, plus its Bleed and Puncture as before. With a Ronin's Katana that's 262 against a 218 swing, landing in about 1 s.
- **Aether Rebuke** (keeps the internal id `manasaber`, so saves, loadouts and web points carry over): still costs 40% of maximum Mana and sweeps 140 degrees. It now deals 1.5x your weapon's swing as Aetheric, 1% more for every 4 Mana spent, capped at +75% (reached at 750 maximum Mana; user ruling, so Mana stacking with Brimming Edge can't run away). It needs a melee weapon (guns no longer work) and slashes over the weapon's swing time. Twin Blade is unchanged.

## 2026-10-27 — Katana, Skills, four spells, three uniques, cast and ailment visuals

User batch (2026-10-26).
- **Hide tooltips:** H (rebindable as "Hide / Show Tooltips") hides every tooltip, so you can read Lens bonuses underneath. It comes back on the next H or when the menu closes, and an H typed into a search box doesn't count (`TooltipFollow.hidden`). The Fate Board lists the key.
- **Cooldown Recovery Rate** now rolls on boots, amulets and belts (plus helmets and conduits as before), 10% (Tier 6) to 32% (Tier 1).
- **Uniques (user designs):** Sanctum of the Mage (Aetherial Coat), Armament to Battle (Threshold Grips) and Bastille (Bulwark Barrier). New mechanics: +1 Elemental Spell level per N% of total Elemental Resistance, counted capped (`StatSheet.get_skill_level_bonus()`); no extra crit damage (`StatSheet.get_crit_damage_multiplier()`, which every crit roll now goes through); +20% increased damage per distinct Ailment on the target (`GearEffects.conditional_percent()`); Armour as Ward on block (`UniqueEffects._on_hit_blocked()`). The flavour lines are mine.
- **Skills vs Spells:** an Ability can be a Skill (`is_skill`): it needs a melee weapon (optionally from `skill_weapon_types`), plays that weapon's swing, and lands at 62% of the weapon's swing time after attack speed (`attack_time_multiplier`) instead of using a cast time. Its card says "Skill" and what it needs. The Spells screen lists Known Skills above Known Spells. **Puncture is the first Skill**: a thrust with the weapon, for Dagger, Rapier, Shortsword, Saber, Spear, Halberd or Katana.
- **Spells:** Blizzard (Cold, ground-targeted; icicles fall on a random enemy in it every 0.3 s for 5 s; limit 3; Whiteout twist chills around each landing). Triangulation and Dark Arts (switch on, drain 4% of maximum Mana per second; +15% Elemental / Esoteric Resistance, +1% per spell level; up to +5% maximum Resistance from web points). Enchantment (switch on, same drain; every hit adds 5-9 Fire damage, growing with spell level like spell damage; Frost/Storm Enchant twists split it half Cold or half Lightning).
- **Black Hole** swallows projectiles (yours and enemies') that fly into its pull, up to 24, and fires them back out in a ring when it collapses, each dealing 3x a Black Hole hit. It only catches regular projectiles (`Projectile`, group `projectile`), not boss spell orbs like the Lord's Element Orbs.
- **Katana:** new one-handed base line (9 tiers off the Saber's Physical line, 10% more damage, slightly slower swing; `tools/generate_katana_line.gd`). Stance A, **Hidden Strike**: hold RMB to channel as long as you like (the strike grows over 3 s, you move at 35%); let go for a wide 110-degree draw-cut hitting up to 8 enemies, x1.4 to x4.5 motion value, 4 s cooldown. Stance B isn't designed yet. It uses the Saber's model for now.
- **Casting visuals:** casting a Spell with anything but a Conduit puts the weapon away. Both hands glow in the spell's colour, with motes, and weave until the release (`PlayerArmRig._begin_hand_cast()`). Skills and Manasaber still swing the weapon.
- **Ailments on you:** each one tints and animates the screen edges its own way: flames from below (Ignite/Scorch), frost creeping in (Chill, heavier when Frozen), crackling flicker (Shock/Electrocute), a pulsing red rim (Bleed), a violet swirl (Unraveling/Pallid/Aetherburn). A newly landed ailment also flashes its name under the crosshair ("IGNITED"). See `AilmentOverlay` and `player_ailments.gdshader`.

## 2026-10-25 — Fate Board Aether repricing

User report: Ariamis fits fewer Slates than before.
- **Cheap Lens discounts were frozen at placement time.** A Slate's price was set once, when it went down, and loaded back from the save as-is. So a cheap Lens only discounted Slates placed *after* its host. Slates already on the board never got the discount, and they kept it after the host was removed. Every placement, removal and socketing now reprices the whole board (`FateBoard._reprice_all()`), and loading a save prices it fresh (saves no longer store `aether_paid`). Ariamis's board went from 262 to 225 Aether.
- The budget check counts the discount a new cheap Lens host gives its neighbours (`FateBoard.used_with()`).
- The placement preview shows what the Slate would cost there (distance from the Centre included).
- Placement ids use a counter that never repeats. Split halves share a `slate_id`, so the old count-based id could collide after a removal and overwrite a placed Slate.
- Still true (user confirmed it stays): +1 Aether per 5 tiles from the **Centre** Star. A build near the North Star (20 tiles out) pays +4 on each Slate, which is most of the rest of Ariamis's cost.
- **Lens reach on hover:** hovering a placed Slate with Lenses (or holding one) draws a thin glowing border inside every other Slate its Lens radii reach. Slates covered the radius tint, so you couldn't tell before (`FateBoardGrid._draw_lens_cover()`).
- **Distance rule shown:** the side panel reads "+1 Aether per 5 tiles from the Centre Star" under the Aether total (its tooltip has the full pricing rule). While you hold a Slate, square rings mark where each +1 starts, and the cost under the cursor shows its distance part ("8 Aether (+2 distance)").
- **Star bonuses grouped:** repeated bonuses (every Lodestar gift) list as one summed line, "+230% increased Fire Damage (23 bonuses)", in the side panel and the Star tooltip (`FateStars.grouped_lines()`).

## 2026-10-22 — Falls, mantling, Lens removal

- **Arach spiders** no longer walk through walls or doodads: they follow the navmesh where there is one, slide along whatever they bump and only step up edges up to 0.45 m (`SpiderMinion`).
- **Boss pulls curbed:** a pull drags you at most 8 m (`BossBrain.PULL_MAX_DRAG`, per ability `max_drag`) and stops 3.5 m from the boss (was 2.5 m, with no drag limit, so a range-answer pull could haul you about 35 m). The Herald's Maw pulls are unchanged; they're part of her arena.
- **Figment bosses shoot back:** Hurled Axes (Chieftain, 2 axes), Searing Bolt (Adjudicator, Fire) and Pale Bolts (Threshold Knight, 3 bolts), each from 5-6 m out to 22-24 m. The Exarch already had Frost Lance.
- **Throwing animations:** each throwable has its own clip (knife flick, overhand axe, javelin drawn back level and thrust, underhand grenade lob), and the weapon leaves the hand after a 0.15 s draw-back (scaled by attack speed) instead of on the click.
- **Falling out of the world kills** everywhere except the Hub (`KillBox`; the Hub root is in group `hub`). It used to put you back with 15% Life lost.
- **Mantling** can't start mid-swing, shot, parry, cast or reload (`Player.is_mid_action()`), always takes at least 0.5 s, and plays a clip that drops the weapon low while you climb (`PlayerArmRig.play_mantle`). Spells, stances, shield block and weapon swap are locked while hanging or mantling (`Player.is_action_locked()`); attacks already were.
- **Lenses in Slates:** a placed Slate keeps its Lenses (a cheap Lens lowers its Aether cost). Its card on the board now says so and how to get them out: right-click the Slate off the board, then Ctrl+right-click it in the inventory. Slate cards in the inventory show the Ctrl+right-click hint. `Slate.take_lenses_out()` holds the logic.
- Infusion Grenades retired (bases kept for old saves).
- Removed from the game (user): Relentless (increased damage vs enemies below 35% Life) and Assassin's Mark (Dagger, vs unaware enemies). Saved items lose them on load (`ItemRoller.REMOVED_WEAPON_AFFIXES`).

---

## 2026-10-21 — v5.12.6: Boss range answers, audit fixes

User request: bosses acquired the player and pulled from too far away; each boss should answer ranged play its own way.
- **Engagement:** a BossBrain does nothing until its boss is in combat (the player came inside its chase range, or hit it). From then on it keeps the boss chasing until the player is past 40 m (`LEASH_RANGE`). Before this, a Figment boss with a 15 m chase range started casting at 30 m, and the old range punish dragged players in from up to 40 m without the boss ever having noticed them.
- **Range answers replace the generic pull/barrage.** A player the engaged boss can see, staying beyond its answer distance for 4 s, gets that boss's answer (10 s cooldown). Breaking sight pauses the timer instead of resetting it.
  - Figment Chieftain: **Skullsplitter Leap**, an arc onto your spot (12-13 m).
  - The Adjudicator: **Procession of Judgement**, 8 hammer circles marching out from him, each step re-aimed at where you are now. Standing still or backing straight off gets caught.
  - The Threshold Knight: **Reaping Chains**, a pull that applies Pallid.
  - The Exarch: **Glacial Lance**, a narrow strip aimed once at the cast. Sidestep it. Answers past 20 m.
  - Ataras: **Mirage Step**, which comes apart into sand and reforms on your spot, slowing you (12 m).
  - Lord of the Elements: **Elemental Tide** (a marching wave in his current element), then **Elemental Undertow** (a pull), in turn (18 m).
  - The Herald: **Entropic Lance**, then **Grasp of the Void**, a pull that stops at the Maw's edge. Anchor pylons hold you against it (16 m).
  - Aurelia: none. Her whole kit already reaches 60 m.
- New BossAbility kinds back these: LEAP, BLINK, WAVE and LANCE, plus `BossFx.blink()` and `BossFx.lance()`.
- **Audit fixes:**
  - KillBox checked every enemy each physics frame. It now checks 4 times a second.
  - The Hub's 900 ambient motes now run as GPU particles. On the CPU they simulated every frame and ran a 26 s preprocess as a hitch on Hub load. The edge flakes stay on the CPU, because their point emission didn't convert cleanly.
  - BossFx trails and vortices stopped through a timer lambda. That logged "Lambda capture was freed" whenever the boss died mid-effect. They now use `SpellFx.stop_after()`, which rides the emitter's own tween.
  - Changelog-style comments (dates, "User request", "Patch v4.0", superseded history) were rewritten to describe the code as it is in Player.gd, PlayerMeleeAttack.gd and item_roller.gd (about 190 lines shorter).
- Judgment calls: every answer's number (distances, telegraphs, damage), the 4 s delay and 10 s cooldown, the 40 m leash, and leaving Aurelia without one.

---

## 2026-10-21 — v5.12.7: Lodestar rolls its gift, Herald pressures pylons, Aurelia's last golems

User requests: the Lodestar should roll its modifier and be corrupted; the Herald fight should threaten the pylons more; Aurelia's second golem summon should come during the final Earth Wheel.
- **The Lodestar** now rolls one gift when it drops (+10 Life, +10 Mana, +10% increased damage of one rolled type, or +2% increased Defences), and every Slate in its radius gains that same gift. Its card shows the rolled gift; the wiki lists all four. It drops corrupted, and the Lenscrafter no longer offers to Recut, Regrind or Polish a corrupted Lens (Recut would have replaced its radius modifier). Lodestars taken from the dev catalogue before this keep their old state (a +10 Life gift, not corrupted).
- **Herald of the Maw:** pylons now have integrity that her own attacks wear down: 8% per second of Void Beam they block, 25% when her Shadow Lunge slams into one, 12% per ground hit and 10% per Void Rift running out on one. At 0 the pylon shatters, just like a finished Mindbender channel. Pylons flicker harder as they wear. Call the Hollow summons 3 Mindbenders instead of 2, every 24s instead of 30s, and a channel takes 6s instead of 8s.
- **Aurelia:** in phase 5 her two Fire Golems now rise as the final Earth Wheel starts, rather than after Amaterasu. They don't use her channel, which the wheel keeps.
- Judgment calls: all the wear numbers and the Mindbender changes; golems still only top up to two, so living phase 4 golems mean no new ones.

---

## 2026-10-21 — v5.12.6: The Lodestar

User request: a unique Lens that gives every Slate in its radius one of +10 Life, +10 Mana, 10% increased damage of one type, or 2% increased Defences, and only fits the North Star.
- **The Lodestar** (Unique Lens): fits only the North Star and never a Slate socket (the Fate Board refuses both with a message). Every placed Slate with a cell within 9 tiles of the North Star gains one gift, shown as a claimed site on that Slate and in the Star's tooltip; the Star draws its radius ring. Gifts use fixed values, no rarity multiplier. They are picked from the Slate's placement, so re-placing a Slate re-picks its gift. The damage gift also picks a damage type.
- "Defences" is increased Armour, Evasion and Ward, each +2%.
- Fate Board flat and % defence lines (from Slates, jewels and Stars) now count towards Armour, Evasion and Ward totals. Before this they reached the stat sheet but not the defence totals.
- It is the Herald of the Maw's exclusive Lens (`Pinnacle.make_maw_lens()`, which used to return null), at the existing placeholder odds of 4% + 4% per standing pylon.
- Judgment calls: the name and flavour; radius 9 (the same reach as Star bonus sites); the Herald drop; gifts re-pick when a Slate is moved.
- **Unique wiki:** a new "Unique Lenses" filter. The Lodestar is listed (under All too) with its radius, effect, flavour, source and odds: 4% per kill, up to 20% with all four pylons standing, which Item Rarity doesn't change. The ✓ mark also counts a Lens set in a Star ("On your Fate Board").

---

## 2026-10-21 — v5.12.5: Reality Engine overhaul

User request: the Reality Engine should look more impressive and its UI better.
- **In the Hub:** the broken column and flat white orb are replaced by a device built in code (`RealityEngineFx`): a stepped stone plinth with a gold bowl and rim, a glowing rune band, four gold prongs with crystal tips tethered to the core, a churning energy core (white-hot centre, energy body, fresnel shell, halo) inside three gold gyro rings with rune studs, five orbiting shards, a light shaft rising into the nebula, motes spiralling up from the plinth, core sparks, and a pulsing light. It spins up and brightens when you walk near and flares when the selection opens, and keeps turning behind the menu. MemoryNexus no longer dresses it.
- **Selection screen:** a dedicated `RealityEngineScreen` replaces the shared ShopScreen list. Rows are grouped under Free Run, Carried Figments, In the Stash and Pinnacle, each with its icon, full name, a details line (Tier/Depth, Area Level, band, mod count) and a tag (FREE, NEW +1, STASH, Fragment count). The right side shows the chosen Figment's item card, or for a Pinnacle boss which Maw Fragments you hold. One Enter button; double-click a row to enter directly.
- `capture_ui` gains `engine`, `engine_far` and `engine_ui [pinnacle]` modes.
- Judgment calls: the free run's Figment is rolled when the screen opens (so its card can be shown) rather than on click; the free run is listed first and selected by default; the colour scheme keeps the Hub's cyan/violet with the UI's gold; gold rings and plinth cast shadows, every energy mesh does not; the engine's own light replaces the Hub's violet omni over it; the "NEW +1" tag stands in for the old " - New (+1 point)" suffix and "STASH" for " - Stash" (new wins when both apply).

---

## 2026-10-21 — v5.12.4: Fire Rate replaces Attack Speed on ranged weapons

User call: the two stacking was too strong.
- Ranged weapons (guns, bows, throwing weapons) use Fire Rate and ignore Attack Speed; melee weapons use Attack Speed and ignore Fire Rate. Agility's speed and the weapon's own local Attack Speed still count for both.
- Gear: Fire Rate rolls on gloves, rings and ranged weapons with Attack Speed's range (10-14% at Tier 1). Ranged weapons no longer roll Attack Speed. Quivers and pouches roll Fire Rate instead of Attack Speed, and their corruption implicits (and the throwing knife's and grenade's) give +8% Fire Rate.
- Jewel Fire Rate now uses the same range as jewel Attack Speed (12-15%).
- Judgment call: Agility still speeds up ranged attacks.

---

## 2026-10-21 — v5.12.3: Slate and jewel modifiers

User request: ten modifiers that roll on both Slates and jewels.
- **Slates:** new modifiers that roll on every Slate: Attack Speed (5-8%), Critical Strike Chance (10-16%), Critical Strike Multiplier (+5-8%), Critical Strike Bonus (12-18%), Fire Rate (5-8%), Debuff Effectiveness (6-10%), Life Recovery rate (6-10%), Mana Recovery rate (6-10%) and Ward Recovery (8-14%), all Tier 1 ranges. Reload Speed moves from Attack Slates to every Slate.
- **Jewels:** Reload Speed (12-16%), Fire Rate (8-10%), Critical Strike Multiplier (+6-8%), Life Recovery rate (8-12%) and Mana Recovery rate (8-12%) have their own ranges. Debuff Effectiveness and Ward Recovery use the gear range at jewel scale. Attack Speed, Crit Chance and Crit Bonus were already in the pool.
- **New stats:**
  - `crit_multiplier` adds to the base 150% crit multiplier, which Crit Bonus then scales (`DamageCalculator.get_crit_damage_multiplier()`).
  - `fire_rate` speeds up ranged weapons only.
  - `life_recovery_rate` and `mana_recovery_rate` scale regeneration and every heal or restore (`HealthComponent` and `ManaComponent` `recovery_multiplier`).
- Judgment calls: all the ranges; Crit Bonus is the existing "increased Critical Strike Bonus" and Crit Multiplier is new, flat points on the 150%; Fire Rate stacks with Attack Speed rather than replacing it for guns.

---

## 2026-10-21 — v5.12.2: Blade of Runes

User design.
- **Blade of Runes** (Mythic Champion's Blade, world drop): always has 6 sockets (past the one-handed cap of 3) and 250% increased effect of Socketed Jewels, so every jewel modifier in it counts 3.5 times. It keeps the Champion's Blade implicit and has no other modifiers.
- Fixed sockets: a unique entry's `fixed_sockets` sets them on the drop and marks them rolled, so the Orb of Opening refuses it, and the socket corruptions skip it (`Item.fixed_sockets()`).
- Jewel effect: `Item.jewel_affixes()` gives a socketed jewel's modifiers as they apply in that item (scaled values and text). Stats, the item card and the stat sources all read it.
- Judgment calls: the flavour line, world drop rather than a boss drop, no other modifiers, and that boosted values show rounded on the card ("+4%" for 3.5%).

---

## 2026-10-21 — v5.12.1: Manasaber slash

User request.
- **Inner Power** costs no Mana to switch on (was 15).
- **Manasaber** casts in 0.1 s (was 0.6) and adds 120% of your main-hand weapon's hit to each target, rolled as Aetheric (the weapon's own attack scaling, `MANASABER_WEAPON_DAMAGE`).
- **The weapon slashes:** casting it swings whatever is in your main hand left to right (`PlayerArmRig.play_slash()`), guns included; Twin Blade's return swings back. The generic cast gesture no longer plays for it: with a two-handed weapon it overrode the swing.
- **Weapon trail:** instead of the old arc on the ground, a ribbon of Aether trails the weapon through the swing. It's built from the blade's real positions each frame and extends to twice the weapon's length, clear at the inner edge and white-hot at the tip, and it fades in 0.16 s.
- Harness: `capture_spell` plays the slash for Manasaber.
- Judgment calls: the swing direction and speed (0.18 s), the trail's length, colour and fade, and that the extra weapon damage uses the weapon's own crit roll.

---

## 2026-10-20 — v5.12.0: Throwing weapons, unlimited ammo, seven new spells

User batch.
- **Camera Bob and Sway** setting (Settings > General): off stops the camera's walk bob, mouse sway and landing dip. Hit kicks and screen shakes stay; the weapon viewmodel still sways.
- **Drop items:** hover an item in the inventory and press Q (rebindable, "Drop Hovered Item"). It lands in front of you and waits for Interact, currency included, so it isn't picked straight back up. Q also flips Slates on the Fate Board, which has no inventory grid, so they don't clash.
- **Enemies walking over walls:** the gap jump probes the floor ahead from 3 m up. A wall with no floor under it read as a gap, the far side as the landing, and the jump carried the enemy up the wall and over any wall low enough. Gap jumps now refuse when a wall stands ahead or across the jump at head height.
- **Enemy affix text** is bigger: 12 -> 14 px over health bars, 15 -> 17 px under boss bars.
- **Veilborne Mindbender hitbox:** its rest pose is centred on its origin, so the capsule fitted to the model was 1 m tall while the animated body floats about 2 m up. New `EnemyDefinition.body_height_override` / `body_radius_override`; the Mindbender is 2.2 m x 0.6 m and its model is raised 0.45 m, so its tentacles no longer sink into the floor.
- **Boss range punish:** a boss whose target stays over 13 m away for 5 s drags them in and slams; the next time it shells them with a 4-blast barrage. They alternate, 10 s apart. Bosses only (not Ascendants).
- **Spell levels in the Hub** spend Crystallized Aether from the stash too (inventory first). The Spells screen shows the total "(with stash)".
- **Black Hole:** 30 -> 90 Mana, 10 s cooldown. **Booming Blade:** each trigger drains 30% of its Mana cost and it switches off when Mana runs dry.
- **Lens Stars are now rolled, like a Timeless Jewel:** bigger pools (7-8 bonuses each), each site rolls its bonus and a value from 60% to 140%, seeded by the Lens and the Star. About one site in six is a **Notable** at 3x, and Rare and better Lenses always light one. Notables are bigger and brighter on the board.
- **Unlimited ammo:** reserves never run out; magazines and reloads are the only limit. Ammo drops, boss ammo packs and the Hub Ammo Store are gone. The HUD shows the magazine against its size.
- **Quivers and pouches:** a new offhand for ranged weapons that sits beside even a two-handed one. A quiver fits bows and crossbows, a pouch any gun. Two lines of four tiers each: Barbed (Bleed chance) and Fletched (Projectile Speed) Quivers, Ammo Pouch / Bandolier (Reload Speed) and Powder Pouch (Critical Strike Damage). They roll attack modifiers.
- **Throwing weapons:** a main-hand family with no stance, a small magazine and a reload. Throwing Knives (Kinetic, straight, 6), Throwing Axes (Kinetic, straight, 4), Javelins (Piercing, arc, pass through 3 enemies, 3) and Grenades (Explosive, arc, 3.5 m blast, 2). Pressure Javelins burst for 2.2 m and Area grenades for 4.5 m. They're built from the design doc's Throwables tables (the shelved item bases became weapons, final tiers with their implicits) and drop like any weapon. Overhand throw on the viewmodel; the thrown model spins in flight.
- **New spells:**
  - **Thunderstorm** (Lightning, toggle): every 2 s a bolt strikes each enemy within 10 m, each round draining 40% of its cost. Enemies inside are Drenched.
  - **Nova** (Lightning): a ring of lightning around you.
  - **Puncture** (Piercing): stabs the nearest enemy in front: a guaranteed Bleed, and Punctured (+40% Bleed damage taken for 6 s).
  - **Invocation of Arach** (Entropic): marks the enemy at your crosshair; a marked kill raises a spider minion that bites for Entropic damage. With it prepared, hits on bosses, Ascendants and marked enemies have a 10% chance to raise one. At most 10 spiders.
  - **Inner Power** (toggle): no Mana regeneration, twice its regeneration as Life regeneration, and 10% more Aetheric damage while on. With it on your bar at all, on or off, you deal no Physical damage (user's rule).
  - **Manasaber** (Aetheric): spends 40% of your maximum Mana and sweeps a 140-degree arc for 250% of it as its base hit, then spell modifiers and crit.
  - **Charged Reflexes** (toggle): ranged weapons attack 30% faster and reload 40% faster; every shot drains 15% of its cost.
- Judgment calls: every number above (toggle drains, Puncture's bonus, spider stats and spawn chance, Manasaber's arc, Charged Reflexes' bonuses, punish distance and timing, throw profiles, magazine sizes, quiver and pouch implicits and modifier lists, Notable odds); the old Middle Mouse throwable key stays unused; spiders pass through walls like the Wraith; Inner Power's Physical rule also stops Bleed from Physical hits (no hit damage to bleed from); the Spells screen counts stash Aether only in the Hub; Infusion Grenades stay out of drops.

---

## 2026-10-20 — v5.11.1: Recombinator and Slate Splitter screens

User request: a real UI for the Recombinator, and splitting as its own station beside it.
- `SlateBenchScreen` (`ui/slate_bench/`): bench boxes on the left, your inventory on the right. Recombinator: two input boxes, then + and an arrow, then one result box. Splitter: one input box, then an arrow, then two result boxes. Put a Slate in by dragging it onto a box or right-clicking it in the inventory. Press the button (cost shown; disabled with the reason as its tooltip until the bench is valid) and the results appear in the result boxes. Click a box to take its Slate back. Closing returns anything left on the bench to the inventory, or the stash if the inventory is full. Hovering a box shows the Slate's card.
- The list-based Recombinator menu is gone. `SlateStation` (one script, a `mode` export) drives both the Recombinator and the new **Slate Splitter** (a slab under a hanging blade). The Recombinator moved to (16.5, 2.2) and the Splitter sits at (12.8, 0.8). Their prompt radius is now 1.8 m, so the two don't overlap.
- Harness: `capture_ui` `split` / `recombine` modes.

---

## 2026-10-19 — v5.11.0: Skies, Lenscrafter, Recombinator, range rings

User batch.
- **Rapier Charged Thrust animation:** the lunge moved you, but the viewmodel played the thrust family's CHARGED clip, a backhand cut (it doubles as the combo finisher). `StanceAttack._release_lunge()` now plays the LUNGE clip (Attack.HEAVY) for the thrust family.
- **Uniques can't be Infused or Shriven:** `CraftingSystem.infuse/shrive` refuse Unique and Mythic weapons.
- **Lens Star bonuses:** where a Lens's bonus sites sit and which bonus lands where are now seeded from the Star and everything rolled on the Lens (`FateStars.lens_seed()`: radius, radius modifier and value, tag, rarity, jewel modifiers), so re-rolling a Lens or moving it to another Star reshuffles them. Values are doubled (`VALUE_MULT` 2.0) and scaled by Lens rarity (Common x1, Uncommon x1.25, Rare x1.5, Unique x1.75, Mythic x2); flat bonuses round to whole numbers. Lens wiki updated.
- **Fate Board Slate nebulas:** blocky since Forward+. The noise hashed huge float coordinates (octaves in the thousands, x123), and Vulkan's compiler reorders that maths per cell, so neighbouring lattice points disagreed. The lattice now uses an integer hash (`lattice_hash`), and the new sky and portal shaders use the same one.
- **Lenscrafter** (Hub, west platform): VendorScreen Lens stock, buys Lenses, and Lens Services: Recut, Regrind, Polish (see DEVELOPMENT.md).
- **Recombinator** (Hub, east platform): Split and Recombine for Slates (`SlateRecombinator`). The design doc's Recombinator Station ("combines two items of the same type... both consumed"), plus a PoE-style split. New `Slate.is_split` (saved, SPLIT badge on the card). `ShopScreen` rows can show a Slate.
- **Skies** (`shaders/map_sky.gdshader`, `systems/environment/SkyBuilder.gd`): forest, desert, snow, city and Pale styles get a sky (gradient, sun, drifting clouds, stars at night) whose horizon is the style's fog colour. Dungeons and dark styles (Frozen Crypt) keep the flat background. `MapAtmosphere` drives it with the clock and weather: zenith and clouds darken at night, weather closes the clouds in and hides the sun, lightning flashes it. Ambient light is unchanged (still the colour source).
- **Arena skies:** Aurelia gets a fel eclipse (black sun in a violet corona, fel aurora, stars), the Herald of the Maw a crimson storm wheeling round a black eye overhead, Ataras a desert dusk with a low sun. The arena suns are placed in front of the player spawn rather than following the arena light.
- **Hub bloom:** glow 0.55 -> 0.32, threshold 1.1 -> 1.45, Screen blend instead of Additive, the widest blur level dropped.
- **Range rings:** hold Alt in the world for rings at 5 and 10 m and dashed marks at 15, 20 and 25 m, labelled. A decal (`RangeRings`), so they lie on slopes; on the OpenGL fallback (no decals) only the labels show.
- **Gold beams:** every Gold drop has a thin gold beam, taller, wider and brighter with pile size (log scale, full at 500 Gold).
- **Secrets harder to find:** cracked dungeon patches match the wall more closely (dust tint 1.4 -> 1.12), start with 2 fainter, shorter cracks and less grit. Outcrops have a narrower crack (1.8 -> 1.4 m), a dimmer glow inside, and 6 decoy boulders (was 3) all round the rock, half of them step-sized.
- **Portals:** a swirling vortex face that drains into a dark core, and a ring with energy pulses running round it (`portal_surface` / `portal_rim` shaders).
- Harness: `capture_pinnacle` has a `sky` view; `capture_ui` has `rings`, `portal` and `stations` modes.
- Judgment calls: all Lenscrafter and Recombinator prices, the Recombine keep chance (65%) and the no-Lenses rule, Lens rarity multipliers, every sky colour, the eclipse for Aurelia, which styles get skies, the ring colour and label placement, gold beam sizes, the decoy count.

---

## 2026-10-17 — v5.10.2: Spell effects energy pass

Part of the visual overhaul. Many spell effects were flat, single-colour, hard-edged shapes, and several sat right in front of the camera over the HUD.
- **Shared energy look** (`shaders/spell_energy.gdshaderinc`): churning fbm noise inside a shape, a soft fresnel or edge falloff, a coloured rim heating to a white core, and colours above 1.0 so the per-style HDR glow blooms them. `e_hud_clear()` fades an effect right at the camera and in the bottom of the screen (from 68% down), so nothing sits on the HUD. `spell_energy.gdshader` (`SpellFx.energy_material()`) is the general body for crystals, orbs and bolt cores. The sweep, ring, lightning, streak and ghost shaders now use the include. `SpellFx.flash` fades out at the camera.
- **Reap:** the sweep tears into streaks of churning energy with a feathered, white-hot leading edge instead of a flat cyan stripe.
- **Spark and every lightning arc:** `LightningArc` now uses midpoint displacement, so bolts kink at every scale and forks can fork again. Arcs waver, pulse and flicker in the shader. Spark crawlers have an HDR core, fade near the camera, and throw branching arcs to the floor.
- **Booming Blade:** the yellow half-disc was the cast ring drawn at the player's feet, and it now fades under the camera. Switching it on throws arcs from about 2 m out to the floor, and each bolt trails a lightning streak as it races ahead.
- **Frost Armor:** the white dome was also the ring at the feet. The orbiting shards are now clusters of glowing rime at chest height (radius 1.45 m), so you see them at the sides of the view. Below the bottom third of the screen they fade out. The cast adds a wider frost shockwave you can see ahead and a ring of glints.
- **Self-centred rings** (Battle Cry, Intimidating Shout, Seismic Cry, Purge, Death Shroud): they no longer fill the bottom of the screen. Purge's ring is drawn at 4.5 m (was 3) so it lands above the HUD.
- **Blink:** no more full-screen white flash.
- **Thunder Sweep, Thunder Javelin, Cinder Lance:** bolt cores and streaks churn and bloom, and they fade while still next to the camera.
- **Winter's Eye:** the flat blue ball is a churning ice orb with glowing icicles, and its halo fades at the camera.
- **Wraith:** the body churns, and it is summoned 2.5 m ahead instead of right at your shoulder, where it filled the view.
- **Pale Thread / Linger:** the hard white box beam is a soft, slowly wavering thread with a hot core.
- Unchanged and already fine: Inferno, Flame Wall, Comet, Tornado, Black Hole, the curses, Flame Jets. They pick up the new ring wherever they use it.
- Harness: `capture_spell` also swings once for Booming Blade, so its bolts show.
- Judgment calls: where the HUD fade starts (68-88% down the screen), Frost Armor's shard height and radius, Wraith's summon point, Purge's ring radius, the glow strengths (sweep 2.2, lightning 2.0, ring 1.3), and lightning that is more coloured than white.

---

## 2026-10-17 — v5.10.0: Menu readability pass

Part of the visual overhaul (user plan: spell effects and UI readability in parallel, then deaths, then the HUD). Readability and layout only: the gold-on-dark look, the ornate tooltips and the item cards stay as they were.
- **Theme** (`AetherStyle.build_theme()`, rebuilt `aether_theme.tres`): menu body text 15 -> 18 px, buttons and tabs 17 px, plain tooltips 14 -> 16 px. `TEXT_DIM` is brighter (0.66 -> 0.77), so secondary labels and stat names read against the glass. Buttons and tabs have distinct states: hover lights the frame and adds a soft gold glow, pressed or selected uses a heavier bright frame on warm gold glass. Screen titles 22 -> 26, sub-headings 17 -> 20, section headers 15 -> 17, stat rows a little taller.
- **Key hints:** `AetherStyle.key_hints()` draws a wrapping row of gold key badges with a short action each. It replaces the long grey help paragraphs on the inventory, stash, Fate Board, map and Spells screens. The old full sentences remain as the row's tooltip on the inventory and stash.
- **Shared frame:** tabbed screens sit under the tab bar with the same margins (`AetherStyle.MENU_TOP/SIDE/BOTTOM`, `menu_margins()`).
- **Tab bar:** a full-width dark band with a gold rule, larger buttons (150x36) and a `Tab` key badge.
- **Character sheet (C):** opened alone, it fills the screen with Offense (plus Record), Defense and Misc in three columns, and the Advanced view is centred at a readable width. Beside the inventory it stays one column (widened 360 -> 430).
- **Spells (K):** fills the frame. The spell library or a spell's page is on the left, and a loadout column (Spell Page, Stance Page, purse) is on the right. Icons and slots are bigger, and slot key captions are gold numerals. The panel no longer changes size between the library and a spell's page.
- **Map (M):** fills the frame, with a gold-framed map pane and an "Area" header on the info column. The info column hides where there is no map (the Hub), and the "no map" message is bigger.
- **Pause menu:** larger plate. The title is 40 px, and the buttons are 52 px tall in three groups (play / options / leave) with key hints at the foot. The two quit buttons turn red on hover.
- **Fate Board:** the side panel is 400 px so Slate names fit (ellipsis if they still overflow), and the rules text is shorter.
- 720p: menus scale with the window (`canvas_items` stretch), so a 1280x720 screen has the same layout. The capture harness ignores `--resolution` while the saved settings are fullscreen, so 720p was checked by downscaling the captures; the smallest text is still readable.
- Judgment calls: the brighter `TEXT_DIM` also reaches HUD widgets that use it (shared constant); the exact sizes; what each key hint says; Record in the Offense column; the three pause groups; red hover on the quit buttons. Not changed: the item cards, and plain stat tooltips, which still don't wrap, so a long one is a single wide line (pre-existing).

---

## 2026-10-17 — v5.10.1: HUD polish

The HUD part of the visual overhaul, after the v5.10.0 menu readability pass.
- **Life damage trail:** a hit leaves a pale band on the Life globe between the new level and where it was. The band holds for 0.45 s, then drains at 60% of the globe per second (`StatOrb.damage_trail`, shader `trail_fraction`). Life only: spending Mana is constant and doesn't need it.
- **Spell ready pulse:** when a spell comes off cooldown, its tile flashes gold and throws a gold outline outward over 0.45 s (`AbilityBar.READY_PULSE_SEC`). Spells with no cooldown never pulse.
- **Readability:** the LIFE/MANA labels are bigger and brighter (15 px, bright gold); the XP text is 15 px in full text colour (was 13 px dim); spell Mana costs are 14 px (was 12); the weapon card's type, set and gold lines are 13 px; the compass has a darker strip, bigger minor letters and more legible degree numbers.
- Harness: `capture_ui.tscn -- <png> hud_fx` captures the HUD just after a hit, with a spell just off cooldown.
- Judgment calls: the trail hold and drain speed, gold for the ready pulse, and trail on Life only.

---

## 2026-10-17 — v5.9.1: Death fades and kill bursts

Part of the visual overhaul (user plan: spell effects and UI readability in parallel, then deaths, then the HUD).
- **Corpses fade out:** after the death clip and the 1.5 s linger, a corpse now fades out (per-mesh `transparency`), sinks 0.3 m and gives off a puff of ash over 0.8 s (`Enemy._dissolve_then_free()`). Before, it vanished in one frame. Its shadow is dropped 40% of the way in, so no solid shadow is left under a see-through body. Enemies without a death clip, which used to vanish the instant they died, fade the same way. They stop moving and attacking first.
- **Kill burst:** Magic and rarer kills burst into sparks in their rarity colour, with a small flash and a light pop (`Enemy._kill_burst()`). Normal mobs just fall, so packs don't turn into fireworks.
- Judgment calls: fade time 0.8 s, sink 0.3 m, the burst only on non-Normal kills, and the ash colour.

---

## 2026-10-17 — v5.9.0: Forward+ renderer

User request after a side-by-side trial: switch from Compatibility to Forward+ and retune.
- **Renderer:** `forward_plus`, with `rendering_device/fallback_to_opengl3` so GPUs without Vulkan/D3D12 still start on Compatibility. Frame rates on the trial machine (RTX 2070 SUPER, 2560x1440) rose in 20 of 21 test scenes before the extras below.
- **Why everything looked darker at first:** Compatibility lights a surface about twice over when its light casts shadows (measured: 2.25x for a directional light, about 2.5x for an omni light; shadowed areas don't get the extra). Every map style had been tuned under that. Forward+ lights it once, so sunlit ground came out about 30% darker and shadows read stronger. Fog, ambient and unshadowed lights match between the two exactly.
- **Fix:** shadow-casting light energies are now Forward+ values: style `sun_energy` x2.25, the night moon, the hub moon, the Pinnacle arena suns, the test arena, and Ataras's Fiery Sun (an omni light, x2.5). They go through `ShadowLight.directional()` / `omni()`, which divides them back down on the Compatibility fallback. Shadows are now real: dune and hill slopes self-shadow where Compatibility washed them out.
- **Per-style extras** (`MapTileset.FAMILY_RENDER`, overridable per style): SSAO in every family (strongest in dungeons and cities), HDR glow with a per-family threshold (sunlit ground runs well above 1.0, so outdoor thresholds are 1.4-1.8), volumetric fog in dungeons (tried on the Pale too: barely visible for about 3 ms, so dropped), and a small exposure lift for snow (Compatibility had been clipping it to white). Dungeon fog is lit by the lights only, and torches (`FlickerLight`) scatter 4x into it, so torchlit air glows warm instead of the room greying out.
- **Glow retuned for HDR:** the Memory Nexus glow went from 0.9 to 0.55 intensity and its threshold from 0.85 to 1.1; the main menu's glow went from 0.8 to 0.55.
- The Fiery Sun's warning fill now shows clearly on the sand. It was always drawn but lost against Compatibility's over-bright orange.
- Harness: `CAPTURE_TIMING=<file>` makes the capture scenes record frame times. Outdoor layouts are still not fully reproducible from a seed (enemy counts differ run to run), so compare outdoor captures by look, not pixel for pixel.
- Judgment calls: every value in `FAMILY_RENDER`, keeping Linear tonemapping (no filmic or AgX re-grade), volumetric fog only in dungeons, and the stronger shadows Forward+ gives rather than softening them with more ambient light.

---

## 2026-10-17 — v5.8.0: Fate Board Stars

User design: the anchor becomes a Star, the board is a circle about half its old size, and four more Stars sit North/East/South/West. A Star takes a Lens; a Lensed Star lights small bonuses at set places on the board, and a Slate covering one claims it.
- **Circular board:** `FateBoard.GRID_SIZE` 75, `BOARD_RADIUS` 37 (was a 150x150 square, so half the width). Cells off the circle refuse Slates (`off_board`); the nebula shader cuts the board to a circle with a gold rim.
- **Stars** (`systems/fate_board/FateStars.gd`): the Centre Star (the old anchor) and North/East/South/West Stars 20 tiles out. All are solid. A Star is reached when a Slate chain from the Centre touches it. A reached Star then works like the Centre: Slates of any tag can connect to it, and the chain carries on through it (`FateBoard._flood_from_centre()`).
- **Lenses in Stars:** hold a Lens and click a reached Star (the Centre counts from the start). Right-click a Star to take its Lens back. If the chain to a Star is cut, the Star goes dark: its Lens stays, but its bonuses stop counting until the Star is reached again. The Lens's jewel modifiers count while the Star is lit.
- **Bonus sites:** each Star has 8 fixed sites 3-9 tiles around it, the same on every board. A Small/Medium/Large Lens lights 4/6/8 of them. The Lens's radius modifier picks the pool. Bonuses cycle through that pool from a starting point set by the Lens, so every pool entry shows up:
  - Amplify {tag}: +4% increased {tag} Damage, +2% increased Damage, +3% increased Crit Chance
  - Amplify attributes: +4 Strength / Agility / Intellect, +10 Life
  - Bridge {tag}: +0.5% {tag} Mastery (more), +3% Ailment Effect, +3% Skill Effect Duration
  - Free placement: +2% Movement / Attack / Cast Speed, +3% Cooldown Recovery Rate
  - Cheap: +1 Aether, +8 Mana, +5% Mana Regeneration, +2% reduced Mana Cost
  Claimed totals add to the Slate stat, misc and Mastery totals (`FateStars.totals()`, `Player._apply_fate_board_bonuses()`). They also show on the Character screen, the side panel ("Stars: x / y claimed") and the hover tooltips for Stars and sites. Lens cards and the Lens wiki list the pools.
- **Saves:** `fate_board_layout` (2) and `fate_board_star_lenses` are new. A layout-1 save shifts every Slate by (-38, -38) onto the circle. Slates that land off the circle or on a Star go back to the inventory.
- Judgment calls: the Centre Star is the old anchor (it gets a Lens straight away), Star distance 20, site count by Lens size, all pool values, Star Lenses not applying their radius modifier around the Star, and Star Lenses being removable (Slate-socketed ones aren't).
- Test: `tests/stars/test_stars.tscn` (26 checks). `capture_ui.tscn -- <png> fateboard outlines stars` screenshots it.

---

## 2026-10-16 — v5.7.0: Late-game player scaling (reversed Chain Bonus, Mastery, flat attack damage)

The audit behind this (user discussion): monster Life and damage compound per level and Tier, and they stay that way. Every player lever only added (weapon bases ~4x from ilvl 28 to 91, Strength, one increased% pool) or shrank (Chain Bonus). Early Fate Boards made a white rapier one-shot on-level mobs, and nothing multiplied late.
- **Chain Bonus reversed:** per tile it's now 0.25% for tiles 1-20, 0.5% for 21-40, 0.75% for 41-60 and 1% from 61 (was 1 / 0.75 / 0.5 / 0.25). A 40-tile chain gives +15% (was +35%), 100 tiles +70% (was +55%), 229 tiles +199% (was +87%). It still feeds increased damage for its tag and amplifies the attribute lines of Slates in the chain.
- **Mastery (user design):** each Slate tile gives 0.2% more damage of its tag, times (1 + the bonus of the chain it's in), summed per tag (`ChainCalculator.mastery_by_tag()`, `StatSheet.get_mastery()`). It's a "more" multiplier in `StatSheet.outgoing_more_multiplier()`, so weapon hits and spells both get it. Shown on the Fate Board chain readout, Slate hover cards and the Character screen. This is unrelated to the Mastery removed in v4.8.
- **Flat attack damage on Gloves and Rings:** new prefix "Adds X to Y Damage to Attacks" (`added_attack_damage`), added to every weapon hit's range before Strength, motion value and the multipliers (`Weapon.get_hit_range()`). Its tiers are steep by design: 1 at ilvl 1, 1-2 at 21, 3-4 at 40, 7-9 at 61, 11-13 at 72 and 16-19 at 83 (the high number is x1.75). Attack speed already rolls on both slots.
- Measured on saves: Artorias (L29) rapier expected hit 204 -> 182, Piercing Mastery +9%. Ariamis (L100, 229-tile Fire chain): Fire Chain Bonus +87% -> +199%, Fire Mastery +137% more, Intellect 247 -> 362 from the stronger chain, Arkanus's Elemental Fire 10.5k -> 37.9k per hit, other elements x1.36.
- Judgment calls: the steep flat-damage tiers. The user asked for Mastery and the reversal together, though both lean on the Chain Bonus and the late curve is steep. `Constants.MASTERY_PER_TILE` and `CHAIN_BONUS_TIERS` are the levers.

---

## 2026-10-16 — v5.6.1: Mobs threaten

Feedback: mobs weren't threatening at all. On-level light and standard hits were 1.5-4% of Life (probe_save_hits, Artorias L29). Mobs moved at 2.5-3.5 m/s against the player's 6, and a melee swing rooted them for 0.9 s with a fixed hit sphere, so stepping back dodged every swing.
- **Melee wind-ups step in, then lunge.** Before the tell, the attacker keeps walking at you (`EnemyMeleeAttack.is_closing_in()`). Over the last 0.35 s it lunges up to 3 m and tracks you until it's 1.3 m away (`Enemy.lunge_at()`). It won't lunge off a ledge, and a stagger cancels it. Backpedalling or sidestepping at walk speed no longer dodges; dash, block and parry do. Bosses are excluded. In a headless check, the slowest unit (Enforcer) landed 3 of 4 swings on a backpedalling player, up from 0.
- **Wind-up** 0.9 -> 0.75 s (MeleeUnit).
- **Chase speed** up about 35% for every regular unit (e.g. Brigand 3.5 -> 4.7, Shambler 2.5 -> 3.4, Cutthroat 5.5 -> 6.5, Enforcer 2.2 -> 3.0, golems 2.6 -> 3.5). Bosses unchanged.
- **Base damage:** light 7.5 -> 10, standard 13.5 -> 18 (heavy, elite and boss unchanged; growth curves unchanged). On Artorias at AL28, standard hits go to ~7% of Life and light to ~3.3%, inside the 5-8% baseline.
- Judgment calls: the speed table, lunge reach/stop distance, 0.75 s wind-up, and the two damage bases.

---

## 2026-10-16 — v5.6.0: Feedback batch (Sun blast, pack aggro, shop, scopes, stairs, item level)

- **Ataras's Fiery Sun** flares white-hot and trails fire as it falls. The impact (`SunExplosion`) is a white flash, a swelling fireball, a fire column rolling into a smoke plume, three staggered shockwaves, flung sand and embers, a lasting scorch and a camera shake (`CameraSway.shake()`, stronger near the centre).
- **Pack aggro.** Hitting one enemy pulls in its whole spawn pack (`Enemy.pack`, set by `GeneratedMap._spawn_pack()`), and any idle enemy within 10 m of the first hit.
- **Ranged mobs** fire faster (Exarch 2 -> 1.3 s, Javelineer 1.6 -> 1.0, Cantor 2.4 -> 1.5, Mindbender 2 -> 1.3) and their bolts fly at 30 m/s (was 18).
- **Gear Shop stock persists** (saved): it rerolls only when you level up, after 4 hours of play (new `GameState.play_time`, counted while unpaused), or when you pay for Reroll Stock.
- **Guns fire from the barrel.** Shots leave the gun model's muzzle and converge on whatever the crosshair is on (straight down the view when it's closer than 1.5 m). They used to leave a fixed socket and fly parallel to the view, so long rifles looked wrong.
- **Bolt Action Rifle scope.** Aiming zooms to 22 FOV and swaps the gun model (which filled the view) for a scope overlay with a reticle; shots leave the eye and look speed slows with the zoom.
- **Scroll wheel swaps weapon sets** (rebindable "Swap Weapons (scroll)", once per 0.3 s).
- **Projectiles clear stairs.** Staircases are walked on a hidden ramp along the step edges; shots now ignore it and only stop on the drawn steps (`Projectile.stairs_solid_at()`).
- **Depth Figments no longer drop.** Levelling runs on the Reality Engine's free Depth; maps drop Tier Figments only (the last Depths still drop Tier 1 once levelling is done).
- **Item level fix.** Rolled gear kept its base's item level, so hand-authored bases always showed Item Level 1. Items now carry the level they dropped at; requirements still come from the base tier (new `Item.base_level`; old saved items unchanged).
- Judgment calls: which ranged mobs and how much, the 10 m alert radius, scope FOV, only the Bolt Action Rifle is scoped.

---

## 2026-10-15 — v5.4.1: Bigger ammo pickups, ammo capacity upgrades

- **Ammo pickups doubled** (e.g. Revolver 12 -> 24, Pistol 24 -> 48) and the base ammo drop chance is 25% (was 15%), still scaled by how short you are.
- **Ammo capacity.** Each ammo type now has a carry cap: twice its starting ammo (the level the drop logic already counted as full). A full type leaves ammo packs on the ground, and a pack tops you up to the cap.
- **Ammo Store screen.** E at the Hub's Ammo Store opens it. **Resupply everything** fills every reserve to its capacity and every magazine, priced per round as before. Each ammo type has its **own capacity upgrade**: 5 tiers, +25% of the base cap each, the first costing 250 Gold per Gold-per-round of that ammo (Pistol 250, Shotgun 750) and each tier after double the last. Tiers save with the character (`ammo_capacity`).
- `test_roster_ammo` covers capacity and upgrades; `capture_ui` has an `ammo_store` mode.
- Judgment calls: the 2x base cap, +25% per tier, the price curve, packs staying on the ground when full, and resupply filling to capacity (so upgrading costs more Gold to refill).

---

## 2026-10-15 — v5.4.0: Dual wielding; jumping no longer dodges ground attacks

- **Dual wielding.** Any one-handed weapon that isn't a conduit (Cutlass, Dagger, Mace, Rapier, Saber, Shortsword, War Pick, Whip, Service Pistol, Revolver, Machine Pistol) can go in the offhand slot beside another one-hander. Right-click a one-hander with a one-hander in your main hand and an empty offhand and it goes to the offhand. **Shift+right-click** always targets the offhand. A two-hander or a conduit in the main hand sends an offhand weapon back to your inventory. Global modifiers from both weapons apply; each weapon's local modifiers only on its own hits.
  - **10% more attack speed** while dual wielding (`Player.DUAL_WIELD_ATTACK_SPEED`), multiplicative.
  - **Melee:** LMB swings left, right, left, then both blades at once (each weapon hits once). The offhand weapon is held and animated in the left hand.
  - **Dual melee stances** (their own pages): **Crossguard** (A) holds a guard with a 2x parry window, and a riposte strikes once with each blade. **Flurry** (B) charges for 1 s, then releases 3-7 alternating cuts by charge and a both-blade cross-cut (55% weapon damage per cut, 220% on the cross-cut, 6 s cooldown).
  - **Guns:** shots alternate between the guns, skipping an empty one. One reload refills both (Active Reload too). The ammo readout shows both magazines ("6 | 6"). The aim penalty: +4 degrees of spread (half while aiming), and aiming only tightens spread to 75% instead of 50%.
  - **Mixed pairs** (a blade and a gun): LMB and RMB use the main hand. The new rebindable **Offhand Attack** key (G or Mouse 4) fires or swings the offhand weapon. R reloads the gun whichever hand it's in.
- **Jumping no longer clears attacks marked on the ground.** A shared check (`GroundHit`) hits anywhere from 3 m below to 4 m above a ring's ground (a jump rises ~2.5 m), for boss and Aurelia circles and the Elite/Ascendant Volatile and Nova spells (which measured straight-line distance). Enemy melee swings also catch a player jumping over the attacker. Ataras's Desert Sweep stays jumpable by design.
- **Hits that catch you in the air deal 10% more** (`Player.AIRBORNE_DAMAGE_TAKEN`; mantling doesn't count). A loading-screen tip and the wiki's Order of a hit explain both.
- `tests/combat/test_dual_wield` is new. `capture_ui` takes `CAPTURE_OFFHAND`.
- Judgment calls: Shift for the offhand; the 4-hit combo; Flurry being charged; mixed pairs' Offhand Attack key and its default binding; dual guns sharing one fire cooldown; the aim penalty numbers; the 4 m column. `combat/test_stances` (melee speed) and `combat_pass` (ignite numbers) each had one failure before this change.

---

## 2026-10-15 — v5.3.3: PoE-style currency crafting from the stash, Lens on the cursor

- **Stash Currency tab crafts like Path of Exile's.** Right-click a currency slot to pick it up: it sits on the cursor (with its stash count) and its slot is framed in gold. Click any item in your inventory or a stash tab to use it, paid from the stash, and hold **Shift** to keep it in hand for the next click. Right-click or Esc puts it back. Hovering an item while holding an Orb shows its craft preview. Brands and Edicts still right-click on for the next craft. The Crafting Bench stays: click it while holding a currency to use it on the bench item.
- **Fate Board Lenses** go on the cursor when you left- or right-click one in the palette, then click a placed Slate to set it. Clicking the held Lens again puts it back.
- **Fate Board key hint.** A line under the status now always shows the rotate and flip keys (R and Q by default; it follows rebinding). The old hint vanished as soon as a Slate was selected.
- `InventoryScreen.use_stone()` is static now, so the stash shares the inventory's stone and Shard logic. `test_v460` checks the stash pick-up-and-use flow.

---

## 2026-10-15 — v5.3.2: Armour 5x weaker, Active Reload fix, silent attack tells

- **Armour** now reduces Physical hits by Armour / (Armour + 30 x hit), was 6 x hit (`DamageCalculator.ARMOUR_HIT_FACTOR`). That makes armour about 5x weaker for players and monsters alike. On the user's level-25 save, 580 Armour from ilvl-1 starter gear was stopping ~80% of every on-level physical hit, which hid the v5.3.1 damage increase. A standard hit at Area Level 19 went from 0.9% to 2.6% of Life, a heavy from 2.3% to 5.2%, an elite from 4.9% to 9.4%. Elemental and Esoteric hits are unchanged. Wiki, sheet and glossary texts are updated.
- **Fix:** the shot after a Perfect Active Reload errored before firing (no bullet, no sound). The arms also now leave the reload pose when Active Reload ends it early.
- Enemy attack tells keep their glint but no longer play the blade-scrape "schwing".
- `tests/balance/probe_save_hits` measures a save's character against every regular monster.

---

## 2026-10-15 — v5.3.1: Revolver Active Reload, arrow drop, hills, new map screen, shared stash

- **Arrows and bolts drop.** Player arrows fall at 5 m/s² and crossbow bolts at 2.5 m/s² (`Projectile.drop_gravity`), and each shot turns to follow its arc. Bullets and hitscan shots still fly straight.
- **Item-level Edicts** (61/72/83) only drop where the drop's item level reaches their own level (`Constants.EDICT_DROP_MIN_LEVEL`): monsters, chests and the Watcher's hoard.
- **Fix: a ground-target reticle could stay stuck on screen.** If the ability key went down and up within one physics frame (a quick tap), or its release was swallowed, the release never registered. The cast now fires as soon as the key is no longer held.
- **Revolvers fire as fast as you click.** No fire cooldown or hammer cycle.
- **Fan the Hammer is replaced by Active Reload** (the Revolver's stance). Every revolver reload shows a timing bar under RELOADING. Press R while the marker is in the gold zone and the reload finishes at once. Hit the bright start of the zone for a **Perfect**: 25% more damage for the next full cylinder. Miss and the cylinder **jams**: half the reload time again, and no second try.
- **Hills.** Open fields (Dunes, forests, snow, the Pale, park) get 0-2 broad hills per cell, and canyon basins get 0-1. They're 1.4-3.4 m tall and up to ~12 m across, with feet under 30° so you can walk up them. Each hill is a sphere cap, mesh and collider alike, so it costs little to collide with. Hills stay clear of terrace faces, cliffs, water, climb links, secrets, the start and the Vault dais. `terrace_top()` includes them, so packs, chests and props stand on them. Styles can tune them with `MapTileset.hills_per_cell` / `hill_scale`.
- **Shared stash.** All save slots use one stash (`user://save_slot_stash.json`). On the first boot, every slot's existing stash is merged into it: duplicate Uniques go into the tabs, and anything that doesn't fit gets a new tab. New characters (and the dev endgame test character) start with the shared stash.
- **Character sheet: Basic / Advanced** toggle at the top of the sheet replaces the More Info pop-up. Advanced shows the full stat breakdown in place of the stat columns.
- **Wiki uniques** now show "Equipped", "In your inventory" or "In your stash" as well as "In your Unique tab". Both weapon sets count as equipped.
- **Map screen (M) rebuilt.** It shows a real top-down picture of the whole map, with fog over cells you haven't visited and markers for you, monsters in explored cells, unopened chests, portals, the start and the Vault. Wheel zooms, drag pans and Space recentres. The side panel shows Tier/Depth, Area Level, the Figment's mods, monsters and chests left, and how much you've explored.
- **Monster damage x1.5** (light, standard, heavy and elite base damage). Bosses keep their own tuning.
- Tests: `test_ranged_stances` checks the revolver changes instead of Fan the Hammer, `test_verticality` probes hills, `test_stat_details` checks the toggle, and `test_v476` cleans up its stash file. `capture_map` has `hill` and `mapscreen` views.
- Judgment calls: the gravity values, all the Active Reload numbers, hill sizes and counts, the 1.5x damage, bosses being left out of the damage change, and exploration resetting when you re-enter a map through a portal.

---

## 2026-10-15 — v5.3.0: Ataras rework, beefier Fire Golems, character sheet More Info

- **Fire Golems** (Aurelia) have a fixed 3,000,000 Life (`FireGolem.LIFE`) instead of level-scaled Life.
- **Ataras: Sand Pillars.** At 85%, 65% and 45% Life he marks the ground under you; 3 s later a stone pillar bursts up there (`SandPillar`), hitting and throwing clear anyone still on it, and stays standing as solid cover. Pillars also stop his Mirage stones.
- **Ataras: Fiery Sun** (phase 3, 35%). He blinks to the centre, immune, and raises a sun that swells overhead for 2 s, hangs for 2.5 s, then slams down. Anyone not behind a pillar (seen from the centre) takes 7,000 Fire and 5,000 Kinetic, before mitigation. Blue strips show the safe ground behind each pillar, and the sun's light casts real shadows from them. The blast brings the pillars down. Any pillars he never got to raise come up at the start of the Sun, so there's always cover.
- **Ataras: new melee.** Jackal Fangs (three quick slashes, stepping in), Dune Reaver (a spin, then an overhead cleave down a line), Scarab Rush (a gap closer: a dash through you along a marked line, then a backhand), Desert Sweep (a wide, low 240° sweep you can jump over).
- **Ataras: Mirage Barrage.** He blinks to four random spots, leaving a sand clone at each; each clone then marks a line at you and hurls a stone (2,500-4,000 Kinetic). Dodgeable, and pillars block the stones.
- Ataras's phases are now 50% (Shifting Sands, as before) and 35% (Fiery Sun). Sandstorm Cuts, its echo, Sand Globes and Ticking Time are unchanged.
- **Character sheet: More Info** (button under the character header). Lists every stat your gear, socketed jewels, Slates and Lenses change, grouped by kind (`StatDetailsPanel`). Hover a value for its sources (each item, jewel, Slate with its chain and Lens multipliers, Lens, base and level); anything the total holds that those don't explain (Figment Tree, Unique effects) shows as "Other effects". Hover a name for what the stat is and how it works (`StatGlossary`; names come from the affix templates).
- The main sheet's hover texts were corrected (Intellect gives 0.5% Ward per point, not 1%; Spell Damage no longer mentions Conduit power) and now cover crit, offhand, resistances and Chain Bonus rows too.
- Tests: `tests/ataras` gained the combos, pillars, Sun and Mirage (and no longer hangs: since v4.89 its level-1 player died to the level-gap multiplier and the death pause stalled the arena's timers). `tests/character/test_stat_details` is new. `capture_pinnacle` has a `sun` view.
- Judgment calls: pillar eruption damage (1.6x his base hit), combo numbers, the Sun's timings, the 240° sweep, pillars collapsing in the Sun's blast, and Ataras being immune while he raises it.

---

## 2026-10-15 — v5.2.9: Hidden enemy rank folded into visible rarity

- Regular enemies no longer roll a hidden Normal/Magic/Rare rank (80/16/4). `Constants.EnemyRank` is just Normal or Boss now. Boss keeps value 3, so boss scenes load unchanged.
- **Crystallized Aether** drop chance and count follow the visible rarity, with the same offsets as drop item level: Normal +0, Elite/Champion +1, Ascendant +2. Bosses keep +5.
- **Drop rolls:** a Normal-rank enemy gets 1.15 rolls (was 1.0, plus 1.5 or 2.5 when the hidden rank rolled Magic or Rare), so the average across regular mobs is unchanged. Elite/Champion/Ascendant extra rolls are unchanged.
- At the user's call: melee feel stays as it is, maps keep the manual portal home, and maps stay without music. These came off the flagged gaps list.

---

## 2026-10-15 — v5.2.8: Heavy weapons rest over the shoulder

- The Greatsword, Claymore and Greataxe idle pose angled the blade across the crosshair. The heavy family's rest pose (`PlayerArmRig.RESTS`) now leans the blade right and back over the shoulder, so it leaves the right edge of the screen. Swings start and end from the new pose cleanly.

---

## 2026-10-15 — v5.2.5-v5.2.7: Item card defences, drop item levels, gun bash, scaling grades removed

- **v5.2.7: Scaling grades are gone.** They never affected damage: both callers passed a stat value of 0. Removed the Weapon/Ability fields, the `ScalingGrade` enum and multiplier table, DamageCalculator's stat/grade parameters, the item card line, the Mythic Grade Equivalent Bonus, and the descriptive primary/secondary scaling stats. 705 `.tres` files dropped the dead fields. The Ascendant corruption outcome, which raised a grade and so did nothing, is now **Honed**: the weapon's base damage x1.2 (`Weapon.honed`, saved, shown in Alt info).
- **v5.2.6: Gun bash** (V, rebindable): a short-range shove with any ranged weapon, 0.3 motion value with a small knockback, and it cancels a reload.
- **v5.2.6: Damage numbers** are larger with a thicker outline. Crits get a red outline and a pop. Crit info never reached enemy damage numbers before; they now restyle when the same frame's `damage_dealt` reports a crit.
- **v5.2.6: Fixed unique bases.** Every unique sits on one fixed `base_item`, so its level requirement and defence type never change. World drops below that base's item level skip it.
- **v5.2.6: Reload Speed modifier** on gloves and rings (20-70% over 6 tiers) and attack Slates (20-70% over 3 tiers).
- **v5.2.5: Item cards** show Armour, Evasion, Ward and a shield's Block Chance with the item's own flat and increased modifiers applied (in blue), as weapon damage, crit and attack speed already did. Item compare uses the same values. Alt info marks each explicit (and socketed jewel) modifier (Pfx) or (Sfx).
- **v5.2.5: Drop item level** is Area Level +0 for Normal, +1 for Elite/Champion and +2 for Ascendants and bosses. It used to follow the hidden random rank (+0/+1/+2/+5).
- **v5.2.5: Downhill slides** speed up on slopes and dungeon staircases (up to 20 m/s), last while the ground keeps dropping and follow the ramp. Uphill slows them. Tapping Crouch while moving downhill starts a slide without sprinting.
- **v5.2.5:** Ember/Frost/Volt/Void Ring resistance implicits roll 16-30%.
- **v5.2.5: Bug fix:** weapon damage modifiers almost never came from Orbs. Table-tiered modifiers (weapon damage, resistances, block, DoT multiplier) weighted their tiers 1..N while regular ones use 2..36, so they lost most rolls. Their weights now scale to a regular modifier's total at the item's level.

---

## 2026-10-15 — v5.2.0-v5.2.4: Verticality, secret rooms, the Watcher

- **Ledge climbing** (`LedgeClimb`): in the air, holding forward climbs any static ledge 0.5-2.15 m above the feet (a quick vault up to 1.2 m). Falling face-on without forward catches the ledge and hangs: forward or Jump climbs, Crouch or back lets go. Map boundaries, room walls and building shells are `no_climb`. Street wall collision was raised to 16 m.
- **Dungeons** raise about 30% of rooms 3 m onto a plinth, always at least one on the way to the Vault. Lintels close the gaps above mismatched doorways. Enemies cross on `NavigationLink3D`s. v5.2.3: about half the steps up become a 10-step stone staircase down the corridor (characters walk a hidden ramp), but the first climb toward the Vault always stays a ledge.
- **v5.2.2: Main-route verticality elsewhere.** Open fields climb in 2 m terraces over the last two steps to the Vault. Canyons raise about 35% of basins 3 m. Streets get a 3 m causeway across the longest street on the way to the Vault. Enemies cross every step on navigation links (their own navigation layer). Bosses path without them, so they never leave their level.
- **One secret room per Figment** (`SecretRoomBuilder`). v5.2.4 hid them better: dungeon secrets sit behind a cracked patch of an off-route wall that three hits break down. Open layouts get a hollow, leaning rock outcrop entered through a crack in the rim, up two boulders among decoys. "SECRET FOUND" banner on entry. Secret state survives portal trips.
- **`MapEncounters`:** a weighted encounter registry (groundwork for league-style content). A secret room rolls a Hoard (gilded chest, 3x drops, +100% rarity) or **the Watcher** (named the Weigher in v5.2.0, renamed in v5.2.1), a bargainer offering 3 of 5 deals. Each deal is a boon paid for with a price for the rest of the Figment, written onto the FigmentItem, or a challenge against an Ascendant pack for a hoard.
- Tests: `tests/v520/test_verticality` (78 checks); `capture_map` gained secret, step and stairs views.

---

## 2026-10-14 — v5.1.4-v5.1.10: Completion portal fix, Dev mode, Shard overhaul, level-up and savage-blow effects

- **v5.1.10: Savage blow.** A single hit that takes 25% of max Life, or at least 10% and drops you below half, flashes the screen edges red, widens the vignette and drains 60% of the colour, fading in about half a second. Smaller hits keep the usual dark flash.
- **v5.1.9: Level-up banner** (`ui/level_up`): a gold edge flash and a "LEVEL N" banner whose digits roll like a clock. One banner and one sound per XP grant. This replaces v5.1.8's world glow. v5.0.5 added the WC3 level-up sound.
- **v5.1.8: Shard of Tharsis** has four equal results: No Change, Bricked (Unmade or Hollow), Blessed (an implicit or a good effect) and Exalted (both). Each result only uses outcomes that change the item, so a Shard is never a silent no-op. A Shard implicit replaces the item's implicits, with no cap. Neutral or mixed outcomes left the roll. New `tests/crafting/test_shard`.
- **v5.1.8: Weapon modifier cleanup.** Fourteen modifiers no longer roll on weapons; existing items keep them. Damage vs full-Life enemies is removed from the game and stripped from saved items. Orb of Anchoring neither narrows on nor spends Brands. Aurelia's Earth Wheel calls out its length (7/14/21 quakes).
- **v5.1.5-v5.1.7: Dev mode** (`systems/dev/Dev.gd`): one switch for testing conveniences. It's on in the editor and debug builds and off in release exports, and Ctrl+Shift+D on the title screen toggles it (saved, with a "DEV MODE" tag). With it off: pinnacles use their design Life and cost Maw Fragments, and the Spell Testing Shop, Currency Exchange, test uniques, Level 90 Test character and the new **Unique Catalogue** (every Unique, Mythic and Unique Slate, free) are gone.
- **v5.1.4:** taking the boss's completion portal home and then the Hub's Portal to Map now lands you beside the completion portal, not at the map start. Indoor ceilings got a player-only collider (layer 3) so you can't jump through them.
- `probe_pinnacle` gained a ranged mode (and guns-only) that fires the way `PlayerRangedAttack` does.
- Two stale tests fixed: the bench craft count now starts from the stash's starting Quickenings, and the wiki list includes Unique Slates.

---

## 2026-10-13 — v5.1-v5.1.3: Visceral attacks, enemy tells, staggers; Currency Exchange; Edicts switch on

- **Visceral attacks** (ripostes, and charged attacks into the back of a rank-and-file enemy): player and enemy are locked for 1.1 s, with the player invulnerable. The weapon plunges in, twists and tears out at 0.55 s, when the damage, blood and hit-stop land. The camera pushes in.
- A dash cuts a swing's follow-through short. Enemy blows glint 0.35 s before they land. Combo finishers and charged attacks stagger rank-and-file enemies out of their attacks. Swings turn you up to 12° toward an enemy within 25° of the crosshair. Killing blows throw the body, and kill hit-stop is 2x.
- **v5.1.1-v5.1.2: Currency Exchange** in the Hub sells every Orb, crafting consumable, Brand and Edict (47) at 1 Gold from infinite stock (Shift + right-click buys 10). Dev-only since v5.1.5.
- **v5.1.3: Edicts switch on like Brands:** right-click to arm one for the next Orb, which consumes it (Preservation keeps it). One Edict at a time. Edicts no longer go onto items; one already on an item from an older save still applies.

---

## 2026-10-13 — v4.99-v5.0.9: Bloodborne combat pass, three-hit combo, head crits, vendor screen

Version numbers v5.0.1 and v5.0.2 were each used twice; both pairs are listed.

- **v4.99: Blood** (`BloodFx`): blood is thrown along every melee and gun hit, with gore on heavy blows and pools on kills. Golems, orbs and globes throw sparks and grit instead. Heavy swings end low across the frame, so the follow-through stays visible. The v4.99 quickstep dash was reverted in v5.0.1 at the user's request, keeping 0.15 s of i-frames against hits (not DoT).
- **v5.0: Three-hit melee combo** for every melee weapon. Hit 2 sweeps back, and hit 3 is the weapon's finisher (charged clip, 1.2x wind-up, heavier hit-stop, +10% damage). A press during recovery queues the next hit, and 0.5 s idle resets the chain.
- **v5.0.1: Head hits always crit** (melee and player projectiles). The crit spot follows the head bone's skinned vertices on 16 of 21 models.
- **v5.0.2: Map polish.** Spawns face the way out. Nights are brighter (ambient 58% of day, moonlight 0.28, fog thins at midnight). The Undercroft and Frozen Crypt got more light. Bone Flats and The Unbuilt got their own layouts.
- **v5.0.2:** "+% to Damage over Time Multiplier" (7-20% on gear) replaces "% more Damage over Time".
- **v5.0.3:** heavy two-handers swing 20% faster. **v5.0.4:** Unique Slates in the Unique wiki. **v5.0.6:** non-DoT hits pause the struck enemy for 0.05-0.12 s. **v5.0.7:** Damage over Time Brand. **v5.0.8:** Arkanus' fifth spell, Elemental Aether, on right-click.
- **v5.0.9: VendorScreen** is the standard NPC shop: the stock as a grid beside your inventory, right-click to buy and sell. The Gear Shop uses it.

---

## 2026-10-12 — v4.90-v4.98: Defence-driven survival, pinnacle Life, continuous DoT, Arkanus

- **v4.90:** max Life and Ward no longer grow per level, so late-game survival comes from defences. New Wiki tabs: Defences and Base Types.
- **v4.91-v4.92.1: Pinnacles** have fixed baseline Life (design values Aurelia 71M, Lord 68M, Ataras 65M, Herald 62M; lowered to 20-30M for testing in v4.97.4, and Dev mode switches between them since v5.1.5) and a flat 250k Ward. Bosses are Steadfast (stun-immune) for 6 s after an Electrocute or Freeze. The boss bar greys out while the boss can't be hurt.
- **v4.92-v4.95: Gear and defence retune.** Per-slot Life rolls (`slot_tiers`). 75% maximum Resistance (jewels add +1% per element). Enemies use the player Armour curve and real Resistance. Shock raises all damage taken. Intellect multiplies spell base damage on its own. Spell growth accelerates per level (x6.1 at 20). Armour bases x7.49 and Ward halved, with old items taking their base's current defences on load. Life rolls on Slates, jewels and Lenses. Death Shroud's Pale Pyre twist. Unique Slates. Dead ailment damage modifiers no longer roll.
- **v4.96: Continuous damage over time.** Ailments, ground fields, fire pots and Amaterasu deal damage every frame instead of in 0.5 s ticks; damage numbers are batched every 0.5 s.
- **v4.97-v4.97.8: Arkanus, the Forbidden Staff** (Aurelia's Mythic): it replaces the spell bar with four elemental spells on a fixed 10 Mana pool. Also: Orbs work on Figments as map-mod crafting, Opening and Tempering work on Uniques, and staves hold 6 sockets.
- **v4.97.1: Bug fix:** a preload cycle left the ItemCard scene empty, breaking every tooltip. `ItemSlotButton.new_item_card()` now loads it on use.
- **v4.97.6: Bug fix:** a Fate Board restore dropped Slates after rearranging (a moved Slate was saved last, so Slates connected through it failed the connection check). Restores now skip the check and return anything that can't go back to the inventory.
- **v4.97.9:** a running damage total above the boss bar. **v4.97.10:** heavier player gravity (x1.7, same 2.5 m apex) and less air drift.
- **v4.98:** monsters in Tier Figments gain x1.1 Life and x1.04 damage per Tier (x7.4 / x2.3 at T21). Arkanus got spell effects and sounds. WraithMinion no longer errors when its target is freed.

---

## 2026-10-11 — v4.89: Fighting far above your level is deadly, not just slow

- A level 14 character cleared an Area Level 74 Figment (a grandfathered pre-v4.75 Tier Figment; left as-is by the user's choice). Monster health already scaled steeply (x1.037 per level), but damage only x1.021, so being 60 levels under made fights ~9x slower but only ~3.5x more dangerous.
- **Monster damage now grows x1.035 per Area Level** (`AreaLevel.DAMAGE_GROWTH`): 21x at 89 instead of 6.2x.
- **The player's maximum Life and Ward grow x1.0185 per character level** (`AreaLevel.player_pool_scale`, 3.0x at 89), so on-level hits stay where they were (fitted with `probe_power_curve`: about 7.7% of typical Life after Armour at 89; a few tenths of a point harder at levels 30-70). It's a bit more than the damage ratio because Armour stops less of a bigger hit.
- Result: a level 14 at Area Level 74 takes about 34% of their Life per standard monster hit (12% before). A few levels above you is barely harder.
- **Natural stat growth** per level is 0.42 of each stat (was 0.6), at the user's call.
- **Level-gap damage** (user: a gap that large should one-shot): monsters further above you than your XP zone (7 + 10% of your level) deal x1.04 more per level past it (`AreaLevel.gap_damage_multiplier`, applied in `Player.take_damage` for every Enemy source). A level 14 takes about 12% of their Life from a standard hit 20 levels up, 63% at 40, is one-shot from about 50 and takes 289% at 60. Within the zone nothing changes.
- **Aurelia is level 95** (`Aurelia.boss_level`, replacing the level-30 testing switch), she and her golems both; her loot still rolls at the Pinnacle's item level. At 95 she's about 20% tougher and harder-hitting than a level 90 Pinnacle, and a level 89 player is inside the XP zone, so no gap multiplier. `test_aurelia` levels its player to 95.

---

## 2026-10-11 — v4.88: Aurelia hunts combos, a demonic arena, her own music

- **Combo brain.** BossBrain gained two hooks: `Enemy.ability_weight()` (multiplies a ready ability's pick weight) and `Enemy.urgent_ability()` (cast at once, skipping the gap and cooldown). Aurelia uses them: an Entangled player gets Searing Thrust if in reach, otherwise Fire Wall, once per Entangle; a Chilled/Frozen player draws Lightning Bolt and an Ignited one her cold spells (x6 weight); with no ailment on you she favours the set-up spells (Roots, Ice Spears, Fire Wall, x1.8). Entangle now lasts 2.5 s so a Fire Wall from across the arena can land in time.
- **Forbidden Fire is black**, Amaterasu's flame (mixed black flame shader, dark embers, violet light and icon).
- **Her original skin is back** (the model's Vile Temptress body and wings); the Queen of Suffering textures are gone.
- **Demonic arena:** obsidian floor veined with fel violet, a Warcraft III demon seal (demonrune4) turning under the hub, a ring of 16 demon sigils (demonrune1/2/3/5/6) near the rim, dark obelisks/stalagmites/rocks instead of ice pillars, six violet fel braziers, and a violet sky, fog and light. Textures in `assets/textures/aurelia_arena/`.
- **Music:** `assets/music/boss/aurelia.mp3` (the user's track) loops for her fight.

---

## 2026-10-11 — v4.87.1: Status icons on health bars, shattering riposte bar

- **Status icons under every enemy and boss bar** replace the coloured orbs over enemies' heads (`StatusIconRow`, drawn by `ui/icons/StatusIcons.gd`). One standard per effect: a glyph in the effect's colour, on a square tile for ailments, a diamond for curses and a disc for other debuffs (roots, stuns, slows, marks). Each has a sliver under it draining with its time left, and a count when it stacks (Chill, Scorch, Armour Shred, Suppressed).
- **Riposte window:** the blinking red light over the enemy is gone. While an enemy can be riposted, the filled part of its bar shatters like a struck window (`BarShatter`): cracks race out from an impact point, a web of rings joins them, chips fall away and a glint runs along the glass until the window closes.
- `StatusEffectComponent` gained `active_effects()`, `remaining()` and `stacks()`.
- Not changed: the player's own status chips on the HUD are still text.

---

## 2026-10-11 — v4.87: Cast times, Edict names, Linger, Aurelia's roots and ailment combos

- **Cast times** (user: damaging spells get minimal cast times of 0.5-1 s by strength): Spark 0.8 s, Ice Pulse 0.75 s, Cinder Lance 0.5 s.
- **Item-level Edicts renamed:** 61 = Edict of Burden, 72 = Edict of Promise, 83 = Edict of Freedom.
- **Linger is a spell, not a curse.** It no longer counts toward the curse limit or pushes your other curse off, drops the Curse tag (so Curse Effect gear no longer touches it) and its text says "afflicts".
- **Aurelia's fourth spell, Entangling Roots** (`AureliaRoots`): five lines of roots tear up out of the ground toward you; caught, you're Entangled (rooted 2 s, and you can't dash or jump out). Upgraded: a second wave between the first lines 0.6 s later.
- **Upgrades now start at 90%:** one spell each at 90%, 75% and 50%; all four by 25%.
- **Ailment combos** on anything in her fight (`AureliaAilments.hit()`, used by her spells, golems, fire pools and black fire): Chilled/Frozen + Lightning -> Electrocuted and Shocked; Entangled + Fire -> **Forbidden Fire** (green fire, 80% of her hit per second for 4 s, refreshes rather than stacks); Ignited + Cold -> Pallid. Combos land before the hit, so the Shock raises the bolt that caused it.
- **Pallid (and Meager) on the player now lower the player's damage.** Before, only enemies read them. `StatSheet.outgoing_more_multiplier()` folds them into every weapon and spell hit.
- Sounds: Entangling Roots, Purge, Incinerate and Cripple from WC3.
- Judgment calls: root lines, fan width and the upgrade (a second wave); Forbidden Fire's numbers; combos never remove the ailments that caused them.
- Known: `tests/crafting/test_level_edicts` fails its bench-currency count when the last-used save slot already holds Orbs of Quickening (the test reads the real stash). Not a game bug.

---

## 2026-10-11 — v4.86.1: Warcraft III sounds everywhere they fit

- The user found the old sounds cartoony. `tools/mdx_pipeline/wc3_library.js` fills SoundLibrary slots from the local WC3 install per `wc3_library.json` and rewrites `data/sound/sound_library.tres` (files land in `assets/sfx/wc3/`).
- Replaced: melee hits (metal slicing/chopping flesh, metal on metal for armour, parries and shield blocks), Heroic Slash for ripostes, the Blademaster's critical strike, explosions (mortar, exploding barrels), bullet hits on flesh (arrow impacts), every Pinnacle boss sound (spell casts, void casts and bursts, banshee moans, Life Drain beam, fire, frost, ice shattering as breaking glass, lightning, Impale for sand, whirlwind whooshes, summons, Battle Roar, Sargeras's roar, War Stomp), item pickup and drop, the crafting anvil, the UI click.
- Ambience: forest (Ashenvale) and eerie tunnel (dungeon cave). The factory hall and boiler room loops briefly got WC3 city/sewer ambience, which put birds in the Foundry; they are back to the original machinery loops.
- Kept on purpose: gunshots, reloads and dry fire (WC3 only has a musket and cannons), bullet ricochets and arrow thunks on walls (WC3's equivalents are swords on stone), enemy body falls (WC3 deaths are voiced screams that don't fit golems), thunder, and the rain/wind/river loops (WC3's are 6-11 s and repeat audibly; the audio test wants 30 s+). Weapon swing slots stay empty: WC3 has no swing whooshes.
- The old files those slots used are still in `assets/sfx/`, unreferenced, for comparison.

---

## 2026-10-11 — v4.86: Aurelia, the final boss

- **Aurelia** (`entities/enemies/aurelia/`) replaces the Lord of the Elements at the Reality Engine. She's meant to be the final boss; for now she's a Pinnacle choice. The Lord still works (`Pinnacle.BOSSES` marks him `hidden`; `Pinnacle.offered_bosses()` is what the Reality Engine and the character sheet list).
- Model: Dread Jaina (Retera), with the body and wings swapped to the Queen of Suffering's Reforged textures for her pale blue skin. Fire Golems: Fire Golem (Vulfar). The user may replace her model; it's only `data/enemies/definitions/aurelia.tres`.
- **Kit:** Ice Spears (eight icicles in a star, one aimed at you; lines show their paths), Fire Wall (a quarter circle of fire rolling outward that splits down the middle, leaving a 2.4 m gap), Lightning Bolt (warning strikes on you 1.5 s then 1 s apart, then a big bolt 0.75 s after where the last one landed), and two melee moves: Staff Sweep (frost arc) and Searing Thrust (a line of flame).
- **Phases** at 90/75/50/25%. 2: she casts faster (wind-ups and cooldowns). 3: Earth Wheel (7 or 14 quakes), one random spell upgraded. 4: two Fire Golems, another upgrade, faster again. 5: Earth Wheel (14 or 21), then "Amaterasu", two golems (topped up to two), every spell upgraded, Living Bombs.
- **Upgrades:** Ice Spears softly track you (38°/s for 2.4 s), Fire Wall leaves one or two burning pools that go away at the next phase, Lightning Bolt has one fewer warning strike.
- **Earth Wheel** (`AureliaArena`): two thin opposite safe wedges (22° each); 1.2 s later everything else quakes for 60% of your max Life + Ward (Kinetic, before mitigation), and the next wedges flash up at once, turned 20-34° left or right. The first set stays up 2 s so it can be found. She blinks to the hub and is immune throughout.
- **Amaterasu:** black fire creeps in from the rim and takes the whole floor over 90 s; standing in it burns 2.75% of your current Life + Ward per second as Fire. Black flames are drawn with mixed (not additive) shaders, since additive can't make black.
- **Fire Golems** chase you and slam a 10 m line of erupting fire that knocks you into the air (`Player.knock_up()`: no steering, jumping, dashing or attacking until you land). In the last phase a knock-up gets you a Living Bomb (3 s fuse, 5 s cooldown).
- **Sound:** her fight uses Warcraft III spell sounds (Frost Nova, Flame Strike, Monsoon, Lightning Bolt, Earthquake, Shockwave, Rock Golem, Infernal...) pulled from the local install by the new `tools/mdx_pipeline/wc3_sounds.js`.
- **Testing switch:** `Aurelia.testing_level` (30) fights her and her golems at level 30 instead of Area Level 90, so every phase can be reached. Set it to 0 to restore.
- Judgment calls to revisit: the hub under her is never safe during Earth Wheel (otherwise standing in the middle skips it); the black fire starts at the rim and spreads over 90 s (a soft enrage, since a share of *current* Life can't kill on its own); golems in the last phase top up to two rather than adding two more; damage numbers (spears 0.8x, wall 1.3x, small bolts 0.5x, big bolt 2.4x, bomb 1.8x her hit); Earth Wheel shows two wedges.
- Tests: `tests/aurelia/test_aurelia.tscn` (38 checks). Look check: `tests/ui_capture/capture_aurelia.tscn -- <out.png> <wheel|firewall|spears|lightning|amaterasu|golem|bomb> [player|overview] [delay]`.

---

## 2026-10-11 — v4.83: The Pale, a sixth Figment family

- Three new styles: **Bone Flats** (open field of white sand, pitted dunes, rib cages, tusks and bone spires), **Hollow Reach** (a canyon whose cliffs are covered in clustered holes) and **The Unbuilt** (a streets layout of blank chalk buildings, colonnades holding up nothing, stairs to nowhere, a giant ring and an obelisk with a floating orb).
- Holes come from a shared shader include (`shaders/pale_pits.gdshaderinc`): clusters of round pits that shrink toward the cluster's edge, plus a finer scatter between them, with dark interiors, a raised lip and bent normals so they shade as depressions. The WC3 ground shader gained `desaturate` and the pit layer; `MapTileset` gained a Pits group (`floor_pit_amount`, `wall_pit_amount`, `pit_scale`, `pit_color`, `ground_desaturate`).
- The doodads are primitive meshes made by `tools/generate_pale_doodads.tscn` (24 scenes, 6 shared materials), not WC3 models. Re-run it after changing the kit.
- Judgment calls: the Pale has no night. `MapTileset.fixed_time` holds the clock at late morning, because white-on-white went blue-black at night. It gets its own **Ashfall** weather (slow pale flakes, no sound) instead of reusing snow.
- **Settings > Reduce Hole Patterns (Pale maps)** scales every pit down to a faint few (the `pale_pit_strength` global shader uniform), for players with trypophobia.
- Figment Tree: a Pale fork ("Pale Memories", notable "Bone Quiet") in the Terrain sector. A sector with more than five forks starts them further out so spacing holds; the other sectors don't move.

---

## 2026-10-11 — v4.85: Interior globes, white damage chunks, amulet curse corruption

- **Life and Mana globes:** the sloshing liquid is gone. Each globe is a glass sphere you look into: the shader marches each pixel into the sphere through a slowly turning volume of glowing energy, with an etched back wall behind it, a fresnel rim and a glint (`StatOrb.ORB_SHADER_CODE`; the two globes' noise is offset so they don't move in step). The first interior pass looked down onto the fill from above, which made 120/200 read as about 90% full. The view is now nearly level with little refraction, so the fill's height matches the value, the top edge only breathes slightly, a bright line on the glass marks the exact level, and the empty part above it is darker. `tests/ui_capture/capture_orbs.tscn` renders the globes large at several levels (and an enemy bar mid-hit) for checking.
- **Enemy and boss health bars:** each hit's lost slice turns white, holds for 0.14 s, then thins and fades over 0.4 s (Borderlands style). Quick hits stack as separate chunks; healing covers chunks under the new fill. This replaces the lighter "just lost" trail on both (the boss bar got it in v4.85.1).
- **Amulets** can gain "Enemies can have +1 additional Curse" as a corruption implicit (Shard of Tharsis, Add Implicit or Add Second Implicit), as well as rolling it as an item level 61+ modifier.

---

## 2026-10-11 — v4.84: Curse auras, curse limit, Curse Effect gear

- **Hex Aura** (new ring-3 twist for Meager, Fracturing, Decompose and Elemental Fragility, after Hex Potency): the curse becomes an aura. Casting switches it on instantly (no targeting) and again switches it off for free. Every enemy within the spell's radius of you stays cursed at 25% more strength (fading a second after they leave), with a ring on the ground in the curse's colour. It drains 8% of maximum Mana per second.
- **Death Shroud** is an aura with the same rules: its Pallid is now 1.75x strength (35% less damage dealt, up from 20%), and it drains 10% of maximum Mana per second.
- **Drain:** base Mana regen is 5% of maximum per second, so on base regen a Death Shroud runs Mana down in about 20 s and a curse aura in about 33 s. Mana regen gear is what keeps them up. Mana cost reduction and the spell's Efficiency nodes lower the drain. When Mana can't pay, every aura switches off with the "Not enough mana" line. Several auras drain together.
- **Curse limit:** an enemy holds one curse at a time (Linger counts). A new cast curse replaces the oldest. An aura's pulse only lands when there's room or it already holds that curse, so a cast curse isn't overwritten by an aura a moment later.
- **New gear lines:** "+% increased Curse Effect" (helmet and amulet, about 8-18% across tiers) and "Enemies can have +1 additional Curse" (amulet only, item level 61+). Curse Effect also strengthens aura curses; Hex Potency's per-point bonus stays.
- Spell cards show the aura strength, the drain (as a share and per second for your Mana), the curse limit with your gear, and Death Shroud's stronger Pallid.

---

## 2026-10-11 — v4.83: Item-level Edicts, a new top tier, Crafting Bench, Herald spin slash

- **New top gear tier:** gear modifiers have 6 tiers now. The old Tier 1 is Tier 2, and a new Tier 1 sits above it at a quarter more (one decay step), opening at item level 83 (item levels already reach the high 80s in the endgame and 90+ from bosses). The ladder is re-gated to 83 / 72 / 61 / 40 / 21 / 1, so the old best tier opens at 72 instead of 80 and the old Tier 2 at 61 instead of 60. % Weapon / Spell Damage (191-225%), flat weapon damage (35-41) and the hybrid line (86-101%) got an 83 row on their own tables; small whole-number lines (extra projectiles, skill levels, the new block lines) didn't. Doc-sourced weapon modifiers keep their own top level as Tier 2, with the new Tier 1 at 83. The new tier is the rarest roll (weight 2, was 4 for the old Tier 1). Jewels and Slates keep their own ladders. Corrupted special modifiers scale off the best tier, so they're a quarter stronger too.
- **Old saves:** gear saved before this moves every tier number down one (a saved Tier 1 shows as Tier 2), values unchanged (`ItemSerializer._shift_to_new_tier_ladder`, keyed on the new `tier_ladder` field).
- **Three item-level Edicts:** Edict of Sixty-One, Seventy-Two and Eighty-Three. On the item's next craft, any modifier added must be a tier needing at least that item level, and only modifiers whose tier needs less can be removed (Severance, Absolution, Recasting's removal), so good rolls are safe. If nothing qualifies (an Edict of 83 on an item below 83) the craft is refused at no cost. Gear only. Drop weights 3 / 1 / 0.25: the 83 is about one in 3,600 currency drops (currency rolls take fractional weights now).
- **Stash currency tab:** groups were placed at fixed spots and overlapped (the defence Brands ran into the other Brands, extra currencies into the row above). They're now packed onto shelves automatically, so they can't overlap. The new Edicts have slots.
- **Crafting Bench** on the currency tab: drop an item or Slate from your inventory on it, then right-click a currency to use it on that item with the stash's own currency. Right-click a Brand to switch it on (it glows) for the next bench craft. Hovering an Orb shows the bench item with what that Orb would do (removals in orange, the modifiers it can add). Click the bench to take the item back. The bench item is saved with the stash. Stones still need the inventory.
- **Spell webs for the v4.82 spells** (each spell needs a twist): the four curses share Hex Potency (+8% curse strength per point, 3 points) and Lingering Hex (lasts 50% longer); Linger gets Contagion (spreads to 3), Pale Thread gets Long Thread (holds to 26 m), Death Shroud gets Grave Chill (shrouded enemies are also Slowed 35%). Spell cards include them.
- **Herald of the Maw:** from phase 2, a Shadow Lunge that doesn't hit a pylon ends in a 360-degree slash (4.5 m, a 0.4 s warning ring, 80% of the Lunge's damage). The Void Beam turns 20 degrees a second faster each phase (20 / 40 / 60).

---

## 2026-10-11 — v4.82.2: Offhand Conduits stop pretending to be weapons

- Offhand Conduits (Rod, Tome, Grimoire, Talisman, Fetish) are never swung or fired, yet their cards showed weapon damage, crit chance and attack speed, and they could roll "+% Attack Speed" (Fluid) and "+% Critical Strike Chance" (of the Sharp), which are local to the weapon and did nothing there. Flat and % weapon damage were already kept off them.
- `Weapon.can_attack()` is false for them. Their cards show no damage, crit or attack speed (Spell Damage and Cast Speed stay), the Alt view drops weapon scaling, comparisons skip hit/DPS/crit, and the character sheet hides the Offhand Damage/Crit rows. Neither drops nor crafting can roll the two local hit mods on them anymore (`ItemRoller._eligible_weapon_affixes`).
- Kept: global modifiers that help spells (increased Critical Strike damage, Spell damage, Ward on hit, ailment chances). Main-hand Conduits (Wand, Staff, Athame, Spell Gauntlet) still attack and keep everything.
- Offhand Conduits that already rolled Fluid or of the Sharp keep the line. It still does nothing; a Severance can remove it.

---

## 2026-10-11 — v4.82.1: Spell cards show what spells actually do

- Spell cards have a new section with the real numbers at the spell's level and your gear (`data/abilities/spell_effect_text.gd`, which reads the same constants the spells use, so the card can't drift from the code). Curses show each penalty (e.g. "Cursed enemies deal 15% less damage"), what lowered resistance means in damage taken, duration and curse strength (level and Debuff Effectiveness). Warcries show the buff or debuff (Battle Cry's "% more damage" with its per-level growth, Intimidating Shout's "20% more damage of every type"), radius and duration. Linger and Pale Thread show damage per tick and in total, Ward per second (also as Ward/s for your current maximum) and break range. Death Shroud, Frost Armor, Purge and Blink say what they do.
- Every status a spell can apply is spelled out too: Chill's slow and Freeze threshold, Shock's and Unraveling's extra damage taken, Pallid's damage reduction, and Ignite, Bleed and Aetherburn as a share of the hit. Each is scaled by your effectiveness, duration and damage-over-time gear.
- Death Shroud's Pallid now scales with Pallid and Debuff Effectiveness like other Pallid sources.

---

## 2026-10-11 — v4.82: Curses, Pale spells, shield block, clearer Severance

- **Severance preview:** modifiers the held Orb can remove now sit on an orange band with an orange bar and orange text on the item card (`ItemCard._add_highlighted_mod_line`). Replace marks turned rose so they can't be mistaken for removals. The inventory status line says "Can remove N of M modifiers (highlighted orange...)".
- **Shield block:** the increased line is now a suffix, "+30-95% increased Chance to Block" (6 tiers), multiplying the shield's chance. A new prefix, "+2-8% Chance to Block" (4 tiers), adds flat points first. Block is still capped at 75%. Shields that already rolled the old 8-10 line keep it as flat points, which is what it always did.
- **X in the inventory** swaps weapon sets, even onto an empty set (in play, an empty second set still swaps the stance page instead).
- **Curses (new spells, ground-targeted, 6 s, +3% strength per level):** Meager (15% less damage dealt, 30% less evasion), Fracturing (30% less armour, 15% more Physical damage taken), Decompose (-25% Entropic resistance), Elemental Fragility (-20% Elemental resistance). Debuff effectiveness gear scales them. They stack with each other; there's no curse limit yet.
- **Pale spells:** Death Shroud is a toggle like Booming Blade: enemies within 6 m are Pallid, fading a second after they leave, with a pale ring on the ground. Pale Thread links you to the enemy at the crosshair for 5 s: Pale damage every 0.25 s and 6% of max Ward per second, breaking past 18 m. Linger curses the enemy at the crosshair with 6 s of Pale damage over time and slows it by 25% ("boggled"). If that enemy dies with Linger on it, the curse moves to the two nearest enemies within 10 m. Pale Thread and Linger refuse to cast, at no cost, with no enemy near the crosshair ("No target").
- **Out of Mana** plays Warcraft III's Human "Not enough mana" (at most once every 1.5 s). WC3 maps NoManaHuman to `KnightNoEnergy1`; the classic recording is extracted from the local install.
- Judgment calls: "boggles a target's mind" became a slow; Death Shroud costs nothing to keep on, like Booming Blade.

---

## 2026-10-11 — v4.81: Styled inventory, character sheet and stash

- **Character sheet:** a header at the top left with a portrait medallion (a drawn hooded figure with Aether-lit eyes, a gold tick-marked frame and the level on a diamond badge), the character's name (the save's `player_name`, or "Nameless Wanderer"), "Level N" and an XP bar with numbers and a percentage (`CharacterHeader`). Level and XP left the Misc list, since the header shows them. Section titles are gold headings (`AetherStyle.section_header`) and stat rows are striped (`AetherStyle.row_box`).
- **Inventory and stash:** each half sits in a framed glass plate (`AetherStyle.wrap_in_plate`, which the screens never used before), with the same gold headings. The stash uses the deeper veil the other screens use. The inventory's plates follow their panel, so B or C alone shows one framed half.
- The portrait is drawn in code until characters have portrait art.

---

## 2026-10-11 — v4.80.1: Spell effects drew as squares in Ataras's arena

- **Cause:** the sand arena added a second directional light (a warm sun) next to the arena's own. On the Compatibility (OpenGL) renderer every directional light past the first adds a lighting pass, and that pass draws additive effects without alpha. Every glow, mote and spark came out as a solid square. Confirmed in-engine: the same additive quad was square with two directional lights and round with one, regardless of environment, glow or omni lights.
- **Fix:** the sand arena re-colours and re-aims the arena's existing light instead of adding one (`PinnacleArena._build_sand`). Rule for new scenes: **one directional light per scene.**
- **Hub motes turned square looking north-west from the centre:** the same renderer quirk from a different trigger. The one shadow-casting omni light in the game (warm, above the Hub's centre) adds a pass that draws additive effects in its range without alpha. Whether it happens depends on what the camera sees. Turning shadows on that light off fixed it; captures from three angles confirm. Directional-light shadows are fine.

---

## 2026-10-11 — v4.80: Load-time lag, Figment Tree lag, weather looks, mobs not dying

- **Mobs not dying / errors everywhere:** v4.79's boss sounds were committed but never imported, so the sound library failed to load and every sound call threw a script error. Some effects play their sound before dealing damage (Comet's impact), so the error aborted the hit. Fixed by importing (`Godot --headless --path . --import`). `SoundLib` now falls back to an empty, silent library if `sound_library.tres` ever fails to load, so a missing sound can't break gameplay again.
- **Weather lag on map load:** rain, snow and sandstorms ran up to 2,400 CPU particles and pre-simulated their whole lifetime (up to about 10 s) before the first frame. They now run on the GPU (`GPUParticles3D`, built from the same CPU setup with `convert_from_particles`) with fewer particles. Sky, sun and fog follow the day/night clock 5 times a second instead of every frame (lightning flashes still update every frame; setting the time or weather updates the next frame).
- **Weather looks:** sandstorms showed only orange fog, so you heard the storm but saw nothing. They now have sand streaks driven sideways and big dust clouds rolling through. Rain and storms got the same treatment: heavier, wind-slanted streaks (storms slant more) and grey mist sheets drifting past. Nearby streaks fade out before they reach the camera.
- **Figment Tree lag on open:** the progress grid loaded every map style to read its name, and each style references all of that map's textures and building scenes (about 1.25 s for all 19). It reloaded them on every redraw once they were released. `MapTileset.STYLE_INFO` now holds each style's name and family, so the tree, Figment drops (naming), Figment tooltips and the loading screen no longer load styles. Debug builds warn if a style drifts from the table. Style ids are scanned once, and the tree view counts points once per draw instead of once per node.
- **Boss effects hitching on first use:** their materials compiled mid-fight the first time each appeared. `SpellWarmup` now also plays every element's boss impact, wind-up glow, hazard aura and bolt dressing (silently) behind the loading screen.
- **Rain always comes with its sound:** `MapAtmosphere` now owns the weather sound (`base_ambience` + `play_weather_sound()`). Changing the weather on a live map swaps its particles and its ambience loop together, so they can't drift apart. A missing or unimported ambience loop logs an error instead of going silent.

---

## 2026-10-11 — v4.79.1: Pinnacle bosses and the HUD broke on a stale class cache

- **No Pinnacle boss, blank weapon panel:** v4.79's two new scripts (`BossFx`, `MapAtmosphere`) were reached by `class_name`. A game run before Godot rescanned the project had a global class cache without them, so `PinnacleBoss` failed to compile, and the failure cascaded through `Player` and the HUD's item scripts. No boss spawned and the weapon panel never refreshed. Both scripts are now loaded by path (`const BossFx := preload(...)` in `Enemy` and `BossBrain`, `MapAtmosphere` in `GeneratedMap` and `Minimap`), so they work with or without the cache.

---

## 2026-10-11 — v4.79: Boss spell effects and sounds, Herald fixes, day/night and weather, ceilings

- **Herald of the Maw: casts that did nothing.** Her melee is a casting gesture with a 4.8 m reach, but its strike sphere reached about 2.9 m. She stops at 4 m, so from there every swing played and missed. The strike sphere now grows to the attack's range (`Enemy._fit_hitbox_reach`; Ataras, at 4.2 m, had the same gap), and the swing shows as a **Void Lash** of the void out to her reach. Two smaller cases: Call the Hollow could be picked at the summon cap and bring nobody (now skipped at the cap), and her Void Beam and Feed the Maw played a stretched swing for their whole channel (they now loop her channel clip through `Enemy.begin_channel`).
- **Boss spell effects** (`BossFx`): every boss ability gathers a glow at the hand while it winds up and lands with an effect in its element: fire leaves scorch and embers, cold leaves frost shards and mist, lightning strikes from above, the void implodes, and physical hits throw dust and cracks. Hazard pools burn or seethe while they last. Charges trail sparks, summons open a gate, pulls draw a vortex and phase changes roar. Pinnacle bolts glow and trail. Boss-specific:
  - **Herald:** Void Lash, a Void Beam with a white core, a violet sheath, sparks where it ends and a hum, and tendrils into the Maw while she feeds it.
  - **Ataras:** sand crescents on Sandstorm Cuts (fainter on echoes), a sand-spear thrust, gates for Sand Globes, a quake on Shifting Sands and sand swirls on Ticking Time marks.
  - **Lord:** element sweeps on his combos, a burst when Cataclysm lands, and a heavy landing when he descends.
- **Boss sounds:** 52 new cuts plus a void-beam loop in `assets/sfx/boss/`, from CC0 OpenGameArt packs (see CREDITS). They cover spell casts, void casts and bursts, ghostly moans, fire, frost, ice shatter, shock, sand, whooshes, summons, roars and heavy impacts. Element impacts replace the single explosion every ground ability used to play. The Herald moans on phase changes and the Lord roars deep. `tools/sfx_pipeline/fetch_cc0.js` downloads the packs, `process_sfx.js boss/` cuts them, and `build_library.js` fills the new `boss_*` slots.
- **Day and night** (outdoor maps, `MapAtmosphere`): a full day takes 15 minutes. Maps mostly start in daylight, sometimes at dawn or dusk, and sometimes at night. The sun warms near the horizon, a dim blue moon lights the night, and the sky, ambient light and fog darken with it. Night stays playable: ambient light keeps 45% of its daytime level. Leaving through a portal and coming back keeps the time of day.
- **Weather** (outdoor maps): rolled once per map from its family. Forest and City maps get rain (30%) or thunderstorms (15%) with lightning flashes and thunder. Snow maps get snow (45%) or blizzards (15%). Deserts get sandstorms (30%). Weather dims the sun, thickens the fog, falls around you and adds its sound to the map's ambience. The minimap hides it.
- **Ceilings** on indoor maps (Dungeon styles and the Frozen Crypt): every room and corridor is roofed at wall height. *Judgment call:* ceilings have no collision. A collider would bake into the navmesh as a roof island and catch the downward floor rays that drops and spawns use, and walls are taller than a jump.
- **Judgment calls to revisit:** day length (15 minutes), weather odds, night brightness, and the sound picks. The sounds were chosen by pack and file name and checked for level and length, not auditioned.
- Tests: `tests/v479` (62 checks: ceilings, day/night, weather, every BossFx piece frees itself, the boss sound slots), and `test_bosses` (Herald reach, Void Lash hits past her stop distance, channels, the summon cap).

---

## 2026-10-11 — v4.78: Projectile speed map mods, slower boss Ward recovery

- **New Figment mods:** "Monsters have 20-30% increased Projectile Speed" (Pool I, all monsters) and "Boss and Ascendants have 30-45% more Projectile Speed" (Pool II). They stack on bosses and Ascendants. They speed up ranged attacks and boss volleys (`Enemy.get_projectile_speed_multiplier`).
- **Pinnacle Ward recovery slowed:** bosses now regain 8% of max Ward per second after 8 s without being hit (it was 25% after 4 s).

---

## 2026-10-10 — v4.77: Feedback batch (stance swap, smoke, boss ward, Lenses, sand, Void Beam, bullets, ammo, Stamina)

- **Weapon swap with no second set:** tapping X with an empty second weapon set now swaps your main hand's stance page (if it has a page B) instead of swapping to bare hands (`Player._tap_weapon_swap`, `WeaponStance.has_page_b`).
- **Smoke:** smoke and dust particles fade out within 1-6 m of the camera (`SpellFx.fade_near_camera`, used by `SmokePuff` and every non-additive SpellFx material), and puffs and Inferno smoke are thinner.
- **Pinnacle bosses recover Ward:** after 4 s without being hit they regain 25% of their Ward per second (`Enemy.regen_ward_if_idle`). Their Ward pool was also sized before the 3x Pinnacle health boost, so it was a third of what `ward_percent` called for. It now uses the boosted health.
- **Lenses discount their own Slate:** a Slate's cost was worked out before it was on the board, so its own "cheap" Lenses never counted. They do now. Socketing a cheap Lens into a placed Slate refunds the Aether. Slate tooltips and the Fate Board list show the discounted cost (`Slate.lensed_aether_cost`).
- **Ataras's sand traps** now slow the player as well as hurting (they already slowed him). Traps and quicksand were hurting the player, but only a little and through Ward first, so they were easy to miss. Tested in `test_bosses`.
- **Herald of the Maw: Void Beam** (new, every phase). She channels a 5 s beam that starts aimed at you and turns after you at 20°/s. Each tick deals 0.3x her ability damage as Entropic. A standing Anchor pylon cuts the beam short, so pylons are cover. *Judgment call:* the request said portals, but the arena has no portals, so the pylons block it.
- **Bullets fly twice as fast** (`PlayerRangedAttack.BULLET_SPEED_MULTIPLIER`). Arrows and crossbow bolts are unchanged. Bullet lifetime is halved, so range stays the same.
- **Smarter ammo drops:** ammo only drops for guns you carry in either set or the offhand (no more random types when you carry no gun). It drops the type you're lowest on. The chance scales with need: 30% at empty, 15% at starting reserves, none at double the starting reserves (`Enemy.ammo_need`). **Bosses** (Figment and Pinnacle) drop an ammo pack 3-5 m from you, on the side away from them, every 20 s while you fight them, if you need ammo.
- **Stamina no longer rolls** on new items or crafting (`"no_roll"` in `ItemRoller.AFFIX_POOL`). Items that already have it keep it.
- Tests: `test_bosses` (sand traps/quicksand, Void Beam blocking, boss ammo), `test_lens` (own-Slate discount, socket refund).

---

## 2026-10-10 — v4.76: Three save slots, Level 90 Test Character (user request)

- **Save slots:** `SaveManager` keeps three saves (`user://save_slot<N>.json`, each with its own `.bak`). The last-used slot loads at boot. The old single save moves into Slot 1 on first launch. Continue and New Game open a slot picker (`SaveSlotPanel`) showing each slot's name, level, mode, progress (Depth or highest Tier cleared) and when it was last saved (`saved_at`, new). Continue plays or deletes a slot; New Game starts a new character, or a test character, in any slot. Overwriting or deleting a filled slot asks first.
- **Level 90 Test Character** (`EndgameTestCharacter`, New Game > Level 90 Test): level 90 with the levelling stage done, Rare-heavy item level 90 gear in every slot (a melee weapon in set 1, a conduit in set 2), Thunder Javelin, Flame Jets, Stormcall and Frost Armor at level 20, 50,000 Gold, 20 of every Orb and crafting stone, 200 Crystallized Aether, 8 Slates, a full set of Maw Fragments, and Figments at each band's start and end (T1, T7, T8, T14, T15, T21) in the stash. No Tier is marked cleared, so the Figment Tree and band progress start from zero.
- Tests can point `SaveManager.slot_prefix` elsewhere. `tests/v476` (22 checks) never touches real saves.

---

## 2026-10-10 — v4.75: Area Level scaling and the levelling stage (user design)

- **Area Level** (`AreaLevel`) is the one number a Figment's monsters, drops and XP follow. Player level never feeds monster stats; it only gates equipping gear and sets the XP gap, so a strong build can push content above its level.
  - Fragmented Reality levels through **Depths 1-23** (Area Level 1-67, 3 per Depth). The endgame is shared with the future Campaign (which should exit at 68): **Tier N = Area Level 68 + N**, so T1-21 = 69-89. Pinnacle arenas are **90** (`GameState.in_pinnacle`).
  - **Monster level = Area Level**, flattened across units (the user's choice): toughness differences come from archetype base stats and rarity. Outside an area, units keep their definition's own level.
  - **Exponential curves** from the new `tests/balance/probe_power_curve` (typical rolled gear per level, gear only): typical melee DPS grows about 20x from level 1 to 89 (18 to 363) and Life about 1.65x (248 to 409). Health compounds 1.037 per level (24.6x at 89), which keeps time-to-kill near 3 s for a standard monster in every band. Damage compounds 1.021 per level (6.2x), which keeps an on-level standard hit near 6-7% of typical Life after Armour (whose formula weakens against bigger hits). The old per-tier multipliers (+10% damage, +20% XP/Gold, +2 mob levels per tier) are gone. Figment mods, rarity and boss mods still stack on top.
  - **Drops:** item level = Area Level + rank bonus for gear, jewels, Lenses, chests and Shard corruption, so a T21 boss drops item level 94 (it was 26, which never reached the best bases or top affix tiers). Crystallized Aether: +1 per 4 Area Levels.
  - **The Figment boss** scales its health, melee, ranged attack and Gold on the same curves (its damage never scaled before).
  - **XP gap rule** (`AreaLevel.xp_multiplier`): the zone is 7 + 10% of your level. Monsters below you taper from 100% to 0% across the zone (at 50: nothing from 38 down). Monsters above give up to +20%, reached at the zone's edge (at 50: a level-62 monster). XP is credited at the player's level times that multiplier. Monster XP and Gold compound with level (1.165 and 1.02).
- **Levelling stage** (Fragmented Reality only; the Campaign skips it): Depth Figments (`FigmentItem.depth`, "Shallow <Style> Figment") roll no mods below Depth 8 and sometimes one Pool I mod after, and give no tree points. The Reality Engine's free run is the next uncleared Depth until the stage ends, then Tier 1. Drops stay within one Depth of the map and never past the deepest cleared + 1. Clearing Depth 23 ends the stage: Depth 23 can then drop Tier 1, and the "Out of the Shallows" milestone unlocks. Empowering a Depth Figment takes it one Depth deeper. Cards, the Reality Engine and the loading screen show Depth/Tier and Area Level.
- **Judgment calls to revisit:** the growth rates (from a gear-only probe; Fate Board, spells and crafting will push player power higher), XP growth 1.165 (kills per level rise about 10x from 1 to 89), Gold growth, 3 Area Levels per Depth, and Pinnacle bosses now at level 90 (they were level 10), so they are true endgame fights.
- Tests: `tests/v475` (39 checks). `test_enemy_rarity` now runs at Depth 1, and `test_roster_ammo` checks the new curves.

---

## 2026-10-10 — v4.74: Navmesh fix for every map, City follow-ups

- **Navmesh never built on some maps (all layouts):** when the navigation bake finished within a frame or two of the map loading, the NavigationServer never built the region, so path queries came back empty and enemies fell back to walking straight at you. It showed up on Badlands, Downtown and Residence in a run of back-to-back maps. A bake that lands that early now waits until the region is 3 physics frames old before it's assigned (`GeneratedMap._on_navigation_baked`). Switching the region to synchronous builds did not help.
- **Deep buildings punched through thin city blocks:** a scaled `Morecitybuilding0` is 16 m deep and reached through the block into the plaza behind, covering a pack spot. `StreetBuilder` keeps the walkable rectangles (squares and streets) and rejects any building whose footprint, minus its eaves, reaches one.
- `tests/v473` now runs its navmesh reachability and pack-spot checks (82 checks). It waits for the region to sync by physics frame count; process delta can be 0 headless, so time-based waits hung.
- City ambience still reuses existing loops: the raw library has no train, harbor or crowd recordings to cut new ones from.

---

## 2026-10-10 — v4.73: Steampunk City family (user request)

- **Five City styles** (`family = "city"`): Residence, Downtown, Trainyard and Harbor use the new `streets` layout; Park is an open field ringed with buildings. City kit extracted from the WC3 install (`doodads.json` family `city`: Lordaeron city buildings and rows, clock towers, cathedral, statues, fountains, market stalls, lamps, goblin shipyard, pipes, crates, piers) plus `cityscape` grounds.
- **Streets layout** (`StreetBuilder`): every graph cell is a junction (street-wide), a plaza, the start square or the boss courtyard; connections are streets. Every edge gets a wall set back 2.5 m and buildings lined up in front of it (building bounds include eaves, so walls right at the line hid the facades). Walls extend at inside corners and trim at block corners so the offset walls meet. Buildings overhang square corners, fall back to the narrowest model when a gap is short, and get their own collision. Lamps with amber lights, props, steam vents (`SteamVent`: smoke puff + steam hiss), rails and sleepers (Trainyard), a quay and one water ribbon on a side with neither the start nor the boss (Harbor). Packs stand at junctions, plazas and street midpoints; chests prefer dead ends.
- Perf (windowed, 65 enemies): Downtown 153 fps, Residence 99, Dunes 78 for comparison.
- The Figment Tree's Terrain sector gained a City fork (Smoke and Gaslight).
- **Follow-ups:** `tests/v473` sealing and per-style checks pass; the navmesh reachability and pack-spot-clearance checks are written but disabled (the navmesh query sees an empty map in the harness; one Downtown seed has a pack spot touching a collider). No new city ambience loops yet (reuses wind/factory/boiler/forest/river). Unused city models (walls, archways, gates, ammo dump, power generator) are extracted but not placed; the ammo dump and power generator looked Horde-made and were pulled from Trainyard.

---

## 2026-10-10 — v4.72: Mapping pass: tiers 1-21, mod pools, Figment Tree (user request)

- **Tiers and bands:** Figments run Tier 1-21 in three bands: Low (1-7), Mid (8-14), High (15-21). The card shows the band, Pack Size, Item Quantity and Item Rarity, and the Reality Engine marks Figments you haven't completed yet as "New".
- **Three mod pools** (user's choice over strength tiers): Low rolls Pool I only, Mid I-II, High I-III, with more mods in higher bands. Pool I is mild and pays mostly Pack Size: Movement Speed, Area, Cast Speed, Boss Life. Pool II: Attack Speed, Crit Chance and Damage, extra Projectiles, Boss Area, Boss Speed. Pool III pays Quantity/Rarity: Damage, damage conversion, Boss Damage. Boss mods hit the Figment boss and Ascendants. Monsters couldn't crit before; the crit mod gives them crits at x1.5 plus its bonus. Conversion is split off the hit and mitigated as its own type. Cast speed shortens boss telegraphs, but never below 60% (Combat pillar: tells stay readable).
- **Pack Size** is new: each pack gains that share of its size in copies of its own units.
- **Progression:** each style is worth three Figment Tree points, one for its first clear in each band (14 styles x 3 = 42). First pass was a point per tier; the user cut it to per band since clearing every style at every tier was too much. With 42 points against an 83-node tree (about 100 points to fill), the tree is about choosing a direction. Figments drop, and can be empowered, at most one tier above your highest clear. The old rule (points = completed tier, unsaved) is gone; completions and the tree now save.
- **Figment Tree** (`L`, also on the Tab menu): 83 nodes in six sectors: Terrain, Factions, Monsters, Rewards, Encounters, Figments. Click to allocate, right-click to refund (free), drag and wheel to pan and zoom. The left panel has the completion grid, band counts, the story milestones and a summary of active effects.
- **Story:** placeholder for now, at the user's request. Milestones exist (first clear, Mid, High, Tier 21, 8/20/32/all band clears) with placeholder text; the final encounter, once every band of every style is cleared, is to be designed.
- **Judgment calls to revisit:** every mod value and reward number, the mod counts per band, the drop cap (highest clear + 1), tree node values and costs, free refunds, and Ascendant packs not growing with Pack Size (their escorts are capped).

---

## 2026-10-10 — v4.72b: Weapons catch up with spells (user request; landed alongside the v4.72 mapping pass)

- **Quality:** the cap is now 25%. A new Significant corruption outcome, **Tempered Limit** (weapons and armour only), raises one item's cap by 15, to 40%. Tempering still works on corrupted items. The card shows the raised cap.
- **Weapons**, measured with `tests/balance/probe_dps`:
  - Melee motion values are all x1.45. Best bases now do about 216-225 DPS (one-handers) and 238-241 (two-handers).
  - Two-handers (the "heavy" swing family) reach 3.6 m and cover 85° either side. Every target after the first takes 90%, up to 8 targets.
  - Guns now do 195-218 DPS, Revolver 236, Bolt Action Rifle 250. The Machine Gun is trimmed to stay just under melee, as `test_v451` expects. Bows and crossbows do about 170-180.
- **Spells**, measured with the new `tests/balance/probe_spell_dps` (baseline character, unlimited Mana):
  - Before this change, level 20 Stormcall and Inferno did 1,300-1,450 single-target DPS to everything in their area, recastable every 0.3 s.
  - Damage growth per level is now 7% (was 9.5%): x3.6 at level 20 instead of x5.6.
  - Mana cost grows 4% per level (x1.76 at level 20).
  - Cast times: Stormcall, Inferno and Shatter 1.0 s; Entropic Decay and Reap 0.6 s.
  - Level 20 spells now land at about 110-400 DPS: Thunder Javelin 395 (single target), Flame Jets 339, Stormcall 217, Inferno 195. Gear (spell levels, conduit spell damage, Mana) still raises them. Re-check with endgame gear before tuning further.
- **Follow-up, same day:** after the mob patch made mapping harder, half the cut growth was restored and weapons got 30% more.
  - Spells grow 8.25% per level (x4.5 at level 20). Level 20: Thunder Javelin 492, Flame Jets 422, Stormcall 271, Inferno 244.
  - Every weapon type deals x1.3 more. Melee does about 283-313 DPS, guns 254-280, the hitscan guns about 300-325, and bows about 222-232.
- Tests: `test_caster_stances` makes its sample spells instant (it tests stances, not cast times). `test_v414` checks growth for 7% per level.

---

## 2026-10-10 — v4.71: Tempering, skill web layout, Spells screen, first-cast hitch (user requests)

- **Sands of Time:** Time Stop is now the wand's own stance (UniqueCatalog `conduit_stance_type`, read through `Weapon.get_conduit_stance_type()`), so the card shows *Stance: Time Stop* instead of Spell Library. The text-only mod line is gone, and saved copies drop it on load.
- **Orb of Tempering:** quality did nothing. On a weapon it now multiplies weapon damage, +1% per point (up to +20%), and the card shows a Quality line. Armour quality still does nothing.
- **Skill webs:**
  - The first-ring blocks go evenly round the whole circle, with Potency on top. Each twist sits in a gap between two blocks and either of them opens it, so the twists are spread round the web and sit on different branches.
  - Outer nodes sit next to what opens them, and each ring is spaced out.
  - A twist that builds on another twist hangs off twists only. If its parents are on opposite sides, it hangs off the first. Links no longer cross the web.
  - New element twists: Frost Javelin (Cold, Chill), Storm Lance (Lightning, Shock), Hellfire Call (Fire, Ignite), Pale Decay (Pale, Pallid), Withering Scythe (Entropic, Unraveling).
- **Spells screen:**
  - Drag a spell from the grid onto a Spell Page or Stance Page slot, or drag one slot onto another to swap them.
  - A spell's web page shows its icon, which can be dragged too. Clicking a slot there puts that spell in it, and clicking it again takes it out.
- **Tabs:** the Inventory tab now opens from the Character tab, and the reverse. The two are halves of one screen, so the Inventory tab used to think it was already open.
- **First-cast hitch:** once per session, `SpellWarmup` plays every spell's effect far below the level in front of a temporary camera while the loading screen is up. The worst first cast went from 291 ms (Inferno) to 18 ms (`tests/warmup/probe_first_cast`, windowed).

---

## 2026-10-10 — v4.70: Boss mechanics pass, hitscan guns, Shatter, Sands of Time (user requests)

- **Lord of the Elements** (the fight asks: can you read the elemental cycle and break it?):
  - **Orb targets** (`ElementOrb`, an `Enemy` that follows each orb's glow): only the orb of his current element can be hurt (a white ring spins around it). Damage fills an overload meter (3.5% of his max Life) instead of killing it. Overloading drops that element from the cycle for 20 s and the backlash stuns him for 2.5 s (plus 40 Composure). The last element left can't be overloaded. Orb hits don't touch his Life.
  - **Reactions** (`ElementReactions`): cold strikes leave chilled ground for 10 s (chills you while you stand on it). Cold landing on a Conflagration pool puts it out as a steam cloud for 7 s; while you stand in steam he won't cast aimed spells at you (blasts, pools, volleys). Lightning landing on chilled ground runs through every connected chilled patch. Fire on chilled ground shatters it into shards. Chains and shards that reach him deal 2% of his max Life, 25 Composure and a 1 s stun.
  - **Sigils:** the hidden 0.6x / 1.25x damage multipliers are gone. **Cataclysm** (phase 2+, now a 4 s CUSTOM cast) kills anywhere except inside the sigil of the element he'll use two casts after it. During the charge every sigil pulses without showing which one is safe. As it lands, the safe one flashes white.
  - **Phase 3:** after the Cataclysm opener he comes down onto the crescent's middle (`PinnacleArena.lord_landing_spot()`), the orbs circle his weapon arm, and he walks and fights in melee. His ranged spells and bolt stop. Each element has a parryable combo that follows the cycle: Fire (three quick blows that Ignite), Cold (1.6 s windup, one blow that Freezes), Lightning (a feint, then a late strike that Shocks). A parried blow costs him 15 Composure on top of the parry's own.
- **Herald of the Maw:**
  - A Shadow Lunge into a pylon now also drains 60 Composure and opens a Riposte window.
  - A Riposte or a heavy Explosive hit (1.5% of her max Life) knocks her back 3.5 m. If there's no floor behind her she clings to the lip instead (`MawArena.cling()`): stunned for 4 s, taking 50% more damage, then the Maw drags at her (6% of her max Life) before she climbs back.
  - Saved pylons now also soften phase 3: each delays the Maw's first bite by 5 s and weakens Unmaking by 12%.
  - **Feed the Maw** (phase 3): she steps to the Maw's lip and channels for 3.5 s. Unbroken, two marked outer plates fall at once and the next bite comes within 12 s. Taking 4% of her max Life breaks it: the bite is off and she's staggered.
  - Still needs a new model and ids before release (both are Blizzard's Xalatath).
- **Ataras:**
  - **Echoes:** after Sandstorm Cuts a sand afterimage of him stays where he stood, then replays the cuts from that spot 3 s later.
  - Ticking Time traps now slow him and drain 9 Composure per half second while he stands in one.
  - Shifting Sands: 6 s into the quicksand, the safe wedge moves once (2.5 s warning).
  - The Sandstorm Cuts thrust can be parried; a parry staggers him (50 Composure, 2 s stun).
- **Boss music:** the Herald and Ataras fights loop their own tracks (`assets/music/boss/`, `Pinnacle.BOSSES[...]["music"]`).
- **Pinnacle rewards:** no more guaranteed Unique / Mythic. Boss-exclusive uniques drop at their own `boss_chance` per kill; world uniques come from the normal Boss loot rolls.
- **Sands of Time** (Mythic wand, Ataras only, 2%): its stance is **Time Stop** (`TimeStop`): every enemy and enemy shot freezes for 4 s (2 s while a Pinnacle boss is alive), 60 s cooldown. 1-100% increased Cast Speed, 200-260% increased Spell Damage, +30-35% Esoteric Resistance, 10% increased Life.
- **Shatter** (new Cold-tagged spell, ground-targeted, 22 Mana): breaks every ailment on enemies in the area. Each becomes a hit in its own element worth the spell's damage times its weight: Freeze 3x, Electrocute 2x, Unraveling / Pallid / Aetherburn 1.5x, Ignite 1.2x, Chill / Shock / Bleed 1x, Scorch 0.4x per stack. No ailments, no damage. Web twists: Resonance, Splinter.
- **Guns:**
  - **Revolver and Bolt Action Rifle are hitscan:** the shot lands on the frame it fires, straight down the crosshair, with a tracer from the muzzle (120 m). Additional projectiles never apply to them. They hit hardest of the guns: about 175 / 185 unaimed DPS (per shot +76%).
  - Every other gun raised to 130-145 DPS (was 95-116); bows unchanged.
  - Small damage values show a decimal on cards and the character sheet, so a low-level SMG reads 0.5 to 1.3 instead of 0 to 1.
- **Fate Board:** each Slate is its own seeded nebula (domain-warped cloud, two-tone, bright core, wisps at the rim) on a dim star field; the grid lines are drawn by the shader. The view stays where you left it unless the board was closed for 2 minutes.
- **Tab / screen switching keeps the cursor** where it was instead of re-centring it.
- **Spears:** not reproduced. Plain attacks, held thrusts and the stance lunge all hit in an empty arena and on a real dungeon map, against every unit type. (Golems looked immune at first, but their Ward was absorbing the hits.) Waiting on details.
- Tests: `test_bosses` (Lord orbs, reactions, Cataclysm, descent and combos; Herald pylon riposte, cling, Feed the Maw), `test_ataras` (traps on him, wedge shift, parried thrust, echoes), `test_spells` (Shatter), `test_ranged_stances` (hitscan), `test_uniques` (Sands of Time), `test_wiki` (boss_chance). The Ataras "safe wedge is safe" check was flaky: when the random safe wedge was the one Ataras stands in, his ordinary melee hit the test player. The test now turns his melee off.

---

## 2026-10-09 — v4.69: Ataras, currency rarity, Dump to Stash (user requests)

- **Ataras, the third Pinnacle boss** (`entities/enemies/ataras/`, from `assets/models/enemies/pinnacle/Ataras/ataras.txt`). A jackal-headed lord of the sands; the model is Anubithas / Anubis by Mr Ogre man and vindorei (Hive Workshop, credited). He's offered at the Reality Engine like the other two.
  - **Arena** (`SandArena`): a round sand floor ringed by rock spires, lit warm.
  - **Slash:** his ordinary melee attack.
  - **Sandstorm Cuts:** two fast slashes around him, then a thrust down a line.
  - **Sand Globes:** three floating globes that can be killed. Each fires a weak sand bolt at you every 2 seconds, up to 5 at once.
  - **Shifting Sands** (his 50% phase opener): the floor splits into three wedges. Two turn to quicksand after a 3-second warning: 4% of max Life per half second (Kinetic), and slows. Only the third is safe. After 14 seconds the sand settles.
  - **Ticking Time** (only once the sand has settled): for 4 seconds the ground you cross is marked, then every mark becomes a permanent sand trap (2.5% of max Life per half second).
  - Pinnacle bosses can now set their own phase thresholds (`PinnacleBoss.phase_thresholds()`). BossBrain has a CUSTOM kind (`Enemy.cast_custom()`) and lets a boss hold an ability back (`Enemy.can_use_ability()`).
- **Currency rarity** (`Constants.CURRENCY_DROP_WEIGHTS`), tiered:
  - **Common:** Quickening, Grafting, Tempering, Opening.
  - **Uncommon:** Elevation, Forging, Reckoning, Recasting, Absolution.
  - **Rare:** Ascendant, Severance (the Annulment equivalent, 8 out of ~900), Anchoring.
  - Every rarity upgrade (Quickening, Elevation, Forging) now drops well above Severance, which used to outdrop Elevation.
  - Brands and Edicts were 12 each over 25 kinds, nearly half the Orbs' total weight. They're now 2 to 5 each, about a seventh of drops.
- **Dump to Stash:** a button above the carried inventory in the stash sends everything to the tab its category has an affinity for. Favored items and things with no affinity stay.
- Tools: `tests/ui_capture/capture_pinnacle` screenshots a Pinnacle arena, optionally past phase 2. `capture_map` gains a `minion` view.
- Tests:
  - `tests/ataras`: the arena, wedges (safe vs quicksand), Ticking Time gating and traps, globes shoot and die, Sandstorm Cuts.
  - `test_v460`: Dump to Stash.
  - `test_real_pools`: rarity upgrades outdrop Severance.

---

## 2026-10-09 — v4.68: Reap, Wraith and Minions (user request)

- **Reap** (Aetheric, Area, no cooldown, 18 Mana): a spectral scythe sweeps a 110° cone in front of you for heavy damage, with a pale arc showing the sweep. Web twists:
  - *Harvest:* 1% of max Life per enemy hit.
  - *Wide Arc:* 180°, 25% less damage.
  - *Second Swing:* sweeps back for 50%.
- **Wraith** (Aetheric, Minion, Duration): spends all of your Ward to summon a hooded shade.
  - It flies at the nearest enemy within reach, passing through walls, and strikes with Aetheric damage.
  - Each 7 Ward drunk adds 5% more damage. It lasts 20 seconds and can't be hurt.
  - While it lives you can't recover Ward. `WardComponent.recovery_locks` holds this alongside The Pale Eye's block, so the two don't fight.
  - Casting again replaces it.
  - Web twists: *Bound Soul* (+50% duration), *Ward Feast* (every 4 Ward), *Spectral Host* (two wraiths split the Ward).
- **Minion modifiers:**
  - On gear: increased Minion damage (conduits, amulets, rings), Minion Attack Speed (gloves, amulets) and Minion Duration (body armour, amulets).
  - On Jewels: Minion damage.
  - On Spell Slates: *Spirit Binding* (Minion damage).
  - A new **Minion Brand** steers Orbs toward them. It drops like the other Brands and sits in the currency tab.
  - The new **Minion** tag shows on spell cards.
- **Baseline regeneration:** every character regenerates 0.5% of maximum Life and Mana per second, on top of gear (`Player.BASE_REGEN_PERCENT`).
- Icons for Reap and Wraith. Comet's icon turns into the molten meteor when Molten Core is taken.
- Tests: `tests/minions`:
  - Reap hits ahead and not behind.
  - Wraith drinks the Ward, locks recovery and strikes. More Ward and Minion damage both mean harder hits.
  - Recovery returns when it's gone, and Spectral Host summons two.
  - The modifiers and Brand exist.
  - Every new twist casts in `tests/skill_web`.

---

## 2026-10-09 — v4.67: Skill webs (user request)

- **Every spell has its own skill web** (`SkillWeb`, the Spells screen's web panel, design in `documents/Skill_Webs_Design.md`).
  - **Points.** Each spell level above 1 gives a point for that spell only, up to 19 at level 20. Gear's +levels don't add points, so a respec never depends on gear.
  - **Spending.** Left-click spends a point, right-click takes one back unless an outer node depends on it. Hover a node to see what it does. The inner ring is open; outer nodes need a point in a node they link from. Some twists exclude each other.
  - **Saving.** Webs are saved per spell (`GameState.skill_webs`). If a spell's level ever drops, its web is trimmed from the outside in.
- **Building blocks**, picked by the spell's tags, two or three tiers deep:
  - Potency (more damage), Efficiency and Thrift (less Mana), Swiftness (cooldown recovery and cast speed)
  - Reach (area), Velocity (projectile speed), Endurance (duration)
  - Precision (crit), Affliction (ailment chance), Legion (limit)
  They feed straight into the spell's numbers (`Ability.web_value()`), so cards and casts agree.
- **Twists** (`Ability.has_twist()`), at least one for every spell:
  - **Comet:** Molten Core (Fire, Ignites, bonus vs Ignited), Meteor Shower (3 smaller comets), Heavy Mass (+60%, slower fall).
  - **Spark:** Static Swarm (+1 spark per point); Overcharge (faster, harder, shorter) or Stalking Spark (slower, twice as long).
  - **Ice Pulse:** Shard Volley (5 icicles), Splinters (+1 each), Frozen Nova (full ring), Second Pulse, Deep Freeze (Freezes Chilled enemies).
  - **Thunder Javelin:** Javelin Volley. **Cinder Lance:** Twin Lances.
  - **Inferno:** Firestorm (3 columns), Conflagration (always Ignites). **Flame Wall:** Frost Wall. **Flame Jets:** Walking Fire (no slow), Blue Flame (+40%, double drain).
  - **Winter's Eye:** Twin Eyes. **Stormcall:** Thunderhead (two more strikes).
  - **Static Discharge:** Grounded (half area, double damage, Shocks) or Chain Lightning (arcs jump 3 times).
  - **Thunder Sweep:** Focused Sweep (double bolts, front half), Echo. **Entropic Decay:** Lingering Rot.
  - **Black Hole:** Event Horizon (collapses in a blast). **Tornado:** Firestorm (Fire, Ignites), Twin Funnels. **Caltrops:** Barbed (Bleed).
  - **Frost Armor:** Rime (always Chills), Shatter (bursts as it ends). **Booming Blade:** Arc Blade.
  - **Blink:** Long Step, Purging Step. **Battle Cry:** Rallying Cry. **Intimidating Shout:** Echoing Shout. **Seismic Cry:** Aftershock. **Purge:** Second Wind.
  - More twists per spell are in the design doc.
- **Meteor removed:** Comet's Molten Core replaces it. Saves with Meteor get Comet in its slot at Meteor's level if that was higher (`SaveManager._migrate_meteor()`).
- The spell card on the web page shows the spell as its web makes it (Molten Core's Comet reads Fire and Ignite).
- Spark's speed and lifetime now follow projectile speed and duration modifiers. Comet's fall time is per cast (`CometImpact.fall_duration`).
- Tests: `tests/skill_web`, 281 checks: every spell has a web with valid links, points and rules, building blocks change the numbers, Static Swarm, Shard Volley, Molten Core and Meteor Shower behave, every twist casts cleanly, webs save and restore, Meteor saves migrate.

---

## 2026-10-09 — v4.66: Forest tilesets with rivers and streams, layered ambience, city plan (user requests)

- **Forest family, four styles** (open layouts, `data/tilesets/styles/forest_*.tres`):
  - **River Valley:** a river and a stream through summer pines and Ashenvale trees. Ambience is a quiet river with birdsong over it.
  - **Aspen Grove:** dense autumn pines on fallen-leaf ground, with a stream.
  - **Plains:** open grassland, sparse trees, a stream.
  - **Hills:** big rolling mounds, rocks, trees, a stream.
  Forest maps get a tree line just inside the boundary ridges (`TerrainBuilder.build_tree_line()`). Doodads are extracted from the WC3 install: `forest` and `forest_fall` families in `tools/mdx_pipeline/doodads.json`. The extractor now skips models with no geometry instead of stopping.
- **Rivers and streams** (`WaterBuilder`, `MapTileset.rivers`/`streams`) on open layouts:
  - Each channel runs edge to edge along a boundary between cells and meanders, so pack spots at cell centres stay dry.
  - Rivers are wide and deep. Invisible bank walls on collision layer 2 stop characters but not projectiles or sight lines. There's one shallow ford per cell column (left clear of reeds), so every cell stays reachable.
  - Streams are narrow and shallow. Wading (streams and fords) slows players and enemies to 70%.
  - Water is a flowing shader ribbon (`shaders/river_water.gdshader`) with reeds, cattails and lilypads on the banks.
  - Routes are planned before the terrain, so mounds keep out of the water. Enemy spawns are moved out of it, and loose doodads and chests avoid it.
  - Gameplay rays (sight, aiming, ground probes, pickups) now only hit collision layer 1, so the bank walls never block a shot, a sight line or a floor check.
- **Lordaeron trees were tiny:** the models sit 2.1 m below their origin and stand 2.8 m tall, so only a 0.6 m tip poked out of the ground. `LordaeronTreeTall*` wrapper scenes (inheriting the generated ones, so rebuilds keep them) scale them 2.5x and lift them onto the ground.
- **Layered ambience:** a style's `ambience_id` can layer loops with dB offsets, e.g. `river:-9,forest:2`. `AudioManager` fades each layer in and out.
- **Bow sound:** arrows no longer play the bullet ricochet on walls (v4.65), and the bow's own fire slot stays empty until there's a real bow recording.
- **Steampunk city plan:** `documents/Steampunk_City_Tileset_Plan.md`, five styles (Trainyard, Park, Residence, Downtown, Harbor), a new `streets` layout, the asset list from the WC3 install, and a build order.
- Tools: `tests/ui_capture/capture_map` gains `water`, `aerial` and `treetest` views (the top view is beyond doodads' 100 m draw distance). `tests/perf/probe_doodads` counts what a map places.

---

## 2026-10-09 — v4.65: Enemy pathfinding, animation fixes, new game flow, character sheet, quality fixes (user requests)

- **Enemies path around things.** Each generated map bakes a navigation mesh from its static colliders (floors, walls, terrain, doodad trunks) on a worker thread at load (`GeneratedMap._bake_navigation()`). Enemies follow paths on it (`Enemy._nav_direction()`, repath every ~0.5 s or when the goal moves), fall back to heading straight at you without a mesh or across a gap, and a stuck check (trying to move, hardly moving) repaths and sidesteps. Melee enemies spread around you instead of queuing on one spot; shooters without a clear shot keep closing in around the wall instead of standing at range, and **ranged enemies no longer fire without line of sight** (`Enemy.can_see_player()`). Retreating kiters retreat along the mesh.
- **Enemy animations.** Attacks jump straight to the Attack state: the old 0.1 s trigger only fired from Idle/Walk/Run, so a swing begun mid hit-reaction landed with no animation. A one-shot state that outstays its clip (a set whose Attack falls back to a looping clip) is sent back to Idle, and the attack lock ends with the clip: this was the "mob stands still and keeps hitting you" bug. Walk/run cycles played at 0.45-0.7x for most units because speeds measured from MDX data run high; measured speeds are scaled by 0.7 and playback never drops under 0.8x (`tests/perf/probe_anim_rates` prints each unit's rate). BossBrain abilities may now start during an attack's follow-through (`Enemy.is_mid_attack()`), or Ascendants that swing back to back never cast.
- **New game:** type a name (letters and spaces only, 2-20), pick a starter weapon (Sword, Great Sword, Short Bow, Staff), then the mode: Fragmented Reality (the mapping game) or Campaign (shown, locked). `NewGamePanel`; `GameState.player_name`/`game_mode` are saved.
- **Character sheet = the left half of the inventory screen.** C shows it alone, B the paper doll and grid alone, both together side by side; each key toggles its half. The old separate character screen is a stand-in so the Tab menu still has a Character tab. **Inventory and character sheet pause the game again.** The sheet gains a Record section: deaths, monsters slain and each Pinnacle boss's clears (`GameState.deaths`/`kills`/`pinnacle_clears`, saved).
- **Champion elemental banners:** Rimebound, Stormbound and Emberbound Banner auras make nearby enemies' hits add 20% of their damage as Cold, Lightning or Fire (`EnemyAffix.added_damage_percent`/`added_damage_type`); their ring takes the element's colour.
- **Blink Strike** leaves a puff of smoke where the Ascendant vanishes and where it appears (`SmokePuff`).
- **Stances:** charge times about a third shorter (e.g. Greatsword 1.0 -> 0.65 s, Rapier 0.6 -> 0.4 s). While charging, the ground shows where it will land, growing with the charge: a lunge's path and the spot you end up, a slam's circle, a blast's cone, a shockwave's strip (`StancePreview`).
- **HUD:** the debug log moved to the top left; the enemy counter sits under the minimap.
- **Lights popping out when you look away:** the Compatibility renderer draws 32 lights per view and 8 per object by default; dungeons have a light per room and corridor, and the ones dropped changed as the camera turned. Limits raised to 256/16, and far room lights fade out with distance.
- **Bow:** held to the right of the crosshair in the left hand, drawn with the right; the string hand sits on the string (it used to float 13 cm to the side, which turned the nocked arrow sideways) and draws back while aiming; smaller release flick. Arrows hitting walls thunk instead of playing the bullet ricochet; spells and enemy bolts make no wall sound.
- **Crafting/items:** Orb of Opening always gives at least one socket. Clicking empty space (grid or background) puts a picked-up Orb or held Jewel back. Currency, fragments and other touch pickups (and gold) are collected from 1 m further away.
- **Max Life no longer heals when it rises:** gear (e.g. % Life) only raises the cap, so equipping and unequipping a Life item no longer refills you; each scene still starts at full Life.
- Tests: new `tests/navigation` (map bakes a mesh, an enemy in another room reaches you around the walls); updated stance timings, Opening's range, inventory pausing, Archon life maths (Life lines add up).

---

## 2026-10-09 — v4.64: First sound pass (user-supplied recordings)

- **Sound pipeline** (`tools/sfx_pipeline/`): `process_sfx.js` cuts the raw recordings in `assets/sound/` (1.1 GB of 96 kHz/24-bit WAVs, git-ignored, hidden from Godot by `.gdignore`) into 123 game-ready Ogg files in `assets/sfx/` (12 MB). One-shots are split on silence (or at listed times for the AK take, whose plate rings confused the detector), lead-in under -30 dB trimmed so they play on time, faded, mono for 3D, peak normalised. Ambience beds are 60-90 s windows, matched to -24 LUFS (quiet recordings capped at +12 dB to keep hiss down) with the end crossfaded into the start so they loop seamlessly. `build_library.js` writes `sound_library.tres` from the output.
- **What plays:** pistol/revolver/rifle/automatic/shotgun fire (pistol and shotgun are the revolver and rifle re-pitched), reloads (magazine inserts), dry-fire click, bullet impacts (flesh, ricochet, wood), melee flesh hits plus a bone crunch on crits, shield blocks, enemy deaths (body falls), loot hitting the ground and pickup, crafting, every button click, Comet Impact, Volatile blasts and boss/Ascendant ground strikes (a low boom).
- **Ambience per map style** (`MapTileset.ambience_id`, `Ambience`): wind gusts on desert, tundra and glacier maps, calm wind in Frostwood, an eerie tunnel drone in the Cellblock, Undercroft and Frozen Crypt, boiler room in the Mine, steam machinery in the Foundry Pit. `AudioManager.play_ambience()` crossfades and stops when the map unloads.
- **Main menu:** recorded rain replaces the synthesized rain, and recorded thunder claps (cut from a storm recording) replace the synthesized rumble, each still with its lightning flash. `ProceduralRain`/`ProceduralThunder` removed.
- **AudioManager:** pool of 16, the same sound won't restart within 40 ms (a spell hitting a pack plays once, not stacked), buttons click automatically. The hit sound moved out of `Enemy.take_damage()`, where it played on every damage over time tick and doubled up with bullet impacts, into the melee and hitscan hit paths.
- Not used yet: forest and river ambiences (no map fits them), steam bursts, blade scrapes beyond the equip slot, gear-turning loops. Still silent: melee swings, bows, crossbows, footsteps, player hurt and death, enemy voices, spell casts.
- Tests: `tests/audio/test_audio.gd` (slots filled, every stream loads, loops loop, style ambience ids exist, ambience starts and fades, repeat guard).

---

## 2026-10-09 — v4.63: Ascendant spells (user request)

- **Ascendants cast their own suite of spells** between their ordinary attacks, telegraphed on the ground like boss abilities:
  - **Synod Vindicator** (Aetheric): *Judgement* (three strikes on and around you, Aetherburn), *Consecrate* (slam around itself when you're close), *Vindicate* (charge).
  - **Legion Dreadknight** (Entropic): *Dread Grasp* (pulls you in, then slams; Unraveling), *Blight Pool* (rot pool under you for 5 s; Unraveling), *Death March* (charge).
  - **Veilborne Cantor** (Pale): *Pale Litany* (fan of five bolts), *Hollow Choir* (burst where you stand; Pallid), *Call the Veil* (summons two Mindbenders, 20 s cooldown).
- Built on the boss `BossBrain` with no phases (`AscendantSpells`, attached by `EnemyRarityComponent._late_setup()`, so Archon twins get them too). New `BossBrain` options: `global_gap`/`opening_gap` (Ascendants wait 3.5 s between spells, 2 s before the first) and `require_sight`: they only cast while in combat with a clear line to you, so nothing lands through walls from an Ascendant you haven't met. Damage is the Ascendant's own hit × 0.8-1.4, so its rarity and affixes (Empowered, Archon) scale it.
- Monsters wiki page lists each Ascendant's spells.
- Tests: `test_enemy_rarity` gains `_test_ascendant_spells` (spellbook per unit, escorts have none, casts when in combat and in sight); `test_wiki` checks the spells are listed. Fixed two unescaped `%` in old test messages.

---

## 2026-10-09 — v4.62: Crafting review: Brands steer removals, Orb previews on item cards, Life/Critical Brands (user request)

- **Brands now narrow what an Orb takes away, not just what it adds.** Tag and positional Brands restrict which existing modifier Severance removes, which ones Absolution strips, which one Recasting replaces (the replacement must match too) and which one Anchoring locks. Fire Brand + Severance removes a Fire modifier; Fire + Suffix narrows to Fire suffixes. If nothing matches, the craft fails with nothing spent. Before, tag Brands were ignored by removals and only filtered Recasting's *added* modifier. A Brand used this way is consumed like any other (Preservation still keeps it).
- **Item cards show what the picked-up Orb would do.** Hovering an item or Slate with an Orb in hand marks each modifier `[Remove 33%]`, `[Replace 50%]`, `[Anchor 25%]` or `[Reroll]`, dims the safe ones `[Safe]`, then names the Orb, the Brands it'll use, and the modifiers it can add with their odds (or why it can't be used). The card refreshes after each craft. (`CraftPreview.affected`, `ItemCard.craft_preview_for`, `InventoryGridView.craft_preview`.)
- **Most Jewel and Lens modifiers had no tags, so no Brand could reach them** (ailments, crit, life: roughly half the pool). `GearModifierPool` now derives tags: ailment lines take their ailment's damage types (Ignite -> Fire, Bleed -> Kinetic/Piercing/Explosive, ...), and life, critical, resistance (incl. all elemental resistance, which was missing it), armour and mana lines get theirs. New **Life Brand** and **Critical Brand** (drop like the other Brands; currency tab and icons included).
- **Modifiers rolled by drops or loaded from a save have no ModifierDef**, so their tags are found from the matching pool def (`CraftingResolver.affix_tags()`).
- **Lens control:** Orb of Reckoning on a Lens also rerolls its radius modifier's value (e.g. "23% stronger" -> 20-40%). Note: the v0.4.0 release still has the v4.60 bug where every Orb on a Lens failed with "No modifier fits", likely what a friend's Lens crafting ran into.
- **Bugs:** Reckoning left fractional values on whole-number modifiers (flat weapon damage, other levelled-tier lines); it now rounds them like a fresh roll. An active Brand that was stashed or used up elsewhere stayed "active" and steered the preview; it now drops out.
- Error and currency texts explain the new rules (Brand, Severance, Absolution, Recasting, Anchoring, Reckoning descriptions; "nothing to remove" names Brands as a cause).
- Tests: `tests/crafting/test_crafting.gd` gains `_test_removal_brands` (Severance/Recasting/Absolution/Anchoring under Brands, combined Brands, no-match failure at no cost, preview marks, stale Brands); `test_real_pools.gd` gains `_test_real_brand_control` (derived tags, Brand Severance on real drops, Lens steering and radius reroll, Reckoning rounding) and a card check in the Hub test. `tests/ui_capture` gained a `craft_preview` mode.

---

## 2026-10-09 — v4.61: Hub mote textures, inventory layout, Slate outlines (user reports)

- **Hub motes drew as big hard squares** (user screenshot, not reproduced here): the particles kept their colour and billboarding but lost their soft round texture, a `GradientTexture2D` that fills itself in through a deferred update. Particle sprites now come from `GlowTexture.radial()`, which bakes the falloff into an `ImageTexture` up front (cached), used by the Hub motes and flakes, Tornado and the spell particle material.
- **Inventory overflowed the screen**: the fixed-height status block added in v4.60 sat between the title and the paper doll, pushing the grid and the Close button off the bottom. Status and hint now sit under the grid (still fixed height, so nothing moves while crafting), the Close button is gone (Esc, B or Tab), and the layout starts below the Tab strip.
- **Show Slate outlines did nothing**: they were drawn in the grid's own `_draw()`, which the Slate-fill background child covers. They're on their own layer above it now, thin and faint, with golden-ratio hue steps so neighbours differ.

---

## 2026-10-09 — v4.60: Stash affinities and search, PoE-style currency tab, Figment tab, Spells screen, Tab menu, minimap and compass, item comparison, treasure chests (user batch)

- **Stash.** Tabs have affinities (`Stash.affinities`, category -> tab): anything sent to the stash goes to its category's tab first, then the open tab, then the first that takes it. Currency, Slates, Uniques and Figments start pointed at their own tabs; right-click any tab to set what it collects (a ◆ marks a tab collecting something other than its own kind). New **Figment tab** (`GridInventory.Accepts.FIGMENT`); old saves gain it and default affinities on load. **Search** across names and modifiers fades misses in both grids and every tab view and counts hits on each tab. The right side is one fixed-size page under wrapping tabs, so switching tabs no longer resizes the screen.
- **Currency tab** (`CurrencyTabView`) is laid out like Path of Exile's: a fixed slot per currency in groups (Orbs, stones/Aether, Maw Fragments, damage and defence Brands, Edicts, other Brands), totals like `4999`, `50K`, `40.5K`, empty slots faded. Storage is still the CURRENCY grid (now 30x30, ~90k per tab). Click takes a stack, Shift-click as much as fits; drop currency anywhere on it to store.
- **Reality Engine** lists stashed Figments too, marked "- Stash", and takes the one you enter out of the stash.
- **Trash / Favored** (`Item.mark`, saved): hover an item in any grid and press Z / V. Trash shows a red cross and sells automatically when the Gear Shop opens (a notice says how many and for how much); Favored shows a gold star and is left off the sell list.
- **Item comparison** (`ItemCompare`): hovering unequipped gear in the inventory, stash or shop shows the worn item(s) beside its card, and the card lists what equipping it changes (core numbers like Average Hit/DPS/Armour plus every modifier, gains green, losses red). The look-at loot card gets the change list.
- **Ctrl+C** over anything with a card (items, Slates, spells, currency, placed Slates) copies the card as plain text (`ItemText`) with `--------` between sections.
- **Spells screen (K, was N)**: owned spells as an icon grid. Left-click opens the spell's page (level up, card, and the space for its skill web, `SkillWebView`, a placeholder until the web is designed). Right-click pops up a small Spell Page / Stance Page diagram; the next click puts the spell there (it leaves any other slot on that page). Dots on each icon show which pages it's on.
- **Tab menu**: Tab opens the last main screen used (Inventory first) and cycles Inventory -> Character -> Spells -> Fate Board -> Map (Shift+Tab backwards); a tab strip across the top while any is open switches with a click. Read in `PauseMenu._input` because GUI focus eats Tab otherwise.
- **Minimap** (top right): an orthographic camera straight down over the player, north up, rendered into a SubViewport at 15 Hz with no fog; it sits 7m above the player's feet so roofs and overhangs never cover it. Enemies (bosses larger, orange), portals and unopened chests are marked; the player is an arrow. **Compass** strip at top centre (N = -Z, matching the minimap and Map screen). The boss bar moved down under it. The **Map screen** shows N/E/S/W, a rose and the player's arrow.
- **Treasure chests**: 2-3 per Figment in rooms other than the start and the Vault, in a free corner (rooms) or off-centre (open layouts), reserved with RoomDresser. E opens one: gold plus ~3 drop rolls (40% currency, then Jewel/Slate/Figment, else gear) scaled by Item Quantity and Rarity. Seeded with the map, and opened ones stay open across a portal trip (`chests_opened` in the map state). Numbers are placeholders.
- **Fate Board**: a Slate other Slates reach the centre through can't be removed (`FateBoard.removal_breaks_chain`; a Slate already cut off in an old save doesn't block anything). **Lenses socket straight onto placed Slates**: they're listed under the palette; click one, then the Slate (no way to take a board-socketed Lens out yet, as asked). A Slate holding a Lens is now saved in full, not by path. **Show Slate outlines** toggle draws each placed Slate's border in its own colour.
- **Slate cards** show each attribute line's chain-boosted value in brackets: `+6.0 Strength (+6.4 Strength)`, using the Slate's real chain and Lenses on the board, or its own tiles as a lone chain when unplaced (with a note saying so).
- **Blink** follows your aim up and down (looking down while grounded still blinks flat), sweeps the player's capsule so it stops at walls, floors and ceilings, and mantles onto a wall whose top is within 3m.
- **Coming back through a portal** you face away from it.
- **New Game asks first** when a save exists.
- **Inventory no longer jumps while crafting**: the status line has a fixed 5-line height.
- **Fist weapons are two-handed** (`Weapon.FIST_TYPES`: Gauntlet, Pressure Fist, Spell Gauntlet), since they arm both hands. There's no base literally called "Power Gauntlet"; these are the three fist types.
- **Can't craft on Lenses (bug):** Orbs on a Lens failed with "No modifier fits": `JewelModifierPool` limited its defs to item type `jewel`, and a Lens reports `lens`.
- **Wiki: Lenses tab** (sizes and drop shares, every radius modifier with its range, every jewel modifier with each tier's range).
- **Wiki lag:** opening the Modifiers page took ~1.75s: `ItemRoller`'s base cache and `ImplicitPool` each loaded all ~1000 base `.tres` on the main thread (nothing kept them loaded, so the second pass loaded them again). `BasePreloader` (added by GameState at boot) threaded-loads every base and holds them, ~0.5s in the background; the page now opens in ~0.15s, and the first drop roll or Shard of Tharsis no longer hitches. `WikiCatalog` reuses one CraftingResolver (16ms each, once per base type in "By modifier").
- Tests: `tests/v460` (72 checks) covers affinities, migration, currency tab counts and withdrawal, marks and auto-sell, removal rule, board Lens sockets, bracket values, fists, Lens/Jewel crafting, compass/facing maths, chests (spawn, loot, floor, saved state), the Spells screen's assign/page, Tab cycling, comparison, search and copy. `tests/ui_capture` gained `stash`, `stash_currency`, `spell_assign`, `spell_web` and `compare` modes.

---

## 2026-10-09 — v4.59: Ailments need matching damage, Status Effects and Monsters wiki pages, Lens mods on Slate cards, Archon (user reports)

- **Ailments only from matching damage.** A Kinetic Tornado could Unravel: gear "+% chance to cause X" rolled every ailment on every hit, whatever its damage. `StatusEffectComponent.AILMENT_DAMAGE_TYPES` now ties each to its damage (Ignite Fire, Chill Cold, Shock and Electrocute Lightning, Unraveling Entropic, Aetherburn Aetheric, Pallid Pale, Bleed any physical), and `roll_gear_ailments()` takes the hit's damage type from every caller (melee, ranged, projectiles, spells). A spell's own listed statuses are unchanged (they all already match their damage; the Pallid conduit page still grants Pallid by design).
- **Wiki: Status Effects page.** Every status effect with what it does, ailments first with the damage that causes them from gear. Numbers come straight from `StatusEffectComponent`'s constants.
- **Wiki: Monsters page.** The four rarity tiers (per-pack odds, Life and damage multipliers, what the tier means) and every affix each can roll, with auras and drop bonuses marked.
- **Lens modifiers on Slates:** a Slate's card showed each socketed Lens's radius line but not its rolled modifiers, which do count on the Slate. They're listed under the Lens now (with tiers under Alt).
- **Archon** (new Ascendant affix, user design): the Ascendant comes as two of the same unit that split its Life (−50% each) and each deal 65% of its damage. The split is the affix's own stat lines; `GeneratedMap._spawn_pack()` adds the twin with the same affixes.
- **Ward on hit / The Unpaid Wall "not working":** not a bug. The save has **The Pale Eye** equipped, whose "You cannot recover Ward" blocks every Ward gain (`WardComponent.recovery_blocked`): on hit, on block, on kill and natural recharge. Both work without it. Asked the user whether "recover" should mean only natural recharge.
- Tests: `tests/combat_pass` checks a Kinetic hit can't Unravel from gear and an Entropic one can; `tests/wiki` checks both new pages list everything; `tests/lens` checks the Slate card; `tests/enemy_rarity` checks Archon spawns a half-Life pair.

---

## 2026-10-09 — v4.58: Enemy rarity tiers made real: Elite pack affixes, Champion auras, Ascendant units (user design)

The Patch v3.9 rarity tiers existed as multipliers and four mostly inert affixes. The user's direction: Elites carry pack affixes that affect the whole pack, Champions' auras really affect the mobs around them, and Ascendants are stronger, scarier mobs (the Vindicator, Dreadknight and Cantor) with their own affix pool, not hunters.
- **Rolled per pack**, not per enemy (`Constants.ENEMY_PACK_RARITY_WEIGHTS` 70/20/8/2, `GeneratedMap._spawn_pack()`); bosses and summons are Normal. Per-enemy rolls used to make "Elite packs" impossible: each member rolled its own tier and its own pack affix.
  - **Elite:** every member is Elite and shares one pack affix (8 now: Driven, Swift, Ironclad, Frenzied, Volatile, Frostbitten, Searing, Bloodthirsty).
  - **Champion:** one leader of an otherwise Normal pack, with one aura (Warlord's Presence, Haste, Fortitude, Renewal) and a 50% chance of a second Champion affix (Dreamer, Bulwark, or another aura). An aura re-broadcasts every 0.4s to every enemy within 10m, the Champion included, whether they spawned with it or not, and fades 0.9s after it stops reaching them. A gold ring on the ground shows its reach.
  - **Ascendant:** one of `ASCENDANT_UNITS` (Vindicator, Dreadknight, Cantor) with up to two Normal escorts from the pack it replaced, and two affixes from its own pool (Unyielding, Juggernaut, Arcane Shell, Empowered, Soul Eater, Blink Strike, Frost Nova). Shown on the top boss-style bar, orange, with its affixes, while no boss is fighting you (the doc's "boss-style health bar"; a boss in combat keeps the bar).
- **Affixes are data** (`EnemyAffix`): stat lines (more damage/Life, move/attack speed, damage taken, regeneration, Ward, leech, on-hit status, unstoppable), an optional aura, and a `mechanic` id (`frenzy`, `volatile`, `soul_eater`, `blink`, `nova`) that `EnemyRarityComponent` runs. `Enemy` reads them through `rarity_component`: move speed in the chase, attack speed divides every attack timer (Chill/action-speed slows now slow enemy attacks too), damage taken in `take_damage()`, Ward in `_reset_ward()`, unstoppable in pulls, knockback, staggers and status immunity. Dreamer's damage conversion is now applied to melee and ranged attacks (it was data only).
- **Health bars** list each rare enemy's affixes ("Ironclad", "Aura of Renewal · Bulwark") above its name.
- **Judgment calls, easy to retune:** Ascendant multipliers dropped from ×8 Life / ×2.4 damage to ×3 / ×1.5, since they now sit on elite-class units (280 base Life, ×8 would out-last a Figment boss). All affix numbers and the 70/20/8/2 pack odds are Claude's placeholders.
- Fixed on the way: the component's Juggernaut immunity read the enemy's status component in its own `_ready()`, before the enemy was ready (the project's child-before-parent bug class); setup now waits a frame. Normal enemies no longer skip processing, so an Aura of Renewal heals them.
- Tests: new `tests/enemy_rarity` (51 checks): pools, pack odds, a shared Elite affix, a Champion aura reaching an outsider but not a far enemy and fading after the Champion dies, Renewal healing, Ascendant units and pool, Frenzied, Juggernaut, Arcane Shell, Ironclad, Volatile. `tests/ui_capture/capture_map.tscn ... rarity` screenshots an Elite pack, a Champion pack and an Ascendant in front of the player.

---

## 2026-10-09 — v4.56: Threshold Knight's weapon and shield, Booming Blade on the ground, smoother crafting (user reports)

- **Threshold Knight held nothing:** his sword and shield hung frozen in the bind pose while he animated. The model (Teron Gorefiend, kit-bashed) carries three classic geosets (the blade, the shield and a weapon trim) with no per-vertex skin weights; they bind to the hand bones through MDX matrix groups, which the converter skipped, leaving them unskinned. `mdx_to_gltf.js` now binds such geosets through their matrix groups (up to four nodes, equal weights). Reconverted the Knight; a scan of every roster model found no other affected unit. Checked by rendering him frozen mid-idle and mid-attack (`tests/ui_capture/capture_model.tscn`, new): the sword now swings with his hand.
- **Booming Blade** now comes off you along the ground like Spark, but goes in a straight line without tracking: `SparkCrawler.straight` runs flat along its heading at 16 m/s for the spell's range (22 m) and stops at walls. Each enemy takes at most one Booming Blade impact per 0.1s from all of them (`HitCooldown`). Cooldown between volleys (0.45s) and bolt count are unchanged.
- **Crafting felt janky:** every craft, and every Orb pick-up, deleted and rebuilt every block in the grid. The block under the cursor vanished, taking its tooltip and the Orb preview with it until the mouse moved. `InventoryGridView.refresh()` now updates blocks in place (restyle, move, new icon/count; only gone entries are freed), so the crafted item keeps its hover and its tooltip updates live. A picked-up Orb, stone or Jewel now rides on the cursor, with its stack count, until it's used or put back.
- Chain tooltip said "Strength, Vitality..."; Vitality is gone. Now "Strength, Agility, Intellect".
- Tests: the inventory suite checks the cursor icon and that a craft keeps the item's block; `tests/v451` counts Booming Blade's ground bolts. The `test_roster_ammo` clip "failures" reported in v4.51 were the old 4.5.1 test binary importing this project's .glb models with no animations at all. Under 4.7.1 (the project's version) the clips are all there, so suites should run with the 4.7.1 binary.

---

## 2026-10-09 — v4.55: Gear slot roles (user request)

Every slot now has a job. Before, attributes, Cast Speed, Move Speed, Stamina, cooldowns and Mana Regen rolled on every piece, and rings had almost no offence.

| Slot | Role | Rolls (besides filler) |
|---|---|---|
| Gloves | Offence | Attack/Cast Speed, crit chance, ailment chance/damage/tick rate, Shred, AoE, Riposte, Retaliation |
| Rings | Offence | Crit chance and bonus, Elemental/Esoteric/Physical damage, Spell damage, Penetration, Attack/Cast Speed. Filler: resistances, Life, flat Armour/Ward/Evasion |
| Amulet | Build-defining | Skill levels, Aether, damage %, crit, Penetration, Spell damage, cooldowns, ailment duration, DoT, Mana, some defence |
| Helmet | Caster and utility | Spell damage, cooldowns, Mana and Mana cost, AoE, skill duration, ailment damage/duration, debuffs, defences |
| Body | Major defence | Damage taken reductions, damage taken as another type, Armour to Elemental, Evasion to spells, Ward on Parry, Stamina, defences |
| Shield | Block, parry, major defence | Block, Parry window, Ward on Parry, Riposte crit, damage taken reductions, Life and % Life, regen, Ward recovery and delay, conversions, ailment avoidance, Retaliation, defences |
| Boots | Mobility and defence | Move Speed and Dash Speed (boots only), Evasion to spells, Stamina, defences |
| Belt | Sustain | Life, regen, Mana and Mana cost, Ward recovery and delay, Stamina, ailment avoidance |

- Filler everywhere: attributes, Resilience, Life and resistances. Item Rarity and Magic Find stay on armour and accessories, Item Quantity on accessories.
- Shields previously lost every entry with a `slots` list that didn't name the offhand slot (damage taken reductions, Ward on Parry, Retaliation, Ward delay). They roll them now.
- Amulets previously never rolled Spell damage or Skill Effect Duration: those entries listed the amulet slot but only the armour category.
- `ItemRoller._pool_for()` ignores `slots` on weapons, which roll from the weapon library anyway (the pool still feeds weapon corruption). The lists were blocking Conduit-only entries such as Mana and Spell damage.
- Body defence values are not scaled up over other slots yet; body bases already carry the most Armour/Evasion/Ward.

---

## 2026-10-09 — v4.54: Projectile Speed, additional projectiles, Riposte damage (user request)

- **Projectile Speed rolls again.** It was a weapon-only `AFFIX_POOL` entry, and weapons roll from the weapon library, so it never dropped. It's now a library suffix on ranged weapons and Conduits (18-26% at Tier 1). It also speeds up bow and gun shots now, not only projectile spells.
- **Additional projectiles**, a rare prefix with three tiers: +1 (any level), +2 (item level 40), +3 (item level 75).
  - Bows (Shortbow, Longbow): "+N additional Arrows". Each extra arrow is a full shot, fanned 5 degrees apart. Rain of Arrows and the braced cone shot are unchanged.
  - Conduits: "Spells fire +N additional Projectiles", from the primary Conduit like its local Spell Damage. Cinder Lance and Thunder Javelin fan extra bolts, Thunder Sweep adds bolts to its ring, Spark adds crawlers and Booming Blade adds bolts. Winter's Eye stays a single orb.
  - Rarity: drops offer them in only 30% of rolls, and Orbs weight their tiers 1/2/3 against roughly 100 for an ordinary modifier.
- **Riposte damage** rolls on melee weapons (library, 34-44%) and gloves (34-44%). The weapon-only gear entry never rolled. Rapier/Saber keep their stronger exclusive Riposte's Edge; an item gets only one of the two.
- The weapon library's `weapon_type_filter` accepts "melee", "ranged" and "conduit" as well as type keys (`ItemRoller.weapon_kind()`).

---

## 2026-10-09 — v4.53: Item and Slate modifier audit (user request)

**Slates roll only their own tags' modifiers** (user: "Cold slates roll only cold mods, Fire and cold slates only roll fire and cold mods"). `SlateModifierPool` no longer adds the generic/spell/attack pools; a Spell Slate rolls only Spell modifiers. Each tag had 1 prefix and 2 suffixes, too few for Forging's 3-4 modifiers on a Rare (2 prefixes, 2 suffixes), so every damage type and Spell gets one more of each. All of them use stats the game already reads:

| Tag | New prefix | New suffix |
|---|---|---|
| Kinetic | 12-28% increased damage against Staggered enemies | 6-14% chance to Stagger on hit |
| Piercing | 12-28% increased damage beyond melee range | 12-28% increased Bleed duration |
| Explosive | Explosions leave a Bleed zone (6-14% per second) | Explosions have 8-20% chance to Stun |
| Fire / Cold / Lightning | 12-28% increased damage against Ignited / Chilled / Shocked enemies | 6-12% Fire / Cold / Lightning Penetration |
| Aetheric | 12-28% increased damage against enemies with Aetherburn | 12-28% increased Aetherburn duration |
| Entropic / Pale | 12-28% increased damage against Unraveling / Pallid enemies | 8-20% increased Unraveling / Pallid effect |
| Spell | 12-28% increased Mana Regeneration | (already had 3) |

Ranges are Tier 1, as before. The generic pool stays for Veiltouch corruption; the attack pool no longer rolls anywhere.

**Slate attributes halved** (user: encourage chain bonuses): `MAIN_STAT_PER_TILE` 0.6 -> 0.3, `RANDOM_STAT_PER_TILE` 0.3 -> 0.15. Chains still amplify them and still give their tag's increased damage. Slates already dropped keep their lines.

**Audit fixes**
- **Dropped gear labelled prefixes and suffixes by position**, alternating, while Orbs label them by stat (`GearModifierPool._is_suffix()`). About half the modifiers on dropped armour and accessories carried the wrong label, which changed what Grafting, Edicts and the limits allowed next. `ItemRoller.roll()` now labels by stat and keeps within the rarity's prefix/suffix limits. Weapons already did this. Items already dropped keep their labels.
- **A Conduit's local Cast Speed did nothing.** The card showed it but cast time ignored it. The primary Conduit's local Cast Speed now adds to Cast Speed (`Weapon.get_conduit_cast_speed_bonus()`), like its local Spell Damage.

**Audit findings left as they are**
- `projectile_speed`, `reduced_projectile_speed` and `increased_riposte_damage` in `ItemRoller.AFFIX_POOL` are weapon-only, and weapons roll from the weapon library instead, so they never roll. (v4.54 fixed Projectile Speed and Riposte damage.)
- The hand-made `sample_entropic_slate` has three lines with no effect (per Wound, Unraveling chance, Esoteric damage vs Unraveling). Hand-made Slates only appear in tests and UI captures.
- Every other modifier from gear, weapons, implicits, jewels and Slates feeds a stat the game reads.

---

## 2026-10-09 — v4.52: Spell icons (user request)

- **Every spell has its own icon** (`SpellArt`), drawn in code like the item icons: a dark disc in the spell's colour with a picture of what it does. Meteor is a burning rock with a fire trail, Black Hole a spiral around a dark centre, Stormcall a cloud with a forking bolt, Tornado a funnel, warcries a symbol inside sound waves, and so on for all 24. A spell without its own art shows its damage type's symbol.
- The icons replace the two-letter initials on the HUD ability bar (Mana cost, cooldown dial and key number still draw on top) and on the Abilities screen's equipped slots. The Abilities list rows show the icon beside the name.
- **Skill Tomes** in the inventory are now books in their spell's colour with that spell's icon on the cover.
- `AbilityBar.initials()` is removed (nothing uses it now). The UI capture `icons` mode adds every spell and a Skill Tome.

---

## 2026-10-09 — v4.51: Tooltips, dungeon rework, Snow tileset, Booming Blade, gun/melee balance, rebinding (user batch)

**Tooltips** (user: "ultra dynamic, auto-updating and following the cursor"). Godot's popup tooltip waits out a delay, keeps its content frozen once shown and only moves after the fact. `TooltipFollow` now draws the tooltip itself on a top CanvasLayer:
- Every frame it reads the hovered control (`Viewport.gui_get_hovered_control()`) and its tooltip text, walking up through PASS parents like Godot. A tooltip shows the frame the cursor arrives and swaps the moment it crosses into another slot or Fate Board cell.
- The tooltip is rebuilt every 0.25s (and on any click), so crafts, equips and stat changes show while you hover. A rebuilt card stays invisible for one frame while it lays out, so it never flashes at the wrong size. `ItemCard._clear()` now removes old lines at once: queued lines still counted toward the size, which made the card jump on Alt.
- The tooltip ignores the mouse, so it can't steal hover. The native tooltip is pushed out of reach (`tooltip_delay_sec = 100000`); controls still use `tooltip_text` / `_make_custom_tooltip()`.
- **Fate Board chains:** hovering the chain summary explains chains (same-tag adjacency, attributes only, Hybrids/Lenses) with the tier table and your current chains. A placed Slate's card lists the chains it's in.

**Fate Board starting point** is solid: no Slate can cover it (`anchor_cell` refusal), and it draws as a gold block. Saves that already covered it still load.

**Dungeon rework** (user: more expansive and realistic, bosses stuck in the boss-room floor, bigger boss room, fewer overlapping doodads):
- Rooms are rolled rectangles centred in larger cells, joined by walled corridors from doorway to doorway (the old rooms were 13 m boxes on a 16 m grid with 3 m floor patches between them). Big rooms may get four pillars and a second pack.
- **Boss room:** the jump-gap platform and its sunken safety floor are gone. That was the stuck-boss bug: a boss that stepped off the 4 m platform landed in the 0.5 m-deep gap and couldn't get back up. The room is now one flat floor, larger than the style's biggest room, with four pillars and an altar opposite the entrance.
- **Completion portal:** killing a Figment's boss opens a portal home on the altar (the top of the dais in open layouts). It doesn't count toward the portal limit and comes back if you return through your own portal.
- **Doodads** claim their footprint in `RoomDresser`; nothing is placed over another prop, a pillar, the altar, doorways, the doorway-to-doorway lanes or the pack area. Props that can't fit are skipped.

**Styles play differently** (user: "the layouts are basically the same, a different palette each time"). `MapTileset` has Layout fields that reshape its layout kind; `MapLayout._apply_style()` reads them:
- Cellblock: 10-14 small cells (12-15 m) on long 3 m corridors, bushy with dead ends.
- Undercroft: 6-8 huge pillared halls (20-26 m), 6.5 m walls, wide corridors.
- Mine: a long winding chain (branch-stop 0.08) of rough rooms with rock outcrops jutting from the walls.
- Foundry Pit: big halls with 7.5 m walls. Frozen Crypt: mid-sized colonnaded rooms.
- Tundra: big rolling hills. Frostwood: nearly flat, dense trees (`scatter_scale` 1.8). Glacier Pass: a long winding canyon with narrower passes and 1.5x cliffs.
- The boss room scales with the style (its biggest room + 5 m, 20-32 m), and cells widen so a corridor always fits.

**Snow tileset** (4 map types: Tundra, Frostwood, Glacier Pass, Frozen Crypt). 29 Northrend/Icecrown doodads and 10 ground sheets extracted with `extract_doodads.js snow` (about 265 MB). Northrend trees draw with WC3's replaceable texture slot and converted untextured; `doodads.json` families can now name a `replaceable` texture that fills those geosets. Trees collide (and claim floor) only at the trunk.

**Portals were inconsistent** (user report). Two causes:
- A portal only reacted on the frame the player *entered* it. Walking in during its 0.6 s arming delay, or standing in it when it armed, did nothing until you stepped out and back in. Portals now check for the player every physics frame once armed, and the trigger radius grew from 0.9 to 1.1 m.
- An opened portal went 2.5 m ahead even into a wall, where it couldn't be reached. `open_portal()` now tries forward, then the sides, then behind.

**Load screens:** a `LoadingScreen` autoload replaces every `change_scene_to_file()`. It loads the next scene on a background thread behind a plate showing the destination (Figment name, style, tier), a gameplay tip and a progress bar, keeps it up while the new scene builds, then fades out.

**Guns outpaced melee** (user report). Measured with the new `tests/balance/probe_dps.tscn` (strongest base of each type, the game's own damage and timing): full-auto guns did 540-815 sustained DPS, semi-auto guns 160-280, the best melee about 150. Before guns' +40% aimed bonus and safe range.
- `Weapon.RANGED_DAMAGE_SCALE` scales each ranged type's damage range (shown on the card too), putting unaimed guns and bows at 95-116 DPS. Crossbows were the weakest ranged weapon at 67 and are now 110.
- Every melee type has a motion value (`WEAPON_TYPE_MOTION_VALUE`, which used to cover 6 types): one-handers about 150, blunt/polearm one-handers 155, two-handers 165, with cleave on top. Slow weapons now hit much harder per swing.
- Judgment call: aimed guns still reach about 135-160, roughly melee-level DPS from range at an ammo cost. Easy to move with the scale table.

**Combat fixes:**
- **Monster deaths:** an attack pulsed the same frame won the state machine's transition order, so a dying enemy finished its swing before falling. `play_death()` clears pending triggers and jumps straight to the death clip.
- **Spark / Caltrops:** a per-enemy 0.15 s hit cooldown shared by every copy (`HitCooldown`). Several sparks, or overlapping fields, can't stack hits on one enemy. Spark's cooldown used to be per crawler.
- **Enemy health bars** hide when walls or props block line of sight to the enemy's head and middle. Other enemies don't count as cover.
- `PiercingBolt` no longer errors when its shooter is gone (scene change mid-flight), and `Loot.player_bonuses()` survives a freed player.

**New content:**
- **Booming Blade** (Lightning spell, 20 Mana): cast once and it stays on, across areas, until cast again (turning it off is free). While on, every melee swing fires lightning bolts straight ahead, at most every 0.45 s: 1 bolt, +1 every 5 spell levels. The ability bar slot glows while it's on. Not a Slate auto-cast.
- **Butterfly** (Unique crossbow): your damage is increased by 60% of your increased Movement Speed (+30% Movement Speed = +18% increased damage), plus 15-25% Movement Speed and 10-15% Attack Speed. Its other two lines are Claude's.
- **Jewels:** new "increased Weapon Damage" line (up to 40%); Attack Speed now rolls up to 15% and Critical Strike Chance up to 20% (Tier 1 maxima, `JewelModifierPool.OWN_RANGES`).
- **Control rebinding:** Settings has General and Controls tabs. Click a binding and press any key or mouse button (Esc cancels); a key taken from another action swaps over. Reset to Defaults. Saved in `settings.cfg`. The Hub's "Press E" prompts follow the Interact binding.

**Smaller:**
- Ward on the Life globe keeps its width and drains from the top down.
- The 1,000,000 starting gold for testers is gone; new games start at 0. Existing saves keep their gold.

Tests: new `tests/v451` (67 checks) covers each item above. `tests/portal` now kills two ordinary enemies, since killing the boss correctly opens the completion portal. The inventory shop test sets its own gold. The 11 `test_roster_ammo` clip failures ("Attack 1 not found") predate this batch: same count on a clean checkout.

---

## 2026-10-08 — v4.50: Negative modifier wording, full Mana on entering an area (user reports)

- **"+-30% to Cold Resistance"** (Seal of the Lesser Sun): the main item card merges modifiers on the same stat into one line using the regular affix template, and a negative total was printed straight into "+%d". `ItemRoller.describe_value()` now writes a negative value through `negated_template()`. Increased/reduced and more/less swap and the "+" goes; with no such word, the "+" becomes "-".
  - Seal of the Lesser Sun: "-30% to Cold Resistance". Widow's Patience: "25% reduced Attack Speed" (was "+-25% increased"). Crown of the Ninth Bell: "50% increased Mana cost of skills" (was "-50% reduced"; Alt view keeps its own "Spells cost 50% more Mana").
  - The Alt view was already right: unique modifiers format their own text with the absolute value.
- **Mana never full after a scene change:** a new Player starts at the base 100 Mana, and gear then raised the maximum without adding the difference (your save: 102 / 325 on entering the Hub, 5.85/s regen). Life already used `set_max_health()`, which adds an increase. `ManaComponent.set_max_mana()` now does the same, so you arrive full.
- Tests: `tests/gear` checks the three negative wordings and the Mana pool on a raised or lowered maximum.

---

## 2026-10-08 — v4.49: Free Pinnacle entry for testing (user request)

- `Pinnacle.free_entry` (on for now): the Reality Engine opens either Pinnacle boss without Maw Fragments and doesn't spend any. Its entries read "Free (testing)". Set it to false to restore the four-fragment cost.
- The boss test turns it off to keep checking the real fragment gate, and checks the "Free (testing)" label.

---

## 2026-10-08 — v4.48: The Herald of the Maw's arena (user design)

The Herald now has her own arena, and the fight revolves around the floor. `PinnacleArena` builds a `MawArena` for her in place of the crescent. The Lord of the Elements keeps the crescent.
- **The arena** (`levels/pinnacle_boss/maw/`): a round floor 44m across, floating over the void.
  - Dais (r 0–6, 4 plates), sealed until phase 3.
  - Inner ring (r 6–13, 8 plates): can crack, never falls, so there is always floor.
  - Outer ring (r 13–22, 8 plates): cracks, then falls.
  - **No wall at the edge. Falling off kills** (user decision). If the Herald ends up in the void, she is put back on the inner ring. Any other enemy that falls dies.
- **Cracked plates** (user decision): standing on one builds Entropic stacks, +1 per second up to 10. Each 0.5s tick deals 0.6% of max Life per stack, before Entropic resistance. Stepping off clears the stacks. The plate glows hotter as the stacks rise.
- **Four Anchor pylons** (`MawPylon`), one per Maw Fragment (Ash N, Storm E, Hollow S where you enter, Tide W). Each stands on its own spire out of the void.
  - They block shots, from both sides.
  - Her **Shadow Lunge** into a pylon stuns her for 2s (`Enemy.blocks_charge()`).
  - Within 4m of a pylon (the ring on the floor) you're anchored against **Unmaking**'s pull (`Enemy.is_player_anchored()`).
  - **Exclusive Lens** (user decision): every pylon still standing when she dies raises her Lens drop chance: 4% + 4% per pylon, placeholder odds (`Pinnacle.maw_lens_chance()`). The exclusive Lens itself isn't designed yet: `Pinnacle.make_maw_lens()` returns null, so nothing drops until it's filled in.
- **Phases:**
  - Phase 1: a **Void Rift** pool that runs out cracks the plates under it. Any later ground hit on a cracked outer plate (Rift, Collapse, Unmaking's slam) shakes it for 1s, then drops it.
  - Phase 2: **Call the Hollow** Mindbenders don't fight (`MawChannel`). Each walks to the pylon with the fewest channellers, nearest first, and channels a beam at it for 8s. The pylon flickers harder as the channel nears its end. A finished channel shatters the pylon, and the two outer plates beside it fall. Killing the Mindbender stops the channel. If no pylon is left, Mindbenders fight normally.
  - Phase 3: the dais shakes for 2.4s and falls, which opens **the Maw**, a violet pit at the centre. **Unmaking** now pulls you to the pit's lip (`Enemy.get_pull_center()`, new `BossAbility.pull_stop`) and slams the ring around it, unless a pylon anchors you. From then on, the Maw eats one random outer plate every 25s, with a 3s warning.
- **Herald sized up** to 1.4x, with her reach extended to match (attack range 3.5 → 4.8, stop distance 3 → 4).
- **BossBrain** gets `ground_struck` / `hazard_ended` signals and calls `Enemy.on_unit_summoned()`. **Enemy** gets `move_target`: walk to, and face, a node instead of the player.
- Tests: `tests/bosses` gains `_test_maw_arena` (33 checks): layout, cracking and falling, Entropic stacks, pylon anchor and Lunge stun, the Mindbender channel, the Maw opening, the pull and anchor, the Maw's bites, and the void. Checked in-engine with screenshots of the layout, first-person view and open Maw. The first boss-suite run after the class-cache rebuild failed several timing-based checks, including existing Lord checks. Three reruns passed 108/108.

## 2026-10-08 — v4.47: Lenses and Fate Board placement rules (user design)

- **Lenses** (new item, placeholder name): socketed into Slates, removed freely (Ctrl+right-click the Slate in the inventory). Each has a radius - Small 2, Medium 3, Large 4 tiles from its host Slate - one **radius modifier**, and jewel-style modifiers by rarity (Uncommon 1, Rare 2) that count as yours while the host is placed. Radius modifiers (`LensRoller.RADIUS_MODS`):
  - "<Tag> Slates in radius have X% stronger modifiers" (20-40%)
  - "Attribute lines of Slates in radius are X% stronger" (20-40%)
  - "Slates in radius also count as <Tag> for chains and connections"
  - "Slates in radius can be placed without a matching connection"
  - "Slates in radius cost 1 less Aether (minimum 1)"
  Lenses drop like Jewels (2.5% per drop roll), show on the Slate's card, have their own icon, appear in the Wiki's Modifiers page (Lenses group), and their radii are drawn on the Fate Board (also around a held Slate's Lenses while placing it).
- **Slate sockets:** Slates of 5+ tiles roll 0-2 Lens sockets (50/35/15%); small, keystone-sized Slates get none.
- **Placement rules** (`FateBoard`):
  - **Tag connection:** a new Slate must touch the anchor or a placed Slate it shares a tag with. Hybrid Slates bridge two tags; Lenses can bridge or waive the rule.
  - **Distance cost:** +1 Aether per 5 tiles from the anchor (`AETHER_RING_SIZE`), -1 per "cheap" Lens, minimum 1. What a Slate paid is saved and refunded on removal.
  - **Saved boards keep their Slates** (user decision): rules apply to new placements only, so once an offending Slate is removed they apply again. Slates restored from an older save are charged their base cost.
- Chains count a Slate in a chain of each of its tags (own, Hybrid, Lens-bridged); a Hybrid now counts in both its chains instead of only whichever was found first.
- Tests: new `tests/lens` (rolls, saves, rules, every radius modifier, socketing).

---

## 2026-10-08 — v4.46: Requirements follow defences, shield cards, implicit wording, loot over the void, permanent jewels (user request)

- **Requirements are worked out from the item** (`ItemRequirements`), one rule for the card and the equip check: character level from item level (Brief v3.8d's table), weapons by type, and armour and shields by the stat behind their defence - Armour needs Strength, Evasion Agility, Ward Intellect; a hybrid needs both (the larger defence as primary). Jewellery needs only level. Before, shields were mapped by hand (Ward shields asked for Strength), body armour, helmets, gloves and boots had no stat requirement, and an older "Requires Level/Requires X Strength" pair was always printed and was what actually blocked equipping.
  - Per Patch v3.8 the main card shows requirements only when you don't meet them (in red); Alt shows them always.
- **Shield cards show Evasion and Ward** (Bucklers, Kite Shields, Rune Shields, Warded Barriers) - they counted in play but never appeared.
- **Implicit wording:** generated bases carried short labels ("+14% Duelist", "+16% Reach", "+13% Executioner"). Implicits now print their stat's sentence (`StatKeys.implicit_text()`), on cards and in the Wiki - e.g. "+14% increased Parry Window duration".
- **Loot over the void:** a boss hovering where there's no floor (the Lord of the Elements in his bay) dropped loot in mid-air. Drops now search outward for the nearest floor (closest to you first), and fall back to your feet.
- **Socketing jewels is permanent** (user decision): Ctrl+right-click no longer takes them out; the hint says so.
- Tests: `test_gear_stats` +2 (requirements and wording, void drops); `test_jewels` checks sockets can't be emptied.

---

## 2026-10-08 — v4.45: Wiki Modifiers and Corruption pages, Corruption made real, roll and card fixes (user request)

- **The Wiki has tabs:** Uniques, Modifiers, Corruption (`Wiki`, main and pause menu).
  - **Modifiers, By item:** pick a group (Melee, Ranged, Conduits, Armour, Shields, Accessories, Jewels, Slates), a base type and an item level. Every prefix and suffix it can roll, each tier's range and the item level it needs, and the chance an Orb adds that modifier and tier to a blank item (no Brands). Tiers the level can't reach are dimmed. The type's Corruption implicit pool is listed under it.
  - **Modifiers, By modifier:** search a modifier and see every base type it rolls on (icons, named on hover) and the item level its Tier 1 needs.
  - **Corruption:** every Shard of Tharsis outcome by severity, its chance, what it does, and slot icons lit where it can change an item of that slot.
  - Everything is read from the roll and crafting code (`WikiCatalog`: `GearModifierPool`, `SlateModifierPool`, the resolver's candidate weights), so it can't drift.
- **Corruption outcomes that did nothing now work:**
  - Add Implicit / Add Second Implicit: `ImplicitPool` is the implicits the item type's bases carry (Section 25 line and accessory implicits).
  - Add Special Affix: one of the item's own modifiers at 130% of its Tier 1 maximum, marked "(Corrupted)".
  - Tier Up / Tier Down move the value into the new tier (`ItemRoller.retier()`); before, only the number changed.
  - Implicits: Resistance Shred aura (enemies within 8 m), Cursed Skill (a named ability bar slot: no cooldown, +40% Mana), Hollow (+25% damage, your hits drain your Ward by 10% of the damage), Maw-Touched (8% chance a cast goes off again at 50%), Pale Branded (+35% Life, no Ward recovery). They also get card text, which they lacked.
- **Roll fixes (user reports):**
  - Items could roll the same stat twice (two "+Intellect" library mods). Drops and Orbs now take one modifier per stat (`StatKeys`, `ItemAffix.get_group()`).
  - "+0 to level of all Entropic Skills": skill-level modifiers have their own tiers, +1 (Tier 2) and +2 (Tier 1, item level 80).
  - **Dropped and shop items lost their base implicits** - the roller cleared the whole modifier list before rolling. Implicits now stay (jewellery, and the 189 weapon/armour implicits added in v4.43).
  - Weapon library mods were blocked entirely below the doc's "T1 item level" (e.g. % Kinetic damage needed level 80). That level now gates Tier 1 only; lower tiers open earlier.
  - Duplicate general-pool entries from older patches removed (v3.2 "+% Fire Resistance" next to v4.0 "+% to Fire Resistance", Life/Mana/regen/crit damage pairs); old items still count through `StatKeys`. Jewels use the v4.0 keys.
- **Item cards:** same-stat lines add up on the main card ("+11 Intellect" and "+10 Intellect" read "+21 Intellect"), a hybrid splits into its two parts so they merge too; Alt still lists every modifier with its tier. Base items no longer show their line name ("Speed Line", "Maximum Ward") as flavour - only Uniques and Mythics show flavour.
- Fixed: the Uniques page errored on the main menu after leaving a run (it read the freed Player's equipment).
- Tests: `test_wiki` +2 (pages), `test_gear_stats` +3 (roll fixes, corruption, card lines).

---

## 2026-10-08 — v4.44: The last inert modifiers get their mechanics (user request)

Every modifier key in the game now feeds something (re-audited after v4.43's list of 26 inert ones).
- **Ailment and debuff strength** (`StatusEffectComponent.effect_multiplier()`): each effect remembers how strong its source made it. "Chill effect" slows more, "Shock bonus" adds more Lightning damage taken, "Unraveling/Pallid effectiveness" scale theirs, "Ailment effectiveness" scales every ailment (Ignite/Bleed damage included), "Debuff effectiveness" every debuff, "Armour Shred effectiveness" each Armour Shred stack. Slows and Pallid cap at 90%.
- **Freeze threshold:** "% reduced Freeze threshold" lowers the Chills needed to Freeze (3, so 30-35% makes it 2).
- **Aetherburn** is a real ailment (Master v3: "Aether DoT that also burns the target's resource pool"): 80% of the hit as Aetheric damage over 4 s, each tick also burning as much of an enemy's Ward (or the player's Mana). The Aetherburn chance, damage, duration and "vs Aetherburn" modifiers now have something to act on.
- **Stagger** builds on the existing Stance bar: "Stagger effect" makes your hits drain enemy Stance faster (towards a Composure Break); "chance to Stagger" interrupts the enemy's attack. An enemy is **Staggered** for 1.5 s after an interrupt or while Broken, which is what "damage vs Staggered/Broken" checks.
- **Explosions** (Explosive hits): a chance to Stun (1 s, a new "Stunned" status) and a 2.5 m Bleed zone carrying 2 s of its per-second damage.
- **Situational:** damage vs unaware enemies (hit before they were in combat), damage for 4 s after a melee hit, Spell damage while in stance (`StatSheet.in_stance`), Counterstrike adds its share of the Riposte's hit, stronger Stealth shrinks enemy detection further.
- **Debuffs on enemies:** Unraveled enemies deal less damage and Pallid enemies take more, from your gear (`GearEffects.player_bonus()`). "Ward Threshold" is the Ward pool, as everywhere else.
- Numbers (1.5 s Stagger, 1 s Stun, 4 s after-melee window, 80% Aetherburn) are first guesses.
- Tests: `test_gear_stats` grows to 77 checks.

---

## 2026-10-08 — v4.43: Gear stats wired up, level-gated tiers, new weapon damage mods, Slate modifiers, base type review (user request)

- **Most gear modifiers did nothing; now they work.** An audit of all 226 modifier keys found 94 that nothing in the game read: almost the whole Patch v3.9 weapon library ("+48% increased Fire damage", attack speed, crit damage, ailment chance...), plus Life/Mana %, Life/Mana regen %, increased Ward, Ward recovery, flat Aether, skill cooldowns and others from the general pool. Base implicits used a third set of names ("+22% Attack Speed", "+18% Bleed Damage") that nothing read either.
  - `StatKeys` maps every name onto one stat (`ItemAffix.key()`), and `EquipmentComponent.compute_misc_bonuses()` now sums every non-local stat instead of a hand-kept whitelist.
  - **No "% increased damage" stat affected weapon hits before.** `StatSheet.get_increased_damage_percent()` (generic + the hit's type + its Physical/Elemental/Esoteric category + Attack damage) now feeds `Weapon._base_hit()` and spells.
  - Life: flat Life, % increased Life, flat and % Life regen. Mana: flat, %, regen %. Ward: % increased Ward, Ward recovery. Aether capacity: flat and %. Dash speed, Evasion applying to spell hits, Retaliation on Block (`ShieldBlock`, the blocked hit back at the attacker) and the Cast Speed → Cooldown Recovery Slate affix (it had no caller).
  - `GearEffects` (new, on the Player): increased damage vs Chilled/Ignited/Shocked/Pallid/Unraveled enemies, vs low-Life and full-Life enemies, while moving and at range (an extra hit for that share), Life/Ward on hit, Ward drain on hit, Mana/Ward on kill, Mana/Ward when you Ignite/Electrocute/Chill/Pallid. Damage-over-time ticks don't count as hits.
  - **Still inert (need a mechanic first):** Stagger effect and Stagger chance, Freeze threshold, Chill/Shock/Unraveling/Pallid effectiveness, Armour Shred effectiveness, Stealth, unaware-enemy damage, explosion Stun/Bleed zones, Ward Threshold, debuff effectiveness, damage after melee / vs broken / spell damage in stance, Riposte bonus damage, Aetherburn (not a status in the game).
- **Tiers are gated by item level** (Patch v3.5: T1 needs level 80). Before, every tier opened by item level 4. `ItemRoller.tier_min_level()` spreads the rest evenly down to level 1; better tiers are rarer within what's allowed. Jewels follow the same rule.
- **Weapon and Spell Damage %:** an 8-tier table from 30% (level 1) to 190% (level 80+) for local Weapon Damage on martial weapons and local Spell Damage on Conduits (`ItemRoller.LEVELLED_TIERS`).
- **New weapon prefixes:** "Forceful — Adds X to Y Weapon Damage" (2-3 at level 1, 29-34 at 80; max is 1.75x min) and "Keen — +X% increased Weapon Damage, Adds Y to Z" (15-85%, flat part 20% of the % roll). Flat damage adds to the weapon's own range (`Weapon.get_damage_range()`), the card shows the result. The kinetic-only "Forceful" library mod folded into it.
- **Flat Critical Strike Chance** ("+4% Critical Strike Chance") is local to its weapon and shows on the card's Crit Chance line.
- **Infusion on the card:** the damage line shows the infused type (combat already used it). The weapon model's accent colour follows it too.
- **Slates roll modifiers.** Drops roll a rarity with Item Rarity: Uncommon gets 1-2 modifiers, Rare 3-4, through the same code the Orbs use. The 37 placeholder ("stub") Slate modifiers are real: per tag, % increased damage, an ailment chance or speed line, and an ailment damage/duration or utility line; the Cast Speed conversion uses Patch v3.7's 25/20/15%. Crafted/rolled Slate modifiers now apply when the Slate is placed and show on its card (neither happened before).
- **Base type review** against Master v3 Section 25 (all 976 rows) and later patches:
  - Damage ranges match (Patch v3.7's ±15% widening). Conduit lines follow their later brief, not Section 25's Wand/Staff tables.
  - 14 high-level body armours had 0 defence: the doc writes "1,121-1,341" and the generator read the comma as the end of the number. Fixed to the doc midpoints.
  - 5 bases were lost to names the doc reuses across lines (Battle Rifle Line 2's top three tiers, a Bolt Action Rifle tier, Body Armour Line 1's final tier). Restored as Sundering/Ruinous/Obliterating Battle Rifle, Field Bolt Rifle, Bastion Warplate.
  - 189 missing implicits added: every weapon line's "implicit throughout" (crit, physical damage, armour penetration, evasion, attack speed, stagger, electrocute) and the armour/shield final-tier implicits. Skipped where the doc gives no number ("+flat Life", "+% Deflection") or the stat no longer exists (Block Threshold).
  - Accessories: 14 added from the doc (Agility/Intellect/Convergence/Vital/Resonant Pendants, Aetheric Conduit; Ward/Vital/Resonant/Iron/Swift Rings; Iron/Leather/Strength Belts). Resilience and Endurance Belts wait on Stun Recovery / Stamina regen.
  - Throwing Knives could still drop (the exclusion list said "throwing_knife", the lines are "throwing_knives").
  - **Not added (needs your call):** the doc's experimental ranged weapons (Rail Carbine, Voltage Pistol, Pressurized Rifle, Thermal Pistol, Jet Rifle) and four Conduits (Focus, Seal, Charm, Lantern) - they need firing behaviour / stances designed.
- **Wiki in the pause menu**, under Settings, using the live character's Magic Find.
- Tests: new `tests/gear` (62 checks).

---

## 2026-10-08 — v4.42: Code-drawn item icons, compact paper doll (user request)

- **Every inventory thing has an icon now.** The old sprite packs (only 10 items had a picture) are no longer used. `IconArt` draws vector icons in code, and `ItemIcon` shows them in the grid, stash, paper doll, shop rows, Fate Board palette and the HUD weapon plate.
  - **Currency:** each Orb is a coloured sphere with its own symbol (anchor for Anchoring, dice for Reckoning, ...). Brands are hexagonal plates with their category's glyph (flame, snowflake, bolt, shield, P/S...). Edicts are scrolls with a coloured wax seal. Infusion/Shrivening Stones, the Shard of Tharsis and Crystallized Aether each have their own shape.
  - **Maw Fragments** are four quarters of one toothed ring (Ash, Tides, Storms, Hollows), each in its own colour, with the rest of the ring shown faintly.
  - **Figments** are diamond mirrors with the tier number on them, coloured from blue (tier 1) to red (tier 10).
  - **Slates** show their actual tile shape in their damage-type colour (hybrids alternate colours).
  - **Gear** gets a simple silhouette for every base type (swords, axes, polearms, bows, pistols, long guns, staves, books, shields, armour pieces, jewellery). These are placeholders until real models and renders exist.
  - Icons keep their item's footprint aspect, so they fit any block or slot. Stack counts are drawn in the bottom-right corner. Item names are no longer printed on grid blocks; hover for the card.
- **Paper doll laid out like Path of Exile.** Slots are now sized in inventory cells: weapons 2x4 either side, helmet 2x2, body 2x3, belt 2x1, rings and amulet 1x1, gloves and boots 2x2. The doll is much smaller and its icons are the same scale as the grid. Empty slots show a faint silhouette of what goes there; hover for the slot name.
- `Item.icon_path` is removed, along with the item card's title icon. Old saves that carry it load fine (the key is ignored). `assets/sprites` is no longer referenced.
- UI capture harness: new `icons` (contact sheet of every icon) and `inventory_icons` modes; the `fateboard` mode now puts two Slates in the palette.

---

## 2026-10-08 — v4.41: Unique wiki, Unique stash tab, loot landing in reach (user request)

- **Wiki (main menu).** A new Wiki button lists every Unique and Mythic (`UniqueWiki`), Mythics first, filterable.
  - Each entry shows the base type, the modifiers with their roll ranges, the flavour text, and whether it's already in your Unique tab.
  - **Source:** World Drop, "Pinnacle: <boss>" for boss-only uniques, or "Shard of Tharsis (Transcendent corruption)" for the Debt of Tharsis.
  - **Odds** (`UniqueOdds`, mirroring the real rolls): per gear drop, per normal monster kill, per boss kill, and per Pinnacle reward.
  - **Magic Find slider** starts at your character's Magic Find (the saved gear on the main menu), and your gear's flat Item Rarity/Quantity are added on top. Figment and monster-affix bonuses aren't included; the panel says so.
- **Boss-only uniques.** A `UniqueCatalog` entry can now take `"boss": "<Pinnacle.BOSSES id>"`. It then only drops from that boss's guaranteed reward, never as a world drop. PinnacleArena tells the boss its id. No existing unique uses this yet.
- **Unique stash tab.** The stash has a "Uniques" tab with one named slot per Unique and Mythic (`Stash.uniques`, saved with the stash). Right-clicking a unique in your inventory while the tab is open puts it in its slot, if the slot is free. Clicking a filled slot sends the item back. Hovering an empty slot previews the unique.
- **Loot no longer ends up out of reach (dungeon Vault).** Two bugs:
  - Pickups recorded their resting height in `_ready`, but every spawner positions them *after* adding them. So every drop and every gold coin bobbed around y = 0, whatever height it was dropped at. A boss on the Vault's raised platform dropped its loot inside or under the platform. Now only the mesh bobs and spins, and the pickup stays where it was put.
  - Drops scattered up to 0.9m around the body with no ground check, so a kill at a platform edge could leave loot hanging over the gap. Each scatter spot now needs floor within 0.6m below the feet (`Enemy._drop_position()`), and drops rest 0.35m above that floor. If no spot qualifies, the drop goes to the floor under the body.
- Tests: new `tests/wiki` (odds, sources, Magic Find, wiki panel, main menu, Unique tab model and screen). `test_loot` covers drops at a platform edge, a kill in mid-air, and pickups keeping their height.

---

## 2026-10-08 — v4.40: Look-to-pick-up loot, item card Alt view fixed (user request)

- **Gear is picked up by looking at it and pressing Interact (E).** Weapons, armour, jewels, shields, uniques and Slates no longer go into your bags when you walk over them.
  - `LootPicker` (on the Player) picks the drop closest to the centre of the view, within 5m and in line of sight. How far off-centre still counts grows with distance, so far drops aren't pixel hunts.
  - The target grows and its name brightens. Every gear drop has a floating name in its rarity colour, visible within 14m.
  - The HUD shows the target's full item card beside the crosshair (`LootLookCard`), with "E Pick up / Alt Details" under it. A full inventory leaves the drop where it is and shows "Inventory full".
- **Still collected on touch:** gold, currency, Maw Fragments, Figments, Skill Tomes and ammo (`LootPickup.auto_pickup()`).
- **Alt on item cards works.** The card listened for Alt as a key event, but inventory cards live in a tooltip popup, which never has keyboard focus, so the event never reached them. The card now checks whether Alt is held each frame. That also makes the socket view reachable: holding Alt lists the item's own modifiers with tiers and ranges, then a "Socketed (n/m)" section with the jewels' modifiers below them. Slates show their normal card under Alt instead of an empty one.
- Tests: `test_loot` covers which drops auto-collect, targeting, highlight, the HUD card, Interact pickup, reach, and the Alt view's explicit/socket split.

---

## 2026-10-08 — v4.39: Lord of the Elements rework, elemental sigils (user feedback)

- **He hovers and casts.** The Lord now floats in the crescent's empty bay, 2.6m past the inner edge. He never moves, falls or gets knocked back (`Enemy.immovable`).
  - His body radius is 2m, so melee standing on the edge can reach him.
  - Instead of walking over he fires elemental bolts (a RangedAttack) and keeps his melee for anyone hugging him.
  - Frozen Expanse is now a 7m blast under you rather than a slam around him.
  - The invisible edge wall moved to its own collision layer (`PinnacleArena.BARRIER_LAYER`). Bodies collide with it; projectiles fly through, so you can shoot him across it. Walking bosses (the Herald) still start in the crescent's belly.
- **The crescent is fatter:** `CUT_OFFSET` 9 → 14, so the band is 14m thick at its middle instead of 9.
- **His orbs are the elements.**
  - The model's three floating planets (`planet_02/03/04` bones) map to Fire, Cold and Lightning. Each gets a glowing halo and light that follow the bone. The orb of the element he's using burns brighter and flares as he casts.
  - Bolts and volleys leave from that orb (`Enemy.get_cast_origin()`). Blasts, pools and slams fall as comets thrown from it (`Enemy.on_ability_telegraph()`, `ElementComet`), landing as the ground telegraph fills.
- **Elemental sigils** (user's idea):
  - At the start of the fight and of each phase he sends the three orbs down into the crescent; each burns an `ElementSigil` at a spread-out spot on the band's midline (`PinnacleArena.sigil_spots()`). The planet then hovers over its sigil.
  - Standing in a sigil reduces hits of any other element by 40% and increases hits of its own element by 25%, so you want the sigil of the element he isn't using.
  - A sigil glows and raises a faint column while it's protecting you, and flickers red while he's using its element. Each element's sigil has its own rune (Fire 3 points, Cold 6, Lightning 4).
  - Hooked into `Player.take_damage()` through a new "damage_zone" group.
- **No more red room.** The arena was lit by a red-orange sun, red ambient light, red fog and a strong red light under the boss, which dyed the Lord and everything else red.
  - Lighting is now neutral and dark: a violet horizon sky gradient, a cool key light, and a soft white light on the bay.
  - The floor's cracks and the embers shift to his current element.
  - Bloom is now limited to the two tightest glow levels; wide bloom blew small orb halos up into big discs.
- **He stands out against the dark:** an additive fresnel rim in his current element's colour (lightened toward white) outlines his body (`LordOfTheElements.RIM_SHADER`). The planet meshes on him are hidden through render layers once they leave, because the model's animation keeps re-enabling their visibility.
- **Tests:** `tests/bosses/` gains the Lord (hovers in the bay, reachable from the edge, can't be knocked back, three orbs, three sigils on the floor, protection and penalty numbers, real damage reduction, sigils move on a new phase and fade on death): 75 checks.

---

## 2026-10-08 — v4.38: Boss abilities, Figment boss pool, Maw Fragments and the Pinnacle, Greataxe, Warcries (user request)

**Boss ability system** (`systems/combat/boss/`)
- `BossBrain` runs a boss's abilities and phases. Between ordinary attacks it casts a ready ability that fits the player's distance, standing still while it casts (`Enemy.is_casting()` feeds `is_attack_locked()`, and the melee/ranged attacks wait for it).
- Crossing a health threshold starts the next phase: a 1.6s invulnerable roar (`Enemy.invulnerable`), cooldowns 15%/30% faster, and the phase's opening ability. The boss health bar marks phase thresholds with gold diamonds.
- `BossAbility` kinds, each telegraphed on the ground (`BossTelegraph`: a disc or strip filling over the windup, tinted by damage type):
  - SLAM (around the boss)
  - BLAST (where the player stood; several for `count` > 1)
  - HAZARD (a pool that keeps burning)
  - CHARGE (rushes along a strip)
  - VOLLEY (a fan of projectiles)
  - SUMMON (roster adds, capped at 6)
  - PULL (drags you in, then slams)
- Damage is the boss's own attack damage times the ability's multiplier; abilities can apply a status (Chill, Pallid).

**Figment bosses** (user: the elites beside the boss should be bosses instead of making the room harder)
- The Vault's elite pack is gone; the Vault holds only its boss. `ENEMY_PACKS_VAULT_ELITE` was removed.
- The boss is one of four (`FigmentBoss.PROFILES`, picked with the map seed so a portal return rebuilds the same one), each with a second phase at 50%:
  - **Figment Chieftain:** Cleaving Leap charge, War Stomp; phase 2 Rally the Raiders.
  - **The Adjudicator:** Hammer of Judgement blasts, Consecrate fire pools; phase 2 Verdict, a 4-blast rain.
  - **The Threshold Knight:** Relentless Charge (Pallid), Soul Chains pull; phase 2 Pale Ruin, a big Pallid slam.
  - **The Exarch:** a ranged Cold caster; Frost Lance volley, Glacial Spike blasts, Frost Nova when you're close; phase 2 Blizzard pools.
- Synod Vindicator, Legion Dreadknight and Veilborne Cantor were only ever in the Vault pack, so they don't spawn at the moment.

**Maw Fragments and the Pinnacle** (`systems/pinnacle/Pinnacle.gd`)
- Every Figment boss drops one of four Maw Fragments (Ash, Tides, Storms, Hollows). They are currency: they stack and show in the inventory with names and descriptions.
- The Reality Engine lists both Pinnacle bosses with "n/4 Fragments". A full set (one of each) is spent to enter `PinnacleArena` with the chosen boss (`GameState.pending_pinnacle`). The arena was previously unreachable.
- Killing the boss drops a guaranteed Unique (10% Mythic) on top of its Boss loot rolls, and opens a portal home.
- **Pinnacle bosses** (`PinnacleBoss`: 3x health, phases at 66% and 33%):
  - **Lord of the Elements** (every attack and untyped ability takes the next of Fire → Cold → Lightning):
    - Phase 1: Elemental Burst, Conflagration fire pools.
    - Phase 2: opens with Frozen Expanse (a 9m chilling slam); adds Storm Volley.
    - Phase 3: opens with Cataclysm (a 6-blast rain); adds Elemental Convergence (pull + slam).
  - **Herald of the Maw** (Xalatath renamed: a placeholder, since the name and model are Blizzard's; ids, files and model still need replacing):
    - Phase 1: Void Rift pools, Shadow Lunge.
    - Phase 2: opens with Call the Hollow (Mindbender adds); adds Entropic Volley.
    - Phase 3: opens with Unmaking (pull + heavy slam); adds Collapse.

**Greataxe** (two-handed axe, user request)
- New weapon type: 15 base tiers generated from the Claymore line by `tools/generate_greataxe_line.gd` (same levels/requirements, +10% damage for a slightly slower swing). It uses the pack's Double Axe model, the heavy animation family, a 2x4 inventory footprint and a 5% base crit.
- **Stance A, Earthquake** (charged, from RMB):
  - A 3m slam, then a 6m field of rough ground (`EarthquakeField`) that slows enemies on it.
  - When you leave the field or use a Warcry it ruptures for 60% of the slam's damage on everything inside. Otherwise it fizzles after 12s; at most 3 fields at once.
- **Stance B, Shatter** (charged): a crushing overhead arc that applies 3 Armour Shred. Enemies it kills burst for 40% of the blow to everything within 3m.

**Warcries** (skill-bar abilities tagged Warcry; they keep cooldowns, unlike spells)
- Battle Cry: 20% more damage (+1% per level) for 6s.
- Intimidating Shout: enemies within 8m are Intimidated for 6s, taking 20% increased damage.
- Seismic Cry: Kinetic damage within 7m and a knockback.
- Every Warcry fires `EventBus.warcry_used`, which ruptures Earthquake fields. Skill Tomes can drop all three.

**Fixes**
- An enemy projectile whose shooter died in flight errored on impact (`Projectile`); it now lands without its source.

**Tests:** new `tests/bosses/` (59 checks: each Figment boss profile, every ability kind on a live player, phases and invulnerability, fragments and sets, Reality Engine entries, both Pinnacle arenas end to end). `tests/combat/test_stances.gd` gains Earthquake, Shatter and the three Warcries. The spell-rule tests exempt Warcries. The portal test stops loot being walked up before and after the restore (the player stands beside it), a flake made likelier by more drops per kill.

---

## 2026-10-08 — v4.37: Band of Wishes, hold-to-charge stances, slower weapons, defence mods by base (user requests)

- **Mythic: Band of Wishes** (user design): a ring with no implicit whose only modifier is "Reflects the modifiers of your other Ring".
  - `EquipmentComponent._update_ring_reflections()` sets `Item.reflect_source` on every equipment change, and `Item.get_effective_affixes()` adds the other ring's modifiers and socketed jewels, so stats, resistances and unique mechanics all double up (e.g. two Seals' worth of Fire).
  - Two Bands reflect nothing. An unequipped Band is just itself.
  - Its card lists "Reflecting <ring>" and the copied lines.
  - Mythics now: Solen Vrath and the Band, equal weight.
- **Charged stances fire from RMB alone** (user: "hold right click enough then it'll happen").
  - Every charged melee stance (Rapier, Spear, Greatsword, Mace, Shock Lance, Whip, Pressure Fist) starts charging the moment RMB enters the stance, waiting for a swing in progress to finish.
  - It fires by itself at full charge. Letting go early fires a partial charge where the stance allows one; it must be held at least `StanceAttack.MIN_HOLD_TO_FIRE` (0.2s) or the stance's own minimum, so a quick tap into stance does nothing.
  - Execute still needs the full charge. LMB in a charged stance does nothing now; instant specials (Sweep, Hook, Repulse, Water Slices, Slice and Dice...) still go on LMB.
- **Attack speed:**
  - Every weapon card shows Attack Speed in attacks per second (`WeaponSpeed.attacks_per_second()`, kept out of Weapon because referencing the combat scripts from it made a preload cycle that broke the Projectile scene): swings for melee and conduits, bolts for wands, shots for ranged (fire cooldown vs cycle/draw), blue when a local mod changes it.
  - Local "increased Attack Speed" mods were display-only and now really speed up the player (`Player.get_action_speed_multiplier()`).
  - Non-gun weapons are slower:
    - Base swing 0.80s → 0.92s. Every melee and conduit type now has its own speed, from Rapier 0.95x to Greatsword 2.4x. Most types used to fall back to 1.0x, so a Halberd swung like a Rapier.
    - Bow draw 0.6 → 0.8s, Longbow 1.0 → 1.3s, Wand bolts 0.35 → 0.45s. Guns unchanged.
- **Defence mods follow the base:**
  - Armour, Evasion and Ward modifiers (flat and increased) only roll on armour or shields that have that defence. The user reported an Evasion hood rolling "increased Armor".
  - Items already rolled keep their mods.
- **Figment card:** "(no loot system yet - inert)" was still showing. Item Quantity/Rarity now read "+X%" and feed the kill's loot (v4.35).
- **Tests:**
  - `tests/combat/test_stances.gd` is driven by RMB only. The slower Halberd/War Pick/Shock Lance swings needed longer settle times. New attack-speed checks: every type has a speed, every weapon has a rate, local mods apply.
  - `tests/uniques/` gains the Band of Wishes (reflection with jewels, unique mechanics, removal, two Bands).
  - `tests/loot/` gains defence gating.

---

## 2026-10-08 — v4.36: Uniques and Mythics (user request)

- **Catalog** (`data/uniques/unique_catalog.gd`): each unique is a fixed name, flavour and modifier list on a real base of its type (`UniqueRoller.base_for()` picks the best base the drop level allows). Modifiers roll within ranges and are not Orb-craftable. Uniques can be socketed and corrupted (docs: Master v3 Section 18).
  - **From the design docs** (Section 19):
    - The Hollowed King's Mantle: Esoteric damage comes out of Mana first, with 200% overflow as Physical damage bypassing Ward; more Ward; more Esoteric damage. "Ward Threshold" isn't a stat here, so it's "more Ward".
    - Grevane's Accounting: Debt stacks (max 20) paid out as Retaliation on your next hit while standing still; 25% less damage while moving.
    - The Pale Eye: crits apply Pallid; crits on Pallid enemies deal +30%; no Ward recovery at all; +40% crit chance, +60% crit damage.
    - **Mythic** The Unmaking of Solen Vrath: a two-handed Aetheric claymore. Aetheric hits echo 40% as Entropic and vice versa, applying an enhanced (double) Unraveling; 30% reduced Maximum Life; can't be Infused; plus the **Grade Equivalent Bonus** (one grade above its base). Aetherburn isn't in the game, so Unraveling stands in for it.
  - **Placeholders in the same "build problem" style**, until the doc's dedicated Unique design session:
    - Crown of the Ninth Bell (helmet): +2 spell levels, Mana, but spells cost 50% more Mana.
    - Hands of the Last Toll (gloves): Life on kill, but no Life regeneration.
    - Stride of the Unwound (boots): more speed and more damage while moving, but no Ward recovery while moving.
    - Seal of the Lesser Sun (ring): more Fire damage and Ignite chance, but -30% Cold Resistance.
    - The Unpaid Wall (kite shield): Block, Ward on block, but 20% more damage taken from Spells.
    - Widow's Patience (crossbow): 40-60% more damage after 2s without a hit, but 25% reduced Attack Speed.
  - **Corrupted-only:** The Debt of Tharsis (Magic Find and Rarity, but 10% more damage taken). It's what the Shard's Transcendent outcome now produces; `UniquePool` was a stub that made that outcome a no-op.
  - Not built: The Cartographer of Ruin, which needs throwables (excluded from loot). Unique/Mythic jewels whose effect depends on socket location are also not built.
- **Drops:** `Loot.RARITY_WEIGHTS` gains Unique 1.5 and Mythic 0.1, against 72/22/6, and Item Rarity scales them too. An `ItemRoller` roll that lands Unique/Mythic becomes a weighted catalog pick (`UniqueRoller`), or a Rare if nothing fits. Jewels cap at Rare.
- **Mechanics** (`systems/loot/UniqueEffects.gd`, a child of Player): sums every equipped `unique_*` modifier.
  - Hit rolls get its "more" multiplier through `StatSheet.unique_damage_multiplier()` (weapons and spells).
  - On-hit effects run off `EventBus.damage_dealt`, with re-entry guarded so echo hits don't echo.
  - Incoming damage, Max Life/Ward/regen, `WardComponent.recovery_blocked`, Life on kill (`enemy_died`) and Ward on block (`hit_blocked`) are wired in Player.
  - `Ability.get_mana_cost()` now allows a negative "reduction" (more cost); it used to clamp at 0.
- **Item card:** UNIQUE/MYTHIC badge, orange modifier text, and Alt shows each ranged unique modifier's roll range (no tier). `Item.unique_id` is saved with the item.
- **Tests:** new `tests/uniques/` (123 checks: every entry builds on its base type with its text filled in, Grade bonus, drop odds, save round-trip, no Orbs or Infusion, every mechanic on a live player, corrupted Transcendent, card badges/flavour/ranges). `tests/ui_capture/shot.sh <out> uniques` screenshots four cards.

---

## 2026-10-08 — v4.35: Loot system: Item Quantity, Item Rarity, Magic Find (user request)

- **Three new stats** (`systems/loot/Loot.gd`):
  - Item Quantity, Item Rarity, and Magic Find. **1 Magic Find = +0.5% Item Quantity and +2% Item Rarity** (user's numbers; `Loot.MAGIC_FIND_QUANTITY` / `MAGIC_FIND_RARITY`).
  - The character sheet lists all three, with Magic Find already counted in the Quantity and Rarity totals.
- **Where they come from**, added together per kill (`Loot.multipliers()`):
  - **Your gear:** new modifiers. Item Rarity (14-20% at Tier 1) and Magic Find (8-12) roll on armour and accessories. Item Quantity (4-6%) rolls on accessories only. Weapons don't roll them.
  - **Jewels:** can roll Item Rarity and Magic Find.
  - **The active Figment:** its existing Quantity/Rarity mods.
  - **The enemy's rarity affixes:** `EnemyAffix.item_rarity_bonus`/`item_quantity_bonus` existed since v3.9 but were never read until now.
  - Rarity and Magic Find are suffixes, Quantity a prefix.
- **Item Quantity = more drop rolls.** A kill used to give exactly one roll through the drop cascade, and Quantity only raised the gear chance at its very end. Now each kill gets `Loot.base_drop_rolls() × quantity` rolls: Normal 1, Magic 1.5, Rare 2.5, Boss 5, +0.5/+1.5/+3 for Elite/Champion/Ascendant. A fractional part becomes a matching chance of one more roll. Each roll keeps the old one-drop odds, so Quantity scales every category (currency, Slates, Figments, jewels, gear), not just gear. Drops from one kill scatter up to 0.9m instead of stacking.
- **Item Rarity = a real weighted roll** (`Loot.roll_rarity()`), used by gear and jewel drops and the shop.
  - The old roll was `randf() * multiplier`, with Rare needing ≥1.4, so **Rares could never drop** without a ≥40% rarity Figment, and Uncommons were 10%.
  - Base weights are now Common 72 / Uncommon 22 / Rare 6. Item Rarity multiplies the Uncommon and Rare weights (e.g. +200%: Rare ~11.5%).
  - Unique has no weight yet; it's the hook for uniques.
  - Dropped Rares roll 3-6 modifiers (was 1-6).
- **Rare drops show a light beam** (`LootPickup._add_beam()`).
- Judgment calls to revisit: the rarity weights, the per-rank roll counts and the modifier ranges are invented, and live as constants in `Loot.gd` and `ItemRoller.AFFIX_POOL`. Bosses and rare monsters dropping more is new; previously every enemy got the same single roll.
- **Tests:** new `tests/loot/` (28 checks: Magic Find conversion, how the sources add up, rarity shares at x1 and x3, roll-count averaging, which gear rolls which mod, equipped Magic Find counting, the character sheet rows, Item Quantity multiplying real kill drops, scatter, the Rare beam).

---

## 2026-10-08 — v4.34: Jewels and sockets, Dunes performance (user request)

**Jewels**
- New item type `Jewel` (`data/items/jewel.gd`). Up to 4 modifiers, 2 prefix + 2 suffix (`Constants.AFFIX_LIMITS_JEWEL`; Uncommon 1+1). Drops from enemies (`Enemy.JEWEL_DROP_CHANCE` 4%, rolled before ammo) via `JewelRoller`, with the usual rarity roll: Uncommon 1-2 modifiers, Rare 3-4.
- Modifiers come from `JewelModifierPool`: 43 global modifiers taken from `ItemRoller.AFFIX_POOL` (attributes, Life/Mana, damage types, resistances, speeds, crit, ailment chance and damage, area). Judgment call on "stronger but lower bands": jewels get **3 tiers instead of gear's 5**, and the tiers are tighter. Tier 1 is 60% of gear's Tier 1 and each tier keeps 90% of the one above, so a jewel's worst roll still beats gear's worst tier, while its best stays under gear's best (sockets stack). All three numbers are constants at the top of the pool.
- Crafting works as usual: `GearModifierPool.defs_for()` hands jewels to the jewel pool, so every Orb, Brand and Edict applies. Opening is refused, since jewels have no sockets of their own.
- **Socketing** (inventory):
  - Right-click a Jewel to pick it up (gold border), then click an item, in the grid or on the paper doll, to set it. Esc or right-clicking the jewel again puts it back.
  - Ctrl+right-click an item to take its jewels back out.
  - Hand-authored equipped bases (shared resources) must be unequipped first, the same rule as crafting.
- Stored on `Item.socketed`, saved with the item. `Item.get_effective_affixes()` (own modifiers plus socketed jewels') now feeds every stat total in `EquipmentComponent` and `StatSheet`. Only the first `sockets` jewels count, in case a Corruption removes a socket.

**Socket display**
- Item art in the inventory grid and on the paper doll shows its sockets on hover (`SocketOverlay`): snake-ordered rings, with a gem in the jewel's rarity colour when filled. **Settings → Always Show Item Sockets** keeps them on. A jewel with no art yet draws as a gem.
- Item cards no longer show the socket row unless a jewel is socketed. The main card folds jewel modifiers into the explicit lines (same stat sums into one line). **Alt** lists the explicits on their own, then a "Socketed (n/m)" section with each jewel modifier's range and tier.

**Dunes performance** (user: unplayable with 64 enemies)
- Measured with a new windowed probe (`tests/perf/perf_dunes.tscn`) on the real GPU: 3-4 fps with 64-80 enemies. Rendering wasn't the problem (hiding every enemy changed nothing; pausing them gave 145 fps).
- **Root cause:** the dune mounds and edge ridges collided as convex hulls of a 24x10 sphere mesh. A capsule's `move_and_slide` against one cost ~2.5 ms (the floor costs ~20 µs). Packs spawn on the mounds, so physics took 30-45 ms per tick, and Godot then ran several ticks per frame to catch up. A coarse 42-point hull was still ~450 µs. Mounds and ridges now collide as a sphere cap fitted to the part above the ground (`TerrainBuilder._add_ellipsoid`); the visible mesh is unchanged. This change alone took it from ~3 fps to ~40 fps with 82 enemies.
- **Enemy animation LOD** (`EnemyAnimationController.lod_step()`): the AnimationTree is advanced by hand.
  - Every frame within 20m of the camera, every 2nd frame to 45m, every 4th beyond.
  - Frozen while off screen or past the draw distance.
  - Attack, hit, stagger and death states, and pending triggers, always run at full rate, because `is_attack_locked()` waits on the attack clip.
- **Draw distance** (`DrawDistance`): enemy models stop drawing past 95m. Map props stop at 60m if small (<2.5m) or 100m if medium (<6m); large props are never culled.
- Idle enemies standing on the ground skip `move_and_slide()`.
- Result: 65 enemies on the Dunes ran at ~114 fps (vsync off, RTX 2070 SUPER), up from ~3-4.
- About "unloading textures": textures and meshes here are shared resources loaded once per map, so unloading them by distance would mean reloading (and hitching) as you turn. Culling what's drawn and simulated is the part that costs frame time, and it's what this change does.

**Tests:** new `tests/jewels/` (46 checks: rolls and limits, tier bands, Orbs on jewels, stats from socketed jewels, save round-trip, socketing through the inventory and doll, card main/Alt split, the hover/setting overlay, the animation LOD steps and enemy draw distance). `tests/ui_capture/shot.sh <out> sockets` screenshots the socket overlay and a socketed card.

---

## 2026-10-07 — v4.33: Celestial-instrument UI (user request)

Mocked up first (`tests/ui_mockup/`, iterated with the user: skills grouped in one plate, full-width XP bar, 10% bigger globes, Ward as a lattice on the right of the Life globe), then rolled out to the real UI.

- **Style module** `ui/theme/AetherStyle.gd`: palette (smoked glass, aged gold, cyan for Aether), fonts and shared drawing helpers (diamonds, plates, dividers, tick rings, clock dials, gem-cut tiles).
- **Fonts** (bundled in `assets/fonts/`, SIL OFL, user-approved download from Google Fonts): Cinzel for titles and labels, EB Garamond for body text (Cinzel is capitals-only, so too tiring for mod lines), Rajdhani for numbers. System fonts are only a fallback if a file is missing.
- **Project theme** `ui/theme/aether_theme.tres`, set as `gui/theme/custom` and generated from `AetherStyle.build_theme()` by `tools/build_ui_theme.gd`. A runtime `root.theme` was tried first and did nothing, because theme inheritance stops at CanvasLayer and every screen sits on one.
- **HUD**:
  - Life/Mana globes keep the animated liquid shader inside a gold tick ring.
  - Ward is a shimmering crystalline lattice covering up to 45% of the Life globe from the right. It replaces the old liquid strip.
  - The four skills sit in one plate of gem-cut tiles with clock-dial cooldowns, dimmed when you can't afford them.
  - The XP bar runs edge to edge with notches and a level diamond.
  - There's a stance medallion, an engraved weapon plate (name, icon, set, gold), and gold-framed enemy and boss bars.
  - Also restyled: the crosshair ring, damage numbers in the number font, and glass status chips.
- **Item cards**: engraved plate with the rarity on a gem in the top border. The frame is gold, or red when you don't meet the requirements. Sections are split by diamond dividers. "Label: value" lines become dotted-leader rows; mods and flavour text are centred.
  - Weapons show their selected stance inline. The effect line is generated from the stance's data (`StanceInfo.effect_line()`, e.g. "Charge 1s, 300% weapon damage in a 2.5m area") with the cooldown on the right. Alt shows every page with its description.
- **Screens**:
  - Every full-screen menu draws on `AetherStyle.SCREEN_LAYER` (10), above the HUD. The HUD and ability bar hide while any menu, the pause screen or the death screen is open (`AetherStyle.menu_open()`); before this the bottom HUD drew over the inventory.
  - `AetherStyle.style_screen()` turns "...Title" labels into gold serif headings and deepens the veil. `wrap_in_plate()` frames the Character, Pause, Map, Shop and Death screens.
  - Inventory, Abilities and Shop slots are dark glass with rarity or element borders instead of flat colour fills. Stat values use the number font. The Fate Board grid and Map use gold lines.
- **Tooltips follow the cursor** (`TooltipFollow` autoload, from the previous commit).
- `tests/ui_capture/` screenshots real UI states in the Hub (`shot.sh <out.png> <hud|inventory|character|abilities|fateboard|map|pause|card>`).

---

## 2026-10-07 — v4.32: Combat, inventory and stance pass (user request)

**Spells**
- Cooldowns removed from every spell except Blink (3s) and Purge (6s). Mana is the limiter now, plus a 0.3s shared cast recovery (`Ability.base_recovery_time`, which was previously unused) so a key can't fire every frame. Slate auto-cast needed its own 2s floor, because it fires whenever the spell's cooldown is ready, and with no cooldown that would be every frame.
- Flame Jets channels until the key is released or Mana runs out (drain raised to 20% of cost per 0.15s, about 18 Mana/s). The 1.8s duration only applies to Slate auto-cast now.
- Limit spells replace their oldest instance instead of failing ("Limit reached" is gone). Black Hole (1), Flame Wall (2) and Caltrops (3) gained the Limit tag so spam without cooldowns stays bounded. Instances are tracked in a `spell_limit_<id>` group; group order is tree order, so the first one is the oldest.

**Status effects**
- Ailments (Ignite, Bleed, Chill, Shock, Electrocute, Unraveling, Pallid, Scorch) now roll to land: `Ability.status_chance` per spell (10-50%, higher where the status is the spell's point, lower for fast tickers like Flame Jets) plus the existing "+% chance to cause X" gear mods. Those mods had been rolling on gear but nothing read them. Increased duration, increased damage (Bleed now too) and "chance to ignore Ailments" are wired the same way. Weapon hits can now proc ailments purely from gear chance. Stance riders that aren't ailments (Armor Shred, Suppressed, Slow, Entangle, Guard Break) still always land. Whip Crack's Bleed and Repulse's Electrocute roll 50% base.
- To compensate: Ignite 50% -> 90% of the hit over its duration, Bleed 60% -> 100%, Shock +20% -> +25%, Scorch 6% -> 8%/stack, Chill slow 30% -> 35%, Unraveling +25% -> +30%, Electrocute 0.8s -> 1.0s.
- DoT ticks now show (smaller) damage numbers. Previously `take_damage(is_dot)` suppressed them entirely.

**Hitboxes, headshots, Ward**
- Every enemy used Enemy.tscn's 1.9m capsule regardless of model. The golems are about 3.2m tall, so anything above the waist missed. `Enemy._fit_body_to_model()` now sizes the capsule (height = model top; radius from width, capped at 0.9m so big units fit through doorways), the HeadZone, and the overhead markers/health bar/damage numbers from the model's rest-pose bounds. The shared capsule and sphere sub-resources are duplicated first, otherwise resizing one unit would resize every unit.
- The "can't hit golems with Entropic Decay" report: the spell was landing. The golem's 25% Ward soaked the first ~35 damage, and Ward hits only showed a half-transparent number while the health bar didn't move. Ward now has a blue strip above enemy and boss health bars, and Ward hits show in Ward blue. AoE range is also measured to the body's edge (`Enemy.distance_to_body()`) rather than its origin, so big units at the rim are included.
- Headshots: +10% (was 25%). Melee checks whether the crosshair ray passes through the head; projectiles check where they were when they struck the body. The old check (attacking Area3D overlapping the HeadZone) was area-overlap-based, which made melee headshots near-random.

**Feel and stats**
- Baseline melee swing is about 30% slower (0.62s -> 0.8s before weapon weight, with higher floors), and semi-auto fire is 0.4s -> 0.5s. Full-auto rates are unchanged.
- Aether Tolerance is Slate-only (`CraftTarget.uses_tolerance()`). Gear rolls none and crafts freely.

**Stances**
- `StanceBehavior.cooldown_seconds`: charged/instant melee specials (3-8s) and the ranged bursts Fan the Hammer, Rain of Arrows and Pump Brace recharge between uses. Held stances, aim modifiers and conduit spell pages have no cooldown. A special on cooldown is refused (an early press flashes the icon red); a ranged burst on cooldown fires a normal aimed shot instead.
- New bottom-right stance icon (`StanceIndicator`, replacing the bottom-left text): name, page letter, RMB hint and a radial cooldown sweep.
- Wands sling across the body and back on alternate shots (`WAND_SLING`), for both bolts and spell casts. Previously a wand bolt played no animation at all.

**Inventory and UI**
- Right-click equips (left-click does nothing but drag). Right-click a Brand to activate it (red border); right-click an Orb/Edict/stone to pick it up (gold border), then click an item (grid or paper doll) to use it. Hovering shows the Orb preview in the status line. The K crafting screen is removed. Its Figment empowering moved to right-click on a Figment.
- Brands had no descriptions apart from Prefix/Suffix/Preservation. All 18 tag Brands now have one, and currency gets a proper tooltip card with stack size and usage hint.
- The inventory's stats column is hidden until C. C with the inventory open toggles it, and opening the inventory from the Character screen keeps it. The Character screen no longer pauses and refreshes twice a second.
- Item cards on Alt: the weapon's stance(s) with descriptions, and every rolled mod shows its roll range right after the number plus its tier: "+23(20-25) Strength  [Tier 1]". The main card still hides tiers.
- Hub colonnades turned 90 degrees so their open side faces the centre platform. The model opens along its local +X.

**Tests**: new `tests/combat_pass/` (limits, chance rolls, golem body/headshots, AoE edge, Flame Jets, cooldown audit) and a stance-cooldown check. Existing mechanic tests force `status_chance = 1` or gear chance 100% so they keep testing the mechanic, not the roll. Tolerance tests moved to Slates. The inventory bounds test now derives from the grid and footprint size.

---

## 2026-10-07 — Docs: public README, CREDITS, first release

- `README.md` is now a short player-facing page (download, features, controls, building, credits). The old system-by-system reference moved unchanged to `DEVELOPMENT.md`, apart from replacing its stale arm-rig section with the v4.24 viewmodel and adding Reload/weapon-swap to its controls table.
- `CREDITS.md` lists every third-party asset and its creator, with a notice that all of them are placeholders to be replaced.
- First GitHub release, v0.1.0, with Windows and Linux builds.

---

## 2026-10-07 — v4.31: Caster (conduit) stances (user request)

Merged with the v4.24 viewmodel rebuild: stance attacks now play its clips (`PlayerArmRig.Attack` kinds via the `kind` release param) instead of the removed `PoseSet` poses, charging and stances use its guard pose, and the raised shield (v4.26) drives its guard (`set_guard`) instead of the removed `ShieldSocket` disc. Strike camera kicks alternate sides instead of following a pose's direction.

Patch v3.4's Caster Stance System with Patch v3.6's per-line behaviour, in the new `CasterStance.gd`. Stance A is the main-hand conduit's, stance B (Hold X) the offhand conduit's, falling back to the main hand's. A conduit's stance replaces the weapon stance; with a non-conduit main hand, page A keeps the weapon's own stance.

- **Spell Library** (Wand 1, Athame 1, Grimoire, Tome, Fetish): holding RMB swaps keys 1-4 to the **Stance Page**, four more spells. The ability bar shows the page while it's active. The Abilities screen has an "Equip to: Ability Bar / Stance Page" switch and a second row of four slots; they're saved with the loadout. Esoteric-tagged lines (Athame 1, Grimoire 1, Fetish 2) only cast Esoteric spells from the page, Tome 2 only Elemental.
- **Page modifiers:** Grimoire 2 Dark Knowledge applies page spells' statuses twice; Fetish 1 Status Amplifier makes them last 50% longer; Fetish 2 Pale Focus always applies **Pallid** (new status: enemies deal 20% less damage for 4 s; Master v3's "reduced damage dealt").
- **Unleash** (Staff 1: 3 copies, Wand 2: 2): an Unleashable spell cast in stance fires that many copies - aimed spells fan out 8 degrees apart, targeted ones land 2.5 m apart across the target. Mana is paid per copy; one cooldown. Unleashable: Cinder Lance, Thunder Javelin, Spark, Winter's Eye, Comet, Stormcall (the doc names none; these are the aimed and single-target ones).
- **Stance Buff:** Talisman 1 +25% spell damage while held; Athame 2 +30% to Esoteric spells; Talisman 2 restores 8% of max Ward per cast.
- **Mana Stars** (Spell Gauntlet 1): in stance, each LMB fires a Mana Star from the gauntlet's damage and infusion, scaled by Spell Power, for 4 Mana.
- **Battlemage:** Staff 2 strikes at 4.2 m reach when RMB goes down; Spell Gauntlet 2 punches on LMB in stance, and a punch that lands sends a free Mana Star after it.
- **Wands** fire energy bolts on LMB (v3.4: "Fires ranged energy bolts") instead of swinging.
- **Rod** stays passive (v3.6: "no stance behaviour").
- **Data fixes:** Wand 2 had no copy count (now 2, below Staff 1's 3 - "highest copy count of any Conduit"). Grimoire 2 and both Fetish lines were plain spell libraries; they now carry their page modifier (`Weapon.spell_page_modifier`). Talisman/Athame buffs are named per line (`Weapon.stance_buff`). `tools/generate_conduit_lines.gd` writes both.
- Spells take a per-cast `extra_more` damage multiplier; a cast in stance uses a copy of the spell carrying the stance's changes.
- Behaviors tab and the HUD stance readout describe conduit stances.
- All numbers except the copy counts' ordering are placeholders.
- `tests/combat/test_caster_stances` (28 checks) uses the real conduit items.

---

## 2026-10-07 — v4.30: Ranged aim stances (user request)

Every ranged stance in Patch v3.4's table, applied while RMB aims, on top of the existing aim bonus (1.4x damage, half spread). Numbers are on each `RangedStanceBehavior` (new "Aim stance" group); `PlayerRangedAttack` applies them.

- **Stance data replaced:** the 27 generated per-line files (`gen_ranged_*.tres`) gave each line a stance round-robin, so e.g. Service Pistol line 1 was Kiting Shot. Removed with their generator (`tools/generate_ranged_stances.gd`); there is now one file per weapon type, matching the doc (`ranged_<type>.tres`), plus `Shortbow_b`/`Longbow_b`. Shortbow and Longbow exist now (the generator predated them) and get both of their doc stances; Hold X switches as for melee.
- **Service Pistol - Steady Aim:** a quarter of the aimed spread and double crit chance for the shot.
- **Revolver - Fan the Hammer:** one press empties the cylinder, a shot every 0.09 s with 5 degrees of spread, then the reload starts.
- **Machine Pistol - Suppression:** each hit adds a stack of **Suppressed** (-8% move speed per stack, up to 5, 3 s).
- **Submachine Gun - Full Auto Burst:** 1.4x fire rate; 4 hits on one enemy within 1 s interrupt and stagger it.
- **Loaded Shotgun - Point Blank:** up to 1.8x damage at 2 m, falling to 1x at 10 m.
- **Pump Action Shotgun - Brace:** plants your feet (rooted). The first shot in stance hits every enemy in a cone of twice the hip-fire spread (32 degrees each side, 12 m) for the full shot's damage. "Negates self-knockback" has nothing to act on - no shot pushes the player.
- **Shortbow A - Rapid Fire:** an arrow every 0.15 s, skipping the draw, at 0.5x each. **Shortbow B - Kiting Shot:** full speed while moving away from where you aim.
- **Longbow A - Snipe:** 2.5x and pierces every enemy in line. **Longbow B - Rain of Arrows:** 0.7 s after release, three volleys fall on a 3.5 m circle where you aim, 0.6x each.
- **Lever Action Rifle - Marksman:** damage builds to 2x over 1.5 s of aiming; firing resets it.
- **Bolt Action Rifle - Breath Control:** rooted; the shot passes through one enemy. "Removes damage falloff" has nothing to act on - there's no falloff.
- **Machine Gun - Dig In:** rooted, 2.5x fire rate, under a third of the spread (no recoil system exists, so spread stands in).
- **Battle Rifle - Tracer Round:** a hit marks the enemy (**Marked**, 4 s) if nothing is marked; your shots deal +35% to it.
- Crossbow isn't in the doc's table, so it aims without a stance mechanic.
- Projectiles gained `pierce`, `damage_modifier`, `on_hit` and `cosmetic`. `roots` moved to `StanceBehavior` so ranged stances can root you.
- The HUD readout now shows ranged aim stances ("Aim - Snipe"), and the Behaviors tab lets you pick the bows' stance.
- Numbers not in the doc are placeholders; the doc gives only Tracer Round's 4 s.
- `tests/combat/test_ranged_stances` (31 checks) fires every stance through real input.

---

## 2026-10-07 — v4.29: Remaining melee stances, batch 3 (user request)

Every melee stance in Patch v3.4's table now has its mechanic, except Pressure Fist Stance B (not designed). These fire on the LMB press in stance (`StanceAttack.try_instant()`); numbers are on each `MeleeStanceBehavior` (new "Instant stance" group).

- **Cutlass A - Water Slices:** the swing throws a water slash that flies 12 m at chest height, piercing up to 3 enemies and stopping at walls. Each hit deals 40% of its damage again as Cold (Gain As, doc). Replaces the old version, which added the Cold to a normal melee hit.
- **Halberd A - Sweep:** a 270 degree arc (everything but the 90 degrees behind you), 3.4 m, full damage to up to 8 enemies, 1.3x, extra knockback.
- **War Pick A - Armor Pierce:** 1.4x and ignores Armor entirely; each hit adds a stack of the new **Armor Shred** (-15% Armor per stack, up to 5, 6 s).
- **War Pick B - Hooking Strike:** a 4.5 m hook that drags the target to just in front of you and interrupts its attack.
- **Whip B - Entangle:** roots the first enemy in line within 6.5 m for 2 s (doc). No damage; it can still attack. A green ring marks it.
- **Shock Lance B - Repulse:** pushes every enemy within 4 m away and Electrocutes them. No damage (doc doesn't give any).
- **Dagger A - Slice and Dice:** one press is a 5-hit flurry at 0.45x each; if it completes, the last hit is 2.5x. Leaving stance mid-flurry ends it without the finisher.
- **Dagger B - Stealth:** while the stance is held and you move no faster than 3.5 m/s (the stance itself slows you to 55%), enemies only notice you at 35% of their normal range. Your first attack from stealth is 2.5x; it then needs the stance re-entered. The HUD stance readout shows "(hidden)". Already-alerted enemies keep chasing.
- Enemies now take an `ignore_armor` flag and read `get_armor_multiplier()` from their status effects; Entangle sets their move speed to 0.
- Numbers not in the doc are placeholders: every damage multiplier, range and count above except Water Slices' 40% and Entangle's 2 s.
- `tests/combat/test_stances` now 68 checks, covering every stance in this batch. The "no special stance" fallback check moved from Dagger to Saber.

---

## 2026-10-07 — v4.28: Held defensive stances, batch 2 (user request)

The Patch v3.4 stances that work for as long as RMB is held. All values are on the weapon's `MeleeStanceBehavior` (new "Held stance" group); `StanceDefense.gd` applies them.

- **Greatsword B - Guard:** negates 80% of every incoming melee hit (doc), from any direction. Projectiles and spells are untouched. Enemy melee hits now say they're melee (`Player.take_damage(..., is_melee)`).
- **Mace B - Fortify:** roots you - no walking, dashing, sliding or jumping - and cuts all incoming damage by 40% (doc says "significant"; 40% is a placeholder). A ring on the ground shows it.
- **Spear B - Phalanx:** a barrier in front of you (70 degrees either side) soaks hits until its pool - 40% of max life - is empty; overflow and anything from the sides or behind gets through. Refills over 4 s after 3 s out of the stance. A faint wall low in your view while it holds; a bar under the crosshair shows the pool.
- **Halberd B - Brace:** roots you. An enemy that comes within 2.6 m in front, or starts an attack while there, is struck for 1.2x Piercing damage, interrupted and staggered (25 Composure). Once per enemy per 1.5 s.
- **Rapier B - Ready Parry / Cutlass B - Parry Ready:** already worked through the parry window multiplier; Rapier's raised from 2.0x to 2.5x ("significantly wider"). Cutlass stays 1.6x.
- `tests/combat/test_stances` now 42 checks: Guard's 80% on melee only, Fortify's reduction and root (dash included), Phalanx front/back, drain, overflow and refill, Brace strike, stagger and one-per-approach, and both parry windows.
- Note for later: an enemy's health component resets to full one frame after it spawns, so damage in that first frame is lost. Not hit in normal play; the tests spawn enemies out of range first.

---

## 2026-10-07 — v4.27: Charged stance attacks, batch 1 (user request)

Stance A for seven weapons, per Patch v3.4's melee stance table. In stance (hold RMB), **hold LMB to charge and release to fire**; letting go of RMB, getting stunned or raising a shield cancels the charge. A bar under the crosshair shows the charge (dim until a stance that needs a full charge is ready, white when full), and the HUD's stance readout now names the stance. Every number is on the weapon's `MeleeStanceBehavior` resource (new "Charged attack" group); `StanceAttack.gd` decides what each stance does on release.

- **Rapier - Charged Thrust:** lunge 1.5 m (under 0.3 s) up to 4 m (0.6 s), linear between - the doc's numbers - then a 1.8x thrust (v3.3's charged thrust value).
- **Spear - Lunge:** 2.5 m up to 6 m over 0.8 s, 1.4x-2.0x damage; a full charge recovers 1.8x slower ("full charge sends further but has longer recovery").
- **Greatsword - Execute:** must reach the full 1.0 s charge; releasing early just lowers the blade. Slams a 2.5 m radius 1.8 m ahead for 3.0x.
- **Mace - Overhead Slam:** roots you while charging (v3.3). 2.2 m slam, 1.4x-2.4x, and an aftershock at the same spot 1.5 s later for the same damage again (doc).
- **Shock Lance - Discharge:** a Lightning shockwave runs along the ground (over slopes, stops at walls), 6 m up to 12 m, 2 m wide, 0.6x-1.8x.
- **Pressure Fist - Pressure Blast:** 3.5 m cone in front, 1.0x-2.0x, 4x stagger (Composure) damage, and launches enemies up and back. New `pressure_fist_stance_a.tres`.
- **Whip - Crack:** 6.5 m narrow strike at the first enemy in line, 1.6x; applies **Bleed** and interrupts the target's wind-up or strike.
- **Bleed** (new status): Physical DoT, 60% of the hit over 4 s, ignores Armor (Patch v3.2: "Bleed is the exception").
- Enemies can now be interrupted (`Enemy.interrupt_attack()`) and knocked upward (`apply_knockback` with a Y component).
- Stances without a charged attack (Dagger, Cutlass, War Pick, Halberd, every page B) keep the old instant special on LMB.
- Distances, charge times and multipliers not given by the doc are placeholders.
- `tests/combat/test_stances` (25 checks) drives each through real input: lunge distances, Execute's full-charge rule, area hits and misses, Mace root and aftershock, shockwave lane, blast launch and stagger, Crack's Bleed and interrupt, cancel on RMB release, and the instant-special fallback.

---

## 2026-10-07 — v4.26: Raised shield, player Composure, Behaviors tab (user request)

- **Raise Shield:** with a shield equipped, holding RMB raises it instead of entering the weapon stance (Master v3, Active Block). Any hit within 75 degrees of where you're facing is fully negated, melee, projectile or spell; DoT ticks still land. You can't attack and move at 60% while it's up. The old passive block roll is skipped while the shield is raised.
- **Player Composure:** stands in for the doc's Stamina until that exists. A bar under the crosshair shows while blocking and while refilling. Holding the shield drains 5/s; each blocked hit costs 8 + 60 x (hit / max health). At zero the guard breaks: shield drops, 1 s stun ("Guard Broken" status), and it can't be raised again until Composure is back to 30%. Refills at 40/s after 4 s without blocking (the doc's delay). Parry +25, riposte +15, kill +5. Max is 100 + the gear "+X Stamina" suffix, which had no effect until now. All numbers are first-pass placeholders.
- **Behaviors tab:** Equipment / Behaviors tabs at the top left of the inventory's paper doll. Behaviors shows the main-hand weapon's two stances (names and descriptions from Patch v3.4), lets you pick which one RMB uses, and for a shield, whether RMB raises it or uses the weapon stance. Both choices are saved. The stance descriptions are the design; most stances still have no mechanics behind them.
- **HUD stance readout:** it was positioned off the top of the screen (anchored without its offsets moving), so the A/B readout from v3.4 was never visible. Now at the bottom left, showing the stance name, or "RMB - Raise Shield".
- `Player.is_input_blocked()` no longer counts a headless run as blocked (headless can't capture the mouse), so tests can drive input.
- `tests/combat` now 27 checks, including raising, frontal-only blocking, attack lockout, guard break, stun and the Weapon Stance setting.

---

## 2026-10-07 — v4.25: Combat and movement feel (user request)

"Melee strikes are a bit too fast on smaller weapons and don't feel as punchy."

- **Light weapons slower:** Dagger 0.75 -> 1.05, Rapier 0.65 -> 0.95, Gauntlet 0.55 -> 0.9 swing-duration multiplier. A Dagger jab went from 0.28 s to ~0.42 s. Each phase now has a floor (0.15 / 0.075 / 0.19 s) so attack speed can't blur a swing into a flicker.
- **Swing shape:** base timing 0.22/0.16/0.24 -> 0.25/0.12/0.25 - longer anticipation and recovery around a shorter strike. (The old rig's ease-in strike and follow-through pose from this entry were dropped when merging over the v4.24 viewmodel rebuild; its clips now carry the swing's look, timed to these phases.)
- **Hits land on contact:** the sweep used to run from the first Strike frame, while the blade was still at the wind-up pose, so the hitstop froze it before it had moved. Hits now register from 60% of the Strike onward.
- **Impact scales with weight** (`_swing_weight()`: weapon duration multiplier, x0.8 jab, x1.4 charged): hitstop (longer on crits and kills), a directional camera kick that follows the swing, enemy knockback, and a small forward lunge into every strike. Enemies flash white on hit. Bosses take a quarter of the knockback.
- **Hitstop overlap fix:** a second hitstop (e.g. a kill right after a hit) no longer gets cut short by the first one's timer.
- **Movement:** acceleration instead of instant velocity (quick to start, a short skid to stop), reduced air control that keeps momentum, 0.1 s coyote time and 0.12 s jump buffering. Dash and slide now blend back into running speed instead of snapping to it. Camera dips on landing, scaled by fall speed; head bob follows speed.
- `tests/combat` (16 checks) covers swing timing and floors, the contact window, hitstop recovery, knockback, acceleration and the lunge.
- Known, pre-existing: `tests/inventory` fails its two out-of-bounds checks since the v4.23 14x7 grid change (fails on v4.23 as well).

---

## 2026-10-07 — v4.24: First-person viewmodel rebuild (user request)

The old viewmodel rendered weapons tiny and far off near screen centre (the model sat ~0.4 m from an invisible 3-bone arm's pivot, so swings rotated it through empty space), had no hands, and most weapon types fell back to a flat grey box. Replaced:

- **`WeaponModelLibrary`** (`entities/player/viewmodel/`) builds a model for every weapon type. Pack models now cover Claymore, Shortsword, Saber, Cutlass, Athame, Rapier, Mace, War Pick, Spear, Shock Lance, Halberd and Crossbow as well as the original four. Guns, bows, whips, wands, gauntlets, off-hand foci (Rod/Tome/Grimoire/Fetish/Talisman) and shields (by base: buckler/kite/rune/tower/pavise/great/spiked/warded) are built from primitives, with damage-type colour on the glowing parts.
- Grip points were **measured from each pack mesh's width profile** (guard = widest slice, handle = the narrow run past it). The model origins sit at the guard or the head, which is what put the greatsword's hands on the blade in the first pass.
- **`PlayerArmRig` rewritten** as a keyframed viewmodel: gloved hands and sleeves, a second hand on two-handers' second grip, off-hand items in the left hand, and both fists for gauntlets. Poses are "hand position + tip direction + face direction", so clips stay readable.
- **Per-family attack clips** (blade, heavy, thrust, blunt, spear, halberd, staff, whip, fist, wand), with separate light/heavy/charged moves: diagonal and horizontal slashes, overhead chops, stabs, lunges, backhands, pole jabs/drives, a whip crack, alternating jabs, hooks and uppercuts. They're timed to `PlayerMeleeAttack`'s phases, so the impact pose lands when hits turn on, and the clip freezes during hitstop.
- **Ranged:** recoil kick + muzzle flash/light, reload animation (tilt-in, off-hand to the mag, or the free hand bringing one up for pistols), and a drawn bow with a live string and nocked arrow that snaps on release. Right-click aims down sights.
- **Feel layer:** mouse-lag sway, figure-eight walk bob, breathing, sprint tuck, jump/landing dip, equip raise on weapon swap, a hit jolt, and a cast gesture with a glow in the free hand on every spell. Melee right-click raises a guard, or the shield if you have one.
- `PoseSet`/`play_attack_swing()` and the per-weapon pose tables in `PlayerMeleeAttack`/`PlayerRangedAttack` are gone; callers use `play_attack(kind, windup, strike, recovery)`. The old `ShieldSocket` disc and placeholder blade box are removed from `Player.tscn`.
- **Not changed:** swing durations. Only Dagger/Greatsword/Rapier/Staff/Gauntlet have duration multipliers, so e.g. a Claymore still swings at the default speed. That's a balance call, not an animation one.
- `tests/viewmodel/capture_viewmodel.tscn` renders contact sheets of weapons across an attack (needs a window, not `--headless`; `grid.sh` wraps it).

---

## 2026-10-07 — v4.23: Gear sizes after reload, bigger inventory, layout (user request)

- **Shields shrinking to 1x1 after a reload:** `ItemSerializer` never saved `base_line_id`, which is what gives a shield its inventory size, so every saved shield came back 1x1. It also dropped item level, requirements and a shield's evasion/ward. Loading now rebuilds a rolled item from its base (`<base id>_rolled_N` -> `data/*/instances/<base id>.tres`) and applies the saved values on top, so existing saves are repaired too; base line, item level and shield evasion/ward are now saved as well.
- Footprint audit: every rollable base type resolves to a footprint table entry (only the unrolled throwable bases don't).
- **Inventory 12x6 -> 14x7.** Older saves grow on load (`GridInventory.grow_to()`); items keep their positions.
- **Inventory screen:** the grid now sits under the paper doll on the right (PoE-style). The doll is taller (430 px) with larger slots; slots with item art show just the icon, as the grid does.

---

## 2026-10-07 — v4.22: Crafting stones are stackable currency (user request)

Shard of Tharsis, Infusion Stone and Shrivening Stone were one-per-cell `Item`s; they're now currency stacks like the Orbs (`StringName` ids, 1x1, up to `MAX_STACK` per cell), with names and descriptions in `currency_text.tres`.

- Enemies drop them as currency pickups; the Crafting screen's "Stones & Shard" rows read the stack counts and spend one on a successful use.
- Old saves: `GridInventory.as_currency_if_consumable()` turns any stone still stored as an Item into its currency stack on load (and on any `add`/`place`), so existing shards merge into one stack.
- Removed the three `data/consumables/instances/` Item resources.
- `tests/items` covers stacking and old-save conversion (20 checks).

---

## 2026-10-07 — v4.21: Scorch, item tags, selling (user request)

- **Scorch** status effect: +6% Fire damage taken per stack, up to 5 stacks (30%), 4 s, each application refreshes all stacks. Ignite ticks are Fire, so Scorch amplifies them too. Applied by Flame Jets (every tick of contact, per the Master doc), Flame Wall (every tick standing in it, per Patch v3.1) and Cinder Lance. Patch v3.2 had removed Scorch as a universal status; it is back on request.
- **"Helmet" mislabel:** Figments, Skill Tomes, ammo and crafting currency are `Item`s that never set `equip_slot`, and slot 0 is HELMET - so they were labelled Helmet, took the helmet footprint (2x2) and could be routed to the helmet slot. New `Item.is_equipment()`; non-gear items are now typed `currency` / `figment` / `skill_tome` (1x1), labelled Currency / Figment - Tier N / Skill Tome, and `EquipmentComponent.equip()` refuses them.
- **Selling:** the Gear Shop lists everything in your carried inventory under "Sell from your inventory" - 5 / 12 / 30 / 75 / 150 Gold by rarity (Common to Mythic).
- `tests/items` (22 checks); Scorch checks added to `tests/spells` (46).

---

## 2026-10-07 — v4.20: Spell pass, part 2 (user request)

Covers the spells the v4.19 pass only smoke-tested.

- **Frost Armor:** ice shards now circle the player while it's active (visible at the bottom of the view), with a ring on cast. Retaliation is now a burst: every enemy within the spell's radius takes the hit (always including the attacker), and it can fire at most every 0.5 s so a pack swinging together triggers one burst, not one per enemy.
- **Thunder Sweep:** bolts now hug the ground, riding over slopes and stopping only at walls, and travel the spell's radius (raised from 5 to 8) instead of 36 m.
- **Projectiles (Cinder Lance, Thunder Javelin, Thunder Sweep):** enemies along each step are now hit by ray, so fast bolts can't skip past an enemy between frames. Bolts are coloured by their damage type; they were always the default colour because the colour was set before the type.
- **Flame Jets:** no longer burns enemies through walls.
- **Inferno:** the column was much narrower than the area it damages; it's a bit wider and a ring now marks the full reach.
- **Caltrops:** visible spikes scattered over the field (it was a flat disc), fading out when it expires.
- `tests/spells` now covers 18 of the 20 spells (41 checks). Blink and Purge are only smoke-tested.

---

## 2026-10-07 — v4.19: Spell pass (user request)

"They don't all behave as they should" - each spell checked against its description.

- **Comet / Meteor:** damage lands on impact, not on cast. Comet deals 2.5x to Chilled/Frozen enemies.
- **Stormcall:** full damage in a 2.5 m core, then forking arcs to the nearest enemies in range for 60% (two forks, plus one per enemy in the core).
- **Static Discharge:** each enemy hit arcs on to the nearest enemy outside the burst for 50%.
- **Ice Pulse / Entropic Decay / Static Discharge:** hits ride the expanding ring instead of landing all at once.
- **Black Hole:** pulls through movement (`Enemy.apply_pull`) instead of setting positions, so walls stop it.
- **Flame Wall:** the Ignite on entry did zero damage; it now rolls real damage.
- **Winter's Eye:** hovers at the target and detonates (2x, with a ring) at the end of its duration; icicles are visible shards spiralling off the orb.
- **Cinder Lance / Thunder Javelin / Thunder Sweep:** stop at walls and floors; Javelin is the fast one (42 m/s).
- **Flame Jets:** a fire stream VFX. **Blink / Purge:** a ring flash.
- **Spark:** kept the requested 0.15 s re-hit; lowered damage to 1.5-2.5.
- New `LightningArc` effect and `tests/spells`.

---

## 2026-10-06 — v4.18: Tornado VFX (user request)

The Tornado was one translucent cone, upside down (wide at the ground). Now: two lathed funnel shells (`tornado_funnel.gdshader`) narrow at the base and flaring up, with spiralling wind streaks and a serpentine sway that grows with height; rocks and dust carried round by a spinning node (local-coord particles) spiralling up and outward; a churning dust ring at the base left behind as it moves; a dark scoured patch underneath; fade in and out. Gameplay (seek, ticks, limit) unchanged.

Gotcha: in the Compatibility renderer, billboard particle materials drew dead particles as a full-size black disc at the emitter; `billboard_keep_scale = true` fixes it.

---

## 2026-10-06 — v4.17: Storm title background, Hub nebula sky (user request)

- Title background rebuilt (`MainMenuBackground.gd` + `menu_*` shaders): storm sky with warped clouds, silver-lined edges and a haloed moon (beams toned down on request); layered ridges with moonlit rims and mist; a lake with a glittering moon path and rain ripples; a Dalaran spire on a crag; two rain layers; forked lightning bolts synced to the thunder that light the clouds, lake and ridges; slow camera drift.
- Bolt was invisible at range: the sky sphere used `depth_draw_never`, which moves a material into the transparent pass, where the sphere (centred near the camera) sorted after the bolt and painted over it. The sky now uses normal depth.
- Hub: `nexus_nebula.gdshader` on a sky sphere - a nebula band (3D noise, no seams) arcing across the void with dust lanes and bright cores, a second violet cloud, and stars crowding into the band.

---

## 2026-10-06 — v4.16: Main menu overhaul (user request)

Left-column title screen over the animated background: dark gradient, large gold title, text buttons that turn gold and slide on hover with a staggered fade-in, fade from black, gold-framed Settings/About panels, version tag. Menu and Hub music raised from -10 to -5 dB.

---

## 2026-10-06 — v4.15: Memory Nexus Hub, LOD fix (user request)

The user asked whether the Hub could look like Path of Exile's Synthesis
Memory Nexus (three reference screenshots) and then to "make this the best
looking piece possible."

- Built `levels/hub/MemoryNexus.gd` + five shaders (`nexus_*`). The key
  look - platform edges dissolving into blue-bordered flakes over a void -
  is a signed-distance union of circles/capsules evaluated in the floor
  shader, the same shapes the collision uses. Renderer is GL
  Compatibility, so no volumetrics: depth comes from fog matched to the
  background colour, glow, CPU particles and additive shafts.
- Props: a new "nexus" doodad kit (Circle of Power, Waygate, Arcane
  Vault, Magic Vault, treasure chest, crates, tome, crystal lamp, Dalaran
  ruin crystals, colonnade, broken columns, Icecrown crystals, Violet
  Hold spires) plus Dalaran marble grounds, pulled from the local WC3
  install. Iterated through in-engine viewport snapshots; tuning passes
  dimmed the far void plane (it read as a blue floor), shrank particles,
  softened the parquet contrast, warmed the floor.
- The Arcane Observatory centrepiece looked broken. Root cause was
  general: Reforged models carry LOD 1-3 copies of every mesh and the
  wrappers drew all of them stacked (z-fighting). The sidecar now records
  each geoset's `LevelOfDetail` (`patch_sidecars.js` back-filled all 94)
  and `build_mdx_wrappers.gd` hides LOD > 0. This also fixes Teron
  (Threshold Knight), the Zombie Footman and most dungeon/desert doodads.
  The user then asked to drop the observatory anyway; a floating crystal
  formation replaced it.
- Screenshot method changed: one desktop capture grabbed the user's screen
  instead of the game window (it was deleted right away). Snapshots now come from
  `get_viewport().get_texture()` inside Godot - no desktop access at all.
- KillBox: no Life penalty outside a map (detected via the new
  "generated_map" group instead of `current_scene`).
- Tests: Hub checks added to `tests/v414/` (solid ground at spawn, every
  interactable and the dais; the void is open).

---

## 2026-10-06 — v4.14: spell levels, map layouts, new enemies, combat fixes (user request)

A batch request covering enemy feel, melee hitboxes, settings, portals, a
balance pass, new enemy models, a kill box, a spell overhaul and new map
layouts per Figment type.

**Enemies**
- Attack lock: enemies were sliding into the player during their own
  wind-up. `Enemy.is_attack_locked()` roots them from the wind-up start
  (melee telegraph/strike, ranged windup) until the Attack animation
  state ends, so the follow-through doesn't slide either.
- Foot sliding: WC3 walk clips are authored for a ground speed (the MDX
  sequence `MoveSpeed`, e.g. 270 units/s = 4.86 m/s for the bandits) while
  our units move at 2.5-4 m/s, so legs cycled ~40% too fast. The sidecar
  now records `move_speed` per sequence (`mdx_sidecar.js`; existing
  sidecars patched by `patch_sidecar_speeds.js` without reconverting), the
  wrapper builder writes it to `MdxModel.clip_move_speeds`, and
  `EnemyAnimationController` stretches the Walk/Run node timeline to
  actual speed / authored speed. Retiming is skipped for <8% changes
  since it remaps the cycle's phase. Models without MoveSpeed (golems,
  Mindbender, Priestess) use `AnimationSet.walk_clip_speed` (270 x scale).
- New models converted and set up (heights tuned against the 1.8 m player
  via the sidecar bounds): Zombie Footman became the existing, model-less
  Hollowed Shambler; Nathrezim -> Legion Dreadknight; the three Arcane
  Golems -> Synod Warden/Ember/Aether Golems; Mindbender and Priestess of
  the Damned -> a new Veilborne faction (the roster doc lists the
  Veilborne Choir as "without models this round"); Xalatath -> a second
  Pinnacle boss (melee + Entropic bolts beyond 5 m). Faction/stat choices
  are judgment calls. Melee and ranged components on one enemy no longer
  start attacks while the other is mid-attack.
- The wrapper rebuild re-saved every doodad wrapper with new
  `unique_id`s only; those were reverted to keep the diff clean.

**Player combat**
- Melee used one small sphere on the blade and resolved the first body it
  touched. It now sweeps a per-weapon-family arc in front of the camera
  every Strike frame (reach, half-angle, splash share, target cap), with
  a line-of-sight ray that only walls block. Primary target (nearest the
  crosshair) takes full damage and gets Riposte/headshot/hit feedback;
  others take 40-75% splash (100% on a charged attack).
- Casting is only interrupted by a stun now (`StatusEffectComponent`
  `is_stunned()` on effect applied), not by any damage taken.

**Spells**
- Ranks (0-5, gold) replaced by levels 1-20 costing gold + Crystallized
  Aether (2 Aether at level 1, 120 for 19 -> 20, curve exponent 1.6;
  gold 20 x level^1.4). Old saves' ranks convert to level rank + 1.
- Each spell has its own level-1 damage range (hand-tuned against the new
  mob health; DoT/field spells per tick) growing 9.5%/level. Conduit
  `spell_power_min/max` removed from the script and all 108 Conduit
  `.tres` files; a Conduit's local increased Spell damage still applies.
  The "requires a Conduit" card line is gone - cards state the damage.
- Tags (Area, Projectile, Duration, Limit, Channelling, Movement,
  Utility + Spell + damage type) gate modifiers that were previously
  summed but never read: increased Area damage, AoE radius, Skill Effect
  Duration (field spells and Frost Armor), Projectile Speed (bolts), Mana
  cost reduction, Cooldown Recovery. Levels past 20 (from gear's
  existing "+N to level of Spells" affixes, which used to give +8%
  effectiveness each) grant over-cap bonuses per tag.
- Crystallized Aether drops on its own 18% roll per kill; the Hub's
  Spell Testing Shop hands out 100 for testing.

**Maps** - only Dungeon keeps the room grid. New `MapLayout` rules per
Figment type: Dunes is one open field (no interior walls) with dune
mounds, a ridge boundary and a boss dune crest; Badlands is a canyon of
basins joined by narrow passes between jagged cliffs, with a boss mesa.
Both still produce a `MapGraph`, so spawning, the Map screen and portals
work unchanged. Boss spawn height was 0.95 m above its platform (carried
over from the Vault code; enemy origins are at the feet) - fixed for
every layout after the user spotted it in a screenshot.

**Other fixes**
- Portal appeared half-sunk: it was placed at the player's feet minus
  1 m. Now ray-cast onto the floor under the spot.
- Settings: the pause menu had none. A shared `SettingsPanel` (title
  screen + pause menu) adds Field of View and V-Sync and saves to
  `user://settings.cfg`, so New Game no longer wipes settings.
- Kill box autoload: fallen enemies die, a fallen player is returned to
  the last solid ground with a 15% Life penalty (killing the player for a
  geometry gap felt wrong).
- Balance: mob health was still x1.5 from the old conduit spell tuning;
  a level-1 standard mob took ~16 s to kill with the starter weapon.
  Health table cut to 30/55/110/280/1600, damage trimmed slightly,
  FigmentBoss 1760 -> 700 Life (now +35% per tier, previously no tier
  scaling at all) and 61.6 -> 40 per hit.

Tests: new `tests/v414/` (77 checks); roster test extended to the new
units; all existing suites pass.

---

## 2026-10-06 — Crafting, Inventory, Stash & Portals Rev2 (Claude Code brief)

Built the three-phase brief from `documents/Aether_Crafting_Inventory_Rev2.docx`. Rev2 replaces Section 20's Cube with Orbs (do the operation), Brands (steer it) and Edicts (restrict it), and adds a footprint inventory, a Hub stash and portals.
- **Conflicts and decisions (asked before building):** the Cube was built alongside first, then retired; `ItemAffix` stays the rolled-modifier type (gained `def`/`group`/`anchored`); corruption now always ends crafting (the 20% retain-craftable roll is gone); drops keep rolling 0..max sockets, so the Orb of Opening only works on an unopened item with 0 sockets; the "one of every base" inventory catalogue was dropped for the 12x6 footprint grid, reversing the earlier uniform-1x1 choice.
- **Phase 1, Orbs:** `CraftingResolver` with a side-effect-free `preview()` (exact per-modifier/tier chances, groundwork for the future crafting guide) and an `apply()` that validates fully first, so a failed craft spends no Orb, Brand or tolerance. Seedable RNG for tests. Recasting only removes a modifier that can be replaced, which keeps preview odds exact. Added `MISSING_CURRENCY` to the brief's error list.
- **Real pools:** rather than copying `ItemRoller.AFFIX_POOL` and the weapon affix library into a separate file that could drift, `GearModifierPool` builds ModifierDefs from them with the same eligibility rules drops use; item level gates top tiers like `_roll_tier()`. `SlateModifierPool` does the same from the Slate affix stubs. AFFIX_POOL has no prefix/suffix, so a keyword list decides.
- **Phase 2, grid and stash:** `GridInventory` (footprints from `data/inventory/footprints.tres`, no rotation, currency stacks to 100) and `Stash` (4 general tabs + Currency + Slate). Then moved the real game onto it: `owned_loot`/`owned_slates`/`inventory_slot_assignment` are gone; equipped gear and placed Slates live off-grid; equip swaps undo if displaced gear can't fit; full inventory leaves loot on the ground; shops refund when there's no room. Saves migrate (`SaveManager.INVENTORY_VERSION` 2) - old saves also kept equipped items inside `owned_loot`, matched against the equipment refs so nothing is duplicated. Placed Slates are now saved in full instead of by index.
- **Bugs found on the way:** `ItemSerializer` never saved `sockets` or `quality`, nor weapon affixes' `damage_type`/`is_generic`/`is_local`, so a rolled weapon's damage bucketing changed after a reload. All saved now.
- **Inventory doesn't pause:** combat input (attack, parry, abilities, stance, weapon swap) is ignored while the cursor is visible, otherwise a click in the inventory also fired the weapon.
- **Phase 3, portals:** maps now generate from a stored seed (`seed()` before generation, `randomize()` after), so leaving saves only the seed, defeated enemies (by spawn order), ground loot, portal/player spots and the Figment. Verified by rebuilding three maps and comparing every surviving enemy's unit, rarity/affixes and spawn point. Surviving enemies come back at full health in their spawn spots. Death or entering a new map ends the run. Added a walk-up Stash chest and screen in the Hub.
- **Cube retired:** removed `craft_cube`, `BrandCombinationResolver`, the Brand item class and 26 Brand files, `BrandRoller`, the Brand Shop and the Brand rarity constants. Enemies drop Orbs/Brands/Edicts as currency pickups instead (placeholder weights). Old Brands in saves convert on load (`ItemSerializer.LEGACY_BRAND_CURRENCY`). The Crafting screen (K) was rebuilt around Orbs, Brands and Edicts; Slate drops now start Common (Aether cost unchanged).
- **Test harness gotcha:** a GDScript runtime error aborts only the current function and the run still exits 0, so every new suite counts finished test functions. A Variant-inferred `:=` is a parse error here and makes a headless scene hang - always pass `--quit-after`.
- Verified: `tests/crafting/test_crafting` 1238 checks, `test_real_pools` 111, `tests/inventory/test_inventory` 74, `test_inventory_game` 31, `tests/portal/test_portal` 67, `tests/test_roster_ammo.gd` passing; MainMenu/Hub/GeneratedMap/TestArena/PinnacleArena load clean.

## 2026-10-06 — Dungeon and Desert tilesets (user request)

Built the first two families from the Tileset Plan doc: Dungeon (Cellblock, Undercroft, Mine, Foundry Pit, one palette each, per the user's decision) and Desert (Dunes, Badlands). A Figment rolls its style at random.
- **Kits:** `tools/mdx_pipeline/doodads.json` lists each family's doodads by placement role (archway, wall, floor, cluster, light, support) and its ground textures. `extract_doodads.js` pulls only those from the local WC3 install (48 models + textures, 26 ground sheets). The build wrapper tool now also writes doodad wrappers (no AnimationTree).
- **Converter fixes found on the way:**
  - The doodads are a newer MDX revision (v1800). Their light records carry 28 extra bytes (v1200's carried 4), so the loader now drops everything up to the first animation keyword. A camera chunk also broke `war3-model`; cameras are dropped before parsing.
  - v1800 static doodads store all-zero skin weights and rely on classic matrix groups. Every vertex collapsed and nothing rendered. Zero-weight vertices now bind fully to their group's first node.
  - `barrensthorns0.mdx` in the game data is an empty placeholder; the converter now refuses geometry-less models.
- **Ground shader:** 2048-wide WC3 sheets hold 16 full variants in their right half; 1024 transition sheets only have cells 0 and 15 full (measured by alpha coverage). One variant per world cell, with textureGrad to avoid mip seams. Walls reuse it with axis projection; the first pass smeared wall tops until they got their own top-down projection.
- **Look checks:** windowed first-person and room shots of all six styles. The first Dungeon pass was too dark to fight in; ambient and light energies were raised. WC3 standing torches are about 1.1 m at unit scale, so wall lights are scaled 1.8x. Their fire was WC3 particles, which don't convert, so a flickering omni light stands in.
- **Figments:** `FigmentItem.tileset_id` is rolled, saved and shown on the card ("Area: Cellblock (Dungeon)"). Figments are now named "<Style> Figment"; the old "Tier N Figment" name went stale when empowered.
- **Size:** the two kits add about 356 MB, mostly 4K-ish textures. Downscaling stand-in textures is a cheap later option.
- Verified: `tests/test_roster_ammo.gd` now also checks every style and its doodads, rolled Figments' styles and save/load, and a dressed map in each style. 1041 checks, 0 failed.

## 2026-10-06 — Animation-only attack telegraphs (user request)

The yellow wind-up flash (and the Lord's element-tinted flash) is gone; attacks read from the animation.
- `Enemy.begin_attack_telegraph(windup_sec)` now only starts the attack clip. `update_attack_telegraph()`, `end_attack_telegraph()`, `_apply_mesh_color()`, `_set_placeholder_color()`, `telegraph_color` and `_model_meshes` were removed, along with their calls in `EnemyMeleeAttack`/`EnemyRangedAttack`.
- `EnemyAnimationController.play_attack(windup_sec)` stretches the Attack state's clip (`use_custom_timeline` + `stretch_time_scale`) so the frame at `AnimationSet.attack_hit_fraction` lands when the wind-up ends - the moment the melee strike resolves or the projectile fires. Speed is clamped to 0.4x-2x.
- If a previous swing's follow-through is still playing, the Attack state restarts instead of pulsing: there's no Attack -> Attack transition, so a pulse could be missed.
- Hit fractions were checked by rendering every model frozen at that frame: 0.45 lands on contact for most; the Javelineer's throw and the Brigand's stab release at 0.4.
- Test: each unit's hit frame lands within 0.01 s of its wind-up end and no material override is applied (876 checks, 0 failed).

## 2026-10-05 — Enemy Roster v1 + Ammo Store (Claude Code brief)

Brief: `documents/Aether_EnemyRoster_AmmoStore_ClaudeCode_Brief.md`; unit data from *Enemy Roster & Factions*.

**Models (`tools/mdx_pipeline/`):**
- All 10 models are converted through `models.json` + `convert_all.js`. Scales: bandits 0.018 (1.8-2.9 m, the Chieftain is mounted), Exarch 0.018, Adjudicator/Vindicator/Knight 0.02, Lord 0.033 (6 m). Every model's front is +X, so every definition uses `model_yaw_offset` -PI/2 (checked visually).
- `heropaladin.mdx` didn't parse: `war3-model` rejects its Reforged light record (4 extra bytes). `mdx_load.js` strips them; lights aren't exported.
- Import found NaN quaternions: baking decomposed zero-scale keys (WC3 hides bones that way). R and S now come straight from the evaluated channels. Empty geosets (Teron) are skipped.
- The Brigand's sword geoset pads unused skin slots with joint 255 (skeleton has 144 bones). That triggered Godot's `bs > sbs` error every frame; unused slots are now written as joint 0.
- `Decay*`/`Cinematic*` sequences aren't baked anymore (bandit .glb 17-29 MB -> 3-6 MB).
- WC3 hides corpse/alternate geosets through geoset alpha. The sidecar records visibility per clip and `MdxModel.gd` applies it, or corpses would render on every live bandit.

**Textures:**
- Each conversion writes a `.mdxmeta.json` sidecar (geoset -> textures, blend mode, visibility). `tools/build_mdx_wrappers.tscn` builds the 10 wrapper scenes and their materials from it. Arator now goes through the same path; its hardcoded geoset table is gone.
- Godot 4.7.1 loads the .dds files natively, including the BC5 normals and ORM maps. 12 Omniknight files had a wrong DDS linear-size header field and were refused; `fix_dds_headers.js` repaired them in place (user choice). Pixel data is untouched.
- First renders showed the Vindicator/Exarch blown-out white: Godot's default emission operator adds the emission color to the texture, so the color must be black.
- The bandits, the Chieftain, much of Teron and parts of Arator/Candace/Progenitor referenced base-game Reforged textures that weren't shipped. CascLib's Node bindings couldn't build (no C++ toolchain), so `casc_reader.js` is a small read-only CASC/TVFS reader. `wc3_textures.js` uses it to pull only the referenced files from the local install (142 files, none missing). `convert_all.js` does this automatically, so future stand-in models need no manual texture work. **No untextured geosets remain.**
- Duplicate clips in the source models: Vindicator `Attack 2` = `Attack 1` (and `Base`, `Stand 3` = `Stand 1`); Javelineer/Brigand/Enforcer `Stand Hit 1` = `Stand 1` and `Death Fire 1` = `Death 1`. The Javelineer has no `Attack 2`, so it matches the Brigand's assumed clip set. Adjudicator clips: Stand 1-3, Walk 1, Attack 1/2, Spell 1, Death 1, Dissipate; it has no hit or channel clip.

**Code:**
- `EnemyDefinition.model_yaw_offset` / `is_ranged`. `Enemy._install_model()` was split out of `_apply_model()` so FigmentBoss can reuse the Chieftain definition's model at 1.5x.
- `EnemyAnimationController._apply_loop_modes()` loops idle/walk/run and plays one-shots once. Hit/stagger are no-ops without a clip: the idle fallback loops, so the HitReact state never reached its end transition and the unit got stuck in it.
- Retired GlassCannon/MobileBruiser/HeavyHitter, `glass_cannon.tres`, `Constants.EnemyArchetype` and `Enemy.archetype`. FigmentBoss keeps its old effective numbers as constants (1760 HP, 61.6 dmg, 250 XP, 120 Gold).
- Packs: `Constants.ENEMY_PACKS_NORMAL` / `ENEMY_PACKS_VAULT_ELITE`, rolled by `EnemyRoster.roll_pack()`.
- Lord of the Elements: Fire -> Cold -> Lightning per attack, with the flash tinted through the new `Enemy.telegraph_color`. PinnacleArena spawns Player + boss + UI (F6-testable).
- AmmoStore (Hub): one press = full resupply. It cancels a reload via the new `PlayerRangedAttack.cancel_reload()` and emits `ammo_changed` so the HUD re-reads the magazine.
- Now-unreferenced UAL resources (kept): `UALHumanoidModel.tscn`, `ual_humanoid.tres`, `ual_humanoid_ranged.tres`, and `UAL1_Standard.glb` through that wrapper.

**Verified:** `tests/test_roster_ammo.gd` (`--headless --script`): 853 checks, 0 failed. It covers definition health/damage scaling, both unit scenes x 10 definitions (model, AnimationTree, AnimationSet, every clip name, loop modes), the Lord's element cycle, 20 GeneratedMap runs (all roster enemies plus exactly one FigmentBoss, no engine errors), the 4 ammo-store cases plus reload cancel, and no references to the retired names. Windowed screenshots: every model idle and mid-attack next to a 1.8 m capsule, TestArena with all 9 units, the Pinnacle Arena with the Lord, and the FigmentBoss.

## 2026-09-27 — Item card shows one value, item mods only (user feedback)

The v4.10 card showed two values, "base → modified" (e.g. Flicker Knife "Piercing Damage: 2 to 5 → 3 to 8"). The modified range also included the character's Strength, so it turned blue even on an item with no mods. Now:
- Every value line shows one value: the item's own number in white, or in blue when a mod on the item changes it. The modified value replaces the base one; it doesn't sit next to it.
- The damage line no longer applies Strength; only the item's local increased Weapon Damage.
- Real per-hit damage with Strength is still on the character screen (Main Hand/Offhand Damage). Combat is unchanged: Strength and local mods both still apply to hits.
- Verified: an unmodded Flicker Knife reads "2 to 5" / "8%" in white; with +50% local damage/crit it reads "3 to 8" / "12%" in blue.

## 2026-09-27 — Implementation Brief v4.10: Local Weapon Mods + Item Card + Fate Board Polish + Tooltip

**1. `_get_stat_contribution()`:** already gone. It was deleted in v4.8, and the card has shown ranges since the per-hit range change. Nothing to fix.

**2. Local weapon mods:**
- `ItemAffix.is_local` was added, and 5 affix files were created:
  - `generic/`: `local_increased_weapon_damage` (prefix, 10-24%), `local_increased_attack_speed` (suffix, 8-18%), `local_increased_crit_chance` (suffix, 10-30%).
  - `conduit/`: `local_increased_spell_damage` (prefix, 10-24%), `local_increased_cast_speed` (suffix, 8-18%), filtered to the 9 Conduit type keys.
- Tier-1 values as specified; the existing tier decay applies.
- **Eligibility uses `Weapon.is_conduit`, not the type key:** Conduit locals only roll on real Conduits and the others only on martial weapons (`ItemRoller.CONDUIT_LOCAL_KEYS`). The brief's filter-only rule let Conduit locals roll on `worn_staff.tres`, a melee "Staff" that shares the Conduit staff line's key; the test caught it.
- One of each per weapon is already guaranteed by the no-duplicate pick.
- Rolled and saved affixes are recognized by their `local_` stat key. `is_local` is only read at roll time; `ItemSerializer` doesn't save it and doesn't need to.
- **Local Weapon Damage and local Crit apply to the weapon's own hits (user decision):** `Weapon._base_hit()` multiplies by `get_local_multiplier("local_increased_weapon_damage")`, and crit rolls against `get_local_crit_chance()`. Neither ever touches the global StatSheet pools. Local Attack Speed, Spell Damage and Cast Speed are display-only, per the brief.

**3/4. Item card:**
- Weapon damage: "Kinetic Damage: 10 to 14 → 21 to 29" — the raw range in white, then blue with Strength x local Weapon Damage.
- Crit Chance, Spell Power, and (only when a local mod exists) Attack Speed and Cast Speed use the same white → blue line via the new `_add_value_line()`/`_add_weapon_value_lines()`. They moved out of the plain-string `_item_stat_lines()`.
- "Base Crit Chance" is now "Crit Chance"; there were no other "Base " labels.
- This replaces the single darker-grey range from the 2026-09-27 color request. The brief specifies white base + blue modified.
- The Attack Speed line appears only when modified. Weapons have no attack speed stat, so a "1.00" line on every card would carry no information.
- Spell cards keep their single per-cast range line.
- The character screen's crit summary uses the local crit chance too.

**5. Fate Board:**
- There was no background grid shader to change. The shader already discards empty cells, and `_draw_walls()` already skips same-Slate edges. The visible lines inside Slates came from the nebula shader: each cell sampled noise in its own local UV with a random per-cell phase (a seam at every cell edge), plus a per-cell edge vignette.
- Noise and stars are now sampled in board space, and the vignette only darkens edges whose neighbor isn't the same color, so each Slate reads as one shape.
- `DEFAULT_ZOOM` 1.5 -> 2.2 and `ZOOM_MAX` 3.0 -> 4.0.
- Checked in a real window: two saved Slates render seamlessly, and the grid shows only on empty cells.

**6. Tooltip (profiled, per the brief):** `display_item()` took 8.9 ms per card. `_stat_sheet_for_card()` called `get_tree()` on the not-yet-in-tree tooltip card, which returns null but prints an engine error with a GDScript backtrace, twice per build and on every hover. Guarding with `is_inside_tree()` brought it to **1.5 ms per card (6x faster)**. Instantiating the card itself costs 0.03 ms. Caching wasn't changed: Godot frees the tooltip node on hide, as the brief noted, and a 1.5 ms build doesn't need it.

**Verified:**
- 6000 random drops: all 5 locals roll, none on the wrong weapon class, no duplicates, descriptions formatted. 400 Worn Staff rolls had no Conduit locals.
- +20% local damage scales the hit range by exactly 1.2.
- +50% local crit makes crit chance exactly 1.5x base before Agility/gear.
- Local spell damage doesn't change spell damage.
- Both cards and the Fate Board were checked in a real window. Hub loads clean.

## 2026-09-27 — Per-hit damage ranges (user request)

Weapon and spell damage is now a real "min to max" range rolled on every hit, instead of one fixed number:
- **Weapons:** `Weapon.roll_damage()` rolls the base damage uniformly within `base_damage_min`..`base_damage_max` each hit.
- **Spells:** `Ability.roll_damage()` rolls the equipped Conduit's spell power within `spell_power_min`..`spell_power_max` each cast. `StatSheet.conduit_spell_power` became `conduit_spell_power_range` (a Vector2).
- Stats, motion value, grade, chain bonus and crit apply on top as before.
- `predict_damage()` uses the range midpoint. That's the exact average, since damage is linear in the base and the roll is uniform. The new `predict_damage_range()` returns the non-crit min/max for display.
- **The per-drop roll is gone:** `ItemRoller` no longer rolls `rolled_base_damage`/`rolled_spell_power`. The fields stay only so older saves and `.tres` files still load. Two drops of the same base now share the same range; affixes differentiate them. Data check: all 651 weapons have min < max, and every Conduit has a spell power range.

**Display:**
- Weapon cards: "Kinetic Damage: 18 to 25" (the range x Strength, whole numbers, both in the grey from the earlier color change). This replaces "base → boosted".
- Conduit cards: always "Spell Power: X to Y".
- Spell cards get a damage line for the first time: "Cold Damage: 46 to 67" (per cast, non-crit, with the equipped Conduit), or "requires a Conduit". Non-damaging abilities (Blink, Purge) get none.
- Character screen: Main Hand/Offhand Damage is now a range at that weapon's motion value.

**Verified** (headless, 9 checks):
- 3000 Greatsword hits span the full 17.5-24.5 range and stay inside it.
- `predict_damage_range` matches.
- Card text for the weapon, Conduit, spell with and without a Conduit, and Blink.
- Spell casts never fall below the range minimum.
- The character screen shows a range.

## 2026-09-24 — Implementation Brief v4.9: Post-Rewrite Cleanup + Slate Chain Stat Amplification

Much of this brief was written against the pre-v4.8 code and had already been applied:
- Item 1 (grade ranges, mob health x1.5) was the v4.8 follow-up retune.
- Item 4 (`get_attack_power_from_stats()`) was already deleted and its callers updated.
- The StatSheet/StatSummaryBuilder/ItemCard/SlateRoller Mastery code and the `DAMAGE_TYPE_MAIN_STAT` fallback were already done.

**Done here:**
- **`DamageCalculator.calculate()` lost its `mastery_bonus` parameter** (the brief now allows the signature change). `power = base + stat_value x grade_multiplier`. `mastery_bonus`/`effective_grade_multiplier` were dropped from `breakdown` (nothing read them); `DamageResult` is unchanged. Both callers (`Weapon`/`Ability._base_hit()`) were updated. The file header now describes how weapons and spells use the two halves of the power term.
- **Supercharge removed:** `StatSheet.supercharged_stat`/`SUPERCHARGE_MULTIPLIER`, the `get_stat()` branch, and the character screen row. No `.tres` set it.
- **Slate stats:** `MAIN_STAT_PER_TILE` 1.7 -> 0.6 and `RANDOM_STAT_PER_TILE` 0.8 -> 0.3. The new `ChainCalculator.slate_stat_bonuses(board, chains)` gives `Player` its `slate_bonus`. Each placed Slate's `flat_strength/agility/intellect` lines are multiplied by (1 + the bonus of the chain it's in), and every other modifier is untouched. The chain formula and `compute_chains()`/`bonus_by_tag()` output are unchanged.
- **A lone Slate is its own chain.** The chain formula counts a Slate's own tiles, so an unconnected 11-tile Slate gets 11% (6.6 x 1.11 = 7.33), not the 0% the brief's second example assumed. This is kept consistent with the damage chain bonus, which has always counted lone Slates. **Confirmed as intended (user decision).**
- **Existing Slates keep their old values:** the per-tile cut only affects newly rolled Slates. The 7 hand-authored palette Slates (`.tres`, left alone per the brief) and Slates already in saves keep their 1.7/0.8-era values and now also get chain amplification on top.
- `FateBoard.compute_stat_bonuses()` (unamplified) was left unused at first because the brief put `FateBoard.gd` off-limits. **Follow-up (user decision): deleted as dead code.**
- Weapon `_base_hit()` has the brief's scaling_grade comment; the `DAMAGE_TYPE_MAIN_STAT` mention in `weapon.gd` is gone.
- **README** was updated: the stat section, per-point values, both damage formulas, Mastery/Supercharge removal, and Slate chain amplification. Several passages that had been stale since v3.8 were also fixed: Resilience is gear-only, and Debuff effectiveness is a flat 1.0 with no stat behind it.

**Greps:**
- Supercharge: 0.
- `get_attack_power_from_stats`: 0.
- Mastery: only `SlateSerializer`'s old-save drop of "mastery" modifiers, which is required.
- prowess/finesse/resolve: only the `ItemSerializer` save-migration map, which is required. The rest are the verb "resolve" (`_resolved_this_swing`, `enemy_attack_resolved`, `resolve_tags`...), which the brief's exclusion list doesn't catch.

**Verified** (headless, 12 checks):
- New grade ranges and mob health.
- Supercharge/Mastery/attack-power members gone.
- `calculate()` gives base + stat x grade.
- A lone 11-tile Slate gives 7.326 Agility.
- A 7-tile Slate in a 40-tile Piercing chain: the chain bonus is 35%, stat = 5.67, the special modifier isn't in `slate_bonus`, and the damage chain bonus is unchanged at 0.35.
- The character screen renders with no Supercharged/Mastery/Attack Power rows.
- Hub loads clean.

## 2026-09-24 — Implementation Brief v4.8: Stat Rename + Weapon/Spell Formula Rewrite

Prowess/Finesse/Resolve were renamed Strength/Agility/Intellect everywhere: the enum, StatSheet fields, requirements, affix keys, UI, and data. Every stat effect is now a percentage: Strength gives +1% weapon base damage and +4 Life per point; Agility gives +1% increased Attack Speed, Evasion and Crit Chance; Intellect gives +1% spell damage and Ward, plus +3 Mana.

**Formulas:**
- Weapons: `base x (1 + Str%) x MV x increased x more`. `calculate()` gets `stat_value = 0.0`, so `scaling_grade` no longer affects weapon damage (it's still shown in Alt info).
- Spells: `Conduit SP x (1 + Int%) x grade x MV x increased x more` (user choice, overriding the brief's section 4). This is done by passing the boosted spell power to `calculate()` as `stat_value` with a base of 0, so the grade multiplies it. With no Conduit equipped, spells deal 0 damage, as intended (user decision).
- **Mastery was removed entirely (user decision):** `StatSheet.mastery_by_tag`/`get_mastery()`, `FateBoard.compute_mastery_bonuses()`, SlateRoller's Mastery modifiers, and the Mastery rows on the character screen. `ChainCalculator.amplify_by_mastery()` became `bonus_by_tag()` (a plain per-tag sum). `calculate()` keeps its `mastery_bonus` parameter; every caller passes 0.0. Small (2-4 tile) rolled Slates used to get only a Mastery modifier, so they now have no modifier lines and serve purely as chain links.
- Agility's attack speed feeds `Player.get_action_speed_multiplier()` directly (same bracket as gear `attack_speed`), not through a cached `agility_attack_speed_bonus` field. That multiplier also scales ability cooldowns, as gear attack speed already did.
- `get_attack_power_from_stats()` was deleted rather than left returning 0.0; all its callers were updated.

**Data** (`tools/repair_v48_stat_rename.gd`, idempotent, 754 files changed):
- 776 requirement fields.
- 864 `primary/secondary_scaling_stat` values.
- All `flat_*`/`generic_of_*` stat keys and affix ids.
- `player_baseline.tres` (4 Strength / 7 Agility / 4 Intellect; it lives in `data/stats/instances/`, not the path the brief gave).
- "+N Prowess" descriptions, plus "Prowess Pendant" -> "Strength Pendant" and "Resolve Rune Shield" -> "Intellect Rune Shield".
- The three `generic_of_*` affix files were renamed with `git mv`.
- 3 Mastery modifiers were stripped from palette Slates.
- **All 7 hand-authored palette Slates still used pre-v3.8 six-stat keys** (`flat_vitality`/`instinct`/`arcane`/`enigma`), which `repair_stat_migration.gd` had missed, so they gave no stats. After this rename, their `flat_strength`/`flat_intellect` keys would have gone live and the rest stayed dead, so all of them were mapped with v3.8's own rule (Vitality->Strength, Instinct->Agility, Arcane/Enigma->Intellect). **The palette Slates now grant stats**; e.g. Aetheric Conduit gives +12.5 Intellect.
- Old saves are migrated on load (`ItemSerializer.migrate_stat_key()`/`migrate_stat_text()`, reused by `SlateSerializer`, which also drops "mastery" modifiers). Verified against the real save: 47 items and 4 Slates came through clean.
- Re-runnable tools (`repair_item_requirements`, `generate_weapon_affixes`, the bow/conduit line generators) were updated. `repair_stat_migration.gd`/`repair_implicit_affixes.gd` are already-applied six-stat migrations and now carry a "do not re-run" header; they keep the old names as a historical record.

**Also fixed:** `SlateSerializer.from_dict()`'s empty-shape fallback assigned an untyped `[Vector2i.ZERO]` to a typed array, which throws. It's latent (real saves always have shapes); the test hit it.

**Brief's grep report:** checks 2 and 3 (`.tres` requirement fields and `flat_*` keys) have 0 hits. Check 1 (`.gd`) is 0 in game code. The only remaining hits are intentional: the save-migration maps, the v4.8 repair tool's rename tables, and the two historical tools. `finesse_crit_bonus` keeps its name, per the brief. The verb "resolve" (`_resolve_hit`, `BrandCombinationResolver`, etc.) matches that grep but is unrelated and untouched.

**Balance impact (flagged, not changed):**
- The grade ranges were tuned in v4.6 as a coefficient on a stat value. As a direct multiplier on spell power, they cut most spells hard. The mid-range multipliers are A 0.95 / B 0.63 / C 0.35 / D 0.20 / E 0.10, and 13 of 20 abilities are C or below. For example, a D-grade spell on a 21 SP Conduit with 14 Intellect did 21 + 14 x 0.2 = 23.8 power before and does 21 x 1.14 x 0.2 = 4.8 now (-80%). An A-grade spell goes up slightly.
- Weapons move less, since the grade is gone from the formula. The Crude Greatsword (D grade, 12 base) at 85 Strength goes from 12 + 85 x 0.2 = 29 to 12 x 1.85 = 22.1. B-grade weapons at the same Strength lose about 66%. Mob health from v4.6 was balanced against the old numbers.

**Follow-up retune (user decision), in response to the above:**
- `GRADE_MULTIPLIER_RANGES` is now a pure spell-quality multiplier: S 1.4-1.8, A 1.1-1.4, B 0.85-1.1, C 0.65-0.85, D 0.45-0.65, E 0.25-0.45. Mid-range values are 1.6 / 1.25 / 0.975 / 0.75 / 0.55 / 0.35. The earlier D-grade example becomes 21 x 1.14 x 0.55 = 13.2 (was 23.8 before v4.8, 4.8 right after it).
- `MOB_BASE_HEALTH` x1.5: light 83 (82.5 rounded up), standard 150, heavy 300, elite 750, boss 4500. The mob level curve (growth per level, +2 levels per tier) and tier scaling are unchanged. This also makes enemies tougher against weapons, which lost damage in v4.8 rather than gaining it.

**Not updated:** `README.md` still describes Prowess/Finesse/Resolve and Mastery (24 mentions).

**Verified** (headless, 4.7.1, 24 checks inside `GeneratedMap` with the real save loaded):
- Renamed baseline/enum.
- Save migration.
- Life = base + 4/Str; Mana = base + 3/Int.
- Action speed, Evasion, crit and Ward include the stats.
- Weapon damage matches `base x (1+Str%) x MV x chain` exactly, and changing the grade has no effect.
- A spell with no Conduit does 0; a spell with a Conduit matches `SP x (1+Int%) x grade x MV` exactly.
- Rolled items and Slates only use new keys.
- A placed palette Slate grants Intellect.
- Requirements load and display.
- The weapon card shows "12 → 22.1".
- The character screen shows STRENGTH/AGILITY/INTELLECT with Weapon/Spell Damage rows and no Mastery.
- Hub loads clean.

## 2026-09-24 — Implementation Brief v4.7: Bug Fix Pass

Items 1-10 were done; item 11 was dropped (see below). Where the brief's approach didn't fit the code, the goal was kept and the method adapted.

**Where the brief didn't match the code:**
- **Level stats (1):** +0.6 Prowess/Finesse/Resolve per level above 1, from `GameState.get_level_stat_bonus()` = `(player_level - 1) x 0.6`, and not from saved `base_prowess`-style counters. It's derived, so there's no save field, it can't drift from the level, and existing saves get their bonus right away (level 17 = +9.6). It goes into a new `StatSheet.level_bonus`, which `get_stat()` adds, and not into `stat_sheet.prowess += ...`. That field belongs to the shared `player_baseline.tres`, and `_apply_derived_stats()` runs on every equip, so the brief's version would have stacked the bonus again each time. The character screen already shows `get_stat()`, so its totals include the level bonus with no further change.
- **Aggro (2):** enemies have no state machine and no aggro method, only a distance check in `_update_chase()`. `take_damage()` already marked combat (`_last_combat_msec`) before its dodge roll. The chase gate ignored that, so any hit from outside `chase_range`, landed or dodged, never pulled the enemy. The chase (and model facing) now also runs while `is_in_combat()` (the existing 5 s grace). Side effect: an enemy now keeps chasing for up to 5 s after the player leaves its range.
- **Crafting refresh (3):** the root cause was object identity, not a missing signal. `_apply_saved_loadout()` rebuilt every equipped rolled item from its saved dict (`from_dict`) on each scene load, so after one Hub/Map transition the equipped copy and its `owned_loot` twin were different objects. The Cube crafts the twin and never touched the equipped copy. `_resolve_equipment_ref()` now reuses the matching `owned_loot` instance (both sides compared through `to_dict()`). `item_stats_changed` already existed but had no listener; `craft_cube`, `corrupt`, `infuse` and `shrive` now emit it. If the item is equipped, Player re-runs `_on_equipment_changed()` and re-syncs `equipment_refs`, so the saved snapshot isn't stale either. `is_item_equipped()`/`refresh_item_stats()` don't exist; the existing equip path is reused.
- **Corruption (4):** a CORRUPTED badge sits beside the ITEM badge. The Shard's result message already showed in the Cube's status label. `ItemRoller` rolled Uncommon 0-2 and Rare 0-6 affixes, so a colored item with no mods was possible. The minimum is now 1, and if the eligible pool comes up empty the item falls back to Common.
- **Crosshair (5):** hidden whenever the mouse isn't captured, and not through `ui_opened`/`ui_closed` signals with an open-panel count. All ~10 panels (inventory, character, Fate Board, crafting, abilities, map, shop, pause, death) already release the mouse on open and recapture it on close, so capture state is the shared signal. That needed no per-panel edits and there's no count to desync. `Crosshair` runs with `PROCESS_MODE_ALWAYS` because panels pause the tree.
- **Inventory arrangement (6):** grid keys were `obj:<instance_id>`, which change on every load, so saving them as the brief suggested would never restore anything. Keys are now `item:<item_id>#<n>` (n = occurrence among same-id `owned_loot` entries, which is never reordered) plus the existing `brand:<id>`. `_slot_assignment` is now a property backed by `GameState.inventory_slot_assignment`, which is saved and reset on New Game. Keys for items no longer owned are pruned on each build.
- **Slate tooltips (7):** `FateBoardGrid` draws every cell itself, with no per-cell nodes, so the tooltip uses the grid's own `_get_tooltip()` (returns the hovered `placement_id`) and `_make_custom_tooltip()` (the same ItemCard the palette uses). It's hidden while a Slate is held for placement.
- **Mob counter (8):** `enemy_died` is new and fires from `health.died` directly, so `FigmentBoss` (which awaits its death animation before `super._on_died()`) still counts immediately. `GeneratedMap` tracks what it spawned. The label is top-left under the status chips (top-center is the boss bar, top-right the debug overlay). It shows once `GeneratedMap` reports a count, not when `active_map != null`: a standalone (F6) map has no `active_map` but should still show it, and the Hub never reports.
- **Bow draw (9):** bow base `.tres` files bake `cycle_time = 0` and were off-limits, so `RANGED_PROFILES` alone would have done nothing. The new `Weapon.get_draw_time()` reads the profile (Shortbow/Bow 0.6 s, Longbow 1.0 s) for ARROW weapons only. `PlayerRangedAttack` applies it for SEMI_AUTO, and the item card shows "Draw: Xs".
- **Damage numbers (10):** new `ui/damage_number/`. `take_damage()` gained `is_dot`, passed only by the Ignite tick (the only DoT). Ward-absorbed amounts show at half alpha, slightly higher. Crit is always false for now, as the brief allows. Ground effects (Flame Wall, Caltrops, etc.) are direct hits and do show numbers on each tick.
- **Figments in inventory (11): not changed (user decision).** Figments reach `owned_loot` on purpose (6% enemy drop plus boss drops; the Reality Engine and Cube Empower use them), and players should be able to store and view them in the inventory. They stay in the grid, draggable like any other entry, and clicking one still gives the "used at the Reality Engine" message.

**Verified** (headless, 4.7.1, scene-load test inside `GeneratedMap`, 35 checks):
- Level-up adds exactly +0.6 to each stat and +1.2 max life; the baseline resource is untouched.
- The counter reads 11/11, then 10/11 after a kill.
- An enemy outside chase range stays idle, then chases after a dodged hit.
- A direct hit spawns a number; a DoT tick doesn't; numbers free themselves.
- Adding +7 Prowess to an equipped helm updates stats and `equipment_refs`, and refs resolve to the owned instance both in-session and after a JSON round-trip.
- The badge shows only when the item is corrupted, and 0 of 1657 colored rolls had no mods.
- Draw times are 0.6/1.0/0.6/0; a bow shot starts a 0.6 s draw that then ends; a pistol is unaffected; the card shows "Draw: 1s".
- The Slate tooltip returns the placement id and an ItemCard.
- Keys are stable, and a dragged slot survives a rebuild and a JSON round-trip.
- Hub and GeneratedMap load with no errors.

**Not verified:** the crosshair toggle. Headless mode can't capture the mouse (mouse mode stays VISIBLE), so only the hidden state was seen.

## 2026-09-22 — Implementation Brief v4.6: Damage Scaling Rebalance + Enemy Mitigation

Grade multipliers cut about 2.5x (S 1.2–1.6 … E 0.07–0.12). Greatsword MV 1.35 → 1.1, charged multiplier 1.8 → 1.6, Riposte multiplier 3.0 → 1.4. A Greatsword Riposte at S grade, 60 stat and 140 base now rolls about 552 (it was about 1633). Mob curve: growth 0.12 → 0.15, base health light/standard/heavy/boss 55/100/200/3000 (it was 80/150/280/2000), and Map tier now adds +2 mob levels per tier instead of +1. Enemies now have Ward (`EnemyDefinition.ward_percent` of max health, set at spawn, no regen, rescaled when tier or rarity changes max health), armor, and evasion.

**Where the brief didn't match the code:**
- `mob_level`/`archetype_category`, the `MOB_*` constants and the level helpers already existed from v4.5. The values were updated in place instead of adding duplicates.
- Enemy armor uses a flat `armor / (armor + 1000)` (user decision), not the player's hit-size-dependent `physical_mitigation(armor, hit)`. The brief's call `physical_mitigation(armor_value)` didn't match that function's signature, and at first the player curve was tried: it cut small hits much harder than the brief's 3%/7%/17% targets (a Glass Cannon jab needed about 9.6 hits instead of about 7). The flat curve gives 2.9% / 7.4% / 16.7% for 30 / 80 / 200 armor.
- **Evasion is opt-in (`take_damage(..., can_evade = true)`)** and doesn't key off `not is_spell`. Most ability callers (BlackHole, Caltrops, PiercingBolt, Frost Armor retaliation, etc.) never pass `is_spell`, so following the brief literally would let enemies dodge spells. Only the melee swing (`PlayerMeleeAttack._deal_damage`) and player projectiles pass `true`. Ripostes, Water Slices riders and DoT ticks can't be dodged. `take_damage()` now returns `false` on a dodge, so those two callers skip stance damage, `damage_dealt`, hit markers and hitstop. `DebugOverlay` logs dodges.
- A hit fully absorbed by Ward plays the quieter hit sound and no hit-react.

**Verified** (headless, 4.7.1): health 55/100/260, Ward 0/10/39, dodge 61/17/0 per 1000 (formula 5%/2%/0%). Spells and non-evadable hits were never dodged, Fire ignores armor, and Ward absorbs before health. A tier-3 Soldier (level 7) has 380 HP and 57 Ward. `GeneratedMap.tscn` loads with no errors.

**Known gaps:** there's no enemy Ward UI, so the health bar doesn't show the pool. Armor penetration and Physical Shred (`get_effective_armor()`) aren't applied against enemies because `take_damage()` has no attacker stats. Only Glass Cannon uses a definition, so Shambler and Soldier values are data only (as in v4.5).

## 2026-09-22 — Implementation Brief v4.5: Shop Standalone Fix + Mob Level Scaling

Shop: `GearShop._roll_stock()` now floors its `ItemRoller.roll()` item level at `MIN_SHOP_ITEM_LEVEL` (5) instead of using `GameState.player_level` directly, so a standalone/level-1 session doesn't get an empty pool. `GameState.initialize_standalone()` (called from `GeneratedMap._ready()` for a direct F6 launch) sets `player_level = 5`, `gold = 1000000`; the floor matches that so standalone-shop items are never above what the player can equip. `flat_armor` was rolling onto gear and doing nothing (not in `MISC_BONUS_KEYS`, same bug `flat_evasion` had in v4.4); `EquipmentComponent.get_total_armor()` now sums it the same way.

Mob level: `EnemyDefinition` gained `mob_level`/`archetype_category`; `Enemy._apply_definition()` derives health/damage from `Constants.MOB_BASE_HEALTH`/`MOB_BASE_DAMAGE` by category x `(1 + growth * (level - 1))` instead of the definition's raw `base_health`/`base_damage`. In a Figment, `_apply_map_modifiers()` re-derives health from `definition.mob_level + tier - 1` and applies `enemy_health_multiplier` (a Figment affix roll) on top — `TIER_HEALTH_GROWTH_PER_TIER` was removed (user decision) since the level curve already grows health per tier; keeping both would have double-counted it. Damage/reward have no level-curve counterpart yet, so `TIER_DAMAGE_GROWTH_PER_TIER`/`TIER_REWARD_GROWTH_PER_TIER` are unchanged.

**Known gaps (user-acknowledged, not fixed here):**
- Only `GlassCannon.tscn` actually references an `EnemyDefinition` (`glass_cannon.tres`). `HeavyHitter` and `MobileBruiser` have no definition and keep their own hardcoded health/damage, unaffected by the mob level curve or its tier scaling — pending an `EnemyDefinition` wiring pass for those two archetypes.
- `hollowed_shambler.tres` and `directorate_soldier.tres` (both updated with `mob_level`/`archetype_category`) exist as data but aren't referenced by any scene yet, so nothing in the live game reads them.

## 2026-09-20 — Implementation Brief v4.4: Evasion

Dodge (`evasion / (evasion + 3800)`, cap 65%), Deflection chance (`/ (+ 2333)`, cap 75%) and Deflection mitigation (`/ (+ 13000)`, cap 35%) added to `DamageCalculator` exactly as specified, and rolled at the top of `Player.take_damage()` (after the parry-invulnerability early-out, before the Physical->Elemental shift): Dodge negates an attack hit (and can't interrupt a cast); otherwise Deflection may reduce it.

**Where the brief didn't match the code:**
- `flat_evasion` was NOT "already summed": it wasn't in `MISC_BONUS_KEYS`, so it rolled onto gear and did nothing (v4.0's comment calling it "already real" was wrong; `flat_armor` is in the same state and is untouched here). It's now in the list; `increased_evasion` was listed but unread. `EquipmentComponent.get_total_evasion()` = (sum of `evasion_value` on helmet/body/gloves/boots/shield + flat) x (1 + increased). `EquipmentComponent` has no `stat_sheet`, so it reads its own `compute_misc_bonuses()` instead of the brief's `stat_sheet.get_misc_bonus()`. Finesse's +2/point is added after the gear multiplier (`StatSheet.get_total_evasion(equipment)`), as specified.
- **`source is Ability` can never be true** (`source` is a Node, Ability is a Resource), and `source` can't distinguish a DoT tick from an attack either: ignite ticks call `Player.take_damage(..., _ignite_source)` with the attacking enemy as source, so they'd have been evaded, violating the DO NOT. `take_damage()` now takes a `hit_kind` (`Player.HitKind` ATTACK/SPELL/DOT), default ATTACK so `EnemyMeleeAttack` needed no edit; `StatusEffectComponent`'s Player tick passes DOT, and `Projectile.is_spell_projectile` selects SPELL. **Nothing sets `is_spell_projectile` yet and enemies have no spells**, so the spell branch is correct but not reachable in the live game. Any future caller that doesn't pass a kind is treated as an attack.
- The Evasion display/tooltip lives in `StatSummaryBuilder` (shared with the Inventory stats column), not `CharacterScreen.gd`. It shows the live total and a tooltip with the derived Dodge/Deflection percentages. The brief's item 8 (an "evasion tooltip on the item card") has no counterpart: no such tooltip exists, so nothing further was done.
- `evasion_to_spells` (v4.0, still unwired) is left as is; spells already get the full Deflection roll, so it has nothing to add.

**Known side effects (not changed - `EnemyMeleeAttack` was off-limits):** Frost Armor retaliation and the debug log's "attack landed" line still fire on a melee hit that was Dodged, since `_resolve_hit()` can't see the dodge. Blocks and dodges don't stack in the log.

**Verified** (2000 hits each, 0 / 1900 / 3800 evasion): dodge 0% / 34.3% / 49.9% (formula 33.3% / 50%); spells never dodged, deflected 44.7% / 64.5% (formula 44.9% / 62%); DoT never touched; attack deflection is rolled only on non-dodged hits (30% / 31%); caps 0.65 / 0.75 / 0.35 at 1e9 evasion; gear (100 + 50 flat) x 1.2 = 180.

## 2026-09-20 — Implementation Brief v4.3: Bug Fix Pass

Every file the brief named was read first; where its names or premises didn't match, the behavior was adapted rather than the code copied.

**Block chance / Block Threshold**
- `Shield.block_chance` (a fraction) existed but nothing read it. Block is rolled in the new `Player.try_block_melee_hit()`, called from `EnemyMeleeAttack._resolve_hit()` after the parry check. Not inside `Player.take_damage()`: that function has no `is_spell`/`is_dot` (the brief's signature doesn't exist) and is also the entry for projectiles and DoT ticks, which must not block. Melee is the only path that calls it. A blocked hit deals no damage and skips Frost Armor retaliation, like a parry. Cap 75%; `hit_blocked(defender)` added to `EventBus`.
- `equipment.get_offhand()` doesn't exist; it's `equipment.offhand as Shield`. "of Steadying" (`block_chance_bonus`, whole percent points) routes through the `misc_bonus` mechanism like the v4.0 mods, via `StatSheet.get_block_chance_bonus()`.
- **Block Threshold** existed only in `Shield.gd`, `ItemSerializer`, the shield card, 54 shield `.tres` and the base-type generator. `StatSheet`, `DamageCalculator`, `ItemRoller`, `Constants` and `StatSummaryBuilder` had nothing to remove. 18 shields' flavor text also said "Block Threshold" (reworded to Block Chance). The shield card printed `block_chance` with `%.0f%%` of the raw fraction (0.08 -> "0%"); now x100.
- **"of Warding"** was not on shields: it was a v3.9 `data/affixes/weapons/exclusive/` file that only `Weapon` rolls read, so it never rolled on anything. Replaced by `excl_of_steadying.tres` and a real `AFFIX_POOL` entry (that's the path shields actually roll from). The brief's per-tier table (T1 8-10, T2 6-7, T3 4-5, T4 2-3, gated at ilvl 74/56/38/20) can't be expressed: the project deliberately uses one global 5-tier decay curve and has no per-affix tier tables. It uses T1 8-10 and the standard decay.
- Baseline `block_chance` was set from the brief's item-level table on all 100 shields. **That flattens the doc-sourced per-line values** (Buckler 0.08 ... Pavise 0.33) into 15-28%.

**Throwables:** `EXCLUDED_ITEM_TYPES` applied when `ItemRoller` builds its candidate cache. The brief's `item_type` field doesn't exist; matching is on `base_line_id` ("throwing_knives_line1", "grenade_line1"...). The shop stocks via `ItemRoller.roll()`, so it needed no separate filter. 0 throwables in 6000 rolls; `.tres` files untouched.

**Sockets:** one existing system already capped sockets: `CraftingSystem.SOCKET_CAP_BY_SLOT` (per equip slot, doc Section 15; body armour 6, amulet 1, weapons 6 regardless of hand count, its own comment admitted the gap). Replaced by `Constants.MAX_SOCKETS_BY_CATEGORY` + `ItemRoller.get_socket_category()/get_socket_cap()`, used by the roll, Bore, and Corruption's add-socket outcomes. **The brief's values differ from the Section 15 table** (body armour 6 -> 4, amulet 1 -> 2, ...). It is a ceiling only: each base's own tier-scaled `max_sockets` is kept (low-tier bases still roll fewer sockets), which is why `roll()` clamps `item.max_sockets` rather than rolling from the category table. A two-handed Staff is a conduit, so it takes the conduit cap (3), following the brief's category function. `tools/repair_v43_shields_sockets.gd` capped 216 socket fields across the base files (never raised); `generate_base_types.gd` now applies the cap so regeneration doesn't bring it back.

**Item card:** the "(Tier N)" is baked into `ItemAffix.description` at roll time (`ItemRoller` x2, `CraftingSystem` x2), not built by the card, and `ItemAffix.display_name` is the affix name, not its value line. The main view strips the suffix at display time (so already-saved items are fixed too); Alt Info now lists affixes with tiers. Implicits never show one.

**Fate Board:** a `ScrollContainer` around a fixed-size Control, no camera. Scaling that Control would leave the scroll range wrong (containers size from minimum size, not scale), so zoom resizes the cells (`_cell_px = 20 * zoom`, default 1.5, 0.5-3.0, cursor-anchored). The board opens centred on the anchor cell (`FateBoard.ANCHOR_CELL` 75,75).

**Debug overlay:** `Label` -> scrolling `RichTextLabel` (`add_text`, not `append_text`, because "[CRIT]" would parse as BBCode); oldest lines dropped past 200 instead of clearing everything; names via `get_display_name()`, the player stays "YOU" (the log's existing convention); stance handler removed; blocked hits logged. Wheel scrolling needs the mouse released (Esc), as before.

**Ammo drops (item 8):** already in `Enemy._maybe_drop_loot()` since v4.2 and working, so nothing was added. Measured over 1500 kills: 137 ammo pickups (about 15% of the kills that reach that roll, since tome/brand/consumable/slate/figment rolls come first), all the equipped weapon's type. The existing `_get_preferred_ammo_type()` (which also checks the other weapon set) was kept over the brief's simpler one.

**Cast failure:** `ability_cast_failed` reasons are display strings ("Not enough Mana", "On cooldown"), not the brief's keys, so they're shown as-is. `CastTimeHandler.interrupt()` did not emit it; now emits "Interrupted". A second silent failure found: casting while already winding up spent mana and started the cooldown, then `try_cast()` refused. Now refused up front with "Already casting". The slot flash and reason text are in `AbilityBar` (it owns the slot controls; the brief's `PlayerHUD.ability_slots` doesn't exist).

**Character screen:** `StatSummaryBuilder` (shared with the Inventory stats column) gets four resistance rows via `StatSheet.get_resistance()` (already includes gear and all-elemental; the brief's `*_resistance_bonus` fields don't exist) and the listed tooltips, used verbatim as the brief required. Some describe things the game doesn't do: Evasion has no mitigation formula anywhere in this project, and resistances don't scale Chill/Freeze/Electrocute.

**Also fixed (v4.0 bug):** `retaliate_on_block`'s description has no `%d`; formatting it is a script error that aborted the whole `ItemRoller.roll()` (a shield rolling it produced no item). Found by rolling 6000 items. `ItemRoller.format_desc()` now guards all three formatting sites.

## 2026-09-20 — Implementation Brief v4.2: Ranged Ammo, Magazines, Fire Modes, SFX

**Brief assumptions that didn't match the project:**
- **Save/load lives in `SaveManager`** (JSON), not `GameState`. Ammo reserves are saved there; JSON stringifies the enum keys, so `AmmoInventory.deserialize()` converts them back and keeps starting amounts for any type an older save lacks. `GameState.reset_to_defaults()` (New Game) resets ammo.
- **Rolled weapons are rebuilt field by field** by `ItemSerializer`, so the new fields would have been lost on every save/load (a rolled shotgun coming back as a default semi-auto pistol). Added them to the serializer, plus a fallback for saves that predate them: the brief's table now lives in `Weapon.RANGED_PROFILES` and `apply_ranged_profile()` fills the fields from `weapon_type`. `tools/apply_ranged_weapon_stats.gd` reads the same table.
- **No weapon-equipped hook and no reload key existed.** The brief's `_on_weapon_equipped` (refill the magazine on equip) would have been a free refill by swapping weapon sets, and contradicts its own "no auto-reload on swap". The loaded count is `Weapon.current_magazine` (runtime only; -1 reads as full, so a fresh weapon starts loaded), swapping cancels a reload in progress and touches nothing else. Reload is a new `reload` input on R; R is also `fate_board_rotate`, which is safe because that editor pauses the tree.
- **The brief's `_fire_one` consumed reserve ammo per shot AND reload consumed it again**, and its own DO NOT says not to gate fire on reserve. Firing spends only the magazine; reloading pulls from the reserve.
- **Autoload scripts can't share a `class_name` with their singleton** (`AmmoInventory`, `AudioManager`, `SoundLib` have none). Bows have `magazine_size = 0`, which the brief's code would have treated as permanently empty; they're special-cased.
- **The brief's weapon keys (`service_pistol`...) map to the real `weapon_type` strings** ("Service Pistol"...). 236 files updated (all ranged weapons); the one legacy `worn_bow` ("Bow") isn't in the table and takes the Shortbow row.
- `player.equipment.get_weapon_set_b_primary()` doesn't exist; the other set is `primary_weapons[1 - active_weapon_set]`. Bows-only loadouts drop no ammo; a bow in one set and a firearm in the other drops the firearm's type.
- Ammo pickups are a new `AmmoPack` item; `LootPickup` adds them straight to `AmmoInventory` instead of the inventory. The 15% ammo roll sits just before the gear roll, so no earlier drop's odds changed.

**Behavior:** pump shotgun reloads one shell per `cycle_time` and firing mid-reload stops it (needs a loaded shell); full auto fires from a held-input path; bolt/lever/revolver/crossbow/pump block on `cycle_time`; a full magazine won't reload; empty with no reserve plays the dry click and never the fire sound. Spread is sampled inside an ellipse (full width sideways, half up/down), so no pellet exceeds the stated half-angle; aiming halves it. Damage of one shot is split across pellets, each rolling its own crit.

**Sound:** `AudioManager` (8-player pool), `SoundLib`, `SoundLibrary` resource (all slots empty - the game is silent until `data/sound/sound_library.tres` is populated). Wired: fire, dry click, reload/cycle/shell insert, projectile impact (flesh for Enemy/Player, else stone; join group `surface_metal`/`surface_wood` to change), melee swing (Whip added to blade; Gauntlet to blunt; Shock Lance to pierce - the brief's lists missed them), enemy hit and death.

**Verified** with a scratch scene (deleted): magazine/reserve accounting, auto-reload, partial reload, dry fire, 10-pellet pump with shell-by-shell reload and interrupt, ~10 shots/s SMG, bolt cycle, bow (infinite, no magazine), swap cancelling a reload, ammo JSON round trip, serializer round trip and old-save fallback, smart drop type, pickup, HUD text, spread cone (max 12.0 deg of 16, aimed 7.2 of 8). Not verified: anything by ear or by eye - no audio exists, and the HUD layout and fire animations at full-auto rate haven't been looked at in a window.

## 2026-09-20 — Implementation Brief v4.1: Enemy Animation Pipeline

**Brief assumptions that didn't match the project:**
- **Arator's "broken textures / wrong animation"** was already solved in code: `FigmentBoss.gd` builds ORM materials per geoset and drives idle/walk/attack/death from real combat state. Rendered in a window to confirm both. Not done: material extraction and an import post-script (the script's `scale = 0.01` would have double-shrunk him, since the exporter already bakes 0.02). The one real problem was orientation, and it wasn't an import issue - **no enemy in the project ever turned toward the player**.
- **UAL clip names** in the brief (`Punching`, `HitReact`, `Stagger`, `Dying`, `Run`) don't exist. Real UAL1 names: `Idle`, `Walk`, `Jog_Fwd`, `Punch_Jab`, `Punch_Cross`, `Hit_Chest`, `Hit_Head`, `Death01`, `Spell_Simple_Shoot`. UAL has no dedicated stagger clip (UAL2 has `Hit_Knockback`); `Hit_Head` stands in. Clips must be read with the 4.7.1 binary - 4.5.1 imports 0 animations from these files.
- Godot's state machine has no "Any" state and transitions can't read a float `speed`, so `HumanoidAnimTree.tscn` (generated by `tools/generate_humanoid_anim_tree.gd`) has one condition-gated transition per source state, and `EnemyAnimationController.set_speed()` converts speed to `moving/stopped/running/walking` booleans. The tree's state machine resource is shared between scene instances, so the controller duplicates it per enemy.

**Added:** `AnimationSet`, `EnemyDefinition`, `EnemyAnimationController`, `HumanoidAnimTree.tscn`, `UALHumanoidModel.tscn`, three definitions (`glass_cannon`, `hollowed_shambler`, `directorate_soldier`), two animation sets (`ual_humanoid`, `ual_humanoid_ranged`). `Enemy.gd` gained `_apply_definition()`, `_apply_model()`, model turning toward the player (`model_forward_yaw_offset`: 0 for glTF/UAL +Z models, -PI/2 for Arator, whose front is his local +X. My first pass judged this from renders and used PI, which was wrong; the nose-bone direction measured against the direction to the player in a running scene is within 1-4 degrees at -PI/2), hit-react (throttled to 600ms), stagger on composure break, attack clip at telegraph start, and a death clip with a 1.5s linger (corpse leaves the `enemy` group and drops collision immediately). GlassCannon is fully definition-driven and uses `ual_humanoid_ranged` (a ranged enemy punching looked wrong).

**Camera/HUD:** `CameraSway` (roll/pitch lag + walking bob) on the player camera; bob uses `v_offset`/`h_offset` rather than `position` because `PlayerMeleeAttack`'s hit-shake tweens `position` from a captured start value and would fight a per-frame write. Vignette in `PlayerHUD`: off at full health in normal play (brief's DO NOT, which contradicts its own "normal = 0.3" line - flip `VIGNETTE_NORMAL_INTENSITY` to change), 0.35 in a Figment, ramps to 0.6 and red below 30% life, 0.5 flash on damage.

**Not wired:** definition fields `armor_value`/`evasion_value` (enemies have no mitigation model), spawn fields and rarity weights (no spawner reads them; `EnemyRarityComponent` rolls its own), the two faction definitions have no model yet.

## 2026-09-07 — Implementation Brief v4.0: Full Mod Pool Framework

Extracted the real Patch v4.0 doc (`documents/Project_Aether_Patch_v4_0.docx`)
rather than trust the brief's paraphrase - it changed the scope
significantly. Researched every guessed file/method name via a background
agent before touching anything (several were wrong, consistent with this
whole session's pattern): `WardComponent` has no `Constants.WARD_REGEN_
DELAY` or `_get_effective_delay()` and no link to a StatSheet at all;
`Ability.gd` has no `is_spell` field; `Player.take_damage()`'s third arg
is `source: Node`, not `is_spell`; `HealthComponent` has no `take_damage()`
(real name `apply_damage()`); `Weapon.gd` has no `secondary_scaling_grade`.
`ParryRiposteHandler.gd` was the one file name the brief got exactly right.

**Priority 6 (Alt Info restore) needed nothing** - it was never removed.
Confirmed by reading `ItemCard._input()`/`_render_alt_info()` directly:
hold-to-show, release-to-hide, inline content swap, no second card,
exactly as the brief itself describes as the desired end state. Skipped
entirely rather than touch already-correct code.

**Priority 1 - Ward Delay.** `WardComponent.REGEN_DELAY_SECONDS` (2.0) ->
`BASE_REGEN_DELAY_SECONDS` (4.0) + `REGEN_DELAY_FLOOR_SECONDS` (2.0),
`regen_delay_reduction` pushed in by `Player._apply_derived_stats()` the
same way `restoration_multiplier` already is (WardComponent has no
StatSheet reference of its own to read directly). Verified: 0 reduction
-> 4.0s, 1.0 reduction -> 3.0s, 10.0 reduction -> clamps to the 2.0s floor.

**Priorities 2/3 - ~50 new stat_keys, architectural deviation from the
brief's own literal ask.** Did NOT add ~50 individual `var` fields to
StatSheet.gd. Routed almost everything through `misc_bonus` instead - the
SAME existing Dictionary mechanism this project already uses for exactly
this shape of stat (`max_life`/`attack_speed`/`crit_damage`/etc.), extended
via `EquipmentComponent.MISC_BONUS_KEYS`. Several of the brief's own
listed stat_keys (`attack_speed`, `cast_speed`, `cooldown_recovery_rate`,
`flat_armor`, `flat_evasion`, `flat_ward`) turned out to be ALREADY real
and working under those exact names - adding parallel dedicated fields
for those would have silently double-counted them or forked into two
divergent code paths for the same effect. Added thin getter methods to
StatSheet.gd (`get_penetration()`, `get_physical_shred()`, `get_phys_
damage_shift()`, `get_skill_level_bonus()`, `get_ailment_*_bonus()`, etc.)
only where real combination logic was needed, matching the file's own
existing `get_crit_damage_bonus()` precedent.

**v3.9/v4.0 stat_key overlaps, resolved per "v4.0 supersedes on
conflict."** The doc's own "Physical Hit Build Mod Pool" restates 3 of
Patch v3.9's already-generated weapon affixes under new canonical names
with the same T1 values (`kinetic_impacting`/`piercing_lancing`/
`explosive_detonating` -> `increased_kinetic_damage`/`increased_piercing_
damage`/`increased_explosive_damage`) - renamed those 3 `.tres` files'
`stat_key`/`affix_id` rather than creating duplicates. Removed the old
v3.8-era generic `physical_dmg_increased` AFFIX_POOL entry (superseded by
the new doc-exact `increased_physical_damage`, 28-34% vs its own invented
16-20%). The 4 resistance affixes got a SECOND, "_pct"-less naming
(`fire_resistance` alongside `fire_resistance_pct`) - both now map into
the same `EquipmentComponent.RESISTANCE_AFFIX_KEYS` bucket rather than
migrating the 4 named rings' hand-authored implicits to the new name (a
real, unnecessary risk for zero benefit - both spellings already work).
New `all_elemental_resistance` (Fire/Cold/Lightning only, not Esoteric)
adds to all three buckets at once. `crit_damage_increased` (v4.0) and
the pre-existing `crit_damage` (v3.8c) both feed `get_crit_damage_bonus()`
now, treated as synonyms.

**Wired into real game systems** (verified via scratch tests, not just
code reading): Penetration/Physical Shred as real `DamageCalculator.
get_effective_resistance()`/`get_effective_armor()` functions (see gap
below for why they're not live-called yet); Player's own damage intake
(`take_damage()`) now handles % Physical damage taken as Elemental
(splits one hit into several typed sub-hits before mitigation), % Damage
from Mana before Life, reduced-damage-taken per category, and % of Armor
applying to Elemental hits; Ward on Parry and Increased Parry Window
Duration in `ParryRiposteHandler.gd` (window duration compounds with the
existing stance-based multiplier); Increased/Critical-Chance Riposte via
a temporary `finesse_crit_bonus` bump around one `roll_damage()` call
(no signature change needed anywhere); Skill Level scaling in `Ability.
_base_hit()` as a final-damage multiplier (8%/level, invented per the
brief's own "subject to balance tuning") rather than touching
`DamageCalculator.calculate()`'s signature; DoT Multiplier + Faster
Ailment Tick Rate in `StatusEffectComponent._apply_ignite()`, reading the
CASTER's StatSheet (not the DoT-carrier's - Enemies have no StatSheet to
read regardless), preserving total DoT damage while shortening the
interval per the doc; Increased Retaliation Damage in the one real
retaliation trigger that exists (`trigger_frost_armor_retaliation()`).

**Affix pool**: ~90 new AFFIX_POOL entries covering every remaining v4.0
mod pool (Ailment/Physical Hit/Spell Hit/Ranged/Parry/Healing/Offensive/
Retaliation/Defensive/Armor Base/Amulet Exclusive), doc-exact T1 values,
`_pool_for()` extended with new optional `slots` (Constants.EquipmentSlot
array) and `weapon_kind` ("melee"/"ranged"/"conduit", via `Weapon.
is_ranged`/`is_conduit`) filters - the granular slot-eligibility gating
`_pool_for()` never had before this patch.

**Real, honest gaps left open rather than forced or silently dropped**:
- **Penetration/Physical Shred have no live caller.** Enemy.gd has NO
  Armor or Resistance value anywhere in this project (only Resistance
  SHRED, a bonus damage-taken multiplier, not a mitigatable base value) -
  and Enemy files are explicitly on this same patch's own "Files to Leave
  Alone" list. The functions are real and tested; wiring them in requires
  giving enemies a real Armor/Resistance stat first, a bigger change than
  this patch's stated scope.
- **`evasion_to_spells` is inert.** This project's Evasion has no
  mitigation formula anywhere yet (a pre-existing, long-flagged gap) -
  there's nothing for this mod to redirect a percentage FROM.
- **Ailment application is still unconditional**, not chance-based.
  Every `applies_status_effects` hit in this project already applies
  100% of the time - `ailment_chance_[type]`/`ailment_ignore_chance` are
  real, queryable data, but the doc's own "Design Principles" describes a
  genuinely different application model (crits auto-apply, non-crits need
  invested chance) that would change how EVERY existing ability with
  `applies_status_effects` behaves - a real redesign, not a stat-wiring
  task, left for a dedicated pass.
- **`retaliate_on_block` has no consumer.** No general "passive block
  triggers a counterattack" mechanic exists to hook a binary mod into -
  the only retaliation trigger in this project is Frost Armor's own
  spell-bound one, which doesn't involve blocking at all.
- **New general-pool weapon mods (ailment/physical-hit/parry/etc.) are
  reachable via Cube crafting but not initial loot rolls.** `ItemRoller.
  roll()` still routes ALL weapon rolls through the Patch v3.9 damage-
  type-specific `.tres` library exclusively (`_roll_weapon_affixes()`),
  never the general `AFFIX_POOL` these new entries live in - only Cube
  crafting's `_pool_for_brand_tag()` path reaches them for weapons.
  Integrating the two weapon-affix sources at initial-roll time is a real
  follow-up, not attempted here given the added complexity to the
  existing prefix/suffix-cap logic.

Verified via 3 separate scratch tests (Ward delay/floor, misc_bonus
routing for a representative sample of new keys, penetration/shred
functions, resistance key unification, Ignite DoT-multiplier/tick-rate
math) plus headless loads of MainMenu/Hub/GeneratedMap - all clean.

## 2026-09-07 — Bug Fix: Finesse Crit Chance Should Be Multiplicative, Not Flat Additive

User-reported: Finesse's "+1% increased Critical Strike Chance per point"
was being applied as flat additive percentage points instead. The
addition itself doesn't happen where the user pointed - `StatSheet.
get_crit_chance_from_stats()` never took `base_crit_chance` as an input
at all, it only ever returned the raw Finesse fraction (`Finesse * 0.01`).
The actual `base + bonus` combination lives in `DamageCalculator.
get_crit_chance(base_crit_chance, finesse_crit_bonus)`, so that's where
the fix went: `base_crit_chance * (1.0 + finesse_crit_bonus)` instead of
`base_crit_chance + finesse_crit_bonus`. `finesse_crit_bonus` itself is
unchanged (still `Finesse * 0.01`, still pushed once per equipment change
via `Player._apply_derived_stats()`) - only how it combines with a
weapon/ability's own base crit chance changed. Verified with a scratch
test: 5% base + 7 Finesse now yields 5.35% (`0.05 * 1.07`), not the old
12% (`0.05 + 0.07`).

## 2026-09-07 — Bug Fixes: Duplicate Affix stat_keys, Unformatted Affix Descriptions

Two user-reported bugs from screenshots, both traced to real code before
fixing.

**Duplicate stat_keys.** Not actually in `ItemRoller.roll()` (verified via
its own earlier scratch test - already correct by construction, pool
entries are taken from a shuffled array without replacement, can't repeat
within one call). The real bug was in `CraftingSystem._random_affix_for()`
(used by both a single Cube add, `_add_weighted_affix()`, and a full
reroll, `_render()`) - it picked `pool[randi() % pool.size()]` with zero
awareness of what was already on the item, so casting the same category
Brand repeatedly (or a `_render()` reroll landing on the same stat_key
twice across different slots) could put e.g. three separate "+Prowess"
affixes on one item, exactly as the reported screenshots showed. Fixed by
adding an `exclude_keys` param that filters the pool before picking;
`_add_weighted_affix()` passes every `stat_key` already on the item,
`_render()` accumulates keys as it rebuilds the affix list slot by slot.
Verified with a scratch test: 40 repeated Cube crafts against the same
weapon with the same Brand produced exactly 2 affixes (the only 2
eligible for that category) and stopped cleanly instead of duplicating.

**Unformatted affix descriptions.** The Patch v3.9 weapon affix `.tres`
files' `description` field (`tools/generate_weapon_affixes.gd`) was
plain descriptive text with no value placeholder at all (e.g. "% increased
Kinetic damage") - `ItemRoller._roll_weapon_affixes()` then appended
"(Tier N)" onto that verbatim, so the card only ever showed the tier
label with no actual rolled number, exactly as reported. The OLD
`AFFIX_POOL` system never had this bug - its own `desc` entries always
carried a real `%d`/`%s` placeholder, substituted via `entry["desc"] %
round(value)` before the tier suffix is appended; the new weapon pool's
generator just never gave its descriptions the same placeholder. Fixed
both sides: regenerated all 96 `.tres` files with a real `%d%%`/`+%d`/
`%.1f%%` placeholder per affix (matching each one's actual doc-given
unit - flat stat/resource affixes get `+%d`, percentages get `%d%%`, the
2 Critical Strike Chance affixes keep the doc's own decimal precision via
`%.1f%%`), and `_roll_weapon_affixes()` now substitutes the rolled value
before appending the tier suffix, identical to the old system's own
pattern. Verified with a scratch test: sampled rolled descriptions now
read "28% increased Spell damage (Tier 2)" etc., not "(Tier 2)" alone.

## 2026-09-06 — Implementation Brief v3.9: Crafting Rarity, Weapon Affix Library, Enemy Rarity System

Extracted the real Patch v3.9 design doc (`documents/Project_Aether_Patch_v3_9.docx`) rather than trusting the brief's own paraphrase, since two things in it turned out incomplete or in conflict with the live codebase - flagged both to the user via AskUserQuestion before writing any code, per this session's standing rule.

**Priority 1 - Crafting Rarity Update.** `CraftingSystem._update_item_rarity(item)` (the brief's own file guess, `CraftingCube.gd`, doesn't exist - `CraftingSystem.gd` is the real one) recomputes rarity from `get_prefix_count() + get_suffix_count()` after every successful `craft_cube()` call (one funnel point covers every add/remove/reroll operation - `_add_weighted_affix()`/`_render()`/`_rectify()`/`_excise()`/`_cleave()`/`_sever()` all dispatch through it) - 0 affixes -> Common, 1-2 -> Uncommon, 3+ -> Rare, matching both the brief's own snippet and the doc's exact table. Unique/Mythic/`is_corrupted` items are never reclassified. New `EventBus.item_rarity_changed(item)` fires only when the rarity actually changes; `ItemCard.display_item()` now connects to it and re-renders (skipped while Alt Info is showing) so a card left open through a craft stays visually current instead of only updating on the next hover. Verified with a scratch test: 3 affixes added directly -> Common to Rare, signal fires with the new value.

**Priority 2 - Weapon Affix Library, 96 new `.tres` files.** The doc gives every affix's Tier-1 value range and Tier-1 item level, but never T2 and up for any of them - asked the user how to handle that gap rather than fabricating a table under "do not invent values." Per their direction: `data/affixes/weapons/<type>/*.tres` (9 damage types + generic + base-type-exclusive, `tools/generate_weapon_affixes.gd`, one-shot generator matching this project's established pattern for bulk `.tres` content) store ONLY the doc's real Tier-1 `value_min`/`value_max`/`min_item_level` - `ItemRoller`'s existing `TIER_DECAY`/`_tier_range()` scaling (the same mechanism every pre-existing `AFFIX_POOL` entry already relies on for exactly this "doc gives Tier 1 only" situation) derives weaker rolls at lower item levels, no invented numbers stored anywhere. `ItemAffix` gained `weapon_type_filter: Array[String]` (empty = universal). `ItemRoller.roll()` now branches: Weapons pull from this new pool (generic + damage-type-matching + base-type-exclusive, split into real prefix/suffix pools capped at 3 each, no duplicate `stat_key`s, gated by `min_item_level <= power_level`); every other item category keeps using the untouched original `AFFIX_POOL` path. Two corrections to the brief's own reading of the doc: "Conduit Only"/"Ranged Only" exclusives aren't tied to a fixed base-type list the way Rapier/Saber etc. are, so their `weapon_type_filter` uses the real conduit/ranged type keys already established in `tools/repair_item_requirements.gd`'s `WEAPON_STAT_MAP`. Verified with a scratch test across 400 rolls: 65 Rare weapons, 191 affixes total, zero duplicate keys, zero prefix/suffix-cap violations, correct tier-decay scaling on sampled values.

**Priority 3 - Enemy Rarity System, built alongside the existing `EnemyRank`, per user direction.** The brief's `EnemyRarity { NORMAL, ELITE, CHAMPION, ASCENDANT }` looked, at first read, like it might duplicate `Constants.EnemyRank { NORMAL, MAGIC, RARE, BOSS }` (already real, already spawn-weighted, already driving loot item-level) - asked the user rather than guessing whether to merge or separate them. Per their answer: `EnemyRank` is completely untouched (still drives loot item-level exactly as before); the new `EnemyRarity` is an independent second axis added via `EnemyRarityComponent` (`entities/components/`) and `EnemyAffix` (`data/enemies/`) - an enemy can be e.g. both `EnemyRank.MAGIC` and `EnemyRarity.ELITE` at once, the two never interact.
- **Stat scaling deliberately isn't in `EnemyRarityComponent._ready()`** the way the brief's own snippet does it - this project has a well-documented recurring bug where a CHILD node's `_ready()` runs before its PARENT's, and `Enemy.gd` already works around it for its own map-tier health scaling via a `call_deferred("_apply_map_modifiers")` specifically "so archetype subclasses' own health.max_health isn't overwritten." The component instead exposes pure query methods (`get_health_multiplier()`/`get_damage_multiplier()`); `Enemy._apply_map_modifiers()`/`get_outgoing_damage_multiplier()` call them at the already-correct, already-deferred time, and no longer early-return when there's no active Map (rarity scaling should still apply in the Hub). Values: Elite 1.5x/1.2x, Champion 3.0x/1.6x, Ascendant 8.0x/2.4x health/damage - invented (the doc names no numbers, Section 24-style deferred balance, same footing as every other invented growth curve already in this file).
- **A second, real timing bug caught by actually running it, not just reasoning about it**: the aura placeholder's `get_parent().add_child(light)`, called from `EnemyRarityComponent._ready()` while its parent Enemy was still mid-`add_child()` in `GeneratedMap._spawn_enemy_at()`, threw "Parent node is busy setting up children" on every single spawn in a real headless run of `GeneratedMap.tscn`. Fixed with `add_child.call_deferred(light)`.
- Spawn weights (`Constants.ENEMY_RARITY_SPAWN_WEIGHTS`, 75/20/4/1) live in `Constants.gd` as the brief's own "read from config, not hardcoded" ask - same role `ENEMY_RANK_SPAWN_WEIGHTS` already plays for the other axis. `GeneratedMap._spawn_enemy_at()` calls `EnemyRarityComponent.roll_and_attach(enemy)` before `add_child(enemy)`.
- 4 starter `EnemyAffix` .tres seeded exactly as specified: `dreamer` (Champion, Entropic damage + Figment drop conversion), `pack_aggressive` (Elite/Pack), `champion_aura_damage` (Champion), `ascendant_resilient` (Ascendant). Champion/Ascendant roll 1-2 from their own pool, Elite rolls 1 from the Pack pool, Normal rolls none - verified over 120 real spawns (weights 75/20/4/1): all 4 tiers observed, health/damage multipliers and name colors matched Constants exactly for every tier.
- Name color wired into the REAL enemy nameplate system, `ui/player_hud/EnemyHealthBar.gd`/`PlayerHUD.gd` (no `HealthBarUI` node exists on Enemy itself - health bars are pooled, PlayerHUD-owned Controls positioned every frame, not per-enemy children, per that file's own header). New `EnemyHealthBar.set_name_color()`; `PlayerHUD._update_enemy_health_bars()` reads the enemy's `EnemyRarityComponent` (if any) and applies it.
- Drop conversion is a real, wired stub, not fully implemented, per the brief's own DO NOT: `Enemy._maybe_drop_loot()` checks for a `converts_drops` affix first and short-circuits the entire normal cascade (all-or-nothing, matching the doc) into `_drop_converted()`, which for `"figments"` reuses the existing, already-working `FigmentRoller.roll_for_drop()` rather than half-building a second Figment-rolling path - Item Rarity/Quantity bonus is real, aggregated data (`EnemyRarityComponent.get_effective_rarity_bonus()/get_effective_quantity_bonus()`) but not yet fed into that roll.
- **Left as a known gap, not implemented this pass**: the doc's "Ascendant... Boss-style health bar with damage trail" - Ascendant enemies still get the regular floating `EnemyHealthBar` (now correctly colored orange), not `BossHealthBar`. The existing boss-bar is a `EnemyRank.BOSS`-gated singleton (one at a time, top-of-screen); routing Ascendant-rarity-but-not-Boss-rank enemies through the same slot raises a real question (what happens if both are in combat at once) the doc/brief don't resolve, so it was left alone rather than rushed.
- Champion aura mechanics and drop-conversion tier/count scaling remain visual-placeholder/stub only, per the brief's own explicit DO NOT list.

## 2026-09-06 — Bug Fix: Weapons Silently Destroyed on Every Save

User-reported: "Inventory is not persisting between saves — items are
being lost on save/load." Diagnosed with real logging first, not a guess
- added `[SAVE]`/`[LOAD]`/`[APPLY]` instrumentation to `SaveManager.
save_game()`/`load_game()` and `InventoryScreen._build_stack_entries()`,
then reproduced with a real `ItemRoller`-rolled weapon + a ring in
`GameState.owned_loot` through an actual `save_game()` -> `load_game()`
round trip.

**Root cause, found from the logs, not guessed**: `data/items/item_
serializer.gd:54` (`to_dict()`) read `item.base_damage` on a `Weapon` -
a field that hasn't existed since `Weapon.gd` split it into `base_damage_
min`/`base_damage_max`/`rolled_base_damage` (`get_base_damage()` as the
accessor) in an earlier patch; `item_serializer.gd` was never updated to
match. The property access throws a runtime error that ABORTS the rest
of `to_dict()` and returns `{}` (Dictionary's default) instead of the
dict built so far - confirmed directly in the logs: `[SAVE]` still
reported "2 dicts serialized" (the empty dict still got appended), and
the saved JSON held a literal `{}` in the weapon's slot. On load, `from_
dict({})` hits its own `if d.is_empty(): return null` guard immediately,
and the null gets filtered out before reconstruction - the weapon is
gone. Same stale field on the read side too (`item.base_damage = d.get
(...)`), though in practice it's never reached since `to_dict()` never
produces real weapon data to begin with.

**Scope**: every Weapon in `owned_loot` on every save, 100% reproducible,
not intermittent. Every other item type (Armor/Shield/Brand/FigmentItem/
plain Item) round-trips fine - they never touch this code path. This is
likely also why armor/shield-only inventories "worked" while anyone
carrying a spare weapon in their bag would silently lose it.

**Fix**: `to_dict()` now writes `base_damage_min`/`base_damage_max`/
`rolled_base_damage`; `from_dict()` restores all three (`get_base_
damage()` already exists as the accessor everywhere downstream needs the
effective value - no new field needed). Verified with a second real
round trip: a rolled weapon's `base_damage_min`/`max`/`rolled_base_
damage`/`get_base_damage()` all match exactly before and after. Removed
the diagnostic logging once the round trip passed clean, per the user's
own "keep it until it passes" instruction.

## 2026-09-06 — Implementation Brief v3.8d: Requirements Display, Damage Label, Card Null Fix

**Priority 1 - `_stat_sheet_for_card()` null fix, root cause narrower than
reported.** Not really "player node not in the scene tree (shop, menu
contexts)" - `ItemSlotButton._make_custom_tooltip()` calls `display_item()`
on a freshly-`instantiate()`'d `ItemCard` BEFORE returning it, i.e. before
Godot's tooltip system ever adds the card to the SceneTree - so
`get_tree()` itself is null at that exact moment for EVERY hover, not
just ones with no Player. The brief's own proposed fix (`get_tree().
get_first_node_in_group("player")`, then check if `player` is null) still
crashes on that unconditional `get_tree()` call before ever reaching its
own null check - confirmed by reproducing the exact crash in a scratch
test. Fixed by checking `get_tree()` itself first, then falling back to
`GameState.player_stat_sheet` (the same instance `Player.gd` assigns
itself to at boot) exactly as the brief intended. Verified: a Worn Rapier
against a fresh 4-Prowess baseline now correctly shows a 3.6 stat
contribution with zero Player node anywhere in the tree.

**Priorities 2/3 - Level & Stat Requirements, added alongside (not
replacing) the existing system.** `Item.gd` already had a REAL, ENFORCED
requirement gate (`stat_requirement`/`stat_requirement_value`, one stat
only, checked by `EquipmentComponent._requirement_block_reason()` on
every `equip()`) using `item_level` itself as the level gate at full 1:1
scaling - not missing, as the brief assumed. What that system genuinely
can't do is gate on TWO stats at once (several weapon types here need a
primary + secondary), which the brief's 3 separate `prowess_requirement`/
`finesse_requirement`/`resolve_requirement` int fields do support. Added
those plus `level_requirement` to `Item.gd`, explicitly marked display-
only and left the old fields and `_requirement_block_reason()` completely
untouched, per the brief's own "enforcement is a separate pass" DO NOT.
**Flagging for the user**: the new `level_requirement` table is
deliberately more lenient than raw `item_level` (e.g. item_level 84 ->
`level_requirement` 80, but the ACTIVE gate still checks the real
`item_level` of 84) - until a future pass repoints enforcement at the new
fields, the card's displayed requirement and the actual equip-block will
disagree for roughly 750 of the ~1000 generated items (every one with
`item_level > 10`). This mismatch is an inherent, known consequence of a
deliberate two-pass rollout the brief itself describes, not a bug in this
pass - flagging the size of it since it's larger than "temporary rough
edge" might suggest.

New `tools/repair_item_requirements.gd` (GDScript + `ResourceSaver`, same
pattern as every other `repair_*.gd` here - not the brief's own "Python,
batch approach" snippet, which has no way to read/write a `.tres`
Resource at all) populated all 1004 items: 751 weapons/shields got real
stat requirements (0 unmapped - every real weapon/shield type resolved),
253 armor/accessories got `level_requirement` only. Two corrections to
the brief's own `WEAPON_STAT_MAP`: **(1)** "gauntlet" - Worn Gauntlet's
own weapon type - is missing from every one of the brief's lists
entirely; mapped to single Resolve, matching its established v3.8
identity as this project's first conduit-flavored weapon (Aetheric
damage, `flat_resolve` implicit), consistent with every other main-hand
conduit (wand/staff/athame/spell_gauntlet) already being single-Resolve.
**(2)** the brief's prose calls out "battle_rifle (high damage line)" and
"crossbow (bleed line)" as Prowess+Finesse dual-stat, contradicting its
own single-Prowess/single-Finesse entries for those same two ids in its
own executable `WEAPON_STAT_MAP` - no per-line table exists to actually
tell which specific lines would differ (unlike `repair_weapon_lines.gd`'s
real per-line table), so the repair script follows the brief's own
literal, executable dict: both stay single-stat across every line.

**Priority 4 - weapon card label.** "X Attack Power" -> "X Damage" in
both `_build_attack_power_lines()` label lines (the primary line and the
scaffolding-only "gain_as_damage" conversion line).

**Priority 5 - requirement display.** Alt Info panel now shows "Requires
Level N" / "Requires A Prowess / B Finesse / ..." (only non-zero stats
listed) for both Weapon and generic Item, replacing the old single-stat
"Requires: N StatName" line that read off the OLD `stat_requirement`
field (kept `Item Level: N` as-is - distinct concept, tier/roll context,
not the same number as the new `level_requirement`). Main card shows the
same two lines in red at the bottom, AND tints the border/badge/title
red, but only when `_check_requirements_met()` returns false - nothing
shown at all when requirements are met. That check reads `GameState.
player_level` (kept live-synced by `Player._on_leveled_up()`, so this
still gives a real answer in the same shop/menu contexts Priority 1's fix
targets) and the same `_stat_sheet_for_card()` used everywhere else on
this card, rather than requiring a live `Player` reference the way the
brief's own snippet did.

## 2026-09-06 — Bug Fix: Item Card's Attack Power Bonus Missing Mastery

User-reported: "the blue number on the item card isn't being properly
updated with how much damage you get from your Attack Power." `ItemCard.
_get_stat_contribution()` (the blue bonus number next to a weapon's
Attack Power line) computed `stat_ap * grade_mult` only - `Weapon.
_base_hit()`'s real formula (`DamageCalculator.calculate()`) applies
Mastery on top: `effective_grade_multiplier = grade_multiplier * (1.0 +
mastery_bonus)`. The card's number was correct at zero Mastery for the
weapon's damage type, but understated the real contribution - and never
moved - once Fate Board Slates gave that tag any Mastery. Fixed by
resolving the weapon's effective damage type (infused if set, else
native, same as `_base_hit()`) and folding `stat_sheet.get_mastery()`
into the multiplier the same way. Verified with a scratch test: a
weapon with 0.5 Mastery on its damage type now shows the same number the
real formula independently computes (13.5, not the pre-fix 9.0).

## 2026-09-06 — Implementation Brief v3.8c: Crit Damage Fix, Starting Gold, Brand Shop

Third stat-system bug report in a row - researched against the real code
first, as always. Almost the entire "Constants.gd stat system fix"
priority turned out to already be correct (done in v3.8, verified again
in v3.8b): the enum, `STAT_NAME`/`STAT_GLOSSARY`/`DAMAGE_TYPE_MAIN_STAT`,
`get_attack_power_from_stats()`/`get_spell_power_from_stats()`/`get_crit_
chance_from_stats()`, `Weapon`/`Ability._base_hit()`, `Player._apply_
derived_stats()`, and `player_baseline.tres` all already matched the
brief's own proposed code byte-for-byte in most cases. A repo-wide grep
for every old `Stat.*` enum reference found zero live hits - two comment-
only mentions in one-shot, already-run generator scripts (`generate_bow_
lines.gd`, `generate_conduit_lines.gd`) were renamed for cleanliness, no
behavior change.

**The one real bug**: gear's `crit_damage` affix (rolled by `ItemRoller`,
"+15-20% increased Critical Strike Damage") was never actually applied.
`EquipmentComponent.MISC_BONUS_KEYS` didn't include `"crit_damage"`, so
`compute_misc_bonuses()` silently dropped every such affix, and all 3
call sites of `DamageCalculator.get_crit_damage_multiplier()` (`ability.
gd`, `weapon.gd`, `StatSummaryBuilder.gd`) called it with no argument,
always taking its default 0.0 bonus. Fixed by adding `"crit_damage"` to
`MISC_BONUS_KEYS`, adding `StatSheet.get_crit_damage_bonus()` (converts
the summed percent-unit affix total to a fraction), and passing it at all
3 call sites. Did NOT adopt the brief's own proposed `get_crit_damage_
bonus()` body (`equipment_bonus.get("crit_damage", 0.0)`) - `equipment_
bonus` is keyed by `Constants.Stat` enum for the 3 core stats only,
`crit_damage` lives in the separate `misc_bonus` dict alongside max_life/
attack_speed/etc.; the brief's version would have compiled fine and
silently kept the bug alive. Verified with a scratch test: a `+18%`
`crit_damage` affix now correctly yields a `1.77` multiplier
(`1.5 * 1.18`) instead of a flat `1.5`.

**Starting Gold.** `GameState.reset_to_defaults()` (the real new-game
initializer, called from `MainMenu._on_new_game_pressed()` - no separate
`_initialize_new_game()` exists) now sets `gold = 1000000` instead of `0`.
`SaveManager.load_game()` (Continue) already restores `gold` from the
save JSON and never touches `reset_to_defaults()`, so the brief's own
"don't reset gold when continuing" caveat needed no change.

**Brand Shop.** New Hub interactable (`entities/interactables/brand_shop/
BrandShop.gd`+`.tscn`), same proximity-and-`E` pattern as `GearShop`/
`SpellTestShop`, placed at `(0, 0, -8)`. Reuses the Hub's existing shared
`ShopScreen` via `open_with()` rather than building a second shop UI from
scratch (`ShopScreen` already handles the gold check/deduct/button-
disable/ItemCard-hover-tooltip machinery both other shops use) - added
one small extension, an optional `"repeatable"` entry flag, so Brand
rows stay buyable after a purchase instead of `ShopScreen`'s normal
permanent post-purchase disable (GearShop/SpellTestShop entries don't set
it, so their behavior is unchanged). Sources its brand list from the real
`Constants.BRAND_RARITIES` (26 ids, one per `data/brands/instances/
*.tres`) instead of the brief's own hardcoded price table, which named 2
brands that don't exist in this project at all (`amalgam`, `facsimile`/
`imbue` - explicitly cut per `Brand.gd`'s own header, no `BrandRarity.
LEGENDARY` entries exist to price) and one with a wrong id (`hollow_brand`
vs the real `hollow`) - deriving the list from `Constants` means it can
never drift from what's actually purchasable. Price by `BrandRarity` tier
(Common 50/Uncommon 200/Rare 800/Legendary 5000, per the brief) - a real
Legendary Brand would price correctly if one is ever added back. Also
skipped the brief's proposed `ItemAffix`-based grant (`is_brand = true`
on a new `ItemAffix`) - real Brands are `Item` subclasses (`Brand extends
Item`, loaded from their own `.tres` files), not affixes; `ItemAffix.
is_brand` exists but nothing in the project reads it. `_buy()` instead
`load()`s and `duplicate()`s the real Brand resource and appends it to
`GameState.owned_loot`, the same mechanism `LootPickup`/`GearShop` already
use. Added `EventBus.brand_purchased(brand_id)`/`gold_spent(amount)` per
the brief, emitted from `_buy()` - no consumer yet, same "real emit site,
no listener required" footing `brand_consumed` already had. Verified with
a scratch test: purchase grants a correctly-typed, independently-
duplicated `Brand` instance and fires both signals; all 26
`BRAND_RARITIES` ids resolve to a real file.

## 2026-09-06 — Implementation Brief v3.8b: Post-v3.8 Bug Sweep + Channel/Spark/Winter's Eye Reworks

Follow-up brief framed as bug reports against what v3.8 just shipped, plus
several new mechanics. Researched every claim against the real code before
touching anything (this session's standing rule) - three of the brief's
own root-cause claims turned out wrong or already-fixed, one bug was real
but mis-located, and one investigation surfaced a second, more systemic
bug the brief didn't know about.

**Priority 1 - stat bugs.**
- **1a "Prowess not providing Attack Power"** - `Weapon._base_hit()` /
  `StatSheet.get_attack_power_from_stats()` were already correct. The
  real cause was 1c below: gear implicits granting Prowess/Finesse/
  Resolve were silently non-functional, which reads the same as "my
  stat isn't doing anything."
- **1b starting stats** - `data/stats/instances/player_baseline.tres`
  had `prowess=finesse=resolve=10` (a v3.8 placeholder) instead of the
  intended `prowess=4, finesse=7, resolve=4`. Fixed.
- **1c/1d stale implicit stat keys + names, and a second bug found
  underneath.** v3.8's own `repair_stat_migration.gd` only remapped
  `Item.stat_requirement`/`Weapon.scaling_stat` - it never touched
  `ItemAffix.stat_key`/`description` on hand-authored implicits (Frayed
  Belt, Vitality Pendant, Tarnished Ring, Worn Gauntlet still read
  `flat_strength`/`flat_vitality`/`flat_instinct`/`flat_enigma`, which
  `EquipmentComponent.AFFIX_STAT_KEYS` no longer recognizes - contributed
  nothing while still showing old text). While fixing this, found that
  **all 14** hand-authored items with a single affix (those 4 plus the 5
  named rings and 5 starter weapons) never actually set `ItemAffix.
  is_implicit = true` on it, despite their own description text saying
  "(implicit)" - `is_implicit` defaulted to `false`, so ItemCard's
  implicit/explicit split (which reads the flag, not the string) rendered
  every one of them as an explicit mod. New `tools/repair_implicit_
  affixes.gd` (same one-shot pattern as `repair_weapon_lines.gd`) fixed
  both across all 4 item directories: 14 affixes flagged `is_implicit`,
  4 stat keys remapped (value preserved, per the brief - except Tarnished
  Ring, see Priority 4), 2 display names renamed (Vitality Pendant ->
  Prowess Pendant; a `gen_rune_shield_arcane_rune_shield.tres` surfaced by
  the same scan, "Arcane Rune Shield" -> "Resolve Rune Shield", same old-
  stat-name pattern).

**Priority 2 - weapon set persistence, real root cause found via data-flow
tracing (not guessing, as the brief demanded).** `EquipmentComponent.
get_all_equipped_refs()` (feeds `GameState.equipment_refs` via `sync_
equipment()`) deliberately excludes `primary_weapon`/`offhand` - those
live only in `GameState.weapon_set_refs`, written only by `sync_weapon_
sets()`. That call existed at exactly two places: the Set A/B toggle
button and the in-game tap-X-to-swap handler - **never** on a plain
equip/unequip. So equipping a new weapon into the currently-active set
(the common case) updated the live `EquipmentComponent` correctly but
never touched `GameState.weapon_set_refs`; the next zone transition's
`Player._apply_saved_loadout()` read the stale array and re-equipped the
OLD weapon. Confirmed with a real scratch test (equip -> sync_equipment
only -> stale; add sync_weapon_sets -> correct; fresh EquipmentComponent
restored from GameState -> weapon survives) before and after the fix.
Fixed by having `InventoryScreen._on_item_selected()`/`_on_doll_slot_
pressed()` also call `GameState.sync_weapon_sets()`. This is also why the
same symptom kept getting reported as "already fixed" in earlier
patches - every previous investigation checked whether `_apply_saved_
loadout()` correctly READ `weapon_set_refs` (it does) without checking
whether ordinary equipping ever WROTE to it (it didn't).

**Priority 3 - item border color, real bug found in 3 places, none of
them ItemCard.gd.** `ItemCard._render_item()`'s border was already
correctly rarity-based. The actual bug (weapon slot buttons coloring by
damage type instead of rarity) was duplicated in `InventoryScreen.
_item_color()`, `CraftingScreen._item_color()`, and `GearShop.
_item_color()` - all three fixed to rarity-only. Left `ItemCard.
_render_ability()`'s damage-type border alone - that one is intentional
(v3.8's own design rationale: distinguishing spells by element), and the
brief's examples were all item types, not abilities.

**Priority 4 - ring implicits.** All 5 rings already carry an implicit
(4 resistance, 1 stat) once the Priority 1c `is_implicit` fix above
landed - "Tarnished Ring has no implicit" was the same bug as 1c, not a
missing implicit. Its value (18, calibrated for the old 6-stat system) was
still out of range for the brief's new ring-implicit tiers, so it was
re-rolled fresh under that spec instead of just remapped: item_level 1 ->
Low tier -> +4 Finesse (implicit).

**Priority 5 - ItemCard mod ordering/coloring.** `_render_item()` now
places sockets before implicits, implicits in gold (`IMPLICIT_COLOR`)
instead of blue, and the dividing line only between implicit and explicit
groups when both are non-empty (never before implicits, never at all if
either group is empty).

**Priority 6 - Character Screen.** Removed the stale six-stat `HintLabel`
paragraph; added a `PrimaryStatsRow` of large PROWESS/FINESSE/RESOLVE
labels above the columns. The existing column labels (Prowess/Attack
Power/Main Hand Damage/Main Hand Crit, Finesse/Evasion/Max Health/Life
Regen/Max Ward/Armor, Resolve/Spell Power/Max Mana/Mana Regen/Move+Sprint+
Action Speed) already matched the brief's spec exactly - no relabeling
needed. "Live on gear equip/unequip" is automatic since `PauseMenu.
_toggle_screen()` never allows this screen and InventoryScreen open at
the same time.

**Priority 7 - XP bar trail.** Added a second shader-material layer
(`_xp_trail_clip`, brightened `modulate`) behind the existing fill that
snaps instantly to the new ratio on every XP gain, while the existing
fill tweens up to meet it - inverse of the health bar's damage trail, as
specified.

**Priority 8 - Flame Jets channel rework.** Was a fixed-duration channel
started on cast (deliberately, per v3.8's own comment, to avoid a bigger
resource-model change). Now genuinely hold-to-channel: cuts off
immediately (no grace tick) on key release or Mana hitting 0, and drains
`CHANNEL_MANA_DRAIN_PERCENT` (8%) of its resource cost every `CHANNEL_
MANA_DRAIN_INTERVAL` (0.15s) while held, on top of the existing upfront
cost. Scoped to real player-held casts only - Slate auto-cast Flame Jets
(explicitly zero-resource-cost) skips both the hold-check and the drain.
`CastTimeHandler` already fires CHANNELED abilities' `_cast()` immediately
with no interruptible windup, so "not interruptible by damage" needed no
change.

**Priority 9 - Winter's Eye.** Already had a working periodic-tick-while-
traveling architecture (contrary to the brief's "deals burst damage on
arrival" framing) - updated to the brief's new constants (`ORB_SPEED` 8.0,
`SHARD_RADIUS` 6.0, `MAX_DURATION` 3.0), capped each tick to the `MAX_
SHARDS_PER_TICK` (3) nearest enemies instead of hitting everyone in
radius, and added a cosmetic spin while traveling.

**Priority 10 - Spark rework + Shock.** New non-stacking Shock status
effect (`StatusEffectComponent`, same `_apply_timed()` pattern as
Electrocute/Unraveling/Slow): +20% Lightning damage taken, 4s, refresh-
on-reapply, no stun. Wired into `Enemy.take_damage()` via `get_shock_
multiplier()`. `spark.tres` now applies `"shock"` instead of
`"electrocute"` - Thunder Javelin/Thunder Sweep keep Electrocute,
unchanged. `SparkCrawler` already had working nearest-enemy seeking
(contrary to the brief's "moves randomly" framing) - reworked from an
instant heading-snap to a lerped `TURN_SPEED`-gated turn, and added
random wandering when no enemy is in range (previously held a fixed
heading).

**Priority 11 - Flame Wall reticle.** The shared aiming reticle was one
reusable circular Torus mesh for every ground-targeted ability, including
Flame Wall - which is actually a `BoxMesh` wall (width x `WALL_THICKNESS`,
oriented perpendicular to the caster->target line, per `FlameWallField.
gd`). `PlayerAbilityCast._show_reticle()`/`_update_reticle()` now swap in
a matching flat rectangle (reading `FlameWallField.WALL_THICKNESS`
directly rather than duplicating it) with the same `look_at()` orientation
FlameWallField itself uses, for Flame Wall specifically.

**Priority 12 - Shock in Constants.** Added `"shock": DamageType.
LIGHTNING` to `STATUS_EFFECT_DAMAGE_TYPE` and `"shock": "Shocked"` to
`STATUS_EFFECT_NAME`.

## 2026-09-06 — Implementation Brief v3.8: Six Stats to Three, Weapon/Spell Card Redesign

User pasted "Implementation Brief v3.8" (a zone-transition performance
fix, collapsing the six-stat system to three, weapon/spell card
redesigns, and an Alt-hold revision). The stat rewrite alone touched 13
`.gd` files plus a ~1000-file data migration - the largest single brief
this project has taken on. Researched first, as established this
session, and found the brief's own Priority 1 root cause disproven by a
direct empirical test - flagged before writing any code, alongside two
real architectural questions the stat rewrite raised.

**Priority 1 (ItemRoller autoload) - skipped, confirmed with the user.**
The claimed root cause ("static vars reset every scene change in
Godot") was tested directly: a static var on a `class_name RefCounted`
script, bumped in one scene, checked in a second after a real
`get_tree().change_scene_to_file()` call - it persisted correctly (1,
not reset to 0). `ItemRoller._candidate_meta_cache` is a `Dictionary`
guarded by `if _candidate_meta_cache.is_empty(): _build_candidate_meta_
cache()`, and nothing anywhere clears it, so it already only builds once
per process lifetime. Third brief in a row with a disproven root-cause
claim (weapon-set persistence in v3.6b, ItemDatabase eager-loading in
v3.7, this one) - user agreed to skip rather than build a fix for a bug
that isn't there.

**Priority 2 (six stats to three) - two real forks, confirmed with the
user before touching ~1000 files.** Vitality/Strength/Instinct/Arcane/
Enigma/Intellect collapse to Prowess/Finesse/Resolve. The brief's own
per-line damage formula snippets turned out to be exactly what
`DamageCalculator.calculate()` already computes internally (`power :=
base + stat_value * effective_grade_multiplier`) - "DO NOT change
calculate()'s signature" reconciles cleanly once read that way: only
what `Weapon._base_hit()`/`Ability._base_hit()` pass AS `stat_value`
changes (now `get_attack_power_from_stats()`/`get_spell_power_from_
stats()`, always Prowess/Resolve regardless of damage type - a real
simplification versus the old per-damage-type stat lookup), `calculate()`
itself is untouched.

1. **Data migration.** Every already-generated item's `stat_requirement`
   (an int under the OLD 6-value enum, silently reinterpreted as a
   different stat under a 3-value one - the exact class of bug already
   caught once with `EquipmentSlot` in Patch v3.5) and every weapon's
   `primary_scaling_stat`/`secondary_scaling_stat` (Patch v3.6b strings
   like "instinct," now naming stats that don't exist) needed a real
   remap, not just renumbering. Proposed and got sign-off on: Vitality/
   Strength -> Prowess, Instinct -> Finesse, Arcane/Enigma/Intellect ->
   Resolve - mirrors the brief's own damage-type reassignment for the 4
   stats it covers. New `tools/repair_stat_migration.gd` ran across all
   4 item directories - 1004 items scanned, 913 `stat_requirement` values
   and 644 scaling-stat strings remapped. Unlike Patch v3.7's
   `base_damage` repair, `stat_requirement`'s field name/type didn't
   change, so a plain `load()`/re-save sufficed - Godot doesn't validate
   an enum-typed property's stored int against the enum's current range,
   so the OLD value round-trips through `load()` intact to remap.
2. **Crit chance/damage formula.** `DamageCalculator.get_crit_chance()`/
   `get_crit_damage_multiplier()` had their own hardcoded per-point
   formulas separate from `calculate()` (which the brief protects), and
   Intellect (crit damage's old source) isn't a stat anymore at all.
   Confirmed: crit chance becomes additive (`base_crit_chance +
   StatSheet.get_crit_chance_from_stats()`, replacing the old `x(1 +
   instinct*0.03)` multiplicative one), crit damage multiplier drops to a
   flat 1.5x with an optional bonus-fraction param defaulting to 0.0 -
   purely gear-affix-driven going forward (`crit_damage` is a "removed
   expression" per the brief's own list), no consumer wired to it yet.

**"Removed expressions" (max_life, life_regen, max_mana, mana_regen,
attack_speed, cast_speed, move_speed, crit_damage, debuff_effectiveness,
resilience, stamina) - real, judgment-scoped wiring, not blanket
"add and forget."** `EquipmentComponent.compute_misc_bonuses()` (new,
mirrors `compute_resistance_bonuses()`) sums these into `StatSheet.
misc_bonus`. Six got REAL consumers because something already,
actively depended on their old stat-derived value and would otherwise
have silently broken: `max_life`/`life_regen` (Health), `max_mana`/
`mana_regen` (Mana), `flat_resilience` (already existed, pre-v3.8,
previously fully decorative - now real, replacing Vitality's DoT-
mitigation role), and `attack_speed`/`move_speed` (`Player.get_action_
speed_multiplier()`/`get_move_speed_multiplier()`, both load-bearing
multipliers used throughout combat/movement that would have been left
calling a compile-broken `Constants.Stat.INSTINCT` otherwise - found
these two only because the FIRST headless compile check after editing
`Constants.gd` surfaced them as real "Cannot find member INSTINCT"
parse errors, not because a grep caught them ahead of time). `cast_speed`
feeds Patch v3.7's existing `StatSheet.cast_speed_bonus` field directly.
`crit_damage`/`debuff_effectiveness`/`stamina` (and `move_speed`'s own
pool entry once attack/move speed's split was decided) stay descriptive-
only in `ItemRoller.AFFIX_POOL` - same "real affix, no formula to feed
it yet" footing every other under-specified pool entry in this project
already has (flat_evasion, the 4 resistance affixes, skill_cooldown_
reduced). `StatusEffectComponent._debuff_effectiveness_multiplier()` now
returns a flat 1.0 (was Intellect-derived) since debuff_effectiveness
has no wired consumer.

**A real bug caught only by the headless compile check, not a grep.**
Two live, load-bearing references to `Constants.Stat.INSTINCT` in
`Player.gd` (`get_move_speed_multiplier()`/`get_action_speed_multiplier()`)
weren't in the brief's own suggested `grep -rn "VITALITY\|STRENGTH\|..."`
research pass results the FIRST time through, since they were further
down the file than the block already fixed - the first post-edit
headless load surfaced them immediately as parse errors ("Cannot find
member INSTINCT"), cascading into ~20 unrelated-looking compile failures
across the whole dependency graph until traced back to the two real
lines. A second full-project grep (this time for bare `.vitality`/
`.strength`/etc. field access, not just `Constants.Stat.X`) caught one
more real one - `Player._ready()`'s own fallback `StatSheet.new()`
default-value block - before the migration script ran.

**Priority 3 (Weapon card redesign).** Border-color-by-rarity turned out
to already be true for the Item card type (`display_item()` already used
`Constants.ITEM_RARITY_COLOR`, not damage type - only the Ability card
uses an element color, and Priority 4 doesn't ask to change that) - no
change needed there. New Attack Power display (white base + blue stat
bonus, `_build_attack_power_lines()`/`_get_stat_contribution()` mirroring
`Weapon._base_hit()`'s own formula so the card can't drift from a real
swing) replaces the old flat damage line. Scaling Grade moved to Alt
Info. Socket count text replaced with real socket art (`SocketRow`, an
inner `Control` subclass with its own `_draw()`) - required a genuine
new `Item.sockets` field (Patch v3.6b's `max_sockets`-does-double-duty
model couldn't represent "filled vs. empty" at all): `max_sockets` stays
the item type's overall CAP (raised by Bore/Corruption, completely
unchanged), `sockets` is how many of those a specific rolled instance
actually has (`ItemRoller.roll()`, 0 to `max_sockets` inclusive, same
"the base sets a ceiling, the roll picks a point under it" shape affix
tiers already use) - chosen specifically because it coexists with the
existing Bore/Corruption code with zero changes there, instead of
re-plumbing a tested system for a UI-only requirement.

**Priority 4 (Spell card redesign).** Motion Value and Predicted Damage
removed from the main ability card (Scaling Grade moved to Alt Info
too); Cast Type added (reusing Patch v3.7's `Ability.cast_type`); status
effects now show their real display name (`Constants.STATUS_EFFECT_
NAME`) instead of the raw id, which the card was silently doing wrong
before this pass touched it.

**Priority 5 (Alt Info revision) - a real behavioral removal, not just a
content change.** The old Alt-hold system (`autoloads/AdvancedTooltip.gd`,
a whole second `CanvasLayer` with its own floating `ItemCard` instance,
click-to-pin, full tier ranges, clickable stat glossary links) is gone
entirely - deleted, unregistered from `project.godot`'s autoload list.
`ItemCard.gd` now listens for Alt directly via its own `_input()` while
Godot's native tooltip system is already showing it, and swaps its OWN
content between the normal card and a new, much narrower Alt Info panel
(Scaling Grade, Primary/Secondary Scaling, Item Level, stat requirement)
in place - no second window, no clicks, release Alt and it swaps back.
Caught and fixed a bug in the brief's own Alt Info snippet along the way:
`if item.stat_requirement > 0` would silently skip the line for a
Prowess (0) requirement - fixed to `!= -1`, matching the "-1 means no
requirement" sentinel already used everywhere else in this project.

Verified with a scratch functional test (not just scene-load checks) -
26/26 checks passed, covering the new derived-stat formulas, the crit
formula, real damage rolls end-to-end through both Weapon and Ability,
the data migration's actual output, `compute_misc_bonuses()`, the socket
roll, `ItemCard` building real content for both an item and an ability,
the Alt Info in-place swap, and `AdvancedTooltip`'s full removal. Full
headless regression sweep across `Hub`/`TestArena`/`PinnacleArena`/
`InventoryScreen`/`CraftingScreen`/`FateBoardEditor`/`CharacterScreen`/
`AbilitiesScreen` came back clean.

---

## 2026-09-02 (newest) — Implementation Brief v3.7: Spell Power Floor, Cast Times, Damage Ranges

User pasted "Implementation Brief v3.7" (7 priorities: spell damage fix,
cast_type system, Cast Speed stat, a weapon-set persistence bug, damage
roll ranges, load-time optimization, dynamic stat cards). Researched
first, as established this session, and found the biggest reconciliation
need yet - two of the seven priorities described bugs/premises that
don't reproduce against the real code, and a third needed a materially
different mechanism than specified to avoid a 15+-call-site refactor.
All three were raised via AskUserQuestion before writing anything.

**Priority 4 (weapon set persistence) - skipped, confirmed with the
user.** `Player._apply_saved_loadout()` (Player.gd:304) already does
`equipment.active_weapon_set = GameState.active_weapon_set`, positioned
correctly after both weapon sets' items are equipped - this exact fix
already exists, dated to the dual-weapon-set work in Patch v3.4/v3.5.
`GameState.save_state()`/`restore_state()` and `EquipmentComponent.
weapon_set_a`/`weapon_set_b` (the brief's own proposed fix target) don't
exist in this codebase at all - the real persistence already runs
through `sync_weapon_sets()`/`weapon_set_refs`/`active_weapon_set`,
fully wired since Patch v3.5. User agreed to skip rather than build a
fix for a bug that isn't there.

**Priority 6 (ItemDatabase / lazy loading) - skipped, confirmed with the
user.** The stated root cause ("640+ .tres files preloaded eagerly at
startup") doesn't hold - zero `preload()` calls exist for any item
resource anywhere in this project; items already load lazily via
`load()`. The one real cost found (`ItemRoller` building its ~750-file
metadata cache on first loot roll, not at startup) is a different,
narrower thing than what was described. User agreed not to add a new
autoload for a problem that isn't there.

**Priority 1 (spell damage floor) - built with a lower-blast-radius
mechanism than specified, confirmed with the user first.** The "single-
digit spell damage" root cause is real and already documented in this
codebase's own history: Implementation Brief v3.3 deliberately gave
spells `base_weapon_damage = 0` in `DamageCalculator.calculate()` (no
floor), and this brief's fix (a Conduit spell-power floor) is the right
shape - but its own mechanism (`caster.get_active_conduit()`, threaded
through every `Ability.predict_damage()`/`roll_damage()` call) would
have touched 15+ call sites across `PlayerAbilityCast.gd` and 6
`entities/effects/*_field/*.gd` scripts. Built instead as `StatSheet.
conduit_spell_power`, recomputed by `Player._on_equipment_changed()`
from `equipment.primary_weapon` (checked for `is_conduit`, per user
direction - offhand Conduits don't contribute) - the same "cache on
StatSheet, zero call-site changes" pattern `equipment_bonus`/
`increased_damage_generic` already established. `Ability._base_hit()`
now passes `stat_sheet.conduit_spell_power` instead of a hardcoded `0.0`
into the unchanged, existing `DamageCalculator.calculate()` - the "More
multiplier pipeline" stayed completely untouched, per the brief's own
DO-NOT.

**Priority 2 (cast_type system).** `Ability.gd` gained `cast_type`
(INSTANT/CAST_TIME/CHANNELED)/`base_cast_time`/`base_recovery_time`/
`channel_duration`. New `entities/player/CastTimeHandler.gd` component
on Player, wired into `PlayerAbilityCast._try_cast()` at the one real
choke point that function already has (after mana/cooldown checks pass,
before the actual per-ability `_cast()` dispatch) - INSTANT and
CHANNELED both complete synchronously with zero behavior change (several
abilities, e.g. Flame Jets, already run their own bespoke channel loop
entirely separately, untouched); only CAST_TIME abilities (Comet 1.2s,
Winter's Eye 0.8s, Meteor 1.6s, Black Hole 1.0s - the 4 real matches from
the brief's table that exist in this project; "purity_from_within"/
"blinkstrike" don't) actually gain a real, interruptible windup.
`Player.take_damage()` interrupts a CAST_TIME cast - `is_casting()` is
only ever true mid-CAST_TIME by construction (INSTANT/CHANNELED never
set it), so this can't accidentally interrupt either of those, no extra
type check needed, satisfying the brief's own DO-NOT for free.

**A real `@onready`-ordering bug, caught by the headless load check, not
by reading the diff.** The first pass had `PlayerAbilityCast._ready()`
connect to `_player.cast_time_handler.cast_completed` directly - crashed
with "Invalid access... on a base object of type 'Nil'" on every scene
load, since Godot calls a child's `_ready()` before its parent's, and
`cast_time_handler` (a `Player` `@onready` var, PlayerAbilityCast's own
sibling) isn't resolved yet when PlayerAbilityCast (a child of Player)
runs its own `_ready()`. Exactly the "Godot @onready timing bugs" class
this project has hit before - fixed by moving the connection into
`Player._ready()` itself, which runs last (after every child's own
`_ready()`), so both components are guaranteed live there.

**Priority 3 (Cast Speed stat).** `StatSheet` gained `cast_speed_bonus`/
`cooldown_recovery_rate` (both additive percentage pools, recalculated
every stat refresh, never cached) plus `get_effective_cast_time()`/
`get_effective_cooldown()`/`apply_cast_speed_to_cooldown_conversion()`.
Divides by `(1.0 + bonus / 100.0)`, not the brief's own literal
`(1.0 + cast_speed_bonus)` - that formula only works if the stat were a
raw fraction (0.20), but `Constants.CAST_SPEED_TIERS` (added, 5 tiers)
and the whole rest of this project treat percentage stats as raw numbers
like 20.0 - another internal inconsistency in the brief itself, caught
and fixed the same way DamageCalculator/every other percentage pool in
this codebase already works. One new Slate Affix Pool stub added
(`spell_cast_speed_to_cooldown_recovery.tres`, tag "spell") for the
Cast Speed -> Cooldown Recovery conversion Slate mod - not wired to any
consumer yet, same "data before mechanic" footing as every other Slate
Affix Pool stub.

**Priority 5 (damage roll ranges).** `Weapon.gd`'s single `base_damage`
replaced with `base_damage_min`/`base_damage_max`/`rolled_base_damage`
(`get_base_damage()` returns the rolled value if set, else the range's
midpoint) - and the same pattern for a Conduit's `spell_power_min`/
`spell_power_max`/`rolled_spell_power`/`get_spell_power()`. `ItemRoller.
roll()` now rolls both on an actual drop. New `tools/
repair_damage_ranges.gd` split every one of 651 real weapon `.tres`
files' old `base_damage` into `±15%` min/max (Conduits got `spell_power_
min`/`max` set from the same source value too, since Patch v3.6b's
Conduit generator used `base_damage` to mean Spell Power before this
field existed) - caught its own bug before running: 17 of 651 files had
`base_damage` exactly matching the class's old default (10.0), which
Godot never serializes, so "no `base_damage` line in the file" had to
mean 10.0, not 0, or those 17 items would have silently ended up with a
broken 0/0 range. `Weapon._base_hit()` now calls `get_base_damage()`
instead of reading the removed field directly.

**Priority 7 (dynamic stat cards).** `ItemCard.gd` (the real file - no
`ItemTooltip.gd`/`BaseItem`/`ArmorItem` exist in this project) now shows
the rolled damage/spell power value when one exists, falling back to the
range display otherwise; implicits now render in their own section above
the rolled-affix list, matching Section 18's own implicit/explicit
distinction; the scaling grade line now also shows `primary_scaling_
stat` (e.g. "A Instinct") using the existing `Constants.ScalingGrade.
keys()[grade]` lookup rather than adding a redundant new `grade_to_
letter()` function that would return the exact same letters. The brief's
"must update on stat/equip changes via EventBus" turned out to already
be satisfied by construction, not by wiring new signals - `ItemCard` is
rebuilt fresh (`display_item()` called anew) every single hover via
Godot's `_make_custom_tooltip()` hook, so it already reads live instance
data on every show; no caching/staleness to fix.

Verified with a scratch functional test (not just scene-load checks) -
24/24 checks passed, covering the conduit spell-power floor, all three
CastType behaviors (including the interrupt/no-interrupt distinction),
Cast Speed's conversion math, the damage-range repair's real output, and
ItemRoller's new rolling. Full headless regression sweep across `Hub`/
`TestArena`/`PinnacleArena`/`InventoryScreen`/`CraftingScreen`/
`FateBoardEditor` came back clean.

---

## 2026-09-02 (newer) — Implementation Brief v3.6b: Weapon Line Repair, Bows, Conduits, Ascendant

User pasted "Implementation Brief v3.6b" - two systemic bugs across every
Section-25-generated weapon (`scaling_grade` stuck at C regardless of
line identity; implicits stored as inert `flavor_text` prose instead of
real affixes), plus new Shortbow/Longbow/Conduit weapon lines and a new
Tier-3 corruption outcome.

**A real architecture question, asked before touching any of 500+
files.** The brief's own repair table lists up to TWO (stat, grade) pairs
per line (e.g. `rapier_line1: [("instinct", 1), ("strength", 3)]`), but
`Weapon.scaling_grade` is a single field, and the stat it governs is
derived from damage type (`Constants.DAMAGE_TYPE_MAIN_STAT`) - which
doesn't even reach Instinct or Vitality at all today. Worse, the table's
first-listed stat routinely DIDN'T match a line's real damage-type-implied
stat (rapiers are native Piercing -> Strength, but the table leads with
Instinct) - meaning the brief assumes a real per-weapon-line multi-stat
scaling model this project doesn't have, and `DamageCalculator.gd` was
explicitly off-limits to build one in. Asked rather than guessed, since
getting this wrong would mean redoing the repair across every weapon
file. User direction: only the FIRST tuple's grade sets the real
`scaling_grade` field; every tuple's stat name becomes new, purely
descriptive `Weapon.primary_scaling_stat`/`secondary_scaling_stat`
metadata, not wired into damage calculation at all - multi-stat scaling
stays a future system.

**Repair script** (`tools/repair_weapon_lines.gd`, run via `tools/
repair_weapon_lines.tscn`) - a GDScript tool script, not the brief's own
"Python preferred," since this project has zero Python tooling and
`ResourceSaver.save()`/`load()` can rewrite real `.tres` Resources
directly rather than hand-parsing Godot's resource text format; same
one-shot-generator convention as `tools/generate_base_types.gd`. Verified
the brief's own 64-line table against every real `base_line_id` in
`data/weapons/instances/*.tres` before running it (exact match, no
missing/extra lines) and confirmed all 511 weapon files were clean in
git before running, so a mistake would be trivially recoverable. Repaired
504 files (the other 7 are hand-authored pre-Section-25 singles with no
`base_line_id`, correctly skipped); an S-grade line (`grades[0][1] == 0`)
gets its `flavor_text`'s `"- Implicit: ..."` suffix stripped and no affix
added, everything else gets a real `ItemAffix` (`is_implicit = true`,
`stat_key`/`value` from the table, `display_name` from the table's
`rename` or a humanized `stat_key`) appended to `affixes`, with the same
suffix stripped off `flavor_text` so the implicit isn't duplicated as
both prose and data. Idempotent - safe to re-run.

**Shortbow & Longbow** (`tools/generate_bow_lines.gd`, 32 new files: 16
each, 2 lines × 8 tiers). Same field conventions as every other generated
weapon - `base_damage` from the brief's own per-tier range averages
(matching `generate_base_types.gd`'s own `_parse_range_avg()`),
`native_damage_type` = Piercing (matching the existing hand-authored
`worn_bow.tres`), `stat_requirement` = Strength at 0.5/item_level (the
established formula, confirmed against real crossbow tier data before
reuse). Tier display names are simple, shared placeholders - the brief
explicitly scopes real naming to a separate pass.

**Conduits** (`tools/generate_conduit_lines.gd`, 108 new files: 9 types
× 2 lines × 6 tiers). `Weapon.gd` gained `is_conduit`/
`conduit_stance_type`/`spell_page_tag`/`unleash_copy_count`. "Spell
power" maps onto the existing `base_damage` field rather than a new one -
Conduits are still real `Weapon` instances routed through the same equip
system even though actual spellcasting is independent of the weapon slot
(`WeaponStance.gd`'s own header already noted this). `native_damage_type`
(Aetheric) and `is_two_handed` (true only for Staff) both follow the one
real precedent already in the project (`worn_staff.tres`) rather than
inventing a new scheme - every other Conduit type stays one-handed so a
main-hand + offhand pair is actually equippable together, matching the
whole point of having separate Rod/Grimoire/Tome/Talisman/Fetish offhand
foci. Only Rod line 1 was explicitly called "lower spell power" in the
brief - applied a 60% reduction (this project's own invented number,
flagged as such) to just that one line, not the rest of the offhand
types, since the brief didn't say to.

**Ascendant** (new Tier-3/Major corruption outcome, `CorruptionOutcome.
Ascendant`, registered in `CorruptionSystem._MAJOR`): upgrades a Weapon's
`scaling_grade` by one step (B->A, etc.), near-misses (logged, not an
error) on an already-S-grade Weapon or any non-Weapon Item, and emits
the new `EventBus.grade_ascended` signal. The brief's own "pick one
random scaling grade stat" reduces to "the only one there is" given this
project's single-`scaling_grade`-field reality established above.

Verified with a scratch functional test (not just scene-load checks) -
23/23 checks passed on the first run, confirming the repair script's
real output (grades, affixes, stripped flavor_text), all four new
weapon families' field values, offhand-Conduit equip routing (Patch
v3.5's `is_offhand` routing exercised against real new data), and
Ascendant's upgrade/near-miss/signal behavior. Full headless regression
sweep across `Hub`/`TestArena`/`PinnacleArena`/`InventoryScreen`/
`CraftingScreen`/`FateBoardEditor` came back clean.

---

## 2026-09-02 — Implementation Brief v3.6: Slate Affix Pool, Cube Combinations, Shard of Tharsis Rework

User pasted "Implementation Brief v3.6" (a new Slate affix pool, richer
Cube Brand-combination logic, and a 4-tier Shard of Tharsis corruption
model). Priorities 2 and 3 (the Cube, the Shard) turned out to already
exist in full - `CraftingSystem.craft_cube()`/`corrupt()`, wired into a
real, working `ui/crafting/CraftingScreen.gd` - using a materially
different design (a single weighted category-tag pick instead of named
brand-pair/triple combinations; a flat 8-outcome corruption list instead
of a tiered, named-outcome one). The existing version's own comments
already flagged itself as an "invented placeholder" pending exactly this
kind of real design pass (Section 24 "Deferred Design"), so - confirmed
via AskUserQuestion rather than assumed - this became a rewrite of that
placeholder logic, not a second parallel system. Brief's own file names
(`BaseItem`, a `brand_id`-string-keyed `CraftingCube`) didn't match this
project's real classes (`Item`, `Brand.item_id`/`category_tag`) either,
same reconciliation pattern as every brief before this one.

**Slate Affix Pool** (Priority 1, genuinely new - no existing
equivalent): `data/items/SlateAffix.gd` extends `ItemAffix` (tag/
is_conditional/condition_description/is_behavior_modifier), and
`systems/crafting/SlateAffixPool.gd` is a lazily-scanned static pool over
`data/slates/affix_pool/*.tres` - same directory-scan-and-cache
convention as `ItemRoller`/`BrandRoller`, not a true autoload (nothing
here needs to be a persistent Node). 36 stub `.tres` files (3 per tag x
12 tags: the 9 real `Constants.DamageType` values plus "spell"/"attack"/
"generic", matching `Slate.category_tag_override`'s existing precedent
for non-damage-type tags) generated via a new `tools/
generate_slate_affix_stubs.gd` tool script, same one-shot-generator
pattern as `tools/generate_base_types.gd`. `Constants.DAMAGE_TYPE_TAGS`
added (lowercase string -> `DamageType` enum) since nothing mapped
between the two before this. Not used by any real hand-authored Slate
yet - those still carry their own fixed `SlateModifier` list; this is
scaffolding for a future procedural Slate-affix roll.

**The Cube** (Priority 2): new `systems/crafting/
BrandCombinationResolver.gd`, keyed on real `Brand.item_id` (this
project's 26 actual Brand instances), not the brief's own assumed
`brand_id` values - "hollow_brand" doesn't exist, the real id is
"hollow"; "distill"'s real `category_tag` is "resource" not "mana";
"hone"/"inscribe" share the SAME real tag ("skills"), not separate
"attack"/"spell" tags the brief assumed. Rather than inventing new
"hybrid_armor_evasion"-style pool names with no real data behind them,
every recognized combination resolves to a LIST of real
`ItemRoller.AFFIX_POOL` tags to union-roll from instead - Anneal+
Attenuate rolls from the combined armor+evasion pool, Calcine+Galvanic+
Quench from fire+cold+lightning, etc. Same Brand x3 caps the roll at
Tier 3-or-better (this project's Tier 1 is best, opposite the brief's
own "T1-T3 floor" phrasing, which reads as a minimum in a
higher-is-better scheme - translated to a cap, not a floor).
Unrecognized combinations still fall back to the original weighted-
any-present-tag pick, unchanged.

Two of the brief's own Brand reassignments were NOT applied, deliberately:
Refine (kept as its existing, doc-sourced "boost every affix's value"
behavior, not repointed at a new `quality` field) and Rectify (kept as
"reroll existing affix values," not repurposed into "upgrade one affix's
tier"). Both are already doc-referenced, tested mechanics with real
Brand `flavor_text` describing them to players - silently redefining an
established identity is different from filling in a genuinely
unspecified number, so these two were left alone. `Item.quality`
(0-30) still got added as the brief asked, just left unwired to Refine -
inert scaffolding for a future mechanic, not a redefinition of a working
one.

**Shard of Tharsis** (Priority 3): new `CorruptionSystem.gd`/
`CorruptionOutcome.gd` replace the flat 8-outcome weighted list with the
brief's 4-tier model (Minor 55% / Significant 30% / Major 12% / Extreme
3%), all 22 named outcomes implemented as-listed (none added, matching
the brief's own DO-NOT). `CraftingSystem.corrupt()` is now a thin
wrapper delegating to `CorruptionSystem.corrupt()`, so `CraftingScreen.
gd`'s existing Dictionary-shaped call site needed zero changes. The
existing `Item.is_craftable`/`RETAIN_CRAFTABLE_CHANCE` gate (a SEPARATE
restriction beyond "already corrupted," already wired into the Cube too)
was kept alongside the new tier model rather than replaced - the brief's
own `corrupt()` only checked `is_corrupted`, it didn't mention this gate
at all, so dropping it would have been a real regression to already-
working Cube behavior. Adapted field/API names throughout: `sockets` ->
`max_sockets` (this project already uses that one field as both current
and cap), `implicit_count()` -> `get_implicit_count()`, a 10-tier bound
-> `ItemRoller.TIER_COUNT` (5, this project's real tier count).
`Unmade`'s "elevated item level, capped at 91" turned out to already
match this project's real generated-catalog ceiling exactly (`tools/
generate_base_types.gd`'s highest tier) - not an arbitrary number
carried over blind.

`GearAffixPool` (the brief's own stub target for Convert/Aetheric Surge)
was NOT built as a stub - a real, working equivalent already exists
(`ItemRoller.AFFIX_POOL` + `_pool_for_brand_tag()`, the same pool the
Cube's own category-Brand rolls already draw from), so those two outcomes
call it directly instead of a no-op placeholder. `ImplicitPool`/
`SpecialCorruptionPool`/`UniquePool` ARE genuinely new (no existing
equivalent anywhere) and stayed real stubs per the brief - each logs a
`push_warning()` and returns null/empty.

**Veiltouch** (Major-tier outcome) is the one real gear/Slate crossover -
pulls a random `SlateAffix` (falling back across `Constants.
DAMAGE_TYPE_TAGS.keys()`, not `.values()` as the brief's own snippet
had it - that would have passed a raw `DamageType` int where
`SlateAffixPool.get_random_affix()` expects a string tag, a bug in the
brief itself caught while translating it), duplicates it onto the item
as a real explicit `ItemAffix`, and marks the item via `set_meta()` so it
can only trigger once per item, exactly as specified.

Verified with a scratch functional test (not just scene-load checks) -
27/27 checks passed, catching one real bug along the way:
`BrandCombinationResolver.resolve_tags()`'s declared `-> Array[String]`
return type crashed at runtime on its own `Dictionary`-sourced return
values, since a GDScript `const Dictionary`'s Array values are untyped
`Array`, not `Array[String]`, even when every element inside is a
String - fixed with an explicit copy-into-typed-array helper. Full
headless regression sweep across `CraftingScreen`/`Hub`/`TestArena`/
`PinnacleArena`/`InventoryScreen`/`FateBoardEditor` came back clean.

---

## 2026-09-01 (newer) — Implementation Brief v3.5: Slot Cuts, Throwable Stacks, Affix Scaffolding, Brand Rarity

User pasted "Implementation Brief v3.5" (rings 4→2, cut Sidearm/Conduit/
Secondary as equipment slots, throwables become inventory stacks, affix
data-structure scaffolding, Brand rarity/drop weights). Like v3.3/v3.4
before it, the brief's own file names and assumed slot model didn't match
what's actually built here - researched first (as established this
session), found two real reconciliation points, and used AskUserQuestion
rather than guessing:

1. **Sidearm isn't its own slot** - it's the 3rd slot inside the existing
   two-full-weapon-SET system (tap X swaps Set A/B, each holding Primary/
   Sidearm/Offhand, built per an earlier v3.4 user request). User
   confirmed: collapse each set to just Primary+Offhand, keep the A/B
   swap feature. Sidearm/Conduit weapon types now equip into Primary or
   Offhand based on hand type, same as the brief asked.
2. **`Affix.gd` would have duplicated the existing `ItemAffix`** class,
   already used in 29 files (ItemRoller, EquipmentComponent, StatSheet,
   CraftingSystem, tooltip UI, dozens of `.tres` instances). User
   confirmed: extend `ItemAffix` in place instead of building a parallel
   class and migrating everything to a 3-way array split.

Also found, by actually checking file names/enum values/existing
instances before writing anything: `EquipmentScreen.tscn` doesn't exist
(the real screen is `ui/inventory/InventoryScreen.tscn`); `PlayerEquipment.
gd` doesn't exist (`EquipmentComponent.gd`); `BaseItem.gd` doesn't exist
(`Item`, in `item.gd`); Brands and the Cube/CraftingSystem already exist
in full (the brief's own Brand list matches this project's `data/brands/
instances/` almost exactly, only Brand rarity weighting was actually
missing); zero Wand/Athame/Rod/Tome/Fetish/Charm/Grimoire/Talisman weapon
instances exist yet (only a single hand-authored `worn_staff.tres`), so
the brief's `is_main_hand`/`is_offhand` mapping had nothing real to touch
beyond the field additions themselves; every existing weapon `.tres`
already sat at `equip_slot = PRIMARY_WEAPON` regardless of type, so no
data migration was needed for weapons at all.

**Rings 4 → 2.** `EquipmentComponent.rings` shrank from a 4-slot array to
2; `_equip_ring()` was already generic over `rings.size()`, no change
needed there. `InventoryScreen`'s paper doll dropped `RingBottomLeft`/
`RingBottomRight`, keeping `RingTopLeft`/`RingTopRight` (renamed to
`RingLeft`/`RingRight`) - already symmetric, one per side, with zero
layout changes needed.

**Sidearm/Conduit/Secondary cut as slots.** `EquipmentComponent` lost
`sidearm_weapons`, `conduit`, `secondary_throwable` entirely. `offhands`
widened from `Array[Shield]` to `Array[Item]` so an offhand-type Weapon
(a future Rod/Tome/etc.) can sit there alongside a Shield - `get_total_
armor()`/`compute_ward_bonus()` guard with `is Shield` since a Weapon
offhand item has no `armor_value`/`ward_value`. `Weapon` gained `is_main_
hand`/`is_offhand`; `equip()` now special-cases `item is Weapon` and
routes by those fields before falling through to the general `equip_slot`
match (which still governs every non-weapon slot, unchanged).
`InventoryScreen`'s `ExtraRow` (Sidearm/Conduit/Secondary buttons) is
gone outright - equipping was already generic (`_on_item_selected()`
calls `equipment.equip(item)` with no explicit target slot; doll buttons
were always just display + unequip targets), so removing the row is the
entire UI-side change.

**A real bug caught by testing, not by reading the diff:** the first pass
just deleted the 3 retired `Constants.EquipmentSlot` enum entries
outright and let Godot renumber everything after them (OFFHAND 6→5,
AMULET 9→6, BELT 10→7, RING 11→8). `Item.equip_slot` is stored as a raw
int in every `.tres` file - Shields/Amulets/Belts/Rings included - so
this silently repointed every one of those files' stored slot at whatever
enum entry happened to land on that number now, without touching the
files themselves. A scratch functional test (equip real rings through
`EquipmentComponent`, not just load-check the scene) caught it
immediately - rings stopped equipping at all, since their stored int (11)
no longer matched any live enum value. Fixed by pinning every surviving
entry to its ORIGINAL explicit int (`OFFHAND = 6`, `AMULET = 9`, etc.)
instead of letting the enum renumber - `SIDEARM_WEAPON`(5)/`CONDUIT`(7)/
`SECONDARY_THROWABLE`(8) are simply retired, not reassigned. Also
incidentally found (not touched, out of scope): 15 pre-existing
`data/items/instances/gen_grenade_*.tres` items authored at the old
`SECONDARY_THROWABLE`(8) slot - now permanently unequippable, which is
correct given throwables aren't equipment anymore, but they were never
converted into real `ThrowableStack` instances either since the brief
only asked for the resource shape, not a content migration.

**Throwable stacks.** New `data/items/ThrowableStack.gd` exactly per the
brief (quantity/max_stack/can_use()/consume()). `Player.active_throwable`
+ `use_throwable()`, bound to a new `throw_secondary` input action
(middle mouse - no existing "secondary action" key actually existed in
this project's input map to reuse, despite the brief's phrasing).
`EventBus.throwable_used` fires on consume; `PlayerHUD` shows an icon +
count in the top-right corner (mirroring the top-left status-effect row),
showing "0" plainly rather than hiding. How a stack gets acquired or
selected as active is explicitly out of scope here (no crafting/
acquisition system invented, per the brief's own DO-NOT list) - starts
null.

**Affix scaffolding**, via the extend-in-place path: `ItemAffix` gained
`affix_id`/`display_name`/`min_item_level`/`is_generic`/`damage_type`/
`is_implicit`. `Item` gained `get_prefix_count()`/`get_suffix_count()`/
`get_implicit_count()`/`can_add_prefix()`/`can_add_suffix()` (Rare+ gate
for a 3rd prefix/suffix, matching the brief's own `rarity >= 2`) as
filters over the existing single `affixes` array rather than a 3-way
split - zero migration for the 29 files already reading `affixes`.
`StatSheet` gained `apply_affix()` as a single dispatch point (reusing
`EquipmentComponent.AFFIX_STAT_KEYS`/`RESISTANCE_AFFIX_KEYS` rather than
duplicating those tables) plus new `increased_damage_generic`/
`increased_damage_by_type` buckets, wired in additively alongside (not
replacing) the existing `compute_stat_bonuses()`/`compute_resistance_
bonuses()` pipeline - zero regression risk to the two stat categories
that already worked, since nothing currently generates an
`"increased_damage"`-keyed affix for the new buckets to consume yet
anyway (`ItemRoller` affix generation is explicitly a separate pass, per
the brief).

**Brand rarity.** `Constants.BrandRarity`/`BRAND_RARITIES`/
`BRAND_DROP_WEIGHTS` added, mapped 1:1 against the brief's own list minus
Facsimile/Amalgam/Imbue (never implemented as real Brand instances in
this project - see `Brand.gd`'s own header). `BrandRoller.roll()` now
rolls a rarity tier weighted by `BRAND_DROP_WEIGHTS` first, then picks
uniformly within that tier, replacing the previous fully-uniform pick
across every Brand regardless of power.

Verified with a scratch functional test exercising real `EquipmentComponent`/
`StatSheet`/`Item`/`Player`/`BrandRoller` calls (not just scene-load
checks) - 25/25 checks passed after the enum fix above. Full headless
regression sweep across `Hub`/`TestArena`/`PinnacleArena`/
`InventoryScreen`/`CraftingScreen`/`FateBoardEditor` came back clean.

---

## 2026-09-01 — Comment Trim, Navigable Fate Board, Clean Slate Shapes

**Comment verbosity.** User: "I need you to work on not over-commenting a
lot. Theres a LOT of line bloat from comments about how I've asked you to
do this for a certain thing." Going forward, code comments explain what
something does and how it works, not "user asked for X on date Y" - that
history belongs here, not in the source.

**Fate Board made large and navigable.** User: "Make the Fate Board large
and navigable. Make it so that you can hold LMB to move it around and
look around the board. And utilize RMB to 'drop' a slate from the held
item so you aren't holding it for too long." `FateBoardGrid.GRID_SIZE`
went from 32 to 150 (`ANCHOR_CELL` recentered to (75, 75) to match), and
its `_gui_input()` gained click-vs-drag disambiguation: an LMB press
records its start position, and if a subsequent motion event (with the
left button in its `button_mask`) moves past a 6px threshold, the grid
switches into panning the parent `ScrollContainer`'s scroll offset
directly instead of ever firing `cell_clicked` on release. RMB drops the
currently-held Slate (`drop_requested` signal, new) when one is pending,
or falls back to its old remove-at-cell behavior when nothing is held.

**Clean Slate shapes.** User: "any make it a clean shape for self
contained slates, but show the walls for separate slates. As in if I put
in one slate, its one solid shape instead of 7 squares in a shape."
`_draw_walls()` now only draws a grid line on a cell edge when the two
cells it separates belong to different placements (or one side is
empty) - two cells from the same placed Slate read as one solid shape
with no internal lines.

Verified with a scratch scene-load test (`FateBoardGrid._gui_input()`
called directly with synthetic `InputEventMouseButton`/`InputEventMouseMotion`
objects) - caught two real GDScript gotchas along the way, both in the
test harness rather than the actual code: lambda closures
(`func(): flag = true`) capture local variables **by value**, not by
reference, so a plain bool local never reflected a signal firing inside
one - fixed by capturing a single-element array instead, which is a
reference type. And an initial drag-pan check dragged in the direction
that would push `scroll_horizontal` negative from its starting 0, which
correctly clamps back to 0 and looked like a no-op - fixed by dragging
the other way, which has room to move. All 7 checks pass; full headless
regression sweep across `FateBoardEditor.tscn`, `Hub.tscn`,
`TestArena.tscn`, and `PinnacleArena.tscn` came back clean.

---

## 2026-08-31 (even newer) — Damage-Trail Tween on Health Bars, Cleaner Boss Fill

User: "tween with damage on the health bars, with the damaged portions
being a lighter color" + "for the boss health bar... let's make the fill
more clean." Both bars gained the classic WoW-style health bar behavior:
the main fill drops instantly to the new (lower) value, while a wider,
lighter "trailing" sliver stays behind at the OLD value and drains down
to catch up over 0.45s - a heal snaps both together instead, since
there's no damage to trail behind. `EnemyHealthBar` draws it as a second,
wider rect underneath the main fill; `BossHealthBar` feeds a second
`trailing_fraction` shader uniform. The boss bar's fill also dropped its
blocky hash-noise "vein" texture (the actual "not clean" culprit) for a
smooth vertical gradient - kept the pulsing glow at the fill edge, which
read as a good "menacing" touch rather than noise.

**A real, if inconclusive, bug hunt along the way:** the first
implementation used a `Tween`/`tween_method()` for the drain animation
(matching this project's existing XP-bar-fill pattern in `PlayerHUD.gd`).
It silently never worked - the tween was created successfully, reported
`is_valid() == true`, the `MethodTweener` came back non-null, yet its
callback never fired even once across 400 headless frames, confirmed
with a debug print. A minimal isolated diagnostic (a bare `Node`
creating a tween in its own `_ready()`) worked perfectly in the same
environment, so the issue was somehow specific to creating the tween
inside a method call on a dynamically-instantiated `Control` rather than
a scene-tree-rooted `Node`'s own `_ready()` - never fully root-caused.
Not chased further because the fix was simpler than the investigation
would have been: `_process(delta)`-driven linear interpolation, which is
already this exact file set's own established pattern (`HitMarker.gd`
right next to these two uses a timer in `_process()`, not a Tween).
Verified with a scratch test - flagged one real timing-measurement
lesson in the process: `SceneTreeTimer` waits and `_process(delta)`
accumulation are both real-wall-clock-based and agree with each other
given enough real elapsed time, but a short wait (0.5s) checked
immediately on resume can read a still-mid-flight interpolation as
"stuck" when it's actually just not finished yet - not a bug, just too
tight a margin between two independently-real-time-based waits. Confirmed
by widening the wait to 2s: the trail reached its exact target.

---

## 2026-08-31 (newest) — 8-State Hit Markers, Enemy Health Bars, Boss Bar

**Hit marker redesign**, per a user reference image laying out the full
state matrix (the old marker only had 3 states: white/gold/nothing).
Color now encodes WHERE a non-kill hit landed (white = normal body, gold
= weakpoint) - but a KILL is always red regardless of where, so red needs
its own sub-encoding: a small perpendicular tick on each arm marks a roll
crit (used by all 3 colors), and a wider gap right at the center marks a
weakpoint (only shown on kills - white/gold already carry "weakpoint" via
color for non-kills, so a non-kill weakpoint hit doesn't also need the
gap). 8 total distinct glyphs, matching the reference image's own count
exactly (2 white + 2 gold + 4 red). `EventBus.hit_landed` grew from one
bool to three (`is_critical`, `is_critical_spot`, `is_kill`) - `is_kill`
is computed at each real hit-resolution call site (`PlayerMeleeAttack.
_deal_damage()`, its own Riposte branch, `Projectile._hit_enemy()`) by
checking `target.health.is_alive()` immediately after `take_damage()`,
since `HealthComponent.apply_damage()` updates `current_health`
synchronously before returning - no separate "was this the killing blow"
tracking needed.

**Enemy health bars.** New `EnemyHealthBar.gd` - a floating world-
projected bar + name label, shown per enemy when either the crosshair is
aimed at them (a camera-forward raycast, same pattern `PlayerAbilityCast.
_get_ground_target_point()` already uses) or they're "in combat"
(`Enemy.is_in_combat()`, new: within `chase_range` of the player - the
same distance the chase state machine already gates on, so "losing track
of me" is just leaving that range, no separate concept invented - OR has
taken damage in the last 5 seconds). Positioned every frame via
`Camera3D.unproject_position()`, hidden via `is_position_behind()` -
matches this project's established `_draw()`-based HUD convention
(StatOrb/Crosshair/HitMarker) rather than a Label3D/SubViewport approach.
Enemies never had a display name before this - `Enemy.display_name`
(archetype subclasses set a readable string: "Glass Cannon"/"Mobile
Bruiser"/"Heavy Hitter"/"Arator the Redeemer", falling back to the node's
own Godot name if never set) plus `get_display_name()`.

**Boss health bar.** Fixed top-center, wider, its own animated
`canvas_item` shader (same technique `StatOrb.gd` established earlier
this session) - a marbled/veined dark-red fill with a pulsing glow right
at the fill edge, instead of `EnemyHealthBar`'s plain rect fill, since
"stylized and menacing" is explicitly a visual-quality ask. Triggered by
`Enemy.rank == Constants.EnemyRank.BOSS` - the only boss-tier concept
that exists in this project (added 2026-08-30 for loot-level gating);
"Pinnacle boss" and "uber boss" both read as that same rank for now, this
project has nothing that distinguishes them from each other yet. Caught
and fixed a real, previously-unnoticed bug while wiring this up:
`FigmentBoss` (the one existing boss encounter, in the Figment Vault)
never actually set `rank = BOSS` - it was silently getting a RANDOMLY
ROLLED rank (Normal/Magic/Rare) like any other enemy ever since the rank
system was added, meaning its loot was never actually dropping at the
correct +5-level boss tier either. Fixed by setting `rank = 3` directly
in `FigmentBoss.tscn` (before `_ready()` runs, same mechanism every other
boss-flagged scene is meant to use) - a real correctness fix that had
nothing to do with the health bar feature itself, just surfaced by
building something that finally reads `rank` in a way where the bug was
visible.

All verified with a scratch test (7/7): display names resolve correctly,
a fresh enemy starts out of combat, `take_damage()` marks it in-combat,
the 5-second grace window correctly decays back out, `FigmentBoss` is now
correctly BOSS-ranked with its name, and both bar classes compute/accept
values without error. Visual confirmation of the on-screen appearance
was NOT completed this pass - two attempts to screenshot the running game
both failed to actually bring its window to the foreground (the first
attempt accidentally captured this session's own chat window instead,
deleted immediately without further action; the second confirmed via an
explicit title check beforehand that focus had landed on an unrelated
Chrome window instead, so no screenshot was taken at all that time). The
underlying logic is verified, the pixels aren't - worth a real playtest.

---

## 2026-08-31 (later) — Implementation Brief v3.4: Crosshair, Critical Spots, Dual Weapon Sets, Stance Behaviors

Second brief in a row with real mismatches against the actual codebase -
same lesson as v3.3 (see README gap #34), applied again: researched
before writing anything, found several concrete inaccuracies, presented
them plainly, and got direction on the two that were genuine forks
(weapon-swap scope, Conduit routing) rather than guessing.

**What didn't match reality:** `ui/hud/HUD.tscn` doesn't exist (real path:
`ui/player_hud/`). `DamageCalculator` has no `target`/`hit_position`
concept - it's a stateless formula utility; real hit resolution (and the
actual `target` reference) lives in `PlayerMeleeAttack._deal_damage()`/
`Projectile._hit_enemy()`. No `hit_position` exists anywhere - melee and
ranged hits are both plain Area3D body-overlap checks, not raycasts.
Enemies are unshaped placeholder capsules with no bones/skeleton.
"Shortbow"/"Longbow" don't exist in this project's weapon catalog at all
(all-firearms-plus-Wand/Staff setting). No "weapon swap" feature or
`weapon_swap` input action existed despite the brief calling it
"existing." Section 7 re-introduced the dedicated Conduit-slot design the
user explicitly rejected earlier this session ("Conduits are not a slot").

**Crosshair + Hit Markers** (Sections 1-2): static always-on cross
(`Crosshair.gd`) and a 3-state hit marker (`HitMarker.gd`, white/gold/
nothing) built into `PlayerHUD.gd` at the real path. `EventBus.hit_landed`
is emitted from the actual hit-resolution call sites instead of
`DamageCalculator` (which can't see a target at all) - `PlayerMeleeAttack.
_deal_damage()` for melee (including Riposte, always gold) and
`Projectile._hit_enemy()` for ranged (player-sourced shots only).

**Critical Spot System** (Section 3): adapted from the brief's
`hit_position`-based check to an area-overlap one that actually fits this
project - each `Enemy.tscn` gained a `HeadZone` Area3D (small sphere near
the capsule's top), and `Enemy.is_critical_spot_hit(attacking_area)`
checks whether the attacking hitbox/projectile is ALSO currently
overlapping it. +25% damage, gold hit marker, same as a normal crit.
Verified directly with a real `Area3D` probe positioned at the HeadZone
(detected) and 50 units away (not detected).

**Dual Weapon Sets + Tap/Hold X** (Section 4, user-expanded well beyond
the brief's own ask): the brief assumed weapon-swap-on-tap already
existed; it didn't, so this became real new functionality - "Let players
have 2 sets of a main hand/off hand weapon... properly show which set is
worn in the inventory screen." `EquipmentComponent.primary_weapon`/
`sidearm_weapon`/`offhand` are now COMPUTED properties (get/set) over new
`Array[Weapon]`/`Array[Shield]` backing fields of size 2, indexed by
`active_weapon_set` - every existing caller (`get_active_weapon()`,
`get_total_armor()`, `compute_ward_bonus()`, stat aggregation, visuals)
kept working completely unchanged, since they were always just reading/
writing "the field," which now transparently routes to whichever set is
active. `equip()`/`unequip()`/`get_equipped()` gained an optional
`weapon_set` param for targeting a specific set explicitly (InventoryScreen's
new toggle button, and restoring a save's own two sets by index).
`GameState.weapon_set_refs`/`active_weapon_set` persist both sets
separately from the general `equipment_refs` (which now excludes weapon
slots entirely - a flat "everything active" list can't represent an
INACTIVE set's own items). Bound a real `weapon_swap` input action to X
(wasn't in the Input Map before this). Tap swaps the active set; holding
past 0.25s instead toggles the stance PAGE (Section 4's OTHER ask,
`WeaponStance.toggle_stance_page()`, named that instead of the brief's
own `toggle_stance()` since this file already overloads "stance" for the
RMB-hold concept). InventoryScreen shows "Weapon Set: A/B (worn)" next to
the existing paper-doll, which needed zero changes itself - it was always
reading through `get_equipped()`, which now automatically reflects
whichever set is active. Verified: two sets independently hold different
weapons, the getter correctly follows the active index both directions,
`get_all_equipped_refs()` no longer leaks weapon-slot items, and
`get_weapon_set_refs()` returns the right ref per set.

**Ranged/Melee Stance Behaviors** (Sections 5-6): `StanceBehavior` split
into `RangedStanceBehavior`/`MeleeStanceBehavior` subclasses (each adding
its own descriptive `stance_type` enum - not redeclaring
`move_speed_multiplier` in the subclass despite the brief's own snippet
doing so, since GDScript doesn't support a subclass re-declaring a
parent's exported var). Melee: 9 real weapon types x 2 pages = 18 new
`.tres` files, each weapon's page keyed by `weapon_type`/`weapon_type +
"_b"` - `WeaponStance._resolve_behavior()` now takes the whole Weapon and
checks the page-B key first. Ranged: the brief asks for one `.tres` per
weapon LINE (not per bare type) - a single `weapon_type` dictionary key
can't hold more than one behavior, so ranged instances store their real
`base_line_id` (Section 25's own line identifier) in the inherited
`weapon_type` field instead, and resolution tries the equipped weapon's
own `base_line_id` before falling back to its plain type name. A small
generator (`tools/generate_ranged_stances.gd`, same one-shot-tool
convention as Section 25's own generator) scanned every real generated
ranged weapon and produced 26 real per-line `.tres` files (Shortbow/
Longbow's 2 dual-stance types skipped - they don't exist). Only Rapier
(already real since v3.3, plus a new PARRY_READY page B at 2.0x window)
and Cutlass's Water Slices got real behavioral logic, per the brief's own
scope limit - Water Slices deals 40% of the hit's own damage again as a
separate Cold instance while that stance page is active (exact formula
the brief gave, `EventBus.damage_applied` doesn't exist in this project
so reused the existing `damage_dealt` signal instead). Dagger's STEALTH
page is data-only (no enemy-detection-radius hook exists to build a real
stealth effect against, and the brief gave no formula for it unlike Water
Slices) - flagged as a real gap, not silently dropped.

**Section 7 (Caster page 2)**, per user direction ("route by weapon_type
instead"): the toggle architecture (`active_page`, `toggle_stance_page()`,
page-aware `_resolve_behavior()`) is generic enough to cover this without
any Conduit-specific code at all - a future caster weapon's page-B
`StanceBehavior` would just be authored as `"<WeaponType>_b"`, resolved
by the same mechanism every melee weapon's page B already uses. No
Conduit-slot/offhand-spell-page code was written, matching both the
user's routing direction and the brief's own "spell page content is
deferred" scope.

All verified with a scratch test isolated from the real save file (11/11
checks) plus a direct `Area3D` probe test for critical-spot overlap (2/2).
One screenshot mid-verification accidentally captured this session's own
chat window instead of the game (a foreground-focus mixup, not a game
bug) - deleted immediately without further action, and visual
confirmation of the crosshair/stance indicator's on-screen appearance was
left incomplete as a result; the underlying logic is verified, the pixels
weren't.

---

## 2026-08-31 — Implementation Brief v3.3: Damage Formula, Jab/Thrust/Charged Merge

User provided a written design document ("Implementation Brief v3.3") with
explicit "Files to Create/Modify/Leave Alone" lists. Before touching
anything, checked the brief against the actual codebase - it describes
`WeaponStance` and `PlayerMeleeAttack` as new/stub components to create at
new paths (`entities/player/`), but both already exist, more developed
than the brief assumes: `systems/combat/WeaponStance.gd` already has
right-click stance, arm-pose integration, and ranged FOV zoom;
`systems/combat/PlayerMeleeAttack.gd` already has a real Windup/Strike/
Recovery state machine, per-weapon motion values/durations/intensities,
and a combo-pose system the brief's own "DO NOT: add combo systems" line
directly contradicts. Creating the brief's files at its literal paths
would have hit a hard Godot conflict (two scripts both declaring
`class_name WeaponStance`) and silently deleted real, screenshot-verified
work from earlier passes. Asked the user how to reconcile it rather than
picking a side - answer: merge the brief's new ideas into the EXISTING
files, preserve arm-pose integration and per-weapon motion value
architecture, but DO replace the combo-index cycling with the brief's
literal 3-attack model (no attack chains).

**Damage formula - BREAKING CHANGE, done exactly as specified.** Old
formula multiplied a stat-scaled term into base_weapon_damage
(`base_weapon_damage x motion_value x (stat_value x grade_scale x (1 +
mastery)) x increased x more`), producing damage in the thousands at
level 1. New formula is additive: `Attack Power = base_weapon_damage +
(stat_value x grade_multiplier)`, `Spell Power` is the same formula with
`base_weapon_damage = 0`. `Constants.SCALING_RANGES` renamed to
`GRADE_MULTIPLIER_RANGES` with entirely new value ranges (S: 1.5-2.0 ->
3.0-4.0, etc. - a different unit, not a tuning pass). One fix beyond the
brief's own listed files: `Ability._base_hit()` used to pass `1.0` as
`base_weapon_damage` (a multiplicative-identity placeholder under the old
formula, since a spell has no weapon) - under the new ADDITIVE formula
that would silently add +1 flat damage to every spell hit, so it now
passes `0.0`. Verified via scratch test: a Grade C weapon with 10
Strength now deals ~18.7 damage (sane), not thousands; Ice Pulse at 0
Arcane deals exactly 0 (no leftover flat base).

**Jab / standard thrust / charged thrust**, merged into the existing
`PlayerMeleeAttack.gd`/`Player.gd` rather than replacing them:
`Player._handle_attack_input()` tracks LMB hold time for melee weapons
outside stance - release under 0.6s fires `try_light_jab()` (motion value
x0.6), release at or past 0.6s fires `try_standard_thrust()` (x1.0, the
same power/timing every attack already had before this brief - this
"replaces" the old single attack in name only). Charged thrust (stance +
LMB press, x1.8) is a rename of the pre-existing `try_special_attack()`,
unchanged mechanically. All three multipliers apply on TOP of the
existing per-weapon `WEAPON_TYPE_MOTION_VALUE` base (user direction -
preserve that architecture) rather than replacing it, matching how the
1.8x charged multiplier already worked before this brief. The old
`_combo_index`-cycling `WEAPON_TYPE_COMBO_POSES` (repeated presses
rotating through a weapon's pose list) is gone, per user direction to
honor the brief's "no combo systems" line - each weapon's former 2-pose
list is repurposed as a FIXED per-attack-type pose instead (`WEAPON_TYPE_
JAB_POSE`/`WEAPON_TYPE_THRUST_POSE`, index 0/1 of the old list), so the
per-weapon pose variety already authored survives, it just no longer
cycles over time.

**StanceBehavior resource** (`data/stance/StanceBehavior.gd`, brand new,
matches the brief exactly) - `move_speed_multiplier`/`parry_window_
multiplier`/an unused `stance_animation` slot, resolved by the active
weapon's `weapon_type` from a dir-scanned `data/stance/instances/`
(same convention `PlayerAbilityCast`/`TomeRoller` already use). Only
`rapier_stance.tres` exists (0.8 move speed, 1.5x parry window), per the
brief's own explicit scope - every other weapon type falls back to
`WeaponStance`'s hardcoded 0.75 default. Wired into `Player._effective_
speed()` (new multiplier source) and `ParryRiposteHandler.start_parry_
window()` (window duration only - damage/Ward restore/Composure damage
from a parry are unaffected, per the brief's own scope note).

**Explicitly skipped: Section 6 (ArmRig placeholder animation methods).**
The brief frames arm rig animation as unbuilt ("invisible - architecture
only, no visible output yet") and asks for no-op `play_attack()`/
`play_stance_enter()`/`play_stance_exit()` stubs. `PlayerArmRig.gd`
already has real, working, screenshot-verified procedural animation
(`play_attack_swing()`, `enter_ready_pose()`, `exit_ready_pose()`, a full
3-bone shoulder/elbow/wrist chain) built over several earlier passes -
adding no-op stubs with different names would just be dead code shadowing
better functionality that already exists. Left `PlayerArmRig.gd`
untouched.

`melee_attack_executed` signal added to `EventBus.gd` per the brief's own
file list, emitted from `PlayerMeleeAttack._deal_damage()` alongside (not
instead of) the existing `damage_dealt` - carries `motion_value` so a
future consumer can tell attack types apart, which `damage_dealt` alone
can't do. Not consumed anywhere yet.

Verified end to end with a scratch test (not just a headless load check):
damage formula sanity, Spell Power's zero-base fix, the Grade Multiplier
table's new values, `try_light_jab()`/`try_standard_thrust()` correctly
setting attack type, Rapier's `StanceBehavior` resolving on stance entry,
its 0.8 move-speed multiplier reading correctly, and its 1.5x parry
window multiplier correctly widening `0.25s -> 0.375s`. All 8 checks
passed clean.

---

## 2026-08-30 (newest) — Leveling Is Actually Hard Now, Aether Per Level

**XP curve steepened.** User: "experience requirement should increase the
more you level up. It shouldn't be so easy to level up I think." The
6%/level curve from the previous pass (chosen specifically to fix an
*unreachable* 25%/level curve) turned out to have overcorrected the other
way - technically climbable to level 100, but early levels felt trivial.
Follow-up gave an exact target instead of another guess: "Make level 99's
requirement 1 below the unsigned integer limit" - i.e.
`xp_to_next_level()` at level=99 (the last real threshold this system
ever computes; level 100 is `MAX_LEVEL`, no further one needed) should
equal `4294967295 - 1 = 4294967294` exactly. Solved algebraically
(`100 * growth^98 = 4294967294`) rather than picked by feel - works out
to `growth = 1.196430141231720`, ~19.64%/level. Precision mattered here:
a first pass at the constant (10 decimal digits) was accurate to only
~11 XP out of 4.3 billion at level 99 - close, but the 98th-power
amplifies any rounding error, so it failed a scratch test's exact-match
assertion. Recomputed at full double precision (15 digits) and it landed
dead-on.

**Aether now scales with level.** User: "You should also gain 2 points
of Aether for the Fate Board every time you level up. Start with 10 at
level 1." Replaced the previous flat `aether_capacity = 30` with
`FateBoard.capacity_for_level(level) = 10 + (level - 1) * 2`, kept in
sync by `Player._apply_saved_experience()` (initial sync, whatever level
a save restored at) and `_on_leveled_up()` (every level-up thereafter).
One real edge case caught before it shipped, same class of bug as the
equip-requirement one two passes ago: `Player._apply_saved_fate_board()`
restores a save's placed Slates via `FateBoard.place_slate()`, which
enforces the Aether budget - since capacity is now level-derived instead
of a flat 30, a save with placements that fit under the OLD flat budget
could fail to restore under a lower level-derived one. Gave `place_slate()`
a `bypass_budget` param, `true` only from that one restore call site -
same "a save always restores cleanly" principle as `EquipmentComponent.
equip()`'s own `bypass_requirements`.

Both verified with a scratch test isolated from the real local save file
(a fresh standalone `ExperienceComponent`/`FateBoard` pair, not the real
`Player.tscn`) specifically so the assertions weren't skewed by whatever
level that save happens to be sitting at - level 99's requirement matches
the target exactly, and `capacity_for_level()` / the level-up signal both
check out (10 -> 12 after one level-up).

---

## 2026-08-30 (latest) — Ward Was Actually Broken, Requirements, Orb Shaders

Four separate user reports/requests in one pass:

**"Let's not add all of the new high level items to the player's
inventory at the start."** `InventoryScreen._scan_owned_items()` has
always freely listed every file in `data/{armor,shields,weapons,items}/
instances/` as an "own one of each hand-authored base" testing
convenience - fine at ~14 files, not at the ~853 Section 25 added.
Filtered to `base_line_id == ""` (every pre-Section-25 hand-authored
single; every generated tier has a real one) so the debug catalog goes
back to its original small set. Same question came up for Slates
(`FateBoardEditor`'s palette had the identical always-available pattern
for its 11 hand-authored samples) - user confirmed after a re-ask (an
earlier answer was an accidental click while scrolling): gate Slates the
same way, real `GameState.owned_slates` only. Abilities turned out to
already be correctly earned-only (`GameState.owned_ability_ids` defaults
empty, `AbilitiesScreen` already filters against it) - checked, no change
needed there.

**Level + stat requirements.** Invented (no doc-sourced requirement
system exists). `Item.item_level` (already existed, drives loot-tier
selection) doubles as the level requirement - one number, one meaning,
not a separate field. Added `stat_requirement`/`stat_requirement_value`;
the generator assigns every weapon its own damage-type main stat
(mirroring `Constants.DAMAGE_TYPE_MAIN_STAT`) and every armor/shield
Vitality (invented "physical toughness" gate, armor has no damage type of
its own to key off), scaled at 0.5/level - reachable off 2 pieces of
`flat_<stat>` gear at Tier 1 rolls even at level 91. Throwables get no
stat requirement, just the level one. Enforced in `EquipmentComponent.
equip()` (same spot the existing two-handed-conflict check already lived,
reusing the existing `equip_failed` signal so `InventoryScreen`'s
"Can't equip: %s" line needed no changes). Regenerated all 853 items to
carry the new fields. One real edge case caught before it shipped:
`Player._apply_saved_loadout()` restoring a previous save hit this exact
gate immediately (the actual live save file had `gen_helmet_void_cowl.tres`
equipped - clearly obtained through the now-fixed inventory-catalog
exploit, since level 2 shouldn't be near a level-90-ish piece) - a save
should always restore cleanly, so `equip()` gained a `bypass_requirements`
param, `true` only from that one call site.

**"Ward is not actually being applied to the character anymore."** Real
regression, not a rarity issue. `EquipmentComponent.compute_flat_ward_bonus()`
only ever summed rolled `flat_ward` AFFIXES - it never read `Armor.
ward_value`/`Shield.ward_value` (the base stat field Section 25's
generator populates directly, matching how `get_total_armor()` already
sums `armor_value`). ~170 armor pieces went straight from generation to
having a real, prominent "Ward: 461"-style tooltip line that silently did
nothing on equip. Renamed to `compute_ward_bonus()` and made it sum both
the base `ward_value` across every equipped Armor/Shield slot AND any
rolled `flat_ward` affixes, additively. Verified with a scratch test
against the real save's own equipped gear (helmet + body armour) -
`compute_ward_bonus()` correctly summed both pieces' `ward_value` (342 +
846 = 1188), confirmed via a live screenshot showing "Ward 1325/1426" on
the HUD.

**Orb shaders.** "Make a shader for the Life orb, Mana orb, and Ward
shield on the life orb to make them look interesting" - `StatOrb.gd` was
pure `Control._draw()` (draw_circle/draw_colored_polygon/draw_rect,
explicitly "no-shader placeholder-art style" per its own prior header).
Replaced with a single `canvas_item` `ShaderMaterial` on a `ColorRect`
sized to exactly `radius*2` (so `UV` maps cleanly to the circle) -
animated wavy waterline (two overlaid sine waves, different frequency/
speed so it doesn't read as one mechanical oscillation), a liquid depth
gradient below the waterline, a bright surface-glow band right at the
waterline, a soft fresnel rim glow, and the border ring - for both the
main fill and the inset Ward strip independently. `fraction`/
`ward_fraction`/every color are shader uniforms updated from `set_value()`/
`set_ward_value()`, unchanged public API. Follow-up: "make the orbs a bit
larger... that part of the UI doesn't match the rest" - radius 46 -> 58,
`PlayerHUD.ORB_HEIGHT` and the label font size bumped to match.

**Two real bugs caught by screenshotting, not just reading the diff:**
(1) `##` GDScript-style doc-comments inside the shader code string don't
compile - GLSL/Godot Shading Language only has `//`. Fixed before ever
reaching the user, headless load caught it immediately. (2) The Ward
strip rendered pure white instead of its intended blue-violet tint on the
first screenshot - `PlayerHUD` sets `_life_orb.ward_color = WARD_COLOR`
*after* `_build_orb()` already returned (and therefore after `_ready()`
already ran and snapshotted the old default into the shader uniform once).
The old `_draw()`-based version never had this bug because `_draw()`
re-reads `self.ward_color` fresh on every redraw; a shader uniform is a
one-time push, not a live read. Fixed by turning `fill_color`/`bg_color`/
`border_color`/`ward_color` into real property setters that push to the
shader material on every assignment, not just at `_ready()` - a second
screenshot confirmed the correct color.

---

## 2026-08-30 (even later) — The First Pinnacle Boss Arena

User: "A Diablo 3 Belial style arena where its a crescent shape and the
boss stands in the center of the crescent. Build an invisible wall so
that players cannot fall off. Build the arena first, and then we'll
figure out how to get there. Feel free to use shaders to make it as
terrifying as possible." Scoped to exactly that - `levels/pinnacle_boss/
PinnacleArena.tscn` is the arena and nothing else; no boss logic, no
Player/enemy instances, nothing wiring it into the game's actual flow yet.

Built procedurally in `PinnacleArena.gd`'s `_ready()` (same convention
`GeneratedMap.gd` already uses for its own floor/wall geometry) rather
than hand-authored in the `.tscn`, since a crescent/lune shape isn't
expressible with this project's usual BoxShape3D-per-piece approach.
First real use of `CSGShape3D` in the project - a Boolean geometry op
that also generates matching collision via `use_collision`. Construction:
two same-radius circles (26m), one at the origin, one offset 9m along
+Z, subtracted - a small offset relative to the radius is what makes the
remaining sliver thin and uniformly curved rather than a fat D-shape with
one bite taken out. The invisible boundary wall (a separate `use_
collision=true, visible=false` CSG tree) traces the SAME two circles as
full 360° rings rather than just the crescent's own two arcs - the extra
wall length past the crescent's ends has no floor near it and is never in
the player's way, but a full ring is far simpler to build than tracing
the exact lune boundary.

**Two real bugs caught by actually looking, not just reading the code -
same lesson as the arm-rig animation saga earlier this session:**
(1) `CSGCylinder3D` defaults to 8-sided geometry - a first screenshot
showed the "crescent" as a sharp angular chevron/wedge, not a curve, on
every circle in the scene (floor and both wall rings). Fixed by setting
`sides = 64` on all six cylinders. (2) The first lighting pass was
technically "atmospheric" but genuinely unplayable-dark - a screenshot
from a normal eye-level angle showed almost nothing but a thin red sliver
at the very bottom of frame. Brightened ambient light energy (0.35 ->
0.9), directional light energy (0.5 -> 1.4), thinned the fog by ~4x, and
lightened the floor shader's unlit base stone color - "terrifying" needs
to read as contrast between dark stone and glowing cracks/embers, not a
scene so dim nothing is visible at all.

The floor's cracked-obsidian look is a hand-written `ShaderMaterial`
(voronoi-cell edge cracks, pulsing emissive glow) rather than a texture
asset - no matching texture exists, and a shader keeps it fully self-
contained. Also added dim red ambient/fog, a warm-red directional light,
an ember glow point light near the boss spot, and a `GPUParticles3D`
ember drift for atmosphere.

**Verification, actually done, not assumed:** the crescent shape was
confirmed via a real top-down screenshot (windowed launch + window-
cropped screen capture, this project's established procedure) before and
after the `sides` fix - the difference between the two is stark. The
invisible wall was verified FUNCTIONALLY, not just visually - a scratch
physics test spawned a `CharacterBody3D` near each edge (outer rim and
inner cutout) and drove it outward with `move_and_slide()` for 120
physics frames each; both stopped at the wall's actual radius rather than
crossing into the void. First attempt at the inner-cutout test reported a
false FAIL - the rig's start position was miscalculated and it began
already inside the removed cutout region with no floor under it at all
(not a wall bug, a test-setup bug); fixed the start z and both tests pass
clean.

`BossSpawnPoint`/`PlayerSpawnPoint` are just `Marker3D`s for a future pass
to read - no boss encounter, no way to reach this arena from the game's
normal flow yet, exactly as scoped.

---

## 2026-08-30 (later) — Cooldown Cap, Two New Spells, Level 100, and the Real Section 25 Item System

Several independent requests bundled into one pass:

**Cooldown Reduction cap.** No CDR stat existed before this - Instinct's
Action/Cast Speed and Ability.rank's own -4%/rank were the only cooldown
levers, and nothing capped their combination. Added `Constants.
MAX_COOLDOWN_REDUCTION = 0.75` and `Ability.get_final_cooldown()`, which
clamps the combined reduction so a cooldown can never drop below 25% of
its authored value. `PlayerAbilityCast` now calls this instead of dividing
raw.

**Ability cooldown tuning.** Ice Pulse 2.5s -> 1.5s, Static Discharge 2.0s
-> 1.5s, Thunder Javelin 2.0s -> 5.0s (user-specified exact values, not a
blanket "spammable" pass).

**Two new spells.** Spark (Lightning): 3 ground-crawling projectiles
(`SparkCrawler.gd`) that re-target the nearest enemy every frame and can
re-hit the same target every 0.15s (no lock-on, no per-target hit cap
otherwise). Tornado (Physical/Kinetic): a `TornadoField` that seeks the
nearest enemy within 14m (falling back to a slower random wander only when
nothing's in range - user follow-up: "it wants to go up into enemies and
not just wander randomly"), capped at 3 concurrent instances via a
`tornado_field` group count check in `PlayerAbilityCast._try_cast()`.

**Level cap 100.** The XP curve's growth rate was the real problem, not
just the missing cap - 25%/level compounded to ~10^11 XP by level 100.
Changed to 6%/level (genre-standard) and added `MAX_LEVEL = 100`;
`PlayerHUD` shows "MAX LEVEL" with a full bar once reached instead of an
XP fraction that would otherwise sit frozen at a huge denominator.

**The real Section 25 item system.** This was the big one. User asked for
more weapon/armor base types "as detailed" - reading the actual doc
(Section 25) revealed it's not a short list, it's a full tiered catalog:
27 weapon types, 4 armor slots, 8 shield lines, 5 throwable lines, each
split into 2-4 "Lines" of 2-10 named tiers apiece (~750+ individual items
with real names/levels/damage-armor ranges). A prior session had already
read this and explicitly deferred it (README gap #18) as too large for
that pass. Asked the user directly whether to keep doing one representative
item per type (today's existing pattern), build the full system, or skip
it - they chose the full system, plus their own formula for which tier a
kill should drop: "White mobs are the area level, blue mobs are the area
+1, rare mobs are the area +2 levels, bosses are the area +5 levels."

Built `tools/generate_base_types.gd` - a headless one-shot generator (kept
in the repo as a real tool, not scratch) that parses the design doc's own
extracted Section 25 text and writes one `.tres` per tier directly into
`data/weapons|armor|shields/instances/` and `data/items/instances/`
(throwables). Parsing challenge: the doc's Word tables come through as one
cell's text per line with no delimiters and inconsistent column counts per
line (weapons are Tier/Name/Level/Base Damage; some armor/shield lines add
a second Armor/Evasion/Ward column, or Block Chance/Threshold) - solved
generically by recording whichever run of known column-label lines follows
each "Line N —" header, then reading that many lines per row until a line
isn't a valid Tier integer. Ran clean on the first real attempt after one
type-inference fix: **853 items generated, 0 skipped rows** (508 weapons,
171 armor, 99 shields, 75 throwables).

Added `Item.item_level`/`Item.base_line_id` so `ItemRoller._pick_base_item()`
can pick, per doc "Line", the single highest-item_level tier still at or
below a roll's target level - "always the current best base this level has
unlocked," the same ilvl-gated-base principle PoE-style tiered items
follow - then rolls uniformly among every line's current pick plus the
untagged pre-existing hand-authored singles. Added a lazy static
`_candidate_meta_cache` in `ItemRoller` after measuring the naive approach
(reloading and re-scanning ~850 files on every single roll) would have
been a real per-kill hitch - warm rolls now cost ~1.4ms each after a
~260ms one-time first-roll cost, verified via a scratch perf test.

Added `Constants.EnemyRank` (White/Blue/Rare/Boss, fully invented - no
doc-sourced enemy rank system exists) purely to give the new item_level
gating something to key off: `Enemy._compute_item_level()` = area level
(Map tier) + the killer's own rank offset, exactly the user's formula.
Regular enemies roll Normal/Magic/Rare at spawn off an invented 80/16/4
weight table; Boss is never auto-rolled, reserved for an explicit boss
encounter's own scene (see the Pinnacle boss work, next entry). Explicitly
scoped to item-level gating only - no stat scaling or visual tint by rank,
since nothing asked for that and Enemy's `_base_color` hook is already
spoken for.

Weapon type -> native_damage_type/is_two_handed/is_ranged has no doc
source (Section 25 never pairs them), so it's an invented-but-consistent
guess per type's real-world shape, documented in the generator's own
`WEAPON_TYPE_META` table. Also transcribed the doc's real "Base Crit
Chance by Weapon Type" table into `Constants.WEAPON_BASE_CRIT_CHANCE` for
all 27 types while reading that section (previously only 4 types were
filled in from earlier ad-hoc additions). Shield gained `evasion_value`/
`ward_value` fields (descriptive-only, matching Armor's existing
non-aggregated evasion_value/ward_value) so Buckler/Rune Shield/Warded
Barrier-style lines that lead with Evasion or Ward instead of Armor could
be represented at all.

**Bugs hit and fixed along the way** (same class both times - GDScript
can't infer a `:=` variable's type when either operand is untyped/Variant):
`Ability.get_final_cooldown()`'s `get_effective_cooldown() / max(...)`
(max() returns Variant) and `ItemRoller._build_candidate_meta_cache()`'s
`dir_path + file_name` (dir_path was an untyped loop var over a `const`
array literal) both needed an explicit `: float`/`: String` annotation to
compile - caught by the project's standard headless scene-load check
before ever reaching the user.

---

## 2026-08-30 (the actual last one) — The Windup Pose Was Invisible

User: "Yeah, its still the exact same for both of them? I'm not sure what
you've changed here honestly." Third report in this same saga, and the
one that finally found the real problem.

**Checked with a real side-by-side comparison this time, not another
round of math.** Screenshotted the actual windup and strike poses for
both Rapier (`DASH_THRUST`) and Gauntlet (`JAB`) after the previous
pass's fix (wrist-dominant vs elbow-dominant rotation, meant to give
each a different "which joint moves" signature). The strike poses
looked reasonable. **The windup poses were flat-out invisible in both
cases** - the weapon had swung completely off-screen. That's the actual
explanation for "still the exact same": the player never sees the
windup/retraction phase at all, only a snap-into-view at strike, which
looks identical regardless of what pose data drives it, because the part
that was supposed to look different was never on screen.

Root cause: concentrating most of the rotation onto a single bone (30
degrees on the hand for `DASH_THRUST`, 32 on the elbow for `JAB`) swings
that bone's whole downstream chain through a much wider arc than
spreading the same total rotation across multiple joints - a lesson the
previous pass's own forward-kinematics sweep had the data for (single-
axis 30-degree tests routinely produced 0.5+ unit position swings) but
the conclusion wasn't connected to "will this still be in frame" at the
time. Brought both back down to roughly the same total magnitude an
earlier, screenshot-confirmed-visible version had used, keeping the
wrist-vs-elbow dominance split (still different joints, just not enough
rotation on either to leave the frame).

**Also fixed while investigating**: `BoxMesh_blade` (the generic
placeholder both Rapier and Gauntlet fall back to - see the "Four New
Weapon Base Types" entry above for why neither has a real model) was a
nearly-square 8x8cm rod. A shape that symmetric barely shows any
silhouette change under rotation at all, which was very likely
compounding the "looks the same" problem on top of the invisible-windup
bug - flattened to an actual blade profile (16cm x 2.5cm cross-section)
so orientation changes are visually legible regardless of which pose is
driving them.

Verified: headless load clean; this time with real screenshots of both
weapons' windup poses confirmed genuinely visible and in distinctly
different on-screen positions from each other and from rest (not just
numeric deltas trusted on faith). Still not verified: the live in-motion
tween itself, same limitation as every pass in this saga - no practical
way to capture a moving mid-swing frame, so confidence here is "the two
endpoints are now both visible and different," not "the full animation
has been watched and confirmed to look right."

---

## 2026-08-30 (truly finally later) — Fixed DASH_THRUST/JAB: They Were Moving Backward

User report: "the rapier still just slashes upward, no twisting to point
at enemies and stab right now" - followed shortly by "It really seems
like none of the animations changed at all?"

**The second report was checked, not assumed.** A scratch probe dumped
every weapon's actual dispatched pose set, rotation values, intensity,
and duration side by side - Greatsword/Dagger/Rapier/Gauntlet all
resolved genuinely different data (`SWEEP_RIGHT`/`CLEAVE`/`DASH_THRUST`/
`JAB` respectively, with different numbers). The per-weapon dispatch
logic from the previous two passes was never broken. What actually
happened: `DASH_THRUST` (Rapier's entire moveset, half of Dagger's) and
`JAB` (Gauntlet's entire moveset) were both moving the weapon the wrong
way, badly enough that every weapon using them looked like the same
generic "swing up and back" regardless of the pose data being correctly
distinct underneath - explaining both reports as one root cause.

**Root cause, found by measurement, not by re-guessing the same way
twice.** A scratch probe compared the equipped weapon's actual camera-
local position before and after applying `DASH_THRUST`'s strike pose:
the origin moved to LESS negative Z (toward the camera) and sharply
positive Y (upward) - the pose was pulling the blade up and back, the
exact opposite of a thrust, and exactly what "slashes upward" describes.
A forward-kinematics sweep (every bone, every axis, +30/-30 degrees,
each measured the same way) mapped how this specific rig's geometry
actually responds to rotation - and turned up a deeper fact: `HAND_POS`
sits at the real measured weapon grip (already near this arm's full
natural reach - see that constant's own history), so essentially *no*
rotation pushes the hand further forward than rest. A thrust can't be
"reach past rest," because there's nowhere left to reach.

**The fix**: windup RETRACTS (pulls the arm back and up, away from the
target - verified ~0.68 units back, ~0.47 up), strike SNAPS BACK toward
rest (verified to land ~0.12 units *past* rest, i.e. slightly more
extended, not less). The felt "explosive thrust" comes from that
relative retract-then-release (~0.8 units forward + ~0.7 units downward
between windup and strike), not from ever exceeding rest's own reach by
much. Applied the same fix to `JAB` (Gauntlet's punch had the identical
X-axis-dominant assumption baked in, never separately verified). A first
attempt at fixing `DASH_THRUST` alone (Y-axis/yaw-dominant, twisting the
blade to face forward) was a real improvement over the original but
still imperfect on screenshot review - superseded by this retract-
release redesign once the deeper "REST is already near full reach" fact
was found.

Verified: headless load clean; screenshots of both the windup pose
(visibly retracted/tucked, distinct from rest) and the strike pose
(visibly back near the normal held position, using Dagger's real blade
model rather than Rapier/Gauntlet's placeholder box for a clearer read)
confirm the two ends of the motion are now genuinely different and in
the right relationship to each other. Not verified: the live in-between
tween motion itself (no practical way to capture a moving mid-swing
frame) - the numeric before/after measurements are what's actually
confirmed, not a full recording of the animation in motion.

---

## 2026-08-30 (finally later) — Per-Weapon Animation Variety, Gauntlet as a Conduit

Two user follow-ups on the new weapon base types: "the animations are all
the same for all of the weapons," and "I was also hoping gauntlet would
be a spell type conduit weapon as well." A third message mid-investigation
clarified the second: "Conduits are not a slot, they can be a primary or
offhand weapon just like the others" - ruling out
`EquipmentComponent.conduit`/`EquipmentSlot.CONDUIT` (a real but
completely unused field/slot pair) as the mechanism.

**Animation variety.** Root cause: the per-weapon-type dicts built for
Rapier/Bow/Staff/Gauntlet mostly reused existing pose sets wholesale -
Rapier/Dagger/Gauntlet all fell back to the same default 3-pose combo,
and ranged weapons (`PlayerRangedAttack.gd`) had no animation at ALL,
just an instant fire-and-cooldown. Three new pose sets in
`PlayerArmRig.gd`: `JAB` (elbow-extension-dominant, not shoulder-arc-
dominant like every sword pose - a punch actually straightens the arm,
it doesn't swing it around the shoulder), and `RECOIL`/`BOW_RELEASE` for
`PlayerRangedAttack._play_fire_animation()` (new - reuses
`PlayerArmRig.play_attack_swing()`, purely cosmetic, layered on top of
the unchanged instant-fire model, not gating or delaying the shot).
`WEAPON_TYPE_COMBO_POSES` now covers every melee type distinctly: Rapier
is a pure thruster (single-pose "combo," always `DASH_THRUST`, no
cycling - a rapier doesn't really slash), Dagger alternates slash/stab,
Gauntlet always `JAB`s. Gauntlet's special pose also changed from
`DASH_THRUST` to `JAB` (scaled bigger via the existing intensity/duration
multipliers) - a special should feel like a BIGGER version of a weapon's
own identity, not switch motion families entirely.

Caught mid-fix by a scratch test (asserting every weapon's combo pose
*list* is distinct, not just checking names): Staff had been silently
sharing Greatsword's exact `[SWEEP_RIGHT, SWEEP_LEFT]` pair from the
previous pass. Added a fourth new pose pair, `TWIRL_RIGHT`/`TWIRL_LEFT`
(wrist-rotation-dominant - a spin, not Greatsword's shoulder-driven heavy
cleave) so Staff has its own identity too.

**Gauntlet as a conduit.** Redesigned rather than mechanically extended -
no new code needed at all, because the systems already supported it:
`native_damage_type` changed from Kinetic to Aetheric (its punches
channel Esoteric energy now, not blunt physical), and its implicit affix
changed from `crit_chance_increased` to `flat_enigma` (+18) - Enigma is
Aetheric/Entropic/Pale's main stat (`Constants.DAMAGE_TYPE_MAIN_STAT`),
so this is internally coherent: the weapon's own damage type and its
stat bonus reinforce each other, the same way Greatsword's
`physical_dmg_increased` implicit already matches its own Kinetic type.
(First pass used `flat_arcane` - wrong stat, Arcane governs Elemental/
Fire-Cold-Lightning, not Aetheric; caught and fixed before finalizing by
actually checking `DAMAGE_TYPE_MAIN_STAT` instead of assuming.)
`EquipmentComponent.compute_stat_bonuses()` already sums `flat_<stat>`
affixes from `get_all_equipped_items()`, which already includes both
`primary_weapon` and `sidearm_weapon` - so Gauntlet functions as a
spell-boosting item regardless of which of the two weapon slots it's
equipped into, exactly matching "primary or offhand... just like the
others," entirely through the existing generic stat system. `equip_slot`
still targets `PRIMARY_WEAPON` only, same as every other weapon in the
project (nothing currently supports choosing which weapon slot an item
goes into) - the day that UI exists, Gauntlet works as a sidearm with
zero further changes needed, since the stat aggregation already doesn't
care which slot it's in.

Verified: headless load clean; a 6-check scratch test confirms all 5
melee weapons now have genuinely distinct combo pose lists, Gauntlet's
special is `JAB`, Gauntlet deals Aetheric damage, equipping it raises
Enigma by exactly 18, Bow/Pistol use different fire poses, and firing the
Bow now actually moves the (invisible) arm rig bones where it previously
did nothing at all.

---

## 2026-08-30 (still yet later) — Four New Weapon Base Types

User: "Lets do rapier, bow, staff, gauntlet if possible?" - following up
on a discussion about whether the project was blocked waiting for more
weapon models. It wasn't: `assets/models/pack1` (the purchased low-poly
pack already backing Greatsword/Dagger) has ~30 more unused models,
including a real Bow and Wizard Staff. Checked before writing anything -
**no Rapier or Gauntlet model exists in the pack** (confirmed via a full
directory listing, not assumed); both new weapons use the same tinted-
placeholder-box fallback Service Pistol already uses for the same reason,
rather than guessing a wrong-shaped stand-in model.

Four new `.tres` instances in `data/weapons/instances/` (`worn_rapier`,
`worn_bow`, `worn_staff`, `worn_gauntlet`) - no registration needed
beyond the file itself, since `ItemRoller.BASE_ITEM_DIRS` already scans
that whole directory dynamically for loot drops and Gear Shop stock
(verified: all 4 turned up across 1500 `ItemRoller.roll()` calls).
`Player.WEAPON_MODEL_SCENES` gained `"Bow"`/`"Staff"` entries (real FBX
models); `Constants.WEAPON_BASE_CRIT_CHANCE` gained `"Rapier": 0.08`/
`"Gauntlet": 0.06` (precision weapons); `PlayerMeleeAttack.gd`'s four
per-weapon-type dicts (motion value, swing duration/intensity, special
pose, combo pose) gained entries for the three melee ones (Bow is
ranged, never reaches that class) - this is exactly the extensibility
these dicts were built for back when only Greatsword/Dagger existed.

**Rapier finally gets its "real" mapping**: `WEAPON_TYPE_SPECIAL_POSE`
had `"Dagger": DASH_THRUST` as an explicitly-flagged stand-in ("a rapier
might dash and thrust in one direction" - no Rapier item existed yet).
Rapier now has its own entry alongside Dagger's (both keep it - a quick
dagger lunge is just as fitting, no need to take it away). Staff reuses
`BIG_SWEEP` (a staff sweep) and gets Greatsword's `[SWEEP_RIGHT,
SWEEP_LEFT]` combo-pose treatment (a twirling staff, not a diagonal
cut). Gauntlet also reuses `DASH_THRUST` - "draw back, extend straight
out" reads as a punch as well as a stab.

Tuning (fully invented, no doc source, same status as every other
per-weapon-type entry in this file): Rapier and Gauntlet are fast/light
(motion value 0.55/0.5, duration 0.65x/0.55x - Gauntlet is now the
fastest weapon in the game); Staff sits at baseline weight (motion value
1.0, duration 1.4x, a bit heavier than a one-handed weapon since it's
marked two-handed). Bow and Staff are both `is_two_handed = true`
(clears the shield/sidearm slot on equip, and - now that the arm mesh
itself is hidden - harmlessly builds an invisible off-hand IK chain same
as Greatsword). `WeaponStance` needed zero changes - it already branches
purely on `weapon.is_ranged`, so Bow automatically gets the aim-zoom
branch and the other three automatically get the GUARD-pose/special-
attack branch.

**Not done**: no new icon art - all 4 have empty `icon_path`, same
precedent as Service Pistol ("the icon pack is dark-fantasy with no
firearm art" - here, no rapier/gauntlet/bow/staff icons were verified to
exist either, and guessing a mismatched icon seemed worse than none).
`PlayerRangedAttack.gd` is still fully weapon-type-agnostic, so Bow
currently fires identically to the pistol mechanically (same cooldown,
same aim-bonus math) - just different visuals; a real
draw-and-release-feel for the bow would be its own follow-up.

Verified: headless load clean; a 27-check scratch test covering all 4
weapons' equip/dispatch/motion-value/special-pose/two-handed/stance-mode
behavior, plus loot-pool reachability, all passed; screenshots confirm
the Bow and Staff models render at a plausible size/orientation using the
existing (sword-tuned) weapon-model transform, not broken or absurdly
scaled.

---

## 2026-08-30 (latest) — XP Bar Fill Tween

User request: "When a player gains experience, we should tween between
the experience bar that they had to the experience that they end up at.
Just to show it filling up."

`PlayerHUD._on_xp_changed()` was setting `anchor_right` on the fill-clip
`Control` directly (instant snap) - now tweens it (0.5s, sine ease-out).
`ExperienceComponent.add_xp()` only emits `xp_changed` once per call even
if it crossed a level (it loops internally, firing after the loop) - a
level-up shows up here as `needed` having changed since the last call.
When that happens, the HUD fills the OLD bar the rest of the way to 1.0
first, snaps back to empty, then fills toward the new remainder - the
classic "level up" bar animation - rather than jumping straight to
whatever (probably smaller-looking) ratio the new level starts at. A
sentinel (`_xp_last_needed = -1.0`) keeps the very first update (HUD
just built, possibly from a loaded save already mid-level) an instant
snap rather than an animation from empty.

Verified with a 4-check scratch test: a normal gain doesn't snap
instantly and settles at the correct ratio, and a gain large enough to
force exactly one level-up visibly passes through a full (1.0) bar before
settling at the correct post-level-up ratio. (Headless test note: had to
poll by real elapsed time via `Time.get_ticks_msec()` rather than a fixed
process-frame count - headless mode runs frames uncapped, so a fixed
frame count doesn't correspond to a fixed amount of tween-relevant time.)

---

## 2026-08-30 (yet later) — Arm Mesh Disabled (Weapon-Only, For Now)

After the IK fix above, asked the user directly whether the visible arm
geometry was worth the trouble: it had been the single biggest source of
bugs/iteration all session (invisible mesh, wrong grip anchor, blending
into the floor, the stance pose swinging off-screen, the off-hand losing
the sword) relative to what it actually added, since the "weighty swing"
feel reads through the weapon's own arc/timing/hitstop, not through
rendering the arm. User agreed: "Yeah, lets do that then."

`PlayerArmRig.SHOW_ARM_MESH` (new, `false`) gates the `MeshInstance3D`
creation in `_build_arm()` - the Skeleton3D/bone chain, the weapon's
`BoneAttachment3D`, and the off-hand's 2-bone IK all still run exactly as
before (harmlessly, on now-invisible bones), so the swing itself,
per-weapon timing/pose-mix, stance, and two-handed off-hand tracking are
all unaffected - only the rendered arm/glove geometry is skipped. The
mesh-generation code (`_build_mesh()`, `_add_tapered_box()`, `_quad()`,
`_build_material()`) was left in place rather than deleted, given how
much tuning went into it - flip `SHOW_ARM_MESH` back to `true` to bring
it back later.

Verified: headless load clean; screenshot confirms the equipped weapon
(tested with Dagger) still renders and holds its position with no arm
geometry attached.

---

## 2026-08-30 (even later) — Two-Handed Second Arm, Sweep Variety, Weapon Stance

User follow-up on the arm rig work above: "Two handed weapons should
clearly need two hands, so see if you can add the second arm and also
feel free to sweep from side to side as well... I'm also hoping to add a
stance for melee weapons, holding right click puts you in a stance that
preps you for heavier or special attacks... This can also work for caster
weapons to do an innate ability... This will also work for ranged weapons
to aim their weapons."

**Investigated before writing anything** (right-click binding, existing
block/parry, weapon roster, `is_two_handed`, naming collisions): right
mouse button was completely unbound; Parry is a timed F-key press, not a
hold-to-block, so no conflict. `Weapon.is_two_handed` already exists and
is already enforced in `EquipmentComponent` (a two-handed primary clears
sidearm/offhand automatically) - no new equip-rule logic needed. Only
three weapon `.tres` instances exist in the whole project: Greatsword
(two-handed), Dagger, Service Pistol (ranged) - no Rapier, no caster
weapon of any kind. `StanceComponent.gd` already means something
unrelated (enemy poise/posture bar) - the new player-held mode is
`WeaponStance.gd`, deliberately a different name.

**Second arm** (`PlayerArmRig.gd`, `set_two_handed()`): the single-arm
rig was refactored to build N independent 3-bone chains (an inner `_Arm`
helper class) instead of one hardcoded skeleton. `Player._update_active_
weapon_visual()` calls `arm_rig.set_two_handed(weapon.is_two_handed)` on
every equip change. The off-hand arm has no weapon/hand-attachment of its
own - it reaches to a secondary grip point near the primary hand
(`OFFHAND_HAND_POS`) and plays whatever pose the primary arm is playing
(same rotation values, not mirrored - both hands move together on a real
two-handed grip). Screenshot-verified: both arms visibly converge on the
Greatsword's grip.

**Swing variety**: `PlayerArmRig` now holds 5 pose sets (`PoseSet` enum) -
the original diagonal `CLEAVE` plus two new horizontal `SWEEP_RIGHT`/
`SWEEP_LEFT` slashes. Normal attacks cycle through all three
(`NORMAL_COMBO_POSES`) each successive press instead of playing the same
cut every time. `play_attack_swing()` now blends from whatever pose is
*currently* applied rather than always starting from rest, so combo
attacks and stance-to-swing transitions don't visually snap.

**Weapon stance** (`WeaponStance.gd`, new component on Player, right
mouse via the new `stance` input action): holding right-click enters a
per-weapon mode. Melee holds a weapon-specific "ready" pose
(`PlayerArmRig.enter_ready_pose()` - the special's own windup pose, held
indefinitely instead of auto-returning); pressing Attack while active
calls `PlayerMeleeAttack.try_special_attack()` instead of a normal swing.
Two new pose sets exist just for specials: `BIG_SWEEP` (Greatsword - an
exaggerated version of the horizontal sweep) and `DASH_THRUST` (Dagger -
arm draws back then extends straight out). Specials deal 1.8x motion
value over 1.4x duration with a 1.25x bigger arc than a normal swing of
that weapon (`SPECIAL_MOTION_VALUE_MULTIPLIER`/`SPECIAL_DURATION_
MULTIPLIER`/`SPECIAL_INTENSITY_MULTIPLIER`). Dagger's special also calls
`Player.try_special_dash()`, a thin wrapper around the existing Shift-tap
Dash sharing its exact same cooldown/state (deliberately not a separate
free dash resource) - best-effort: the thrust still lands even if the
dash itself is on cooldown, just without the lunge. Ranged weapons get a
different `WeaponStance` branch entirely: no pose, just a camera FOV
tween down to 55° while held (`AIM_FOV`), and `PlayerRangedAttack.
try_attack(aimed)` now takes an `aimed` flag worth a flat 1.4x damage
multiplier when firing while zoomed - there's no spread/accuracy system
in this project to tighten instead, so this is a damage reward rather
than a real precision mechanic.

**Explicitly not built - no backing content exists yet**: a Rapier's
dash-and-thrust (mapped onto Dagger instead, as the closest existing
light one-handed weapon - `WEAPON_TYPE_SPECIAL_POSE` just needs a new
entry once a real Rapier item exists) and a caster weapon's innate
ability (no equippable item in this project identifies as a caster
weapon at all - spellcasting via `PlayerAbilityCast.gd` is entirely
independent of the weapon slot, and the `conduit` equipment slot exists
but nothing reads it - there's nothing for a `Mode.CASTER` branch to key
off yet).

Verified: headless scene loads clean throughout; an 11-check scratch test
covering off-hand-arm construction, combo cycling, stance pose changes,
and special-attack motion-value/duration/state-machine behavior all
passed; two real screenshots (Greatsword two-handed grip, Greatsword
stance ready pose) confirm both visually read as intended. Not
exhaustively screenshot-verified: the exact angles of `SWEEP_RIGHT`/
`SWEEP_LEFT`/`DASH_THRUST` and the off-hand grip's precise placement -
these are plausible numbers in the same spirit as the primary arm's own
first-pass placement, not confirmed correct the way the primary grip
connection and the two-handed convergence were. Both of the un-verified
pieces broke, per the very next user report - see below.

---

## 2026-08-30 (still later) — Stance Pose Bug, Slower Greatsword Sweeps

User report with a screen recording: "The first person animations still
don't feel right for great sword, slower side to side cleaves would look
good. And the stance does not put you in a proper stance, it makes the
sword and arms disappear to the sides. You should poise your sword ready
in that position attached" (a reference screenshot of a held-ready blade,
clearly on-screen and forward-facing).

**Root cause, found by re-deriving the math rather than guessing**:
`WeaponStance`'s melee branch was reusing the special attack's own
windup pose (`get_special_pose_set()`) at `get_special_intensity()` -
`_effective_swing_intensity()` (1.3 for Greatsword) times
`SPECIAL_INTENSITY_MULTIPLIER` (1.25) = 1.625x. Applied to `BIG_SWEEP`'s
windup shoulder yaw (70°), that's ~114° of shoulder rotation - well past
enough to swing the sword and arm out past the edge of the screen. This
exactly matches "makes the sword and arms disappear to the sides" and
was never screenshot-verified in the previous pass (flagged as such at
the time - see above).

**Fix**: stance and "the attack that stance preps" are no longer the same
pose. New `PlayerArmRig.PoseSet.GUARD` - a small, mostly rest-adjacent
raise (nothing like BIG_SWEEP's magnitude) - is what `WeaponStance` now
holds, always at intensity 1.0 (no per-weapon or special scaling at all),
so this class of bug can't recur regardless of how big a future special's
own pose gets. `BIG_SWEEP`'s own base angles were also independently
halved and `SPECIAL_INTENSITY_MULTIPLIER` lowered to 1.1, so the special
*attack* itself (not just the stance hold) stays framed too. Screenshot
confirms the sword now stays clearly on-screen, angled up and across the
body, while held.

**Greatsword normal swing**: two changes. `WEAPON_TYPE_SWING_DURATION_
MULT["Greatsword"]` raised again, 1.85x -> 2.4x - "still don't feel
right" even after the previous slowdown pass. More importantly, Greatsword
no longer mixes in the diagonal `CLEAVE` - alternating a vertical cut and
a horizontal sweep every other attack read as two unrelated motions
rather than one weapon's combo, not what "slower side to side cleaves"
was asking for. `WEAPON_TYPE_COMBO_POSES` (new, same minimal-table-plus-
DEFAULT convention as the rest of this file) lets Greatsword cycle only
`SWEEP_RIGHT`/`SWEEP_LEFT` while everything else keeps the full 3-pose
variety.

Verified: headless loads clean; the GUARD-pose fix screenshot-confirmed.
The Greatsword timing/pose-mix change was not re-verified with a live
recording (no practical way to time-capture a mid-swing frame reliably) -
if the "feel" still isn't right, that's the piece most likely to need
another pass.

**Same-turn follow-up**: "The issue is that the other hand lets go of the
sword, and that looks awkward." Root cause: the off-hand arm was applying
the exact same bone ROTATION values as the primary arm (see the previous
entry above), but the two arms have different shoulder positions and
different rest bone-chain shapes - identical rotations from different
rest poses swing the two hands along completely different arcs, so the
off-hand visibly drifted away from the weapon during any swing.

Replaced rotation-sharing with a real analytic 2-bone IK
(`PlayerArmRig._solve_offhand_ik()`, law-of-cosines shoulder/elbow solve)
that targets the PRIMARY hand's actual current position each frame (plus
a small static offset toward the grip's pommel side). First IK attempt
mirrored the off-hand's shoulder all the way across camera-center
(~1.5 units from the primary hand's own area) and was numerically
unreachable through most of a real swing (a scratch test measuring
hand-to-hand drift came back ~0.58 units off - caught before ever taking
a screenshot). Moved the off-hand shoulder to a modest "shoulder width"
step from the primary shoulder instead of a full mirror, which helped but
still wasn't enough reach on its own (peak required distance ~1.34 units
vs. ~0.93 max reach) - added `OFFHAND_TRACKING_DAMPING` (0.5) so the IK's
target only follows half of the primary hand's actual displacement from
rest, guaranteeing it stays within reach at the cost of not being a
perfectly rigid grip-lock. Re-verified numerically after each change
(final: hands stay within ~0.57 units of each other throughout a full
swing, down from as much as ~1.5+ before) rather than re-guessing by eye.

---

First piece of the deferred Dark Messiah-style animation engine pass, built
on the user's own go-ahead after reviewing a concept sketch. The Player
still has no imported skeleton/body asset, so this is entirely procedural:
`PlayerArmRig.gd` builds a low-poly arm mesh at runtime with `SurfaceTool`
(4 tapered-box segments - shoulder cuff, upper arm, forearm, hand/glove)
and a real 3-bone `Skeleton3D` chain (UpperArm -> Forearm -> Hand), rigidly
skinned (each segment bound 100% to one bone, no weight blending - matches
the faceted low-poly look rather than needing a real weight-painting pass).
The existing `WeaponMesh` (still authored in `Player.tscn`, still driven by
`Player._update_weapon_model()` exactly as before) reparents onto the Hand
bone's `BoneAttachment3D` at `_ready()` via `reparent(..., true)`, so its
resting position/rotation is unchanged - only its parent, and therefore its
behavior during a swing, changes.

`PlayerMeleeAttack._play_swing()` now calls `PlayerArmRig.play_attack_swing()`
instead of tweening the flat `WeaponSocket` node's rotation - three bones
move independently through invented windup/strike/recovery poses (shoulder
pulls back and up, elbow bends tighter, then snaps forward past neutral
with the elbow extending and a wrist flick), giving the swing real
anticipation and follow-through instead of one rigid rotation. Ranged
attacks are unaffected (`weapon_socket` itself no longer moves at all,
where it previously did during melee swings too, incidentally).

**Two real bugs caught by screenshot verification, not code reading** (see
`reference_windowed_screenshot_capture` memory) - headless scene loads and
a scratch bone-rotation test both passed cleanly the whole time, but the
rig was invisible in an actual windowed capture:
1. First attempt anchored the bone chain near the `WeaponSocket` origin
   instead of out at the weapon's actual authored position - the arm and
   the weapon ended up nearly a meter apart in depth, with the arm itself
   sitting close enough to the camera to be an off-frame sliver. Fixed by
   anchoring the Hand bone at the weapon mesh's own original local
   position and building the rest of the chain back from there.
2. A hand-built `Skin` resource (manually inverting each bone's rest
   transform for the bind pose) was replaced with `MeshInstance3D`'s
   built-in auto-generated skin (leave `skin` null, it derives bind poses
   from the skeleton's own rest pose) - the manual version's bind-pose
   transform convention was never actually verified against this engine
   version, and switching to the built-in generator removes the whole
   class of "inverted twice or not at all" bugs. This alone didn't fix
   visibility though - the real cause of "invisible" turned out to be
   unrelated (next line).
3. Not a bug exactly, but nearly shipped as one: the placeholder material
   was an unshaded muted brown that blended almost perfectly into
   TestArena's own brown floor/wall geometry - confirmed by temporarily
   swapping in loud magenta, which made the (correctly-shaped, correctly-
   positioned) mesh immediately obvious. Final material is a real lit
   steel-blue-gray so facet shading actually reads as faceted instead of
   flattening into one undifferentiated mass.

Idle sway/bob, the right-click stance/moveset system, kicks, and the sword/
dagger/cast-specific animations are all still deferred - this pass is only
the rig itself plus the melee swing wired onto it.

**Follow-up (same day): grip connection + greatsword weight.** User
screenshot showed the arm floating with zero visual connection to the
sword, and called the swing "far too fast along with the animation." Two
separate fixes:
1. The Hand bone had been anchored to `WeaponMesh`'s own (near-empty)
   pivot node, not the actual weapon model - `Player._update_weapon_model()`
   nests the real weapon scene under `WeaponMesh` with its own extra
   `Vector3(0.4, -0.4, 0.35)` offset for a "held" look, so the two were
   ~0.5 units apart. Measured the real grip position at runtime
   (`arm_rig.to_local(_weapon_model.global_transform.origin)`, a temporary
   debug print, removed once confirmed) instead of computing it by hand -
   two prior placements had both looked plausible on paper and were both
   wrong. `HAND_POS` now sits exactly at the measured grip, which also
   fixes the swing's rotation pivot landing at empty space instead of the
   weapon itself.
2. Swing timing/weight is now per-weapon-type
   (`WEAPON_TYPE_SWING_DURATION_MULT`, `WEAPON_TYPE_SWING_INTENSITY` in
   `PlayerMeleeAttack.gd`) instead of one fixed speed for every weapon -
   Greatsword now swings ~1.85x slower with a ~1.3x bigger arc (total
   swing ~0.9s, up from 0.37s flat before), Dagger stays quick (~0.75x
   duration, ~0.85x arc). The base (no-match) durations themselves were
   also raised - even a Dagger-less default felt too fast. `PlayerArmRig`'s
   pose choreography also changed: windup now ends with a brief held
   anticipation beat instead of flowing straight into the strike, and the
   strike eases in (slow start, fast finish - a heavy object overcoming
   its own inertia) instead of easing out (a flick).

A large combined pass. The user's own message bundled ~18 asks including a
full animation/stance/dash "engine" (Dark Messiah-style) - that piece was
explicitly scoped OUT of this pass by the user's own choice (recommended
option: "well-scoped items first, animation engine as its own pass"),
since the Player has no skeleton/body at all (just a weapon prop on the
camera) and building real movesets needs its own design conversation
first. Everything below is what shipped instead.

**Crafting: Brand over-consumption bug, two layers deep.** User report:
"I only have one of a brand but I can add it multiple times." The
palette's one button per Brand type was bound to a single representative
owned Resource - clicking it twice queued that SAME reference twice.
`CraftingSystem.MAX_SAME_BRAND` (2, doc-exact) allowed it with only 1
real copy owned, and even with 2 genuinely owned copies, consumption
(`GameState.owned_loot.erase(brand)` once per queued entry, reference-
equality) would only ever remove 1 real copy - the second `erase()` call
silently found nothing left to remove. Fixed at the root via a new
`_next_unqueued_owned_copy()` that queues genuinely distinct owned
objects instead of the same reference. Verified with a 7-check test
covering the 1-owned/2-owned/3-owned cases directly.

**Crafting: hover tooltips.** User: "Let me hover over Owned Items... and
Consumables... to see what I'm looking at." Neither the Owned Items rows
nor the Consumables row (a bare `Label`, no tooltip mechanism at all)
showed anything on hover before. Both (plus the Brands list, previously
just a flat `tooltip_text` string) now use `ItemSlotButton`, the same
rich `ItemCard` hover mechanism Inventory/Fate Board/Abilities already
share.

**Counter damage.** User: "If you melee attack an enemy while they are
mid attack animation, you deal Counter damage and deal 15% more damage."
New `EnemyMeleeAttack.is_attacking()`/`EnemyRangedAttack.is_attacking()`
(their own Telegraph-or-Strike / Windup states) checked in
`PlayerMeleeAttack._deal_damage()` before the Riposte branch - a real hit
during that window multiplies damage by 1.15 and fires a new
`EventBus.counter_hit` signal (logged in the debug overlay, same
convention `riposte_executed` already gets).

**Dash.** User: "Tapping shift and a direction should allow players to
dash in a direction." Reuses the `sprint` action (already bound to
Shift) rather than a new binding - `just_pressed` fires once on the
initial keydown regardless of hold duration, so a tap dashes and
continuing to hold still sprints normally afterward. A fixed-impulse
burst that decays, same shape as the existing Slide mechanic, on a 1s
cooldown.

**Movement speed reduced while melee attacking.** User request, exact
wording. `PlayerMeleeAttack.get_move_speed_multiplier()` (0.5x for the
whole Windup-through-Recovery window, not just the instant Strike) now
feeds `Player._effective_speed()` alongside the existing Instinct/status-
effect multipliers.

**Nine spell mechanic rewrites**, each replacing the generic instant-AoE-
at-cast-point every ability used until now with a real, distinct
mechanic per the user's own description of each:
- **Black Hole**: "shouldn't be a DoT, but deals Entropic damage every
  .25 seconds" - no more instant hit at cast, `BlackHoleField` now ticks
  real damage (fresh `roll_damage()` each tick, crit varies) every 0.25s
  to anything in its pull radius, including an enemy pulled all the way
  to the center (a `dist < 0.05` guard meant only to protect the pull
  math's normalize was accidentally also skipping damage there -
  caught by the test suite, fixed).
- **Caltrops**: now actually slows, via a new generic `"slow"` status
  effect (`StatusEffectComponent.gd`) independent of Cold's own Chill -
  reusing Chill for a Physical/Piercing effect would have been a
  thematic mismatch. Refreshed every damage tick while an enemy stands
  in the field.
- **Cinder Lance / Thunder Javelin**: "should throw a spear... at a
  crosshair, this should pierce" / "should work like Cinder Lance." Both
  now fire a real traveling `PiercingBolt` (new shared effect, doesn't
  `queue_free()` on its first hit like the ranged-weapon `Projectile.gd`
  does) aimed at the camera's forward direction. Thunder Javelin's own
  tuning was brought down to Cinder Lance's tier (was notably better on
  every axis - faster cooldown, better grade - despite being asked to
  "work like" it) rather than left to quietly outclass it.
- **Flame Jets**: "flamethrower type spell, slowing the character down
  and throwing flames at what the player is looking at." A new timed
  channel (`PlayerAbilityCast`'s own state, not a persistent scene) that
  re-aims at the camera's CURRENT forward direction every tick (not
  locked at cast time) and applies a 0.4x move-speed multiplier for the
  channel's duration, read by `Player._effective_speed()` the same way
  the melee attack-speed penalty above is.
- **Winter's Eye**: "throw out a sphere of ice that shoot a spiral of
  icicles at enemies around it" - a new `WintersEyeOrb` travels from the
  player toward the target point, ticking proximity damage+Chill to
  nearby enemies as it goes (the "icicles" are approximated as ticks
  rather than literal spawned sub-projectiles - flagged, a scope call
  given everything else in this pass), then detonates for a burst hit on
  arrival.
- **Thunder Sweep**: "fire out bolts of lightning along the floor
  originating from the player" - 8 `PiercingBolt`s spawned radiating
  outward in a full circle, flattened to the horizontal plane (a ground
  bolt shouldn't inherit camera pitch the way a crosshair-aimed one
  should). Cooldown raised slightly (3s -> 4s) since it can hit several
  enemies at once at each one's full damage, unlike the single-target
  spells sharing that same cooldown tier.
- **Flame Wall** (new spell, not doc-sourced - invented per the user's
  own description, no Section 26 entry exists for it): a ground-targeted
  wall, oriented perpendicular to the caster->target direction. Ignites
  on entry (once per pass, not per physics frame a stationary enemy sits
  in it) and separately ticks direct damage to anything currently inside.
- **Frost Armor retaliation** (user-reported bug: "Frost Armor doesn't
  properly deal cold retaliation damage to enemies when they melee
  attack the player"): it never had a retaliation mechanic at all before
  this, just the same generic instant AoE every other ability started
  with. Now a pure self-buff at cast (no AoE hit) - `EnemyMeleeAttack.
  _resolve_hit()` calls `PlayerAbilityCast.trigger_frost_armor_
  retaliation()` at the exact moment a melee strike lands on the player,
  dealing a real Cold hit + Chill back at the attacker, matching the
  doc's own wording exactly ("Enemies that strike in melee range trigger
  a Retaliation Damage burst of Cold damage. Applies Chill on
  retaliation hit.").

**Motion value review.** Applied per-weapon-type differentiation to the
melee system too, per the user's own request ("faster movesets... lower
motion value, while slower weapons like the greatsword will have a
higher motion value") - `PlayerMeleeAttack.WEAPON_TYPE_MOTION_VALUE`
(Dagger 0.65, Greatsword 1.35, same minimal-table-plus-DEFAULT convention
`Constants.WEAPON_BASE_CRIT_CHANCE` already uses). `StatSummaryBuilder.
gd`'s "Predicted Damage" preview was updated to read the same per-weapon
value - it explicitly promises to never drift from what a real swing
deals, so it had to follow this change too, not just `PlayerMeleeAttack.
gd` itself. Reviewed every ability's motion_value/scaling_grade/cooldown
together for internal consistency; adjusted Thunder Javelin (see above)
and Thunder Sweep's cooldown - the rest already read consistently with
the doc's own "low motion value = fast/chainable, high = slow/committed"
framing and were left alone.

Verified in stages throughout rather than all at once at the end - a
17-check combat test (dash/attack-speed/Counter damage) and a 22-check
spell test (one per new mechanic: no-instant-hit, periodic ticks, pierce-
through, retaliation, channel damage+slow, radiating bolt count, orb
travel, wall ignite+DoT), both including cleanup/regression checks for
the systems they touched. The spell test also caught two real test-
methodology bugs worth remembering: `Area3D.body_entered` only fires from
genuine engine physics steps (`await get_tree().physics_frame`), not from
manually calling `_physics_process()` in a loop - the proximity-check
effects (Black Hole/Caltrops) don't care since they scan
`get_nodes_in_group("enemy")` directly with no real collision query
involved, but `PiercingBolt` absolutely does.

## 2026-08-30 (later still) — Boss Animations: Stage 2 of the MDX Pipeline

User: "Let's work on animations for the first boss now" - the pipeline's
own README had this scoped as "not yet implemented" with the math worked
out but unwritten. Built it.

**Baking.** Each MDX Sequence becomes one glTF animation
(`tools/mdx_pipeline/mdx_to_gltf.js`'s `buildAnimations()`). Every
animated node's per-frame LOCAL matrix (`Translate(pivot)*Translate(T)*
Rotate(R)*Scale(S)*Translate(-pivot)` - the same formula confirmed
against `war3-model`'s `updateNode()` in the Stage 1 entry above) is
sampled at a fixed 30Hz across the Sequence's frame interval and
decomposed into T/R/S. Used `gl-matrix` for the composition/decomposition
math rather than hand-rolling it - it's already a `war3-model` transitive
dependency, and its `mat4.fromRotationTranslationScaleOrigin` is the
literal same function `war3-model`'s own renderer calls, which removed a
lot of the risk a hand-rolled version would have carried.
`GlobalSeqId`-scoped channels (independent looping tracks - idle
blinking, cloth sway) are scoped out, same "no real spec need
established" reasoning as other simplifications in this pipeline.

**Caught and fixed a real bug in the same pass**: `usableAnimVector()`'s
first draft had an operator-precedence bug (`a && b && c && d === null ||
e === undefined ? f : null` - `&&` binds tighter than `||`, so this
didn't parse as intended and would throw on any node missing a channel
entirely, i.e. most of them). Fixed before ever running it, by writing it
as plain sequential `if` returns instead of a single dense expression.

**Wired into the boss's actual combat state machine**
(`FigmentBoss.gd`), not just exported and left inert: idle/walk selection
off `Enemy`'s own chase velocity (extracted into a new
`_update_animation_state()`, split out from `_physics_process()`
specifically so it's testable without a real Player in the scene for
`Enemy._update_chase()` to steer against), `Attack 1` on
`begin_attack_telegraph()` (layered alongside the inherited color-flash,
not replacing it - both fire), and `Death 1` played to completion via
`await animation_finished` before `_on_died()`'s inherited cleanup/
`queue_free()` runs - the one enemy in this project where death isn't
instant. `loop_mode` (Godot's glTF importer leaves every animation at its
default `LOOP_NONE`) is set at runtime for the two looping clips
(idle/walk) - a gameplay decision, deliberately not baked into the export
step itself.

**Verified in three passes**, learning directly from the scale bug above
(a structural pass alone wasn't enough there): a 14-check structural test
covering the full idle<->walk<->attack<->death state transitions (all
passed after fixing one test bug of its own - the test tried calling the
full `_physics_process()` with a manually-set `velocity`, not realizing
`Enemy._update_chase()` immediately zeroes it back out with no Player in
the scratch scene; switched the test to call the newly-extracted
`_update_animation_state()` directly), then two real windowed screenshots
- one mid-`Walk 1` (clean stride, correct cloth/robe flow, no tearing)
and one mid-`Attack 1` (full weapon follow-through, torso twisted into
the swing) - both confirming the bake is visually correct, not just
structurally present.

## 2026-08-30 — Arator the Redeemer is the First Figment Boss (New MDX->glTF Pipeline)

User dropped a Warcraft III Reforged model pack ("Arator the Redeemer" -
`.mdx` + `.dds` files) into `assets/models/` and asked to build an import
pipeline, then to make it the first Figment boss. Godot has zero native
`.mdx` support, so this is a from-scratch converter
(`tools/mdx_pipeline/mdx_to_gltf.js`), built on
[`war3-model`](https://github.com/4eb0da/war3-model) (an npm library that
parses both classic and Reforged MDX - confirmed against this real
Reforged v1200 file, not assumed from classic-MDX docs, which describe a
different convention). Node.js was installed via `winget` for this
(wasn't present on the machine at all).

The two facts the exporter's math depends on were confirmed by reading
`war3-model`'s own rendering source, not general MDX write-ups: skin
weight bytes (4 joint-index + 4 weight bytes/vertex, indices referencing
the full Nodes array by ObjectId) and the bind-pose math (MDX's
`Translate(pivot)*Translate(T)*Rotate(R)*Scale(S)*Translate(-pivot)`
formula collapses to Identity at rest for every node regardless of pivot
value - so every glTF inverseBindMatrix and rest-pose joint transform is
just Identity, a clean mapping with no per-node special-casing needed).
Verified in three passes: structurally (exact vertex/joint/mesh counts
matched the source file), visually via a real windowed screenshot
(correctly-proportioned, upright, no mesh tearing), and again after wiring
materials (see below).

Deliberately scoped to geometry + skeleton + skinning only for this pass -
no animation baking (the math is worked out, documented in
`tools/mdx_pipeline/README.md`, just not written), and no materials baked
into the glTF itself (glTF wants PNG/JPEG; Godot already imports `.dds`
natively and has `ORMMaterial3D`, a literal match for this asset's
Diffuse/Normal/Emissive/ORM packing, so fighting glTF's texture model
would have bought nothing).

**Wired into `FigmentBoss`**: the placeholder capsule mesh is hidden
(`visible = false`, not deleted - `Enemy.gd`'s telegraph-flash code looks
up `$MeshInstance3D` by exact node name), the real Arator model sits
alongside it as a sibling instance. Materials assigned Godot-side,
hardcoded to this specific model's known 9-geoset order (this model is a
composite rig merging pieces from other base Reforged models this project
has no textures for - those 3 geosets get a flat gray placeholder instead,
same "missing asset, flagged" treatment as everywhere else in this
project; 2 more are diffuse-only since their Normal/ORM references point
at base-game paths not present here). `FigmentBoss._apply_mesh_color()`
overrides the base single-mesh telegraph-flash to work across every real
mesh instead, flashing to a flat color and restoring the real textures
correctly (verified: a scratch test confirmed the exact live surface
materials before/during/after a simulated telegraph). No animation yet -
the boss stands in its natural (not T-pose) bind pose, which reads fine
since no other enemy in this project has skeletal animation either.

Caught two real bugs during verification, both fixed before this reached
the user: (1) the scratch viewing scene's floor `StaticBody3D` had a mesh
but no `CollisionShape3D`, so the boss fell straight through under gravity
(user caught this from a screenshot before I'd even finished diagnosing
it myself); (2) a cleanup command that broadly pattern-matched
`.godot/imported/` cache entries by name to delete scratch-test leftovers
also matched and deleted the REAL permanent asset's cache, breaking every
scene referencing `FigmentBoss.tscn` until a routine post-change headless
sweep caught it and a plain `--headless --import` fixed it.

### 2026-08-30 (later same day) — Fixed: Boss Rendered Far Too Small In Real Gameplay

User report, from an actual gameplay screenshot: the boss was tiny next
to the level geometry. Two compounding bugs, both fixed:

1. **Wrong calibration source.** The exporter's `scale` argument was
   picked (0.0066) against the MDX file's own *declared*
   `Info.MinimumExtent`/`MaximumExtent` (~220x142x288 units), assumed to
   be the model's real bounds. That metadata turned out to be loose/
   padded, not tight - a structural test run earlier in the same session
   had already measured the ACTUAL mesh bounding box at ~98x114x87 units,
   a very different number that was never cross-checked against the
   scale choice. Recalibrated against the real number instead (0.02,
   targeting a height a bit taller than the Player's own 1.8-unit
   capsule - appropriate for a boss).
2. **The scale wasn't even reaching the render.** Independently of the
   number being wrong, the mechanism was broken: `scale` was applied
   directly to a skeleton joint node (also listed in the skin's `joints`
   array). Godot's glTF importer absorbs a joint node's transform into
   internal `Skeleton3D` bone data rather than preserving it as a literal
   scene-tree `Node3D` transform - so the scale factor silently never
   affected the actual skinned render at all, regardless of what value it
   was set to. Two rounds of scratch-test diagnostics missed this (both
   accidentally measured the wrong thing - a mesh instance's own identity
   node transform, then a skeleton's rest-pose bone positions, which are
   all Identity by this model's own bind-pose design - see the entry
   above). Fixed properly by introducing a plain, non-joint "ModelRoot"
   wrapper node that both the skeleton and every mesh instance sit under,
   with the scale applied there instead - not ambiguous with skeleton-
   internal data, and verified this time by an actual visual comparison
   against a reference capsule of known height (1.8) in the same shot,
   not just a printed number.

## 2026-08-30 — Slate System Overhaul, HUD Redesign, Section 26 Spells

Seven user-directed changes in one pass.

**Fate Board layout now persists.** User report: "Slates do not persist
between scenes, they need to stay on the character." Root cause:
`Player._ready()` unconditionally built a fresh, empty `FateBoard.new()`
every scene load (Player is a fresh instance every Hub<->Map reload) -
`GameState` had no serializable record of *which Slate sits where* to
restore from, only ownership. `FateBoard.place_slate()`/`remove_slate()`
now call `GameState.sync_fate_board()` on every change (mirroring
`sync_equipment()`/`sync_ability_loadout()`'s existing pattern);
`Player._apply_saved_fate_board()` restores from `GameState.
fate_board_placements` the same way `_apply_saved_loadout()` already
does. A palette Slate (loaded from `data/slates/instances/`) is
referenced by its `resource_path`; a rolled `owned_slates` drop (no path)
by array index - preserves the exact object identity `FateBoardEditor`'s
single-use-ownership check already depends on rather than reconstructing
a duplicate. Persisted through `SaveManager` too, so it survives an app
restart, not just a scene change. Verified with 3 scratch tests (16 + 8 +
6 checks, all passed): connection-requirement edge cases, the full
`FateBoardEditor` UI placement flow including a Spell Slate's designation
picker, and a real `SaveManager.save_game()`/`load_game()` round-trip -
the real save file at `user://savegame.json` was backed up before that
last test ran and restored immediately after, since `save_game()` writes
for real.

**Slates must now connect.** User direction: "Slates should have to
connect with each other, not be placed freely." `FateBoard.can_place()`
now rejects any placement that isn't orthogonally adjacent to (or
overlapping) an already-placed Slate or a new `FateBoard.ANCHOR_CELL`
(board center, always counts as "placed" so an empty board has a legal
first move) - invented, no doc-given board origin exists (Section 10
calls the board "effectively unlimited"). Only enforced at placement
time; removing a Slate that orphans others from the anchor is allowed,
not retroactively blocked - a simplification the doc doesn't speak to
either way. `FateBoardEditor`'s status line now explains *why* a
placement failed in plain text instead of the raw `insufficient_aether`/
`cell_occupied`/`not_connected` string.

**Animated, type-colored Slate backgrounds.** User reference image: a
moving, color-shifting nebula texture per Slate type. New canvas shader
(`ui/fate_board_editor/slate_nebula.gdshader`) - hand-rolled hash-based
value noise (no external noise texture exists in this project), layered
and time-scrolled with a per-cell phase offset so a run of same-tag
Slates doesn't scroll as one flat blob, tinted by `Constants.
DAMAGE_TYPE_COLOR`, with sparse twinkling stars. Applied via a
`cell_data` texture `FateBoardGrid.gd` rebuilds only when placements
actually change, not on every hover-driven redraw. This is a deliberate,
flagged exception to the project's usual no-shader placeholder-art
convention (see `StatOrb.gd`'s header) - motion was the actual content
requested, and a CPU `_draw()` loop redrawing noise every frame would
have been both slower and far more code.

**Ward orb redesigned.** User direction: "Ward should appear as a fill
from top to bottom covering only 20% of the Life orb, oriented to the
right." Replaced the old outer-ring-around-the-rim design
(`StatOrb.set_ring_value()`/`_ring_fraction`/`ring_color`, all renamed to
`set_ward_value()`/`_ward_fraction`/`ward_color`) with an inset vertical
band along the orb's right edge, 20% of its diameter wide, clipped to the
circle's own curve at every scanline and filling/draining top-to-bottom
via the exact same `waterline_y` formula the main Life liquid fill
already used - same visual language, different placement.

**XP bar redesigned.** User direction: "mostly yellow/gold/orange... look
dynamic and move with visible stars in the bar when its filled." Replaced
the static 6-color rainbow `GradientTexture1D` with a `ColorRect` running
a new shader (`ui/player_hud/xp_bar.gdshader`) - a drifting warm gold/
amber/deep-orange blend, a sweeping highlight band, a slow noise-based
cloud texture, and twinkling stars. The bar's existing shrinking-clip-
window reveal mechanic (unchanged) already only shows the filled portion
of whatever's drawn underneath, so "stars only in the filled part" came
for free with no extra masking logic needed.

**Section 26, "Ability Staging Ground", found and mined.** Requested: a
spell list from the docs, implemented as much as possible. A docx-
extraction search (this project's established fallback for content the
PDF reader misses) surfaced a real, dense spell list the existing 9
abilities were never actually checked against - Ice Pulse/Comet/Winter's
Eye/Frost Armor really are doc-sourced, but Cinder Lance/Inferno/Static
Discharge/Stormcall/Entropic Decay are invented names from before this
section was found. Flagged as a conflict per user instruction ("for any
conflicts please ask me"); user chose to keep both sets rather than
retire the invented five. Added 8 new doc-sourced abilities: Flame Jets
and Meteor (Fire - Meteor reuses Comet's own fall-and-impact VFX outright
as the same mechanic, just Fire-colored), Thunder Javelin (small-radius
ground-target approximating "single target focus" - this project's cast
model has no discrete single-target lock) and Thunder Sweep (Lightning),
Black Hole (Entropic - a real 2.5s pull toward center via a new
`BlackHoleField` effect scene, on top of a deliberately thin instant hit
per the doc's own "low direct damage"), Caltrops (Physical - a new
`CaltropsField` effect scene dealing repeat Piercing damage over 5s; the
doc's "and are slowed" half is scoped out, since reusing Cold's Chill for
a Physical effect would be a thematic mismatch and no type-agnostic slow
exists), and Blink/Purge (Utility - the only two abilities with zero
damage component, special-cased in `PlayerAbilityCast._cast()`'s early
returns rather than forced through the generic enemy-damage loop; Blink
raycasts the player forward up to 8m, Purge clears the player's own
active debuffs via a new `StatusEffectComponent.clear_all_effects()` -
Purge's enemy-buff-stripping half isn't built, since no enemy-buff system
exists to strip anything from). Not built: Purity From Within (needs a
persistent toggle/channel ability archetype), Blinkstrike (needs a
weapon-scaled special dispatch outside the generic Ability damage model),
Conduit/Prowess (both explicitly "(Passive)" in the doc - no passive-node
system exists for a hotbar to grant).

**Slate-designated spells.** Requested: a Slate mechanic that binds to a
player-owned Tome/spell and interacts with it (trigger/buff/modify/
autocast). Found real doc grounding for exactly the autocast case -
Section 10's Unique Slate "The Unbound Chorus" ("Designate one Spell
skill - that skill automatically triggers when its cooldown expires"),
already present as inert flavor data (`unbound_chorus.tres`) with no
runtime mechanism reading it. Built the general framework - `Slate.
requires_spell_designation`, a `FateBoardEditor` picker over the player's
owned Abilities (not just the 4-slot hotbar), `FateBoard.PlacedSlateData.
designated_ability_id` (persisted) - and one concrete implementation on
top of it: `PlayerAbilityCast._process_slate_autocasts()` fires the
designated ability automatically once its cooldown reaches 0, at the
doc's own 60% damage, no resource cost, no Riposte/Composure interaction,
all three straight off The Unbound Chorus's own modifier list. Buff/
retrigger/modify variants are explicitly out of scope for now - no doc
example exists for those, so building them now would be pure invention
with nothing to implement against.

**Bug caught during verification, fixed in the same pass:** the new
Blink ability's wall-raycast originated at the player's own
`global_position` (feet/floor height) - a horizontal ray started exactly
at floor level immediately self-intersects the floor collider, reporting
a 0-distance "hit" and zeroing out every blink. Fixed by raycasting from
camera height instead, same as the existing ground-target aim raycast
already does. Caught by `scratch_big_test.gd`'s own Blink check before
this reached the user.

## 2026-08-30 — Fixed: Resistance Bounds Set, Strength/Arcane/Enigma's Missing "% Increased Damage" Per-Point Bonus Wired Up

Two related user directions in one pass: "The floor for resistances
should be -200%, the ceiling for resistances should be 95%" and "All of
the stats should be giving % increased damage for their respective
category and not a high amount."

**Resistance floor/ceiling.** `DamageCalculator.resistance_mitigation()`
previously had an invented 75% cap and an intentionally uncapped floor
(so Resistance Shred, patch v3.2, could push it arbitrarily negative).
Neither the Master doc nor either patch gives an exact number for this -
patch v3.2 only says Resistance Shred "can reduce Resistance below zero"
with no floor stated. Replaced with user-set `RESISTANCE_FLOOR := -200.0`
/ `RESISTANCE_CEILING := 95.0`, both applied via a single `clamp()` on the
resistance percent before converting to a mitigation fraction - shared by
both `Player.take_damage()` and `Enemy.take_damage()`, the only two call
sites.

**Strength/Arcane/Enigma's per-point "% increased damage."** Checked
Section 12's "The Six Stats — Per Point Values" table (docx-extracted,
`documents/Project_Aether_Master_v3.docx`) against what's actually
implemented: the table gives Strength +1% increased Physical damage per
point, Arcane +1% increased Elemental damage per point, Enigma +1%
increased Esoteric damage per point - `Constants.STAT_GLOSSARY` already
had this exact text as a tooltip string, but `Weapon`/`Ability._base_hit()`
never actually added it to the `increased_percents` pool DamageCalculator
consumes. What WAS implemented is a separate, also-doc-real mechanic:
Section 10's "Main Stat by Tag" table, where the same stat's raw point
value multiplies directly into the Stat Scaling Grade term (`stat_value *
effective_scale`) - this is likely what the user was seeing as "a high
amount," since a high-Grade weapon (S-grade: 150-200% of stat value) with
a stacked main stat scales hard through that channel alone, with the
doc's own separate, modest 1%-per-point "increased" bonus never actually
applying on top. Both mechanics are doc-real and meant to stack (Section
10 governs weapon/ability scaling; Section 12 lists universal per-point
stat effects) - so the fix wasn't replacing the scaling role, only adding
the missing modest layer: `increased_percents` in both `_base_hit()`s now
includes `stat_value` directly (1 raw point = 1%, matching the doc's flat
rate exactly, no invented multiplier).
- Verified with a 6-check test: resistance -500% clamps to -200% (mitigation
  -2.0); resistance 150% clamps to 95% (mitigation 0.95); in-bounds
  resistance values (-50%, 40%) pass through unchanged; 0 Strength still
  gives 0 damage (increased% can't manufacture damage from a zero
  scaling base, same property as the earlier Ward fix); and a direct
  `DamageCalculator.calculate()` comparison confirmed +50% increased (50
  Strength points) multiplies final damage by exactly 1.5x. All 6 passed.
  `TestArena` still loads clean.

## 2026-08-30 — Fixed: Fresh Characters Started With 900 Ward From Nowhere

User report: "Why do I start with 900 ward? ... Ward should only come
from your armor" - correct catch. The Ward/Resistance patch pass gave
every character a flat 300 base + 60 per Enigma point (invented, meant
to land near Patch v3.2's own "Low 800-1200" target band) regardless of
equipped gear - a completely ungeared character (baseline Enigma 10) got
`300 + 10*60 = 900` Ward for existing, with zero items actually granting
any of it.

User clarified further mid-fix: Ward should come from armor AND Enigma,
but Enigma should apply as an INCREASED% multiplier on the armor's own
flat Ward, not contribute its own flat amount - so zero Ward-granting
gear still means zero Ward no matter how much Enigma investment exists
(a multiplier on 0 is 0).

- Removed the flat base/per-Enigma-point constants entirely.
  `Player._apply_derived_stats()` now computes `ward.set_max_ward(
  equipment.compute_flat_ward_bonus() * (1.0 + enigma *
  WARD_INCREASED_PER_ENIGMA))` - `flat_ward` gear affixes are the only
  base, Enigma only scales what's already there. `WARD_INCREASED_PER_
  ENIGMA` (2%/point) is invented - no doc-exact rate exists for this
  specific multiplier (the patch's only exact Enigma/Ward number is the
  separate restoration-RATE one, untouched by this fix).
  `Player.tscn`'s `WardComponent.max_ward` default reset from 300 to 0
  to match (functionally inert either way - `_apply_derived_stats()`
  overwrites it at boot - but 300 was actively misleading to read).
- Verified with a 4-check test: a fresh character with starting gear
  (no `flat_ward` anywhere in this project's starting loadout) now has
  exactly 0 max Ward; artificially high Enigma with zero Ward gear still
  gives exactly 0 (proving the multiplier can't manufacture Ward from
  nothing); a real armor piece with a 200 `flat_ward` affix at 0 Enigma
  gives exactly 200; the same armor at 25 Enigma gives exactly 300 (200 x
  1.5, confirming the multiplicative math) - all 4 passed. `TestArena`
  still loads clean.

## 2026-08-30 — Fixed: Entering a Figment Froze the Game

User report: "I entered my first Figment, and the game froze" - a real
regression from the previous turn's Reality Engine selection-screen work.

Root cause: `RealityEngine._enter()` called `get_tree().change_scene_to_
file(GameState.MAP_SCENE)` without first clearing `get_tree().paused`.
The OLD Map Device flow rolled and traveled directly from an
`_unhandled_input` callback, never pausing anything - but the NEW
selection screen (`ShopScreen`, opened to let the player pick a Figment)
pauses the tree like every other menu in this project, and `_enter()`
never unpaused before leaving. `paused` is a `SceneTree`-level flag that
survives a scene change, so the new `GeneratedMap` loaded already paused -
every node without `PROCESS_MODE_ALWAYS` (the Player, every enemy) simply
never ran. This is a known, previously-fixed class of bug in this exact
project (`DeathScreen`/`MainMenu`/`PauseMenu` all carry the identical
`get_tree().paused = false` line before their own `change_scene_to_file()`
calls, with a comment explicitly warning about it) - a
`grep -rn change_scene_to_file` across every `.gd` file confirmed
`RealityEngine.gd` was the only of 7 call sites missing it.

Added the missing line, in the same position as the other 6 already-
correct sites. Verified by direct code inspection (a one-line ordering
fix matching an established, already-proven pattern used successfully 6
other places in this codebase) plus a fresh `Hub`/`GeneratedMap` clean-
load sanity check - a dynamic regression test that actually exercises
`_enter()` was attempted but abandoned: `change_scene_to_file()` tore
down the test's own node before the test script could inspect
post-call state, which is itself consistent with the scene change now
actually completing promptly rather than hanging.

## 2026-08-30 — Main Menu: Fixed the Invisible Lightning Bug, Added Trees

User reported "I haven't seen lightning flashes" on the Main Menu -
turned out to be two real, compounding bugs, not just rare timing.

- **Bug 1**: `night_sky.gdshader`'s flash blend was damped by
  `clamp(dir.y * 0.5 + 0.6, 0.0, 1.0)`, weighted toward straight-up
  (`dir.y` near 1) and weak near the horizon - exactly where
  `MainMenuBackground`'s camera actually points (a near-flat forward
  look, mountains filling most of the frame). The flash was real and
  firing, just mostly happening off-screen above where the player could
  see. Floored the falloff instead of scaling toward zero.
- **Bug 2**: `_on_thunder_started()` only boosted the `DirectionalLight3D`'s
  energy, but `MountainRange`/the new `TreeSilhouette` both use
  `SHADING_MODE_UNSHADED` materials (a deliberate choice for the cheap
  flat-silhouette trick) - unshaded materials ignore scene lighting
  entirely, so the light boost never touched them. The flash was
  sky-shader-only, and the sky is a thin band above a frame mostly full
  of unlit mountain silhouette. `MainMenuBackground` now tracks every
  registered silhouette material + its base color and lerps each one's
  albedo directly during a flash, alongside the sky and the light.
- Also tightened the thunder interval (14-32s → 6-16s, `ProceduralThunder`'s
  class default) and added a quick second flicker ~0.12s after the first -
  real lightning rarely reads as one clean fade.
- **Added trees** (`TreeSilhouette.gd`, new, user request): a foreground
  band of 22 procedural conifer silhouettes - trunk + 3 narrowing
  triangular tiers, same `SurfaceTool` flat-facing-camera trick
  `MountainRange` already uses, scaled/seeded per-tree for variety. Adds
  a 3rd depth layer to the existing far/near mountain parallax.
- Verified with a 50-check test: silhouette registration count (2
  mountains + 22 trees), a full flash provably brightening every single
  one of them (not just the sky), flash-intensity-0 restoring every
  material to its EXACT original color (no drift), the tightened thunder
  interval, and every tree's position landing inside its configured band -
  all 50 passed. `MainMenu.tscn` still loads clean. Did not additionally
  verify with a live screenshot this pass (a Godot editor session was
  already open, which the established capture procedure needs to be the
  only running instance) - the automated checks directly prove the
  mechanism (materials actually change color, trees actually exist at
  the right positions), but exact framing/scale is still worth a look
  next session.

## 2026-08-30 — Figments/Reality Engine: Rename, Selection UI, Drops, Empowering, Bosses, Figment Tree Scaffold

## 2026-08-30 — Figments/Reality Engine: Rename, Selection UI, Drops, Empowering, Bosses, Figment Tree Scaffold

User asked for a large bundle: rename "Map" items/device to "Figments"/
"Reality Engine," make Figments selectable (not auto-roll-and-commit),
droppable, craftable-to-be-harder, scaled, and give each a boss whose
death "completes" it - plus a Figment Tree scaffold to spend completion
points. None of this is doc-sourced (Section 24 doesn't even list an
endgame loop as designed) - a from-scratch invented system throughout.

- **Renamed for real**: `data/maps/map_item.gd`/`map_roller.gd` →
  `data/figments/figment_item.gd`/`figment_roller.gd`
  (`MapItem`→`FigmentItem`, `MapRoller`→`FigmentRoller`);
  `entities/interactables/map_device/MapDevice.gd`/`.tscn` →
  `entities/interactables/reality_engine/RealityEngine.gd`/`.tscn`
  (`MapDevice`→`RealityEngine`). Real `git mv`s, not just new files -
  history follows. `GameState.active_map` keeps its field name (still
  means "the Map's active modifiers") but its type is now `FigmentItem`.
  The unrelated `MapScreen`/`GeneratedMap`/`MapGraph` (the `M`-key
  room-graph viewer and the dungeon-level generator) are untouched -
  different "Map" meaning entirely, not what was asked to rename.
- **Real selection UI**: the Reality Engine no longer auto-rolls and
  commits on `E` - it opens a list (reuses `ShopScreen`, the exact same
  generic list-purchase UI GearShop/SpellTestShop already share, plus one
  small addition - an optional per-row `button_label` override so "Enter"
  reads right instead of "Take") of every owned Figment, plus an
  always-available free Tier 1 offer so there's never a hard floor on
  playing before any Figment has dropped.
- **Droppable**: `Enemy._maybe_drop_loot()` gained a 6% Figment roll
  (`FigmentRoller.roll_for_drop()`, tier scaled near the killing Map's
  own tier ± 1, clamped to a new `MAX_TIER` of 10) - reuses `_spawn_pickup()`
  directly since `FigmentItem` already extends `Item`, no new pickup
  field needed (unlike Slates, which needed one). `ItemSerializer` gained
  a `FigmentItem` branch so dropped/owned Figments actually survive a
  save/load, and `InventoryScreen._is_equippable()` now excludes
  `FigmentItem` - without this it would have hit the exact same "click
  silently clears your real equipment" bug the Brand/consumable pass
  fixed two turns ago (`equip_slot` defaults to HELMET on every `Item`
  subclass that doesn't set one).
- **Craftable (harder)**: `CraftingSystem.empower_figment()` - a
  dedicated action, not routed through the Brand/Cube system at all
  (a Figment's affixes are enemy/loot multipliers, not the flat_<stat>/
  damage-% pool Brands roll against, so the generic Cube path doesn't
  apply semantically). `CraftingScreen` shows a Gold-gated "Empower"
  button instead of the normal Cube UI when the selected item is a
  Figment - raises tier by 1 and re-rolls/strengthens one affix via a new
  `FigmentRoller.strengthen()`.
- **Boss + completion**: `FigmentBoss` (new archetype, `entities/enemies/
  figment_boss/`) - roughly an 8x-health/2.2x-damage/10x-reward
  `HeavyHitter`, spawned in the Vault room's platform slot in place of the
  old reward `GlassCannon` ("one Vault per Map" already guarantees
  exactly one, so it's the natural home for the one guaranteed boss too,
  zero extra map-generation plumbing needed). Its death fires a new
  `EventBus.figment_completed` signal.
- **Figment Tree scaffolding** (`systems/figment_tree/`, deliberately
  NOT a full system per the request's own "prepare legs" framing):
  `FigmentTreeNode` (Resource: id/name/cost/prerequisite/a stub
  `effect_key`) + `FigmentTree` (5 hand-authored nodes, real
  `can_unlock()`/`unlock()` validation against a new
  `GameState.figment_tree_points` - `GameState._on_figment_completed()`
  grants 1 point per completed Figment's tier). No UI screen exists yet,
  and no node's `effect_key` is wired into anything mechanical - both
  explicitly left for later.
- Verified with a 52-check real scene-load test: the roller's tier/drop-
  scaling/clamping, Empower's exact tier/affix effects, a full
  `ItemSerializer` round-trip, the Reality Engine's entry-building logic,
  a real `FigmentBoss` vs. a real `HeavyHitter`'s stats side by side, the
  boss's death actually emitting `figment_completed` with the right
  Figment attached, points accumulating by tier, the Tree's full unlock/
  prerequisite/re-purchase-refusal logic, the Inventory equip-guard
  regression check, and the Crafting screen's Empower button end-to-end
  (Gold spent, tier raised) - all 52 passed. `Hub`/`TestArena`/
  `GeneratedMap` all still load clean, including `GeneratedMap` now
  spawning a real `FigmentBoss` in its Vault room.

## 2026-08-30 — Crafting: Preview a Brand's Possible Rolls Before Committing

User asked for it directly: clicking a Brand in the Crafting screen
should show what it can actually roll, not just add it to the Cube
blind. Added `CraftingScreen._show_brand_preview()`, wired into the
existing click handler (still adds the Brand to the Cube too, unchanged) -
for a Damage/Defensive/Umbrella Brand it lists every entry
`ItemRoller._pool_for_brand_tag()` would actually draw from for the
currently selected item (the exact same pool a real craft rolls against,
so the preview can't promise something a craft wouldn't produce); for a
Utility/Special Brand (Render, Cleave, Binder, ...) it shows the Brand's
function description instead, since those don't roll from a pool at all.
Verified with a 4-check test (real pool entries shown, a placeholder
value not a fake rolled number, no leaked printf tokens, a Utility
Brand's description shown instead) - all 4 passed.

## 2026-08-30 — Tooltip UX Overhaul, Distinct Stat Cards, Stance Tuning

User reported three UX issues in one pass: the Alt-hold advanced tooltip
felt sticky/unintuitive, hover tooltips weren't fast enough, and Item/
Slate/Ability cards were hard to tell apart at a glance. Asked
specifically to check how Path of Exile 2 and Victoria 3 handle
Alt-hold tooltips before redesigning - PoE2 confirmed via search: Alt is
a genuine HOLD modifier (release it, the info goes away), not a
click-to-pin toggle, which is what this project actually had.

- **`AdvancedTooltip`/`ItemSlotButton` rewritten**: Alt press-while-
  hovered still opens the card, but Alt release now closes it too -
  unless the mouse has moved onto the card itself (so a player can still
  one-handed-hold-Alt-then-mouse-onto-the-card to click through mod-tier
  ranges/glossary links), in which case it closes once the mouse leaves
  the card instead. The old version stayed pinned open until Esc/
  outside-click regardless of Alt state - the actual "sticky" bug.
- **Tooltip delay dropped from 0.15s to 0.03s** (`project.godot`,
  `timers/tooltip_delay_sec`) for a near-instant feel.
- **`ItemCard` gained a real type-distinction system**: Item/Slate/
  Ability cards previously differed only by a rarity-colored border - a
  Rare Item and a Rare Slate rendered with the literal same border color
  (both rarity enums map RARE to yellow), user-caught. Now each type
  layers 3 independent, asset-free cues: a colored type badge ("ITEM"/
  "SLATE"/"SPELL", drawn first so it's the first thing seen), a distinct
  corner-radius/border-width silhouette (Item sharp, Slate rounded +
  thicker border, Ability the roundest of the three - no gear has soft
  corners, only spells do), and a faint background tint. Slate's badge
  uses a fixed color independent of the Slate's own rarity, so a Common
  and a Mythic Slate both still read as "Slate" instantly. Ability cards
  are now colored by the ability's own damage type instead of one flat
  blue for every spell regardless of element - a free improvement beyond
  what was asked: spells are now distinguishable from EACH OTHER too, not
  just from items/Slates.
- **`StanceComponent.apply_attack_stance_damage()` reduced by 80%**
  (`ATTACK_STANCE_DAMAGE_MULTIPLIER = 0.2`) - user-reported: ordinary
  attacks were depleting Stance so fast that Composure Break triggered
  almost immediately, drowning out Parry's intended role as the primary
  Stance-break tool (Section 07: "depleted primarily through successful
  Parries"). `apply_parry_damage()` (used by real Parries) is untouched,
  still full-strength.
- Verified with a 16-check real scene-load test: the exact stance-
  reduction math, Item vs. Slate cards sharing a rarity color but
  differing in every other cue, an Ability card's border matching its own
  damage type, each card's badge text/color, and the full Alt hold/
  release/mouse-over-card state machine - all 16 passed. `TestArena`
  still loads clean.
---

## 2026-08-30 — Design Patch v3.2: Ward/Resistance System Overhaul

User dropped a new design doc (`Project_Aether_Patch_v3_2.docx`) into
`documents/` as part of a larger request and asked for it to be read and
applied. Extracted and read it in full before touching code (177 lines,
short enough to read start to finish) - a complete revision of Ward,
adds a real Resistance system, removes Scorch, adds Resistance Shred.

- **`WardComponent` rewritten**: absorbs ALL damage types now (the old
  Esoteric-only restriction is gone), no mitigation of its own (pure
  buffer). Real regen for the first time ever - 2s delay after any hit
  (reset by every subsequent hit), then 4% of max Ward/second, +5% on
  kill (`Enemy._on_died()`), +15% on Parry (unchanged ratio, still
  invented - no exact number given for Parry specifically even though
  passive/on-kill are now doc-exact). Every restoration source scales by
  a new `restoration_multiplier` (Enigma +1%/point, "Ward Restoration is
  a unified stat").
- **Ward pool size** now has a real formula (`Player._apply_derived_stats()`):
  invented base + Enigma scaling landing baseline near the patch's "Low"
  band, plus `flat_ward` gear affixes - which existed since early in this
  project but were purely descriptive (README gap #18) until this patch
  gave Ward a formula to feed.
- **Resistance System** (new): `StatSheet.equipment_resistance` (Fire/
  Cold/Lightning/Esoteric - the last unifying Aetheric/Entropic/Pale per
  the patch), summed from 4 new `ItemRoller.AFFIX_POOL` entries
  (doc-exact 11-27% range, matching the patch's own Ring implicits) and
  reusing the Crafting system's existing `Temper` Brand category. Added
  the 4 named Resistance Rings (Ember/Frost/Volt/Void) as real items.
  `DamageCalculator.resistance_mitigation()` mirrors `physical_mitigation()`'s
  role for Elemental/Esoteric damage - capped at 75% (this project's own
  invented ceiling, the patch caps nothing explicitly) but with no floor,
  so Resistance Shred can push it negative.
- **Order of operations rewritten** in `Player.take_damage()`: Armor
  (Physical) or Resistance (Elemental/Esoteric) mitigates first, then
  Ward absorbs whatever's left regardless of type, then Health. Ignite's
  existing Resilience mitigation (`StatusEffectComponent._tick_ignite()`)
  now stacks with Fire Resistance automatically, for free - it already
  routed through `take_damage()`.
- **Resistance Shred** (new mechanic, `StatusEffectComponent`):
  diminishing-returns stacking verified against the patch's own worked
  example (20%/15%/10% -> 32.5%, confirmed each source beyond the first
  contributes at half of its OWN value, not a compounding chain). Wired
  into both `Player.take_damage()` and `Enemy.take_damage()` - enemies
  have no Resistance stat of their own, but "0% base - shred%" is still
  real negative Resistance, which is the patch's own primary framing for
  the mechanic (shredding an enemy). No current applier exists - the
  patch introduces it via a Throwable-focused Unique this project can't
  build yet (no Throwable weapon category).
- **Scorch**: the patch removes it as a universal status effect. Nothing
  to remove in this project - Scorch was never implemented in the first
  place (already scoped out of `StatusEffectComponent`'s original pass
  as needing a Fire-channel mechanic that doesn't exist).
- Verified with an 18-check real scene-load test: Ward absorbing every
  damage category, regen's delay/rate timing, `set_max_ward()`'s
  missing-value preservation, the resistance formula at its cap and past
  zero, Shred's exact stacking math, a full `Player.take_damage()` pass
  proving Resistance actually reduces what reaches Ward, a real `Enemy`
  taking exactly 20% more Fire damage after a Shred application, and
  gear affixes reaching both `compute_resistance_bonuses()` and
  `compute_flat_ward_bonus()` - all 18 passed. `TestArena`/`Hub`/
  `GeneratedMap` all still load clean.

## 2026-08-30 — Slate System Expansion: Real Stats, Mastery, Chain Damage, a Roller

User asked to expand the Slate system; a survey turned up that placing
Slates, computing chains, and tracking Aether budget all worked and
updated the UI live, but NONE of it reached `StatSheet`/`DamageCalculator`
- the whole Fate Board was a placement puzzle with no combat effect.
User picked all three offered directions: wire Slate output into
gameplay, add a real acquisition path (a `SlateRoller`), and author more
content.

Re-read Section 10 from the docx-extracted design doc rather than
guessing at the mechanics - found doc-exact numbers for the Chain Bonus
tiers (already transcribed correctly in `Constants.CHAIN_BONUS_TIERS`
from an earlier pass), a "Stats Per Tile" formula (1.7 Main Stat/tile +
0.8 Random Stat/tile, 5+ tile Slates only), a Main Stat by Tag table
(matches `Constants.DAMAGE_TYPE_MAIN_STAT`, already in the project for
weapon/ability scaling), and Mastery's real definition: "tag-specific...
multiplying both the per-tile chain bonus rate AND weapon scaling grade
effectiveness for that tag" - the causality is Mastery amplifies chain
bonus, not the reverse (an earlier assumption while planning this that
the doc corrected on a careful re-read).

- **`StatSheet` gained `slate_bonus`/`chain_bonus_by_tag`** alongside the
  existing (but never-populated) `mastery_by_tag`. `FateBoard.
  compute_stat_bonuses()` sums every placed Slate's `flat_<stat>`
  modifiers into the first, reusing `EquipmentComponent.AFFIX_STAT_KEYS`
  so a Slate modifier means exactly what a gear affix already means.
  `FateBoard.compute_mastery_bonuses()` sums "mastery" modifiers by tag
  into the second - `Weapon`/`Ability._base_hit()` were ALREADY reading
  `stat_sheet.get_mastery(damage_type)` into the damage formula's
  scaling-grade multiplier since early in this project; nothing had ever
  written to it. Just adding a source made Mastery real with zero changes
  to the damage formula itself.
- **`ChainCalculator.amplify_by_mastery()`** (new): takes raw per-tag
  chain results and each tag's Mastery, returns `(1 + mastery)`-amplified
  bonus per tag - kept separate from `compute_chains()` so the raw board
  geometry stays usable without a `StatSheet` (`FateBoardEditor`'s own
  chain label still shows the unamplified numbers). The amplified result
  feeds `Weapon`/`Ability._base_hit()`'s `increased_percents` parameter -
  every damage roll already accepted this array, nothing had ever passed
  anything into it. Whether a Slate's own STAT rolls should also be
  chain-amplified is explicitly unresolved in the doc itself ("deferred
  pending balance evaluation") - left unamplified, matching that stated
  deferral rather than guessing past it.
- **`Player._apply_fate_board_bonuses()`** (new): listens to
  `EventBus.slate_placed`/`slate_removed` (both already emitted by
  `FateBoard`, nothing new needed there) and recomputes all three
  StatSheet fields plus `_apply_derived_stats()`, so a placed Slate's
  Vitality immediately affects max Health the same frame, same as
  equipping gear already does.
- **`SlateRoller`** (new, mirrors `ItemRoller`/`BrandRoller`): rolls all
  five of Section 10's axes. Tag/Hybrid/shape (a small invented template
  pool spanning 2-11 tiles) are randomized; the stat formula is NOT
  rolled in a range once size is chosen - it's the doc's own deterministic
  per-tile formula. Small (2-4 tile) Slates get a Mastery modifier
  instead of stats, matching the doc's "no stat contribution... pure
  modifier expression" - an invented reading of what that modifier
  actually IS, since the doc never says. Dropped as loot (`Enemy.gd`,
  10% chance/kill, same flat-independent convention as Tomes/Brands) via
  a new `LootPickup.slate` field (Slate doesn't extend Item, so it needed
  its own field alongside `item`) and two new EventBus signals
  (`slate_dropped`/`slate_picked_up` - `loot_dropped`/`loot_picked_up`
  are typed to `Item`, which Slate isn't).
- **`GameState.owned_slates` + `SlateSerializer`** (new): real Slate
  ownership now persists across saves, same full-data rationale as
  `owned_loot`/`ItemSerializer`. `FateBoardEditor`'s palette now shows
  the hand-authored catalog (unlimited, unchanged) PLUS every owned
  rolled Slate NOT currently placed (`_is_slate_available()`) - a rolled
  Slate is single-use until pulled back off the board, unlike the
  catalog's infinite samples. Fate Board LAYOUT (which Slate sits where)
  still isn't saved (unchanged, existing gap) - only ownership is.
- **9 new hand-authored Slates** (`data/slates/instances/`) spanning 7 of
  the 9 damage tags, both stat-formula and Mastery-only variants, and one
  Hybrid (Cold/Fire) - the project's first Slate content beyond the
  original 2 samples.
- Found and fixed one real bug while building this: `SlateRoller`'s
  shape templates are plain untyped `Array`s (a GDScript const
  array-of-arrays literal doesn't infer `Array[Vector2i]` for the inner
  arrays), so a direct assignment to `Slate.shape_cells` crashed with a
  type error on every roll - fixed with an explicit element-by-element
  copy into a typed array.
- Verified with a 183-check real scene-load test: stat/Mastery
  aggregation, chain-amplification math at an exact value, live
  `EventBus`-driven `StatSheet` updates on a real `Player` (place a
  Slate, watch Strength rise; remove it, watch it revert), an end-to-end
  proof that a chain bonus multiplies actual predicted weapon damage by
  exactly the expected ratio (and does NOT leak across tags), `SlateRoller`
  output respecting every doc bracket/formula across 40 rolls,
  `SlateSerializer` round-trips, and the palette's single-use gating -
  all 183 passed. `TestArena`/`Hub`/`GeneratedMap` all still load clean.

## 2026-08-29 — Real Per-Cell Inventory Positioning (the Swap Fix Wasn't Enough)

User tried the swap fix from the previous entry and it still wasn't
right: dropping on an empty cell across the grid landed the item right
next to the other real items instead of in the exact cell dropped on,
and everything in between visibly slid over. Root cause the swap fix
didn't address: the grid was still backed by a plain ordered list
(`GameState.owned_loot`'s array order, or `_stack_entries`' derived
order) - "drop on empty slot 30" and "drop on empty slot 8" were
indistinguishable to that model, both just meaning "append to the end of
the real items." A list can't represent a gap; only real per-cell
position tracking can.

- **`InventoryScreen._slot_assignment`** (new): entry key -> the grid
  cell the player actually put it in, relative to `_draggable_start_index`
  so the whole real-items region can slide as a block if the catalog's
  shown count changes without invalidating stored positions. `_resolve_
  slots()` places every entry at its remembered cell if free, otherwise
  the lowest free cell in entry order (so a never-touched item still
  just fills in left-to-right/top-to-bottom, unchanged from before).
  Entry keys: Brands key off `"brand:<item_id>"` (intentional - that's
  exactly what makes duplicates stack into one entry); everything else
  keys off its own Resource's `get_instance_id()`, since `item_id` alone
  isn't unique per-instance for non-rolled items (two separately-dropped
  Infusion Stones share `item_id` but must NOT merge the way Brands do).
- **`GameState.owned_loot`'s own array order is no longer touched by
  dragging at all** - the previous swap-fix version still flattened
  reordered entries back into it; now only `_slot_assignment` changes,
  which is simpler and also happens to make the whole equipped-item-
  position-preservation dance from the last entry moot (nothing reorders
  the array, so there's nothing to preserve against).
- Position is intentionally session-local, not persisted (`GameState`
  never sees `_slot_assignment`) - README flagged gap #26. Doing better
  would need a real save-stable per-item id, which doesn't exist yet
  (`ItemSerializer.from_dict()` reconstructs fresh Resource objects with
  new instance ids on every load) - flagged rather than guessed at.
- Verified with a 25-check rewrite of the previous test, including the
  literal bug report as its own case (drag to a far empty cell, assert it
  lands exactly there AND every other real item's slot is provably
  untouched), plus occupied-slot swap, position surviving a plain rebuild
  with no changes (simulating close/reopen), and confirming
  `GameState.owned_loot`'s order truly never changes anymore - all 25
  passed. `TestArena`/`Hub`/`GeneratedMap` all still load clean.

## 2026-08-29 — Inventory Drag Now Swaps Instead of Inserting

User caught this in play immediately: dragging an item onto a slot was
inserting it just before that slot's original position (the previous
entry's design), which shoved every later slot down by one instead of
actually placing the dragged item where it was dropped.

- **`InventoryScreen._on_item_drag_dropped()` rewritten as a real swap**:
  the display order (`_stack_entries`) is swapped at the entry level
  first (source and target trade places, full stop), then flattened back
  into `GameState.owned_loot`'s UNEQUIPPED positions only - equipped
  items keep their own absolute array index untouched throughout (their
  relative order was never meaningful to anything downstream; only the
  unequipped order the player actually sees needs to stay stable).
  Dropping past the last real slot (empty padding, nothing to swap with)
  still moves the dragged stack to the end, same as before.
- Verified with an updated 20-check version of the previous test:
  single-item swap, whole-Brand-stack swap, drop-on-empty-padding, and a
  new check that an equipped item's exact array position survives an
  unrelated swap elsewhere in the list - all 20 passed.
  `TestArena`/`Hub` reload clean.

## 2026-08-29 — Rearrangeable Inventory + Stacking Brands (+ an Equip-Click Bug Fix)

User asked for two things: a moveable/rearrangeable inventory grid, and
Brands that stack instead of taking one slot per drop.

- **`ItemSlotButton` gained opt-in drag-and-drop** (`draggable`, off by
  default): `_get_drag_data()`/`_can_drop_data()`/`_drop_data()` are
  Godot's own native Control drag API, emitting a new
  `item_drag_dropped(source_index, target_index)` signal off each
  button's own index in its parent container. Off by default so Fate
  Board/Abilities/Shop's own `ItemSlotButton` usages are untouched -
  only `InventoryScreen` turns it on.
- **`InventoryScreen`'s grid is now rearrangeable**: dragging a slot onto
  another reorders `GameState.owned_loot` directly (remove the dragged
  stack, reinsert just before the target's original position) - no new
  save-format field needed, array order was already part of `SaveManager`'s
  existing save data. Only real owned_loot entries are draggable; the
  directory-scanned "one of each hand-authored base" catalog always sits
  first, fixed, un-draggable and un-targetable (its scan order isn't
  something the player owns to rearrange).
- **Brands now stack**: `InventoryScreen._build_stack_entries()` groups
  identical Brands (same `item_id` - fungible crafting currency, not
  unique rolled gear) into one grid slot showing a count ("Impel x3")
  instead of one slot per drop, and the whole stack drags as one block.
  Everything else (weapons, armor, unique rolled items, crafting
  consumables) stays one slot per item, unchanged.
- **Found and fixed a real bug while touching this code**: clicking any
  grid slot called `EquipmentComponent.equip(item)` unconditionally.
  Brands and the 3 crafting consumables (added to `owned_loot` two turns
  ago) default to `equip_slot = HELMET` (an inherited-but-meaningless
  field, same as `MapItem` already notes for itself) - clicking one in
  the inventory silently cleared whatever the player actually had
  equipped in that slot (`item as Armor` safe-casts to `null` for a
  non-Armor type, so `helmet = null`). Added `InventoryScreen.
  _is_equippable()` to gate the click handler; a Brand/consumable click
  now shows a status message pointing at the Crafting screen instead.
- Verified with a 17-check real scene-load test reusing `TestArena.tscn`
  (stack counts and `loot_indices`, grid button text, single-item and
  whole-stack drag reordering producing the exact expected
  `GameState.owned_loot` order, and - the regression check - equipping a
  helmet then clicking a Brand and confirming the helmet stays equipped)
  - all 17 passed. `TestArena`/`Hub`/`GeneratedMap` all still load clean.

## 2026-08-29 — Enemy Tier Scaling + Crafting System (The Cube, Brands, Corruption)

User asked for two things: enemies that scale with the Map's tier, and
the Crafting system from Section 20 of the design doc.

**Enemy tier scaling** (`Enemy.gd`): `MapItem.tier` already fed
`enemy_health_multiplier`/`enemy_damage_multiplier` indirectly through
`MapRoller`'s random affix rolls, but neither is guaranteed to land on a
given Map - two Tier 5 Maps could end up no tougher than two Tier 1 Maps
by chance. Added a deterministic curve on top (+15% health/+10% damage/
+20% XP+Gold per tier above 1, invented, Section 24 defers Map/tier
balance entirely) so tier always matters regardless of what affixes rolled.

**Crafting System** (`systems/crafting/CraftingSystem.gd`, `ui/crafting/`,
`data/brands/`, hotkey `K`): pulled Section 20 and Section 14/15's Cube/
Socket content from the docx-extracted design doc rather than guessing -
found a full "Three distinct crafting methods" table (The Cube/Brand
combinations, Infusion/Shrivening Stone, Shard of Tharsis) plus a named
Brand list (~29 entries) and a Corruption outcomes list, but also found
Section 24 ("Deferred Design") explicitly listing "Cube combination
rules," "Brand rarity tiers," and "Corruption probability distribution"
as NOT YET DESIGNED by the doc itself - not a gap in this project's
reading, a gap the doc names about itself. Built all three methods with
this project's own invented placeholders for those specific unresolved
pieces, flagged throughout (README gap #25), same convention as every
other deferred-design gap already in this project.

- **`Brand`** (new `Item` subclass, `data/brands/brand.gd`): 24 of the
  doc's ~29 named Brands exist as real `.tres` instances (all 9 Damage
  Type, all 5 Defensive Type, all 4 Umbrella, all 6 Crafting Utility, plus
  Binder/Rectify from Special/Rare) - Facsimile/Amalgam/Imbue cut, each
  being its own separate mechanic (duplication, mod-pool merging, a new
  "powerful implicit" pool) with no natural home here. Dropped as loot
  only (`BrandRoller.gd`, same flat-chance convention as Skill Tomes) -
  wired into `Enemy._maybe_drop_loot()` alongside a new, rarer roll for
  Infusion Stone/Shrivening Stone/Shard of Tharsis (`data/consumables/`).
- **`ItemRoller.AFFIX_POOL` extended** with a `brand_tags` field per
  entry (which Brand category can draw it) and 4 new descriptive-only
  entries (Evasion/Resistance/Resilience/skill cooldown) so every Brand
  category has something real to roll - same "descriptive-only, not
  aggregated into a formula" caveat flat_armor/flat_ward already carried
  (gap #18), just extended, not a new gap.
- **`CraftingSystem.craft_cube()`**: no utility/special Brand present ->
  category Brands (Damage/Defensive/Umbrella) add one new weighted affix,
  a Brand placed twice just doubling that category's odds (covers "max 2
  of the same Brand" without a separate stacking rule). With a utility
  Brand present, Render/Refine/Cleave/Excise/Bore/Sever each do their
  doc-described thing for real - Cleave locks one modifier (player-chosen,
  click an affix row in the UI) and rerolls the rest, a second Cleave
  risking destruction; Sever, combined with a category Brand in the same
  craft, permanently seals that tag, with Binder protecting the seal from
  a second Sever's undo-chance. When several utility Brands are placed
  together (undefined by the doc), a fixed invented priority order decides
  which one governs - documented, not silently arbitrary.
- **Infusion/Shrivening Stone**: finally wire `Weapon.infused_damage_type`,
  which existed unused since early in the project - Infusion rerolls it to
  a random type other than native, Shrivening clears it.
- **Shard of Tharsis**: `CraftingSystem.corrupt()` rolls one of Section
  20's own 8 listed outcomes (weighted, invented), and separately rolls
  the doc's stated "chance to retain craftable/corruptible status" -
  failing that roll sets a new `Item.is_craftable = false`, permanently
  blocking any further Cube craft or corruption on that item.
- **`CraftingScreen`** (new, built in code like `PlayerHUD` rather than a
  hand-laid-out `.tscn` - three columns: owned target items, the Cube
  itself, owned Brands/consumables). Deliberately restricted to
  `GameState.owned_loot` only, never the hand-authored "one of each base"
  list `InventoryScreen` shows for convenience - those are shared
  `load()`-cached Resources, and crafting one in place would have
  permanently corrupted that base `.tres` for the rest of the session
  (including future `ItemRoller.roll()` picks from it). Wired into
  `PauseMenu`'s existing hotkey router (`open_crafting`, `K`) and every
  scene that already carries the other menu screens (`Hub.tscn`,
  `GeneratedMap.gd`'s `UI_SCENES`, `TestArena.tscn`).
- Verified with a 89-check real scene-load test: tier scaling's exact
  growth curve at tier 1 and tier 5, every Cube function (including a
  50-iteration loop confirming Cleave's destroy chance actually fires),
  Sever's tag-sealing blocking a later add, Binder's consumption
  exemption, the max-2-same-Brand and is_craftable gates, Infuse/Shrive,
  Corruption's outcome variety and its craftable-retention odds across 20
  fresh items, and full `ItemSerializer` round-trips for `Brand` and the
  4 new `Item` fields (`cleave_count`, `sealed_tags`, `is_corrupted`,
  `is_craftable`) - all 89 passed. `Hub`/`GeneratedMap`/`TestArena` all
  still load clean with the new scenes/nodes wired in.

## 2026-08-29 — Status Effect System (Ignite, Chill/Freeze, Electrocute, Unraveling)

User asked what to build next; agreed on a status-effect system since
`Ability.applies_status_effects` already existed on 6 of 9 spells but did
nothing (flagged gap #12), and it's the natural unlock for two more
standing gaps (Vitality's Resilience/DoT mitigation, Intellect's Debuff
effectiveness - gap #14). Pulled Section 09's real effect table from the
docx-extracted design doc rather than inventing names - it lists 11
effects across Physical/Elemental/Esoteric; scoped this pass to the 5
with a real applier today (Ignite/Chill/Freeze/Electrocute/Unraveling -
all Elemental/Esoteric, matching the spells that already declare them).
Physical family (Bleed/Armor Shred/Stagger-Stun) has no weapon-side proc
mechanic and Scorch/Aetherburn/Pallid have no Fire-channel/Aetheric/Pale
ability yet - both left for `StatusEffectComponent` to grow into later.
Blind is explicitly deferred in the patch doc itself, not modeled at all.

- **`StatusEffectComponent`** (new, `entities/components/`): bidirectional
  by design (attached to both `Player.tscn` and `Enemy.tscn`) even though
  only Player→Enemy is exercised today - no enemy currently applies an
  effect, but the component doesn't care which side owns it. Ignite ticks
  Fire DoT damage over 4s (50% of the triggering hit, spread across 8
  ticks); Chill slows move/action speed 30% and a 3rd application within
  its own window escalates to Freeze (full immobilization) instead of
  just refreshing; Electrocute is a flat stun; Unraveling raises Esoteric
  damage taken 25%. All durations/magnitudes are invented - the doc gives
  qualitative behavior only, no numbers (flagged gap #24).
- **Resilience/Debuff effectiveness wired for real**: `Player.resilience`
  (Vitality × 3, doc-exact) feeds `DamageCalculator.dot_mitigation()`
  (`Resilience / (Resilience + 2000)`, soft-capped 50%, also doc-exact)
  to reduce Ignite ticks. The *applying* side's Intellect stat extends
  Chill/Electrocute/Unraveling's duration by 1.5%/point (also doc-exact).
  Renamed two ability instances' effect ids to match Section 09's actual
  terminology now that it's been read (`stormcall.tres`/
  `static_discharge.tres`: `"shock"` -> `"electrocute"`;
  `entropic_decay.tres`: `"weaken"` -> `"unraveling"`).
- **Combat-loop integration**: `PlayerAbilityCast._cast()` now applies
  each hit ability's `applies_status_effects` to every enemy it damages.
  `Player.take_damage()`/`Enemy.take_damage()` both run damage through
  `get_damage_taken_multiplier()` (Unraveling). Stunned (Electrocute/
  Freeze) enemies have `EnemyMeleeAttack`/`EnemyRangedAttack`'s state
  machine paused, not reset, at the top of their own `_physics_process()`
  - a frozen mid-telegraph enemy resumes exactly where it left off, not
  from Idle. Stunned Player loses jump/parry/attack input for the same
  physics tick movement already zeroes out through the existing
  `_effective_speed()` chain.
- **Visual feedback**: small colored dots above an Enemy's head (one per
  active effect, tag color reused from `Constants.DAMAGE_TYPE_COLOR` via
  the effect's underlying damage type) sit below the existing riposte
  indicator. `PlayerHUD` gained a matching top-left chip row for the
  player's own active effects, built/removed live off two new
  `EventBus` signals (`status_effect_applied` already existed unused;
  added `status_effect_expired`). `DebugOverlay` logs both.
- Verified with a 21-check real scene-load test (Ignite DoT ticking +
  natural expiry, Chill→Freeze escalation, movement zeroing, Electrocute
  pausing a mid-telegraph `EnemyMeleeAttack` and resuming after, Unraveling's
  damage multiplier applied on both Player and Enemy `take_damage()`,
  Resilience mitigation's formula at 3 points including its own soft cap)
  - all 21 passed. `Hub`/`GeneratedMap`/`TestArena` all still load clean.

## 2026-08-29 — Real 3D Weapon Models (Greatsword, Dagger)

User asked why the weapon models weren't rendering yet - last entry
explicitly deferred this as too risky to rush, but with the screenshot
capability already proven out, went back and actually did it.

- **`Player._update_weapon_model()`**: keyed by `Weapon.weapon_type`
  (`WEAPON_MODEL_SCENES` - "Greatsword" -> `Great_Sword.fbx`, "Dagger" ->
  `Dagger.fbx`), instances the real FBX scene as a child of `weapon_mesh`
  and clears `weapon_mesh.mesh` so the placeholder box doesn't render
  behind it. Anything unmapped (currently just "Service Pistol" - no
  firearm exists in this melee-focused pack) falls back to exactly the
  old tinted placeholder blade, `_placeholder_blade_mesh` cached once at
  `_ready()` so it can always be restored.
- **Not tinted like the placeholder was** - inspected the imported
  meshes first and found each already has 3 real baked materials (Wood/
  Metal/Dark Metal, flat-colored, no textures needed) - flattening that
  to one damage-type color would look worse than what it replaces, so
  real models keep their own material entirely.
- **Pose tuned by actually looking at it**, not by guessing blind: four
  screenshot iterations (scale 1.0 -> 0.45, rotation guessed wrong twice
  before landing on one where the blade genuinely points up with the
  grip down, position pushed hard toward the bottom-right since the
  original socket offset was tuned for a tiny placeholder box and barely
  moves a life-sized sword's apparent screen position at that distance).
  Landed on a real, presentable "held weapon" pose - not pixel-perfect
  AAA placement, flagged as worth the user's own live nudging for final
  polish rather than more blind iteration.
- Verified via a real scene-load test (5 checks): the real model shows
  and melee still deals damage at the same tuned range, swapping to the
  unmapped pistol correctly restores the tinted placeholder, swapping to
  the dagger shows its own model, and repeated swaps don't leak old
  model instances (exactly `AttackHitbox` + one current model every time).

---

## 2026-08-29 — Real Item Icons + 6 New Items Filling Empty Equipment Slots

User dropped a large batch of purchased/free assets into `assets/`
(1080 files: ~1000 dark-fantasy item icon sprites, 36 low-poly weapon
FBX models, and two full character-animation GLB/FBX libraries with a
rigged mannequin) and asked me to import and use whatever fits.

- **Confirmed Godot 4.7.1 imports FBX/GLB natively** (via ufbx) - no
  Blender/conversion step needed. Ran a full project (re)import (1080
  assets) with zero errors across every category.
- **Real item icons, finally** (`Item.icon_path: String`, not a
  `Texture2D` reference - keeps `ItemSerializer`'s plain-Dictionary
  rolled-item save data JSON-safe). `ItemSlotButton` now shows the icon
  as a child `TextureRect` whenever `item.icon_path` is set, everywhere
  a slot button already existed (inventory grid, paper-doll, shop rows) -
  zero changes needed at any of those call sites, since they all already
  just set `.item = ...`. Falls back to exactly the old colored-square
  look for anything without an icon yet. `ItemCard`'s tooltip also shows
  a small icon next to the title now.
- **Picked icons for all 5 existing hand-authored items** (crude_
  greatsword, padded_coat, guardians_kite_shield, vitality_pendant) by
  actually looking at candidate sprites first, not guessing blindly.
  **`worn_pistol` intentionally has no icon** - this is a dark-fantasy
  icon pack, no firearm exists in it; showing a mismatched sword/wand
  icon for a gun would be worse than the honest color-square fallback,
  so it's flagged as a real gap rather than silently faked.
- **6 new hand-authored items, each with a real icon**, filling
  equipment slots that had *zero* items before this (confirmed by
  listing every `instances/` folder - Helmet/Gloves/Boots/Ring/Belt were
  completely empty, meaning those paper-doll slots could never be
  filled by anything): Worn Dagger (1H melee, Piercing), Battered Helm,
  Worn Gauntlets, Scuffed Boots, Tarnished Ring (+18 Instinct), Frayed
  Belt (+18 Strength). All discovered automatically by `ItemRoller`'s
  existing directory scan - no roller code changes needed, confirmed via
  a 200-roll test that all 6 actually surface as loot.
- **Deliberately did not attempt** the first-person weapon mesh swap
  (FBX models imported cleanly and are ready, but correctly calibrating
  pivot/scale/orientation against `PlayerMeleeAttack`'s already-tuned
  hitbox reach needs real visual iteration I didn't want to rush into a
  broken state) or the character-animation library (a full rigged
  skeleton + `AnimationPlayer`/`AnimationTree` setup is a fundamentally
  new kind of system this project has never had - a much bigger,
  separate undertaking than "wire up an icon"). Both are flagged here
  rather than silently ignored or half-attempted.
- Verified via a real scene-load test (20 checks: every new item loads
  with the right slot + a real loadable icon texture, `icon_path`
  survives an `ItemSerializer` round-trip, `ItemSlotButton` correctly
  shows/hides the icon, the new items equip through the real
  `EquipmentComponent`, and all 6 show up in `ItemRoller` rolls) plus a
  windowed screenshot confirming the icons actually render cleanly in
  both the inventory grid and the equipped paper-doll slots.

---

## 2026-08-29 — Bespoke Cast VFX for Comet, Inferno, Stormcall

User asked for the three ground-targeted spells to have their own
distinct impact effects instead of the generic expanding ring every
ability shares: an ice ball smashing down for Comet, a fire pillar for
Inferno, a lightning strike for Stormcall.

- **`CometImpact`** (`entities/effects/comet_impact/`): an icy sphere
  falls from 8m up (`TRANS_QUAD`/`EASE_IN`, so it accelerates like
  gravity) and lands at the cast point in ~0.32s, then bursts into a
  one-shot `CPUParticles3D` spray of small ice-shard cubes plus the
  existing ring VFX for the ground shockwave.
- **`InfernoPillar`** (`entities/effects/inferno_pillar/`): a
  translucent fire-colored cylinder scales up from nothing to a 4.5m
  column in 0.15s, holds briefly, then fades while overshooting slightly
  taller - plus embers (`CPUParticles3D`, spherical emission, drifting
  upward) bursting from the base.
- **`StormcallBolt`** (`entities/effects/stormcall_bolt/`): a jagged
  bolt - two crossed vertical quads following a randomized zigzag path,
  same ridge-building `SurfaceTool` technique `MountainRange.gd` already
  uses for its silhouettes, just vertical - flashes in and fades in
  ~0.2s total (real lightning doesn't loiter), plus the ring shockwave.
- **Wiring**: `PlayerAbilityCast._play_range_effect()` now looks up
  `ability.ability_id` in a small scene dictionary, falling back to the
  original generic `AbilityRangeEffect` ring for every ability that
  isn't one of these three - untouched otherwise.
- All three VFX are purely visual and don't gate the actual damage
  timing - the hit already lands the instant `_cast()` runs, same as
  before; the fall/rise/flash is a payoff you see for a hit that already
  landed, not a delay before it happens. Flagged in each script's own
  header rather than silently decoupled.
- Verified via a real scene-load test: casting each of the three spawns
  the correct effect class (not the generic ring), and a normal ability
  (Ice Pulse) still spawns the original ring untouched. **Not verified
  visually** - these are sub-second transient effects I can't easily
  catch mid-animation with a screenshot the way a static UI layout can
  be confirmed; the particle counts/colors/timing are unverified in
  practice and worth a look.

---

## 2026-08-29 — Ground-Targeted Spells (Comet, Inferno, Stormcall)

User asked for hold-to-aim targeting on select spells: hold the hotkey,
a ring shows where it'll land, release to cast there.

- **`Ability.is_ground_targeted`** (new field, `true` on comet/inferno/
  stormcall only) - opt-in per ability since most abilities' generic
  self-centered-nova execution doesn't read as "aim a spot."
  `PlayerAbilityCast._on_ability_pressed()` branches on it: a normal
  ability still casts instantly on press (unchanged); a targeted one
  enters an aiming state instead of casting immediately.
- **Targeting ray**: `_get_ground_target_point()` raycasts from the
  camera along its forward direction (this is first-person with a fixed
  center crosshair, so no mouse-position math needed) against the
  physics world - floor, walls, or an enemy's own collision all work as
  a target surface. Aiming at open sky (nothing hit) falls back to
  projecting onto a horizontal plane at the player's own feet height,
  capped at 30m either way so there's always a defined point.
  Re-raycasts every physics frame while held so the ring tracks where
  the camera is currently aimed, not just where it started.
- **Reticle**: a flat `TorusMesh` ring sized to the ability's radius,
  colored by its damage type (reusing the same "flat colored ring"
  language `AbilityRangeEffect`'s cast VFX already established), shown
  on press and hidden on release - not a new visual language, just
  reused.
- **Mana/cooldown are checked and spent on release, not on press** - a
  targeted cast only actually commits once it fires, same as any other
  cast only ever fires once its checks pass. Only one targeting session
  can be active at a time; pressing a second targeted ability's key
  mid-aim is ignored until the first releases.
- `_cast()`/`_play_range_effect()` now take an explicit `cast_position`
  instead of always reading the player's own position - the mechanism
  every ability already shares, just no longer hardcoded to the caster.
- Verified via a real scene-load test (11 checks): holding shows the
  reticle without casting, the reticle tracks an enemy 12m away (well
  outside any self-centered nova's reach), releasing casts exactly there
  and starts the cooldown, and a normal (non-targeted) ability is
  completely unaffected - still fires instantly on press as before.

---

## 2026-08-29 — Riposte Redesign, 5 New Spells, Upgrade Costs, Combat Feel Pass

Large batch: a real Riposte mechanic (previously dead/unused API), a red
flashing "riposte-able" indicator on enemies, 5 new spells across
Fire/Lightning/Entropic, Gold-cost spell upgrades, XP bar layout v2 (full
width, inline text), melee reach/timing tuned further, and faster jump
falls.

- **Riposte, actually wired up for the first time**: `ParryRiposteHandler.
  execute_riposte()`/`can_riposte()` existed since early this project but
  were never called from anywhere (confirmed via a full-project grep) -
  gated on `_riposte_available_target`, only ever set by a successful
  Parry, so an enemy broken by plain attrition damage could never be
  riposted even though `ComposureComponent.is_broken` was already true.
  Redesigned per the user's actual description ("melee attack an enemy
  whose stance is broken to riposte them"): `PlayerMeleeAttack._deal_damage()`
  now checks `composure.is_broken` before rolling a normal hit, and routes
  to `execute_riposte()` instead - 3x motion value, and the damage still
  gets `ComposureComponent`'s existing "+50% damage taken while broken"
  multiplier for free since the break doesn't end until after the hit
  lands. Grants the player 1s of invulnerability
  (`ParryRiposteHandler.is_invulnerable`, checked first thing in `Player.
  take_damage()`) and ends the target's broken state early (consumed, not
  looped). Bigger hitstop/camera-shake than a normal hit for the "finishing
  blow" feel.
- **Red flashing riposte indicator**: `Enemy.gd` builds a small unshaded
  red sphere above the head (hidden by default), shown and blinked via a
  looping `Tween` while `ComposureComponent.is_broken` (new `broken_state_
  started` signal, paired with the existing `broken_state_ended`).
- **5 new spells** (`data/abilities/instances/`): Cinder Lance + Inferno
  (Fire), Static Discharge + Stormcall (Lightning), Entropic Decay
  (Entropic) - same generic-nova execution every ability already uses, so
  no engine code needed beyond authoring the .tres data (9 spells total
  now, up from the single Cold kit).
- **Spell upgrades now cost Gold**: `Ability.get_upgrade_cost()`
  (20 + 15/rank, invented) - `AbilitiesScreen`'s Upgrade button shows the
  cost and disables when unaffordable, not just when maxed. Resolves
  README's old gap #13 ("no cost gating").
- **XP bar v2**: per more specific direction from the user's actual GW2
  reference - spans from just past the level badge to near the right
  screen edge now (not just matching the ability-bar-group's own
  narrower width, which the first pass used), and the XP text sits
  inline on the bar itself (white with a black outline for contrast
  against every gradient color it crosses) instead of floating above it.
  **Found and fixed a real bug while screenshotting this**: the gradient
  texture's `Gradient.colors` was set to 6 colors without also setting a
  matching 6-entry `.offsets` array, leaving it mismatched against the
  default 2-entry offsets - rendered as a garbled/reversed spectrum
  instead of the intended blue-to-red sweep.
- **Melee reach and timing, tuned further**: still short of "should
  strike as far as they should" per the user - blade reach extended
  again (weapon mesh 0.55m -> 0.85m out from the socket, hitbox radius
  0.45 -> 0.55) and windup/strike/recovery cut roughly in half
  (0.2/0.15/0.3s -> 0.1/0.12/0.15s) for a snappier swing-to-ready cycle.
- **Jump falls faster**: `Player._physics_process()` now applies 1.7x
  gravity only while falling (`velocity.y < 0`), not while rising - a
  standard snappier-arc trick that doesn't touch the ascent, so it
  doesn't affect the already-tuned Vault gap-clearing math.
- Verified via two real scene-load tests (13 checks: riposte damage/
  invulnerability/expiry, all 5 new ability ids load, upgrade cost/
  afford-gating/spend-on-upgrade) plus two windowed screenshots (one
  caught the gradient bug above, the second confirmed the fix and the
  new XP bar layout).

---

## 2026-08-29 — Illegible Item-Slot Text (Real Screenshot Diagnosis)

User asked why I couldn't take screenshots to see the game myself. Turns
out this session does have real desktop access (confirmed by capturing
actual screen bounds and a live NVIDIA GPU in a launched process) - not
something to have assumed, and the first attempt over-captured the whole
desktop including private content, which got deleted immediately. Second
attempt (find the Godot window by process name, capture only its own
rect after bringing it to the foreground) worked cleanly and showed the
actual bug: on light item-slot colors (Common-rarity white, some rolled
rarities), the button text was nearly invisible.

- **Root cause**: `_apply_button_color()`-style helpers across the UI set
  a `StyleBoxFlat` background per item/ability/weapon color but never set
  a matching `font_color` - so every colored slot used the same default
  theme text color regardless of how light or dark its background was.
  Confirmed as a systemic copy-pasted pattern, not a one-off: found in
  `InventoryScreen.gd`, `PlayerHUD.gd`'s weapon icon, `AbilityBar.gd`,
  `ShopScreen.gd`, and `AbilitiesScreen.gd` (two call sites).
- **Fix**: new `Constants.get_contrasting_text_color(bg: Color) -> Color`
  (luminance-based black/white pick) called alongside every one of those
  stylebox overrides, setting `font_color`/`font_hover_color`/
  `font_pressed_color` (and `font_disabled_color` where relevant) to
  match.
- Verified two ways: a real scene-load headless run (no errors), and -
  for the first time this session - an actual screenshot of the running
  windowed game showing the fix (dark text now reads clearly against the
  light "Vitality"/"Guardia" slots that were previously illegible).

---

## 2026-08-29 — GW2-Style XP Bar: Below the Ability Bar, Level Badge, Gradient Fill

User shared a Guild Wars 2 screenshot and asked for the XP bar to match
that layout: below the ability bar near the very bottom of the screen,
the player's level shown at the far left, and a multi-color bar instead
of one flat color.

- **Position**: moved from above the Life/Mana orbs + ability bar row to
  below them, in the ~20px gap between that row and the true screen edge.
- **Level badge**: a small square readout sits just left of the bar's own
  left edge (outside its fillable area, not inside it) - GW2 overlaps its
  level circle onto the start of the bar the same way. Updates via the
  same `xp_changed` handler that was already reading `experience.level`,
  since that signal always fires after `ExperienceComponent.add_xp()`'s
  own level-up processing completes.
- **Gradient fill**: `_xp_fill_clip` (`clip_contents=true`, width grows
  with fill fraction) now clips a *fixed-width* `TextureRect` showing a
  `GradientTexture1D` (blue -> teal -> green -> yellow -> orange -> red)
  instead of stretching a texture to fit the growing bar - so the color
  at a given point along the bar stays put as XP fills in, matching how
  GW2's bar actually reveals color rather than remixing it. The exact
  color stops are an invented placeholder spectrum, not a real GW2 color
  match (couldn't inspect their actual asset).
- Verified via a real scene-load test (Hub.tscn, `Player.experience.
  add_xp()`) - badge starts at 1, fill fraction grows correctly, a level-
  up both updates `ExperienceComponent.level` and the badge text, fill
  fraction stays in [0,1] across the rollover. 6/6 checks passed.

---

## 2026-08-29 — Menu Music, Cloud Cover, Moon Fix

User supplied a real track (`assets/music/lament.mp3`) and asked for
clouds in the night sky plus a moon.

- **Menu music**: `MainMenu.gd._play_music()` loads the mp3 at runtime
  (`load()`, not `preload()` - the file had no `.import` config yet
  until Godot's asset pipeline processed it, and `preload()` resolves at
  script parse time, before that's guaranteed), sets `AudioStreamMP3.loop
  = true`, and plays it on a new `MusicPlayer` node. Default Master bus,
  so it already respects the existing volume slider; `volume_db = -10`
  so it sits under the rain/thunder rather than over it.
- **Moon was actually never visible**: `night_sky.gdshader`'s original
  `moon_direction` (0.3, 0.6, -0.5) sat ~50 degrees off the camera's
  forward direction - entirely outside the ~30-degree half-FOV cone, so
  it never rendered on screen despite existing in code. Moved it to
  (0.2, 0.2, -0.95), inside the visible frustum (up and slightly right,
  above the mountain line), and bumped `moon_size` up for a more
  deliberate focal point.
- **Clouds**: added a 4-octave value-noise fbm to the same shader,
  projected onto the same gnomonic sky-plane the stars use, slowly
  drifting via a `TIME`-scaled offset. `cloud_coverage` thresholds the
  noise so higher values mean thicker cloud, not just more of it. Clouds
  occlude the stars/moon underneath them (density scales down their
  contribution) and pick up a lighter tint near the moon's direction, as
  if catching its light on their edges.
- Verified via a real scene-load headless run - shader compiles, music
  loads and plays with no errors. Same benign forced-quit resource
  warnings as before (the abrupt `--quit-after N` kill doesn't free an
  in-progress `AudioStreamPlaybackMP3`/`AudioStreamGeneratorPlayback`
  gracefully; confirmed via `--verbose` that's the entire list, nothing
  else). **Still not verified visually or audibly** - can't confirm from
  here whether the moon's new position/size reads well, the cloud
  density/speed feels right, or the mix level against rain/thunder is
  balanced.

---

## 2026-08-29 — Procedural Night-Storm Main Menu Background + Night Sky Shader

User asked for a Main Menu backdrop: a mountain landscape, rain (visual
+ sound), thunder, and a night sky shader. This project has zero
external art/audio assets anywhere, so everything here is generated at
runtime rather than authored/imported content - consistent with the
rest of the project's placeholder-art convention, just extended to audio
for the first time.

- **Structure**: `MainMenu.tscn`'s old flat `ColorRect` background is
  now a `SubViewportContainer`/`SubViewport` rendering a real 3D scene
  behind the existing 2D menu buttons (which are otherwise completely
  untouched - `MainMenu.gd` needed no changes). A `Vignette` ColorRect
  (30% black, `mouse_filter=IGNORE`) sits between the 3D view and the
  buttons for text contrast.
- **`shaders/night_sky.gdshader`**: a spatial `unshaded` shader on a
  flipped-normals `SphereMesh` skydome - vertical gradient, a hashed
  procedural star field (no texture), a soft moon glow, and a
  `flash_intensity` uniform for lightning.
- **Mountains**: `MountainRange.gd` procedurally builds a jagged
  silhouette "flat" per instance (a `SurfaceTool` ridge strip, unshaded
  flat color, no back/sides) - same layered-cutout trick 2D games use
  for parallax backdrops. Two layers (far/darker, near/lighter) for depth.
- **Rain**: a `CPUParticles3D` emitting thin unshaded translucent box
  streaks from a wide box above the camera, falling with gravity + a
  slight sideways drift.
- **Rain/thunder audio, fully synthesized at runtime**: `ProceduralRain.gd`
  and `ProceduralThunder.gd` push samples into an `AudioStreamGenerator`
  every `_process()` frame rather than playing an audio file - rain is a
  continuous low-pass-filtered white noise wash, thunder is periodic
  (random 14-32s interval) rumble bursts with a fading envelope and a
  heavier low-pass for a deeper tone. Both play on the default Master
  bus, so they already respect the existing `GameState.master_volume`
  slider with no extra wiring. `ProceduralThunder.thunder_started` syncs
  a lightning flash (tweens the sky shader's `flash_intensity` + a brief
  `DirectionalLight3D` energy spike) to the same moment the rumble starts.
- Verified via a real scene-load headless run: shader compiles, no
  script errors, only a benign `AudioStreamGeneratorPlayback` leak
  warning from the abrupt `--quit-after N` process kill (expected -
  same non-issue class as this project's other headless-quit artifacts,
  not a real leak during a normal scene-tree teardown). **Not
  verified visually or audibly** - headless mode can confirm it loads
  and runs without erroring, not what the mountains/rain/sky actually
  look like or the noise/rumble actually sound like. Worth a real look
  and a listen before calling the tuning (colors, mountain proportions,
  rain density, audio levels/timbre) final.

---

## 2026-08-29 — Weapon-Update Bugs, Liquid Orb Fill, Melee Hitbox Reach

User reported the bottom-right weapon indicator and the 3D weapon model
both "don't update properly," the Life/Mana orbs should fill top-to-
bottom instead of sweeping like a clock, and melee "does not properly
hit enemies."

- **Root cause of both weapon-update bugs**: the Primary/Sidearm
  "active weapon slot" toggle (`V` key, `Player._swap_active_weapon()`)
  was left over from before last session's change that moved ranged
  weapons (pistols) into `PRIMARY_WEAPON` alongside melee weapons -
  nothing in the project equips into `SIDEARM_WEAPON` anymore, so
  pressing V (or having previously toggled to it) made both the weapon
  mesh and the HUD indicator show nothing, and equipping a new weapon
  from the Inventory screen never updated the HUD icon at all (it only
  refreshed on the now-largely-dead `V` swap). Removed the toggle
  entirely: `get_active_weapon()` is now just `equipment.primary_weapon`,
  and `EventBus.weapon_swapped` fires from `Player._on_equipment_changed()`
  whenever the active weapon actually changes (tracked via
  `_last_active_weapon`), not just on a manual swap - so both the mesh
  and the HUD indicator update on every real weapon change, and an
  unrelated equip (a ring, armor, etc.) doesn't spuriously re-fire the
  signal. Removed the now-dead `swap_weapon` input action and its README
  documentation.
- **Melee hitbox actually reaches enemies now**: the `AttackHitbox`
  sphere sat essentially AT `WeaponSocket`'s own rotation pivot (offset
  ~0.05m), so the swing's rotation barely moved it in world space
  regardless of the animated arc, and the sphere sat only ~0.6m from the
  camera - short of where an enemy stops to attack (Enemy.stop_distance
  2.3, capsule radius 0.45, i.e. ~1.85m from the camera to its surface).
  Moved `WeaponMesh` (and its child `AttackHitbox`) 0.55m further out
  along the socket's local -Z, both extending base reach to ~1.6-1.9m
  from the camera AND giving the swing's rotation real leverage to sweep
  the hitbox through an actual arc. Bumped the hitbox radius 0.35->0.45
  to match enemy capsule radius. Verified via a real scene-load test
  (Player + HeavyHitter, `try_attack()` at 1.3m/1.9m gaps) - both now
  connect. **Found and fixed a real latent engine error along the way**:
  `_on_hitbox_body_entered()` set `_hitbox.monitoring = false`
  synchronously from inside the hitbox's own `body_entered` callback,
  which Godot disallows ("Function blocked during in/out signal") -
  this error only ever surfaced now because the hit was reliably
  connecting for the first time; fixed with `set_deferred("monitoring",
  false)`.
- **Orb fill direction**: `StatOrb._draw_liquid_fill()` replaces the
  earlier radial pie sweep - computes the exact circular segment below a
  rising/falling waterline (`y = r - 2r*fraction` in local coordinates)
  instead of a clock-style wedge, so the orb drains from the top down
  like a liquid gauge, matching the user's expectation and standard ARPG
  orb HUDs.

---

## 2026-08-29 — Fullscreen Fix, Orb HUD, Wider Stats Panel, Notched XP Bar

User reported the game looks wrong (stretched/wrong aspect) when going
fullscreen, and asked for a HUD redesign: Life/Mana as orbs flanking the
ability bar (Ward as a ring on the Life orb, "HP" renamed "Life"), a
wider stats panel (was visibly truncating text in a screenshot), and an
XP bar with 10%-notch tick marks.

- **Fullscreen aspect fix**: `project.godot` had no `[display]` section
  at all - added one (`window/size/viewport_width/height=1920x1080`,
  `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`)
  so the game scales to fill any monitor's resolution/aspect ratio
  without distortion or black bars, the standard Godot fix for this
  symptom. Untested against the user's actual monitor (no way to drive
  the real windowed game from here) - flag if it's still off.
- **Life/Mana orbs**: new `ui/player_hud/StatOrb.gd` (a `Control` with a
  hand-drawn radial pie fill via `_draw()`/`draw_colored_polygon()` -
  same no-shader placeholder-art convention as everything else) replaces
  the old stacked Health/Mana/Ward bars. Life and Mana orbs now flank
  `AbilityBar`'s slot row at the bottom-center of the screen. Ward
  renders as a colored ring around the Life orb's rim (fills clockwise
  same as the pie) rather than its own bar - visually "on top of" Life
  per the request. "HP" is now "Life" on the orb label.
- **Notched XP bar**: new `ui/player_hud/NotchedBar.gd`, a thin
  `_draw()`-only overlay drawing 9 interior tick lines at each 10%
  boundary, layered on top of the existing fill bar - spans the combined
  width of the Life orb + ability bar + Mana orb, sitting just above them.
- **Wider stats panel**: `InventoryScreen.tscn`'s `StatsPanel` minimum
  width was `230` - too narrow for lines like "Main Hand Crit 100%
  chance / 150% dmg", which were getting cut off at the panel edge (seen
  in the user's screenshot). Widened to `360`.
- **DebugOverlay moved off the stats panel**: same screenshot showed
  `DebugOverlay`'s always-on text overlapping the stats panel's header -
  both were anchored to the top-left corner. Re-anchored `DebugOverlay`
  to the top-right corner instead, out of the way of any left-docked
  screen.

---

## 2026-08-29 — Advanced Tooltips, Inventory Relayout, Weapon-Slot Flexibility, Comment Trim

User asked for an Alt-hover "advanced" tooltip mode, faster tooltips,
equipped items hidden from the inventory grid, a relaid-out
Inventory/Character screen (stats left, grid center, paper-doll right),
Main Hand/Offhand crit display instead of Melee/Ranged, pistols equippable
to the main hand (replacing a two-hander), a shield-render bug fix, and a
project-wide comment-trim pass.

- **Advanced tooltip (Alt-hover)**: new `AdvancedTooltip` autoload
  (`autoloads/AdvancedTooltip.gd`) shows a pinned `ItemCard` that stays
  open until dismissed (`Esc`, an outside click, or its own close
  button) instead of Godot's native hide-on-mouse-leave tooltip - lets
  the player move around and read it. `ItemSlotButton._input()` watches
  for `KEY_ALT` while hovered. `ItemCard.gd`'s `display_item/slate/
  ability()` gained an `advanced` param that adds the close button and,
  for rolled affixes, a full tier range (`ItemAffix.tier/value_min/
  value_max`, now rolled by `ItemRoller` and persisted by
  `ItemSerializer`) plus clickable stat keywords
  (`Constants.STAT_GLOSSARY`) that print the stat's Section 12 per-point
  value inline via `meta_clicked`.
- **Faster tooltips**: `project.godot`'s `[gui] timers/tooltip_delay_sec`
  dropped from Godot's default `0.5` to `0.15`.
- **Inventory relayout**: `InventoryScreen.tscn` is now a 3-column
  `StatsPanel | InventoryPanel | PaperDoll`, so equipping something
  shows the stat change immediately without switching screens. The new
  stats column is shared with `CharacterScreen` via `StatSummaryBuilder.gd`
  (`ui/character_screen/`) rather than duplicated logic in each screen.
  Anything currently equipped is filtered out of the grid entirely -
  it only shows on the paper-doll.
- **Main Hand / Offhand crit display**: `StatSummaryBuilder` now reports
  Main Hand/Offhand Damage + Crit (keyed by equip slot) instead of
  Melee/Ranged - ranged weapons in the main hand now show a real crit
  line, which they previously had none of.
- **Pistols equip to the main hand**: added `Weapon.is_ranged: bool`,
  decoupling melee/ranged attack dispatch from equip slot.
  `worn_pistol.tres`'s `equip_slot` moved from Sidearm to
  `PRIMARY_WEAPON`, so equipping it naturally displaces a two-handed
  weapon via the existing single-slot-replacement rule - no special-case
  code needed. `PlayerMeleeAttack`/`PlayerRangedAttack`/`Player._physics_process()`
  now dispatch off `get_active_weapon().is_ranged` rather than a
  hardcoded slot.
- **Shield-not-rendering-on-first-equip, fixed**: `_update_shield_mesh()`/
  `_update_active_weapon_visual()` were only ever called from
  `Player._ready()` and weapon-swap, never from an ordinary mid-session
  equip via the Inventory screen. Wired into `Player._on_equipment_changed()`
  (already listening to `EquipmentComponent.equipment_changed`), so any
  equip now refreshes both visuals.
- **Comment trim**: pass across the highest-comment-density files in the
  project (`item_roller.gd`, `Player.gd`, `Enemy.gd`, `GameState.gd`,
  `Constants.gd`, `EquipmentComponent.gd`, `PauseMenu.gd`, `MapGraph.gd`,
  `PlayerHUD.gd`, `SaveManager.gd`, and ~20 more) - condensed multi-
  paragraph header comments and inline asides down to concise WHY-only
  notes, no functional changes. Verified via a full class-cache rebuild
  and real scene-load checks on `MainMenu`/`Hub`/`GeneratedMap`/
  `TestArena` afterward.

---

## 2026-08-29 — Stat Wiring, Critical Strikes, Tiered Affixes, Crouch/Slide, Player Jump Fix

User asked to review the six stats and "actually plug them in," build
tiered rolled-stat affixes, add crouch/slide, and fix the player's jump
(a specific room type - the Vault - was impossible to enter). Converted
both design PDFs to `.docx` and extracted plain text via `unzip` +
`sed` (PDF text search had been unreliable) to check what the docs
actually specify before inventing anything - Section 12 "Stat System"
turned out to have a complete "Six Stats — Per Point Values" table and a
full Critical Strike System with exact per-weapon-type base values, none
of which had been read before this session.

- **Real conflict found and resolved with the user**: Section 12 states
  explicitly *"All stats come from gear, Slates, Jewels, and infusions —
  no manual allocation on level up."* The previous session had built
  exactly that (a level-up stat-point-spending UI on the Character
  Screen). Asked the user directly rather than silently overriding
  either the doc or the earlier work; they chose doc-accuracy. Removed
  `StatSheet.unspent_points`/`allocate_point()`/`STAT_POINTS_PER_LEVEL`/
  `POINT_VALUE` entirely, along with the now-dead `GameState.
  saved_stat_sheet_data` persistence path it needed (raw stat values
  never change post-spawn anymore, so there's nothing to save/restore -
  `player_baseline.tres`'s flat defaults are permanently fixed). Leveling
  still exists (invented XP curve, already flagged) but no longer grants
  anything mechanical - `GameState.player_level` now doubles as a rough
  "how strong should this loot be" signal for the Hub's GearShop, which
  has no Map-tier context of its own to use instead.
- **Gear is now the real (and only) source of stat growth.**
  `EquipmentComponent.compute_stat_bonuses()` sums every equipped item's
  `flat_<stat>` affixes into a `Constants.Stat -> float` total; a new
  `equipment_changed` signal (fired on every successful equip()/
  unequip()) drives `StatSheet.set_equipment_bonus()` via `Player.
  _on_equipment_changed()`, so `StatSheet.get_stat()` always reflects
  current gear without any caller needing to know that.
- **Vitality/Instinct/Intellect actually do something now** (Section 12
  per-point values, doc-exact): Vitality -> `+2 Life`/point +
  `+0.1 Life regen/sec`/point (new `HealthComponent.regen_per_second` +
  `_process()` tick, plus `set_max_health()` that heals by the delta on
  an increase rather than just inflating the denominator). Intellect ->
  `+2 Mana`/point + `+0.1 Mana regen/sec`/point (on top of
  `ManaComponent`'s existing flat base regen). Instinct -> Action Speed,
  split by doc-given per-type rates: `+0.5%` Move speed/point
  (`Player.get_move_speed_multiplier()`), `+1%` Attack/Cast speed/point
  (`Player.get_action_speed_multiplier()`, divides
  `PlayerMeleeAttack`'s windup/strike/recovery, `PlayerRangedAttack`'s
  fire cooldown, and Ability cooldowns - faster gear-tuned characters
  attack more often, not just deal more damage per hit). Deferred,
  flagged: Vitality's Resilience/DoT mitigation, Instinct's Stamina pool
  + dodge-roll/Active-Blocking, Intellect's Debuff effectiveness - none
  have a supporting system built (no DoT/status-effect system, no
  Stamina mechanic, no debuff-magnitude system), so there's nothing yet
  for that part of the stat to modify.
- **Critical Strike System** (`DamageCalculator.get_crit_chance()`/
  `get_crit_damage_multiplier()`/`apply_crit()`/`get_expected_damage()`),
  doc-exact: base crit chance fixed per weapon/spell type (2%-8% per the
  doc's own table; `Constants.WEAPON_BASE_CRIT_CHANCE` keyed by
  `weapon_type` string, transcribed for the 2 weapon types this project
  actually has - Greatsword 4%, Service Pistol 6%, both confirmed exact
  matches to the doc), multiplied by Instinct (+3%/point); 150% base
  crit damage, multiplied by Intellect (+1%/point). `Weapon`/`Ability`
  each gained `roll_damage()` (an actual random crit roll, used by real
  attacks/casts - each `PlayerAbilityCast` AoE target rolls
  independently, not one shared roll for the whole nova) alongside the
  existing `predict_damage()` (now an expected-value blend via
  `get_expected_damage()`, so the stat card shows one stable number
  instead of jittering between two on every hover). `EventBus.
  damage_dealt` gained an `is_critical` parameter; `DebugOverlay` tags
  crits `[CRIT]` in its combat log. Ability crit chance is thematic
  guesswork (abilities don't carry the doc's "spell type" classification
  since all 4 still execute as a generic nova - flagged, pre-existing
  gap).
- **Tiered rolled affixes** (`ItemRoller.gd`): 5 tiers per affix, Tier 1
  best, each tier's range ~80% of the tier above - loosely modeled on
  the doc's own mod-tier tables' shape (e.g. Section 16's Flat Armor Mod
  Tiers has 11 real tiers with a comparable step-down), though this
  project uses one consistent tier count for every affix rather than
  transcribing each mod's real doc table. Which tier a roll can reach is
  gated by a new `power_level` parameter (the active Map's `tier` in
  real gameplay, player level as a Hub-only fallback for GearShop stock)
  - entirely invented gating, the doc defines tier ranges but never what
  unlocks access to them. Also fixed rarity -> affix count to match
  Section 18's real table exactly (was `1/2/3` fixed; now Common always
  `0`, Uncommon `0-2`, Rare `0-6`, matching the doc's own "Rarity
  determined by base quality, not affix count" - a Rare item genuinely
  can roll with few or no affixes now).
- **Loot/equipment persistence extended to full item data.**
  `data/items/item_serializer.gd` (`to_dict()`/`from_dict()`, branches
  on a stored `"class"` tag since GDScript static funcs aren't
  polymorphic) already existed from last session for `owned_loot`;
  `EquipmentComponent.get_all_equipped_paths()` (String-only) became
  `get_all_equipped_refs()` (String path OR Dictionary per slot) so
  equipping a *rolled* item with real stat affixes actually keeps
  contributing its stat bonus across scene transitions and saves, not
  just showing up in inventory.
- **Crouch & Slide** (user-requested, no doc-sourced design for either):
  hold Ctrl to crouch - `CollisionShape3D`'s `CapsuleShape3D.height`
  smoothly interpolates down (`move_toward`, anchored at the feet so it
  shrinks from the top, not centered - otherwise crouching would sink
  the player into the floor), camera lowers to match, move speed drops.
  Tap Ctrl while sprinting and moving to slide instead - launches along
  the current heading at `SLIDE_SPEED` (or current sprint speed if
  faster), decelerating to crouch speed over `SLIDE_DURATION`; jumping
  or leaving the floor cancels it immediately; ends into a crouch if
  Ctrl is still held, otherwise stands back up. No headroom/ceiling
  check on standing up - every generated room is a simple open box,
  nothing low enough to clip into yet, flagged for whenever that
  changes.
- **Player jump fix**: `Player.jump_velocity` bumped `4.5 -> 7.0` -
  the actual root cause of "a certain room type stops us from entering"
  (the Vault): its jump gap (3m) + raised platform (1.2m) needs the
  jump arc to have risen 1.2m by the time the 3m gap is crossed, not
  just enough hangtime×speed to cover the horizontal distance -
  math showed 4.5 fell meaningfully short even at full sprint. Matches
  the value `Enemy.jump_velocity` was already independently tuned to
  last session for the identical reason - confirmed via a real-scene
  headless test (driving actual `sprint`/`move_forward`/`jump` Input
  actions, not teleporting) that both walking and sprinting now clear it
  with real margin, across 6 consecutive random Vault placements.
- Verified via two real-scene-load test runners (16 + 1 checks, all
  passing): gear-derived Vitality/Intellect/Instinct bonuses apply and
  revert correctly on equip/unequip, the Crit System's observed crit
  rate and average rolled damage both match their theoretical values
  within statistical tolerance over hundreds of trials, rarity/affix-
  count/tier-gating all match their intended tables, crouch shrinks the
  collision capsule, sprint+crouch+moving triggers a slide that
  decelerates and ends correctly, and the player jump clears the Vault.

## 2026-08-29 — Loot Persistence, GearShop Restock, Gold Drops, Stat Allocation

User picked four items off a backlog offered at end of the previous
session, in order: fix rolled-loot/equipment persistence, GearShop
restock, gold as a real drop instead of an instant grant, and stat
allocation.

- **Rolled-item/equipment persistence fixed.** New
  `data/items/item_serializer.gd` (`ItemSerializer.to_dict()`/
  `from_dict()`) serializes an Item's full data (base fields +
  Weapon/Armor/Shield-specific fields + affixes), branching on a stored
  `"class"` tag since GDScript static funcs aren't polymorphic.
  `EquipmentComponent.get_all_equipped_paths()` (String-only) became
  `get_all_equipped_refs()` (`Array` of String *or* Dictionary per
  slot - a path for hand-authored items, a full `ItemSerializer` dict
  for anything with an empty `resource_path`, i.e. rolled loot).
  `GameState.equipment_paths` renamed `equipment_refs` to match;
  `Player._apply_saved_loadout()` now branches per entry instead of
  assuming everything is a loadable path.
  `GameState.owned_loot`/the equipped-rolled-item case are now both
  covered by `SaveManager` (previously `owned_loot` wasn't saved to disk
  at all, and an equipped rolled item silently reverted to empty on the
  very next Hub<->Map scene transition, not just an app restart, since
  `Player._apply_saved_loadout()` runs on every scene load). Verified
  via a real-scene-load test: equipping a rolled item produces a
  Dictionary ref, `owned_loot` and the equipped ref both survive an
  actual `SaveManager.save_game()`/`load_game()` round trip, and calling
  `_apply_saved_loadout()` again correctly reconstructs the rolled item
  from scratch.
- **GearShop restock**: `ShopScreen.open_with()` gained an optional
  `action` parameter (a single button above the item list, distinct from
  per-item "Buy" - GearShop's "Reroll Stock", invented `15` Gold).
  SpellTestShop doesn't pass one (nothing to reroll there). Verified the
  button deducts Gold and the stock array is actually different
  afterward, not just re-displayed.
- **Gold drops as visible pickups**: new `entities/pickups/gold_pickup/`
  (`GoldPickup.gd`, same auto-pickup-on-touch/bob-and-spin convention as
  `LootPickup.gd`, placeholder spinning coin mesh). `Enemy._drop_gold()`
  now spawns one instead of `GameState.gold += gold_reward` running
  instantly and invisibly on death. Verified Gold is genuinely 0 right
  after a kill and only changes once the pickup is actually touched.
- **Stat allocation**: `StatSheet.get_stat()` no longer auto-adds
  `(level-1) * STAT_GROWTH_PER_LEVEL` to every stat - leveling now
  grants `unspent_points` (`STAT_POINTS_PER_LEVEL`, invented `3`/level)
  instead, spent via the new `StatSheet.allocate_point(stat)`
  (`POINT_VALUE`, invented `+4`/point) on whichever of the 6 stats the
  player picks. `CharacterScreen.gd` shows an "Unspent Stat Points: N"
  label and a "+" button next to each of the 6 stat lines whenever
  `unspent_points > 0`, refreshing in place on click. Needed its own
  persistence path since `StatSheet` had none before this: `to_dict()`/
  `apply_dict()` + `GameState.saved_stat_sheet_data` (same "GameState
  holds raw data, Player applies it at `_ready()`" pattern equipment/
  ability loadout already use), and `GameState.reset_to_defaults()`
  explicitly resets `player_baseline.tres`'s mutated fields back to
  their authored defaults on New Game (same shared-cached-Resource
  gotcha `Ability.rank` already needed this treatment for). Verified
  leveling grants points, `allocate_point()` raises only the targeted
  stat by exactly `POINT_VALUE` and leaves the others untouched, the
  Character Screen shows the button, and the full stat sheet (allocated
  values + level + unspent points) round-trips through an actual
  save/load.
- All four verified together via one real-scene-load test runner (see
  `reference_godot_headless_verification` in project memory for why
  that method over `--script` mode) - 12 checks, all passing.

## 2026-08-29 — Map Screen, Skill Tomes, Gold, Shops

User asked for four things together: a Map screen (`M`), removing the
free starting spells in favor of lootable Skill Tomes, a Hub gear shop,
and a free "every spell" shop for testing.

- **Map screen** (`ui/map_screen/`, hotkey `M`/`open_map`): `MapView.gd`
  (a `Control` with its own `_draw()`) renders `GeneratedMap.graph`
  directly as a room grid with connection lines, colored by role
  (start/vault/normal) with the player's current room outlined -
  `MapScreen.gd` just owns open/close/hotkey state and resolves
  `get_tree().current_scene` to a `GeneratedMap` each time it opens.
  Shows "No map data" in the Hub/TestArena (static hand-built scenes,
  no graph) instead of erroring. Dispatched from `PauseMenu.gd`'s
  existing central hotkey handler, same as P/B/N/C.
- **Abilities are no longer free at game start.** Per Patch v3.1's Skill
  System replacement ("skills come exclusively from loot-dropped Skill
  Tomes... not an allocatable node web"),
  `GameState.DEFAULT_ABILITY_LOADOUT_PATHS` is now 4 empty strings
  instead of the old hardcoded Cold kit, and `AbilitiesScreen.gd`'s
  "owned" list is filtered to `GameState.owned_ability_ids` instead of
  showing every `.tres` under `data/abilities/instances/` as a free
  "owns one of each" stand-in. New `data/abilities/skill_tome.gd`
  (`SkillTome extends Item`) + `data/abilities/tome_roller.gd`
  (`TomeRoller.roll_for_unowned()`, synthesizes a Tome referencing a
  random ability the player doesn't already own - no pre-authored Tome
  `.tres` files needed). `Enemy._maybe_drop_loot()` gained an
  independent, flat invented `8%` Tome-drop check (separate from the
  existing gear-drop roll) before the existing gear-drop roll;
  `LootPickup.gd` branches on `item is SkillTome` to unlock the ability
  into `GameState.owned_ability_ids` instead of adding to
  `GameState.owned_loot`. **Does not implement the doc's literal
  "socketed into weapon slots" mechanic** - there's no functioning
  socket system anywhere in this project - just the acquisition half,
  flagged in the README.
- **Gold**: new invented currency (`GameState.gold`), no doc-sourced
  economy exists anywhere in this project (Ability upgrading/Map
  affixes were already flagged as free/uncosted before this).
  `Enemy.gold_reward` (per-archetype, same relative-toughness scaling as
  `xp_reward`) grants it on death. Persisted by `SaveManager` (a plain
  int, no path-serialization problem like rolled Items have). Shown on
  `PlayerHUD` via a small polled label (no natural `*_changed` signal
  source, same tradeoff `AbilityBar`'s cooldown readout already makes).
- **GearShop** (`entities/interactables/gear_shop/`) and **SpellTestShop**
  (`entities/interactables/spell_test_shop/`): two new Hub interactables,
  same walk-up-and-`E` proximity pattern as the Map Device. GearShop
  rolls 6 `ItemRoller` items once per Hub visit, priced by rarity
  (invented `COST_BY_RARITY`), bought items removed from that visit's
  stock (no restock mechanic yet). SpellTestShop lists every ability for
  free - an explicit debug/testing tool per direct user request, not
  designed game content, bypassing the Tome-drop acquisition path
  entirely. Both share one new generic `ui/shop/ShopScreen.gd`
  (`open_with(title, entries)`, each entry a label/cost/color/callback +
  optional Item/Ability for the `ItemSlotButton` hover tooltip) instead
  of each building its own list UI.
  - **Bug found and fixed**: both shop interactables cached their
    `ShopScreen` reference via a `get_first_node_in_group()` lookup in
    their own `_ready()` - but they're declared *before* `ShopScreen` in
    `Hub.tscn`, and Godot readies siblings in declaration order, so the
    lookup always found nothing (same bug class as this project's
    `@onready` parent/child timing issues, just between siblings this
    time - see `feedback_godot_onready_timing` in project memory). Fixed
    by resolving it lazily on first actual use instead of caching a
    possibly-stale `_ready()`-time reference.
- **Testing note**: the `--script`-mode SceneTree headless harness this
  project normally uses for quick tests showed much worse autoload
  compile-ordering noise than usual this session (nearly the whole
  project's scripts failing to compile on the first pass, not just the
  documented benign one-or-two-line quirk) once the test script declared
  many new custom-class-typed variables (`GearShop`, `ShopScreen`, etc.)
  - static type annotations force GDScript to eagerly compile the
    referenced class, which transitively touches `GameState`/`EventBus`
    much earlier and more broadly than a `load()` call alone does.
    Switched to the more reliable method this project's own reference
    memory already recommends for anything beyond a trivial check: a
    real scene (`[gd_scene]` instancing the actual Hub/GeneratedMap with
    a small test-runner script as a child) loaded via
    `--path . res://test_scene.tscn`, not `--script`. This also caught a
    real, unrelated finding: a stale `user://savegame.json` on this dev
    machine (leftover from earlier test sessions, matching XP/level
    values from that testing) was loading 4 old default abilities at
    boot, which looked like a bug in the "zero starting abilities"
    change until checked against `MainMenu.gd`'s actual New-Game reset
    flow - the save file was cleared for a clean test, not a game bug.
- Verified via the real-scene-load test runner: zero abilities equipped
  at a fresh boot, a Tome drop + pickup correctly unlocks exactly one
  ability (and only that one shows in `AbilitiesScreen`), a GearShop
  purchase deducts the right Gold and adds the item to `owned_loot`,
  SpellTestShop grants every ability for free without touching Gold, and
  MapScreen correctly distinguishes "real graph data" (`GeneratedMap`,
  resolved player cell) from "no data" (Hub).

## 2026-08-29 — Item/Loot Generation

Third piece of the user's combined ask this session ("item generation
for loot and maps"). Map-item rolling already existed (`MapRoller.gd`,
an earlier session); this closes the actual gear-loot half.

- **`data/items/item_roller.gd`** (new, mirrors `MapRoller.gd`'s
  shape): `ItemRoller.roll(loot_rarity_multiplier)` duplicates a random
  existing hand-authored base item (weapon/armor/shield/accessory) and
  re-rolls only its rarity + a fresh affix list, rather than building a
  fully procedural item-shape system — Item.gd's own header already
  flagged full procedural rolling as deferred design before this pass,
  and every hand-authored item's affixes were already descriptive-only
  (no gear-affix aggregation into `StatSheet` exists anywhere in this
  project), so rolled ones being the same isn't a new gap. Rarity odds
  shift with `loot_rarity_multiplier` — this finally makes that MapItem
  field do something; it (and `loot_quantity_multiplier`) were
  previously tracked on rolled Maps but completely inert.
- **`entities/pickups/loot_pickup/`** (new): a floating/bobbing
  placeholder sphere colored by rarity, auto-picked-up on touch (a
  judgment call — fits how often gear drops during combat better than a
  keypress/prompt flow like the Map Device's, but is a different UX
  pattern than that). `Enemy.gd` gained `xp_reward`'s loot counterpart:
  a `_maybe_drop_loot()` call in `_on_died()`, invented 35% base chance
  scaled by `loot_quantity_multiplier`, spawning one `LootPickup` at the
  death position when it hits.
- **`GameState.owned_loot: Array[Item]`**: session-only pool of picked-up
  rolled items. `InventoryScreen` now rebuilds its grid every time it
  opens (previously built once at `_ready()`) so newly picked-up loot
  actually shows up, combined with the existing directory-scanned
  hand-authored "owns one of each" stand-in items — same click-to-equip
  flow either way, `EquipmentComponent.equip()` doesn't care where an
  Item came from.
  - **Flagged, not fixed**: rolled loot doesn't survive a Hub<->Map
    scene transition or save/reload once equipped. `Resource.duplicate()`
    (what `ItemRoller.roll()` uses to avoid mutating the shared cached
    base) produces a Resource with no `resource_path`, and
    `SaveManager`'s entire equipment-persistence mechanism
    (`GameState.equipment_paths`) only knows how to round-trip items by
    path — an equipped rolled item silently reverts to empty on the next
    transition, same as any item with an empty path would. Fixing this
    for real needs `SaveManager` to serialize full item data, not just a
    path - a bigger persistence-format change than this pass's scope.
  - `DebugOverlay` now also logs loot drops (item name + rarity) and
    level-ups, alongside its existing damage/chain/ability log lines.
- Verified with a headless test: 200 rolls all produced valid
  items (non-empty id/name, no `resource_path`, well-formed affixes)
  with a real rarity spread; a higher `loot_rarity_multiplier`
  measurably skewed the average rolled rarity upward over 150 rolls
  each; killing enough enemies reliably spawned at least one
  `LootPickup`; walking into one added it to `GameState.owned_loot` and
  freed the pickup; `InventoryScreen`'s grid, once (re)opened, actually
  contained a button for the picked-up item.

## 2026-08-29 — XP, Leveling, Stat Growth

User asked to "start working on the RPG part of this more" — experience,
leveling, and stat gain, alongside gap-jumping and loot generation.

- **`entities/components/ExperienceComponent.gd`** (new, attached to
  `Player.tscn`): `level`/`xp` fields, `add_xp()` loops (not a single
  `if`) so one large gain can cross multiple level thresholds in a
  single call, `leveled_up`/`xp_changed` signals. XP curve
  (`XP_BASE=100`, 25% growth per level) is invented — no leveling system
  is doc-sourced anywhere in the referenced sections.
- **No stat-allocation UI was built.** "Gain stats" is implemented as
  automatic flat growth to every `StatSheet` stat per level
  (`StatSheet.level` + `STAT_GROWTH_PER_LEVEL`, baked into
  `get_stat()`) rather than spendable points — the simplest
  interpretation that fits the ask without inventing a whole allocation
  screen in the same pass. A real allocation UI is natural follow-up
  work, not a scope gap being hidden.
- **`Enemy.gd` gained `xp_reward`** (invented, loosely scaled by
  archetype toughness: `HeavyHitter` 25, `MobileBruiser` 18,
  `GlassCannon` 12), granted to the player on `_on_died()`.
- **Cross-scene persistence**: same problem equipment/ability loadout
  already solved — `Player` is a fresh instance every Hub<->Map scene
  load, so `GameState.player_level`/`player_xp` mirror the live
  `ExperienceComponent` (written on every XP change, read back at
  `Player._apply_saved_experience()`), and `SaveManager` now persists
  both across app restarts too.
- **UI**: `PlayerHUD` gained a 4th bar ("Lv N - current/needed XP",
  reusing the existing bar-builder helper). `CharacterScreen`'s Misc
  column now shows Level and XP.
- Verified with a headless test: a single `HeavyHitter` kill grants
  exactly its `xp_reward`, `GameState` correctly mirrors the live
  component, enough kills to cross 100 XP actually leveled the player
  up, `STRENGTH` (and every other stat) measurably increased afterward
  via `stat_sheet.get_stat()`, and `stat_sheet.level` stayed in sync
  with `experience.level`.
  - Minor harness-only hiccup while writing this test, not a game bug:
    a `preload()` for an Enemy-derived scene resolves at *compile time*,
    which in this headless `--script`-mode runner happens before
    autoloads (`GameState`/`EventBus`) are registered — cascaded into
    `Enemy.gd` itself failing to compile. Switching to a runtime
    `load()` inside the test function fixed it; a real scene-file load
    (`--path . res://Scene.tscn`, how the actual game boots) was
    unaffected the whole time. See
    `reference_godot_headless_verification` in project memory.

## 2026-08-29 — Doorway Floor Gaps, Enemy Gap-Jumping

User reported "enemies falling to their death more than dying to me."
Two separate bugs turned out to be involved, plus a design gap in the
jump-arc math discovered while verifying the fix.

- **Bug found: every doorway in every generated Map had a missing floor
  segment, not just the Vault's intentional jump gap.** `ROOM_FOOTPRINT`
  (13m) is smaller than `CELL_SIZE` (16m, the spacing between adjacent
  rooms) — walls correctly opened a doorway-width gap, but nothing was
  ever built to bridge the resulting 3m floor gap between two connected
  rooms' footprints. This is almost certainly the primary cause of the
  report: chasing through *any* doorway dropped an enemy (or the player)
  into an unfloored void with no safety net, on every single connection
  in every generated layout. Fixed with a new
  `GeneratedMap._build_doorway_bridges()` that builds one floor bridge
  per connection, sized to exactly close the gap (each connection
  processed once via a canonical pair key, not twice from both rooms'
  side). Verified with a dedicated raycast-based test sampling 5 points
  along the doorway path for all 74 connections across 10 random
  layouts — all confirmed solid floor after the fix (none were, before
  it).
- **Enemy gap-jump behavior**: `Enemy.gd` had no awareness of gaps at
  all before this — chasing an enemy across the Vault's intentional
  jump gap just walked it straight off the edge. New
  `_check_gap_jump()` probes ahead with a raycast; if the floor ahead is
  missing, it ray-marches forward to measure the actual gap width *and*
  the landing floor's height (not hardcoded — stays correct if gap
  sizes or platform heights ever change), then solves the real
  projectile-motion question: given this archetype's `move_speed` and
  `jump_velocity`, does the arc's height at the moment it reaches the
  far edge clear the landing height, with margin? If yes, it jumps
  (`velocity.y = jump_velocity`); if not, it stops at the edge instead
  of walking off it. `jump_velocity` (7.0, up from an initial guess of
  5.5) is invented, tuned specifically against the Vault's 3m gap + 1.2m
  platform rise via testing (see below) — HeavyHitter (`move_speed`
  1.8) still correctly can't clear it even at this value, since its
  bottleneck is horizontal speed, not airtime.
  - **Bug found while first testing this: mid-air kiting reversal.**
    `_update_chase()` recalculated horizontal velocity every physics
    frame unconditionally, including mid-jump — so a kiting enemy
    (`retreat_distance > 0`, i.e. `GlassCannon`) sailing across a gap
    would have its distance-to-player shrink mid-flight, cross into
    retreat range, and get its horizontal velocity reversed *while
    airborne*, steering it back over the open gap instead of landing.
    Fixed with a `_gap_jumping` flag that suppresses chase/retreat
    velocity recalculation until the enemy is back on the floor.
  - **Design gap found via testing, not a bug in the fix above: the
    original jump check only verified horizontal clear distance,
    ignoring that the Vault's platform sits 1.2m higher than the main
    floor.** Enemies fast enough to cross the gap horizontally were
    still below 1.2m of arc height by the time they reached the
    platform's edge, so they slammed into its vertical face mid-flight
    and got knocked back instead of landing — repeating the same failed
    attempt indefinitely. Rewrote the check to solve for arc height at
    the landing point's actual horizontal distance and compare against
    the *measured* rise (works for a drop, a rise, or level ground, not
    just this one gap), and raised `jump_velocity` so the "Fast"
    melee archetype (`MobileBruiser`) can actually clear it — a ranged
    kiter (`GlassCannon`) never needs to, since it fights from range
    and correctly just holds at its own `stop_distance` short of the
    edge instead.
  - Verified with a dedicated headless test across 8+ random Vault
    placements: `HeavyHitter` always correctly blocked at the edge,
    `MobileBruiser` always correctly clears the gap and lands safely,
    `GlassCannon` always correctly holds at range without needing to
    cross — none of the three ever fall through the world. Getting a
    trustworthy version of this test took several iterations: an
    initial version compared a world coordinate against a room-local
    offset without adding the room's origin; a version placing all
    three enemies on the same X line let the one that stops earliest
    (`GlassCannon`) physically block the others approaching from
    behind, which looked exactly like a failed jump but was really
    enemies colliding with each other (fixed by giving each its own
    spawn lane); and the map's own auto-spawned enemies (every
    non-start room gets some, the Vault gets extra) could stand in a
    controlled test enemy's path too (fixed by clearing them before
    placing the controlled ones).

## 2026-08-29 — Procedural Map Generation

User asked for "properly generated maps that feel different, with walls,
jumps, interesting things that pop up," followed by asset import as a
separate next phase.

- **`systems/level_generation/MapGraph.gd`**: pure-data room-and-
  connection graph, no `Node3D`/geometry at all — deliberately separated
  from the geometry builder so the generation *algorithm* can be tested
  in complete isolation, and so a later asset-import pass only has to
  change how rooms are rendered, never how they're laid out. Randomized
  Prim's-style spanning-tree growth from a start cell on a 5x5 grid
  (`ROOM_COUNT_MIN`/`MAX` 7-10) — guarantees every room is reachable
  since it *is* a spanning tree. The room with the greatest graph
  distance from start becomes the Vault (denser enemies + a jump
  platform). Verified with a 200-trial stress test: room count in range,
  full BFS reachability, every connection symmetric and to an orthogonal
  grid neighbor only, vault always distinct from start.
- **`levels/generated_map/GeneratedMap.gd`**: turns the graph into actual
  geometry — `BoxMesh`/`PlaneMesh` placeholder primitives (no real art
  yet), real `StaticBody3D` collision on every wall/floor. Each room
  boundary is either a solid wall or has a centered doorway gap where a
  connection exists. The Vault room's floor splits into a main section
  (y=0) and an elevated platform (y=1.2), separated by a jump gap, with a
  full-footprint safety floor a shallow 0.5m below the whole room so a
  missed jump is a small stumble, not a fall through the world — a
  deliberate safety margin given none of this can be visually playtested
  here. `GameState.MAP_SCENE` now points here instead of
  `TestArena.tscn`, which stays in the repo as a static hand-built
  sandbox for direct editor testing.
- **Bug found: `is_connected(a, b)` collided with `RefCounted`/`Object`'s
  built-in `is_connected(signal, callable)`**, which Godot rejects as an
  incompatible override — a hard compile error caught immediately by the
  first headless test run. Renamed to `has_connection()`.
- **Bug found and fixed before it ever shipped: UI would have found a
  null Player on every generated map.** `GeneratedMap`'s root script
  spawns `Player` from its own `_ready()`, but Godot readies children
  *before* parents — so if the UI suite (`AbilityBar`, `PlayerHUD`, etc.)
  were static `.tscn` children like `Hub.tscn`/`TestArena.tscn` use,
  every one of them would run its own one-time
  `get_tree().get_first_node_in_group("player")` lookup *before* the
  parent's `_ready()` ever got to spawn the Player — since the Player's
  spawn position depends on the generated layout and can't be known
  until generation runs. Caught by reasoning about the ordering before
  ever testing it (same bug class as three earlier ones this project has
  hit), not by a failing test. Fixed by instantiating the entire UI suite
  in code instead of as static scene children, added via `add_child()`
  strictly *after* `_spawn_player()` — a node added to an already-live
  tree runs its `_ready()` synchronously as part of that `add_child()`
  call, so by the time each UI script's lookup runs, the Player already
  exists and is already in the `"player"` group. Verified directly: a
  15-trial test confirmed `AbilityBar`/`PlayerHUD` both found a valid
  Player reference on every trial, across 15 different random layouts,
  plus a real physics shape-overlap query confirming the player spawn
  point never lands inside a wall's collision shape.

## 2026-08-29 — Documentation Cleanup

User asked for the README to be cleaned up and a dedicated patch-notes
file created to track changes going forward. `README.md` had grown to
over 1000 lines as a de facto changelog (every bug's root cause, every
judgment call's full reasoning, appended chronologically) — split into
this file (the history) and a rewritten `README.md` (~200 lines, current
state only: what's implemented, flagged gaps, controls, how to open the
project). Flagged-gap numbers were renumbered in the process — resolved
gaps were dropped rather than kept as strikethrough clutter.

## 2026-08-29 — Character Screen, Predicted Damage, Ability Range VFX

- **Character Screen** (user-requested): `ui/character_screen/`, opens
  via a new hotkey (`C`). Three columns, as asked — Offense (Strength/
  Arcane/Enigma, Predicted Melee/Ranged Damage), Defense (Vitality/
  Instinct, Max Health, Max Ward, Armor), Misc (Intellect, Max Mana,
  Move/Sprint Speed, Mastery bonuses/Supercharged stat if set). The
  screen's hint text says outright that only Strength/Arcane/Enigma
  actually drive anything (`Constants.DAMAGE_TYPE_MAIN_STAT`) —
  Vitality/Instinct/Intellect are shown (the user asked for "all of the
  player's stats") but aren't wired to any formula anywhere in the
  project; hiding them would've just been a different kind of dishonesty
  than showing them without the caveat. Confirmed by grepping the whole
  project for every use of `Constants.Stat.VITALITY`/`INSTINCT`/
  `INTELLECT` before building this — only `StatSheet.get_stat()` itself
  references them.
- **`Weapon.gd` gained `predict_damage(motion_value, stat_sheet)`**,
  mirroring `Ability.predict_damage()`. `PlayerMeleeAttack._deal_damage()`/
  `PlayerRangedAttack._fire()` were refactored to call it instead of each
  inlining the same `DamageCalculator` wiring — verified end-to-end with
  a headless test that actual melee damage dealt matches the predicted
  number exactly (`54.60` both ways).
- **Per-spell range VFX + predicted damage for abilities**: abilities
  previously all shared one `PlayerAbilityCast.nova_radius` constant —
  replaced with a `radius` field on `Ability.gd` itself (Frost Armor
  melee-short at `3m`, Comet `4m`, Ice Pulse `5m`, Winter's Eye wide at
  `7m` — invented, loosely sized off flavor text). New
  `entities/effects/ability_range_effect/AbilityRangeEffect.gd`: a flat
  `TorusMesh` ring, colored by damage type, that expands from the caster
  out to the ability's actual radius and fades on cast — procedural
  `Tween`, same approach as `PlayerMeleeAttack`'s swing. `Ability.gd`
  gained `predict_damage(stat_sheet)` — the exact `DamageCalculator` call
  `PlayerAbilityCast._cast()` uses, centralized so the "Predicted Damage"
  line on the stat card can't drift from what casting actually deals.
  Verified with a headless test that cast Ice Pulse and confirmed actual
  damage matched the prediction exactly.
- **Bug found: every enemy's actual toughness had been wrong since
  `HealthComponent` was written.** Surfaced by the diagnostic test
  written to confirm predicted-vs-actual damage matched — it printed
  `current_health` for all three archetypes and they were all `100.0`,
  which shouldn't be possible given `HeavyHitter`/`MobileBruiser`/
  `GlassCannon` set `220`/`180`/`60`. Root cause: `HealthComponent` is a
  **child** of `Enemy`, and Godot readies children before parents — the
  archetype subclasses set `health.max_health` via GDScript in their own
  `_ready()`, which runs *after* `HealthComponent`'s own `_ready()`
  (`current_health = max_health`) already fired, so `current_health` was
  always capturing the class default (`100.0`), never the archetype's
  real value. `HeavyHitter`/`MobileBruiser` (max above 100) had been
  dying far too easily; `GlassCannon` (max 60, below 100) had been
  tankier than intended. `Player` was unaffected — `Player.tscn` sets
  `max_health` as a static node property, applied before any `_ready()`
  runs, not via code. Fixed the same way as the earlier `EnemyMeleeAttack`
  parent-`@onready` bug: deferred via `call_deferred` so it runs after
  every `_ready()` that frame (including the archetype override) has
  finished. Verified with a headless test that all three archetypes now
  report their correct distinct `current_health` on spawn.

## 2026-08-29 — Save/Load, Player HUD

- **Save/Load** (user-requested): `autoloads/SaveManager.gd`, a single
  JSON file at `user://savegame.json`. Building this surfaced that
  `GameState` needed to become the actual live source of truth for the
  current loadout, not just a save-file mirror — `Player` is a fresh
  instance every Hub<->Map scene reload, and nothing was carrying
  equipment/ability state across that transition before now (silently
  resetting to the hardcoded starting kit every time, unnoticed until
  this work). `GameState.equipment_paths`/`ability_loadout_paths`/
  `ability_ranks` fix both problems at once: written by
  `InventoryScreen`/`AbilitiesScreen` after every equip/unequip/upgrade
  (`GameState.sync_equipment()`/`sync_ability_loadout()`), read by
  `Player._apply_saved_loadout()` at `_ready()`.
  - Save triggers: not a periodic timer — `SaveManager.save_game()` is
    called at every `change_scene_to_file()` away from gameplay and every
    quit (`PauseMenu`, `DeathScreen`, `MainMenu`, `MapDevice`), guarded
    internally as a no-op until `GameState.game_started`.
  - Continue vs. New Game now actually differ: `SaveManager.load_game()`
    runs at boot (before `MainMenu` ever shows) and populates `GameState`
    directly, so Continue is gated on `SaveManager.has_save()`. New Game
    calls `GameState.reset_to_defaults()` and deletes the save file.
  - **Bug found and fixed while wiring this up**: `Player.tscn` used to
    set `primary_weapon`/`sidearm_weapon` as raw static properties,
    silently bypassing `EquipmentComponent.equip()`'s two-handed rule (a
    two-handed primary should clear the sidearm/offhand — Section 13).
    Routing the default loadout through the real `equip()` call (needed
    for save/load and cross-scene persistence to share one consistent
    path) correctly enforced that rule for the first time, and
    `crude_greatsword` (two-handed) + `worn_pistol` as a default Sidearm
    turned out to be a genuinely invalid combination that had been
    silently tolerated since the scaffold's first commit — caught
    immediately by a headless test run (`push_warning` on boot). Fixed by
    dropping `worn_pistol.tres` from `DEFAULT_EQUIPMENT_PATHS`, matching
    the precedent already set for `guardians_kite_shield.tres` ("would be
    a no-op with a 2H weapon"). `worn_pistol.tres` is still equippable
    via Inventory once the two-handed primary is unequipped.
  - Scope, deliberately limited: equipment, ability loadout + ranks, and
    settings only. Not saved: Fate Board layout, current Health/Ward/Mana
    or player position, `GameState.active_map`.
  - Verified with a headless test: saved a changed ability loadout +
    rank, reset `GameState` to simulate a fresh app launch, reloaded from
    disk, then spawned a **brand-new** `Player` instance (with the
    ability resource's cached `rank` also reset) and confirmed it
    correctly re-applied the saved rank.
- **Player HUD** (user-requested: "see health, mana, what weapon is
  equipped, show what it looks like when they swap"): `ui/player_hud/`.
  Health/Mana/Ward as colored fill bars (`WardComponent` gained a
  `ward_changed` signal to match Health/Mana's existing push-update
  pattern), plus a weapon indicator that flashes/scale-punches on swap
  (new `EventBus.weapon_swapped` signal) — reusing `ItemSlotButton` for
  the weapon icon, so hovering it shows the same stat card weapons show
  everywhere else.
  - Timing bug avoided, not just fixed: the HUD's *initial* bar values
    are read via `call_deferred()`, not inline in `_ready()` —
    `HealthComponent`'s own `current_health` assignment is itself
    deferred (see above), so reading it synchronously from a sibling
    node's `_ready()` would have caught it a frame too early and shown 0
    HP momentarily. Verified via headless test that the HUD shows full
    HP/MP immediately on spawn.

## 2026-08-29 — Rollable Map Items

- **Rollable Map items** (user-requested): `data/maps/map_item.gd`
  (`MapItem extends Item`) carries `tier`, `enemy_damage_multiplier`,
  `enemy_health_multiplier`, `loot_quantity_multiplier`,
  `loot_rarity_multiplier`, and an `affixes: Array[ItemAffix]` — reusing
  `ItemAffix.gd`'s existing shape. `data/maps/map_roller.gd` rolls one on
  demand (`MapRoller.roll(tier)`): picks `1 + tier/2` affixes (capped at
  the 4-entry pool), each scaled by `1.0 + tier * 0.1`. No map-item table
  exists anywhere in the referenced docs — both the affix pool and tier
  curve are invented.
  - Wired into the Map Device: interacting calls `MapRoller.roll(map_tier)`
    and stores the result in `GameState.active_map` before loading the
    Map. No selection/inspection step — roll and commit in one keypress.
  - `enemy_damage_multiplier`/`enemy_health_multiplier` are real, verified
    end-to-end with a `--script`-mode test: `Enemy.gd` applies the health
    multiplier via `call_deferred("_apply_map_modifiers")` (deferred
    because archetype subclasses set `health.max_health` *after* calling
    `super._ready()`). Confirmed with a fixed 2x-health/1.5x-damage roll
    that all three archetypes scaled exactly as expected.
  - `loot_quantity_multiplier`/`loot_rarity_multiplier` are tracked and
    shown on the item's stat card but currently inert — no loot-generation
    system exists anywhere in this project. The stat card says so
    explicitly.
  - `DebugOverlay` now prints the active Map's roll on load, and also
    logs ability casts/failed-cast reasons.

## 2026-08-29 — Ability Bar, Casting, and Equip/Upgrade Menu

- **`entities/components/ManaComponent.gd`**: a new resource pool
  (`Player.mana`) `Ability.resource_cost` draws from. No documented Mana
  design exists in the referenced doc sections — a slow passive regen
  (`5/s`) is an invented default.
- **`systems/abilities/AbilityLoadoutComponent.gd`**: 4 equip slots, same
  "owns one of each" stand-in as `EquipmentComponent`. Player equips all
  4 existing Cold abilities by default.
- **`systems/abilities/PlayerAbilityCast.gd`**: casts on `1`-`4`,
  checking/consuming Mana and cooldown. Execution is deliberately generic
  for every ability — consume cost, start cooldown, deal
  `DamageCalculator`-computed damage to every `Enemy` within a radius of
  the player (a self-centered nova), **not** each ability's actual
  described mechanic (Comet's targeted drop, Winter's Eye's traveling
  orb, Frost Armor's melee-retaliation trigger). First-pass simplification
  so the bar's cooldown/cost readouts and the equip/upgrade menu mean
  something end to end rather than being inert UI.
- **`Ability.gd` gained a `rank` field** (0-`MAX_RANK` 5, `+10%` Motion
  Value / `-4%` cooldown per rank) — no upgrade/leveling system exists in
  the referenced docs, so the whole mechanic is invented. Rank lives on
  the shared loaded `.tres`, so upgrading persists for the running
  session.
- **`ui/ability_bar/AbilityBar.gd`**: always-on HUD, 4 slots built in
  code. Icon colored by damage type, a top-down cooldown-wipe overlay,
  remaining-cooldown seconds, and the Mana cost per slot, refreshing live
  via `AbilityLoadoutComponent.loadout_changed`.
- **`ui/abilities/AbilitiesScreen.gd`**: opens via hotkey `N`, no
  `PauseMenu` button. List-based — each owned ability needs an Upgrade
  button and rank readout, which doesn't fit a plain icon grid. Click an
  owned ability to equip it into the first open slot
  (`equip_first_open()`, mirrors `EquipmentComponent._equip_ring()`'s
  fallback pattern).
- **`ItemCard`/`ItemSlotButton` extended to a third type** —
  `display_ability()` alongside `display_item()`/`display_slate()`, so
  hovering an ability anywhere shows the same rich stat card items/Slates
  get.

## 2026-08-29 — Main Menu, Hub, and the Endgame Loop

User asked for a "proper level design" pass: endgame-first structure, no
campaign yet.

- **`ui/main_menu/MainMenu.tscn`** is now `project.godot`'s
  `run/main_scene`, replacing direct-boot into `TestArena.tscn`. Continue
  Game / New Game / Settings / About / Quit Game.
  - Settings: mouse sensitivity, fullscreen toggle (real, immediately
    testable), master volume (wired to the engine's Master bus, though
    there's zero audio content anywhere in the project yet).
- **`levels/hub/Hub.tscn`**: a small non-combat room carrying its own
  `Player` and the same UI suite `TestArena.tscn` has (`DebugOverlay`,
  `FateBoardEditor`, `InventoryScreen`, `PauseMenu`). No `DeathScreen` —
  nothing in the Hub can damage the player.
- **`entities/interactables/map_device/MapDevice.gd`**: a PoE-style map
  device — stand in its `ProximityArea` and press `interact` (`E`) to
  load `GameState.MAP_SCENE`. Placeholder visual: an unshaded, emissive
  teal orb on a solid pedestal, with a `Label3D` prompt that only shows
  while in range. Only one map exists — `TestArena.tscn`, reused as-is
  via `GameState.MAP_SCENE` rather than renamed.
- **Leaving a map**: no auto-return on clearing enemies (no "map
  complete" detection) — leaving is manual, via a new "Return to Hub"
  button on `PauseMenu` (`show_return_to_hub` export, `false` in the
  Hub). `PauseMenu` also gained "Quit to Main Menu." `DeathScreen`'s
  "Restart" was renamed "Return to Hub" and now loads the Hub instead of
  reloading the same map in place. Both `PauseMenu` and `DeathScreen`
  clear `get_tree().paused` before calling `change_scene_to_file()` —
  that flag is SceneTree-level and otherwise carries over, freezing the
  next scene's `Player`/enemies on arrival.
- **`PauseMenu` trimmed + a Return-to-Hub hotkey (`T`)**: user
  feedback — Inventory/Fate Board buttons removed from the pause menu;
  hotkey-only now (`P`/`B`), same as they already partly were. `T`
  triggers "Return to Hub" directly from gameplay.

## 2026-08-29 — PoE-Style Stat Cards

- **PoE-style stat cards** for items and Slates, user-requested from a
  reference screenshot. `ui/item_card/ItemCard.gd` is a builder, not a
  fixed template — branches on `Weapon`/`Armor`/`Shield`/generic `Item`
  vs `Slate` to show the fields that actually exist on each, title+border
  colored by rarity (`Constants.ITEM_RARITY_COLOR` / new
  `Constants.SLATE_RARITY_COLOR` — the latter didn't exist before, since
  only `ItemRarity` had a doc-sourced color column). Every line pulled
  straight from existing data — no new mechanics invented.
  `ui/item_card/ItemSlotButton.gd` (a `Button` subclass) wires this in
  via Godot's own `_make_custom_tooltip()` hook.
- **Bug found: stat cards broke tooltips badly enough to jam the
  screen.** Hovering any item/Slate slot right after the stat-card
  feature landed left the Inventory/Fate Board screens stuck covering
  everything, even after closing them. Root cause: `ItemCard.gd` resolved
  its content container via `@onready var content: VBoxContainer =
  $Margin/Content`, but `ItemSlotButton._make_custom_tooltip()` calls
  `card.display_item()` immediately after `ITEM_CARD_SCENE.instantiate()`
  — **before** the card is ever added to a `SceneTree`. `@onready` vars
  only get assigned on `NOTIFICATION_READY` (tree-entry), so `content`
  was still `null`, and every tooltip attempt threw inside
  `_clear()`/`_add_title()` etc., which looks to be what left Godot's
  tooltip popup stuck in a broken state. Fixed by replacing the
  `@onready` var with an on-demand `_content() -> VBoxContainer: return
  $Margin/Content` lookup — `$NodePath` resolution works immediately
  after `instantiate()` regardless of tree membership.
- Separately, also fixed: a stale global class-name cache. `ItemCard.gd`/
  `ItemSlotButton.gd` were written directly to disk (outside the Godot
  editor), so `.godot/global_script_class_cache.cfg` hadn't been rebuilt
  to include them, cascading into `InventoryScreen`/`FateBoardEditor`/
  `PauseMenu` all failing to compile — those screens never ran `_ready()`
  (which sets `visible = false`), so they defaulted to visible on launch.
  Fixed by running Godot headlessly in editor mode to force a rescan.
  This is now a documented, repeatable verification technique (see
  `reference_godot_headless_verification` in project memory) — a real
  Godot binary on this machine can be run with
  `--headless --editor --path . --quit-after N` to rebuild the class
  cache, and `--headless --path . res://path/To/Scene.tscn --quit-after N`
  to catch load-time script errors before ever opening the editor.

## 2026-08-28/29 — Player Stats, Enemy AI, Death & Restart

- **Enemies chase the player**: `Enemy.gd` drives its own movement every
  physics frame (`chase_range`/`stop_distance`/`retreat_distance`, tuned
  per archetype) — `move_speed` was declared from the start but never
  used for movement until now. Decoupled from attack components: `Enemy`
  only handles translation, `EnemyMeleeAttack`/`EnemyRangedAttack`
  independently decide *when to attack*. No facing/rotation (capsule
  placeholder mesh is rotationally symmetric), no pathfinding.
- **`GlassCannon` rebuilt as a ranged kiting skirmisher**, replacing its
  melee attack from a session before — new
  `systems/combat/EnemyRangedAttack.gd` fires the same `Projectile.tscn`
  `PlayerRangedAttack` uses. A deliberate design call, not requested
  verbatim: "Fast + Lethal... dies quickly" reads at least as well as a
  kiting archer as a melee rusher, and keeps the three archetypes
  distinct by engagement style. Required generalizing `Projectile.gd`,
  which only ever damaged `Enemy` bodies before — it now branches on
  `source is Player` to decide whether to damage the first `Enemy` or the
  `Player` it touches, with enemy-sourced hits running through
  `ParryRiposteHandler.attempt_parry()` first. Had to spawn the
  projectile offset forward of the shooter — spawning at the enemy's own
  center would land inside the shooter's own collision shape and
  self-trigger `body_entered`.
- **Player death + restart**: `Player.gd` connects `HealthComponent.died`
  and forwards it to `EventBus.player_died`. `DeathScreen.tscn` listens,
  pauses the tree, shows the cursor, offers Restart or Quit.
- **Bug found: player melee/ranged damage was always exactly 0.**
  `DamageCalculator.calculate()`'s `scaled_stat_damage := stat_value *
  effective_scale` feeds directly into `final_damage` as a multiplied
  term, and `Player.stat_sheet` was always a blank `StatSheet.new()`
  (every stat defaults to `0.0`) — so `stat_value` was always `0`, making
  `final_damage` always `0` regardless of weapon, motion value, or
  scaling grade. True since `PlayerMeleeAttack`/`PlayerRangedAttack` were
  first wired up; invisible until stats were actually being populated.
  Fixed by giving `Player.tscn` a real default `stat_sheet`
  (`data/stats/instances/player_baseline.tres`, flat `10.0` across all
  six stats — an invented testing baseline).
- **Bug found: the real reason enemy melee attacks weren't landing.**
  `EnemyMeleeAttack` is a **child** node of `Enemy` in every archetype's
  `.tscn`, and Godot readies children before their parent. `_ready()` was
  reading `_enemy.attack_hitbox` — an `@onready var` declared on `Enemy`
  itself — but `Enemy`'s own `_ready()` (and its onready-var assignment)
  hadn't run yet at that point. `_hitbox` ended up silently `null` for
  the node's entire lifetime, on both the old `body_entered` version and
  a polling rewrite that came first (see below) — every `if _hitbox:`
  guard just quietly no-opped. Fixed by moving the hitbox lookup out of
  `_ready()` into `call_deferred("_setup_hitbox")`.
- **Also fixed (before the above, and insufficient on its own): enemy
  melee attacks relied on `Area3D.body_entered`**, which only fires on a
  *fresh* overlap transition. Idle's aggro check used the same
  `attack_range` (2.5) as the hitbox's own radius, so the player was
  essentially always already standing inside the static sphere by the
  time Strike flipped `monitoring` on — nothing left to "enter." Fixed by
  polling `get_overlapping_bodies()` every physics frame during Strike
  instead.
- **`GlassCannon` and `MobileBruiser` given real melee attacks** — both
  were harmless dummies until then (only `HeavyHitter` had one), tuned
  per their Trinity Rule description since the doc gives archetype
  behavior (Section 21) but no per-archetype numbers.

## 2026-08-28 — Inventory Grid + Paper-Doll Equipment UI

User supplied two reference screenshots: a plain uniform grid of square
slots, and a Diablo/PoE-style silhouette equipment layout.

- **`ui/inventory/InventoryScreen.gd`** reworked from a flat button list
  into a **slot-based grid inventory** + **paper-doll equipment diagram**.
  Left panel: a `GridContainer` (5 columns, padded to a minimum 35 cells).
  Right panel: `PrimaryWeapon`/`Offhand` as tall slots flanking a center
  column (Helmet -> Amulet -> Body Armour -> Belt -> Gloves/Boots), 4
  Rings split two-and-two on the flanking columns,
  `Sidearm`/`Conduit`/`Secondary` in a small row above the helmet (no
  natural doll position for a 3rd/4th weapon slot). Still placeholder-art
  — every slot is a colored square, not an icon. This is a **uniform
  grid**, not the Tetris-grid Satchel (Section 14) — confirmed with the
  user rather than silently guessed.

## Earlier — Initial 3D Scaffold and Core Combat Loop

- **Correction from v0.1**: the first pass of this scaffold was built
  top-down 2D. That was wrong — this is a first-person ARPG. Rebuilt:
  `Player` (`CharacterBody3D` + head/camera rig + mouse look), `Enemy`
  base and all three archetypes (capsule placeholder meshes, color-coded
  per archetype), `TestArena` (3D room). Unaffected by the rework:
  `Constants`, `EventBus`, `GameState`, `FateBoard`, `ChainCalculator`,
  Slate/Modifier/Ability/Weapon resources, `DamageCalculator`,
  Stance/Composure/ParryRiposte logic, `StatSheet`, `HealthComponent`,
  `WardComponent` — none of that cares about camera perspective.
- **First-person controller**: WASD relative to body facing, mouse look
  with clamped vertical range, jump, sprint.
- **Fate Board + placement UI**: `FateBoard.gd` (grid placement + Aether
  budget) and `ChainCalculator.gd` (flood-fill chain detection), with a
  real UI in `ui/fate_board_editor/` — a bounded 32x32 window into the
  "effectively unlimited" board Section 10 describes (a pannable/infinite
  canvas wasn't worth building to validate the math).
- **Slate + Ability data models**: `Slate.gd`/`SlateModifier.gd` with two
  hand-authored instances; `Ability.gd` with a hand-authored Cold kit
  (Ice Pulse, Comet, Winter's Eye, Frost Armor, Section 26).
- **Combat loop core**: `StanceComponent`, `ComposureComponent`,
  `ParryRiposteHandler`, `DamageCalculator` (full Section 11 formula).
- **`HeavyHitter`'s first enemy attack**: `EnemyMeleeAttack.gd` (Idle ->
  Telegraph -> Strike -> Recovery). Telegraph flashes the capsule to a
  warning color that eases back to normal — the color's *return* is the
  "hit is coming" cue.
- **Debug overlay + Pause menu**: numeric readout of Aether/chains/
  damage/parries/Stance/Composure; Esc pause with Resume/Inventory/Fate
  Board/Quit.
- **Items & Equipment data model**: `Item.gd`/`Armor.gd`/`Shield.gd`/
  `Weapon.gd` (refactored onto `Item`), `EquipmentComponent.gd`
  enforcing the two-handed rule. Original list-based Inventory UI.
- **Armor mitigation**: `EquipmentComponent.get_total_armor()` +
  `DamageCalculator.physical_mitigation()` (Section 16), applied only to
  Physical-category damage before Ward/Health.
- **Player melee attack + attack feel**: `PlayerMeleeAttack.gd` (Idle ->
  Windup -> Strike -> Recovery), real `Area3D` hitbox swept through the
  swing arc. Placeholder blade swings via procedural `Tween` (not a baked
  `AnimationPlayer` — more reliable to author without the visual editor),
  landed hits trigger camera shake + hitstop.
- **Shield visual + ranged weapons + weapon swapping**:
  `PlayerRangedAttack.gd` fires `Projectile.tscn`; `V` swaps between
  Primary and Sidearm.
- **`EnemyMeleeAttack` upgraded to a real `Area3D` hitbox**, a static
  sphere on the base `Enemy.tscn`.

### Bugs fixed
- `project.godot` had no `[autoload]` section — `Constants`/`EventBus`/
  `GameState` were referenced everywhere as globals but never registered
  as singletons, so the entire project failed to parse.
- `ComposureComponent.get_damage_multiplier()` applied its Break bonus to
  *all* incoming damage; Section 07 explicitly excludes spells.
- `DamageCalculator.calculate()`'s `base_scale := lerp(...)` inferred
  `Variant` (the builtin `lerp()` is polymorphic over
  float/Vector2/Vector3/Color), which Godot 4.7 hard-errors on for `:=`
  declarations. Fixed by explicitly typing `base_scale: float`.
- **Root cause of a long-standing weapon-not-visible bug**: `#` comment
  lines inside a `.tscn` `[node]` block are unreliable in this Godot
  version — one right after a `[node ...]` header silently drops the
  property on the very next line (`WeaponSocket`'s position was parsing
  as `(0,0,0)` the entire time, sitting exactly at the camera's own
  position), and one at the *end* of a block could even break the parse
  of subsequent node declarations entirely. Found by instantiating
  `Player.tscn` with temporary diagnostic prints and reading back actual
  runtime position values, since reasoning about the transform math alone
  couldn't catch a parser-level bug. Fix: `.tscn` `[node]` blocks in this
  project now carry no `#` comments at all (confirmed via a full-project
  grep — this was the only file with any).
