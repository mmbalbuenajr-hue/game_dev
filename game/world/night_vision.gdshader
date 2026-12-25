shader_type canvas_item;
render_mode blend_disabled; // drawn into a picture of its own, one pixel an art pixel
// The dark beyond what he can see at night (NightVision): clear round each light, black-blue further out.
// lights: x, y (art pixels from the view's corner), radius, strength.

uniform vec4 lights[48];
uniform int light_count = 0;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dark_color = vec3(0.012, 0.016, 0.045);
uniform vec2 view = vec2(640.0, 360.0);

void fragment() {
	vec2 at = floor(UV * view) + 0.5; // art pixels, so the edge keeps the pixel look
	float dark = 1.0;
	for (int i = 0; i < light_count; i++) {
		vec4 l = lights[i];
		float d = distance(at, l.xy) / max(l.z, 1.0);
		dark *= 1.0 - l.w * (1.0 - smoothstep(0.35, 1.0, d));
	}
	// soft bands with an ordered dither between them
	float bands = 14.0;
	float dither = (mod(at.x, 2.0) * 2.0 + mod(at.y + at.x, 2.0)) / 4.0;
	dark = floor(dark * bands + dither) / bands;
	COLOR = vec4(dark_color, clamp(dark, 0.0, 1.0) * amount);
}
