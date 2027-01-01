# The great forest

The land is `WildsGen.RECT` (1752×1200 tiles, 34× the first map; it was 1368×912 before the giants' lands: rivers got an "up" part and roads longer ends, nothing within moved). The first map (`WildsGen.CORE`, 304×202, `test_map.tscn`, painted by
hand and by the build) stands in the middle at its old place and is always there; everything round it, at negative coordinates
too, is made from a seed as someone comes near and goes again behind him.

- `WildsGen` (`game/world/wilds_gen.gd`) only computes: ground, 110 ponds and lakes, roads from the four gates, trees, rocky
  land with iron (`iron_rock`), region names. The same tile always gives the same thing.
- `Wilds` (`game/world/wilds.gd`, group `wilds`) puts 24×24-tile chunks up and takes them down, a little each frame
  (`FRAME_MS`). Signals `chunk_loaded(key, chunk)` (a few frames after it stands, one a frame) and `chunk_unloaded(key)`.
  `settle()` after a teleport.
- Rivers: [rivers.md](rivers.md).
- **Water is there from the start** for the whole land (one TileMapLayer); ground tiles come with the chunks.

- **From the air** (`FarLand`, `game/world/far_land.gd`, node right under the plots): every chunk is one flat picture, painted once in a
  SubViewport with the ground's own shader. While he flies high (`Wilds.is_flat(tree)`) no real chunks are put up and those there are
  hidden, with whatever runs about between them; the real land comes up where he hovers or wants to land (`ready_for(at)`: Mount waits for
  it, a moment). A felled tree, cut grass, plots and buildings are on the pictures as they are (`_gone`, `_mown`, `_bare`, `far.changed`).
- **Beside the game** (`LandWorker`): what grows where is worked out on a thread of its own, one job at a time (the web build has no
  threads: 3 ms a frame). Ask `wilds.knows(key)` before `wilds.data(key)` in anything that runs every frame. The worker must not touch the scene.

- **The farther out, the older and darker** (`Lairland.wild`, docs/factions.md "Lairlands"): old trees close together, undergrowth, litter, fewer flowers, signs of what lives there.

Rules for new code:
- New props out here: add them to a pool of `WildsGen` or to `FarLand.setup`'s names, or they are missing from the air.
- Size of the land: `Wilds.land(tree)`, never `get_used_rect()`. Tiles may be negative.
- What the ground is: `wilds.atlas(cell)`; far things: `is_loaded(at)`, `is_open(at)`, `prop_at(at)`.
- Whatever lies about in the forest connects `chunk_loaded` for its share of a chunk and derives it from the chunk's key, so it is
  the same each time and for everyone in co-op.
- What is changed out there is remembered by place (Harvesting `_broken`, TreeRegrowth), and put right when the chunk is back.
- Monsters live round the players only (`MonsterSpawner.LIVING`): a dungeon-sized population that moves with them.
- The maps keep explored ground in pages (`Minimap._pages`); the world map zooms (wheel) and drags.
- Saves: `SaveGame.VERSION` 2; older games can't be loaded.

## The old graveyard
North of the west road, about 60 tiles out of the west gate (`OldGraveyard`, `game/world/old_graveyard.gd`): a ruined wall round forgotten graves, tombs, a
mourner and a crypt chained shut (its inside is not made: dungeons come later). `PLAN` is the place, a sign to a tile; `WildsGen._graves` stamps it into the
land instead of what would grow there, `PATHS` are its trodden ways. By a stone its words show (`EPITAPHS`), F at the gate rattles the chain, by night there is
mist and pale lights that show a little ground (`night_light`), only while someone is near. Named on the minimap; on the world map once he has been there.
Art: `tools/make_graveyard_art.py` (all our own) -> `make_season_art.py` -> `--import` -> `tools/graveyard_builder.gd` (the scenes, `ruin_*.tscn`).
Another landmark: do it the same way.
