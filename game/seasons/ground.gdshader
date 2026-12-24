shader_type canvas_item;
// The forest floor through the year. The Ground layer keeps its tiles; each is drawn from the season's
// picture of the same tileset. When a season turns, the new ground spreads over the old in ragged patches
// (`turn` 0..1). On it, pixel by pixel in the world: flowers (spring, a few in summer), fallen leaves
// (autumn), and glints and soft drifts in the snow (winter).

uniform sampler2D look_a : filter_nearest, repeat_disable;
uniform sampler2D look_b : filter_nearest, repeat_disable;
uniform int decor_a = 0; // 0 nothing, 1 spring, 2 summer, 3 autumn, 4 winter, 5 The Long Dusk
uniform int decor_b = 0;
uniform float turn = 1.0;
uniform float stride = 18.0; // px a tile takes up in TEXTURE (16 and its padding)

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 43.7);
}

float blobs(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 decorate(vec3 c, int kind, vec2 px, float grass) {
	if (kind == 1 || kind == 2) { // little flowers, gathered in drifts
		vec2 cell = floor(px / 6.0);
		float h = hash(cell + 7.0);
		float gather = blobs(px / 70.0 + 11.0);
		float share = (kind == 1 ? 0.34 : 0.10) * smoothstep(0.42, 0.75, gather);
		if (grass > 0.5 && h < share) {
			vec2 at = floor(vec2(hash(cell + 3.0), hash(cell + 5.0)) * 3.0) + 1.0;
			vec2 d = abs(px - cell * 6.0 - at);
			float k = hash(floor(px / 40.0) + 19.0);
			vec3 petal = k < 0.35 ? vec3(0.90, 0.88, 0.84) : (k < 0.65 ? vec3(0.86, 0.62, 0.72) : (k < 0.85 ? vec3(0.87, 0.75, 0.38) : vec3(0.58, 0.56, 0.80)));
			if (kind == 2) {
				petal = k < 0.5 ? vec3(0.90, 0.78, 0.36) : vec3(0.88, 0.86, 0.80);
			}
			if (d.x + d.y < 0.5) {
				return vec3(0.80, 0.62, 0.26);
			}
			if (d.x + d.y < 1.5) {
				return petal;
			}
		}
	} else if (kind == 3) { // leaves lying about, thick under the trees
		vec2 cell = floor(px / 4.0);
		float h = hash(cell + 13.0);
		float gather = blobs(px / 48.0 + 5.0);
		if (h < 0.04 + 0.34 * smoothstep(0.35, 0.8, gather)) {
			vec2 at = floor(vec2(hash(cell + 2.0), hash(cell + 4.0)) * 3.0);
			vec2 d = px - cell * 4.0 - at;
			float k = hash(cell + 23.0);
			vec3 leaf = k < 0.3 ? vec3(0.62, 0.27, 0.13) : (k < 0.6 ? vec3(0.72, 0.42, 0.16) : (k < 0.85 ? vec3(0.77, 0.58, 0.24) : vec3(0.48, 0.17, 0.13)));
			if (d.y == 0.0 && (d.x == 0.0 || d.x == 1.0)) {
				return leaf;
			}
			if (d == vec2(1.0, 1.0)) {
				return leaf * 0.72;
			}
		}
	} else if (kind == 4) {
		float drift = blobs(px / vec2(34.0, 16.0)) * 0.7 + blobs(px / vec2(13.0, 7.0) + 9.0) * 0.3;
		c *= 0.95 + 0.09 * floor(drift * 4.0) / 3.0;
		if (hash(px + 0.5) > 0.9975) {
			c = mix(c, vec3(1.0), 0.7);
		}
	}
	if (kind == 5) { // a few cold lights in the moss, pale threads through the ground
		vec2 cell = floor(px / 9.0);
		float h = hash(cell + 31.0);
		if (grass > 0.5 && h < 0.10 * smoothstep(0.4, 0.8, blobs(px / 60.0 + 3.0))) {
			vec2 at = floor(vec2(hash(cell + 3.0), hash(cell + 5.0)) * 6.0) + 1.0;
			vec2 d = abs(px - cell * 9.0 - at);
			float beat = 0.55 + 0.45 * sin(TIME * (0.6 + h * 6.0) + h * 90.0);
			vec3 cold = hash(cell + 9.0) < 0.6 ? vec3(0.60, 0.42, 0.92) : vec3(0.42, 0.80, 0.78);
			if (d.x + d.y < 0.5) {
				return mix(c, cold, 0.4 + 0.6 * beat);
			}
			if (d.x + d.y < 1.5) {
				return mix(c, cold, 0.35 * beat);
			}
		}
		float vein = abs(blobs(px / vec2(19.0, 13.0) + 40.0) - 0.5);
		if (vein < 0.012) {
			c = mix(c, vec3(0.36, 0.26, 0.50), 0.55);
		}
	}
	return c;
}

void fragment() {
	vec4 plain = texture(TEXTURE, UV);
	vec2 px = floor(world);
	vec2 local = px - floor(px / 16.0) * 16.0;
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / stride);
	vec2 at = (cell * 16.0 + local + 0.5) / vec2(textureSize(look_a, 0));
	float grass = step(plain.r * 0.76, plain.g);
	float n = blobs(px / 46.0) * 0.6 + blobs(px / 17.0 + 3.0) * 0.28 + hash(px) * 0.12;
	bool turned = n * 0.98 + 0.01 < turn;
	vec3 c = turned ? texture(look_b, at).rgb : texture(look_a, at).rgb;
	COLOR = vec4(decorate(c, turned ? decor_b : decor_a, px, grass), plain.a);
}
