# The seasons

Spring → Summer → Autumn → Winter, 14 days each, and from the second year on **The Long Dusk** in winter's place (below); a day is 20 real minutes (16 segments of 75 s), a year 56 days
(18 h 40 min). A new game starts on spring's first day. **F7** runs on to the next season (debug: the days in between happen, the look turns slowly), the five buttons under
the clock switch at once and skip the days (`SeasonButtons`, `SHOWN`; `Seasons.jump_to`), **T** runs time 30×.

## Only in the forest

`Seasons` (`game/seasons/seasons.gd`, group `seasons`) is made by the forest's map script (`test_map.gd`) and stands
nowhere else. Every system asks `Seasons.of(tree)` / `Seasons.now(tree)` (its `SeasonData`) and treats **null as "as
usual"**. A dungeon's map simply doesn't make one: no snow, no seasonal monsters, no frost on crops. `GameClock` only
keeps the time (season, day, how the day is split).

## What a season is: `data/seasons/<id>.tres` (`SeasonData`, designer-editable)

| | Spring | Summer | Autumn | Winter |
|---|---|---|---|---|
| Day / dusk / night (segments, mid-season) | 8 / 4 / 4 | 11 / 2 / 3 | 7 / 5 / 4 | 5 / 4 / 7 |
| Weather | rain most days | clear, short thunderstorms | fog on 65% of mornings | snow, blizzards, no rain |
| Monsters | more slimes, Mossback | spiders ×2, Venomweaver | wolves, boars, Autumn Rootling | Frost Slime, Winterfang, Frostbound Goblin |
| To gather (F) | wild garlic, primrose | bilberries, sunwort | penny buns, mushrooms, nuts | rosehips, frostbloom |
| Crops | carrot, cabbage, turnip; grow ×1.5 | carrot, barley | carrot, cabbage, turnip, leek | leek (hardy), slower |
| Fish biting better | roach, perch, tench | koi, catfish, carp | eel, sturgeon, pike | ghostscale trout, bream |

Weather chances are in each `WeatherType.season_weights` (order autumn, winter, spring, summer); what has weight 0 in
the new season gives way when it comes. Critter shares are by `CritterData.kind`, fish by id, both 1 when missing.

## The Long Dusk (`long_dusk`)

The first year has its winter; every later year The Long Dusk stands there instead (`GameClock.year()`, `_season_after()`).
- **No day**: 10 segments of dusk, 6 of night; `SeasonData.dusk_darkness` / `dusk_light` / `night_light`. Its weather is
  `gloom` (thick violet fog, `WeatherType.fog_color`, `thick`), with overcast, fog and storms between.
- **Light matters** (`SeasonData.dread`, `Seasons.in_dread(at)`): away from any light he regains stamina and mana at half speed.
  Corrupted monsters (`MonsterData.corrupted`) hit ×1.3 out of the light and take 30% more in it (`NightVision.lit(tree, at)`:
  every `night_light`). Fire Torch, or the **Horn Lantern** (workbench: stones, sticks, charcoal, plant fiber), which doesn't burn down.
- **Monsters**: the six kinds of the forest, corrupted (`dusk_*`, leave dusk shards; duskwood from the rootlings), and the
  Gloom Wisp (wisp essence).
- **Shrines** (`Shrines` / `Shrine`, `game/seasons/`): eight in the forest, on the minimap. F with 3 dusk shards kindles one: it
  heals, refills the potions and stays a light and a resting place. The fourth wakes the **Duskwarden**
  (`game/monsters/duskwarden.gd`, 520 health, once a season): claws, roots under whoever stands still (`RootBurst`: step off
  the ring), wisps when hurt. Leaves the Dusk Heart. Boss bar: `game/ui/boss_bar.gd`.
- **Plants**: nightbell and gloomcap, open only in the dark: they close when a light comes near (put the torch away).
  Crops die on its first morning, as in winter. Wat stays by the town (`stay_near`).
- Nothing is made of the new materials yet (dusk shards aside).

## Look

- **Pictures**: `assets/art/seasons/<season>/<same file name>.png`, same size as the usual one, baked by
  `tools/make_season_art.py`. `Seasons.dress(sprite)` puts the season's on; things placed later (stumps, young trees,
  regrown grass) dress themselves. A new prop: add it to that script (wild things: `tools/make_forest_art.py`). No picture = it looks the same all year.
- **Wild things** (trees, stumps, rocks, wood, bushes, ferns, grass): `tools/make_forest_art.py` cuts them from the sheets in
  `environment/forest/source/`, 15 px to the metre, with their shadow. Summer is the usual picture; spring: young leaves, the cherry in blossom; autumn:
  turned, and here and there already bare; winter: the same tree's bare boughs with snow, ferns beaten down; The Long Dusk: nearly bare.
  Several of a kind (`_b`, `_c`, `Seasons.kinds_of` / `which(at, count)`): which one stands at a spot is always the same, from the air too.
  **A tree's stump is the foot of that very tree** with its rings on top (`stump_oak`, `stump_cut` (lime), `stump_birch`, `stump_birches`, `stump_elm`,
  `stump_dead`; `Harvestable.cut_width`). After a change: make_forest_art, make_forest_catalog, `--import`, `tools/forest_props_builder.gd` (then
  put back the camp's and ponds' scenes with git, only their ids change).
- **They live** (`Breeze`, `sway.gdshader`, `tall_grass.gdshader`; shader globals `wind_blow`, `stir_0..7`): gusts run over the land from west to east, as
  strong as `Weather.wind`; leaves flutter; low plants part for townsfolk, beasts, monsters and other hunters near the view (the player's own
  body bends them through `PlantReactor`); falling leaves drift with the wind (`Ambience`). New walkers: add their group to `Breeze.WHO`.
- **The ground** (`ground.gdshader`, `tools/make_ground_art.py`): the Ground layer's tiles only say where grass and bare earth are, corner by corner.
  What is seen is worked out pixel by pixel in the world: the line between them wanders and is tufted, the grass has bare patches and the earth green
  ones, stones lie along the paths, the tone changes slowly over the land; nothing repeats. Moss lies in the damp hollows and old leaves where
  the wind left them (most in autumn). Pictures: `seasons/<season>/ground.png` (turf | earth | moss | old leaves) and
  `tilesets/forest/ground_noise.png`. The tileset's own drawn edges are no longer seen (they still give each season its colours). The town's streets
  stray and change width in `TownPlan.ground` (then run `tools/town_layout.gd`).
- The daylight colours (`DAYLIGHT` in `make_ground_art.py`): olive-tan earth and yellowish grass, about half again as light as before 0.1.152 (Manny: "not too gloomy"; measured against Stoneshard).
- **Turning**: props change one by one over `turn_seconds` (90 game s), the ground (`ground.gdshader`) in patches, with
  flowers, fallen leaves or snow drawn on it. A loaded game or a jump shows the season at once (`turned` = 1).
- **Air**: petals, leaves (`Ambience.set_drift`); snow and blizzards in `Weather` (`snow`, `wind`). Minimap colours:
  `Minimap.SEASON_LOOK`. The name of the new season: `SeasonCard`.
- **Ice**: the seven ponds freeze from the banks (`Seasons.ice`, `frozen_at(at)`, `pond_water.gdshader`) and can be
  walked on; Duskmere Lake never freezes (its banks stay solid through `LakeWall`, group `water_wall`). When the ice goes,
  whoever stands on it is put on the bank. No fishing through it.
  **It is slippery** (`Seasons.slippery(tree, at)`): he is slow to get going and to turn and slides on (`Player.ice_acceleration`,
  `ice_friction`; a sprint, a dash or a blow carries him far; ice flies and scrapes, `_skid`), the horse too (`Mount.ride`), and monsters, so
  a charge on the ice goes past him; `MonsterData.sure_on_ice` (the winter kinds) keep their feet. The townsfolk know how to walk on it.
- Footprints in snow are deep and blue; falling snow fills them.

## Monsters

New: Woodland Spider (venom), Wild Boar (charges), Goblin (packs of three). Seasonal kinds are listed only in their
season and always leave their own material: Frost Slime → Frozen Gel, Winterfang → Frost Fang, Autumn Rootling → Amber
Bark, Venomweaver → Toxic Silk, Mossback → Mossback Hide, Frostbound Goblin → Frostbound Leather. (Nothing is made of
them yet: the armour recipes are still switched off.)
`MonsterSpawner` keeps the season's numbers: `turn_over()` swaps kinds out of everyone's sight.
`MonsterData.hit_chill` (slows him, `Player.chill_speed`) and `hit_poison` / `hit_poison_time` work unless he blocks.

## Plants, crops, Wat

`Forage` (group `forage`, saved): laid out from the day alone, so co-op players share them; afresh every 5 days.
`CropData.seasons` / `hardy` / `seed_item`: sowing out of season is refused, the first winter morning withers what isn't
hardy, a harvest gives seeds back, and cut tall grass sometimes holds a seed of the season (`TallGrass.seed_chance`).
Wat has lines for each season, replants what he fells in spring, and stays by the fire in a blizzard.

Data is made once by `tools/season_data_builder.gd` (existing files are kept).
