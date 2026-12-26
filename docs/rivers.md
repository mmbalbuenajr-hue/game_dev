# Rivers, deep water, bridges and boats

Code `game/water/`, numbers `data/water/rules.tres` (`WaterRules`, designer-editable): speeds, stamina, the current, boats, leaves.

## Where they run
`RiverMap` works three rivers out of a few points and a seed: the **Withywater** (from the north past the town's west wall, round its south and
away south-east), the **Blackrun** (joins it in the south-east) and the **Hagswater** in the far west. Near the town they keep to their points, in the
wilds they wind by themselves; width and banks are noise. Only sums, so `WildsGen` (also on the worker's thread) asks it for the banks (`shore`).
Ponds keep away from rivers. `Rivers` (node, group `rivers`, `Rivers.of(tree)`) lays the water when the map starts, all at once, and carves the old
map: bare banks, whatever stood in the way goes.

**Fords** (`RiverMap.fords`): where a road crosses, and every 80-125 tiles. Shallow all across. The west road has the town's **bridge** instead
(`RiverMap.BRIDGED`, `Bridge.raise_first`: ordinary decks; games from before get it on loading).

A new river: a row in `RIVERS`. Keep it off `TownPlan.TOWN`, the old map's ponds, the lake and the townsfolk's `spots`. Changing the points moves water into what
players have built.

## How deep
One measure for all water, `FishingWaters.depth_at` (tiles from the bank, by the area's `shallow_max` / `medium_max`), for fishing, walking and the
colours. `river.tres`: shallow to 1.4 tiles, medium to 3.1, then deep; fords are capped. Ponds have no deep, the lake has.

| | On foot | Riding | Boat |
|---|---|---|---|
| Shallow | wades, slower; may run (`wade_sprint`), throwing up water at every step; may fight, fish, use tools | slower | slow (`boat_shallows`) |
| Medium | swims: strength goes, no fighting, tools, gathering, dash | no | yes |
| Deep | swims, slower and more tiring (`deep_speed`, `deep_stamina`) | no | yes |

`Wading` (child of every Player) does it: `state` DRY / WADING / SWIMMING, `Player.is_swimming()`. Without strength he swims slowly, after `drown_after` s he loses
health. He sinks by a negative `Player.lift`; a patch of the water's own shader is drawn over what is under it. Other players only get the lift.

Water is on physics layer 9 (`WaterRules.LAYER`). The player's mask leaves it out; **everybody else must have it: use `WaterRules.SOLID` for whatever asked for
layer 1** (monsters, townsfolk, animals, spawners, plots).

## Getting wet
`Soaking` (child of every `Wading`, so of every player on every PC): `amount` 0..1 and `line`, how high it reaches. Shallow water leaves him dry, running or not;
swimming soaks him through in a second or two; rain wets him slowly unless he is under a roof. It shows in `wet.gdshader` on his body and gear (darker, water
running down), falling drops and darker footprints, and the townsfolk remark on it (`greet_wet`). He dries in about half a minute (`WaterRules.drying`),
much faster when he runs (x2.5), gallops or flies (up to x5, `wind`), six times as fast by a lit fire, faster in summer. No penalty. Saved with him.

## The banks
The water's edge is drawn, not made of tiles: `Rivers.bank_at(world)` is the distance to a smooth, uneven shoreline, given to `pond_water.gdshader` as `bank_map`
(128 = the waterline) for rivers, ponds and the lake: a dark lip, wet earth, pebbles, light lapping at the edge. The `RiverShore` layer draws the land side.
Whatever must agree with what is seen (boats, reflections) asks `bank_at`, not the tile.

## The current
`Rivers.flow_at(world)` px/s: strong in the middle, weak by the banks and at fords. It pushes swimmers, a little waders, and boats with somebody in
them (an empty one is tied up). The shader (`pond_water.gdshader`) gets `river_map`: for each tile corner how far down and across the river it is; from that
come the streaks, the seen bed, white water at fords. `rain` rings every water. Rivers don't freeze.

## Bridges
`bridge_deck` (workbench, "River"): a Furnishing of the FLOOR layer with `use` &"bridge". From a bank tile by tile; ending in the water it is a jetty. Under a deck
the water tile loses its walls (`Bridge.open`), so monsters, animals and the townsfolk's grid cross by themselves. Things may stand on it (a lantern post). Axe or
shovel lifts it. A boat goes under; the deck is drawn over it. Docks, watermills and fishing stations: build on decks, ask `flow_at` for the wheel.

## Boats
`Boats` (group `boats`): the lake's own (id 0) and those made at the workbench (item `rowboat`): a click on water launches it, F boards, an axe takes an empty one apart.
Saved (`SaveGame.PARTS`) and told (`boat_new`, `boat_gone`, `boat_left`; the state carries the boat's id). Knocked out aboard: it is back where he boarded it.

## Art and sound
Our own: `tools/make_water_art.py` (decks, leaves, icons), `tools/make_water_sfx.py` (river loop, swim strokes). Data once: `tools/water_data_builder.gd`, `home_data_builder.gd`.
