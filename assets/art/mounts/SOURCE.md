# Mounts

## griffin (OpenArt, 2027-01-01; 3 pictures, 30 credits)
`gpt-image-2-5-sunburst`, 2k, medium. `beasts/source/griffin.png` (`jY16MMinLyLcnpSCZHEd`, made from the wolf's sheet: five views, wings folded), `griffin_leap.png` (`mdnZ3UdTDWbFqSqI733q`:
the same without wings), `griffin_wing.png` (`bXYn1kkzYVzL1sSyaLh3`: one wing from above and from below). `tools/make_beasts.py`. Nest and clouds: `tools/make_nest_art.py`.

## horse (PixelLab, 2026-12-25; 5 generations)
- `source/first_picture.png`: `create_image_pixen`, 64x64, seed 11, "full body bay horse ... medieval bridle ... saddle" (image `7006ddc0-5904-4de9-9342-4ef7e2f5c799`). Made 0.69x as large by script to fit the knight.
- Character `09fe4fdd-3af7-4356-bf66-552f3f75693c` (`create_character_pro_flash`, template horse, that picture as the first frame: only the rotations cost).
  **Its direction names are one step off**: "south" looks south-west, "south-east" looks south, "east" south-east, "north-east" north-east, "north" / "north-west" north, "south-west" west.
- `source/rotations.png`: the eight views (`pixelart_workbench join ... --as sheet --columns 4`: south, south-east, east, north-east, north, north-west, west, south-west).
- `source/gallop_*.png`: animation group `5fb8b995-76b2-48f2-8a0f-8764d8080b90` (`animate_character`, pixminimax, 8 frames, 1 generation a direction): south-west (our west), east (our south-east), north-east.
- `tools/make_horse_art.py` cuts them out and makes the idle, the walk from the standing views, the
  `_front` sheets, `stable.png`, `straw.png`, `trough.png`, the hoof print and `data/mounts/horse_sheet.json`.
- **The front and back views are not PixelLab's** (those stand a little turned, so the rider sat beside the middle): they are drawn in
  `make_horse_art.py` as mirrored halves (`FACE`, `CHEST`, `RUMP`, `LEG`, `TAIL_ROWS`; `straight()`), dead straight, in the same colours.

## beasts (OpenArt, 2026-12-31; 12 pictures, 120 credits)
`beasts/source/<id>.png`: painted sheets by `gpt-image-2-5-sunburst` (2k, medium), one a beast, plus `frog_leap` and `hedgehog_ball`. `tools/make_beasts.py` cuts, shrinks and colours them and writes
`beasts/<id>.png`, `beasts/hedgehog_ball.png`, `board.png`, the truffle's icon and `data/mounts/beasts/<id>.json` (the bones).
