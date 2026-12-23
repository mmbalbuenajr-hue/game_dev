#!/usr/bin/env python3
"""Builds the peasant's paperdoll sheets from PixelLab GIF captures.

PixelLab's paperdoll (character 18ae889d-3d52-4a1b-9221-fa694237ea4b: the peasant made bare, his
outfit taken apart into items and fitted to every animation) can't be downloaded from this
workspace, so the frames were captured as `pixelart_workbench join ... --as rows` sheets of the
character's GIFs (see paperdoll/source/ and the peasant SOURCE.md):
  *_bare_top.png      rows 0-7: bare body (8 directions)
  walkidle_<layer>    rows 0-7: walk wearing only <layer>, rows 8-15: idle wearing only <layer>
  fidget_<layer>      rows 0-7: fidget wearing only <layer>
  tools_bare.png      rows 0-7: tool_chop bare, rows 8-15: tool_dig bare (48px cells)
  tools_<layer>       the same rows wearing only <layer>
  move_bare.png       rows 0-7: sprint bare, rows 8-15: dash bare (48px cells, skeleton-v3 like walk)
  move_<layer>        the same rows wearing only <layer> (starter layers only: the armour sets have no
                      sprint or dash, the Player falls back to a faster walk / no clip for them)
Each layer is the difference between "body wearing it" and "bare body", so it holds exactly the
item's pixels. Single-item GIFs from PixelLab merge identical frames, which is why the worn
composites (always 8 distinct frames) are used instead.

The knight (the current player look, source/knight/): the same base wearing golden hair, a steel
breastplate and steel greaves (PixelLab items, see SOURCE.md), with two more animations made for him
(combat_idle, combat_walk: skeleton-v3, 48px like walk). Captured one item worn at a time:
  combat_bare.png          rows 0-7 combat_idle bare, 8-15 combat_walk bare
  <state>_walkidle.png     walk rows 0-7, idle rows 8-15 (40px, padded to 48 by join)
  <state>_tools.png        tool_chop 0-7, tool_dig 8-15
  <state>_attackfidget.png attack_strike 0-7, fidget_scratch 8-15 (40px, padded)
  <state>_move.png         sprint 0-7, dash 8-15
  <state>_combat.png       combat_idle 0-7, combat_walk 8-15
with <state> = hair, chest (breastplate) or legs (greaves).
The combat framework's clips (docs/combat.md) come in sheets of their own, eight rows per clip, the bare
body captured from the character's own frames (bare_<sheet>.png) and each item worn alone as above:
  <state|bare>_shield.png      shield_bash, shield_swipe           (10 frames)
  <state|bare>_heavy.png       sword_heavy_1, sword_heavy_2        (12 frames)
  <state|bare>_block.png       block_raise (5), block_hold (6)
  <state|bare>_steps.png       combat_walk_back, combat_strafe_left (8)
  <state|bare>_drawstrafe.png  weapon_draw, combat_strafe_right    (8)
  <state|bare>_react.png       hit_react (6)
  <state|bare>_blockwalk.png   block_walk (8; the hair as hairitem_blockwalk.png: the hair item alone,
                               laid over the bare frames)
A sheet is imported once all four captures of it exist. The hair is part of him: body_<anim>.png is
the hair capture itself (no headgear yet); the armour becomes knight_chest_<anim>.png and
knight_legs_<anim>.png.

Output (assets/art/characters/peasant/paperdoll/): body_<anim>.png and <layer>_<anim>.png,
48x48 frames, rows = directions (south, south_east, east, north_east, north, north_west, west,
south_west), feet at y=36 like the other character sheets.

Run: python3 tools/import_paperdoll.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "assets/art/characters/peasant/paperdoll"
SRC = DIR / "source"
HEADER = 18
BG = np.array([31, 37, 44])
FRAME = 48
FEET_Y = 36
ANIMS = ["walk", "idle", "fidget_scratch", "tool_chop", "tool_dig", "attack_strike", "sprint", "dash"]
COMBAT_ANIMS = ["combat_idle", "combat_walk"]  # the knight's guard stance, rows 0-7 / 8-15 of knight/*_combat
KNIGHT = SRC / "knight"
## Knight capture sheets: name -> the two animations in it (rows 0-7, 8-15) and whether the second is a
## 40px clip padded to 48 by join.
KNIGHT_SHEETS = {"walkidle": ("walk", "idle", True), "tools": ("tool_chop", "tool_dig", False),
                 "attackfidget": ("attack_strike", "fidget_scratch", True), "move": ("sprint", "dash", False),
                 "combat": ("combat_idle", "combat_walk", False)}
KNIGHT_LAYERS = {"chest": "knight_chest", "legs": "knight_legs"}
## Combat framework clip sheets: name -> its clips, 8 rows each (bare_<name>.png + <state>_<name>.png).
## None = that sheet's rows hold an older version of a clip, replaced by a later sheet (kept for the record).
KNIGHT_CLIP_SHEETS = {"block": [None, "block_hold"], "drawstrafe": ["weapon_draw", None], "react": ["hit_react"],
                      "blockwalk": ["block_walk"], "slam": ["shield_slam"],
                      # The combat overhaul (docs/combat.md "Animation quality"): one clip per sheet.
                      "heavy1v2": ["sword_heavy_1"], "heavy2v2": ["sword_heavy_2"], "bashv2": ["shield_bash"],
                      "swipev2": ["shield_swipe"], "raisev2": ["block_raise"], "blockhitl": ["block_hit_light"],
                      "blockhith": ["block_hit_heavy"], "strafel2": ["combat_strafe_left"],
                      "strafer2": ["combat_strafe_right"], "walkback2": ["combat_walk_back"], "dodge": ["combat_dodge"]}
MOVE_ANIMS = ["sprint", "dash"]  # rows 0-7 and 8-15 of move_*.png
TOOL_ANIMS = ["tool_chop", "tool_dig"]  # 48px skeleton clips, rows 0-7 and 8-15 of tools_*.png
LAYERS = ["chest", "feet", "head"]
# Monster armour pieces (PixelLab character_equipment items drawn after their icons), captured like the
# starter layers into source/gear/ (walkidle_<id> = walk rows 0-7 + idle rows 8-15, tools_<id> = chop
# rows 0-7 + dig rows 8-15, attack_<id>; no fidget) and written to
# gear/<id>_<anim>.png. A piece is skipped until all three captures exist.
GEAR = ["gel_hood", "gel_armor", "gel_leggings", "wolfpelt_hood", "wolfpelt_armor", "wolfpelt_leggings",
        "bark_helm", "barkplate", "bark_greaves"]
GEAR_ANIMS = ["walk", "idle", "tool_chop", "tool_dig", "attack_strike"]
TOLERANCE = 30  # colour difference that counts as "the item is here" (GIF palettes differ slightly)


## Knight sheets captured with the directions joined the other way round (south, south_west, west,
## north_west, north, north_east, east, south_east): their rows are put back into this tool's order
## (south, south_east, east, ...) when loaded, so east is east. New captures should be joined in the
## tool's order and left out of this list.
MIRRORED_ORDER_SHEETS = {"slam", "heavy1v2", "heavy2v2", "bashv2", "swipev2", "raisev2", "blockhitl",
                         "blockhith", "strafel2", "strafer2", "walkback2", "dodge"}


def reorder_mirrored(rows: list) -> list:
    """Rows joined south, south_west, west, ... back to south, south_east, east, ... (per 8-row clip)."""
    out = []
    for block in range(0, len(rows), 8):
        clip = rows[block:block + 8]
        out.extend(clip[(8 - d) % 8] for d in range(len(clip)))
    return out


def load_sheet(path: Path, cell: int) -> list[list[np.ndarray]]:
    img = np.array(Image.open(path).convert("RGBA")).astype(int)[HEADER:]
    alpha = (np.abs(img[..., :3] - BG).sum(-1) > 0)
    img[..., 3] = np.where(alpha, 255, 0)
    rows = img.shape[0] // cell
    cols = img.shape[1] // cell
    return [[img[r * cell:(r + 1) * cell, c * cell:(c + 1) * cell] for c in range(cols)] for r in range(rows)]


def unpad(frame: np.ndarray) -> np.ndarray:
    """A 40px picture that join padded to 48 (centred, on the bottom edge) back to 40px."""
    return frame[8:48, 4:44]


def to48(frame: np.ndarray, dx: int, dy: int) -> np.ndarray:
    out = np.zeros((FRAME, FRAME, 4), int)
    h, w = frame.shape[:2]
    ys, xs = max(dy, 0), max(dx, 0)
    ye, xe = min(dy + h, FRAME), min(dx + w, FRAME)
    out[ys:ye, xs:xe] = frame[ys - dy:ye - dy, xs - dx:xe - dx]
    return out


def bottom(frame: np.ndarray) -> int:
    rows = np.nonzero(frame[..., 3].any(1))[0]
    return int(rows.max()) if rows.size else 0


def align(a: np.ndarray, b: np.ndarray) -> tuple[int, int]:
    """Offset putting silhouette b (any size) best onto silhouette a (48px)."""
    best = None
    for dy in range(-4, 13):
        for dx in range(-4, 13):
            c = to48(b, dx, dy)
            sa, sb = a[..., 3] > 0, c[..., 3] > 0
            score = (sa & sb).sum() - (sa ^ sb).sum()
            if best is None or score > best[0]:
                best = (score, dx, dy)
    return best[1], best[2]


def layer_of(worn: np.ndarray, bare: np.ndarray) -> np.ndarray:
    diff = np.abs(worn[..., :3] - bare[..., :3]).sum(-1)
    item = (worn[..., 3] > 0) & ((bare[..., 3] == 0) | (diff > TOLERANCE))
    out = np.zeros_like(worn)
    out[item] = worn[item]
    return clean(out)


def clean(img: np.ndarray, min_size: int = 3) -> np.ndarray:
    """Drops stray islands smaller than min_size pixels (GIF dithering noise)."""
    from scipy.ndimage import label
    mask = img[..., 3] > 0
    lab, n = label(mask, structure=np.ones((3, 3)))
    for i in range(1, n + 1):
        if (lab == i).sum() < min_size:
            img[lab == i] = 0
    return img


def keep_figure(img: np.ndarray) -> np.ndarray:
    """Only the figure itself (the largest connected shape): drops swoosh streaks and other loose bits
    PixelLab sometimes draws beside a swing."""
    from scipy.ndimage import label
    lab, n = label(img[..., 3] > 0, structure=np.ones((3, 3)))
    if n > 1:
        sizes = np.bincount(lab.ravel())[1:]
        img[(lab != int(np.argmax(sizes)) + 1) & (lab > 0)] = 0
    return img


def near_body(layer: np.ndarray, body: np.ndarray, margin: int = 3) -> np.ndarray:
    """Keeps only the layer pixels on or next to the body (within `margin` px): PixelLab redraws the dig's
    flying dirt a little differently for every item, and those pixels aren't part of the item."""
    from scipy.ndimage import label
    lab, n = label(body[..., 3] > 0, structure=np.ones((3, 3)))
    if n == 0:
        return layer
    sizes = np.bincount(lab.ravel())[1:]
    near = lab == (int(np.argmax(sizes)) + 1)  # the figure itself, not the dirt flying off the shovel
    for _ in range(margin):
        grown = near.copy()
        grown[1:] |= near[:-1]
        grown[:-1] |= near[1:]
        grown[:, 1:] |= near[:, :-1]
        grown[:, :-1] |= near[:, 1:]
        near = grown
    out = layer.copy()
    out[~near] = 0
    return out


def save(frames: list[list[np.ndarray]], path: Path) -> None:
    sheet = np.zeros((len(frames) * FRAME, max(len(r) for r in frames) * FRAME, 4), np.uint8)
    for r, row in enumerate(frames):
        for c, f in enumerate(row):
            sheet[r * FRAME:(r + 1) * FRAME, c * FRAME:(c + 1) * FRAME] = f
    Image.fromarray(sheet).save(path)


def main() -> None:
    bare = {
        "walk": load_sheet(SRC / "walk_bare_top.png", 48)[:8],
        "idle": load_sheet(SRC / "idle_bare_top.png", 40)[:8],
        "fidget_scratch": load_sheet(SRC / "fidget_bare_top.png", 40)[:8],
    }
    tools_bare = load_sheet(SRC / "tools_bare.png", 48)
    for i, anim in enumerate(TOOL_ANIMS):
        bare[anim] = tools_bare[i * 8:(i + 1) * 8]
    # The weapon strike (one-handed, skeleton-v3 custom poses, 48px canvas like the tool clips):
    # attack_bare.png and attack_<layer>.png, rows = the 8 directions.
    bare["attack_strike"] = load_sheet(SRC / "attack_bare.png", 48)[:8]
    move_bare = load_sheet(SRC / "move_bare.png", 48)
    for i, anim in enumerate(MOVE_ANIMS):
        bare[anim] = move_bare[i * 8:(i + 1) * 8]
    worn = {}
    for layer in LAYERS:
        wi = load_sheet(SRC / f"walkidle_{layer}.png", 48)
        worn[("walk", layer)] = wi[:8]
        worn[("idle", layer)] = [[unpad(f) for f in row] for row in wi[8:16]]
        worn[("fidget_scratch", layer)] = load_sheet(SRC / f"fidget_{layer}.png", 40)[:8]
        tw = load_sheet(SRC / f"tools_{layer}.png", 48)
        for i, anim in enumerate(TOOL_ANIMS):
            worn[(anim, layer)] = tw[i * 8:(i + 1) * 8]
        worn[("attack_strike", layer)] = load_sheet(SRC / f"attack_{layer}.png", 48)[:8]
        mw = load_sheet(SRC / f"move_{layer}.png", 48)
        for i, anim in enumerate(MOVE_ANIMS):
            worn[(anim, layer)] = mw[i * 8:(i + 1) * 8]

    # Placement on the 48px grid: walk is shifted so its lowest foot pixel sits on FEET_Y; idle and
    # fidget are lined up onto walk's first frame (one offset per animation, the median over directions).
    # The tool clips share walk's 48px skeleton canvas, so they take walk's offset.
    walk_dy = FEET_Y - max(bottom(f) for row in bare["walk"] for f in row)
    offsets = {"walk": (0, walk_dy)}
    walk0 = [to48(row[0], 0, walk_dy) for row in bare["walk"]]
    for anim in ("idle", "fidget_scratch"):
        found = [align(walk0[d], bare[anim][d][0]) for d in range(8)]
        offsets[anim] = (int(np.median([f[0] for f in found])), int(np.median([f[1] for f in found])))
    for anim in TOOL_ANIMS + ["attack_strike"] + MOVE_ANIMS + COMBAT_ANIMS:
        offsets[anim] = offsets["walk"]
    print("offsets", offsets)

    DIR.mkdir(parents=True, exist_ok=True)
    for anim in ANIMS:
        dx, dy = offsets[anim]
        body = [[to48(f, dx, dy) for f in row] for row in bare[anim]]
        save([[clean(f.copy(), 3) for f in row] for row in body], DIR / f"body_{anim}.png")
        for layer in LAYERS:
            frames = []
            for d in range(8):
                frames.append([layer_of(to48(w, dx, dy), b) for w, b in zip(worn[(anim, layer)][d], body[d])])
            save(frames, DIR / f"{layer}_{anim}.png")
        print(anim, "done")

    import_knight(bare, offsets)

    gear_src = SRC / "gear"
    (DIR / "gear").mkdir(exist_ok=True)
    for piece in GEAR:
        files = [gear_src / f"{kind}_{piece}.png" for kind in ("walkidle", "tools", "attack")]
        if not all(f.exists() for f in files):
            continue
        wi = load_sheet(files[0], 48)
        tw = load_sheet(files[1], 48)
        worn_p = {"walk": wi[:8], "idle": [[unpad(f) for f in row] for row in wi[8:16]],
                  "tool_chop": tw[:8], "tool_dig": tw[8:16], "attack_strike": load_sheet(files[2], 48)[:8]}
        for anim in GEAR_ANIMS:
            dx, dy = offsets[anim]
            body = [[to48(f, dx, dy) for f in row] for row in bare[anim]]
            frames = [[near_body(layer_of(to48(w, dx, dy), b), b) for w, b in zip(worn_p[anim][d], body[d])]
                      for d in range(8)]
            save(frames, DIR / "gear" / f"{piece}_{anim}.png")
        print(piece, "done")



def unmerge(row: list[np.ndarray], bare_row: list[np.ndarray]) -> list[np.ndarray]:
    """PixelLab's GIFs merge frames that come out identical, so a captured row can be a frame or two
    short (empty cells at the end). Puts the missing frames back as repeats, where the repeats fit the
    bare frames of that row best."""
    from itertools import combinations
    frames = [f for f in row if f[..., 3].any()]
    missing = len(bare_row) - len(frames)
    if missing <= 0 or not frames:
        return row
    best = None
    for dups in combinations(range(1, len(bare_row)), missing):
        out, j = [], 0
        for k in range(len(bare_row)):
            if k > 0 and k not in dups:
                j += 1
            out.append(frames[min(j, len(frames) - 1)])
        cost = sum(int((np.abs(o[..., :3] - b[..., :3]).sum(-1) > TOLERANCE)[b[..., 3] > 0].sum())
                   for o, b in zip(out, bare_row))
        if best is None or cost < best[0]:
            best = (cost, out)
    return best[1]


def unmerge_like(row: list[np.ndarray], bare_row: list[np.ndarray]) -> list[np.ndarray]:
    """unmerge() for an item-alone capture (no body to compare with): the dropped frames are repeats
    where the bare frames repeat (the pairs of neighbouring bare frames that differ least)."""
    frames = [f for f in row if f[..., 3].any()]
    missing = len(bare_row) - len(frames)
    if missing <= 0 or not frames:
        return row
    diffs = [(int((np.abs(bare_row[k] - bare_row[k - 1]).sum(-1) > 0).sum()), k) for k in range(1, len(bare_row))]
    dups = sorted(k for _, k in sorted(diffs)[:missing])
    out, j = [], 0
    for k in range(len(bare_row)):
        if k > 0 and k not in dups:
            j += 1
        out.append(frames[min(j, len(frames) - 1)])
    return out


def unmerge_fit(row: list[np.ndarray], bare_row: list[np.ndarray]) -> list[np.ndarray]:
    """unmerge_like() for a hair layer, by fit instead of guessing: each bare frame gets the hair frame
    (in order, a repeat where the GIF dropped one) that sits best on its head: hair pixels over the
    figure count for, hair over empty space counts twice against, and so does a bare top of the head.
    Dynamic programming over the order."""
    frames = [f for f in row if f[..., 3].any()]
    n, m = len(bare_row), len(frames)
    if m >= n or not frames:
        return row
    fit = np.zeros((n, m))
    for k, b in enumerate(bare_row):
        body = b[..., 3] > 0
        rows = np.nonzero(body.any(1))[0]
        head = np.zeros_like(body)
        if rows.size:  # the top of the head: the figure's first 7 rows
            head[rows[0]:rows[0] + 7] = body[rows[0]:rows[0] + 7]
        for j, h in enumerate(frames):
            hair = h[..., 3] > 0
            fit[k, j] = (hair & body).sum() - 2.0 * (hair & ~body).sum() - 3.0 * (head & ~hair).sum()
    best = np.full((n, m), -np.inf)
    back = np.zeros((n, m), int)
    best[0, 0] = fit[0, 0]
    for k in range(1, n):
        for j in range(m):
            stay = best[k - 1, j]
            step = best[k - 1, j - 1] if j > 0 else -np.inf
            back[k, j] = j if stay >= step else j - 1
            best[k, j] = max(stay, step) + fit[k, j]
    j = m - 1
    picks = [0] * n
    for k in range(n - 1, -1, -1):
        picks[k] = j
        j = back[k, j]
    return [frames[j] for j in picks]


def import_knight(bare: dict, offsets: dict) -> None:
    """The knight: body_<anim> = the base wearing his hair; his armour as knight_chest / knight_legs."""
    if not (KNIGHT / "combat_bare.png").exists():
        return
    cb = load_sheet(KNIGHT / "combat_bare.png", 48)
    bare = dict(bare)
    bare["combat_idle"], bare["combat_walk"] = cb[:8], cb[8:16]
    worn: dict = {}
    for state in ["hair"] + list(KNIGHT_LAYERS):
        for sheet, (first, second, padded) in KNIGHT_SHEETS.items():
            path = KNIGHT / f"{state}_{sheet}.png"
            if not path.exists():
                print("knight: missing", path.name)
                return
            rows = load_sheet(path, 48)
            worn[(first, state)] = rows[:8]
            worn[(second, state)] = [[unpad(f) for f in row] for row in rows[8:16]] if padded else rows[8:16]
    for anim in ANIMS + COMBAT_ANIMS:
        for state in ["hair"] + list(KNIGHT_LAYERS):
            worn[(anim, state)] = [unmerge(worn[(anim, state)][d], bare[anim][d]) for d in range(8)]
        dx, dy = offsets[anim]
        body = [[to48(f, dx, dy) for f in row] for row in bare[anim]]
        hair = [[clean(to48(f, dx, dy), 3) for f in row] for row in worn[(anim, "hair")]]
        save(hair, DIR / f"body_{anim}.png")
        for state, layer in KNIGHT_LAYERS.items():
            frames = [[near_body(layer_of(to48(w, dx, dy), b), b) for w, b in zip(worn[(anim, state)][d], body[d])]
                      for d in range(8)]
            save(frames, DIR / f"{layer}_{anim}.png")
        print("knight", anim, "done")
    import_knight_clips(offsets["walk"])


def legs_top(direction: int) -> int:
    """Highest row the greaves reach standing (relaxed or on guard), from their idle sheets."""
    tops = []
    for anim in ("idle", "combat_idle"):
        sheet = np.array(Image.open(DIR / f"knight_legs_{anim}.png").convert("RGBA"))
        rows = np.where(sheet[direction * FRAME:(direction + 1) * FRAME, :, 3].any(1))[0]
        if rows.size:
            tops.append(int(rows.min()))
    return min(tops) if tops else 0


def import_knight_clips(offset: tuple) -> None:
    """The combat framework's clips: same 48px skeleton canvas as walk, so walk's offset.
    Here the armour captures are the item alone (`outfit=<item id>` GIFs: just its layer, no body), used
    as the layer directly. The greaves layer is cut at the greaves' standing top (`legs_top`): on a few
    clips PixelLab drew a whole suit of armour into the greaves item, and above the hips that only
    doubles the breastplate."""
    dx, dy = offset
    states = ["hair"] + list(KNIGHT_LAYERS)
    tops = [legs_top(d) for d in range(8)]
    for sheet, anims in KNIGHT_CLIP_SHEETS.items():
        hair_item = KNIGHT / f"hairitem_{sheet}.png"  # the hair alone (outfit=<hair id>) instead of base + hair
        paths = [KNIGHT / f"{st}_{sheet}.png" for st in ["bare"] + states if not (st == "hair" and hair_item.exists())]
        if not all(p.exists() for p in paths):
            print("knight: skipping", sheet, "(captures missing)")
            continue
        rows = {st: load_sheet(KNIGHT / f"{st}_{sheet}.png", 48) for st in ["bare"] + states
                if not (st == "hair" and hair_item.exists())}
        if sheet in MIRRORED_ORDER_SHEETS:
            rows = {st: reorder_mirrored(r) for st, r in rows.items()}
        if hair_item.exists():
            # Build "base wearing the hair" from the bare frames and the hair layer (repeats put back where
            # the GIF merged identical hair frames).
            hair_rows = load_sheet(hair_item, 48)
            if sheet in MIRRORED_ORDER_SHEETS:
                hair_rows = reorder_mirrored(hair_rows)
            rows["hair"] = []
            for r, bare_row in enumerate(rows["bare"]):
                frames_b = [f for f in bare_row if f[..., 3].any()]
                hair = unmerge_fit(hair_rows[r][:len(frames_b)], frames_b)
                out = []
                for b_f, h_f in zip(frames_b, hair):
                    f = b_f.copy()
                    f[h_f[..., 3] > 0] = h_f[h_f[..., 3] > 0]
                    out.append(f)
                rows["hair"].append(out)
        for i, anim in enumerate(anims):
            if anim is None:
                continue
            bare_rows = [[f for f in row if f[..., 3].any()] for row in rows["bare"][i * 8:(i + 1) * 8]]
            body = [[keep_figure(to48(f, dx, dy)) for f in row] for row in bare_rows]
            worn = {"hair": [unmerge(rows["hair"][i * 8 + d][:len(bare_rows[d])], bare_rows[d]) for d in range(8)]}
            for st in KNIGHT_LAYERS:
                worn[st] = [unmerge_like(rows[st][i * 8 + d][:len(bare_rows[d])], bare_rows[d]) for d in range(8)]
            save([[keep_figure(to48(f, dx, dy)) for f in row] for row in worn["hair"]], DIR / f"body_{anim}.png")
            for state, layer in KNIGHT_LAYERS.items():
                frames = []
                for d in range(8):
                    row = []
                    for w, b in zip(worn[state][d], body[d]):
                        f = near_body(to48(w, dx, dy), b)
                        if state == "legs":
                            f[:max(tops[d] - 1, 0)] = 0
                        row.append(f)
                    frames.append(row)
                save(frames, DIR / f"{layer}_{anim}.png")
            print("knight", anim, "done")


if __name__ == "__main__":
    main()
