shader_type canvas_item;
// A mount that comes out of the light its call leaves, from the hooves up, or goes back into it (Mount.appear, Mount.vanish). Works in the picture's own pixels.

uniform float formed = 1.0; // 0 nothing .. 1 all of it
uniform float ground = 78.0; // the row its feet stand on
uniform float tall = 54.0;
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.45, 1.0);

varying vec4 tint;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 at = floor(UV / TEXTURE_PIXEL_SIZE);
	vec4 c = texture(TEXTURE, UV);
	float up = clamp((ground - at.y) / tall, -0.2, 1.2);
	float wave = 0.05 * sin(at.x * 0.55 + formed * 9.0) + 0.17 * chance(floor(at / vec2(1.0, 2.0)));
	float over = formed * 1.62 - 0.2 - up - wave; // how long this spot has been there
	float light = 1.0 - smoothstep(0.03, 0.42, over);
	c.rgb = mix(c.rgb, mix(glow.rgb, vec3(1.0, 0.98, 0.92), 1.0 - smoothstep(0.0, 0.1, over)), light * 0.92);
	COLOR = over < 0.0 ? vec4(0.0) : c * tint;
}
