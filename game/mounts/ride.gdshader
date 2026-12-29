shader_type canvas_item;
// A standing figure astride (Mount): his feet are at 0, his hips 9 px over them. Seen from the front or from behind
// his legs hang down either side of the saddle; from the side they stay as they are.

uniform float splay = 0.0; // px each leg goes out
instance uniform float fine = 1.0; // px of the picture for one of the world (Player.fit_layer)

varying vec2 local;
varying vec4 tint;

void vertex() {
	local = VERTEX;
	tint = COLOR;
}

void fragment() {
	vec2 at = floor(local) / fine;
	float out_by = floor(clamp((at.y + 9.0) * 2.0, 0.0, splay) * fine) / fine;
	float x = at.x;
	bool gone = false;
	if (out_by > 0.0) {
		if (x < -0.5) {
			x += out_by;
			gone = x > -0.5;
		} else {
			x -= out_by;
			gone = x < -0.5;
		}
	}
	vec4 c = texture(TEXTURE, UV + vec2((x - at.x) * fine, 0.0) * TEXTURE_PIXEL_SIZE);
	COLOR = gone ? vec4(0.0) : c * tint;
}
