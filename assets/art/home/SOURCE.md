# House and furniture

PixelLab `create_1_direction_object`, style images = our kiln `e2d4b390…`, treasure chest `164abace…`, workbench `05a7385c…`
(so the pieces match the camp), 40 generations in four sheets. All kept objects carry the tag `home` on PixelLab.
`source/*.png` are the kept candidates joined (`pixelart_workbench join`) and cut from the preview:

| Sheet | Cells | From review object | What |
|---|---|---|---|
| small.png | 32 px, 8 a row | 7292088b-56a8-41d4-87ef-d942a4687659 | torch, shelves, herbs, antlers, shield, banner, stool, basket ... |
| big.png | 64 px, 4 a row | 4bdc5639-35f4-4221-9c2d-c57dea7d8b70 | bed, bookshelf, dresser, counter, hearth ... |
| mansized.png | 32 px, 8 a row | 4272cf64-d569-42d6-ac34-4705d4e055f8 | crates, barrel, chest open / shut, chairs, stands, tubs ... |
| front.png | 64 px, 4 a row | acf051e1-bb99-4810-8e9a-e6e6b0cbc43a | tables, bench, fur bed, wardrobe, desk, bear hide |

`tools/make_home_art.py` picks them by cell and draws walls, floors, doors, the window and the rugs itself.
Books, tableware and food icons: `tools/make_shelf_icons.py` (drawn, no PixelLab). Flames: drawn in `make_home_art.py`.
Sizes: 32 px sheets for anything a man can lift or stand beside (he is 27 px tall), 64 px for beds, tables and tall cupboards.

Kitchen: PixelLab create_image_pixen `7ce63f54-2cfd-48cb-a8dd-a12877c74d5f` (source/), made ready by `tools/make_kitchen_art.py`.

## Trades pieces
Forge, ore seam, alchemy table, shop counter, market stall, grain bin, stock rack, drying racks, fuel bin, chopping block, lamp post, trade signs, coin / iron / leather / salve / ale icons and the need icons are drawn by script: `tools/make_trade_art.py`.

Loom, cutting table, jeweler's and carpenter's bench, training dummy, six more trade signs, and the icons of gems, rings, amulets and the lute: `tools/make_quarter_art.py`.

## OpenArt sheets (28 Dec 2026)
Model `gpt-image-2-5-sunburst`. Walls, roofs, floors, doors, windows and nearly all furniture are cut from these by `tools/make_house_sheets.py`; the older sheets above stay for the few pieces not redrawn.

| Sheet | What | History id |
|---|---|---|
| oa_roofs.png | thatch, shingles, plank roof, gable boards | H5DYwX69fceWWwWnLr6q |
| oa_walls.png | logs, field stone, plaster, oak floor, flagstones, rubble | PezzKWm01YYUH78ut5G3 |
| oa_furniture.png | 5 x 6 furniture | uk5yx51As3XnMobvQXZd |
| oa_objects.png | 5 x 6 household and yard things | wbWsylA0nywdiEQCOwy4 |
| oa_works.png | workshops, kitchen, animal houses, well | ywJcW3vaqBvZKYVpSRVC |
| oa_stuffs.png | turf, stone slabs, weathered boards, limewash, palisade logs, ashlar, footing stones | pxLqxHUJL7MyYBKTM02u |
| oa_trades.png | 5 x 6 craftsmen's pieces for the yards | UbDHf9GUJqU6yLevZDV2 |
| oa_rooms.png | 5 x 6 household, shop and wall-hung pieces | JyMw8iNqQWIamIiGBwl0 |
| oa_sheds.png | open sheds, awnings, tower cabin, gate doors and roof | lpnGETdjV7T4GzMW6fsm |
| oa_parts.png | doors, windows, chimneys, dormers, ivy, lean-tos, laundry, tools | 0lMACtvq1HpMT2ID3pPX |
