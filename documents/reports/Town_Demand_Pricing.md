# Town Demand Pricing

2026-12-17. Each town now has its own demand for what you sell it. The more of one good you sell in a town, the less it pays. Demand comes back with play time. Selling high-tier goods in a low-level town crashes the price quickly.

## How it works

- **Which goods:** materials and monster loot. Gear keeps its old fixed prices.
- **Selling materials:** the Gear Shop now also buys raw materials, by the whole stack (right-click).
- **Base price:** materials sell by tier: 3, 9, 24, 54, 105, 180, 300 or 480 copper (Basic up to Divine). Monster loot keeps its own prices. Material tooltips show the base price.
- **Price drop:** each unit sold puts pressure on that good in that town. The price is base / (1 + pressure / 25).
  - After 25 units, the next one pays half.
  - After 75 units, it pays a quarter.
  - A stack is priced unit by unit, so a big stack pays less than its count times the first price.
- **Recovery:** pressure falls with play time, not real time, with a 30-minute time constant: about 60% of demand is back after 30 minutes and nearly all after 90.
- **Town level:** each town trades at an Area Level. A good above the town's tier pays 15% less per tier and its demand halves per tier. A level 5 town will take a few Divine bars, but it runs out of coin for them almost at once.
  - The hub's Gear Shop trades at the player's level.
- **Plenty and scarcity:** a town can list material categories or loot it has plenty of (pays 60%) or lacks (pays 140%). This stands in for distance from a good's source until towns sit on the world map. The hub lists nothing.
- **Shop hint:** hovering a stack shows what the whole stack would sell for and the demand left, for example "Right-click to sell 10: +20c (demand 14%)".
- **Saving:** demand is saved per town.

## Judgment calls to check

- **Demand by good, not category:** selling Steel doesn't lower Iron's price.
- **One market:** the hub is one market called "nexus". Campaign towns get their own when they have shops; a shop sets `market_id`, `market_level`, `plentiful` and `scarce`.
- **Play time, not real time:** demand recovers only while you play, so closing the game doesn't refill it.
- **Material prices are new:** materials had no sell price before. These are my numbers, kept low with the coin rules: a Rare bar is 24c.

## Tests

- drops 44/0 (7 new market checks)
- inventory 34/0

The screenshot shows the Gear Shop after selling 40 Steel at the player's level: 10 more would bring 20c, with 14% demand left.
