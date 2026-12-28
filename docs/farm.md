# The farm

South-west of the town, below the farmstead (built 28 December 2026). It is the town's: Osric works it, Settlement counts what it gives; the hunter only looks,
walks through it and can't dig there (`FarmLand` asks `TownField.covers`).

| What | Where |
|---|---|
| Plots, their uneven outline, what closes them in, openings and gates | `TownPlan.PLOTS` (`border(id)`, `in_plot`), put up by `HomeStarter.fence_fields` |
| Yard: barn, ricks, carts, plough, apple trees, lantern posts | `TownPlan.YARD` |
| What grows when, plant spacing | `data/town/fields.json` (designer-editable) |
| Earth, rows of plants, flowers by the walls, crows, straw in the wind | `TownField` (`game/town/town_field.gd`) |
| Who does what, what lies about, the ox, the cart, the barn | `FieldWork`, `FieldHand` |
| Wind, waves of light through ripe grain, parting, see-through, snow on plants | `game/town/crops.gdshader` |
| Ridges and furrows, clods, straw, wet, snow | `game/town/soil.gdshader` |
| Pictures | `tools/make_farm_art.py` from the sheets in `assets/art/farming/source/` |

## Growing

`fields.json` gives each bed, per season, a list of `[day, crop, stage, part harvested]`. The crop and its stage follow from the calendar alone. The **part harvested is only the latest**: whoever works
there is ahead of it (see "The work"); it counts when nobody is near, when time runs fast (T) or when days are skipped. `yield` is what one tile gives. A new game starts with ripening wheat, flax and fat pumpkins.
A row of plants is one baked picture among `Entities` (y-sorted); only rows that changed are baked again, three a look. Pumpkins came from the New World, after 1500: Manny wants them, so they stay (the one exception).

New crop: a row of six pictures (sprouts, young, half, nearly, ripe, remains) in the art tool, its `spacing`, and beds that use it. `tall` crops slow a walker (`WADE`).

## The work (`FieldWork`, `FieldHand`, `game/town/`)

What the farmer does is real: **grain falls only where somebody cuts it, and nothing gets into the stores before somebody has carried it there.** `bed["done"]` says how far each row is: 0-1 harvested, -2 ploughed,
-3 sown, -4 harrowed.

- `FieldWork.plan(hand)` gives a townsman his next piece of work as a list of small acts (`["go", at]`, `["do", style, times, tool, on_hit]`, `["load", what]`, `["run", callable]` ...); `FieldHand.tick` does them one by one.
  `Townsman.hand` is set while he works in the fields. What is taken in hand is in `claims` (a row, a pile, the cart, the ox, the barn): one man to each.
- **Reaping**: from the south northward, so one sees them before the standing corn; several reapers go one behind the other like steps. Swaths are tied (`swath` -> sheaf on the shoulder -> `stook`), stooks are forked onto the
  **handcart** (there is one, eight sides, `handcart.png`; its wheels turn as far as it rolls, and let go it stands with its shafts on the ground: `FieldWork.cart_picture`) and brought to the field barn. Flax is pulled, not cut.
- **Vegetables** are pulled on his knees into a basket, **pumpkins** cut one by one into the cart; every other load goes to Jocelin's stall, the rest to the granary. Three baskets a day are picked for the pot from what stands ripe.
- **Threshing**: sheaves wait in the `barn`; two at a time under the flail, before the barn or, in the rain, in the granary; the sack is carried to the granary. A dozen sheaves are kept for wet days and winter.
- **Ploughing**: the ox (`ox.png`, home by the barn) draws the plough, two rows a pass, up and down; a helper sows from a basket at his hip behind it; then the harrow. The small beds are dug with the spade.
- Weeding (hoe), watering (bucket) when nothing presses; apples in autumn.
- **Helpers**: at the common hour ("together" in `routine.json`), and in the evening when the harvest is on (`lend_hand`, `Settlement.evening_odds`, `FieldWork.ABLE`). Osric likes them for it.
- **How a stroke looks**: `FieldHand.STYLES`: clip, frames, the tool's angle in each frame (seen from any side by `tool_pose`), which frame strikes, the sound. A new kind of work needs a line there.
- **Unwatched** (nobody within `NEAR` x 1.15): `keep_up` and `hour` reckon the same work quietly, so the town never goes hungry.
- Merchant: `fill_stall` gives her a few of whatever the granary has more than ten of; `plenty` makes it cheap when there is much and dear when there is little.
- Co-op: the host works; guests get `&"field"` (rows, piles, barn) and `&"ox"`, and the name of the style with each townsman's state. Saved with the settlement (`fields`).

## Stealing (`CropTheft`, `game/town/crop_theft.gd`)

F beside a ripe plant pulls it out: it is his, and it is theft. An eye by the F is red and open while a townsman sees him, shut when nobody does. `witnesses`: awake, out of doors, within `SIGHT` (less in the dark, in rain and fog, and
when he hides in tall corn), looking that way (or within `EARSHOT`), no house between.
- **Nobody saw it**: no harm done to any friendship.
- **Seen**: the farmer (`crop_theft`) loses most, every other witness (`saw_theft`) some, a good friend of his more. The nearest shouts; Osric drops his work, comes after the thief and tells him off. For `COOL_OFF` they won't talk or trade with him.
  When only others saw it, Osric has heard of it by the next morning.
- **The gap** (`bed["holes"]`, saved, sent) stays until Osric finds it (`FieldWork._mend`, "PLANTING ANEW") and sets a new plant, which grows back in about two and a half days. The harvest is smaller by what was stolen.
- **They find out**: a gap nobody saw being made gives Osric a shock when he comes to it: hands to his head, then the fist (`FieldHand.STYLES` `shock` / `rage`, `CropTheft.outburst`), a few words, and on with his work. A neighbour who
  passes within 62 px starts too (`Townsman.startled`), once for all the gaps there are.
- **By night** one of them gets up now and then (`keeps_watch`, role `crops`: one night in four, four in five for three days after a theft; mostly Osric, sometimes Hodge), walks round the fields with a torch, looks about, finds the gaps or a hunter who has no
  business there (only words), and goes back to bed. Not in winter, the Long Dusk or a storm.
- Words: `data/town/fields.json`, `words`. Co-op: a guest asks (`steal`), the host judges (`stolen`, `cross`).

## The goods

Every plant on the farm is an item with seeds: wheat, barley, cabbage, pumpkin, carrot, leek, pea, flax, turnip, onion, bean, kale; and apples. Made by `tools/farm_goods_builder.gd`; prices in `data/town/prices.json`. Wheat and barley are
both "any grain", nearly all the others "any vegetable". Flax becomes linen cloth (workbench, or Edith) and that a linen tunic. The hunter's own crops use the farm's pictures (`make_fieldwork_art.py`).
Not made yet, but wanted by Manny: the same plants growing wild where they make sense, and the hunter helping with the harvest for a share.

## Tools

`tools/make_fieldwork_art.py` makes every tool from one sheet: a 20 x 20 icon and a picture in the hand as long as the thing is beside a man of 27 px (15 px to the metre; axe 0.9 m, hoe 1.6 m). `tools/clean_tool_clips.py` took the ghost of a
second, blurry tool out of the digging clip. Scythe (wide strip of tall grass), threshing flail and hay fork can be made at the workbench.

## Pieces (all craftable, Farmyard tab)

Dry-stone Wall and Wattle Fence join with each other, rails and gates (`Home.WOVEN`, pictures `_0`.. across, `_up` for a stretch that runs away from us). Field Barn, Hayrick, Stook, Farm Cart,
Harvest Cart, Plough, Harrow, Dung Heap, Wheelbarrow, Straw Beehives, baskets, Heap of Pumpkins, Heap of Field Stones, Fallen Wall, Apple Tree. A picture named `<piece>_<season>`
is used in that season (`Home._in_season`): the apple tree has four, the rest wear snow. High pieces turn see-through over whoever stands behind them (`Home.TALL`).

**Hanging Lantern** (`lantern_post`, `HangingLantern`): a `Lamp` whose lantern swings on its chain with the wind (`wind_at`: gusts travel from west to east), its light with it; 13 baked angles, so
the pixels stay straight. Lit from dusk on, burns charcoal or logs like every fire. `knock(way)` sets it going.

## Fences and gates (`FenceArt`, `game/home/fence_art.gd`; pictures `tools/make_fence_art.py`)

Rail Fence: a lashed post on every second tile and wherever a fence ends, turns or meets a wall; the logs between lie over two tiles, four kinds, one in nine broken. Everything exists in five looks
(`_spring` moss and shoots, summer bleached with bindweed, `_autumn` wet brown with fallen leaves, `_winter` snow and icicles, `_long_dusk` dead), and `_soak()` darkens the wood while the ground is wet.

Gates (`pen_gate`) turn on their pin: `gate.png` holds the leaf at 36 angles x 5 seasons. `_swing` pushes it open away from whoever comes within `NEAR` (hunters and townsfolk), holds it while he is there, lets it fall shut and knock
against its post; `gate_creak` / `trunk_knock` sound, snow or leaves drop off it. The east one of two side by side hangs on the east. Worked out on every PC by itself, nothing is sent.

The old Street Cresset (`lamp_post`) is gone: `Home.put` makes a hanging lantern of it (older saves), its recipe is off.
