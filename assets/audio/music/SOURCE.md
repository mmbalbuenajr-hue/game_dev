# Music

Soundtracks of OpenArt text-to-video generations (OpenArt has no audio-only model), cut into
seamless loops with `tools/make_music_loop.py` (skips the model's fade-in, finds the end whose
harmony matches the start, crossfades the seam, normalizes loudness, OGG Vorbis q5).
OpenArt project "Personal Project", folder "Game Audio".

| File | Source (OpenArt history id) | Model | Loop |
|---|---|---|---|
| forest_day.ogg | kt4qbMSX8fWPRcUHsFii (30 s, 480p) | Wan 3.0 | 2.0 s → 26.05 s, 24.1 s, -18 LUFS |
| forest_night.ogg | awonbax6XCCEPrSTJ1Zu (15 s, 720p) | Vivix W1 | 2.5 s → 11.42 s, 8.9 s, -20 LUFS |
| (spare day take, not used) | mgMpaRMRrDsxb8fZ4ixa (15 s) | Vivix W1 | — |

Prompts (soundtrack part):
- Day: calm, melancholic medieval folk instrumental for a survival game — fingerpicked lute melody
  in a minor key, soft wooden flute answering, low cello drone, light frame drum, ~70 BPM, steady
  volume, no ending; music only, no voices or sound effects.
- Night: tense, sparse medieval night music — low cello drone, slow plucked harp notes in a minor
  key with long gaps, faint distant choir-like pad, quiet and uneasy, ~60 BPM, steady volume.

Regenerate a loop: `python3 tools/make_music_loop.py <video.mp4> assets/audio/music/<name>.ogg --start 2.0`

`lute_merry.ogg`, `lute_slow.ogg`: the bard's lute, two tunes of our own worked out as plucked strings by `tools/make_lute.py`.
