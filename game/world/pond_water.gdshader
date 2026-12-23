shader_type canvas_item;
// Animated pond water on the Water TileMapLayer, kept on the pixel grid (every effect is worked out
// per world pixel, so nothing blurs): thin dashed ripple lines drifting across the surface, a slow
// darker / lighter swell, and the odd glint twinkling. Only water pixels change (blue-green ones);
// the muddy bank (browns) is left as drawn. Depth (FishingWaters' depth map: 0 shallow, 0.5 medium,
// 1 deep per tile) darkens the water a little and cools it toward deep_tint, in three dithered bands.

uniform vec4 crest_color : source_color = vec4(0.40, 0.49, 0.46, 1.0); // ripple line (from the palette, 667c76-ish)
uniform vec4 glint_color : source_color = vec4(0.69, 0.67, 0.70, 1.0); // a sparkle (b0abb3)
uniform float speed = 1.0;
uniform float crest_strength = 0.55;
uniform float swell_strength = 0.12;
uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform vec2 depth_origin = vec2(0.0); // world px of the map's top-left corner
uniform vec2 depth_size = vec2(0.0); // world px the map covers (0: no depth shading)
uniform vec4 deep_tint : source_color = vec4(0.10, 0.17, 0.19, 1.0);
uniform float depth_darken = 0.16;
uniform float depth_cool = 0.22;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// water pixels: more blue / green than red (the bank's mud and the dirt are warm browns)
	float watery = step(c.r + 0.015, c.b) * step(c.r, c.g + 0.04);
	vec2 p = floor(world); // this world pixel
	float t = TIME * speed;

	// ripple lines: horizontal-ish waves, bent slowly, broken into dashes, drifting down the surface
	float bend = 1.7 * sin(p.x * 0.085 + t * 0.7) + 0.8 * sin(p.x * 0.031 - t * 0.45);
	float wave = sin(p.y * 0.52 + bend - t * 1.25);
	float dash = step(0.15, sin(p.x * 0.21 + p.y * 0.9 + t * 0.6 + sin(p.y * 0.13) * 3.0));
	float crest = step(0.955, wave) * dash;
	// a second, fainter set crossing at a slight angle
	float wave2 = sin((p.y + p.x * 0.18) * 0.37 + 1.3 * sin(p.x * 0.06 + t * 0.5) + t * 0.9);
	float crest2 = step(0.97, wave2) * step(0.3, sin(p.x * 0.17 - t * 0.4 + p.y * 0.5));

	// slow swell: broad soft areas a touch lighter / darker, stepped into 3 levels
	float swell = sin(p.x * 0.045 + t * 0.35) * sin(p.y * 0.06 - t * 0.28) + 0.5 * sin((p.x - p.y) * 0.03 + t * 0.22);
	swell = floor(swell * 1.5 + 0.5) / 1.5;

	vec3 col = c.rgb * (1.0 + swell * swell_strength);
	col = mix(col, crest_color.rgb, crest * crest_strength);
	col = mix(col, crest_color.rgb, crest2 * crest_strength * 0.55);

	// glints: a few pixels twinkle, each on its own beat
	float h = hash(p);
	float twinkle = step(0.9975, h) * step(0.9, sin(t * 2.3 + h * 97.0));
	col = mix(col, glint_color.rgb, twinkle * 0.85);

	if (depth_size.x > 0.0) {
		float v = texture(depth_map, (world - depth_origin) / depth_size).r;
		// 4x4 ordered dither so the bands meet in a pixel pattern, not a soft blend
		int bx = int(mod(p.x, 4.0));
		int by = int(mod(p.y, 4.0));
		int b = (bx + by * 4);
		float bayer[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
		float level = floor(clamp(v * 2.0 + (bayer[b] / 16.0 - 0.47) * 0.9, 0.0, 2.0) + 0.5) * 0.5;
		col *= 1.0 - depth_darken * level;
		col = mix(col, deep_tint.rgb, depth_cool * level);
	}

	COLOR = vec4(mix(c.rgb, col, watery), c.a);
}
