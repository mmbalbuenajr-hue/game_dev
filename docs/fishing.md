# Fishing

A skill-based fishing system: calm for ordinary fish, tactical for rare ones. The core is the
**Directional Resistance minigame**: the hooked fish pulls in one of 8 directions and you counter it
with WASD (press the opposite way) while reeling with the left mouse button.

Code: `game/fishing/`. HUD: `game/ui/fishing_hud.gd`, debug panel: `game/ui/fishing_debug_panel.gd`.
Data: `data/fishing/` (all Resources, editable in the Inspector; the build only makes missing files,
so your edits are kept). Tables that seed it: `tools/fishing_data_builder.gd`.

## Waters and depth

* **Ponds** (7, unchanged) are the beginner water: mostly shallow, some medium, almost no deep.
* **Duskmere Lake** (east of the camp, ~3.6x a pond's area) has a wide shallow rim, a medium ring and
  a deep middle, irregular bays, a spit of land reaching in from the north, and six reed-free fishing
  spots round its bank (`LAKE`, `LAKE_LANDINGS` in `tools/build_prototype_scenes.gd`). Lily pads keep
  to the shallows. It uses the pond tiles, decor and shader, and is named on the minimap.
* `FishingWaters` (node `Waters` in `test_map.tscn`, group `fishing_waters`) reads the Water layer at
  start: connected bodies of water, each tile's distance from the bank (in tiles), and each body's
  `WaterAreaData` (from its marker's `water_area` meta). Depth band = distance vs the area's
  `shallow_max` / `medium_max`. It feeds a depth map to `pond_water.gdshader`: deeper water is a
  little darker and cooler, in three dithered bands.
* **More water types later**: `WaterAreaData.kind` already lists rivers, swamps, underground lakes and
  the ocean; a new body only needs a marker in group `pond` with its own area resource.
* **Fish stock**: each body and depth band has a `FishTable.population`; catches take one, and
  `regrow_per_day` come back each morning. Empty: "NOTHING'S BITING HERE".

## The sequence

1. Select a fishing rod (Willow Rod: hotbar slot 9). Normal stance only (R puts the sword away).
2. Aim with the mouse: a dotted line and a mark show where the float would land, gold with the depth
   (SHALLOW / MEDIUM / DEEP) on reachable open water, red with the reason otherwise (NOT WATER, OUT OF
   REACH, TOO CLOSE, SOMETHING'S IN THE WAY: trees and rocks block the line of sight).
3. Hold LMB: the cast charges (the mark sweeps out to the rod's `max_cast` and back; a power bar at
   his feet). Release to cast. From here he is planted (`Player.fishing_lock`).
4. The float lands and bobs. After a random wait (area `bite_wait` x bait `wait_multiplier`) a fish's
   shadow swims up, nibbles 1-3 times (small dips, tiny rings, a "plip"), then pulls the float under
   (splash, a bloop, the camera nudges). The nibbles are random, so the bite can't be timed exactly.
5. LMB within the hook's `reaction_window` sets the hook (too slow: TOO SLOW..., the float waits again;
   LMB before the bite reels the float in). A worm from the bag is used up.
6. The fight (below). Landed: the fish swings out to him, is held up, a banner shows its name, rarity
   and weight, and it goes into the bag (or drops at his feet if the bag is full).

Esc cancels at any point (the fishing HUD is an `esc_closes` panel); taking damage, being knocked
out, entering combat stance or putting the rod away interrupts it.

## The fight (FishingEncounter)

`game/fishing/fishing_encounter.gd`: a pure simulation (no nodes), stepped by the controller every
physics frame, and by the tests and the balance check headless. Deterministic per seed.

* **The fish** swims its course inside the water (it turns smoothly at its `turn_rate`, never
  through the bank, never teleports) and within the line's reach. Its heading is its pull. The pull
  shown is one of 8 directions (with hysteresis, so it doesn't flicker).
* **Counter**: your WASD direction is scored against the opposite of the pull: within
  `counter_tolerance` (35 deg + the rod's bonus) = a full counter; up to `partial_margin` more = half;
  across it or with it = wrong. So an exact diagonal (S+A) or the near cardinal both work.
* **Three meters**, kept separate:
  * **Line tension** (0..1.2): from the fish's pull (/ line strength), your counter (good steadies it,
    none lets line out, wrong jerks it), reeling, a fish running out against a short line. Rises at
    most `tension_rise / rod.flexibility` per second, eases at `line.tension_recovery`. Zones: slack
    (< `low_tension`), good, high, critical (>= `critical_tension`). The line **snaps** after
    `line.durability` seconds at critical (it recovers below). Slack for `slack_escape_time` x (1 +
    hook hold) and the fish **throws the hook**.
  * **Fish stamina**: good counters drain it (x rod counter effectiveness, best at good tension).
  * **Catch progress** (starts at `start_progress`): reeling raises it, fully while the fish is tired,
    a little while it struggles (only if you also counter it); an unopposed or wrongly-countered
    fish takes line back. 100% = landed; 0% = it ran off with the line.
* **States** (`FishBehavior` decides which a fish uses):
  * STRUGGLING: pulls on its course; counter it. Stamina 0 -> EXHAUSTED.
  * EXHAUSTED: lies tired: hold LMB to reel it in safely. Then RECOVERING (if `recovers`) or
    straight back to STRUGGLING with `refill_fraction` of its stamina.
  * RECOVERING: regains stamina, pulls weakly; reel carefully.
  * DASH_WARNING -> DASHING: the arrow flashes and "!" shows for `dash_warning` seconds, then a bolt at
    `dash_power` x pull. Don't reel into it; counter it.
  * FINAL_STRUGGLE: once progress passes `final_at`, a wild last fight (more pull, faster turns).
* **Patterns** per fish: wander, zigzag, circle, dart, dive (+ an alternate pattern some of the time).

## Feedback

* By the fish (`FishingOverlay`, not dimmed at night): a ring of 8 dots with a bold arrow the way it
  pulls and the keys to press under it (S+A); the ring turns gold while you counter right, flashes
  before a dash, goes grey ("TIRED" / "RESTING").
* HUD (`FishingHud`, over the hotbar): rarity-coloured "???", the state, the tension meter with its
  zones, fish stamina, catch %, and one instruction: COUNTER LEFT (A), FISH EXHAUSTED - HOLD TO REEL,
  RELEASE LINE!, BRACE!, DON'T REEL!, SLACK LINE, EASE OFF, FINAL STRUGGLE!
* The rod bows with tension and swings toward your counter; the line sags when slack, straightens and
  trembles near critical; he takes a braced stance (combat_idle) during the fight.
* On the water (`FishingView`): float, shadows (tinted per species; one picture per size: fish_s/m/l/xl,
  eel), ripples where the line cuts the water, wakes behind a running fish, splashes, leaps.
* Sounds (`tools/make_sfx.py`): fishing_cast, bobber_plop, fish_approach, fish_nibble, fish_bite,
  reel_click, line_strain, line_warning, fish_splash, line_snap, fish_catch. Quiet for ordinary fishing,
  louder for strain, dashes and final struggles.

## Fish

| Fish | Rarity | Where | How it fights |
|---|---|---|---|
| Mud Carp | Common | shallows | slow wander |
| Reed Perch | Common | shallows, pond middle | quick little wander |
| Silver Roach | Common | shallows, middle | darts |
| Spotted Tench | Uncommon | middle | wander / zigzag, rests |
| Bog Pike | Uncommon | middle, pond deep | fast darts |
| Ashen Bream | Uncommon | lake middle | circles |
| Gloomfin Eel | Rare | middle, deep | sharp zigzags, dashes |
| Barbed Catfish | Rare | deep (lake middle) | dives, dashes |
| Ghostscale Trout | Epic | lake deep | circles and darts, leaps |
| Lantern Koi | Epic | lake middle / deep, dusk and night only | circles / zigzags, leaps |
| Ironjaw Sturgeon | Epic | lake deep | heavy dives, a final struggle |
| Old Mossback | Legendary | lake deep | dives and circles, big dashes, a long final struggle, leaps |

Fish are `FishData` (`data/fishing/fish/`) with a `FishBehavior` profile each
(`data/fishing/behaviors/`): individual numbers, not rarity multipliers. Each catch is a FOOD item
(`data/items/<fish>.tres`) for cooking and alchemy later; `FishData.item` can be any item, so sunken
relics, chests and quest items can be added as "fish" with their own fight profile.

## Gear

| | Willow Rod (start, hotbar 9) | Ironwood Rod (bag) |
|---|---|---|
| Cast | 24-92 px: shallows and middle | 24-150 px: reaches deep water |
| Reel / counter / flex | 1.0 / 1.0 / 1.0 | 1.25 / 1.2 / 1.35, +5 deg tolerance |
| Line | Linen: strength 1.0, recovery 0.9, 0.9 s at critical | Braided silk: 1.35, 1.15, 1.4 s |
| Hook | Bent: 0.65 s to strike | Barbed: 0.85 s, holds 35% better |

Bait (`BaitData` on an item): the Earthworm (dug from rain-soaked mud) cuts the wait by 40%, draws
carp, tench and catfish, and nudges rare and epic fish up. No bait: slower, and rare+ fish come half
as often. Rods carry their line and hook (`FishingRodData.line` / `.hook`); swapping them as separate
items is a later step.

## Balance

`tests/fishing_balance.gd` plays every species 24 times with the auto angler (`FishingAutoPlayer`):
skilled (0.25 s reactions), clumsy (slow, sometimes wrong) and perfect, with each rod. Target fight
lengths for a skilled angler (willow rod up to rare, ironwood for epic and legendary): common 3-6 s,
uncommon 5-10 s, rare 10-15 s, epic 15-25 s, legendary 25-40 s. Current means: about 4, 8, 12, 21
and 37 s. Epic and legendary fish mostly snap a willow line; clumsy play loses most epics.

Run: `godot --headless --path . --script res://tests/fishing_balance.gd` (prints PASS).
Tune per fish in `data/fishing/behaviors/*.tres`, rules in `data/fishing/rules.tres`.

## Debug (F6)

The panel drives `FishingController`'s debug settings (also in the Inspector on Player/Fishing):
force a species, rarity, depth or fight state; x pull and stamina; let the auto angler play (perfect,
skilled, clumsy, always wrong, idle) to see right and wrong inputs; quick bites; keep bait; cast to
the nearest water; bite now; max tension (watch it snap); hurt him (interrupts); cancel; refill the
fish; preview the poses (charge, cast, hook, fight, land, snap). The readout shows phase, water,
depth, stock, fish, state, stamina, tension, progress, pull, input score and the critical / slack timers.

## Animations

No new PixelLab clips yet (a dressed 8-direction clip costs ~170 generations with the knight's
three items; 113 were left this cycle). Fishing reuses his clips: the axe swing's wind-up (held) to
charge, its forward swing to cast, its first frames backwards to strike and to lift a fish out, the
braced combat stance to fight, hit_react when the line snaps, idle to wait. The rod is drawn in code
(it bends with tension and points where he aims), so it works with every outfit. Dedicated cast /
reel / land clips can replace these later (`FishingController._pose`).

## Co-op readiness

Each player has their own `Fishing` node and encounter; nothing is global except `FishingWaters`
(shared water, depths and stock). `FishingEncounter` is deterministic for a seed and has
`visual_state()` (state, fish position, heading, tension, progress, pull) for sending to other
players; `FishingController.aim_point` lets a remote player's aim drive the cast mark.
