shader_type canvas_item;
render_mode unshaded, blend_disabled;
// CharacterRig's second look at a suit put together twice as fine: four px become one, whole or nothing, with the dark
// outline everybody has. (What a see-through picture was drawn on is black: the color is brought back by its alpha.)
uniform vec4 ink : source_color = vec4(0.059, 0.051, 0.086, 1.0);

void fragment() {
	vec2 one = TEXTURE_PIXEL_SIZE * 2.0;
	vec4 c = texture(TEXTURE, UV);
	if (c.a > 0.45) {
		COLOR = vec4(c.rgb / c.a, 1.0);
	} else {
		float near = 0.0;
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				near = max(near, texture(TEXTURE, UV + vec2(float(x), float(y)) * one).a);
			}
		}
		COLOR = near > 0.45 ? ink : vec4(0.0);
	}
}
