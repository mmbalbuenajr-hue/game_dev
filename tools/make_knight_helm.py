#!/usr/bin/env python3
"""Seats the knight's helm on his head in every animation frame.

PixelLab drew the helm once per direction, on the paperdoll's rotations (character_equipment make_item, see
paperdoll/SOURCE.md). Dressing it on all the clips there would cost hundreds of generations, and a steel helm
doesn't bend, so here the rotation's helm is moved to where his head is: the head of the rotation picture
(hair and face) is looked for in each body frame, and the helm keeps its place on it.

  source/knight/helm_rotations.png  the helm alone, 8 rotations (18 px label header, flat #1f252c background)
  source/knight/hair_rotations.png  him bareheaded in the same rotations: the head that is looked for

Writes knight_helm_<anim>.png beside the other layers, and helmless_<anim>.png: the body as it is under a helm
(hair that would stick out over the brim taken away; the Player shows it while ItemData.hides_hair is worn).
Run: python3 tools/make_knight_helm.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import label

DIR = Path(__file__).resolve().parent.parent / "assets/art/characters/peasant/paperdoll"
SRC = DIR / "source/knight"
FRAME = 48
HEAD = slice(8, 23)  # rows of the rotation picture that are his head
REACH = 16           # px the head may be from where it is in the rotation
CYAN = {(0x2A, 0x98, 0xA5): (0x57, 0x64, 0x74), (0x36, 0x71, 0x80): (0x57, 0x64, 0x74)}  # stray specks


def helms() -> np.ndarray:
    img = np.array(Image.open(SRC / "helm_rotations.png").convert("RGBA"))[-FRAME:]
    img[np.abs(img[..., :3].astype(int) - [31, 37, 44]).sum(-1) == 0] = 0
    for bad, good in CYAN.items():
        img[(img[..., :3] == bad).all(-1), :3] = good
    return np.stack(np.split(img, 8, axis=1))


def is_hair(px: np.ndarray) -> np.ndarray:
    """The golden hair (and its dark brown outline), not skin."""
    r, g, b = (px[..., i].astype(int) for i in range(3))
    return (px[..., 3] > 0) & (r - b > 45) & (g > b + 18) & ~((r > 200) & (b > 120))


def find_head(body: np.ndarray, head: np.ndarray, mask: np.ndarray, last: tuple[int, int] | None) -> tuple[int, int, float]:
    """Where the head is: (dx, dy, mean colour error)."""
    ys, xs = np.nonzero(mask)
    want = head[ys, xs, :3].astype(int)
    best = (0, 0, 1e9)
    for dy in range(-REACH, REACH + 1):
        for dx in range(-REACH, REACH + 1):
            y, x = ys + dy, xs + dx
            if y.min() < 0 or x.min() < 0 or y.max() >= FRAME or x.max() >= FRAME:
                continue
            got = body[y, x]
            err = np.where(got[:, 3] > 0, np.abs(got[:, :3].astype(int) - want).sum(-1), 420).mean()
            if last is not None:  # the head moves on, it doesn't jump
                err += 1.5 * max(abs(dx - last[0]) + abs(dy - last[1]) - 3, 0)
            if err < best[2]:
                best = (dx, dy, float(err))
    return best


def main() -> dict:
    helm = helms()
    rot = np.array(Image.open(SRC / "hair_rotations.png").convert("RGBA"))
    heads = np.stack(np.split(rot, 8, axis=1))
    report = {}
    for path in sorted(DIR.glob("body_*.png")):
        anim = path.stem[5:]
        sheet = np.array(Image.open(path).convert("RGBA"))
        out, bare = np.zeros_like(sheet), sheet.copy()
        for row in range(8):
            head = heads[row]
            mask = np.zeros((FRAME, FRAME), bool)
            mask[HEAD] = head[HEAD][..., 3] > 0
            grey = head[..., :3].astype(int).max(-1) - head[..., :3].astype(int).min(-1) < 28
            mask &= ~(grey & (head[..., :3].max(-1) > 90))  # his pauldrons
            last = None
            for col in range(sheet.shape[1] // FRAME):
                cell = np.s_[row * FRAME:(row + 1) * FRAME, col * FRAME:(col + 1) * FRAME]
                body = sheet[cell]
                if not body[..., 3].any():
                    continue
                dx, dy, err = find_head(body, head, mask, last)
                last = (dx, dy)
                report[anim, row, col] = (dx, dy, err)
                ys, xs = np.nonzero(helm[row][..., 3])
                keep = (ys + dy >= 0) & (ys + dy < FRAME) & (xs + dx >= 0) & (xs + dx < FRAME)
                ys, xs = ys[keep], xs[keep]
                out[cell][ys + dy, xs + dx] = helm[row][ys, xs]
                # hair and head outline over the brim: gone; below it the strands stay
                worn = out[cell][..., 3] > 0
                brim = ys.max() + dy - 2
                over = np.zeros_like(worn)
                over[:max(brim, 0)] = True
                near = np.zeros_like(worn)
                near[max(8 + dy - 3, 0):max(brim, 0), max(13 + dx - 3, 0):34 + dx + 3] = True
                gone = over & near & ~worn & (is_hair(body) | ((body[..., 3] > 0) & (body[..., :3].max(-1) < 75)))
                bare[cell][gone] = 0
                # what is left up there and hangs on nothing (light strands): gone too; a raised hand stays
                left = (bare[cell][..., 3] > 0) & ~worn
                parts, n = label(left, np.ones((3, 3)))
                for k in range(1, n + 1):
                    part = parts == k
                    if part.sum() <= 9 and not part[max(brim, 0):].any():
                        bare[cell][part] = 0
        Image.fromarray(out).save(DIR / f"knight_helm_{anim}.png")
        Image.fromarray(bare).save(DIR / f"helmless_{anim}.png")
    # the inventory's picture: the helm seen from the front corner, as PixelLab drew it
    ys, xs = np.nonzero(helm[1][..., 3])
    Image.fromarray(helm[1][ys.min():ys.max() + 1, xs.min():xs.max() + 1]).save(
        DIR.parents[3] / "art/items/knight_helm.png")
    return report


if __name__ == "__main__":
    rep = main()
    worst = sorted(rep.items(), key=lambda kv: -kv[1][2])[:14]
    print(len(rep), "frames; worst fits:", *worst, sep="\n")
