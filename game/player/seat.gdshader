shader_type canvas_item;
// Sits a standing figure down (RestPose): the clips are 48x48 cells, his feet on row 35. The rows of his hips
// are taken out, so his upper body comes down onto the seat; seen from the side his thighs reach forward and
// his shins hang in front. Works on the body and on every worn layer alike.

uniform float up = 2.0;     // how high the seat lifts his feet off the ground
uniform float cut = 4.0;    // rows of hip taken out
uniform float hip = 27.0;   // the first of them
uniform float side = 0.0;   // 1 facing right, -1 facing left, 0 toward or away from us
uniform float knee = 4.0;   // how far the thighs reach forward

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 cell = floor(px / 48.0) * 48.0;
	vec2 at = px - cell;
	float y = at.y + up;
	float x = at.x;
	if (y < hip + cut) {
		y -= cut;
		if (side != 0.0 && y >= hip - 3.0) { // the thigh: his hip's colours drawn out forward
			x -= side * clamp((x - 24.0) * side - 1.0, 0.0, knee);
		}
	} else if (side != 0.0) {
		x -= side * knee;
	}
	if (x < 0.0 || x > 47.0 || y < 0.0 || y > 47.0) {
		COLOR = vec4(0.0);
	} else {
		COLOR = texture(TEXTURE, (cell + vec2(x, y) + 0.5) * TEXTURE_PIXEL_SIZE) * tint;
	}
}
