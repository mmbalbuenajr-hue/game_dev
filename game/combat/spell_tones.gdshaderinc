// The elements' colors for the spells' arcs and grounds, in the order of SpellArc.ORDER: steel, fire, frost, storm, earth, light, shadow, blood, nature, wind, bone, poison, water.
const vec3 DEEP[13] = {vec3(0.45, 0.52, 0.62), vec3(0.62, 0.13, 0.05), vec3(0.28, 0.50, 0.75), vec3(0.28, 0.20, 0.75), vec3(0.36, 0.27, 0.18), vec3(0.72, 0.42, 0.10), vec3(0.05, 0.02, 0.10),
	vec3(0.34, 0.02, 0.05), vec3(0.20, 0.33, 0.12), vec3(0.36, 0.55, 0.54), vec3(0.47, 0.41, 0.30), vec3(0.18, 0.34, 0.06), vec3(0.08, 0.28, 0.50)};
const vec3 MID[13] = {vec3(0.70, 0.78, 0.88), vec3(0.95, 0.40, 0.09), vec3(0.55, 0.80, 0.97), vec3(0.52, 0.42, 1.0), vec3(0.60, 0.47, 0.32), vec3(1.0, 0.74, 0.28), vec3(0.22, 0.08, 0.45),
	vec3(0.62, 0.05, 0.09), vec3(0.42, 0.62, 0.22), vec3(0.65, 0.86, 0.83), vec3(0.76, 0.68, 0.51), vec3(0.45, 0.70, 0.12), vec3(0.20, 0.52, 0.78)};
const vec3 LITE[13] = {vec3(0.90, 0.95, 1.0), vec3(1.0, 0.74, 0.28), vec3(0.83, 0.95, 1.0), vec3(0.80, 0.75, 1.0), vec3(0.82, 0.69, 0.49), vec3(1.0, 0.91, 0.58), vec3(0.55, 0.32, 0.98),
	vec3(0.87, 0.12, 0.17), vec3(0.67, 0.83, 0.37), vec3(0.86, 0.98, 0.95), vec3(0.94, 0.88, 0.72), vec3(0.74, 0.93, 0.26), vec3(0.50, 0.80, 0.95)};
const vec3 CORE[13] = {vec3(1.0), vec3(1.0, 0.96, 0.76), vec3(1.0), vec3(1.0, 0.99, 1.0), vec3(0.98, 0.90, 0.72), vec3(1.0, 1.0, 0.92), vec3(0.88, 0.78, 1.0),
	vec3(1.0, 0.52, 0.52), vec3(0.92, 1.0, 0.65), vec3(1.0), vec3(1.0, 0.98, 0.90), vec3(0.95, 1.0, 0.65), vec3(0.95, 1.0, 1.0)};
// matter (1) or light (0)
const float COVER[13] = {0.0, 0.25, 0.4, 0.0, 1.0, 0.0, 1.0, 1.0, 0.9, 0.2, 0.9, 0.7, 0.75};

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float ridge(vec2 p) { // thin bright veins
	return 1.0 - abs(noise(p) * 2.0 - 1.0);
}

vec2 cells(vec2 p) { // x: how far from a cell's edge, y: the cell's own number
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 q = o + vec2(hash(i + o), hash(i + o + 7.7)) * 0.85 - f;
			float d = dot(q, q);
			if (d < a) { b = a; a = d; id = hash(i + o + 3.3); } else if (d < b) { b = d; }
		}
	}
	return vec2(sqrt(b) - sqrt(a), id);
}

vec3 ramp(int k, float v) {
	return v > 0.8 ? CORE[k] : v > 0.52 ? LITE[k] : v > 0.28 ? MID[k] : DEEP[k];
}
