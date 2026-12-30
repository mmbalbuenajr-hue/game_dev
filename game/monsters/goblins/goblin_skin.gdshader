shader_type canvas_item;
render_mode unshaded;
// One goblin's own skin: whatever has nearly the color of his look's skin (`skin`, a hue) is turned, dulled and darkened a little. No two are alike.
uniform float skin = 0.2;
uniform vec3 shift = vec3(0.0, 1.0, 1.0); // hue +, saturation x, value x

vec3 to_hsv(vec3 c) {
	vec4 p = mix(vec4(c.bg, -1.0, 2.0 / 3.0), vec4(c.gb, 0.0, -1.0 / 3.0), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-4)), d / (q.x + 1e-4), q.x);
}

vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 c = COLOR; // (the picture, times what it is drawn with)
	vec3 h = to_hsv(c.rgb);
	float mine = (1.0 - smoothstep(0.035, 0.06, abs(h.x - skin))) * smoothstep(0.12, 0.22, h.y) * (1.0 - smoothstep(0.9, 0.96, h.z));
	c.rgb = mix(c.rgb, to_rgb(vec3(h.x + shift.x, clamp(h.y * shift.y, 0.0, 1.0), clamp(h.z * shift.z, 0.0, 1.0))), mine);
	COLOR = c;
}
