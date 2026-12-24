shader_type canvas_item;
// The knight's body made someone else's: brown hair for the golden, and skin the weather has got at.

uniform vec3 dark = vec3(0.30, 0.17, 0.10);
uniform vec3 light = vec3(0.36, 0.21, 0.13);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.b < c.r * 0.52 && c.g > c.r * 0.55 && c.r > 0.2) {
		c.rgb = mix(dark, light, smoothstep(0.35, 0.9, c.r));
	} else {
		c.rgb *= c.rgb;
	}
	COLOR = c * tint;
}
