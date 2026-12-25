# Farm animals

Code `game/animals/`: `livestock.gd` (`Livestock`, group `livestock`, made by Main: herds, pens, days, care), `farm_animal.gd` (`FarmAnimal`: one on its feet, only
to look at), `animal_panel.gd` (F at a house or trough), `animal_data.gd` (`AnimalData`, `data/animals/<id>.tres`, designer-editable). `game/npc/herdsman.gd`: Hodge.
Data made once by `tools/animal_data_builder.gd`; animals drawn by `tools/make_animal_art.py`, houses, troughs and item icons by `tools/make_pasture_art.py`.

| | House (room) | Eats | Gives alive | Slaughtered |
|---|---|---|---|---|
| Hen | Chicken Coop (10) | barley, seeds, nuts | an egg a day, feathers | fowl, feathers |
| Cow | Cattle Barn (4) | grass, hay | milk, 2 a day | beef, hide, fat |
| Sheep | Sheep Fold (6) | grass, hay | wool (shorn every 9 days, spring to autumn), some milk | mutton, wool, hide |
| Pig | Pigsty (5) | any vegetable, mushrooms, nuts, barley | young ones, fast | pork, much fat, hide |
| Goat | Goat Shed (5) | grass, hay, plant fiber, sticks | milk, 1 a day | mutton, hide |

## How it works
- A **herd** belongs to an animal house (`Furnishing.use` &"animals"). Its **pen** is what a fence (`fence`, `pen_gate`, or house walls) closes in from the tile before the
  house; without one they stay within `LOOSE` tiles. Feed and water count for the whole pen; racks and troughs only show them, and take feed (F, or used on them).
- Fences join by themselves (`Home._draw_fence`). Gates open for people, never for beasts; townsfolk walk through them.
- Once a day (`day_of`): they eat (cattle, sheep and goats graze for free in spring and summer, mostly in autumn), drink (rain fills the trough), give by how happy they are,
  grow, and two happy grown ones have a young one after `breed_days` while there is room. **Nothing ever starves**: hungry ones only give nothing.
- At night and in storms they are under their roof. F beside one pats it: it is happier for it, once a day.
- The panel: beasts (right click slaughters his own grown ones), feed, water, what waits, a heart with the young one on its way.
- He starts his own: build a house (workbench, Farmyard tab), fence it, buy live animals from Hodge and click an empty place. Taking the house down leaves the animals to pick up.
- Hay: cut tall grass with the sickle (`TallGrass.hay_chance`), or buy it.

## Hodge the herdsman
Looks after the town's five herds (`TownPlan.PENS`): fetches feed from the stores, fills water, collects, shears, slaughters one when a house is full, makes hay, butter and cheese.
Half of it goes to the common stores, the rest he sells, to the merchant and to the player. `Livestock.tend` is his work, on foot (`Herdsman`) and once every working hour (`hour`).
The haymaking in summer fills the stockpile (`Settlement.HAY_ENOUGH`). Bart cooks with it (mutton stew, omelette, roast fowl), Tam makes tallow candles.
The town's animals may be fed and patted by anyone, but only he takes from them.

## Made of it
Butter, cheese (kitchen table); herb omelette, mutton stew, cheese tart, roast fowl; tallow candles, arrows (nothing shoots them yet), padded gambeson (`ItemData.warm`: a cold blow
can't slow him), leather from raw hide (workbench, Trades).

Co-op: the host's days count; whoever changes a herd sends its whole state (`herd`). Saved as `herds`.
