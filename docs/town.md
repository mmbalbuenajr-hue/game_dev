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

## Signs
`TownSigns` (`town_signs.gd`): a board with the building's name (`TownPlan.BUILDINGS` "name") over every door, posts at the yards (`POSTS`).

## Talk and time off
- `TownTalk` (`game/town/town_talk.gd`, child of Settlement): two who stand or sit near each other (same room) fall to talking,
  turn to each other and speak in turn. They greet in passing, mutter at work, call to the player who comes near, protest when he
  swings at them, snore. **All words are in `data/town/talk.json`**: `chats` (`who`: two ids or "any"; `lines`: [speaker 0/1, words,
  the other's picture at the end]; optional `season`, `weather` rain / snow / fog / storm, `time` day / dusk / night, `place` a
  building), `solo` per person, `greet`, `answer`, `player`, `ouch`, `nap` and the weathers. `{0}` / `{1}` are the two names. **Keep them medieval** (feast days, the reeve, pilgrims,
  thee and thou; nothing modern). At most
  62 letters a line (two lines in the bubble). Pictures: `SpeechBubble.EMOTES`. A finished talk cheers both a little.
- `Townsman._break` / `_pastime`: now and then he leaves his work: a seat (rather beside someone), a nap at home, the bonfire, the
  pond, a visit, a stretch. In the tavern they get up for the keg or the fire. It costs the town nothing: work is counted by the hour.
- Co-op: only the host decides; `say` tells the others.

## The plan
Blocks: streets east-west at y 70, 86, 109 (main, west gate to east gate) and 132, the avenue at x 129 (north gate) and his lane at
x 154 (square to south gate). Every house's front stands on a row of `TownPlan.ROWS`, with a garden and a path to its street, at least
`CLEAR` (4) tiles from the log walls; the smoke test checks it. Keep seats 4 tiles or more from a house's south wall: the wall hides
what is nearer. The village pond (one of the forest's) lies inside the walls.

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
  lays the streets in `test_map.tscn`). Raise `TownPlan.VERSION`
  when buildings move and `Fort.TOWN_PLAN` when the walls do: older games then get the new town (his house and what he built outside stay, the
  old stores' contents move over, what he built inside the old town goes).
- **Add someone**: a row in `FOLK` in the data builder (or a new `.tres`), a building with bed, lamp, chest and door.
- Co-op: the host's town is the real one. Events `folk` (where they are), `town` (what is theirs), `talk`, `say`, `trade`.
- Tests: `Settlement.at_work = false` gives everyone the day off; `pass_hour(h)` runs an hour's economy.
