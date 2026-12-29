# The character: one skeleton, pieces that come and go

The goal (Manny): a modular character with one shared animation skeleton and interchangeable equipment. An animation is made once and every
armor has it; an armor is drawn once and has every animation.

| Part | Where |
|---|---|
| The moves | `tools/make_moves.py` -> `data/player/moves.json`, read by `CharacterMoves` |
| The pieces | `assets/art/rig/<set>/<view>/<piece>.png`, `data/rig/<set>.json` |
| Their fit by hand | `data/rig/<set>_fit.json`, made by `RigBench` (F10) |
| Putting it together | `CharacterRig` (a child of the Player) |
| What wears it | `ItemData.suit` = the set's name |

## Moves
3D poses of 17 joints, four to one frame of the old clip and smooth between them (so hits, trails and sounds keep their frames). Standing, walking,
running and scratching are written in the tool (`idle`, `walk`, `run`, `scratch`); the 23 others come from `paperdoll/tool_poses.json`. Only hands and
feet are placed; knees and elbows are worked out. One pose serves all eight sides. Standing and the guard breathe in their own time (`CharacterRig.SLOW`);
from one move into the next he blends for 0.09 s.

To change a move: edit it there, `python3 tools/make_moves.py look walk` draws stick figures (/tmp/moves.png), then look at it on the bench.

## Pieces
15 for a set: `helm`; `torso`, `plate_r/l`, `upper_r/l`, `fore_r/l`; `tabard`, `thigh_r/l`, `shin_r/l`, `boot_r/l` (`CharacterRig.SLOTS`: which slot brings which). Five
views: south, south_east, east, north_east, north; west is mirrored. 6 px of a piece are one of the world, and it is shown at half that, with the outline
put round the whole figure afterwards: **draw pieces without an outline**. In the json `a` is where the piece hangs on its joint, `b` where the next joint is.
`chin`: where the chin is from the root of the neck, for each view.

**A new armor**: the pictures in a new folder (cut from a turnaround like `tools/make_sovereign_parts.py`, or painted), its json, `suit` on the three
items, then fit it on the bench. No animation work. A piece that is missing isn't drawn.

His own head, and every old helmet and hood on it, are pieces too (`head_bare`, `head_<item>`, `tools/make_rig_heads.py`, from the old standing
frames: a head doesn't bend). So the plate and greaves of a suit can be worn with any headgear or none. Body and legs without a suit have no pieces yet: then all
of him uses the old frames (`ItemData.layer_frames`), so everything can still be worn with everything. There the collar stops short of his face
(`make_sovereign_armor.py`, `under_face`).

## How it is shown
The pieces lie on a picture of their own (a SubViewport, twice as fine), brought down with an outline (`rig_stage.gdshader`). ChestLayer shows the
body half of it and HeadLayer the helm half, so capes, water, sitting, riding and reflections work as before. `SkeletonRig.source` gives hands, sword, shield and
sparks the same joints. It stops while he isn't seen. An arm raised on the near side is drawn before the helm.

## The bench (F10)
Pick a piece, drag it, wheel = size, Shift + wheel = turn; watch it stand, walk, run and fight from all sides, slowly or held. Save writes the fit file
(an exported game: `user://rig/`, to be copied into `data/rig/`).
