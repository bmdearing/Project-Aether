"""Swap WC3 vegetation doodads in the tileset styles for the grove flora
(tools/blender/build_trees.py) and give each style a flora palette.
Idempotent: run with py -I tools/swap_grove_flora.py from the project root."""
import os
import re

STYLES = "data/tilesets/styles"
GROVE = "res://entities/environment/doodads/grove/"

# WC3 doodad file name -> grove scene. Checked in order; the first match wins.
MAP = [
    (r"Lordaerontree(\d)\.tscn", {"1": "DeadTreeA", "4": "DeadTreeB", "7": "DeadTreeA"}, "volcanic/"),
    (r"Lordaerontree(\d)\.tscn", {"2": "PineTreeSmall", "5": "PineTreeA", "9": "PineTreeSmall"}, "taiga/"),
    (r"LordaeronTreeTall(\d)\.tscn", {"0": "BroadleafTreeA", "3": "BroadleafTreeB", "6": "BroadleafTreeC", "8": "BroadleafTreeA"}, None),
    (r"Northrendtree(\d)\.tscn", {"0": "PineTreeA", "3": "PineTreeB", "6": "PineTreeA"}, None),
    (r"AshenCanopyTreeGrand(\d)\.tscn", {"0": "AshenCanopyTreeA", "1": "AshenCanopyTreeB", "2": "AshenCanopyTreeC"}, None),
    (r"AshenTreeGrand(\d)\.tscn", {"0": "BroadleafTreeC", "2": "BroadleafTreeA", "4": "BroadleafTreeB"}, None),
    (r"bayou/Ashentree(\d)\.tscn", {"1": "BroadleafTreeA", "3": "BroadleafTreeB", "5": "BroadleafTreeC", "7": "BroadleafTreeA"}, None),
    (r"Ruinstree(\d)\.tscn", {"0": "PalmTreeA", "3": "PalmTreeB", "6": "PalmTreeShort", "9": "PalmTreeA"}, None),
    (r"Ruinscanopytree(\d)\.tscn", {"0": "AshenCanopyTreeB", "4": "AshenCanopyTreeA"}, None),
    (r"Barrenscanopytree(\d)\.tscn", {"0": "AcaciaTreeB", "4": "AcaciaTreeA", "8": "AcaciaTreeB"}, None),
    (r"Barrenstree(\d)\.tscn", {"0": "AcaciaTreeA", "3": "AcaciaTreeB", "6": "AcaciaTreeA", "9": "AcaciaTreeB"}, None),
    (r"BarrensTreedoodad(\d)\.tscn", {"0": "DeadTreeA", "4": "DeadTreeB", "8": "DeadTreeA"}, None),
    (r"(Barrensthorns|NorthThorns|FelwoodThorns)(\d)\.tscn", "thorns", None),
    (r"Ashenbush0\.tscn", "BushA", None),
    (r"Felwoodbush(\d)\.tscn", {"0": "BushA", "1": "BushB"}, None),
    (r"RuinsShrub(\d)\.tscn", {"0": "BushB", "2": "BushSmall", "4": "BushA"}, None),
    (r"city/Citybush\.tscn", "BushSmall", None),
    (r"forest/Grass0\.tscn", "GrassMedium", None),
    (r"wilds/Grass[13]\.tscn", "GrassShort", None),
    (r"Barrenstallgrass\d\.tscn", "GrassTall", None),
    (r"RuinsFlower(\d)\.tscn", {"0": "FlowersA", "2": "FlowersB", "4": "FlowersA"}, None),
    (r"Vinyplant(\d)\.tscn", {"0": "FernA", "2": "FernB"}, None),
    (r"(Riverrushes0|RuinsRush\d)\.tscn", "Reeds", None),
    (r"(Ashencattail|Felwoodcattail)\.tscn", "Cattails", None),
    (r"(Lilypad0|Felwoodlillypad0|RuinsLilypad0)\.tscn", "LilypadsA", None),
    (r"(Ashenvalelilypad1|Felwoodlillypad2|RuinsLilypad2)\.tscn", "LilypadsB", None),
    (r"Ashenshrooms\d\.tscn", "MushroomsBrown", None),
    (r"Felwoodshrooms\d\.tscn", "MushroomsViolet", None),
    (r"RuinsShroom\d\.tscn", "MushroomsBrown", None),
    (r"Cactus(\d)\.tscn", {"0": "CactusA", "3": "CactusB", "6": "CactusA"}, None),
]

PALETTE = {
    "city_downtown": "summer", "city_park": "summer", "city_residence": "summer", "city_harbor": "summer",
    "coast_beach": "tropical", "coast_ocean": "tropical", "coast_tropical_island": "tropical",
    "coast_shore": "summer", "coast_volcanic_island": "blight",
    "desert_badlands": "savanna", "desert_dunes": "savanna", "desert_mesa": "savanna", "desert_plateau": "savanna",
    "forest_plains": "summer", "forest_hills": "summer", "forest_river_valley": "ashen", "forest_aspen": "autumn",
    "snow_frostwood": "winter", "snow_taiga": "taiga", "snow_tundra": "winter",
    "wetland_bayou": "felwood", "wetland_jungle": "jungle",
    "wilds_savannah": "savanna", "wilds_scrubland": "savanna",
}


def grove_for(path, counter):
    for pat, target, folder in MAP:
        if folder and folder not in path:
            continue
        m = re.search(pat, path)
        if not m:
            continue
        if target == "thorns":
            counter["thorns"] = counter.get("thorns", 0) + 1
            return "ThornBushA" if counter["thorns"] % 2 else "ThornBushB"
        if isinstance(target, dict):
            return target.get(m.group(m.lastindex), list(target.values())[0])
        return target
    return None


def main():
    report = {}
    for f in sorted(os.listdir(STYLES)):
        if not f.endswith(".tres"):
            continue
        sid = f[:-5]
        p = os.path.join(STYLES, f)
        text = open(p, encoding="utf-8").read()
        counter = {}
        swaps = []

        def sub(m):
            path = m.group(1)
            g = grove_for(path, counter)
            if g is None:
                return m.group(0)
            swaps.append((path.rsplit("/", 1)[-1], g))
            return 'path="%s%s.tscn"' % (GROVE, g)
        text = re.sub(r'path="(res://entities/environment/doodads/(?!grove/)[^"]+\.tscn)"', sub, text)
        pal = PALETTE.get(sid)
        if pal:
            line = '[ext_resource type="Resource" path="res://data/tilesets/tree_palettes/%s.tres" id="flora_palette"]' % pal
            if 'id="flora_palette"' in text:
                text = re.sub(r'\[ext_resource type="Resource" path="[^"]+" id="flora_palette"\]', line, text)
            else:
                i = text.index("\n[resource]")
                text = text[:i] + "\n" + line + text[i:]
            if "\nflora_palette = " not in text:
                text = text.rstrip("\n") + '\nflora_palette = ExtResource("flora_palette")\n'
        open(p, "w", encoding="utf-8", newline="\n").write(text)
        if swaps or pal:
            report[sid] = (pal, swaps)
    for sid, (pal, swaps) in report.items():
        print("%-22s %-8s %s" % (sid, pal, ", ".join("%s>%s" % s for s in swaps)))


main()
