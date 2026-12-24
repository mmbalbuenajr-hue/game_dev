# The town and its people

Code `game/town/`: `settlement.gd` (`Settlement`, group `settlement`, made by `main.gd`: people, stores, trade, needs),
`townsman.gd` (`Townsman`: one of them on his feet), `town_grid.gd` (where they can walk), `town_plan.gd` (`TownPlan`: every
wall, street, building and yard of the first day), `town_field.gd` (the farmer's beds), `townsman_panel.gd` (F at someone),
`game/ui/menu/town_page.gd` (THE TOWN in the menu), `game/npc/woodcutter.gd` and `lamplighter.gd` (their work is real).
Data `data/town/<id>.tres` (`TownsmanData`, designer-editable) and `data/town/prices.json`; made once by
`tools/town_data_builder.gd`. Art `tools/make_trade_art.py` (run by `make_home_art.py`).

**The player founds and protects; he runs none of it** (Manny). He builds, fills the stores if he likes, buys and sells.

## People
| | Trade | Lives | Works | Makes |
|---|---|---|---|---|
| Osric | Farmer | farmstead | fields | crops of the season, seeds |
| Perrin | Fisherman | his house | lake shore, east gate | fish, worms |
| Godric | Blacksmith | smithy | forge, anvil | iron, tools |
| Hob | Miner | cabin | quarry | ore, stones |
| Rowan | Hunter | lodge | the wood, west gate | meat, pelts, leather |
| Aldous | Alchemist | apothecary | alchemy table | marshwort, salve |
| Bart | Cook | tavern | tavern kitchen | soup, bread, ale, pottage |
| Jocelin | Merchant | trading post | market | buys and sells |
| Tam | Lamplighter | shed | every fire in town | torches |
| Wat | Lumberjack | cabin | wood, kiln | logs, charcoal, sticks |

## The day (GameClock's 16 hours; `Settlement.role`)
Hour 0 at home (caravan, breakfast) → work → one market hour → two tavern hours → bed at night. Storms and blizzards keep those
who work outside (`outdoors`) at home. An hour's work is `work(p)`: the next line of `TownsmanData.makes`
`{item, count, needs, seasons}`, times `productivity()` (mood, tools, `season_yield`).

## Whose is it?
- **His own** (`Person.goods`, `gold`, `wares`): nobody can take it. The player buys his wares with Gold Coins.
- **The town's**: every Granary Bin (food, seeds) and Stockpile (the rest), pieces of the "Trades" tab; more can be built. The
  player may take and give freely.
- At the market hour `share_out` divides what he made: `keeps` stays with him so he can go on, `commons_share` of the rest goes
  to the stores, the remainder is for sale (12 of a kind at most).
- Townsfolk draw on the stores (`draw`) for food, fuel, a first set of tools, and makings **only for work whose fruit goes
  back into the stores**, and only while the town is short of it (`_town_wants`). Never for goods they sell.

## Gold
The merchant buys at 60% of the price while his gold, 24 kinds and 40 of each last. At dawn the caravan takes half his goods for gold
and brings seeds and foreign wares. Folk buy makings, food, better tools (up to 3 levels) and what they like (`likes`). Who has
over 50 gives a quarter of the rest to those with under 25 (`_alms`). New gold comes from the caravan, goblins and buried chests.

## Needs
Shelter (a closed room with door, bed, light, chest), food, warmth (a fire burning at home), safety (inside the walls), supplies,
the tavern, a luxury, iron tools: `NEED_WORTH` adds up to 100; his mood moves toward it each dawn. A mood of 0 halves his work.
What troubles him most he says himself (`complaint`).

## Seasons
`season_yield` per trade; the farmer's lines have `seasons`. The caravan brings the season's seeds. In winter and the Long Dusk the
fields give little and the town lives on the granary; Wat stays near.

## Changing it
- **Move or add a building**: `TownPlan`, then `godot --headless --path . --script res://tools/town_layout.gd` (clears the forest,
  lays the streets in `test_map.tscn`). Raise `Fort.TOWN_PLAN` when the walls move.
- **Add someone**: a row in `FOLK` in the data builder (or a new `.tres`), a building with bed, lamp, chest and door.
- Co-op: the host's town is the real one. Events `folk` (where they are), `town` (what is theirs), `talk`, `trade`.
- Tests: `Settlement.at_work = false` gives everyone the day off; `pass_hour(h)` runs an hour's economy.
