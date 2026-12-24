shader_type canvas_item;
// Pond and lake water on the Water TileMapLayer, kept on the pixel grid (every effect is worked out per
// world pixel, so nothing blurs). Only water pixels change (blue-green ones); the muddy bank is left
// as drawn.
// Depth: FishingWaters' depth map (per tile, 0 at the bank .. 1 far out in deep water; filtered smooth
// between tiles) colours the water from a lighter, greener shallow by the banks through the middle to
// a dark deep, in `levels` bands that meet in an ordered dither. The tile's own pale specks are
// smoothed away (only its darker shading is kept, faintly), so the water reads calm.
// On top: thin dashed ripple lines drifting across (the flow), a slow stepped swell and the odd glint.

uniform vec4 shallow_color : source_color = vec4(0.200, 0.290, 0.270, 1.0);
uniform vec4 middle_color : source_color = vec4(0.122, 0.180, 0.180, 1.0);
uniform vec4 deep_color : source_color = vec4(0.063, 0.098, 0.110, 1.0);
uniform float levels = 6.0;
uniform vec4 crest_color : source_color = vec4(0.40, 0.49, 0.46, 1.0); // ripple line (667c76-ish)
uniform vec4 glint_color : source_color = vec4(0.69, 0.67, 0.70, 1.0); // a sparkle (b0abb3)
uniform float speed = 1.0;
uniform float crest_strength = 0.5;
uniform float swell_strength = 0.06;
uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform vec2 depth_origin = vec2(0.0); // world px of the map's top-left corner
uniform vec2 depth_size = vec2(0.0); // world px the map covers (0: no depth map yet)

// Winter (Seasons): how far the ponds are frozen (from the banks inward), snow on the muddy banks, and the
// lake, which stays open (left, top, right, bottom in world px).
uniform float ice = 0.0;
uniform float snow = 0.0;
uniform vec4 lake = vec4(0.0);

varying vec2 world;

void vertex() {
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
	vec4 c = texture(TEXTURE, UV);
	// water pixels: more blue / green than red (the bank's mud and the dirt are warm browns)
	float watery = step(c.r + 0.015, c.b) * step(c.r, c.g + 0.04);
	vec2 p = floor(world); // this world pixel
	float t = TIME * speed;

	// depth: banded, dithered colour from shallow to deep
	float v = 0.45;
	if (depth_size.x > 0.0) {
		v = texture(depth_map, (world - depth_origin) / depth_size).r;
	}
	int bx = int(mod(p.x, 4.0));
	int by = int(mod(p.y, 4.0));
	float bayer[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	float level = clamp(floor(v * levels + bayer[bx + by * 4] / 16.0), 0.0, levels) / levels;
	vec3 base = level < 0.5 ? mix(shallow_color.rgb, middle_color.rgb, level * 2.0)
		: mix(middle_color.rgb, deep_color.rgb, (level - 0.5) * 2.0);
	// keep only the tile's darker shading (the bank's shadow, soft mottling), never its pale specks
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	base *= 1.0 - clamp((0.165 - lum) * 3.0, 0.0, 0.25);

	// ripple lines: horizontal-ish waves, bent slowly, broken into dashes, drifting down the surface
	float bend = 1.7 * sin(p.x * 0.085 + t * 0.7) + 0.8 * sin(p.x * 0.031 - t * 0.45);
	float wave = sin(p.y * 0.52 + bend - t * 1.25);
	float dash = step(0.15, sin(p.x * 0.21 + p.y * 0.9 + t * 0.6 + sin(p.y * 0.13) * 3.0));
	float crest = step(0.955, wave) * dash;

	// slow swell: broad soft areas a touch lighter / darker, stepped into 3 levels
	float swell = sin(p.x * 0.045 + t * 0.35) * sin(p.y * 0.06 - t * 0.28) + 0.5 * sin((p.x - p.y) * 0.03 + t * 0.22);
	swell = floor(swell * 1.5 + 0.5) / 1.5;

	vec3 col = base * (1.0 + swell * swell_strength);
	col = mix(col, crest_color.rgb, crest * crest_strength * (1.0 - level * 0.35));

	// glints: a few pixels twinkle, each on its own beat
	float h = hash(p);
	float twinkle = step(0.9985, h) * step(0.9, sin(t * 2.3 + h * 97.0));
	col = mix(col, glint_color.rgb, twinkle * 0.75);

	// ice: pale, with white cracks and blown snow by the banks
	bool open = p.x >= lake.x && p.x < lake.z && p.y >= lake.y && p.y < lake.w;
	if (ice > 0.0 && !open && v * 0.9 + blobs(p / 22.0) * 0.35 < ice * 1.45) {
		vec3 sheet = mix(vec3(0.66, 0.76, 0.84), vec3(0.36, 0.50, 0.62), level * 1.1);
		float shine = step(0.62, fract((p.x + p.y * 2.0) / 90.0 + blobs(p / 60.0) * 0.6)) * step(fract((p.x + p.y * 2.0) / 90.0), 0.92);
		sheet += 0.035 * shine;
		float a = blobs(p / vec2(31.0, 23.0) + 4.0);
		float b = blobs(p / vec2(17.0, 27.0) + 31.0);
		float crack = step(abs(a - 0.5), 0.012) + step(abs(b - 0.52), 0.008);
		sheet = mix(sheet, vec3(0.86, 0.92, 0.96), clamp(crack, 0.0, 1.0) * 0.75);
		float blown = step(0.62 + level * 0.5, blobs(p / vec2(26.0, 9.0) + 13.0));
		sheet = mix(sheet, vec3(0.80, 0.87, 0.93), blown);
		col = sheet;
	}
	vec3 bank = mix(vec3(0.29, 0.34, 0.42), vec3(0.56, 0.62, 0.71), clamp((lum - 0.08) * 3.6, 0.0, 1.0));
	vec3 earth = mix(c.rgb, bank, step(blobs(p / 17.0) * 0.98 + 0.01, snow));
	COLOR = vec4(mix(earth, col, watery), c.a);
}
