# The town and its people

Code `game/town/`: `settlement.gd` (`Settlement`, group `settlement`, made by `main.gd`: people, stores, trade, needs),
`townsman.gd` (`Townsman`: one of them on his feet), `rumours.gd` (`Rumours`: what is told in the tavern), `town_grid.gd` (where they can walk), `town_plan.gd` (`TownPlan`: every
wall, street, building and yard of the first day), `town_field.gd` (the farmer's beds), `townsman_panel.gd` (the market screen),
`game/ui/menu/town_page.gd` (THE TOWN in the menu), `game/npc/woodcutter.gd`, `lamplighter.gd` and `herdsman.gd` (their work is real).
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
| Ansel | Figurine carver | tavern, back room | his counter in the tavern | figurines (docs/conquest.md) |
| Wat | Lumberjack | cabin | wood, kiln | logs, charcoal, sticks |
| Hodge | Herdsman | his house by the pens | the town's animals (docs/animals.md) | hay, eggs, milk, wool, meat, butter, cheese, young animals |
| Edmund | Carpenter | his workshop, new quarter | carpenter's bench | stools, chairs, tables, chests, bowls (Wat's timber) |
| Garrick | Guard | guardhouse by the south gate | practice ground, the four gates | the town's sleep |
| Edith | Tailor | her house, new quarter | loom, cutting table, spinning wheel | tunics, hoods, rugs; gambesons from autumn on (Hodge's wool) |
| Oswin | Stablemaster | his house, new quarter | the stable (`Stable`) | hay, leather; exercises his mare |
| Isolde | Jeweler | her house by the south pond | jeweler's bench | rings and amulets ([jewellery.md](jewellery.md)) |
| Barnaby | Watchman | the lower or upper bunk in Garrick's guardhouse | a bench in the sun, the gates | a few nuts and feathers he lay on |
| Wilkin | Cooper, once | wherever he falls | the tavern | sticks and mushrooms he woke up on |
| Lucan | Bard | cottage by the tavern | his desk; the tavern's rug | songs, scrolls, rumours |

**More than their trade** (`game/npc/`): `Guard` walks from gate to gate by day and makes a last round with a torch when the others go to bed (role `&"watch"`: the first hour of the night, three in the Long Dusk; `Guard.POSTS`).
`Stablemaster` now and then leads his grey mare Juniper (`TownMare`) out of a gate and back (`OUTINGS`; dry weather, never in the Long Dusk). `Bard` stands on the tavern's rug every evening (at a feast by the fire) and plays:
whoever is there has a better evening for it (happiness +5 instead of +3). `Woodcutter`, `Lamplighter` and `Herdsman` are the older ones.

**Barnaby** (`Idler`, 31 Dec 2026; Manny: "add lazy npc") is the watchman who sleeps: three hours longer in bed than the others (`Idler.sleeps_in`), slow on his feet (34 px/s), and his work is a seat in the sun, a post to lean on, or a walk to
Bart or Hodge. Wherever he comes to rest he dozes (`asleep`: zzz and a snore) until somebody talks to him (`talk.woken`). He is the one exception to "sleep only at night". In The Long Dusk he can't sleep and stands at the gates with a torch.
He isn't a joke only: he once kept watch for nine nights, and a string goes from the gate to his toe. The guardhouse's bunk bed (`bunk_bed`) has two places for him and Garrick.

**Wilkin** (`Drunkard`, 31 Dec 2026; Manny: "add a drunkard npc after, one who sleeps anywhere randomly") made the best barrels in the south, and now he empties them. He walks in loops, hiccups, and spends every evening in the tavern.
He has no bed: at night he goes to a place picked at random (`anywhere()`: the street, among the cabbages, behind a house, the floor of the tavern, the smithy, the granary or Hodge's house: `ROOFS`), falls down and snores, another place every night;
by day his legs give in, too, every minute or two. He turns over, talks in his sleep (`talk.asleep`), and F wakes him (`talk.woken`). In winter, a storm and the Long Dusk he stays under a roof. Not only a joke: he made the wheels of the seven carts, and
four never arrived. Asleep he is a picture (`wilkin_asleep.png`, four ways to lie, `tools/make_asleep_art.py`), told to guests with `tell_state`. Whoever dozes somewhere answers `is_dozing()`, `wake()`: he sees no thieves.

## Gibberish (`Gibberish`, `VoiceBank`, `data/town/voices.json`)
What stands over a townsman's head, and what he says on the talk screen, is spoken: whole sentences of an old tongue that nobody ever spoke, in the sound of English as it was about 1300 (rolled r's, "gh" in the throat, every e said, long
pure vowels). The first try, one worked-out sound for every syllable, sounded like a machine (Manny: "weird gibberish, have it medieval accent").
- `tools/make_voices.py` writes them: `SAY` (sentences by length and ending; a person gets some of them), `OWN` (what only he would say), `word()` (spelling -> old sounds). Kokoro speaks them, a free voice model run at home (Apache 2.0, no
  credits; where to get it stands in the tool). In voices.json: `voice` (whose voices are mixed), `slow`, `shift` (a bigger or a smaller throat), `shake`, `laugh`, `snores`. Then `tools/voice_builder.gd` packs them (`assets/audio/voices/<id>.res`).
- The game (`Gibberish.lines_of`) takes for each sentence on the screen a spoken one that is about as long and ends the same way (told, called out, asked), always the same for the same words. "laugh": his own laugh; "zzz": Barnaby and Wilkin snore.
- At most three at once, heard to 250 px, a murmur from inside a house. Bus `Voices`, a slider on the menu's Audio page. A slow talker's words also come slower on the talk screen (`speed`).
- **A new person**: a line in voices.json (no two the same: `tests/folk_test.gd`) and one in `OWN`.

## Songs (`Songs`, `data/town/songs.json`, designer-editable)
"Play me a song" in the talk with Lucan, one a day: it goes with the hunter for 15 minutes (`Player.song`, `Equipment.song`; the note over the meal's badge) and gives a little. He knows one from the start and makes the
others when the hunter has killed enough of a kind (`of`, `n`; its cousins of other seasons count), and one for each boss: **write one for every new boss**. Words are our own, two lines each. He also tells one rumour a
day for nothing, wherever he is (`Rumours.is_free`). The lute (`assets/audio/music/lute_*.ogg`) is worked out by `tools/make_lute.py`.

## The fields
Four plots within walls and fences, the barn and its yard: **docs/farm.md**. Scarecrows (`SCARECROWS`; the piece `scarecrow`): crows come down nowhere within `Home.SCARES` px of one (`Home.scared`).

## What they look like (`tools/make_townsfolk_art.py`)
Since 30 Dec 2026 they are made of pieces on the hunters' skeleton (docs/character.md "The townsfolk", `tools/make_rig_townsfolk.py`); what follows is how their heads, faces and beds are drawn. `still` (standing, for screens) and `abed` (asleep, bareheaded), pictures in
`assets/art/characters/townsfolk/`. The body and its movements are the paperdoll's; head, hair, beard and hat are a small solid model seen from eight
sides, the clothes the tunic and trousers in cloth of their own. To change someone or add one: a line in `PEOPLE` there (skin, hair, beard, hat, clothes,
`apron` / `robe` / `vest`, `back`, `wide`, `tall`), run it, then `--import`. Run it again when `body_*`, `chest_*` or `feet_*` change. No PixelLab needed.
**Drawn by hand** (all twenty): a turnaround sheet from OpenArt (`assets/art/characters/townsfolk/source/<id>_turnaround.png`, one image, 10-12 credits; prompts in SOURCE.md there) is the model. The head from eight sides: Osric's in letters (`HEADS` in `tools/townsfolk_heads.py`), the others' cut out of the sheet by `tools/cut_townsfolk.py` and worked over there (`source/<id>_drawn.png`). The clothes are drawn in letters for all (`CLOTHES`: `views`, `ink`; `arms`, `mantle`, `legs`, `wrap`, `boots`), and `make_townsfolk_art.py` (`drawn=`, `dress()`; `robe`, `apron`, `cloak`, `hem`, `back`, `wide`, `tall`) puts them on the knight's own animations. `PORTRAITS` cuts the 44 x 44 face for the talk screen and the Folk page, `EYES` sets the eyes in it (`TownsmanData.portrait`, `epithet`, `age`, `evenings`). **The same art style as the knight, always**: eyes a dark dash with the iris under it (no whites), pale quiet colours, few shades, a tinted dark outline; put the new one beside him and compare before showing it. **Clothes of about 1300**: coif, hood, tunic with a round neck, hose, leg wraps, turned shoes; no collars, lapels, buttons in rows, hat bands, trousers with turn-ups or soled boots, no chef's or wizard's hats.
**A voice of his own**: `voices` in speech.json: greetings, answers, thanks, thoughts by season, lines to himself; what is missing falls back to everybody's words (`TownMinds.said_by`). Osric's is in `tools/make_town_speech.py`, the others' in `tools/town_voices.py` and (the six of the new quarter) `tools/town_voices_2.py` (one line a kind). Write a person, not jokes: what he cares for, what he fears, what he comes back to.
**He and she**: `TownsmanData.woman` (Rowan, Jocelin, Edith, Isolde). In speech.json `{whe}`, `{whim}`, `{whis}` are for {w} and `{she}`, `{shim}`, `{shis}` for {s}; in the menus `data.say("He makes")`. Never write "he" of somebody who is filled in.

Who they are (Manny's sheets): Osric 48, farmer, straw hat over a coif, olive; Perrin 57, quiet fisherman, slate-blue hood, rope belt, creel; Godric 43, stern smith, tied black hair, plaited beard, bare arms, leather apron; Hob 35,
cheerful miner, red mop, leather cap with a candle, gap in his teeth, short; Rowan 29, the tracker, a woman, auburn curls, fur collar, green cloak, quiver; Aldous 64, strange scholar, long grey hair, violet robe and crooked cap, bottles; Bart 41, round
cook, bald on top, great moustache, stained apron; Jocelin 36, merchant, a woman, coiled plaits, gold fillet, veil, burgundy gown; Ansel 24, shy carver, blond mop, leather apron with knives; Tam 52, lamplighter, tall, greying, charcoal coat with a
yellow lining, lantern; Wat 39, jolly woodcutter, ginger beard, bear's fur; Hodge 31, gentle herdsman, brown curls, green cap with a feather, fleece;
Edmund 46, patient carpenter, salt-and-pepper hair, trimmed beard, dark apron, mallet; Garrick 44, retired soldier, scar, grey temples, mail and a muted blue tabard, round shield on his back; Edith 34, tailor, a woman, chestnut plait under a kerchief,
sage gown, embroidered bodice, shears; Oswin 28, stablemaster, wavy brown mop, red neckerchief, mustard tunic, leather jerkin; Isolde 38, jeweler, a woman, black hair with a silver streak, teal gown, gold; Lucan 26, bard, auburn locks, feathered cap,
burgundy tunic, green cloak over one shoulder, lute on his back.
The town page shows the one selected.

## Old ties ("pairs" in speech.json, `PAIRS` in `tools/town_voices.py`)
What has always been between two of them, on top of the `bonds` that grow and fade: `keep` is how high or low their bond can ever go, `is` what the one is to the other (the Folk page shows their faces once the player is their friend; point at one to read it), `talks` / `idle` / `deals` what they say to each other,
`says` what each tells the hunter of the other, and `does` what comes of it when they meet (`TownMinds._of_old`; the errand "pair", at most every seven minutes a pair):
- `swap` Osric and Hodge: best friends, crops and feed for milk, eggs, wool; no coin;
- `tavern` Hob and Wat: drinking friends and rivals; most mornings they settle to go together;
- `quarrel` Godric and Hob (ore, and how much mud is in it), Bart and Jocelin (haggling over every coin; `deals` replaces the common words of a sale half the time), Tam and Aldous (is the Long Dusk alive, or is it fog? never above 60);
- `tales` Rowan and Perrin (few words), Rowan and Aldous (his book of monsters), Ansel and Rowan (he admires her): both are the happier, and each knows what the other has seen;
- `lesson` Godric and Ansel: master and pupil; the pupil is the happier for it.
- of the six who came later (`tools/town_voices_2.py`): Edmund and Wat (timber, tavern), Edmund and Ansel (lesson), Garrick with Godric and Tam (old friends), Garrick and Rowan (what is out there), Edith with Hodge (wool) and Jocelin (cloth), Oswin with Hodge and
  Rowan (friends) and Osric (feed), Isolde with Hob (gems), Godric (gold wire), Aldous (what stones can do) and Jocelin (a fight over every coin), Lucan with Bart, Hob and Wat (tavern) and Rowan (nine words, forty verses).
Give a new townsman one or two.

## The day and the year (`Routine`, **`data/town/routine.json`**, designer-editable)
Wake and eat at home (dawn) -> work -> noon meal -> work -> a job done together -> market (what he made goes to the stores and the stalls) -> the evening as he likes -> home (the last hour before night) -> bed. (Manny's schedule: a spring day's 16 hours are 90 minutes each, from 6 in the morning.) How long each part is depends on the season
(and on GameClock's day, dusk and night):
| | Morning | Noon | Together | Evening | Feast |
|---|---|---|---|---|---|
| Spring | 1 h at home | at home | sowing | 2 h | May Day (day 7) |
| Summer | up with the light | on the benches | haymaking | 2 h | Midsummer (day 7) |
| Autumn | 1 h | at home | the harvest, 2 h | 2 h | Harvest Home (day 12) |
| Winter | 2 h | at home | firewood | 2 h | Yule (day 7) |
| Long Dusk | 2 h | at home | watch at the gates, with torches | 2 h | none |

`work` gives a person other jobs in a season ("own" = his usual one): Osric ploughs, waters, reaps, then shovels snow and counts the
stores; Aldous gathers herbs in spring and summer; Perrin fishes the village pond in winter; Jocelin moves from the stall to her shop;
Rowan stays inside in the Long Dusk. The cook bakes from dawn. Storms keep those who work outside at home; rain moves a feast to the tavern.
An hour's work is `Settlement.work(p)` (also counted at noon and for the job together): the next line of `TownsmanData.makes`
`{item, count, needs, seasons}`, times `productivity()` (mood, tools, `season_yield`). A new spot must be within reach: the smoke test checks.

## The evening (`Settlement.evening_odds`, `choice`)
Each hour of leisure everyone but the cook throws for what he does: tavern 35, home 30, talk by the bonfire (`social`) 15, the merchant (`shop`) 10,
a walk (`stroll`) 10. Bent by:
- **his nature** (`TownsmanData.outgoing`, 0..1): Bart .9, Hob .85, Wat .8, Godric .7, Jocelin .7, Osric .6, Ansel .45, Tam .4, Hodge .4, Rowan .25, Aldous .2, Perrin .1;
- mood (low: rather the tavern), tiredness (rather home), needs (tools or a luxury missing: the merchant), purse (no gold: no tavern, no shopping);
- rain or snow (nobody stands or walks about) and the season (`EVENINGS`): spring and summer out of doors, autumn gatherings, winter the tavern, the Long Dusk
  only lit houses.

`_leisure` is what it does for them: the tavern gives mood and strength for `DRINK` (2) and, if hungry, `SUPPER` (3) gold, paid to the cook, who buys his
makings from the others and the merchant. `Person.energy` falls with work (and a little of his output with it), and is whole again at dawn. Three evenings on end
not to his liking and he misses company (the quiet ones like it at home).

## The tavern
They sit, a mug before them (`Townsman._drink`), and Bart goes round with the ale (`serve`). Bart sells dishes to fight on (`ItemData.meal`: roast boar, stew, pies,
pottage). **Rumours**: F at someone in the tavern of an evening, click the mug (3 gold): once an evening each he tells something true: a newly buried chest (its X
appears on the map), a den of one of the season's two rarest beasts (a red skull on the maps; the beasts are really there; gone when cleared or after 3 days), a
rare fish of Duskmere and its hour, or what the merchant pays well for. There are no quests yet; a den is the nearest thing.

## Signs
`TownSigns` (`town_signs.gd`): a board with the building's name (`TownPlan.BUILDINGS` "name") over every door, posts at the yards (`POSTS`).

## Talk and time off
- `TownTalk` (`game/town/town_talk.gd`, child of Settlement): two who stand or sit near each other (same room) fall to talking,
  turn to each other and speak in turn. They greet in passing, mutter at work, call to the player who comes near, protest when he
  swings at them, snore. **All words are in `data/town/talk.json`**: `chats` (`who`: two ids or "any"; `lines`: [speaker 0/1, words,
  the other's picture at the end]; optional `season`, `weather` rain / snow / fog / storm, `time` morning / day / dusk (one or several), `feast`, `place` a
  building), `solo` per person, `greet_*`, `answer`, `player`, `ouch`, `tavern_self`, `home_self`, `social_self`, `shop_self`, `stroll_self`, `meal_self`, `feast_self`, `together` by season and the weathers. `{0}` / `{1}` are the two names. **Keep them medieval** (feast days, the reeve, pilgrims,
  thee and thou; nothing modern). At most
  62 letters a line (two lines in the bubble). Pictures: `SpeechBubble.EMOTES`. A finished talk cheers both a little.
- `Townsman.pastimes()`: what he may **sensibly** do besides working (Manny: their actions must be logical). After 45-95 s of work a
  short break: business with someone he deals with (`BUSINESS`: the miner brings the smith ore, the hunter the cook meat), a seat out of
  doors when it is dry and not cold, under a roof in the rain, a drink at the well after work outside, the bonfire only in the cold
  and when it burns, a stretch after heavy work. In the tavern the keg or the hearth. **Nobody sleeps but at night, in his own bed.**
  Words fit too: greetings by the hour (`greet_morning` / `_day` / `_dusk`), trade talk only at work, the weather only out of doors.
- Co-op: only the host decides; `say` tells the others.

## The plan
A village that grew (Manny: "I want it to feel natural"): no two houses in line, winding lanes (`TownPlan.STREETS`: half width, then points), uneven pens and
fields (`cut`: corners left out, `TownPlan.ring`), greens with the village's own trees (`TownPlan.TREES`, meta `town`: Fort leaves those standing), small rocks,
weeds and shrubs by chance (`_plant` in `tools/town_layout.gd`). In `YARD` stands only what somebody uses: don't fill the lanes with barrels again. The spacing: (a front on y F, the lane at F + 2.6, the next backs at F + 5: their walls hide the tile behind them). High Street
winds from the west gate past the tavern to the square and the east gate, the avenue comes from the north gate, his lane runs to the south gate. West of the
avenue: miner, lamplighter, apothecary, hunter's lodge, tavern, farmstead, granary, the fields. East of it: smithy, fisherman, herdsman, his own house, the
square, trading post, woodcutter, the market. **The new quarter** lies south of it all, round the south pond (the wall stood at y 142 before; it is at 166 now, and the Withywater
was moved a little south for it): tailor, stablemaster, guardhouse, carpenter, the practice ground by the south gate, and the jeweler beyond the pond by the old oak. The bard's cottage stands behind the tavern. The quarry, the pens (`TownPlan.PENS`) and the village pond lie in the north. Every house
is at least `CLEAR` (4) tiles from the log walls; the smoke test checks it.

**Every house is its owner's** (VERSION 9; Manny: "every house unique"): `TownPlan.BUILDINGS` gives each its own walls ("look"), "roof", plan ("wing" for an L), "things" inside and
pieces "out" in its "yard": the smith's forge stands under a stone roof beside his house, with anvil, trough, grindstone and coal; Wat has his saw and wood; Perrin nets, traps and
drying fish; Hob a turf roof and his ore; Osric the long thatched farmstead; the granary stands on stone feet; Rowan hides and antlers; the apothecary's house is an L with herb
beds and roses; Tam pours candles; the tavern has an upper floor of logs, benches and ale outside; Jocelin an awning over his goods; Edmund works under canvas; Garrick's guardhouse has
the town bell; Edith dyes cloth; Isolde lives over her shop in cut stone. No two may be alike: the smoke test checks it. `grounds_of(id)` = house and yard, `owner_at(tile)` = whose
that is, `rect_of` with the wing. What stands in a doorway or shuts off a bed keeps somebody out at night: leave a way through.
**The wall follows the ground** (`OUTLINE`, corner after corner; `wall_cells()`, sixteen towers): no long straight sides.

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
- **Add someone**: a `.tres` in `data/town/` (`FOLK` in `tools/quarter_data_builder.gd` shows all fields), a building with bed, lamp, chest and door, a figure and portrait, a relationship profile, a Conquest profile, a voice, friends and dreams (`M` in `make_town_speech.py`), an old tie or two, solo lines, `Townsman.BUSINESS`; jobs in `routine.json` if the year changes his work.
- Co-op: the host's town is the real one. Events `folk` (where they are), `town` (what is theirs), `talk`, `say`, `trade`, `rumour`, `rumours`.
- Tests: `Settlement.at_work = false` gives everyone the day off; `pass_hour(h)` runs an hour's economy.

## Minds
`TownMinds` (`game/town/town_minds.gd`, child of Settlement; Manny: "I want them to have their own will and minds"). Each `Person` has `bonds` (0-100 to each
other), `memory` (the last ten things that befell him or were told him), a `dream` he saves for, a `plan` for his evening, a `wish`.
- **Will**: when a break from work comes (`Townsman._break`), `wants()` weighs what presses him: food, makings he lacks (he walks to whoever sells them), wares
  someone can use, a tool to mend at the smithy, a hungry friend to feed, a visit, an invitation to the tavern (kept: `Settlement.choice`), peace with a rival.
  He goes there (`errand`), follows if the other has moved, and they talk. The deal is done (`strike`) at the line marked `*`: goods and coin really change hands.
- **Talk**: `data/town/speech.json`, written by `tools/make_town_speech.py` (edit there: `a:` / `b:` lines, `{goods}`, `{pay}`, `{w}`...). `small_talk` is of their own
  lives: how he fares (the truth: `state`), tales from memory that pass from mouth to mouth. The jokes in `talk.json` fill the rest.
- **Dreams** cost real coin at market and make him work a little better. The smith mends everybody's tools for coin; the tithe helps the poor trades.
- **The hunter**: F talks to him (Talking, below); `wish` = things he pays well for. Now and then one walks up to him by himself (`_seek_hunter`), to ask, to tell, or with a present. Kills, knock-outs and blows are talked about.
- **Talking** (`Conversation`, `game/town/conversation.gd`, group `conversation`): F at a townsman brings the view close; his words stand at the bottom, the
  player's choices on the right (`choices()`: a favour, what he wishes for, buy and sell, how are you, about yourself, news, a drink, a gift, goodbye; only what
  fits him now). Mouse, W/S + F, 1-9; Esc leaves. While it is open `Player.talking` keeps the player still. `TownsmanPanel` is the **market screen**: the whole screen, a
  `MenuPage` drawn with the menu's own plates, gilded frame (`UiFrame.gilded`), banner and key caps (**new screens look like this, not like another game**): kinds of things and a word to look for on the left, a card for each thing, Buy / Sell (only the merchant buys) and the order
  below. A click opens the trade box (how many, the sum, the button), a right click trades one. W A S D, F, Q / E, Esc. New things to
  say to someone: a line in `choices()`, an answer in `choose()`, the words in `make_town_speech.py` (`talk`, `you`).
- **Easy English** (Manny's rule): not everybody's first language is English. Short sentences, everyday words, "you" and never "thou", one plain joke at a time,
  no idioms. The jokes in `talk.json` are written by `tools/make_town_talk.py`; edit there.
- **Font**: speech, signs, epitaphs and what is personal in the panel are in Grenze Gotisch (`assets/fonts/grenze_gotisch.woff2`, OFL), in capitals and small letters:
  never write speech in capitals. Numbers, item names and the rest of the UI stay in Silkscreen.

## What they think of the player
See [relationships.md](relationships.md).

## The Tipsy Stag (TownPlan.VERSION 5)
23 x 14 tiles on High Street, the heart of the evenings: hearth and long tables left, three tables for Crown & Conquest right with Ansel's counter over them, two back rooms' worth of beds behind the wall.
The hunter's lodge made room for it and stands now between the smithy and the hunter's house; where it was is the bard's cottage now. An older save gets the new town on
loading: what lay in the town's chests goes into the new ones, what he had built in the town himself comes back as pieces in his chests (`Home.load_state`).

## Room for each other, and a word with them
- Nobody stands in anybody: `Townsman.BODY` is the ground between two (14 px beside, 9 px before each other). Whoever goes somewhere ends beside those who
  stand or are going there (`TownGrid.way`, `taken`), goes round whoever is in his way (`_step_round`), and steps aside when he stands in somebody
  (`_make_room`; at his work he stays). In a narrow door, after 2.5 s, two squeeze past each other. Only where a hunter can see it; hunters count, too.
- F talks to the one the hunter faces (`Settlement.faced`), on his feet or in his seat, before it does anything with the bench or whatever else is near.
- A `SpeechBubble` that would cover a hunter slides to the side and turns clear.
- Heads: `seat` in `tools/make_townsfolk_art.py` puts every head drawn by hand where the knight's is and brings the chin down to the collar; `throat` fills
  in the neck; `NUDGE` for those a feather or a tail of hair leads astray.
