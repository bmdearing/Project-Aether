# Gun Building (2026-12-18, d5f3a36)

Guns are built at the Engineering Bench the way Borderlands builds them: from parts, for a gunmaker. All names are original. All numbers are Claude's and are unconfirmed.

## What was there before
There was one placeholder style, the Service Pistol at the Forge, using generic main/secondary/trim slots. None of the other 10 gun types could be crafted.

## Schematics (Engineer, Engineering Bench)
| Group | Schematics |
|---|---|
| Sidearms | Service Pistol (`firearm`), Revolver, Machine Pistol |
| Automatics | Submachine Gun, Machine Gun |
| Shotguns | Loaded Shotgun, Pump Shotgun |
| Rifles | Lever Rifle, Bolt Rifle, Battle Rifle |
| Crossbows | Crossbow (its body and barrel can also be wood) |

Each makes line 1 of its gun type. Gun schematics have recipe weight 0.3, so all eleven together drop about as often as three other styles.

## Parts
| Part | Materials | Share (sidearm) | Benefits read as | Handling by material |
|---|---|---|---|---|
| Body | metal, alloy | 0.85 (0.9), ingots | main | metal: damage; alloy: damage, reload |
| Barrel | metal, alloy | 0.5 (0.6) | main, else secondary | metal: +5% damage; alloy: -12% spread |
| Grip | wood, leather, fabric, trophy, stone, mineral | 0.25 (0.3) | trim, else secondary | wood/leather: faster reload; fabric: fire rate; stone/mineral: less spread |
| Stock (long guns only) | wood, metal, alloy, leather, trophy | 0.25 | secondary, else trim | less spread (heavy metal also slows reload a little) |
| Sight (optional) | gem, mineral, stone, metal, alloy | 0.15 (0.2) | trim, enhancement, secondary | gem/mineral/stone: flat crit; metal/alloy: less spread |

Each material tier adds +15% to the handling effect. Handling cuts stop at -60%.

## Gunmakers (chosen on the bench; enemies pick at random)
- **Ironvale Foundry**: +18% damage, -12% fire rate, -20% magazine. Heavy rounds: 12% chance to Stagger.
- **Freehold Armoury**: +40% magazine, -15% reload time, -8% damage. Service grade: +10% reload speed.
- **Kestrel & Vane**: -40% spread, -25% magazine. Precision bore: +3% crit chance.
- **Cinderwright Works**: +5% damage, +15% reload time. Elemental shot: +10% control ailment chance.
- **Hollowmere Aetherworks**: +22% fire rate, +20% magazine, +25% spread, -10% damage. Aether-fed action: +8% damaging ailment chance.

The gun is named after its maker ("Kestrel Bolt Rifle"). The card shows the maker and its trait.

## Part perks
Each filled part rolls for a perk. The chance by crafted tier is 0 / 0 / 8 / 15 / 22 / 30 / 38 / 45%, with at most 2 perks per gun.
- Body: Extended Drum (+50% magazine), Hair Trigger (+20% fire rate)
- Barrel: Long Bore (damage outside melee range), Rifled Bore (less spread, increased crit), Heavy Bore (+15% damage)
- Grip: Quickhand Grip (25% faster reload), Duelist's Grip (+20% increased crit)
- Stock: Braced Stock (40% less spread), Shock Stock (Stagger chance)
- Sight: Deadeye Glass (+25% crit bonus), Hunter's Glass (+3% crit)

## Screen
The Engineering Bench now draws a side-on gun. Each part takes its material's colour, and an empty part shows as a dashed blueprint outline. A good Assemble flashes the muzzle; a jam rattles the gun. A Gunmaker row shows the five makers, with the chosen maker's lean underneath.

## Notes
- Enemy guns: MonsterArmoury maps every gun line to the `firearm` style, so enemy rifles and shotguns use the sidearm part set, which has no stock. Mapping them to their own schematics would fix that.
- `CraftResolver.parts` now reads each slot through `StyleDef.benefit_role` (the slot's "as" list), as jewellery already did.
- Test: `tests/crafting/test_guns.tscn` (166 checks). test_styles and test_drops still pass.
- Not done: weapon models per maker or part, new gun types, a Master's gun schematic.
