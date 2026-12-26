shader_type canvas_item;
// What the current does round a thing in the water, and rings on it (RiverThings draws a square for each, 128 px, the thing in
// the middle). Its colour says what: r, g the way the water goes by, b how hard, a how wide the thing is (x 64 px). With b 0
// it is a ring: r how old, g how strong, a how wide it gets. Worked out by the world pixel, only over water.
uniform sampler2D bank_map : filter_linear, repeat_disable;
uniform vec2 river_from = vec2(0.0);
uniform vec2 river_size = vec2(1.0);

varying vec4 mark;
varying vec2 world;

void vertex() {
	mark = COLOR;
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float blobs(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(world);
	vec2 mid = floor(world - (UV - 0.5) * 128.0 + 0.5);
	vec2 rel = (p - mid) * vec2(1.0, 1.6); // seen from above at a slant
	float r = mark.a * 64.0;
	float edge = (texture(bank_map, ((p + 0.5 - river_from) / 16.0 + 0.5) / river_size).r * 255.0 - 128.0) / 32.0;
	float a = 0.0;
	vec3 col = vec3(0.70, 0.78, 0.75);
	if (mark.b < 0.004) {
		float at = length(rel);
		float wide = r * sqrt(mark.r);
		float broken = step(0.30 + 0.35 * mark.r, blobs(p / vec2(4.0, 3.0) + mid));
		a = (step(abs(at - wide), 0.75) + 0.55 * step(abs(at - wide * 0.58), 0.7)) * broken * mark.g * (1.0 - mark.r);
		col = vec3(0.60, 0.70, 0.69);
	} else {
		vec2 way = normalize((mark.rg * 2.0 - 1.0) * vec2(1.0, 1.6) + vec2(0.0001, 0.0));
		float along = dot(rel, way);
		float across = dot(rel, vec2(-way.y, way.x));
		float side = abs(across);
		float power = mark.b;
		float t = TIME;
		float far = r * 2.4 + 34.0 * power;
		float gone = clamp(along / far, 0.0, 1.0);
		float n = blobs(vec2((along - t * 24.0) / 7.0, across / 2.3) + mid * 0.37);
		float churn = blobs(p / 2.6 + vec2(t * 2.2, -t * 1.7));
		// it piles up before the thing and parts
		float off = length(rel) - r;
		a = max(a, step(-1.0, off) * step(off, 0.6 + 2.2 * power) * step(along, r * 0.45) * step(0.48 - 0.25 * power, churn) * 0.85);
		// two lines of broken water spread behind it
		float arm = side - (r * 0.95 + max(along, 0.0) * 0.27 + 0.8 * sin(along * 0.16 - t * 3.0));
		a = max(a, step(abs(arm), 1.1 + 0.9 * power * (1.0 - gone)) * step(-r * 0.3, along) * step(0.42 + 0.50 * gone, n) * (0.62 - 0.40 * gone));
		// and white water tumbles in between
		float inside = step(side, r * (0.95 - 0.35 * gone)) * step(0.0, along) * step(r * 0.7, length(rel));
		a = max(a, inside * step(0.60 + 0.38 * gone - 0.12 * power, n) * (0.60 - 0.35 * gone));
		a *= 0.30 + 0.70 * power;
		a *= step(along, far);
		if (a < 0.05 && inside > 0.5 && gone < 0.5) { // the slack water in its lee
			col = vec3(0.05, 0.09, 0.10);
			a = 0.20 * (1.0 - gone * 2.0) * power;
		}
	}
	COLOR = vec4(col, floor(a * 8.0 + 0.5) / 8.0 * step(edge, -0.04));
}
