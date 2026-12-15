shader_type canvas_item;
// Wind sway for pixel-art plants: each pixel row shifts sideways by whole pixels,
// more toward the top, while the base stays planted. Phase comes from world position,
// so neighbouring plants don't move in lockstep. Sprites need a few transparent
// pixels of side padding so the top can move without being clipped.

uniform float strength = 2.0; // max sideways shift at the top, in pixels
uniform float speed = 1.3;
uniform float rigid = 0.3; // bottom fraction of the sprite that never moves

varying float v_phase;
varying vec4 v_modulate;

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	v_phase = world.x * 0.045 + world.y * 0.021;
	v_modulate = COLOR; // vertex colour / modulate only (fragment COLOR already includes the texture)
}

void fragment() {
	float h = 1.0 - UV.y; // 0 at the bottom, 1 at the top
	float w = clamp((h - rigid) / (1.0 - rigid), 0.0, 1.0);
	w *= w;
	float gust = 0.6 + 0.4 * sin(TIME * 0.31 + v_phase * 0.6);
	float shift = round(sin(TIME * speed + v_phase) * strength * gust * w);
	vec2 uv = UV - vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0) {
		c.a = 0.0;
	}
	COLOR = c * v_modulate;
}
