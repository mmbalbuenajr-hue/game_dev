# The house and its things

Code `game/home/`: `home.gd` (`Home`, group `home`, made by `main.gd`), `furnishing.gd` (one kind of piece), `lamp.gd`
(fires, candles, tower lanterns), `storage_panel.gd` (chests), `home_starter.gd` (the town's house and yard).
Data `data/home/<id>.tres` (`Furnishing`), bag items `data/items/home_<id>.tres` (`ItemData.furnishing`), recipes
`data/recipes/home_<id>.tres` (workbench). All made once by `tools/home_data_builder.gd` (table `THINGS`): 53 pieces, every
one can be crafted. Art `assets/art/home/home.png` + `data/home/art.json` + icons: `tools/make_home_art.py` (furniture from
PixelLab, `assets/art/home/SOURCE.md`; walls, floors, doors and rugs drawn there).

**Medieval only** (Manny): no glass, no framed pictures, nothing later than about 1500.

## Playing
- A piece in hand shows a ghost: click puts it down, right click turns it, hold for a row of walls or floors. An axe takes it
  away in two strokes (a shovel lifts floors and rugs), back into the bag. Chests must be empty, walls bare.
- Space closed in by walls and doors is a room with an unseen roof: no rain, splashes, leaves, fog or puddles, hand torches and
  wall torches burn as in the dry, the rain sounds far off.
- Doors open by themselves for players, not for monsters. The walls on our side are cut down while he is inside.
- F or a click opens a chest (20), crate (10), barrel (5), wardrobe, dresser, shelf or counter: click moves a stack, right click one.
- The hearth refills the potions. Wall torches also hang on the fort's log walls.
- The three chests in the town's house hold 999 of every piece (testing: `HomeStarter.STOCK`), the kitchen crate materials.

## How it works
- Pieces are keyed `Vector3i(x, y, layer)` by their north-west tile; layers FLOOR, RUG, WALL, THING, HUNG hold one piece per tile.
- `_settle()` floods from outside: what it can't reach is indoors. `is_indoor`, `is_roofed`, `is_taken`, `is_solid`,
  `Home.sheltered(tree, at)` (also a fort's tower). New rain-like effects: use `roof_clip.gdshader` (see `_clip_weather`).
- Many pieces at once: `Fort.batch(true)` … `batch(false)`, so the ground is cleared in one go.
- Co-op events `home_put`, `home_gone`, `home_open` (a chest in use is locked for others), `home_store`.
- The town's plan is in two places that must agree: `TOWN_*` in `tools/build_prototype_scenes.gd` (ground, camp pieces) and
  `Fort.CAMP*` / `HomeStarter` (walls, house, yard). Raise `Fort.TOWN_PLAN` when the camp's walls move: older saves then get
  the new walls and keep what was built outside.
- To add a piece: a row in `THINGS`, its picture in `make_home_art.py`, run both.

Not there yet: sleeping in beds, sitting, cooking.
