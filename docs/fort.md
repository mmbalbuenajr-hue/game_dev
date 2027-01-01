# Wooden fort: walls, gates, towers, stairs

Code `game/fort/fort.gd` (`Fort`, group `fort`, made by `main.gd`). Art `assets/art/fort/fort.png` and
where each piece lies in it (`data/world/fort_art.json`), plus the bag icons: `tools/make_fort_art.py`.
Items `wooden_wall` / `wooden_gate` / `wooden_tower` / `wooden_stairs` (`ItemData.structure`), recipes with category
"Fort" at the workbench, 999 of each in the start kit for testing (`tools/survival_data_builder.gd`, `FORT`).

## Playing
- Put a piece in the hotbar and select it: a ghost shows where it goes (green / red). Click puts it down; hold and
  drag for a row of walls. Not in combat stance. Trees, rocks, water, plots and camp things block; plants are cleared.
- Pieces side by side join by themselves (corners, crossings, ends).
- A tower or gate put on a wall takes its place and the wall goes back into the bag. A gate needs a straight wall;
  two side by side make one wide gate. F opens and shuts it. Monsters come in through an open gate.
- Stairs lean on any free side. Walk up; the walkway runs on over gates and through towers.
- **Land closed in by walls** (gates count, open or shut; the house's walls too) stays as he left it: no monsters appear there, no
  trees, tufts, tall grass or wild plants grow back. What stands there already stays till he removes it. `Fort.enclosed(tree, at)`:
  ask it before anything new grows or spawns.
- A pickaxe takes a piece down in three strokes, back into the bag (not while someone stands on it).

## How it works
- A piece is one cell: 32x32 px (2x2 tiles). The walkway is `HEIGHT` 36 px up, stairs take `RUN` 48 px.
- Height: `Player.lift` / `on_boards`. His `global_position` stays the ground under him (sorting, saving, co-op); only his
  child nodes are raised (`set_lift`). `body_position()` is where he is on screen: use it for aiming and effects,
  `drawn_ground()` for the ground. Up there `Fort.carry` moves him (no physics) and keeps him on the boards
  (`height_at`), and tools, hits and pickups on the ground are out of reach; monsters can't reach above `CLIMB` px.
- Drawing order: each piece has a `back` node on its north edge (walkway, far stakes) and a `front` node on its south
  edge (log face, near stakes); towers a `roof` too. Gates draw their walkway in front, over whoever passes under,
  unless he is up there himself. What hides him turns see-through (`_fade_over`).
- The palisade (0.1.152): eight kinds of every wall piece (`_variant`), trunks of uneven thickness, height and lean cut from the OpenArt sheets by `make_house_sheets.py`, weathered,
  mossy at the foot, on field stones (`FOOT` px before the wall's line), withies round the rail; roofs on towers and gates. Stairs: split logs of uneven width let into two leaning trunks, a pole lashed to a few posts to hold on to, firewood stacked dry underneath (side stairs). In winter snow lies on them (`fort()` in
  `make_season_art.py`: run it after `make_fort_art.py`).
- Physics: pieces are solid on layer world; stairs have rails there and a full block on layer 8 `stairs` for monsters.
- The camp's own walls: `TownPlan.wall_cells()`, `TOWERS`, `GATES`, `STAIRS` (cells). They are ordinary pieces. A save
  keeps every piece; a save from before the camp was laid out anew (`TOWN_PLAN`) gets the new walls and keeps his own outside. `Fort.starter = false` in tests: open ground.
- Co-op events: `fort_piece`, `fort_stairs`, `fort_gone`, `fort_gate`; his height goes with his state.

Not there yet: monsters breaking walls, fighting from the walls (needs a bow or spear).
