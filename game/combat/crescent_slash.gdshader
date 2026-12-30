shader_type canvas_item;
// The Crescent Slash's trail (CrescentSlash): a painted strip (tools/make_crescent_art.py) laid round him and uncovered as the blade goes by;
// under it a fainter one, a little behind and further in. Two of these: the far half is drawn behind him, the near half before him.
render_mode unshaded, blend_premul_alpha;

uniform sampler2D strips : filter_linear, source_color;
instance uniform float row = 0.0; // which strip
instance uniform float toward = 0.0; // the angle of the aim on the flat ground
instance uniform float head = 0.0; // where the blade is, radians from the aim, + his right
instance uniform float from_ = -1.8; // the ends of its way
instance uniform float to_ = 1.9;
instance uniform float way = 1.0; // 1 to his right, -1 back again
instance uniform float left = 1.0;
instance uniform float half_ = 1.0; // 1 the near half, -1 the far one
instance uniform float covers = 0.0; // light (0) or matter (1)
instance uniform float dim = 1.0;
instance uniform float drift = 0.0; // it goes outward as it thins
instance uniform float seed = 0.0;
instance uniform float nudge = 0.0; // the halves are sorted apart by a px: this puts them together again

const float ROWS = 13.0;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

vec4 strip(float a, float r, float outer, float thick) {
	float u = (a - from_) / (to_ - from_);
	u = way > 0.0 ? u : 1.0 - u;
	// a crescent: broad in the middle, a thread at both ends
	float y = 0.13 + (outer - r) / (thick * (0.35 + 0.65 * sin(clamp(u, 0.0, 1.0) * 3.14159)));
	float in_ = step(0.0, u) * step(u, 1.0) * step(0.0, y) * step(y, 0.985);
	vec4 c = texture(strips, vec2(clamp(u, 0.004, 0.996), (row + clamp(y, 0.01, 0.985)) / ROWS));
	c.a *= in_;
	return c;
}

void fragment() {
	vec2 o = (UV - 0.5) * 2.0 + vec2(0.0, nudge);
	float r = length(o);
	float a = atan(o.y, o.x) - toward;
	a = mod(a + 3.14159, 6.28318) - 3.14159;
	float back = (head - a) * way; // > 0: the blade has been there
	float been = smoothstep(-0.02, 0.05, back);
	float old = smoothstep(0.9, 3.6, back); // the oldest of it thins first
	float outer = 0.80 + 0.10 * drift;
	vec4 c = strip(a, r, outer, 0.52);
	// the second, lagging behind
	vec4 c2 = strip(a + 0.10 * way, r, outer - 0.15 - 0.05 * drift, 0.34);
	c2.a *= 0.42 * smoothstep(0.12, 0.5, back);
	float a1 = c.a * been;
	float a2 = c2.a * (1.0 - a1);
	vec3 rgb = c.rgb * a1 + c2.rgb * a2;
	float al = a1 + a2;
	// the edge at the blade itself: a beat of white
	float lead = exp(-pow(back / 0.16, 2.0)) * step(0.0, back) * smoothstep(0.34, 0.5, r) * smoothstep(outer + 0.02, outer - 0.05, r) * left * smoothstep(0.1, 0.6, way > 0.0 ? head - from_ : to_ - head);
	// it thins in holes, not like a sheet of glass
	float there = left * (1.0 - 0.75 * old);
	float hole = smoothstep(1.0 - there * 1.3, 1.3 - there * 1.3, 0.35 * al + 0.65 * noise(vec2(a * 9.0 + seed, r * 16.0)));
	float gone = mix(hole, 1.0, smoothstep(0.8, 1.0, there)) * min(there * 1.7, 1.0);
	rgb *= gone * mix(1.0, dim, covers);
	al *= gone;
	rgb += vec3(1.0, 1.0, 1.0) * lead * 0.35;
	al = max(al, lead * 0.35);
	float side = step(0.0, o.y * half_);
	float white = smoothstep(0.4, 1.0, min(rgb.r, min(rgb.g, rgb.b)));
	COLOR = vec4(min(rgb, vec3(1.0)), al * max(covers, max(white, 0.3))) * side;
}
