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

// Rivers (Rivers.give_map): a texel a tile corner: how far down the river, how far across it (px), how quick it is there (1: as usual). There the water
// runs: streaks along the flow, its bed seen in the shallows, white water over the fords.
uniform sampler2D river_map : filter_nearest, repeat_disable;
uniform sampler2D bank_map : filter_linear, repeat_disable; // a texel a tile corner: tiles to the waterline (128: on it, 32 a tile)
uniform vec2 river_from = vec2(0.0);
uniform vec2 river_size = vec2(1.0);
uniform bool river_on = false;
uniform bool shore_only = false; // the layer beside the water
uniform float rain = 0.0; // drops ring every water
uniform vec4 river_shallow : source_color = vec4(0.300, 0.375, 0.330, 1.0);
uniform vec4 river_middle : source_color = vec4(0.150, 0.245, 0.250, 1.0);
uniform vec4 river_deep : source_color = vec4(0.058, 0.108, 0.135, 1.0);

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

// (down the river, across it) at a world pixel; x 0: no river here.
vec3 river_at(vec2 p) {
	vec2 q = (p - river_from) / 16.0;
	ivec2 c = ivec2(floor(q));
	vec2 f = fract(q);
	vec3 sum = vec3(0.0);
	float all = 0.0;
	float first = 0.0;
	float most = -1.0;
	vec3 v[4];
	float w[4];
	for (int i = 0; i < 4; i++) {
		ivec2 o = ivec2(i & 1, i >> 1);
		v[i] = texelFetch(river_map, clamp(c + o, ivec2(0), ivec2(river_size) - 1), 0).rgb;
		w[i] = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
		if (v[i].x > 0.0 && w[i] > most) {
			most = w[i];
			first = v[i].x;
		}
	}
	if (most < 0.0) {
		return vec3(0.0);
	}
	for (int i = 0; i < 4; i++) {
		if (v[i].x > 0.0 && abs(v[i].x - first) < 70.0) { // (not the other arm of a bend)
			sum += v[i] * w[i];
			all += w[i];
		}
	}
	return all > 0.0 ? sum / all : vec3(0.0);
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

	// the river's edge: a smooth line through the tile corners' distances, frayed by small noise
	float edge = 9.0;
	if (river_on) {
		vec2 q = (p + 0.5 - river_from) / 16.0;
		edge = (texture(bank_map, (q + 0.5) / river_size).r * 255.0 - 128.0) / 32.0;
		if (edge < 1.6) {
			edge += (blobs(p / 11.0) - 0.5) * 0.62 + (blobs(p / 4.5 + 40.0) - 0.5) * 0.30;
		}
	}
	bool drawn = edge < 1.2; // near enough to an edge, or in the water, to be drawn by that line
	vec3 run = drawn ? river_at(p + 0.5) : vec3(0.0);
	bool runs = run.x > 0.0;
	if (drawn) {
		watery = 1.0;
		if (!runs) { // a pond: its colours without the tile's own square shading
			col *= 1.0 / max(1.0 - clamp((0.165 - lum) * 3.0, 0.0, 0.25), 0.1);
		}
	}
	float cover = 1.0;
	if (runs) {
		float pace = run.z;
		run = floor(run);
		base = level < 0.5 ? mix(river_shallow.rgb, river_middle.rgb, level * 2.0) : mix(river_middle.rgb, river_deep.rgb, (level - 0.5) * 2.0);
		// the bed: sand and pebbles, clear by the bank and gone where it gets deep
		float seen = clamp(1.0 - v * 1.75, 0.0, 1.0);
		vec2 cell = floor(p / vec2(5.0, 4.0));
		float peb = hash(cell + 3.0);
		vec2 off = fract(p / vec2(5.0, 4.0)) - vec2(0.3 + 0.4 * hash(cell + 9.0), 0.35 + 0.3 * hash(cell + 17.0));
		float stone = step(length(off * vec2(1.0, 1.2)), 0.13 + peb * 0.27) * step(0.45, peb);
		vec3 bed = mix(vec3(0.335, 0.315, 0.245), vec3(0.40, 0.375, 0.29), step(0.5, blobs(p / vec2(13.0, 8.0))));
		bed = mix(bed, mix(vec3(0.19, 0.21, 0.20), vec3(0.60, 0.58, 0.50), step(0.72, peb)), stone);
		bed = mix(bed, bed * 1.18, stone * step(off.y, -0.08));
		vec2 slab = floor(p / vec2(15.0, 11.0)); // a bigger stone here and there
		vec2 so = fract(p / vec2(15.0, 11.0)) - vec2(0.35 + 0.3 * hash(slab + 4.0), 0.4 + 0.2 * hash(slab + 8.0));
		float sr = 0.16 + 0.20 * hash(slab + 21.0);
		float big = step(0.60, hash(slab + 33.0)) * step(length(so * vec2(1.0, 1.1)) + 0.05 * (blobs(p / 3.0) - 0.5), sr);
		bed = mix(bed, mix(vec3(0.23, 0.25, 0.23), vec3(0.50, 0.49, 0.42), step(so.y, -sr * 0.15)), big);
		bed = mix(bed, vec3(0.20, 0.25, 0.17), step(0.70, blobs(p / vec2(9.0, 7.0) + 60.0)) * 0.45); // weed
		base = mix(base, mix(bed, river_shallow.rgb, 0.26 + 0.34 * smoothstep(-0.2, -1.9, edge)), seen * 0.92);
		// long streaks go by: three sets, each at a speed of its own (so they never shear apart); which are seen says how quick
		// it runs here: idle by the banks, quick in the middle and in the narrows
		float quick = pace * mix(0.45, 1.15, clamp(v * 1.7, 0.0, 1.0)); // 0.2 .. 2
		float w1 = clamp(1.25 - quick * 1.3, 0.0, 1.0);
		float w3 = clamp(quick * 1.5 - 1.15, 0.0, 1.0);
		float w2 = 1.0 - max(w1, w3) * 0.75;
		float a1 = blobs(vec2((run.x - t * 7.0) / 15.0, run.y / 3.0));
		float a2 = blobs(vec2((run.x - t * 19.0) / 27.0 + 40.0, run.y / 2.8 + 7.0));
		float a3 = blobs(vec2((run.x - t * 40.0) / 46.0 + 90.0, run.y / 2.2 + 23.0));
		float light = step(1.0 - 0.18 * w1, a1) * 0.7 + step(1.0 - 0.20 * w2, a2) * 0.85 + step(1.0 - 0.24 * w3, a3);
		float dark = step(a2, 0.17 * w2) + step(a3, 0.15 * w3);
		col = base * (1.0 - 0.13 * min(dark, 1.0));
		col = mix(col, crest_color.rgb, clamp(light, 0.0, 1.0) * (0.30 - 0.10 * level) * smoothstep(-0.5, -1.7, edge));
		// white water: over a ford's shallows and where it races, broken caps
		float cap = blobs(vec2((run.x - t * 27.0) / 9.0, run.y / 2.3 + 19.0));
		float shoal = smoothstep(0.42, 0.10, v) * smoothstep(1.0, 20.0, 62.0 - abs(run.y));
		shoal = max(shoal * clamp(quick * 1.8, 0.3, 1.0), smoothstep(1.25, 1.75, quick)) * smoothstep(-0.7, -1.5, edge);
		col = mix(col, vec3(0.66, 0.73, 0.70), step(0.915 - 0.05 * shoal, cap) * shoal * 0.8);
	}
	if (drawn) {
		// where it meets the land: the bank's shade on the water, a lapping line of light, then wet earth that dries outward
		float lap = edge + 0.07 * sin(t * 1.1 + blobs(p / 21.0) * 12.0);
		col = mix(col, col * 0.72, step(-0.20, lap) * step(lap, -0.06));
		col = mix(col, vec3(0.62, 0.68, 0.62), step(-0.40, lap) * step(lap, -0.27) * step(0.42, blobs(vec2(p.x + t * 2.0, p.y) / vec2(7.0, 5.0))) * 0.42);
		if (edge >= 0.0) {
			float grit = hash(p);
			vec3 wet = mix(vec3(0.150, 0.112, 0.085), vec3(0.205, 0.150, 0.108), blobs(p / 6.0));
			col = edge < 0.13 ? vec3(0.092, 0.070, 0.058) : wet * (0.92 + 0.16 * step(0.8, grit));
			vec2 pc = floor(p / 6.0);
			vec2 po = fract(p / 6.0) - vec2(0.3 + 0.4 * hash(pc + 2.0), 0.35 + 0.3 * hash(pc + 7.0));
			float peb2 = step(0.80, hash(pc + 13.0)) * step(length(po * vec2(1.0, 1.25)), 0.12 + 0.16 * hash(pc + 5.0));
			if (peb2 > 0.5 && edge > 0.13) {
				col = mix(vec3(0.30, 0.29, 0.27), vec3(0.47, 0.45, 0.40), step(po.y, 0.0));
			}
			float dry = smoothstep(0.30, 0.95, edge);
			cover = peb2 > 0.5 && edge < 0.9 ? 1.0 : step(dry, bayer[bx + by * 4] / 16.0 * 0.98) * (edge < 0.95 ? 1.0 : 0.0);
			// moss creeps over the bank in cushions, down to the lip
			float green = blobs(p / vec2(27.0, 19.0) + 71.0) * 0.72 + blobs(p / vec2(6.0, 4.5) + 15.0) * 0.28 - abs(edge - 0.42) * 0.24;
			if (green > 0.53 && edge > 0.05) {
				float tuft = blobs(p / vec2(3.0, 2.4) + 5.0);
				col = mix(vec3(0.135, 0.200, 0.110), vec3(0.215, 0.300, 0.140), step(0.42, tuft));
				col = mix(col, vec3(0.330, 0.420, 0.190), step(0.76, tuft) * step(0.56, green));
				col *= green < 0.55 ? 0.72 : 1.0;
				cover = edge < 1.1 ? 1.0 : 0.0;
			}
		}
	}
	if (rain > 0.02 && !(drawn && edge >= 0.0)) { // each drop a ring that spreads and goes
		vec2 g = floor(p / 13.0);
		float beat = t * 1.3 + hash(g) * 9.0;
		float turn = floor(beat);
		float age = fract(beat);
		if (hash(g + turn * 1.7) < rain * 0.55) {
			vec2 at = (g + 0.25 + 0.5 * vec2(hash(g + turn), hash(g + turn + 5.0))) * 13.0;
			float far = length((p - floor(at)) * vec2(1.0, 1.5));
			col = mix(col, vec3(0.60, 0.69, 0.70), step(abs(far - age * 5.5), 0.55) * (1.0 - age) * 0.6);
		}
	}

	// ice: pale, with white cracks and blown snow by the banks
	bool open = runs || (p.x >= lake.x && p.x < lake.z && p.y >= lake.y && p.y < lake.w);
	if (ice > 0.0 && !open && !(drawn && edge >= 0.0) && v * 0.9 + blobs(p / 22.0) * 0.35 < ice * 1.45) {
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
	if (drawn && edge >= 0.0) { // winter lies on the bank too
		col = mix(col, vec3(0.50, 0.56, 0.65), step(blobs(p / 17.0) * 0.98 + 0.01, snow) * step(0.13, edge));
	}
	if (river_on && !drawn && shore_only) {
		cover = 0.0;
	}
	COLOR = vec4(mix(earth, col, watery), c.a * cover);
}
