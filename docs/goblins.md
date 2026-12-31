# Goblins

Manny, 30 Dec 2026: all other monsters out of the world; six goblins in hordes and in camps, "behave similar to Diablo 4", true to size, on skeletons, with attack
patterns "stronger and more complex for stronger enemies", and no two alike. The old monsters are kept as data (`MonsterData.gone`: not in the book until met, no season lists
them) for later biomes; tests still use them.

| Part | Where |
|---|---|
| Bodies, pieces | `tools/make_goblins.py` <- `assets/art/monsters/goblins/source/<kind>.png` (one painted sheet a kind: three individuals, five sides) -> `<kind>.png`, `data/monsters/goblins/<kind>.json`, `arms` |
| Moves | `tools/make_goblin_moves.py` -> `moves.json` (clips as 3D poses; hit times and time in the air belong to the clip) |
| Drawing | `GoblinStage` (one picture for all: two passes however many), `GoblinRig` (one goblin's pieces on his bones), `GoblinMoves`, `goblin_stage.gdshader`, `goblin_skin.gdshader` |
| No two alike | `GoblinLook.of(kind, number)`: body, weapon, shield, size, skin, tone from one number (co-op sends the number) |
| Mind | `Goblin` (extends `Monster`; `MonsterData.body`, `moves`, `keeps_off`, `guard`) |
| What each can do | `MonsterMove` resources inside `data/monsters/goblin_*.tres`; first made by `tools/goblin_builder.gd` (`-- again` overwrites) |
| Arrows, fire, warnings | `GoblinShot`, `GoblinSign`, `GoblinFx` (host shows and tells the mates: Coop event `gob`) |
| Hordes | `GoblinHordes`, `GoblinBand` (`data/monsters/goblins/bands/`) |
| Camps | `GoblinCamp` (where, what stands there: stamped by `WildsGen`), `GoblinCamps` (garrison, warchief, plunder; saved as `camps`), pieces `goblin_*` (`tools/make_goblin_camp_art.py`, `goblin_camp_builder.gd`) |

## The six
Grunt (chop; leap) - Spearman (thrust; two thrusts; shield stops 70% from the front, a blunt blow opens it for 2.4 s) - Archer (arrow; three arrows; jumps back) - Shaman
(green bolt; fire under your feet; heals the worst hurt; gets two dead ones up again) - Brute (sweep, often into a slam; slam; charge: a tree or wall dazes him, poise broken) -
Warchief, boss (cleave -> backhand -> splitting blow or whirl; leap; war cry with three grunts below 75%; below half: faster, and the whirl, after which he stands open).
Tells: weak ones by their pose only, everything heavy also by a sign on the ground (`MonsterMove.sign`).

## Dying
He turns to the blow, slides back a little and falls (the `death` clip; `_gait` must go on while DEAD or the fall never plays). `GoblinBlood.spill`: a burst in three spurts (some hundred and twenty drops, a fine mist), out of the air within a second; splashes and a spreading pool stay on the ground for a minute (`STAYS`; sooner in rain), at most forty at a time, one picture each, flat under everybody (Manny: more, and longer).

## Speed
Goblins on open ground are moved without `move_and_slide` (`Monster._go`, a feeler asks now and then), far ones think one step in four, neighbours are kept for six steps (`close_ones`), poses are made as often as the clip needs (attacks every frame, walking 33 a second, standing 12), and `GoblinStage` has only as many rows as there are goblins in view.

## Together
At most three melee strikes (a brute counts for two) and two shots at one man at a time (`_may`); the others go round him and keep apart (`_spread`). One who sees him wakes his
band (`call_band`). When a shaman, brute or chief falls, grunts and archers run for a moment.

## Hordes and camps
Between the hordes goblins go **alone** (`GoblinHordes.alone` 16, now and then two; meta `stray`): grunts, spearmen, archers, far out the odd shaman or brute. They come up 25 to 65 tiles round each hunter, never in sight or in the town, and are let go 95 tiles behind him, so there is always one not far from the gates.

Eleven hordes live round the players (never near the town, a camp or in sight). About 70 camps, one to most 124-tile squares, off roads and water. Within 780 px the garrison is at
home: some sit at the pot, guards, two spearmen on their round. All fallen: the warchief comes out (a name of his own: `GoblinCamps.called`). He falls: the camp is empty for `days`
days and the heap can be opened (F), with what goblins hunted and stole (`PLUNDER`: also everything only the old monsters left). Four lit shrines bring a warchief, not the Duskwarden.

## A new kind on this skeleton
A sheet like the others' (same pose, five sides, three rows), a line in `KINDS` (joints measured on the first figure) and `is_head`, `READY` and its clips in the moves tool, weapons as a
column, a line in `KINDS` / `MOVES` of the builder with a multiplier for every element, a page for the book. Look at it with a strip of clips before anything else.
