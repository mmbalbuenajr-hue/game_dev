#!/usr/bin/env python3
"""Icons of what goblins leave behind (assets/art/items/, 16x16)."""
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets/art/items"
INK = {".": None, "k": "17130f", "a": "f0e6c8", "b": "d3c49a", "c": "a08d64", "d": "6f5f42", "r": "8a4a2c", "R": "b8683c", "e": "5a5d62", "f": "8b9096", "g": "c3c9cc", "h": "3a3c42",
       "u": "2f6a22", "v": "5fbf34", "w": "b8f56a", "x": "f2ffd0", "o": "8c1f1c", "O": "c03a2c", "y": "c8983a", "Y": "f0cd6a", "s": "4a3626", "S": "76583a"}
MAPS = {
    "goblin_tooth": ["................", "................", "..........kk....", ".........kbak...", "........kbaak...", ".......kbaaak...", "......kcbaak....", ".....kcbbaak....", ".....kcbbak.....", "....kdcbbak.....",
                     "....kdccbk......", "....krdcck......", "...krrrdk.......", "...krRrk........", "....kkk.........", "................"],
    "crude_iron": ["................", "................", "......kkkk......", "....kkgffekk....", "...kggfefeehk...", "..kgffrffeeehk..", "..kffrRrfeehhk..", ".kgffrrffeRehk..", ".kffeffeerRrhk..", ".kfeeeffeerehk..",
                   "..kehefeeeehk...", "..khheeerhhk....", "...kkhhrRhk.....", ".....kkkkk......", "................", "................"],
    "witch_ember": ["................", ".......k........", "......kvk.......", "......kwk..k....", "....k.kwvkkvk...", "...kvkkxwvkvk...", "...kvvkxxwvuk...", "...kuvwxxxwvk...", "..kuvwwxxxwvk...", "..kuvwxxxwwvuk..",
                    "..kuuvwwwwvuuk..", "..kskuvvvvukdk..", "...kSskuuksdk...", "...kkSssssdkk...", ".....kkkkkk.....", "................"],
    "war_token": ["................", "....kkk..kkk....", "...kssk..kssk...", "...kskkkkkksk...", "....kkYYYYkk....", "...kYyyyyyyyk...", "..kYyykyykyydk..", "..kyyOOyyOOydk..", "..kyyooyyooydk..", "..kyyyykkyyydk..",
                  "..kyyayyyyaydk..", "...kyakakakdk...", "...kkydkdkdkk...", ".....kkkkkk.....", "................", "................"],
}
for name, rows in MAPS.items():
    im = Image.new("RGBA", (16, 16))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if INK[ch]:
                im.putpixel((x, y), (*bytes.fromhex(INK[ch]), 255))
    im.save(OUT / f"{name}.png")
