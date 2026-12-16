shader_type canvas_item;
// Minimap edges fade out softly (Diablo 4 style), measured in the minimap's own pixels.

uniform vec2 rect_size = vec2(96.0, 96.0);
uniform float fade = 12.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// COLOR already holds the texture colour times the modulate (sampled by the engine, colour
	// space handled): only fade its alpha toward the edges (rounded-square falloff).
	vec2 p = local_pos - rect_size * 0.5;
	float d = length(max(abs(p) - (rect_size * 0.5 - fade), vec2(0.0)));
	COLOR.a *= 1.0 - smoothstep(0.0, fade, d);
}
