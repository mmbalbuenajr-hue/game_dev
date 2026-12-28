# Season art

- `<season>/*.png`: the forest's own pictures in the season's colours, made by `tools/make_season_art.py` (camp, fort, ponds,
  graveyard) and `tools/make_forest_art.py` (everything wild; summer is the usual picture there). Same names and sizes as the originals in `environment/`, `farming/`, `crafting/`, `fort/`, `tilesets/`.
- `forage/*.png`, the season marks (`ui/hud/season_*.png`), crops (`farming/`), snow and the new item icons:
  drawn by `tools/make_season_items.py`. `forage/` mushrooms, penny_bun, bilberries, primrose and wild_garlic
  come from `tools/make_forest_art.py`: run it after the other.
- `assets/audio/weather/wind.ogg`: `tools/make_weather_sfx.py`.
