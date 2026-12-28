shader_type canvas_item;
// The earth of the farmer's plots (TownField), drawn per world pixel: ridges and furrows that wind a little, clods, ragged edges, straw
// where grain was cut, dark when it has rained, white on the ridges under snow.

uniform sampler2D inside : filter_linear, repeat_disable; // a pixel a tile: r = earth here
uniform sampler2D beds : filter_nearest, repeat_disable; // r = px from row to row / 32, g = where the first row lies / 32, b = straw
uniform float wet = 0.0;
uniform float snow = 0.0;

varying vec2 v_world;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.y * 7.31);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 at = floor(v_world);
	float edge = texture(inside, UV).r + (noise(at * 0.17) - 0.5) * 0.42 + (hash(at) - 0.5) * 0.12;
	vec4 bed = texture(beds, UV);
	float period = max(bed.r * 32.0, 4.0);
	float bend = 2.5 * sin(at.x * 0.021 + 0.7) + 0.9 * (noise(vec2(at.x * 0.09, at.y * 0.02)) - 0.5);
	float k = fract((at.y - bed.g * 32.0 - bend) / period); // 0 on the ridge where the plants stand
	float ridge = abs(k - 0.5) * 2.0;
	float lump = noise(at * 0.33) * 0.6 + hash(floor(at / 2.0) + 9.0) * 0.4;
	float level = ridge * 0.72 + lump * 0.55 - 0.14;
	vec3 c = level < 0.22 ? vec3(0.150, 0.090, 0.062) : level < 0.45 ? vec3(0.205, 0.125, 0.082) : level < 0.72 ? vec3(0.262, 0.162, 0.104)
		: level < 0.96 ? vec3(0.318, 0.202, 0.130) : vec3(0.385, 0.258, 0.170);
	if (hash(at + 31.0) > 0.991) {
		c = vec3(0.45, 0.43, 0.39); // a stone
	}
	float straw = bed.b;
	if (straw > 0.0 && hash(floor(at * vec2(0.34, 1.0)) + 5.0) < straw * 0.34) {
		c = mix(vec3(0.52, 0.39, 0.19), vec3(0.66, 0.52, 0.27), hash(at));
	}
	c *= mix(1.0, 0.66, wet);
	float white = snow * 1.12 - (1.0 - ridge) * 0.62 - lump * 0.62;
	if (white > 0.30) {
		c = mix(vec3(0.70, 0.76, 0.83), vec3(0.86, 0.90, 0.94), step(0.55, white));
	}
	float a = step(0.5, edge);
	if (edge < 0.62) {
		c *= 0.86; // a dark lip where the grass ends
	}
	COLOR = vec4(c, a);
}
