shader_type canvas_item;
// A cape (RigCape; the Storm Sovereign's is a thundercloud below, `storm`): one picture for each side, moved row by row, more toward the hem: a slow
// sway, folds running down it, wind, and what his own speed does to it. Below, the cloth is a thundercloud: its edge
// frays and closes, and its lightning comes and goes, one patch after another. Whole px of the picture only.
#include "res://game/water/wet.gdshaderinc"
instance uniform float fine = 1.0; // px of the picture for one of the world
uniform vec2 cell = vec2(36.0, 24.0);
uniform vec2 pull = vec2(0.0); // thirds of a px the hem is drawn aside and up
uniform float stir = 0.3; // how hard it flutters
uniform float charge = 0.25;
uniform float flash = 0.0;
uniform float shift = 0.0;
uniform float top = 4.0; // px of the picture where it begins to swing
uniform float drop = 15.0; // and how far down it goes
uniform float soft = 1.0; // 0: it doesn't move at all
uniform float storm = 1.0; // the thundercloud below; 0: plain cloth

varying vec2 at;

void vertex() {
	at = VERTEX / fine;
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = floor(UV * size);
	float from = floor(px.x / cell.x) * cell.x;
	vec2 p = vec2(px.x - from, px.y);
	vec2 q = p * 3.0 / fine; // (its noise and waves are written for a picture three times as fine)
	float t = TIME + shift;
	float k = clamp((p.y - top) / drop, 0.0, 1.2);
	float hem = k * k;
	float wave = sin(t * 1.7 - k * 3.2 + q.x * 0.045) * 1.5 + sin(t * 2.9 - k * 5.5 - q.x * 0.09) * 0.9;
	wave += sin(t * 7.5 - k * 9.0 + q.x * 0.12) * 1.6 * stir;
	vec2 off = vec2(wave * hem * (0.8 + stir) + pull.x * hem, (sin(t * 2.1 + q.x * 0.11) * 0.9 * (1.0 + 2.0 * stir) + pull.y) * hem);
	p -= floor(off * soft * fine / 3.0 + 0.5);
	vec4 c = vec4(0.0);
	if (p.x >= 0.0 && p.x < cell.x && p.y >= 0.0 && p.y < cell.y) {
		c = texture(TEXTURE, (vec2(from, 0.0) + p + 0.5) * TEXTURE_PIXEL_SIZE);
	}
	float below = smoothstep(0.45, 0.8, k);
	c.a *= 1.0 - storm * step(0.74, cloud(q * 0.28 + vec2(t * 0.5, -t * 0.9))) * step(0.72, k);
	float lit = smoothstep(0.42, 0.80, min(c.r, c.g) * 0.6 + c.b * 0.4) * below * storm;
	float patch_on = smoothstep(0.58 - 0.22 * charge, 0.72, cloud(floor(q / 13.0) * 0.9 + vec2(floor(q.x / 13.0) * 3.0 + t * 1.1, 4.0)));
	patch_on = max(patch_on, flash);
	c.rgb = mix(c.rgb, mix(vec3(0.25, 0.20, 0.38), min(c.rgb * 1.35 + 0.08, vec3(1.0)), patch_on), lit);
	float violet = smoothstep(0.05, 0.2, c.b - c.g) * below * (1.0 - lit) * storm;
	c.rgb *= 1.0 + violet * (patch_on * 0.55 - 0.18);
	COLOR = soaked(c * COLOR.a, at, TIME);
}
