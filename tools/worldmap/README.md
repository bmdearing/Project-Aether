# World map generator

Concept topography for the world: plates, mountain building, river erosion, climate, the 23 nature
tilesets as regions, and story landmarks. It makes a picture, not game content.

## Run it

```powershell
.\tools\worldmap\worldmap.ps1                       # the seed in settings.toml, full size (~2 min)
.\tools\worldmap\worldmap.ps1 --seeds 1-8           # preview sheet of 8 seeds, half size (~2 min, in parallel)
.\tools\worldmap\worldmap.ps1 --seed 27             # one other seed, full size
.\tools\worldmap\worldmap.ps1 --set land=0.4 mountains=1.3 "landmarks.churn="
```

The script finds a Python with numpy: `$env:WORLDMAP_PYTHON`, then `python` on PATH, then Blender's bundled Python.

The usual loop: preview a sheet of seeds, pick a number off the sheet, set `seed` in `settings.toml`,
then run once at full size.

## Settings

Everything is in `settings.toml`, with comments for each setting. `--set key=value` overrides a
setting for one run, including nested ones such as `landmarks.crater=The Godfall`. Leave a landmark
blank to turn it off.

## Output

Each run gets its own dated folder in `out/`, so running again never replaces earlier results:

```
out/2026-12-10_120233_seeds_1-8_preview/   a preview sheet run
    sheet.png                              all seeds side by side, each stamped with its number
    seed_1/ ... seed_8/
out/2026-12-10_121510_seed_20/             a full-size run
    seed_20/
```

Every seed folder has:

- `world_labeled.svg`: the map with labels.
- `world_clean.png`: relief only.
- `report.json`: what the checks found.
- `settings_used.json`: the exact settings, so the map can be rebuilt.

The run prints its folder when it starts and again when it ends. `out/` is git-ignored, so delete old runs
whenever you like. Godot doesn't show this folder (it has a `.gdignore`), so browse it in Explorer.

## Checks

Every run checks for:

- broken terrain numbers (stops with an error);
- land far from the target;
- tilesets that found no room;
- landmarks that found no spot;
- labels that still overlap after automatic placement.

Notes are printed per seed. A note isn't a failure: for example, The Churn needs a second strait
away from the land bridge, and many layouts don't have one.

## Files

- `worldmap.py`: command line, settings, parallel runs, sheets and reports.
- `gen.py`: the generator for one seed.

## Planned: fantasy biomes

We'll be adding fantasy biome elements to the map alongside the natural ones. The first idea is an
**enchanted forest**, starting with the island in the middle of The Mirror Sea (the inland sea with
an island, in the northwest on seed 3). More fantasy biomes may follow in other suitable areas.
Nothing for this exists in the generator yet.

## Planned: your own region names

The names on the map are placeholders. Landmark names can already be changed in `settings.toml`;
the region names (continents, seas, areas) will be the user's own, chosen later.

## The Campaign world (game data)

The Campaign's walkable world (`levels/world/World.tscn`) is built from one run of this generator.
To rebuild it from a seed:

```powershell
.\tools\worldmap\worldmap.ps1 --seed 3 --size 2 --set export_fields=true
python tools\worldmap\export_game.py tools\worldmap\out\<that run>\seed_3
```

`export_fields` makes the run also write `fields.npz` (heights, biomes, rivers, lakes, snow).
`export_game.py` turns it into `data/world/`: height, water and surface maps, the picture for
the in-game world map, and `world.json`. Its constants at the top set the scale:

- `METRES_PER_PIXEL` (32): the world is 4000 x 2000 map pixels, so 128 x 64 km.
- `PEAK_METRES` (1500): how tall the highest ground is. Raise it with the scale to keep slopes.
- River, lake and sea-floor depths, and how fast dry ground falls away from water.

Up close, the terrain shader and `WorldData.gd` add the same value-noise detail on top of the
map heights (wavelengths 400 m down to 5 m). Change both together.

The current world is `out\2026-12-10_164706_seed_3\seed_3`, exported as is. Don't use `stitch_wrap.py`'s
output for it: the user rejected the stitch (2026-12-11) because it replaced the land around the seam.

Rivers and lakes are cut into the ground by `water.py` during the export (about 15 s in all). For a change
to water or heights only, add `--terrain-only`, which leaves `map.png` alone, check it with `check_water.py`
(stray pools; a few dozen real ponds and coves are normal), then run
`Godot --headless --path . --script res://tools/lay_roads.gd` so roads and bridges fit the new ground.

After a full export to `data/world/`, run
`Godot --headless --path . --script res://tools/find_secret_islands.gd`, then
`python tools\worldmap\export_game.py --paint-secrets`. The export puts back the 5 secret islands
(`secret_islands_patch.npz`) itself. The first command rebuilds the secret-land list and
mask: land the height data has but `map.png` paints as sea, plus the islands already listed. The second
paints those islands, their shallows and contour rings over with sea in the full-size `map.png`. These
patches are kept on purpose as hidden places, and the World Map screen draws them as sea.
