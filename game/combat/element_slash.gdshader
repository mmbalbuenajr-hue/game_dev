shader_type canvas_item;
// The pictures of the elements' Crushing Slash (ElementSlash): light is added to what is there (white covers it), solid things cover.
// Never dimmed twice: light things ignore the night, solid ones take a `day` of their own.
render_mode unshaded, blend_premul_alpha;

instance uniform float solid = 0.0; // 0 light .. 1 covers
instance uniform float left = 1.0; // how much of it is there
instance uniform float grown = 1.0; // risen out of the ground (things), run along (marks), swept (the slash), 0..1
instance uniform float mode = 0.0; // 0 thing, 1 mark, 2 slash, 3 a round field (ElementSlam)
instance uniform float sway = 0.0; // flames and smoke: px it bends at the top
instance uniform float age = 0.0;
instance uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0); // its place in the sheet, px
instance uniform float dim = 1.0; // the day on a solid thing
instance uniform float turn = 0.0; // a field that turns, radians
instance uniform float wave = -1.0; // where a wave of light runs through a field, 0 middle .. 1 rim
instance uniform float strength = 1.0; // of a field, once it has calmed
instance uniform vec4 burn = vec4(0.0); // a mark that has gone cold: this color instead

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = (UV * size - part.xy) / part.zw; // 0..1 in its own picture
	float there = 1.0;
	float run = 0.0;
	if (mode < 0.5) { // it comes up out of the ground: its foot stays, the rest is pushed up
		float foot = 0.93;
		if (solid > 0.5) { // pushed up from below: its point first
			there = mix(step(p.y, foot + 0.02), 1.0, step(0.999, grown));
			p.y -= (1.0 - grown) * foot;
		} else { // light and fire shoot up
			p.y = foot - (foot - p.y) / max(grown, 0.02);
		}
		float up = clamp((foot - p.y) / foot, 0.0, 1.0);
		p.x += (noise(vec2(p.y * 5.0 + age * 3.4, age * 1.3)) - 0.5) * sway * up / part.z * 2.0;
		p.x += (noise(vec2(p.y * 13.0 + age * 7.0, 9.0 + age * 2.0)) - 0.5) * sway * up / part.z * 0.8;
	} else if (mode < 1.5) {
		there = smoothstep(grown * 1.15, grown * 1.15 - 0.15, p.x);
	} else if (mode > 2.5) {
		vec2 o = p - 0.5;
		float d = length(o) * 2.0;
		float ragged = noise(vec2(atan(o.y, o.x) * 4.0, 3.0)) * 0.12;
		there = smoothstep(grown * 1.2, grown * 1.2 - 0.14, d + ragged);
		run = exp(-pow((d - wave) / 0.09, 2.0)) * step(0.0, wave);
		p = 0.5 + mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * o;
	} else {
		float k = p.y + 0.12 * (1.0 - p.x);
		there = smoothstep(grown * 1.5, grown * 1.5 - 0.3, k);
	}
	there *= step(0.0, p.x) * step(p.x, 1.0) * step(0.0, p.y) * step(p.y, 1.0);
	vec4 c = texture(TEXTURE, (part.xy + clamp(p, 0.0, 1.0) * part.zw) * TEXTURE_PIXEL_SIZE);
	// it thins out in holes, not like a sheet of glass
	float hole = smoothstep(1.0 - left * 1.25, 1.25 - left * 1.25, noise(p * part.zw / 9.0 + age * 0.15) * 0.6 + 0.35 * c.a);
	float a = c.a * there * mix(hole, 1.0, smoothstep(0.85, 1.0, left)) * min(left * 1.6, 1.0) * strength;
	vec3 rgb = mix(c.rgb * mix(1.0, dim, solid), burn.rgb, burn.a);
	rgb *= 1.0 + run * mix(0.9, 0.5, solid);
	float white = smoothstep(0.35, 0.95, min(rgb.r, min(rgb.g, rgb.b)));
	COLOR = vec4(min(rgb, vec3(1.0)) * a, a * max(max(solid, burn.a), white));
}
