# Crown & Conquest

An auto-battler with figurines. Both sides set up an army on their own rows, unseen; then the carved figurines wake up and fight by
themselves. Nobody commands them. No figurine is ever lost. No king is needed: he is one figurine like the others, with orders to give.

Collecting, armies, townsfolk, the carver, trading, matches between hunters, and matches among the townsfolk at tables are all in.
F9 still opens the test board (lent figurines, nothing saved).

## A match
Set up (drag figurines from the box to a tile, drag to move, right click to take off) → READY → both armies are shown → they wake up →
the fight → the result → all figurines back in the box → PLAY AGAIN keeps the army. GIVE UP asks once more, then the other side wins.

Rules in `data/conquest/rules.tres`: board 8 x 8 hexagons, 3 rows each, 12 figurines, 25 points, 75 s, 20 steps a second.
The last army standing wins; both down in the same step is a draw. When time is up the stronger army wins (points x health left);
less than 5% apart is a draw (`time_up` DRAW: always a draw).

## Files
| What | Where |
|---|---|
| Hexagons: neighbours, distance | `ConquestHex` (tile = column, row; odd rows half a tile right) |
| Who stands where, ways | `ConquestNav` |
| An army, may it stand so? | `ConquestArmy`, `ConquestDeployment` |
| Figurines, abilities, effects, bonuses | `FigurineData`, `FigurineAbility`, `FigurineEffect`, `FigurineSynergy` (read by `ConquestBook`) |
| The simulation | `ConquestFight`, `ConquestUnit` |
| Whom he goes for, where he walks | `ConquestBrain` |
| Abilities, states, bonuses | `ConquestAbilities`, `ConquestStatus`, `ConquestSynergies` |
| Phases, result | `ConquestMatch`, `ConquestResult` |
| What goes with what, for the screens | `ConquestPairs` |
| An army by the computer | `ConquestRecruiter` |
| Somebody's figurines and armies | `FigurineBox` (`Player.figurines`, one per townsman) |
| Won, lost, against whom | `ConquestRecords` |
| Townsfolk: who plays, prices, stock, deals, talk | `town/ConquestClub`, `town/ConquestProfile` |
| Matches at the tables | `town/ConquestTables`, `ConquestTableGame`, `ConquestTableView` |
| Hunter against hunter | `town/ConquestDuels` |
| Screens | `view/`: `ConquestScreen` (every match), `ConquestBookScreen`, `FigurineTradeScreen`, `FigurineNews`, `DuelInvite`, `ConquestBoardView`; menu page `ConquestPage` |

`ConquestMatch.between_two(a, b, seed)` plays a whole match at once, unseen (about 0.08 s): for NPC against NPC. Two PCs with the same
armies and seed get the same fight; `ConquestResult.digest` proves it.

## The fight
- **Fair:** each step the order is shuffled by the seeded dice; whoever is at 0 health falls only at the end of the step, so two can
  fall together. Both sides see the board as twins (`ConquestHex.opposite`). Equal armies win equally often (checked).
- **Energy:** by itself (4 a second), by each attack (`energy_per_attack`) and by being hurt. Full + cooldown over + worth it = the
  ability is used. Abilities that always work (`ON_HIT`, `BRACE`, `RISE`, `WHEN_HIT`, `ON_DEATH`) need none and show no bar.
- **Damage:** armor stops slash, pierce and blunt, magic resistance fire, frost, holy, dark and shock: x 100 / (100 + 5 x points).
- **States:** stun, freeze, root, taunt, slow, poison, bleed, burn, broken (less armor); haste, might, guard, thirst (blows heal). Fire thaws ice, frost puts out fire.
- **No endless loops:** cooldown at least 1 s; after a stun or freeze he can't be held for 2 s; poison adds up to 3 doses; shields don't
  pile up; a summoner calls at most 6 in a fight and the called call nobody; healing gets weaker after 40 s and stops.

## The figurines
72, and three that are only called in a fight. Rarity gives the points: common 1 (wood), uncommon 2 (bone), rare 3 (iron), epic 4 (silver),
legendary 5 (gold), mythic 7 (relic); legendary and mythic once in an army. Eight peoples (`FigurineData.FACTIONS`; some belong to two), twelve classes.
Bonuses at 2 / 4 / 6 different ones (`FigurineSynergy`), two of the same count once (`duplicates_count`), and four for how they stand.
**Balance:** `tools/conquest_balance.gd -- [fights] [tune] [short]` lets thousands of armies fight and prints the share of wins by figurine, rarity,
kind of army and skill; `tune` writes `tools/conquest_tuning.json`, then run the builder with `-- force`. Bows are still the strongest kind (0.71), monsters the weakest (0.40).

## Seeing what belongs together
As in TFT, in our own look: every people, class and way to stand has a coat of arms (`emblems.png`, `ARMS` in the art tool, same order as `FigurineArt.EMBLEMS`; a new bonus needs one).
- **In the box** each figurine shows his: beating gold = with him a step is full now, bright = he adds to one begun, dark = nothing yet, or his like stands there already (`ConquestPairs.gain`).
- **The list on the right:** rim of iron, bronze, silver, gold by step, and a mark for each figurine it takes, with gaps at the steps. Those reached first, then the nearly full.
- **Pointing at a figurine** (or holding him) lights up everybody who shares something with him, their coats of arms over their heads, and the marks he would add beat in the list. Holding him, tiles where standing would give a bonus are gold.
- **Pointing at a bonus** lights up who makes it up; a click shows only those in the box. A bonus that comes together rings and shines (`ConquestBoardView.cheer`).
- In the fight both armies' bonuses stand in a row as coats of arms. The book and the carver's shop show them too.

## The hunter's collection
`Player.figurines`. Everybody begins with the same twelve, once (`give_starter`; a hunter from an older save gets them on loading). They are no
items: they take no room in the bag. **Every way to get one is `box.add(id, n, how, day)`** (`how`: starter, bought, traded; quest, chest, dungeon, boss,
gift are ready for use): it writes the story and shows the notice. `take` gives one away for good; a match only lends (`lend`, `give_back`).
Up to 12 armies with names; `problems(i)` says what is wrong, for example after selling one that stood in it.
**The book:** menu page CROWN & CONQUEST, or F at a free table. Collection (filters, names, favourites), Armies, Bonuses, Matches, How to play.

## The town
- **Profiles** `data/conquest/folk/` (`FOLK` in the data builder): skill (beginner to master), interest, temper, taste, favourites, whether he trades.
- **Boxes** are filled once by skill (`box_size`, `box_odds`) and saved. An army comes only from its owner's box. Skill never changes numbers: it means more
  armies thought of (`TRIES`), better places (`PLACES`); experts and masters try armies out at dawn on a thread (`practised`; not on the web) and remember what classes a
  hunter used last time. They never see the army he is setting up.
- **A match in a talk:** anywhere, at any hour, also while he works (Manny): `answer()` (no only if he hates the hunter, lies in bed or sits in a game) → `play()` → `settle()` (records, friendship: `match`, `match_won`,
  `match_first`, `match_first_master` in docs/relationships.md) → `after_words()`. Leaving in the middle is a loss.
- **Ansel the carver** (`CARVER`) sells from his counter in the tavern and sleeps in its back room. 8 kinds, 4 of them new every 3 days, saved. Prices 25 / 80 / 240 / 650 / 1800 / 5000;
  he pays 35%, less than the best discount, so nothing can be earned by buying and selling.
- **Trading:** `judge()`: his own are worth more to him, his favourites he keeps (close friends may ask), he always keeps enough for an army.
- **At the tables:** any furniture with the use `&"conquest"` (three in the tavern, craftable at the workbench). **Among themselves they play in the tavern only** (`place_for`). In free hours two agree, the table is
  theirs, they sit, set up, play and talk about what really happens. Little figures show the true match; F looks on. Nobody near: the same steps, played in bundles.
  Night, a table taken away or no way there: it is called off and counts for nothing.
- Gossip about matches is in `TownMinds.small_talk`; all words are `S["conquest"]` in `tools/make_town_speech.py`.

## Two hunters (co-op)
F beside another hunter, wherever they stand (`HunterTalk`, the talk screen of the townsfolk): LET'S PLAY; he answers there or on the plate at the top. Also PLAY TOGETHER in the menu: PLAY CROWN & CONQUEST beside a name, WATCH for a match going on. The host keeps both armies to himself until both are ready, checks
them against his copy of each box, adds his own dice, and works the match out; the PCs play the same one along. 90 s to set up. Leaving loses; a lost line doesn't.
Guests ask the host for matches with townsfolk and for every deal, too (`Coop.ask(&"club")`).

## Still to come, ready for it
Figurines from quests, chests, dungeons and bosses (call `add`), tournaments and bets (`ConquestMatch` and `ConquestRecords` serve).

## A new figurine
A line in `UNITS` (and `ABILITIES`) of `tools/conquest_data_builder.gd` and in `WHO` / `HEADS` of `tools/make_conquest_art.py`, run both,
import. The builder keeps files that are there (designer edits); `-- force` writes all anew. An ability is an *aim* (whom it reaches)
and a list of *effects* (damage, heal, shield, state): most new ones need no code.

## Pictures
Our own drawing (`tools/make_conquest_art.py`): small, big heads, thick dark outline, big weapons. `<id>.png` 16 frames of 60 x 40, feet on row
35, looking right; `<id>_carved.png` light and dark wood; `tiles.png`, `rim.png`, `cloth.png`, `fx.png`, `states.png`.
