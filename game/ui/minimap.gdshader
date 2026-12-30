shader_type canvas_item;
// The minimap's window: round, in the shade of its iron ring, its colours a little like ink and wash on old parchment.

uniform vec2 rect_size = vec2(90.0, 90.0);

varying vec2 local_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// (COLOR already holds the texture's colour times the modulate)
	float r = length(local_pos / rect_size - 0.5) * 2.0;
	vec3 c = COLOR.rgb;
	float grey = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, vec3(1.16, 1.0, 0.74) * grey, 0.34);
	c *= 0.97 + 0.06 * hash(floor(local_pos)); // the grain of the skin
	c *= mix(0.42, 1.06, smoothstep(1.0, 0.72, r));
	COLOR = vec4(c, COLOR.a * smoothstep(1.0, 0.985, r));
}
