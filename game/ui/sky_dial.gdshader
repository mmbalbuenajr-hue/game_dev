shader_type canvas_item;
// The clock's face (HudClock): three painted skies, day, dusk and night, each shown where its hours are today, with thin lines between the 16 parts.

uniform sampler2D skies : filter_linear_mipmap;
uniform vec3 parts = vec3(8.0, 4.0, 4.0); // of day, dusk, night
uniform float now = 0.0; // 0..1 of the day
uniform float pip = -1.0; // when the next weather comes, 0..1

void fragment() {
	vec2 o = (UV - 0.5) * 2.0;
	float r = length(o);
	float at = fract(atan(o.x, -o.y) / 6.28318 + 1.0) * 16.0;
	float which = at < parts.x ? 0.0 : (at < parts.x + parts.y ? 1.0 : 2.0);
	vec3 c = texture(skies, vec2((which + 0.5 + o.x * 0.485) / 3.0, 0.5 + o.y * 0.485)).rgb;
	c *= which < 0.5 ? 0.80 : (which < 1.5 ? 1.05 : 1.35);
	// the part of the day that is gone lies in shadow
	c *= at / 16.0 < now ? 0.62 : 1.0;
	float line = abs(fract(at + 0.5) - 0.5) * r * 0.3927; // to the nearest border between parts
	c *= mix(0.45, 1.0, smoothstep(0.012, 0.04, line));
	float edge = min(abs(at - parts.x), min(abs(at - parts.x - parts.y), min(at, 16.0 - at))) * r * 0.3927;
	c = mix(vec3(0.62, 0.47, 0.24) * 0.9, c, smoothstep(0.02, 0.05, edge));
	c *= smoothstep(1.02, 0.80, r) * 0.55 + 0.45; // in the shade of the ring
	if (pip >= 0.0) {
		float d = abs(fract(at / 16.0 - pip + 0.5) - 0.5) * 6.28318 * r;
		c = mix(c, vec3(0.98, 0.93, 0.78), smoothstep(0.075, 0.04, length(vec2(d, r - 0.86))));
	}
	COLOR = vec4(c, smoothstep(1.0, 0.97, r));
}
