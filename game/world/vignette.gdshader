shader_type canvas_item;
// Darkens the screen edges for a dusky forest mood.

uniform vec4 tint : source_color = vec4(0.04, 0.03, 0.02, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.6;
uniform float inner : hint_range(0.0, 1.0) = 0.3;
uniform float outer : hint_range(0.0, 1.5) = 0.85;

void fragment() {
	vec2 uv = SCREEN_UV - vec2(0.5);
	uv.y *= 0.8;
	float d = length(uv);
	COLOR = vec4(tint.rgb, smoothstep(inner, outer, d) * strength);
}
