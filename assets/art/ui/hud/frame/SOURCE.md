# The action bar
Cut by `tools/make_action_bar_art.py` from `../source/oa_*.png`: OpenArt, GPT Image 2.5 Sunburst, 1k medium, text to image, 30 Dec 2026, own prompts, no reference
pictures (50 credits): bar XYKvPzZi3fCisrTi6NKb, slots ebFDAbAcUS0rOoA5S8P7, skills xIIuc1HgpewUuPFo5sOv and hhZ8hoqoKypK1HIjmdrL, orbs 7EtXVwZhbIqb0Ouqukys.
4 px for one of the screen's 640 x 360, imported with mipmaps, drawn smoothly.

Clock, map frame, skies / hand / big ring / key plate and the small icons: `tools/make_hud_paintings.py` from `../source/oa_clock`, `oa_map`, `oa_dial`, `oa_icons`
(same model and day, 40 credits): M66CI0mcUcsUZZjxX0oI, eMCblbEnSxwbmhti8IFj, sVJVTd3UYWqjoOSks8Q0, sUwkB6EkJhmQvbFRZLoY. Drawn through `HudArt` (`game/ui/hud_art.gd`).

Later on 30 Dec 2026: clock.png and map.png made small and plain on Manny's wish (no raven, no antlers, no spikes): `slim_ring` in `tools/make_hud_paintings.py` lays a clean quarter of the painted ring round a smaller hole.

`skills_2.png` (skills 5 to 10): two OpenArt sheets (gpt-image-2-5-sunburst, 2k medium, 31 Dec 2026), `../source/oa_skills_4.png` (steel to shadow) and `oa_skills_5.png` (blood to water); cut by `tools/make_action_bar_art.py second`.

`skills.png`, nature to water, skills 1 to 3: `../source/oa_skills_6.png` (OpenArt gpt-image-2-5-sunburst, 2k medium, 31 Dec 2026).

`skills_3.png` (Phantom Step): `../source/oa_skills_7.png`, OpenArt gpt-image-2-5-sunburst, 2k medium, text to image, 1 Jan 2027, OLq7CTgMY0SxAoAGshUD; cut by `tools/make_action_bar_art.py third`.

`stamina.png`, `stamina_full.png`, `stamina_spent.png` and `../../menu/kinds.png`: `../source/oa_stamina.png` (wlJpNXZboSWo5r4PDHx1) and `oa_monster_kinds.png` (7u9DUblqNbdDJZej4uyP), OpenArt
gpt-image-2-5-sunburst, 2k medium, image to image after the menu's parts (lJNoJwxmlsyYIypsOHwv), 1 Jan 2027, 20 credits; cut by `tools/make_stamina_art.py`.

`skills_<class>.png` (greatsword, bow, staff, gauntlet, daggers, spear, battleaxe): one OpenArt sheet each, `../source/oa_skills_<class>.png` (gpt-image-2-5-sunburst, image to image after Phantom Step's sheet, 16:9, 2k medium, 10 credits each, 2 Jan 2027): OzKZs7LyODMLflNXKDHH, ea59TOfGl9RVXS1bnJg3, UfLdSMHkNVFTsksjLEZy, xRn6mE3Bgg9Y7LrWlmRZ, D2L1dVDIcjN29xwWwCC1, LzYYLhcWeq5XZ8GOHuyD, vWYXEjJgegfEWA1b076N. Their magic is painted in one blue, `tools/make_skill_pictures.py` turns it into each element's color.

`skills_daggers.png` was made anew for the arts (docs/arts.md): `../source/oa_skills_daggers.png`, DOhNeQXZw2BCbRwH2fMg (5 x 2: the eight skills, then what two of them become at the second press), 10 credits, 2 Jan 2027.
