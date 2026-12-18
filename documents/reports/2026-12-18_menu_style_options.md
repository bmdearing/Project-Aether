# Menu style for a fast FPS in a dieselpunk world: options

**Chosen (2026-12-18): A, Dispatch Terminal, with combat option 2 (pause, gear locked in combat). Built the same day; see PATCH_NOTES.**

2026-12-18. Nothing here is built. This is a set of directions to pick from before the
Equipment and Inventory screens are reworked again.

## What GW2 gets wrong for us

GW2's Hero and Inventory are floating windows. You drag them around, stack them, and leave
them open while you fight. That works for a slow MMO with tab-targeting. It doesn't work
here, for four reasons:

- **Window management costs time.** In a fast shooter you never want to drag a panel out of
  the way.
- **Two windows split your attention.** Equipment and Inventory open side by side read as
  two separate tools, not one menu.
- **A menu over live combat is a trap.** Either you die while you browse, or the pause
  becomes a free escape button.
- **The style is wrong.** Soft painted parchment doesn't belong in a dieselpunk world.

## Rules every option follows

1. **One menu.** Every screen is a full-screen page of one Tab menu. There are no floating
   or draggable windows, and only one page shows at a time.
2. **Fast to use.**
   - Pages open instantly, with no fade longer than about 0.1 s.
   - Q and E (or the mouse wheel over the tabs) switch pages, Tab or Esc closes.
   - Each page also keeps its own hotkey (B, C, K, M and so on).
3. **Equipment is the default page.** Tab with nothing open lands on Equipment; B opens
   Inventory.
4. **Two levels of tabs.** There will be nine or more pages once Achievements and Story are
   added, which is too many for one strip. They group like this:

   | Group | Pages |
   |---|---|
   | Character | Equipment, Inventory, Abilities, Fate Board |
   | World | Map, Story, Figment Tree |
   | Records | Achievements, Damage |

   Q and E step through every page across the groups; clicking a group jumps to its first
   page.
5. **Equipment and Inventory are separate pages.** Your gear doesn't need the bag grid
   beside it:
   - The Equipment page keeps its own carried-gear list, the one built today.
   - Dragging gear onto the doll happens on the Equipment page.
   - The Inventory page is for sorting, bags, the pouch and consumables.

## Open question: what happens in combat

| | Behaviour | Used by | For us |
|---|---|---|---|
| **1. Pause** (current) | The world stops while any page is open | Single-player shooters | Simplest. It becomes a free breather mid-fight. |
| **2. Pause, with a lock in combat** | The menu still opens and pauses. While enemies are engaged, equipping, crafting, potions and bag changes are locked (read-only). | Many ARPGs | Stops the menu being used as a cheat. Still safe to look up a stat. |
| **3. No pause** | The world keeps running behind a heavy blur; you are open to attack | Destiny, Borderlands, Division | Most tense. Needed if co-op ever returns (deferred 2026-11-06). |

My pick is **2**: pause, with a lock in combat. You keep the solo pause, the menu can't be
used to escape a fight, and moving to 3 later only changes one setting.

## Visual directions

### A. Dispatch Terminal (recommended)

A full-screen console page set in a blackened-steel bezel.

- **Frame and type**: art-deco stepped corners, chevron dividers, and condensed stencil
  capitals for headings.
- **Colour**: amber phosphor for live values; enamel badge plaques for item rarity; brass
  only on frame edges.
- **Stats**: shown as small gauge bars, so they read at a glance rather than as long text
  rows.
- **Fit with the current look**: it develops the gilded-iron look ruled on 2026-12-11
  (iron + bronze), so the other screens can move over one at a time.

```
[ CHARACTER ]  WORLD   RECORDS                        Q < >  E    [Tab] close
  EQUIPMENT · INVENTORY · ABILITIES · FATE BOARD
+-----------------------------------------------------------------------------+
| GEAR LIST   |  [helm]     /\  figure  /\    [main]   |  ATTRIBUTES          |
| filter      |  [body]    (turning, lit)     [off ]   |  STR  ####----  4.0  |
| search      |  [glove]                               |  LIFE ######--  48   |
| [][][][]    |  [boots]  [ring][amul][ring]  [lamp]   |  ARM  ###-----  95   |
| [][][][]    |  [belt]      Weapon set A  [swap X]    |  RES  F0 C0 L0 E0    |
+-----------------------------------------------------------------------------+
```

### B. Field Locker

The Equipment page is drawn as an open steel locker.

- **Layout**: the figure stands in a lit locker bay. Gear slots are stamped dog-tags on
  hooks.
- **Inventory**: the Inventory page is the footlocker drawer pulled out underneath.
- **Trade-off**: lots of flavour, but the look is hard to carry over to Map, Story or
  Achievements. Those would need a different metaphor, or would look plain next to it.

### C. Smoked Glass

No frames. The world stays visible behind the menu, blurred and darkened.

- **Panels**: translucent smoked-glass panels edged in thin brass, laid over the blurred
  world.
- **Trade-off**: very fast and light, and it pairs well with combat option 3. It has the
  least dieselpunk character, and dense pages such as the Fate Board are harder to read on
  glass.

### Mixing them

A + C works well together: Terminal pages over a blurred, darkened world instead of a black
backdrop. You keep the feeling of being in the world without any windows.

## Your calls

1. The combat rule: 1, 2 or 3.
2. The visual direction: A, B, C, or A + C.
3. Is dieselpunk the new world tone? The ruling on file (2026-11-07) is "high fantasy on the
   cusp of industry, steampunk pulled back".
4. Does the page grouping and order look right? Achievements and Story pages would be added
   as empty shells first.

## What stays either way

The work below keeps working under any of these styles; only the window dressing changes.

- **Inventory**: bags, Compact, search, and the materials pouch with Deposit Materials (safe
  zones only).
- **Stash**: Material Storage.
- **Equipment**: the carried-gear list and the 3D figure.
