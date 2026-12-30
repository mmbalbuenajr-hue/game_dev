shader_type canvas_item;
// What a blade or a shield's rim draws through the air (SpellArc): a thin bright edge, streaks that flow after it, each element in its own way.
// In the world's px, thinning in holes. Two of them: the far half behind him, the near half before him. Also a ring that runs outward (`ring`).
render_mode unshaded, blend_premul_alpha;
#include "res://game/combat/spell_tones.gdshaderinc"

instance uniform float kind = 0.0;
instance uniform float toward = 0.0; // the angle of the aim on the flat ground
instance uniform float head = 0.0; // where the blade is, radians from the aim
instance uniform float way = 1.0; // 1 to his right, -1 to his left
instance uniform float tail = 2.6; // radians it hangs behind
instance uniform vec2 ends = vec2(-9.0, 9.0); // nothing outside these (radians from the aim)
instance uniform float outer = 30.0; // px
instance uniform float thick = 9.0;
instance uniform float left = 1.0;
instance uniform float half_ = 1.0; // 1 the near half, -1 the far one
instance uniform float ring = 0.0;
instance uniform float seed = 0.0;
instance uniform float dim = 1.0;
instance uniform vec3 size = vec3(64.0, 40.0, 0.0); // half the picture in px; the halves are sorted a px apart: z puts them together again

void fragment() {
	int k = int(kind + 0.5);
	vec2 at = floor((UV - 0.5) * 2.0 * size.xy + vec2(0.0, size.z)) + 0.5;
	vec2 o = vec2(at.x, at.y * size.x / size.y); // on the flat ground
	float r = length(o);
	float a = atan(o.y, o.x) - toward;
	a = mod(a + 3.14159, 6.28318) - 3.14159;
	float s = a * outer + seed * 31.0; // px along it
	float back = ring > 0.5 ? 0.0 : (head - a) * way;
	float b = clamp(back / tail, 0.0, 1.0);
	float in_ = step(0.0, back) * step(back, tail) * smoothstep(0.0, 0.25, a - ends.x) * smoothstep(0.0, 0.25, ends.y - a);
	float w = ring > 0.5 ? thick : thick * mix(1.0, 0.45, b) * smoothstep(-0.05, 0.3, back + 0.05);
	float t = TIME;
	// its outer edge: flames lick, water breaks, dust is ragged
	float rag = 0.0;
	if (k == 1) { rag = (noise(vec2(s * 0.22, t * 7.0)) - 0.3) * 6.0; }
	else if (k == 12) { rag = sin(s * 0.42 - t * 9.0) * 1.3 + (noise(vec2(s * 0.2, t * 3.0)) - 0.5) * 3.0; }
	else if (k == 7) { rag = (noise(vec2(s * 0.3, 3.0)) - 0.5) * 3.0; }
	else if (k == 4 || k == 10 || k == 2 || k == 11 || k == 6) { rag = (noise(vec2(s * 0.28, t * 1.6)) - 0.5) * 3.4; }
	float y = (outer + rag * (1.0 - 0.6 * b) - r) / max(w, 0.6); // 0 at the edge, 1 within
	in_ *= step(0.0, y) * step(y, 1.25);
	float flow = noise(vec2(s * 0.055 + back * 3.0, r * 0.95 + seed));
	float fine = noise(vec2(s * 0.12 + back * 5.0, r * 1.7 + 9.0));
	float v = pow(clamp(1.0 - y, 0.0, 1.0), 1.25) * (1.0 - 0.45 * b) * (0.62 + 0.85 * flow) + 0.18 * fine * (1.0 - y) * (1.0 - b);
	float cover = COVER[k];
	float strong = 0.85;
	float edge = step(y * w, 1.0) * (1.0 - 0.7 * b); // its outermost px
	vec3 rgb;
	float al;
	if (k == 9 || k == 0) { // lines of air
		float lines = 0.0;
		for (int i = 0; i < 4; i++) {
			float f = float(i);
			float line = outer - 1.0 - f * w * 0.27 - noise(vec2(s * 0.035 + f * 5.0, f)) * 3.0;
			float len_ = 0.35 + 0.65 * hash(vec2(f, floor(seed)));
			lines = max(lines, step(abs(r - line), 0.62) * (1.0 - smoothstep(0.55 * len_, len_, b)) * (1.0 - f * 0.16) * step(0.22, noise(vec2(s * 0.08 + f * 9.0, f + 2.0))));
		}
		v = max(lines, v * (k == 0 ? 0.75 : 0.42));
		rgb = ramp(k, v);
		al = smoothstep(0.08, 0.5, v) * 0.85;
	} else if (k == 3) { // a crooked thread, and one more
		float jump = floor(t * 14.0);
		float l1 = outer - 2.5 + (noise(vec2(s * 0.30, jump)) - 0.5) * 7.0;
		float l2 = outer - 6.0 + (noise(vec2(s * 0.22 + 40.0, jump + 5.0)) - 0.5) * 9.0;
		float d1 = abs(r - l1);
		float d2 = abs(r - l2);
		in_ = step(0.0, back) * step(back, tail) * smoothstep(0.0, 0.25, a - ends.x) * smoothstep(0.0, 0.25, ends.y - a);
		v = max(step(d1, 0.8), step(d2, 0.6) * 0.75) * (1.0 - 0.7 * b);
		float halo = exp(-d1 * 0.6) * 0.45 + exp(-d2 * 0.8) * 0.2;
		rgb = v > 0.3 ? ramp(k, v) : MID[k];
		al = max(v, halo * (1.0 - b));
		strong = 1.0;
	} else if (k == 6) { // a slit of nothing, light only along its rims
		float rim = max(edge, step(abs(y - 0.82), 0.6 / w) * step(0.35, fine) * (1.0 - b));
		rgb = mix(vec3(0.03, 0.01, 0.06), rim > 0.35 ? mix(LITE[k], CORE[k], step(0.75, rim)) : MID[k], max(step(0.35, rim), step(0.66, flow) * 0.55));
		al = step(0.16, v + rim) * mix(0.85, 0.3, b);
		cover = 1.0;
		strong = 1.0;
	} else {
		if (k == 12) { // light runs in it, foam on its crest
			v = v * 0.75 + 0.16 * step(0.55, noise(vec2(s * 0.16 - t * 2.0, r * 0.55 + t * 2.4)));
			v += step(y * w, 2.0) * step(0.42, noise(vec2(s * 0.5 - t * 4.0, r * 0.8))) * 0.8 * (1.0 - b);
			v = min(v, step(y * w, 2.2) > 0.5 ? 1.0 : 0.79);
		} else if (k == 7) { // wet: dark, one bright line
			v = min(v, 0.6) + step(abs(y * w - 1.6), 0.55) * 0.5 * (1.0 - b) * step(0.3, flow);
		} else if (k == 2 || k == 4 || k == 10) { // grains
			v *= 0.62 + 0.75 * hash(floor(at) + floor(seed));
			v += edge * 0.35;
		} else if (k == 5) { // clean light
			v = pow(clamp(1.0 - y, 0.0, 1.0), 2.0) * (1.0 - 0.8 * b) + edge * 0.4;
		} else if (k == 8) {
			v = v * 0.8 + step(0.72, noise(at * 0.55 + seed)) * 0.35 * (1.0 - y) * (1.0 - b);
		} else {
			v += edge * 0.3;
		}
		rgb = ramp(k, v);
		al = smoothstep(0.08, 0.34, v);
	}
	// the edge at the blade itself: a beat of white
	float lead = ring > 0.5 ? 0.0 : exp(-pow(back * outer / 3.5, 2.0)) * step(0.0, y) * step(y, 0.9);
	rgb = mix(rgb, k == 6 ? CORE[k] : vec3(1.0), lead * 0.6);
	al = max(al * strong, lead * 0.55) * in_;
	// it goes in small holes, the oldest first
	float there = clamp(left * 1.3 - 0.2 * b, 0.0, 1.0);
	al *= step(1.0 - there, 0.12 + 0.88 * noise(vec2(s * 0.24, r * 0.7 + seed))) * min(there * 2.0, 1.0);
	rgb *= mix(1.0, dim, cover);
	float side = step(0.0, at.y * half_);
	COLOR = vec4(rgb * al, al * cover) * side;
}
