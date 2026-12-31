shader_type canvas_item;
render_mode unshaded;
// A painted beast on its bones (BeastRig): every knot of its net hangs on one or two bones (COLOR: which, which, how much of the second); bx, by are the
// two rows of each bone's way from how it was painted to how it stands now.
uniform vec3 bx[18];
uniform vec3 by[18];
uniform vec2 shift = vec2(0.0); // px on the sheet: what stands before the rider is there once more

void vertex() {
	int a = int(round(COLOR.r * 255.0));
	int b = int(round(COLOR.g * 255.0));
	vec3 p = vec3(VERTEX, 1.0);
	VERTEX = mix(vec2(dot(bx[a], p), dot(by[a], p)), vec2(dot(bx[b], p), dot(by[b], p)), COLOR.b);
	UV += shift * TEXTURE_PIXEL_SIZE;
}

void fragment() {
	COLOR = texture(TEXTURE, UV);
}
