shader_type canvas_item;
// One rain puddle (game/weather/puddles.gd). TEXTURE is the puddle's depth map: red = how deep that
// pixel is (0 at the rim, 1 at the deepest point), alpha 0 outside. `fill` (0..1) floods it from the
// deepest point outwards, so a puddle grows in the rain and shrinks unevenly back to its hollows as it
// dries; `damp` (a little ahead of fill) darkens the soil round the water, and lingers as it dries.
// Everything is worked out per world pixel, so it stays on the pixel grid:
//   - water in the pond's colours: deep in the middle, shallower at the rim, the far bank's shadow
//     along the top edge, a light rim along the near edge, faint drifting sky streaks;
//   - rain: drops landing and spreading rings (with `rain`);
//   - step ripples: up to 6 rings set by the script (`ripples`: world x, y, start time, strength),
//     two rings each spreading from where a foot came down, clipped to the water.

uniform float fill : hint_range(0.0, 1.0) = 1.0;
uniform float damp : hint_range(0.0, 1.0) = 1.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float now = 0.0; // game seconds (stops while paused)
uniform vec4 ripples[6];

uniform vec4 deep_color : source_color = vec4(0.106, 0.141, 0.149, 1.0);    // 1b2426
uniform vec4 water_color : source_color = vec4(0.133, 0.188, 0.184, 1.0);   // 22302f
uniform vec4 shallow_color : source_color = vec4(0.165, 0.231, 0.224, 1.0); // 2a3b39
uniform vec4 light_color : source_color = vec4(0.306, 0.400, 0.384, 1.0);   // 4e6662
uniform vec4 ring_color : source_color = vec4(0.400, 0.486, 0.463, 1.0);    // 667c76
uniform vec4 glint_color : source_color = vec4(0.690, 0.671, 0.702, 1.0);   // b0abb3
uniform vec4 damp_color : source_color = vec4(0.161, 0.114, 0.059, 0.42);   // 291d0f, see-through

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

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float depth = src.r;
	float edge = 1.0 - fill;
	if (src.a < 0.5 || fill <= 0.001 && damp <= 0.001) {
		COLOR = vec4(0.0);
	} else if (depth <= edge || fill <= 0.001) {
		// dry ground: damp soil round the water, or nothing
		COLOR = depth > 1.0 - damp ? damp_color : vec4(0.0);
	} else {
		vec2 p = floor(world);
		float above = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).r;
		float below = texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).r;
		float inner = (depth - edge) / max(fill, 0.001); // 0 at the waterline .. 1 at the deepest point
		vec3 col = inner > 0.55 ? deep_color.rgb : (inner > 0.22 ? water_color.rgb : shallow_color.rgb);
		if (above <= edge) {
			col = deep_color.rgb; // the far bank's shadow on the water
		} else if (below <= edge) {
			col = light_color.rgb; // light catching the near edge
		}

		// faint sky streaks drifting across
		float streak = step(0.965, sin(p.y * 0.9 + 1.6 * sin(p.x * 0.19 + now * 0.35) + now * 0.5))
			* step(0.35, sin(p.x * 0.33 + p.y * 1.7 - now * 0.25));
		col = mix(col, light_color.rgb, streak * 0.6);

		// raindrops: each 10 px cell has its own beat; a drop lands, then a ring spreads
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

		// step ripples: two rings each, spreading from where a foot came down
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

		// the odd glint
		float h = hash(p);
		col = mix(col, glint_color.rgb, step(0.997, h) * step(0.92, sin(now * 2.1 + h * 91.0)) * 0.8);
		COLOR = vec4(col, 1.0);
	}
}
