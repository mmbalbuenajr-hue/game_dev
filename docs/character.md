# The character: one skeleton, pieces that come and go

The goal (Manny): a modular character with one shared animation skeleton and interchangeable equipment. An animation is made once and every
armor has it; an armor is drawn once and has every animation.

| Part | Where |
|---|---|
| The moves | `tools/make_moves.py` -> `data/player/moves.json`, read by `CharacterMoves` |
| The pieces | `tools/make_rig_sets.py` -> `assets/art/rig/<set>/<view>/<piece>.png`, `data/rig/<set>.json` |
| Their fit by hand | `data/rig/<set>_fit.json`, made by `RigBench` (F10) |
| Putting it together | `CharacterRig` (a child of the Player) |
| What wears it | `ItemData.suit` = the set's name |

## Moves
3D poses of 17 joints, four to one frame of the old clip and smooth between them (so hits, trails and sounds keep their frames). Standing, walking,
running and scratching are written in the tool (`idle`, `walk`, `run`, `scratch`); the 23 others come from `paperdoll/tool_poses.json`. Only hands and
feet are placed; knees and elbows are worked out. One pose serves all eight sides. Standing and the guard breathe in their own time (`CharacterRig.SLOW`);
from one move into the next he blends for 0.09 s.

To change a move: edit it there, `python3 tools/make_moves.py look walk` draws stick figures (/tmp/moves.png), then look at it on the bench.

## Size and pixels
**He has the townsfolk's build and the world's own pixels** (Manny, 29 Dec 2026: "player does not have same proportion with npc / player head is too small, and
they don't follow same pixel style"): 27 px tall, the head nearly half of him, one px of his picture one of the world. Never draw gear finer than that.
The shading is soft and uneven, as it comes out when a painted picture is brought down ("dynamic and natural"), not flat hand-set colors.

## Pieces
15 for a set: `helm`; `torso`, `plate_r/l`, `upper_r/l`, `fore_r/l`; `tabard`, `thigh_r/l`, `shin_r/l`, `boot_r/l` (`CharacterRig.SLOTS`: which slot brings which). Five
views: south, south_east, east, north_east, north; west is mirrored.
- **Body and limbs** are kept 6 px to one of the world; the game turns them on the bones and only then brings them down, crisper and with an outline
  (`rig_stage.gdshader`): they turn smoothly and don't shimmer. **Draw pieces without an outline.** In the json `a` is where the piece hangs on its joint, `b` the next joint.
- **Heads and helms** are in the world's px already, touched up by hand in the tool (`HEADS`: faces, the Sovereign's slit). They are never turned, only moved by whole px.
  `a` is where the neck is.
- Per set in the json: `cloth` (shows in a gap: arms, legs), `ink` (its outline), `crisp` (how sharp its shading is), `cape` (`RigCape`: picture, five sides in a row).

Sets: `knight_body` (himself: shirt, trousers, boots; whatever slot is empty shows it), `knight`, `raven` (Raven Oath), `sovereign` (Storm Sovereign), and nine element armors (docs/elements.md). They mix freely, slot by slot.
Gear without `suit` (Slimeguard, Wolfpelt, Rootwarden: can't be made now) shows his own clothes until it gets pieces.

**A new armor**: a painted turnaround (five sides of the same man in the same pose, `assets/art/rig/source/<set>/`), its outlines and a line in `SETS` (`HEADS` for the helm) in
`tools/make_rig_sets.py`, run it (`look` shows the heads), import, `suit` on the three items, then look at it on the bench. No animation work.

## How it is shown
The pieces lie on a picture of their own (a SubViewport), brought down to the world's px on a second one. ChestLayer shows the body half of it and HeadLayer the
head half, so capes, water, sitting, riding and reflections work on them like on anybody. Where the head's outline falls on the body it is only a shadow. Neck and hips go by whole
px (`_joints`), so what is painted on him keeps its px while he breathes. `SkeletonRig.source` gives hands, sword, shield and sparks the same joints. It stops while he isn't seen. An arm
raised on the near side is drawn before the helm. The bag's picture of him is a rig of its own (`CharacterRig.still`), a dash's afterimages are pictures of him (`ghost`). His body sprite is
empty (`nobody_frames.tres`) and only keeps the clips and their timing. 

## The townsfolk
Since 30 Dec 2026 they are made of pieces too, on the same skeleton and the same moves (Manny: "let's implement same skeleton system"). Set `town_<who>` (`Player` meta `figure`):
bodies cut out of their own painted turnarounds by `tools/make_rig_townsfolk.py` (all twenty stand in the same pose, 25 px of the painting are one of the world, so one recipe
cuts them all; `HEM`, `ROBES`, `SIDE` say where somebody differs), heads the ones drawn by hand before (`make_townsfolk_art.drawn`). In the json `broad` and `tall`: the same moves on
longer or shorter bones. Whoever wears a gown has no legs, only boots. Work in the field goes smoothly from one stroke's frame into the next (`FieldHand.show(knight, style, beats)` ->
`CharacterRig.posed`). Out of sight they aren't drawn, standing still 15 times a second, moving 60 (`folk`). `<who>_still.png` is a picture of each for the menus, `<who>_abed.png` asleep.
**A new townsman**: a turnaround sheet like the others', a line in `PEOPLE`, `EY`/`LAST` (`cut_townsfolk.py`), run both tools.

## Capes
A cape (`RigCape`, `cape_fine.png`: six px to one of the world) hangs on the fine picture like every piece and is brought down with him: it can't move by whole px while his back
doesn't, which is what made capes shake. A soft spring draws it after him. **Take speeds from `drawn_ground()`**, never `global_position`: that stands still between two physics steps.


## Raven Oath
Manny's choice of five designs: a beaked mask under a hood, black steel, raven feathers, a torn cloth. `raven_helm`, `raven_plate` (with its cloak), `raven_greaves`, `raven_sword` (9 slash),
`raven_shield`; set `raven` (2 pieces: +1 offense; 3: +2 more and +15 max health); made at the workbench ("Raven"), and in a new hunter's bag to try it. Data: `tools/raven_builder.gd` (once).
A shield can have its own pictures from the side and from within: `ItemData.held_side`, `held_back`.

## The bench (F10)
Pick a piece, drag it, wheel = size, Shift + wheel = turn; watch it stand, walk, run and fight from all sides, slowly or held. Save writes the fit file
(an exported game: `user://rig/`, to be copied into `data/rig/`).

## What he holds while he stands and walks

`CharacterRig.GRIPS`: where his hands are for each way to hold something (from the middle of his hips, in his own directions), on top of idle, walk and sprint (`LOOSE`); both
bones of the arm are bent to it (`_take_hold`). `SkeletonRig.hold` chooses it for what is in the hand: work tools `trail` (level at his side, held in the middle, the head before
him: `SkeletonRig.TRAIL`; a sickle points down), torches `raise`. Never lay a tool across him: where it points is a direction of his (`points`), so it is right from all eight sides,
and it is behind him when his right hand is beyond him (`beyond`).

Townsfolk: `Townsman.carry(item)` puts an item in their hands: `Carried` says how (a mug in one hand, a pail hanging, all else in both arms before the belly) and makes the bag's
picture smaller (it is as big as a head). `carry_load` is for the fields: in both arms too, or `push` for the handcart (`FieldWork.SHAFTS`) and the plough. With full hands the tool
is put away (meta `laden`).
