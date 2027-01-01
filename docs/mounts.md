# Riding

Code `game/mounts/`: `mount.gd` (`Mount`, group `mount`: this player's, `mounts`: everyone's), `mount_data.gd` (`MountData`),
`stable.gd` (`Stable`, made by `main.gd`: the lean-to south of the square, and the player's horse), `ride.gdshader` (legs astride).
Data `data/mounts/horse.tres` (speeds, stamina, designer-editable) and `horse_sheet.json` (written by the art tool: the saddle in every frame).
Art `assets/art/mounts/` (SOURCE.md), `tools/make_horse_art.py`.

- **F** beside the horse: up. **WASD** rides (118 px/s; he walks 90, runs 144), **Shift** gallops (214) on the horse's own stamina, which
  the gauge under the action bar shows meanwhile (`Hotbar`); spent, it only trots until it has `fresh_again`. It gathers speed and turns wide at a gallop. **F**: down again
  (at a gate F opens the gate). **H** (`whistle`): it comes running, from just out of sight if it is far away or shut in.
- He fights on foot: R (combat stance) jumps down and draws; tools, dodging, fishing, building and eating wait. A torch in hand stays lit.
  A blow of 14% of his health (`thrown_by`) throws him and the horse shies. Knocked out, it goes home to the stable by itself.
- It won't go into houses (`_forbidden`), up stairs or into water; tall grass slows it less than him. Riderless it stands, strolls near its
  place, and stays where he left it. It leaves hoof prints (`Footprints.stamp`, foot 2) and shows on the maps as a horseshoe.
- The rider is the Player himself: he moves by `Mount.ride`, his figure is lifted onto the saddle by `Player.sit_at` (his place on the ground,
  camera and hits stay as they are). Ask `Player.is_riding()` where standing on his own feet matters.
- The horse is drawn just behind him, its head and neck (`*_front.png`) just before him.
- Co-op: every player has a horse and a griffin of his own with its own place at the stable (`Stable.PLACES`); his PC moves it, the others see it (`tell_state` /
  `follow`, part of `Coop._send_state`).
- Saved: `mount` and `griffin` in `SaveGame.PARTS` (where it stands, its stamina).
- **Another animal**: sheets like the horse's (rows s, se, e, ne, n; 80x80 cells; clips idle, walk, gallop and their `_front`), its json, a
  `MountData`, and `Mount.make(data, player, at)`.

## The griffin (flying)
`data/mounts/griffin.tres` (`flies`, `flight_speed`, `dive_speed`, `rise_time`, `altitude`), `FlightSky` (`flight_sky.gd`: clouds and wind).
Its nest lies west of the stable (`Stable.NEST`, `TownPlan.NEST` keeps the ground clear).

- **F** up, **Space** takes off and lands (F lands too), **WASD** flies (270 px/s), **Shift** faster (430) on its stamina, **G** calls it: it comes flying from anywhere.
  On the ground it walks, slower than the horse.
- **Above everything**: the view goes out to `CameraZoom.sky()` (half of the usual one or less, whole screen pixels: 0.5 at 720p, 1/3 at 1080p; `CameraZoom.aloft`),
  while griffin and rider are drawn larger by as much (`Mount._rise`, node scale), so they stay as large on the screen and the land lies far below. Their z is `Mount.ALOFT`
  (over every treetop), the shadow runs over the land, clouds pass between. The mouse wheel rests meanwhile; his own zoom step is back after landing.
- `Mount.air` 0..1, `is_airborne()`; ask **`Player.is_flying()`** wherever something down there would notice him: monsters, doors, puddles, grass and hints do. He is on no
  physics layer up there (tree crowns, plants), moves without collisions and can't be hurt, use tools, draw his sword or save.
- Landing: `landing_near()`, the nearest open ground within 150 px: nothing solid, no water, no house or wall. None: NO PLACE TO LAND.
- From up there he explores twice as far on the map.
- Landing out in the wilds waits until the real trees stand there (`Wilds.ready_for`, docs/wilds.md).
- **Look and moves** (`Griffin`, `GriffinRig`, `wing.gdshader`; Manny, 1 Jan: realistic, its wings beat even when it doesn't move). A beast like the others (`BeastRig`, `BeastGait`), painted
  twice: `griffin` (on the ground, wings folded) and `griffin_leap` (in the air, without wings). In the air it gets two wings, one painted wing seen from its back and from its belly side,
  bent in space by the shader: arm, hand (turns at the wrist, lags behind), sweep, fold, pitch, tips bent by the air. `GriffinRig.flap(turn, strong, about)` is the beat.
  Hanging in one place it always beats; only in full flight (`_speed` > 190) it glides for a moment now and then. Each beat lifts body and rider a little.
  On the ground it opens its wings every few seconds for a beat or two (`_ruffle`). The near wing goes behind the rider while it is raised (`EDGE_ON`), so he is always seen.
- Art: OpenArt, `assets/art/mounts/beasts/source/griffin.png`, `griffin_leap.png`, `griffin_wing.png` (ids in SOURCE.md), cut by `tools/make_beasts.py griffin griffin_leap wing`. `nest.png`, `clouds.png`: `tools/make_nest_art.py`.

A blow in the saddle pushes the mount by `MountData.shoved` of what a man on foot would feel. The push is added to the step only, never kept as the mount's own
speed (`Player._physics_process`): kept, it grew every step and the horse bolted.

## Calling (31 Dec 2026)
- **H tapped** (`whistle`): the last mount he had (`Stable.called`, saved) comes to be under him, from wherever it was; in the saddle: he gets down and it goes home.
  **H held**: `MountWheel`, all twelve in a wheel (mouse, mouse wheel, a click or letting go of H). In the saddle the new one takes over at once, at the same speed.
- `MountCall.go(player, id)` is the whole of it: `why_not` (duel, boat, walls, indoors, water unless it `swims`), then on foot CAST 0.46 s with two fingers at his mouth (`Player.beckoning`, planted;
  a blow breaks it off) while glowing hoof or paw prints run in to him; then a ring, motes in its color (`MountData.glow`), and it rises from the hooves up (`form.gdshader`, `Mount.formed`).
- `Stable.bring`: a new node each time; the old one fades where it stands (`vanish()`), one of the other sort (griffin / ground) goes home (`vanish(true)`). Breath and skill rests are kept (`_tired`), so changing about rests nobody.
- G still calls the griffin the old way: it comes flying.
- Co-op: `mount_called`, `mount_comes` (`RemotePlayer.beast_comes`).
- The wheel's pictures: `tools/mount_wheel_pictures.gd` (needs a screen; run after a beast's looks change).

## Beasts (Manny's ten)
Lizard, pig, frog, wolf, ram, boar, stag, goat, bear, hedgehog: `Beast` (`game/mounts/beast.gd`, a `Mount`), numbers and words in `data/mounts/<id>.tres` (made once by
`tools/beast_builder.gd`; `-- again` overwrites). F at the board by the stable opens `MountPanel`: every mount alive, its skill and trait; the one chosen is his (`Stable.choose`, `Stable.mine`), H calls it.
For now all of them are free to take (testing); how they are earned isn't decided.

- **Space** is the beast's skill (rests are shown on the Dash button), its trait works by itself:
  lizard Quick Dash / fast in mud; pig Treasure Sniff / digs truffles (`Truffles`) and shows buried chests; frog Leap / swims (never deep water); wolf Predator's Sense / monsters and tracks
  (`BeastSense`); ram Headbutt / warmth; boar Rampage / hardly pushed; stag Graceful Sprint / tires slowly; goat Cliff Jump / no ground slows it; bear Mighty Roar / saddlebags (**V**, `SaddlebagPanel`,
  `Player.saddlebags`, saved with him); hedgehog Spike Roll / less harm while riding.
- **One skeleton for all**: `BeastRig` bends one painted side of the beast over 18 bones as a mesh, in the world's own pixels (cell 104x96, feet at 52, 78), `BeastGait` works out walk, trot, gallop, hop and what the skills do.
  No frames are drawn. Left half of the picture = the whole beast, right half = what stands before the rider. Posing costs about 0.04 ms.
- **Another beast**: a painted sheet with side, front, back and the two slants (`assets/art/mounts/beasts/source/`), its joints measured by hand in `BEASTS` of `tools/make_beasts.py`, a line in `tools/beast_builder.gd`.
  Mind its size beside the knight.
- Riding isn't stopped by a hit. Test: `tests/beasts_test.gd` (must print BEASTS TEST: PASS).
