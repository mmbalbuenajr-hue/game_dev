shader_type canvas_item;
// What a spell leaves on the ground (SpellGround), in the world's px, alive as long as it lasts: a round field, or a line (`long` > 0) that runs ahead.
render_mode unshaded, blend_premul_alpha;
#include "res://game/combat/spell_tones.gdshaderinc"

instance uniform float kind = 0.0;
instance uniform float reach = 60.0; // px to its rim
instance uniform vec2 size = vec2(64.0, 40.0); // half the picture in px
instance uniform float long = 0.0; // a line: how far it runs
instance uniform float toward = 0.0;
instance uniform float grown = 1.0;
instance uniform float left = 1.0;
instance uniform float wave = -1.0; // a strike runs through it, 0 middle to 1 rim
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform float dim = 1.0;

const float FLAT = 0.6;

void fragment() {
	int k = int(kind + 0.5);
	vec2 at = floor((UV - 0.5) * 2.0 * size) + 0.5;
	vec2 g = vec2(at.x, at.y / FLAT); // on the flat ground
	float t = age;
	float d; // 0 middle .. 1 rim
	float grows;
	float ang = atan(g.y, g.x);
	float rough = noise(at * 0.17 + seed) - 0.5;
	if (long > 0.0) {
		vec2 q = vec2(g.x * cos(toward) + g.y * sin(toward), -g.x * sin(toward) + g.y * cos(toward));
		float u = clamp(q.x / long, 0.0, 1.0);
		float wide = (6.0 + 7.0 * noise(vec2(q.x * 0.10 + seed, 1.0))) * (0.45 + 0.75 * sin(min(u * 1.15 + 0.15, 1.0) * 3.14159));
		d = length(vec2(max(abs(q.x - long * 0.5) - long * 0.5, 0.0), q.y)) / max(wide, 1.0) + rough * 0.5;
		grows = step(u, grown);
	} else {
		d = length(g) / reach + rough * 0.24;
		grows = step(d, grown);
	}
	float in_ = step(d, 1.0) * grows;
	float mid = clamp(1.0 - d, 0.0, 1.0);
	float strikes = wave >= 0.0 ? exp(-pow((d - wave) * 5.0, 2.0)) : 0.0;
	vec3 rgb = MID[k];
	float al = 0.0;
	float cover = COVER[k];
	vec2 p = g + seed * 13.0;
	if (k == 1) { // burnt earth, fire creeping in its veins
		float vein = ridge(p * 0.11 + vec2(0.0, t * 0.12));
		float hot = pow(vein, 11.0) * (0.35 + 0.8 * noise(p * 0.09 + t * 1.3)) * (1.0 + strikes);
		rgb = hot > 0.3 ? ramp(k, hot * 0.86) : vec3(0.06, 0.035, 0.03);
		al = hot > 0.3 ? 0.85 : 0.34 * smoothstep(0.0, 0.3, mid);
		cover = hot > 0.3 ? 0.3 : 1.0;
	} else if (k == 2) { // rime: fine needles, here and there a glint
		vec2 c = cells(p * 0.13);
		float needle = step(c.x, 0.07) + step(0.86, noise(vec2(ang * 24.0, length(g) * 0.13)));
		float glint = step(0.985, hash(floor(at) + floor(t * 5.0 + hash(floor(at)) * 9.0) * 0.37));
		rgb = glint > 0.5 ? vec3(1.0) : needle > 0.5 ? LITE[k] : mix(MID[k], LITE[k], 0.35 + 0.5 * c.y);
		al = glint > 0.5 ? 0.95 : needle > 0.5 ? 0.42 : 0.08 + 0.13 * c.y;
		al += strikes * 0.3;
		cover = 0.55;
	} else if (k == 3) { // threads that crawl
		float vein = pow(ridge(p * 0.10 + vec2(floor(t * 9.0) * 0.21, 0.0)), 12.0) + 0.6 * pow(ridge(p * 0.2 - vec2(0.0, floor(t * 11.0) * 0.17)), 16.0);
		rgb = vein > 0.45 ? CORE[k] : vein > 0.12 ? LITE[k] : MID[k];
		al = vein > 0.12 ? 0.9 : 0.10 * mid;
	} else if (k == 4) { // broken plates, light far down in the cracks
		vec2 c = cells(p * 0.085);
		float crack = step(c.x, 0.10);
		float lip = step(c.x, 0.17) * (1.0 - crack);
		rgb = crack > 0.5 ? mix(vec3(0.07, 0.045, 0.03), vec3(1.0, 0.62, 0.2), strikes * 0.9 + 0.35 * exp(-t * 2.0)) : lip > 0.5 ? LITE[k] * 0.9 : mix(DEEP[k], MID[k], c.y);
		al = crack > 0.5 ? 0.85 : lip > 0.5 ? 0.42 : 0.16;
	} else if (k == 5) { // rings and rays, slowly turning
		float r = d * reach;
		float rays = pow(0.5 + 0.5 * sin(ang * 12.0 + t * 0.5), 6.0) * smoothstep(1.0, 0.3, d);
		float line = step(abs(d - 0.90), 0.018) + step(abs(d - 0.62), 0.016) * step(0.25, fract(ang * 3.82 - t * 0.25)) + step(abs(d - 0.76), 0.03) * step(0.8, fract(ang * 5.73 + t * 0.2));
		if (long > 0.0) { line = step(abs(d - 0.8), 0.09); rays = 0.6 * noise(p * 0.12); }
		rgb = line > 0.5 ? CORE[k] : LITE[k];
		al = line > 0.5 ? 0.85 : rays * 0.26 + 0.08 + strikes * 0.35;
	} else if (k == 6) { // the pit: black, arms of light running down into it
		float arm = sin(ang * 3.0 + log(max(d, 0.04)) * 5.0 + t * 4.2);
		float thread = step(0.95, arm) * step(0.3, noise(vec2(ang * 5.0, d * 9.0 + t * 2.0))) * smoothstep(0.12, 0.35, d);
		float rim = step(0.92, d);
		if (long > 0.0) { thread = step(0.80, ridge(p * vec2(0.13, 0.13) - t * 0.3)); rim = step(0.86, d); }
		rgb = rim > 0.5 ? LITE[k] : thread > 0.5 ? mix(MID[k], LITE[k], d + strikes) : vec3(0.025, 0.01, 0.05);
		al = rim > 0.5 ? 0.7 : thread > 0.5 ? 0.8 : 0.6;
	} else if (k == 7 || k == 11) { // a pool: thick, wet, running out from its middle
		float body = noise(p * 0.075) * 0.6 + noise(p * 0.18 + 5.0) * 0.4 + mid * 0.55;
		float open = long > 0.0 ? 0.62 : 0.74;
		float wet = step(open, body);
		float shine = step(open + 0.05, body) * step(body, open + 0.10) * step(0.0, noise(p * 0.18 + vec2(5.0, 4.4)) - noise(p * 0.18 + 5.0));
		rgb = shine > 0.5 ? LITE[k] : body > open + 0.22 ? MID[k] : DEEP[k];
		float swell = 0.5 + 0.5 * sin(length(g) * 0.35 - t * 3.0);
		rgb = mix(rgb, LITE[k], step(0.93, swell) * step(0.5, noise(p * 0.2)) * 0.4 + strikes * 0.4);
		al = wet * (k == 7 ? 0.78 : 0.52);
		if (k == 11) { // bubbles come up, swell and burst
			vec2 cell = floor(p / 9.0);
			float own = hash(cell);
			float life = fract(t * (0.6 + own * 0.7) + own * 7.0);
			vec2 q = (fract(p / 9.0) - 0.5) * 9.0 - (vec2(hash(cell + 2.0), hash(cell + 5.0)) - 0.5) * 4.0;
			q.y *= FLAT;
			float br = 3.0 * smoothstep(0.0, 0.8, life);
			float rr = length(q);
			if (life < 0.85 && wet > 0.5 && own > 0.35) {
				if (abs(rr - br) < 0.6) { rgb = CORE[k]; }
				else if (rr < br) { rgb = mix(MID[k], LITE[k], 0.5); }
			}
		}
		cover = 1.0;
	} else if (k == 8) { // moss runs out, small flowers in it
		float moss = noise(p * 0.12) * 0.6 + noise(p * 0.45) * 0.4;
		float on = step(0.56 - mid * 0.16, moss);
		float flower = step(0.982, hash(floor(at * 0.5)));
		rgb = flower > 0.5 ? (hash(floor(at * 0.5) + 4.0) > 0.5 ? vec3(1.0, 0.86, 0.93) : vec3(1.0, 0.90, 0.50)) : ramp(k, 0.15 + 0.62 * noise(at * 0.8) * (0.4 + moss));
		al = on * (flower > 0.5 ? 0.95 : 0.46) + strikes * 0.15 * on;
	} else if (k == 9) { // air drawn round and round
		float turn = ang * 2.0 - length(g) * 0.06 - t * 5.0;
		float line = 0.0;
		for (int i = 0; i < 5; i++) {
			float f = float(i);
			float r0 = (0.2 + 0.18 * f) + 0.05 * sin(ang * 2.0 + f * 2.0);
			line = max(line, step(abs(d - rough * 0.24 - r0) * reach, 0.7) * step(0.45, fract((ang + t * (5.5 - f * 0.7)) / 6.28318 * 2.0 + f * 0.37)));
		}
		if (long > 0.0) {
			vec2 q = vec2(g.x * cos(toward) + g.y * sin(toward), -g.x * sin(toward) + g.y * cos(toward));
			line = step(0.86, ridge(vec2(q.x * 0.03 - t * 2.2, q.y * 0.32)));
		}
		rgb = line > 0.5 ? CORE[k] : LITE[k];
		al = line > 0.5 ? 0.62 : 0.05;
		cover = 0.2;
	} else if (k == 10) { // chalk and splinters
		vec2 c = cells(p * 0.10);
		float crack = step(c.x, 0.08);
		rgb = crack > 0.5 ? vec3(0.13, 0.10, 0.08) : step(0.86, hash(floor(at) + 2.0)) > 0.5 ? CORE[k] : mix(DEEP[k], LITE[k], c.y);
		al = crack > 0.5 ? 0.6 : 0.10 + 0.16 * noise(p * 0.2) + 0.45 * step(0.93, hash(floor(at) + 2.0));
	} else if (k == 12) { // shallow water: rings run outward, their crests break into foam
		float r = length(g);
		if (long > 0.0) { r = g.x * cos(toward) + g.y * sin(toward); }
		float swell = sin(r * 0.33 - t * 7.0 + noise(p * 0.05) * 2.2);
		float net = pow(ridge(p * 0.13 + vec2(t * 0.35, -t * 0.25)), 7.0);
		float foam = step(0.90, swell) * step(0.38, noise(p * 0.3 - t * 0.6)) + step(0.9, d) * step(0.35, noise(p * 0.35 + t));
		rgb = foam > 0.5 ? CORE[k] : swell > 0.55 ? LITE[k] : net > 0.45 ? mix(MID[k], LITE[k], 0.7) : MID[k];
		al = foam > 0.5 ? 0.75 : swell > 0.55 ? 0.42 : 0.26;
		al += strikes * 0.2;
	}
	// at its rim it is thinner; it goes in small holes, from outside in
	al *= smoothstep(0.0, 0.14, mid) * 0.55 + 0.45;
	al *= step(1.0 - left, 0.10 + 0.55 * noise(at * 0.3 + 3.0) + 0.35 * mid) * min(left * 2.0, 1.0) * in_;
	al = clamp(al * mix(0.68, 1.0, exp(-t * 2.2)), 0.0, 1.0); // strongest at once, then calm
	rgb *= mix(1.0, dim, cover);
	COLOR = vec4(rgb * al, al * cover);
}
