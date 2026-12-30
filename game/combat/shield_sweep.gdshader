shader_type canvas_item;
// The air the shield drags round with it (ShieldSweep): a wide thin band, brightest just behind the shield, with curved pressure lines in it.
// Two of these: the far half is drawn behind him, the near half before him.
render_mode unshaded, blend_premul_alpha;

instance uniform float toward = 0.0; // the angle of the aim on the flat ground
instance uniform float head = 1.6; // where the shield is, radians from the aim, + his right
instance uniform float tail = 1.6; // how far back the band still hangs
instance uniform float begin = 1.7; // where it began
instance uniform float left = 1.0;
instance uniform float half_ = 1.0; // 1 the near half, -1 the far one
instance uniform float grown = 0.0; // it drifts outward as it thins
instance uniform vec4 tint : source_color = vec4(0.86, 0.91, 0.98, 1.0);
instance uniform float seed = 0.0;
instance uniform float nudge = 0.0; // the halves are sorted apart by a px: this puts them together again

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 o = (UV - 0.5) * 2.0 + vec2(0.0, nudge);
	float r = length(o) - 0.07 * grown;
	float a = atan(o.y, o.x) - toward;
	a = mod(a + 3.14159, 6.28318) - 3.14159;
	float back = a - head; // > 0: the shield has been there
	float along = clamp(back / max(tail, 0.05), 0.0, 1.0);
	float in_ = smoothstep(-0.05, 0.03, back) * (1.0 - smoothstep(begin - 0.3, begin, a)) * step(0.0, o.y * half_);
	float fade = pow(1.0 - along, 1.15);
	float ragged = noise(vec2(a * 5.0 + seed, r * 3.0)) * 0.07;
	// thick at the shield, a thread at its tail
	float wide = mix(0.38, 0.10, along);
	float mid = 0.55 + 0.17 * along;
	float body = smoothstep(wide, wide * 0.25, abs(r - mid + ragged * 0.6));
	float edge = smoothstep(0.035, 0.0, abs(r - (mid + wide * 0.72 - ragged))) * (1.0 - along * 0.7);
	float lines = 0.0;
	for (int i = 0; i < 4; i++) {
		float at = mid + wide * (0.42 - 0.3 * float(i)) + 0.02 * sin(a * 2.3 + float(i) * 2.0 + seed);
		float broken = smoothstep(0.34, 0.6, noise(vec2(a * 3.2 + float(i) * 7.0 + seed, float(i))));
		lines += smoothstep(0.018, 0.0, abs(r - at)) * broken * (0.75 - 0.12 * float(i));
	}
	float light = (body * 0.5 + edge * 0.95 + lines * 0.75) * in_ * fade * left;
	vec3 c = mix(tint.rgb, vec3(1.0), clamp(edge * 0.6 + lines * 0.3, 0.0, 0.7) * (1.0 - along));
	light = clamp(light, 0.0, 0.92);
	COLOR = vec4(c * light, light * 0.72);
}
