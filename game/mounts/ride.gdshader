shader_type canvas_item;
// A standing figure astride (Mount): the clips are 48x48 cells, his feet on row 35, his hips on row 27. Seen from
// the front or from behind his legs hang down either side of the saddle; from the side they stay as they are.

uniform float splay = 0.0; // px each leg goes out

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 cell = floor(px / 48.0) * 48.0;
	vec2 at = px - cell;
	float out_by = clamp((at.y - 27.0) * 2.0, 0.0, splay);
	bool gone = false;
	if (out_by > 0.0) {
		if (at.x < 23.5) {
			at.x += out_by;
			gone = at.x > 23.5;
		} else {
			at.x -= out_by;
			gone = at.x < 23.5;
		}
	}
	vec4 c = texture(TEXTURE, (cell + at + 0.5) * TEXTURE_PIXEL_SIZE);
	COLOR = gone ? vec4(0.0) : c * COLOR;
}
