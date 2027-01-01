# The house and its things

Code `game/home/`: `home.gd` (`Home`, group `home`, made by `main.gd`), `furnishing.gd` (one kind of piece), `lamp.gd`
(fires, candles, tower lanterns), `storage_panel.gd` (chests), `home_starter.gd` (the town's house and yard).
Data `data/home/<id>.tres` (`Furnishing`), bag items `data/items/home_<id>.tres` (`ItemData.furnishing`), recipes
`data/recipes/home_<id>.tres` (workbench). All made once by `tools/home_data_builder.gd` (table `THINGS`): about 200 pieces, every
one can be crafted. Art `assets/art/home/home.png` + `data/home/art.json` + icons: `tools/make_home_art.py` (furniture from
PixelLab, `assets/art/home/SOURCE.md`; walls, floors, doors and rugs drawn there).

**Medieval only** (Manny): no glass, no framed pictures, nothing later than about 1500.

## Playing
- A piece in hand shows a ghost: click puts it down, right click turns it, hold for a row of walls or floors. A pickaxe (walls, doors), axe or shovel takes it
  away in two strokes (a shovel lifts floors and rugs), back into the bag. Chests must be empty, walls bare.
- Space closed in by walls and doors gets a **roof by itself**, seen from outside, open for whoever is in that house. In it: no rain, splashes, leaves, fog or puddles, hand torches and
  wall torches burn as in the dry, the rain sounds far off.
- Doors open by themselves for players, not for monsters. The walls on our side are cut down while he is inside.
- F or a click opens a chest or wardrobe (20): click moves a stack, right click one; the small buttons sort the chest or the bag (type, name, amount). Crates (8) and barrels (6) hold things too.
- **Shelves show what is in them**: the bookshelf (12) takes books, the dresser (8) tableware (`Furnishing.shelf` / `shelf_at`,
  `ItemData.shelf`; pictures `on_<item>_1..3` in `make_home_art.py` for one, two, three of it). The items are made at the
  workbench ("Books and ware", table `SHELVED`).
- **Every fire burns fuel** (`FuelFire`, `game/world/fuel_fire.gd`: the bonfire and every `Lamp`): charcoal or logs, put in by F or a
  click (`FirePanel`). Without it it goes out: no light, no resting. Pieces a fire holds and how long one lasts: hearth 6 (a
  day), torch and tower lantern 2 (4 days each), candles 2 (6 days). One he builds himself starts cold.
- **Beds** (F): at dusk or night everyone in bed sleeps till morning, healed; by day he just lies there. **Chairs, stools and
  benches** (F): he sits; a step gets him up. `RestPose` (`game/player/rest_pose.gd`): sitting is a shader on the idle clips
  (`seat.gdshader`), the sleeper is drawn by Home (`_draw_sleepers`). `Furnishing.use`, `places`, `blanket`, `seat_height`.
- **Things to do** (`Deeds`, `game/home/deeds.gd`; `Furnishing.use` is one of `Deeds.USES`): a grindstone puts an edge on his blades (+2 Offense for 10 minutes, `Player.whet`),
  the notice board tells the weather to come or who pays well for what, the bell rings (birds fly up), a rain barrel gives a drink, a wash tub washes, books and the like are
  read (`words`), a lute is played, a dummy is hit, and racks, baskets, pots and flower beds give something **once a day** (`gives`, `picked`; in somebody's yard it is
  theirs: `Relations`). New uses: a name in `USES`, a branch in `at`, `use` in the builder's row.
- **Roofs on posts** (`Furnishing.Layer.COVER`): three open sheds (shingle, thatch, stone; 6x3) and three awnings (canvas, red, blue; 5x2) go over whatever stands
  below; only their front posts are in the way. Dry underneath (`Home.sheltered`), not indoors. They turn see-through when he walks under them.
- **Kitchen** (6 tiles: work table, pot over the fire, oven, spit; F or a click, `KitchenPanel`, tabs with pictures): cooks everything.
  `Cooker` (`game/home/cooker.gd`, group `cooker`): one dish at a time in each of `pot`, `oven`, `spit`, on game time, only while the
  fire burns; the ready dish waits there. **Cooking pot** (workbench: 6 stones, 3 sticks): put on the bonfire (`Campfire.hang_pot`), it cooks
  the basic dishes. Recipes: station `pot` (basic), `stew` (kitchen pot only), `oven`, `spit`, `kitchen` (work table), `Recipe.cook_seconds`; made once by
  `tools/kitchen_data_builder.gd`. Advanced meals give a bonus for 10 minutes (`ItemData.meal`, `Player.set_meal`, one at a time, `MealBadge`).
- **Work table** (the kitchen's, or a counter): prepares food (recipes with station `kitchen`, table `FOOD`): cut carrots and mushrooms,
  crushed nuts, fillets of any fish (`ItemData.any_of` / `food_group`), then salad, fish platter, hunter's board (eaten with left
  click: `eat_health`, `eat_stamina`) and stew makings.
- **Wat** fells trees and burns charcoal, **Tam** the lamplighter feeds every fire (docs/town.md). Tests: `Settlement.at_work`.
- The hearth refills the potions. Wall torches also hang on the fort's log walls.
- The three chests in the town's house hold 999 of every piece (testing: `HomeStarter.STOCK`), the kitchen chest materials, fuel and food.

## How it works
- Pieces are keyed `Vector3i(x, y, layer)` by their north-west tile; layers FLOOR, RUG, WALL, THING, HUNG, COVER hold one piece per tile.
- A single door in a plain wall is as wide as a pair (`DOORWAY` 24 px clear): it takes half of the wall on either side (`_fit_doorways`, `_wide`); beside a window or a corner it stays narrow.
  Hang nothing right beside it.
- `_settle()` floods from outside: what it can't reach is indoors. `is_indoor`, `is_roofed`, `is_taken`, `is_solid`,
  `Home.sheltered(tree, at)` (also a fort's tower). New rain-like effects: use `roof_clip.gdshader` (see `_clip_weather`).
- Many pieces at once: `Fort.batch(true)` … `batch(false)`, so the ground is cleared in one go.
- Co-op events `home_put`, `home_gone`, `home_open` (a chest in use is locked for others), `home_store`, `home_fuel` (and `fort_fuel`), `slept`.
- The town's plan is `TownPlan` (docs/town.md), his own house `HomeStarter`. Raise `Fort.TOWN_PLAN` when the camp's walls move: older saves then get
  the new walls and keep what was built outside.
- To add a piece: a row in `THINGS`, its picture in `make_home_art.py`, run both.
- Sizes: 15 px to the metre, he is 27 px tall. `SIZE` in `make_home_art.py` says how big each piece is; `squeeze()` takes rows and
  columns out of the PixelLab picture, so it stays crisp. Flames are taken off the pictures (`unlit`) and drawn moving.

## Walls and roofs (Manny's reference: the look and proportions of Stoneshard; all drawn by us)
- Walls stand `Home.WALL` 44 px (he is 27, a door 35). `Furnishing.look`: `log` (`wall`, `window`, `door`), `stone` (`stone_*`), `daub` (`daub_*`: plaster between timbers), `ochre_` and `white_` limewash, `board_` weathered boards, `raised_` boards on stone feet (a granary), `ashlar_` cut stone. Art: `tools/make_house_art.py`.
- The stuffs (thatch, shingles, boards, logs, field stone, plaster, planks, flagstones), the doors, windows, chimneys, dormers and ivy, and nearly all furniture come from OpenArt sheets
  (`assets/art/home/source/oa_*.png`, ids in SOURCE.md), cut and shrunk to our pixels by `tools/make_house_sheets.py` (`PIECES`: where each lies and how big it is here; `sewn()` makes a stuff
  that goes on without a seam). `make_house_art.py` builds walls and roofs of them, `make_home_art.py` everything else. Floors are pictures of 8x8 tiles, walls of 8 tiles, so nothing repeats at once.
  Wood that stands on wood gets a dark edge (`OAK`): give new oak pieces one.
- Windows are lit from dusk till the townsfolk are in bed (`Home._light_windows`, `window_light`, `lit_windows` for NightVision).
- Yard pieces to put against a house: wood shed, lean-to, goods under canvas, rain barrel, clothes line, cart wheel, tools, ladder; on a wall: painted shield, rope and horseshoes.
- `Home._raise_roofs()` (from `_settle`) finds every closed house (`houses`: tiles, fronts, roofs, cut), cuts its plan into rectangles and covers each with a `Roof` (`game/home/roof.gd`): a long
  slope, or a gable with its front to us; `thatch`, `shingle`, `red`, `grey`, `board`, `slab` (stone) or `turf`. What he builds himself: wide houses get a gabled wing, narrow ones a gable, stone shingles, plaster thatch, logs any. The town's
  own: `TownPlan` "look" and "roof" ([stuff, "long" / "gable" / "west" / "east", little windows]); his: `HomeStarter.LOOK` / `ROOF`.
- **Nothing about a roof is straight** (Manny): the ridge sags (`_sag`, `_sink`), courses and gable edges waver (`_bend`), eaves and sides are ragged (`_fray`,
  `ragged()` in `make_house_art.py`). Keep that in new pieces.
- **Upper floors**: a stair to the loft (`&"loft"`, a store) inside gives a house one, 30 px of wall more with lit windows (`Roof.STOREY`, `_upper`); in `TownPlan` "roof" the fourth
  and fifth entries say of what and where ("wing" / "all").
- A chimney stands over every hearth, kitchen and forge and smokes while it burns; little gables over doors; ivy; snow in winter (`_snow` swatches).
- A roof is painted once into one picture (`Roof._bake`, shared by like roofs): hundreds of small cuts drawn live cost far too much.
- A roof fades when he walks behind it. Under a closed roof nothing of the inside is drawn (`_show_inside`), nobody's words show (`is_hidden`), and nothing can be used through the wall (`_is_with`).
- Roofs are on light layer `Roof.LAYER`: lamps indoors don't shine on them; give every new outdoor light `range_item_cull_mask = 1 | Roof.LAYER`.

## The farm's pieces

Walls of field stone, wattle, the barn, carts, lantern posts and the rest: docs/farm.md. The old `fence` is called Rail Fence now.

## What a tool can take down

- **Any** house, the town's too, from inside or outside (Manny: players will build them all one day). The **pickaxe** breaks walls, windows, doors and the
  fields' stone walls (what hangs on a wall comes off first), the **axe** takes furniture, hung things, fences and roofs on posts, the **shovel** floors and
  rugs (`Home._layers_for`). An axe on a wall only rings: "I need a pickaxe for walls."
- **The roof stays** over a house with holes in its walls (`_holes`, saved): a hole counts as the wall it was, one can walk in through it, and what stands right
  behind it is seen. When more than half of the walls are gone the roof falls in (`_too_weak`, `_crash`), and then everything in the house is drawn.
- Games saved before the roofs held have the town's broken houses mended once (`towns`).
