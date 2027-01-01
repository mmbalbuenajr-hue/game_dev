# The peoples of the forest

Manny, 31 Dec 2026: seven peoples, each with its own land, hordes, camps and leaders, danger that grows with the way from the town, and bosses "memorable and huge, detailed, bigger than
the trees if needed". All on the goblins' stage and brain (docs/goblins.md: read that first); the goblins themselves stay as they were.

| People (`MonsterData.faction`) | Kinds, weak to strong | Leader of a large camp | Giant |
|---|---|---|---|
| goblins | Scout, Grunt, Spearman, Archer, Shieldbearer, Assassin, Shaman, Brute, *Hobgoblin Captain* | Warchief | |
| dead | Restless Skeleton, Skeleton Archer, Rotting Corpse, Forest Wraith, Skeleton Knight, Necromancer | *Undead Champion* | The Forgotten Knight (old graveyard) |
| spiders | Spiderling, Woodland, Venom, Webspinner, Armored | *Giant Venom Spider* | The Broodmother |
| nature | Rootling, Thornling, Spore Crawler, Corrupted Bloom, Bramble Beast, Corrupted Treant | *Corrupted Guardian* | The Ancient Treant |
| beasts | Boar, Wolf, Dire Wolf, Grizzly (boar and bear only mind who comes close: small `aggro_radius`) | *The Alpha* | The Ancient Grizzly |
| orcs | Warrior, War Boar, Berserker, Shieldguard, Shaman, Ogre, Forest Troll | *Orc Warlord* | The Orc Overlord |
| mire | Hopper, Blood Leech, Spearman, Shaman, Venom Toad, River Stalker (*The Old Stalker*), Brute | *Mireborn Chieftain* | The Drowned King, The Ancient Shellback |

*Slanted*: `is_boss`, a name bar of their own, but of common size.

## Where things are
| | |
|---|---|
| Numbers of every kind | `data/monsters/<id>.tres`, first made by `tools/faction_builder.gd` (`-- again <people or file>` writes anew; `-- again bands`) |
| Two-legged bodies | painted sheets `assets/art/monsters/<people>/source/` -> `tools/make_bodies.py` -> pieces; moves `tools/make_moves_of.py` (`python3 tools/make_moves_of.py <people>`) -> `moves.json` + `moves.poses` |
| Animals | `WildRig` on the mounts' skeleton (`BeastRig`, `BeastGait`); cut by `tools/make_wild.py`; what they do with teeth and claws is `WildRig._act` |
| Spiders | `BugRig`: body painted, eight legs of three pieces worked out in 3D each time; `tools/make_bugs.py` |
| Bloom, leech, egg | `BloomRig`, `LeechRig`, `EggRig` |
| Their clips | `WildMoves` (a table: how long, when it strikes, when off the ground) |
| Giants | `game/monsters/bosses/`: `Giant` (sleeps, wakes, three phases with `opens`, steps shake the ground), one script each |
| Voices | `tools/make_monster_sfx.py` |
| Look at one | `tools/clip_strip.gd -- <file> [facing or all] [clips]` |

`MonsterData.bulk`: 0 small, 1 big (two by two squares), 2 giant (own stage, `GoblinStage.giants`, 400 px squares, twice as fine as the world). A giant walks through trees and breaks them (`Harvesting.trample`), the
view opens for it (`CameraZoom.giant`), it is seen through where the hunter stands behind it.

## Whose land, how dangerous
`Territory` (`data/world/territories.json`, the same on every PC): `zone(tile)` 0 the town .. 4 the deadly forest, by distance, but its borders wander and roads are safer; `people(tile)`: patches about 100 tiles wide drawn by
lot, by zone (orcs only from zone 3), the graveyard is the dead's, and most banks are the Mireborn's. No level scaling. **Ask `Territory` before anything is put into the wild.** Whose land it is shows by what lies there
(`WildsGen.TRACES`), under the name on the minimap, and by who goes alone (`GoblinHordes.STRAYS`; one in five is an animal).
Seasons change nothing here; night and rain do: `GoblinBand.night`, `rain` (the dead by night, the Mireborn in rain).

## Hordes
`GoblinBand` (`data/monsters/goblins/bands/`): `faction`, `zones`, kinds with least and most. Zone 1: 3 to 6; zone 4: up to 25. Their pictures are loaded one at a time before they come (`GoblinMoves.fetch`).
Peoples that hate each other (`hates` in the json) fight when they meet and no hunter is near (`Goblin._feuds`); who falls then leaves nothing.

## Camps
`GoblinCamp.sites()`: about 80, each with `of`, `tier` 1..5, `plan`, eight sorts of pieces a people (`PREFIX`_tent, _lean, _totem, _tower, _wall, _pot, _loot, _cage; cut by `tools/make_goblin_camp_art.py`). `GoblinCamps.state_of`:
OCCUPIED -> ALERTED (one saw him) -> ENGAGED (from tier 4 on more run out, once) -> the leader comes out -> CLEARED -> ABANDONED -> others move in after 1 to 3 days (a giant after 6), only while nobody is within 1500 px. Saved.
Plunder: the common heap (`PLUNDER`), the people's own things (`OWN`), blood shards from tier 4.
A giant's lair is such a camp with `boss`; a rumour in the tavern puts it on the map (`heard_of`).

## Lairlands

The forest round a giant's lair is his, and says so long before he is seen (`Lairland`, `game/world/lairland.gd`): from about 130 tiles away (the
Forgotten Knight's 62) it turns, a little at first; from 40 tiles on all of it is his. How far each spot has turned is worked out once by
`tools/lair_map_builder.gd` into `data/world/lairlands.res` (an Image: which land, how much, in what clumps): bays and tongues, patches that have run ahead, more
along the water, less along roads, nothing in the old map round the town. **Run it again after changing where lairs or rivers are.** `Lairland.at(tile)` gives
`[giant, 0..1]`, `depth(tile)` 0..3, from any thread. Trees and ground turn in the same clumps; the green goes pale before the ground does.

| Giant | Land | Trees and things | In the air |
|---|---|---|---|
| Broodmother | The White Wood | cobwebs, then cocoons, then whole trees spun in | threads |
| Ancient Treant | The Weeping Grove | leaves turn purple, trunks split, roots | spores |
| Ancient Grizzly | The Old Valley | old pines with claw marks, snapped giants, torn logs | needles |
| Shellback | The Mossback Fen | willows, moss curtains, stilt roots | midges |
| Drowned King | The Drowned Shore | waterweed, bleached and barnacled trees, wrecks | mist |
| Orc Overlord | The Black Field | scorched, burnt, hung with shields and skulls | ash, embers |
| Forgotten Knight | The Silent Rows | yews, silver birches, crows, a tree grown round a statue | cold lights |

- `WildsGen` puts his trees (eight, `land_<id>_tree_1..8`, each at home at a stage: `Lairland.STAGES`; memorable ones seldom, `RARE`) and things (`land_<id>_1..8`) instead of common ones; common grass gives way (`bare`), and what
  still grows takes on his color (`tinted`). Trees can be felled and grow back, rocks mined, bushes cut like all others.
- The ground: `lairland()` in `ground.gdshader`, patches of `lairs/grounds.png`; under snow only a hint of it.
- `LairAir` (made by Main): what is in the air, sounds far off (louder and oftener nearer), the light's color (`DayNight`), the land's name when he comes in.
- **The deeper, the more and the stronger** (`GoblinHordes.deep`, `danger`, `more`): more hordes, bigger and closer together, kinds that elsewhere live farther out,
  more elites, everybody harder (`Elites.lift(data, elite, depth)`: "Hardened", "Dread"; elite and depth travel as one number, `Elites.code`).
- Each land also has low growth (`_low_1..6`), patches that lie on the ground (`_flat_1..6`, webs, pools, ash, bones: no footprint) and what closes off a clearing
  (`_edge_1..4`). Most pictures have a second look (`_b`); camp pieces have `_b` and `_c` (`tools/make_camp_variants.py`, `Seasons.kinds_of`).
- **Nothing in rows** (Manny): a camp's fence and an arena's rim never repeat one picture at even steps. `GoblinCamp._ring` lets the rim wander, mixes edges, trees, things and
  low growth, leaves gaps and lets the forest go on behind it; `_lay` turns and drops pieces. `tests/factions_test.gd` looks for stairs.
- **The old forest** ("deep", `Lairland.wild(tile)` 0..1, the alpha of `lairlands.res`): also where no giant lives the forest gets older, darker and closer the farther out: old trees
  (`land_deep_tree_5..8`), undergrowth, litter, less blossom. `WildsGen._warn` leaves signs of what is ahead on the way.
- His place is an arena (`GoblinCamp.ARENA`, 60 x 40 tiles), found where neither water nor road crosses it; the graveyard has its `COURT`.
- His people go there (`Territory.people`) and any camp there is theirs. The maps show the land's name (`Lairland.name_at`).
- Pictures: `tools/make_lair_art.py` (OpenArt sheets, `assets/art/environment/lairs/SOURCE.md`), then `make_forest_catalog.py` and `forest_props_builder.gd`.
- A new giant: a line in `Lairland.LANDS`, a sheet, one more ground (and `lairs[7]` in the shader).

### Life in the lands
`LandLife` (`game/world/land_life.gd`, made by Main, each player his own, never hurt or saved): what runs, hops, creeps and flies in a land, at most `LandLife.MOST`: `LIVES` says what lives where (spiderlings,
beetles, rats, crabs, a snake, toads, moths, flies over bones, bats at night, a bird circling), small pictures by `tools/make_small_life.py`. It also lets mushrooms puff, eggs hatch as he comes by,
ash and water stir under his feet, pools bubble, something rustle in a bush, eyes watch from the dark and go out when he comes, and far cries be heard; more of it the wilder it is.
`LandLife.tint(tree)` takes a little light and warmth away deep in the woods (`DayNight`), never much. Deer and foxes: docs/critters.md.

## Elites
`Elites.ALL`: Armored, Savage, Venomous, Frozen, Burning, Regenerating, Commander, Explosive, Vampiric, Electrified, Shielded, Bloodbound, Summoner, Corrupted. At most one a band, more often further out (`GoblinHordes.ELITES`). A ring at his
feet, bits that rise, his name over the bar. `Monster.data` is then his own numbers; **the kind is `Monster.kin`** (use it wherever kinds are compared).

## Frenzy
By night (`GameClock.is_night`) every monster goes into a frenzy until dawn (`Frenzy`, made by Main; numbers at its top): 1.3 x health, 1.25 x harm (`Frenzy.harm`, asked in `Player.take_hit`), 1.12 x speed, 1.15 x as quick to
strike (`Frenzy.pace`), sees 1.35 x as far; bosses half of that. They turn one after the other within 7 s. `Monster.data` is then its numbers by night (`Frenzy.lift`), `Monster.calm` those by day, wounds stay in proportion.
Each PC works it out from the clock; nothing travels in co-op.
Their red eyes are one drawing over the dark (`FrenzyEyes`, layer NightFX): `GoblinRig.eyes()` says where they are, from `data/monsters/eyes.json` (`tools/make_eyes.py`: **add every new body there**, run it after making one anew).
Test: `tests/frenzy_test.gd` (FRENZY TEST: PASS).

## In the water
`MonsterData.swims`: he goes in, 1.35 x as fast, sunk to the hips; over deep water and not yet close he is under it (rings show where) and comes up before he strikes. On land he is a little slower. Others stop at the bank (`WaterRules.SOLID`),
and see a swimmer less well.

## What it is for
Iron and leather at the workbench, eighteen rings and amulets at Isolde's (`tools/trophy_builder.gd`, docs/jewellery.md), prices in the town. Every new material must be good for something the day it comes.

## Weaknesses
By people (`WEAK` in the builder): dead: holy, blunt; not poison. Spiders: fire, frost, blunt. Nature: fire, slash; not blunt or pierce. Beasts: slash, pierce, fire. Orcs: frost. Mire: lightning, frost; never water. Goblins: poison, nature.

## Testing
**F2** (`FactionDebugPanel`): go to any giant or camp, call a kind or an elite, a band, let camps live again. `tests/factions_test.gd` must print FACTIONS TEST: PASS.

## A new kind
Data in the builder (moves with a tell, lore, advice, drops, every element), a stance or body, a place in `BANDS` and `STRAYS`, a voice; then the strip, then the test. A new giant: a script on `Giant`, a line in `lairs` of the
json, in `GoblinCamps.LAIRS`, `Rumours.GIANTS`, `FactionDebugPanel`, a song for Lucan, a jewel for Isolde.

## Seen through the trees

`SeeThrough` (`game/world/see_through.gd`, made by Main) looks ten times a second for monsters in view behind a crown (`CanopyFader`, physics layer 10 "canopy"): the
crown goes thin and the monster's outline is drawn over everything, red while it is after somebody, pale otherwise. A new tall prop needs a `Canopy` to take part.
