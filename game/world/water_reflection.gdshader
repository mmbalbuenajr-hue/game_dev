shader_type canvas_item;
// Reflections on pond and lake water (WaterReflections): a mirrored copy of whatever stands on the bank,
// tinted toward the water and see-through, with a gentle horizontal shimmer in whole texels (so it stays
// crisp) that rolls down the reflection like small waves.

uniform vec4 tint : source_color = vec4(0.55, 0.66, 0.74, 0.42);
uniform float shimmer = 1.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float wobble = floor(sin(floor(world.y) * 0.85 + TIME * 2.2) * 1.2 + 0.5);
	vec4 c = texture(TEXTURE, UV + vec2(wobble * TEXTURE_PIXEL_SIZE.x * shimmer, 0.0));
	COLOR = vec4(c.rgb * tint.rgb, c.a * tint.a * COLOR.a);
}
