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
| Abilities, states, who has which bonus | `ConquestAbilities`, `ConquestStatus`, `ConquestSynergies` |
| What peoples and classes do in the fight | `ConquestPowers` (numbers in `FigurineSynergy.powers`) |
| Changed ground (webs, fire, groves) | `ConquestZones`, `FigurineZone` (`data/conquest/zones/`) |
| What an ability is good for, partners, counters | `ConquestLore` (from `FigurineAbility.tags`) |
| Phases, result | `ConquestMatch`, `ConquestResult` |
| What goes with what, for the screens | `ConquestPairs` |
| An army by the computer | `ConquestRecruiter` |
| Somebody's figurines and armies | `FigurineBox` (`Player.figurines`, one per townsman) |
| Won, lost, against whom | `ConquestRecords` |
| Townsfolk: who plays, prices, stock, deals, talk | `town/ConquestClub`, `town/ConquestProfile` |
| Matches at the tables | `town/ConquestTables`, `ConquestTableGame`, `ConquestTableView` |
| Hunter against hunter | `town/ConquestDuels` |
| Screens | `view/`: `ConquestScreen` (every match), `ConquestBookScreen`, `FigurineTradeScreen`, `FigurineNews`, `DuelInvite`, `ConquestBoardView`, `ConquestSpells` (pictures and sounds of abilities), `ConquestDemo` (the book's live shows); menu page `ConquestPage` |

`ConquestMatch.between_two(a, b, seed)` plays a whole match at once, unseen (about 0.08 s): for NPC against NPC. Two PCs with the same
armies and seed get the same fight; `ConquestResult.digest` proves it.

## The fight
- **Fair:** each step the order is shuffled by the seeded dice; whoever is at 0 health falls only at the end of the step, so two can
  fall together. Both sides see the board as twins (`ConquestHex.opposite`). Equal armies win equally often (checked).
- **Energy:** by itself (4 a second), by each attack (`energy_per_attack`) and by being hurt. Full + cooldown over + worth it = the
  ability is used. Those that wait for their moment (`FigurineAbility.ALWAYS`) need none and show no bar.
- **Damage:** armor stops slash, pierce and blunt, magic resistance fire, frost, holy, dark and shock: x 100 / (100 + 5 x points).
- **States:** all in `ConquestStatus`, good and bad. Cold adds up: the third time he freezes. Fire thaws ice.
- **No endless loops:** cooldown at least 1 s; whoever was stunned, frozen, rooted, silenced or dared is free of it for 2 s (`FREE_AFTER`); whoever was
  pushed or pulled stands firm for 3 s (`rules.firm`), mythic ones always; poison and cold add up three times, fury five; shields don't pile up; a summoner calls at most 6 in
  a fight and the called call nobody; whoever got up again can't a second time; 14 pieces of changed ground at most; healing gets weaker after 40 s and stops.

## Abilities
**Every figurine has one of its own** (120 of them). An ability is an *aim* (whom it reaches, or its moment) and lists of *effects*: for whom it reaches, himself, friends near, enemies near.
- **With energy:** one enemy (several shots), a place, all round him, a line, a chain, a charge, a jump, right through them, a way out with a doll left behind, a friend, friends, himself, the ground, call, raise.
- **At their moment:** with every hit, hit by hit (fury), a rider comes (brace), an enemy jumps at a friend (watch), somebody walks past, a hit meant for a weak friend (intercept), a hit turned aside (parry),
  after a kill, once when badly hurt, once instead of falling, once when the army is nearly gone, beside a friend.
- **Effects:** damage, armor pierced, heal, shield, state, blood back, own blood, push, pull, cleanse, purge, drain energy, changed ground. `only` makes one count only then: the enemy is hurt, alone, held, cold, guarded, marked by the pack, undead... (`ConquestAbilities.fits`).
- **Also at their moment:** an enemy comes near (`ENTER`), a very hard hit (`ABSORB`), friends fall (`FRIEND_FALLS`), as it walks (`TRAIL`).
- **Also with energy:** send friends to help (`HERD`), use the fallen (`BONES`), walls (`WALLS`), a false copy (`MIRROR`), under the ground (`BURROW`).
- `cast` is the wind-up: whoever is held meanwhile loses it. `needs` lets him wait for the right enemy. Places are chosen where most stand, held ones count more: webs and arrow rain find each other by themselves.

## The wheel: think ahead
Nobody sees the other army before the fight, so one has to guess (`FigurineSynergy.beats`, `WHEEL` in the data builder). Each people beats the next two and fears the two before it:
**Forsaken → Goblinkin → Wildfolk → Ancient → Elemental → Undead → Woodland → Kingdom → Forsaken**, each for a reason one can guess (`beats_why`: wood burns, burnt bones don't get up, a wall of shields stops the horde...).
- It only counts when both stand together as a people (a bonus reached): `ConquestPowers._counter` does something of its own for each people (held by roots, energy bitten away, graves kept shut), and `versus` (percent, by
  `tools/conquest_wheel.json`) makes it come out even: about 2 of 3 won against prey, 1 of 3 against hunters, half against the rest. Full at the last step.
- **Free Company** (a way to stand, no place needed): five or more peoples, no more than three of each. No people has an edge on it: the standard army, about even with all.
- **Sworn Allies** (a way to stand, no place needed): two peoples, three to five of each. They cover each other: an edge on one of them counts half.
- **Three ways to build an army** come out even: one people, two sworn ones, a free company (`-- 240 archetypes`; also where they stand and small boxes against big ones). What should help against what: `-- 160 counters`.
- **Rules that make it so:** a blow on a place hits harder the more stand there; poison stops two thirds of healing; quick ones (`FigurineData.is_quick`: riders, assassins, wolves) mind bad ground less than half as much, and not at all while they charge (`ConquestZones._give`); guardians near turn on whoever jumps or rides past.
- **Rarity:** numbers grow slowly (`RARITY`), so that commons and uncommons are worth their points: only from those one still wins some 4 of 10 against a full box.
- After changing peoples or figurines: `tools/conquest_balance.gd -- 130 wheel tune`, then the builder with `-- force`, a few times. `-- 130 wheel` only prints the table.
- Townsfolk (from Experienced on) remember your last army: mostly they bring what beats it, now and then a free company (`ConquestClub._guess`). So bring something else.

## Ground, walls, the fallen
- **Walls** (`FigurineZone.blocks`: pikes, thorn hedge, old pillars, bone heap) keep only the other side off a tile (`ConquestNav.shut`); arrows fly over. `ConquestAbilities._build` lays none that would
  leave somebody without a way (checked in the test), they go by themselves, and a Woodcutter cuts them down (`BREAK`). New code that moves somebody asks `nav.is_free(tile, side)`.
- **Other ground:** `follows` walks to who is hurt, `bursts` is a trap for all near, `at_end` when it falls down, `wide` reaches further than it lies.
- **The fallen** lie where they fell. A Crypt Sorcerer or the Bone Colossus uses them once (`eaten`): then nobody can raise them. Whom a Grave Digger or Grave Hound has hit is `laid`: neither works.
- **What meets what:** fire (`lights`, or a fire ability) on acid or mushrooms (`burns`) → a hot cloud for whoever brought the fire; the Ember Monk's mark bursts after enough fire; who is very cold cracks under
  a heavy hit; mud makes roots last a quarter longer; runes stop magic, not steel; a candle or the great seal makes called helpers weak. The book tells it (How to play).
- **Limits:** machines (`move_speed` 0) and false copies win nothing alone and go after `lasts` s; bone armor four layers, colossus and witch four times; the wyrm's place shakes 1.5 s before, and a stun in its wind-up stops it.

## What peoples and classes do together
Not more health, but something new on the board (`ConquestPowers`). Numbers, steps and easy words are in each bonus's file; each has `plan`: how it fights and what helps against it.

| Kingdom | hits are shared with the one beside him; a royal banner; the last ones close the ranks |
|---|---|
| **Wildfolk** | choose a prey and hunt it together; it bleeds; when it falls, all jump at the next |
| **Goblinkin** | harder the more of them are on one; wild when somebody falls; more come running |
| **Undead** | souls go into the nearest; two get up again; once all together |
| **Woodland** | roots grow where they hit; growth heals them; a grove comes up |
| **Forsaken** | pay blood for hard hits when hurt; faster when one of them falls; two fight on when they should fall |
| **Elemental** | burn and chill; steam, jumping sparks, broken ice when they meet; ice and fire fall by turns |
| **Ancient** | a relic fills and makes one ability much stronger; old stones wake |
| Warriors | every few hits a great one |
| Guardians | take hits for the weak; lock shields |
| Archers | shoot together at one |
| Assassins | after a kill on to the next |
| Cavalry | charge at once; push aside, trample |
| Spearmen | stop whoever comes near |
| Healers | save who is nearly dead |
| Supports | small flags |
| Controllers | mud under the enemy |
| Summoners | stronger helpers |
| Commanders | point at one: all go for it |
| Monsters | go wild when badly hurt |

The first four ways to stand still give small numbers only; for the Free Company and the Sworn Allies see above.

## The figurines
120 (27 common, 27 uncommon, 25 rare, 20 epic, 14 legendary, 7 mythic), and six that are only called in a fight (bones, a grave guard, a spider, a shade, a straw doll, a ballista). Every screen counts them itself. Rarity gives the points: common 1 (wood), uncommon 2 (bone), rare 3 (iron), epic 4 (silver),
legendary 5 (gold), mythic 7 (relic); legendary and mythic once in an army. Eight peoples (`FigurineData.FACTIONS`; some belong to two), twelve classes.
Bonuses at 2 / 4 / 6 different ones (`FigurineSynergy`), two of the same count once (`duplicates_count`), and four for how they stand.
**Balance:** `tools/conquest_balance.gd -- [fights] [tune] [short] [numbers]` lets thousands of armies fight and prints the share of wins by figurine, rarity, bonus, people,
kind of army and skill, and who should beat whom (spears and riders, watchmen and assassins, grave diggers and undead...). `numbers` writes damage, healing, damage kept off others, uses, time held, time
lived, got up and worth per point of everybody to `docs/conquest_report.md`. `tune` writes `tools/conquest_tuning.json`, then run the builder with `-- force`. But look at the fights, too.

## Seeing what belongs together
As in TFT, in our own look: every people, class and way to stand has a coat of arms (`emblems.png`, `ARMS` in the art tool, same order as `FigurineArt.EMBLEMS`; a new bonus needs one).
- **In the box** each figurine shows his: beating gold = with him a step is full now, bright = he adds to one begun, dark = nothing yet, or his like stands there already (`ConquestPairs.gain`).
- **The screen** (`ConquestScreen`): three parts with brass between them, all words in the medieval font (`pen`, `FigurineArt.write`; never Silkscreen, never all capitals). Left the box, its tabs, the coats of arms of the peoples (a click: only that people) and the parchment card; in the middle the board; right the army's points, a list of who is in it (click: another of him, right click: one off) and the bonuses. Words on the card shrink until they fit (`write_rest`; the conquest test looks at every card).
- **Sorting** the box and the army list: points, people, class, name, fits (who brings a bonus first), with headings (`FigurineSort.heading`); the same again turns it round (`FigurineSort`, also on the book's army page).
- **The list on the right:** rim of iron, bronze, silver, gold by step, and a mark for each figurine it takes, with gaps at the steps. Those reached first, then the nearly full.
- **Pointing at a figurine** (or holding him) lights up everybody who shares something with him, their coats of arms over their heads, and the marks he would add beat in the list. Holding him, tiles where standing would give a bonus are gold.
- **Pointing at a bonus** lights up who makes it up; a click shows only those in the box. A bonus that comes together rings and shines (`ConquestBoardView.cheer`).
- In the fight both armies' bonuses stand in a row as coats of arms. The book and the carver's shop show them too.

## Seeing what happens
- Each ability has a picture (`FigurineAbility.look`, `ConquestSpells.LOOKS`, `spells.png`) and a sound. Common ones: their name over the head. Epic and up: name and ability across the top of the board. Night and ash darken it.
- Changed ground lies on the tiles, edged blue or red by whose it is. Signs over the head: four at most, the important ones first.
- When a people or class does something, its coat of arms jumps up there, shines beside the army's list, and its name comes in at the side (each at most every 6 s).
- **The book:** WHAT IT CAN DO on a figurine's page: the ability at work on a small board (a real fight, `ConquestDemo`), its numbers, good and bad, who goes well with it, whom to look out for. Bonuses: WATCH IT and WHO BELONGS TO IT.
- **At the tables** the little figures show it too: ground, bursts, sparks, night. Players talk about what weighs most (`ConquestTableGame._news`: raised dead, roots, a stopped charge, a figurine never seen).

## The hunter's collection
`Player.figurines`. Everybody begins with the same twelve, once (`give_starter`; a hunter from an older save gets them on loading). They are no
items: they take no room in the bag. **Every way to get one is `box.add(id, n, how, day)`** (`how`: starter, bought, traded; quest, chest, dungeon, boss,
gift are ready for use): it writes the story and shows the notice. `take` gives one away for good; a match only lends (`lend`, `give_back`).
Up to 12 armies with names; `problems(i)` says what is wrong, for example after selling one that stood in it.
**For testing** (`all_figurines` in `data/conquest/rules.tres`, on now) every hunter has all figurines, 3 of each, the once-only ones 1 (`lend_all`): to play with, not to sell or swap (`mine()`), and not saved. Switch it off for the real game.
**The book:** menu page CROWN & CONQUEST, or F at a free table. Collection (filters, names, favourites), Armies, Bonuses, Matches, How to play.

## The town
- **Profiles** `data/conquest/folk/` (`FOLK` in the data builder): skill (beginner to master), interest, temper, taste, favourites, whether he trades.
- **Boxes** are filled once by skill (`box_size`, `box_odds`) and saved. An army comes only from its owner's box. Skill never changes numbers: it means more
  armies thought of (`TRIES`), better places (`PLACES`); From intermediate on they see which abilities go together (`ConquestLore`, `EYE`) and that somebody must heal, hold and watch; experts and masters try armies out at dawn on a thread (`practised`; not on the web) and remember what classes and peoples a
  hunter used last time (`COUNTERS`: classes and single figurines). They never see the army he is setting up.
- **A match in a talk:** anywhere, at any hour, also while he works (Manny): `answer()` (no only if he hates the hunter, lies in bed or sits in a game) → `play()` → `settle()` (records, friendship: `match`, `match_won`,
  `match_first`, `match_first_master` in docs/relationships.md) → `after_words()`. Leaving in the middle is a loss.
- **Ansel the carver** (`CARVER`) sells from his counter in the tavern and sleeps in its back room. 8 kinds, 4 of them new every 3 days, saved. Prices 25 / 80 / 240 / 650 / 1800 / 5000;
  he pays 35%, less than the best discount, so nothing can be earned by buying and selling.
- **New figurines reach the town by trade only:** boxes are never filled again. The carver's stock changes; at dawn up to two townsfolk buy from it with their own gold (`_they_buy`: new to them, and good with what they
  have), and now and then two of them swap spare ones (`_they_swap`).
- **Trading:** `judge()`: his own are worth more to him, his favourites he keeps (close friends may ask), he always keeps enough for an army.
- **At the tables:** any furniture with the use `&"conquest"` (three in the tavern, craftable at the workbench). **Among themselves they play in the tavern only** (`place_for`). In free hours two agree, the table is
  theirs, they sit, set up, play and talk about what really happens. Little figures show the true match; F looks on. Nobody near: the same steps, played in bundles.
  Night, a table taken away or no way there: it is called off and counts for nothing.
- Gossip about matches is in `TownMinds.small_talk`; all words are `S["conquest"]` in `tools/make_town_speech.py`.

## Two hunters (co-op)
F beside another hunter, wherever they stand (`HunterTalk`, the talk screen of the townsfolk): LET'S PLAY; he answers there or on the plate at the top. Also PLAY TOGETHER in the menu: PLAY CROWN & CONQUEST beside a name, WATCH for a match going on. The host keeps both armies to himself until both are ready, checks
them against his copy of each box, adds his own dice, and works the match out; the PCs play the same one along. 90 s to set up. Leaving loses; a lost line doesn't.
**In the world** (`DuelStage`, one on every PC, `game/conquest/town/duel_stage.gd`): a table with the board appears between the two (the host looks for
free ground, `find_room`; "stage" / "unstage"). They walk to its ends (`Player.lead_to`), or appear there if they were far away and go back
afterwards, and face each other in combat stance. The little figures fight on the table (`duel_table.png`, a picture of its own by
`tools/make_duel_table.py`; its hexagons are `DuelStage.FIELD`). **A hunter never talks by himself** (Manny): only townsfolk at such a table say
something (`_talks`; `data/conquest/duel_banter.json`: by what happens in the fight; the first line is the speaker's, the second the
answer, said only if he who answers is a townsman, too; `{foe}`, `{unit}`). The words follow the match's own clock and dice, so every PC shows
the same ones; on the board's screen they stand on the parchment at the lower left.
**The parchment is a chat box, too** (co-op): Enter or a click opens a line and the emotes (`ConquestScreen.write_line`, `can_chat`), it is said through
`ChatBox`, so it also stands over his head and in the ordinary chat; `_all_words` puts both together. F says "Ready" (Enter only without co-op).
F beside one of the two: "Let me watch!" (live, and the next match, too) and "Who is winning?". Who joins later is told by `ConquestDuels.welcome`.
Guests ask the host for matches with townsfolk and for every deal, too (`Coop.ask(&"club")`).

## More than two (co-op)
`ConquestBook.Mode`: one against one, two against two, three or four each alone. "Let's play it with more people" in the talk with a hunter, or
PLAY CROWN & CONQUEST in the menu, opens the lobby (`DuelLobby`): the kind of game, then who sits where: other hunters, or a townsman he chooses
(awake, not at a table, not hostile, and he plays the game at all). **At least two hunters play; alone with the townsfolk it is one against one, by
talking.** Every hunter must say yes; the host checks it all again (`ConquestDuels._may`).
- **Seats and sides**: a seat is a player (peer, or a townsman's id as String), a side is whoever fights together (`ConquestRules.teams`). In the fight
  `u.side` is friend or foe, `u.seat` whose army. On the screen `side` is his seat, `team(seat)` the side. Two armies on one side: each has its own
  bonuses, and what a side has as a whole (night, prey) is the better step of the two.
- **Rules**: `ConquestBook.rules_for(mode)`, from the group "Big battles" in `rules.tres`: board 13 x 12, armies of 25 points and 12 figurines, as in a duel, on 3 rows of 5. Each
  hunter has one small army beside his others (`FigurineBox.band`). `spots`: where each seat stands, turned by sixths of a circle, so whoever stand
  beside each other do so for every seat. One against one is unchanged, blow for blow.
- **Fair seats**: the dice choose who comes first where two are equal, and each side looks at the tiles in its own order (`ConquestNav`). Four sit in the
  corners: in a cross, left and right won far more often. After changes run `tools/conquest_many.gd -- 400`.
- The last side standing wins; when time is up the strongest. Places by who stood longest. Whoever leaves in the middle: his army fights on.
- He is always blue and sits at the bottom; the others red, green, yellow, his friend teal (`ConquestBoardView.palette`).
- In the world all of them stand round the table (`DuelStage.PLACES`); the host brings the townsfolk (`Townsman.stand_at`) and they go back afterwards.
- In the records each hunter against each of the others who wasn't on his side. Test: `python3 tests/run_duel_many_test.py` (three games).

**To try it alone**: the test board (F9) has a button for the kind of game: 1 against 1, or 3 or 4 each alone, against the computer.

## Still to come, ready for it
Figurines from quests, chests, dungeons and bosses (call `add`), tournaments and bets (`ConquestMatch` and `ConquestRecords` serve).

## A new figurine
A line in `UNITS` (and `ABILITIES`) of `tools/conquest_data_builder.gd` and in `WHO` / `HEADS` of `tools/make_conquest_art.py`, run both,
import. The builder keeps files that are there (designer edits); `-- force` writes all anew. Give its ability
`tags` (`ConquestLore.TAGS`) and a picture; the book, partners, counters and the townsfolk's armies follow from them. Most new abilities need no code. The art tool draws each figurine; `tools/make_conquest_spells.py` the
abilities (`LOOKS`) and the ground (`GROUND`).

## Pictures
Our own drawing (`tools/make_conquest_art.py`): small, big heads, thick dark outline, big weapons. `<id>.png` 16 frames of 60 x 40, feet on row
35, looking right; `<id>_carved.png` light and dark wood; `tiles.png`, `rim.png`, `cloth.png`, `fx.png`, `states.png`.
  **Team colours**: `<id>_team.png` holds only his cloth in greys (tunic, hood, shield, cape, horse cloth; a back cloth on animals, a
  band round trunks). The board and the tavern's tables paint it in the side's colour (`ConquestBoardView.paint_of`, `palette`: blue
  is you, red the other, teal a partner, green and yellow the rest) and lay it over him; in the box and the book he keeps his own
  clothes. A new body or head needs its cloth named in `BODY_CLOTH` / `HEAD_CLOTH` / `HEAD_BAND` in `make_conquest_art.py`.

## Leaving, and what is on the board
Esc (and F9) asks "Leave the game?" (`ConquestScreen.ask_to_leave`): Esc again or the gold button stays, F or "Leave" leaves. Against a
townsman or the computer the fight waits meanwhile; against another hunter it goes on. Once the match is over Esc leaves at once.
In the box a figurine that stands on the board has a green edge, green ground and a tag with how many of it stand there.
