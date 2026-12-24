shader_type canvas_item;
// World-space weather overlay (Weather): drifting cloud shadows or fog banks. The noise is sampled
// at world positions (snapped to whole world pixels), so it stays on the ground while the camera
// moves and drifts with the wind. An optional clear pocket keeps the area around the player readable.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(0.05, 0.06, 0.10, 0.5);
uniform float amount = 0.0;
// Noise repeats per world pixel (smaller = bigger patches).
uniform float scale = 0.002;
// Drift in world pixels per second.
uniform vec2 wind = vec2(10.0, 3.0);
// Coverage: 0 = only the densest patches, 1 = everywhere.
uniform float coverage = 0.5;
uniform float softness = 0.18;
// Clear pocket around a point (the player): none inside radius x, full from radius y (0 = no pocket).
uniform vec2 clear_center = vec2(0.0);
uniform vec2 clear_radius = vec2(0.0);

// Houses: one texel a map tile, 1 under a roof (Home).
uniform sampler2D roof : filter_nearest, hint_default_black;
uniform vec2 map_size = vec2(4864.0, 3232.0);
uniform vec2 map_from = vec2(0.0);

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 w = floor(world);
	vec2 p = (w - wind * TIME) * scale;
	float n = texture(noise, p).r * 0.65 + texture(noise, p * 2.7 + vec2(0.31, 0.17)).r * 0.35;
	float a = smoothstep(1.0 - coverage - softness, 1.0 - coverage + softness, n);
	a *= 1.0 - step(0.5, texture(roof, (w - map_from) / map_size).r);
	if (clear_radius.y > 0.0) {
		a *= smoothstep(clear_radius.x, clear_radius.y, distance(w, clear_center));
	}
	COLOR = vec4(tint.rgb, tint.a * a * amount);
}
