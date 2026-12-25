"""The padded gambeson on him: the linen tunic's layer in the colours of undyed wool, stitched in rows
(assets/art/characters/peasant/paperdoll/gambeson_*.png, data/player/paperdoll/gambeson_frames.tres)."""
import re
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets/art/characters/peasant/paperdoll"
RAMP = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in ("1c1612", "5b5143", "857a66", "a99e87", "c9bfa6", "e4dcc6")], float)

for f in sorted(ART.glob("chest_*.png")):
    a = np.array(Image.open(f).convert("RGBA"))
    on = a[..., 3] > 0
    luma = (a[..., :3] @ np.array([0.3, 0.59, 0.11]))
    lo, hi = np.percentile(luma[on], [3, 97])
    k = np.clip((luma - lo) / (hi - lo), 0, 1)
    yy = np.arange(a.shape[0])[:, None] % 48
    step = np.clip(np.round(k * 5) - ((yy % 3 == 0) & (k > 0.3)), 0, 5).astype(int)  # a seam every third row
    a[..., :3] = np.where(on[..., None], RAMP[step], a[..., :3]).astype(np.uint8)
    Image.fromarray(a).save(ART / f.name.replace("chest_", "gambeson_"))
s = (ROOT / "data/player/paperdoll/chest_frames.tres").read_text()
s = s.replace("paperdoll/chest_", "paperdoll/gambeson_")
s = re.sub(r' uid="uid://\w+"', "", s)
(ROOT / "data/player/paperdoll/gambeson_frames.tres").write_text(s)
