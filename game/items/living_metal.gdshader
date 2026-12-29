shader_type canvas_item;
// The metal of living armor (LivingArmor): a highlight that wanders over the bright plates, violet light in the dark
// seams that breathes, a faint edge light, and what already glows (slit, storm-stone) swelling with the charge. The
// picture itself isn't changed. Wet like any other clothes (Soaking).
#include "res://game/water/wet.gdshaderinc"
instance uniform float fine = 1.0; // px of the picture for one of the world (Player.fit_layer)
uniform float charge = 0.25; // 0 asleep .. 1 fighting
uniform float flash = 0.0; // a discharge: 1 for a moment
uniform float shift = 0.0; // so that no two pieces, and no two hunters, shine at once
uniform vec3 storm = vec3(0.45, 0.38, 1.0);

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
	vec4 c = COLOR;
	if (c.a > 0.1) {
		float low = min(c.r, min(c.g, c.b));
		float high = max(c.r, max(c.g, c.b));
		float t = TIME + shift;
		// each scale takes the light a little sooner or later: it runs over them, not across a flat sheet
		float plate = hash(floor(at / 2.0) + 5.0);
		float way = at.x * 0.55 + at.y + plate * 2.2;
		float run = fract(t / 5.5) * 74.0 - 48.0;
		float band = smoothstep(3.2, 0.0, abs(way - run)) + 0.45 * smoothstep(2.0, 0.0, abs(way + 9.0 - run));
		float metal = smoothstep(0.34, 0.75, low);
		c.rgb += vec3(0.24, 0.23, 0.30) * band * metal;
		// the seams
		float seam = smoothstep(0.02, 0.10, c.b - c.r) * smoothstep(0.62, 0.30, high);
		float breath = cloud(vec2(at.x * 0.35, at.y * 0.35 + t * 0.9));
		c.rgb += storm * seam * smoothstep(0.55 - 0.25 * charge, 0.95, breath) * (0.30 + 0.75 * charge + flash);
		// the outline, lit from behind here and there
		float dark = smoothstep(0.16, 0.06, high);
		c.rgb += storm * dark * smoothstep(0.55, 0.9, cloud(at * 0.22 + vec2(t * 0.35, -t * 0.2))) * (0.16 + 0.30 * charge);
		// the slit and the stone
		float glow = smoothstep(0.10, 0.25, c.b - c.r) * smoothstep(0.45, 0.8, c.b);
		c.rgb = mix(c.rgb, c.rgb * vec3(0.80, 0.74, 1.20) + storm * (0.12 + 0.10 * sin(t * 2.3) + 0.20 * charge + 0.4 * flash), glow);
		c.rgb += storm * flash * 0.22 * metal;
	}
	COLOR = soaked(c, at, TIME);
}
