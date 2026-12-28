shader_type canvas_item;
// Somebody wet (Soaking): his clothes darker and cooler from the feet up to `line` px, with a frayed edge, and drops of
// light running down them. What of him is under the water (`water`, Wading) isn't drawn, or shows through shallow water:
// nothing is painted over it, so lily pads and whatever else floats there stay whole.
uniform float wet = 0.0; // 0 dry .. 1 dripping
uniform float line = 0.0; // px over his feet
uniform float water = 0.0; // px over his feet the water stands at his sides, a little lower in front of him; 0: none
uniform float through = 0.0; // how much of him is seen under it
uniform float half_wide = 9.0; // px from his middle to where it stands highest

varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = COLOR; // (the picture is in it already)
	vec2 p = floor(at);
	float up = -p.y;
	float fray = floor(hash(vec2(p.x, 3.0)) * 3.0);
	if (up < line - fray) {
		float warm = smoothstep(0.08, 0.2, c.r - c.b); // skin and hair keep their colour
		vec3 dark = c.rgb * mix(vec3(1.0), mix(vec3(0.58, 0.66, 0.80), vec3(0.88, 0.80, 0.76), warm), wet);
		// a run of water here and there, sliding down
		float lane = hash(vec2(p.x, 9.0));
		float run = fract(up / 26.0 + TIME * (0.35 + lane * 0.5) + lane * 7.0);
		float shine = step(0.78, lane) * step(0.90, run) * wet;
		c.rgb = mix(dark, vec3(0.72, 0.84, 0.90), shine * 0.55);
	}
	if (water > 0.0) {
		float dx = min(abs(p.x + 0.5) / half_wide, 1.0);
		float under = floor(at.y + water - 2.6 * sqrt(1.0 - dx * dx));
		if (under >= 0.0) {
			c.a *= max(through, under < 1.0 ? 0.4 : 0.0);
		}
	}
	COLOR = c;
}
