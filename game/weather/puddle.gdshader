shader_type canvas_item;
// Rain puddles and soaked mud (game/weather/puddles.gd). TEXTURE's red is the site's depth map (0 at the
// rim, 1 at the deepest point). Three modes:
//   0 water: TEXTURE's alpha is the water at this fill (the script picks the fill level's picture, so
//     the sprite can clip its reflection children to the water). Pond-water colours, deeper in the
//     middle, the far bank's shadow along the top edge and a light near edge, drifting sky streaks,
//     raindrop rings (`rain`) and up to 6 step ripples (`ripples`: world x, y, start time, strength).
//   1 damp: the darker soil round a puddle (depth past 1 - damp), see-through.
//   2 mud: rain-soaked soil worms come up in: dark glossy mud spreading from the middle with `fill`,
//     worm casts (little curls of fresh earth) and the odd bubble; once dug (`dug`), turned clods
//     round a dark hole.
// Everything is worked out per world pixel (or per texture pixel for the casts), so it stays on the
// pixel grid.

uniform int mode = 0;
uniform float fill : hint_range(0.0, 1.0) = 1.0;
uniform float damp : hint_range(0.0, 1.0) = 1.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float now = 0.0; // game seconds (stops while paused)
uniform float seed = 0.0;
uniform bool dug = false;
uniform vec4 ripples[6];

uniform vec4 deep_color : source_color = vec4(0.106, 0.141, 0.149, 1.0);    // 1b2426
uniform vec4 water_color : source_color = vec4(0.133, 0.188, 0.184, 1.0);   // 22302f
uniform vec4 shallow_color : source_color = vec4(0.165, 0.231, 0.224, 1.0); // 2a3b39
uniform vec4 light_color : source_color = vec4(0.306, 0.400, 0.384, 1.0);   // 4e6662
uniform vec4 ring_color : source_color = vec4(0.400, 0.486, 0.463, 1.0);    // 667c76
uniform vec4 glint_color : source_color = vec4(0.690, 0.671, 0.702, 1.0);   // b0abb3
uniform vec4 damp_color : source_color = vec4(0.161, 0.114, 0.059, 0.42);   // 291d0f, see-through
uniform vec4 mud_dark : source_color = vec4(0.122, 0.098, 0.063, 1.0);      // 1f1910
uniform vec4 mud_color : source_color = vec4(0.173, 0.141, 0.086, 1.0);     // 2c2416
uniform vec4 mud_wet : source_color = vec4(0.200, 0.173, 0.110, 1.0);       // 332c1c
uniform vec4 cast_color : source_color = vec4(0.380, 0.251, 0.188, 1.0);    // 614030
uniform vec4 cast_light : source_color = vec4(0.627, 0.451, 0.408, 1.0);    // a07368
uniform vec4 clod_color : source_color = vec4(0.302, 0.192, 0.122, 1.0);    // 4d311f
uniform vec4 sheen_color : source_color = vec4(0.475, 0.455, 0.478, 1.0);   // 79747a

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// A ring 1 px wide, squashed for the low top-down view: 1 on the ring, 0 off it.
float ring(vec2 p, vec2 centre, float radius) {
	float d = length((p - centre) * vec2(1.0, 1.8));
	return step(abs(d - radius), 0.75);
}

vec4 water(sampler2D tex, vec4 src, vec2 uv, vec2 texel) {
	vec2 p = floor(world);
	float inner = clamp((src.r - (1.0 - fill)) / max(fill, 0.001), 0.0, 1.0); // 0 waterline .. 1 deepest
	vec3 col = inner > 0.55 ? deep_color.rgb : (inner > 0.22 ? water_color.rgb : shallow_color.rgb);
	if (texture(tex, uv - vec2(0.0, texel.y)).a < 0.5) {
		col = deep_color.rgb; // the far bank's shadow on the water
	} else if (texture(tex, uv + vec2(0.0, texel.y)).a < 0.5) {
		col = light_color.rgb; // light catching the near edge
	}
	float streak = step(0.965, sin(p.y * 0.9 + 1.6 * sin(p.x * 0.19 + now * 0.35) + now * 0.5))
		* step(0.35, sin(p.x * 0.33 + p.y * 1.7 - now * 0.25));
	col = mix(col, light_color.rgb, streak * 0.6);

	float drops = 0.0;
	if (rain > 0.01) {
		vec2 cell = floor(p / 10.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 c = cell + vec2(float(x), float(y));
				float h = hash(c);
				float period = 0.7 + h * 0.5;
				float cycle = floor((now + h * 9.0) / period);
				float age = fract((now + h * 9.0) / period) * period;
				if (hash(c + cycle * 0.37) > rain * 0.75) {
					continue;
				}
				vec2 centre = c * 10.0 + 2.0 + vec2(hash(c + cycle), hash(c - cycle)) * 6.0;
				float fade = 1.0 - age / 0.5;
				if (fade > 0.0) {
					drops = max(drops, ring(p, centre, age * 13.0) * fade);
					drops = max(drops, step(length(p - centre), 0.5) * step(age, 0.08));
				}
			}
		}
	}
	col = mix(col, ring_color.rgb, drops * 0.85);

	float steps = 0.0;
	float splash = 0.0;
	for (int i = 0; i < 6; i++) {
		vec4 r = ripples[i];
		float age = now - r.z;
		if (r.w <= 0.0 || age < 0.0 || age > 1.2) {
			continue;
		}
		float fade = 1.0 - age / 1.2;
		steps = max(steps, ring(p, r.xy, age * 24.0 * r.w) * fade);
		steps = max(steps, ring(p, r.xy, max(age - 0.2, 0.0) * 19.0 * r.w) * fade * 0.7 * step(0.2, age));
		splash = max(splash, step(length((p - r.xy) * vec2(1.0, 1.8)), 2.5 * r.w) * step(age, 0.12));
	}
	col = mix(col, ring_color.rgb, steps);
	col = mix(col, glint_color.rgb, splash * 0.8);
	float h = hash(p);
	col = mix(col, glint_color.rgb, step(0.997, h) * step(0.92, sin(now * 2.1 + h * 91.0)) * 0.8);
	return vec4(col, 1.0);
}

vec4 mud(vec4 src, vec2 uv, vec2 texel) {
	if (src.r <= 1.0 - fill || fill <= 0.001) {
		return src.r > 1.0 - min(fill + 0.25, 1.0) && fill > 0.001 ? damp_color : vec4(0.0);
	}
	vec2 q = floor(uv / texel); // this texture pixel
	vec2 p = floor(world);
	float inner = clamp((src.r - (1.0 - fill)) / max(fill, 0.001), 0.0, 1.0);
	if (dug) {
		// turned earth: clods in two browns, a dark hole in the middle
		if (inner > 0.7) {
			return mud_dark;
		}
		float c = hash(q + seed);
		return c > 0.6 ? cast_light : (c > 0.25 ? clod_color : mud_wet);
	}
	vec4 col = inner > 0.5 ? mud_color : mud_wet;
	// worm casts: small curls of fresh earth, one in some of the 6 px cells
	vec2 cell = floor(q / 6.0);
	if (hash(cell + seed) < 0.45) {
		vec2 c = cell * 6.0 + 2.0 + floor(vec2(hash(cell + seed + 3.1), hash(cell + seed + 7.7)) * 2.0);
		vec2 d = q - c;
		if (d == vec2(0.0, 0.0) || d == vec2(1.0, 0.0) || d == vec2(1.0, -1.0) || d == vec2(2.0, -1.0)) {
			col = cast_light;
		} else if (d == vec2(-1.0, 0.0) || d == vec2(0.0, 1.0) || d == vec2(1.0, 1.0)) {
			col = cast_color;
		}
	}
	// a wet sheen and the odd bubble
	float h = hash(p + seed);
	col = mix(col, sheen_color, step(0.985, h) * (0.6 + 0.4 * step(0.5, sin(now * 1.7 + h * 50.0))));
	return col;
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	if (src.a < 0.5) {
		COLOR = vec4(0.0);
	} else if (mode == 0) {
		COLOR = fill > 0.001 ? water(TEXTURE, src, UV, TEXTURE_PIXEL_SIZE) : vec4(0.0);
	} else if (mode == 1) {
		COLOR = src.r > 1.0 - damp && damp > 0.001 ? damp_color : vec4(0.0);
	} else {
		COLOR = mud(src, UV, TEXTURE_PIXEL_SIZE);
	}
}
