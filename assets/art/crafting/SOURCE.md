# Crafting stations

`workbench.png` (27x26): the wooden workbench at the camp. PixelLab `create_1_direction_object`,
candidate 11, object `05a7385c-9036-4aa3-8e4d-94d6a1daa33f` ("rough wooden workbench with a
vice and a few tools", low top-down view, the forest palette). Drawn with its legs on the node
(`_build_workbench` in the build script).

`charcoal_kiln.png` (4 frames of 37x64: cold, then 3 burning; base point 19,61): the charcoal kiln at
the camp, a tall fieldstone tower kiln with iron bands, a chimney and an arched fire mouth. PixelLab
`create_1_direction_object`, size 64 (16 candidates, 10 generations), candidate 0, object
`e2d4b390-a6b0-46fb-9051-4e5fcb0c222e`, view top-down, palette = the 32 forest colours plus the camp's
five fire colours (8c2a14 c4461b e8792a f6b347 fde08a). Prompt: "medieval charcoal kiln: a tall round
tower kiln of rough grey fieldstone blocks, wide at the bottom and narrowing into a tall stone chimney
with a dark sooty opening on top, an arched firebox mouth at the front bottom with glowing orange
embers inside, iron bands, soot stains above the mouth, a little moss at the base, 3/4 top-down RPG
view, dark muted medieval forest colours". The picture as generated is `source/charcoal_kiln_pixellab.png`
(cut from the `pixelart_workbench inspect` preview); `tools/make_kiln_art.py` makes the frames from it
(cold: the embers turned to ash; burning: they flicker, with a red glow round the mouth).
