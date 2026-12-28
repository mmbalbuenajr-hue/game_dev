# Farming art

## PixelLab (`create_1_direction_object`, view top-down, the forest's 32-colour palette, tag `farming`)

| File | What | PixelLab object id |
|---|---|---|
| carrot_0.png | seeds in a soil dimple (stage 0) | b7e9baf4-a3da-4a02-86bc-625d0f8388c2 |
| carrot_1.png | sprout | 0b1cea56-541a-4afb-9431-0fe1e4e2ca60 |
| carrot_2.png | young tuft | 2064292c-0a32-4490-b606-de44192e0001 |
| carrot_3.png | tall leaves | 5b7ce318-f361-4eb7-935e-bfd122a7eaac |
| carrot_4.png | grown, orange top showing (harvestable) | 74e9f7bb-a454-40a3-837c-23c5ea9f617d |
| withered_0..5.png | withered plants on the starting plots (dead carrot, dead carrot, dry stalks, dry stalks, dead weeds, dead weeds) | ed944770-2c0f-4eae-a2b2-ced67002e159, b4c9dbb3-f502-4962-8ea2-e55d9be16cc4, 3be17c9e-4f64-4275-894d-5a36f24c8b04, 3f8d2abe-8d97-4c5f-9726-87142c84ad8c, abdfc98f-d9c7-41b5-8740-d0db1e3bcab1, ee8d2db3-6362-45f2-afd3-037490b9e44d |
| well.png | old stone well with a wooden roof and crank (trimmed; base of the ring at 19,43) | 72afed7a-37a0-4fb3-b0eb-0079dc322b51 |

The carrot stages were picked from one 64-candidate 16px sheet (per-item descriptions "stage 1: a few
tiny carrot seeds in a small dark soil dimple" ... "stage 5: fully grown carrot ready to harvest, orange
carrot top showing in the ground under lush feathery green leaves"); the well from a 16-candidate 48px
sheet; the withered plants from another 64-candidate 16px sheet ("withered dead carrot plant...",
"dead wilted crop stalks...", "small clump of dead dry weeds..."). 10 generations each. Stages are 16x16, drawn on their tile, bottom-aligned (FarmLand).

## Made in code

- `soil.png`: tilled soil, `tools/make_farm_tiles.py` (4x8 atlas: neighbour-mask autotiles, rows 0-3 dry,
  4-7 watered).
- Item icons (bucket full/empty/in hand, carrot seeds, carrot): `tools/make_item_icons.py`.

## The town's farm (28 December 2026)

`plants.png` (12 crops x 6 stages, 4 wildflowers x 6; places in `data/town/farm_plants.json`), `lantern.png` (13 angles, out / lit) and the farm's pieces in `assets/art/home/home.png` are cut, made small and
brought to the game's colours by `tools/make_farm_art.py` from sheets made with OpenArt (`gpt-image-2-5-sunburst`, 2k, medium), kept in `source/`:

| Sheet | OpenArt history id |
|---|---|
| crops_1.png | eHFQOnXRyt3ogpdfVf8w |
| crops_2_and_flowers.png | srhFoFXqLUNSKkVoFDf0 |
| lantern_walls_fences.png | foHfd54puVGvG9eszWz0 |
| barn_apple_cart.png | TDpkvTzdI5cPz1H6Vioa |
| things.png | lDAleAfCkmK5ehUHR68R |
| (look of the whole, not in the repo) | tVuLV9Iz5AdfuYauUBpb, Dm7hRTiGsAHsGgV6m9M9 |

## Tools, ox and goods (28 December 2026)

OpenArt, model `gpt-image-2-5-sunburst`, text to image, 2k, medium: `source/tools_sheet.png` (history `1jrlcRSxjsp4ptRHVHV5`, 1:1) and `source/ox_goods_sheet.png` (`6mcVY0Lkk5bpD9qBvK93`, 4:3).
Cut, made small and outlined by `tools/make_fieldwork_art.py`: tool icons and `*_held.png`, crops, seeds, dishes, `loads.png` (+ `data/town/field_loads.json`), `ox.png` (6 walk, stand, low, graze, chew, tail, lie; 48 x 32),
`<crop>_0..4.png` (from `plants.png`). `handcart.png` (8 sides; empty, sheaves, sacks, pumpkins, roots, each with four turns of the wheels and then standing tipped on its shafts; 48 px) is a small solid model drawn by the same tool.
