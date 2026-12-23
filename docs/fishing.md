# Fishing

A timing-based fishing system: relaxing for casual players, satisfying for skilled ones, challenging
for rare and legendary fish. The core is the **Timing-Based Reeling minigame**: once a fish is
hooked a needle runs round a ring by the float, and you click (LMB) when it is in the marked zone,
in its gold middle for a Perfect.

Code: `game/fishing/` (the rowboat: `boat.gd`). Catch banner: `game/ui/fishing_hud.gd`, debug panel: `game/ui/fishing_debug_panel.gd`.
Data: `data/fishing/` (all Resources, editable in the Inspector; the build only makes missing files,
so your edits are kept). Tables that seed it: `tools/fishing_data_builder.gd`.

## Waters and depth

* **Ponds** (7, unchanged) are the beginner water: shallow by the banks and a middle band to their
  centre, but no deep water (the pond area's `medium_max` is 99; their pike, eels and catfish live in
  the middle band).
* **Duskmere Lake** (east of the camp, ~3.6x a pond's area) has a wide shallow rim, a medium ring and
  a deep middle, irregular bays, a spit of land reaching in from the north, and six reed-free fishing
  spots round its bank (`LAKE`, `LAKE_LANDINGS` in `tools/build_prototype_scenes.gd`). Lily pads keep
  to the shallows. It uses the pond tiles, decor and shader, and is named on the minimap.
* **Deep water needs the boat.** From the bank a cast into DEEP water is refused (the aim mark says
  NEED A BOAT, a cast there: TOO DEEP - TAKE THE BOAT). A rowboat is moored off the lake's west fishing
  spot, toward the camp (`BOAT_LANDING` / `BOAT_OFFSHORE` in the build script; see The boat).
* `FishingWaters` (node `Waters` in `test_map.tscn`, group `fishing_waters`) reads the Water layer at
  start: connected bodies of water, each tile's distance from the bank (in tiles), and each body's
  `WaterAreaData` (from its marker's `water_area` meta). Depth band = distance vs the area's
  `shallow_max` / `medium_max`. It feeds a depth map to `pond_water.gdshader` (see The look of the water).
* **More water types later**: `WaterAreaData.kind` already lists rivers, swamps, underground lakes and
  the ocean; a new body only needs a marker in group `pond` with its own area resource.
* **Fish stock**: each body and depth band has a `FishTable.population`; catches take one, and
  `regrow_per_day` come back each morning. Empty: "NOTHING'S BITING HERE".

## The look of the water

* **Depth colour**: `pond_water.gdshader` colours each water pixel from FishingWaters' depth map:
  a lighter, greener shallow by the banks, through the middle, to a dark deep (6 dithered bands; the
  colours are `shallow_color` / `middle_color` / `deep_color` on the Water layer's material). The
  bands follow the fishing depths (1/3 at the area's `shallow_max`, 2/3 at `medium_max`), so you can
  read where the deep water is. The tile art's pale specks are smoothed away (only its darker shading
  stays, faintly); the drifting wave lines that show the flow stay.
* **Reflections**: `WaterReflections` (`game/world/water_reflections.gd`, node right over the Water
  layer): the water is cut into 256 px blocks, each a mask of its water pixels that clips mirrored
  copies of what stands near: trees, reeds, stones (made once, updated when one is cut down), him,
  monsters and critters in view (every frame). Mirrored about their feet, tinted and see-through,
  with a small shimmer (`water_reflection.gdshader`).

## The boat

`Boat` (`game/fishing/boat.gd`, node `Entities/Boat` in `test_map.tscn`; groups `boat`,
`item_use_handler`, map icon `boat`): a top-down rowboat in 8 headings with two oar strokes
(`assets/art/fishing/boat.png`, and `boat_front.png`, its near half, drawn over him so he stands in
it; both from `tools/make_fishing_art.py`).

* **F beside it** (within `board_reach`) boards it: "F  BOARD" shows under the hull when he's close.
* **WASD rows it** (`speed` 52 px/s, it glides to a stop): only over water. Every hull point
  (`HULL`, turned to the heading) must be on water for a step (whole, else along one axis), so it
  slides along the bank and can't be beached. The oars swap stroke while it moves, with ripples at
  the blades and a soft splash. Aboard there is no sprint, dash, combat stance or tool use; he can
  fish (deep water too) and drink potions. `Player.boat` / `in_boat()`; `Boat.row(input, delta)`
  moves the hull and returns where his feet go.
* **F again** takes him ashore on the nearest dry, open spot within `land_reach` ("F  GO ASHORE"
  shows when there is one and no line is out); out in the middle: NO PLACE TO LAND.
* Knocked out aboard, he wakes at camp and the boat drifts back to its mooring (`cast_adrift()`).
* The hull is reflected on the water; he isn't while standing in it. The minimap shows it.

## The sequence

1. Select a fishing rod (Willow Rod: hotbar slot 9). Normal stance only (R puts the sword away).
2. Aim with the mouse: a dotted line and a mark show where the float would land, gold with the depth
   (SHALLOW / MEDIUM / DEEP) on reachable open water, red with the reason otherwise (NOT WATER, OUT OF
   REACH, TOO CLOSE, NEED A BOAT for deep water from the bank, SOMETHING'S IN THE WAY: trees and rocks
   block the line of sight).
3. Hold LMB: the cast charges (the mark sweeps out to the rod's `max_cast` and back; a power bar at
   his feet). Release to cast: the float flies in an arc on its line. From here he is planted
   (`Player.fishing_lock`).
4. The float lands and bobs. After a random wait (area `bite_wait` x bait `wait_multiplier`) a fish's
   shadow swims up, nibbles 1-3 times (small dips, tiny rings, a "plip"), then pulls the float under
   (splash, a bloop, the camera nudges, a gold "!" over the float). The nibbles are random, so the
   bite can't be timed exactly. No panel is shown while waiting, so nothing covers the float.
5. LMB within the hook's `reaction_window` sets the hook (too slow: TOO SLOW..., the float waits again;
   LMB before the bite reels the float in). A worm from the bag is used up.
6. The reeling minigame (below). Landed: the fish swings out to him, is held up, a banner shows its
   name, rarity and weight, and it goes into the bag (or drops at his feet if the bag is full).

Esc cancels at any point (the fishing HUD is an `esc_closes` panel, kept "visible" while a line is out
but drawing nothing but the catch banner); taking damage, being knocked
out, entering combat stance or putting the rod away interrupts it.

## The reeling minigame (FishingEncounter)

`game/fishing/fishing_encounter.gd`: a pure simulation (no nodes), stepped by the controller every
physics frame and by the tests and the balance check headless. All on delta time (same at 30 or 120
fps); a click is judged where the needle was drawn (the time since the last step is added).

* **The ring** (`FishingOverlay`, above the hooked fish): a wooden rim with iron rivets, a dark track,
  the success zone (muted green, hatched, with bright end caps) and its perfect middle (gold, and
  wider than the track, so shape tells them apart, not colour alone), the needle, the catch progress
  filling the hub in gold, the line-tension bar under it (red at the snapping end), Perfect-streak pips.
* **A reel (LMB)**: PERFECT in the gold, GOOD in the zone, MISS elsewhere (rules in
  `data/fishing/rules.tres`):
  | | Catch progress | Tension | |
  |---|---|---|---|
  | Perfect | +30% | −12% | bright bell, his strongest pull |
  | Good | +20% | −3% (holds it) | reel clicks, he pulls back |
  | Miss | −10% | +25% (x fish's miss_power, − line's miss_resistance) | the reel slips, he staggers, the fish struggles (needle faster for 0.8 s) |
  Progress is x the fish's `progress_scale` and the rod's `progress_multiplier`. After any reel the
  zone moves to a new spot 150-300 degrees ahead, and clicks are ignored for `input_recovery`
  (0.22 s): spamming only earns misses.
* **Perfect streaks**: 2 in a row +5% progress; 3 in a row −10% more tension; 4+ +10% reeling per
  extra Perfect, up to +30%. Good or Miss ends the streak. Never needed for ordinary fish.
* **Line tension**: the fish strains it every second (`strain` / line `strength`, less the line's
  `tension_recovery`; more while it struggles); misses add, good reels take off. At full tension
  "LINE SNAPPING!" flashes for the line's `break_warning` seconds; a Good or Perfect in time saves it.
* **Escape**: no reel for `idle_grace` (4 s) shows "IT'S SLIPPING!"; at `idle_escape` (8 s, x 1 +
  the hook's escape_resistance) it is off the hook.
* **Fish behaviour** (`FishBehavior.phases`, each a `FishTimingPhase` taking over at `from_progress`,
  with an optional callout): needle `speed`, gradual `acceleration` (− = slowing) between min and
  max; surprises every `event_interval` (sudden speed-up, slow-down, reversal, pause; weights per
  kind), each announced `warning_time` ahead (FASTER! / SLOWER... / REVERSE! / PAUSE! over the ring,
  the rim and needle flash orange) and eased in, never instant; moving zones (`zone_move_range` /
  `zone_move_speed`), shrinking zones (`zone_shrink`), several zones at once (`zone_count`), and a
  final challenge (`clear_all_zones`: hit every mark; a miss brings them all back).

## Feedback

* PERFECT! / GOOD! / MISS! pop up over the ring (PERFECT! x3 for a streak); LINE TENSION HIGH!,
  LINE SNAPPING!, IT'S SLIPPING!, the warnings, and phase callouts (IT DIVES DEEP!); CLICK ON THE MARK
  under the ring until the first reel; CAUGHT! on the HUD.
* He pulls the rod back on every good reel (the rod snaps up), staggers on a miss
  (block_hit_light), and holds a braced stance (combat_idle) between; the rod bows with tension and
  more while the fish struggles; the line sags when slack and trembles when tight.
* The fish's shadow circles under the water and comes in toward the bank as the catch progresses,
  darting about while it struggles; wakes, ripples where the line cuts the water, splashes small and
  large, leaps.
* Sounds (`tools/make_sfx.py`): fishing_cast, bobber_plop, fish_approach, fish_nibble, fish_bite,
  reel_good, reel_perfect (a soft bell, a little higher with each streak), reel_miss, line_strain,
  line_warning, fish_splash, line_snap, fish_catch. Quiet by design.

## Fish

Rarer fish keep to deeper water: the shallows hold only common and uncommon fish, the middle mostly
those with the odd rare one, and the deep is where the rare, epic and legendary fish are (Duskmere's
deep middle, fished from the boat; the ponds have no deep water).

| Fish | Rarity | Where | Its rhythm |
|---|---|---|---|
| Mud Carp | Common | shallows | slow, steady, wide zone |
| Reed Perch | Common | shallows, pond middle | steady, slowly quickening |
| Silver Roach | Common | shallows, middle | quick but steady |
| Spotted Tench | Uncommon | middle | now and then slows (or quickens) |
| Bog Pike | Uncommon | middle | sudden lunges (speed-ups) |
| Ashen Bream | Uncommon | lake middle | starts fast, tires (decelerates) |
| Gloomfin Eel | Rare | deep (rarely the middle) | reversals, small zone |
| Barbed Catfish | Rare | deep | reversals, pauses as it sulks; a second, pausier phase |
| Ghostscale Trout | Epic | lake deep | moving zones, speed-ups, reversals; then two zones; leaps |
| Lantern Koi | Epic | lake deep, dusk and night only | two drifting zones, pauses, changes of pace |
| Ironjaw Sturgeon | Epic | lake deep | ever faster, shrinking zones; then rams the bank |
| Old Mossback | Legendary | lake deep | four phases (stirs, dives, thrashes with two shrinking zones) and a final pull: hit three marks |

Fish are `FishData` (`data/fishing/fish/`) with a `FishBehavior` each (`data/fishing/behaviors/`).
Each catch is a FOOD item (`data/items/<fish>.tres`); `FishData.item` can be any item, so treasure,
relics, ingredients and quest items can be added as catches with their own rhythm.

## Gear

| | Willow Rod (start, hotbar 9) | Ironwood Rod (bag) |
|---|---|---|
| Cast | 24-92 px | 24-150 px |
| Catch progress / zone size | x1.0 / x1.0 | x1.2 / x1.15 |
| Line | Linen: strength 1.0, recovery 0.03/s, misses in full, 1.2 s warning | Braided silk: 1.4, 0.04/s, misses −25%, 1.8 s |
| Hook | Bent: 0.65 s to strike | Barbed: 0.85 s, escape resistance 35% |

Bait (`BaitData` on an item): the Earthworm (dug from rain-soaked mud) cuts the wait by 40%, draws
carp, tench and catfish, and nudges rare and epic fish up. No bait: slower, and rare+ fish come half
as often. Rods carry their line and hook (`FishingRodData.line` / `.hook`).

The look is medieval (`FishingRodView`, in code, so it fits every outfit): a wooden pole with a
leather-wrapped butt, twine (willow) or iron (ironwood) bindings along the shaft (`binding_color`),
a pale tip with the line knotted on, and a wooden line winder across the grip instead of a reel. The
float is a goose quill standing in a twine-bound cork (`bobber.png`, 5x9; `bobber_low.png` when it
dips, from `tools/make_fishing_art.py`); the rod icons match (`tools/make_item_icons.py`).

## Balance

`tests/fishing_balance.gd` plays every species 40 times with the auto angler (`FishingAutoPlayer`:
skilled ~35 ms timing spread, clumsy ~70 ms, perfect; it judges speed from what it has seen, so
surprises fool it for a moment) with each rod. Targets for a skilled angler (willow up to rare,
ironwood for epic and legendary), successful reels per catch: common 3-5, uncommon 4-6, rare 5-8,
epic 6-10, legendary 8-12; skilled win rates at least 95 / 90 / 80 / 70 / 60%; a clumsy angler still
lands commons, but loses epics (≤85%) and legendaries (≤65%) often. Currently: 4, 4.6, 6.4, 6.9 and
11.2 reels; a clumsy angler lands Old Mossback about 30% of the time with the ironwood rod.

Run: `godot --headless --path . --script res://tests/fishing_balance.gd` (prints PASS).

## Debug (F6)

The panel drives `FishingController`'s debug settings (also in the Inspector on Player/Fishing):
force a species, rarity or depth; x needle speed, x zone size, x perfect (gold) size; set off a
surprise (faster, slower, reverse, pause); score a reel as Perfect / Good / Miss; let the auto
angler play (perfect, skilled, clumsy, always wrong, idle); quick bites; keep bait; cast to the
nearest water; bite now; max tension (watch the warning, then the snap); let it slip (idle escape);
hurt him (interrupts); cancel; swap the willow and ironwood rods (gear modifiers); refill the fish;
preview the poses. The readout shows phase, water, depth, stock, fish, the fight's phase, needle
speed, zones, tension, catch %, streak, Perfect / Good / Miss counts, idle time, how many of that fish
are in the bag, and the rod's modifiers.

## Animations

No new PixelLab clips yet (a dressed 8-direction clip costs ~170 generations with the knight's
three items; 113 were left this cycle). Fishing reuses his clips: the axe swing's wind-up (held) to
charge, its forward swing to cast, its first frames backwards to strike and to lift a fish out, the
braced combat stance to fight, hit_react when the line snaps, idle to wait (in the boat too: he
stands in it, the near gunwale over his legs). The rod is drawn in code
(it bends with tension and points where he aims), so it works with every outfit. Dedicated cast /
reel / land clips can replace these later (`FishingController._pose`).

## Co-op readiness

Each player has their own `Fishing` node and encounter; nothing is global except `FishingWaters`
(shared water, depths and stock). `FishingEncounter` is deterministic for a seed and has
`visual_state()` (needle, direction, zones, progress, tension, streak, warning) for sending to
other players; `FishingController.aim_point` lets a remote player's aim drive the cast mark.
