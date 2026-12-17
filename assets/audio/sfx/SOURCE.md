# Foliage and harvesting sound effects

Synthesized from shaped noise by `tools/make_sfx.py` (deterministic seeds; re-run to regenerate,
tune the recipes there). Mono 16-bit WAV, 44.1 kHz. No third-party audio.

| Set | Files | Used by (`sound` in data/world/forest_props.json) |
|---|---|---|
| grass_rustle | 5 | grass clumps, grass tuft |
| leaves_rustle | 4 | ferns, bushes, leafy shrub, sapling |
| twig_snap | 4 | twig shrubs, dead bush/sapling, brambles, sticks, branch |
| tree_bump | 3 | leafy trees (trunk thud + leaves overhead) |
| trunk_knock | 3 | dead tree, broken dead trunk |
| axe_chop | 4 | each axe hit on a tree, stump or log (harvestable.gd, fx wood) |
| tree_fall | 2 | a felled tree giving way (creak, tearing crack) |
| tree_crash | 2 | the trunk landing (thump, snapping branches, leaves) |
| wood_break | 3 | a stump or log coming apart |
| pick_hit | 4 | each pickaxe hit on stone |
| rock_break | 3 | a rock bursting into rubble |
| tool_clink | 3 | an axe or pickaxe glancing off something it can't break |
| pluck | 3 | picking mushrooms |
| dash_whoosh | 3 | the player's dash (game/player/player.gd) |
| skill_slash | 3 | Wide Slash (right click), played on the hit (data/skills/wide_slash.tres) |
| skill_thrust | 3 | Piercing Thrust (R), played on the hit (data/skills/piercing_thrust.tres) |
| potion_drink | 3 | drinking a potion (Q / E; data/potions/) |
| crow_caw | 3 | a crow cawing now and then (data/critters/crow.tres) |
| squirrel_chitter | 2 | a startled squirrel (data/critters/squirrel.tres) |
| wings_flap | 2 | crows taking off (data/critters/crow.tres) |
| frog_croak | 3 | frogs croaking among the reeds (data/critters/frog.tres) |
| water_plop | 2 | a frog leaping into a pond (game/critters/critter.gd) |

Each set has a `<set>.tres` AudioStreamRandomizer (made by `tools/build_prototype_scenes.gd`):
random variation without repeats, pitch spread ×1.12, ±2 dB. Loudness per set: `SOUND_DB` in the
build script. Foliage sets are played by `plant_reactor.gd`, harvesting sets by `game/world/harvestable.gd`
(`HIT_SOUND` / `BREAK_SOUND` per fx; twig and leaf debris reuse twig_snap / leaves_rustle), all on
the `SFX` bus. `python3 tools/make_sfx.py axe_chop pick_hit` regenerates just those sets.
