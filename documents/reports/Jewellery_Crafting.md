# Jewellery Crafting

2026-12-17. The Gem Bench now makes rings and amulets from your design: a cheap metal band multiplies what the setting gives.

## How it works

- **Two designs:**
  - **Ring:** Band, Setting (optional) and Enhancement (optional).
  - **Amulet:** the same plus a Chain (required). It needs level 10.
  - They make craft-only bases, the Wrought Ring and Wrought Amulet. These have no implicit stats and never drop as loot.
- **Band (metal or alloy):** the band multiplies the setting's benefits by 1.5x, plus 0.15x per tier of the band metal: Basic 1.5x, Rare 1.8x, Divine 2.55x.
  - **With a setting:** the band gives nothing of its own.
  - **Bare (no setting):** the band gives its own small benefit, which is its Trim line (for example Strength) at 0.6 share, and multiplies that too.
- **Setting (gem or mineral):** a gem gives its Enhancement line, a mineral its Trim line, at full share, multiplied by the band.
- **Chain (metal, alloy, leather or fabric):** gives its Trim line at 0.5 share. The band doesn't multiply it.
- **Enhancement (one gem):** gives its Enhancement line at 0.5 share, not multiplied.
- **Rarity:** the overall rarity multiplier applies to everything, as for other gear. The rarity score counts the band, setting and chain.
- **Gem Bench screen:**
  - The band sits on the bench.
  - The setting and chain sit above.
  - The Enhancement sits to the side.
  - Setting and Enhancement show "Optional" and can be cleared ("Leave empty").
  - The ring drawing has no stone or claws when bare, and an amulet shows its chain.
- **Learning designs:** recipe drops can now teach the Ring and Amulet designs.
- **Enemy gear:** enemies that carry gear can now carry crafted jewellery too.

## Example numbers (level 20)

- **Ring:** a Palladium band (Rare, 1.8x) with a Ruby setting and a Sapphire Enhancement gives +31% Fire Resistance and +9% Cold Resistance.
- **Bare ring:** the same Palladium band with no setting gives +17 Strength.
- **Amulet:** a Palladium band, Ruby setting and Silver chain give +29% Fire, +8% Cold and +7 Strength.

For comparison, loot rings carry an implicit of about +25-30 to one stat.

## Judgment calls to check

- **Roles:** I read "setting" as the stone (gem or mineral) and "enhancement" as one extra gem.
- **What the band multiplies:** only the setting. The chain and the Enhancement gem add their own benefits unmultiplied.
- **Bare-band strength:** at 0.6 share, a Rare bare band gives +17 Strength, about half what a setting would give in its own stat.
- **Amulet level:** amulets need level 10; rings don't.
- **No Master's designs:** there are no Master's jewellery designs yet. Master's metals and gems still need the workbench.

## Tests

- styles 95/0, with 10 new jewellery checks
- drops 43/0
