#!/usr/bin/env python3
"""The townsfolk's voices (docs/town.md "Gibberish"): sentences of an old tongue nobody ever spoke, in the sound of English as it was about 1300 (rolled r's, "gh" in
the throat, every e said, long pure vowels), each person in a voice of his own (data/town/voices.json). Writes /tmp/voices/<who>/<sound>.ogg and .json for
tools/voice_builder.gd. The words are ours; the speaking is Kokoro's (a free voice model, Apache 2.0, run at home: no credits):
  pip install kokoro-onnx; put kokoro-v1.0.onnx and voices-v1.0.bin (github.com/thewh1teagle/kokoro-onnx, release model-files-v1.0) into $KOKORO (or /tmp/kok)
  python3 tools/make_voices.py [who ...]      then tools/voice_builder.gd
"""
import json
import os
import random
import re
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.signal import lfilter, resample

ROOT = Path(__file__).resolve().parent.parent
OUT = Path("/tmp/voices")
RATE = 24000

# What is said, by length (s, m, l) and how it ends. Written as it sounds: aa ee oo uu long, y as in "bit", gh a breath in the throat, final e is said.
SAY = {
    "s.": "Ey, ey.|So it is.|Gode wel.|Naught at al.|Wel met.|By my trouthe.|Ne wot I.|Lat it been.|Yis, for sothe.|It nis naught.|Ful wel.|Heer it is.|God wot.",
    "s!": "Herke!|Wel met!|Welcome, frend!|By the roode!|Lo, heer!|Hey, thu ther!|A, gode hunter!|Come, come!|Alas!|Pardee!",
    "s?": "What wolt thu?|Is it so?|Who gooth ther?|How now?|Seist thu so?|Wher hastu been?|Naught more?|Hau?",
    "m.": "The mone is roond and the ale is broun.|I seigh a grete hart by the olde welle.|My moder made it of wolle and leder.|Thu shalt finde it under the grene oke.|He rood to the toun and com never ayein.|It reyneth, and my hood is al to-rent.|The wolves been hungry in the derke wode.|Three grote for the hen and naught lasse.|I have swinken al the longe day.|Ther dwelte a miller by the colde water.|Swich a night nas never in this londe.|Gode bred is bet than gold, I trowe.",
    "m!": "By seint Dunstan, that was a grete beeste!|Com hider and drinke with us!|Wel ridden, hunter, wel ridden!|A murie morwe to the, my frend!|Out of my gardyn, thu wikked goot!|The brede is hoot, com nere, com nere!",
    "m?": "Hastu herd of the beest in the wode?|Wolt thu drinke a cuppe with me?|What bringeth the to our litel toun?|Is that blood upon thy shelde?|Who hath eten my gode chese?|Knowest thu the wey to the olde brigge?",
    "l.": "Whan that the wind bloweth of the north, my knees been sore and the ale wexeth sour.|Oones was ther a knight that rood into the wode, and he com hoom with oonly his hat.|My fader tolde me, and his fader tolde him: truste never a goos ne a man withoute dettes.|I wente to the market for a cow, and lo, I com hoom with a drum and a sory tale.|Swete frend, sitte doun a while, for the wey is long and the night is ful of eyen.|It was so derke that I ne koude see my hond, and yet the oule knew my name.",
    "l?": "Tel me, gode hunter, hastu seen a litel broun dogge with oon white ere and no maneres?|If the mone be made of chese, as my wyf seith, who then eteth it every moneth?",
}
OWN = {  # what only this one would say: his own words among all the others'
    "osric": "The erthe is weet, and the barley groweth.|Wormes and rayn, wormes and rayn.|My cabbages!",
    "perrin": "The fissh slepen depe today.|Stille water. Stille, stille.|Hush.",
    "godric": "Hamer and steel, hamer and steel!|Hoot yren waiteth for no man.|Bah!",
    "hob": "Gold! Gold in the grounde!|Dig, dig, dig, and singe a song!|Stoon! Stoon! STOON!",
    "rowan": "The grass is bent. Three wolves.|Speke softe. It hereth us.|Naught.",
    "aldous": "A drope of this, a drope of that, and, oh! Boum!|Marvelous! Most marvelous!|It smoketh! Why smoketh it?",
    "bart": "Soupe! Hoot soupe! Come and ete!|Who hath not payed? Thu hast not payed!|Drinke up, drinke up!",
    "jocelin": "Oonly nine coynes, my dere, oonly for the.|Silk of the fer south, my swete.|Oh, my dere!",
    "ansel": "I, um, I made a litel knight of wode.|Pardoun me. It is not redy.|Oh. Um.",
    "tam": "Fourty lampes. Fourty. I have counted hem.|Saughest thu that? Ther, in the derke?|What was that?",
    "wat": "Ho! Ho! The grete oke falleth!|Look out! Look out bilowe!|HA!",
    "hodge": "Softe, softe, my gode cow.|She yaf twey pailes of mylk this morwe.|Ther, ther.",
    "edmund": "Mesure twyes. Kutte oones.|Oke holdeth. Pyne lyeth.|Hm. Good wode.",
    "garrick": "Foure gates. Alle shut.|Hold the lyne. Shelde up.|Stand.",
    "edith": "Over and under, over and under, litel threed.|A grene sleve! Oh, how fair!|Stand stille, dere.",
    "oswin": "To the see! To the see, my swifte hors!|Who is a gode mare? Thu art!|Hey, hey, hey!",
    "isolde": "This stoon is flawed. Regard the lyne.|Garnet. Silver. Bryght as frost.|Do not touche it.",
    "lucan": "Oh, the hunter rood out in the murie month of May!|Laa, la la laa, and the mayde seide nay!|Herken, herken!",
    "barnaby": "Oh, my bed. My softe, softe bed.|Later. Later. Wake me later.|Mmm. No.",
    "wilkin": "Oon more cuppe. Oonly oon. Hik! Or twey.|Who meveth the grounde? Stand stille, thu grounde!|Seven barels. Oon, twey, hik! Oon.|My shoo! Wher is my shoo?|Hik!|Hik! Oh, pardoun.",
}
LAUGH = {"": "Ha ha ha ha!", "low": "Ho ho ho ho!", "small": "Heh heh heh.", "her": "Hee hee hee!"}
SOFT = {"the", "and", "a", "to", "of", "in", "is", "it", "my", "thy", "for", "with", "his", "he", "that", "was", "by", "or", "as", "be", "at", "me", "us", "so", "i", "thu", "hath", "ne", "on", "no", "but", "if", "an", "our", "been", "been"}
WHOLE = {"hik": "hˈɪk", "um": "ˌʊm", "hm": "hˌm", "ha": "hˈɑː", "ho": "hˈoː", "heh": "hˈɛ", "hee": "hˈiː", "a": "ɑ", "i": "iː", "he": "heː", "me": "meː", "the": "ðə", "she": "ʃeː", "be": "beː", "bah": "bˈɑː", "oh": "ˈoː",
    "la": "lɑ", "laa": "lˈɑː", "thu": "ðuː", "my": "miː", "thy": "ðiː", "by": "biː", "of": "ɔv", "ey": "ˈaɪ", "hey": "hˈaɪ", "no": "noː", "so": "soː", "ne": "nə", "mmm": "mˈm", "hush": "hˈʊʃ", "boum": "bˈuːm", "to": "toː"}
SOUNDS = [("sch", "ʃ"), ("sh", "ʃ"), ("tch", "ʧ"), ("ch", "ʧ"), ("gh", "x"), ("ck", "k"), ("qu", "kw"), ("wh", "hw"), ("ng$", "ŋɡ"), ("ngg", "ŋɡ"), ("ss", "s"), ("ll", "l"), ("pp", "p"), ("tt", "t"), ("nn", "n"), ("dd", "d"), ("mm", "m"),
    ("bb", "b"), ("gg", "ɡ"), ("rr", "r"), ("aa", "ɑː"), ("ee", "eː"), ("oo", "oː"), ("uu", "uː"), ("ou", "uː"), ("ow", "uː"), ("au", "aʊ"), ("aw", "aʊ"), ("ay", "aɪ"), ("ai", "aɪ"), ("ey", "aɪ"), ("ei", "aɪ"), ("oy", "ɔɪ"), ("ew", "ɛʊ")]
ONE = dict(a="ɑ", b="b", c="k", d="d", e="ɛ", f="f", g="ɡ", h="h", i="ɪ", j="ʤ", k="k", l="l", m="m", n="n", o="ɔ", p="p", r="ɾ", s="s", t="t", u="ʊ", v="v", w="w", x="ks", y="ɪ", z="z")
VOWEL = "ɑɛeɪiɔoʊuaə"


def word(w: str) -> str:
    w = w.lower()
    if w in WHOLE:
        return WHOLE[w]
    out, i = "", 0
    while i < len(w):
        left = w[i:]
        if left.startswith("th"):
            out += "ð" if w in SOFT or w.startswith("ther") or w.startswith("this") or 0 < i < len(w) - 2 else "θ"
            i += 2
            continue
        for k, v in SOUNDS:
            if left == k[:-1] if k.endswith("$") else left.startswith(k):
                out += v
                i += len(k.rstrip("$"))
                break
        else:
            c = w[i]
            if c == "e" and i == len(w) - 1 and i > 1:
                out += "ə"
            elif c == "e" and i == len(w) - 2 and i > 1 and w[-1] in "nsrd":
                out += "ə"
            elif c == "r" and i == 0:
                out += "r"
            elif c in "aeiou" and i + 2 < len(w) and w[i + 1] not in "aeiouywx" and w[i + 2] in "ei" and w[i + 1:i + 3] != "the"[:2]:  # (open syllable: long)
                out += {"a": "ɑː", "e": "eː", "i": "iː", "o": "oː", "u": "uː"}[c]
            elif c == "c" and i + 1 < len(w) and w[i + 1] in "ei":
                out += "s"
            elif c == "y" and i == 0 and w[1:2] in tuple("aeiou"):
                out += "j"
            else:
                out += ONE.get(c, "")
            i += 1
    if w not in SOFT:
        for n, c in enumerate(out):
            if c in VOWEL:
                return out[:n] + "ˈ" + out[n:]
    return out


def speech(line: str) -> str:
    """How it sounds, in the voice model's letters."""
    return re.sub(r"[A-Za-z\-]+", lambda m: "".join(word(p) for p in m[0].split("-")), line)


def level(w: np.ndarray, to: float) -> np.ndarray:
    w = w - w.mean()
    w = lfilter([1, -1], [1, -.985], w)  # (no rumble)
    w = w / max(np.sqrt((w[np.abs(w) > np.abs(w).max() * .08] ** 2).mean()), 1e-9) * to
    return np.tanh(w * 1.1) / 1.1


def snore(dice) -> np.ndarray:
    """Breath only: in with a rattle, out with a sigh."""
    def hollow(w, f, bw):
        r = np.exp(-np.pi * bw / RATE)
        return lfilter([1 - r], [1, -2 * r * np.cos(2 * np.pi * f / RATE), r * r], w)
    t = np.arange(int(RATE * 1.05)) / RATE
    k = t / t[-1]
    flap = np.abs(np.sin(np.pi * np.cumsum(np.interp(k, [0, .7, 1], [26, 38, 27]) * (1 + .05 * dice.normal(0, 1, len(t)))) / RATE)) ** 5
    w = dice.normal(0, 1, len(t)) * flap * np.interp(k, [0, .25, .85, 1], [0, .8, 1, 0])
    a = hollow(w, 420, 130) + .6 * hollow(w, 980, 200) + .3 * hollow(w, 2200, 300)
    t = np.arange(int(RATE * .85)) / RATE
    w = dice.normal(0, 1, len(t)) * np.sin(np.pi * t / t[-1]) ** 1.5
    b = hollow(w, 520, 300) + .5 * hollow(w, 1500, 400)
    return np.concatenate([a / np.abs(a).max(), np.zeros(int(RATE * .28)), .35 * b / np.abs(b).max()])


def make(who: str, v: dict, kokoro) -> None:
    dice = random.Random("wood" + who)
    style = sum(kokoro.get_voice_style(n) * part for n, part in v["voice"].items()) / sum(v["voice"].values())
    lines = []
    for kind, n in {"s.": 4, "s!": 3, "s?": 3, "m.": 4, "m!": 2, "m?": 3, "l.": 2, "l?": 1}.items():
        lines += dice.sample(SAY[kind].split("|"), n)
    lines += OWN[who].split("|") + [LAUGH[v.get("laugh", "")]]
    folder = OUT / who
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.iterdir():
        old.unlink()
    about = {}
    todo = [("%d" % n, l) for n, l in enumerate(lines)]
    shift = float(v.get("shift", 1.0))  # a bigger or a smaller throat
    for name, line in todo:
        w, rate = kokoro.create(speech(line), voice=style.astype(np.float32), speed=float(v["slow"]) / shift, lang="en-gb", is_phonemes=True, trim=True)
        assert rate == RATE
        w = resample(w, int(len(w) / shift))
        if v.get("shake"):  # an old or a frightened voice
            t = np.arange(len(w)) / RATE
            w = w * (1 - float(v["shake"]) * .5 * (1 + np.sin(2 * np.pi * 6.1 * t)))
        about[name] = save(folder, name, level(w, .15), line)
    if v.get("snores"):
        about["snore"] = save(folder, "snore", level(snore(np.random.default_rng(len(who))), .07), "")
    about["%d" % (len(lines) - 1)]["end"] = "laugh"
    (OUT / f"{who}.json").write_text(json.dumps(about))


def save(folder: Path, name: str, w: np.ndarray, line: str) -> dict:
    ends = int(RATE * .006)
    w[:ends] *= np.linspace(0, 1, ends)
    w[-ends:] *= np.linspace(1, 0, ends)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "1", str(folder / f"{name}.ogg")],
        input=(np.clip(w, -1, 1) * 32000).astype("<i2").tobytes(), check=True)
    return {"s": round(len(w) / RATE, 2), "end": line[-1:] or "z", "line": line}


if __name__ == "__main__":
    from kokoro_onnx import Kokoro
    at = Path(os.environ.get("KOKORO", "/tmp/kok"))
    engine = Kokoro(str(at / "kokoro-v1.0.onnx"), str(at / "voices-v1.0.bin"))
    voices = json.loads((ROOT / "data/town/voices.json").read_text())
    for who in sys.argv[1:] or [k for k in voices if k[0] != "_"]:
        make(who, voices[who], engine)
        print(who, end=" ", flush=True)
    print("made")
