# Ambient critters

**Since 28 December 2026** the squirrel, crow, rabbit (a hare), butterflies, earthworm and all animals of the farm are cut from two OpenArt sheets (`gpt-image-2-5-sunburst`, 2k, medium) by
`tools/make_critter_art.py`: `source/wild_animals.png` (history id 8FLplRTlafgQoXcJZEdj) and `source/small_animals.png` (XtHKT6bx0mIHgWtKJYsh). What is said below of PixelLab's squirrel, crow and
rabbit and of the drawn butterfly and earthworm is history: don't run `tools/import_critters.py` for them again.

Cut into `<id>/<anim>.png` strips + `frames.json` by `tools/import_critters.py`; the build turns them
into `<id>/<id>_frames.tres` and `data/critters/<id>.tres`. Every critter is drawn facing **east** and
flipped in the game for west. Animations: `idle`, `move`, and `flee` (the crow's flight).

## PixelLab (Pro Flash characters, 32x32, view "low top-down", 2 directions, the forest palette)

Palette: the 32-colour "dark forest dusk" palette in `assets/art/environment/forest/SOURCE.md`.
Animations: `animate_character` mode `pixminimax`, east only, 8 frames, keep_first_frame false.

| Critter | Character id | Template | Animations (name: clip) |
|---|---|---|---|
| Squirrel | 503acb8e-72c5-4e8c-b402-9a2d3e52834e | cat | scurry: move, nibble: idle |
| Crow | b1de6d63-54bf-4648-8c7f-f54a37073e48 | custom | peck: idle, hop: move, fly: flee |
| Rabbit | 5f5ff8cb-1506-42a4-b007-325335411b36 | cat | hop: move, sniff: idle |
| Frog | 9bdbe9aa-ea4e-419f-8990-614cf7c7060e | custom (view "side", no palette) | hop: move, croak: idle |

(An earlier frog, 040224d6-978a-4fb2-9c16-9a195e477c44, came out muddy and is unused.)

Captures: `source/squirrel_crow_sheet.png` (40 px cells), `source/rabbit_sheet.png` (36 px cells) and
`source/frog_sheet.png` (32 px cells)
are `pixelart_workbench join character:<id>:east:<anim> ... --as rows` previews (18 px label header,
flat #1f252c background), rows in the order listed in `CAPTURES` in the import script.
To add an animation: animate the character (east), join the rows again, save the preview over the
source sheet and add the row to `CAPTURES`.

## Drawn by the import script (too small to generate cleanly)

- earthworm: 12x6, 6-frame inch-along crawl
- butterfly: 9x7, 4-frame flap, pale (tinted per critter from `tints` in its data)
- firefly: 7x7 glowing mote (blinks in the game, additive, on the NightFX layer)
- dragonfly: 13x7 side view, slate-teal body, glassy wings flickering (3 frames)
- fish: 13x7 seen from above, head east, pale (tinted see-through in the game), tail beating (4 frames)
- the ripple ring on pond water: `assets/art/fx/pond/ripple.png`, 6 frames of 17x11

The frog in the game is now drawn by `tools/make_river_art.py` (9 px; the PixelLab one was as big as a hen), as are the duck, duckling, heron and kingfisher.
