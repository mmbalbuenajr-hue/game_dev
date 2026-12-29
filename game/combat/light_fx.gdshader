shader_type canvas_item;
// Light added to what is there; where it is white it covers it (else a bolt over grass would look green). Not dimmed at night.
render_mode unshaded, blend_premul_alpha;

void fragment() {
	COLOR = vec4(COLOR.rgb * COLOR.a, COLOR.a * smoothstep(0.35, 0.95, min(COLOR.r, min(COLOR.g, COLOR.b))));
}
