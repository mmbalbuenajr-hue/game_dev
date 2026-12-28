# The farm

South-west of the town, below the farmstead (built 28 December 2026). It is the town's: Osric works it, Settlement counts what it gives; the hunter only looks,
walks through it and can't dig there (`FarmLand` asks `TownField.covers`).

| What | Where |
|---|---|
| Plots, their uneven outline, what closes them in, openings and gates | `TownPlan.PLOTS` (`border(id)`, `in_plot`), put up by `HomeStarter.fence_fields` |
| Yard: barn, ricks, carts, plough, apple trees, lantern posts | `TownPlan.YARD` |
| What grows when, plant spacing | `data/town/fields.json` (designer-editable) |
| Earth, rows of plants, flowers by the walls, crows, straw in the wind, the farmer's tasks | `TownField` (`game/town/town_field.gd`) |
| Wind, waves of light through ripe grain, parting, see-through, snow on plants | `game/town/crops.gdshader` |
| Ridges and furrows, clods, straw, wet, snow | `game/town/soil.gdshader` |
| Pictures | `tools/make_farm_art.py` from the sheets in `assets/art/farming/source/` |

## Growing

`fields.json` gives each bed, per season, a list of `[day, crop, stage, part harvested]`. Between two days of the same crop everything runs on evenly; the harvest only
in his working hours (`TownField.HOURS`), strip by strip from the north, leaving stubble and stooks. A new game starts with ripening wheat, flax and fat pumpkins.
**Everything follows from the calendar**, so it isn't saved and co-op sends nothing. A row of plants is one baked picture among `Entities` (y-sorted); only rows that
changed are baked again, three a look. Pumpkins came from the New World, after 1500: Manny wants them, so they stay (the one exception).

New crop: a row of six pictures (sprouts, young, half, nearly, ripe, remains) in the art tool, its `spacing`, and beds that use it. `tall` crops slow a walker (`WADE`).

## The farmer

Osric's work in the fields is `"at": "fields"` in `routine.json`: `TownField.work()` says what there is to do today (REAPING where cut and uncut meet, HARVESTING, PLOUGHING on bare
earth, WEEDING, WATERING). Whoever helps him ("together") does the same.

## Pieces (all craftable, Farmyard tab)

Dry-stone Wall and Wattle Fence join with each other, rails and gates (`Home.WOVEN`, pictures `_0`.. across, `_up` for a stretch that runs away from us). Field Barn, Hayrick, Stook, Farm Cart,
Harvest Cart, Plough, Harrow, Dung Heap, Wheelbarrow, Straw Beehives, baskets, Heap of Pumpkins, Heap of Field Stones, Fallen Wall, Apple Tree. A picture named `<piece>_<season>`
is used in that season (`Home._in_season`): the apple tree has four, the rest wear snow. High pieces turn see-through over whoever stands behind them (`Home.TALL`).

**Hanging Lantern** (`lantern_post`, `HangingLantern`): a `Lamp` whose lantern swings on its chain with the wind (`wind_at`: gusts travel from west to east), its light with it; 13 baked angles, so
the pixels stay straight. Lit from dusk on, burns charcoal or logs like every fire. `knock(way)` sets it going.
