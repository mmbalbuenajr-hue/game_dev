shader_type canvas_item;
// Bits: the vertex color is already weighed (rgb = light it sends, a = how much it covers); the picture says where.
render_mode unshaded, blend_premul_alpha;

void fragment() {
	COLOR.rgb *= texture(TEXTURE, UV).a;
}
