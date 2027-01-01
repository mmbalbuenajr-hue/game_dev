# Animals great and small

Scenery that lives: it can't be hurt, isn't saved, and each player sees his own. `CritterSpawner` keeps the forest's round him (`data/critters/`, `game/critters/critter.gd`, water birds `water_bird.gd`);
`FarmLife` (`game/critters/farm_life.gd`, child of `TownField`) brings the farm's (`FarmCritter`) while he is near the fields. How many when: `FarmLife.SEASON`.

**Look: natural, never cute** (Manny): true proportions, small heads, no big eyes, muted colours, at their real size beside the knight (hare 22 px long, crow 17, sparrow 10). Pictures come from two OpenArt sheets
(`assets/art/critters/source/`), cut and made small by `tools/make_critter_art.py`; then run `tools/critter_builder.gd`. A new animal: a row in a sheet, a line in `ANIMALS`, one in the builder's `FPS` / `NEW`.

| Who | What it does |
|---|---|
| Carrion crow | pecks at worms, stubble and ripe grain, sits on stone walls, off when he comes; never within `Home.SCARES` px of a scarecrow |
| Butterflies (tortoiseshell, cabbage white) | from flower to flower (`TownField.blossom_near`); none in rain or storm |
| Honey bees | from the skeps to flax, beans, peas, pumpkins, apple blossom and the flowers by the walls, and home; few in the rain, none in a storm or in winter |
| Sparrows | in a flock along rails and walls, down to spilled grain (by the barn, cart, granary, on stubble), up together |
| Field mice | between the grain and the hay, mostly at night; the stalks stir and rustle where one runs |
| Barn owl | asleep on the barn's ridge by day; at night it watches, flies its round, drops on mice and carries them up |
| Ladybirds | on the leaves of vegetables; fly when touched |
| Earthworms, snails | out of the dug earth and round the vegetables after rain; a snail draws in when somebody is near |
| Grasshoppers | spring up before his feet in crops and tall grass, before his blade, and before the reaping farmer |
| Crickets | heard at night round the fields; the nearest falls silent when he comes close |

The scarecrows' tunics flap with the wind (`ScarecrowCloth`, 12 baked pictures).

## Of the forest
Red deer (a stag with one to three hinds) and foxes: `WildBeast` (`game/critters/wild_beast.gd`, group `wild_beast`), painted pictures on the mounts' and wolves' skeleton (`WildRig`, bodies `stag`, `hind`, `fox`
by `tools/make_wild.py`). They graze, move on, lift their heads when somebody is near, and bound away together long before he is there. `LandLife.herd(at, fox)` brings them just out of sight; deer not by
night, neither in a giant's land: **where the animals are gone, something worse lives**. The smallest ones of the lairlands: docs/factions.md "Life in the lands".
