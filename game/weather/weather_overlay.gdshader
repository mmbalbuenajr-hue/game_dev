shader_type canvas_item;
// World-space weather overlay (Weather): drifting cloud shadows or fog banks. The noise is sampled
// at world positions (snapped to whole world pixels), so it stays on the ground while the camera
// moves and drifts with the wind.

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

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 w = floor(world);
	vec2 p = (w - wind * TIME) * scale;
	float n = texture(noise, p).r * 0.65 + texture(noise, p * 2.7 + vec2(0.31, 0.17)).r * 0.35;
	float a = smoothstep(1.0 - coverage - softness, 1.0 - coverage + softness, n);
	COLOR = vec4(tint.rgb, tint.a * a * amount);
}
