#!/usr/bin/env python3
"""The iron-bearing rock of the wilds: rock_small (and its season pictures) with rusty veins; its place in
data/world/forest_props.json and its scene, both copied from rock_small's. Run: python3 tools/make_iron_rock.py"""
import json, os, re
from PIL import Image
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(HERE)
VEIN = [(6, 5), (7, 6), (8, 6), (9, 7), (10, 7), (10, 8), (13, 4), (14, 5), (15, 5), (16, 6), (15, 7), (5, 9), (6, 10), (7, 10), (14, 10), (15, 10), (16, 11), (12, 11)]
RUST = [(158, 82, 44, 255), (196, 112, 58, 255), (122, 58, 36, 255)]
base = Image.open("assets/art/environment/forest/rock_small.png").convert("RGBA")
def ore(im):
    im = im.convert("RGBA")
    for i, (x, y) in enumerate(VEIN):
        if im.getpixel((x, y))[3] > 200:
            im.putpixel((x, y), RUST[i % 3])
            if im.getpixel((x, y + 1))[3] > 200 and (x, y + 1) not in VEIN:
                r, g, b, a = im.getpixel((x, y + 1)); im.putpixel((x, y + 1), (int(r * .7), int(g * .62), int(b * .6), a))
    for x, y in ((9, 6), (15, 4), (6, 9), (15, 9)):
        if im.getpixel((x, y))[3] > 200:
            im.putpixel((x, y), (236, 176, 112, 255))
    return im
ore(base).save("assets/art/environment/forest/iron_rock.png")
for s in os.listdir("assets/art/seasons"):
    p = f"assets/art/seasons/{s}/rock_small.png"
    if os.path.exists(p):
        ore(Image.open(p)).save(f"assets/art/seasons/{s}/iron_rock.png")
path = "data/world/forest_props.json"
cat = json.load(open(path))
raw = open(path).read()
if not any(e["name"] == "iron_rock" for e in cat):
    e = json.loads(json.dumps(next(e for e in cat if e["name"] == "rock_small")))
    e.update(name="iron_rock", art="res://assets/art/environment/forest/iron_rock.png", drop="iron_ore", hits=4, drops=[["iron_ore", 2, 3], ["stones", 1, 2]])
    cat.insert([c["name"] for c in cat].index("rock_small") + 1, e)
    indent = re.match(r"\[\n(\s*)", raw)
    json.dump(cat, open(path, "w"), indent=len(indent.group(1).expandtabs(4)) if indent and " " in indent.group(1) else "\t" if indent else None)
s = open("game/world/props/rock_small.tscn").read()
s = re.sub(r" unique_id=\d+", "", s).replace("RockSmall", "IronRock").replace("rock_small.png", "iron_rock.png").replace("hits = 2", "hits = 4") \
    .replace('([&"stones"])', '([&"iron_ore", &"stones"])').replace("drop_min = PackedInt32Array(2)", "drop_min = PackedInt32Array(2, 1)").replace("drop_max = PackedInt32Array(3)", "drop_max = PackedInt32Array(3, 2)")
open("game/world/props/iron_rock.tscn", "w").write(s)
