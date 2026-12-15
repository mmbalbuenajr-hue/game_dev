shader_type canvas_item;
// Smooth wind sway for pixel-art plants. Each row of the sprite slides sideways by a fractional
// amount that grows toward the top and travels upward like a wave, with slow gusts. The project
// renders 2D at screen resolution (stretch mode "canvas_items"), so the motion moves in screen
// pixels, i.e. smoothly, while the art itself stays crisp (nearest filtering).
// Sprites need a few transparent pixels of side padding so the top can move without clipping.

uniform float strength = 1.5; // max sideways shift at the top, in art pixels
uniform float speed = 1.0;
uniform float rigid = 0.3; // bottom fraction of the sprite that never moves

varying float v_phase;
varying vec4 v_modulate;

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	v_phase = world.x * 0.031 + world.y * 0.017;
	v_modulate = COLOR; // vertex colour / modulate only (fragment COLOR already includes the texture)
}

void fragment() {
	float h = 1.0 - UV.y; // 0 at the bottom, 1 at the top
	float w = smoothstep(rigid, 1.0, h);
	float t = TIME * speed;
	// slow gusts that rise and fall, different per plant
	float gust = 0.55 + 0.3 * sin(t * 0.23 + v_phase * 1.7) + 0.15 * sin(t * 0.61 + v_phase * 0.9);
	// main sway plus a small wave travelling up the plant
	float sway = sin(t + v_phase) + 0.25 * sin(t * 2.3 + v_phase * 2.0 - h * 3.0);
	float shift = sway * strength * gust * w;
	vec2 uv = UV - vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0) {
		c.a = 0.0;
	}
	COLOR = c * v_modulate;
}
