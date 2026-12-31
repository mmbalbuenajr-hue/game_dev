# Turnaround sheets (OpenArt)

Models for the townsfolk drawn by hand (tools/townsfolk_heads.py). Not used by the game itself; the portraits are cut from them.

| File | Made with | Credits | History id |
|---|---|---|---|
| osric_turnaround.png | GPT Image 2.5 Sunburst, text2image, 16:9, 2k, medium | 10 | hVOCTKlizfQcoEfB6BWm |
| (the same, now in use) | the first one edited, image2image, 16:9, 2k, medium: his clothes made truly medieval | 12 | CEYSwiyVebGXEF01Lln9 |
| perrin_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | K41rOyWhz8X59LsmZ2Gu |
| godric_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | GTcRBrVhUhJMywW4wnnq |
| hob_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | ypxuiAFp5kVlMYYNyRF3 |
| rowan_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | lc8NLWoh9AHY7w78SVBQ |
| aldous_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | qsquXYTcNkv6l5mrXUqP |
| bart_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | pzZQNOvVcZvIOHOQUXrG |
| jocelin_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | 4saLTnnViBD9NzU0NWzs |
| ansel_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | hrLU4cOpcVOurXEhHHx5 |
| tam_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | 7VKe1bqr8MsLRSghFXTm |
| wat_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | hIDiD9gbtgRFNVbAP8XE |
| hodge_turnaround.png | Osric's sheet edited, image2image, 16:9, 2k, medium (saved here in 256 colours) | 12 | zlINwsURa72kVbbTZjdj |

The prompt: "Pixel art game sprite turnaround sheet of ONE original medieval farmer character, seen from eight directions, for a top-down 2D RPG
with a slightly high camera. Flat plain mid-grey background (#808080), no text, no shadows, no grid lines. LAYOUT: exactly eight full-body
figures, 2 rows of 4 (front, three-quarter front right, side right, three-quarter back right / back, three-quarter back left, side left,
three-quarter front left). STYLE: true low-resolution 16-bit pixel art, as if each figure were only 30 pixels tall, big clean square pixels,
hard edges, 4 to 5 shades per material, light from the upper left, chibi proportions, a big head nearly half the height. CHARACTER: ..." and then
his face, hair, hat, clothes, what hangs on his belt, and his colours, in plain words.

**Medieval, about 1300, nothing later: say so in the first prompt**, piece by piece, or it draws a farmer of 1850: linen coif tied under the
chin, plaited straw without a cloth band, a T-shaped wool tunic with a round neck and a slit (NO collar, lapels, buttons, V-neck), a narrow
strap belt with a ring buckle and a hanging end, hose with linen strips wound round the shins, soft flat turned shoes without soles.

**The other eleven** (28 December 2026) were made from Osric's sheet, one try each, so that size, poses, light and style are the same: "Use Image 1 only as
the template for LAYOUT, SCALE, POSES and PIXEL ART STYLE ... EMPTY HANDS ... Replace the man by a completely DIFFERENT original character ... True
European medieval clothes of about the year 1300 ... CHARACTER: ..." and the person: age, nature, face, hair, clothes, what hangs at the belt, colours.

`<who>_drawn.png`: eight heads (28 x 24 each) cut out of the sheet by `tools/cut_townsfolk.py` and worked over by hand (its KEEP, FACE and TOUCH tables:
what is head and what is shoulder, the eyes, brows, beards, gold, the feather). `make_townsfolk_art.py` reads this picture, so it may also be painted on directly.

The six of the new quarter (28 Dec 2026, `gpt-image-2-5-sunburst` image2image, 16:9, 2k, medium, 12 credits each, from Manny's design sheets 13-18; saved with 256 colours):
edmund 2LnFbJeoHncMqnK8Qoi8, garrick cJVmVD3cny2S1o20EjYW, edith szBiwmTRJnK1BnEBpYcf, oswin uuX74rPKPYcdh4keuw6S, isolde w8UVhtxBqbYL07gUdjkq, lucan wA1ghiFxdwBjkdlgxcZA.

barnaby (31 Dec 2026, the same way, 12 credits, from Garrick's sheet as the template): 0W8NvUxtBJbVfQkNG8iS.

wilkin (31 Dec 2026, the same way, 12 credits, from Barnaby's sheet as the template): yCU4HZtfzpk6c2zm1AZB. `wilkin_poses.png`: his own figure out of the game in four poses, for `tools/make_asleep_art.py`.
