# Writes MaterialDef.role_benefits from the category templates below.
# Run from the project root: py -3 tools/crafting/material_parts.py <material ids>
# (no ids = every material). Material tier and item level share item power:
# each tier multiplies a line by its stat class's growth (GROWTH); the item's
# rarity (from the same materials) and its level (Constants.LEVEL_MULT_MAX)
# apply on top in game. A new stat key here needs a class in LEVEL_STAT_CLASS.
import re,json,sys
B=[0,12,25,38,50,62,74,87]
def tier(v): return max(i for i,b in enumerate(B) if v>=b)
CAT=["metal","alloy","mineral","fuel","stone","gem","herb","crop","wood","leather","fabric","trophy"]
def L(k,v,on=None):
    d={"stat_key":k,"value":v}
    if on: d["on"]=on
    return d
T={
 "metal":{"main":[L("flat_armor",30,"armour"),L("local_increased_weapon_damage",18,"weapon")],
          "secondary":[L("flat_armor",12,"armour"),L("local_increased_crit_chance",8,"weapon")],
          "trim":[L("flat_strength",10)]},
 "alloy":{"main":[L("flat_armor",36,"armour"),L("local_increased_weapon_damage",22,"weapon")],
          "secondary":[L("flat_resilience",8,"armour"),L("local_increased_weapon_damage",6,"weapon")]},
 "wood":{"main":[L("local_increased_weapon_damage",15,"weapon"),L("local_increased_spell_damage",15,"weapon")],
         "secondary":[L("flat_evasion",12,"armour"),L("local_increased_attack_speed",4,"weapon")],
         "trim":[L("flat_agility",10)]},
 "leather":{"all":[L("flat_evasion",20,"armour"),L("local_increased_attack_speed",3,"weapon")]},
 "fabric":{"main":[L("flat_ward",30,"armour"),L("local_increased_spell_damage",12,"weapon")],
           "secondary":[L("flat_ward",10,"armour"),L("local_increased_cast_speed",3,"weapon")],
           "liner":[L("flat_life",30)],
           "trim":[L("flat_intellect",10)]},
 "stone":{"all":[L("flat_armor",10,"armour"),L("local_increased_crit_chance",5,"weapon")]},
}
# Gem "trim" lines: a gun's sight reads trim before enhancement, so these are
# what a typed gem gives in a sight (jewellery settings read enhancement first).
# Trophies and fuels aren't generated: their role_benefits are set in their files.
GEM_TRIM={"ruby":[L("increased_ailment_duration_ignite",50,"weapon"),L("mana_on_ignite",15,"weapon")],
     "sapphire":[L("chill_effect",40,"weapon"),L("ward_on_chill",20,"weapon")],
     "topaz":[L("shock_effect",40,"weapon"),L("increased_ailment_duration_shock",50,"weapon")],
     "amphyere":[L("increased_ailment_damage_aetherburn",50,"weapon"),L("increased_ailment_duration_aetherburn",50,"weapon")],
     "onyx":[L("increased_ailment_duration_unraveling",50,"weapon"),L("unraveled_damage_reduction",25,"weapon")],
     "opal":[L("ward_on_pallid",20,"weapon"),L("pallid_damage_taken",25,"weapon")],
     "zircon":[L("local_increased_weapon_damage",5,"weapon"),L("mana_on_electrocute",15,"weapon")],
     "bloodstone":[L("local_increased_crit_chance",8,"weapon"),L("increased_ailment_damage_bleed",40,"weapon")]}
MINERAL={"salt":[L("flat_life",25)],"sulfur":[L("ailment_chance_ignite",10)],"orichalcum":[L("item_rarity",20)]}
GEM={"ruby":[L("fire_resistance",10)],"sapphire":[L("cold_resistance",10)],"topaz":[L("lightning_resistance",10)],
     "onyx":[L("esoteric_resistance",8)],"opal":[L("esoteric_resistance",8)],"amphyere":[L("esoteric_resistance",8),L("esoteric_dmg_increased",6)],
     "jasper":[L("flat_armor",10,"armour"),L("local_increased_weapon_damage",5,"weapon")],
     "bloodstone":[L("flat_armor",10,"armour"),L("local_increased_crit_chance",8,"weapon")],
     "zircon":[L("flat_armor",10,"armour"),L("local_increased_weapon_damage",5,"weapon")],
     "diamond":[L("flat_strength",3),L("flat_agility",3),L("flat_intellect",3)],
     "godseye":[L("flat_strength",4),L("flat_agility",4),L("flat_intellect",4)],
     "emerald":[L("flat_life",12)],"tourmaline":[L("flat_life",12)],"iolite":[L("flat_mana",10)],"moss_agate":[L("life_regen_flat",1)]}
RES={"fire":"fire_resistance","cold":"cold_resistance","lightning":"lightning_resistance","esoteric":"esoteric_resistance"}
ELEM={"salamander_skin":"fire","fyrweave":"fire","firecloth":"fire","red_dragonhide":"fire",
      "frostmaw_hide":"cold","glaciersilk":"cold","blue_dragonhide":"cold",
      "stormhide":"lightning","stormlinen":"lightning","gold_dragonhide":"lightning",
      "voided_silk":"esoteric","wraithskin":"esoteric","pale_cloth":"esoteric","demonhair":"esoteric","abyssium":"esoteric",
      "black_dragonhide":"esoteric","temporal_silk":"esoteric","aetherweave":"esoteric","purple_dragonhide":"esoteric"}
# Epic+ main-part bonus line by category
HIGH={"metal":[L("life_increased",4,"armour"),L("local_increased_crit_chance",6,"weapon")],
      "alloy":[L("life_increased",5,"armour"),L("local_increased_crit_chance",8,"weapon")],
      "wood":[L("local_increased_attack_speed",4,"weapon")],
      "leather":[L("move_speed",2,"armour"),L("local_increased_crit_chance",5,"weapon")],
      "fabric":[L("mana_increased",6,"armour"),L("local_increased_cast_speed",4,"weapon")],
      "stone":[L("flat_resilience",6,"armour")]}
def nl_of(s): return '\r\n' if '\r\n' in s else '\n'
def fmt(v):
    def item(d):
        parts=['"stat_key": "%s"'%d["stat_key"],'"value": %s'%repr(float(d["value"]))]
        if "on" in d: parts.append('"on": "%s"'%d["on"])
        return "{"+", ".join(parts)+"}"
    return "{"+", ".join('&"%s": [%s]'%(r,", ".join(item(x) for x in lst)) for r,lst in v.items())+"}"
# Per-tier growth by stat class: about half (on a log scale) of the growth a
# line has from Basic at level 1 to Divine at level 100; item level is the rest.
# Capped stats (resistances, move speed) don't grow by tier.
GROWTH={"flat":1.14,"attr":1.072,"pct":1.039,"capped":1.0}
FLAT={"flat_armor","flat_evasion","flat_ward","flat_life","flat_mana","flat_resilience","life_regen_flat"}
ATTR={"flat_strength","flat_agility","flat_intellect"}
CAPPED={"fire_resistance","cold_resistance","lightning_resistance","esoteric_resistance","move_speed"}
def growth(k):
    if k in FLAT: return GROWTH["flat"]
    if k in ATTR: return GROWTH["attr"]
    if k in CAPPED: return GROWTH["capped"]
    return GROWTH["pct"]
import glob,os
ids=sys.argv[1:] or sorted(os.path.basename(f)[:-5] for f in glob.glob('data/materials/*.tres'))
summary={}
for mid in ids:
    if mid=='damascus': continue  # its layers give the lines
    p='data/materials/%s.tres'%mid
    s=open(p,encoding='utf-8',newline='').read()
    m=re.search(r'^category = (\d+)',s,re.M); cat=CAT[int(m.group(1)) if m else 0]
    rv=re.search(r'rarity_value = ([0-9.]+)',s)
    if rv is None: continue
    val=float(rv.group(1)); t=tier(val)
    rb=None
    if cat in T:
        rb={r:[dict(x) for x in lst] for r,lst in T[cat].items()}
        main_key="all" if "all" in rb else "main"
        if t>=4 and cat in HIGH: rb[main_key]+= [dict(x) for x in HIGH[cat]]
        if mid in ELEM:
            rb[main_key].append(L(RES[ELEM[mid]],10,"armour"))
    elif cat=="mineral": rb={"trim":[dict(x) for x in MINERAL[mid]]}
    elif cat=="gem":
        rb={"enhancement":[dict(x) for x in GEM[mid]]}
        if mid in GEM_TRIM: rb["trim"]=[dict(x) for x in GEM_TRIM[mid]]
    if rb is None: continue
    for r in rb:
        for x in rb[r]:
            f=growth(x["stat_key"])**t
            x["value"]=round(x["value"]*f,1) if x["stat_key"] not in ("life_regen_flat",) else round(x["value"]*f,2)
    nl=nl_of(s)
    line='role_benefits = '+fmt(rb)
    if re.search(r'^role_benefits = .*$',s,re.M):
        s=re.sub(r'^role_benefits = .*$',lambda _:line,s,count=1,flags=re.M)
    else:
        m2=re.search(r'rarity_value = [^\r\n]*'+re.escape(nl),s)
        s=s[:m2.end()]+line+nl+s[m2.end():]
    open(p,'w',encoding='utf-8',newline='').write(s)
    summary[mid]=(cat,t,rb)

print(len(summary))
