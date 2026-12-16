# Foliage sound effects

Synthesized from shaped noise by `tools/make_sfx.py` (deterministic seeds; re-run to regenerate,
tune the recipes there). Mono 16-bit WAV, 44.1 kHz. No third-party audio.

| Set | Files | Used by (`sound` in data/world/forest_props.json) |
|---|---|---|
| grass_rustle | 5 | grass clumps, grass tuft |
| leaves_rustle | 4 | ferns, bushes, leafy shrub, sapling |
| twig_snap | 4 | twig shrubs, dead bush/sapling, brambles, sticks, branch |
| tree_bump | 3 | leafy trees (trunk thud + leaves overhead) |
| trunk_knock | 3 | dead tree, broken dead trunk |

Each set has a `<set>.tres` AudioStreamRandomizer (made by `tools/build_prototype_scenes.gd`):
random variation without repeats, pitch spread ×1.12, ±2 dB. Loudness per set: `SOUND_DB` in the
build script. Played by `plant_reactor.gd` on the `SFX` bus.
