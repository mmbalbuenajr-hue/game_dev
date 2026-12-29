shader_type canvas_item;
// Sits a standing figure down (RestPose): the clips are 48x48 cells, his feet on row 35. The rows of his hips
// are taken out, so his upper body comes down onto the seat; seen from the side his thighs reach forward and
// his shins hang in front. Works on the body and on every worn layer alike.

uniform float up = 2.0;     // how high the seat lifts his feet off the ground
uniform float cut = 4.0;    // rows of hip taken out
uniform float hip = 27.0;   // the first of them
uniform float side = 0.0;   // 1 facing right, -1 facing left, 0 toward or away from us
uniform float knee = 4.0;   // how far the thighs reach forward
uniform bool dyed = false;  // a townsman: his own hair and skin, as in hair.gdshader
uniform vec3 dark = vec3(0.30, 0.17, 0.10);
uniform vec3 light = vec3(0.36, 0.21, 0.13);

instance uniform float fine = 1.0; // px of the picture for one of the world (Player.fit_layer)

varying vec4 tint;
varying vec2 local;

void vertex() {
	tint = COLOR;
	local = VERTEX;
}

void fragment() {
	vec2 at = floor(local) / fine + vec2(24.0, 36.0);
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
	if (fine < 1.5 && (x < 0.0 || x > 47.0 || y < 0.0 || y > 47.0)) {
		COLOR = vec4(0.0);
	} else {
		vec4 c = texture(TEXTURE, UV + floor((vec2(x, y) - at) * fine + 0.5) * TEXTURE_PIXEL_SIZE);
		if (dyed && c.b < c.r * 0.52 && c.g > c.r * 0.55 && c.r > 0.2) {
			c.rgb = mix(dark, light, smoothstep(0.35, 0.9, c.r));
		}
		COLOR = c * tint;
	}
}
