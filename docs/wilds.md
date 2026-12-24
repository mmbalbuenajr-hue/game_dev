# The great forest

The land is `WildsGen.RECT` (1368×912 tiles, 20× the first map). The first map (`WildsGen.CORE`, 304×202, `test_map.tscn`, painted by
hand and by the build) stands in the middle at its old place and is always there; everything round it, at negative coordinates
too, is made from a seed as someone comes near and goes again behind him.

- `WildsGen` (`game/world/wilds_gen.gd`) only computes: ground, 110 ponds and lakes, roads from the four gates, trees, rocky
  land with iron (`iron_rock`), region names. The same tile always gives the same thing.
- `Wilds` (`game/world/wilds.gd`, group `wilds`) puts 24×24-tile chunks up and takes them down, a little each frame
  (`FRAME_MS`). Signals `chunk_loaded(key, chunk)` (a few frames after it stands, one a frame) and `chunk_unloaded(key)`.
  `settle()` after a teleport.
- **Water is there from the start** for the whole land (one TileMapLayer); ground tiles come with the chunks.

Rules for new code:
- Size of the land: `Wilds.land(tree)`, never `get_used_rect()`. Tiles may be negative.
- What the ground is: `wilds.atlas(cell)`; far things: `is_loaded(at)`, `is_open(at)`, `prop_at(at)`.
- Whatever lies about in the forest connects `chunk_loaded` for its share of a chunk and derives it from the chunk's key, so it is
  the same each time and for everyone in co-op.
- What is changed out there is remembered by place (Harvesting `_broken`, TreeRegrowth), and put right when the chunk is back.
- Monsters live round the players only (`MonsterSpawner.LIVING`): a dungeon-sized population that moves with them.
- The maps keep explored ground in pages (`Minimap._pages`); the world map zooms (wheel) and drags.
- Saves: `SaveGame.VERSION` 2; older games can't be loaded.
