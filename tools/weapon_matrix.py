#!/usr/bin/env python3
"""Every armor set against the eight weapon classes: which matching weapons are in the game, which are missing. Writes the table in docs/weapons.md (between its two marks).
  python3 tools/weapon_matrix.py"""
import glob
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLASSES = ["sword", "greatsword", "bow", "staff", "gauntlet", "daggers", "spear", "battleaxe"]
HEADS = ["Sword & Shield", "Greatsword", "Bow", "Staff", "Gauntlet", "Dual Daggers", "Spear", "Battleaxe"]
MARKS = ("<!-- matrix -->", "<!-- /matrix -->")


def value(text: str, key: str) -> str:
    m = re.search(rf'^{key} = &?"(.*?)"', text, re.M)
    return m[1] if m else ""


rows, have, lack = [], 0, [0] * 8
for path in sorted(glob.glob(str(ROOT / "data/sets/*.tres"))):
    text = Path(path).read_text()
    name = Path(path).stem
    cells = []
    for i, kind in enumerate(CLASSES):
        there = (ROOT / f"data/items/{name}_{kind}.tres").exists() and (kind != "sword" or (ROOT / f"data/items/{name}_shield.tres").exists())
        have += there
        lack[i] += not there
        cells.append("yes" if there else "-")
    rows.append([value(text, "display_name"), value(text, "element") or "none (steel)"] + cells)
rows.sort(key=lambda r: (r[1], r[0]))
table = ["| Armor set | Element | " + " | ".join(HEADS) + " |", "|---" * (len(HEADS) + 2) + "|"]
table += ["| " + " | ".join(r) + " |" for r in rows]
table.append("| **Missing** | | " + " | ".join(str(n) for n in lack) + " |")
words = "\n".join(table) + f"\n\n{len(rows)} sets x 8 classes = {len(rows) * 8}: {have} are made, {sum(lack)} are missing."
doc = ROOT / "docs/weapons.md"
text = doc.read_text()
a, b = text.index(MARKS[0]) + len(MARKS[0]), text.index(MARKS[1])
doc.write_text(text[:a] + "\n" + words + "\n" + text[b:])
print(words.splitlines()[-1], lack)
