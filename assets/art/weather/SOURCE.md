# Weather art

Drawn in code by `tools/make_weather_art.py` (original pixel art, same style as the HUD sun/moon icons):

- `icon_clear.png`, `icon_overcast.png`, `icon_light_rain.png`, `icon_heavy_rain.png`, `icon_thunderstorm.png`, `icon_fog.png`: 11x11 HUD icons
- `raindrop.png`: 1x8 rain streak; `splash.png`: 3 frames of 5x3, a drop hitting the ground

Clouds and fog are not sprites: `game/weather/weather_overlay.gdshader` draws them from noise.
