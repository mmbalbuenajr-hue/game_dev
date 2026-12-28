shader_type canvas_item;
// The bay horse's picture as a dapple grey: its brown gone, lighter, a cool tint; dark lines stay dark.

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = max(c.r, max(c.g, c.b));
	vec3 coat = mix(vec3(0.05, 0.05, 0.07), vec3(0.86, 0.87, 0.88), smoothstep(0.06, 0.85, g));
	COLOR = vec4(mix(coat, c.rgb, 0.1), c.a);
}
