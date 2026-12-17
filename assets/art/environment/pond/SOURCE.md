# Pond plants and stones (PixelLab)

One `create_1_direction_object` review pack (32 px, 64 candidates, 10 generations), id
`f39bf478-218a-4a73-86de-a7f6ff89b7b6`, style images = four of the forest props (fern, grass_tuft,
bush_round, sapling) centred on 32×32, palette = the forest's 32 colours plus 22302f 334744 3e5551
4e6662 (water greens) 5a6b3a 6f7f45 (leaf greens) 8c8fb0 (violet petals) d8d2c4 (lily white).
22 candidates were kept as their own objects (tag `pond`).

Captures: `source/pond_sheet_0_15.png`, `source/pond_sheet_16_39.png` (`pixelart_workbench join <frame
urls> --as sheet --columns 8`); `tools/import_pond_art.py` cuts and trims them (PICKS lists candidate
index -> name): reeds_1..4, cattails_1..4, lily_pad_1..5, lily_flower_1..2, marshwort_1..3 (the
medicinal herb, picked with F for the `marshwort` item), pond_stone_1..2, sedge_1..2.
`tools/make_forest_catalog.py` adds them to `data/world/forest_props.json` (kind `pond` for the bank,
`lily` for the pads on the water).
